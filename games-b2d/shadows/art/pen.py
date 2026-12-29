"""The pen: thick outlines around flat tones for the real toys, and cut paper with a white rim for the figures on the wall."""
import math

INK = "#1d1420"


class Sheet:
    """One SVG file. Each part in it is one picture of the game."""

    def __init__(self, name, box=(-110, -150, 220, 220), scale=1.0):
        self.name, self.box, self.scale = name, box, scale
        self.defs, self.parts, self.n = [], [], 0

    def clip(self, d):
        self.n += 1
        c = f"{self.name}{self.n}"
        self.defs.append(f'<clipPath id="{c}"><path d="{d}"/></clipPath>')
        return f'clip-path="url(#{c})"'

    def toon(self, d, base, inner="", w=5.0, ink=INK):
        """A shape with an outline of `w` outside it. `inner` stays inside the shape."""
        return (f'<path d="{d}" fill="{ink}" stroke="{ink}" stroke-width="{2 * w}" stroke-linejoin="round"/>'
                f'<g {self.clip(d)}><path d="{d}" fill="{base}"/>{inner}</g>')

    def cel(self, d, base, shade, inner="", w=5.0, dx=-6.0, dy=-7.0, hi=None, ink=INK):
        """The same with a shade at the lower right side, and a light edge at the upper left side."""
        lit = f'<path d="{d}" fill="{base}" transform="translate({dx} {dy})"/>'
        if hi:
            lit += f'<g {self.clip(d)}><path d="{d}" fill="none" stroke="{hi}" stroke-width="{w * 1.1:.1f}" transform="translate({w * .55:.1f} {w * .7:.1f})" opacity=".85"/><path d="{d}" fill="{base}" transform="translate({w * 1.3:.1f} {w * 1.6:.1f})" opacity="0"/></g>'
        return self.toon(d, shade, lit + inner, w, ink)

    def paper(self, d, base, shade, inner="", rim=4.5, dx=-3.5, dy=-4.0):
        """Cut paper: a white rim, a flat tone and one shade."""
        lit = f'<path d="{d}" fill="{base}" transform="translate({dx} {dy})"/>'
        return (f'<path d="{d}" fill="#2a1a30" stroke="#2a1a30" stroke-width="{2 * rim + 3}" stroke-linejoin="round" opacity=".55"/>'
                f'<path d="{d}" fill="#fffaf0" stroke="#fffaf0" stroke-width="{2 * rim}" stroke-linejoin="round"/>'
                f'<g {self.clip(d)}><path d="{d}" fill="{shade}"/>{lit}{inner}</g>')

    def gradient(self, x0, y0, x1, y1, stops):
        self.n += 1
        c = f"{self.name}{self.n}"
        self.defs.append(f'<linearGradient id="{c}" gradientUnits="userSpaceOnUse" x1="{x0}" y1="{y0}" x2="{x1}" y2="{y1}">'
                         + "".join(f'<stop offset="{o}" stop-color="{col}" stop-opacity="{a}"/>' for o, col, a in stops) + "</linearGradient>")
        return f"url(#{c})"

    def soft(self, cx, cy, r, stops):
        """A round, soft light. `stops` is a list of (place, colour, opacity)."""
        self.n += 1
        c = f"{self.name}{self.n}"
        self.defs.append(f'<radialGradient id="{c}" gradientUnits="userSpaceOnUse" cx="{cx}" cy="{cy}" r="{r}">'
                         + "".join(f'<stop offset="{o}" stop-color="{col}" stop-opacity="{a}"/>' for o, col, a in stops) + "</radialGradient>")
        return f"url(#{c})"

    def part(self, name, body, pivot=(0, 0)):
        self.parts.append(f'<g id="{name}" data-pivot="{pivot[0]},{pivot[1]}">{body}</g>')

    def save(self, out):
        x, y, w, h = self.box
        (out / f"{self.name}.svg").write_text(
            f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{x} {y} {w} {h}" data-scale="{self.scale}">'
            f'<defs>{"".join(self.defs)}</defs>{"".join(self.parts)}</svg>')


def path(d, fill="none", stroke=None, w=0.0, more=""):
    s = f' stroke="{stroke}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"' if stroke else ""
    return f'<path d="{d}" fill="{fill}"{s} {more}/>'


def line(d, color=INK, w=4.0, more=""):
    return path(d, "none", color, w, more)


def dot(x, y, rx, ry=None, fill="#fff", stroke=None, w=0.0, turn=0, more=""):
    s = f' stroke="{stroke}" stroke-width="{w}"' if stroke else ""
    t = f' transform="rotate({turn} {x} {y})"' if turn else ""
    return f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{rx if ry is None else ry}" fill="{fill}"{s}{t} {more}/>'


def at(x, y, body, turn=0, sx=1.0, sy=None):
    return f'<g transform="translate({x} {y}) rotate({turn}) scale({sx} {sx if sy is None else sy})">{body}</g>'


