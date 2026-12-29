"""Track 5, Bath Tub Edge: around the edge of a bath tub, down to mats that swim on the water, and over a whale that blows."""
from room import *

W = -13.0
P = [(56, .8, 76), (4, .8, 78), (-52, .8, 76), (-104, .8, 62), (-128, .8, 18), (-116, .8, -36), (-72, .8, -70), (-24, .8, -75), (18, .8, -69), (54, -2.4, -48), (84, W + 2, -32), (86, W + 1.4, -8), (60, W + 1.4, 3),
     (22, W + 1.4, -6), (-22, W + 1.4, -30), (-66, W + 1.4, -26), (-74, W + 1.4, 10), (-36, W + 1.4, 32), (14, W + 1.4, 36), (62, W + 5, 34), (106, -.5, 32), (128, .8, 52), (104, .8, 74)]
TILE, TILE2, PORCELAIN = 0x7FC4DC, 0x5DA6CC, 0xFBF7FF


def loop(rx, rz, r, n=9):
    """A rectangle with round corners, against the clock when one looks from above to -y."""
    out = []
    for cx, cz, a0 in ((rx - r, rz - r, 0), (-(rx - r), rz - r, 90), (-(rx - r), -(rz - r), 180), (rx - r, -(rz - r), 270)):
        for a in np.linspace(a0, a0 + 90, n):
            out.append((cx + r * np.cos(np.radians(a)), cz + r * np.sin(np.radians(a))))
    return np.array(out)


def rings(rows, c):
    """A surface through loops: each row is (loop, height)."""
    n = len(rows[0][0])
    p = np.concatenate([np.c_[q[:, 0], np.full(n, y), q[:, 1]] for q, y in rows])
    f = []
    for r in range(len(rows) - 1):
        for i in range(n):
            j = (i + 1) % n
            a, b = r * n, (r + 1) * n
            f += [(a + i, b + i, b + j), (a + i, b + j, a + j)]
    m = Mesh(p, f, np.zeros_like(p), c)
    g = np.cross(m.p[m.f[:, 1]] - m.p[m.f[:, 0]], m.p[m.f[:, 2]] - m.p[m.f[:, 0]])
    for k in range(3):
        np.add.at(m.n, m.f[:, k], g)
    m.n = unit(m.n)
    return m


def tub():
    m = rings([(loop(128, 80, 50), -78), (loop(142, 90, 54), -30), (loop(146, 93, 56), -4), (loop(147, 94, 57), -1), (loop(144, 91, 55), 0), (loop(114, 62, 40), 0), (loop(111, 59, 38), -1.4), (loop(108, 56, 37), -6), (loop(104, 52, 36), W - 3)], PORCELAIN)
    # It must look out at its outer side and up at its edge.
    if m.n[4 * 36 + 3][1] < 0:
        m.around()
    return m


