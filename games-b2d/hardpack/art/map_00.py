"""The World Tree: one trunk, the branches that carry the track, and a crown of golden leaves. All numbers are metres of the map, so the game puts it at (0, 0, 0)."""
from kit import *
import plan
SNOW, SHADE = 0xFFF8EE, 0xC9B0D6
legs, _ = plan.read(0); track, _ = plan.line(legs)
MID = V(0, 0, 372)
def at(far): return track[int(far / 3)]
def bark(p, n):
    q = noise(p, (14, 40, 14), 3, 3); c = mix(0x6E4632, 0xBC8052, .5 + .6 * q); c = c * (1 - .35 * step(.1, .8, noise(p, (5, 60, 5), 8, 2)))[:, None]; return mix(0, 0x7E8A4A, step(.35, .8, noise(p, 30, 21, 2)) * .3) + c * .9

# The hollow way through the trunk: it follows the track, 9 m above it.
def way(z): return np.interp(z, track[90:170, 2], track[90:170, 1]) + 8
def hollow(p, more=0.0): return np.maximum(np.hypot(p[..., 0] / 23, (p[..., 1] - way(p[..., 2])) / 20) - 1 - more, np.abs(p[..., 2] - 372) / 120 - 1)

def trunk():
    y = [330, 120, -120, -320, -560, -800, -1000, -1250, -1480]; r = [38, 52, 62, 66, 74, 84, 94, 112, 140]; pts = [(5 * np.sin(k * .02), k, 372 + 6 * np.cos(k * .017)) for k in y]
    def bump(p, a, t):
        low = step(.4, 1, t); ribs = ridges(np.stack([np.cos(a) * 60, p[:, 1] * .16, np.sin(a) * 60], -1), 22, 4, 3); return (ribs - .55) * 15 + 22 * low * np.cos(a * 6 + .8 * np.sin(p[:, 1] * .004)) + 3 * noise(p, 26, 9, 2)
    m = tube(pts, r, 56, 96, 30, bump, close=False); m.paint(bark); lee = m.n @ unit((-.35, .55, -.75)); m.s = step(.42, .72, lee + .5 * noise(m.p, (20, 46, 20), 6, 3)) * .95; m.v = step(-1.1, .9, ridges(np.stack([m.p[:, 0], m.p[:, 1] * .16, m.p[:, 2]], -1), 22, 4, 3) * 2 - .9) * .7 + .3
    m.cut(lambda p: hollow(p, .15)); lips = []
    # Corners that still stand in the hollow go to its edge.
    h = np.hypot(m.p[:, 0] / 23, (m.p[:, 1] - way(m.p[:, 2])) / 20); k = (h < 1.15) & (np.abs(m.p[:, 2] - 372) < 120); g = 1.15 / np.maximum(h[k], .2); y0 = way(m.p[k, 2]); m.p[k, 0] *= g; m.p[k, 1] = y0 + (m.p[k, 1] - y0) * g
    # A triangle that still goes through the hollow at any of its points goes away.
    s = [(a / 6, b / 6, 1 - a / 6 - b / 6) for a in range(7) for b in range(7 - a)]; m.f = m.f[np.min([hollow(sum(m.p[m.f[:, k]] * w[k] for k in range(3)), .135) for w in s], 0) >= 0]
    for side in (-1, 1):
        z = 372 + side * 66; m2 = tube([(np.sin(a) * 27, way(z) + np.cos(a) * 24, z + side * (3 + 4 * np.cos(a))) for a in np.linspace(PI, 3 * PI, 25)], [9 + 2.5 * np.sin(k * 1.9) for k in range(25)], 10, 44, 16, lambda p, a, t: 1.5 * noise(p, 7, 3, 2), close=False); m2.paint(bark); m2.c = m2.c * 1.15; m2.snow(.35, rough=.3, size=8); m2.v = .55 + .45 * step(-.6, .6, m2.n[:, 1] + side * m2.n[:, 2]); lips.append(m2)
    return m.add(*lips)

def tunnel():
    z = np.linspace(300, 444, 12); m = tube([(3 * np.sin(k * .05), way(k) + 1.5, k) for k in z], [27] + [23.5] * 10 + [27], 20, 44, 14, lambda p, a, t: 5 * (ridges(np.stack([np.cos(a) * 24, np.sin(a) * 24, p[:, 2] * .3], -1), 13, 3, 3) - .5), close=False).inner()
    e = np.exp(-np.minimum(m.p[:, 2] - 300, 444 - m.p[:, 2]) / 26); g = step(.1, .8, noise(m.p, 22, 12, 2)); m.c = mix(mix(0x4A2418, 0xC8702C, .25 + .75 * g), 0xD8A878, .6 * e); m.v = .5 + .5 * step(-.9, .5, noise(m.p, 7, 3, 2) + .6 * e); return m
