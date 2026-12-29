"""The four bosses as solid forms. x is forward, y is the right side, and z is up, as for all ships."""
import numpy as np

from toon import ball, box, both, cone, cut, egg, join, ring, spin, tube
from toys import GOLD, SKINS, beak, duck, flat, patches, sym, tone, hat_captain, worn


def put(groups, x=0.0, y=0.0, z=0.0, k=1.0, turn=0.0):
    o = np.float32([x, y, z])

    def back(p):
        q = p - o
        return (spin(q, -turn, 2) if turn else q) / k

    return [((lambda p, f=f: f(back(p)) * k), (lambda p, n, c, m=m: m(back(p), n, c)) if callable(m) else m) for f, m in groups]


RED = tone("#f5533d", "#b32638", "#ff8a62", deep="#7c1636")
CREAM = tone("#ffe9c4", "#dcb184", "#fff6e2", shine=0)


# ------------------------------------------------------------------------------------------------ the wind-up crab
def crab():
    def shell(p):
        top = egg(p, (-6, 0, 52), (58, 92, 50))
        q = sym(p)
        knobs = ball(q, (18, 66, 78), 13)
        for x, y, z, r in ((-14, 78, 74, 12), (-40, 62, 74, 12), (32, 40, 92, 12), (30, 12, 98, 11)):
            knobs = np.minimum(knobs, ball(q, (x, y, z), r))
        return join(7, top, knobs)

    def mat(p, n, c):
        belly = (p[:, 2] < 40) & (p[:, 0] > 14)
        q = sym(p)
        spots = np.zeros(len(p), bool)
        for x, y, z, r in ((-26, 30, 98, 12), (-6, 54, 92, 8), (-36, 6, 100, 8)):
            spots |= ((q - np.float32([x, y, z])) ** 2).sum(1) < r * r
        cheek = ((q - np.float32([42, 52, 50])) ** 2).sum(1) < 150
        return patches(p, RED, (CREAM, belly, 1), (flat("#ffb05a"), spots), (flat("#ff9a8a"), cheek & ~belly))

    def legs(p):
        q = sym(p)
        d = None
        for x, r in ((22, 0.2), (-6, 0.0), (-34, -0.25)):
            a = join(5, cone(q, (x, 70, 40), (x + 34 * r, 116, 48), 12, 10), cone(q, (x + 34 * r, 116, 48), (x + 70 * r, 134, 0), 10, 5))
            d = a if d is None else np.minimum(d, a)
        return d

    def stalks(p):
        return cone(sym(p), (34, 24, 84), (40, 27, 122), 8, 9)

    def seam(p):
        return tube(p, (-58, 0, 62), 12, 12, 3, 0)

    return [(shell, mat), (legs, tone("#f5533d", "#b32638", "#ff8a62", shine=0.6)), (stalks, RED), (seam, GOLD)]


def crab_key():
    """The key turns, so there is one picture for each eighth of a half turn."""
    def make(a):
        def key(p):
            q = spin(p - np.float32([-84, 0, 62]), a, 0)
            y = np.abs(q[:, 1])
            w = np.stack([q[:, 0], y, q[:, 2]], 1).astype(np.float32)
            wing = np.maximum(cut(2, egg(w, (0, 24, 0), (6, 21, 19)), egg(w, (0, 25, 0), (12, 9, 8))), np.abs(q[:, 0]) - 5)
            return both(wing, cone(q, (0, 0, 0), (26, 0, 0), 7, 7))

        return [(key, GOLD)]

    return make


def crab_claw(open_):
    """The right claw, seen alone. (0, 0, 0) is where the arm holds it, and it points forward."""
    def big(p):
        a = join(10, egg(p, (34, 6, 6), (42, 27, 26)), cone(p, (56, 16, 8), (102, 8, 10), 21, 6))
        q = spin(p - np.float32([36, -6, 6]), open_, 2)
        b = join(6, cone(q, (0, -8, 0), (30, -20, 2), 14, 12), cone(q, (30, -20, 2), (62, -6, 4), 12, 5))
        teeth = None
        for x, y in ((62, -2), (76, -2), (89, 0)):
            t = ball(p, (x, y, 14), 6)
            teeth = t if teeth is None else np.minimum(teeth, t)
        return a, b, teeth

    return [(lambda p: big(p)[0], RED), (lambda p: big(p)[1], RED), (lambda p: big(p)[2], CREAM)]


