"""Six kinds of stations, seen from the side. Each has a base, a white layer that takes the colour of the station, and a part that turns."""
from space_kit import *
from space_planet import mush, blob as _b, pine, house

W1, W2 = "#8f97b8", "#555b7c"
DK, DK2 = "#5a5f80", "#33374f"
WOOD, WOOD2 = "#c98e60", "#7a4a34"
GOLD, GOLD2 = "#ffc83b", "#b8701c"
WARM = "#ffe08a"


def panes(x, y, n, step, w=14, h=18, rows=1, gap=30, color=WARM, r=4):
    return "".join(path(box(x + i * step, y + j * gap, w, h, r), color, 4.5) + line(f"M{x + i * step + w / 2},{y + j * gap + 2} v{h - 4}", INK, 2.5) for i in range(n) for j in range(rows))


def deck(x0, x1, y, h=20, stripes=True):
    out = cel(box(x0, y, x1 - x0, h, 5), W1, W2, 7, -3, -5)
    if stripes:
        out += hazard(box(x0 + 6, y + 5, x1 - x0 - 12, h - 10, 2), x0, y + 5, x1, y + h - 5, 26)
    return out


def truss(x0, y0, x1, y1, n, w=22):
    a = math.atan2(y1 - y0, x1 - x0)
    px, py = -math.sin(a) * w / 2, math.cos(a) * w / 2
    out = line(f"M{x0 + px:.1f},{y0 + py:.1f} L{x1 + px:.1f},{y1 + py:.1f} M{x0 - px:.1f},{y0 - py:.1f} L{x1 - px:.1f},{y1 - py:.1f}", INK, 11)
    zig = "M" + " L".join(f"{x0 + (x1 - x0) * i / n + (px if i % 2 else -px):.1f},{y0 + (y1 - y0) * i / n + (py if i % 2 else -py):.1f}" for i in range(n + 1))
    out += line(zig, INK, 8) + line(zig, "#7a81a4", 3) + line(f"M{x0 + px:.1f},{y0 + py:.1f} L{x1 + px:.1f},{y1 + py:.1f} M{x0 - px:.1f},{y0 - py:.1f} L{x1 - px:.1f},{y1 - py:.1f}", "#aab2d0", 5)
    return out


def hang(x, y, h, color=WARM):
    return line(f"M{x},{y} v{h}", INK, 4) + glow(x, y + h + 10, 34, color, .55) + cel(f"M{x - 9},{y + h + 20} L{x - 6},{y + h} H{x + 6} L{x + 9},{y + h + 20} Z", color, "#e0922f", 4, -2, -2)


def awning(x, y, w, n, a, b="#fff6e6", h=34):
    s = w / n
    return "".join(path(f"M{x + k * s:.1f},{y} h{s:.1f} v{h - s * .4:.1f} c0,{s * .55:.1f} {-s:.1f},{s * .55:.1f} {-s:.1f},0 Z", a if k % 2 == 0 else b, 4.5) for k in range(n))


def barrel(x, y, c="#e0703f", d="#8f3a2c"):
    return cel(box(x - 13, y - 34, 26, 34, 5), c, d, 4.5, -3, -3) + line(f"M{x - 12},{y - 24} h24 M{x - 12},{y - 10} h24", d, 3.5)


def crate(x, y, k=1, c="#d99a5c", d="#94582f"):
    return at(x, y, cel(box(-16, -30, 32, 30, 3), c, d, 4.5, -3, -3) + line("M-14,-28 L14,-2 M14,-28 L-14,-2", d, 3.5), 0, k)


