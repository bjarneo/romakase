"""The eight toy cars, their wheels, and the things that lie on the road: data/models.png.

Each car has a body and a top. The top sits on a spring in the game: the head of a driver, the ears of the mouse, the head of the duck.
The front of a car looks to +z, and it stands on y = 0. The places of the wheels are in WHEELS of `src/maps.blood`.
"""
import sys

from toys import *
from light import Light


def eyes(m, at, r, apart, look=(0, 0, 1), pupil=.55, white=WHITE):
    """Two large eyes with a light in each one."""
    at = V(*at)
    for s in (-1, 1):
        p = at + V(s * apart, 0, 0)
        m.add(ball((r, r * 1.15, r * .7), white, 8, 5).shine(.25).move(p))
        q = p + V(-s * r * .12, 0, r * .42)
        m.add(ball((r * pupil, r * pupil * 1.2, r * .45), INK, 7, 4).move(q), ball(r * .2, WHITE, 4, 3).shine(.9).move(q + V(r * .16, r * .28, r * .36)))
    return m


def lamps(m, x, y, z, r=.17, back=None, c=0xFFF2B8):
    for s in (-1, 1):
        m.add(ball((r, r, r * .6), c, 8, 5).shine(.95).move((s * x, y, z)))
        if back:
            m.add(rbox(.3, .16, .12, .05, 0xFF3B30, stand=False).shine(.6).move((s * back[0], back[1], back[2])))
    return m


def peg(c, skin=0xFFD9B0, hat=None):
    """The head and shoulders of a small wooden driver. Its middle is at the neck."""
    m = lathe([(0, -.35), (.36, -.35), (.34, -.1), (.16, .02), (0, .02)], 10, c, 50)
    m.add(ball((.33, .34, .33), skin, 12, 8).move((0, .32, 0)))
    eyes(m, (0, .34, .27), .085, .125)
    if hat:
        m.add(lathe([(.35, .0), (.36, .12), (.27, .28), (.1, .36), (0, .37)], 12, hat, 60).move((0, .34, -.03), tip=-12))
    return m


def tin():
    m = tube([(0, .62, -1.35), (0, .66, -1.0), (0, .68, -.2), (0, .64, .7), (0, .56, 1.3), (0, .52, 1.45)], [.3, .62, .78, .7, .5, .3], 0xE8372C, 12, 10, flat=.62, soft=False)
    m.c = np.where(((np.abs(m.p[:, 0]) < .2) & (m.p[:, 1] > .6))[:, None], rgb(0xFFF3DC), m.c)
    m.add(rbox(1.5, .16, 2.0, .07, 0x9C1F22, stand=False).move((0, .36, 0)))
    m.add(slab(circle(.3, 12), .05, WHITE).move((.71, .68, .45), turn=82), slab(circle(.3, 12), .05, WHITE).move((-.71, .68, .45), turn=-82))
    m.add(slab(star(.24, .5), .06, 0xFFC23A).move((.74, .68, .45), turn=82), slab(star(.24, .5), .06, 0xFFC23A).move((-.74, .68, .45), turn=-82))
    m.add(lathe([(.42, 0), (.5, .1), (.42, .16), (.34, .02)], 12, 0x2B2030, 40).move((0, 1.08, -.3)))
    m.add(rbox(1.5, .08, .42, .04, 0xFFC23A, stand=False).move((0, 1.18, -1.32), tip=-10))
    for s in (-1, 1):
        m.add(rbox(.08, .5, .3, .03, 0xE8372C, stand=False).move((s * .55, .95, -1.28)))
        m.add(can(.1, .5, 0xD8DCE8, 8, .03).move((s * .28, .5, -1.7), tip=90))
    m.add(rbox(.8, .2, .12, .05, 0xE6E9F2, stand=False).move((0, .5, 1.42)))
    return lamps(m, .42, .66, 1.22, .16, (.42, .62, -1.4)), peg(0x3F7FE0, hat=0xFFF3DC).move((0, 1.32, -.32))


