"""The toys of the game as solid forms: ducks with hats and sails, and everybody else in the tub.

x is forward, y is the right side of the ship, and z is up. The water is at 0.
"""
import numpy as np

from toon import ball, box, both, cone, cut, egg, join, ring, spin, tube

HEAD = (20.0, 0.0, 63.0)
HEAD_R = 32.0


def sym(p):
    """The left side is the mirror of the right side."""
    q = p.copy()
    q[:, 1] = np.abs(q[:, 1])
    return q


def tone(base, shade, light=None, **more):
    return dict(base=base, shade=shade, light=light or base, **more)


def flat(c):
    return dict(base=c, shade=c, light=c, shine=0)


def patches(p, first, *more):
    """Paint: the first tone, and over it others where their mask is true. A third value of 1 puts a dark line around it."""
    lists, key = [(first, np.ones(len(p), bool), 0)], np.zeros(len(p), np.int32)
    for i, (t, m, *line) in enumerate(more):
        lists.append((t, m, 0))
        if line:
            key[m] = i + 1
    return lists, key


def worn(groups, lean=0.4, k=0.9, centre=(20.0, 0.0, 63.0)):
    """Lean a hat back on the head, so that one sees the face from above."""
    c = np.float32(centre)

    def place(p):
        return spin(p - c, -lean, 1) / k + c

    out = []
    for f, m in groups:
        out.append(((lambda p, f=f: f(place(p)) * k), (lambda p, n, col, m=m: m(place(p), n, col)) if callable(m) else m))
    return out


# ------------------------------------------------------------------------------------------------ the duck
def duck_body(p):
    b = egg(p, (-6, 0, 15), (45, 35, 27))
    chest = ball(p, (16, 0, 20), 27)
    tail = cone(p, (-34, 0, 28), (-58, 0, 47), 14, 5)
    return join(9, join(16, b, chest, tail), ball(p, HEAD, HEAD_R))


def duck_wing(p):
    q = sym(p)
    return join(9, egg(q, (-8, 32, 21), (23, 8, 13), -0.24), cone(q, (-20, 33, 25), (-34, 33, 31), 8, 5))


def on_head(p, x, y, z, near, centre=HEAD, r=HEAD_R):
    d = (sym(p) - np.float32(centre)) / r
    v = np.float32([x, y, z])
    return (d @ (v / np.linalg.norm(v)) > near) & (p[:, 2] > centre[2] - r * 0.8)


def duck_mat(p, n, c):
    return patches(p, c["skin"], (flat(c["cheek"]), on_head(p, 0.70, 0.70, -0.30, 0.968)))


def duck():
    return [(duck_body, duck_mat), (duck_wing, "wing")]


def beak(open_):
    a = 0.06 + 0.46 * open_

    def upper(p):
        q = spin(p - np.float32([48, 0, 60]), -0.16 - 0.16 * open_, 1)
        return join(6, egg(q, (8, 0, 0), (17, 16, 5.6)), egg(q, (-4, 0, 3), (10, 11, 8)))

    def lower(p):
        q = spin(p - np.float32([46, 0, 55]), a, 1)
        return egg(q, (8, 0, 0), (14, 13, 4.4))

    return [(upper, "beak"), (lower, "beak2")]


ORANGE = dict(beak=tone("#ff8a1f", "#dd5310", "#ffab45", shine=0.8), beak2=tone("#e85f12", "#b83c0a", shine=0))


def skin(base, shade, light, deep, cheek, **more):
    return dict(skin=tone(base, shade, light, deep=deep), wing=tone(light if more.pop("pale", True) else base, shade, light, deep=deep, shine=0.8), cheek=cheek, **{**ORANGE, **more})


SKINS = {
    "yellow": skin("#ffd21c", "#f59a06", "#ffe75a", "#d06a08", "#ff9148"),
    "pink": skin("#ff86b8", "#dd4a8c", "#ffb4d3", "#a82e70", "#ff5a86"),
    "green": skin("#7fdc52", "#3fa53a", "#b0f07e", "#26783a", "#ff9a6a"),
    "blue": skin("#58b6ff", "#2c79dc", "#96d6ff", "#1f52ab", "#ff8fb0"),
    # The foes.
    "punk": skin("#6d7796", "#454d70", "#8f9aba", "#30365a", "#c86a86", beak=tone("#ffb02e", "#d8790e", "#ffcb5e", shine=0.8)),
    "gunner": skin("#e8473c", "#ad2338", "#ff7a62", "#7c1433", "#ff9c86", beak=tone("#ffc23a", "#dd8a12", "#ffd86a", shine=0.8), beak2=tone("#dd8a12", "#a8600c", shine=0)),
    "knight": skin("#c9d2e4", "#8b97b8", "#eef3fb", "#646f96", "#ff9aa6"),
    "fizz": skin("#a56bf0", "#6d3cc0", "#c89cff", "#4c2694", "#ff8fc0", beak=tone("#ffb02e", "#d8790e", "#ffcb5e", shine=0.8)),
}
SKIN_NAMES = ["yellow", "pink", "green", "blue", "punk", "gunner", "knight", "fizz"]

