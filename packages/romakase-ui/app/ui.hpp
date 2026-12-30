#pragma once

#include "audio.hpp"
#include "community.hpp"
#include "config.hpp"
#include "font.hpp"
#include "gl_renderer.hpp"
#include "image.hpp"
#include "input.hpp"
#include "library.hpp"
#include "net_bt.hpp"
#include "qr.hpp"
#include "system_update.hpp"
#include "types.hpp"
#include "ui_parts.hpp"
#include "volume_osd.hpp"

#include <atomic>
#include <ctime>
#include <functional>
#include <mutex>
#include <optional>
#include <string>
#include <thread>
#include <vector>

namespace rk {

// The home screen shows the systems and the games of the selected system.
enum class ViewMode {
    System,   // no game is selected, so the screen shows the system
    Gamelist, // a game is selected. Continue Playing always has one.
};

struct LaunchRequest {
    std::string system_id;
    std::string rom_path;
    std::string rom_filename;
    bool from_search = false;
};

// The canvas is 1080 units high. TVs and monitors use the wide layout. 4:3, 3:2 and 1:1 screens use the compact one.
inline constexpr float kWideMin = 1660.0f;

inline constexpr int kMoreMinutes = 30;  // the play time that the PIN adds
std::string local_day();                 // the date in the time zone of the device, as 2026-12-24
std::string count_minutes(int minutes);
std::string format_clock_time(const std::tm& tm, bool use_12h);
std::string format_timezone_label(const std::string& zone_id);
std::string format_utc_offset(int offset_seconds);
std::optional<int> timezone_utc_offset(const std::string& zoneinfo_dir, const std::string& zone_id, std::time_t now);

class RomakaseUi {
public:
    RomakaseUi(Paths paths, GlRenderer& renderer, FontManager& fonts,
               TextureCache& textures, AudioPlayer& audio);
    ~RomakaseUi();

    void load_settings(const std::string& initial_scheme_override);
    void init_library(ViewMode initial_view);
    // The introduction runs one time. Kids mode never shows it, because it opens the Wi-Fi settings.
    void open_welcome(bool only_once = true);
    // The question at each start: which person plays? `always` ignores the setting.
    void open_picker(bool always = false);
    void rescan_library();
    void preload_visible_sync();

    bool update(double now_sec, double dt_sec, const std::vector<Action>& actions,
                bool had_activity, int controller_count, LaunchRequest* out_launch,
                const std::string& typed = {});

    // The home screen opens into the loading screen. The list moves away from the picture.
    static constexpr float kLoadingOpen = 0.36f; // seconds
    void begin_loading(const LaunchRequest& req); // right after the request, while the game is selected
    void render_loading(float seconds);
    // `failed` is true when the game ended before it drew a picture.
    void on_game_returned(const LaunchRequest& req, bool failed);
    void flush_state();
    bool no_sleep() const; // the developer mode
    void render(double now_sec);

    bool is_animating() const;
    // True while a text field is open. The keyboard then types.
    bool wants_text() const {
        return search_open_ || (menu_open_ && (menu_page_ == MenuPage::Osk || menu_page_ == MenuPage::Pin));
    }
    bool is_screensaver_active() const { return screensaver_dim_ > 0.01f; }
    bool is_music_enabled() const { return music_enabled_; }
    bool is_clock_12h() const { return clock_12h_; }
    const std::string& timezone() const { return timezone_; }
    const Scheme& active_scheme() const { return scheme(); }
    const std::string& profile() const { return profile_; }
    void open_menu_for_screenshot() { open_menu(); }
    // The play time that is left today. Empty without a limit.
    std::optional<int> kids_seconds_left() const;
    void add_kids_seconds(int seconds);
    void open_kids_for_screenshot() { open_menu(); open_kids(); }
    void open_community_for_screenshot(); // blocks until the list and the covers are there

private:
    enum class MenuScope { Global, System, Game };
    enum class MenuPage { Main, Wifi, Osk, Bluetooth, WebDropQr, PadQr, Access, Profiles, Kids, KidsGames, Pin, Update, Developer, Timezone };
    enum class OskPurpose { Wifi, CurrentPassword, NewPassword, ProfileName };
    enum class AccessRow { Password, Ssh, WebDrop };
    enum class KidsRow { Mode, Games, Time, Pin };
    enum class PinPurpose { Unlock, Create, MoreTime, Profiles, Picker };
    enum class Picker { None, Profile, Avatar }; // a full screen in front of the home screen
    enum class WelcomeStep { Buttons, Colours, Games, Players };
    enum class MenuRowKind {
        Scheme,
        Music,
        Scope,
        Shader,
        Scaling,
        Aspect,
        Runahead,
        Rewind,
        Autosave,
        ShowFps,
        Volume,
        ClockFormat,
        Wifi,
        Bluetooth,
        Community,
        WebDropQr,
        PadQr,
        Access,
        Profiles,
        Kids,
        Update,
        Developer,
        Timezone,
        Rescan,
        Reboot,
        Poweroff,
        Quit,
    };