def dock():
    base = truss(-330, 40, -110, 40, 9) + truss(110, 40, 330, 40, 9)
    base += "".join(path(f"M{s * 300},-14 h{s * 46} v26 h{s * -20} v56 h{s * 20} v26 h{s * -46} Z", W1, 7) + lamp(s * 336, -28, 8, "#ff8a5c", 4.5) + lamp(s * 336, 108, 8, "#9be564", 4.5) for s in (-1, 1))
    base += cel("M-150,-30 C-150,-96 150,-96 150,-30 V96 C150,190 70,232 0,240 C-70,232 -150,190 -150,96 Z", W1, W2, 10, -14, -12, "#dfe6fa", "".join(line(f"M-160,{y} H160", "#767da0", 5) for y in (30, 100)) + "".join(line(f"M{x},-90 V240", "#767da0", 4) for x in (-90, 90)))
    base += panes(-122, -14, 9, 27, 15, 24) + panes(-122, 52, 3, 27, 15, 24) + panes(66, 52, 3, 27, 15, 24)
    base += cel("M-44,150 V72 C-44,28 44,28 44,72 V150 Z", "#2a2446", "#17132c", 8, 0, 0) + glow(0, 100, 60, "#ffb35c", .7) + hazard(box(-52, 140, 104, 18, 3), -52, 140, 52, 158, 22, w=5) + line("M-22,132 L0,112 L22,132 M-22,112 L0,92 L22,112", "#ffd24a", 6)
    base += cel("M-60,232 L-40,276 H40 L60,232 Z", DK, DK2, 8) + "".join(hang(x, 226 - abs(x) * .35, 26 + (k % 2) * 16) for k, x in enumerate((-96, -58, 58, 96)))
    base += deck(-168, 168, -98, 22) + cel(box(-84, -190, 168, 94, 10), "#c9a27a", "#7a5240", 8, -8, -6) + panes(-68, -170, 5, 30, 17, 28) + rivets(row(-74, -110, 74, -110, 7), 3.4)
    base += cel("M-62,-208 L-52,-306 H52 L62,-208 Z", "#fff2c0", "#ffc04a", 8, -6, -4) + glow(0, -258, 90, "#ffe9a0", .95) + line("M-22,-304 L-26,-210 M22,-304 L26,-210", INK, 6) + path("M-10,-226 C-24,-246 -8,-262 0,-290 C10,-262 24,-246 10,-226 Z", "#ff9a3d", 5) + cel(box(-76, -210, 152, 18, 5), DK, DK2, 7) + cel("M-68,-304 C-56,-346 56,-346 68,-304 Z", DK, DK2, 8, -6, -5) + oval(0, -344, 10, 10, GOLD, 5)
    base += crate(-136, -98) + crate(-108, -98, .8, "#8fd96f", "#3d7a3a") + barrel(118, -98) + barrel(144, -98, "#5b8def", "#30509c")
    tint = path("M-150,-30 C-150,-44 -143,-54 -132,-62 H132 C143,-54 150,-44 150,-30 V-22 H-150 Z", "#ffffff") + path(box(-150, 88, 300, 9), "#e4e4e4") + path("M-88,-196 H88 L78,-184 H-78 Z", "#ffffff", 5)
    ring_ = "".join(at(0, 0, path(box(236, -26, 44, 52, 8), W1, 7) + path(box(248, -14, 20, 28, 4), WARM, 4.5), a) for a in range(0, 360, 45))
    turn = path(ring(0, 0, 258), "none", 42) + path(ring(0, 0, 258), "none", 26, "#6f76a0") + path(ring(0, 0, 263), "none", 6, "#a8b0d4") + "".join(at(0, 0, line("M60,0 H240", INK, 15) + line("M60,0 H240", "#6f76a0", 6), a) for a in range(22, 382, 45)) + ring_
    return base, tint, turn


