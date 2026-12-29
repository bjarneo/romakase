"""Track 4, Block Castle: over a play rug, through the gate of a castle of blocks, along the top of its walls, and past a toy train."""
from room import *

P = [(60, .8, 88), (0, .8, 91), (-60, .8, 88), (-112, .8, 74), (-138, .8, 32), (-114, .8, -5), (-60, .8, -9), (-18, .8, 4), (24, .8, -2), (47, 1.4, -30), (22, 5, -55), (-22, 11, -61), (-60, 17, -52),
     (-83, 19.5, -20), (-80, 20, 22), (-52, 20, 48), (-6, 20, 55), (40, 20, 52), (72, 9, 44), (98, .8, 41), (130, .8, 42), (153, .8, 64), (130, .8, 86)]
STONE, STONE2 = 0xB9B4DC, 0x9A96C8
RAIL = [(100, -34), (100, 108), (126, 134), (150, 134), (176, 108), (176, -34), (150, -60), (126, -60)]


def tower(r, h, c=STONE, roof=RED, flag=YELLOW):
    m = lathe([(r * 1.12, 0), (r * 1.12, 3), (r, 4), (r, h - 6), (r * 1.22, h - 3), (r * 1.22, h), (0, h)], 14, c, 40)
    m.c = np.where((np.floor(m.p[:, 1] / 7) % 2 == 0)[:, None], m.c, m.c * .9)
    for k in range(7):
        a = k * 2 * PI / 7
        m.add(rbox(r * .42, 3.6, r * .34, .3, c).move((np.sin(a) * r * 1.08, h - .2, np.cos(a) * r * 1.08), turn=np.degrees(a)))
    for k, (a, y) in enumerate(((.4, .5), (2.2, .62), (3.9, .45), (5.3, .7))):
        w = flatcut([(-1.3, -2), (1.3, -2), (1.3, 1.4), (0, 2.8), (-1.3, 1.4)], 0xFFD27A).shine(1.3)
        m.add(w.move((0, h * y, r * 1.0 + .06), size=(r / 9, r / 9, 1)).move(turn=np.degrees(a)))
    if roof is not None:
        m.add(lathe([(r * 1.02, h), (r * .5, h + r * 1.2), (0, h + r * 2.3)], 14, roof, 60))
        y = h + r * 2.25
        m.add(tube([(0, y - 1, 0), (0, y + 7, 0)], .25, WOOD, 4, 1), slab([(0, 0), (7, -2), (0, -4)], .2, flag).move((.2, y + 7, 0), turn=30))
    return m


def wall_piece(h, k):
    """Under the road on the wall: a large block of stone."""
    m = rbox(14.5, h, 12.2, .5, STONE if k % 2 else STONE2, (1, 2, 1))
    m.f = m.f[np.abs(m.n[m.f].mean(1)[:, 1]) < .9]
    for y in np.arange(3, h - 2, 5.5):
        for s in (-1, 1):
            m.add(patch((s * 7.32, y, -4.6 + (int(y) % 2) * 3), (0, 0, 5) if s < 0 else (0, 2.6, 0), (0, 2.6, 0) if s < 0 else (0, 0, 5), 1, 1, mix(STONE, WHITE, .28)))
    return m


def gate():
    """An arch over the road. The road goes through it along z."""
    m = empty()
    for s in (-1, 1):
        m.add(rbox(6, 17.5, 9, .6, STONE, (1, 2, 1)).move((s * 12.6, 0, 0)), rbox(7.4, 2, 10.4, .5, STONE2).move((s * 12.6, 0, 0)))
    m.add(slab([(-11, 10), (-6.5, 13), (0, 14), (6.5, 13), (11, 10), (11, 18.2), (-11, 18.2)], 6, STONE2, .2))
    for s in (1, -1):
        m.add(flatcut(HEART * 1.7, RED).shine(.3).move((0, 16.1, 3.1 * s), turn=0 if s > 0 else 180))
    return m


