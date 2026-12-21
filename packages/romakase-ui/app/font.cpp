#include "font.hpp"
#include "gl_renderer.hpp"

#include <cmath>
#include <filesystem>
#include <vector>

namespace fs = std::filesystem;

namespace rk {

FontManager::FontManager() {
    scratch_glyphs_.reserve(128);
}

FontManager::~FontManager() {
    for (auto& [k, a] : atlases_) {
        if (a.tex) glDeleteTextures(1, &a.tex);
    }
    atlases_.clear();
    for (auto& f : faces_) {
        if (f) FT_Done_Face(f);
        f = nullptr;
    }
    if (ft_) FT_Done_FreeType(ft_);
}

static std::string find_font_file(const std::string& dir, const char* weight_name) {
    std::error_code ec;
    const std::string names[] = {
        std::string("JetBrainsMono-") + weight_name + ".ttf",
        std::string("JetBrainsMonoNerdFont-") + weight_name + ".ttf",
        std::string("JetBrainsMonoNL-") + weight_name + ".ttf",
    };
    const std::string dirs[] = {
        dir,
        "/usr/share/fonts/TTF",
        "/usr/share/fonts/jetbrains-mono",
        "/usr/share/fonts/OTF",
    };
    for (const auto& d : dirs) {
        for (const auto& n : names) {
            fs::path p = fs::path(d) / n;
            if (fs::is_regular_file(p, ec)) return p.string();
        }
    }
    const char* fallbacks[] = {
        "/usr/share/fonts/TTF/DejaVuSansMono.ttf",
        "/usr/share/fonts/Adwaita/AdwaitaMono-Regular.ttf",
        "/usr/share/fonts/liberation/LiberationMono-Regular.ttf",
        "/usr/share/fonts/noto/NotoSansMono-Regular.ttf",
    };
    for (const char* f : fallbacks) {
        if (fs::is_regular_file(f, ec)) return f;
    }
    return {};
}

bool FontManager::init(const std::string& fonts_dir) {
    if (FT_Init_FreeType(&ft_) != 0) return false;
    const char* weights[3] = {"Regular", "Medium", "Bold"};
    for (int i = 0; i < 3; ++i) {
        std::string path = find_font_file(fonts_dir, weights[i]);
        if (!path.empty()) {
            FT_New_Face(ft_, path.c_str(), 0, &faces_[i]);
        }
    }
    if (!faces_[0]) return false;
    for (int i = 1; i < 3; ++i) {
        if (!faces_[i]) {
            FT_Reference_Face(faces_[0]);
            faces_[i] = faces_[0];
        }
    }
    return true;
}

void FontManager::set_dpi_scale(float scale) {
    dpi_scale_ = std::clamp(scale, 0.25f, 3.0f);
}

void FontManager::ensure_face_px(FT_Face face, int physical_px) {
    int idx = -1;
    for (int i = 0; i < 3; ++i) {
        if (faces_[i] == face) {
            idx = i;
            break;
        }
    }
    if (idx >= 0 && face_px_[idx] == physical_px) return;
    FT_Set_Pixel_Sizes(face, 0, static_cast<FT_UInt>(physical_px));
    for (int i = 0; i < 3; ++i) {
        if (faces_[i] == face) face_px_[i] = physical_px;
    }
}

uint32_t FontManager::next_utf8(const std::string& s, size_t& i) {
    unsigned char c = static_cast<unsigned char>(s[i]);
    if (c < 0x80) {
        ++i;
        return c;
    }
    uint32_t cp = 0;
    int extra = 0;
    if ((c & 0xE0) == 0xC0) { cp = c & 0x1F; extra = 1; }
    else if ((c & 0xF0) == 0xE0) { cp = c & 0x0F; extra = 2; }
    else if ((c & 0xF8) == 0xF0) { cp = c & 0x07; extra = 3; }
    else { ++i; return '?'; }
    ++i;
    for (int k = 0; k < extra && i < s.size(); ++k) {
        unsigned char cc = static_cast<unsigned char>(s[i]);
        if ((cc & 0xC0) != 0x80) break;
        cp = (cp << 6) | (cc & 0x3F);
        ++i;
    }
    return cp;
}

FontManager::FontAtlas* FontManager::get_atlas(FontWeight weight, int physical_px, GlRenderer* renderer) {
    physical_px = std::clamp(physical_px, 10, 144);
    int w_idx = static_cast<int>(weight);
    uint64_t key = (static_cast<uint64_t>(w_idx) << 32) | static_cast<uint64_t>(physical_px);
    auto it = atlases_.find(key);
    if (it != atlases_.end()) return &it->second;

    FT_Face face = faces_[w_idx];
    if (!face) return nullptr;

    FontAtlas atlas;
    atlas.face = face;
    atlas.face_idx = w_idx;
    atlas.pixel_size = physical_px;
    // Compact atlas sizes: 512x512 (256 KiB) for <= 36px, 1024x512 (512 KiB) for display titles.
    atlas.width = (physical_px > 36) ? 1024 : 512;
    atlas.height = 512;

    ensure_face_px(face, physical_px);
    atlas.ascender = static_cast<float>(face->size->metrics.ascender) / 64.0f;
    atlas.descender = static_cast<float>(face->size->metrics.descender) / 64.0f;

    if (renderer) renderer->flush_batch();
    GLint prev_tex = 0;
    if (!renderer) glGetIntegerv(GL_TEXTURE_BINDING_2D, &prev_tex);
    glGenTextures(1, &atlas.tex);
    glActiveTexture(GL_TEXTURE0);
    glBindTexture(GL_TEXTURE_2D, atlas.tex);
    glPixelStorei(GL_UNPACK_ALIGNMENT, 1);
    std::vector<uint8_t> zeros(static_cast<size_t>(atlas.width) * static_cast<size_t>(atlas.height), 0);
    glTexImage2D(GL_TEXTURE_2D, 0, GL_R8, atlas.width, atlas.height, 0, GL_RED, GL_UNSIGNED_BYTE, zeros.data());
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR);
    if (renderer) {
        glBindTexture(GL_TEXTURE_2D, 0);
        renderer->invalidate_texture_binding();
    } else {
        glBindTexture(GL_TEXTURE_2D, static_cast<GLuint>(prev_tex));
    }

