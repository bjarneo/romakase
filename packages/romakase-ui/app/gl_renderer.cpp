#include "gl_renderer.hpp"
#include "image.hpp"
#include "wordmark.hpp"

#include <algorithm>
#include <array>
#include <cmath>
#include <cstdio>
#include <vector>

namespace rk {

namespace {

constexpr int kWordW = sizeof(kWordmark[0]) - 1;
constexpr int kMarkW = sizeof(kMark[0]) - 1;
constexpr int kLogoH = std::size(kWordmark);
constexpr int kLogoTexW = kWordW + kMarkW;
static_assert(std::size(kMark) == std::size(kWordmark));

// Batched 2D shader with per-vertex RGBA color.
// uMode: 0 = solid color, 1 = RGBA texture * color, 2 = R8 glyph * color
const char* kBatchVS = R"(
layout(location = 0) in vec2 aPos;
layout(location = 1) in vec2 aUv;
layout(location = 2) in vec4 aColor;
out vec2 vUv;
out vec4 vColor;
void main() {
    vUv = aUv;
    vColor = aColor;
    gl_Position = vec4(aPos, 0.0, 1.0);
}
)";

const char* kBatchFS = R"(
in vec2 vUv;
in vec4 vColor;
out vec4 fragColor;

uniform int uMode;
uniform sampler2D uTex;

void main() {
    if (uMode == 0) {
        fragColor = vColor;
    } else if (uMode == 1) {
        fragColor = texture(uTex, vUv) * vColor;
    } else {
        float a = texture(uTex, vUv).r;
        fragColor = vec4(vColor.rgb, vColor.a * a);
    }
}
)";

const char* kRoundedVS = R"(
layout(location = 0) in vec2 aPos;
layout(location = 1) in vec2 aUv;
out vec2 vUv;
void main() {
    vUv = aUv;
    gl_Position = vec4(aPos, 0.0, 1.0);
}
)";

const char* kRoundedFS = R"(
in vec2 vUv;
out vec4 fragColor;

uniform vec4 uColor;
uniform vec2 uSize;
uniform float uRadius;

void main() {
    vec2 p = (vUv - 0.5) * uSize;
    vec2 b = uSize * 0.5 - vec2(uRadius);
    vec2 d = abs(p) - b;
    float sdf = length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - uRadius;
    float alpha = 1.0 - smoothstep(-0.75, 0.75, sdf);
    fragColor = vec4(uColor.rgb, uColor.a * alpha);
}
)";

const char* kParaVS = R"(
layout(location = 0) in vec2 aPos;
layout(location = 1) in vec2 aUv;
layout(location = 2) in vec2 aLocal;
out vec2 vUv;
out vec2 vLocal;
void main() {
    vUv = aUv;
    vLocal = aLocal;
    gl_Position = vec4(aPos, 0.0, 1.0);
}
)";

const char* kParaFS = R"(
in vec2 vUv;
in vec2 vLocal;
out vec4 fragColor;

uniform int uHasTex;
uniform sampler2D uTex;
uniform vec4 uFillColor;
uniform float uBrightness;
uniform float uSaturation;
uniform float uOpacity;
uniform float uInnerW;
uniform float uHeight;
uniform float uBorderPx;
uniform vec4 uBorderColor;

void main() {
    // cos(atan(0.22)) = 0.976654 converts horizontal offset to perpendicular edge distance
    float distX = (0.5 - abs(vLocal.x)) * uInnerW * 0.976654;
    vec4 base;
    if (uHasTex != 0) {
        vec4 s = texture(uTex, vUv);
        vec3 rgb = s.rgb;
        float luma = dot(rgb, vec3(0.2126, 0.7152, 0.0722));
        rgb = mix(vec3(luma), rgb, uSaturation) * uBrightness;
        base = vec4(rgb, s.a * uOpacity);
    } else {
        base = vec4(uFillColor.rgb, uFillColor.a * uOpacity);
    }

    if (uBorderPx > 0.0 && uBorderColor.a > 0.0) {
        float distY = (0.5 - abs(vLocal.y)) * uHeight;
        float edgeDist = min(distX, distY);
        float borderMix = 1.0 - smoothstep(uBorderPx - 0.45, uBorderPx + 0.45, edgeDist);
        if (borderMix > 0.001) {
            float outA = max(base.a, uBorderColor.a * borderMix * uOpacity);
            vec3 outRgb = mix(base.rgb, uBorderColor.rgb, borderMix * uBorderColor.a);
            base = vec4(outRgb, outA);
        }
    }

    // Smooth the slanted edges over one display pixel.
    base.a *= clamp(distX, 0.0, 1.0);
    fragColor = base;
}
)";

const char* kFieldVS = R"(
layout(location = 0) in vec2 aPos;
layout(location = 1) in vec2 aUv;
out vec2 vUv;
void main() {
    vUv = aUv;
    gl_Position = vec4(aPos, 0.0, 1.0);
}
)";

// Runs at native 192x108 cell resolution (20,736 cells) using a precomputed static
// cell LUT (R = env, G = thresh, B = phase / 2pi, A = valid mask).
const char* kFieldFS = R"(
in vec2 vUv;
out vec4 fragColor;

uniform float uTime;
uniform vec3 uAccent;
uniform float uOpacity;
uniform sampler2D uNoiseTex;
uniform sampler2D uCellLut;

