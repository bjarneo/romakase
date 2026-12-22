#pragma once

namespace rk {
namespace shaders {

// Shared full-screen quad vertex shader (header prepended by rk::gl::shader_header()).
inline constexpr const char* kQuadVS = R"(
layout(location = 0) in vec2 aPos;
layout(location = 1) in vec2 aUv;
out vec2 vUv;
void main() {
    vUv = aUv;
    gl_Position = vec4(aPos, 0.0, 1.0);
}
)";

// Sharp pixel shader:
// - When uSmooth > 0.5: hardware bilinear.
// - When uSmooth <= 0.5: sharp-bilinear (pixellate) anti-shimmer filter.
//   uSharpParams = (scale.x, scale.y, region_range.x, region_range.y) and
//   uInvTexSize = 1.0 / uTexSize are precomputed on CPU (zero per-pixel divides).
inline constexpr const char* kSharpFS = R"(
in vec2 vUv;
out vec4 fragColor;

uniform sampler2D uTex;
uniform vec2 uTexSize;
uniform vec2 uInvTexSize;
uniform vec4 uSharpParams;
uniform float uSmooth;

void main() {
    if (uSmooth > 0.5) {
        fragColor = vec4(texture(uTex, vUv).rgb, 1.0);
        return;
    }
    vec2 texel = vUv * uTexSize;
    vec2 f = fract(texel) - 0.5;
    vec2 dist = f - clamp(f, -uSharpParams.zw, uSharpParams.zw);
    vec2 uv = (floor(texel) + 0.5 + dist * uSharpParams.xy) * uInvTexSize;
    fragColor = vec4(texture(uTex, uv).rgb, 1.0);
}
)";

// Fast single-pass CRT-Easymode inspired shader:
// Precomputed uInvTexSize and uCrtParams = (scanDepthScale, maskStrength),
// branchless phosphor triad, and 1 texture fetch per pixel.
inline constexpr const char* kCrtFS = R"(
in vec2 vUv;
out vec4 fragColor;

uniform sampler2D uTex;
uniform vec2 uTexSize;
uniform vec2 uInvTexSize;
uniform vec2 uCrtParams;
uniform float uSmooth;

void main() {
    vec2 texel = vUv * uTexSize;
    vec2 f = fract(texel);
    vec2 sharp = clamp((f - 0.5) * 2.2 + 0.5, 0.0, 1.0);
    vec2 uv = uSmooth > 0.5 ? vUv : (floor(texel) + sharp) * uInvTexSize;

    vec3 col = texture(uTex, uv).rgb;
    col = col * col;

    float beam = sin(f.y * 3.14159265);
    beam = beam * beam;
    float luma = dot(col, vec3(0.299, 0.587, 0.114));
    float scanDepth = mix(0.32, 0.14, luma) * uCrtParams.x;
    col *= mix(1.0 - scanDepth, 1.0, beam);

    float maskStrength = uCrtParams.y;
    if (maskStrength > 0.002) {
        float px = mod(floor(gl_FragCoord.x), 3.0);
        float r = step(px, 0.5);
        float b = step(1.5, px);
        vec3 triad = vec3(r, (1.0 - r) * (1.0 - b), b);
        col *= mix(vec3(1.0 - maskStrength), vec3(1.0 + maskStrength * 0.7), triad);
    }

    col *= 1.18;
    col = sqrt(clamp(col, 0.0, 1.0));
    fragColor = vec4(col, 1.0);
}
)";

// Fast single-pass LCD3x handheld shader (GB / GBC / GBA / Game Gear):
// Precomputed uInvTexSize and uLcdParams = (effect, gain), branchless RGB triad.
inline constexpr const char* kLcdFS = R"(
in vec2 vUv;
out vec4 fragColor;

uniform sampler2D uTex;
uniform vec2 uTexSize;
uniform vec2 uInvTexSize;
uniform vec2 uLcdParams;
uniform float uSmooth;

void main() {
    vec2 texel = vUv * uTexSize;
    vec2 f = fract(texel);
    vec2 uv = uSmooth > 0.5 ? vUv : (floor(texel) + 0.5) * uInvTexSize;
    vec3 col = texture(uTex, uv).rgb;

    float effect = uLcdParams.x;
    float gridX = 1.0 - 0.16 * effect * smoothstep(0.78, 0.96, f.x);
    float gridY = 1.0 - 0.22 * effect * smoothstep(0.76, 0.96, f.y);

    float sub = f.x * 3.0;
    float r = step(sub, 1.0);
    float b = step(2.0, sub);
    vec3 sel = vec3(r, (1.0 - r) * (1.0 - b), b);
    vec3 triad = mix(vec3(0.88), vec3(1.14), sel);
    vec3 subMask = mix(vec3(1.0), triad, 0.55 * effect);

    col = col * subMask * (gridX * gridY) * uLcdParams.y;
    fragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
}
)";

} // namespace shaders
} // namespace rk
