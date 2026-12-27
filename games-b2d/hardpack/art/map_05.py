"""The Frozen Wave: breakers as high as houses along the way, ships that hang in them, and a lighthouse. Numbers of `whole` things are metres of the map.

    python art/map_05.py            makes the models      python art/map_05.py skins      paints the skins
    python art/map_05.py sky        paints the sky: art/sky.py with a frozen sea in place of its mountains (use this and not art/sky.py alone)
"""
from kit import *
import plan
from scipy.interpolate import CubicSpline, PchipInterpolator
SNOW, SHADE = 0xF4FFFB, 0x8CC8D0
MIST = 0xCCE8E6                                                      # What lies far below: `low` of the map.
SUN = unit(V(.6, .62, .36))                                         # `sun` of the map.
ABYSS, SEA, GLASS, FOAM = 0x0C4C64, 0x169CA4, 0x7CF4DC, 0xF4FFFA
legs, _ = plan.read(5); track, starts = plan.line(legs); START = [int(s) * 3 for s in starts]
def at(far): return track[int(min(max(far, 0) / 3, len(track) - 1))]
def frame(far):
    """The middle of the way, and the direction to its left, with soft steps between the nodes."""
    k = np.clip(far / 3, 0, len(track) - 1.001); i = int(k); f = k - i; a, b = track[i], track[i + 1]
    if abs(a[1] - b[1]) > 12: f = round(f)
    p = a[:3] * (1 - f) + b[:3] * f; yaw = a[6] * (1 - f) + b[6] * f; return p, V(np.cos(yaw), 0, -np.sin(yaw)), V(np.sin(yaw), 0, np.cos(yaw))
def bake(m, through=0.0, low=None, high=None):
    """Put the light of the sun into the colours, because the ice is lit from inside (`glow: 1.0`). Below `low` the net takes the colour of the mist."""
    day = np.clip(m.n @ SUN, 0, 1); up = .5 + .5 * m.n[:, 1]; back = np.clip(-(m.n @ SUN), 0, 1); lit = (rgb(0x86B4C4) * (.66 + .34 * up)[:, None] + rgb(0xFFE8B8) * (.62 * day + through * back)[:, None]) * m.v[:, None]; m.c = np.clip(m.c * lit, 0, 1); m.v[:] = 1
    if low is not None: m.c = mix(MIST, m.c, step(low, high, m.p[:, 1]))
    return m
def join(ms): m = ms[0].copy(); return m.add(*ms[1:]) if len(ms) > 1 else m
def turned_to(m, d):
    """Turn a net so that its front looks along d (one direction, or one for each corner)."""
    if (m.n * d).sum(-1).mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    return m
def smooth_line(pts, n, by=None):
    """A soft curve through points, with n points at even distances."""
    q = np.asarray(pts, float); t = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]); return CubicSpline(t, q)(np.linspace(0, t[-1], n) if by is None else np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(by)), np.array(by) * t[-1]))

# The shape of a breaker from the side: (to the left, up). The body lies on the right, and the lip hangs over the way.
BACK = [(-262, -420), (-205, -190), (-168, -60), (-132, 50), (-88, 132), (-36, 180), (18, 192), (60, 176), (86, 140), (94, 98)]
FACE = [(94, 98), (80, 116), (52, 130), (20, 132), (-12, 118), (-38, 90), (-51, 56), (-48, 24), (-36, 5), (-19, -6)]

def sea(p, n, h, k, seed=1):
    """The colour of frozen water. h goes from 0 at its foot to 1 at its crest, and k is the way along the shape, for the streaks of foam."""
    c = mix(mix(ABYSS, SEA, h * 1.7), GLASS, step(.55, 1.05, h)); return c