def engine():
    """The front looks to +z."""
    m = rbox(6, 3, 13, .7, 0x2E3350).move((0, 1.4, 0))
    m.add(lathe([(0, -5), (2.9, -5), (2.9, 4), (2.2, 4.8), (0, 5)], 14, RED, 40).move(tip=90).move((0, 6.4, 1.6)))
    m.add(rbox(6.4, 7.4, 4.8, .7, 0x3F7FE0).move((0, 4, -4)), rbox(7.4, 1, 6, .4, YELLOW).move((0, 11.2, -4)))
    m.add(lathe([(1, 0), (1, 2.4), (1.8, 3.8), (0, 3.6)], 10, 0x2E3350, 40).move((0, 8.8, 4.2)), ball(1.1, YELLOW, 8, 5).move((0, 9.2, .6)))
    m.add(ball((1.5, 1.5, .6), 0xFFF2C0, 10, 6).shine(1.6).move((0, 6.4, 6.6)), flatcut([(-1.9, -1.4), (1.9, -1.4), (1.9, 1.4), (-1.9, 1.4)], 0xFFE3A0).shine(.8).move((0, 8.4, -6.5), turn=180))
    for s in (-1, 1):
        for z in (-3.6, .8, 4.6):
            m.add(can(1.7, .8, YELLOW, 10, .2).move((s * 3, 1.7, z), roll=-90 * s))
    return m


def wagon(c, load):
    m = rbox(6, 1.6, 9.4, .5, 0x2E3350).move((0, 1.6, 0))
    m.add(rbox(6.4, 3.6, 9.6, .5, c).move((0, 3, 0)))
    for s in (-1, 1):
        for z in (-2.8, 2.8):
            m.add(can(1.6, .8, YELLOW, 10, .2).move((s * 3, 1.6, z), roll=-90 * s))
    if load == 0:
        for k in range(4):
            m.add(block(3, k).move(((k % 2) * 3 - 1.5, 6.4, (k // 2) * 3.4 - 1.7), turn=k * 13))
    else:
        for k in range(5):
            m.add(ball(1.7, GAY[(k * 3 + load) % 8], 9, 6).move(((k % 2) * 2.6 - 1.3, 7, k * 1.8 - 3.6)))
    return m


def oval(points, r=26):
    """Round corners for the way of the train."""
    q = [V(p[0], p[1]) for p in points]
    from scipy.interpolate import splprep, splev
    fine = []
    n = len(q)
    for i in range(n):
        a, b = q[i], q[(i + 1) % n]
        for k in np.linspace(0, 1, 40, endpoint=False):
            fine.append(a + (b - a) * k)
    f = np.array(fine)
    from scipy.ndimage import gaussian_filter1d
    f = gaussian_filter1d(f, 9, axis=0, mode="wrap")
    d = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(np.vstack([f, f[:1]]), axis=0), axis=1))])
    m = int(d[-1] / 4)
    at = np.linspace(0, d[-1], m, endpoint=False)
    g = np.vstack([f, f[:1]])
    return np.stack([np.interp(at, d, g[:, 0]), np.interp(at, d, g[:, 1])], -1)


