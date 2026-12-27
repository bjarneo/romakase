"""The pen: thick outlines around flat tones, and wool."""
import math
import random

INK = "#1d1420"


class Sheet:
    """One SVG file. Each part in it is one picture of the game."""

    def __init__(self, name, box=(-110, -130, 220, 220), scale=1.0):
        self.name, self.box, self.scale = name, box, scale
        self.defs, self.parts, self.n = [], [], 0

    def toon(self, d, base, inner="", w=5.0, more=""):
        """A shape with an outline of `w` outside it. `inner` stays inside the shape."""
        self.n += 1
        c = f"{self.name}{self.n}"
        self.defs.append(f'<clipPath id="{c}"><path d="{d}"/></clipPath>')
        return (f'<path d="{d}" fill="{base}" stroke="{INK}" stroke-width="{2 * w}" stroke-linejoin="round" {more}/>'
                f'<g clip-path="url(#{c})"><path d="{d}" fill="{base}"/>{inner}</g>')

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


def dot(x, y, rx, ry=None, fill="#fff", stroke=None, w=0.0, more=""):
    s = f' stroke="{stroke}" stroke-width="{w}"' if stroke else ""
    return f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{rx if ry is None else ry}" fill="{fill}"{s} {more}/>'


def at(x, y, body, turn=0, sx=1.0, sy=None):
    return f'<g transform="translate({x} {y}) rotate({turn}) scale({sx} {sx if sy is None else sy})">{body}</g>'


def wool(cx, cy, rx, ry, n=13, bulge=0.32, phase=0.0, seed=1, wild=0.12):
    """The outline of a curly body: round bumps along an ellipse."""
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


def shag(cx, cy, rx, ry, n=22, long=0.16, seed=1, hang=0.3):
    """The outline of a shaggy body: tufts, longer at the bottom."""
    dice = random.Random(seed)
    d = ""
    for i in range(n):
        a = 2 * math.pi * i / n
        m = a + math.pi / n
        x, y = cx + rx * math.cos(a), cy + ry * math.sin(a)
        low = max(0.0, math.sin(m))
        k = 1 + long * dice.uniform(0.6, 1.3) + hang * low * dice.uniform(0.6, 1.2)
        lean = 0.10
        tx, ty = cx + rx * k * math.cos(m + lean), cy + ry * k * math.sin(m + lean)
        n2 = 2 * math.pi * (i + 1) / n
        x2, y2 = cx + rx * math.cos(n2), cy + ry * math.sin(n2)
        qx, qy = cx + rx * (1 + long * 0.7) * math.cos(a + 0.05), cy + ry * (1 + long * 0.7) * math.sin(a + 0.05)
        if i == 0:
            d = f"M{x:.1f},{y:.1f}"
        d += f"Q{qx:.1f},{qy:.1f} {tx:.1f},{ty:.1f}Q{(tx + x2) / 2:.1f},{(ty + y2) / 2 - 1:.1f} {x2:.1f},{y2:.1f}"
    return d + "Z"


def curls(points, color, w=4.0):
    """Small curls inside the wool."""
    return "".join(line(f"M{x - 7},{y} C{x - 7},{y - 9} {x + 6},{y - 9} {x + 6},{y - 1} C{x + 6},{y + 4} {x},{y + 4} {x},{y}", color, w) for x, y in points)


def star(x, y, r, fill, stroke=None, w=0.0, points=5, inner=0.45, turn=-90):
    p = []
    for i in range(points * 2):
        a = math.radians(turn + i * 180 / points)
        k = r if i % 2 == 0 else r * inner
        p.append(f"{x + k * math.cos(a):.1f},{y + k * math.sin(a):.1f}")
    return path("M" + "L".join(p) + "Z", fill, stroke, w)
