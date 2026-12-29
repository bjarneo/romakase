"""The living room meadow: pins, sheep, drawers and mice."""
from levels import *

WALK, HOP, THROW, WIND, CHAIN, SWING, PULLS, WEAVE, MOUSE_, CLIMB = range(10)


def first_thread():
    L = Level(1, "First Thread")
    L.ground(1216, 0, [(620, 420, 60)])
    L.sign(300, WALK)
    L.beads(420, 6)
    L.go(1140)
    # A small wall, and a gap to jump.
    L.step(84)
    L.ground(640, 0)
    L.sign(-130, HOP)
    L.arc(-90, 70, 60, 4)
    L.leap(-70, 60)
    L.shelf(260, 132, 224)
    L.bell(368, 200)
    with L.side():
        L.leap(170, 330)
        L.go(368)
    L.go(520)
    L.gap(140)
    L.ground(960, 40, [(520, 500, 40)])
    L.arc(-150, 40, 90, 5)
    L.leap(-150, 60)
    L.beads(330, 5)
    # The first thread.
    L.sign(700, THROW)
    L.gap(410)
    L.ground(900, 0, [(520, 520, 50)])
    p = L.pin(44)
    L.over_beads(p)
    L.sign(150, WIND)
    L.over(p, 90)
    L.beads(420, 5)
    # The second one goes up. A shelf below it hides a bell.
    L.gap(470, 90)
    L.ground(1100, 0, [(700, 560, 70)])
    q = L.pin(44)
    L.over_beads(q, 7)
    L.shelf(-400, -190, 192, look=SHELF)
    L.bell(-300, -122)
    with L.side():
        L.do("go", L.edge - 60)
        L.do("leap", L.edge - 34, L.X - 330)
        L.go(-300)
        L.do("leap", L.X - 330, L.edge - 60)
    L.over(q, 90)
    L.beads(330, 5)
    # A pin high over the ground: the thread pulls him up.
    L.shelf(560, 330, 256)
    n = L.needle(520, 330, long=300)
    L.sign(400, CLIMB)
    L.bell(690, 400)
    L.beads(610, 4, 46, 376)
    with L.side():
        L.go(400)
        L.do("climb", n)
        L.do("leap", L.X + 520, L.X + 680)
    L.goal(1000)
    return L


def sleepy_sheep():
    L = Level(1, "Sleepy Sheep")
    L.ground(1000, 0, [(560, 460, 50)])
    s = L.sheep(760)
    L.beads(300, 5)
    L.arc(700, 1060, 220, 6, 90)
    L.go(560)
    # The sheep throws him over a high wall.
    L.step(250)
    L.ground(800, 0)
    L.do("bounce", s, L.X + 70, 250)
    L.beads(260, 5)
    # Two pins in one gap.
    L.sign(560, CHAIN)
    L.gap(820)
    L.ground(860, 0, [(480, 480, 44)])
    a = L.needle(-420, 20)
    b = L.pin(44)
    L.line(L.edge, L.Y, L.X - 420, L.Y - 20, 5)
    L.line(L.X - 420, L.Y - 20, L.X + 44, L.Y - 32, 6)
    # A bell under the first needle, on a shelf. From there the thread pulls him up to the needle.
    L.shelf(-560, -170, 160)
    L.bell(-480, -100)
    with L.side(2):
        L.do("go", L.edge - 80)
        L.do("throw", a)
        L.go(-470)
    with L.side():
        L.do("leap", L.edge - 34, L.X - 490)
        L.go(-480)
        L.do("climb", a)
    L.do("throw", b)
    L.go(110)
    L.do("wind")
    L.beads(300, 4)
    # A sheep on a shelf: up to the bell in the clouds.
    s2 = L.sheep(620)
    L.shelf(700, 380, 256, look=CLOUD)
    L.bell(820, 450)
    with L.side():
        L.do("bounce", s2, L.X + 800, 380)
        L.go(820)
        L.leap(730, 500)
    L.gap(420, -60)
    L.ground(640, 0)
    c = L.pin(44)
    L.over_beads(c)
    L.over(c, 90)
    # Up in three pins: a stair of thread.
    L.gap(1130, 180)
    L.ground(1200, 0, [(560, 500, 60)])
    d = L.needle(-790, -70)
    e = L.needle(-390, 10)
    f = L.pin(44)
    L.do("go", L.edge - 80)
    L.do("throw", d)
    L.go(-840)
    L.do("throw", e)
    with L.side(2):
        L.go(-440)
    with L.side():
        L.go(-390)
        L.jump(-388)
    L.do("throw", f)
    L.go(120)
    L.do("wind")
    for (x0, y0, x1, y1) in ((L.edge, L.Y + 180, L.X - 790, L.Y + 70), (L.X - 790, L.Y + 70, L.X - 390, L.Y - 10), (L.X - 390, L.Y - 10, L.X + 44, L.Y - 32)):
        L.line(x0, y0, x1, y1, 5)
    L.bell(-390, 150)
    L.beads(400, 5)
    L.goal(1040)
    return L