# ------------------------------------------------------------------------------------------------ hats
CREAM = tone("#fff6e0", "#e0c8a0", "#ffffff", shine=0)
GOLD = tone("#ffcf2e", "#d98f12", "#ffe87a", shine=0.7)


def smile(y, z, k=1.0):
    """The sign of the pirates: a round face with two bones. Returns where it is white, and where it is dark."""
    y, z = y / k, z / k
    face = (y ** 2 + (z - 2.4) ** 2 < 6.6 ** 2) | ((np.abs(y) < 4) & (np.abs(z + 4) < 3))
    bones = np.zeros(len(y), bool)
    for s in (-1, 1):
        a, b = (y + s * (z + 1)) / 1.414, (y - s * (z + 1)) / 1.414
        bones |= (np.abs(b) < 1.9) & (np.abs(a) < 12)
        bones |= ((np.abs(a) - 12) ** 2 + (np.abs(b) - 1.8) ** 2 < 2.7 ** 2)
    eyes = ((np.abs(y) - 2.7) ** 2 + (z - 2.6) ** 2 < 1.9 ** 2)
    return (face | bones) & ~eyes, eyes


def hat_pirate():
    def wing(p, x, lean):
        q = spin(p - np.float32([x, 0, 96]), lean, 1)
        return egg(q, (0, 0, 4), (4.6, 37, 17)), q

    def hat(p):
        dome = egg(p, (18, 0, 88), (24, 25, 17))
        return both(dome, both(wing(p, 40, -0.30)[0], wing(p, -4, 0.36)[0]))

    def mat(p, n, c):
        q = wing(p, 40, -0.30)[1]
        r = wing(p, -4, 0.36)[1]
        edge = ((q[:, 1] / 37) ** 2 + ((q[:, 2] - 4) / 17) ** 2 > 0.70) & (np.abs(q[:, 0]) < 6)
        edge2 = ((r[:, 1] / 37) ** 2 + ((r[:, 2] - 4) / 17) ** 2 > 0.70) & (np.abs(r[:, 0]) < 6)
        white, eyes = smile(q[:, 1], q[:, 2] - 5, 1.0)
        front = (q[:, 0] > 0) & (q[:, 0] < 7)
        return patches(p, tone("#3a3350", "#241d38", "#565072", shine=0.7), (GOLD, edge | edge2, 1), (flat("#ffffff"), white & front))

    return [(hat, mat)]


def hat_bandana():
    c = np.float32(HEAD)

    def cloth(p):
        shell = ball(p, HEAD, HEAD_R + 2.6)
        q = spin(p - c, 0.36, 1)
        return np.maximum(shell, 9 - q[:, 2])

    def knot(p):
        a = ball(p, (-14, 0, 72), 7)
        b = join(3, cone(p, (-16, 2, 71), (-36, 11, 62), 3.4, 6), cone(p, (-16, -2, 71), (-34, -11, 70), 3.4, 6))
        return join(2, a, b)

    def mat(p, n, col):
        d = (p - c) / HEAD_R
        az, el = np.arctan2(d[:, 1], d[:, 0]), d[:, 2]
        u = az * 3.4 + np.floor(el * 4.4) * 0.5 + 0.25
        dots = ((u - np.round(u)) * 0.95 * np.sqrt(np.maximum(0.05, 1 - np.minimum(el, 0.95) ** 2))) ** 2 + ((el * 4.4 - np.floor(el * 4.4) - 0.5) * 0.8) ** 2 < 0.052
        return patches(p, tone("#f0403c", "#b01f3a", "#ff6f5c", shine=0), (flat("#ffffff"), dots))

    return [(cloth, mat), (knot, tone("#f0403c", "#b01f3a", "#ff6f5c", shine=0))]


