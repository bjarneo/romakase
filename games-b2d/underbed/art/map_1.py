"""Track 1, Under the Bed: a road of cardboard over the floor of the bedroom, under the bed, and past a sleeping cat."""
from room import *

P = [(98, .8, 60), (46, .8, 74), (-4, .8, 66), (-58, .8, 62), (-112, .8, 84), (-164, .8, 74), (-186, .8, 34), (-166, 1.6, -6), (-122, 7, -14), (-88, 7, -40), (-88, 3, -76), (-50, .8, -96),
     (0, 4, -86), (46, .8, -66), (68, .8, -26), (106, .8, -20), (142, .8, -34), (170, .8, -6), (152, .8, 42)]


def cat(c=0xF29C4C, dark=0xC4622A, light=0xFFF2E0):
    """A cat that sleeps in a ball. Its head is at +z."""
    def body(p):
        b = smin(3.0, s_ball(p, (0, 11, -10), (17, 13, 17)), s_ball(p, (2, 10, 8), (14, 11, 15)))
        legs = smin(1.5, s_limb(p, (12, 5, -14), (17, 3.4, 6), 6, 3.4), s_limb(p, (8, 4, 18), (4.6, 3, 31), 4, 3.3), s_limb(p, (-6, 4, 18), (-7.6, 3, 30), 4, 3.3))
        return smin(1.2, b, legs)
    m = solid(body, V(-22, 0, -32), V(22, 30, 38), 1.0, 1150, c)
    p = m.p
    m.c = np.where(((np.sin(p[:, 2] * .55 + np.abs(p[:, 0]) * .12) > .5) & (p[:, 1] > 11))[:, None], rgb(dark), rgb(c))
    m.c = np.where((p[:, 2] > 25.5)[:, None], rgb(light), m.c)
    head = lambda p: smin(.8, s_ball(p, (0, 0, 0), (11, 9.4, 9)), np.minimum(s_limb(p, (-6.6, 6, -1), (-8.8, 14, -2), 3.8, .8), s_limb(p, (6.6, 6, -1), (8.8, 14, -2), 3.8, .8)))
    h = solid(head, V(-14, -11, -11), V(14, 17, 11), .9, 620, c)
    for x in (-2.7, 0, 2.7):
        h.add(tube([(x, 8.7 - abs(x) * .16, 4.2), (x, 9.5 - abs(x) * .2, .2), (x, 8.6, -4)], [.5, .8, .4], dark, 5, 4))
    for s in (-1, 1):
        h.add(ball((4.4, 3.4, 3.2), light, 11, 6).move((s * 2.7, -3.2, 8)), ball((2.5, 4.4, 1), 0xFFB3C4, 7, 4).move((s * 7.6, 9.6, .9), roll=-s * 14))
        h.add(tube([(s * 7.6, .8, 6.6), (s * 5, -.9, 8.6), (s * 2.3, .7, 9.5)], .55, INK, 5, 6))
        for a in (0, 1):
            h.add(tube([(s * 6, -3 + a * .8, 9.4), (s * 16, -2.6 + a * 3, 8)], [.2, .07], WHITE, 3, 1))
    h.add(ball((1.7, 1.1, 1.2), 0xFF8FA8, 8, 5).move((0, -.6, 10.6)), ball((2.6, 1.8, 2), light, 8, 5).move((0, -5.6, 7.6)))
    return m.add(h.move((-1.4, 10.6, 25), tip=9, roll=7))


def shoebox(w=18, h=15, d=46, c=0xE9B86A, tone=TEAL):
    """A box without ends, so that a road goes through it."""
    m = empty()
    for s in (-1, 1):
        m.add(rbox(1, h, d, .3, c, (1, 2, 4)).move((s * w / 2, 0, 0)))
        for k in (-.3, .05, .35):
            m.add(slab(star(2.6, .5), .3, tone).move((s * (w / 2 + .6), h * .5, d * k), turn=90 * s))
    m.add(rbox(w + 3, 1.2, d + 2, .4, tone, (2, 1, 4)).move((0, h, 0)))
    for s in (-1, 1):
        m.add(rbox(.8, 4, d + 2, .3, tone, (1, 1, 4)).move((s * (w / 2 + 1.3), h - 3.4, 0)))
    return m


