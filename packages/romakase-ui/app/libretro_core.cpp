#include "libretro_core.hpp"

#include <SDL2/SDL.h>
#include <algorithm>
#include <cstdarg>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <dlfcn.h>
#include <filesystem>
#include <fstream>
#include <time.h>

namespace fs = std::filesystem;

namespace rk {

LibretroCore* LibretroCore::active_ = nullptr;

namespace {

constexpr unsigned kRetroEnvGetClearAllThreadWaitsCb = (3u | 0x800000u);

retro_time_t cb_perf_get_time_usec() {
    struct timespec ts{};
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return static_cast<retro_time_t>(ts.tv_sec) * 1000000 + static_cast<retro_time_t>(ts.tv_nsec / 1000);
}

retro_perf_tick_t cb_perf_get_counter() {
    struct timespec ts{};
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return static_cast<retro_perf_tick_t>(ts.tv_sec) * 1000000000ULL + static_cast<retro_perf_tick_t>(ts.tv_nsec);
}

uint64_t cb_perf_get_cpu_features() {
    uint64_t cpu = 0;
#if defined(__aarch64__)
    cpu |= RETRO_SIMD_ASIMD | RETRO_SIMD_NEON;
#elif defined(__ARM_NEON)
    cpu |= RETRO_SIMD_NEON;
#elif defined(__x86_64__)
    cpu |= RETRO_SIMD_MMX | RETRO_SIMD_SSE | RETRO_SIMD_SSE2 | RETRO_SIMD_CMOV;
#endif
    return cpu;
}

void cb_perf_register(struct retro_perf_counter*) {}
void cb_perf_start(struct retro_perf_counter*) {}
void cb_perf_stop(struct retro_perf_counter*) {}
void cb_perf_log() {}

bool cb_clear_all_thread_waits(unsigned, void*) {
    return true;
}

std::string trim(const std::string& s) {
    size_t a = 0;
    while (a < s.size() && (s[a] == ' ' || s[a] == '\t' || s[a] == '\r' || s[a] == '\n')) ++a;
    size_t b = s.size();
    while (b > a && (s[b - 1] == ' ' || s[b - 1] == '\t' || s[b - 1] == '\r' || s[b - 1] == '\n')) --b;
    return s.substr(a, b - a);
}

std::string unquote(std::string s) {
    s = trim(s);
    if (s.size() >= 2 && s.front() == s.back() && (s.front() == '"' || s.front() == '\'')) {
        return s.substr(1, s.size() - 2);
    }
    return s;
}

void parse_kv_file(const std::string& path, std::map<std::string, std::string>& out) {
    std::ifstream in(path);
    if (!in) return;
    std::string line;
    while (std::getline(in, line)) {
        std::string t = trim(line);
        if (t.empty() || t[0] == '#') continue;
        size_t eq = t.find('=');
        if (eq == std::string::npos) continue;
        std::string k = trim(t.substr(0, eq));
        std::string v = unquote(t.substr(eq + 1));
        if (!k.empty()) out[k] = v;
    }
}

template <typename Fn>
bool load_sym(void* handle, const char* name, Fn& out, std::string& err) {
    dlerror();
    void* p = dlsym(handle, name);
    if (!p) {
        err = std::string("core missing required symbol '") + name + "'";
        return false;
    }
    out = reinterpret_cast<Fn>(p);
    return true;
}

} // namespace

LibretroCore::LibretroCore() {
    const char* dbg = std::getenv("ROMAKASE_DEBUG");
    debug_logs_ = (dbg && *dbg && std::strcmp(dbg, "0") != 0);
}

LibretroCore::~LibretroCore() {
    unload();
}

void LibretroCore::load_persisted_options() {
    persisted_opts_.clear();
    std::string native_path = (fs::path(cfg_.core_options_dir) / (cfg_.core_name + ".cfg")).string();
    std::error_code ec;
    if (fs::exists(native_path, ec)) {
        parse_kv_file(native_path, persisted_opts_);
    } else {
        // One-way import fallback from legacy RetroArch core options if present on /userdata.
        std::string legacy_path = cfg_.userdata_dir + "/system/retroarch/retroarch-core-options.cfg";
        if (fs::exists(legacy_path, ec)) {
            parse_kv_file(legacy_path, persisted_opts_);
        }
    }

    // Seed opt_values_ with defaults.yml / romakase.conf core_options + persisted edits.
    for (const auto& [k, v] : cfg_.core_options) {
        opt_values_[k] = v;
    }
    for (const auto& [k, v] : persisted_opts_) {
        // Explicit romakase.conf overrides stay respected unless persisted file overrides defaults.
        if (!cfg_.core_options.count(k)) {
            opt_values_[k] = v;
        }
    }
}

bool LibretroCore::save_core_options() const {
    if (cfg_.core_options_dir.empty() || cfg_.core_name.empty()) return false;
    std::error_code ec;
    fs::create_directories(cfg_.core_options_dir, ec);
    std::string path = (fs::path(cfg_.core_options_dir) / (cfg_.core_name + ".cfg")).string();
    std::string tmp = path + ".tmp";
    {
        std::ofstream out(tmp, std::ios::trunc);
        if (!out) return false;
        out << "# Romakase core options for " << cfg_.core_name << "\n";
        for (const auto& opt : options_) {
            auto it = opt_values_.find(opt.key);
            if (it == opt_values_.end()) continue;
            out << opt.key << " = \"" << it->second << "\"\n";
        }
        if (!out.good()) return false;
    }
    fs::rename(tmp, path, ec);
    return !ec;
}

void LibretroCore::register_option(CoreOption opt) {
    if (opt.key.empty()) return;
    if (!opt_values_.count(opt.key)) {
        if (!opt.default_value.empty()) {
            opt_values_[opt.key] = opt.default_value;
        } else if (!opt.values.empty()) {
            opt_values_[opt.key] = opt.values[0].first;
        }
    }
    auto it = opt_index_.find(opt.key);
    if (it != opt_index_.end()) {
        options_[it->second] = std::move(opt);
    } else {
        opt_index_[opt.key] = options_.size();
        options_.push_back(std::move(opt));
    }
}

void LibretroCore::update_option_visibility() {
    if (opt_display_cb_) {
        opt_display_cb_();
    }
}

std::string LibretroCore::get_option_value(const std::string& key) const {
    auto it = opt_values_.find(key);
    return it != opt_values_.end() ? it->second : std::string{};
}

bool LibretroCore::set_option_value(const std::string& key, const std::string& value) {
    auto it = opt_values_.find(key);
    if (it != opt_values_.end() && it->second == value) return false;
    opt_values_[key] = value;
    options_dirty_ = true;
    update_option_visibility();
    return true;
}

bool LibretroCore::load(const PlayerConfig& cfg, bool allow_hw_render, std::string& err) {
    unload();
    cfg_ = cfg;
    allow_hw_render_ = allow_hw_render;
    pixel_format_ = RETRO_PIXEL_FORMAT_0RGB1555;
    rotation_ = 0;
    hw_render_enabled_ = false;
    hw_render_ = {};
    has_disk_control_ = false;
    disk_cb_ = {};
    options_.clear();
    opt_index_.clear();
    opt_values_.clear();
    opt_display_cb_ = nullptr;
    input_descs_.clear();
    controller_types_.clear();
    shutdown_requested_ = false;
    keyboard_event_ = nullptr;
    wants_fast_forward_ = false;
    serialization_quirks_ = 0;
    av_enable_mask_ = 1 | 2;
    fast_forwarding_ = false;

    std::error_code ec;
    if (!fs::exists(cfg_.core_so_path, ec)) {
        err = "core not installed: " + cfg_.core_so_path;
        return false;
    }

    fs::create_directories(cfg_.bios_dir, ec);
    fs::create_directories(cfg_.saves_dir, ec);
    fs::create_directories(cfg_.states_dir, ec);
    fs::create_directories(cfg_.screenshots_dir, ec);
    fs::create_directories(cfg_.core_options_dir, ec);

    load_persisted_options();

    dl_handle_ = dlopen(cfg_.core_so_path.c_str(), RTLD_LAZY | RTLD_LOCAL);
    if (!dl_handle_) {
        const char* dl_err = dlerror();
        err = std::string("dlopen failed for ") + cfg_.core_so_path + ": " + (dl_err ? dl_err : "unknown");
        return false;
    }

    bool ok = true;
    ok &= load_sym(dl_handle_, "retro_api_version", fn_api_version_, err);
    ok &= load_sym(dl_handle_, "retro_get_system_info", fn_get_system_info_, err);
    ok &= load_sym(dl_handle_, "retro_get_system_av_info", fn_get_system_av_info_, err);
    ok &= load_sym(dl_handle_, "retro_set_environment", fn_set_environment_, err);
    ok &= load_sym(dl_handle_, "retro_set_video_refresh", fn_set_video_refresh_, err);
    ok &= load_sym(dl_handle_, "retro_set_audio_sample", fn_set_audio_sample_, err);
    ok &= load_sym(dl_handle_, "retro_set_audio_sample_batch", fn_set_audio_sample_batch_, err);
    ok &= load_sym(dl_handle_, "retro_set_input_poll", fn_set_input_poll_, err);
    ok &= load_sym(dl_handle_, "retro_set_input_state", fn_set_input_state_, err);
    ok &= load_sym(dl_handle_, "retro_init", fn_init_, err);
    ok &= load_sym(dl_handle_, "retro_deinit", fn_deinit_, err);
    ok &= load_sym(dl_handle_, "retro_reset", fn_reset_, err);
    ok &= load_sym(dl_handle_, "retro_run", fn_run_, err);
    ok &= load_sym(dl_handle_, "retro_load_game", fn_load_game_, err);
    ok &= load_sym(dl_handle_, "retro_unload_game", fn_unload_game_, err);
    ok &= load_sym(dl_handle_, "retro_set_controller_port_device", fn_set_controller_port_device_, err);
    ok &= load_sym(dl_handle_, "retro_serialize_size", fn_serialize_size_, err);
    ok &= load_sym(dl_handle_, "retro_serialize", fn_serialize_, err);
    ok &= load_sym(dl_handle_, "retro_unserialize", fn_unserialize_, err);
    ok &= load_sym(dl_handle_, "retro_get_memory_data", fn_get_memory_data_, err);
    ok &= load_sym(dl_handle_, "retro_get_memory_size", fn_get_memory_size_, err);
    if (!ok) {
        unload();
        return false;
    }

    if (fn_api_version_() != RETRO_API_VERSION) {
        err = "unsupported libretro API version";
        unload();
        return false;
    }

    active_ = this;
    content_dir_ = fs::path(cfg_.rom_path).parent_path().string();

    // Register callbacks in strict libretro spec order.
    fn_set_environment_(&LibretroCore::cb_environment);
    fn_set_video_refresh_(&LibretroCore::cb_video_refresh);
    fn_set_audio_sample_(&LibretroCore::cb_audio_sample);
    fn_set_audio_sample_batch_(&LibretroCore::cb_audio_sample_batch);
    fn_set_input_poll_(&LibretroCore::cb_input_poll);
    fn_set_input_state_(&LibretroCore::cb_input_state);

    sys_info_ = {};
    fn_get_system_info_(&sys_info_);

    fn_init_();
    inited_ = true;

    std::string valid_exts = sys_info_.valid_extensions ? sys_info_.valid_extensions : "";
    if (!load_rom_file(cfg_.rom_path, valid_exts, sys_info_.need_fullpath, sys_info_.block_extract, loaded_rom_, err)) {
        unload();
        return false;
    }

    retro_game_info ginfo{};
    ginfo.path = loaded_rom_.load_path.c_str();
    ginfo.data = loaded_rom_.data.empty() ? nullptr : loaded_rom_.data.data();
    ginfo.size = loaded_rom_.data.size();
    ginfo.meta = nullptr;

    if (!fn_load_game_(&ginfo)) {
        err = "core failed to load game: " + cfg_.rom_filename;
        unload();
        return false;
    }
    game_loaded_ = true;

    // Free ROM RAM buffer immediately after retro_load_game() (libretro spec guarantees core copied what it needs).
    std::vector<uint8_t>().swap(loaded_rom_.data);

    av_info_ = {};
    fn_get_system_av_info_(&av_info_);
    if (av_info_.timing.fps <= 1.0) av_info_.timing.fps = 60.0;
    if (av_info_.timing.sample_rate <= 100.0) av_info_.timing.sample_rate = 44100.0;

    update_option_visibility();
    return true;
}

void LibretroCore::hw_context_reset() {
    if (hw_render_enabled_ && hw_render_.context_reset) {
        hw_render_.context_reset();
        hw_context_live_ = true;
    }
}

void LibretroCore::hw_context_destroy() {
    if (hw_context_live_ && hw_render_enabled_ && hw_render_.context_destroy) {
        hw_render_.context_destroy();
    }
    hw_context_live_ = false;
}

void LibretroCore::unload() {
    // Hardware-rendered cores (such as mupen64plus_next) expect context_reset() before
    // unload_game()/deinit(). If GL context creation failed before context_reset() ran,
    // calling deinit() invokes uninitialized graphics plugins and crashes.
    const bool safe_core_teardown = (!hw_render_enabled_ || hw_context_live_);

    if (safe_core_teardown && game_loaded_ && fn_unload_game_) {
        fn_unload_game_();
    }
    game_loaded_ = false;

    if (safe_core_teardown && inited_ && fn_deinit_) {
        fn_deinit_();
    }
    inited_ = false;
    hw_render_enabled_ = false;
    hw_context_live_ = false;

    loaded_rom_.cleanup();

    if (dl_handle_) {
        dlclose(dl_handle_);
        dl_handle_ = nullptr;
    }
    if (active_ == this) active_ = nullptr;
}

void LibretroCore::run_frame() {
    if (game_loaded_ && fn_run_) {
        fn_run_();
    }
}

void LibretroCore::reset() {
    if (game_loaded_ && fn_reset_) {
        fn_reset_();
    }
}

void LibretroCore::key_event(bool down, unsigned key, uint16_t modifiers) const {
    if (game_loaded_ && keyboard_event_) keyboard_event_(down, key, 0, modifiers);
}

size_t LibretroCore::serialize_size() const {
    return (game_loaded_ && fn_serialize_size_) ? fn_serialize_size_() : 0;
}

bool LibretroCore::serialize(void* data, size_t size) const {
    return (game_loaded_ && fn_serialize_ && data && size > 0) ? fn_serialize_(data, size) : false;
}

bool LibretroCore::unserialize(const void* data, size_t size) const {
    return (game_loaded_ && fn_unserialize_ && data && size > 0) ? fn_unserialize_(data, size) : false;
}

void* LibretroCore::memory_data(unsigned id) const {
    return (game_loaded_ && fn_get_memory_data_) ? fn_get_memory_data_(id) : nullptr;
}

size_t LibretroCore::memory_size(unsigned id) const {
    return (game_loaded_ && fn_get_memory_size_) ? fn_get_memory_size_(id) : 0;
}

unsigned LibretroCore::disc_count() const {
    if (!has_disk_control_ || !disk_cb_.get_num_images) return 0;
    return disk_cb_.get_num_images();
}

unsigned LibretroCore::current_disc() const {
    if (!has_disk_control_ || !disk_cb_.get_image_index) return 0;
    return disk_cb_.get_image_index();
}

std::string LibretroCore::disc_label(unsigned idx) const {
    if (has_disk_control_ && disk_cb_.get_image_label) {
        char buf[256] = {};
        if (disk_cb_.get_image_label(idx, buf, sizeof(buf)) && buf[0]) {
            return std::string(buf);
        }
    }
    if (has_disk_control_ && disk_cb_.get_image_path) {
        char buf[512] = {};
        if (disk_cb_.get_image_path(idx, buf, sizeof(buf)) && buf[0]) {
            return fs::path(buf).stem().string();
        }
    }
    return "Disc " + std::to_string(idx + 1);
}

bool LibretroCore::switch_disc(unsigned idx) {
    if (!has_disk_control_ || !disk_cb_.set_eject_state || !disk_cb_.set_image_index) return false;
    if (idx >= disc_count()) return false;
    bool was_ejected = disk_cb_.get_eject_state ? disk_cb_.get_eject_state() : false;
    if (!was_ejected) disk_cb_.set_eject_state(true);
    bool ok = disk_cb_.set_image_index(idx);
    disk_cb_.set_eject_state(false);
    return ok;
}

const std::vector<ControllerType>& LibretroCore::controller_types(unsigned port) const {
    static const std::vector<ControllerType> kEmpty;
    return (port < controller_types_.size()) ? controller_types_[port] : kEmpty;
}

void LibretroCore::set_controller_device(unsigned port, unsigned device_id) {
    if (game_loaded_ && fn_set_controller_port_device_) {
        fn_set_controller_port_device_(port, device_id);
    }
}

// --- Static C trampolines ---

bool LibretroCore::cb_environment(unsigned cmd, void* data) {
    return active_ ? active_->handle_environment(cmd, data) : false;
}

void LibretroCore::cb_video_refresh(const void* data, unsigned width, unsigned height, size_t pitch) {
    if (active_ && active_->on_video) active_->on_video(data, width, height, pitch);
}

void LibretroCore::cb_audio_sample(int16_t left, int16_t right) {
    if (active_ && active_->on_audio_sample) active_->on_audio_sample(left, right);
}

size_t LibretroCore::cb_audio_sample_batch(const int16_t* data, size_t frames) {
    if (active_ && active_->on_audio_batch) return active_->on_audio_batch(data, frames);
    return frames;
}

void LibretroCore::cb_input_poll() {
    if (active_ && active_->on_input_poll) active_->on_input_poll();
}

int16_t LibretroCore::cb_input_state(unsigned port, unsigned device, unsigned index, unsigned id) {
    if (active_ && active_->on_input_state) return active_->on_input_state(port, device, index, id);
    return 0;
}

void LibretroCore::cb_log(enum retro_log_level level, const char* fmt, ...) {
    if (!active_) return;
    if (level < RETRO_LOG_WARN && !active_->debug_logs_) return;
    const char* tag = "INFO";
    switch (level) {
        case RETRO_LOG_DEBUG: tag = "DEBUG"; break;
        case RETRO_LOG_INFO:  tag = "INFO"; break;
        case RETRO_LOG_WARN:  tag = "WARN"; break;
        case RETRO_LOG_ERROR: tag = "ERROR"; break;
        default: break;
    }
    std::fprintf(stderr, "[core:%s] ", tag);
    va_list ap;
    va_start(ap, fmt);
    std::vfprintf(stderr, fmt, ap);
    va_end(ap);
}

bool LibretroCore::cb_set_rumble(unsigned port, enum retro_rumble_effect effect, uint16_t strength) {
    if (active_ && active_->on_rumble) return active_->on_rumble(port, effect, strength);
    return false;
}

uintptr_t LibretroCore::cb_get_current_fb() {
    if (active_ && active_->on_get_hw_framebuffer) return active_->on_get_hw_framebuffer();
    return 0;
}

retro_proc_address_t LibretroCore::cb_get_proc_address(const char* sym) {
    return reinterpret_cast<retro_proc_address_t>(SDL_GL_GetProcAddress(sym));
}

bool LibretroCore::handle_environment(unsigned cmd, void* data) {
    switch (cmd) {
        case RETRO_ENVIRONMENT_SET_ROTATION: {
            if (!data) return false;
            rotation_ = (*static_cast<const unsigned*>(data)) & 3u;
            return true;
        }
        case RETRO_ENVIRONMENT_GET_OVERSCAN: {
            if (!data) return false;
            *static_cast<bool*>(data) = false;
            return true;
        }
        case RETRO_ENVIRONMENT_GET_CAN_DUPE: {
            if (!data) return false;
            *static_cast<bool*>(data) = true;
            return true;
        }
        case RETRO_ENVIRONMENT_SET_MESSAGE: {
            if (!data) return false;
            const auto* m = static_cast<const retro_message*>(data);
            if (m->msg && *m->msg && on_message) on_message(m->msg, m->frames);
            return true;
        }
        case RETRO_ENVIRONMENT_SET_MESSAGE_EXT: {
            if (!data) return false;
            const auto* m = static_cast<const retro_message_ext*>(data);
            if (m->msg && *m->msg && on_message) {
                unsigned frames = std::max(60u, (m->duration * 60u) / 1000u);
                on_message(m->msg, frames);
            }
            return true;
        }
        case RETRO_ENVIRONMENT_SHUTDOWN: {
            shutdown_requested_ = true;
            return true;
        }
        case RETRO_ENVIRONMENT_SET_PERFORMANCE_LEVEL: {
            return true;
        }
        case RETRO_ENVIRONMENT_GET_SYSTEM_DIRECTORY: {
            if (!data) return false;
            *static_cast<const char**>(data) = cfg_.bios_dir.c_str();
            return true;
        }
        case RETRO_ENVIRONMENT_GET_SAVE_DIRECTORY: {
            if (!data) return false;
            *static_cast<const char**>(data) = cfg_.saves_dir.c_str();
            return true;
        }
        case RETRO_ENVIRONMENT_GET_CORE_ASSETS_DIRECTORY: {
            // Note: RETRO_ENVIRONMENT_GET_CONTENT_DIRECTORY is an alias for this command (30).
            if (!data) return false;
            *static_cast<const char**>(data) = cfg_.bios_dir.c_str();
            return true;
        }
        case RETRO_ENVIRONMENT_GET_LIBRETRO_PATH: {
            if (!data) return false;
            *static_cast<const char**>(data) = cfg_.core_so_path.c_str();
            return true;
        }
        case RETRO_ENVIRONMENT_GET_USERNAME: {
            if (!data) return false;
            *static_cast<const char**>(data) = "romakase";
            return true;
        }
        case RETRO_ENVIRONMENT_GET_LANGUAGE: {
            if (!data) return false;
            *static_cast<unsigned*>(data) = RETRO_LANGUAGE_ENGLISH;
            return true;
        }
        case RETRO_ENVIRONMENT_SET_PIXEL_FORMAT: {
            if (!data) return false;
            auto fmt = *static_cast<const retro_pixel_format*>(data);
            if (fmt != RETRO_PIXEL_FORMAT_0RGB1555 &&
                fmt != RETRO_PIXEL_FORMAT_XRGB8888 &&
                fmt != RETRO_PIXEL_FORMAT_RGB565) {
                return false;
            }
            pixel_format_ = fmt;
            return true;
        }
        case RETRO_ENVIRONMENT_SET_INPUT_DESCRIPTORS: {
            input_descs_.clear();
            if (!data) return true;
            const auto* d = static_cast<const retro_input_descriptor*>(data);
            for (; d->description != nullptr; ++d) {
                input_descs_.push_back({d->port, d->device, d->index, d->id, d->description});
            }
            return true;
        }
        case RETRO_ENVIRONMENT_SET_CONTROLLER_INFO: {
            controller_types_.clear();
            if (!data) return true;
            const auto* info = static_cast<const retro_controller_info*>(data);
            for (unsigned p = 0; info[p].types != nullptr && p < 8; ++p) {
                std::vector<ControllerType> types;
                for (unsigned i = 0; i < info[p].num_types; ++i) {
                    const auto& t = info[p].types[i];
                    types.push_back({t.desc ? t.desc : "Controller", t.id});
                }
                controller_types_.push_back(std::move(types));
            }
            return true;
        }
        case RETRO_ENVIRONMENT_SET_DISK_CONTROL_INTERFACE: {
            if (!data) {
                has_disk_control_ = false;
                disk_cb_ = {};
                return true;
            }
            const auto* cb = static_cast<const retro_disk_control_callback*>(data);
            disk_cb_ = {};
            disk_cb_.set_eject_state = cb->set_eject_state;
            disk_cb_.get_eject_state = cb->get_eject_state;
            disk_cb_.get_image_index = cb->get_image_index;
            disk_cb_.set_image_index = cb->set_image_index;
            disk_cb_.get_num_images = cb->get_num_images;
            disk_cb_.replace_image_index = cb->replace_image_index;
            disk_cb_.add_image_index = cb->add_image_index;
            has_disk_control_ = true;
            return true;
        }
        case RETRO_ENVIRONMENT_SET_DISK_CONTROL_EXT_INTERFACE: {
            if (!data) {
                has_disk_control_ = false;
                disk_cb_ = {};
                return true;
            }
            disk_cb_ = *static_cast<const retro_disk_control_ext_callback*>(data);
            has_disk_control_ = true;
            return true;
        }
        case RETRO_ENVIRONMENT_GET_DISK_CONTROL_INTERFACE_VERSION: {
            if (!data) return false;
            *static_cast<unsigned*>(data) = 1;
            return true;
        }
        case RETRO_ENVIRONMENT_GET_PREFERRED_HW_RENDER: {
            if (!data || !allow_hw_render_) return false;
#if defined(__aarch64__) || defined(__arm__)
            *static_cast<unsigned*>(data) = RETRO_HW_CONTEXT_OPENGLES3;
#else
            *static_cast<unsigned*>(data) = RETRO_HW_CONTEXT_OPENGL_CORE;
#endif
            return true;
        }
        case RETRO_ENVIRONMENT_SET_HW_RENDER: {
            if (!data || !allow_hw_render_) return false;
            auto* cb = static_cast<retro_hw_render_callback*>(data);
            switch (cb->context_type) {
                case RETRO_HW_CONTEXT_OPENGL_CORE:
                case RETRO_HW_CONTEXT_OPENGL:
                case RETRO_HW_CONTEXT_OPENGLES3:
                case RETRO_HW_CONTEXT_OPENGLES2:
                case RETRO_HW_CONTEXT_OPENGLES_VERSION:
                    cb->get_current_framebuffer = &LibretroCore::cb_get_current_fb;
                    cb->get_proc_address = &LibretroCore::cb_get_proc_address;
                    hw_render_ = *cb;
                    hw_render_enabled_ = true;
                    return true;
                default:
                    // Decline Vulkan/D3D so cores like beetle-psx-hw fall back to OpenGL Core or software.
                    return false;
            }
        }
        case RETRO_ENVIRONMENT_SET_HW_SHARED_CONTEXT: {
            return allow_hw_render_;
        }
        case RETRO_ENVIRONMENT_GET_VARIABLE: {
            if (!data) return false;
            auto* v = static_cast<retro_variable*>(data);
            if (!v->key) {
                v->value = nullptr;
                return false;
            }
            auto it = opt_values_.find(v->key);
            if (it != opt_values_.end()) {
                v->value = it->second.c_str();
                return true;
            }
            v->value = nullptr;
            return false;
        }
        case RETRO_ENVIRONMENT_GET_VARIABLE_UPDATE: {
            if (!data) return false;
            *static_cast<bool*>(data) = options_dirty_;
            options_dirty_ = false;
            return true;
        }
        case RETRO_ENVIRONMENT_SET_VARIABLES: {
            if (!data) return true;
            const auto* vars = static_cast<const retro_variable*>(data);
            for (; vars->key != nullptr; ++vars) {
                CoreOption opt;
                opt.key = vars->key;
                std::string spec = vars->value ? vars->value : "";
                size_t semi = spec.find(';');
                if (semi != std::string::npos) {
                    opt.desc = trim(spec.substr(0, semi));
                    std::string rest = trim(spec.substr(semi + 1));
                    size_t pos = 0;
                    while (pos < rest.size()) {
                        size_t bar = rest.find('|', pos);
                        std::string item = trim(bar == std::string::npos ? rest.substr(pos) : rest.substr(pos, bar - pos));
                        if (!item.empty()) opt.values.emplace_back(item, item);
                        if (bar == std::string::npos) break;
                        pos = bar + 1;
                    }
                } else {
                    opt.desc = opt.key;
                }
                if (!opt.values.empty()) opt.default_value = opt.values[0].first;
                register_option(std::move(opt));
            }
            return true;
        }
        case RETRO_ENVIRONMENT_GET_CORE_OPTIONS_VERSION: {
            if (!data) return false;
            *static_cast<unsigned*>(data) = 2;
            return true;
        }
        case RETRO_ENVIRONMENT_SET_CORE_OPTIONS:
        case RETRO_ENVIRONMENT_SET_CORE_OPTIONS_INTL: {
            if (!data) return true;
            const retro_core_option_definition* defs = (cmd == RETRO_ENVIRONMENT_SET_CORE_OPTIONS)
                ? static_cast<const retro_core_option_definition*>(data)
                : static_cast<const retro_core_options_intl*>(data)->us;
            if (!defs) return true;
            for (; defs->key != nullptr; ++defs) {
                CoreOption opt;
                opt.key = defs->key;
                opt.desc = defs->desc ? defs->desc : defs->key;
                opt.info = defs->info ? defs->info : "";
                opt.default_value = defs->default_value ? defs->default_value : "";
                for (size_t i = 0; i < RETRO_NUM_CORE_OPTION_VALUES_MAX; ++i) {
                    if (!defs->values[i].value) break;
                    std::string val = defs->values[i].value;
                    std::string lbl = defs->values[i].label ? defs->values[i].label : val;
                    opt.values.emplace_back(std::move(val), std::move(lbl));
                }
                register_option(std::move(opt));
            }
            return true;
        }
        case RETRO_ENVIRONMENT_SET_CORE_OPTIONS_V2:
        case RETRO_ENVIRONMENT_SET_CORE_OPTIONS_V2_INTL: {
            if (!data) return true;
            const retro_core_options_v2* v2 = (cmd == RETRO_ENVIRONMENT_SET_CORE_OPTIONS_V2)
                ? static_cast<const retro_core_options_v2*>(data)
                : static_cast<const retro_core_options_v2_intl*>(data)->us;
            if (!v2 || !v2->definitions) return true;
            std::unordered_map<std::string, std::string> cat_names;
            if (v2->categories) {
                for (const auto* c = v2->categories; c->key != nullptr; ++c) {
                    cat_names[c->key] = c->desc ? c->desc : c->key;
                }
            }
            for (const auto* d = v2->definitions; d->key != nullptr; ++d) {
                CoreOption opt;
                opt.key = d->key;
                opt.desc = (d->desc_categorized && *d->desc_categorized)
                    ? d->desc_categorized
                    : (d->desc ? d->desc : d->key);
                opt.info = d->info ? d->info : "";
                if (d->category_key && cat_names.count(d->category_key)) {
                    opt.category = cat_names[d->category_key];
                }
                opt.default_value = d->default_value ? d->default_value : "";
                for (size_t i = 0; i < RETRO_NUM_CORE_OPTION_VALUES_MAX; ++i) {
                    if (!d->values[i].value) break;
                    std::string val = d->values[i].value;
                    std::string lbl = d->values[i].label ? d->values[i].label : val;
                    opt.values.emplace_back(std::move(val), std::move(lbl));
                }
                register_option(std::move(opt));
            }
            return true;
        }
        case RETRO_ENVIRONMENT_SET_CORE_OPTIONS_DISPLAY: {
            if (!data) return false;
            const auto* d = static_cast<const retro_core_option_display*>(data);
            if (d->key) {
                auto it = opt_index_.find(d->key);
                if (it != opt_index_.end()) {
                    options_[it->second].visible = d->visible;
                }
            }
            return true;
        }
        case RETRO_ENVIRONMENT_SET_CORE_OPTIONS_UPDATE_DISPLAY_CALLBACK: {
            if (!data) {
                opt_display_cb_ = nullptr;
                return true;
            }
            opt_display_cb_ = static_cast<const retro_core_options_update_display_callback*>(data)->callback;
            return true;
        }
        case RETRO_ENVIRONMENT_GET_LOG_INTERFACE: {
            if (!data) return false;
            static_cast<retro_log_callback*>(data)->log = &LibretroCore::cb_log;
            return true;
        }
        case RETRO_ENVIRONMENT_GET_PERF_INTERFACE: {
            if (!data) return false;
            auto* cb = static_cast<retro_perf_callback*>(data);
            cb->get_time_usec = &cb_perf_get_time_usec;
            cb->get_cpu_features = &cb_perf_get_cpu_features;
            cb->get_perf_counter = &cb_perf_get_counter;
            cb->perf_register = &cb_perf_register;
            cb->perf_start = &cb_perf_start;
            cb->perf_stop = &cb_perf_stop;
            cb->perf_log = &cb_perf_log;
            return true;
        }
        case kRetroEnvGetClearAllThreadWaitsCb: {
            if (!data) return false;
            *static_cast<retro_environment_t*>(data) = &cb_clear_all_thread_waits;
            return true;
        }
        case RETRO_ENVIRONMENT_GET_RUMBLE_INTERFACE: {
            if (!data) return false;
            static_cast<retro_rumble_interface*>(data)->set_rumble_state = &LibretroCore::cb_set_rumble;
            return true;
        }
        case RETRO_ENVIRONMENT_GET_INPUT_DEVICE_CAPABILITIES: {
            if (!data) return false;
            *static_cast<uint64_t*>(data) =
                (1ULL << RETRO_DEVICE_JOYPAD) |
                (1ULL << RETRO_DEVICE_ANALOG) |
                (1ULL << RETRO_DEVICE_KEYBOARD) |
                (1ULL << RETRO_DEVICE_MOUSE);
            return true;
        }
        case RETRO_ENVIRONMENT_SET_KEYBOARD_CALLBACK: {
            if (!data) return false;
            keyboard_event_ = static_cast<const retro_keyboard_callback*>(data)->callback;
            return true;
        }
        case RETRO_ENVIRONMENT_GET_INPUT_BITMASKS: {
            return true;
        }
        case RETRO_ENVIRONMENT_SET_GEOMETRY: {
            if (!data) return false;
            const auto* g = static_cast<const retro_game_geometry*>(data);
            av_info_.geometry.base_width = g->base_width;
            av_info_.geometry.base_height = g->base_height;
            av_info_.geometry.aspect_ratio = g->aspect_ratio;
            if (g->max_width > av_info_.geometry.max_width) av_info_.geometry.max_width = g->max_width;
            if (g->max_height > av_info_.geometry.max_height) av_info_.geometry.max_height = g->max_height;
            if (on_geometry_changed) on_geometry_changed(av_info_.geometry);
            return true;
        }
        case RETRO_ENVIRONMENT_SET_SYSTEM_AV_INFO: {
            if (!data) return false;
            av_info_ = *static_cast<const retro_system_av_info*>(data);
            if (av_info_.timing.fps <= 1.0) av_info_.timing.fps = 60.0;
            if (av_info_.timing.sample_rate <= 100.0) av_info_.timing.sample_rate = 44100.0;
            if (on_av_info_changed) on_av_info_changed(av_info_);
            return true;
        }
        case RETRO_ENVIRONMENT_GET_AUDIO_VIDEO_ENABLE: {
            if (!data) return false;
            *static_cast<int*>(data) = av_enable_mask_;
            return true;
        }
        case RETRO_ENVIRONMENT_GET_FASTFORWARDING: {
            if (!data) return false;
            *static_cast<bool*>(data) = fast_forwarding_;
            return true;
        }
        case RETRO_ENVIRONMENT_SET_FASTFORWARDING_OVERRIDE: {
            // A core asks with no data if the player supports this command.
            if (data) wants_fast_forward_ = static_cast<const retro_fastforwarding_override*>(data)->fastforward;
            return true;
        }
        case RETRO_ENVIRONMENT_SET_SERIALIZATION_QUIRKS: {
            if (!data) return false;
            serialization_quirks_ = *static_cast<const uint64_t*>(data);
            return true;
        }
        case RETRO_ENVIRONMENT_SET_SUPPORT_NO_GAME:
        case RETRO_ENVIRONMENT_SET_MEMORY_MAPS:
        case RETRO_ENVIRONMENT_SET_SUBSYSTEM_INFO:
        case RETRO_ENVIRONMENT_SET_MINIMUM_AUDIO_LATENCY:
            return true;
        case RETRO_ENVIRONMENT_SET_SUPPORT_ACHIEVEMENTS:
            return false;
        default:
            return false;
    }
}

} // namespace rk