    // The groups of the menu stand on the left of a slanted line, and their rows on the right.
    struct MenuGeom {
        bool wide;
        float vw;
        float right; // the left side of the line, at the top of the screen
        float edge(float y) const { return right - y * GlRenderer::SLOPE; }
        float text_x(float y) const { return edge(y) + (wide ? 165.0f : 110.0f); }
        float text_right(float y) const { return vw - (wide ? 72.0f : 50.0f) - (y - 224.0f) * GlRenderer::SLOPE; }
    };

    const Scheme& scheme() const;
    std::string scene_path(const std::string& scene_name) const;
    std::string webdrop_url() const;
    void refresh_qr();
    void refresh_access();
    bool system_enabled(const char* key) const;
    // Reads romakase.conf again, changes one value and saves it. An empty value goes back to the default.
    // Returns false when the file does not save.
    bool save_setting(const std::string& scope, const std::string& game, const std::string& key,
                      const std::string& value);
    bool save_conf();
    std::string inherited_setting(const std::string& key) const;
    bool scope_has_love_games() const;
    void load_update_state();
    void poll_update(double now_sec);
    void start_update_job(std::function<SystemUpdate(std::stop_token)> job);
    void start_update_check();

    void open_community();
    void close_community();
    void poll_community(double now_sec);
    // Returns true when a game must start.
    bool handle_community_action(Action act, double now_sec, LaunchRequest* out_launch);
    void start_community_install(const CommunityGame& game);
    const CommunityGame* selected_community_game() const;
    const CommunityLook* selected_community_look() const;
    void change_community_section(int delta);
    void handle_look_action(Action act, double now_sec);
    void reload_schemes(const std::string& active);
    std::string saved_scheme() const;
    void render_community_view();
    void render_community_confirm();
    void render_community_hints();

    // A setting that each profile has. The first profile uses the plain key, for example ui.scheme.
    std::string profile_setting(const std::string& scope, const std::string& key) const;
    void save_profile_setting(const std::string& scope, const std::string& key, const std::string& value);
    std::string profile_folder(const std::string& id) const;
    std::string profile_name() const;
    std::string state_path() const;
    void load_state();
    void select_last_system();
    void open_profiles();
    void switch_profile(const std::string& id, double now_sec);
    void save_profile_name(std::string name, double now_sec);
    void delete_profile(const std::string& id, double now_sec);
    void handle_profiles_action(Action act, double now_sec);
    void render_profiles_page(const MenuGeom& g);
    bool profile_in_kids_mode(const std::string& id) const;
    bool asks_at_start() const;
    void draw_avatar(int avatar, float cx, float cy, float size);
    // A child needs the PIN for a profile that shows all games. An empty id is a new profile.
    bool profile_needs_pin(const std::string& id) const;
    void choose_profile(double now_sec, bool pin_ok);
    void open_avatars(const std::string& id, Picker back);
    void handle_picker_action(Action act, double now_sec);
    void handle_avatar_action(Action act);
    void render_picker();
    void render_avatars();
    void render_picker_hints();
    std::vector<Hint> profiles_hints() const;

    void rebuild_game_filter();
    void select_system(int new_index, int delta_hint);
    void select_game(int new_pos, int delta_hint);
    // Selects a game of the library and asks main() to start it.
    void launch_game(int sys_idx, int game_idx, LaunchRequest& out);

    void open_search(bool all_systems);
    void close_search();
    void rebuild_search_results();
    bool handle_search_action(Action act, double now_sec, LaunchRequest* out_launch);
    void render_search_overlay();

