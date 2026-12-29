"""Signs, buttons, faces of the clouds, stickers and the logo."""
import math
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).parent))
from kit import *  # noqa: E402,F403
from letters import Font  # noqa: E402

out = Path(sys.argv[1])
FONT = Font(Path(__file__).parent.parent / "data/font.ttf")


def small_cloud(s, y=0, c="#ffffff", d="#cfdcf4", k=1.0):
    return at(0, y, s.toon(fluff(0, 0, 25 * k, 14 * k, 8, 3), c, low(3, d, .9, 3), 4))


def drop(x, y, k=1.0, c="#58bdf0"):
    return at(x, y, path("M0,-11 C6,-2 8,2 8,5 A8,8 0 0 1 -8,5 C-8,2 -6,-2 0,-11 Z", c, INK, 3.4) + shine(-3, 4, 2, 3.4, 0, .9), 0, k)


def flake(x, y, r=9):
    a = "".join(f"M{x + r * math.cos(t):.1f},{y + r * math.sin(t):.1f} L{x - r * math.cos(t):.1f},{y - r * math.sin(t):.1f} " for t in (math.pi / 2, math.pi / 6, -math.pi / 6))
    return line(a, INK, 7) + line(a, "#ffffff", 3)


def signs(s):
    """What a wish needs. Each sign fits in a bubble of 34 units."""
    s.part("i_rain", drop(-16, 18) + drop(1, 24) + drop(17, 17) + small_cloud(s, -9))
    s.part("i_big", drop(-20, 22) + drop(-7, 27) + drop(8, 27) + drop(21, 22) + at(0, -6, s.toon(fluff(0, 0, 33, 19, 10, 5), "#a9bce4", low(3, "#7f95c8", .9, 3), 4)))
    s.part("i_giant", drop(-24, 23) + drop(-12, 29) + drop(0, 30) + drop(12, 29) + drop(24, 23) + at(0, -6, s.toon(fluff(0, 0, 37, 23, 11, 6), "#7f95c8", low(3, "#566ca6", .9, 3), 4)))
    s.part("i_snow", flake(-17, 19) + flake(1, 25) + flake(18, 18) + small_cloud(s, -9, "#ddf6ff", "#9ad4f5"))
    c = "M-30,-10 H10 C24,-10 22,-28 10,-26 M-34,4 H22 C38,4 36,24 22,20 M-26,18 H2 C14,18 12,34 2,30"
    s.part("i_wind", line(c, INK, 12) + line(c, "#8ff2de", 5.4))
    s.part("i_shade", path("M-28,14 L-34,32 H34 L28,14 Z", "#8a7ab0", INK, 3.4) + at(16, -18, "".join(line(f"M0,-16 V-22", "#f0a83c", 4) for _ in range(1)) + dot(0, 0, 13, 13, "#ffd23c", INK, 3.4)) + small_cloud(s, 2, k=1.1))
    s.part("i_grow", s.toon(leaf(0, 26, -140, 34, 12), "#5cc26a", "", 3.4) + s.toon(leaf(0, 26, -40, 34, 12), "#6fd07c", "", 3.4) + line("M0,28 V-4", INK, 9) + line("M0,28 V-4", "#3f9a52", 4) + s.toon(star_(0, -14, 20, 6, .55, -90, True), "#ff8fc8", dot(0, -14, 7, 7, "#ffe27a"), 3.4))
    arcs = [(30, "#ff5a5a"), (25, "#ffb03c"), (20, "#ffe04a"), (15, "#5cc26a"), (10, "#5ab4f0")]
    s.part("i_bow", path("M-34,20 A34,34 0 0 1 34,20 H6 A6,6 0 0 0 -6,20 Z", INK, INK, 3) + "".join(path(f"M{-r - 1},19 A{r + 1},{r + 1} 0 0 1 {r + 1},19 Z", q) for r, q in arcs) + path("M-7,19 A7,7 0 0 1 7,19 Z", "#fff") + at(-22, 20, small_cloud(s, 0, k=.5)) + at(22, 20, small_cloud(s, 0, k=.5)))
    s.part("i_lake", s.toon(ell(0, 10, 34, 15), "#58bdf0", low(14, "#3a94d8") + dot(-12, 5, 9, 3, "#c4ecff"), 4) + drop(0, -14, 1.2))
    s.part("i_carry", line("M-30,12 C-14,26 10,24 26,6", INK, 8) + line("M-30,12 C-14,26 10,24 26,6", "#8ff2de", 3.4) + path("M18,-2 L34,-2 L28,14 Z", "#8ff2de", INK, 3) + dot(-14, -12, 9, 9, "#ffffff", INK, 3))
    # Bubble, ring, tick, arrow.
    s.part("bubble", s.toon("M0,58 L-12,38 C-30,36 -44,20 -44,0 C-44,-26 -26,-42 0,-42 C26,-42 44,-26 44,0 C44,20 30,36 12,38 Z", "#fffdf4", low(18, "#efe2cc", .8), 5))
    s.part("tag", s.toon("M0,-54 L-13,-36 C-30,-34 -42,-18 -42,0 C-42,24 -26,40 0,40 C26,40 42,24 42,0 C42,-18 30,-34 13,-36 Z", "#fffdf4", low(16, "#efe2cc", .8), 5))
    s.part("medal", dot(0, 0, 31, 31, "#fff3d6", INK, 5) + path(ell(0, 0, 25, 25), "none", "#e8cf9c", 3))
    s.part("medal_y", dot(0, 0, 31, 31, "#ffd23c", INK, 5) + path(ell(0, 0, 25, 25), "none", "#fff0a8", 3))
    s.part("tick", s.toon("M-14,0 L-7,-7 L-2,-1 L10,-14 L17,-7 L-2,13 Z", "#5cc26a", "", 4))
    s.part("arrow", s.toon("M-22,-10 H2 V-24 L28,0 L2,24 V10 H-22 Z", "#ffd23c", low(4, "#f0a83c", .8, 2), 5))
    s.part("lock", path("M-13,-4 V-16 C-13,-32 13,-32 13,-16 V-4", "none", INK, 13) + path("M-13,-4 V-16 C-13,-32 13,-32 13,-16 V-4", "none", "#d8d2e4", 5) + s.toon(box(-21, -7, 42, 32, 8), "#ffd23c", low(12, "#f0a83c") + dot(0, 7, 5, 5, INK) + path("M-2.4,8 H2.4 V17 H-2.4 Z", INK), 4.5))
    s.part("flower_g", "".join(at(0, 0, s.toon(blob([(-7, -14), (-11, -28), (0, -36), (11, -28), (7, -14)]), "#ffd23c", line("M0,-18 V-29", "#fff6c0", 3), 3.6), i * 45) for i in range(8)) + dot(0, 0, 15, 15, "#ff9a3c", INK, 3.6) + shine(-5, -5, 5, 3, -30, .8))
    # Buttons.
    for n, c, d in (("a", "#5cc26a", "#3f9a52"), ("b", "#ff7a6a", "#d04a4a")):
        shape, _ = FONT.path(n.upper(), 40)
        s.part("btn_" + n, dot(0, 4, 29, 29, INK) + dot(0, 4, 25, 25, d) + dot(0, 0, 29, 29, INK) + dot(0, 0, 25, 25, c) + shine(-10, -13, 8, 4, -30, .6) + at(-FONT.path(n.upper(), 40)[1] / 2, 14, path(shape, "#ffffff", INK, 5) + path(shape, "#ffffff")))
    plus = "M-11,-32 H11 V-11 H32 V11 H11 V32 H-11 V11 H-32 V-11 H-11 Z"
    s.part("dpad", at(0, 4, path(plus, "#2c2440", INK, 9)) + path(plus, "#6b6486", INK, 7) + path(plus, "#6b6486") + "".join(at(0, 0, path("M-6,-19 H6 L0,-27 Z", "#ffffff"), i * 90) for i in range(4)) + dot(0, 0, 6, 6, "#4a4460"))
    s.part("dpad_on", path("M-11,-11 V-32 H11 V-11 Z", "#ffd23c", INK, 4) + path("M-6,-19 H6 L0,-27 Z", "#ffffff"))
    # The guide: a small bird that knows the way.
    s.part("chick", s.toon(blob([(-20, 2), (-12, -16), (6, -20), (20, -8), (16, 10), (-4, 16)]), "#ffd23c", low(4, "#f0a83c", .8, 3), 4) + s.toon("M18,-8 L32,-3 L18,3 Z", "#ff8f3c", "", 3) + dot(8, -7, 4, 4.6, INK) + dot(9.4, -8.6, 1.5) + s.toon(tufts(2, -22, 5, 6, 5, .5, 3), "#ffd23c", "", 3))
    s.part("chick_w", s.toon(blob([(4, -3), (-8, -8), (-24, 0), (-16, 6), (0, 7)]), "#f0a83c", "", 3.6))
    s.part("sun", s.toon(tufts(0, 0, 40, 40, 14, .32, 2, 0), "#ffb03c", "", 5) + s.toon(ell(0, 0, 35, 35), "#ffd23c", low(12, "#ffbe3c", .8) + shine(-12, -16, 9, 5, -30, .7), 0))
    s.part("sunspot", path(ell(0, 0, 118, 40), "#fff3a8", more='opacity=".42"') + path(ell(0, 0, 88, 29), "#fff9d8", more='opacity=".5"'))