def bus():
    m = rbox(1.66, .55, 2.75, .16, 0xF7B733).move((0, .32, 0))
    m.add(rbox(1.56, .62, 2.5, .2, 0xE9B77B).move((0, .84, -.06)), rbox(1.66, .14, 2.62, .07, 0xD8402E).move((0, 1.44, -.06)))
    for s in (-1, 1):
        for k, c in enumerate((0xE8604A, 0x4FA3E8, 0x62BE6A)):
            z = .72 - k * .74
            m.add(slab(circle(.24, 10), .04, 0x3A2A3E).move((s * .775, 1.15, z), turn=90 * s))
            m.add(ball((.1, .19, .19), 0xFFD9B0, 7, 4).move((s * .76, 1.1, z)), ball((.1, .1, .2), c, 6, 4).move((s * .77, 1.25, z)))
        m.add(rbox(.05, .1, 2.5, .02, 0xFFF3DC, stand=False).move((s * .84, .62, 0)))
    m.add(slab([(-.6, -.24), (.6, -.24), (.6, .24), (-.6, .24)], .04, 0x3A2A3E).move((0, 1.14, 1.19)))
    m.add(slab([(-.6, -.24), (.6, -.24), (.6, .24), (-.6, .24)], .04, 0xFFE9A8).shine(.45).move((0, 1.14, -1.31), turn=180))
    eyes(m, (0, 1.14, 1.2), .17, .3)
    m.add(rbox(1.0, .13, .1, .05, WHITE, stand=False).move((0, .5, 1.38)))
    top = join(rbox(.7, .3, .5, .08, 0x8A5A34).move((0, 0, .3)), rbox(.5, .24, .45, .08, 0x35B8B0).move((.1, 0, -.35), turn=12), tube([(-.4, .32, .3), (0, .38, .3), (.4, .32, .3)], .04, YELLOW, 4, 4))
    return lamps(m, .56, .62, 1.36, .15, (.6, .6, -1.38)), top.move((0, 1.57, -.1))


def mouse():
    grey, pink = 0xA9A4D8, 0xFF9DBE
    f = lambda p: smin(.18, s_ball(p, (0, .78, -.25), (.84, .74, 1.15)), s_ball(p, (0, .66, .75), (.56, .5, .78)))
    m = solid(f, V(-1.1, 0, -1.6), V(1.1, 1.8, 1.8), .085, 420, grey)
    m.c = np.where((m.p[:, 1] < .5)[:, None], rgb(0xE8E4FA), m.c)
    eyes(m, (0, 1.02, 1.16), .19, .27)
    m.add(ball(.15, pink, 8, 6).move((0, .72, 1.56)))
    for s in (-1, 1):
        for k in (-.5, .5):
            m.add(tube([(s * .2, .66, 1.4), (s * .72, .7 + k * .3, 1.36)], [.022, .01], WHITE, 3, 1))
    ears = empty()
    for s in (-1, 1):
        ears.add(ball((.46, .5, .12), grey, 12, 8).move((s * .56, .36, 0), turn=s * 8), ball((.33, .37, .08), pink, 10, 6).move((s * .565, .36, .08), turn=s * 8), ball((.33, .37, .05), pink, 10, 6).move((s * .555, .36, -.1), turn=s * 8))
    return m, ears.move((0, 1.2, .38))


def key():
    """The key of the mouse. It turns around z."""
    m = tube([(0, 0, 0), (0, 0, -.5)], .08, 0xFFC94A, 6, 1)
    for s in (-1, 1):
        m.add(ring(.24, .085, 0xFFC94A, 10, 5).move((s * .27, 0, -.56), tip=90))
    return m


def truck():
    m = rbox(1.7, .36, 2.8, .1, 0x3A3F52, (1, 1, 2)).move((0, .3, 0))
    m.add(rbox(1.62, .62, .98, .1, 0x2F78E0).move((0, .66, .82)), rbox(1.5, .5, .74, .1, 0x9ED8FF).move((0, 1.26, .74)), rbox(1.62, .16, .9, .07, 0x2F78E0).move((0, 1.74, .74)))
    for x in (-.42, .42):
        for z in (.52, .96):
            m.add(can(.2, .12, 0x4A90F0, 8, .03).move((x, 1.9, z)))
    m.add(rbox(1.62, .3, 1.7, .08, 0xF7C531, (1, 1, 1)).move((0, .66, -.52)))
    for s in (-1, 1):
        m.add(rbox(.14, .4, 1.7, .05, 0xF7C531).move((s * .74, .92, -.52)))
    m.add(rbox(1.62, .4, .14, .05, 0xF7C531).move((0, .92, -1.3)))
    eyes(m, (0, 1.5, 1.1), .19, .34)
    m.add(rbox(1.1, .16, .12, .05, 0xE6E9F2, stand=False).move((0, .68, 1.34)))
    top = empty()
    for x, y, z, w, c, t in ((-.3, 0, .3, .6, 0xE8372C, 4), (.32, 0, .22, .55, 0x5DBB63, -8), (0, 0, -.36, .8, 0xFF8A3A, 6), (.05, .38, 0, .6, 0xF6EFE2, 20)):
        top.add(rbox(w, .36, .5, .07, c).move((x, y, z), turn=t), can(.13, .1, c, 8, .02).move((x, y + .36, z)))
    return lamps(m, .58, .9, 1.32, .15, (.6, .78, -1.42)), top.move((0, .98, -.52))


