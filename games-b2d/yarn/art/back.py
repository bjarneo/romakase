"""The background of each world: data/back_1a.png is far away, and data/back_1b.png is nearer. Each one repeats at its sides.

A picture is 1536 by 448 units, one pixel for each unit. The near ones go down to 640. It is drawn flat, knitted like all other things, and then it gets the colour
of the air. Usage: python3 art/back.py [1a 1b ...]
"""
import io
import math
import random
import subprocess
import sys
from pathlib import Path

import numpy as np
from PIL import Image

HERE = Path(__file__).parent
sys.path.insert(0, str(HERE))
import sheet_deco
from knit import knit
from pen import *

W, H = 1536, 448


class Back(Sheet):
    def __init__(self, name, cell, air, much, low, line=3.2, high=H):
        super().__init__("b" + name, (0, 0, W, high))
        self.high = high
        self.file, self.cell, self.air, self.much, self.low, self.lw, self.body = name, cell, air, much, low, line, ""

    def put(self, x, y, body, size=1.0, flip=False):
        """Draw a thing, and again at the other end where it goes over the edge."""
        for off in (-W, 0, W):
            if -420 < x + off < W + 420:
                self.body += f'<g transform="translate({x + off} {y}) scale({-size if flip else size} {size})">{body}</g>'

    def hills(self, y, waves, color, marks="", stripes=()):
        """A line of hills that repeats. waves: (how many, height, start). stripes: (distance from the edge, width, colour)."""
        f = lambda x: y - sum(h * math.sin(2 * math.pi * n * x / W + s) for n, h, s in waves)
        pts = [(x, f(x)) for x in range(-32, W + 33, 16)]
        d = "M" + " L".join(f"{x},{q:.1f}" for x, q in pts)
        inner = "".join(line("M" + " L".join(f"{x},{q + a:.1f}" for x, q in pts), c, b) for a, b, c in stripes)
        self.body += self.toon(d + f" L{W + 60},{self.high + 40} L-60,{self.high + 40}Z", color, inner + marks, self.lw)
        self.top = f

    def save_png(self):
        svg = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {self.high}" width="{W}" height="{self.high}"><defs>{"".join(self.defs)}</defs>{self.body}</svg>'
        png = subprocess.run(["rsvg-convert", "-w", str(W), "-h", str(self.high)], input=svg.encode(), capture_output=True, check=True).stdout
        im = knit(Image.open(io.BytesIO(png)).convert("RGBA"), 1.0, self.cell, fuzz=.7, name=self.file)
        a = np.asarray(im).astype(float)
        # The air: more of it at the lower edge, so that the front stays clear.
        k = (self.much + (self.low - self.much) * np.clip(np.linspace(-.3, 1.1, self.high), 0, 1) ** 1.4)[:, None, None]
        air = np.array([int(self.air[i:i + 2], 16) for i in (1, 3, 5)], float)
        a[..., :3] += (air - a[..., :3]) * k
        out = HERE.parent / "data" / f"back_{self.file}.png"
        Image.fromarray(a.clip(0, 255).astype("uint8"), "RGBA").quantize(128, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE).save(out, optimize=True)
        print(f"{out.name}: {out.stat().st_size // 1024} KB")


def things():
    """The drawings of sheet_deco.py, ready to stand in a background."""
    s = Sheet("d", (0, 0, 10, 10))
    for f in (sheet_deco.meadow, sheet_deco.mountains, sheet_deco.sea, sheet_deco.night, sheet_deco.sky):
        f(s)
    out = {}
    for p in s.parts:
        name = p.split('id="')[1].split('"')[0]
        out[name] = p[p.index(">") + 1:-4]
    return s.defs, out


def scatter(b, D, names, n, seed, lo, hi, down=8, gap=40):
    dice, used = random.Random(seed), []
    for _ in range(n * 12):
        if len(used) >= n:
            break
        x = dice.uniform(0, W)
        if any(min(abs(x - u), W - abs(x - u)) < gap for u in used):
            continue
        used.append(x)
        b.put(x, b.top(x) + down, D[dice.choice(names)], dice.uniform(lo, hi), dice.random() < .5)


# ------------------------------------------------------------------------------------------------------------- the living room meadow
def armchair(b, c, d, l):
    return (b.toon("M-120,0 V-150 C-120,-210 120,-210 120,-150 V0Z", c, path("M-130,-60 H130 V10 H-130Z", d) + "".join(dot(x, -130, 7, 7, d) for x in (-60, 0, 60)), 4)
            + b.toon("M-100,0 V-64 C-100,-86 100,-86 100,-64 V0Z", l, "", 4)
            + b.toon("M-156,0 V-84 C-156,-122 -98,-122 -98,-84 V0Z", c, "", 4) + b.toon("M98,0 V-84 C98,-122 156,-122 156,-84 V0Z", c, "", 4))


