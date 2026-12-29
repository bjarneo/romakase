"""The eight looks of the small ship, its pilots, and the mother ship: a holiday bus of the stars."""
import math

from pen import INK, Sheet, at, blob, box, curls, dot, ell, line, path, poly, rope, shine, star_

HULL = "M-78,2 C-76,-12 -44,-21 0,-21 C44,-21 76,-12 78,2 C76,14 46,27 0,27 C-46,27 -76,14 -78,2 Z"


def lamps(colors, y=6, r=5.5, bend=9, n=5, wide=56):
    out = ""
    for i in range(n):
        x = -wide + 2 * wide * i / (n - 1)
        k = 1 - (x / 78) ** 2
        c = colors[i % len(colors)]
        out += dot(x, y + bend * k * .6, r, r, c, INK, 3) + dot(x - 1.5, y + bend * k * .6 - 1.8, 1.6)
    return out


def hulls(s):
    base = s.toon("M-24,16 L24,16 L30,31 C18,38 -18,38 -30,31 Z", "#5b5f8e", path("M-40,23 H40 V44 H-40 Z", "#fffbd0"), 4.5, rim=0, shade=.1)
    # 0: the classic one
    s.part("ship0", base + s.toon(HULL, "#cfd6f4", path("M-90,-1 C-50,16 50,16 90,-1 L90,10 C50,28 -50,28 -90,10 Z", "#ff6f61") + shine(-46, -8, 18, 4, -10, .8)) + lamps(["#ffe14a"], 5))
    # 1: a cow
    ear = s.toon("M-66,-10 C-78,-22 -96,-22 -102,-12 C-96,-2 -80,2 -66,0 Z", "#4a3346", path("M-72,-7 C-80,-14 -90,-15 -94,-11 C-90,-6 -80,-3 -72,-4 Z", "#ffa9b4"))
    ear2 = f'<g transform="scale(-1 1)">{ear}</g>'
    spots = path("M-60,-22 C-50,-6 -30,-4 -26,-22 Z", "#4a3346") + path("M14,-6 C22,-16 44,-14 46,-2 C46,10 26,14 18,8 C12,4 12,0 14,-6 Z", "#4a3346") + path("M-52,30 C-48,10 -30,8 -24,18 C-22,26 -30,34 -52,34 Z", "#4a3346")
    s.part("ship1", ear + ear2 + s.toon("M-24,16 L24,16 L28,30 C18,39 -18,39 -28,30 Z", "#ffa9b4", path("M-40,26 H40 V44 H-40 Z", "#fffbd0"), rim=0, shade=.1) + s.toon(HULL, "#fff6ea", spots) + lamps(["#ff8fb0"], 5, n=4, wide=48))
    # 2: a doughnut
    ice = "M-73,0 C-70,-13 -42,-21 0,-21 C42,-21 70,-13 73,0 C70,8 62,3 56,8 C50,15 42,6 34,11 C26,17 18,8 8,12 C-2,17 -10,8 -20,12 C-30,17 -36,6 -46,10 C-54,14 -62,4 -73,0 Z"
    bits = "".join(line(f"M{x},{y} l{dx},{dy}", c, 4) for x, y, dx, dy, c in ((-52, -4, 6, 3, "#fff"), (-34, -10, 6, -3, "#ffe14a"), (-24, 0, 5, 4, "#7ae0ff"), (-8, 3, 6, 0, "#fff"), (10, 0, 5, -4, "#ffe14a"), (26, -8, 6, 3, "#7ae0ff"), (30, 3, 6, -2, "#fff"), (48, -4, 5, 4, "#9cff6a"), (56, 2, 3, -4, "#ffe14a")))
    s.part("ship2", base + s.toon(HULL, "#e2a05a", path("M-90,14 C-50,30 50,30 90,14 L90,40 L-90,40 Z", "#c07c3c")) + s.toon(ice, "#ff7ab8", bits, 3.4))
    # 3: a pumpkin
    ribs = "".join(line(d, "#c9560f", 4) for d in ("M-40,-24 C-56,-8 -54,14 -36,28", "M-14,-26 C-22,-8 -22,16 -12,32", "M14,-26 C22,-8 22,16 12,32", "M40,-24 C56,-8 54,14 36,28"))
    s.part("ship3", s.toon("M52,-14 C62,-30 80,-34 92,-28 C90,-14 74,-6 58,-6 Z", "#6cc24a", line("M58,-10 C68,-16 78,-22 88,-26", "#3f8a30", 3), 4) + s.toon("M-24,18 L24,18 L28,31 C18,39 -18,39 -28,31 Z", "#4f8a34", path("M-40,26 H40 V44 H-40 Z", "#fffbd0"), rim=0, shade=.1) + s.toon("M-78,3 C-80,-10 -62,-20 -44,-19 C-32,-25 -12,-25 0,-21 C12,-25 32,-25 44,-19 C62,-20 80,-10 78,3 C78,18 60,26 44,25 C30,30 12,30 0,27 C-12,30 -30,30 -44,25 C-60,26 -78,18 -78,3 Z", "#ff8f2b", ribs) + lamps(["#fff06a"], 1, 4.6, 6, 4, 52))
    # 4: a burger
    seeds = "".join(dot(x, y, 3.2, 2.2, "#fff0c0") for x, y in ((-52, -6), (-36, -13), (-44, -1), (36, -13), (50, -6), (42, 0), (-14, -2), (14, -2)))
    s.part("ship4", s.toon("M-62,14 L62,14 C60,30 40,37 0,37 C-40,37 -60,30 -62,14 Z", "#e09a4a", path("M-30,32 H30 V46 H-30 Z", "#fffbd0")) + s.toon("M-78,12 C-70,20 -62,10 -54,18 C-46,25 -38,14 -30,20 C-20,27 -12,16 0,21 C12,27 20,16 30,20 C38,25 46,14 54,18 C62,22 70,18 78,12 L74,4 L-74,4 Z", "#7bd64a", "", 4)
           + s.toon("M-70,2 L70,2 L70,10 L34,10 L20,20 L8,10 L-70,10 Z", "#ffd34a", "", 3.6) + s.toon("M-76,4 C-74,-12 -44,-22 0,-22 C44,-22 74,-12 76,4 C60,9 -60,9 -76,4 Z", "#e8a350", seeds))
    # 5: a ladybird
    wing = s.toon("M20,-18 C40,-48 78,-52 94,-36 C92,-18 64,-8 34,-10 Z", "#d8ecff", line("M34,-16 C52,-28 70,-34 86,-34", "#8fb4e0", 3), 4)
    dots = dot(-44, 0, 10, 8, "#2b1a2c") + dot(-16, 10, 9, 8, "#2b1a2c") + dot(18, 10, 9, 8, "#2b1a2c") + dot(46, 0, 10, 8, "#2b1a2c") + dot(-22, -12, 6, 4, "#2b1a2c") + dot(24, -12, 6, 4, "#2b1a2c") + line("M0,-24 V34", "#2b1a2c", 4)
    s.part("ship5", wing + f'<g transform="scale(-1 1)">{wing}</g>' + s.toon("M-24,16 L24,16 L28,30 C18,39 -18,39 -28,30 Z", "#3a2a44", path("M-40,26 H40 V44 H-40 Z", "#fffbd0"), rim=0, shade=.1) + s.toon(HULL, "#ff4d4d", dots))
    # 6: a cup of tea on its saucer
    handle = line("M52,-12 C84,-22 92,14 48,14", INK, 17) + line("M52,-12 C84,-22 92,14 48,14", "#8af0e0", 8)
    s.part("ship6", handle + s.toon("M-82,22 C-60,40 60,40 82,22 C60,16 -60,16 -82,22 Z", "#fff6ea", path("M-26,28 H26 V46 H-26 Z", "#fffbd0") + line("M-70,26 C-40,34 40,34 70,26", "#ff8fb0", 3.4)) + s.toon("M-60,-20 L60,-20 C62,6 44,27 0,27 C-44,27 -62,6 -60,-20 Z", "#8af0e0", path("M-70,-10 H70 V0 H-70 Z", "#fff6ea") + "".join(at(x, 11, path("M0,5 C-9,0 -8,-7 -3,-7 C-1,-7 0,-5 0,-4 C0,-5 1,-7 3,-7 C8,-7 9,0 0,5 Z", "#ff6f9c"), 0, .9) for x in (-34, -11, 11, 34))))
    # 7: gold, with many small mirrors
    grid = ""
    for r in range(5):
        for q in range(-7, 8):
            k = (q * 7 + r * 5) % 4
            y0, y1 = -21 + r * 10, -21 + (r + 1) * 10
            grid += path(f"M{q * 12 - 5},{y0 + 1} H{q * 12 + 5} V{y1 - 1} H{q * 12 - 5} Z", ("#fff3a8", "#ffd34a", "#ffb52e", "#ffe37a")[k])
    s.part("ship7", s.toon("M-24,16 L24,16 L30,31 C18,38 -18,38 -30,31 Z", "#b06a1c", path("M-40,24 H40 V44 H-40 Z", "#fffbd0"), rim=0, shade=.1) + s.toon(HULL, "#c98a1e", grid) + s.toon(star_(-56, -6, 9, 4, .3), "#fff", "", 0, 0, 0) + s.toon(star_(40, 10, 8, 4, .3), "#fff", "", 0, 0, 0))


