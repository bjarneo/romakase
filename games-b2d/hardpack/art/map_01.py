"""Sky Bazaar: a paper lantern as large as a hill, a string of towns that hangs below it, balloons, houses and a paper dragon.
The large things have the places of the map. The small ones stand on y = 0."""
from kit import *
import plan
SNOW, SHADE = 0xF4ECFF, 0xA98AD8
legs, _ = plan.read(1); track, starts = plan.line(legs)
def at(far): return track[min(int(far / 3), len(track) - 1)]
def way(z): return np.interp(z, track[60:190, 2], track[60:190, 1])
MID = V(0, way(352) + 62, 352); WIDE, HIGH = 122.0, 150.0
LAMPS = [0xFFB040, 0xFF7840, 0xFF5A78, 0xFFD060, 0xFF9838, 0x58D8C8]
WOOD, GOLD = 0x5A3038, 0xF0B040

# Shapes that turn around the y axis.
def lathe(line, around=12, lift=None, wide=None, angles=None, tile=None):
    """Turn a line of (radius, height) around y. lift(a, k) gives metres up, and wide(a, k) times the radius, for the angle and the row from 0 to 1."""
    a = np.linspace(0, 2 * PI, around + 1) if angles is None else np.append(angles, angles[0] + 2 * PI); rows = []; n = len(line); far = np.cumsum([0] + [np.hypot(line[i + 1][0] - line[i][0], line[i + 1][1] - line[i][1]) for i in range(n - 1)])
    for i, (r, y) in enumerate(line):
        k = i / max(n - 1, 1); q = r * (wide(a, k) if wide else 1) * np.ones_like(a); rows.append(np.stack([np.sin(a) * q, y + (lift(a, k) if lift else 0) * np.ones_like(a), np.cos(a) * q], -1))
    m = sheet(rows, len(a)); c = len(a)
    for i in range(n): e = unit(m.n[i * c] + m.n[i * c + c - 1]); m.n[i * c] = m.n[i * c + c - 1] = e
    for i in (0, n - 1):
        if line[i][0] < 1e-3: m.n[i * c:i * c + c] = (0, -1 if i == 0 else 1, 0) if line[0][1] < line[-1][1] else (0, 1 if i == 0 else -1, 0)
    # Without triangles that have no size.
    p = m.p[m.f]; m.f = m.f[np.linalg.norm(np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]), axis=1) > 1e-7]
    m.uv = np.stack([np.tile(a / (2 * PI), n) * (tile[0] if tile else 1), np.repeat(far, c) / (tile[1] if tile else 1)], -1); return outside(m)
def outside(m):
    """Turn the triangles so that they fit the normals, and the normals away from the axis."""
    p = m.p[m.f]; t = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]); c = m.p[m.f].mean(1); c[:, 1] = 0
    if (t * c).sum() < 0: m.f = m.f[:, ::-1]
    p = m.p[m.f]; t = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]); n = np.zeros_like(m.p); [np.add.at(n, m.f[:, k], t) for k in range(3)]
    flip = (n * m.n).sum(1) < 0; m.n[flip] = -m.n[flip]; return m
def turn_over(m): m.f = m.f[:, ::-1]; m.n = -m.n; return m
def join(parts): m = parts[0].copy(); m.add(*parts[1:]); return m
def disc(c, n, r, col, parts=6, glow=1.0, high=1.0):
    """A flat round window at a place, that looks along n."""
    n = unit(n); side = unit(np.cross((0, 1, 0), n)); up = np.cross(n, side); a = np.arange(parts) / parts * 2 * PI + PI / parts
    p = V(*c) + np.vstack([[0, 0, 0], side * np.cos(a)[:, None] * r + up * np.sin(a)[:, None] * r * high]); f = [[0, i + 1, (i + 1) % parts + 1] for i in range(parts)]; m = Mesh(p, f, np.repeat([n], parts + 1, 0)); m.paint(col); m.glow[:] = glow; return m
def rope(a, b, sag, r=.08, seg=5, col=0x6A4038, around=3):
    a, b = V(*a), V(*b); m = tube([a + (b - a) * t - V(0, sag * 4 * t * (1 - t), 0) for t in np.linspace(0, 1, seg + 1)], [r] * (seg + 1), around, seg, 4, close=False); m.paint(col); m.uv[:] = 0; return m

def lamp(r, col, around=6, tassel=True):
    """A round paper lantern that hangs from (0, 0, 0)."""
    m = lathe([(0, -r * 2.1), (r * .55, -r * 2.0), (r, -r * 1.35), (r * .95, -r * .75), (r * .5, -r * .18), (0, -r * .1)], around); k = step(-2.1, -.2, m.p[:, 1] / r); m.c = mix(mix(col, 0xFFF0B0, .55), mix(col, 0x902040, .25), np.abs(k - .45) * 1.7); m.glow[:] = 1; parts = [m]
    if tassel: t = lathe([(r * .18, -r * 3.0), (r * .1, -r * 2.05)], 3); t.paint(0xE03848); parts.append(t)
    return join(parts)
def wish(fine=True):
    """A lantern that takes its colour in the game."""
    m = lamp(1.0, 0xFFE8D0, 9 if fine else 5, fine); m.c = np.clip(mix(0xFFF6E0, 0xD8B8B8, np.abs(step(-2.1, -.2, m.p[:, 1]) - .45) * 1.7), 0, 1); return m