def market():
    base = cel("M-320,120 L-250,196 H-60 L0,250 L70,196 H260 L322,120 Z", DK, DK2, 10, -10, -8, "#aab2d0") + "".join(oval(x, 158, 12, 12, WARM, 5) for x in range(-220, 240, 55))
    base += deck(-336, 336, 96, 26) + truss(-250, 96, -250, -40, 5, 26) + truss(250, 96, 250, -20, 5, 26) + truss(0, 96, 0, -120, 8, 30)
    base += cel(box(-306, 14, 150, 84, 6), "#b5764c", "#6b3f2c", 7) + cel(box(-130, 6, 118, 92, 6), "#8a5fc4", "#4f2f86", 7) + cel(box(20, 14, 130, 84, 6), "#4f8f9c", "#285460", 7) + cel(box(172, 6, 136, 92, 6), "#c9594c", "#7a2a34", 7)
    base += panes(-290, 52, 4, 32, 18, 30) + panes(-114, 44, 3, 32, 18, 36) + panes(36, 52, 3, 34, 20, 30) + panes(190, 46, 3, 36, 20, 34)
    base += awning(130 + 34, -4, 152, 8, "#ffc83b") + awning(12, 4, 146, 8, "#6fd98a") + awning(-314, 4, 166, 9, "#ff6b6b")
    base += deck(-282, -40, -54, 18, False) + deck(40, 290, -44, 18, False)
    base += cel(box(-262, -128, 100, 76, 6), "#d9a05c", "#8a5a34", 7) + panes(-248, -104, 3, 28, 16, 26) + awning(-272, -140, 120, 7, "#5b8def") + cel(box(70, -120, 92, 78, 6), "#6fa86a", "#3a6a4a", 7) + panes(84, -96, 2, 34, 20, 30) + awning(62, -130, 108, 6, "#ff9be0") + cel(box(186, -104, 88, 62, 6), "#9fb0c9", "#55637f", 7) + panes(198, -84, 2, 34, 20, 24)
    base += deck(-120, 120, -146, 18, False) + cel(box(-92, -232, 184, 88, 8), "#e0a45c", "#8f5a34", 8) + panes(-74, -196, 5, 32, 18, 30)
    base += "".join(barrel(x, y, *c) for x, y, c in ((-140, -54, ("#8fd96f", "#3d7a3a")), (-114, -54, ("#e0703f", "#8f3a2c")), (178, -44, ("#ffc83b", "#b8702a")), (-60, 96, ("#5b8def", "#30509c")))) + crate(-68, -54, 1.1) + crate(-10, 96, 1) + crate(162, 96, .9, "#9fb0c9", "#55637f") + crate(-108, -146, .9)
    base += line("M-250,-150 C-190,-200 -140,-220 -92,-226 M92,-226 C150,-220 210,-180 262,-108", INK, 4) + "".join(path(f"M{x},{y} l12,2 l-8,16 Z", c, 3) for x, y, c in ((-222, -172, "#ff6b6b"), (-190, -194, GOLD), (-156, -210, "#6fd98a"), (-122, -222, "#5ce1ff"), (116, -224, "#ff9be0"), (150, -212, GOLD), (184, -190, "#6fd98a"), (218, -160, "#ff6b6b")))
    base += hang(-200, 196, 20) + hang(-120, 196, 34, "#ff9be0") + hang(120, 196, 34, "#9be8ff") + hang(200, 196, 20) + path("M-306,-60 V-90 h-14 l34,-34 l34,34 h-14 v30 Z", "none", 0)
    tint = awning(-108, -246, 216, 9, "#ffffff", "#ffffff", 40).replace("#ffffff", "#ffffff") + path(box(-336, 102, 672, 8), "#ffffff") + "".join(path(f"M{x},196 h26 v26 l-13,-9 l-13,9 Z", "#ffffff", 5) for x in (-170, 146))
    turn = "".join(at(0, 0, line("M0,0 V-92", INK, 12) + line("M0,0 V-92", "#aab2d0", 5), a) for a in range(0, 360, 60)) + path(ring(0, 0, 92), "none", 18) + path(ring(0, 0, 92), "none", 8, GOLD) + "".join(at(92 * math.sin(a), -92 * math.cos(a), cel(ring(0, 0, 21), c, d, 5.5, -3, -4) + oval(0, 3, 10, 9, WARM, 4)) for a, c, d in ((0, "#ff6b6b", "#9c2f4f"), (1.047, "#6fd98a", "#2f8a63"), (2.094, "#5b8def", "#30509c"), (3.1416, "#ffc83b", "#b8702a"), (4.189, "#ff9be0", "#a83f7c"), (5.236, "#8c7bff", "#46338f"))) + oval(0, 0, 15, 15, GOLD, 6)
    return base, tint, turn


