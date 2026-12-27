"""Blood, pieces of bodies, burned ground and dirt on the glass. White parts get their color from the code."""
import math
import random

from kit import INK, at, box, cel, line, oval, path

BONE, BONE2 = "#efe3c6", "#a58d6c"


def curve(pts, closed=True):
    """A smooth line through points."""
    n = len(pts)
    out = f"M{pts[0][0]:.1f},{pts[0][1]:.1f}"
    for i in range(n if closed else n - 1):
        p0 = pts[(i - 1) % n] if closed or i > 0 else pts[i]
        p1, p2 = pts[i], pts[(i + 1) % n]
        p3 = pts[(i + 2) % n] if closed or i + 2 < n else p2
        a = (p1[0] + (p2[0] - p0[0]) / 6, p1[1] + (p2[1] - p0[1]) / 6)
        b = (p2[0] - (p3[0] - p1[0]) / 6, p2[1] - (p3[1] - p1[1]) / 6)
        out += f" C{a[0]:.1f},{a[1]:.1f} {b[0]:.1f},{b[1]:.1f} {p2[0]:.1f},{p2[1]:.1f}"
    return out + (" Z" if closed else "")


def blob(r, rough, n, rng, x=0.0, y=0.0, sx=1.0, sy=1.0):
    return curve([(x + math.cos(i / n * math.tau) * r * sx * (1 + rng.uniform(-rough, rough)), y + math.sin(i / n * math.tau) * r * sy * (1 + rng.uniform(-rough, rough))) for i in range(n)])


def drops(rng, many, near, far, big, small, squeeze=1.0, spread=math.tau, turn=0.0):
    """Drops around a point: long ones that point away from it."""
    out = ""
    for _ in range(many):
        a = turn + rng.uniform(-spread / 2, spread / 2)
        d = near + (far - near) * rng.random() ** 1.3
        r = big + (small - big) * ((d - near) / max(1, far - near)) * rng.uniform(.6, 1.2)
        long = rng.uniform(1.0, 2.4)
        out += f'<ellipse cx="0" cy="0" rx="{r * long:.1f}" ry="{r:.1f}" fill="#fff" transform="translate({math.cos(a) * d:.1f},{math.sin(a) * d * squeeze:.1f}) rotate({math.degrees(a):.0f})"/>'
    return out


def spikes(rng, r, many, long):
    """A round spot with arms that end in drops."""
    out = path(blob(r, .16, 11, rng), "#fff")
    for i in range(many):
        a = i / many * math.tau + rng.uniform(-.25, .25)
        d = r * rng.uniform(1.15, long)
        w = r * rng.uniform(.07, .17)
        ex, ey = math.cos(a) * d, math.sin(a) * d
        nx, ny = -math.sin(a) * w * 1.6, math.cos(a) * w * 1.6
        bx, by = math.cos(a) * r * .8, math.sin(a) * r * .8
        out += path(f"M{bx + nx:.1f},{by + ny:.1f} Q{(bx + ex) / 2:.1f},{(by + ey) / 2:.1f} {ex:.1f},{ey:.1f} Q{(bx + ex) / 2:.1f},{(by + ey) / 2:.1f} {bx - nx:.1f},{by - ny:.1f} Z", "#fff")
        out += f'<ellipse cx="0" cy="0" rx="{w * 1.7:.1f}" ry="{w * 1.1:.1f}" fill="#fff" transform="translate({ex:.1f},{ey:.1f}) rotate({math.degrees(a):.0f})"/>'
    return out


