// The home screen: the selected system or game on the left, its list on the right, and a slanted line between them.
// The community page, the empty library and the loading screen use the same parts.
#include "ui.hpp"

#include <algorithm>
#include <cctype>
#include <cmath>
#include <ctime>
#include <filesystem>

namespace fs = std::filesystem;

namespace rk {

namespace {

constexpr float kSlope = GlRenderer::SLOPE;
constexpr float kLean = GlRenderer::VH * kSlope; // how far the line moves over the height of the screen
constexpr float kSliceW = 402.0f - kLean;        // a system beside the selected one
constexpr float kSlicePitch = 178.0f;
constexpr float kLoadingArtH = 880.0f, kCompactLoadingArtH = 700.0f;

constexpr const char* kCheck[] = {
    ".........##", "........###", ".......###.", "##....###..", "###..###...", ".######....", "..####.....", "...##......"
};
constexpr const char* kDown[] = {
    "...###...", "...###...", "...###...", "#########", ".#######.", "..#####..", "...###...", "....#...."
};

// `open` runs from 0, the home screen, to 1, the loading screen.
struct HomeGeom {
    bool wide;
    float margin;
    float right;   // the left side of the line, at the top of the screen
    float art_h;   // the picture above a name
    float tall_h;  // the picture above a name and a description
    float row_top, row_h, pitch;
    float head_y;
    float text_right; // the right end of the rows, from the line or from the screen

