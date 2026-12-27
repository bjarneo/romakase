"""Clockwork Pass: a clock as high as a mountain, the hall of its gears, a railway in the sky and a sphere of turning rings.

    python art/map_06.py            makes the models, and writes the way of the railway into src/map_06.blood
    python art/map_06.py sky        paints the sky: art/sky.py, then gears and towers in front of its mountains (use this and not art/sky.py alone)
"""
from kit import *
import plan, re
from scipy.interpolate import CubicSpline, PchipInterpolator
import kit
def tube(points, radii, *a, **k): return kit.tube(points, [radii] * len(points) if np.ndim(radii) == 0 else radii, *a, **k)
SNOW, SHADE = 0xFFFAF2, 0xB8A4C8
MIST = 0xF4D2A4                                                      # `low` of the map.
SUN = unit(V(.70, .64, -.30))                                         # `sun` of the map.
BRASS, GOLD, COPPER, IRON, GREEN, CREAM = 0xC08838, 0xF2C25C, 0xB85C34, 0x3A3444, 0x3C9A8C, 0xFFF2D6
PLAIN = ["m06_" + n for n in "dial rail1 rail2 hour minute second coach lamp lamp_far pier".split()]   # These have no skin, so the game gives them their snow.
legs, _ = plan.read(6); track, starts = plan.line(legs); START = [int(s) * 3 for s in starts]
def at(far): return track[int(min(max(far, 0) / 3, len(track) - 1))]
def frame(far):
    """The middle of the way, and the directions to its left and down the way, with soft steps between the nodes."""
    k = np.clip(far / 3, 0, len(track) - 1.001); i = int(k); f = k - i; a, b = track[i], track[i + 1]
    if abs(a[1] - b[1]) > 12: f = round(f)
    p = a[:3] * (1 - f) + b[:3] * f; yaw = a[6] * (1 - f) + b[6] * f; return p, V(np.cos(yaw), 0, -np.sin(yaw)), V(np.sin(yaw), 0, np.cos(yaw))
def join(ms): m = ms[0].copy(); return m.add(*ms[1:]) if len(ms) > 1 else m
def bake(m, low=None, high=None, warm=.8):
    """Put the light of the sun into the colours, for things that stand in the mist (`glow: 1.0`). Below `low` they take its colour."""
    day = np.clip(m.n @ SUN, 0, 1); up = .5 + .5 * m.n[:, 1]; lit = (rgb(0xA08CA8) * (.62 + .38 * up)[:, None] + rgb(0xFFCE8C) * (warm * day)[:, None]) * m.v[:, None]; m.c = np.clip(m.c * lit, 0, 1); m.v[:] = 1
    if low is not None: m.c = mix(MIST, m.c, step(low, high, m.p[:, 1]))
    return m
def weld(m, skin=True):
    """Join corners that are the same: it makes the files much smaller. Without a skin, the places in the skin do not count."""
    key = [m.p * 40, m.n * 7, m.c * 40, m.s[:, None] * 20, m.v[:, None] * 20] + ([m.uv * 40] if skin else []); _, first, back = np.unique(np.round(np.hstack(key)), axis=0, return_index=True, return_inverse=True); o = Mesh(m.p[first], back.reshape(-1)[m.f], m.n[first])
    for k in ("c", "s", "v", "glow", "uv"): setattr(o, k, getattr(m, k)[first])
    q = o.f; o.f = q[(q[:, 0] != q[:, 1]) & (q[:, 1] != q[:, 2]) & (q[:, 0] != q[:, 2])]; return o
def outside(m, axis, side):
    """Take away the faces of a wheel that look at the middle of the train."""
    m.f = m.f[m.n[m.f[:, 0]][:, axis] * side > -.6]; use, back = np.unique(m.f, return_inverse=True); o = Mesh(m.p[use], back.reshape(-1, 3), m.n[use])
    for k in ("c", "s", "v", "glow", "uv"): setattr(o, k, getattr(m, k)[use])
    return o
def smooth_line(pts, n):
    q = np.asarray(pts, float); t = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]); return CubicSpline(t, q)(np.linspace(0, t[-1], n))
def quads(q, col, out=None, uv=.25):
    """Flat pieces with four corners each. `out` is a point inside, so that all pieces look away from it, or None to keep their order."""
    q = np.asarray(q, float).reshape(-1, 4, 3); n = unit(np.cross(q[:, 2] - q[:, 0], q[:, 3] - q[:, 1]))
    if out is not None: bad = ((q.mean(1) - np.asarray(out, float)) * n).sum(-1) < 0; q[bad] = q[bad][:, ::-1]; n[bad] *= -1
    k = np.arange(len(q))[:, None] * 4; f = np.concatenate([k + [0, 1, 2], k + [0, 2, 3]], 0); m = Mesh(q.reshape(-1, 3), f, np.repeat(n, 4, 0)); ax = np.abs(m.n).argmax(1); u = np.where(ax == 0, m.p[:, 2], m.p[:, 0]); v = np.where(ax == 1, m.p[:, 2], m.p[:, 1]); m.uv = np.stack([u, v], -1) * uv; c = np.asarray([rgb(x) for x in col] if isinstance(col, list) else rgb(col)); m.c = np.repeat(c, 4, 0) if c.ndim == 2 else np.broadcast_to(c, m.p.shape).copy(); return m
def block(c, half, col, turn=0.0, uv=.25, taper=1.0, faces="xyzXYZ"):
    """A box around c. `taper` makes its top smaller."""
    h = np.asarray(half, float); s = [V(a, b, d) for a, b, d in ((-1, -1, -1), (1, -1, -1), (1, 1, -1), (-1, 1, -1), (-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1))]; p = np.array([q * h * ((taper if q[1] > 0 else 1), 1, (taper if q[1] > 0 else 1)) for q in s]); co, si = np.cos(turn), np.sin(turn); p = p @ np.array([[co, 0, -si], [0, 1, 0], [si, 0, co]]) + np.asarray(c, float)
    side = {"z": (0, 1, 2, 3), "Z": (4, 5, 6, 7), "x": (0, 3, 7, 4), "X": (1, 2, 6, 5), "y": (0, 1, 5, 4), "Y": (3, 2, 6, 7)}; return quads([[p[i] for i in side[k]] for k in faces], col, c, uv)
def on(m, o, x, y, z):
    """Put a net into other directions: its x, y and z become these three."""
    B = np.array([x, y, z], float); m.p = m.p @ B + o; m.n = unit(m.n @ B); return m

