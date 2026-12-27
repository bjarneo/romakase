"""What makes a planet. The code wraps the patches around a ball and gives them a colour, so they are white and gray.
The features stand on the ball, with the foot at 0, 0, and they keep their own colours. Two patches and four features belong to each land."""
from space_kit import *
from space_raider import skull, spike, splash, chain, BONE, BONE2, BLOOD

D1, D2, D3 = "#d2d2d2", "#a4a4a4", "#737373"


def rnd(seed):
    return random.Random(seed)


def lit(d, face="#ffffff", edge=D3, dx=-3, dy=-5):
    """A flat piece of land with a dark edge below."""
    return path(d, edge) + clip(d, path(d, face, 0, more=f'transform="translate({dx},{dy})"'))


def scatter(seed, n, r, least):
    d, out = rnd(seed), []
    for _ in range(4000):
        a, f = d.uniform(0, math.tau), math.sqrt(d.random()) * r
        x, y = f * math.cos(a), f * math.sin(a)
        if all(math.hypot(x - q[0], y - q[1]) > least for q in out):
            out.append((x, y))
        if len(out) >= n:
            break
    return out


def cells(points, r, gap):
    """The cell of each point: the half planes that are nearer to it than to the others, inside a circle."""
    out = []
    for i, (x, y) in enumerate(points):
        poly_ = [(r * math.cos(a / 28 * math.tau), r * math.sin(a / 28 * math.tau)) for a in range(28)]
        for j, (u, v) in enumerate(points):
            if i == j:
                continue
            nx, ny = u - x, v - y
            l = math.hypot(nx, ny)
            nx, ny = nx / l, ny / l
            m = (x + u) / 2 * nx + (y + v) / 2 * ny - gap
            new = []
            for k in range(len(poly_)):
                p, q = poly_[k - 1], poly_[k]
                a, b = p[0] * nx + p[1] * ny - m, q[0] * nx + q[1] * ny - m
                if (a <= 0) != (b <= 0):
                    f = a / (a - b)
                    new.append((p[0] + (q[0] - p[0]) * f, p[1] + (q[1] - p[1]) * f))
                if b <= 0:
                    new.append(q)
            poly_ = new
            if len(poly_) < 3:
                break
        if len(poly_) >= 3:
            out.append(poly_)
    return out


def hill(x, y, r):
    return path(f"M{x - r:.1f},{y:.1f} C{x - r * .8:.1f},{y - r * 1.05:.1f} {x + r * .8:.1f},{y - r * 1.05:.1f} {x + r:.1f},{y:.1f} C{x + r * .5:.1f},{y + r * .28:.1f} {x - r * .5:.1f},{y + r * .28:.1f} {x - r:.1f},{y:.1f} Z", D2) + path(f"M{x - r * .9:.1f},{y - r * .1:.1f} C{x - r * .75:.1f},{y - r:.1f} {x + r * .5:.1f},{y - r:.1f} {x + r * .55:.1f},{y - r * .2:.1f} C{x + r * .2:.1f},{y + r * .1:.1f} {x - r * .5:.1f},{y + r * .1:.1f} {x - r * .9:.1f},{y - r * .1:.1f} Z", "#ffffff")