    auto [inserted, _] = atlases_.emplace(key, std::move(atlas));
    return &inserted->second;
}

const FontManager::Glyph* FontManager::get_glyph(FontAtlas& atlas, uint32_t codepoint, GlRenderer* renderer) {
    if (codepoint < 128) {
        if (atlas.ascii_loaded[codepoint]) return &atlas.ascii_glyphs[codepoint];
    } else {
        auto it = atlas.glyphs.find(codepoint);
        if (it != atlas.glyphs.end()) return &it->second;
    }

    ensure_face_px(atlas.face, atlas.pixel_size);
    if (FT_Load_Char(atlas.face, codepoint, FT_LOAD_RENDER) != 0) {
        if (codepoint != '?' && FT_Load_Char(atlas.face, '?', FT_LOAD_RENDER) != 0) return nullptr;
    }

    FT_GlyphSlot slot = atlas.face->glyph;
    int bw = static_cast<int>(slot->bitmap.width);
    int bh = static_cast<int>(slot->bitmap.rows);

    if (atlas.pen_x + bw + 2 >= atlas.width) {
        atlas.pen_x = 1;
        atlas.pen_y += atlas.row_h + 2;
        atlas.row_h = 0;
    }
    if (atlas.pen_y + bh + 2 >= atlas.height) {
        return nullptr;
    }

    if (bw > 0 && bh > 0) {
        if (renderer) renderer->flush_batch();
        GLint prev_tex = 0;
        if (!renderer) glGetIntegerv(GL_TEXTURE_BINDING_2D, &prev_tex);
        glActiveTexture(GL_TEXTURE0);
        glBindTexture(GL_TEXTURE_2D, atlas.tex);
        glPixelStorei(GL_UNPACK_ALIGNMENT, 1);
        glTexSubImage2D(GL_TEXTURE_2D, 0, atlas.pen_x, atlas.pen_y, bw, bh,
                        GL_RED, GL_UNSIGNED_BYTE, slot->bitmap.buffer);
        if (renderer) {
            glBindTexture(GL_TEXTURE_2D, 0);
            renderer->invalidate_texture_binding();
        } else {
            glBindTexture(GL_TEXTURE_2D, static_cast<GLuint>(prev_tex));
        }
    }

    Glyph g;
    g.u0 = static_cast<float>(atlas.pen_x) / static_cast<float>(atlas.width);
    g.v0 = static_cast<float>(atlas.pen_y) / static_cast<float>(atlas.height);
    g.u1 = static_cast<float>(atlas.pen_x + bw) / static_cast<float>(atlas.width);
    g.v1 = static_cast<float>(atlas.pen_y + bh) / static_cast<float>(atlas.height);
    g.w = bw;
    g.h = bh;
    g.bearing_x = slot->bitmap_left;
    g.bearing_y = slot->bitmap_top;
    g.advance = static_cast<float>(slot->advance.x) / 64.0f;

    atlas.pen_x += bw + 2;
    atlas.row_h = std::max(atlas.row_h, bh);

    if (codepoint < 128) {
        atlas.ascii_glyphs[codepoint] = g;
        atlas.ascii_loaded[codepoint] = true;
        return &atlas.ascii_glyphs[codepoint];
    }
    auto [ins, _] = atlas.glyphs.emplace(codepoint, g);
    return &ins->second;
}

