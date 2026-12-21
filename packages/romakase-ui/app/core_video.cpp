#include "core_video.hpp"
#include "core_shaders.hpp"
#include "image.hpp"

#include <algorithm>
#include <cmath>
#include <cstdio>
#include <fstream>
#include <sstream>

namespace rk {

namespace {

GLuint compile_stage(GLenum type, const char* body, bool raw_source = false) {
    GLuint sh = glCreateShader(type);
    if (raw_source) {
        glShaderSource(sh, 1, &body, nullptr);
    } else {
        const char* srcs[2] = {rk::gl::shader_header(), body};
        glShaderSource(sh, 2, srcs, nullptr);
    }
    glCompileShader(sh);
    GLint ok = 0;
    glGetShaderiv(sh, GL_COMPILE_STATUS, &ok);
    if (!ok) {
        char log[1024] = {};
        glGetShaderInfoLog(sh, sizeof(log), nullptr, log);
        std::fprintf(stderr, "romakase-play: shader compile error: %s\n", log);
        glDeleteShader(sh);
        return 0;
    }
    return sh;
}

} // namespace

CoreVideo::~CoreVideo() {
    shutdown();
}

GLuint CoreVideo::compile_program(const char* fs_body) {
    bool has_version = (std::string(fs_body).find("#version") != std::string::npos);
    GLuint vs = compile_stage(GL_VERTEX_SHADER, shaders::kQuadVS, false);
    GLuint fs = compile_stage(GL_FRAGMENT_SHADER, fs_body, has_version);
    if (!vs || !fs) {
        if (vs) glDeleteShader(vs);
        if (fs) glDeleteShader(fs);
        return 0;
    }
    GLuint prog = glCreateProgram();
    glAttachShader(prog, vs);
    glAttachShader(prog, fs);
    glLinkProgram(prog);
    glDeleteShader(vs);
    glDeleteShader(fs);
    GLint ok = 0;
    glGetProgramiv(prog, GL_LINK_STATUS, &ok);
    if (!ok) {
        char log[1024] = {};
        glGetProgramInfoLog(prog, sizeof(log), nullptr, log);
        std::fprintf(stderr, "romakase-play: shader link error: %s\n", log);
        glDeleteProgram(prog);
        return 0;
    }
    return prog;
}

bool CoreVideo::init(const std::string& shader_name,
                     const std::string& scaling,
                     const std::string& aspect,
                     bool smooth,
                     bool hw_render,
                     bool hw_depth,
                     bool hw_stencil,
                     bool hw_bottom_left,
                     unsigned init_max_w,
                     unsigned init_max_h) {
    shutdown();
    scaling_ = scaling;
    aspect_ = aspect;
    smooth_ = smooth;
    hw_render_ = hw_render;
    hw_depth_ = hw_depth;
    hw_stencil_ = hw_stencil;
    hw_bottom_left_ = hw_bottom_left;

    auto cache_u = [](GLuint p, Uniforms& u) {
        u.tex = glGetUniformLocation(p, "uTex");
        u.tex_size = glGetUniformLocation(p, "uTexSize");
        u.input_size = glGetUniformLocation(p, "uInputSize");
        u.output_size = glGetUniformLocation(p, "uOutputSize");
        u.smooth = glGetUniformLocation(p, "uSmooth");
        u.frame_count = glGetUniformLocation(p, "uFrameCount");
        glUseProgram(p);
        if (u.tex >= 0) glUniform1i(u.tex, 0);
    };

    prog_sharp_ = compile_program(shaders::kSharpFS);
    prog_crt_ = compile_program(shaders::kCrtFS);
    prog_lcd_ = compile_program(shaders::kLcdFS);
    if (!prog_sharp_ || !prog_crt_ || !prog_lcd_) {
        shutdown();
        return false;
    }
    cache_u(prog_sharp_, u_sharp_);
    cache_u(prog_crt_, u_crt_);
    cache_u(prog_lcd_, u_lcd_);
    glUseProgram(0);

    glGenVertexArrays(1, &vao_);
    glGenBuffers(1, &vbo_);
    glBindVertexArray(vao_);
    glBindBuffer(GL_ARRAY_BUFFER, vbo_);
    glBufferData(GL_ARRAY_BUFFER, sizeof(float) * 4 * 4, nullptr, GL_STREAM_DRAW);
    glEnableVertexAttribArray(0);
    glVertexAttribPointer(0, 2, GL_FLOAT, GL_FALSE, 4 * sizeof(float), nullptr);
    glEnableVertexAttribArray(1);
    glVertexAttribPointer(1, 2, GL_FLOAT, GL_FALSE, 4 * sizeof(float), reinterpret_cast<void*>(2 * sizeof(float)));
    glBindVertexArray(0);

    set_shader(shader_name);

    if (hw_render_) {
        unsigned w = std::clamp(init_max_w ? init_max_w : 640u, 320u, 2560u);
        unsigned h = std::clamp(init_max_h ? init_max_h : 480u, 240u, 2048u);
        if (!ensure_hw_fbo(w, h)) {
            shutdown();
            return false;
        }
    }
    return true;
}

void CoreVideo::shutdown() {
    if (sw_tex_) { glDeleteTextures(1, &sw_tex_); sw_tex_ = 0; }
    if (hw_depth_rb_) { glDeleteRenderbuffers(1, &hw_depth_rb_); hw_depth_rb_ = 0; }
    if (hw_color_tex_) { glDeleteTextures(1, &hw_color_tex_); hw_color_tex_ = 0; }
    if (hw_fbo_) { glDeleteFramebuffers(1, &hw_fbo_); hw_fbo_ = 0; }
    if (vbo_) { glDeleteBuffers(1, &vbo_); vbo_ = 0; }
    if (vao_) { glDeleteVertexArrays(1, &vao_); vao_ = 0; }
    if (prog_sharp_) { glDeleteProgram(prog_sharp_); prog_sharp_ = 0; }
    if (prog_crt_) { glDeleteProgram(prog_crt_); prog_crt_ = 0; }
    if (prog_lcd_) { glDeleteProgram(prog_lcd_); prog_lcd_ = 0; }
    if (prog_custom_) { glDeleteProgram(prog_custom_); prog_custom_ = 0; }
    active_prog_ = 0;
    sw_tex_w_ = sw_tex_h_ = 0;
    hw_fbo_w_ = hw_fbo_h_ = 0;
    has_frame_ = false;
}

bool CoreVideo::set_shader(const std::string& shader_name) {
    shader_name_ = shader_name.empty() ? "sharp" : shader_name;
    if (shader_name_ == "crt") {
        shader_kind_ = ShaderKind::Crt;
        active_prog_ = prog_crt_;
    } else if (shader_name_ == "lcd") {
        shader_kind_ = ShaderKind::Lcd;
        active_prog_ = prog_lcd_;
    } else if (shader_name_ == "sharp" || shader_name_ == "none") {
        shader_kind_ = ShaderKind::Sharp;
        active_prog_ = prog_sharp_;
    } else if (shader_name_[0] == '/') {
        std::ifstream in(shader_name_);
        if (in) {
            std::ostringstream ss;
            ss << in.rdbuf();
            GLuint p = compile_program(ss.str().c_str());
            if (p) {
                if (prog_custom_) glDeleteProgram(prog_custom_);
                prog_custom_ = p;
                u_custom_.tex = glGetUniformLocation(p, "uTex");
                u_custom_.tex_size = glGetUniformLocation(p, "uTexSize");
                u_custom_.input_size = glGetUniformLocation(p, "uInputSize");
                u_custom_.output_size = glGetUniformLocation(p, "uOutputSize");
                u_custom_.smooth = glGetUniformLocation(p, "uSmooth");
                u_custom_.frame_count = glGetUniformLocation(p, "uFrameCount");
                glUseProgram(p);
                if (u_custom_.tex >= 0) glUniform1i(u_custom_.tex, 0);
                glUseProgram(0);
                shader_kind_ = ShaderKind::Custom;
                active_prog_ = prog_custom_;
            } else {
                shader_kind_ = ShaderKind::Sharp;
                active_prog_ = prog_sharp_;
                return false;
            }
        } else {
            shader_kind_ = ShaderKind::Sharp;
            active_prog_ = prog_sharp_;
            return false;
        }
    } else {
        shader_kind_ = ShaderKind::Sharp;
        active_prog_ = prog_sharp_;
    }

    if (sw_tex_) apply_texture_filtering(sw_tex_);
    if (hw_color_tex_) apply_texture_filtering(hw_color_tex_);
    return true;
}

void CoreVideo::set_smooth(bool smooth) {
    smooth_ = smooth;
    if (sw_tex_) apply_texture_filtering(sw_tex_);
    if (hw_color_tex_) apply_texture_filtering(hw_color_tex_);
}

void CoreVideo::set_geometry(unsigned base_w, unsigned base_h, float aspect_ratio) {
    if (base_w > 0) base_w_ = base_w;
    if (base_h > 0) base_h_ = base_h;
    core_aspect_ = (aspect_ratio > 0.01f)
        ? aspect_ratio
        : (static_cast<float>(base_w_) / static_cast<float>(std::max(1u, base_h_)));
}

void CoreVideo::set_pixel_format(retro_pixel_format fmt) {
    pixel_fmt_ = fmt;
}

void CoreVideo::apply_texture_filtering(GLuint tex) const {
    if (!tex) return;
    // Sharp-bilinear and CRT both rely on GL_LINEAR sampling; LCD samples nearest texel centers.
    GLint filter = (shader_kind_ == ShaderKind::Lcd) ? GL_NEAREST : GL_LINEAR;
    glBindTexture(GL_TEXTURE_2D, tex);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, filter);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, filter);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
    glBindTexture(GL_TEXTURE_2D, 0);
}

