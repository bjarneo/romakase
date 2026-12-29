"""Things in the water and around the baths, as solid forms. x is to the right, y is to the viewer, and z is up."""
import numpy as np

from toon import ball, box, both, cone, cut, egg, join, ring, spin, tube
from toys import GOLD, ORANGE, flat, patches, tone, star_at, heart_at

WHITE = tone("#ffffff", "#c6d0ea", "#ffffff", deep="#9caad2")
MILK = tone("#fff9ea", "#e2cdb4", "#ffffff", shine=0)
WOOD = tone("#c98a52", "#8a5230", "#e6ad72", shine=0)
STEEL = tone("#c4d2ea", "#7d8cb6", "#ffffff", deep="#566292")
LEAF = tone("#5cc957", "#2b8a4c", "#93e879", shine=0)
STONE = tone("#a9a3c4", "#746c98", "#cbc6e0", shine=0)


def mx(p):
    q = p.copy()
    q[:, 0] = np.abs(q[:, 0])
    return q


def at(f, x=0.0, y=0.0, z=0.0, k=1.0, turn=0.0, lean=0.0, tip=0.0):
    """Put a form at another place. `turn` is around the up axis, `lean` to the side, and `tip` to the viewer."""
    o = np.float32([x, y, z])

    def g(p):
        q = p - o
        if turn:
            q = spin(q, -turn, 2)
        if lean:
            q = spin(q, lean, 1)
        if tip:
            q = spin(q, tip, 0)
        return f(q / k) * k

    return g


def put(groups, **how):
    x, y, z, k = how.get("x", 0.0), how.get("y", 0.0), how.get("z", 0.0), how.get("k", 1.0)
    turn, lean, tip = how.get("turn", 0.0), how.get("lean", 0.0), how.get("tip", 0.0)
    o = np.float32([x, y, z])

    def back(p):
        q = p - o
        if turn:
            q = spin(q, -turn, 2)
        if lean:
            q = spin(q, lean, 1)
        if tip:
            q = spin(q, tip, 0)
        return q / k

    out = []
    for f, m in groups:
        out.append(((lambda p, f=f: f(back(p)) * k), (lambda p, n, c, m=m: m(back(p), n, c)) if callable(m) else m))
    return out


def some(f, places):
    """One form at some places."""
    def g(p):
        d = None
        for x, y, z in places:
            e = f(p - np.float32([x, y, z]))
            d = e if d is None else np.minimum(d, e)
        return d

    return g


def flower(color, x=0.0, y=0.0, z=0.0, k=1.0, leaves=6):
    def petals(p):
        a = np.arctan2(p[:, 1], p[:, 0])
        s = 2 * np.pi / leaves
        b = np.round(a / s) * s
        c, n = np.cos(b), np.sin(b)
        q = np.stack([p[:, 0] * c + p[:, 1] * n, -p[:, 0] * n + p[:, 1] * c, p[:, 2]], 1).astype(np.float32)
        return egg(q, (10, 0, 1.5), (9, 6.4, 3.6), 0.25) * 0.8

    return put([(petals, color), (lambda p: ball(p, (0, 0, 3), 6), tone("#ffd23b", "#dd8f18", shine=0))], x=x, y=y, z=z, k=k, tip=0.55)


# ------------------------------------------------------------------------------------------------ in the water
def sponge():
    holes = [(-52, 18, 34, 11), (-20, -22, 36, 14), (22, 14, 36, 13), (55, -18, 34, 10), (-60, -24, 34, 8), (48, 34, 33, 9), (-12, 32, 35, 9), (4, -4, 37, 7), (70, 8, 32, 8)]
    side = [(-58, 50, 12, 8), (-20, 52, 16, 10), (24, 52, 8, 8), (60, 50, 16, 9)]

    def body(p):
        d = box(p, (0, 0, 12), (84, 50, 24), 17) + 1.2 * np.sin(p[:, 0] * 0.09) * np.cos(p[:, 1] * 0.11)
        for x, y, z, r in holes + side:
            d = cut(3, d, ball(p, (x, y, z), r))
        return d * 0.9

    def mat(p, n, c):
        inside = np.zeros(len(p), bool)
        for x, y, z, r in holes + side:
            inside |= ((p - np.float32([x, y, z])) ** 2).sum(1) < (r + 1.0) ** 2
        return patches(p, tone("#ffd94f", "#eb9c2a", "#fff08a", deep="#c4741c", shine=0), (tone("#e39a2c", "#b86a1c", shine=0), inside))

    def pole(p):
        return cone(p, (-58, -14, 30), (-58, -14, 104), 3.2, 2.8)

    def flag(p):
        q = p - np.float32([-30, -14 + 0, 88])
        q[:, 1] -= 4 * np.sin((q[:, 0] + 27) * 0.12)
        return np.maximum(np.maximum(np.abs(q[:, 1]) - 2, np.abs(q[:, 2]) - 17), np.abs(q[:, 0]) - 27) * 0.7

    def fm(p, n, c):
        h = heart_at(p[:, 0] + 30, p[:, 2] - 88, 12)
        return patches(p, tone("#ffffff", "#c9d2ea", shine=0), (flat("#ff5470"), h))

    return [(body, mat), (pole, WOOD), (flag, fm), (lambda p: ball(p, (-58, -14, 106), 5), GOLD)]


def bomb(color):
    base, shade, light = color

    def mat(p, n, c):
        s = np.sin(p[:, 0] * 0.31 + p[:, 2] * 0.12) * np.sin(p[:, 1] * 0.33) * np.sin(p[:, 2] * 0.3 + 1)
        band = np.abs(p[:, 2] - 15) < 3.4
        return patches(p, tone(base, shade, light), (flat("#ffffff"), (s > 0.42) & ~band), (tone("#ffffff", "#d8d8ee", shine=0), band, 1))

    return [(lambda p: ball(p, (0, 0, 14), 26), mat)]


BOMBS = [("#ff6fa8", "#cc3a80", "#ffa6cc"), ("#a56bf0", "#6d3cc0", "#cda6ff"), ("#7fdc52", "#3fa53a", "#b8f58c"), ("#ffb02e", "#dd7a10", "#ffd06a"), ("#4fb4ff", "#2a74cc", "#9ad8ff")]