def breaker(rows, back, face, seed=1, foam=1.0, wild=1.0, tile=38.0, rib=.9):
    """A net over many shapes from the side. rows: (origin, left, size of the shape, how far the shape leans forward), one for each step along the wave."""
    out = []
    for name, prof in (("back", back), ("face", face)):
        n = len(prof); pts, uv, hs, along = [], [], [], []
        for i, (o, l, f, size, lean) in enumerate(rows):
            q = prof * size; w = (noise(np.stack([np.full(n, i * rib), np.arange(n) * 9.35 / n, np.full(n, seed * 3.7)], -1), 1, seed, 2) * 3.4 * wild) * np.linspace(.6, 1.3, n)
            if i in (0, len(rows) - 1): w = w * 0
            if name == "face": w = w * np.linspace(1, .1, n) ** .5
            pts.append(o + l * (q[:, :1] + 0) + V(0, 1, 0) * (q[:, 1:] + w[:, None] * .7) + f * (lean * np.maximum(q[:, 1:], 0) + w[:, None])); t = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]); uv.append(np.stack([np.full(n, i), t], -1)); hs.append(prof[:, 1]); along.append(t / t[-1])
        m = sheet(pts, n); O = np.repeat([r[0] for r in rows], n, 0); L = np.repeat([r[1] for r in rows], n, 0); mid = O + V(0, 60, 0) * np.repeat([r[3] for r in rows], n)[:, None] + L * 20 * np.repeat([r[3] for r in rows], n)[:, None]
        turned_to(m, (m.p - mid) if name == "back" else (mid - m.p)); step_ = np.linalg.norm(rows[1][0] - rows[0][0]); q = np.array(uv).reshape(-1, 2); m.uv = np.stack([q[:, 0] * step_ / tile, q[:, 1] / tile], -1)
        h = np.clip((np.array(hs).reshape(-1) + 40) / 235, 0, 1); a = np.array(along).reshape(-1); i = q[:, 0]; lines = ridges(np.stack([i * step_, a * 40, 0 * a + seed], -1), (17, 46, 9), seed, 3)
        if name == "back": c = mix(mix(ABYSS, SEA, step(.05, .8, h)), GLASS, step(.72, 1, a) * .75); white = step(.7, .95, lines + .3 * step(.45, .8, a) - .14) * .7 * foam; m.c = mix(c, FOAM, np.maximum(white, step(.93, .995, a) * .9)); m.v = .8 + .2 * step(-.4, .8, m.n[:, 1])
        else: thin = step(.75, .0, a); c = mix(mix(0x0E6478, 0x1FB4B4, step(.05, .5, h)), GLASS, thin * .8); white = step(.66, .9, lines + .16 * thin) * .75 * foam; m.c = mix(c, FOAM, np.maximum(white, step(.06, .0, a) * .9)); m.v = .7 + .3 * step(.0, .5, thin + lines * .4)
        out.append(m)
    return out
def foot(m, across, low, which):
    """Carry one edge of a net down to the height `low`, into the mist. `which` is the first (0) or the last (-1) point of each row."""
    n = len(m.p) // across; e = np.arange(n) * across + (0 if which == 0 else across - 1); p = m.p[e].copy(); p[:, 1] = low; k = len(m.p); mean = m.n[e].mean(0); o = Mesh(p, np.zeros((0, 3), int), m.n[e]); o.c = np.broadcast_to(rgb(MIST), p.shape).copy(); o.v = m.v[e]; o.uv = m.uv[e] + [0, 6]; m.add(o)
    f = np.array([(e[i], e[i + 1], k + i + 1) for i in range(n - 1)] + [(e[i], k + i + 1, k + i) for i in range(n - 1)]); g = np.cross(m.p[f[:, 1]] - m.p[f[:, 0]], m.p[f[:, 2]] - m.p[f[:, 0]]); f = np.where(((g * m.n[f[:, 0]]).sum(1) < 0)[:, None], f[:, ::-1], f); m.f = np.vstack([m.f, f]); return m
def cap(row, back, face, first=True, rim=4.2):
    """The broken end of a breaker: clear ice between the back and the face, with a thick edge of foam."""
    from mathutils.geometry import tessellate_polygon
    o, l, f, size, lean = row; poly = np.vstack([back, face[1:]]) * size; P = o + l * poly[:, :1] + V(0, 1, 0) * poly[:, 1:] + f * (lean * np.maximum(poly[:, 1:], 0)); tri = np.array(tessellate_polygon([[Vector((a, b, 0)) for a, b in poly]])); n = (-f if first else f) * np.ones_like(P); m = Mesh(P, tri, n); g = np.cross(P[tri[:, 1]] - P[tri[:, 0]], P[tri[:, 2]] - P[tri[:, 0]]) @ n[0]; m.f[g < 0] = m.f[g < 0][:, ::-1]
    m.uv = poly / 30 * [1, -1]; h = np.clip((poly[:, 1] / size + 40) / 235, 0, 1); m.c = mix(mix(0x116C88, 0x22A4B0, step(.1, .6, h)), 0x9CFFE8, step(.6, 1, h)); m.v[:] = 1
    top = P[6:len(back) + 9]; r = rim * size ** .5 * np.interp(np.arange(len(top)), [0, 4, len(back) - 7, len(top) - 1], [.5, 1.2, 1.5, .4]); e = tube(top, r, 6, len(top) * 2, 20, lambda p, a, t: .35 * rim * noise(p, 7, 3, 2)); e.c = mix(0xC8F4EC, FOAM, step(-.6, .5, e.n[:, 1])); return m.add(e)
