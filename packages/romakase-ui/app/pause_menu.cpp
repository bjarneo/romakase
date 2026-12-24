#include "pause_menu.hpp"
#include "image.hpp"
#include "launcher.hpp"

#include <algorithm>
#include <cmath>
#include <ctime>

namespace rk {

namespace {

constexpr float kHeaderH = 88.0f;
constexpr float kFooterY = 980.0f;

int wrap_idx(int i, int n) {
    if (n <= 0) return 0;
    int r = i % n;
    return r < 0 ? r + n : r;
}

std::string cycle_str(const std::vector<std::string>& opts, const std::string& cur, int dir) {
    int idx = 0;
    for (int i = 0; i < static_cast<int>(opts.size()); ++i) {
        if (opts[i] == cur) { idx = i; break; }
    }
    return opts[static_cast<size_t>(wrap_idx(idx + dir, static_cast<int>(opts.size())))];
}

} // namespace

PauseMenu::PauseMenu(PlayerConfig& cfg,
                     LibretroCore& core,
                     CoreStates& states,
                     GlRenderer& renderer,
                     FontManager& fonts)
    : cfg_(cfg), core_(core), states_(states), renderer_(renderer), fonts_(fonts) {
    scheme_idx_ = find_scheme_index(cfg_.scheme_id);
    // A core starts with a gamepad, which is not the first type of each core.
    const auto& types = core_.controller_types(0);
    for (size_t i = 0; i < types.size(); ++i) {
        if (types[i].id == RETRO_DEVICE_JOYPAD) { controller_type_idx_ = static_cast<int>(i); break; }
    }
}

PauseMenu::~PauseMenu() {
    free_preview_texture();
}

const Scheme& PauseMenu::scheme() const {
    return all_schemes()[static_cast<size_t>(scheme_idx_)];
}

void PauseMenu::free_preview_texture() {
    if (preview_tex_) {
        glDeleteTextures(1, &preview_tex_);
        preview_tex_ = 0;
    }
    preview_w_ = preview_h_ = 0;
    preview_loaded_path_.clear();
}

void PauseMenu::load_preview_texture(const std::string& png_path) {
    if (png_path == preview_loaded_path_) return;
    free_preview_texture();
    if (png_path.empty()) return;

    DecodedImage img;
    if (!decode_image_file(png_path, img, 640) || img.width <= 0 || img.height <= 0) return;

    glGenTextures(1, &preview_tex_);
    glBindTexture(GL_TEXTURE_2D, preview_tex_);
    glPixelStorei(GL_UNPACK_ALIGNMENT, 4);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR);
    glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA8, img.width, img.height, 0,
                 GL_RGBA, GL_UNSIGNED_BYTE, img.rgba.data());
    glBindTexture(GL_TEXTURE_2D, 0);

    preview_w_ = img.width;
    preview_h_ = img.height;
    preview_loaded_path_ = png_path;
}

void PauseMenu::refresh_slot_preview() {
    slot_info_ = states_.inspect_slot(slot_);
    if (slot_info_.exists) {
        // Force reload in case slot was just overwritten.
        preview_loaded_path_.clear();
        load_preview_texture(slot_info_.thumb_path);
    } else {
        free_preview_texture();
    }
}

void PauseMenu::set_active_slot(int slot) {
    slot_ = wrap_idx(slot, 10);
    if (open_) refresh_slot_preview();
}

void PauseMenu::rebuild_visible_options() {
    visible_opt_indices_.clear();
    const auto& opts = core_.options();
    for (size_t i = 0; i < opts.size(); ++i) {
        if (opts[i].visible && !opts[i].values.empty()) {
            visible_opt_indices_.push_back(i);
        }
    }
    if (opt_cursor_ >= static_cast<int>(visible_opt_indices_.size())) {
        opt_cursor_ = std::max(0, static_cast<int>(visible_opt_indices_.size()) - 1);
    }
}

void PauseMenu::rebuild_rows() {
    rows_.clear();
    rows_.push_back(RowKind::Resume);
    if (core_.has_keyboard()) rows_.push_back(RowKind::Keyboard);
    if (core_.serialize_size() > 0) {
        rows_.push_back(RowKind::SaveState);
        rows_.push_back(RowKind::LoadState);
        rows_.push_back(RowKind::StateSlot);
    }
    rows_.push_back(RowKind::Screenshot);
    rows_.push_back(RowKind::Restart);
    if (core_.has_disk_control() && core_.disc_count() > 1) {
        rows_.push_back(RowKind::DiscControl);
    }
    rows_.push_back(RowKind::Shader);
    rows_.push_back(RowKind::Scaling);
    rows_.push_back(RowKind::Aspect);
    rows_.push_back(RowKind::Smooth);
    if (states_.can_runahead()) rows_.push_back(RowKind::Runahead);
    if (states_.can_rewind()) rows_.push_back(RowKind::Rewind);
    rows_.push_back(RowKind::ShowFps);
    if (volume_pct_ >= 0) {
        rows_.push_back(RowKind::Volume);
    }
    if (core_.controller_types(0).size() > 1) {
        rows_.push_back(RowKind::ControllerTypeRow);
    }
    if (!visible_opt_indices_.empty()) {
        rows_.push_back(RowKind::CoreOptions);
    }
    rows_.push_back(RowKind::Controls);
    rows_.push_back(RowKind::SaveSettings);
    rows_.push_back(RowKind::Quit);

    if (cursor_ >= static_cast<int>(rows_.size())) {
        cursor_ = std::max(0, static_cast<int>(rows_.size()) - 1);
    }
}

