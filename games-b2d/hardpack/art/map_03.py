"""Fallen Kings: the body of a giant of stone with the places of the map, and its head, its crown and the parts of its hands, that the game moves.
The kings come from no real land. All things but the body stand on their own point 0."""
from kit import *
import plan
SNOW, SHADE = 0xFFEEDF, 0xB884A0
legs, _ = plan.read(3); track, starts = plan.line(legs)
def at(far):
    k = min(far / 3, len(track) - 2); i = int(k); a, b = track[i], track[i + 1]; p = a + (b - a) * (k - i); return p[:3], p[6]
def frame(far, side, up=0.0):
    p, yaw = at(far); return p + V(np.cos(yaw), 0, -np.sin(yaw)) * side + V(0, up, 0)
def skin():
    """Two skins: stone of sand with thin layers, and gold with cut lines."""
    from PIL import Image
    from scipy import ndimage as nd
    n = 512; dice = np.random.default_rng(6); yy, xx = np.mgrid[0:n, 0:n] / n
    def soft(ay, ax): q = nd.gaussian_filter(dice.standard_normal((n, n)), (ay, ax), mode="wrap"); return q / q.std()
    def save(name, v, warm): c = np.stack([v * (1 + warm), v, v * (1 - 1.3 * warm)], -1); Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)).save(DATA / f"skin_m03_{name}.webp", quality=78, method=6); print(name, (DATA / f"skin_m03_{name}.webp").stat().st_size // 1024, "KB")
    wave = soft(40, 60) * .010; rows = nd.gaussian_filter1d(dice.standard_normal(n), 2.0, mode="wrap"); rows /= rows.std(); line = rows[((yy + wave) * n).astype(int) % n]; thick = nd.gaussian_filter1d(dice.standard_normal(n), 12, mode="wrap"); thick /= thick.std(); wide = thick[((yy + wave) * n).astype(int) % n]
    pits = np.clip(soft(2.2, 3.0) - 1.9, 0, 1); save("sand", .86 + .040 * line + .035 * wide + .035 * soft(26, 30) + .015 * soft(1, 1) - .26 * pits, .015 * wide + .01 * soft(30, 30))
    u, v = xx * 4 % 1, yy * 4 % 1; dia = np.abs(u - .5) + np.abs(v - .5); near = lambda d, w: np.exp(-(d / w) ** 2); cut = near(dia - .42, .03) + near(dia - .30, .02) + near(np.hypot(u - .5, v - .5) - .10, .03) + near(np.minimum(np.minimum(u, 1 - u) + np.minimum(v, 1 - v), 1) - .10, .03); cut = np.clip(cut, 0, 1); rim = np.roll(cut, (2, 2), (0, 1)) - cut
    save("gold", .84 - .34 * cut + .16 * rim + .035 * soft(20, 20) + .02 * soft(1, 5), .02 + .05 * cut)
def join(parts): m = parts[0].copy(); m.add(*parts[1:]); return m

def sand(seed=0, band=11.0, low=0x8A3C3A, high=0xF0B084):
    """Red stone of sand in layers, as the wind left it."""
    def paint(p, n):
        y = p[:, 1] + 3.5 * noise(p, 46, seed + 2, 2); q = .5 + .5 * np.sin(y / band * 2 * PI + 2.2 * np.sin(y / band * 1.7)); c = mix(low, high, .46 + .30 * (q - .5) + .30 * noise(p, 24, seed + 3, 3)); return mix(c, 0xFFD4A4, step(.35, .9, noise(p, 8, seed + 5, 2)) * .28)
    return paint
GOLD = lambda p, n: mix(mix(0xA8642C, 0xFFD070, .55 + .4 * noise(p, 9, 7, 2)), 0xFFF0B8, step(.55, 1, n[:, 1]) * .5)

# The king: `NECK` is the point that its head turns around.
NECK, BIG = frame(752, 98, 22), 1.45
def head():
    """Its own numbers: y = 0 is the neck, the chin has y = 36, the top of the head has y = 214, and the face looks along z."""
    def shape(p):
        q = np.stack([np.abs(p[..., 0]), p[..., 1], p[..., 2]], -1); x, y, z = q[..., 0], q[..., 1], q[..., 2]
        s = smin(9, ball(q, (0, 146, -8), (63, 72, 74)), ball(q, (0, 84, 8), (52, 56, 58)), ball(q, (0, 122, 16), (56, 56, 52))); s = smax(8, s, z - 62 + .0045 * x * x)
        # Forehead, brows, cheeks, nose and mouth.
        s = smin(4, s, path(q, [(0, 145, 62), (20, 150, 62), (42, 147, 52), (60, 134, 28)], [8, 10, 9, 6], 3)); eye = ball(q, (26, 128, 63), (18.5, 10.5, 17)); s = smax(3, s, -eye)
        s = smin(3, s, ball(q, (26, 127, 47), (17, 10, 9)), limb(q, (12, 118, 58), (42, 119, 50), 3.4, 3.0)); s = smin(6, s, ball(q, (40, 106, 44), (17, 13, 15)))
        s = smin(3, s, path(q * V(1.12, 1, 1), [(0, 148, 55), (0, 122, 64), (0, 101, 80)], [11, 12, 11], 3), ball(q, (9.5, 98, 72), (7, 6, 9))); s = smax(1.5, s, -ball(q, (6.5, 91.5, 77), (3.4, 3, 5)))
        s = smin(2.2, s, path(q, [(0, 78, 68), (12, 80, 66), (25, 75, 58)], [4.4, 4.6, 2], 2), path(q, [(0, 69.5, 68), (12, 69, 65), (22, 73, 58)], [5.2, 4.8, 2], 2)); s = smax(1.2, s, -path(q, [(0, 74.6, 73), (12, 75, 70), (26, 74, 60)], [1.6, 1.6, 1.4], 1))
        # The moustache and the beard: thick cords.
        s = smin(2, s, path(q, [(4, 87, 72), (20, 84, 66), (38, 70, 54), (44, 52, 46)], [5.5, 7, 6.5, 3], 3))
        for i in range(5): a = 5 + 10.6 * i; s = smin(1.2, s, path(q, [(a, 64 + 2.2 * i, 64 - .16 * a - .0100 * a * a), (a * .98, 40 + 3 * i, 66 - .012 * a * a), (a * .84, 12 + 6.5 * i, 61 - .012 * a * a)], [7.2, 7.4, 4.6], 2))
        # Hair in cords behind the ears, and the ears.
        turn = np.arctan2(x, z + 8); back = step(1.45, 1.75, turn); r = np.hypot(x, z + 8); hair = np.maximum(r - (66 + 5.0 * np.abs(np.cos(turn * 9)) - 7 * step(60, 0, y)), np.maximum(y - 176, 8 - y)); s = np.where(back > 0, smin(3, s, hair + (1 - back) * 30), s); s = smin(3, s, ball(q, (62, 122, 6), (7, 19, 11)), limb(q, (62, 104, 8), (62, 92, 9), 5, 6))
        s = smin(7, s, limb(p, (0, -46, -14), (0, 70, -8), 50, 44)); s = s + .9 * noise(p, 12, 5, 2)
        # What the time took: a piece of the head, a corner of the beard, and a crack through the face.
        hole = ball(p, (50, 204, -10), (38, 44, 50)) + 5 * noise(p, 16, 9, 3); s = smax(1.5, s, -hole); s = smax(1.5, s, -(limb(p, (40, 20, 50), (52, 4, 70), 17, 18) + 4 * noise(p, 12, 3, 2)))
        return smax(1, s, -path(p, [(34, 182, 60), (25, 160, 74), (34, 146, 74), (39, 118, 68), (31, 104, 66), (38, 86, 62)], [3.4, 2.6, 2.4, 2.0, 1.6, .6], 1))
    m = solid(shape, (-84, -40, -98), (84, 226, 104), 3.1, 5400); m.paint(sand(1)); y, z, x = m.p[:, 1], m.p[:, 2], np.abs(m.p[:, 0]); hole = ball(m.p, V(26, 127, 60) * V(1, 1, 1), (15, 8, 12)); both = np.minimum(hole, ball(m.p, (-26, 127, 60), (15, 8, 12)))
    m.c = mix(m.c, 0x40202C, step(6, -2, both) * .85); m.c = mix(m.c, 0x7A3038, step(3, 0, np.abs(y - 74.6)) * (x < 26) * (z > 56) * .8); m.light(60, .26, 48); m.snow(.62, rough=.3, size=11); return m.skin(20)
def eyes():
    """The light in the eyes. The game shows it when the king wakes."""
    parts = []
    for s in (-1, 1):
        t = np.linspace(-1, 1, 11); low, high = 127 - 5.6 * (1 - t ** 2) + .5 * t, 127 + 5.4 * (1 - t ** 2) ** .7 - 1.0 * t * s * s; z = 58.2 - 2.2 * t * t; top = np.stack([s * 26 + t * 14.5, high, z], -1); bottom = np.stack([s * 26 + t * 14.5, low, z - .3], -1); mid = (top + bottom) / 2 + V(0, 0, 1.2); m = sheet([bottom, mid, top], 11)
        n = np.cross(m.p[m.f[:, 1]] - m.p[m.f[:, 0]], m.p[m.f[:, 2]] - m.p[m.f[:, 0]]); bad = n[:, 2] < 0; m.f[bad] = m.f[bad][:, ::-1]; m.n[:] = (0, 0, 1); d = np.hypot((m.p[:, 0] - s * 26) / 5.5, (m.p[:, 1] - 127.4) / 6); m.c = mix(0xFFFBE0, 0xFF8A28, step(.3, 2.2, d)); m.glow[:] = 1; parts.append(m)
    return join(parts)
def crown():
    """A ring with ten high points. Its own numbers: y = 0 is the lower edge of the ring with a radius of 66."""
    n = 40; a = np.linspace(0, 2 * PI, n + 1); band = [(67, 0), (70, 1.5), (68, 5), (68.5, 17), (71, 20), (69.5, 24), (64, 24), (62, 10), (63, 0), (67, 0)]; rows = [np.stack([np.sin(a) * r, np.full(n + 1, y), np.cos(a) * r], -1) for r, y in band]; m = sheet(rows, n + 1); p = m.p[m.f]; g = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]); c = p.mean(1); r = np.hypot(c[:, 0], c[:, 2]); axis = np.stack([c[:, 0] / r * 66.5, np.full(len(c), 12.0), c[:, 2] / r * 66.5], -1); bad = (g * (c - axis)).sum(1) < 0; m.f[bad] = m.f[bad][:, ::-1]; m = m.flat(); parts = [m]
    for i in range(10):
        q = (i + .5) / 10 * 2 * PI; out = V(np.sin(q), 0, np.cos(q)); h = 44 if i != 3 else 15
        t = tube([out * 66.5 + V(0, 20, 0), out * 68.5 + V(0, 35, 0), out * 73 + V(0, 22 + h, 0)], [(21, 3.4), (13.5 if h > 20 else 17, 3.0), (.4 if h > 20 else 9, .4 if h > 20 else 2.2)], 4, 3, 12); along = V(out[2], 0, -out[0]); w = ((t.p - out * 66) * along).sum(1); parts.append(t.flat())
    m = join(parts); m.paint(GOLD); m.v = .55 + .45 * step(-2, 30, m.p[:, 1])
    for i in range(10): q = (i + .5) / 10 * 2 * PI; out = V(np.sin(q), 0, np.cos(q)); e = solid(lambda p: ball(p, out * 69.5 + V(0, 12, 0), 5.2), out * 69.5 + V(-7, 5, -7), out * 69.5 + V(7, 19, 7), 1.7, 60); e.c = mix(0x0E7C88, 0x9CFFF0, step(-4, 5, e.p[:, 1] - 12)); e.glow[:] = .75; m.add(e)
    m.snow(.7, rough=.2, size=6); return m.skin(20)