def amber():
    """Drops of glowing amber on the walls of the hollow."""
    dice = np.random.default_rng(3); parts = []
    for i in range(26):
        z = 312 + i * 4.9; a = (.5 if i % 2 else -.5) * PI + dice.uniform(-.75, .95) * (1 if i % 2 else -1); o = V(np.sin(a) * 21.5, way(z) + 1.5 + np.cos(a) * 18.5, z); r = dice.uniform(1.0, 2.7)
        b = solid(lambda p: smin(.25, ball(p, (0, 0, 0), (r, r * 1.25, r)), ball(p, (.2, -r * 1.3, .1), r * .55)), (-r * 1.4, -r * 2.3, -r * 1.4), (r * 1.4, r * 1.6, r * 1.4), r / 5, 90); b.c = mix(0xF08018, 0xFFE28A, step(-.4, 1, b.n[:, 1] * .6 + noise(b.p, r, i))); parts.append(b.move(o))
    m = parts[0]; m.add(*parts[1:]); m.uv[:] = 0; return m

def limb_to(end, start_y, thick, tip, sag=0.0, bend=0.0, seg=14, around=12):
    """A branch from the trunk to a place."""
    e = V(*end); d = e - MID; d[1] = 0; far = np.linalg.norm(d); d = d / far; side = V(d[2], 0, -d[0]); a = MID + d * 34 + V(0, start_y, 0); pts = [a, a + (e - a) * .38 + V(0, sag, 0) + side * bend, a + (e - a) * .72 + V(0, sag * .5, 0) + side * bend * .6, e]
    m = tube(pts, [thick * 1.7, thick, (thick + tip) * .55, tip], around, seg, 18, lambda p, a, t: 1.6 * noise(p, 9, 5, 2) + thick * .12 * np.cos(a * 3 + t * 4)); m.paint(bark); return m.snow(.35, rough=.3, size=9).light(far=30, dark=.45, rays=32)

def under(far, thick=11.0, drop=70.0):
    """A branch that holds the track at a place."""
    x, y, z, wide, rim, _, yaw = at(far); return limb_to((x, y - 11, z), y - drop, thick, thick * .7, -12, 8)

def clump(seed, c, r, faces=420):
    """Many small balls of leaves on a flat cloud of them. Below they hang down a little."""
    dice = np.random.default_rng(seed); parts = []
    for i in range(26):
        a, q = i * 2.4 + dice.random(), np.sqrt((i + .5) / 26); parts.append((V(np.cos(a) * q * r * 1.05, r * (.3 * (1 - q * q) + dice.uniform(-.12, .1)), np.sin(a) * q * r * 1.05), r * dice.uniform(.2, .34)))
    def shape(p): return smin(r * .025, *[ball(p, o, (k, k * .8, k)) for o, k in parts]) + r * .03 * noise(p, r * .12, seed, 2)
    m = solid(shape, (-r * 1.6, -r * .7, -r * 1.6), (r * 1.6, r * .9, r * 1.6), r / 14, faces); k = step(-.7, .8, m.n[:, 1] + .35 * noise(m.p, r * .3, seed))
    m.c = mix(mix(0xC8502C, 0xF09A30, k), 0xFFDC6A, step(.5, 1.1, k + .5 * noise(m.p, r * .25, seed + 5))); m.snow(.8, rough=.3, size=r * .3); m.v = .62 + .38 * step(-.8, .5, m.n[:, 1]); m = m.skin(13); m.p = m.p + V(*c); return m

def crown():
    dice = np.random.default_rng(7); limbs, leaves = [], []
    # The high crown, far above the start.
    for i in range(11):
        a = i * 2.4 + .3; r = dice.uniform(130, 250); y = dice.uniform(95, 235); e = MID + V(np.sin(a) * r, y, np.cos(a) * r)
        limbs.append(limb_to(e, y - dice.uniform(50, 90), 13, 4, 14, dice.uniform(-24, 24), 12, 10)); leaves.append(clump(20 + i, e + V(0, 8, 0), dice.uniform(44, 66)))
        if i % 2: leaves.append(clump(50 + i, MID + (e - MID) * .6 + V(0, y * .12 + 30, 0), dice.uniform(34, 48), 300))
    # Branches at the side of the trunk where no track goes, down to the clouds.
    for i, (a, y, r) in enumerate([(4.4, -60, 150), (1.3, -40, 140), (5.2, -260, 170), (2.4, -330, 160), (4.2, -430, 180), (5.6, -560, 190), (3.4, -640, 160), (4.9, -760, 190), (5.9, -900, 180), (4.0, -1010, 170), (2.2, -1040, 190)]):
        e = MID + V(np.sin(a) * r, y, np.cos(a) * r); d = np.hypot(track[:, 0] - e[0], track[:, 2] - e[2]); high = track[d < 62, 1]
        if len(high) and np.abs(high - y).min() < 85: print("left out: a branch at", a, y); continue
        limbs.append(limb_to(e, y - 46, 11, 3.5, 10, 14, 12, 10)); leaves.append(clump(80 + i, e + V(0, 4, 0), 34 + 2 * i, 300))
    return limbs, leaves
