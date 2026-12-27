"""The Upside Hotel: a grand hotel in pieces. Its tower, its wings, its stairs, a corridor that turns over, a ballroom, a window, a pool, rooms and furniture.
Things that stand still have the numbers of the map. Things that move have their middle at (0, 0, 0). Run it with names to make only a part:  map_07.py tower hall"""
from kit import *
import plan
from skins import soft, bent, cells, lit, nd, N, xx, yy
from PIL import Image, ImageDraw
SNOW, SHADE = 0xFFF0E8, 0xA0A4DC
IVORY, CREAM, GOLD, VELVET, TEAL, WOOD, NIGHT = 0xF6E2C4, 0xFFF4DE, 0xF2B446, 0xC02440, 0x2A8A8E, 0x8A4A2C, 0x28407C
legs, _ = plan.read(7); track, _ = plan.line(legs)
TILT = np.zeros(len(track))
for i in range(1, len(track)): TILT[i] = TILT[i - 1] + (np.clip((track[i, 6] - track[i - 1, 6]) / 3 * 26, -.42, .42) - TILT[i - 1]) * .3
def at(far, side=0.0, up=0.0, lean=True):
    """A place beside the track: metres down the way, to the left, and up from the snow there."""
    k = min(max(far / 3.0, 0), len(track) - 1.001); i = int(k); q = track[i] * (1 - k + i) + track[i + 1] * (k - i); a = q[6]; low = np.interp(k, np.arange(len(track)), TILT) * np.clip(side, -q[3] - 9, q[3] + 9) if lean else 0
    return V(q[0] + np.cos(a) * side, q[1] + up - low, q[2] - np.sin(a) * side)
START = {i: int(sum(max(int(l["long"] / 3), 1) for l in legs[:i])) * 3 for i in range(len(legs) + 1)}