void PauseMenu::open(int current_slot) {
    open_ = true;
    page_ = Page::Main;
    slot_ = wrap_idx(current_slot, 10);
    cursor_ = 0;
    restart_armed_ = false;
    volume_pct_ = read_volume_percent();
    rebuild_visible_options();
    rebuild_rows();
    refresh_slot_preview();
}

void PauseMenu::close() {
    open_ = false;
    page_ = Page::Main;
    restart_armed_ = false;
}

std::string PauseMenu::row_label(RowKind kind) const {
    switch (kind) {
        case RowKind::Resume:       return "Resume";
        case RowKind::Keyboard:     return "On-screen keyboard";
        case RowKind::SaveState:    return "Save state";
        case RowKind::LoadState:    return "Load state";
        case RowKind::StateSlot:    return "State slot";
        case RowKind::Screenshot:   return "Screenshot";
        case RowKind::Restart:      return "Restart game";
        case RowKind::DiscControl:  return "Disc control";
        case RowKind::Shader:            return "Shader";
        case RowKind::Scaling:           return "Scaling";
        case RowKind::Aspect:            return "Aspect ratio";
        case RowKind::Smooth:            return "Smooth filter";
        case RowKind::Runahead:          return "Run-ahead";
        case RowKind::Rewind:            return "Rewind";
        case RowKind::ShowFps:           return "Show FPS";
        case RowKind::Volume:            return "Volume";
        case RowKind::ControllerTypeRow: return "Controller";
        case RowKind::CoreOptions:       return "Core options";
        case RowKind::Controls:     return "Controls";
        case RowKind::SaveSettings: return "Save settings";
        case RowKind::Quit:         return "Quit to launcher";
    }
    return {};
}

std::string PauseMenu::row_value(RowKind kind) const {
    switch (kind) {
        case RowKind::SaveState:
            return "slot " + std::to_string(slot_);
        case RowKind::LoadState:
            return slot_info_.exists ? ("slot " + std::to_string(slot_))
                                     : ("slot " + std::to_string(slot_) + " (empty)");
        case RowKind::StateSlot:
            return std::to_string(slot_);
        case RowKind::Restart:
            return restart_armed_ ? "press A to confirm" : "";
        case RowKind::DiscControl:
            return "Disc " + std::to_string(core_.current_disc() + 1) + "/" +
                   std::to_string(core_.disc_count()) + " >";
        case RowKind::Shader:
            return cfg_.shader;
        case RowKind::Scaling:
            return cfg_.scaling;
        case RowKind::Aspect:
            return cfg_.aspect;
        case RowKind::Smooth:
            return cfg_.smooth ? "on" : "off";
        case RowKind::Runahead:
            return cfg_.runahead == 0 ? "off" : (std::to_string(cfg_.runahead) + "f");
        case RowKind::Rewind:
            return cfg_.rewind ? "on" : "off";
        case RowKind::ShowFps:
            return cfg_.show_fps ? "on" : "off";
        case RowKind::Volume:
            return std::to_string(volume_pct_) + "%";
        case RowKind::ControllerTypeRow: {
            const auto& ct = core_.controller_types(0);
            if (ct.empty()) return "Standard";
            return ct[static_cast<size_t>(wrap_idx(controller_type_idx_, static_cast<int>(ct.size())))].desc;
        }
        case RowKind::CoreOptions:
            return std::to_string(visible_opt_indices_.size()) + " >";
        case RowKind::Controls:
            return "Hotkeys >";
        case RowKind::SaveSettings:
            return save_per_game_ ? "This game" : ("System: " + cfg_.system_id);
        default:
            return {};
    }
}