def add_all(Page, OUT):
    rng = random.Random(18)
    # ------------------------------------------------------------------------------------------ what lies on the floor
    p = Page(OUT, "gore", "-140 -140 280 280", 0.62)
    for i in range(3):
        p.add(f"pool{i}", path(blob(74, .2, 9 + i, rng), "#fff") + path(blob(30, .2, 8, rng, 62 - 30 * i, 38, 1.3, .8), "#fff") + path(blob(22, .2, 8, rng, -66, -34 + 40 * i, 1.4, .8), "#fff") + drops(rng, 9, 88, 128, 8, 3))
    for i in range(2):
        p.add(f"splash{i}", spikes(rng, 44, 13, 2.7) + drops(rng, 16, 70, 130, 8, 2))
    p.add("pool_shine", line("M-46,-22 C-34,-44 -8,-50 12,-46", "#fff", 7) + line("M28,-40 L36,-36", "#fff", 7) + oval(-30, 12, 9, 4, "#fff") + line("M8,30 C22,30 34,24 40,14", "#fff", 4), "0,0")
    for i in range(3):
        p.add(f"drops{i}", drops(rng, 26, 4, 122, 11, 3, spread=2.0 if i else math.tau) + drops(rng, 8, 0, 40, 13, 7))
    for i in range(2):
        body = ""
        for k in range(9):
            y = rng.uniform(-34, 34)
            x0, x1 = rng.uniform(-126, -40), rng.uniform(30, 126)
            w = rng.uniform(4, 15)
            body += path(f"M{x0:.0f},{y:.0f} C{x0 / 2:.0f},{y - w:.0f} {x1 / 2:.0f},{y - w * .8:.0f} {x1:.0f},{y + rng.uniform(-5, 5):.0f} C{x1 / 2:.0f},{y + w:.0f} {x0 / 2:.0f},{y + w * .9:.0f} {x0:.0f},{y:.0f} Z", "#fff")
        p.add(f"smear{i}", body + drops(rng, 9, 90, 132, 6, 2, .35, 1.0))
    p.add("one", f'<ellipse cx="0" cy="0" rx="26" ry="15" fill="#fff"/>' + oval(-34, 2, 8, 5, "#fff") + oval(36, -3, 6, 4, "#fff") + oval(48, 3, 3, 2, "#fff"))
    p.add("foot", path("M-26,-9 C-30,8 -14,14 0,11 L4,-10 C-8,-15 -22,-16 -26,-9 Z", "#fff") + path("M10,-12 L10,12 C26,16 42,10 42,0 C42,-11 26,-16 10,-12 Z", "#fff") + line("M18,-9 V9 M27,-10 V10", "#000", 3, 'opacity=".5"'))
    crack = ""
    for i in range(11):
        a = i / 11 * math.tau + rng.uniform(-.2, .2)
        d = rng.uniform(70, 132)
        m = (math.cos(a + .2) * d * .5, math.sin(a + .2) * d * .5)
        crack += line(f"M0,0 L{m[0]:.0f},{m[1]:.0f} L{math.cos(a) * d:.0f},{math.sin(a) * d:.0f}", "#fff", rng.uniform(3, 7))
    p.add("burnt", path(blob(66, .3, 14, rng), "#fff") + crack + drops(rng, 24, 70, 134, 6, 2))
    p.add("hole", path(blob(58, .24, 13, rng), "#fff") + "".join(oval(math.cos(k * 1.1) * (72 + 9 * (k % 3)), math.sin(k * 1.1) * (70 + 8 * (k % 2)), 5 + k % 3 * 3, 4 + k % 3 * 2, "#fff") for k in range(9)))
    p.save()

    # ------------------------------------------------------------------------------------------ pieces of bodies
    p = Page(OUT, "bits", "-80 -80 160 160", 0.62)
    p.add("blob", path("M-40,0 C-34,-9 4,-16 24,-13 C38,-10 38,10 24,13 C4,16 -34,9 -40,0 Z", "#fff") + oval(16, -5, 8, 3, "#fff"))
    wet = lambda d, more: cel(d, "#ffffff", "#8a7c80", 8, -7, -8, "#ffffff", more)
    p.add("meat0", wet("M-44,14 C-54,-10 -30,-36 -4,-34 C14,-42 44,-26 46,-2 C52,22 26,38 4,32 C-14,44 -40,34 -44,14 Z", line("M-30,10 C-18,-4 -4,-2 8,-14 M-14,26 C0,12 14,16 32,2 M-26,-10 C-16,-20 -6,-18 4,-26", "#5c4a50", 6)) + path("M14,-30 L38,-44 L46,-32 L30,-14 Z", BONE, 7) + oval(43, -39, 6, 5, "#6a4a40"))
    p.add("meat1", wet("M-36,20 C-50,2 -34,-28 -10,-24 C2,-40 34,-34 38,-10 C52,2 40,30 18,28 C4,40 -26,36 -36,20 Z", line("M-20,18 C-14,2 6,8 14,-10 M-22,-4 C-12,-14 4,-8 10,-22 M10,20 C18,14 24,10 28,0", "#5c4a50", 6)) + oval(-12, 6, 9, 7, "#d8c8c4"))
    p.add("meat2", wet("M-50,6 C-46,-18 -16,-20 6,-16 C28,-24 54,-14 50,4 C46,22 20,16 2,20 C-20,26 -48,24 -50,6 Z", line("M-36,4 C-20,-6 -4,4 14,-4 C26,-8 34,-2 40,2", "#5c4a50", 6)))
    p.add("bone0", at(0, 0, path("M-44,-16 C-56,-20 -62,-4 -50,0 C-62,6 -54,20 -42,14 C-36,10 -34,8 -28,7 L26,8 C34,9 38,14 44,16 C56,20 62,4 50,0 C60,-6 54,-20 42,-14 C36,-10 32,-8 26,-7 L-28,-7 C-34,-8 -38,-12 -44,-16 Z", BONE, 8) + line("M-24,3 L22,3", BONE2, 5) + path("M-6,-9 L4,-9 L0,10 L-10,10 Z", "#4a1218"), -14))
    p.add("bone1", path("M-46,22 C-34,-26 10,-40 44,-30 L42,-16 C14,-24 -18,-8 -30,26 Z", BONE, 8) + line("M-36,16 C-26,-10 0,-24 30,-24", BONE2, 4) + path("M34,-34 L46,-32 L44,-14 L32,-18 Z", "#4a1218"))
    p.add("bone2", cel("M-34,-6 C-40,-40 34,-44 36,-6 C36,8 26,12 24,24 L-18,24 C-20,12 -32,10 -34,-6 Z", BONE, BONE2, 8, -5, -6) + oval(-13, -6, 9, 10, INK) + oval(15, -6, 9, 10, INK) + path("M-2,4 L6,4 L2,12 Z", INK) + line("M-8,24 V15 M2,24 V15 M12,24 V15", INK, 5) + path("M6,-34 L20,-30 L10,-16 L22,-10 L6,-8 L10,-22 Z", "#2a0c10"))
    gut = "M-54,10 C-46,-26 -26,-22 -22,0 C-18,24 0,24 2,0 C4,-26 26,-24 26,-2 C26,18 44,20 54,2"
    p.add("gut0", line(gut, INK, 27) + line(gut, "#a8989c", 17) + line(gut, "#ffffff", 9, 'transform="translate(-1,-3)"'))
    gut = "M-46,-10 C-30,-34 4,-32 10,-14 C16,8 -26,2 -20,20 C-14,38 26,34 46,14"
    p.add("gut1", line(gut, INK, 25) + line(gut, "#a8989c", 15) + line(gut, "#ffffff", 7, 'transform="translate(-1,-3)"'))
    p.add("shard0", path("M-36,16 L-14,-30 L18,-20 L36,14 L4,26 Z", "#dff6ff", 7) + path("M-14,-30 L18,-20 L4,26 Z", "#8fc4dd") + path("M-4,-6 L12,-2 L4,14 L-10,8 Z", "#7a1822") + line("M-24,8 L-12,-18", "#fff", 5))
    p.add("shard1", path("M-24,24 L-8,-38 L14,-28 L22,20 Z", "#dff6ff", 7) + path("M-8,-38 L14,-28 L6,22 Z", "#9ccde2") + line("M-12,14 L-4,-20", "#fff", 5))
    p.add("coal", path("M-34,12 L-26,-18 L2,-28 L32,-10 L26,20 L-8,28 Z", "#2a2024", 7) + line("M-18,8 L-4,-6 L8,4 L20,-8", "#e8622a", 5) + line("M-14,-10 L2,-18", "#54444a", 5))
    p.add("case", cel(box(-24, -9, 44, 18, 3), "#d8a83a", "#7a4a16", 6, -3, -4, "#fff0b0") + path(box(18, -11, 8, 22, 2), "#b07a22", 5))
    p.add("hull", cel(box(-28, -11, 40, 22, 3), "#b02a24", "#5a1016", 6, -3, -4, "#ff8a70") + path(box(12, -13, 18, 26, 3), "#d8a83a", 6))
    p.add("nail", line("M-46,0 H34", INK, 13) + line("M-46,0 H34", "#8d96a6", 6) + path("M-52,-11 h9 v22 h-9 Z", "#b9c2d0", 5) + path("M32,-6 L50,0 L32,6 Z", "#8d96a6", 4), "44,0")
    p.save()

    # ------------------------------------------------------------------------------------------ on the glass and on the suit
    p = Page(OUT, "glass", "-140 -140 280 280", 0.62)
    for i in range(2):
        run = "".join(path(f"M{x - w},{20} L{x - w * .6:.0f},{y:.0f} C{x - w * .8:.0f},{y + 12:.0f} {x + w * .8:.0f},{y + 12:.0f} {x + w * .6:.0f},{y:.0f} L{x + w},{20} Z", "#fff") for x, w, y in [(rng.uniform(-50, 50), rng.uniform(4, 8), rng.uniform(80, 126)) for _ in range(4)])
        p.add(f"lens_shine{i}", spikes(rng, 50, 12, 2.3) + run + drops(rng, 14, 70, 132, 9, 3))
    # Cracks that begin at a point, for the edge of the screen and for the helmet.
    for n, many in ((0, 9), (1, 6)):
        out = ""
        ends = []
        for i in range(many):
            a = i / many * math.tau + rng.uniform(-.25, .25)
            pts, x, y = [(0, 0)], 0.0, 0.0
            for k in range(4):
                b = a + rng.uniform(-.35, .35)
                step = rng.uniform(22, 38)
                x += math.cos(b) * step
                y += math.sin(b) * step
                pts.append((x, y))
            ends.append(pts)
            out += "".join(f'<path d="M{u[0]:.0f},{u[1]:.0f} L{v[0]:.0f},{v[1]:.0f}" fill="none" stroke="#fff" stroke-width="{6 - k * 1.3:.1f}" stroke-linecap="round"/>' for k, (u, v) in enumerate(zip(pts, pts[1:])))
        for i in range(many):
            u, v = ends[i][1 + i % 2], ends[(i + 1) % many][1 + i % 2]
            if i % 4 != 3:
                out += line(f"M{u[0]:.0f},{u[1]:.0f} L{v[0]:.0f},{v[1]:.0f}", "#fff", 2.5)
        p.add(f"crack_shine{n}", out + oval(0, 0, 7, 6, "#fff"), "0,0")
    p.save()