def the_drawers():
    L = Level(1, "The Drawers")
    L.cloth = 1
    L.ground(1000, 0, [(420, 380, 40)])
    L.sign(560, PULLS)
    L.beads(260, 5)
    # A chest: two drawers are its stairs.
    L.step(330)
    L.ground(1160, 0)
    a = L.drawer(-14, 120, 176)
    b = L.drawer(-14, 236, 96)
    L.go(-330)
    L.do("pull", a)
    L.beads(-160, 3, 50, -160)
    L.leap(-290, -140)
    L.do("pull", b)
    L.leap(-150, -60)
    L.leap(-60, 60)
    L.shelf(260, 140, 192)
    L.bell(356, 210)
    with L.side():
        L.leap(180, 340)
        L.go(356)
    L.beads(480, 4)
    # A door, and its button.
    d = L.door(960)
    e = L.button(720, 150, d, -1)
    L.go(520)
    L.do("pull", e)
    L.go(1100)
    # A book is the bridge.
    L.gap(620)
    L.ground(1000, 0, [(560, 520, 50)])
    k = L.add(L.X - 216, L.Y, 200, L.Y + 40, BOOK)
    L.move(k, PULL, -200, 0, 1.0)
    f = L._pin(BUTTON, L.X - 200, L.Y - 34, k, k)
    L.bell(-316, 200)
    L.do("go", L.edge - 60)
    L.do("pull", f)
    L.do("leap", L.edge - 24, L.X - 320)
    with L.side():
        L.go(-316)
        L.jump(-315)
    L.leap(-230, 70)
    L.line(L.edge + 20, L.Y, L.X, L.Y, 6)
    L.beads(400, 6)
    L.go(840)
    # The last chest. A needle stands behind it.
    L.step(230)
    L.ground(1100, 0)
    h = L.drawer(-14, 118, 190)
    L.go(-340)
    L.do("pull", h)
    L.leap(-300, -140)
    L.leap(-130, 60)
    n = L.needle(330, 330, long=300)
    L.shelf(370, 330, 224, look=CLOUD)
    L.bell(490, 400)
    L.beads(420, 4, 46, 376)
    with L.side():
        L.go(210)
        L.do("climb", n)
        L.do("leap", L.X + 330, L.X + 480)
    L.beads(560, 5)
    L.goal(920)
    return L


def mouse_house():
    L = Level(1, "Mouse House")
    L.ground(1400, 0, [(360, 360, 40)])
    d = L.door(1120)
    L.mouse(620, 1040, d)
    L.sign(480, MOUSE_)
    L.beads(240, 4)
    L.go(420)
    L.do("mouse", 0)
    L.beads(1210, 3)
    L.go(1300)
    # Over a gap, with a bell below it.
    L.gap(500, 30)
    L.ground(1300, 0, [(400, 400, 40)])
    p = L.pin(44)
    L.over_beads(p)
    L.shelf(-420, -190, 160)
    L.bell(-340, -122)
    with L.side():
        L.do("go", L.edge - 60)
        L.do("leap", L.edge - 34, L.X - 370)
        L.go(-340)
        L.do("throw", p)
        L.go(114)
        L.do("wind")
    with L.side(2):
        L.over(p, 90)
    # The second mouse is on a shelf.
    s = L.shelf(560, 190, 288)
    e = L.door(1040)
    L.mouse_on(s, e)
    L.go(420)
    L.do("mouse", 1)
    L.beads(620, 5)
    L.go(1200)
    # A sheep, and a wall with a bell over it.
    L.step(270)
    L.ground(900, 0)
    q = L.lands[-2]
    w = L.sheep(-150)
    L.lines[-1] = f"sheep {L.X - 74:.0f} {L.base:.0f} -1"
    L.do("bounce", w, L.X + 80, 280)
    L.shelf(200, 300, 224, look=CLOUD)
    n = L.needle(150, 300, long=280)
    L.bell(330, 370)
    L.beads(250, 4, 46, 350)
    with L.side():
        L.go(70)
        L.go(40)
        L.do("climb", n)
        L.do("leap", L.X + 150, L.X + 300)
        L.leap(400, 540)
    L.beads(480, 5)
    # The third mouse runs on an island.
    L.gap(330, -40)
    L.ground(620, 0)
    g = L.door(470)
    L.mouse(60, 380, g)
    r = L.pin(40)
    L.do("go", L.edge - 40)
    L.do("mouse", 2, 1)
    L.over_beads(r, 4)
    L.over(r, 90, 60)
    L.go(580)
    L.gap(150, 60)
    L.ground(1500, 0, [(500, 460, 50)])
    L.arc(-160, 50, 90, 5)
    L.leap(-180, 60)
    # The largest one.
    big = L.door(1160, True)
    L.mouse(760, 1060, big, 2.2)
    L.go(560)
    L.do("mouse", 3)
    L.shelf(700, 150, 192)
    L.bell(1050, 330)
    k = L.needle(980, 260, long=230)
    with L.side():
        L.go(840)
        L.do("climb", k)
        L.jump(1050)
    L.goal(1330)
    return L


def levels():
    return [first_thread(), sleepy_sheep(), the_drawers(), mouse_house()]
