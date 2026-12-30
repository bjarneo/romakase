"""Things that more than one track uses: blocks, books, pencils, lamps, animals of dust and the like. One unit is half a toy car."""
from kit import *
from light import Light, show
from road import Road, left_of, way
from track import Track

RED, ORANGE, YELLOW, GREEN, TEAL, BLUE, VIOLET, PINK = 0xE5483A, 0xF58A3C, 0xF7C948, 0x5DBB63, 0x35B8B0, 0x3F7FE0, 0x8A5BD6, 0xF07BA8
CREAM, WOOD, DARKWOOD, INK, WHITE, PAPER = 0xF6EAD0, 0xD9A566, 0x8A5A34, 0x2A2236, 0xFAF6F0, 0xF3E9D2
GAY = [RED, YELLOW, TEAL, VIOLET, ORANGE, BLUE, GREEN, PINK]
FAIRY = [0xFFC24A, 0xFF6B5E, 0x5FD8FF, 0x9DFF7A, 0xFF8AE0]


def cube(size, c=WOOD, mark=None, tone=RED, parts=2):
    """A wooden block with a picture on each side."""
    m = rbox(size, size, size, size * .09, c, (parts,) * 3)
    if mark is not None:
        s = flatcut(np.asarray(mark) * size * .33, tone).move((0, 0, .06))
        h = size / 2
        for turn in (0, 90, 180, 270):
            a = np.radians(turn)
            m.add(s.move((np.sin(a) * h, h, np.cos(a) * h), turn=turn))
        m.add(s.move((0, size, 0), tip=-90))
    return m


def flatcut(outline, c):
    """Only the front of a flat shape, for a picture on a wall."""
    m = slab(outline, .1, c)
    m.f = m.f[m.n[m.f].mean(1)[:, 2] > .9]
    return m.tidy()


HEART = np.array([(0, -.95), (.55, -.4), (.95, .1), (.95, .5), (.7, .82), (.35, .82), (0, .5), (-.35, .82), (-.7, .82), (-.95, .5), (-.95, .1), (-.55, -.4)])
MOON = np.array([(.35, -.95), (-.3, -.85), (-.8, -.4), (-.95, .1), (-.75, .6), (-.3, .92), (.35, .95), (-.05, .55), (-.2, .05), (-.05, -.5)])
MARKS = [star(1, .5), HEART, MOON, circle(.8, 12), np.array([(-.8, -.7), (.8, -.7), (0, .85)]), np.array([(-.7, -.7), (.7, -.7), (.7, .7), (-.7, .7)])]


def block(size, k):
    """Block number k: other colours and other pictures."""
    c = [WOOD, 0xEBC78E, 0xC98F55][k % 3]
    return cube(size, c, MARKS[k % len(MARKS)], GAY[(k * 3) % 8])


def brick(w, h, d, c, knobs=True, k=2.6):
    """A plastic brick with square knobs."""
    m = rbox(w, h, d, .22, c, (max(1, int(w / 5)), max(1, int(h / 5)), max(1, int(d / 5))))
    if knobs:
        nx, nz = max(1, round(w / k)), max(1, round(d / k))
        for i in range(nx):
            for j in range(nz):
                q = rbox(1.3, .55, 1.3, .16, c)
                q.f = q.f[q.n[q.f].mean(1)[:, 1] > -.5]
                m.add(q.tidy().move(((i + .5) * w / nx - w / 2, h - .05, (j + .5) * d / nz - d / 2)))
    return m


def pillar(h, k, r=2.0, high=4.0):
    """Blocks on top of each other, for what stands under a road."""
    m, y = empty(), 0.0
    while y < h - .1:
        n = min(high, h - y)
        if h - y - n < 1.5:
            n = h - y
        c = GAY[(k + int(y)) % 8]
        m.add((rbox(r * 1.9, n, r * 1.9, .25, c) if (k + int(y / 4)) % 2 else can(r, n, c, 10, .25)).move((0, y, 0), turn=(k * 37 + y * 11) % 30 - 15))
        y += n
    return m


def book(w, h, d, c, lines=YELLOW, parts=(1, 1, 2)):
    """A book that lies down: w to the side, h high, d long. Its back is at -x."""
    t = min(.7, h * .16)
    m = rbox(w, t, d, .15, c, (parts[0], 1, parts[2]))
    m.add(rbox(w, t, d, .15, c, (parts[0], 1, parts[2])).move((0, h - t, 0)))
    m.add(rbox(t * 1.4, h, d, .3, c, (1, 1, parts[2])).move((-w / 2 + t * .5, 0, 0)))
    pages = rbox(w - 1.6, h - 2 * t, d - 1.4, .05, PAPER, (1, 1, parts[2])).move((0.2, t, 0))
    pages.f = pages.f[np.abs(pages.n[pages.f].mean(1)[:, 1]) < .5]
    m.add(pages.tidy())
    for z in (-.32, .32):
        m.add(patch((-w / 2 - .12, h * .1, d * z - d * .03), (0, 0, d * .06), (0, h * .8, 0), 1, 1, lines))
    return m


