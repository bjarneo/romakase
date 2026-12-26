"""Write data/maps.webp: a small picture of each map, for the lists. Five beside each other, four rows, 320 by 160 each."""
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image

import backs
import ground
import maps
import world

HERE = Path(__file__).parent


def rgb(n):
    return np.array([n >> 16 & 255, n >> 8 & 255, n & 255], np.float32)


def themes():
    """The colours stand in src/maps.blood: read them there, so that they are in one place."""
    text = (HERE.parent / "src/maps.blood").read_text()
    names = re.search(r"THEME_NAMES[^=]*= \[(.*?)\]", text).group(1).replace('"', "").split(", ")
    rows = re.findall(r"=> Theme \{(.*?)\}", text)
    out = {}
    for name, row in zip(names, rows):
        c = {k: rgb(int(v, 16)) for k, v in re.findall(r"(\w+): 0x([0-9A-F]{6})", row)}
        c["crust"] = [rgb(int(v, 16)) for v in re.search(r"crust: \[(.*?)\]", row).group(1).replace("0x", "").split(", ")]
        out[name] = c
    return out


def one(i, t):
    name, second, crust_on, *_ = maps.MAPS[i]
    w, h = 1280, 640
    c = t[name]
    k = np.linspace(0, 1, h)[:, None, None]
    out = np.broadcast_to(c["sky"] * (1 - k) + c["low"] * k, (h, w, 3)).copy()
    strips = world.render(backs.svg(name), backs.W, backs.H * 2).convert("RGBA")
    for n, low in ((0, 520), (1, 600)):
        s = np.asarray(strips.crop((0, backs.H * n, backs.W, backs.H * (n + 1)))).astype(np.float32)
        s = np.concatenate([s, s], 1)[:, 200:200 + w]
        a = s[..., 3:] / 255 * (0.75 if n else 0.55)
        out[low - backs.H:low] = out[low - backs.H:low] * (1 - a) + s[..., :3] * a
        out[low:] = c["haze"] * 0.5 + c["deep"] * 0.5
    im = np.asarray(world.render(maps.svg(i), w, h).convert("RGB")).astype(int)
    solid = (im[..., 0] + im[..., 2]) > 127
    two = solid & (im[..., 2] > im[..., 0])
    d = world.distance(solid)
    soil = np.asarray(world.render(ground.SOILS[name](), 320, 320).convert("RGB")).astype(np.float32)
    other = np.asarray(world.render(ground.SECOND[second](), 320, 320).convert("RGB")).astype(np.float32)
    ys, xs = np.mgrid[0:h, 0:w] % 320
    body = np.where(two[..., None], other[ys, xs], soil[ys, xs])
    # How deep each point is below the air.
    deep = np.zeros((h, w), np.float32)
    run = np.zeros(w, np.float32)
    for y in range(h):
        run = np.where(solid[y], run + 1, 0)
        deep[y] = run
    thick = 15 + 4 * np.sin(np.arange(w) * 0.09)
    grass = (deep < thick) & (~two | bool(crust_on))
    body = np.where(grass[..., None], np.where((deep < 7)[..., None], c["crust"][0], c["crust"][1]), body)
    body = np.where((d < 5)[..., None], np.array([29, 20, 32], np.float32), body)
    a = np.clip(d + 0.5, 0, 1)[..., None]
    out = out * (1 - a) + body * a
    sea = 940 * h // 1024
    k = np.linspace(0, 1, h - sea)[:, None, None]
    out[sea:] = out[sea:] * 0.15 + (c["water"] * (1 - k) + c["deep"] * k) * 0.85
    out[sea - 3:sea + 3] = c["foam"]
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).resize((320, 160), Image.LANCZOS)


def main():
    t = themes()
    sheet = Image.new("RGB", (1600, 640))
    for i in range(20):
        sheet.paste(one(i, t), (i % 5 * 320, i // 5 * 160))
    sheet.save(HERE.parent / "data/maps.webp", quality=84, method=6)
    print("data/maps.webp", (HERE.parent / "data/maps.webp").stat().st_size // 1024, "KB")


if __name__ == "__main__":
    main()