def patches():
    P = {}
    # 0 Moss: soft land with hills and rings of mushrooms.
    a = blob(21, 84, 11, .2)
    P["0a"] = lit(a, D1, D3) + clip(a, path(blob(23, 58, 9, .25, 1, 1, -8, -10), "#ececec") + "".join(hill(x, y, r) for x, y, r in ((-40, -26, 17), (-14, -44, 13), (30, -30, 19), (44, 14, 14), (-46, 24, 14), (6, 48, 17))) + "".join(oval(round(2 + 19 * math.cos(k / 9 * math.tau), 1), round(6 + 15 * math.sin(k / 9 * math.tau), 1), 4.6, 4.2, "#ffffff", 0) + oval(round(3 + 19 * math.cos(k / 9 * math.tau), 1), round(9.5 + 15 * math.sin(k / 9 * math.tau), 1), 4, 2, D3) for k in range(9)))
    P["0b"] = "".join(lit(blob(s, r, 8, .2, 1.1, .9, x, y), D1, D3, -2, -4) for s, r, x, y in ((1, 40, -40, -26), (2, 34, 38, -34), (3, 40, 16, 40), (4, 16, -46, 46), (5, 12, 78, 10))) + "".join(oval(x, y, 7, 6.5, "#ffffff") + oval(x + 1.5, y + 2.4, 5, 3.6, D2) for x, y in scatter(5, 26, 66, 14))
    # 1 Fire: black plates, and the fire shows between them.
    pts = scatter(31, 13, 92, 34)
    pl = cells(pts, 96, 3.4)
    d = rnd(2)
    P["1a"] = "".join(lit(poly(c), d.choice(("#ffffff", "#dedede", "#c8c8c8")), D3, -2.5, -4) + "".join(oval(round(x + d.uniform(-9, 9), 1), round(y + d.uniform(-9, 9), 1), round(d.uniform(2.5, 6), 1), round(d.uniform(2, 4.4), 1), D2) for _ in range(2)) for c, (x, y) in zip(pl, pts))
    river = "M-86,-20 C-60,-34 -46,0 -20,-8 C4,-16 2,-52 30,-50 C54,-48 60,-70 74,-62 M-20,-8 C-14,20 14,14 20,38 C26,60 54,54 70,40 M-20,-8 C-40,16 -30,44 -52,64 M20,38 C10,58 14,74 2,88"
    P["1b"] = line(river, "#8a8a8a", 17) + line(river, "#d8d8d8", 9.5) + line(river, "#ffffff", 4.5) + "".join(oval(x, y, r, r * .85, "#d8d8d8") + oval(x, y, r * .6, r * .5, "#ffffff") for x, y, r in ((-20, -8, 14), (20, 38, 11), (30, -50, 9)))
    # 2 Ice: floes.
    pts = scatter(12, 11, 88, 38)
    P["2a"] = "".join(lit(poly(c), "#ffffff" if i % 3 else "#e4e4e4", "#9a9a9a", -2.5, -4.5) + line(f"M{x - 12:.0f},{y + 4:.0f} l10,-7 l9,3 l8,-6", D1, 2.6) for i, (c, (x, y)) in enumerate(zip(cells(pts, 92, 4.2), pts)))
    P["2b"] = "".join(line(f"M{-80 + k * 6},{-50 + k * 24} C-40,{-80 + k * 25} -10,{-26 + k * 24} 26,{-50 + k * 25} C50,{-64 + k * 24} 64,{-40 + k * 23} {78 - k * 5},{-48 + k * 23}", c, w) for k, (c, w) in enumerate((("#ffffff", 9), ("#ffffff", 14), (D1, 8), ("#ffffff", 12), (D1, 7)))) + "".join(path(star(x, y, 8, 2.5, 6), "#ffffff") for x, y in ((-50, -66, ), (40, -4), (-20, 26), (56, 60)))
    # 3 Sand: long waves.
    sand = ""
    for k in range(10):
        y = -82 + k * 18
        w = math.sqrt(max(0, 96 ** 2 - y * y)) * .94
        d_ = f"M{-w:.0f},{y} C{-w * .5:.0f},{y - 16} {-w * .2:.0f},{y + 12} {w * .12:.0f},{y - 3} C{w * .4:.0f},{y - 15} {w * .7:.0f},{y + 7} {w:.0f},{y - 4} C{w * .7:.0f},{y + 15} {w * .4:.0f},{y - 1} {w * .12:.0f},{y + 8} C{-w * .2:.0f},{y + 23} {-w * .5:.0f},{y - 3} {-w:.0f},{y} Z"
        sand += path(d_, "#ffffff" if k % 2 else D1) + line(f"M{-w * .9:.0f},{y + 2} C{-w * .5:.0f},{y - 3} {-w * .2:.0f},{y + 22} {w * .12:.0f},{y + 8} C{w * .4:.0f},{y - 1} {w * .7:.0f},{y + 15} {w * .94:.0f},{y - 2}", D2, 2.4)
    P["3a"] = sand
    P["3b"] = "".join(path(f"M{x - r},{y} C{x - r * .7},{y - r * .9} {x + r * .5},{y - r} {x + r},{y - r * .1} C{x + r * .5},{y - r * .35} {x + r * .1},{y - r * .2} {x},{y + r * .35} C{x - r * .3},{y + r * .1} {x - r * .7},{y + r * .1} {x - r},{y} Z", "#ffffff") + path(f"M{x + r},{y - r * .1} C{x + r * .5},{y - r * .35} {x + r * .1},{y - r * .2} {x},{y + r * .35} C{x + r * .4},{y + r * .3} {x + r * .8},{y + r * .2} {x + r},{y - r * .1} Z", D2) for x, y, r in ((-42, -34, 34), (30, -50, 28), (46, 10, 36), (-28, 28, 30), (18, 62, 28), (-70, 14, 16)))
    # 4 Night: dark woods, and rings of light.
    a = blob(44, 82, 12, .22)
    P["4a"] = lit(a, D1, D3) + clip(a, "".join(oval(round(x, 1), round(y, 1), 11, 10, D2) + oval(round(x - 1.5, 1), round(y - 2.5, 1), 8.6, 7, "#ffffff" if i % 4 == 0 else D1) for i, (x, y) in enumerate(scatter(8, 40, 78, 15))))
    P["4b"] = "".join(glow(round(x, 1), round(y, 1), r * 2.6, "#ffffff", .5) + oval(round(x, 1), round(y, 1), r, r, "#ffffff") + (path(ring(round(x, 1), round(y, 1), r * 1.9), "none", 2, "#ffffff", 'opacity=".6"') if r > 5 else "") for (x, y), r in zip(scatter(9, 19, 82, 27), [7, 3, 4.5, 6, 2.5, 5.5, 3.5, 8, 3, 4, 6, 2.5, 5, 3.4, 7, 3, 4.4, 5, 3]))
    # 5 Nest: cells.
    hexes = ""
    d = rnd(6)
    for j in range(-5, 6):
        for i in range(-5, 6):
            x, y = (i + (j % 2) * .5) * 21.5, j * 18.6
            if math.hypot(x, y) < 84 + d.uniform(-9, 7):
                hexes += path(ngon(x, y, 11.4, 6, math.pi / 6), D3) + path(ngon(x - .6, y - 1.4, 9.2, 6, math.pi / 6), d.choice(("#ffffff", D1, D1, D2))) + (oval(round(x - 2, 1), round(y - 3, 1), 3, 2.2, "#ffffff") if d.random() < .4 else "")
    P["5a"] = hexes
    a = blob(51, 80, 10, .26)
    P["5b"] = lit(a, "#ffffff", D3) + clip(a, "".join(oval(x, y, r, r * .86, D3) + oval(x + 1.5, y + 2.5, r * .78, r * .62, "#4a4a4a") for x, y, r in ((-34, -30, 17), (20, -40, 13), (42, 8, 18), (-8, 12, 14), (-46, 30, 12), (14, 50, 16), (-14, -62, 9))) + "".join(line(d_, D2, 4) for d_ in ("M-70,-4 C-50,8 -30,2 -20,24", "M60,-40 C44,-24 24,-20 6,-14", "M-30,60 C-20,48 -10,40 0,30")))
    # 6 Glass: broken planes that shine.
    pts = scatter(61, 12, 90, 34)
    d = rnd(3)
    g_ = ""
    for c, (x, y) in zip(cells(pts, 94, 1.2), pts):
        x, y = x + d.uniform(-5, 5), y + d.uniform(-5, 5)
        for k in range(len(c)):
            p0, p1 = c[k - 1], c[k]
            a = math.atan2((p0[1] + p1[1]) / 2 - y, (p0[0] + p1[0]) / 2 - x)
            v = .62 + .38 * math.cos(a + 2.3)
            v = int(110 + 145 * v)
            g_ += path(poly([(x, y), p0, p1]), f"#{v:02x}{v:02x}{v:02x}", .8, f"#{v:02x}{v:02x}{v:02x}")
        g_ += path(poly(c), "none", 2.2, "#ffffff", 'opacity=".7"')
    P["6a"] = g_
    P["6b"] = "".join(at(x, y, path("M-9,0 L0,-30 L9,0 L0,8 Z", D1) + path("M0,-30 L9,0 L0,8 Z", D3) + line("M-9,0 L0,-30 L0,8", "#ffffff", 2), t, k) for x, y, t, k in ((-46, -20, -20, 1.2), (-34, -14, 20, .9), (30, -40, 10, 1.1), (44, -34, 40, .8), (20, 26, -14, 1.4), (38, 34, 24, 1), (-30, 50, -30, 1), (-14, 56, 16, .8), (62, 14, 10, .7), (-66, 30, 0, .7)))
    # 7 City: plates, streets and lights.
    d = rnd(17)
    streets, lights = path(ring(0, 0, 90), D3), ""
    for j in range(-4, 5):
        for i in range(-4, 5):
            x, y = i * 21, j * 21
            if math.hypot(x, y) > 80:
                continue
            w, h = d.choice((17, 17, 17, 38)), 17
            v = d.choice(("#ffffff", D1, "#e6e6e6", D2))
            streets += path(box(x - 8.5, y - 8.5, min(w, 88 - x), h, 2), v) + (path(box(x - 4, y - 4, 8, 7, 1), D3) if d.random() < .4 else "") + (path(ring(x, y, 5), "none", 2.2, D3) if d.random() < .25 else "")
            if d.random() < .7:
                lights += "".join(oval(x + a, y + b, 1.9, 1.9, "#ffffff") for a, b in ((-5, -5), (0, -5), (5, -5), (-5, 0), (5, 1), (-5, 5), (1, 5), (5, 5)) if d.random() < .6)
    streets += path(ring(0, 0, 90), "none", 5, D2)
    P["7a"] = clip(ring(0, 0, 92), streets)
    P["7b"] = "".join(line(f"M{-86 * math.cos(math.asin(min(1, abs(y) / 86))):.0f},{y} H{86 * math.cos(math.asin(min(1, abs(y) / 86))):.0f}", "#ffffff", 2.4, 'opacity=".55"') for y in (-52.5, 10.5, 52.5)) + "".join(line(f"M{x},{-86 * math.cos(math.asin(min(1, abs(x) / 86))):.0f} V{86 * math.cos(math.asin(min(1, abs(x) / 86))):.0f}", "#ffffff", 2.4, 'opacity=".55"') for x in (-31.5, 31.5)) + glow(31.5, 10.5, 40, "#ffffff", .7) + glow(-31.5, -52.5, 30, "#ffffff", .6) + lights
    # 8 Reef: rings of sand with a warm lagoon.
    def atoll(s, r, x, y):
        out = blob(s, r, 10, .13, 1.15, .95, x, y)
        mid = blob(s + 1, r * .56, 9, .16, 1.15, .9, x + 2, y + 2)
        foam = path(blob(s, r * 1.2, 10, .13, 1.15, .95, x, y), D2, 0, more='opacity=".5"')
        return foam + path(out, "#ffffff") + clip(out, path(out, D1, 0, more=f'transform="translate(0,{r * .16:.1f})"')) + path(mid, D3) + path(blob(s + 1, r * .4, 9, .16, 1.15, .9, x + 3, y + 4), D2)
    P["8a"] = atoll(1, 40, -36, -28) + atoll(4, 28, 44, -38) + atoll(7, 36, 22, 40) + atoll(9, 15, -52, 42) + atoll(12, 11, 76, 8)
    d = rnd(5)
    P["8b"] = "".join(at(round(x, 1), round(y, 1), "".join(oval(round(7 * math.cos(k * 1.26), 1), round(6 * math.sin(k * 1.26), 1), 4.4, 4.4, d.choice(("#ffffff", D1))) for k in range(5)) + oval(0, 0, 3, 3, D2), d.uniform(0, 90), d.uniform(.6, 1.4)) for x, y in scatter(14, 17, 80, 28)) + "".join(line(f"M{x},{y} q8,-6 16,0 q8,6 16,0", "#ffffff", 2.6, 'opacity=".7"') for x, y in ((-60, -6), (10, -60), (36, 14), (-40, 70), (-8, 8)))
    # 9 Sky: islands with high edges over the clouds.
    def isle(s, r, x, y):
        out = blob(s, r, 9, .2, 1.2, .74, x, y)
        low = blob(s, r, 9, .2, 1.2, .74, x, y + r * .3)
        return path(low, "#5e5e5e") + clip(low, "".join(line(f"M{x + k * r * .28:.0f},{y} v{r * 1.4:.0f}", D3, 3) for k in range(-4, 5))) + path(out, D1) + clip(out, path(out, "#ffffff", 0, more='transform="translate(-3,-5)"') + "".join(oval(round(x + a * r, 1), round(y + b * r, 1), r * .15, r * .13, D2) + oval(round(x + a * r - 1, 1), round(y + b * r - 2, 1), r * .12, r * .1, D1) for a, b in ((-.5, -.2), (-.2, .1), (.3, -.25), (.55, .1), (.05, -.35), (.2, .3))))
    P["9a"] = isle(3, 40, -34, -34) + isle(6, 30, 46, -22) + isle(9, 38, 6, 34) + isle(12, 14, -66, 28) + isle(15, 12, 66, 48)
    P["9b"] = "".join(path(f"M{-w},{y} C{-w * .6:.0f},{y - 13} {-w * .1:.0f},{y + 9} {w * .3:.0f},{y - 5} C{w * .6:.0f},{y - 14} {w * .8:.0f},{y - 4} {w},{y + 2} C{w * .7:.0f},{y + 13} {w * .3:.0f},{y + 7} 0,{y + 11} C{-w * .4:.0f},{y + 15} {-w * .8:.0f},{y + 9} {-w},{y} Z", "#ffffff", 0, more=f'opacity="{o}"') for y, w, o in ((-64, 56, .8), (-36, 84, .95), (-4, 92, .7), (26, 86, .95), (56, 66, .8)))
    # 10 Scrap: plates of all kinds.
    d = rnd(27)
    pts = scatter(27, 13, 88, 33)
    P["10a"] = "".join(lit(poly(c), d.choice(("#ffffff", D1, "#bdbdbd", "#e8e8e8")), "#5a5a5a", -2, -3.5) + "".join(oval(round(q[0] * .8 + x * .2, 1), round(q[1] * .8 + y * .2, 1), 2, 2, D3) for q in c[::max(1, len(c) // 5)]) + (line(f"M{x - 9:.0f},{y - 5:.0f} h18 m-18,6 h18 m-18,6 h18", D3, 3) if d.random() < .4 else "") for c, (x, y) in zip(cells(pts, 94, 1.6), pts))
    pipe = "M-80,-30 H-30 V-60 H20 V-20 H76 M-60,40 H-20 V10 H30 V54 H70 M-20,40 V80"
    P["10b"] = line(pipe, "#5a5a5a", 15) + line(pipe, D1, 9) + line(pipe, "#ffffff", 3) + "".join(path(box(x - 10, y - 10, 20, 20, 4), D2, 3, "#5a5a5a") + oval(x, y, 5, 5, "#ffffff") for x, y in ((-30, -30), (20, -20), (-20, 40), (30, 54)))
    # 11 Swamp: pools with a light edge, and mud.
    def pool(s, r, x, y):
        out = blob(s, r, 9, .2, 1.25, .8, x, y)
        return path(out, "#ffffff") + clip(out, path(out, "#5c5c5c", 0, more='transform="translate(2.5,4)"') + "".join(oval(round(x + a * r, 1), round(y + b * r, 1), round(k * r, 1), round(k * r * .7, 1), "#8c8c8c") + oval(round(x + a * r - k * r * .3, 1), round(y + b * r - k * r * .3, 1), round(k * r * .3, 1), round(k * r * .22, 1), "#ffffff") for a, b, k in ((-.3, .1, .2), (.35, -.1, .15), (.1, .4, .12))))
    a = blob(71, 88, 12, .14)
    P["11a"] = path(a, D1, 0, more='opacity=".85"') + pool(1, 34, -36, -28) + pool(5, 26, 40, -40) + pool(8, 34, 26, 32) + pool(11, 17, -48, 40) + pool(13, 11, -4, -66)
    P["11b"] = "".join(lit(blob(s, r, 8, .22, 1.2, .8, x, y), "#ffffff", D3, -2, -4) + "".join(line(f"M{x + k * 6 - 6},{y + 3} l{k * 2 - 2},-13", D3, 3) for k in range(3)) for s, r, x, y in ((2, 30, -44, -40), (4, 26, 34, -46), (6, 34, 8, 14), (8, 20, 66, 20), (10, 22, -56, 34), (12, 20, 26, 66)))
    # Clouds, and a cap of snow.
    def cloud(list_):
        out = low = ""
        for x, y, k in list_:
            for a_, b_, r in ((-34, 0, 13), (-18, -8, 17), (2, -13, 21), (22, -6, 16), (38, 1, 11)):
                out += oval(round(x + a_ * k, 1), round(y + b_ * k, 1), round(r * k, 1), round(r * k * .92, 1), "#ffffff")
            low += path(f"M{x - 47 * k:.1f},{y + 3 * k:.1f} C{x - 20 * k:.1f},{y + 15 * k:.1f} {x + 24 * k:.1f},{y + 15 * k:.1f} {x + 49 * k:.1f},{y + 3 * k:.1f} C{x + 20 * k:.1f},{y + 7 * k:.1f} {x - 20 * k:.1f},{y + 7 * k:.1f} {x - 47 * k:.1f},{y + 3 * k:.1f} Z", "#c4c4d4")
            out += path(f"M{x - 47 * k:.1f},{y + 3 * k:.1f} C{x - 20 * k:.1f},{y + 13 * k:.1f} {x + 24 * k:.1f},{y + 13 * k:.1f} {x + 49 * k:.1f},{y + 3 * k:.1f} L{x + 20 * k:.1f},{y - 8 * k:.1f} H{x - 20 * k:.1f} Z", "#ffffff")
        return low + out
    P["c0"], P["c1"], P["c2"] = cloud(((-24, -40, 1.1), (34, 6, .9), (-30, 46, .85))), cloud(((8, -8, 1.45), (-44, 52, .6), (48, 58, .5))), "".join(line(f"M{20 * math.cos(a) * .4:.0f},{20 * math.sin(a) * .4:.0f} C{46 * math.cos(a + .7):.0f},{46 * math.sin(a + .7):.0f} {70 * math.cos(a + 1.3):.0f},{70 * math.sin(a + 1.3):.0f} {82 * math.cos(a + 2.1):.0f},{82 * math.sin(a + 2.1):.0f}", "#ffffff", 15) for a in (0, 2.09, 4.19))
    P["cap"] = path(blob(77, 84, 15, .13), D1) + path(blob(77, 76, 15, .15), "#ffffff")
    P["hole"] = oval(0, 0, 78, 74, "#ffffff") + oval(0, 5, 66, 60, D3) + oval(3, 12, 56, 49, D2)
    return P


# ---------------------------------------------------------------------------------------------- what stands on the ball

def mush(x, k, cap, cap2, spot="#fff6e6"):
    return at(x, 0, cel("M-10,4 C-7,-14 -8,-28 -10,-40 H10 C8,-28 7,-14 11,4 Z", "#fff0d6", "#d0a988", 5, -3, 0) + cel("M-42,-36 C-42,-74 -18,-86 0,-86 C20,-86 42,-72 42,-36 C18,-28 -18,-28 -42,-36 Z", cap, cap2, 6, -5, -5) + oval(-15, -60, 8, 7, spot) + oval(12, -68, 6, 5, spot) + oval(20, -47, 7, 5.5, spot) + oval(-26, -44, 5, 4, spot), 0, k)


def pine(x, k, snow=False):
    c, d = ("#5f9fb8", "#33607f") if snow else ("#3f9a5c", "#26604a")
    out = path("M-5,4 V-14 H5 V4 Z", "#7a4a34", 4)
    for y, w in ((-12, 26), (-32, 21), (-50, 15)):
        out += cel(f"M{-w},{y} L0,{y - 32} L{w},{y} C{w * .4},{y + 5} {-w * .4},{y + 5} {-w},{y} Z", c, d, 4.5, -3, -2)
        if snow:
            out += path(f"M{-w * .5},{y - 15} L0,{y - 32} L{w * .5},{y - 15} L{w * .2},{y - 18} L0,{y - 11} L{-w * .2},{y - 18} Z", "#ffffff", 3)
    return at(x, 0, out, 0, k)


def crys(x, k, c, d, turn=0):
    return at(x, 4, path("M-14,0 L-17,-60 L0,-92 L15,-62 L14,0 Z", c, 5.5) + path("M0,-92 L15,-62 L14,0 H2 Z", d) + path("M-17,-60 L0,-92 L2,-54 Z", "#ffffff", 0, more='opacity=".75"') + path("M-14,0 L-17,-60 L0,-92 L15,-62 L14,0 Z", "none", 5.5), turn, k)


def house(x, w, h, c, d, top, top2, lights=(), kind=0):
    out = cel(box(x - w / 2, -h, w, h + 4, 2), c, d, 5, -4, -2)
    if kind == 0:
        out += cel(f"M{x - w / 2 - 5},{-h} L{x},{-h - w * .8} L{x + w / 2 + 5},{-h} Z", top, top2, 5, -3, -3)
    elif kind == 1:
        out += cel(f"M{x - w / 2 - 3},{-h} C{x - w / 2 - 3},{-h - w * .8} {x + w / 2 + 3},{-h - w * .8} {x + w / 2 + 3},{-h} Z", top, top2, 5, -3, -3)
    else:
        out += path(box(x - w / 2 - 4, -h - 9, w + 8, 11, 2), top, 5)
    return out + "".join(path(box(x + a - 4, b, 8, 10, 1), "#ffe08a", 3) for a, b in lights)


def features():
    F = {}
    F["0a"] = mush(0, 1.1, "#ff5a5f", "#b8304a") + mush(38, .55, "#ff8a5c", "#b84a34") + mush(-36, .45, "#ff5a5f", "#b8304a")
    F["0b"] = mush(-6, .8, "#8a7bff", "#4f3fae", "#e0dcff") + mush(26, .62, "#5bc0ef", "#2f6fae", "#eafcff")
    F["0c"] = path("M-5,4 V-24 H6 V4 Z", "#7a4a34", 4.5) + cel(blob(4, 28, 8, .14, 1.05, 1, 0, -46), "#7fd06a", "#3d8a4c", 5.5, -5, -5, None, oval(-10, -54, 4, 4, "#c8f09a") + oval(6, -40, 4, 4, "#c8f09a")) + path("M20,4 V-10 H28 V4 Z", "#7a4a34", 4) + cel(blob(6, 17, 8, .14, 1, 1, 24, -24), "#a0dc6a", "#4f9a4a", 5, -4, -4)
    F["0d"] = cel("M-52,6 C-46,-34 -20,-48 4,-44 C30,-42 48,-18 54,6 Z", "#8fd96f", "#4a9a55", 5.5, -5, -5, None, "".join(oval(x, y, 4, 3, "#fff2a8") for x, y in ((-28, -14), (-12, -4), (22, -10), (34, -2)))) + at(4, -40, house(0, 28, 18, "#fff0d6", "#d0a988", "#e0703f", "#8f3a2c", ((0, -13),)))
    F["1a"] = cel("M-62,6 C-40,-20 -30,-62 -20,-74 H20 C30,-60 40,-20 64,6 Z", "#6a4350", "#38202f", 6, -6, -4) + path("M-20,-74 H20 C14,-60 18,-44 10,-30 C4,-22 2,-44 -4,-44 C-12,-42 -10,-12 -18,-14 C-26,-22 -14,-58 -20,-74 Z", "#ff7a2d", 4) + oval(0, -74, 20, 6.5, "#ffd24a", 5)
    F["1b"] = "".join(path(poly([(x - w, 6), (x + s, -h), (x + w, 6)]), "#4a2f40", 5) + path(poly([(x + s, -h), (x + w, 6), (x + s * .4, 6)]), "#2a1828") for x, w, h, s in ((-22, 13, 46, -5), (22, 14, 58, 7), (0, 16, 84, 2)))
    F["1c"] = house(0, 34, 40, "#8a5a5c", "#4f2f3c", "#3a2433", "#241622", ((-7, -28), (8, -28)), 2) + path("M10,-46 V-82 H26 V-46 Z", "#8a5a5c", 5) + path(box(7, -88, 22, 9, 2), "#3a2433", 4.5) + path("M-10,4 V-12 C-10,-20 6,-20 6,-12 V4 Z", "#ff8a3d", 4)
    F["1d"] = cel("M-34,6 C-38,-14 -16,-22 0,-20 C18,-22 40,-14 34,6 Z", "#5a3548", "#301c2c", 5.5, -4, -4) + path("M-14,-12 C-8,-18 8,-18 14,-12 C8,-6 -8,-6 -14,-12 Z", "#ff9a3d", 4) + path("M-2,-14 C-12,-30 0,-34 -2,-48 C12,-38 14,-24 6,-14 Z", "#ffc83b", 4)
    F["2a"] = crys(-20, .6, "#d8f4ff", "#7fb8e0", -14) + crys(20, .72, "#d8f4ff", "#7fb8e0", 13) + crys(0, 1.05, "#eafcff", "#8fc4e8")
    F["2b"] = pine(-20, .8, True) + pine(20, .95, True)
    F["2c"] = cel("M-36,6 C-36,-34 36,-34 36,6 Z", "#ffffff", "#9cc4e0", 5.5, -4, -4) + line("M-32,-8 H32 M-24,-20 H24 M-12,-24 V-8 M10,-24 V-8 M-20,-8 V4 M22,-8 V4", "#9cc4e0", 3) + path("M-12,6 V-8 C-12,-18 12,-18 12,-8 V6 Z", "#ffc83b", 5)
    F["2d"] = cel("M-58,6 C-40,-16 -24,-66 -4,-84 C10,-70 14,-48 26,-44 C40,-36 46,-10 60,6 Z", "#8fb4d8", "#5479a8", 6, -5, -4) + path("M-24,-46 C-16,-66 -10,-78 -4,-84 C4,-76 10,-58 18,-50 L8,-44 L0,-54 L-8,-42 L-16,-52 Z", "#ffffff", 4)
    F["3a"] = cel("M-50,6 C-54,-30 -44,-62 -14,-66 C20,-70 48,-60 50,-30 C52,-14 46,-4 48,6 H26 C30,-10 28,-34 6,-38 C-14,-40 -24,-20 -22,6 Z", "#e09a5c", "#a85a3a", 6, -5, -4, None, line("M-44,-34 C-20,-46 20,-50 44,-38 M-40,-50 C-20,-58 10,-60 34,-52", "#a85a3a", 4))
    F["3b"] = path("M-9,5 V-60 C-9,-74 9,-74 9,-60 V5 Z", "#6fb86a", 5) + path("M-9,-22 C-34,-20 -34,-32 -33,-46 M9,-32 C32,-30 31,-42 30,-54", "none", 17) + path("M-9,-22 C-34,-20 -34,-32 -33,-46 M9,-32 C32,-30 31,-42 30,-54", "none", 8, "#6fb86a") + line("M0,-58 V0 M-4,-40 h-3 M5,-20 h3", "#3d7a4c", 3) + oval(0, -72, 6, 5, "#ff8fa3", 3.5)
    F["3c"] = at(0, 6, cel("M-34,0 L-20,-62 C-14,-76 6,-80 16,-66 L34,0 Z", "#9fb0c9", "#55637f", 6, -5, -3) + line("M-27,-26 L27,-26 M-22,-48 L20,-48", "#55637f", 4) + oval(0, -36, 7, 7, "#3a3d57", 4.5), 24) + path("M-50,8 C-30,-8 -10,2 10,-4 C30,-10 44,0 54,8 Z", "#e8b45c", 5)
    F["3d"] = "".join(path(f"M{x},6 C{x - 14},-20 {x - 8},{-h} {x + 18},{-h - 6}", "none", 14) + path(f"M{x},6 C{x - 14},-20 {x - 8},{-h} {x + 18},{-h - 6}", "none", 6, "#fff6e0") for x, h in ((-38, 34), (-16, 54), (8, 60), (30, 44)))
    bulb = lambda x, h, r, c, d: path(f"M{x},5 C{x - 6},{-h * .4} {x + 6},{-h * .7} {x},{-h}", "none", 10) + path(f"M{x},5 C{x - 6},{-h * .4} {x + 6},{-h * .7} {x},{-h}", "none", 4, "#5a7fae") + glow(x, -h - r * .6, r * 2.6, c, .8) + cel(ring(x, -h - r * .6, r, r * 1.1), c, d, 5, -3, -3) + oval(x - r * .3, -h - r, r * .25, r * .3, "#fff")
    F["4a"] = bulb(-20, 34, 11, "#7ff0e0", "#2f9aa8") + bulb(20, 42, 12, "#ff9be0", "#a83f9c") + bulb(0, 66, 16, "#7ff0e0", "#2f9aa8")
    F["4b"] = path("M-9,5 C-5,-20 -8,-44 0,-62 C8,-44 5,-20 9,5 Z", "#5a4a8c", 5) + cel("M-40,-52 C-36,-84 36,-84 40,-52 C24,-42 -24,-42 -40,-52 Z", "#9c7bff", "#4f3aa8", 5.5, -4, -4) + "".join(oval(x, y, 4.5, 4.5, "#fff2a8") for x, y in ((-20, -60), (0, -68), (20, -60))) + "".join(line(f"M{x},-46 V{y}", "#c9b8ff", 3) + oval(x, y, 3.5, 3.5, "#fff2a8") for x, y in ((-24, -28), (-12, -34), (14, -30), (26, -36)))
    F["4c"] = path("M-8,5 C-4,-22 -12,-34 -24,-48 C-14,-44 -6,-42 -2,-32 C0,-50 -4,-62 4,-78 C8,-62 8,-48 6,-34 C14,-44 22,-46 32,-46 C20,-36 8,-20 10,5 Z", "#4a3a78", 5) + "".join(glow(x, y, 13, c, .9) + oval(x, y, 5, 5, c, 3) for x, y, c in ((-24, -50, "#7ff0e0"), (4, -80, "#fff2a8"), (32, -48, "#ff9be0")))
    F["4d"] = F["4a"]
    F["5a"] = cel("M-40,6 C-44,-24 -30,-40 -22,-62 C-16,-84 -8,-96 0,-104 C8,-94 18,-80 24,-58 C32,-38 46,-22 40,6 Z", "#c97aa8", "#7a3868", 6, -6, -5, "#ffd0ec", line("M-34,-20 C-12,-10 12,-10 36,-22 M-26,-46 C-10,-38 10,-38 26,-48 M-16,-70 C-6,-64 8,-64 18,-72", "#7a3868", 4.5)) + "".join(oval(x, y, rx, ry, "#ffc83b", 4) for x, y, rx, ry in ((-10, -30, 7, 9), (14, -34, 6, 8), (2, -58, 5, 7), (-18, -6, 6, 6), (18, -8, 7, 6)))
    F["5b"] = "".join(cel(f"M{x - r},{4} C{x - r * 1.2},{-r * 1.4} {x - r * .5},{-r * 2.3} {x},{-r * 2.4} C{x + r * .5},{-r * 2.3} {x + r * 1.2},{-r * 1.4} {x + r},4 Z", "#ffb84a", "#b8641c", 5, -3, -3) + oval(x - r * .3, -r * 1.5, r * .22, r * .3, "#fff") for x, r in ((-22, 13), (20, 15), (0, 20)))
    F["5c"] = cel("M-10,6 C-6,-12 -14,-22 -34,-30 C-20,-36 -8,-34 0,-26 C4,-44 18,-56 36,-58 C26,-46 14,-26 14,6 Z", "#8a4a7a", "#4c2350", 5.5, -4, -3) + oval(-36, -32, 8, 8, "#ff8fc4", 4) + oval(38, -60, 9, 9, "#ff8fc4", 4)
    F["5d"] = cel(ngon(0, -30, 34, 6, math.pi / 6), "#ffc04a", "#b8701c", 6, -4, -4) + "".join(path(ngon(x, y, 8.5, 6, math.pi / 6), "#8a4a1c", 3) for x, y in ((0, -30), (-16, -30), (16, -30), (-8, -44), (8, -44), (-8, -16), (8, -16)))
    F["6a"] = crys(-26, .62, "#c8b8ff", "#6a4fc4", -20) + crys(28, .7, "#a8e8ff", "#3f7fd0", 20) + crys(0, 1.15, "#e8dcff", "#7a5fd0")
    F["6b"] = crys(-14, .85, "#a8f0ff", "#3f8fd0", -12) + crys(16, .6, "#e0ffff", "#5fb0d8", 16)
    F["6c"] = cel("M-54,6 L-44,-40 L-20,-70 L20,-74 L46,-44 L56,6 H34 L28,-26 L10,-44 L-12,-42 L-28,-24 L-32,6 Z", "#a8b8ff", "#4f5fb8", 6, -4, -4, "#ffffff", line("M-44,-40 L-28,-24 M-20,-70 L-12,-42 M20,-74 L10,-44 M46,-44 L28,-26", "#e0f0ff", 3.5))
    F["6d"] = crys(0, .8, "#ffd0f4", "#a85fc4") + crys(20, .5, "#e8dcff", "#7a5fd0", 24)
    F["7a"] = house(-24, 26, 50, "#9aa3c0", "#565c7a", "#e8c15a", "#9c6a22", ((-4, -40), (6, -40), (-4, -22), (6, -22)), 0) + house(22, 24, 38, "#c9a27a", "#7a5240", "#d9483f", "#8f2438", ((-4, -28), (5, -28)), 1) + house(0, 24, 82, "#b9c0d8", "#6a7090", "#5bc0b0", "#26736a", ((-4, -70), (5, -70), (-4, -52), (5, -52), (-4, -34), (5, -34)), 0)
    F["7b"] = cel("M-44,6 V-14 C-44,-50 44,-50 44,-14 V6 Z", "#e8c15a", "#9c6a22", 5.5, -5, -4) + "".join(line(f"M{x},-38 C{x * 1.3},-24 {x * 1.4},-10 {x * 1.4},4", "#9c6a22", 4) for x in (-18, 0, 18)) + path("M-5,-40 V-66 H5 V-40 Z", "#9aa3c0", 4.5) + oval(0, -70, 7, 7, "#ff8a5c", 4.5)
    F["7c"] = house(0, 34, 60, "#c9b48c", "#7a6248", "#8a4a5c", "#4f2438", (), 0) + oval(0, -44, 13, 13, "#fff6e0", 5) + line("M0,-52 V-44 L6,-40", INK, 4) + path("M-7,4 V-14 C-7,-22 7,-22 7,-14 V4 Z", "#ffe08a", 4)
    F["7d"] = gear(0, -22, 34, 9, "#c9a25c", "#7a5a34", 5.5)
    arms = "M0,5 C-2,-20 2,-40 -4,-68 M-1,-20 C-14,-30 -26,-34 -28,-56 M0,-28 C14,-34 24,-40 24,-62 M-22,-42 C-32,-46 -38,-52 -38,-64 M20,-44 C32,-48 36,-52 38,-66"
    F["8a"] = line(arms, INK, 20) + line(arms, "#ff7f8f", 10.5) + line("M-6,-64 V-50 M-30,-54 V-46 M22,-60 V-50", "#ffd0d6", 4) + "".join(oval(x, y, 3, 3, "#ffe0e4") for x, y in ((0, -30), (-2, -8), (-14, -28), (12, -34)))
    F["8b"] = cel("M-46,6 C-40,-12 -14,-18 0,-16 C20,-18 42,-10 48,6 Z", "#ffe6a8", "#c9a45c", 5.5, -4, -3) + path("M-4,-12 C0,-34 6,-46 14,-58", "none", 12) + path("M-4,-12 C0,-34 6,-46 14,-58", "none", 5, "#b97a4c") + "".join(at(14, -58, path("M0,0 C10,-14 26,-16 36,-4 C24,-6 12,-2 0,0 Z", "#6fd08a", 4), a) for a in (-150, -95, -40, 10, 55, 185))
    F["8c"] = cel("M-10,6 C-8,-12 -14,-30 -26,-40 C-44,-44 -50,-60 -46,-70 C-30,-68 -10,-62 0,-46 C10,-62 30,-68 46,-70 C50,-60 44,-44 26,-40 C14,-30 8,-12 10,6 Z", "#6f9fe0", "#2f4f9c", 6, -4, -4) + path("M-34,8 C-24,-4 -14,4 0,-2 C14,4 24,-4 34,8 Z", "#e0fbff", 4.5)
    F["8d"] = "".join(path(f"M{x - 5},5 C{x - 9},{-h * .5} {x - 6},{-h} {x},{-h} C{x + 6},{-h} {x + 9},{-h * .5} {x + 5},5 Z", c, 5) + oval(x, -h + 3, 5, 3, INK) for x, h, c in ((-20, 40, "#c97bd1"), (20, 34, "#ffb35c"), (0, 58, "#ff8fa3")))
    def fly(k, tree=True, fall=False):
        b = cel("M-52,-30 C-40,-40 40,-40 52,-30 C44,-10 26,-4 18,14 C10,28 -2,34 -6,20 C-14,6 -40,0 -52,-30 Z", "#b0886a", "#6a4a4c", 5.5, -5, -4) + cel("M-54,-32 C-46,-48 46,-48 54,-32 C44,-22 30,-28 20,-22 C8,-16 -4,-26 -16,-22 C-30,-18 -46,-22 -54,-32 Z", "#8fd96f", "#4a9a55", 5, -3, -4)
        if tree:
            b += path("M-22,-42 V-58 H-14 V-42 Z", "#7a4a34", 4) + cel(blob(2, 17, 7, .14, 1, 1, -18, -68), "#7fd06a", "#3d8a4c", 4.5, -3, -3) + path("M16,-42 V-60 L28,-70 L40,-60 V-42 Z", "#fff0d6", 4) + path("M12,-58 L28,-74 L44,-58 Z", "#e0703f", 4)
        if fall:
            b += path("M4,-28 C10,-20 8,6 10,34 L-2,34 C0,6 -4,-16 -6,-28 Z", "#c8f4ff", 3.5)
        return at(0, -26, b, 0, k)
    F["9a"] = fly(1, True, True)
    F["9b"] = fly(.6, False)
    F["9c"] = at(0, -30, line("M-14,-14 L-8,8 M14,-14 L8,8", INK, 3) + path(box(-10, 6, 20, 13, 3), "#c98e60", 4) + cel("M-30,-40 C-30,-70 30,-70 30,-40 C28,-24 14,-14 0,-12 C-14,-14 -28,-24 -30,-40 Z", "#ff8a5c", "#b8432e", 5, -4, -4, None, path("M-10,-62 C-14,-40 -8,-20 0,-12 C8,-20 14,-40 10,-62 Z", "#fff0d6")))
    F["9d"] = fly(.75, True)
    F["10a"] = path("M-8,5 L-4,-70 H6 L10,5 Z", "#ffc83b", 5) + line("M-6,-10 L8,-26 M-5,-34 L7,-50 M8,-10 L-5,-26 M7,-34 L-4,-50", "#8a5a1c", 3) + path("M-34,-66 L56,-80 L58,-70 L-34,-56 Z", "#ffc83b", 5) + path(box(-42, -70, 20, 18, 3), "#565c7a", 5) + line("M50,-72 V-40", INK, 4) + path("M44,-40 H56 C60,-26 44,-22 44,-30", "none", 5)
    F["10b"] = cel("M-52,6 C-46,-16 -34,-18 -26,-34 L-6,-44 L14,-32 L30,-34 C40,-14 50,-10 54,6 Z", "#9a7a68", "#5a4348", 5.5, -5, -4) + path(box(-24, -24, 22, 14, 2), "#5b8def", 4) + path("M8,-16 l16,-8 l8,12 l-16,8 Z", "#e0703f", 4) + tyre_(34, -6) + path("M-10,-42 V-66 H0 V-42 Z", "#9fb0c9", 4) + path(box(-13, -70, 16, 7, 2), "#d9483f", 3.5)
    F["10c"] = path("M-5,5 L-2,-44 H4 L7,5 Z", "#9fb0c9", 5) + at(2, -52, cel("M-30,-14 C-20,20 20,20 30,-14 C14,-4 -14,-4 -30,-14 Z", "#e6ebf7", "#8a93b0", 5, -3, -3) + line("M0,-4 V-26", INK, 6) + oval(0, -28, 5, 5, "#ff6b6b", 4), -24)
    F["10d"] = at(0, 4, cel("M-24,0 L-22,-46 C-20,-62 20,-62 22,-46 L24,0 Z", "#8b93ad", "#4a4f6d", 5.5, -4, -3) + path("M-30,-44 H30 V-56 H-30 Z", "#ff9a4a", 5) + "".join(line(f"M{x},-40 V-2", "#4a4f6d", 4) for x in (-10, 0, 10)), -14)
    F["11a"] = path("M-9,5 C-4,-22 -12,-36 -28,-52 C-14,-48 -6,-46 -1,-36 C0,-52 -2,-64 -10,-80 C4,-72 9,-58 8,-42 C16,-52 24,-56 34,-56 C24,-46 12,-26 12,5 Z", "#5a4a4c", 5) + line("M32,-56 V-44", INK, 3.5) + glow(32, -34, 24, "#ffe08a", .9) + path(box(25, -44, 14, 18, 4), "#ffe08a", 4)
    F["11b"] = "".join(line(f"M{x},5 C{x + s},-20 {x + s},-34 {x + s * 1.6},{-h}", INK, 9) + line(f"M{x},5 C{x + s},-20 {x + s},-34 {x + s * 1.6},{-h}", "#8fb85a", 4) + path(box(x + s * 1.6 - 5, -h - 18, 10, 22, 5), "#9c5a34", 4) for x, h, s in ((-22, 40, -4), (-6, 60, -2), (12, 48, 3), (26, 34, 6)))
    F["11c"] = "".join(path(ring(x, y, r), "#c8f0a0", 0, more='opacity=".55"') + path(ring(x, y, r), "none", 4.5) + oval(x - r * .35, y - r * .4, r * .24, r * .2, "#fff") for x, y, r in ((-16, -14, 17), (16, -20, 22), (2, -52, 12)))
    F["11d"] = mush(0, .9, "#b88a4a", "#6f4a2c", "#e8ffa0") + mush(-30, .5, "#8fa84a", "#4f6a2c", "#e8ffa0")
    # The dark ones take the place of what was friendly.
    W, W2, ST, ST2 = "#5a4636", "#2c221c", "#7c7a78", "#3c3a3c"
    def gallows(x, k):
        return at(x, 4, line("M0,0 V-78 H40 V-62 M0,-60 L18,-78", INK, 12) + line("M0,0 V-78 H40 V-62 M0,-60 L18,-78", W, 6) + cel("M33,-62 H47 L49,-34 L44,-32 V-14 H36 V-32 L31,-34 Z", "#6c5c50", "#342a28", 3.5, -2, -2) + oval(40, -66, 7, 8, "#a89a80", 3.4), 0, k)
    def grave(x, k, turn=0):
        return at(x, 4, cel("M-13,0 V-30 C-13,-46 13,-46 13,-30 V0 Z", ST, ST2, 4.5, -3, -3) + line("M-6,-28 H6 M-6,-20 H4", INK, 2.6), turn, k)
    def dead_tree(x, k, c="#4a3c34"):
        d = "M0,4 C-3,-20 3,-34 -2,-58 M0,-24 C-12,-34 -22,-36 -30,-52 M-1,-40 C10,-48 20,-50 26,-66 M-18,-38 L-22,-54 M14,-52 L12,-68"
        return at(x, 0, line(d, INK, 14) + line(d, c, 7), 0, k)
    def ribs(x, k):
        return at(x, 0, "".join(path(f"M{q},6 C{q - 16},-20 {q - 10},{-h} {q + 16},{-h - 8}", "none", 13) + path(f"M{q},6 C{q - 16},-20 {q - 10},{-h} {q + 16},{-h - 8}", "none", 6, BONE) for q, h in ((-40, 34), (-18, 56), (8, 62), (32, 44))), 0, k)
    def ruin(x, k):
        return at(x, 4, cel("M-30,0 V-58 L-20,-50 L-10,-72 L2,-60 L8,-34 L20,-40 L30,-22 V0 Z", "#54504c", "#282628", 5, -4, -3) + path("M-18,-34 h10 v14 h-10 Z M4,-22 h10 v14 h-10 Z", "#ff7a2a", 3.4), 0, k)
    F["0a"] = gallows(-14, 1.0) + grave(30, .7, 6)
    F["0b"] = grave(-24, .9, -8) + grave(4, 1.1, 3) + grave(30, .8, 10)
    F["0c"] = dead_tree(0, 1.15)
    F["0d"] = cel("M-54,6 C-46,-34 -20,-46 4,-42 C30,-40 48,-18 56,6 Z", "#4c5038", "#24261c", 5.5, -5, -5) + skull(4, -44, .8) + line("M-30,-8 L-14,-18 M22,-14 L36,-6", BONE, 6)
    F["1c"] = ruin(0, 1.2)
    F["2b"] = dead_tree(-18, .8, "#6c8490") + dead_tree(20, 1.0, "#6c8490")
    F["2c"] = path("M-26,6 L-30,-50 L-8,-78 L20,-70 L32,-30 L26,6 Z", "#7fa4b8", 5.5) + at(0, 2, cel("M-10,-10 V-34 H10 V-10 Z", "#54483c", "#2a221e", 3, -2, -2) + oval(0, -44, 8, 9, "#9a8a78", 3) + oval(-3, -44, 1.8, 2.2, INK) + oval(3, -44, 1.8, 2.2, INK), -6) + line("M-20,-46 L-4,-66", "#e0f4ff", 5)
    F["3b"] = ribs(0, .9)
    F["4b"] = skull(0, -26, 1.2) + "".join(path(f"M{x},{y} C{x + s},{y - 16} {x + s},{y - 24} {x + s * 1.4},{y - 34}", "none", 8) + path(f"M{x},{y} C{x + s},{y - 16} {x + s},{y - 24} {x + s * 1.4},{y - 34}", "none", 3.4, "#a89a80") + oval(x + s * 1.4, y - 36, 9, 6, "#58c8b0", 3.6) for x, y, s in ((-20, -44, -8), (2, -70, 2), (22, -46, 9)))
    F["7a"] = ruin(-20, .9) + ruin(24, 1.25)
    F["7c"] = cel(box(-18, -76, 36, 80, 2), ST, ST2, 5.5, -4, -3) + skull(0, -48, .62) + path("M-8,4 V-16 H8 V4 Z", "#ff7a2a", 4) + line("M-26,-78 H26", INK, 9)
    F["8a"] = skull(0, -20, 1.0) + line("M-24,4 C-30,-20 -40,-28 -38,-50 M24,4 C28,-16 40,-26 38,-46 M-34,-26 L-46,-34 M32,-22 L46,-32", INK, 13) + line("M-24,4 C-30,-20 -40,-28 -38,-50 M24,4 C28,-16 40,-26 38,-46 M-34,-26 L-46,-34 M32,-22 L46,-32", "#b09a88", 6)
    F["8b"] = at(0, 4, cel("M-46,0 L-34,-26 H30 L50,-4 L44,4 Z", W, W2, 5.5, -4, -3) + line("M-6,-26 V-70 M-6,-62 H20", INK, 8) + line("M-6,-26 V-70 M-6,-62 H20", "#8a6a4c", 3.4) + path("M-4,-60 L22,-58 L14,-44 L20,-34 L-4,-36 Z", "#7c7468", 4), -12)
    F["8d"] = ribs(0, .8)
    def rockfly(k, what="", chained=True):
        b = cel("M-52,-30 C-40,-42 40,-42 52,-30 L38,-8 L20,8 L8,30 L-6,20 L-22,2 L-42,-10 Z", "#5c544c", "#2a2628", 5.5, -5, -4) + (chain(-20, 0, -34, 40, 5) + chain(24, 0, 34, 34, 4) if chained else "")
        return at(0, -26, b + what, 0, k)
    F["9a"] = rockfly(1, at(-6, -34, gallows(0, .62)))
    F["9b"] = rockfly(.6)
    F["9c"] = rockfly(.8, at(0, -36, dead_tree(0, .8)))
    F["9d"] = rockfly(.75, at(0, -36, ruin(0, .7)))
    F["11d"] = dead_tree(-14, .9, "#54503a") + skull(22, -10, .7)
    return F


def tyre_(x, y, r=11):
    return oval(x, y, r, r, "#3a3348", 4.5) + oval(x, y, r * .45, r * .45, "#8b7f9c", 3)


def make(out):
    p = Page(out, "patches", "-100 -100 200 200", 0.9)
    q = Page(out, "clouds", "-100 -100 200 200", 0.62)
    for k, d in patches().items():
        (q if k in ("c0", "c1", "c2", "cap", "hole") else p).add(f"p{k}", full(100) + d, "0,0")
    p.save()
    q.save()
    f = Page(out, "features", "-80 -130 160 150", 0.78)
    for k, d in features().items():
        if k != "4d":
            f.add(f"f{k}", d, "0,0")
    f.save()
