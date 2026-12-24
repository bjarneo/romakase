// An office screen from 1983: one amber colour, soft lines and a glow around
// all that is bright.
in vec2 vUv;
out vec4 fragColor;

uniform sampler2D uTex;
uniform vec2 uInputSize;
uniform vec2 uOutputSize;
uniform vec2 uInvTexSize;

float light(vec2 pixel) {
    pixel = clamp(pixel, vec2(0.5), uInputSize - 0.5);
    return dot(texture(uTex, pixel * uInvTexSize).rgb, vec3(0.299, 0.587, 0.114));
}

void main() {
    vec2 pixel = vUv / uInvTexSize;
    vec2 cell = floor(pixel), inside = pixel - cell;

    float beam = light(cell + clamp((inside - 0.5) * 2.0 + 0.5, 0.0, 1.0));
    float glow = (light(pixel + vec2(1.5, 0.7)) + light(pixel + vec2(-1.5, 0.7)) +
                  light(pixel + vec2(0.7, -1.5)) + light(pixel + vec2(-0.7, -1.5))) * 0.25;

    // The lines need 2 pixels of the screen or more for each pixel of the game.
    float lines = smoothstep(1.4, 2.4, uOutputSize.y / uInputSize.y);
    float wave = sin(inside.y * 3.14159265);
    beam *= mix(1.0, 0.55 + 0.5 * wave * wave, lines);

    float power = 0.03 + beam * 0.92 + glow * glow * 0.4;
    vec3 col = vec3(1.0, 0.66, 0.10) * power + vec3(0.0, 0.22, 0.30) * max(power - 0.75, 0.0);
    fragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
}
