"""Helpers for the drawings of Far Haul: shapes with a dark outline, a shade, and a rim of light."""
from pathlib import Path

INK = "#1d1420"
_n = [0]


def new_id():
    _n[0] += 1
    return f"c{_n[0]}"


def path(d, fill="none", w=0.0, ink=INK, more=""):
    line = f' stroke="{ink}" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round"' if w else ""
    return f'<path d="{d}" fill="{fill}"{line} {more}/>'


def line(d, color, w, more=""):
    return f'<path d="{d}" fill="none" stroke="{color}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round" {more}/>'


def oval(x, y, rx, ry, fill, w=0.0, more=""):
    line_ = f' stroke="{INK}" stroke-width="{w}"' if w else ""
    return f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry}" fill="{fill}"{line_} {more}/>'


def at(x, y, body, turn=0, sx=1, sy=None):
    sy = sx if sy is None else sy
    return f'<g transform="translate({x},{y}) rotate({turn}) scale({sx},{sy})">{body}</g>'


def cel(d, base, shade, w=8.0, dx=-9, dy=-6, rim=None, inside=""):
    """A shape with an outline. Its shade lies at the right and below, and `rim` is a thin edge of moonlight."""
    c = new_id()
    out = f'<clipPath id="{c}"><path d="{d}"/></clipPath><g clip-path="url(#{c})">'
    if rim:
        out += f'<path d="{d}" fill="{rim}"/><path d="{d}" fill="{shade}" transform="translate({dx * .55:.1f},{-dy * .35:.1f})"/>'
    else:
        out += f'<path d="{d}" fill="{shade}"/>'
    out += f'<path d="{d}" fill="{base}" transform="translate({dx},{dy})"/>'
    return out + inside + f'</g><path d="{d}" fill="none" stroke="{INK}" stroke-width="{w}" stroke-linejoin="round"/>'


def box(x, y, w, h, r=0):
    """The outline of a box with round corners, as a path."""
    r = min(r, w / 2, h / 2)
    if r <= 0:
        return f"M{x},{y} h{w} v{h} h{-w} Z"
    return (f"M{x + r},{y} h{w - 2 * r} q{r},0 {r},{r} v{h - 2 * r} q0,{r} {-r},{r} h{-(w - 2 * r)} q{-r},0 {-r},{-r} "
            f"v{-(h - 2 * r)} q0,{-r} {r},{-r} Z")


def ring(x, y, rx, ry=None):
    ry = rx if ry is None else ry
    return f"M{x - rx},{y} a{rx},{ry} 0 1,0 {2 * rx},0 a{rx},{ry} 0 1,0 {-2 * rx},0 Z"


def part(name, body, pivot="0,0"):
    return f'<g id="{name}" data-pivot="{pivot}">{body}</g>'


