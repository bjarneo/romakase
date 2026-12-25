#include "pause_menu.hpp"
#include "image.hpp"
#include "launcher.hpp"

#include <algorithm>
#include <cmath>
#include <ctime>

namespace rk {

namespace {

constexpr float kHintY = 1002.0f;
constexpr float kLine = 14.0f;
constexpr float kPageTop = 164.0f;

std::string cycle_str(const std::vector<std::string>& opts, const std::string& cur, int dir) {
    int idx = 0;
    for (int i = 0; i < static_cast<int>(opts.size()); ++i) {
        if (opts[i] == cur) { idx = i; break; }
    }
    return opts[static_cast<size_t>(wrap_index(idx + dir, static_cast<int>(opts.size())))];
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
    for (auto& slot : slots_) {
        if (slot.tex) glDeleteTextures(1, &slot.tex);
    }
}

const Scheme& PauseMenu::scheme() const {
    return all_schemes()[static_cast<size_t>(scheme_idx_)];
}

void PauseMenu::inspect_slot(int slot) {
    Slot& s = slots_[static_cast<size_t>(slot)];
    if (s.tex) glDeleteTextures(1, &s.tex);
    s = {};
    s.info = states_.inspect_slot(slot);
}

void PauseMenu::load_slot_texture(Slot& slot) {
    slot.loaded = true;
    DecodedImage img;
    if (!slot.info.exists || !decode_image_file(slot.info.thumb_path, img, 640) || img.width <= 0 || img.height <= 0) return;
    renderer_.flush_batch();
    glGenTextures(1, &slot.tex);
    glBindTexture(GL_TEXTURE_2D, slot.tex);
    glPixelStorei(GL_UNPACK_ALIGNMENT, 4);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR);
    glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA8, img.width, img.height, 0, GL_RGBA, GL_UNSIGNED_BYTE, img.rgba.data());
    renderer_.invalidate_texture_binding();
    slot.w = img.width;
    slot.h = img.height;
}

void PauseMenu::refresh_slot_preview() { inspect_slot(slot_); }

void PauseMenu::set_active_slot(int slot) { slot_ = wrap_index(slot, kSlots); }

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
    if (page_ == Page::Settings) {
        rows_ = {RowKind::Scaling, RowKind::Aspect, RowKind::Smooth};
        if (states_.can_runahead()) rows_.push_back(RowKind::Runahead);
        if (states_.can_rewind()) rows_.push_back(RowKind::Rewind);
        rows_.push_back(RowKind::ShowFps);
        if (volume_pct_ >= 0) rows_.push_back(RowKind::Volume);
        if (core_.controller_types(0).size() > 1) rows_.push_back(RowKind::ControllerTypeRow);
        rows_.push_back(RowKind::Controls);
        rows_.push_back(RowKind::SaveSettings);
    } else {
        rows_ = {RowKind::Resume};
        if (core_.has_keyboard()) rows_.push_back(RowKind::Keyboard);
        if (core_.serialize_size() > 0) rows_.insert(rows_.end(), {RowKind::SaveState, RowKind::LoadState});
        rows_.push_back(RowKind::Shader);
        if (core_.has_disk_control() && core_.disc_count() > 1) rows_.push_back(RowKind::DiscControl);
        if (!visible_opt_indices_.empty()) rows_.push_back(RowKind::CoreOptions);
        rows_.insert(rows_.end(), {RowKind::Settings, RowKind::Screenshot, RowKind::Restart, RowKind::Quit});
    }
    cursor_ = std::clamp(cursor_, 0, static_cast<int>(rows_.size()) - 1);
}

// Opens Main or Settings with the cursor on this row.
void PauseMenu::open_page(Page page, RowKind cursor) {
    page_ = page;
    rebuild_rows();
    const auto it = std::find(rows_.begin(), rows_.end(), cursor);
    cursor_ = it == rows_.end() ? 0 : static_cast<int>(it - rows_.begin());
}

void PauseMenu::go_back() {
    if (page_ == Page::Settings) open_page(Page::Main, RowKind::Settings);
    else if (page_ == Page::Controls) open_page(Page::Settings, RowKind::Controls);
    else open_page(Page::Main, page_ == Page::Discs ? RowKind::DiscControl : RowKind::CoreOptions);
}

