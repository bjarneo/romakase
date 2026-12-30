"""Track 6, Breakfast Club: over the kitchen table, up to a toaster that throws its bread, and through the handle of a cup."""
from room import *

P = [(66, .8, 84), (8, .8, 86), (-50, .8, 83), (-104, .8, 74), (-134, .8, 36), (-128, .8, -8), (-104, 9, -46), (-64, 19.5, -65), (-20, 23.5, -67), (24, 23.5, -66), (62, 12, -62), (98, 2, -60),
     (134, .8, -36), (138, .8, 6), (106, .8, 20), (70, .8, 2), (36, .8, -14), (-2, .8, -12), (-34, .8, 6), (-34, .8, 32), (-4, .8, 46), (46, .8, 41), (104, .8, 40), (133, .8, 54), (130, .8, 78), (100, .8, 88)]
X0, X1, Z0, Z1 = -168, 168, -108, 110


def kitchen():
    """The room around the table, with the floor at y = -110."""
    F, A, B0, B1, T = -110, 420, -260, 380, 230
    parts = {}
    m = empty()
    m.add(patch((-A, T, B0), (2 * A, 0, 0), (0, 0, B1 - B0), 4, 4, 0xC4CCF0), patch((-A, F, B0), (0, 0, B1 - B0), (0, T - F, 0), 4, 4, 0xF0B98A), patch((A, F, B0), (0, T - F, 0), (0, 0, B1 - B0), 4, 4, 0xF0B98A))
    m.add(patch((A, F, B1), (-2 * A, 0, 0), (0, T - F, 0), 6, 4, 0xF0B98A))
    a0, a1, b0, b1 = -70, 110, 30, 170
    for x0, x1, y0, y1 in ((-A, a0, F, T), (a1, A, F, T), (a0, a1, F, b0), (a0, a1, b1, T)):
        m.add(patch((x0, y0, B0), (x1 - x0, 0, 0), (0, y1 - y0, 0), 6, 4, 0xF3C79C))
    parts["shell"] = m
    fl = empty()
    for i in range(14):
        for j in range(11):
            fl.add(patch((-A + i * 60, F + .1, B0 + j * 60), (0, 0, 60), (60, 0, 0), 1, 1, 0xF6EAD8 if (i + j) % 2 else 0x5C86B8))
    parts["floor"] = fl
    w = empty()
    mx, my = (a0 + a1) / 2, (b0 + b1) / 2
    for dx, dy, ww, hh in ((0, 73, 200, 12), (0, -73, 200, 12), (-93, 0, 12, 150), (93, 0, 12, 150), (0, 0, 7, 144), (0, 6, 184, 7)):
        w.add(rbox(ww, hh, 12, 2, WHITE, stand=False).move((mx + dx, my + dy, B0)))
    for s in (-1, 1):
        for k in range(7):
            w.add(rbox(13, 62 - k * 3, 5, 2, RED if k % 2 else WHITE).move((mx + s * (98 - k * 12.6), 112 + k * 3, B0 + 16)))
    w.add(tube([(mx - 116, 178, B0 + 16), (mx + 116, 178, B0 + 16)], 2.4, DARKWOOD, 8, 1))
    parts["window"] = w
    o = ball(40, 0xFFF6D8, 32, 20).shine(1.5).move((-60, 260, -900))
    rng = np.random.default_rng(8)
    for k in range(80):
        o.add(ball(rng.uniform(1.8, 3.6), 0xDDE8FF, 4, 3).shine(1.4).move((rng.uniform(-520, 560), rng.uniform(20, 680), -960)))
    parts["outside"] = o
    # The kitchen on the wall with the window.
    k = empty()
    mint = 0x6CC3B0
    for x in range(-390, 400, 78):
        k.add(rbox(74, 96, 74, 2, mint).move((x, F, B0 + 40)), rbox(62, 66, 3, 2, 0x86D6C4).move((x, F + 12, B0 + 78)), ball(3.4, YELLOW, 8, 6).move((x + 22, F + 68, B0 + 82)))
        if not a0 - 60 < x < a1 + 60:
            k.add(rbox(74, 84, 42, 2, mint).move((x, 90, B0 + 22)), rbox(62, 72, 3, 2, 0x86D6C4).move((x, 96, B0 + 44)), ball(3.4, YELLOW, 8, 6).move((x + 22, 106, B0 + 47)))
    k.add(rbox(800, 7, 82, 2, 0xE9D3B0, (10, 1, 1)).move((0, F + 96, B0 + 42)))
    y = F + 103
    k.add(lathe([(0, 0), (24, 0), (26, 6), (20, 30), (8, 38), (0, 38)], 18, RED, 40).move((-250, y, B0 + 44)), tube([(-272, y + 26, B0 + 44), (-250, y + 58, B0 + 44), (-228, y + 26, B0 + 44)], 2.6, INK, 7, 8), tube([(-228, y + 14, B0 + 44), (-210, y + 34, B0 + 44)], [5, 3], RED, 8, 2))
    for i, c in enumerate((YELLOW, TEAL, PINK)):
        k.add(lathe([(0, 0), (12, 0), (12, 24 + i * 4), (13, 26 + i * 4), (0, 28 + i * 4)], 14, c, 40).move((-150 + i * 30, y, B0 + 34)), ball(3, WHITE, 8, 5).move((-150 + i * 30, y + 30 + i * 4, B0 + 34)))
    for i in range(3):
        k.add(lathe([(0, 0), (9, 0), (12, 15), (0, 14)], 12, 0xD9704A, 40).move((150 + i * 34, y, B0 + 34)), *[ball((9, 7, 9), 0x5DBB63, 8, 5).move((150 + i * 34 + np.cos(q * 2.1) * 7, y + 20 + q * 4, B0 + 34 + np.sin(q * 2.1) * 7)) for q in range(4)])
    parts["cupboards"] = k
    f = rbox(130, 270, 90, 8, 0xF7E3B0, (2, 4, 1))
    f.add(rbox(4, 40, 5, 1.6, 0xD8DEEA).move((44, 130, 47)), rbox(4, 40, 5, 1.6, 0xD8DEEA).move((44, 190, 47)), rbox(128, 3, 3, .6, 0xD8C490).move((0, 176, 45)))
    f.add(rbox(38, 46, 1, .3, WHITE).move((-20, 100, 45.4)), flatcut(star(13, .5), ORANGE).move((-20, 126, 46.2)), flatcut(HEART * 6, RED).move((-34, 112, 46.2)))
    for i in range(6):
        f.add(slab(MARKS[i], 1, GAY[i]).move((-46 + (i % 3) * 17, 212 + (i // 3) * 22, 46), size=(6, 6, 2)))
    parts["fridge"] = f.move((-A + 54, F, 40), turn=90)
    for i, (x, z, turn) in enumerate(((-90, 170, 180), (70, 172, 180), (-220, 10, 90), (222, -10, -90))):
        c = empty()
        for s in (-1, 1):
            c.add(rbox(7, 120, 7, 2, [RED, YELLOW, TEAL, 0x5C86E0][i]).move((s * 34, -50, -8)))
        for q in range(3):
            c.add(rbox(66, 12, 5, 2.4, [RED, YELLOW, TEAL, 0x5C86E0][i]).move((0, 10 + q * 22, -8)))
        parts[f"chair{i}"] = c.move((x, 0, z), turn=turn)
    l = lathe([(66, 0), (62, 14), (38, 36), (12, 46), (0, 47)], 26, RED, 60)
    l.add(lathe([(64, .5), (60, 13), (36, 34), (0, 40)], 26, 0xFFF0CC, 60).around().shine(.5), ball(14, 0xFFF4D8, 14, 9).shine(2.6).move((0, 9, 0)), tube([(0, 46, 0), (0, 240, 0)], 1.6, INK, 6, 1))
    parts["lamp"] = l.move((10, 150, -10))
    c = can(34, 8, YELLOW, 28, 3).move((0, 0, -4), tip=90).add(disc(29, 28, 0xFFF9EA).move((0, 0, 4.4), tip=90), rbox(3, 20, 1, .4, INK).move((0, 0, 5), roll=40), rbox(3, 26, 1, .4, INK).move((0, 0, 5.4), roll=-60))
    parts["clock"] = c.move((A - 6, 130, 120), turn=-90)
    return parts


def toaster(c=0x6FC3E8):
    """Long along x. The two slots are open, and its top is at y = 21."""
    m = rbox(76, 19, 30, 6, c, (4, 2, 2)).move((0, 2, 0))
    m.add(rbox(80, 3, 31, 1.4, 0xE8EDF6, (4, 1, 1)).move((0, .6, 0)))
    m.add(lathe([(2.6, 0), (2.6, 1.6), (0, 2)], 12, 0xF7B733, 40).move(tip=90).move((26, 9, 15)), rbox(7, 3, 6, 1.2, INK).move((40.5, 11, 0)))
    m.add(tube([(-22, 7.6, 15.6), (-9, 4.2, 16.4), (4, 7.6, 15.6)], .9, INK, 6, 8))
    for x in (-18, 0):
        m.add(ball((2, 2.6, 1), WHITE, 10, 6).shine(.2).move((x, 13, 15.2)), ball((1.1, 1.5, .8), INK, 8, 5).move((x + .3, 13, 16)))
    for x in (-26, 8):
        m.add(ball((2.6, 1.5, .6), PINK, 8, 4).move((x, 9.4, 15.2)))
    return m


def toast(c=0xE9B262, crust=0xA8662C):
    q = np.array([(-6, 0), (6, 0), (6, 8.4), (7.4, 11), (6, 13.6), (3, 14.4), (-3, 14.4), (-6, 13.6), (-7.4, 11), (-6, 8.4)])
    m = slab(q, 2.6, crust, .5)
    for s in (1, -1):
        m.add(flatcut(q * .84 + V(0, 1.2), c).move((0, 0, 1.36 * s), turn=0 if s > 0 else 180))
    return m


def cup(c=0xF2608A, r=13, h=22):
    """Its handle points to -x."""
    m = lathe([(0, 0), (r * .7, 0), (r * .92, 3), (r, 9), (r, h), (r * .9, h), (r * .86, h - 3), (0, h - 3)], 22, c, 50)
    q = np.hypot(m.p[:, 0], m.p[:, 2])
    m.c = np.where(((m.p[:, 1] > h - 3.4) & (q < r * .88))[:, None], rgb(0x8A5230), m.c)
    m.c = np.where(((m.p[:, 1] > 8.9) & (m.p[:, 1] < h - .1) & (q > r * .95))[:, None], rgb(c), m.c)
    for k in range(7):
        a = k * 2 * PI / 7 + .2
        m.add(ball((1.7, 1.7, .4), WHITE, 8, 4).move((0, 12 + 3 * (k % 2), r + .1)).move(turn=np.degrees(a)))
    return m.add(tube([(-r + 1, h - 3, 0), (-r - 10, h + .5, 0), (-r - 19.5, h - 6, 0), (-r - 21.5, 6, 0), (-r - 21, -.8, 0)], 1.7, c, 8, 16))


def pancakes():
    m = lathe([(0, 0), (17, 0), (26, 2.6), (26.6, 3.4), (18, 1.6), (0, 1.4)], 24, WHITE, 60)
    m.add(ring(24, .5, 0x4F9BE8, 24, 4).move((0, 3.1, 0)))
    for k in range(5):
        m.add(lathe([(0, 0), (14, 0), (15.4, 1.2), (14, 2.5), (0, 2.7)], 18, 0xD9953F, 80).paint(lambda p, n: np.where((n[:, 1] > .8)[:, None], rgb(0xB9702A), rgb(0xF0C070))).move((np.sin(k * 2.2) * 1.4, 1.6 + k * 2.6, np.cos(k * 2.2) * 1.4)))
    m.add(rbox(6, 2.4, 5, .8, 0xFFE27A).move((0, 14.7, 0), turn=20))
    m.add(tube([(2, 14.9, 4), (6, 14.6, 12), (7, 10, 16), (7, 5, 16.4)], [2.4, 2, 1.5, 1.8], 0x9A4A18, 7, 8, flat=.5), tube([(-3, 14.9, 3), (-11, 14.6, 8), (-13.4, 9, 9.5)], [2.4, 1.8, 1.6], 0x9A4A18, 7, 7, flat=.5))
    for k in range(5):
        a = 2 + k * .8
        m.add(ball(2.2, 0x4A62D8 if k % 2 else RED, 9, 6).move((np.cos(a) * 20.5, 3.4, np.sin(a) * 20.5)))
    return m


def cereal_box(w=21, h=34, d=26):
    """A box without its ends: the road goes through it along z."""
    m = empty()
    for s in (-1, 1):
        m.add(rbox(1, h, d, .3, 0xF7B733, (1, 3, 3)).move((s * w / 2, 0, 0)))
        m.add(flatcut(star(9, .55), RED).move((s * (w / 2 + .56), 18, 0), turn=90 * s), ball((.5, 3, 3), WHITE, 10, 6).move((s * (w / 2 + .7), 19, 0)))
    m.add(rbox(w + 1, 1, d, .3, 0xF7B733, (2, 1, 2)).move((0, h, 0)))
    for s in (-1, 1):
        m.add(patch((-w / 2 * s, 15, s * d / 2), (w * s, 0, 0), (0, h - 15, 0), 2, 2, 0xF7B733), flatcut(star(7, .55), RED).move((0, 25, s * (d / 2 + .1)), turn=0 if s > 0 else 180))
        m.add(patch((w / 2 * s, 15, s * (d / 2 - .4)), (-w * s, 0, 0), (0, h - 15, 0), 1, 1, 0xB98A4A))
        for k in range(3):
            m.add(ring(1.8, .7, [RED, GREEN, YELLOW][k], 9, 4).move((-6 + k * 6, 18.4, s * (d / 2 + .4)), tip=90))
    return m


def egg(c=0xF7D9B0, cupc=0x5DBB9A):
    m = lathe([(0, 0), (6, 0), (3, 2), (2.4, 5), (6.6, 8), (7.4, 13), (6.6, 13), (0, 9)], 16, cupc, 50)
    m.add(lathe([(0, 7), (4, 8), (6.4, 12.5), (6, 17), (3.6, 21), (0, 22.6)], 14, c, 90))
    for s in (-1, 1):
        m.add(ball((.8, 1.2, .5), INK, 7, 5).move((s * 2.2, 17, 5.5)), ball((1.1, .7, .4), PINK, 6, 4).move((s * 3.7, 15.2, 5.2)))
    m.add(tube([(-1, 15.4, 6.2), (0, 14.8, 6.4), (1, 15.4, 6.2)], .25, INK, 4, 4), lathe([(4.6, 19), (4.8, 20.6), (2, 24.6), (0, 26)], 12, RED, 60), ball(1.6, WHITE, 8, 5).move((0, 26.4, 0)))
    return m


def jar(c=0xD8324A, lid=0xF2F2FA, h=22, r=9):
    m = lathe([(0, 0), (r * .92, 0), (r, 1.6), (r, h * .72), (r * .82, h * .84), (0, h * .84)], 16, c, 60).shine(.12)
    m.add(lathe([(r * .92, h * .82), (r * .96, h * .84), (r * .96, h), (0, h * 1.02)], 16, lid, 40), lathe([(r * 1.03, h * .2), (r * 1.03, h * .6)], 16, 0xFFF6E6, 40))
    return m.add(ball((3, 3, .6), c, 9, 5).move((0, h * .4, r * 1.03)))


def milk():
    m = rbox(18, 34, 18, 1, WHITE, (1, 2, 1))
    m.add(slab([(-9, 0), (9, 0), (0, 9)], 18, WHITE, .2).move((0, 33.6, 0)), rbox(1.4, 5, 18, .5, 0x4F9BE8).move((0, 41, 0)))
    for k, turn in enumerate((0, 90, 180, 270)):
        m.add(patch((-9, 1.4, 9.06), (18, 0, 0), (0, 9, 0), 2, 1, 0x4F9BE8).move(turn=turn))
        m.add(flatcut(circle(5, 14), 0x4F9BE8).move((0, 21, 9.06)).move(turn=turn), flatcut(MOON * 3.4, WHITE).move((0, 21, 9.2)).move(turn=turn))
    return m


def banana():
    m = tube([(-15, 7, 0), (-10, 2.6, 0), (0, .4, 0), (10, 2.6, 0), (16, 8, 0)], [1.2, 3, 3.6, 3, 1], 0xFFD84A, 7, 14)
    m.c = np.where((np.abs(m.p[:, 0]) > 14)[:, None], rgb(0x7A5A24), m.c)
    m.p[:, 1] -= m.p[:, 1].min()
    return m


def spoon(long=40):
    m = tube([(0, 1.2, 0), (0, 2.6, long * .4), (0, 1.4, long * .68)], [1.4, 1.0, .8], 0xDCE4F0, 7, 6, flat=.6)
    return m.add(ball((4.6, 1.6, 7), 0xDCE4F0, 12, 6).move((0, 1.4, long * .82)))


if __name__ == "__main__":
    r = Road(P)
    a = r.at_point
    t = Track(6, r, surface=0xF0C27C, line=0xFFF3DC, dash=0xFFF3DC, walls=(0x7A4326, 0xFFEBD0), side=0xB9803F, thick=1.1)
    t.island = True
    t.start = 18
    t.low = .16
    r.jump(a[9] + 14, 2.0, 12, 8)
    w = t.short(a[16] + 26, a[20] + 26, 1, [(-15, .8, 4), (-18.5, .8, 20), (-8, .8, 34)], 4.6)
    t.around(kitchen(), (0, 20, 0))

    top = rbox(X1 - X0, 9, Z1 - Z0, 3, 0xF4EDE0, (5, 1, 3)).move(((X0 + X1) / 2, -9.05, (Z0 + Z1) / 2))
    top.f = top.f[top.n[top.f].mean(1)[:, 1] < .9]
    t.put(top.tidy())
    n = 46
    for (x0, z0, x1, z1) in ((X0, Z1, X1, Z1), (X1, Z1, X1, Z0), (X1, Z0, X0, Z0), (X0, Z0, X0, Z1)):
        d = V(x1 - x0, 0, z1 - z0)
        out = unit(np.cross(d, V(0, 1, 0))) * -1
        p, f, c = [], [], []
        for i in range(n + 1):
            q = V(x0, 0, z0) + d * i / n
            wave = np.sin(i * 1.5) * 1.6
            for y, k in ((.05, 0), (-3, 1.4), (-24 - 3 * np.sin(i * .7), 3 + wave)):
                p.append(q + out * k + V(0, y, 0))
                c.append(rgb(0xF4F0E8) if (i // 3) % 2 else rgb(0xF2A0A8))
        for i in range(n):
            for j in range(2):
                k = i * 3 + j
                f += [(k, k + 1, k + 4), (k, k + 4, k + 3)]
        g = Mesh(p, f, np.tile(out, (len(p), 1)), np.array(c)).flat()
        if (g.n @ out).mean() < 0:
            g.around()
        t.put(g)

    t.put(toaster(), (-20, 0, -67))
    for i, x in enumerate((-40, -2)):
        t.part(f"toast{i}", toast(), V(x, 5, -84 if i == 0 else -50.5))
    t.mark("toast", *r.spot(a[8] - 20, 3), *r.spot(a[8] + 18, -3))

    def stack(h, k):
        m, y = empty(), 0.0
        while y < h - .2:
            q = min(4.2, h - y)
            if h - y - q < 2:
                q = h - y
            m.add(rbox(16, q, 13, 1.3, [0xE2A85A, 0xD99A4A][int(y) % 2], (1, 1, 1)).move((0, y, 0), turn=(k * 41 + int(y) * 13) % 21 - 10))
            y += q
        return m
    t.props(stack, 15, 2.2, wide=8, skip=((a[7] + 6, a[9] + 14),))
    f = a[1] + 14
    t.put(cereal_box(), r.spot(f, 0, -.8), r.turn(f))
    r.under(f - 14, f + 14, 13.5)
    f = 55
    t.put(cup(), V(6.5, 0, 18))
    w.under(40, 72, 14)
    t.put(pancakes(), (-88, 0, 26), 40)
    t.put(egg(), (62, 0, 22), 200)
    t.put(milk(), (60, 0, -92), 24)
    t.put(jar(), (112, 0, -14), 30)
    t.put(jar(0xF7A93A, 0x5DBB63, 18, 8), (98, 0, -28), -20)
    t.put(jar(0xC87A2E, YELLOW, 26, 8.5), (-150, 0, -60), 60)
    t.mid(banana(), (156 - 10, 0, -84), 30)
    t.mid(ball(11, 0xFF9A3A, 16, 10).move((0, 10.6, 0)).add(tube([(0, 21, 0), (0, 23, .4)], .7, 0x6A8A3A, 5, 1)), (118, 0, -92))
    t.mid(ball(10.5, 0xFF9A3A, 16, 10).move((0, 10, 0)).add(tube([(0, 20, 0), (0, 22, .4)], .7, 0x6A8A3A, 5, 1)), (100, 0, -98))
    t.mid(spoon(), (-116, 0, 20), 10)
    t.mid(spoon(44), (40, 0, 66), 96)
    for k in range(4):
        t.mid(rbox(6, 6, 6, .8, WHITE), (-60 + (k % 3) * 7.4, 6 if k == 3 else 0, 60 - (k % 2) * 3), k * 25)
    t.keep.append((-52, 58, 14))
    berry = lambda c: ball(2.6, c, 9, 6).move((0, 2.3, 0)).add(ball((1.1, .4, 1.1), INK if c != RED else GREEN, 6, 3).move((0, 4.7, 0)))
    hoop = lambda c: ring(2.1, .95, c, 10, 5).move((0, .9, 0))
    t.scatter([hoop(RED), berry(0x4A62D8), hoop(YELLOW), berry(RED), hoop(GREEN), rbox(4, 4, 4, .6, WHITE), hoop(ORANGE), berry(0x5A54C8)], 34, 5, inside=(X0 + 5, Z0 + 5, X1 - 5, Z1 - 5), near=9.2)

    for f in (a[2] + 20, a[11] + 2, a[21] - 4):
        t.box_row(f)
    t.box_row(80, 1, w)
    t.pad(a[5] + 14)
    t.pad(a[9] + 2)
    t.pad(a[15] - 6)
    t.star(58, 0, 1.4, w)
    t.star(a[4] + 6, 4)
    t.star(a[8] - 5, 3, 4.6)
    t.star(a[13] + 10, -4)
    t.star(a[23], 4)

    def paint(x, z):
        u, v = np.floor(x / 9) % 2, np.floor(z / 9) % 2
        s = u + v
        weave = 1 + .03 * np.sin(x * 5) * np.sin(z * 5)
        c = np.stack([rgb(0xFBF5EA), rgb(0xF3B3B4), rgb(0xE07A82)])[s.astype(int)]
        for x0, z0, rr in ((-4, 62, 7), (120, 66 - 30, 6), (-120, -80, 8)):
            d = np.hypot(x - x0 + 1.5 * np.sin(z), z - z0 + 1.2 * np.sin(x * 1.3))
            c = np.where((d < rr)[..., None], rgb(0xC8344A), c)
        return c * weave[..., None]
    t.floor(X0 + 2, Z0 + 2, X1 - 2, Z1 - 2, paint, 0, 1536)
    l = Light(0x5262A8, 1.0, 1.55)
    if not t.plan_only:
        l.sun((-.14, .5, -.85), 0xBCD0FF, 1.3, 2.5)
        l.spot((10, 158, -10), (10, 0, -10), 0xFFDCA0, .95, 116, .8, 18)
        l.point((-120, 60, 40), 0xFFB4C8, .22, 70, 8)
        l.point((130, 60, 40), 0x9FD0FF, .24, 70, 8)
        l.area((300, 120, 100), (0, -40, 0), 0xFFD0A0, .14, 120)
    t.build(l)
