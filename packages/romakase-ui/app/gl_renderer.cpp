#include "gl_renderer.hpp"
#include "image.hpp"

#include <algorithm>
#include <cmath>
#include <cstdio>
#include <vector>

namespace rk {

namespace {

const char* kQuadVS = R"(#version 300 es
precision highp float;
layout(location = 0) in vec2 aPos;
layout(location = 1) in vec2 aUv;
out vec2 vUv;
void main() {
    vUv = aUv;
    gl_Position = vec4(aPos, 0.0, 1.0);
}
)";

// uMode: 0 = solid/rounded rect, 1 = RGBA texture * color, 2 = R8 glyph * color
const char* kQuadFS = R"(#version 300 es
precision highp float;
in vec2 vUv;
out vec4 fragColor;

uniform int uMode;
uniform vec4 uColor;
uniform vec2 uSize;
uniform float uRadius;
uniform sampler2D uTex;

void main() {
    if (uMode == 0) {
        if (uRadius > 0.0) {
            vec2 p = (vUv - 0.5) * uSize;
            vec2 b = uSize * 0.5 - vec2(uRadius);
            vec2 d = abs(p) - b;
            float sdf = length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - uRadius;
            float alpha = 1.0 - smoothstep(-0.75, 0.75, sdf);
            fragColor = vec4(uColor.rgb, uColor.a * alpha);
        } else {
            fragColor = uColor;
        }
    } else if (uMode == 1) {
        vec4 s = texture(uTex, vUv);
        fragColor = s * uColor;
    } else {
        float a = texture(uTex, vUv).r;
        fragColor = vec4(uColor.rgb, uColor.a * a);
    }
}
)";

const char* kParaVS = R"(#version 300 es
precision highp float;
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

const char* kParaFS = R"(#version 300 es
precision highp float;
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
        // cos(atan(0.22)) = 0.976654 converts horizontal offset to perpendicular edge distance
        float distX = (0.5 - abs(vLocal.x)) * uInnerW * 0.976654;
        float distY = (0.5 - abs(vLocal.y)) * uHeight;
        float edgeDist = min(distX, distY);
        float borderMix = 1.0 - smoothstep(uBorderPx - 0.45, uBorderPx + 0.45, edgeDist);
        if (borderMix > 0.001) {
            float outA = max(base.a, uBorderColor.a * borderMix);
            vec3 outRgb = mix(base.rgb, uBorderColor.rgb, borderMix * uBorderColor.a);
            base = vec4(outRgb, outA);
        }
    }

    fragColor = base;
}
)";

const char* kFieldVS = R"(#version 300 es
precision highp float;
layout(location = 0) in vec2 aPos;
layout(location = 1) in vec2 aUv;
out vec2 vUv;
void main() {
    vUv = aUv;
    gl_Position = vec4(aPos, 0.0, 1.0);
}
)";

const char* kFieldFS = R"(#version 300 es
precision highp float;
in vec2 vUv;
out vec4 fragColor;

uniform float uTime;
uniform vec3 uAccent;
uniform float uOpacity;
uniform sampler2D uNoiseTex;
uniform sampler2D uHashTex;

const float BAYER8[64] = float[64](
     0.0, 32.0,  8.0, 40.0,  2.0, 34.0, 10.0, 42.0,
    48.0, 16.0, 56.0, 24.0, 50.0, 18.0, 58.0, 26.0,
    12.0, 44.0,  4.0, 36.0, 14.0, 46.0,  6.0, 38.0,
    60.0, 28.0, 52.0, 20.0, 62.0, 30.0, 54.0, 22.0,
     3.0, 35.0, 11.0, 43.0,  1.0, 33.0,  9.0, 41.0,
    51.0, 19.0, 59.0, 27.0, 49.0, 17.0, 57.0, 25.0,
    15.0, 47.0,  7.0, 39.0, 13.0, 45.0,  5.0, 37.0,
    63.0, 31.0, 55.0, 23.0, 61.0, 29.0, 53.0, 21.0
);