# ------------------------------------------------------------------------------------------------ the toothbrush ship
def brush_ship():
    def hull(p):
        body = join(16, cone(p, (-140, 0, 26), (-10, 0, 22), 20, 27), egg(p, (-40, 0, 22), (76, 42, 26)))
        return join(12, body, cone(p, (0, 0, 24), (150, 0, 30), 24, 17))

    def deck(p):
        return box(p, (-52, 0, 48), (42, 30, 7), 6)

    def mat(p, n, c):
        side = np.abs(p[:, 2] - 20) < 6
        grip = (p[:, 0] < -90) & (np.abs((p[:, 0] / 13) % 2 - 1) < 0.5)
        return patches(p, tone("#3fc6e8", "#1c80b8", "#9aeeff", deep="#145a90"), (tone("#ffffff", "#c6d8ee"), side & (p[:, 0] < 60), 1), (tone("#ff5a7a", "#c02c5c", shine=0), grip & ~side))

    def bristles(p):
        q = p - np.float32([112, 0, 62])
        d = box(q, (0, 0, 0), (46, 20, 24), 6)
        g = 1.8 * np.sin(q[:, 0] * 0.55) * np.sin(q[:, 1] * 0.55)
        return (d + g) * 0.75

    def bm(p, n, c):
        x = p[:, 0] - 112
        return patches(p, tone("#ffffff", "#c6d8ee", shine=0), (tone("#6fdcff", "#3398d8", shine=0), np.abs(x) < 15), (tone("#ff8fb4", "#d24a80", shine=0), np.abs(x) > 35))

    def paste(p):
        d = join(8, egg(p, (92, 0, 92), (22, 17, 13)), egg(p, (120, 0, 94), (22, 16, 13)), cone(p, (138, 0, 94), (150, 0, 106), 12, 4))
        return d + 1.4 * np.sin(p[:, 0] * 0.22 + p[:, 1] * 0.2)

    def pm(p, n, c):
        s = np.sin(p[:, 0] * 0.22 + p[:, 1] * 0.34)
        return patches(p, tone("#ffffff", "#b8dcee", "#ffffff"), (tone("#4fe0c0", "#22a898", shine=0), s > 0.55), (tone("#ff6a8a", "#cc3a68", shine=0), s < -0.62))

    def guns(p):
        d = None
        for x in (-78, -44, -10):
            e = join(2, cone(sym(p), (x, 26, 38), (x, 52, 42), 9, 10), ring(sym(p), (x, 52, 42), 8, 4, 1))
            d = e if d is None else np.minimum(d, e)
        return d

    def mast(p):
        return both(cone(p, (-26, 0, 50), (-26, 0, 176), 5, 4), cone(p, (-24, -50, 158), (-24, 50, 158), 4, 4))

    def sail_(p):
        y, z = p[:, 1], p[:, 2] - 118
        bow = -26 + 22 * (1 - (y / 56) ** 2) * (1 - (z / 56) ** 2) + 4
        return np.maximum(np.abs(p[:, 0] - bow) - 2.4, np.maximum(np.abs(y) - 48 - 3 * np.cos(z / 14), np.abs(z) - 37)) * 0.6

    def sm(p, n, c):
        y, z = p[:, 1], p[:, 2] - 116
        tooth = ((np.abs(y) / 20) ** 2 + ((z - 4) / 15) ** 2 < 1) | ((np.abs(np.abs(y) - 10) < 8 + (z + 18) * 0.12) & (z < 6) & (z > -21))
        eyes = (np.abs(y) - 7) ** 2 + (z - 5) ** 2 < 12
        mouth = (np.abs(np.sqrt(y * y + (z + 1) ** 2) - 8) < 1.5) & (z < -3)
        return patches(p, tone("#26356e", "#182250", shine=0), (tone("#ffffff", "#c6d8ee", shine=0), tooth & ~eyes & ~mouth, 1))

    d = SKINS["gunner"]

    def fix(groups):
        return [(f, d[m] if isinstance(m, str) else (lambda p, n, c, m=m: m(p, n, d)) if callable(m) else m) for f, m in groups]

    captain = put(fix(duck()) + fix(beak(0.25)) + worn(hat_captain(), 0.46, 0.84), x=-88, z=40, k=0.62)
    wood = tone("#d79a5e", "#9a5c34", "#f2c088", shine=0)
    return [(hull, mat), (deck, wood), (bristles, bm), (paste, pm), (guns, tone("#4a4668", "#2c2848", "#7a74a0", shine=0)), (mast, wood), (sail_, sm)] + captain