def hat_captain():
    def top(p):
        q = spin(p - np.float32([16, 0, 106]), 0.10, 1)
        return egg(q, (0, 0, 0), (33, 33, 10))

    def band(p):
        return tube(p, (18, 0, 94), 27, 8, 3)

    def peak(p):
        q = spin(p - np.float32([42, 0, 88]), 0.24, 1)
        return np.maximum(egg(q, (0, 0, 0), (19, 24, 3.4)), -(q[:, 0] + 8))

    def badge(p):
        return egg(p, (45, 0, 98), (3.4, 8, 8))

    def mat(p, n, c):
        return patches(p, tone("#26356e", "#182250", "#3d53a0", shine=0), (GOLD, np.abs(p[:, 2] - 89) < 2.4, 1))

    return [(top, tone("#ffffff", "#c4cfe8", "#ffffff", shine=0.8)), (band, mat), (peak, tone("#2a2440", "#17122a", "#4a4268", shine=0.7)), (badge, GOLD)]


def hat_shower():
    def dome(p):
        return egg(p, (15, 0, 90), (35, 36, 25))

    def frill(p):
        a = np.arctan2(p[:, 1], p[:, 0] - 17)
        q = spin(p - np.float32([17, 0, 82]), 0.14, 1)
        return (ring(q, (0, 0, 0), 31, 5.0) + 1.5 * np.sin(a * 16)) * 0.7

    def mat(p, n, c):
        d = p - np.float32([15, 0, 88])
        az, el = np.arctan2(d[:, 1], d[:, 0]), d[:, 2] / 25
        u = az * 2.55 + np.floor(el * 2.6) * 0.5 + 0.25
        dots = ((u - np.round(u)) * 1.25 * np.sqrt(np.maximum(0.05, 1 - np.clip(el, -.95, .95) ** 2))) ** 2 + (el * 2.6 - np.floor(el * 2.6) - 0.5) ** 2 < 0.075
        return patches(p, tone("#5fd0f0", "#2f97cf", "#a5ecff"), (flat("#ffffff"), dots))

    return [(dome, mat), (frill, tone("#ffffff", "#b5cfe8", "#ffffff", shine=0))]


def hat_straw():
    def brim(p):
        q = spin(p - np.float32([18, 0, 87]), 0.10, 1)
        r = np.sqrt(q[:, 0] ** 2 + q[:, 1] ** 2)
        q = q.copy()
        q[:, 2] -= 0.004 * r ** 2 - 2
        return tube(q, (0, 0, 0), 45, 2.6, 2.4) * 0.8

    def dome(p):
        return join(3, egg(p, (16, 0, 94), (25, 25, 20)), tube(p, (16, 0, 92), 24, 6, 4))

    def mat(p, n, c):
        r = np.sqrt((p[:, 0] - 18) ** 2 + p[:, 1] ** 2)
        return patches(p, tone("#ffdf8c", "#d9a040", "#fff0b8", shine=0), (flat("#e8b65a"), (np.abs(r - 36) < 1.1)))

    def top(p, n, c):
        return patches(p, tone("#ffdf8c", "#d9a040", "#fff0b8", shine=0), (tone("#f0403c", "#b01f3a", shine=0), np.abs(p[:, 2] - 94) < 4.2, 1))

    return [(brim, mat), (dome, top)]


def hat_crown():
    def crown(p):
        q = p - np.float32([16, 0, 97])
        r = np.sqrt(q[:, 0] ** 2 + q[:, 1] ** 2)
        a = np.arctan2(q[:, 1], q[:, 0])
        high = 5 + 13 * np.abs((a * 6 / (2 * np.pi)) % 1 - 0.5) * 2
        wall = np.abs(r - 21 - q[:, 2] * 0.16) - 3.0
        return np.maximum(np.maximum(wall, q[:, 2] - high), -q[:, 2] - 9) * 0.6

    def balls(p):
        d = None
        for k in range(6):
            a = np.pi * 2 * k / 6
            b = ball(p, (16 + 24 * np.cos(a), 24 * np.sin(a), 116), 4.4)
            d = b if d is None else both(d, b)
        return d

    def gems(p):
        d = None
        for k in range(6):
            a = np.pi * 2 * (k + 0.5) / 6 - np.pi / 6
            b = ball(p, (16 + 23.4 * np.cos(a), 23.4 * np.sin(a), 95), 4.2)
            d = b if d is None else both(d, b)
        return d

    return [(crown, GOLD), (balls, tone("#ffffff", "#c9d2ea", shine=0)), (gems, tone("#f0346a", "#a8184c", "#ff7aa0", shine=0))]