void PauseMenu::cycle_row(RowKind kind, int dir, PauseMenuResult& out) {
    restart_armed_ = false;
    if (kind >= RowKind::Shader && kind <= RowKind::ShowFps) changed_.insert(kind);
    switch (kind) {
        case RowKind::StateSlot:
        case RowKind::SaveState:
        case RowKind::LoadState:
            slot_ = wrap_idx(slot_ + dir, 10);
            refresh_slot_preview();
            break;
        case RowKind::Shader: {
            std::vector<std::string> shaders = {"sharp", "crt", "lcd"};
            for (auto& id : user_shaders(cfg_.shaders_dir)) shaders.push_back(std::move(id));
            cfg_.shader = cycle_str(shaders, cfg_.shader, dir);
            out.video_changed = true;
            break;
        }
        case RowKind::Scaling:
            cfg_.scaling = cycle_str({"integer", "fit", "stretch"}, cfg_.scaling, dir);
            out.video_changed = true;
            break;
        case RowKind::Aspect:
            cfg_.aspect = cycle_str({"core", "4:3", "16:9", "8:7", "square", "full"}, cfg_.aspect, dir);
            out.video_changed = true;
            break;
        case RowKind::Smooth:
            cfg_.smooth = !cfg_.smooth;
            out.video_changed = true;
            break;
        case RowKind::Runahead:
            cfg_.runahead = wrap_idx(cfg_.runahead + dir, 5);
            break;
        case RowKind::Rewind:
            cfg_.rewind = !cfg_.rewind;
            out.rewind_changed = true;
            break;
        case RowKind::ShowFps:
            cfg_.show_fps = !cfg_.show_fps;
            break;
        case RowKind::Volume:
            if (volume_pct_ >= 0) {
                volume_pct_ = std::clamp(volume_pct_ + dir * 5, 0, 100);
                set_volume_percent(volume_pct_);
            }
            break;
        case RowKind::ControllerTypeRow: {
            const auto& ct = core_.controller_types(0);
            if (ct.size() > 1) {
                controller_type_idx_ = wrap_idx(controller_type_idx_ + dir, static_cast<int>(ct.size()));
                out.controller_changed = true;
                out.new_controller_device = ct[static_cast<size_t>(controller_type_idx_)].id;
            }
            break;
        }
        case RowKind::SaveSettings:
            save_per_game_ = !save_per_game_;
            break;
        default:
            break;
    }
}

void PauseMenu::persist_settings(bool per_game, PauseMenuResult& out) {
    if (changed_.empty()) {
        out.toast = "Change a setting first";
        return;
    }
    // Save only what the player changed. Each other value would hide a later change for all systems.
    RomakaseConf conf;
    conf.load(cfg_.conf_path);
    for (const RowKind kind : changed_) {
        std::string key, value;
        switch (kind) {
            case RowKind::Shader:   key = "shader";   value = cfg_.shader; break;
            case RowKind::Scaling:  key = "scaling";  value = cfg_.scaling; break;
            case RowKind::Aspect:   key = "aspect";   value = cfg_.aspect; break;
            case RowKind::Smooth:   key = "smooth";   value = cfg_.smooth ? "true" : "false"; break;
            case RowKind::Runahead: key = "runahead"; value = std::to_string(cfg_.runahead); break;
            case RowKind::Rewind:   key = "rewind";   value = cfg_.rewind ? "true" : "false"; break;
            case RowKind::ShowFps:  key = "show_fps"; value = cfg_.show_fps ? "true" : "false"; break;
            default: continue;
        }
        conf.set(cfg_.system_id, per_game ? cfg_.rom_filename : "", key, value);
        // An older value for this game would hide the new value for the system.
        if (!per_game) conf.remove(cfg_.system_id, cfg_.rom_filename, key);
    }
    if (conf.save(cfg_.conf_path)) {
        out.toast = per_game ? "Saved settings for this game"
                             : ("Saved settings for " + cfg_.system_id);
    } else {
        out.toast = "Could not save romakase.conf";
    }
}

// The core reads its own file of options last, except for the options that defaults.yml or romakase.conf sets.
// Save a change to one of those in romakase.conf, or the next start loses it.
void PauseMenu::persist_core_option(const std::string& key, const std::string& value) {
    if (!cfg_.core_options.count(key)) return;
    RomakaseConf conf;
    conf.load(cfg_.conf_path);
    const std::string name = "core_opt." + key;
    const bool for_game = !conf.get(cfg_.system_id, cfg_.rom_filename, name).empty();
    conf.set(cfg_.system_id, for_game ? cfg_.rom_filename : "", name, value);
    conf.save(cfg_.conf_path);
}

void PauseMenu::activate_row(RowKind kind, PauseMenuResult& out) {
    switch (kind) {
        case RowKind::Resume:
            out.resume = true;
            break;
        case RowKind::Keyboard:
            out.show_keyboard = true;
            out.resume = true;
            break;
        case RowKind::SaveState:
            out.save_state = true;
            break;
        case RowKind::LoadState:
            out.load_state = true;
            break;
        case RowKind::Screenshot:
            out.screenshot = true;
            break;
        case RowKind::Restart:
            if (!restart_armed_) {
                restart_armed_ = true;
            } else {
                restart_armed_ = false;
                out.restart_game = true;
                out.resume = true;
            }
            break;
        case RowKind::DiscControl:
            page_ = Page::Discs;
            disc_cursor_ = static_cast<int>(core_.current_disc());
            break;
        case RowKind::CoreOptions:
            rebuild_visible_options();
            page_ = Page::CoreOptions;
            break;
        case RowKind::Controls:
            page_ = Page::Controls;
            ctrl_scroll_ = 0;
            break;
        case RowKind::SaveSettings:
            persist_settings(save_per_game_, out);
            break;
        case RowKind::Quit:
            out.quit_game = true;
            break;
        default:
            cycle_row(kind, +1, out);
            break;
    }
}