def body():
    """The arm below the way, the shoulders, the chest, and a cloak that goes down into the rock."""
    arm = [(262, 28, 20), (290, 31, 22), (340, 38, 30), (400, 40, 32), (440, 42, 34), (500, 50, 41), (552, 60, 50), (610, 74, 64)]; ap = [tuple(frame(f, 0, -d)) for f, d, r in arm]; ar = [r for *_, r in arm]
    top = [tuple(frame(f, s, -d)) for f, s, d in ((600, 10, 72), (680, 50, 78), (752, 70, 80), (818, 62, 78), (880, 40, 88))]; right = V(-np.cos(at(752)[1]), 0, np.sin(at(752)[1])); f = V(np.sin(at(752)[1]), 0, np.cos(at(752)[1])); c = NECK + V(0, -206, 0) - right * 20
    stump = [tuple(frame(866, 40, -76)), tuple(frame(866, 60, -120) + f * 46), tuple(frame(866, 74, -190) + f * 74)]
    from scipy.spatial import cKDTree
    line = np.array([at(k)[0] for k in np.arange(240, 905, 1.5)]); near = cKDTree(line[:, [0, 2]])
    def shape(p):
        s = path(p, ap, ar, 14); s = smin(22, s, path(p, top, [64, 80, 84, 78, 50], 14)); s = smin(12, s, path(p, stump, [48, 42, 40], 10)); u = ((p - c) * f).sum(-1); v = ((p - c) * -right).sum(-1); y = p[..., 1] - c[1]
        fold = 9 * np.abs(np.sin(u / 15 + .5 * np.sin(y / 60))) * step(40, -60, y); wide = 1 + .45 * step(80, -300, y); trunk = (np.sqrt((u / (176 * wide)) ** 2 + (v / (104 * wide)) ** 2 + (np.maximum(y - 40, 0) / 80) ** 2) - 1) * 86 - fold + 6; s = smin(26, s, trunk)
        # The neck, a high collar around it, and the clasp of the cloak.
        s = smin(8, s, limb(p, NECK + V(0, -90, 0), NECK + V(0, -10, 0), 92, 76)); s = smin(3, s, ring(p, NECK + V(0, -20, 0), (0, 1, 0), 84, 11)); s = s + 1.6 * noise(p, 30, 4, 3); rough = np.minimum(limb(p, *[np.array(v) for v in (stump[2], np.array(stump[2]) + f * 60 + V(0, -90, 0))], 52, 60), 1e9) + 9 * noise(p, 22, 7, 3); s = smax(3, s, -rough)
        # The way lies in a flat place, and no stone comes through it.
        d, i = near.query(p[..., [0, 2]].reshape(-1, 2), distance_upper_bound=60); i = np.minimum(i, len(line) - 1); d = np.where(np.isfinite(d), d, 99).reshape(s.shape); up = p[..., 1] - line[i, 1].reshape(s.shape); return smax(3, s, -np.maximum(d - 23, -up - 6))
    m = solid(shape, (-450, -850, 236), (76, -150, 960), 6.6, 5000); m.paint(sand(1, 13)); m.c = m.c * (.72 + .28 * step(-820, -420, m.p[:, 1]))[:, None]; d = ring(m.p, NECK + V(0, -20, 0), (0, 1, 0), 84, 12); m.c = np.where((d < 3)[:, None], GOLD(m.p, m.n), m.c)
    for far, w in ((300, 5), (312, 2.5), (470, 6), (484, 3)):
        q, yaw = at(far); d = np.abs(((m.p - q) * V(np.sin(yaw), 0, np.cos(yaw))).sum(1)); m.c = mix(m.c, 0x6A2C38, step(w, w * .5, d) * (np.linalg.norm(m.p - q, axis=1) < 90) * .55)
    m.light(120, .3, 40); m.snow(.6, rough=.3, size=22); return m.skin(38)