def lily(bloom):
    def pad(p):
        a = np.arctan2(p[:, 1], p[:, 0])
        r = np.sqrt(p[:, 0] ** 2 + p[:, 1] ** 2)
        q = p.copy()
        q[:, 2] -= 3 + 6 * np.clip((r - 44) / 16, 0, 1) ** 2
        d = tube(q, (0, 0, 0), 60, 2.6, 2.2)
        gap = np.abs(a - 0.9) * r - 5.5 - r * 0.06
        return np.maximum(d, -gap) * 0.7

    def mat(p, n, c):
        a = np.arctan2(p[:, 1], p[:, 0])
        r = np.sqrt(p[:, 0] ** 2 + p[:, 1] ** 2)
        rays = (np.abs(np.sin(a * 5 + 0.7)) * r < 1.9) & (r < 48)
        return patches(p, tone("#5cc957", "#2f9a52", "#86e06c", at=0.55, shine=0), (flat("#8ee874"), rays))

    out = [(pad, mat)]
    if bloom:
        def petals(p):
            q = p - np.float32([-22, -10, 6])
            d = None
            for num, tilt, long, off in ((8, 0.35, 20, 0.0), (6, 0.85, 17, 0.4), (5, 1.25, 14, 0.1)):
                a = np.arctan2(q[:, 1], q[:, 0]) - off
                s = 2 * np.pi / num
                b = np.round(a / s) * s + off
                c, n = np.cos(b), np.sin(b)
                w = np.stack([q[:, 0] * c + q[:, 1] * n, -q[:, 0] * n + q[:, 1] * c, q[:, 2]], 1).astype(np.float32)
                w = spin(w, -tilt, 1)
                e = egg(w, (long * 0.62, 0, 0), (long * 0.62, long * 0.27, 3))
                d = e if d is None else np.minimum(d, e)
            return d * 0.8

        out += [(petals, tone("#ffb4d6", "#ec6ea8", "#ffe2f0", shine=0)), (lambda p: ball(p, (-22, -10, 13), 5.6), tone("#ffd23b", "#dd8f18", shine=0))]
    return out


def candle_float():
    """A candle in a small gold bowl. The game draws the flame."""
    def bowl(p):
        d = egg(p, (0, 0, 4), (38, 38, 17))
        return np.maximum(cut(2, d, egg(p, (0, 0, 14), (32, 32, 14))), p[:, 2] - 13)

    return [(bowl, GOLD), (lambda p: tube(p, (0, 0, 18), 16, 16, 4), MILK), (lambda p: cone(p, (0, 0, 32), (0, 0, 40), 1.8, 1.6), flat("#3a2a2a"))]


def swim_ring():
    """A spa float: a ring that looks like a doughnut."""
    def mat(p, n, c):
        a = np.arctan2(p[:, 1], p[:, 0])
        r = np.sqrt(p[:, 0] ** 2 + p[:, 1] ** 2)
        ice = p[:, 2] > 14 + 3.4 * np.sin(a * 7) + 2 * np.sin(a * 3 + 1)
        bits = np.zeros(len(p), bool)
        tones = []
        for k, col in enumerate(("#ffffff", "#ffd23b", "#4fb4ff")):
            m = np.zeros(len(p), bool)
            for i in range(9):
                b, rr = i * 0.698 + k * 0.233, 34 + 7 * ((i * 5 + k * 3) % 3 - 1)
                x, y = p[:, 0] - rr * np.cos(b), p[:, 1] - rr * np.sin(b)
                t = b * 3 + k
                u, v = x * np.cos(t) + y * np.sin(t), -x * np.sin(t) + y * np.cos(t)
                m |= (np.abs(u) < 4.4) & (np.abs(v) < 1.5) & (p[:, 2] > 15)
            tones.append((flat(col), m))
        return patches(p, tone("#e9b06a", "#b9763a", "#ffd298", shine=0), (tone("#ff86b8", "#dd4a8c", "#ffb4d3"), ice, 1), *tones)

    return [(lambda p: ring(p, (0, 0, 9), 34, 16), mat)]


def plug():
    """The plug on its chain, which lies near the hole."""
    links = [(28 + 13 * i, 8 * np.sin(i * 1.1), 3) for i in range(5)]
    return [(lambda p: join(3, tube(p, (0, 0, 4), 25, 5, 3), tube(p, (0, 0, 11), 19, 5, 3)), tone("#4a4668", "#2c2848", "#6d6890")), (lambda p: ring(p, (0, 0, 22), 8, 2.6, 1), STEEL), (some(lambda p: ring(p, (0, 0, 0), 5, 2.2), links), STEEL)]


# ------------------------------------------------------------------------------------------------ taps
def tap_home():
    """It looks to the right. Its mouth is at (0, 0, 60)."""
    def pipe(p):
        a = join(4, cone(p, (-74, 0, 4), (-74, 0, 70), 13, 12), cone(p, (-74, 0, 70), (-52, 0, 88), 12, 12), cone(p, (-52, 0, 88), (-14, 0, 84), 12, 11), cone(p, (-14, 0, 84), (0, 0, 66), 11, 12))
        return join(3, a, tube(p, (0, 0, 60), 14, 5, 2))

    def foot(p):
        return tube(p, (-74, 0, 4), 24, 7, 4)

    def handles(p):
        d = None
        for y in (-40, 40):
            q = p - np.float32([-74, y, 0])
            a = np.arctan2(q[:, 1], q[:, 0])
            r = np.sqrt(q[:, 0] ** 2 + q[:, 1] ** 2)
            star = tube(q, (0, 0, 36), 17, 7, 5) + 2.4 * np.cos(a * 4) * np.clip(r / 17, 0, 1)
            e = both(cone(q, (0, 0, 0), (0, 0, 34), 8, 7), star * 0.8)
            d = e if d is None else np.minimum(d, e)
        return d

    def dots(p):
        return None

    return [(pipe, STEEL), (foot, STEEL), (handles, STEEL), (lambda p: ball(p, (-74, -40, 44), 7), tone("#4fa8ff", "#2a6acc", shine=0)), (lambda p: ball(p, (-74, 40, 44), 7), tone("#ff5a5a", "#c02c4c", shine=0))]


def tap_lion():
    """The gold lion of the castle."""
    def mane(p):
        q = p - np.float32([-34, 0, 60])
        a = np.arctan2(q[:, 2], q[:, 1])
        r = np.sqrt(q[:, 1] ** 2 + q[:, 2] ** 2)
        return (egg(q, (-6, 0, 0), (26, 50, 48)) + 3.4 * np.cos(a * 11) * np.clip(r / 40, 0, 1)) * 0.75

    def face(p):
        head = egg(p, (-18, 0, 60), (30, 34, 32))
        nose = egg(p, (10, 0, 52), (16, 19, 14))
        q = p.copy()
        q[:, 1] = np.abs(q[:, 1])
        ears = ball(q, (-26, 30, 88), 11)
        return join(5, head, nose, ears)

    def mat(p, n, c):
        nose = ((p - np.float32([24, 0, 60])) ** 2).sum(1) < 60
        return patches(p, tone("#ffd650", "#e09a1c", "#fff09a", shine=0.7), (flat("#8a4a1c"), nose))

    def eyes(p):
        q = p.copy()
        q[:, 1] = np.abs(q[:, 1])
        return ball(q, (8, 15, 70), 5)

    return [(mane, tone("#f0a51e", "#b86c10", "#ffc84a", shine=0)), (face, mat), (eyes, flat("#2a1a20")), (lambda p: join(3, cone(p, (12, 0, 42), (24, 0, 40), 12, 11), box(p, (-40, 0, 18), (18, 34, 20), 6)), GOLD)]


def tap_hose():
    """A green watering can that somebody left with its rose over the pond."""
    def can(p):
        return tube(p, (-92, 0, 34), 34, 34, 6)

    def spout(p):
        return both(cone(p, (-62, 0, 22), (-8, 0, 76), 9, 7), cone(p, (-8, 0, 76), (6, 0, 78), 9, 17) * 0.8)

    def grip(p):
        q = p - np.float32([-116, 0, 46])
        return np.maximum(ring(q, (0, 0, 0), 26, 5, 1), q[:, 0] - 8)

    def mat(p, n, c):
        return patches(p, tone("#3fc07a", "#1f8058", "#8ff0b4"), (tone("#fff3dc", "#d9b99a", shine=0), np.abs(p[:, 2] - 34) < 6, 1))

    return [(can, mat), (spout, tone("#3fc07a", "#1f8058", "#8ff0b4", shine=0.6)), (grip, GOLD)]


