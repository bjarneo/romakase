"""The four farms at night: buildings, plants, clouds and the moon."""
import math
import random

from pen import INK, Sheet, at, blob, box, curls, dot, ell, line, path, poly, rope, shine, star_, tufts

GOLD, GOLD2 = "#ffe07a", "#ffb84a"


def window(x, y, w, h, r=4, cross=True, frame="#fff0d0"):
    c = path(box(x, y, w, h, r), GOLD, INK, 7) + path(box(x, y, w, h, r), GOLD, frame, 2.6)
    c += path(f"M{x + 2},{y + h * .55} H{x + w - 2} V{y + h - 2} H{x + 2} Z", GOLD2, more='opacity=".7"')
    if cross:
        c += line(f"M{x + w / 2},{y} V{y + h} M{x},{y + h / 2} H{x + w}", "#7a4a3a", 3.4)
    return c


def heaven(s):
    # The spots of this moon look like the spots of a cow.
    spots = path("M-120,-40 C-96,-70 -60,-60 -58,-30 C-56,-8 -80,8 -100,2 C-122,-4 -134,-22 -120,-40 Z", "#efd49a") + path("M10,-116 C44,-124 74,-104 66,-80 C56,-60 26,-60 10,-76 C-6,-92 -10,-110 10,-116 Z", "#efd49a") \
        + path("M28,18 C60,0 104,8 112,40 C116,72 80,86 54,76 C26,66 4,36 28,18 Z", "#efd49a") + path("M-60,70 C-40,56 -12,64 -14,86 C-18,106 -50,108 -62,94 C-68,86 -68,76 -60,70 Z", "#efd49a") + dot(-10, 6, 13, 10, "#efd49a") + dot(-30, -84, 9, 7, "#efd49a") + dot(88, -24, 9, 8, "#efd49a")
    # The box of the sheet ends below the ground, so the moon is drawn higher.
    s.part("moon", f'<g transform="translate(0 -120)">{s.toon(ell(0, 0, 146), "#fff1c4", spots, 0, rim=0, shade=.13, sx=-14, sy=-18, dark="#8a4a9a")}</g>', (0, -120))
    for i, (n, rx, ry, seed) in enumerate(((11, 104, 24, 3), (8, 66, 18, 9))):
        d = curls(0, 0, rx, ry, n, .42, .3, seed, .22)
        s.part(f"cloud{i}", s.toon(d, "#7f78c8", "", 0, rim=.55, shade=.4, dx=1.5, dy=4, sx=-4, sy=-13, dark="#3d2f86", light="#e6e2ff"))