float FontManager::readability_boost() const {
    // Apply the full adjustment at 480 lines and none at 900 lines or above.
    return std::clamp((900.0f - dpi_scale_ * GlRenderer::VH) / 420.0f, 0.0f, 1.0f);
}

int FontManager::pixel_size(float virtual_px) const {
    const float boost = virtual_px >= 40 ? 0.16f : 0.32f;
    const float pixels = virtual_px * dpi_scale_ * (1 + boost * readability_boost());
    return std::max(10, static_cast<int>(std::lround(pixels)));
}

float FontManager::measure_width(FontWeight weight, float virtual_px, const std::string& utf8) {
    int phys = pixel_size(virtual_px);
    FontAtlas* atlas = get_atlas(weight, phys);
    if (!atlas) return 0.0f;
    float inv_scale = 1.0f / dpi_scale_;
    float w = 0.0f;
    size_t i = 0;
    while (i < utf8.size()) {
        uint32_t cp = next_utf8(utf8, i);
        const Glyph* g = get_glyph(*atlas, cp);
        if (g) w += g->advance * inv_scale;
    }
    return w;
}

std::string FontManager::ellipsize(FontWeight weight, float virtual_px, const std::string& utf8, float max_width) {
    if (max_width <= 0.0f) return utf8;
    int phys = pixel_size(virtual_px);
    FontAtlas* atlas = get_atlas(weight, phys);
    if (!atlas) return utf8;
    float inv_scale = 1.0f / dpi_scale_;

    float total_w = 0.0f;
    size_t i = 0;
    while (i < utf8.size()) {
        uint32_t cp = next_utf8(utf8, i);
        const Glyph* g = get_glyph(*atlas, cp);
        if (g) total_w += g->advance * inv_scale;
    }
    if (total_w <= max_width) return utf8;

    const Glyph* dot_g = get_glyph(*atlas, '.');
    float dots_w = dot_g ? (dot_g->advance * 3.0f * inv_scale) : 0.0f;
    if (dots_w >= max_width) return "...";

    float w = 0.0f;
    i = 0;
    size_t last_good = 0;
    while (i < utf8.size()) {
        size_t next_i = i;
        uint32_t cp = next_utf8(utf8, next_i);
        const Glyph* g = get_glyph(*atlas, cp);
        float adv = g ? g->advance * inv_scale : 0.0f;
        if (w + adv + dots_w > max_width) break;
        w += adv;
        last_good = next_i;
        i = next_i;
    }
    while (last_good > 0 && utf8[last_good - 1] == ' ') --last_good;
    return utf8.substr(0, last_good) + "...";
}

