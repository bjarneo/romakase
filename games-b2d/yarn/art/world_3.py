"""The sea of blue wool: boats, floats, rings over the waves, crabs in a harbour, and the whale."""
from levels import *
from world_1 import WALK, HOP, THROW, WIND, CHAIN, SWING, PULLS, WEAVE, MOUSE_, CLIMB


def woolly_waves():
    L = Level(3, "Woolly Waves")
    L.sea = 170
    L.ground(900, 0, [(420, 360, 40)])
    L.beads(260, 5)
    # Floats: do not stand still on them.
    L.gap(780)
    L.ground(700, 0, [(360, 320, 30)])
    for x in (-590, -390, -190):
        L.buoy(x, 0)
    L.arc(-770, -550, 70, 4)
    L.arc(-540, -350, 70, 4)
    L.arc(-340, -150, 70, 4)
    L.do("leap", L.edge - 34, L.X - 542)
    L.leap(-540, -342)
    L.leap(-340, -142)
    L.leap(-140, 60)
    # The first boat goes to and fro.
    L.beads(240, 4)
    L.gap(820)
    L.ground(800, 0, [(420, 360, 40)])
    b = L.boat(-800, 0, 520, 7.0)
    L.do("go", L.edge - 50)
    L.do("board", b, 112)
    L.do("ride", b, 0.93)
    L.leap(-180, 60)
    for i in range(7):
        L.bead(-700 + i * 100, 80)
    # A raft: he pulls it to him, and jumps over it.
    L.beads(260, 4)
    L.gap(640)
    L.ground(900, 30, [(460, 360, 40)])
    p = L.raft(-240, 0, -200)
    L.do("go", L.edge - 60)
    L.do("pull", p)
    L.do("leap", L.edge - 30, L.X - 330)
    L.bell(-330, 215)
    with L.side():
        L.go(-330)
        L.jump(-329)
    L.leap(-240, 60)
    # Two boats that meet in the middle, and a bell on a float next to them.
    L.beads(300, 5)
    L.gap(1500, 0)
    L.ground(700, 0, [(360, 320, 30)])
    b1 = L.boat(-1480, 0, 420, 6.4)
    b2 = L.boat(-760, 0, 520, 6.4, 0.5)
    L.do("go", L.edge - 50)
    L.do("board", b1, 112)
    L.do("ride", b1, 0.80, 0)
    L.bell(-1032, 215)
    with L.side():
        L.jump(-1032)
        L.do("ride", b1, -0.5, 0)
    L.do("ride", b1, 0.95, 70)
    L.do("board", b2, 60, 240)
    L.do("ride", b2, 0.93)
    L.leap(-190, 60)
    L.beads(-1300, 11, 110, 90)
    # A tower of shelves with the second bell.
    L.beads(240, 4)
    L.gap(170)
    L.ground(1300, 0, [(860, 420, 50)])
    L.leap(-190, 60)
    L.shelf(140, 120, 160)
    L.shelf(320, 230, 160)
    L.shelf(120, 340, 160)
    L.bell(200, 410)
    with L.side():
        L.leap(60, 210)
        L.leap(260, 400)
        L.leap(340, 210)
        L.go(200)
        L.go(620)
    L.beads(660, 6)
    L.goal(1100)
    return L


