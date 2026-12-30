"""The pen: thick dark outlines around flat colours. knit.py turns these drawings into wool."""
import math
import random

INK = "#1d1420"


class Sheet:
    """One SVG file. Each part in it is one picture of the game."""

    def __init__(self, name, box=(-110, -130, 220, 220), scale=1.0):
        self.name, self.box, self.scale = name, box, scale
        self.defs, self.parts, self.n = [], [], 0

    def toon(self, d, base, inner="", w=4.0, more=""):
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


def oval(x, y, rx, ry):
    return f"M{x - rx},{y} A{rx},{ry} 0 1 1 {x + rx},{y} A{rx},{ry} 0 1 1 {x - rx},{y}Z"


def box(x, y, w, h, r):
    return f"M{x + r},{y} H{x + w - r} Q{x + w},{y} {x + w},{y + r} V{y + h - r} Q{x + w},{y + h} {x + w - r},{y + h} H{x + r} Q{x},{y + h} {x},{y + h - r} V{y + r} Q{x},{y} {x + r},{y}Z"


def lumps(cx, cy, rx, ry, n=11, bulge=0.26, phase=0.0, seed=1, wild=0.10):
    """A round shape with bumps: clouds, trees and sheep."""
    dice = random.Random(seed)
    turns = [phase + 2 * math.pi * (i + dice.uniform(-wild, wild)) / n for i in range(n)]
    pts = [(cx + rx * math.cos(a), cy + ry * math.sin(a)) for a in turns]
    d = f"M{pts[0][0]:.1f},{pts[0][1]:.1f}"
    for i in range(n):
        a, b = turns[i], turns[(i + 1) % n] + (2 * math.pi if i == n - 1 else 0)
        x1, y1 = pts[(i + 1) % n]
        k = 1 + bulge * dice.uniform(0.85, 1.15)
        m1, m2 = a + (b - a) * 0.14, a + (b - a) * 0.86
        d += (f"C{cx + rx * k * math.cos(m1):.1f},{cy + ry * k * math.sin(m1):.1f} "
              f"{cx + rx * k * math.cos(m2):.1f},{cy + ry * k * math.sin(m2):.1f} {x1:.1f},{y1:.1f}")
    return d + "Z"


def star(x, y, r, points=5, inner=0.5, turn=-90):
    p = []
    for i in range(points * 2):
        a = math.radians(turn + i * 180 / points)
        k = r if i % 2 == 0 else r * inner
        p.append(f"{x + k * math.cos(a):.1f},{y + k * math.sin(a):.1f}")
    return "M" + "L".join(p) + "Z"


def stitches(d, color="#fff3dc", w=2.6, dash="7 6"):
    """A seam: a line of large stitches."""
    return line(d, color, w, f'stroke-dasharray="{dash}"')
