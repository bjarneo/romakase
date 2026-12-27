"""The patterns of the ground, which repeat without a seam. The program makes data/la_pat.png. Run it alone: python art/la_land_tiles.py

Red is light and shade, green is a line or a crack, and blue is a second colour. In green and blue, 0.5 is the edge of a
shape, and the shader makes it sharp. One tile is 320 pixels wide and has 8 more pixels on each side.
"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

S, GAP, ACROSS = 320, 8, 6
K = 3
yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
fx = np.fft.fftfreq(S)[None, :]
fy = np.fft.fftfreq(S)[:, None]
far = np.hypot(fx, fy)


def soft(a, sigma):
    return np.real(np.fft.ifft2(np.fft.fft2(a) * np.exp(-2 * (math.pi * sigma * far) ** 2)))


def even(a):
    a = a - a.min()
    return a / max(1e-6, a.max())


def flat(a):
    """Give a noise the same amount of each grey."""
    order = np.argsort(np.argsort(a.ravel())).reshape(a.shape)
    return order / (a.size - 1)


def noise(seed, size, stretch=(1, 1)):
    """Soft noise with spots of about this size."""
    r = np.random.default_rng(seed).normal(size=(S, S))
    k = np.exp(-2 * (math.pi * size) ** 2 * ((fx * stretch[0]) ** 2 + (fy * stretch[1]) ** 2))
    return flat(np.real(np.fft.ifft2(np.fft.fft2(r) * k)))


def cells(seed, n, free=0.5, stretch=(1, 1)):
    """Stones: how far the edge is, how far the middle is, and a number for each stone."""
    r = np.random.default_rng(seed)
    side = max(1, round(math.sqrt(n)))
    pts = []
    for j in range(side):
        for i in range(side):
            pts.append(((i + .5 + (.5 if j % 2 else 0) + r.uniform(-free, free)) * S / side % S, (j + .5 + r.uniform(-free, free)) * S / side % S))
    first, second, who = np.full((S, S), 1e9, np.float32), np.full((S, S), 1e9, np.float32), np.zeros((S, S), np.int32)
    for k, (px, py) in enumerate(pts):
        dx, dy = np.abs(xx - px), np.abs(yy - py)
        d = np.hypot(np.minimum(dx, S - dx) * stretch[0], np.minimum(dy, S - dy) * stretch[1])
        near = d < first
        second = np.where(near, first, np.minimum(second, d))
        who = np.where(near, k, who)
        first = np.where(near, d, first)
    tone = r.uniform(0, 1, len(pts))[who]
    return (second - first) * .5, first, tone, who, pts


def draw(f):
    """Draw on a large picture that repeats, and make its edges soft."""
    im = Image.new("L", (S * K, S * K), 0)
    d = ImageDraw.Draw(im)

    class Pen:
        def _all(self, pts):
            xs, ys = [p[0] for p in pts], [p[1] for p in pts]
            for ox in (-S, 0, S):
                for oy in (-S, 0, S):
                    if max(xs) + ox > -40 and min(xs) + ox < S + 40 and max(ys) + oy > -40 and min(ys) + oy < S + 40:
                        yield [((x + ox) * K, (y + oy) * K) for x, y in pts]

        def line(self, pts, w, v=255):
            for q in self._all(pts):
                d.line(q, fill=v, width=max(1, round(w * K)), joint="curve")
                for x, y in (q[0], q[-1]):
                    e = w * K / 2
                    d.ellipse((x - e, y - e, x + e, y + e), fill=v)

        def shape(self, pts, v=255):
            for q in self._all(pts):
                d.polygon(q, fill=v)

        def oval(self, x, y, rx, ry, v=255, turn=0.0):
            c, s = math.cos(turn), math.sin(turn)
            self.shape([(x + math.cos(a / 20 * math.tau) * rx * c - math.sin(a / 20 * math.tau) * ry * s, y + math.cos(a / 20 * math.tau) * rx * s + math.sin(a / 20 * math.tau) * ry * c) for a in range(20)], v)

    f(Pen())
    a = np.asarray(im.resize((S, S), Image.BOX), np.float32) / 255
    return a


def edge(a, sigma=1.1):
    return np.clip(soft(a, sigma), 0, 1)


def width(d, w):
    """A line where the distance is 0, with this width."""
    return np.clip(.5 + (w - d) * .22, 0, 1)


def bump(a, k=1.0):
    """Light from the top left on a surface."""
    gx = np.roll(a, -1, 1) - np.roll(a, 1, 1)
    gy = np.roll(a, -1, 0) - np.roll(a, 1, 0)
    return np.clip(.5 + (gx + gy) * k, 0, 1)


TILES = {}


def tile(name):
    def keep(f):
        TILES[name] = f
        return f
    return keep


rnd = np.random.default_rng


def hatch(seed, size, cut, lines=36, w=.3, way=1):
    """Ink strokes in the dark places, as in a print. `lines` is how many go through one tile, so that they repeat."""
    n = noise(seed, size)
    much = np.clip((n - cut - .06) * 2.6, 0, 1) * min(w, .3)
    ph = ((xx * way + yy) / S * lines + (noise(seed + 1, 8) - .5) * .9) % 1
    return np.clip((much - np.abs(ph - .5) * 2 * .5) * 7 + .5, 0, 1) * (much > .02) * (noise(seed + 2, 4) > .16)


def specks(seed, n, lo, hi):
    """Dirt: small uneven spots."""
    r = rnd(seed)

    def f(p):
        for _ in range(n):
            x, y, k = r.uniform(0, S), r.uniform(0, S), r.uniform(lo, hi)
            p.shape([(x + math.cos(a) * k * r.uniform(.6, 1.2), y + math.sin(a) * k * r.uniform(.5, 1)) for a in np.linspace(0, 6.28, 7)[:-1]])
    return draw(f)


def crooked(r, x, y, t, n, step, bend):
    q = [(x, y)]
    for _ in range(n):
        t += r.uniform(-bend, bend)
        x, y = x + math.cos(t) * step, y + math.sin(t) * step
        q.append((x, y))
    return q


def splits(seed, n, long, step, w, bend=.5):
    """Cracks that split, thick at the start and thin at the end."""
    r = rnd(seed)

    def f(p):
        for _ in range(n):
            t = r.uniform(0, 6.3)
            q = crooked(r, r.uniform(0, S), r.uniform(0, S), t, long, step, bend)
            for i in range(len(q) - 1):
                p.line(q[i:i + 2], w * (1 - i / len(q) * .75))
                if r.uniform() < .3:
                    b = crooked(r, *q[i], t + r.choice((-1, 1)) * r.uniform(.7, 1.2), 3, step * .8, bend)
                    for j in range(3):
                        p.line(b[j:j + 2], w * .6 * (1 - j / 4))
    return draw(f)


def skull_at(p, x, y, k, v=255):
    p.oval(x, y - k * .3, k, k * .86, v)
    p.shape([(x - k * .55, y), (x + k * .55, y), (x + k * .42, y + k * .95), (x - k * .42, y + k * .95)], v)
    for d in (-1, 1):
        p.oval(x + d * k * .42, y - k * .16, k * .27, k * .3, 0)
    p.shape([(x, y + k * .16), (x - k * .14, y + k * .44), (x + k * .14, y + k * .44)], 0)
    for d in (-.2, .08, .32):
        p.line([(x + d * k, y + k * .66), (x + d * k, y + k * .95)], 1.0, 0)


def bone_at(p, x, y, t, n, w=3.2, v=255):
    a, b = (x, y), (x + math.cos(t) * n, y + math.sin(t) * n)
    p.line([a, b], w, v)
    for q in (a, b):
        for s in (-1, 1):
            p.oval(q[0] - math.sin(t) * w * .7 * s, q[1] + math.cos(t) * w * .7 * s, w * .8, w * .8, v)


@tile("noise")
def _():
    return noise(1, 9) * .7 + noise(2, 4) * .3, noise(3, 22), noise(4, 48)


@tile("grass")
def _():
    """Dead grass that lies flat over black earth. The second colour is small bones."""
    r = rnd(5)
    dens, way = noise(6, 26), noise(9, 40)

    def blades(p):
        for _ in range(620):
            x, y = r.uniform(0, S), r.uniform(0, S)
            if dens[int(y), int(x)] < .34:
                continue
            a = way[int(y), int(x)] * 9 + r.uniform(-.35, .35)
            n = r.uniform(5, 13)
            p.line([(x, y), (x + math.cos(a) * n * .5, y + math.sin(a) * n * .4), (x + math.cos(a + .3) * n, y + math.sin(a + .3) * n * .8)], r.choice((1.2, 1.8, 2.4)))

    def dots(p):
        for _ in range(9):
            bone_at(p, r.uniform(0, S), r.uniform(0, S), r.uniform(0, 6), r.uniform(5, 9), 2.0)
        for _ in range(26):
            p.oval(r.uniform(0, S), r.uniform(0, S), r.uniform(1, 2.2), r.uniform(1, 1.8))
    return np.clip(noise(7, 17) * .7 + noise(8, 4) * .3, 0, 1), edge(np.maximum(draw(blades), hatch(500, 24, .6))), edge(draw(dots))


@tile("leaves")
def _():
    """Rotten leaves and roots."""
    r = rnd(15)

    def leaves(p):
        for _ in range(70):
            x, y, t, n = r.uniform(0, S), r.uniform(0, S), r.uniform(0, 6.3), r.uniform(4, 8)
            p.oval(x, y, n, n * .4, 255, t)
            p.line([(x - math.cos(t) * n, y - math.sin(t) * n), (x + math.cos(t) * n * .6, y + math.sin(t) * n * .6)], .9, 0)
    return np.clip(noise(16, 20) * .75 + noise(17, 4) * .25, 0, 1), edge(np.maximum(splits(18, 13, 9, 13, 3.4), hatch(504, 26, .56, 36, .5, -1))), edge(draw(leaves))


@tile("plates")
def _():
    """Black slag. The second colour is the fire that still shows in thin cracks."""
    d, m, tone, _, _ = cells(20, 25, .46)
    d2, _, _, _, _ = cells(21, 100, .5)
    n = noise(22, 5)
    w = d + (n - .5) * 6
    lines = np.maximum(width(w, 3.0), width(d2 + (n - .5) * 4 + (noise(23, 26) < .5) * 30, .9))
    hot = np.clip(.5 + (1.0 - w) * .5, 0, 1) * np.clip((noise(25, 30) - .56) * 9, 0, 1)
    return np.clip(tone * .5 + .25 + bump(np.minimum(d, 8), .07) * .6 - .3 + (noise(24, 5) - .5) * .5, 0, 1), edge(np.maximum(lines, hatch(508, 18, .62)), .8), edge(hot, .7)


@tile("ropes")
def _():
    n, n2 = noise(30, 30), noise(31, 14)
    ph = (yy / S * 13 + n * 3.2 + n2 * .7) * math.tau
    w, e = np.sin(ph), np.cos(ph)
    crack = splits(35, 5, 9, 14, 2.6)
    return np.clip(.5 + e * .4 * noise(33, 26) + (noise(36, 4) - .5) * .3, 0, 1), edge(np.maximum(np.clip((w - .72) * 5, 0, 1) * (noise(32, 22) > .3), np.maximum(crack, hatch(511, 20, .66))), 1), edge(crack * (noise(34, 26) > .5), .6)


@tile("snow")
def _():
    """Old snow over ice, full of soot. The second colour is what somebody lost there: drops."""
    n = noise(40, 34, (.6, 1.4))
    w = np.sin((yy / S * 5 + n * 1.7) * math.tau)
    dirt = specks(41, 150, .8, 2.4)
    r = rnd(44)

    def drops(p):
        for _ in range(7):
            x, y, t = r.uniform(0, S), r.uniform(0, S), r.uniform(0, 6)
            for k in range(9):
                f = k * r.uniform(4, 8)
                p.oval(x + math.cos(t) * f + r.uniform(-5, 5), y + math.sin(t) * f + r.uniform(-4, 4), r.uniform(.8, 3.2), r.uniform(.8, 2.4))
    crust = np.clip((w * -1 - .84) * 9, 0, 1) * (noise(43, 24) > .42)
    return np.clip(.5 + w * .26 + (noise(42, 5) - .5) * .5, 0, 1), edge(np.maximum(np.maximum(crust, dirt), hatch(514, 26, .6, 30)), .9), edge(draw(drops), .7)


@tile("ice")
def _():
    """Deep ice with long cracks. The second colour is white frost along them."""
    d, _, tone, _, _ = cells(52, 9, .5)
    d = d + (noise(53, 12) - .5) * 9
    crack = np.maximum(splits(50, 9, 8, 22, 3.2, .4), width(d, 1.6))
    frost = np.clip(1.5 - np.abs(d - 5) * .6, 0, 1) * (noise(54, 7) > .5)
    r = rnd(55)

    def scratch(p):
        for _ in range(26):
            x, y, n = r.uniform(0, S), r.uniform(0, S), r.uniform(10, 40)
            p.line([(x, y), (x + n, y - n * .7)], r.choice((1.2, 2.2)))
    return np.clip(tone * .4 + noise(51, 24) * .6, 0, 1), edge(np.maximum(crack, hatch(517, 30, .58, 28)), .8), edge(np.maximum(frost, draw(scratch)), .7)


@tile("ripples")
def _():
    n, n2 = noise(60, 40), noise(61, 16)
    ph = yy / S * 11 + n * 2.4 + n2 * .55 + np.sin(xx / S * math.tau) * .2
    w, c = np.sin(ph * math.tau), np.cos(ph * math.tau)
    r = rnd(62)

    def dots(p):
        for _ in range(5):
            bone_at(p, r.uniform(0, S), r.uniform(0, S), r.uniform(0, 6), r.uniform(5, 10), 2.0)
        for _ in range(40):
            p.oval(r.uniform(0, S), r.uniform(0, S), r.uniform(1, 2.4), r.uniform(1, 1.8))
    return np.clip(.5 + c * .3 + (n - .5) * .3 + (noise(64, 4) - .5) * .25, 0, 1), edge(np.maximum(np.clip((w - .8) * 7, 0, 1) * np.clip((noise(63, 20) - .35) * 6, 0, 1), hatch(520, 26, .62, 32)), 1), edge(draw(dots), .8)


@tile("dry")
def _():
    d, _, tone, _, _ = cells(70, 81, .5)
    n = noise(71, 4)
    k = np.clip((noise(72, 34) - .25) * 4, 0, 1)
    return np.clip(tone * .4 + noise(73, 24) * .4 + noise(75, 4) * .2, 0, 1), edge(np.maximum(width(d + (n - .5) * 3.4 + (1 - k) * 9, 2.1), hatch(523, 22, .64)), .7), edge(specks(74, 40, 1, 2.4), .8)


@tile("glow")
def _():
    """Black earth with threads that shine: they grow from one thing under the ground to the next."""
    r = rnd(80)

    def roots(p):
        for _ in range(20):
            q = crooked(r, r.uniform(0, S), r.uniform(0, S), r.uniform(0, 6.3), 11, 11, .6)
            for i in range(len(q) - 1):
                p.line(q[i:i + 2], 3.6 * (1 - i / 14))

    def threads(p):
        for _ in range(9):
            q = crooked(r, r.uniform(0, S), r.uniform(0, S), r.uniform(0, 6.3), 12, 9, .7)
            for i in range(len(q) - 1):
                p.line(q[i:i + 2], 1.7 * (1 - i / 16))
                if i % 3 == 0:
                    b = crooked(r, *q[i], r.uniform(0, 6.3), 3, 7, .6)
                    p.line(b, .9)
                    p.oval(*b[-1], 1.8, 1.8)
    return np.clip(noise(81, 19) * .7 + noise(82, 4) * .3, 0, 1), edge(np.maximum(draw(roots), hatch(526, 24, .55, 34))), edge(draw(threads), .7)


@tile("flesh")
def _():
    """Skin that is stretched over something: folds, thick veins and pores."""
    d, m, tone, _, _ = cells(90, 49, .44)
    n = noise(91, 18)
    d2, _, _, _, _ = cells(92, 9, .5)
    fold = np.sin((noise(94, 26) * 7 + noise(95, 9) * .8) * math.tau)
    vein = splits(96, 10, 11, 12, 5.0, .6)
    pores = ((m < 2.6 + tone * 2.4) & (tone > .55)) * 1.0
    return np.clip(.62 - m / 44 + fold * .2 + (tone - .5) * .2 + soft(vein, 2.2) * .5 - np.roll(soft(vein, 2.2), 3, 0) * .45, 0, 1), edge(np.maximum(np.maximum(width(d2 + (noise(93, 9) - .5) * 12, 2.6), np.clip((fold - .9) * 9, 0, 1)), np.maximum(pores, hatch(529, 22, .62, 34))), .9), edge(np.clip(soft(vein, .8) * 1.4 - .25, 0, 1), .8)


@tile("facets")
def _():
    """Dark glass: each piece has its own light, a hard edge, and a white line where it can cut."""
    d, _, tone, who, pts = cells(100, 30, .5)
    a = np.zeros((S, S))
    for k in range(3):
        g, _, t, _, _ = cells(101 + k, 49, .5)
        a += t / 3
    px, py = np.array([p[0] for p in pts])[who], np.array([p[1] for p in pts])[who]
    side = ((xx - px + S / 2) % S - S / 2) + ((yy - py + S / 2) % S - S / 2)
    light = np.clip(1.6 - np.abs(d - 3.2) * .9, 0, 1) * (side < -9) * (tone > .3)
    return np.clip(tone * .75 + a * .2 - side / 260, 0, 1), edge(np.maximum(width(d, 1.7), hatch(532, 26, .64, 30)), .7), edge(light, .6)


@tile("metal")
def _():
    """Wet plates with grates and drains. The second colour is bolts and what is left of the paint."""
    r = rnd(110)
    tone = np.zeros((S, S))
    lines = np.zeros((S, S))
    x_ = 80
    for j in range(4):
        for i in range(4):
            tone[j * x_:(j + 1) * x_, i * x_:(i + 1) * x_] = r.uniform(.2, .8)
    keep_v, keep_h = r.uniform(size=(4, 4)) > .35, r.uniform(size=(4, 4)) > .35
    for j in range(4):
        for i in range(4):
            if keep_v[j, i]:
                lines[j * x_:(j + 1) * x_ + 3, i * x_:i * x_ + 4] = 1
            else:
                tone[j * x_:(j + 1) * x_, i * x_:(i + 1) * x_] = tone[j * x_ + 5, (i * x_ - 5) % S]
            if keep_h[j, i]:
                lines[j * x_:j * x_ + 4, i * x_:(i + 1) * x_ + 3] = 1
    grates = [(0, 2), (2, 1), (3, 3)]

    def grate(p):
        for j, i in grates:
            p.shape([(i * x_ + 10, j * x_ + 10), (i * x_ + 72, j * x_ + 10), (i * x_ + 72, j * x_ + 72), (i * x_ + 10, j * x_ + 72)])
            for a in range(6):
                for b in range(4):
                    p.shape([(i * x_ + 14 + b * 14.6, j * x_ + 14 + a * 9.6), (i * x_ + 24 + b * 14.6, j * x_ + 14 + a * 9.6), (i * x_ + 24 + b * 14.6, j * x_ + 17 + a * 9.6), (i * x_ + 14 + b * 14.6, j * x_ + 17 + a * 9.6)], 0)

    def bolts(p):
        for j in range(4):
            for i in range(4):
                for dx, dy in ((9, 9), (73, 9), (9, 73), (73, 73)):
                    if r.uniform() < .55:
                        p.oval(i * x_ + dx, j * x_ + dy, 2.4, 2.4)
        for k in range(5):
            p.shape([(162 + k * 15, 244), (170 + k * 15, 244), (164 + k * 15, 254), (156 + k * 15, 254)])

    def scratches(p):
        for _ in range(34):
            x, y, n = r.uniform(0, S), r.uniform(0, S), r.uniform(5, 26)
            p.line([(x, y), (x + n, y - n * r.uniform(-.4, 1))], r.choice((.9, 1.5)))
    wet = np.clip((noise(112, 24) - .6) * 6, 0, 1)
    return np.clip(tone * .5 + noise(111, 9) * .3 + wet * .45, 0, 1), edge(np.maximum(np.maximum(lines, draw(grate)), np.maximum(draw(scratches) * .9, hatch(535, 20, .66, 40))), .8), edge(draw(bolts) * (noise(113, 5) > .3), .8)


def stones(seed, rows, long, gap, uneven=.25):
    """Rows of stones with round corners."""
    r = rnd(seed)
    h = S / rows

    def f(p):
        for j in range(rows):
            x = r.uniform(0, long)
            start = x
            while x < start + S - 4:
                w = min(r.uniform(1 - uneven, 1 + uneven) * long, start + S - x)
                if start + S - x - w < long * .4:
                    w = start + S - x
                v = int(r.uniform(110, 255))
                a, b, c, e, k = x + gap / 2, x + w - gap / 2, j * h + gap / 2, (j + 1) * h - gap / 2, min(6, h * .3)
                o = [r.uniform(-1.5, 1.5) for _ in range(8)]
                p.shape([(a + k, c + o[0]), (b - k, c + o[1]), (b + o[2], c + k), (b + o[3], e - k), (b - k, e + o[4]), (a + k, e + o[5]), (a + o[6], e - k), (a + o[7], c + k)], v)
                x += w
    a = draw(f)
    return np.clip(a * 1.6 - .6, 0, 1), np.clip(1 - a * 2.4, 0, 1)


@tile("paving")
def _():
    """Wet stones. The second colour is water that shines in the joints and in the holes."""
    tone, gap = stones(120, 8, 56, 6)
    d, _, _, _, _ = cells(121, 25, .5)
    wet = np.clip((noise(124, 16) - .74) * 14, 0, 1)
    glint = wet * np.clip(1 - np.abs(((yy / S * 24 + noise(125, 14) * 1.2) % 1) - .5) * 5, 0, 1)
    return np.clip(tone * .55 + noise(122, 12) * .3 + noise(126, 3) * .15 - wet * .3, 0, 1), edge(np.maximum(np.maximum(gap, width(d + (noise(123, 26) < .55) * 30, 1.2)), hatch(538, 20, .62)), .9), edge(glint, .8)


@tile("cobble")
def _():
    d, m, tone, _, pts = cells(130, 100, .34)
    r = rnd(131)

    def heads(p):
        for x, y in pts:
            if r.uniform() < .07:
                skull_at(p, x, y, 7.5)
    return np.clip(tone * .5 + .4 * bump(np.minimum(d, 7), .14) + noise(132, 3) * .14, 0, 1), edge(np.maximum(width(d, 3.6), hatch(541, 20, .62)), .9), edge(draw(heads), .6)


@tile("planks")
def _():
    """Boards that rot. Some are broken, and one sees the black below."""
    tone, gap = stones(140, 10, 150, 4, .4)
    grain = np.sin((yy / S * 60 + noise(141, 20, (2.6, .5)) * 5) * math.tau)
    r = rnd(142)

    def holes(p):
        for _ in range(6):
            x, y, n = r.uniform(0, S), (r.integers(0, 10) + .5) * 32, r.uniform(14, 30)
            p.shape([(x, y - 12), (x + n * .5, y - 5), (x + n, y - 13), (x + n * .9, y + 3), (x + n * 1.1, y + 13), (x + n * .4, y + 6), (x - 4, y + 12), (x + 5, y)])

    def nails(p):
        for j in range(10):
            for _ in range(4):
                p.oval(r.uniform(0, S), (j + .5) * 32 + r.choice((-8, 8)), 1.8, 1.8)
    return np.clip(tone * .6 + .15 + grain * .14 + (noise(143, 5) - .5) * .2, 0, 1), edge(np.maximum(np.maximum(gap, draw(holes)), np.maximum(np.clip((grain - .82) * 4, 0, .8) * (noise(144, 14) > .5), hatch(544, 22, .66))), .8), edge(draw(nails), .8)


@tile("seabed")
def _():
    """Black sand with a film of oil. The second colour is bones and foam that dries."""
    r = rnd(151)
    ph = noise(156, 30) * 6 + noise(152, 9) * .7
    film = np.sin(ph * math.tau)

    def bits(p):
        for _ in range(9):
            bone_at(p, r.uniform(0, S), r.uniform(0, S), r.uniform(0, 6), r.uniform(6, 13), 2.2)
        for _ in range(2):
            skull_at(p, r.uniform(0, S), r.uniform(0, S), 7)
        for _ in range(30):
            p.oval(r.uniform(0, S), r.uniform(0, S), 1.5, 1.2)
    return np.clip(.45 + film * .3 + (noise(153, 5) - .5) * .4, 0, 1), edge(np.maximum(np.clip((np.sin((yy / S * 9 + noise(154, 30) * 2.4) * math.tau) - .8) * 7, 0, 1) * (noise(155, 22) > .4), hatch(547, 24, .6)), 1), edge(draw(bits), .7)


@tile("puffs")
def _():
    r = rnd(160)
    a = np.zeros((S, S))
    for _ in range(150):
        px, py, n = r.uniform(0, S), r.uniform(0, S), r.uniform(14, 40)
        dx, dy = np.abs(xx - px), np.abs(yy - py)
        d = np.hypot(np.minimum(dx, S - dx), np.minimum(dy, S - dy))
        a = np.where(d < n, np.clip(.35 + (n - d) / n * .4 - ((yy - py + S / 2) % S - S / 2) / n * .35, 0, 1), a)
    return a, np.zeros((S, S)), edge((noise(161, 3.4) > .975) * 1.0, .9)


@tile("layers")
def _():
    n = noise(170, 30) * 4 + noise(171, 9) * .5
    e = np.abs((n % .5) - .25)
    k = np.floor(n / .5 + .5)
    return np.clip(.3 + (k % 3) * .22 + (noise(172, 6) - .5) * .2, 0, 1), edge((e < .016) * (noise(173, 24) > .28) * 1.0, .9), edge((noise(174, 3.6) > .972) * 1.0, .9)


@tile("junk")
def _():
    r = rnd(180)

    def bits(p):
        for _ in range(22):
            x, y, n = r.uniform(0, S), r.uniform(0, S), r.uniform(5, 10)
            k = r.integers(0, 4)
            if k == 0:
                p.oval(x, y, n, n)
                p.oval(x, y, n * .5, n * .5, 0)
            elif k == 1:
                for q in range(7):
                    p.line([(x, y), (x + math.cos(q * .9) * n * 1.15, y + math.sin(q * .9) * n * 1.15)], 4)
                p.oval(x, y, n * .8, n * .8)
                p.oval(x, y, n * .34, n * .34, 0)
            elif k == 2:
                t = r.uniform(0, 6)
                p.line([(x, y), (x + math.cos(t) * n * 2, y + math.sin(t) * n * 2)], 3.4)
                p.oval(x, y, 4.4, 4.4)
            else:
                t = r.uniform(0, 6)
                p.shape([(x + math.cos(t + a) * n * .9, y + math.sin(t + a) * n * .9) for a in (0, 1.2, 2.9, 4.4)])

    def tracks(p):
        for _ in range(3):
            y, x = r.uniform(0, S), 0
            t = r.uniform(-.25, .25)
            for k in range(0, S, 11):
                w = 9 * math.sin(k / S * math.tau * 2 + t)
                p.line([(k, y + w), (k + 5, y + w + 9)], 3)
                p.line([(k + 5, y + w + 14), (k, y + w + 23)], 3)
    return noise(181, 15) * .6 + noise(182, 4) * .4, edge(np.maximum(np.maximum(draw(tracks), splits(183, 5, 7, 12, 2.4)), hatch(556, 20, .6)), 1), edge(draw(bits), .8)


@tile("mud")
def _():
    d, m, tone, _, _ = cells(190, 25, .5)
    n = noise(191, 12)
    r = np.hypot(m, 0) + (n - .5) * 9
    return np.clip(.55 + np.cos(r / 5.2) * .22 + (n - .5) * .5, 0, 1), edge(np.maximum(np.clip(1 - np.abs(r - 15) / 1.6, 0, 1) * (tone > .3) + np.clip(1 - np.abs(r - 7) / 1.5, 0, 1) * (tone > .6), np.maximum(splits(193, 8, 8, 13, 3.4), hatch(559, 24, .56, 34, .5, -1))), .9), edge((r < 3 + tone * 2) * (tone > .5) * 1.0, .9)


@tile("rock")
def _():
    d, m, tone, _, _ = cells(200, 25, .5)
    _, _, t2, _, _ = cells(201, 64, .5)
    n = noise(202, 5)
    return np.clip(tone * .55 + t2 * .35 + (n - .5) * .2, 0, 1), edge(np.maximum(width(d + (n - .5) * 4 + (noise(203, 24) < .36) * 20, 2.0), hatch(562, 18, .52, 34)), .8), edge(specks(204, 26, 1, 2.6), .9)


def layered(seed, rows, crack, stretch):
    n = noise(seed, 16, (2, 1))
    k = yy / S * rows + (n - .5) * 1.1
    r = rnd(seed + 1)
    tone = r.uniform(.15, .95, rows + 2)[np.clip((k % rows).astype(int), 0, rows)]
    d, _, t2, _, _ = cells(seed + 2, crack, .5, stretch)
    line = np.maximum(width(np.abs(k - np.round(k)) * S / rows, 1.3) * (noise(seed + 3, 16) > .3), width(d, 1.1) * (noise(seed + 4, 20) > .35))
    return np.clip(tone * .5 + t2 * .4 + (noise(seed + 5, 6) - .5) * .35, 0, 1), edge(np.maximum(line, hatch(seed + 350, 16, .5, 36)), .8), edge((noise(seed + 6, 4) > .965) * 1.0, .9)


@tile("cliff")
def _():
    return layered(210, 8, 49, (1.7, 1))


@tile("columns")
def _():
    r = rnd(220)
    xs = np.cumsum(r.uniform(16, 32, 40))
    xs = xs[xs < S - 12]
    w = xx + (noise(221, 30) - .5) * 7
    k = np.searchsorted(xs, w.ravel()).reshape(S, S) % len(xs)
    dist = np.min(np.abs(w[..., None] - np.append(xs, [0, S])), axis=-1)
    left = np.append(0, xs)[k]
    tone = r.uniform(.2, .8, len(xs) + 1)[k]
    caps = r.uniform(0, S, len(xs) + 1)[k]
    cut = np.abs((yy - caps + S / 2) % S - S / 2)
    return np.clip(tone * .6 + .4 * np.clip(1 - (w - left) / 24, 0, 1), 0, 1), edge(np.maximum(width(dist, 1.6), width(cut, 1.3)), .8), edge((np.abs(w - left - 6) < 1.3) * (tone > .5) * (noise(222, 12) > .4) * 1.0, .8)


@tile("icicles")
def _():
    n = noise(230, 9, (.55, 5))
    n2 = noise(231, 5, (.6, 7))
    return np.clip(n * .8 + .1, 0, 1), edge((np.abs(n - .5) < .022) * (n2 > .3) * 1.0, .9), edge((n2 > .93) * 1.0, 1)


@tile("comb")
def _():
    a = S / 8
    best, second, who = np.full((S, S), 1e9), np.full((S, S), 1e9), np.zeros((S, S))
    r = rnd(240)
    rows = 10
    for j in range(rows):
        for i in range(8):
            px, py = (i + (.5 if j % 2 else 0)) * a, j * S / rows
            dx, dy = np.abs(xx - px), np.abs(yy - py)
            d = np.hypot(np.minimum(dx, S - dx), np.minimum(dy, S - dy))
            near = d < best
            second = np.where(near, best, np.minimum(second, d))
            who = np.where(near, r.uniform(), who)
            best = np.where(near, d, best)
    d = (second - best) * .5
    return np.clip(who * .5 + best / 44, 0, 1), edge(width(d + (noise(241, 7) - .5) * 3, 3.0), .9), edge(((best < 9) & (who > .62)) * 1.0, 1)


@tile("pipes")
def _():
    r = rnd(250)
    tone, line, dots = np.full((S, S), .4), np.zeros((S, S)), np.zeros((S, S))
    x = 0
    while x < S - 8:
        w = int(min(r.choice((14, 22, 34, 50)), S - x))
        k = np.linspace(0, 1, w)
        tone[:, x:x + w] = (.25 + .6 * np.exp(-((k - .3) / .22) ** 2)) if w < 40 else r.uniform(.2, .5)
        line[:, x:x + 3] = 1
        for y in range(int(r.uniform(0, 60)), S - 6, int(r.choice((54, 80, 107)))):
            line[y:y + 3, x:x + w] = 1
            line[y + 10:y + 12, x:x + w] = 1
            if w > 20:
                dots[y + 15:y + 20, x + w // 2 - 2:x + w // 2 + 3] = 1
        x += w
    return tone, edge(line, .8), edge(dots, 1)


@tile("bricks")
def _():
    tone, gap = stones(260, 10, 46, 4, .2)
    return np.clip(tone * .65 + noise(261, 12) * .35, 0, 1), edge(gap, .8), edge((noise(262, 4.6) > .95) * 1.0, .9)


@tile("soft")
def _():
    """Stone that breaks: many cracks, and spots of the mineral."""
    d, _, tone, _, pts = cells(270, 36, .5)
    r = rnd(271)
    n = noise(272, 4)

    def gems(p):
        for x, y in pts:
            if r.uniform() < .62:
                t = r.uniform(0, 6)
                n_ = r.uniform(6, 11)
                p.shape([(x + math.cos(t + a) * n_ * k, y + math.sin(t + a) * n_ * k) for a, k in ((0, 1.2), (1.1, .7), (2.0, .9), (3.1, 1.15), (4.3, .75), (5.2, .9))])
    return np.clip(tone * .8 + .1, 0, 1), edge(width(d + (n - .5) * 3, 2.6), .8), edge(draw(gems), .9)


@tile("waves")
def _():
    """Light on water: a net of soft lines. Green has short lines for the shore."""
    d, _, _, _, _ = cells(280, 25, .5)
    d2, _, _, _, _ = cells(281, 49, .5)
    n = noise(282, 9)
    net = np.clip(1 - np.abs(d + (n - .5) * 9) / 3.4, 0, 1)
    net2 = np.clip(1 - np.abs(d2 + (n - .5) * 8) / 2.6, 0, 1)
    r = rnd(283)

    def dashes(p):
        for _ in range(40):
            x, y, n_ = r.uniform(0, S), r.uniform(0, S), r.uniform(8, 22)
            p.line([(x, y), (x + n_ * .5, y - 2.4), (x + n_, y)], 2.4)
    return np.clip(noise(284, 22) * .6 + net * .4, 0, 1), edge(np.maximum(net, net2 * .7) * (noise(285, 26) * .5 + .5), .9), edge(draw(dashes), .9)


@tile("lava")
def _():
    d, m, tone, _, _ = cells(290, 36, .5)
    n = noise(291, 6)
    crust = np.clip((d + (n - .5) * 7 - 4.5) * .3, 0, 1) * (tone > .25)
    return np.clip(noise(292, 16) * .7 + .3 * np.clip(1 - d / 12, 0, 1), 0, 1), edge(np.clip(crust, 0, 1), 1), edge(np.clip(1 - np.abs(d + (n - .5) * 5) / 2.2, 0, 1), 1)


@tile("spots")
def _():
    """Ground that is ill: scabs with a dark edge, and holes that something made."""
    d, m, tone, _, _ = cells(300, 49, .5)
    n = noise(302, 6)
    r_ = m + (n - .5) * 9
    big = 5 + tone * 11
    scab = np.clip(1.4 - np.abs(r_ - big) * .7, 0, 1) * (tone > .35)
    hole = np.clip((3.4 - r_) * .6, 0, 1) * (tone > .6)
    return np.clip(noise(301, 15) * .7 + (r_ < big) * (tone > .35) * .3, 0, 1), edge(np.maximum(np.maximum(scab, hole), hatch(550, 22, .6, 36, .5, -1)), .9), edge(specks(303, 36, 1, 2.6) * (r_ < big), .8)


@tile("bones")
def _():
    """Not sand: ground bones. Whole ones lie in it."""
    r = rnd(310)

    def f(p):
        for _ in range(34):
            bone_at(p, r.uniform(0, S), r.uniform(0, S), r.uniform(0, 6.3), r.uniform(7, 19), r.uniform(2, 3.8))
        for _ in range(8):
            skull_at(p, r.uniform(0, S), r.uniform(0, S), r.uniform(6, 10))
        for _ in range(5):
            x, y = r.uniform(0, S), r.uniform(0, S)
            for k in range(5):
                p.line([(x + k * 6, y), (x + k * 6 + 4, y - 8), (x + k * 6 + 3, y - 16)], 1.8)
            p.line([(x - 3, y), (x + 30, y + 1)], 2.6)
    ph = yy / S * 7 + noise(311, 34) * 2.2
    bones = draw(f)
    shadow = np.clip(np.roll(np.roll(bones, 2, 0), 2, 1) - bones, 0, 1)
    return np.clip(.45 + np.cos(ph * math.tau) * .2 + (noise(312, 5) - .5) * .5, 0, 1), edge(np.maximum(np.maximum(np.clip((np.sin(ph * math.tau) - .86) * 9, 0, 1) * (noise(313, 20) > .4), shadow), hatch(553, 24, .62)), .8), edge(bones, .7)


@tile("circuit")
def _():
    r = rnd(320)
    g = 20

    def tracks(p):
        for _ in range(34):
            x, y = r.integers(0, S // g) * g + 10, r.integers(0, S // g) * g + 10
            q = [(x, y)]
            t = r.integers(0, 4)
            for _ in range(r.integers(2, 5)):
                n = r.integers(1, 4) * g
                x, y = x + (n, 0, -n, 0)[t], y + (0, n, 0, -n)[t]
                q.append((x, y))
                t = (t + r.choice((1, 3))) % 4
            p.line(q, 2.4)

    def ends(p):
        for _ in range(26):
            x, y = r.integers(0, S // g) * g + 10, r.integers(0, S // g) * g + 10
            p.oval(x, y, 4.6, 4.6)
            p.oval(x, y, 2, 2, 0)
    d = np.minimum(np.abs((xx % 80) - 40), np.abs((yy % 80) - 40))
    return np.clip(noise(321, 14) * .5 + (((xx // 80 + yy // 80) % 2) * .3 + .1), 0, 1), edge(np.maximum(draw(tracks) * .95, 0), .8), edge(draw(ends), .8)


def main():
    here = Path(__file__).resolve().parent.parent / "data"
    names = list(TILES)
    size = S + GAP * 2
    rows = -(-len(names) // ACROSS)
    out = np.zeros((rows * size, ACROSS * size, 3), np.uint8)
    for k, name in enumerate(names):
        a = np.stack([np.clip(c, 0, 1) for c in TILES[name]()], -1)
        a = np.pad(a, ((GAP, GAP), (GAP, GAP), (0, 0)), "wrap")
        y, x = k // ACROSS * size, k % ACROSS * size
        out[y:y + size, x:x + size] = np.round(a * 63) * 255 / 63
    Image.fromarray(out).save(here / "la_pat.png", optimize=True)
    print("\n".join(f"const LA_{n.upper()}: u32 = {k}" for k, n in enumerate(names)))
    print(out.shape, (here / "la_pat.png").stat().st_size // 1024, "KB", file=sys.stderr)
    # A look at all of them, with the lines in black and the second colour in yellow.
    if len(sys.argv) > 1:
        a = out.astype(np.float32) / 255
        c = np.stack([a[..., 0] * .7 + .2] * 3, -1)
        l, b = np.clip((a[..., 1:2] - .5) * 6 + .5, 0, 1), np.clip((a[..., 2:3] - .5) * 6 + .5, 0, 1)
        c = c * (1 - b) + np.array([1, .8, .2]) * b
        c = c * (1 - l) + np.array([.1, .05, .15]) * l
        Image.fromarray((c * 255).astype(np.uint8)).save(sys.argv[1])


main()