void main() {
    vec4 lut = texture(uCellLut, vUv);
    if (lut.a < 0.5) {
        fragColor = vec4(0.0);
        return;
    }

    float env = lut.r;
    float thresh = lut.g;
    float phase = lut.b * 6.2831853;

    vec2 cell = floor(vUv * vec2(192.0, 108.0));
    float ang = mod(uTime, 5.28) / 5.28 * 6.2831853;
    vec2 o1 = vec2(1.6 * cos(ang), 1.1 * sin(ang));
    vec2 o2 = vec2(-1.2 * sin(ang), 0.9 * cos(ang));

    vec2 s = cell / 9.0;
    float n1 = texture(uNoiseTex, (s + o1) / 128.0).r;
    float n2 = texture(uNoiseTex, (s * 0.55 + o2) / 128.0).r;
    float n = 0.6 * n1 + 0.4 * n2;
    float tw = 0.5 + 0.5 * sin(ang + phase);
    float val = env * (0.28 + 0.54 * n * n + 0.18 * tw) * 0.64;

    vec2 glowPos = vec2(192.0 * (0.5 + 0.38 * sin(ang)),
                        108.0 * (0.46 + 0.30 * sin(2.0 * ang + 0.7)));
    float gd = length(cell - glowPos);
    float glow = 0.0;
    if (gd < 26.0) {
        float t = 1.0 - gd / 26.0;
        glow = t * t * 0.48;
        val += glow * 0.55 * env;
    }

    if (val <= thresh) {
        fragColor = vec4(0.0);
        return;
    }

    float shade = 0.44;
    if (glow > 0.24) shade = 1.0;
    else if (glow > 0.08 || val > thresh + 0.18) shade = 0.72;

    fragColor = vec4(uAccent * shade, uOpacity);
}
)";

constexpr uint8_t kBayer8[64] = {
     0, 32,  8, 40,  2, 34, 10, 42,
    48, 16, 56, 24, 50, 18, 58, 26,
    12, 44,  4, 36, 14, 46,  6, 38,
    60, 28, 52, 20, 62, 30, 54, 22,
     3, 35, 11, 43,  1, 33,  9, 41,
    51, 19, 59, 27, 49, 17, 57, 25,
    15, 47,  7, 39, 13, 45,  5, 37,
    63, 31, 55, 23, 61, 29, 53, 21,
};

inline uint8_t to_u8(float v) {
    return static_cast<uint8_t>(std::clamp(v * 255.0f + 0.5f, 0.0f, 255.0f));
}

} // namespace

GlRenderer::GlRenderer() {
    batch_verts_.reserve(kMaxBatchQuads * 4);
}

GlRenderer::~GlRenderer() {
    if (logo_tex_) glDeleteTextures(1, &logo_tex_);
    if (dither_tex_) glDeleteTextures(1, &dither_tex_);
    if (field_fbo_) glDeleteFramebuffers(1, &field_fbo_);
    if (field_tex_) glDeleteTextures(1, &field_tex_);
    if (noise_tex_) glDeleteTextures(1, &noise_tex_);
    if (cell_lut_tex_) glDeleteTextures(1, &cell_lut_tex_);
    if (batch_ebo_) glDeleteBuffers(1, &batch_ebo_);
    if (batch_vbo_) glDeleteBuffers(1, &batch_vbo_);
    if (batch_vao_) glDeleteVertexArrays(1, &batch_vao_);
    if (single_vbo_4_) glDeleteBuffers(1, &single_vbo_4_);
    if (single_vao_4_) glDeleteVertexArrays(1, &single_vao_4_);
    if (single_vbo_6_) glDeleteBuffers(1, &single_vbo_6_);
    if (single_vao_6_) glDeleteVertexArrays(1, &single_vao_6_);
    if (batch_prog_) glDeleteProgram(batch_prog_);
    if (rounded_prog_) glDeleteProgram(rounded_prog_);
    if (para_prog_) glDeleteProgram(para_prog_);
    if (field_prog_) glDeleteProgram(field_prog_);
}

GLuint GlRenderer::compile_shader(GLenum type, const char* src) {
    GLuint sh = glCreateShader(type);
    const char* sources[2] = {rk::gl::shader_header(), src};
    glShaderSource(sh, 2, sources, nullptr);
    glCompileShader(sh);
    GLint ok = 0;
    glGetShaderiv(sh, GL_COMPILE_STATUS, &ok);
    if (!ok) {
        char log[1024];
        glGetShaderInfoLog(sh, sizeof(log), nullptr, log);
        std::fprintf(stderr, "romakase-ui: shader compile error: %s\n", log);
        glDeleteShader(sh);
        return 0;
    }
    return sh;
}

GLuint GlRenderer::link_program(const char* vs_src, const char* fs_src) {
    GLuint vs = compile_shader(GL_VERTEX_SHADER, vs_src);
    GLuint fs = compile_shader(GL_FRAGMENT_SHADER, fs_src);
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
        char log[1024];
        glGetProgramInfoLog(prog, sizeof(log), nullptr, log);
        std::fprintf(stderr, "romakase-ui: program link error: %s\n", log);
        glDeleteProgram(prog);
        return 0;
    }
    return prog;
}

