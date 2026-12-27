"""Shapes that the plants, stones and ruins of all lands share, and the list of all of them.

A part in white and violet greys gets a colour of its planet in the game: the tint. A part with the tint "" keeps its own colours.
"""
import math
import random

from kit import INK, at, box, cel, line, oval, path, ring

T0, T1, T2, T3 = "#ffffff", "#bfb2d8", "#8d80b2", "#fffdf4"
TINTS = ["", "a", "b", "c", "rock", "cap", "other", "foam", "road", "shade"]
MOVES = ["", "sway", "breathe", "glow", "turn", "bob", "blink", "swing", "flame", "flow", "light"]
SORTS = ["mark", "large", "middle", "small", "rim", "deep"]
LIST, OLD = [], {}


class L:
    """One layer of a thing: its drawing, which colour of the planet it gets, how it moves, and the point that it turns around."""

    def __init__(self, body, tint="", move="", at=(0, 0)):
        self.body, self.tint, self.move, self.at = body, tint, move, at


def P(name, land, sort, r, *layers, only=99, many=4, sway=0.0, wide=None, scale=0.6):
    """A thing that stayed as it was. `r` is how much of it stops a walker, `many` how often it grows, `sway` how far it leans in the wind, `wide` its shadow."""
    OLD[name] = dict(name=name, land=land, sort=sort, r=r, layers=layers, only=only, many=many, sway=sway, wide=wide or max(r * 1.5, 14), scale=scale)


# ------------------------------------------------------------------------------------------ shapes

def f(v):
    return f"{v:.1f}".rstrip("0").rstrip(".")


def sm(pts, closed=True, k=.18):
    """A soft line through all points."""
    n = len(pts)
    d = f"M{f(pts[0][0])},{f(pts[0][1])} "
    for i in range(n if closed else n - 1):
        p0, p1, p2, p3 = (pts[(i + j) % n] if closed else pts[min(n - 1, max(0, i + j))] for j in (-1, 0, 1, 2))
        d += f"C{f(p1[0] + (p2[0] - p0[0]) * k)},{f(p1[1] + (p2[1] - p0[1]) * k)} {f(p2[0] - (p3[0] - p1[0]) * k)},{f(p2[1] - (p3[1] - p1[1]) * k)} {f(p2[0])},{f(p2[1])} "
    return d + ("Z" if closed else "")


def poly(pts):
    return "M" + " L".join(f"{f(x)},{f(y)}" for x, y in pts) + " Z"


def tube(pts, w0, w1, tip=True):
    """A stem along these points, which gets thinner."""
    left, right = [], []
    n = len(pts)
    for i, (x, y) in enumerate(pts):
        a, b = pts[max(0, i - 1)], pts[min(n - 1, i + 1)]
        t = math.atan2(b[1] - a[1], b[0] - a[0])
        w = (w0 + (w1 - w0) * i / (n - 1)) / 2
        left.append((x + math.sin(t) * w, y - math.cos(t) * w))
        right.append((x - math.sin(t) * w, y + math.cos(t) * w))
    return sm(left + right[::-1], True, .15)


def leaf(x, y, n, w, turn):
    """A leaf that starts at a point. `turn` is in degrees, and 0 points up."""
    a = math.radians(turn)
    s, c = math.sin(a), -math.cos(a)
    q = lambda u, v: f"{f(x + s * u - c * v)},{f(y + c * u + s * v)}"
    return f"M{q(0, 0)} C{q(n * .25, w)} {q(n * .7, w * .8)} {q(n, 0)} C{q(n * .7, -w * .8)} {q(n * .25, -w)} {q(0, 0)} Z"


def rib(x, y, n, turn, share=.8):
    a = math.radians(turn)
    return f"M{f(x + math.sin(a) * n * .12)},{f(y - math.cos(a) * n * .12)} L{f(x + math.sin(a) * n * share)},{f(y - math.cos(a) * n * share)}"