# The lantern: its skin has holes for the way, with golden frames around them.
RIBS = 15
def outline(n):
    """The line of a paper lantern: flat at the ends, round in the middle, and with ribs."""
    out = []
    for i in range(n + 1):
        t = -1 + 2 * i / n; y = np.sign(t) * abs(t) ** .92; r = (1 - abs(y) ** 2.5) ** .56 if abs(y) < 1 else 0; r = .30 + .70 * r; b = abs(np.sin(PI * RIBS * (i / n))) ; out.append((WIDE * r * (.985 + .025 * b), MID[1] + HIGH * y))
    return out
DOORS = [(V(0, way(MID[2] - WIDE * .94) + 14, 0), -1, 31.0), (V(0, way(MID[2] + WIDE * .72) + 12, 0), 1, 33.0)]
def shell(rings, around, inside=False):
    m = lathe(outline(rings), around, tile=(6, 1)); m.uv[:, 1] = (MID[1] + HIGH - m.p[:, 1]) / (2 * HIGH); m.p[:, 2] += MID[2]; m.uv[:, 0] += .46
    for c, way_, r in DOORS:
        # Bring the corners near the hole to its edge, so that the hole is round.
        d = np.hypot(m.p[:, 0] - c[0], m.p[:, 1] - c[1]); here = (m.p[:, 2] - MID[2]) * way_ > 0; near = here & (np.abs(d - r) < 7.5); k = (r / np.maximum(d, 1))[near]; m.p[near, 0] = c[0] + (m.p[near, 0] - c[0]) * k; m.p[near, 1] = c[1] + (m.p[near, 1] - c[1]) * k
        mid = m.p[m.f].mean(1); m.f = m.f[~((np.hypot(mid[:, 0] - c[0], mid[:, 1] - c[1]) < r - .6) & ((mid[:, 2] - MID[2]) * way_ > 0))]
    y = (m.p[:, 1] - MID[1]) / HIGH; hot = np.exp(-((y + .12) / .55) ** 2)
    if inside: m.c = mix(mix(0xD85A28, 0xFFC860, hot), 0xFFE8A0, .35 * hot); return turn_over(m)
    m.c = mix(mix(0xA02848, 0xFF9A3C, hot), 0xFFD070, .45 * hot ** 3); return m
def frames():
    """Golden rings around the holes, and small lanterns on them."""
    parts, lights = [], []
    for c, way_, r in DOORS:
        z = lambda y: MID[2] + way_ * WIDE * np.interp(y, [p[1] for p in outline(60)], [p[0] / WIDE for p in outline(60)]); pts = []
        for a in np.linspace(0, 2 * PI, 33): x, y = np.sin(a) * (r + 2), c[1] + np.cos(a) * (r + 2); w = z(y); pts.append((x, y, MID[2] + way_ * np.sqrt(max((w - MID[2]) ** 2 - x * x, 1)) + way_ * 1.5))
        m = tube(pts, [4.0] * 33, 8, 48, 9, close=False, bump=lambda p, a, t: .9 * np.maximum(0, np.cos(t * 2 * PI * 12)) ** 3); m.paint(lambda p, n: mix(0xC85A20, 0xFFD868, .55 + .3 * n[:, 1] + .3 * np.cos(np.arctan2(p[:, 0] - c[0], p[:, 1] - c[1]) * 24))); parts.append(m)
        for i in range(1, 16):
            a = PI * (-.78 + 1.56 * i / 16); x, y = np.sin(a) * (r - 1), c[1] + np.cos(a) * (r - 1); lights.append(lamp(1.7, LAMPS[i % 5], 6).move((x, y - 1.5, MID[2] + way_ * np.sqrt(max((z(y) - MID[2]) ** 2 - x * x, 1)) + way_ * 3)))
    return parts, lights
def caps():
    top, low = MID[1] + HIGH, MID[1] - HIGH; w = WIDE * .30
    a = lathe([(w * 1.0, top - 4), (w * 1.22, top - 2), (w * 1.25, top + 3), (w * 1.0, top + 7), (w * .7, top + 11), (w * .62, top + 18), (w * .8, top + 24), (w * .45, top + 34), (w * .16, top + 46), (w * .22, top + 52), (w * .08, top + 62), (0, top + 78)], 20, tile=(10, 12))
    b = lathe([(0, low - 40), (w * .22, low - 36), (w * .3, low - 28), (w * .5, low - 20), (w * .95, low - 13), (w * 1.18, low - 7), (w * 1.22, low + 1), (w, low + 4)], 20, tile=(10, 12))
    for m in (a, b): m.p[:, 2] += MID[2]; m.paint(lambda p, n: mix(0xB85028, 0xFFD060, .56 + .48 * n[:, 1] * (1 if m is a else -1) + .2 * noise(p, 14, 2)))
    a.snow(.62, rough=.2, size=8); return [a, b]