def meadow(s):
    # The barn: 240 wide, its foot is at y = 0.
    planks = "".join(line(f"M{x},-150 V4", "#7a2c4c", 3) for x in range(-92, 100, 23))
    door = path("M-44,4 V-74 H44 V4 Z", "#d9566a", INK, 8) + path("M-44,4 V-74 H44 V4 Z", "none", "#ffe9d0", 4) + line("M-40,0 L40,-70 M40,0 L-40,-70 M0,-74 V4", "#ffe9d0", 4.4)
    loft = path("M-20,-104 a20,20 0 0 1 40,0 v18 h-40 Z", GOLD, INK, 7) + path("M-20,-104 a20,20 0 0 1 40,0 v18 h-40 Z", GOLD, "#ffe9d0", 3) + line("M0,-124 V-86", "#7a4a3a", 3.4)
    wall = "M-108,4 L-108,-104 L-66,-154 L0,-184 L66,-154 L108,-104 L108,4 Z"
    roof = "M-124,-96 L-74,-162 L0,-196 L74,-162 L124,-96 L110,-88 L66,-144 L0,-175 L-66,-144 L-110,-88 Z"
    s.part("barn", s.toon("M-178,4 V-150 C-178,-176 -118,-176 -118,-150 V4 Z", "#8a90c4", "".join(line(f"M-180,{y} H-110", "#666ca4", 3.4) for y in range(-140, 0, 28)), 5) + s.toon(wall, "#a83c5c", planks, 5) + door + loft + s.toon(roof, "#5b4a8c", "", 5))
    # The house of the farmer.
    tiles = "".join(line(f"M-110,{y} H110", "#7a3458", 3) for y in (-118, -102, -86)) + "".join(line(f"M{x + (6 if j % 2 else 0)},{y} v16", "#7a3458", 3) for j, y in enumerate((-134, -118, -102)) for x in range(-96, 100, 16))
    chimney = s.toon(box(38, -168, 24, 48, 2), "#a86a6a", line("M34,-150 H70 M34,-138 H70", "#7a4252", 3), 5) + s.toon(box(33, -174, 34, 10, 3), "#c98a7a", "", 5)
    s.part("house", chimney + s.toon("M-84,4 V-92 H84 V4 Z", "#d8c4d8", path("M-90,-14 H90 V10 H-90 Z", "#8a7aa8") + line("M-90,-60 H90 M-90,-40 H90 M-90,-26 H90", "#b8a4c4", 3), 5)
           + s.toon("M-104,-80 L-76,-136 L76,-136 L104,-80 Z", "#a84a6a", tiles, 5) + window(-66, -66, 34, 32) + window(38, -66, 34, 32) + s.toon("M-20,4 V-48 C-20,-62 16,-62 16,-48 V4 Z", "#5b4a8c", "", 4.4) + dot(8, -24, 3, fill="#ffd34a") + s.toon(box(-30, 0, 56, 8, 3), "#8a7aa8", "", 4))
    # The wind wheel. The wheel turns, so it is a part of its own.
    legs = line("M-26,4 L-7,-196 M26,4 L7,-196 M-22,-36 L16,-88 M22,-36 L-16,-88 M-14,-96 L9,-142 M14,-96 L-9,-142 M-22,-36 H22 M-16,-92 H16 M-11,-140 H11", INK, 11) + line("M-26,4 L-7,-196 M26,4 L7,-196 M-22,-36 L16,-88 M22,-36 L-16,-88 M-14,-96 L9,-142 M14,-96 L-9,-142 M-22,-36 H22 M-16,-92 H16 M-11,-140 H11", "#9aa4d8", 4.4)
    s.part("mill", s.toon("M10,-204 L64,-226 L64,-178 Z", "#e0566a", "", 5) + legs + s.toon(ell(0, -202, 11), "#8a90c4", "", 4.4))
    vanes = "".join(at(0, 0, s.toon("M-5,-16 L5,-16 L13,-66 C8,-70 -8,-70 -13,-66 Z", "#e6ecff" if k % 2 else "#ff8f9c", "", 4), k * 45) for k in range(8))
    s.part("mill_wheel", vanes + s.toon(ell(0, 0, 13), "#ffd34a", "", 4.4))
    trunk = lambda h, c="#5c3f5c": s.toon(f"M-11,6 C-8,-20 -9,-{h * .7:.0f} -8,-{h} L8,-{h} C9,-{h * .7:.0f} 8,-20 12,6 Z", c, "", 5)
    leaves = "".join(line(f"M{x - 9},{y} q9,9 18,0", "#2b7a70", 4) for x, y in ((-34, -110), (0, -136), (30, -104), (-8, -96), (-44, -86), (44, -128), (12, -72)))
    s.part("tree0", trunk(60) + s.toon(curls(0, -106, 56, 46, 11, .3, .2, 6), "#3c9a80", leaves + dot(-24, -124, 6, 6, "#ff6a6a") + dot(26, -122, 6, 6, "#ff6a6a") + dot(4, -90, 6, 6, "#ff6a6a") + dot(-40, -100, 6, 6, "#ff6a6a"), 5, sx=-7, sy=-14))
    s.part("tree1", trunk(40) + s.toon("M0,-226 C26,-196 40,-130 36,-78 C34,-40 20,-28 0,-28 C-20,-28 -34,-40 -36,-78 C-40,-130 -26,-196 0,-226 Z", "#2f7f7c", line("M-14,-160 q8,10 16,0 M4,-120 q8,10 16,0 M-20,-96 q8,10 16,0 M-2,-60 q8,10 16,0 M4,-186 q5,8 10,0", "#23605f", 4), 5, sx=-7, sy=-12))
    s.part("bush", s.toon(curls(0, -20, 44, 22, 9, .32, 3.3, 12), "#357f78", dot(-20, -26, 4, 4, "#ffc4e0") + dot(8, -32, 4, 4, "#ffc4e0") + dot(26, -18, 4, 4, "#ffc4e0") + dot(-4, -14, 4, 4, "#ffc4e0"), 5))
    post = lambda x, c, r: s.toon(f"M{x - 7},6 V-46 L{x},-54 L{x + 7},-46 V6 Z", c, "", 4)
    s.part("fence", s.toon(box(-64, -38, 128, 9, 3), "#a89cd0", "", 4) + s.toon(box(-64, -20, 128, 9, 3), "#a89cd0", "", 4) + post(-40, "#c4b8e6", 0) + post(0, "#c4b8e6", 0) + post(40, "#c4b8e6", 0))
    s.part("grass0", path("M-16,3 C-14,-8 -20,-14 -22,-18 C-12,-14 -8,-8 -7,-2 C-6,-14 -2,-22 2,-28 C4,-18 4,-8 5,-2 C8,-10 14,-14 20,-16 C16,-8 14,-2 15,3 Z", "#4fae84", INK, 4))
    s.part("grass1", path("M-10,3 C-10,-6 -14,-10 -16,-12 C-8,-10 -4,-6 -3,-2 C-2,-10 2,-16 6,-20 C6,-10 6,-4 10,3 Z", "#3f9478", INK, 4))
    flower = lambda c, m: line("M0,2 C1,-8 -1,-16 0,-22", INK, 8) + line("M0,2 C1,-8 -1,-16 0,-22", "#4fae84", 3.4) + "".join(s.toon(ell(9 * math.cos(a), -28 + 9 * math.sin(a), 6.4), c, "", 3.4, rim=.3, shade=0) for a in [k * math.tau / 5 for k in range(5)]) + "".join(dot(9 * math.cos(a), -28 + 9 * math.sin(a), 6.2, fill=c) for a in [k * math.tau / 5 for k in range(5)]) + dot(0, -28, 5, fill=m)
    s.part("flower0", flower("#ff9ccf", "#ffe14a"))
    s.part("flower1", flower("#c8d4ff", "#ffb84a"))
    s.part("post", rope("M0,6 V-150", "#a89cd0", 8, 4.4) + rope("M-20,-146 H20", "#a89cd0", 6, 4.4))


