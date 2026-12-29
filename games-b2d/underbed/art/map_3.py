"""Track 3, Shelf Jump: through a large shelf, up behind the books, between the legs of a robot, and down a paper road that hangs on balloons."""
from room import *

H = 41.0
P = [(-44, .8, 26), (10, .8, 28), (62, .8, 24), (100, .8, 0), (94, .8, -36), (54, 5, -50), (4, 16, -51), (-46, 28, -51), (-88, 39, -46), (-113, H + .8, -16), (-94, H + .8, 18), (-56, H + .8, 20),
     (-24, H + .8, -8), (14, H + .8, -20), (50, H + .8, -6), (84, H + .8, 22), (108, 39, 62), (84, 34, 94), (34, 25, 101), (-20, 14, 101), (-72, 5, 93), (-106, .8, 62), (-86, .8, 33)]
X0, X1, Z0, Z1 = -138, 138, -74, 50
WOODY = 0xDDA45E


def board(x0, z0, x1, z1, y, c=WOODY):
    w, d = x1 - x0, z1 - z0
    return rbox(w, 3.2, d, .8, c, (max(1, round(w / 26)), 1, max(1, round(d / 22)))).move(((x0 + x1) / 2, y - 3.25, (z0 + z1) / 2))


def standing(long, seed, high=(22, 33), deep=20):
    """A row of books along x. Their backs look to +z."""
    rng = np.random.default_rng(seed)
    m, x = empty(), 0.0
    while x < long - 3:
        t = min(rng.uniform(4, 8.5), long - x)
        h = rng.uniform(*high)
        c = GAY[rng.integers(8)]
        b = rbox(t - .3, h, deep, .7, c)
        b.f = b.f[b.n[b.f].mean(1)[:, 1] > -.5]
        b.add(patch((-t * .32, h * .74, deep / 2 + .06), (t * .64, 0, 0), (0, h * .06, 0), 1, 1, YELLOW), patch((-t * .32, h * .14, deep / 2 + .06), (t * .64, 0, 0), (0, h * .04, 0), 1, 1, YELLOW))
        if rng.random() < .3 and t > 5:
            b.add(flatcut(star(t * .3, .5), WHITE).move((0, h * .5, deep / 2 + .05)))
        m.add(b.move((x + t / 2, 0, rng.uniform(-1, 1)), roll=0))
        x += t
    return m


def robot():
    """It stands with its legs apart, and its front looks to -x. The arms are parts of their own."""
    tin, teal, dark = 0xC9D2E4, 0x3FB8B0, 0x27344C
    m = empty()
    for s in (-1, 1):
        m.add(rbox(9, 3.6, 7, 1.1, 0xFF8A3A).move((-.8, 0, s * 10.6)), rbox(5, 10, 5, 1.1, tin).move((0, 2.6, s * 10.6)))
        m.add(can(3, 2, teal, 10, .5).move((0, 19, s * 11), tip=90 * s))
    m.add(rbox(12, 4, 26, 1.2, teal).move((0, 11.6, 0)), rbox(13, 11, 20, 2, tin).move((0, 14.6, 0)))
    m.add(rbox(.8, 6, 12, .3, dark).move((-6.6, 17, 0)))
    for k in range(5):
        m.add(ball((.5, 1, 1), [RED, YELLOW, GREEN, BLUE, PINK][k], 7, 4).shine(1.2).move((-7.2, 21, -4.6 + k * 2.3)))
    m.add(rbox(.4, 1.6, 8, .15, 0x7CF6FF).shine(1.0).move((-7.0, 18, 0)))
    m.add(can(2.4, 2.4, dark, 9, .3).move((0, 25, 0)), rbox(10, 9, 12.4, 2, 0xE8EDF8).move((0, 26.6, 0)))
    m.add(rbox(.8, 5.4, 10, .4, dark).move((-5, 28.4, 0)))
    for s in (-1, 1):
        m.add(ball((.6, 1.7, 1.7), 0x9DF7FF, 10, 6).shine(1.6).move((-5.4, 31.4, s * 2.5)), can(1.5, 1.4, RED, 8, .3).move((0, 31, s * 6.2), tip=90 * s))
    m.add(rbox(.3, .6, 4.6, .15, 0x9DF7FF).shine(1.2).move((-5.5, 28.9, 0)))
    return m.add(tube([(0, 35.4, 0), (0, 38, 0)], .3, dark, 5, 1), ball(.95, RED, 8, 5).shine(1.6).move((0, 38.3, 0)))