void main() {
    vec2 grid = vec2(192.0, 108.0);
    vec2 cell = floor(vUv * grid);
    float x = cell.x;
    float y = cell.y;

    if (y < 7.0 || y > 98.0) {
        discard;
    }

    float edgeV = min(1.0, min((y - 6.0) / 8.0, (99.0 - y) / 8.0));
    float nx = (x / 192.0) * 2.0 - 1.0;
    float ny = (y / 108.0) * 2.0 - 1.0;
    float dx = nx * 1.15;
    float dy = (ny - 0.04) * 1.35;
    float dist = sqrt(dx * dx + dy * dy);
    float radial = clamp((dist - 0.36) / 0.72, 0.0, 1.0);
    float env = (0.14 + 0.86 * radial * radial) * edgeV;
    if (env <= 0.004) {
        discard;
    }

    int bx = int(mod(x, 8.0));
    int by = int(mod(y, 8.0));
    float b = (BAYER8[by * 8 + bx] + 0.5) / 64.0;
    float h = texture(uHashTex, (cell + 0.5) / 64.0).r;
    float thresh = 0.78 * b + 0.22 * h;

    float phaseIdx = mod(y * 37.0 + x * 11.0, 4096.0);
    vec2 phaseUv = (vec2(mod(phaseIdx, 64.0), floor(phaseIdx / 64.0)) + 0.5) / 64.0;
    float phase = texture(uHashTex, phaseUv).r * 6.2831853;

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
        discard;
    }

    float shade = 0.44;
    if (glow > 0.24) shade = 1.0;
    else if (glow > 0.08 || val > thresh + 0.18) shade = 0.72;

    fragColor = vec4(uAccent * shade, uOpacity);
}
)";

// 71x8 grid rectangles extracted from wordmark-{shadow,top,bottom}.svg (divided by 16).
struct PixelRect { uint8_t x, y, w, h; };

constexpr PixelRect kWordmarkShadow[] = {
    {2,1,3,1},{11,1,3,1},{25,1,1,1},{30,1,1,1},{38,1,1,1},{42,1,2,1},{48,1,1,1},{56,1,3,1},{65,1,6,1},
    {2,2,1,1},{7,2,1,1},{11,2,1,1},{16,2,1,1},{25,2,1,1},{29,2,2,1},{38,2,1,1},{41,2,2,1},{47,2,2,1},{56,2,1,1},{60,2,2,1},{65,2,1,1},
    {2,3,1,1},{7,3,1,1},{11,3,1,1},{16,3,1,1},{25,3,1,1},{29,3,1,1},{34,3,1,1},{40,3,2,1},{47,3,1,1},{52,3,1,1},
    {5,4,3,1},{11,4,1,1},{16,4,1,1},{20,4,1,1},{22,4,1,1},{25,4,1,1},{34,4,1,1},{52,4,1,1},{56,4,3,1},{65,4,5,1},
    {2,5,1,1},{11,5,1,1},{16,5,1,1},{20,5,1,1},{22,5,1,1},{25,5,1,1},{29,5,3,1},{34,5,1,1},{38,5,1,1},{47,5,3,1},{52,5,1,1},{61,5,1,1},{65,5,1,1},
    {2,6,1,1},{15,6,2,1},{20,6,1,1},{25,6,1,1},{29,6,1,1},{34,6,1,1},{38,6,1,1},{47,6,1,1},{52,6,1,1},{60,6,2,1},
    {1,7,2,1},{5,7,3,1},{11,7,5,1},{19,7,2,1},{24,7,2,1},{28,7,2,1},{33,7,2,1},{37,7,2,1},{41,7,3,1},{46,7,2,1},{51,7,2,1},{56,7,5,1},{64,7,7,1},
};

constexpr PixelRect kWordmarkTop[] = {
    {0,0,6,1},{10,0,5,1},{18,0,2,1},{23,0,2,1},{29,0,3,1},{36,0,2,1},{41,0,2,1},{47,0,3,1},{55,0,5,1},{63,0,7,1},
    {0,1,2,1},{5,1,2,1},{9,1,2,1},{14,1,2,1},{18,1,3,1},{22,1,3,1},{28,1,2,1},{31,1,2,1},{36,1,2,1},{40,1,2,1},{46,1,2,1},{49,1,2,1},{54,1,2,1},{59,1,2,1},{63,1,2,1},
    {0,2,2,1},{5,2,2,1},{9,2,2,1},{14,2,2,1},{18,2,7,1},{27,2,2,1},{32,2,2,1},{36,2,2,1},{39,2,2,1},{45,2,2,1},{50,2,2,1},{54,2,2,1},{63,2,2,1},
};