def fish_and_rings():
    L = Level(3, "Fish and Rings")
    L.sea = 190
    L.cloth = 1
    L.ground(860, 0, [(420, 360, 40)])
    L.beads(240, 5)
    # Two rings, and a float in the middle.
    L.gap(860)
    L.ground(700, 0, [(360, 320, 40)])
    a, b = L.ring(-650, 270), L.ring(-210, 270)
    f = L.buoy(-480, 0, 1.6)
    L.arc(-830, 40, -70, 12, 160)
    L.do("go", L.edge - 60)
    L.do("swing", a, L.X - 210)
    L.do("swing", b, L.X + 100, 2)
    # A high thread over the waves, with a bell in the sea below it.
    L.beads(240, 4)
    L.gap(980, 60)
    L.ground(800, 0, [(420, 360, 40)])
    c, d = L.needle(-560, 60, long=700), L.pin(44)
    L.over_beads(d, 1)
    L.beads_.pop()
    L.line(L.edge, L.Y + 60, L.X - 560, L.Y - 60, 5)
    L.line(L.X - 560, L.Y - 60, L.X + 44, L.Y - 32, 6)
    L.buoy(-420, -80, 2.2)
    L.bell(-372, -10)
    L.do("go", L.edge - 60)
    L.do("throw", c)
    with L.side(2):
        L.go(-600)
        L.do("throw", d)
        L.go(120)
        L.do("wind")
    with L.side():
        L.go(-560)
        L.do("leap", L.X - 560, L.X - 372)
        L.do("throw", d)
        L.go(120)
        L.do("wind")
    # Rings that hang over boats.
    L.beads(280, 4)
    L.gap(1240)
    L.ground(760, 0, [(380, 320, 40)])
    m = L.boat(-725, 0, 90, 5.0)
    e, g = L.ring(-1010, 270), L.ring(-220, 280)
    L.arc(-1200, -760, -80, 6, 160)
    L.arc(-420, 40, -90, 6, 160)
    L.do("go", L.edge - 60)
    L.do("swing", e, L.X - 560)
    n = L.needle(-560, 360, long=1000)
    L.bell(-560, 450)
    with L.side():
        L.go(-560)
        L.do("climb", n)
        L.jump(-559)
        L.go(-610)
        L.go(-560)
    L.do("ride", m, 0.75)
    L.do("swing", g, L.X + 100)
    # Three rings in a row, from low to high.
    L.beads(280, 5)
    L.gap(1260, 120)
    L.ground(1000, 0, [(500, 400, 50)])
    q = [L.ring(x, u) for x, u in ((-1040, 190), (-620, 230), (-210, 290))]
    L.arc(-1220, 40, -70, 14, 110)
    L.do("go", L.edge - 60)
    L.do("swing", q[0], L.X - 620)
    L.do("swing", q[1], L.X - 210, 2)
    L.do("swing", q[2], L.X + 100, 2)
    s = L.sheep(340)
    L.shelf(420, 330, 224, look=CLOUD)
    L.bell(530, 400)
    with L.side():
        L.do("bounce", s, L.X + 500, 330)
        L.go(530)
    L.go(690)
    L.beads(620, 4)
    L.goal(840)
    return L


def crab_harbour():
    L = Level(3, "Crab Harbour")
    L.sea = 180
    L.ground(1100, 0, [(360, 320, 40)])
    L.beads(240, 4)
    c = L.crab(620, 900)
    L.go(320)
    L.do("crab", c)
    # A small island. Its crab cuts the thread, so it must lie on its back first.
    L.gap(352)
    L.ground(320, 0)
    k = L.crab(30, 140)
    L.gap(420, 0)
    L.ground(900, 0, [(470, 360, 40)])
    p = L.pin(44)
    q = L.needle(-560, 90, long=700)
    L.do("go", L.X - 1088 - 34)
    L.do("crab", k, 1)
    L.do("throw", q)
    L.line(L.X - 1088, L.Y, L.X - 560, L.Y - 90, 5)
    L.line(L.X - 560, L.Y - 90, L.X + 44, L.Y - 32, 6)
    L.bell(-470, 62)
    with L.side(2):
        L.go(-610)
    with L.side():
        L.go(-590)
        L.leap(-580, -480)
        L.go(-480)
        L.do("wind")
        L.do("climb", q)
    L.do("throw", p)
    L.go(120)
    L.do("wind")
    # A pin on a boat: the thread goes with it.
    L.beads(280, 4)
    L.gap(1100)
    L.ground(860, 0, [(440, 340, 40)])
    b = L.boat(-760, 0, 300, 6.0)
    m = L.pin_on(b, 40, 70)
    L.pins[m][5] = 0
    n = L.pin(44)
    L.do("go", L.edge - 60)
    L.do("near", m, 470)
    L.do("throw", m)
    L.do("go", L.edge + 200)
    L.do("board", b, 130, 400)
    L.do("wind")
    L.do("ride", b, 0.90, 40)
    L.do("throw", n)
    L.go(110)
    L.do("wind")
    L.beads(-1000, 9, 100, 90)
    L.shelf(300, 110, 192)
    L.bell(396, 180)
    c2 = L.crab(420, 740)
    with L.side():
        L.leap(220, 370)
        L.go(396)
    L.go(560)
    # Rafts with crabs on them.
    L.gap(980)
    L.ground(1000, 0, [(520, 400, 50)])
    r1 = L.boat(-870, 0, 0, 5.0, 0, 320)
    r2 = L.boat(-440, 0, 0, 5.0, 0, 320)
    for r, x in ((r1, L.X - 870), (r2, L.X - 440)):
        L.crab(0, 0, r)
        L.lines[-1] = f"crab {x + 200} {L.Y} {x + 150} {x + 280} {r}"
    L.do("go", L.edge - 60)
    L.do("crab", 3, 1)
    L.do("leap", L.edge - 30, L.X - 780)
    L.go(-590)
    L.do("crab", 4, 1)
    L.leap(-576, -360)
    L.go(-160)
    L.leap(-146, 60)
    L.arc(-990, -800, 80, 4)
    L.arc(-600, -370, 80, 4)
    L.arc(-150, 40, 80, 4)
    s = L.sheep(260)
    L.shelf(360, 350, 224, look=CLOUD)
    L.bell(480, 420)
    with L.side():
        L.do("bounce", s, L.X + 440, 350)
        L.go(480)
        L.go(660)
    L.beads(560, 5)
    L.goal(860)
    return L


