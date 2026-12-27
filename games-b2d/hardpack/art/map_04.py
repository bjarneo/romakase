"""Glowroot: a cave with mushrooms as high as towers, a hollow crystal, columns, jellyfish of light and falling light. Numbers of `whole` things are metres of the map.

    python art/map_04.py            makes the models      python art/map_04.py skins      paints the skins
    python art/map_04.py sky        paints the sky: first art/sky.py, then the far wall of the cave with its lights on it (use this and not art/sky.py alone)
"""
from kit import *
import plan
SNOW, SHADE = 0xE4F2FF, 0x7C86D8
legs, _ = plan.read(4); track, starts = plan.line(legs)
def at(far): return track[int(far / 3)]
A, B = V(0, -36, 470), V(-21, 0, 868)
PLAIN_ = ("m04_jelly", "m04_fall", "m04_glow")                       # These have no skin: they are light on light.
HOT, HAT, DEEP = 0xFF6C7C, 0xE02C64, 0x8A1C70          # The hat of a mushroom: its light, its middle and its dark colour.
GOLD, LAMP = 0xFF9A4A, 0xFFE9A8                         # The light of the gills and of the warts.
MINT, BLUE, VIOLET = 0x8CFFE8, 0x38B8F0, 0x6A48D8       # Crystals and falling light.

def weld(m):
    """Join corners of a flat mesh that are the same: it makes the file smaller."""
    key = np.round(np.hstack([m.p * 50, m.n * 12, m.uv * 200, m.c * 60, m.v[:, None] * 60])); _, first, back = np.unique(key, axis=0, return_index=True, return_inverse=True); o = Mesh(m.p[first], back.reshape(-1)[m.f], m.n[first])
    for k in ("c", "s", "v", "glow", "uv"): setattr(o, k, getattr(m, k)[first])
    return o
def fade(m, low, high):
    """Far below, things get the colour of the mist."""
    k = step(low, high, m.p[:, 1]) ** .6; m.c = mix(0x1A3264, m.c * m.v[:, None], k); m.v = np.ones(len(m.v)); return m
