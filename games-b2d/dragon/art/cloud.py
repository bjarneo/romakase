"""The castle on the clouds: pale tiles with gold, white columns, and an open sky with a rainbow behind the guests."""
import random

from pen import Sheet
from room import BOX, bench, box, bumps, cloud, counter, dot, INK, line, at, oval, path, smooth, soft, star, tiles, tufts


def column(s, x, k):
    c = s.cel(box(-27, 20, 54, 300, 4), "#fbf6ff", "#c9bfe6", "".join(path(box(a, 10, 7, 330, 3), "#ddd2f2") for a in (-15, 0, 14)), 5, -7, 0)
    c += s.cel("M-44,-6 H44 L34,26 H-34 Z", "#ffd76a", "#d99a34", "", 5, -4, -3, "#fff2b0") + s.cel(box(-50, -22, 100, 20, 7), "#fbf6ff", "#c9bfe6", "", 5, -4, -4)
    return at(x, 0, c + path("M-22,60 C-6,50 10,74 24,62 V70 C10,82 -6,58 -22,68 Z M-22,130 C-6,120 10,144 24,132 V140 C10,152 -6,128 -22,138 Z M-22,200 C-6,190 10,214 24,202 V210 C10,222 -6,198 -22,208 Z", "#7fd08a"), 0, k, 1)


def room(s):
    out = ""
    # Two arches at the sides, and curtains.
    for k in (-1, 1):
        d = "M-740,-140 H-420 C-440,-100 -452,-50 -456,-22 H-560 C-560,70 -740,70 -740,-22 Z"
        out += f'<g transform="scale({k} 1)">' + path(d, "#efe6fb", INK, 10) + path(d, "#efe6fb") + path("M-560,-22 C-560,70 -740,70 -740,-22 V-10 C-740,86 -548,86 -548,-22 Z", "#ffd76a", INK, 4) + path("M-740,-140 H-420 L-424,-126 H-740 Z", "#ffd76a") + "".join(path(star(x, -76, 12, 5, .5), "#d8c8f0") for x in (-690, -620, -550, -480)) + "</g>"
    for x in (-508, 508):
        out += column(s, x, 1)
    for x in (-676, 676):
        out += column(s, x, 1)
    d = "M-470,-140 H470 C460,-96 440,-70 410,-64 C330,-20 250,-44 214,-76 C160,-24 60,-24 0,-70 C-60,-24 -160,-24 -214,-76 C-250,-44 -330,-20 -410,-64 C-440,-70 -460,-96 -470,-140 Z"
    out += s.cel(d, "#6f8ff2", "#4560c0", "".join(line(f"M{x},-140 C{x * .95:.0f},-100 {x * .9:.0f},-70 {x * .92:.0f},-30", "#5674d8", 6) for x in range(-430, 460, 72)) + line(d[:0] + "M-410,-70 C-330,-28 -250,-52 -214,-84 M-214,-84 C-160,-32 -60,-32 0,-78 M0,-78 C60,-32 160,-32 214,-84 M214,-84 C250,-52 330,-28 410,-70", "#ffd76a", 8), 5, 0, -8, "#9ab4ff")
    out += "".join(s.cel(f"M{x - 8},-70 L{x - 13},-24 C{x - 6},-16 {x + 6},-16 {x + 13},-24 L{x + 8},-70 Z", "#ffd76a", "#d99a34", "", 4, -3, -2) for x in (-214, 0, 214))
    # A low wall with soft clouds on it.
    out += s.cel(box(-486, 250, 972, 80, 0), "#efe6fb", "#c9bfe6", "".join(path(f"M{x},330 V286 C{x},262 {x + 40},262 {x + 40},286 V330 Z", "#d3c6ec") for x in range(-470, 480, 58)), 5, 0, 0)
    out += s.toon(box(-496, 238, 992, 18, 7), "#ffd76a", path("M-500,250 H500 V262 H-500 Z", "#d99a34"), 4.6)
    # The floor of pale tiles.
    out += path("M-740,300 H740 V660 H-740 Z", "#b3a4d8") + tiles([336, 370, 410, 460, 520, 590, 676], [["#dcd4f6", "#d8cff4", "#e1daf8"], ["#b9cbf4", "#b4c6f1", "#becff6"]], 5, 9, inlay="#f3e9b8")
    out += path("M-740,300 H740 V880 H-740 Z", soft(s, "sun", 0, 470, 640, [(0, "#fff6d0", .55), (.55, "#ffd9e8", .12), (1, "#5a4a9a", .42)]))
    out += path("M-740,330 H740 V376 H-740 Z", "#4a3a86", more='opacity=".22"')
    out += bench(s, "#f0dff8", "#c4a8e0", "#7f74cc", "#665ab4", "".join(line(f"M{x},646 V700", "#dcc6ee", 4) for x in range(-660, 700, 132)))
    out += "".join(at(x, 806, path(bumps(0, 0, 54, 20, 8, .5, .2, 5), "#9a90e0") + path(star(0, -2, 17, 5, .5), "#ffe08a")) for x in range(-540, 560, 180))
    s.part("room", out, (0, 0))


