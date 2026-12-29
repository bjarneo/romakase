"""The logo from biscuit letters, the buttons, the stars and the small pictures of the menus."""
import math
import random
import sys
from pathlib import Path

from pen import *

OUT = Path(sys.argv[1])

# ---------------------------------------------------------------- letters like biscuits with icing
s = Sheet("logo", (-80, -100, 160, 200), 1.0)
SHAPES = {
    "p": "M-26,52 V-50 H4 C44,-50 44,6 4,6 H-24",
    "i": "M0,-50 V52",
    "c": "M32,-32 C14,-58 -34,-56 -34,0 C-34,58 14,58 32,34",
    "n": "M-30,52 V-48 L30,50 V-52",
    "h": "M-30,-52 V52 M30,-52 V52 M-30,0 H30",
    "e": "M28,-50 H-24 V50 H28 M-22,0 H16",
    "s": "M28,-36 C14,-58 -30,-54 -28,-26 C-26,2 30,-6 30,26 C30,58 -20,58 -32,34",
    "t": "M-34,-50 H34 M0,-48 V52",
}
ICE = {"p": ("#ff7fae", "#ffc2d9"), "i": ("#fff", "#fff"), "c": ("#7fdccb", "#cdf6ee"), "n": ("#ffd84a", "#fff2b0"),
       "h": ("#ff7fae", "#ffc2d9"), "e": ("#fff", "#fff"), "s": ("#8cc4ff", "#d6eaff"), "t": ("#ffd84a", "#fff2b0")}
SPRINKLE = ["#ff4d6d", "#45b9ff", "#8be05c", "#b06cf0", "#ff9a2e"]


def stroke(d, c, w, dy=0):
    return f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round" transform="translate(0,{dy})"/>'


for n, d in SHAPES.items():
    ice, light = ICE[n]
    rnd = random.Random(ord(n))
    marks = {"p": [(-26, 30), (-26, -20), (2, -50), (30, -24), (6, 6)], "i": [(0, -36), (0, -4), (0, 30)], "c": [(14, -46), (-22, -34), (-34, 4), (-16, 40), (18, 45)],
             "n": [(-30, 30), (-30, -14), (0, 0), (30, 16), (30, -34)], "h": [(-30, -34), (-30, 26), (0, 0), (30, -28), (30, 32)], "e": [(8, -50), (-24, -26), (-24, 26), (4, 0), (10, 50)],
             "s": [(8, -50), (-26, -34), (0, -4), (29, 18), (-10, 49)], "t": [(-22, -50), (22, -50), (0, -14), (0, 28)]}[n]
    bits = "".join(f'<path d="M-4,0 H4" stroke="{SPRINKLE[(i + ord(n)) % 5]}" stroke-width="5" stroke-linecap="round" transform="translate({x},{y - 3}) rotate({rnd.randrange(180)})"/>' for i, (x, y) in enumerate(marks))
    s.part(f"l_{n}", stroke(d, INK, 49, 7) + stroke(d, INK, 49) + stroke(d, "#a8642c", 38, 7) + stroke(d, "#e5a453", 38) + stroke(d, "#f6c883", 32, -2)
           + stroke(d, INK, 25, -2) + stroke(d, ice, 19, -2) + stroke(d, light, 6, -6) + bits)
s.save(OUT)

# ---------------------------------------------------------------- buttons, stars, small pictures
s = Sheet("ui", (-70, -70, 140, 140), 1.25)


def ring(c, d, inner):
    return s.toon(ell(0, 5, 33, 33), d, "", 5) + s.toon(ell(0, 0, 33, 32), c, path("M-30,10 A33,32 0 0 0 30,10 V40 H-30 Z", d, more='opacity=".5"') + line("M-22,-12 A26,25 0 0 1 -4,-25", "#fff", 5) + inner, 4)