void PauseMenu::update(double dt_sec, const std::vector<Action>& actions, PauseMenuResult& out) {
    out = PauseMenuResult{};
    float target = open_ ? 1.0f : 0.0f;
    float step = static_cast<float>(std::min(1.0, dt_sec * 11.0));
    anim_ += (target - anim_) * step;
    if (std::abs(anim_ - target) < 0.005f) anim_ = target;

    if (!open_) return;

    for (Action act : actions) {
        if (page_ == Page::Main) {
            switch (act) {
                case Action::Up:
                    restart_armed_ = false;
                    cursor_ = wrap_idx(cursor_ - 1, static_cast<int>(rows_.size()));
                    out.sfx = 0;
                    break;
                case Action::Down:
                    restart_armed_ = false;
                    cursor_ = wrap_idx(cursor_ + 1, static_cast<int>(rows_.size()));
                    out.sfx = 0;
                    break;
                case Action::Left:
                    if (!rows_.empty()) { cycle_row(rows_[static_cast<size_t>(cursor_)], -1, out); out.sfx = 0; }
                    break;
                case Action::Right:
                    if (!rows_.empty()) { cycle_row(rows_[static_cast<size_t>(cursor_)], +1, out); out.sfx = 0; }
                    break;
                case Action::Accept:
                    if (!rows_.empty()) { activate_row(rows_[static_cast<size_t>(cursor_)], out); out.sfx = 1; }
                    break;
                case Action::Back:
                case Action::Menu:
                    out.resume = true;
                    out.sfx = 2;
                    break;
                default:
                    break;
            }
        } else if (page_ == Page::CoreOptions) {
            const int n = static_cast<int>(visible_opt_indices_.size());
            switch (act) {
                case Action::Up:
                    if (n > 0) opt_cursor_ = wrap_idx(opt_cursor_ - 1, n);
                    break;
                case Action::Down:
                    if (n > 0) opt_cursor_ = wrap_idx(opt_cursor_ + 1, n);
                    break;
                case Action::PagePrev:
                    if (n > 0) opt_cursor_ = std::max(0, opt_cursor_ - 6);
                    break;
                case Action::PageNext:
                    if (n > 0) opt_cursor_ = std::min(n - 1, opt_cursor_ + 6);
                    break;
                case Action::Left:
                case Action::Right:
                case Action::Accept:
                    if (n > 0) {
                        const auto& opt = core_.options()[visible_opt_indices_[static_cast<size_t>(opt_cursor_)]];
                        std::string cur = core_.get_option_value(opt.key);
                        int cur_i = 0;
                        for (int i = 0; i < static_cast<int>(opt.values.size()); ++i) {
                            if (opt.values[static_cast<size_t>(i)].first == cur) { cur_i = i; break; }
                        }
                        int dir = (act == Action::Left) ? -1 : +1;
                        int nxt_i = wrap_idx(cur_i + dir, static_cast<int>(opt.values.size()));
                        if (core_.set_option_value(opt.key, opt.values[static_cast<size_t>(nxt_i)].first)) {
                            core_.save_core_options();
                            persist_core_option(opt.key, opt.values[static_cast<size_t>(nxt_i)].first);
                            rebuild_visible_options();
                        }
                    }
                    break;
                case Action::Back:
                    page_ = Page::Main;
                    break;
                case Action::Menu:
                    out.resume = true;
                    break;
                default:
                    break;
            }
        } else if (page_ == Page::Discs) {
            const int n = static_cast<int>(core_.disc_count());
            switch (act) {
                case Action::Up:
                    if (n > 0) disc_cursor_ = wrap_idx(disc_cursor_ - 1, n);
                    break;
                case Action::Down:
                    if (n > 0) disc_cursor_ = wrap_idx(disc_cursor_ + 1, n);
                    break;
                case Action::Accept:
                    if (n > 0) {
                        out.switch_disc = disc_cursor_;
                        out.resume = true;
                    }
                    break;
                case Action::Back:
                    page_ = Page::Main;
                    break;
                case Action::Menu:
                    out.resume = true;
                    break;
                default:
                    break;
            }
        } else if (page_ == Page::Controls) {
            switch (act) {
                case Action::Up:   ctrl_scroll_ = std::max(0, ctrl_scroll_ - 1); break;
                case Action::Down: ctrl_scroll_ += 1; break;
                case Action::Back: page_ = Page::Main; break;
                case Action::Menu: out.resume = true; break;
                default: break;
            }
        }
    }
}