void GlRenderer::build_noise_and_field_resources() {
    // 128x128 periodic 2-pass blurred noise (matches build-pixel-field.py seed 10407530).
    constexpr int N = 128;
    std::vector<float> grid(N * N);
    uint32_t s = 10407530u;
    for (int i = 0; i < N * N; ++i) {
        s = s * 1664525u + 1013904223u;
        grid[i] = static_cast<float>(s) / 4294967296.0f;
    }
    for (int pass = 0; pass < 2; ++pass) {
        std::vector<float> nxt(N * N);
        for (int y = 0; y < N; ++y) {
            int ym = ((y - 1 + N) % N) * N;
            int y0 = y * N;
            int yp = ((y + 1) % N) * N;
            for (int x = 0; x < N; ++x) {
                int xm = (x - 1 + N) % N;
                int xp = (x + 1) % N;
                nxt[y0 + x] = (
                    grid[ym + xm] + grid[ym + x] + grid[ym + xp] +
                    grid[y0 + xm] + grid[y0 + x] + grid[y0 + xp] +
                    grid[yp + xm] + grid[yp + x] + grid[yp + xp]
                ) / 9.0f;
            }
        }
        grid = std::move(nxt);
    }
    auto [lo_it, hi_it] = std::minmax_element(grid.begin(), grid.end());
    float lo = *lo_it;
    float span = std::max(0.0001f, *hi_it - lo);
    std::vector<uint8_t> noise_u8(N * N);
    for (int i = 0; i < N * N; ++i) {
        noise_u8[i] = static_cast<uint8_t>(std::clamp((grid[i] - lo) / span * 255.0f, 0.0f, 255.0f));
    }

    glGenTextures(1, &noise_tex_);
    glBindTexture(GL_TEXTURE_2D, noise_tex_);
    glPixelStorei(GL_UNPACK_ALIGNMENT, 1);
    glTexImage2D(GL_TEXTURE_2D, 0, GL_R8, N, N, 0, GL_RED, GL_UNSIGNED_BYTE, noise_u8.data());
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_REPEAT);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_REPEAT);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR);

    // Precompute the static 192x108 cell LUT (env, thresh, phase / 2pi, valid).
    std::vector<float> hash(64 * 64);
    s = 663316u;
    for (int i = 0; i < 64 * 64; ++i) {
        s = s * 1664525u + 1013904223u;
        hash[i] = static_cast<float>(s >> 24) / 255.0f;
    }

    std::vector<uint8_t> lut_rgba(static_cast<size_t>(kFieldW * kFieldH) * 4, 0);
    for (int y = 0; y < kFieldH; ++y) {
        if (y < 9 || y > 97) continue;
        float edgeV = std::min(1.0f, std::min(static_cast<float>(y - 8) / 8.0f,
                                              static_cast<float>(98 - y) / 8.0f));
        float ny = (static_cast<float>(y) / static_cast<float>(kFieldH)) * 2.0f - 1.0f;
        float dy = (ny - 0.04f) * 1.35f;
        for (int x = 0; x < kFieldW; ++x) {
            size_t idx = (static_cast<size_t>(y * kFieldW + x)) * 4;
            float nx = (static_cast<float>(x) / static_cast<float>(kFieldW)) * 2.0f - 1.0f;
            float dx = nx * 1.15f;
            float dist = std::sqrt(dx * dx + dy * dy);
            float radial = std::clamp((dist - 0.36f) / 0.72f, 0.0f, 1.0f);
            float env = (0.14f + 0.86f * radial * radial) * edgeV;
            if (env <= 0.004f) continue;

            float b = (static_cast<float>(kBayer8[(y & 7) * 8 + (x & 7)]) + 0.5f) / 64.0f;
            float h = hash[(y & 63) * 64 + (x & 63)];
            float thresh = 0.78f * b + 0.22f * h;

            int phase_idx = (y * 37 + x * 11) & 4095;
            float phase_norm = hash[phase_idx];

            lut_rgba[idx + 0] = to_u8(env);
            lut_rgba[idx + 1] = to_u8(thresh);
            lut_rgba[idx + 2] = to_u8(phase_norm);
            lut_rgba[idx + 3] = 255;
        }
    }

    glGenTextures(1, &cell_lut_tex_);
    glBindTexture(GL_TEXTURE_2D, cell_lut_tex_);
    glPixelStorei(GL_UNPACK_ALIGNMENT, 4);
    glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA8, kFieldW, kFieldH, 0, GL_RGBA, GL_UNSIGNED_BYTE, lut_rgba.data());
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_NEAREST);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_NEAREST);

    // 192x108 offscreen FBO texture for the pixel field (81 KiB VRAM).
    glGenTextures(1, &field_tex_);
    glBindTexture(GL_TEXTURE_2D, field_tex_);
    glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA8, kFieldW, kFieldH, 0, GL_RGBA, GL_UNSIGNED_BYTE, nullptr);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_NEAREST);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_NEAREST);

    glGenFramebuffers(1, &field_fbo_);
    glBindFramebuffer(GL_FRAMEBUFFER, field_fbo_);
    glFramebufferTexture2D(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, field_tex_, 0);
    if (glCheckFramebufferStatus(GL_FRAMEBUFFER) != GL_FRAMEBUFFER_COMPLETE) {
        std::fprintf(stderr, "romakase-ui: pixel-field FBO incomplete, disabling FBO cache\n");
        glDeleteFramebuffers(1, &field_fbo_);
        field_fbo_ = 0;
    }
    glBindFramebuffer(GL_FRAMEBUFFER, 0);
    glBindTexture(GL_TEXTURE_2D, 0);
}

