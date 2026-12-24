// A video tape that many people have borrowed: the colours run to the side,
// the lines shake a little, and a band of noise moves up the picture.
in vec2 vUv;
out vec4 fragColor;

uniform sampler2D uTex;
uniform vec2 uInputSize;
uniform vec2 uInvTexSize;
uniform float uFrameCount;

float noise(vec2 p) {
    p = fract(p * vec2(0.1031, 0.1030));
    p += dot(p, p.yx + 33.33);
    return fract((p.x + p.y) * p.x);
}

vec3 toYiq(vec3 c) {
    return vec3(dot(c, vec3(0.299, 0.587, 0.114)),
                dot(c, vec3(0.596, -0.274, -0.322)),
                dot(c, vec3(0.211, -0.523, 0.312)));
}

// Between two pixels, the texture itself mixes the colours.
vec3 tape(vec2 pixel) {
    pixel = clamp(pixel, vec2(0.5), uInputSize - 0.5);
    return texture(uTex, pixel * uInvTexSize).rgb;
}

void main() {
    vec2 pixel = vUv / uInvTexSize;
    float line = floor(pixel.y);
    float frame = mod(uFrameCount, 600.0);

    // The band starts at the bottom again after 5 seconds.
    float band = 1.0 - frame / 300.0 + step(300.0, frame);
    float near = smoothstep(0.05, 0.0, abs(pixel.y / uInputSize.y - band));
    pixel.x += (noise(vec2(line, floor(frame / 2.0))) - 0.5) * (0.35 + 5.0 * near);

    // The light is sharp, and the colour is wide and late.
    float light = toYiq(tape(pixel)).x;
    light += 0.35 * (light - toYiq(tape(pixel - vec2(1.2, 0.0))).x);
    vec2 colour = (toYiq(tape(pixel - vec2(0.5, 0.0))).yz + toYiq(tape(pixel - vec2(2.0, 0.0))).yz +
                   toYiq(tape(pixel - vec2(3.5, 0.0))).yz) / 3.0;

    light = light * 0.95 + 0.025 + (noise(vec2(floor(pixel.x * 2.0) + frame, line + frame * 3.0)) - 0.5) * (0.06 + 0.5 * near);
    light *= 0.94 + 0.06 * sin(fract(pixel.y) * 3.14159265);

    vec3 col = vec3(light + 0.956 * colour.x + 0.621 * colour.y,
                    light - 0.272 * colour.x - 0.647 * colour.y,
                    light - 1.106 * colour.x + 1.703 * colour.y);
    fragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
}