def sock_car():
    red, white = 0xF2608A, 0xFFF3E4
    m = tube([(0, .72, -1.45), (0, .74, -1.0), (0, .8, 0), (0, .78, .8), (0, .72, 1.3), (0, .68, 1.55)], [.55, .66, .74, .74, .6, .25], red, 12, 14, flat=.86)
    z = m.p[:, 2]
    m.c = np.where((np.sin(z * 5.2 + .4) > .1)[:, None], rgb(red), rgb(white))
    m.c = np.where((z > .98)[:, None], rgb(0x3FB8B0), m.c)
    m.p[:, 0] *= 1 + .03 * np.sin(z * 9)
    m.add(lathe([(.4, -.08), (.62, -.12), (.68, 0), (.62, .12), (.42, .08)], 12, 0x3FB8B0, 60).move((0, .74, -1.48), tip=90))
    m.add(disc(.5, 10, 0x4A2038).move((0, .72, -1.53), tip=-90))
    for s in (-1, 1):
        m.add(button(1, 0xFFC23A).move((s * .33, 1.12, 1.06), .3, tip=68, turn=s * 16))
    m.add(tube([(-.3, .8, 1.52), (0, .7, 1.62), (.3, .8, 1.52)], .05, INK, 5, 5))
    top = empty()
    for k in range(5):
        a = (k - 2) * .34
        top.add(tube([(np.sin(a) * .1, 0, 0), (np.sin(a) * .45, .42, -.05), (np.sin(a) * .8, .62 - abs(a) * .2, -.12)], [.09, .1, .07], [0xFFC23A, 0x4FA3E8, 0x9AE06A, 0xFF8A3A, 0xB07BE8][k], 6, 4))
    return m, top.move((0, 1.34, -.1))


def robot():
    m = rbox(1.6, .62, 2.6, .16, 0xBFC8DC, (1, 1, 2)).move((0, .34, 0))
    m.add(rbox(1.2, .5, 1.2, .14, 0x4FC3C8).move((0, .92, -.2)))
    m.add(rbox(.9, .3, .1, .05, 0x2A3A50, stand=False).move((0, .66, 1.3)))
    for k in range(4):
        m.add(ball((.08, .08, .05), [0xFF5B50, 0xFFD24A, 0x7CFF8A, 0x6AD0FF][k], 7, 4).shine(.9).move((-.3 + k * .2, .66, 1.36)))
    for s in (-1, 1):
        m.add(tube([(s * .62, 1.2, 0), (s * .98, 1.1, .2), (s * .9, .95, .8)], [.13, .11, .11], 0x8E99B4, 7, 5), ball(.19, 0xFF8A3A, 8, 6).move((s * .88, .95, .92)))
        m.add(can(.13, .24, 0xFF8A3A, 8, .04).move((s * .45, .62, -1.5), tip=90))
        m.add(rbox(.1, .3, 2.0, .04, 0xFF8A3A, stand=False).move((s * .8, .62, 0)))
    m.add(rbox(.7, .34, .1, .04, 0x2A3A50, stand=False).move((0, 1.14, -.83)))
    for k in range(3):
        m.add(rbox(.5, .05, .06, .02, 0x6AF0E0, stand=False).shine(.9).move((0, 1.05 + k * .09, -.87)))
    top = rbox(.98, .7, .8, .16, 0xDDE4F2)
    top.add(rbox(.78, .42, .1, .06, 0x223044, stand=False).move((0, .36, .38)))
    for s in (-1, 1):
        top.add(ball((.14, .16, .06), 0x7CF6FF, 8, 6).shine(1.0).move((s * .2, .38, .43)), can(.12, .1, 0xFF8A3A, 8, .03).move((s * .5, .36, 0), roll=-90 * s))
    top.add(tube([(0, .68, 0), (.04, 1.0, -.04)], .035, 0x8E99B4, 4, 1), ball(.11, 0xFF5B50, 8, 5).shine(.95).move((.04, 1.06, -.04)))
    top.add(rbox(.5, .3, .06, .04, 0xFF8A3A, stand=False).move((0, .38, -.4)))
    return m, top.move((0, 1.46, -.2))