# Skins.
def keep(name, c, q=82): Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)).save(DATA / f"skin_m07_{name}.webp", quality=q, method=6); print(name, (DATA / f"skin_m07_{name}.webp").stat().st_size // 1024, "KB")
def drawn(size, fn, back=0):
    im = Image.new("L", (size * 2, size * 2), back); fn(ImageDraw.Draw(im), size * 2); return np.asarray(im.resize((size, size), Image.LANCZOS), float) / 255
def skins():
    m = 1 / 9.0
    # One bay of the front: 9 m wide and 9 m high, with a window.
    def high(d, s):
        k = s * m; b = lambda x0, y0, x1, y1, v: d.rectangle((x0 * k, y0 * k, x1 * k, y1 * k), fill=v)
        for x in (0, 8.15): b(x, 0, x + .85, 9, 170); [b(x + .16 + .22 * i, 1.7, x + .26 + .22 * i, 8.4, 120) for i in range(3)]
        b(0, 0, 9, .95, 200); b(0, .95, 9, 1.2, 150); [b(.1 + .5 * i, 1.2, .38 + .5 * i, 1.55, 180) for i in range(18)]; b(0, 8.55, 9, 9, 180)
        b(2.0, 3.6, 7.0, 8.0, 190); d.ellipse((2.0 * k, 1.75 * k, 7.0 * k, 6.75 * k), fill=190); b(4.2, 1.55, 4.8, 2.6, 235); b(1.7, 7.9, 7.3, 8.35, 225); b(2.7, 4.2, 6.3, 7.9, 0); d.ellipse((2.7 * k, 2.4 * k, 6.3 * k, 6.0 * k), fill=0)
    h = drawn(512, high, 90); hole = h < .12; grain = soft(4, .02, .02, 3); light = .80 + 1.5 * lit(nd.gaussian_filter(h, 1.6) * 7) * (~hole) + .05 * grain - .22 * (nd.gaussian_filter(h, 9) - h).clip(0, 1); c = np.repeat(light[..., None], 3, 2) * V(1, .985, .96); glass = (.62 + .5 * yy)[..., None] * V(.17, .25, .46) + .10 * np.clip(np.sin((xx * 1.3 + yy) * 14), 0, 1)[..., None] * V(.6, .7, 1); bar = (np.abs(xx - .5) < .012) | (np.abs(yy * 9 - 4.4) < .1); c = np.where(hole[..., None], np.where(bar[..., None], .55, glass), c); keep("wall", c)
    # Four windows with light behind them.
    im = Image.new("RGB", (1024, 1024)); d = ImageDraw.Draw(im)
    for n, (top, low, cloth) in enumerate(((0xFFE9A8, 0xFFB648, 0xB8283C), (0xFFC860, 0xF08C30, 0xE8A040), (0xFFF3C8, 0xFFC868, 0x2E8C8C), (0xFFC9A0, 0xE86A60, 0x7A3A78))):
        X, Y = 512 * (n % 2), 512 * (n // 2)
        for y in range(512): d.line((X, Y + y, X + 512, Y + y), fill=tuple(int(v * 255) for v in mix(top, low, y / 512)))
        rc = lambda c, k=1.0: tuple(int(v * 255 * k) for v in rgb(c))
        if n in (0, 2):
            for s in (0, 1):
                for f in range(7): w = 150 - 60 * np.sin(np.linspace(0, PI, 24)); x = [X + (512 if s else 0) + (-1 if s else 1) * (v * (f + 1) / 7) for v in w]; a = [X + (512 if s else 0) + (-1 if s else 1) * (v * f / 7) for v in w]; y = np.linspace(Y, Y + 512, 24); d.polygon([*zip(x, y), *zip(a[::-1], y[::-1])], fill=rc(cloth, .72 + .28 * (f % 2)))
        if n == 1: [d.rectangle((X + 32 * f, Y, X + 32 * f + 31, Y + 512), fill=rc(0xFFC058 if f % 2 else 0xEE9A3A)) for f in range(16)]
        if n == 3: d.rectangle((X + 236, Y + 260, X + 276, Y + 512), fill=rc(0x5A2A50)); d.polygon([(X + 170, Y + 270), (X + 342, Y + 270), (X + 300, Y + 150), (X + 212, Y + 150)], fill=rc(0xFFF2C0))
        for x in (0, 248, 496): d.rectangle((X + x, Y, X + x + 16, Y + 512), fill=rc(0xFFF6E0, .82))
        for y in (0, 200, 496): d.rectangle((X, Y + y, X + 512, Y + y + 14), fill=rc(0xFFF6E0, .82))
    keep("pane", np.asarray(im.resize((512, 512), Image.LANCZOS), float) / 255)
    # Paper for inner walls: wood below, a pattern of leaves, and gold above. It repeats to the side only.
    def leaves(d, s):
        for cx, cy in [(x + (.5 if j % 2 else 0), y) for j, y in enumerate(np.arange(.14, .72, .115)) for x in np.arange(0, 4.1, 1)]:
            X, Y, r = cx * s / 4, cy * s, s * .052
            for a in np.linspace(0, 2 * PI, 8, endpoint=False): u, v = np.cos(a), np.sin(a); d.polygon([(X, Y), (X + r * (.55 * u - .22 * v), Y + r * (.55 * v + .22 * u)), (X + r * u, Y + r * v), (X + r * (.55 * u + .22 * v), Y + r * (.55 * v - .22 * u))], fill=255)
            d.ellipse((X - r * .26, Y - r * .26, X + r * .26, Y + r * .26), fill=0)
    leaf = drawn(512, leaves); c = mix(mix(0xA81C38, 0xD03A50, .5 + .5 * np.cos(xx * 8 * 2 * PI) * .6), 0xF2B858, leaf * .8); y = yy
    def wood(d, s): [d.rectangle(((x + .04) * s / 4, .80 * s, (x + .96) * s / 4, .955 * s), fill=255) for x in range(4)]
    panel = drawn(512, wood); wd = mix(0x6A3420, 0xA8623A, .5 + .35 * soft(6, .1, .006, 2) + .9 * lit(nd.gaussian_filter(panel, 1.5) * 6)); g = mix(0xB87A28, 0xFFE09A, .55 + 1.2 * lit(nd.gaussian_filter(np.sin(y * 200) + drawn(512, lambda d, s: [d.ellipse(((x + .1) * s / 24, .035 * s, (x + .9) * s / 24, .07 * s), fill=255) for x in range(24)]) * 3, 1.0)))
    c = np.where((y > .765)[..., None], wd, c); c = np.where(((y < .09) | (np.abs(y - .765) < .012))[..., None], g, c); keep("paper", c * (.9 + .1 * np.cos((y - .5) * PI))[..., None])
    # A floor of marble, and small tiles for the pool.
    k = (np.floor(xx * 4) + np.floor(yy * 4)) % 2; vein = np.exp(-np.abs(bent(soft(3, .05, .08, 3), .05 * soft(5, .1, .1), 0)) / .05); gap = np.minimum(np.minimum(xx * 4 % 1, 1 - xx * 4 % 1), np.minimum(yy * 4 % 1, 1 - yy * 4 % 1)); c = mix(0xFFF2DC, 0x2C6E78, k) * (1 - .18 * vein * (1 - 2 * k))[..., None] * (.72 + .28 * np.clip(gap / .03, 0, 1))[..., None]; keep("floor", c)
    t = 12; dice = np.random.default_rng(3).random((t, t))[(yy * t).astype(int), (xx * t).astype(int)]; gap = np.minimum(np.minimum(xx * t % 1, 1 - xx * t % 1), np.minimum(yy * t % 1, 1 - yy * t % 1)); c = mix(0x46C4CC, 0xB8F4EC, dice); c = np.where((((xx * t).astype(int) % 6 == 0) & ((yy * t).astype(int) % 2 == 0))[..., None], rgb(0xFFF4DC), c); keep("tile", c * (.6 + .4 * np.clip(gap / .09, 0, 1))[..., None] * (1 + .5 * lit(nd.gaussian_filter(np.clip(gap / .12, 0, 1) * 3, 1.2)))[..., None])

# Nets, turned bodies and mouldings.
limb_ = tube
def tube(points, radii, *rest, **more):
    """The limb of the kit, that also takes one radius for all points."""
    return limb_(points, np.full(len(points), float(radii)) if np.ndim(radii) == 0 else radii, *rest, **more)
def net(rows, out=None, uv=None, inside=False):
    """A net from rows of places. Its front looks away from `out`, or to it with `inside`."""
    a = np.array(rows, float); m = sheet(a.reshape(-1, 3), a.shape[1])
    if uv is not None: m.uv = np.array(uv, float).reshape(-1, 2)
    if out is not None:
        o = np.asarray(out, float); o = np.repeat(o, a.shape[1], 0) if o.ndim == 2 else o
        if ((m.p - o) * m.n).sum() * (-1 if inside else 1) < 0: m.f, m.n = m.f[:, ::-1], -m.n
    return m
def turned_body(profile, n=10, c=IVORY, by=(0, 0, 0)):
    a = np.linspace(0, 2 * PI, n + 1); q = [[(np.cos(k) * r, y, np.sin(k) * r) for k in a] for r, y in profile]; m = net(q, [(0, y, 0) for r, y in profile]); m.c = np.broadcast_to(rgb(c), m.p.shape).copy() if not isinstance(c, list) else np.repeat([rgb(k) for k in c], n + 1, 0); m.uv = m.p[:, [0, 1]] / 8; m.p = m.p + V(*by); return m
def moulding(poly, profile, c=CREAM, closed=True):
    """A band around a floor plan: poly is x and z, against the clock from above. The profile is metres out and height."""
    p = np.array(poly, float); n = len(p); mid = p.mean(0); rows = []
    e = [unit(p[(i + 1) % n] - p[i]) for i in range(n)]; norm = [V(d[1], -d[0]) for d in e]; norm = [k if k @ (p[i] - mid) > 0 else -k for i, k in enumerate(norm)]; corner = []
    for i in range(n): a, b = norm[i - 1], norm[i]; corner.append((a + b) / (1 + a @ b) if closed or 0 < i < n - 1 else (b if i == 0 else a))
    for out, y in profile: rows.append([(p[i % n][0] + corner[i % n][0] * out, y, p[i % n][1] + corner[i % n][1] * out) for i in range(n + (1 if closed else 0))])
    m = net(rows); d = m.p[m.f].mean(1) - np.append(mid, 0)[[0, 2, 1]]; g = np.cross(m.p[m.f[:, 1]] - m.p[m.f[:, 0]], m.p[m.f[:, 2]] - m.p[m.f[:, 0]])
    if (g * d * V(1, 0, 1)).sum() < 0: m.f = m.f[:, ::-1]
    m = m.flat(); m.c = np.broadcast_to(rgb(c), m.p.shape) * (.80 + .2 * step(-.6, .4, m.n[:, 1]))[:, None]; m.uv = m.p[:, [0, 1]] / 8; return m
def wall(a, b, y0, y1, bays, floors, u0=0.0, dark=.62):
    """A wall from a to b (x and z), with the skin of the bays. Its front is on the right side of the way from a to b, seen from above with x to the right and z down."""
    a, b = V(*a), V(*b); cols, rows = max(2, int(np.ceil(bays / 3)) + 1), max(2, int(np.ceil(floors / 2)) + 1); q, uv = [], []
    for v in np.linspace(0, 1, rows): q.append([(*(a + (b - a) * u)[:1], y0 + (y1 - y0) * v, (a + (b - a) * u)[1]) for u in np.linspace(0, 1, cols)]); uv += [(u0 + bays * u, floors * (1 - v)) for u in np.linspace(0, 1, cols)]
    m = sheet(np.array(q).reshape(-1, 3), cols); m.uv = np.array(uv); want = V(-(b - a)[1], 0, (b - a)[0]); (m.n @ want).mean() < 0 and (setattr(m, "f", m.f[:, ::-1]), setattr(m, "n", -m.n)); k = np.repeat(np.linspace(0, 1, rows), cols); m.c = mix(0xE8B898, IVORY, step(0, .5, k)) * (dark + (1 - dark) * step(0, .25, k))[:, None]; return m
def pane(o, right, up, cell, w=3.6, h=5.5):
    """A window with light: the middle of its foot, and the ways to its right side and up."""
    o, r, u = V(*o), unit(V(*right)), unit(V(*up)); s = h - w / 2; q = [(-w / 2, 0), (w / 2, 0), (w / 2, s), (w * .35, s + w * .36), (0, s + w / 2), (-w * .35, s + w * .36), (-w / 2, s)]; p = np.array([o + r * x + u * y for x, y in q]); uv = np.array([((x / w + .5) * .48 + .01 + .5 * (cell % 2), (1 - y / h) * .48 + .01 + .5 * (cell // 2)) for x, y in q]); m = Mesh(p, [(0, i, i + 1) for i in range(1, 6)], np.broadcast_to(np.cross(r, u), p.shape).copy()); m.uv = uv; return m
def bulb(m):
    """A lamp takes one bright place of the picture with the windows."""
    m.uv[:] = (.2, .07); return m
def joined(*m): a = m[0].copy(); return a.add(*m[1:]) if len(m) > 1 else a
def tidy(m):
    q = np.hstack([m.p, m.n, m.uv, m.c, m.s[:, None], m.v[:, None], m.glow[:, None]])[m.f.reshape(-1)]; _, first, back = np.unique(np.round(q, 3), axis=0, return_index=True, return_inverse=True); i = m.f.reshape(-1)[first]; o = Mesh(m.p[i], back.reshape(-1, 3), m.n[i]); o.c, o.s, o.v, o.glow, o.uv = m.c[i], m.s[i], m.v[i], m.glow[i], m.uv[i]; return o
def flip(m, axis=1):
    """A mirror image."""
    o = m.copy(); o.p[:, axis] *= -1; o.n[:, axis] *= -1; o.f = o.f[:, ::-1]; return o
def mansard(poly, y, high, inset, c=TEAL):
    """A roof that bends inwards, with scales of copper, and its flat top with snow."""
    pro = [(1.4, 0), (.2, high * .06), (-inset * .28, high * .42), (-inset * .55, high * .72), (-inset * .82, high * .92), (-inset, high)]; m = moulding(poly, [(o, y + h) for o, h in pro], c); side = np.abs(m.n[:, [0, 2]]).argmax(1); m.uv = np.stack([np.where(side == 0, m.p[:, 2], m.p[:, 0]), -m.p[:, 1] * 1.05], -1) / 13; m.c = mix(mix(c, 0, .25), mix(c, 0xBFFFF0, .35), (m.p[:, 1] - y) / high); m.s = step(.45, .75, m.n[:, 1] + .35 * noise(m.p, 8, 3, 2)) * .95; return m
def torn(w, d, high, seed, faces=700):
    """The earth and the stone that came along when the hotel broke loose. It hangs down from y = 0."""
    s = max(w, d); m = solid(lambda p: smax(3, ball(p, (0, 2, 0), (w * .56, high, d * .58)) + high * .55 * (ridges(p, s * .3, seed, 3) - .5) + 5 * noise(p, s * .12, seed, 2), p[..., 1] - .6), (-w * .7, -high * 1.35, -d * .75), (w * .7, 2.4, d * .75), s / 34, faces); m.c = mix(0x4A3448, 0xA8806E, .55 + .5 * noise(m.p, 16, 4, 2) + .25 * m.n[:, 1]); m.v = .5 + .5 * step(-high, 0, m.p[:, 1]); return m.skin(26)
def pillar(r, high, c=CREAM, n=10): return turned_body([(r * 1.5, 0), (r * 1.5, r * .7), (r * 1.15, r * 1.0), (r * 1.0, r * 1.3), (r * .86, high - r * 2.0), (r * .95, high - r * 1.8), (r * 1.5, high - r * .7), (r * 1.6, high - r * .6), (r * 1.6, high)], n, [mix(GOLD, 0, .15), GOLD, c, c, c, GOLD, GOLD, c, c])

# The parts of the hotel. The front looks to -z, to the riders. y = 0 is the ground floor.
B = 9.0
def building(bays, deep, floors, roof, door=0, seed=1, turrets=True):
    W, D, H = bays * B, deep * B, floors * B; dice = np.random.default_rng(seed); x, z = W / 2, D / 2; poly = [(-x, -z), (x, -z), (x, z), (-x, z)]; walls, trims, panes, roofs = [], [], [], []
    sides = [((x, -z), (-x, -z), bays), ((-x, -z), (-x, z), deep), ((-x, z), (x, z), bays), ((x, z), (x, -z), deep)]
    for n, (a, b, k) in enumerate(sides):
        if door and n == 2: walls += [wall(a, (a[0] / abs(a[0]) * 31, a[1]), 0, H, 1.5, floors), wall((-a[0] / abs(a[0]) * 31, a[1]), b, 0, H, 1.5, floors)]
        elif door and n == 0:
            s = 1 if a[0] > 0 else -1; e = door * B / 2; up = 4; walls += [wall(a, (s * e, a[1]), 0, H, (k - door) / 2, floors), wall((-s * e, a[1]), b, 0, H, (k - door) / 2, floors), wall((s * e, a[1]), (-s * e, a[1]), up * B, H, door, floors - up)]
            t = np.linspace(0, PI, 13); arch = [(e * np.cos(u) * s, 18 + e * np.sin(u)) for u in t]; q = [[(X, Y, a[1]) for X, Y in arch], [(X, 36, a[1]) for X, Y in arch]]; sp = net(q, (0, 26, 0)); sp.uv = np.stack([sp.p[:, 0] / 9 + .5, -sp.p[:, 1] / 9], -1) * .2; sp.c[:] = rgb(IVORY) * .9; sp.uv[:] = V(.1, .3); walls.append(sp)
            for w, o, c, r in ((e + 1.2, 1.6, CREAM, 2.3), (e + 3.4, .9, GOLD, .7), (e - 1.4, .9, GOLD, .6)): trims.append(tube([(w, 0, 0), (w, 9, 0), (w, 18, 0)] + [(w * np.cos(u), 18 + w * np.sin(u), 0) for u in np.linspace(0, PI, 15)[1:-1]] + [(-w, 18, 0), (-w, 9, 0), (-w, 0, 0)], r, 7, 26, 8).paint(c).move((0, 0, a[1] + (-o if a[1] < 0 else o))))
        else: walls.append(wall(a, b, 0, H, k, floors))
        A, C = V(*a), V(*b); r = unit(C - A); right = V(-r[0], 0, -r[1]) if False else V(r[0], 0, r[1]); out = V(-r[1], 0, r[0]); right = np.cross(V(0, 1, 0), out)
        for i in range(k):
            for f in range(floors):
                o = V(a[0], 0, a[1]) + V(r[0], 0, r[1]) * (i + .5) * B + V(0, f * B + 1.1, 0) + out * .12
                if door and n in (0, 2) and abs(o[0]) < (door * B / 2 if n == 0 else 31) and (f < 4 or n == 2) or dice.random() > .66: continue
                panes.append(pane(o, right, (0, 1, 0), int(dice.integers(0, 4))))
    for y, o in ((0, 1.4), (2 * B, .9), ((floors - 1) * B, 1.0)):
        if door and y < 36: continue
        trims.append(moulding(poly, [(0, y - .9), (o, y - .4), (o, y + .2), (0, y + .5)]))
    trims.append(moulding(poly, [(0, H - 1.6), (1.4, H - .9), (1.7, H - .1), (2.6, H + .4), (2.6, H + 1.2), (.2, H + 1.6)])); roofs.append(mansard(poly, H + 1.2, roof, min(x, z) * .8)); inset = min(x, z) * .8; top = moulding([(-x + inset, -z + inset), (x - inset, -z + inset), (x - inset, z - inset), (-x + inset, z - inset)], [(0, H + 1.2 + roof), (-min(x, z) * .19, H + 1.6 + roof)], CREAM); top.s[:] = 1; roofs.append(top); trims.append(moulding([(-x + inset, -z + inset), (x - inset, -z + inset), (x - inset, z - inset), (-x + inset, z - inset)], [(-.4, H + 1 + roof), (.7, H + 1.2 + roof), (.7, H + 2 + roof), (-.4, H + 2.2 + roof)], GOLD))
    # Windows in the roof.
    for n, (a, b, k) in enumerate(sides):
        if n == 2: continue
        A, C = V(*a), V(*b); r = unit(C - A); out = V(-r[1], 0, r[0]); right = np.cross(V(0, 1, 0), out)
        for i in range(1, k - 1, 2):
            o = V(a[0], H + 2.4, a[1]) + V(r[0], 0, r[1]) * (i + 1) * B - out * .6; box_ = net([[o + right * s * 2.7 + V(0, y, 0) - out * d for d in (0, 9)] for s, y in ((-1, 0), (-1, 5.2), (0, 7.6), (1, 5.2), (1, 0))], o + V(0, 3, 0) - out * 4).flat(); box_.c[:] = rgb(TEAL) * .9; box_.uv = box_.p[:, [0, 1]] / 13; box_.s = step(.3, .7, box_.n[:, 1]); roofs.append(box_)
            face = Mesh(np.array([o + right * s * 2.7 + V(0, y, 0) for s, y in ((-1, 0), (1, 0), (1, 5.2), (0, 7.6), (-1, 5.2))]), [(0, 1, 2), (0, 2, 4), (4, 2, 3)], [out] * 5); face.c[:] = rgb(CREAM) * .92; trims.append(face); panes.append(pane(o + out * .1 + V(0, .8, 0), right, (0, 1, 0), int(dice.integers(0, 4)), 3.2, 4.6))
    if turrets:
        for s, t in ((-1, -1), (1, -1)):
            by = (s * x, 0, t * z); r = 7.0; m = turned_body([(r * .3, -7), (r * .8, -3), (r, 0), (r, H * .5), (r, H + 6)], 12, IVORY, by); a = np.tile(np.linspace(0, 1, 13), 5); m.uv = np.stack([a * 5, np.repeat([0, 0, 0, floors * .5, floors + .67], 13)], -1); m.c = m.c * np.repeat([.5, .6, .75, 1, 1], 13)[:, None]; walls.append(m)
            for y in (-.4, 2 * B, (floors - 1) * B, H + 6): trims.append(turned_body([(r, y - 1), (r + 1.1, y - .4), (r + 1.1, y + .4), (r, y + .9)], 12, CREAM, by))
            cap = turned_body([(r + 1.6, H + 6.6), (r * .98, H + 9), (r * .7, H + 14), (r * .36, H + 21), (r * .14, H + 28), (.3, H + 33)], 12, TEAL, by); cap.uv = np.stack([np.tile(np.linspace(0, 1, 13), 6) * 4, -np.repeat([0, .25, .65, 1.2, 1.7, 2.1], 13)], -1); cap.s = step(.35, .75, cap.n[:, 1] + .3 * noise(cap.p, 5, 3)) * .9; cap.c = mix(mix(TEAL, 0, .2), mix(TEAL, 0xBFFFF0, .4), np.repeat(np.linspace(0, 1, 6), 13)); roofs.append(cap); trims.append(turned_body([(.5, H + 32), (1.6, H + 33.6), (1.6, H + 34.6), (.4, H + 36), (.12, H + 42)], 8, GOLD, by))
            for f in range(floors): a = np.arctan2(t, s) + (0 if f % 2 else .5); out = V(np.cos(a), 0, np.sin(a)); (dice.random() < .8 and panes.append(pane(V(*by) + out * (r + .15) + V(0, f * B + 1.2, 0), np.cross(V(0, 1, 0), out), (0, 1, 0), int(dice.integers(0, 4)), 2.6, 5)))
    return joined(*walls), joined(*trims), joined(*panes), joined(*roofs)
def tower():
    """The middle of the hotel, with the great door that the way goes through."""
    w, t, p, r = building(10, 5, 9, 30, 4, 5); H = 81
    # A dome of glass and gold on its roof, and a clock over the door.
    dome = turned_body([(9, H + 31), (9.6, H + 32), (9.6, H + 38), (9, H + 39)], 12, IVORY); w.add(dome); dome = turned_body([(10.4, H + 39), (9.4, H + 44), (6.6, H + 49), (3, H + 52), (.6, H + 53.4)], 12, TEAL); dome.uv = np.stack([np.tile(np.linspace(0, 5, 13), 5), dome.p[:, 1] / 13], -1); r.add(dome); t.add(turned_body([(.5, H + 53), (2.2, H + 55), (2.2, H + 56.6), (.5, H + 58.4), (.15, H + 68)], 8, GOLD))
    for a in np.arange(0, 2 * PI, PI / 5): o = V(np.cos(a), 0, np.sin(a)); p.add(pane(o * 9.75 + V(0, H + 32.4, 0), np.cross(V(0, 1, 0), o), (0, 1, 0), 2, 3, 5))
    z = -5 * B / 2 - 2.4; ring_ = tube([(8.6 * np.cos(a), 45 + 8.6 * np.sin(a), z) for a in np.linspace(0, 2 * PI, 25)], 1.1, 7, 24, 8, close=False).paint(GOLD); t.add(ring_); face = Mesh([(0, 45, z - .3)] + [(8.4 * np.cos(a), 45 + 8.4 * np.sin(a), z) for a in np.linspace(0, 2 * PI, 25)], [(0, i + 1, i) for i in range(1, 25)], [(0, 0, -1)] * 26); face.uv[:] = (.62, .53); face.c[:] = rgb(0xFFFAE8); p.add(face)
    for a, l, k in ((.9, 5.2, .55), (2.5, 7.0, .4)): d, n = V(np.cos(a), np.sin(a), 0), V(-np.sin(a), np.cos(a), 0); q = [V(0, 45, z - .7) + v for v in (-d * 1.4 - n * k, d * l - n * k * .3, d * l + n * k * .3, -d * 1.4 + n * k)]; h = Mesh(q, [(0, 2, 1), (0, 3, 2)], [(0, 0, -1)] * 4); h.c[:] = rgb(0x2A2440); t.add(h)
    for i in range(12): a = i * PI / 6; q = V(7.2 * np.cos(a), 45 + 7.2 * np.sin(a), z - .5); h = Mesh([q + V(*v, 0) for v in ((-.45, -.45), (-.45, .45), (.45, .45), (.45, -.45))], [(0, 1, 2), (0, 2, 3)], [(0, 0, -1)] * 4); h.c[:] = rgb(0x2A2440); t.add(h)
    for s in (-1, 1):
        for k, h in ((25, 30), (32, 30)): t.add(pillar(1.9, h).move((s * k, 0, -5 * B / 2 - 5.5)))
        t.add(moulding([(s * 28.5 - 6.5, -5 * B / 2 - 8.5), (s * 28.5 + 6.5, -5 * B / 2 - 8.5), (s * 28.5 + 6.5, -5 * B / 2), (s * 28.5 - 6.5, -5 * B / 2)], [(-6, 30), (.4, 30), (.8, 31.5), (1.6, 32.4), (-4, 33.6)], CREAM))
    return w, t, p, r

def hall():
    """The great stairs behind the door: steps on both sides of the snow, walls with paper, columns, balconies and a roof with ribs."""
    a, b = START[3] - 9, START[4] + 21; fars = np.linspace(a, b, 24); W, H = 28.0, 40.0; mid = [at(f, 0, 14) for f in fars]; stone, paper, gold_, shine = [], [], [], []
    for s in (-1, 1):
        q = [[at(f, s * W, -7 - .2), at(f, s * W, H * .5 - 3), at(f, s * W, H - 10)] for f in fars]; m = net(q, mid, [((f - a) / 22, v) for f in fars for v in (.999, .5, .001)], True); m.c[:] = rgb(0xFFF0E0); m.v = np.tile([.6, 1, .85], len(fars)); paper.append(m)
        # Steps: each one is 3 m long, and as high as the way falls there.
        pts = []
        for f in np.arange(a, b, 3.0):
            y, y2 = at(f)[1] - 1.0, at(f + 3)[1] - 1.0
            for k in (0, 1): p, q_ = at(f + 3 * k, s * 12.2), at(f + 3 * k, s * W); pts.append([(p[0], y, p[2]), (q_[0], y, q_[2])])
        m = net(pts); m = m.flat(); (m.n[:, 1].sum() < 0) and (setattr(m, "f", m.f[:, ::-1]), setattr(m, "n", -m.n)); up = np.abs(m.n[:, 1]) > .5; m.n = np.where(up[:, None], V(0, 1, 0), unit(at(b) * V(1, 0, 1) - at(a) * V(1, 0, 1))); m.c = np.where(up[:, None], rgb(0xFFF0DC), rgb(0xC8A088)); red = np.abs(np.where(s > 0, m.p[:, 0], m.p[:, 0])) < 0; m.uv = np.stack([m.p[:, 0], m.p[:, 2] + m.p[:, 1]], -1) / 14; stone.append(m)
        rail = [at(f, s * 17.4, 3.4) for f in fars]; gold_.append(tube(rail, .55, 5, len(fars), 8).paint(GOLD)); gold_.append(tube([p - V(0, 3.2, 0) for p in rail], .4, 4, len(fars), 8).paint(CREAM))
        for f in np.arange(a + 1.5, b, 4.5): gold_.append(turned_body([(.42, -1.2), (.62, .6), (.24, 1.8), (.3, 3.2)], 4, CREAM, at(f, s * 17.4)))
        # The game draws the columns, the lamps and the balconies as copies of one model.
        for i, f in enumerate(np.arange(a + 4, b, 27.0)):
            shine.append(turned_body([(.3, 5.0), (1.3, 6.0), (1.5, 7.0), (1.1, 8.2), (.2, 8.8)], 8, 0xFFE8B0, at(f, s * 17.4))); g = f + 13.5
            if g < b - 6: out = unit(at(g, -s) - at(g)); out[1] = 0; shine.append(pane(at(g, s * (W - .2), 11) + out * .1, np.cross(V(0, 1, 0), out), (0, 1, 0), 0, 8, 13))
    t = np.linspace(0, PI, 11); q = [[at(f, W * np.cos(u), H - 10 + 13 * np.sin(u)) for u in t] for f in fars]; m = net(q, mid, [(k / 10 * 5, (f - a) / 14) for f in fars for k in range(11)], True); m.c = np.tile(mix(0xF4D8B0, 0x6A94C0, np.sin(t) ** 2), (len(fars), 1)); vault = m
    for f in np.arange(a + 4, b, 27): gold_.append(tube([at(f, (W - .6) * np.cos(u), H - 10.4 + 13 * np.sin(u)) for u in t], 1.1, 5, 12, 8, close=False).paint(GOLD))
    q = [[at(f, -W - 1.5, -10), at(f, -W - 1.5, H - 8), at(f, -W * .6, H + 1), at(f, 0, H + 5), at(f, W * .6, H + 1), at(f, W + 1.5, H - 8), at(f, W + 1.5, -10)] for f in fars]; out = net(q, mid, [((f - a) / 9, k) for f in fars for k in (0, 5, 7, 9, 11, 13, 18)]); out.c[:] = rgb(IVORY) * .95
    [bulb(m) for m in shine if len(m.f) != 6]
    return joined(*stone), joined(*paper), joined(*gold_), joined(*shine), vault, out
def balcony():
    """A balcony with the frame of its door. The wall is at z = 0, and the hall is at +z."""
    t = np.linspace(0, PI, 9); g = [tube([(k * 4.6, 0, 0), (k * 4.6, 9, 0)], .5, 5, 1, 8).paint(GOLD) for k in (-1, 1)] + [tube([(4.6 * np.cos(u), 9 + 4.6 * np.sin(u), 0) for u in t], .5, 5, 8, 8).paint(GOLD)]; slab = [V(7 * np.cos(u), 0, 6 * np.sin(u)) for u in t]; m = net([[p + V(0, -1.6, -1.5) for p in slab], [p + V(0, -.4, 0) for p in slab], [p + V(0, .3, 0) for p in slab], [V(0, .3, 0) for p in slab]], (0, -1, 0)); m.c[:] = rgb(CREAM)
    return joined(*g, m, tube([p + V(0, 3.4, 0) for p in slab], .4, 5, 8, 8).paint(GOLD), *[turned_body([(.3, 0), (.42, 1.2), (.25, 3.3)], 4, CREAM, p) for p in slab[1:-1:2]])
def great():
    """One half of the great door: 17.4 m wide, and round at its top. Its hinge is at (0, 0, 0). Its front looks to -z."""
    w, s = 17.4, 18.0; t = np.linspace(PI / 2, 0, 9); q = [(0, 0), (w, 0)] + [(w - w * np.cos(k), s + w * np.sin(k)) for k in t]; parts = []
    for z, way in ((-.7, -1), (.7, 1)):
        m = Mesh([(w * .7, 15, z)] + [(x, y, z) for x, y in q], [(0, i + 1, (i + 1) % len(q) + 1) for i in range(len(q))], [(0, 0, way)] * (len(q) + 1)); m.f = m.f[:, ::-1] if way < 0 else m.f; m.paint(0x1F6E78); parts.append(m)
        for x, y, a, b in ((w * .30, 5.4, 3.0, 3.6), (w * .74, 5.4, 3.0, 3.6), (w * .30, 14.4, 3.0, 4.0), (w * .74, 14.4, 3.0, 4.0), (w * .76, 23.6, 2.8, 3.6)):
            m = net([[(x + (a + k) * i, y + (b + k) * j, z + d) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1), (-1, -1))] for k, d in ((0, 0), (-.35, .4 * way), (-.9, 0))]).flat(); (m.n[:, 2].sum() * way < 0) and (setattr(m, "f", m.f[:, ::-1]), setattr(m, "n", -m.n)); parts.append(m.paint(GOLD))
            m = Mesh([(x + (a - 1.1) * i, y + (b - 1.1) * j, z + .1 * way) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))], [(0, 1, 2), (0, 2, 3)] if way > 0 else [(0, 2, 1), (0, 3, 2)], [(0, 0, way)] * 4); parts.append(m.paint(0x3A98A0))
        parts.append(tube([(w - 1.5, 7.5, z + .5 * way), (w - 1.5, 9, z + 1.3 * way), (w - 1.5, 12, z + 1.3 * way), (w - 1.5, 13.5, z + .5 * way)], .4, 6, 8).paint(GOLD))
    parts.append(net([[(x, y, z) for x, y in q + q[:1]] for z in (-.7, .7)], (w * .7, 15, 0)).flat().paint(GOLD)); return joined(*parts)
def chandelier():
    """A lamp of gold and glass, 14 m wide. Its hook is at (0, 0, 0)."""
    g = [turned_body([(.15, 0), (.15, -7), (1.1, -8), (.5, -9.4), (1.5, -11), (.8, -13), (.2, -14)], 8, GOLD)]; s = []
    for ring_, (r, y, n) in enumerate(((6.6, -10.6, 10), (3.8, -8.0, 6))):
        g.append(tube([(r * np.cos(a), y, r * np.sin(a)) for a in np.linspace(0, 2 * PI, 17)], .26, 4, 16, 8, close=False).paint(GOLD))
        for i in range(n): a = i * 2 * PI / n; d = V(np.cos(a), 0, np.sin(a)); g.append(tube([V(0, y - .6, 0), d * r * .55 + V(0, y - 1.6, 0), d * r + V(0, y, 0)], .18, 3, 3, 8).paint(GOLD)); s.append(turned_body([(.3, .1), (.68, .9), (.08, 2.5)], 5, [0xFFF6D8, 0xFFE8A8, 0xFFFDF0], d * r + V(0, y, 0))); s.append(turned_body([(.03, -.3), (.34, -1.2), (.05, -2.0)], 4, 0xD8F4FF, d * r * .97 + V(0, y, 0)))
    return joined(*g), joined(*s)

CORR = (START[6], START[7])
def corridor():
    """A corridor that turns over on its way: its floor becomes a wall, and then the roof. The snow goes through its middle."""
    a, b = CORR[0] + 6, CORR[1] - 3; fars = np.arange(a, b + 1, 5.5); R = 21.0; roll = lambda f: PI * step(a + 14, b - 24, f); mid = [at(f, 0, 9) for f in fars]
    def spot(f, x, y): c, s = np.cos(roll(f)), np.sin(roll(f)); return at(f, x * c - y * s, 9 + x * s + y * c, False)
    sides = [((R, -R), (R, R)), ((-R, R), (-R, -R))]; paper, floor, gold_, shine, leaves = [], [], [], [], []
    for (x0, y0), (x1, y1) in sides:
        g = np.linspace(0, 1, 5); q = [[spot(f, x0 + (x1 - x0) * k, y0 + (y1 - y0) * k) for k in g] for f in fars]; v = (1 - g) if y0 < 0 else g; m = net(q, mid, [((f - a) / 24, .999 * w + .0005) for f in fars for w in v], True); m.c[:] = rgb(0xFFF0E0); m.v = np.tile(.62 + .38 * np.sin(g * PI), len(fars)); paper.append(m)
    g = np.linspace(-R, R, 7); q = [[spot(f, x, -R) for x in g] for f in fars]; m = net(q, mid, [(x / 14, (f - a) / 14) for f in fars for x in g], True); m.v = np.tile(np.interp(np.abs(g), [0, R], [1, .6]), len(fars)); floor.append(m); m = net([[spot(f, x, R) for x in g] for f in fars], mid, [(.1, .1) for f in fars for x in g], True); m.c = np.tile(mix(0xF8DCB4, 0x9C5C48, np.abs(g) / R), (len(fars), 1)); floor.append(m)
    m = net([[spot(f, x, -R + .5) for x in (-7, 0, 7)] for f in fars], mid, None, True); m.c[:] = rgb(VELVET); gold_.append(m)
    for x in (-7, 7): gold_.append(tube([spot(f, x, -R + .5) for f in fars], .45, 4, len(fars), 8, close=False).paint(GOLD))
    for x, y in ((R, R), (-R, R), (R, -R), (-R, -R)): gold_.append(tube([spot(f, x * .985, y * .985) for f in fars], 1.0, 5, len(fars), 8, close=False).paint(GOLD if y > 0 else WOOD))
    doors = []
    for i, f in enumerate(np.arange(a + 14, b - 10, 19.0)):
        for s in (-1, 1):
            f_ = f + (0 if s > 0 else 9); o = spot(f_, s * (R - .25), -R + .6); up = unit(spot(f_, s * (R - .25), 0) - o); ahead = unit(spot(f_ + 2, s * (R - .25), -R) - spot(f_ - 2, s * (R - .25), -R)); ahead = unit(ahead - up * (ahead @ up)); right = -s * ahead if np.cross(-s * ahead, up) @ (spot(f_, 0, -R + .6) - o) > 0 else s * ahead; shine.append(pane(o, right, up, i % 4, 9.4, 17)); n = np.cross(right, up); gold_.append(tube([o + right * 5.1, o + right * 5.1 + up * 12] + [o + right * 5.1 * np.cos(t) + up * (12 + 5.1 * np.sin(t)) for t in np.linspace(0, PI, 9)[1:-1]] + [o - right * 5.1 + up * 12, o - right * 5.1], .7, 5, 12, 8, close=False).paint(GOLD)); doors.append((f_, o + n * .5 - right * 4.7, right, up, n))
        for x in (-R * .5, R * .5): o = spot(f + 5, x, R); up = unit(spot(f + 5, x, 0) - o); shine.append(turned_body([(.3, 0), (2.2, -.8), (2.5, -2.0), (1.5, -3.2), (.2, -3.6)], 8, 0xFFE8B0)); m = shine[-1]; ax = V(0, -1, 0); z = up; k = np.cross((0, 0, 1), z); k = unit(k) if np.linalg.norm(k) > .1 else V(1, 0, 0); m.p = m.p @ np.array([k, -z, np.cross(k, -z)]) + o; m.n = m.n @ np.array([k, -z, np.cross(k, -z)])
    for f in (a, b):
        c = [spot(f, x, y) for x, y in ((-R - 1, -R - 1), (R + 1, -R - 1), (R + 1, R + 1), (-R - 1, R + 1), (-R - 1, -R - 1))]; [gold_.append(tube([p, q], 2.2, 7, 2, 8).paint(CREAM)) for p, q in zip(c[:-1], c[1:])]
    # Its outside: the wall of the hotel.
    [bulb(m) for m in shine if len(m.f) != 6]; q = [[spot(f, x, y) for x, y in ((-R - 2, -R - 2), (R + 2, -R - 2), (R + 2, R + 2), (-R - 2, R + 2), (-R - 2, -R - 2))] for f in fars]; m = net(q, mid, [(k * 5, (f - a) / 9) for f in fars for k in range(5)]); m.uv = m.uv[:, ::-1]; m.c[:] = rgb(IVORY) * .9; return joined(*paper), joined(*floor), joined(*gold_), joined(*shine), m, doors
def leaf():
    """A door that turns on its left side: 9.4 m wide and 16.6 m high. Its hinge is at (0, 0, 0), and its front looks to +z."""
    w, h, r = 9.4, 16.6, 4.7; s = h - r; q = [(0, 0), (w, 0), (w, s)] + [(w / 2 + r * np.cos(t), s + r * np.sin(t)) for t in np.linspace(0, PI, 9)[1:-1]] + [(0, s)]; front = Mesh([(w / 2, h / 2, .35)] + [(x, y, .35) for x, y in q], [(0, i + 1, (i + 1) % len(q) + 1) for i in range(len(q))], [(0, 0, 1)] * (len(q) + 1)); back_ = front.copy(); back_.p[:, 2] = -.35; back_.n = -back_.n; back_.f = back_.f[:, ::-1]; edge = net([[(x, y, z) for x, y in q + q[:1]] for z in (-.35, .35)], (w / 2, h / 2, 0)).flat(); parts = [front, back_, edge]
    for m in parts: m.paint(0x2C7C80)
    for z in (.42, -.42):
        for x, y, a, b in ((w * .28, 3.2, 1.5, 2.1), (w * .72, 3.2, 1.5, 2.1), (w * .28, 9.4, 1.5, 3.2), (w * .72, 9.4, 1.5, 3.2)): m = net([[(x + (a + k) * i, y + (b + k) * j, z + d) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1), (-1, -1))] for k, d in ((0, 0), (-.25, .2 * np.sign(z)), (-.5, 0))], None); m = m.flat(); (m.n[:, 2].sum() * z < 0) and (setattr(m, "f", m.f[:, ::-1]), setattr(m, "n", -m.n)); parts.append(m.paint(GOLD))
    parts += [turned_body([(.1, -.9), (.62, -.6), (.75, 0), (.62, .6), (.1, .9)], 8, GOLD).move((w - 1.1, 6.6, 0)), net([[(w - 1.1 + .25 * i, 6.6 + .25 * j, z) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1), (-1, -1))] for z in (-1, 1)], (w - 1.1, 6.6, 0)).paint(GOLD)]; m = joined(*parts); return m