def greenhouse():
    base = cel("M-250,96 C-240,180 -120,238 0,242 C120,238 240,180 250,96 Z", "#b97a5c", "#6b3f3c", 10, -14, -12, "#ffd8b0", "".join(line(f"M{x},90 C{x * .9},150 {x * .7},200 {x * .45},244", "#8f5648", 5) for x in (-180, -90, 0, 90, 180)))
    base += "".join(path(d, "none", 16) + path(d, "none", 7, "#7a9a5c") for d in ("M-60,236 C-70,276 -40,290 -52,330", "M0,240 C10,280 -14,300 4,346", "M66,234 C60,270 90,284 78,318")) + "".join(oval(x, y, 9, 6, "#8fd96f", 4) for x, y in ((-46, 292), (8, 318), (80, 290), (-6, 280)))
    # The great dome with trees in it.
    d = "M-214,90 C-236,-110 -110,-236 0,-236 C110,-236 236,-110 214,90 Z"
    plants = path("M-220,96 V40 C-160,10 -110,40 -60,22 C0,4 40,36 100,18 C150,6 190,30 220,30 V96 Z", "#4c9a5c") + at(-96, 40, mush(0, 1.3, "#ff8a5c", "#b84a34")) + at(120, 40, mush(0, 1.1, "#b08aff", "#6a4fc4", "#fff"))
    plants += path("M-8,60 C-2,0 -14,-50 0,-104 C16,-50 6,0 18,60 Z", "#8a5a3c", 6) + "".join(cel(blob(s, r, 9, .14, 1.1, .9, x, y), c, e, 6, -6, -6) for s, r, x, y, c, e in ((1, 52, -46, -92, "#6fd06a", "#38864f"), (2, 50, 52, -96, "#6fd06a", "#38864f"), (3, 58, 4, -142, "#8fe07a", "#4a9a55"))) + "".join(oval(x, y, 8, 8, c, 4) for x, y, c in ((-60, -80, "#ff6b6b"), (-22, -120, "#ffd24a"), (30, -150, "#ff6b6b"), (62, -84, "#ffd24a"), (10, -100, "#ff6b6b")))
    plants += "".join(line(f"M{x},{y} C{x + 4},{y - 24} {x - 4},{y - 36} {x},{y - 50}", "#2f7a4a", 6) + oval(x, y - 54, 11, 11, c, 4.5) + oval(x, y - 54, 4, 4, "#fff2a8") for x, y, c in ((-170, 70, "#ff8fa3"), (-30, 74, "#ffd24a"), (60, 74, "#ff9be0"), (176, 66, "#8fd0ff")))
    base += path(d, "#1f5a5e") + clip(d, path("M-240,96 C-220,-120 -110,-240 0,-240 C-40,-180 -70,-60 -60,96 Z", "#2f7a76") + plants + path("M-214,90 C-236,-110 -110,-236 0,-236 C-110,-190 -170,-60 -160,90 Z", "#d8fff2", 0, more='opacity=".28"')) + path(d, "none", 10)
    base += line("M-110,90 C-124,-60 -70,-190 0,-236 M110,90 C124,-60 70,-190 0,-236 M-206,-30 C-120,-60 120,-60 206,-30", "#e8fff8", 7) + shine("M-176,-20 C-176,-90 -140,-150 -96,-184", 13, .8) + oval(0, -240, 18, 14, GOLD, 7)
    for s in (-1, 1):
        x = s * 270
        q = f"M{x - 62},74 C{x - 66},-8 {x + 66},-8 {x + 62},74 Z"
        base += path(q, "#2f7a5c") + clip(q, "".join(oval(x + a, b, r, r, c, 4) for a, b, r, c in ((-34, 58, 20, "#6fd06a"), (0, 48, 24, "#8fe07a"), (34, 58, 20, "#5fc46a"), (-12, 36, 7, "#ff6b6b"), (20, 44, 7, "#ffd24a")))) + path(q, "none", 8) + shine(f"M{x - 44},44 C{x - 40},22 {x - 24},12 {x - 8},10", 7) + cel(box(x - 74, 72, 148, 26, 8), W1, W2, 7, -4, -5) + hang(x, 98, 26, "#c8ffb0")
    base += panes(-150, 128, 4, 34, 18, 26, color="#c8ffb0") + panes(32, 128, 4, 34, 18, 26, color="#c8ffb0") + cel("M-34,196 V150 C-34,122 34,122 34,150 V196 Z", "#2a2446", "#17132c", 7) + glow(0, 160, 40, "#ffe08a", .8)
    tint = path("M-262,76 H262 V104 C200,114 -200,114 -262,104 Z", "#ffffff", 8) + rivets(row(-236, 92, 236, 92, 12), 4)
    turn = "".join(at(0, 0, cel("M8,-6 C40,-34 92,-30 104,-8 C90,8 40,14 8,6 Z", "#c8f09a", "#6fae5c", 6, -3, -4), a) for a in range(0, 360, 72)) + oval(0, 0, 18, 18, "#ff8fa3", 6)
    return base, tint, turn