bool GlRenderer::init(bool overlay_only) {
    batch_prog_ = link_program(kBatchVS, kBatchFS);
    rounded_prog_ = link_program(kRoundedVS, kRoundedFS);
    if (!batch_prog_ || !rounded_prog_) return false;

    if (!overlay_only) {
        para_prog_ = link_program(kParaVS, kParaFS);
        field_prog_ = link_program(kFieldVS, kFieldFS);
        if (!para_prog_ || !field_prog_) return false;
    }

    // Cache every uniform location once.
    u_batch_mode_ = glGetUniformLocation(batch_prog_, "uMode");
    u_batch_tex_ = glGetUniformLocation(batch_prog_, "uTex");
    glUseProgram(batch_prog_);
    glUniform1i(u_batch_tex_, 0);

    u_round_color_ = glGetUniformLocation(rounded_prog_, "uColor");
    u_round_size_ = glGetUniformLocation(rounded_prog_, "uSize");
    u_round_radius_ = glGetUniformLocation(rounded_prog_, "uRadius");

    if (!overlay_only) {
        u_para_has_tex_ = glGetUniformLocation(para_prog_, "uHasTex");
        u_para_tex_ = glGetUniformLocation(para_prog_, "uTex");
        u_para_fill_ = glGetUniformLocation(para_prog_, "uFillColor");
        u_para_brightness_ = glGetUniformLocation(para_prog_, "uBrightness");
        u_para_saturation_ = glGetUniformLocation(para_prog_, "uSaturation");
        u_para_opacity_ = glGetUniformLocation(para_prog_, "uOpacity");
        u_para_inner_w_ = glGetUniformLocation(para_prog_, "uInnerW");
        u_para_height_ = glGetUniformLocation(para_prog_, "uHeight");
        u_para_border_px_ = glGetUniformLocation(para_prog_, "uBorderPx");
        u_para_border_color_ = glGetUniformLocation(para_prog_, "uBorderColor");
        glUseProgram(para_prog_);
        glUniform1i(u_para_tex_, 0);

        u_field_time_ = glGetUniformLocation(field_prog_, "uTime");
        u_field_accent_ = glGetUniformLocation(field_prog_, "uAccent");
        u_field_opacity_ = glGetUniformLocation(field_prog_, "uOpacity");
        u_field_noise_ = glGetUniformLocation(field_prog_, "uNoiseTex");
        u_field_lut_ = glGetUniformLocation(field_prog_, "uCellLut");
        glUseProgram(field_prog_);
        glUniform1i(u_field_noise_, 0);
        glUniform1i(u_field_lut_, 1);
    }
    glUseProgram(0);

    // Static index buffer for batched quads (TL, TR, BL, BR -> 2 triangles).
    std::vector<uint16_t> indices(kMaxBatchQuads * 6);
    for (size_t q = 0; q < kMaxBatchQuads; ++q) {
        uint16_t v = static_cast<uint16_t>(q * 4);
        indices[q * 6 + 0] = v + 0;
        indices[q * 6 + 1] = v + 1;
        indices[q * 6 + 2] = v + 2;
        indices[q * 6 + 3] = v + 2;
        indices[q * 6 + 4] = v + 1;
        indices[q * 6 + 5] = v + 3;
    }

    glGenVertexArrays(1, &batch_vao_);
    glGenBuffers(1, &batch_vbo_);
    glGenBuffers(1, &batch_ebo_);
    glBindVertexArray(batch_vao_);
    glBindBuffer(GL_ARRAY_BUFFER, batch_vbo_);
    glBufferData(GL_ARRAY_BUFFER, kMaxBatchQuads * 4 * sizeof(BatchVert), nullptr, GL_STREAM_DRAW);
    glBindBuffer(GL_ELEMENT_ARRAY_BUFFER, batch_ebo_);
    glBufferData(GL_ELEMENT_ARRAY_BUFFER, indices.size() * sizeof(uint16_t), indices.data(), GL_STATIC_DRAW);
    glEnableVertexAttribArray(0);
    glVertexAttribPointer(0, 2, GL_FLOAT, GL_FALSE, sizeof(BatchVert), reinterpret_cast<void*>(0));
    glEnableVertexAttribArray(1);
    glVertexAttribPointer(1, 2, GL_FLOAT, GL_FALSE, sizeof(BatchVert), reinterpret_cast<void*>(2 * sizeof(float)));
    glEnableVertexAttribArray(2);
    glVertexAttribPointer(2, 4, GL_UNSIGNED_BYTE, GL_TRUE, sizeof(BatchVert), reinterpret_cast<void*>(4 * sizeof(float)));
    glBindVertexArray(0);

    // Preconfigured 4-float VAO (pos + uv) for rounded rects and pixel field.
    glGenVertexArrays(1, &single_vao_4_);
    glGenBuffers(1, &single_vbo_4_);
    glBindVertexArray(single_vao_4_);
    glBindBuffer(GL_ARRAY_BUFFER, single_vbo_4_);
    glBufferData(GL_ARRAY_BUFFER, sizeof(float) * 4 * 4, nullptr, GL_STREAM_DRAW);
    glEnableVertexAttribArray(0);
    glVertexAttribPointer(0, 2, GL_FLOAT, GL_FALSE, 4 * sizeof(float), nullptr);
    glEnableVertexAttribArray(1);
    glVertexAttribPointer(1, 2, GL_FLOAT, GL_FALSE, 4 * sizeof(float), reinterpret_cast<void*>(2 * sizeof(float)));
    glBindVertexArray(0);
    glBindBuffer(GL_ARRAY_BUFFER, 0);
    glBindBuffer(GL_ELEMENT_ARRAY_BUFFER, 0);

    if (!overlay_only) {
        // Preconfigured 6-float VAO (pos + uv + local) for parallelograms.
        glGenVertexArrays(1, &single_vao_6_);
        glGenBuffers(1, &single_vbo_6_);
        glBindVertexArray(single_vao_6_);
        glBindBuffer(GL_ARRAY_BUFFER, single_vbo_6_);
        glBufferData(GL_ARRAY_BUFFER, sizeof(float) * 4 * 6, nullptr, GL_STREAM_DRAW);
        glEnableVertexAttribArray(0);
        glVertexAttribPointer(0, 2, GL_FLOAT, GL_FALSE, 6 * sizeof(float), nullptr);
        glEnableVertexAttribArray(1);
        glVertexAttribPointer(1, 2, GL_FLOAT, GL_FALSE, 6 * sizeof(float), reinterpret_cast<void*>(2 * sizeof(float)));
        glEnableVertexAttribArray(2);
        glVertexAttribPointer(2, 2, GL_FLOAT, GL_FALSE, 6 * sizeof(float), reinterpret_cast<void*>(4 * sizeof(float)));
        glBindVertexArray(0);

        build_noise_and_field_resources();

        const auto make_mask = [](GLuint& tex, int w, int h, const uint8_t* data, GLint wrap_t) {
            glGenTextures(1, &tex);
            glBindTexture(GL_TEXTURE_2D, tex);
            glPixelStorei(GL_UNPACK_ALIGNMENT, 1);
            glTexImage2D(GL_TEXTURE_2D, 0, GL_R8, w, h, 0, GL_RED, GL_UNSIGNED_BYTE, data);
            glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
            glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, wrap_t);
            glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_NEAREST);
            glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_NEAREST);
        };

        // Stack one mask per ink, with the wordmark at the left and the R mark at the right.
        std::array<uint8_t, kLogoInks * kLogoTexW * kLogoH> masks{};
        for (int y = 0; y < kLogoH; ++y) {
            for (int x = 0; x < kLogoTexW; ++x) {
                const char ink = x < kWordW ? kWordmark[y][x] : kMark[y][x - kWordW];
                if (ink != '.') masks[((ink - '0') * kLogoH + y) * kLogoTexW + x] = 255;
            }
        }
        make_mask(logo_tex_, kLogoTexW, kLogoInks * kLogoH, masks.data(), GL_CLAMP_TO_EDGE);

        // One 4-row Bayer tile repeats down the edge.
        constexpr int kBayer4[4][4] = {{0, 8, 2, 10}, {12, 4, 14, 6}, {3, 11, 1, 9}, {15, 7, 13, 5}};
        std::array<uint8_t, 4 * kDitherCols> edge{};
        for (int y = 0; y < 4; ++y) {
            for (int x = 0; x < kDitherCols; ++x) {
                const float level = (1.0f - (x + 0.5f) / kDitherCols) * 16.0f;
                edge[y * kDitherCols + x] = level > kBayer4[y][x % 4] + 0.5f ? 255 : 0;
            }
        }
        make_mask(dither_tex_, kDitherCols, 4, edge.data(), GL_REPEAT);
        glBindTexture(GL_TEXTURE_2D, 0);
    }
    return true;
}

