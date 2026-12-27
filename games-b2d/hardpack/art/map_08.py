"""The Dragon's Bed: a dragon as large as a mountain, its bed of black rock and lava, its volcano, and the same dragon in the air.
Large things have the numbers of the map, so the game puts them at (0, 0, 0). Run it with names to make only a part:  map_08.py head wings"""
from kit import *
import plan
from PIL import Image
from skins import soft, bent, cells, lit, nd, N, xx, yy
SNOW, SHADE = 0xFFEDE6, 0x9C8CC8
DEEP, MID, HIGH, BELLY, HORN, LAVA = 0x0E4A5C, 0x1C9482, 0x7FE0B0, 0xF2C878, 0xF6DDAA, 0xFF7A1E
legs, _ = plan.read(8); track, _ = plan.line(legs); FAR = np.arange(len(track)) * 3.0

def skins():
    from PIL import Image
    def keep(name, c): Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)).save(DATA / f"skin_m08_{name}.webp", quality=82, method=6); print(name, (DATA / f"skin_m08_{name}.webp").stat().st_size // 1024, "KB")
    # Lava: dark plates of crust that swim on fire.
    d0, d1 = cells(5, 26, 1.5); w = np.abs(bent(d1 - d0, .05 * soft(2, .06, .1), .05 * soft(3, .06, .1))); hot = np.exp(-w / .02) + .55 * np.exp(-w / .07); flow = .5 + .5 * soft(7, .02, .2, 3); k = np.clip(hot + .35 * flow - .1, 0, 1)[..., None]
    c = np.where(k < .5, V(.34, .05, .03) * (1 - k * 2) + V(1, .36, .05) * k * 2, V(1, .36, .05) * (2 - k * 2) + V(1, .93, .5) * (k * 2 - 1)); keep("lava", c)
    # The skin of a wing: thin veins that part.
    d0, d1 = cells(9, 20, .55); w = np.abs(bent(d1 - d0, .03 * soft(2, .05, .1), .03 * soft(3, .05, .1))); keep("wing", np.repeat((.9 - .3 * np.exp(-w / .006) - .12 * np.exp(-w / .03) + .07 * soft(5, .05, .12, 3))[..., None], 3, 2))

# How much the track leans into its turns, as in src/course.blood.
TILT = np.zeros(len(track))
for i in range(1, len(track)): TILT[i] = TILT[i - 1] + (np.clip((track[i, 6] - track[i - 1, 6]) / 3 * 26, -.42, .42) - TILT[i - 1]) * .3
def basalt():
    from PIL import Image
    a = bent(soft(21, .03, .13, 3), .05 * soft(22, .12, .12), .03 * soft(23, .1, .1)); rope = 1 - np.abs(a) * 1.6; b = 1 - np.abs(bent(soft(25, .012, .05, 2), .02 * soft(26, .05, .05), 0)); h = 1.5 * rope ** 2 + .5 * b + .8 * soft(27, .05, .04, 4); crack = np.clip((1 - np.abs(bent(soft(29, .06, .1, 2), .02 * soft(28, .03, .03), 0)) - .93) / .07, 0, 1)
    v = .68 + .16 * (rope - .5) - .12 * crack + 1.25 * lit(nd.gaussian_filter(h - .25 * crack, 1.5, mode="wrap")) + .06 * soft(31, .006, .006, 2); w = soft(33, .12, .16, 2)[..., None]; c = np.clip(v, 0, 1)[..., None] * (1 + w * V(.08, 0, -.08)); Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)).save(DATA / "skin_m08_basalt.webp", quality=80, method=6); print("basalt", (DATA / "skin_m08_basalt.webp").stat().st_size // 1024, "KB")
def at(far, side=0.0, up=0.0, lean=True):
    """A place beside the track: metres down the way, to the left, and up from the snow there."""
    k = min(max(far / 3.0, 0), len(track) - 1.001); i = int(k); q = track[i] * (1 - k + i) + track[i + 1] * (k - i); a = q[6]; low = np.interp(k, np.arange(len(track)), TILT) * np.clip(side, -q[3] - 9, q[3] + 9) if lean else 0
    return V(q[0] + np.cos(a) * side, q[1] + up - low, q[2] - np.sin(a) * side)
def shades(p, n, tone=0.0):
    """The colours of the dragon: dark flanks, a light back, and soft bands and spots."""
    q = noise(p, 34, 3, 3); s = step(.18, .5, noise(p, 15, 8, 2)); k = .5 + .42 * n[:, 1] + .3 * q + tone; c = np.where((k < .5)[:, None], mix(DEEP, MID, k * 2), mix(MID, HIGH, k * 2 - 1)); return c * (1 - .3 * s)[:, None]
def gold(p, n, axis=2, size=7.0):
    r = .5 + .5 * np.sin(p[:, axis] / size * 2 * PI); return mix(0xB07A40, BELLY, .55 + .45 * r + .2 * noise(p, 9, 4))

# The head looks to +z, and its skull is at (0, 0, 0). One unit is one metre.
EYE = V(37, 13, 34)
def head_form(p, mouth=0.0):
    q = p.copy(); q[..., 0] = np.sqrt(q[..., 0] ** 2 + 1.0); x, y, z = q[..., 0], q[..., 1], q[..., 2]
    skull = ball(q, (0, 6, -8), (43, 38, 50)); top = smin(9, box(q, (0, -2, 66), (25, 15, 54), 14), limb(q, (0, 24, 20), (0, 9, 104), 17, 11), ball(q, (13, 5, 113), (14, 12, 14)))
    brow = path(q, [(12, 34, 58), (30, 36, 40), (49, 33, 12), (56, 40, -22)], [7, 11, 11, 5], 3); cheek = ball(q, (35, -13, 2), (19, 19, 28)); up = smin(8, skull, top, cheek); up = smin(4, up, brow)
    up = smax(3, up, -ball(q, EYE + V(4, -1, 3), 15.5)); up = smax(2, up, -ball(q, (17, 9, 126), (6, 5, 8)))
    line = -25 + 17 * step(66, 0, z) - 3.0 * step(96, 122, z) + 1.6 * np.sin(z * .13); jaw = smin(8, box(q, (0, -37, 56), (22, 11, 54), 10), limb(q, (27, -26, -6), (15, -38, 90), 15, 9), ball(q, (0, -40, 104), (15, 10, 12)))
    groove = smax(1.5, np.abs(y - line) - 1.5, 19 - x + .1 * np.maximum(0, 100 - z) * 0, -(z - 6)); return smax(1.6, smin(3, up, jaw), -groove)
def eye_side(m, sign): o = m.copy(); o.p[:, 0] *= sign; o.n[:, 0] *= sign; o.f = o.f[:, ::-1] if sign < 0 else o.f; return o
def both(m): return m.copy().add(eye_side(m, -1))
def horn(points, radii, around=10, seg=16, tile=16, rings=9.0):
    m = tube(points, radii, around, seg, tile, lambda p, a, t: .09 * radii[0] * np.sin(t * rings * 2 * PI) * (1 - t)); t = np.clip(np.linalg.norm(m.p - V(*points[0]), axis=1) / np.linalg.norm(V(*points[-1]) - V(*points[0])), 0, 1); m.c = mix(mix(0x6A4634, HORN, step(0, .45, t)), 0xFFF2D0, step(.6, 1, t)); return m
def fin(root, tips, sag=.25, across=5, rows=6):
    """Skin between spines that start at one place: an ear, or the end of the tail."""
    out = []
    for a, b in zip(tips[:-1], tips[1:]):
        g = [[V(*root) + (V(*a) * (1 - u) + V(*b) * u - V(*root)) * t * (1 - sag * np.sin(u * PI) * t) for u in np.linspace(0, 1, across)] for t in np.linspace(.06, 1, rows)]; m = sheet(np.array(g).reshape(-1, 3), across); m.uv = np.array([(u * 1.2, t * 1.6) for t in np.linspace(0, 1, rows) for u in np.linspace(0, 1, across)]); out.append(m)
    m = out[0]; m.add(*out[1:]); return m
def head(faces=5200, cell=2.2):
    m = solid(head_form, (-66, -58, -66), (66, 62, 136), cell, faces); y = m.p[:, 1]; z = m.p[:, 2]; x = np.abs(m.p[:, 0]); line = -25 + 17 * step(66, 0, z) - 3.0 * step(96, 122, z) + 1.6 * np.sin(z * .13)
    low = step(line + 2, line - 3, y) * step(-8, 14, z); c = shades(m.p, m.n, .05); ridge = step(14, 5, x) * step(.2, .9, m.n[:, 1]) * step(-30, 10, z); c = c * (1 - ridge[:, None] * .6) + rgb(HIGH) * ridge[:, None] * .6
    c = c * (1 - low[:, None]) + gold(m.p, m.n) * low[:, None]; 
    dim = np.exp(-np.abs(y - line) / 2.2) * step(4, 14, z) * step(12, 20, x + .2 * z); c = c * (1 - .85 * dim)[:, None]
    hole = np.exp(-np.maximum(ball(np.stack([x, y, z], -1), (17, 9, 126), 6), 0) / 3.0); c = c * (1 - hole[:, None]) + rgb(0xFF5A14) * hole[:, None]; socket = step(5, 0, np.linalg.norm(np.stack([x, y, z], -1) - EYE, axis=1) - 14); c = c * (1 - .55 * socket)[:, None]; m.c = c
    m.snow(.72, rough=.35, size=16); m.s *= step(-1, 7, y - line) * (1 - socket) * (1 - hole); m = m.light(far=46, dark=.35, rays=40); m = m.skin(30)
    parts = [horn([(25, 32, -14), (36, 58, -44), (55, 74, -92), (66, 108, -132)], [14, 11, 7, 1.2], 10, 13), horn([(34, 4, -14), (70, 8, -48), (94, 26, -76)], [9, 5.5, .8], 8, 9), horn([(32, -16, -10), (64, -21, -40), (86, -10, -62)], [8, 5, .7], 8, 8), horn([(26, -28, 0), (52, -44, -26), (68, -40, -48)], [7, 4, .6], 8, 7), horn([(8, -46, 108), (10, -60, 120), (12, -66, 134)], [5, 3, .5], 8, 6)]
    for z0, up, r, h in ((108, 1, 3.4, 13), (92, 1, 2.6, 9), (76, 1, 2.8, 10), (99, -1, 3.0, 12), (60, 1, 2.3, 8)): x0 = 25.5 if z0 < 100 else 23; y0 = -26 - (3 if z0 > 100 else 0); parts.append(horn([(x0, y0 + 2.5 * up, z0), (x0 + 1.6, y0 - h * .55 * up, z0 + 1), (x0 + .4, y0 - h * up, z0 + 2.5)], [r, r * .7, .3], 7, 4, 16, 0).paint(0xFFF6E0))
    crest = [horn([(0, 38 - k * 1.5, 14 - 24 * k), (0, 52 - k * 1.2, 2 - 24 * k), (0, 62 - k * 1.8, -16 - 24 * k)], [6, 3.6, .5], 7, 6, 16, 3) for k in range(3)]
    for h in parts: h.snow(.62, rough=.25, size=9)
    pairs = parts[0].copy().add(*parts[1:]); ear = fin((36, 20, -18), [(70, 60, -52), (96, 62, -76), (112, 44, -96), (108, 20, -98), (88, 4, -84)], .3); ear.c = mix(0x2C8A80, 0xFF9A5C, step(0, 1, np.linalg.norm(ear.p - V(46, 22, -26), axis=1) / 80))
    return m, both(pairs).add(*crest), both(ear)
def lid(low=False):
    """Half a ball over the eye: the skin that closes it. It turns around the axis x."""
    a = np.linspace(0, PI, 13); b = np.linspace(-PI / 2, PI / 2, 9) if not low else np.linspace(-PI / 2, -PI / 12, 5); r = 14.2; q = [[(r * np.cos(u) * np.cos(v) if False else r * np.cos(u), r * np.sin(v) * np.sin(u), r * np.cos(v) * np.sin(u)) for u in a] for v in b]; m = sheet(np.array(q).reshape(-1, 3), 13); d = (m.p * m.n).sum(1).mean()
    if d < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    m.n = unit(m.p); m.c = mix(MID, HIGH, .5 + .5 * m.n[:, 1]) * (1 - .25 * step(.2, .5, noise(m.p, 6, 3)))[:, None]; edge = step(4.5, 0, np.abs(m.p[:, 1] + r) if not low else 99 + m.p[:, 0] * 0); m.uv = m.p[:, :2] / 24; return m
def eye():
    """A ball of gold with a dark gap. It looks to +z."""
    m = tube([(0, 0, -12.8), (0, 0, -9), (0, 0, 0), (0, 0, 7), (0, 0, 11), (0, 0, 12.6), (0, 0, 13)], [2, 9.2, 13, 11, 7, 2.7, .1], 16, 10, 20); m.n = unit(m.p); x, y = m.p[:, 0], m.p[:, 1]; r = np.hypot(x, y); front = m.p[:, 2] > 0
    c = mix(mix(0xFFF0A0, 0xFF9E1C, step(2, 9, r)), 0xB4400E, step(8.4, 10.4, r)); c = np.where((r > 10.6)[:, None], rgb(0xFFF4DC), c); m.c = c; m.uv[:] = 0
    def patch(edge, k, col):
        c = edge.mean(0); n = len(edge); q = np.vstack([[c]] + [c + (edge - c) * f for f in (.3, .6, .85, 1)]); z = np.sqrt(np.maximum(k * k - (q ** 2).sum(1), 0)); f = [(0, i + 1, (i + 1) % n + 1) for i in range(n)]
        for r in range(3): f += [t for i in range(n) for a, b in [(1 + r * n + i, 1 + r * n + (i + 1) % n)] for t in ((a, a + n, b + n), (a, b + n, b))]
        o = Mesh(np.column_stack([q, z]), f, unit(np.column_stack([q, z]))); o.paint(col); return o
    t = np.linspace(0, 2 * PI, 16, endpoint=False); almond = np.column_stack([3.1 * np.sign(np.cos(t)) * np.abs(np.cos(t)) ** 1.5, 9.7 * np.sin(t)]); rows = [patch(almond, 13.45, 0x140A1C)]; t = t[::2]; rows.append(patch(np.column_stack([-4.4 + 1.9 * np.cos(t), 5.2 + 2.3 * np.sin(t)]), 13.75, 0xFFFFFF)); return m.add(*rows)


# The neck, the body and the tail lie below the track. Each row: metres down the way, half of the width, height, and half of the flat back.
SHAPE = np.array([(536, 26, 18, 20), (560, 42, 34, 22), (610, 58, 48, 23), (700, 62, 52, 23), (790, 56, 48, 23), (870, 44, 36, 23), (960, 34, 28, 22), (1080, 29, 23, 21), (1200, 26, 19, 20), (1330, 23, 15, 18), (1392, 22, 13, 17.5)], float)
def back(a, b, around=24, step_=10.5):
    """The body from one place of the way to another: flat on top, where the snow lies, and round below."""
    rows, uv = [], []; fars = np.arange(a, b + .1, step_)
    for far in fars:
        w, h, f = (np.interp(far, SHAPE[:, 0], SHAPE[:, k]) for k in (1, 2, 3)); t = np.linspace(0, 2 * PI, around + 1); x = w * np.sign(np.sin(t)) * np.abs(np.sin(t)) ** .8; u = np.clip((np.abs(x) - f) / max(w - f, 1), 0, 1); y = np.where(np.cos(t) > 0, -h * (1 - np.sqrt(1 - u * u)), -h - h * np.abs(np.cos(t)) ** .9)
        p = np.array([at(far, q, v - 2.4) for q, v in zip(x, y)]); wild = noise(p, 20, 6, 2) * 1.6 * np.clip(-y / 8, 0, 1); p = p + unit(p - at(far, 0, -h)) * wild[:, None]; rows.append(p); uv.append(np.stack([t / (2 * PI) * max(1, round(2 * PI * w / 30)), np.full(around + 1, far / 30)], -1))
    m = sheet(rows, around + 1); m.uv = np.array(uv).reshape(-1, 2); mid = np.repeat([at(f, 0, -np.interp(f, SHAPE[:, 0], SHAPE[:, 2])) for f in fars], around + 1, 0)
    if ((m.p - mid) * m.n).sum(-1).mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    return hide(m, mid)
def hide(m, mid):
    """The paint of the body: green above, gold bands below."""
    low = step(-.25, -.6, m.n[:, 1]); band = .5 + .5 * np.sin(m.uv[:, 1] * 30 / 9 * 2 * PI); c = shades(m.p, m.n); g = mix(0xA06C38, BELLY, .45 + .5 * band); m.c = c * (1 - low[:, None]) + g * low[:, None]; m.snow(.86, rough=.3, size=22); m.v *= .5 + .5 * step(-1, .5, m.n[:, 1]); return m
def neck():
    pts = [SKULL + TURN @ V(0, 0, -20), SKULL + TURN @ V(2, -6, -62), (-22, -128, 432), (-42, -203, 476), (-66, -304, 524), (-104, -372, 584)]; m = tube(pts, [34, 30, 29, 32, 40, 46], 22, 26, 30, lambda p, a, t: 1.4 * noise(p, 18, 5, 2), close=False); m.c = shades(m.p, m.n); low = step(-.35, -.7, m.n[:, 1]); m.c = m.c * (1 - low[:, None]) + gold(m.p, m.n, 1, 11) * low[:, None]; m.snow(.7, rough=.3, size=20); m.v *= .5 + .5 * step(-1, .4, m.n[:, 1])
    crest = []
    for k in range(6):
        t = .16 + .13 * k; i = int(t * 26) * 23; ring = m.p[i:i + 22]; j = ring[:, 1].argmax(); p, n = ring[j], unit(m.n[i:i + 22][j] + V(0, .6, 0)); go = unit(m.p[i + 23:i + 45].mean(0) - ring.mean(0)); crest.append(horn([p - n * 4, p + n * 13 + go * 5, p + n * 22 + go * 17], [6, 4, .6], 8, 6, 16, 3))
    return m, crest
def tail_tip():
    pts = [at(1380, 0, -15.5), at(1420, 30, -34), at(1452, 78, -52), at(1476, 126, -36), at(1492, 156, 10), at(1500, 168, 52)]; m = tube(pts, [(18, 13), (14, 12), (10, 10), (7, 7), (4.5, 4.5), (2, 2)], 14, 26, 30, close=False); mid = m.p; m = hide(m, None); e = V(*pts[-1]); u = unit(e - V(*pts[-2])); l = unit(V(np.cos(.3), 0, np.sin(.3)))
    f = fin(e - u * 14, [e - l * 46 - u * 16, e - l * 44 + u * 18, e - l * 24 + u * 44, e + u * 62, e + l * 24 + u * 44, e + l * 44 + u * 18, e + l * 46 - u * 16], .1); f.c = mix(0x2C8A80, 0xFFB070, step(10, 74, np.linalg.norm(f.p - e, axis=1))); ribs = [tube([e - u * 14, e + d], [2.2, .5], 6, 3, 16).paint(HORN) for d in (-l * 44 + u * 18, -l * 24 + u * 44, u * 62, l * 24 + u * 44, l * 44 + u * 18)]; return m, f, ribs
def legs_():
    """The thighs, and a paw that lies beside the way."""
    out = []; bones = []
    def make(shape, low, high, n, faces=640): m = solid(shape, low, high, n, faces); m.c = shades(m.p, m.n); m.snow(.75, rough=.3, size=18); m.light(far=60, dark=.45, rays=24); return m.skin(30)
    for s in (1, -1):
        a, b, c, d = at(812, s * 48, -46), at(850, s * 92, -74), at(800, s * 112, -124), at(742, s * 120, -132); lo = np.min([a, b, c, d], 0) - 60; hi = np.max([a, b, c, d], 0) + 60; out.append(make(lambda p: smin(10, ball(p, a, (34, 44, 50)), limb(p, a, b, 36, 25), limb(p, b, c, 22, 14), limb(p, c, d, 15, 17)), lo, hi, 4.5))
    a, b, c, d = at(612, -56, -40), at(560, -104, -62), at(500, -74, -30), at(452, -42, -13); lo = np.min([a, b, c, d], 0) - 46; hi = np.max([a, b, c, d], 0) + 46; toes = [(at(446, -40 + 8 * k, -9), at(424 - 6 * (k in (1, 2)), -43 + 11 * k, -13)) for k in range(-1, 3)]
    toes = [(at(450, -58 + 9 * k, -9), at(420 - 7 * (k in (1, 2)), -64 + 11.5 * k, -11)) for k in range(4)]; d = at(462, -46, -10)
    out.append(make(lambda p: smin(5, smin(8, limb(p, a, b, 30, 23), limb(p, b, c, 21, 13), limb(p, c, d, 13, 15)), *[limb(p, u, v, 7.5, 7.5) for u, v in toes]), lo, hi, 3.0, 1000))
    for u, v in toes: g = unit(v - u); bones.append(horn([v, v + g * 13 + V(0, 3, 0), v + g * 24 + V(0, -8, 0)], [5.4, 4, .5], 8, 6, 16, 2))
    m = out[0]; return m.add(*out[1:]), bones

def web(lines, across=5, sag=6.0, tone=0.0):
    """The skin of a wing between bones. Each line is a list of the same number of places."""
    out = []
    for a, b in zip(lines[:-1], lines[1:]):
        a, b = np.array(a), np.array(b); n = len(a); g = []
        for i in range(n):
            t = i / (n - 1)
            for u in np.linspace(0, 1, across): g.append(a[i] * (1 - u) + b[i] * u + V(0, -sag * np.sin(u * PI) * np.sin(min(1, t * 1.4) * PI / 2) ** .7, 0))
        m = sheet(np.array(g), across); m.uv = np.array([(u * 1.3, i / (n - 1) * 4) for i in range(n) for u in np.linspace(0, 1, across)]); t = np.repeat(np.linspace(0, 1, n), across); u = np.tile(np.linspace(0, 1, across), n); m.c = mix(mix(0x17606A, 0xE0683C, step(0, .8, t) * (.35 + .65 * np.sin(u * PI))), 0xFFB45E, .8 * np.sin(u * PI) ** 2 * step(.15, .7, t)); m.c *= (1 + .16 * noise(m.p, 24, 5, 2))[:, None]; out.append(m)
    m = out[0]; return m.add(*out[1:])
def bend(points, n): from scipy.interpolate import CubicSpline; q = np.array(points, float); t = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]); return CubicSpline(t, q)(np.linspace(0, t[-1], n))
def wings():
    """One wing lies over the way like a tent. The other one stands folded on the left."""
    arms, skin = [], []
    def bone(pts, radii, seg=12): m = tube(pts, radii, 9, seg, 24, lambda p, a, t: .5 * noise(p, 8, 4)); m.c = shades(m.p, m.n, .1); m.snow(.7, rough=.3, size=9); return m
    top = at(604, -72, 66); arms.append(bone([at(640, -40, -22), at(676, -84, 10), at(648, -92, 40), top], [15, 12, 9, 8])); lines = []
    for k, (f0, f1, high) in enumerate(((600, 598, 40), (636, 640, 33), (668, 676, 30), (700, 712, 28), (732, 748, 26))):
        pts = [top, at((f0 + 604) / 2, -46, high + 20 - 2 * k), at(f0, -8, high), at((f0 + f1) / 2, 28, high - 9), at(f1, 48, -4), at(f1 + 4, 62, -34)]; q = bend(pts, 16); lines.append(q); arms.append(bone(pts, [6, 4.6, 4.2, 3.6, 3, 2], 16))
    skin.append(web(lines, 6, 5.0)); arms.append(horn([top - V(0, 4, 0), top + V(0, 18, -10), top + V(0, 30, -30)], [6, 4, .6], 8, 8))
    top = at(590, 96, 112); arms.append(bone([at(630, 40, -24), at(690, 92, 24), at(640, 104, 70), top], [16, 12, 10, 8])); lines = []
    for k, (f1, side, up) in enumerate(((880, 128, 46), (872, 142, 0), (838, 146, -46), (780, 140, -84), (700, 120, -96))):
        end = at(f1, side, up); mid = (top + end) / 2 + V(0, 34 - 6 * k, 0) + unit(at(700, 40) - at(700, 0)) * 12; pts = [top, mid, end]; lines.append(bend(pts, 12)); arms.append(bone(pts, [6, 4.4, 1.4], 12))
    skin.append(web(lines, 5, 0.0)); arms.append(horn([top - V(0, 4, 0), top + V(0, 20, -10), top + V(0, 34, -32)], [6.5, 4, .6], 8, 8)); a, b = arms[0], skin[0]; return a.add(*arms[1:]), b.add(*skin[1:])