bool CoreVideo::ensure_sw_texture(unsigned w, unsigned h, retro_pixel_format fmt) {
    // Grow-only allocation avoids driver stalls on resolution switches (e.g., SNES 256<->512, PCE 256<->341).
    bool need_alloc = (!sw_tex_ || w > sw_tex_w_ || h > sw_tex_h_ || fmt != sw_tex_fmt_);
    if (!need_alloc) return true;

    unsigned alloc_w = std::max(w, sw_tex_w_);
    unsigned alloc_h = std::max(h, sw_tex_h_);
    if (!sw_tex_) glGenTextures(1, &sw_tex_);

    glBindTexture(GL_TEXTURE_2D, sw_tex_);
    glPixelStorei(GL_UNPACK_ROW_LENGTH, 0);
    if (fmt == RETRO_PIXEL_FORMAT_XRGB8888) {
        glPixelStorei(GL_UNPACK_ALIGNMENT, 4);
        glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA8, static_cast<GLsizei>(alloc_w),
                     static_cast<GLsizei>(alloc_h), 0, GL_RGBA, GL_UNSIGNED_BYTE, nullptr);
        // Zero-CPU-cost BGRA/XRGB -> RGBA swizzle (core in both GLES 3.0 and GL 3.3).
        glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_SWIZZLE_R, GL_BLUE);
        glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_SWIZZLE_G, GL_GREEN);
        glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_SWIZZLE_B, GL_RED);
        glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_SWIZZLE_A, GL_ONE);
    } else {
        // RGB565 and expanded 0RGB1555 both upload at half bandwidth as GL_RGB565.
        glPixelStorei(GL_UNPACK_ALIGNMENT, 2);
        glTexImage2D(GL_TEXTURE_2D, 0, GL_RGB565, static_cast<GLsizei>(alloc_w),
                     static_cast<GLsizei>(alloc_h), 0, GL_RGB, GL_UNSIGNED_SHORT_5_6_5, nullptr);
        glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_SWIZZLE_R, GL_RED);
        glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_SWIZZLE_G, GL_GREEN);
        glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_SWIZZLE_B, GL_BLUE);
        glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_SWIZZLE_A, GL_ONE);
    }
    apply_texture_filtering(sw_tex_);

    sw_tex_w_ = alloc_w;
    sw_tex_h_ = alloc_h;
    sw_tex_fmt_ = fmt;
    return true;
}