void GlRenderer::use_program(GLuint prog) {
    if (active_prog_ != prog) {
        glUseProgram(prog);
        active_prog_ = prog;
    }
}

void GlRenderer::bind_tex0(GLuint tex) {
    if (active_tex0_ != tex) {
        glActiveTexture(GL_TEXTURE0);
        glBindTexture(GL_TEXTURE_2D, tex);
        active_tex0_ = tex;
    }
}

void GlRenderer::begin_overlay(int win_w, int win_h) {
    win_w_ = std::max(1, win_w);
    win_h_ = std::max(1, win_h);
    float aspect = static_cast<float>(win_w_) / static_cast<float>(win_h_);
    vw_ = std::clamp(VH * aspect, 1080.0f, 2560.0f);
    scale_ = std::min(static_cast<float>(win_w_) / vw_, static_cast<float>(win_h_) / VH);
    off_x_ = (static_cast<float>(win_w_) - vw_ * scale_) * 0.5f;
    off_y_ = (static_cast<float>(win_h_) - VH * scale_) * 0.5f;

    batch_verts_.clear();
    batch_quads_ = 0;
    batch_mode_ = -1;
    batch_tex_ = 0;
    active_prog_ = 0;
    active_tex0_ = 0;

    glBindFramebuffer(GL_FRAMEBUFFER, 0);
    glViewport(0, 0, win_w_, win_h_);
    glDisable(GL_SCISSOR_TEST);
    glDisable(GL_DEPTH_TEST);
    glDisable(GL_STENCIL_TEST);
    glDisable(GL_CULL_FACE);
    glEnable(GL_BLEND);
    glBlendEquation(GL_FUNC_ADD);
    glBlendFuncSeparate(GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA, GL_ONE, GL_ONE_MINUS_SRC_ALPHA);
    glBindSampler(0, 0);
    glBindSampler(1, 0);
}

void GlRenderer::begin_frame(int win_w, int win_h, Color clear_color) {
    begin_overlay(win_w, win_h);
    glClearColor(clear_color.r, clear_color.g, clear_color.b, 1.0f);
    glClear(GL_COLOR_BUFFER_BIT);
}

void GlRenderer::end_frame() {
    flush_batch();
    glBindVertexArray(0);
    glBindBuffer(GL_ARRAY_BUFFER, 0);
}

void GlRenderer::flush_batch() {
    if (batch_quads_ == 0) return;

    use_program(batch_prog_);
    glUniform1i(u_batch_mode_, batch_mode_);
    if (batch_mode_ != 0) {
        bind_tex0(batch_tex_);
    }

    glBindVertexArray(batch_vao_);
    glBindBuffer(GL_ARRAY_BUFFER, batch_vbo_);
    // Constant-size orphan keeps Mesa BO pool reuse fast with zero sync stalls.
    glBufferData(GL_ARRAY_BUFFER,
                 static_cast<GLsizeiptr>(kMaxBatchQuads * 4 * sizeof(BatchVert)),
                 nullptr, GL_STREAM_DRAW);
    glBufferSubData(GL_ARRAY_BUFFER, 0,
                    static_cast<GLsizeiptr>(batch_verts_.size() * sizeof(BatchVert)),
                    batch_verts_.data());
    glDrawElements(GL_TRIANGLES, static_cast<GLsizei>(batch_quads_ * 6), GL_UNSIGNED_SHORT, nullptr);

    batch_verts_.clear();
    batch_quads_ = 0;
}

