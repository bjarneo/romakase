"""The pen: a thick outline around flat tones. A part with a pencil twin is drawn two times: `name` and `p_name`.
art/grit.py turns the twin into a grey pencil drawing."""
import math

INK = "#1d1420"


class Sheet:
    """One SVG file. Each part in it is one picture of the game."""

    def __init__(self, name, box=(-80, -120, 160, 160), scale=1.0):
        self.name, self.box, self.scale = name, box, scale
        self.defs, self.parts, self.n = [], [], 0

    def toon(self, d, base, inner="", w=4.0):
        """A shape with an outline of `w` outside it. `inner` stays inside the shape."""
        self.n += 1
        c = f"{self.name}{self.n}"
        self.defs.append(f'<clipPath id="{c}"><path d="{d}"/></clipPath>')
        return (f'<path d="{d}" fill="{base}" stroke="{INK}" stroke-width="{2 * w}" stroke-linejoin="round"/>'
                f'<g clip-path="url(#{c})"><path d="{d}" fill="{base}"/>{inner}</g>')

    def part(self, name, body, pivot=(0, 0), twin=False):
        self.parts.append(f'<g id="{name}" data-pivot="{pivot[0]},{pivot[1]}">{body}</g>')
        if twin:
            self.parts.append(f'<g id="p_{name}" data-pivot="{pivot[0]},{pivot[1]}">{body}</g>')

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


def rope(d, color, w, edge=3.2):
    """A line with an outline."""
    return line(d, INK, w + 2 * edge) + line(d, color, w)


def dot(x, y, rx, ry=None, fill="#fff", stroke=None, w=0.0, more=""):
    s = f' stroke="{stroke}" stroke-width="{w}"' if stroke else ""
    return f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{rx if ry is None else ry}" fill="{fill}"{s} {more}/>'


def ell(x, y, rx, ry=None):
    ry = rx if ry is None else ry
    return f"M{x - rx},{y} A{rx},{ry} 0 1 1 {x + rx},{y} A{rx},{ry} 0 1 1 {x - rx},{y} Z"


def box(x, y, w, h, r=0.0):
    r = min(r, w / 2, h / 2)
    return f"M{x + r},{y} H{x + w - r} Q{x + w},{y} {x + w},{y + r} V{y + h - r} Q{x + w},{y + h} {x + w - r},{y + h} H{x + r} Q{x},{y + h} {x},{y + h - r} V{y + r} Q{x},{y} {x + r},{y} Z"


def blob(points, tight=0.5):
    """A smooth closed line through points."""
    n = len(points)
    d = f"M{points[0][0]:.1f},{points[0][1]:.1f}"
    for i in range(n):
        p0, p1, p2, p3 = points[i - 1], points[i], points[(i + 1) % n], points[(i + 2) % n]
        k = tight / 3 * 2
        d += (f"C{p1[0] + (p2[0] - p0[0]) * k / 2:.1f},{p1[1] + (p2[1] - p0[1]) * k / 2:.1f} "
              f"{p2[0] - (p3[0] - p1[0]) * k / 2:.1f},{p2[1] - (p3[1] - p1[1]) * k / 2:.1f} {p2[0]:.1f},{p2[1]:.1f}")
    return d + "Z"


def at(x, y, body, turn=0, sx=1.0, sy=None):
    return f'<g transform="translate({x} {y}) rotate({turn}) scale({sx} {sx if sy is None else sy})">{body}</g>'


def star(x, y, r, inner=0.45, points=5, turn=-90):
    p = []
    for i in range(points * 2):
        a = math.radians(turn + i * 180 / points)
        k = r if i % 2 == 0 else r * inner
        p.append(f"{x + k * math.cos(a):.1f},{y + k * math.sin(a):.1f}")
    return "M" + "L".join(p) + "Z"


def petals(n, r, wide, turn=0.0, bulge=1.0):
    """A flower in one line: `n` round petals."""
    d = ""
    for i in range(n):
        a = 2 * math.pi * i / n + math.radians(turn)
        b = a + 2 * math.pi / n
        k = r * wide
        x0, y0 = k * math.cos(a), k * math.sin(a)
        x1, y1 = k * math.cos(b), k * math.sin(b)
        m = (a + b) / 2
        s = math.pi / n * 0.95 * bulge
        c0 = (r * 1.22 * math.cos(m - s), r * 1.22 * math.sin(m - s))
        c1 = (r * 1.22 * math.cos(m + s), r * 1.22 * math.sin(m + s))
        if i == 0:
            d = f"M{x0:.1f},{y0:.1f}"
        d += f"C{c0[0]:.1f},{c0[1]:.1f} {c1[0]:.1f},{c1[1]:.1f} {x1:.1f},{y1:.1f}"
    return d + "Z"


def spiral(turns=2.3, r0=2.0, r1=17.0, start=0.0, steps=60):
    d = ""
    for i in range(steps + 1):
        k = i / steps
        a = start + k * turns * 2 * math.pi
        r = r0 + (r1 - r0) * k
        d += f"{'M' if i == 0 else 'L'}{r * math.cos(a):.1f},{r * math.sin(a):.1f}"
    return d


def shine(x, y, rx, ry=None, turn=0, k=0.9):
    return at(x, y, dot(0, 0, rx, ry, "#fff", more=f'opacity="{k}"'), turn)


def eyes(x, y, gap, r=3.4, look=(0, 0)):
    """Two small black eyes with a light, for things that live."""
    out = ""
    for s in (-1, 1):
        out += dot(x + s * gap, y, r, r * 1.2, INK) + dot(x + s * gap - r * .3 + look[0], y - r * .45 + look[1], r * .38, None, "#fff")
    return out


def smile(x, y, w=6.0, h=4.0, t=2.6):
    return line(f"M{x - w},{y} Q{x},{y + h * 1.6} {x + w},{y}", INK, t)
