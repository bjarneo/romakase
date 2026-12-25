#pragma once

#include "gl_api.hpp"
#include "libretro.h"

#include <cstddef>
#include <cstdint>
#include <string>
#include <vector>

namespace rk {

struct ViewportRect {
    int x = 0;
    int y = 0;
    int w = 1;
    int h = 1;
};

class CoreVideo {
public:
    CoreVideo() = default;
    ~CoreVideo();

    CoreVideo(const CoreVideo&) = delete;
    CoreVideo& operator=(const CoreVideo&) = delete;

    bool init(const std::string& shader_name,
              const std::string& scaling,
              const std::string& aspect,
              bool smooth,
              bool hw_render,
              bool hw_depth,
              bool hw_stencil,
              bool hw_bottom_left,
              unsigned init_max_w,
              unsigned init_max_h);
    void shutdown();

    // Live option updates (from pause menu)
    bool set_shader(const std::string& shader_name);
    void set_scaling(const std::string& scaling);
    void set_aspect(const std::string& aspect);
    void set_smooth(bool smooth);
    void set_geometry(unsigned base_w, unsigned base_h, float aspect_ratio);
    void set_rotation(unsigned rot);
    void set_pixel_format(retro_pixel_format fmt);
    void invalidate_gl_state() { gl_state_dirty_ = true; }

    // GL state isolation around HW core retro_run()
    void begin_hw_core_frame();
    void end_hw_core_frame();
    uintptr_t hw_framebuffer_id() const { return static_cast<uintptr_t>(hw_fbo_); }

    // Called from libretro video_refresh callback
    void submit_frame(const void* data, unsigned width, unsigned height, size_t pitch);

    // Renders the latest game frame to the default framebuffer (win_w x win_h).
    // `area` is a part of the window for the picture, from the top left corner. Without it, the picture gets the window.
    // With a `cover` of 1, the picture fills the area. The caller then draws over the parts outside of it.
    void present(int win_w, int win_h, uint64_t frame_count, const ViewportRect* area = nullptr, float cover = 0.0f);

    // Screenshots & save-state thumbnails
    bool save_screenshot(const std::string& path, int win_w, int win_h) const;
    bool save_thumbnail(const std::string& path, int win_w, int win_h, int max_w = 320) const;

    unsigned frame_width() const { return frame_w_; }
    unsigned frame_height() const { return frame_h_; }
    bool has_frame() const { return has_frame_; }

private:
    enum class ShaderKind { Sharp, Crt, Lcd, Custom };
    enum class ScalingMode { Integer, Fit, Stretch };
    enum class AspectMode { Core, R4_3, R16_9, R8_7, Square, Full };

    struct Uniforms {
        GLint tex = -1;
        GLint tex_size = -1;
        GLint inv_tex_size = -1;
        GLint input_size = -1;
        GLint output_size = -1;
        GLint smooth = -1;
        GLint frame_count = -1;
        GLint sharp_params = -1;
        GLint crt_params = -1;
        GLint lcd_params = -1;
    };

    bool ensure_builtin_program(ShaderKind kind);
    bool ensure_sw_texture(unsigned w, unsigned h, retro_pixel_format fmt);
    bool ensure_hw_fbo(unsigned w, unsigned h);
    void apply_texture_filtering(GLuint tex) const;
    ViewportRect compute_viewport(int win_w, int win_h) const;
    static GLuint compile_program(const char* fs_body);
    static void cache_uniforms(GLuint prog, Uniforms& u);

    // Software frame texture
    GLuint sw_tex_ = 0;
    unsigned sw_tex_w_ = 0;
    unsigned sw_tex_h_ = 0;
    retro_pixel_format sw_tex_fmt_ = RETRO_PIXEL_FORMAT_UNKNOWN;
    std::vector<uint16_t> conv_565_; // pre-allocated conversion scratch for 0RGB1555

    // Hardware-rendered core FBO
    bool hw_render_ = false;
    bool hw_depth_ = false;
    bool hw_stencil_ = false;
    bool hw_bottom_left_ = true;
    GLuint hw_fbo_ = 0;
    GLuint hw_color_tex_ = 0;
    GLuint hw_depth_rb_ = 0;
    unsigned hw_fbo_w_ = 0;
    unsigned hw_fbo_h_ = 0;

    // Saved core GL bindings restored before each HW core frame so frontend/HUD draws never corrupt glsm caches.
    GLint saved_tex0_2d_ = 0;
    GLint saved_array_buf_ = 0;
    GLint saved_elem_buf_ = 0;
    GLint saved_sampler0_ = 0;
    bool has_saved_core_gl_ = false;

    // Presentation geometry + lazily compiled shader programs
    GLuint vao_ = 0;
    GLuint vbo_ = 0;
    GLuint prog_sharp_ = 0;
    GLuint prog_crt_ = 0;
    GLuint prog_lcd_ = 0;
    GLuint prog_custom_ = 0;
    GLuint active_prog_ = 0;

    Uniforms u_sharp_{}, u_crt_{}, u_lcd_{}, u_custom_{};

    ShaderKind shader_kind_ = ShaderKind::Sharp;
    std::string shader_name_ = "sharp";
    ScalingMode scaling_mode_ = ScalingMode::Integer;
    AspectMode aspect_mode_ = AspectMode::Core;
    bool smooth_ = false;

    retro_pixel_format pixel_fmt_ = RETRO_PIXEL_FORMAT_0RGB1555;
    unsigned base_w_ = 320;
    unsigned base_h_ = 240;
    float core_aspect_ = 4.0f / 3.0f;
    unsigned frame_w_ = 0;
    unsigned frame_h_ = 0;
    unsigned rotation_ = 0;
    bool has_frame_ = false;
    bool last_frame_hw_ = false;

    // Cached presentation state to skip redundant VBO/viewport/uniform work per frame
    bool gl_state_dirty_ = true;
    bool verts_dirty_ = true;
    bool last_verts_hw_ = false;
    unsigned last_verts_fw_ = 0;
    unsigned last_verts_fh_ = 0;
    unsigned last_verts_tw_ = 0;
    unsigned last_verts_th_ = 0;
    unsigned last_verts_rot_ = 0;

    mutable bool vp_dirty_ = true;
    mutable int last_vp_win_w_ = 0;
    mutable int last_vp_win_h_ = 0;
    mutable ViewportRect cached_vp_{};

    GLuint bound_prog_ = 0;
    GLuint bound_tex_ = 0;
    ViewportRect last_gl_vp_{0, 0, -1, -1};
    unsigned last_u_tw_ = 0;
    unsigned last_u_th_ = 0;
    unsigned last_u_fw_ = 0;
    unsigned last_u_fh_ = 0;
    int last_u_vpw_ = 0;
    int last_u_vph_ = 0;
    bool last_u_smooth_ = false;
    bool uniforms_dirty_ = true;
};

} // namespace rk