# Gears. They stand upright, look along z, and have a radius of 1.
def gear(teeth, inner=.74, spokes=6, thick=.11, cols=(BRASS, GOLD, COPPER, GREEN), hub=.2, detail=4, root=None):
    root = root or 1 - 3.1 / teeth; a = np.arange(teeth)[:, None] * 2 * PI / teeth; w = 2 * PI / teeth
    if detail == 4: an = (a + V(0, .2, .46, .66)[None] * w).ravel(); r = np.tile([root, 1, 1, root], teeth)
    else: an = (a + V(0, .45)[None] * w).ravel(); r = np.tile([root, 1], teeth)
    P = lambda an, r, z: np.stack([np.sin(an) * r, np.cos(an) * r, 0 * an + z], -1); n = len(an); i, j = np.arange(n), (np.arange(n) + 1) % n; parts = []; g = (np.floor(np.arange(n) / 2) % 2 == 0)
    for z in (thick, -thick):
        q = np.stack([P(an, r, z)[i], P(an, r, z)[j], P(an, 0 * r + inner, z)[j], P(an, 0 * r + inner, z)[i]], 1); parts.append(quads(q, cols[0], (0, 0, 0), 3))
        rim = np.linspace(0, 2 * PI, teeth + 1); o, s = inner + (root - inner) * .62, thick * 1.18 * np.sign(z)
        if detail == 4: parts.append(quads(np.stack([P(rim[:-1], 0 * rim[1:] + o, s), P(rim[1:], 0 * rim[1:] + o, s), P(rim[1:], 0 * rim[1:] + inner, s), P(rim[:-1], 0 * rim[1:] + inner, s)], 1), cols[1], (0, 0, 0), 3))
    parts.append(quads(np.stack([P(an, r, thick)[i], P(an, r, thick)[j], P(an, r, -thick)[j], P(an, r, -thick)[i]], 1), cols[1], (0, 0, 0), 3))
    rim = np.linspace(0, 2 * PI, (teeth if detail == 4 else 14) + 1); m = quads(np.stack([P(rim[:-1], 0 * rim[1:] + inner, thick * 1.15), P(rim[1:], 0 * rim[1:] + inner, thick * 1.15), P(rim[1:], 0 * rim[1:] + inner, -thick * 1.15), P(rim[:-1], 0 * rim[1:] + inner, -thick * 1.15)], 1), cols[2], (0, 0, 0), 3); m.f = m.f[:, ::-1]; m.n = -m.n; parts.append(m)
    for k in range(spokes):
        b = k / spokes * 2 * PI; d, s = V(np.sin(b), np.cos(b), 0), V(np.cos(b), -np.sin(b), 0); z = V(0, 0, thick * .7); lo, hi = d * hub * .7, d * (inner + .02); wl, wh = s * .085, s * .05; mid = (lo + hi) / 2 * .85; ml = s * .035
        for a0, a1, b0, b1 in ((lo, wl, mid, ml), (mid, ml, hi, wh)): parts.append(quads([[a0 - a1 + z, a0 + a1 + z, b0 + b1 + z, b0 - b1 + z], [a0 - a1 - z, a0 + a1 - z, b0 + b1 - z, b0 - b1 - z], [a0 - a1 - z, a0 - a1 + z, b0 - b1 + z, b0 - b1 - z], [a0 + a1 - z, a0 + a1 + z, b0 + b1 + z, b0 + b1 - z]], cols[2], (a0 + b0) / 2, 3))
    if spokes:
        rim = np.linspace(0, 2 * PI, 13)
        for z, r0, r1, c in ((thick * 1.5, hub, .0, cols[3]), (-thick * 1.5, hub, .0, cols[3])): parts.append(quads(np.stack([P(rim[:-1], 0 * rim[1:] + r0, z), P(rim[1:], 0 * rim[1:] + r0, z), P(rim[1:], 0 * rim[1:] + r1, z * 1.5), P(rim[:-1], 0 * rim[1:] + r1, z * 1.5)], 1), c, (0, 0, 0), 3))
        parts.append(quads(np.stack([P(rim[:-1], 0 * rim[1:] + hub, thick * 1.5), P(rim[1:], 0 * rim[1:] + hub, thick * 1.5), P(rim[1:], 0 * rim[1:] + hub, -thick * 1.5), P(rim[:-1], 0 * rim[1:] + hub, -thick * 1.5)], 1), cols[1], (0, 0, 0), 3))
    m = join(parts); return m

# The clock. x is to the left of the way, y is up from the way, z goes down the way, and its middle is at (0, HIGH, 0).
HIGH, WIDE = 74.0, 92.0
def arc(r, a, z=0.0): return np.stack([np.sin(a) * r, np.cos(a) * r + HIGH, 0 * a + z], -1)
def dial():
    """The ring of hours. It is open below, where the way goes through."""
    gap = .36; a = np.linspace(-PI + gap, PI - gap, 61); parts = []; f = lambda r0, r1, z0, z1, c, n=a: quads(np.stack([arc(r0, n[:-1], z0), arc(r0, n[1:], z0), arc(r1, n[1:], z1), arc(r1, n[:-1], z1)], 1), c, (0, HIGH, 40), .06)
    parts += [f(62, 90, -1, -1, CREAM), f(58, 62, -3, -3, GOLD), f(90, 97, -5, -5, BRASS), f(58, 58, -3, 4, COPPER), f(90, 90, -1, -5, GOLD), f(97, 97, -5, 8, BRASS), f(78.4, 79.4, -1.3, -1.3, IRON)]
    for k in range(60):                                              # The minutes.
        b = k / 60 * 2 * PI
        if abs(b - PI) < gap + .03: continue
        w = .016 if k % 5 == 0 else .006; parts.append(quads([arc(80.5, V(b - w, b + w), -1.4).tolist() + arc(88.5, V(b + w, b - w), -1.4).tolist()], COPPER if k % 5 == 0 else IRON, (0, HIGH, 40)))
    marks = {1: "I", 2: "II", 3: "III", 4: "IV", 5: "V", 7: "VII", 8: "VIII", 9: "IX", 10: "X", 11: "XI", 12: "XII"}
    for h, t in marks.items():                                       # The hours, in the letters of old clocks. The viewer has +x on the left.
        b = -h / 12 * 2 * PI; d, s = V(np.sin(b), np.cos(b), 0), V(-np.cos(b), np.sin(b), 0); wide = {"I": 2.6, "V": 6.4, "X": 6.4}; x = -sum(wide[c] for c in t) / 2; o = V(0, HIGH, -1.5)
        def bar(x0, x1, w): parts.append(quads([[o + d * 64 + s * (x0 - w), o + d * 64 + s * (x0 + w), o + d * 77 + s * (x1 + w), o + d * 77 + s * (x1 - w)]], IRON, (0, HIGH, 40)))
        for c in t:
            m = x + wide[c] / 2
            if c == "I": bar(m, m, .8)
            if c == "V": bar(m, m - 2.2, 1.0); bar(m, m + 2.2, .55)
            if c == "X": bar(m + 2.2, m - 2.2, 1.0); bar(m - 2.2, m + 2.2, .55)
            x += wide[c]
    for k in range(10):                                              # Spokes, and the ring around the axis.
        b = (k + .5) / 10 * 2 * PI
        if abs(b - PI) < .5: continue
        d, s = V(np.sin(b), np.cos(b), 0), V(np.cos(b), -np.sin(b), 0); o = V(0, HIGH, -1.5); parts.append(quads([[o + d * 14 - s * 1.6, o + d * 14 + s * 1.6, o + d * 38 + s * .8, o + d * 38 - s * .8], [o + d * 38 - s * .8, o + d * 38 + s * .8, o + d * 59 + s * 2.6, o + d * 59 - s * 2.6]], GOLD, (0, HIGH, 40))); parts.append(on(gear(8, .5, 0, .1, detail=2), o + d * 38, V(1, 0, 0) * 5, V(0, 1, 0) * 5, V(0, 0, 1) * 5))
    full = np.linspace(-PI, PI, 25); parts += [f(9, 15, -2.4, -2.4, COPPER, full), f(0, 9, -5, -3.4, GOLD, full), f(28, 30, -1.8, -1.8, BRASS, full), f(9, 9, -2, -5, BRASS, full)]
    gate = [(-31, -26, -4), (-31, 14, -4), (-24, 34, -4), (-11, 45, -4), (0, 48, -4), (11, 45, -4), (24, 34, -4), (31, 14, -4), (31, -26, -4)]; t = tube(smooth_line(gate, 21), 3.0, 7, 20, 9); t.c = mix(COPPER, GOLD, step(-.4, .5, t.n[:, 1] - t.n[:, 2])); parts.append(t)
    for x in (-31, 31): parts.append(block((x, 16, -4), (4.6, 2.2, 4.6), GOLD)); parts.append(block((x, -22, -4), (5.6, 6, 5.6), IRON))
    return outside(join(parts), 2, -1)
