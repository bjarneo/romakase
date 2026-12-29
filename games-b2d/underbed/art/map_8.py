"""Track 8, Window Sill: from the warm side of the window out into the snow, past a very large snowman, and in again."""
from room import *

P = [(60, .8, -44), (4, .8, -47), (-52, .8, -45), (-100, .8, -36), (-127, .8, 0), (-118, .8, 42), (-78, 1.4, 62), (-34, 3, 50), (2, 4, 30), (42, 3, 34), (56, 2, 64), (28, 2, 90), (-22, 4, 98), (-72, 8, 104),
     (-110, 11, 130), (-88, 12, 164), (-38, 12, 170), (14, 9, 158), (64, 4, 150), (112, 1.4, 128), (134, .8, 84), (128, .8, 36), (122, .8, -8), (102, .8, -36)]
X0, X1, Z0, Z1 = -166, 166, -78, -5
SNOW, SHADE = 0xF4F7FF, 0xC9D8F8


def ground(r_all, x0=-250, z0=5, x1=250, z1=262, cell=11.5):
    """Snow: flat under the roads, and soft hills beside them."""
    nx, nz = int((x1 - x0) / cell), int((z1 - z0) / cell)
    xs, zs = np.linspace(x0, x1, nx + 1), np.linspace(z0, z1, nz + 1)
    xx, zz = np.meshgrid(xs, zs, indexing="ij")
    p = np.stack([xx, 0 * xx, zz], -1).reshape(-1, 3)
    hill = 5.5 + 6.5 * noise(p, 46, 3) + 2.2 * noise(p, 21, 5)
    hill *= step(6, 40, p[:, 2])
    out_ = step(150, 240, np.abs(p[:, 0])) * 22 + step(178, 250, p[:, 2]) * 20
    h = hill + out_
    near = np.full(len(p), 1e9)
    low = np.zeros(len(p))
    for r in r_all:
        d = np.hypot(p[:, 0, None] - r.x, p[:, 2, None] - r.z) - r.wide
        k = d.argmin(1)
        q = d[np.arange(len(p)), k]
        # Also the lowest road near a corner counts.
        y = np.where(d < 13, r.y, 1e9).min(1)
        y = np.where(y > 1e8, r.y[k], y)
        better = q < near
        near, low = np.where(better, q, near), np.where(better, y, np.where(q < 13, np.minimum(low, y), low))
    k = step(5, 26, near)
    p[:, 1] = np.where(near < 60, (low - 1.5) * (1 - k) + np.maximum(h, low - 1.5) * k, h)
    f = []
    for i in range(nx):
        for j in range(nz):
            a, b, c, d = i * (nz + 1) + j, i * (nz + 1) + j + 1, (i + 1) * (nz + 1) + j + 1, (i + 1) * (nz + 1) + j
            f += [(a, b, c), (a, c, d)]
    f = np.array(f)
    g = np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]])
    n = np.zeros_like(p)
    for q in range(3):
        np.add.at(n, f[:, q], g)
    return Mesh(p, f, unit(n), SNOW)


def height(m, x, z):
    from scipy.spatial import cKDTree
    d, k = cKDTree(m.p[:, [0, 2]]).query([(x, z)], 4)
    return float((m.p[k[0], 1] / (d[0] + .1)).sum() / (1 / (d[0] + .1)).sum())


def snowman(h=58):
    """It looks to +z."""
    k = h / 58
    m = ball(18, SNOW, 18, 12).move((0, 15, 0)).add(ball(13, SNOW, 16, 11).move((0, 37, 0)), ball(9.4, SNOW, 16, 11).move((0, 53, 0)))
    m.add(tube([(0, 53, 8), (0, 52.4, 19)], [1.7, .2], ORANGE, 9, 2))
    for s in (-1, 1):
        m.add(ball((1.5, 2, 1), INK, 9, 6).move((s * 3.6, 56, 8.3)), ball(.5, WHITE, 5, 4).shine(.8).move((s * 3.6 + .5, 56.7, 9.2)), ball((1.7, 1, .5), 0xFF9DB4, 8, 5).move((s * 6, 51.6, 7.4)))
        m.add(tube([(s * 11, 40, 2), (s * 21, 46, 4), (s * 29, 55, 5)], [1.2, 1, .7], 0x7A4E30, 6, 5), tube([(s * 24.5, 50, 4.4), (s * 31, 50.6, 6)], [.7, .4], 0x7A4E30, 5, 2))
    for i in range(5):
        a = (i - 2) * .32
        m.add(ball(.75, INK, 6, 4).move((np.sin(a) * 6.4, 48.8 - np.cos(a) * 1.4, 8.4)))
    for y in (31, 37, 43):
        m.add(ball((1.4, 1.4, .8), INK, 8, 5).move((0, y, 12.9 - abs(y - 37) * .16)))
    scarf = lathe([(9.2, 43), (11, 44.4), (11, 46.6), (9, 47.8)], 18, RED, 80)
    m.add(scarf, slab([(-2.6, 0), (2.6, 0), (3, -13), (-3, -13)], 1.4, RED, .3).move((5.4, 45, 11), roll=8), rbox(6, 1.8, 1.6, .3, WHITE, stand=False).move((6.4, 35, 11.2), roll=8))
    m.add(lathe([(13, 0), (13, 1.4), (8.4, 1.6), (8, 12), (0, 12.4)], 18, 0x4A3A7A, 40).move((0, 60, -1), roll=7), lathe([(8.5, 2), (8.4, 5)], 18, YELLOW, 60).move((0, 60, -1), roll=7))
    return m.move(size=k)