void PauseMenu::draw_focus_bar(float panel_x, float y, float w, float h) {
    const Scheme& sc = scheme();
    renderer_.draw_rect(panel_x + 2, y, w - 2, h, sc.selection);
    renderer_.draw_rect(panel_x + 2, y, 4, h, sc.accent);
}

void PauseMenu::render_left_preview(float panel_x) {
    if (panel_x < 420.0f) return; // Keep 1:1 / narrow handheld screens uncluttered.
    const Scheme& sc = scheme();

    const bool show_slot_card = (page_ == Page::Main && !rows_.empty() &&
        (rows_[static_cast<size_t>(cursor_)] == RowKind::SaveState ||
         rows_[static_cast<size_t>(cursor_)] == RowKind::LoadState ||
         rows_[static_cast<size_t>(cursor_)] == RowKind::StateSlot));

    const float pad = 36.0f;
    const float max_w = panel_x - pad * 2.0f;

    // Continuous Omarchy top-left header bar matching the right panel header (kHeaderH = 88).
    renderer_.draw_rect(0.0f, 0.0f, panel_x, kHeaderH, sc.bg.with_alpha(0.92f));
    renderer_.draw_rect(0.0f, kHeaderH, panel_x, 2.0f, sc.muted);
    fonts_.draw_text(renderer_, FontWeight::Bold, 28.0f, cfg_.rom_stem,
                     pad, 32.0f, sc.bright_fg, TextAlign::Left, max_w);
    std::string subtitle = cfg_.system_id + "  ·  " + cfg_.core_name;
    fonts_.draw_text(renderer_, FontWeight::Medium, 18.0f, subtitle,
                     pad, 64.0f, sc.dark_fg, TextAlign::Left, max_w);

    if (!show_slot_card) return;

    // Bordered save-state preview card
    const float card_w = std::min(560.0f, max_w);
    const float card_h = card_w * 0.72f + 64.0f;
    const float cx = (panel_x - card_w) * 0.5f;
    const float cy = (kFooterY - card_h) * 0.5f + 20.0f;

    Color well = mix(sc.bg, Color{0, 0, 0, 1}, 0.30f);
    renderer_.draw_rect(cx, cy, card_w, card_h, sc.bg.with_alpha(0.94f));
    renderer_.draw_rect_outline(cx, cy, card_w, card_h, 2.0f, sc.accent);

    const float img_x = cx + 16.0f;
    const float img_y = cy + 16.0f;
    const float img_w = card_w - 32.0f;
    const float img_h = card_h - 80.0f;
    renderer_.draw_rect(img_x, img_y, img_w, img_h, well);

    if (slot_info_.exists && preview_tex_ && preview_w_ > 0 && preview_h_ > 0) {
        float asp = static_cast<float>(preview_w_) / static_cast<float>(preview_h_);
        float dw = img_w;
        float dh = dw / asp;
        if (dh > img_h) { dh = img_h; dw = dh * asp; }
        renderer_.draw_texture(preview_tex_, img_x + (img_w - dw) * 0.5f,
                               img_y + (img_h - dh) * 0.5f, dw, dh, Color{1, 1, 1, 1});
    } else {
        std::string empty_lbl = slot_info_.exists ? "SAVED STATE (NO THUMBNAIL)" : "EMPTY SLOT";
        fonts_.draw_text(renderer_, FontWeight::Medium, 22.0f, empty_lbl,
                         img_x + img_w * 0.5f, img_y + img_h * 0.5f, sc.muted, TextAlign::Center);
    }

    std::string meta = "SLOT " + std::to_string(slot_);
    if (slot_info_.exists && slot_info_.mtime > 0) {
        meta += "  ·  " + format_relative_time(slot_info_.mtime, static_cast<std::int64_t>(std::time(nullptr)));
    }
    fonts_.draw_text(renderer_, FontWeight::Bold, 21.0f, meta,
                     cx + 20.0f, cy + card_h - 32.0f, sc.bright_fg, TextAlign::Left, card_w - 40.0f);
}