def hand(long, wide, col, tail=.22, moon=True):
    """A hand of the clock. It points up from its axis."""
    z = -.6; p = [(0, -long * tail), (wide * .8, -long * tail * .5), (wide * .45, 0), (wide * .38, long * .5), (wide, long * .68), (wide * .3, long * .82), (0, long)]; q = [[V(-p[i][0], p[i][1], z), V(p[i][0], p[i][1], z), V(p[i + 1][0], p[i + 1][1], z), V(-p[i + 1][0], p[i + 1][1], z)] for i in range(len(p) - 1)]; m = quads(q, col, (0, long * .4, 9))
    if moon: m.add(on(gear(12, .6, 0, .12, (col, GOLD, col, col), detail=2), V(0, long * .6, z - .4), V(1, 0, 0) * wide * 1.7, V(0, 1, 0) * wide * 1.7, V(0, 0, 1) * wide * 1.7))
    return outside(m, 2, -1)

# The mountain around the clock.
OUT = [(20, -400), (70, -372), (128, -300), (168, -190), (180, -70), (166, 24), (126, 94), (66, 150), (0, 186)]
IN = [(80, -190), (80, -70), (77, 10), (66, 62), (39, 97), (0, 110)]
def both(pts, n): h = smooth_line(pts, n); return np.vstack([h, (h[:-1] * [-1, 1])[::-1]])
def paper(rows, tile=95.0):
    """Places in the skin for a net of rows, from the real distances between its points."""
    q = np.array(rows); a = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=-1).mean(1))]); b = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q, axis=1), axis=-1).mean(0))]); return np.stack(np.meshgrid(b, a), -1).reshape(-1, 2) / tile
def mountain():
    """The rock outside. Its front has a round hole for the clock, and its back a gate for the way out."""
    out = both(OUT, 23); n = len(out); a0, a1 = START[4] + 4, START[5] - 6; fars = np.linspace(a0, a1 - 44, 13); rows = []; mark = []
    def rock(p, k): return (ridges(p, (95, 150, 95), 5, 4) - .42) * 110 * k + noise(p, 30, 9, 2) * 7 * k
    def outer(s, i):
        p, l, f = frame(s); peak = 1 + .62 * np.exp(-((s - a0 - 70) / 62) ** 2) + .3 * np.exp(-((s - a0 - 210) / 40) ** 2); q = out * [1, 1]; y = np.where(q[:, 1] > 40, 40 + (q[:, 1] - 40) * peak, q[:, 1]); P = p + l * q[:, :1] + V(0, 1, 0) * y[:, None]; d = unit(np.stack([q[:, 0], np.maximum(y - 20, -40)], -1)); r = rock(P, 1.0); return P + (l * d[:, :1] + V(0, 1, 0) * d[:, 1:]) * r[:, None]
    p, l, f = frame(START[4]); first = outer(fars[0], 0); ang = np.arctan2(out[:, 0], out[:, 1] - HIGH); hole = p + l * (np.sin(ang) * 95)[:, None] + V(0, 1, 0) * (HIGH + np.cos(ang) * 95)[:, None]
    for t in np.linspace(0, 1, 8)[:-1]: P = hole * (1 - t) + first * t; k = np.sin(PI * t) ** .7; rows.append(P + f * (-6 + 34 * t - 14 * k + rock(P + 90, k) * .75)[:, None])
    for i, s in enumerate(fars): rows.append(outer(s, i))
    last = rows[-1]; p, l, f = frame(a1); inn = both(IN, 23) + [0, 0]; hole = p + l * inn[:, :1] + V(0, 1, 0) * inn[:, 1:]
    for t in (.35, .7, 1): P = last * (1 - t) + hole * t; k = np.sin(PI * t); rows.append(P + f * (-6 * k + rock(P + 50, k) * .3)[:, None])
    m = sheet(rows, n); c = frame((a0 + a1) / 2)[0] - V(0, 60, 0)
    if ((m.p - c) * m.n).sum(-1).mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    s = np.repeat(np.arange(len(rows)), n) * 24; m.uv = paper(rows); w = ridges(m.p, (60, 40, 60), 3, 3); m.c = mix(mix(0x7A4A50, 0xD8946A, step(.3, .8, w)), 0x9A6C74, step(-40, -200, m.p[:, 1] - p[1])); high_ = step(-120, 160, m.p[:, 1] - p[1]); white = step(.5, .66, m.n[:, 1] + .3 * noise(m.p, (26, 60, 26), 4, 3) + .22 * high_); m.c = mix(m.c, 0xFFF8F0, white); y = p[1]; return bake(m, y - 350, y - 150, 1.0)
def peak(x, y, z, high, wide, seed):
    """A mountain that stands beside the clock. y is the height of its top."""
    n = 24; a = np.linspace(0, 2 * PI, n + 1); rows = []
    for t in np.array([0, .04, .09, .16, .25, .36, .5, .66, .82, 1]): R = wide * (t ** .82); q = np.stack([np.sin(a) * R, 0 * a - high * t ** .92, np.cos(a) * R], -1); k = (ridges(q + seed * 40, (170, 320, 170), seed, 4) - .42) * 330 * t ** .6 * (1 - .4 * t); k[-1] = k[0]; rows.append(V(x, y, z) + q * [1, 1, 1] + np.stack([np.sin(a) * k, .35 * k, np.cos(a) * k], -1))
    rows[0][:] = V(x, y, z); m = sheet(rows, n + 1); c = V(x, y - high * .6, z)
    if ((m.p - c) * m.n).sum(-1).mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    m.uv = paper(rows, 170.0); w = ridges(m.p, (60, 40, 60), 3, 3); d = (y - m.p[:, 1]) / high; m.c = mix(0x7A4A50, 0xD8946A, step(.3, .8, w)); m.c = mix(m.c, 0xFFF8F0, step(.5, .66, m.n[:, 1] + .3 * noise(m.p, (26, 60, 26), 4, 3) + .34 * step(.5, .05, d))); return bake(m, y - high * .85, y - high * .35, .95)