def bathroom():
    """The room around the tub, with the floor at y = -78."""
    F, X_, Z0_, Z1_, T = -78, 300, -100, 330, 190
    parts = {}
    m = empty()
    m.add(patch((-X_, F, Z0_), (0, 0, Z1_ - Z0_), (2 * X_, 0, 0), 8, 8, 0xD9CFEA), patch((-X_, T, Z0_), (2 * X_, 0, 0), (0, 0, Z1_ - Z0_), 4, 4, 0xC9D4F4))
    for o, u in (((-X_, F, Z0_), (0, 0, Z1_ - Z0_)), ((X_, F, Z1_), (0, 0, Z0_ - Z1_))):
        m.add(patch(o, u, (0, T - F, 0), 4, 4, 0x7FB4E0))
    m.add(patch((X_, F, Z1_), (-2 * X_, 0, 0), (0, T - F, 0), 6, 4, 0x7FB4E0))
    # The wall with the window, which is a round hole for the moon: four parts around a square.
    a0, a1, b0, b1 = -196, -96, 40, 140
    for x0, x1, y0, y1 in ((-X_, a0, F, T), (a1, X_, F, T), (a0, a1, F, b0), (a0, a1, b1, T)):
        m.add(patch((x1, y0, Z0_), (x0 - x1, 0, 0), (0, y1 - y0, 0), 6, 4, 0x7FB4E0))
    parts["shell"] = m
    tiles = empty()
    rng = np.random.default_rng(3)
    for i, x in enumerate(np.arange(-X_ + 9, X_, 18)):
        for j, y in enumerate(np.arange(F + 9, 70, 18)):
            if not (a0 - 14 < x < a1 + 14 and y > b0 - 14):
                c = [0x8FD0E4, 0x7FC4DC, 0x9ADAE8][rng.integers(3)]
                if (i * 3 + j * 5) % 17 == 0:
                    c = 0xFFD28A
                tiles.add(rbox(16.6, 16.6, 1.6, .5, c, stand=False).move((x, y, Z0_ + .5)))
    tiles.add(rbox(2 * X_, 6, 4, 1, 0xF7B267, stand=False).move((0, 82, Z0_ + 1)))
    parts["tiles"] = tiles
    w = empty()
    mx, my = (a0 + a1) / 2, (b0 + b1) / 2
    for dx, dy, ww, hh in ((0, 53, 116, 9), (0, -53, 116, 9), (-53, 0, 9, 110), (53, 0, 9, 110), (0, 0, 5, 104), (0, 0, 104, 5)):
        w.add(rbox(ww, hh, 9, 1.4, WHITE, stand=False).move((mx + dx, my + dy, Z0_)))
    w.add(rbox(130, 5, 20, 1, WHITE).move((mx, b0 - 10, Z0_ + 9)))
    parts["window"] = w
    o = ball(34, 0xFFF6D8, 32, 20).shine(1.5).move((-176, 210, -560))
    for k in range(90):
        o.add(ball(rng.uniform(1.2, 2.6), 0xDDE8FF, 4, 3).shine(1.4).move((rng.uniform(-620, 160), rng.uniform(40, 520), -620)))
    parts["outside"] = o
    # The basin with a mirror and a lamp, at the right wall.
    b = join(lathe([(0, 0), (9, 0), (7, 10), (7, 60), (0, 60)], 14, PORCELAIN, 40), lathe([(6, 58), (26, 66), (32, 78), (30, 80), (26, 78), (0, 66)], 22, PORCELAIN, 60))
    b.add(tube([(0, 78, -26), (0, 96, -24), (0, 96, -8), (0, 91, -6)], 2, 0xF0C45A, 8, 8), can(6, 13, TEAL, 12, .6).move((22, 79, -14)), pencil(26, RED, .9).move(tip=-80).move((22, 92, -14)), pencil(26, BLUE, .9).move(tip=-76, turn=60).move((22, 92, -14)))
    b.add(can(38, 3, 0xF7B267, 28, 1).move((0, 132, -30), tip=90), disc(34, 28, 0xBFD8FF).shine(.25).move((0, 132, -26.6), tip=90))
    for s in (-1, 1):
        b.add(ball(7, 0xFFE8B0, 12, 8).shine(2.2).move((s * 40, 150, -26)))
    parts["basin"] = b.move((X_ - 34, F, 130), turn=-90)
    # Towels, a basket, a plant and a door.
    t = tube([(-60, 0, 0), (60, 0, 0)], 2, 0xF0C45A, 8, 1)
    for x, c, d in ((-34, 0xF2608A, WHITE), (24, 0x5DBB9A, 0xFFE9A8)):
        for y in range(9):
            t.add(rbox(46, 9.2, 3, 1, c if y % 3 else d).move((x, -8 - y * 9, 3)))
    parts["towels"] = t.move((-X_ + 6, 84, 110), turn=90)
    parts["basket"] = join(lathe([(0, 0), (28, 0), (34, 56), (30, 56), (0, 50)], 18, 0xD9A05A, 40), *[ball((13, 9, 12), GAY[k * 2], 10, 6).move((np.cos(k * 1.6) * 14, 56, np.sin(k * 1.6) * 14)) for k in range(4)]).move((-X_ + 50, F, 280))
    d = join(rbox(104, 220, 6, 1, WHITE), rbox(92, 210, 4, 1, 0xF7D9A0).move((0, 0, 3)), ball(4, YELLOW, 10, 7).move((36, 100, 9)))
    parts["door"] = d.move((90, F, Z1_ - 4), turn=180)
    mat = rbox(150, 3, 74, 1.4, 0xF2A0B8, (6, 1, 3))
    parts["mat"] = mat.move((0, F, 150))
    return parts