def lighthouse():
    base = cel(blob(33, 210, 13, .12, 1.25, .62, 0, 190), "#7f8a86", "#454e5c", 11, -14, -14, "#d6e0d0", "".join(oval(x, y, rx, ry, "#66716f") for x, y, rx, ry in ((-150, 200, 34, 20), (-40, 270, 44, 20), (120, 230, 36, 22), (190, 170, 20, 14))) + path("M-270,150 C-200,110 -120,136 -60,110 C20,90 100,130 170,104 C220,90 260,130 280,150 L280,60 H-280 Z", "#6fae5c"))
    base += pine(-196, 1.0).replace('translate(-196,0)', 'translate(-196,128)') + pine(-164, .8).replace('translate(-164,0)', 'translate(-164,128)') + at(196, 122, mush(0, .7, "#9be564", "#4f9a3a", "#fff"))
    base += cel(box(86, 58, 112, 66, 5), "#fff0d6", "#c9a288", 7, -5, -4) + cel("M74,62 L104,12 H180 L210,62 Z", "#d9594c", "#8f2438", 7, -5, -5) + panes(98, 80, 2, 28, 16, 24) + path("M160,124 V92 C160,80 184,80 184,92 V124 Z", "#7a4a34", 5) + path(box(166, -4, 16, 30, 2), "#8b93ad", 5)
    base += cel("M-74,126 L-48,-190 H48 L74,126 Z", "#fff6e8", "#c4b8d0", 10, -10, -4)
    base += "".join(path(ring(0, y, 13, 15), WARM, 5) for y in (-130, -40, 52)) + path("M-24,126 V84 C-24,58 24,58 24,84 V126 Z", "#7a4a34", 7) + oval(12, 100, 4, 4, GOLD, 3)
    base += cel(box(-80, -212, 160, 24, 6), W1, W2, 8, -4, -5) + "".join(line(f"M{x},-212 V-236", INK, 6) for x in range(-72, 80, 24)) + line("M-76,-238 H76", INK, 9) + line("M-76,-238 H76", "#aab2d0", 3.5)
    base += path("M-44,-212 V-296 H44 V-212 Z", "#fff8d0", 8) + glow(0, -254, 110, "#fff2a8", .95) + oval(0, -254, 24, 28, "#ffffff", 6) + line("M-22,-294 V-214 M22,-294 V-214", INK, 5) + cel("M-62,-292 C-44,-344 44,-344 62,-292 Z", "#d9594c", "#8f2438", 9, -6, -6) + oval(0, -342, 10, 10, GOLD, 5.5)
    base += truss(-280, 150, -340, 40, 4, 18) + "".join(hang(x, y, 24, "#c8ffb0") for x, y in ((-90, 312), (30, 322), (130, 300)))
    k = lambda y: 48 + 26 * (y + 190) / 316
    tint = "".join(path(f"M{-k(y) + 4:.1f},{y} H{k(y) - 4:.1f} L{k(y + 44) - 4:.1f},{y + 44} H{-k(y + 44) + 4:.1f} Z", "#ffffff") + path(f"M{k(y) - 16:.1f},{y} H{k(y) - 4:.1f} L{k(y + 44) - 4:.1f},{y + 44} H{k(y + 44) - 17:.1f} Z", "#a8a0b8") for y in (-104, -14, 74 - 90 + 90)[:2] + (76,))
    turn = cel("M-6,-7 L-58,-20 C-66,-10 -66,10 -58,20 L-6,7 Z M6,-7 L58,-20 C66,-10 66,10 58,20 L6,7 Z", "#d6dff6", "#7a83a8", 6, -2, -3) + oval(0, 0, 13, 13, "#d9594c", 6)
    return base, tint, turn


