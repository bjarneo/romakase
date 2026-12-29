"""Track 9, Sunny Rug: the morning after the last cup. A short round in the sun, around a cat that still sleeps."""
from map_1 import cat
from room import *

P = [(84, .8, 62), (24, .8, 72), (-38, .8, 66), (-92, .8, 52), (-114, .8, 8), (-90, .8, -38), (-46, .8, -44), (-14, .8, -16), (22, 5, -8), (58, 7, -34), (94, 3, -44), (118, .8, -8), (114, .8, 36)]


def outside_day():
    """A sunny morning: snow on the hills, and the sun just over them."""
    m = patch((-900, -200, 700), (0, 900, 0), (1800, 0, 0), 5, 6, 0xBFE4FF).shine(1.5)
    m.add(ball(46, 0xFFF3B0, 30, 18).shine(3).move((130, 250, 660)))
    for k, (x, y, r, c) in enumerate(((-260, -120, 190, 0xF4F8FF), (60, -150, 200, 0xE8F2FF), (320, -110, 180, 0xF8FAFF), (-60, -160, 190, 0xDDEBFF))):
        m.add(ball((r * 1.5, r, 60), c, 24, 14).shine(.9).move((x, y, 640 - k * 20)))
    for x, y, r in ((-120, 330, 26), (-90, 338, 34), (-54, 330, 24), (230, 380, 24), (262, 388, 32), (296, 380, 22)):
        m.add(ball((r * 1.3, r * .7, 12), WHITE, 14, 9).shine(1.3).move((x, y, 650)))
    for x, w, h in ((-160, 160, 40), (0, 120, 70), (120, 150, 50), (260, 140, 80), (-300, 150, 80)):
        m.add(rbox(w, h, 60, 1, [0xE8A878, 0xD98A7A, 0xF0C48A][int(w) % 3]).shine(.45).move((x, 0, 600)))
        m.add(slab([(-w * .56, 0), (w * .56, 0), (0, w * .4)], 64, WHITE).shine(.7).move((x, h, 600)))
    return m


def toy_box():
    m = rbox(46, 22, 28, 1.2, 0xE8505E, (2, 2, 2))
    m.add(rbox(48, 4, 30, 1.2, YELLOW, (2, 1, 2)).move((0, 19, 0)), rbox(46, 24, 3, 1.2, 0xE8505E, (2, 2, 1)).move((0, 22, -15), tip=0))
    m.add(flatcut(star(7, .52), YELLOW).move((0, 10, 14.2)), patch((-22, 23.1, 13), (44, 0, 0), (0, 0, -26), 1, 1, 0x7A2A3A))
    rng = np.random.default_rng(2)
    for k in range(9):
        m.add(ball(rng.uniform(4, 6.4), GAY[k % 8], 11, 7).move((-17 + k * 4.2, 23 + rng.uniform(0, 3), rng.uniform(-7, 7))))
    return m


if __name__ == "__main__":
    r = Road(P)
    a = r.at_point
    t = Track(9, r, surface=0xFFE7B8, line=0xFF8A5A, dash=0xFF8A5A, walls=(0xFF7A8A, 0xFFFFFF), side=0xD9A86A)
    t.start = 10
    t.low = .4
    here = Place((22, 0, 64), 1.5)
    room = furniture(("outside", "bear", "bed_top"))
    t.around(here({**room, "outside": outside_day(), "shell": shell()}), (0, 16, 20))
    t.part("cat", cat(), V(18, 0, 34), -150)
    t.put(toy_box(), (-54, 0, 6), 24)
    t.put(bear(38), (-24, 0, 38), 150)
    t.put(block(15, 0), (68, 0, 12), 20)
    t.put(block(15, 4), (84, 0, 22), -14)
    t.put(block(14, 2), (75, 15, 17), 6)
    t.put(tent(44, 34, 40, 0x6FC3E8), (4, 0, -62), 10)
    t.mid(mushroom_lamp(26, 13), (-128, 0, -46))
    t.mid(book(30, 6, 22, VIOLET), (-134, 0, 58), 30)
    t.mid(book(26, 5, 20, YELLOW), (-134, 6, 58), 12)
    t.mid(sock(RED, WHITE), (60, 0, 96), 100)
    t.mid(torch(26, 2.8, GREEN), (136, 0, 62), 60)
    t.props(lambda h, k: pillar(h, k), 14)
    t.scatter([marble(2, RED), button(2.8, TEAL), die(4, YELLOW), marble(2.2, BLUE), spool(2.6, 5.4, ORANGE), coin(2.8), block(6, 5), marble(1.8, GREEN)], 30, 6)
    for f in (a[2], a[6] + 10, a[11]):
        t.box_row(f)
    t.pad(a[4] + 8)
    t.pad(a[9] + 8)
    t.pad(a[12] + 6)
    tops = []
    for k in range(9):
        b = r.spot(a[1] + 14 + k * 14, -10)
        t.put(lathe([(.5, 0), (.5, b[1] + 9), (0, b[1] + 9.4)], 5, 0xF2D49A, 80), (b[0], 0, b[2]))
        tops.append((b[0], b[1] + 9, b[2]))
    for k, (p, q) in enumerate(zip(tops, tops[1:])):
        for i in range(3):
            u = (i + .5) / 3
            c = V(*p) * (1 - u) + V(*q) * u
            d = np.degrees(np.arctan2(-(q[2] - p[2]), q[0] - p[0]))
            t.mid(slab([(-1.7, 0), (1.7, 0), (0, -3.6)], .12, GAY[(k * 3 + i) % 8], 0), c, d)

    def paint(x, z):
        k = np.hypot(x / 146, (z - 8) / 88)
        wave = k + .012 * np.sin(np.arctan2(z - 8, x) * 24)
        ringed = np.clip(np.floor(wave * 8), 0, 8).astype(int)
        tones = np.stack([rgb(q) for q in (0xFFD86A, 0xFFF1D0, 0xFF9E7A, 0xFFF1D0, 0x8FD8C8, 0xFFF1D0, 0x9CC4F8, 0xFFD86A, 0xFFF1D0)])
        weave = 1 + .04 * np.sin(x * 3) * np.sin(z * 3)
        return np.where((k < 1)[..., None], tones[ringed] * weave[..., None], wooden(x, z, 24))
    p, q = here(V(-X, 0, -Z)), here(V(X, 0, Z))
    t.floor(p[0], p[2], q[0], q[2], paint, 0, 1536)
    l = Light(0xB8C8F0, 1.0, 1.12)
    if not t.plan_only:
        l.sun(here.way((-.30, .52, .80)), 0xFFE0A4, 3.0, 1.4)
        x0, x1, y0, y1 = WINDOW
        l.area(here(((x0 + x1) / 2, (y0 + y1) / 2, Z - 12)), here((0, 0, -40)), 0xFFF3E0, 1.5, 190)
        # By day the light comes back from all the walls.
        for x, z in ((-110, 60), (110, 60), (-100, -110), (110, -110)):
            l.point(here((x, 190, z)), 0xF4EEFF, .34, 170, 70)
        l.point(here((0, 46, -96)), 0xFFE9C8, .16, 90, 30)
    t.build(l)
