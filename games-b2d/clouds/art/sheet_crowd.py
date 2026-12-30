"""The small things that come in thousands: grass, flowers, drops, butterflies. One part is a grid of 8 by 10 cells of 32 units,
because g.many needs cells of one size. A cell with grass stands on its lower edge. Grey things get their colour in the game."""
import math
import random
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).parent))
from pen import INK, Sheet, at, blob, dot, ell, leaf, line, path, shine, star_  # noqa: E402

CELL, WIDE, HIGH = 32, 8, 10
W, D = "#ffffff", "#b9b9b9"
LINE = 1.7


def cell(n, body):
    # The inner picture cuts what goes over the edge of its cell.
    return f'<svg x="{n % WIDE * CELL}" y="{n // WIDE * CELL}" width="{CELL}" height="{CELL - 1.5}" viewBox="0 0 {CELL} {CELL - 1.5}">{body}</svg>'


def tuft(seed, tall, wide, n, thick):
    """Blades from one root: the back ones are darker."""
    dice = random.Random(seed)
    out = ""
    for back in (True, False):
        for i in range(n):
            k = (i + .5) / n * 2 - 1 + dice.uniform(-.15, .15)
            h = tall * (1 - .35 * k * k) * dice.uniform(.8, 1.05) * (1 if back else .82)
            x0, x1 = 16 + k * wide * .3, 16 + k * wide + dice.uniform(-1, 1)
            t = thick * dice.uniform(.85, 1.15)
            mx = x0 + (x1 - x0) * .3
            tone = dice.choice(("#a6a6a6", "#b8b8b8")) if back else dice.choice((W, "#ececec", "#dcdcdc"))
            out += path(f"M{x0 - t:.1f},31.5 Q{mx - t:.1f},{31.5 - h * .6:.1f} {x1:.1f},{31.5 - h:.1f} Q{mx + t:.1f},{31.5 - h * .5:.1f} {x0 + t:.1f},31.5 Z", tone)
    return out


def bloom(petals, n, r, inner, heart, turn=0.0, wide=.62, second=None, hr=2.6, y=10.5, stem="#3f8a3c", leafy=True):
    """A flower on a stem: round petals around a heart."""
    out = line(f"M16,31.5 Q14.6,22 16,{y}", INK, 4.2) + line(f"M16,31 Q14.6,22 16,{y}", stem, 1.9)
    if leafy:
        out += path(leaf(15.2, 27, -35, 8, 3), stem, INK, 1.2) + path(leaf(15.2, 25, 215, 7.4, 2.8), stem, INK, 1.2)
    d = ""
    for i in range(n):
        a = turn + 2 * math.pi * i / n
        cx, cy = 16 + math.cos(a) * r * inner, y + math.sin(a) * r * inner
        d += ell(cx, cy, r * wide * .62, r * wide * .62)
    out += path(d, petals, INK, 2 * LINE) + path(d, petals)
    if second:
        for i in range(n):
            a = turn + 2 * math.pi * i / n
            out += dot(16 + math.cos(a) * r * inner * .8, y + math.sin(a) * r * inner * .8, r * .2, fill=second)
    return out + dot(16, y, hr, fill=heart, stroke=INK, w=1.3)


def cup(c, low, y=10, stem="#3f8a3c", kind=0):
    """A flower that opens to the top: tulips and bells."""
    out = line(f"M16,31.5 V{y}", INK, 4.2) + line(f"M16,31 V{y}", stem, 1.9)
    out += path(leaf(16, 30, -58, 12, 4), stem, INK, 1.3) + path(leaf(16, 30, 236, 11, 4), stem, INK, 1.3)
    if kind == 0:
        d = f"M9.6,{y - 5} L12.8,{y - 2.6} L16,{y - 7} L19.2,{y - 2.6} L22.4,{y - 5} C23.6,{y + 4} 20.4,{y + 7} 16,{y + 7} C11.6,{y + 7} 8.4,{y + 4} 9.6,{y - 5} Z"
    else:
        d = f"M16,{y - 7} C21,{y - 6} 21.4,{y} 23.4,{y + 5} L20,{y + 4} L16,{y + 7} L12,{y + 4} L8.6,{y + 5} C10.6,{y} 11,{y - 6} 16,{y - 7} Z"
    return out + path(d, c, INK, 2 * LINE) + path(d, c) + path(f"M10,{y + 1.6} C12,{y + 6.4} 20,{y + 6.4} 22,{y + 1.6} C20.8,{y + 6} 18.6,{y + 6.4} 16,{y + 6.4} C13.4,{y + 6.4} 11.2,{y + 6} 10,{y + 1.6} Z", low) + shine(13, y - .5, 1.1, 2.4, 0, .75)


