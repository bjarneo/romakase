#pragma once

#include "archive.hpp"
#include "configgen.hpp"
#include "libretro.h"

#include <cstddef>
#include <cstdint>
#include <functional>
#include <map>
#include <string>
#include <unordered_map>
#include <utility>
#include <vector>

namespace rk {

struct CoreOption {
    std::string key;
    std::string desc;
    std::string info;
    std::string category;
    std::string default_value;
    std::vector<std::pair<std::string, std::string>> values; // (value, label)
    bool visible = true;
};

struct InputDesc {
    unsigned port = 0;
    unsigned device = 0;
    unsigned index = 0;
    unsigned id = 0;
    std::string description;
};

struct ControllerType {
    std::string desc;
    unsigned id = 0;
};

class LibretroCore {
public:
    LibretroCore();
    ~LibretroCore();

    LibretroCore(const LibretroCore&) = delete;
    LibretroCore& operator=(const LibretroCore&) = delete;

    // External frontend hooks installed before load()
    std::function<void(const void* data, unsigned width, unsigned height, size_t pitch)> on_video;
    std::function<void(int16_t left, int16_t right)> on_audio_sample;
    std::function<size_t(const int16_t* data, size_t frames)> on_audio_batch;
    std::function<void()> on_input_poll;
    std::function<int16_t(unsigned port, unsigned device, unsigned index, unsigned id)> on_input_state;
    std::function<bool(unsigned port, retro_rumble_effect effect, uint16_t strength)> on_rumble;
    std::function<uintptr_t()> on_get_hw_framebuffer;
    std::function<void(const retro_game_geometry& geom)> on_geometry_changed;
    std::function<void(const retro_system_av_info& av)> on_av_info_changed;
    std::function<void(const std::string& msg, unsigned frames)> on_message;

    // Loads .so, resolves symbols, initializes core, extracts/loads ROM, and populates av_info & hw_render.
    bool load(const PlayerConfig& cfg, bool allow_hw_render, std::string& err);

    // Invokes hw_render.context_reset() after the matching GL context + FBO are ready.
    void hw_context_reset();
    // Invokes hw_render.context_destroy() while the GL context is still current.
    void hw_context_destroy();

    // Clean shutdown: unload_game -> deinit -> dlclose.
    void unload();

    void run_frame();
    void reset();

    // Serialization (save states, rewind, run-ahead)
    size_t serialize_size() const;
    bool serialize(void* data, size_t size) const;
    bool unserialize(const void* data, size_t size) const;

    // Battery SRAM / RTC memory
    void* memory_data(unsigned id) const;
    size_t memory_size(unsigned id) const;

    // Core options (live editing + persistence)
    const std::vector<CoreOption>& options() const { return options_; }
    std::string get_option_value(const std::string& key) const;
    bool set_option_value(const std::string& key, const std::string& value);
    bool save_core_options() const;

    // Multi-disc control (PSX, Sega CD, PCE-CD, FDS)
    bool has_disk_control() const { return has_disk_control_; }
    unsigned disc_count() const;
    unsigned current_disc() const;
    std::string disc_label(unsigned idx) const;
    bool switch_disc(unsigned idx);

    // Controller port device types
    const std::vector<ControllerType>& controller_types(unsigned port) const;
    void set_controller_device(unsigned port, unsigned device_id);

    // A core of a computer (DOS, Commodore 64, Amiga) takes each key itself.
    bool has_keyboard() const { return keyboard_event_ != nullptr; }
    void key_event(bool down, unsigned key, uint16_t modifiers) const;

    // Input descriptors for controls sheet
    const std::vector<InputDesc>& input_descriptors() const { return input_descs_; }

    // Runtime state / metadata
    const retro_system_info& system_info() const { return sys_info_; }
    const retro_system_av_info& av_info() const { return av_info_; }
    retro_pixel_format pixel_format() const { return pixel_format_; }
    unsigned rotation() const { return rotation_; }
    bool hw_render_enabled() const { return hw_render_enabled_; }
    const retro_hw_render_callback& hw_render() const { return hw_render_; }
    bool shutdown_requested() const { return shutdown_requested_; }
    uint64_t serialization_quirks() const { return serialization_quirks_; }

