#!/usr/bin/env python3
"""Generate the seamless-looping Bayer-8x8 dithered pixel-field background GIF
for the Romakase ES-DE theme (inspired by omarchy.org's HeroPixelField).

Output: packages/romakase-theme/es-de/romakase-es-de/assets/chrome/pixel-field.gif
Geometry: 192x108 (scales 10x with nearest-neighbor to crisp 10x10 px cells at 1080p).
Palette: transparent + 3 white/gray shades so ES-DE's <color>${accent}</color>
tints the field live across all 12 Omarchy colour schemes.
"""
import math
import subprocess
import tempfile
from pathlib import Path

W, H = 192, 108
FRAMES = 48
DELAY_CS = 11  # 110ms per frame (~9 fps, ~5.3s seamless loop)
NOISE_N = 128

BAYER8 = [
    0, 32,  8, 40,  2, 34, 10, 42,
   48, 16, 56, 24, 50, 18, 58, 26,
   12, 44,  4, 36, 14, 46,  6, 38,
   60, 28, 52, 20, 62, 30, 54, 22,
    3, 35, 11, 43,  1, 33,  9, 41,
   51, 19, 59, 27, 49, 17, 57, 25,
   15, 47,  7, 39, 13, 45,  5, 37,
   63, 31, 55, 23, 61, 29, 53, 21,
]


def make_noise(seed: int):
    s = seed & 0xFFFFFFFF
    grid = []
    for _ in range(NOISE_N * NOISE_N):
        s = (s * 1664525 + 1013904223) & 0xFFFFFFFF
        grid.append(s / 4294967296.0)
    # 2 passes of 3x3 periodic box blur (matches omarchy.org HeroPixelField)
    for _ in range(2):
        nxt = [0.0] * (NOISE_N * NOISE_N)
        for y in range(NOISE_N):
            ym = ((y - 1) % NOISE_N) * NOISE_N
            y0 = y * NOISE_N
            yp = ((y + 1) % NOISE_N) * NOISE_N
            for x in range(NOISE_N):
                xm = (x - 1) % NOISE_N
                xp = (x + 1) % NOISE_N
                nxt[y0 + x] = (
                    grid[ym + xm] + grid[ym + x] + grid[ym + xp]
                    + grid[y0 + xm] + grid[y0 + x] + grid[y0 + xp]
                    + grid[yp + xm] + grid[yp + x] + grid[yp + xp]
                ) / 9.0
        grid = nxt
    lo, hi = min(grid), max(grid)
    span = (hi - lo) or 1.0
    return [(v - lo) / span for v in grid]


def sample(grid, x: float, y: float) -> float:
    ix = math.floor(x)
    iy = math.floor(y)
    fx = x - ix
    fy = y - iy
    c0 = ix % NOISE_N
    r0 = iy % NOISE_N
    c1 = (c0 + 1) % NOISE_N
    r1 = (r0 + 1) % NOISE_N
    u = fx * fx * (3.0 - 2.0 * fx)
    v = fy * fy * (3.0 - 2.0 * fy)
    m0 = grid[r0 * NOISE_N + c0]
    m1 = grid[r0 * NOISE_N + c1]
    m2 = grid[r1 * NOISE_N + c0]
    m3 = grid[r1 * NOISE_N + c1]
    return (m0 * (1.0 - u) + m1 * u) * (1.0 - v) + (m2 * (1.0 - u) + m3 * u) * v


def make_hash(seed: int):
    s = seed & 0xFFFFFFFF
    out = []
    for _ in range(4096):
        s = (s * 1664525 + 1013904223) & 0xFFFFFFFF
        out.append(s / 4294967296.0)
    return out