def spike(around=6, seg=8):
    """A plate of the back. Its foot is at (0, 0, 0), and it leans down the way."""
    m = tube([(0, -3, -1), (0, 3, 0), (0, 8, 2.0), (0, 13, 5.6), (0, 16.5, 10.5)], [(.9, 4.2), (1.0, 4.4), (.8, 3.4), (.5, 1.8), (.1, .15)], around, seg, 12); t = np.clip(m.p[:, 1] / 16, 0, 1); rib = .5 + .5 * np.cos(np.arctan2(m.p[:, 2] - 14 * t ** 2, m.p[:, 1] + 6) * 26); m.c = mix(mix(0x0F5E5E, 0x2FB49C, step(.0, .5, t)), 0xFFC46A, step(.45, .95, t)) * (.62 + .38 * rib)[:, None]; return m

# The ground below: black rock with rivers of lava. It goes down along the way.
def under(z): i = np.argsort(track[:, 2]); return np.interp(z, track[i, 2], nd.gaussian_filter1d(track[i, 1], 14)), np.interp(z, track[i, 2], nd.gaussian_filter1d(track[i, 0], 40))
def rivers(z): return 118 + 34 * np.sin(z / 150 + 1), -138 + 40 * np.sin(z / 170)
def bed(z0, z1):
    zz, ss = np.arange(z0, z1 + 1, 30.0), np.concatenate([np.linspace(-640, -240, 6), np.linspace(-200, 200, 17), np.linspace(240, 640, 6)]); Z, S = np.meshgrid(zz, ss, indexing="ij"); y, x = under(Z); p = np.stack([x + S, y, Z], -1); a, b = rivers(Z); ditch = np.exp(-((S - a) / 30) ** 2) + np.exp(-((S - b) / 32) ** 2)
    h = -84 - .12 * np.abs(S) + (ridges(p, (170, 400, 170), 5, 4) - .5) * 130 * (.45 + .55 * step(40, 200, np.abs(S))) - 70 * ditch + 190 * step(300, 640, np.abs(S)); shelf = np.exp(-((p[..., 0] - 62) / 62) ** 2 - ((Z - 262) / 78) ** 2); h = h * (1 - shelf) + (SKULL[1] - 62 - y) * shelf
    d = np.min([np.hypot(p[..., 0] - q[0], Z - q[2]) for q in track[::4]], 0); free = np.min([np.where(np.hypot(p[..., 0] - q[0], Z - q[2]) < 48, q[1] - 34 - y, 9e3) for q in track[::3]], 0); h = np.minimum(h, free); p[..., 1] += h; m = sheet(p, len(ss)); m.uv = np.stack([m.p[:, 0], m.p[:, 2]], -1) / 84
    if m.n[:, 1].mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    hot = np.clip(ditch, 0, 1).reshape(-1); m.c = mix(mix(0x1A1424, 0x5A4866, .5 + .7 * noise(m.p, 60, 4, 3)), 0xE04A14, hot ** 1.5 * .85); m.snow(.74, rough=.5, size=70); m.s *= 1 - step(.1, .5, hot); m.v = .55 + .45 * step(-60, 40, h.reshape(-1) + 80); return m