bool CoreVideo::ensure_hw_fbo(unsigned w, unsigned h) {
    if (hw_fbo_ && w <= hw_fbo_w_ && h <= hw_fbo_h_) return true;

    unsigned alloc_w = std::max(w, hw_fbo_w_);
    unsigned alloc_h = std::max(h, hw_fbo_h_);

    if (!hw_fbo_) glGenFramebuffers(1, &hw_fbo_);
    if (!hw_color_tex_) glGenTextures(1, &hw_color_tex_);

    glBindTexture(GL_TEXTURE_2D, hw_color_tex_);
    glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA8, static_cast<GLsizei>(alloc_w),
                 static_cast<GLsizei>(alloc_h), 0, GL_RGBA, GL_UNSIGNED_BYTE, nullptr);
    apply_texture_filtering(hw_color_tex_);

    glBindFramebuffer(GL_FRAMEBUFFER, hw_fbo_);
    glFramebufferTexture2D(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, hw_color_tex_, 0);

    if (hw_depth_ || hw_stencil_) {
        if (!hw_depth_rb_) glGenRenderbuffers(1, &hw_depth_rb_);
        glBindRenderbuffer(GL_RENDERBUFFER, hw_depth_rb_);
        if (hw_stencil_) {
            glRenderbufferStorage(GL_RENDERBUFFER, GL_DEPTH24_STENCIL8,
                                  static_cast<GLsizei>(alloc_w), static_cast<GLsizei>(alloc_h));
            glFramebufferRenderbuffer(GL_FRAMEBUFFER, GL_DEPTH_STENCIL_ATTACHMENT,
                                      GL_RENDERBUFFER, hw_depth_rb_);
        } else {
            glRenderbufferStorage(GL_RENDERBUFFER, GL_DEPTH_COMPONENT24,
                                  static_cast<GLsizei>(alloc_w), static_cast<GLsizei>(alloc_h));
            glFramebufferRenderbuffer(GL_FRAMEBUFFER, GL_DEPTH_ATTACHMENT,
                                      GL_RENDERBUFFER, hw_depth_rb_);
        }
        glBindRenderbuffer(GL_RENDERBUFFER, 0);
    }

    GLenum status = glCheckFramebufferStatus(GL_FRAMEBUFFER);
    glBindFramebuffer(GL_FRAMEBUFFER, 0);
    if (status != GL_FRAMEBUFFER_COMPLETE) {
        std::fprintf(stderr, "romakase-play: HW render FBO incomplete (0x%x)\n", status);
        return false;
    }

    hw_fbo_w_ = alloc_w;
    hw_fbo_h_ = alloc_h;
    return true;
}