BALL = ((START[9] + START[10]) / 2 + 3, 178.0, 54.0)
def ballroom():
    """A round hall that rolls around the riders. Its axis is z, and the snow goes through its middle."""
    _, L, R = BALL; n = 16; a = np.linspace(0, 2 * PI, n + 1) + PI / n; zz = np.linspace(-L / 2, L / 2, 9); parts = dict(paper=[], floor=[], gold=[], shine=[]); hyp = R / np.cos(PI / n)
    # Four sides of the sixteen belong to the floor, four to the roof, and four to each wall.
    ang = lambda k: (k + .5) * 2 * PI / n
    for k in range(n):
        u0, u1 = ang(k), ang(k + 1); kind = ((k + 2) // 4) % 4; mid = (u0 + u1) / 2; rows = [[(hyp * np.cos(u) * r, hyp * np.sin(u) * r, z) for u in (u0, u1) for r in [1]] for z in zz]
        if kind in (0, 2): m = net(rows, (0, 0, 0), [(z / 24, v) for z in zz for v in ((k + 2) % 4 / 4, ((k + 2) % 4 + 1) / 4)], True); m.uv[:, 1] = (1 - m.uv[:, 1]) if kind == 0 else m.uv[:, 1]; m.uv[:, 1] = .001 + .998 * m.uv[:, 1]; m.c[:] = rgb(0xFFF2E4); parts["paper"].append(m)
        elif kind == 3: m = net(rows, (0, 0, 0), [(z / 20, i * 1.05 + k * 1.05) for z in zz for i in (0, 1)], True); parts["floor"].append(m)
        else: m = net(rows, (0, 0, 0), None, True); m.c[:] = rgb(0x3E6CA8); m.uv[:] = 0; parts["gold"].append(m)
        parts["gold"].append(tube([(hyp * np.cos(u0) * .985, hyp * np.sin(u0) * .985, z) for z in (-L / 2, 0, L / 2)], .8, 5, 2, 8, close=False).paint(GOLD if kind != 3 else WOOD))
    for z in np.linspace(-L / 2 + 6, L / 2 - 6, 6): parts["gold"].append(tube([(hyp * np.cos(u) * .975, hyp * np.sin(u) * .975, z) for u in a], 1.3, 5, 16, 8, close=False).paint(CREAM))
    for i, z in enumerate(np.linspace(-L / 2 + 19, L / 2 - 19, 6)):
        for s in (1, -1): o = V(s * R * .965, -13, z); parts["shine"].append(pane(o, (0, 0, s), (0, 1, 0), (i + (s > 0)) % 4, 14, 30)); parts["gold"].append(tube([o + V(0, 0, 7.6), o + V(0, 22, 7.6)] + [o + V(0, 22.5 + 7.6 * np.sin(t), 7.6 * np.cos(t)) for t in np.linspace(0, PI, 9)[1:-1]] + [o + V(0, 22, -7.6), o + V(0, 0, -7.6)], .8, 6, 18, 8, close=False).paint(GOLD))
    # Stars of gold on the roof, and tables with cloth and flowers on the floor.
    for i in range(40): k = np.random.default_rng(i); u = PI / 2 + k.uniform(-.6, .6); z = k.uniform(-L / 2, L / 2); o = V(np.cos(u) * R * .985, np.sin(u) * R * .985, z); q = turned_body([(0.02, -.2), (.9, 0), (.02, .2)], 5, 0xFFF0B8).move(o); parts["shine"].append(q)
    y = -R * .99
    for i in range(6):
        o = V((-21, 19)[i % 2], y, -62 + 25 * i); cloth = turned_body([(6.4, 0), (5.6, 3.4), (5.3, 6.0), (5.2, 6.3), (.1, 6.4)], 12, [0xE8D0C0, 0xFFF4E8, 0xFFFAF0, 0xFFFAF0, 0xFFFAF0]); cloth.p[:, [0, 2]] *= (1 + .05 * np.cos(np.arctan2(cloth.p[:, 2], cloth.p[:, 0]) * 8))[:, None]; parts["gold"].append(cloth.move(o)); parts["gold"].append(turned_body([(.8, 6.4), (.5, 7.2), (.9, 8.4), (1.0, 8.6)], 6, GOLD).move(o)); parts["shine"].append(turned_body([(1.0, 8.4), (2.2, 9.6), (1.6, 11), (.1, 11.6)], 7, [0x3C9C70, 0xFF6A88, 0xFFA0A8, 0xFFD8D0]).move(o))
    # Both ends, with a round gate, and the outside.
    for z, way in ((-L / 2, -1), (L / 2, 1)):
        q = [[(np.cos(u) * r, np.sin(u) * r, z) for u in a] for r in (25, 38, hyp)]; inner = net(q); inner.c = np.repeat([rgb(0xFFF0E0), rgb(0xE88C70), rgb(0xA84450)], n + 1, 0); inner.uv[:] = 0
        if (inner.n[:, 2] * way).sum() > 0: inner.f, inner.n = inner.f[:, ::-1], -inner.n
        outer = inner.copy(); outer.p[:, 2] += way * 3; outer.f, outer.n = outer.f[:, ::-1], -outer.n; outer.c = np.repeat([rgb(CREAM), rgb(IVORY), rgb(0xE0B090)], n + 1, 0); parts["gold"] += [inner, outer]
        for r, t in ((25, 2.4), (hyp, 2.2), (32, .8)): parts["gold"].append(tube([(np.cos(u) * r, np.sin(u) * r, z + way * 1.5) for u in np.linspace(0, 2 * PI, 25)], t, 7, 24, 8, close=False).paint(GOLD if r != 32 else VELVET))
        for k in range(16): u = k * PI / 8; o = V(np.cos(u) * 43, np.sin(u) * 43, z + way * 3.2); parts["shine"].append(turned_body([(.1, -.6), (2.2, 0), (.1, .6)], 8, 0xFFE8A8).move(o, 1, 0, PI / 2))
    out = net([[(hyp * 1.04 * np.cos(u), hyp * 1.04 * np.sin(u), z) for u in a] for z in np.linspace(-L / 2 - 1, L / 2 + 1, 7)], (0, 0, 0), [(k, z / 9 / 1) for z in np.linspace(-L / 2, L / 2, 7) for k in np.linspace(0, 36, n + 1)]); out.uv = out.uv[:, ::-1]; out.c[:] = rgb(IVORY); lamps = []
    for k in range(0, n):
        for z in np.linspace(-L / 2 + 14, L / 2 - 14, 6): u = ang(k) + PI / n; o = V(np.cos(u), np.sin(u), 0); parts["shine"].append(pane(o * (R * 1.045) - V(0, 0, 0) + V(0, 0, z), (0, 0, 1) if False else np.cross(V(0, 0, 0) + V(-np.sin(u), np.cos(u), 0), o), V(-np.sin(u), np.cos(u), 0), (k + int(z)) % 4, 7, 10))
    [bulb(m) for m in parts["shine"] if len(m.f) != 6]
    return {k: joined(*v) for k, v in parts.items()}, out
def chair():
    g = [solid(lambda p: smin(.25, box(p, (0, 2.6, 0), (1.5, .45, 1.5), .35), box(turned(p - V(0, 2.8, 1.4), .12, 0), (0, 2.6, 0), (1.45, 2.6, .28), .28)), (-2, 1.5, -2), (2, 9, 3), .28, 110)]; g[0].c = mix(VELVET, 0xE8606C, .5 + .5 * g[0].n[:, 1]); g += [tube([(x, 2.4, z), (x * 1.12, 0, z * 1.15)], [.24, .14], 4, 1).paint(GOLD) for x in (-1.2, 1.2) for z in (-1.2, 1.2)]; return joined(*g)
def window():
    """The great window at the end: a piece of wall with an open frame, and curtains in the wind. The way goes out through it."""
    f = START[10] + 18; o = at(f, 0, -5); z = unit(at(f + 3) * V(1, 0, 1) - at(f) * V(1, 0, 1)); x = V(z[2], 0, -z[0]); up = V(0, 1, 0); w, s = 21.0, 26.0; t = np.linspace(0, PI, 13); arch = [(w, 0), (w, s * .5)] + [(w * np.cos(u), s + w * np.sin(u)) for u in t] + [(-w, s * .5), (-w, 0)]; rim = [(w * 2.1, -14), (w * 2.15, 13)] + [(w * 2.0 * np.cos(u) * (1 + .1 * np.sin(u * 9)), s + 4 + w * 1.5 * np.sin(u) * (1 + .12 * np.cos(u * 7))) for u in t] + [(-w * 2.15, 13), (-w * 2.0, -14)]; P = lambda p, d=0: o + x * p[0] + up * p[1] + z * d; walls, gold_, cloth = [], [], []
    for d, way in ((-1.6, -1), (1.6, 1)):
        m = net([[P(p, d) for p in arch], [P(p, d) for p in rim]]); q = m.p - o; m.uv = np.stack([q @ x / 24, 1 - np.clip((q[:, 1] + 14) / 78, .001, .999)], -1) if way < 0 else np.stack([q @ x / 9, -q[:, 1] / 9], -1)
        if (m.n @ z).mean() * way < 0: m.f, m.n = m.f[:, ::-1], -m.n
        m.c[:] = rgb(0xFFF0E0 if way < 0 else IVORY); walls.append(m)
    m = net([[P(p, d) for p in rim] for d in (-1.6, 1.6)], o + up * 20); m.c[:] = rgb(0xB08070); gold_.append(m); m = net([[P(p, d) for p in arch] for d in (-1.6, 1.6)], o + up * 20, None, True); m.c[:] = rgb(CREAM); gold_.append(m)
    for d, r, k in ((-2.2, 1.5, 1.05), (2.2, 1.5, 1.05), (-2.6, .6, 1.17)): gold_.append(tube([P((a * k, b * (1.02 if b > s else 1)), d) for a, b in arch], r, 7, 34, 8, close=False).paint(GOLD if r > 1 else CREAM))
    gold_.append(tube([P((k, s + w * 1.18), -5) for k in (-w * 1.5, 0, w * 1.5)], .8, 7, 4, 8).paint(GOLD))
    for q in (-1, 1):
        g = []
        for i, h in enumerate(np.linspace(0, 1, 9)): g.append([P((q * (w * 1.42 - (w * .62) * u * (1 - .72 * np.sin(h * PI * .9))), s + w * 1.15 - h * 48), -5 + 1.5 * np.sin(u * 16) * (.4 + .6 * h) + 9 * h * h * u) for u in np.linspace(0, 1, 13)])
        m = net(g); m.c = mix(0x8A1430, 0xE84058, .5 + .5 * np.tile(np.cos(np.linspace(0, 1, 13) * 16 + 1.2), 9)); cloth.append(m)
    return joined(*walls[:1]), joined(*walls[1:]), joined(*gold_), joined(*cloth)
def casement():
    """One half of the open window, with its bars and its glass. Its hinge is at (0, 0, 0). It is 21 m wide."""
    w, s = 20.0, 26.0; t = np.linspace(0, PI / 2, 8); q = [(0, 0), (w, 0), (w, s + w)] + [(w - w * np.sin(u) if False else w - w * np.cos(k), s + w * np.sin(k)) for k in t[::-1][1:] for u in [k]]; g = [tube([(*a, 0), (*b, 0)], .8, 6, 1, 8).paint(CREAM) for a, b in zip(q, q[1:] + q[:1])]
    for y in (9, 18, 27, 36): x0 = 0 if y < s else w - np.sqrt(max(0, w * w - (y - s) ** 2)); g.append(tube([(x0, y, 0), (w, y, 0)], .45, 5, 1, 8).paint(CREAM))
    for x in (w / 3, 2 * w / 3): g.append(tube([(x, 0, 0), (x, s + np.sqrt(w * w - (w - x) ** 2), 0)], .45, 5, 1, 8).paint(CREAM))
    return joined(*g)

def pool():
    """The rim of the empty pool that the pipe is: tiles on the edge, ladders, and lamps under it."""
    a, b = START[13] + 6, START[14] - 3; fars = np.arange(a, b + 1, 6.0); tiles, trim = [], []
    for s in (-1, 1):
        q = [[at(f, s * 22.6, 6.6), at(f, s * 21.6, 10.4), at(f, s * 23.0, 11.4), at(f, s * 31, 11.2), at(f, s * 31.6, 9.4), at(f, s * 28, -9), at(f, s * 16, -17)] for f in fars]; m = net(q, [at(f, s * 25, 2) for f in fars], [((f - a) / 9, k) for f in fars for k in (0, .3, .5, 1, 1.2, 2.8, 4)]); m.v = np.tile([.8, 1, 1, 1, .9, .7, .5], len(fars)); tiles.append(m); trim.append(tube([at(f, s * 21.9, 11.0) for f in fars], .8, 6, len(fars), 8).paint(CREAM))
        for f in np.arange(a + 20, b - 10, 45): trim += [tube([at(f + k, s * 24.4, 11), at(f + k, s * 23.8, 15), at(f + k, s * 21.8, 15.8), at(f + k, s * 20.2, 12.4), at(f + k, s * 19.4, 5)], .42, 5, 8, 8).paint(0xF0F4FF) for k in (-1.4, 1.4)]
    q = [[at(f, 16 * k, -17) for k in (-1, 0, 1)] for f in fars]; m = net(q, [at(f, 0, 0) for f in fars], [((f - a) / 9, k) for f in fars for k in (0, 2, 4)]); m.v[:] = .5; tiles.append(m); return joined(*tiles), joined(*trim)
def lake():
    """A pool that hangs upside down: a frame of tiles, and water that stays in it."""
    W, D = 34.0, 20.0; poly = [(-W, -D), (W, -D), (W, D), (-W, D)]; t = [moulding(poly, [(0, 0), (4, 0), (4.4, 1.5), (3, 13), (-6, 17)], CREAM), moulding(poly, [(0, 9), (0, 0)], CREAM)]; t[0].uv = np.stack([t[0].p[:, 0] + t[0].p[:, 2], t[0].p[:, 1]], -1) / 9; t[1].f = t[1].f[:, ::-1]; t[1].n = -t[1].n; t[1].uv = np.stack([t[1].p[:, 0] + t[1].p[:, 2], t[1].p[:, 1]], -1) / 9; top = net([[(x, 17, z) for x in (-W + 6, W - 6)] for z in (-D + 6, D - 6)], (0, 0, 0)); top.s[:] = 1; g = [[(x, 2.4 + .9 * np.sin(x * .3) * np.cos(z * .35), z) for x in np.linspace(-W, W, 13)] for z in np.linspace(-D, D, 9)]; w = net(g, (0, 40, 0)); k = .5 + .5 * np.sin(w.p[:, 0] * .5 + np.sin(w.p[:, 2] * .4) * 2); w.c = mix(0x1CB0C4, 0xB8FFF4, k); return joined(*t, top), w
def swan():
    """A swan of air for the pool, 9 m long."""
    m = solid(lambda p: smin(.5, ring(p, (0, 0, 0), (0, 1, 0), 3.0, 1.15), path(p, [(0, .4, 3.4), (0, 2.6, 4.6), (0, 4.8, 3.8), (0, 6.0, 2.6), (0, 5.8, 3.9)], [.9, .75, .65, .7, .72], .3), ball(p, (0, 5.75, 4.2), (.95, .85, 1.1)), ball(p, (0, 1.2, -3.8), (1.2, .8, 1.5))), (-4.6, -1.5, -5.6), (4.6, 7.4, 6.2), .3, 560); m.c = mix(0xFFB8CC, 0xFFFFFF, .5 + .5 * m.n[:, 1]); b = tube([(0, 5.6, 5.0), (0, 5.4, 6.0), (0, 5.1, 6.6)], [.42, .26, .04], 6, 3).paint(0xFF8A30); e = [turned_body([(.02, -.1), (.2, 0), (.02, .1)], 6, 0x201838).move((s * .82, 6.05, 4.7), 1, 0, 0) for s in (1, -1)]; return joined(m, b, *e)
def piano():
    """A grand piano, 9 m long, with an open lid."""
    out = [(-2.6, 3.6), (2.6, 3.6), (2.6, .6), (1.9, -1.2), (1.2, -3.4), (.2, -4.6), (-1.4, -4.8), (-2.4, -4.0), (-2.6, -2.0)]; body = net([[(x, y, z) for x, z in out + out[:1]] for y in (2.6, 4.2)], (0, 3.4, 0)).flat(); top = Mesh([(0, 4.2, 0)] + [(x, 4.2, z) for x, z in out], [(0, (i + 1) % 9 + 1, i + 1) for i in range(9)], [(0, 1, 0)] * 10); top.n[:, 1] = 1; low = top.copy(); low.p[:, 1] = 2.6; low.n = -low.n; low.f = low.f[:, ::-1]; [m.paint(0x241A34) for m in (body, low)]; top.paint(0xE0A040)
    if np.cross(top.p[top.f[0, 1]] - top.p[top.f[0, 0]], top.p[top.f[0, 2]] - top.p[top.f[0, 0]])[1] < 0: top.f, low.f = top.f[:, ::-1], low.f[:, ::-1]
    lid = []
    for d in (0, .18): m = Mesh([(x + 0 * z, 4.3 + d + (x + 2.6) * 0, z) for x, z in out], [(0, i, i + 1) for i in range(1, 8)], [(0, 1, 0)] * 9); q = m.p.copy(); a = 1.0; m.p = np.stack([-2.6 + (q[:, 0] + 2.6) * np.cos(a), q[:, 1] + (q[:, 0] + 2.6) * np.sin(a), q[:, 2]], -1); m.n[:] = V(-np.sin(a), np.cos(a), 0) * (1 if d else -1); m.f = m.f if (np.cross(m.p[1] - m.p[0], m.p[2] - m.p[0]) @ m.n[0]) > 0 else m.f[:, ::-1]; lid.append(m.paint(0x3A2A54))
    keys = net([[(x, 3.4 + .0, z) for x in (-2.4, 2.4)] for z in (3.6, 4.7)], (0, 0, 4)).paint(0xFFFAF0); bed_ = net([[(x, y, z) for x, z in ((-2.6, 3.5), (-2.6, 4.9), (2.6, 4.9), (2.6, 3.5))] for y in (2.6, 3.3)], (0, 3, 3)).flat().paint(0x241A34); black = [net([[(x + d, 3.55, z) for d in (-.09, .09)] for z in (3.7, 4.3)], (0, 0, 4)).paint(0x181020) for x in np.arange(-2.2, 2.3, .34) if int((x + 2.2) / .34) % 7 not in (2, 6)]; prop = tube([(1.6, 4.2, 1), (.6, 9.2, 1)], .08, 4, 1).paint(GOLD); feet = [tube([(x, 2.7, z), (x, .3, z), (x, 0, z)], [.36, .2, .3], 6, 3).paint(0x241A34) for x, z in ((-2, 3), (2, 3), (-.8, -3.8))]; return joined(body, top, low, *lid, keys, bed_, *black, prop, *feet)
def room(kind):
    """A room with three walls, as if someone opened a doll's house. 16 m wide."""
    W, H, D = 16.0, 11.0, 13.0; paper, dark = ((0xE8788C, 0xF6B0B0), (0x3C98A0, 0x8CD4CC), (0xE8A850, 0xF8D898))[kind]; out = []
    def slab(low, high, c, hollow=None): lo, hi = V(*low), V(*high); m = solid(lambda p: box(p, (lo + hi) / 2, (hi - lo) / 2, .25), lo - .6, hi + .6, max((hi - lo).max() / 40, .28), 60); m.c = np.broadcast_to(rgb(c), m.p.shape).copy() if not callable(c) else c(m); return m
    def quad(a, b, c, d, col): m = Mesh([a, b, c, d], [(0, 1, 2), (0, 2, 3)], np.broadcast_to(unit(np.cross(V(*b) - V(*a), V(*c) - V(*a))), (4, 3)).copy()); m.paint(col); return m
    n = 8
    for i in range(n): # stripes of paper on three walls
        x0, x1 = -W / 2 + W * i / n, -W / 2 + W * (i + 1) / n; c = paper if i % 2 else dark; out.append(quad((x0, 0, -D / 2), (x1, 0, -D / 2), (x1, H, -D / 2), (x0, H, -D / 2), c))
        z0, z1 = -D / 2 + D * i / n, -D / 2 + D * (i + 1) / n; out += [quad((-W / 2, 0, z1), (-W / 2, 0, z0), (-W / 2, H, z0), (-W / 2, H, z1), c), quad((W / 2, 0, z0), (W / 2, 0, z1), (W / 2, H, z1), (W / 2, H, z0), c)]
    shell = moulding([(-W / 2, -D / 2), (-W / 2, D / 2), (W / 2, D / 2), (W / 2, -D / 2)], [(-6, -2.4), (.8, -1.2), (.8, 0), (0, 0)], 0xA87860); k = moulding([(-W / 2, -D / 2), (-W / 2, D / 2), (W / 2, D / 2), (W / 2, -D / 2)], [(.8, 0), (.8, H + .5), (0, H + .5), (0, H)], CREAM); k.cut(lambda p: np.where((p[:, 2] > D / 2 - .1), -1, 1)); out += [shell, k, quad((-W / 2, 0, D / 2 + .8), (W / 2, 0, D / 2 + .8), (W / 2, 0, -D / 2), (-W / 2, 0, -D / 2), WOOD), quad((-5, .12, 5), (5, .12, 5), (5, .12, -4), (-5, .12, -4), (0x2A8A8E, VELVET, 0x7A3A78)[kind])]; rim = [(-W / 2 - .8, H + .5, D / 2), (-W / 2 - .8, H + .5, -D / 2 - .8), (W / 2 + .8, H + .5, -D / 2 - .8), (W / 2 + .8, H + .5, D / 2)]; s = tube(rim[:2], .8, 6, 2).add(tube(rim[1:3], .8, 6, 2), tube(rim[2:], .8, 6, 2)); s.paint(CREAM); s.s = step(.2, .6, s.n[:, 1]); out.append(s); out.append(pane((0 if kind else -4.6, 3.4, -D / 2 + .1), (1, 0, 0), (0, 1, 0), 0, 3.2, 5.4).paint(0xFFE2A0).shine(1))
    lamp = [turned_body([(.8, 0), (.2, .3), (.15, 3.4), (.15, 4)], 6, GOLD), turned_body([(1.5, 3.8), (.8, 5.6), (.1, 5.7)], 8, 0xFFF0B0).shine(1)]
    if kind == 0: out += [solid(lambda p: smin(.3, box(p, (2.6, 1.5, -2.2), (2.8, .9, 4), .5), box(p, (2.6, 3.2, -6), (3.1, 2.6, .4), .5)), (-.8, .3, -6.8), (6, 6.2, 2.2), .3, 220).paint(lambda p, m: np.where((p[:, 2] < -5.4)[:, None], rgb(WOOD), np.where((p[:, 2] > -3.6)[:, None], rgb(0xF6F0FF), rgb(0xFFB040)))), *[l.move((-2.2, 0, -4.6)) for l in lamp]]
    if kind == 1: out += [solid(lambda p: smax(.2, ball(p, (1.5, 2.2, -1), (4.4, 2.4, 2.4)), p[..., 1] - 3.2, -ball(p, (1.5, 3.1, -1), (3.7, 1.9, 1.8))), (-3.4, -.4, -3.8), (6.2, 3.8, 1.8), .3, 300).paint(0xFFFCF4), solid(lambda p: smin(.2, *[ball(p, (1.5 + x, 3.1 + y, -1 + z), r) for x, y, z, r in ((-2, 0, 0, 1.0), (-.8, .4, .5, 1.1), (.6, .2, -.4, 1.0), (1.8, .1, .3, 1.1), (0, .9, 0, .8), (2.6, .5, 0, .7))]), (-2.4, 1.6, -3.4), (5.4, 5.4, 1.4), .3, 200).paint(0xD8F4FF), *[l.move((-5.4, 0, -4)) for l in lamp]]
    if kind == 2: out += [solid(lambda p: smin(.35, box(p, (0, 1.4, -2.4), (3.6, .9, 1.7), .6), box(p, (0, 2.9, -3.9), (3.8, 1.9, .7), .6), box(p, (-3.7, 2.2, -2.4), (.7, 1.2, 1.8), .5), box(p, (3.7, 2.2, -2.4), (.7, 1.2, 1.8), .5)), (-5, 0, -5.2), (5, 5.4, .2), .3, 240).paint(0xC02440), *[l.move((6, 0, -3)) for l in lamp], turned_body([(1.8, 1.9), (1.8, 2.2), (.1, 2.2)], 8, WOOD).move((0, 0, 2.6)), turned_body([(.8, 0), (.2, .3), (.2, 2)], 6, GOLD).move((0, 0, 2.6))]
    m = joined(*out); m.s[m.s < .5] = 0; return m
def small():
    """Things that stand beside the way: a brass post with a rope, a street lamp, trees cut like balls, and a trunk."""
    post = joined(turned_body([(.62, -.2), (.62, .1), (.2, .3), (.11, .5), (.11, 1.9), (.2, 2.0)], 7, GOLD), turned_body([(.04, 1.95), (.3, 2.2), (.3, 2.45), (.04, 2.7)], 7, 0xFFE09A)); lamp = joined(turned_body([(.7, -.5), (.7, .3), (.34, .8), (.2, 1.6), (.16, 6.6), (.4, 7.0)], 7, 0x2C4A6A), *[tube([(0, 6.0, 0), (s * .9, 6.4, 0), (s * 1.35, 7.1, 0)], .11, 5, 4).paint(0x2C4A6A) for s in (1, -1)]); balls = joined(*[turned_body([(.05, -.7), (.5, -.45), (.68, 0), (.5, .45), (.05, .7)], 8, 0xFFE8B0).move(p).shine(1) for p in ((0, 7.9, 0), (1.35, 7.7, 0), (-1.35, 7.7, 0))]); lamp.add(balls)
    def bush(shape, low, high, seed): m = solid(shape, low, high, .28, 420); m.c = mix(0x1C5A4A, 0x5CB070, .5 + .5 * m.n[:, 1] + .5 * noise(m.p, .5, seed)); m.snow(.5, rough=.3, size=1.2); m.v = .6 + .4 * step(-1, .5, m.n[:, 1]); pot = turned_body([(.9, -.5), (1.3, 1.1), (1.5, 1.2), (1.5, 1.6), (1.1, 1.6)], 8, 0xE0905C); return joined(m, pot)
    one = bush(lambda p: smin(.1, ball(p, (0, 3.0, 0), 1.6), ball(p, (0, 5.4, 0), 1.2), ball(p, (0, 7.2, 0), .8), limb(p, (0, 1.4, 0), (0, 7, 0), .22, .2)) + .1 * noise(p, .8, 3), (-2.2, 1.2, -2.2), (2.2, 8.5, 2.2), 1); two = bush(lambda p: np.maximum(np.hypot(p[..., 0], p[..., 2]) - (1.7 - .22 * p[..., 1] + .32 * np.sin(p[..., 1] * 2.2 + np.arctan2(p[..., 2], p[..., 0]))) , 1.4 - p[..., 1]) + .1 * noise(p, .8, 4), (-2.4, 1.2, -2.4), (2.4, 8.4, 2.4), 2)
    case = solid(lambda p: smin(.08, box(p, (0, 1.0, 0), (1.9, 1.0, 1.1), .25), box(p, (.2, 2.6, .1), (1.4, .65, .9), .2)), (-2.3, -.3, -1.5), (2.3, 3.6, 1.5), .16, 220).flat(); k = case.p[case.f].mean(1); k = np.repeat(k, 3, 0); case.c = np.where((k[:, 1] > 1.98)[:, None], rgb(0xD8583C), rgb(0x9A5C34)); case = joined(case, *[tube([(x, .02, 1.16), (x, 1.98, 1.16), (x, 2.05, 0), (x, 1.98, -1.16), (x, .02, -1.16)], .17, 4, 10).paint(GOLD) for x in (-1.1, 1.1)]); case.snow(.7, size=1); return post, lamp, one, two, case

if __name__ == "__main__":
    want = [a for a in sys.argv[1:] if not a.endswith(".png")]; pic = [a for a in sys.argv[1:] if a.endswith(".png")]; every = not want; shown = []; sv = lambda m, n: tidy(m).save("m07_" + n, SNOW, SHADE)
    if every or "skins" in want: skins()
    if every or "tower" in want:
        for name, parts in (("tower", tower()), ("wing", building(12, 4, 6, 20, 0, 9))):
            for m, k in zip(parts, ("wall", "trim", "pane", "roof")): sv(m, f"{name}_{k}")
            shown.append(joined(*parts))
        sv(torn(96, 48, 34, 5), "root1"); sv(torn(108, 38, 26, 8, 500), "root2")
    if every or "hall" in want:
        s, p, g, l, v, o = hall(); sv(s, "steps"); sv(p, "hall"); sv(joined(g, v), "gilt"); sv(l, "lights"); sv(pillar(1.7, 34, CREAM, 8), "pillar"); sv(turned_body([(1.1, -1.5), (1.1, 3.4), (1.5, 3.8), (.9, 4.4), (.4, 5.2)], 8, CREAM), "newel"); sv(balcony(), "balcony"); sv(o, "hall_out"); d = great(); d.save("m07_great"); shown += [d, joined(s, p, g, l)]; g, l = chandelier(); sv(g, "lamp1"); sv(l, "lamp2")
    if every or "corridor" in want:
        p, f, g, l, o, doors = corridor(); sv(p, "way"); sv(joined(f), "way_floor"); sv(g, "way_gilt"); sv(l, "way_lights"); sv(o, "way_out"); leaf().save("m07_door"); shown.append(joined(p, f, g, l))
        print("doors:", ", ".join("(%.0f.0f32, b2d.V3 { x: %.1f, y: %.1f, z: %.1f }, b2d.V3 { x: %.3f, y: %.3f, z: %.3f }, b2d.V3 { x: %.3f, y: %.3f, z: %.3f })" % (f, *o, *u, *n) for f, o, r, u, n in doors))
    if every or "ball" in want:
        b, out = ballroom(); [sv(m, "ball_" + k) for k, m in b.items()]; sv(out, "ball_out"); a, o, g, c = window(); sv(a, "win_in"); sv(o, "win_out"); sv(g, "win_gilt"); sv(c, "curtain"); casement().save("m07_casement"); shown += [joined(*b.values()).move(turn=.4), joined(a, o, g, c)]
    if every or "pool" in want: t, r = pool(); sv(t, "pool"); sv(r, "pool_trim"); t, w = lake(); sv(t, "lake"); w.save("m07_water"); shown.append(t)
    if every or "small" in want:
        things = dict(swan=swan(), piano=piano(), room1=room(0), room2=room(1), room3=room(2), chair=chair()); things.update(zip(("post", "street", "bush1", "bush2", "case"), small())); [tidy(m).save("m07_" + k) for k, m in things.items()]; shown += list(things.values())
    if "sky" in want:
        # The painted sky, in a smaller file.
        f = DATA / "sky07.webp"; Image.open(f).convert("RGB").save(f, quality=66, method=6); print("sky", f.stat().st_size // 1024, "KB")
    if pic: look(pic[0], [m.move(turn=2.7) for m in shown], 520, 0, .3)