# ------------------------------------------------------------------------------------------------ home
def label(p, x, z, w, h):
    return (np.abs(p[:, 0] - x) < w) & (np.abs(p[:, 2] - z) < h) & (p[:, 1] > 0)


def bottle_pink():
    def b(p):
        return join(6, tube(p, (0, 0, 44), 27, 44, 9), cone(p, (0, 0, 84), (0, 0, 98), 15, 9))

    def mat(p, n, c):
        l = label(p, 0, 44, 20, 24)
        return patches(p, tone("#ff7fb0", "#d2487e", "#ffb8d4"), (tone("#ffffff", "#dcd4ec", shine=0), l, 1), (flat("#ff5470"), l & heart_at(p[:, 0], p[:, 2] - 45, 13)))

    return [(b, mat), (lambda p: tube(p, (0, 0, 104), 13, 9, 3), tone("#ffffff", "#c6d0ea"))]


def bottle_pump():
    def b(p):
        return box(p, (0, 0, 38), (30, 22, 38), 10)

    def mat(p, n, c):
        l = label(p, 0, 36, 19, 18)
        drop = l & ((p[:, 0] ** 2 + (p[:, 2] - 32) ** 2 < 64) | ((np.abs(p[:, 0]) < (50 - p[:, 2]) * 0.5) & (p[:, 2] > 32)))
        return patches(p, tone("#4cc8c0", "#1f8c98", "#9af0e4"), (tone("#ffffff", "#cfe0ea", shine=0), l, 1), (flat("#4fa8ff"), drop))

    def pump(p):
        return join(2, cone(p, (0, 0, 74), (0, 0, 98), 6, 6), cone(p, (0, 0, 100), (-22, 6, 97), 7, 5))

    return [(b, mat), (lambda p: tube(p, (0, 0, 80), 13, 6, 2), WHITE), (pump, WHITE)]


def bottle_duck():
    """Bubble bath: a round yellow bottle with a star."""
    def b(p):
        return join(8, egg(p, (0, 0, 32), (36, 30, 34)), cone(p, (0, 0, 60), (0, 0, 76), 13, 10))

    def mat(p, n, c):
        s = star_at(p[:, 0], p[:, 2] - 33, 18) & (p[:, 1] > 0)
        return patches(p, tone("#ffd21c", "#f0960a", "#ffee7a"), (flat("#ffffff"), s, 1))

    return [(b, mat), (lambda p: tube(p, (0, 0, 84), 13, 8, 3), tone("#ff5a4a", "#c02c3c"))]


def cup():
    def c_(p):
        d = tube(p, (0, 0, 26), 24, 26, 3)
        return cut(1.5, d, tube(p, (0, 0, 36), 19, 26, 2))

    def mat(p, n, c):
        return patches(p, tone("#8fd4ff", "#4a94d8", "#d6f2ff"), (tone("#ffffff", "#c6d8ee", shine=0), np.abs((p[:, 2] / 13) % 2 - 1) < 0.4))

    def brush(a, b, t):
        a, b = np.float32(a), np.float32(b)
        d = (b - a) / np.linalg.norm(b - a)
        return [(lambda p: cone(p, a, b + d * 16, 3.6, 4.2), t), (lambda p: cone(p, b - d * 2, b + d * 14, 7, 7), tone("#ffffff", "#c6d8ee", shine=0))]

    return [(c_, mat)] + brush((4, 2, 8), (-20, -4, 82), tone("#ff5a5a", "#c02c4c", shine=0)) + brush((-4, 2, 8), (18, 2, 88), tone("#5fd06a", "#2f9450", shine=0))


def soap_dish():
    def bar(p):
        return box(p, (0, 0, 24), (32, 19, 11), 9)

    def mat(p, n, c):
        m = ((p[:, 0] / 17) ** 2 + (p[:, 1] / 9.5) ** 2 < 1) & (p[:, 2] > 30)
        return patches(p, tone("#ff9ec4", "#dd5c96", "#ffd0e4"), (flat("#ffc2da"), m, 1))

    bub = [(24, 8, 36, 10), (32, -2, 32, 7), (18, 16, 32, 7), (-28, 12, 30, 8), (-20, 18, 26, 6)]

    def foam(p):
        d = None
        for x, y, z, r in bub:
            e = ball(p, (x, y, z), r)
            d = e if d is None else np.minimum(d, e)
        return d

    return [(lambda p: cut(3, egg(p, (0, 0, 10), (48, 32, 15)), egg(p, (0, 0, 22), (43, 27, 14))), tone("#7fe0d0", "#3aa8a4", "#c4fff2")), (bar, mat), (foam, tone("#ffffff", "#f0bcd8", shine=0))]


def towels():
    cols = [tone("#ff8a5a", "#d2543a", "#ffb48c", shine=0), tone("#fff3dc", "#dcbf9c", "#ffffff", shine=0), tone("#5cb8ff", "#2f78cc", "#9ad8ff", shine=0)]
    out = []
    for i, t in enumerate(cols):
        def one(p, i=i):
            q = spin(p - np.float32([0, 0, 13 + 25 * i]), 0.05 * (i - 1), 2)
            d = box(q, (0, 0, 0), (56 - 3 * i, 36 - 2 * i, 12.5), 11)
            fold = np.abs(q[:, 2]) * 0.9 + np.maximum(0, 14 - q[:, 1]) * 0.4
            return (d + 2.6 * np.exp(-(fold ** 2) / 5)) * 0.8

        def mat(p, n, c, t=t, i=i):
            return patches(p, t, (flat("#ffffff"), (np.abs(np.abs(p[:, 0]) - 34) < 3.4) & (i != 1)), (flat("#5cb8ff"), (np.abs(np.abs(p[:, 0]) - 34) < 3.4) & (i == 1)))

        out.append((one, mat))
    return out


def slippers():
    out = []
    for s in (-1, 1):
        def shoe(p, s=s):
            q = spin(p - np.float32([s * 26, 0, 0]), -0.14 * s, 2)
            return join(5, egg(q, (0, 4, 9), (20, 36, 11)), egg(q, (0, 18, 18), (20, 21, 17)))

        def ears(p, s=s):
            q = mx(spin(p - np.float32([s * 26, 0, 0]), -0.14 * s, 2))
            return join(4, cone(q, (7, 14, 30), (12, 0, 46), 6, 7), cone(q, (12, 0, 46), (16, -12, 44), 7, 5))

        def face(p, n, c, s=s):
            q = spin(p - np.float32([s * 26, 0, 0]), -0.14 * s, 2)
            e = ((np.abs(q[:, 0]) - 8) ** 2 + (q[:, 2] - 25) ** 2 < 7) & (q[:, 1] > 20)
            nose = (q[:, 0] ** 2 * 0.6 + (q[:, 2] - 18) ** 2 < 8) & (q[:, 1] > 20)
            hole = (q[:, 1] < 0) & ((q[:, 0] / 14) ** 2 + ((q[:, 1] + 10) / 18) ** 2 < 1) & (q[:, 2] > 10)
            return patches(p, tone("#ffc2dc", "#e27fae", "#ffe2ef", shine=0), (flat("#2a1a20"), e), (flat("#ff5a86"), nose), (flat("#a84c7a"), hole, 1))

        out += [(shoe, face), (ears, tone("#ffc2dc", "#e27fae", "#ffe2ef", shine=0))]
    return out