def pilots(s):
    s.part("dome_back", s.toon("M-37,0 C-40,-40 -22,-56 0,-56 C22,-56 40,-40 37,0 C20,7 -20,7 -37,0 Z", "#2b3f8c", path("M-50,-14 H50 V20 H-50 Z", "#22306e"), rim=0, shade=0))
    s.part("dome_front", path("M-37,0 C-40,-40 -22,-56 0,-56 C22,-56 40,-40 37,0 C20,7 -20,7 -37,0 Z", "#9ff0ff", more='opacity=".20"') + path("M-29,-10 C-31,-34 -20,-47 -8,-50 C-17,-42 -22,-28 -20,-10 Z", "#fff", more='opacity=".62"') + dot(22, -34, 4, 7, "#fff", more='opacity=".6" transform="rotate(-20 22 -34)"') + line("M-37,0 C-40,-40 -22,-56 0,-56 C22,-56 40,-40 37,0", INK, 4.5) + line("M-35,1 C-20,7 20,7 35,1", "#fff", 2.4, 'opacity=".5"'))
    for i, (a, b, c) in enumerate((("#ff8a5c", "#e05a3c", "#ffe14a"), ("#b98cff", "#8a58dc", "#7af0c8"))):
        head = "M-25,-14 C-26,-32 -14,-41 0,-41 C14,-41 26,-32 25,-14 C24,0 14,6 0,6 C-14,6 -24,0 -25,-14 Z"
        s.part(f"pilot{i}_head", s.toon(head, a, dot(-12, -34, 4, 3, b) + dot(14, -31, 3, 2.4, b) + dot(4, -37, 2.6, 2, b)), (0, 0))
        s.part(f"pilot{i}_horn", rope("M0,0 C-1,-6 1,-9 2,-13", a, 3.4, 3.2) + s.toon(star_(3, -18, 7.6), c, "", 3, rim=.7, shade=0))
        s.part(f"pilot{i}_hand", s.toon(ell(0, 0, 6.6, 6), a, "", 3.6))