def palm():
    """The palm of a right hand: +y is the inside, +z goes to the fingers, and the thumb is at -x."""
    def shape(p):
        p = p * V(-1, 1, 1); x, y, z = p[..., 0], p[..., 1], p[..., 2]; w = 23 + 12 * step(0, 40, z); s = smax(7, np.abs(x) - w, np.abs(y + 9 - .004 * x * x) - 11.5 + .05 * z, z - 68 + .006 * x * x, -z - 24); s = smin(9, s, limb(p, (18, -4, 10), (34, -1, 34), 12, 10)); s = smin(5, s, *[limb(p, (q, -8, 40), (q * 1.05, -7, 66), 7, 9) for q in (-26, -9, 9, 26)])
        s = smax(1.5, s, -path(p, [(-30, 4, 50), (0, 3.4, 44), (24, 5, 52)], [1.5, 1.5, 1], 1), -path(p, [(30, 8, 20), (10, 3.4, 30), (2, 3, 4)], [1.5, 1.5, 1], 1)); return s + .8 * noise(p, 12, 5, 3)
    m = solid(shape, (-56, -34, -36), (52, 22, 86), 2.5, 1100); m.paint(sand(4)).light(24, .4, 32).snow(.86, rough=.3, size=9); return m.skin(24)
def finger(last=False):
    """One part of a finger, 24 metres long along z. +y is the inside."""
    def shape(p):
        q = p * V(1, 1.06, 1); s = smin(3, limb(q, (0, 0, 0), (0, 0, 24), 9.2, 8.2), ball(q, (0, -1, 0), (9.6, 9.4, 8))) if not last else smin(2, limb(q, (0, 0, 0), (0, .6, 20), 8.4, 6.6), ball(q, (0, -5.6, 21), (4.6, 1.6, 6)))
        return s + .5 * noise(p, 7, 6, 2)
    m = solid(shape, (-12, -12, -12), (12, 12, 36), 1.5, 190); m.paint(sand(6)); m.v = .72 + .28 * step(-1, .4, m.n[:, 1]); m.snow(.84, rough=.3, size=6); return m.skin(20)