def lamp(b):
    return (path("M-5,-330 H5 V0 H-5Z", INK) + path("M-2,-330 H2 V0 H-2Z", "#c98a4a") + b.toon("M-60,0 C-60,-22 60,-22 60,0Z", "#c98a4a", "", 4)
            + b.toon("M-52,-430 H52 L98,-318 H-98Z", "#ffd45c", path("M-120,-350 H120 V-334 H-120Z", "#ff9a5c") + path("M-20,-440 H20 L36,-300 H-36Z", "#fff0a8"), 4.4))


def window(b):
    panes = "".join(path(box(x, y, 62, 74, 4), "#bfe6f8") for x in (-72, 10) for y in (-338, -252))
    curtain = "M-128,-372 C-70,-360 -60,-300 -112,-236 C-100,-210 -104,-170 -98,-160 H-132Z"
    return (b.toon(box(-90, -356, 180, 192, 8), "#fff8ec", panes + dot(-40, -280, 24, 12, "#ffffff") + dot(38, -310, 20, 10, "#ffffff"), 4.4)
            + b.toon(curtain, "#f27a8a", "", 4) + at(0, 0, b.toon(curtain, "#f27a8a", "", 4), 0, -1, 1) + path("M-140,-376 H140 V-366 H-140Z", "#c98a4a", INK, 4))


def frame(b, c, pic):
    return line("M0,-300 L-34,-262 M0,-300 L34,-262", INK, 3) + b.toon(box(-50, -264, 100, 84, 6), c, path(box(-38, -252, 76, 60, 3), "#fff3dc") + pic, 4)


def back_1a(D):
    b = Back("1a", 8, "#ffe6c4", .42, .62)
    b.put(230, 392, window(b), 1.0)
    b.put(980, 392, window(b), 1.0)
    b.put(560, 330, frame(b, "#c98a4a", path("M-30,-196 L-8,-230 L10,-206 L22,-220 L34,-196Z", "#7fb648")))
    b.put(690, 300, frame(b, "#5aa6d8", path("M-14,-208 C-14,-236 14,-236 14,-208Z M-12,-226 L-10,-240 L0,-230Z M12,-226 L10,-240 L0,-230Z", "#f8a040")))
    b.put(1290, 320, frame(b, "#ea6248", dot(0, -222, 18, 18, "#ff8fb4") + dot(0, -222, 7, 7, "#ffd45c")))
    b.hills(330, ((2, 24, .4), (3, 14, 2.0)), "#c9b45c", stripes=((26, 9, "#f4e0a0"), (46, 7, "#e88a5c")))
    b.put(430, 420, armchair(b, "#6aa8c8", "#5590b0", "#8cc4de"), 1.0)
    b.put(1180, 420, armchair(b, "#e88a7a", "#cc6e62", "#f6b0a0"), 1.05)
    b.put(800, 440, lamp(b), .92)
    b.put(60, 440, lamp(b), .84)
    scatter(b, D, ["tree_a", "tree_b"], 8, 3, .5, .7, 40, 90)
    b.hills(420, ((3, 18, 1.1), (5, 8, .3)), "#a9c25c", stripes=((22, 8, "#d8e08a"),))
    return b


def back_1b(D):
    b = Back("1b", 10, "#ffe6c4", .20, .52, 3.2, 640)
    b.hills(312, ((2, 34, 2.4), (3, 20, .2)), "#8fbf56", stripes=((30, 10, "#fff0d2"), (46, 8, "#f0a05a"), (62, 10, "#fff0d2")))
    scatter(b, D, ["tree_a", "tree_b", "tree_a", "bush"], 13, 8, .62, .95, 10, 84)
    scatter(b, D, ["cup", "spool", "mushroom", "thimble"], 6, 21, .7, 1.0, 12, 120)
    b.hills(410, ((2, 22, .5), (5, 12, 1.9)), "#74ad4c", stripes=((26, 9, "#a4d060"),))
    scatter(b, D, ["bush", "daisy", "tulip", "mushroom"], 14, 5, .6, .9, 8, 60)
    b.hills(540, ((3, 16, 2.2), (5, 9, .7)), "#5f9c46", stripes=((24, 9, "#86c056"),))
    scatter(b, D, ["bush", "tulip", "spool", "daisy"], 9, 77, .7, .95, 8, 90)
    return b