constexpr PixelRect kWordmarkBottom[] = {
    {0,3,2,1},{4,3,3,1},{9,3,2,1},{14,3,2,1},{18,3,7,1},{27,3,2,1},{32,3,2,1},{36,3,4,1},{45,3,2,1},{50,3,2,1},{55,3,5,1},{63,3,6,1},
    {0,4,5,1},{9,4,2,1},{14,4,2,1},{18,4,2,1},{21,4,1,1},{23,4,2,1},{27,4,7,1},{36,4,5,1},{45,4,7,1},{59,4,2,1},{63,4,2,1},
    {0,5,2,1},{3,5,3,1},{9,5,2,1},{14,5,2,1},{18,5,2,1},{23,5,2,1},{27,5,2,1},{32,5,2,1},{36,5,2,1},{39,5,3,1},{45,5,2,1},{50,5,2,1},{54,5,2,1},{59,5,2,1},{63,5,2,1},
    {0,6,2,1},{4,6,3,1},{10,6,5,1},{18,6,2,1},{23,6,2,1},{27,6,2,1},{32,6,2,1},{36,6,2,1},{40,6,3,1},{45,6,2,1},{50,6,2,1},{55,6,5,1},{63,6,7,1},
};

} // namespace

GlRenderer::GlRenderer() = default;

GlRenderer::~GlRenderer() {
    if (noise_tex_) glDeleteTextures(1, &noise_tex_);
    if (hash_tex_) glDeleteTextures(1, &hash_tex_);
    if (vbo_) glDeleteBuffers(1, &vbo_);
    if (vao_) glDeleteVertexArrays(1, &vao_);
    if (quad_prog_) glDeleteProgram(quad_prog_);
    if (para_prog_) glDeleteProgram(para_prog_);
    if (field_prog_) glDeleteProgram(field_prog_);
}

GLuint GlRenderer::compile_shader(GLenum type, const char* src) {
    GLuint sh = glCreateShader(type);
    glShaderSource(sh, 1, &src, nullptr);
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

void GlRenderer::build_noise_textures() {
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

    // 64x64 hash values (matches build-pixel-field.py seed 663316).
    std::vector<uint8_t> hash_u8(64 * 64);
    s = 663316u;
    for (int i = 0; i < 64 * 64; ++i) {
        s = s * 1664525u + 1013904223u;
        hash_u8[i] = static_cast<uint8_t>(s >> 24);
    }
    glGenTextures(1, &hash_tex_);
    glBindTexture(GL_TEXTURE_2D, hash_tex_);
    glTexImage2D(GL_TEXTURE_2D, 0, GL_R8, 64, 64, 0, GL_RED, GL_UNSIGNED_BYTE, hash_u8.data());
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_REPEAT);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_REPEAT);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_NEAREST);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_NEAREST);
    glBindTexture(GL_TEXTURE_2D, 0);
}

bool GlRenderer::init() {
    quad_prog_ = link_program(kQuadVS, kQuadFS);
    para_prog_ = link_program(kParaVS, kParaFS);
    field_prog_ = link_program(kFieldVS, kFieldFS);
    if (!quad_prog_ || !para_prog_ || !field_prog_) return false;

    glGenVertexArrays(1, &vao_);
    glGenBuffers(1, &vbo_);
    glBindVertexArray(vao_);
    glBindBuffer(GL_ARRAY_BUFFER, vbo_);
    glBufferData(GL_ARRAY_BUFFER, sizeof(float) * 6 * 6, nullptr, GL_DYNAMIC_DRAW);
    glBindVertexArray(0);

    build_noise_textures();
    return true;
}

