"""The Leviathan: a skull as large as a hill, ribs over the way, bones of a spine and a tail, walls of ice, and the head of a living giant.
The skull and the ribs have the places of the map. All other things stand on y = 0."""
from kit import *
import plan
SNOW, SHADE = 0xEEFBFF, 0x86BCD4
legs, _ = plan.read(2); track, starts = plan.line(legs)
def at(far):
    """The place, the angle and the slope of the way."""
    k = min(far / 3, len(track) - 2); i = int(k); a, b = track[i], track[i + 1]; p = a + (b - a) * (k - i); return p[:3], p[6]
def frame(far, side, up=0.0):
    p, yaw = at(far); return p + V(np.cos(yaw), 0, -np.sin(yaw)) * side + V(0, up, 0)
def join(parts): m = parts[0].copy(); m.add(*parts[1:]); return m

def bone(low=None):
    """Old bone: warm and light, brown in the folds, and blue where it goes into the ice. `low` gives the height of the ice at the places."""
    def paint(p, n):
        q = noise(p, (18, 18, 18), 3, 3); c = mix(0xDCC09C, 0xFFF6E2, .62 + .5 * q); c = mix(c, 0x9A7468, step(.35, .9, noise(p, 9, 8, 2)) * .5)
        return c if low is None else mix(c, 0x58B8D0, step(16, 0, p[:, 1] - low(p)) * .75)
    return paint

# The skull. Its own numbers: z goes along the way to the tip of the snout, and y = 0 is the snow of the track in it.
SKULL, LEAN = 802.0, np.arctan(.30)
TEETH = [(-6, 33), (9, 34), (24, 33.5), (39, 31.5), (54, 29), (69, 25.5), (82, 20.5)]
def skull():
    ax = lambda p: np.stack([np.abs(p[..., 0]), p[..., 1], p[..., 2]], -1)
    def shape(p):
        q = ax(p); x, y, z = q[..., 0], q[..., 1], q[..., 2]
        dome = ball(q, (0, 44, -52), (50, 43, 52)); w = 40 - 21 * step(-30, 96, z); h = 30 - 13 * step(-40, 100, z); top = 44 - 8 * step(-20, 95, z)
        snout = (np.sqrt((x / w) ** 2 + ((y - top) / h) ** 2) - 1) * np.minimum(w, h); snout = smax(4, snout, z - 92, -z - 40)
        brow = limb(q, (28, 72, -44), (44, 60, -4), 9, 6); nose = limb(q, (0, 62, 20), (0, 50, 88), 9, 8); crest = limb(q, (0, 90, -70), (0, 74, -10), 7, 6)
        s = smin(4, dome, snout, brow, nose, crest)
        # Hollow inside, open below, and open behind for the way.
        cave = smin(5, ball(q, (0, 42, -50), (41, 33, 43)), smax(2, (np.sqrt((x / (w - 9)) ** 2 + ((y - 20) / 17) ** 2) - 1) * 14, z - 104)); s = smax(2.5, s, -cave)
        s = smax(3, s, 15 - y - 6 * step(-10, -60, z) * 1.5); s = smax(3, s, -(np.hypot(x, y - 13) - 26 - 40 * step(-60, -40, z)) * 1.0 - 80 * step(-66, -50, z))
        # The holes of the eyes and of the nose, and long gaps behind the eyes.
        eye = ball(q, (49, 47, -20), (24, 18, 20)); s = smax(3, s, -eye); s = smax(2, s, -ball(q, (12, 62, 66), (6.5, 14, 14))); s = smax(3, s, -ball(q, (52, 54, -66), (20, 17, 17)))
        ring_ = np.hypot(np.hypot((y - 47) / 18.5, (z + 20) / 20.5) * 19 - 20.5, (x - 42) * .8) - 4.6; s = smin(2.5, s, ring_)
        s = smin(3, s, path(q, [(47, 26, -72), (55, 20, -44), (47, 21, -6), (35, 24, 14)], [7, 6, 5.5, 6]))
        for z0, x0 in TEETH: s = smin(.8, s, limb(q, (x0 * .93, 24 + (.07 * z0 if z0 > 40 else 0), z0), (x0 * .99, 5.5 + .055 * z0, z0 + 3), 4.3 if z0 != 24 else 5.2, .5))
        return s + 1.1 * noise(p, 13, 5, 2)
    m = solid(shape, (-66, -4, -112), (66, 104, 108), 2.7, 4400)
    def jaw(p):
        q = ax(p); s = path(q, [(53, 22, -66), (50, 2, -46), (44, -9, -10), (36, -10, 34), (25, -9, 72), (16, -7, 92)], [10, 9, 8, 7, 6, 6.5], 2); s = smin(3, s, limb(q, (54, 30, -66), (50, 6, -50), 7, 7))
        for z0, x0 in ((2, 42), (17, 39.5), (32, 36.5), (47, 32.5), (62, 28), (76, 23.5)): s = smin(.8, s, limb(q, (x0, -5, z0), (x0 * 1.04, 11 - .02 * z0, z0 + 3), 3.9, .4))
        return s + .8 * noise(p, 11, 9, 2)
    j = solid(jaw, (-72, -24, -86), (72, 44, 106), 2.4, 1700)
    m.paint(bone()); j.paint(bone()); m.light(70, .30, 48); j.light(50, .5, 40)
    # Teeth are lighter, and the inside is darker and warm.
    tooth = lambda a, y0: step(y0 + 6, y0 - 2, a.p[:, 1]) * (np.abs(a.p[:, 2] - 38) < 56)
    m.c = mix(m.c, 0xFFF8E4, tooth(m, 17) * .7); j.c = mix(j.c, 0xFFF8E4, step(-1, 4, j.p[:, 1]) * (np.abs(j.p[:, 2] - 38) < 48) * .7); m.snow(.62, rough=.35, size=12); j.snow(.8, rough=.3, size=9); return m.skin(27), j.skin(27)