def the_whale():
    L = Level(3, "The Whale")
    L.sea = 170
    L.cloth = 1
    L.ground(900, 0, [(420, 360, 40)])
    L.beads(280, 5)
    # The whale swims to the next island. It dives three times.
    L.gap(4600)
    L.ground(1300, 0, [(760, 420, 50)])
    far = 4600 - 448 - 60
    w = L.add(L.edge + 30, L.Y - 10, 448, L.Y + 180, WHALE)
    L.move(w, TRIP, far, 230, 27, 3)
    speed = far / 27
    L.do("go", L.edge - 60)
    L.do("leap", L.edge - 34, L.edge + 180)
    with L.side():
        L.do("ride", w, 0.052)
        L.do("jump", L.edge + 254 + far * 0.075)
    # At each dive there is something to hold on to. The whale is at `at` when it starts to go down.
    def dive(i):
        return L.edge + 30 + 224 + far * ((i + 0.72 - 0.24) / 3)
    x1, x2, x3 = dive(0), dive(1), dive(2)
    # First: a row of clouds.
    for n in range(4):
        L.add(x1 + 40 + n * 230, L.Y - 110 - (n % 2) * 30, 160, L.Y - 70, CLOUD)
    top = L.Y - 110
    for n in range(4):
        L.beads_.append((x1 + 120 + n * 230, top - 60 - (n % 2) * 30))
    L.do("ride", w, (0.48 - 0.045) / 3, 60)
    L.do("leap", x1 - 60, x1 + 120)
    for n in range(1, 4):
        L.do("leap", x1 + 160 + (n - 1) * 230, x1 + 120 + n * 230)
    L.do("dry", w)
    L.do("board", w, 330, 330)
    # Second: rings.
    r = [L._pin(RING, x2 + 120 + n * 400, L.Y - 330, -1) for n in range(2)]
    L.add(x2 + 660, L.Y - 110, 192, L.Y - 70, CLOUD)
    for n in range(6):
        L.beads_.append((x2 + 20 + n * 110, L.Y - 120 - 30 * (n % 2)))
    L.do("ride", w, (1.48 - 0.05) / 3, 60)
    L.do("swing", r[0], x2 + 520)
    L.do("swing", r[1], x2 + 760, 2)
    L.do("dry", w)
    L.do("board", w, 330, 330)
    # Third: a cloud, and from there a thread to the island.
    L.add(x3 + 60, L.Y - 110, 192, L.Y - 70, CLOUD)
    n1 = L._pin(PIN, x3 + 560, L.Y - 170, -1, -1, 900)
    p = L.pin(44)
    L.do("ride", w, (2.48 - 0.045) / 3, 60)
    L.do("leap", x3 - 60, x3 + 150)
    L.do("throw", n1)
    L.do("go", x3 + 520)
    L.do("throw", p)
    L.go(120)
    L.do("wind")
    L.line(x3 + 200, L.Y - 110, x3 + 560, L.Y - 170, 5)
    L.line(x3 + 560, L.Y - 170, L.X + 44, L.Y - 32, 6)
    # Bells: over the back of the whale, over the second ring, and on the last island.
    L.bells.append((L.edge + 254 + far * 0.07, L.Y - 190))
    L.bells.append((x2 + 760, L.Y - 285))
    L.shelf(300, 150, 192)
    L.shelf(520, 270, 192)
    L.bell(620, 345)
    with L.side():
        L.leap(220, 370)
        L.leap(440, 600)
        L.go(620)
        L.go(780)
    L.beads(820, 4)
    L.goal(1080)
    return L


def levels():
    return [woolly_waves(), fish_and_rings(), crab_harbour(), the_whale()]
