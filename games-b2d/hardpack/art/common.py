"""The things that many mountains have: pines with heavy snow, rocks, and their simple forms for far away."""
from kit import *

def pine(seed, high, wide, lean=0.0):
    """Branches in layers that hang down under the snow. Each layer has its own arms."""
    dice = np.random.default_rng(seed); layers = []
    n = 7
    for i in range(n):
        t = i / (n - 1); y = high * (0.13 + 0.8 * t ** 0.92); r = wide * (1 - t) ** 0.82 + 0.16; arms = int(round(8 - 3.5 * t)); layers.append((y, r, arms, dice.random() * 6.28, dice.random(arms) * 0.35 + 0.82))
    def shape(p):
        q = p - np.stack([lean * (p[..., 1] / high) ** 2, 0 * p[..., 1], 0 * p[..., 1]], -1); w = np.hypot(q[..., 0], q[..., 2]); a = np.arctan2(q[..., 0], q[..., 2]); d = [w - 0.2 * (1 - q[..., 1] / high * 0.8)]
        for y, r, arms, turn, long in layers:
            u = (a + turn) / (2 * PI) * arms; k = np.floor(u).astype(int) % arms; f = np.abs(u - np.floor(u) - 0.5) * 2; reach = r * long[k] * (1 - 0.42 * f ** 1.6)
            droop = y - 0.42 * r * (w / max(r, .1)) ** 1.5; thick = (0.17 + 0.16 * r) * (1 - 0.55 * w / np.maximum(reach, 1e-3))
            d.append(np.maximum(np.abs(q[..., 1] - droop) - np.maximum(thick, 0.02), w - reach) * 0.7)
        return smin(0.05, *d) + 0.035 * noise(p, 0.28, seed) - 0.02
    m = solid(shape, (-wide - .6, -.4, -wide - .6), (wide + .6 + lean, high + .3, wide + .6), .075, 760)
    m.paint(lambda p, n: mix(mix(0x1F4A44, 0x3C7A58, .5 + .5 * noise(p, .5, 3, 2)), 0x4A3428, step(.35, .16, np.hypot(p[:, 0], p[:, 2])) * step(high * .3, 0, p[:, 1])))
    return m.snow(.42, rough=.32, size=.42).light(far=1.6, dark=.3)

def far_pine(m):
    """Four cones that stand in each other, with the colours of the near form at each height."""
    high, points = m.p[:, 1].max(), []; f, n, col, s, v = [], [], [], [], []; q = []
    for i in range(4):
        y0, y1 = high * (.1 + .21 * i), high * min(1, .1 + .21 * i + .36); band = np.abs(m.p[:, 1] - y0 - .06 * high) < .1 * high; w = np.hypot(m.p[band, 0], m.p[band, 2]); r = np.quantile(w, .93) if band.any() else .4; mid = m.p[np.abs(m.p[:, 1] - y1) < .12 * high][:, [0, 2]].mean(0)
        for k in range(7):
            a = 2 * PI * (k + .5 * i) / 7; b = 2 * PI * (k + 1 + .5 * i) / 7
            for t in ((r * np.sin(a) + mid[0], y0, r * np.cos(a) + mid[1]), (r * np.sin(b) + mid[0], y0, r * np.cos(b) + mid[1]), (mid[0], y1, mid[1])): q.append(t); up = .55; n.append(unit((np.sin((a + b) / 2 if t[1] == y1 else a if len(q) % 3 == 1 else b), up, np.cos((a + b) / 2 if t[1] == y1 else a if len(q) % 3 == 1 else b)))); tip = t[1] == y1; s.append(.8 if tip else .42); v.append(.95 if tip else .62)
    o = Mesh(q, np.arange(len(q)).reshape(-1, 3), n); o.c[:] = m.c.mean(0); o.s, o.v = np.array(s), np.array(v); return o

def rock(seed, w, h, d, faces=300):
    dice = np.random.default_rng(seed); cuts = [(unit(dice.normal(size=3) * (1, .7, 1)), dice.uniform(.62, .95)) for _ in range(9)]
    def shape(p):
        q = (p - V(0, h * .32, 0)) / V(w, h, d); k = smax(.03, *[q @ n - r for n, r in cuts], np.linalg.norm(q, axis=-1) - 1.05); return (k * min(w, h, d) + .09 * noise(p, .7, seed, 3)) * .8
    m = solid(shape, (-w * 1.2, -h * .5, -d * 1.2), (w * 1.2, h * 1.6, d * 1.2), max(w, h, d) / 26, faces)
    m.paint(lambda p, n: mix(0x5C5870, 0x9A93A6, .45 + .35 * noise(p, (1.6, .25, 1.6), seed + 3, 2) + .2 * n[:, 1])); return m.snow(.6, size=.7).light(dark=.4)

def gate():
    """A soft arch, full of air, as at a race, with a cloth of squares in its middle. 27 m wide."""
    a = np.linspace(-.16, PI + .16, 25); m = tube([(np.cos(t) * 14.6, max(-.6, np.sin(t) ** .8 * 9.4) if np.sin(t) > 0 else -.6, 0) for t in a], [1.35] * 25, 12, 48, 4, lambda p, b, t: .16 * np.abs(np.sin(t * PI * 24)) - .1)
    k = np.floor(np.arange(len(m.p)) // 13 / 2).astype(int) % 2; m.c = np.where(k[:, None] == 0, rgb(MAIN), rgb(OTHER)); m.v = .72 + .28 * step(-.8, .4, m.n[:, 1]); m.snow(.72, rough=.2, size=1.2)
    for i in range(14):
        for j in range(3):
            x, y = -7 + i, 8.35 - j; q = sheet([[(x, y, 1.5), (x + 1, y, 1.5)], [(x, y - 1, 1.42), (x + 1, y - 1, 1.42)]], 2); q.c[:] = rgb(0x1B2136 if (i + j) % 2 else 0xF7F4EC); q.n[:] = (0, .35, .94); back = q.copy(); back.p[:, 2] = 2.9 - back.p[:, 2] - 2.9; back.p[:, 2] = -q.p[:, 2]; back.n[:, 2] *= -1; back.f = back.f[:, ::-1]; m.add(q, back)
    q = m.p[m.f]; g = np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0]); w = (g * m.n[m.f].sum(1)).sum(1) < 0; m.f[w] = m.f[w][:, ::-1]; return m
def pole():
    m = tube([(0, -.3, 0), (0, 2.1, 0)], [.075, .06], 5, 6, 2); m.c = np.where((np.floor(m.p[:, 1] / .5) % 2)[:, None] == 0, rgb(MAIN), rgb(OTHER)); m.v[:] = 1; return m

if __name__ == "__main__":
    g, o = gate(), pole(); g.save("gate"); o.save("pole")
    a, b, c = pine(3, 7.4, 2.1), pine(8, 9.6, 2.3, .3), pine(12, 5.0, 1.9)
    r1, r2, r3 = rock(4, 1.5, 1.1, 1.2), rock(9, 1.1, 2.3, 1.0), rock(15, 2.6, 1.5, 1.8)
    for m, n in ((a, "pine1"), (b, "pine2"), (c, "pine3")): m.save(n); far_pine(m).save(n + "_far")
    for m, n in ((r1, "rock1"), (r2, "rock2"), (r3, "rock3")): m.save(n); m.fewer(48).save(n + "_far")
    if len(sys.argv) > 1: look(sys.argv[1], [a, far_pine(a), c, far_pine(c), r1, r2, r3, g, o], 420)
