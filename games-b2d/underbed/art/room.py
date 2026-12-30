"""The bedroom at night: its walls, its window with the moon, and its large furniture. One unit is one centimetre.

The room gives each track its light and its shadows, and the picture that stands far away around the track.
The floor is at y = 0. The bed stands at the left wall, the window is in the wall at z = 210, and the door in the wall at z = -210.
"""
from kit import *
from toys import *

X, Z, TOP = 230, 210, 265
WALL, WALL2, SKIRT, CEILING = 0x6F86C9, 0x8C7BC8, 0xF1E6D6, 0xB9C2E6
WINDOW = (20, 150, 62, 205)  # x0, x1, y0, y1


def shell(window=True):
    """Floor, ceiling and four walls. The window is a real hole, so the moon shines through it."""
    m = empty()
    x0, x1, y0, y1 = WINDOW
    m.add(patch((-X, TOP, -Z), (2 * X, 0, 0), (0, 0, 2 * Z), 6, 6, CEILING))
    m.add(patch((-X, 0, -Z), (0, 0, 2 * Z), (0, TOP, 0), 8, 6, WALL), patch((X, 0, -Z), (0, TOP, 0), (0, 0, 2 * Z), 6, 8, WALL))
    m.add(patch((-X, 0, -Z), (0, TOP, 0), (2 * X, 0, 0), 6, 8, WALL2))
    for a, b, c, d in ((-X, x0, 0, TOP), (x1, X, 0, TOP), (x0, x1, 0, y0), (x0, x1, y1, TOP)):
        m.add(patch((a, c, Z), (b - a, 0, 0), (0, d - c, 0), 4, 4, WALL2))
    for a, b in (((-X, -Z), (X, -Z)), ((-X, Z), (X, Z)), ((-X, -Z), (-X, Z)), ((X, -Z), (X, Z))):
        a, b = V(a[0], 0, a[1]), V(b[0], 0, b[1])
        d = b - a
        m.add(rbox(abs(d[0]) + 3, 10, abs(d[2]) + 3, .6, SKIRT).move((a + b) / 2))
    # Dots and stars on the wall paper.
    rng = np.random.default_rng(4)
    for x in range(-210, 220, 30):
        for y in range(28, 250, 30):
            o = 15 if (y // 30) % 2 else 0
            if not (x0 - 16 < x + o < x1 + 16 and y0 - 16 < y < y1 + 16):
                m.add(slab(star(4.2, .5), .3, 0xA99BE0).move((x + o, y, Z - .4), turn=180))
            m.add(slab(star(4.2, .5), .3, 0xA99BE0).move((x + o, y, -Z + .4)))
            m.add(slab(circle(3, 8), .3, 0x8FA4E2).move((-X + .4, y, x + o), turn=90))
            m.add(slab(circle(3, 8), .3, 0x8FA4E2).move((X - .4, y, x + o), turn=-90))
    # Stars that shine on the ceiling.
    for k in range(46):
        r = rng.uniform(4, 9)
        m.add(slab(star(r, .5), .4, 0xC8FFA0).shine(1.1).move((rng.uniform(-X + 15, X - 15), TOP - .6, rng.uniform(-Z + 15, Z - 15)), tip=90, turn=rng.uniform(0, 70)))
    m.add(slab(MOON * 20, .4, 0xE8FFB0).shine(1.1).move((-20, TOP - .7, 30), tip=90))
    return m


def window():
    """The frame, the curtains, and what is outside: the moon, the stars and some roofs."""
    x0, x1, y0, y1 = WINDOW
    mx, my, w, h = (x0 + x1) / 2, (y0 + y1) / 2, x1 - x0, y1 - y0
    m = empty()
    for a, b, c, d in ((mx, y0 - 3, w + 16, 8), (mx, y1 + 3, w + 16, 8), (x0 - 3, my, 8, h + 10), (x1 + 3, my, 8, h + 10)):
        m.add(rbox(c, d, 9, 1, SKIRT, stand=False).move((a, b, Z)))
    m.add(rbox(5, h, 4, .6, SKIRT, stand=False).move((mx, my, Z)), rbox(w, 5, 4, .6, SKIRT, stand=False).move((mx, my + 12, Z)))
    m.add(rbox(w + 34, 4, 22, 1, SKIRT).move((mx, y0 - 9, Z - 9)))
    m.add(tube([(x0 - 34, y1 + 16, Z - 9), (x1 + 34, y1 + 16, Z - 9)], 1.6, DARKWOOD, 8, 2))
    for s in (-1, 1):
        q = []
        out = mx + s * (w / 2 + 12)
        n = 22
        for i in range(n + 1):
            t = i / n
            q.append((out + s * (t - .5) * 34, 5 * np.sin(t * 20)))
        rows = [(y1 + 15, 1.0), (y1 - 40, .95), (y0 + 20, .62), (y0 - 4, .8), (y0 - 34, .95)]
        p, f, c = [], [], []
        for r, (y, k) in enumerate(rows):
            for x, z in q:
                p.append((out + (x - out) * k + s * (1 - k) * 12, y, Z - 10 + z * k))
                c.append(mix(0xF0785A, 0xF7B267, .5 + .5 * np.sin(x * .9)))
        for r in range(len(rows) - 1):
            for i in range(n):
                a = r * (n + 1) + i
                f += [(a, a + 1, a + n + 2), (a, a + n + 2, a + n + 1)]
        g = Mesh(p, f, np.tile(V(0, 0, -1), (len(p), 1)), np.array(c)).flat()
        m.add(g)
    return m


def outside():
    m = ball(30, 0xFFF6D8, 32, 20).shine(1.5).move((-60, 330, 640))
    rng = np.random.default_rng(9)
    for k in range(150):
        a, b = rng.uniform(-.9, .9), rng.uniform(.02, .75)
        m.add(ball(rng.uniform(.9, 2.2), 0xDDE8FF, 4, 3).shine(1.4).move((np.sin(a) * 900 + 60, b * 760, 210 + np.cos(a) * 700)))
    for x, w, h in ((-160, 160, 40), (0, 120, 70), (120, 150, 50), (260, 140, 80), (-300, 150, 80)):
        m.add(rbox(w, h, 60, 1, 0x2A3160).move((x, 0, 640)))
        m.add(slab([(-w * .56, 0), (w * .56, 0), (0, w * .4)], 64, 0xDDE6FF).move((x, h, 640)))
        m.add(rbox(14, 16, 2, .3, 0xFFC860).shine(1.2).move((x + w * .2, h * .5, 608)))
    return m


def plank(w, h, d, c, parts=4):
    """A board that one sees from below: its lower side and its two long sides."""
    m = patch((-w / 2, 0, -d / 2), (w, 0, 0), (0, 0, d), parts, 1, c)
    return m.add(patch((-w / 2, 0, d / 2), (w, 0, 0), (0, h, 0), parts, 1, c), patch((w / 2, 0, -d / 2), (-w, 0, 0), (0, h, 0), parts, 1, c))


def bed(legs=True):
    """The bed over the first track: x from -205 to -45, z from -110 to 110."""
    m = empty()
    x0, x1, z0, z1 = -205, -45, -112, 112
    mx = (x0 + x1) / 2
    wood = 0xC98A54
    if legs:
        for x in (x0 + 5, x1 - 5):
            for z in (z0 + 5, z1 - 5):
                m.add(lathe([(0, 0), (4.4, 0), (5, 3), (4.2, 8), (6.2, 26), (6.4, 40), (0, 40)], 12, wood, 40).move((x, 0, z)))
    for x in (x0, x1):
        m.add(rbox(6, 16, z1 - z0, 1.4, wood, (1, 1, 6)).cut(lambda q: q[:, 1] < 15).move((x, 36, 0)))
    for z in (z0, z1):
        m.add(rbox(x1 - x0, 16, 6, 1.4, wood, (5, 1, 1)).cut(lambda q: q[:, 1] < 15).move((mx, 36, z)))
    for k in range(13):
        m.add(plank(x1 - x0 - 6, 2, 9, 0xF0CFA0, 6).move((mx, 41, z0 + 14 + k * (z1 - z0 - 28) / 12)))
    m.add(patch((x0 + 2, 43.5, z0 + 3), (x1 - x0 - 4, 0, 0), (0, 0, z1 - z0 - 6), 5, 8, 0x9DB4F0))
    return m


def bed_top():
    m = empty()
    x0, x1, z0, z1 = -205, -45, -112, 112
    mx = (x0 + x1) / 2
    m.add(rbox(x1 - x0, 58, 8, 6, 0xC98A54).move((mx, 48, z0 - 3)), rbox(x1 - x0, 90, 8, 8, 0xC98A54).move((mx, 48, z1 + 3)))
    m.add(rbox(x1 - x0 + 4, 14, 150, 6, 0xE8604A, (4, 1, 4)).move((mx, 60, -30)))
    m.add(rbox(66, 18, 40, 9, 0xFAF6F0).move((mx - 36, 62, 78)), rbox(66, 18, 40, 9, 0xF7D8A0).move((mx + 36, 62, 78)))
    return m


def blanket():
    """The edge of the blanket that hangs down beside the bed, with stars on it."""
    m = empty()
    n = 34
    p, f, c = [], [], []
    for i in range(n + 1):
        z = -104 + i * 150 / n
        w = np.sin(i * 1.1) * 2.6
        low = 19 + 5 * np.sin(i * .37 + 1) + 2 * np.sin(i * 1.3)
        for y, k in ((74, 0), (52, .6), (low, 1)):
            p.append((-41 + w * k, y, z))
            c.append(rgb(0xE8604A) if y > low + 1 else rgb(0xF7C948))
    for i in range(n):
        for r in range(2):
            a = i * 3 + r
            f += [(a, a + 1, a + 4), (a, a + 4, a + 3)]
    g = Mesh(p, f, np.tile(V(1, 0, 0), (len(p), 1)), np.array(c)).flat()
    return m.add(g, g.copy().around())


def desk():
    m = empty()
    w, d = 190, 90
    m.add(rbox(w, 6, d, 1.5, 0xE0AE72, (4, 1, 2)).move((0, 72, 0)))
    for x in (-w / 2 + 8, w / 2 - 8):
        for z in (-d / 2 + 8, d / 2 - 8):
            m.add(rbox(8, 72, 8, 1, 0xC98A54).move((x, 0, z)))
    m.add(rbox(50, 50, d - 10, 1.5, 0xF6EAD0).move((w / 2 - 34, 22, 0)))
    for y in (26, 43, 59):
        m.add(rbox(44, 13, 2, .6, 0x5DBB9A).move((w / 2 - 34, y, d / 2 - 4)), ball(2, YELLOW, 8, 6).move((w / 2 - 34, y + 7, d / 2 - 1)))
    return m


def desk_lamp(c=RED):
    m = lathe([(0, 0), (14, 0), (14, 2), (10, 4), (0, 5)], 18, c, 40)
    m.add(tube([(0, 4, 0), (-10, 34, 0)], 1.4, 0xD8D8E8, 8, 1, soft=False), tube([(-10, 34, 0), (12, 60, 0)], 1.4, 0xD8D8E8, 8, 1, soft=False), ball(2.6, c, 8, 6).move((-10, 34, 0)))
    m.add(lathe([(13, -12), (11, -4), (6, 5), (0, 7)], 16, c, 60).move((18, 58, 0), roll=28), ball(6, 0xFFF0C0, 12, 8).shine(3).move((21, 52, 0)))
    return m


def shelf(w=150, h=200, d=36, seed=2):
    """A shelf with books and toys. Its front looks to +z."""
    m = empty()
    wood = 0xD9A566
    for x in (-w / 2, w / 2):
        m.add(rbox(4, h, d, .8, wood, (1, 4, 1)).move((x, 0, 0)))
    m.add(patch((-w / 2, 0, -d / 2 + 1), (w, 0, 0), (0, h, 0), 3, 4, 0xB98048))
    rng = np.random.default_rng(seed)
    rows = 5
    for r in range(rows + 1):
        y = r * (h - 4) / rows
        m.add(rbox(w, 4, d, .8, wood, (3, 1, 1)).move((0, y, 0)))
        if r == rows:
            break
        x = -w / 2 + 6
        while x < w / 2 - 10:
            if rng.random() < .12:
                x += rng.uniform(8, 16)
                continue
            t, hh = rng.uniform(3, 7), rng.uniform(20, 32)
            m.add(rbox(t, hh, d * .7, .6, GAY[rng.integers(8)]).move((x + t / 2, y + 4, 2), roll=-8 if rng.random() < .08 else 0))
            x += t + .4
    return m


def wardrobe():
    m = rbox(120, 210, 60, 3, 0xF1E2C6, (3, 4, 1))
    for s in (-1, 1):
        m.add(rbox(52, 180, 3, 1.5, 0xF9F1E0).move((s * 28, 20, 30)), ball(3.4, YELLOW, 10, 7).move((s * 7, 105, 34)))
        m.add(slab(HEART * 9, 1, 0xF07BA8).move((s * 28, 160, 32)))
    return m


def door():
    """The door is open a little, and warm light comes in."""
    m = empty()
    for x in (-48, 48):
        m.add(rbox(9, 208, 8, 1, SKIRT).move((x, 0, 0)))
    m.add(rbox(105, 9, 8, 1, SKIRT).move((0, 204, 0)))
    m.add(patch((-44, 0, .6), (88, 0, 0), (0, 204, 0), 1, 3, 0xFFC878).shine(1.0))
    leaf = rbox(88, 203, 4, 1, 0xF6EAD0)
    for y in (24, 112):
        for x in (-20, 20):
            leaf.add(rbox(30, 70, 1.4, .6, 0xE6D6B8).move((x, y, 2.2)))
    leaf.add(ball(3.6, YELLOW, 10, 7).move((34, 98, 6)))
    m.add(leaf.move((44, 0, 0)).move((-44, 0, 3), turn=-24))
    return m


def globe():
    m = lathe([(0, 0), (12, 0), (12, 2), (3, 4), (2, 12), (0, 12)], 14, DARKWOOD, 40)
    b = ball(16, 0x4A9BE0, 20, 12)
    k = noise(b.p, 11, 5)
    b.c = np.where((k > .12)[:, None], rgb(0x6CC46A), rgb(0x3F8FE0))
    return m.add(b.move((0, 30, 0)), tube([(0, 12, 0), (-14, 18, 0), (-19, 30, 0), (-12, 45, 0), (0, 48, 0)], 1.1, 0xE8B84A, 6, 10))


def furniture(but=()):
    """All that stands in the room, but the names in `but`."""
    parts = {
        "window": window(), "outside": outside(),
        "bed": join(bed(), blanket()), "bed_top": bed_top(),
        "desk": join(desk(), desk_lamp().move((-60, 78, -14)), globe().move((52, 78, -10)), rbox(24, 5, 30, .6, RED).move((-10, 78, 10), turn=12), rbox(20, 5, 28, .6, TEAL).move((-9, 83, 10), turn=-7)).move((X - 52, 0, 40), turn=-90),
        "shelf": shelf().move((60, 0, -Z + 20)),
        "wardrobe": wardrobe().move((-60, 0, Z - 32), turn=180),
        "door": door().move((-120, 0, -Z + 2)),
        "bear": bear(52).move((X - 40, 0, -120), turn=-60),
        "table": join(rbox(44, 5, 40, 1, 0xE0AE72).move((0, 48, 0)), rbox(38, 44, 34, 1, 0xF6EAD0).move((0, 4, 0)), ball(2, YELLOW, 8, 6).move((0, 28, 18))).move((-180, 0, 140), turn=90),
        "lamp": mushroom_lamp(30, 16).move((-180, 53, 140)),
    }
    return {k: v for k, v in parts.items() if k not in but}


def wooden(xx, zz, plank=17.0, c=(0xB98455, 0xC48F5E, 0xAD794C, 0xCB9A68)):
    """A floor of long wooden boards."""
    row = np.floor(zz / plank)
    off = (row * 71.3) % 97
    piece = np.floor((xx + off) / 96)
    k = _pick(row, piece, 4)
    tones = np.stack([rgb(q) for q in c])
    out = tones[k]
    grain = noise(np.stack([xx * .12 + row * 9, zz * 1.9, 0 * xx], -1), 1.0, 2) * .5 + noise(np.stack([xx * .03, zz * .5, row], -1), 1.0, 4) * .5
    out = out * (1 + .07 * grain[..., None])
    edge = np.minimum((zz / plank) % 1, 1 - (zz / plank) % 1) * plank
    end = np.minimum(((xx + off) / 96) % 1, 1 - ((xx + off) / 96) % 1) * 96
    gap = np.minimum(edge, end)
    return out * (1 - .45 * np.clip(1 - gap / .5, 0, 1))[..., None]


def _pick(a, b, n):
    q = np.sin(a * 12.9898 + b * 78.233) * 43758.5453
    return (np.floor((q - np.floor(q)) * n)).astype(int) % n


class Place:
    """The room in another size, turned, and with its point `at` in the middle of a track."""

    def __init__(s, at=(0, 0, 0), size=1.0, turn=0.0):
        s.at, s.size, s.turn = V(*at), size, turn

    def __call__(s, m):
        if isinstance(m, dict):
            return {k: s(v) for k, v in m.items()}
        if isinstance(m, Mesh):
            return m.move(-s.at).move(size=s.size, turn=s.turn)
        return s.way(V(*m) - s.at) * s.size

    def way(s, d):
        a = np.radians(s.turn)
        d = V(*d)
        return V(d[0] * np.cos(a) + d[2] * np.sin(a), d[1], -d[0] * np.sin(a) + d[2] * np.cos(a))


def moonlight(l, strong=1.0, p=Place(), lamp=1.0):
    """The light of the whole room: the moon through the window, the lamp, the door, and a blue night from all sides."""
    l.sun(p.way((-.24, .62, .75)), 0xB4CCFF, 2.0 * strong, 2.0)
    x0, x1, y0, y1 = WINDOW
    k = p.size
    l.area(p(((x0 + x1) / 2, (y0 + y1) / 2, Z - 12)), p((0, 0, -40)), 0x86A6FF, .42 * strong, 100 * k)
    l.point(p((-180, 74, 140)), 0xFFB45C, .24 * lamp, 100 * k, 8 * k)
    l.area(p((-120, 110, -Z + 14)), p((-90, 0, 40)), 0xFFB45E, .10, 60 * k)