def lava(z0, z1):
    out = []; zz = np.arange(z0, z1 + 1, 30.0); y, x = under(zz)
    for r in rivers(zz):
        g = [[(x[i] + r[i] + q, y[i] - 118 - .12 * abs(r[i]), zz[i]) for q in (-62, -31, 0, 31, 62)] for i in range(len(zz))]; m = sheet(np.array(g).reshape(-1, 3), 5); m.uv = m.p[:, [0, 2]] / V(70, 110); m.f = m.f[:, ::-1] if m.n[:, 1].mean() < 0 else m.f; m.n = np.abs(m.n); out.append(m)
    return out[0].add(*out[1:])
VOLCANO = V(-760, 0, 1300)
def cone_r(y): return 92 + 430 * np.clip((60 - y) / 960, 0, 1.3) ** 1.7
def volcano():
    y = np.concatenate([[64, 60], np.linspace(28, -1040, 21)]); A = 81; a = np.linspace(0, 2 * PI, A); C, S = np.cos(a), np.sin(a); k = np.clip((60 - y) / 960, 0, 1.2)[:, None]; r = cone_r(y)[:, None] * np.ones(A); twist = .5 * noise(np.stack([C * 2 + 0 * r, y[:, None] / 260 + 0 * r, S * 2 + 0 * r], -1), 1.0, 8, 2)
    q = np.stack([np.cos(a + twist * .5) * 2.6, 0 * r + y[:, None] / 900, np.sin(a + twist * .5) * 2.6], -1); rib = ridges(q, 1.0, 3, 2); fine = ridges(q * V(2.7, 3, 2.7), 1.0, 13, 3); r = r + (18 + 190 * k) * (rib - .55) + (5 + 60 * k) * (fine - .5)
    p = np.stack([VOLCANO[0] + C * r, y[:, None] + 0 * r, VOLCANO[2] + S * r], -1); lip = 30 * noise(np.stack([C, 0 * a, S], -1) * 2.2, 1.0, 4, 2); p[:3, :, 1] += lip * V(1, 1, .5)[:, None]; p[0] = VOLCANO + (p[0] - VOLCANO) * V(.86, 1, .86); p[:, -1] = p[:, 0]; d = np.stack([C, 0 * a, S], -1)
    m = sheet(p, A); n = (m.n * np.tile(d, (len(y), 1))).sum(1).mean(); m.f, m.n = (m.f[:, ::-1], -m.n) if n < 0 else (m.f, m.n); m.uv = np.stack([np.tile(np.linspace(0, 40, A), len(y)), np.repeat(y / 95, A)], -1); w = (rib + .5 * fine).reshape(-1) - .8; high = step(-150, 40, m.p[:, 1])
    m.c = mix(mix(0x1C1428, 0x6E5674, .5 + 1.0 * w), 0xC8401C, high * .7); snow = step(-.02, .3, w + .3 * noise(m.p, 70, 6, 2) + .5 * (m.n[:, 1] - .35)); m.s = snow * (1 - step(-330, -110, m.p[:, 1])) * .95; m.v = .42 + .58 * step(-.45, .25, w)
    # Streams of lava run down in its valleys.
    hot = []
    for j in (1, 4, 18, 28, 39, 48, 55, 61, 68, 73, 76):
        g = []; far = 22 if j % 2 else 15
        for i in range(1, far):
            o = [(j + z) % (A - 1) for z in (-1, 0, 1)]; j = o[int(np.argmin([r[i, z] - (3 if z == j else 0) for z in o]))]; l = V(-d[j][2], 0, d[j][0]); w = (7 + 17 * k[i, 0]) * (.8 + .3 * np.sin(i * 1.3 + j)) * (1 if i < far - 3 else (far - i) / 4); c = p[i, j] + d[j] * 6; g += [c - l * w, c + d[j] * 5, c + l * w]
        e = sheet(np.array(g), 3); flip = (e.n * unit((e.p - VOLCANO) * V(1, 0, 1))).sum(1).mean() < 0; e.f, e.n = (e.f[:, ::-1], -e.n) if flip else (e.f, e.n); e.uv = np.stack([np.tile([0, .3, .6], far - 1), np.repeat(y[1:far] / 170, 3)], -1); e.c = mix(0xFFF0C0, 0xFFC080, step(0, -500, e.p[:, 1])) * 1.0; hot.append(e)
    a2 = np.linspace(0, 2 * PI, 25); lake = sheet(np.array([[(VOLCANO[0] + np.cos(t) * r, 44, VOLCANO[2] + np.sin(t) * r) for t in a2] for r in (1, 92)]).reshape(-1, 3), 25); lake.f = lake.f[:, ::-1] if lake.n[:, 1].mean() < 0 else lake.f; lake.uv = lake.p[:, [0, 2]] / 70; hot.append(lake); return m, hot[0].add(*hot[1:])