def far(s):
    bow = "".join(f'<path d="M-{r},120 A{r},{r * .82} 0 0 1 {r},120" fill="none" stroke="{c}" stroke-width="19"/>' for r, c in ((372, "#ff8a8a"), (354, "#ffbe7a"), (336, "#ffec8c"), (318, "#a6eca0"), (300, "#9adcff"), (282, "#c8b4ff")))
    s.part("bow", bow, (0, 120))
    s.part("cloud0", cloud(230, 74, 3), (0, 0))
    s.part("cloud1", cloud(130, 48, 8), (0, 0))
    s.part("bank", cloud(1180, 120, 12) + path("M-600,20 H600 V110 H-600 Z", "#dfe6ff"), (0, 0))
    s.part("isle", path("M-74,0 C-60,46 -20,52 -6,84 C10,54 56,44 74,0 Z", "#b79ad0") + path("M-20,10 C-10,40 -8,60 -6,84 C10,54 56,44 74,0 Z", "#9a7cb8") + path(bumps(0, 0, 76, 13, 11, .3, .1, 4), "#8fdc8a") + path("M-40,-4 V-46 H-16 V-4 Z M12,-4 V-60 H38 V-4 Z M-16,-4 V-30 H12 V-4 Z", "#fff4fb") + path("M28,-60 H38 V-4 H28 Z M-24,-46 H-16 V-4 H-24 Z", "#d9cbea") + path("M-46,-44 L-28,-78 L-10,-44 Z M6,-58 L25,-98 L44,-58 Z", "#ff8fb8") + path("M-28,-78 L-10,-44 H-22 Z M25,-98 L44,-58 H32 Z", "#d8608e") + path("M-8,-4 V-14 C-8,-22 4,-22 4,-14 V-4 Z", "#7a5a9a") + dot(-28, -30, 4, 5, "#7a5a9a") + dot(25, -42, 4, 5, "#7a5a9a"), (0, 0))
    s.part("kite", path("M0,-34 L24,0 L0,40 L-24,0 Z", "#ff7a6a", INK, 5) + path("M0,-34 L24,0 H0 Z M0,40 L-24,0 H0 Z", "#ffd76a") + line("M0,-34 V40 M-24,0 H24", INK, 3) + "".join(path(f"M{x},{y} l-9,-6 v12 Z M{x},{y} l9,-6 v12 Z", c, INK, 2.6) for x, y, c in ((4, 54, "#7fd0ff"), (-3, 70, "#a6ec90"), (4, 86, "#ffb0d0"))), (0, 0))
    s.part("sheep", s.cel("M-30,-6 C-50,-20 -56,-34 -46,-42 C-36,-38 -24,-28 -18,-16 Z", "#ffffff", "#c9bfe6", "", 3.6, -2, -2) + s.cel(bumps(0, 0, 32, 22, 9, .34, .2, 6), "#ffffff", "#cfd6f4", "", 4, -3, -4) + s.cel(oval(30, -4, 13, 14), "#5a4a78", "#3a2f54", "", 3.6, -2, -2) + dot(33, -7, 2.6, 3.4, "#fff") + dot(34, -6, 1.3, 1.8, INK), (0, 0))