void PauseMenu::render_main_page(float panel_x, float panel_w) {
    const Scheme& sc = scheme();
    fonts_.draw_text(renderer_, FontWeight::Bold, 32, "Game Menu",
                     panel_x + 36.0f, 44.0f, sc.bright_fg, TextAlign::Left);
    renderer_.draw_rect(panel_x + 2, kHeaderH, panel_w - 2, 2, sc.muted);

    float row_y = 104.0f;
    const float row_h = std::min(50.0f, (kFooterY - row_y - 54.0f) / std::max<size_t>(1, rows_.size()));

    for (int i = 0; i < static_cast<int>(rows_.size()); ++i) {
        RowKind kind = rows_[static_cast<size_t>(i)];
        bool focused = (i == cursor_);

        if (kind == RowKind::Shader || kind == RowKind::SaveSettings) {
            renderer_.draw_rect(panel_x + 36.0f, row_y + 6.0f, panel_w - 72.0f, 2.0f, sc.muted);
            row_y += 14.0f;
        }

        if (focused) draw_focus_bar(panel_x, row_y, panel_w, row_h);

        float cy = row_y + row_h * 0.5f;
        Color lbl_col = focused ? sc.bright_fg : sc.fg;
        Color val_col = focused ? sc.bright_fg : mix(sc.fg, sc.bg, 0.14f);
        FontWeight weight = focused ? FontWeight::Bold : FontWeight::Regular;

        std::string label = row_label(kind);
        fonts_.draw_text(renderer_, weight, 24.0f, label, panel_x + 36.0f, cy, lbl_col, TextAlign::Left);

        std::string val = row_value(kind);
        if (!val.empty()) {
            bool cyclable = (kind == RowKind::StateSlot || kind == RowKind::Shader ||
                             kind == RowKind::Scaling || kind == RowKind::Aspect ||
                             kind == RowKind::Smooth || kind == RowKind::Runahead ||
                             kind == RowKind::Rewind || kind == RowKind::ShowFps ||
                             kind == RowKind::Volume || kind == RowKind::ControllerTypeRow ||
                             kind == RowKind::SaveSettings);
            std::string shown = (focused && cyclable) ? ("< " + val + " >") : val;
            float right_x = panel_x + panel_w - 36.0f;
            float label_end = panel_x + 36.0f + fonts_.measure_width(weight, 24.0f, label);
            fonts_.draw_text(renderer_, FontWeight::Medium, 23.0f, shown,
                             right_x, cy, val_col, TextAlign::Right, std::max(80.0f, right_x - label_end - 24.0f));
        }
        row_y += row_h;
    }
}

void PauseMenu::render_core_options_page(float panel_x, float panel_w) {
    const Scheme& sc = scheme();
    fonts_.draw_text(renderer_, FontWeight::Bold, 32, "Core Options",
                     panel_x + 36.0f, 44.0f, sc.bright_fg, TextAlign::Left);
    renderer_.draw_rect(panel_x + 2, kHeaderH, panel_w - 2, 2, sc.muted);

    const int n = static_cast<int>(visible_opt_indices_.size());
    if (n == 0) {
        fonts_.draw_text(renderer_, FontWeight::Regular, 24, "No options exposed by this core.",
                         panel_x + 36.0f, 140.0f, sc.fg, TextAlign::Left);
        return;
    }

    const float row_h = 54.0f;
    const int max_vis = 14;
    int start = std::clamp(opt_cursor_ - max_vis / 2, 0, std::max(0, n - max_vis));
    int end = std::min(n, start + max_vis);

    float row_y = 104.0f;
    for (int i = start; i < end; ++i) {
        const auto& opt = core_.options()[visible_opt_indices_[static_cast<size_t>(i)]];
        bool focused = (i == opt_cursor_);
        if (focused) draw_focus_bar(panel_x, row_y, panel_w, row_h);

        float cy = row_y + row_h * 0.5f;
        std::string cur_val = core_.get_option_value(opt.key);
        std::string val_lbl = cur_val;
        for (const auto& [v, l] : opt.values) {
            if (v == cur_val) { val_lbl = l; break; }
        }
        std::string shown = focused ? ("< " + val_lbl + " >") : val_lbl;
        float val_w = std::min(panel_w * 0.42f, fonts_.measure_width(FontWeight::Medium, 22.0f, shown) + 12.0f);

        fonts_.draw_text(renderer_, focused ? FontWeight::Bold : FontWeight::Regular, 22.0f,
                         opt.desc, panel_x + 36.0f, cy, focused ? sc.bright_fg : sc.fg,
                         TextAlign::Left, panel_w - 72.0f - val_w - 16.0f);
        fonts_.draw_text(renderer_, FontWeight::Medium, 22.0f, shown,
                         panel_x + panel_w - 36.0f, cy, focused ? sc.accent : sc.fg,
                         TextAlign::Right, val_w);
        row_y += row_h;
    }

    // Show description info for focused core option at bottom of panel.
    const auto& cur_opt = core_.options()[visible_opt_indices_[static_cast<size_t>(opt_cursor_)]];
    if (!cur_opt.info.empty()) {
        renderer_.draw_rect(panel_x + 36.0f, kFooterY - 96.0f, panel_w - 72.0f, 1.0f, sc.muted);
        fonts_.draw_text(renderer_, FontWeight::Regular, 18.0f, cur_opt.info,
                         panel_x + 36.0f, kFooterY - 52.0f, sc.dark_fg, TextAlign::Left, panel_w - 72.0f);
    }
}