s.part("key_go", ring("#7fd64e", "#4a9f34", ""))
s.part("key_back", ring("#ff7a5a", "#c94a34", ""))
s.part("key_other", ring("#ffd23b", "#e09a1c", ""))
s.part("cross", s.toon("M-14,-40 H14 V-14 H40 V14 H14 V40 H-14 V14 H-40 V-14 H-14 Z", "#4a3a5c", path("M-14,30 H14 V44 H-14 Z M-40,6 H-14 V20 H-40 Z M14,6 H40 V20 H14 Z", "#33263f") + "".join(at(0, 0, path("M-7,-24 L0,-33 L7,-24 Z", "#fff"), t) for t in (0, 90, 180, 270)), 5))
s.part("star", s.toon(star_(0, 2, 36, 5, .52, -90, True), "#ffd23b", path("M6,-40 L44,-10 L24,40 L-8,24 Z", "#f09a1c", more='opacity=".85"') + shine(-12, -9, 7, 4, -35, .95), 5))
s.part("star_no", s.toon(star_(0, 2, 36, 5, .52, -90, True), "#5a4a68", path("M6,-40 L44,-10 L24,40 L-8,24 Z", "#48395a"), 5))
s.part("clock", s.toon(ell(0, 0, 25, 25), "#fff", path(ell(8, 9, 25, 25), "#ccd6ea", more='opacity=".6"'), 5) + line("M0,0 V-14 M0,0 L9,6", INK, 4.4) + dot(0, 0, 3, 3, "#ff5a5f"))
s.part("golden", s.toon("M-24,-10 L0,-24 L24,-10 V14 L0,28 L-24,14 Z", "#ffd84a", path("M0,2 L24,-10 V14 L0,28 Z", "#e89a1c") + path("M-24,-10 L0,-24 L24,-10 L0,2 Z", "#fff0a0") + line("M-17,-4 V8", "#fff", 4), 4.6) + spark(18, -22, 12))
s.part("golden_no", s.toon("M-24,-10 L0,-24 L24,-10 V14 L0,28 L-24,14 Z", "#5a4a68", path("M0,2 L24,-10 V14 L0,28 Z", "#48395a"), 4.6))
s.part("ant", s.toon(ell(0, 4, 26, 22), "#ff6a3a", path("M10,-22 C36,-4 24,24 -10,24 L30,32 V-22 Z", "#cf3a1e") + shine(-14, -7, 6, 4, -30, .95), 4.6) + line("M-9,-16 C-11,-28 -16,-31 -22,-32 M9,-16 C11,-28 16,-31 22,-32", INK, 4) + dot(-23, -33, 4, 4, INK) + dot(23, -33, 4, 4, INK)
       + "".join(dot(x, 4, 6.6, 8, "#fff", INK, 2.2) + dot(x + 1, 5, 3.6, 4.8, INK) + dot(x + 2.2, 2.6, 1.6) for x in (-10, 10)) + smile(0, 13, 4, 2.6))
s.part("ant_blue", s.toon(ell(0, 4, 26, 22), "#5763b8", path("M10,-22 C36,-4 24,24 -10,24 L30,32 V-22 Z", "#363c80") + shine(-14, -7, 6, 4, -30, .95), 4.6) + line("M-9,-16 C-11,-28 -16,-31 -22,-32 M9,-16 C11,-28 16,-31 22,-32", INK, 4) + dot(-23, -33, 4, 4, INK) + dot(23, -33, 4, 4, INK)
       + "".join(dot(x, 4, 6.6, 8, "#fff", INK, 2.2) + dot(x + 1, 5, 3.6, 4.8, INK) + dot(x + 2.2, 2.6, 1.6) for x in (-10, 10)) + smile(0, 13, 4, 2.6))
s.part("home", s.toon("M-34,20 C-34,-8 -18,-26 0,-26 C18,-26 34,-8 34,20 C20,28 -20,28 -34,20 Z", "#b97b44", path("M6,-28 C40,-10 30,18 0,27 H44 V-28 Z", "#94592c"), 5) + s.toon("M-12,24 V6 C-12,-8 12,-8 12,6 V24 Z", "#3b2018", "", 4) + rope("M0,-26 V-46", "#c98f4a", 3.4, 3) + s.toon("M2,-48 C10,-56 24,-56 30,-46 C22,-36 10,-36 2,-40 Z", "#8be05c", "", 3.4))
s.part("arrow", s.toon("M-26,-12 H4 V-28 L34,0 L4,28 V12 H-26 Z", "#ffd23b", path("M-30,2 H36 L4,32 V12 H-30 Z", "#f09a1c") + line("M-18,-5 H8", "#fff3b0", 4), 5))
s.part("lock", rope("M-13,-4 V-14 C-13,-34 13,-34 13,-14 V-4", "#c9d2e6", 7, 4.4) + s.toon(box(-23, -6, 46, 36, 9), "#ffd23b", path("M4,-10 H30 V36 H0 Z", "#e09a1c") + dot(0, 9, 5, 5, INK) + line("M0,10 V20", INK, 5), 5))
s.part("cup_", s.toon("M-26,-30 H26 C26,0 16,12 6,14 V22 H16 V32 H-16 V22 H-6 V14 C-16,12 -26,0 -26,-30 Z", "#ffd23b", path("M6,-34 H34 V36 H2 Z", "#f09a1c") + line("M-17,-22 C-16,-8 -12,0 -8,4", "#fff3b0", 5), 5) + line("M-27,-24 C-42,-24 -40,0 -20,2 M27,-24 C42,-24 40,0 20,2", INK, 5))
s.part("tick", s.toon("M-28,0 L-14,-14 L-4,-2 L20,-28 L32,-14 L-4,26 Z", "#8be05c", path("M-28,4 L-4,16 L32,-14 V30 H-28 Z", "#4fae3a"), 5))
s.part("bang", s.toon("M-9,-32 H9 L6,8 H-6 Z", "#fff", "", 5) + s.toon(ell(0, 22, 8, 8), "#fff", "", 5))
s.part("magnet", s.toon("M-30,-24 H-10 V2 C-10,16 10,16 10,2 V-24 H30 V4 C30,42 -30,42 -30,4 Z", "#ff5a5f", path("M10,-28 H36 V44 H0 C20,30 20,10 10,2 Z", "#c22f45") + path("M-34,-28 H-6 V-12 H-34 Z M6,-28 H34 V-12 H6 Z", "#eef2fb"), 5))
s.save(OUT)