void GlRenderer::begin_frame(int win_w, int win_h, Color clear_color) {
    win_w_ = std::max(1, win_w);
    win_h_ = std::max(1, win_h);
    float aspect = static_cast<float>(win_w_) / static_cast<float>(win_h_);
    vw_ = std::clamp(VH * aspect, 1080.0f, 2560.0f);
    scale_ = std::min(static_cast<float>(win_w_) / vw_, static_cast<float>(win_h_) / VH);
    off_x_ = (static_cast<float>(win_w_) - vw_ * scale_) * 0.5f;
    off_y_ = (static_cast<float>(win_h_) - VH * scale_) * 0.5f;

    glViewport(0, 0, win_w_, win_h_);
    glDisable(GL_DEPTH_TEST);
    glDisable(GL_CULL_FACE);
    glEnable(GL_BLEND);
    glBlendFunc(GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA);
    glClearColor(clear_color.r, clear_color.g, clear_color.b, 1.0f);
    glClear(GL_COLOR_BUFFER_BIT);
}

void GlRenderer::to_ndc(float vx, float vy, float& nx, float& ny) const {
    float px = off_x_ + vx * scale_;
    float py = off_y_ + vy * scale_;
    nx = (px / static_cast<float>(win_w_)) * 2.0f - 1.0f;
    ny = 1.0f - (py / static_cast<float>(win_h_)) * 2.0f;
}

void GlRenderer::draw_pixel_field(float time_sec, Color accent, float opacity) {
    const float verts[4 * 4] = {
        -1.0f,  1.0f, 0.0f, 0.0f,
         1.0f,  1.0f, 1.0f, 0.0f,
        -1.0f, -1.0f, 0.0f, 1.0f,
         1.0f, -1.0f, 1.0f, 1.0f,
    };

    glUseProgram(field_prog_);
    glUniform1f(glGetUniformLocation(field_prog_, "uTime"), time_sec);
    glUniform3f(glGetUniformLocation(field_prog_, "uAccent"), accent.r, accent.g, accent.b);
    glUniform1f(glGetUniformLocation(field_prog_, "uOpacity"), opacity);
    glActiveTexture(GL_TEXTURE0);
    glBindTexture(GL_TEXTURE_2D, noise_tex_);
    glUniform1i(glGetUniformLocation(field_prog_, "uNoiseTex"), 0);
    glActiveTexture(GL_TEXTURE1);
    glBindTexture(GL_TEXTURE_2D, hash_tex_);
    glUniform1i(glGetUniformLocation(field_prog_, "uHashTex"), 1);

    glBindVertexArray(vao_);
    glBindBuffer(GL_ARRAY_BUFFER, vbo_);
    glBufferSubData(GL_ARRAY_BUFFER, 0, sizeof(verts), verts);
    glEnableVertexAttribArray(0);
    glVertexAttribPointer(0, 2, GL_FLOAT, GL_FALSE, 4 * sizeof(float), nullptr);
    glEnableVertexAttribArray(1);
    glVertexAttribPointer(1, 2, GL_FLOAT, GL_FALSE, 4 * sizeof(float), reinterpret_cast<void*>(2 * sizeof(float)));
    glDisableVertexAttribArray(2);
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

    const float verts[4 * 4] = {
        -1.0f, y0, 0.0f, 0.0f,
         1.0f, y0, 1.0f, 0.0f,
        -1.0f, y1, 0.0f, 1.0f,
         1.0f, y1, 1.0f, 1.0f,
    };

    glUseProgram(quad_prog_);
    glUniform1i(glGetUniformLocation(quad_prog_, "uMode"), 0);
    glUniform4f(glGetUniformLocation(quad_prog_, "uColor"), color.r, color.g, color.b, color.a);
    glUniform2f(glGetUniformLocation(quad_prog_, "uSize"), static_cast<float>(win_w_), thickness);
    glUniform1f(glGetUniformLocation(quad_prog_, "uRadius"), 0.0f);

    glBindVertexArray(vao_);
    glBindBuffer(GL_ARRAY_BUFFER, vbo_);
    glBufferSubData(GL_ARRAY_BUFFER, 0, sizeof(verts), verts);
    glEnableVertexAttribArray(0);
    glVertexAttribPointer(0, 2, GL_FLOAT, GL_FALSE, 4 * sizeof(float), nullptr);
    glEnableVertexAttribArray(1);
    glVertexAttribPointer(1, 2, GL_FLOAT, GL_FALSE, 4 * sizeof(float), reinterpret_cast<void*>(2 * sizeof(float)));
    glDisableVertexAttribArray(2);
    glDrawArrays(GL_TRIANGLE_STRIP, 0, 4);
}