# ------------------------------------------------------------------------------------------------ the hippo
HIPPO = tone("#b48ce0", "#7c55b4", "#d4b4f4", deep="#583688")


def hippo(open_):
    def body(p):
        return egg(p, (-46, 0, 26), (84, 82, 62))

    def skull(p):
        q = sym(p)
        brow = join(14, egg(p, (30, 0, 66), (46, 52, 40)), ball(q, (22, 34, 104), 15))
        s = spin(p - np.float32([34, 0, 58]), -0.62 * open_, 1)
        snout = egg(s, (46, 0, 6), (44, 60, 27 - 3 * open_))
        q2 = sym(s)
        nose = ball(q2, (72, 26, 26), 13)
        return join(12, brow, join(8, snout, nose))

    def mat(p, n, c):
        s = spin(p - np.float32([34, 0, 58]), -0.62 * open_, 1)
        q = sym(s)
        hole = ((q - np.float32([79, 27, 36])) ** 2).sum(1) < 66
        cheek = ((sym(p) - np.float32([48, 55, 76])) ** 2).sum(1) < 190
        inside = open_ > 0 and ((s[:, 2] < -3) & (s[:, 0] > 2) & ((s[:, 0] - 40) ** 2 / 1500 + s[:, 1] ** 2 / 2500 < 1))
        more = [(flat("#5a3080"), hole), (flat("#ff9ac0"), cheek)]
        if open_ > 0:
            more.append((tone("#ff7f9e", "#c9406e", shine=0), inside, 1))
        return patches(p, HIPPO, *more)

    def jaw(p):
        s = spin(p - np.float32([30, 0, 42]), 0.34 * open_, 1)
        d = egg(s, (44, 0, -6), (42, 52, 21))
        if open_ > 0:
            d = cut(4, d, egg(s, (44, 0, 12), (34, 43, 16)))
        return d

    def jm(p, n, c):
        s = spin(p - np.float32([30, 0, 42]), 0.34 * open_, 1)
        inside = (s[:, 2] > -8) & ((s[:, 0] - 44) ** 2 / 34 ** 2 + s[:, 1] ** 2 / 43 ** 2 < 1.02)
        return patches(p, HIPPO, (tone("#ff7f9e", "#c9406e", shine=0), inside & (open_ > 0), 1))

    def teeth(p):
        s = spin(p - np.float32([30, 0, 42]), 0.34 * open_, 1)
        q = sym(s)
        up = sym(spin(p - np.float32([34, 0, 58]), -0.62 * open_, 1))
        return both(cone(q, (74, 20, 2), (76, 21, 17), 8, 6.5), cone(up, (74, 14, -10), (75, 14, -20), 7, 6))

    def ears(p):
        q = sym(p)
        return egg(spin(q - np.float32([-2, 42, 106]), -0.5, 0), (0, 0, 8), (6, 11, 15))

    def cap(p):
        q = p - np.float32([4, 0, 118])
        return both(egg(q, (0, 0, 6), (30, 32, 19)), ring(q, (0, 0, 0), 28, 5))

    def cm(p, n, c):
        a = np.arctan2(p[:, 1], p[:, 0] - 4)
        z = p[:, 2] - 118
        dots = (np.sin(a * 5 + np.floor(z / 9) * 1.57) > 0.55) & (np.abs((z / 9) % 1 - 0.5) < 0.32) & (z > 4)
        return patches(p, tone("#ffd23b", "#e08f18", "#fff08a"), (flat("#ffffff"), dots), (tone("#ffffff", "#c6d0ea", shine=0), z < 4.5, 1))

    def tongue(p):
        s = spin(p - np.float32([30, 0, 42]), 0.34 * open_, 1)
        return egg(s, (44, 0, 0), (28, 24, 7))

    out = [(body, HIPPO), (skull, mat), (jaw, jm), (teeth, CREAM), (ears, HIPPO), (cap, cm)]
    if open_ > 0:
        out.append((tongue, tone("#ff5a86", "#c42c5c", "#ff8aa8", shine=0.7)))
    return out


HIPPO_EYE = (28.0, 35.0, 106.0)