def claw(p, out_, down, long, r, seed):
    """A finger of foam that froze while it fell."""
    d = unit(out_); pts = [p + V(0, r * .5, 0), p + d * long * .16 + V(0, -long * .22, 0), p + d * long * .17 * down + V(0, -long * .6, 0), p - d * long * .1 * down + V(0, -long, 0)]; m = tube(pts, [r, r * .85, r * .5, .12], 5, 5, 18, close=False); k = np.clip((p[1] - m.p[:, 1]) / long, 0, 1); m.c = mix(FOAM, 0x6CE8D8, step(.1, 1, k)); m.v = .9 + .1 * m.n[:, 1]; return m

def great():
    """The wave that everybody sees from the start. The way goes down its inside."""
    a, b = START[3] + 12, START[4] - 4; fars = np.linspace(a, b, 38); back, face = smooth_line(BACK, 17), smooth_line(FACE, 17); rows = []
    for i, s in enumerate(fars): p, l, f = frame(s); q = i / 37; size = np.interp(q, [0, .12, .5, 1], [.86, .85, .8, .68]) ; rows.append((p, l, f, size, -.2 * step(.35, 0, q) + .14 * step(.8, 1, q)))
    k, w = breaker(rows, back, face, 3); foot(k, 17, -1500, 0); ends = cap(rows[0], back, face, True).add(cap(rows[-1], back, face, False, 3)); dice = np.random.default_rng(4); claws = []
    for i in range(1, 37):
        o, l, f, size, lean = rows[i]
        for j in range(2 if i < 20 else 1):
            t = dice.uniform(-.5, .5); q = (back[-1 - 2 * j] if j else back[-1]) * size; p = o + l * q[0] + V(0, q[1] - 2, 0) + f * (lean * q[1] + t * 8); claws.append(claw(p, l * (1 if j else -.6) + f * dice.uniform(-.4, .4), dice.uniform(.4, 1.3), size * dice.uniform(16, 48) * (.6 if j else 1), size * dice.uniform(2.2, 4.4), i))
    # At the mouth, the fingers reach forward.
    o, l, f, size, lean = rows[0]
    for i, q in enumerate(smooth_line(BACK, 40)[24:]): p = o + l * q[0] * size + V(0, q[1] * size, 0) + f * (lean * q[1] * size - 2); claws.append(claw(p, -f + l * dice.uniform(-.1, .5), dice.uniform(-.2, 1.0), dice.uniform(14, 38), dice.uniform(2, 4), 90 + i))
    y = min(o[1] for o, *_ in rows); return bake(k, .5, y - 330, y - 30), bake(w, .9), bake(ends, .8, y - 330, y - 20), bake(join(claws), .7)
def lone(x, y, z, turn, long, size, seed, rows=21, points=14, low=-1800, rib=.6):
    """A breaker that stands alone in the sea. Its ends are low."""
    back, face = smooth_line(BACK, points), smooth_line(FACE, points - 2); f = V(np.sin(turn), 0, np.cos(turn)); l = V(np.cos(turn), 0, -np.sin(turn)); r = []; dice = np.random.default_rng(seed); claws = []
    for i, q in enumerate(np.linspace(-1, 1, rows)):
        k = size * (.16 + .84 * np.cos(q * PI / 2) ** .7) * (1 + .07 * np.cos(i * 2.1 + seed)); o = V(x, y, z) + f * q * long / 2 + l * 26 * np.cos(q * 3 + seed); r.append((o, l, f, k, .0))
        if k > size * .45 and i % 2 == 0: q = back[-1] * k; claws.append(claw(o + l * q[0] + V(0, q[1], 0), -l, dice.uniform(.5, 1.2), k * dice.uniform(24, 60), k * dice.uniform(3, 6), i))
    a, b = breaker(r, back, face, seed, wild=1.5, tile=70, rib=rib); foot(a, points, low, 0); foot(b, points - 2, low, -1) if low > -5e3 else 0; m = a.add(b, *claws); q = np.abs((m.p - V(x, y, z)) @ f) / (long / 2); rise = step(.55, 1.02, q) * 210 * size; return bake(m, .7, y - 260 * size + rise, y + rise)