# ------------------------------------------------------------------------------------------------------------- the jumper mountains
def jumper(b, c, d, l):
    """A jumper that sits like a mountain: its collar is the top."""
    body = "M-34,-330 C-90,-318 -150,-250 -176,-160 C-196,-90 -204,-40 -206,20 H206 C204,-40 196,-90 176,-160 C150,-250 90,-318 34,-330Z"
    bands = "".join(path(f"M-240,{y} H240 V{y + 16} H-240Z", q) for y, q in ((-196, l), (-170, d), (-144, l), (-70, d)))
    zig = line("M-240,-108 " + " ".join(f"L{x},{-96 if i % 2 else -120}" for i, x in enumerate(range(-216, 240, 24))), l, 8)
    sleeve = "M-150,-226 C-210,-190 -250,-100 -262,-6 L-206,8 C-200,-60 -186,-120 -160,-160Z"
    cuff = "M-268,-20 L-204,-4 L-208,22 L-274,6Z"
    s = b.toon(sleeve, d, path("M-300,-90 H-100 V-74 H-300Z", l), 4.4) + b.toon(cuff, l, "", 4)
    return s + at(0, 0, s, 0, -1, 1) + b.toon(body, c, bands + zig, 5) + b.toon("M-44,-356 C-20,-346 20,-346 44,-356 L40,-318 C14,-308 -14,-308 -40,-318Z", l, "".join(path(f"M{x},-360 h5 v60 h-5Z", d) for x in range(-42, 44, 12)), 4.4)


def back_2a(D):
    b = Back("2a", 8, "#cdeee6", .46, .66)
    b.put(260, 470, jumper(b, "#d98aa8", "#b86a8c", "#fff6f0"), 1.12)
    b.put(1050, 480, jumper(b, "#8a9ad8", "#6a7abc", "#fff6f0"), 1.2)
    b.put(660, 478, jumper(b, "#5fb8ac", "#3f988e", "#ffe8b0"), .98)
    b.put(1440, 478, jumper(b, "#e8b060", "#c88e44", "#fff6f0"), 1.0)
    b.hills(404, ((2, 20, .3), (3, 14, 1.4)), "#f4f0fb", stripes=((28, 8, "#c4d8ec"),))
    return b


def back_2b(D):
    b = Back("2b", 10, "#cdeee6", .22, .54, 3.2, 640)
    b.hills(330, ((2, 40, 1.2), (3, 22, 2.8)), "#c090c0", stripes=((26, 12, "#fff6f0"), (48, 10, "#8a6ab0"), (68, 12, "#fff6f0")))
    scatter(b, D, ["fir_a", "fir_b", "fir_a"], 14, 6, .55, .9, 10, 80)
    scatter(b, D, ["mitten", "needles", "snowman"], 5, 31, .75, 1.0, 12, 150)
    b.hills(420, ((2, 24, 3.4), (5, 10, .8)), "#f6f2ff", stripes=((24, 8, "#cfdcf4"),))
    scatter(b, D, ["fir_b", "cocoa", "snowman", "mitten"], 7, 12, .5, .72, 8, 120)
    b.hills(540, ((3, 16, 2.2), (5, 9, .7)), "#c9b0d8", stripes=((24, 9, "#fff6f0"),))
    scatter(b, D, ["mitten", "cocoa", "fir_a"], 9, 77, .7, .95, 8, 90)
    return b


# ------------------------------------------------------------------------------------------------------------- the sea of blue wool
def back_3a(D):
    b = Back("3a", 8, "#fdf0cc", .40, .56)
    for x, y, k, c in ((250, 380, 1.0, "#5fae7a"), (820, 384, 1.25, "#7ab868"), (1330, 380, .9, "#5fae7a")):
        hump = "M-170,20 C-150,-60 -90,-110 -40,-104 C0,-160 80,-150 100,-80 C140,-70 170,-30 180,20Z"
        b.put(x, y, b.toon(hump, c, path("M-200,-20 H200 V-8 H-200Z", "#fbe0a0") + dot(30, -96, 40, 24, "#98d088"), 4), k)
    b.put(300, 300, D["lighthouse"], .8)
    b.put(760, 270, D["palm"], .7)
    b.put(900, 262, D["palm"], .6, True)
    b.put(1290, 320, D["palm"], .62)
    b.hills(366, ((12, 5, 0), (3, 5, 1)), "#58b4cc", stripes=((16, 6, "#a8e0e4"),))
    b.hills(420, ((10, 6, 1), (2, 6, 2)), "#4aa2c4", stripes=((18, 7, "#8fd4e0"),))
    return b