def rocket():
    white, red = 0xF6F2FA, 0xF0503C
    m = lathe([(0, -1.3), (.5, -1.3), (.72, -.8), (.8, -.1), (.74, .6), (.5, 1.15), (.24, 1.5), (0, 1.62)], 14, white, 40)
    m.c = np.where((m.p[:, 1] > .72)[:, None], rgb(red), np.where((np.abs(m.p[:, 1] + .62) < .2)[:, None], rgb(0x5B6EE8), rgb(white)))
    m = m.move((0, .86, 0), tip=90)
    m.add(lathe([(.5, 0), (.62, -.3), (.5, -.3), (.36, 0)], 12, 0x707A92, 30).move((0, .86, -1.26), tip=90))
    fin = [(-.0, 0), (.0, -.95), (-.55, -1.25), (-.62, -.55)]
    for roll in (0, 122, -122):
        m.add(slab(np.array([(.5, -.3), (.36, -1.2), (1.02, -1.7), (1.12, -1.05)]) @ np.array([[1, 0], [0, 1]]), .12, red, .03).move(tip=90).move(roll=90 + roll).move((0, .86, 0)))
    m.add(ring(.3, .07, 0xFFC23A, 12, 5).move((0, 1.55, .42), tip=14), ball((.29, .16, .29), 0x8FE0FF, 12, 5).shine(.3).move((0, 1.53, .42), tip=14))
    m.add(rbox(1.3, .16, 2.0, .06, 0x5B6EE8, stand=False).move((0, .36, 0)))
    eyes(m, (0, 1.02, 1.12), .16, .27)
    return m, peg(0xFF8A3A, hat=0xE6F4FF).move((0, 1.66, -.3))


def duck():
    yellow, orange = 0xFFD23A, 0xFF8A2A
    def f(p):
        b = smin(.16, s_ball(p, (0, .84, -.1), (.86, .62, 1.24)), s_limb(p, (0, 1.0, -1.05), (0, 1.42, -1.5), .36, .1))
        return b
    m = solid(f, V(-1.1, .1, -1.8), V(1.1, 1.8, 1.4), .085, 380, yellow)
    for s in (-1, 1):
        m.add(ball((.18, .36, .66), 0xFFBE24, 9, 7).move((s * .8, .96, -.22), tip=-14))
    m.add(rbox(1.3, .14, 2.2, .06, 0x3FA8E8, stand=False).move((0, .34, 0)))
    m.add(ring(.62, .11, WHITE, 14, 6).move((0, 1.38, .42)))
    top = ball((.6, .58, .6), yellow, 14, 9).move((0, .5, 0))
    top.add(ball((.34, .11, .34), orange, 10, 5).move((0, .4, .62)), ball((.26, .08, .26), 0xE86A1E, 8, 4).move((0, .3, .56)))
    eyes(top, (0, .66, .45), .15, .26)
    top.add(tube([(0, 1.02, -.02), (-.08, 1.26, -.1), (.06, 1.38, -.24)], [.1, .09, .02], yellow, 6, 5))
    return m, top.move((0, 1.34, .5))


BODIES = [tin, bus, mouse, truck, sock_car, robot, rocket, duck]
HUB = [0xFFF3DC, 0xE9B77B, 0xFF9DBE, 0xF7C531, 0xFFC23A, 0xFF8A3A, 0x5B6EE8, 0x3FA8E8]
TIRE = [0x2E2836, 0x8A3A2E, 0x5A5490, 0x2A2A34, 0x3A3050, 0x3A4256, 0x2E2C48, 0xF4F0FA]


def wheel(i):
    """A wheel that turns around x. Its outer side looks to +x, and its radius is 0.42."""
    m = lathe([(0, .10), (.2, .13), (.24, .08), (.3, .15), (.38, .13), (.42, .05), (.42, -.12), (.3, -.16), (0, -.14)], 12, TIRE[i], 40)
    r = np.hypot(m.p[:, 0], m.p[:, 2])
    m.c = np.where((r < .25)[:, None], rgb(HUB[i]), rgb(TIRE[i]))
    for k in range(3):
        a = k * 2 * PI / 3
        m.add(disc(.045, 5, TIRE[i]).move((np.cos(a) * .13, .125, np.sin(a) * .13)))
    return m.move(roll=-90)


