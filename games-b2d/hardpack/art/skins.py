"""Paint the skins that repeat: data/skin_NAME.webp. They are light and nearly without colour, because the game multiplies them with the colours of the corners."""
import sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage as nd
DATA = Path(__file__).resolve().parent.parent / "data"; N = 512
yy, xx = np.mgrid[0:N, 0:N] / N
def soft(seed, sx, sy, parts=1):
    """Noise that repeats, from -1 to 1. sx and sy are the size of its waves in parts of the image."""
    out, k = 0, 1
    for q in range(parts): a = nd.gaussian_filter(np.random.default_rng(seed + q).normal(size=(N, N)), (sy * N / 2 ** q, sx * N / 2 ** q), mode="wrap"); out = out + a / a.std() * k; k *= .55
    return np.clip(out / 2.4, -1, 1)
def bent(a, dx, dy): return nd.map_coordinates(a, [(yy * N + dy * N) % N, (xx * N + dx * N) % N], order=1, mode="grid-wrap")
def lit(h, k=1.0):
    """Light a height from the top left."""
    gy, gx = np.roll(h, -1, 0) - np.roll(h, 1, 0), np.roll(h, -1, 1) - np.roll(h, 1, 1); return np.clip((-gx * .6 - gy * .8) * k, -1, 1)
def cells(seed, n, sx=1.0):
    p = np.random.default_rng(seed).random((n, 2)); d = np.sort(np.stack([np.hypot(((xx - x + .5) % 1 - .5) * sx, (yy - y + .5) % 1 - .5) for x, y in p]), 0); return d[0], d[1]
def save(name, light, tint=(1, 1, 1), warm=None):
    c = np.repeat(np.clip(light, 0, 1)[..., None], 3, 2) * np.array(tint)
    if warm is not None: c = c * (1 + warm[..., None] * np.array([.09, 0, -.09]))
    Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)).save(DATA / f"skin_{name}.webp", quality=82, method=6); print(name, round((DATA / f"skin_{name}.webp").stat().st_size / 1024), "KB")

def wood():
    # Plates of bark that run along the limb (the y axis), with deep, dark cracks between them.
    a = 1 - np.abs(bent(soft(1, .035, .22, 2), .02 * soft(2, .1, .1), 0)); b = 1 - np.abs(bent(soft(5, .018, .09, 2), .015 * soft(6, .05, .05), 0)); crack = np.clip((a - .78) / .2, 0, 1) ** 1.4; fine = np.clip((b - .84) / .16, 0, 1)
    h = -crack * 1.6 - fine * .5 + .25 * soft(9, .008, .05, 2); save("wood", .8 - .52 * crack - .2 * fine + 1.1 * lit(nd.gaussian_filter(h, 1.2, mode="wrap")) + .07 * soft(12, .006, .03), warm=soft(14, .1, .2))
def rock():
    d0, d1 = cells(3, 16, .7); e = np.clip((d1 - d0) / .05, 0, 1); lay = np.sin((yy * 7 + .35 * soft(4, .14, .1)) * 2 * np.pi); h = .9 * e + .45 * lay + 1.2 * soft(7, .05, .035, 4)
    save("rock", .74 - .3 * (1 - e) ** 3 + .06 * lay + 1.5 * lit(nd.gaussian_filter(h, 1.6, mode="wrap")) + .08 * soft(11, .01, .008, 2), warm=soft(13, .15, .1))
def ice():
    d0, d1 = cells(8, 11); w = np.abs(bent(d1 - d0, .03 * soft(2, .05, .05), .03 * soft(3, .05, .05))); vein = np.exp(-w / .008); veil = np.exp(-w / .05)
    save("ice", .72 + .3 * vein + .16 * veil + .1 * soft(5, .12, .12, 3) + .5 * lit(nd.gaussian_filter(soft(6, .04, .06, 3), 2, mode="wrap")) , tint=(.93, 1, 1))