def taps(c=0xF6C452):
    """Two wheels and a large tap. The water falls at +z."""
    m = lathe([(0, 0), (13, 0), (13, 2), (8, 5), (6.4, 18), (0, 18)], 16, c, 40)
    m.add(tube([(0, 14, 0), (0, 40, 1), (0, 47, 12), (0, 42, 26), (0, 35, 28)], [6, 5.6, 5.4, 5.2, 5.6], c, 14, 14, soft=False))
    for s in (-1, 1):
        m.add(lathe([(0, 0), (6, 0), (5, 4), (3, 12), (0, 12)], 12, c, 40).move((s * 22, 0, 0)))
        for k in range(4):
            a = k * PI / 2 + .4
            m.add(tube([(0, 0, 0), (np.cos(a) * 9, 0, np.sin(a) * 9)], 1.5, c, 7, 1).move((s * 22, 14, 0)), ball(2.3, c, 8, 6).move((s * 22 + np.cos(a) * 9, 14, np.sin(a) * 9)))
        m.add(ball((3, 1.6, 3), RED if s < 0 else BLUE, 10, 5).shine(.3).move((s * 22, 15.6, 0)))
    return m


def bottle(c, cap, h=40, r=9, kind=0):
    m = lathe([(0, 0), (r, 0), (r * 1.04, 2), (r * 1.04, h * .62), (r * .8, h * .74), (r * .4, h * .8), (0, h * .8)], 16, c, 50)
    m.add(can(r * .46, h * .2, cap, 12, .5).move((0, h * .79, 0)))
    y = h * .34
    m.add(lathe([(r * 1.07, y - h * .18), (r * 1.07, y + h * .18)], 16, WHITE, 50))
    m.add(slab([HEART * r * .5, star(r * .55, .5), circle(r * .45, 12)][kind % 3], .5, cap).move((0, y, r * 1.06)))
    return m


def whale(c=0x4F8FF0):
    """It swims on the water. Its nose looks to +z."""
    f = lambda p: smin(2.0, s_ball(p, (0, 2.6, 2), (9, 7.4, 12)), s_limb(p, (0, 3.6, -7), (0, 9, -17), 4, 1.7), s_ball(p, (4.6, 11, -19.4), (4.4, 1.1, 2.6)), s_ball(p, (-4.6, 11, -19.4), (4.4, 1.1, 2.6)))
    m = solid(f, V(-11, -4, -24), V(11, 14, 16), .8, 900, c)
    m.c = np.where(((m.p[:, 1] < 1.8) & (m.p[:, 2] > -9))[:, None], rgb(0xF2F6FF), m.c)
    for s in (-1, 1):
        m.add(ball((.8, 1.3, 1.2), INK, 8, 6).move((s * 7.5, 4.6, 8)), ball(.4, WHITE, 5, 4).shine(.9).move((s * 8.2, 5.1, 8.5)), ball((4.4, .8, 2.4), c, 9, 5).move((s * 10, 1, 1), roll=-s * 18))
        m.add(ball((.4, .7, 1.1), 0xFF9DBE, 7, 5).move((s * 7.9, 2.7, 9.2)))
    return m.add(ring(2, .5, 0x3A72D0, 10, 5).move((0, 9.8, 1)))


