"""The night with knitted stars: stars as pins, moths, looms to the moon, and the way home."""
from levels import *
from world_1 import WALK, HOP, THROW, WIND, CHAIN, SWING, PULLS, WEAVE, MOUSE_, CLIMB


def chain(L, stars, last=None, on=110):
    """Over a gap from star to star, and to the last pin."""
    L.do("go", L.edge - 60)
    for i, s in enumerate(stars):
        L.do("throw", s)
        L.do("go", L.pins[s][1] - 46)
    if last is not None:
        L.do("throw", last)
    L.go(on)
    L.do("wind")


def trail(L, x, y, ids, n=5):
    for i in ids:
        px, py = L.pins[i][1], L.pins[i][2]
        L.line(x, y, px, py, n)
        x, y = px, py


def star_pins():
    L = Level(4, "Star Pins")
    L.ground(900, 0, [(420, 360, 40)])
    L.beads(260, 5)
    L.gap(960)
    L.ground(800, 0, [(420, 360, 40)])
    a = L.star(-500, 70)
    p = L.pin(44)
    trail(L, L.edge, L.Y, (a, p))
    chain(L, [a], p)
    L.beads(280, 4)
    # Three stars go up to a high field.
    L.gap(1500, 300)
    L.ground(900, 0, [(460, 380, 50)])
    s = [L.star(x, u) for x, u in ((-1080, -190), (-660, -60), (-280, 60))]
    p = L.pin(44)
    trail(L, L.edge, L.Y + 300, s + [p])
    L.bell(-660, 80)
    with L.side(2):
        chain(L, s, p)
    with L.side():
        L.do("go", L.edge - 60)
        L.do("throw", s[0])
        L.do("go", L.X - 1126)
        L.do("throw", s[1])
        L.do("go", L.X - 660)
        L.jump(-659)
        L.do("throw", s[2])
        L.do("go", L.X - 326)
        L.do("throw", p)
        L.go(110)
        L.do("wind")
    L.beads(280, 5)
    # Down again: swing from two stars.
    L.gap(900, -140)
    L.ground(900, 0, [(480, 380, 40)])
    q = [L.ring(-660, 420), L.ring(-230, 360)]
    L.arc(-860, 40, -60, 9, 240)
    L.do("go", L.edge - 60)
    L.do("swing", q[0], L.X - 230)
    L.do("swing", q[1], L.X + 90, 2)
    h = L.star(420, 330)
    L.shelf(480, 330, 256, look=CLOUD)
    L.bell(620, 400)
    L.beads(530, 4, 46, 376)
    with L.side():
        L.go(300)
        L.do("climb", h)
        L.do("leap", L.X + 420, L.X + 590)
        L.go(620)
        L.leap(700, 830)
    # A long way over the clouds.
    L.gap(1750, 60)
    L.ground(1000, 0, [(520, 400, 50)])
    s = [L.star(x, u) for x, u in ((-1380, 30), (-920, 110), (-460, 60))]
    p = L.pin(44)
    trail(L, L.edge, L.Y + 60, s + [p])
    L.shelf(-780, -150, 192, look=CLOUD)
    L.bell(-680, -80)
    with L.side(2):
        chain(L, s, p)
    with L.side():
        L.do("go", L.edge - 60)
        L.do("throw", s[0])
        L.do("go", L.X - 1426)
        L.do("throw", s[1])
        L.do("go", L.X - 920)
        L.do("leap", L.X - 920, L.X - 700)
        L.go(-680)
        L.do("throw", s[2])
        L.do("go", L.X - 506)
        L.do("throw", p)
        L.go(110)
        L.do("wind")
    L.beads(300, 5)
    L.goal(840)
    return L