bool PauseMenu::on_slots() const {
    const RowKind kind = rows_[static_cast<size_t>(cursor_)];
    return page_ == Page::Main && (kind == RowKind::SaveState || kind == RowKind::LoadState);
}

bool PauseMenu::has_choices(RowKind kind) {
    return (kind >= RowKind::Shader && kind <= RowKind::ControllerTypeRow) || kind == RowKind::SaveSettings;
}

void PauseMenu::open(int current_slot) {
    open_ = true;
    page_ = Page::Main;
    slot_ = wrap_index(current_slot, kSlots);
    cursor_ = first_slot_ = 0;
    tall_ = slide_ = 0.0f;
    restart_armed_ = false;
    volume_pct_ = read_volume_percent();
    rebuild_visible_options();
    rebuild_rows();
    for (int i = 0; i < kSlots; ++i) inspect_slot(i);
}

void PauseMenu::close() {
    open_ = false;
    restart_armed_ = false;
}

std::string PauseMenu::row_label(RowKind kind) const {
    switch (kind) {
        case RowKind::Resume:       return "Resume";
        case RowKind::Keyboard:     return "On-screen keyboard";
        case RowKind::SaveState:    return "Save state";
        case RowKind::LoadState:    return "Load state";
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
        case RowKind::Settings:     return "Settings";
        case RowKind::Controls:     return "Controls";
        case RowKind::SaveSettings: return "Save settings";
        case RowKind::Quit:         return "Quit to launcher";
    }
    return {};
}

std::string PauseMenu::row_value(RowKind kind) const {
    switch (kind) {
        case RowKind::SaveState:
        case RowKind::LoadState:
            return on_slots() && kind == rows_[static_cast<size_t>(cursor_)] ? "Slot " + std::to_string(slot_) : "";
        case RowKind::Restart:
            return restart_armed_ ? "press A again" : "";
        case RowKind::DiscControl:
            return "Disc " + std::to_string(core_.current_disc() + 1) + "/" +
                   std::to_string(core_.disc_count());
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
            return ct[static_cast<size_t>(wrap_index(controller_type_idx_, static_cast<int>(ct.size())))].desc;
        }
        case RowKind::SaveSettings:
            return save_per_game_ ? "this game" : "this system";
        default:
            return {};
    }
}

