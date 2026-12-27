"""Paint the sky of each of the six suns with noise, as a picture for data/sp_skyN.jpg. Run it by hand: python art/space_sky.py"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

SIZE = 960
OUT = Path(__file__).resolve().parent.parent / "data"


def rgb(h):
    return np.array([(h >> 16) & 255, (h >> 8) & 255, h & 255], float) / 255


def smooth(a, b, x):
    k = np.clip((x - a) / (b - a), 0, 1)
    return k * k * (3 - 2 * k)


def grid(r, n):
    return r.random((n + 3, n + 3))


def sample(g, u, v, n):
    """Smooth noise at any place: u and v go from 0 to 1."""
    x, y = np.clip(u, -0.2, 1.2) * n * .7 + n * .14, np.clip(v, -0.2, 1.2) * n * .7 + n * .14
    i, j = np.floor(x).astype(int), np.floor(y).astype(int)
    fx, fy = x - i, y - j
    fx, fy = fx * fx * fx * (fx * (fx * 6 - 15) + 10), fy * fy * fy * (fy * (fy * 6 - 15) + 10)
    i, j = np.clip(i, 0, n + 1), np.clip(j, 0, n + 1)
    return (g[j, i] * (1 - fx) + g[j, i + 1] * fx) * (1 - fy) + (g[j + 1, i] * (1 - fx) + g[j + 1, i + 1] * fx) * fy


def clouds(seed, u, v, first, parts, gain=.52):
    r = np.random.default_rng(seed)
    out, k, total = 0, 1.0, 0
    n = first
    for _ in range(parts):
        out = out + sample(grid(r, n), u, v, n) * k
        total += k
        k *= gain
        n *= 2
    return out / total


def paint(i, sky, one, two, light, seed, bank=.5, wild=.35, bright=1.0):
    v, u = np.mgrid[0:SIZE, 0:SIZE] / SIZE
    wx, wy = clouds(seed, u, v, 3, 4) - .5, clouds(seed + 1, u, v, 3, 4) - .5
    ax, ay = u + wx * wild, v + wy * wild
    a = clouds(seed + 2, ax, ay, 4, 6)
    b = clouds(seed + 3, u + wy * wild * 1.3, v - wx * wild * 1.3, 4, 6)
    dust = clouds(seed + 4, ax * 1.1, ay * 1.1, 7, 5)
    band = np.exp(-((v - .5 - (u - .5) * .55 - wx * .5) / (.22 + bank * .2)) ** 2)
    # Painted steps: the clouds have edges of light, as in a cartoon.
    def steps(x, n):
        q = x * n
        f = np.floor(q)
        return (f + smooth(.0, .42, q - f)) / n
    ka = steps(smooth(.40, .74, a * .82 + band * .24), 5)
    kb = steps(smooth(.42, .76, b * .84 + band * .20), 5)
    kd = smooth(.50, .70, dust) * smooth(.2, .8, ka + kb)
    base = sky[None, None] * (0.72 + .5 * band[..., None])
    pic = base + one[None, None] * ka[..., None] * .82 * bright + two[None, None] * kb[..., None] * .62 * bright
    core = smooth(.62, 1.0, ka * .75 + kb * .5) * band
    pic = pic + light[None, None] * core[..., None] * .34 * bright
    pic = pic * (1 - kd[..., None] * .52) + sky[None, None] * kd[..., None] * .3
    # A thin light at the edge of the clouds.
    gy, gx = np.gradient(ka)
    edge = np.clip((-gx * .6 - gy) * 34, 0, 1)
    pic = pic + (one * .6 + light * .4)[None, None] * edge[..., None] * .13 * bright
    # The sky stays dark, so that ships and stones stand out.
    pic = np.clip(pic, 0, None)
    top = np.maximum(pic.max(axis=2, keepdims=True), 1e-4)
    gray = pic.mean(axis=2, keepdims=True)
    pic = np.clip(gray + (pic - gray) * 1.25, 0, None) * (.64 / (1 + top * .62))
    r = np.random.default_rng(seed + 9)
    # Very small, far stars.
    for _ in range(2600):
        x, y = r.integers(1, SIZE - 1, 2)
        k = r.random() ** 3 * .55
        pic[y, x] += k
        if k > .3:
            pic[y, x - 1] += k * .35; pic[y, x + 1] += k * .35; pic[y - 1, x] += k * .35; pic[y + 1, x] += k * .35
    pic = pic + (r.random((SIZE, SIZE, 1)) - .5) / 180
    Image.fromarray((np.clip(pic, 0, 1) * 255).astype(np.uint8)).save(OUT / f"sp_sky{i}.jpg", quality=86, subsampling=0)


SUNS = [
    (0x0A0B14, 0x3A2A3C, 0x3C4438, 0xE0A060, 11, .5, .35, .85),
    (0x140808, 0x7A1C1C, 0x6E3414, 0xFF9050, 27, .6, .45, .85),
    (0x060C18, 0x24405E, 0x4C6470, 0xB0D0D8, 35, .4, .5, .8),
    (0x060E0A, 0x2C5230, 0x5C6A1C, 0xC0D860, 48, .9, .3, .85),
    (0x0C0E16, 0x4A5264, 0x6C6070, 0xE0E0E8, 52, .45, .6, .7),
    (0x040307, 0x2A1432, 0x4A101C, 0xA060A0, 66, .3, .7, .65),
]
if __name__ == "__main__":
    for i, s in enumerate(SUNS):
        if len(sys.argv) > 1 and str(i) not in sys.argv[1:]:
            continue
        paint(i, rgb(s[0]), rgb(s[1]), rgb(s[2]), rgb(s[3]), *s[4:])