def the_moths():
    L = Level(4, "The Moths")
    L.cloth = 1
    L.ground(900, 0, [(420, 360, 40)])
    L.beads(260, 5)
    # The first moth. It flies away when he comes near.
    L.gap(420)
    L.ground(860, 0, [(460, 360, 40)])
    p = L.pin(44)
    L.moth(-210, 170)
    L.over_beads(p, 6)
    L.over(p, 90)
    L.beads(280, 4)
    s = L.sheep(560)
    L.shelf(620, 330, 224, look=CLOUD)
    L.bell(720, 400)
    with L.side():
        L.do("bounce", s, L.X + 700, 330)
        L.go(720)
        L.go(450)
    # Two needles, two moths.
    L.gap(1060, 40)
    L.ground(860, 0, [(440, 360, 40)])
    a, b = L.star(-540, 60), L.pin(44)
    L.moth(-800, 250)
    L.moth(-300, 210)
    trail(L, L.edge, L.Y + 40, (a, b))
    chain(L, [a], b)
    m = L.mouse(420, 700, -1)
    L.go(240)
    L.do("mouse", m)
    L.beads(260, 3)
    # A tower with a moth lamp: up over shelves, and a long thread down.
    L.step(260)
    L.ground(420, 0)
    k = L.loom(-120, 236)
    L.go(-120)
    L.do("loom")
    L.leap(-130, 70)
    L.gap(1120, -160)
    L.ground(900, 0, [(480, 380, 40)])
    c, d = L.star(-560, 120), L.pin(44)
    L.moth(-820, 330)
    L.moth(-280, 270)
    trail(L, L.edge, L.Y - 160, (c, d))
    L.shelf(-420, -40, 192, look=CLOUD)
    L.bell(-320, 30)
    with L.side(2):
        chain(L, [c], d)
    with L.side():
        L.do("go", L.edge - 60)
        L.do("throw", c)
        L.do("go", L.X - 560)
        L.do("leap", L.X - 560, L.X - 340)
        L.go(-320)
        L.do("throw", d)
        L.go(110)
        L.do("wind")
    # The last bridge has three pieces.
    L.beads(280, 5)
    L.gap(1660, 40)
    L.ground(1000, 0, [(520, 400, 50)])
    s = [L.star(x, u) for x, u in ((-1240, 20), (-800, 60), (-360, 30))]
    p = L.pin(44)
    for x, u in ((-1400, 210), (-1000, 260), (-560, 250), (-160, 230)):
        L.moth(x, u)
    trail(L, L.edge, L.Y + 40, s + [p])
    chain(L, s, p)
    h = L.star(480, 330)
    L.shelf(540, 330, 224, look=CLOUD)
    L.bell(660, 400)
    L.beads(590, 3, 46, 376)
    with L.side():
        L.go(360)
        L.do("climb", h)
        L.do("leap", L.X + 480, L.X + 640)
        L.go(660)
    L.beads(660, 3)
    L.goal(860)
    return L


def moon_loom():
    L = Level(4, "Moon Loom")
    L.ground(1100, 0, [(420, 360, 40)])
    L.beads(260, 5)
    L.loom(960, 380)
    L.step(400)
    L.ground(700, 0)
    L.go(-140)
    L.do("loom")
    L.leap(-150, 70)
    L.beads(200, 5)
    # From a star to a loom that hangs in the sky.
    L.gap(1160, 340)
    L.ground(760, 0, [(420, 320, 40)])
    a = L.ring(-840, -30)
    i = L.add(L.X - 440, L.Y + 380, 160, L.Y + 420, LOOM_BED)
    L.move(i, LOOM, 0, -390, 1.9)
    r = L.star(-160, 260)
    L.do("go", L.edge - 60)
    L.do("swing", a, L.X - 360)
    L.go(-360)
    L.do("loom")
    L.bell(-360, 180)
    with L.side():
        L.go(-362)
        L.jump(-360)
    L.do("swing", r, L.X + 90)
    L.arc(-1140, -400, -60, 7, -160)
    for u in (300, 200, 100, 0):
        L.bead(-360, -u)
    # A door that a mouse opens, and a crab in front of it.
    L.beads(240, 3)
    L.gap(420)
    L.ground(1200, 0)
    p = L.pin(44)
    L.over_beads(p)
    L.over(p, 90)
    d = L.door(960)
    sh = L.shelf(560, 180, 288)
    m = L.mouse_on(sh, d)
    c = L.crab(380, 640)
    L.go(180)
    L.do("crab", c)
    L.go(420)
    L.do("mouse", m)
    L.beads(420, 5)
    L.shelf(260, 300, 192, look=CLOUD)
    h = L.star(200, 300)
    L.bell(360, 370)
    with L.side():
        L.go(60)
        L.do("climb", h)
        L.do("leap", L.X + 200, L.X + 340)
        L.go(360)
        L.go(480)
    L.go(1130)
    # The last loom goes up to the moon.
    L.gap(170, 40)
    L.ground(900, 0)
    L.arc(-190, 50, 80, 4)
    L.leap(-190, 60)
    L.loom(712, 480)
    L.step(500)
    L.ground(1300, 0, [(760, 400, 50)])
    L.go(-184)
    L.do("loom")
    L.leap(-150, 70)
    b1 = L.shelf(300, 120, 160, look=CLOUD)
    b2 = L.shelf(500, 240, 160, look=CLOUD)
    b3 = L.shelf(300, 360, 160, look=CLOUD)
    L.bell(380, 430)
    with L.side():
        L.leap(220, 370)
        L.leap(430, 580)
        L.leap(530, 400)
        L.go(380)
        L.go(660)
    L.beads(660, 6)
    L.goal(1080)
    return L


