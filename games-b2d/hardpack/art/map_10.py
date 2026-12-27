"""Moonfall: a moon that breaks open, its heart of crystal, the ends of its pieces, a tunnel through a geode, and hares that watch.

The six pieces of the moon have their own middle, because the game moves them. All other large things have the numbers of the map.
    python art/map_10.py              makes all models        python art/map_10.py moon OUT.png      makes only one part, and draws it
"""
from kit import *
import plan
from PIL import Image
import re
from scipy import ndimage as nd
SNOW, SHADE = 0xFAF6FF, 0xB9A8EC
legs, _ = plan.read(10); track, starts = plan.line(legs)
MID, R, IN = V(0, -143, 555), 300.0, 205.0
AQUA, WHITE, ROSE, DEEP, LILAC = 0x3CF0DC, 0xE8FFFC, 0xFF7CB4, 0x3A1C78, 0xB49CE4
def at(far): return track[int(far / 3)]

# ---- Skins ----
N = 512; yy, xx = np.mgrid[0:N, 0:N] / N
def soft(seed, sx, sy, parts=1):
    out, k = 0, 1
    for q in range(parts): a = nd.gaussian_filter(np.random.default_rng(seed + q).normal(size=(N, N)), (sy * N / 2 ** q, sx * N / 2 ** q), mode="wrap"); out = out + a / a.std() * k; k *= .55
    return np.clip(out / 2.4, -1, 1)