def mother(s):
    # The body of the bus. The windows are at x = -246, -164 and so on, and y = 66.
    hull = "M-352,96 C-344,34 -236,4 -128,-4 L128,-4 C236,4 344,34 352,96 C350,136 222,176 0,176 C-222,176 -350,136 -352,96 Z"
    band = path("M-370,104 C-240,150 240,150 370,104 L370,128 C240,176 -240,176 -370,128 Z", "#ffb03a") + path("M-370,124 C-240,170 240,170 370,124 L370,200 L-370,200 Z", "#5a3a9c")
    seams = "".join(line(f"M{x * .86},0 C{x},40 {x * 1.06},80 {x * 1.02},130", "#6a48b4", 4) for x in (-206, -124, -42, 42, 124, 206))
    lights = ""
    for i in range(13):
        x = -312 + 52 * i
        y = 120 + 27 * math.sqrt(max(0, 1 - (x / 352) ** 2))
        lights += dot(x, y, 8.5, 8.5, "#7a3d1a") + dot(x, y, 6, 6, "#ffdc6a")
    under = s.toon("M-120,158 L120,158 L96,206 C60,218 -60,218 -96,206 Z", "#4a3488", path("M-130,190 H130 V230 H-130 Z", "#fff6b0") + line("M-60,158 L-50,200 M0,158 V206 M60,158 L50,200", "#35246a", 5), 6)
    # Luggage on the roof, for a long trip.
    bags = s.toon(box(-246, -44, 76, 54, 9), "#e0573f", line("M-246,-20 H-170", "#a8362a", 6) + path("M-224,-44 h8 v60 h-8 Z M-198,-44 h8 v60 h-8 Z", "#ffcf6a"), 5.5) + line("M-220,-46 C-220,-58 -196,-58 -196,-46", INK, 6)
    bags += s.toon(box(-300, -10, 66, 42, 8), "#3fa7b8", path("M-300,6 h70 v8 h-70 Z", "#fff0c8"), 5.5)
    ring = s.toon(ell(222, -26, 36, 36), "#fff", "".join(path(f"M222,-26 L{222 + 60 * math.cos(a):.1f},{-26 + 60 * math.sin(a):.1f} L{222 + 60 * math.cos(a + .52):.1f},{-26 + 60 * math.sin(a + .52):.1f} Z", "#ff5a6e") for a in [k * math.pi / 3 for k in range(6)]), 5.5) + s.toon(ell(222, -26, 14, 14), "#6a48b4", "", 5.5, rim=0)
    board = s.toon("M282,-92 C296,-96 304,-80 306,-50 L308,28 L276,28 L274,-50 C274,-76 274,-88 282,-92 Z", "#7af0c8", path("M286,-100 h9 v140 h-9 Z", "#fff"), 5.5)
    dish = rope("M-318,40 L-338,-22", "#b9a6e8", 7, 5) + s.toon("M-372,-54 C-352,-60 -316,-40 -308,-12 C-330,-4 -372,-22 -372,-54 Z", "#e6dcff", "", 5.5) + rope("M-340,-34 L-322,-62", "#b9a6e8", 4, 4) + s.toon(ell(-320, -66, 8, 8), "#ff5a6e", "", 4.5)
    glass = "".join(dot(x, 66 - (x / 90) ** 2 * -1.6, 36, 36, "#ffe9a0") + path(f"M{x - 36},{66 + (x / 90) ** 2 * 1.6 + 8} a36,30 0 0 0 72,0 Z", "#ffc65a") for x in range(-246, 247, 82))
    s.part("mother", dish + bags + board + ring + under + s.toon(hull, "#8b63dc", band + seams + shine(-190, 26, 60, 9, -12, .35), 6.5, dx=3, dy=4.5, sx=-6, sy=-16) + lights + glass, (0, 0))
    s.part("frame", line("M-36,0 a36,36 0 1 0 72,0 a36,36 0 1 0 -72,0", INK, 17) + line("M-36,0 a36,36 0 1 0 72,0 a36,36 0 1 0 -72,0", "#d9ccff", 8) + path("M-25,-8 C-24,-20 -14,-26 -6,-27 C-14,-20 -18,-14 -18,-4 Z", "#fff", more='opacity=".7"'))
    # The hatch: a wide funnel with stripes.
    s.part("hatch_back", s.toon("M-128,0 C-124,-26 124,-26 128,0 C124,26 -124,26 -128,0 Z", "#3a2470", path("M-90,2 C-80,-12 80,-12 90,2 C80,18 -80,18 -90,2 Z", "#fff6b0"), 6, rim=0, shade=0))
    stripes = "".join(path(f"M{-140 + 40 * i},0 L{-120 + 40 * i},0 L{(-120 + 40 * i) * .72},60 L{(-140 + 40 * i) * .72},60 Z", "#ffe9b0") for i in range(0, 8))
    s.part("hatch_front", s.toon("M-128,0 C-116,28 116,28 128,0 L128,10 C120,34 100,40 92,64 C60,76 -60,76 -92,64 C-100,40 -120,34 -128,10 Z", "#ff7a3c", stripes + "", 6))
    s.part("chute", s.toon("M-56,0 C-56,-48 -30,-66 0,-66 C30,-66 56,-48 56,0 C48,-9 34,-9 28,0 C20,-9 8,-9 0,0 C-8,-9 -20,-9 -28,0 C-34,-9 -48,-9 -56,0 Z", "#ff6a7c", path("M-28,4 C-30,-30 -14,-66 0,-70 C14,-66 30,-30 28,4 L0,4 Z", "#fff4e4")) + line("M-54,2 L-6,64 M-27,2 L-2,64 M27,2 L2,64 M54,2 L6,64", INK, 3), (0, 64))


def sheets():
    a = Sheet("ships", (-120, -80, 240, 140))
    hulls(a)
    pilots(a)
    b = Sheet("mother", (-400, -130, 800, 380), 0.75)
    mother(b)
    return [a, b]