def hall():
    """The inside: walls of brass, ribs, and the light of a furnace from below."""
    prof = both(IN, 11); n = len(prof); a0, a1 = START[4] + 2, START[5] - 6; fars = np.linspace(a0, a1, 28); rows = [frame(s)[0] + frame(s)[1] * prof[:, :1] + V(0, 1, 0) * prof[:, 1:] for s in fars]; m = sheet(rows, n); mid = np.repeat([frame(s)[0] + V(0, 20, 0) for s in fars], n, 0)
    if ((mid - m.p) * m.n).sum(-1).mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    y = np.tile(prof[:, 1], len(fars)); s = np.repeat(fars, n); t = np.tile(np.arange(n), len(fars)); m.uv = np.stack([s / 20, t * 1.05], -1); band = np.where(np.repeat(np.arange(len(fars)), n) % 3 == 0, .72, 1.0); m.c = mix(mix(0x8A5630, 0xC88C44, step(-20, 100, y)), 0xFF8A3C, step(20, -70, y) * .85) * (band * (.62 + .38 * step(-60, 60, y)))[:, None]; m.c = mix(m.c, MIST, step(-90, -170, y)); parts = [m]
    for i, s in enumerate(np.linspace(a0 + 8, a1 - 4, 10)):
        p, l, f = frame(s); r = tube([p + l * u * .97 + V(0, h * .97, 0) for u, h in smooth_line(both(IN, 9), 15)], 3.2 if i else 4.5, 5, 14, 12); yy = r.p[:, 1] - p[1]; r.c = mix(mix(COPPER, GOLD, step(-60, 90, yy)), MIST, step(-80, -160, yy)) * (.62 + .38 * np.clip(r.n @ unit(V(0, -.4, -.9)), 0, 1))[:, None]; parts.append(r)
    glass = []
    for i, s in enumerate(np.linspace(a0 + 21, a1 - 17, 9)):
        p, l, f = frame(s)
        for side in (1, -1):
            for d in (-5, 5):
                b = [p + l * side * 74.0 + V(0, 8, 0), p + l * side * 65.5 + V(0, 46, 0), p + l * side * 58 + V(0, 62, 0)]; w = f * 3.4; glass.append(quads([[b[0] + f * d - w, b[0] + f * d + w, b[1] + f * d + w, b[1] + f * d - w], [b[1] + f * d - w, b[1] + f * d + w, b[2] + f * d + w * .3, b[2] + f * d - w * .3]], 0xFFE2A0)); q = glass[-1]; v = p + V(0, 20, 0) - q.p.mean(0)
                if (q.n * v).sum(-1).mean() < 0: q.f = q.f[:, ::-1]; q.n = -q.n
    return join(parts), join(glass)
def shafts():
    """Light that falls through the windows of the hall. Light on light: black is nothing."""
    parts = []
    for i, s in enumerate(np.linspace(START[4] + 23, START[5] - 23, 9)):
        p, l, f = frame(s)
        for d in (-5, 5): t = np.linspace(0, 1, 5)[:, None]; a, b = p + l * 62 + V(0, 58, 0) + f * d, p + l * -46 + V(0, -26, 0) + f * (d + 16); w = f * 4.0; m = sheet([[a + (b - a) * k - w * (1 + k), a + (b - a) * k, a + (b - a) * k + w * (1 + k)] for k in t[:, 0]], 3); m.c = mix(0x000000, 0xFFC070, np.repeat((1 - t[:, 0]) ** 1.3 * .34, 3) * np.tile([.0, 1, .0], 5)); parts.append(m)
    return join(parts)
def pendulum():
    """It hangs down from (0, 0, 0), 1 unit is one metre."""
    a = tube([(0, 6, 0), (0, -78, 0)], 1.1, 6, 1, 9).paint(GOLD); b = tube([(-3, 0, 0), (-3, -66, 0)], .5, 5, 1, 9).paint(COPPER); c = tube([(3, 0, 0), (3, -66, 0)], .5, 5, 1, 9).paint(COPPER); d = block((0, -66, 0), (5, 1.4, 1.6), IRON); disc = on(gear(20, .55, 0, .16, (GOLD, 0xFFE8A8, COPPER, GREEN), root=.92, detail=2), V(0, -80, 0), V(13, 0, 0), V(0, 13, 0), V(0, 0, 13)); core = solid(lambda p: ball(p, (0, -80, 0), (7.6, 7.6, 3.4)), (-9, -89, -5), (9, -71, 5), 1.4, 130); core.c = mix(0xE07A40, 0xFFF0A8, step(-.7, .8, core.n[:, 1])); core.skin(9); return join([a, b, c, d, disc, core])

# Towers, and what holds the way.
def tower(x, y, z, high, wide, turn, seed):
    """A tower with a clock on each side. It stands in the mist: y is the height of its clocks."""
    dice = np.random.default_rng(seed); w = wide; parts = [block((0, -high / 2 - w * .9, 0), (w * .84, high / 2, w * .84), 0x8C6470, taper=.93, uv=.03, faces="xzXZ"), block((0, -w * .95, 0), (w * 1.05, w * .1, w * 1.05), BRASS, uv=.05), block((0, 0, 0), (w * .92, w * .9, w * .92), 0xA87868, uv=.03, faces="xzXZ"), block((0, w * .98, 0), (w * 1.16, w * .13, w * 1.16), GOLD, uv=.05)]
    roof = [V(w * 1.1 * a, w * 1.1, w * 1.1 * b) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]; mid = [V(q[0] * .42, w * 1.9, q[2] * .42) for q in roof]; tip = V(0, w * 3.5, 0)
    for i in range(4): a, b, c, d = roof[i], roof[(i + 1) % 4], mid[(i + 1) % 4], mid[i]; parts.append(quads([[a, b, c, d], [d, c, tip, tip]], [GREEN, 0x2C7C7C], (0, w, 0), .05))
    parts.append(quads([[a_, b_, c_, d_] for a_, b_, c_, d_ in [(mid[0] + V(0, .3, 0), mid[1] + V(0, .3, 0), mid[1] * .8 + V(0, w * .5, 0), mid[0] * .8 + V(0, w * .5, 0))]], 0xFFF8F0, (0, w, 0)))
    for i in range(4):
        b = i * PI / 2; d, s = V(np.sin(b), 0, np.cos(b)), V(np.cos(b), 0, -np.sin(b)); t = np.linspace(0, 2 * PI, 11); o = d * w * .95; ring = lambda r, k: o + d * k + s * (np.sin(t) * r)[:, None] + V(0, 1, 0) * (np.cos(t) * r)[:, None]
        a, c = ring(w * .74, .4), ring(w * .6, .8); parts.append(quads(np.stack([a[:-1], a[1:], c[1:], c[:-1]], 1), GOLD, (0, 0, 0))); e = ring(0, .9); parts.append(quads(np.stack([c[:-1], c[1:], e[1:], e[:-1]], 1), CREAM, (0, 0, 0)))
        for k, r, q in ((dice.uniform(0, 6), .5, .05), (dice.uniform(0, 6), .34, .08)): v = s * np.sin(k) + V(0, np.cos(k), 0); u = s * np.cos(k) - V(0, np.sin(k), 0); j = o + d * 1.4; parts.append(quads([[j - u * w * q, j + u * w * q, j + v * w * r + u * w * .02, j + v * w * r - u * w * .02]], IRON, (0, 0, 0)))
    if seed % 2: parts.append(tube([(w * .6, -w * 2.2, w * .9), (w * 1.5, -w * 2.0, w * 1.0), (w * 1.6, w * .4, w)], w * .16, 6, 5, 20).paint(COPPER))
    m = join(parts); m.v = 1 - .25 * step(.4, -1, m.n[:, 1]); co, si = np.cos(turn), np.sin(turn); on(m, V(x, y, z), V(co, 0, -si), V(0, 1, 0), V(si, 0, co)); lit = (np.abs(m.c - rgb(CREAM)).sum(-1) < .01); m = bake(m, y - high * 1.0, y - high * .3, .95); m.c = np.where(lit[:, None], rgb(0xFFE6B0), m.c); return m
