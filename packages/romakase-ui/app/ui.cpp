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

constexpr float kBandY = 491.0f;
constexpr float kCardW = 636.0f;
constexpr float kCardH = 446.0f;
constexpr float kSliceW = 167.0f;
constexpr float kSliceH = 351.0f;
constexpr float kGap = 20.0f;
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

int wrap_index(int i, int n) {
    if (n <= 0) return 0;
    int r = i % n;
    return r < 0 ? r + n : r;
}

float slot_center_x(float pos) {
    float s = pos < 0.0f ? -1.0f : (pos > 0.0f ? 1.0f : 0.0f);
    float a = std::abs(pos);
    float first_step = kCardW * 0.5f + kGap + kSliceW * 0.5f;
    float next_step = kSliceW + kGap;
    if (a <= 1.0f) {
        return GlRenderer::VW * 0.5f + s * a * first_step;
    }
    return GlRenderer::VW * 0.5f + s * (first_step + (a - 1.0f) * next_step);
}

std::string lowercase_ascii(std::string s) {
    for (char& c : s) c = static_cast<char>(std::tolower(static_cast<unsigned char>(c)));
    return s;
}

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

void RomakaseUi::init(const std::string& initial_scheme_override, ViewMode initial_view) {
    conf_.load(paths_.conf_path);
    state_.load(paths_.state_path);
    lan_ip_ = get_lan_ip();

    std::string scheme_id = initial_scheme_override;
    if (scheme_id.empty()) {
        scheme_id = conf_.get("ui", "", "scheme");
    }
    if (!scheme_id.empty()) {
        scheme_idx_ = find_scheme_index(scheme_id);
    }

    std::string music_val = lowercase_ascii(conf_.get("ui", "", "music"));
    music_enabled_ = !(music_val == "0" || music_val == "false" || music_val == "no" || music_val == "off");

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
    }
    const auto& cur = systems_[selected_sys_];
    textures_.get_sync(logo_path(cur.def.logo), false, true);
    if (view_ == ViewMode::Gamelist && !filtered_games_.empty()) {
        const auto& g = cur.games[filtered_games_[selected_filtered_pos_]];
        if (!g.cover_path.empty()) {
            textures_.get_sync(g.cover_path, false, false);
        }
    }
}

void RomakaseUi::rebuild_game_filter() {
    filtered_games_.clear();
    selected_filtered_pos_ = 0;
    if (systems_.empty()) return;

    auto& sys = systems_[selected_sys_];
    for (int i = 0; i < static_cast<int>(sys.games.size()); ++i) {
        if (!favorites_only_ || sys.games[i].favorite) {
            filtered_games_.push_back(i);
        }
    }
    if (filtered_games_.empty() && favorites_only_) {
        favorites_only_ = false;
        for (int i = 0; i < static_cast<int>(sys.games.size()); ++i) {
            filtered_games_.push_back(i);
        }
    }
    for (int p = 0; p < static_cast<int>(filtered_games_.size()); ++p) {
        if (filtered_games_[p] == sys.selected_game) {
            selected_filtered_pos_ = p;
            return;
        }
    }
    if (!filtered_games_.empty()) {
        sys.selected_game = filtered_games_[0];
    }
}

void RomakaseUi::select_system(int new_index, int delta_hint) {
    if (systems_.empty()) return;
    int n = static_cast<int>(systems_.size());
    int wrapped = wrap_index(new_index, n);
    if (wrapped == selected_sys_ && n > 1) return;
    selected_sys_ = wrapped;
    if (n > 1) {
        sys_anim_ = std::clamp(sys_anim_ + static_cast<float>(delta_hint), -2.5f, 2.5f);
        meta_alpha_ = 0.0f;
    }
    state_.last_system = systems_[selected_sys_].def.id;
    state_.save(paths_.state_path);
    rebuild_game_filter();
}

void RomakaseUi::select_game(int new_pos, int delta_hint) {
    if (systems_.empty() || filtered_games_.empty()) return;
    int n = static_cast<int>(filtered_games_.size());
    int wrapped = wrap_index(new_pos, n);
    if (wrapped == selected_filtered_pos_ && n > 1) return;
    selected_filtered_pos_ = wrapped;
    systems_[selected_sys_].selected_game = filtered_games_[selected_filtered_pos_];
    if (n > 1) {
        game_anim_ = std::clamp(game_anim_ + static_cast<float>(delta_hint), -2.5f, 2.5f);
        meta_alpha_ = 0.0f;
    }
}

void RomakaseUi::open_menu() {
    menu_open_ = true;
    menu_page_ = MenuPage::Main;
    confirm_armed_ = false;
    volume_pct_ = read_volume_percent();
    lan_ip_ = get_lan_ip();
    if (view_ == ViewMode::Gamelist && !systems_.empty() && !filtered_games_.empty()) {
        menu_scope_ = MenuScope::System;
    } else {
        menu_scope_ = MenuScope::Global;
    }
    build_menu_rows();
    menu_cursor_ = 0;
}

void RomakaseUi::close_menu() {
    menu_open_ = false;
    menu_page_ = MenuPage::Main;
    confirm_armed_ = false;
}