float FontManager::prepare_glyphs(FontAtlas& atlas, float inv_scale, const std::string& utf8,
                                  float max_width, GlRenderer* renderer) {
    scratch_glyphs_.clear();
    float total_w = 0.0f;
    size_t i = 0;
    while (i < utf8.size()) {
        uint32_t cp = next_utf8(utf8, i);
        const Glyph* g = get_glyph(atlas, cp, renderer);
        if (!g) continue;
        scratch_glyphs_.push_back(g);
        total_w += g->advance * inv_scale;
    }

    if (max_width > 0.0f && total_w > max_width) {
        const Glyph* dot_g = get_glyph(atlas, '.', renderer);
        float dot_adv = dot_g ? (dot_g->advance * inv_scale) : 0.0f;
        float dots_w = dot_adv * 3.0f;

        if (dots_w >= max_width || !dot_g) {
            scratch_glyphs_.clear();
            total_w = 0.0f;
            if (dot_g) {
                for (int k = 0; k < 3; ++k) scratch_glyphs_.push_back(dot_g);
                total_w = dots_w;
            }
            return total_w;
        }

        const Glyph* space_g = get_glyph(atlas, ' ', renderer);
        while (!scratch_glyphs_.empty() && total_w + dots_w > max_width) {
            total_w -= scratch_glyphs_.back()->advance * inv_scale;
            scratch_glyphs_.pop_back();
        }
        while (!scratch_glyphs_.empty() && scratch_glyphs_.back() == space_g) {
            total_w -= scratch_glyphs_.back()->advance * inv_scale;
            scratch_glyphs_.pop_back();
        }
        for (int k = 0; k < 3; ++k) scratch_glyphs_.push_back(dot_g);
        total_w += dots_w;
    }

    return total_w;
}

void FontManager::draw_text(
    GlRenderer& renderer,
    FontWeight weight,
    float virtual_px,
    const std::string& utf8,
    float x,
    float y_center,
    Color color,
    TextAlign align,
    float max_width) {
    if (utf8.empty()) return;
    int phys = pixel_size(virtual_px);
    FontAtlas* atlas = get_atlas(weight, phys, &renderer);
    if (!atlas) return;

    float inv_scale = 1.0f / dpi_scale_;
    float total_w = prepare_glyphs(*atlas, inv_scale, utf8, max_width, &renderer);
    if (scratch_glyphs_.empty()) return;

    float start_x = x;
    if (align == TextAlign::Center) start_x = x - total_w * 0.5f;
    else if (align == TextAlign::Right) start_x = x - total_w;

    float baseline_y = y_center + (atlas->ascender + atlas->descender) * 0.5f * inv_scale;
    // Align the whole run once. Keep the hinted glyphs at their raster size.
    baseline_y = std::round(baseline_y * dpi_scale_) * inv_scale;
    float pen_x = std::round(start_x * dpi_scale_) * inv_scale;
    for (const Glyph* g : scratch_glyphs_) {
        if (g->w > 0 && g->h > 0) {
            float gx = pen_x + static_cast<float>(g->bearing_x) * inv_scale;
            float gy = baseline_y - static_cast<float>(g->bearing_y) * inv_scale;
            float gw = static_cast<float>(g->w) * inv_scale;
            float gh = static_cast<float>(g->h) * inv_scale;
            renderer.draw_glyph(atlas->tex, gx, gy, gw, gh, g->u0, g->v0, g->u1, g->v1, color);
        }
        pen_x += g->advance * inv_scale;
    }
}

void FontManager::draw_text_rotated(
    GlRenderer& renderer,
    FontWeight weight,
    float virtual_px,
    const std::string& utf8,
    float cx,
    float cy,
    float angle_rad,
    Color color,
    float max_width) {
    if (utf8.empty()) return;
    int phys = pixel_size(virtual_px);
    FontAtlas* atlas = get_atlas(weight, phys, &renderer);
    if (!atlas) return;

    float inv_scale = 1.0f / dpi_scale_;
    float total_w = prepare_glyphs(*atlas, inv_scale, utf8, max_width, &renderer);
    if (scratch_glyphs_.empty()) return;

    float cos_a = std::cos(angle_rad);
    float sin_a = std::sin(angle_rad);
    float local_baseline = (atlas->ascender + atlas->descender) * 0.5f * inv_scale;
    float local_pen_x = -total_w * 0.5f;

    for (const Glyph* g : scratch_glyphs_) {
        if (g->w > 0 && g->h > 0) {
            float gw = static_cast<float>(g->w) * inv_scale;
            float gh = static_cast<float>(g->h) * inv_scale;
            float lx = local_pen_x + static_cast<float>(g->bearing_x) * inv_scale + gw * 0.5f;
            float ly = local_baseline - static_cast<float>(g->bearing_y) * inv_scale + gh * 0.5f;
            float wx = cx + lx * cos_a - ly * sin_a;
            float wy = cy + lx * sin_a + ly * cos_a;
            renderer.draw_glyph_rotated(atlas->tex, wx, wy, gw, gh, angle_rad,
                                        g->u0, g->v0, g->u1, g->v1, color);
        }
        local_pen_x += g->advance * inv_scale;
    }
}

} // namespace rk
