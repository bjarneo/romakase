#include "ui.hpp"
#include "launcher.hpp"

#include <algorithm>
#include <cctype>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <ctime>
#include <filesystem>

namespace fs = std::filesystem;

namespace rk {

namespace {

constexpr float kBandY = 468.0f;
constexpr float kTitleY = 792.0f;
constexpr float kDetailsY = 872.0f;
constexpr float kHeaderH = 88.0f;
constexpr float kFooterY = 980.0f;
constexpr float kSpineAngleRad = -77.6f * 3.14159265f / 180.0f;
constexpr double kScreensaverSeconds = 600.0;

constexpr int kOskRows = 5;
constexpr const char* kOskLower[4] = {
    "1234567890-=",
    "qwertyuiop[]",
    "asdfghjkl;'/",
    "zxcvbnm,._@#",
};
constexpr const char* kOskUpper[4] = {
    "!@#$%^&*()_+",
    "QWERTYUIOP{}",
    "ASDFGHJKL:\"?",
    "ZXCVBNM<>~`\\",
};
constexpr const char* kOskActionLabels[5] = {"SHIFT", "SPACE", "DEL", "CONNECT", "CANCEL"};

constexpr int kSearchKeyRows = 5;
constexpr const char* kSearchKeys[4] = {
    "1234567890",
    "qwertyuiop",
    "asdfghjkl-",
    "zxcvbnm.'!",
};
constexpr const char* kSearchActionLabels[4] = {"SPACE", "DEL", "CLEAR", "RESULTS"};

struct PickerGeom {
    float cx;
    float card_w;
    float card_h;
    float slice_w;
    float slice_h;
    float gap;
    int side_slots; // 3 on 16:9, 2 on 4:3, 1 on 1:1
};

PickerGeom compute_picker_geom(float vw, float boost) {
    PickerGeom g;
    g.cx = vw * 0.5f;
    if (vw < 1260.0f) {
        // 1:1 handhelds (e.g. RG CubeXX 720x720)
        g.card_w = 618.0f;
        g.card_h = 458.0f;
        g.slice_h = 326.0f;
        g.gap = 18.0f;
        g.side_slots = 1;
    } else if (vw < 1660.0f) {
        // 4:3 and 3:2 handhelds (e.g. RG35XX 640x480, RG34XX 720x480)
        g.card_w = 682.0f;
        g.card_h = 474.0f;
        g.slice_h = 342.0f;
        g.gap = 18.0f;
        g.side_slots = 2;
    } else {
        // 16:10 and 16:9 TVs/monitors
        g.card_w = 746.0f;
        g.card_h = 496.0f;
        g.slice_h = 380.0f;
        g.gap = 16.0f;
        g.side_slots = 3;
    }
    g.card_w *= 1 + 0.08f * boost;
    g.card_h *= 1 + 0.08f * boost;
    g.slice_h *= 1 + 0.08f * boost;
    // Keep a complete outer slice on 16:10 panels and widen it on wide TVs.
    g.slice_w = (vw - g.card_w - 2 * g.gap * g.side_slots -
                 GlRenderer::SLOPE * g.slice_h - 64) / (2 * g.side_slots);
    return g;
}

float slot_center_x(const PickerGeom& g, float pos) {
    float s = pos < 0.0f ? -1.0f : (pos > 0.0f ? 1.0f : 0.0f);
    float a = std::abs(pos);
    float first_step = g.card_w * 0.5f + g.gap + g.slice_w * 0.5f;
    float next_step = g.slice_w + g.gap;
    if (a <= 1.0f) return g.cx + s * a * first_step;
    return g.cx + s * (first_step + (a - 1.0f) * next_step);
}

int wrap_index(int i, int n) {
    if (n <= 0) return 0;
    int r = i % n;
    return r < 0 ? r + n : r;
}

std::string lowercase_ascii(std::string s) {
    for (char& c : s) c = static_cast<char>(std::tolower(static_cast<unsigned char>(c)));
    return s;
}

// A small pixel icon uses the same whole-pixel grid as the wordmark.
template<size_t N>
void draw_icon(GlRenderer& renderer, const char* const (&rows)[N], float x, float y, float size, Color ink) {
    const float pitch = std::max(1.0f, std::round(size * renderer.dpi_scale() / N)) / renderer.dpi_scale();
    const float top = y - N * pitch / 2;
    for (size_t row = 0; row < N; ++row) {
        const char* line = rows[row];
        for (int i = 0; line[i];) {
            if (line[i] != '#') { ++i; continue; }
            const int start = i;
            while (line[i] == '#') ++i;
            renderer.draw_rect(x + start * pitch, top + row * pitch, (i - start) * pitch, pitch, ink);
        }
    }
}

constexpr const char* kPad[] = {
    "..###.....###..", ".#############.", ".##.#######.##.", "##...####.#####",
    "###.#######.###", "#####.....#####", "####.......####", ".##.........##."
};
constexpr const char* kStar[] = {
    "....#....", "...###...", "#########", ".#######.", "..#####..", "..#####..", ".###.###.", ".#.....#."
};

} // namespace

RomakaseUi::RomakaseUi(Paths paths, GlRenderer& renderer, FontManager& fonts,
                       TextureCache& textures, AudioPlayer& audio)
    : paths_(std::move(paths)), renderer_(renderer), fonts_(fonts),
      textures_(textures), audio_(audio) {}

RomakaseUi::~RomakaseUi() = default;

const Scheme& RomakaseUi::scheme() const {
    return all_schemes()[static_cast<size_t>(scheme_idx_)];
}

std::string RomakaseUi::scene_path(const std::string& scene_name) const {
    return (fs::path(paths_.scenes_dir) / (scene_name + ".webp")).string();
}

std::string RomakaseUi::logo_path(const std::string& logo_name) const {
    return (fs::path(paths_.logos_dir) / (logo_name + ".png")).string();
}

std::string RomakaseUi::webdrop_url() const {
    return lan_ip_.empty() ? ("http://" + mdns_host_) : ("http://" + lan_ip_);
}

void RomakaseUi::refresh_qr() {
    mdns_host_ = get_mdns_host();
    encode_qr_code(webdrop_url(), webdrop_qr_);
}

void RomakaseUi::load_settings(const std::string& initial_scheme_override) {
    conf_.load(paths_.conf_path);

    std::string scheme_id = initial_scheme_override;
    if (scheme_id.empty()) scheme_id = conf_.get("ui", "", "scheme");
    if (!scheme_id.empty()) scheme_idx_ = find_scheme_index(scheme_id);

    std::string music_val = lowercase_ascii(conf_.get("ui", "", "music"));
    music_enabled_ = !(music_val == "0" || music_val == "false" || music_val == "no" || music_val == "off");
}

void RomakaseUi::init_library(ViewMode initial_view) {
    state_.load(paths_.state_path);
    lan_ip_ = get_lan_ip();
    refresh_qr();
    battery_pct_ = read_battery_percent(battery_charging_);
    rescan_library();
    watcher_.reset(paths_.roms_dir);

    if (!state_.last_system.empty()) {
        for (int i = 0; i < static_cast<int>(systems_.size()); ++i) {
            if (systems_[i].def.id == state_.last_system) {
                selected_sys_ = i;
                break;
            }
        }
    }

    if (initial_view == ViewMode::Gamelist && !systems_.empty()) {
        view_ = ViewMode::Gamelist;
        rebuild_game_filter();
    } else {
        view_ = ViewMode::System;
    }
}

void RomakaseUi::rescan_library() {
    std::string prev_sys_id;
    std::string prev_game_file;
    if (!systems_.empty() && selected_sys_ >= 0 && selected_sys_ < static_cast<int>(systems_.size())) {
        prev_sys_id = systems_[selected_sys_].def.id;
        const auto& games = systems_[selected_sys_].games;
        int sg = systems_[selected_sys_].selected_game;
        if (sg >= 0 && sg < static_cast<int>(games.size())) {
            prev_game_file = games[sg].filename;
        }
    }

    systems_ = scan_library(paths_, state_);
    if (systems_.empty()) {
        selected_sys_ = 0;
        view_ = ViewMode::System;
        filtered_games_.clear();
        selected_filtered_pos_ = 0;
        return;
    }

    selected_sys_ = 0;
    for (int i = 0; i < static_cast<int>(systems_.size()); ++i) {
        if (systems_[i].def.id == prev_sys_id) {
            selected_sys_ = i;
            if (!prev_game_file.empty()) {
                for (int g = 0; g < static_cast<int>(systems_[i].games.size()); ++g) {
                    if (systems_[i].games[g].filename == prev_game_file) {
                        systems_[i].selected_game = g;
                        break;
                    }
                }
            }
            break;
        }
    }

    rebuild_game_filter();
}

void RomakaseUi::preload_visible_sync() {
    if (systems_.empty()) {
        textures_.get_sync(scene_path("sushi-bar"), true, true);
        return;
    }
    int n = static_cast<int>(systems_.size());
    for (int k = -3; k <= 3; ++k) {
        const auto& sys = systems_[wrap_index(selected_sys_ + k, n)];
        textures_.get_sync(scene_path(sys.def.scene), true, true);
        if (sys.def.id == "recent" && !sys.games.empty()) textures_.get_sync(sys.games.front().cover_path, false);
    }
    const auto& cur = systems_[selected_sys_];
    if (cur.def.id != "romakase") textures_.get_sync(logo_path(cur.def.logo), false, true);
    if (view_ == ViewMode::Gamelist && !filtered_games_.empty()) {
        const int n = static_cast<int>(filtered_games_.size());
        for (int i = -std::min(n / 2, 3); i <= std::min(n / 2, 3); ++i) {
            const auto& g = cur.games[filtered_games_[wrap_index(selected_filtered_pos_ + i, n)]];
            if (!g.cover_path.empty()) textures_.get_sync(g.cover_path, false, false);
        }
    }
}

void RomakaseUi::rebuild_game_filter() {
    filtered_games_.clear();
    favorite_count_ = 0;
    selected_filtered_pos_ = 0;
    if (systems_.empty()) return;

    auto& sys = systems_[selected_sys_];
    for (int i = 0; i < static_cast<int>(sys.games.size()); ++i) {
        if (sys.games[i].favorite) ++favorite_count_;
        if (!favorites_only_ || sys.games[i].favorite) filtered_games_.push_back(i);
    }
    if (filtered_games_.empty() && favorites_only_) {
        favorites_only_ = false;
        for (int i = 0; i < static_cast<int>(sys.games.size()); ++i) filtered_games_.push_back(i);
    }
    for (int p = 0; p < static_cast<int>(filtered_games_.size()); ++p) {
        if (filtered_games_[p] == sys.selected_game) {
            selected_filtered_pos_ = p;
            return;
        }
    }
    if (!filtered_games_.empty()) sys.selected_game = filtered_games_[0];
}

void RomakaseUi::select_system(int new_index, int delta_hint) {
    if (systems_.empty()) return;
    int n = static_cast<int>(systems_.size());
    int wrapped = wrap_index(new_index, n);
    if (wrapped == selected_sys_) return;
    selected_sys_ = wrapped;
    if (n > 1) {
        sys_anim_ = std::clamp(sys_anim_ + static_cast<float>(delta_hint), -2.5f, 2.5f);
        meta_alpha_ = 0.0f;
        audio_.play_sfx(SfxKind::Move);
    }
    state_.last_system = systems_[selected_sys_].def.id;
    state_dirty_ = true;
    state_dirty_since_ = last_activity_;
    rebuild_game_filter();
}

void RomakaseUi::select_game(int new_pos, int delta_hint) {
    if (systems_.empty() || filtered_games_.empty()) return;
    int n = static_cast<int>(filtered_games_.size());
    int wrapped = wrap_index(new_pos, n);
    if (wrapped == selected_filtered_pos_) return;
    selected_filtered_pos_ = wrapped;
    systems_[selected_sys_].selected_game = filtered_games_[selected_filtered_pos_];
    if (n > 1) {
        game_anim_ = std::clamp(game_anim_ + static_cast<float>(delta_hint), -2.5f, 2.5f);
        meta_alpha_ = 0.0f;
        audio_.play_sfx(SfxKind::Move);
    }
}

void RomakaseUi::open_menu() {
    menu_open_ = true;
    menu_page_ = MenuPage::Main;
    confirm_armed_ = false;
    volume_pct_ = read_volume_percent();
    lan_ip_ = get_lan_ip();
    refresh_qr();
    if (view_ == ViewMode::Gamelist && !systems_.empty() && !filtered_games_.empty()) {
        menu_scope_ = MenuScope::System;
    } else {
        menu_scope_ = MenuScope::Global;
    }
    build_menu_rows();
    menu_cursor_ = 0;
    audio_.play_sfx(SfxKind::Accept);
}

void RomakaseUi::close_menu() {
    menu_open_ = false;
    menu_page_ = MenuPage::Main;
    confirm_armed_ = false;
    audio_.play_sfx(SfxKind::Back);
}

void RomakaseUi::build_menu_rows() {
    menu_rows_.clear();
    menu_rows_.push_back(MenuRowKind::Scheme);
    menu_rows_.push_back(MenuRowKind::Music);
    if (!systems_.empty() && systems_[selected_sys_].def.id != "recent") {
        menu_rows_.push_back(MenuRowKind::Scope);
    }
    menu_rows_.push_back(MenuRowKind::Shader);
    menu_rows_.push_back(MenuRowKind::Scaling);
    menu_rows_.push_back(MenuRowKind::Aspect);
    menu_rows_.push_back(MenuRowKind::Runahead);
    menu_rows_.push_back(MenuRowKind::Rewind);
    menu_rows_.push_back(MenuRowKind::Autosave);
    menu_rows_.push_back(MenuRowKind::ShowFps);
    if (volume_pct_ >= 0) menu_rows_.push_back(MenuRowKind::Volume);
    menu_rows_.push_back(MenuRowKind::Wifi);
    menu_rows_.push_back(MenuRowKind::Bluetooth);
    menu_rows_.push_back(MenuRowKind::WebDropQr);
    menu_rows_.push_back(MenuRowKind::Rescan);
    menu_rows_.push_back(MenuRowKind::Reboot);
    menu_rows_.push_back(MenuRowKind::Poweroff);
    menu_rows_.push_back(MenuRowKind::Quit);
    if (menu_cursor_ >= static_cast<int>(menu_rows_.size())) {
        menu_cursor_ = static_cast<int>(menu_rows_.size()) - 1;
    }
}

std::string RomakaseUi::current_scope_name() const {
    if (menu_scope_ == MenuScope::Global || systems_.empty()) return "global";
    const auto& sys = systems_[selected_sys_];
    if (sys.def.id == "recent") {
        if (!filtered_games_.empty()) return sys.games[filtered_games_[selected_filtered_pos_]].system_id;
        return "global";
    }
    return sys.def.id;
}

std::string RomakaseUi::current_scope_game() const {
    if (menu_scope_ != MenuScope::Game || systems_.empty() || filtered_games_.empty()) return {};
    return systems_[selected_sys_].games[filtered_games_[selected_filtered_pos_]].filename;
}

static std::string cycle_list(const std::vector<std::string>& opts, const std::string& cur, int dir) {
    int idx = 0;
    for (int i = 0; i < static_cast<int>(opts.size()); ++i) {
        if (opts[i] == cur) { idx = i; break; }
    }
    idx = wrap_index(idx + dir, static_cast<int>(opts.size()));
    return opts[static_cast<size_t>(idx)];
}

void RomakaseUi::cycle_menu_value(MenuRowKind kind, int dir) {
    confirm_armed_ = false;
    audio_.play_sfx(SfxKind::Move);

    if (kind == MenuRowKind::Scheme) {
        scheme_idx_ = wrap_index(scheme_idx_ + dir, static_cast<int>(all_schemes().size()));
        conf_.set("ui", "", "scheme", scheme().id);
        conf_.save(paths_.conf_path);
        return;
    }
    if (kind == MenuRowKind::Music) {
        music_enabled_ = !music_enabled_;
        audio_.set_enabled(music_enabled_);
        conf_.set("ui", "", "music", music_enabled_ ? "on" : "off");
        conf_.save(paths_.conf_path);
        return;
    }
    if (kind == MenuRowKind::Scope) {
        bool has_game = (view_ == ViewMode::Gamelist && !systems_.empty() && !filtered_games_.empty());
        int count = has_game ? 3 : 2;
        int cur = static_cast<int>(menu_scope_);
        menu_scope_ = static_cast<MenuScope>(wrap_index(cur + dir, count));
        return;
    }
    if (kind == MenuRowKind::Volume) {
        if (volume_pct_ < 0) return;
        volume_pct_ = std::clamp(volume_pct_ + dir * 5, 0, 100);
        set_volume_percent(volume_pct_);
        return;
    }

    std::string scope = current_scope_name();
    std::string game = current_scope_game();
    std::string key;
    std::vector<std::string> opts;

    switch (kind) {
        case MenuRowKind::Shader:   key = "shader";   opts = {"", "crt", "lcd", "sharp"}; break;
        case MenuRowKind::Scaling:  key = "scaling";  opts = {"", "integer", "fit", "stretch"}; break;
        case MenuRowKind::Aspect:   key = "aspect";   opts = {"", "core", "4:3", "16:9", "8:7", "square", "full"}; break;
        case MenuRowKind::Runahead: key = "runahead"; opts = {"", "0", "1", "2", "3", "4"}; break;
        case MenuRowKind::Rewind:   key = "rewind";   opts = {"", "false", "true"}; break;
        case MenuRowKind::Autosave: key = "autosave"; opts = {"", "true", "false"}; break;
        case MenuRowKind::ShowFps:  key = "show_fps"; opts = {"", "false", "true"}; break;
        default: return;
    }

    std::string next = cycle_list(opts, conf_.get(scope, game, key), dir);
    if (next.empty()) conf_.remove(scope, game, key);
    else conf_.set(scope, game, key, next);
    conf_.save(paths_.conf_path);
}

std::string RomakaseUi::menu_row_label(MenuRowKind kind) const {
    switch (kind) {
        case MenuRowKind::Scheme:    return "Colour scheme";
        case MenuRowKind::Music:     return "Background music";
        case MenuRowKind::Scope:     return "Apply settings to";
        case MenuRowKind::Shader:    return "Shader";
        case MenuRowKind::Scaling:   return "Scaling";
        case MenuRowKind::Aspect:    return "Aspect ratio";
        case MenuRowKind::Runahead:  return "Run-ahead frames";
        case MenuRowKind::Rewind:    return "Rewind";
        case MenuRowKind::Autosave:  return "Auto-save";
        case MenuRowKind::ShowFps:   return "Show FPS";
        case MenuRowKind::Volume:    return "Volume";
        case MenuRowKind::Wifi:      return "Wi-Fi";
        case MenuRowKind::Bluetooth: return "Bluetooth";
        case MenuRowKind::WebDropQr: return "Upload games";
        case MenuRowKind::Rescan:    return "Rescan games";
        case MenuRowKind::Reboot:    return "Restart";
        case MenuRowKind::Poweroff:  return "Power off";
        case MenuRowKind::Quit:      return "Quit launcher";
    }
    return {};
}

std::string RomakaseUi::menu_row_value(MenuRowKind kind) const {
    auto fmt_opt = [](const std::string& v) -> std::string {
        if (v.empty()) return "default";
        if (v == "true") return "on";
        if (v == "false") return "off";
        return v;
    };

    std::string scope = current_scope_name();
    std::string game = current_scope_game();

    switch (kind) {
        case MenuRowKind::Scheme:    return scheme().label;
        case MenuRowKind::Music:     return music_enabled_ ? "on" : "off";
        case MenuRowKind::Scope:
            if (menu_scope_ == MenuScope::Global) return "All systems";
            if (menu_scope_ == MenuScope::System) return "System: " + scope;
            return "This game";
        case MenuRowKind::Shader:    return fmt_opt(conf_.get(scope, game, "shader"));
        case MenuRowKind::Scaling:   return fmt_opt(conf_.get(scope, game, "scaling"));
        case MenuRowKind::Aspect:    return fmt_opt(conf_.get(scope, game, "aspect"));
        case MenuRowKind::Runahead:  return fmt_opt(conf_.get(scope, game, "runahead"));
        case MenuRowKind::Rewind:    return fmt_opt(conf_.get(scope, game, "rewind"));
        case MenuRowKind::Autosave:  return fmt_opt(conf_.get(scope, game, "autosave"));
        case MenuRowKind::ShowFps:   return fmt_opt(conf_.get(scope, game, "show_fps"));
        case MenuRowKind::Volume:    return std::to_string(volume_pct_) + "%";
        case MenuRowKind::Wifi:      return "Networks >";
        case MenuRowKind::Bluetooth: return "Devices >";
        case MenuRowKind::WebDropQr: return "QR code >";
        case MenuRowKind::Rescan:    return "";
        case MenuRowKind::Reboot:
            return (confirm_armed_ && confirm_kind_ == kind) ? "press A to confirm" : "";
        case MenuRowKind::Poweroff:
            return (confirm_armed_ && confirm_kind_ == kind) ? "press A to confirm" : "";
        case MenuRowKind::Quit:
            return "";
    }
    return {};
}

// --- Async Wi-Fi & Bluetooth workers ---

void RomakaseUi::start_wifi_scan() {
    if (async_busy_.exchange(true)) return;
    {
        std::lock_guard<std::mutex> lock(async_mutex_);
        async_status_ = "scanning networks...";
    }
    device_worker_ = std::jthread([this]() {
        auto list = wifi_scan_networks();
        {
            std::lock_guard<std::mutex> lock(async_mutex_);
            wifi_nets_ = std::move(list);
            wifi_cursor_ = 0;
            async_status_.clear();
        }
        async_busy_ = false;
    });
}

void RomakaseUi::start_wifi_connect(const std::string& ssid, const std::string& pass) {
    if (async_busy_.exchange(true)) return;
    {
        std::lock_guard<std::mutex> lock(async_mutex_);
        async_status_ = "connecting to " + ssid + "...";
    }
    device_worker_ = std::jthread([this, ssid, pass]() {
        std::string msg;
        wifi_connect_network(ssid, pass, msg);
        auto list = wifi_scan_networks();
        std::string ip = get_lan_ip();
        {
            std::lock_guard<std::mutex> lock(async_mutex_);
            wifi_nets_ = std::move(list);
            wifi_cursor_ = 0;
            pending_ip_ = std::move(ip);
            async_status_.clear();
            pending_toast_ = msg;
        }
        async_busy_ = false;
    });
}

void RomakaseUi::start_bt_refresh(bool with_scan) {
    if (async_busy_.exchange(true)) return;
    {
        std::lock_guard<std::mutex> lock(async_mutex_);
        async_status_ = with_scan ? "scanning bluetooth (5s)..." : "loading devices...";
    }
    device_worker_ = std::jthread([this, with_scan]() {
        if (with_scan) bt_scan_brief(5);
        auto list = bt_list_devices();
        {
            std::lock_guard<std::mutex> lock(async_mutex_);
            bt_devs_ = std::move(list);
            if (bt_cursor_ >= static_cast<int>(bt_devs_.size())) bt_cursor_ = 0;
            async_status_.clear();
        }
        async_busy_ = false;
    });
}

void RomakaseUi::start_bt_toggle(const BtDevice& dev) {
    if (async_busy_.exchange(true)) return;
    {
        std::lock_guard<std::mutex> lock(async_mutex_);
        async_status_ = (dev.connected ? "disconnecting " : "connecting ") + dev.name + "...";
    }
    device_worker_ = std::jthread([this, dev]() {
        std::string msg;
        bt_toggle_device(dev, msg);
        auto list = bt_list_devices();
        {
            std::lock_guard<std::mutex> lock(async_mutex_);
            bt_devs_ = std::move(list);
            if (bt_cursor_ >= static_cast<int>(bt_devs_.size())) bt_cursor_ = 0;
            async_status_.clear();
            pending_toast_ = msg;
        }
        async_busy_ = false;
    });
}

void RomakaseUi::handle_osk_action(Action act, double now_sec) {
    (void)now_sec;
    int cols = (osk_row_ < 4) ? 12 : 5;
    switch (act) {
        case Action::Left:
            osk_col_ = wrap_index(osk_col_ - 1, cols);
            audio_.play_sfx(SfxKind::Move);
            break;
        case Action::Right:
            osk_col_ = wrap_index(osk_col_ + 1, cols);
            audio_.play_sfx(SfxKind::Move);
            break;
        case Action::Up:
            osk_row_ = wrap_index(osk_row_ - 1, kOskRows);
            osk_col_ = std::min(osk_col_, (osk_row_ < 4 ? 11 : 4));
            audio_.play_sfx(SfxKind::Move);
            break;
        case Action::Down:
            osk_row_ = wrap_index(osk_row_ + 1, kOskRows);
            osk_col_ = std::min(osk_col_, (osk_row_ < 4 ? 11 : 4));
            audio_.play_sfx(SfxKind::Move);
            break;
        case Action::ActionY:
            osk_shift_ = !osk_shift_;
            audio_.play_sfx(SfxKind::Move);
            break;
        case Action::ActionX:
            if (!osk_text_.empty()) osk_text_.pop_back();
            audio_.play_sfx(SfxKind::Back);
            break;
        case Action::Back:
        case Action::Menu:
            menu_page_ = MenuPage::Wifi;
            audio_.play_sfx(SfxKind::Back);
            break;
        case Action::Accept:
            if (osk_row_ < 4) {
                const char* row_str = osk_shift_ ? kOskUpper[osk_row_] : kOskLower[osk_row_];
                if (osk_text_.size() < 63) osk_text_.push_back(row_str[osk_col_]);
                audio_.play_sfx(SfxKind::Move);
            } else {
                if (osk_col_ == 0) { osk_shift_ = !osk_shift_; audio_.play_sfx(SfxKind::Move); }
                else if (osk_col_ == 1) { if (osk_text_.size() < 63) osk_text_.push_back(' '); audio_.play_sfx(SfxKind::Move); }
                else if (osk_col_ == 2) { if (!osk_text_.empty()) osk_text_.pop_back(); audio_.play_sfx(SfxKind::Back); }
                else if (osk_col_ == 3) {
                    menu_page_ = MenuPage::Wifi;
                    audio_.play_sfx(SfxKind::Accept);
                    start_wifi_connect(osk_ssid_, osk_text_);
                } else {
                    menu_page_ = MenuPage::Wifi;
                    audio_.play_sfx(SfxKind::Back);
                }
            }
            break;
        default:
            break;
    }
}

void RomakaseUi::handle_menu_action(Action act, double now_sec, bool& out_quit) {
    if (menu_page_ == MenuPage::WebDropQr) {
        if (act == Action::Back || act == Action::Accept || act == Action::Menu) {
            menu_page_ = MenuPage::Main;
            audio_.play_sfx(SfxKind::Back);
        }
        return;
    }

    if (menu_page_ == MenuPage::WifiOsk) {
        handle_osk_action(act, now_sec);
        return;
    }

    if (menu_page_ == MenuPage::Wifi) {
        if (act == Action::Back) { menu_page_ = MenuPage::Main; audio_.play_sfx(SfxKind::Back); return; }
        if (act == Action::Menu) { close_menu(); return; }
        if (act == Action::ActionX) { audio_.play_sfx(SfxKind::Accept); start_wifi_scan(); return; }
        std::unique_lock lock(async_mutex_);
        int n = static_cast<int>(wifi_nets_.size());
        if (n == 0) return;
        if (act == Action::Up) { wifi_cursor_ = wrap_index(wifi_cursor_ - 1, n); audio_.play_sfx(SfxKind::Move); }
        else if (act == Action::Down) { wifi_cursor_ = wrap_index(wifi_cursor_ + 1, n); audio_.play_sfx(SfxKind::Move); }
        else if (act == Action::Accept && !async_busy_) {
            WifiNetwork net = wifi_nets_[static_cast<size_t>(wifi_cursor_)];
            lock.unlock();
            audio_.play_sfx(SfxKind::Accept);
            if (net.secured) {
                osk_ssid_ = net.ssid;
                osk_text_.clear();
                osk_row_ = 1;
                osk_col_ = 0;
                osk_shift_ = false;
                menu_page_ = MenuPage::WifiOsk;
            } else {
                start_wifi_connect(net.ssid, "");
            }
        }
        return;
    }

    if (menu_page_ == MenuPage::Bluetooth) {
        if (act == Action::Back) { menu_page_ = MenuPage::Main; audio_.play_sfx(SfxKind::Back); return; }
        if (act == Action::Menu) { close_menu(); return; }
        if (act == Action::ActionX) { audio_.play_sfx(SfxKind::Accept); start_bt_refresh(true); return; }
        std::unique_lock lock(async_mutex_);
        int n = static_cast<int>(bt_devs_.size());
        if (n == 0) return;
        if (act == Action::Up) { bt_cursor_ = wrap_index(bt_cursor_ - 1, n); audio_.play_sfx(SfxKind::Move); }
        else if (act == Action::Down) { bt_cursor_ = wrap_index(bt_cursor_ + 1, n); audio_.play_sfx(SfxKind::Move); }
        else if (act == Action::Accept && !async_busy_) {
            BtDevice dev = bt_devs_[static_cast<size_t>(bt_cursor_)];
            lock.unlock();
            audio_.play_sfx(SfxKind::Accept);
            start_bt_toggle(dev);
        }
        return;
    }

    MenuRowKind cur = menu_rows_[static_cast<size_t>(menu_cursor_)];
    switch (act) {
        case Action::Up:
            menu_cursor_ = wrap_index(menu_cursor_ - 1, static_cast<int>(menu_rows_.size()));
            confirm_armed_ = false;
            audio_.play_sfx(SfxKind::Move);
            break;
        case Action::Down:
            menu_cursor_ = wrap_index(menu_cursor_ + 1, static_cast<int>(menu_rows_.size()));
            confirm_armed_ = false;
            audio_.play_sfx(SfxKind::Move);
            break;
        case Action::Left:
            cycle_menu_value(cur, -1);
            break;
        case Action::Right:
            cycle_menu_value(cur, 1);
            break;
        case Action::Accept:
            if (cur == MenuRowKind::Wifi) {
                menu_page_ = MenuPage::Wifi;
                audio_.play_sfx(SfxKind::Accept);
                start_wifi_scan();
            } else if (cur == MenuRowKind::Bluetooth) {
                menu_page_ = MenuPage::Bluetooth;
                audio_.play_sfx(SfxKind::Accept);
                start_bt_refresh(false);
            } else if (cur == MenuRowKind::WebDropQr) {
                lan_ip_ = get_lan_ip();
                refresh_qr();
                menu_page_ = MenuPage::WebDropQr;
                audio_.play_sfx(SfxKind::Accept);
            } else if (cur == MenuRowKind::Rescan) {
                rescan_library();
                toast_text_ = "library rescanned";
                toast_until_ = now_sec + 2.0;
                close_menu();
            } else if (cur == MenuRowKind::Reboot) {
                if (confirm_armed_ && confirm_kind_ == cur) {
                    run_system_power_action("reboot");
                    out_quit = true;
                    return;
                }
                confirm_armed_ = true;
                confirm_kind_ = cur;
                audio_.play_sfx(SfxKind::Accept);
            } else if (cur == MenuRowKind::Poweroff) {
                if (confirm_armed_ && confirm_kind_ == cur) {
                    run_system_power_action("poweroff");
                    out_quit = true;
                    return;
                }
                confirm_armed_ = true;
                confirm_kind_ = cur;
                audio_.play_sfx(SfxKind::Accept);
            } else if (cur == MenuRowKind::Quit) {
                out_quit = true;
            } else {
                cycle_menu_value(cur, 1);
            }
            break;
        case Action::Back:
        case Action::Menu:
            close_menu();
            break;
        default:
            break;
    }
}

bool RomakaseUi::update(double now_sec, double dt_sec, const std::vector<Action>& actions,
                        bool had_activity, int controller_count, LaunchRequest* out_launch) {
    controller_count_ = controller_count;
    if (last_activity_ <= 0.0) last_activity_ = now_sec;

    if (now_sec - last_battery_poll_ >= 10.0) {
        last_battery_poll_ = now_sec;
        battery_pct_ = read_battery_percent(battery_charging_);
    }

    {
        std::lock_guard<std::mutex> lock(async_mutex_);
        if (pending_ip_) {
            lan_ip_ = std::move(*pending_ip_);
            pending_ip_.reset();
            refresh_qr();
        }
        if (!pending_toast_.empty()) {
            toast_text_ = pending_toast_;
            toast_until_ = now_sec + 2.5;
            pending_toast_.clear();
        }
    }

    if (had_activity) {
        bool was_dimmed = screensaver_dim_ > 0.2f;
        last_activity_ = now_sec;
        if (was_dimmed) {
            screensaver_dim_ = 0.0f;
            return true;
        }
    }

    if (watcher_.poll_changed(now_sec)) {
        rescan_library();
        watcher_.reset(paths_.roms_dir);
        toast_text_ = "library updated";
        toast_until_ = now_sec + 2.2;
    }

    for (Action act : actions) {
        if (act == Action::Quit) return false;
        if (act == Action::Rescan) {
            rescan_library();
            if (search_open_) rebuild_search_results();
            toast_text_ = "library rescanned";
            toast_until_ = now_sec + 2.0;
            continue;
        }

        if (search_open_) {
            if (handle_search_action(act, now_sec, out_launch)) return true;
            continue;
        }

        if (menu_open_) {
            bool quit = false;
            handle_menu_action(act, now_sec, quit);
            if (quit) return false;
            continue;
        }

        if (act == Action::Menu) {
            open_menu();
            continue;
        }

        if (systems_.empty()) continue;

        if (view_ == ViewMode::System) {
            switch (act) {
                case Action::Left:
                case Action::PagePrev:
                    select_system(selected_sys_ - 1, -1);
                    break;
                case Action::Right:
                case Action::PageNext:
                    select_system(selected_sys_ + 1, 1);
                    break;
                case Action::ActionX:
                    open_search(true);
                    break;
                case Action::Accept:
                    view_ = ViewMode::Gamelist;
                    favorites_only_ = false;
                    rebuild_game_filter();
                    game_anim_ = 0.0f;
                    meta_alpha_ = 0.0f;
                    audio_.play_sfx(SfxKind::Accept);
                    break;
                default:
                    break;
            }
        } else {
            switch (act) {
                case Action::Left:
                    select_game(selected_filtered_pos_ - 1, -1);
                    break;
                case Action::Right:
                    select_game(selected_filtered_pos_ + 1, 1);
                    break;
                case Action::PagePrev:
                    select_system(selected_sys_ - 1, -1);
                    game_anim_ = 0.0f;
                    break;
                case Action::PageNext:
                    select_system(selected_sys_ + 1, 1);
                    game_anim_ = 0.0f;
                    break;
                case Action::Back:
                    view_ = ViewMode::System;
                    favorites_only_ = false;
                    sys_anim_ = 0.0f;
                    meta_alpha_ = 0.0f;
                    audio_.play_sfx(SfxKind::Back);
                    break;
                case Action::ActionY: {
                    if (!filtered_games_.empty()) {
                        auto& sys = systems_[selected_sys_];
                        auto& g = sys.games[filtered_games_[selected_filtered_pos_]];
                        std::string real_sys = g.system_id.empty() ? sys.def.id : g.system_id;
                        const bool favorite = !g.favorite;
                        state_.games[UserState::game_key(real_sys, g.filename)].favorite = favorite;
                        // Continue Playing and the source system share one favorite.
                        for (auto& library : systems_) {
                            if (library.def.id != "recent" && library.def.id != real_sys) continue;
                            for (auto& item : library.games) {
                                if (item.system_id == real_sys && item.filename == g.filename) item.favorite = favorite;
                            }
                        }
                        state_.save(paths_.state_path);
                        audio_.play_sfx(SfxKind::Favorite);
                        toast_text_ = g.favorite ? "added to favorites" : "removed from favorites";
                        toast_until_ = now_sec + 1.6;
                        rebuild_game_filter();
                    }
                    break;
                }
                case Action::Filter: {
                    if (!systems_.empty()) {
                        auto& sys = systems_[selected_sys_];
                        bool any_fav = std::any_of(sys.games.begin(), sys.games.end(),
                                                   [](const GameEntry& g) { return g.favorite; });
                        if (favorites_only_) {
                            favorites_only_ = false;
                            rebuild_game_filter();
                            toast_text_ = "showing all games";
                            toast_until_ = now_sec + 1.6;
                        } else if (any_fav) {
                            favorites_only_ = true;
                            rebuild_game_filter();
                            toast_text_ = "showing favorites";
                            toast_until_ = now_sec + 1.6;
                        } else {
                            toast_text_ = "no favorites in this system";
                            toast_until_ = now_sec + 1.6;
                        }
                        audio_.play_sfx(SfxKind::Move);
                    }
                    break;
                }
                case Action::ActionX: {
                    bool all = systems_[selected_sys_].def.id == "recent";
                    open_search(all);
                    break;
                }
                case Action::Accept: {
                    if (out_launch && !filtered_games_.empty()) {
                        const auto& sys = systems_[selected_sys_];
                        const auto& g = sys.games[filtered_games_[selected_filtered_pos_]];
                        out_launch->system_id = g.system_id.empty() ? sys.def.id : g.system_id;
                        out_launch->rom_path = g.path;
                        out_launch->rom_filename = g.filename;
                        audio_.play_sfx(SfxKind::Accept);
                        return true;
                    }
                    break;
                }
                default:
                    break;
            }
        }
    }

    float decay = 1.0f - std::exp(-static_cast<float>(dt_sec) * 14.0f);
    sys_anim_ *= (1.0f - decay);
    if (std::abs(sys_anim_) < 0.001f) sys_anim_ = 0.0f;

    game_anim_ *= (1.0f - decay);
    if (std::abs(game_anim_) < 0.001f) game_anim_ = 0.0f;

    meta_alpha_ = std::min(1.0f, meta_alpha_ + static_cast<float>(dt_sec) * 6.0f);

    float target_menu = menu_open_ ? 1.0f : 0.0f;
    menu_anim_ += (target_menu - menu_anim_) * (1.0f - std::exp(-static_cast<float>(dt_sec) * 16.0f));
    if (std::abs(target_menu - menu_anim_) < 0.002f) menu_anim_ = target_menu;

    bool idle_timeout = (now_sec - last_activity_) >= kScreensaverSeconds;
    float target_dim = idle_timeout ? 0.72f : 0.0f;
    screensaver_dim_ += (target_dim - screensaver_dim_) * std::min(1.0f, static_cast<float>(dt_sec) * 3.0f);

    if (state_dirty_ && (now_sec - state_dirty_since_) >= 1.5) {
        flush_state();
    }

    return true;
}

void RomakaseUi::flush_state() {
    if (!state_dirty_) return;
    state_.save(paths_.state_path);
    state_dirty_ = false;
}

void RomakaseUi::on_game_returned(const LaunchRequest& req) {
    std::int64_t now_epoch = static_cast<std::int64_t>(std::time(nullptr));
    state_.record_play(req.system_id, req.rom_filename, now_epoch);
    state_.save(paths_.state_path);
    state_dirty_ = false;
    rescan_library();
}

bool RomakaseUi::is_animating() const {
    return sys_anim_ != 0.0f || game_anim_ != 0.0f || meta_alpha_ < 1.0f ||
           (menu_anim_ > 0.0f && menu_anim_ < 1.0f) || textures_.has_pending() || async_busy_;
}

void RomakaseUi::render(double now_sec) {
    const Scheme& sc = scheme();

    renderer_.draw_pixel_field(static_cast<float>(now_sec), sc.accent, 0.105f);

    if (systems_.empty()) render_empty_state();
    else if (view_ == ViewMode::System) render_system_view();
    else render_gamelist_view();

    render_top_bar(now_sec);

    if (menu_anim_ > 0.002f) {
        render_menu_overlay();
        if (menu_page_ == MenuPage::WifiOsk) render_osk_overlay();
        else if (menu_page_ == MenuPage::WebDropQr) render_qr_modal();
    }

    if (search_open_) {
        render_search_overlay();
    }

    render_bottom_bar();
    render_toast(now_sec);

    if (screensaver_dim_ > 0.005f) {
        renderer_.draw_rect(0.0f, 0.0f, renderer_.vw(), GlRenderer::VH,
                            Color{0.0f, 0.0f, 0.0f, screensaver_dim_});
    }
}

void RomakaseUi::render_top_bar(double now_sec) {
    (void)now_sec;
    const Scheme& sc = scheme();
    const float vw = renderer_.vw();
    const float margin = vw < 1500.0f ? 28.0f : 40.0f;

    constexpr float y = kHeaderH / 2;
    renderer_.draw_full_rule(kHeaderH, 1.0f, sc.muted);
    const float boost = fonts_.readability_boost();
    renderer_.draw_wordmark(margin, y, 40 + 8 * boost, sc.bright_fg, sc.accent, sc.muted, false, true);
    const bool games = view_ == ViewMode::Gamelist;
    const char* section = !games ? "Systems" : favorites_only_ ? "Favorites" : "Games";
    fonts_.draw_text(renderer_, FontWeight::Bold, 28, section, margin + 68 + 12 * boost, y, sc.bright_fg);

    std::time_t t = std::time(nullptr);
    std::int64_t minute = static_cast<std::int64_t>(t) / 60;
    const bool compact_clock = (vw < 1260 && boost > 0);
    if (minute != clock_minute_ || compact_clock != clock_compact_) {
        clock_minute_ = minute;
        clock_compact_ = compact_clock;
        std::tm tm{};
        localtime_r(&t, &tm);
        char clock_buf[32]{};
        std::strftime(clock_buf, sizeof(clock_buf), compact_clock ? "%H:%M" : "%a %d %b  %H:%M", &tm);
        clock_str_ = clock_buf;
    }
    fonts_.draw_text(renderer_, FontWeight::Medium, 25, clock_str_, vw / 2, y, sc.fg, TextAlign::Center);

    float right = vw - margin;
    if (battery_pct_ >= 0) {
        const std::string charge = std::to_string(battery_pct_) + "%";
        fonts_.draw_text(renderer_, FontWeight::Medium, 25, charge, right, y, sc.fg, TextAlign::Right);
        right -= fonts_.measure_width(FontWeight::Medium, 25, charge) + 56;
        renderer_.draw_rect_outline(right, y - 10, 36, 20, 3, sc.fg);
        renderer_.draw_rect(right + 36, y - 4, 4, 8, sc.fg);
        renderer_.draw_rect(right + 5, y - 5, 26 * battery_pct_ / 100.0f, 10, sc.fg);
        if (battery_charging_) {
            right -= 22;
            renderer_.draw_rect(right, y - 2, 14, 4, sc.bright_fg);
            renderer_.draw_rect(right + 5, y - 7, 4, 14, sc.bright_fg);
        }
        right -= 32;
    }
    if (controller_count_ > 0) {
        const std::string count = std::to_string(controller_count_);
        const float cw = fonts_.measure_width(FontWeight::Medium, 25, count);
        fonts_.draw_text(renderer_, FontWeight::Medium, 25, count, right, y, sc.fg, TextAlign::Right);
        draw_icon(renderer_, kPad, right - cw - 62, y, 24, sc.fg);
        right -= cw + 94;
    }
    if (games && right > vw / 2 + 230 + 80 * boost) {
        const std::string count = std::to_string(favorite_count_);
        fonts_.draw_text(renderer_, FontWeight::Medium, 25, count, right, y, sc.fg, TextAlign::Right);
        draw_icon(renderer_, kStar, right - fonts_.measure_width(FontWeight::Medium, 25, count) - 42, y, 24, sc.fg);
    }
}

float RomakaseUi::draw_hint_pill(float x, float y, const std::string& cap, const std::string& label, bool measure) {
    const Scheme& sc = scheme();
    const bool compact = renderer_.vw() < 1500;
    const bool primary = cap == "A";
    const float cap_size = compact ? 21 : 22;
    const float label_size = compact ? 23 : 25;
    float cap_w = fonts_.measure_width(FontWeight::Bold, cap_size, cap);
    float pill_h = 36.0f + 10 * fonts_.readability_boost();
    float pill_w = std::max(pill_h, cap_w + 16.0f);
    float label_x = x + pill_w + 10.0f;
    float label_w = fonts_.measure_width(FontWeight::Medium, label_size, label);
    float next = label_x + label_w + (compact ? 22 : 32);
    if (measure) return next;

    renderer_.draw_rect(x, y - pill_h * 0.5f, pill_w, pill_h, primary ? sc.accent : sc.selection, 3.0f);
    fonts_.draw_text(renderer_, FontWeight::Bold, cap_size, cap,
                     x + pill_w * 0.5f, y, primary ? sc.bg : sc.bright_fg, TextAlign::Center);

    fonts_.draw_text(renderer_, FontWeight::Medium, label_size, label,
                     label_x, y, primary ? sc.bright_fg : sc.fg, TextAlign::Left);
    return next;
}

void RomakaseUi::render_bottom_bar() {
    const Scheme& sc = scheme();
    const float vw = renderer_.vw();
    const float margin = vw < 1500.0f ? 28.0f : 40.0f;
    const bool compact = vw < 1400.0f + 140 * fonts_.readability_boost();

    renderer_.draw_full_rule(kFooterY, 1.0f, sc.muted);
    float y = (kFooterY + GlRenderer::VH) / 2;
    float x = margin;

    if (search_open_) {
        if (search_in_results_) {
            if (!search_hits_.empty()) {
                x = draw_hint_pill(x, y, "A", "Play");
                x = draw_hint_pill(x, y, "↑↓", "Pick");
            }
            x = draw_hint_pill(x, y, "Y", "Keys");
            if (systems_.size() > 1) x = draw_hint_pill(x, y, "SELECT", search_all_systems_ ? "System" : "All");
            draw_hint_pill(x, y, "B", "Back");
        } else {
            x = draw_hint_pill(x, y, "A", "Type");
            x = draw_hint_pill(x, y, "X", "Del");
            if (!search_hits_.empty()) x = draw_hint_pill(x, y, "Y", "Results");
            if (systems_.size() > 1) x = draw_hint_pill(x, y, "SELECT", search_all_systems_ ? "System" : "All");
            draw_hint_pill(x, y, "B", "Close");
        }
        return;
    }

    if (menu_open_) {
        if (vw >= 1500 && menu_page_ == MenuPage::Main) {
            fonts_.draw_text(renderer_, FontWeight::Medium, 23, "Web Drop  " + webdrop_url(),
                             vw - margin, y, sc.fg, TextAlign::Right, vw - 940);
        }
        if (menu_page_ == MenuPage::WebDropQr) {
            draw_hint_pill(x, y, "B", "Close");
        } else if (menu_page_ == MenuPage::WifiOsk) {
            x = draw_hint_pill(x, y, "A", "Type");
            x = draw_hint_pill(x, y, "X", "Delete");
            x = draw_hint_pill(x, y, "Y", "Shift");
            draw_hint_pill(x, y, "B", "Cancel");
        } else if (menu_page_ == MenuPage::Wifi || menu_page_ == MenuPage::Bluetooth) {
            std::lock_guard lock(async_mutex_);
            const bool wifi = menu_page_ == MenuPage::Wifi;
            if (!(wifi ? wifi_nets_.empty() : bt_devs_.empty())) {
                x = draw_hint_pill(x, y, "↑↓", "Move");
                const bool disconnect = !wifi && bt_devs_[bt_cursor_].connected;
                if (!async_busy_) x = draw_hint_pill(x, y, "A", disconnect ? "Disconnect" : "Connect");
            }
            if (!async_busy_) x = draw_hint_pill(x, y, "X", "Scan");
            draw_hint_pill(x, y, "B", "Back");
        } else {
            x = draw_hint_pill(x, y, "↑↓", "Move");
            if (menu_rows_[menu_cursor_] < MenuRowKind::Wifi) x = draw_hint_pill(x, y, "←→", "Change");
            x = draw_hint_pill(x, y, "A", confirm_armed_ ? "Confirm" : "Select");
            draw_hint_pill(x, y, "B", "Close");
        }
        return;
    }

    if (systems_.empty()) {
        x = draw_hint_pill(x, y, "START", "Menu");
        draw_hint_pill(x, y, "F5", "Rescan");
        return;
    }

    const bool systems = view_ == ViewMode::System;
    const int count = systems ? systems_.size() : filtered_games_.size();
    const int index = systems ? selected_sys_ : selected_filtered_pos_;
    const std::string position = std::to_string(index + 1) + " / " + std::to_string(count);
    const float end = vw - margin;
    const float room = end - fonts_.measure_width(FontWeight::Medium, 25, position) - 28;
    if (systems) {
        x = draw_hint_pill(x, y, "A", "Open");
        if (count > 1) x = draw_hint_pill(x, y, "←→", "Browse");
        x = draw_hint_pill(x, y, "X", "Search");
    } else {
        x = draw_hint_pill(x, y, "A", "Play");
        x = draw_hint_pill(x, y, "B", "Back");
        if (count > 1 && !compact) x = draw_hint_pill(x, y, "←→", "Browse");
        x = draw_hint_pill(x, y, "X", "Search");
        x = draw_hint_pill(x, y, "Y", "Favorite");
        const float menu_width = draw_hint_pill(0, y, "START", "Menu", true);
        if (draw_hint_pill(x, y, "SELECT", favorites_only_ ? "All" : "Filter", true) + menu_width < room)
            x = draw_hint_pill(x, y, "SELECT", favorites_only_ ? "All" : "Filter");
        if (systems_.size() > 1 && draw_hint_pill(x, y, "L/R", "System", true) + menu_width < room)
            x = draw_hint_pill(x, y, "L/R", "System");
    }
    x = draw_hint_pill(x, y, "START", "Menu");
    if (count > 1 && x < room)
        fonts_.draw_text(renderer_, FontWeight::Medium, 25, position, end, y, sc.fg, TextAlign::Right);
}

void RomakaseUi::render_qr_box(float cx, float cy, float box_size) {
    if (webdrop_qr_.size <= 0) return;
    const Scheme& sc = scheme();
    const int n = webdrop_qr_.size;
    const int quiet = 4;
    const float scale = renderer_.dpi_scale();
    const float cell = std::max(1.0f, std::floor(box_size * scale / (n + quiet * 2))) / scale;
    const float total = cell * static_cast<float>(n + quiet * 2);
    const float x0 = cx - total * 0.5f;
    const float y0 = cy - total * 0.5f;

    // High-contrast light field + dark modules so phone cameras lock immediately.
    renderer_.draw_rect(x0, y0, total, total, Color{0.96f, 0.97f, 0.99f, 1.0f});
    renderer_.draw_rect_outline(x0 - 2.0f, y0 - 2.0f, total + 4.0f, total + 4.0f, 2.0f, sc.accent);
    Color dark = Color{0.07f, 0.08f, 0.12f, 1.0f};
    for (int y = 0; y < n; ++y) {
        const float ry = y0 + static_cast<float>(y + quiet) * cell;
        for (int x = 0; x < n;) {
            if (!webdrop_qr_.at(x, y)) { ++x; continue; }
            const int start = x;
            while (x < n && webdrop_qr_.at(x, y)) ++x;
            renderer_.draw_rect(x0 + static_cast<float>(start + quiet) * cell,
                                ry, static_cast<float>(x - start) * cell, cell, dark);
        }
    }
}

void RomakaseUi::render_qr_modal() {
    const Scheme& sc = scheme();
    const float vw = renderer_.vw();
    float box_w = std::min(700.0f, vw - 80.0f);
    float box_h = 600.0f;
    float bx = (vw - box_w) * 0.5f;
    float by = (GlRenderer::VH - box_h) * 0.5f - 16.0f;

    renderer_.draw_rect(bx, by, box_w, box_h, sc.bg);
    renderer_.draw_rect_outline(bx, by, box_w, box_h, 2.0f, sc.accent);

    fonts_.draw_text(renderer_, FontWeight::Bold, 32.0f, "Upload games",
                     vw * 0.5f, by + 44.0f, sc.bright_fg, TextAlign::Center);
    render_qr_box(vw * 0.5f, by + 278.0f, 380.0f);
    fonts_.draw_text(renderer_, FontWeight::Bold, 28, webdrop_url(),
                     vw * 0.5f, by + 506, sc.accent, TextAlign::Center, box_w - 48.0f);
    std::string subtitle = lan_ip_.empty()
        ? "Scan to upload ROMs or BIOS files."
        : ("Scan or open http://" + mdns_host_);
    fonts_.draw_text(renderer_, FontWeight::Regular, 24, subtitle,
                     vw * 0.5f, by + 552, sc.fg, TextAlign::Center, box_w - 48.0f);
}

void RomakaseUi::render_empty_state() {
    const Scheme& sc = scheme();
    const PickerGeom geom = compute_picker_geom(renderer_.vw(), fonts_.readability_boost());
    Color well = mix(sc.bg, Color{0, 0, 0, 1}, 0.22f);
    Texture tex = textures_.get_async(scene_path("sushi-bar"), true, true);

    if (renderer_.vw() >= 1500.0f && webdrop_qr_.size > 0) {
        renderer_.draw_parallelogram(tex.id, tex.width, tex.height,
                                     geom.cx - 170.0f, kBandY, geom.card_w, geom.card_h,
                                     0.45f, 0.50f, 1.0f, 1.0f, 1.0f,
                                     3.0f, sc.accent, well);
        render_qr_box(geom.cx + 390.0f, kBandY, 260.0f);
        fonts_.draw_text(renderer_, FontWeight::Medium, 24, "Scan to upload",
                         geom.cx + 390.0f, kBandY + 156.0f, sc.fg, TextAlign::Center);
    } else {
        renderer_.draw_parallelogram(tex.id, tex.width, tex.height,
                                     geom.cx, kBandY, geom.card_w, geom.card_h,
                                     0.45f, 0.50f, 1.0f, 1.0f, 1.0f,
                                     3.0f, sc.accent, well);
    }

    fonts_.draw_text(renderer_, FontWeight::Bold, 50, "No games yet",
                     geom.cx, kTitleY, sc.bright_fg, TextAlign::Center);
    fonts_.draw_text(renderer_, FontWeight::Medium, 26, "To add games, open " + webdrop_url(),
                     geom.cx, kDetailsY, sc.fg, TextAlign::Center, renderer_.vw() - 80);
}

void RomakaseUi::render_system_view() {
    const Scheme& sc = scheme();
    const PickerGeom geom = compute_picker_geom(renderer_.vw(), fonts_.readability_boost());
    const int n = static_cast<int>(systems_.size());
    Color well = mix(sc.bg, Color{0, 0, 0, 1}, 0.22f);
    Color slice_border = mix(sc.bg, sc.fg, 0.42f);

    // One system has no neighbors. Extend its scene across the entire strip.
    if (n == 1) {
        const auto& def = systems_.front().def;
        const Texture scene = textures_.get_async(scene_path(def.scene), true, true);
        const float w = std::clamp(renderer_.vw() * 0.54f, 660.0f, 1140.0f);
        const float h = 522;
        const int sides = renderer_.vw() >= 1660 ? 2 : 1;
        const float span = (renderer_.vw() - w - h * GlRenderer::SLOPE - 64) / (2 * sides);
        for (int k = -sides; k <= sides; ++k) {
            const float offset = k == 0 ? 0 : std::copysign(w / 2 + (std::abs(k) - 0.5f) * span + 8, k);
            renderer_.draw_parallelogram_strip(scene.id, scene.width, scene.height,
                geom.cx + offset, kBandY, k == 0 ? w : span - 16, h - 74 * std::abs(k),
                kBandY, def.id == "romakase" ? 0.54f : def.strip_focus_y,
                1.0f - 0.24f * std::abs(k), k == 0 ? 4 : 0, sc.accent, well);
        }
    }
    const int max_k = n > 1 ? geom.side_slots + 1 : -1;
    for (int dist = max_k; dist >= 0; --dist) {
        int ks[2] = {-dist, dist};
        int count = (dist == 0) ? 1 : 2;
        for (int j = 0; j < count; ++j) {
            int k = ks[j];
            float pos = static_cast<float>(k) + sys_anim_;
            float a = std::abs(pos);
            if (a >= static_cast<float>(geom.side_slots) + 0.95f) continue;

            const auto& sys = systems_[wrap_index(selected_sys_ + k, n)];
            Texture tex = textures_.get_async(scene_path(sys.def.scene), true, true);
            if (sys.def.id == "recent" && !sys.games.empty()) {
                const auto last = textures_.get_async(sys.games.front().cover_path, false);
                if (last.id) tex = last;
            }

            float t = std::clamp(a, 0.0f, 1.0f);
            float cx = slot_center_x(geom, pos);
            float w = geom.card_w + (geom.slice_w - geom.card_w) * t;
            float h = geom.card_h + (geom.slice_h - geom.card_h) * t;
            float brightness = 1.0f - 0.24f * t - 0.08f * std::max(a - 1, 0.0f);
            float saturation = 1.0f + (0.92f - 1.0f) * t;
            float border_px = 4.0f - 3.0f * t;
            Color border_col = mix(sc.accent, slice_border, t);
            float fade_start = static_cast<float>(geom.side_slots);
            float opacity = a > fade_start ? std::clamp(fade_start + 1.0f - a, 0.0f, 1.0f) : 1.0f;

            if (a > n / 2) opacity *= std::clamp(1.0f - (a - n / 2), 0.0f, 1.0f);
            if (opacity <= 0) continue;

            float focus = sys.def.slice_focus_x;
            if (n % 2 == 0 && a > n / 2 - 1) {
                // The two ends of a short ring share an entry. Show opposite sides of its scene.
                focus += std::copysign(0.22f * std::min(1.0f, a - (n / 2 - 1)), pos);
            }
            renderer_.draw_parallelogram(
                tex.id, tex.width, tex.height,
                cx, kBandY, w, h,
                focus, 0.50f,
                brightness, saturation, opacity,
                border_px, border_col, well);
        }
    }

    const auto& cur = systems_[selected_sys_];
    float slide_y = (1.0f - meta_alpha_) * 8.0f;
    Color logo_col = sc.bright_fg.with_alpha(meta_alpha_);
    Color fg_col = sc.fg.with_alpha(meta_alpha_);
    const bool built_in = cur.def.id == "romakase";
    Texture logo = built_in ? Texture{} : textures_.get_async(logo_path(cur.def.logo), false, true);
    if (built_in) {
        renderer_.draw_wordmark(geom.cx, kTitleY + slide_y, 64 + 10 * fonts_.readability_boost(), logo_col,
                                sc.accent.with_alpha(meta_alpha_), sc.muted.with_alpha(meta_alpha_), true);
    } else if (logo.id && logo.width > 0 && logo.height > 0) {
        float max_w = std::min(520.0f + 80 * fonts_.readability_boost(), renderer_.vw() * 0.55f);
        float max_h = 74.0f + 10 * fonts_.readability_boost();
        float aspect = static_cast<float>(logo.width) / static_cast<float>(logo.height);
        float draw_w = max_h * aspect;
        float draw_h = max_h;
        if (draw_w > max_w) {
            draw_w = max_w;
            draw_h = max_w / aspect;
        }
        renderer_.draw_texture(logo.id, geom.cx - draw_w * 0.5f, kTitleY - draw_h * 0.5f + slide_y,
                               draw_w, draw_h, logo_col);
    } else {
        fonts_.draw_text(renderer_, FontWeight::Bold, 54.0f, cur.def.name,
                         geom.cx, kTitleY + slide_y, logo_col, TextAlign::Center, renderer_.vw() - 100.0f);
    }

    int count = static_cast<int>(cur.games.size());
    std::string count_str = std::to_string(count) + (count == 1 ? " game" : " games");
    if (!built_in && cur.def.id != "recent") count_str += "  ·  " + cur.def.id;
    fonts_.draw_text(renderer_, FontWeight::Medium, 28, count_str,
                     geom.cx, kDetailsY + slide_y, fg_col, TextAlign::Center);
}

void RomakaseUi::render_gamelist_view() {
    const Scheme& sc = scheme();
    const PickerGeom geom = compute_picker_geom(renderer_.vw(), fonts_.readability_boost());
    const auto& sys = systems_[selected_sys_];
    if (filtered_games_.empty()) return;

    Color well = mix(sc.bg, Color{0, 0, 0, 1}, 0.22f);
    Color slat_border = mix(sc.bg, sc.fg, 0.34f);
    Texture scene_tex = textures_.get_async(scene_path(sys.def.scene), true, true);
    int n_games = static_cast<int>(filtered_games_.size());

    const auto& g = sys.games[filtered_games_[selected_filtered_pos_]];
    // Request the selected cover first with priority, then only visible neighbors in viewport.
    const auto selected = textures_.get_async(g.cover_path, false, false, true);
    const int limit = std::min(geom.side_slots, n_games / 2);
    for (int d = -limit - 1; d <= limit + 1; ++d) {
        const float pos = d + game_anim_;
        const float dist = std::abs(pos);
        const float alpha = std::clamp(limit + 1 - dist, 0.0f, 1.0f);
        if (alpha <= 0.05f) continue;
        const int idx = wrap_index(selected_filtered_pos_ + d, n_games);
        const auto& game = sys.games[filtered_games_[idx]];
        const Texture cover = (d == 0) ? selected : textures_.get_async(game.cover_path, false);
        const Texture image = cover.id ? cover : scene_tex;
        const float t = std::min(dist, 1.0f);
        const float cx = slot_center_x(geom, pos);
        const float w = std::lerp(geom.card_w, geom.slice_w, t);
        const float h = std::lerp(geom.card_h, geom.slice_h, t);
        const float dim = std::min(0.72f, 0.56f * t + 0.08f * std::max(0.0f, dist - 1));
        renderer_.draw_parallelogram(image.id, image.width, image.height, cx, kBandY, w, h,
                                    0.5f, cover.id ? 0.35f : sys.def.strip_focus_y,
                                    1 - dim, 1 - t * 0.25f, alpha, 4 - 3 * t, mix(sc.accent, slat_border, t), well);
        if (dist > 0.55f) {
            const float opacity = alpha * std::min(1.0f, (dist - 0.55f) / 0.45f);
            fonts_.draw_text_rotated(renderer_, FontWeight::Bold, 27, game.title,
                                     cx, kBandY, kSpineAngleRad, sc.bright_fg.with_alpha(opacity), h - 44);
        }
    }

    float slide_y = (1.0f - meta_alpha_) * 8.0f;
    Color bright_col = sc.bright_fg.with_alpha(meta_alpha_);
    Color fg_col = sc.fg.with_alpha(meta_alpha_);
    const float max_width = renderer_.vw() - (g.favorite ? 180 : 120);
    const float size = fonts_.measure_width(FontWeight::Bold, 56, g.title) <= max_width ? 56 : 42;
    const auto title = fonts_.ellipsize(FontWeight::Bold, size, g.title, max_width);
    const float center = geom.cx + (g.favorite ? 32 : 0);
    if (g.favorite) {
        const float left = center - fonts_.measure_width(FontWeight::Bold, size, title) / 2;
        draw_icon(renderer_, kStar, left - 64, kTitleY + slide_y, 40, sc.accent.with_alpha(meta_alpha_));
    }
    fonts_.draw_text(renderer_, FontWeight::Bold, size, title,
                     center, kTitleY + slide_y, bright_col, TextAlign::Center);

    std::int64_t now_epoch = static_cast<std::int64_t>(std::time(nullptr));
    std::string rel = format_relative_time(g.last_played, now_epoch);
    std::string left_label = (sys.def.id == "recent" && !g.system_id.empty()) ? g.system_id : sys.def.name;

    fonts_.draw_text(renderer_, FontWeight::Medium, 28, left_label + "  ·  " + rel,
                     geom.cx, kDetailsY + slide_y, fg_col, TextAlign::Center, renderer_.vw() - 80);
}

void RomakaseUi::draw_menu_focus(float x, float y, float w, float h) {
    const auto& sc = scheme();
    renderer_.draw_rect(x + 2, y, w - 2, h, sc.selection);
    renderer_.draw_parallelogram(0, 0, 0, x + 19, y + h / 2, 8, 24, 0, 0, 1, 1, 1, 0, sc.accent, sc.accent);
}

void RomakaseUi::render_wifi_page(float panel_x, float panel_w) {
    const Scheme& sc = scheme();
    fonts_.draw_text(renderer_, FontWeight::Bold, 32, "Wi-Fi",
                     panel_x + 36.0f, 44.0f, sc.bright_fg, TextAlign::Left);
    renderer_.draw_rect(panel_x + 2, kHeaderH, panel_w - 2, 2, sc.muted);

    std::lock_guard<std::mutex> lock(async_mutex_);
    if (!async_status_.empty()) {
        fonts_.draw_text(renderer_, FontWeight::Medium, 24, async_status_,
                         panel_x + 36, 130, sc.bright_fg, TextAlign::Left, panel_w - 72);
    }

    if (wifi_nets_.empty() && async_status_.empty()) {
        fonts_.draw_text(renderer_, FontWeight::Regular, 24, "No networks found. Press X to scan again.",
                         panel_x + 36, 130, sc.fg, TextAlign::Left);
        return;
    }

    float row_y = async_status_.empty() ? 104.0f : 164.0f;
    float row_h = 54.0f;
    int max_visible = 14;
    int start = std::max(0, wifi_cursor_ - max_visible + 1);
    int end = std::min(static_cast<int>(wifi_nets_.size()), start + max_visible);

    for (int i = start; i < end; ++i) {
        const auto& net = wifi_nets_[static_cast<size_t>(i)];
        bool focused = (i == wifi_cursor_);
        if (focused) draw_menu_focus(panel_x, row_y, panel_w, row_h);
        float cy = row_y + row_h * 0.5f;
        fonts_.draw_text(renderer_, focused ? FontWeight::Bold : FontWeight::Regular, 25,
                         net.ssid, panel_x + 36.0f, cy, focused ? sc.bright_fg : sc.fg,
                         TextAlign::Left, panel_w - 318 - 60 * fonts_.readability_boost());

        std::string right;
        if (net.active) right = "connected  ";
        else if (net.secured) right = "secured  ";
        right += std::to_string(net.signal) + "%";
        fonts_.draw_text(renderer_, FontWeight::Medium, 23, right,
                         panel_x + panel_w - 36.0f, cy, net.active ? sc.bright_fg : sc.fg,
                         TextAlign::Right);
        row_y += row_h;
    }
}

void RomakaseUi::render_bt_page(float panel_x, float panel_w) {
    const Scheme& sc = scheme();
    fonts_.draw_text(renderer_, FontWeight::Bold, 32, "Bluetooth",
                     panel_x + 36.0f, 44.0f, sc.bright_fg, TextAlign::Left);
    renderer_.draw_rect(panel_x + 2, kHeaderH, panel_w - 2, 2, sc.muted);

    std::lock_guard<std::mutex> lock(async_mutex_);
    if (!async_status_.empty()) {
        fonts_.draw_text(renderer_, FontWeight::Medium, 24, async_status_,
                         panel_x + 36, 130, sc.bright_fg, TextAlign::Left, panel_w - 72);
    }

    if (bt_devs_.empty() && async_status_.empty()) {
        fonts_.draw_text(renderer_, FontWeight::Regular, 24, "No devices found. Press X to scan again.",
                         panel_x + 36, 130, sc.fg, TextAlign::Left);
        return;
    }

    float row_y = async_status_.empty() ? 104.0f : 164.0f;
    float row_h = 54.0f;
    int max_visible = 14;
    int start = std::max(0, bt_cursor_ - max_visible + 1);
    int end = std::min(static_cast<int>(bt_devs_.size()), start + max_visible);

    for (int i = start; i < end; ++i) {
        const auto& d = bt_devs_[static_cast<size_t>(i)];
        bool focused = (i == bt_cursor_);
        if (focused) draw_menu_focus(panel_x, row_y, panel_w, row_h);
        float cy = row_y + row_h * 0.5f;
        fonts_.draw_text(renderer_, focused ? FontWeight::Bold : FontWeight::Regular, 25,
                         d.name, panel_x + 36.0f, cy, focused ? sc.bright_fg : sc.fg,
                         TextAlign::Left, panel_w - 244 - 40 * fonts_.readability_boost());

        std::string st = d.connected ? "connected" : (d.paired ? "paired" : "pair");
        fonts_.draw_text(renderer_, FontWeight::Medium, 23, st,
                         panel_x + panel_w - 36.0f, cy, d.connected ? sc.bright_fg : sc.fg,
                         TextAlign::Right);
        row_y += row_h;
    }
}

void RomakaseUi::open_search(bool all_systems) {
    if (systems_.empty()) return;
    search_open_ = true;
    search_all_systems_ = all_systems || (systems_[selected_sys_].def.id == "recent");
    search_in_results_ = false;
    search_query_.clear();
    search_row_ = 1;
    search_col_ = 0;
    search_cursor_ = 0;
    rebuild_search_results();
    audio_.play_sfx(SfxKind::Accept);
}

void RomakaseUi::close_search() {
    search_open_ = false;
    search_in_results_ = false;
    audio_.play_sfx(SfxKind::Back);
}

void RomakaseUi::rebuild_search_results() {
    search_hits_.clear();
    if (systems_.empty()) {
        search_cursor_ = 0;
        return;
    }
    const std::string q = lowercase_ascii(search_query_);
    std::vector<SearchHit> prefix_hits;
    std::vector<SearchHit> sub_hits;

    auto scan_sys = [&](int s_idx) {
        const auto& sys = systems_[static_cast<size_t>(s_idx)];
        for (int g_idx = 0; g_idx < static_cast<int>(sys.games.size()); ++g_idx) {
            const auto& g = sys.games[static_cast<size_t>(g_idx)];
            if (q.empty()) {
                sub_hits.push_back(SearchHit{s_idx, g_idx});
                continue;
            }
            const std::string tl = lowercase_ascii(g.title);
            const size_t pos = tl.find(q);
            if (pos == 0) {
                prefix_hits.push_back(SearchHit{s_idx, g_idx});
            } else if (pos != std::string::npos) {
                sub_hits.push_back(SearchHit{s_idx, g_idx});
            } else {
                const std::string fl = lowercase_ascii(g.filename);
                if (fl.find(q) != std::string::npos) {
                    sub_hits.push_back(SearchHit{s_idx, g_idx});
                }
            }
        }
    };

    if (search_all_systems_) {
        for (int s = 0; s < static_cast<int>(systems_.size()); ++s) {
            if (systems_[static_cast<size_t>(s)].def.id == "recent") continue;
            scan_sys(s);
        }
    } else {
        scan_sys(selected_sys_);
    }

    auto cmp = [&](const SearchHit& a, const SearchHit& b) {
        const std::string& ta = systems_[static_cast<size_t>(a.sys_idx)].games[static_cast<size_t>(a.game_idx)].title;
        const std::string& tb = systems_[static_cast<size_t>(b.sys_idx)].games[static_cast<size_t>(b.game_idx)].title;
        const size_t n = std::min(ta.size(), tb.size());
        for (size_t i = 0; i < n; ++i) {
            unsigned char ca = static_cast<unsigned char>(std::tolower(static_cast<unsigned char>(ta[i])));
            unsigned char cb = static_cast<unsigned char>(std::tolower(static_cast<unsigned char>(tb[i])));
            if (ca != cb) return ca < cb;
        }
        return ta.size() < tb.size();
    };
    std::sort(prefix_hits.begin(), prefix_hits.end(), cmp);
    std::sort(sub_hits.begin(), sub_hits.end(), cmp);

    search_hits_.reserve(prefix_hits.size() + sub_hits.size());
    search_hits_.insert(search_hits_.end(), prefix_hits.begin(), prefix_hits.end());
    search_hits_.insert(search_hits_.end(), sub_hits.begin(), sub_hits.end());
    search_cursor_ = 0;
    if (search_hits_.empty()) search_in_results_ = false;
}

bool RomakaseUi::handle_search_action(Action act, double now_sec, LaunchRequest* out_launch) {
    (void)now_sec;
    if (act == Action::Filter && systems_.size() > 1) {
        if (systems_[selected_sys_].def.id != "recent") {
            search_all_systems_ = !search_all_systems_;
            rebuild_search_results();
            audio_.play_sfx(SfxKind::Move);
        }
        return false;
    }

    if (search_in_results_) {
        const int n = static_cast<int>(search_hits_.size());
        switch (act) {
            case Action::Up:
                if (n > 0) { search_cursor_ = wrap_index(search_cursor_ - 1, n); audio_.play_sfx(SfxKind::Move); }
                break;
            case Action::Down:
                if (n > 0) { search_cursor_ = wrap_index(search_cursor_ + 1, n); audio_.play_sfx(SfxKind::Move); }
                break;
            case Action::PagePrev:
                if (n > 0) { search_cursor_ = std::max(0, search_cursor_ - 5); audio_.play_sfx(SfxKind::Move); }
                break;
            case Action::PageNext:
                if (n > 0) { search_cursor_ = std::min(n - 1, search_cursor_ + 5); audio_.play_sfx(SfxKind::Move); }
                break;
            case Action::ActionY:
                search_in_results_ = false;
                audio_.play_sfx(SfxKind::Move);
                break;
            case Action::ActionX:
                if (!search_query_.empty()) {
                    search_query_.pop_back();
                    rebuild_search_results();
                }
                search_in_results_ = false;
                audio_.play_sfx(SfxKind::Back);
                break;
            case Action::Back:
                search_in_results_ = false;
                audio_.play_sfx(SfxKind::Back);
                break;
            case Action::Menu:
                close_search();
                break;
            case Action::Accept:
                if (out_launch && n > 0) {
                    const SearchHit hit = search_hits_[static_cast<size_t>(search_cursor_)];
                    auto& sys = systems_[static_cast<size_t>(hit.sys_idx)];
                    const auto& g = sys.games[static_cast<size_t>(hit.game_idx)];
                    selected_sys_ = hit.sys_idx;
                    sys.selected_game = hit.game_idx;
                    view_ = ViewMode::Gamelist;
                    favorites_only_ = false;
                    rebuild_game_filter();
                    search_open_ = false;
                    search_in_results_ = false;
                    out_launch->system_id = g.system_id.empty() ? sys.def.id : g.system_id;
                    out_launch->rom_path = g.path;
                    out_launch->rom_filename = g.filename;
                    audio_.play_sfx(SfxKind::Accept);
                    return true;
                }
                break;
            default:
                break;
        }
        return false;
    }

    const int cols = (search_row_ < 4) ? 10 : 4;
    switch (act) {
        case Action::Left:
            search_col_ = wrap_index(search_col_ - 1, cols);
            audio_.play_sfx(SfxKind::Move);
            break;
        case Action::Right:
            search_col_ = wrap_index(search_col_ + 1, cols);
            audio_.play_sfx(SfxKind::Move);
            break;
        case Action::Up:
            if (search_row_ == 0 && !search_hits_.empty()) {
                search_in_results_ = true;
            } else {
                search_row_ = wrap_index(search_row_ - 1, kSearchKeyRows);
                search_col_ = std::min(search_col_, (search_row_ < 4 ? 9 : 3));
            }
            audio_.play_sfx(SfxKind::Move);
            break;
        case Action::Down:
            search_row_ = wrap_index(search_row_ + 1, kSearchKeyRows);
            search_col_ = std::min(search_col_, (search_row_ < 4 ? 9 : 3));
            audio_.play_sfx(SfxKind::Move);
            break;
        case Action::PagePrev:
            if (!search_hits_.empty()) {
                search_cursor_ = wrap_index(search_cursor_ - 1, static_cast<int>(search_hits_.size()));
                audio_.play_sfx(SfxKind::Move);
            }
            break;
        case Action::PageNext:
            if (!search_hits_.empty()) {
                search_cursor_ = wrap_index(search_cursor_ + 1, static_cast<int>(search_hits_.size()));
                audio_.play_sfx(SfxKind::Move);
            }
            break;
        case Action::ActionX:
            if (!search_query_.empty()) {
                search_query_.pop_back();
                rebuild_search_results();
                audio_.play_sfx(SfxKind::Back);
            }
            break;
        case Action::ActionY:
            if (!search_hits_.empty()) {
                search_in_results_ = true;
                audio_.play_sfx(SfxKind::Move);
            }
            break;
        case Action::Back:
        case Action::Menu:
            close_search();
            break;
        case Action::Accept:
            if (search_row_ < 4) {
                if (search_query_.size() < 32) {
                    search_query_.push_back(kSearchKeys[search_row_][search_col_]);
                    rebuild_search_results();
                }
                audio_.play_sfx(SfxKind::Move);
            } else {
                if (search_col_ == 0) {
                    if (search_query_.size() < 32 && !search_query_.empty() && search_query_.back() != ' ') {
                        search_query_.push_back(' ');
                        rebuild_search_results();
                    }
                    audio_.play_sfx(SfxKind::Move);
                } else if (search_col_ == 1) {
                    if (!search_query_.empty()) {
                        search_query_.pop_back();
                        rebuild_search_results();
                    }
                    audio_.play_sfx(SfxKind::Back);
                } else if (search_col_ == 2) {
                    search_query_.clear();
                    rebuild_search_results();
                    audio_.play_sfx(SfxKind::Back);
                } else if (search_col_ == 3) {
                    if (!search_hits_.empty()) {
                        search_in_results_ = true;
                        audio_.play_sfx(SfxKind::Accept);
                    }
                }
            }
            break;
        default:
            break;
    }
    return false;
}

void RomakaseUi::render_search_overlay() {
    const Scheme& sc = scheme();
    const float vw = renderer_.vw();
    renderer_.draw_rect(0.0f, 0.0f, vw, kFooterY, sc.bg.with_alpha(0.84f));

    const float box_w = std::min(1160.0f, vw - 48.0f);
    const float box_h = 776.0f;
    const float bx = (vw - box_w) * 0.5f;
    const float by = kHeaderH + (kFooterY - kHeaderH - box_h) * 0.5f;
    const float pad = 26.0f;
    const float inner_w = box_w - pad * 2.0f;

    renderer_.draw_rect(bx, by, box_w, box_h, sc.bg);
    renderer_.draw_rect_outline(bx, by, box_w, box_h, 2.0f, sc.accent);

    // Header: title, scope badge, match count
    const std::string scope_lbl = search_all_systems_
        ? "ALL SYSTEMS"
        : systems_[selected_sys_].def.name;
    fonts_.draw_text(renderer_, FontWeight::Bold, 24.0f, "SEARCH  ·  " + scope_lbl,
                     bx + pad, by + 30.0f, sc.bright_fg, TextAlign::Left, inner_w - 180.0f);
    const int n_hits = static_cast<int>(search_hits_.size());
    const std::string count_lbl = std::to_string(n_hits) + (n_hits == 1 ? " match" : " matches");
    fonts_.draw_text(renderer_, FontWeight::Medium, 22.0f, count_lbl,
                     bx + box_w - pad, by + 30.0f, sc.fg, TextAlign::Right);

    // Query well
    Color well = mix(sc.bg, Color{0, 0, 0, 1}, 0.28f);
    const float qy = by + 56.0f;
    const float qh = 52.0f;
    renderer_.draw_rect(bx + pad, qy, inner_w, qh, well);
    renderer_.draw_rect_outline(bx + pad, qy, inner_w, qh, search_in_results_ ? 1.0f : 2.0f,
                                search_in_results_ ? sc.muted : sc.accent);
    if (search_query_.empty()) {
        fonts_.draw_text(renderer_, FontWeight::Medium, 24.0f, "type to search games...",
                         bx + pad + 16.0f, qy + qh * 0.5f, sc.muted, TextAlign::Left, inner_w - 32.0f);
    } else {
        fonts_.draw_text(renderer_, FontWeight::Bold, 25.0f, search_query_ + "_",
                         bx + pad + 16.0f, qy + qh * 0.5f, sc.bright_fg, TextAlign::Left, inner_w - 32.0f);
    }

    // Results list (left) + live screenshot preview (right)
    const float res_y = qy + qh + 16.0f;
    const float res_h = 310.0f;
    const float prev_w = std::min(380.0f, inner_w * 0.36f);
    const float list_w = inner_w - prev_w - 16.0f;

    renderer_.draw_rect(bx + pad, res_y, list_w, res_h, well);
    renderer_.draw_rect_outline(bx + pad, res_y, list_w, res_h, search_in_results_ ? 2.0f : 1.0f,
                                search_in_results_ ? sc.accent : sc.muted);

    if (n_hits == 0) {
        fonts_.draw_text(renderer_, FontWeight::Medium, 23.0f, "No matching games",
                         bx + pad + list_w * 0.5f, res_y + res_h * 0.5f, sc.muted, TextAlign::Center);
    } else {
        constexpr int kVisibleRows = 5;
        const float row_h = (res_h - 12.0f) / kVisibleRows;
        int start = std::clamp(search_cursor_ - kVisibleRows / 2, 0, std::max(0, n_hits - kVisibleRows));
        for (int i = 0; i < kVisibleRows && start + i < n_hits; ++i) {
            const int idx = start + i;
            const SearchHit hit = search_hits_[static_cast<size_t>(idx)];
            const auto& sys = systems_[static_cast<size_t>(hit.sys_idx)];
            const auto& g = sys.games[static_cast<size_t>(hit.game_idx)];
            const bool active = (idx == search_cursor_);
            const float ry = res_y + 6.0f + i * row_h;
            if (active) {
                Color row_bg = search_in_results_ ? sc.accent : sc.selection;
                renderer_.draw_rect(bx + pad + 6.0f, ry + 2.0f, list_w - 12.0f, row_h - 4.0f, row_bg);
            }
            const Color title_col = (active && search_in_results_) ? sc.bg : (active ? sc.bright_fg : sc.fg);
            const float tag_w = search_all_systems_ ? 100.0f : 0.0f;
            fonts_.draw_text(renderer_, active ? FontWeight::Bold : FontWeight::Medium, 22.0f, g.title,
                             bx + pad + 18.0f, ry + row_h * 0.5f, title_col, TextAlign::Left,
                             list_w - 36.0f - tag_w);
            if (search_all_systems_) {
                const Color tag_col = (active && search_in_results_) ? sc.bg : sc.muted;
                fonts_.draw_text(renderer_, FontWeight::Bold, 17.0f, sys.def.id,
                                 bx + pad + list_w - 18.0f, ry + row_h * 0.5f, tag_col, TextAlign::Right);
            }
        }
    }

    // Preview box on the right
    const float prev_x = bx + pad + list_w + 16.0f;
    renderer_.draw_rect(prev_x, res_y, prev_w, res_h, well);
    renderer_.draw_rect_outline(prev_x, res_y, prev_w, res_h, 1.0f, sc.muted);
    if (n_hits > 0) {
        const SearchHit hit = search_hits_[static_cast<size_t>(search_cursor_)];
        const auto& sys = systems_[static_cast<size_t>(hit.sys_idx)];
        const auto& g = sys.games[static_cast<size_t>(hit.game_idx)];
        Texture tex = !g.cover_path.empty() ? textures_.get_async(g.cover_path, false, false, true) : Texture{};
        if (!tex.id) tex = textures_.get_async(scene_path(sys.def.scene), true, true);
        if (tex.id && tex.width > 0 && tex.height > 0) {
            const float max_w = prev_w - 16.0f;
            const float max_h = res_h - 16.0f;
            const float aspect = static_cast<float>(tex.width) / static_cast<float>(tex.height);
            float dw = max_w;
            float dh = dw / aspect;
            if (dh > max_h) { dh = max_h; dw = dh * aspect; }
            renderer_.draw_texture(tex.id, prev_x + (prev_w - dw) * 0.5f,
                                   res_y + (res_h - dh) * 0.5f, dw, dh, Color{1, 1, 1, 1});
        }
    }

    // On-screen keyboard (5 rows: 4x10 chars + 1x4 action bar)
    const float key_gap = 7.0f;
    const float grid_x = bx + pad;
    const float grid_y = res_y + res_h + 18.0f;
    const float key_h = 54.0f;
    const float key_w = (inner_w - key_gap * 9.0f) / 10.0f;

    for (int r = 0; r < 4; ++r) {
        for (int c = 0; c < 10; ++c) {
            const bool foc = (!search_in_results_ && search_row_ == r && search_col_ == c);
            const float kx = grid_x + c * (key_w + key_gap);
            const float ky = grid_y + r * (key_h + key_gap);
            renderer_.draw_rect(kx, ky, key_w, key_h, foc ? sc.accent : sc.selection);
            fonts_.draw_text(renderer_, FontWeight::Bold, 23.0f, std::string(1, kSearchKeys[r][c]),
                             kx + key_w * 0.5f, ky + key_h * 0.5f,
                             foc ? sc.bg : sc.bright_fg, TextAlign::Center);
        }
    }

    const float ay = grid_y + 4.0f * (key_h + key_gap);
    const float act_w = (inner_w - key_gap * 3.0f) / 4.0f;
    for (int c = 0; c < 4; ++c) {
        const bool foc = (!search_in_results_ && search_row_ == 4 && search_col_ == c);
        const float kx = grid_x + c * (act_w + key_gap);
        const bool disabled = (c == 3 && n_hits == 0);
        Color fill = foc ? sc.accent : sc.selection;
        Color fg = foc ? sc.bg : (disabled ? sc.muted : sc.bright_fg);
        renderer_.draw_rect(kx, ay, act_w, key_h, fill);
        fonts_.draw_text(renderer_, FontWeight::Bold, 20.0f, kSearchActionLabels[c],
                         kx + act_w * 0.5f, ay + key_h * 0.5f, fg, TextAlign::Center);
    }
}

void RomakaseUi::render_osk_overlay() {
    const Scheme& sc = scheme();
    const float vw = renderer_.vw();
    float box_w = std::min(1020.0f, vw - 48.0f);
    float box_h = 460.0f;
    float bx = (vw - box_w) * 0.5f;
    float by = (GlRenderer::VH - box_h) * 0.5f - 20.0f;

    renderer_.draw_rect(bx, by, box_w, box_h, sc.bg);
    renderer_.draw_rect_outline(bx, by, box_w, box_h, 2.0f, sc.accent);

    fonts_.draw_text(renderer_, FontWeight::Bold, 22.0f, "PASSWORD FOR " + osk_ssid_,
                     bx + 28.0f, by + 34.0f, sc.bright_fg, TextAlign::Left, box_w - 56.0f);

    Color well = mix(sc.bg, Color{0, 0, 0, 1}, 0.25f);
    renderer_.draw_rect(bx + 28.0f, by + 62.0f, box_w - 56.0f, 52.0f, well);
    renderer_.draw_rect_outline(bx + 28.0f, by + 62.0f, box_w - 56.0f, 52.0f, 1.0f, sc.muted);
    fonts_.draw_text(renderer_, FontWeight::Medium, 24.0f, std::string(osk_text_.size(), '*') + "_",
                     bx + 44.0f, by + 88.0f, sc.bright_fg, TextAlign::Left, box_w - 88.0f);

    float key_gap = 8.0f;
    float grid_x = bx + 28.0f;
    float grid_y = by + 134.0f;
    float key_w = (box_w - 56.0f - key_gap * 11.0f) / 12.0f;
    float key_h = 54.0f;

    for (int r = 0; r < 4; ++r) {
        const char* row_str = osk_shift_ ? kOskUpper[r] : kOskLower[r];
        for (int c = 0; c < 12; ++c) {
            bool foc = (osk_row_ == r && osk_col_ == c);
            float kx = grid_x + c * (key_w + key_gap);
            float ky = grid_y + r * (key_h + key_gap);
            renderer_.draw_rect(kx, ky, key_w, key_h, foc ? sc.accent : sc.selection);
            fonts_.draw_text(renderer_, FontWeight::Bold, 22.0f, std::string(1, row_str[c]),
                             kx + key_w * 0.5f, ky + key_h * 0.5f,
                             foc ? sc.bg : sc.bright_fg, TextAlign::Center);
        }
    }

    float ay = grid_y + 4 * (key_h + key_gap);
    float act_w = (box_w - 56.0f - key_gap * 4.0f) / 5.0f;
    for (int c = 0; c < 5; ++c) {
        bool foc = (osk_row_ == 4 && osk_col_ == c);
        float kx = grid_x + c * (act_w + key_gap);
        Color fill = foc ? sc.accent : ((c == 0 && osk_shift_) ? sc.muted : sc.selection);
        renderer_.draw_rect(kx, ay, act_w, key_h, fill);
        fonts_.draw_text(renderer_, FontWeight::Bold, 19.0f, kOskActionLabels[c],
                         kx + act_w * 0.5f, ay + key_h * 0.5f,
                         foc ? sc.bg : sc.bright_fg, TextAlign::Center);
    }
}

void RomakaseUi::render_menu_overlay() {
    const Scheme& sc = scheme();
    const float vw = renderer_.vw();
    float t = menu_anim_;

    renderer_.draw_rect(0, 0, vw, kFooterY, sc.bg.with_alpha(0.76f * t));

    float panel_w = std::min(768.0f + 160 * fonts_.readability_boost(), vw * 0.84f);
    float panel_x = vw - panel_w * t;
    renderer_.draw_rect(panel_x, 0, panel_w, kFooterY, sc.bg);
    renderer_.draw_rect(panel_x, 0, 2, kFooterY, sc.muted);

    if (menu_page_ == MenuPage::Wifi || menu_page_ == MenuPage::WifiOsk) {
        render_wifi_page(panel_x, panel_w);
    } else if (menu_page_ == MenuPage::Bluetooth) {
        render_bt_page(panel_x, panel_w);
    } else {
        fonts_.draw_text(renderer_, FontWeight::Bold, 32, "Settings",
                         panel_x + 36.0f, 44.0f, sc.bright_fg, TextAlign::Left);
        renderer_.draw_rect(panel_x + 2, kHeaderH, panel_w - 2, 2, sc.muted);

        float row_y = 104;
        const float row_h = std::min(52.0f, (kFooterY - row_y - 62) / menu_rows_.size());

        for (int i = 0; i < static_cast<int>(menu_rows_.size()); ++i) {
            MenuRowKind kind = menu_rows_[static_cast<size_t>(i)];
            bool focused = (i == menu_cursor_);

            if (kind == MenuRowKind::Scope || (kind == MenuRowKind::Shader && i == 2) ||
                kind == MenuRowKind::Reboot || kind == MenuRowKind::Volume ||
                (kind == MenuRowKind::Wifi && i > 0 && menu_rows_[static_cast<size_t>(i - 1)] != MenuRowKind::Volume)) {
                renderer_.draw_rect(panel_x + 36, row_y + 7, panel_w - 72, 2, sc.muted);
                row_y += 16;
            }

            if (focused) draw_menu_focus(panel_x, row_y, panel_w, row_h);

            float cy = row_y + row_h * 0.5f;
            Color lbl_col = focused ? sc.bright_fg : sc.fg;
            Color val_col = focused ? sc.bright_fg : mix(sc.fg, sc.bg, 0.13f);

            const auto weight = focused ? FontWeight::Bold : FontWeight::Regular;
            const auto label = menu_row_label(kind);
            fonts_.draw_text(renderer_, weight, 25, label, panel_x + 36.0f, cy, lbl_col, TextAlign::Left);

            std::string val = menu_row_value(kind);
            if (!val.empty()) {
                bool cyclable = (kind != MenuRowKind::Wifi && kind != MenuRowKind::Bluetooth &&
                                 kind != MenuRowKind::WebDropQr && kind != MenuRowKind::Rescan &&
                                 kind != MenuRowKind::Reboot && kind != MenuRowKind::Poweroff &&
                                 kind != MenuRowKind::Quit);
                std::string shown = (focused && cyclable) ? ("< " + val + " >") : val;
                float right_x = panel_x + panel_w - 36.0f;
                if (kind == MenuRowKind::Scheme) {
                    float sw_x = right_x - 54.0f;
                    renderer_.draw_rect(sw_x, cy - 8.0f, 16.0f, 16.0f, sc.bg);
                    renderer_.draw_rect_outline(sw_x, cy - 8.0f, 16.0f, 16.0f, 1.0f, sc.muted);
                    renderer_.draw_rect(sw_x + 19.0f, cy - 8.0f, 16.0f, 16.0f, sc.accent);
                    renderer_.draw_rect(sw_x + 38.0f, cy - 8.0f, 16.0f, 16.0f, sc.bright_fg);
                    right_x = sw_x - 14.0f;
                }
                const float label_end = panel_x + 36 + fonts_.measure_width(weight, 25, label);
                fonts_.draw_text(renderer_, FontWeight::Medium, 24, shown,
                                 right_x, cy, val_col, TextAlign::Right, right_x - label_end - 28);
            }

            row_y += row_h;
        }
    }

    if (menu_page_ == MenuPage::WifiOsk || menu_page_ == MenuPage::WebDropQr)
        renderer_.draw_rect(0, 0, vw, kFooterY, sc.bg.with_alpha(0.78f));
}

void RomakaseUi::render_toast(double now_sec) {
    if (toast_text_.empty() || now_sec >= toast_until_) return;
    const Scheme& sc = scheme();
    const float vw = renderer_.vw();
    float alpha = static_cast<float>(std::min(1.0, (toast_until_ - now_sec) * 2.5));
    const auto message = fonts_.ellipsize(FontWeight::Medium, 24, toast_text_, vw - 120);
    float tw = fonts_.measure_width(FontWeight::Medium, 24, message);
    float box_w = tw + 44.0f;
    float box_h = 56.0f;
    float bx = vw * 0.5f - box_w * 0.5f;
    float by = 118.0f;

    renderer_.draw_rect(bx, by, box_w, box_h, sc.selection.with_alpha(0.95f * alpha));
    renderer_.draw_rect_outline(bx, by, box_w, box_h, 2.0f, sc.accent.with_alpha(alpha));
    fonts_.draw_text(renderer_, FontWeight::Medium, 24, message,
                     vw * 0.5f, by + box_h * 0.5f, sc.bright_fg.with_alpha(alpha), TextAlign::Center);
}

} // namespace rk