if __name__ == "__main__":
    r = Road(P)
    a = r.at_point
    t = Track(4, r, surface=0xD9D4EE, line=0xF7C948, dash=0xF7C948, walls=(0xE5483A, 0xF7C948), side=0x8E88B8)
    t.low = .16
    t.start = 26
    r.jump(a[17] + 6, 2.2, 12, 8)
    w = t.short(a[2] + 8, a[5] + 24, -1, [(-92, .8, 62), (-105, .8, 44), (-108, .8, 24)])
    here = Place((26, 0, 18), 1.4)
    t.around(here({**furniture(), "shell": shell()}), (0, 26, 0))

    t.props(wall_piece, 12, 4.0)
    f = a[5] + 38
    t.put(gate(), r.spot(f, 0, -.8), r.turn(f))
    r.under(f - 12, f + 12, 13.5)
    for x, z, rr, h, roof in ((-106, -52, 11, 46, 0x5B7BE8), (-100, 56, 10, 42, RED), (22, 78 - 12 - 40, 0, 0, None), (74, -66, 11, 46, RED), (66, 18, 9, 38, 0x5B7BE8), (-8, -29, 13, 58, 0xF07BA8)):
        if rr:
            t.put(tower(rr, h, STONE, roof), (x, 0, z), x)
    t.put(tower(7, 74, 0xD5CFF0, 0xF7C948).move((0, 0, 0)), (12, 0, -31))
    # A low wall closes the yard on the right side.
    for k in range(5):
        t.put(join(rbox(11, 14, 8, .5, STONE if k % 2 else STONE2), rbox(4, 3.4, 8, .4, STONE).move((-3, 13.6, 0)), rbox(4, 3.4, 8, .4, STONE).move((3.4, 13.6, 0))), (69 + (k % 2) * .5, 0, -52 + k * 11.4), 90)
    # Knights of wood, who wait in the yard.
    for k, (x, z, turn) in enumerate(((-44, 14, 160), (-30, 22, 170), (46, 6, 250), (-46, -24, 20), (-20, 24, 180))):
        m = lathe([(0, 0), (3.2, 0), (3, 1), (2.2, 5), (1.6, 8), (0, 8.4)], 11, GAY[(k * 3) % 8], 50)
        m.add(ball(2.3, 0xFFD9B0, 10, 7).move((0, 10, 0)), lathe([(2.5, 9.8), (2.5, 11.4), (1.2, 13.2), (0, 13.4)], 11, 0xC9D2E4, 60), ball(.32, INK, 5, 4).move((-.8, 10, 2.1)), ball(.32, INK, 5, 4).move((.8, 10, 2.1)))
        m.add(tube([(3.4, 0, .6), (3.4, 15, .6)], .3, WOOD, 5, 1), slab([(0, 0), (4, -1.4), (0, -2.8)], .2, RED).move((3.5, 15, .6)))
        t.mid(m, (x, 0, z), turn)
        t.keep.append((x, z, 5))
    t.put(brick(14, 9, 14, GREEN), (-126, 0, -36), 20)
    t.put(brick(20, 9, 10, YELLOW), (32, 0, 24), 12)
    t.mid(brick(12, 9, 10, BLUE), (33, 9, 24), -16)
    t.put(bear(52, faces=1100), (-30, 0, -96), 10)
    for k, (x, z, s) in enumerate(((-150, 84, 12), (-146, 97, 11), (96, -92, 13), (110, -84, 11), (102, -88, 11), (42, 120, 12), (-100, 104, 12))):
        t.mid(block(s, k), (x, s if k == 4 else 0, z), k * 31)
        t.keep.append((x, z, s * .8))
    t.put(join(*[brick(5, 14 if k < 2 else 4, 5, [RED, BLUE][k % 2]).move(((k - .5) * 19.6 if k < 2 else 0, 0, 0)) for k in range(2)], rbox(25, 4, 5.4, .5, YELLOW).move((0, 14, 0))), w.spot(60, 0, -.8), w.turn(60))
    w.under(56, 66, 12)

    # The train.
    line = oval(RAIL)
    n = len(line)
    for s in (-1.9, 1.9):
        d = np.roll(line, -1, 0) - np.roll(line, 1, 0)
        d = d / np.linalg.norm(d, axis=1, keepdims=True)
        side = np.stack([d[:, 1], -d[:, 0]], -1)
        q = line + side * s
        p, f_ = [], []
        for i in range(n):
            for o, y in ((-.28, .5), (-.28, 1.0), (.28, 1.0), (.28, .5)):
                p.append((q[i, 0] + side[i, 0] * o, y, q[i, 1] + side[i, 1] * o))
        for i in range(n):
            j = (i + 1) % n
            for k in range(3):
                f_ += [(i * 4 + k, i * 4 + k + 1, j * 4 + k + 1), (i * 4 + k, j * 4 + k + 1, j * 4 + k)]
        t.put(Mesh(p, f_, np.tile(V(0, 1, 0), (len(p), 1)), 0xDCE2F2))
    ties = empty()
    for i in range(0, n, 1):
        ang = np.degrees(np.arctan2(d[i, 0], d[i, 1]))
        ties.add(patch((-3.4, .46, -.7), (0, 0, 1.4), (6.8, 0, 0), 1, 1, 0x9A5B34).move((line[i, 0], 0, line[i, 1]), turn=ang))
    t.put(ties)
    for i, (x, z) in enumerate(line):
        t.mark("rail", x, z)
        t.keep.append((x, z, 5))
    t.part("engine", engine(), V(176, .95, 30))
    for k, c in enumerate((GREEN, YELLOW, TEAL)):
        t.part(f"wagon{k}", wagon(c, k), V(176, .95, 14 - k * 12))
    for x, z in ((108, 53), (92, 29), (108, 100), (92, 77)):
        m = join(can(.5, 11, WHITE, 6, .1), rbox(6, 1.3, .5, .2, WHITE, stand=False).move((0, 9.6, 0), roll=38), rbox(6, 1.3, .5, .2, RED, stand=False).move((0, 9.6, 0), roll=-38), ball(1.1, RED, 8, 5).shine(1.2).move((0, 12, 0)))
        t.mid(m, (x, 0, z), 60)
        t.keep.append((x, z, 3))
        t.glow((x, 12, z), 0xFF5040, 6)

    t.lights([r.spot(f, 9.2, 3 + 3.5 * (i % 2)) for i, f in enumerate(np.arange(a[14] - 4, a[17] - 10, 17))], FAIRY, .7, 5)
    t.lights([r.spot(f, -10, 9) for f in np.arange(a[0] + 20, a[2] - 4, 24)], FAIRY, .7, 5)
    for f in np.arange(a[0] + 20, a[2] - 4, 24):
        b = r.spot(f, -10)
        t.put(can(.6, 9.5, WOOD, 5, .1), (b[0], 0, b[2]))
    t.scatter([die(4.6), marble(2.2, VIOLET), brick(5, 3, 5, RED), button(3, ORANGE), brick(8, 3, 5, BLUE), coin(3.4), brick(5, 3, 5, YELLOW), marble(1.8, RED), spool(3, 6, GREEN), brick(5, 3, 8, GREEN)], 22, 6)

    for f in (a[2] - 20, a[8] - 2, a[15] + 8):
        t.box_row(f)
    t.box_row(84, 1, w)
    t.pad(a[10] - 6)
    t.pad(a[4] + 6)
    t.pad(a[17] - 14)
    t.star(60, 0, 1.4, w)
    t.star(a[7] + 4, 4)
    t.star(a[13] + 10, -3.6)
    t.star(a[17] + 11, 0, 4.4)
    t.star(a[21], -4)

    def paint(x, z):
        c = np.broadcast_to(rgb(0x5FB86A), (*x.shape, 3)).copy()
        k = noise(np.stack([x, z, 0 * x], -1), 34, 4)
        c = np.where((k > .1)[..., None], rgb(0x6FC878), c)
        # The moat, with a sandy edge.
        q = np.maximum(np.abs(x + 12) / 104, np.abs(z + 2) / 74)
        q = (np.abs((x + 12) / 108) ** 5 + np.abs((z - 1) / 78) ** 5) ** .2
        water = (q > .93) & (q < 1.1)
        edge = (q > .9) & (q < 1.13)
        c = np.where(edge[..., None], rgb(0xF2DDA0), c)
        wave = np.sin(x * .5 + 2 * np.sin(z * .2)) * np.sin(z * .5)
        c = np.where(water[..., None], np.where((wave > .72)[..., None], rgb(0x9BDCFF), rgb(0x4FA8F0)), c)
        yard = q < .72
        tile = ((np.floor(x / 9) + np.floor(z / 9)) % 2 == 0)
        c = np.where(yard[..., None], np.where(tile[..., None], rgb(0xE8D2A0), rgb(0xDFC48C)), c)
        # Flowers on the rug.
        gx, gz = np.floor(x / 22), np.floor(z / 22)
        ox, oz = (np.sin(gx * 12.9 + gz * 4.1) * .5 + .5) * 14 + 4, (np.sin(gx * 7.3 + gz * 9.7) * .5 + .5) * 14 + 4
        d = np.hypot(x - gx * 22 - ox, z - gz * 22 - oz)
        an = np.arctan2(x - gx * 22 - ox, z - gz * 22 - oz)
        petal = d < 2.2 + .9 * np.cos(an * 5)
        tone = np.stack([rgb(0xFFF6E6), rgb(0xFFC1DC), rgb(0xFFE48A)])[(gx * 3 + gz).astype(int) % 3]
        c = np.where((petal & (q > 1.16))[..., None], tone, c)
        c = np.where(((d < .9) & (q > 1.16))[..., None], rgb(0xF7A93A), c)
        out = (np.abs(x - 10) > 196) | (np.abs(z - 20) > 150)
        rim = (np.abs(x - 10) > 188) | (np.abs(z - 20) > 142)
        c = np.where(rim[..., None], rgb(0xF6EAD0), c)
        return np.where(out[..., None], wooden(x, z, 24), c)
    t.floor(-358, -319, 285, 268, paint, 0, 2048)
    l = Light(0x4A5CA8, 1.0, 1.6)
    if not t.plan_only:
        moonlight(l, 1.1, here)
        l.point((-40, 60, 20), 0xFFC98A, .34, 70, 8)
        l.point((120, 50, 40), 0xFFA8C8, .26, 60, 8)
        l.point((-120, 50, 60), 0x9FD0FF, .26, 60, 8)
    t.build(l)