    void set_av_enable_mask(int mask) { av_enable_mask_ = mask; }
    void set_fast_forwarding(bool ff) { fast_forwarding_ = ff; }
    // A computer core asks for this while the machine reads a disk or a tape.
    bool wants_fast_forward() const { return wants_fast_forward_; }

private:
    static LibretroCore* active_;

    // Static C trampolines registered with the libretro core
    static bool cb_environment(unsigned cmd, void* data);
    static void cb_video_refresh(const void* data, unsigned width, unsigned height, size_t pitch);
    static void cb_audio_sample(int16_t left, int16_t right);
    static size_t cb_audio_sample_batch(const int16_t* data, size_t frames);
    static void cb_input_poll();
    static int16_t cb_input_state(unsigned port, unsigned device, unsigned index, unsigned id);
    static void cb_log(enum retro_log_level level, const char* fmt, ...);
    static bool cb_set_rumble(unsigned port, enum retro_rumble_effect effect, uint16_t strength);
    static uintptr_t cb_get_current_fb();
    static retro_proc_address_t cb_get_proc_address(const char* sym);

    bool handle_environment(unsigned cmd, void* data);
    void load_persisted_options();
    void register_option(CoreOption opt);
    void update_option_visibility();

    void* dl_handle_ = nullptr;
    bool wants_fast_forward_ = false;
    retro_keyboard_event_t keyboard_event_ = nullptr;
    bool inited_ = false;
    bool game_loaded_ = false;
    bool hw_context_live_ = false;
    bool allow_hw_render_ = true;

    // Resolved libretro symbols
    unsigned (*fn_api_version_)() = nullptr;
    void (*fn_get_system_info_)(struct retro_system_info*) = nullptr;
    void (*fn_get_system_av_info_)(struct retro_system_av_info*) = nullptr;
    void (*fn_set_environment_)(retro_environment_t) = nullptr;
    void (*fn_set_video_refresh_)(retro_video_refresh_t) = nullptr;
    void (*fn_set_audio_sample_)(retro_audio_sample_t) = nullptr;
    void (*fn_set_audio_sample_batch_)(retro_audio_sample_batch_t) = nullptr;
    void (*fn_set_input_poll_)(retro_input_poll_t) = nullptr;
    void (*fn_set_input_state_)(retro_input_state_t) = nullptr;
    void (*fn_init_)() = nullptr;
    void (*fn_deinit_)() = nullptr;
    void (*fn_reset_)() = nullptr;
    void (*fn_run_)() = nullptr;
    bool (*fn_load_game_)(const struct retro_game_info*) = nullptr;
    void (*fn_unload_game_)() = nullptr;
    void (*fn_set_controller_port_device_)(unsigned, unsigned) = nullptr;
    size_t (*fn_serialize_size_)() = nullptr;
    bool (*fn_serialize_)(void*, size_t) = nullptr;
    bool (*fn_unserialize_)(const void*, size_t) = nullptr;
    void* (*fn_get_memory_data_)(unsigned) = nullptr;
    size_t (*fn_get_memory_size_)(unsigned) = nullptr;

    PlayerConfig cfg_;
    LoadedRom loaded_rom_;
    std::string content_dir_;

    retro_system_info sys_info_{};
    retro_system_av_info av_info_{};
    retro_pixel_format pixel_format_ = RETRO_PIXEL_FORMAT_0RGB1555;
    unsigned rotation_ = 0;

    bool hw_render_enabled_ = false;
    retro_hw_render_callback hw_render_{};

    // Core options (std::map guarantees stable c_str() pointers for GET_VARIABLE)
    std::vector<CoreOption> options_;
    std::unordered_map<std::string, size_t> opt_index_;
    std::map<std::string, std::string> opt_values_;
    std::map<std::string, std::string> persisted_opts_;
    bool options_dirty_ = false;
    retro_core_options_update_display_callback_t opt_display_cb_ = nullptr;

    // Disc control
    bool has_disk_control_ = false;
    retro_disk_control_ext_callback disk_cb_{};

    // Input metadata
    std::vector<InputDesc> input_descs_;
    std::vector<std::vector<ControllerType>> controller_types_;

    int av_enable_mask_ = 1 | 2;
    bool fast_forwarding_ = false;
    bool shutdown_requested_ = false;
    uint64_t serialization_quirks_ = 0;
    bool debug_logs_ = false;
};

} // namespace rk