def bird():
    """A white bird as large as a house, without its wings. Its front is +z, and 1 unit is 1 metre. And one wing, which starts at x = 0 and goes to +x."""
    def body(p): return smin(.5, ball(p, (0, 0, 0), (2.1, 1.9, 5.2)), path(p, [(0, .4, 4), (0, 2.4, 7.2), (0, 3.1, 9.6)], [1.5, .8, .75], .3), ball(p, (0, 3.3, 10.1), (.95, .9, 1.3)), limb(p, (0, 3.1, 11), (0, 2.6, 13.6), .42, .06), limb(p, (0, 0, -4), (0, .4, -9), 1.1, .25))
    m = solid(body, (-3, -3, -10), (3, 5, 14.5), .22, 900); m.paint(lambda p, n: mix(mix(0xD8DCF0, 0xFFFFFF, .5 + .5 * n[:, 1]), mix(0xF0A030, 0xF0A030, p[:, 2]), step(11.2, 11.7, p[:, 2])))
    for x in (-.78, .78): e = solid(lambda p: ball(p, (0, 0, 0), .34), (-.5, -.5, -.5), (.5, .5, .5), .12, 60); e.paint(0x1A1E30); m.add(e.move((x, 3.62, 10.75)))
    tail = []
    for k in range(-3, 4):
        a = k * .17; d = V(np.sin(a), .06 * abs(k), -np.cos(a)); s = V(np.cos(a), 0, np.sin(a)); tail.append([V(0, .3, -8) + d * q * (15 - abs(k)) + s * w * (.7 + 1.1 * q) * (1 - q ** 6) + V(0, 1.6 * q * q, 0) for q in np.linspace(0, 1, 6) for w in (-1, 1)])
    for t in tail: q = sheet(t, 2); q.paint(lambda p, n: mix(0xF0C8A0, 0xF08A3C, step(-10, -22, p[:, 2]))); m.add(q)
    m.s[:] = 0; rows = []
    for i in range(13):
        t = i / 12; x = 20 * t; lead = 2.6 - 3.8 * max(0, t - .42) ** 1.4 * 2 + 1.6 * np.sin(t * PI); long = (6.6 * (1 - t) ** .55 + 1.2) * (1 + .12 * (i % 2)); rows.append([(x, 1.0 + 1.6 * np.sin(t * 2.6) + .25 * np.sin(c * PI) * (1 - t), lead - long * c) for c in np.linspace(0, 1, 6)])
    w = sheet(rows, 6); f = np.repeat(np.linspace(0, 1, 6)[None], 13, 0).reshape(-1); o = np.repeat(np.linspace(0, 1, 13), 6); w.c = mix(mix(0xFFFFFF, 0xC8D0F0, step(.3, .9, f)), 0xF0944A, step(.55, 1, f) * step(.35, .8, o)); w.v = .8 + .2 * step(1, .4, f)
    if w.n[:, 1].mean() < 0: w.n = -w.n; w.f = w.f[:, ::-1]
    return m.light(dark=.6), w

def tuft(seed, r=11.0):
    """Leaves on a short branch, for places beside the track."""
    m = clump(seed, (0, 0, 0), r, 420); return m
if __name__ == "__main__":
    t = trunk(); limbs, leaves = crown(); hold = [under(150, 12, 140), under(240, 12, 110)] + [under(f, k) for f, k in ((520, 12), (700, 13), (880, 13), (1050, 10), (1230, 13), (1400, 12), (1560, 14), (1960, 15))]
    roots = [tube([MID + V(np.sin(a) * 50, -1080, np.cos(a) * 50), MID + V(np.sin(a) * 140, -1230, np.cos(a) * 140), MID + V(np.sin(a + .2) * 250, -1340, np.cos(a + .2) * 250), MID + V(np.sin(a + .35) * 370, -1470, np.cos(a + .35) * 370)], [38, 24, 16, 8], 14, 16, 26, lambda p, b, t: 3 * noise(p, 16, 4, 2)).paint(bark).snow(.45, rough=.3, size=14).light(far=40, dark=.5, rays=32) for a in (.3, 1.2, 2.2, 3.0, 5.4)]
    a, b = limbs[0].copy(), leaves[0].copy(); a.add(*limbs[1:]); b.add(*leaves[1:16]); d = leaves[16].copy().add(*leaves[17:]); h = hold[0].copy().add(*hold[1:], *roots)
    for m, n in ((t, "m00_trunk"), (a, "m00_limbs"), (h, "m00_hold"), (b, "m00_crown"), (d, "m00_leaves"), (tunnel(), "m00_tunnel"), (amber(), "m00_amber"), (tuft(5), "m00_tuft1"), (tuft(9, 14), "m00_tuft2")): m.save(n, SNOW, SHADE)
    b1, w1 = bird(); b1.save("m00_bird"); w1.save("m00_wing")
    if len(sys.argv) > 1: look(sys.argv[1], [b1.copy().add(w1), t.copy().add(a, h, b, d)], 900, .5, .12)