T0, T1 = 1512, 1746
def hollow(p, more=0.0):
    i = np.abs(p[..., 2][..., None] - track[498:590, 2]).argmin(-1) + 498; c = track[i]; side = (p[..., 0] - c[..., 0]) / np.cos(c[..., 6]); return np.maximum(np.hypot(side / 26, (p[..., 1] - c[..., 1] - 6) / 23) - 1 - more, np.maximum(at(T0)[2] - p[..., 2], p[..., 2] - at(T1)[2]) / 60)
def tunnel():
    """A tube of old lava through the foot of the volcano. Its walls still glow."""
    fars = np.linspace(T0 - 9, T1 + 9, 22); m = tube([at(f, 0, 7) for f in fars], [(21.0 + .8 * np.sin(k * 1.9), 21 + 2 * np.sin(k * 2.7)) for k in range(22)], 26, 42, 38, lambda p, a, t: 6 * (ridges(p * V(1, 1, .5), 22, 3, 3) - .5), close=False).inner(); t = np.linspace(0, 1, 43).repeat(27); k = step(-.3, .55, noise(m.p, 26, 12, 2)); m.c = mix(0x5A3040, 0xFFFFFF, .22 + .78 * k); e = step(.12, 0, np.minimum(t, 1 - t)); m.c = m.c * (1 - .5 * e)[:, None]; return m