def tent(w, h, d, c, tone=YELLOW):
    """An open book that stands like a tent, so that a road goes through it: w wide inside, h high, d deep."""
    m = empty()
    a = np.degrees(np.arctan2(w / 2 + 1, h))
    long = np.hypot(w / 2 + 1, h) + .8
    for s in (1, -1):
        cover = rbox(.7, long, d, .15, c, (1, 3, 2))
        page = rbox(1.6, long - 1.2, d - 1.6, .1, PAPER, (1, 3, 2)).move((-s * 1.1, .9, 0))
        leaf = join(cover, page, *[rbox(.2, .5, d * .5, .1, tone).move((s * .4, long * q, 0)) for q in (.3, .7)])
        m.add(leaf.move((0, -long, 0)).move(roll=s * a).move((0, h + .4, 0)))
    m.add(tube([(0, h + .5, -d / 2), (0, h + .5, d / 2)], .9, c, 8, 3, soft=False))
    return m


def pencil(long, c, r=1.0):
    """A pencil along z, with its tip at the front. It lies on the ground."""
    q = [(0, -long / 2), (r * .95, -long / 2), (r * .95, -long / 2 + 1.8), (r * 1.08, -long / 2 + 1.8), (r * 1.08, -long / 2 + 3.0), (r, -long / 2 + 3.0), (r, long / 2 - r * 4), (r * .3, long / 2 - r * 1.1), (0, long / 2)]
    m = lathe(q, 6, c, 20)
    y = m.p[:, 1]
    col = np.where((y < -long / 2 + 1.7)[:, None], rgb(0xF08FA0), rgb(c))
    m.paint(col)
    # Hard rings of colour need own corners, so the parts are cut by their triangles.
    m = m.flat() if False else m
    mid = m.p[m.f].mean(1)[:, 1]
    out = empty()
    for lo, hi, tone in ((-1e9, -long / 2 + 1.8, 0xF08FA0), (-long / 2 + 1.8, -long / 2 + 3.0, 0xD8D0C0), (-long / 2 + 3.0, long / 2 - r * 4, c), (long / 2 - r * 4, long / 2 - r * 1.1, 0xF0D0A0), (long / 2 - r * 1.1, 1e9, c)):
        o = m.copy()
        o.f = m.f[(mid >= lo) & (mid < hi)]
        if len(o.f):
            out.add(o.tidy().paint(tone))
    return out.move(tip=90).move((0, r * .9, 0))


def crayon(long, c, r=1.1):
    m = lathe([(0, -long / 2), (r, -long / 2), (r, long / 2 - r * 2.4), (r * .75, long / 2 - r * 2.2), (r * .35, long / 2 - .2), (0, long / 2)], 9, c, 45)
    for z in (-.38, .22):
        m.add(lathe([(r + .04, long * z - .5), (r + .04, long * z + .5)], 9, INK, 45))
    m.add(lathe([(r + .03, -long * .33), (r + .03, long * .17)], 9, mix(c, WHITE, .45), 45))
    return m.move(tip=90).move((0, r, 0))


def marble(r, c, tone=WHITE):
    m = ball(r, c, 10, 6).move((0, r, 0))
    s = np.sin(m.p[:, 0] / r * 2.4 + m.p[:, 1] / r * 1.7) * .5 + .5
    m.c = mix(np.broadcast_to(rgb(c), m.p.shape), np.broadcast_to(rgb(tone), m.p.shape), np.round(s) * .8)
    return m.shine(.08)


def button(r, c):
    m = lathe([(r, 0), (r, .5), (r * .85, .8), (r * .72, .5), (0, .5)], 12, c, 60)
    for a in range(4):
        m.add(disc(r * .13, 6, INK).move((0, .04, 0)).move((np.cos(a * PI / 2 + .8) * r * .3, .5, np.sin(a * PI / 2 + .8) * r * .3)))
    return m


def coin(r, c=0xE8B84A):
    m = lathe([(r, 0), (r, .5), (r * .86, .5), (r * .84, .4), (0, .4)], 14, c, 30)
    q = star(r * .5, .5)
    s = Mesh(np.c_[np.append(q[:, 0], 0), np.full(11, .46), np.append(-q[:, 1], 0)], [(10, i, (i + 1) % 10) for i in range(10)], np.tile(V(0, 1, 0), (11, 1)), 0xFFE08A)
    return m.add(s)