void CoreVideo::begin_hw_core_frame() {
    if (!hw_render_ || !hw_fbo_) return;
    glBindFramebuffer(GL_FRAMEBUFFER, hw_fbo_);
    glUseProgram(0);
    glBindVertexArray(0);
    glPixelStorei(GL_UNPACK_ROW_LENGTH, 0);
}

void CoreVideo::end_hw_core_frame() {
    // Isolate all mutable GL state a 3D core (GLideN64 / Beetle PSX) may have modified.
    glBindFramebuffer(GL_FRAMEBUFFER, 0);
    glColorMask(GL_TRUE, GL_TRUE, GL_TRUE, GL_TRUE);
    glDisable(GL_SCISSOR_TEST);
    glDisable(GL_DEPTH_TEST);
    glDisable(GL_STENCIL_TEST);
    glDisable(GL_CULL_FACE);
    glDisable(GL_BLEND);
    glBlendEquation(GL_FUNC_ADD);
    if (glPolygonMode) glPolygonMode(GL_FRONT_AND_BACK, GL_FILL);
    glActiveTexture(GL_TEXTURE0);
    glBindSampler(0, 0);
    glBindSampler(1, 0);
    glPixelStorei(GL_UNPACK_ROW_LENGTH, 0);
    glPixelStorei(GL_UNPACK_ALIGNMENT, 4);
    glBindVertexArray(0);
    glUseProgram(0);
}