def fore():
    """A broken arm: from the wrist at 0 along -z."""
    def shape(p): z = p[..., 2]; s = path(p, [(0, -9, -14), (0, -10, -60), (0, -14, -128)], [19, 27, 31], 8); return smax(3, s, -(z + 122 + 10 * noise(p * V(1, 1, 0), 15, 3, 3))) + 1.0 * noise(p, 16, 5, 3)
    m = solid(shape, (-42, -52, -140), (42, 30, 12), 3.6, 700); m.paint(sand(4)); m.c = mix(m.c, 0x6A2C38, step(4, 2, np.abs(m.p[:, 2] + 44)) * .5); m.light(40, .4, 32).snow(.6, rough=.3, size=10); return m.skin(28)
def bangle():
    """A ring of gold around the arm. The way goes through it."""
    n = 26; a = np.linspace(0, 2 * PI, n + 1); band = [(38, -4.5), (42.5, -4.0), (43.6, 0), (42.5, 4.0), (38, 4.5), (38, -4.5)]; rows = [np.stack([np.sin(a) * r, np.cos(a) * r, np.full(n + 1, z)], -1) for r, z in band]; m = sheet(rows, n + 1); p = m.p[m.f]; g = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]); c = p.mean(1); r = np.hypot(c[:, 0], c[:, 1]); axis = np.stack([c[:, 0] / r * 40, c[:, 1] / r * 40, 0 * r], -1); bad = (g * (c - axis)).sum(1) < 0; m.f[bad] = m.f[bad][:, ::-1]; m = m.flat(); m.paint(GOLD)
    for i in range(8): q = (i + .5) / 8 * 2 * PI; o = V(np.sin(q), np.cos(q), 0) * 43; e = solid(lambda p: ball(p, o, 3.2), o - 4, o + 4, 1.4, 36); e.c = mix(0x0E7C88, 0x9CFFF0, .5 + .5 * e.n[:, 1]); e.glow[:] = .75; m.add(e)
    m.snow(.75, rough=.2, size=6); return m.skin(16)

