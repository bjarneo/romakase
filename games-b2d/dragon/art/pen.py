"""The pen: thick outlines around flat tones, with a shade that follows the shape."""
import math

INK = "#1d1420"


class Sheet:
    """One SVG file. Each part in it is one picture of the game."""

    def __init__(self, name, box=(-110, -150, 220, 220), scale=1.0):
        self.name, self.box, self.scale = name, box, scale
        self.defs, self.parts, self.n = [], [], 0

    def toon(self, d, base, inner="", w=5.0, more=""):
        """A shape with an outline of `w` outside it. `inner` stays inside the shape."""
        self.n += 1
        c = f"{self.name}{self.n}"
        self.defs.append(f'<clipPath id="{c}"><path d="{d}"/></clipPath>')
        return (f'<path d="{d}" fill="{base}" stroke="{INK}" stroke-width="{2 * w}" stroke-linejoin="round" {more}/>'
                f'<g clip-path="url(#{c})"><path d="{d}" fill="{base}"/>{inner}</g>')

    def cel(self, d, base, shade, inner="", w=5.0, dx=-6.0, dy=-7.0, hi=None):
        """The same with a shade at the lower right side: the light comes from the upper left."""
        lit = f'<path d="{d}" fill="{base}" transform="translate({dx} {dy})"/>'
        glow = ""
        if hi:
            glow = f'<path d="{d}" fill="{hi}"/><path d="{d}" fill="{base}" transform="translate(4 5)"/>'
            self.n += 1
            c = f"{self.name}{self.n}"
            self.defs.append(f'<clipPath id="{c}"><path d="{d}" transform="translate({dx} {dy})"/></clipPath>')
            glow = f'<g clip-path="url(#{c})">{glow}</g>'
        return self.toon(d, shade, lit + glow + inner, w)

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
    """An ellipse as a path, for `toon` and `cel`."""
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


def star(x, y, r, points=5, inner=0.45, turn=-90):
    p = []
    for i in range(points * 2):
        a = math.radians(turn + i * 180 / points)
        k = r if i % 2 == 0 else r * inner
        p.append(f"{x + k * math.cos(a):.1f},{y + k * math.sin(a):.1f}")
    return "M" + "L".join(p) + "Z"


def tufts(cx, cy, rx, ry, n=22, long=0.16, lean=0.1, seed=1, low=0.0):
    """The outline of a body with fur: tufts all around."""
    import random
    dice = random.Random(seed)
    d = ""
    for i in range(n):
        a, m, b = 2 * math.pi * i / n, 2 * math.pi * (i + .5) / n, 2 * math.pi * (i + 1) / n
        x, y = cx + rx * math.cos(a), cy + ry * math.sin(a)
        k = 1 + long * dice.uniform(0.7, 1.25) + low * max(0, math.sin(m))
        tx, ty = cx + rx * k * math.cos(m + lean), cy + ry * k * math.sin(m + lean)
        x2, y2 = cx + rx * math.cos(b), cy + ry * math.sin(b)
        qx, qy = cx + rx * (1 + long * 0.7) * math.cos(a + 0.05), cy + ry * (1 + long * 0.7) * math.sin(a + 0.05)
        if i == 0:
            d = f"M{x:.1f},{y:.1f}"
        d += f"Q{qx:.1f},{qy:.1f} {tx:.1f},{ty:.1f}Q{(tx + x2) / 2:.1f},{(ty + y2) / 2:.1f} {x2:.1f},{y2:.1f}"
    return d + "Z"


def bumps(cx, cy, rx, ry, n=11, bulge=0.3, phase=0.0, seed=1, wild=0.12):
    """The outline of a cloud or of curly fur: round bumps along an ellipse."""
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