def spur():
    """The rock around the tunnel: a leg of the volcano with a rough mouth at both ends."""
    pts = [at(f, s, u) for f, s, u in ((T0 - 8, 0, 6), (T0 + 24, 0, 10), (T0 + 90, -6, 16), (T0 + 150, -6, 16), (T1 - 24, 0, 10), (T1 + 8, 0, 6))]
    m = tube(pts, [(34, 31), (56, 54), (92, 84), (92, 84), (56, 54), (34, 31)], 22, 24, 70, lambda p, a, t: 26 * (ridges(p, 62, 8, 4) - .5) * np.clip(8 * t * (1 - t), .3, 1), close=False); rough = noise(m.p, 40, 6, 3); m.c = mix(0x1E1628, 0x62506C, .5 + .7 * rough); m.snow(.42, rough=.5, size=26); m.v = .55 + .45 * step(-.6, .7, m.n[:, 1] + rough * .5); lips = []
    for f, way in ((T0 - 2, -1), (T1 + 2, 1)):
        l = tube([at(f + way * (3 + 3 * np.cos(a)), np.sin(a) * 34, 6 + np.cos(a) * 31) for a in np.linspace(-.72 * PI, .72 * PI, 21)], [8 + 2.6 * np.sin(k * 2.1) for k in range(21)], 10, 40, 16, lambda p, a, t: 3.4 * (ridges(p, 11, 4, 3) - .5)); l.c = mix(0x2A1E30, 0x7A5E70, .5 + .8 * noise(l.p, 9, 4, 2)); near = step(9, 0, np.abs(hollow(l.p) * 24)); l.c = l.c * (1 - near[:, None] * .7) + rgb(0xE0561C) * near[:, None] * .7; l.snow(.4, rough=.35, size=8); lips.append(l)
    return m.add(*lips)