def decor(s):
    s.part("d0", "".join(path(oval(0, 0, r, r * .32), c, INK if i == 0 else None, 9 if i == 0 else 0) for i, (r, c) in enumerate(((188, "#ff7a7a"), (188, "#ff7a7a"), (160, "#ffb45c"), (132, "#ffe66e"), (104, "#8fe08a"), (76, "#7fd0ff"), (48, "#b79bff")))) + path(star(0, 0, 20, 5, .5), "#fff") , (0, 0))
    balloon = lambda x, y, c, d, h: line(f"M{x},{y + 34} C{x},{y + 60} 0,90 0,128", INK, 4) + s.cel(f"M{x},{y - 34} C{x + 38},{y - 34} {x + 32},{y + 16} {x + 4},{y + 32} L{x + 8},{y + 40} H{x - 8} L{x - 4},{y + 32} C{x - 32},{y + 16} {x - 38},{y - 34} {x},{y - 34} Z", c, d, dot(x - 12, y - 14, 5, 8, "#fff", turn=20, more='opacity=".8"'), 4.6, -4, -4, h)
    s.part("d1", balloon(-40, 40, "#ff6f9c", "#c23a6c", "#ffb0c8") + balloon(40, 36, "#5ac0f8", "#2f7ec0", "#a8e2ff") + balloon(0, 22, "#ffd84a", "#d89a1c", "#fff3a0"), (0, 128))
    s.part("d2", line("M0,-20 V24 M-70,30 C-40,10 40,10 70,30", INK, 7) + "".join(line(f"M{x},{y} V{y + h}", INK, 4) + s.cel(star(x, y + h + 18, r, 5, .52), c, d, "", 4.4, -3, -3, "#fff") for x, y, h, r, c, d in ((-68, 30, 24, 21, "#ffe04a", "#e0982a"), (0, 16, 56, 26, "#ff9cc0", "#d0567e"), (68, 30, 30, 21, "#8fd8ff", "#4a94cc"), (-34, 20, 14, 14, "#b79bff", "#7a5cd0"), (34, 20, 12, 14, "#8fe08a", "#4aa04e"))), (0, -10))
    s.part("d3", line("M0,-20 V6", INK, 7) + s.cel(oval(0, 12, 46, 12), "#ffd76a", "#d99a34", "", 4.6, -2, -3, "#fff2b0"), (0, -10))
    s.part("d3b", line("M0,-8 V6", INK, 3.6) + s.cel(box(-7, 6, 14, 66, 5), "#ffffff", "#b9b0dc", "", 4, -3, 0), (0, -8))
    s.part("d4", s.cel("M-14,-70 H14 L10,-18 H-10 Z", "#fbf6ff", "#c9bfe6", "", 4.4, -3, 0) + s.cel("M-46,-20 C-44,8 44,8 46,-20 Z", "#fbf6ff", "#c9bfe6", path("M-50,-20 C-30,-10 30,-10 50,-20 V-12 C30,-2 -30,-2 -50,-12 Z", "#ffd76a"), 4.8, -4, -3) + path(oval(0, -20, 44, 9), "#ffe66e", INK, 4) + s.cel("M-28,-68 C-26,-52 26,-52 28,-68 Z", "#fbf6ff", "#c9bfe6", "", 4.4, -3, -2) + path(oval(0, -68, 26, 6), "#ffe66e", INK, 3.6), (0, 0))
    s.part("d5", s.cel(bumps(0, -26, 42, 24, 10, .34, .2, 6), "#ffffff", "#cfd6f4", "", 4.8, -4, -5) + s.cel(oval(36, -22, 17, 17), "#8a78b4", "#5c4a86", "", 4.4, -3, -3) + s.cel(bumps(30, -38, 16, 9, 6, .4, .2, 2), "#ffffff", "#cfd6f4", "", 4, -2, -3) + line("M27,-22 C30,-18 34,-18 37,-22 M42,-22 C44,-19 47,-19 49,-22", INK, 3) + dot(41, -13, 2.6, 2.2, INK), (0, 0))


def sheets():
    a = Sheet("cloud", BOX, 0.45)
    room(a)
    counter(a, "counter", "#ffe08a", "#fff4c4", "#e8dcfa", "#c0aee0", "".join(path(f"M{x},306 C{x + 14},340 {x + 56},340 {x + 70},306 Z", "#8fa8f6") + path(star(x + 72, 330, 9, 5, .5), "#ffcf4a") for x in range(-716, 716, 74)))
    b = Sheet("cloudbits", (-640, -270, 1280, 440), 0.54)
    far(b)
    decor(b)
    return [a, b]