def arm():
    """One arm with a hand. The shoulder is the origin, and the arm goes to -x."""
    m = tube([(0, 0, 0), (-10, 1, 0), (-20, 0, 0)], [1.5, 1.4, 1.4], 0xC9D2E4, 8, 5)
    m.add(ball(2.3, 0x3FB8B0, 9, 6))
    m.add(rbox(5, 5, 6, 1.4, 0xFF8A3A, stand=False).move((-22, 0, 0)))
    return m


def balloons(k):
    m = empty()
    for x, y, r, c in ((0, 17, 4.4, GAY[k % 8]), (4.4, 12.6, 3.6, GAY[(k * 3 + 2) % 8])):
        m.add(ball((r, r * 1.2, r), c, 11, 7).shine(.12).move((x, y, 0)), tube([(0, 0, 0), (x, y - r * 1.15, 0)], .1, WHITE, 3, 1, close=False))
    return m


def plant():
    m = lathe([(6, 0), (8, 10), (8.6, 10), (8.6, 12), (0, 11.6)], 13, 0xF07BA8, 40)
    for k in range(9):
        a, q = k * 2.4, 10 + (k % 3) * 4
        m.add(tube([(0, 10, 0), (np.cos(a) * q * .5, 20 + k % 4 * 2, np.sin(a) * q * .5), (np.cos(a) * q, 15 + k % 4 * 3, np.sin(a) * q)], [.8, 2.4, .2], [0x4FB05E, 0x6CC46A][k % 2], 5, 6, flat=.25))
    return m


