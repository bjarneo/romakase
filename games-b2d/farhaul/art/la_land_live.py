"""Patterns that move over the deep parts: data/la_live.png, four white tiles side by side with alpha. Each one repeats after 192 pixels, and is 256 wide.
0 is a net of light on water, 1 bright melt, 2 clouds, 3 short lines and foam. Run it alone: python art/la_land_live.py"""
import math
from pathlib import Path

import numpy as np
from PIL import Image

S = 192
yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
fx, fy = np.fft.fftfreq(S)[None, :], np.fft.fftfreq(S)[:, None]


def noise(seed, size, stretch=(1, 1)):
    r = np.random.default_rng(seed).normal(size=(S, S))
    a = np.real(np.fft.ifft2(np.fft.fft2(r) * np.exp(-2 * (math.pi * size) ** 2 * ((fx * stretch[0]) ** 2 + (fy * stretch[1]) ** 2))))
    return np.argsort(np.argsort(a.ravel())).reshape(a.shape) / (a.size - 1)


def cells(seed, side):
    r = np.random.default_rng(seed)
    a, b = np.full((S, S), 1e9), np.full((S, S), 1e9)
    for j in range(side):
        for i in range(side):
            px, py = (i + r.uniform(0, 1)) * S / side, (j + r.uniform(0, 1)) * S / side
            dx, dy = np.abs(xx - px), np.abs(yy - py)
            d = np.hypot(np.minimum(dx, S - dx), np.minimum(dy, S - dy))
            b = np.where(d < a, a, np.minimum(b, d))
            a = np.minimum(a, d)
    return (b - a) * .5


n = noise(1, 7)
net = np.clip(1.25 - np.abs(cells(2, 5) + (n - .5) * 7) / 3.2, 0, 1) * (.35 + .65 * noise(3, 20))
melt = np.clip(1 - cells(4, 4) / 9, 0, 1) ** 1.5 * (.3 + .7 * noise(5, 16))
cloud = np.clip((noise(6, 22) * .75 + noise(7, 8) * .25 - .42) * 3.4, 0, 1)
r = np.random.default_rng(8)
dash = np.zeros((S, S))
for _ in range(20):
    px, py, w = r.uniform(0, S), r.uniform(0, S), r.uniform(9, 22)
    dx, dy = (xx - px + S / 2) % S - S / 2, (yy - py + S / 2) % S - S / 2
    dash = np.maximum(dash, np.clip(1.6 - np.abs(dy + 3 * np.cos(dx / w * 1.5)) * .8, 0, 1) * np.clip((w - np.abs(dx)) / 4, 0, 1))
out = np.zeros((256, 1024, 4), np.uint8)
out[..., :3] = 255
for k, a in enumerate((net, melt, cloud, dash)):
    out[:, k * 256:(k + 1) * 256, 3] = np.round(np.pad(a, ((0, 64), (0, 64)), "wrap") * 255)
Image.fromarray(out).save(Path(__file__).resolve().parent.parent / "data/la_live.png", optimize=True)
