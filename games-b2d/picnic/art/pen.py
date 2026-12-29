"""The pen: soft shapes with a thick outline and flat tones."""
import math
import random

INK = "#1d1420"


class Sheet:
    """One SVG file. Each part in it is one picture of the game."""

    def __init__(self, name, box=(-120, -170, 240, 240), scale=1.0):
        self.name, self.box, self.scale = name, box, scale
        self.defs, self.parts, self.n = [], [], 0

    def toon(self, d, base, inner="", w=4.5, more=""):
        """A shape with an outline of `w` outside it. `inner` stays inside the shape."""
        self.n += 1
        c = f"{self.name}{self.n}"
        self.defs.append(f'<clipPath id="{c}"><path d="{d}"/></clipPath>')
        line_ = f'stroke="{INK}" stroke-width="{2 * w}" stroke-linejoin="round"' if w else ""
        return (f'<g {more}><path d="{d}" fill="{base}" {line_}/>'
                f'<g clip-path="url(#{c})"><path d="{d}" fill="{base}"/>{inner}</g></g>')

    def fade(self, stops, turn=90):
        """A fill whose colour changes along a line. `stops` holds colours, or pairs of a colour and how solid it is."""
        self.n += 1
        c = f"{self.name}f{self.n}"
        s = ""
        for i, q in enumerate(stops):
            color, a = q if isinstance(q, tuple) else (q, 1)
            s += f'<stop offset="{i / (len(stops) - 1)}" stop-color="{color}" stop-opacity="{a}"/>'
        self.defs.append(f'<linearGradient id="{c}" gradientTransform="rotate({turn} .5 .5)">{s}</linearGradient>')
        return f"url(#{c})"

    def ball(self, stops, fx=0.5, fy=0.5):
        self.n += 1
        c = f"{self.name}b{self.n}"
        s = ""
        for i, q in enumerate(stops):
            color, a = q if isinstance(q, tuple) else (q, 1)
            s += f'<stop offset="{i / (len(stops) - 1)}" stop-color="{color}" stop-opacity="{a}"/>'
        self.defs.append(f'<radialGradient id="{c}" cx="{fx}" cy="{fy}" r=".5">{s}</radialGradient>')
        return f"url(#{c})"

    def part(self, name, body, pivot=(0, 0)):
        self.parts.append(f'<g id="{name}" data-pivot="{pivot[0]},{pivot[1]}">{body}</g>')

    def save(self, out):
        x, y, w, h = self.box
        (out / f"{self.name}.svg").write_text(
            f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{x} {y} {w} {h}" data-scale="{self.scale}">'
            f'<defs>{"".join(self.defs)}</defs>{"".join(self.parts)}</svg>')


# ------------------------------------------------------------------ shapes: each one is a path

def ell(cx, cy, rx, ry=None):
    ry = rx if ry is None else ry
    return f"M{cx - rx},{cy} A{rx},{ry} 0 1 1 {cx + rx},{cy} A{rx},{ry} 0 1 1 {cx - rx},{cy} Z"


def blob(pts, k=1.0, close=True):
    """A soft line through all points."""
    n = len(pts)
    d = f"M{pts[0][0]:.1f},{pts[0][1]:.1f}"
    for i in range(n if close else n - 1):
        p0 = pts[(i - 1) % n] if close or i > 0 else pts[0]
        p1, p2 = pts[i], pts[(i + 1) % n]
        p3 = pts[(i + 2) % n] if close or i + 2 < n else pts[n - 1]
        c = k / 6
        d += (f"C{p1[0] + (p2[0] - p0[0]) * c:.1f},{p1[1] + (p2[1] - p0[1]) * c:.1f} "
              f"{p2[0] - (p3[0] - p1[0]) * c:.1f},{p2[1] - (p3[1] - p1[1]) * c:.1f} {p2[0]:.1f},{p2[1]:.1f}")
    return d + ("Z" if close else "")


def box(x, y, w, h, r=6):
    r = min(r, w / 2, h / 2)
    return (f"M{x + r},{y} H{x + w - r} Q{x + w},{y} {x + w},{y + r} V{y + h - r} Q{x + w},{y + h} {x + w - r},{y + h} "
            f"H{x + r} Q{x},{y + h} {x},{y + h - r} V{y + r} Q{x},{y} {x + r},{y} Z")