if __name__ == "__main__":
    r = Road(P)
    a = r.at_point
    t = Track(3, r, surface=0xE9D6B0, line=0xF58A3C, dash=0xF58A3C, walls=(0x35B8B0, 0xFFF3DC), side=0x9B7A52)
    t.island = True
    t.start = 6
    r.jump(a[18] - 8, 2.4, 14, 8)
    w = t.short(a[10] + 12, a[15] + 10, -1, [(-24, H + .8, 27), (8, H + .8, 28), (42, H + .8, 25)])

    here = Place((60, 82, -210 + 74 / 2.2), 2.2)
    t.around(here({**furniture(("shelf",)), "shell": shell()}), (0, 40, 30))
    # The shelf: three boards, two sides and a back.
    under = board(X0, Z0, X1, Z1, 0)
    under.f = under.f[under.n[under.f].mean(1)[:, 1] < .9]
    t.put(under.tidy())
    for q in ((X0, -38, X1, Z1), (-42, Z0, X1, -38), (X0, Z0, -114, -38)):
        t.put(board(*q, H))
    t.put(board(X0, Z0, X1, Z1 - 6, H * 2 + 3))
    for x in (X0 - 2, X1 + 2):
        t.put(rbox(4.5, H * 2 + 10, Z1 - Z0, 1, 0xC98A4A, (1, 5, 4)).move((x, -4, (Z0 + Z1) / 2)))
    # The back is a little in front of the wall of the room. In the same plane, that wall would take all light from it.
    for k in range(12):
        wide = (X1 - X0) / 12
        t.put(patch((X0 + k * wide, 0, Z0 + 1.2), (wide - .5, 0, 0), (0, H * 2, 0), 2, 9, [0xA9733E, 0xB98048, 0x9A6636][k % 3]))
    t.put(patch((X0, 0, Z0 + 1), (X1 - X0, 0, 0), (0, H * 2, 0), 9, 5, 0x5E3D22))

    t.low = .22
    rng = np.random.default_rng(5)
    for k in range(26):
        s = rng.uniform(1.6, 3.6)
        t.mid(flatcut(star(s, .52), 0xD4FFA0).shine(.8), (rng.uniform(X0 + 8, X1 - 8), rng.uniform(8, H * 2 - 6), Z0 + 1.8), 0)
    # Books in the middle of both boards, which hide the road behind them.
    t.put(standing(118, 3), (-62, 0, -4))
    t.put(standing(112, 8, deep=14), (-58, 0, -23), 0)
    t.put(standing(30, 5, (22, 31), 18).move(turn=90), (127, 0, 18))
    t.put(standing(70, 12, (20, 30), 16), (-20, H, -62))
    t.put(standing(36, 14, (20, 30), 16), (72, H, -46))
    t.mid(book(28, 5, 20, TEAL), (112, H, -34), 14)
    t.mid(book(26, 5, 20, RED), (112, H + 5, -34), 4)
    t.mid(plant(), (118, H, 30))
    t.mid(plant(), (-122, 0, -8), 40)
    t.mid(globe().move(size=.62), (113, H + 10, -34))
    t.mid(join(rbox(17, 21, 2, .6, YELLOW), patch((-6.6, 2.4, 1.1), (13.2, 0, 0), (0, 16, 0), 1, 1, 0x9BD8FF), flatcut(HEART * 5, RED).move((0, 10, 1.2))), (-122, H, 40), 40)
    t.mid(torch(18, 2, ORANGE), (-74, H, 41), 100)

    at = w.spot(62, 0, -.8)
    turn = w.turn(62) - 90
    t.put(robot(), at, turn)
    for s, name in ((1, "arm_l"), (-1, "arm_r")):
        p = at + V(0, 22, 0) + left_of(np.radians(w.turn(62))) * (s * 12.6)
        t.part(name, arm(), p, turn)
    t.mark("robot", *at, np.radians(w.turn(62)))
    w.under(54, 70, 9.6)

    # The road in front of the shelf hangs on balloons.
    k = 0
    for f in np.arange(a[16] - 10, a[21] - 6, 26):
        for s in (-1, 1):
            t.put(balloons(k), r.spot(f, s * (r.wide[r.i(f)] + 1.2), .4), k * 50)
            k += 1
    tops = [(x, H - 5 + (i % 2), 46) for i, x in enumerate(range(-126, 130, 28))]
    t.lights(tops, FAIRY, .7, 5.0)
    tops = [(x, H - 5, -66) for x in range(-34, 130, 27)]
    t.lights(tops, FAIRY, .7, 5.0)
    tops = [(x, H * 2 - 3, 40) for x in range(-126, 130, 36)]
    t.lights(tops, FAIRY, .7, 5.0)
    t.scatter([die(4.4, YELLOW), marble(2.2, RED), button(3, GREEN), spool(3, 6, PINK), coin(3), block(6, 4), crayon(13, BLUE, 1.4)], 8, 4, inside=(X0 + 3, Z0 + 3, X1 - 3, Z1 - 1), far=14)

    for f in (a[2] - 4, a[8] + 8, a[19] + 4):
        t.box_row(f)
    t.box_row(96, 1, w)
    t.pad(a[5] - 6)
    t.pad(a[17] + 20)
    t.pad(a[20] + 12, 1)
    t.star(a[3] + 12, 4)
    t.star(62, 0, 1.4, w)
    t.star(a[7] + 6, -3.4)
    t.star(a[18] - 3, 0, 4.2)
    t.star(a[21], -4)

    t.floor(X0, Z0, X1, Z1, lambda x, z: wooden(x, z + 7, 31, (0xDDA45E, 0xD49A54, 0xE3AE6A, 0xD9A058)), 0, 1024)
    l = Light(0x4A5CA8, 1.0, 1.7)
    if not t.plan_only:
        moonlight(l, 1.3, here)
        l.point((-60, 30, 40), 0xFFC27A, .30, 50, 5)
        l.point((70, 30, -44), 0xFF9FC0, .30, 50, 5)
        l.point((-86, 74, 8), 0xFFD08A, .34, 50, 5)
        l.point((60, 74, 0), 0x8FC8FF, .34, 50, 5)
        l.point((104, 34, -58), 0xFFB070, .30, 40, 4)
        l.point((-104, 60, -52), 0xB0A0FF, .30, 40, 4)
    t.build(l)