def back_3b(D):
    b = Back("3b", 10, "#fdf0cc", .16, .34, 3.2, 640)
    boat = b.toon("M-70,-20 C-60,-8 60,-8 72,-22 C70,14 40,24 0,24 C-40,24 -70,10 -70,-20Z", "#f0705a", path("M-90,0 H90 V9 H-90Z", "#fff6e8"), 4) + path("M-3,-130 H3 V-12 H-3Z", "#c98a4a", INK, 3) + b.toon("M6,-126 C40,-104 52,-70 50,-40 L6,-34Z", "#fff6e8", path("M0,-84 H80 V-72 H0Z", "#ffc936"), 4) + b.toon("M-6,-112 C-30,-92 -40,-64 -40,-42 L-6,-36Z", "#ffe2b0", "", 4)
    b.put(330, 300, boat, 1.0)
    b.put(1130, 296, boat, .84, True)
    b.hills(320, ((8, 12, .4), (3, 6, 1.4)), "#3f98c8", stripes=((18, 8, "#dff6f8"), (38, 6, "#6fc0dc")))
    b.hills(384, ((7, 14, 2.0), (2, 8, .2)), "#2f80b8", stripes=((20, 8, "#bfeaf2"), (42, 6, "#58a8d4")))
    b.hills(446, ((6, 14, .9),), "#2a6ea6", stripes=((22, 8, "#9fd8ea"),))
    b.hills(530, ((7, 14, 2.9),), "#255f92", stripes=((22, 8, "#7fc0dc"),))
    return b


def back_3c(D):
    """The wool of the sea itself, behind the boats."""
    b = Back("3c", 12, "#1f5f98", 0, .34, 4, 288)
    b.hills(36, ((12, 10, .5), (4, 5, .1)), "#3a95d2", stripes=((18, 9, "#e6f8fa"), (40, 6, "#6fbfe4"), (96, 7, "#2f84c0"), (150, 7, "#2f84c0")))
    return b


def back_3d(D):
    """The wave in front of the boats."""
    b = Back("3d", 12, "#174f86", 0, .40, 4, 288)
    b.hills(34, ((9, 13, 1.7), (3, 6, .8)), "#2c7dbe", stripes=((18, 9, "#bfe9f4"), (42, 6, "#58a9da"), (100, 7, "#2470ae"), (160, 7, "#2470ae")))
    return b


# ------------------------------------------------------------------------------------------------------------- the night
def back_4a(D):
    b = Back("4a", 8, "#4a3f8c", .62, .76)
    b.hills(330, ((2, 40, .8), (3, 26, 2.0)), "#6a5cb0", stripes=((26, 9, "#a89ce0"),))
    scatter(b, D, ["house"], 6, 4, .5, .68, 14, 190)
    scatter(b, D, ["tree_n", "tree_m"], 8, 17, .45, .62, 12, 90)
    b.hills(416, ((2, 26, 2.8), (5, 10, .4)), "#54489c", stripes=((22, 8, "#8478c8"),))
    scatter(b, D, ["house", "tree_m", "tree_n"], 6, 9, .42, .6, 14, 170)
    return b


def back_4b(D):
    b = Back("4b", 10, "#41367f", .42, .66, 3.2, 640)
    b.hills(322, ((2, 36, 3.6), (3, 20, .7)), "#4c5cae", stripes=((28, 10, "#dfe6ff"), (46, 6, "#8fa4ec")))
    scatter(b, D, ["tree_n", "tree_m", "lantern", "tree_n"], 13, 14, .6, .92, 10, 84)
    scatter(b, D, ["owl", "glowcap", "house"], 6, 2, .8, 1.0, 12, 150)
    b.hills(420, ((2, 20, 1.6), (5, 12, 2.4)), "#3c4590", stripes=((24, 8, "#7f8ede"),))
    scatter(b, D, ["bloom", "glowcap", "bloom", "lantern"], 13, 25, .6, .85, 8, 70)
    b.hills(540, ((3, 16, 2.2), (5, 9, .7)), "#333c80", stripes=((24, 9, "#6a7ad0"),))
    scatter(b, D, ["glowcap", "bloom"], 9, 77, .7, .95, 8, 90)
    return b


if __name__ == "__main__":
    defs, D = things()
    for name in sys.argv[1:] or ["1a", "1b", "2a", "2b", "3a", "3b", "3c", "3d", "4a", "4b"]:
        b = globals()["back_" + name](D)
        b.defs += defs
        b.save_png()
