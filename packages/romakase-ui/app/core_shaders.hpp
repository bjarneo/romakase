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
// - When uSmooth == 1: hardware bilinear.
// - When uSmooth == 0: sharp-bilinear (pixellate) anti-shimmer filter.
//   At integer scales this is mathematically identical to GL_NEAREST;
//   at non-integer scales (e.g. fit mode) it keeps pixel edges razor-sharp
//   while eliminating uneven pixel-column shimmer during scrolling.
//   Single texture fetch per fragment!
inline constexpr const char* kSharpFS = R"(
in vec2 vUv;
out vec4 fragColor;

uniform sampler2D uTex;
uniform vec2 uTexSize;
uniform vec2 uInputSize;
uniform vec2 uOutputSize;
uniform float uSmooth;

void main() {
    if (uSmooth > 0.5) {
        fragColor = vec4(texture(uTex, vUv).rgb, 1.0);
        return;
    }
    vec2 texel = vUv * uTexSize;
    vec2 scale = max(floor(uOutputSize / max(uInputSize, vec2(1.0))), vec2(1.0));
    vec2 region_range = 0.5 - 0.5 / scale;
    vec2 f = fract(texel) - 0.5;
    vec2 dist = f - clamp(f, -region_range, region_range);
    vec2 uv = (floor(texel) + 0.5 + dist * scale) / uTexSize;
    fragColor = vec4(texture(uTex, uv).rgb, 1.0);
}
)";

// Fast single-pass CRT-Easymode inspired shader:
// Crisp sharp-bilinear horizontal sampling + adaptive scanline beam +
// subtle aperture-grille phosphor mask (auto-tapered at <=2x scale to prevent moire
// on 640x480 handhelds) + linear-space gamma lift. 1 texture fetch per pixel!
inline constexpr const char* kCrtFS = R"(
in vec2 vUv;
out vec4 fragColor;

uniform sampler2D uTex;
uniform vec2 uTexSize;
uniform vec2 uInputSize;
uniform vec2 uOutputSize;
uniform float uFrameCount;

void main() {
    // Sharp horizontal / crisp vertical subpixel sampling (1 tap).
    vec2 texel = vUv * uTexSize;
    vec2 f = fract(texel);
    vec2 sharp = clamp((f - 0.5) * 2.2 + 0.5, 0.0, 1.0);
    vec2 uv = (floor(texel) + sharp) / uTexSize;

    vec3 col = texture(uTex, uv).rgb;
    // Decode approx gamma 2.2 -> linear
    col = col * col;

    // Adaptive scanlines: stronger at >=3x vertical scale, gentler on 480p handhelds
    float scaleY = uOutputSize.y / max(uInputSize.y, 1.0);
    float scanPhase = fract(vUv.y * uTexSize.y);
    float beam = sin(scanPhase * 3.14159265);
    beam = beam * beam;
    float luma = dot(col, vec3(0.299, 0.587, 0.114));
    float scanDepth = mix(0.32, 0.14, luma) * smoothstep(1.35, 2.5, scaleY);
    float scanWeight = mix(1.0 - scanDepth, 1.0, beam);
    col *= scanWeight;

    // Subtle aperture grille phosphor triad (fades out below 2.5x to avoid moire)
    float maskStrength = 0.14 * smoothstep(2.0, 3.5, scaleY);
    if (maskStrength > 0.002) {
        float px = mod(floor(gl_FragCoord.x), 3.0);
        vec3 mask = vec3(1.0 - maskStrength);
        if (px < 0.5) mask.r = 1.0 + maskStrength * 0.7;
        else if (px < 1.5) mask.g = 1.0 + maskStrength * 0.7;
        else mask.b = 1.0 + maskStrength * 0.7;
        col *= mask;
    }

    // Subtle brightness boost to compensate for scanlines + mask
    col *= 1.18;
    // Encode back to display gamma
    col = sqrt(clamp(col, 0.0, 1.0));
    fragColor = vec4(col, 1.0);
}
)";

// Fast single-pass LCD3x handheld shader (GB / GBC / GBA / Game Gear):
// RGB subpixel triad emphasis + subtle pixel grid lines + brightness compensation.
// Single texture fetch per pixel!
inline constexpr const char* kLcdFS = R"(
in vec2 vUv;
out vec4 fragColor;

uniform sampler2D uTex;
uniform vec2 uTexSize;
uniform vec2 uInputSize;
uniform vec2 uOutputSize;

void main() {
    vec2 texel = vUv * uTexSize;
    vec2 f = fract(texel);
    // Crisp nearest texel center so subpixel grid aligns cleanly with source pixels
    vec2 uv = (floor(texel) + 0.5) / uTexSize;
    vec3 col = texture(uTex, uv).rgb;

    vec2 scale = uOutputSize / max(uInputSize, vec2(1.0));
    float minScale = min(scale.x, scale.y);
    float effect = smoothstep(1.5, 3.0, minScale);

    // Subtle dark pixel borders on right/bottom edges of each handheld pixel
    float gridX = 1.0 - 0.16 * effect * smoothstep(0.78, 0.96, f.x);
    float gridY = 1.0 - 0.22 * effect * smoothstep(0.76, 0.96, f.y);

    // RGB LCD subpixel triad across horizontal pixel width
    float sub = f.x * 3.0;
    vec3 triad = vec3(0.88);
    if (sub < 1.0) triad.r = 1.14;
    else if (sub < 2.0) triad.g = 1.14;
    else triad.b = 1.14;
    vec3 subMask = mix(vec3(1.0), triad, 0.55 * effect);

    col = col * subMask * (gridX * gridY) * (1.0 + 0.12 * effect);
    fragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
}
)";

} // namespace shaders
} // namespace rk
