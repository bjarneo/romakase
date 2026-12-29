"""Track 2, Desk Lamp Hill: over an open notebook, up a hill of books, and around a very large lamp."""
from room import *

P = [(62, .8, 78), (4, .8, 80), (-58, .8, 77), (-116, .8, 68), (-144, .8, 28), (-138, 5, -18), (-106, 13, -56), (-58, 20, -74), (-6, 20, -72), (40, 14, -52),
     (90, 3, -70), (134, .8, -54), (143, .8, -16), (114, .8, 3), (84, .8, 2), (66, .8, 21), (84, .8, 40), (114, .8, 38), (139, .8, 45), (149, .8, 62), (138, .8, 78), (108, .8, 82)]
X0, X1, Z0, Z1 = -168, 172, -102, 104


def giant_lamp(c=0xF0483A):
    """The lamp stands at the origin, and its head hangs over the right side."""
    steel = 0xD7DEEC
    m = lathe([(0, 0), (24, 0), (25, 1.5), (22, 5), (9, 8), (0, 9)], 26, c, 40)
    m.add(tube([(0, 6, 0), (-34, 74, -4)], 2.4, steel, 8, 3, soft=False), tube([(-3, 6, 3), (-37, 74, -1)], .9, steel, 6, 1, soft=False))
    m.add(ball(6.4, c, 14, 9).move((-35, 74, -3)), tube([(-35, 74, -3), (28, 118, 2)], 2.4, steel, 8, 3, soft=False))
    head = lathe([(27, -24), (25.6, -24), (21, -8), (11, 7), (6, 12), (0, 13)], 24, c, 60)
    head.add(lathe([(25.4, -23.6), (20, -8), (10, 5), (0, 7)], 24, 0xFFF2D0, 60).around().shine(.8))
    head.add(ball(10, 0xFFF6DC, 16, 10).shine(3.0).move((0, -9, 0)))
    m.add(ball(5, c, 12, 8).move((28, 118, 2)), head.move((36, 112, 4), roll=16))
    m.add(tube([(-14, 2, -18), (-30, 1, -40), (-44, 1, -100), (-44, -8, -110)], 1.0, INK, 6, 14))
    return m


def pencil_cup():
    m = lathe([(0, 0), (12, 0), (12.6, 2), (12.6, 27), (11.4, 27), (11.2, 4)], 16, 0x35B8B0, 40)
    m.c = np.where(((m.p[:, 1] > 10) & (m.p[:, 1] < 17))[:, None], rgb(WHITE), m.c)
    for k in range(6):
        a = k * 1.05
        m.add(pencil(50, GAY[(k * 3) % 8], 1.6).move((0, 0, 0), tip=-90).move((0, 27, 0)).move((np.cos(a) * 5, 0, np.sin(a) * 5), roll=-np.cos(a) * 9, tip=np.sin(a) * 9))
    return m


def alarm_clock(c=0xF7B733):
    """Its face looks to +z."""
    m = can(17, 13, c, 24, 2.4).move((0, 21, -6.5), tip=90)
    m.add(disc(14.6, 24, 0xFFF9EA).move((0, 21, 6.7), tip=90).shine(.5))
    for k in range(12):
        a = k * PI / 6
        m.add(rbox(1.0, 2.8 if k % 3 == 0 else 1.6, .3, .1, INK, stand=False).move((np.sin(a) * 12, 21 + np.cos(a) * 12, 6.9), roll=-np.degrees(a)))
    m.add(rbox(1.5, 8, .4, .15, INK).move((0, 21, 7.2), roll=52), rbox(1.1, 11, .4, .15, RED).move((0, 21, 7.5), roll=-20), ball(1.5, INK, 8, 5).move((0, 21, 7.4)))
    for s in (-1, 1):
        m.add(lathe([(7.4, 0), (6.6, 4), (3, 6.4), (0, 7)], 14, 0xE8EDF6, 60).move((s * 10.5, 35.5, 0), roll=-s * 32), can(1.6, 9, c, 8, .4).move((s * 10, 0, 0), roll=s * 20))
    return m.add(tube([(-5, 41, 0), (0, 46, 0), (5, 41, 0)], 1.0, 0xE8EDF6, 6, 6))


def tape(r=16, w=11, c=0x7FC8F0):
    """A roll of tape that stands, so that the road goes through it along z."""
    m = lathe([(r * .7, -w / 2), (r, -w / 2), (r, w / 2), (r * .7, w / 2), (r * .7, -w / 2)], 28, c, 30)
    q = np.hypot(m.p[:, 0], m.p[:, 2]) < r * .74
    m.c = np.where(q[:, None], rgb(0xF6EAD0), rgb(c))
    return m.move(tip=90)