def spike(c, c2, stem="#3f8a3c"):
    """Many small bells on one stem."""
    out = line("M16,31.5 V6", INK, 4) + line("M16,31 V6", stem, 1.8) + path(leaf(16, 30, -52, 9, 3), stem, INK, 1.2) + path(leaf(16, 30, 232, 9, 3), stem, INK, 1.2)
    d = "".join(ell(16 + (2.9 if i % 2 else -2.9) * (.5 + i * .13), 5 + i * 2.9, 2.2 + i * .22) for i in range(6))
    return out + path(d, c, INK, 2 * 1.5) + path(d, c) + "".join(dot(15 + (2.9 if i % 2 else -2.9) * (.5 + i * .13), 4.4 + i * 2.9, 1.1, fill=c2) for i in range(6))


def ball(c, c2, stem="#3f8a3c"):
    """A round head of many stars."""
    out = line("M16,31.5 Q17,22 16,11", INK, 4.2) + line("M16,31 Q17,22 16,11", stem, 1.9) + path(leaf(16.4, 28, -40, 9, 3), stem, INK, 1.2)
    out += path(star_(16, 10, 9.5, 12, .8), c, INK, 2 * LINE)
    dice = random.Random(4)
    return out + "".join(dot(16 + dice.uniform(-5.5, 5.5), 10 + dice.uniform(-5.5, 5.5), 1.25, fill=c2) for _ in range(14))


def lamp(c, c2, glow):
    """A flower of the moon: a drop with light in it."""
    out = line("M16,31.5 C11,24 21,18 16,10", INK, 4.2) + line("M16,31 C11,24 21,18 16,10", "#5fd0c0", 1.9)
    d = "M16,1.5 C22,7 24,11 21.6,15 C19.4,18.2 12.6,18.2 10.4,15 C8,11 10,7 16,1.5 Z"
    return out + path(d, c, INK, 2 * LINE) + path(d, c) + dot(16, 12, 4.4, 4.6, c2) + dot(16, 12.6, 2.2, 2.4, glow)