def home():
    L = Level(4, "The Way Home")
    L.cloth = 1
    L.ground(900, 0, [(420, 360, 40)])
    L.beads(260, 5)
    # Each star on the way must shine, then the door of the last house opens.
    L.gap(980)
    L.ground(800, 0, [(420, 360, 40)])
    s1, p = L.star(-500, 80), L.pin(44)
    trail(L, L.edge, L.Y, (s1, p))
    chain(L, [s1], p)
    c = L.crab(420, 660)
    L.go(180)
    L.do("crab", c)
    L.beads(300, 4)
    # Swing under two stars.
    L.gap(900, 80)
    L.ground(960, 0, [(380, 320, 30)])
    s2, s3 = L.star(-660, 230), L.star(-220, 270)
    L.arc(-860, 40, -60, 9, 160)
    L.do("go", L.edge - 60)
    L.do("swing", s2, L.X - 220)
    L.do("swing", s3, L.X + 90, 2)
    s = L.sheep(420)
    L.shelf(480, 330, 224, look=CLOUD)
    L.bell(590, 400)
    with L.side():
        L.do("bounce", s, L.X + 560, 330)
        L.go(590)
        L.leap(690, 830)
    L.go(860)
    # A loom under a star.
    L.gap(170, -40)
    L.ground(800, 0)
    L.arc(-190, 50, 80, 4)
    L.leap(-190, 60)
    L.loom(660, 340)
    L.step(360)
    L.ground(700, 0)
    L.go(-140)
    L.do("loom")
    L.leap(-150, 70)
    s4 = L.star(340, 280)
    L.go(230)
    L.do("climb", s4)
    L.bell(340, 420)
    with L.side():
        L.jump(341)
    L.go(420)
    L.beads(420, 4)
    # Moths over the longest bridge.
    L.gap(1660, 60)
    L.ground(1700, 0, [(420, 360, 40)])
    q = [L.star(x, u) for x, u in ((-1240, 30), (-800, 100), (-360, 60))]
    p = L.pin(44)
    for x, u in ((-1010, 280), (-560, 280)):
        L.moth(x, u)
    trail(L, L.edge, L.Y + 60, q + [p])
    chain(L, q, p)
    d = L.door(1220, True)
    L.star_ = (7, d)
    b = L.shelf(700, 130, 160, look=CLOUD)
    b2 = L.shelf(900, 250, 160, look=CLOUD)
    L.bell(980, 320)
    with L.side():
        L.leap(610, 770)
        L.leap(820, 970)
        L.go(980)
    L.beads(280, 6)
    L.go(1100)
    L.goal(1450)
    return L


def levels():
    return [star_pins(), the_moths(), moon_loom(), home()]
