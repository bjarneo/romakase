"""Storm Giants: the parts of a giant of ice, 165 m high, that the game puts together while it walks. Also shards of ice, a hut, a mast and a lantern.
Each part of a limb has its joint at (0, 0, 0) and goes down. The front is +z. Run it with names to make only a part:  map_09.py body limbs"""
from kit import *
SNOW, SHADE = 0xEEF5FF, 0x7F9CDC
DEEP, ICE, PALE = 0x1E4488, 0x4F93D8, 0xC4ECFF

def icy(m, tile=17, dark=0.0):
    """The paint of the ice: dark in its cracks, bright on its edges, and snow on all that looks up."""
    k = .42 + .30 * m.n[:, 1] + .22 * m.n[:, 2] + .34 * noise(m.p, 9, 5, 2) - dark; m.c = mix(mix(DEEP, ICE, np.clip(k * 1.7, 0, 1)), PALE, np.clip((k - .55) * 1.9, 0, 1)); m.snow(.52, rough=.28, size=5); return m.skin(tile)
def chisel(p, seed, k=1.0): return k * (1.5 * (ridges(p, 13, seed, 2) - .5) + .7 * noise(p, 5, seed + 3))
def spikes(p, list_, k=1.2): return smin(k, *[limb(p, a, b, r, s) for a, b, r, s in list_]) if len(list_) > 1 else limb(p, *list_[0])
def fir_(by, high, seed):
    """A small tree for his shoulders and his head. It shows how large he is."""
    m = None
    for i, (y, r) in enumerate(((.12, .34), (.36, .27), (.60, .18))):
        a = np.linspace(0, 2 * PI, 7); p = [(np.cos(t) * r * high, y * high, np.sin(t) * r * high) for t in a] + [(0, (y + .42) * high, 0)] * 7; q = sheet(np.array(p), 7)
        if (q.p * V(1, 0, 1) * q.n).sum() < 0: q.f, q.n = q.f[:, ::-1], -q.n
        q.c = np.repeat([rgb(0x1D4A5C), rgb(0x3F7F84)], 7, 0); q.uv = q.p[:, [0, 1]] / 9; q.s = np.repeat([.0, .85], 7); m = q if m is None else m.add(q)
    return m.move(by, 1.0, seed * 1.3)
SHOULDER, NECK = V(35, 47, -1), V(0, 57, 4)
def torso_shape(p):
    both = np.stack([np.abs(p[..., 0]), p[..., 1], p[..., 2]], -1)
    a = smin(5, box(p, (0, 2, 0), (15, 7, 10), 5), ball(p, (0, 19, 1), (20, 17, 14.5))); a = smin(4, a, box(p, (0, 40, 0), (25, 13, 13.5), 8), ball(p, (0, 47, -8), (27, 15, 13)))
    a = smin(3, a, ball(both, SHOULDER, (14, 12, 13)), box(both, (13.5, 41, 11), (10, 7.5, 5.5), 4)); a = smax(1.5, a, -ball(p, (0, 34, 17.5), (6.5, 7, 6)))
    a = smin(1.4, a, spikes(both, [((29, 52, -5), (38, 76, -9), 6.5, .5), ((20, 54, -9), (23, 80, -15), 6, .5), ((40, 50, -2), (55, 64, -4), 6, .5), ((9, 54, -13), (11, 72, -20), 5, .5), ((37, 46, 6), (47, 53, 12), 5, .6)]))
    a = smin(1.2, a, spikes(both, [((0, 0, 9), (0, -20, 11), 4.4, .4), ((6, 0, 9), (7, -15, 11), 4, .4), ((12, 0, 7), (13.5, -19, 8), 4, .4), ((17, 1, 1), (19, -14, 1), 4, .4), ((8, 0, -9), (9, -18, -11), 4.6, .4)])); return a + chisel(p, 3)
def torso():
    m = icy(solid(torso_shape, (-58, -23, -26), (58, 84, 26), 1.25, 4200)); far = icy(solid(torso_shape, (-58, -23, -26), (58, 84, 26), 1.7, 900)); return m.add(fir_((33, 57, 4), 10, 1), fir_((39, 55, 3), 7, 2), fir_((-34, 57, 2), 11, 3), fir_((-27, 56, 6), 7.5, 4)), far