def die(size, c=WHITE, dot=INK):
    m = rbox(size, size, size, size * .16, c, (1, 1, 1), stand=False)
    spots = {0: [(0, 0)], 1: [(-.5, -.5), (.5, .5)], 2: [(-.5, -.5), (0, 0), (.5, .5)], 3: [(-.5, -.5), (.5, .5), (-.5, .5), (.5, -.5)]}
    d = disc(size * .095, 6, dot).move((0, .04, 0))
    faces = [(0, 0, 0), (90, 0, 0), (0, 0, 90), (0, 0, -90), (-90, 0, 0)]
    for k, (tip, turn, roll) in enumerate(faces):
        for x, z in spots[k % 4]:
            m.add(d.move((x * size * .5, size / 2, z * size * .5)).move(tip=tip, roll=roll))
    return m.move((0, size / 2, 0))


def spool(r, h, c):
    return lathe([(r, 0), (r, h * .14), (r * .78, h * .2), (r * .78, h * .8), (r, h * .86), (r, h), (0, h)], 11, c, 30).paint(lambda p, n: np.where(((p[:, 1] > h * .19) & (p[:, 1] < h * .81) & (np.hypot(p[:, 0], p[:, 2]) < r * .8))[:, None], rgb(c), rgb(WOOD)))


def fluff(r, c=0x8E8AA0, seed=1, eyes=True):
    """A small animal of dust with large eyes. It lives under furniture."""
    m = ball(1, c, 12, 7)
    k = 1 + .16 * noise(m.p * 3.1 + seed * 7.7, .55, seed)
    m.p = m.p * k[:, None] * r
    m = m.flat() if False else m
    m.p[:, 1] += r * .82
    m.p[:, 1] = np.maximum(m.p[:, 1], 0)
    m.c = mix(np.broadcast_to(rgb(c), m.p.shape), np.broadcast_to(rgb(0xD8D4E8), m.p.shape), np.clip(k - .95, 0, 1) * 3)
    if eyes:
        for s in (-1, 1):
            m.add(ball(r * .24, WHITE, 8, 5).shine(.35).move((s * r * .33, r * 1.02, r * .82)))
            m.add(ball(r * .13, INK, 6, 4).move((s * r * .31, r * 1.03, r * 1.0)))
    for a in range(5):
        q = V(np.cos(a * 1.3) * .8, 1.75 + .1 * (a % 2), np.sin(a * 1.3) * .6) * r
        m.add(tube([q * V(.6, .85, .6), q, q * V(1.25, 1.12, 1.2)], [.05 * r, .04 * r, .01 * r], c, 3, 2, close=False))
    return m


def sock(c, tone, long=16, r=3.2, stripes=3):
    """A sock that lies on the floor."""
    q = [(0, 0, long * .55), (0, 0, long * .15), (r * .2, 0, -long * .2), (r * 1.4, 0, -long * .42), (r * 2.6, 0, -long * .48)]
    m = tube(q, [r * .95, r, r * 1.12, r * 1.05, r * .75], c, 10, 14, flat=.42)
    t = m.p[:, 2]
    for k in range(stripes):
        z = long * (.42 - k * .16)
        m.c = np.where((np.abs(t - z) < long * .045)[:, None], rgb(tone), m.c)
    m.c = np.where((m.p[:, 0] > r * 2.2)[:, None], rgb(tone), m.c)
    m.p[:, 1] += .25 * noise(m.p, 3.0, 3)
    m.p[:, 1] -= m.p[:, 1].min()
    m.add(tube([(0, r * .4, long * .53), (0, r * .4, long * .6)], [r * 1.05, r * 1.08], tone, 10, 1, flat=.46))
    return m


def ruler(long, w=5.0, c=0xF2D06A):
    m = rbox(w, .5, long, .1, c, (1, 1, max(1, int(long / 8))))
    for i in range(1, int(long / 1.5)):
        n = w * (.42 if i % 5 == 0 else .22)
        m.add(patch((-w / 2 + .1, .52, -long / 2 + i * 1.5), (0, 0, .3), (n, 0, 0), 1, 1, INK))
    return m


