"""Draw the two layers of the water: data/water_dark.png and data/water_light.png.

Each one is a white net of lines that repeats after 512 units. The game gives it a colour. The picture goes on for
160 pixels after its end, so that one piece of the water never crosses the border of the picture.

    ~/.cache/romakase-b2d/venv/bin/python art/make_water.py
"""
from pathlib import Path

import numpy as np
from PIL import Image

DATA = Path(__file__).resolve().parent.parent / "data"
SIZE, MORE, FINE = 512, 160, 3


def points(n, seed):
    """One point in each field of a grid, moved a little."""
    r = np.random.default_rng(seed)
    g = np.stack(np.meshgrid(np.arange(n), np.arange(n)), -1).reshape(-1, 2).astype(np.float64)
    g[:, 0] += 0.5 * (g[:, 1] % 2)
    return ((g + 0.5 + r.uniform(-0.36, 0.36, g.shape)) / n) % 1.0


def soft(seed, count):
    """Slow waves that repeat."""
    r = np.random.default_rng(seed)
    u = (np.arange(SIZE * FINE) + 0.5) / (SIZE * FINE)
    x, y = np.meshgrid(u, u)
    z = np.zeros_like(x)
    for _ in range(count):
        a, b = r.integers(-3, 4, 2)
        z += np.sin(2 * np.pi * (a * x + b * y) + r.uniform(0, 6.28))
    return x, y, z / count


def net(n, seed, flat):
    """The distance to the border between the two nearest points."""
    x, y, z = soft(seed + 9, 5)
    x2, y2 = x + 0.012 * z, y + 0.012 * np.roll(z, 200, 0)
    ps = points(n, seed)
    d1, d2, d3 = (np.full(x.shape, 9.0) for _ in range(3))
    for px, py in ps:
        dx = np.abs(((x2 - px + 0.5) % 1) - 0.5)
        dy = np.abs(((y2 - py + 0.5) % 1) - 0.5) / flat
        d = np.hypot(dx, dy)
        near = d < d1
        mid = ~near & (d < d2)
        low = ~near & ~mid & (d < d3)
        d3 = np.where(near | mid, d2, np.where(low, d, d3))
        d2 = np.where(near, d1, np.where(mid, d, d2))
        d1 = np.where(near, d, d1)
    # Round at the corners, where three fields meet.
    a, b = (d2 - d1) * SIZE, (d3 - d1) * SIZE
    return 1 / (1 / np.maximum(a, 0.01) ** 1.2 + 0.55 / np.maximum(b, 0.01) ** 1.2) ** (1 / 1.2), z


def save(name, on):
    a = on.reshape(SIZE, FINE, SIZE, FINE).mean((1, 3))
    a = np.tile(a, (2, 2))[:SIZE + MORE, :SIZE + MORE]
    im = np.full((*a.shape, 4), 255, np.uint8)
    im[..., 3] = np.round(a * 255)
    Image.fromarray(im, "RGBA").save(DATA / f"{name}.png", optimize=True)
    print(name, im.shape, (DATA / f"{name}.png").stat().st_size // 1024, "KB")


def main():
    d, z = net(6, 4, 0.72)
    save("water_dark", (d > 15 + 5 * z).astype(np.float32))
    d, z = net(7, 21, 0.72)
    # Thin light lines, thicker where they meet, and open at some places.
    save("water_light", (d < 3.6 + 4.6 * z).astype(np.float32))


main()