void RomakaseUi::build_menu_rows() {
    menu_rows_.clear();
    menu_rows_.push_back(MenuRowKind::Scheme);
    menu_rows_.push_back(MenuRowKind::Music);
    if (!systems_.empty()) {
        menu_rows_.push_back(MenuRowKind::Scope);
    }
    menu_rows_.push_back(MenuRowKind::Shader);
    menu_rows_.push_back(MenuRowKind::Scaling);
    menu_rows_.push_back(MenuRowKind::Aspect);
    menu_rows_.push_back(MenuRowKind::Runahead);
    menu_rows_.push_back(MenuRowKind::Rewind);
    menu_rows_.push_back(MenuRowKind::Autosave);
    menu_rows_.push_back(MenuRowKind::ShowFps);
    if (volume_pct_ >= 0) {
        menu_rows_.push_back(MenuRowKind::Volume);
    }
    menu_rows_.push_back(MenuRowKind::Wifi);
    menu_rows_.push_back(MenuRowKind::Bluetooth);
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
    return systems_[selected_sys_].def.id;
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
        case MenuRowKind::Scheme:    return "colour scheme";
        case MenuRowKind::Music:     return "background music";
        case MenuRowKind::Scope:     return "settings scope";
        case MenuRowKind::Shader:    return "shader";
        case MenuRowKind::Scaling:   return "scaling";
        case MenuRowKind::Aspect:    return "aspect ratio";
        case MenuRowKind::Runahead:  return "run-ahead frames";
        case MenuRowKind::Rewind:    return "rewind";
        case MenuRowKind::Autosave:  return "auto-save";
        case MenuRowKind::ShowFps:   return "show fps";
        case MenuRowKind::Volume:    return "volume";
        case MenuRowKind::Wifi:      return "wi-fi";
        case MenuRowKind::Bluetooth: return "bluetooth";
        case MenuRowKind::Rescan:    return "rescan games";
        case MenuRowKind::Reboot:    return "reboot";
        case MenuRowKind::Poweroff:  return "power off";
        case MenuRowKind::Quit:      return "quit ui";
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
            if (menu_scope_ == MenuScope::Global) return "global";
            if (menu_scope_ == MenuScope::System) return "system: " + scope;
            return "game";
        case MenuRowKind::Shader:    return fmt_opt(conf_.get(scope, game, "shader"));
        case MenuRowKind::Scaling:   return fmt_opt(conf_.get(scope, game, "scaling"));
        case MenuRowKind::Aspect:    return fmt_opt(conf_.get(scope, game, "aspect"));
        case MenuRowKind::Runahead:  return fmt_opt(conf_.get(scope, game, "runahead"));
        case MenuRowKind::Rewind:    return fmt_opt(conf_.get(scope, game, "rewind"));
        case MenuRowKind::Autosave:  return fmt_opt(conf_.get(scope, game, "autosave"));
        case MenuRowKind::ShowFps:   return fmt_opt(conf_.get(scope, game, "show_fps"));
        case MenuRowKind::Volume:    return std::to_string(volume_pct_) + "%";
        case MenuRowKind::Wifi:      return "configure >";
        case MenuRowKind::Bluetooth: return "pair pads >";
        case MenuRowKind::Rescan:    return "run";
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
    std::thread([this]() {
        auto list = wifi_scan_networks();
        {
            std::lock_guard<std::mutex> lock(async_mutex_);
            wifi_nets_ = std::move(list);
            wifi_cursor_ = 0;
            async_status_.clear();
        }
        async_busy_ = false;
    }).detach();
}

void RomakaseUi::start_wifi_connect(const std::string& ssid, const std::string& pass) {
    if (async_busy_.exchange(true)) return;
    {
        std::lock_guard<std::mutex> lock(async_mutex_);
        async_status_ = "connecting to " + ssid + "...";
    }
    std::thread([this, ssid, pass]() {
        std::string msg;
        wifi_connect_network(ssid, pass, msg);
        auto list = wifi_scan_networks();
        std::string ip = get_lan_ip();
        {
            std::lock_guard<std::mutex> lock(async_mutex_);
            wifi_nets_ = std::move(list);
            lan_ip_ = ip;
            async_status_.clear();
            pending_toast_ = msg;
        }
        async_busy_ = false;
    }).detach();
}

void RomakaseUi::start_bt_refresh(bool with_scan) {
    if (async_busy_.exchange(true)) return;
    {
        std::lock_guard<std::mutex> lock(async_mutex_);
        async_status_ = with_scan ? "scanning bluetooth (5s)..." : "loading devices...";
    }
    std::thread([this, with_scan]() {
        if (with_scan) bt_scan_brief(5);
        auto list = bt_list_devices();
        {
            std::lock_guard<std::mutex> lock(async_mutex_);
            bt_devs_ = std::move(list);
            if (bt_cursor_ >= static_cast<int>(bt_devs_.size())) bt_cursor_ = 0;
            async_status_.clear();
        }
        async_busy_ = false;
    }).detach();
}

void RomakaseUi::start_bt_toggle(const BtDevice& dev) {
    if (async_busy_.exchange(true)) return;
    {
        std::lock_guard<std::mutex> lock(async_mutex_);
        async_status_ = (dev.connected ? "disconnecting " : "connecting ") + dev.name + "...";
    }
    std::thread([this, dev]() {
        std::string msg;
        bt_toggle_device(dev, msg);
        auto list = bt_list_devices();
        {
            std::lock_guard<std::mutex> lock(async_mutex_);
            bt_devs_ = std::move(list);
            async_status_.clear();
            pending_toast_ = msg;
        }
        async_busy_ = false;
    }).detach();
}