def hat_viking():
    c = np.float32(HEAD)

    def dome(p):
        return np.maximum(ball(p, HEAD, HEAD_R + 3.4), 11 - spin(p - c, 0.16, 1)[:, 2])

    def band(p):
        q = spin(p - c, 0.16, 1)
        r = np.sqrt(q[:, 0] ** 2 + q[:, 1] ** 2)
        rim = np.maximum(np.abs(r - 34) - 3, np.abs(q[:, 2] - 12) - 4.6)
        over = np.maximum(np.maximum(np.abs(q[:, 1]) - 4.4, np.abs(np.sqrt((q ** 2).sum(1)) - 36) - 2.4), 9 - q[:, 2])
        return both(rim, over)

    def horns(p):
        q = sym(p)
        return join(5, cone(q, (16, 30, 82), (14, 48, 88), 8, 6.4), cone(q, (14, 48, 88), (16, 56, 110), 6.4, 2))

    return [(dome, tone("#a9b7d6", "#6b7ba6", "#dce6f8")), (band, GOLD), (horns, tone("#fff2d4", "#d8b987", "#ffffff", shine=0))]


def hat_towel():
    def wrap(p):
        q = spin(p - np.float32([16, 0, 88]), 0.12, 1)
        a = np.arctan2(q[:, 1], q[:, 0])
        d = egg(q, (0, 0, 8), (31, 32, 22))
        return (d + 1.6 * np.sin(a * 2 + q[:, 2] * 0.42)) * 0.8

    def top(p):
        q = spin(p - np.float32([10, 0, 112]), -0.4, 1)
        return join(6, egg(q, (0, 0, 4), (12, 14, 13)), cone(q, (0, 0, 12), (-9, 7, 21), 8, 4))

    def mat(p, n, c):
        q = spin(p - np.float32([16, 0, 88]), 0.12, 1)
        a = np.arctan2(q[:, 1], q[:, 0])
        line = np.sin(a * 2 + q[:, 2] * 0.42) > 0.72
        return patches(p, tone("#7ff0cf", "#35b39c", "#b8ffe6", shine=0), (tone("#ffffff", "#c5e6e4", shine=0), line))

    return [(wrap, mat), (top, tone("#7ff0cf", "#35b39c", "#b8ffe6", shine=0))]


def hat_helmet():
    """The knights have a helmet with a feather."""
    c = np.float32(HEAD)

    def dome(p):
        return np.maximum(ball(p, HEAD, HEAD_R + 3.2), 6 - spin(p - c, -0.12, 1)[:, 2])

    def rim(p):
        q = spin(p - c, -0.12, 1)
        r = np.sqrt(q[:, 0] ** 2 + q[:, 1] ** 2)
        return np.maximum(np.abs(r - 34.6) - 2.8, np.abs(q[:, 2] - 7) - 3.8)

    def plume(p):
        return join(8, cone(p, (20, 0, 98), (2, 0, 116), 6, 11), cone(p, (2, 0, 116), (-24, 0, 104), 11, 7), cone(p, (-24, 0, 104), (-34, 0, 86), 7, 3))

    return [(dome, tone("#8e9cc4", "#5a6796", "#c4d0ee")), (rim, GOLD), (plume, tone("#f0403c", "#a81c38", "#ff7a62", shine=0))]


def shield():
    def plate(p):
        q = spin(p - np.float32([62, 0, 27]), -0.10, 1)
        x = q[:, 0] + (q[:, 1] ** 2) * 0.012
        y, z = np.abs(q[:, 1]), q[:, 2]
        wide = 30 - np.maximum(0, -z - 2) ** 2 * 0.035
        return np.maximum(np.maximum(np.abs(x) - 3.4, y - wide), np.abs(z + 1) - 27) * 0.75

    def mat(p, n, c):
        q = spin(p - np.float32([62, 0, 27]), -0.10, 1)
        y, z = q[:, 1], q[:, 2]
        wide = 30 - np.maximum(0, -z - 2) ** 2 * 0.035
        edge = (np.abs(y) > wide - 5) | (z > 20.5) | (z < -22)
        front = q[:, 0] + y ** 2 * 0.012 > 0
        cross = ((np.abs(y) < 5) | (np.abs(z - 4) < 5)) & front
        return patches(p, tone("#4a78e8", "#2c4cb0", "#7aa2ff", shine=0), (flat("#ffffff"), cross & ~edge), (GOLD, edge, 1))

    return [(plate, mat)]


