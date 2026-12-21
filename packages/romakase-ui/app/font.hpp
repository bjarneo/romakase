#pragma once

#include "gl_api.hpp"
#include "types.hpp"

#include <array>
#include <cstdint>
#include <ft2build.h>
#include FT_FREETYPE_H
#include <string>
#include <unordered_map>
#include <vector>

namespace rk {

class GlRenderer;

enum class FontWeight {
    Regular,
    Medium,
    Bold,
};

enum class TextAlign {
    Left,
    Center,
    Right,
};

class FontManager {
public:
    FontManager();
    ~FontManager();

    FontManager(const FontManager&) = delete;
    FontManager& operator=(const FontManager&) = delete;

    bool init(const std::string& fonts_dir);
    void set_dpi_scale(float scale);
    float readability_boost() const;

    float measure_width(FontWeight weight, float virtual_px, const std::string& utf8);
    std::string ellipsize(FontWeight weight, float virtual_px, const std::string& utf8, float max_width);

    void draw_text(
        GlRenderer& renderer,
        FontWeight weight,
        float virtual_px,
        const std::string& utf8,
        float x,
        float y_center,
        Color color,
        TextAlign align = TextAlign::Left,
        float max_width = 0.0f);

    void draw_text_rotated(
        GlRenderer& renderer,
        FontWeight weight,
        float virtual_px,
        const std::string& utf8,
        float cx,
        float cy,
        float angle_rad,
        Color color,
        float max_width = 0.0f);

private:
    int pixel_size(float virtual_px) const;
    struct Glyph {
        float u0 = 0, v0 = 0, u1 = 0, v1 = 0;
        int w = 0, h = 0;
        int bearing_x = 0, bearing_y = 0;
        float advance = 0;
    };

    struct FontAtlas {
        GLuint tex = 0;
        int width = 512;
        int height = 512;
        int pen_x = 1;
        int pen_y = 1;
        int row_h = 0;
        int pixel_size = 24;
        int face_idx = 0;
        float ascender = 0;
        float descender = 0;
        FT_Face face = nullptr;
        std::array<Glyph, 128> ascii_glyphs{};
        std::array<bool, 128> ascii_loaded{};
        std::unordered_map<uint32_t, Glyph> glyphs;
    };

    void ensure_face_px(FT_Face face, int physical_px);
    FontAtlas* get_atlas(FontWeight weight, int physical_px, GlRenderer* renderer = nullptr);
    const Glyph* get_glyph(FontAtlas& atlas, uint32_t codepoint, GlRenderer* renderer = nullptr);
    float prepare_glyphs(FontAtlas& atlas, float inv_scale, const std::string& utf8,
                         float max_width, GlRenderer* renderer);
    static uint32_t next_utf8(const std::string& s, size_t& i);

    FT_Library ft_ = nullptr;
    FT_Face faces_[3] = {nullptr, nullptr, nullptr};
    int face_px_[3] = {0, 0, 0};
    float dpi_scale_ = 1.0f;
    std::unordered_map<uint64_t, FontAtlas> atlases_;
    std::vector<const Glyph*> scratch_glyphs_;
};

} // namespace rk