def flame():
    """The fire that lights and lifts the lantern: a golden bowl on ropes, and a round fire in it."""
    o = MID + V(0, 22, 0); bowl = lathe([(0, -17), (8, -16), (17, -10), (21, -2), (22, 1), (19.5, 1.5), (17, -3), (0, -8)], 18, lift=lambda a, k: 1.4 * np.cos(a * 9) * (.45 < k) * (k < .8)); bowl.paint(lambda p, n: mix(0x9A4420, 0xFFD060, .55 + .45 * n[:, 1])); bowl.p += o
    core = solid(lambda p: smin(3, ball(p, (0, 2, 0), (15, 13, 15)), cone(p, (0, 6, 0), 10, 26)) + 2.2 * noise(p, 9, 4, 2), (-19, -12, -19), (19, 36, 19), 1.6, 420); core.c = mix(0xFFFBE0, 0xFFB038, step(4, 30, core.p[:, 1])); core.p += o
    ropes = [rope(o + V(np.sin(a) * 21, 0, np.cos(a) * 21), o + V(np.sin(a) * 34, 124, np.cos(a) * 34), 0, .7, 2, 0xC86030, 4) for a in np.arange(6) / 6 * 2 * PI]; return join([bowl, core, *ropes])

# Houses: round, a little like lanterns, with roofs that curl up.
def house(seed, r=3.4, floors=2, wall=0xE8B080, roof=0x2E8C90, fine=True, corners=6):
    dice = np.random.default_rng(seed); parts = []; y, w = -.6, r; around = corners * 2 if fine else corners; angles = np.arange(around) / around * 2 * PI
    for q in range(floors):
        h = r * dice.uniform(.95, 1.2) * (1.15 if q == 0 else .85); line = [(w * .92, y), (w * 1.05, y + h * .45), (w * .93, y + h)] if fine else [(w * .95, y), (w * .95, y + h)]
        m = lathe(line, angles=angles); k = step(y, y + h * 1.1, m.p[:, 1]); m.c = mix(wall, 0x5A2C50, .15 + .75 * k ** 1.5); parts.append(m)
        # The frame of the roof curls up at its corners.
        curl = lambda a, k: r * .24 * np.maximum(0, np.cos(a * corners)) ** 3 * (1 - k) ** 2; out = w * 1.62; ys = y + h; last = q == floors - 1; top = (0 if last else w * .72); hh = r * (1.25 if last else .55)
        line = [(out, ys + .02 * r), (w * 1.12, ys + hh * .28), (top + (w - top) * .42, ys + hh * .62), (top, ys + hh)] if fine else [(out, ys), (top + (w - top) * .5, ys + hh * .5), (top, ys + hh)]
        m = lathe(line, angles=angles, lift=curl); a = np.arctan2(m.p[:, 0], m.p[:, 2]); ribs = .5 + .5 * np.cos(a * corners); m.c = mix(mix(roof, 0x1C1438, .5), mix(roof, 0xFFD890, .22), ribs * .8 + .1); m.s = step(.25, .75, (m.p[:, 1] - ys) / hh + .35 * noise(m.p, r * .7, seed + q) - .05) * (.95 if last else .8); parts.append(m)
        under = lathe([(w * .8, ys - .14 * r), (out * .985, ys - .05 * r)], angles=angles, lift=lambda a, k: r * .24 * np.maximum(0, np.cos(a * corners)) ** 3 * k ** 2); under.n = np.tile((0, -1.0, 0), (len(under.p), 1)); p = under.p[under.f]; f = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0])[:, 1] > 0; under.f[f] = under.f[f][:, ::-1]; under.c = mix(0xFF9A48, 0x6A2838, step(w * .8, out, np.hypot(under.p[:, 0], under.p[:, 2]))); parts.append(under)
        # Narrow windows with light, and a door below.
        n = around if fine else 3
        for i in range(n):
            a = (i + .5) / n * 2 * PI + (0 if fine else .4); o = V(np.sin(a), 0, np.cos(a)); e = w * (1.05 * np.cos(PI / around) + .012 if fine else .99 * np.cos(PI / around) + .01)
            if fine and dice.random() < .16: continue
            door = fine and q == 0 and i % 4 == 1; s = r * (.17 if fine else .24); mid = o * (e + .05) + V(0, y + h * (.36 if door else .55), 0); tone = mix(0xFF9A38, 0xFFE890, dice.random())
            parts.append(disc(mid, o, s * (1.35 if door else 1), tone, 6 if fine else 4, 1, 2.1 if door else 1.55))
        y, w = ys + hh * .86, w * .74
    tip = lathe([(r * .07, y), (r * .1, y + r * .16), (0, y + r * .55)], 4); tip.paint(GOLD); parts.append(tip); return join(parts)
ROOFS = [0x2A8C94, 0xB03850, 0x5A48B0, 0xD88830, 0x2F7A6A, 0x8C3A90]
WALLS = [0xF0B078, 0xE8A088, 0xD8A8A0, 0xF0C080]

def isle(r, deep, seed, faces, flat_=0.0):
    """A floating rock: flat above, with a torn point below."""
    def shape(p):
        y = p[..., 1]; w = np.hypot(p[..., 0], p[..., 2]); a = np.arctan2(p[..., 0], p[..., 2]); k = np.clip(-y / deep, 0, 1); edge = r * (1 - k ** 1.35) * (1 + .10 * np.cos(a * 3 + seed) + .07 * np.cos(a * 5 + 2 * seed)); return smax(r * .05, (w - edge) * .75, y - .02 * r) + r * .16 * (ridges(p * V(1, .5, 1), r * .55, seed, 3) - .55) * step(0, .12, k)
    m = solid(shape, (-r * 1.35, -deep * 1.12, -r * 1.35), (r * 1.35, r * .2, r * 1.35), r / 17, faces)
    m.paint(lambda p, n: mix(mix(0x5A3A8C, 0xB07CB4, .5 + .6 * noise(p, r * .4, seed, 2)), 0xFF9A58, step(-.22 * r, .0, p[:, 1]) * .55)); m.snow(.6, rough=.15, size=r * .3); return m