def curls(cx, cy, rx, ry, n=11, bulge=0.3, phase=0.0, seed=1, wild=0.1):
    """Round bumps along an ellipse: hair, wool, clouds and crowns of trees."""
    dice = random.Random(seed)
    turns = [phase + 2 * math.pi * (i + dice.uniform(-wild, wild)) / n for i in range(n)]
    pts = [(cx + rx * math.cos(a), cy + ry * math.sin(a)) for a in turns]
    d = f"M{pts[0][0]:.1f},{pts[0][1]:.1f}"
    for i in range(n):
        a, b = turns[i], turns[(i + 1) % n] + (2 * math.pi if i == n - 1 else 0)
        x1, y1 = pts[(i + 1) % n]
        k = 1 + bulge * dice.uniform(0.85, 1.15)
        m1, m2 = a + (b - a) * 0.1, a + (b - a) * 0.9
        d += (f"C{cx + rx * k * math.cos(m1):.1f},{cy + ry * k * math.sin(m1):.1f} "
              f"{cx + rx * k * math.cos(m2):.1f},{cy + ry * k * math.sin(m2):.1f} {x1:.1f},{y1:.1f}")
    return d + "Z"


def tufts(cx, cy, rx, ry, n=20, long=0.18, seed=1, lean=0.1):
    """Points along an ellipse: fur, spines and grass."""
    dice = random.Random(seed)
    d = ""
    for i in range(n):
        a, m, b = 2 * math.pi * i / n, 2 * math.pi * (i + .5) / n, 2 * math.pi * (i + 1) / n
        k = 1 + long * dice.uniform(0.75, 1.25)
        x, y = cx + rx * math.cos(a), cy + ry * math.sin(a)
        if i == 0:
            d = f"M{x:.1f},{y:.1f}"
        d += (f"Q{cx + rx * (1 + long * .5) * math.cos(a + .03):.1f},{cy + ry * (1 + long * .5) * math.sin(a + .03):.1f} "
              f"{cx + rx * k * math.cos(m + lean):.1f},{cy + ry * k * math.sin(m + lean):.1f} "
              f"L{cx + rx * math.cos(b):.1f},{cy + ry * math.sin(b):.1f}")
    return d + "Z"


def leaf(x, y, turn, long, wide):
    a = math.radians(turn)
    dx, dy = math.cos(a), math.sin(a)
    tx, ty = x + dx * long, y + dy * long
    mx, my = x + dx * long * .45, y + dy * long * .45
    return (f"M{x:.1f},{y:.1f} Q{mx - dy * wide:.1f},{my + dx * wide:.1f} {tx:.1f},{ty:.1f} "
            f"Q{mx + dy * wide:.1f},{my - dx * wide:.1f} {x:.1f},{y:.1f} Z")


def star_(x, y, r, points=5, inner=0.48, turn=-90, soft=False):
    p = []
    for i in range(points * 2):
        a = math.radians(turn + i * 180 / points)
        k = r if i % 2 == 0 else r * inner
        p.append((x + k * math.cos(a), y + k * math.sin(a)))
    if soft:
        return blob(p, 0.8)
    return "M" + "L".join(f"{a:.1f},{b:.1f}" for a, b in p) + "Z"


# ------------------------------------------------------------------ strokes and fills

def path(d, fill="none", stroke=None, w=0.0, more=""):
    s = f' stroke="{stroke}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"' if stroke else ""
    return f'<path d="{d}" fill="{fill}"{s} {more}/>'


def line(d, color=INK, w=4.0, more=""):
    return path(d, "none", color, w, more)


def rope(d, color, w=5.0, ink=4.0):
    """A thick line with an outline: stems, sticks, arms."""
    return line(d, INK, w + 2 * ink) + line(d, color, w)


def dot(x, y, rx, ry=None, fill="#fff", stroke=None, w=0.0, more=""):
    s = f' stroke="{stroke}" stroke-width="{w}"' if stroke else ""
    return f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{rx if ry is None else ry}" fill="{fill}"{s} {more}/>'


def at(x, y, body, turn=0, sx=1.0, sy=None):
    return f'<g transform="translate({x} {y}) rotate({turn}) scale({sx} {sx if sy is None else sy})">{body}</g>'


def shine(x, y, rx, ry, turn=-25, a=0.6):
    return f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry}" fill="#fff" opacity="{a}" transform="rotate({turn} {x} {y})"/>'


def star(x, y, r, fill, stroke=None, w=0.0, points=5, inner=0.48, turn=-90):
    return path(star_(x, y, r, points, inner, turn), fill, stroke, w)


# ------------------------------------------------------------------ faces

def eye(x, y, r=5.0, tall=1.35):
    """An open eye: a dark drop with two lights in it."""
    return dot(x, y, r, r * tall, INK) + dot(x + r * .28, y - r * .5, r * .42, r * .46) + dot(x - r * .35, y + r * .55, r * .2)


def shut(x, y, r=6.0, w=3.4, happy=False):
    """A closed eye: asleep, or happy."""
    if happy:
        return line(f"M{x - r},{y + r * .4} Q{x},{y - r * .95} {x + r},{y + r * .4}", INK, w)
    return line(f"M{x - r},{y - r * .2} Q{x},{y + r * .85} {x + r},{y - r * .2}", INK, w)


