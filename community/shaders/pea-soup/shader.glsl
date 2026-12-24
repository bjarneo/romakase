// The first handheld screens: 4 shades of green, square dots and the shadow
// that each dot throws on the panel behind it.
in vec2 vUv;
out vec4 fragColor;

uniform sampler2D uTex;
uniform vec2 uInputSize;
uniform vec2 uOutputSize;
uniform vec2 uInvTexSize;

// 0 is an empty panel, 3 is the darkest dot. Two shades mix as a pattern.
float shade(vec2 cell) {
    cell = clamp(cell, vec2(0.0), uInputSize - 1.0);
    float light = dot(texture(uTex, (cell + 0.5) * uInvTexSize).rgb, vec3(0.299, 0.587, 0.114));
    float pattern = mod(cell.x + cell.y, 2.0) * 0.36 - 0.18;
    return clamp(floor((1.0 - pow(light, 0.6)) * 4.0 + pattern), 0.0, 3.0);
}

vec3 dye(float s) {
    vec3 panel = vec3(0.608, 0.690, 0.196), dark = vec3(0.075, 0.200, 0.110);
    return mix(panel, dark, s * (0.27 + 0.02 * s));
}

void main() {
    vec2 pixel = vUv / uInvTexSize;
    vec2 cell = floor(pixel), inside = pixel - cell;

    // On a small screen the gaps between the dots disappear.
    float size = min(uOutputSize.x / uInputSize.x, uOutputSize.y / uInputSize.y);
    float gap = 0.5 / max(size, 1.0) * smoothstep(1.9, 3.0, size);
    vec2 edge = step(vec2(gap), inside) * step(inside, vec2(1.0 - gap));
    float dot_ = edge.x * edge.y;

    vec3 behind = dye(0.0) * (1.0 - 0.07 * shade(floor(pixel - vec2(0.45, 0.45))));
    vec3 col = mix(behind, dye(shade(cell)), max(dot_, 0.35));
    fragColor = vec4(col, 1.0);
}
