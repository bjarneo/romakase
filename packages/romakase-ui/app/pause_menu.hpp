#pragma once

#include "config.hpp"
#include "configgen.hpp"
#include "core_states.hpp"
#include "core_video.hpp"
#include "font.hpp"
#include "gl_renderer.hpp"
#include "input.hpp"
#include "libretro_core.hpp"
#include "types.hpp"
#include "ui_parts.hpp"

#include <array>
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
    // True while a part of the menu moves.
    bool moving() const;
    // The place for the picture of the game in the window. It is the window while the menu is closed.
    ViewportRect picture_area(int win_w, int win_h) const;
    // 1 fills the area beside the main rows. The settings show the complete picture, because they change its size.
    float picture_cover() const { return anim_ * (1.0f - tall_); }
    int active_slot() const { return slot_; }
    void set_active_slot(int slot);
    void refresh_slot_preview();
    void set_volume(int percent) { volume_pct_ = percent; }

    void update(double dt_sec, const std::vector<Action>& actions, PauseMenuResult& out);
    void render(double now_sec);

private:
    // Main and Settings stand on the left, beside the picture of the game. The other pages take its place.
    enum class Page { Main, Settings, CoreOptions, Discs, Controls };
    enum class RowKind {
        Resume,
        Keyboard,
        SaveState,
        LoadState,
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
        Settings,
        Controls,
        SaveSettings,
        Quit,
    };

    const Scheme& scheme() const;
    void rebuild_rows();
    void rebuild_visible_options();
    void open_page(Page page, RowKind cursor);
    void go_back();
    bool on_left() const { return page_ == Page::Main || page_ == Page::Settings; }
    bool on_slots() const;
    static bool has_choices(RowKind kind);

    std::string row_label(RowKind kind) const;
    std::string row_value(RowKind kind) const;
    void cycle_row(RowKind kind, int dir, PauseMenuResult& out);
    void activate_row(RowKind kind, PauseMenuResult& out);
    void persist_settings(bool per_game, PauseMenuResult& out);
    void persist_core_option(const std::string& key, const std::string& value);

    // The same slanted line as in the menu of the launcher.
    struct Geom {
        bool wide;
        float vw;
        float right; // the left side of the line, at the top of the screen
        float edge(float y) const { return right - y * GlRenderer::SLOPE; }
        float text_x(float y) const { return edge(y) + (wide ? 165.0f : 110.0f); }
        float text_right(float y) const { return vw - (wide ? 72.0f : 50.0f) - (y - 224.0f) * GlRenderer::SLOPE; }
    };
    static float line_right(float vw) { return std::min(758.0f, vw * 0.62f); }
    float picture_h() const { return mix_to(600.0f, GlRenderer::VH, tall_); }
    Geom geom() const;
    void render_left(const Geom& g);
    void render_slots(const Geom& g);
    void draw_empty_card(float cx, float cy, float w, float h);
    // Returns the text size of the rows on the right, and sets the distance between them.
    float page_rows(const Geom& g, const std::string& title, float& pitch);
    void draw_page_row(const Geom& g, float y, float h, float size, bool focused, const std::string& label, const std::string& value);
    void render_core_options_page(const Geom& g);
    void render_discs_page(const Geom& g);
    void render_controls_page(const Geom& g);
    void render_hints(const Geom& g);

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

    float tall_ = 0.0f;  // 1 gives the picture the full height, for the settings
    float slide_ = 0.0f; // on a narrow screen, 1 gives a page on the right all the room

    // The save states, with the picture of each one. A picture loads when its card is on the screen.
    struct Slot {
        SlotInfo info;
        GLuint tex = 0;
        int w = 0;
        int h = 0;
        bool loaded = false;
    };
    static constexpr int kSlots = 10;
    std::array<Slot, kSlots> slots_;
    int first_slot_ = 0; // the first card on the screen
    void inspect_slot(int slot);
    void load_slot_texture(Slot& slot);
};

} // namespace rk