def ridge():
    """The frozen water below the way. It gets thin below, and it ends in long fangs, so that the way hangs over the sea like a wave."""
    fars = [0.0]
    while fars[-1] < START[12] - 14: fars.append(fars[-1] + 13)
    fars = sorted([f for f in fars if all(abs(f - c) > 5 for c in (START[4], START[10]))] + [c + d for c in (START[4], START[10]) for d in (-3.2, .2)]); prof = [(0, 3, -4), (0, 9, -20), (0, 4, -48), (.35, 0, -84), (.68, 0, -128), (.96, 0, -170)]; parts = []; dice = np.random.default_rng(8); deep = dice.uniform(.55, 1.5, len(fars)); deep[1::2] *= .62
    for side in (1, -1):
        pts, uv, hs = [], [], []
        for i, s in enumerate(fars):
            p, l, f = frame(s); n = at(s); e = n[3] + min(n[4], 9); hole = 0
            for r in (START[2] + 51, START[7] + 51):
                if r + 6 < s < r + 34: hole = 24
            for j, (inner, u, y) in enumerate(prof):
                q = p + l * side * (e * (1 - inner) + u) + V(0, (y if j < 2 else y * (.5 + .5 * deep[i])) - hole * (j < 2), 0); q = q + (l * side * 5 + V(0, 3, 0)) * noise(V(s / 31, j * 1.3, side * 4), 1, 5, 2) * (j > 0); pts.append(q); uv.append((s / 38, j * .55)); hs.append(j / 5)
        m = sheet(pts, len(prof)); L = np.repeat([frame(s)[1] * side for s in fars], len(prof), 0); turned_to(m, L + V(0, -.2, 0)); m.uv = np.array(uv); h = np.array(hs); s = np.repeat(fars, len(prof)); w = ridges(np.stack([s, h * 45, 0 * s + side], -1), (15, 40, 9), 7, 3); m.c = mix(mix(0x4CDCD0, 0x1888A0, h * 2.2), 0x7CE8DC, step(.55, 1, h)); m.c = mix(m.c, FOAM, np.maximum(step(.68, .9, w) * .7 * (h < .5), (h == 0) * .5)); m.v = .8 + .2 * w; parts.append(bake(m, .5))
    return parts

# Ships.
def hull():
    def top(z): return 3.2 + .0042 * z * z * (z > 0) + 4.2 * step(-13, -15, z) + 2.6 * step(-22, -23.5, z) + 1.8 * step(17, 19, z)
    def shape(p):
        x, y, z = np.abs(p[..., 0]), p[..., 1], p[..., 2]; W = 7.0 * np.clip(1 - np.maximum((z - 4) / 27, 0) ** 2.2, 0, 1) ** .8 * (1 - .22 * step(-8, -31, z)); keel = -8.5 + 5 * step(18, 31, z) ** 1.5 + 2.5 * step(-22, -31, z); g = np.clip((y - keel) / 8.0, 0, 1) ** .55 * (1 - .03 * np.maximum(y, 0)); side = (x - W * g) * .75
        d = np.maximum.reduce([side, y - top(z), keel - y, -31 - z]); deck = np.maximum.reduce([x - W * .86, top(z) - 1.3 - y, -29.5 - z]); return np.maximum(d, -deck * .8)
    m = solid(shape, (-8, -10, -32), (8, 13, 32), .55, 1150); y = m.p[:, 1]; band = .5 + .5 * np.sin(y * 2.6 + .06 * m.p[:, 2]); m.c = mix(0x4A2A1C, 0x8A5434, .25 + .5 * band + .35 * noise(m.p, (2, .6, 9), 3, 2)); m.c = mix(m.c, 0xE8B048, step(.82, .95, 1 - np.abs(y - top(m.p[:, 2]) + .8)) * (np.abs(m.n[:, 0]) > .4) * .9); m.c = mix(m.c, 0x2C6470, step(-3, -7, y) * .7); m.snow(.6, rough=.25, size=3); m.light(9, .45, 32); return m.skin(9)