    void open_menu();
    void close_menu();
    void build_menu_rows();
    const std::vector<MenuRowKind>& menu_rows() const { return menu_groups_[static_cast<size_t>(menu_group_)].rows; }
    bool on_schemes() const { return menu_rows().front() == MenuRowKind::Scheme; }
    void select_menu_group(MenuRowKind kind); // the group that has this row
    std::string current_scope_name() const;
    std::string current_scope_game() const;
    void cycle_menu_value(MenuRowKind kind, int dir);
    std::string menu_row_label(MenuRowKind kind) const;
    std::string menu_row_value(MenuRowKind kind) const;

    void start_wifi_scan();
    void start_wifi_connect(const std::string& ssid, const std::string& pass);
    void start_bt_refresh(bool with_scan);
    void start_bt_toggle(const BtDevice& dev);
    void start_set_password(const std::string& current, const std::string& password);
    void start_apply_settings();
    void handle_menu_action(Action act, double now_sec, bool& out_quit);
    void open_osk(OskPurpose purpose);
    size_t osk_limit() const;
    void close_osk();
    void submit_osk(double now_sec);
    void handle_update_action(Action act, bool& out_quit);
    void handle_osk_action(Action act, double now_sec);
    bool handle_typed(char c, double now_sec, LaunchRequest* out_launch);
    void handle_access_action(Action act);
    void handle_developer_action(Action act);
    bool apply_timezone(const std::string& id);
    void load_timezones();
    void open_timezone();
    void select_timezone(const std::string& id, double now_sec);
    void handle_timezone_action(Action act, double now_sec);
    void leave_page();

    void open_kids();
    void open_kids_games();
    void close_kids_games();
    int count_kids_games() const;
    void toggle_kids_pick();
    void set_kids_mode(bool on, double now_sec);
    void start_kids_day();
    // Returns true when the play time is over. The page for the PIN then opens.
    bool play_time_over(double now_sec);
    void open_pin(PinPurpose purpose);
    void type_pin(char digit, double now_sec);
    void submit_pin(double now_sec);
    void handle_kids_action(Action act, double now_sec);
    void handle_kids_games_action(Action act, double now_sec);
    void handle_pin_action(Action act, double now_sec);

    void close_welcome();
    void handle_welcome_action(Action act);

    void render_hints();

    // The home screen, in ui_home.cpp. `open` runs from 0, the home screen, to 1, the loading screen.
    static constexpr int kListRows = 6; // rows on the screen, and the step of L1 and R1
    const SystemDef& art_system(const SystemLibrary& lib, const GameEntry* game = nullptr) const;
    const GameEntry* selected_game() const; // null while the screen shows the system
    bool has_details() const;               // the text under the picture needs more room than a name
    void deselect_game();
    void toggle_favorite(double now_sec);
    void render_home(float open = 0.0f, float light = 1.0f);
    void render_slices(float open);
    // `slide` is 0 for the large picture, and -1 or 1 for the place of a neighbor.
    void render_art(const Texture& shot, const std::string& scene, float focus_x, float art_h, float open = 0.0f,
                    float light = 1.0f, float slide = 0.0f);
    void render_empty_state();

    // The text beside the picture: the selected item under it, and one row for each item on the right.
    enum class RowMark { None, Heart, Check, Down };
    struct ListRow {
        std::string title;
        RowMark mark = RowMark::None;
        std::string tag;
    };
    struct ListPanels {
        std::string title;
        std::string facts;
        std::string note; // one more line above the description, can be empty
        std::string desc;
        std::string header; // above the list
        int selected = 0;
        int count = 0;
        bool ring = false; // the neighbors of the system are on the screen
        std::function<ListRow(int)> row;
    };
    void draw_list_panels(const ListPanels& list, float open = 0.0f);
    void render_line(float open);
    void draw_rows(const ListPanels& list, float alpha);
    void draw_ring(float alpha);
    void draw_list_hints(const std::vector<Hint>& hints);
    void draw_list_progress(float part);
    float fit_title(float size, const std::string& text, float room);
    float loading_title_px(const std::string& title);