void RomakaseUi::handle_osk_action(Action act, double now_sec) {
    (void)now_sec;
    int cols = (osk_row_ < 4) ? 12 : 5;
    switch (act) {
        case Action::Left:
            osk_col_ = wrap_index(osk_col_ - 1, cols);
            break;
        case Action::Right:
            osk_col_ = wrap_index(osk_col_ + 1, cols);
            break;
        case Action::Up:
            osk_row_ = wrap_index(osk_row_ - 1, kOskRows);
            osk_col_ = std::min(osk_col_, (osk_row_ < 4 ? 11 : 4));
            break;
        case Action::Down:
            osk_row_ = wrap_index(osk_row_ + 1, kOskRows);
            osk_col_ = std::min(osk_col_, (osk_row_ < 4 ? 11 : 4));
            break;
        case Action::ActionY:
            osk_shift_ = !osk_shift_;
            break;
        case Action::ActionX:
            if (!osk_text_.empty()) osk_text_.pop_back();
            break;
        case Action::Back:
        case Action::Menu:
            menu_page_ = MenuPage::Wifi;
            break;
        case Action::Accept:
            if (osk_row_ < 4) {
                const char* row_str = osk_shift_ ? kOskUpper[osk_row_] : kOskLower[osk_row_];
                if (osk_text_.size() < 63) osk_text_.push_back(row_str[osk_col_]);
            } else {
                if (osk_col_ == 0) osk_shift_ = !osk_shift_;
                else if (osk_col_ == 1) { if (osk_text_.size() < 63) osk_text_.push_back(' '); }
                else if (osk_col_ == 2) { if (!osk_text_.empty()) osk_text_.pop_back(); }
                else if (osk_col_ == 3) {
                    menu_page_ = MenuPage::Wifi;
                    start_wifi_connect(osk_ssid_, osk_text_);
                } else {
                    menu_page_ = MenuPage::Wifi;
                }
            }
            break;
        default:
            break;
    }
}

