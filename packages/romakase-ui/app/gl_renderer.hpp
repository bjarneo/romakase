#pragma once

#include "gl_api.hpp"
#include "types.hpp"

#include <cstdint>
#include <string>
#include <vector>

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

    bool init(bool overlay_only = false);
    void begin_frame(int win_w, int win_h, Color clear_color);
    // Prepares virtual coordinate projection and GL blend state WITHOUT clearing the framebuffer
    // (used to render HUD and in-game pause menu directly over the live game frame).
    void begin_overlay(int win_w, int win_h);
    void end_frame();
    void flush_batch();
    void invalidate_texture_binding() { active_tex0_ = 0; }
    float dpi_scale() const { return scale_; }
    float vw() const { return vw_; }
    float vh() const { return VH; }

    // Animated Bayer-8x8 dithered pixel field rendered at native 192x108 grid into an FBO.
    void draw_pixel_field(float time_sec, Color accent, float opacity = 0.26f);

    // Full-window horizontal 1px rule at virtual y.
    void draw_full_rule(float y, float thickness, Color color);

    // Solid or rounded rectangle in virtual coordinates.
    void draw_rect(float x, float y, float w, float h, Color color, float radius = 0.0f);
    void draw_rect_outline(float x, float y, float w, float h, float border, Color color);

    // Textured RGBA quad (e.g., monochrome logo tinted by color).
    void draw_texture(GLuint tex, float x, float y, float w, float h, Color tint,
                      float u0 = 0.0f, float v0 = 0.0f, float u1 = 1.0f, float v1 = 1.0f);

    // Single-channel R8 font glyph (batched by atlas texture).
    void draw_glyph(GLuint tex, float x, float y, float w, float h,
                    float u0, float v0, float u1, float v1, Color color);
    // Skewed parallelogram tile (slope 0.22) with upright counter-skewed image cover sampling.
    void draw_parallelogram(
        GLuint tex, int tex_w, int tex_h,
        float cx, float cy, float inner_w, float h,
        float focus_x, float focus_y,
        float brightness, float saturation, float opacity,
        float border_px, Color border_color, Color fallback_fill);

    // Skewed parallelogram slat sampling a shared panoramic strip.
    void draw_parallelogram_strip(
        GLuint tex, int tex_w, int tex_h,
        float cx, float cy, float inner_w, float h,
        float band_cy, float strip_focus_y,
        float opacity, float border_px, Color border_color, Color fallback_fill);

    // Cartridge logo in scheme inks. Each cell covers whole display pixels (batched into 1 draw call).
    void draw_logo(float x, float y_center, float height, const Scheme& scheme, float opacity = 1.0f,
                   bool centered = false, bool mark_only = false);

    // Ordered-dither edge that fades to the right. It is kDitherCols cells wide.
    static constexpr int kDitherCols = 14;
    void draw_dither_edge(float x, float y, float cell, float h, Color color);

    // The busy sign: a row of slanted tiles in whole display pixels. A light runs over them.
    // `head` is the tile under the light, and `trail` is the length of its tail in tiles.
    // x and y are the top left corner of the middle row of the first tile.
    float tile_unit(float px) const { return std::max(1.0f, std::round(px * scale_)) / scale_; }
    void draw_tiles(float x, float y, int count, float unit, float head, float trail, const Scheme& scheme,
                    float opacity = 1.0f);

    // Capture current framebuffer to PNG file.
    bool save_screenshot(const std::string& path);

private:
    struct BatchVert {
        float x, y, u, v;
        uint8_t r, g, b, a;
    };

    static constexpr size_t kMaxBatchQuads = 1024;
    static constexpr int kFieldW = 192;
    static constexpr int kFieldH = 108;

    static GLuint compile_shader(GLenum type, const char* src);
    static GLuint link_program(const char* vs, const char* fs);
    void build_noise_and_field_resources();
    void to_ndc(float vx, float vy, float& nx, float& ny) const;
    void push_quad(int mode, GLuint tex,
                   float x0, float y0, float u0, float v0,
                   float x1, float y1, float u1, float v1,
                   float x2, float y2, float u2, float v2,
                   float x3, float y3, float u3, float v3,
                   Color color);
    void use_program(GLuint prog);
    void bind_tex0(GLuint tex);
    void draw_para_common(
        GLuint tex, const float verts[4 * 6],
        float brightness, float saturation, float opacity,
        float inner_w, float h, float border_px,
        Color border_color, Color fallback_fill);

    int win_w_ = 1920;
    int win_h_ = 1080;
    float vw_ = 1920.0f;
    float scale_ = 1.0f;
    float off_x_ = 0.0f;
    float off_y_ = 0.0f;

    // Shader programs
    GLuint batch_prog_ = 0;
    GLuint rounded_prog_ = 0;
    GLuint para_prog_ = 0;
    GLuint field_prog_ = 0;

    // Cached uniform locations (0 glGetUniformLocation calls per frame)
    GLint u_batch_mode_ = -1;
    GLint u_batch_tex_ = -1;

    GLint u_round_color_ = -1;
    GLint u_round_size_ = -1;
    GLint u_round_radius_ = -1;

    GLint u_para_has_tex_ = -1;
    GLint u_para_tex_ = -1;
    GLint u_para_fill_ = -1;
    GLint u_para_brightness_ = -1;
    GLint u_para_saturation_ = -1;
    GLint u_para_opacity_ = -1;
    GLint u_para_inner_w_ = -1;
    GLint u_para_height_ = -1;
    GLint u_para_border_px_ = -1;
    GLint u_para_border_color_ = -1;

    GLint u_field_time_ = -1;
    GLint u_field_accent_ = -1;
    GLint u_field_opacity_ = -1;
    GLint u_field_noise_ = -1;
    GLint u_field_lut_ = -1;

    // Geometry buffers
    GLuint batch_vao_ = 0;
    GLuint batch_vbo_ = 0;
    GLuint batch_ebo_ = 0;
    GLuint single_vao_4_ = 0;
    GLuint single_vbo_4_ = 0;
    GLuint single_vao_6_ = 0;
    GLuint single_vbo_6_ = 0;

    // Pixel-field resources (192x108 FBO + precomputed static LUT), logo and dither edge
    GLuint noise_tex_ = 0;
    GLuint cell_lut_tex_ = 0;
    GLuint field_fbo_ = 0;
    GLuint field_tex_ = 0;
    GLuint logo_tex_ = 0;
    GLuint dither_tex_ = 0;
    bool field_ready_ = false;
    float field_last_time_ = -100.0f;
    Color field_last_accent_{};
    float field_last_opacity_ = -1.0f;

    // Batch state
    std::vector<BatchVert> batch_verts_;
    size_t batch_quads_ = 0;
    int batch_mode_ = -1;
    GLuint batch_tex_ = 0;

    // Cached GL state
    GLuint active_prog_ = 0;
    GLuint active_tex0_ = 0;
};

} // namespace rk
