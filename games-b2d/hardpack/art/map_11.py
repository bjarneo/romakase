"""Long Way Home: the harbour valley with its lighthouse, and a small piece of each other world.

The harbour has its own middle, HOME, at the sea behind the finish, because the game shows it smaller and nearer from far above. The pieces of the worlds have the numbers of the map.
    python art/map_11.py              makes all models        python art/map_11.py fjord OUT.png      makes only one part, and draws it
"""
from kit import *
import plan
from PIL import Image, ImageDraw
from scipy import ndimage as nd
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
SNOW, SHADE = 0xFFF6EC, 0xB49CD4
legs, _ = plan.read(11); track, starts = plan.line(legs)
END = track[-1]; HOME = V(-105, END[1] - 4, 2970)
WARM, ROCK, DARK, LIT = 0xE8A078, 0x7A5C74, 0x3A2848, 0xFFD070
OUT = sys.argv[2] if len(sys.argv) > 2 else None
def at(far): return track[min(int(far / 3), len(track) - 1)]
def frame(far, side=0.0, up=0.0):
    """A place beside the way, and the angle there."""
    q = at(far); return V(q[0] + np.cos(q[6]) * side, q[1] + up, q[2] - np.sin(q[6]) * side), q[6]
def beside(p):
    """For places: how far to the left of the way, how high above it, and which node is the nearest."""
    s = p.shape[:-1]; q = p.reshape(-1, 3); k = np.concatenate([np.hypot(q[i:i + 40000, None, 0] - track[None, :, 0], q[i:i + 40000, None, 2] - track[None, :, 2]).argmin(1) for i in range(0, len(q), 40000)]); t = track[k]; side = (q[:, 0] - t[:, 0]) * np.cos(t[:, 6]) - (q[:, 2] - t[:, 2]) * np.sin(t[:, 6]); return side.reshape(s), (q[:, 1] - t[:, 1]).reshape(s), k.reshape(s)
def weld(m):
    """Corners that are the same in all their numbers become one."""
    key = np.round(np.hstack([m.p * 2, m.n * .5, m.uv * 4, m.c * .5, m.s[:, None], m.v[:, None]]), 2); a, first, back = np.unique(key, axis=0, return_index=True, return_inverse=True); f = back.reshape(-1)[m.f]
    for k in ("p", "n", "c", "s", "v", "glow", "uv"): setattr(m, k, getattr(m, k)[first])
    m.f = f; return m
def join(parts): m = parts[0].copy(); return m.add(*parts[1:])
def write(name, c, q=74): Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)).save(DATA / f"skin_m11_{name}.webp", quality=q, method=6); print(name, (DATA / f"skin_m11_{name}.webp").stat().st_size // 1024, "KB")
def slab(c, half, col, turn=0.0, bend=None):
    """A box with six sides and few triangles. The top can be smaller."""
    x, y, z = half; k = 1.0 if bend is None else bend; p = np.array([(sx * x * (k if sy > 0 else 1), sy * y, sz * z * (k if sy > 0 else 1)) for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)], float); f = [(0, 1, 3), (0, 3, 2), (4, 6, 7), (4, 7, 5), (0, 4, 5), (0, 5, 1), (2, 3, 7), (2, 7, 6), (0, 2, 6), (0, 6, 4), (1, 5, 7), (1, 7, 3)]
    m = Mesh(p, f, p * 0); t = np.cross(p[m.f[:, 1]] - p[m.f[:, 0]], p[m.f[:, 2]] - p[m.f[:, 0]]); back = (t * p[m.f].mean(1)).sum(1) < 0; m.f[back] = m.f[back][:, ::-1]; m = m.flat(); m.paint(col); return m.move(c, turn=turn)

# ---- The harbour ----
def way_low(z):
    """The middle of the valley: where the way goes, and how high it is."""
    a = track[starts[14]:]; return np.interp(z, a[:, 2], a[:, 0]), np.interp(z, a[:, 2], a[:, 1])
def ground(x, z):
    """The height of the land around the harbour, in metres of the map."""
    p = np.stack([x, x * 0, z], -1); mx, my = way_low(z); d = np.abs(x - mx); sea = HOME[1]; rise = ridges(p, (460, 1, 560), 31, 3); wild = noise(p, 160, 9, 3)
    # High walls on both sides. They go around the bay as two arms, and the way out to the sea stays open.
    out = np.clip((z - HOME[2]) / 700, 0, 1.3); open_ = 210 + 330 * step(0, .5, out) - 190 * step(.55, 1.05, out); wall = step(0, 420, d - open_ - 40 * wild); far_down = 1 - .75 * step(.45, 1.25, out); h = sea - 14 + wall * (300 + 620 * rise) * far_down
    # The hill under the last part of the way. It falls steeply where the way comes from the air.
    back = step(2215, 2120, z); under = my - 16 - 60 * step(74, 40, d) * 0 - 9 * step(60, 110, d) * 0; near = my - 26 + (76 * step(105, 205, d) + 16 * wild * step(110, 200, d)) * step(2230, 2470, z); low = sea - 14; blend = step(170, 340, d); shore = step(2862, 2900, z); near = near * (1 - shore) + (sea - 22) * shore
    near = near - back * (330 + 50 * wild); border = step(0, 330, z - 1780 + 60 * wild) * step(0, 260, x + 1150) * step(0, 260, 1000 - x); h = sea - 14 + (h - sea + 14) * border; return np.maximum(near * (1 - blend) + np.maximum(h, low) * blend, h * (d > 170) + (d <= 170) * -9e3)
def cliff():
    """The skin of the walls of the valley: dark rock with cracks, and ledges with snow. It repeats every 150 m."""
    N = 512; dice = np.random.default_rng(12); soft = lambda y, x: (lambda a: a / a.std())(nd.gaussian_filter(dice.normal(size=(N, N)), (y, x), mode="wrap")); warp = soft(26, 30) * 13 + soft(8, 12) * 3.5; long = soft(46, 5) * .7 + soft(20, 2.2) * .5; Y = np.arange(N)[:, None] + warp; ledge = (Y / N * 7) % 1
    c = mix(rgb(0x5E4A70), rgb(0xC08C86), np.clip(.45 + .22 * long + .16 * soft(5, 5), 0, 1)); light = np.clip(1.08 - .5 * step(.0, .22, ledge) * (1 - step(.22, .75, ledge)), 0, 1.1); crack = step(1.25, 1.7, np.abs(soft(30, 1.6))); c = c * light[..., None] * (1 - .35 * crack[..., None])
    s = step(.80, .90, ledge + .035 * soft(3, 4)) * step(-.55, .1, soft(9, 22) + .2); c = c * (1 - s[..., None]) + mix(rgb(0xD8C0E0), rgb(0xFFF4EC), step(.82, .98, ledge))* s[..., None]; write("cliff", c, 62)