def around_(m, across):
    """Give the seam of a round sheet the same normals on both sides."""
    r = np.arange(len(m.p) // across) * across; e = unit(m.n[r] + m.n[r + across - 1]); m.n[r] = m.n[r + across - 1] = e; return m
def out(m, up=1):
    """The front must look up (1) or down (-1)."""
    if m.n[:, 1].mean() * up < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    return m
def wave(a, seed): return .045 * np.cos(5 * a + seed) + .03 * np.cos(8 * a + 2 * seed) + .02 * np.cos(13 * a + 3 * seed)

def hat(R, high, seed, top=None, around=72, rings=13, tile=60.0, lip=.1):
    """The top of a hat, with a lip that rolls in. `top(x, z)` bends it."""
    a = np.linspace(0, 2 * PI, around + 1); rows = []
    for t in np.linspace(0, 1, rings) ** .85:
        r = R * t * (1 + wave(a, seed) * t ** 3); y = high * (1 - t ** 2.3) - lip * R * step(.8, 1, t) * .6; rows.append(np.stack([np.sin(a) * r, y + 0 * a, np.cos(a) * r], -1))
    for k, d in ((1.0, .75), (.965, 1.0)): r = R * k * (1 + wave(a, seed)); rows.append(np.stack([np.sin(a) * r, 0 * a - lip * R * (d + .25 * np.cos(7 * a + seed)), np.cos(a) * r], -1))
    m = out(around_(sheet(rows, around + 1), around + 1)); q = np.hypot(m.p[:, 0], m.p[:, 2]) / R; g = m.p.reshape(-1, around + 1, 3); s = np.cumsum(np.vstack([np.zeros((1, around + 1)), np.linalg.norm(np.diff(g, axis=0), axis=2)]), 0).reshape(-1); m.uv = m.p[:, [0, 2]] / np.maximum(q * R, 1e-3)[:, None] * s[:, None] / tile
    k = .5 + .5 * noise(m.p, (R * .22, R, R * .22), int(seed * 9), 3); m.c = mix(mix(HOT, HAT, step(.05, .6, q + .25 * k)), DEEP, step(.72, 1.05, q + .2 * (k - .5))); m.v = .72 + .28 * k
    if top is not None: bend(m, top)
    return m
def bend(m, top):
    """Move heights by `top(x, z)`, and turn the normals with it."""
    e = 1.0; g = np.stack([(top(m.p[:, 0] + e, m.p[:, 2]) - top(m.p[:, 0] - e, m.p[:, 2])) / 2 / e, (top(m.p[:, 0], m.p[:, 2] + e) - top(m.p[:, 0], m.p[:, 2] - e)) / 2 / e], -1); m.p[:, 1] += top(m.p[:, 0], m.p[:, 2]); m.n[:, 0] -= g[:, 0] * m.n[:, 1]; m.n[:, 2] -= g[:, 1] * m.n[:, 1]; m.n = unit(m.n); return m
def gills(R, rise, inner, seed, fins=88, rings=6, lip=.1, top=None):
    """The light below a hat: thin plates that run from the stem to the edge."""
    n = fins * 2; a = np.linspace(0, 2 * PI, n + 1); saw = np.where(np.arange(n + 1) % 2 == 0, 1.0, 0.0); rows = []; tones = []
    for t in np.linspace(0, 1, rings + 1):
        r = inner + (R * .966 * (1 + wave(a, seed)) - inner) * t; y = rise * (1 - t) ** 1.4 - lip * R * t ** 3 * (1 + .25 * np.cos(7 * a + seed)); deep = R * .075 * np.sin(PI * min(1, .12 + t * .95)) ** .6 * (t < .999)
        rows.append(np.stack([np.sin(a) * r, y - deep * saw, np.cos(a) * r], -1)); tones.append(np.stack([saw, np.full(n + 1, t)], -1))
    m = out(around_(sheet(rows, n + 1), n + 1), -1); k = np.array(tones).reshape(-1, 2); m.uv = np.stack([np.tile(a / (2 * PI) * 24, rings + 1), k[:, 1] * 2], -1)
    m.c = mix(mix(0xD8385C, 0xFFC878, .15 + .85 * k[:, 0]), 0xFFF2C8, k[:, 0] * step(.75, .1, k[:, 1]) * .8); m.c = mix(m.c, 0xE84878, step(.7, 1, k[:, 1]) * .6); m.v = .62 + .38 * k[:, 0]
    if top is not None: bend(m, top)
    return m
def wart(o, n, r, seed, flat_=.42, around=7, small=False):
    """A round lump of light on a hat. It lies on the surface with the normal n."""
    n = unit(n); s = unit(np.cross(n, (0, 0, 1))); u = np.cross(s, n); a = np.linspace(0, 2 * PI, around + 1); rows = []; w = 1 + .16 * np.cos(3 * a + seed) + .1 * np.cos(2 * a + 2 * seed)
    prof = ((1.0, -.25), (.8, .6), (.02, 1.0)) if small else ((1.0, -.25), (.93, .45), (.62, .85), (.02, 1.0))
    for t, h in prof: rows.append(o + (np.cos(a) * w * r * t)[:, None] * s + (np.sin(a) * w * r * t)[:, None] * u + n * r * h * flat_)
    m = around_(sheet(rows, around + 1), around + 1)
    if (m.n @ n).mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    m.n[-around - 1:] = n; k = np.repeat([0, .6, 1] if small else [0, .45, .85, 1], around + 1); m.c = mix(mix(0xF0507A, GOLD, k * 1.4), 0xFFF4CC, step(.3, 1, k)); return m
def join(ms): m = ms[0].copy(); return m.add(*ms[1:]) if len(ms) > 1 else m

def warts(R, high, seed, many, sizes, top=None, inner=.0, keep=None, small=0):
    dice = np.random.default_rng(seed); parts, spots = [], []
    for i in range(many * 6):
        if len(parts) == many: break
        t, a = np.sqrt(dice.uniform(inner ** 2, .9)), dice.random() * 2 * PI; r = R * dice.uniform(*sizes) * (1.1 - .5 * t); x, z = np.sin(a) * t * R, np.cos(a) * t * R
        if keep is not None and not keep(x, z, r) or any(np.hypot(x - q[0], z - q[1]) < (r + q[2]) * 1.25 for q in spots): continue
        f = lambda x, z: high * (1 - (np.hypot(x, z) / R) ** 2.3) - .06 * R * step(.8, 1, np.hypot(x, z) / R) + (top(x, z) if top is not None else 0); e = R * .01; n = V(-(f(x + e, z) - f(x - e, z)) / 2 / e, 1, -(f(x, z + e) - f(x, z - e)) / 2 / e)
        spots.append((x, z, r)); parts.append(wart(V(x, f(x, z), z), n, r, i, around=small, small=True) if small else wart(V(x, f(x, z), z), n, r, i))
    return join(parts)
def stem(points, radii, around=22, seg=26, tile=26.0, seed=3):
    m = tube(points, radii, around, seg, tile, lambda p, a, t: .05 * np.mean(radii) * np.cos(a * 7 + p[:, 1] * .012) + .1 * np.mean(radii) * noise(p, (18, 90, 18), seed, 2), close=False)
    k = ridges(np.stack([m.p[:, 0], m.p[:, 1] * .12, m.p[:, 2]], -1), np.mean(radii) * .55, seed, 3); m.c = mix(0x7A5AB0, 0xF4DCE8, .1 + 1.1 * k); m.v = .55 + .45 * k; return m

# The mother of all: a hat 400 m wide.
def mother():
    R = 200; t = hat(R, 135, 1.0, around=80, tile=80).move(A + V(0, 14, 0)); w = warts(R, 135, 4, 38, (.045, .1)).move(A + V(0, 14, 0)); g = gills(R, 46, 30, 1.0, 84, 6).move(A + V(0, 14, 0))
    s = stem([A + V(4 * np.sin(y * .01), y - A[1], 5 * np.cos(y * .008)) for y in (30, -60, -200, -400, -650, -1000, -1500)], [34, 28, 32, 37, 50, 66, 100], 28, 40, 34)
    # A torn veil hangs around the stem.
    a = np.linspace(0, 2 * PI, 61); rows = [np.stack([A[0] + np.sin(a) * r * (1 + .06 * q * np.cos(6 * a)), 0 * a + y + A[1] - q * (7 * np.cos(9 * a) + 5 * np.cos(4 * a + 1)), A[2] + np.cos(a) * r * (1 + .06 * q * np.cos(6 * a))], -1) for r, y, q in ((26, -34, 0), (46, -40, .1), (66, -56, .5), (76, -84, 1), (70, -86, 1), (58, -60, .5), (27, -46, 0))]
    v = out(around_(sheet(rows, 61), 61)); c = ((v.p[:, :1] - A[0]) ** 2 + (v.p[:, 2:] - A[2]) ** 2)[:, 0] ** .5; v.n = unit(np.stack([v.p[:, 0] - A[0], np.where(np.arange(len(v.p)) < 61 * 4, 40.0, -60.0), v.p[:, 2] - A[2]], -1)); v.c = mix(0xF4D8E8, 0xFF8AA0, step(40, 78, c)); v.v = np.where(np.arange(len(v.p)) < 61 * 4, 1, .8); v.uv = np.stack([np.tile(a * 3, 7), c / 30], -1)
    s.add(v); fade(s, -900, 40)
    # Small ones grow on the stem, beside the way.
    dice = np.random.default_rng(8); kids = []
    for i in range(7):
        far = 405 + i * 36; x, y, z, *_ = at(far); d = unit(V(x - A[0], 0, z - A[2])); turn = dice.uniform(-.5, .5); d = V(d[0] * np.cos(turn) - d[2] * np.sin(turn), 0, d[0] * np.sin(turn) + d[2] * np.cos(turn)); r = dice.uniform(7, 13); y0 = y + dice.uniform(-26, 40); o = V(A[0], y0, A[2]) + d * 30; e = V(A[0], y0 + r * 1.1, A[2]) + d * (40 + r * .8)
        kids += [little(r, 40 + i, 9, 5).move(e), tube([o, (o + e) / 2 + V(0, -r * .3, 0) + d * 2, e], [r * .3, r * .2, r * .17], 7, 4, 20, close=False).paint(0xF0D0E0)]
    return t, w, g, s, join(kids)
def little(r, seed, around=14, many=7):
    """A hat with its light below, for small ones: only one net."""
    a = np.linspace(0, 2 * PI, around + 1); saw = np.arange(around + 1) % 2; prof = [(.02, .62, 0), (.45, .55, 0), (.8, .3, 0), (1, -.02, 0), (.96, -.16, 0), (.9, -.1, 1), (.5, .06, 1), (.15, .12, 1)]; rows = [np.stack([np.sin(a) * r * k * (1 + wave(a, seed) * 1.6 * k), 0 * a + r * h - r * .06 * saw * (g > 0), np.cos(a) * r * k * (1 + wave(a, seed) * 1.6 * k)], -1) for k, h, g in prof]
    m = out(around_(sheet(rows[:5], around + 1), around + 1)); g = out(around_(sheet(rows[4:], around + 1), around + 1), -1); q = np.hypot(m.p[:, 0], m.p[:, 2]) / r; m.c = mix(mix(HOT, HAT, step(0, .6, q)), DEEP, step(.7, 1.1, q)); g.c = mix(0xF07048, 0xFFF0B8, step(1, .1, np.hypot(g.p[:, 0], g.p[:, 2]) / r) * .7 + .3 * np.tile(saw, 4)); m.v[:] = .95
    d = np.random.default_rng(seed); s = [wart(V(np.sin(b) * k * r, r * (.62 - .42 * k ** 2.2), np.cos(b) * k * r), V(np.sin(b) * k, 1.1, np.cos(b) * k), r * d.uniform(.1, .18), i, .5, 5, True) for i, (b, k) in enumerate([(.4, .3), (1.9, .55), (3.1, .35), (4.4, .6), (5.4, .5), (.9, .75), (2.8, .8)][:many])]
    m.add(g, *s); m.uv = m.p[:, [0, 2]] / 7; return m

# The hat that carries the way. Its top lies just below the snow of the track.
def lean(x, z):
    """The height of the hat B at a place beside its middle."""
    p = track[(track[:, 5] == 6) | (track[:, 5] == 7)]; zz = z + B[2]; far = np.abs(x - 0) ; y = np.interp(zz, p[:, 2], p[:, 1]); y = np.where(zz > p[-1, 2], p[-1, 1] - (zz - p[-1, 2]) * .5, y); d = np.maximum(far - 22, 0); return y - 1.9 - .035 * d - .0046 * np.maximum(d - 34, 0) ** 2
def leaning():
    R = 122; flat_ = lambda x, z: lean(x, z); lift = lambda x, z: flat_(x, z)
    t = hat(R, 0, 2.2, lift, 80, 15, 60, .09); t.snow(.97, rough=.45, size=30); w = warts(R, 0, 9, 38, (.05, .125), lift, .2, lambda x, z, r: abs(x) > 27 + r); g = gills(R, -4, 20, 2.2, 64, 5, .09, lift); y0 = float(lean(V(0), V(0))[0]); g.p[:, 1] -= 8 * step(1, .9, np.hypot(g.p[:, 0], g.p[:, 2]) / R)
    s = stem([B + V(0, y0 - 5, 0), B + V(-6, y0 - 70, -10), B + V(-16, y0 - 200, -24), B + V(-26, y0 - 420, -20), B + V(-20, y0 - 1100, 10)], [26, 20, 23, 30, 54], 20, 28, 26, 6); fade(s, y0 - 700, y0)
    return t.move(B), w.move(B), g.move(B), s

def tower(R, high, seed, bow, far=False):
    """A mushroom as high as a tower. Its foot goes down into the dark."""
    t = hat(R, R * .62, seed, around=12 if far else 24, rings=4 if far else 6, tile=40); g = gills(R, R * .2, R * .15, seed, 6 if far else 22, 1 if far else 3); w = warts(R, R * .62, int(seed * 9), 13, (.07, .15), small=5); s = stem([V(0, R * .2, 0), V(bow * .5, -90, 0), V(bow, -260, 0), V(bow * .7, -high, 0)], [R * .19, R * .14, R * .17, R * .34], 5 if far else 9, 6 if far else 9, 20, int(seed * 5)); fade(s, -420, 0)
    m = t.add(g, w, s); return m

# Crystals.
def spike(o, d, long, r, seed, sides=6, back=.25):
    """One crystal: a prism with a sharp tip that is not in its middle."""
    d = unit(d); s = unit(np.cross(d, (.3, .9, .2))); u = np.cross(s, d); dice = np.random.default_rng(seed); a = np.arange(sides + 1) / sides * 2 * PI + dice.random(); w = 1 + dice.uniform(-.18, .18, sides); w = np.append(w, w[0]); tip = V(dice.uniform(-.3, .3), dice.uniform(-.3, .3)) * r
    rows = [o + d * (long * k + h * r * .5 * np.cos(a + seed)[:, None]) + (np.cos(a) * w * r * q + tip[0] * t)[:, None] * s + (np.sin(a) * w * r * q + tip[1] * t)[:, None] * u for k, q, t, h in ((-back, .7, 0, 0), (0, .9, 0, 0), (.45, 1.05, 0, 0), (.8, .95, 0, 1), (1, .04, 1, 0))]
    m = sheet(rows, sides + 1); mid = np.repeat(o + np.outer([-back, 0, .45, .8, 1], d) * long, sides + 1, 0)
    if ((m.p - mid) * m.n).sum(-1).mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    h = np.repeat([0, .15, .5, .8, 1], sides + 1); m.uv = np.stack([np.tile(np.arange(sides + 1) * r * 1.05 / 14, 5), h * long / 14], -1); m.c = mix(mix(0x3A2AA8, 0x3A8CF0, h * 1.5), 0xB8FFF4, step(.45, 1.05, h)); m = m.flat(); f = np.arange(len(m.f)) // 1; side = np.round(np.arctan2(m.n @ u, m.n @ s) / (2 * PI) * sides); tone = .72 + .28 * np.cos(side * 2.1 + seed); m.v = tone; return m
def crystal_way(far): x, y, z, *_ = at(far); return V(x, y, z)
def hollow():
    """The hollow crystal that the way goes through: the inside, and the outside with its crown of spikes."""
    a, b = starts[10] * 3 + 3, starts[11] * 3 - 6; far = np.linspace(a, b, 8); pts = [crystal_way(f) + V(0, 7.5, 0) for f in far]; dice = np.random.default_rng(5); sides = 9
    ang = np.arange(sides + 1) / sides * 2 * PI + .35; rows, big = [], []
    for i, p in enumerate(pts):
        w = 1 + dice.uniform(-.13, .13, sides); w = np.append(w, w[0]); mouth = 1.12 if i in (0, len(pts) - 1) else 1; rows.append(np.stack([p[0] + np.cos(ang) * 23 * w * mouth, p[1] + np.sin(ang) * 19.5 * w * mouth, p[2] + dice.uniform(-6, 6, 1)[0] * (0 < i < len(pts) - 1) + 0 * ang], -1))
    # Two rows of points for each ring make triangles of many directions.
    m = sheet(rows, sides + 1); c = np.repeat(np.array(pts), sides + 1, 0)
    if ((m.p - c) * m.n).sum(-1).mean() > 0: m.f = m.f[:, ::-1]; m.n = -m.n
    m.uv = np.stack([np.tile(np.arange(sides + 1) * .9, len(pts)), np.repeat(far / 16, sides + 1)], -1); m = m.flat(); n = len(m.f); tone = np.repeat(dice.random(n), 3); light_ = np.repeat(dice.random(n) ** 3, 3); m.c = mix(mix(0x3C2CB0, 0x2C9CF0, tone), 0x9CFFF0, light_ * .8); e = np.exp(-np.minimum(abs(m.p[:, 2] - pts[0][2]), abs(m.p[:, 2] - pts[-1][2])) / 16); m.c = mix(m.c, 0xE0FFF8, e * .6); m.v[:] = .95
    # Outside: a long prism, open at both ends.
    rows = []; o_far = np.concatenate([[far[0] - 1], far[1:-1], [far[-1] + 1]])
    for i, f in enumerate(o_far):
        p = crystal_way(f) + V(0, 7.5, 0); k = [1.16, 1.75, 1.95, 2.0, 1.95, 1.8, 1.6, 1.16][i]; rows.append(np.stack([p[0] + np.cos(ang) * 23 * k, p[1] + np.sin(ang) * 19.5 * k, 0 * ang + p[2]], -1))
    s = sheet(rows, sides + 1); c = np.repeat([r.mean(0) for r in rows], sides + 1, 0)
    if ((s.p - c) * s.n).sum(-1).mean() < 0: s.f = s.f[:, ::-1]; s.n = -s.n
    s.uv = np.stack([np.tile(np.arange(sides + 1) * 1.6, len(rows)), np.repeat(o_far / 24, sides + 1)], -1); s = s.flat(); q = (np.arange(len(s.f)) // 2) % sides; s.c = mix(mix(0x2A2088, 0x3C9CF0, np.repeat(np.random.default_rng(3).random(sides)[q], 3)), 0xA8FFF4, step(.4, 1, s.n[:, 1]) * .5); s.v = .9 + .1 * s.n[:, 1]
    more = []
    for i in range(24):
        f = far[0] + (far[-1] - far[0]) * dice.random(); q = dice.uniform(-.35, PI + .35); p = crystal_way(f) + V(0, 7.5, 0); d = V(np.cos(q), np.sin(q), 0); k = np.interp(f, np.sort(o_far), [1.16, 1.75, 1.95, 2.0, 1.95, 1.8, 1.6, 1.16]); more.append(spike(p + V(d[0] * 23, d[1] * 19.5, 0) * (k - .1), d + V(0, .15, dice.uniform(-.6, .6)), dice.uniform(18, 62), dice.uniform(4, 11), i, back=.04))
    # Around both mouths, like a crown.
    for f, z in ((far[0], 1), (far[-1], -1)):
        for i, q in enumerate(np.linspace(-.25, PI + .25, 9)): p = crystal_way(f) + V(0, 7.5, 0); d = V(np.cos(q), np.sin(q), 0); more.append(spike(p + V(d[0] * 34, d[1] * 30, -4 * z), d + V(0, 0, z * dice.uniform(.35, .8)), dice.uniform(16, 34), dice.uniform(3.6, 5.6), 50 + i, back=0))
    return m, s, join(more)
def cluster(seed, many, size):
    dice = np.random.default_rng(seed); parts = []
    for i in range(many): a = i * 2.4 + dice.random(); q = 0 if i == 0 else dice.uniform(.25, .85); parts.append(spike(V(np.sin(a) * q * size * .35, -.3, np.cos(a) * q * size * .35), V(np.sin(a) * q, 1, np.cos(a) * q), size * dice.uniform(.45, .8) * (1.35 if i == 0 else 1), size * dice.uniform(.09, .15), seed * 20 + i, 5 if i else 6))
    return join(parts)

def rock(p, n):
    k = ridges(np.stack([p[:, 0], p[:, 1] * .5, p[:, 2]], -1), 46, 5, 3); vein = step(.8, .97, 1 - np.abs(noise(p, (60, 140, 60), 11, 2))); return mix(mix(0x1C1848, 0x5C58A8, k * 1.1 - .1), 0x48D8E0, vein * .55)
def column(x, z, thick, waist, seed, low=-1650, high=420):
    y = np.linspace(high, low, 10); k = np.abs(np.linspace(-1.0, 1.2, 10)); r = waist + (thick - waist) * k ** 1.8; dice = np.random.default_rng(seed); pts = [(x + dice.uniform(-14, 14), q, z + dice.uniform(-14, 14)) for q in y]
    m = tube(pts, r, 11, 17, 70, lambda p, a, t: thick * .34 * (ridges(np.stack([np.cos(a) * 50, p[:, 1] * .35, np.sin(a) * 50], -1), 40, seed, 3) - .5), close=False).paint(rock); m.v = .55 + .45 * step(-.6, .8, m.n @ unit((-.5, .7, .3))); return m
def pillar(far, r=9.0, deep=620.0, seed=0):
    """Rock that holds the way: from below the track down into the dark."""
    x, y, z, *_ = at(far); m = tube([(x, y - 9, z), (x + 3, y - 40, z + 3), (x - 5, y - 160, z), (x, y - deep, z)], [r * 1.5, r, r * 1.5, r * 3.4], 11, 16, 40, lambda p, a, t: r * .5 * (ridges(np.stack([np.cos(a) * 20, p[:, 1] * .4, np.sin(a) * 20], -1), 18, seed, 2) - .5), close=False).paint(rock); return fade(m, y - deep, y - 20)

def jelly():
    """A jellyfish of light, 2 units wide. Its colours are light on light, so black is nothing."""
    n = 16; a = np.linspace(0, 2 * PI, n + 1); rib = .5 + .5 * np.cos(a * 8); prof = [(.03, .82), (.4, .74), (.74, .5), (.95, .14), (1.0, -.12), (.9, -.2)]; rows = [np.stack([np.sin(a) * r * (1 + .03 * np.cos(8 * a) * r), 0 * a + y - .05 * (r > .85) * np.cos(8 * a), np.cos(a) * r * (1 + .03 * np.cos(8 * a) * r)], -1) for r, y in prof]
    m = out(around_(sheet(rows, n + 1), n + 1)); q = np.repeat([0, .2, .45, .75, 1, .85], n + 1); k = np.tile(rib, 6); m.c = mix(mix(0x061428, 0x0A2C48, q), 0x2C8CA0, q ** 2 * (.35 + .65 * k)); m.c = mix(m.c, 0x5A2A90, step(.5, 0, q) * .8)
    # The heart: four loops of warm light.
    heart = [tube([(np.sin(b) * .16 + np.cos(b + c) * .13 * s, .42 + .1 * np.sin(c), np.cos(b) * .16 - np.sin(b + c) * .13 * s) for c, s in ((0, 1), (1.5, 1.2), (3, 1), (4.5, 1.2), (6.28, 1))], [.05] * 5, 4, 6, 9).paint(0x40180E) for b in (0, PI / 2, PI, PI * 1.5)]
    arms = []
    for i in range(12):
        b = i / 12 * 2 * PI + .1; long = 2.3 + 1.2 * ((i * 7) % 5) / 5; r0 = .9; w = .035; pts = []
        for j in range(9): t = j / 8; c = b + .25 * np.sin(t * 5 + i); r = r0 * (1 - .35 * t) + .08 * np.sin(t * 9 + i * 2); o = V(np.sin(c) * r, -.12 - long * t, np.cos(c) * r); s = V(np.cos(c), 0, -np.sin(c)) * w * (1 - .6 * t); pts += [o - s, o + s]
        h = sheet(pts, 2); h.c = mix(0x50D8D8, 0x000000, step(.0, 1, np.repeat(np.arange(9) / 8, 2)) ** .7); arms.append(h)
    for i in range(4):
        b = i / 4 * 2 * PI + .5; pts = []
        for j in range(9): t = j / 8; o = V(np.sin(b) * (.16 + .1 * np.sin(t * 6 + i)), .25 - 2.2 * t, np.cos(b) * (.16 + .1 * np.sin(t * 6 + i))); s = V(np.cos(b + t * 3), 0, -np.sin(b + t * 3)) * (.17 * (1 - t * .7)); pts += [o - s, o, o + s]
        h = sheet(pts, 3); h.c = .5 * mix(mix(0x7A3A78, 0x3A88A8, np.repeat(np.arange(9) / 8, 3)), 0x000000, step(.2, 1, np.repeat(np.arange(9) / 8, 3))); h.c = h.c * np.tile([1, .35, 1], 9)[:, None]; arms.append(h)
    return m.add(*heart, *arms)

def light_fall():
    """Falling light: a ribbon with streaks that repeat every 80 m, so that the game can move it. 1 unit wide, 960 m high."""
    L, n, across = 80.0, 4, 5; dice = np.random.default_rng(2); tone = np.clip(dice.random((n, across)) ** 1.5 * 1.5, 0, 1); tone = (tone + np.roll(tone, 1, 0)) / 2; rows, cols = [], []
    for j in range(12 * n + 1):
        y = 580 - j * L / n; x = np.linspace(-1, 1, across); edge = np.cos(x * PI / 2) ** .7; w = .5 + .05 * np.sin(j / n * 2 * PI) ; rows.append(np.stack([x * w, 0 * x + y, .22 * np.cos(x * 2.4)], -1)); t = tone[j % n] * edge; cols.append(mix(mix(0x000000, 0x1E8CC0, t * 1.5), 0xC8FFF4, np.clip(t * 1.7 - .75, 0, 1)) * np.where(edge < .02, 0, 1)[:, None])
    m = sheet(rows, across); m.c = np.array(cols).reshape(-1, 3); return m

def glow():
    """A round soft light, 2 units wide. It looks to z."""
    n = 14; a = np.linspace(0, 2 * PI, n + 1); q = [0, .2, .42, .68, 1]; m = sheet([np.stack([np.cos(a) * k, np.sin(a) * k, 0 * a], -1) for k in q], n + 1); m.c = mix(0x000000, 0xFFFFFF, np.repeat([np.exp(-(k * 2.1) ** 2) - np.exp(-4.41) if k < 1 else 0 for k in q], n + 1)); return m
def foot(high=7.0):
    """The stem of a mushroom that opens when a rider comes. The hat is `little`."""
    m = tube([(0, -4, 0), (.5, 0, 0), (.25, high * .5, 0), (0, high, 0)], [.95, .8, .5, .42], 7, 5, 9, close=False); k = step(-3, high, m.p[:, 1]); m.c = mix(0x6A4AA0, 0xFFE0E8, k); m.v = .7 + .3 * k; return m

def skins():
    import skins as s
    # The skin of a hat: soft velvet with pale flecks and dark pores.
    d0, d1 = s.cells(21, 60); e0, _ = s.cells(5, 26); fleck = np.clip((.022 - d0) / .012, 0, 1); pore = np.clip((.02 - e0) / .015, 0, 1); h = 1.4 * fleck - pore + .8 * s.soft(3, .05, .05, 3)
    s.save("m04_hat", .74 + .2 * fleck - .16 * pore + .1 * s.soft(7, .1, .1, 3) + .8 * s.lit(s.nd.gaussian_filter(h, 2, mode="wrap")), warm=.8 * s.soft(9, .12, .12, 2))

def sky():
    """art/sky.py paints dark mountains. On them come hanging rocks, far mushrooms, veins of light, and thousands of small lights on the floor."""
    import sky as s; from PIL import Image, ImageDraw, ImageFilter
    im = s.paint(4); W, H = im.size; a = np.asarray(im).astype(float) / 255; m = s.read(4); low, top = m["low"], m["top"]; X = (np.arange(W) + .5) / W * 2 * PI; n = s.Noise(77); dice = np.random.default_rng(12); ang = s.angle((np.arange(H) + .5) / H)[:, None]; k = W / 4096
    def lay(im_, mask, col, soft=0.0):
        if soft: mask = s.nd.gaussian_filter(mask, soft, mode=("nearest", "wrap"))
        return im_ * (1 - mask[..., None]) + col * mask[..., None]
    round_ = lambda f, p: n.sum(np.sin(X) * f + p, np.cos(X) * f, 5)          # Noise that closes around the circle.
    # Three curtains of hanging rock, the far ones pale.
    for i, (y0, long, f, tone, sharp) in enumerate(((.20, .34, 26, .62, 3), (.36, .44, 17, .4, 3), (.62, .62, 9, .16, 2.4))):
        teeth = np.abs(n(np.sin(X) * f * 1.6 + 9 * i, np.cos(X) * f * 1.6)) * 2.0; edge = y0 + .16 * round_(2 + i, 3 * i) - long * np.clip(1 - teeth * 1.5, 0, 1) ** sharp * (.35 + .9 * np.clip(round_(f * .3, 7 + i) + .5, 0, 1))
        mask = np.clip((ang - edge[None]) / .006 + .5, 0, 1); col = (top * .55 * (1 - tone) + low * tone)[None, None] * (1 - .35 * np.clip((ang - edge[None]) / .5, 0, 1))[..., None]; grain = 1 + .28 * n.sum(X[None] * 24 * (i + 1) + 0 * ang, ang * 5 + 3 * i, 4)[..., None]; a = lay(a, mask, np.clip(col * grain, 0, 1)); rim = np.exp(-np.clip(ang - edge[None], 0, 9) / .008) * mask; a = a + rim[..., None] * low * .22
    big = Image.new("RGB", (W, H)); d = ImageDraw.Draw(big); glow = Image.new("RGB", (W, H)); g = ImageDraw.Draw(glow)
    # Far mushrooms, in groups: a dark stem, a hat, and light below it.
    base = np.clip(a * 255, 0, 255).astype(np.uint8); pic = Image.fromarray(base); d = ImageDraw.Draw(pic)
    for size, tone, many in ((9, .8, 70), (17, .62, 46), (30, .42, 16)):
        for _ in range(many):
            x = dice.random() * W; e = dice.uniform(-.24, .10) - (30 - size) * .001; y = float(s.row(e)) * H; r = size * dice.uniform(.6, 1.25) * k; h = r * .62; c = [tuple(int(255 * v) for v in np.clip(rgb(q) * (1 - tone) + low * tone, 0, 1)) for q in (0x4A3478, 0xC03070, 0xFFB468)]
            for off in (-W, 0, W):
                o = x + off
                if not -90 < o < W + 90: continue
                d.polygon([(o - r * .1, y), (o + r * .1, y), (o + r * .22, y + r * 5), (o - r * .22, y + r * 5)], fill=c[0]); d.chord((o - r, y - h, o + r, y + h), 180, 360, fill=c[1]); d.ellipse((o - r, y - r * .13, o + r, y + r * .13), fill=c[2]); g.ellipse((o - r * 1.2, y - r * .3, o + r * 1.2, y + r * .9), fill=tuple(int(v * (1 - tone) * .42) for v in (255, 120, 70)))
                for q in range(6): b = q / 5 * 1.6 - .8; d.ellipse((o + b * r - r * .08, y - h * .62 * (1 - b * b) - r * .06 - h * .1, o + b * r + r * .08, y - h * .62 * (1 - b * b) + r * .06 - h * .1), fill=c[2])
    # Small lights: on the floor in fields and rivers, and on the roof like stars.
    for col, seed, up in (((120, 255, 230), 1, 0), ((255, 150, 90), 2, 0), ((190, 120, 255), 3, 0), ((150, 235, 255), 4, 1)):
        for _ in range(6000 if not up else 1800):
            x = dice.random(); e = dice.uniform(.25, 1.35) if up else -dice.random() ** 1.6 * 1.35 - .06; q = float(n.sum(np.sin(x * 2 * PI) * 5 * np.cos(e) + 9 * seed, np.cos(x * 2 * PI) * 5 * np.cos(e), 4)); 
            if q < (.16 if up else .1) + dice.random() * .3: continue
            y = float(s.row(e)) * H; r = (dice.uniform(.5, 1.3) + (0 if up else 1.4 * abs(e))) * k; f = dice.uniform(.1, 1) ** 1.6 * (.5 if up else .8); c = tuple(int(v * f) for v in col); g.ellipse((x * W - r, y - r * .7, x * W + r, y + r * .7), fill=c)
    light_ = np.asarray(glow).astype(float) / 255; a = np.asarray(pic).astype(float) / 255
    for soft, q in ((0, .8), (2.2 * k, .8), (9 * k, .7), (40 * k, .7)): a = a + (light_ if not soft else s.nd.gaussian_filter(light_, (soft, soft, 0), mode=("nearest", "wrap", "nearest"))) * q
    # Rivers of falling light on the far wall.
    for _ in range(7):
        x = dice.random() * W; w = dice.uniform(1.2, 5) * k; e0, e1 = dice.uniform(.15, .5), dice.uniform(-.3, -.05); d_ = np.minimum(np.abs(np.arange(W) - x), W - np.abs(np.arange(W) - x)) + 0; v = np.exp(-(d_ / w) ** 2)[None] * s.smooth(e0, e0 - .05, ang) * s.smooth(e1, e1 + .1, ang); halo = np.exp(-(d_ / (w * 7)) ** 2)[None] * s.smooth(e0 + .05, e0 - .1, ang) * s.smooth(e1 - .1, e1 + .1, ang); a = a + v[..., None] * V(.6, 1, .95) * .65 + halo[..., None] * V(.1, .4, .5) * .35
    Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)).save(DATA / "sky04.webp", quality=86, method=6); print("sky04.webp", (DATA / "sky04.webp").stat().st_size // 1024, "KB")

if __name__ == "__main__":
    what = sys.argv[1] if len(sys.argv) > 1 else "all"
    if what == "skins": skins(); sys.exit()
    if what == "sky": sky(); sys.exit()
    # Say which tall mushrooms stand in the way.
    import re
    for f, side, lift, size in re.findall(r"\((\d+\.0)(?:f32)?, (-?\d+\.0)(?:f32)?, (-?\d+\.0)(?:f32)?, (\d\.\d)(?:f32)?\)", (Path(__file__).resolve().parent.parent / "src/map_04.blood").read_text()):
        f, side, lift, size = map(float, (f, side, lift, size)); x, y, z, w, rim, _, yaw = at(f); x, z, y = x + np.cos(yaw) * side, z - np.sin(yaw) * side, y + lift; R = (44 if size > 1.15 else 30) * size; d = np.hypot(track[:, 0] - x, track[:, 2] - z) - track[:, 3] - np.minimum(track[:, 4], 9); low = (track[:, 1] < y - 25) & (d < R * .22 + 3); near = (np.abs(track[:, 1] - y) <= 45) & (d < R + 3); 
        if low.any() or near.any(): print("in the way: a mushroom at", f, side, "its stem at", np.flatnonzero(low)[:1] * 3, "its hat at", np.flatnonzero(near)[:1] * 3, "free", round(float(d[near].min()), 1) if near.any() else "")
    t, w, g, s, kids = mother(); t2, w2, g2, s2 = leaning(); inner, shell, crown = hollow()
    whole = [(t, "m04_mother"), (g, "m04_gills"), (w, "m04_warts"), (g2, "m04_gills2"), (w2, "m04_warts2"), (s, "m04_stem"), (kids, "m04_kids"), (t2, "m04_lean"), (s2, "m04_stem2"), (inner, "m04_hollow"), (weld(shell.copy().add(crown)), "m04_crystal")]
    cols = [column(*q) for q in ((-330, 640, 74, 30, 1), (300, 700, 60, 22, 2), (-250, 1180, 80, 34, 3), (560, 780, 84, 36, 4), (250, 1330, 66, 26, 5), (-420, 180, 80, 36, 6), (380, 260, 76, 30, 7), (760, 1250, 80, 34, 8), (240, 420, 48, 18, 9), (560, 1640, 90, 40, 10))]; whole += [(join(cols[:5]), "m04_cols1"), (join(cols[5:]), "m04_cols2")]
    a, b = tower(44, 900, 1.3, 26), tower(30, 800, 3.1, -22); a2, b2 = tower(44, 900, 1.3, 26, True), tower(30, 800, 3.1, -22, True); small = [(a2, "m04_tower1_far"), (b2, "m04_tower2_far"), (little(4.6, 3, 8, 4), "m04_cap_far"), (a, "m04_tower1"), (b, "m04_tower2"), (little(4.6, 3, 16), "m04_cap"), (foot(), "m04_foot"), (jelly(), "m04_jelly"), (light_fall(), "m04_fall"), (glow(), "m04_glow"), (weld(cluster(3, 6, 6)), "m04_spikes1"), (weld(cluster(7, 5, 5)), "m04_spikes2")]
    for m, n in whole + small: m.save(n, *(() if n in PLAIN_ else (SNOW, SHADE)))
    for m, n, f in ((jelly(), "m04_jelly", 220),): m.fewer(f).save(n + "_far", *(() if n in PLAIN_ else (SNOW, SHADE)))
    if len(sys.argv) > 2: look(sys.argv[2], [t.copy().add(g, w, s), t2.copy().add(g2, w2, s2), shell.copy().add(crown), a, little(4.6, 3, 16), jelly()], 600, .6, float(sys.argv[3]) if len(sys.argv) > 3 else .2)