def big_rock(seed, r, deep, y, faces):
    """A large rock for the string below the lantern. The game puts the houses on it."""
    rock = isle(r, deep, seed, faces); rock.v = .62 + .38 * step(-1, .4, rock.n[:, 1]) * step(-deep * 1.1, -.1 * deep, rock.p[:, 1]); rock = rock.skin(r * .42); rock.p += V(0, y, MID[2]); return rock
CHAIN = [("rock", -395, 60, 70, 13), ("lamp", -545, 42, 50, 0), ("rock", -690, 80, 96, 26), ("lamp", -880, 40, 48, 0), ("rock", -1040, 58, 70, 12), ("lamp", -1262, 66, 78, 0)]
def small_lantern(r, h, y, seed):
    n = 12; line = []
    for i in range(n + 1): t = -1 + 2 * i / n; q = .3 + .7 * (1 - abs(t) ** 2.5) ** .56 if abs(t) < 1 else .3; line.append((r * q, y + h * t))
    m = lathe(line, 26, tile=(4, 1)); m.uv[:, 1] = (y + h - m.p[:, 1]) / (2 * h); k = np.exp(-((m.p[:, 1] - y) / h / .6) ** 2); m.c = mix(mix(0xA02848, 0xFF9A3C, k), 0xFFD070, .5 * k ** 3); m.p[:, 2] += MID[2]
    a = lathe([(r * .3, y + h - 1), (r * .4, y + h), (r * .36, y + h + 3), (r * .12, y + h + 9), (0, y + h + 12)], 12, tile=(5, 12)); b = lathe([(0, y - h - 12), (r * .12, y - h - 9), (r * .38, y - h - 2), (r * .4, y - h), (r * .3, y - h + 1)], 12, tile=(5, 12))
    for q in (a, b): q.p[:, 2] += MID[2]; q.paint(lambda p, n: mix(0x9A4428, 0xFFC04C, .5 + .5 * np.abs(n[:, 1])))
    return m, [a, b]
def string():
    """All that hangs below the lantern: rocks with towns, smaller lanterns, golden ropes, and long tassels at its end."""
    rocks, skins, gold = [], [], []; o = V(0, 0, MID[2]); last = MID[1] - HIGH - 38; wide = 0
    for i, (kind, y, r, h, many) in enumerate(CHAIN):
        if kind == "rock":
            rocks.append(big_rock(31 + i, r, h * 1.5, y, 1100 if r > 70 else 800))
            for k in range(6): t = (k + .3) / 6 * 2 * PI; gold.append(rope(o + V(0, last + 2, 0), o + V(np.sin(t) * r * .93, y, np.cos(t) * r * .93), 0, .8, 2, 0xE89048, 4))
            last = y - h * 1.5
        else:
            a, b = small_lantern(r, h, y, i); skins.append(a); gold += b; gold.append(rope(o + V(0, last + 14, 0), o + V(0, y + h + 8, 0), 0, 1.5, 1, 0xE89048, 5)); last = y - h - 10
    for k in range(9): t = k / 9 * 2 * PI; w = 13 if k % 2 else 8; gold.append(rope(o + V(np.sin(t) * 5, last + 6, np.cos(t) * 5), o + V(np.sin(t) * w, last - 90 - 26 * (k % 3), np.cos(t) * w), 0, 1.4, 3, 0xE04858, 4))
    return rocks, skins, gold

def balloon(seed, r, colors, fine=True):
    """A balloon with stripes, open below. Its middle is at (0, 0, 0)."""
    n = 8; angles = (np.repeat(np.arange(n), 2) + np.tile([.06, .94], n)) / n * 2 * PI if fine else np.arange(8) / 8 * 2 * PI
    line = [(r * .22, -r * 1.35), (r * .5, -r * 1.02), (r * .86, -r * .5), (r, 0), (r * .92, r * .42), (r * .62, r * .8), (r * .2, r * .99), (0, r * 1.02)] if fine else [(r * .22, -r * 1.35), (r * .86, -r * .5), (r, 0), (r * .8, r * .62), (0, r * 1.02)]
    m = lathe(line, angles=angles, wide=(lambda a, k: 1 - .05 * np.cos(a * n) ** 8 * np.sin(PI * k)) if fine else None); a = np.arctan2(m.p[:, 0], m.p[:, 2]) % (2 * PI); g = np.floor(a / (2 * PI) * n + 1e-6).astype(int) % 2; k = step(-1.35, 1.0, m.p[:, 1] / r)
    m.c = np.where(g[:, None] == 0, mix(colors[0], colors[0], k), mix(colors[1], colors[1], k)); m.c = m.c * (1.12 - .72 * k ** 1.2)[:, None]; m.c = mix(m.c, 0xFFC860, .55 * (1 - k) ** 2) ; m.glow[:] = 1; m.s = step(.82, .97, k + .05 * noise(m.p, r * .3, seed)) * .3; return m