void RomakaseUi::handle_menu_action(Action act, double now_sec, bool& out_quit) {
    if (menu_page_ == MenuPage::WifiOsk) {
        handle_osk_action(act, now_sec);
        return;
    }

    if (menu_page_ == MenuPage::Wifi) {
        if (act == Action::Back) { menu_page_ = MenuPage::Main; return; }
        if (act == Action::Menu) { close_menu(); return; }
        if (act == Action::ActionX) { start_wifi_scan(); return; }
        std::lock_guard<std::mutex> lock(async_mutex_);
        int n = static_cast<int>(wifi_nets_.size());
        if (n == 0) return;
        if (act == Action::Up) wifi_cursor_ = wrap_index(wifi_cursor_ - 1, n);
        else if (act == Action::Down) wifi_cursor_ = wrap_index(wifi_cursor_ + 1, n);
        else if (act == Action::Accept && !async_busy_) {
            WifiNetwork net = wifi_nets_[static_cast<size_t>(wifi_cursor_)];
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
        if (act == Action::Back) { menu_page_ = MenuPage::Main; return; }
        if (act == Action::Menu) { close_menu(); return; }
        if (act == Action::ActionX) { start_bt_refresh(true); return; }
        std::lock_guard<std::mutex> lock(async_mutex_);
        int n = static_cast<int>(bt_devs_.size());
        if (n == 0) return;
        if (act == Action::Up) bt_cursor_ = wrap_index(bt_cursor_ - 1, n);
        else if (act == Action::Down) bt_cursor_ = wrap_index(bt_cursor_ + 1, n);
        else if (act == Action::Accept && !async_busy_) {
            BtDevice dev = bt_devs_[static_cast<size_t>(bt_cursor_)];
            start_bt_toggle(dev);
        }
        return;
    }

    // Main settings page
    MenuRowKind cur = menu_rows_[static_cast<size_t>(menu_cursor_)];
    switch (act) {
        case Action::Up:
            menu_cursor_ = wrap_index(menu_cursor_ - 1, static_cast<int>(menu_rows_.size()));
            confirm_armed_ = false;
            break;
        case Action::Down:
            menu_cursor_ = wrap_index(menu_cursor_ + 1, static_cast<int>(menu_rows_.size()));
            confirm_armed_ = false;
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
                start_wifi_scan();
            } else if (cur == MenuRowKind::Bluetooth) {
                menu_page_ = MenuPage::Bluetooth;
                start_bt_refresh(false);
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
            } else if (cur == MenuRowKind::Poweroff) {
                if (confirm_armed_ && confirm_kind_ == cur) {
                    run_system_power_action("poweroff");
                    out_quit = true;
                    return;
                }
                confirm_armed_ = true;
                confirm_kind_ = cur;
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

    {
        std::lock_guard<std::mutex> lock(async_mutex_);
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
            toast_text_ = "library rescanned";
            toast_until_ = now_sec + 2.0;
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
                case Action::Accept:
                    view_ = ViewMode::Gamelist;
                    favorites_only_ = false;
                    rebuild_game_filter();
                    game_anim_ = 0.0f;
                    meta_alpha_ = 0.0f;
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
                    break;
                case Action::ActionY: {
                    if (!filtered_games_.empty()) {
                        auto& sys = systems_[selected_sys_];
                        auto& g = sys.games[filtered_games_[selected_filtered_pos_]];
                        g.favorite = state_.toggle_favorite(sys.def.id, g.filename);
                        state_.save(paths_.state_path);
                        toast_text_ = g.favorite ? "added to favorites" : "removed from favorites";
                        toast_until_ = now_sec + 1.6;
                        if (favorites_only_) rebuild_game_filter();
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
                    }
                    break;
                }
                case Action::ActionX: {
                    int n = static_cast<int>(filtered_games_.size());
                    if (n > 1) {
                        int pick = selected_filtered_pos_;
                        while (pick == selected_filtered_pos_) pick = std::rand() % n;
                        select_game(pick, pick > selected_filtered_pos_ ? 1 : -1);
                    }
                    break;
                }
                case Action::Accept: {
                    if (out_launch && !filtered_games_.empty()) {
                        const auto& sys = systems_[selected_sys_];
                        const auto& g = sys.games[filtered_games_[selected_filtered_pos_]];
                        out_launch->system_id = sys.def.id;
                        out_launch->rom_path = g.path;
                        out_launch->rom_filename = g.filename;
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

    return true;
}

void RomakaseUi::on_game_returned(const LaunchRequest& req) {
    std::int64_t now_epoch = static_cast<std::int64_t>(std::time(nullptr));
    state_.record_play(req.system_id, req.rom_filename, now_epoch);
    state_.save(paths_.state_path);
    for (auto& sys : systems_) {
        if (sys.def.id != req.system_id) continue;
        for (auto& g : sys.games) {
            if (g.filename == req.rom_filename) {
                g.last_played = now_epoch;
                g.play_count += 1;
                break;
            }
        }
    }
}

bool RomakaseUi::is_animating() const {
    return sys_anim_ != 0.0f || game_anim_ != 0.0f || meta_alpha_ < 1.0f ||
           (menu_anim_ > 0.0f && menu_anim_ < 1.0f) || textures_.has_pending() || async_busy_;
}

void RomakaseUi::render(double now_sec) {
    const Scheme& sc = scheme();

    renderer_.draw_pixel_field(static_cast<float>(now_sec), sc.accent, 0.20f);

    if (systems_.empty()) {
        render_empty_state();
    } else if (view_ == ViewMode::System) {
        render_system_view();
    } else {
        render_gamelist_view();
    }

    render_top_bar(now_sec);
    render_bottom_bar();

    if (menu_anim_ > 0.002f) {
        render_menu_overlay();
        if (menu_page_ == MenuPage::WifiOsk) {
            render_osk_overlay();
        }
    }

    render_toast(now_sec);

    if (screensaver_dim_ > 0.005f) {
        renderer_.draw_rect(0.0f, 0.0f, GlRenderer::VW, GlRenderer::VH,
                            Color{0.0f, 0.0f, 0.0f, screensaver_dim_});
    }
}

void RomakaseUi::render_top_bar(double now_sec) {
    (void)now_sec;
    const Scheme& sc = scheme();
    renderer_.draw_full_rule(63.0f, 1.0f, sc.muted);
    renderer_.draw_wordmark(40.0f, 32.0f, 24.0f, sc.bright_fg, sc.accent, sc.muted);

    std::time_t t = std::time(nullptr);
    std::tm tm{};
    localtime_r(&t, &tm);
    char clock_buf[16];
    std::snprintf(clock_buf, sizeof(clock_buf), "%02d:%02d", tm.tm_hour, tm.tm_min);
    fonts_.draw_text(renderer_, FontWeight::Medium, 22.0f, clock_buf,
                     960.0f, 32.0f, sc.fg, TextAlign::Center);

    std::string status;
    if (favorites_only_ && view_ == ViewMode::Gamelist) status += "favorites";
    if (controller_count_ > 0) {
        if (!status.empty()) status += "  ·  ";
        status += std::to_string(controller_count_) + (controller_count_ == 1 ? " pad" : " pads");
    }
    if (!status.empty()) {
        fonts_.draw_text(renderer_, FontWeight::Medium, 20.0f, status,
                         1880.0f, 32.0f, sc.fg, TextAlign::Right);
    }
}

float RomakaseUi::draw_hint_pill(float x, float y, const std::string& cap, const std::string& label) {
    const Scheme& sc = scheme();
    float cap_w = fonts_.measure_width(FontWeight::Bold, 16.0f, cap);
    float pill_w = std::max(28.0f, cap_w + 16.0f);
    float pill_h = 26.0f;

    renderer_.draw_rect(x, y - pill_h * 0.5f, pill_w, pill_h, sc.selection, 3.0f);
    fonts_.draw_text(renderer_, FontWeight::Bold, 16.0f, cap,
                     x + pill_w * 0.5f, y, sc.bright_fg, TextAlign::Center);

    float label_x = x + pill_w + 10.0f;
    fonts_.draw_text(renderer_, FontWeight::Medium, 21.0f, label,
                     label_x, y, sc.fg, TextAlign::Left);
    float label_w = fonts_.measure_width(FontWeight::Medium, 21.0f, label);
    return label_x + label_w + 26.0f;
}

void RomakaseUi::render_bottom_bar() {
    const Scheme& sc = scheme();
    renderer_.draw_full_rule(988.0f, 1.0f, sc.muted);
    float y = 1031.0f;
    float x = 40.0f;

    if (menu_open_) {
        if (menu_page_ == MenuPage::WifiOsk) {
            x = draw_hint_pill(x, y, "A", "type");
            x = draw_hint_pill(x, y, "X", "delete");
            x = draw_hint_pill(x, y, "Y", "shift");
            draw_hint_pill(x, y, "B", "cancel");
        } else if (menu_page_ == MenuPage::Wifi || menu_page_ == MenuPage::Bluetooth) {
            x = draw_hint_pill(x, y, "↑↓", "move");
            x = draw_hint_pill(x, y, "A", "connect");
            x = draw_hint_pill(x, y, "X", "scan");
            draw_hint_pill(x, y, "B", "back");
        } else {
            x = draw_hint_pill(x, y, "↑↓", "move");
            x = draw_hint_pill(x, y, "←→", "change");
            x = draw_hint_pill(x, y, "A", "select");
            draw_hint_pill(x, y, "B", "close");
        }
        return;
    }

    if (systems_.empty()) {
        x = draw_hint_pill(x, y, "START", "menu");
        draw_hint_pill(x, y, "F5", "rescan");
        return;
    }

    if (view_ == ViewMode::System) {
        x = draw_hint_pill(x, y, "START", "menu");
        x = draw_hint_pill(x, y, "A", "select");
        draw_hint_pill(x, y, "←→", "choose");
    } else {
        x = draw_hint_pill(x, y, "START", "menu");
        x = draw_hint_pill(x, y, "A", "play");
        x = draw_hint_pill(x, y, "B", "back");
        x = draw_hint_pill(x, y, "Y", "favorite");
        x = draw_hint_pill(x, y, "X", "random");
        draw_hint_pill(x, y, "L/R", "system");

        const auto& sys = systems_[selected_sys_];
        int favs = 0;
        for (const auto& g : sys.games) if (g.favorite) ++favs;
        std::string right_info = std::to_string(selected_filtered_pos_ + 1) + "/" +
                                 std::to_string(filtered_games_.size()) +
                                 "   ★ " + std::to_string(favs);
        fonts_.draw_text(renderer_, FontWeight::Medium, 21.0f, right_info,
                         1880.0f, y, sc.fg, TextAlign::Right);
    }
}

void RomakaseUi::render_empty_state() {
    const Scheme& sc = scheme();
    Color well = mix(sc.bg, Color{0, 0, 0, 1}, 0.22f);
    Texture tex = textures_.get_async(scene_path("sushi-bar"), true, true);
    renderer_.draw_parallelogram(tex.id, tex.width, tex.height,
                                 960.0f, kBandY, kCardW, kCardH,
                                 0.45f, 0.50f, 1.0f, 1.0f, 1.0f,
                                 3.0f, sc.accent, well);

    fonts_.draw_text(renderer_, FontWeight::Bold, 44.0f, "No games yet",
                     960.0f, 775.0f, sc.bright_fg, TextAlign::Center);
    std::string url = lan_ip_.empty() ? "http://romakase" : ("http://" + lan_ip_);
    fonts_.draw_text(renderer_, FontWeight::Regular, 22.0f,
                     "open " + url + " in a browser to drop roms  ·  games appear automatically",
                     960.0f, 845.0f, sc.fg, TextAlign::Center);
}

void RomakaseUi::render_system_view() {
    const Scheme& sc = scheme();
    const int n = static_cast<int>(systems_.size());
    Color well = mix(sc.bg, Color{0, 0, 0, 1}, 0.22f);
    Color slice_border = mix(sc.bg, sc.fg, 0.42f);

    static constexpr int kOrder[] = {-4, 4, -3, 3, -2, 2, -1, 1, 0};
    for (int k : kOrder) {
        float pos = static_cast<float>(k) + sys_anim_;
        float a = std::abs(pos);
        if (a >= 3.95f) continue;

        const auto& sys = systems_[wrap_index(selected_sys_ + k, n)];
        Texture tex = textures_.get_async(scene_path(sys.def.scene), true, true);

        float t = std::clamp(a, 0.0f, 1.0f);
        float cx = slot_center_x(pos);
        float w = kCardW + (kSliceW - kCardW) * t;
        float h = kCardH + (kSliceH - kCardH) * t;
        float brightness = 1.0f + (0.74f - 1.0f) * t;
        float saturation = 1.0f + (0.92f - 1.0f) * t;
        float border_px = 3.0f + (1.0f - 3.0f) * t;
        Color border_col = mix(sc.accent, slice_border, t);
        float opacity = a > 3.0f ? std::clamp(4.0f - a, 0.0f, 1.0f) : 1.0f;

        renderer_.draw_parallelogram(
            tex.id, tex.width, tex.height,
            cx, kBandY, w, h,
            sys.def.slice_focus_x, 0.50f,
            brightness, saturation, opacity,
            border_px, border_col, well);
    }

    const auto& cur = systems_[selected_sys_];
    float slide_y = (1.0f - meta_alpha_) * 8.0f;
    Color logo_col = sc.bright_fg.with_alpha(meta_alpha_);
    Color fg_col = sc.fg.with_alpha(meta_alpha_);
    Color dot_col = sc.dark_fg.with_alpha(meta_alpha_);

    Texture logo = textures_.get_async(logo_path(cur.def.logo), false, true);
    if (logo.id && logo.width > 0 && logo.height > 0) {
        float max_w = 422.0f;
        float max_h = 65.0f;
        float aspect = static_cast<float>(logo.width) / static_cast<float>(logo.height);
        float draw_w = max_h * aspect;
        float draw_h = max_h;
        if (draw_w > max_w) {
            draw_w = max_w;
            draw_h = max_w / aspect;
        }
        renderer_.draw_texture(logo.id, 960.0f - draw_w * 0.5f, 775.0f - draw_h * 0.5f + slide_y,
                               draw_w, draw_h, logo_col);
    } else {
        fonts_.draw_text(renderer_, FontWeight::Bold, 44.0f, cur.def.name,
                         960.0f, 775.0f + slide_y, logo_col, TextAlign::Center, 900.0f);
    }

    int count = static_cast<int>(cur.games.size());
    std::string count_str = std::to_string(count) + (count == 1 ? " game" : " games");
    fonts_.draw_text(renderer_, FontWeight::Regular, 24.0f, count_str,
                     942.0f, 845.0f + slide_y, fg_col, TextAlign::Right);
    fonts_.draw_text(renderer_, FontWeight::Regular, 24.0f, "·",
                     960.0f, 845.0f + slide_y, dot_col, TextAlign::Center);
    fonts_.draw_text(renderer_, FontWeight::Regular, 24.0f, lowercase_ascii(cur.def.id),
                     978.0f, 845.0f + slide_y, fg_col, TextAlign::Left);
}

void RomakaseUi::render_gamelist_view() {
    const Scheme& sc = scheme();
    const auto& sys = systems_[selected_sys_];
    if (filtered_games_.empty()) return;

    Color well = mix(sc.bg, Color{0, 0, 0, 1}, 0.22f);
    Color slat_border = mix(sc.bg, sc.fg, 0.34f);
    Texture scene_tex = textures_.get_async(scene_path(sys.def.scene), true, true);

    static constexpr int kSlats[] = {-3, -2, -1, 1, 2, 3};
    int n_games = static_cast<int>(filtered_games_.size());

    for (int d : kSlats) {
        float cx = slot_center_x(static_cast<float>(d));
        renderer_.draw_parallelogram_strip(
            scene_tex.id, scene_tex.width, scene_tex.height,
            cx, kBandY, kSliceW, kSliceH,
            kBandY, sys.def.strip_focus_y,
            0.32f, 1.0f, slat_border, well);

        bool show_spine = (n_games >= 7) ||
                          (n_games > 1 && std::abs(d) <= n_games / 2 &&
                           (n_games % 2 == 1 || d != -(n_games / 2)));
        if (show_spine) {
            int g_pos = wrap_index(selected_filtered_pos_ + d, n_games);
            const auto& ng = sys.games[filtered_games_[g_pos]];
            float spine_alpha = std::abs(d) == 1 ? 0.88f : (std::abs(d) == 2 ? 0.62f : 0.42f);
            float anim_shift = game_anim_ * 26.0f;
            fonts_.draw_text_rotated(
                renderer_, FontWeight::Medium, 22.0f, ng.title,
                cx + anim_shift, kBandY, kSpineAngleRad,
                sc.bright_fg.with_alpha(spine_alpha), 295.0f);
        }
    }

    const auto& g = sys.games[filtered_games_[selected_filtered_pos_]];
    Texture card_tex = scene_tex;
    float focus_x = 0.50f;
    float focus_y = 0.50f;
    if (!g.cover_path.empty()) {
        Texture cov = textures_.get_async(g.cover_path, false, false);
        if (cov.id) {
            card_tex = cov;
            focus_y = 0.35f;
        }
    }

    renderer_.draw_parallelogram(
        card_tex.id, card_tex.width, card_tex.height,
        960.0f, kBandY, kCardW, kCardH,
        focus_x, focus_y,
        1.0f, 1.0f, 1.0f,
        3.0f, sc.accent, well);

    float slide_y = (1.0f - meta_alpha_) * 8.0f;
    Color bright_col = sc.bright_fg.with_alpha(meta_alpha_);
    Color fg_col = sc.fg.with_alpha(meta_alpha_);
    Color dot_col = sc.dark_fg.with_alpha(meta_alpha_);

    std::string display_title = g.favorite ? ("★ " + g.title) : g.title;
    fonts_.draw_text(renderer_, FontWeight::Bold, 48.0f, display_title,
                     960.0f, 775.0f + slide_y, bright_col, TextAlign::Center, 1340.0f);

    std::int64_t now_epoch = static_cast<std::int64_t>(std::time(nullptr));
    std::string rel = format_relative_time(g.last_played, now_epoch);

    fonts_.draw_text(renderer_, FontWeight::Regular, 24.0f, lowercase_ascii(sys.def.name),
                     942.0f, 845.0f + slide_y, fg_col, TextAlign::Right, 650.0f);
    fonts_.draw_text(renderer_, FontWeight::Regular, 24.0f, "·",
                     960.0f, 845.0f + slide_y, dot_col, TextAlign::Center);
    fonts_.draw_text(renderer_, FontWeight::Regular, 24.0f, rel,
                     978.0f, 845.0f + slide_y, fg_col, TextAlign::Left, 650.0f);
}

void RomakaseUi::render_wifi_page(float panel_x, float panel_w) {
    const Scheme& sc = scheme();
    fonts_.draw_text(renderer_, FontWeight::Bold, 26.0f, "WI-FI",
                     panel_x + 36.0f, 44.0f, sc.bright_fg, TextAlign::Left);
    renderer_.draw_rect(panel_x + 2.0f, 82.0f, panel_w - 2.0f, 1.0f, sc.muted);

    std::lock_guard<std::mutex> lock(async_mutex_);
    if (!async_status_.empty()) {
        fonts_.draw_text(renderer_, FontWeight::Medium, 20.0f, async_status_,
                         panel_x + 36.0f, 130.0f, sc.accent, TextAlign::Left);
    }

    if (wifi_nets_.empty() && async_status_.empty()) {
        fonts_.draw_text(renderer_, FontWeight::Regular, 20.0f, "no wi-fi networks found (press X to scan)",
                         panel_x + 36.0f, 130.0f, sc.dark_fg, TextAlign::Left);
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
        if (focused) {
            renderer_.draw_rect(panel_x + 2.0f, row_y, panel_w - 2.0f, row_h, sc.selection);
            renderer_.draw_rect(panel_x + 2.0f, row_y, 5.0f, row_h, sc.accent);
        }
        float cy = row_y + row_h * 0.5f;
        fonts_.draw_text(renderer_, focused ? FontWeight::Bold : FontWeight::Regular, 20.0f,
                         net.ssid, panel_x + 36.0f, cy, focused ? sc.bright_fg : sc.fg,
                         TextAlign::Left, 360.0f);

        std::string right;
        if (net.active) right = "connected  ";
        else if (net.secured) right = "lock  ";
        right += std::to_string(net.signal) + "%";
        fonts_.draw_text(renderer_, FontWeight::Medium, 18.0f, right,
                         panel_x + panel_w - 36.0f, cy, net.active ? sc.accent : sc.dark_fg,
                         TextAlign::Right);
        row_y += row_h;
    }
}

void RomakaseUi::render_bt_page(float panel_x, float panel_w) {
    const Scheme& sc = scheme();
    fonts_.draw_text(renderer_, FontWeight::Bold, 26.0f, "BLUETOOTH",
                     panel_x + 36.0f, 44.0f, sc.bright_fg, TextAlign::Left);
    renderer_.draw_rect(panel_x + 2.0f, 82.0f, panel_w - 2.0f, 1.0f, sc.muted);

    std::lock_guard<std::mutex> lock(async_mutex_);
    if (!async_status_.empty()) {
        fonts_.draw_text(renderer_, FontWeight::Medium, 20.0f, async_status_,
                         panel_x + 36.0f, 130.0f, sc.accent, TextAlign::Left);
    }

    if (bt_devs_.empty() && async_status_.empty()) {
        fonts_.draw_text(renderer_, FontWeight::Regular, 20.0f, "no devices yet (press X to scan)",
                         panel_x + 36.0f, 130.0f, sc.dark_fg, TextAlign::Left);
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
        if (focused) {
            renderer_.draw_rect(panel_x + 2.0f, row_y, panel_w - 2.0f, row_h, sc.selection);
            renderer_.draw_rect(panel_x + 2.0f, row_y, 5.0f, row_h, sc.accent);
        }
        float cy = row_y + row_h * 0.5f;
        fonts_.draw_text(renderer_, focused ? FontWeight::Bold : FontWeight::Regular, 20.0f,
                         d.name, panel_x + 36.0f, cy, focused ? sc.bright_fg : sc.fg,
                         TextAlign::Left, 360.0f);

        std::string st = d.connected ? "connected" : (d.paired ? "paired" : "pair");
        fonts_.draw_text(renderer_, FontWeight::Medium, 18.0f, st,
                         panel_x + panel_w - 36.0f, cy, d.connected ? sc.accent : sc.dark_fg,
                         TextAlign::Right);
        row_y += row_h;
    }
}

void RomakaseUi::render_osk_overlay() {
    const Scheme& sc = scheme();
    float box_w = 1020.0f;
    float box_h = 460.0f;
    float bx = (GlRenderer::VW - box_w) * 0.5f;
    float by = (GlRenderer::VH - box_h) * 0.5f - 20.0f;

    renderer_.draw_rect(bx, by, box_w, box_h, sc.bg);
    renderer_.draw_rect_outline(bx, by, box_w, box_h, 2.0f, sc.accent);

    fonts_.draw_text(renderer_, FontWeight::Bold, 22.0f, "PASSWORD FOR " + osk_ssid_,
                     bx + 28.0f, by + 34.0f, sc.bright_fg, TextAlign::Left, box_w - 56.0f);

    // Input field
    Color well = mix(sc.bg, Color{0, 0, 0, 1}, 0.25f);
    renderer_.draw_rect(bx + 28.0f, by + 62.0f, box_w - 56.0f, 52.0f, well);
    renderer_.draw_rect_outline(bx + 28.0f, by + 62.0f, box_w - 56.0f, 52.0f, 1.0f, sc.muted);
    std::string shown = osk_text_ + "_";
    fonts_.draw_text(renderer_, FontWeight::Medium, 24.0f, shown,
                     bx + 44.0f, by + 88.0f, sc.bright_fg, TextAlign::Left, box_w - 88.0f);

    // 4x12 key grid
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
            std::string ch(1, row_str[c]);
            fonts_.draw_text(renderer_, FontWeight::Bold, 22.0f, ch,
                             kx + key_w * 0.5f, ky + key_h * 0.5f,
                             foc ? sc.bg : sc.bright_fg, TextAlign::Center);
        }
    }

    // Bottom action row (5 wide keys)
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
    float t = menu_anim_;

    renderer_.draw_rect(0.0f, 0.0f, GlRenderer::VW, 988.0f,
                        sc.bg.with_alpha(0.72f * t));

    float panel_w = 640.0f;
    float panel_x = GlRenderer::VW - panel_w * t;
    renderer_.draw_rect(panel_x, 0.0f, panel_w, GlRenderer::VH, sc.bg);
    renderer_.draw_rect(panel_x, 0.0f, 2.0f, GlRenderer::VH, sc.accent);

    if (menu_page_ == MenuPage::Wifi || menu_page_ == MenuPage::WifiOsk) {
        render_wifi_page(panel_x, panel_w);
    } else if (menu_page_ == MenuPage::Bluetooth) {
        render_bt_page(panel_x, panel_w);
    } else {
        fonts_.draw_text(renderer_, FontWeight::Bold, 26.0f, "SETTINGS",
                         panel_x + 36.0f, 44.0f, sc.bright_fg, TextAlign::Left);
        renderer_.draw_rect(panel_x + 2.0f, 82.0f, panel_w - 2.0f, 1.0f, sc.muted);

        float row_y = 96.0f;
        float row_h = 48.0f;

        for (int i = 0; i < static_cast<int>(menu_rows_.size()); ++i) {
            MenuRowKind kind = menu_rows_[static_cast<size_t>(i)];
            bool focused = (i == menu_cursor_);

            if (kind == MenuRowKind::Volume ||
                (kind == MenuRowKind::Wifi && i > 0 && menu_rows_[static_cast<size_t>(i - 1)] != MenuRowKind::Volume)) {
                renderer_.draw_rect(panel_x + 32.0f, row_y + 4.0f, panel_w - 64.0f, 1.0f, sc.muted);
                row_y += 12.0f;
            }

            if (focused) {
                renderer_.draw_rect(panel_x + 2.0f, row_y, panel_w - 2.0f, row_h, sc.selection);
                renderer_.draw_rect(panel_x + 2.0f, row_y, 5.0f, row_h, sc.accent);
            }

            float cy = row_y + row_h * 0.5f;
            Color lbl_col = focused ? sc.bright_fg : sc.fg;
            Color val_col = focused ? sc.accent : sc.dark_fg;

            fonts_.draw_text(renderer_, focused ? FontWeight::Bold : FontWeight::Regular, 20.0f,
                             menu_row_label(kind), panel_x + 36.0f, cy, lbl_col, TextAlign::Left);

            std::string val = menu_row_value(kind);
            if (!val.empty()) {
                bool cyclable = (kind != MenuRowKind::Wifi && kind != MenuRowKind::Bluetooth &&
                                 kind != MenuRowKind::Rescan && kind != MenuRowKind::Reboot &&
                                 kind != MenuRowKind::Poweroff && kind != MenuRowKind::Quit);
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
                fonts_.draw_text(renderer_, FontWeight::Medium, 19.0f, shown,
                                 right_x, cy, val_col, TextAlign::Right, 280.0f);
            }

            row_y += row_h;
        }
    }

    renderer_.draw_rect(panel_x + 2.0f, 988.0f, panel_w - 2.0f, 1.0f, sc.muted);
    std::string footer = lan_ip_.empty()
        ? "web drop: http://romakase"
        : ("web drop: http://" + lan_ip_);
    fonts_.draw_text(renderer_, FontWeight::Regular, 18.0f, footer,
                     panel_x + 36.0f, 1031.0f, sc.dark_fg, TextAlign::Left);
}

void RomakaseUi::render_toast(double now_sec) {
    if (toast_text_.empty() || now_sec >= toast_until_) return;
    const Scheme& sc = scheme();
    float alpha = static_cast<float>(std::min(1.0, (toast_until_ - now_sec) * 2.5));
    float tw = fonts_.measure_width(FontWeight::Medium, 20.0f, toast_text_);
    float box_w = tw + 44.0f;
    float box_h = 44.0f;
    float bx = 960.0f - box_w * 0.5f;
    float by = 86.0f;

    renderer_.draw_rect(bx, by, box_w, box_h, sc.selection.with_alpha(0.95f * alpha));
    renderer_.draw_rect_outline(bx, by, box_w, box_h, 2.0f, sc.accent.with_alpha(alpha));
    fonts_.draw_text(renderer_, FontWeight::Medium, 20.0f, toast_text_,
                     960.0f, by + box_h * 0.5f, sc.bright_fg.with_alpha(alpha), TextAlign::Center);
}

} // namespace rk