def mine():
    rock_ = blob(17, 268, 14, .13, 1.12, .86, 0, 40)
    base = cel(rock_, "#8a7f94", "#4d4660", 12, -18, -18, "#d8cce0", "".join(oval(x, y, rx, ry, "#6f667e") for x, y, rx, ry in ((-190, -60, 40, 28), (-60, -140, 34, 20), (170, -80, 38, 26), (210, 90, 34, 28), (-200, 130, 40, 28), (40, 210, 50, 22))) + "".join(at(x, y, path("M-16,10 L-22,-14 L-12,-26 L-4,-12 L0,10 Z M4,10 L0,-24 L10,-42 L20,-22 L16,10 Z", "#74f2d6", 5) + path("M10,-42 L20,-22 L16,10 L10,10 Z", "#2fa89c"), t, k) for x, y, t, k in ((-228, 30, -60, 1.1), (190, 10, 40, 1.2), (-90, 200, 190, 1.1), (120, -140, 20, 1), (-30, -170, -8, .9))))
    for x, y, r in ((-110, 20, 56), (96, 60, 64)):
        base += path(f"M{x - r},{y + r * .7} V{y - r * .1} C{x - r},{y - r * 1.1} {x + r},{y - r * 1.1} {x + r},{y - r * .1} V{y + r * .7} Z", "#1f1830", 9) + glow(x, y + 10, r * 1.1, "#ffa84a", .75) + line(f"M{x - r + 4},{y + r * .68} V{y - r * .1} M{x + r - 4},{y + r * .68} V{y - r * .1}", WOOD, 11) + line(f"M{x - r - 4},{y - r * .5} H{x + r + 4}", INK, 20) + line(f"M{x - r - 2},{y - r * .5} H{x + r + 2}", WOOD, 11) + lamp(x, y - r * .5, 9, WARM, 4.5)
    base += deck(-196, 190, 100, 22) + "".join(line(f"M{x},122 V172", INK, 12) + line(f"M{x},122 V170", WOOD, 5) for x in (-160, -70, 30, 130)) + line("M-160,126 L-70,170 M30,126 L130,170", INK, 8)
    base += at(-20, 100, cel("M-44,-46 H44 L34,-8 H-34 Z", W1, W2, 7, -4, -5) + "".join(oval(x, y, 11, 10, c, 4.5) for x, y, c in ((-24, -50, "#ffc83b"), (0, -56, "#74f2d6"), (22, -50, "#ff8a5c"))) + oval(-20, -4, 10, 10, "#3a3348", 5) + oval(20, -4, 10, 10, "#3a3348", 5))
    base += truss(-250, -120, -90, -210, 7, 24) + truss(250, -96, 100, -210, 7, 24) + cel(box(-120, -226, 240, 34, 7), W1, W2, 8) + cel(box(-90, -290, 104, 66, 6), "#c9a27a", "#7a5240", 7) + panes(-76, -270, 3, 30, 18, 28) + cel("M-104,-286 L-84,-318 H8 L28,-286 Z", "#6a7090", "#3a3d57", 7) + path(box(40, -276, 26, 52, 3), "#8b93ad", 6) + path(box(34, -286, 38, 13, 3), "#e0703f", 5.5)
    base += "".join(hang(x, y, 26) for x, y in ((-190, 214), (-60, 268), (90, 262), (206, 196))) + line("M70,-192 V-60", INK, 7) + line("M70,-192 V-60", "#c9a27a", 2.5)
    tint = path(box(-120, -218, 240, 12), "#ffffff") + path("M-104,-286 L-98,-296 H22 L28,-286 Z", "#ffffff") + "".join(path(f"M{x},-192 h24 v30 l-12,-10 l-12,10 Z", "#ffffff", 5) for x in (-108, 84))
    turn = gear(0, 0, 74, 12, "#e8a24a", "#94582a", 8, .3) + "".join(at(0, 0, path(box(28, -8, 22, 16, 3), "#1f1830", 4), a) for a in range(0, 360, 60))
    return base, tint, turn