void CoreVideo::submit_frame(const void* data, unsigned width, unsigned height, size_t pitch) {
    if (!data) {
        // Frame dupe (RETRO_ENVIRONMENT_GET_CAN_DUPE): keep previous frame intact!
        return;
    }
    if (width == 0 || height == 0) return;

    if (data == RETRO_HW_FRAME_BUFFER_VALID) {
        if (hw_render_) {
            if (width > hw_fbo_w_ || height > hw_fbo_h_) {
                ensure_hw_fbo(width, height);
            }
            frame_w_ = width;
            frame_h_ = height;
            has_frame_ = true;
            last_frame_hw_ = true;
        }
        return;
    }

    // Software-rendered frame (also handles HW cores falling back to software mid-session).
    if (!ensure_sw_texture(width, height, pixel_fmt_)) return;

    glActiveTexture(GL_TEXTURE0);
    glBindTexture(GL_TEXTURE_2D, sw_tex_);

    if (pixel_fmt_ == RETRO_PIXEL_FORMAT_XRGB8888) {
        glPixelStorei(GL_UNPACK_ALIGNMENT, 4);
        glPixelStorei(GL_UNPACK_ROW_LENGTH, static_cast<GLint>(pitch / 4));
        glTexSubImage2D(GL_TEXTURE_2D, 0, 0, 0, static_cast<GLsizei>(width),
                        static_cast<GLsizei>(height), GL_RGBA, GL_UNSIGNED_BYTE, data);
    } else if (pixel_fmt_ == RETRO_PIXEL_FORMAT_RGB565) {
        glPixelStorei(GL_UNPACK_ALIGNMENT, 2);
        glPixelStorei(GL_UNPACK_ROW_LENGTH, static_cast<GLint>(pitch / 2));
        glTexSubImage2D(GL_TEXTURE_2D, 0, 0, 0, static_cast<GLsizei>(width),
                        static_cast<GLsizei>(height), GL_RGB, GL_UNSIGNED_SHORT_5_6_5, data);
    } else {
        // 0RGB1555 -> RGB565 fast expansion into pre-allocated scratch buffer.
        const size_t pixels = static_cast<size_t>(width) * static_cast<size_t>(height);
        if (conv_565_.size() < pixels) conv_565_.resize(pixels);
        const auto* src_bytes = static_cast<const uint8_t*>(data);
        uint16_t* dst = conv_565_.data();
        for (unsigned y = 0; y < height; ++y) {
            const auto* row = reinterpret_cast<const uint16_t*>(src_bytes + y * pitch);
            for (unsigned x = 0; x < width; ++x) {
                uint16_t p = row[x];
                dst[x] = static_cast<uint16_t>(((p & 0x7FE0u) << 1) | (p & 0x001Fu));
            }
            dst += width;
        }
        glPixelStorei(GL_UNPACK_ALIGNMENT, 2);
        glPixelStorei(GL_UNPACK_ROW_LENGTH, 0);
        glTexSubImage2D(GL_TEXTURE_2D, 0, 0, 0, static_cast<GLsizei>(width),
                        static_cast<GLsizei>(height), GL_RGB, GL_UNSIGNED_SHORT_5_6_5, conv_565_.data());
    }

    glPixelStorei(GL_UNPACK_ROW_LENGTH, 0);
    glPixelStorei(GL_UNPACK_ALIGNMENT, 4);
    glBindTexture(GL_TEXTURE_2D, 0);

    frame_w_ = width;
    frame_h_ = height;
    has_frame_ = true;
    last_frame_hw_ = false;
}

ViewportRect CoreVideo::compute_viewport(int win_w, int win_h) const {
    if (win_w <= 0 || win_h <= 0) return {0, 0, 1, 1};
    if (scaling_ == "stretch" || aspect_ == "full") {
        return {0, 0, win_w, win_h};
    }

    const unsigned fw = std::max(1u, frame_w_ ? frame_w_ : base_w_);
    const unsigned fh = std::max(1u, frame_h_ ? frame_h_ : base_h_);
    const bool rotated = (rotation_ == 1 || rotation_ == 3);
    const unsigned disp_fh = rotated ? fw : fh;

    float dar = core_aspect_;
    if (aspect_ == "4:3") dar = 4.0f / 3.0f;
    else if (aspect_ == "16:9") dar = 16.0f / 9.0f;
    else if (aspect_ == "8:7") dar = 8.0f / 7.0f;
    else if (aspect_ == "square") dar = static_cast<float>(fw) / static_cast<float>(fh);
    if (rotated && dar > 0.01f) dar = 1.0f / dar;

    const float win_aspect = static_cast<float>(win_w) / static_cast<float>(win_h);

    if (scaling_ == "integer") {
        int scale_y = win_h / static_cast<int>(disp_fh);
        if (scale_y >= 1) {
            int out_h = scale_y * static_cast<int>(disp_fh);
            int out_w = std::max(1, static_cast<int>(std::lround(static_cast<float>(out_h) * dar)));
            while (out_w > win_w && scale_y > 1) {
                --scale_y;
                out_h = scale_y * static_cast<int>(disp_fh);
                out_w = std::max(1, static_cast<int>(std::lround(static_cast<float>(out_h) * dar)));
            }
            if (out_w <= win_w && out_h <= win_h) {
                return {(win_w - out_w) / 2, (win_h - out_h) / 2, out_w, out_h};
            }
        }
        // Fallback to fit when source resolution exceeds display height (e.g. hi-res N64 on 480p).
    }

    int out_w = win_w;
    int out_h = win_h;
    if (win_aspect > dar) {
        out_w = std::max(1, static_cast<int>(std::lround(static_cast<float>(win_h) * dar)));
    } else {
        out_h = std::max(1, static_cast<int>(std::lround(static_cast<float>(win_w) / dar)));
    }
    return {(win_w - out_w) / 2, (win_h - out_h) / 2, out_w, out_h};
}