def heart():
    """The light in his chest, and the cracks that it shines through."""
    g = [solid(lambda p: ball(p, (0, 34, 12.5), (5.2, 5.8, 4)), (-7, 26, 6), (7, 42, 18), .8, 220)]; dice = np.random.default_rng(4)
    for i in range(9):
        a = i * 2 * PI / 9 + .3; x, y, path_ = 0.0, 34.0, []
        for j in range(7):
            r = 6 + j * 3.1; x, y = np.cos(a) * r + dice.uniform(-1.6, 1.6), 34 + np.sin(a) * r * .9 + dice.uniform(-1.6, 1.6); z = np.linspace(34, -5, 160); d = torso_shape(np.stack([np.full(160, x), np.full(160, y), z], -1)[None, None])[0, 0]; hit = np.nonzero(d < 0)[0]
            if len(hit) == 0: break
            path_.append((x, y, z[hit[0]] + .12))
        if len(path_) > 3: g.append(limb_(path_, np.linspace(.75, .1, len(path_)), 4, len(path_)))
    m = g[0]; [m.add(q) for q in g[1:]]; return m.paint(lambda p, q: mix(0xFFF6D0, 0xFFB44A, np.clip(np.hypot(p[:, 0], p[:, 1] - 34) / 24, 0, 1)))
limb_ = tube
def head_shape(p):
    both = np.stack([np.abs(p[..., 0]), p[..., 1], p[..., 2]], -1)
    a = smin(3, box(p, (0, 13, 0), (10.5, 11, 10.5), 6), box(p, (0, 4, 4), (9.5, 6, 8), 4)); a = smin(1.6, a, ball(both, (7, 9.2, 9), (4.6, 3.8, 4))); a = smax(1.2, a, -ball(both, (5.0, 14.2, 13.4), (3.7, 3.2, 4.4)))
    a = smin(1.0, a, limb(p, (0, 16, 11), (0, 10.2, 16.2), 1.9, 3.3), limb(both, (1.4, 19.2, 13.2), (12, 20.6, 8.5), 2.9, 2.0))
    a = smin(1.0, a, limb(both, (1.2, 6.8, 14.8), (7, 5.0, 14.2), 2.7, 2.2), limb(both, (7, 5.0, 14.2), (13.2, 9.2, 10), 2.2, .5))
    a = smin(1.2, a, spikes(both, [((0, 2, 11), (0, -21, 14), 4.4, .4), ((4.6, 2, 11), (5.6, -16, 13.5), 4.0, .4), ((8.8, 3, 8.6), (10.6, -12, 10.4), 3.6, .4), ((11, 6, 4), (14, -6, 5), 3.2, .4)]))
    return smin(1.4, a, spikes(both, [((0, 22, 0), (0, 35, -8), 5, .5), ((6, 21, -1), (11, 33, -8), 4.6, .5), ((10.5, 16, -2), (18, 24, -8), 4, .5), ((7, 14, -9), (11, 18, -20), 4.4, .5)])) + chisel(p, 8, .42)
def head():
    q = (-20, -23, -22), (20, 37, 21); m = icy(solid(head_shape, *q, .78, 3600), 12); far = icy(solid(head_shape, *q, 1.2, 700), 12); return m.add(fir_((3, 25, 4), 7, 5), fir_((-4, 24.5, 3), 5.4, 6)), far
def eye():
    m = solid(lambda p: ball(p, (0, 0, 0), (2.7, 2.5, 1.7)), (-3.4, -3.2, -2.4), (3.4, 3.2, 2.4), .42, 160); return m.paint(lambda p, q: mix(0xFFC24A, 0xFFFBE0, np.clip(1.25 - np.hypot(p[:, 0], p[:, 1]) / 2.4, 0, 1)))