def open_form(p):
    """The head with an open mouth: the jaw hangs down from its joint at the back."""
    q = p.copy(); q[..., 0] = np.sqrt(q[..., 0] ** 2 + 1.0); y, z = q[..., 1], q[..., 2]; skull = ball(q, (0, 6, -8), (43, 38, 50)); top = smin(9, box(q, (0, 0, 66), (25, 15, 54), 14), limb(q, (0, 24, 20), (0, 9, 104), 17, 11), ball(q, (13, 5, 113), (14, 12, 14))); brow = path(q, [(12, 34, 58), (30, 36, 40), (49, 33, 12), (56, 40, -22)], [7, 11, 11, 5], 3); up = smin(4, smin(8, skull, top, ball(q, (35, -13, 2), (19, 19, 28))), brow)
    up = smax(2, up, -ball(q, (17, 9, 126), (6, 5, 8))); s, c = np.sin(.42), np.cos(.42); Y, Z = y + 20, z - 4; w = np.stack([q[..., 0], Y * c + Z * s - 20, Z * c - Y * s + 4], -1); jaw = smin(8, box(w, (0, -37, 56), (22, 9, 54), 8), limb(w, (27, -28, -6), (15, -38, 90), 13, 8), ball(w, (0, -39, 104), (15, 8, 12))); jaw = smax(3, jaw, -box(w, (0, -24, 66), (14, 9, 60), 6)); return smin(5, up, jaw)
def air_head():
    m = solid(open_form, (-66, -112, -66), (66, 62, 136), 2.6, 2500); x, y, z = np.abs(m.p[:, 0]), m.p[:, 1], m.p[:, 2]; m.c = shades(m.p, m.n, .08); split = -22 - .22 * np.maximum(z - 4, 0); inside = step(-.2, -.7, np.where(y > split, m.n[:, 1], -m.n[:, 1])) * step(10, 24, z) * step(27, 20, x); low = step(split + 2, split - 4, y) * step(-8, 14, z); m.c = m.c * (1 - low[:, None]) + gold(m.p, m.n) * low[:, None]; hot = mix(0xFF9A3C, 0xA02A20, step(20, 110, z)); m.c = m.c * (1 - inside[:, None]) + hot * inside[:, None]; m.s[:] = 0; m.light(far=40, dark=.5, rays=24); m = m.skin(30)
    e = [eye_side(eye().move(EYE + V(-1, 0, 0), turn=.7), s) for s in (1, -1)]; _, horns, ears = head(400, 6.0); horns.s[:] = 0; teeth = []
    for zz, h in ((112, 15), (100, 11), (86, 9), (72, 8), (58, 7)): teeth.append(horn([(23, -12, zz), (23.5, -14 - h * .6, zz + 1), (22, -14 - h, zz + 2)], [3, 2, .3], 6, 4, 16, 0).paint(0xFFF6E0))
    return m, both(teeth[0].add(*teeth[1:])).add(*[k for k in e]), horns, ears