def layers(y, h, seed):
    """Steps of hard and soft stone, one above the other."""
    k = y / h * 7 + seed; return .55 * np.sin(k * 2 * PI) + .45 * np.sin(k * 3.7 * PI + 1)
def cliff(seed, w=62, h=100, faces=460):
    def shape(p):
        x, y, z = p[..., 0], p[..., 1], p[..., 2]; r = ridges(p * V(1, .10, 1), 30, seed, 3); top = h * (.80 + .20 * np.cos(x / w * 2.6 + seed) + .14 * noise(p * V(1, 0, 1), 30, seed + 3)); d = np.maximum(np.abs(x) - w * (1 - .10 * step(0, h, y)), np.abs(z) - 25 * (1 - .35 * step(0, h, y)) - 13 * (r - .5) - 3.2 * layers(y, h, seed)); return smax(3, d, y - top)
    m = solid(shape, (-w * 1.2, -70, -48), (w * 1.2, h * 1.3, 48), 4.4, faces); m.paint(sand(seed, 17, 0x7A2C34, 0xE88C5C)); m.v = .5 + .5 * step(-70, h * .6, m.p[:, 1]) * step(-.9, .5, m.n[:, 1] + .6 * ridges(m.p * V(1, .10, 1), 30, seed, 3)); m.snow(.62, rough=.2, size=14); return m.skin(36)
