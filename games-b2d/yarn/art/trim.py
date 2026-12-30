"""The upper edge of the ground, data/trims.png: four rows, one for each world. A row is 256 by 96 pixels and repeats.

Two pixels are one unit. The surface is 24 units below the top of a row. Each stitch of the edge is a loop of thick yarn.
"""
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw

INK, W, H, S = (29, 20, 32, 255), 256, 96, 4


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5)) + (255,)


def mix(a, b, k):
    return tuple(int(x + (y - x) * k) for x, y in zip(a, b))


class Row:
    """A picture that goes on at its other side."""

    def __init__(self):
        self.im = Image.new("RGBA", (W * 3 * S, H * S))
        self.d = ImageDraw.Draw(self.im)

    def line(self, pts, color, wide):
        r = wide * S
        for off in (0, W, 2 * W):
            p = [((x * 2 + off) * S, y * 2 * S) for x, y in pts]
            self.d.line(p, fill=color, width=int(r * 2), joint="curve")
            for x, y in (p[0], p[-1]):
                self.d.ellipse([x - r, y - r, x + r, y + r], fill=color)

    def dot(self, x, y, r, color):
        for off in (0, W, 2 * W):
            self.d.ellipse([((x - r) * 2 + off) * S, (y - r) * 2 * S, ((x + r) * 2 + off) * S, (y + r) * 2 * S], fill=color)

    def yarn(self, pts, color, wide, ply=5.0):
        """A piece of yarn with a dark edge and turned strands."""
        self.line(pts, INK, wide + 2.4)
        self.line(pts, mix(color, INK, .30), wide)
        self.line(pts, color, wide * .78)
        light, far = mix(color, (255, 255, 255, 255), .42), 0.0
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            d = math.hypot(x1 - x0, y1 - y0)
            while far < d:
                k = far / d
                x, y = x0 + (x1 - x0) * k, y0 + (y1 - y0) * k
                ux, uy = (x1 - x0) / d, (y1 - y0) / d
                a = wide * .46
                self.line([(x - ux * a - uy * a, y - uy * a + ux * a), (x + ux * a + uy * a, y + uy * a - ux * a)], light, wide * .17)
                far += ply
            far -= d

    def done(self):
        return self.im.crop((W * S, 0, W * 2 * S, H * S)).resize((W, H), Image.LANCZOS)


def arch(x, w, y, h, n=12):
    return [(x + w * i / n, y - h * math.sin(math.pi * i / n)) for i in range(n + 1)]


def meadow():
    r, dice = Row(), random.Random(4)
    # Ends of yarn stand up like grass.
    for i in range(26):
        x, h, b = i * 128 / 26 + dice.uniform(-1.5, 1.5), dice.uniform(7, 19), dice.uniform(-7, 7)
        pts = [(x + b * (k / 5) ** 2, 26 - h * k / 5) for k in range(6)]
        c = rgb(dice.choice(["#7fc04a", "#a3d95c", "#5fa53e", "#8fcc50"]))
        r.line(pts, INK, 3.3)
        r.line(pts, c, 1.75)
    for i in range(8):
        r.yarn(arch(i * 16, 16, 30, -7), rgb("#9ad45a"), 3.4)
    r.line([(-4, 27), (132, 27)], INK, 3.5)
    r.yarn([(x, 27) for x in range(-8, 140, 4)], rgb("#8acb4e"), 3.0)
    return r.done()


def snow():
    r, dice = Row(), random.Random(5)
    # Angora: many fine hairs around a white roll.
    blobs = [(i * 128 / 9 + dice.uniform(-2, 2), 25 + dice.uniform(-2.5, 3.5), dice.uniform(8.5, 11.5)) for i in range(9)]
    for x, y, a in blobs:
        r.dot(x, y, a + 2.6, INK)
    for _ in range(420):
        x, y, a = dice.choice(blobs)
        t = dice.uniform(0, 6.283)
        r.line([(x + math.cos(t) * a * .8, y + math.sin(t) * a * .8), (x + math.cos(t + .2) * (a + 3.6), y + math.sin(t + .2) * (a + 3.6))], INK, .55)
    for x, y, a in blobs:
        r.dot(x, y, a, rgb("#e9e4f6"))
    for x, y, a in blobs:
        r.dot(x, y - 1.6, a - 1.6, rgb("#ffffff"))
    for _ in range(700):
        x, y, a = dice.choice(blobs)
        t, k = dice.uniform(0, 6.283), dice.uniform(.2, .9)
        c = dice.choice(["#ffffff", "#ffffff", "#f1ecfb", "#d9d2ec"])
        px, py = x + math.cos(t) * a * k, y + math.sin(t) * a * k
        r.line([(px, py), (px + math.cos(t + .5) * 4.4, py + math.sin(t + .5) * 4.4)], rgb(c), .5)
    return r.done()


def sand():
    r = Row()
    for i in range(4):
        r.yarn(arch(i * 32 + 1, 30, 31, -9), rgb("#ff9a7c"), 3.0)
        r.yarn(arch(i * 32 + 9, 14, 31, -4), rgb("#fff3dc"), 2.4)
    r.line([(-4, 26), (132, 26)], INK, 4.4)
    r.yarn([(x, 26 + 1.2 * math.sin(x * math.pi / 16)) for x in range(-8, 140, 2)], rgb("#fff0c8"), 4.2, 6.4)
    return r.done()


def night():
    r = Row()
    for i in range(8):
        r.yarn(arch(i * 16, 16, 30, -8), rgb("#c3cdf4"), 2.8)
        r.dot(i * 16 + 8, 40, 5.0, INK)
        r.dot(i * 16 + 8, 40, 3.3, rgb("#ffd45c"))
        r.dot(i * 16 + 7, 39, 1.1, rgb("#fff6cc"))
    r.line([(-4, 26), (132, 26)], INK, 4.0)
    r.yarn([(x, 26) for x in range(-8, 140, 4)], rgb("#dfe6ff"), 3.6, 5.8)
    return r.done()


if __name__ == "__main__":
    out = Image.new("RGBA", (W, H * 4))
    for i, f in enumerate((meadow, snow, sand, night)):
        out.paste(f(), (0, i * H))
    out.save(Path(__file__).parent.parent / "data" / "trims.png")