void CoreVideo::present(int win_w, int win_h, uint64_t frame_count) {
    glBindFramebuffer(GL_FRAMEBUFFER, 0);
    glViewport(0, 0, win_w, win_h);
    glDisable(GL_SCISSOR_TEST);
    glDisable(GL_DEPTH_TEST);
    glDisable(GL_STENCIL_TEST);
    glDisable(GL_CULL_FACE);
    glDisable(GL_BLEND);
    if (glPolygonMode) glPolygonMode(GL_FRONT_AND_BACK, GL_FILL);
    glClearColor(0.0f, 0.0f, 0.0f, 1.0f);
    glClear(GL_COLOR_BUFFER_BIT);

    if (!has_frame_ || !active_prog_) return;

    const bool use_hw = (hw_render_ && last_frame_hw_ && hw_color_tex_ != 0);
    const GLuint tex = use_hw ? hw_color_tex_ : sw_tex_;
    const unsigned tex_w = use_hw ? hw_fbo_w_ : sw_tex_w_;
    const unsigned tex_h = use_hw ? hw_fbo_h_ : sw_tex_h_;
    if (!tex || tex_w == 0 || tex_h == 0) return;

    const ViewportRect vp = compute_viewport(win_w, win_h);
    glViewport(vp.x, vp.y, vp.w, vp.h);

    const float u_max = static_cast<float>(frame_w_) / static_cast<float>(tex_w);
    const float v_max = static_cast<float>(frame_h_) / static_cast<float>(tex_h);

    // Quad UVs in TL, TR, BL, BR order.
    float v_top = (use_hw && hw_bottom_left_) ? v_max : 0.0f;
    float v_bot = (use_hw && hw_bottom_left_) ? 0.0f : v_max;

    float uvs[4][2] = {
        {0.0f,  v_top}, // TL
        {u_max, v_top}, // TR
        {0.0f,  v_bot}, // BL
        {u_max, v_bot}, // BR
    };

    // Apply RETRO_ENVIRONMENT_SET_ROTATION (0=0, 1=90 CCW, 2=180, 3=270 CCW).
    float ruv[4][2];
    for (int i = 0; i < 4; ++i) { ruv[i][0] = uvs[i][0]; ruv[i][1] = uvs[i][1]; }
    if (rotation_ == 1) {
        ruv[0][0] = uvs[1][0]; ruv[0][1] = uvs[1][1];
        ruv[1][0] = uvs[3][0]; ruv[1][1] = uvs[3][1];
        ruv[2][0] = uvs[0][0]; ruv[2][1] = uvs[0][1];
        ruv[3][0] = uvs[2][0]; ruv[3][1] = uvs[2][1];
    } else if (rotation_ == 2) {
        ruv[0][0] = uvs[3][0]; ruv[0][1] = uvs[3][1];
        ruv[1][0] = uvs[2][0]; ruv[1][1] = uvs[2][1];
        ruv[2][0] = uvs[1][0]; ruv[2][1] = uvs[1][1];
        ruv[3][0] = uvs[0][0]; ruv[3][1] = uvs[0][1];
    } else if (rotation_ == 3) {
        ruv[0][0] = uvs[2][0]; ruv[0][1] = uvs[2][1];
        ruv[1][0] = uvs[0][0]; ruv[1][1] = uvs[0][1];
        ruv[2][0] = uvs[3][0]; ruv[2][1] = uvs[3][1];
        ruv[3][0] = uvs[1][0]; ruv[3][1] = uvs[1][1];
    }

    const float verts[16] = {
        -1.0f,  1.0f, ruv[0][0], ruv[0][1],
         1.0f,  1.0f, ruv[1][0], ruv[1][1],
        -1.0f, -1.0f, ruv[2][0], ruv[2][1],
         1.0f, -1.0f, ruv[3][0], ruv[3][1],
    };

    const Uniforms* u = &u_sharp_;
    if (shader_kind_ == ShaderKind::Crt) u = &u_crt_;
    else if (shader_kind_ == ShaderKind::Lcd) u = &u_lcd_;
    else if (shader_kind_ == ShaderKind::Custom) u = &u_custom_;

    glUseProgram(active_prog_);
    if (u->tex_size >= 0) glUniform2f(u->tex_size, static_cast<float>(tex_w), static_cast<float>(tex_h));
    if (u->input_size >= 0) glUniform2f(u->input_size, static_cast<float>(frame_w_), static_cast<float>(frame_h_));
    if (u->output_size >= 0) glUniform2f(u->output_size, static_cast<float>(vp.w), static_cast<float>(vp.h));
    if (u->smooth >= 0) glUniform1f(u->smooth, smooth_ ? 1.0f : 0.0f);
    if (u->frame_count >= 0) glUniform1f(u->frame_count, static_cast<float>(frame_count & 0xFFFFu));

    glActiveTexture(GL_TEXTURE0);
    glBindTexture(GL_TEXTURE_2D, tex);
    glBindVertexArray(vao_);
    glBindBuffer(GL_ARRAY_BUFFER, vbo_);
    glBufferSubData(GL_ARRAY_BUFFER, 0, sizeof(verts), verts);
    glDrawArrays(GL_TRIANGLE_STRIP, 0, 4);

    glBindVertexArray(0);
    glUseProgram(0);
}