def corn(s):
    leaf = lambda d: s.toon(d, "#4f9a5c", "", 3.8)
    ear = s.toon("M4,-86 C14,-92 20,-82 18,-66 C16,-54 6,-52 2,-60 Z", "#ffd34a", line("M6,-80 L16,-76 M4,-72 L17,-68 M4,-64 L16,-60", "#d99a2e", 2.4), 3.6)
    s.part("corn0", rope("M0,6 C2,-40 -2,-90 0,-124", "#5fae5c", 6, 3.8) + leaf("M0,-30 C-20,-40 -36,-34 -44,-18 C-32,-22 -16,-18 0,-14 Z") + leaf("M0,-52 C20,-66 38,-58 46,-40 C32,-46 16,-42 0,-36 Z") + ear + leaf("M0,-84 C-18,-100 -34,-96 -42,-80 C-30,-84 -14,-78 0,-70 Z") + s.toon("M0,-116 C-6,-130 -10,-140 -14,-150 M0,-116 C0,-134 0,-144 0,-158 M0,-116 C6,-130 10,-140 14,-150", "none", "", 0, 0, 0) + line("M0,-116 L-11,-146 M0,-116 L0,-152 M0,-116 L11,-146", INK, 9) + line("M0,-116 L-11,-146 M0,-116 L0,-152 M0,-116 L11,-146", "#ffdc8a", 3.6))
    s.part("corn1", rope("M0,6 C-3,-34 2,-74 0,-104", "#5fae5c", 6, 3.8) + leaf("M0,-24 C20,-36 34,-28 42,-12 C30,-18 14,-14 0,-10 Z") + leaf("M0,-46 C-20,-60 -36,-52 -42,-34 C-30,-40 -14,-36 0,-30 Z") + at(0, 14, ear) + leaf("M0,-74 C16,-88 30,-84 38,-68 C26,-72 14,-68 0,-60 Z") + line("M0,-98 L-10,-126 M0,-98 L1,-132 M0,-98 L12,-124", INK, 9) + line("M0,-98 L-10,-126 M0,-98 L1,-132 M0,-98 L12,-124", "#ffdc8a", 3.6))
    # The tops of the corn on the hill, seen from far.
    s.part("corn_top", path("M-20,10 C-18,-2 -24,-10 -27,-14 C-16,-12 -11,-6 -9,0 C-8,-14 -3,-22 1,-29 C5,-20 7,-10 8,0 C12,-8 18,-12 27,-13 C21,-6 19,2 20,10 Z", "#fff"))
    s.part("sunflower", rope("M0,6 C3,-30 -3,-70 0,-100", "#5fae5c", 6, 3.8) + leaf("M0,-34 C18,-48 34,-40 38,-26 C26,-30 14,-28 0,-20 Z") + s.toon(star_(0, -112, 34, 13, .66), "#ffc62e", "", 4) + s.toon(ell(0, -112, 17), "#7a4a3a", dot(-5, -116, 2.4, 3, INK) + dot(6, -116, 2.4, 3, INK) + line("M-5,-107 q5.5,5 11,0", INK, 2.4), 3.4))