def float_(seed, colors, fine=True):
    """A small rock with houses that hangs from a balloon. The rock is at (0, 0, 0)."""
    dice = np.random.default_rng(seed); r = 13.0; rock = isle(r, 17, seed, 260 if fine else 70); rock.v = .5 + .5 * step(-1, .4, rock.n[:, 1]); parts = [rock]; put = []
    for i, (x, z, s, fl) in enumerate([(-5, 3, 1.0, 2), (5, -3, .85, 2), (3, 6.5, .6, 1), (-4, -6.5, .65, 1)][:4 if fine else 2]): parts.append(house(seed * 10 + i, 3.4 * s, fl if fine else 1, WALLS[i], ROOFS[(seed + i) % 6], False, 6).move((x, .3, z), turn=i))
    b = balloon(seed, 13.5, colors, fine); b.p += V(0, 44, 0); parts.append(b)
    if fine:
        for k in range(5): t = k / 5 * 2 * PI; parts.append(rope((np.sin(t) * 12, 0, np.cos(t) * 12), (np.sin(t) * 6.5, 30, np.cos(t) * 6.5), 0, .16, 1, 0x8A5040))
        for k in range(12): t = k / 12 * 2 * PI; parts.append(lamp(.8, LAMPS[k % 6], 4, False).move((np.sin(t) * 13.4, -.6 - (k % 3), np.cos(t) * 13.4)))
    return join(parts)

def line():
    """24 metres of rope along z that hangs down 1.5 metres in the middle."""
    return rope((0, 0, 0), (0, 0, 24), 1.5, .07, 6, 0x9A5A48)
def post(fine=True):
    """A post at the edge of the way, with a large lantern on its arm."""
    parts = [tube([(0, -1.5, 0), (0, 2.5, 0), (0, 5.4, 0)], [.24, .17, .13], 5 if fine else 3, 2 if fine else 1, 4)]; parts[0].paint(lambda p, n: mix(0x3A2030, 0xB06038, step(0, 5.5, p[:, 1]))); a = tube([(0, 4.9, 0), (-.7, 5.5, 0), (-1.5, 5.3, 0)], [.11, .1, .07], 4 if fine else 3, 3 if fine else 1, 4); a.paint(0xA85A38); parts.append(a); parts.append(lamp(.85, 0xFFB040, 7 if fine else 4, fine).move((-1.5, 5.2, 0))); return join(parts)
def tower():
    """The two posts at the end of a bridge. Each one carries a large round lantern under a small roof."""
    parts = []
    for x in (-14.6, 14.6):
        p = lathe([(1.7, -7), (1.35, -1), (.8, 3), (.62, 9), (.95, 11.2), (1.5, 11.6), (1.2, 12.2), (.4, 12.6)], 8); k = np.sin(p.p[:, 1] * 1.6 + np.arctan2(p.p[:, 0], p.p[:, 2]) * 2); p.c = mix(mix(0x4A2A70, 0xE8A040, .5 + .5 * k), 0xFFD060, step(10.8, 11.3, p.p[:, 1])); p.p[:, 0] += x; parts.append(p)
        q = lathe([(.5, 12.2), (2.2, 13.2), (2.9, 15.0), (2.6, 16.8), (1.2, 18.0)], 12); q.c = mix(0xFFE890, 0xFF7030, np.abs(q.p[:, 1] - 14.6) / 3.4); q.p[:, 0] += x; q.glow[:] = 1; parts.append(q)
        r = lathe([(3.1, 17.4), (1.7, 18.3), (.6, 19.6), (0, 22.0)], 12, lift=lambda a, k: .5 * np.cos(a * 6) * (1 - k) ** 3); r.c = mix(0x2A6C88, 0xFFC050, step(18.4, 21, r.p[:, 1])); r.snow(.5, rough=.2); r.p[:, 0] += x; parts.append(r)
    return join(parts)
def stall(seed, col, fine=True):
    """A place of the market: four posts, a cloth roof with stripes, and glowing goods."""
    dice = np.random.default_rng(seed); parts = []; w, d = 3.4, 2.1
    for x in (-1, 1):
        for z in (-1, 1): p = tube([(x * w * .92, -.6, z * d * .85), (x * w * .92, 2.9 if z > 0 else 3.6, z * d * .85)], [.12, .1], 4, 1, 4); p.paint(WOOD); parts.append(p)
    rows = []; n = 8
    for j in range(4): t = j / 3; rows.append([(-w * 1.1 + 2.2 * w * i / n, 3.75 - .9 * t ** 1.4 - .16 * np.sin(PI * i / n) + (.0 if j < 3 else -.28 * (i % 2)), -d * 1.05 + 2.4 * d * t) for i in range(n + 1)])
    m = sheet(rows, n + 1); i = np.tile(np.arange(n + 1), 4); m.c = np.where((i % 2)[:, None] == 0, rgb(col), rgb(0xFFE8C0)); m.n = np.where(m.n[:, 1:2] < 0, -m.n, m.n); p = m.p[m.f]; f = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0])[:, 1] < 0; m.f[f] = m.f[f][:, ::-1]; parts.append(m)
    u = turn_over(m.copy()); u.p[:, 1] -= .05; u.c = u.c * .55 + rgb(0xFF9A40) * .4; parts.append(u)
    b = solid(lambda p: box(p, (0, .55, .5), (w * .9, .6, d * .5), .12), (-w, -.2, -.8), (w, 1.4, 1.8), .16, 60); b.paint(lambda p, n: mix(0x5A2838, 0xC87848, step(-.2, 1.2, p[:, 1]))); parts.append(b)
    for i in range(9): r = dice.uniform(.2, .36); g = lathe([(0, -r), (r, 0), (0, r)], 5); g.paint(mix(LAMPS[dice.integers(0, 6)], 0xFFF0C0, .3)); parts.append(g.move((-w * .75 + i * w * .19, 1.2 + r * .8, .4 + .35 * (i % 2))))
    parts.append(lamp(.5, 0xFFB040, 6).move((-w * .5, 2.9, d))); parts.append(lamp(.5, 0xFF7840, 6).move((w * .5, 2.9, d))); return join(parts)