HATS = [lambda: worn(hat_pirate(), 0.42, 0.88), lambda: worn(hat_bandana(), 0.12, 1.0), lambda: worn(hat_captain(), 0.46, 0.84), lambda: worn(hat_shower(), 0.36, 0.92), lambda: worn(hat_straw(), 0.5, 0.9),
        lambda: worn(hat_crown(), 0.40, 0.92), lambda: worn(hat_viking(), 0.20, 1.0), lambda: worn(hat_towel(), 0.44, 0.9), lambda: worn(hat_helmet(), 0.24, 1.0)]


# ------------------------------------------------------------------------------------------------ sails
def star_at(y, z, r):
    a = np.arctan2(y, z)
    k = np.abs((a * 5 / (2 * np.pi)) % 1 - 0.5) * 2
    return np.sqrt(y * y + z * z) < r * (0.46 + 0.54 * k ** 1.3)


def heart_at(y, z, r):
    y, z = np.abs(y) / r, z / r
    return ((y - 0.45) ** 2 + (z - 0.3) ** 2 < 0.28) | ((z < 0.45) & (y * 0.95 - z < 0.92) & (y < 0.93) & (z > -1) & (y + 0.0 < (z + 0.98) * 1.02))


def sail_paint(num, y, z):
    """The cloth: y goes from -30 to 30, and z from -22 to 22."""
    W, w = tone("#fff9ea", "#dcc9b4", shine=0), flat("#fff9ea")
    red = tone("#f0403c", "#b01f3a", shine=0)
    if num == 0:
        return W, [(red, np.abs((y + 6) / 12 % 2 - 1) < 0.5)]
    if num == 1:
        white, _ = smile(y, z + 1, 1.35)
        return tone("#3a3350", "#241d38", shine=0), [(flat("#ffffff"), white)]
    if num == 2:
        return tone("#3f7df0", "#2450b8", shine=0), [(flat("#ffe04a"), star_at(y, z, 17))]
    if num == 3:
        return tone("#ff9cc6", "#dd5f98", shine=0), [(flat("#ffffff"), heart_at(y, z + 1, 16))]
    if num == 4:
        fish = ((y / 13) ** 2 + (z / 7.5) ** 2 < 1) | ((y < -10) & (y > -21) & (np.abs(z) < -(y + 9) * 0.8))
        eye = (y - 7) ** 2 + (z - 2) ** 2 < 4
        return tone("#5fd06a", "#2f9450", shine=0), [(flat("#ffffff"), fish & ~eye)]
    if num == 5:
        c = [("#ff5a5a", "#c02c4c"), ("#ffa83a", "#d87418"), ("#ffe04a", "#d8a81c"), ("#6fd85e", "#389a48"), ("#4fb4ff", "#2a74cc"), ("#a874f4", "#6d3cc0")]
        return tone(*c[0], shine=0), [(tone(*c[i], shine=0), (z < 22 - 7.4 * i) & (z >= 22 - 7.4 * (i + 1) - (9 if i == 5 else 0))) for i in range(1, 6)]
    if num == 6:
        k = (np.floor((y + 30) / 12) + np.floor((z + 22) / 11)) % 2 == 0
        return W, [(tone("#2c2740", "#1a1630", shine=0), k)]
    ray = np.sin(np.arctan2(y, z) * 10) > 0
    r = np.sqrt(y * y + z * z)
    return tone("#ffd23b", "#dd9720", shine=0), [(flat("#ff8a2e"), ray & (r > 11.5)), (flat("#ffffff"), r < 9.5)]


def sail(num):
    X, Z = -34.0, 80.0

    def cloth(p):
        y, z = p[:, 1], p[:, 2] - Z
        wide = 29 + 2.5 * np.cos(z / 22 * 1.5)
        bow = X + 11 * (1 - (y / 34) ** 2) * (1 - (z / 34) ** 2) + 2
        d = np.maximum(np.abs(p[:, 0] - bow) - 2.0, np.maximum(np.abs(y) - wide, np.abs(z) - 21 - 1.6 * np.cos(y / 9)))
        return d * 0.62

    def mast(p):
        a = both(cone(p, (X, 0, 30), (X, 0, 107), 2.8, 2.4), cone(p, (X + 2, -34, Z + 22), (X + 2, 34, Z + 22), 2.8, 2.8))
        return both(a, cone(p, (X + 2, -31, Z - 21), (X + 2, 31, Z - 21), 2.4, 2.4))

    def mat(p, n, c):
        first, more = sail_paint(num, p[:, 1], p[:, 2] - Z)
        return patches(p, first, *more)

    return [(cloth, mat), (mast, tone("#a8693c", "#6e3d20", "#cf8f58", shine=0)), (lambda p: ball(p, (X, 0, 110), 4.6), GOLD)]