void GlRenderer::push_quad(int mode, GLuint tex,
                           float x0, float y0, float u0, float v0,
                           float x1, float y1, float u1, float v1,
                           float x2, float y2, float u2, float v2,
                           float x3, float y3, float u3, float v3,
                           Color color) {
    GLuint key_tex = (mode == 0) ? 0 : tex;
    if (batch_quads_ > 0 &&
        (batch_mode_ != mode || batch_tex_ != key_tex || batch_quads_ >= kMaxBatchQuads)) {
        flush_batch();
    }
    batch_mode_ = mode;
    batch_tex_ = key_tex;

    uint8_t r = to_u8(color.r);
    uint8_t g = to_u8(color.g);
    uint8_t b = to_u8(color.b);
    uint8_t a = to_u8(color.a);

    batch_verts_.push_back({x0, y0, u0, v0, r, g, b, a});
    batch_verts_.push_back({x1, y1, u1, v1, r, g, b, a});
    batch_verts_.push_back({x2, y2, u2, v2, r, g, b, a});
    batch_verts_.push_back({x3, y3, u3, v3, r, g, b, a});
    ++batch_quads_;
}

void GlRenderer::to_ndc(float vx, float vy, float& nx, float& ny) const {
    float px = off_x_ + vx * scale_;
    float py = off_y_ + vy * scale_;
    nx = (px / static_cast<float>(win_w_)) * 2.0f - 1.0f;
    ny = 1.0f - (py / static_cast<float>(win_h_)) * 2.0f;
}

void GlRenderer::draw_pixel_field(float time_sec, Color accent, float opacity) {
    if (!field_prog_) return;
    bool accent_changed = (accent.r != field_last_accent_.r ||
                           accent.g != field_last_accent_.g ||
                           accent.b != field_last_accent_.b ||
                           opacity != field_last_opacity_);
    bool need_update = !field_ready_ || accent_changed ||
                       std::abs(time_sec - field_last_time_) >= 0.032f;

    if (field_fbo_) {
        if (need_update) {
            flush_batch();
            glBindFramebuffer(GL_FRAMEBUFFER, field_fbo_);
            glViewport(0, 0, kFieldW, kFieldH);
            glDisable(GL_BLEND);

            // FBO orientation: row 0 (y=-1) maps to vUv.y=0 (top of screen), row 107 (y=+1) maps to vUv.y=1.
            const float fbo_verts[4 * 4] = {
                -1.0f, -1.0f, 0.0f, 0.0f,
                 1.0f, -1.0f, 1.0f, 0.0f,
                -1.0f,  1.0f, 0.0f, 1.0f,
                 1.0f,  1.0f, 1.0f, 1.0f,
            };

            use_program(field_prog_);
            glUniform1f(u_field_time_, time_sec);
            glUniform3f(u_field_accent_, accent.r, accent.g, accent.b);
            glUniform1f(u_field_opacity_, opacity);
            bind_tex0(noise_tex_);
            glActiveTexture(GL_TEXTURE1);
            glBindTexture(GL_TEXTURE_2D, cell_lut_tex_);

            glBindVertexArray(single_vao_4_);
            glBindBuffer(GL_ARRAY_BUFFER, single_vbo_4_);
            glBufferData(GL_ARRAY_BUFFER, sizeof(fbo_verts), fbo_verts, GL_STREAM_DRAW);
            glDrawArrays(GL_TRIANGLE_STRIP, 0, 4);

            glActiveTexture(GL_TEXTURE0);
            glBindFramebuffer(GL_FRAMEBUFFER, 0);
            glViewport(0, 0, win_w_, win_h_);
            glEnable(GL_BLEND);

            field_ready_ = true;
            field_last_time_ = time_sec;
            field_last_accent_ = accent;
            field_last_opacity_ = opacity;
        }

        // Blit 192x108 field_tex_ across full window with GL_NEAREST (100% crisp grid cells).
        push_quad(1, field_tex_,
                  -1.0f,  1.0f, 0.0f, 0.0f,
                   1.0f,  1.0f, 1.0f, 0.0f,
                  -1.0f, -1.0f, 0.0f, 1.0f,
                   1.0f, -1.0f, 1.0f, 1.0f,
                  Color{1.0f, 1.0f, 1.0f, 1.0f});
        return;
    }

    // Direct fallback if FBO unavailable.
    flush_batch();
    const float verts[4 * 4] = {
        -1.0f,  1.0f, 0.0f, 0.0f,
         1.0f,  1.0f, 1.0f, 0.0f,
        -1.0f, -1.0f, 0.0f, 1.0f,
         1.0f, -1.0f, 1.0f, 1.0f,
    };
    use_program(field_prog_);
    glUniform1f(u_field_time_, time_sec);
    glUniform3f(u_field_accent_, accent.r, accent.g, accent.b);
    glUniform1f(u_field_opacity_, opacity);
    bind_tex0(noise_tex_);
    glActiveTexture(GL_TEXTURE1);
    glBindTexture(GL_TEXTURE_2D, cell_lut_tex_);

    glBindVertexArray(single_vao_4_);
    glBindBuffer(GL_ARRAY_BUFFER, single_vbo_4_);
    glBufferData(GL_ARRAY_BUFFER, sizeof(verts), verts, GL_STREAM_DRAW);
    glDrawArrays(GL_TRIANGLE_STRIP, 0, 4);
    glActiveTexture(GL_TEXTURE0);
}

void GlRenderer::draw_full_rule(float y, float thickness, Color color) {
    float dummy_x = 0.0f, y0 = 0.0f, y1 = 0.0f;
    to_ndc(0.0f, y, dummy_x, y0);
    to_ndc(0.0f, y + thickness, dummy_x, y1);
    if (std::abs(y0 - y1) < 2.0f / static_cast<float>(win_h_)) {
        y1 = y0 - 2.0f / static_cast<float>(win_h_);
    }

    push_quad(0, 0,
              -1.0f, y0, 0.0f, 0.0f,
               1.0f, y0, 1.0f, 0.0f,
              -1.0f, y1, 0.0f, 1.0f,
               1.0f, y1, 1.0f, 1.0f,
              color);
}