    float edge(float y) const { return right - y * kSlope; }
};

HomeGeom home_geom(float vw, float open = 0.0f) {
    HomeGeom g{};
    g.wide = vw >= kWideMin;
    if (g.wide) {
        g.margin = 64.0f;
        g.right = mix_to(vw - 804.0f, vw - 284.0f, open);
        g.art_h = mix_to(904.0f, kLoadingArtH, open);
        g.tall_h = mix_to(656.0f, kLoadingArtH, open);
        g.row_top = 160.0f;
        g.row_h = 80.0f;
        g.pitch = 104.0f;
        g.head_y = 70.0f;
    } else {
        g.margin = 54.0f;
        // A 1:1 screen keeps enough room for the names of the games.
        g.right = mix_to(std::min(vw * 0.603f, vw - 560.0f), vw + kLean + 40.0f, open);
        g.art_h = g.tall_h = mix_to(837.0f, kCompactLoadingArtH, open);
        g.row_top = 144.0f;
        g.row_h = 108.0f;
        g.pitch = 126.0f;
        g.head_y = 70.0f;
    }
    return g;
}

// Fill a rectangle with an image and crop what does not fit.
void draw_cover(GlRenderer& renderer, const Texture& tex, float x, float y, float w, float h, float focus_x, float focus_y,
                Color tint) {
    if (!tex.id || tex.width <= 0 || tex.height <= 0) return;
    const float box = w / h, image = static_cast<float>(tex.width) / static_cast<float>(tex.height);
    const float u = std::min(1.0f, box / image), v = std::min(1.0f, image / box);
    const float u0 = std::clamp(focus_x - u * 0.5f, 0.0f, 1.0f - u), v0 = std::clamp(focus_y - v * 0.5f, 0.0f, 1.0f - v);
    renderer.draw_texture(tex.id, x, y, w, h, tint, u0, v0, u0 + u, v0 + v);
}

const SystemDef* find_system(const std::string& id) {
    for (const auto& def : all_systems()) {
        if (def.id == id) return &def;
    }
    return nullptr;
}

// Box art is tall. The console scene then stays behind it.
bool is_wide_picture(const Texture& tex) { return tex.id && tex.width >= tex.height * 1.2f; }

} // namespace

// The system that gives a list its picture. Continue Playing has the one of its last game.
const SystemDef& RomakaseUi::art_system(const SystemLibrary& lib, const GameEntry* game) const {
    if (!game && lib.def.id == "recent" && !lib.games.empty()) game = &lib.games.front();
    const SystemDef* def = game ? find_system(game->system_id) : nullptr;
    return def ? *def : lib.def;
}

const GameEntry* RomakaseUi::selected_game() const {
    if (systems_.empty() || view_ != ViewMode::Gamelist || filtered_games_.empty()) return nullptr;
    return &systems_[selected_sys_].games[filtered_games_[selected_filtered_pos_]];
}

bool RomakaseUi::has_details() const {
    if (community_.open) return true;
    const GameEntry* game = selected_game();
    return game && (!game->cover_path.empty() || !game->desc.empty());
}

void RomakaseUi::render_art(const Texture& shot, const std::string& scene, float focus_x, float art_h, float open, float light,
                            float slide) {
    const HomeGeom g = home_geom(renderer_.vw(), open);
    const Texture back = textures_.get_async(scene_path(scene), true, true);
    const bool wide_shot = is_wide_picture(shot);
    const Texture& tex = wide_shot ? shot : back;
    const float dim = light * (shot.id && !wide_shot ? 0.35f : 1.0f);
    const float focus = wide_shot ? 0.5f : focus_x;
    float left = -64.0f + kLean; // at the top
    if (g.wide) {
        // The same slice moves between the row of systems and the large picture.
        const float t = std::min(1.0f, std::abs(slide));
        const float right = mix_to(g.right, slide < 0 ? -242.0f + 402.0f : g.right + 372.0f + 402.0f, t);
        left = mix_to(left, slide < 0 ? -242.0f + kLean : g.right + 372.0f + kLean, t);
        const float h = mix_to(art_h, GlRenderer::VH, t), w = right - left;
        renderer_.draw_parallelogram(tex.id, tex.width, tex.height, left + (w - h * kSlope) * 0.5f, h * 0.5f, w, h, focus, 0.5f,
                                     dim, 1.0f, 1.0f, 0.0f, scheme().bg, scheme().selection);
    } else {
        left = 0.0f;
        draw_cover(renderer_, tex, slide * g.right, 0, std::min(g.right, renderer_.vw()), art_h, focus, 0.5f, {dim, dim, dim, 1});
    }
    if (!shot.id || wide_shot || slide != 0.0f) return;
    const float box_h = art_h - 64.0f, box_w = box_h * shot.width / shot.height;
    const float middle = (left + std::min(g.right, renderer_.vw()) - art_h * kSlope * (g.wide ? 1.0f : 0.5f)) * 0.5f;
    renderer_.draw_texture(shot.id, middle - box_w * 0.5f, 32.0f, box_w, box_h, {light, light, light, 1});
}

// The systems beside the selected one, dark, so that the selected one stands out.
void RomakaseUi::render_slices(float open) {
    const Scheme& sc = scheme();
    const HomeGeom g = home_geom(renderer_.vw(), open);
    const int n = static_cast<int>(systems_.size());
    for (int k = 6; k >= -4; --k) {
        const float pos = k + sys_anim_;
        if (k == 0 || pos <= -2.0f || pos >= 4.0f) continue;
        const auto& lib = systems_[wrap_index(selected_sys_ + k, n)];
        const SystemDef& def = art_system(lib);
        if (std::abs(pos) < 1.0f) {
            // On its way out of the large picture.
            render_art({}, def.scene, 0.57f, g.art_h, open, 1.0f - 0.42f * std::abs(pos), pos);
            continue;
        }
        const float left = pos > 0 ? g.right + 372.0f + (pos - 1.0f) * kSlicePitch + open * 900.0f
                                   : -242.0f + (pos + 1.0f) * kSlicePitch - open * 500.0f;
        if (left >= renderer_.vw() || left + kSliceW + kLean <= 0.0f) continue;
        const Texture tex = textures_.get_async(scene_path(def.scene), true, true);
        // A short ring shows a system more than one time. Each copy then has another part of the scene.
        const float focus = std::clamp(def.slice_focus_x + (n < 5 ? 0.2f * (wrap_index(k, 3) - 1) : 0.0f), 0.0f, 1.0f);
        const float x = left + kLean;
        draw_slab(renderer_, x, 0, kSliceW, GlRenderer::VH, sc.selection);
        if (tex.id) {
            renderer_.draw_parallelogram(tex.id, tex.width, tex.height, x + (kSliceW - kLean) * 0.5f, GlRenderer::VH * 0.5f, kSliceW,
                                         GlRenderer::VH, focus, 0.5f, 1.0f, 1.0f, 1.0f, 0.0f, sc.bg, sc.selection);
        }
        draw_slab(renderer_, x, 0, kSliceW, GlRenderer::VH, sc.bg, 0.42f);
    }
}

void RomakaseUi::render_home(float open, float light) {
    if (filtered_games_.empty()) return;
    const float vw = renderer_.vw();
    const HomeGeom g = home_geom(vw, open);
    const auto& sys = systems_[selected_sys_];
    const int n = static_cast<int>(filtered_games_.size());
    const GameEntry* game = selected_game();
    const float art_h = mix_to(g.art_h, g.tall_h, details_anim_);

    // Load the capture of the selected game first, then the ones beside it in the list.
    const auto capture = [&](int pos, bool first) {
        return textures_.get_async(sys.games[filtered_games_[wrap_index(pos, n)]].cover_path, false, false, first);
    };
    Texture shot = game ? capture(selected_filtered_pos_, true) : Texture{};
    for (int d : {1, -1}) capture(selected_filtered_pos_ + d, false);
    if (!game) {
        capture(selected_filtered_pos_, false);
        shown_capture_.clear();
    } else if (shot.id) {
        shown_capture_ = game->cover_path;
    } else if (game->cover_path.empty()) {
        shown_capture_.clear();
    } else if (textures_.has_pending() && !shown_capture_.empty()) {
        shot = textures_.get_async(shown_capture_, false); // Hold the last one for now.
    }

    if (g.wide) {
        render_slices(open);
    } else if (sys_anim_ != 0.0f) {
        const auto& lib = systems_[wrap_index(selected_sys_ + (sys_anim_ > 0 ? -1 : 1), static_cast<int>(systems_.size()))];
        render_art({}, art_system(lib).scene, 0.57f, art_h, open, light, sys_anim_ + (sys_anim_ > 0 ? -1.0f : 1.0f));
    }
    const SystemDef& def = art_system(sys, game);
    render_art(shot, def.scene, def.id == "romakase" ? 0.49f : 0.57f, art_h, open, light, std::clamp(sys_anim_, -1.0f, 1.0f));

    ListPanels panels;
    const std::string count = std::to_string(n) + (n == 1 ? " game" : " games");
    panels.title = game ? game->title : sys.def.name;
    if (game) {
        panels.facts = game->genre;
        if (!game->players.empty()) {
            if (!panels.facts.empty()) panels.facts += ", ";
            panels.facts += game->players + (game->players == "1" ? " player" : " players");
        }
        panels.desc = game->desc;
        if (panels.facts.empty() && (sys.def.id == "recent" || has_details() || !g.wide)) {
            panels.facts = game->last_played > 0
                ? "Played " + format_relative_time(game->last_played, static_cast<std::int64_t>(std::time(nullptr)))
                : "Not played yet";
        }
    } else if (!g.wide) {
        panels.facts = count;
    }
    panels.header = favorites_only_ ? "Favorites" : game || !g.wide ? g.wide ? sys.def.name : sys.def.tag : count;
    panels.selected = selected_filtered_pos_;
    panels.count = n;
    panels.ring = true;
    panels.row = [&](int i) {
        const auto& entry = sys.games[filtered_games_[i]];
        ListRow row{entry.title, entry.favorite ? RowMark::Heart : RowMark::None, {}};
        if (sys.def.id == "recent") {
            if (const SystemDef* from = find_system(entry.system_id)) row.tag = from->tag;
        }
        return row;
    };
    draw_list_panels(panels, open);
}

void RomakaseUi::render_line(float open) {
    const HomeGeom g = home_geom(renderer_.vw(), open);
    if (g.right < renderer_.vw() + kLean) draw_slab(renderer_, g.right, 0, 14.0f, GlRenderer::VH, scheme().accent);
}

float RomakaseUi::fit_title(float size, const std::string& text, float room) {
    if (renderer_.vw() >= kWideMin) return fonts_.fit_display(size, 54, text, room);
    // On a small screen the next step of the pixel grid is half the size, so the steps between help a long name.
    for (const float px : {size, 101.0f, 90.0f, 81.0f, 72.0f, 60.0f}) {
        if (px <= size && fonts_.measure_width(FontWeight::Display, px, text) <= room) return px;
    }
    return 45.0f;
}

void RomakaseUi::draw_list_panels(const ListPanels& list, float open) {
    const Scheme& sc = scheme();
    const float vw = renderer_.vw();
    const HomeGeom g = home_geom(vw, open);
    const float art_h = mix_to(g.art_h, g.tall_h, details_anim_);
    // The list leaves before the picture is over it, and it comes back after a change of the system.
    const float shown = std::clamp(1.0f - 2.5f * open, 0.0f, 1.0f);
    const float rows_alpha = shown * std::clamp(1.0f - std::abs(sys_anim_) * 1.6f, 0.0f, 1.0f);

    // The ground of the text covers the picture on the compact layout and the slices during a move.
    draw_slab(renderer_, -800.0f, art_h, g.edge(art_h) + 800.0f, GlRenderer::VH - art_h, sc.bg);
    if (!g.wide && g.right < vw + kLean) draw_slab(renderer_, g.right, 0, vw + kLean, GlRenderer::VH, sc.bg);

    const Color ink = sc.bright_fg.with_alpha(meta_alpha_), soft = sc.fg.with_alpha(meta_alpha_);
    if (g.wide) {
        const float room = g.right - 326.0f;
        const float px = fit_title(135, list.title, room);
        float y = art_h + 26.0f;
        fonts_.draw_text(renderer_, FontWeight::Display, px, list.title, g.margin, y + px * 0.46f, ink, TextAlign::Left, room);
        y += px * 0.92f + 18.0f;
        const float line_h = fonts_.actual_size(FontWeight::Display, 36) * 1.2f;
        const auto line = [&](const std::string& text, const Color& color) {
            fonts_.draw_text(renderer_, FontWeight::Display, 36, text, g.margin, y + line_h * 0.5f,
                             color.with_alpha(color.a * shown * details_anim_), TextAlign::Left, room);
            y += line_h;
        };
        if (details_anim_ > 0.02f && shown > 0.0f) {
            if (!list.note.empty()) line(list.note, soft);
            const float facts_h = list.facts.empty() ? 0.0f : line_h + 14.0f;
            const int lines = std::max(1, static_cast<int>((GlRenderer::VH - 28.0f - facts_h - y) / line_h));
            if (!list.desc.empty()) {
                for (const auto& text : fonts_.wrap(FontWeight::Display, 36, list.desc, room, lines)) line(text, soft);
                y += 14.0f;
            }
            if (!list.facts.empty()) line(list.facts, ink);
        }
    } else {
        const float room = g.edge(art_h + 100.0f) - g.margin - 12.0f;
        const float px = fit_title(121, list.title, room), to = loading_title_px(list.title);
        const float y = mix_to(art_h + 80.0f, 866.0f, open);
        fonts_.draw_text(renderer_, FontWeight::Display, open > 0 ? mix_to(px, to, open) : px, list.title, g.margin, y, ink,
                         TextAlign::Left, open > 0 ? vw - 2 * g.margin : room);
        const std::string& under = list.facts.empty() ? list.note : list.facts;
        const float under_room = g.edge(1013.0f) - g.margin - 12.0f;
        fonts_.draw_text(renderer_, FontWeight::Display, fit_title(60, under, under_room), under, g.margin, 1013.0f,
                         soft.with_alpha(soft.a * shown), TextAlign::Left, under_room);
    }
    render_line(open);
    if (shown <= 0.0f) return;

    // Above the list: its name on the left, the clock on the right.
    const float head_x = g.right + (g.wide ? 22.0f : 36.0f), head_size = g.wide ? 45.0f : 60.0f;
    const float head_right = g.wide ? g.right + 532.0f : vw - 45.0f;
    // The battery leaves its place first when the name is long.
    const float clock_reserve = std::max(170.0f, fonts_.measure_width(FontWeight::Display, head_size, clock_text()) + 48.0f);
    const float head_w = std::min(fonts_.measure_width(FontWeight::Display, head_size, list.header),
                                  std::max(0.0f, head_right - head_x - clock_reserve));
    const float status_x = draw_status(head_right, g.head_y, head_x + head_w + 24.0f, head_size, shown);
    fonts_.draw_text(renderer_, FontWeight::Display, head_size, list.header, head_x, g.head_y, sc.bright_fg.with_alpha(shown),
                     TextAlign::Left, std::max(0.0f, status_x - head_x - 20.0f));

    draw_rows(list, rows_alpha);
    if (g.wide && list.ring) draw_ring(shown);
}

void RomakaseUi::draw_rows(const ListPanels& list, float alpha) {
    const int n = list.count;
    if (n <= 0 || alpha <= 0.0f) return;
    const Scheme& sc = scheme();
    const float vw = renderer_.vw();
    const HomeGeom g = home_geom(vw);
    // The cursor eases to its row, and a long list scrolls to keep it in the middle.
    const int visible = std::min(n, kListRows);
    const float cursor = std::clamp(list.selected - game_anim_, 0.0f, static_cast<float>(n - 1));
    const float first = std::clamp(cursor - (visible - 1) / 2, 0.0f, static_cast<float>(n - visible));
    const float icon_dx = g.wide ? -7.0f : 10.0f, name_dx = g.wide ? 40.0f : 70.0f, mark = g.wide ? 32.0f : 45.0f;

    const float bar_y = g.row_top + (cursor - first) * g.pitch;
    const float bar_x = g.edge(bar_y) - (g.wide ? 44.0f : 31.0f);
    draw_slab(renderer_, bar_x, bar_y, g.wide && list.ring ? 640.0f - g.row_h * kSlope : vw, g.row_h, sc.accent, alpha);
    draw_icon(renderer_, kPlayIcon, g.edge(bar_y + g.row_h * 0.5f) + icon_dx, bar_y + g.row_h * 0.5f, g.wide ? 36.0f : 60.0f,
              sc.bg.with_alpha(alpha));

    for (int i = static_cast<int>(first); i <= static_cast<int>(std::ceil(first)) + visible - 1 && i < n; ++i) {
        const float row = i - first;
        const float fade = alpha * std::clamp(std::min(row + 1.0f, visible - row), 0.0f, 1.0f);
        if (fade <= 0.05f) continue;
        const ListRow item = list.row(i);
        const float under = std::clamp(1.0f - 2.0f * std::abs(i - cursor), 0.0f, 1.0f); // 1 on the bar
        const float y = g.row_top + row * g.pitch + g.row_h * 0.5f;
        const Color ink = mix(sc.fg, sc.bg, under > 0.0f ? 1.0f : 0.0f).with_alpha(fade);
        const float x = g.edge(y) + name_dx + (g.wide ? 0.0f : 11.0f * under);
        float right = g.wide && list.ring ? g.edge(y) + 540.0f : vw - 45.0f;
        if (!item.tag.empty() && g.wide) {
            fonts_.draw_text(renderer_, FontWeight::Display, 36, item.tag, right, y, ink, TextAlign::Right);
            right -= fonts_.measure_width(FontWeight::Display, 36, item.tag) + 18.0f;
        }
        if (item.mark != RowMark::None) {
            right -= mark + 4.0f;
            if (item.mark == RowMark::Heart) draw_icon(renderer_, kHeartIcon, right, y, mark, ink);
            else if (item.mark == RowMark::Check) draw_icon(renderer_, kCheck, right - 8.0f, y, mark, ink);
            else draw_icon(renderer_, kDown, right, y, mark, ink);
            right -= 18.0f;
        }
        // A long name does not grow under the cursor.
        float size = g.wide ? 45.0f : 72.0f;
        const float large = g.wide ? 54.0f : 81.0f;
        if (i == list.selected && fonts_.measure_width(FontWeight::Display, large, item.title) <= right - x) size = large;
        else if (!g.wide && fonts_.measure_width(FontWeight::Display, size, item.title) > right - x) size = 60.0f;
        fonts_.draw_text(renderer_, FontWeight::Display, size, item.title, x, y, ink, TextAlign::Left, right - x);
    }
}

// The names of the systems on both sides, and one pin for each system. The current pin is taller.
void RomakaseUi::draw_ring(float alpha) {
    const int n = static_cast<int>(systems_.size());
    if (n < 2) return;
    const Scheme& sc = scheme();
    const HomeGeom g = home_geom(renderer_.vw());
    constexpr float kY = 896.0f, kSize = 36.0f, kPinH = 36.0f;
    const float left = g.edge(kY) + 40.0f, right = left + 536.0f;
    const std::string before = "< " + systems_[wrap_index(selected_sys_ - 1, n)].def.tag;
    const std::string after = systems_[wrap_index(selected_sys_ + 1, n)].def.tag + " >";
    fonts_.draw_text(renderer_, FontWeight::Display, kSize, before, left, kY, sc.fg.with_alpha(alpha));
    fonts_.draw_text(renderer_, FontWeight::Display, kSize, after, right, kY, sc.fg.with_alpha(alpha), TextAlign::Right);

    const float side = std::max(190.0f, std::max(fonts_.measure_width(FontWeight::Display, kSize, before),
                                                 fonts_.measure_width(FontWeight::Display, kSize, after)) + 20.0f);
    const float px = 1.0f / renderer_.dpi_scale();
    const float pitch = std::floor(std::min(20.0f, (536.0f - 2 * side) / n) / px) * px;
    if (pitch < 4 * px) return;
    const float gap = std::max(px, std::round(pitch * 0.3f / px) * px);
    const float x = (left + right - n * pitch + gap) * 0.5f, bottom = kY + kPinH * 0.5f;
    for (int i = 0; i < n; ++i) {
        const bool on = i == selected_sys_;
        const float h = on ? kPinH : 20.0f;
        draw_slab(renderer_, x + i * pitch + h * kSlope * 0.5f, bottom - h, pitch - gap, h, on ? sc.accent : sc.muted, alpha);
    }
}

// The hints stand under the list, on the right of the line.
void RomakaseUi::draw_list_hints(const std::vector<Hint>& hints) {
    const float vw = renderer_.vw();
    const HomeGeom g = home_geom(vw);
    const float y = g.wide ? 1002.0f : 995.0f;
    const float x = g.edge(y) + (g.wide ? 44.0f : 52.0f);
    const bool ring = !community_.open && !systems_.empty();
    draw_hint_row(renderer_, fonts_, scheme(), hints, x, y, g.wide ? 36.0f : 60.0f, (g.wide && ring ? x + 560.0f : vw - 30.0f) - x);
}

// A bar on the edge between the picture and the description.
void RomakaseUi::draw_list_progress(float part) {
    const HomeGeom g = home_geom(renderer_.vw());
    const float y = mix_to(g.art_h, g.tall_h, details_anim_) - 16.0f, w = g.edge(y) + 20.0f;
    draw_slab(renderer_, -20.0f, y, w, 16.0f, scheme().selection);
    draw_slab(renderer_, -20.0f, y, w * std::clamp(part, 0.0f, 1.0f), 16.0f, scheme().accent);
}

void RomakaseUi::render_empty_state() {
    const Scheme& sc = scheme();
    const float vw = renderer_.vw();
    const HomeGeom g = home_geom(vw);
    render_art({}, "sushi-bar", 0.49f, g.art_h, 0.0f, 1.0f, 0.0f);

    ListPanels panels;
    panels.title = kids_mode_ ? "No games for kids" : "No games yet";
    panels.header = "Add games";
    if (kids_mode_) panels.header = "Kids mode";
    if (!g.wide) panels.facts = kids_mode_ ? "Pick them in the menu" : "Copy them with Web Drop";
    draw_list_panels(panels);

    // The code and the address of Web Drop, in the place of the list.
    std::string how = "Open Menu, then Connections, then Remote access to turn on Web Drop.";
    if (kids_mode_) how = "Open Menu, then Players, then Kids mode to pick games.";
    else if (!webdrop_code_.empty()) how = "Scan the code, or open " + webdrop_url() + " and type " + webdrop_code_ + ".";
    const bool qr = webdrop_qr_.size > 0 && !kids_mode_;
    const float size = g.wide ? 45.0f : 60.0f, line_h = fonts_.actual_size(FontWeight::Display, size) * 1.2f;
    float y = g.row_top + 20.0f;
    if (qr) {
        const float box = g.wide ? 440.0f : std::min(400.0f, vw - g.right - 90.0f);
        render_qr_box(webdrop_qr_, g.right + 60.0f + box * 0.5f, y + box * 0.5f, box);
        y += box + 50.0f;
    }
    const float x = g.edge(y) + (g.wide ? 40.0f : 40.0f);
    for (const auto& line : fonts_.wrap(FontWeight::Display, size, how, (g.wide ? g.right + 700.0f : vw - 40.0f) - x, 6)) {
        fonts_.draw_text(renderer_, FontWeight::Display, size, line, x, y, sc.fg);
        y += line_h;
    }
}

void RomakaseUi::begin_loading(const LaunchRequest& req) {
    loading_ = {};
    loading_.from_search = req.from_search;
    view_ = ViewMode::Gamelist;
    meta_alpha_ = 1.0f;
    sys_anim_ = game_anim_ = 0.0f;
    // After a search, these pictures are not in memory yet. The game starts at the same time.
    const auto& sys = systems_[selected_sys_];
    const auto& game = sys.games[filtered_games_[selected_filtered_pos_]];
    if (!is_wide_picture(textures_.get_sync(game.cover_path, false))) {
        textures_.get_sync(scene_path(art_system(sys, &game).scene), true, true);
    }

    // Show the default buttons only. Leave out an action when romakase.conf changes its button.
    const auto is_default = [&](const char* action) {
        for (const char* name : {"enable", action}) {
            const std::string key = std::string("hotkeys.") + name;
            if (!conf_.get("global", "", key).empty() || !conf_.get(req.system_id, "", key).empty() ||
                !conf_.get(req.system_id, req.rom_filename, key).empty()) return false;
        }
        return true;
    };
    std::string ext = fs::path(req.rom_filename).extension().string();
    for (char& c : ext) c = static_cast<char>(std::tolower(static_cast<unsigned char>(c)));
    const bool native = ext == ".love" || ext == ".b2d";
    const char* handheld = std::getenv("ROMAKASE_HANDHELD");
    loading_.menu_button = !native && handheld && std::string_view(handheld) == "1";
    loading_.game_menu = !native && (loading_.menu_button || is_default("menu"));
    loading_.quit_hint = native || is_default("exit");
}

float RomakaseUi::loading_title_px(const std::string& title) {
    const float vw = renderer_.vw();
    return fonts_.fit_display(vw < kWideMin ? 182 : 135, 54, title, vw - 2 * home_geom(vw).margin);
}

void RomakaseUi::render_loading(float seconds) {
    const Scheme& sc = scheme();
    const float vw = renderer_.vw();
    const float rest = 1.0f - std::min(1.0f, seconds / kLoadingOpen);
    const float eased = 1.0f - rest * rest * rest * rest;
    // The list was not on the screen before a start from the search. The picture then only gets brighter.
    const float open = loading_.from_search ? 1.0f : eased;
    render_home(open, loading_.from_search ? eased : 1.0f);

    const HomeGeom g = home_geom(vw, open);
    const float alpha = std::clamp(open * 2.0f - 1.0f, 0.0f, 1.0f);
    const Hint menu{loading_.menu_button ? "M" : "SELECT + A", "Game Menu"}, quit{"SELECT + START", "Quit"};
    if (g.wide) {
        // The light runs over nine tiles in the slant of the line.
        constexpr int kTiles = 9;
        constexpr float kTilesPerSecond = 1.0f / 0.16f, kY = 642.0f;
        const float x = g.right - 60.0f;
        fonts_.draw_text(renderer_, FontWeight::Display, 54, "Loading", x, 587.0f, sc.bright_fg.with_alpha(alpha));
        const int head = static_cast<int>(seconds * kTilesPerSecond) % kTiles;
        for (int i = 0; i < kTiles; ++i) {
            const Color ink = i == head ? sc.accent : i == wrap_index(head - 1, kTiles) ? sc.muted : sc.selection;
            draw_slab(renderer_, x + 6.0f + i * 32.0f, kY, 24.0f, 60.0f, ink, alpha);
        }
        float y = 886.0f;
        for (const bool on : {loading_.game_menu, loading_.quit_hint}) {
            const Hint& hint = y == 886.0f && loading_.game_menu ? menu : quit;
            if (!on) continue;
            draw_hint_row(renderer_, fonts_, sc, {hint}, g.right - 136.0f, y, 36, vw - g.right + 126.0f, alpha);
            y += 72.0f;
        }
        return;
    }

    // The tiles of the boot splash run along the lower edge of the picture, from side to side.
    constexpr float kTrail = 12, kTilesPerSecond = 44, kHintY = 1012.0f;
    const float unit = renderer_.tile_unit(6);
    const int tiles = static_cast<int>(std::ceil(vw / (6 * unit))) + 1;
    renderer_.draw_tiles(-2 * unit, mix_to(g.art_h, g.tall_h, details_anim_) + 5 * unit, tiles, unit,
                         std::fmod(seconds * kTilesPerSecond, tiles + kTrail), kTrail, sc, alpha);
    const float status_w = fonts_.measure_width(FontWeight::Display, 40, "Loading");
    fonts_.draw_text(renderer_, FontWeight::Display, 40, "Loading", vw - g.margin, kHintY, sc.fg.with_alpha(alpha), TextAlign::Right);
    const float end = vw - g.margin - status_w - 40.0f;
    float x = g.margin;
    if (loading_.game_menu) x = draw_hint_row(renderer_, fonts_, sc, {menu}, x, kHintY, 40, end - x, alpha);
    if (loading_.quit_hint) draw_hint_row(renderer_, fonts_, sc, {quit}, x, kHintY, 40, end - x, alpha);
}

} // namespace rk