void PauseMenu::cycle_row(RowKind kind, int dir, PauseMenuResult& out) {
    restart_armed_ = false;
    if (kind >= RowKind::Shader && kind <= RowKind::ShowFps) changed_.insert(kind);
    switch (kind) {
        case RowKind::SaveState:
        case RowKind::LoadState:
            slot_ = wrap_index(slot_ + dir, kSlots);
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
            cfg_.runahead = wrap_index(cfg_.runahead + dir, 5);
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
                controller_type_idx_ = wrap_index(controller_type_idx_ + dir, static_cast<int>(ct.size()));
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
        case RowKind::Settings:
            open_page(Page::Settings, RowKind::Scaling);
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

bool PauseMenu::moving() const {
    return anim_ != (open_ ? 1.0f : 0.0f) || tall_ != (page_ == Page::Settings ? 1.0f : 0.0f) || slide_ != (on_left() ? 0.0f : 1.0f);
}

void PauseMenu::update(double dt_sec, const std::vector<Action>& actions, PauseMenuResult& out) {
    out = PauseMenuResult{};
    float target = open_ ? 1.0f : 0.0f;
    float step = static_cast<float>(std::min(1.0, dt_sec * 11.0));
    anim_ += (target - anim_) * step;
    if (std::abs(anim_ - target) < 0.005f) anim_ = target;
    const auto ease = [&](float& value, float to) {
        value += (to - value) * step;
        if (std::abs(value - to) < 0.005f) value = to;
    };
    ease(tall_, page_ == Page::Settings ? 1.0f : 0.0f);
    ease(slide_, on_left() ? 0.0f : 1.0f);

    if (!open_) return;

    for (Action act : actions) {
        if (on_left()) {
            switch (act) {
                case Action::Up:
                    restart_armed_ = false;
                    cursor_ = wrap_index(cursor_ - 1, static_cast<int>(rows_.size()));
                    out.sfx = 0;
                    break;
                case Action::Down:
                    restart_armed_ = false;
                    cursor_ = wrap_index(cursor_ + 1, static_cast<int>(rows_.size()));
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
                    if (act == Action::Back && page_ == Page::Settings) go_back();
                    else out.resume = true;
                    out.sfx = 2;
                    break;
                default:
                    break;
            }
        } else if (page_ == Page::CoreOptions) {
            const int n = static_cast<int>(visible_opt_indices_.size());
            switch (act) {
                case Action::Up:
                    if (n > 0) opt_cursor_ = wrap_index(opt_cursor_ - 1, n);
                    break;
                case Action::Down:
                    if (n > 0) opt_cursor_ = wrap_index(opt_cursor_ + 1, n);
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
                        int nxt_i = wrap_index(cur_i + dir, static_cast<int>(opt.values.size()));
                        if (core_.set_option_value(opt.key, opt.values[static_cast<size_t>(nxt_i)].first)) {
                            core_.save_core_options();
                            persist_core_option(opt.key, opt.values[static_cast<size_t>(nxt_i)].first);
                            rebuild_visible_options();
                        }
                    }
                    break;
                case Action::Back:
                    go_back();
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
                    if (n > 0) disc_cursor_ = wrap_index(disc_cursor_ - 1, n);
                    break;
                case Action::Down:
                    if (n > 0) disc_cursor_ = wrap_index(disc_cursor_ + 1, n);
                    break;
                case Action::Accept:
                    if (n > 0) {
                        out.switch_disc = disc_cursor_;
                        out.resume = true;
                    }
                    break;
                case Action::Back:
                    go_back();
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
                case Action::Back: go_back(); break;
                case Action::Menu: out.resume = true; break;
                default: break;
            }
        }
    }
}

PauseMenu::Geom PauseMenu::geom() const {
    Geom g{};
    g.vw = renderer_.vw();
    g.wide = g.vw >= 1660.0f; // the same limit as in the launcher
    g.right = line_right(g.vw) - (1.0f - anim_) * 1000.0f;
    // A narrow screen has no room for both sides. The rows then make room for the page.
    if (!g.wide) g.right -= (line_right(g.vw) - 250.0f) * slide_;
    return g;
}

ViewportRect PauseMenu::picture_area(int win_w, int win_h) const {
    // The same canvas as in GlRenderer::begin_overlay.
    const float vw = std::clamp(GlRenderer::VH * win_w / win_h, 1080.0f, 2560.0f);
    const float scale = std::min(win_w / vw, win_h / GlRenderer::VH);
    const float off_x = (win_w - vw * scale) * 0.5f, off_y = (win_h - GlRenderer::VH * scale) * 0.5f;
    const float h = picture_h();
    // The line covers the upper left corner. The lower one stays free.
    const float left = line_right(vw) + kLine - 600.0f * GlRenderer::SLOPE;
    const auto px = [&](float full, float menu) { return static_cast<int>(std::lround(mix_to(full, menu, anim_))); };
    const int x = px(0.0f, off_x + left * scale), y = px(0.0f, off_y);
    return {x, y, std::max(1, px(static_cast<float>(win_w), off_x + vw * scale) - x),
            std::max(1, px(static_cast<float>(win_h), off_y + h * scale) - y)};
}

void PauseMenu::render_left(const Geom& g) {
    const Scheme& sc = scheme();
    const float x = 64.0f + g.right - line_right(g.vw), room = g.edge(130.0f) - x - 24.0f;
    draw_slab(renderer_, g.right - 3000.0f, 0, 3000.0f, GlRenderer::VH, sc.bg);
    draw_slab(renderer_, g.right, 0, kLine, GlRenderer::VH, sc.accent);
    if (!g.wide && slide_ > 0.6f) return; // the names are outside of the screen
    const bool settings = page_ == Page::Settings || page_ == Page::Controls;
    const std::string title = settings ? "Settings" : cfg_.rom_stem;
    fonts_.draw_text(renderer_, FontWeight::Display, fonts_.fit_display(81, 54, title, room), title, x, 90.0f, sc.bright_fg,
                     TextAlign::Left, room);

    constexpr float kTop = 190.0f, kBottom = 958.0f;
    const float pitch = std::min(96.0f, (kBottom - kTop) / rows_.size()), h = pitch > 90.0f ? 78.0f : pitch - 6.0f;
    for (int i = 0; i < static_cast<int>(rows_.size()); ++i) {
        const RowKind kind = rows_[static_cast<size_t>(i)];
        const float y = kTop + i * pitch, cy = y + h * 0.5f;
        const bool on = i == cursor_, focused = on && on_left();
        const Color ink = !on ? sc.fg : focused ? sc.bg : sc.bright_fg;
        const float text_x = on ? x + 46.0f : x;
        float size = g.wide ? (on ? 54.0f : 45.0f) : (on ? 72.0f : 60.0f);
        if (on) {
            const float end = g.edge(y) + 60.0f * (1.0f - (g.wide ? 0.0f : slide_));
            draw_slab(renderer_, end - 3000.0f, y, 3000.0f, h, focused ? sc.accent : sc.selection);
            draw_icon(renderer_, kPlayIcon, x, cy, 36, ink);
        }
        const std::string label = row_label(kind);
        std::string value = row_value(kind);
        if (focused && has_choices(kind)) value = "< " + value + " >";
        const float right = g.edge(cy) + (on ? 14.0f : -66.0f), room_all = right - text_x - 20.0f;
        const float label_room = (value.empty() ? g.edge(cy) - 14.0f : right) - text_x;
        if (fonts_.measure_width(FontWeight::Display, size, label) > label_room) size *= 0.75f;
        const float label_w = fonts_.measure_width(FontWeight::Display, size, label);
        fonts_.draw_text(renderer_, FontWeight::Display, size, label, text_x, cy, ink, TextAlign::Left, label_room);
        if (!value.empty() && room_all - label_w > 40.0f) {
            fonts_.draw_text(renderer_, FontWeight::Display, 36, value, right, cy, ink, TextAlign::Right, room_all - label_w);
        }
    }
}

// The outline of an empty slot is a dashed line in the slant of the card.
void PauseMenu::draw_empty_card(float cx, float cy, float w, float h) {
    constexpr float kDash = 16.0f, kLineW = 4.0f;
    const Color ink = scheme().muted;
    const float lean = h * GlRenderer::SLOPE, top = cy - h * 0.5f, left = cx - w * 0.5f + lean * 0.5f; // the top left corner
    const int across = static_cast<int>(w / (2 * kDash)), down = static_cast<int>(h / (2 * kDash));
    const float step_x = (w - kDash) / across, step_y = (h - kDash) / down;
    for (int i = 0; i <= across; ++i) {
        renderer_.draw_rect(left + i * step_x, top - kLineW * 0.5f, kDash, kLineW, ink);
        renderer_.draw_rect(left - lean + i * step_x, top + h - kLineW * 0.5f, kDash, kLineW, ink);
    }
    for (int i = 0; i <= down; ++i) {
        const float x = left - i * step_y * GlRenderer::SLOPE;
        draw_slab(renderer_, x - kLineW * 0.5f, top + i * step_y, kLineW, kDash, ink);
        draw_slab(renderer_, x + w - kLineW * 0.5f, top + i * step_y, kLineW, kDash, ink);
    }
}

void PauseMenu::render_slots(const Geom& g) {
    constexpr float kTop = 664.0f, kH = 300.0f, kPitch = 290.0f, kLean = kH * GlRenderer::SLOPE, kW = 342.0f - kLean;
    const Scheme& sc = scheme();
    const float left = 690.0f + g.right - 758.0f; // the lower left corner of the first card
    const int count = std::clamp(static_cast<int>((g.vw - (690.0f + line_right(g.vw) - 758.0f) - 52.0f) / kPitch), 1, kSlots);
    first_slot_ = std::clamp(first_slot_, std::max(0, slot_ - count + 1), std::min(slot_, kSlots - count));
    const auto now = static_cast<std::int64_t>(std::time(nullptr));
    bool load = true; // one picture for each frame
    for (int i = first_slot_; i < first_slot_ + count; ++i) {
        Slot& slot = slots_[static_cast<size_t>(i)];
        if (load && !slot.loaded && slot.info.exists) {
            load_slot_texture(slot);
            load = false;
        }
        const bool on = i == slot_;
        const float x = left + (i - first_slot_) * kPitch, cx = x + (kW + kLean) * 0.5f, cy = kTop + kH * 0.5f;
        if (on || slot.info.exists) {
            const float grow = on ? 12.0f : 4.0f;
            renderer_.draw_parallelogram(slot.tex, slot.w, slot.h, cx, cy, kW + grow, kH + grow, 0.5f, 0.5f, 1, 1, 1, grow,
                                         on ? sc.accent : sc.muted, sc.bg);
        } else {
            draw_empty_card(cx, cy, kW, kH);
        }
        std::string label = slot.info.exists ? "Slot " + std::to_string(i) : "Empty";
        if (slot.info.exists && slot.info.mtime > 0) {
            const std::string age = label + ", " + format_relative_time(slot.info.mtime, now);
            if (fonts_.measure_width(FontWeight::Display, 36, age) <= kPitch - 16.0f) label = age;
        }
        fonts_.draw_text(renderer_, FontWeight::Display, 36, label, x - 8.0f, kHintY, on ? sc.bright_fg : sc.fg, TextAlign::Left,
                         kPitch - 16.0f);
    }
}

float PauseMenu::page_rows(const Geom& g, const std::string& title, float& pitch) {
    const float y = 81.0f, x = g.text_x(y);
    fonts_.draw_text(renderer_, FontWeight::Display, 81, title, x, y, scheme().bright_fg, TextAlign::Left, g.text_right(y) - x);
    const float size = g.wide ? 36.0f : 40.0f;
    pitch = std::max(60.0f, fonts_.actual_size(FontWeight::Display, size) * 1.25f);
    return size;
}

void PauseMenu::draw_page_row(const Geom& g, float y, float h, float size, bool focused, const std::string& label,
                              const std::string& value) {
    const Scheme& sc = scheme();
    const float cy = y + h * 0.5f, x = g.text_x(cy), right = g.text_right(cy), room = right - x - 30.0f;
    if (focused) {
        const float left = g.text_x(y) - 30.0f;
        draw_slab(renderer_, left, y, (g.wide ? g.text_right(y) + 47.0f : g.vw + 300.0f) - left, h, sc.accent);
    }
    const Color ink = focused ? sc.bg : sc.fg;
    const float label_w = fonts_.measure_width(FontWeight::Display, size, label);
    const float value_w = value.empty() ? 0.0f
        : std::min(fonts_.measure_width(FontWeight::Display, size, value), std::max(room - label_w, room * 0.42f));
    fonts_.draw_text(renderer_, FontWeight::Display, size, label, x, cy, ink, TextAlign::Left, room - value_w);
    if (value_w > 0.0f) {
        fonts_.draw_text(renderer_, FontWeight::Display, size, value, right, cy, focused ? sc.bg : sc.bright_fg, TextAlign::Right,
                         value_w + 1.0f);
    }
}

void PauseMenu::render_core_options_page(const Geom& g) {
    float pitch = 0;
    const float size = page_rows(g, "Core options", pitch);
    const auto& cur_opt = core_.options()[visible_opt_indices_[static_cast<size_t>(opt_cursor_)]];
    // The help of the option stands under the list.
    const float note_h = 34.0f + 8.0f * fonts_.readability_boost(), bottom = 940.0f - 2 * note_h;
    const int n = static_cast<int>(visible_opt_indices_.size());
    const int visible = std::min(n, static_cast<int>((bottom - kPageTop) / pitch));
    const int first = std::clamp(opt_cursor_ - visible / 2, 0, n - visible);
    float y = kPageTop;
    for (int i = first; i < first + visible; ++i, y += pitch) {
        const auto& opt = core_.options()[visible_opt_indices_[static_cast<size_t>(i)]];
        std::string value = core_.get_option_value(opt.key);
        for (const auto& [v, l] : opt.values) {
            if (v == value) { value = l; break; }
        }
        const bool focused = i == opt_cursor_;
        draw_page_row(g, y, pitch - 4.0f, size, focused, opt.desc, focused ? "< " + value + " >" : value);
    }
    const float x = g.text_x(560.0f), width = g.text_right(g.wide ? 900.0f : 560.0f) - x;
    y = bottom + note_h * 0.5f + 12.0f;
    for (const auto& line : fonts_.wrap(FontWeight::Regular, 22, cur_opt.info, width, 2)) {
        fonts_.draw_text(renderer_, FontWeight::Regular, 22, line, x, y, scheme().fg, TextAlign::Left, width);
        y += note_h;
    }
}

void PauseMenu::render_discs_page(const Geom& g) {
    float pitch = 0;
    const float size = page_rows(g, "Discs", pitch);
    const int n = static_cast<int>(core_.disc_count()), visible = std::min(n, static_cast<int>((950.0f - kPageTop) / pitch));
    const int first = std::clamp(disc_cursor_ - visible / 2, 0, n - visible);
    float y = kPageTop;
    for (int i = first; i < first + visible; ++i, y += pitch) {
        const auto disc = static_cast<unsigned>(i);
        draw_page_row(g, y, pitch - 4.0f, size, i == disc_cursor_, core_.disc_label(disc), disc == core_.current_disc() ? "in the drive" : "");
    }
}

void PauseMenu::render_controls_page(const Geom& g) {
    float pitch = 0;
    const float size = page_rows(g, "Controls", pitch);
    pitch = std::max(52.0f, fonts_.actual_size(FontWeight::Display, size) * 1.1f);

    const bool nin = nintendo_labels_ || cfg_.handheld;
    struct Row { std::string left; std::string right; bool header = false; };
    // A computer gets all keys except F12.
    const bool pc = core_.has_keyboard();
    auto keys = [&](const std::string& pad, const char* key) { return pc ? pad : pad + " / " + key; };
    std::vector<Row> rows = {
        {pc ? "Hold SELECT and press" : "Hold SELECT or Right Shift and press", "", true},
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
            rows.push_back({"Buttons of player 1", "", true});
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

    const int visible = static_cast<int>((950.0f - kPageTop) / pitch);
    ctrl_scroll_ = std::clamp(ctrl_scroll_, 0, std::max(0, static_cast<int>(rows.size()) - visible));
    float y = kPageTop;
    for (int i = ctrl_scroll_; i < static_cast<int>(rows.size()) && i < ctrl_scroll_ + visible; ++i, y += pitch) {
        const auto& row = rows[static_cast<size_t>(i)];
        const float cy = y + pitch * 0.5f, x = g.text_x(cy);
        if (row.header) {
            fonts_.draw_text(renderer_, FontWeight::Display, size, row.left, x, cy, scheme().accent, TextAlign::Left, g.text_right(cy) - x);
        } else {
            draw_page_row(g, y, pitch, size, false, row.left, row.right);
        }
    }
}

void PauseMenu::render_hints(const Geom& g) {
    const RowKind kind = rows_[static_cast<size_t>(cursor_)];
    std::vector<Hint> hints;
    if (page_ == Page::CoreOptions) hints.push_back({"A", "Change"});
    else if (page_ == Page::Discs) hints.push_back({"A", "Insert"});
    else if (on_left()) hints.push_back({"A", kind == RowKind::SaveState ? "Save" : kind == RowKind::LoadState ? "Load"
                                              : kind == RowKind::SaveSettings ? "Save" : has_choices(kind) ? "Change"
                                              : restart_armed_ ? "Confirm" : "Select"});
    hints.push_back({"B", page_ == Page::Main && g.wide ? "Resume" : "Back"});
    const float x = on_left() ? 64.0f + g.right - line_right(g.vw) : g.text_x(kHintY) - 30.0f;
    draw_hint_row(renderer_, fonts_, scheme(), hints, x, kHintY, g.wide ? 36.0f : 40.0f,
                  (on_left() ? g.edge(kHintY) - 6.0f : g.vw - 30.0f) - x);
}

void PauseMenu::render(double now_sec) {
    (void)now_sec;
    if (anim_ <= 0.005f) return;
    const Scheme& sc = scheme();
    const Geom g = geom();

    if (on_left()) {
        // The player has drawn the game above this band.
        const float top = mix_to(GlRenderer::VH, picture_h(), anim_);
        renderer_.draw_rect(0, top, g.vw, GlRenderer::VH - top, sc.bg);
        if (page_ == Page::Main && core_.serialize_size() > 0 && top < 640.0f) render_slots(g);
    } else {
        renderer_.draw_rect(0, 0, g.vw, GlRenderer::VH, sc.bg.with_alpha(g.wide ? 1.0f : std::min(1.0f, slide_ * 1.5f)));
        if (page_ == Page::CoreOptions) render_core_options_page(g);
        else if (page_ == Page::Discs) render_discs_page(g);
        else render_controls_page(g);
    }
    render_left(g);
    render_hints(g);
}

} // namespace rk
