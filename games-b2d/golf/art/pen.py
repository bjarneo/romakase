"""A pen for flat drawings with a thick outline: each form has two or three tones, with the light from the top left."""
import sys
from pathlib import Path

INK = "#1d1420"
OUT = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("/tmp")
defs = []
count = 0
parts = []


def tone(d, base, shade, w=4.5, off=(-6, -5), more=""):
    """A form in two tones: the shade is at the right and at the bottom. `more` is drawn on it, inside its outline."""
    global count
    count += 1
    defs.append(f'<clipPath id="k{count}"><path d="{d}"/></clipPath>')
    return (f'<path d="{d}" fill="{shade}"/><g clip-path="url(#k{count})"><path d="{d}" fill="{base}" transform="translate({off[0]},{off[1]})"/>{more}</g>'
            f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round"/>')


def ell(cx, cy, rx, ry=None):
    ry = rx if ry is None else ry
    a, b = rx * .5523, ry * .5523
    return (f"M{cx - rx},{cy} C{cx - rx},{cy - b} {cx - a},{cy - ry} {cx},{cy - ry} C{cx + a},{cy - ry} {cx + rx},{cy - b} {cx + rx},{cy} "
            f"C{cx + rx},{cy + b} {cx + a},{cy + ry} {cx},{cy + ry} C{cx - a},{cy + ry} {cx - rx},{cy + b} {cx - rx},{cy} Z")


def flat(d, fill, op=1.0):
    return f'<path d="{d}" fill="{fill}" opacity="{op}"/>'


def line(d, color=INK, w=4.5, op=1.0):
    return f'<path d="{d}" fill="none" stroke="{color}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round" opacity="{op}"/>'


def inked(d, fill, w=4.5):
    return f'<path d="{d}" fill="{fill}" stroke="{INK}" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round"/>'


def tube(d, color, w, ink=4.5, shade=None):
    """A thick line with an outline: a branch, an arm or a pole."""
    s = line(d, INK, w + ink * 1.9) + line(d, color, w)
    return s + (line(d, shade, w * .3) if shade else "")


def part(name, *body, pivot=(0, 0)):
    parts.append(f'<g id="{name}" data-pivot="{pivot[0]},{pivot[1]}">{"".join(body)}</g>')


def sheet(name, box, scale=1.0):
    """Write all parts since the last sheet to one file."""
    global parts, defs
    (OUT / f"{name}.svg").write_text(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{box}" data-scale="{scale}"><defs>{"".join(defs)}</defs>{"".join(parts)}</svg>')
    parts, defs = [], []