def box(x, y, w, h, r=0):
    """A rectangle with round corners, as a path."""
    r = min(r, w / 2, h / 2)
    if r <= 0:
        return f"M{x},{y} H{x + w} V{y + h} H{x} Z"
    return (f"M{x + r},{y} H{x + w - r} Q{x + w},{y} {x + w},{y + r} V{y + h - r} Q{x + w},{y + h} {x + w - r},{y + h} "
            f"H{x + r} Q{x},{y + h} {x},{y + h - r} V{y + r} Q{x},{y} {x + r},{y} Z")


def oval(x, y, rx, ry=None):
    """An ellipse as a path."""
    ry = rx if ry is None else ry
    return f"M{x - rx},{y} A{rx},{ry} 0 1 1 {x + rx},{y} A{rx},{ry} 0 1 1 {x - rx},{y} Z"


def smooth(points, closed=True):
    """A soft curve through points."""
    n = len(points)
    d = f"M{points[0][0]:.1f},{points[0][1]:.1f}"
    for i in range(n if closed else n - 1):
        p0 = points[(i - 1) % n] if closed or i > 0 else points[0]
        p1, p2 = points[i], points[(i + 1) % n]
        p3 = points[(i + 2) % n] if closed or i + 2 < n else p2
        d += (f"C{p1[0] + (p2[0] - p0[0]) / 6:.1f},{p1[1] + (p2[1] - p0[1]) / 6:.1f} "
              f"{p2[0] - (p3[0] - p1[0]) / 6:.1f},{p2[1] - (p3[1] - p1[1]) / 6:.1f} {p2[0]:.1f},{p2[1]:.1f}")
    return d + ("Z" if closed else "")


def poly(points):
    return "M" + "L".join(f"{x:.1f},{y:.1f}" for x, y in points) + "Z"


def star(x, y, r, points=5, inner=0.45, turn=-90):
    p = []
    for i in range(points * 2):
        a = math.radians(turn + i * 180 / points)
        k = r if i % 2 == 0 else r * inner
        p.append((x + k * math.cos(a), y + k * math.sin(a)))
    return poly(p)


def heart(x, y, r):
    return (f"M{x},{y + r * .9:.1f} C{x - r * 1.5:.1f},{y - r * .1:.1f} {x - r * .8:.1f},{y - r * 1.15:.1f} {x},{y - r * .35:.1f} "
            f"C{x + r * .8:.1f},{y - r * 1.15:.1f} {x + r * 1.5:.1f},{y - r * .1:.1f} {x},{y + r * .9:.1f} Z")


def crescent(x, y, r, turn=0):
    a = math.radians(turn)
    p = lambda u, v: f"{x + u * math.cos(a) - v * math.sin(a):.1f},{y + u * math.sin(a) + v * math.cos(a):.1f}"
    return f"M{p(r * .35, -r * .94)} A{r},{r} 0 1 0 {p(r * .35, r * .94)} A{r * .98:.1f},{r * .98:.1f} 0 0 1 {p(r * .35, -r * .94)} Z"


def flower(x, y, r, petals=6, turn=0):
    """Round petals around a middle, as one path."""
    d = ""
    for i in range(petals):
        a = math.radians(turn + 360 * i / petals)
        d += oval(round(x + math.cos(a) * r * .62, 1), round(y + math.sin(a) * r * .62, 1), round(r * .30, 1))
    return d + oval(x, y, round(r * .24, 1))


def drop(x, y, long, wide, turn=0):
    """A narrow cut with two points, as a knife makes it."""
    a = math.radians(turn)
    p = lambda u, v: f"{x + u * math.cos(a) - v * math.sin(a):.1f},{y + u * math.sin(a) + v * math.cos(a):.1f}"
    return f"M{p(-long / 2, 0)} Q{p(0, -wide)} {p(long / 2, 0)} Q{p(0, wide)} {p(-long / 2, 0)} Z"


def bumps(cx, cy, rx, ry, n=11, bulge=0.3, phase=0.0, seed=1, wild=0.12):
    """The outline of a cloud or of a tree: round bumps along an ellipse."""
    import random
    dice = random.Random(seed)
    turns = [phase + 2 * math.pi * (i + dice.uniform(-wild, wild)) / n for i in range(n)]
    pts = [(cx + rx * math.cos(a), cy + ry * math.sin(a)) for a in turns]
    d = f"M{pts[0][0]:.1f},{pts[0][1]:.1f}"
    for i in range(n):
        a, b = turns[i], turns[(i + 1) % n] + (2 * math.pi if i == n - 1 else 0)
        x1, y1 = pts[(i + 1) % n]
        k = 1 + bulge * dice.uniform(0.85, 1.15)
        m1, m2 = a + (b - a) * 0.12, a + (b - a) * 0.88
        d += (f"C{cx + rx * k * math.cos(m1):.1f},{cy + ry * k * math.sin(m1):.1f} "
              f"{cx + rx * k * math.cos(m2):.1f},{cy + ry * k * math.sin(m2):.1f} {x1:.1f},{y1:.1f}")
    return d + "Z"