def boat():
    m = lathe([(0, 0), (4.4, 0), (6, 3.4), (5.4, 3.6), (0, 3)], 14, RED, 40).move(size=(1, 1, 1.7))
    m.add(rbox(5, 4, 7, .8, WHITE).move((0, 3, -1)), can(1.4, 4, YELLOW, 10, .3).move((0, 7, -1)), rbox(5.4, .8, 7.6, .3, BLUE).move((0, 6.8, -1)))
    return m.add(tube([(0, 6, 6), (0, 15, 6)], .25, WOOD, 4, 1), slab([(0, 0), (6, -2.2), (0, -4.4)], .2, YELLOW).move((0, 15, 6), turn=90))


def foam(seed, n=8, size=5.0):
    """A hill of white bubbles."""
    rng = np.random.default_rng(seed)
    m = empty()
    for k in range(n):
        a, d, r = rng.uniform(0, 6.3), rng.uniform(0, size * 1.5), rng.uniform(.5, 1) * size
        q = ball(r, 0xF4F0FF, 9, 5).move((np.cos(a) * d, r * .25 + (size - d * .5) * .3, np.sin(a) * d))
        q.f = q.f[q.p[q.f].mean(1)[:, 1] > -.6]
        m.add(q.tidy())
    return m


def candle(h, c):
    m = lathe([(0, 0), (5, 0), (5, h), (4.4, h + .3), (3.6, h - .8), (0, h - 1)], 12, c, 50).shine(lambda p, n: np.clip((p[:, 1] - h * .3) / h, 0, 1) * .8)
    m.add(tube([(0, h - 1, 0), (.2, h + 1.6, 0)], .25, INK, 4, 1), lathe([(0, 0), (.9, 1), (.8, 2.2), (.3, 3.8), (0, 4.6)], 7, 0xFFC860, 80).shine(5).move((.2, h + 1, 0)))
    return m.add(lathe([(7.4, 0), (8, 1), (7, 1.2), (0, .8)], 12, 0xF6C452, 50))


