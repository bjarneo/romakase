#pragma once

#include "types.hpp"

#include <GLES3/gl3.h>
#include <cstdint>
#include <string>

namespace rk {

class GlRenderer {
public:
    static constexpr float VW = 1920.0f;
    static constexpr float VH = 1080.0f;
    static constexpr float SLOPE = 0.22f;

    GlRenderer();
    ~GlRenderer();

    GlRenderer(const GlRenderer&) = delete;
    GlRenderer& operator=(const GlRenderer&) = delete;

    bool init();
    void begin_frame(int win_w, int win_h, Color clear_color);
    float dpi_scale() const { return scale_; }
    float vw() const { return vw_; }
    float vh() const { return VH; }

    // Animated Bayer-8x8 dithered pixel field ported from build-pixel-field.py.
    void draw_pixel_field(float time_sec, Color accent, float opacity = 0.26f);

    // Full-window horizontal 1px rule at virtual y.
    void draw_full_rule(float y, float thickness, Color color);

    // Solid or rounded rectangle in virtual 1920x1080 coordinates.
    void draw_rect(float x, float y, float w, float h, Color color, float radius = 0.0f);
    void draw_rect_outline(float x, float y, float w, float h, float border, Color color);

    // Textured RGBA quad (e.g., monochrome logo tinted by color).
    void draw_texture(GLuint tex, float x, float y, float w, float h, Color tint,
                      float u0 = 0.0f, float v0 = 0.0f, float u1 = 1.0f, float v1 = 1.0f);

    // Single-channel R8 font glyph.
    void draw_glyph(GLuint tex, float x, float y, float w, float h,
                    float u0, float v0, float u1, float v1, Color color);
    void draw_glyph_rotated(GLuint tex, float cx, float cy, float w, float h, float angle_rad,
                            float u0, float v0, float u1, float v1, Color color);

    // Skewed parallelogram tile (slope 0.22) with upright counter-skewed image cover sampling.
    void draw_parallelogram(
        GLuint tex, int tex_w, int tex_h,
        float cx, float cy, float inner_w, float h,
        float focus_x, float focus_y,
        float brightness, float saturation, float opacity,
        float border_px, Color border_color, Color fallback_fill);

    // Skewed parallelogram slat sampling a shared 1920x351 panoramic strip.
    void draw_parallelogram_strip(
        GLuint tex, int tex_w, int tex_h,
        float cx, float cy, float inner_w, float h,
        float band_cy, float strip_focus_y,
        float opacity, float border_px, Color border_color, Color fallback_fill);

    // Snap the arcade letters to whole display pixels.
    void draw_wordmark(float x, float y_center, float height,
                       Color top_color, Color bottom_color, Color shadow_color,
                       bool centered = false, bool mark_only = false);

    // Capture current framebuffer to PNG file.
    bool save_screenshot(const std::string& path) const;

private:
    static GLuint compile_shader(GLenum type, const char* src);
    static GLuint link_program(const char* vs, const char* fs);
    void build_noise_textures();
    void to_ndc(float vx, float vy, float& nx, float& ny) const;

    int win_w_ = 1920;
    int win_h_ = 1080;
    float vw_ = 1920.0f;
    float scale_ = 1.0f;
    float off_x_ = 0.0f;
    float off_y_ = 0.0f;

    GLuint quad_prog_ = 0;
    GLuint para_prog_ = 0;
    GLuint field_prog_ = 0;

    GLuint vao_ = 0;
    GLuint vbo_ = 0;
    GLuint noise_tex_ = 0;
    GLuint hash_tex_ = 0;
    GLuint wordmark_tex_ = 0;
};

} // namespace rk