def mesa(seed, r=22, h=150, faces=360):
    """A high tower of red stone."""
    def shape(p):
        y = p[..., 1]; k = np.clip(-y / h, 0, 1); q = np.hypot(p[..., 0] * (1 + .25 * np.sin(seed)), p[..., 2]); a = np.arctan2(p[..., 0], p[..., 2]); d = (q - r * (.80 + .7 * k ** 1.3) * (1 + .14 * np.cos(a * 3 + seed) + .08 * np.cos(a * 5)) - 2.4 * layers(y, h, seed)) * .8; return smax(2.5, d + 5 * (.5 - ridges(p * V(1, .1, 1), 17, seed, 3)), y - 2.5 * noise(p, 14, seed))
    m = solid(shape, (-r * 2.2, -h, -r * 2.2), (r * 2.2, 10, r * 2.2), 3.8, faces); m.paint(sand(seed, 24, 0x7A2C34, 0xE88C5C)); m.v = .45 + .55 * step(-h, -10, m.p[:, 1]); m.snow(.7, rough=.12, size=9); return m.skin(28)
def chip():
    """A broken piece of stone."""
    m = solid(lambda p: smax(.1, ball(p, (0, 0, 0), (1.9, 1.3, 1.6)), p[..., 1] - .8, p[..., 0] * .7 + p[..., 2] * .6 - 1.1, -p[..., 0] * .8 + p[..., 1] * .5 - 1.2), (-2.2, -1.6, -2), (2.2, 1.6, 2), .5, 26).flat(); m.paint(sand(2)); return m.skin(8)