def sheets():
    s = Sheet("crowd", (0, 0, CELL * WIDE, CELL * HIGH), 1.0)
    c = [""] * (WIDE * HIGH)
    for i in range(8):
        c[i] = tuft(i + 1, 21 + i % 3 * 2, 11.5, 6, 1.9)
        c[8 + i] = tuft(i + 31, 28.5, 9 + i % 2 * 3, 4 + i % 2, 1.7)
    # Three flowers for each land.
    c[16] = bloom("#ffffff", 9, 9, .72, "#ffc93b", wide=.5)
    c[17] = bloom("#ff5f57", 5, 8.6, .55, "#3a2036", -1.57, .82, "#d93a3f", 2.9)
    c[18] = bloom("#6f8dff", 7, 8, .66, "#2f3f9c", .3, .55, "#a9bcff", 2.5)
    c[19] = bloom("#ff9d2e", 8, 9, .7, "#7a3a1c", wide=.52, second="#ffd23b", hr=3.2, stem="#7f8f2c")
    c[20] = bloom("#ff5e8a", 5, 8.6, .6, "#ffd23b", -1.57, .75, "#c9305f", stem="#7f8f2c")
    c[21] = spike("#ffd94a", "#fff3b0", "#7f8f2c")
    c[22] = cup("#ff4f6d", "#c92c50")
    c[23] = cup("#ffc531", "#e8912a")
    c[24] = cup("#b57bff", "#7f4ed6")
    c[25] = bloom("#ff6fc4", 6, 9.4, .64, "#fff09a", 0, .66, "#d63f9a", 3, stem="#2f8f6a")
    c[26] = bloom("#ff8a4c", 10, 9, .7, "#fff0a8", 0, .42, None, 3.4, stem="#2f8f6a")
    c[27] = bloom("#4fd6e8", 5, 8.4, .6, "#fff6c9", -1.57, .76, "#1fa3c2", stem="#2f8f6a")
    c[28] = bloom("#fdfbff", 7, 9, .7, "#e9d27a", .2, .46, "#cfd6ea", 3.6)
    c[29] = cup("#4a6cf0", "#2c43b8", kind=0)
    c[30] = ball("#d98cff", "#f6dcff")
    c[31] = bloom("#ff4a5e", 5, 10, .6, "#ffe14a", -1.57, .84, "#ffd0b8", 2.6, stem="#1f8a4c")
    c[32] = bloom("#ffe04a", 5, 9.6, .58, "#ff7a3c", 0, .82, "#ffab2e", 2.8, stem="#1f8a4c")
    c[33] = bloom("#ff8fd0", 5, 9.2, .58, "#fff3a0", .4, .84, "#ffffff", 2.8, stem="#1f8a4c")
    c[34] = bloom("#ff7043", 11, 9, .74, "#5a2a1c", 0, .4, "#ffb03a", 3.8)
    c[35] = spike("#8f7bff", "#d8ceff")
    c[36] = ball("#ff86a8", "#ffe0ea")
    c[37] = lamp("#8ff5e4", "#dffff8", "#ffffff")
    c[38] = lamp("#c9a4ff", "#f0e2ff", "#ffffff")
    c[39] = lamp("#ffc2e6", "#fff0fa", "#ffffff")
    # Small things of the ground.
    c[40] = path("M5,31 C3,24 9,19 16,20 C24,19 29,24 27,31 Z", "#d8d8d8", INK, 2) + path("M6,30 C6,26 10,22 15,22 C12,24 10,27 10,30 Z", "#ffffff")
    c[41] = path("M9,31 C8,26 12,24 16,24 C21,24 24,27 23,31 Z", "#cfcfcf", INK, 2)
    c[42] = line("M16,31 L14,14 M15,24 L21,16 M15,22 L9,15", "#a8703a", 2.2) + line("M16,31 L14,14", "#8a5527", 1)
    c[43] = line("M13,31 L9,18 M15,31 L17,12 M18,31 L24,19", "#c99550", 2.2)
    c[44] = path("M11,31 C12,24 12,22 13,19 L19,19 C20,22 20,24 21,31 Z", "#fff1dc", INK, 2) + path("M5,20 C5,10 27,10 27,20 C22,22.4 10,22.4 5,20 Z", "#ff5b52", INK, 2.2) + dot(12, 15.4, 1.9) + dot(19.4, 14.6, 1.6) + dot(16.6, 18.8, 1.3)
    c[45] = "".join(path(ell(16 + x, 24 + y, 4.2), "#ffffff", INK, 2) for x, y in ((-4, 0), (4, 0), (0, -5.6))) + "".join(dot(16 + x, 24 + y, 4.2, fill="#ffffff") for x, y in ((-4, 0), (4, 0), (0, -5.6)))
    c[46] = path("M1,31 C2,24 8,24 10,22 C14,17 22,19 23,24 C28,24 31,28 31,31 Z", "#ffffff") + path("M3,31 C8,27 24,27 30,31 Z", "#cfe0f4")
    c[47] = path(leaf(16, 31, -90, 26, 9), "#ffffff", INK, 2) + line("M16,29 V12", "#bdbdbd", 1.6)
    # What flies and falls.
    c[48] = path("M16,3 C20.5,12 23,16 23,20.6 A7,7 0 0 1 9,20.6 C9,16 11.5,12 16,3 Z", "#6fc3ff", "#2f62b8", 2.6) + shine(13.2, 19, 1.6, 3.6, 12, .9)
    c[49] = line("M16,5 V27 M6.5,10.5 L25.5,21.5 M25.5,10.5 L6.5,21.5", "#7fb0e8", 5) + line("M16,5 V27 M6.5,10.5 L25.5,21.5 M25.5,10.5 L6.5,21.5", "#ffffff", 2.6)
    c[50] = '<ellipse cx="16" cy="16" rx="13" ry="7" fill="none" stroke="#fff" stroke-width="2.4"/>'
    c[51] = path("M16,2 C17,12 20,15 30,16 C20,17 17,20 16,30 C15,20 12,17 2,16 C12,15 15,12 16,2 Z", "#fff")
    c[52] = path("M8,20 C6,10 18,5 25,9 C27,18 17,26 8,20 Z", "#fff") + path("M8,20 C14,18 20,14 25,9 C24,17 16,24 8,20 Z", "#d4d4d4")
    c[53] = path(blob([(4, 18), (9, 9), (18, 7), (27, 13), (27, 22), (17, 26), (8, 25)]), "#fff")
    c[54] = dot(16, 16, 5, fill="#fff")
    c[55] = path("M12,25 V8 L25,5 V22", "none", "#fff", 3.4) + dot(8.6, 25, 4.6, 3.6, "#fff") + dot(21.6, 22, 4.6, 3.6, "#fff")
    wing = lambda k: "".join(at(16, 16, path("M0,1 C5,-13 15,-13 15,-5 C15,1 7,2 0,1 Z", "#ffffff", INK, 2) + path("M0,1 C8,1 12,5 10,10 C7,13 1,8 0,1 Z", "#d8d8d8", INK, 2) + dot(9.6, -5.4, 2.2, fill="#8a8a8a"), 0, m * k, 1) for m in (1, -1))
    c[56] = wing(1) + line("M16,11 V23", INK, 3.4) + line("M16,12 L13,7 M16,12 L19,7", INK, 1.3)
    c[57] = wing(.45) + line("M16,11 V23", INK, 3.4) + line("M16,12 L13,7 M16,12 L19,7", INK, 1.3)
    c[58] = path(ell(12, 9, 5, 6.4), "#eaf8ff", INK, 1.5) + path(ell(19, 9, 5, 6.4), "#eaf8ff", INK, 1.5) + path(ell(16, 18, 9.6, 7), "#ffd23b", INK, 2.4) + line("M13,12.4 V23.6 M18.4,12.4 V23.6", INK, 2.8) + dot(22.6, 17, 1.3, 1.6, INK)
    c[59] = path("M3,9 C9,8 13,12 16,17 C19,12 23,8 29,9 C24,11 20,16 17,21 H15 C12,16 8,11 3,9 Z", "#ffffff", INK, 1.8)
    c[60] = path("M3,20 C8,14 13,14 16,16 C19,14 24,14 29,20 C24,18 20,19 17,21 H15 C12,19 8,18 3,20 Z", "#ffffff", INK, 1.8)
    c[61] = path("M16,28 C2,18 3,6 10,6 C14,6 16,10 16,11 C16,10 18,6 22,6 C29,6 30,18 16,28 Z", "#ff6b86", INK, 2.6) + shine(9.8, 11.4, 2, 3.2, 30, .8)
    c[62] = path(star_(16, 17, 13, 5, .52), "#ffd23b", INK, 2.8) + path(star_(16, 16.4, 7.6, 5, .52), "#fff0a0")
    c[63] = path(leaf(4, 26, -42, 30, 10), "#ffffff", INK, 1.8) + line("M7,23 L22,10", "#bdbdbd", 1.5)
    c[64] = '<circle cx="16" cy="16" r="12.5" fill="#fff" fill-opacity=".22" stroke="#fff" stroke-width="2"/>' + shine(11.4, 10.6, 2.4, 4, 40, .95)
    c[65] = line("M3,16 H29", "#fff", 3.4)
    c[66] = line("M16,30 V15", "#e8e8e8", 1.4) + "".join(line(f"M16,15 L{16 + 11 * math.cos(a):.1f},{13 + 10 * math.sin(a):.1f}", "#fff", 1.2) + dot(16 + 11 * math.cos(a), 13 + 10 * math.sin(a), 1.5) for a in [math.pi + i * math.pi / 7 for i in range(8)])
    c[67] = path("M7,7 H25 V11 L14,22 H25 V27 H7 V23 L18,12 H7 Z", "#ffffff", INK, 2.6)
    c[68] = dot(16, 16, 13, fill="#fff")
    c[69] = path("M9,10 L23,7 L25,20 L10,24 Z", "#ffffff")
    c[70] = path("M16,2 L20,12 L16,30 L12,12 Z", "#ffffff")
    c[71] = path("M5,31 C6,18 10,14 12,6 C14,14 14,18 15,24 C16,16 18,12 21,9 C20,17 22,22 26,31 Z", "#ffffff") + path("M12,31 C12,24 15,24 16,31 Z", "#c4c4c4")
    for i in range(8):
        # Moss with small caps for the moon and the roofs.
        c[72 + i] = "".join(dot(6 + k * 5 + (i * 7 + k * 3) % 4 - 1.5, 27 - (i * 5 + k * 7) % 6, 4.6 - (k + i) % 3 * .6, 4.8, ("#ffffff", "#d2d2d2", "#ececec")[(k + i) % 3]) for k in range(5))
    # These two dots are almost clear. They keep the size of the grid when the picture is cut.
    edge = '<rect x="0" y="0" width="1" height="1" fill="#fff" fill-opacity=".012"/>'
    s.part("crowd", "".join(cell(i, b) for i, b in enumerate(c)) + edge + at(CELL * WIDE - 1, CELL * HIGH - 1, edge), (0, 0))
    return [s]


if __name__ == "__main__":
    for q in sheets():
        q.save(Path(sys.argv[1]))