void GlRenderer::draw_rect(float x, float y, float w, float h, Color color, float radius) {
    float x0, y0, x1, y1;
    to_ndc(x, y, x0, y0);
    to_ndc(x + w, y + h, x1, y1);
    const float verts[4 * 4] = {
        x0, y0, 0.0f, 0.0f,
        x1, y0, 1.0f, 0.0f,
        x0, y1, 0.0f, 1.0f,
        x1, y1, 1.0f, 1.0f,
    };

    glUseProgram(quad_prog_);
    glUniform1i(glGetUniformLocation(quad_prog_, "uMode"), 0);
    glUniform4f(glGetUniformLocation(quad_prog_, "uColor"), color.r, color.g, color.b, color.a);
    glUniform2f(glGetUniformLocation(quad_prog_, "uSize"), w * scale_, h * scale_);
    glUniform1f(glGetUniformLocation(quad_prog_, "uRadius"), radius * scale_);

    glBindVertexArray(vao_);
    glBindBuffer(GL_ARRAY_BUFFER, vbo_);
    glBufferSubData(GL_ARRAY_BUFFER, 0, sizeof(verts), verts);
    glEnableVertexAttribArray(0);
    glVertexAttribPointer(0, 2, GL_FLOAT, GL_FALSE, 4 * sizeof(float), nullptr);
    glEnableVertexAttribArray(1);
    glVertexAttribPointer(1, 2, GL_FLOAT, GL_FALSE, 4 * sizeof(float), reinterpret_cast<void*>(2 * sizeof(float)));
    glDisableVertexAttribArray(2);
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
    const float verts[4 * 4] = {
        x0, y0, u0, v0,
        x1, y0, u1, v0,
        x0, y1, u0, v1,
        x1, y1, u1, v1,
    };

    glUseProgram(quad_prog_);
    glUniform1i(glGetUniformLocation(quad_prog_, "uMode"), 1);
    glUniform4f(glGetUniformLocation(quad_prog_, "uColor"), tint.r, tint.g, tint.b, tint.a);
    glActiveTexture(GL_TEXTURE0);
    glBindTexture(GL_TEXTURE_2D, tex);
    glUniform1i(glGetUniformLocation(quad_prog_, "uTex"), 0);

    glBindVertexArray(vao_);
    glBindBuffer(GL_ARRAY_BUFFER, vbo_);
    glBufferSubData(GL_ARRAY_BUFFER, 0, sizeof(verts), verts);
    glEnableVertexAttribArray(0);
    glVertexAttribPointer(0, 2, GL_FLOAT, GL_FALSE, 4 * sizeof(float), nullptr);
    glEnableVertexAttribArray(1);
    glVertexAttribPointer(1, 2, GL_FLOAT, GL_FALSE, 4 * sizeof(float), reinterpret_cast<void*>(2 * sizeof(float)));
    glDisableVertexAttribArray(2);
    glDrawArrays(GL_TRIANGLE_STRIP, 0, 4);
}

void GlRenderer::draw_glyph(GLuint tex, float x, float y, float w, float h,
                            float u0, float v0, float u1, float v1, Color color) {
    if (!tex) return;
    float x0, y0, x1, y1;
    to_ndc(x, y, x0, y0);
    to_ndc(x + w, y + h, x1, y1);
    const float verts[4 * 4] = {
        x0, y0, u0, v0,
        x1, y0, u1, v0,
        x0, y1, u0, v1,
        x1, y1, u1, v1,
    };

    glUseProgram(quad_prog_);
    glUniform1i(glGetUniformLocation(quad_prog_, "uMode"), 2);
    glUniform4f(glGetUniformLocation(quad_prog_, "uColor"), color.r, color.g, color.b, color.a);
    glActiveTexture(GL_TEXTURE0);
    glBindTexture(GL_TEXTURE_2D, tex);
    glUniform1i(glGetUniformLocation(quad_prog_, "uTex"), 0);

    glBindVertexArray(vao_);
    glBindBuffer(GL_ARRAY_BUFFER, vbo_);
    glBufferSubData(GL_ARRAY_BUFFER, 0, sizeof(verts), verts);
    glEnableVertexAttribArray(0);
    glVertexAttribPointer(0, 2, GL_FLOAT, GL_FALSE, 4 * sizeof(float), nullptr);
    glEnableVertexAttribArray(1);
    glVertexAttribPointer(1, 2, GL_FLOAT, GL_FALSE, 4 * sizeof(float), reinterpret_cast<void*>(2 * sizeof(float)));
    glDisableVertexAttribArray(2);
    glDrawArrays(GL_TRIANGLE_STRIP, 0, 4);
}