# The dragon: a head, many round parts of paper, and a tail. All of them look to z.
def head():
    def shape(p):
        q = p * V(1, 1, 1); q = np.stack([np.abs(p[..., 0]), p[..., 1], p[..., 2]], -1)
        skull = smin(.5, ball(q, (0, .6, 0), (2.9, 2.5, 3.2)), ball(q, (0, .55, 3.6), (2.0, 1.25, 3.0)), ball(q, (1.0, 1.5, 6.0), (.85, .75, .9)), ball(q, (0, .75, 5.9), (1.8, .9, 1.2)))
        jaw = smin(.4, limb(q, (.9, -1.2, .4), (.7, -2.5, 5.0), .9, .55), ball(q, (0, -2.45, 4.6), (1.3, .5, 1.5))); brow = ball(q, (1.75, 2.45, 2.0), (1.0, .7, 1.7)); cheek = ball(q, (2.4, -.3, .6), (.9, 1.2, 1.6))
        teeth = np.min([cone(np.stack([q[..., 0], -q[..., 1], q[..., 2]], -1), (1.15, .25, z), .3, 1.1) for z in (3.4, 4.6, 5.8)], 0); return np.minimum(smin(.35, skull, jaw, brow, cheek), teeth)
    m = solid(shape, (-4.2, -4, -4), (4.2, 4.2, 8), .2, 1100); x = np.abs(m.p[:, 0]); y, z = m.p[:, 1], m.p[:, 2]
    m.c = mix(mix(0xD8283C, 0xFF8A30, step(-.5, 2.6, y + .4 * np.sin(z * 2.2))), 0xFFD860, step(.55, .9, np.sin(z * 1.6 + x * 1.3)) * .6); inside = (y < .3) & (y > -2.4) & (z > .5) & (x < 1.6); m.c = mix(m.c, 0xFF5020, inside * .75); teeth = (y < .05) & (y > -1.4) & (x > .82) & (x < 1.5) & (z > 3); m.c = mix(m.c, 0xFFF4D8, teeth * .9); m.v = .6 + .4 * step(-1, .5, m.n[:, 1]); parts = [m]
    for s in (-1, 1):
        parts += [disc((s * 2.35, 1.55, 2.9), (s * .75, .1, .66), 1.0, 0xFFFBD0, 10), disc((s * 2.42, 1.55, 2.98), (s * .75, .1, .66), .42, 0x501028, 6)]
        h = tube([(s * 1.3, 2.6, .2), (s * 2.2, 4.8, -1.6), (s * 2.4, 6.2, -4.2), (s * 3.4, 8.4, -5.8)], [.55, .42, .3, .06], 6, 9, 4); h.paint(lambda p, n: mix(0xFFC040, 0xFFF0B0, step(2, 8, p[:, 1]))); parts.append(h); h = tube([(s * 2.3, 5.2, -2.3), (s * 3.6, 6.2, -2.6), (s * 4.2, 7.4, -2.4)], [.3, .2, .04], 5, 4, 4); h.paint(0xFFD870); parts.append(h)
        w = tube([(s * 1.5, 1.2, 6.8), (s * 4.0, 2.2, 7.6), (s * 6.0, .6, 5.0), (s * 7.4, 1.6, 1.4)], [.16, .14, .1, .03], 4, 9, 4); w.paint(0xFFE090); parts.append(w)
        # A collar of paper leaves behind the head.
        for i in range(6):
            a = .25 + i * .5; e = V(np.sin(a) * s, np.cos(a), 0); b = e * 2.4 + V(0, .4, -1.6); t = e * (6.2 - .4 * i) + V(0, .6, -5.6 + .3 * i); k = unit(np.cross(e, (0, 0, 1))) * 1.05; f = sheet([[b - k, b + k], [(b + t) / 2 - k * 1.35 + e * .7, (b + t) / 2 + k * 1.35 + e * .7], [t, t]], 2); f.c = np.repeat([rgb(0xFFC850), rgb(0x30B8A8), rgb(0x2A5CB8)], 2, 0); g = turn_over(f.copy()); parts += [f, g]
    return join(parts).move((0, -.4, 1.5))