def globe_snow():
    m = lathe([(0, 0), (15, 0), (15, 2), (12, 7), (12, 8), (0, 8)], 20, 0x9A4E8E, 40)
    m.add(ball((9.6, 2, 9.6), SNOW, 14, 5).move((0, 9.4, 0)), rbox(6, 5, 5, .5, YELLOW).move((-1.6, 9.8, 0)), slab([(-4, 0), (4, 0), (0, 4)], 6, RED).move((-1.6, 14.6, 0)))
    for x, z, s in ((4.6, 1.5, 1), (4, -4, 1.3), (-6, 3.6, .8)):
        m.add(lathe([(2.4 * s, 0), (0, 6 * s)], 7, 0x3F9A62, 60).move((x, 10, z)))
    return m


def fir(h=26, seed=0):
    m = can(h * .05, h * .2, DARKWOOD, 6, .1)
    for k in range(3):
        y, r = h * (.14 + k * .25), h * (.32 - k * .075)
        c = lathe([(r * .7, y - h * .02), (r, y), (r * .28, y + h * .27), (0, y + h * .4)], 9, 0x2E8A66, 60)
        c.c = np.where((c.n[:, 1] > .45)[:, None] & (c.p[:, 1] > y + h * .05)[:, None], rgb(SNOW), c.c)
        m.add(c)
    return m


def lantern(h=13):
    m = can(.6, h, INK, 6, .1).add(lathe([(1.6, h), (2.6, h + 1), (2.6, h + 4.6), (0, h + 7)], 6, 0xFFC860, 30).shine(1.9))
    return m.add(lathe([(3.2, h + 4.4), (.6, h + 7.4), (0, h + 7.4)], 6, INK, 30), lathe([(3, h + 5), (1, h + 7.6), (0, h + 8)], 6, SNOW, 60))


def outside_far():
    """The village and the moon."""
    m = ball(74, 0xFFF6D8, 36, 22).shine(1.35).move((-210, 430, 1350))
    rng = np.random.default_rng(12)
    for k in range(190):
        a, b = rng.uniform(-1.6, 1.6), rng.uniform(.06, 1.2)
        d = 1700
        m.add(ball(rng.uniform(2.2, 5.0), 0xE6EEFF, 4, 3).shine(1.5).move((np.sin(a) * np.cos(b) * d, np.sin(b) * d, np.cos(a) * np.cos(b) * d)))
    for k in range(24):
        a = -1.35 + k * .117
        d, w, h = rng.uniform(420, 560), rng.uniform(70, 110), rng.uniform(34, 70)
        x, z, turn = np.sin(a) * d, np.cos(a) * d + 40, np.degrees(a) + 180
        q = rbox(w, h + 40, 60, 2, [0x4A5AA0, 0x5A4E98, 0x40679E][k % 3]).move((0, -40, 0))
        q.add(slab([(-w * .58, 0), (w * .58, 0), (0, w * .42)], 68, SNOW, .5).move((0, h, 0)), rbox(9, 26, 9, 1, 0x5A4E98).move((w * .25, h + 8, 0)))
        for i in range(3):
            if rng.random() < .75:
                q.add(rbox(11, 14, 1, .3, 0xFFC45A).shine(1.3).move(((i - 1) * w * .28, h * .4, 31)))
        m.add(q.move((x, 0, z), turn=turn))
        for i in range(2):
            m.add(fir(rng.uniform(50, 90)).move((x + rng.uniform(-60, 60), -6, z - 60)))
    m.add(patch((-900, -20, 200), (0, 0, 1000), (1800, 0, 0), 8, 6, 0xDDE8FF))
    return m