def soft_dark(m, floor=True, much=.55):
    """Dark places between the parts, from a sky that is white on all sides."""
    l = Light(0xFFFFFF, 1.0)
    o = l.thing(Mesh(m.p, m.f, m.n, 0xB0B0B0))
    if floor:
        l.thing(patch((-6, 0, -6), (0, 0, 12), (12, 0, 0), 1, 1, 0x606060))
    q = np.clip(l.bake(o, m, 96).mean(-1), 0, 1)
    m.c = m.c * ((1 - much) + much * np.clip(q * 1.25, 0, 1.05))[:, None]
    return m


def far_of(m, faces):
    """The same thing with few triangles, for a place far away."""
    from scipy.spatial import cKDTree
    p, f = few(m.p, m.f, faces)[:2]
    q = Mesh(p, f, np.zeros_like(p), 0xFFFFFF)
    g = np.cross(q.p[q.f[:, 1]] - q.p[q.f[:, 0]], q.p[q.f[:, 2]] - q.p[q.f[:, 0]])
    n = np.zeros_like(q.p)
    for k in range(3):
        np.add.at(n, q.f[:, k], g)
    q.n = unit(n)
    d, k = cKDTree(m.p).query(q.p, 3)
    q.c, q.e = np.median(m.c[k], 1), np.median(m.e[k], 1)
    return q


def box():
    """A surprise box with a bow."""
    m = rbox(1.6, 1.6, 1.6, .16, 0x7A4FF0, stand=False)
    m.add(rbox(1.68, 1.68, .38, .1, 0xFFD24A, stand=False), rbox(.38, 1.68, 1.68, .1, 0xFFD24A, stand=False))
    for s in (-1, 1):
        m.add(ball((.4, .2, .22), 0xFFD24A, 8, 5).move((s * .36, .98, 0), roll=s * 24))
    return m.add(ball(.18, 0xFFB52E, 7, 5).move((0, .92, 0))).shine(.3)


def pad():
    """Three arrows on the road."""
    m = empty()
    for k in range(3):
        z = -1.7 + k * 1.35
        c = (0xFF7A3A, 0xFFAA3E, 0xFFE05A)[k]
        for s in (-1, 1):
            q = [(0, z + .75), (s * 1.8, z - .45), (s * 1.8, z + .2), (0, z + 1.4)]
            f = [(0, 1, 2), (0, 2, 3)] if s > 0 else [(0, 2, 1), (0, 3, 2)]
            g = Mesh([(x, 0, zz) for x, zz in q], f, [(0, 1, 0)] * 4, c)
            w = np.cross(g.p[g.f[0, 1]] - g.p[g.f[0, 0]], g.p[g.f[0, 2]] - g.p[g.f[0, 0]])
            if w[1] < 0:
                g.f = g.f[:, ::-1]
            m.add(g)
    return m


def star_thing():
    m = slab(star(1.0, .52), .42, 0xC8FF9A, .14)
    return eyes(m, (0, .06, .2), .13, .2)


def spring_thing():
    n = 26
    a = np.linspace(0, 4 * 2 * PI, n)
    m = tube(np.stack([np.cos(a) * .42, a / a[-1] * .9 + .08, np.sin(a) * .42], -1), .075, 0xDDE4F2, 5, n - 1)
    return m.add(can(.55, .12, 0x35C46A, 12, .03).move((0, .98, 0)), can(.55, .1, 0x35C46A, 12, .03))


def sweet_thing(c):
    m = ball((.72, .44, .72), c, 12, 7).move((0, .4, 0))
    m.add(lathe([(1.15, 0), (1.1, .07), (.6, .14), (0, .16)], 12, mix(c, WHITE, .25), 60))
    a = np.arctan2(m.p[:, 0], m.p[:, 2])
    m.c = np.where(((np.sin(a * 5 + m.p[:, 1] * 3) > .2) & (m.p[:, 1] > .2))[:, None], rgb(WHITE), m.c)
    return m.shine(.15)