def ring_part(fins=False):
    """One part of the body: a paper lantern on its side, with a comb on its back."""
    r = 3.0; m = lathe([(r * .78, -2.5), (r * 1.0, -1.4), (r * 1.0, 1.2), (r * .78, 2.3)], 10); m.p = m.p[:, [0, 2, 1]] * V(1, 1, 1); m.n = m.n[:, [0, 2, 1]]; m.f = m.f[:, ::-1]; e = np.abs(m.p[:, 2]) / 2.5; y = m.p[:, 1] / r
    m.c = mix(mix(0xFFB040, 0xE8303C, step(-.6, .5, y)), 0x8A1838, .75 * step(.5, 1, e)); m.c = mix(m.c, 0xFFE8A0, step(-.5, -.95, y) * .6); parts = [m]
    f = sheet([[(0, r * .9, -2.2), (0, r * .95, 1.9)], [(0, r * 1.75, -3.0), (0, r * 1.05, 1.4)]], 2); f.paint(lambda p, n: mix(0xFFC850, 0x28B0A0, step(r * .9, r * 1.6, p[:, 1]))); parts += [f, turn_over(f.copy())]
    if fins:
        for s in (-1, 1): f = sheet([[(s * r * .9, -.2, 1.5), (s * r * .9, -.4, -1.8)], [(s * r * 2.0, 1.2, .6), (s * r * 1.9, .4, -3.0)], [(s * r * 3.0, .6, -1.6), (s * r * 2.6, -.4, -4.8)]], 2); f.c = np.repeat([rgb(0xFFC850), rgb(0x30B8A8), rgb(0x2A5CB8)], 2, 0); parts += [f, turn_over(f.copy())]
    return join(parts)
def tail():
    parts = []; m = lathe([(2.3, 2.3), (1.4, -2), (.4, -7), (0, -9)], 8); m.p = m.p[:, [0, 2, 1]]; m.n = m.n[:, [0, 2, 1]]; m.f = m.f[:, ::-1]; m.c = mix(0xE8303C, 0xFFB040, step(0, -9, m.p[:, 2])); parts.append(m)
    for i in range(7): a = i / 7 * 2 * PI; e = V(np.sin(a), np.cos(a), 0); k = unit(np.cross(e, (0, 0, 1))) * .8; f = sheet([[e * .8 + V(0, 0, -5) - k * .4, e * .8 + V(0, 0, -5) + k * .4], [e * 3.2 + V(0, 0, -10) - k, e * 3.2 + V(0, 0, -10) + k], [e * 3.8 + V(0, 0, -16), e * 3.8 + V(0, 0, -16)]], 2); f.c = np.repeat([rgb(0xFFC850), rgb(0x30B8A8), rgb(0x2A5CB8)], 2, 0); parts += [f, turn_over(f.copy())]
    return join(parts)