def torch(long=22, r=2.6, c=BLUE):
    """A torch that lies on the floor. Its light goes to +z."""
    m = lathe([(0, 0), (r * .8, 0), (r * .85, .8), (r * .85, long * .62), (r * .8, long * .66), (r * 1.45, long * .86), (r * 1.5, long * .97), (r * 1.4, long), (r * 1.25, long * .97), (0, long * .92)], 14, c, 35)
    m.paint(lambda p, n: np.where((p[:, 1] > long * .84)[:, None], rgb(YELLOW), np.where((p[:, 1] < long * .08)[:, None], rgb(YELLOW), rgb(c))))
    m.add(can(r * 1.2, .1, 0xFFF3C8, 14, .01).shine(6).move((0, long * .95, 0)))
    m = m.move(tip=90).move((0, r * 1.5, 0))
    return m.add(rbox(1.2, .5, 2.6, .2, RED).move((0, r * 2.28, long * .42)))


def mushroom_lamp(h=26, r=13, c=0xFFB25E):
    """A night lamp as a mushroom. Its hat glows."""
    m = lathe([(0, 0), (r * .5, 0), (r * .46, 1.5), (r * .3, h * .3), (r * .27, h * .62), (0, h * .62)], 16, 0xF8E6C4, 40).shine(.55)
    hat = lathe([(0, h * .56), (r * .92, h * .54), (r, h * .6), (r * .93, h * .76), (r * .66, h * .92), (r * .3, h * .99), (0, h)], 20, c, 50).shine(1.1)
    for a, b, s in ((.3, .72, .2), (1.5, .8, .16), (2.7, .7, .22), (4.0, .82, .15), (5.2, .73, .19)):
        rr = r * (.96 - max(0, b - .74) * 1.3)
        hat.add(ball((r * s, r * s, r * .06), 0xFFF2D0, 8, 5).shine(1.3).move((0, 0, rr), tip=-(b - .55) * 150).move((0, h * b, 0), turn=np.degrees(a)))
    return m.add(hat)


def bear(h=30, c=0xB9783F, belly=0xE8C08A, faces=1500):
    """A teddy bear that sits."""
    k = h / 30
    def f(p):
        p = p / k
        b = smin(.9, s_ball(p, (0, 8, 0), (7.4, 8.4, 6.6)), s_ball(p, (0, 20.5, .6), (7.4, 6.6, 6.4)),
                 s_ball(p, (6.3, 26, -.4), (2.9, 2.9, 1.7)), s_ball(p, (-6.3, 26, -.4), (2.9, 2.9, 1.7)),
                 s_limb(p, (6, 12.5, 1), (10.5, 6, 5), 2.7, 2.6), s_limb(p, (-6, 12.5, 1), (-10.5, 6, 5), 2.7, 2.6),
                 s_limb(p, (4.5, 3, 3), (8, 3, 11), 3.2, 3.2), s_limb(p, (-4.5, 3, 3), (-8, 3, 11), 3.2, 3.2))
        return smin(.5, b, s_ball(p, (0, 18.6, 6.6), (3.5, 2.7, 2.6))) * k
    m = solid(f, V(-15, 0, -8) * k, V(15, 30, 16) * k, .55 * k, faces, c)
    q = m.p / k
    light = (np.linalg.norm((q - V(0, 8, 6)) / V(4.6, 5.6, 3.5), axis=1) < 1) | (np.linalg.norm((q - V(0, 18.6, 8)) / V(3.7, 2.8, 3), axis=1) < 1) | (np.linalg.norm(q - V(8.2, 3, 14), axis=1) < 2.6) | (np.linalg.norm(q - V(-8.2, 3, 14), axis=1) < 2.6) | (np.linalg.norm((q - V(6.3, 26, 1.2)) / V(1.9, 1.9, 1), axis=1) < 1) | (np.linalg.norm((q - V(-6.3, 26, 1.2)) / V(1.9, 1.9, 1), axis=1) < 1)
    m.c = np.where(light[:, None], rgb(belly), rgb(c))
    for s in (-1, 1):
        m.add(ball(.95 * k, INK, 8, 6).move(V(s * 3, 21.6, 6.5) * k), ball(.3 * k, WHITE, 6, 4).shine(.8).move(V(s * 3 + .3, 22, 7.35) * k))
    return m.add(ball(V(1.3, 1, .9) * k, INK, 8, 6).move(V(0, 19.8, 9) * k))


if __name__ == "__main__":
    import os
    all_ = [block(6, 0), block(6, 1), block(6, 2), brick(8, 3, 5, RED), pillar(14, 1), book(18, 5, 26, BLUE), tent(18, 14, 14, RED), pencil(26, YELLOW), crayon(14, GREEN), marble(2, BLUE), button(3, PINK), coin(3), die(4), spool(3, 6, TEAL), fluff(3), sock(RED, WHITE), ruler(40), torch(), mushroom_lamp(), bear()]
    for m in all_:
        print(len(m.f), end=" ")
    show(os.environ.get("OUT", ".") + "/toys.png", all_)