def scaffold():
    """Wood, ladders and lamps of the people who repair the kings. It shows how large they are."""
    parts = []; pole = lambda a, b, r=.16, c=0x8A5030: tube([a, b], [r, r * .9], 4, 1, 4).paint(c)
    for x in (-2.2, 2.2):
        for z in (-1.6, 1.6): parts.append(pole((x, -3, z), (x * .92, 15, z * .92), .2))
    for y in (3.6, 8.4, 13.2):
        d = tube([(-2.8, y, 0), (2.8, y, 0)], [(2.0, .12), (2.0, .12)], 4, 1, 4); d.paint(0xC8854C); parts.append(d); parts += [pole((-2.4, y - 4.4, 1.7), (2.4, y - .2, 1.7), .1), pole((-2.4, y + 1.1, 1.7), (2.4, y + 1.1, 1.7), .09)]
        l = tube([(1.9, y + 1.5, 1.8), (1.9, y + 2.5, 1.8)], [.42, .42], 5, 1, 4); l.c = mix(0xFFA030, 0xFFF4B0, step(0, 1, l.p[:, 1] - y - 1.5)); l.glow[:] = 1; parts.append(l)
    parts.append(pole((-2, 13, 0), (-2, 21, 0), .14)); f = Mesh([(-2, 20.8, 0), (-2, 17.6, 0), (3.4, 18.6, .6)], [[0, 1, 2], [0, 2, 1]], [(0, 0, 1)] * 3); f.paint(0x18B4B0); f.glow[:] = .3; parts.append(f); return join(parts)
def lamp():
    """A post of stone with a bowl of fire, along the edges of the way."""
    m = tube([(0, -1, 0), (0, .3, 0), (0, 2.1, 0), (0, 2.4, 0), (0, 2.7, 0)], [.34, .20, .15, .42, .50], 6, 4, 4).flat(); m.paint(sand(3, 2)); fire = tube([(0, 2.5, 0), (.04, 2.95, 0), (0, 3.6, 0)], [.40, .32, .02], 5, 2, 4); fire.c = mix(0xFF7A20, 0xFFF6B0, step(2.6, 3.3, fire.p[:, 1])); fire.glow[:] = 1; return join([m, fire])
def bird():
    m = Mesh([(0, 0, 1.1), (0, .1, -1.0), (1.4, .8, .5), (1.3, .8, -.25), (3.2, 1.0, -.7), (-1.4, .8, .5), (-1.3, .8, -.25), (-3.2, 1.0, -.7)], [[0, 2, 1], [2, 3, 1], [2, 4, 3], [0, 1, 5], [5, 1, 6], [5, 6, 7]], np.tile((0, 1.0, 0), (8, 1))); m.c = mix(0xFFE8C0, 0xC05040, step(1.2, 3.2, np.abs(m.p[:, 0]))); return m

if __name__ == "__main__":
    what = sys.argv[1:] or ["all"]; every = "all" in what
    if every or "skin" in what: skin()
    if every or "head" in what: head().save("m03_head", SNOW, SHADE); eyes().save("m03_eyes"); crown().save("m03_crown", SNOW, SHADE)
    if every or "body" in what: body().save("m03_body", SNOW, SHADE); print("NECK", np.round(NECK, 1).tolist())
    if every or "hand" in what: palm().save("m03_palm", SNOW, SHADE); finger().save("m03_finger", SNOW, SHADE); finger(True).save("m03_tip", SNOW, SHADE); fore().save("m03_fore", SNOW, SHADE); bangle().save("m03_ring", SNOW, SHADE)
    if every or "rock" in what:
        for i in (1, 2): cliff(i * 3).save(f"m03_wall{i}", SNOW, SHADE); mesa(i + 4, 18 + 5 * i).save(f"m03_mesa{i}", SNOW, SHADE); mesa(i + 4, 18 + 5 * i, faces=170).save(f"m03_mesa{i}_far", SNOW, SHADE)
        chip().save("m03_chip")
    if every or "life" in what: scaffold().save("m03_scaffold"); lamp().save("m03_lamp"); bird().save("m03_bird")