void GlRenderer::draw_rect(float x, float y, float w, float h, Color color, float radius) {
    float x0, y0, x1, y1;
    to_ndc(x, y, x0, y0);
    to_ndc(x + w, y + h, x1, y1);

    if (radius <= 0.0f) {
        push_quad(0, 0,
                  x0, y0, 0.0f, 0.0f,
                  x1, y0, 1.0f, 0.0f,
                  x0, y1, 0.0f, 1.0f,
                  x1, y1, 1.0f, 1.0f,
                  color);
        return;
    }

    flush_batch();
    const float verts[4 * 4] = {
        x0, y0, 0.0f, 0.0f,
        x1, y0, 1.0f, 0.0f,
        x0, y1, 0.0f, 1.0f,
        x1, y1, 1.0f, 1.0f,
    };

    use_program(rounded_prog_);
    glUniform4f(u_round_color_, color.r, color.g, color.b, color.a);
    glUniform2f(u_round_size_, w * scale_, h * scale_);
    glUniform1f(u_round_radius_, radius * scale_);

    glBindVertexArray(single_vao_4_);
    glBindBuffer(GL_ARRAY_BUFFER, single_vbo_4_);
    glBufferData(GL_ARRAY_BUFFER, sizeof(verts), verts, GL_STREAM_DRAW);
    glDrawArrays(GL_TRIANGLE_STRIP, 0, 4);
}

void GlRenderer::draw_rect_outline(float x, float y, float w, float h, float b, Color color) {
    draw_rect(x, y, w, b, color);
    draw_rect(x, y + h - b, w, b, color);
    draw_rect(x, y + b, b, h - 2.0f * b, color);
    draw_rect(x + w - b, y + b, b, h - 2.0f * b, color);
}

void GlRenderer::draw_texture(GLuint tex, float x, float y, float w, float h, Color tint,
                              float u0, float v0, float u1, float v1) {
    if (!tex) return;
    float x0, y0, x1, y1;
    to_ndc(x, y, x0, y0);
    to_ndc(x + w, y + h, x1, y1);
    push_quad(1, tex,
              x0, y0, u0, v0,
              x1, y0, u1, v0,
              x0, y1, u0, v1,
              x1, y1, u1, v1,
              tint);
}

void GlRenderer::draw_glyph(GLuint tex, float x, float y, float w, float h,
                            float u0, float v0, float u1, float v1, Color color) {
    if (!tex) return;
    float x0, y0, x1, y1;
    to_ndc(x, y, x0, y0);
    to_ndc(x + w, y + h, x1, y1);
    push_quad(2, tex,
              x0, y0, u0, v0,
              x1, y0, u1, v0,
              x0, y1, u0, v1,
              x1, y1, u1, v1,
              color);
}

void GlRenderer::draw_para_common(
    GLuint tex, const float verts[4 * 6],
    float brightness, float saturation, float opacity,
    float inner_w, float h, float border_px,
    Color border_color, Color fallback_fill) {
    if (!para_prog_) return;
    flush_batch();

    use_program(para_prog_);
    glUniform1i(u_para_has_tex_, tex ? 1 : 0);
    glUniform4f(u_para_fill_, fallback_fill.r, fallback_fill.g, fallback_fill.b, fallback_fill.a);
    glUniform1f(u_para_brightness_, brightness);
    glUniform1f(u_para_saturation_, saturation);
    glUniform1f(u_para_opacity_, opacity);
    glUniform1f(u_para_inner_w_, inner_w * scale_);
    glUniform1f(u_para_height_, h * scale_);
    glUniform1f(u_para_border_px_, border_px * scale_);
    glUniform4f(u_para_border_color_, border_color.r, border_color.g, border_color.b, border_color.a);

    if (tex) bind_tex0(tex);

    glBindVertexArray(single_vao_6_);
    glBindBuffer(GL_ARRAY_BUFFER, single_vbo_6_);
    glBufferData(GL_ARRAY_BUFFER, sizeof(float) * 4 * 6, verts, GL_STREAM_DRAW);
    glDrawArrays(GL_TRIANGLE_STRIP, 0, 4);
}

void GlRenderer::draw_parallelogram(
    GLuint tex, int tex_w, int tex_h,
    float cx, float cy, float inner_w, float h,
    float focus_x, float focus_y,
    float brightness, float saturation, float opacity,
    float border_px, Color border_color, Color fallback_fill) {
    float dx = h * SLOPE;
    float bb_w = inner_w + dx;
    float left_bb = cx - bb_w * 0.5f;
    float top_bb = cy - h * 0.5f;

    float tl_x = cx - inner_w * 0.5f + dx * 0.5f;
    float tr_x = cx + inner_w * 0.5f + dx * 0.5f;
    float bl_x = cx - inner_w * 0.5f - dx * 0.5f;
    float br_x = cx + inner_w * 0.5f - dx * 0.5f;
    float top_y = cy - h * 0.5f;
    float bot_y = cy + h * 0.5f;

    float u_off = 0.0f, u_span = 1.0f;
    float v_off = 0.0f, v_span = 1.0f;
    if (tex && tex_w > 0 && tex_h > 0) {
        float box_aspect = bb_w / h;
        float tex_aspect = static_cast<float>(tex_w) / static_cast<float>(tex_h);
        if (tex_aspect > box_aspect) {
            u_span = box_aspect / tex_aspect;
            u_off = std::clamp(focus_x - u_span * 0.5f, 0.0f, 1.0f - u_span);
        } else {
            v_span = tex_aspect / box_aspect;
            v_off = std::clamp(focus_y - v_span * 0.5f, 0.0f, 1.0f - v_span);
        }
    }

    auto make_v = [&](float vx, float vy, float lx, float ly, float out[6]) {
        to_ndc(vx, vy, out[0], out[1]);
        float bx = (vx - left_bb) / bb_w;
        float by = (vy - top_bb) / h;
        out[2] = u_off + bx * u_span;
        out[3] = v_off + by * v_span;
        out[4] = lx;
        out[5] = ly;
    };

    float verts[4 * 6];
    make_v(tl_x, top_y, -0.5f, -0.5f, &verts[0]);
    make_v(tr_x, top_y,  0.5f, -0.5f, &verts[6]);
    make_v(bl_x, bot_y, -0.5f,  0.5f, &verts[12]);
    make_v(br_x, bot_y,  0.5f,  0.5f, &verts[18]);

    draw_para_common(tex, verts, brightness, saturation, opacity,
                     inner_w, h, border_px, border_color, fallback_fill);
}