# ---------------------------------------------------------------- the four places on the map
s = Sheet("map", (-130, -110, 260, 200), 0.95)
isle = "M-112,10 C-120,-22 -70,-44 0,-44 C70,-44 120,-22 112,10 C108,44 60,64 0,64 C-60,64 -108,44 -112,10 Z"


def island(top, side, light, more):
    return s.toon(isle, side, "", 5.4) + s.toon("M-112,6 C-118,-24 -70,-44 0,-44 C70,-44 118,-24 112,6 C104,32 60,44 0,44 C-60,44 -104,32 -112,6 Z", top, dot(-14, -10, 82, 28, light) + more, 4)


s.part("isle_garden", island("#7ccf3f", "#a0622f", "#93de52", path("M-60,-2 L4,-24 L62,2 L-4,28 Z", "#fff", INK, 3) + "".join(path(d, "#5aa9f0", more='opacity=".7"') for d in ("M-44,-7 L18,15 L2,24 L-60,-2 Z M-12,-18 L48,6 L32,13 L-28,-12 Z", "M-30,14 L34,-13 L50,-5 L-14,22 Z M-56,2 L6,-24 L20,-17 L-42,8 Z"))) + at(74, 6, line("M0,0 V-34", "#4f9f2c", 6) + "".join(at(0, -40, s.toon(ell(0, -10, 6, 9), "#fff", "", 2.6), t) for t in range(0, 360, 60)) + dot(0, -40, 7, 7, "#ffcf3b", INK, 2.6)))
s.part("isle_beach", island("#f6d998", "#c99a55", "#fdeabf", path("M-120,16 C-70,10 -40,34 20,30 C60,28 90,14 120,18 V60 H-120 Z", "#45b9e8") + line("M-112,18 C-70,12 -40,36 20,32 C60,30 90,16 114,18", "#fff", 5)) + rope("M20,4 V-52", "#fff", 5, 4) + s.toon("M-34,-48 C-28,-86 6,-94 20,-94 C36,-94 68,-86 74,-48 C62,-56 52,-56 42,-49 C32,-56 8,-56 -2,-49 C-12,-56 -22,-56 -34,-48 Z", "#ff5a5f", path("M-2,-49 C0,-76 12,-92 20,-94 C28,-92 40,-76 42,-49 C32,-56 8,-56 -2,-49 Z", "#fff"), 4.4))
s.part("isle_party", island("#4a5cae", "#2c2f6e", "#6272c4", "".join(dot(x, y, 9, 5, "#8d9ae0", more='opacity=".7"') for x, y in [(-60, 0), (0, 22), (50, 8), (-20, -16)])) + line("M-96,-74 Q0,-34 96,-78", INK, 5) + "".join(s.toon(ell(x, y, 15, 17), c, path(f"M{x + 2},{y - 20} h16 v40 h-20 Q{x + 14},{y} {x + 2},{y - 20} Z", d) + shine(x - 5, y - 6, 3, 5, 20, .9), 4) for x, y, c, d in [(-60, -40, "#ff7fae", "#d64a80"), (-20, -28, "#ffd84a", "#eb9a1e"), (22, -29, "#7fe0c8", "#3fa890"), (62, -42, "#ff9a4a", "#d9641e")]))
s.part("isle_cabin", island("#eef5ff", "#8fa3c9", "#fff", dot(-60, 14, 22, 7, "#c4d6ef") + dot(66, 20, 18, 6, "#c4d6ef")) + s.toon("M-40,10 V-30 H40 V10 Z", "#b5733a", "".join(line(f"M-44,{y} H44", "#7f4a20", 3) for y in (-20, -8, 3)) + path("M-10,14 V-14 H10 V14 Z", "#4a2a1c") + path("M18,-20 h14 v13 h-14 Z", "#ffe27a", INK, 3), 4.6) + s.toon("M-56,-26 L0,-72 L56,-26 L46,-20 H-46 Z", "#fff", path("M0,-72 L60,-26 V-16 H-10 Z", "#cfe0f5"), 4.6) + at(-80, 12, s.toon("M0,-60 L20,-26 H12 L26,0 H-26 L-12,-26 H-20 Z", "#3d8a5c", path("M2,-60 L24,-26 L30,4 H4 Z", "#28643f"), 4.4)))
s.save(OUT)