    // The menu, in ui_menu.cpp.
    MenuGeom menu_geom() const;
    void render_menu_overlay();
    void render_menu_groups(const MenuGeom& g);
    void render_menu_rows(const MenuGeom& g);
    void render_scheme_strips(const MenuGeom& g);
    void render_menu_hints();
    // The parts of a page: a title, rows with a value, and notes under them. Each one returns the y of the next part.
    void draw_page_title(const MenuGeom& g, const std::string& title, const std::string& info = {});
    float draw_page_row(const MenuGeom& g, float y, float h, bool focused, const std::string& label,
                        const std::string& value = {}, bool strong = false);
    float draw_page_note(const MenuGeom& g, float y, const std::string& text, bool strong = false, int max_lines = 6);
    void render_wifi_page(const MenuGeom& g);
    void render_bt_page(const MenuGeom& g);
    void render_access_page(const MenuGeom& g);
    void render_developer_page(const MenuGeom& g);
    void render_timezone_page(const MenuGeom& g);
    void render_kids_page(const MenuGeom& g);
    void render_kids_games_page(const MenuGeom& g);
    void render_pin_overlay();
    void render_welcome();
    void render_qr_box(const QrCode& qr, float cx, float cy, float box_size);
    void render_qr_modal();
    void render_update_page(const MenuGeom& g);
    void render_osk_overlay();
    void render_toast(double now_sec);

    // Draw the clock, the battery and the controller count from right to left, down to min_x. Return their left end.
    const std::string& clock_text();
    float draw_status(float right, float y, float min_x, float size, float alpha);

    Paths paths_;
    GlRenderer& renderer_;
    FontManager& fonts_;
    TextureCache& textures_;
    AudioPlayer& audio_;

    RomakaseConf conf_;
    UserState state_;
    InotifyWatcher watcher_;

    std::vector<SystemLibrary> systems_;
    int selected_sys_ = 0;
    int scheme_idx_ = 0;
    bool music_enabled_ = true;
    bool clock_12h_ = false;
    std::string timezone_ = "UTC";
    ViewMode view_ = ViewMode::System;

    bool favorites_only_ = false;
    int favorite_count_ = 0;
    std::vector<int> filtered_games_;
    std::string shown_capture_;
    int selected_filtered_pos_ = 0;

    float sys_anim_ = 0.0f;
    float game_anim_ = 0.0f;
    float details_anim_ = 0.0f;
    float meta_alpha_ = 1.0f;
    float menu_anim_ = 0.0f;
    bool menu_open_ = false;
    MenuPage menu_page_ = MenuPage::Main;
    struct MenuGroup {
        const char* name;
        std::vector<MenuRowKind> rows;
    };
    std::vector<MenuGroup> menu_groups_;
    int menu_group_ = 0;
    int menu_cursor_ = 0;       // the row in the group
    bool menu_in_rows_ = false; // the buttons go to the rows, not to the groups
    float menu_slide_ = 0.0f;   // on a narrow screen, 1 gives the rows and the pages all the room
    float scheme_anim_ = 0.0f;
    MenuScope menu_scope_ = MenuScope::Global;
    int volume_pct_ = -1;
    VolumeOsd volume_osd_;
    std::string lan_ip_;
    std::string mdns_host_ = "romakase.local";
    QrCode webdrop_qr_;
    std::string webdrop_code_; // empty when Web Drop does not run
    QrCode pad_qr_;            // the phone gamepad
    std::string pad_code_;
    bool has_password_ = false;
    double last_access_poll_ = -100.0;
    int access_cursor_ = 0;
    int battery_pct_ = -1;
    bool battery_charging_ = false;
    double last_battery_poll_ = -100.0;
    MenuRowKind confirm_kind_ = MenuRowKind::Scheme;
    bool confirm_armed_ = false;

    std::mutex async_mutex_;
    std::atomic<bool> async_busy_{false};
    std::string async_status_;
    std::string pending_toast_;
    std::optional<std::string> pending_ip_;
    std::vector<WifiNetwork> wifi_nets_;
    int wifi_cursor_ = 0;
    std::vector<BtDevice> bt_devs_;
    int bt_cursor_ = 0;

    SystemUpdate system_update_;
    std::optional<SystemUpdate> pending_update_; // from update_worker_, needs async_mutex_
    std::atomic<bool> update_busy_{false};
    std::string running_version_;
    std::string previous_version_; // empty when there is no previous system
    double last_update_poll_ = -100.0;
    int update_cursor_ = 0;

