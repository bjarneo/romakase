#pragma once

#include "config.hpp"
#include "configgen.hpp"
#include "core_states.hpp"
#include "font.hpp"
#include "gl_renderer.hpp"
#include "input.hpp"
#include "libretro_core.hpp"
#include "types.hpp"

#include <set>
#include <string>
#include <vector>

namespace rk {

struct PauseMenuResult {
    bool resume = false;
    bool quit_game = false;
    bool save_state = false;
    bool load_state = false;
    bool screenshot = false;
    bool restart_game = false;
    bool video_changed = false;
    bool rewind_changed = false;
    bool controller_changed = false;
    bool show_keyboard = false;
    unsigned new_controller_device = 0;
    int switch_disc = -1;
    int sfx = -1; // -1 none, else static_cast<int>(SfxKind)
    std::string toast;
};

class PauseMenu {
public:
    PauseMenu(PlayerConfig& cfg,
              LibretroCore& core,
              CoreStates& states,
              GlRenderer& renderer,
              FontManager& fonts);
    ~PauseMenu();

    PauseMenu(const PauseMenu&) = delete;
    PauseMenu& operator=(const PauseMenu&) = delete;

    void open(int current_slot);
    void close();
    void set_nintendo_labels(bool nintendo) { nintendo_labels_ = nintendo; }
    bool is_open() const { return open_; }
    float anim() const { return anim_; }
    int active_slot() const { return slot_; }
    void set_active_slot(int slot);
    void refresh_slot_preview();
    void set_volume(int percent) { volume_pct_ = percent; }

    void update(double dt_sec, const std::vector<Action>& actions, PauseMenuResult& out);
    void render(double now_sec);

private:
    enum class Page { Main, CoreOptions, Discs, Controls };
    enum class RowKind {
        Resume,
        Keyboard,
        SaveState,
        LoadState,
        StateSlot,
        Screenshot,
        Restart,
        DiscControl,
        Shader,
        Scaling,
        Aspect,
        Smooth,
        Runahead,
        Rewind,
        ShowFps,
        Volume,
        ControllerTypeRow,
        CoreOptions,
        Controls,
        SaveSettings,
        Quit,
    };

    const Scheme& scheme() const;
    void rebuild_rows();
    void rebuild_visible_options();
    void load_preview_texture(const std::string& png_path);
    void free_preview_texture();

    std::string row_label(RowKind kind) const;
    std::string row_value(RowKind kind) const;
    void cycle_row(RowKind kind, int dir, PauseMenuResult& out);
    void activate_row(RowKind kind, PauseMenuResult& out);
    void persist_settings(bool per_game, PauseMenuResult& out);
    void persist_core_option(const std::string& key, const std::string& value);

    void draw_focus_bar(float panel_x, float y, float w, float h);
    void render_main_page(float panel_x, float panel_w);
    void render_core_options_page(float panel_x, float panel_w);
    void render_discs_page(float panel_x, float panel_w);
    void render_controls_page(float panel_x, float panel_w);
    void render_left_preview(float panel_x);
    void render_bottom_hints();
    float draw_hint_pill(float x, float y, const std::string& cap, const std::string& label);

    PlayerConfig& cfg_;
    LibretroCore& core_;
    CoreStates& states_;
    GlRenderer& renderer_;
    FontManager& fonts_;

    int scheme_idx_ = 0;
    bool open_ = false;
    bool nintendo_labels_ = false;
    float anim_ = 0.0f;
    Page page_ = Page::Main;

    std::vector<RowKind> rows_;
    int cursor_ = 0;
    int slot_ = 0;
    int volume_pct_ = -1;
    bool save_per_game_ = false;
    std::set<RowKind> changed_; // The settings that the player changed in this session.
    bool restart_armed_ = false;

    std::vector<size_t> visible_opt_indices_;
    int opt_cursor_ = 0;
    int disc_cursor_ = 0;
    int ctrl_scroll_ = 0;
    int controller_type_idx_ = 0;

    // Preview thumbnail texture for active save slot
    SlotInfo slot_info_;
    GLuint preview_tex_ = 0;
    int preview_w_ = 0;
    int preview_h_ = 0;
    std::string preview_loaded_path_;
};

} // namespace rk