def shipyard():
    base = truss(-300, 190, -300, -190, 12, 34) + truss(300, 190, 300, -190, 12, 34) + truss(-300, -200, 300, -200, 18, 34) + deck(-340, 340, 186, 28) + cel("M-300,214 L-240,270 H240 L300,214 Z", DK, DK2, 9, -8, -6)
    base += "".join(cel(box(x - 34, -252, 68, 42, 6), GOLD, GOLD2, 7, -4, -5) + path(box(x - 22, -242, 20, 22, 3), "#9be8ff", 4.5) + oval(x + 18, -230, 7, 7, INK) for x in (-150, 140))
    # A ship that is half ready: ribs on the right, plates on the left.
    d = "M-230,60 C-224,-30 -150,-86 -20,-90 H60 C150,-86 220,-30 236,40 C224,100 150,130 60,134 H-140 C-200,134 -234,110 -230,60 Z"
    base += path(d, "#2a2446") + clip(d, "".join(line(f"M{x},-100 C{x + 20},0 {x + 20},60 {x},140", INK, 16) + line(f"M{x},-100 C{x + 20},0 {x + 20},60 {x},140", "#c9a27a", 7) for x in range(0, 230, 38)) + line("M-20,20 H240", INK, 14) + line("M-20,20 H240", "#c9a27a", 6) + path("M-250,-100 H10 L-10,-60 L20,-20 L-6,20 L26,60 L0,100 L16,150 H-250 Z", "#dfe4f4", 8) + "".join(line(f"M{x},-100 V150", "#a9b0ca", 5) for x in (-180, -110, -44)) + path("M-250,96 H16 V150 H-250 Z", "#a9b0ca")) + path(d, "none", 10)
    base += "".join(oval(x, -8, 19, 19, "#9be8ff", 7) + shine(f"M{x - 10},-12 C{x - 8},-18 {x - 4},-20 {x},-21", 4) for x in (-176, -116, -56)) + rivets(row(-206, 70, -20, 70, 8), 4) + path("M-240,20 h-40 v66 h40 Z", W1, 8) + path("M-280,20 l-22,-12 v90 l22,-12 Z", "#ff9a4a", 7)
    base += "".join(line(f"M{x},-200 V{y}", INK, 7) + line(f"M{x},-200 V{y}", "#aab2d0", 2.6) for x, y in ((-150, -96), (140, -84))) + path("M126,-84 H154 L146,-66 H134 Z", GOLD, 5) + path(box(112, -66, 56, 26, 3), "#dfe4f4", 6)
    base += truss(-60, 186, -60, 134, 2, 40) + truss(110, 186, 110, 130, 2, 40) + barrel(-250, 186) + barrel(-222, 186, "#5b8def", "#30509c") + crate(210, 186, 1.2) + crate(248, 186, 1) + crate(228, 150, .9, "#8fd96f", "#3d7a3a")
    base += cel(box(-338, 60, 74, 74, 6), "#c9594c", "#7a2a34", 7) + panes(-326, 80, 2, 28, 16, 28) + cel(box(264, 40, 78, 94, 6), "#6a7090", "#3a3d57", 7) + panes(276, 60, 2, 30, 18, 28, 2, 36)
    base += "".join(hang(x, 268, 24 + (k % 2) * 14) for k, x in enumerate((-200, -100, 0, 100, 200))) + "".join(lamp(s * 300, -226, 10, "#ff6b6b", 5) for s in (-1, 1))
    tint = clip(d, path("M-250,-100 H8 L-10,-60 L4,-34 H-250 Z", "#ffffff") + "".join(line(f"M{x},-100 V-34", "#c4c4c4", 5) for x in (-180, -110, -44))) + path(box(-340, 191, 680, 8), "#ffffff") + path("M-222,-60 C-190,-80 -150,-92 -110,-96", "none", 0)
    turn = gear(0, 0, 56, 10, "#c9d0e2", "#6a7296", 7, .34)
    return base, tint, turn


def make(out):
    p = Page(out, "stations", "-380 -370 760 740", 0.41)
    q = Page(out, "station_turn", "-300 -300 600 600", 0.41)
    for k, f in enumerate((dock, market, greenhouse, lighthouse, mine, shipyard)):
        base, tint, turn = f()
        p.add(f"st{k}", base, "0,0")
        p.add(f"st{k}_tint", tint, "0,0")
        q.add(f"st{k}_turn", turn, "0,0")
    p.save()
    q.save()
