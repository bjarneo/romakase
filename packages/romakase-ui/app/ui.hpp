#pragma once

#include "audio.hpp"
#include "config.hpp"
#include "font.hpp"
#include "gl_renderer.hpp"
#include "image.hpp"
#include "input.hpp"
#include "library.hpp"
#include "types.hpp"

#include <string>
#include <vector>

namespace rk {

enum class ViewMode {
    System,
    Gamelist,
};

struct LaunchRequest {
    std::string system_id;
    std::string rom_path;
    std::string rom_filename;
};

class RomakaseUi {
public:
    RomakaseUi(Paths paths, GlRenderer& renderer, FontManager& fonts,
               TextureCache& textures, AudioPlayer& audio);

    void init(const std::string& initial_scheme_override, ViewMode initial_view);
    void rescan_library();
    void preload_visible_sync();

    // Processes user actions and advances animations.
    // Sets out_launch if a game should be launched, returns false if UI should quit.
    bool update(double now_sec, double dt_sec, const std::vector<Action>& actions,
                bool had_activity, int controller_count, LaunchRequest* out_launch);

    void on_game_returned(const LaunchRequest& req);
    void render(double now_sec);

    bool is_animating() const;
    bool is_screensaver_active() const { return screensaver_dim_ > 0.01f; }
    bool is_music_enabled() const { return music_enabled_; }
    const Scheme& active_scheme() const { return scheme(); }
    void open_menu_for_screenshot() { open_menu(); }

private:
    enum class MenuScope { Global, System, Game };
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
        Rescan,
        Reboot,
        Poweroff,
        Quit,
    };

    const Scheme& scheme() const;
    std::string scene_path(const std::string& scene_name) const;
    std::string logo_path(const std::string& logo_name) const;

    const std::vector<int>& visible_game_indices() const;
    void rebuild_game_filter();
    void select_system(int new_index, int delta_hint);
    void select_game(int new_pos, int delta_hint);

    void open_menu();
    void close_menu();
    void build_menu_rows();
    std::string current_scope_name() const;
    std::string current_scope_game() const;
    void cycle_menu_value(MenuRowKind kind, int dir);
    std::string menu_row_label(MenuRowKind kind) const;
    std::string menu_row_value(MenuRowKind kind) const;

    void render_top_bar(double now_sec);
    void render_bottom_bar();
    void render_empty_state();
    void render_system_view();
    void render_gamelist_view();
    void render_menu_overlay();
    void render_toast(double now_sec);

    float draw_hint_pill(float x, float y, const std::string& cap, const std::string& label);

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
    ViewMode view_ = ViewMode::System;

    bool favorites_only_ = false;
    std::vector<int> filtered_games_;
    int selected_filtered_pos_ = 0;

    // Animation state
    float sys_anim_ = 0.0f;
    float game_anim_ = 0.0f;
    float meta_alpha_ = 1.0f;
    float menu_anim_ = 0.0f;
    bool menu_open_ = false;
    std::vector<MenuRowKind> menu_rows_;
    int menu_cursor_ = 0;
    MenuScope menu_scope_ = MenuScope::Global;
    int volume_pct_ = -1;
    MenuRowKind confirm_kind_ = MenuRowKind::Scheme;
    bool confirm_armed_ = false;

    int controller_count_ = 0;
    double last_activity_ = 0.0;
    float screensaver_dim_ = 0.0f;

    std::string toast_text_;
    double toast_until_ = 0.0;
};

} // namespace rk