void GlRenderer::draw_glyph_rotated(GLuint tex, float cx, float cy, float w, float h, float angle_rad,
                                    float u0, float v0, float u1, float v1, Color color) {
    if (!tex) return;
    float hw = w * 0.5f;
    float hh = h * 0.5f;
    float c = std::cos(angle_rad);
    float s = std::sin(angle_rad);

    auto rot_ndc = [&](float lx, float ly, float& ox, float& oy) {
        float vx = cx + lx * c - ly * s;
        float vy = cy + lx * s + ly * c;
        to_ndc(vx, vy, ox, oy);
    };

    float x0, y0, x1, y1, x2, y2, x3, y3;
    rot_ndc(-hw, -hh, x0, y0);
    rot_ndc( hw, -hh, x1, y1);
    rot_ndc(-hw,  hh, x2, y2);
    rot_ndc( hw,  hh, x3, y3);

    const float verts[4 * 4] = {
        x0, y0, u0, v0,
        x1, y1, u1, v0,
        x2, y2, u0, v1,
        x3, y3, u1, v1,
    };

    glUseProgram(quad_prog_);
    glUniform1i(glGetUniformLocation(quad_prog_, "uMode"), 2);
    glUniform4f(glGetUniformLocation(quad_prog_, "uColor"), color.r, color.g, color.b, color.a);
    glActiveTexture(GL_TEXTURE0);
    glBindTexture(GL_TEXTURE_2D, tex);
    glUniform1i(glGetUniformLocation(quad_prog_, "uTex"), 0);

    glBindVertexArray(vao_);
    glBindBuffer(GL_ARRAY_BUFFER, vbo_);
    glBufferSubData(GL_ARRAY_BUFFER, 0, sizeof(verts), verts);
    glEnableVertexAttribArray(0);
    glVertexAttribPointer(0, 2, GL_FLOAT, GL_FALSE, 4 * sizeof(float), nullptr);
    glEnableVertexAttribArray(1);
    glVertexAttribPointer(1, 2, GL_FLOAT, GL_FALSE, 4 * sizeof(float), reinterpret_cast<void*>(2 * sizeof(float)));
    glDisableVertexAttribArray(2);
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

    glUseProgram(para_prog_);
    glUniform1i(glGetUniformLocation(para_prog_, "uHasTex"), tex ? 1 : 0);
    glUniform4f(glGetUniformLocation(para_prog_, "uFillColor"),
                fallback_fill.r, fallback_fill.g, fallback_fill.b, fallback_fill.a);
    glUniform1f(glGetUniformLocation(para_prog_, "uBrightness"), brightness);
    glUniform1f(glGetUniformLocation(para_prog_, "uSaturation"), saturation);
    glUniform1f(glGetUniformLocation(para_prog_, "uOpacity"), opacity);
    glUniform1f(glGetUniformLocation(para_prog_, "uInnerW"), inner_w * scale_);
    glUniform1f(glGetUniformLocation(para_prog_, "uHeight"), h * scale_);
    glUniform1f(glGetUniformLocation(para_prog_, "uBorderPx"), border_px * scale_);
    glUniform4f(glGetUniformLocation(para_prog_, "uBorderColor"),
                border_color.r, border_color.g, border_color.b, border_color.a);

    if (tex) {
        glActiveTexture(GL_TEXTURE0);
        glBindTexture(GL_TEXTURE_2D, tex);
        glUniform1i(glGetUniformLocation(para_prog_, "uTex"), 0);
    }

    glBindVertexArray(vao_);
    glBindBuffer(GL_ARRAY_BUFFER, vbo_);
    glBufferSubData(GL_ARRAY_BUFFER, 0, sizeof(verts), verts);
    glEnableVertexAttribArray(0);
    glVertexAttribPointer(0, 2, GL_FLOAT, GL_FALSE, 6 * sizeof(float), nullptr);
    glEnableVertexAttribArray(1);
    glVertexAttribPointer(1, 2, GL_FLOAT, GL_FALSE, 6 * sizeof(float), reinterpret_cast<void*>(2 * sizeof(float)));
    glEnableVertexAttribArray(2);
    glVertexAttribPointer(2, 2, GL_FLOAT, GL_FALSE, 6 * sizeof(float), reinterpret_cast<void*>(4 * sizeof(float)));
    glDrawArrays(GL_TRIANGLE_STRIP, 0, 4);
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
        float strip_aspect = VW / h;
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

    glUseProgram(para_prog_);
    glUniform1i(glGetUniformLocation(para_prog_, "uHasTex"), tex ? 1 : 0);
    glUniform4f(glGetUniformLocation(para_prog_, "uFillColor"),
                fallback_fill.r, fallback_fill.g, fallback_fill.b, fallback_fill.a);
    glUniform1f(glGetUniformLocation(para_prog_, "uBrightness"), 1.0f);
    glUniform1f(glGetUniformLocation(para_prog_, "uSaturation"), 1.0f);
    glUniform1f(glGetUniformLocation(para_prog_, "uOpacity"), opacity);
    glUniform1f(glGetUniformLocation(para_prog_, "uInnerW"), inner_w * scale_);
    glUniform1f(glGetUniformLocation(para_prog_, "uHeight"), h * scale_);
    glUniform1f(glGetUniformLocation(para_prog_, "uBorderPx"), border_px * scale_);
    glUniform4f(glGetUniformLocation(para_prog_, "uBorderColor"),
                border_color.r, border_color.g, border_color.b, border_color.a);

    if (tex) {
        glActiveTexture(GL_TEXTURE0);
        glBindTexture(GL_TEXTURE_2D, tex);
        glUniform1i(glGetUniformLocation(para_prog_, "uTex"), 0);
    }

    glBindVertexArray(vao_);
    glBindBuffer(GL_ARRAY_BUFFER, vbo_);
    glBufferSubData(GL_ARRAY_BUFFER, 0, sizeof(verts), verts);
    glEnableVertexAttribArray(0);
    glVertexAttribPointer(0, 2, GL_FLOAT, GL_FALSE, 6 * sizeof(float), nullptr);
    glEnableVertexAttribArray(1);
    glVertexAttribPointer(1, 2, GL_FLOAT, GL_FALSE, 6 * sizeof(float), reinterpret_cast<void*>(2 * sizeof(float)));
    glEnableVertexAttribArray(2);
    glVertexAttribPointer(2, 2, GL_FLOAT, GL_FALSE, 6 * sizeof(float), reinterpret_cast<void*>(4 * sizeof(float)));
    glDrawArrays(GL_TRIANGLE_STRIP, 0, 4);
}