def logo(s):
    x = 0.0
    n = 0
    # The word Cloud is made of cloud.
    for c in "Cloud":
        d, w = FONT.path(c, 172)
        big = {"C": (3, -60, 60, 62), "l": (0, 0, 0, 0)}.get(c)
        g = path(d, INK, INK, 25)
        bumps = {"C": ((14, -30, 24), (18, -84, 26), (52, -112, 24), (88, -106, 20), (52, -8, 24), (92, -14, 19)), "l": ((26, -116, 22), (24, -66, 18), (28, -14, 21)), "o": ((16, -34, 21), (46, -76, 23), (78, -42, 21), (46, -8, 21)),
                 "u": ((18, -64, 20), (24, -20, 21), (58, -8, 20), (84, -64, 20), (88, -16, 19)), "d": ((16, -36, 21), (44, -74, 20), (80, -112, 21), (80, -56, 18), (44, -8, 21), (88, -14, 19))}[c]
        g += "".join(dot(a, b, r + 9, r + 9, INK) for a, b, r in bumps) + "".join(dot(a, b + 4, r, r, "#a9c4f0") for a, b, r in bumps) + "".join(dot(a - 1, b - 2, r - 2, r - 3, "#ffffff") for a, b, r in bumps)
        g += path(d, "#ffffff", "#ffffff", 8) + at(0, 0, path(d, "#eaf3ff", "#ffffff", 3)) + "".join(shine(a - r * .3, b - r * .45, r * .3, r * .18, -25, .95) for a, b, r in bumps)
        # The holes of the letters stay open.
        if c in "od":
            g += path("M" + d.split("M")[2 if c == "o" else 2], INK, INK, 3)
        s.part(f"logo{n}", at(-w / 2, 0, g))
        RIGS.append(f"{c} {x + w / 2:.1f} 0")
        x += w + 14
        n += 1
    x = 0.0
    tones = ["#ffd23c", "#ffb03c", "#ff8f5c", "#ff7a9c", "#ff9a5c", "#ffb03c", "#ffd23c", "#a8e05c"]
    for i, c in enumerate("Shepherd"):
        d, w = FONT.path(c, 112)
        low_ = 34 if c == "p" else 6
        grass = "".join(leaf(q, low_, -90 + (q * 7 % 40) - 20, 20 + (q * 13 % 12), 6) for q in range(4, int(w * (.6 if c == 'p' else 1)) - 2, 9))
        g = path(d, INK, INK, 20) + s.toon(d, tones[i], path(d, "none", "#fff6d8", 5, 'transform="translate(-3,-4)" opacity=".75"') + low(-18, "#5cc26a", .0), 0)
        g += path(grass, INK, INK, 6) + path(grass, "#5cc26a") + (s.toon(star_(w * .72, -4, 13, 6, .55, -90, True), ["#ff8fc8", "#ffffff", "#8fb8ff", "#ffffff"][i % 4], dot(w * .72, -4, 4, 4, "#ff9a3c"), 3) if i % 2 == 0 else "")
        s.part(f"logo{n}", at(-w / 2, 0, g))
        RIGS.append(f"{c} {x + w / 2:.1f} 1")
        x += w + 7
        n += 1
    crook = "M0,140 V-70 C0,-124 64,-124 64,-78 C64,-52 38,-48 34,-66"
    s.part("crook", line(crook, INK, 25) + line(crook, "#b9794c", 14) + line("M-3,130 V-70 C-3,-112 50,-116 58,-86", "#dca878", 4) + s.toon(blob([(0, 24), (-26, 8), (-34, 28), (-20, 42)]), "#5ab4f0", "", W) + s.toon(blob([(0, 24), (26, 8), (34, 28), (20, 42)]), "#5ab4f0", "", W) + dot(0, 26, 8, 8, "#8fd4ff", INK, 3.4))


RIGS.clear()
a = Sheet("ui1", (-130, -130, 260, 260), 1.0)
signs(a)
a.save(out)
b = Sheet("ui2", (-160, -160, 320, 340), 1.0)
logo(b)
b.save(out)
# Where the letters of the logo are: each letter, the middle of it, and its row.
(Path(__file__).parent.parent / "data/logo.txt").write_text("\n".join(RIGS) + "\n")