def air_wing():
    """The left wing in two parts, spread to +x. The inner one turns at the shoulder (0, 0, 0), the outer one at the wrist."""
    def bone(pts, radii): m = tube(pts, radii, 7, 8, 30); m.c = shades(m.p, m.n, .1); m.uv *= .2; return m
    def skin(lines, a, b): m = web(lines, 5, 0); t = np.clip(m.p[:, 2] / -230, 0, 1); m.c = mix(mix(0x1C7A78, 0xE8743C, step(.05, .7, t)), 0xFFC070, .6 * step(.4, 1, t)) * (1 + .15 * noise(m.p, 30, 5, 2))[:, None]; return m
    W = V(170, 0, 30); inner = [bone([(0, 0, 0), (70, 14, -34), (170, 0, 30)], [15, 11, 9])]; a = [(0, 0, -10), (0, -2, -90), (0, -6, -200)]; b = [(70, 12, -36), (74, 4, -110), (70, -8, -190)]; c = [tuple(W), (166, 0, -80), (150, -10, -214)]; inner.append(skin([bend(k, 8) for k in (a, b, c)], 0, 1)); tips = [(330, -10, 40), (330, -8, -90), (262, -12, -190), (150, -10, -214)]; outer = []
    lines = []
    for k, e in enumerate(tips): e = V(*e) - W; pts = [V(0, 0, 0), e * .5 + unit(V(e[2], 0, -e[0])) * (-14 + 6 * k) + V(0, 6, 0), e]; lines.append(bend(pts, 8)); (outer.append(bone(pts, [8, 5, 1])) if k < 3 else None)
    outer.append(skin(lines, 0, 1)); outer.append(horn([(0, 0, 0), (8, 8, 24), (4, 12, 44)], [7, 4, .5], 7, 5)); return joined(*inner), joined(*outer)
def air_legs():
    """Two legs that it keeps near the belly in the air."""
    m = solid(lambda p: smin(6, ball(p, (24, -8, 0), (16, 22, 26)), limb(p, (28, -20, -8), (26, -36, -40), 11, 7), limb(p, (26, -36, -40), (24, -44, -66), 6, 7), *[limb(p, (24, -44, -66), (18 + 6 * k, -50, -84), 4, 3) for k in range(3)]), (0, -60, -92), (48, 20, 32), 2.6, 520); m.c = shades(m.p, m.n); return both(m.skin(30))
def air_fin():
    e = V(0, 0, 0); f = fin((0, 0, 14), [(-30, 0, 4), (-40, 0, -26), (-22, 0, -56), (0, 0, -78), (22, 0, -56), (40, 0, -26), (30, 0, 4)], .1); f.c = mix(0x2C8A80, 0xFFB070, step(10, 80, -f.p[:, 2])); return f
def kid():
    """A young dragon: a large head, a round belly, and short wings. It is 5 m long."""
    m = solid(lambda p: smin(.22, ball(p, (0, 0, 0), (.62, .6, 1.05)), limb(p, (0, .2, .8), (0, .75, 1.4), .36, .34), ball(p, (0, 1.0, 1.75), (.62, .56, .62)), ball(p, (0, .84, 2.35), (.4, .32, .42)), path(p, [(0, -.05, -.8), (0, -.1, -1.7), (0, .2, -2.5)], [.4, .2, .07]), limb(p, (np.sign(0) + .38, -.35, .3), (.42, -.8, .1), .2, .17), limb(p, (-.38, -.35, .3), (-.42, -.8, .1), .2, .17)), (-1.2, -1.3, -2.9), (1.2, 1.9, 3.0), .1, 380); k = step(-.2, -.7, m.n[:, 1]) * step(1.5, 1.2, m.p[:, 2]); m.c = mix(0xF0782C, 0xFFD45C, .5 + .5 * m.n[:, 1]) * (1 - k[:, None]) + rgb(0xFFF0C0) * k[:, None]; bits = []
    for s in (1, -1): bits += [horn([(s * .3, 1.4, 1.5), (s * .42, 1.75, 1.2), (s * .5, 2.05, .85)], [.13, .08, .01], 5, 2), tube([(s * .5, 1.12, 2.02), (s * .56, 1.13, 2.05), (s * .6, 1.13, 2.07)], [.26, .22, .02], 6, 2).paint(0xFFD24A), tube([(s * .57, 1.12, 2.1), (s * .63, 1.12, 2.13)], [.14, .1], 5, 1).paint(0x140A1C)]
    bits.append(fin((0, .15, -2.3), [(-.6, .3, -2.9), (0, .3, -3.6), (.6, .3, -2.9)], 0, 2, 2).paint(0x9A4CC8)); w = web([bend(k, 4) for k in ([(0, 0, .5), (1.5, .4, .7), (2.9, 0, .5)], [(0, 0, 0), (1.4, .2, -.3), (2.6, -.1, -.7)], [(0, 0, -.7), (.9, 0, -1.2), (1.5, -.1, -1.6)])], 3, 0); w.c = mix(0x6A2CA0, 0xE078D8, step(.4, -1.4, w.p[:, 2])); return m.add(*bits), w
def egg():
    m = solid(lambda p: ball(p, (0, 5.2, 0), (5, 6.4, 5)), (-6, -1.6, -6), (6, 13.5, 6), .5, 520); dice = np.random.default_rng(3); q = unit(dice.normal(size=(26, 3))) * V(5, 6.4, 5) + V(0, 5.2, 0); r = dice.uniform(.7, 1.7, 26); d = np.min(np.linalg.norm(m.p[:, None] - q[None], axis=2) / r, 1); s = step(1.05, .8, d)
    m.c = mix(mix(0xF6C878, 0xFFF2D0, m.p[:, 1] / 12), 0x1C9A8C, s); m.snow(.9, size=3); m.v = .62 + .38 * step(-1, .4, m.n[:, 1]); return m