def rig():
    """Masts with yards, ropes and icicles."""
    parts, dice = [], np.random.default_rng(2)
    for z, high, r in ((13, 30, .62), (-3, 38, .75), (-20, 26, .55)):
        parts.append(tube([(0, -2, z), (0, high * .5, z - .4), (0, high, z - 1)], [r, r * .8, r * .35], 6, 3, 6).paint(0x7A4A30))
        for k, wide in ((.42, 11), (.74, 8)):
            y = high * k; parts.append(tube([(-wide, y - .5, z + .5), (0, y, z + .8), (wide, y - .5, z + .5)], [.16, .36, .16], 5, 4, 6).paint(0x6A3E28))
            for i in range(5): x = dice.uniform(-.9, .9) * wide; parts.append(tube([(x, y - .4, z + .6), (x, y - dice.uniform(2, 5), z + .6)], [.3, .02], 4, 1, 6, close=False).paint(0xC8FFF4))
        for e in ((-6, z - 2), (6, z - 2)): parts.append(tube([(e[0], 3, e[1]), (0, high * .9, z - 1)], [.09, .09], 3, 1, 6, close=False).paint(0x5A3A2C))
    parts.append(tube([(0, 6, 27), (0, 13, 44)], [.6, .2], 6, 2, 6).paint(0x7A4A30)); parts.append(tube([(0, 28, 12), (0, 13, 43)], [.09, .09], 3, 2, 6, close=False).paint(0x5A3A2C)); m = join(parts); return m.snow(.55, rough=.2, size=2)