# ------------------------------------------------------------------------------------------------ the others in the tub
def shell_eyes(x, y, z, r):
    """Round eyes that stand out, for toys where the game draws only the pupils."""
    return lambda p: ball(sym(p), (x, y, z), r)


def fish():
    """The tin fish. The game draws its key."""
    def body(p):
        return join(6, egg(p, (4, 0, 20), (46, 25, 25)), cone(p, (-30, 0, 24), (-46, 0, 27), 13, 7))

    def fins(p):
        up = cone(p, (-46, 0, 28), (-64, 0, 52), 6, 5)
        low = cone(p, (-46, 0, 28), (-62, 0, 10), 6, 5)
        d = join(6, up, low, cone(p, (-58, 0, 48), (-57, 0, 14), 5, 5))
        q = sym(p)
        side = egg(spin(q - np.float32([2, 27, 14]), -0.5, 2), (0, 0, 0), (13, 5, 8))
        back = np.maximum(egg(p, (2, 0, 42), (22, 4.5, 14)), 34 - p[:, 2])
        return both(both(d, side), back)

    def mat(p, n, c):
        stripes = (np.abs(p[:, 0] + 2) < 5) | (np.abs(p[:, 0] + 19) < 4.4)
        lips = p[:, 0] > 44
        scale = (np.sin(p[:, 0] * 0.62) * np.sin(p[:, 2] * 0.62) > 0.86) & (p[:, 0] < 12) & (p[:, 0] > -30)
        return patches(p, tone("#ff7a2a", "#c9401c", "#ffa658", deep="#99281e"), (tone("#fff3dc", "#dcb99a", shine=0), stripes, 1), (flat("#ffd23b"), scale & ~stripes), (tone("#ff5470", "#c02c54", shine=0), lips, 1))

    return [(body, mat), (fins, tone("#ffd23b", "#dd8f18", "#ffe87a", shine=0))]


def squid():
    def dome(p):
        return join(12, egg(p, (0, 0, 40), (38, 38, 40)), egg(p, (0, 0, 18), (42, 42, 17)))

    def arms(p):
        a = np.arctan2(p[:, 1], p[:, 0])
        k = 2 * np.pi / 8
        b = (np.floor(a / k) + 0.5) * k
        c, s = np.cos(b), np.sin(b)
        q = np.stack([p[:, 0] * c + p[:, 1] * s, -p[:, 0] * s + p[:, 1] * c, p[:, 2]], 1).astype(np.float32)
        return join(6, cone(q, (34, 0, 8), (58, 0, 4), 11, 9), cone(q, (58, 0, 4), (66, 0, 17), 9, 6)) * 0.9

    def mat(p, n, c):
        spots = np.zeros(len(p), bool)
        for a, z, r in ((0.9, 60, 8), (2.3, 52, 10), (-2.5, 60, 9), (-1.1, 50, 8), (3.1, 34, 7), (1.6, 36, 6), (-1.7, 34, 7)):
            rr = 38 * np.sqrt(max(0.05, 1 - ((z - 40) / 40) ** 2))
            spots |= ((p - np.float32([rr * np.cos(a), rr * np.sin(a), z])) ** 2).sum(1) < r * r
        return patches(p, tone("#ff6fb5", "#c93a92", "#ff9fd2", deep="#8f2478"), (tone("#ffc2e2", "#e88cc4", shine=0), spots))

    return [(dome, mat), (arms, tone("#ff6fb5", "#c93a92", "#ff9fd2", shine=0))]


def sub():
    def hull(p):
        return egg(p, (0, 0, 17), (56, 28, 27))

    def tower(p):
        return join(4, tube(p, (-2, 0, 44), 17, 12, 5), egg(p, (-2, 0, 36), (24, 18, 8)))

    def scope(p):
        return join(3, cone(p, (-6, 0, 54), (-6, 0, 82), 4.4, 4.4), cone(p, (-6, 0, 82), (8, 0, 82), 4.4, 5.6))

    def fins(p):
        q = sym(p)
        a = egg(spin(q - np.float32([-44, 20, 18]), 0.4, 2), (0, 0, 0), (12, 14, 3.6))
        return both(a, egg(p, (-48, 0, 34), (10, 3.8, 15)))

    def ports(p):
        q = sym(p)
        d = None
        for x in (-20, 4, 27):
            k = 28 * np.sqrt(1 - (x / 56) ** 2)
            b = ball(q, (x, k * 0.83, 31), 7.5)
            d = b if d is None else both(d, b)
        return d

    def mat(p, n, c):
        return patches(p, tone("#27c7b4", "#12847f", "#7ff0de", deep="#0c5a62"), (tone("#fff3dc", "#d9b99a", shine=0), np.abs(p[:, 2] - 11) < 5, 1))

    glass = tone("#fff7b0", "#ffd23b", "#ffffff", shine=0)
    lens = tone("#9be8ff", "#4fb4e8", "#ffffff", shine=0)
    return [(hull, mat), (tower, tone("#ffb02e", "#d8790e", "#ffd06a", shine=0.7)), (scope, lambda p, n, c: patches(p, tone("#ffb02e", "#d8790e", "#ffd06a", shine=0), (lens, p[:, 0] > 9, 1))), (fins, tone("#ffb02e", "#d8790e", "#ffd06a", shine=0)), (ports, glass)]