def main():
    here = Path(__file__).resolve().parent.parent
    out_gif = here / "es-de/romakase-es-de/assets/chrome/pixel-field.gif"
    out_gif.parent.mkdir(parents=True, exist_ok=True)

    noise = make_noise(10407530)
    hvals = make_hash(663316)

    # Precompute static spatial envelope: quiet behind the center card/title,
    # richer around the perimeter and softly visible behind the skewed slices.
    env = [0.0] * (W * H)
    thresh = [0.0] * (W * H)
    phase = [0.0] * (W * H)
    for y in range(H):
        # Fade gently away from the very top/bottom 1px chrome bars
        if y < 7 or y > H - 10:
            edge_v = 0.0
        else:
            ny = (y / H) * 2.0 - 1.0
            edge_v = min(1.0, (y - 6) / 8.0, (H - 9 - y) / 8.0)
        for x in range(W):
            idx = y * W + x
            nx = (x / W) * 2.0 - 1.0
            ny = (y / H) * 2.0 - 1.0
            # Quiet oval centered on the hero card + title area
            dx = nx * 1.15
            dy = (ny - 0.04) * 1.35
            dist = math.sqrt(dx * dx + dy * dy)
            radial = max(0.0, min(1.0, (dist - 0.36) / 0.72))
            env[idx] = (0.14 + 0.86 * radial * radial) * edge_v
            b = (BAYER8[(y & 7) * 8 + (x & 7)] + 0.5) / 64.0
            h = hvals[(y & 63) * 64 + (x & 63)]
            thresh[idx] = 0.78 * b + 0.22 * h
            phase[idx] = hvals[(y * 37 + x * 11) & 4095] * math.tau

    # Write 4-color RGBA PAM frames (transparent, dim, mid, lit) and assemble with magick
    # Palette values are neutral grayscale so ES-DE <color>${accent}</color> tints them.
    SHADES = (
        b"\x00\x00\x00\x00",  # transparent
        b"\x70\x70\x70\xff",  # dim
        b"\xb8\xb8\xb8\xff",  # mid
        b"\xff\xff\xff\xff",  # lit
    )

    with tempfile.TemporaryDirectory() as tmp:
        tmp_path = Path(tmp)
        frame_paths = []
        for f in range(FRAMES):
            ang = (f / FRAMES) * math.tau
            # Periodic circular drift in noise space -> 100% seamless loop
            ox1 = 1.6 * math.cos(ang)
            oy1 = 1.1 * math.sin(ang)
            ox2 = -1.2 * math.sin(ang)
            oy2 = 0.9 * math.cos(ang)
            # Gentle wandering glow spot along an outer figure-eight
            gx = W * (0.5 + 0.38 * math.sin(ang))
            gy = H * (0.46 + 0.30 * math.sin(2.0 * ang + 0.7))
            reach = 26.0

            buf = bytearray(W * H * 4)
            pos = 0
            for y in range(H):
                sy = y / 9.0
                for x in range(W):
                    idx = y * W + x
                    e = env[idx]
                    if e <= 0.004:
                        pos += 4
                        continue
                    sx = x / 9.0
                    n1 = sample(noise, sx + ox1, sy + oy1)
                    n2 = sample(noise, sx * 0.55 + ox2, sy * 0.55 + oy2)
                    n = 0.6 * n1 + 0.4 * n2
                    tw = 0.5 + 0.5 * math.sin(ang + phase[idx])
                    val = e * (0.28 + 0.54 * n * n + 0.18 * tw) * 0.64

                    # Ambient wandering glow
                    gdx = x - gx
                    gdy = y - gy
                    gd = math.sqrt(gdx * gdx + gdy * gdy)
                    glow = 0.0
                    if gd < reach:
                        t = 1.0 - gd / reach
                        glow = t * t * 0.48
                        val += glow * 0.55 * e

                    if val > thresh[idx]:
                        if glow > 0.24:
                            px = SHADES[3]
                        elif glow > 0.08 or val > thresh[idx] + 0.18:
                            px = SHADES[2]
                        else:
                            px = SHADES[1]
                        buf[pos:pos + 4] = px
                    pos += 4

            fp = tmp_path / f"f{f:03d}.pam"
            header = f"P7\nWIDTH {W}\nHEIGHT {H}\nDEPTH 4\nMAXVAL 255\nTUPLTYPE RGB_ALPHA\nENDHDR\n".encode()
            fp.write_bytes(header + buf)
            frame_paths.append(str(fp))

        subprocess.run(
            [
                "magick",
                "-delay", str(DELAY_CS),
                "-dispose", "Background",
                *frame_paths,
                "-loop", "0",
                "-layers", "OptimizeTransparency",
                str(out_gif),
            ],
            check=True,
        )
    print(f"build-pixel-field: wrote {out_gif} ({out_gif.stat().st_size / 1024:.1f} KiB, {FRAMES} frames)")


if __name__ == "__main__":
    main()