void PauseMenu::render_discs_page(float panel_x, float panel_w) {
    const Scheme& sc = scheme();
    fonts_.draw_text(renderer_, FontWeight::Bold, 32, "Disc Control",
                     panel_x + 36.0f, 44.0f, sc.bright_fg, TextAlign::Left);
    renderer_.draw_rect(panel_x + 2, kHeaderH, panel_w - 2, 2, sc.muted);

    const unsigned count = core_.disc_count();
    const unsigned active = core_.current_disc();
    float row_y = 112.0f;
    const float row_h = 58.0f;
    for (unsigned i = 0; i < count && i < 12; ++i) {
        bool focused = (static_cast<int>(i) == disc_cursor_);
        if (focused) draw_focus_bar(panel_x, row_y, panel_w, row_h);
        float cy = row_y + row_h * 0.5f;
        fonts_.draw_text(renderer_, focused ? FontWeight::Bold : FontWeight::Regular, 24.0f,
                         core_.disc_label(i), panel_x + 36.0f, cy,
                         focused ? sc.bright_fg : sc.fg, TextAlign::Left, panel_w - 200.0f);
        if (i == active) {
            fonts_.draw_text(renderer_, FontWeight::Bold, 21.0f, "INSERTED",
                             panel_x + panel_w - 36.0f, cy, sc.accent, TextAlign::Right);
        }
        row_y += row_h;
    }
}

void PauseMenu::render_controls_page(float panel_x, float panel_w) {
    const Scheme& sc = scheme();
    fonts_.draw_text(renderer_, FontWeight::Bold, 32, "Controls & Hotkeys",
                     panel_x + 36.0f, 44.0f, sc.bright_fg, TextAlign::Left);
    renderer_.draw_rect(panel_x + 2, kHeaderH, panel_w - 2, 2, sc.muted);

    const bool nin = nintendo_labels_ || cfg_.handheld;
    struct Row { std::string left; std::string right; bool header = false; };
    // A computer gets all keys except F12.
    const bool pc = core_.has_keyboard();
    auto keys = [&](const std::string& pad, const char* key) { return pc ? pad : pad + " / " + key; };
    std::vector<Row> rows = {
        {pc ? "IN-GAME HOTKEYS (HOLD SELECT)" : "IN-GAME HOTKEYS (HOLD SELECT / RSHIFT)", "", true},
        {"Quit to launcher", keys("START", "Enter"), false},
        {"Game menu", std::string(nin ? "B" : "A") + " (south) / M / " + (pc ? "F12" : "F1"), false},
        {"Save state", keys("R1", "F2"), false},
        {"Load state", keys("L1", "F4"), false},
        {"State slot +/-", "D-pad Up / Down", false},
        {"Fast-forward", keys("D-pad Right", "Space"), false},
        {"Rewind (if on)", "D-pad Left", false},
        {"Screenshot", keys(nin ? "X (north)" : "Y (north)", "F8"), false},
        {"Pause", nin ? "Y (west)" : "X (west)", false},
    };

    const auto& descs = core_.input_descriptors();
    bool added_hdr = false;
    for (const auto& d : descs) {
        if (d.port != 0 || d.device != RETRO_DEVICE_JOYPAD) continue;
        if (!added_hdr) {
            rows.push_back({"CORE BUTTONS (PLAYER 1)", "", true});
            added_hdr = true;
        }
        const char* pad_name = "?";
        switch (d.id) {
            case RETRO_DEVICE_ID_JOYPAD_B:      pad_name = nin ? "B (South)" : "A (South)"; break;
            case RETRO_DEVICE_ID_JOYPAD_A:      pad_name = nin ? "A (East)"  : "B (East)"; break;
            case RETRO_DEVICE_ID_JOYPAD_Y:      pad_name = nin ? "Y (West)"  : "X (West)"; break;
            case RETRO_DEVICE_ID_JOYPAD_X:      pad_name = nin ? "X (North)" : "Y (North)"; break;
            case RETRO_DEVICE_ID_JOYPAD_L:      pad_name = "L1"; break;
            case RETRO_DEVICE_ID_JOYPAD_R:      pad_name = "R1"; break;
            case RETRO_DEVICE_ID_JOYPAD_L2:     pad_name = "L2"; break;
            case RETRO_DEVICE_ID_JOYPAD_R2:     pad_name = "R2"; break;
            case RETRO_DEVICE_ID_JOYPAD_SELECT: pad_name = "SELECT"; break;
            case RETRO_DEVICE_ID_JOYPAD_START:  pad_name = "START"; break;
            case RETRO_DEVICE_ID_JOYPAD_UP:     pad_name = "D-Pad Up"; break;
            case RETRO_DEVICE_ID_JOYPAD_DOWN:   pad_name = "D-Pad Down"; break;
            case RETRO_DEVICE_ID_JOYPAD_LEFT:   pad_name = "D-Pad Left"; break;
            case RETRO_DEVICE_ID_JOYPAD_RIGHT:  pad_name = "D-Pad Right"; break;
            default: continue;
        }
        rows.push_back({d.description, pad_name, false});
    }

    const int max_vis = 15;
    int max_scroll = std::max(0, static_cast<int>(rows.size()) - max_vis);
    ctrl_scroll_ = std::clamp(ctrl_scroll_, 0, max_scroll);

    float row_y = 108.0f;
    const float row_h = 50.0f;
    for (int i = ctrl_scroll_; i < static_cast<int>(rows.size()) && i < ctrl_scroll_ + max_vis; ++i) {
        const auto& r = rows[static_cast<size_t>(i)];
        float cy = row_y + row_h * 0.5f;
        if (r.header) {
            fonts_.draw_text(renderer_, FontWeight::Bold, 19.0f, r.left,
                             panel_x + 36.0f, cy, sc.accent, TextAlign::Left, panel_w - 72.0f);
        } else {
            fonts_.draw_text(renderer_, FontWeight::Regular, 22.0f, r.left,
                             panel_x + 36.0f, cy, sc.fg, TextAlign::Left, panel_w * 0.52f);
            fonts_.draw_text(renderer_, FontWeight::Medium, 21.0f, r.right,
                             panel_x + panel_w - 36.0f, cy, sc.bright_fg, TextAlign::Right);
        }
        row_y += row_h;
    }
}