def columns(seed, n, high, r=2.6):
    """Columns of basalt with six sides, as a stair, with snow on top."""
    dice = np.random.default_rng(seed); parts = []; seen = 0
    for i in range(-3, 4):
        for j in range(-3, 4):
            x, z = (i + .5 * (j % 2)) * r * 1.74, j * r * 1.5; d = np.hypot(x, z) / (r * 4.4)
            if d > 1 or seen >= n: continue
            seen += 1; h = high * (1 - d ** 1.5 * .75) * dice.uniform(.72, 1.1); a = np.arange(7) * PI / 3 + PI / 6; q = [[(x + np.cos(k) * r * w, y, z + np.sin(k) * r * w) for k in a] for y, w in ((-4, 1), (h - .5, 1), (h, .86))]; m = sheet(np.array(q).reshape(-1, 3), 7); m = m if (m.n * (m.p - V(x, 0, z)) * V(1, 0, 1)).sum() > 0 else Mesh(m.p, m.f[:, ::-1], -m.n); m = m.flat(); y = m.p[:, 1]; m.c = mix(0x5A4870, 0xC0A8CC, .35 + .6 * (y / high) + .5 * noise(V(x, 0, z)[None], 3, 5)); top = Mesh(np.vstack([[(x, h + .5, z)], [(x + np.cos(k) * r * .9, h - .1, z + np.sin(k) * r * .9) for k in a[:6]]]), [(0, (k + 1) % 6 + 1, k + 1) for k in range(6)], [(0, 1, 0)] * 7); top.s[:] = 1; m.v = .5 + .5 * step(-4, high * .7, y); parts.append(m.add(top))
    return joined(*parts)
HEAD_TURN = PI - .44; TURN = np.array([[np.cos(HEAD_TURN), 0, np.sin(HEAD_TURN)], [0, 1, 0], [-np.sin(HEAD_TURN), 0, np.cos(HEAD_TURN)]]); SKULL = V(28, -66, 332)
def tidy(m):
    """Leave out the corners that no triangle uses, and join the ones that are the same."""
    q = np.hstack([m.p, m.n, m.uv, m.c, m.s[:, None], m.v[:, None], m.glow[:, None]])[m.f.reshape(-1)]; _, first, back = np.unique(np.round(q, 2), axis=0, return_index=True, return_inverse=True); i = m.f.reshape(-1)[first]; o = Mesh(m.p[i], back.reshape(-1, 3), m.n[i]); o.c, o.s, o.v, o.glow, o.uv = m.c[i], m.s[i], m.v[i], m.glow[i], m.uv[i]; return o
def joined(*m): a = m[0].copy(); return a.add(*m[1:]) if len(m) > 1 else a
if __name__ == "__main__":
    want = [a for a in sys.argv[1:] if not a.endswith(".png")]; pic = [a for a in sys.argv[1:] if a.endswith(".png")]; shown = []; every = not want
    if every or "skins" in want: skins(); basalt()
    if every or "head" in want:
        h, horns, ears = head(); tidy(h).save("m08_head", SNOW, SHADE); tidy(horns).save("m08_horns", SNOW, SHADE); tidy(ears).save("m08_ears", SNOW, SHADE); tidy(eye()).save("m08_eye", SNOW, SHADE); tidy(lid()).save("m08_lid", SNOW, SHADE); shown.append(joined(h, horns, ears).move(SKULL, turn=HEAD_TURN))
    if every or "body" in want:
        n, crest = neck(); tip, f, ribs = tail_tip(); l, claws = legs_(); a, b, c = back(536, 698), back(698, 959), back(959, 1391); arms, skin = wings(); spike().save("m08_spike", SNOW, SHADE); spike(4, 2).save("m08_spike_far", SNOW, SHADE)
        tidy(joined(n, a, arms)).save("m08_front", SNOW, SHADE); tidy(joined(b, l)).save("m08_belly", SNOW, SHADE); tidy(joined(c, tip)).save("m08_tail", SNOW, SHADE); tidy(joined(skin, f)).save("m08_wings", SNOW, SHADE); tidy(joined(*crest, *claws, *ribs)).save("m08_claws", SNOW, SHADE); shown += [joined(n, a, b, c, tip, arms, l, skin, f, *crest, *claws, *ribs)]
    if every or "bed" in want:
        a, b = bed(-120, 660), bed(660, 1440); tidy(a).save("m08_bed1", SNOW, SHADE); tidy(b).save("m08_bed2", SNOW, SHADE); l = lava(-120, 1440); v, hot = volcano(); s = spur(); [m.cut(lambda p: hollow(p, .04)) for m in (v, s, b)]; v.cut(lambda p: np.where(p[:, 2] > 1545, -1, 1)); tidy(joined(v)).save("m08_volcano", SNOW, SHADE); tidy(s).save("m08_spur", SNOW, SHADE); tidy(joined(l, hot)).save("m08_lava", SNOW, SHADE); tidy(tunnel()).save("m08_tunnel", SNOW, SHADE); shown += [a, b, v, s, l, hot]
    if every or "air" in want:
        h, teeth, horns, ears = air_head(); tidy(h).save("m08_fly", SNOW, SHADE); tidy(joined(teeth, horns.fewer(1000))).save("m08_fly2", SNOW, SHADE); a, b = air_wing(); o = [a, b, eye_side(a, -1), eye_side(b, -1)]; [m.save(f"m08_wing{i}", SNOW, SHADE) for i, m in enumerate(o)]; tidy(air_legs()).save("m08_flyleg", SNOW, SHADE); tidy(air_fin()).save("m08_flyfin", SNOW, SHADE); m, w = kid(); tidy(m).save("m08_kid"); tidy(w).save("m08_kid1"); tidy(eye_side(w, -1)).save("m08_kid2"); tidy(egg()).save("m08_egg"); shown += [h, teeth, horns, ears, a.move((30, 0, -200)), b.move((200, 0, -170))]
        c = columns(4, 17, 26, 3.4); tidy(c).save("m08_rock1", SNOW, SHADE); tidy(columns(8, 9, 8, 1.3)).save("m08_rock2", SNOW, SHADE); tidy(columns(9, 5, 5, 1.1)).save("m08_rock3", SNOW, SHADE)
        if pic: look(pic[0].replace(".png", "2.png"), [m.add(w.copy(), eye_side(w, -1)), egg(), c], 600, 2.6, .2)
    if "sky" in want:
        # The painted sky, in a smaller file.
        f = DATA / "sky08.webp"; Image.open(f).convert("RGB").save(f, quality=66, method=6); print("sky", f.stat().st_size // 1024, "KB")
    if pic: a = joined(*shown); look(pic[0], [a.move(turn=2.4), a.move(turn=-2.2)], 1000, 0, .5)
