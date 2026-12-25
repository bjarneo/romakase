#include "ui.hpp"
#include "launcher.hpp"
#include "webdrop_auth.hpp"

#include <algorithm>
#include <cctype>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <ctime>
#include <filesystem>
#include <fstream>
#include <string_view>
#include <utility>

namespace fs = std::filesystem;

namespace rk {

namespace {

constexpr float kBandY = 470.0f;
constexpr float kTitleY = 866.0f;
constexpr float kStatusY = 84.0f;
constexpr float kHintY = 1012.0f;
constexpr float kLoadingArtH = 700.0f; // the picture on the loading screen

// Overlays
constexpr float kHeaderH = 88.0f;
constexpr float kFooterY = 980.0f;
constexpr double kScreensaverSeconds = 600.0;
constexpr int kGamePage = 7;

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
constexpr const char* kOskActionLabels[5] = {"SHIFT", "SPACE", "DEL", nullptr, "CANCEL"};
constexpr size_t kOskMaxText = 63;
constexpr size_t kMaxProfileName = 12;
constexpr size_t kMinPassword = 8; // romakase-access has the same limits

constexpr size_t kPinDigits = 4;
constexpr const char* kPinKeys[4][3] = {{"1", "2", "3"}, {"4", "5", "6"}, {"7", "8", "9"}, {"DEL", "0", "OK"}};
constexpr int kPinTries = 5;
constexpr double kPinBlockSeconds = 30.0;

// The choices for the play time of a day in kids mode. 0 is no limit.
constexpr int kKidsMinutes[] = {0, 15, 30, 45, 60, 90, 120, 180};
constexpr int kMoreMinutes = 30;

constexpr int kWelcomeSteps = 4;

constexpr int kSearchKeyRows = 5;
constexpr size_t kSearchMaxText = 32;
constexpr const char* kSearchKeys[4] = {
    "1234567890",
    "qwertyuiop",
    "asdfghjkl-",
    "zxcvbnm.'!",
};
constexpr const char* kSearchActionLabels[4] = {"SPACE", "DEL", "CLEAR", "RESULTS"};

float screen_margin(float vw) { return vw < kWideMin ? 54.0f : 64.0f; }

struct PickerGeom {
    float cx;
    float card_w;
    float card_h;
    float slice_w = 250.0f;
    float slice_h;
    float gap = 26.0f;
    int side_slots; // slices per side until the band runs off the screen
};

PickerGeom compute_picker_geom(float vw) {
    PickerGeom g;
    const bool wide = vw >= kWideMin;
    g.cx = vw * 0.5f;
    g.card_w = std::min(1000.0f, vw * 0.634f);
    g.card_h = wide ? 600.0f : 576.0f;
    g.slice_h = wide ? 520.0f : 488.0f;
    const float side = g.cx + GlRenderer::SLOPE * g.slice_h * 0.5f - g.card_w * 0.5f - g.gap;
    g.side_slots = std::max(1, static_cast<int>(std::ceil(side / (g.slice_w + g.gap))));
    return g;
}

struct GamesGeom {
    float panel_w;      // solid list panel, before the dither edge
    float edge_right;   // right end of the dither edge of the panel
    float column_right; // right end of the text in the panel
    float cell = 8.0f;  // dither cell
    float shot_x;       // the capture starts under the dither edge
    float shot_h;
    float box_bottom;
    float header_y;
    float list_top;
    float list_bottom;
};

GamesGeom compute_games_geom(float vw) {
    GamesGeom g;
    const bool wide = vw >= kWideMin;
    // Very wide screens give the list more room and keep the capture near 16:9.
    g.shot_x = wide ? std::max(560.0f, vw - 1400.0f) : vw * 0.36f;
    g.panel_w = g.shot_x + 40.0f;
    g.edge_right = g.panel_w + GlRenderer::kDitherCols * g.cell;
    g.column_right = g.panel_w - (wide ? 30.0f : 12.0f);
    g.shot_h = wide ? std::min(771.0f, (vw - g.shot_x) * 0.567f) : (vw - g.shot_x) * 0.58f;
    g.box_bottom = wide ? GlRenderer::VH : kHintY - 60.0f;
    g.header_y = kStatusY;
    g.list_top = 128.0f;
    g.list_bottom = wide ? 960.0f : g.box_bottom - 12.0f;
    return g;
}

// The middle of the visible capture, where tall box art stands.
float list_box_x(const GamesGeom& g, float vw) {
    return (g.edge_right + vw) * 0.5f;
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

bool is_on(const std::string& value) {
    return value == "1" || value == "true" || value == "yes" || value == "on";
}

// The date in the time zone of the device, as 2026-12-24.
std::string local_day() {
    const std::time_t now = std::time(nullptr);
    std::tm tm{};
    localtime_r(&now, &tm);
    char text[16]{};
    std::strftime(text, sizeof(text), "%Y-%m-%d", &tm);
    return text;
}

std::string count_minutes(int minutes) {
    return std::to_string(minutes) + (minutes == 1 ? " minute" : " minutes");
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
constexpr const char* kArrow[] = {
    "##......", "####....", "######..", "########", "########", "######..", "####....", "##......"
};
constexpr const char* kArrowLeft[] = {
    "......##", "....####", "..######", "########", "########", "..######", "....####", "......##"
};
constexpr const char* kCheck[] = {
    ".........##", "........###", ".......###.", "##....###..", "###..###...", ".######....", "..####.....", "...##......"
};
constexpr const char* kDown[] = {
    "...###...", "...###...", "...###...", "#########", ".#######.", "..#####..", "...###...", "....#...."
};
constexpr const char* kStar[] = {
    "....#....", "...###...", "#########", ".#######.", "..#####..", "..#####..", ".###.###.", ".#.....#."
};

// Fill a rectangle with an image and crop what does not fit.
void draw_cover(GlRenderer& renderer, const Texture& tex, float x, float y, float w, float h,
                float focus_y, Color tint) {
    if (!tex.id || tex.width <= 0 || tex.height <= 0) return;
    const float box = w / h;
    const float image = static_cast<float>(tex.width) / static_cast<float>(tex.height);
    const float u = std::min(1.0f, box / image);
    const float v = std::min(1.0f, image / box);
    const float u0 = (1.0f - u) * 0.5f;
    const float v0 = std::clamp(focus_y - v * 0.5f, 0.0f, 1.0f - v);
    renderer.draw_texture(tex.id, x, y, w, h, tint, u0, v0, u0 + u, v0 + v);
}

// The accent outline of the focused card, with a gap in the ground color.
void draw_card_ring(GlRenderer& renderer, float cx, float cy, float w, float h, float strength,
                    const Scheme& sc) {
    if (strength <= 0.01f) return;
    const float outer = 28.0f * strength, gap = 16.0f * strength;
    renderer.draw_parallelogram(0, 0, 0, cx, cy, w + outer, h + outer, 0, 0, 1, 1, 1, 0, sc.accent, sc.accent);
    renderer.draw_parallelogram(0, 0, 0, cx, cy, w + gap, h + gap, 0, 0, 1, 1, 1, 0, sc.bg, sc.bg);
}

} // namespace

RomakaseUi::RomakaseUi(Paths paths, GlRenderer& renderer, FontManager& fonts,
                       TextureCache& textures, AudioPlayer& audio)
    : paths_(std::move(paths)), renderer_(renderer), fonts_(fonts),
      textures_(textures), audio_(audio) {}

RomakaseUi::~RomakaseUi() = default;

// A profile without own colours uses the ones of the first profile.
std::string RomakaseUi::saved_scheme() const {
    const std::string own = profile_setting("ui", "scheme");
    return own.empty() ? conf_.get("ui", "", "scheme") : own;
}

const Scheme& RomakaseUi::scheme() const {
    // The community page shows itself in the colours that the player looks at.
    if (const auto* look = selected_community_look(); look && look->kind == CommunityLook::Kind::Scheme) return look->scheme;
    return all_schemes()[static_cast<size_t>(scheme_idx_)];
}

std::string RomakaseUi::scene_path(const std::string& scene_name) const {
    return (fs::path(paths_.scenes_dir) / (scene_name + ".webp")).string();
}

std::string RomakaseUi::webdrop_url() const {
    return lan_ip_.empty() ? ("http://" + mdns_host_) : ("http://" + lan_ip_);
}

void RomakaseUi::refresh_qr() {
    mdns_host_ = get_mdns_host();
    // The page logs in with the code after the #. A browser does not send that part.
    if (webdrop_code_.empty()) webdrop_qr_ = {};
    else encode_qr_code(webdrop_url() + "/#" + webdrop_code_, webdrop_qr_);
    if (pad_code_.empty()) pad_qr_ = {};
    else encode_qr_code(webdrop_url() + "/pad#" + pad_code_, pad_qr_);
}

void RomakaseUi::refresh_access() {
    std::error_code ec;
    has_password_ = fs::exists(paths_.password_flag, ec);
    webdrop_code_.clear();
    if (std::ifstream in(paths_.webdrop_code_path); in) in >> webdrop_code_;
    pad_code_.clear();
    if (std::ifstream in(paths_.pad_code_path); in) in >> pad_code_;
    lan_ip_ = get_lan_ip();
    refresh_qr();
}

// The same rules as in romakase-system-setup.
bool RomakaseUi::system_enabled(const char* key) const {
    std::string value = conf_.get("system", "", key);
    if (value.empty() && std::string_view(key) == "webdrop.enabled") value = conf_.get("system", "", "samba.enabled");
    return value.empty() || is_on(value);
}

bool RomakaseUi::no_sleep() const {
    return is_on(conf_.get("system", "", "nosleep"));
}

// The game menu and Web Drop write the same file, so an old copy here would delete their changes.
bool RomakaseUi::save_setting(const std::string& scope, const std::string& game, const std::string& key,
                              const std::string& value) {
    conf_.load(paths_.conf_path);
    if (value.empty()) conf_.remove(scope, game, key);
    else conf_.set(scope, game, key, value);
    return save_conf();
}

bool RomakaseUi::save_conf() {
    if (conf_.save(paths_.conf_path)) return true;
    std::lock_guard<std::mutex> lock(async_mutex_);
    pending_toast_ = "Could not save romakase.conf";
    return false;
}

void RomakaseUi::load_settings(const std::string& initial_scheme_override) {
    conf_.load(paths_.conf_path);
    load_user_schemes(paths_.schemes_dir);
    profiles_ = load_profiles(conf_);
    profile_ = active_profile(conf_);

    std::string scheme_id = initial_scheme_override;
    if (scheme_id.empty()) scheme_id = saved_scheme();
    scheme_idx_ = find_scheme_index(scheme_id);

    std::string music_val = lowercase_ascii(conf_.get("ui", "", "music"));
    music_enabled_ = !(music_val == "0" || music_val == "false" || music_val == "no" || music_val == "off");
    kids_mode_ = is_on(profile_setting("kids", "enabled"));
    kids_minutes_ = std::clamp(std::atoi(profile_setting("kids", "minutes").c_str()), 0, 24 * 60);

    // On a handheld the launcher starts before romakase-system-setup sets the time zone of the
    // system. The games inherit this variable.
    const std::string zone = "/usr/share/zoneinfo/" + conf_.get("system", "", "timezone");
    std::error_code ec;
    if (fs::is_regular_file(zone, ec)) {
        setenv("TZ", (":" + zone).c_str(), 1);
        tzset();
    }
}

// Reads the history of the profile and the games, and selects the system of the last time.
void RomakaseUi::load_state() {
    state_.gamelist_history = profile_ == kMainProfile;
    state_.load(state_path());
    systems_.clear();
    rescan_library();
    if (!state_.last_system.empty()) {
        for (int i = 0; i < static_cast<int>(systems_.size()); ++i) {
            if (systems_[i].def.id == state_.last_system) {
                selected_sys_ = i;
                break;
            }
        }
    }
    rebuild_game_filter();
}

void RomakaseUi::init_library(ViewMode initial_view) {
    refresh_access();
    battery_pct_ = read_battery_percent(battery_charging_);
    load_state();
    watcher_.reset(paths_.roms_dir);

    if (initial_view == ViewMode::Gamelist && !systems_.empty()) {
        view_ = ViewMode::Gamelist;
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

    systems_ = scan_library(paths_, state_, kids_mode_);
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

void RomakaseUi::launch_game(int sys_idx, int game_idx, LaunchRequest& out) {
    auto& sys = systems_[static_cast<size_t>(sys_idx)];
    const auto& g = sys.games[static_cast<size_t>(game_idx)];
    selected_sys_ = sys_idx;
    sys.selected_game = game_idx;
    view_ = ViewMode::Gamelist;
    favorites_only_ = false;
    rebuild_game_filter();
    out.system_id = g.system_id.empty() ? sys.def.id : g.system_id;
    out.rom_path = g.path;
    out.rom_filename = g.filename;
    out.from_search = true;
    audio_.play_sfx(SfxKind::Accept);
}

void RomakaseUi::open_menu() {
    menu_open_ = true;
    menu_page_ = MenuPage::Main;
    confirm_armed_ = false;
    conf_.load(paths_.conf_path);
    volume_pct_ = read_volume_percent();
    refresh_access();
    load_update_state();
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
    if (!kids_library_.empty()) close_kids_games();
    kids_setup_ = false;
    pin_.clear();
    menu_open_ = false;
    menu_page_ = MenuPage::Main;
    confirm_armed_ = false;
    audio_.play_sfx(SfxKind::Back);
}

void RomakaseUi::build_menu_rows() {
    menu_rows_.clear();
    menu_rows_.push_back(MenuRowKind::Scheme);
    menu_rows_.push_back(MenuRowKind::Music);
    if (kids_mode_) {
        // The other rows change games, networks or the system. They come back after the PIN.
        if (volume_pct_ >= 0) menu_rows_.push_back(MenuRowKind::Volume);
        menu_rows_.insert(menu_rows_.end(), {MenuRowKind::PadQr, MenuRowKind::Profiles, MenuRowKind::Kids, MenuRowKind::Reboot, MenuRowKind::Poweroff});
        return;
    }
    // The list of recent games has no system of its own. The scope then follows the selected game.
    if (!systems_.empty() && (systems_[selected_sys_].def.id != "recent" || menu_scope_ != MenuScope::Global ||
                              (view_ == ViewMode::Gamelist && !filtered_games_.empty()))) {
        menu_rows_.push_back(MenuRowKind::Scope);
    }
    // A .love game draws its own picture and saves its own progress, so only the frame rate applies to it.
    if (!scope_has_love_games()) {
        menu_rows_.push_back(MenuRowKind::Shader);
        menu_rows_.push_back(MenuRowKind::Scaling);
        menu_rows_.push_back(MenuRowKind::Aspect);
        // Run-ahead needs a software core. The N64 core draws with the GPU.
        if (current_scope_name() != "n64") menu_rows_.push_back(MenuRowKind::Runahead);
        menu_rows_.push_back(MenuRowKind::Rewind);
        menu_rows_.push_back(MenuRowKind::Autosave);
    }
    menu_rows_.push_back(MenuRowKind::ShowFps);
    if (volume_pct_ >= 0) menu_rows_.push_back(MenuRowKind::Volume);
    menu_rows_.push_back(MenuRowKind::Wifi);
    menu_rows_.push_back(MenuRowKind::Bluetooth);
    menu_rows_.push_back(MenuRowKind::Community);
    menu_rows_.push_back(MenuRowKind::WebDropQr);
    menu_rows_.push_back(MenuRowKind::PadQr);
    menu_rows_.push_back(MenuRowKind::Access);
    menu_rows_.push_back(MenuRowKind::Profiles);
    menu_rows_.push_back(MenuRowKind::Kids);
    menu_rows_.push_back(MenuRowKind::Update);
    menu_rows_.push_back(MenuRowKind::Developer);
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

bool RomakaseUi::scope_has_love_games() const {
    const std::string scope = current_scope_name();
    for (const auto& def : all_systems()) {
        if (def.id == scope) return def.default_core == "love";
    }
    return false;
}

// The value that applies while the scope of the menu has no value of its own.
std::string RomakaseUi::inherited_setting(const std::string& key) const {
    std::string value;
    if (menu_scope_ == MenuScope::Game) value = conf_.get(current_scope_name(), "", key);
    if (value.empty() && menu_scope_ != MenuScope::Global) value = conf_.get("global", "", key);
    return value;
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
        save_profile_setting("ui", "scheme", scheme().id);
        return;
    }
    if (kind == MenuRowKind::Music) {
        music_enabled_ = !music_enabled_;
        audio_.set_enabled(music_enabled_);
        save_setting("ui", "", "music", music_enabled_ ? "on" : "off");
        return;
    }
    if (kind == MenuRowKind::Scope) {
        bool has_game = (view_ == ViewMode::Gamelist && !systems_.empty() && !filtered_games_.empty());
        int count = has_game ? 3 : 2;
        int cur = static_cast<int>(menu_scope_);
        menu_scope_ = static_cast<MenuScope>(wrap_index(cur + dir, count));
        build_menu_rows();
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
        case MenuRowKind::Shader:
            key = "shader";
            opts = {"", "crt", "lcd", "sharp"};
            for (auto& id : user_shaders(paths_.shaders_dir)) opts.push_back(std::move(id));
            break;
        case MenuRowKind::Scaling:  key = "scaling";  opts = {"", "integer", "fit", "stretch"}; break;
        case MenuRowKind::Aspect:   key = "aspect";   opts = {"", "core", "4:3", "16:9", "8:7", "square", "full"}; break;
        case MenuRowKind::Runahead: key = "runahead"; opts = {"", "0", "1", "2", "3", "4"}; break;
        case MenuRowKind::Rewind:   key = "rewind";   opts = {"", "false", "true"}; break;
        case MenuRowKind::Autosave: key = "autosave"; opts = {"", "true", "false"}; break;
        case MenuRowKind::ShowFps:  key = "show_fps"; opts = {"", "false", "true"}; break;
        default: return;
    }

    std::string next = cycle_list(opts, conf_.get(scope, game, key), dir);
    save_setting(scope, game, key, next);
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
        case MenuRowKind::Community: return "Community";
        case MenuRowKind::WebDropQr: return "Upload games";
        case MenuRowKind::PadQr:     return "Phone gamepad";
        case MenuRowKind::Access:    return "Remote access";
        case MenuRowKind::Profiles:  return "Profile";
        case MenuRowKind::Kids:      return "Kids mode";
        case MenuRowKind::Update:    return "System update";
        case MenuRowKind::Developer: return "Developer mode";
        case MenuRowKind::Rescan:    return "Rescan games";
        case MenuRowKind::Reboot:    return "Restart";
        case MenuRowKind::Poweroff:  return "Power off";
        case MenuRowKind::Quit:      return "Quit launcher";
    }
    return {};
}

std::string RomakaseUi::menu_row_value(MenuRowKind kind) const {
    std::string scope = current_scope_name();
    std::string game = current_scope_game();

    auto on_off = [](const std::string& v) -> std::string {
        if (v == "true") return "on";
        if (v == "false") return "off";
        return v;
    };
    auto setting = [&](const char* key) -> std::string {
        const std::string own = conf_.get(scope, game, key);
        if (!own.empty()) return on_off(own);
        const std::string inherited = inherited_setting(key);
        return inherited.empty() ? "default" : "default (" + on_off(inherited) + ")";
    };

    switch (kind) {
        case MenuRowKind::Scheme:    return scheme().label;
        case MenuRowKind::Music:     return music_enabled_ ? "on" : "off";
        case MenuRowKind::Scope:
            if (menu_scope_ == MenuScope::Global) return "All systems";
            if (menu_scope_ == MenuScope::System) return "System: " + scope;
            return "This game";
        case MenuRowKind::Shader:    return setting("shader");
        case MenuRowKind::Scaling:   return setting("scaling");
        case MenuRowKind::Aspect:    return setting("aspect");
        case MenuRowKind::Runahead:  return setting("runahead");
        case MenuRowKind::Rewind:    return setting("rewind");
        case MenuRowKind::Autosave:  return setting("autosave");
        case MenuRowKind::ShowFps:   return setting("show_fps");
        case MenuRowKind::Volume:    return std::to_string(volume_pct_) + "%";
        case MenuRowKind::Wifi:      return "Networks >";
        case MenuRowKind::Bluetooth: return "Devices >";
        case MenuRowKind::Community: return installing_ ? "Installing >" : "Browse >";
        case MenuRowKind::WebDropQr:
        case MenuRowKind::PadQr:     return "QR code >";
        case MenuRowKind::Access:    return has_password_ ? "Password, SSH >" : "Set a password >";
        case MenuRowKind::Profiles:  return profile_name() + " >";
        case MenuRowKind::Kids:      return kids_mode_ ? "on >" : "off >";
        case MenuRowKind::Update:
            if (system_update_.state == SystemUpdate::State::Installing) return std::to_string(system_update_.percent) + "% >";
            if (system_update_.state == SystemUpdate::State::Restart) return "Restart to finish >";
            if (system_update_.state == SystemUpdate::State::Available) return "New: " + system_update_.version + " >";
            return running_version_ + " >";
        case MenuRowKind::Developer: return no_sleep() ? "No sleep >" : "off >";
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

void RomakaseUi::start_set_password(const std::string& current, const std::string& password) {
    if (async_busy_.exchange(true)) return;
    {
        std::lock_guard<std::mutex> lock(async_mutex_);
        async_status_ = "setting the password...";
    }
    device_worker_ = std::jthread([this, current, password]() {
        std::string msg = set_access_password(current, password);
        {
            std::lock_guard<std::mutex> lock(async_mutex_);
            async_status_.clear();
            pending_toast_ = std::move(msg);
        }
        async_busy_ = false;
    });
}

void RomakaseUi::start_apply_settings() {
    if (async_busy_.exchange(true)) return;
    device_worker_ = std::jthread([this]() {
        apply_system_settings();
        async_busy_ = false;
    });
}

void RomakaseUi::load_update_state() {
    running_version_ = running_version(paths_);
    previous_version_ = previous_version(paths_);
    if (update_busy_ || system_update_.state == SystemUpdate::State::Installing) return;
    SystemUpdate state = read_update_state(paths_);
    if (state.state == SystemUpdate::State::Installing || state.state == SystemUpdate::State::Restart) {
        system_update_ = std::move(state);
    } else if (system_update_.state == SystemUpdate::State::Restart) {
        system_update_ = {};
    }
}

void RomakaseUi::start_update_job(std::function<SystemUpdate(std::stop_token)> job) {
    if (update_busy_.exchange(true)) return;
    update_worker_ = std::jthread([this, job = std::move(job)](std::stop_token stop) {
        SystemUpdate result = job(stop);
        {
            std::lock_guard<std::mutex> lock(async_mutex_);
            pending_update_ = std::move(result);
        }
        update_busy_ = false;
    });
}

void RomakaseUi::start_update_check() {
    if (update_busy_) return;
    system_update_ = {};
    system_update_.state = SystemUpdate::State::Checking;
    start_update_job([paths = paths_](std::stop_token stop) { return check_system_update(paths, stop); });
}

// Follows the install. It can continue while the menu is closed or while a game runs.
void RomakaseUi::poll_update(double now_sec) {
    using State = SystemUpdate::State;
    {
        std::lock_guard<std::mutex> lock(async_mutex_);
        if (pending_update_) {
            system_update_ = std::move(*pending_update_);
            pending_update_.reset();
            previous_version_ = previous_version(paths_);
        }
    }
    if (update_busy_ || system_update_.state != State::Installing || now_sec - last_update_poll_ < 0.5) return;
    last_update_poll_ = now_sec;

    SystemUpdate now = read_update_state(paths_);
    if (now.state == State::Unknown) {
        now.state = State::Failed;
        now.error = "The update stopped. Install it again to continue.";
    }
    if (now.version.empty()) now.version = system_update_.version;
    now.size = system_update_.size;
    system_update_ = std::move(now);
    if (system_update_.state == State::Installing) return;
    previous_version_ = previous_version(paths_);
    if (!menu_open_ || menu_page_ != MenuPage::Update) {
        toast_text_ = system_update_.state == State::Restart ? "The update is installed. Restart to use it."
                                                             : "The update did not finish.";
        toast_until_ = now_sec + 5.0;
    }
}

void RomakaseUi::open_osk(OskPurpose purpose) {
    osk_purpose_ = purpose;
    osk_text_.clear();
    osk_row_ = 1;
    osk_col_ = 0;
    osk_shift_ = false;
    typing_ = false;
    menu_page_ = MenuPage::Osk;
}

size_t RomakaseUi::osk_limit() const {
    return osk_purpose_ == OskPurpose::ProfileName ? kMaxProfileName : kOskMaxText;
}

void RomakaseUi::close_osk() {
    menu_page_ = osk_purpose_ == OskPurpose::Wifi          ? MenuPage::Wifi
               : osk_purpose_ == OskPurpose::ProfileName ? MenuPage::Profiles
                                                         : MenuPage::Access;
    osk_text_.clear();
    current_password_.clear();
}

void RomakaseUi::submit_osk(double now_sec) {
    if (osk_purpose_ == OskPurpose::NewPassword && osk_text_.size() < kMinPassword) {
        toast_text_ = "Use " + std::to_string(kMinPassword) + " characters or more.";
        toast_until_ = now_sec + 2.5;
        audio_.play_sfx(SfxKind::Back);
        return;
    }
    audio_.play_sfx(SfxKind::Accept);
    if (osk_purpose_ == OskPurpose::ProfileName) {
        const std::string name = osk_text_;
        close_osk();
        save_profile_name(name, now_sec);
        return;
    }
    if (osk_purpose_ == OskPurpose::CurrentPassword) {
        current_password_ = osk_text_;
        open_osk(OskPurpose::NewPassword);
        return;
    }
    if (osk_purpose_ == OskPurpose::Wifi) start_wifi_connect(osk_ssid_, osk_text_);
    else start_set_password(current_password_, osk_text_);
    close_osk();
}

void RomakaseUi::handle_access_action(Action act) {
    constexpr int kRows = 3;
    if (act == Action::Back) { menu_page_ = MenuPage::Main; audio_.play_sfx(SfxKind::Back); return; }
    if (act == Action::Menu) { close_menu(); return; }
    if (act == Action::Up || act == Action::Down) {
        access_cursor_ = wrap_index(access_cursor_ + (act == Action::Up ? -1 : 1), kRows);
        audio_.play_sfx(SfxKind::Move);
        return;
    }
    const bool change = act == Action::Left || act == Action::Right;
    if ((act != Action::Accept && !change) || async_busy_) return;

    const auto row = static_cast<AccessRow>(access_cursor_);
    if (row == AccessRow::Password) {
        if (change) return;
        audio_.play_sfx(SfxKind::Accept);
        open_osk(has_password_ ? OskPurpose::CurrentPassword : OskPurpose::NewPassword);
        return;
    }
    const char* key = row == AccessRow::Ssh ? "ssh.enabled" : "webdrop.enabled";
    save_setting("system", "", key, system_enabled(key) ? "0" : "1");
    audio_.play_sfx(SfxKind::Move);
    start_apply_settings();
}

void RomakaseUi::handle_developer_action(Action act) {
    if (act == Action::Back) { leave_page(); return; }
    if (act == Action::Menu) { close_menu(); return; }
    if ((act != Action::Accept && act != Action::Left && act != Action::Right) || async_busy_) return;
    save_setting("system", "", "nosleep", no_sleep() ? "0" : "1");
    audio_.play_sfx(SfxKind::Move);
    start_apply_settings();
}

// Go back from a page of the menu. The introduction opens single pages, so the menu then closes.
void RomakaseUi::leave_page() {
    if (welcome_open_) {
        close_menu();
        return;
    }
    menu_page_ = MenuPage::Main;
    audio_.play_sfx(SfxKind::Back);
}

// --- Kids mode ---

void RomakaseUi::open_kids() {
    kids_cursor_ = 0;
    if (kids_mode_ && !conf_.get("kids", "", "pin").empty()) open_pin(PinPurpose::Unlock);
    else menu_page_ = MenuPage::Kids;
}

void RomakaseUi::open_kids_games() {
    menu_page_ = MenuPage::KidsGames;
    kids_library_ = scan_library(paths_, state_);
    std::erase_if(kids_library_, [](const SystemLibrary& lib) { return lib.def.id == "recent"; });
    kids_picks_.clear();
    for (int s = 0; s < static_cast<int>(kids_library_.size()); ++s) {
        kids_picks_.push_back({s, -1});
        for (int g = 0; g < static_cast<int>(kids_library_[s].games.size()); ++g) kids_picks_.push_back({s, g});
    }
    kids_pick_ = 0;
}

void RomakaseUi::close_kids_games() {
    kids_library_.clear();
    kids_picks_.clear();
    flush_state();
    rescan_library();
}

int RomakaseUi::count_kids_games() const {
    int count = 0;
    for (const auto& lib : kids_library_.empty() ? systems_ : kids_library_) {
        if (lib.def.id == "recent") continue;
        count += static_cast<int>(std::count_if(lib.games.begin(), lib.games.end(),
                                                [](const GameEntry& g) { return g.kids; }));
    }
    return count;
}

void RomakaseUi::toggle_kids_pick() {
    if (kids_picks_.empty()) return;
    const KidsPick pick = kids_picks_[static_cast<size_t>(kids_pick_)];
    auto& games = kids_library_[static_cast<size_t>(pick.sys)].games;
    const auto set = [&](GameEntry& g, bool on) {
        g.kids = on;
        const auto [it, added] = state_.games.try_emplace(UserState::game_key(g.system_id, g.filename));
        if (added) it->second.favorite = g.favorite; // state.json now replaces the favorite of gamelist.xml
        it->second.kids = on;
    };
    if (pick.game >= 0) {
        auto& g = games[static_cast<size_t>(pick.game)];
        set(g, !g.kids);
    } else {
        const bool all = std::all_of(games.begin(), games.end(), [](const GameEntry& g) { return g.kids; });
        for (auto& g : games) set(g, !all);
    }
    state_dirty_ = true;
    state_dirty_since_ = last_activity_;
}

void RomakaseUi::set_kids_mode(bool on, double now_sec) {
    save_profile_setting("kids", "enabled", on ? "1" : "0");
    kids_mode_ = on;
    close_menu();
    if (welcome_open_) close_welcome();
    view_ = ViewMode::System;
    favorites_only_ = false;
    sys_anim_ = 0.0f;
    meta_alpha_ = 0.0f;
    rescan_library();
    toast_text_ = on ? "Kids mode is on" : "Kids mode is off";
    toast_until_ = now_sec + 2.5;
}

// A device without a network can start with an old date. The day therefore changes only to a later one.
void RomakaseUi::start_kids_day() {
    const std::string today = local_day();
    if (today <= state_.kids_day) return;
    state_.kids_day = today;
    state_.kids_seconds = state_.kids_extra = 0;
}

std::optional<int> RomakaseUi::kids_seconds_left() const {
    if (!kids_mode_ || kids_minutes_ == 0) return {};
    std::int64_t left = kids_minutes_ * 60;
    if (local_day() <= state_.kids_day) left += state_.kids_extra - state_.kids_seconds;
    return left < 10 ? 0 : static_cast<int>(left); // a game needs a few seconds to open
}

void RomakaseUi::add_kids_seconds(int seconds) {
    start_kids_day();
    state_.kids_seconds += seconds;
    state_.save(state_path()); // the time also counts when the power goes off
}

bool RomakaseUi::play_time_over(double now_sec) {
    if (kids_seconds_left().value_or(1) > 0) return false;
    if (search_open_) close_search();
    if (!conf_.get("kids", "", "pin").empty()) {
        open_menu();
        open_pin(PinPurpose::MoreTime);
    }
    toast_text_ = "The play time for today is over.";
    toast_until_ = now_sec + 4.0;
    audio_.play_sfx(SfxKind::Back);
    return true;
}

void RomakaseUi::open_pin(PinPurpose purpose) {
    pin_purpose_ = purpose;
    pin_.clear();
    pin_row_ = pin_col_ = 1;
    typing_ = false;
    menu_page_ = MenuPage::Pin;
}

void RomakaseUi::type_pin(char digit, double now_sec) {
    if (pin_purpose_ != PinPurpose::Create && now_sec < pin_blocked_until_) {
        toast_text_ = "Wait " + std::to_string(static_cast<int>(std::ceil(pin_blocked_until_ - now_sec))) + " seconds.";
        toast_until_ = now_sec + 2.0;
        audio_.play_sfx(SfxKind::Back);
        return;
    }
    if (pin_.size() >= kPinDigits) return;
    pin_.push_back(digit);
    audio_.play_sfx(SfxKind::Move);
    if (pin_.size() < kPinDigits) return;
    if (pin_purpose_ != PinPurpose::Create) {
        submit_pin(now_sec);
        return;
    }
    // The player reads the new PIN again, then presses OK.
    pin_row_ = 3;
    pin_col_ = 2;
}

void RomakaseUi::submit_pin(double now_sec) {
    if (pin_.size() < kPinDigits) return;
    const std::string pin = std::exchange(pin_, {});
    if (pin_purpose_ == PinPurpose::Create) {
        save_setting("kids", "", "pin", make_password_key(pin));
        audio_.play_sfx(SfxKind::Accept);
        if (kids_setup_) {
            set_kids_mode(true, now_sec);
            return;
        }
        menu_page_ = MenuPage::Kids;
        toast_text_ = "The PIN is set.";
        toast_until_ = now_sec + 2.0;
        return;
    }
    if (check_password_key(conf_.get("kids", "", "pin"), pin)) {
        pin_misses_ = 0;
        audio_.play_sfx(SfxKind::Accept);
        if (pin_purpose_ == PinPurpose::Unlock || pin_purpose_ == PinPurpose::Profiles) {
            menu_page_ = pin_purpose_ == PinPurpose::Unlock ? MenuPage::Kids : MenuPage::Profiles;
            return;
        }
        start_kids_day();
        state_.kids_extra += kMoreMinutes * 60;
        state_.save(state_path());
        close_menu();
        toast_text_ = count_minutes(kMoreMinutes) + " more";
        toast_until_ = now_sec + 2.5;
        return;
    }
    if (++pin_misses_ >= kPinTries) {
        pin_misses_ = 0;
        pin_blocked_until_ = now_sec + kPinBlockSeconds;
    }
    toast_text_ = "Wrong PIN.";
    toast_until_ = now_sec + 2.0;
    audio_.play_sfx(SfxKind::Back);
}

void RomakaseUi::handle_kids_action(Action act, double now_sec) {
    constexpr int kRows = 4;
    if (act == Action::Back) { leave_page(); return; }
    if (act == Action::Menu) { close_menu(); return; }
    if (act == Action::Up || act == Action::Down) {
        kids_cursor_ = wrap_index(kids_cursor_ + (act == Action::Up ? -1 : 1), kRows);
        audio_.play_sfx(SfxKind::Move);
        return;
    }
    const auto row = static_cast<KidsRow>(kids_cursor_);
    if (row == KidsRow::Time && (act == Action::Left || act == Action::Right || act == Action::Accept)) {
        constexpr int kChoices = static_cast<int>(std::size(kKidsMinutes));
        const int at = static_cast<int>(std::lower_bound(kKidsMinutes, kKidsMinutes + kChoices, kids_minutes_) - kKidsMinutes);
        kids_minutes_ = kKidsMinutes[wrap_index(at + (act == Action::Left ? -1 : 1), kChoices)];
        save_profile_setting("kids", "minutes", std::to_string(kids_minutes_));
        audio_.play_sfx(SfxKind::Move);
        return;
    }
    const bool change = row == KidsRow::Mode && (act == Action::Left || act == Action::Right);
    if (act != Action::Accept && !change) return;

    audio_.play_sfx(SfxKind::Accept);
    if (row == KidsRow::Pin) {
        open_pin(PinPurpose::Create);
    } else if (row == KidsRow::Games) {
        open_kids_games();
    } else if (kids_mode_) {
        set_kids_mode(false, now_sec);
    } else if (conf_.get("kids", "", "pin").empty() || count_kids_games() == 0) {
        kids_setup_ = true;
        open_kids_games();
    } else {
        set_kids_mode(true, now_sec);
    }
}

void RomakaseUi::handle_kids_games_action(Action act, double now_sec) {
    if (act == Action::Menu && kids_setup_) {
        if (count_kids_games() == 0) {
            toast_text_ = "Pick 1 game or more.";
            toast_until_ = now_sec + 2.0;
            audio_.play_sfx(SfxKind::Back);
            return;
        }
        close_kids_games();
        audio_.play_sfx(SfxKind::Accept);
        open_pin(PinPurpose::Create);
        return;
    }
    if (act == Action::Back || act == Action::Menu) {
        if (act == Action::Menu || welcome_open_) {
            close_menu();
            return;
        }
        kids_setup_ = false;
        close_kids_games();
        menu_page_ = MenuPage::Kids;
        audio_.play_sfx(SfxKind::Back);
        return;
    }

    const int n = static_cast<int>(kids_picks_.size());
    if (n == 0) return;
    int next = kids_pick_;
    switch (act) {
        case Action::Up:    next = wrap_index(kids_pick_ - 1, n); break;
        case Action::Down:  next = wrap_index(kids_pick_ + 1, n); break;
        case Action::Left:  next = std::max(kids_pick_ - kGamePage, 0); break;
        case Action::Right: next = std::min(kids_pick_ + kGamePage, n - 1); break;
        case Action::PagePrev:
            for (--next; next > 0 && kids_picks_[static_cast<size_t>(next)].game >= 0;) --next;
            next = std::max(next, 0);
            break;
        case Action::PageNext:
            for (++next; next < n && kids_picks_[static_cast<size_t>(next)].game >= 0;) ++next;
            if (next == n) next = kids_pick_;
            break;
        case Action::Accept:
            toggle_kids_pick();
            audio_.play_sfx(SfxKind::Favorite);
            return;
        default:
            return;
    }
    if (next == kids_pick_) return;
    kids_pick_ = next;
    audio_.play_sfx(SfxKind::Move);
}

void RomakaseUi::handle_pin_action(Action act, double now_sec) {
    switch (act) {
        case Action::Left:
        case Action::Right:
            pin_col_ = wrap_index(pin_col_ + (act == Action::Left ? -1 : 1), 3);
            audio_.play_sfx(SfxKind::Move);
            break;
        case Action::Up:
        case Action::Down:
            pin_row_ = wrap_index(pin_row_ + (act == Action::Up ? -1 : 1), 4);
            audio_.play_sfx(SfxKind::Move);
            break;
        case Action::ActionX:
            if (!pin_.empty()) pin_.pop_back();
            audio_.play_sfx(SfxKind::Back);
            break;
        case Action::Back:
        case Action::Menu:
            pin_.clear();
            if (pin_purpose_ == PinPurpose::Unlock || pin_purpose_ == PinPurpose::Profiles) {
                leave_page();
                return;
            }
            if (pin_purpose_ == PinPurpose::MoreTime) {
                close_menu();
                return;
            }
            if (kids_setup_) open_kids_games();
            else menu_page_ = MenuPage::Kids;
            audio_.play_sfx(SfxKind::Back);
            break;
        case Action::Accept:
            if (pin_row_ < 3 || pin_col_ == 1) type_pin(kPinKeys[pin_row_][pin_col_][0], now_sec);
            else if (pin_col_ == 0) handle_pin_action(Action::ActionX, now_sec);
            else submit_pin(now_sec);
            break;
        default:
            break;
    }
}

// --- Introduction ---

void RomakaseUi::open_welcome(bool only_once) {
    if (kids_mode_ || (only_once && conf_.get("ui", "", "welcome") == "done")) return;
    welcome_open_ = true;
    welcome_step_ = WelcomeStep::Buttons;
    welcome_kids_ = false;
}

void RomakaseUi::close_welcome() {
    welcome_open_ = false;
    save_setting("ui", "", "welcome", "done");
    meta_alpha_ = 0.0f;
    audio_.play_sfx(SfxKind::Accept);
}

void RomakaseUi::handle_welcome_action(Action act) {
    const auto go = [&](int delta, SfxKind sfx) {
        welcome_step_ = static_cast<WelcomeStep>(static_cast<int>(welcome_step_) + delta);
        meta_alpha_ = 0.0f;
        audio_.play_sfx(sfx);
    };
    if (act == Action::Menu) {
        close_welcome();
        return;
    }
    if (act == Action::Back) {
        if (welcome_step_ != WelcomeStep::Buttons) go(-1, SfxKind::Back);
        return;
    }
    if (welcome_step_ == WelcomeStep::Colours && (act == Action::Left || act == Action::Right)) {
        cycle_menu_value(MenuRowKind::Scheme, act == Action::Left ? -1 : 1);
        return;
    }
    if (welcome_step_ == WelcomeStep::Games && act == Action::ActionX) {
        open_menu();
        menu_page_ = MenuPage::Wifi;
        start_wifi_scan();
        return;
    }
    if (welcome_step_ == WelcomeStep::Players && (act == Action::Up || act == Action::Down)) {
        welcome_kids_ = !welcome_kids_;
        audio_.play_sfx(SfxKind::Move);
        return;
    }
    if (act != Action::Accept) return;
    if (welcome_step_ != WelcomeStep::Players) {
        go(1, SfxKind::Accept);
    } else if (welcome_kids_) {
        open_menu();
        kids_setup_ = true;
        open_kids_games();
    } else {
        close_welcome();
    }
}

void RomakaseUi::handle_update_action(Action act, bool& out_quit) {
    using State = SystemUpdate::State;
    if (act == Action::Back) {
        menu_page_ = MenuPage::Main;
        confirm_armed_ = false;
        audio_.play_sfx(SfxKind::Back);
        return;
    }
    if (act == Action::Menu) { close_menu(); return; }
    if (act == Action::Up || act == Action::Down) {
        update_cursor_ = wrap_index(update_cursor_ + (act == Action::Up ? -1 : 1), previous_version_.empty() ? 1 : 2);
        confirm_armed_ = false;
        audio_.play_sfx(SfxKind::Move);
        return;
    }
    if (act != Action::Accept || update_busy_ || system_update_.state == State::Installing) return;
    audio_.play_sfx(SfxKind::Accept);

    if (update_cursor_ == 1) {
        if (!confirm_armed_) {
            confirm_armed_ = true;
            confirm_kind_ = MenuRowKind::Update;
            return;
        }
        confirm_armed_ = false;
        update_cursor_ = 0;
        start_update_job([paths = paths_](std::stop_token) {
            SystemUpdate result;
            result.error = roll_back_system(paths);
            if (result.error.empty()) result = read_update_state(paths);
            else result.state = State::Failed;
            return result;
        });
        return;
    }

    if (system_update_.state == State::Restart) {
        run_system_power_action("reboot");
        out_quit = true;
    } else if (system_update_.state == State::Available) {
        system_update_.state = State::Installing;
        system_update_.percent = 0;
        start_update_job([update = system_update_](std::stop_token) mutable {
            update.error = start_system_update();
            if (!update.error.empty()) update.state = State::Failed;
            return update;
        });
    } else {
        start_update_check();
    }
}

void RomakaseUi::handle_osk_action(Action act, double now_sec) {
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
            close_osk();
            audio_.play_sfx(SfxKind::Back);
            break;
        case Action::Accept:
            if (osk_row_ < 4) {
                const char* row_str = osk_shift_ ? kOskUpper[osk_row_] : kOskLower[osk_row_];
                if (osk_text_.size() < osk_limit()) osk_text_.push_back(row_str[osk_col_]);
                // A name starts with 1 capital letter.
                if (osk_purpose_ == OskPurpose::ProfileName && osk_text_.size() == 1) osk_shift_ = false;
                audio_.play_sfx(SfxKind::Move);
            } else {
                if (osk_col_ == 0) { osk_shift_ = !osk_shift_; audio_.play_sfx(SfxKind::Move); }
                else if (osk_col_ == 1) { if (osk_text_.size() < osk_limit()) osk_text_.push_back(' '); audio_.play_sfx(SfxKind::Move); }
                else if (osk_col_ == 2) { if (!osk_text_.empty()) osk_text_.pop_back(); audio_.play_sfx(SfxKind::Back); }
                else if (osk_col_ == 3) { submit_osk(now_sec); }
                else { close_osk(); audio_.play_sfx(SfxKind::Back); }
            }
            break;
        default:
            break;
    }
}

// Enter after typed text confirms the text. Enter after an arrow key presses the selected key.
bool RomakaseUi::handle_typed(char c, double now_sec, LaunchRequest* out_launch) {
    if (!wants_text()) return false;
    if (search_open_) {
        if (c == '\n') {
            const bool results = typing_ && !search_in_results_;
            return handle_search_action(results ? Action::ActionY : Action::Accept, now_sec, out_launch);
        }
        typing_ = true;
        search_in_results_ = false;
        if (c == '\b') return handle_search_action(Action::ActionX, now_sec, out_launch);
        if (c < ' ' || c > '~' || search_query_.size() >= kSearchMaxText) return false;
        if (c == ' ' && (search_query_.empty() || search_query_.back() == ' ')) return false;
        search_query_.push_back(static_cast<char>(std::tolower(static_cast<unsigned char>(c))));
        rebuild_search_results();
        audio_.play_sfx(SfxKind::Move);
        return false;
    }
    if (menu_page_ == MenuPage::Pin) {
        if (c == '\n') {
            if (!typing_ || pin_.size() == kPinDigits) handle_pin_action(Action::Accept, now_sec);
            return false;
        }
        typing_ = true;
        if (c == '\b') handle_pin_action(Action::ActionX, now_sec);
        else if (c >= '0' && c <= '9') type_pin(c, now_sec);
        return false;
    }
    if (c == '\n') {
        if (typing_) submit_osk(now_sec);
        else handle_osk_action(Action::Accept, now_sec);
        return false;
    }
    typing_ = true;
    if (c == '\b') {
        handle_osk_action(Action::ActionX, now_sec);
    } else if (c >= ' ' && c <= '~' && osk_text_.size() < osk_limit()) {
        osk_text_.push_back(c);
        audio_.play_sfx(SfxKind::Move);
    }
    return false;
}

void RomakaseUi::handle_menu_action(Action act, double now_sec, bool& out_quit) {
    if (menu_page_ == MenuPage::WebDropQr || menu_page_ == MenuPage::PadQr) {
        if (act == Action::Back || act == Action::Accept || act == Action::Menu) {
            menu_page_ = MenuPage::Main;
            audio_.play_sfx(SfxKind::Back);
        }
        return;
    }

    if (menu_page_ == MenuPage::Osk) {
        handle_osk_action(act, now_sec);
        return;
    }

    if (menu_page_ == MenuPage::Update) {
        handle_update_action(act, out_quit);
        return;
    }

    if (menu_page_ == MenuPage::Access) {
        handle_access_action(act);
        return;
    }

    if (menu_page_ == MenuPage::Developer) {
        handle_developer_action(act);
        return;
    }

    if (menu_page_ == MenuPage::Profiles) {
        handle_profiles_action(act, now_sec);
        return;
    }

    if (menu_page_ == MenuPage::Kids) {
        handle_kids_action(act, now_sec);
        return;
    }

    if (menu_page_ == MenuPage::KidsGames) {
        handle_kids_games_action(act, now_sec);
        return;
    }

    if (menu_page_ == MenuPage::Pin) {
        handle_pin_action(act, now_sec);
        return;
    }

    if (menu_page_ == MenuPage::Wifi) {
        if (act == Action::Back) { leave_page(); return; }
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
                open_osk(OskPurpose::Wifi);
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
            } else if (cur == MenuRowKind::Community) {
                open_community();
            } else if (cur == MenuRowKind::WebDropQr || cur == MenuRowKind::PadQr) {
                refresh_access();
                menu_page_ = cur == MenuRowKind::PadQr ? MenuPage::PadQr : MenuPage::WebDropQr;
                audio_.play_sfx(SfxKind::Accept);
            } else if (cur == MenuRowKind::Access) {
                refresh_access();
                menu_page_ = MenuPage::Access;
                access_cursor_ = 0;
                audio_.play_sfx(SfxKind::Accept);
            } else if (cur == MenuRowKind::Profiles) {
                audio_.play_sfx(SfxKind::Accept);
                open_profiles();
            } else if (cur == MenuRowKind::Kids) {
                audio_.play_sfx(SfxKind::Accept);
                open_kids();
            } else if (cur == MenuRowKind::Update) {
                load_update_state();
                menu_page_ = MenuPage::Update;
                update_cursor_ = 0;
                toast_text_.clear();
                audio_.play_sfx(SfxKind::Accept);
                if (system_update_.state != SystemUpdate::State::Restart &&
                    system_update_.state != SystemUpdate::State::Installing) start_update_check();
            } else if (cur == MenuRowKind::Developer) {
                menu_page_ = MenuPage::Developer;
                audio_.play_sfx(SfxKind::Accept);
            } else if (cur == MenuRowKind::Rescan) {
                rescan_library();
                toast_text_ = "library rescanned";
                toast_until_ = now_sec + 2.0;
                close_menu();
            } else if ((cur == MenuRowKind::Reboot || cur == MenuRowKind::Poweroff) &&
                       system_update_.state == SystemUpdate::State::Installing) {
                toast_text_ = "Wait until the update is installed.";
                toast_until_ = now_sec + 2.5;
                audio_.play_sfx(SfxKind::Back);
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
                        bool had_activity, int controller_count, LaunchRequest* out_launch,
                        const std::string& typed) {
    if (controller_count > controller_count_ && menu_open_ && menu_page_ == MenuPage::PadQr) {
        toast_text_ = "A gamepad is connected.";
        toast_until_ = now_sec + 3.0;
        audio_.play_sfx(SfxKind::Accept);
    }
    controller_count_ = controller_count;
    if (last_activity_ <= 0.0) last_activity_ = now_sec;

    if (now_sec - last_battery_poll_ >= 10.0) {
        last_battery_poll_ = now_sec;
        battery_pct_ = read_battery_percent(battery_charging_);
    }

    // The address and the login code can change while the player looks at them.
    if ((menu_open_ || welcome_open_ || systems_.empty()) && now_sec - last_access_poll_ >= 2.0) {
        last_access_poll_ = now_sec;
        refresh_access();
    }

    poll_update(now_sec);
    poll_community(now_sec);

    if (volume_osd_.poll(now_sec)) {
        volume_pct_ = volume_osd_.percent();
        last_activity_ = now_sec;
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
            return std::find(actions.begin(), actions.end(), Action::Quit) == actions.end();
        }
    }

    if (watcher_.poll_changed(now_sec)) {
        rescan_library();
        watcher_.reset(paths_.roms_dir);
        toast_text_ = library_note_.empty() ? "library updated" : library_note_;
        toast_until_ = now_sec + 2.2;
        library_note_.clear();
    }

    for (char c : typed) {
        if (handle_typed(c, now_sec, out_launch)) return true;
    }

    for (Action act : actions) {
        if (act == Action::Quit) return false;
        if (act == Action::Left || act == Action::Right || act == Action::Up || act == Action::Down) typing_ = false;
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

        if (welcome_open_) {
            handle_welcome_action(act);
            continue;
        }

        if (community_.open) {
            if (handle_community_action(act, now_sec, out_launch)) return true;
            continue;
        }

        if (act == Action::Menu) {
            open_menu();
            continue;
        }

        if (act == Action::Filter && (view_ == ViewMode::System || systems_.empty())) {
            open_menu();
            open_profiles();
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
                case Action::Up:
                    select_game(selected_filtered_pos_ - 1, -1);
                    break;
                case Action::Down:
                    select_game(selected_filtered_pos_ + 1, 1);
                    break;
                case Action::Left:
                case Action::Right: {
                    // Move one page. Stop at the ends so that a long press does not wrap.
                    const int step = act == Action::Left ? -kGamePage : kGamePage;
                    const int last = static_cast<int>(filtered_games_.size()) - 1;
                    select_game(std::clamp(selected_filtered_pos_ + step, 0, std::max(0, last)), 0);
                    break;
                }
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
                        state_.save(state_path());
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
                    if (out_launch && !filtered_games_.empty() && !play_time_over(now_sec)) {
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

    bool idle_timeout = (now_sec - last_activity_) >= kScreensaverSeconds && !no_sleep();
    float target_dim = idle_timeout ? 0.72f : 0.0f;
    screensaver_dim_ += (target_dim - screensaver_dim_) * std::min(1.0f, static_cast<float>(dt_sec) * 3.0f);

    if (state_dirty_ && (now_sec - state_dirty_since_) >= 1.5) {
        flush_state();
    }

    return true;
}

void RomakaseUi::flush_state() {
    if (!state_dirty_) return;
    state_.save(state_path());
    state_dirty_ = false;
}

void RomakaseUi::on_game_returned(const LaunchRequest& req, bool failed) {
    if (failed) {
        std::lock_guard lock(async_mutex_);
        pending_toast_ = systems_[selected_sys_].games[filtered_games_[selected_filtered_pos_]].title + " did not start";
    } else {
        std::int64_t now_epoch = static_cast<std::int64_t>(std::time(nullptr));
        state_.record_play(req.system_id, req.rom_filename, now_epoch);
        state_.save(state_path());
        state_dirty_ = false;
        if (const auto left = kids_seconds_left()) {
            std::lock_guard lock(async_mutex_);
            pending_toast_ = *left > 0 ? count_minutes((*left + 59) / 60) + " left today" : "The play time for today is over.";
        }
    }
    volume_osd_.sync(); // Ignore the presses during the game.
    rescan_library();
}

bool RomakaseUi::is_animating() const {
    return sys_anim_ != 0.0f || game_anim_ != 0.0f || meta_alpha_ < 1.0f ||
           (menu_anim_ > 0.0f && menu_anim_ < 1.0f) || textures_.has_pending() || async_busy_;
}

void RomakaseUi::render(double now_sec) {
    if (welcome_open_) {
        render_welcome();
    } else {
        if (community_.open) render_community_view();
        else if (systems_.empty()) render_empty_state();
        else if (view_ == ViewMode::System) render_system_view();
        else render_gamelist_view();
        // A game list has no top bar, so the list gets the full height.
        if (!list_on_screen()) render_top_bar();
        if (community_.open) render_community_confirm();
    }

    if (menu_anim_ > 0.002f) {
        render_menu_overlay();
        if (menu_page_ == MenuPage::Osk) render_osk_overlay();
        else if (menu_page_ == MenuPage::WebDropQr || menu_page_ == MenuPage::PadQr) render_qr_modal();
        else if (menu_page_ == MenuPage::Pin) render_pin_overlay();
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
    // On compact screens the wordmark and the status fill the top bar, so the level goes below them.
    const bool top = renderer_.vw() >= kWideMin || menu_open_ || search_open_ || list_on_screen();
    const bool toast = !toast_text_.empty() && now_sec < toast_until_;
    volume_osd_.render(renderer_, fonts_, scheme(), now_sec, top ? 24.0f : toast ? 186.0f : 152.0f);
}

bool RomakaseUi::list_on_screen() const {
    return community_.open || (!systems_.empty() && view_ == ViewMode::Gamelist);
}

void RomakaseUi::render_top_bar() {
    const float vw = renderer_.vw();
    const float margin = screen_margin(vw);
    renderer_.draw_logo(margin, kStatusY, vw >= kWideMin ? 88.0f : 112.0f, scheme());
    draw_status(vw - margin, kStatusY, margin + 520.0f);
}

void RomakaseUi::draw_status(float right, float y, float min_x) {
    const Scheme& sc = scheme();
    constexpr float size = 54.0f;

    std::time_t t = std::time(nullptr);
    std::int64_t minute = static_cast<std::int64_t>(t) / 60;
    if (minute != clock_minute_) {
        clock_minute_ = minute;
        std::tm tm{};
        localtime_r(&t, &tm);
        char clock_buf[8]{};
        std::strftime(clock_buf, sizeof(clock_buf), "%H:%M", &tm);
        clock_str_ = clock_buf;
    }
    fonts_.draw_text(renderer_, FontWeight::Display, size, clock_str_, right, y, sc.bright_fg, TextAlign::Right);
    right -= fonts_.measure_width(FontWeight::Display, size, clock_str_) + 24;

    if (battery_pct_ >= 0) {
        constexpr float w = 48, h = 28, line = 4;
        const std::string charge = std::to_string(battery_pct_) + "%";
        const float text_w = fonts_.measure_width(FontWeight::Display, size, charge);
        if (right - text_w - 16 - w >= min_x) {
            fonts_.draw_text(renderer_, FontWeight::Display, size, charge, right, y, sc.fg, TextAlign::Right);
            right -= text_w + 16;
        }
        if (right - w - 6 < min_x) return;
        right -= 6;
        renderer_.draw_rect(right, y - 6, 6, 12, sc.fg);
        renderer_.draw_rect_outline(right - w, y - h / 2, w, h, line, sc.fg);
        const float fill = (w - 4 * line) * battery_pct_ / 100.0f;
        renderer_.draw_rect(right - w + 2 * line, y - h / 2 + 2 * line, fill, h - 4 * line, sc.fg);
        right -= w + 14;
        if (battery_charging_ && right - 20 >= min_x) {
            renderer_.draw_rect(right - 20, y - 3, 20, 6, sc.bright_fg);
            renderer_.draw_rect(right - 13, y - 10, 6, 20, sc.bright_fg);
            right -= 34;
        }
        right -= 18;
    }
    if (const auto left = kids_seconds_left()) {
        const std::string text = std::to_string((*left + 59) / 60) + " min";
        const float text_w = fonts_.measure_width(FontWeight::Display, size, text);
        if (right - text_w < min_x) return;
        fonts_.draw_text(renderer_, FontWeight::Display, size, text, right, y, sc.accent, TextAlign::Right);
        right -= text_w + 32;
    }
    if (profiles_.size() > 1) {
        const std::string name = profile_name();
        const float text_w = fonts_.measure_width(FontWeight::Display, size, name);
        if (right - text_w < min_x) return;
        fonts_.draw_text(renderer_, FontWeight::Display, size, name, right, y, sc.fg, TextAlign::Right);
        right -= text_w + 32;
    }
    if (controller_count_ > 0) {
        const std::string count = std::to_string(controller_count_);
        const float text_w = fonts_.measure_width(FontWeight::Display, size, count);
        if (right - text_w - 76 < min_x) return;
        fonts_.draw_text(renderer_, FontWeight::Display, size, count, right, y, sc.fg, TextAlign::Right);
        draw_icon(renderer_, kPad, right - text_w - 76, y, 32, sc.fg);
    }
}

float RomakaseUi::draw_hints(std::initializer_list<Hint> hints, float x, float y, float size, float width) {
    const Scheme& sc = scheme();
    const float text = fonts_.actual_size(FontWeight::Display, size);
    const float cap_h = text * 1.5f;
    const float end = x + width;
    const auto cap_width = [&](const Hint& hint) {
        return std::max(cap_h, fonts_.measure_width(FontWeight::Display, size, hint.cap) + text * 0.7f);
    };
    float label_gap = text * 0.4f, hint_gap = text * 0.7f;
    float total = -hint_gap;
    for (const auto& hint : hints) {
        total += cap_width(hint) + label_gap + fonts_.measure_width(FontWeight::Display, size, hint.label) + hint_gap;
    }
    if (total > width) {
        // Close the gaps before a hint drops out.
        label_gap = text * 0.25f;
        hint_gap = text * 0.4f;
    }
    for (const auto& hint : hints) {
        const float cap_w = cap_width(hint);
        const float label_x = x + cap_w + label_gap;
        const float label_end = label_x + fonts_.measure_width(FontWeight::Display, size, hint.label);
        if (label_end > end) continue;
        // On a keyboard, A is a different button. It is never the first hint.
        const std::string_view cap = hint.cap;
        const bool primary = cap == "ENTER" || (cap == "A" && &hint == hints.begin());
        renderer_.draw_rect(x, y - cap_h * 0.5f, cap_w, cap_h, primary ? sc.accent : sc.selection);
        fonts_.draw_text(renderer_, FontWeight::Display, size, hint.cap, x + cap_w * 0.5f, y,
                         primary ? sc.bg : sc.bright_fg, TextAlign::Center);
        fonts_.draw_text(renderer_, FontWeight::Display, size, hint.label, label_x, y, sc.bright_fg);
        x = label_end + hint_gap;
    }
    return x;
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
    float y = (kFooterY + GlRenderer::VH) / 2;
    float x = margin;

    if (search_open_ || menu_open_) {
        renderer_.draw_rect(0, kFooterY, vw, GlRenderer::VH - kFooterY, sc.bg);
        renderer_.draw_full_rule(kFooterY, 1.0f, sc.muted);
    }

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
        if (vw >= 1500 && menu_page_ == MenuPage::Main && !webdrop_code_.empty() && !kids_mode_) {
            fonts_.draw_text(renderer_, FontWeight::Medium, 23, "Web Drop  " + webdrop_url(),
                             vw - margin, y, sc.fg, TextAlign::Right, vw - 940);
        }
        if (menu_page_ == MenuPage::WebDropQr || menu_page_ == MenuPage::PadQr) {
            draw_hint_pill(x, y, "B", "Close");
        } else if (menu_page_ == MenuPage::Access) {
            x = draw_hint_pill(x, y, "↑↓", "Move");
            const bool password = static_cast<AccessRow>(access_cursor_) == AccessRow::Password;
            if (!async_busy_) x = draw_hint_pill(x, y, "A", !password ? "Change" : has_password_ ? "New password" : "Set password");
            draw_hint_pill(x, y, "B", "Back");
        } else if (menu_page_ == MenuPage::Update) {
            using State = SystemUpdate::State;
            const State state = system_update_.state;
            const bool idle = !update_busy_ && state != State::Installing;
            if (!previous_version_.empty()) x = draw_hint_pill(x, y, "↑↓", "Move");
            if (idle) x = draw_hint_pill(x, y, "A", update_cursor_ == 1 ? (confirm_armed_ ? "Confirm" : "Go back")
                                                    : state == State::Available ? "Install"
                                                    : state == State::Restart ? "Restart" : "Check");
            draw_hint_pill(x, y, "B", "Back");
        } else if (menu_page_ == MenuPage::Developer) {
            if (!async_busy_) x = draw_hint_pill(x, y, "A", no_sleep() ? "Turn off" : "Turn on");
            draw_hint_pill(x, y, "B", "Back");
        } else if (menu_page_ == MenuPage::Profiles) {
            render_profiles_hints(x, y);
        } else if (menu_page_ == MenuPage::Kids) {
            x = draw_hint_pill(x, y, "↑↓", "Move");
            const auto row = static_cast<KidsRow>(kids_cursor_);
            if (row == KidsRow::Time) x = draw_hint_pill(x, y, "←→", "Change");
            else x = draw_hint_pill(x, y, "A", row == KidsRow::Games ? "Pick" : row == KidsRow::Pin ? "New PIN"
                                               : kids_mode_ ? "Turn off" : "Turn on");
            draw_hint_pill(x, y, "B", "Back");
        } else if (menu_page_ == MenuPage::KidsGames) {
            x = draw_hint_pill(x, y, "↑↓", "Move");
            x = draw_hint_pill(x, y, "A", "Pick");
            if (kids_setup_) x = draw_hint_pill(x, y, "START", "Next");
            draw_hint_pill(x, y, "B", "Back");
        } else if (menu_page_ == MenuPage::Pin) {
            x = draw_hint_pill(x, y, "A", "Type");
            x = draw_hint_pill(x, y, "X", "Delete");
            draw_hint_pill(x, y, "B", "Cancel");
        } else if (menu_page_ == MenuPage::Osk) {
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

    if (community_.open) {
        render_community_hints();
        return;
    }

    x = screen_margin(vw);
    const float width = vw - 2 * x;
    if (welcome_open_) {
        const bool pad = controller_count_ > 0;
        const Hint next{pad ? "A" : "ENTER", welcome_step_ != WelcomeStep::Players ? "Next" : welcome_kids_ ? "Pick games" : "Play"};
        const Hint back{pad ? "B" : "BACKSPACE", "Back"}, skip{pad ? "START" : "ESC", "Skip"};
        if (welcome_step_ == WelcomeStep::Buttons) draw_hints({next, skip}, x, kHintY, 40, width);
        else if (welcome_step_ == WelcomeStep::Games) draw_hints({next, {pad ? "X" : "A", "Wi-Fi"}, back, skip}, x, kHintY, 40, width);
        else draw_hints({next, back, skip}, x, kHintY, 40, width);
        return;
    }
    if (systems_.empty()) {
        draw_hints({{"START", "Menu"}, {"F5", "Rescan"}}, x, kHintY, 40, width);
        return;
    }

    if (view_ == ViewMode::Gamelist) {
        render_list_hints();
        return;
    }

    if (profiles_.size() > 1 && vw >= kWideMin)
        x = draw_hints({{"A", "Open"}, {"X", "Search"}, {"START", "Menu"}, {"SELECT", "Profile"}}, x, kHintY, 40, width);
    else
        x = draw_hints({{"A", "Open"}, {"X", "Search"}, {"START", "Menu"}}, x, kHintY, 40, width);

    // Cartridge pins show the position in the ring. The current pin is taller.
    const int count = static_cast<int>(systems_.size());
    const float px = 1.0f / renderer_.dpi_scale();
    const float right = vw - screen_margin(vw);
    const float pad = 20;
    const float pitch = std::floor(std::min(44.0f, (right - x - 2 * pad) / count) / px) * px;
    if (count < 2 || pitch < 3 * px) return;
    const float space = std::max(px, std::round(pitch * 0.28f / px) * px);
    const float body_w = count * pitch - space + 2 * pad;
    renderer_.draw_rect(right - body_w, GlRenderer::VH - 84, body_w, 84, sc.selection);
    for (int i = 0; i < count; ++i) {
        const bool on = i == selected_sys_;
        const float h = on ? 68 : 44;
        renderer_.draw_rect(right - body_w + pad + i * pitch, GlRenderer::VH - h, pitch - space, h,
                            on ? sc.accent : sc.muted);
    }
}

void RomakaseUi::render_list_hints(float dx) {
    if (renderer_.vw() >= kWideMin) draw_list_hints({{"A", "Play"}, {"B", "Back"}, {"Y", "Favorite"}}, dx);
    else draw_list_hints({{"A", "Play"}, {"B", "Back"}, {"Y", "Favorite"}, {"X", "Search"}, {"START", "Menu"}}, dx);
}

void RomakaseUi::draw_list_hints(std::initializer_list<Hint> hints, float dx) {
    // The hints sit in the list column on wide screens and under both columns on compact screens.
    const float vw = renderer_.vw();
    const float x = screen_margin(vw);
    if (vw >= kWideMin) draw_hints(hints, x + dx, kHintY, 34, compute_games_geom(vw).panel_w + 8 - x);
    else draw_hints(hints, x + dx, kHintY, 40, vw - 2 * x);
}

void RomakaseUi::render_qr_box(const QrCode& qr, float cx, float cy, float box_size) {
    if (qr.size <= 0) return;
    const Scheme& sc = scheme();
    const int n = qr.size;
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
            if (!qr.at(x, y)) { ++x; continue; }
            const int start = x;
            while (x < n && qr.at(x, y)) ++x;
            renderer_.draw_rect(x0 + static_cast<float>(start + quiet) * cell,
                                ry, static_cast<float>(x - start) * cell, cell, dark);
        }
    }
}

void RomakaseUi::render_qr_modal() {
    const Scheme& sc = scheme();
    const float vw = renderer_.vw();
    const bool pad = menu_page_ == MenuPage::PadQr;
    const std::string& code = pad ? pad_code_ : webdrop_code_;
    float box_w = std::min(700.0f, vw - 80.0f);
    float box_h = code.empty() ? 200.0f : 640.0f;
    float bx = (vw - box_w) * 0.5f;
    float by = (GlRenderer::VH - box_h) * 0.5f - 16.0f;

    renderer_.draw_rect(bx, by, box_w, box_h, sc.bg);
    renderer_.draw_rect_outline(bx, by, box_w, box_h, 2.0f, sc.accent);

    fonts_.draw_text(renderer_, FontWeight::Bold, 32.0f, pad ? "Phone gamepad" : "Upload games",
                     vw * 0.5f, by + 44.0f, sc.bright_fg, TextAlign::Center);
    if (code.empty()) {
        fonts_.draw_text(renderer_, FontWeight::Medium, 24, "Web Drop is off.",
                         vw * 0.5f, by + 104, sc.bright_fg, TextAlign::Center);
        fonts_.draw_text(renderer_, FontWeight::Regular, 24, "Open Remote access to turn it on.",
                         vw * 0.5f, by + 146, sc.fg, TextAlign::Center, box_w - 48.0f);
        return;
    }
    render_qr_box(pad ? pad_qr_ : webdrop_qr_, vw * 0.5f, by + 278.0f, 380.0f);
    fonts_.draw_text(renderer_, FontWeight::Bold, 28, webdrop_url() + (pad ? "/pad" : ""),
                     vw * 0.5f, by + 506, sc.accent, TextAlign::Center, box_w - 48.0f);
    fonts_.draw_text(renderer_, FontWeight::Bold, 28, "Login code " + code,
                     vw * 0.5f, by + 550, sc.bright_fg, TextAlign::Center, box_w - 48.0f);
    std::string subtitle = pad ? "Each phone is one player."
        : lan_ip_.empty() ? "Scan to upload ROMs or BIOS files."
        : ("Scan or open http://" + mdns_host_);
    fonts_.draw_text(renderer_, FontWeight::Regular, 24, subtitle,
                     vw * 0.5f, by + 596, sc.fg, TextAlign::Center, box_w - 48.0f);
}

void RomakaseUi::render_empty_state() {
    const Scheme& sc = scheme();
    const PickerGeom geom = compute_picker_geom(renderer_.vw());
    Color well = mix(sc.bg, Color{0, 0, 0, 1}, 0.22f);
    Texture tex = textures_.get_async(scene_path("sushi-bar"), true, true);
    const bool qr = renderer_.vw() >= 1500.0f && webdrop_qr_.size > 0 && !kids_mode_;
    const float card_w = qr ? 760.0f : geom.card_w;
    const float card_x = qr ? geom.cx - 190.0f : geom.cx;

    draw_card_ring(renderer_, card_x, kBandY, card_w, geom.card_h, 1.0f, sc);
    renderer_.draw_parallelogram(tex.id, tex.width, tex.height, card_x, kBandY, card_w, geom.card_h,
                                 0.45f, 0.58f, 1.0f, 1.0f, 1.0f, 8.0f, sc.accent, well);
    if (qr) {
        render_qr_box(webdrop_qr_, geom.cx + 440.0f, kBandY - 30.0f, 320.0f);
        fonts_.draw_text(renderer_, FontWeight::Display, 54, "Scan to upload",
                         geom.cx + 440.0f, kBandY + 176.0f, sc.bright_fg, TextAlign::Center);
    }

    const float room = renderer_.vw() - 2 * screen_margin(renderer_.vw());
    fonts_.draw_text(renderer_, FontWeight::Display, 108, kids_mode_ ? "No games for kids yet" : "No games yet",
                     geom.cx, 836, sc.bright_fg, TextAlign::Center, room);
    std::string how = "Open Settings to turn on Web Drop";
    if (kids_mode_) {
        how = "Open Settings, then Kids mode";
    } else if (!webdrop_code_.empty()) {
        how = "Open " + webdrop_url() + " with code " + webdrop_code_;
        if (fonts_.measure_width(FontWeight::Display, 54, how) > room) {
            how = "Open " + (lan_ip_.empty() ? mdns_host_ : lan_ip_) + ", code " + webdrop_code_;
        }
    }
    fonts_.draw_text(renderer_, FontWeight::Display, 54, how, geom.cx, 916, sc.fg, TextAlign::Center, room);
}

void RomakaseUi::render_system_view() {
    const Scheme& sc = scheme();
    const float vw = renderer_.vw();
    const PickerGeom geom = compute_picker_geom(vw);
    const int n = static_cast<int>(systems_.size());
    Color well = mix(sc.bg, Color{0, 0, 0, 1}, 0.22f);

    // One system has no neighbors. Extend its scene across the entire strip.
    if (n == 1) {
        const auto& def = systems_.front().def;
        const Texture scene = textures_.get_async(scene_path(def.scene), true, true);
        draw_card_ring(renderer_, geom.cx, kBandY, geom.card_w, geom.card_h, 1.0f, sc);
        for (int k = -geom.side_slots; k <= geom.side_slots; ++k) {
            const bool on = k == 0;
            renderer_.draw_parallelogram_strip(scene.id, scene.width, scene.height,
                slot_center_x(geom, k), kBandY, on ? geom.card_w : geom.slice_w, on ? geom.card_h : geom.slice_h,
                kBandY, 0.58f, on ? 1.0f : 0.6f, on ? 8 : 3, on ? sc.accent : sc.muted, well);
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
            float focus_y = 0.58f; // Consoles stand in the lower half of their scenes.
            if (sys.def.id == "recent" && !sys.games.empty()) {
                const auto last = textures_.get_async(sys.games.front().cover_path, false);
                if (last.id) {
                    tex = last;
                    focus_y = 0.5f;
                }
            }

            float t = std::clamp(a, 0.0f, 1.0f);
            float cx = slot_center_x(geom, pos);
            float w = geom.card_w + (geom.slice_w - geom.card_w) * t;
            float h = geom.card_h + (geom.slice_h - geom.card_h) * t;
            float brightness = 1.0f - 0.28f * t;
            float saturation = 1.0f + (0.92f - 1.0f) * t;
            float border_px = 8.0f - 5.0f * t;
            Color border_col = mix(sc.accent, sc.muted, t);
            float fade_start = static_cast<float>(geom.side_slots);
            float opacity = a > fade_start ? std::clamp(fade_start + 1.0f - a, 0.0f, 1.0f) : 1.0f;

            if (a > n / 2) opacity *= std::clamp(1.0f - (a - n / 2), 0.0f, 1.0f);
            if (opacity <= 0) continue;

            float focus = sys.def.slice_focus_x;
            if (n % 2 == 0 && a > n / 2 - 1) {
                // The two ends of a short ring share an entry. Show opposite sides of its scene.
                focus += std::copysign(0.22f * std::min(1.0f, a - (n / 2 - 1)), pos);
            }
            draw_card_ring(renderer_, cx, kBandY, w, h, 1.0f - t, sc);
            renderer_.draw_parallelogram(
                tex.id, tex.width, tex.height,
                cx, kBandY, w, h,
                focus, focus_y,
                brightness, saturation, opacity,
                border_px, border_col, well);
        }
    }

    const auto& cur = systems_[selected_sys_];
    const float margin = screen_margin(vw);
    const float y = kTitleY + (1.0f - meta_alpha_) * 8.0f;
    const Color title_ink = sc.bright_fg.with_alpha(meta_alpha_);
    const Color count_ink = sc.fg.with_alpha(meta_alpha_);
    const int count = static_cast<int>(cur.games.size());
    const std::string count_str = std::to_string(count) + (count == 1 ? " game" : " games");
    const float count_w = fonts_.measure_width(FontWeight::Display, 54, count_str);
    const float gap = 36;
    // Text centers on its capitals, which are 15 of the 27 grid cells. This aligns two sizes on one baseline.
    const auto same_baseline = [&](float title_px) {
        return y + (title_px - fonts_.actual_size(FontWeight::Display, 54)) * 7.5f / 27.0f;
    };

    if (vw < kWideMin) {
        const float room = vw - 2 * margin - count_w - gap;
        const float px = fonts_.fit_display(182, 54, cur.def.name, room);
        fonts_.draw_text(renderer_, FontWeight::Display, px, cur.def.name, margin, y, title_ink, TextAlign::Left, room);
        fonts_.draw_text(renderer_, FontWeight::Display, 54, count_str, vw - margin, same_baseline(px), count_ink,
                         TextAlign::Right);
        return;
    }

    // Name both neighbors. The longer name gives way first when the title needs the room.
    constexpr float kNeighborY = kTitleY + 10;
    constexpr float kIcon = 32, kIconGap = 18;
    std::string sides[2];
    float widths[2] = {};
    if (n > 1) {
        for (int i = 0; i < 2; ++i) {
            sides[i] = systems_[wrap_index(selected_sys_ + (i ? 1 : -1), n)].def.name;
            widths[i] = fonts_.measure_width(FontWeight::Display, 54, sides[i]) + kIconGap;
        }
    }
    const float edge = margin + (n > 1 ? kIcon : 0) + 40;
    const auto title_room = [&] {
        return vw - 2 * (edge + std::max(widths[0], widths[1])) - count_w - gap;
    };
    const float wanted = fonts_.measure_width(FontWeight::Display, 135, cur.def.name);
    while (title_room() < wanted && widths[0] + widths[1] > 0) {
        const int longer = widths[1] > widths[0] ? 1 : 0;
        widths[longer] = 0;
        sides[longer].clear();
    }
    const float room = title_room();
    const float px = fonts_.fit_display(135, 54, cur.def.name, room);
    const float title_w = std::min(room, fonts_.measure_width(FontWeight::Display, px, cur.def.name));
    const float left = geom.cx - (title_w + gap + count_w) * 0.5f;
    fonts_.draw_text(renderer_, FontWeight::Display, px, cur.def.name, left, y, title_ink, TextAlign::Left, room);
    fonts_.draw_text(renderer_, FontWeight::Display, 54, count_str, left + title_w + gap, same_baseline(px), count_ink);
    if (n < 2) return;
    draw_icon(renderer_, kArrowLeft, margin, kNeighborY, kIcon, sc.accent);
    draw_icon(renderer_, kArrow, vw - margin - kIcon, kNeighborY, kIcon, sc.accent);
    fonts_.draw_text(renderer_, FontWeight::Display, 54, sides[0], margin + kIcon + kIconGap, kNeighborY, title_ink);
    fonts_.draw_text(renderer_, FontWeight::Display, 54, sides[1], vw - margin - kIcon - kIconGap, kNeighborY,
                     title_ink, TextAlign::Right);
}

void RomakaseUi::render_gamelist_view() {
    if (filtered_games_.empty()) return;
    const auto& sys = systems_[selected_sys_];
    const int n = static_cast<int>(filtered_games_.size());
    const auto& g = sys.games[filtered_games_[selected_filtered_pos_]];

    // Capture. Load the selected one first, then both neighbors in the list.
    Texture shot = textures_.get_async(g.cover_path, false, false, true);
    for (int d : {1, -1}) {
        textures_.get_async(sys.games[filtered_games_[wrap_index(selected_filtered_pos_ + d, n)]].cover_path, false);
    }
    if (shot.id) shown_capture_ = g.cover_path;
    else if (g.cover_path.empty()) shown_capture_.clear();
    else if (textures_.has_pending()) shot = textures_.get_async(shown_capture_, false); // Hold the last one for now.

    draw_list_art(shot, sys.def.scene);
    render_game_panels();
}

void RomakaseUi::draw_list_art(const Texture& shot, const std::string& scene) {
    const float vw = renderer_.vw();
    const GamesGeom geom = compute_games_geom(vw);
    render_game_art(shot, scene, geom.shot_x, vw - geom.shot_x, geom.shot_h, list_box_x(geom, vw));
}

// A bar on the edge between the picture and the description.
void RomakaseUi::draw_list_progress(float part) {
    const GamesGeom geom = compute_games_geom(renderer_.vw());
    const float x = geom.edge_right, w = renderer_.vw() - x;
    renderer_.draw_rect(x, geom.shot_h - 16, w, 16, scheme().selection);
    renderer_.draw_rect(x, geom.shot_h - 16, w * std::clamp(part, 0.0f, 1.0f), 16, scheme().accent);
}

void RomakaseUi::render_game_art(const Texture& shot, const std::string& scene, float x, float w, float h,
                                 float box_x, float light) {
    const float aspect = shot.id && shot.height > 0 ? static_cast<float>(shot.width) / shot.height : 0.0f;
    const Color tint{light, light, light, 1};
    if (aspect >= 1.2f) {
        draw_cover(renderer_, shot, x, 0, w, h, 0.5f, tint);
        return;
    }
    // No capture, or tall box art. The console scene fills the frame.
    const float dim = shot.id ? 0.35f * light : light;
    draw_cover(renderer_, textures_.get_async(scene_path(scene), true, true), x, 0, w, h, 0.58f, Color{dim, dim, dim, 1});
    if (shot.id) {
        const float box_h = h - 64, box_w = box_h * aspect;
        renderer_.draw_texture(shot.id, box_x - box_w * 0.5f, 32, box_w, box_h, tint);
    }
}

void RomakaseUi::render_game_panels(float open) {
    const auto& sys = systems_[selected_sys_];
    const auto& g = sys.games[filtered_games_[selected_filtered_pos_]];
    const std::string played = g.last_played > 0
        ? "played " + format_relative_time(g.last_played, static_cast<std::int64_t>(std::time(nullptr)))
        : "not played yet";
    std::string facts;
    if (sys.def.id == "recent") {
        const auto& defs = all_systems();
        const auto it = std::find_if(defs.begin(), defs.end(), [&](const SystemDef& d) { return d.id == g.system_id; });
        facts = (it != defs.end() ? it->name : g.system_id) + ", " + played;
    } else {
        facts = g.genre;
        if (!g.players.empty()) {
            if (!facts.empty()) facts += ", ";
            facts += g.players + (g.players == "1" ? " player" : " players");
        }
    }
    if (facts.empty()) {
        facts = played;
        facts[0] = static_cast<char>(std::toupper(static_cast<unsigned char>(facts[0])));
    }

    draw_list_panels({
        .title = g.title,
        .facts = facts,
        .note = {},
        .desc = g.desc.empty() ? "No description. The file is " + g.filename + "." : g.desc,
        .header = favorites_only_ ? "Favorites" : sys.def.name,
        .selected = selected_filtered_pos_,
        .count = static_cast<int>(filtered_games_.size()),
        .row = [&](int i) {
            const auto& game = sys.games[filtered_games_[i]];
            return ListRow{game.title, game.favorite ? RowMark::Star : RowMark::None};
        },
    }, open);
}

void RomakaseUi::draw_list_panels(const ListPanels& list, float open) {
    const Scheme& sc = scheme();
    const float vw = renderer_.vw();
    const GamesGeom geom = compute_games_geom(vw);
    const float dx = -open * geom.edge_right;
    const float dy = open * (GlRenderer::VH - geom.shot_h);
    const int n = list.count;

    // Description box, list panel and the dither edge that joins them.
    renderer_.draw_rect(geom.shot_x, geom.shot_h + dy, vw - geom.shot_x, geom.box_bottom - geom.shot_h, sc.selection);
    renderer_.draw_rect(dx, 0, geom.panel_w, GlRenderer::VH, sc.bg);
    renderer_.draw_dither_edge(geom.panel_w + dx, 0, geom.cell, geom.box_bottom, sc.bg);

    const float text_x = geom.panel_w + GlRenderer::kDitherCols * geom.cell * 0.9f + 12;
    const float text_w = vw - screen_margin(vw) - text_x;
    const Color ink = sc.bright_fg.with_alpha(meta_alpha_);
    const bool wide = vw >= kWideMin;
    const float body = fonts_.actual_size(FontWeight::Display, 44);
    const float facts_w = fonts_.measure_width(FontWeight::Display, 44, list.facts);
    const float title_room = wide ? text_w - facts_w - 32 : text_w;
    const float title_px = fonts_.fit_display(wide ? 108 : 122, 54, list.title, title_room);
    float y = geom.shot_h + dy + 36 + title_px * 7.5f / 27.0f;
    if (open > 0.0f) {
        // The title goes to its place on the loading screen. The other text leaves with the box.
        const float margin = screen_margin(vw);
        const auto move = [open](float from, float to) { return from + (to - from) * open; };
        fonts_.draw_text(renderer_, FontWeight::Display, move(title_px, loading_title_px(list.title)), list.title,
                         move(text_x, margin), move(y - dy, kTitleY), ink, TextAlign::Left,
                         move(title_room, vw - 2 * margin));
    } else {
        fonts_.draw_text(renderer_, FontWeight::Display, title_px, list.title, text_x, y, ink, TextAlign::Left, title_room);
    }
    if (wide) {
        fonts_.draw_text(renderer_, FontWeight::Display, 44, list.facts, vw - screen_margin(vw),
                         y + (title_px - body) * 7.5f / 27.0f, ink, TextAlign::Right);
        y += title_px * 7.5f / 27.0f + 24 + body * 0.5f;
    } else {
        y += title_px * 7.5f / 27.0f + body * 0.75f;
        fonts_.draw_text(renderer_, FontWeight::Display, 44, list.facts, text_x, y,
                         sc.fg.with_alpha(meta_alpha_), TextAlign::Left, text_w);
        y += body * 1.1f;
    }
    const float line_h = body * 1.1f;
    if (!list.note.empty()) {
        fonts_.draw_text(renderer_, FontWeight::Display, 44, list.note, text_x, y, sc.fg.with_alpha(meta_alpha_),
                         TextAlign::Left, text_w);
        y += line_h;
    }
    const int max_lines = std::max(1, static_cast<int>((geom.box_bottom + dy - 24 - y) / line_h + 0.5f));
    for (const auto& line : fonts_.wrap(FontWeight::Display, 44, list.desc, text_w, max_lines)) {
        fonts_.draw_text(renderer_, FontWeight::Display, 44, line, text_x, y, ink);
        y += line_h;
    }

    // List header
    const float left = screen_margin(vw) + dx;
    const float right = geom.column_right + dx;
    fonts_.draw_text(renderer_, FontWeight::Display, 44, list.header, left, geom.header_y, sc.fg, TextAlign::Left,
                     right - left);

    if (n <= 0) return;

    // List. The cursor eases to its row, and a long list scrolls to keep it in the middle.
    const float region = geom.list_bottom - geom.list_top;
    const float pitch = std::max(84.0f, fonts_.actual_size(FontWeight::Display, 54) * 1.3f);
    const int visible = std::min(n, static_cast<int>(region / pitch));
    const float cursor = std::clamp(list.selected - game_anim_, 0.0f, static_cast<float>(n - 1));
    const float first = std::clamp(cursor - (visible - 1) * 0.5f, 0.0f, static_cast<float>(n - visible));
    const float top = geom.list_top + (region - visible * pitch) * 0.5f + pitch * 0.5f;
    const float name_x = left + 62;
    for (int i = static_cast<int>(first); i <= static_cast<int>(std::ceil(first)) + visible - 1 && i < n; ++i) {
        const float row = i - first;
        const float alpha = std::clamp(std::min(row + 1.0f, visible - row), 0.0f, 1.0f);
        if (alpha <= 0.05f) continue;
        const ListRow item = list.row(i);
        const bool on = i == list.selected;
        const float size = on ? 66 : 54;
        const float row_y = top + row * pitch;
        const float room = right - name_x - (item.mark != RowMark::None ? 52 : 0);
        const auto name = fonts_.ellipsize(FontWeight::Display, size, item.title, room);
        fonts_.draw_text(renderer_, FontWeight::Display, size, name, name_x, row_y,
                         (on ? sc.bright_fg : sc.fg).with_alpha(alpha));
        if (item.mark == RowMark::None) continue;
        const float mark_x = name_x + fonts_.measure_width(FontWeight::Display, size, name) + 16;
        const Color mark_ink = sc.accent.with_alpha(alpha);
        if (item.mark == RowMark::Star) draw_icon(renderer_, kStar, mark_x, row_y, 32, mark_ink);
        else if (item.mark == RowMark::Check) draw_icon(renderer_, kCheck, mark_x, row_y, 32, mark_ink);
        else draw_icon(renderer_, kDown, mark_x, row_y, 32, mark_ink);
    }
    draw_icon(renderer_, kArrow, left, top + (cursor - first) * pitch, 40, sc.accent);
}

void RomakaseUi::begin_loading(const LaunchRequest& req) {
    loading_ = {};
    loading_.from_search = req.from_search;
    meta_alpha_ = 1.0f;
    // After a search, these pictures are not in memory yet. The game starts at the same time.
    const auto& sys = systems_[selected_sys_];
    const Texture shot = textures_.get_sync(sys.games[filtered_games_[selected_filtered_pos_]].cover_path, false);
    if (!shot.id || shot.width < shot.height * 1.2f) textures_.get_sync(scene_path(sys.def.scene), true, true);

    // Show the default buttons only. Leave out an action when romakase.conf changes its button.
    const auto is_default = [&](const char* action) {
        for (const char* name : {"enable", action}) {
            const std::string key = std::string("hotkeys.") + name;
            if (!conf_.get("global", "", key).empty() || !conf_.get(req.system_id, "", key).empty() ||
                !conf_.get(req.system_id, req.rom_filename, key).empty()) return false;
        }
        return true;
    };
    const bool love = lowercase_ascii(fs::path(req.rom_filename).extension().string()) == ".love";
    const char* handheld = std::getenv("ROMAKASE_HANDHELD");
    loading_.menu_button = !love && handheld && std::string_view(handheld) == "1";
    loading_.game_menu = !love && (loading_.menu_button || is_default("menu"));
    loading_.quit_hint = love || is_default("exit");
}

float RomakaseUi::loading_title_px(const std::string& title) {
    const float vw = renderer_.vw();
    return fonts_.fit_display(vw < kWideMin ? 182 : 135, 54, title, vw - 2 * screen_margin(vw));
}

void RomakaseUi::render_loading(float seconds) {
    const Scheme& sc = scheme();
    const float vw = renderer_.vw();
    const float margin = screen_margin(vw), room = vw - 2 * margin;
    const GamesGeom geom = compute_games_geom(vw);
    const auto& sys = systems_[selected_sys_];
    const auto& g = sys.games[filtered_games_[selected_filtered_pos_]];

    const float rest = 1.0f - std::min(1.0f, seconds / kLoadingOpen);
    const float eased = 1.0f - rest * rest * rest * rest;
    // The list was not on the screen before a start from the search. The picture then only gets brighter.
    const float open = loading_.from_search ? 1.0f : eased;
    const float light = loading_.from_search ? eased : 1.0f;

    // The picture grows from its place in the list to the full width.
    const float art_x = geom.shot_x * (1.0f - open);
    const float art_h = geom.shot_h + (kLoadingArtH - geom.shot_h) * open;
    const float box_x = list_box_x(geom, vw) * (1.0f - open) + vw * 0.5f * open;
    render_game_art(textures_.get_async(g.cover_path, false, false, true), sys.def.scene,
                    art_x, vw - art_x, art_h, box_x, light);

    // The tiles of the boot splash run along the lower edge of the picture, from side to side.
    constexpr float kTrail = 12, kTilesPerSecond = 44;
    const float unit = renderer_.tile_unit(6);
    const int tiles = static_cast<int>(std::ceil(vw / (6 * unit))) + 1;
    renderer_.draw_tiles(-2 * unit, art_h + 5 * unit, tiles, unit,
                         std::fmod(seconds * kTilesPerSecond, tiles + kTrail), kTrail, sc);

    const char* status = "Loading";
    const float status_w = fonts_.measure_width(FontWeight::Display, 40, status);
    fonts_.draw_text(renderer_, FontWeight::Display, 40, status, vw - margin, kHintY, sc.fg, TextAlign::Right);
    const float hints_end = vw - margin - status_w - 40;
    float x = margin;
    if (loading_.game_menu) {
        x = draw_hints({{loading_.menu_button ? "M" : "SELECT + A", "Game Menu"}}, x, kHintY, 40, hints_end - x);
    }
    if (loading_.quit_hint) draw_hints({{"SELECT + START", "Quit"}}, x, kHintY, 40, hints_end - x);

    if (open < 1.0f) {
        // The list leaves to the left with its dither edge, and the description box leaves downward.
        render_game_panels(open);
        if (vw >= kWideMin) render_list_hints(-open * geom.edge_right);
    } else {
        fonts_.draw_text(renderer_, FontWeight::Display, loading_title_px(g.title), g.title, margin, kTitleY,
                         sc.bright_fg, TextAlign::Left, room);
    }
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

void RomakaseUi::render_access_page(float panel_x, float panel_w) {
    const Scheme& sc = scheme();
    fonts_.draw_text(renderer_, FontWeight::Bold, 32, "Remote access",
                     panel_x + 36.0f, 44.0f, sc.bright_fg, TextAlign::Left);
    renderer_.draw_rect(panel_x + 2, kHeaderH, panel_w - 2, 2, sc.muted);

    std::string status;
    {
        std::lock_guard<std::mutex> lock(async_mutex_);
        status = async_status_;
    }
    const bool ssh = system_enabled("ssh.enabled");
    const char* home = std::getenv("HOME");
    std::error_code ec;
    const auto keys = fs::file_size(fs::path(home ? home : "/") / ".ssh/authorized_keys", ec);
    const bool ssh_login = has_password_ || (!ec && keys > 0);
    const struct { const char* label; std::string value; } rows[] = {
        {"Password", has_password_ ? "set >" : "not set >"},
        {"SSH", !ssh ? "off" : ssh_login ? "on" : "needs a password"},
        {"Web Drop", system_enabled("webdrop.enabled") ? "on" : "off"},
    };

    float y = 104.0f;
    const float row_h = 54.0f;
    for (int i = 0; i < 3; ++i) {
        const bool focused = i == access_cursor_;
        if (focused) draw_menu_focus(panel_x, y, panel_w, row_h);
        const float cy = y + row_h * 0.5f;
        fonts_.draw_text(renderer_, focused ? FontWeight::Bold : FontWeight::Regular, 25, rows[i].label,
                         panel_x + 36.0f, cy, focused ? sc.bright_fg : sc.fg, TextAlign::Left);
        fonts_.draw_text(renderer_, FontWeight::Medium, 24, rows[i].value,
                         panel_x + panel_w - 36.0f, cy, focused ? sc.bright_fg : sc.fg, TextAlign::Right);
        y += row_h;
    }
    y += 20.0f;
    renderer_.draw_rect(panel_x + 36, y, panel_w - 72, 2, sc.muted);

    const auto line = [&](const std::string& text, FontWeight weight, const Color& color, float step) {
        y += step;
        fonts_.draw_text(renderer_, weight, 24, text, panel_x + 36.0f, y, color, TextAlign::Left, panel_w - 72.0f);
    };
    if (!status.empty()) {
        line(status, FontWeight::Medium, sc.bright_fg, 44);
        return;
    }
    const std::string host = lan_ip_.empty() ? mdns_host_ : lan_ip_;
    if (!webdrop_code_.empty()) {
        line("Web Drop: copy games with a browser", FontWeight::Regular, sc.fg, 44);
        line(webdrop_url(), FontWeight::Bold, sc.bright_fg, 40);
        line("Login code " + webdrop_code_ + (has_password_ ? ", or the password" : ""), FontWeight::Medium, sc.bright_fg, 40);
        y += 20.0f;
    }
    if (ssh && ssh_login) {
        line("SSH: use a terminal", FontWeight::Regular, sc.fg, 44);
        line("ssh romakase@" + host, FontWeight::Bold, sc.bright_fg, 40);
        y += 20.0f;
    }
    if (!has_password_) line("One password opens SSH, sudo and Web Drop.", FontWeight::Regular, sc.fg, 44);
}

void RomakaseUi::render_developer_page(float panel_x, float panel_w) {
    const Scheme& sc = scheme();
    const float x = panel_x + 36.0f, right = panel_x + panel_w - 36.0f, row_h = 54.0f;
    fonts_.draw_text(renderer_, FontWeight::Bold, 32, "Developer mode", x, 44.0f, sc.bright_fg, TextAlign::Left);
    renderer_.draw_rect(panel_x + 2, kHeaderH, panel_w - 2, 2, sc.muted);

    float y = 104.0f;
    draw_menu_focus(panel_x, y, panel_w, row_h);
    fonts_.draw_text(renderer_, FontWeight::Bold, 25, "No sleep", x, y + row_h * 0.5f, sc.bright_fg, TextAlign::Left);
    fonts_.draw_text(renderer_, FontWeight::Medium, 24, no_sleep() ? "on" : "off", right, y + row_h * 0.5f, sc.bright_fg,
                     TextAlign::Right);
    y += row_h + 20.0f;
    renderer_.draw_rect(x, y, right - x, 2, sc.muted);
    y += 4.0f;
    for (const char* text : {"Wi-Fi does not save power, so SSH answers faster. The picture does not become dark, and a closed lid does not stop the device.",
                             "The battery is empty sooner."}) {
        y += 12.0f;
        for (const auto& line : fonts_.wrap(FontWeight::Regular, 24, text, right - x, 6)) {
            y += 34.0f + 8.0f * fonts_.readability_boost();
            fonts_.draw_text(renderer_, FontWeight::Regular, 24, line, x, y, sc.fg, TextAlign::Left, right - x);
        }
    }
}

void RomakaseUi::render_kids_page(float panel_x, float panel_w) {
    const Scheme& sc = scheme();
    fonts_.draw_text(renderer_, FontWeight::Bold, 32, "Kids mode",
                     panel_x + 36.0f, 44.0f, sc.bright_fg, TextAlign::Left);
    renderer_.draw_rect(panel_x + 2, kHeaderH, panel_w - 2, 2, sc.muted);

    const int count = count_kids_games();
    const struct { const char* label; std::string value; } rows[] = {
        {"Kids mode", kids_mode_ ? "on" : "off"},
        {"Games for kids", std::to_string(count) + (count == 1 ? " game >" : " games >")},
        {"Time each day", kids_minutes_ == 0 ? "< no limit >" : "< " + std::to_string(kids_minutes_) + " min >"},
        {"PIN", conf_.get("kids", "", "pin").empty() ? "not set >" : "set >"},
    };
    float y = 104.0f;
    const float row_h = 54.0f, left = panel_x + 36.0f, width = panel_w - 72.0f;
    for (int i = 0; i < 4; ++i) {
        const bool focused = i == kids_cursor_;
        if (focused) draw_menu_focus(panel_x, y, panel_w, row_h);
        const float cy = y + row_h * 0.5f;
        fonts_.draw_text(renderer_, focused ? FontWeight::Bold : FontWeight::Regular, 25, rows[i].label,
                         left, cy, focused ? sc.bright_fg : sc.fg);
        fonts_.draw_text(renderer_, FontWeight::Medium, 24, rows[i].value,
                         left + width, cy, focused ? sc.bright_fg : sc.fg, TextAlign::Right);
        y += row_h;
    }
    y += 20.0f;
    renderer_.draw_rect(left, y, width, 2, sc.muted);
    y += 4.0f;
    std::vector<std::string> texts = {"The launcher shows only the games that you pick.",
                                      "Wi-Fi, uploads, remote access and updates are not in the settings.",
                                      "The PIN opens this page again."};
    if (kids_minutes_ > 0) {
        const bool today = local_day() <= state_.kids_day;
        const auto played = today ? state_.kids_seconds / 60 : 0, limit = kids_minutes_ + (today ? state_.kids_extra / 60 : 0);
        texts.push_back("Played today: " + std::to_string(played) + " of " + std::to_string(limit) +
                        " minutes. When the time is over, the game saves and closes. The PIN then adds " +
                        count_minutes(kMoreMinutes) + ".");
    }
    for (const auto& text : texts) {
        for (const auto& line : fonts_.wrap(FontWeight::Regular, 24, text, width, 5)) {
            y += 40.0f;
            fonts_.draw_text(renderer_, FontWeight::Regular, 24, line, left, y, sc.fg);
        }
        y += 14.0f;
    }
}

void RomakaseUi::render_kids_games_page(float panel_x, float panel_w) {
    const Scheme& sc = scheme();
    const float left = panel_x + 36.0f, right = panel_x + panel_w - 36.0f;
    size_t total = 0;
    for (const auto& lib : kids_library_) total += lib.games.size();
    fonts_.draw_text(renderer_, FontWeight::Bold, 32, "Games for kids", left, 44.0f, sc.bright_fg);
    fonts_.draw_text(renderer_, FontWeight::Medium, 24, std::to_string(count_kids_games()) + " of " + std::to_string(total),
                     right, 44.0f, sc.fg, TextAlign::Right);
    renderer_.draw_rect(panel_x + 2, kHeaderH, panel_w - 2, 2, sc.muted);
    if (kids_picks_.empty()) {
        fonts_.draw_text(renderer_, FontWeight::Regular, 24, "No games yet", left, 130, sc.fg);
        return;
    }

    constexpr float kTop = 104.0f, kRowH = 50.0f, kBox = 24.0f;
    const int n = static_cast<int>(kids_picks_.size());
    const int visible = std::min(n, static_cast<int>((kFooterY - kTop - 8.0f) / kRowH));
    const int first = std::clamp(kids_pick_ - visible / 2, 0, n - visible);
    for (int i = first; i < first + visible; ++i) {
        const KidsPick pick = kids_picks_[static_cast<size_t>(i)];
        const auto& lib = kids_library_[static_cast<size_t>(pick.sys)];
        const bool focused = i == kids_pick_;
        const float y = kTop + (i - first) * kRowH, cy = y + kRowH * 0.5f;
        if (focused) draw_menu_focus(panel_x, y, panel_w, kRowH);
        if (pick.game < 0) {
            const auto picked = std::count_if(lib.games.begin(), lib.games.end(), [](const GameEntry& g) { return g.kids; });
            const std::string info = std::to_string(picked) + " of " + std::to_string(lib.games.size());
            const float info_w = fonts_.measure_width(FontWeight::Medium, 23, info);
            fonts_.draw_text(renderer_, FontWeight::Bold, 25, lib.def.name, left, cy, sc.bright_fg, TextAlign::Left,
                             right - left - info_w - 24.0f);
            fonts_.draw_text(renderer_, FontWeight::Medium, 23, info, right, cy, focused ? sc.bright_fg : sc.fg,
                             TextAlign::Right);
            continue;
        }
        const auto& g = lib.games[static_cast<size_t>(pick.game)];
        const Color ink = g.kids || focused ? sc.bright_fg : sc.fg;
        renderer_.draw_rect_outline(left + 8.0f, cy - kBox * 0.5f, kBox, kBox, 3.0f, ink);
        if (g.kids) renderer_.draw_rect(left + 14.0f, cy - kBox * 0.5f + 6.0f, kBox - 12.0f, kBox - 12.0f, sc.accent);
        fonts_.draw_text(renderer_, focused ? FontWeight::Bold : FontWeight::Regular, 25, g.title, left + 52.0f, cy, ink,
                         TextAlign::Left, right - left - 52.0f);
    }
}

void RomakaseUi::render_pin_overlay() {
    const Scheme& sc = scheme();
    const bool create = pin_purpose_ == PinPurpose::Create;
    constexpr float kW = 520.0f, kH = 560.0f, kPad = 32.0f, kGap = 10.0f, kKeyH = 76.0f;
    const float bx = (renderer_.vw() - kW) * 0.5f, by = (kFooterY - kH) * 0.5f;
    renderer_.draw_rect(bx, by, kW, kH, sc.bg);
    renderer_.draw_rect_outline(bx, by, kW, kH, 2.0f, sc.accent);
    const std::string title = create ? "Choose a PIN" : pin_purpose_ == PinPurpose::MoreTime
        ? "PIN: +" + count_minutes(kMoreMinutes) : "PIN of the parent";
    fonts_.draw_text(renderer_, FontWeight::Bold, 28, title,
                     bx + kW * 0.5f, by + 42.0f, sc.bright_fg, TextAlign::Center, kW - 2 * kPad);

    // A new PIN stays visible, because nobody can check stars.
    const Color well = mix(sc.bg, Color{0, 0, 0, 1}, 0.25f);
    const float key_w = (kW - 2 * kPad - 2 * kGap) / 3.0f;
    const float cell = (kW - 2 * kPad - 3 * kGap) / kPinDigits;
    for (size_t i = 0; i < kPinDigits; ++i) {
        const float x = bx + kPad + static_cast<float>(i) * (cell + kGap), y = by + 80.0f;
        renderer_.draw_rect(x, y, cell, 72.0f, well);
        renderer_.draw_rect_outline(x, y, cell, 72.0f, i == pin_.size() ? 3.0f : 2.0f, i == pin_.size() ? sc.accent : sc.muted);
        if (i >= pin_.size()) continue;
        if (create) {
            fonts_.draw_text(renderer_, FontWeight::Bold, 40, std::string(1, pin_[i]), x + cell * 0.5f, y + 36.0f,
                             sc.bright_fg, TextAlign::Center);
        } else {
            renderer_.draw_rect(x + cell * 0.5f - 10.0f, y + 26.0f, 20.0f, 20.0f, sc.bright_fg);
        }
    }
    for (int r = 0; r < 4; ++r) {
        for (int c = 0; c < 3; ++c) {
            const bool on = r == pin_row_ && c == pin_col_;
            const bool ready = r < 3 || c < 2 || pin_.size() == kPinDigits;
            const float x = bx + kPad + c * (key_w + kGap), y = by + 176.0f + r * (kKeyH + kGap);
            renderer_.draw_rect(x, y, key_w, kKeyH, on ? sc.accent : sc.selection);
            fonts_.draw_text(renderer_, FontWeight::Bold, r == 3 && c != 1 ? 24.0f : 30.0f, kPinKeys[r][c], x + key_w * 0.5f,
                             y + kKeyH * 0.5f, on ? sc.bg : ready ? sc.bright_fg : sc.dark_fg, TextAlign::Center);
        }
    }
}

void RomakaseUi::render_welcome() {
    const Scheme& sc = scheme();
    const float vw = renderer_.vw(), margin = screen_margin(vw), room = vw - 2 * margin;
    const bool wide = vw >= kWideMin;
    const float art_h = wide ? 500.0f : 400.0f;
    const int step = static_cast<int>(welcome_step_);
    draw_cover(renderer_, textures_.get_async(scene_path("sushi-bar"), true, true), 0, 0, vw, art_h, 0.46f, {1, 1, 1, 1});

    // The tiles of the boot splash fill up with each step.
    const float unit = renderer_.tile_unit(6);
    const int tiles = static_cast<int>(std::ceil(vw / (6 * unit))) + 1;
    renderer_.draw_tiles(-2 * unit, art_h + 5 * unit, tiles, unit, tiles * (step + 1.0f) / kWelcomeSteps, 2.0f * tiles, sc);

    const Color ink = sc.bright_fg.with_alpha(meta_alpha_), soft = sc.fg.with_alpha(meta_alpha_);
    const std::string page = std::to_string(step + 1) + " / " + std::to_string(kWelcomeSteps);
    const float page_w = fonts_.measure_width(FontWeight::Display, 44, page);
    static constexpr const char* kTitles[kWelcomeSteps] = {"Welcome", "Pick your colours", "Add your games", "Who plays here?"};
    const float title_y = art_h + 116.0f, title_room = room - page_w - 40.0f;
    fonts_.draw_text(renderer_, FontWeight::Display, fonts_.fit_display(135, 54, kTitles[step], title_room), kTitles[step],
                     margin, title_y, ink, TextAlign::Left, title_room);
    fonts_.draw_text(renderer_, FontWeight::Display, 44, page, vw - margin, title_y, sc.fg, TextAlign::Right);

    const float body = fonts_.actual_size(FontWeight::Display, 44), line_h = body * 1.1f;
    float y = title_y + 100.0f;
    const auto write = [&](const std::string& text, int max_lines) {
        for (const auto& line : fonts_.wrap(FontWeight::Display, 44, text, room, max_lines)) {
            fonts_.draw_text(renderer_, FontWeight::Display, 44, line, margin, y, soft);
            y += line_h;
        }
    };

    if (welcome_step_ == WelcomeStep::Buttons) {
        const bool pad = controller_count_ > 0;
        const float row = body * 1.5f + 28.0f;
        y += 16.0f;
        draw_hints({{pad ? "A" : "ENTER", "Open and play"}, {pad ? "B" : "BACKSPACE", "Go back"}}, margin, y, 44, room);
        draw_hints({{pad ? "START" : "ESC", "Settings"}, {pad ? "SELECT + START" : "RIGHT SHIFT + ENTER", "Leave a game"}},
                   margin, y + row, 44, room);
    } else if (welcome_step_ == WelcomeStep::Colours) {
        const auto& schemes = all_schemes();
        const float pitch = room / schemes.size(), cy = y + 60.0f;
        for (size_t i = 0; i < schemes.size(); ++i) {
            const bool on = static_cast<int>(i) == scheme_idx_;
            const float h = on ? 150.0f : 110.0f, w = pitch - 40.0f;
            const float cx = margin + (static_cast<float>(i) + 0.5f) * pitch;
            if (on) draw_card_ring(renderer_, cx, cy, w, h, 0.8f, sc);
            renderer_.draw_parallelogram(0, 0, 0, cx, cy, w, h, 0, 0, 1, 1, 1, 8.0f, schemes[i].accent, schemes[i].bg);
        }
        y = cy + 146.0f;
        const float name_w = fonts_.measure_width(FontWeight::Display, 66, sc.label);
        draw_icon(renderer_, kArrowLeft, margin, y, 40, sc.accent);
        fonts_.draw_text(renderer_, FontWeight::Display, 66, sc.label, margin + 64.0f, y, ink);
        draw_icon(renderer_, kArrow, margin + 64.0f + name_w + 24.0f, y, 40, sc.accent);
    } else if (welcome_step_ == WelcomeStep::Games) {
        if (webdrop_qr_.size > 0 && !lan_ip_.empty()) {
            const float box = art_h - 40.0f;
            render_qr_box(webdrop_qr_, vw - margin - box * 0.5f, art_h * 0.5f, box);
            write("Scan the code with a phone, or open " + webdrop_url() + " and type " + webdrop_code_ + ".", 3);
        } else {
            write("Connect to Wi-Fi, then copy games from a phone or a computer.", 3);
        }
        write("To do this later, open Settings.", 2);
    } else {
        const float row = std::max(84.0f, fonts_.actual_size(FontWeight::Display, 66) * 1.2f);
        const char* names[] = {"Everyone", "Kids"};
        for (int i = 0; i < 2; ++i) {
            const bool on = welcome_kids_ == (i == 1);
            fonts_.draw_text(renderer_, FontWeight::Display, on ? 66 : 54, names[i], margin + 62.0f, y + i * row, on ? ink : soft);
            if (on) draw_icon(renderer_, kArrow, margin, y + i * row, 40, sc.accent);
        }
        y += 2 * row;
        write(welcome_kids_ ? "Only the games that you pick. A PIN protects the settings." : "All games and all settings.", 2);
    }
}

void RomakaseUi::render_update_page(float panel_x, float panel_w) {
    using State = SystemUpdate::State;
    const Scheme& sc = scheme();
    const SystemUpdate& up = system_update_;
    fonts_.draw_text(renderer_, FontWeight::Bold, 32, "System update",
                     panel_x + 36.0f, 44.0f, sc.bright_fg, TextAlign::Left);
    renderer_.draw_rect(panel_x + 2, kHeaderH, panel_w - 2, 2, sc.muted);

    std::string label = "Check for updates", value, text;
    switch (up.state) {
        case State::Unknown: break;
        case State::Checking:
            value = "please wait";
            break;
        case State::Current:
            value = "up to date";
            text = "This is the newest version.";
            break;
        case State::Available:
            label = "Install " + up.version;
            value = std::to_string((up.size + 999999) / 1000000) + " MB";
            text = "A new version is ready. Your games, saves and settings stay.";
            break;
        case State::Installing:
            label = "Install " + up.version;
            value = up.step == "copy" ? "copy" : up.step == "check" ? "check" : "download";
            text = "You can play while the update installs. Do not turn off the device.";
            break;
        case State::Restart:
            label = "Restart now";
            text = "Restart to use " + up.version + ".";
            break;
        case State::Failed:
            label = "Try again";
            text = up.error;
            break;
    }

    float y = 104.0f;
    const float row_h = 54.0f, left = panel_x + 36.0f, right = panel_x + panel_w - 36.0f;
    const auto row = [&](int index, const std::string& name, const std::string& info) {
        const bool focused = index == update_cursor_;
        const auto weight = focused ? FontWeight::Bold : FontWeight::Regular;
        if (focused) draw_menu_focus(panel_x, y, panel_w, row_h);
        const float cy = y + row_h * 0.5f, info_w = fonts_.measure_width(FontWeight::Medium, 24, info);
        fonts_.draw_text(renderer_, weight, 25, name, left, cy, focused ? sc.bright_fg : sc.fg, TextAlign::Left,
                         right - left - info_w - 24.0f);
        fonts_.draw_text(renderer_, FontWeight::Medium, 24, info, right, cy, focused ? sc.bright_fg : sc.fg, TextAlign::Right);
        y += row_h;
    };
    row(0, label, value);
    if (!previous_version_.empty()) {
        row(1, "Go back to " + previous_version_, confirm_armed_ && update_cursor_ == 1 ? "press A to confirm" : "");
    }
    y += 20.0f;
    renderer_.draw_rect(left, y, right - left, 2, sc.muted);

    const auto line = [&](const std::string& s, FontWeight weight, const Color& color) {
        y += 40.0f;
        fonts_.draw_text(renderer_, weight, 24, s, left, y, color, TextAlign::Left, right - left);
    };
    y += 4.0f;
    line("Current version: " + running_version_, FontWeight::Regular, sc.fg);
    if (up.state == State::Available) line("New version: " + up.version + ", " + up.date, FontWeight::Regular, sc.fg);
    y += 20.0f;

    if (up.state == State::Installing) {
        // Three steps of the same length make one bar.
        const int step = up.step == "copy" ? 1 : up.step == "check" ? 2 : 0;
        const float done = (step + up.percent * 0.01f) / 3.0f;
        y += 32.0f;
        renderer_.draw_rect(left, y, right - left, 14.0f, sc.selection);
        renderer_.draw_rect(left, y, (right - left) * done, 14.0f, sc.accent);
        y += 14.0f;
        line("Step " + std::to_string(step + 1) + " of 3: " + std::to_string(up.percent) + "%", FontWeight::Medium, sc.bright_fg);
        y += 12.0f;
    }
    for (const auto& part : fonts_.wrap(FontWeight::Medium, 24, text, right - left, 6)) line(part, FontWeight::Medium, sc.bright_fg);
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
    typing_ = false;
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
                if (out_launch && n > 0 && !play_time_over(now_sec)) {
                    const SearchHit hit = search_hits_[static_cast<size_t>(search_cursor_)];
                    search_open_ = false;
                    search_in_results_ = false;
                    launch_game(hit.sys_idx, hit.game_idx, *out_launch);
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
                if (search_query_.size() < kSearchMaxText) {
                    search_query_.push_back(kSearchKeys[search_row_][search_col_]);
                    rebuild_search_results();
                }
                audio_.play_sfx(SfxKind::Move);
            } else {
                if (search_col_ == 0) {
                    if (search_query_.size() < kSearchMaxText && !search_query_.empty() && search_query_.back() != ' ') {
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

    const bool wifi = osk_purpose_ == OskPurpose::Wifi;
    const bool create = osk_purpose_ == OskPurpose::NewPassword;
    const bool name = osk_purpose_ == OskPurpose::ProfileName;
    const std::string title = wifi ? "PASSWORD FOR " + osk_ssid_
                            : name ? "NAME OF THE PROFILE"
                            : create ? "NEW PASSWORD, " + std::to_string(kMinPassword) + " CHARACTERS OR MORE"
                                     : "CURRENT PASSWORD";
    fonts_.draw_text(renderer_, FontWeight::Bold, 22.0f, title,
                     bx + 28.0f, by + 34.0f, sc.bright_fg, TextAlign::Left, box_w - 56.0f);

    Color well = mix(sc.bg, Color{0, 0, 0, 1}, 0.25f);
    renderer_.draw_rect(bx + 28.0f, by + 62.0f, box_w - 56.0f, 52.0f, well);
    renderer_.draw_rect_outline(bx + 28.0f, by + 62.0f, box_w - 56.0f, 52.0f, 1.0f, sc.muted);
    // A new password stays visible, because nobody can check stars. Long text shows its end.
    const std::string shown = create || name ? osk_text_ : std::string(osk_text_.size(), '*');
    const size_t room = static_cast<size_t>((box_w - 88.0f) / fonts_.measure_width(FontWeight::Medium, 24.0f, "0")) - 1;
    fonts_.draw_text(renderer_, FontWeight::Medium, 24.0f, shown.substr(shown.size() - std::min(shown.size(), room)) + "_",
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
        const char* label = c != 3 ? kOskActionLabels[c] : wifi ? "CONNECT" : create || name ? "SAVE" : "NEXT";
        fonts_.draw_text(renderer_, FontWeight::Bold, 19.0f, label,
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

    const auto behind_osk = [&](OskPurpose purpose) { return menu_page_ == MenuPage::Osk && osk_purpose_ == purpose; };
    if (menu_page_ == MenuPage::Wifi || behind_osk(OskPurpose::Wifi)) {
        render_wifi_page(panel_x, panel_w);
    } else if (menu_page_ == MenuPage::Profiles || behind_osk(OskPurpose::ProfileName)) {
        render_profiles_page(panel_x, panel_w);
    } else if (menu_page_ == MenuPage::Access || menu_page_ == MenuPage::Osk) {
        render_access_page(panel_x, panel_w);
    } else if (menu_page_ == MenuPage::Kids || (menu_page_ == MenuPage::Pin && pin_purpose_ == PinPurpose::Create)) {
        render_kids_page(panel_x, panel_w);
    } else if (menu_page_ == MenuPage::KidsGames) {
        render_kids_games_page(panel_x, panel_w);
    } else if (menu_page_ == MenuPage::Developer) {
        render_developer_page(panel_x, panel_w);
    } else if (menu_page_ == MenuPage::Update) {
        render_update_page(panel_x, panel_w);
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

            if (kind == MenuRowKind::Scope || (i == 2 && kind <= MenuRowKind::ShowFps) ||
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
                bool cyclable = kind < MenuRowKind::Wifi;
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

    if (menu_page_ == MenuPage::Osk || menu_page_ == MenuPage::WebDropQr || menu_page_ == MenuPage::PadQr ||
        menu_page_ == MenuPage::Pin)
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
