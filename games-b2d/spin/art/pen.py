"""The pen for all sheets: thick outlines around flat tones."""
import math
import random

INK = "#1d1420"


class Sheet:
    """One SVG file. Each part in it is one picture of the game."""

    def __init__(self, name, box=(-110, -130, 220, 220), scale=1.0):
        self.name, self.box, self.scale = name, box, scale
        self.defs, self.parts, self.n = [], [], 0

    def clip(self, d, inner):
        """What is inside of a shape."""
        self.n += 1
        c = f"{self.name}{self.n}"
        self.defs.append(f'<clipPath id="{c}"><path d="{d}"/></clipPath>')
        return f'<g clip-path="url(#{c})">{inner}</g>'

    def toon(self, d, base, inner="", w=5.0):
        """A shape with an outline of `w` outside it. `inner` stays inside the shape."""
        return (f'<path d="{d}" fill="{base}" stroke="{INK}" stroke-width="{2 * w}" stroke-linejoin="round"/>'
                + self.clip(d, f'<path d="{d}" fill="{base}"/>{inner}'))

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


def box(x, y, w, h, fill, r=0.0, stroke=None, sw=0.0, more=""):
    s = f' stroke="{stroke}" stroke-width="{sw}" stroke-linejoin="round"' if stroke else ""
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{fill}"{s} {more}/>'


def at(x, y, body, turn=0, sx=1.0, sy=None):
    return f'<g transform="translate({x} {y}) rotate({turn}) scale({sx} {sx if sy is None else sy})">{body}</g>'


def star(x, y, r, fill, stroke=None, w=0.0, points=5, inner=0.45, turn=-90):
    p = []
    for i in range(points * 2):
        a = math.radians(turn + i * 180 / points)
        k = r if i % 2 == 0 else r * inner
        p.append(f"{x + k * math.cos(a):.1f},{y + k * math.sin(a):.1f}")
    return path("M" + "L".join(p) + "Z", fill, stroke, w)


def heart(x, y, r, fill, stroke=None, w=0.0):
    d = f"M{x},{y + r * .9} C{x - r * 1.5},{y - r * .1} {x - r * .9},{y - r * 1.1} {x},{y - r * .35} C{x + r * .9},{y - r * 1.1} {x + r * 1.5},{y - r * .1} {x},{y + r * .9}Z"
    return path(d, fill, stroke, w)


def rounded(cx, cy, w, h, r):
    x, y = cx - w / 2, cy - h / 2
    return (f"M{x + r},{y} H{x + w - r} Q{x + w},{y} {x + w},{y + r} V{y + h - r} Q{x + w},{y + h} {x + w - r},{y + h} "
            f"H{x + r} Q{x},{y + h} {x},{y + h - r} V{y + r} Q{x},{y} {x + r},{y}Z")


def cloud(cx, cy, rx, ry, n=9, bulge=0.4, seed=1):
    """A soft body of round bumps, for foam and steam."""
    dice = random.Random(seed)
    turns = [2 * math.pi * (i + dice.uniform(-.16, .16)) / n for i in range(n)]
    pts = [(cx + rx * math.cos(a), cy + ry * math.sin(a)) for a in turns]
    d = f"M{pts[0][0]:.1f},{pts[0][1]:.1f}"
    for i in range(n):
        a, b = turns[i], turns[(i + 1) % n] + (2 * math.pi if i == n - 1 else 0)
        x1, y1 = pts[(i + 1) % n]
        k = 1 + bulge * dice.uniform(0.8, 1.2)
        m1, m2 = a + (b - a) * 0.1, a + (b - a) * 0.9
        d += (f"C{cx + rx * k * math.cos(m1):.1f},{cy + ry * k * math.sin(m1):.1f} "
              f"{cx + rx * k * math.cos(m2):.1f},{cy + ry * k * math.sin(m2):.1f} {x1:.1f},{y1:.1f}")
    return d + "Z"


def shade(hexa, k):
    """A darker (k < 0) or lighter (k > 0) tone of a colour."""
    r, g, b = (int(hexa[i:i + 2], 16) for i in (1, 3, 5))
    if k < 0:
        r, g, b = (int(c * (1 + k)) for c in (r, g, b))
        b = min(255, int(b * (1 - k * 0.25)))
    else:
        r, g, b = (int(c + (255 - c) * k) for c in (r, g, b))
    return f"#{r:02x}{g:02x}{b:02x}"