def bath_brush():
    return [(lambda p: join(8, egg(p, (-36, 0, 13), (36, 24, 9)), cone(p, (-10, 0, 13), (78, 10, 11), 9, 7)), tone("#d79a5e", "#9a5c34", "#f2c088", shine=0.7)),
            (lambda p: np.maximum(egg(p, (-36, 0, 4), (32, 21, 12)), p[:, 2] - 8), MILK), (lambda p: ring(p, (84, 11, 11), 7, 2.4), tone("#ff5a5a", "#c02c4c", shine=0))]


def plant():
    def pot(p):
        r = 24 + p[:, 2] * 0.16
        d = np.maximum(np.sqrt(p[:, 0] ** 2 + p[:, 1] ** 2) - r, np.abs(p[:, 2] - 22) - 22)
        return both(d, tube(p, (0, 0, 44), 32, 6, 3))

    def leaves(p):
        d = None
        for i, (a, up, long) in enumerate(((0.2, 0.9, 50), (1.1, 0.7, 48), (2.0, 0.8, 52), (2.9, 0.95, 48), (3.9, 0.85, 50), (5.2, 0.9, 52), (0.8, 1.25, 58), (2.5, 1.3, 60), (4.6, 1.3, 56))):
            q = spin(p - np.float32([0, 0, 46]), -a, 2)
            q = spin(q, -up, 1)
            e = egg(q, (long * 0.62, 0, 0), (long * 0.6, 12, 4.5))
            d = e if d is None else np.minimum(d, e)
        return d * 0.85

    return [(pot, tone("#ff9a5e", "#cc5a34", "#ffc090", shine=0.7)), (leaves, LEAF)]


def stool():
    legs = [(s * 30, t * 20) for s in (-1, 1) for t in (-1, 1)]

    def leg(p):
        d = None
        for x, y in legs:
            e = cone(p, (x * 1.15, y * 1.15, 0), (x, y, 42), 5.5, 6.5)
            d = e if d is None else np.minimum(d, e)
        return d

    return [(leg, WOOD), (lambda p: box(p, (0, 0, 46), (48, 34, 7), 6), tone("#e8b078", "#a86a3c", "#ffd29a", shine=0.7))]


def cat():
    """The cat that watches. Its head is a part of its own."""
    def body(p):
        return join(10, egg(p, (0, 0, 28), (33, 30, 30)), egg(p, (0, 4, 52), (23, 22, 22)))

    def paws(p):
        q = mx(p)
        return both(join(4, cone(q, (13, 20, 38), (13, 28, 7), 9, 8.5), egg(q, (13, 33, 6), (10, 12, 7))), egg(q, (32, 12, 12), (14, 22, 12)))

    def mat(p, n, c):
        bib = (np.abs(p[:, 0]) < 15) & (p[:, 1] > 14) & (p[:, 2] > 26)
        st = (np.abs((p[:, 2] / 11) % 2 - 1) < 0.35) & (np.abs(p[:, 0]) > 19)
        return patches(p, tone("#ffa552", "#d86c2a", "#ffc888", shine=0), (tone("#d9702c", "#b04e20", shine=0), st), (tone("#fff6e6", "#e2c4a4", shine=0), bib, 1))

    return [(body, mat), (paws, tone("#fff6e6", "#e2c4a4", shine=0))]


def cat_head():
    def head(p):
        q = mx(p)
        ears = np.maximum(cone(q, (19, -2, 20), (27, -4, 41), 12, 3), -100)
        return join(5, egg(p, (0, 0, 0), (36, 30, 28)), join(5, ears, egg(q, (9, 24, -10), (12, 10, 9))))

    def mat(p, n, c):
        q = np.abs(p[:, 0])
        st = (p[:, 2] > 12) & (np.abs(q - 9) < 2.6) | (p[:, 2] > 14) & (q < 2.4) | ((q > 25) & (np.abs(np.abs(p[:, 2] + 6) - 5) < 2) & (p[:, 1] > -8))
        mouth = ((q - 9) ** 2 + (p[:, 2] + 11) ** 2 < 150) & (p[:, 1] > 16)
        inear = (q > 17) & (q < 30) & (p[:, 2] > 24) & (p[:, 2] < 38) & (np.abs(q - 23.5) < (40 - p[:, 2]) * 0.34) & (n[:, 1] > 0.1)
        nose = ((q / 5) ** 2 + ((p[:, 2] + 3) / 3.4) ** 2 < 1) & (p[:, 1] > 20)
        return patches(p, tone("#ffa552", "#d86c2a", "#ffc888", shine=0), (tone("#d9702c", "#b04e20", shine=0), st), (tone("#fff6e6", "#e2c4a4", shine=0), mouth), (flat("#ff8fa4"), inear), (flat("#ff5a78"), nose, 1))

    return [(head, mat)]


# ------------------------------------------------------------------------------------------------ castle
def candelabra():
    def stand(p):
        q = mx(p)
        d = join(4, tube(p, (0, 0, 5), 26, 6, 4), egg(p, (0, 0, 14), (14, 14, 8)), cone(p, (0, 0, 10), (0, 0, 96), 6, 5), ball(p, (0, 0, 50), 9))
        arm = join(4, cone(q, (0, 0, 70), (24, 0, 62), 4.5, 4.5), cone(q, (24, 0, 62), (38, 0, 84), 4.5, 4.5))
        cups = both(egg(p, (0, 0, 104), (13, 13, 7)), egg(q, (38, 0, 90), (13, 13, 7)))
        return both(both(d, arm), cups)

    def wax(p):
        q = mx(p)
        return both(tube(p, (0, 0, 122), 8, 16, 3), tube(q, (38, 0, 106), 8, 15, 3))

    return [(stand, GOLD), (wax, MILK)]


def armour():
    def body(p):
        q = mx(p)
        legs = both(cone(q, (13, 0, 8), (14, 0, 46), 10, 11), egg(q, (13, 8, 7), (11, 17, 8)))
        chest = join(6, egg(p, (0, 0, 72), (28, 21, 26)), egg(p, (0, 0, 50), (21, 17, 12)))
        arms = join(3, cone(q, (32, 2, 82), (38, 6, 56), 9, 8), cone(q, (38, 6, 56), (30, 16, 46), 8, 8))
        return both(both(legs, chest), arms)

    def pads(p):
        return egg(mx(p), (30, 0, 88), (15, 14, 12))

    def helm(p):
        return egg(p, (0, 2, 120), (22, 22, 25))

    def hm(p, n, c):
        slit = (np.abs(p[:, 2] - 122) < 5) & (p[:, 1] > 2) & (np.abs(p[:, 0]) < 19)
        bars = (np.abs(np.abs(p[:, 0]) - 6) < 1.7) & (p[:, 2] < 112) & (p[:, 2] > 102) & (p[:, 1] > 0)
        return patches(p, STEEL, (flat("#241d38"), slit, 1), (flat("#4a5280"), bars))

    def plume(p):
        return join(7, cone(p, (0, 0, 142), (-8, -6, 160), 6, 11), cone(p, (-8, -6, 160), (-24, -14, 146), 11, 5))

    def spear(p):
        return cone(p, (46, 14, 0), (46, 14, 150), 3.4, 3.4)

    def tip(p):
        return egg(p, (46, 14, 162), (9, 4, 19))

    return [(body, STEEL), (pads, tone("#a4b4d8", "#66749e", "#e4ecfa")), (helm, hm), (plume, tone("#f0403c", "#a81c38", "#ff7a62", shine=0)), (spear, WOOD), (tip, STEEL)]