def limbs():
    upper = lambda p: smin(2.5, limb(p, (0, 1, 0), (0, -34, 0), 10.5, 7.5), box(p, (1, -12, 0), (8.5, 9, 8.5), 3)) + chisel(p, 11)
    def fore(p):
        a = smin(2.5, limb(p, (0, 0, 0), (0, -32, 0), 8, 9), box(p, (0, -25, 0), (9, 9, 8.5), 3), ball(p, (0, 0, -1.5), (8.5, 8, 9))); a = smin(1.4, a, spikes(p, [((0, -8, -7), (0, 4, -21), 4.4, .5), ((0, -18, -8), (0, -8, -22), 4.4, .5)])); a = smin(1.6, a, box(p, (0, -41, 1), (7.6, 7, 4.8), 3))
        return smin(.8, a, *[path(p, [(x, -46, 1.5), (x * 1.12, -54, 3), (x * 1.12, -60, 6.5)], [2.6, 2.3, 1.7], .5) for x in (-6, -2, 2, 6)], path(p, [(7, -38, 2), (13, -44, 5), (14, -50, 8)], [2.8, 2.5, 1.8], .5)) + chisel(p, 14, .6)
    thigh = lambda p: smin(3, limb(p, (0, 2, 0), (0, -38, 0), 13, 10), box(p, (0, -16, 1), (10.5, 11, 10), 4)) + chisel(p, 17)
    shin = lambda p: smin(1.4, smin(2.5, limb(p, (0, 0, 0), (0, -39, 0), 10, 10.5), box(p, (0, 0, 5), (8, 7.5, 6), 3), box(p, (0, -27, 0), (11, 10, 11), 4)), spikes(p, [((0, 3, 9), (0, 15, 17), 4.6, .6), ((8, -20, 4), (17, -7, 7), 4, .5), ((-8, -20, 4), (-17, -7, 7), 4, .5)])) + chisel(p, 20)
    foot = lambda p: smin(1.2, box(p, (0, -1, 2), (10.5, 5.6, 13), 4.5), *[ball(p, (x, -2.4, 15.5 - .06 * x * x), (3.5, 4.0, 5)) for x in (-8.4, -2.8, 2.8, 8.4)]) + chisel(p, 23, .5)
    for name, fn, low, high, cell, n, few in (("arm1", upper, (-15, -46, -15), (15, 15, 15), 1.1, 560, 160), ("arm2", fore, (-16, -65, -25), (18, 13, 15), .95, 1500, 320), ("leg1", thigh, (-17, -52, -17), (17, 18, 17), 1.2, 640, 170), ("leg2", shin, (-20, -54, -17), (20, 18, 21), 1.2, 1000, 240), ("foot", foot, (-15, -9, -15), (15, 9, 24), .95, 700, 170)):
        for k, count in (("", n), ("_low", few)): m = icy(solid(fn, low, high, cell * (1 if k == "" else 1.4), count)); m.s = m.s * (.3 if "leg" in name else 1); m.save(f"m09_{name}{k}", SNOW, SHADE); shown.append(m)
def small():
    """What stands beside the way."""
    dice = np.random.default_rng(9)
    for n in (1, 2):
        q = [((dice.uniform(-1.5, 1.5), -1.5, dice.uniform(-1.5, 1.5)), (dice.uniform(-4, 4), dice.uniform(3.4, 9.5), dice.uniform(-3, 3)), dice.uniform(1.0, 1.7), .08) for _ in range(5 if n == 1 else 3)]; fn = lambda p: spikes(p, q, .25) + .16 * (ridges(p, 2, n, 2) - .5); m = solid(fn, (-6, -1.6, -5), (6, 11, 5), .24, 380); k = np.clip(m.p[:, 1] / 9, 0, 1); m.c = mix(mix(DEEP, ICE, k * 1.6), PALE, np.clip(k * 1.5 - .4 + .3 * m.n[:, 1], 0, 1)); m.snow(.8, size=1.5); m.skin(5).save(f"m09_shard{n}", SNOW, SHADE); m.copy().fewer(90).save(f"m09_shard{n}_far", SNOW, SHADE); shown.append(m)
    rock = solid(lambda p: smax(.5, ball(p, (0, .6, 0), (4.4, 3.4, 3.6)) + 1.7 * (ridges(p, 4, 6, 3) - .5), -p[..., 1] - 1), (-6, -1.4, -5), (6, 5.6, 5), .26, 340); rock.c = mix(0x222E52, 0x5C6C98, .5 + .5 * rock.n[:, 1] + .3 * noise(rock.p, 2, 4)); rock.snow(.45, size=2); rock.skin(7).save("m09_rock", SNOW, SHADE); rock.copy().fewer(80).save("m09_rock_far", SNOW, SHADE); shown.append(rock)
    def slab(low, high, c, r=.06): lo, hi = V(*low), V(*high); m = solid(lambda p: box(p, (lo + hi) / 2, (hi - lo) / 2, r), lo - .3, hi + .3, max((hi - lo).max() / 34, .1), 44); m.paint(c); return m
    # A hut on legs with warm windows. It is 9 m wide.
    hut = slab((-4.5, .6, -2.6), (4.5, 4.0, 2.6), 0xC8472E, .25); roof = solid(lambda p: box(turned(p - V(0, 4.3, 0), .0, 0), (0, 0, 0), (5.1, .42, 3.2), .35) + .1 * noise(p, 2, 3), (-5.8, 3.2, -4), (5.8, 5.4, 4), .3, 120).paint(0x3A4468); roof.s[:] = step(-.2, .3, roof.n[:, 1]); hut.add(roof, *[limb_([(x, .8, z), (x, -8, z)], [.22, .22], 5, 1).paint(0x2A3458) for x in (-3.8, 0, 3.8) for z in (-2, 2)], limb_([(3.2, 4.4, 1), (3.2, 7.4, 1)], [.28, .24], 6, 1).paint(0x2A3458))
    def lit(x, y, z, w, h, side=False): m = Mesh([(x, y + j * h, z + i * w) if side else (x + i * w, y + j * h, z) for i, j in ((-.5, 0), (.5, 0), (.5, 1), (-.5, 1))], [(0, 1, 2), (0, 2, 3), (0, 2, 1), (0, 3, 2)], [(1 if side else 0, 0, 0 if side else 1)] * 4); return m.paint(0xFFC860).shine(1)
    hut.add(*[lit(x, 1.7, z, 1.3, 1.3) for x in (-2.9, -.7, 1.5) for z in (2.66, -2.66)], *[lit(x, 1.7, 0, 1.8, 1.3, True) for x in (-4.56, 4.56)], slab((2.9, .7, 2.5), (4.0, 3.2, 2.72), 0x2A3458)); hut.save("m09_hut"); shown.append(hut)
    # A mast of steel, 30 m high, with a red lamp.
    legs = [(1.9, 1.9), (1.9, -1.9), (-1.9, -1.9), (-1.9, 1.9)]; mast = limb_([(1.9, -6, 1.9), (.5, 27, .5)], [.17, .13], 4, 1); [mast.add(limb_([(x, -6, z), (x * .26, 27, z * .26)], [.17, .13], 4, 1)) for x, z in legs[1:]]
    for i in range(6):
        a, b = 1 - .74 * i / 6, 1 - .74 * (i + 1) / 6
        for k in range(4): (x, z), (u, v) = legs[k], legs[(k + 1) % 4]; mast.add(limb_([(x * a, -3 + 5 * i, z * a), (u * b, 2 + 5 * i, v * b)], [.09, .09], 3, 1))
    mast.paint(0x46527E); mast.s = step(.2, .7, mast.n[:, 1] + mast.n[:, 0]) * .8; mast.add(solid(lambda p: ball(p, (0, 28, 0), .9), (-1.2, 26.8, -1.2), (1.2, 29.2, 1.2), .3, 60).paint(0xFF4030).shine(1)); mast.save("m09_mast"); shown.append(mast)
    # A lantern on a pole, for the edges of the way.
    pole = limb_([(0, -.6, 0), (0, 2.5, 0)], [.10, .08], 6, 1).paint(0x2A3458); pole.add(limb_([(0, 2.45, 0), (.0, 3.2, 0)], [.26, .26], 6, 1).paint(0xFFB040).shine(1), limb_([(0, 3.2, 0), (0, 3.5, 0)], [.36, .06], 6, 1).paint(0xDCE8FF)); pole.save("m09_pole"); shown.append(pole)