def winter(s):
    snow = "#eaf4ff"
    tree = ""
    for y, w, h in ((-28, 66, 70), (-74, 52, 62), (-116, 38, 60)):
        d = f"M0,{y - h} C{w * .3},{y - h * .5} {w * .7},{y - 10} {w},{y} C{w * .5},{y + 12} -{w * .5},{y + 12} -{w},{y} C-{w * .7},{y - 10} -{w * .3},{y - h * .5} 0,{y - h} Z"
        cap = f"M0,{y - h - 6} C{w * .3},{y - h * .5} {w * .6},{y - 20} {w + 4},{y - 4} C{w * .6},{y - 2} {w * .5},{y - 14} {w * .3},{y - 6} C{w * .1},{y + 2} -{w * .1},{y - 14} -{w * .3},{y - 8} C-{w * .5},{y + 2} -{w * .7},{y - 10} -{w + 4},{y - 4} C-{w * .6},{y - 20} -{w * .3},{y - h * .5} 0,{y - h - 6} Z"
        tree += s.toon(d, "#2f6f8c", path(cap, snow), 5)
    s.part("spruce", s.toon("M-9,6 V-30 H9 V6 Z", "#5c3f5c", "", 5) + tree)
    logs = "".join(line(f"M-100,{y} H100", "#6b3f4c", 4) for y in range(-74, 0, 17))
    s.part("cabin", s.toon(box(34, -166, 26, 50, 2), "#8a7a98", "", 5) + s.toon(box(28, -174, 38, 12, 5), snow, "", 5) + s.toon("M-88,4 V-88 H88 V4 Z", "#a8685c", logs, 5) + window(-70, -62, 36, 34) + window(36, -62, 36, 34) + s.toon("M-20,4 V-60 H18 V4 Z", "#d9566a", line("M-1,-60 V4", "#a83c5c", 3), 4.4) + dot(10, -26, 3, fill="#ffd34a")
           + s.toon("M-112,-74 L-78,-140 C-60,-150 60,-150 78,-140 L112,-74 C100,-66 92,-82 80,-72 C66,-62 58,-82 44,-72 C30,-64 22,-82 6,-72 C-10,-62 -20,-82 -34,-72 C-48,-64 -58,-82 -72,-72 C-86,-64 -100,-68 -112,-74 Z", snow, "", 5, sy=-10, dark="#4a62b8") + s.toon(box(-30, 0, 58, 9, 4), snow, "", 4))
    s.part("drift", s.toon("M-62,8 C-58,-14 -36,-22 -20,-14 C-8,-32 24,-30 34,-10 C48,-14 60,-4 62,8 Z", snow, "", 5, dark="#4a62b8"))
    post = lambda x: s.toon(f"M{x - 7},6 V-46 L{x + 7},-46 V6 Z", "#8a6a88", "", 4) + s.toon(box(x - 10, -54, 20, 11, 5), snow, "", 4)
    s.part("fence_snow", s.toon(box(-64, -34, 128, 9, 3), "#8a6a88", "", 4) + s.toon(box(-64, -16, 128, 9, 3), "#8a6a88", "", 4) + post(-40) + post(0) + post(40))
    s.part("lantern", s.toon("M-26,6 C-28,-20 -14,-34 0,-34 C14,-34 28,-20 26,6 Z", snow, path("M-11,8 V-8 a11,11 0 0 1 22,0 V8 Z", "#ffb84a") + path("M0,-8 C6,0 5,6 0,6 C-5,6 -6,0 0,-8 Z", "#fff6c0"), 5, dark="#4a62b8"))