def chest():
    def low(p):
        return box(p, (0, 0, 22), (48, 30, 22), 5)

    def lid(p):
        q = spin(p - np.float32([0, -30, 44]), -0.95, 0)
        d = np.sqrt((q[:, 1] - 28) ** 2 + (q[:, 2] - 2) ** 2) - 29
        d = np.maximum(np.maximum(d, np.abs(q[:, 0]) - 48), 1 - q[:, 2])
        inn = np.maximum(np.maximum(np.sqrt((q[:, 1] - 28) ** 2 + (q[:, 2] - 2) ** 2) - 23, np.abs(q[:, 0]) - 42), -5 - q[:, 2])
        return np.maximum(d, -inn)

    def bands(p, n, c):
        b = (np.abs(np.abs(p[:, 0]) - 34) < 5) | (np.abs(p[:, 2] - 40) < 3.6)
        lock = (np.abs(p[:, 0]) < 9) & (np.abs(p[:, 2] - 31) < 10) & (p[:, 1] > 20)
        return patches(p, WOOD, (GOLD, b | lock, 1))

    gold = [((i * 37 % 78) - 39, (i * 23 % 40) - 20, 45 + (i * 7 % 9)) for i in range(26)]
    return [(low, bands), (lid, WOOD), (lambda p: join(3, some(lambda q: egg(q, (0, 0, 0), (9, 9, 4)), gold)(p), egg(p, (0, 0, 40), (42, 24, 12))), GOLD), (some(lambda q: ball(q, (0, 0, 0), 7.5), [(18, 14, 54), (-22, 10, 53), (0, 20, 52)]), tone("#ffffff", "#e0b8dc", shine=0.8))]


def goblet():
    def g(p):
        d = join(4, tube(p, (0, 0, 4), 19, 4, 3), cone(p, (0, 0, 6), (0, 0, 32), 6, 6))
        bowl = cut(2, egg(p, (0, 0, 52), (22, 22, 24)), egg(p, (0, 0, 68), (17, 17, 22)))
        return join(3, d, np.maximum(bowl, p[:, 2] - 62))

    return [(g, GOLD), (some(lambda q: ball(q, (0, 0, 0), 4.6), [(0, 20, 52), (14, 14, 52), (-14, 14, 52)]), tone("#f0346a", "#a8184c", "#ff9ab8", shine=0))]


def barrel():
    def b(p):
        r = 32 - ((p[:, 2] - 36) / 36) ** 2 * 7
        return np.maximum(np.sqrt(p[:, 0] ** 2 + p[:, 1] ** 2) - r, np.abs(p[:, 2] - 36) - 36) * 0.9

    def mat(p, n, c):
        a = np.arctan2(p[:, 1], p[:, 0])
        line = np.abs(np.sin(a * 8)) < 0.09
        hoop = (np.abs(p[:, 2] - 14) < 4) | (np.abs(p[:, 2] - 58) < 4)
        return patches(p, WOOD, (flat("#7a4528"), line | (p[:, 2] > 71)), (tone("#7d8cb6", "#566292", "#a9b7d6", shine=0), hoop, 1))

    return [(b, mat)]


def owl():
    def body(p):
        q = mx(p)
        ears = cone(q, (14, 0, 68), (22, -2, 84), 9, 2.5)
        return join(7, egg(p, (0, 0, 28), (29, 25, 32)), join(5, egg(p, (0, 2, 58), (28, 24, 21)), ears))

    def wings(p):
        return egg(mx(p), (27, -2, 30), (8, 17, 24), 0.18)

    def mat(p, n, c):
        face = ((np.abs(p[:, 0]) - 11.5) ** 2 + (p[:, 2] - 59) ** 2 < 190) & (p[:, 1] > 0)
        belly = (p[:, 0] / 19) ** 2 + ((p[:, 2] - 24) / 24) ** 2 < 1
        v = belly & (p[:, 1] > 0) & (np.abs((p[:, 2] / 6.5 + np.abs((p[:, 0] / 8) % 2 - 1)) % 2 - 1) < 0.35)
        return patches(p, tone("#a9764e", "#734430", "#cc9a6c", shine=0), (tone("#ffe9c4", "#d8b184", shine=0), (belly & (p[:, 1] > 0)) | face), (flat("#c98d5a"), v))

    def feet(p):
        return egg(mx(p), (11, 18, 3), (9, 11, 5))

    return [(body, mat), (wings, tone("#8a5a3c", "#5c3426", shine=0)), (lambda p: egg(p, (0, 25, 53), (5, 7, 7)), ORANGE["beak"]), (feet, ORANGE["beak"])]


def banner():
    def cloth(p):
        y = p[:, 1] - 3 * np.sin(p[:, 0] * 0.14)
        low = 40 + 13 * np.abs((p[:, 0] / 28) % 1 - 0.5) * 2
        return np.maximum(np.maximum(np.abs(y) - 2, np.abs(p[:, 0]) - 28), np.maximum(p[:, 2] - 134, low - p[:, 2])) * 0.65

    def mat(p, n, c):
        rim = (np.abs(p[:, 0]) > 23)
        crown = (np.abs(p[:, 0]) < 14) & (p[:, 2] > 88) & (p[:, 2] < 98 + 9 * np.abs((p[:, 0] / 14 + 0.5) % 1 - 0.5) * 2)
        return patches(p, tone("#c0305a", "#84183e", "#e0507a", shine=0), (tone("#ffcf2e", "#d98f12", shine=0), rim | crown))

    return [(cloth, mat), (lambda p: both(cone(p, (0, -6, 0), (0, -6, 146), 4, 3.6), both(cone(p, (-34, -4, 136), (34, -4, 136), 3.6, 3.6), tube(p, (0, -6, 4), 20, 5, 3))), GOLD), (lambda p: ball(p, (0, -6, 150), 7), GOLD)]