def bolt():
    """A flash of lightning, 100 m high, as a flat band that looks to -z and +z."""
    dice = np.random.default_rng(12); m = None
    def arm(a, b, w, n):
        nonlocal m
        a, b = V(*a), V(*b); t = np.linspace(0, 1, n); p = a + (b - a) * t[:, None]; p[1:-1, 0] += dice.uniform(-1, 1, n - 2) * np.linalg.norm(b - a) / n * 1.0; k = w * (1 - .75 * t); q = sheet(np.stack([p - V(1, 0, 0) * k[:, None], p + V(1, 0, 0) * k[:, None]], 1).reshape(-1, 3), 2); m = q if m is None else m.add(q); return p
    p = arm((0, 100, 0), (6, 0, 0), 1.5, 15); arm(p[4], p[4] + V(-22, -34, 0), .9, 8); arm(p[8], p[8] + V(20, -28, 0), .8, 7); arm(p[6], p[6] + V(13, -14, 0), .3, 5); return m.paint(0xF4FAFF)

if __name__ == "__main__":
    want = [a for a in sys.argv[1:] if not a.endswith(".png")]; pic = [a for a in sys.argv[1:] if a.endswith(".png")]; every = not want; shown = []
    if every or "body" in want:
        a, b = torso(); a.save("m09_torso", SNOW, SHADE); b.save("m09_torso_low", SNOW, SHADE); shown.append(a); h = heart(); h.save("m09_heart"); shown.append(a.copy().add(h))
        a, b = head(); a.save("m09_head", SNOW, SHADE); b.save("m09_head_low", SNOW, SHADE); shown.append(a); e = eye(); e.save("m09_eye"); shown.append(a.copy().add(e.move((5.0, 14.2, 10.6)), e.move((-5.0, 14.2, 10.6))))
    if every or "limbs" in want: limbs()
    if every or "small" in want: small(); b = bolt(); b.save("m09_bolt"); shown.append(b)
    if "sky" in want:
        # The painted sky, in a smaller file.
        from PIL import Image
        f = DATA / "sky09.webp"; Image.open(f).convert("RGB").save(f, quality=66, method=6); print("sky", f.stat().st_size // 1024, "KB")
    if pic: look(pic[0], shown, 420, .45, .12)
