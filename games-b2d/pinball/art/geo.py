"""The form of the three tables. Physics and drawings both use it, so that a wall is where the player sees it.

A table is 560 by 960 units. y goes down. The playfield is from x = 16 to x = 504, and the lane of the plunger is at
the right of it. A wall is a line with a half thickness of 4. The ball has a radius of 12.
"""
import math

W, H = 560, 960
WALL = 4
METAL, RUBBER, PLASTIC, DEAD = 0, 1, 2, 3


def curve(points, step=8.0):
    """A smooth line through the points (Catmull-Rom), with a point at each `step`. Each point is x, y, height."""
    pts = [points[0]] + list(points) + [points[-1]]
    fine = []
    for i in range(1, len(pts) - 2):
        a, b, c, d = pts[i - 1], pts[i], pts[i + 1], pts[i + 2]
        for k in range(24):
            t = k / 24
            fine.append(tuple(0.5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * t * t
                                     + (3 * b[j] - a[j] - 3 * c[j] + d[j]) * t ** 3) for j in range(3)))
    fine.append(tuple(map(float, points[-1])))
    out, rest = [fine[0]], step
    for p, q in zip(fine, fine[1:]):
        l = math.dist(p[:2], q[:2])
        at = 0.0
        while l - at >= rest:
            at += rest
            k = at / l
            out.append(tuple(p[j] + (q[j] - p[j]) * k for j in range(3)))
            rest = step
        rest -= l - at
    out.append(fine[-1])
    return out


def ring(cx, cy, r, a0, a1, n, h=1.0):
    """Points on a circle, in degrees, for `curve`."""
    return [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / (n - 1))),
             cy + r * math.sin(math.radians(a0 + (a1 - a0) * i / (n - 1))), h) for i in range(n)]


class Table:
    def __init__(self, name):
        self.name = name
        self.lines = []
        self.walls = []      # (points, material) for the drawing
        self.solids = []     # filled islands: points
        self.arcs = []
        self.posts = []
        self.bumps = []
        self.targets = []
        self.lanes = []
        self.spins = []
        self.gates = []
        self.holes = []
        self.paths = []
        self.flips = []

    def add(self, *what):
        self.lines.append(" ".join(f"{v:.4g}" if isinstance(v, float) and abs(v) < 10 else f"{v:.2f}" if isinstance(v, float) else str(v) for v in what))

    def wall(self, *pts, mat=METAL, half=WALL, show=True):
        for p, q in zip(pts, pts[1:]):
            self.add("seg", *map(float, (*p, *q)), float(half), mat)
        if show:
            self.walls.append((list(pts), mat))

    def solid(self, *pts, mat=METAL, tag="island"):
        """An island: walls all around, and a drawing inside."""
        self.wall(*pts, pts[0], mat=mat, show=False)
        self.solids.append((list(pts), tag))

    def arc(self, cx, cy, r, a0, a1, mat=METAL, half=WALL):
        """Degrees, clockwise from the right."""
        self.add("arc", float(cx), float(cy), float(r), math.radians(a0), math.radians(a1), float(half), mat)
        self.arcs.append((cx, cy, r, a0, a1))

    def post(self, x, y, r=7, mat=RUBBER):
        self.add("post", float(x), float(y), float(r), mat)
        self.posts.append((x, y, r))

    def bump(self, x, y, r):
        self.add("bump", float(x), float(y), float(r))
        self.bumps.append((x, y, r))

    def target(self, x1, y1, x2, y2, bank, drop):
        """The ball hits it from the left side, seen from the first point to the second one."""
        n = sum(1 for t in self.targets if t[4] == bank)
        self.add("target", *map(float, (x1, y1, x2, y2)), 5.0, bank, n, 1 if drop else 0)
        self.targets.append((x1, y1, x2, y2, bank, n, drop))

    def lane(self, x, y, half, tag):
        """tag: 0 a lane at the top, 1 an inlane, 2 an outlane, 3 an orbit"""
        n = sum(1 for t in self.lanes if t[3] == tag)
        self.add("lane", float(x), float(y), float(half), tag, n)
        self.lanes.append((x, y, half, tag, n))

    def spin(self, x1, y1, x2, y2):
        self.add("spin", *map(float, (x1, y1, x2, y2)))
        self.spins.append((x1, y1, x2, y2))

    def gate(self, x1, y1, x2, y2):
        """It stops a ball on its left side, seen from the first point to the second one."""
        self.add("gate", *map(float, (x1, y1, x2, y2)))
        self.gates.append((x1, y1, x2, y2))

    def hole(self, x, y, r, vx, vy, path=-1):
        """It holds a ball, then throws it out with this speed, or gives it to a path."""
        self.add("hole", *map(float, (x, y, r, vx, vy)), path)
        self.holes.append((x, y, r))

    def path(self, points, kind, crest, shot=True):
        """A ramp or a tube above the table. A ball can roll back until the point number `crest` of the list."""
        fine = curve(points)
        top = min(range(len(fine)), key=lambda i: math.dist(fine[i][:2], points[crest][:2]) + abs(i / len(fine) - crest / len(points)) * 50)
        self.add("path", len(fine), top, 1 if shot else 0)
        for p in fine:
            self.add("p", *map(float, p))
        self.paths.append((fine, kind))

    def flip(self, x, y, long, rest, up, side, r1=11, r2=7):
        """Degrees, clockwise from the right. side: 0 left, 1 right."""
        self.add("flip", *map(float, (x, y, long, r1, r2)), math.radians(rest), math.radians(up), side)
        self.flips.append((x, y, long, r1, r2, rest, up, side))

    def shell(self):
        """What all tables have: the frame, the lane of the plunger, and everything around the two flippers."""
        self.arc(166, 166, 150, 180, 270)
        self.wall((166, 16), (394, 16), show=False)
        self.arc(394, 166, 150, 270, 360)
        self.wall((544, 166), (544, 960), show=False)
        self.wall((504, 222), (504, 960))
        self.wall((504, 906), (544, 906), mat=DEAD)
        self.gate(504, 222, 544, 163)
        for side in (0, 1):
            m = (lambda x: x) if side == 0 else (lambda x: 520 - x)
            self.wall((m(58), 692), (m(58), 774), (m(151), 821), mat=PLASTIC)
            self.wall((m(98), 668), (m(98), 751), (m(153), 778), mat=RUBBER, half=5, show=False)
            self.add("sling", *map(float, ((153, 778, 98, 668) if side == 0 else (m(98), 668, m(153), 778))), 5.0, side)
            self.flip(m(164), 836, 80, 27 if side == 0 else 153, -31 if side == 0 else 211, side)
            self.lane(m(78), 725, 18, 1)
            self.lane(m(37), 740, 18, 2)
        self.wall((16, 166), (16, 960), show=False)

    def text(self):
        return "\n".join(self.lines) + "\n"


