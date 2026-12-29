"""The levels. This writes data/l1.txt to data/l16.txt from art/world_1.py to art/world_4.py.

    python3 art/levels.py              all levels
    python3 art/levels.py map OUT.png  also a picture of each level, to look at the whole of it

A level begins at x = 0 and y = 0, and y goes down. A cursor goes to the right:
    L.ground(wide, up, hills)   ground of `wide` units that ends `up` units higher. hills: (middle, width, height)
    L.gap(wide, up)             a hole. The next ground is `up` units higher
    L.step(up)                  the next ground is a wall that is `up` units high
All other things take `dx` from the start of the last ground, and `up` over the ground there:
    L.shelf, L.pin, L.needle, L.ring, L.button, L.bell, L.beads, L.arc, L.sheep, L.crab, L.moth, L.mouse, L.sign, L.deco
Orders for the computer that plays: L.go, L.leap, L.do. Orders in `with L.side():` are only for the bells.
"""
import importlib
import math
import random
import sys
from contextlib import contextmanager
from pathlib import Path

sys.dont_write_bytecode = True
HERE = Path(__file__).parent
COL = 32
LOW = 99999
PIN, RING, BUTTON, STAR = 0, 1, 2, 3
LOOP, PULL, LOOM, TRIP, SINK = 1, 2, 3, 4, 5
GROUND, SHELF, DRAWER, DOOR, BOAT, LOOM_BED, WHALE, CLOUD, BUOY, BOOK = range(10)
PLANTS = {
    1: (["tree_a", "tree_b", "bush", "cup", "spool"], ["daisy", "tulip", "mushroom", "daisy", "tulip", "thimble"]),
    2: (["fir_a", "fir_b", "needles", "snowman", "fir_a"], ["mitten", "cocoa", "spool_b"]),
    3: (["palm", "parasol", "castle", "palm", "lighthouse"], ["shell", "starfish", "coral"]),
    4: (["tree_n", "tree_m", "lantern", "house", "tree_n"], ["bloom", "glowcap", "owl", "bloom"]),
}


def smooth(k):
    k = max(0.0, min(1.0, k))
    return k * k * (3 - 2 * k)