# ------------------------------------------------------------------------------------------------ garden
def gnome():
    def hat(p):
        return join(6, cone(p, (0, -14, 82), (-5, -26, 124), 20, 4), tube(p, (0, -12, 80), 23, 4, 3))

    def beard(p):
        return join(8, egg(p, (0, 16, 42), (23, 13, 15)), cone(p, (0, 19, 38), (0, 21, 22), 13, 4))

    def body(p):
        q = mx(p)
        return join(5, egg(p, (0, 0, 34), (27, 23, 27)), cone(q, (24, 2, 46), (31, 13, 32), 9, 8))

    def boots(p):
        return egg(mx(p), (13, 9, 7), (12, 18, 9))

    def mat(p, n, c):
        return patches(p, tone("#4a8af0", "#2a56b8", "#84b4ff", shine=0), (tone("#6e3d20", "#4a2614", shine=0), np.abs(p[:, 2] - 26) < 4, 1))

    return [(body, mat), (boots, tone("#7a4a2c", "#4e2c1c", shine=0)), (lambda p: egg(p, (0, 5, 62), (25, 22, 21)), tone("#ffcfa4", "#e89a70", shine=0)), (hat, tone("#f0403c", "#a81c38", "#ff7a62")), (beard, WHITE), (lambda p: egg(p, (0, 28, 58), (8, 7, 6.5)), tone("#ffa88a", "#e07858", shine=0)), (lambda p: ball(mx(p), (32, 14, 28), 7.5), tone("#ffcfa4", "#e89a70", shine=0))]


def mushroom():
    def one(x, y, k, lean):
        def dots(p, n, c):
            q = p
            m = np.zeros(len(p), bool)
            for a, z, r in ((0.3, 58, 6), (1.5, 54, 8), (2.7, 58, 6), (0.9, 68, 5), (2.1, 69, 6), (-1, 62, 6), (-2.4, 60, 6)):
                rr = 36 * np.sqrt(max(0.05, 1 - ((z - 46) / 27) ** 2))
                m |= ((q - np.float32([rr * np.cos(a), rr * np.sin(a), z])) ** 2).sum(1) < r * r * 1.6
            return patches(p, tone("#f0403c", "#b01f3a", "#ff7a62"), (flat("#fff6e6"), m))

        return put([(lambda p: join(4, cone(p, (0, 0, 0), (0, 0, 44), 14, 10), egg(p, (0, 0, 4), (18, 18, 7))), MILK), (lambda p: np.maximum(egg(p, (0, 0, 44), (38, 38, 29)), 40 - p[:, 2]), dots)], x=x, y=y, k=k, lean=lean)

    return one(0, 0, 1.0, 0.05) + one(38, 18, 0.6, 0.2) + one(-34, 14, 0.5, -0.2)


def flowers(cols):
    """A bush with flowers."""
    def bush(p):
        d = join(9, egg(p, (0, 0, 12), (44, 30, 22)), egg(p, (-24, 6, 10), (26, 24, 17)), egg(p, (26, 4, 10), (26, 24, 17)))
        a = np.arctan2(p[:, 1], p[:, 0])
        return (d + 1.8 * np.sin(p[:, 0] * 0.42) * np.sin(p[:, 2] * 0.42 + p[:, 1] * 0.3)) * 0.8

    out = [(bush, LEAF)]
    for i, (x, y, z, k) in enumerate(((-34, 12, 26, 1.0), (0, 14, 33, 1.15), (34, 12, 25, 1.0), (-14, 26, 15, 0.85), (18, 27, 13, 0.85))):
        out += flower(cols[i % len(cols)], x, y, z, k)
    return out


def stones():
    def s(p):
        return both(both(egg(p, (0, 0, 14), (42, 30, 19)), egg(p, (38, 14, 9), (22, 17, 13))), egg(p, (-34, 16, 7), (17, 14, 10)))

    def mat(p, n, c):
        moss = (p[:, 2] > 25 + 3 * np.sin(p[:, 0] * 0.3)) & (p[:, 0] < 22)
        return patches(p, STONE, (LEAF, moss))

    return [(s, mat)]


def hedgehog():
    def back(p):
        a = np.arctan2(p[:, 2] - 14, p[:, 0])
        b = np.arctan2(p[:, 1], np.sqrt(p[:, 0] ** 2 + (p[:, 2] - 14) ** 2))
        d = egg(p, (0, -8, 20), (37, 32, 29))
        return (d + 3.2 * np.cos(a * 13) * np.cos(b * 9)) * 0.62

    def face(p):
        return join(6, egg(p, (0, 14, 16), (25, 22, 17)), cone(p, (0, 30, 15), (0, 43, 15), 11, 6))

    return [(back, tone("#8a6048", "#573628", "#b08664", shine=0)), (face, lambda p, n, c: patches(p, tone("#ffd9ac", "#dda072", "#fff0d4", shine=0), (flat("#ff9a8a"), (np.abs(p[:, 0]) - 16) ** 2 + (p[:, 2] - 10) ** 2 < 24))), (lambda p: ball(p, (0, 48, 17), 5.6), flat("#2a1a20")), (lambda p: ball(mx(p), (21, 6, 34), 8), tone("#ffd9ac", "#dda072", shine=0)), (lambda p: egg(mx(p), (15, 26, 3), (8, 11, 5)), tone("#ffd9ac", "#dda072", shine=0))]


def snail():
    def shell(p):
        return tube(p, (6, 0, 34), 30, 12, 11, 1)

    def mat(p, n, c):
        x, z = p[:, 0] - 6, p[:, 2] - 34
        a, r = np.arctan2(z, x), np.sqrt(x * x + z * z)
        sp = np.abs(((r / 10 - a / (2 * np.pi)) % 1) - 0.5) > 0.36
        return patches(p, tone("#ff9ac0", "#d45890", "#ffc8de"), (tone("#c23a7a", "#902458", shine=0), sp & (np.abs(p[:, 1]) > 6)))

    def body(p):
        foot = join(6, egg(p, (0, 0, 6), (44, 13, 9)), cone(p, (-32, 0, 10), (-42, 0, 32), 11, 12))
        q = p.copy()
        q[:, 1] = np.abs(q[:, 1])
        return join(3, foot, cone(q, (-42, 6, 40), (-49, 9, 56), 3.4, 3))

    return [(body, tone("#ffe08a", "#dda640", "#fff2c0", shine=0)), (shell, mat), (lambda p: ball(p * np.float32([1, 0, 1]) + np.float32([0, 1, 0]) * np.abs(p), (-49, 9, 59), 6.4), WHITE)]


def sunflower():
    def stem(p):
        return both(cone(p, (0, 0, 0), (3, 0, 96), 4.5, 4), both(egg(spin(p - np.float32([18, 0, 40]), -0.5, 1), (0, 0, 0), (18, 9, 3)), egg(spin(p - np.float32([-16, 0, 56]), 0.5, 1), (0, 0, 0), (17, 9, 3))))

    def petals(p):
        q = p - np.float32([3, 6, 108])
        q = spin(q, 0.35, 0)
        a = np.arctan2(q[:, 2], q[:, 0])
        s = 2 * np.pi / 12
        b = np.round(a / s) * s
        c, n = np.cos(b), np.sin(b)
        w = np.stack([q[:, 0] * c + q[:, 2] * n, q[:, 1], -q[:, 0] * n + q[:, 2] * c], 1).astype(np.float32)
        return egg(w, (24, 0, 0), (15, 3.4, 6.6)) * 0.85

    def mid(p):
        q = spin(p - np.float32([3, 6, 108]), 0.35, 0)
        return egg(q, (0, 2, 0), (17, 6, 17))

    def mm(p, n, c):
        q = spin(p - np.float32([3, 6, 108]), 0.35, 0)
        e = (np.abs(q[:, 0]) - 6) ** 2 + (q[:, 2] - 3) ** 2 < 7
        s = (np.abs(np.sqrt(q[:, 0] ** 2 + (q[:, 2] - 0) ** 2) - 8.4) < 1.2) & (q[:, 2] < -3)
        return patches(p, tone("#a8683a", "#6e3d20", "#c4844e", shine=0), (flat("#2a1a20"), e | s))

    return [(stem, LEAF), (petals, tone("#ffd21c", "#f0960a", "#ffee7a", shine=0)), (mid, mm)]