void GlRenderer::draw_parallelogram_strip(
    GLuint tex, int tex_w, int tex_h,
    float cx, float cy, float inner_w, float h,
    float band_cy, float strip_focus_y,
    float opacity, float border_px, Color border_color, Color fallback_fill) {
    float dx = h * SLOPE;
    float tl_x = cx - inner_w * 0.5f + dx * 0.5f;
    float tr_x = cx + inner_w * 0.5f + dx * 0.5f;
    float bl_x = cx - inner_w * 0.5f - dx * 0.5f;
    float br_x = cx + inner_w * 0.5f - dx * 0.5f;
    float top_y = cy - h * 0.5f;
    float bot_y = cy + h * 0.5f;

    float v_off = 0.0f, v_span = 1.0f;
    if (tex && tex_w > 0 && tex_h > 0) {
        float strip_aspect = vw_ / h;
        float tex_aspect = static_cast<float>(tex_w) / static_cast<float>(tex_h);
        if (tex_aspect < strip_aspect) {
            v_span = tex_aspect / strip_aspect;
            v_off = std::clamp(strip_focus_y - v_span * 0.5f, 0.0f, 1.0f - v_span);
        }
    }

    float strip_top = band_cy - h * 0.5f;
    auto make_v = [&](float vx, float vy, float lx, float ly, float out[6]) {
        to_ndc(vx, vy, out[0], out[1]);
        float sx = vx / vw_;
        float sy = (vy - strip_top) / h;
        out[2] = sx;
        out[3] = v_off + sy * v_span;
        out[4] = lx;
        out[5] = ly;
    };

    float verts[4 * 6];
    make_v(tl_x, top_y, -0.5f, -0.5f, &verts[0]);
    make_v(tr_x, top_y,  0.5f, -0.5f, &verts[6]);
    make_v(bl_x, bot_y, -0.5f,  0.5f, &verts[12]);
    make_v(br_x, bot_y,  0.5f,  0.5f, &verts[18]);

    draw_para_common(tex, verts, 1.0f, 1.0f, opacity,
                     inner_w, h, border_px, border_color, fallback_fill);
}

void GlRenderer::draw_logo(float x, float y_center, float height, const Scheme& scheme, float opacity,
                           bool centered, bool mark_only) {
    if (!logo_tex_) return;
    const float cell = std::max(1.0f, std::round(height * scale_ / kLogoH)) / scale_;
    const float w = (mark_only ? kMarkW : kWordW) * cell, h = kLogoH * cell;
    const float left = std::round((x - (centered ? w * 0.5f : 0.0f)) * scale_) / scale_;
    const float top = std::round((y_center - h * 0.5f) * scale_) / scale_;
    const float split = static_cast<float>(kWordW) / kLogoTexW;
    const float u0 = mark_only ? split : 0.0f, u1 = mark_only ? 1.0f : split;
    const Color inks[kLogoInks] = {scheme.bright_fg, scheme.dark_fg, scheme.selection, scheme.muted, scheme.accent};
    for (int i = 0; i < kLogoInks; ++i) {
        draw_glyph(logo_tex_, left, top, w, h, u0, static_cast<float>(i) / kLogoInks,
                   u1, static_cast<float>(i + 1) / kLogoInks, inks[i].with_alpha(opacity));
    }
}

void GlRenderer::draw_tiles(float x, float y, int count, float unit, float head, float trail,
                            const Scheme& scheme, float opacity) {
    for (int i = 0; i < count; ++i) {
        const float d = head - i;
        const float light = std::clamp(1.0f - std::max(-d, d / trail), 0.0f, 1.0f);
        Color ink = mix(scheme.muted, scheme.accent, light);
        ink = mix(ink, scheme.bright_fg, std::max(0.0f, 4.0f * light - 3.0f));
        for (int row = -1; row <= 1; ++row) {
            draw_rect(x + (6 * i - row) * unit, y + row * 2 * unit, 4 * unit, 2 * unit, ink.with_alpha(opacity));
        }
    }
}

void GlRenderer::draw_dither_edge(float x, float y, float cell, float h, Color color) {
    if (!dither_tex_) return;
    cell = std::max(1.0f, std::round(cell * scale_)) / scale_;
    draw_glyph(dither_tex_, x, y, kDitherCols * cell, h, 0.0f, 0.0f, 1.0f, h / (4.0f * cell), color);
}

bool GlRenderer::save_screenshot(const std::string& path) {
    flush_batch();
    glFinish();
    std::vector<uint8_t> rgba(static_cast<size_t>(win_w_) * static_cast<size_t>(win_h_) * 4);
    glPixelStorei(GL_PACK_ALIGNMENT, 4);
    glReadPixels(0, 0, win_w_, win_h_, GL_RGBA, GL_UNSIGNED_BYTE, rgba.data());
    return write_png_rgba(path, win_w_, win_h_, rgba.data(), true);
}

} // namespace rk