def skin():
    """Old bone: soft spots, very small holes, and thin long cracks that you see only near it."""
    from PIL import Image
    from scipy import ndimage as nd
    n = 512; dice = np.random.default_rng(8)
    def soft(ay, ax): q = nd.gaussian_filter(dice.standard_normal((n, n)), (ay, ax), mode="wrap"); return q / q.std()
    big, long_ = soft(46, 40), soft(46, 5); crack = np.exp(-(soft(60, 14) / .035) ** 2) * np.clip(soft(30, 30) * .8, 0, 1); holes = np.clip(soft(2.0, 1.5) - 2.0, 0, 1) * np.clip(soft(24, 24) + .2, 0, 1)
    v = .90 + .035 * big + .022 * long_ + .012 * soft(1, 1) - .22 * crack - .28 * holes; c = np.stack([v, v * (.985 - .05 * crack), v * (.955 - .02 * np.clip(big, 0, 2) - .10 * crack)], -1)
    Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)).save(DATA / "skin_m02_bone.webp", quality=78, method=6); print("bone", (DATA / "skin_m02_bone.webp").stat().st_size // 1024, "KB")
def on_way(m, far, up=0.0, tip=LEAN): p, yaw = at(far); return m.move(p + V(0, up, 0), turn=yaw, tip=tip)

# The spine over the way, and the ribs.
FIRST, LAST = 48.0, 694.0
def high(far): return np.interp(far, [40, 90, 180, 300, 420, 600, 650, 700], [44, 54, 64, 68, 70, 66, 58, 50])
def spine(far):
    """The line of the spine. It is smooth, also over the cliff."""
    p, yaw = at(far); q = np.arange(-45, 46, 3.0); w = np.exp(-(q / 24) ** 2); y = sum(at(max(0, far + d))[0][1] * e for d, e in zip(q, w)) / w.sum(); return V(p[0], y + high(far), p[2])
def ribs():
    parts = [[], []]
    for i in range(14):
        far = 64 + 32 * i; h = spine(far)[1] - at(far)[0][1]; k = min(1, .80 + .06 * i) * (1 - .05 * max(0, i - 9)); back = 9
        for s in (-1, 1):
            line = [(3, h - 1, 0, 3.6), (20, h + 3, -1, 4.6), (38, h - 9, -3, 5.0), (49, h * .60, -6, 4.2), (50, h * .33, -8, 3.6), (44, h * .10 + 2, -9, 2.9), (37, -6, -9, 2.0)]
            # Two ribs are broken.
            if (i, s) in ((4, 1), (9, -1)): line = line[:4]; line[-1] = (47, h * .66, -5, 2.0)
            pts = [frame(far + d, s * x * k, y) for x, y, d, _ in line]; r = [w * (.9 + .1 * k) for *_, w in line]; m = tube(pts, r, 8, 13, 20, lambda p, a, t: .5 * noise(p, 6, i, 2)); base = at(far)[0][1]
            m.paint(bone(lambda p: base + 5)); m.c = m.c * (1 - .28 * step(.0, -.9, m.n[:, 1]))[:, None]; m.snow(.55, rough=.3, size=7); parts[i // 7].append(m)
    return [join(p) for p in parts]
def vertebra(faces, cell=.62):
    """One bone of the spine, 12 metres long: a round body, a high fin on it, and an arm on each side."""
    def shape(p):
        q = np.stack([np.abs(p[..., 0]), p[..., 1], p[..., 2]], -1); s = smin(1.0, cylinder(q, (0, 0, -4.9), (0, 0, 4.9), 5.2, 1.6), ring(q, (0, 0, 4.2), (0, 0, 1), 4.6, 1.5), ring(q, (0, 0, -4.2), (0, 0, 1), 4.6, 1.5))
        fin = smax(.5, limb(q * V(2.1, 1, .62), (0, 3, 1.0), (0, 18, -3.4), 3.4, 2.0), -100 + q[..., 0]); return smin(1.2, s, fin, limb(q, (3, 1.5, 0), (13.5, 5.5, -2.5), 2.7, 1.2))
    m = solid(shape, (-16, -8, -10), (16, 23, 10), cell, faces); m.paint(bone()); m.v = .55 + .45 * step(-1, .5, m.n[:, 1]); m.snow(.55, rough=.3, size=4); return m.skin(15)
def tail_fins(fine=True):
    """The arms of a tail bone, that come out of the snow on both sides of the track."""
    parts = []
    for s in (-1, 1): m = tube([(s * 11, -8, 0), (s * 18.5, -3, -.5), (s * 22.5, 3.5, -1.5), (s * 23.5, 11, -4)], [3.0, 2.6, 1.9, .35], 8 if fine else 5, 8 if fine else 3, 13, lambda p, a, t: .3 * noise(p, 3, 4, 2)); m.paint(bone()); m.v = .6 + .4 * step(-1, .5, m.n[:, 1]); m.snow(.6, rough=.3, size=3); parts.append(m)
    return join(parts)
def gate_bone():
    """A bone of the neck as a gate: the way goes through its hole."""
    def shape(p):
        q = np.stack([np.abs(p[..., 0]), p[..., 1], p[..., 2]], -1); y, z = q[..., 1], q[..., 2]; w = np.hypot(q[..., 0] * .92, y - 13); s = smax(1.5, w - 24.5 - 2.2 * np.cos(np.arctan2(q[..., 0], y - 13) * 6), -(w - 17.2), np.abs(z) - 4.6 - 1.2 * step(20, 24, w))
        return smin(2.5, s, smax(1, limb(q * V(1.5, 1, .8), (0, 34, 0), (0, 54, -6), 6.5, 3), q[..., 0] - 9), limb(q, (20, 26, 0), (39, 34, -5), 5, 2.2), limb(q, (22, 6, 0), (36, -2, -2), 5, 3)) + .5 * noise(p, 6, 3, 2)
    m = solid(shape, (-44, -14, -10), (44, 60, 10), 1.25, 1150); m.paint(bone()).light(30, .45, 32).snow(.6, rough=.3, size=6); return m.skin(22)

def ice_paint(low, high_):
    def paint(p, n):
        k = step(low, high_, p[:, 1]); c = mix(mix(0x1F7FA6, 0x9FE6EE, k), 0xDFFBFF, step(.2, .9, noise(p, (9, 40, 9), 5, 2)) * .55); c = mix(c, 0x12587E, step(.1, .8, noise(p, (16, 60, 16), 9, 2)) * .5); return mix(c, 0x3C86A4, step(low + .45 * (high_ - low), low + .1 * (high_ - low), p[:, 1]))
    return paint
def wall(seed, w=62, h=96, faces=440):
    """A cliff of blue ice with high pillars, and snow on it."""
    def shape(p):
        x, y, z = p[..., 0], p[..., 1], p[..., 2]; r = ridges(p * V(1, .12, 1), 24, seed, 3); top = h * (.78 + .22 * np.cos(x / w * 2.2 + seed) + .16 * noise(p * V(1, 0, 1), 26, seed + 3)); d = np.maximum(np.abs(x) - w * (1 - .12 * step(0, h, y)), np.abs(z) - 24 * (1 - .4 * step(0, h, y)) - 13 * (r - .5)); return smax(4, d, y - top)
    m = solid(shape, (-w * 1.2, -70, -44), (w * 1.2, h * 1.3, 44), 4.6, faces); m.paint(ice_paint(-60, h)); m.v = .55 + .45 * step(-70, h * .6, m.p[:, 1]) * step(-.8, .5, m.n[:, 1] + .6 * ridges(m.p * V(1, .12, 1), 24, seed, 3)); m.snow(.6, rough=.2, size=14); return m.skin(34)
def stack(seed, r=19, h=120, faces=420):
    """A high tower of ice that comes up from the sea."""
    def shape(p):
        y = p[..., 1]; k = np.clip(-y / h, 0, 1); q = np.hypot(p[..., 0] * (1 + .25 * np.sin(seed)), p[..., 2]); a = np.arctan2(p[..., 0], p[..., 2]); d = (q - r * (.72 + .75 * k ** .8) * (1 + .13 * np.cos(a * 3 + seed) + .09 * np.cos(a * 5 + y * .03))) * .8; return smax(3, d + 6 * (.5 - ridges(p * V(1, .15, 1), 15, seed, 3)), y - 3 * noise(p, 14, seed) * 1.4 - .2 * p[..., 0])
    m = solid(shape, (-r * 2.1, -h, -r * 2.1), (r * 2.1, 14, r * 2.1), 3.4, faces); m.paint(ice_paint(-h, 4)); m.v = .5 + .5 * step(-h, 0, m.p[:, 1]); m.snow(.62, rough=.15, size=9); return m.skin(24)
def slab():
    """A plate of broken ice."""
    dice = np.random.default_rng(5); a = np.sort(dice.random(7) * 2 * PI); q = np.stack([np.sin(a) * dice.uniform(3.6, 5.4, 7), np.cos(a) * dice.uniform(3.6, 5.4, 7)], -1); top = np.array([(x, 0, z) for x, z in q]); low = top * V(.86, 1, .86) - V(0, 1.7, 0); p = np.vstack([[[0, .15, 0]], top, low]); f = []
    for i in range(7): j = (i + 1) % 7; f += [[0, 1 + i, 1 + j], [1 + i, 8 + i, 8 + j], [1 + i, 8 + j, 1 + j]]
    m = Mesh(p, f, np.zeros_like(p) + (0, 1, 0)).flat(); m.c = mix(0x1C88B4, 0xE4FCFF, step(-1.7, 0, m.p[:, 1])); m.s = (m.n[:, 1] > .7) * .75; return m
def crystal():
    """Glowing ice in the skull."""
    parts = []
    for x, z, a, h, r in ((0, 0, .05, 5.2, 1.0), (1.4, .5, .45, 3.6, .75), (-1.2, .6, -.5, 3.2, .7), (.3, -1.2, .1, 2.6, .6)): m = tube([(x, -.5, z), (x + a * h * .8, h * .8, z), (x + a * h, h, z)], [r, r * .8, .02], 5, 2, 4, close=False).flat(); m.c = mix(0x28C8D8, 0xD8FFF4, step(0, h, m.p[:, 1]) * .8 + .2 * m.n[:, 0]); parts.append(m)
    return join(parts)

# The living giant: only its head is a model. The game makes the body, because it bends.
def head():
    """Its own numbers: z = 0 is the neck with a radius of 9.5, and the front is z = 40."""
    def shape(p):
        q = np.stack([np.abs(p[..., 0]), p[..., 1], p[..., 2]], -1); x, y, z = q[..., 0], q[..., 1], q[..., 2]
        s = smin(2.2, ball(q, (0, .8, 8), (11.5, 10, 15)), ball(q, (0, 0, 27), (8.2, 5.6, 15)), ball(q, (4.2, 2.6, 36), (3.6, 3.2, 4.4)), limb(q, (0, 0, -6), (0, 0, 2), 9.3, 9.6), limb(q, (7.4, 6.4, 6), (6.2, 4.6, 19), 3.2, 1.8)); lip = np.abs(y + 1.6 - .010 * (z - 24) ** 2 + 1.0) - .38; return smax(.35, s, -np.maximum(lip, np.maximum(6 - z, 0) + 3.2 - x * .55 - .10 * z))
    m = solid(shape, (-14, -12, -10), (14, 14, 43), .85, 1500); y, z, x = m.p[:, 1], m.p[:, 2], np.abs(m.p[:, 0]); k = step(-4.5, 5, y + 1.2 * noise(m.p, 7, 3, 2)); m.c = mix(0xE8F6E0, 0x1C7E9C, k); m.c = mix(m.c, 0x0B4468, step(5, 10, y) * .8); line_ = np.abs(y + 1.6 - .010 * (z - 24) ** 2 + 1.0); m.c = mix(m.c, 0x0A3850, step(1.0, .3, line_) * (z > 7) * .85); m.v = .62 + .38 * step(-1, .4, m.n[:, 1])
    dice = np.random.default_rng(9)
    for i in range(22):
        a, b = dice.uniform(-2, 36), dice.uniform(.1, 1.2); j = np.linalg.norm(m.p - V((-1) ** i * np.sin(b) * 11, np.cos(b) * 9, a), axis=1); w = dice.uniform(1.1, 1.7); g = step(w, w * .5, j) if j.min() < w * .5 else (j == j.min()) * 1.0; m.c = mix(m.c, 0x7CFFE4, g); m.glow = np.maximum(m.glow, g * .9)
    m.v = np.maximum(m.v, m.glow); parts = [m]
    def disc(c, n, r, col, k=10):
        n = unit(n); side = unit(np.cross((0, 1, 0), n)); up = np.cross(n, side); a = np.arange(k) / k * 2 * PI; p = V(*c) + np.vstack([[0, 0, 0], side * np.cos(a)[:, None] * r + up * np.sin(a)[:, None] * r]); d = Mesh(p, [[0, i + 1, (i + 1) % k + 1] for i in range(k)], np.repeat([n], k + 1, 0)); d.paint(col); d.glow[:] = 1; return d
    for s in (-1, 1):
        n = V(s * .86, .42, .28); o = V(s * 9.6, 4.6, 14.5)
        def eye(p): return ball(p, o - n * .4, 2.7)
        e = solid(eye, o - V(3.6, 3.6, 3.6), o + V(3.6, 3.6, 3.6), .6, 120); e.c = mix(0xFFB428, 0xFFF0A0, step(-2, 2.4, e.p[:, 1] - o[1])); e.glow[:] = .8; parts.append(e); parts.append(disc(o + n * 2.42, n, 1.35, 0x10202C)); parts.append(disc(o + n * 2.5 + V(0, .75, .4), n, .42, 0xFFFFFF, 6))
        h = tube([(s * 5.5, 8, 2), (s * 9, 13, -4), (s * 10.5, 15.5, -12), (s * 10, 17, -20)], [2.3, 1.7, 1.0, .1], 7, 9, 5); h.c = mix(0xE8F6E0, 0x58E8D8, step(9, 17, h.p[:, 1])); parts.append(h)
        w = tube([(s * 6.4, -1.2, 36), (s * 11, -3.4, 37), (s * 14.5, -8, 30), (s * 16, -9, 20)], [.55, .45, .3, .06], 4, 8, 4); w.c = mix(0x1C7E9C, 0x7CFFE4, step(6, 16, np.abs(w.p[:, 0]))); parts.append(w)
    return join(parts)
def calf():
    """A young giant that jumps. Its body lies on a circle with a radius of 14 around x, so the game only turns it."""
    R = 14.0; place = lambda a, r=R: V(0, np.cos(a) * r, np.sin(a) * r); t = np.linspace(0, 1, 13); a = .72 - 1.5 * t; r = 1.95 * np.sqrt(np.clip(1 - (1 - np.minimum(t / .16, 1)) ** 2, .02, 1)) * (1 - .86 * step(.32, 1, t))
    m = tube([place(q) for q in a], list(r), 8, 12, 6); up = unit(m.p * V(0, 1, 1)); rise = ((m.p - up * R) * up).sum(1); k = step(-1.1, 1.1, rise); m.c = mix(0xF0FAE4, 0x2494B4, step(0, .5, k)); m.c = mix(m.c, 0x10557C, step(.55, 1, k)); parts = [m]
    dots = np.abs(m.p[:, 0]) > np.interp(np.arctan2(m.p[:, 2], m.p[:, 1]), a[::-1], r[::-1]) * .93; m.c = mix(m.c, 0x7CFFE4, dots * .75); m.glow = np.maximum(m.glow, dots * .6)
    for s_ in (-1, 1):
        e = solid(lambda p: ball(p, V(s_ * 1.42, 0, 0) + place(.50, R + .75), .52), V(s_ * 1.42, 0, 0) + place(.50, R + .75) - 1, V(s_ * 1.42, 0, 0) + place(.50, R + .75) + 1, .3, 40); e.c = mix(0xFFC040, 0x10202C, step(.25, .45, e.p[:, 0] * s_ - 1.42)); e.glow[:] = .5; parts.append(e)
        f = tube([V(s_ * 1.5, 0, 0) + place(.18, R - .6), V(s_ * 4.2, 0, 0) + place(.02, R + .2), V(s_ * 6.2, 0, 0) + place(-.12, R - .4)], [(.9, .22), (.8, .16), (.1, .05)], 4, 4, 4); f.c = mix(0x2494B4, 0x7CFFE4, step(2, 6, np.abs(f.p[:, 0]))); parts.append(f)
        f = tube([V(0, 0, 0) + place(-.74, R), V(s_ * 2.2, 0, 0) + place(-.86, R + .2), V(s_ * 3.6, 0, 0) + place(-.98, R + .5)], [(.8, .2), (.7, .14), (.1, .05)], 4, 4, 4); f.c = mix(0x2494B4, 0x7CFFE4, step(1, 3.4, np.abs(f.p[:, 0]))); parts.append(f)
    return join(parts)
def arch():
    """A bow of ice over the pipe, with long drops of ice."""
    a = np.linspace(-.12, PI + .12, 13); m = tube([(np.cos(q) * 27, np.sin(q) * 27 - 1, 2.5 * np.sin(q * 3)) for q in a], [4.4 - 1.9 * np.sin(np.clip(q, 0, PI)) for q in a], 8, 14, 12, lambda p, q, t: .8 * noise(p, 7, 4, 2)); m.c = mix(0x2A8CB4, 0xD8FAFF, step(-1, 1, m.n[:, 1] + .6 * noise(m.p, 8, 3, 2))); m.v = .6 + .4 * step(-1, .4, m.n[:, 1]); m.snow(.5, rough=.3, size=5); parts = [m]; dice = np.random.default_rng(3)
    for q in np.linspace(.62, PI - .62, 11): q += dice.uniform(-.06, .06); h = dice.uniform(3, 9); x, y = np.cos(q) * 26, np.sin(q) * 25 - 1; d = tube([(x, y, 2.5 * np.sin(q * 3)), (x, y - h, 2.5 * np.sin(q * 3))], [dice.uniform(.7, 1.1), .03], 5, 1, 6); d.c = mix(0xE8FFFF, 0x58D0E4, step(y - h, y, d.p[:, 1])); parts.append(d)
    return join(parts)
def bird():
    """A white bird. The game moves its wings with the height of the shape."""
    m = Mesh([(0, 0, 1.1), (0, .1, -1.0), (1.4, .8, .5), (1.3, .8, -.25), (3.2, 1.0, -.7), (-1.4, .8, .5), (-1.3, .8, -.25), (-3.2, 1.0, -.7), (.4, .05, -1.7), (-.4, .05, -1.7)], [[0, 2, 1], [2, 3, 1], [2, 4, 3], [0, 1, 5], [5, 1, 6], [5, 6, 7], [1, 8, 9]], np.tile((0, 1.0, 0), (10, 1))); m.c = mix(0xFFFFFF, 0x7C98A8, step(1.6, 3.2, np.abs(m.p[:, 0]))); return m
def penguin(fine=True):
    """A small round bird that stands in the snow and looks at the riders."""
    n = 9 if fine else 5; line_ = [(0, 0), (.36, .02), (.46, .35), (.40, .75), (.27, 1.02), (.27, 1.22), (.17, 1.40), (0, 1.45)] if fine else [(0, 0), (.44, .3), (.27, 1.1), (0, 1.45)]; a = np.linspace(0, 2 * PI, n + 1); rows = [np.stack([np.sin(a) * r, np.full(n + 1, y), np.cos(a) * r * .9], -1) for r, y in line_]; m = sheet(rows, n + 1)
    if (m.n * (m.p - V(0, .7, 0))).sum() < 0: m.n = -m.n
    p = m.p[m.f]; t = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]); bad = (t * m.n[m.f].mean(1)).sum(1) < 0; m.f[bad] = m.f[bad][:, ::-1]; front = np.arctan2(np.abs(m.p[:, 0]), m.p[:, 2]); m.c = mix(0xFFF6E4, 0x1E3448, step(.7, 1.1, front + .9 * (m.p[:, 1] > 1.08))); m.c = mix(m.c, 0xFFB43C, ((m.p[:, 1] > .95) & (m.p[:, 1] < 1.1) & (front < 1.2)) * .8); parts = [m]
    b = tube([(0, 1.2, .2), (0, 1.16, .5)], [.07, .01], 4, 1, 4); b.paint(0xFF9030); parts.append(b)
    if fine:
        for s in (-1, 1): w = tube([(s * .36, .98, 0), (s * .58, .7, -.02), (s * .62, .42, -.05)], [(.05, .13), (.05, .15), (.02, .05)], 4, 3, 4); w.paint(0x1E3448); parts.append(w); f = tube([(s * .17, .03, .1), (s * .2, .03, .48)], [(.11, .04), (.13, .03)], 4, 1, 4); f.paint(0xFF9030); parts.append(f)
    return join(parts)