def sails():
    parts = []
    for i, (z, y0, y1, w0, w1) in enumerate(((13.6, 12.4, 3.5, 10.6, 10.2), (13.6, 22, 13.4, 7.6, 9.6), (-2.4, 15.7, 4.5, 10.8, 10.6), (-2.4, 27.9, 17, 7.8, 9.8), (-19.4, 10.7, 6, 10.4, 9.4), (-19.4, 19, 11.8, 7.4, 9.6))):
        rows, cols = [], []; n = 9
        for q in np.linspace(0, 1, 6):
            x = np.linspace(-1, 1, n); torn = 1 - .3 * np.abs(noise(np.stack([x * 3, 0 * x + i * 5, 0 * x], -1), 1, i + 3, 2)) * q ** 2 * 1.6; y = y0 + (y1 - y0) * q * torn; w = w0 + (w1 - w0) * q; rows.append(np.stack([x * w, y, z + 3.6 * np.sin(PI * min(1, q * .86 + .08)) * (1 - .55 * x * x)], -1)); cols.append(np.where((np.arange(n) // 2) % 2 == 0, 0, 1))
        m = sheet(rows, n); turned_to(m, V(0, 0, 1)); k = np.array(cols).reshape(-1); m.c = mix(0xE8604C, 0xFFF4E0, k); q = np.repeat(np.linspace(0, 1, 6), n); m.v = .75 + .25 * np.sin(PI * np.clip(q, .05, .95)); m.c = mix(m.c, 0xD8FFF8, step(.75, 1, q) * .7); m.uv = m.p[:, :2] / 12; parts.append(m)
    f = sheet([[(0, 37.6 - .2 * i, -4 - 1.5 * i + 0), (.5 * np.sin(i * 1.4), 35.2 + .1 * i, -4 - 1.5 * i)] for i in range(5)], 2); f.c = np.broadcast_to(rgb(0xE8604C), f.p.shape).copy(); parts.append(f); return join(parts)
def lamps():
    """The windows at the stern, and three lanterns."""
    parts = []
    for y, xs in ((5.2, (-3.6, -1.2, 1.2, 3.6)), (8.6, (-2.4, 0, 2.4))):
        for x in xs: parts.append(solid(lambda p: np.maximum(ball(p, (x, y, -31), (1.0, 1.3, .5)), -31.6 - p[..., 2]), (x - 1.4, y - 1.7, -32), (x + 1.4, y + 1.7, -30), .35, 26))
    for o in ((0, 14.6, -30), (0, 9.4, 30), (0, 16, -1.6)): parts.append(solid(lambda p: ball(p, o, (.9, 1.25, .9)), V(*o) - 1.6, V(*o) + 1.6, .4, 40))
    m = join(parts); m.c = mix(0xFF9A30, 0xFFF0B0, .5 + .5 * m.n[:, 1]); return m

def frost(o, h, r, seed):
    """A fang of ice that holds something up."""
    m = tube([V(*o) + V(0, -70, 0), V(*o) + V(0, -10, 0), V(*o) + V(0, h * .6, 0), V(*o) + V(0, h, 0)], [r * 2.6, r * 1.5, r * .7, r * .2], 8, 9, 16, lambda p, a, t: r * .25 * noise(p, (5, 16, 5), seed, 2)); k = step(o[1] - 40, o[1] + h, m.p[:, 1]); m.c = mix(mix(MIST, 0x28A8B0, k * 2), 0xB4FFF0, step(.55, 1, k)); m.snow(.6, rough=.4, size=6); return m
def light_house():
    n = 18; an = np.linspace(0, 2 * PI, n + 1); prof = [(8.4, -4), (7.8, 0)] + [(5.7 - 2.3 * (y / 46) ** .75, y) for y in np.arange(1, 46, 2.75)] + [(3.5, 44.6), (5.4, 46), (5.4, 47.4), (3.2, 47.5), (3.2, 48.2)]; roof = [(4.6, 54.4), (4.3, 55.2), (2.4, 57.6), (.9, 60.4), (.5, 61.4), (.7, 62), (.05, 63)]; nets = []
    for q in (prof, roof):
        g = sheet([np.stack([np.sin(an) * r, 0 * an + y, np.cos(an) * r], -1) for r, y in q], n + 1); turned_to(g, np.stack([g.p[:, 0], 0 * g.p[:, 0], g.p[:, 2]], -1)); y = g.p[:, 1]; g.c = mix(0xF6F0E2, 0xE8604C, (np.floor((y - 1) / 5.5) % 2 == 1) * (y < 45)); g.c = np.where((y > 44.5)[:, None], rgb(0xE8B048), g.c); g.c = np.where((y > 54)[:, None], rgb(0x2C6470), g.c); g.uv = np.stack([np.tile(an, len(q)) * .6, y / 12], -1); nets.append(g)
    for y in (12, 24, 35): nets.append(solid(lambda p: ball(p, (0, y, 6.0 - y * .055), (.8, 1.5, .5)), (-1.2, y - 2, 3), (1.2, y + 2, 7), .35, 30).paint(0x1C3C50))
    m = join(nets); m.snow(.62, (-.35, 0, -.25), .3, 4); m.v = .75 + .25 * step(-.8, .5, m.n[:, 1] + m.n[:, 0])
    ice = solid(lambda p: smin(2.0, ball(p, (0, -4, 0), (17, 10, 16)), *[ball(p, (np.sin(a) * 9, 2 + 2 * np.sin(a * 3), np.cos(a) * 9), (5, 7, 5)) for a in np.arange(7) * .9], limb(p, (-5, 0, -4), (-4.4, 26, -3), 4, .8)) + 1.2 * noise(p, 5, 3, 2), (-22, -14, -22), (22, 30, 22), 1.6, 700); ice.c = mix(0x1C98A4, 0xA8FFEC, step(-10, 22, ice.p[:, 1])); ice.snow(.5, rough=.4, size=5).light(14, .5, 32)
    glass = tube([(0, 48, 0), (0, 51, 0), (0, 54.6, 0)], [2.6, 2.9, 2.6], 10, 4, 9); glass.c = mix(0xFFB040, 0xFFF8D0, step(48, 51, glass.p[:, 1])); return m, ice.skin(16), glass
def splash(seed, many=8):
    """A splash that froze: fingers of water around a bowl."""
    dice = np.random.default_rng(seed); parts = []
    for i in range(many):
        a = i / many * 2 * PI + dice.uniform(-.2, .2); d = V(np.sin(a), 0, np.cos(a)); h = dice.uniform(1.5, 3.4); w = dice.uniform(.9, 1.5); parts.append(tube([d * .35 + V(0, -.5, 0), d * .75 + V(0, h * .35, 0), d * (.8 + w * .35) + V(0, h * .8, 0), d * (.8 + w * .62) + V(0, h * .94, 0), d * (.8 + w * .8) + V(0, h * 1.02, 0), d * (.8 + w * .95) + V(0, h * 1.03, 0)], [.42, .3, .17, .1, .27, .05], 5, 7, 6, close=False))
    m = join(parts); m.c = mix(mix(0x1C98A4, 0x7CF0DC, step(-.3, 1.6, m.p[:, 1])), FOAM, step(1.4, 3, m.p[:, 1])); m.snow(.6, rough=.3, size=1); return m
def beam():
    """Light that goes out from the lighthouse along z, 1 unit long: two flat fans. It is light on light."""
    parts = []; x = np.array([-1, -.5, 0, .5, 1]); z = np.linspace(0, 1, 7)
    for up in (0, 1): m = sheet([np.stack([x * (.01 + .13 * t) * (1 - up), x * (.01 + .1 * t) * up, 0 * x + t], -1) for t in z], 5); m.c = mix(0x000000, 0xFFD890, np.repeat((1 - z) ** 1.6, 5) * np.tile([0, .3, .62, .3, 0], 7)); parts.append(m)
    return join(parts)
def glow():
    n = 20; a = np.linspace(0, 2 * PI, n + 1); q = [0, .12, .26, .42, .6, .8, 1]; m = sheet([np.stack([np.cos(a) * k, np.sin(a) * k, 0 * a], -1) for k in q], n + 1); m.c = mix(0x000000, 0xFFFFFF, np.repeat([np.exp(-(k * 2.1) ** 2) - np.exp(-4.41) if k < 1 else 0 for k in q], n + 1)); return m
def drops(seed):
    """Drops of the sea that froze in the air."""
    dice = np.random.default_rng(seed); parts = []
    for i in range(7): o = dice.uniform(-1, 1, 3) * (5, 4, 5); r = dice.uniform(.25, .9); m = solid(lambda p: smin(.2, ball(p, (0, 0, 0), r), ball(p, (r * .3, r * 1.1, 0), r * .4)), (-r * 1.5,) * 3, (r * 1.5, r * 2, r * 1.5), r / 3, 40); m.c = mix(0x58D8D0, 0xF0FFFA, step(-.7, .7, m.n[:, 1])); parts.append(m.move(o))
    return join(parts)
def gull():
    """A white bird: its body and its two wings are one net each, so that the game can beat them."""
    b = solid(lambda p: smin(.08, ball(p, (0, 0, 0), (.16, .15, .5)), ball(p, (0, .1, .5), .13), limb(p, (0, .08, .6), (0, .04, .78), .05, .01)), (-.3, -.3, -.7), (.3, .4, .9), .06, 70); b.c = mix(0xC8DCE4, 0xFFFFFF, .5 + .5 * b.n[:, 1]); b.c = np.where((b.p[:, 2] > .62)[:, None], rgb(0xF0A030), b.c)
    w = sheet([[(0, .05, .22), (0, .05, -.26)], [(.6, .12, .3), (.6, .12, -.2)], [(1.2, .1, .14), (1.2, .1, -.2)], [(1.85, -.02, -.16), (1.85, -.02, -.26)]], 2); turned_to(w, V(0, 1, 0)); w.c = mix(0xF8FFFF, 0x3C5868, step(1.1, 1.8, w.p[:, 0])); return b, w

def skins():
    import skins as s
    # Frozen water: long streaks of foam that run up the wave, and a net of clear veins.
    a = 1 - np.abs(s.bent(s.soft(31, .05, .26, 2), .03 * s.soft(32, .09, .12), .03 * s.soft(33, .08, .1))); b = 1 - np.abs(s.bent(s.soft(35, .022, .1, 2), .02 * s.soft(36, .05, .07), 0)); foam = np.clip((a - .84) / .16, 0, 1) ** 1.3; fine = np.clip((b - .88) / .12, 0, 1); h = foam + .4 * fine + .5 * s.soft(37, .06, .14, 2)
    s.save("m05_sea", .66 + .34 * foam + .16 * fine + .1 * s.soft(38, .14, .2, 2) + .7 * s.lit(s.nd.gaussian_filter(h, 2.2, mode="wrap")), tint=(.95, 1, 1))

def sky():
    """art/sky.py with waves in place of mountains. Then breakers as high as mountains come in front of them, from the same nets as the near ones."""
    import sky as s; from PIL import Image, ImageDraw
    def land(m, dice):
        p = (np.arange(s.GRID) - s.GRID / 2) * s.CELL; X, Z = np.meshgrid(p, p); n = s.Noise(91); far = np.hypot(X, Z); h = np.zeros_like(X)
        for turn, long, high, seed in ((.35, 2600, 300, 0), (.8, 1500, 170, 5), (-.1, 800, 90, 9), (.5, 380, 34, 13)):
            u = (X * np.cos(turn) + Z * np.sin(turn)) / long + n.sum(X / 5200 + seed, Z / 5200, 3) * 1.1; v = u - np.floor(u); w = np.where(v < .62, (v / .62) ** 1.8, (1 - (v - .62) / .38) ** 1.4); h += high * w * (.4 + 1.2 * s.smooth(-.4, .5, n.sum(X / 2600 + 3 * seed, Z / 2600, 2)))
        return h * m["peaks"] * (1 + .8 * s.smooth(5000, 15000, far)) + 1, X, Z
    s.land = land; im = s.paint(5); W, H = im.size; m = s.read(5); low = m["low"]; dice = np.random.default_rng(6); sun = m["sun"]; UP = 2; el = s.angle((np.arange(H) + .5) / H)[:, None, None]; k = step(-.02, -.12, el); px = np.asarray(im).astype(float) / 255 * (1 - k) + low * k; pic = Image.fromarray((px * 255 + .5).astype(np.uint8)).resize((W * UP, H * UP), Image.BICUBIC); d = ImageDraw.Draw(pic); eye = 1180; waves = []
    for far, size, many in ((10500, 13, 20), (6800, 9, 12), (4000, 5.4, 7)):
        for i in range(many):
            a = (i + dice.uniform(-.38, .38)) / many * 2 * PI; f = far * dice.uniform(.82, 1.2); q = size * dice.uniform(.72, 1.18) * f / far; waves.append((f, lone(np.sin(a) * f, -eye, np.cos(a) * f, 1.1 + dice.uniform(-.7, .7), q * dice.uniform(430, 760), q, int(dice.integers(1, 90)), 49, 31, low=-9e3, rib=.2)))
    for f, w in sorted(waves, key=lambda q: -q[0]):
        p = w.p; az = np.arctan2(p[:, 0], p[:, 2]) / (2 * PI) * W; h = np.hypot(p[:, 0], p[:, 2]); el = np.arctan2(p[:, 1], h); y = s.row(el) * H; col = w.c * (.8, .93, 1.02); thin = np.clip(1 - np.exp(-(h / 12500) ** 1.3), 0, 1); haze = thin + (1 - thin) * step(-.03, -.17, el); col = col * (1 - haze[:, None]) + low * haze[:, None]
        t = w.f; o = np.argsort(-h[t].mean(1)); view = np.einsum("ij,ij->i", np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]]), -p[t[:, 0]])
        for q in o:
            if view[q] <= 0: continue
            x = az[t[q]].copy(); x += W * (x < 0)
            if np.ptp(x) > W / 2: x[x < W / 2] += W
            c = tuple(int(v) for v in np.clip(col[t[q]].mean(0), 0, 1) * 255); pts = [(a * UP, b * UP) for a, b in zip(x, y[t[q]])]; d.polygon(pts, fill=c, outline=c)
            if x.max() > W: d.polygon([(a - W * UP, b) for a, b in pts], fill=c, outline=c)
    pic.resize((W, H), Image.LANCZOS).save(DATA / "sky05.webp", quality=86, method=6); print("sky05.webp", (DATA / "sky05.webp").stat().st_size // 1024, "KB")

if __name__ == "__main__":
    what = sys.argv[1] if len(sys.argv) > 1 else "all"
    if what == "skins": skins(); sys.exit()
    if what == "sky": sky(); sys.exit()
    k, w, ends, claws = great(); flank = ridge(); far_ = [[lone(*q) for q in l] for l in (((-430, -280, 330, .25, 520, 1.25, 11), (-330, -640, 940, -.2, 560, 1.4, 13), (300, -830, 1500, .5, 620, 1.9, 21), (660, -720, 1040, 2.9, 460, 1.2, 19)), ((300, -860, 190, -1.4, 480, 1.1, 12), (680, -1010, 600, 2.9, 520, 1.25, 14), (740, -1330, 1000, 3.3, 560, 1.3, 15), (40, -1240, 1230, -.35, 480, 1.2, 16), (600, -1500, 1600, 2.3, 620, 1.5, 17), (-330, -1050, 900, -.2, 560, 1.4, 18)))]
    tower, ice, glass = light_house(); body, wing = gull()
    fang = []
    for f, u, h in ((1078, 23, 34), (1078, -23, 30), (1112, 24, 27), (1112, -24, 36)): p, l, d = frame(f); fang.append(frost(p + l * u + V(0, -6, 0), h, 5.5, int(f + u)))
    for m, n in ((k, "m05_back"), (w, "m05_face"), (ends, "m05_ends"), (claws, "m05_claws"), (flank[0], "m05_ridge1"), (flank[1], "m05_ridge2"), (join(far_[0]), "m05_far1"), (join(far_[1]), "m05_far2"), (hull(), "m05_hull"), (rig(), "m05_rig"), (sails(), "m05_sails"), (lamps(), "m05_lamps"), (tower, "m05_tower"), (ice, "m05_rock"), (glass, "m05_glass"), (join(fang), "m05_fangs"), (drops(3), "m05_drops"), (splash(2), "m05_splash1"), (splash(5, 6), "m05_splash2"), (hull().fewer(330), "m05_hull_far"), (splash(2, 5).fewer(110), "m05_splash1_far"), (splash(5, 5).fewer(110), "m05_splash2_far")): m.save(n, SNOW, SHADE)
    for m, n in ((beam(), "m05_beam"), (glow(), "m05_glow"), (body, "m05_gull"), (wing, "m05_wing")): m.save(n)
    if len(sys.argv) > 2: look(sys.argv[2], [k.copy().add(w, ends, claws), hull().add(rig(), sails(), lamps()), tower.copy().add(ice, glass), far_[0][0]], 760, float(sys.argv[3]) if len(sys.argv) > 3 else .6, .12)