def fjord():
    cliff(); cell = 18.0; xs = np.arange(-1150, 1000, cell); zs = np.arange(1780, 3960, cell); X, Z = np.meshgrid(xs, zs, indexing="ij"); Y = ground(X, Z); p = np.stack([X, Y, Z], -1)
    for name, keep in (("l", xs >= -110), ("r", xs <= -100)):
        q = p[keep]; w = q.shape; i = np.arange(w[0] * w[1]).reshape(w[:2]); a, b, c, d = i[:-1, :-1].ravel(), i[1:, :-1].ravel(), i[1:, 1:].ravel(), i[:-1, 1:].ravel(); f = np.vstack([np.stack([a, c, b], -1), np.stack([a, d, c], -1)]); P = q.reshape(-1, 3); f = f[P[f][..., 1].max(1) > HOME[1] - 6]; used, back = np.unique(f, return_inverse=True); P, f = decimate(P[used], back.reshape(-1, 3), 1850)
        m = Mesh(P, f, P * 0); e = 9.0; m.n = unit(np.stack([ground(P[:, 0] - e, P[:, 2]) - ground(P[:, 0] + e, P[:, 2]), np.full(len(P), 2 * e), ground(P[:, 0], P[:, 2] - e) - ground(P[:, 0], P[:, 2] + e)], -1)); t = np.cross(P[f[:, 1]] - P[f[:, 0]], P[f[:, 2]] - P[f[:, 0]]); m.f[t[:, 1] < 0] = m.f[t[:, 1] < 0][:, ::-1]
        grain = noise(P, 90, 3, 3); m.v = .62 + .38 * step(-.55, .75, m.n @ unit((.3, .3, .9)) + .3 * grain); m.c = mix(0xB8A8D8, 0xFFF4EC, m.v + .2 * grain); mid = P[m.f].mean(1); mx, my = way_low(mid[:, 2]); e = 26.0; q = unit(np.stack([ground(mid[:, 0] - e, mid[:, 2]) - ground(mid[:, 0] + e, mid[:, 2]), np.full(len(mid), 2 * e), ground(mid[:, 0], mid[:, 2] - e) - ground(mid[:, 0], mid[:, 2] + e)], -1))[:, 1]; flat_ = q > np.where(np.abs(mid[:, 0] - mx) < 190, .6, .7)
        # A small island of snow or of rock becomes what is around it.
        edges = {}
        for i, t in enumerate(m.f):
            for k in range(3): edges.setdefault(tuple(sorted((t[k], t[(k + 1) % 3]))), []).append(i)
        near_ = np.array([v for v in edges.values() if len(v) == 2])
        for i in range(3): around = np.bincount(near_[:, 0], flat_[near_[:, 1]], len(m.f)) + np.bincount(near_[:, 1], flat_[near_[:, 0]], len(m.f)); flat_ = np.where(around >= 2, True, np.where(around <= 1, False, flat_)) if i < 2 else flat_
        for few in (10, 24):
            same = near_[flat_[near_[:, 0]] == flat_[near_[:, 1]]]; _, part = connected_components(coo_matrix((np.ones(len(same)), (same[:, 0], same[:, 1])), (len(m.f), len(m.f))), directed=False); size = np.bincount(part); flat_ = np.where(size[part] < few, ~flat_, flat_)
        m.p = m.p - HOME
        for kind, pick, size in (("wall", ~flat_, 330), ("snow", flat_, 90)):
            used, back = np.unique(m.f[pick], return_inverse=True); o = Mesh(m.p[used], back.reshape(-1, 3), m.n[used]); o.c, o.v = m.c[used], m.v[used]; o.s = np.full(len(used), float(kind == "snow")); o = o.skin(size); o.save(f"m11_{kind}_{name}", SNOW, 0xB8A4DC); yield o
LAMP = V(-150, 0, 430)
def lighthouse():
    """A tower on a rock in the sea, as high as a hill. It has its foot at (0, 0, 0)."""
    def cliff(p): q = p - V(0, 6, 0); r = np.hypot(q[..., 0] / 62, q[..., 2] / 52); return np.maximum((np.hypot(r, np.maximum(q[..., 1], 0) / 36) - 1) * 36 - 9 * (ridges(p, (22, 40, 22), 4, 3) - .5) + 4 * noise(p, 18, 2), -(p[..., 1] + 12))
    rock = solid(cliff, (-80, -13, -72), (80, 56, 72), 3.2, 700); rock.c = mix(0x4E3E60, 0xA87C78, .5 + .8 * noise(rock.p, 14, 3, 2)); rock.v = .6 + .4 * step(-.7, .6, rock.n[:, 1]); rock.snow(.55, rough=.25, size=12); rock = rock.skin(24)
    high = 128.0; ys = [30, 34, 60, 95, high]; rs = [19, 15.5, 13.2, 11.2, 10.2]; t = tube([(0, y, 0) for y in ys], rs, 14, 24, 14, close=False); u = t.p[:, 1]; t.paint(lambda p, n: np.where((((p[:, 1] - 34) / 16.0).astype(int) % 2 == 0)[:, None], rgb(0xFFF4E4), rgb(0xE0503C))); t.v = np.full(len(t.p), .95); t.uv *= .0; t.uv += V(.76, .02)
    parts = [t, tube([(0, high - 2, 0), (0, high + .5, 0), (0, high + 1.6, 0), (0, high + 3, 0)], [10.2, 15, 15, 13.6], 20, 6, 14).paint(0x5A3A54), tube([(0, high + 17.5, 0), (0, high + 18.5, 0), (0, high + 23, 0), (0, high + 30, 0)], [12.6, 11.5, 7, .3], 20, 8, 14).paint(0xD8482C), tube([(0, high + 29, 0), (0, high + 38, 0)], [.9, .4], 6, 2, 14).paint(0x5A3A54)]
    for i in range(10): a = i * PI / 5; parts.append(tube([(np.cos(a) * 10.4, high + 2, np.sin(a) * 10.4), (np.cos(a) * 10.4, high + 18, np.sin(a) * 10.4)], [.55, .55], 4, 1, 14).paint(0x5A3A54)); parts.append(tube([(np.cos(a) * 14.4, high + 1, np.sin(a) * 14.4), (np.cos(a) * 14.4, high + 5.2, np.sin(a) * 14.4)], [.3, .3], 3, 1, 14).paint(0x5A3A54))
    parts.append(tube([(np.cos(a) * 14.4, high + 5.2, np.sin(a) * 14.4) for a in np.linspace(0, 2 * PI, 21)], [.35] * 21, 3, 20, 14, close=False).paint(0x5A3A54))
    # The house of the keeper.
    a, b = house(12, 9, 8, 6.5, 0xE8B070, 3); a, b = a.move((24, 36, -10), 1.5, 2.4), b.move((24, 36, -10), 1.5, 2.4)
    for m in parts[1:] + [a]: m.uv = m.uv * 0 + V(.76, .02)
    w = join(parts + [a]); w.s = np.maximum(w.s, step(.75, .95, w.n[:, 1]) * .9); rock.save("m11_isle", SNOW, SHADE); weld(w).save("m11_tower", SNOW, SHADE)
    glass = tube([(0, high + 3, 0), (0, high + 18, 0)], [9.6, 9.6], 14, 1, 14).paint(0xFFE8B0); g = [glass, b]
    for k in range(7): a = k * .9; y = 44 + k * 11.5; r = np.interp(y, ys, rs) + .15; g.append(slab((np.sin(a + 2.6) * r, y, np.cos(a + 2.6) * r), (1.1, 1.9, .4), LIT, a + 2.6))
    weld(join(g)).save("m11_lens"); return [rock.copy().add(w)]
def pane(c, u, high, out, col):
    """One flat window: its middle, half of its width as a way, half of its height, and where it looks."""
    c, u, up = V(*c), V(*u), V(0, high, 0); p = np.array([c - u - up, c + u - up, c + u + up, c - u + up]); f = [(0, 1, 2), (0, 2, 3)] if np.cross(2 * u, 2 * up) @ V(*out) > 0 else [(0, 2, 1), (0, 3, 2)]; m = Mesh(p, f, np.tile(V(*out).astype(float), (4, 1))); return m.paint(col)