class Level:
    def __init__(self, place, name):
        self.place, self.name = place, name
        self.x = self.y = 0
        self.X = self.Y = 0                 # the start of the last ground
        self.W = 0                          # its width
        self.edge = 0                       # the right end of the ground before
        self.lands, self.moves, self.pins, self.lines, self.orders = [], [], [], [], []
        self.bells, self.beads_, self.decos, self.signs = [], [], [], []
        self.sheep_n = self.crab_n = self.mouse_n = 0
        self.sea, self.deep_more, self._side, self.goal_at, self.roll_, self.star_ = 0, 430, 0, None, None, None
        self.cloth = 0

    # ------------------------------------------------------------------------------------------ the ground
    def ground(self, wide, up=0, hills=(), low=LOW, cloth=None, soft=False, look=GROUND):
        n = max(1, round(wide / COL))
        tops = []
        for i in range(n + 1):
            q = i * COL
            y = self.y - up * smooth(i / n)
            for mid, w, h in hills:
                d = (q - mid) / (w / 2)
                if abs(d) < 1:
                    y -= h * (0.5 + 0.5 * math.cos(math.pi * d))
            tops.append(y)
        self.edge = self.x if not self.lands else self.edge
        self.edge = self.x_end if hasattr(self, "x_end") else self.x
        self.lands.append(dict(x=self.x, tops=tops, low=low, cloth=self.cloth if cloth is None else cloth, soft=soft, look=look))
        self.X, self.Y, self.W = self.x, self.y, n * COL
        self.x += n * COL
        self.y = tops[-1]
        self.x_end = self.x
        self.last = len(self.lands) - 1
        return self.last

    def gap(self, wide, up=0):
        self.x += round(wide / COL) * COL
        self.y -= up
        return self

    def step(self, up):
        self.base = self.y
        self.y -= up
        return self

    def top(self, x, skip=()):
        """The highest still ground at x, or the height of the cursor."""
        best = None
        for i, l in enumerate(self.lands):
            if l["look"] != GROUND or i in skip or any(m[0] == i for m in self.moves):
                continue
            q = (x - l["x"]) / COL
            if 0 <= q <= len(l["tops"]) - 1:
                k = min(int(q), len(l["tops"]) - 2)
                y = l["tops"][k] + (l["tops"][k + 1] - l["tops"][k]) * (q - k)
                best = y if best is None else min(best, y)
        return self.Y if best is None else best

    def pos(self, dx, up):
        x = self.X + dx
        return x, self.top(x) - up

    def shelf(self, dx, up, wide, thick=40, soft=True, look=SHELF, bend=0, cloth=None):
        """A land in the air. `dx` is its left end. bend: how much higher its middle is."""
        n = max(1, round(wide / COL))
        x, y = self.X + dx, self.top(self.X + dx + n * COL / 2) - up
        tops = [y - bend * math.sin(math.pi * i / n) for i in range(n + 1)]
        self.lands.append(dict(x=x, tops=tops, low=y + thick, cloth=self.cloth if cloth is None else cloth, soft=soft, look=look))
        return len(self.lands) - 1

    def move(self, land, how, gx, gy, secs, phase=0.0):
        self.moves.append((land, how, gx, gy, secs, phase))
        return land

    def add(self, x, top, wide, low, look, soft=True):
        n = max(1, round(wide / COL))
        self.lands.append(dict(x=x, tops=[top] * (n + 1), low=low, cloth=self.cloth, soft=soft, look=look))
        return len(self.lands) - 1

    def door(self, dx, big=False):
        """A door that goes down into the ground when something opens it."""
        wide, high = (96, 320) if big else (64, 224)
        y = self.top(self.X + dx + wide / 2)
        d = self.add(self.X + dx, y - high, wide, y, DOOR, False)
        return self.move(d, PULL, 0, high + 20, 1.1)

    def drawer(self, dx, up, out, wide=192):
        """A drawer that comes out to the left, with its button. `up` counts from the ground before the wall. Returns the pin."""
        y = self.base - up
        d = self.add(self.X + dx, y, wide, y + 74, DRAWER)
        self.move(d, PULL, -out, 0, 0.9)
        return self._pin(BUTTON, self.X + dx, y + 37, d, d)

    def loom(self, dx, up):
        """A lift. dx is its middle, and up is how far it goes."""
        y = self.top(self.X + dx)
        d = self.add(self.X + dx - 80, y - 14, 160, y + 20, LOOM_BED)
        return self.move(d, LOOM, 0, -up, max(1.2, up / 210))

    def boat(self, dx, up, gx, secs, phase=0.0, wide=224):
        """A boat that goes to and fro. dx is its left end, and up counts from the last ground."""
        d = self.add(self.X + dx, self.Y - up, wide, self.Y - up + 60, BOAT)
        return self.move(d, LOOP, gx, 0, secs, phase)

    def raft(self, dx, up, gx, wide=224):
        """A boat that waits until he pulls it. Returns the pin."""
        d = self.add(self.X + dx, self.Y - up, wide, self.Y - up + 60, BOAT)
        self.move(d, PULL, gx, 0, 1.1)
        return self._pin(BUTTON, self.X + dx + 18, self.Y - up - 34, d, d)

    def buoy(self, dx, up=0, secs=1.3):
        """A float that sinks under him."""
        d = self.add(self.X + dx, self.Y - up, 96, self.Y - up + 44, BUOY)
        return self.move(d, SINK, 0, 120, secs)

    # ------------------------------------------------------------------------------------------ things
    def _pin(self, kind, x, y, land, who=-1, pole=0):
        self.pins.append([kind, x, y, land, who, pole])
        return len(self.pins) - 1

    def pin(self, dx, up=32, land=None):
        """A pin that sticks in the ground."""
        x, y = self.pos(dx, up)
        if land is None:
            land = self.last
        return self._pin(PIN, x, y, land)

    def pin_on(self, land, dx, up=32):
        """A pin on any land. dx counts from its left end."""
        l = self.lands[land]
        q = min(int(dx / COL), len(l["tops"]) - 2)
        return self._pin(PIN, l["x"] + dx, l["tops"][q] - up, land)

    def needle(self, dx, up=0, kind=PIN, long=1400):
        """The head of a long needle that stands in the depth."""
        x, y = self.pos(dx, up)
        return self._pin(kind, x, y, -1, -1, long)

    def star(self, dx, up):
        x, y = self.pos(dx, up)
        return self._pin(STAR, x, y, -1)

    def ring(self, dx, up, land=-1):
        x, y = self.pos(dx, up)
        return self._pin(RING, x, y, land)

    def button(self, dx, up, who, land=None):
        x, y = self.pos(dx, up)
        return self._pin(BUTTON, x, y, who if land is None else land, who)

    def button_on(self, land, dx, up):
        l = self.lands[land]
        return self._pin(BUTTON, l["x"] + dx, l["tops"][0] - up, land, land)

    def bell(self, dx, up=70):
        self.bells.append(self.pos(dx, up))

    def bead(self, dx, up=46):
        self.beads_.append(self.pos(dx, up))

    def beads(self, dx, n=5, gap=56, up=46):
        for i in range(n):
            self.bead(dx + i * gap, up)

    def arc(self, dx0, dx1, high=110, n=5, up=60):
        """Beads in the way of a jump."""
        (xa, ya), (xb, yb) = self.pos(dx0, up), self.pos(dx1, up)
        for i in range(n):
            k = i / (n - 1)
            self.beads_.append((xa + (xb - xa) * k, ya + (yb - ya) * k - high * 4 * k * (1 - k)))

    def line(self, x0, y0, x1, y1, n):
        for i in range(n):
            k = (i + .5) / n
            self.beads_.append((x0 + (x1 - x0) * k, y0 + (y1 - y0) * k - 46 + 40 * k * (1 - k)))

    def sheep(self, dx, land=-1):
        x, y = self.pos(dx, 0) if land < 0 else (self.lands[land]["x"] + dx, self.lands[land]["tops"][min(int(dx / COL), len(self.lands[land]["tops"]) - 2)])
        self.lines.append(f"sheep {x:.0f} {y:.0f} {land}")
        self.sheep_n += 1
        return self.sheep_n - 1

    def crab(self, dx0, dx1, land=None):
        land = self.last if land is None else land
        x0, x1 = self.X + dx0, self.X + dx1
        self.lines.append(f"crab {(x0 + x1) / 2:.0f} {self.top(x0):.0f} {x0:.0f} {x1:.0f} {land}")
        self.crab_n += 1
        return self.crab_n - 1

    def moth(self, dx, up):
        x, y = self.pos(dx, up)
        self.lines.append(f"moth {x:.0f} {y:.0f}")

    def mouse(self, dx0, dx1, gift=-1, size=1.0):
        x0, x1 = self.X + dx0, self.X + dx1
        self.lines.append(f"mouse {(x0 + x1) / 2:.0f} {self.top((x0 + x1) / 2):.0f} {x0:.0f} {x1:.0f} {gift} {size}")
        self.mouse_n += 1
        return self.mouse_n - 1

    def mouse_on(self, land, gift=-1, size=1.0):
        """A mouse on any land."""
        l = self.lands[land]
        x0, x1, y = l["x"] + 34, l["x"] + COL * (len(l["tops"]) - 1) - 34, l["tops"][0]
        self.lines.append(f"mouse {(x0 + x1) / 2:.0f} {y:.0f} {x0:.0f} {x1:.0f} {gift} {size}")
        self.mouse_n += 1
        return self.mouse_n - 1

    def sign(self, dx, kind):
        x, y = self.pos(dx, 0)
        self.signs.append((x, y, kind))

    def deco(self, name, dx, up=0, size=1.0, flip=False, layer=1, land=-1):
        x, y = self.pos(dx, up)
        self.decos.append((name, x, y, size, int(flip), layer, land))

    def goal(self, dx):
        self.goal_at = self.pos(dx, 0)
        self.go(dx)

    def decorate(self, seed):
        """Plants and things on all grounds, away from pins, sheep, signs and doors."""
        big, small = PLANTS[self.place]
        dice = random.Random(seed)
        busy = [(p[1], 58) for p in self.pins] + [(self.goal_at[0] + 60, 190)] + [(x, 60) for x, _, _ in self.signs]
        busy += [(float(t.split()[1]), 90) for t in self.lines if t.startswith("sheep")]
        busy += [(l["x"] + COL * (len(l["tops"]) - 1) / 2, 40 + COL * (len(l["tops"]) - 1) / 2) for l in self.lands if l["look"] in (DOOR, LOOM_BED)]
        out = []
        for i, l in enumerate(self.lands):
            if l["look"] != GROUND or l["soft"] or any(m[0] == i for m in self.moves):
                continue
            x0, x1 = l["x"], l["x"] + COL * (len(l["tops"]) - 1)
            for names, step, lo, hi, room in ((big, 300, .85, 1.12, 96), (small, 125, .8, 1.05, 52)):
                x = x0 + dice.uniform(70, step)
                while x < x1 - 60:
                    if not any(abs(x - b) < r + room * .5 for b, r in busy):
                        name = dice.choice([n for n in names if not out or n != out[-1][0]])
                        out.append((name, x, self.top(x), round(dice.uniform(lo, hi), 2), int(dice.random() < .5), 1, -1))
                        busy.append((x, room * .5))
                    x += step * dice.uniform(.6, 1.4)
        # The large ones are behind the small ones.
        self.decos = sorted(out, key=lambda d: d[0] not in big) + self.decos

    # ------------------------------------------------------------------------------------------ orders
    @contextmanager
    def side(self, kind=1):
        """Orders only for a round with all bells. `with L.side(2)` is only for a round without them."""
        self._side = kind
        yield
        self._side = 0

    def do(self, what, a=0.0, b=0.0, c=0.0):
        self.orders.append((int(self._side), what, a, b, c))

    def go(self, dx):
        self.do("go", self.X + dx)

    def leap(self, a, b):
        """Run, jump at `a` and land at `b`."""
        self.do("leap", self.X + a, self.X + b)

    def jump(self, dx):
        self.do("jump", self.X + dx)

    def over(self, pin, back=70, on=70, wind=True):
        """Over the gap before the last ground with a pin: `back` before the edge, and `on` after the pin."""
        self.do("go", self.edge - back)
        self.do("throw", pin)
        self.do("go", self.pins[pin][1] + on)
        if wind:
            self.do("wind")

    def over_beads(self, pin, n=6):
        """Beads along the thread."""
        _, x, y, *_ = self.pins[pin]
        self.line(self.edge, self.top(self.edge - 4), x, y, n)

    # ------------------------------------------------------------------------------------------ the file
    def text(self):
        x1 = max(l["x"] + COL * (len(l["tops"]) - 1) for l in self.lands if l["look"] == GROUND)
        x0 = min(l["x"] for l in self.lands if l["look"] == GROUND)
        ys = [y for l in self.lands for y in l["tops"]]
        out = [f"place {self.place}", f"name {self.name}", f"start {self.start[0]:.0f} {self.start[1]:.0f}" if hasattr(self, "start") else f"start {x0 + 150} {self.top(x0 + 150):.0f}",
               f"goal {self.goal_at[0]:.0f} {self.goal_at[1]:.0f}", f"ends {x0} {x1} {min(ys) - 620:.0f} {max(ys) + self.deep_more:.0f}"]
        if self.sea:
            out.append(f"sea {self.sea}")
        if self.roll_:
            out.append(f"roll {self.roll_[0]:.0f} {self.roll_[1]:.0f}")
        if self.star_:
            out.append(f"stars {self.star_[0]} {self.star_[1]}")
        for l in self.lands:
            out.append(f"land {l['x']:.0f} {l['low']:.0f} {l['cloth']} {int(l['soft'])} {l['look']} " + " ".join(f"{y:.1f}" for y in l["tops"]))
        for m in self.moves:
            out.append("move {} {} {:.0f} {:.0f} {} {}".format(*m))
        for p in self.pins:
            out.append("pin {} {:.0f} {:.0f} {} {} {:.0f}".format(*p))
        assert len(self.bells) == 3, f"{self.name}: {len(self.bells)} bells"
        out += [f"bell {x:.0f} {y:.0f}" for x, y in self.bells]
        out += [f"bead {x:.0f} {y:.0f}" for x, y in self.beads_]
        out += self.lines
        out += [f"sign {x:.0f} {y:.0f} {k}" for x, y, k in self.signs]
        out += ["deco {} {:.0f} {:.0f} {} {} {} {}".format(*d) for d in self.decos]
        out += ["do {} {} {:.0f} {:.2f} {:.2f}".format(*o) for o in self.orders]
        return "\n".join(out) + "\n"