def shoe(c=BLUE, sole=WHITE):
    """A shoe that somebody lost. It looks to +z."""
    def f(p):
        toe = s_ball(p, (0, 5, 13), (7.6, 6.4, 11))
        heel = s_limb(p, (0, 6, -10), (0, 14, -11), 7, 6)
        mid = s_limb(p, (0, 6, -8), (0, 5.4, 12), 7, 6.6)
        b = smin(2.0, toe, heel, mid)
        hole = s_limb(p, (0, 19, -9), (0, 12, -4), 5.2, 4.4)
        return np.maximum(smax(.8, b, -hole), .6 - p[..., 1])
    m = solid(f, V(-10, 0, -20), V(10, 23, 26), .8, 620, c)
    m.c = np.where((m.p[:, 1] < 3.0)[:, None], rgb(sole), np.where((m.p[:, 2] > 17)[:, None], rgb(sole), m.c))
    for k in range(4):
        z = -1 + k * 3.4
        m.add(tube([(-4.4, 11.2 - k * .5, z), (0, 13.4 - k * .75, z + 1), (4.4, 11.2 - k * .5, z)], .55, YELLOW, 5, 5))
    return m


if __name__ == "__main__":
    r = Road(P)
    a = r.at_point
    t = Track(1, r, surface=0xD8AE74, dash=0xFFF6DC, walls=(0xF0523C, 0xFFF3DC), side=0x9A6E40)
    t.start = 20
    r.jump(a[9] + 24, 2.6, 14, 8)
    t.ways = []
    w = t.short(a[3] + 26, a[8] + 20, -1, [(-116, .8, 58), (-130, .8, 41), (-134, .8, 22), (-128, 2.4, 6)])
    w.under(36, 72, 13.5)

    room = furniture()
    t.around({**room, "shell": shell()}, (-10, 20, 0), real=("bed",))

    # The rug, the cat, and what lies in the moonlight.
    t.part("cat", cat(), (34, .3, -22), turn=209, size=.92)
    t.mark("tail", 45.5, 7.5, 1.5, np.radians(20), np.radians(124), 47)
    t.put(tent(31, 23, 24, RED), r.spot(a[1] + 6, 0, -.8), r.turn(a[1] + 6))
    r.under(a[1] - 8, a[1] + 20, 10)
    for k, (x, z, size, turn) in enumerate([(72, 88, 9, 20), (82, 84, 9, -8), (77, 86, 8, 40), (128, 14, 8, 12), (112, 8, 9, -25), (14, 40, 8, 30), (-22, 92, 9, 10), (128, -66, 9, 33), (190, -34, 9, 5)]):
        t.mid(block(size, k), (x, 9 if k == 2 else 0, z), turn)
    t.put(bear(40, faces=1100), (118, 0, 38), 205)
    t.put(globe().move(size=.6), (188, 0, 34))
    for k, (x, z, turn) in enumerate([(4, 28, 60), (30, 44, 20), (20, 98, 80), (96, -52, 40), (-20, -58, 70)]):
        t.mid(crayon(16, GAY[(k * 3 + 1) % 8], 1.5), (x, 0, z), turn)
    for k in range(4):
        t.put(book(24, 4, 32, GAY[(k * 5 + 2) % 8]), (22 + k, k * 4, -128), 80 + k * 9)
    t.mid(torch(30, 3.2, TEAL), (92, 0, -88), -62)

    # Under the bed.
    t.mid(shoebox(19, 14.5, 30), w.spot(54, 0, -.8), w.turn(54))
    t.mid(shoe(), (-82, 0, 40), 150)
    t.mid(shoe(), (-92, 0, 22), 118)
    t.mid(torch(26, 2.8, RED), (-62, 0, 18), -78)
    for k, (x, z, size) in enumerate([(-152, 98, 4.6), (-198, 60, 4.0), (-141, -42, 5.4), (-128, -46, 3.2), (-60, 88, 3.4), (-60, -62, 3.8), (-196, -20, 3.6)]):
        t.mid(fluff(size, [0x9A96B4, 0xB49AAE, 0x8EA0BA][k % 3], k + 1), (x, 0, z), [160, 90, 20, 30, 190, -60, 80][k])
    t.mid(sock(YELLOW, VIOLET), (-168, 0, -44), 40)
    t.mid(sock(0x5FC9E8, WHITE), (-92, 0, 98), 95)
    for x, z, turn, tone in ((-116, -70, 20, VIOLET), (-150, -84, -10, GREEN)):
        t.mid(join(rbox(30, 18, 22, .8, 0xE3B577, (2, 2, 2)), rbox(32, 5, 24, .8, tone, (2, 1, 2)).move((0, 16, 0)), rbox(10, 6, .6, .2, PAPER).move((0, 5, 11.2))), (x, 0, z), turn)
    t.props(lambda h, k: pillar(h, k), 14)
    rng = np.random.default_rng(5)
    for k in range(34):
        far = rng.uniform(0, r.long)
        side = rng.choice([-1, 1]) * rng.uniform(10.5, 14)
        at = r.spot(far, side)
        i, d, h = r.nearest(V(at[0], 1, at[2])[None])
        j, d2, h2 = w.nearest(V(at[0], 1, at[2])[None])
        if abs(d[0]) < 10 or abs(d2[0]) < 8 or 0 < at[0] < 60 and -52 < at[2] < 44:
            continue
        m = [marble(1.6, GAY[k % 8]), button(2.4, GAY[(k * 3) % 8]), coin(2.6), die(3.6, [WHITE, RED, YELLOW][k % 3]), spool(2, 4.4, GAY[(k + 2) % 8])][k % 5]
        t.small(m, (at[0], 0, at[2]), rng.uniform(0, 90))

    # Little lamps along the road.
    for p, q, side in ((a[3] + 12, a[4] - 14, -1), (a[5] - 10, a[6] + 14, -1), (a[8] - 8, a[9] - 4, 1), (a[13] - 24, a[13] + 10, -1), (a[16] - 10, a[17] + 26, -1)):
        far = np.arange(p, q + 1, 13)
        tops = []
        for f in far:
            b = r.spot(f, side * 9.4)
            # No post stands in the short way or beside its walls.
            i, d, h = w.nearest(V(b[0], b[1], b[2])[None])
            if abs(d[0]) < w.wide[i[0]] + 2 and np.hypot(w.x[i[0]] - b[0], w.z[i[0]] - b[2]) < 9:
                continue
            t.put(lathe([(.5, 0), (.5, b[1] + 8), (0, b[1] + 8.4)], 5, 0xF2D49A, 80), (b[0], 0, b[2]))
            tops.append((b[0], b[1] + 8.2, b[2]))
        t.lights(tops, FAIRY, .62, 4.0)

    for f in (a[2] + 14, a[8] + 10, a[14] + 26):
        t.box_row(f)
    t.box_row(82, 1, w)
    t.pad(a[3] - 16)
    t.pad(a[9] + 2)
    t.pad(a[15] + 30, 1)
    t.star(a[4] + 26, -4)
    t.star(54, 0, 1.4, w)
    t.star(a[9] + 28, 0, 4.4)
    t.star(a[14] - 6, -3.6)
    t.star(a[17] + 12, 4)

    rug = lambda x, z: np.hypot((x - 34) / 62, (z + 14) / 44)
    def paint(x, z):
        c = wooden(x, z)
        k = rug(x, z)
        ringed = np.floor(np.clip(k, 0, .999) * 6).astype(int)
        tones = np.stack([rgb(q) for q in (0xF6EAD0, 0x4C7FD6, 0xF6EAD0, 0x46B7A8, 0xF7C95A, 0x3F62B8)])
        weave = 1 + .06 * np.sin(x * 4) * np.sin(z * 4)
        return np.where((k < 1)[..., None], tones[ringed] * weave[..., None], c)
    t.floor(-X, -Z, X, Z, paint, 0, 1536)
    l = Light(0x4A5CA8, 1.0, 1.6)
    if not t.plan_only:
        moonlight(l)
        l.spot((-90, 7, 10), (-150, 3, -8), 0xFFE0A0, .9, 60, .6, 3)
        l.spot((78, 7, -78), (30, 2, -60), 0xFFE0A0, .7, 60, .6, 3)
        for x, z, c in ((-150, 60, 0xFFC08A), (-150, -40, 0x8FBCFF), (-80, -20, 0xFFA8DC), (-100, 80, 0xFFD69A)):
            l.point((x, 28, z), c, .24, 40, 5)
    t.build(l)