def scissors(c=RED):
    m = empty()
    for s in (-1, 1):
        h = slab([(-1.2, 0), (1.6, 0), (1.8, 20), (0, 27)], .8, 0xDCE4F0, .15).move(roll=s * 13)
        h.add(rbox(2.6, 9, 1.4, .5, c).move((0, -8, 0), roll=s * 13), ring(4.4, 1.3, c, 14, 6).move((s * 5.2, -13, 0), tip=90))
        m.add(h.move((0, 0, s * .5)))
    return m.add(can(1.2, 2.4, 0xAEB8CC, 8, .2).move((0, 0, -1.2), tip=90)).move((0, 1.6, 0), tip=-90)


def cactus():
    m = lathe([(0, 0), (7, 0), (9.4, 11), (10, 11), (10, 13), (0, 12.6)], 14, 0xD9704A, 40)
    f = lambda p: smin(1.2, s_limb(p, (0, 10, 0), (0, 30, 0), 6.2, 5.2), s_limb(p, (4, 20, 0), (10.5, 20, 0), 2.6, 2.8), s_limb(p, (10.5, 20, 0), (11, 27, 0), 2.8, 2.6), s_limb(p, (-4, 16, 0), (-9.5, 16, 0), 2.4, 2.6), s_limb(p, (-9.5, 16, 0), (-10, 22, 0), 2.6, 2.4)) + .35 * np.cos(np.arctan2(p[..., 0], p[..., 2]) * 9)
    g = solid(f, V(-14, 9, -8), V(15, 38, 8), .75, 760, 0x55B867)
    m.add(g, eyes_(5.6, 25))
    for k in range(5):
        a = k * 2 * PI / 5
        m.add(ball((2.2, 1, 2.2), PINK, 7, 4).move((np.cos(a) * 2.6, 35.6, np.sin(a) * 2.6)))
    return m.add(ball(1.5, YELLOW, 7, 5).move((0, 36.2, 0)))


def eyes_(z, y, r=1.35, apart=2.3):
    m = empty()
    for s in (-1, 1):
        m.add(ball((r, r * 1.2, r * .6), WHITE, 9, 6).shine(.3).move((s * apart, y, z)), ball((r * .55, r * .7, r * .4), INK, 7, 5).move((s * apart * .92, y, z + r * .42)))
    return m.add(tube([(-1.2, y - 2.6, z + .4), (0, y - 3.3, z + .5), (1.2, y - 2.6, z + .4)], .3, INK, 4, 4))


def paper_plane():
    w, f = [], []
    for s in (-1, 1):
        a, b, c, d = V(0, 0, 12), V(s * 10, 3.4, -10), V(s * 1.6, 2.8, -10), V(0, -1.6, -10)
        for tri in ((a, b, c), (a, c, d)):
            w += tri
    m = Mesh(w, np.arange(len(w)).reshape(-1, 3), np.tile(V(0, 1, 0), (len(w), 1)), WHITE).flat()
    return m.add(m.copy().around())


def cradle():
    """A frame over the short way. The ball that hangs in it is a part of its own."""
    m = empty()
    for x in (-13, 13):
        for z in (-7, 7):
            m.add(tube([(x, 0, z), (x, 25, z * .3)], .8, 0xE3B34A, 7, 1, soft=False))
        m.add(ball(1.4, 0xE3B34A, 8, 5).move((x, 25, 0)))
    return m.add(tube([(-13, 25, 0), (13, 25, 0)], .9, 0xE3B34A, 7, 2, soft=False))