def tent(col, fine=True):
    """A round tent of the people who look at the bones."""
    n = 16; a = np.linspace(0, 2 * PI, n + 1); rows = [np.stack([np.sin(a) * r, np.full(n + 1, y), np.cos(a) * r], -1) for r, y in ((3.3, -.4), (3.25, .8), (2.7, 1.9), (1.6, 2.7), (.5, 3.05), (0, 3.1))]; m = sheet(rows, n + 1); p = m.p[m.f]; t = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0])
    if (m.n * (m.p - V(0, .5, 0))).sum() < 0: m.n = -m.n
    bad = (t * m.n[m.f].mean(1)).sum(1) < 0; m.f[bad] = m.f[bad][:, ::-1]; g = np.tile((np.arange(n + 1) // 2) % 2, 6)[:, None]; m.c = np.where(g == 0, rgb(col), rgb(0xFFE6B0)); m.c = m.c * (.55 + .45 * step(-.4, 2.4, m.p[:, 1]))[:, None]; m.snow(.9, rough=.1); parts = [m]
    d = tube([(0, -.3, 3.0), (0, .9, 3.05), (0, 1.7, 2.75)], [(1.0, .35), (.95, .35), (.3, .2)], 8, 3, 4); d.c = mix(0xFFF0A0, 0xFF9A40, step(0, 1.8, d.p[:, 1])); d.glow[:] = 1; parts.append(d); return join(parts)

if __name__ == "__main__":
    what = sys.argv[1:] or ["all"]; every = "all" in what
    if every or "skull" in what: a, b = skull(); on_way(a, SKULL).save("m02_skull", SNOW, SHADE); on_way(b, SKULL).save("m02_jaw", SNOW, SHADE)
    if every or "ribs" in what: a, b = ribs(); a.save("m02_ribs1", SNOW, SHADE); b.save("m02_ribs2", SNOW, SHADE)
    if every or "skin" in what: skin()
    if every or "bones" in what:
        vertebra(260).save("m02_vert", SNOW, SHADE); vertebra(84, .9).save("m02_vert_far", SNOW, SHADE); tail_fins().save("m02_fin", SNOW, SHADE); tail_fins(False).save("m02_fin_far", SNOW, SHADE); gate_bone().save("m02_gate", SNOW, SHADE)
        # The places of the bones of the spine, for the map.
        far = FIRST; out = []
        while far < LAST:
            a, b = spine(far - 5), spine(far + 5); d = unit(b - a); p = spine(far); size = np.interp(far, [FIRST, 330, 560, LAST], [.80, 1.10, 1.10, .85]); out.append(f"({p[0]:.1f}, {p[1]:.1f}, {p[2]:.1f}, {np.arctan2(d[0], d[2]):.3f}, {-np.arcsin(d[1]):.3f}, {size:.2f})"); far += 11.4 * size
        (DATA.parent / "../../tmp/spine2.txt").write_text(f"const SPINE_2: [(f32, f32, f32, f32, f32, f32); {len(out)}] = [" + ", ".join(out) + "]\n")
    if every or "ice" in what:
        for i in (1, 2): wall(i * 3).save(f"m02_wall{i}", SNOW, SHADE); stack(i + 4, 17 + 4 * i).save(f"m02_stack{i}", SNOW, SHADE); stack(i + 4, 17 + 4 * i, faces=110).save(f"m02_stack{i}_far", SNOW, SHADE)
        slab().save("m02_slab"); crystal().save("m02_crystal")
    if every or "life" in what: head().save("m02_head"); calf().save("m02_calf"); arch().save("m02_arch", SNOW, SHADE); bird().save("m02_bird"); penguin().save("m02_penguin"); penguin(False).save("m02_penguin_far"); tent(0xE8583C).save("m02_tent1"); tent(0x2C9CA8).save("m02_tent2")