def pier():
    """Legs of iron and brass below the way, down into the mist. The way is 36 metres wide there."""
    parts = []; e = 18
    for s in (1, -1): t = tube([(s * (e - 5), -8, 0), (s * (e + 1), -90, 0), (s * (e + 14), -250, 0)], [2.2, 2.4, 3.2], 5, 4, 14); t.c = mix(COPPER, IRON, step(-10, -60, t.p[:, 1])); parts.append(t)
    for y, k in ((-14, 0), (-60, 2), (-118, 6.4)):
        for s in (1, -1): parts.append(tube([(s * (e - 4 + k), y, 0), (-s * (e - 4 + k), y - 34, 0)], 1.0, 4, 1, 14, close=False).paint(BRASS))
    return bake(join(parts), -200, -40, .9)
def places():
    """Where the legs stand: metres down the way, and how wide they are."""
    out = []; f = 24.0
    while f < START[13] + 90:
        p, l, d = frame(f); n = at(f); e = n[3] + min(n[4], 9); hole = any(START[k] + 42 < f < START[k] + 92 for k in (2, 8)); far = np.hypot(track[:, 0] - p[0], track[:, 2] - p[2])
        if not hole and not any(abs(f - START[k]) < 14 for k in (5, 11)) and not ((far < 60) & (track[:, 1] < p[1] - 30) & (np.abs(np.arange(len(track)) * 3 - f) > 160)).any(): out.append((f, e / 18))
        f += 39
    return out

# The railway.
def rails():
    """Two ways of the train as points each 8 metres. The first one crosses the way in the air: between the two numbers there are no rails."""
    lip = START[8] + 51; p, l, f = frame(lip); base = p.copy(); R = lambda a, b, c: base + f * a + l * b + V(0, c, 0)
    a = [R(-210, 330, 92), R(-90, 300, 62), R(6, 236, 26), R(52, 168, 2), R(66, 112, -9), R(68, 74, -4)]; fly = [R(69, 40, 7), R(69, 0, 12), R(69, -40, 6)]; b = [R(68, -78, -10), R(64, -126, -26), R(40, -190, -44), R(-24, -240, -62), R(-120, -262, -84), R(-230, -240, -108)]
    def even(points):
        q = np.array(points); t = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]); c = CubicSpline(t, q); u = np.linspace(0, t[-1], 900); w = c(u); s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(w, axis=0), axis=1))]); g = np.arange(0, s[-1], 8.0); return np.stack([np.interp(g, s, w[:, i]) for i in range(3)], -1)
    one = even(a + fly + b); i0 = int(np.linalg.norm(one - a[-1], axis=1).argmin()); i1 = int(np.linalg.norm(one - b[0], axis=1).argmin()); two = []
    for s in np.arange(START[12] - 150, START[13] + 60, 30.0): p, l, f = frame(max(s, START[12])); k = max(START[12] - s, 0); q = max(s - START[13], 0); two.append(p - l * (46 + k * .5 + q * .9) + f * -k + V(0, 3 + k * .32 - q * .06, 0))
    return one, i0, i1, even(two)