def skin():
    """The paper of the lanterns: ribs, large fish, waves and clouds, painted with a brush."""
    from PIL import Image, ImageDraw, ImageFilter
    from scipy import ndimage as nd
    n = 1024; big = Image.new("L", (n * 3, n), 0); d = ImageDraw.Draw(big); dice = np.random.default_rng(4)
    def bow(points, n=24):
        """A soft line through points."""
        from scipy.interpolate import CubicSpline
        q = np.array(points, float); t = np.linspace(0, 1, len(q)); return [tuple(v) for v in CubicSpline(t, q)(np.linspace(0, 1, n))]
    def fish(cx, cy, s):
        f = lambda x, y: (cx + s * x, cy + s * y); put = lambda pts, tone: d.polygon([f(*q) for q in pts], fill=tone)
        # Tail and fins like cloth, then the body over them.
        put(bow([(.24, .03), (.42, -.10), (.58, -.34), (.70, -.38)]) + bow([(.70, -.38), (.62, -.20), (.50, -.02), (.52, .10)]) + bow([(.52, .10), (.56, .22), (.64, .34), (.60, .40)]) + bow([(.60, .40), (.44, .34), (.34, .14), (.24, .09)]), 150)
        put(bow([(-.22, -.16), (-.14, -.34), (.04, -.44), (.20, -.42)]) + bow([(.20, -.42), (.14, -.30), (.16, -.18), (.24, -.06)]), 150); put(bow([(-.16, .20), (-.08, .34), (.02, .42), (.12, .42)]) + bow([(.12, .42), (.08, .32), (.08, .22), (.12, .14)]), 150)
        for q in range(5):
            u = (0, .12, .84, .93, 1)[q]; d.line([f(*v) for v in bow([(.28, .05), (.42, -.08 + .24 * u), (.54, -.24 + .50 * u), (.60, -.32 + .62 * u)])], fill=225, width=5); d.line([f(-.14 + .07 * q, -.20), f(-.06 + .055 * q, -.40)], fill=225, width=5)
        up = bow([(-.46, .02), (-.36, -.12), (-.14, -.20), (.10, -.13), (.32, .02)], 40); lo = bow([(.32, .08), (.12, .16), (-.12, .24), (-.34, .18), (-.46, .02)], 40); put(up + lo, 215)
        for i in range(4):
            for j in range(3): x, y = -.12 + .095 * i + .045 * (j % 2), -.10 + .085 * j + .02 * i; r = .062 - .006 * i; d.arc((*f(x - r, y - r), *f(x + r, y + r)), -80, 80, fill=60, width=8)
        d.arc((*f(-.40, -.14), *f(-.20, .20)), -70, 70, fill=40, width=10); d.ellipse((*f(-.375, -.055), *f(-.305, .015)), fill=0); d.ellipse((*f(-.352, -.032), *f(-.322, -.002)), fill=230)
        for y in (.06, .10): d.line([f(*v) for v in bow([(-.42, y), (-.52, y + .06), (-.60, y + .02)])], fill=190, width=6)
    for k in (0, 1, 2): fish(n * k + n * .46, n * .40, n * .66)
    for k in range(-1, 4):
        # Waves below, and clouds above.
        for j in range(3):
            for i in range(4): x, y = n * k + n * (i + .5 * (j % 2)) / 4, n * (.84 + .055 * j); [d.arc((x - q, y - q, x + q, y + q), 180, 360, fill=190, width=13) for q in (118, 82, 46)]
        for cx, cy, s in ((.18, .15, .11), (.68, .19, .13)):
            for q in range(3): x, y, r = n * (k + cx) + (q - 1) * n * s * .9, n * cy - (q == 1) * n * s * .35, n * s * (.62 if q == 1 else .5); [d.arc((x - e, y - e, x + e, y + e), 150, 420, fill=170, width=11) for e in (r, r * .55)]
    ink = np.asarray(big.filter(ImageFilter.GaussianBlur(1.6)), float)[:, n:2 * n] / 255; yy = np.arange(n)[:, None] / n; f = yy * RIBS % 1; rib = np.exp(-(np.minimum(f, 1 - f) / .035) ** 2); belly = .82 + .24 * np.sin(PI * f) ** .8; grain = nd.gaussian_filter(dice.normal(size=(n, n)), (1.5, 14), mode="wrap"); grain = grain / grain.std()
    light = belly * (1 - .55 * rib) + .025 * grain; xx = np.arange(n)[None, :] / n; g = xx * 4 % 1; light = light * (1 - .22 * np.exp(-(np.minimum(g, 1 - g) / .012) ** 2)); c = np.stack([light, light * (1 - .02 * f), light * .96], -1); c = c * (1 - ink[..., None] * np.array([.30, .72, .55])); band = np.exp(-((yy - .055) / .02) ** 2) + np.exp(-((yy - .945) / .02) ** 2); c = c * (1 - band[..., None] * np.array([.1, .5, .5]))
    im = Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)).resize((768, 768), Image.LANCZOS); im.save(DATA / "skin_m01_paper.webp", quality=80, method=6); print("paper", (DATA / "skin_m01_paper.webp").stat().st_size // 1024, "KB")

if __name__ == "__main__":
    what = sys.argv[1:] or ["all"]; every = "all" in what
    if every or "skin" in what: skin()
    if every or "lantern" in what:
        rings, lights_ = frames(); shell(45, 48).save("m01_shell", SNOW, SHADE); shell(30, 40, True).save("m01_inside", SNOW, SHADE); join(caps() + rings).save("m01_gold", SNOW, SHADE); f = flame().add(*lights_); f.uv[:] = 0; f.save("m01_fire")
    if every or "string" in what:
        rocks, skins, gold = string(); join(rocks).save("m01_rocks", SNOW, SHADE); join(skins).save("m01_lamps", SNOW, SHADE); join(gold).save("m01_ropes")
    if every or "small" in what:
        for i, (s, fl, wall, roof) in enumerate([(4.0, 2, 0, 0), (3.2, 3, 1, 1), (4.6, 1, 3, 3)]): house(5 + i, s, fl, WALLS[wall], ROOFS[roof]).save(f"m01_house{i + 1}"); house(5 + i, s, min(fl, 2), WALLS[wall], ROOFS[roof], False).save(f"m01_house{i + 1}_far")
        for i, c in enumerate([(0xE8483C, 0xFFD070), (0x3A9CA8, 0xFFC880)]): float_(3 + i, c).save(f"m01_float{i + 1}"); float_(3 + i, c, False).save(f"m01_float{i + 1}_far")
        balloon(2, 8, (0xF06038, 0xFFD880)).add(lathe([(1.6, -14.4), (2.1, -12.6), (1.9, -12.4)], 8).paint(0xB86838)).save("m01_balloon"); balloon(2, 8, (0xF06038, 0xFFD880), False).save("m01_balloon_far")
        wish().save("m01_wish"); wish(False).save("m01_wish_far"); line().save("m01_line"); post().save("m01_post"); post(False).save("m01_post_far"); stall(3, 0xD83C48).save("m01_stall1"); stall(8, 0x2E9C98).save("m01_stall2")
    def scaled(m, size, plain=(.5, .5)):
        """Coordinates for the skin of scales. Parts without them get one bright point of it."""
        m.uv = np.stack([np.abs(np.arctan2(m.p[:, 0], m.p[:, 1])) / (2 * PI) * round(19 / size), m.p[:, 2] / size], -1); return m
    if every or "dragon" in what: [scaled(m, z).save(n, SNOW, SHADE) for m, z, n in ((head(), 5, "m01_head"), (ring_part(), 9.5, "m01_part"), (ring_part(True), 9.5, "m01_fin"), (tail(), 9.5, "m01_tail"))]; tower().save("m01_tower")
