"""The painted paper behind the shadows. Each act has a far sheet and a near one with holes. Both repeat after 1,200 units."""
import math
import random

from pen import Sheet, at, box, bumps, crescent, dot, flower, line, oval, path, poly, smooth, star

WIDE, HIGH = 1200, 660


def layer(d, tone, rim, deep, up=5):
    """One sheet of paper: a soft shadow above it, a pale edge, and its tone."""
    return (path(d, deep, more=f'opacity=".10" transform="translate(-4 {-up * 2.2})"') + path(d, deep, more=f'opacity=".16" transform="translate(-2 {-up})"')
            + path(d, rim) + path(d, tone, more='transform="translate(1.5 4)"'))


def twice(f):
    """Draw things at the edges again on the other side, so that the picture repeats."""
    return "".join(at(k * WIDE, 0, f) for k in (-1, 0, 1))


def hills(y, high, n, seed, wild=.4):
    dice = random.Random(seed)
    p = [(i * WIDE / n, y - high * dice.uniform(-wild, 1)) for i in range(n)]
    pts = [(x + k * WIDE, v) for k in (-1, 0, 1) for x, v in p] + [(2 * WIDE, p[0][1])]
    return smooth(pts, False) + f"V{HIGH + 40} H{-WIDE} Z"


# ------------------------------------------------------------------------------------------------ 1: the nursery
def nursery():
    far = path(box(0, 0, WIDE, HIGH), "#ffe6b0")
    dice = random.Random(4)
    for i in range(12):
        far += path(box(i * 100, 0, 50, HIGH), "#ffdf9f")
    for i in range(12):
        for k in range(6):
            x, y = i * 100 + (50 if k % 2 else 0) + 25, 50 + k * 100
            far += path([star(x, y, 13), crescent(x, y, 11), flower(x, y, 13)][(i + k) % 3], "#ffd284")
    # A window with a night sky that glows, and pictures in frames.
    def window(x):
        d = f"M{x - 110},430 V190 C{x - 110},70 {x + 110},70 {x + 110},190 V430 Z"
        e = f"M{x - 92},412 V192 C{x - 92},94 {x + 92},94 {x + 92},192 V412 Z"
        s = layer(d, "#f8bd73", "#fff0c8", "#9a5a20") + path(e, "#ffedb4") + path(oval(x + 26, 190, 36), "#fff9dc") + path(crescent(x - 40, 160, 0.1), "#fff")
        s += path(f"M{x - 92},412 V330 C{x - 50},300 {x - 20},350 {x + 20},326 C{x + 50},308 {x + 70},330 {x + 92},318 V412 Z", "#f7cf86")
        s += "".join(path(star(x + a, b, 7), "#f8bd73") for a, b in ((-60, 170), (-34, 220), (-64, 262), (56, 262), (4, 250)))
        return s + path(f"M{x - 5},90 h10 v322 h-10 Z M{x - 92},244 h184 v10 h-184 Z", "#f8bd73") + layer(box(x - 128, 424, 256, 20, 6), "#f8bd73", "#fff0c8", "#9a5a20")
    far += window(300)
    def frame(x, y, w, h, inner):
        return line(f"M{x},{y - 46} L{x - w * .3},{y} M{x},{y - 46} L{x + w * .3},{y}", "#e8b468", 3) + layer(box(x - w / 2, y, w, h, 8), "#f6b86e", "#fff0c8", "#9a5a20") + path(box(x - w / 2 + 12, y + 12, w - 24, h - 24, 4), "#fff2c4") + at(x, y + h / 2, inner)
    far += frame(640, 150, 130, 110, path(oval(0, 8, 24), "#f5c47c") + path(oval(-18, -14, 10), "#f5c47c") + path(oval(18, -14, 10), "#f5c47c"))
    far += frame(820, 210, 100, 130, path("M-6,40 V-10 C-34,-10 -20,-44 0,-34 C20,-44 34,-10 6,-10 V40 Z", "#f5c47c"))
    far += frame(1010, 130, 150, 120, path("M-50,20 h100 l-18,24 h-64 Z M-4,14 V-36 L40,10 Z", "#f5c47c"))
    # Toy houses and a castle of blocks stand on the shelf.
    near, r, m, d = "", "#ffd9a0", "#f0a05c", "#7a3a14"
    def house(x, w, h, roof, k):
        s = layer(box(x, 540 - h, w, h + 160, 3), m, r, d)
        s += layer({0: f"M{x - 14},{540 - h} L{x + w / 2},{540 - h - roof} L{x + w + 14},{540 - h} Z", 1: f"M{x - 6},{540 - h} C{x},{540 - h - roof * 1.3} {x + w},{540 - h - roof * 1.3} {x + w + 6},{540 - h} Z",
                    2: f"M{x - 8},{540 - h} V{540 - h - 34} h{(w + 16) / 5} v16 h{(w + 16) / 5} v-16 h{(w + 16) / 5} v16 h{(w + 16) / 5} v-16 h{(w + 16) / 5} V{540 - h} Z"}[k], "#e88a4c", r, d)
        for j in range(int(h // 62)):
            for i in range(max(1, int(w // 52))):
                n = max(1, int(w // 52))
                wx, wy = x + w * (i + .5) / n, 540 - h + 34 + j * 60
                s += path(f"M{wx - 11},{wy + 16} V{wy - 6} C{wx - 11},{wy - 20} {wx + 11},{wy - 20} {wx + 11},{wy - 6} V{wy + 16} Z", "#ffedb8")
        return s
    near += twice(house(30, 96, 150, 60, 0) + house(150, 70, 230, 80, 1) + house(236, 120, 110, 0, 2) + house(470, 80, 130, 70, 0) + house(560, 110, 190, 60, 2) + house(690, 74, 120, 64, 1) + house(930, 90, 210, 76, 0) + house(1034, 130, 130, 60, 2))
    near += twice(at(410, 500, layer(oval(0, 0, 40), "#f0a05c", r, d) + path(star(0, 4, 20), "#ffedb8")) + at(850, 480, layer("M-60,60 L0,-60 L60,60 Z", "#f0a05c", r, d) + path(flower(0, 24, 20), "#ffedb8")))
    near += layer(f"M-20,548 H{WIDE + 20} V{HIGH + 20} H-20 Z", "#e08a4a", r, d) + "".join(path(star(40 + i * 80, 585, 12), "#f6b46c") for i in range(15))
    flags = ""
    for i in range(12):
        x = i * 100
        flags += path(f"M{x},{34 + 18 * math.sin(i * math.pi / 3):.0f} h64 l-32,52 Z", ("#f2a860", "#f8c47c", "#e88a4c")[i % 3], "#ffe2b0", 3)
    return far, near + twice(line("M0,34 " + " ".join(f"Q{i * 100 + 50},{34 + 18 * math.sin((i + .5) * math.pi / 3) + 6:.0f} {(i + 1) * 100},{34 + 18 * math.sin((i + 1) * math.pi / 3):.0f}" for i in range(12)), "#d07a3c", 4) + flags)


# ------------------------------------------------------------------------------------------------ 2: the forest
def tree(x, y, w, h, tone, rim, deep, seed, cut=None):
    dice = random.Random(seed)
    trunk = f"M{x - w * .10},{HIGH + 20} C{x - w * .08},{y + h * .5} {x - w * .05},{y + h * .3} {x - w * .05},{y} H{x + w * .05} C{x + w * .05},{y + h * .3} {x + w * .08},{y + h * .5} {x + w * .12},{HIGH + 20} Z"
    crown = bumps(x, y, w * .42, h * .30, 11, .34, seed, seed)
    s = layer(trunk, tone, rim, deep) + layer(crown, tone, rim, deep)
    if cut:
        for _ in range(9):
            a, r = dice.uniform(0, 6.28), dice.uniform(.2, .85)
            cx, cy = x + math.cos(a) * r * w * .38, y + math.sin(a) * r * h * .26
            t = dice.uniform(-60, 60)
            s += at(round(cx, 1), round(cy, 1), path("M-16,0 Q0,-9 16,0 Q0,9 -16,0 Z", cut), round(t))
    return s


def forest():
    far = path(box(0, 0, WIDE, HIGH), "#f4efae")
    far += path(oval(760, 210, 240), "#f9f6c4") + path(oval(760, 210, 160), "#fdfbd8")
    far += twice("".join(tree(x, y, w, h, "#e2e58e", "#fbfacb", "#6a7a20", i + 3) for i, (x, y, w, h) in enumerate(((60, 250, 230, 380), (250, 190, 260, 420), (430, 280, 200, 340), (1000, 210, 260, 400), (1140, 300, 190, 300), (620, 330, 170, 280), (880, 340, 180, 280)))))
    far += layer(hills(480, 60, 7, 3), "#d3dc78", "#f6f8bc", "#5a6a18")
    near, t, r, d = "", "#a8c85e", "#e8f2a6", "#2a4a10"
    near += twice("".join(tree(x, y, w, h, t, r, d, i + 20, "#d8e88a") for i, (x, y, w, h) in enumerate(((120, 120, 330, 470), (520, 60, 300, 520), (860, 140, 280, 440), (1090, 70, 300, 500)))))
    near += layer(hills(560, 46, 9, 8), "#8fb84c", r, d)
    dice = random.Random(9)
    for i in range(15):
        x, h = i * 80 + dice.uniform(-20, 20), dice.uniform(60, 120)
        s = ""
        for k in range(-3, 4):
            s += path(f"M0,0 Q{k * 10},{-h * .7:.0f} {k * 19},{-h * (1 - abs(k) * .16):.0f} Q{k * 14 + 6},{-h * .5:.0f} 7,0 Z", "#7fa93f", r, 1.6)
        near += twice(at(round(x), 612, s))
    return far, near


# ------------------------------------------------------------------------------------------------ 3: the sea
def waves(y, high, n, tone, rim, deep, phase=0):
    """A strip of paper with round waves on its upper edge."""
    w = WIDE / n
    d = f"M{-WIDE},{HIGH + 30} V{y} "
    for i in range(3 * n):
        x = -WIDE + i * w + phase
        d += f"C{x + w * .25:.1f},{y + high * .5:.1f} {x + w * .55:.1f},{y + high * .4:.1f} {x + w * .72:.1f},{y - high * .5:.1f} C{x + w * .80:.1f},{y - high:.1f} {x + w * .98:.1f},{y - high * .8:.1f} {x + w:.1f},{y:.1f} "
    return layer(d + f"V{HIGH + 30} Z", tone, rim, deep)


def sea():
    far = path(box(0, 0, WIDE, HIGH), "#ffe3bd")
    far += path(oval(820, 300, 210), "#ffeccb") + path(oval(820, 300, 150), "#fff3d9") + path(oval(820, 300, 96), "#fffbea")
    far += "".join(path(poly([(820 + math.cos(a - .05) * 226, 300 + math.sin(a - .05) * 226), (820 + math.cos(a) * 290, 300 + math.sin(a) * 290), (820 + math.cos(a + .05) * 226, 300 + math.sin(a + .05) * 226)]), "#ffeccb") for a in [i * math.pi / 9 for i in range(18)])
    def cloud(x, y, w, h, s):
        return layer(bumps(x, y, w, h, 9, .4, s, s), "#ffd3ac", "#fff2dc", "#a05a3a")
    far += twice(cloud(180, 130, 110, 30, 2) + cloud(520, 210, 80, 24, 5) + cloud(1080, 110, 100, 28, 7))
    far += "".join(line(f"M{x},{y} q10,-14 20,0 q10,-14 20,0", "#e8a47c", 4) for x, y in ((380, 110), (440, 140), (640, 90), (1000, 200)))
    far += waves(420, 26, 12, "#bfe3cf", "#f4fbe8", "#3a6a70") + waves(470, 30, 10, "#9ed6c8", "#eefaea", "#2a5a68", 40)
    near, t, r, d = "", "#6fc0bd", "#e6f8ec", "#0e4058"
    # A lighthouse on its rock.
    lh = layer("M150,560 C170,470 230,440 300,450 C380,440 420,500 440,560 Z", "#6aa8a8", r, d) + layer("M258,452 L272,250 H328 L342,452 Z", "#f5a88a", r, d) + path("M269,300 H331 L334,342 H266 Z M263,384 H337 L340,426 H260 Z", "#fff1dc")
    lh += layer(box(262, 238, 76, 14, 4), "#e07a6a", r, d) + layer(box(278, 196, 44, 44, 4), "#fff6c8", r, d) + layer("M268,198 L300,164 L332,198 Z", "#e07a6a", r, d)
    ship = layer("M-90,30 H90 L66,74 H-64 Z", "#5aa8b0", r, d) + layer("M-6,24 V-96 C40,-70 60,-20 58,18 Z", "#fff1dc", "#ffffff", d) + layer("M-16,24 V-74 C-50,-50 -66,-14 -62,18 Z", "#f5b89a", r, d)
    near += twice(lh + at(760, 440, ship, -4))
    near += waves(520, 32, 10, t, r, d, 20) + waves(566, 32, 8, "#54aab4", r, d, 70) + waves(612, 30, 10, "#3f94a6", r, d, 0)
    return far, near


# ------------------------------------------------------------------------------------------------ 4: the castle
def castle():
    far = path(box(0, 0, WIDE, HIGH), "#ecdcf6")
    dice = random.Random(2)
    far += path(oval(420, 230, 260), "#f3e7fa") + path(oval(420, 230, 170), "#f9f1fd")
    far += "".join(path(star(dice.uniform(20, 1180), dice.uniform(20, 380), dice.uniform(5, 11), 4, .35), "#fffafe") for _ in range(46))
    def tower(x, w, y, tone, rim, deep, roof, lit, cone=True):
        s = layer(box(x - w / 2, y, w, HIGH - y + 20, 2), tone, rim, deep)
        top = f"M{x - w * .68},{y + 8} L{x},{y - w * 1.25} L{x + w * .68},{y + 8} Z" if cone else "M" + " ".join(f"{x - w * .62 + i * w * 1.24 / 7:.1f},{y + (0 if i % 2 == 0 else 0)} V{y - (30 if i % 2 == 0 else 14)} H{x - w * .62 + (i + 1) * w * 1.24 / 7:.1f}" + (" L" if i < 6 else "") for i in range(7)) + f" V{y + 20} H{x - w * .62:.1f} Z"
        s += layer(top, roof, rim, deep)
        if cone:
            s += line(f"M{x},{y - w * 1.25} v-26", rim, 4) + path(f"M{x},{y - w * 1.25 - 28:.0f} h26 l-8,8 l8,8 h-26 Z", roof)
        for j in range(int((560 - y) // 90)):
            wy = y + 60 + j * 90
            s += path(f"M{x - w * .13},{wy + 22} V{wy - 6} C{x - w * .13},{wy - 24} {x + w * .13},{wy - 24} {x + w * .13},{wy - 6} V{wy + 22} Z", lit)
        return s
    far += twice("".join(tower(x, w, y, "#dcc4ee", "#faf2ff", "#5a3a80", "#d0b0e6", "#f9f0ff", c) for x, w, y, c in ((90, 90, 330, True), (190, 130, 400, False), (300, 70, 280, True), (640, 110, 350, True), (760, 150, 420, False), (900, 80, 260, True), (1050, 130, 380, False))))
    near, t, r, d = "", "#b795dc", "#efe0fb", "#2e1858"
    near += twice("".join(tower(x, w, y, t, r, d, "#a47ed0", "#f6e6ff", c) for x, w, y, c in ((60, 120, 250, True), (470, 150, 220, True), (640, 100, 360, False), (1000, 140, 170, True), (1130, 90, 400, False))))
    wall = "M" + " ".join(f"{-20 + i * 40},{470 if i % 2 == 0 else 490} H{-20 + (i + 1) * 40} V{490 if i % 2 == 0 else 470}" + (" L" if i < 31 else "") for i in range(32)) + f" V{HIGH + 20} H-20 Z"
    near += layer(wall, "#a583cf", r, d)
    for i in range(6):
        for j in range(5):
            near += path(box(i * 200 + (j % 2) * 100 + 14, 508 + j * 30, 66, 18, 4), "#b795dc")
    near += twice("".join(path(f"M{x - 34},{HIGH} V560 C{x - 34},510 {x + 34},510 {x + 34},560 V{HIGH} Z", "#8e69ba", r, 5) for x in (300, 860)))
    return far, near


def sheets():
    out = []
    for n, f in enumerate((nursery, forest, sea, castle)):
        far, near = f()
        for name, body in (("far", far), ("near", near)):
            s = Sheet(f"{name}{n + 1}", (0, 0, WIDE, HIGH), 0.5)
            s.part(f"{name}{n + 1}", body, (0, 0))
            out.append(s)
    return out
