"""Small helpers to write SVG: walls, lamps, stars and the frame that all tables share."""
import math
import subprocess
from io import BytesIO

from PIL import Image

INK = "#1d1420"


def render(svg, w, h):
    out = subprocess.run(["rsvg-convert", "-w", str(w), "-h", str(h), "--unlimited"], input=svg.encode(), capture_output=True, check=True).stdout
    return Image.open(BytesIO(out)).convert("RGBA")


def P(points, close=False):
    return "M" + " L".join(f"{x:.1f},{y:.1f}" for x, y, *_ in points) + ("Z" if close else "")


def arc_path(cx, cy, r, a0, a1):
    p, q = [(cx + r * math.cos(math.radians(a)), cy + r * math.sin(math.radians(a))) for a in (a0, a1)]
    return f"M{p[0]:.1f},{p[1]:.1f} A{r},{r} 0 {1 if a1 - a0 > 180 else 0} 1 {q[0]:.1f},{q[1]:.1f}"


def strokes(d, *layers, extra=""):
    """The same line many times: (colour, width) from the lowest one to the highest."""
    return "".join(f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round" {extra}/>' for c, w in layers)


def shape(d, fill, w=5, ink=INK, extra=""):
    return f'<path d="{d}" fill="{fill}" stroke="{ink}" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round" {extra}/>'


def flat(d, fill, extra=""):
    return f'<path d="{d}" fill="{fill}" {extra}/>'


def line(d, color, w, extra=""):
    return f'<path d="{d}" fill="none" stroke="{color}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round" {extra}/>'


def dot(x, y, r, fill, w=0, ink=INK, extra=""):
    s = f'stroke="{ink}" stroke-width="{w}"' if w else ""
    return f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r}" fill="{fill}" {s} {extra}/>'


def oval(x, y, rx, ry, fill, w=0, ink=INK, extra=""):
    s = f'stroke="{ink}" stroke-width="{w}"' if w else ""
    return f'<ellipse cx="{x:.1f}" cy="{y:.1f}" rx="{rx}" ry="{ry}" fill="{fill}" {s} {extra}/>'


def star_path(x, y, r, n=5, inner=.45, turn=-90):
    pts = []
    for i in range(n * 2):
        a = math.radians(turn + i * 180 / n)
        k = r if i % 2 == 0 else r * inner
        pts.append((x + math.cos(a) * k, y + math.sin(a) * k))
    return P(pts, True)


def at(x, y, body, scale=1.0, turn=0.0, flip=False):
    return f'<g transform="translate({x:.1f},{y:.1f}) rotate({turn}) scale({-scale if flip else scale},{scale})">{body}</g>'


def text(x, y, s, size, fill, font="Creepster", anchor="middle", extra=""):
    return f'<text x="{x}" y="{y}" font-family="{font}" font-size="{size}" fill="{fill}" text-anchor="{anchor}" {extra}>{s}</text>'


def word(x, y, s, size, fill, w=6, font="Creepster", extra=""):
    return (f'<text x="{x}" y="{y}" font-family="{font}" font-size="{size}" fill="{INK}" stroke="{INK}" stroke-width="{w}" stroke-linejoin="round" text-anchor="middle" {extra}>{s}</text>'
            + text(x, y, s, size, fill, font, extra=extra))


PLAYFIELD = "M12,960 V166 A154,154 0 0 1 166,12 H394 A154,154 0 0 1 548,166 V960 Z"


def lamp(kind, x, y, r, color, turn=0):
    """A lamp in the floor that is off: dark glass with an edge. The game lights it."""
    dark = f'fill="{color}" fill-opacity=".30" stroke="{INK}" stroke-width="3"'
    edge = f'fill="none" stroke="#fff" stroke-opacity=".28" stroke-width="1.6"'
    if kind == "arrow":
        d = f"M0,{-r * 1.25:.1f} L{r:.1f},{r * .15:.1f} L{r * .42:.1f},{r * .1:.1f} L{r * .42:.1f},{r:.1f} L{-r * .42:.1f},{r:.1f} L{-r * .42:.1f},{r * .1:.1f} L{-r:.1f},{r * .15:.1f} Z"
        return at(x, y, f'<path d="{d}" fill="#0c0612" fill-opacity=".75"/><path d="{d}" {dark} stroke-linejoin="round"/><path d="{d}" {edge} transform="scale(.84)"/>', turn=turn)
    return f'<circle cx="{x}" cy="{y}" r="{r}" fill="#0c0612" fill-opacity=".75"/><circle cx="{x}" cy="{y}" r="{r}" {dark}/><circle cx="{x}" cy="{y}" r="{r * .82:.1f}" {edge}/>'


def walls(t, rail, rubber, plastic):
    """All walls of a table. rail, rubber and plastic: (shade, base, light)."""
    out = []
    looks = {0: rail, 1: rubber, 2: plastic, 3: rail}
    lines = [(P(p), m) for p, m in t.walls] + [(arc_path(*a), 0) for a in t.arcs[2:]]
    lines.append(("M16,970 V166 A150,150 0 0 1 166,16 H394 A150,150 0 0 1 544,166 V970", 0))
    for d, m in lines:
        out.append(f'<path d="{d}" fill="none" stroke="#000" stroke-opacity=".38" stroke-width="13" stroke-linecap="round" stroke-linejoin="round" transform="translate(4,7)"/>')
    for d, m in lines:
        out.append(strokes(d, (INK, 13)))
    for d, m in lines:
        shade, base, light = looks[m]
        w = 9 if m == 1 else 7.5
        out.append(strokes(d, (shade, w)) + f'<g transform="translate(-.8,-1)">{strokes(d, (base, w - 2.4))}</g><g transform="translate(-1.6,-2)">{strokes(d, (light, 1.8))}</g>')
    return "".join(out)


def island(points, fill, top, light):
    """A block that stands on the floor: a shadow, an edge, and a top with a light side."""
    d = P(points, True)
    return (f'<path d="{d}" fill="#000" fill-opacity=".4" stroke="#000" stroke-opacity=".4" stroke-width="13" stroke-linejoin="round" transform="translate(5,9)"/>'
            + shape(d, INK, 14) + shape(d, fill, 8, fill) + f'<g transform="translate(-1,-2)">{shape(d, top, 3, light)}</g>')