def stone():
    # Courses of large blocks.
    rows = 6; r = np.floor(yy * rows); x = (xx * 4 + .5 * (r % 2)) % 4; fx, fy = x % 1, yy * rows % 1; gap = np.minimum(np.minimum(fx, 1 - fx) / 4, np.minimum(fy, 1 - fy) / rows); e = np.clip((gap + .003 * soft(3, .01, .01) - .004) / .012, 0, 1)
    tone = np.random.default_rng(5).random((rows, 4))[r.astype(int), np.floor(x).astype(int) % 4]; h = e * 1.6 + .5 * soft(4, .02, .02, 3); save("stone", .6 * e + .2 + .13 * (tone - .5) + 1.2 * lit(nd.gaussian_filter(h, 1.3, mode="wrap")) + .06 * soft(9, .05, .05, 3), warm=tone * 2 - 1)
def brass():
    gx, gy = xx * 3 % 1, yy * 3 % 1; gap = np.minimum(np.minimum(gx, 1 - gx), np.minimum(gy, 1 - gy)) / 3; e = np.clip((gap - .003) / .008, 0, 1); q = np.hypot(np.abs(gx - .5) - .38, np.abs(gy - .5) - .38); bolt = np.clip((.045 - q) / .012, 0, 1); bar = np.clip((.035 - np.abs(np.abs(gx - gy) - 0) * .7) / .01, 0, 1) * 0
    h = e * 1.2 + bolt * 1.4 + bar; save("brass", .3 + .48 * e + .12 * bolt + 1.1 * lit(nd.gaussian_filter(h, 1.1, mode="wrap")) + .07 * soft(4, .12, .004) + .1 * soft(6, .1, .1, 3), warm=soft(8, .08, .08, 2))
def bone():
    h = .8 * soft(2, .03, .2, 3); crack = np.clip((1 - np.abs(soft(6, .05, .3, 2)) - .93) / .07, 0, 1); save("bone", .82 - .35 * crack + 1.0 * lit(nd.gaussian_filter(h - crack, 1.4, mode="wrap")) + .05 * soft(9, .01, .01, 2), warm=.7 * soft(12, .1, .2, 2))
def scale():
    # Rows of scales that lie over each other like tiles.
    n = 7; best = np.zeros((N, N)); light = np.zeros((N, N))
    for k in range(-1, 2):
        r = np.floor(yy * n) + k; fx = ((xx * n + .5 * (r % 2)) % 1 - .5) * 2; fy = yy * n - r - .1; d = np.hypot(fx * .92, np.maximum(fy - .35, fy * .2)) ; inside = (d < 1) & (fy > -.1) & (best == 0); light[inside] = (.95 - .5 * d ** 3 + .12 * np.exp(-(fx / .12) ** 2))[inside]; best[inside] = 1
    save("scale", light * .9 + .06 * soft(5, .02, .02, 2), warm=soft(8, .1, .1, 2))
def leaf():
    # Thousands of small leaves in layers, dark between them.
    dice = np.random.default_rng(4); im = np.full((N, N), .5); tone = np.zeros((N, N)); yy_, xx_ = np.mgrid[-17:18, -17:18]
    for i in range(2600):
        cx, cy, a, s = *dice.integers(0, N, 2), dice.random() * 6.28, dice.uniform(8, 15); u, v = xx_ * np.cos(a) + yy_ * np.sin(a), yy_ * np.cos(a) - xx_ * np.sin(a); d = (u / s) ** 2 + (v / (s * .5)) ** 2 + .5 * np.abs(u / s) ** 3; k = d < 1; j, h = (cy + yy_[k]) % N, (cx + xx_[k]) % N
        im[j, h] = (.62 + .3 * i / 2600 + .12 * dice.random() - .12 * d - .07 * (np.abs(v) < .8))[k] if np.ndim(d) else 0; tone[j, h] = dice.uniform(-1, 1)
    save("leaf", im, warm=tone)
def cloud(): save("cloud", .9 + .1 * soft(2, .1, .07, 4))
if __name__ == "__main__":
    for k in sys.argv[1:] or ["wood", "rock", "ice", "stone", "brass", "bone", "scale", "leaf", "cloud"]: globals()[k]()