FROG_EYE = (23.0, 18.0, 58.0)


def frog():
    def body(p):
        return join(10, egg(p, (-6, 0, 22), (36, 32, 25)), egg(p, (16, 0, 38), (28, 33, 19)), ball(sym(p), (20, 18, 54), 13))

    def legs(p):
        q = sym(p)
        back = join(6, egg(q, (-20, 33, 15), (22, 11, 14)), cone(q, (-6, 42, 5), (12, 46, 4), 6, 5))
        return both(back, join(5, cone(q, (18, 22, 18), (30, 28, 4), 7, 6), cone(q, (30, 28, 4), (39, 30, 4), 6, 5)))

    def mat(p, n, c):
        q = sym(p)
        belly = (p[:, 0] > 13) & (p[:, 2] < 34 + 0.1 * p[:, 0]) & (q[:, 1] < 26)
        spots = (((q - np.float32([-24, 15, 42])) ** 2).sum(1) < 60) | (((q - np.float32([-6, 24, 40])) ** 2).sum(1) < 42)
        cheeks = ((q - np.float32([33, 24, 36])) ** 2).sum(1) < 52
        return patches(p, tone("#69cf45", "#2f9340", "#a4ee72", deep="#1f6a3a"), (tone("#fff3b8", "#e6c878", shine=0), belly), (tone("#3faa45", "#23803e", shine=0), spots), (flat("#ff9aa0"), cheeks))

    return [(body, mat), (legs, tone("#69cf45", "#2f9340", "#a4ee72", deep="#1f6a3a", shine=0))]


SWAN_HEAD = (30.0, 0.0, 92.0)


def swan():
    def body(p):
        b = join(14, egg(p, (-8, 0, 16), (46, 33, 26)), cone(p, (-40, 0, 26), (-62, 0, 42), 13, 5))
        neck = join(7, cone(p, (24, 0, 24), (36, 0, 48), 15, 11), cone(p, (36, 0, 48), (22, 0, 74), 11, 10), cone(p, (22, 0, 74), (30, 0, 92), 10, 14), ball(p, SWAN_HEAD, 18.5))
        return join(10, b, neck)

    def wings(p):
        q = sym(p)
        a = join(9, egg(q, (-10, 29, 30), (31, 9, 19), -0.35), cone(q, (-26, 27, 40), (-47, 20, 56), 9, 4.5))
        return a

    def bill(p):
        q = spin(p - np.float32([47, 0, 88]), 0.10, 1)
        return join(4, egg(q, (6, 0, 0), (15, 9.5, 5.4)), egg(q, (-3, 0, 2), (8, 8, 7)))

    def mat(p, n, c):
        q = sym(p)
        mask = (((q - np.float32([45, 9, 90])) ** 2).sum(1) < 56) | ((p[:, 0] > 44) & (p[:, 2] > 80))
        return patches(p, tone("#ffffff", "#c3cdec", "#ffffff", deep="#96a3d2", shine=0), (flat("#2a2036"), mask))

    k = np.float32(SWAN_HEAD)
    up = np.float32([-3, 0, 20])

    def crown(p):
        q = p - k - up
        r = np.sqrt(q[:, 0] ** 2 + q[:, 1] ** 2)
        a = np.arctan2(q[:, 1], q[:, 0])
        high = 3 + 9 * np.abs((a * 5 / (2 * np.pi)) % 1 - 0.5) * 2
        return np.maximum(np.maximum(np.abs(r - 11) - 2.6, q[:, 2] - high), -q[:, 2] - 5) * 0.6

    return [(body, mat), (wings, tone("#ffffff", "#c3cdec", "#ffffff", deep="#96a3d2", shine=0)), (bill, tone("#ff8a2e", "#d65514", "#ffae5c", shine=0)), (crown, GOLD)]