def balloon():
    """Two balloons on a string, over a car. The string ends at (0, 0, 0)."""
    m = empty()
    for x, y, c in ((-.7, 3.3, 0xFF5B6E), (.75, 3.9, 0x4FB4FF), (0, 4.6, 0xFFD24A)):
        m.add(ball((.78, .92, .78), c, 12, 8).shine(.12).move((x, y, 0)), tube([(0, 0, 0), (x * .7, y * .5, 0), (x, y - .9, 0)], .025, WHITE, 3, 4, close=False))
    return m


def torch_thing():
    return torch(22, 3, 0x3F7FE0).move((0, 0, -1.1), .1)


def table():
    """A large button on which the cars of the garage turn."""
    m = lathe([(3.0, 0), (3.2, .1), (3.2, .55), (2.9, .75), (2.45, .75), (2.3, .62), (0, .62)], 26, 0x3FC4C0, 40)
    for k in range(4):
        m.add(disc(.34, 9, 0x1E5F70).move((np.sin(k * PI / 2 + .78) * 1.9, .64, np.cos(k * PI / 2 + .78) * 1.9)))
    return m


def step_(i):
    """A block of the podium: one, two or three dots."""
    h, c = ((1.9, 0xFFC93C), (1.3, 0x7FB4FF), (.8, 0xFF9A5A))[i]
    m = rbox(3.7, h, 3.5, .22, c, (2, 1, 2))
    for k in range(i + 1):
        m.add(disc(.26, 12, WHITE).move(tip=90).move(((k - i / 2) * .8, h * .55, 1.77)))
    return m


def trophy():
    m = lathe([(0, 0), (.62, 0), (.62, .26), (.2, .42), (.17, .8), (.5, 1.0), (.82, 1.5), (.9, 2.1), (.78, 2.1), (.6, 1.4), (0, 1.1)], 18, 0xFFC93C, 40)
    for s in (-1, 1):
        m.add(tube([(s * .8, 1.95, 0), (s * 1.3, 1.9, 0), (s * 1.2, 1.4, 0), (s * .66, 1.15, 0)], .09, 0xFFC93C, 6, 9))
    return m.add(flatcut(star(.36, .52), 0xFFFFFF).shine(.3).move((0, 1.55, .86), tip=-12))


def flame():
    return lathe([(0, 0), (.34, -.1), (.42, -.4), (.24, -1.0), (0, -1.7)][::-1], 9, 0xFFC04A, 80).move(tip=90).shine(1.0)


if __name__ == "__main__":
    import os
    models, look = {}, []
    for i, make in enumerate(BODIES):
        body, top = make()
        whole = soft_dark(join(body, top))
        n = len(body.p)
        body.c, top.c = whole.c[:n], whole.c[n:]
        pivot = V(0, max(top.low[1], .9), (top.low[2] + top.high[2]) / 2)
        models[f"car{i}"], models[f"top{i}"] = body, top.move(-pivot)
        models[f"mid{i}"], models[f"far{i}"] = far_of(whole, 560), far_of(whole, 170)
        models[f"wheel{i}"] = wheel(i)
        print(make.__name__, len(body.f), len(top.f), len(models[f"far{i}"].f), "pivot", np.round(pivot, 2))
        wheels = [wheel(i).move((x * .8, .42, z), size=(1 if x > 0 else 1), turn=0 if x > 0 else 180) for x in (1, -1) for z in (.86, -.86)]
        look += [join(body, top, *wheels).move(turn=180), join(body, top, *wheels)]
    for name, m in (("key", key()), ("box", box()), ("star", star_thing()), ("pad", pad()), ("spring", spring_thing()), ("balloon", balloon()), ("torch", torch_thing()), ("flame", flame()), ("table", table()), ("step0", step_(0)), ("step1", step_(1)), ("step2", step_(2)), ("trophy", trophy()),
                    ("marble0", marble(.7, BLUE)), ("marble1", marble(.7, RED)), ("marble2", marble(.7, GREEN)), ("marble3", marble(.7, VIOLET)),
                    ("sweet0", sweet_thing(PINK)), ("sweet1", sweet_thing(GREEN)), ("sweet2", sweet_thing(ORANGE))):
        if name.startswith("marble"):
            m = m.move((0, -.7, 0))
        models[name] = m
        look.append(m)
    pack("models", models)
    if "show" in sys.argv:
        show(os.environ.get("OUT", ".") + "/cars.png", look, 1600, 1000, up=22, turn=35)