def picture(levels, path):
    """All levels as small maps."""
    from PIL import Image, ImageDraw
    k, rows = 0.25, []
    for n, L in enumerate(levels):
        xs = [l["x"] + COL * (len(l["tops"]) - 1) for l in L.lands]
        ys = [y for l in L.lands for y in l["tops"]]
        x1, y0, y1 = max(xs), min(ys) - 420, max(ys) + 240
        im = Image.new("RGB", (int(x1 * k) + 20, int((y1 - y0) * k)), (245, 232, 210))
        d = ImageDraw.Draw(im)
        P = lambda x, y: (x * k + 10, (y - y0) * k)
        for l in L.lands:
            pts = [P(l["x"] + i * COL, y) for i, y in enumerate(l["tops"])]
            low = min(l["low"], y1)
            pts += [P(l["x"] + COL * (len(l["tops"]) - 1), low), P(l["x"], low)]
            d.polygon(pts, fill=(200, 150, 90) if l["soft"] else (120, 170, 80), outline=(29, 20, 32))
        for m in L.moves:
            l = L.lands[m[0]]
            a = P(l["x"] + 40, l["tops"][0])
            b = P(l["x"] + 40 + m[2], l["tops"][0] + m[3])
            d.line([a, b], fill=(40, 90, 220), width=2)
        for i, (kind, x, y, land, who, pole) in enumerate(L.pins):
            a = P(x, y)
            if pole:
                d.line([a, P(x, y1)], fill=(150, 130, 160), width=2)
            d.ellipse([a[0] - 5, a[1] - 5, a[0] + 5, a[1] + 5], fill=[(230, 50, 100), (255, 255, 255), (255, 210, 50), (255, 240, 120)][kind], outline=(0, 0, 0))
            d.text((a[0] + 6, a[1] - 12), str(i), fill=(0, 0, 0))
        for x, y in L.beads_:
            a = P(x, y)
            d.ellipse([a[0] - 1, a[1] - 1, a[0] + 1, a[1] + 1], fill=(220, 120, 0))
        for i, (x, y) in enumerate(L.bells):
            a = P(x, y)
            d.ellipse([a[0] - 6, a[1] - 6, a[0] + 6, a[1] + 6], fill=(255, 200, 0), outline=(120, 60, 0))
        for t in L.lines:
            f = t.split()
            a = P(float(f[1]), float(f[2]))
            d.text((a[0] - 8, a[1] - 12), {"sheep": "SHEEP", "crab": "CRAB", "moth": "MOTH", "mouse": "MOUSE"}[f[0]], fill=(150, 0, 150))
        a = P(*L.goal_at)
        d.rectangle([a[0] - 10, a[1] - 14, a[0] + 10, a[1]], fill=(160, 100, 40))
        d.text((4, 2), f"{n + 1} {L.name}", fill=(0, 0, 0))
        rows.append(im)
    W, H = max(r.width for r in rows), sum(r.height + 4 for r in rows)
    out = Image.new("RGB", (W, H), (60, 50, 70))
    y = 0
    for r in rows:
        out.paste(r, (0, y))
        y += r.height + 4
    out.save(path)


if __name__ == "__main__":
    sys.path.insert(0, str(HERE))
    all_, first = [], 1
    for p in range(1, 5):
        if (HERE / f"world_{p}.py").exists():
            for L in importlib.import_module(f"world_{p}").levels():
                all_.append(L)
    for i, L in enumerate(all_):
        L.decorate(i + 40)
        (HERE.parent / "data" / f"l{i + 1}.txt").write_text(L.text())
        long = max(l["x"] + COL * (len(l["tops"]) - 1) for l in L.lands)
        print(f"l{i + 1} {L.name}: {long} long, {len(L.lands)} lands, {len(L.pins)} pins, {len(L.beads_)} beads, {len(L.orders)} orders")
    if len(sys.argv) > 2 and sys.argv[1] == "map":
        few = [int(a) for a in sys.argv[3:]]
        picture([L for i, L in enumerate(all_) if not few or i + 1 in few], sys.argv[2])