void GlRenderer::draw_wordmark(float x, float y_center, float height,
                               Color top_color, Color bottom_color, Color shadow_color) {
    float cell = height / 8.0f;
    float y0 = y_center - height * 0.5f;
    auto draw_layer = [&](const PixelRect* rects, size_t n, Color c) {
        for (size_t i = 0; i < n; ++i) {
            draw_rect(x + rects[i].x * cell, y0 + rects[i].y * cell,
                      rects[i].w * cell, rects[i].h * cell, c);
        }
    };
    draw_layer(kWordmarkShadow, sizeof(kWordmarkShadow) / sizeof(PixelRect), shadow_color);
    draw_layer(kWordmarkTop, sizeof(kWordmarkTop) / sizeof(PixelRect), top_color);
    draw_layer(kWordmarkBottom, sizeof(kWordmarkBottom) / sizeof(PixelRect), bottom_color);
}

bool GlRenderer::save_screenshot(const std::string& path) const {
    std::vector<uint8_t> rgba(static_cast<size_t>(win_w_) * static_cast<size_t>(win_h_) * 4);
    glPixelStorei(GL_PACK_ALIGNMENT, 4);
    glReadPixels(0, 0, win_w_, win_h_, GL_RGBA, GL_UNSIGNED_BYTE, rgba.data());
    return write_png_rgba(path, win_w_, win_h_, rgba.data(), true);
}

} // namespace rk