if __name__ == "__main__":
    r = Road(P)
    a = r.at_point
    t = Track(8, r, surface=0xCFE0FA, line=0xF0525E, dash=0xF0525E, walls=(0xF0485A, 0xFFFFFF), side=0x9DB2DC, thick=1.0)
    t.island = True
    t.start = 20
    t.low = .13
    r.jump(a[17] + 2, 2.6, 14, 8)
    w = t.short(a[9] + 16, a[12] + 10, -1, [(24, 3, 68)])
    here = Place((85, 53, 208), 2.4)
    things = here({**furniture(("window", "outside")), "shell": shell()})
    t.around({**things, "far": outside_far()}, (0, 30, -26))

    # The sill, the frame of the window, and the wall of the house.
    sill = rbox(X1 - X0, 9, 88, 3, 0xF3E9DA, (6, 1, 2)).move((0, -9.05, -34))
    sill.f = sill.f[sill.n[sill.f].mean(1)[:, 1] < .9]
    t.put(sill.tidy())
    t.put(patch((X0, .5, -6), (0, 0, 14), (X1 - X0, 0, 0), 8, 1, 0xF3E9DA))
    for x, s in ((-156, 12), (-28, 9), (28, 9), (156, 12)):
        t.put(rbox(s, 196, 13, 2, WHITE, (1, 6, 1)).move((x, -4, 0)))
    for y, h, x, wide in ((190, 12, 0, 330), (126, 7, 0, 306)):
        t.put(rbox(wide, h, 11, 2, WHITE, (6, 1, 1)).move((x, y, 0)))
    t.put(rbox(50, 9, 9, 2, WHITE, (2, 1, 1)).move((0, -1, 0)))
    for x0, x1, y0, y1 in ((-460, -160, -40, 330), (160, 460, -40, 330), (-160, 160, 200, 330)):
        t.put(patch((x0, y0, 5), (x1 - x0, 0, 0), (0, y1 - y0, 0), 6, 5, 0xC9705E), (0, 0, 0))
        for i in range(9):
            y = y0 + 20 + i * 40
            if y < y1 - 8:
                t.put(patch((x0, y, 5.2), (x1 - x0, 0, 0), (0, 2.4, 0), 4, 1, 0xE0A090))
    for x0, x1, y0, y1 in ((-330, -161, -60, 330), (161, 330, -60, 330), (-161, 161, 195, 330)):
        t.put(patch((x1, y0, -7), (x0 - x1, 0, 0), (0, y1 - y0, 0), 5, 5, 0x4C52B0))
    # Snow lies on the frame, and ice hangs from it.
    rng = np.random.default_rng(3)
    for k in range(13):
        x = -146 + k * 24.4
        h = rng.uniform(8, 20)
        t.put(lathe([(0, -h), (2.2, 0), (0, 0)], 6, 0xD8ECFF, 60).shine(.15), (x, 190, 8))
    land = ground([t.road, *t.ways])
    t.put(land)

    # What stands on the warm side.
    t.part("globe", globe_snow(), V(0, 0, -21) + V(-2, 0, 0), 180)
    t.glow((-2, 24, -21), 0x9FD8FF, 34)
    m = lathe([(0, 0), (9, 0), (10, 2), (10, 20), (8.6, 20), (8.4, 17), (0, 17)], 18, 0xF2608A, 50)
    m.c = np.where((np.hypot(m.p[:, 0], m.p[:, 2]) < 8.5)[:, None] & (m.p[:, 1] > 10)[:, None], rgb(0x8A5230), m.c)
    m.add(tube([(9, 16, 0), (15, 15, 0), (15, 6, 0), (9, 4.6, 0)], 1.4, 0xF2608A, 7, 8), *[ball((1.9, 1.3, 1.9), WHITE, 8, 5).move((np.cos(q * 2.1) * 4, 17.4, np.sin(q * 2.1) * 4)) for q in range(4)])
    t.put(m, (62, 0, -17), 40)
    t.put(lathe([(0, 0), (6, 0), (6, 16), (5, 16.6), (0, 15.6)], 14, 0xFFE0A8, 50).shine(.45).add(lathe([(0, 0), (1, 1), (.9, 2.4), (.3, 4), (0, 5)], 7, 0xFFC860, 80).shine(5).move((0, 17, 0))), (-64, 0, -16))
    t.glow((-64, 19, -16), 0xFFB45A, 26)
    t.put(lathe([(0, 0), (6, 0), (6, 11), (5, 11.6), (0, 10.6)], 14, 0xF7A0B8, 50).shine(.45).add(lathe([(0, 0), (1, 1), (.9, 2.4), (.3, 4), (0, 5)], 7, 0xFFC860, 80).shine(5).move((0, 12, 0))), (-78, 0, -20))
    t.glow((-78, 14, -20), 0xFFB45A, 22)
    t.mid(sock(RED, WHITE, 20, 4), (36, 0, -20), 70)
    t.mid(ball(4.4, YELLOW, 12, 8).move((0, 4.4, 0)).add(ring(1, .3, 0xF6C452, 8, 4).move((0, 9.2, 0), tip=90)), (84, 0, -18))
    t.mid(ball(3.6, RED, 12, 8).move((0, 3.6, 0)), (-96, 0, -66))
    t.mid(ball(4, BLUE, 12, 8).move((0, 4, 0)), (140, 0, -58))
    t.mid(book(24, 5, 18, VIOLET), (-146, 0, -58), 24)
    t.mid(book(22, 4, 17, TEAL), (-146, 5, -58), 8)

    # The snow side.
    at = V(-26, height(land, -26, 134) - 5, 134)
    t.put(snowman(), at, 196)
    t.keep.append((at[0], at[2], 20))
    for k, (x, z, h) in enumerate(((-168, 60, 40), (-186, 100, 52), (-150, 172, 44), (-60, 214, 50), (20, 212, 40), (74, 204, 54), (160, 166, 46), (182, 116, 56), (174, 50, 44), (-172, 24, 36), (-32, 20, 22), (86, 76, 24), (90, 98, 30), (-66, 30, 20), (74, 18, 18), (-206, 160, 58), (130, 208, 50))):
        if t.free((x, 0, z), h * .2):
            t.put(fir(h, k), (x, height(land, x, z) - 2, z), k * 50)
            t.keep.append((x, z, h * .3))
    for f, s in ((a[5] + 6, 1), (a[7] + 10, 1), (a[12] + 14, 1), (a[14] + 4, 1), (a[16] + 8, 1), (a[19], 1), (a[21] - 10, 1)):
        q = r.spot(f, s * -10.4)
        if not t.free((q[0], 0, q[2]), .6):
            q = r.spot(f, s * 10.4)
        y = height(land, q[0], q[2]) - 1
        t.put(lantern(), (q[0], y, q[2]))
        t.glow((q[0], y + 15.6, q[2]), 0xFFB850, 20)
    # An arch of ice over the short way.
    arch = tube([(-9.4, -3, 0), (-9.4, 6, 0), (-5, 12.4, 0), (0, 14, 0), (5, 12.4, 0), (9.4, 6, 0), (9.4, -3, 0)], 2.6, 0xBFE4FF, 9, 18).shine(.12)
    for f in (w.long * .42, w.long * .58):
        t.put(arch, w.spot(f, 0, -.8), w.turn(f))
    w.under(w.long * .36, w.long * .64, 10.5)
    t.part("ball", ball(1, SNOW, 12, 8), (at[0] + 6, at[1] + 20, at[2] - 14))
    f = a[12] + 24
    t.mark("snowball", at[0] + 4, at[1] + 40, at[2] - 12, *r.spot(f), np.radians(r.turn(f)))
    f = a[16] + 2
    t.mark("snowball2", at[0] - 4, at[1] + 40, at[2] + 12, *r.spot(f), np.radians(r.turn(f)))
    for k in range(3):
        x, z = ((-60, 84), (92, 40), (-8, 72))[k]
        if t.free((x, 0, z), 6):
            t.mid(ball((9, 5, 8), SNOW, 12, 7), (x, height(land, x, z), z), k * 40)

    for f in (a[2] + 10, a[8] + 4, a[13] + 10, a[19] + 8):
        t.box_row(f)
    t.pad(a[4] - 6)
    t.pad(a[14] - 14)
    t.pad(a[20] + 4)
    t.star(a[3] + 10, 4)
    t.star(a[6] + 4, -4)
    t.star(w.long / 2, 0, 1.4, w)
    t.star(a[17] + 7, 0, 4.8)
    t.star(a[21], 4)
    t.floor(X0 + 1, Z0 + 1, X1 - 1, Z1, lambda x, z: wooden(x, z, 24, (0xF1E6D4, 0xECDFCB, 0xF5EBDB, 0xEFE3D0)), 0, 1024)
    l = Light(0x4C62B4, 1.0, 1.5)
    if not t.plan_only:
        l.sun((-.22, .46, .86), 0xB9CEFF, 1.15, 3)
        l.area((0, 90, -40), (0, 0, 90), 0xFFC98A, .42, 150)
        l.point((-60, 60, -90), 0xFFC07A, .42, 60, 10)
        l.point((70, 60, -90), 0xFFC07A, .36, 60, 10)
        l.point(here((-180, 74, 140)), 0xFFB45C, .34, 240, 16)
        l.area(here((-120, 110, -Z + 14)), here((-90, 0, 40)), 0xFFB45E, .12, 140)
    t.build(l)