def smile(x, y, r=6.0, w=3.0):
    return line(f"M{x - r},{y} Q{x},{y + r * 1.05} {x + r},{y}", INK, w)


def wow(x, y, r=6.0, tongue="#ff7b8a"):
    """An open mouth that laughs or sings."""
    return (path(f"M{x - r},{y - r * .35} Q{x},{y - r * .05} {x + r},{y - r * .35} C{x + r * 1.05},{y + r * 1.25} {x - r * 1.05},{y + r * 1.25} {x - r},{y - r * .35} Z", "#6b1f35", INK, 2.6)
            + dot(x, y + r * .58, r * .5, r * .28, tongue))


def blush(x, y, rx=6, ry=4, color="#ff6b7d", a=0.5):
    return f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry}" fill="{color}" opacity="{a}"/>'


def eyes(pose, x0, x1, y, r=5.0, w=3.4):
    """Both eyes: `sleep`, `a` with open eyes, or `b`, which is happy."""
    if pose == "sleep":
        return shut(x0, y, r * 1.2, w) + shut(x1, y, r * 1.2, w)
    if pose == "b":
        return shut(x0, y, r * 1.2, w, True) + shut(x1, y, r * 1.2, w, True)
    return eye(x0, y, r) + eye(x1, y, r)


def mouth(pose, x, y, r=6.0):
    if pose == "sleep":
        return line(f"M{x - r * .5},{y} Q{x},{y + r * .4} {x + r * .5},{y}", INK, 2.6)
    if pose == "b":
        return wow(x, y, r)
    return smile(x, y, r)


# ------------------------------------------------------------------ round things, seen from above at an angle

def side_of(cx, cy, rx, ry, h, foot=1.0):
    """The outline of a round thing with a flat top: its foot has its middle at cy, and its top is `h` higher."""
    b = rx * foot
    return (f"M{cx - rx},{cy - h} L{cx - b},{cy} A{b},{ry * foot} 0 0 0 {cx + b},{cy} L{cx + rx},{cy - h} "
            f"A{rx},{ry} 0 0 0 {cx - rx},{cy - h} Z")


def can(s, cx, cy, rx, ry, h, side, dark, top, light=None, inner="", on_top="", w=5.0, foot=1.0, rim=0):
    """A round thing with a flat top. `inner` is drawn on its side, and `on_top` on its top."""
    shade = path(f"M{cx + rx * .25},{cy - h - ry} H{cx + rx * 1.2} V{cy + ry * 1.2} H{cx - rx * .1} Q{cx + rx * .62},{cy + ry * .5} {cx + rx * .25},{cy - h - ry} Z", dark)
    body = s.toon(side_of(cx, cy, rx, ry, h, foot), side, shade + inner, w)
    lid = s.toon(ell(cx, cy - h, rx, ry), top, (dot(cx - rx * .12, cy - h - ry * .14, rx * .8, ry * .72, light) if light else "") + on_top, 0)
    edge_ = line(f"M{cx - rx},{cy - h} A{rx},{ry} 0 0 0 {cx + rx},{cy - h}", INK, w * .55, 'opacity=".55"') if rim else ""
    return body + lid + edge_


def gloss(d, a=.9, w=5):
    return line(d, "#fff", w, f'opacity="{a}"')


def spark(x, y, r, color="#fff"):
    """A small light with four points."""
    return path(f"M{x},{y - r} Q{x + r * .14},{y - r * .14} {x + r},{y} Q{x + r * .14},{y + r * .14} {x},{y + r} Q{x - r * .14},{y + r * .14} {x - r},{y} Q{x - r * .14},{y - r * .14} {x},{y - r} Z", color)


def drips(cx, cy, rx, ry, seed, low=10, high=30, n=9):
    """The lower edge of icing that runs down a round side, from the left to the right."""
    dice = random.Random(seed)
    pts = []
    for i in range(n * 2 + 1):
        a = math.pi - math.pi * i / (n * 2)
        x, y = cx + rx * math.cos(a), cy + ry * math.sin(a)
        pts.append((x, y + (dice.uniform(high * .7, high) if i % 2 else dice.uniform(low * .3, low))))
    return pts


def icing(cx, cy, rx, ry, seed, low=8, high=28, n=9):
    """Icing on a round top: the top itself, and drops that run down in front."""
    pts = drips(cx, cy, rx, ry, seed, low, high, n)
    d = f"M{cx - rx},{cy} "
    for i in range(len(pts) - 1):
        (x0, y0), (x1, y1) = pts[i], pts[i + 1]
        mx = (x0 + x1) / 2
        d += (f"L{x0:.1f},{y0:.1f} " if i == 0 else "") + f"C{mx:.1f},{y0:.1f} {mx:.1f},{y1:.1f} {x1:.1f},{y1:.1f} "
    return d + f"L{cx + rx},{cy} A{rx},{ry} 0 0 0 {cx - rx},{cy} Z"