def lit(h, k=1.0): gy, gx = np.roll(h, -1, 0) - np.roll(h, 1, 0), np.roll(h, -1, 1) - np.roll(h, 1, 1); return np.clip((-gx * .6 - gy * .8) * k, -1, 1)
def write(name, c): Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)).save(DATA / f"skin_m10_{name}.webp", quality=72, method=6); print(name, (DATA / f"skin_m10_{name}.webp").stat().st_size // 1024, "KB")
def skins():
    # Dust with craters in many sizes.
    h = 1.6 * soft(3, .06, .06, 5); dice = np.random.default_rng(12); tone = np.zeros((N, N))
    for i in range(30):
        x, y, r = dice.random(), dice.random(), .012 + .11 * dice.random() ** 3.2; d = np.hypot((xx - x + .5) % 1 - .5, (yy - y + .5) % 1 - .5) / r * (1 + .07 * soft(40 + i % 5, .03, .03))
        bowl = np.where(d < 1, (d * d - 1) * 1.0, 0) + 1.0 * np.exp(-((d - 1) / .22) ** 2) * .7; h += bowl * r * 78; tone += np.where(d < .9, -.08, 0) + .07 * np.exp(-((d - 1.15) / .3) ** 2)
    l = .84 + tone + .42 * lit(nd.gaussian_filter(h, 1.4, mode="wrap")) + .05 * soft(8, .008, .008, 2); write("moon", l[..., None] * (1 + soft(20, .1, .1, 2)[..., None] * V(.05, 0, -.04)))
    # The broken stone: bands of agate that go around the middle of the moon. v goes from the crust to the inside.
    w = yy + .03 * soft(5, .09, .5) + .008 * soft(6, .03, .3, 2); edge = lambda a, b: step(a, b, w)
    c = mix(0xA084D0, 0x8A5CC0, edge(.02, .2)); stops = [(.2, 0x6A3CA8), (.27, 0xE8B0E0), (.31, 0x5A2C98), (.42, 0xC060C0), (.47, 0xFFD6EC), (.5, 0x7A3CB4), (.6, 0x482488), (.68, 0xFF8CC0), (.71, 0xFFF0F8), (.74, 0x3A5CC8), (.83, 0x48B0E8), (.9, 0x7CF4E8), (.96, 0xE8FFFC)]
    for a, col in stops: c = c * (1 - edge(a - .008, a + .008)[..., None]) + rgb(col) * edge(a - .008, a + .008)[..., None]
    fine = np.sin(w * 2 * PI * 34 + 2 * soft(9, .1, .3)) * .06; crack = np.clip((1 - np.abs(soft(15, .06, .16, 3)) - .92) / .08, 0, 1); c = c * (1 + fine - .4 * crack + .5 * lit(nd.gaussian_filter(1.3 * soft(3, .03, .03, 4) - 2 * crack, 1.2, mode="wrap")))[..., None]; c[:3] = c[3]; write("agate", c)

def weld(m):
    """Corners that are the same in all their numbers become one."""
    key = np.round(np.hstack([m.p, m.n * .5, m.uv * 4, m.c * .5, m.s[:, None], m.v[:, None]]), 2); a, first, back = np.unique(key, axis=0, return_index=True, return_inverse=True); f = back.reshape(-1)[m.f]
    for k in ("p", "n", "c", "s", "v", "glow", "uv"): setattr(m, k, getattr(m, k)[first])
    m.f = f; return m
# ---- Crystals ----
def crystal(foot, way_, long, thick, seed, col=(DEEP, AQUA, WHITE)):
    """One crystal with six sides and a tip."""
    dice = np.random.default_rng(seed); d = unit(way_); a = unit(np.cross(d, (0, 0, 1) if abs(d[2]) < .9 else (1, 0, 0))); b = np.cross(d, a); t = np.arange(6) * PI / 3 + dice.random(); q = thick * (1 + .25 * dice.uniform(-1, 1, 6)); ring_ = lambda k, h: V(*foot) + d * h + (a * np.cos(t)[:, None] + b * np.sin(t)[:, None]) * (q * k)[:, None]
    top = V(*foot) + d * long + (a * dice.uniform(-.3, .3) + b * dice.uniform(-.3, .3)) * thick; p = np.vstack([ring_(.8, -thick * .6), ring_(1, long * .72), [top]]); f = []
    for i in range(6): j = (i + 1) % 6; f += [(i, j, 6 + j), (i, 6 + j, 6 + i), (6 + i, 6 + j, 12)]
    m = Mesh(p, f, np.zeros((13, 3))); mid = V(*foot) + d * long * .5; back = (np.cross(p[m.f[:, 1]] - p[m.f[:, 0]], p[m.f[:, 2]] - p[m.f[:, 0]]) * (p[m.f].mean(1) - mid)).sum(1) < 0; m.f[back] = m.f[back][:, ::-1]
    k = np.array([0] * 6 + [.62] * 6 + [1]); m.c = np.where(k[:, None] < .62, mix(col[0], col[1], k / .62), mix(col[1], col[2], (k - .62) / .38)); return m.flat()
def cluster(foot, n, size, seed, many=6, col=(DEEP, AQUA, WHITE)):
    dice = np.random.default_rng(seed); n = unit(n); parts = []
    for i in range(many):
        w = unit(n + (dice.normal(size=3) * .42 if i else 0)); s = size * (1 if i == 0 else dice.uniform(.35, .8)); parts.append(crystal(V(*foot) + (dice.normal(size=3) * size * .16 if i else 0), w, s, s * dice.uniform(.17, .27), seed * 31 + i, col))
    m = parts[0]; return m.add(*parts[1:])

# ---- The moon ----
SITES = unit(V(*[[-.75, .5, -.45], [.72, .55, -.5], [-.1, -.62, -.7], [-.8, -.1, .6], [.78, -.05, .62], [.05, .95, .35]]))
def craters():
    dice = np.random.default_rng(5); out = [(unit(V(-.42, .5, -.76)), .26, 1.0), (unit(V(.5, .28, -.8)), .2, 1.0), (unit(V(-.62, -.1, -.8)), .15, 1.0), (unit(V(.1, .74, -.62)), .13, 1.0), (unit(V(.74, .6, -.3)), .14, 1.0)]
    for i in range(34): out.append((unit(dice.normal(size=3)), dice.uniform(.07, .19), 1.0))
    return out
HOLES = craters()
def outer(p):
    r = np.linalg.norm(p, axis=-1); u = p / np.maximum(r, 1e-6)[..., None]; h = 9 * noise(u, .55, 3, 3)
    for c, a, k in HOLES: d = np.linalg.norm(u - c, axis=-1) / a; h = h + a * R * k * (np.where(d < 1, .30 * (d * d - 1), 0) + .13 * np.exp(-((d - 1) / .24) ** 2))
    return r - R - h
def inside(p): return np.linalg.norm(p, axis=-1) - IN - 24 * (ridges(p, 70, 9, 2) - .5) * -1
def passage(p):
    """The hole for the way: it follows the track."""
    q = p + MID; y = np.interp(q[..., 2], track[60:260, 2], track[60:260, 1]) + 8; x = np.interp(q[..., 2], track[60:260, 2], track[60:260, 0]); return np.hypot((q[..., 0] - x) / 1.12, q[..., 1] - y) - 33 - 5 * noise(p, 26, 4, 2)
def cell(p, i, gap=5.0):
    q = p + 34 * np.stack([noise(p, 120, s, 2) for s in (1, 2, 3)], -1) + 8 * np.stack([noise(p, 34, s, 1) for s in (4, 5, 6)], -1); a = ((q - SITES[i] * R) ** 2).sum(-1); return np.max([(a - ((q - s * R) ** 2).sum(-1)) / (2 * np.linalg.norm(SITES[i] - s) * R) for j, s in enumerate(SITES) if j != i], 0) + gap
def part(m, keep, normal=None):
    """Some triangles of a mesh, with their own corners."""
    f = m.f[keep]; used, back = np.unique(f, return_inverse=True); o = Mesh(m.p[used], back.reshape(-1, 3), m.n[used])
    if normal is not None: e = 6.0; o.n = unit(np.stack([normal(o.p + V(*(e * (k == i) for k in range(3)))) - normal(o.p - V(*(e * (k == i) for k in range(3)))) for i in range(3)], -1))
    else: n = np.zeros_like(o.p); t = np.cross(o.p[o.f[:, 1]] - o.p[o.f[:, 0]], o.p[o.f[:, 2]] - o.p[o.f[:, 0]]); [np.add.at(n, o.f[:, k], t) for k in range(3)]; o.n = unit(n)
    return o
def piece(i):
    """Three meshes: the crust, the broken stone, and the inside with its crystals. And the middle of the piece."""
    def fn(p): return np.max([outer(p), -inside(p), cell(p, i), -passage(p)], 0)
    g = np.stack(np.meshgrid(*[np.arange(-340, 341, 20.0)] * 3, indexing="ij"), -1); q = g[fn(g) < 12]; low, high = q.min(0) - 24, q.max(0) + 24; m = solid(fn, low, high, 7.5, 1780); mid = (q.min(0) + q.max(0)) / 2
    c = m.p[m.f].mean(1); kind = np.stack([outer(c), -inside(c), np.maximum(cell(c, i), -passage(c))], 1).argmax(1)
    a = part(m, kind == 0, outer); u = unit(a.p); tone = noise(u, .5, 21, 3); a.c = mix(mix(0xC0A4E8, 0xFFF6FF, .6 + .75 * tone), 0xFFE0D8, .4 * step(.0, .8, noise(u, .8, 31, 2)))
    deep = np.min([np.linalg.norm(u - c, axis=-1) / r for c, r, k in HOLES], 0); a.v = .72 + .28 * step(.2, 1.0, deep); a = a.skin(120)
    b = part(m, kind == 2); r = np.linalg.norm(b.p, axis=-1); b.v = np.full(len(b.p), 1.0); b = b.flat(); b.n = part(m, kind == 2).n[part(m, kind == 2).f.reshape(-1)]; r = np.linalg.norm(b.p, axis=-1); w = unit(b.p); b.uv = np.stack([np.arctan2(w[:, 0], w[:, 1]) * 2.2, np.clip((R + 4 - r) / (R - IN + 6), .01, .985)], -1); b.c = np.ones((len(b.p), 3))
    # A triangle that goes over the seam of the angle.
    t = b.uv[b.f][..., 0]; far = np.ptp(t, axis=1) > 5; idx = b.f[far]; b.uv[idx, 0] = np.where(b.uv[idx, 0] < 0, b.uv[idx, 0] + 2 * PI * 2.2, b.uv[idx, 0]); b = weld(b)
    d = part(m, kind == 1); k = ridges(d.p, 70, 9, 2); d.c = mix(mix(0x5A34B4, 0x2CB8D0, step(.25, .6, k)), 0xD8FFFA, step(.55, .85, k)); s = d.skin(46)
    # Crystals grow on the inside, and some look out of the broken stone.
    dice = np.random.default_rng(60 + i); inner = np.flatnonzero(kind == 1); broken = np.flatnonzero((kind == 2) & (np.abs(np.linalg.norm(c, axis=-1) - IN - 28) < 26)); more = []
    for q in dice.choice(inner, min(5, len(inner)), replace=False): o = c[q]; more.append(cluster(o + unit(o) * 6, -unit(o) + .3 * dice.normal(size=3), dice.uniform(60, 104), int(q), 3))
    for q in dice.choice(broken, min(3, len(broken)), replace=False): n = np.cross(m.p[m.f[q, 1]] - m.p[m.f[q, 0]], m.p[m.f[q, 2]] - m.p[m.f[q, 0]]); more.append(cluster(c[q] - unit(n) * 4, unit(n), dice.uniform(26, 44), int(q) + 5, 3))
    x = more[0].copy().add(*more[1:]); x.uv = x.p[:, :2] / 60; s.add(weld(x))
    for w in (a, b, s): w.p = w.p - mid
    return a, b, s, mid
def leak(crusts):
    """Light that comes out of the cracks and lies on the crust beside them, as long as the moon is whole."""
    p, c, f = [], [], []
    for m, mid in crusts:
        q = m.p + mid; same, back = np.unique(np.round(q, 2), axis=0, return_inverse=True); t = back.reshape(-1)[m.f]; count = {}
        for a, b, d in t:
            for e in ((a, b, d), (b, d, a), (d, a, b)): count.setdefault(tuple(sorted(e[:2])), []).append(e)
        rim = [v[0] for v in count.values() if len(v) == 1]; away = {}
        for a, b, d in rim:
            w = np.cross(unit(same[a] + same[b]), unit(same[b] - same[a])); w = w * np.sign(w @ (same[d] - same[a]))
            for k in (a, b): away[k] = away.get(k, 0) + w
        place = {k: len(p) + 2 * i for i, k in enumerate(away)}
        for k, w in away.items(): u, w = unit(same[k]), unit(w); p += [same[k] + u * 7 - w * 5, same[k] + u * 12 + w * 46]; c += [rgb(0x70FFF0), V(0, 0, 0)]
        for a, b, d in rim: a, b = place[a], place[b]; f += [(a, b, b + 1), (a, b + 1, a + 1)]
    m = Mesh(p, f, np.tile(V(0, 1, 0), (len(p), 1))); m.c = np.array(c); weld(m).save("m10_leak")
def moon():
    mids, shown, crusts = [], [], []
    for i in range(6):
        a, b, s, mid = piece(i); mids.append(mid + MID); crusts.append((a, mid)); a.snow(.62, rough=.2, size=60); a.save(f"m10_crust{i}", SNOW, SHADE); b.save(f"m10_break{i}", SNOW, SHADE); s.save(f"m10_inner{i}", SNOW, SHADE); w = a.copy().add(b, s); w.p = w.p + mid; shown.append(w)
    leak(crusts); print("the middles:", ", ".join(f"b2d.v3({x:.1f}, {y:.1f}, {z:.1f})" for x, y, z in mids)); return shown
def heart():
    """The heart of the moon: a star of long crystals."""
    parts = []; n = 13; i = np.arange(n) + .5; z = 1 - 2 * i / n; h = PI * (1 + 5 ** .5) * i; dice = np.random.default_rng(2)
    for k, d in enumerate(np.stack([np.sqrt(1 - z * z) * np.cos(h), z, np.sqrt(1 - z * z) * np.sin(h)], -1)): long = dice.uniform(26, 44); parts.append(crystal(d * 3, d, long, long * .2, k, (0x28D8D0, 0x9CFFF4, 0xFFFFFF)))
    core = solid(lambda p: ball(p, (0, 0, 0), 15), (-17,) * 3, (17,) * 3, 3, 60).paint(0xC8FFF8); core.n = unit(core.p); m = core.flat().add(*parts); return m

def split(m, fns, outer_=None):
    """Which of the shapes each triangle belongs to."""
    c = m.p[m.f].mean(1); return np.stack([fn(c) for fn in fns], 1).argmax(1)
def agate(b, depth, turn, size=100.0):
    """Broken stone: bands that go around. depth goes from 0 at the crust to 1 at the inside."""
    n = b.n; f = b.f.reshape(-1); b = b.flat(); b.n = n[f]; b.uv = np.stack([turn(b.p) / size, np.clip(depth(b.p), .01, .985)], -1); b.c = np.ones((len(b.p), 3)); return weld(b)
def tunnel():
    """A piece with a hole of crystals. The way goes through it."""
    a, z = 1836, 1962; line = track[a // 3 - 14:z // 3 + 14]; mid = at((a + z) / 2)[:3] + V(0, 6, 0); yaw = at((a + z) / 2)[6]; d = V(np.sin(yaw), 0, np.cos(yaw)); dice = np.random.default_rng(4)
    def way_(p): k = np.abs(((p @ d)[..., None] - line[:, :3] @ d)).argmin(-1); q = line[k]; side = (p[..., 0] - q[..., 0]) * np.cos(q[..., 6]) - (p[..., 2] - q[..., 2]) * np.sin(q[..., 6]); return side, p[..., 1] - q[..., 1]
    def hole(p): x, y = way_(p); return (np.hypot(x / 27, (y - 4) / 23) - 1) * 24 - 5 * (ridges(p, 17, 6, 2) - .55)
    def crust(p): q = p - mid; l = q @ d; u = q - l[..., None] * d; r = np.sqrt((l / 96) ** 2 + ((u[..., 0] ** 2 + u[..., 2] ** 2) / 66 ** 2) + ((u[..., 1] + 4) / 60) ** 2); return (r - 1) * 62 - 11 * noise(p, 44, 8, 2) + 10 * np.exp(-((np.linalg.norm(q - V(-40, 40, -10), axis=-1) - 6) / 16) ** 2)
    def ends(p): return np.abs((p - mid) @ d + 7 * noise(p, 26, 3, 2)) - 60
    fn = lambda p: np.max([crust(p), -hole(p), ends(p)], 0); m = solid(fn, mid - V(100, 78, 100), mid + V(100, 78, 100), 3.4, 3000); kind = split(m, (crust, lambda p: -hole(p), ends)); u = part(m, kind == 0, crust); u.c = mix(0xC0A4E8, 0xFFF6FF, .6 + .7 * noise(u.p, 60, 3, 2)); u.v = .7 + .3 * step(-.8, .4, u.n[:, 1]); u.snow(.55, rough=.2, size=14); u.skin(48).save("m10_shell", SNOW, SHADE)
    def depth(p): h = hole(p); c = -crust(p); return 1 - h / np.maximum(h + c, 1)
    def turn_(p): x, y = way_(p); return np.arctan2(x, -y - 6) * 34
    agate(part(m, kind == 2), depth, turn_).save("m10_mouth", SNOW, SHADE)
    i = part(m, kind == 1); mids = i.p[i.f].mean(1); k = ridges(i.p, 17, 6, 2); i.c = mix(mix(0x5A34B4, 0x2CB8D0, step(.3, .62, k)), 0xD8FFFA, step(.55, .85, k)); i = i.skin(20); more = []
    side, up = way_(mids)
    for q in dice.choice(np.flatnonzero(up > 7), 15, replace=False): x, y = way_(mids[q]); l = at((a + z) / 2)[6]; inn = unit(-(V(np.cos(yaw), 0, -np.sin(yaw)) * x + V(0, y - 4, 0))); more.append(cluster(mids[q] - inn * 1.2, inn + .35 * dice.normal(size=3), dice.uniform(6, 11.5), int(q), 3, (0x5A2CA8, ROSE, 0xFFF0F8) if dice.random() < .4 else (DEEP, AQUA, WHITE)))
    g = more[0].copy().add(*more[1:]); i.save("m10_vault", SNOW, SHADE); weld(g).save("m10_gems")
def crater():
    """The last piece: a crater with a high rim. The finish lies in it. The ground of the game goes to its rim."""
    first = 2136 // 3; q = track[first:].copy(); n = np.arange(len(q)) + 1; rim = 4 + 51 * (1 - (5 / 6) ** n); wide_ = rim > 26; early = track[2040 // 3:2214 // 3]
    def near(p): d = np.hypot(p[..., None, 0] - q[:, 0], p[..., None, 2] - q[:, 2]); e = d - q[:, 3] - rim - 4; k = e.argmin(-1); y = np.take_along_axis(np.broadcast_to(q[:, 1], e.shape), d.argmin(-1)[..., None], -1)[..., 0]; return e.min(-1), p[..., 1] - y, e[..., wide_].min(-1)
    def fn(p):
        e, h, e2 = near(p); wave = 6 * noise(p, 40, 5, 2); low_ = step(-30, 45, (p[..., 0] - q[-1, 0]) * np.sin(q[-1, 6]) + (p[..., 2] - q[-1, 2]) * np.cos(q[-1, 6])); ridge = (np.hypot((e2 + 6 - 6 * low_) / 19, (h - 14 + 15 * low_ - wave * (1 - .6 * low_)) / (27 - 9 * low_)) - 1) * 17; deep = 26 + 74 * np.sqrt(np.clip(-e / 90, 0, 1)); body = np.max([e - 1, h + 7, -h - deep - 2.5 * wave], 0); out = smin(4, ridge, body)
        d = np.min(np.hypot(p[..., None, 0] - early[:, 0], p[..., None, 2] - early[:, 2]), -1); return np.maximum(out + 1.6 * noise(p, 17, 2, 2), np.where(h > -6, 27 - d, -99))
    low, high = V(q[:, 0].min() - 125, q[-1, 1] - 120, q[0, 2] - 40), V(q[:, 0].max() + 125, q[0, 1] + 60, q[-1, 2] + 135); m = solid(fn, low, high, 4.2, 2900); m.c = mix(0xC0A4E8, 0xFFF6FF, .6 + .7 * noise(m.p, 60, 3, 2)); m.v = .66 + .34 * step(-.8, .4, m.n[:, 1]); m.snow(.5, rough=.25, size=16); m.skin(60).save("m10_crater", SNOW, SHADE)

def small():
    dice = np.random.default_rng(1)
    for k, (seed, faces) in enumerate(((3, 130), (8, 420), (15, 420))):
        def fn(p): q = p + .35 * np.stack([noise(p, 1.1, seed + j) for j in range(3)], -1); w = ball(q, (0, 0, 0), (1.15, .85, 1)); return w + .16 * np.exp(-(np.linalg.norm(p - V(.4, .5, .6), axis=-1) / .4) ** 2) + .1 * noise(p, .5, seed, 2)
        m = solid(fn, (-1.7,) * 3, (1.7,) * 3, .09, faces); m.c = mix(0xA88CDC, 0xFFF0FF, .5 + .7 * noise(m.p, .8, seed, 2)); m.v = .55 + .45 * step(-.9, .4, m.n[:, 1])
        if k: m.snow(.78, rough=.2, size=.6)
        m.skin(2.2).save(f"m10_chunk{k}", SNOW, SHADE)
        if k: m.fewer(100).skin(2.2).save(f"m10_chunk{k}_far", SNOW, SHADE)
    for k, col in enumerate(((DEEP, AQUA, WHITE), (0x5A2CA8, ROSE, 0xFFF0F8))): g = cluster((0, -.3, 0), (0, 1, 0), 3.4, 11 + k, 6, col); weld(g).save(f"m10_gem{k}")
    # A hare of the moon with a scarf. It sits and looks to +z.
    def ear(p, x): q = p - V(x, 1.16, -.02); return ball(turned(q, -.3 * np.sign(x), 2), (0, .36, 0), (.11, .4, .06))
    fur = lambda p: smin(.05, ball(p, (0, .38, -.08), (.34, .4, .38)), ball(p, (0, .98, .08), (.31, .28, .3)), ball(p, (0, .9, .28), (.13, .1, .12)), ball(p, (.2, .16, .22), (.13, .15, .24)), ball(p, (-.2, .16, .22), (.13, .15, .24)), ball(p, (0, .3, -.5), .13), ear(p, .14), ear(p, -.14), ball(p, (.17, .6, .24), (.08, .17, .1)), ball(p, (-.17, .6, .24), (.08, .17, .1)))
    scarf = lambda p: smin(.03, ring(p, (0, .75, .02), (0, 1, .1), .2, .075), ball(p, (.16, .56, .3), (.07, .2, .05)))
    m = solid(lambda p: np.minimum(fur(p), scarf(p)), (-.7, -.1, -.75), (.7, 2.1, .7), .035, 385)
    def col(p, n):
        c = mix(0xD8C8F4, 0xFFFFFF, step(-.6, .5, n[:, 1] + n[:, 2] * .4)); front = n[:, 2] > .3; c[(p[:, 1] > 1.22) & front] = rgb(0xFF9CC0); c[scarf(p) < fur(p)] = rgb(MAIN); return c
    m.paint(col); face = [solid(lambda p: ball(p, c, r), V(*c) - r - .02, V(*c) + r + .02, r / 4, n).paint(k) for c, r, n, k in (((-.15, 1.05, .33), .062, 24, 0x281848), ((.15, 1.05, .33), .062, 24, 0x281848), ((0, .95, .41), .05, 16, 0xFF6C9C))]
    m.add(*face).light(rays=32, dark=.5).save("m10_hare"); m.fewer(110).save("m10_hare_far")
    if len(sys.argv) > 2: look(sys.argv[2], [m, m.move(turn=PI), cluster((0, -.3, 0), (0, 1, 0), 3.4, 11, 6)], 500, .5, .1)

def beam(name, near, far, wide, blades=2):
    """A band of light along z that gets dark at its end: for the tails of comets and for rays."""
    parts = []
    for k in range(blades):
        a = PI * k / blades; d = V(np.cos(a), np.sin(a), 0); rows = [(0, .25, near), (.04, 1, near), (.3, .8, mix(near, far, .5)), (.65, .5, rgb(far) * .5), (1, .12, rgb(far) * 0)]; p, c = [], []
        for z, w, col in rows:
            for q, k2 in ((-1, 0), (0, 1), (1, 0)): p.append(d * wide * w * q + V(0, 0, z)); c.append(rgb(col) * k2)
        m = sheet(p, 3); m.c = np.array(c); parts.append(m)
    m = parts[0]; m.add(*parts[1:]); m.save(name)
def ways_of_the_pieces():
    """The game moves the pieces like this. Check that none of them comes near the track, and draw the ways."""
    text = (Path(__file__).resolve().parent.parent / "src/map_10.blood").read_text(); rows = re.findall(r"Fall_10 \{ from: b2d.v3\((.*?)\), open: b2d.v3\((.*?)\), by: b2d.v3\((.*?)\), rest: b2d.v3\((.*?)\), start: ([\d.]+), end: ([\d.]+), yaw: ([-\d.]+)", text); from PIL import ImageDraw
    three = lambda t: V(*[float(x) for x in t.split(",")]); ground = track[::4]; im = Image.new("RGB", (900, 1400), 0xF4F0EA); d = ImageDraw.Draw(im); f = lambda q: (450 - q[0] * .5, 1380 - q[2] * .5)
    for q in track: x, y = f(q); d.ellipse((x - 9, y - 9, x + 9, y + 9), fill=(90, 130, 210))
    for i, r in enumerate(rows):
        a, b, c, e = [three(t) for t in r[:4]]; s0, s1, yaw = float(r[4]), float(r[5]), float(r[6]); pts = read_points(f"m10_crust{i}")[::3]; worst = (1e9, 0)
        for far in range(0, 2400, 40):
            k = step(60, 430, far); u = step(s0, s1, far); at_ = a + (b - a) * k; at_ = at_ * (1 - u) ** 2 + c * 2 * u * (1 - u) + e * u * u; t = yaw * u; q = np.stack([pts[:, 0] * np.cos(t) + pts[:, 2] * np.sin(t), pts[:, 1], pts[:, 2] * np.cos(t) - pts[:, 0] * np.sin(t)], -1) + at_
            near = np.sqrt((np.maximum(np.hypot(q[:, None, 0] - ground[None, :, 0], q[:, None, 2] - ground[None, :, 2]) - 20, 0) ** 2 + np.maximum(np.abs(q[:, None, 1] - ground[None, :, 1] + 8) - 16, 0) ** 2)); m = near.min(); worst = min(worst, (m, far)) if far > 400 else worst; x, y = f(at_); col = [(200, 60, 60), (60, 160, 60), (160, 60, 200), (200, 140, 20), (20, 160, 180), (90, 90, 90)][i]; d.ellipse((x - 4, y - 4, x + 4, y + 4), fill=col)
        print(f"piece {i}: {worst[0]:.0f} m from the track at far {worst[1]}"); d.text((x + 8, y), str(i), fill=0)
    im.save(sys.argv[2])
def read_points(name):
    b = (DATA / f"{name}.glb").read_bytes(); n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + n]); return np.frombuffer(b, "<f4", j["accessors"][0]["count"] * 3, 28 + n).reshape(-1, 3).astype(float)

if __name__ == "__main__":
    what = sys.argv[1] if len(sys.argv) > 1 else "all"
    if what in ("all", "skins"): skins()
    if what in ("all", "moon"):
        s = moon()
        if len(sys.argv) > 2: m = s[0].copy().add(*[x for x in s[1:]]); look(sys.argv[2], [m, s[1].copy().add(s[3], s[4])], 800, PI + .25, .15)
    if what in ("all", "heart"): h = heart(); weld(h).save("m10_heart")
    if what in ("all", "light"): beam("m10_tail", 0xFFFFFF, 0x3CC8FF, 1.0); beam("m10_ray", 0x9CFFF0, 0x2C9CE0, 1.0, 1)
    if what in ("all", "tunnel"): tunnel()
    if what in ("all", "crater"): crater()
    if what in ("all", "small"): small()
    if what == "ways": ways_of_the_pieces()