# ------------------------------------------------------------------------------------------------ spa
def palm():
    def pot(p):
        return join(2, tube(p, (0, 0, 24), 27, 24, 6), tube(p, (0, 0, 46), 30, 5, 3))

    def trunk(p):
        return cone(p, (0, 0, 44), (8, 0, 118), 9, 7) + 1.2 * np.sin(p[:, 2] * 0.55)

    def leaves(p):
        d = None
        for a, up in ((0.1, 0.25), (0.95, 0.35), (1.8, 0.2), (2.6, 0.35), (3.5, 0.3), (4.4, 0.4), (5.3, 0.35)):
            q = spin(p - np.float32([8, 0, 120]), -a, 2)
            x = q[:, 0]
            z = q[:, 2] - x * np.tan(up + 0.35) + 0.017 * x * x
            wide = 13 * np.maximum(0, np.sin(np.clip(x / 66, 0, 1) * np.pi)) ** 0.7 + 0.5
            wide = wide - 2.6 * np.abs((x / 11) % 1 - 0.5)
            e = np.maximum(np.maximum(np.abs(q[:, 1]) - wide, np.abs(z + np.abs(q[:, 1]) * 0.35) - 2.4), np.maximum(-x, x - 66)) * 0.5
            d = e if d is None else np.minimum(d, e)
        return d

    return [(pot, lambda p, n, c: patches(p, WHITE, (tone("#4cc8c0", "#1f8c98", shine=0), np.abs(p[:, 2] - 24) < 7, 1))), (trunk, WOOD), (leaves, LEAF)]


def flamingo():
    def body(p):
        return join(7, egg(p, (2, 0, 74), (33, 21, 21)), join(6, cone(p, (-24, 0, 82), (-40, 0, 100), 10, 8), cone(p, (-40, 0, 100), (-26, 0, 124), 8, 7.5), cone(p, (-26, 0, 124), (-34, 0, 138), 7.5, 12), ball(p, (-36, 0, 140), 14)))

    def legs(p):
        return both(both(cone(p, (2, 2, 56), (2, 2, 4), 3.4, 3), egg(p, (-3, 4, 3), (11, 7, 3.4))), both(cone(p, (8, -4, 56), (24, -2, 36), 3.4, 3), cone(p, (24, -2, 36), (6, -2, 30), 3, 3)))

    def wing(p):
        q = p.copy()
        q[:, 1] = np.abs(q[:, 1])
        return join(7, egg(q, (6, 19, 78), (22, 7, 13), 0.15), cone(q, (20, 18, 74), (40, 14, 68), 7, 3))

    def bill(p):
        return join(3, cone(p, (-46, 0, 138), (-58, 0, 132), 8, 7), cone(p, (-58, 0, 132), (-60, 0, 121), 7, 3))

    pink = tone("#ff7fae", "#d9447e", "#ffb4d0", deep="#a82e64", shine=0.7)
    return [(body, pink), (legs, tone("#ff6a96", "#c93a6c", shine=0)), (wing, tone("#ff9ec4", "#e0588e", "#ffd0e2", shine=0)), (bill, lambda p, n, c: patches(p, MILK, (flat("#2a1a20"), p[:, 0] < -57 + (p[:, 2] - 128) * 0.2, 1)))]


def sloth():
    """A sloth in a deck chair with cucumber on its eyes."""
    def chair(p):
        q = mx(p)
        frame = both(cone(q, (46, 40, 14), (46, -44, 78), 5, 5), cone(q, (46, 46, 2), (46, 46, 34), 5, 5))
        return both(both(frame, cone(q, (46, -30, 0), (46, -26, 62), 5, 5)), both(cone(p, (-46, 46, 32), (46, 46, 32), 5, 5), cone(p, (-46, -46, 80), (46, -46, 80), 5, 5)))

    def cloth(p):
        z = 14 + (40 - p[:, 1]) * 0.74 - 9 * np.cos(np.clip(p[:, 1] / 44, -1, 1) * 1.57)
        return np.maximum(np.maximum(np.abs(p[:, 0]) - 42, np.abs(p[:, 2] - z) - 3.5), np.abs(p[:, 1]) - 46) * 0.6

    def cm(p, n, c):
        return patches(p, tone("#fff3dc", "#dcc09c", shine=0), (tone("#4cc8c0", "#1f8c98", shine=0), np.abs((p[:, 0] / 14) % 2 - 1) < 0.5))

    def body(p):
        q = mx(p)
        t = egg(spin(p - np.float32([0, 2, 46]), -0.6, 0), (0, 0, 0), (27, 20, 32))
        arms = both(cone(p, (24, -4, 58), (48, 14, 46), 9, 8), cone(p, (-24, -4, 58), (-20, 24, 48), 9, 8))
        legs = cone(q, (13, 18, 32), (17, 46, 36), 10, 9)
        return join(5, t, join(4, arms, legs))

    def head(p):
        return egg(p, (0, -18, 80), (28, 23, 23))

    def hm(p, n, c):
        x, z = p[:, 0], p[:, 2] - 80
        face = (x / 23) ** 2 + ((z + 1) / 16) ** 2 < 1
        mask = ((np.abs(x) - 11) / 9) ** 2 + ((z - 1 + np.abs(x) * 0.25 - 3) / 7) ** 2 < 1
        front = p[:, 1] > -20
        smile = (np.abs(np.sqrt(x * x + (z + 3) ** 2) - 8.5) < 1.3) & (z < -7)
        return patches(p, tone("#b08a66", "#7a5640", "#d0ac84", shine=0), (tone("#ffe9c8", "#dcb48c", shine=0), face & front), (flat("#7a5640"), mask & front), (flat("#3a2420"), smile & front))

    def cucumber(p):
        q = mx(p) - np.float32([11, 3.5, 86])
        q = spin(q, 0.5, 0)
        return tube(q, (0, 0, 0), 8.4, 2.4, 1.2, 1)

    def cu(p, n, c):
        q = mx(p) - np.float32([11, 3.5, 86])
        q = spin(q, 0.5, 0)
        r = np.sqrt(q[:, 0] ** 2 + q[:, 2] ** 2)
        a = np.arctan2(q[:, 2], q[:, 0])
        return patches(p, tone("#c8f08a", "#90c85a", shine=0), (flat("#4aa84a"), r > 6.7), (flat("#eaffc0"), (np.abs(r - 3.6) < 1.1) & (np.sin(a * 5) > 0)))

    fur = tone("#b08a66", "#7a5640", "#d0ac84", shine=0)
    return [(chair, WOOD), (cloth, cm), (body, fur), (head, hm), (cucumber, cu), (lambda p: egg(p, (0, 6, 78), (5, 4, 4)), flat("#3a2420"))]