class Page:
    """One SVG file with parts that lie over each other."""

    def __init__(self, out, name, view, scale=1.0):
        self.file, self.view, self.scale, self.parts = Path(out) / f"{name}.svg", view, scale, []

    def add(self, name, body, pivot="0,0"):
        self.parts.append(part(name, body, pivot))

    def save(self):
        self.file.write_text(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{self.view}" data-scale="{self.scale}">{"".join(self.parts)}</svg>')


# ---------------------------------------------------------------------------------------------- more helpers for space
import math
import random


def poly(points, close=True):
    return "M" + " L".join(f"{x:.1f},{y:.1f}" for x, y in points) + (" Z" if close else "")


def ngon(x, y, r, n, turn=0.0, ry=None):
    ry = r if ry is None else ry
    return poly([(x + r * math.cos(turn + i / n * math.tau), y + ry * math.sin(turn + i / n * math.tau)) for i in range(n)])


def star(x, y, r, inner, n, turn=-math.pi / 2):
    return poly([(x + (r if i % 2 == 0 else inner) * math.cos(turn + i / (2 * n) * math.tau), y + (r if i % 2 == 0 else inner) * math.sin(turn + i / (2 * n) * math.tau)) for i in range(2 * n)])


def soft(pts):
    """A smooth closed line through the points."""
    n, out = len(pts), ""
    for i in range(n):
        p0, p1, p2, p3 = pts[i - 1], pts[i], pts[(i + 1) % n], pts[(i + 2) % n]
        if i == 0:
            out = f"M{p1[0]:.1f},{p1[1]:.1f} "
        a = (p1[0] + (p2[0] - p0[0]) / 6, p1[1] + (p2[1] - p0[1]) / 6)
        b = (p2[0] - (p3[0] - p1[0]) / 6, p2[1] - (p3[1] - p1[1]) / 6)
        out += f"C{a[0]:.1f},{a[1]:.1f} {b[0]:.1f},{b[1]:.1f} {p2[0]:.1f},{p2[1]:.1f} "
    return out + "Z"


def blob(seed, r, n=9, wild=.22, sx=1.0, sy=1.0, x=0.0, y=0.0):
    """A soft closed shape."""
    d = random.Random(seed)
    return soft([(x + sx * r * (1 + d.uniform(-wild, wild)) * math.cos(i / n * math.tau), y + sy * r * (1 + d.uniform(-wild, wild)) * math.sin(i / n * math.tau)) for i in range(n)])


def rivets(points, r=2.2, color="#1d1420", light="#ffffff"):
    return "".join(oval(round(x, 1), round(y, 1), r, r, color, 0, 'opacity=".75"') + oval(round(x - r * .35, 1), round(y - r * .4, 1), round(r * .45, 2), round(r * .45, 2), light, 0, 'opacity=".8"') for x, y in points)


def row(x0, y0, x1, y1, n):
    return [(x0 + (x1 - x0) * i / max(1, n - 1), y0 + (y1 - y0) * i / max(1, n - 1)) for i in range(n)]


def clip(d, body):
    c = new_id()
    return f'<clipPath id="{c}"><path d="{d}"/></clipPath><g clip-path="url(#{c})">{body}</g>'


def hazard(d, x0, y0, x1, y1, step=16, a="#ffc83b", b="#2a2130", w=0.0):
    """Yellow and black stripes in a shape."""
    out = path(f"M{x0},{y0} H{x1} V{y1} H{x0} Z", a)
    high = y1 - y0
    x = x0 - high
    while x < x1 + high:
        out += path(f"M{x:.1f},{y1} l{high:.1f},{-high:.1f} h{step / 2:.1f} l{-high:.1f},{high:.1f} Z", b)
        x += step
    return clip(d, out) + (path(d, "none", w) if w else "")


def shine(d, w=4, k=.85):
    return line(d, "#ffffff", w, f'opacity="{k}"')


def glow(x, y, r, color, k=.6):
    g = new_id()
    return (f'<radialGradient id="{g}"><stop offset="0" stop-color="{color}" stop-opacity="{k}"/><stop offset=".45" stop-color="{color}" stop-opacity="{k * .38:.2f}"/><stop offset="1" stop-color="{color}" stop-opacity="0"/></radialGradient>'
            + f'<circle cx="{x}" cy="{y}" r="{r}" fill="url(#{g})"/>')


def lamp(x, y, r=4, color="#ffe08a", w=3):
    return oval(x, y, r, r, color, w) + oval(round(x - r * .3, 1), round(y - r * .3, 1), round(r * .35, 1), round(r * .35, 1), "#fff")


def dome(x, y, rx, ry, color="#9be8ff", deep="#3f8fc9", w=5, inside=""):
    """A glass dome from above, with things in it."""
    d = ring(x, y, rx, ry)
    return (path(d, deep) + clip(d, inside + path(ring(x - rx * .1, y - ry * .12, rx * .86, ry * .86), color, 0, more='opacity=".38"')) + path(d, "none", w)
            + shine(f"M{x - rx * .62:.1f},{y - ry * .1:.1f} C{x - rx * .58:.1f},{y - ry * .5:.1f} {x - rx * .3:.1f},{y - ry * .66:.1f} {x - rx * .02:.1f},{y - ry * .68:.1f}", max(2.5, round(rx * .13, 1))) + oval(x + rx * .36, y + ry * .42, rx * .11, ry * .09, "#fff", 0, 'opacity=".7"'))


def gear(x, y, r, teeth, color, shade, w=5, hole=.36):
    pts = []
    s = math.tau / teeth
    for i in range(teeth):
        a = i / teeth * math.tau
        for k, rr in ((-.28, r * .78), (-.2, r), (.2, r), (.28, r * .78)):
            pts.append((x + rr * math.cos(a + k * s), y + rr * math.sin(a + k * s)))
    return cel(poly(pts), color, shade, w, -r * .1, -r * .1) + oval(x, y, r * hole, r * hole, INK) + oval(x, y, r * hole * .55, r * hole * .55, shade)


def eye(x, y, r=9, look=(2, 1), lid=None, w=4):
    out = oval(x, y, r, r * 1.08, "#fff", w) + oval(x + look[0], y + look[1], r * .45, r * .5, INK) + oval(x + look[0] - r * .15, y + look[1] - r * .2, r * .15, r * .15, "#fff")
    if lid:
        color, tilt = lid
        d = ring(x, y, r, r * 1.08)
        out += clip(d, path(f"M{x - r * 1.5},{y - r * 1.6} H{x + r * 1.5} V{y - r * .1 + tilt * r} L{x - r * 1.5},{y - r * .1 - tilt * r} Z", color, w * .8)) + path(d, "none", w)
    return out


def full(r):
    """Keeps the size of a part: the corners have a colour that nobody sees."""
    return f'<rect x="{-r}" y="{-r}" width="{2 * r}" height="{2 * r}" fill="#fff" opacity="0.008"/>'