def city(s):
    s.part("lamp", s.toon("M-14,6 L-9,-12 L9,-12 L14,6 Z", "#3f3a78", "", 4.4) + rope("M0,-8 V-190", "#5a54a0", 7, 4.4) + rope("M-16,-150 H16", "#5a54a0", 5, 4.4) + s.toon("M-20,-196 L20,-196 L14,-236 L-14,-236 Z", "#5a54a0", "", 4.6) + s.toon("M-24,-236 L24,-236 L10,-254 L-10,-254 Z", "#5a54a0", "", 4.6) + dot(0, -259, 5, fill="#ffd34a", stroke=INK, w=4))
    s.part("lamp_on", path("M-15,-199 L15,-199 L10.5,-233 L-10.5,-233 Z", "#fff3b0") + path("M-15,-199 L15,-199 L13,-212 L-13,-212 Z", GOLD2, more='opacity=".7"'))
    # The bouncy castle: the ground of it is a part that gets pressed.
    tube = lambda x, c, h: s.toon(f"M{x - 25},0 V-{h} C{x - 25},-{h + 26} {x + 25},-{h + 26} {x + 25},-{h} V0 Z", c, "".join(line(f"M{x - 28},{-y} q28,9 56,0", "#00000022", 5) for y in range(26, h, 34)), 5) + s.toon(f"M{x - 32},-{h + 8} C{x - 22},-{h + 46} {x - 6},-{h + 56} {x},-{h + 84} C{x + 6},-{h + 56} {x + 22},-{h + 46} {x + 32},-{h + 8} C{x + 14},-{h} {x - 14},-{h} {x - 32},-{h + 8} Z", "#ffd34a", "", 5)
    back = s.toon("M-130,0 V-116 C-112,-138 -96,-138 -80,-116 C-62,-138 -46,-138 -30,-116 C-12,-138 12,-138 30,-116 C46,-138 62,-138 80,-116 C96,-138 112,-138 130,-116 V0 Z", "#6fd0ff", dot(-34, -58, 9, 13, INK) + dot(34, -58, 9, 13, INK) + dot(-31, -63, 3.4, 4.4) + dot(37, -63, 3.4, 4.4) + path("M-26,-34 C-10,-28 10,-28 26,-34 C24,-8 -24,-8 -26,-34 Z", "#6b1f35", INK, 5) + dot(0, -20, 12, 6, "#ff8b9a") + dot(-58, -40, 12, 8, "#ff9cc4") + dot(58, -40, 12, 8, "#ff9cc4"), 5)
    s.part("castle", back + tube(-140, "#ff7ab8", 120) + tube(140, "#ff7ab8", 120))
    s.part("castle_mat", s.toon("M-176,-30 C-150,-42 150,-42 176,-30 C184,-16 184,-8 176,4 H-176 C-184,-8 -184,-16 -176,-30 Z", "#ff8f3c", "".join(path(f"M{x},-50 h34 v60 h-34 Z", "#ffd34a") for x in range(-170, 180, 68)), 5))
    water = "".join(line(d, "#bfeaff", 5) for d in ("M0,-104 C-10,-128 -40,-126 -46,-84", "M0,-104 C10,-128 40,-126 46,-84"))
    s.part("fountain", water + s.toon("M-9,-10 L-6,-100 H6 L9,-10 Z", "#a8a4d8", "", 4.6) + s.toon("M-34,-70 H34 C30,-54 -30,-54 -34,-70 Z", "#a8a4d8", "", 4.6) + s.toon("M-92,-30 H92 L82,6 H-82 Z", "#8f8ac8", path("M-100,-34 H100 V-24 H-100 Z", "#c4c0ee"), 5) + s.toon("M-84,-31 C-60,-42 60,-42 84,-31 Z", "#6fd0ff", "", 0))
    s.part("hedge", s.toon("M-82,6 V-34 C-82,-50 -66,-52 -58,-46 C-48,-56 -30,-54 -22,-46 C-12,-56 8,-56 16,-46 C26,-56 44,-54 50,-46 C64,-54 82,-48 82,-34 V6 Z", "#3a8f7c", "".join(line(f"M{x},{y} q7,8 14,0", "#2a6f68", 4) for x, y in ((-60, -26), (-30, -32), (0, -22), (30, -30), (54, -18), (-44, -8), (14, -6))), 5))
    s.part("bin", s.toon("M-20,-46 H20 L16,6 H-16 Z", "#5a78c8", line("M-8,-40 L-6,4 M8,-40 L6,4", "#3f58a0", 4), 4.6) + s.toon(box(-25, -56, 50, 12, 5), "#7f9ae0", "", 4.6))
    # A small shed for the guard.
    s.part("hut", s.toon("M-52,4 V-108 H52 V4 Z", "#4f6ad0", line("M-60,-30 H60", "#3a50a8", 4), 5) + window(-36, -88, 42, 36) + s.toon("M14,4 V-80 H44 V4 Z", "#ff8f3c", "", 4.4) + dot(38, -36, 3, fill="#ffd34a") + s.toon("M-66,-104 L-44,-134 H44 L66,-104 Z", "#ff7ab8", "", 5))