def boulder(seed, w, h, base=T0, shade=T1, dark=T2, ink=5, cracks=True):
    """A stone with a flat bottom at y = 0, a light top and cut sides."""
    r = random.Random(seed)
    n = 7
    pts = []
    for i in range(n):
        a = math.pi + i / (n - 1) * math.pi
        k = r.uniform(.86, 1.08)
        pts.append((math.cos(a) * w / 2 * k, math.sin(a) * h * k if 0 < i < n - 1 else -h * r.uniform(.05, .22)))
    low = [(w * .4, 2), (w * .1, 7), (-w * .28, 5)]
    d = poly(pts + low)
    mid = [(x * .62 + r.uniform(-.05, .05) * w, y * r.uniform(.5, .62)) for x, y in pts[1:-1]]
    top = poly(pts[1:-1] + mid[::-1])
    out = path(d, shade, 0) + path(poly([pts[-2], pts[-1], *low[:2], mid[-1]]), dark) + path(top, base) + path(poly([pts[0], pts[1], mid[0], (-w * .3, -h * .06)]), base, 0, more='opacity=".45"')
    out += line(poly(mid).replace(" Z", ""), dark, 2.6)
    if cracks:
        x, y = mid[len(mid) // 2]
        out += line(f"M{f(x)},{f(y)} l{f(w * .05)},{f(h * .16)} l{f(-w * .06)},{f(h * .1)} l{f(w * .04)},{f(h * .12)}", INK, 2.4)
    return out + path(d, "none", ink)


def crystal(x, y, w, h, turn=0, base=T0, shade=T1, dark=T2, ink=5):
    a, b = w * .5, w * .16
    d = f"M{f(-a)},0 L{f(-a * .92)},{f(-h * .74)} L{f(-b * .4)},{f(-h)} L{f(a * .9)},{f(-h * .7)} L{f(a)},0 L{f(b)},{f(w * .16)} Z"
    body = path(d, shade) + path(f"M{f(-a)},0 L{f(-a * .92)},{f(-h * .74)} L{f(-b * .4)},{f(-h)} L{f(-b)},{f(-h * .6)} L{f(-b * .7)},{f(w * .1)} Z", base)
    body += path(f"M{f(a * .9)},{f(-h * .7)} L{f(a)},0 L{f(b * 2.4)},{f(w * .1)} L{f(b * 1.9)},{f(-h * .54)} Z", dark)
    body += line(f"M{f(-a * .62)},{f(-h * .2)} V{f(-h * .62)}", "#ffffff", max(2, w * .07)) + path(d, "none", ink)
    return at(x, y, body, turn)


def gear(x, y, r, teeth, fill, w=5, hole=.36, more=""):
    pts = []
    for i in range(teeth):
        a = i / teeth * math.tau
        s = math.tau / teeth
        for k, q in ((-.3, .82), (-.2, 1), (.2, 1), (.3, .82)):
            pts.append((x + math.cos(a + k * s) * r * q, y + math.sin(a + k * s) * r * q))
    return path(poly(pts), fill, w) + more + (oval(x, y, r * hole, r * hole, INK) if hole else "")


def bolts(pts, r=2.6, c="#fff"):
    return "".join(oval(x, y, r + 1.6, r + 1.6, INK) + oval(x - .6, y - .6, r, r, c) for x, y in pts)


def stripes(x, y, w, h, n=5):
    """A band in yellow and black."""
    s = w / n
    out = path(box(x, y, w, h, 2), "#ffc83b")
    for i in range(n):
        out += path(f"M{f(x + i * s)},{f(y + h)} l{f(s * .5)},{f(-h)} h{f(s * .5)} l{f(-s * .5)},{f(h)} Z", INK)
    return out + path(box(x, y, w, h, 2), "none", 4)


def spots(seed, n, x, y, rx, ry, lo, hi, c, more=""):
    r = random.Random(seed)
    out = ""
    for _ in range(n):
        a, k, s = r.uniform(0, 6.3), math.sqrt(r.uniform(0, 1)), r.uniform(lo, hi)
        out += oval(round(x + math.cos(a) * k * rx, 1), round(y + math.sin(a) * k * ry, 1), round(s, 1), round(s * .8, 1), c, 0, more)
    return out


def clip(d, body):
    from kit import new_id
    c = new_id()
    return f'<clipPath id="{c}"><path d="{d}"/></clipPath><g clip-path="url(#{c})">{body}</g>'


def cap(x, y, w, h, base=T0, shade=T1, ink=5, under="#e8d4c0", under2="#a88a94"):
    """The hat of a mushroom: the point is the middle of its lower edge."""
    d = f"M{f(x - w / 2)},{f(y)} C{f(x - w * .52)},{f(y - h * .8)} {f(x - w * .22)},{f(y - h)} {f(x)},{f(y - h)} C{f(x + w * .22)},{f(y - h)} {f(x + w * .52)},{f(y - h * .8)} {f(x + w / 2)},{f(y)} C{f(x + w * .3)},{f(y + h * .16)} {f(x - w * .3)},{f(y + h * .16)} {f(x - w / 2)},{f(y)} Z"
    return d, cel(d, base, shade, ink, -w * .05, -h * .1)


def face(x, y, s, asleep=False, c=INK):
    if asleep:
        e = line(f"M{-15},0 q6,6 12,0 M{4},0 q6,6 12,0", c, 3.6) + line("M-3,11 q4,3 8,0", c, 3)
    else:
        e = oval(-9, 0, 4, 5.4, c) + oval(10, 0, 4, 5.4, c) + oval(-10, -2, 1.5, 1.7, "#fff") + oval(9, -2, 1.5, 1.7, "#fff") + line("M-4,11 q5,5 10,0", c, 3.2)
    return at(x, y, e, 0, s)


def flame(x, y, w, h, colors=("#ff7a2a", "#ffc23d", "#fff2a8")):
    out = ""
    for k, c in enumerate(colors):
        s = 1 - k * .3
        out += path(f"M{f(x - w / 2 * s)},{f(y - h * .22 * s)} C{f(x - w * .62 * s)},{f(y - h * .6 * s)} {f(x - w * .1 * s)},{f(y - h * .62 * s)} {f(x - w * .04 * s)},{f(y - h * s)} C{f(x + w * .22 * s)},{f(y - h * .8 * s)} {f(x + w * .16 * s)},{f(y - h * .62 * s)} {f(x + w * .3 * s)},{f(y - h * .66 * s)} C{f(x + w * .62 * s)},{f(y - h * .3 * s)} {f(x + w * .4 * s)},{f(y)} {f(x)},{f(y)} C{f(x - w * .3 * s)},{f(y)} {f(x - w * .46 * s)},{f(y - h * .06)} {f(x - w / 2 * s)},{f(y - h * .22 * s)} Z", c, 5 if k == 0 else 0)
    return out


def tufts(seed, x0, x1, y, h, c="#fff", ink=3):
    """Grass at the foot of a thing."""
    r = random.Random(seed)
    out, x = "", x0
    while x < x1:
        n = h * r.uniform(.6, 1.1)
        out += path(f"M{f(x - 7)},{f(y)} Q{f(x - 9)},{f(y - n * .6)} {f(x - 12)},{f(y - n)} Q{f(x - 3)},{f(y - n * .75)} {f(x)},{f(y - n * .36)} Q{f(x + 2)},{f(y - n * .9)} {f(x + 11)},{f(y - n * .95)} Q{f(x + 8)},{f(y - n * .5)} {f(x + 8)},{f(y)} Z", c, min(ink, 2.8))
        x += r.uniform(15, 24)
    return out