float PauseMenu::draw_hint_pill(float x, float y, const std::string& cap, const std::string& label) {
    const Scheme& sc = scheme();
    float cw = fonts_.measure_width(FontWeight::Bold, 19.0f, cap) + 18.0f;
    float ch = 32.0f;
    renderer_.draw_rect(x, y - ch * 0.5f, cw, ch, sc.selection, 3.0f);
    fonts_.draw_text(renderer_, FontWeight::Bold, 19.0f, cap, x + cw * 0.5f, y, sc.bright_fg, TextAlign::Center);
    float lx = x + cw + 10.0f;
    fonts_.draw_text(renderer_, FontWeight::Medium, 20.0f, label, lx, y, sc.fg, TextAlign::Left);
    return lx + fonts_.measure_width(FontWeight::Medium, 20.0f, label) + 28.0f;
}

void PauseMenu::render_bottom_hints() {
    const Scheme& sc = scheme();
    const float vw = renderer_.vw();
    renderer_.draw_rect(0.0f, kFooterY, vw, GlRenderer::VH - kFooterY, sc.bg);
    renderer_.draw_full_rule(kFooterY, 2.0f, sc.muted);

    float y = kFooterY + (GlRenderer::VH - kFooterY) * 0.5f;
    float x = 36.0f;
    x = draw_hint_pill(x, y, "A", page_ == Page::Controls ? "back" : "select");
    x = draw_hint_pill(x, y, "B", page_ == Page::Main ? "resume" : "back");
    if (page_ == Page::Main || page_ == Page::CoreOptions) {
        x = draw_hint_pill(x, y, "◀ ▶", "change");
    }
    draw_hint_pill(x, y, "START", "resume");
}

void PauseMenu::render(double now_sec) {
    (void)now_sec;
    if (anim_ <= 0.005f) return;

    const Scheme& sc = scheme();
    const float vw = renderer_.vw();

    // Lighter dim when hovering video settings so live shader/scaling changes are immediately visible!
    bool previewing_video = (page_ == Page::Main && !rows_.empty() &&
        (rows_[static_cast<size_t>(cursor_)] == RowKind::Shader ||
         rows_[static_cast<size_t>(cursor_)] == RowKind::Scaling ||
         rows_[static_cast<size_t>(cursor_)] == RowKind::Aspect ||
         rows_[static_cast<size_t>(cursor_)] == RowKind::Smooth));
    float dim_alpha = (previewing_video ? 0.28f : 0.72f) * anim_;
    renderer_.draw_rect(0.0f, 0.0f, vw, kFooterY, sc.bg.with_alpha(dim_alpha));

    float panel_w = std::min(740.0f + 140.0f * fonts_.readability_boost(), vw * 0.86f);
    float panel_x = vw - panel_w * anim_;

    render_left_preview(panel_x);

    renderer_.draw_rect(panel_x, 0.0f, panel_w, kFooterY, sc.bg.with_alpha(0.96f));
    renderer_.draw_rect(panel_x, 0.0f, 2.0f, kFooterY, sc.muted);

    if (page_ == Page::Main) render_main_page(panel_x, panel_w);
    else if (page_ == Page::CoreOptions) render_core_options_page(panel_x, panel_w);
    else if (page_ == Page::Discs) render_discs_page(panel_x, panel_w);
    else if (page_ == Page::Controls) render_controls_page(panel_x, panel_w);

    render_bottom_hints();
}

} // namespace rk
