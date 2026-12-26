"""Helpers for the drawings: flat shapes with a thick outline, a light edge at the top left and a shade at the bottom right."""
import sys
from pathlib import Path

INK = "#1d1420"
OUT = Path(sys.argv[1]) if len(sys.argv) > 1 else None
_defs = []


def cel(d, tones, sw=8, a=4, b=8, more=""):
    """A shape in three tones: light, base and shade. `more` is drawn inside it, below the outline."""
    light, base, shade = tones
    n = f"c{len(_defs)}"
    _defs.append(f'<clipPath id="{n}"><path d="{d}"/></clipPath>')
    return (f'<path d="{d}" fill="{base}" stroke="{INK}" stroke-width="{sw}" stroke-linejoin="round"/><g clip-path="url(#{n})">'
            f'<path d="{d}" fill="{light}"/><path d="{d}" fill="{base}" transform="translate({a} {a})"/>'
            f'<path d="M-900,-900 H900 V900 H-900 Z {d}" fill="{shade}" fill-rule="evenodd" transform="translate({-b} {-b * .85:.1f})"/>{more}</g>'
            f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="{sw}" stroke-linejoin="round"/>')


def ell(x, y, rx, ry=None):
    ry = ry or rx
    return f"M{x - rx},{y} A{rx},{ry} 0 1 1 {x + rx},{y} A{rx},{ry} 0 1 1 {x - rx},{y} Z"


def box(x, y, w, h, r=6):
    return f"M{x + r},{y} H{x + w - r} Q{x + w},{y} {x + w},{y + r} V{y + h - r} Q{x + w},{y + h} {x + w - r},{y + h} H{x + r} Q{x},{y + h} {x},{y + h - r} V{y + r} Q{x},{y} {x + r},{y} Z"


def ink(d, w=5, color=INK):
    return f'<path d="{d}" fill="none" stroke="{color}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>'


def fill(d, color, more=""):
    return f'<path d="{d}" fill="{color}" {more}/>'


def part(name, body, pivot="0,0", scale=0.6, view="-150 -240 300 300"):
    """Write one part. The clip paths of its shapes go with it."""
    (OUT / f"{name}.svg").write_text(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{view}" data-scale="{scale}"><defs>{"".join(_defs)}</defs><g id="{name}" data-pivot="{pivot}">{body}</g></svg>')
    _defs.clear()
