"""Write the maps, the materials and the pictures behind the maps in data/. make.py starts this.

map_N.bin: two planes of 1024 by 512 bytes, one for 2 by 2 units. A byte is 128 + 4 * the distance to the edge, from
-32 to 31 units: above 128 is ground. The second plane is the same for the second material. Each byte is kept as its
difference from what its neighbours tell, and then zlib packs it.
tile_NAME.bin: 64 colours of 3 bytes, then 512 by 512 numbers of colours, packed with zlib.
"""
import io
import subprocess
import sys
import zlib
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image

import backs
import ground
import maps

DATA = Path(__file__).parent.parent / "data"


def render(svg, w, h):
    out = subprocess.run(["rsvg-convert", "-w", str(w), "-h", str(h)], input=svg.encode(), capture_output=True, check=True).stdout
    return Image.open(io.BytesIO(out))


def far(solid):
    """How far each point is from the nearest one in `solid`, up to 34."""
    big = 40.0
    h = np.where(solid, 0.0, big).astype(np.float32)
    for x in range(1, h.shape[1]):
        h[:, x] = np.minimum(h[:, x], h[:, x - 1] + 1)
    for x in range(h.shape[1] - 2, -1, -1):
        h[:, x] = np.minimum(h[:, x], h[:, x + 1] + 1)
    h = h * h
    best = h.copy()
    for d in range(1, 35):
        best[d:] = np.minimum(best[d:], h[:-d] + d * d)
        best[:-d] = np.minimum(best[:-d], h[d:] + d * d)
    return np.sqrt(best)


def distance(solid):
    a, b = far(solid), far(~solid)
    return np.where(solid, b - 0.5, 0.5 - a)


def noise(h, w, cell, seed):
    r = np.random.default_rng(seed)
    g = r.random((h // cell + 3, w // cell + 3)).astype(np.float32)
    y, x = np.mgrid[0:h, 0:w].astype(np.float32) / cell
    i, j = y.astype(int), x.astype(int)
    u, v = y - i, x - j
    u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v)
    return (g[i, j] * (1 - v) + g[i, j + 1] * v) * (1 - u) + (g[i + 1, j] * (1 - v) + g[i + 1, j + 1] * v) * u - 0.5


def pack(plane):
    p = plane.astype(np.int16)
    guess = np.zeros_like(p)
    guess[0, 1:] = p[0, :-1]
    guess[1:, 0] = p[:-1, 0]
    guess[1:, 1:] = np.clip(p[1:, :-1] + p[:-1, 1:] - p[:-1, :-1], 0, 255)
    return ((p - guess) & 255).astype(np.uint8).tobytes()


def one_map(i):
    im = np.asarray(render(maps.svg(i), 2048, 1024).convert("RGB")).astype(int)
    solid = (im[..., 0] + im[..., 2]) > 127
    second = solid & (im[..., 2] > im[..., 0])
    d, m = distance(solid), distance(second)
    # The ground has a rough edge, and what somebody built has a straight one.
    rough = noise(1024, 2048, 38, i) * 9 + noise(1024, 2048, 13, i + 99) * 4
    d = d + rough * np.clip(-m / 12, 0, 1)
    out = b""
    for p in (d, m):
        p = (p[::2, ::2] + p[1::2, ::2] + p[::2, 1::2] + p[1::2, 1::2]) / 4
        p[1:-1, 1:-1] = p[1:-1, 1:-1] * 0.5 + (p[:-2, 1:-1] + p[2:, 1:-1] + p[1:-1, :-2] + p[1:-1, 2:]) * 0.125
        out += pack(np.clip(np.round(p * 4 + 128), 0, 255))
    (DATA / f"map_{i}.bin").write_bytes(zlib.compress(out, 9))


def one_tile(job):
    name, svg = job
    # 504 pixels for the 512 units, and 4 more on each side, which are the other side again: so no seam shows.
    im = np.pad(np.asarray(render(svg, 504, 504).convert("RGB")), ((4, 4), (4, 4), (0, 0)), "wrap")
    im = Image.fromarray(im).quantize(64, dither=Image.Dither.NONE)
    colours = bytes(im.getpalette()[:192]).ljust(192, b"\0")
    (DATA / f"tile_{name}.bin").write_bytes(zlib.compress(colours + im.tobytes(), 9))


def one_back(name):
    im = render(backs.svg(name), backs.W, backs.H * 2).convert("RGBA")
    im.quantize(128, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE).save(DATA / f"back_{name}.png", optimize=True)


def main(what):
    DATA.mkdir(exist_ok=True)
    with ProcessPoolExecutor(12) as pool:
        jobs = []
        if "maps" in what: jobs += [pool.submit(one_map, i) for i in range(len(maps.MAPS))]
        if "tiles" in what: jobs += [pool.submit(one_tile, (n, f())) for n, f in {**ground.SOILS, **ground.SECOND}.items()]
        if "backs" in what: jobs += [pool.submit(one_back, n) for n in backs.THEMES]
        for j in jobs: j.result()


if __name__ == "__main__":
    main(sys.argv[1:] or ["maps", "tiles", "backs"])