def kicks(t):
    """The way out of the two lanes at the edge: a kicker saves the ball one time."""
    t.path([(37, 776, 0), (37, 700, 0), (58, 640, 0), (104, 560, 0)], "kick", 0, False)
    t.path([(483, 776, 0), (483, 700, 0), (462, 640, 0), (416, 560, 0)], "kick", 0, False)


def carnival():
    t = Table("carnival")
    t.shell()
    # The orbits at both sides, and the two ramps beside them.
    t.wall((58, 470), (58, 175))
    t.arc(166, 175, 108, 180, 226)
    t.wall((462, 470), (462, 236))
    t.solid((58, 322), (112, 390), (112, 452), (106, 396), (58, 336), tag="cap")
    t.solid((462, 322), (408, 390), (408, 452), (414, 396), (462, 336), tag="cap")
    for x in (196, 240, 284, 328):
        t.wall((x, 60), (x, 94), mat=RUBBER, half=5)
    for x in (218, 262, 306):
        t.lane(x, 82, 20, 0)
    t.lane(37, 300, 20, 3)
    t.lane(483, 300, 20, 3)
    t.spin(18, 420, 56, 420)
    # The mouth of the clown.
    t.wall((226, 404), (230, 352))
    t.arc(262, 352, 32, 180, 360)
    t.wall((294, 352), (298, 404))
    t.hole(262, 358, 15, -95, 420)
    # The wall behind the targets.
    t.wall((16, 498), (36, 526), (36, 654), (16, 690))
    for i in range(3):
        t.target(41, 532 + i * 39, 41, 566 + i * 39, 0, False)
    t.wall((504, 494), (485, 522), (485, 658), (504, 690))
    for i in range(4):
        t.target(480, 557 + i * 32, 480, 529 + i * 32, 1, True)
    # The roller coaster goes round one time, and down at the left.
    t.path([(85, 440, 0), (85, 370, .3), (86, 300, .7), (96, 230, 1)] + ring(140, 214, 38, 170, -160, 9)[1:]
           + [(78, 268, 1), (42, 330, 1), (36, 430, .9), (36, 560, .8), (44, 630, .6), (74, 690, .1)], "coaster", 3)
    # The ghost train goes round the carousel, and down at the right.
    t.path([(435, 440, 0), (435, 370, .3), (434, 300, .7), (408, 236, 1)] + ring(262, 205, 122, -8, -186, 10)[1:]
           + [(157, 262, 1), (204, 288, 1), (268, 293, 1), (345, 296, 1), (424, 314, 1), (472, 366, 1), (484, 460, .9), (484, 600, .7), (476, 650, .5), (446, 692, .1)], "train", 3)
    return t