    struct TimezoneEntry {
        std::string id;
        std::string label;
        mutable std::string offset; // cached UTC offset for tz_offset_time_
    };
    struct TimezoneRegion {
        std::string name;
        std::vector<TimezoneEntry> zones;
    };
    std::vector<TimezoneRegion> tz_regions_;
    int tz_region_ = -1; // -1 shows regions, >= 0 shows cities of tz_regions_[tz_region_]
    int tz_region_cursor_ = 0;
    int tz_city_cursor_ = 0;
    std::time_t tz_offset_time_ = 0;

    std::string profile_ = kMainProfile;
    std::vector<Profile> profiles_;
    int profile_cursor_ = 0;
    Picker picker_ = Picker::None;
    Picker avatar_back_ = Picker::None; // the screen after the choice of an avatar
    std::string avatar_profile_;
    int avatar_cursor_ = 0;
    bool profile_delete_ = false;  // the question before a profile goes away
    std::string profile_renamed_; // the id for the name on the keyboard, empty for a new profile

    bool kids_mode_ = false;  // the lists hold only the games for kids
    bool kids_setup_ = false; // the guide: pick the games, choose a PIN, then kids mode starts
    int kids_cursor_ = 0;
    int kids_minutes_ = 0; // play time for each day, 0 without a limit
    struct KidsPick {
        int sys = 0;
        int game = -1; // -1 is the row of the system, which picks all its games
    };
    std::vector<SystemLibrary> kids_library_; // all games, also those that kids mode hides
    std::vector<KidsPick> kids_picks_;
    int kids_pick_ = 0;
    PinPurpose pin_purpose_ = PinPurpose::Unlock;
    std::string pin_;
    int pin_row_ = 0;
    int pin_col_ = 0;
    int pin_misses_ = 0;
    double pin_blocked_until_ = 0.0;

    bool welcome_open_ = false;
    WelcomeStep welcome_step_ = WelcomeStep::Buttons;
    bool welcome_kids_ = false; // the selected answer on the last screen

    OskPurpose osk_purpose_ = OskPurpose::Wifi;
    std::string osk_ssid_;
    std::string osk_text_;
    std::string current_password_;
    int osk_row_ = 0;
    int osk_col_ = 0;
    bool osk_shift_ = false;
    bool typing_ = false; // the last input for the text field came from the keyboard

    struct SearchHit {
        int sys_idx = 0;
        int game_idx = 0;
    };
    bool search_open_ = false;
    bool search_all_systems_ = true;
    bool search_in_results_ = false;
    std::string search_query_;
    int search_row_ = 1;
    int search_col_ = 0;
    std::vector<SearchHit> search_hits_;
    int search_cursor_ = 0;

    int controller_count_ = 0;
    double last_activity_ = 0.0;
    bool navigated_ = false; // a button since the start or since the change of the profile
    float screensaver_dim_ = 0.0f;

    bool state_dirty_ = false;
    double state_dirty_since_ = 0.0;
    std::int64_t clock_minute_ = -1;
    std::string clock_str_;

    std::string toast_text_;
    double toast_until_ = 0.0;

    struct Community {
        bool open = false;
        bool loading = false;
        CommunityList list;
        enum class Section { Games, Schemes, Shaders } section = Section::Games;
        int selected = 0;
        enum class Confirm { None, Install, Remove } confirm = Confirm::None;
        QrCode qr; // the page of the game on GitHub, for the question
        std::string shown_cover;
    } community_;
    std::optional<CommunityList> pending_community_; // from community_worker_, needs async_mutex_
    // The install continues when the page closes or a game runs.
    std::optional<CommunityGame> installing_;
    std::optional<std::string> pending_install_; // the result, needs async_mutex_
    std::string library_note_;                   // replaces the next "library updated"

    struct Loading {
        bool from_search = false;
        bool game_menu = false; // LÖVE and b2d games have no Game Menu
        bool quit_hint = false;
        bool menu_button = false; // the M button of the H700 handhelds
    } loading_;

    // Join the worker before the data it updates goes out of scope.
    std::jthread device_worker_;
    std::jthread update_worker_;
    std::jthread community_worker_;
    std::jthread install_worker_;
};

} // namespace rk