def boat():
    """A folded paper boat with a chest full of pearls."""
    def paper(p):
        q = sym(p)
        x, y, z = np.abs(p[:, 0]), q[:, 1], p[:, 2]
        end = np.clip(x / 62, 0, 1)
        high = 24 + 20 * end ** 1.7
        wide = 25 * (1 - end ** 2.1) + 0.5
        slope = 0.62 + 0.38 * np.clip(z / 26, 0, 1.4)
        out = np.maximum(np.maximum(y - wide * slope, x - 62), np.maximum(z - high, -z - 6))
        inn = np.maximum(np.maximum(y - wide * slope + 4.4, x - 56), 8 - z)
        return np.maximum(out, -inn) * 0.55

    def peak(p):
        x, y, z = np.abs(p[:, 0]), np.abs(p[:, 1]), p[:, 2] - 14
        return np.maximum(np.maximum(y * 0.95 + z * 0.16 - 11, x * 0.86 + z * 0.5 - 30), -z) * 0.6

    def pearls(p):
        d = None
        for x, y, z in ((31, 0, 27), (38, 7, 25), (26, 8, 26), (28, -8, 26), (39, -5, 25), (34, 2, 33), (-30, 5, 27), (-36, -4, 26), (-27, -7, 26), (-31, -1, 33)):
            b = ball(p, (x, y, z), 7.4)
            d = b if d is None else both(d, b)
        return d

    def mat(p, n, c):
        rim = p[:, 2] > 24 + 20 * np.clip(np.abs(p[:, 0]) / 62, 0, 1) ** 1.7 - 5.6
        text = (np.abs((p[:, 2] / 5.4) % 1 - 0.5) < 0.2) & (np.sin(p[:, 0] * 0.9 + np.floor(p[:, 2] / 5.4) * 2) > -0.5) & (p[:, 2] < 21) & (p[:, 2] > 3)
        return patches(p, tone("#fffdf4", "#c9c6dc", "#ffffff", deep="#a09cc0", at=0.42, shine=0), (flat("#a9a6c4"), text), (tone("#f0403c", "#b01f3a", shine=0), rim))

    return [(paper, mat), (peak, tone("#fffdf4", "#c9c6dc", "#ffffff", at=0.5, shine=0)), (pearls, tone("#fff6fa", "#e8b8d8", "#ffffff", shine=0.9))]


def buoy():
    def floats(p):
        return ring(p, (0, 0, 10), 32, 13)

    def tower(p):
        return cone(p, (0, 0, 10), (0, 0, 50), 21, 9)

    def mat(p, n, c):
        k = np.floor((np.arctan2(p[:, 1], p[:, 0]) + np.pi / 8) / (np.pi / 4)) % 2 == 0
        return patches(p, tone("#ffffff", "#c3cdec", "#ffffff"), (tone("#f0403c", "#b01f3a", "#ff7a62"), k, 1))

    def stripes(p, n, c):
        return patches(p, tone("#f0403c", "#b01f3a", "#ff7a62"), (tone("#ffffff", "#c3cdec", "#ffffff"), np.abs(p[:, 2] - 36) < 7, 1))

    return [(floats, mat), (tower, stripes), (lambda p: ball(p, (0, 0, 64), 9), GOLD)]


def chick():
    """A lost duckling: its head is the head of a duck in a smaller size."""
    def body(p):
        b = join(10, egg(p, (-3, 0, 9), (25, 20, 16)), cone(p, (-20, 0, 15), (-31, 0, 25), 8, 3.5))
        return join(6, b, ball(p, (12, 0, 37.8), 19.2))

    def wing(p):
        return egg(sym(p), (-4, 18.5, 13), (12, 5, 7.5), -0.3)

    def tuft(p):
        return join(2, cone(p, (9, 0, 56), (3, 0, 66), 3.4, 1.8), cone(p, (8, 0, 56), (-4, 2, 61), 3.2, 1.6))

    def bill(p):
        q = spin(p - np.float32([29, 0, 36]), -0.14, 1)
        return egg(q, (4, 0, 0), (9.5, 9, 4.6))

    def mat(p, n, c):
        return patches(p, tone("#ffe44a", "#f0a81c", "#fff38e", deep="#cf7f14"), (flat("#ff9a6a"), on_head(p, 0.70, 0.70, -0.30, 0.962, (12, 0, 37.8), 19.2)))

    return [(body, mat), (wing, tone("#fff38e", "#f0a81c", shine=0)), (tuft, tone("#ffe44a", "#f0a81c", shine=0)), (bill, ORANGE["beak"])]