if __name__ == "__main__":
    r = Road(P)
    a = r.at_point
    t = Track(2, r, surface=0xF1EBDC, line=0x5C8FE8, dash=0xF08A9C, walls=(0x3F7FE0, 0xFFF6E6), side=0xBFA98A)
    t.island = True
    t.start = 16
    r.jump(a[9] + 2, 2.6, 14, 8)
    w = t.short(a[11] + 10, a[19] + 4, 1, [(153, .8, -14), (158, .8, 10), (158, .8, 32)])

    here = Place((172, 78, 40), 1.75, 90)
    t.around(here({**furniture(("desk",)), "shell": shell()}), (0, 26, 0))
    desk_top = rbox(X1 - X0, 11, Z1 - Z0, 2.2, 0xE0AE72, (5, 1, 3)).move(((X0 + X1) / 2, -11.05, (Z0 + Z1) / 2))
    desk_top.f = desk_top.f[desk_top.n[desk_top.f].mean(1)[:, 1] < .9]
    t.put(desk_top.tidy())

    lamp_at = V(-26, 0, 2)
    t.put(giant_lamp(), lamp_at)
    t.glow(lamp_at + V(38, 98, 6), 0xFFE2A0, 62)
    t.keep.append((lamp_at[0], lamp_at[2], 26))
    t.put(tape(), r.spot(a[1] + 6, 0, 9), r.turn(a[1] + 6))
    r.under(a[1] - 2, a[1] + 14, 9.5)
    t.put(pencil_cup(), (-104, 0, -4), 20)
    t.put(alarm_clock(), (110, 0, -28), 235)
    t.put(cactus(), (10, 0, -30), 20)
    t.mid(scissors(), (-84, 0, 30), 60)
    t.mid(paper_plane(), (40, 9, -14), 200, 1.0, -14)
    t.put(cradle(), w.spot(62, 0, -.8), w.turn(62))
    t.part("ball", join(ball(4.6, 0xF2506E, 14, 9).shine(.12).move((0, -19.6, 0)), tube([(0, 0, 0), (0, -15.4, 0)], .25, WHITE, 4, 1)), w.spot(62, 0, 24.2), w.turn(62))
    t.mark("ball", *w.spot(62, 0, 24.2), np.radians(w.turn(62)))

    def books(h, k):
        m, y = empty(), 0.0
        while y < h - .2:
            q = min(5.2, h - y)
            if h - y - q < 2.4:
                q = h - y
            m.add(book(22 + (k * 7 + int(y)) % 5, q, 17, GAY[(k * 3 + int(y / 4)) % 8]).move((0, y, 0), turn=(k * 53 + int(y) * 17) % 17 - 8))
            y += q
        return m
    t.props(books, 19, 2.4, wide=9)
    for k in range(3):
        t.mid(book(26, 5, 34, GAY[(k * 5 + 4) % 8]), (-148 + k, k * 5, -84), 84 + k * 7)
    t.scatter([crayon(16, GREEN, 1.6), rbox(9, 4, 5, 1, 0xF6A6B8), pencil(30, YELLOW, 1.3), join(spool(4, 7, RED)), block(8, 1), crayon(16, VIOLET, 1.6), die(5), button(3, TEAL), marble(2.4, BLUE), coin(3.6), pencil(28, RED, 1.3), marble(2, GREEN)], 26, 3, inside=(X0 + 4, Z0 + 4, X1 - 4, Z1 - 4))

    for f in (a[2] + 20, a[8] - 10, a[15]):
        t.box_row(f)
    t.box_row(86, 1, w)
    t.pad(a[4] + 10)
    t.pad(a[9] - 16)
    t.pad(a[17] + 8)
    t.star(62, 0, 1.4, w)
    t.star(a[3] + 8, 4)
    t.star(a[7] + 6, -3.6)
    t.star(a[9] + 7, 0, 4.6)
    t.star(a[14] + 10, 4)

    def lines(x, z, x0, z0, w, h, turn, tone):
        c, s = np.cos(turn), np.sin(turn)
        u, v = (x - x0) * c - (z - z0) * s, (x - x0) * s + (z - z0) * c
        inside = (np.abs(u) < w / 2) & (np.abs(v) < h / 2)
        rule = np.abs((v / 7) % 1 - .5) < .05
        col = np.where(rule[..., None], rgb(0x9CC0F0), rgb(tone))
        edge = np.abs(np.abs(u) - w / 2 + 9) < .4
        return inside, np.where(edge[..., None], rgb(0xF0A0A8), col)

    def paint(x, z):
        c = wooden(x + 40, z, 26, (0xD9A468, 0xD09A5E, 0xDFAE74, 0xD5A064)) 
        for q in ((-20, 66, 210, 66, .02, 0xFBF6EA), (92, 24, 96, 62, -.1, 0xF9EFD8), (-104, -30, 70, 100, .24, 0xEAF3FF)):
            k, col = lines(x, z, *q)
            c = np.where(k[..., None], col, c)
        # A drawing of a child: a sun, a house and flowers.
        for x0, z0, rr, tone in ((112, 14, 9, YELLOW), (-104, -8, 8, RED), (-88, -40, 6, GREEN), (-60, 40, 6, VIOLET)):
            d = np.hypot(x - x0, z - z0)
            an = np.arctan2(x - x0, z - z0)
            k = (np.abs(d - rr) < .7) | ((d > rr + 2) & (d < rr + 6) & (np.abs(np.sin(an * 4)) < .16))
            c = np.where(k[..., None], rgb(tone), c)
        return c
    t.floor(X0 + 1, Z0 + 1, X1 - 1, Z1 - 1, paint, 0, 1536)
    l = Light(0x4A5CA8, 1.0, 1.6)
    if not t.plan_only:
        moonlight(l, 1.0, here)
        l.spot(lamp_at + V(38, 100, 6), lamp_at + V(24, 0, 4), 0xFFE2AE, .95, 128, .7, 8)
        l.point((-120, 40, 40), 0xFF9AB8, .16, 50, 6)
        l.point((130, 40, 50), 0x8FD0FF, .22, 50, 6)
        l.point((-60, 60, -80), 0xFFC890, .2, 50, 6)
    t.build(l)