def railway(line, holes=None):
    """The rails, in pieces of 16 metres."""
    if holes: holes = [holes[0] // 2, (holes[1] + 1) // 2]
    line = line[::2]; parts = []; T = np.gradient(line, axis=0); T = unit(T); L = unit(np.cross(V(0, 1, 0), T)); U = np.cross(T, L); n = len(line)
    for a, b in ([(0, n - 1)] if holes is None else [(0, holes[0]), (holes[1], n - 1)]):
        for i in range(a, b):
            j = i + 1; c = lambda k, u, y: line[k] + L[k] * u + U[k] * y; q = [[c(i, -6.4, -.5), c(j, -6.4, -.5), c(j, 6.4, -.5), c(i, 6.4, -.5)]]; col = [0x6A4638 if i % 2 else 0x583A34]
            for u in (-6.4, 6.4): q.append([c(i, u, -.5), c(j, u, -.5), c(j, u, -2.6), c(i, u, -2.6)]); col.append(COPPER)
            for u in (-4.6, 4.6): q += [[c(i, u - .4, .1), c(j, u - .4, .1), c(j, u + .4, .1), c(i, u + .4, .1)]]; col += [0xFFE8B8]
            q.append([c(i, -6.4, -2.6), c(j, -6.4, -2.6), c(j, 6.4, -2.6), c(i, 6.4, -2.6)]); col.append(IRON); parts.append(quads(q, col, line[i] - U[i] * 1.4 + T[i] * 8, .1))
            if i % 3 == 1:
                o = line[i] - V(0, 2.6, 0); far = np.hypot(track[:, 0] - o[0], track[:, 2] - o[2]); deep = 210 if not ((far < 34) & (track[:, 1] < o[1])).any() else 0
                if deep:
                    leg = [tube([o + L[i] * s * 5, o + L[i] * s * 11 - V(0, 80, 0), o + L[i] * s * 22 - V(0, deep, 0)], [1.0, 1.2, 1.5], 4, 3, 14).paint(BRASS) for s in (1, -1)] + [tube([o + L[i] * s * (5 + y * .075) - V(0, y, 0), o - L[i] * s * (5 + (y + 24) * .075) - V(0, y + 24, 0)], .6, 4, 1, 14, close=False).paint(COPPER) for y in (4, 40, 76) for s in (1, -1)]; parts.append(bake(join(leg), o[1] - 180, o[1] - 30, .9))
    m = join([q for q in parts]); return m
def arches(line, i0, i1):
    """The end of the rails: a gate with lamps at both sides of the jump."""
    parts = []; T = unit(np.gradient(line, axis=0)); L = unit(np.cross(V(0, 1, 0), T))
    for i in (i0, i1):
        o = line[i]; t = tube(smooth_line([o + L[i] * 10 - V(0, 8, 0), o + L[i] * 12 + V(0, 12, 0), o + V(0, 26, 0), o - L[i] * 12 + V(0, 12, 0), o - L[i] * 10 - V(0, 8, 0)], 13), 1.5, 6, 12, 8); t.c = mix(COPPER, GOLD, step(-.5, .5, t.n[:, 1])); parts.append(t); parts.append(on(gear(14, .5, 0, .14), o + V(0, 28, 0), L[i] * 6, V(0, 6, 0), T[i] * 6))
    return join(parts)

def engine():
    """The engine of the train, front along z. 16 metres long, and its wheels stand on y = 0."""
    def f(p):
        boiler = cylinder(p, (0, 4.0, -2), (0, 4.0, 6.4), 2.1, .3); nose = cylinder(p, (0, 4.0, 6.2), (0, 4.0, 7.2), 1.7, .4); funnel = np.minimum(cylinder(p, (0, 5.6, 5.0), (0, 8.2, 5.0), .62, .1), cone(p, (0, 9.6, 5.0), 1.5, -2.0) if False else cylinder(p, (0, 8.0, 5.0), (0, 9.2, 5.0), 1.15, .25)); dome = ball(p, (0, 6.0, 1.6), (1.2, 1.4, 1.2)); cab = box(p, (0, 5.0, -4.6), (2.4, 3.0, 2.2), .3); roof = box(p, (0, 8.3, -4.7), (2.9, .34, 2.8), .3); floor = box(p, (0, 2.0, 0), (2.2, .5, 7.2), .2); plough = box(p, (0, 1.0, 7.6), (2.3, .9, .7), .3); tender = box(p, (0, 3.4, -7.4), (1.9, 1.4, .8), .3); return np.minimum.reduce([smin(.3, boiler, nose), funnel, dome, cab, roof, floor, plough, tender])
    m = solid(f, (-3.4, -.4, -8.6), (3.4, 10, 8.6), .32, 760); x, y, z = m.p.T; c = np.broadcast_to(rgb(0x2E7C7C), m.p.shape).copy(); r = np.hypot(x, y - 4); body = (z > -2.2) & (y > 2.6); c[body] = rgb(COPPER); c[(z > 5.9) & (y > 2)] = rgb(IRON); c[(np.abs((z + 50) % 2.6 - 1.3) < .28) & body & (r < 2.6)] = rgb(GOLD); c[(y > 7.3) & (z > 3)] = rgb(GOLD); c[(np.hypot(x, z - 1.6) < 1.5) & (y > 5.7)] = rgb(GOLD); c[y > 7.9 - .4 * (z > 0)] = rgb(GOLD); c[(z < -1.7) & (y > 7.8)] = rgb(0xB03A34); c[y < 2.6] = rgb(IRON); c[(z > 6.9) & (y < 2.2)] = rgb(0xC83C34); m.c = c; m.light(8, .5, 32)
    wheel = gear(10, .62, 4, .1, (0xC83C34, GOLD, IRON, GOLD), detail=2)
    for s in (1, -1):
        for z, r in ((4.9, 1.1), (2.1, 1.55), (-1.2, 1.55), (-4.6, 1.55)): m.add(outside(on(wheel.copy(), V(s * 2.35, r, z), V(0, 0, 1) * r, V(0, 1, 0) * r, V(s, 0, 0) * r), 0, s))
        m.add(block((s * 2.75, 1.7, .4), (.12, .18, 2.6), GOLD))
    return m.skin(6)
def coach():
    m = join([block((0, 3.9, 0), (2.4, 2.1, 5.6), 0xB03A34, faces="xzXZ"), block((0, 1.75, 0), (2.5, .3, 5.8), IRON), block((0, 2.6, 0), (2.5, .16, 5.7), GOLD), block((0, 5.9, 0), (2.7, .2, 5.9), GOLD), block((0, 6.5, 0), (2.3, .5, 5.7), 0x2E7C7C, taper=.7)]); m.s = np.where((m.n[:, 1] > .7) & (m.p[:, 1] > 6.4), 1.0, m.s); wheel = gear(10, .6, 0, .1, (IRON, GOLD, IRON, GOLD), detail=2, hub=.3)
    for s in (1, -1):
        for z in (3.6, -3.6): m.add(outside(on(wheel.copy(), V(s * 2.3, 1.1, z), V(0, 0, 1.1), V(0, 1.1, 0), V(s * 1.1, 0, 0)), 0, s))
    return m
def lamps(kind):
    """The windows and the lamp of the engine (0) or of a coach (1)."""
    q = []
    if kind:
        for s in (1, -1): q += [[V(s * 2.46, 3.3, z - .75), V(s * 2.46, 3.3, z + .75), V(s * 2.46, 5.2, z + .75), V(s * 2.46, 5.2, z - .75)] for z in (-4.2, -2.1, 0, 2.1, 4.2)]
        return quads(q, 0xFFD880, (0, 4, 0))
    for s in (1, -1): q += [[V(s * 2.48, 5.2, -5.6), V(s * 2.48, 5.2, -3.7), V(s * 2.48, 7.2, -3.7), V(s * 2.48, 7.2, -5.6)]]
    m = quads(q, 0xFFD880, (0, 4, -5)); b = solid(lambda p: ball(p, (0, 4.4, 7.5), (.85, .85, .5)), (-1.1, 3.3, 6.8), (1.1, 5.5, 8.2), .28, 60); b.c = np.broadcast_to(rgb(0xFFF4C8), b.p.shape).copy(); return m.add(b)
def key():
    """The key that winds up the train: it turns around z."""
    m = quads([], GOLD) if False else tube([(0, 0, 0), (0, 0, -3.2)], .35, 6, 1, 4).paint(GOLD)
    for s in (1, -1): t = tube([(0, 0, -3.2), (s * 1.2, 1.1, -3.2), (s * 2.6, .9, -3.2), (s * 2.6, -.9, -3.2), (s * 1.2, -1.1, -3.2), (0, 0, -3.2)], .32, 5, 8, 4); t.c = mix(BRASS, 0xFFE8A0, .5 + .5 * t.n[:, 1]); m.add(t)
    return m

# Small things at the edge of the way.
def lamp_post(): m = tube([(0, -.4, 0), (0, 1.6, 0), (0, 3.4, 0), (.12, 4.3, 0), (.7, 4.8, 0), (1.3, 4.5, 0)], [.2, .15, .12, .11, .1, .08], 6, 8, 4).paint(IRON); m.add(on(gear(10, .5, 0, .2, detail=2), V(0, .5, 0), V(.55, 0, 0), V(0, 0, .55), V(0, .55, 0))); m.add(tube([(1.3, 4.55, 0), (1.3, 4.35, 0), (1.3, 3.6, 0), (1.3, 3.5, 0)], [.1, .42, .3, .1], 6, 3, 4).paint(GOLD)); return m.snow(.6, rough=.2)
def bulb(): m = solid(lambda p: ball(p, (1.3, 3.95, 0), (.34, .4, .34)), (.8, 3.4, -.5), (1.8, 4.5, .5), .16, 60); m.c = np.broadcast_to(rgb(0xFFE09A), m.p.shape).copy(); return m
def valve():
    """A bent pipe with a wheel, that lets off steam."""
    m = tube([(-1.2, -.5, 0), (-1.2, 1.3, 0), (-.8, 1.9, 0), (0, 2.0, 0), (.8, 1.9, 0), (1.2, 1.3, 0), (1.2, -.5, 0)], .42, 8, 11, 4); m.c = mix(0x8A4426, 0xE08A50, .5 + .5 * m.n[:, 1])
    for y, x in ((.5, -1.2), (.5, 1.2)): m.add(tube([(x, y - .14, 0), (x, y + .14, 0)], .62, 8, 1, 4).paint(GOLD))
    m.add(tube([(0, 2.2, 0), (0, 2.9, 0)], .14, 5, 1, 4, close=False).paint(IRON)); m.add(on(gear(10, .7, 4, .08, (0xC83C34, 0xE86050, IRON, GOLD), detail=2), V(0, 2.9, 0), V(.9, 0, 0), V(0, 0, .9), V(0, .9, 0))); return m.snow(.62, rough=.2)
def lost(): m = on(gear(12, .6, 5, .12, (BRASS, GOLD, COPPER, GREEN)), V(0, .75, 0), unit(V(1, .1, .1)) * 1.7, unit(V(-.1, .9, -.4)) * 1.7, unit(V(-.1, .4, .9)) * 1.7); return m.snow(.42, rough=.4)
def lost_far(): m = on(gear(9, .6, 0, .12, (BRASS, GOLD, COPPER, GREEN), detail=2), V(0, .75, 0), unit(V(1, .1, .1)) * 1.7, unit(V(-.1, .9, -.4)) * 1.7, unit(V(-.1, .4, .9)) * 1.7); return m
def cylinder_():
    """A cylinder of a machine: its rod goes up and down."""
    m = join([tube([(0, -60, 0), (0, 0, 0)], 8, 12, 2, 16), tube([(0, -8, 0), (0, -5, 0)], 9.4, 12, 1, 16), tube([(0, -1.6, 0), (0, 1.4, 0)], 9.6, 12, 1, 16)]); y = m.p[:, 1]; m.c = mix(COPPER, GOLD, (np.hypot(m.p[:, 0], m.p[:, 2]) > 8.6) * 1.0); m.c = mix(m.c, IRON, step(-14, -50, y)); m.s = np.where((m.n[:, 1] > .8), 1.0, 0); return m
def rod():
    m = join([tube([(0, -26, 0), (0, 0, 0)], 3.4, 10, 1, 12), tube([(0, 0, 0), (0, 6, 0)], 7.4, 12, 1, 16), tube([(0, 6, 0), (0, 9, 0)], [7.4, 4], 12, 1, 16)]); m.c = mix(0xF0D8A8, 0x2E7C7C, step(-1, .5, m.p[:, 1])); m.s = np.where((m.n[:, 1] > .5), 1.0, 0); return m
def band(teeth):
    """One ring of the sphere at the end, with a radius of 1, around z."""
    n = 44; a = np.linspace(0, 2 * PI, n + 1); P = lambda r, z: np.stack([np.sin(a) * r, np.cos(a) * r, 0 * a + z], -1); parts = []
    for r0, z0, r1, z1, c in ((1, -.05, 1, .05, GOLD), (.94, .05, .94, -.05, COPPER), (1, .05, .94, .05, BRASS), (.94, -.05, 1, -.05, BRASS)): A, B = P(r0, z0), P(r1, z1); q = np.stack([A[:-1], A[1:], B[1:], B[:-1]], 1); m = quads(q, c, (0, 0, 0), 4); m.f, m.n = (m.f[:, ::-1], -m.n) if r0 == r1 == .94 else (m.f, m.n); parts.append(m)
    for k in range(teeth): b = k / teeth * 2 * PI; parts.append(on(block((0, 0, 0), (.012, .035, .07), CREAM if k % 3 == 0 else GREEN), V(np.sin(b), np.cos(b), 0) * 1.01, V(np.cos(b), -np.sin(b), 0), V(np.sin(b), np.cos(b), 0), V(0, 0, 1)))
    return join(parts)
def foot():
    """What holds the sphere: a pillar out of the mist, with arms around the rings."""
    m = join([tube([(0, -260, 0), (0, -110, 0), (0, -84, 0)], [26, 15, 22], 12, 4, 20), tube([(0, -86, 0), (0, -80, 0)], 27, 12, 1, 20)] + [tube([(np.sin(a) * 18, -84, np.cos(a) * 18), (np.sin(a) * 58, -64, np.cos(a) * 58), (np.sin(a) * 82, -26, np.cos(a) * 82), (np.sin(a) * 86, 4, np.cos(a) * 86)], [3.4, 3, 2.4, 1], 6, 8, 14) for a in (0, PI / 2, PI, 3 * PI / 2)]); m.c = mix(COPPER, GOLD, step(-.3, .6, m.n[:, 1])); return m
def glow():
    n = 20; a = np.linspace(0, 2 * PI, n + 1); q = [0, .12, .26, .42, .6, .8, 1]; m = sheet([np.stack([np.cos(a) * k, np.sin(a) * k, 0 * a], -1) for k in q], n + 1); m.c = mix(0x000000, 0xFFFFFF, np.repeat([np.exp(-(k * 2.1) ** 2) - np.exp(-4.41) if k < 1 else 0 for k in q], n + 1)); return m
def core(): m = solid(lambda p: ball(p, (0, 0, 0), 1), (-1.2,) * 3, (1.2,) * 3, .22, 240); m.c = mix(0xFF9A40, 0xFFF4C0, .5 + .5 * m.n[:, 1]); return m
def axle():
    """The axis of a tower of gears, from y = -260 to 90."""
    m = tube([(0, -300, 0), (0, 96, 0)], 9, 12, 8, 24); y = m.p[:, 1]; m.c = mix(COPPER, IRON, step(-60, -240, y))
    for y in (92, 40, -10, -60, -110): m.add(tube([(0, y - 3, 0), (0, y + 3, 0)], 13, 12, 1, 24).paint(GOLD))
    m.add(tube([(0, 96, 0), (0, 118, 0), (0, 132, 0)], [14, 9, .5], 10, 4, 24).paint(GREEN)); return m

def unit_tower(seed): m = tower(0, 0, 0, 430, 26, .35, seed); m.p = m.p / 26; return m
# Where the towers stand: x, y, z of the clocks, the height, the width, and how far they turn. The first list is for the upper half of the way.
TOWN1 = [(150, -150, 560, 420, 26, .3, 1), (-190, -210, 300, 420, 22, .9, 2), (230, -260, 330, 420, 30, .2, 3), (-430, -330, 960, 460, 34, .6, 4), (90, -420, 1120, 460, 30, .1, 5), (-120, -480, 1240, 420, 24, .5, 6), (330, -330, 760, 440, 24, .7, 7), (-330, -170, 420, 420, 18, .2, 8), (-560, -520, 820, 420, 26, .4, 9)]
TOWN2 = [(-180, -860, 150, 420, 24, .4, 11), (-420, -960, 40, 440, 30, .1, 12), (-620, -900, 160, 420, 26, .7, 13), (-160, -900, 380, 380, 20, .3, 14), (-330, -1230, 700, 420, 26, .5, 15), (-860, -1150, 480, 420, 28, .2, 16), (-560, -1300, 960, 440, 26, .8, 17), (-960, -1260, 760, 440, 30, .1, 18), (-1040, -1290, 1010, 460, 36, .4, 19), (-700, -1310, 1120, 420, 24, .6, 20)]

def sky():
    """art/sky.py, then gears that lie half in the mist and towers with clocks, as far away as mountains."""
    import sky as s; from PIL import Image, ImageDraw
    im = s.paint(6); W, H = im.size; low = s.read(6)["low"]; dice = np.random.default_rng(4); UP = 2; el = s.angle((np.arange(H) + .5) / H)[:, None, None]; k = step(-.05, -.17, el); px = np.asarray(im).astype(float) / 255 * (1 - k) + low * k; pic = Image.fromarray((px * 255 + .5).astype(np.uint8)).resize((W * UP, H * UP), Image.BICUBIC); d = ImageDraw.Draw(pic); eye = 700; things = []
    big = [gear(30, .74, 6, .07), gear(22, .7, 5, .09, (0x7A5048, BRASS, IRON, GOLD)), gear(40, .8, 8, .05, (GREEN, GOLD, COPPER, GOLD))]
    for far, size, many in ((9000, 1500, 13), (5600, 900, 9), (3400, 480, 6)):
        for i in range(many):
            a = (i + dice.uniform(-.4, .4)) / many * 2 * PI; f = far * dice.uniform(.85, 1.2); r = size * dice.uniform(.6, 1.15); tip = dice.uniform(-.5, .5); yaw = a + dice.uniform(-.8, .8); z = V(np.sin(yaw) * np.cos(tip), np.sin(tip), np.cos(yaw) * np.cos(tip)); x = unit(np.cross(V(0, 1, 0), z)); y = np.cross(z, x); o = V(np.sin(a) * f, -eye + r * dice.uniform(-.25, .55), np.cos(a) * f); m = on(big[int(dice.integers(0, 3))].copy(), o, x * r, y * r, z * r); things.append((f, bake(m, -eye - r * .25, -eye + r * .5, .95)))
    for i in range(26): a = (i + dice.uniform(-.4, .4)) / 26 * 2 * PI; f = dice.uniform(3000, 7600); w = f / 5000 * dice.uniform(70, 150); things.append((f, tower(np.sin(a) * f, -eye + w * dice.uniform(3.0, 7.5), np.cos(a) * f, w * 12, w, a + dice.uniform(-.7, .7), i)))
    for f, w in sorted(things, key=lambda q: -q[0]):
        p = w.p; az = np.arctan2(p[:, 0], p[:, 2]) / (2 * PI) * W; h = np.hypot(p[:, 0], p[:, 2]); e = np.arctan2(p[:, 1], h); y = s.row(e) * H; thin = np.clip(1 - np.exp(-(h / 11000) ** 1.2), 0, 1); haze = thin + (1 - thin) * step(-.05, -.2, e); col = w.c * (1 - haze[:, None]) + low * haze[:, None]; t = w.f; o = np.argsort(-np.linalg.norm(p[t].mean(1), axis=-1)); view = np.einsum("ij,ij->i", np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]]), -p[t[:, 0]])
        for q in o:
            if view[q] <= 0: continue
            x = az[t[q]].copy(); x += W * (x < 0)
            if np.ptp(x) > W / 2: x[x < W / 2] += W
            c = tuple(int(v) for v in np.clip(col[t[q]].mean(0), 0, 1) * 255); pts = [(a * UP, b * UP) for a, b in zip(x, y[t[q]])]; d.polygon(pts, fill=c, outline=c)
            if x.max() > W: d.polygon([(a - W * UP, b) for a, b in pts], fill=c, outline=c)
    pic.resize((W, H), Image.LANCZOS).save(DATA / "sky06.webp", quality=86, method=6); print("sky06.webp", (DATA / "sky06.webp").stat().st_size // 1024, "KB")

def write(one, i0, i1, two):
    """The game needs the same way of the railway, so this script writes it into the file of the map."""
    f = Path(__file__).resolve().parent.parent / "src" / "map_06.blood"; t = f.read_text(); say = lambda n, q: f"const {n}: [(f32, f32, f32); {len(q)}] = [" + ", ".join("(%.1f, %.1f, %.1f)" % tuple(p) for p in q) + "]\n"
    new = "// rails: art/map_06.py writes these lines. The points stand 8 metres apart, and the train flies between the two numbers.\n" + say("RAIL_6", one) + say("RACE_6", two) + say("LEGS_6", [(f, w, 0) for f, w in places()]) + f"const TOWERS_6: [(f32, f32, f32, f32, f32, bool); {len(TOWN1 + TOWN2)}] = [" + ", ".join("(%.1f, %.1f, %.1f, %.1f, %.2f, %s)" % (x, y, z, w, t, "true" if i < len(TOWN1) else "false") for i, (x, y, z, h, w, t, s) in enumerate(TOWN1 + TOWN2)) + "]\n" + f"const FLY_6: (f32, f32) = ({i0 * 8.0:.1f}, {i1 * 8.0:.1f})\n// end of rails\n"; a, b = t.index("// rails:"), t.index("// end of rails\n") + 16; f.write_text(t[:a] + new + t[b:])

if __name__ == "__main__":
    what = sys.argv[1] if len(sys.argv) > 1 else "all"
    if what == "sky": sky(); sys.exit()
    one, i0, i1, two = rails(); write(one, i0, i1, two); walls, glass = hall(); P0, L0, F0 = frame(START[4]); face = on(dial(), P0, L0, V(0, 1, 0), F0);
    dark = (0x7A5444, COPPER, IRON, GOLD); sea = (GREEN, GOLD, 0x2C6C70, GOLD)
    for m, n in ((face, "m06_dial"), (mountain(), "m06_mount"), (join([peak(-300, 20, 500, 620, 300, 3), peak(310, -20, 540, 600, 290, 5), peak(-520, -90, 760, 600, 300, 8), peak(520, -110, 760, 600, 320, 6)]), "m06_peaks"), (walls, "m06_hall"), (unit_tower(2), "m06_tower1"), (unit_tower(3), "m06_tower2"), (pier(), "m06_pier"), (railway(one, (i0, i1)), "m06_rail1"), (railway(two), "m06_rail2"), (arches(one, i0, i1), "m06_arches"),
                 (hand(50, 4.2, IRON), "m06_hour"), (hand(76, 3.2, IRON), "m06_minute"), (hand(82, 1.1, 0xC83C34, .3, False), "m06_second"), (gear(40, .8, 8, .05), "m06_gear1"), (gear(24, .72, 6, .1, dark), "m06_gear2"), (gear(16, .66, 5, .13, sea), "m06_gear3"), (gear(24, .72, 6, .1, dark, detail=2), "m06_gear4"), (gear(34, .8, 0, .09, (BRASS, GOLD, COPPER, GREEN)), "m06_ring"),
                 (pendulum(), "m06_pendulum"), (engine(), "m06_engine"), (coach(), "m06_coach"), (lamp_post(), "m06_lamp"), (lamp_post().fewer(80), "m06_lamp_far"), (valve(), "m06_valve"), (valve().fewer(110), "m06_valve_far"), (lost(), "m06_lost"), (lost_far(), "m06_lost_far"), (cylinder_(), "m06_cylinder"), (rod(), "m06_rod"), (band(24), "m06_band"), (foot(), "m06_foot"), (axle(), "m06_axle"), (key(), "m06_key")): weld(m, n not in PLAIN).save(n, *(() if n in PLAIN else (SNOW, SHADE)))
    for m, n in ((glass, "m06_glass"), (shafts(), "m06_shafts"), (glow(), "m06_glow"), (lamps(0), "m06_light1"), (lamps(1), "m06_light2"), (bulb(), "m06_bulb"), (core(), "m06_core")): m.save(n)
    if len(sys.argv) > 2: look(sys.argv[2], [dial(), engine().add(lamps(0)), gear(40, .8, 8, .05), gear(16, .66, 5, .13, sea), tower(0, 0, 0, 260, 26, .3, 3), coach().add(lamps(1)), valve(), lamp_post()], 560, float(sys.argv[3]) if len(sys.argv) > 3 else .6, .15)