def far(s):
    """Shapes for the back. The game gives them their colour."""
    s.part("far_tree", path("M-5,10 V-20 H5 V10 Z") .replace('fill="none"', 'fill="#fff"') + path(curls(0, -52, 34, 32, 9, .28, .2, 4), "#fff"))
    s.part("far_pop", path("M0,-112 C16,-92 22,-56 18,-28 C16,-14 8,-10 4,-10 V8 H-4 V-10 C-8,-10 -16,-14 -18,-28 C-22,-56 -16,-92 0,-112 Z", "#fff"))
    s.part("far_spruce", path("M0,-118 L20,-78 L12,-80 L32,-40 L22,-42 L40,-4 H6 V8 H-6 V-4 H-40 L-22,-42 L-32,-40 L-12,-80 L-20,-78 Z", "#fff"))
    s.part("far_house", path("M-34,8 V-26 L-44,-24 L-26,-54 H10 V-64 H20 V-54 H28 L44,-24 L34,-26 V8 Z", "#fff"))
    s.part("far_barn", path("M-44,8 V-34 L-50,-32 L-30,-60 L0,-72 L30,-60 L50,-32 L44,-34 V8 Z M54,8 V-56 C54,-70 78,-70 78,-56 V8 Z", "#fff"))
    s.part("far_mill", path("M-14,8 L-9,-60 C-8,-72 8,-72 9,-60 L14,8 Z", "#fff"))
    s.part("far_wings", "".join(path("M-3,0 L-3,-14 L-9,-16 L-9,-58 L6,-58 L6,-16 L3,-14 L3,0 Z", "#fff", more=f'transform="rotate({k * 90 + 20})"') for k in range(4)))
    dice = random.Random(8)
    tops = ["M-60,8 V-230 H-20 V-262 H-6 V-300 H2 V-262 H16 V-230 H60 V8 Z", "M-48,8 V-300 L0,-336 L48,-300 V8 Z", "M-74,8 V-170 H74 V8 Z", "M-44,8 V-246 C-44,-296 44,-296 44,-246 V8 Z"]
    rows = [(-46, 46, -216), (-34, 34, -286), (-60, 60, -156), (-30, 30, -236)]
    for i, (d, (x0, x1, y0)) in enumerate(zip(tops, rows)):
        s.part(f"tower{i}", path(d, "#fff"))
        lit = ""
        for y in range(y0, -10, 24):
            for x in range(x0, x1 - 6, 18):
                if dice.random() < .52:
                    lit += path(f"M{x},{y} h9 v13 h-9 Z", "#fff")
        s.part(f"tower{i}_lit", lit, (0, 0))
    # Plants close to the camera, nearly black.
    s.part("front0", path("M-150,60 C-140,10 -160,-30 -176,-54 C-146,-40 -128,-10 -122,14 C-122,-30 -104,-66 -84,-92 C-86,-50 -88,-20 -84,10 C-70,-20 -46,-40 -22,-50 C-40,-22 -48,0 -50,20 C-30,-26 0,-56 26,-78 C14,-40 4,-10 6,16 C24,-10 50,-26 76,-32 C56,-12 46,10 44,26 C66,4 96,-4 122,-4 C104,10 94,30 92,60 Z", "#fff"))
    s.part("front1", path("M-120,60 C-110,20 -108,-40 -112,-96 C-96,-60 -90,-20 -88,4 C-80,-40 -60,-70 -34,-88 C-52,-50 -58,-10 -58,30 L-20,60 Z M-10,60 C-4,0 10,-50 36,-104 C40,-50 34,0 30,60 Z M44,60 C50,20 70,-14 98,-34 C86,0 80,30 82,60 Z", "#fff"))
    s.part("front2", path("M-190,60 C-180,10 -140,-10 -96,4 C-70,-30 -4,-34 26,0 C66,-20 130,0 150,60 Z", "#fff"))
    s.part("front3", "".join(path(f"M{x - 7},60 V-46 L{x},-62 L{x + 7},-46 V60 Z", "#fff") for x in range(-132, 140, 33)) + path("M-150,-26 H150 V-14 H-150 Z M-150,26 H150 V38 H-150 Z", "#fff"))


def soft(s):
    """Shapes with soft edges: mist, light and shadow."""
    s.part("mist", dot(0, 0, 150, 34, s.ball([("#ffffff", .85), ("#ffffff", .5), ("#ffffff", .15), ("#ffffff", 0)])))
    s.part("shadow", dot(0, 0, 60, 13, s.ball([("#ffffff", 1), ("#ffffff", .8), ("#ffffff", 0)])))
    s.part("star", path(star_(0, 0, 9, 4, .22), "#fff"))
    s.part("pool", dot(0, 0, 120, 24, s.ball([("#ffffff", 1), ("#ffffff", .75), ("#ffffff", .3), ("#ffffff", 0)])))


def sheets():
    a = Sheet("land", (-200, -320, 400, 400), 0.75)
    for f in (heaven, meadow, corn, winter, city, far, soft):
        f(a)
    return [a]