bool CoreVideo::save_screenshot(const std::string& path, int win_w, int win_h) const {
    if (win_w <= 0 || win_h <= 0) return false;
    glBindFramebuffer(GL_FRAMEBUFFER, 0);
    glPixelStorei(GL_PACK_ALIGNMENT, 4);
    std::vector<uint8_t> rgba(static_cast<size_t>(win_w) * static_cast<size_t>(win_h) * 4);
    glReadPixels(0, 0, win_w, win_h, GL_RGBA, GL_UNSIGNED_BYTE, rgba.data());
    return write_png_rgba(path, win_w, win_h, rgba.data(), true);
}

bool CoreVideo::save_thumbnail(const std::string& path, int win_w, int win_h, int max_w) const {
    if (!has_frame_ || win_w <= 0 || win_h <= 0) return false;
    const ViewportRect vp = compute_viewport(win_w, win_h);
    if (vp.w <= 0 || vp.h <= 0) return false;

    glBindFramebuffer(GL_FRAMEBUFFER, 0);
    glPixelStorei(GL_PACK_ALIGNMENT, 4);
    std::vector<uint8_t> src(static_cast<size_t>(vp.w) * static_cast<size_t>(vp.h) * 4);
    glReadPixels(vp.x, vp.y, vp.w, vp.h, GL_RGBA, GL_UNSIGNED_BYTE, src.data());

    // Nearest/box downsample into a crisp compact thumbnail (max_w wide, flipped top-down).
    int dst_w = std::min(vp.w, max_w);
    int dst_h = std::max(1, (dst_w * vp.h) / vp.w);
    std::vector<uint8_t> dst(static_cast<size_t>(dst_w) * static_cast<size_t>(dst_h) * 4);

    for (int y = 0; y < dst_h; ++y) {
        int sy = vp.h - 1 - (y * vp.h) / dst_h;
        const uint8_t* srow = src.data() + static_cast<size_t>(sy) * static_cast<size_t>(vp.w) * 4;
        uint8_t* drow = dst.data() + static_cast<size_t>(y) * static_cast<size_t>(dst_w) * 4;
        for (int x = 0; x < dst_w; ++x) {
            int sx = (x * vp.w) / dst_w;
            drow[x * 4 + 0] = srow[sx * 4 + 0];
            drow[x * 4 + 1] = srow[sx * 4 + 1];
            drow[x * 4 + 2] = srow[sx * 4 + 2];
            drow[x * 4 + 3] = 255;
        }
    }
    return write_png_rgba(path, dst_w, dst_h, dst.data(), false);
}

} // namespace rk
