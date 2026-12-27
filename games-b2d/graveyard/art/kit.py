"""Helpers for the drawings of Graveyard Shift: shapes with a dark outline, a shade, and a rim of moonlight."""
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