def house(wide, long, high, rise, wall, windows=3, chimney=True, snow=True, frames=True):
    """A house of wood with thick snow on its roof, and its windows as a second mesh. Its front looks to +z."""
    x, z = wide / 2, long / 2; dark = mix(wall, 0x2A1C3C, .45); parts, g = [], []; body = slab((0, high / 2 - 2.2, 0), (x, high / 2 + 2.2, z), wall); body.v = .72 + .28 * step(-.6, high, body.p[:, 1]); parts.append(body)
    for s in (-1, 1): f = [(0, 1, 2)] if s > 0 else [(0, 2, 1)]; t = Mesh([(-x, high, s * z), (x, high, s * z), (0, high + rise, s * z)], f, [(0, 0, s)] * 3); t.paint(wall); parts.append(t)
    # Two sides of the roof, each a thick slab of snow.
    e, o = x + .9, .9 * rise / x
    for s in (-1, 1):
        a = [(0, high + rise + .1, 0), (s * e, high - o + .1, 0)]; up = unit(V(s * rise, x, 0)); n0 = len(parts)
        for lift0, lift1, col, more, sn in ((0, .35, dark, 0, 0), (.35, .35 + (.9 if snow else .1), 0xFFFFFF if snow else dark, .15, 1 if snow else 0)):
            rows = []
            for zz in (-z - .9 - more, z + .9 + more): rows += [V(0, 0, zz) + V(*a[0]) + V(0, lift0 * 1.2, 0), V(0, 0, zz) + V(*a[1]) + up * lift0 + V(s * more, 0, 0), V(0, 0, zz) + V(*a[1]) + up * lift1 + V(s * more, 0, 0), V(0, 0, zz) + V(*a[0]) + V(0, lift1 * 1.2, 0)]
            p = np.array(rows); f = [(0, 1, 5), (0, 5, 4), (1, 2, 6), (1, 6, 5), (3, 7, 6), (3, 6, 2), (0, 3, 2), (0, 2, 1), (4, 5, 6), (4, 6, 7)]; m = Mesh(p, f, p * 0); mid = p.mean(0); t = np.cross(p[m.f[:, 1]] - p[m.f[:, 0]], p[m.f[:, 2]] - p[m.f[:, 0]]); back = (t * (p[m.f].mean(1) - mid)).sum(1) < 0; m.f[back] = m.f[back][:, ::-1]; m = m.flat(); m.paint(col); m.s[:] = sn; m.v = np.where(m.n[:, 1] > .3, 1.0, .72); parts.append(m)
    if chimney: parts.append(slab((x * .45, high + rise * .95, -z * .4), (.55, 1.5, .55), 0x8A4A48)); parts.append(slab((x * .45, high + rise * .95 + 1.65, -z * .4), (.7, .25, .7), 0xFFFFFF)); parts[-1].s[:] = 1
    # Windows in rows, with light frames, and a door in the front. Nobody sees the back.
    for s in (-1, 1):
        for row in range(max(1, int(high // 3.2))):
            y = 1.9 + 3.1 * row
            for i in range(windows if s > 0 else 0):
                q = (i + .5) / windows * 2 - 1
                if s > 0 and row == 0 and i == windows // 2: parts.append(slab((q * x * .8, 1.0, z + .02), (.75, 1.3, .12), 0x6A2C30)); continue
                g.append(pane((q * x * .8, y, s * (z + .16)), (.62, 0, 0), .85, (0, 0, s), LIT)); parts += [pane((q * x * .8, y, s * (z + .07)), (.86, 0, 0), 1.1, (0, 0, s), 0xFFF0DC)] * frames
            for i in range(2): q = (i + .5) - 1; g.append(pane((s * (x + .16), y, q * z), (0, 0, .62), .85, (s, 0, 0), LIT)); parts += [pane((s * (x + .07), y, q * z), (0, 0, .86), 1.1, (s, 0, 0), 0xFFF0DC)] * frames
    g.append(pane((0, high + rise * .35, z + .16), (.55, 0, 0), .6, (0, 0, 1), LIT)); return join(parts), join(g)
def town():
    """Houses on both shores of the bay, and all of their windows. They look to the water."""
    dice = np.random.default_rng(6); walls, panes, spots = [], [], []
    for i in range(4000):
        z = dice.uniform(2700, 3520); mx, my = way_low(z); side = dice.choice((-1, 1)); x = mx + side * dice.uniform(175, 520); y = ground(np.array([x]), np.array([z]))[0]; up = y - HOME[1]
        if up < 3 or up > 105 or (z > 3300 and up > 40) or any(np.hypot(x - a, z - b) < 27 for a, b in spots): continue
        spots.append((x, z)); w, l, h, r = dice.uniform(12, 18), dice.uniform(12, 16), dice.uniform(10, 17), dice.uniform(7, 11); a = -side * PI / 2 + dice.uniform(-.4, .4); col = [0xC8503C, 0xE0A048, 0xF0DCC0, 0x5C7A9C, 0xA84C58, 0x7C9A78][dice.integers(6)]
        m = slab((0, h / 2 - 6, 0), (w / 2, h / 2 + 6, l / 2), col); m.f = m.f[np.abs(m.n[m.f[:, 0], 1]) < .5]; q = (w / 2 + 1.2, l / 2 + 1.2); p = V(*[[-q[0], h - .8, -q[1]], [-q[0], h - .8, q[1]], [q[0], h - .8, q[1]], [q[0], h - .8, -q[1]], [0, h + r, -q[1] * .85], [0, h + r, q[1] * .85]]); f = [(0, 1, 5), (0, 5, 4), (2, 3, 4), (2, 4, 5), (1, 2, 5), (3, 0, 4)]; t = Mesh(p, f, p * 0).flat(); t.paint(0xFFFFFF); t.s[:] = 1; t.v = np.where(t.n[:, 1] > .2, 1, .7); m = weld(m).add(weld(t)); used, back = np.unique(m.f, return_inverse=True)
        for k in ("p", "n", "c", "s", "v", "glow", "uv"): setattr(m, k, getattr(m, k)[used])
        m.f = back.reshape(-1, 3); o = V(x, y, z) - HOME; walls.append(m.move(o, turn=a)); g = []
        for row in range(int(h // 6)):
            for k in (-.56, 0, .56):
                if dice.random() < .8: g.append(pane((k * w * .5, 3.2 + row * 5.2, l / 2 + .25), (1.35, 0, 0), 1.75, (0, 0, 1), [LIT, 0xFFB050, 0xFFE8A0][dice.integers(3)]))
            if dice.random() < .7: g.append(pane((-side * (w / 2 + .25), 3.2 + row * 5.2, dice.uniform(-.25, .25) * l), (0, 0, 1.35), 1.75, (-side, 0, 0), LIT))
        # The side that looks up the way, to the rider.
        if g: panes.append(join(g).move(o, turn=a))
        if len(walls) >= 56: break
    print(len(walls), "houses"); a, b = join(walls), join(panes); a.uv = a.uv * 0 + V(.76, .02); a.save("m11_town", SNOW, SHADE); b.save("m11_glow"); return a, b
def done(walls): return [(w[1], w[2]) for w in walls]

def sea():
    """The water of the bay: dark blue, and warm where the sun lies on it. The game puts its middle at HOME."""
    rows, col = [], []; rs = [0, 60, 130, 210, 300, 400, 520, 660, 820, 1000, 1250, 1560]
    for r in rs:
        for a in np.linspace(0, 2 * PI, 33): rows.append((np.sin(a) * r, 0, np.cos(a) * r - 60)); w = np.exp(-((a + PI) % (2 * PI) - PI - .13) ** 2 / .06) * step(60, 400, r); f = step(150, 1300, r); col.append(mix(mix(0x4C5C9C, 0xA8788C, f), 0xFFC880, .85 * w))
    m = sheet(rows, 33); m.c = np.array(col); m.n[:] = (0, 1, 0); t = np.cross(m.p[m.f[:, 1]] - m.p[m.f[:, 0]], m.p[m.f[:, 2]] - m.p[m.f[:, 0]]); m.f = m.f[np.abs(t[:, 1]) > 1e-6]; t = t[np.abs(t[:, 1]) > 1e-6]; m.f[t[:, 1] < 0] = m.f[t[:, 1] < 0][:, ::-1]; m.uv = m.p[:, [0, 2]] / V(70, 34); m.save("m11_sea", SNOW, SHADE)
    N = 512; dice = np.random.default_rng(3); h = 0
    for q, k in ((1, 1), (2, .6), (4, .35)): a = nd.gaussian_filter(dice.normal(size=(N, N)), (9 / q, 34 / q), mode="wrap"); h = h + a / a.std() * k
    g = np.roll(h, -1, 0) - np.roll(h, 1, 0); l = .74 + np.clip(g / g.std() * .1, -.26, .26) + .26 * np.clip((h - 1.6) / .8, 0, 1) ** 2; write("sea", l[..., None] * V(.97, 1, 1), 66)
def beam(name, near, far, blades=2):
    """A band of light along z that gets dark at its end."""
    parts = []
    for k in range(blades):
        a = PI * k / blades; d = V(np.cos(a), np.sin(a), 0); p, c = [], []
        for z, w, col in [(0, .16, near), (.08, .3, near), (.35, .55, mix(near, far, .5)), (.7, .85, rgb(far) * .45), (1, 1, rgb(far) * 0)]:
            for q, k2 in ((-1, 0), (0, 1), (1, 0)): p.append(d * w * q + V(0, 0, z)); c.append(rgb(col) * k2)
        m = sheet(p, 3); m.c = np.array(c); parts.append(m)
    join(parts).save(name)

# ---- A piece of each world ----
def branch():
    """Side branches of the great tree. They rise from below the way, and golden leaves hang on them."""
    parts = []; spots = []
    for k, (far, side, out, high) in enumerate(((104, 1, 44, 30), (150, -1, 34, 34), (200, 1, 62, 36), (246, -1, 42, 24), (292, 1, 38, 32), (384, -1, 36, 26))):
        a, _ = frame(far, side * 3, -9); b, _ = frame(far + 12, side * (out * .8), -4); c, _ = frame(far + 26, side * out, high * .6); d, yaw = frame(far + 38, side * out * .62, high); parts.append(tube([a, b, c, d], [5.4, 3.8, 2.6, 1.1], 7, 10, 12, lambda p, a, t: .7 * noise(p, 5, 3, 2))); spots.append((far + 38, side * out * .62, high)); e, _ = frame(far + 20, side * (out + 13), high * .55); parts.append(tube([c * .6 + b * .4, (c + e) / 2 + V(0, 2, 0), e], [2.0, 1.4, .7], 7, 6, 12)); spots.append((far + 20, side * (out + 13), high * .55))
    m = join(parts); m.paint(lambda p, n: mix(0x7A4A34, 0xC88A58, .5 + .6 * noise(p, (9, 24, 9), 3, 3))); m.snow(.35, rough=.3, size=7); m.v = .6 + .4 * step(-.7, .5, m.n[:, 1]); m.save("m11_branch", SNOW, SHADE); print("leaves:", ", ".join(f"({a:.1f}, {b:.1f}, {c:.1f})" for a, b, c in spots))
def leaves():
    """A cluster of golden leaves."""
    dice = np.random.default_rng(4); c = [(V(np.cos(a) * r, h, np.sin(a) * r), z) for a, r, h, z in [(0, 0, 1.2, 5.2)] + [(i * 1.05 + .3, 6.2, dice.uniform(-1.6, .8), dice.uniform(3.2, 4.6)) for i in range(6)]]; f = lambda p: smin(1.0, *[ball(p, o, (r, r * .74, r)) for o, r in c]) + 1.5 * noise(p, 3.4, 5, 2)
    m = solid(f, (-12, -6, -12), (12, 8, 12), .8, 260); m.paint(lambda p, n: mix(mix(0xF0506C, 0xFFA048, step(-.8, .3, n[:, 1] + .3 * noise(p, 3, 2))), 0xFFF090, step(.2, 1.0, n[:, 1] + .3 * noise(p, 4, 7)))); m.v = .72 + .28 * step(-.8, .4, m.n[:, 1]); low = m.fewer(70); m.skin(7).save("m11_leaves", SNOW, SHADE); low.skin(7).save("m11_leaves_far", SNOW, SHADE)
def lanterns():
    """Paper lanterns, a post with an arm, and a balloon that carries the way."""
    ys = np.linspace(-1, 1, 7); rows = []
    for y in ys:
        for a in np.linspace(0, 2 * PI, 11): r = .72 * np.sqrt(max(0, 1 - (y * .93) ** 2)) + .06; rows.append((np.cos(a) * r, y * .78, np.sin(a) * r))
    m = sheet(rows, 11); out = (m.p * m.n).sum(1) < 0; m.n[out] *= -1; t = np.cross(m.p[m.f[:, 1]] - m.p[m.f[:, 0]], m.p[m.f[:, 2]] - m.p[m.f[:, 0]]); bad = (t * m.p[m.f].mean(1)).sum(1) < 0; m.f[bad] = m.f[bad][:, ::-1]; k = m.p[:, 1] / .78; m.c = mix(0xFFFFFF, 0xC88870, np.abs(k) ** 3 * .8); caps = [slab((0, s * .82, 0), (.26, .1, .26), 0x6A3030) for s in (-1, 1)]; m.add(*caps); m.add(tube([(0, -.9, 0), (0, -1.5, 0)], [.05, .11], 4, 1).paint(0xC86048)); weld(m).save("m11_lantern"); rows = []
    for y in (-1, -.45, .45, 1): rows += [(np.cos(a) * r, y * .82, np.sin(a) * r) for a in np.linspace(0, 2 * PI, 7) for r in [.72 * np.sqrt(max(0, 1 - (y * .93) ** 2)) + .06]]
    o = sheet(rows, 7); o.n[(o.p * o.n).sum(1) < 0] *= -1; t = np.cross(o.p[o.f[:, 1]] - o.p[o.f[:, 0]], o.p[o.f[:, 2]] - o.p[o.f[:, 0]]); bad = (t * o.p[o.f].mean(1)).sum(1) < 0; o.f[bad] = o.f[bad][:, ::-1]; o.c = mix(0xFFFFFF, 0xA06458, np.abs(o.p[:, 1] / .82) ** 3); o.save("m11_lantern_far")
    p = tube([(0, -3, 0), (0, 6, 0), (0, 10.2, 0)], [.42, .34, .26], 7, 4).paint(0x8A4034); p.add(slab((0, 10.3, 0), (.6, .22, .6), 0x5A2830), slab((0, 1.0, 0), (.6, .8, .6), 0x5A2830), tube([(-1.6, 9.3, 0), (0, 9.8, 0), (1.6, 9.3, 0)], [.14, .2, .14], 5, 4).paint(0x5A2830), slab((0, 10.7, 0), (.8, .2, .8), 0xFFFFFF)); p.s[-24:] = 1; weld(p).save("m11_post")
    prof = [(-15, 2.6), (-12, 4.6), (-6, 9.0), (0, 12.0), (6, 12.6), (11, 9.6), (14, 5.4), (15.6, 0.02)]; n = 24; rows = [(np.cos(a) * r * (1 + .018 * np.cos(a * 12)), y, np.sin(a) * r * (1 + .018 * np.cos(a * 12))) for y, r in prof for a in np.linspace(0, 2 * PI, n + 1)]; b = sheet(rows, n + 1); c0 = b.p.copy(); c0[:, 1] = 0; t = np.cross(b.p[b.f[:, 1]] - b.p[b.f[:, 0]], b.p[b.f[:, 2]] - b.p[b.f[:, 0]]); bad = (t * b.p[b.f].mean(1)).sum(1) < 0; b.f[bad] = b.f[bad][:, ::-1]; b.n = unit(b.p * V(1, .9, 1)); gore = (np.arange(len(b.p)) % (n + 1)) // 2 % 3; b.c = np.where((gore == 0)[:, None], rgb(0xF0584A), np.where((gore == 1)[:, None], rgb(0xFFD890), rgb(0xF09A4C))); b.v = .62 + .38 * step(-14, 6, b.p[:, 1]); b = b.flat(); b.n = unit(b.p * V(1, .9, 1))
    # Each stripe has its own colour, without a soft edge.
    g = (np.arctan2(b.p[b.f][..., 2].mean(1), b.p[b.f][..., 0].mean(1)) / (2 * PI) * 12).astype(int) % 3; b.c[b.f.reshape(-1)] = np.stack([rgb(0xF0584A), rgb(0xFFD890), rgb(0x7A62B8)])[np.repeat(g, 3)]; b.s = step(.8, .95, b.n[:, 1]) * .9; basket = [slab((0, -22, 0), (2.6, 1.6, 2.6), 0x9A6034, bend=1.12), slab((0, -20.2, 0), (3.1, .25, 3.1), 0x5A3424)] + [tube([(x, -20, z), (x * 1.1, -15, z * 1.1)], [.1, .1], 4, 1).paint(0x5A3424) for x in (-2.6, 2.6) for z in (-2.6, 2.6)]; b.add(*basket); weld(b).save("m11_balloon")
def ribs():
    """The ribs of a sea giant. The pipe goes through them."""
    parts = []
    for k in range(8):
        far = 776 + k * 25; big = 1 - .035 * abs(k - 3) ** 1.5
        for s in (-1, 1):
            pts = [frame(far + dz, s * x * big, y * big)[0] for x, y, dz in ((7, -21, 0), (22, -14, 1), (30.5, 2, 2), (28, 20, 4), (17, 32, 7), (3.2, 36.5, 10))]; parts.append(tube(pts, [2.6, 3.9, 3.5, 3.0, 2.3, 1.7], 6, 7, 13, lambda p, a, t: .22 * noise(p, 3, 5, 2)))
        a, yaw = frame(far + 10, 0, 37.4 * big); parts.append(solid(lambda p: smin(.5, ball(p, (0, 0, 0), (3.0, 2.3, 4.2)), limb(p, (0, .5, 0), (0, 6.0, -2.6), 1.3, .5)), (-4, -3, -5), (4, 7.4, 5), .7, 90).move(a, turn=yaw))
    m = join(parts); m.paint(lambda p, n: mix(mix(0x58A8E0, 0xC8F4FF, .55 + .6 * noise(p, (5, 12, 5), 3, 2)), 0xF0C8F0, .5 * step(.2, -.8, n[:, 1]))); m.snow(.5, rough=.2, size=5); m.v = .62 + .38 * step(-.7, .5, m.n[:, 1]); m.save("m11_ribs", SNOW, SHADE)
def hand():
    """An open hand of stone that catches the riders. The way goes over its palm, and out between its fingers."""
    o, yaw = frame(1128, 0, 0); slope = .5
    def fn(p):
        q = np.stack([p[..., 0], p[..., 1] + slope * p[..., 2], p[..., 2]], -1); parts = [box(q, (0, -15, 0), (43, 10, 40), 9)]
        for x, long, lean, r in ((-49, .84, -13, 7.2), (-27.5, 1.06, -4, 8.0), (27.5, 1.1, 4, 8.2), (49, .97, 12, 7.6)): parts.append(path(q, [(x * .94, -15, 24), (x + lean * .2, -2, 45), (x + lean * .55, 24 * long, 53), (x + lean * .9, 47 * long, 49), (x + lean, 63 * long, 37)], [r * 1.1, r * 1.12, r, r * 1.02, r * .74], 1.2))
        parts.append(path(q, [(34, -16, -30), (57, -9, -27), (71, 6, -17), (74, 24, -8)], [10, 10, 9, 6.4], 1.5)); parts.append(path(q, [(0, -22, -6), (4, -56, -8), (2, -112, -4)], [27, 21, 27], 3)); d = smin(2.4, *parts)
        # Lines where the fingers bend.
        for y in (22, 44): d = d + 1.3 * step(1.6, 0, np.abs(q[..., 1] - y - .08 * np.abs(q[..., 0]))) * step(38, 44, q[..., 2])
        return np.maximum(d + .5 * noise(p, 5, 3, 2), -np.maximum(np.abs(q[..., 0]) - 19.4, np.maximum(-q[..., 1] - 1.4, q[..., 1] - 30)))
    m = solid(fn, (-76, -114, -58), (92, 74, 66), 1.9, 1500); m.paint(lambda p, n: mix(mix(0x9A6A74, 0xF4C09C, .55 + .5 * noise(p, 11, 5, 3)), 0x8A8070, .25 * step(.3, .8, noise(p, 15, 9, 2)))); m.snow(.6, rough=.2, size=6); m.v = (.66 + .34 * step(-.7, .5, m.n[:, 1])) * (.55 + .45 * step(-100, -30, m.p[:, 1])); m = m.move(o, turn=yaw).skin(34); m.save("m11_hand", SNOW, SHADE); return m
def shrooms():
    for k, (high, wide, bend, col, faces) in enumerate(((30, 13, 3.4, 0xF0507C, 270), (17, 9.5, -2.0, 0x8C5CE8, 230))):
        def stem(p): return path(p, [(0, -4, 0), (bend * .5, high * .35, 0), (bend, high * .7, 0), (bend * .9, high, 0)], [2.7, 1.9, 1.7, 2.2])
        c = V(bend * .9, high, 0); cap = lambda p: np.maximum(ball(p, c, (wide, wide * .74, wide)), -ball(p, c - V(0, wide * .34, 0), (wide * .93, wide * .5, wide * .93))); edge = lambda p: np.maximum(cap(p), c[1] - 1.6 - p[..., 1]); m = solid(lambda p: np.minimum(stem(p), edge(p)), (-wide - 4, -4.5, -wide - 1), (wide + 4, high + wide, wide + 1), .62, faces)
        def tone(p, n):
            top = step(-.1, .35, n[:, 1]) * (edge(p) < stem(p)); under = (edge(p) < stem(p)) * (1 - top); c1 = mix(rgb(col) * .8, mix(col, 0xFFD0C0, .35), step(high, high + wide * .8, p[:, 1])); out = np.where(top[:, None] > .5, c1, mix(0x58E8DC, 0xD8FFF0, .5 + .5 * np.sin(np.arctan2(p[:, 2], p[:, 0] - c[0]) * 26))); return np.where((edge(p) >= stem(p))[:, None], mix(0x7C68C0, 0xE8D8F8, step(0, high, p[:, 1])), out)
        m.paint(tone); low = m.fewer(85); spots = []
        for i in range(13):
            a, b = i * 2.4, .16 + 1.15 * ((i * .618) % 1); o = V(np.cos(a) * np.cos(b), .74 * np.sin(b), np.sin(a) * np.cos(b)) * wide; nn = unit(o * V(1, 1 / .74 ** 2, 1)); e1 = unit(np.cross(nn, (0, 0, 1) if abs(nn[2]) < .9 else (1, 0, 0))); e2 = np.cross(nn, e1); r = wide * (.1 + .09 * ((i * .37) % 1)); t = np.arange(7) * 2 * PI / 7; rim = c + o + nn * wide * .012 + (e1 * np.cos(t)[:, None] + e2 * np.sin(t)[:, None]) * r * (1 + .12 * np.sin(t * 2 + i))[:, None]; pp = np.vstack([[c + o + nn * wide * .035], rim]); f = np.array([(0, k + 1, (k + 1) % 7 + 1) for k in range(7)]); f = f if np.cross(pp[1] - pp[0], pp[2] - pp[0]) @ nn > 0 else f[:, ::-1]; spots.append(Mesh(pp, f, np.tile(nn, (8, 1))).paint(0xFFF0D0))
        low.add(*spots[::2]); low.v = np.full(len(low.p), 1.0); m.add(*spots); m.v = np.full(len(m.p), 1.0); m.save(f"m11_shroom{k}"); low.save(f"m11_shroom{k}_far")
def wave():
    """The last wave of a frozen sea. It hangs over the left side of the way."""
    rows, col, sn = [], [], []; fars = np.arange(1462, 1716, 6.0); prof = [(23.5, 5.0), (27, 12), (28.5, 20), (26.5, 28), (21, 34), (13, 37), (6, 36), (1.5, 32.5), (-.6, 28.5)]
    for i, f in enumerate(fars):
        k = np.sin((i + .5) / len(fars) * PI) ** .5; q = at(f); lean = 0
        for j, (x, y) in enumerate(prof):
            u = j / (len(prof) - 1); w = noise(V(f, y, 3.0)[None], 23, 4, 3)[0]; x2 = 23.5 + (x - 23.5) * (.35 + .65 * k) + 1.6 * w * u; y2 = 5 + (y - 5) * (.45 + .55 * k) + 2.4 * w * u
            if j == len(prof) - 1: y2 -= 2.6 * abs(np.sin(i * 1.9)) + 1.5 * (i % 2); x2 -= 1.2 * (i % 3)
            rows.append(frame(f, x2, y2)[0]); s = step(.72, 1.0, u + .12 * w); col.append(mix(mix(0x2C78B8, 0x7CE0E8, step(0, .75, u)), 0xFFFFFF, s)); sn.append(0)
    m = sheet(rows, len(prof)); m.c = np.array(col); inn = V(*[frame(f, 0, 14)[0] for f in fars]).repeat(len(prof), 0) if False else np.repeat(np.array([frame(f, 0, 14)[0] for f in fars]), len(prof), 0); m.n[((inn - m.p) * m.n).sum(1) < 0] *= -1; l = np.repeat(np.arange(len(fars)) * 6.0, len(prof)); u = np.tile(np.concatenate([[0], np.cumsum(np.hypot(*np.diff(np.array(prof), axis=0).T))]), len(fars)); m.uv = np.stack([u / 22, l / 22], -1); m.save("m11_wave", SNOW, SHADE)
def gear(teeth, r, inner, thick, spokes):
    """A wheel with teeth that turns around z."""
    n = teeth * 4; ang = np.arange(n) / n * 2 * PI; rad = np.array([r, r, r * 1.13, r * 1.13] * teeth); shift = np.array([.08, -.08, .12, -.12] * teeth) * 2 * PI / teeth; ang = ang + shift; P, F, C = [], [], []
    def ring_(rs, z): return np.stack([np.cos(ang) * rs, np.sin(ang) * rs, np.full(n, z)], -1)
    loops = [(ring_(np.full(n, inner), -thick), 0x9A5C34), (ring_(rad, -thick), 0xE8A050), (ring_(rad, thick), 0xFFC878), (ring_(np.full(n, inner), thick), 0xC07C40)]; parts = []
    for i in range(4):
        a, b = loops[i], loops[(i + 1) % 4]; p = np.vstack([a[0], b[0]]); k = np.arange(n); j = (k + 1) % n; f = np.vstack([np.stack([k, j, n + j], -1), np.stack([k, n + j, n + k], -1)]); m = Mesh(p, f, p * 0); t = np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]]); c = p[f].mean(1); w = [V(0, 0, -1), None, V(0, 0, 1), None][i]; way_ = np.tile(w, (len(f), 1)) if w is not None else unit(c * V(1, 1, 0)) * (1 if i == 1 else -1); bad = (t * way_).sum(1) < 0; m.f[bad] = m.f[bad][:, ::-1]; m = m.flat(); m.c = np.where((np.arange(len(m.p)) % 1 == 0)[:, None], mix(a[1], b[1], .5), 0); parts.append(m)
    for i in range(spokes): a = i * 2 * PI / spokes; parts.append(tube([(np.cos(a) * r * .1, np.sin(a) * r * .1, 0), (np.cos(a) * inner * 1.02, np.sin(a) * inner * 1.02, 0)], [r * .1, r * .07], 6, 1).paint(0xC07C40))
    if spokes: parts.append(tube([(0, 0, -thick * 1.7), (0, 0, thick * 1.7)], [r * .2, r * .2], 12, 1).paint(0xFFC878))
    m = join(parts); q = m.p[m.f]; a = np.arctan2(q[..., 1], q[..., 0]); a = a[:, :1] + (a - a[:, :1] + PI) % (2 * PI) - PI; o = m.flat(); o.c, o.n = m.c[m.f.reshape(-1)], m.n[m.f.reshape(-1)]; r_ = np.linalg.norm(q[..., :2], axis=-1); flat_ = np.abs(o.n[:, 2]) > .5; o.uv = np.stack([a.reshape(-1) * max(1, round(teeth / 3)) / (2 * PI) * 3 / 3, np.where(flat_, (r_.reshape(-1) - inner) / (r * 1.13 - inner), q[..., 2].reshape(-1) / (thick * 6)) * .667], -1); return o
def gears(): weld(gear(16, 33, 25.5, 2.6, 0)).save("m11_ring", SNOW, SHADE); weld(gear(11, 15, 11.6, 1.7, 5)).save("m11_wheel", SNOW, SHADE)
def carpet(o, half, along, out):
    """A flat piece of red cloth: the middle of its first edge, half of that edge, and its way."""
    p = np.array([o - half, o + half, o + half + along, o - half + along]); out = unit(np.asarray(out, float)); f = [(0, 1, 2), (0, 2, 3)] if np.cross(half, along) @ out > 0 else [(0, 2, 1), (0, 3, 2)]; return Mesh(p, f, np.tile(out, (4, 1))).paint(0xD04858)
def hotel():
    """A flight of stairs, a door and a lamp of the house that floats."""
    parts = []
    for i in range(15): a = i * .2; r = 8.0; parts.append(slab((np.cos(a) * r, i * .85, np.sin(a) * r), (2.6, .42, 1.05), 0xF0D8C8, -a)); q = V(np.cos(a), 0, np.sin(a)); e = V(-q[2], 0, q[0]) * 1.08; o = q * r + V(0, i * .85, 0); parts += [carpet(o + V(0, .46, 0) - e, q * 1.6, e * 2, (0, 1, 0)), carpet(o - e * 1.01 + V(0, -.42, 0), q * 1.6, V(0, .88, 0), -e)]
    for rr in (5.7, 10.3): parts.append(tube([(np.cos(i * .2) * rr, i * .85 + 3.0, np.sin(i * .2) * rr) for i in range(15)], [.2] * 15, 5, 14).paint(0xE0A850)); [parts.append(tube([(np.cos(i * .2) * rr, i * .85, np.sin(i * .2) * rr), (np.cos(i * .2) * rr, i * .85 + 3, np.sin(i * .2) * rr)], [.1, .1], 4, 1).paint(0xE0A850)) for i in range(0, 15, 3)]
    weld(join(parts)).save("m11_stair")
    d = [slab((0, 3.4, 0), (2.3, 3.4, .35), 0x7A3040), slab((0, 7.1, 0), (2.9, .5, .7), 0xE0A850), slab((-2.6, 3.4, 0), (.35, 3.6, .6), 0xE0A850), slab((2.6, 3.4, 0), (.35, 3.6, .6), 0xE0A850), slab((0, -.4, .4), (3.4, .4, 1.8), 0xF0D8C8), slab((1.6, 3.2, .45), (.2, .2, .2), 0xFFE8A0)] + [slab((x, y, .38), (.8, 1.2, .08), 0xFFD078) for x in (-1.05, 1.05) for y in (1.8, 5.0)]; weld(join(d)).save("m11_door")
    l = [tube([(0, 5, 0), (0, .4, 0), (0, -.8, 0)], [.12, .16, .5], 6, 4).paint(0xE0A850)]
    for h, r, n in ((.2, 3.4, 10), (1.9, 2.0, 6)):
        l.append(tube([(np.cos(a) * r, h, np.sin(a) * r) for a in np.linspace(0, 2 * PI, n + 1)], [.13] * (n + 1), 4, n, close=False).paint(0xE0A850))
        for i in range(n): a = i * 2 * PI / n; l.append(tube([(np.cos(a) * r, h, np.sin(a) * r), (np.cos(a) * r, h + .55, np.sin(a) * r), (np.cos(a) * r, h + 1.15, np.sin(a) * r)], [.2, .24, .02], 5, 2).paint(0xFFF0B0)); l.append(tube([(np.cos(a) * r, h, np.sin(a) * r), (np.cos(a) * r, h - .7, np.sin(a) * r)], [.17, .02], 4, 1).paint(0xD8F4FF))
    weld(join(l)).save("m11_lustre")
def dragon():
    """A dragon that flies far away. Its two wings are their own mesh, so that they can beat."""
    t = np.linspace(0, 1, 15); body = tube([(0, 2.4 * np.sin(k * 7) * (.3 + k), 34 - k * 78) for k in t], [.9, 1.5, 2.6, 3.4, 3.9, 4.0, 3.7, 3.2, 2.7, 2.2, 1.7, 1.3, .9, .55, .15], 9, 30, 7); y0 = 0; head = solid(lambda p: smin(.5, ball(p, (0, 0, 0), (1.9, 1.7, 2.6)), limb(p, (0, -.3, 1.6), (0, -.7, 5.2), 1.3, .7), limb(p, (.9, 1.0, -1), (1.7, 2.6, -5), .5, .1), limb(p, (-.9, 1.0, -1), (-1.7, 2.6, -5), .5, .1)), (-3, -2.6, -6), (3, 3.6, 6.4), .45, 260).move((0, .4, 36)); spikes = [Mesh([(0, 3.2 * r, z - 1.6), (0, 3.2 * r + 2.6, z - 2.8), (0, 3.2 * r, z + 1.6)], [(0, 1, 2), (0, 2, 1)], [(1, 0, 0)] * 3) for z, r in [(24 - i * 5.2, 1.12 - .07 * abs(i - 4)) for i in range(11)]]
    m = body.copy(); m.uv *= 0; m.add(head, *spikes); m.paint(lambda p, n: mix(mix(0xA83C48, 0xF07C48, step(-.6, .7, n[:, 1])), 0xFFD088, step(.2, .9, -n[:, 1]))); weld(m).save("m11_dragon")
    rows = []; ribs_ = [((0, 0, 10), (13, 6, 12), (31, 3, 4)), ((0, 0, 5), (13, 5, 4), (27, 1.5, -10)), ((0, 0, 0), (12, 4, -3), (20, .8, -17)), ((0, 0, -6), (9, 2.4, -9), (11, .4, -18))]
    for a, b, c in ribs_: rows += [a, tuple((V(*a) + V(*b)) / 2 + V(0, 1, 0)), b, tuple((V(*b) + V(*c)) / 2 + V(0, .6, 0)), c]
    w = sheet(rows, 5); w.c = np.tile(np.array([rgb(0xA83C48), rgb(0xD8603C), rgb(0xF08C48), rgb(0xFFB060), rgb(0xFFD890)]), (4, 1)); w.save("m11_wing")
def giant():
    """A giant that walks in the clouds. One sees only its shape."""
    f = lambda p: smin(5, ball(p, (0, 205, 8), (17, 21, 18)), limb(p, (0, 186, 4), (0, 165, 0), 12, 20), ball(p, (0, 142, 0), (46, 38, 27)), ball(p, (0, 98, 0), (31, 30, 23)), path(p, [(-44, 156, 0), (-62, 112, 6), (-54, 66, 22)], [15, 11, 12]), path(p, [(42, 158, 0), (78, 170, 4), (92, 222, 14)], [15, 11, 13]), path(p, [(-17, 84, 0), (-22, 42, 12), (-22, 0, 4)], [17, 13, 16]), path(p, [(17, 84, 0), (22, 42, -8), (22, 0, -18)], [17, 13, 16]), path(p, [(-9, 190, 18), (0, 160, 26), (0, 142, 26)], [10, 13, 4])) + 3 * noise(p, 22, 4, 2)
    m = solid(f, (-86, -20, -46), (110, 242, 52), 4.4, 640); m.paint(lambda p, n: mix(0x7A78B0, 0xD8E4F8, .5 + .5 * n[:, 1])); m.v = .7 + .3 * step(-.6, .6, m.n[:, 1]); m.save("m11_giant")
def clouds():
    dice = np.random.default_rng(8)
    for k in range(2):
        c = [(V(dice.uniform(-1, 1) * 1.25, dice.uniform(-.1, .32), dice.uniform(-1, 1) * .8), dice.uniform(.32, .62)) for i in range(11 + 3 * k)]; f = lambda p: smin(.05, *[ball(p, o, r) for o, r in c]) + .5 * np.maximum(-p[..., 1] - .12, 0) + .05 * noise(p, .3, k, 2); m = solid(f, (-2.1, -.6, -1.6), (2.1, 1.1, 1.6), .075, 260); m.c = mix(0xFFFFFF, 0xFFFFFF, m.p[:, 1]); m.v = .55 + .45 * step(-.7, .6, m.n[:, 1] + .25 * m.n[:, 2]); m.s[:] = 1; m = m.skin(2.4); m.save(f"m11_cloud{k}", 0xFFF0E0, 0xD090A4); low = solid(f, (-2.1, -.6, -1.6), (2.1, 1.1, 1.6), .1, 100); low.v = .55 + .45 * step(-.7, .6, low.n[:, 1] + .25 * low.n[:, 2]); low.c[:] = 1; low.s[:] = 1; low.skin(2.4).save(f"m11_cloud{k}_far", 0xFFF0E0, 0xD090A4)

# ---- The town ----
def street():
    for k, (w, l, h, r, col, n) in enumerate(((10, 11, 6.6, 5.2, 0xC04838, 3), (9, 10, 9.4, 5.6, 0xE0A248, 3), (12, 9, 6.4, 4.4, 0x3E7088, 4))):
        a, b = house(w, l, h, r, col, n); weld(a).save(f"m11_house{k}"); weld(b).save(f"m11_pane{k}"); weld(house(w, l, h, r, col, n, chimney=False, frames=False)[0]).save(f"m11_house{k}_far")
    # A lamp of the street with a wreath, a boat for fishing, a boat with a sail, and a person who waves.
    l = tube([(0, -.6, 0), (0, 3.4, 0), (0, 4.4, 0)], [.13, .08, .07], 6, 3).paint(0x342840).add(slab((0, 5.3, 0), (.42, .1, .42), 0x342840, bend=.4), slab((0, 4.42, 0), (.26, .08, .26), 0x342840), slab((0, 5.45, 0), (.36, .08, .36), 0xFFFFFF)); l.s[-24:] = 1; weld(l).save("m11_lamp"); slab((0, 4.84, 0), (.26, .36, .26), 0xFFE8A8, bend=1.25).save("m11_bulb")
    def hull(p): z = p[..., 2]; wide = 2.3 * np.sqrt(np.clip(1 - (z / 7.2) ** 2 * (.93 + .07 * np.sign(z)), .02, 1)); return np.max([np.abs(p[..., 0]) - wide * (.62 + .34 * step(-1.2, 1.4, p[..., 1])), -p[..., 1] - 1.2, p[..., 1] - 1.35 - .022 * z * z, np.abs(z) - 7.0], 0) + .0
    b = solid(lambda p: np.maximum(hull(p), -np.maximum(hull(p) + .28, .5 - p[..., 1])), (-2.8, -1.4, -7.4), (2.8, 2.8, 7.4), .16, 420); b.paint(lambda p, n: np.where((p[:, 1] > .75 + .02 * p[:, 2] ** 2)[:, None], rgb(0xFFF0DC), np.where((p[:, 1] < -.35)[:, None], rgb(0xA83C34), rgb(MAIN)))); b.v = .7 + .3 * step(-.8, .5, b.n[:, 1]); cabin = [slab((0, 2.0, -2.6), (1.2, 1.3, 1.5), 0xFFF0DC), slab((0, 3.45, -2.6), (1.45, .16, 1.8), 0xD84C38), tube([(0, 1, 2.2), (0, 7.4, 2.2)], [.13, .07], 5, 1).paint(0x6A4434), tube([(0, 2.2, 2.2), (0, 3.2, 6.6)], [.08, .05], 4, 1).paint(0x6A4434)]; low = b.fewer(90).add(*cabin[:3]); b.add(*cabin); weld(b).save("m11_boat"); weld(low).save("m11_boat_far")
    g = [slab((0, 2.35, -1.06), (.8, .45, .06), LIT), slab((-1.2, 2.35, -2.6), (.06, .45, .9), LIT), slab((1.2, 2.35, -2.6), (.06, .45, .9), LIT), slab((0, 7.5, 2.2), (.2, .24, .2), 0xFFE8A8)]; weld(join(g)).save("m11_cabin")
    def man(p): return smin(.05, box(p, (0, .95, 0), (.27, .36, .18), .14), limb(p, (-.13, .62, 0), (-.15, .08, 0), .13, .11), limb(p, (.13, .62, 0), (.15, .08, 0), .13, .11), ball(p, (-.15, .06, .07), (.12, .1, .2)), ball(p, (.15, .06, .07), (.12, .1, .2)), path(p, [(.3, 1.2, 0), (.52, 1.42, .02), (.62, 1.8, .05)], [.105, .09, .09]), path(p, [(-.3, 1.2, 0), (-.44, .95, .12), (-.3, .8, .26)], [.105, .09, .09]))
    head = lambda p: smin(.02, ball(p, (0, 1.56, .02), .19)); hat = lambda p: np.maximum(ball(p, (0, 1.64, 0), (.225, .24, .225)), 1.6 - p[..., 1]); pom = lambda p: ball(p, (0, 1.9, 0), .08); shawl = lambda p: ring(p, (0, 1.37, .01), (0, 1, .1), .15, .075); f = lambda p: np.min([man(p), head(p), hat(p), pom(p), shawl(p)], 0); m = solid(f, (-.75, -.08, -.45), (.85, 2.05, .5), .032, 440)
    def col(p, n):
        k = np.argmin([man(p), head(p), hat(p), pom(p), shawl(p)], 0); c = np.where((p[:, 1] < .62)[:, None], rgb(0x40385C), rgb(0xFFFFFF)); c = np.where((p[:, 1] < .17)[:, None], rgb(0x4A2C2C), c); c = np.where((np.linalg.norm(p - V(.62, 1.86, .05), axis=1) < .15)[:, None] | (np.linalg.norm(p - V(-.3, .8, .28), axis=1) < .13)[:, None], rgb(0xFFD070), c); c = np.where((k == 1)[:, None], rgb(0xE8B08C), c); c = np.where((k == 2)[:, None], rgb(0xF0584A), c); return np.where((k >= 3)[:, None], rgb(0xFFE0A0), c)
    m.paint(col); face = [solid(lambda p: ball(p, c, r), V(*c) - r - .01, V(*c) + r + .01, r / 3, 14).paint(0x3A2030) for c, r in (((-.07, 1.57, .2), .028), ((.07, 1.57, .2), .028))]; m.add(*face); m.v = .75 + .25 * step(-.7, .5, m.n[:, 1]); weld(m).save("m11_person"); m.fewer(84).save("m11_person_far")
    pier()
def pier():
    """The way ends on a pier in the harbour: a deck on both sides, posts in the water, and a fence."""
    parts = []; fars = np.arange(3120, 3222.1, 17.0); sea_ = HOME[1]
    def strip(cuts, col, snow=0.0):
        p = [frame(f, x, y)[0] for f in fars for x, y in cuts]; m = sheet(p, len(cuts)); mid = np.array([frame(f, 0, -3)[0] for f in fars]).repeat(len(cuts), 0); m = m.flat(); c = np.array([frame(f, cuts[0][0] * .5 + cuts[-1][0] * .5, -1.2)[0] for f in fars]).repeat(len(cuts), 0); t = np.cross(m.p[m.f[:, 1]] - m.p[m.f[:, 0]], m.p[m.f[:, 2]] - m.p[m.f[:, 0]]); src = m.p[m.f].mean(1); k = np.abs(np.array([frame(f)[0] for f in fars])[:, 2][None] - src[:, 2:3]).argmin(1); o = np.array([frame(f, cuts[0][0] * .5 + cuts[-1][0] * .5, -1.2)[0] for f in fars])[k]; o[:, 2] = src[:, 2]; bad = (t * (src - o)).sum(1) < 0; m.f[bad] = m.f[bad][:, ::-1]; m.n[m.f[bad].reshape(-1)] *= -1; m.paint(col); m.s[:] = np.where(m.n[:, 1] > .5, snow, 0); return m
    for s in (-1, 1):
        parts.append(strip([(s * 15.5, -.3), (s * 26, -.3), (s * 26, -1.7), (s * 15.5, -1.7)][::s], 0x9A6850, 1.0))
        for y in (.75, 1.45): parts.append(strip([(s * 25.4, y), (s * 25.4, y + .26), (s * 25.64, y + .26), (s * 25.64, y)], 0x8A5444))
    for f in np.arange(3126, 3222, 12.0):
        for x in (-25.5, -13, 13, 25.5):
            q, yaw = frame(f, x); top = 1.9 if abs(x) > 20 else -1.6; parts.append(tube([(q[0], sea_ - 3, q[2]), (q[0], q[1] + top, q[2])], [.75, .6], 4, 1).paint(0x6A3C38))
            if top > 0: parts.append(slab((q[0], q[1] + top + .16, q[2]), (.75, .2, .75), 0xFFFFFF)); parts[-1].s[:] = 1
        a, b = frame(f, -25, -2.2)[0], frame(f, 25, -2.2)[0]; parts.append(tube([a, b], [.45, .45], 4, 1).paint(0x6A3C38))
    q, yaw = frame(3222); y = q[1]
    for i in range(10): parts.append(slab((q[0] - 23.6 + i * 5.24, y - .9, q[2] + 8), (2.54, .3, 9.4), mix(0x7A4A38, 0xB07C58, (i * 37 % 10) / 10)))
    for i in range(8): x = q[0] - 25.5 + i * 7.3; parts.append(tube([(x, sea_ - 3, q[2] + 17), (x, y + 1.2, q[2] + 17)], [.7, .55], 4, 1).paint(0x6A3C38)); parts.append(slab((x, y + 1.4, q[2] + 17), (.7, .2, .7), 0xFFFFFF)); parts[-1].s[:] = 1
    for k in (0, .75): parts.append(tube([(q[0] - 25.5, y - .1 + k, q[2] + 17), (q[0] + 25.6, y - .1 + k, q[2] + 17)], [.16, .16], 4, 1).paint(0x8A5444))
    weld(join(parts)).save("m11_quay")

if __name__ == "__main__":
    what = sys.argv[1] if len(sys.argv) > 1 else "all"
    if what in ("all", "harbour", "fjord"):
        g = list(fjord())
    if what in ("all", "harbour", "tower"):
        m = lighthouse()
        if OUT: look(OUT, m, 900, PI + .4, .15)
    if what in ("all", "harbour", "town"): town()
    if what in ("all", "harbour", "sea"): sea(); beam("m11_beam", 0xFFF0C8, 0xF0B070)
    if what == "hand" and OUT: look(OUT, [hand()], 900, PI, .25); sys.exit()
    for k in ("branch", "leaves", "lanterns", "ribs", "hand", "shrooms", "wave", "gears", "hotel", "dragon", "giant", "clouds", "street"):
        if what in ("all", "worlds", k): globals()[k]()
    if what == "show":
        # Draw models beside each other: python art/map_11.py show OUT.png NAME...
        def load(n):
            b = (DATA / f"{n}.glb").read_bytes(); k = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + k]); o = 28 + k; v = j["bufferViews"]; g = lambda i, t, w: np.frombuffer(b, t, j["accessors"][i]["count"] * w, o + v[i]["byteOffset"]).reshape(-1, w).astype(float); m = Mesh(g(0, "<f4", 3), g(4, "<u2", 1).reshape(-1, 3).astype(int), g(1, "i1", 4)[:, :3] / 127); c = g(3, "<u2", 4)[:, :3] / 65535; m.c = np.where(c < .0031, c * 12.92, 1.055 * c ** (1 / 2.4) - .055); return m
        look(OUT, [load(n) for n in sys.argv[3:]], 460, .6, .2)