# ------------------------------------------------------------------------------------------------ the shark
BLUE = tone("#3f95ea", "#2058ae", "#86c8ff", deep="#173c80")


def shark(open_):
    def trunk(p):
        a = join(18, egg(p, (6, 0, 28), (96, 58, 52)), cone(p, (-70, 0, 30), (-138, 0, 30), 40, 15))
        s = spin(p - np.float32([30, 0, 34]), -0.34 * open_, 1)
        snout = join(12, egg(s, (44, 0, 18), (68, 52, 34)), cone(s, (70, 0, 20), (112, 0, 24), 30, 15))
        return join(12, a, snout)

    def lower(p):
        s = spin(p - np.float32([30, 0, 20]), 0.36 * open_, 1)
        return egg(s, (38, 0, 0), (54, 43, 17))

    def mat(p, n, c):
        s = spin(p - np.float32([30, 0, 34]), -0.34 * open_, 1)
        low = s[:, 2] < 6 + 0.02 * s[:, 0]
        white = low & (s[:, 0] > -20) | (p[:, 2] < 13)
        gills = np.zeros(len(p), bool)
        for x in (-22, -36, -50):
            gills |= (np.abs(p[:, 0] - x + (p[:, 2] - 34) * 0.18) < 2.6) & (np.abs(p[:, 2] - 36) < 15)
        inside = (open_ > 0) & (s[:, 2] < 1) & (s[:, 0] > 20) & (n[:, 2] < 0.2)
        stripe = (p[:, 0] < -40) & (np.abs(((p[:, 0] + p[:, 2] * 0.3) / 24) % 2 - 1) < 0.34) & (p[:, 2] > 32)
        return patches(p, BLUE, (tone("#2a74cc", "#173c80", shine=0), stripe), (tone("#f4fbff", "#a8c8ea", shine=0), white, 1), (flat("#173c80"), gills & ~white), (tone("#ff6a86", "#b82c58", shine=0), inside, 1))

    def jm(p, n, c):
        s = spin(p - np.float32([30, 0, 20]), 0.36 * open_, 1)
        inside = (s[:, 2] > 3) & (n[:, 2] > 0.2)
        return patches(p, tone("#f4fbff", "#a8c8ea", shine=0), (tone("#ff6a86", "#b82c58", shine=0), inside & (open_ > 0), 1))

    def teeth(p):
        s = spin(p - np.float32([30, 0, 34]), -0.34 * open_, 1)
        t = spin(p - np.float32([30, 0, 20]), 0.36 * open_, 1)
        d = None
        for i in range(-4, 5):
            a = i * 0.30
            x, y = 38 + 62 * np.cos(a), 45 * np.sin(a)
            u = cone(s, (x, y, 6), (x + 1, y, -9), 6.4, 1.6)
            x2, y2 = 38 + 50 * np.cos(a + 0.15), 40 * np.sin(a + 0.15)
            w = cone(t, (x2, y2, 5), (x2 + 1, y2, 18), 5.4, 1.6)
            e = np.minimum(u, w)
            d = e if d is None else np.minimum(d, e)
        return d

    def fins(p):
        q = sym(p)
        back = np.maximum(join(6, cone(p, (0, 0, 72), (-30, 0, 128), 24, 6), cone(p, (-30, 0, 70), (-32, 0, 126), 12, 5)), np.abs(p[:, 1]) - 7.5)
        side = np.maximum(cone(q, (12, 48, 16), (-34, 104, 8), 22, 8), np.abs(q[:, 2] - 20 + (q[:, 1] - 50) * 0.2) - 7)
        tail = np.maximum(join(6, cone(p, (-128, 0, 34), (-182, 0, 92), 17, 6), cone(p, (-128, 0, 30), (-168, 0, 2), 15, 6)), np.abs(p[:, 1]) - 7)
        return both(both(back, side), tail)

    def valve(p):
        return both(cone(p, (-86, 0, 58), (-88, 0, 78), 9, 8), tube(p, (-88, 0, 80), 11, 4, 2))

    out = [(trunk, mat), (lower, jm), (fins, BLUE), (valve, tone("#ffffff", "#c6d0ea", shine=0))]
    if open_ > 0.2:
        out.append((teeth, tone("#ffffff", "#d2dcf0", shine=0)))
    return out


SHARK_EYE = (62.0, 34.0, 66.0)