def hot_stones():
    return [(lambda p: egg(p, (0, 0, 11), (40, 32, 12)), tone("#6d6890", "#454068", "#9a94bc")), (lambda p: egg(p, (3, 0, 31), (30, 25, 10)), tone("#8f8ab0", "#5f5a86", "#bcb6d4")), (lambda p: egg(p, (-2, 0, 48), (21, 18, 8.5)), tone("#6d6890", "#454068", "#9a94bc"))] + flower(tone("#ffffff", "#e8b8d8", shine=0), -2, 2, 58, 0.95, 5)


def rolls():
    out = []
    for i, (x, z, base, shade) in enumerate(((-26, 17, "#ffffff", "#c6d0ea"), (26, 17, "#7ff0cf", "#35b39c"), (0, 46, "#ff9ec4", "#d85c94"))):
        def mat(p, n, c, x=x, z=z, base=base, shade=shade):
            u, v = p[:, 0] - x, p[:, 2] - z
            a, r = np.arctan2(v, u), np.sqrt(u * u + v * v)
            sp = (np.abs(((r / 6 - a / (2 * np.pi)) % 1) - 0.5) > 0.36) & (p[:, 1] > 40) & (r < 14)
            return patches(p, tone(base, shade, shine=0), (flat(shade), sp))

        out.append((lambda p, x=x, z=z: tube(p, (x, 0, z), 17, 44, 5, 1), mat))
    return out


def drink():
    def glass(p):
        r = 16 + p[:, 2] * 0.14
        return np.maximum(np.sqrt(p[:, 0] ** 2 + p[:, 1] ** 2) - r, np.abs(p[:, 2] - 28) - 28)

    def mat(p, n, c):
        return patches(p, tone("#ffb02e", "#ee7a2a", "#ffd878"), (tone("#ff6a6a", "#d23c5c"), p[:, 2] < 22), (tone("#e8f8ff", "#a8d4ee", shine=0), p[:, 2] > 49))

    def umbrella(p):
        q = spin(p - np.float32([-14, 4, 86]), -0.4, 1)
        r = np.sqrt(q[:, 0] ** 2 + q[:, 1] ** 2)
        return np.maximum(np.abs(q[:, 2] + r * 0.45) - 2, r - 27) * 0.8

    def um(p, n, c):
        q = spin(p - np.float32([-14, 4, 86]), -0.4, 1)
        k = np.floor(np.arctan2(q[:, 1], q[:, 0]) / (np.pi / 4)) % 2 == 0
        return patches(p, tone("#ff5a8a", "#c82c64", shine=0), (tone("#fff3dc", "#dcc09c", shine=0), k))

    return [(glass, mat), (umbrella, um), (lambda p: cone(p, (-14, 4, 88), (-2, 2, 50), 2, 2), WOOD), (lambda p: cone(p, (8, 0, 40), (20, 0, 84), 3, 3), tone("#ffffff", "#c6d0ea", shine=0)), (lambda p: tube(p, (17, 6, 55), 11, 3, 1.5, 1), tone("#ffe14a", "#e8a81c", shine=0))]


def column():
    def shaft(p):
        a = np.arctan2(p[:, 1], p[:, 0])
        return np.maximum(np.sqrt(p[:, 0] ** 2 + p[:, 1] ** 2) - 24 + 1.8 * np.abs(np.sin(a * 6)), np.abs(p[:, 2] - 62) - 56) * 0.85

    def ends(p):
        return both(box(p, (0, 0, 7), (36, 36, 7), 3), both(tube(p, (0, 0, 17), 30, 5, 4), both(tube(p, (0, 0, 118), 30, 6, 4), box(p, (0, 0, 130), (37, 37, 7), 3))))

    m = tone("#fff4f2", "#dcb8ca", "#ffffff", shine=0)
    return [(shaft, m), (ends, m)] + put(flowers([tone("#ff9ec4", "#e0588e", shine=0), tone("#ffffff", "#e0c0dc", shine=0)]), z=136, k=0.8)


# Name, form, room around it: left, top, width and height in units.
PROPS = {
    "sponge": (sponge, (-105, -125, 210, 185)),
    "lily0": (lambda: lily(False), (-72, -70, 144, 130)), "lily1": (lambda: lily(True), (-72, -70, 144, 130)),
    "candle": (candle_float, (-50, -60, 100, 100)), "ring": (swim_ring, (-62, -60, 124, 115)), "plug": (plug, (-40, -50, 140, 85)),
    "tap_home": (tap_home, (-115, -110, 145, 170)), "tap_lion": (tap_lion, (-80, -130, 130, 175)), "tap_hose": (tap_hose, (-150, -120, 190, 165)),
    "bottle_pink": (bottle_pink, (-45, -110, 90, 145)), "bottle_pump": (bottle_pump, (-50, -105, 100, 135)), "bottle_duck": (bottle_duck, (-50, -95, 100, 125)),
    "cup": (cup, (-55, -115, 110, 145)), "soap": (soap_dish, (-62, -65, 124, 100)), "towels": (towels, (-75, -100, 150, 140)), "slippers": (slippers, (-65, -65, 130, 110)),
    "brush": (bath_brush, (-85, -45, 190, 85)), "plant": (plant, (-80, -135, 160, 170)), "stool": (stool, (-65, -75, 130, 115)), "cat": (cat, (-55, -75, 110, 115)), "cat_head": (cat_head, (-55, -60, 110, 105)),
    "candelabra": (candelabra, (-65, -120, 130, 155)), "armour": (armour, (-70, -150, 150, 185)), "chest": (chest, (-70, -110, 140, 150)), "goblet": (goblet, (-40, -70, 80, 100)), "barrel": (barrel, (-50, -85, 100, 120)), "owl": (owl, (-50, -85, 100, 120)), "banner": (banner, (-55, -130, 110, 160)),
    "gnome": (gnome, (-55, -122, 110, 157)), "mushroom": (mushroom, (-75, -80, 150, 120)), "flowers0": (lambda: flowers([tone("#ff6f9c", "#cc3a74", shine=0), tone("#ffffff", "#d8c0e0", shine=0)]), (-70, -55, 140, 100)),
    "flowers1": (lambda: flowers([tone("#a874f4", "#6d3cc0", shine=0), tone("#ffb02e", "#dd7a10", shine=0)]), (-70, -55, 140, 100)), "stones": (stones, (-70, -50, 140, 90)), "hedgehog": (hedgehog, (-55, -70, 110, 125)), "snail": (snail, (-70, -70, 130, 95)), "sunflower": (sunflower, (-55, -125, 115, 145)),
    "palm": (palm, (-95, -165, 200, 215)), "flamingo": (flamingo, (-85, -125, 150, 150)), "sloth": (sloth, (-75, -105, 150, 160)), "hot_stones": (hot_stones, (-55, -75, 110, 110)), "rolls": (rolls, (-60, -90, 120, 135)), "drink": (drink, (-55, -100, 110, 130)), "column": (column, (-70, -165, 140, 205)),
}
for _i, _c in enumerate(BOMBS):
    PROPS[f"bomb{_i}"] = ((lambda c=_c: bomb(c)), (-40, -45, 80, 85))