def doctor():
    t = Table("doctor")
    t.shell()
    # A lane at the left goes down to the third flipper.
    t.wall((16, 412), (30, 432), mat=PLASTIC)
    t.flip(34, 442, 62, 30, -28, 0, 9, 6)
    # The monster on its table: five targets stand in front of it.
    t.solid((172, 300), (254, 234), (336, 300), (336, 352), (330, 316), (178, 316), (172, 352), tag="bed")
    for i in range(5):
        t.target(178 + i * 31, 346, 206 + i * 31, 346, 1, True)
    t.hole(254, 332, 74, 100, 420)
    # The turbine lane, the ramp, and the place where a tube sucks the ball in.
    t.spin(338, 372, 376, 372)
    t.solid((504, 288), (378, 392), (378, 452), (384, 396), (504, 300), tag="roof")
    t.wall((428, 372), (428, 452))
    t.wall((428, 400), (446, 392), (488, 392), (504, 410))
    t.hole(466, 414, 20, 0, 400, 1)
    # The lamps at the top left, over the three coils.
    for x, y in ((70, 114), (112, 88), (154, 72), (196, 66)):
        t.wall((x, y), (x, y + 34), mat=RUBBER, half=5)
    for x, y in ((91, 128), (133, 108), (175, 94)):
        t.lane(x, y, 20, 0)
    t.bump(78, 224, 22)
    t.bump(170, 188, 22)
    t.bump(116, 306, 22)
    t.wall((16, 498), (36, 526), (36, 612), (16, 650))
    for i in range(2):
        t.target(41, 532 + i * 39, 41, 566 + i * 39, 0, False)
    t.wall((504, 494), (485, 522), (485, 652), (504, 690))
    for i in range(3):
        t.target(480, 566 + i * 39, 480, 532 + i * 39, 0, False)
    t.path([(403, 440, 0), (403, 370, .3), (404, 300, .7), (398, 220, 1), (360, 130, 1), (290, 70, 1), (200, 48, 1), (110, 66, 1), (52, 130, 1),
            (36, 230, 1), (36, 400, 1), (36, 560, .8), (46, 630, .6), (76, 690, .1)], "glass", 3)
    t.path([(466, 414, 0), (472, 370, .4), (478, 300, .8), (470, 210, 1), (430, 120, 1), (350, 90, 1), (270, 110, 1), (220, 60, .7), (180, 36, .1)], "suck", 0, False)
    return t


def witch():
    t = Table("witch")
    t.shell()
    t.wall((462, 470), (462, 236))
    t.lane(483, 300, 20, 3)
    t.spin(464, 420, 502, 420)
    for x in (152, 196, 240, 284):
        t.wall((x, 60), (x, 94), mat=RUBBER, half=5)
    for x in (174, 218, 262):
        t.lane(x, 82, 20, 0)
    # The chest at the left, and the ramp beside it.
    t.solid((16, 314), (170, 396), (170, 452), (164, 400), (16, 326), tag="roof")
    t.wall((116, 376), (116, 452))
    t.wall((16, 400), (116, 400))
    t.target(20, 436, 112, 436, 2, True)
    t.hole(66, 418, 30, 160, 420)
    t.hole(392, 372, 11, 0, 0, 1)
    t.wall((16, 498), (36, 526), (36, 654), (16, 690))
    for i in range(3):
        t.target(41, 532 + i * 39, 41, 566 + i * 39, 0, False)
    t.wall((504, 494), (485, 522), (485, 658), (504, 690))
    for i in range(4):
        t.target(480, 557 + i * 32, 480, 529 + i * 32, 1, True)
    t.path([(143, 440, 0), (143, 370, .3), (138, 300, .7), (112, 220, 1), (60, 200, 1), (34, 260, 1), (34, 400, 1), (34, 560, .8), (46, 630, .6), (76, 690, .1)], "coral", 3)
    t.path([(392, 372, 0), (420, 330, .5), (430, 250, 1), (400, 130, 1), (320, 60, 1), (380, 40, 1), (460, 90, 1), (486, 200, 1), (486, 400, 1), (486, 600, .7), (476, 650, .5), (446, 692, .1)], "eel", 0, False)
    return t


TABLES = [carnival(), doctor(), witch()]
for table in TABLES:
    kicks(table)
if __name__ == "__main__":
    from pathlib import Path
    for i, t in enumerate(TABLES):
        (Path(__file__).parent.parent / f"data/table{i}.txt").write_text(t.text())
    for t in TABLES:
        print(t.name, len(t.lines))