if __name__ == "__main__":
    r = Road(P)
    a = r.at_point
    t = Track(5, r, surface=0xFFDDE4, line=0x35B8B0, dash=0x6FD0C8, walls=(0x35B8B0, 0xFFFFFF), side=0xE58FA8, thick=1.2)
    t.island = True
    t.start = 24
    r.jump(a[8] + 12, 2.2, 14, 8)
    w = t.short(a[19] - 12, r.long + 6, -1, [(81, -5.4, 42), (89, -1, 57)])
    t.around(bathroom(), (0, 8, 0))
    t.put(tub())
    t.put(taps(), (131, 0, -16), -90)
    t.put(lathe([(2.3, 0), (2.0, 24), (3.0, 47)], 9, 0xBFF0FF, 80).shine(.5), (103, W, -16))
    t.mid(foam(9, 7, 4), (101, W, -13))
    t.mark("splash", 103, W + .4, -16)
    f = a[16] + 26
    t.part("whale", whale(), V(-46, W, 4), 118)
    t.mark("whale", *r.spot(f), 0)
    for x, z, m, turn in ((-134, 74, bottle(0xF7B733, RED, 46, 9, 1), 130), (-124, -76, bottle(0x8A5BD6, YELLOW, 44, 9, 0), 40), (-106, -84, bottle(0x5DBB63, WHITE, 32, 8, 2), 10), (138, 26 - 60, bottle(PINK, WHITE, 0.1, 1), 0), (122, -78, bottle(0x3F7FE0, WHITE, 46, 9, 1), -40), (140, -58, bottle(0xF58A3C, 0xFFF3DC, 34, 8, 0), -80)):
        if m.high[1] > 5:
            t.put(m, (x, 0, z), turn)
    for x, z, h, c in ((-140, -44, 12, 0xF7A0B8), (-138, -58, 18, 0xFFE0A0), (142, 6, 15, 0xA0D8F0), (140, 84, 10, 0xFFE0A0)):
        t.put(candle(h, c), (x, 0, z))
        t.glow((x, h + 3, z), 0xFFB45A, 16)
    t.put(rbox(22, 7, 14, 2.6, 0xFFB8D0).move((0, .4, 0)), (62, 0, -86), 14)
    t.mid(foam(4, 6, 3), (62, 7, -86))
    t.part("boat", boat(), V(24, W, 15), 60)
    for k, (x, z, s) in enumerate(((-97, -4, 4), (-97, 30, 4), (40, 14, 0), (-20, 4, 0), (60, -30, 6), (30, -36, 7), (-46, -48, 5), (84, 14, 0), (-2, 52, 5), (-66, 44, 6), (92, 6, 5))):
        if s:
            t.mid(foam(k, 7, s), (x, W, z))
    t.lights([(x, 40 - 5 * (i % 2), -88) for i, x in enumerate(range(-90, 130, 30))], FAIRY, .8, 6)
    # Small ducks that swim in a line.
    for k in range(3):
        d = ball((2.6, 1.9, 3.4), YELLOW, 9, 6).move((0, 1.3, 0)).add(ball(1.7, YELLOW, 9, 6).move((0, 4, 2)), ball((.9, .4, 1), ORANGE, 6, 4).move((0, 3.8, 3.8)), ball(.3, INK, 5, 4).move((.7, 4.5, 3.4)), ball(.3, INK, 5, 4).move((-.7, 4.5, 3.4)))
        t.part(f"duck{k}", d.move(size=1.5 if k == 0 else 1.0), V(-6 - k * 9, W, -44 - k * 2), 80)
    t.scatter([rbox(8, 3.4, 5.4, 1.2, YELLOW), button(3, PINK), marble(2.2, TEAL), rbox(7, 3, 5, 1.4, 0xB8F0C8)], 0, 5)

    for f in (a[2] + 6, a[6] + 14, a[15] + 8):
        t.box_row(f)
    t.box_row(66, 1, w)
    t.pad(a[4] + 4)
    t.pad(a[10] - 2)
    t.pad(a[19] - 12)
    t.star(a[3] + 22, 4)
    t.star(a[8] + 17, 0, 4.2)
    t.star(46, 0, 1.4, w)
    t.star(a[16] + 40, 0, 4.4)
    t.star(a[21] - 2, -4)

    def paint(x, z):
        n1 = noise(np.stack([x, z, 0 * x], -1), 15, 1)
        n2 = noise(np.stack([x + n1 * 9, z - n1 * 9, 0 * x], -1), 11, 2)
        net = np.clip(1 - np.abs(n2) * 7, 0, 1) ** 2
        c = mix(np.broadcast_to(rgb(0x2FA3C8), (*x.shape, 3)), np.broadcast_to(rgb(0x4CC4DC), (*x.shape, 3)), .5 + n1)
        return mix(c, np.broadcast_to(rgb(0xBDF4FF), c.shape), net * .75)
    t.floor(-108, -56, 108, 56, paint, W, 1024)
    l = Light(0x5066B0, 1.0, 1.55)
    if not t.plan_only:
        l.sun((.12, .62, -.78), 0xBCD0FF, 1.6, 2.5)
        l.sun((-.1, .52, -.85), 0xBCD0FF, .5, 14)
        l.point((250, 74, 130), 0xFFD9A0, .5, 190, 10)
        l.point((-60, 70, 20), 0x9FE8FF, .24, 80, 10)
        l.point((70, 60, 30), 0xFFB4C8, .24, 80, 10)
        l.point((0, W - 1.5 + 8, 0), 0x6FE0FF, .12, 40, 6)
    t.build(l)
