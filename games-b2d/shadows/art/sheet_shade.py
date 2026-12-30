"""The shadows of the toys, each in four grades: from a sharp edge to a very soft one. Each has a second, pale edge around it.
This also writes data/outlines.txt: the outline of each shadow, which is the ground for the hero."""
import copy
import subprocess
import sys
import xml.etree.ElementTree as ET
from io import BytesIO
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

from pen import Sheet, path
from toys import TOYS, WHITE

BOX = (-300, -260, 600, 520)
# For each grade: how soft the edge is, how wide the pale second edge is, and pixels for one unit.
GRADES = [(0.9, 4.0, 1.0), (3.2, 8.0, .7), (6.5, 14.0, .5), (11.0, 22.0, .34)]


def shape(t):
    """The black shape with its cuts, as a mask, and the coloured paper."""
    cuts = "".join(path(d, "#000") for d in t.cuts if d not in [g[0] for g in t.glass]) + "".join(path(d, "none", "#000", w) for d, w in t.slits)
    panes = "".join(path(d, "#000") for d, _ in t.glass)
    return cuts, panes


def white(name, new):
    """A second shadow that takes the colour of a lamp in the last act."""
    t = copy.copy(next(t for t in TOYS if t.name == name))
    t.name, t.tone, t.glass = new, WHITE, [(d, "#ffffff") for d, _ in t.glass]
    return t


def sheets(out):
    for t in TOYS + [white("dino", "dragon"), white("wing", "sail")]:
        cuts, panes = shape(t)
        for i, (soft, edge, scale) in enumerate(GRADES):
            s = Sheet(f"{t.name}_{i}", BOX, scale / 2)
            s.defs.append(f'<mask id="m" maskUnits="userSpaceOnUse" x="-300" y="-260" width="600" height="520"><rect x="-300" y="-260" width="600" height="520" fill="#fff"/>{cuts}{panes}</mask>')
            for name, r in (("a", soft), ("b", edge * .42)):
                s.defs.append(f'<filter id="{name}" filterUnits="userSpaceOnUse" x="-300" y="-260" width="600" height="520"><feGaussianBlur stdDeviation="{r}"/></filter>')
            wide = f'<g filter="url(#b)" opacity=".30"><path d="{t.d}" fill="{t.tone}" stroke="{t.tone}" stroke-width="{2 * edge}" stroke-linejoin="round"/></g>'
            core = f'<g mask="url(#m)"><path d="{t.d}" fill="{t.tone}"/></g>' + "".join(path(d, c, more='opacity=".62"') for d, c in t.glass)
            s.part(f"{t.name}.{i}", wide + f'<g filter="url(#a)" opacity=".90">{core}</g>', t.pivot)
            s.save(out)


def trace(mask):
    """The borders of a mask as lists of points. The solid side is on the right hand."""
    h, w = mask.shape
    m = np.zeros((h + 2, w + 2), bool)
    m[1:-1, 1:-1] = mask
    # Each side between a full and an empty pixel is one step.
    go = {}
    ys, xs = np.nonzero(m)
    for y, x in zip(ys.tolist(), xs.tolist()):
        if not m[y - 1, x]:
            go.setdefault((x, y), []).append((x + 1, y))
        if not m[y, x + 1]:
            go.setdefault((x + 1, y), []).append((x + 1, y + 1))
        if not m[y + 1, x]:
            go.setdefault((x + 1, y + 1), []).append((x, y + 1))
        if not m[y, x - 1]:
            go.setdefault((x, y + 1), []).append((x, y))
    rings = []
    while go:
        first = next(iter(go))
        at, ring = first, []
        while True:
            ring.append(at)
            to = go[at].pop()
            if not go[at]:
                del go[at]
            at = to
            if at == first:
                break
        rings.append([(x - 1, y - 1) for x, y in ring])
    return rings


def simple(p, far):
    """Leave out points that change the line by less than `far`."""
    def part(a, b):
        if b - a < 2:
            return []
        q = np.array(p[a + 1:b], float)
        s, e = np.array(p[a], float), np.array(p[b % len(p)], float)
        d = e - s
        long = np.hypot(*d)
        off = np.abs((q[:, 0] - s[0]) * d[1] - (q[:, 1] - s[1]) * d[0]) / long if long > 0 else np.hypot(*(q - s).T)
        k = int(off.argmax())
        if off[k] < far:
            return []
        k += a + 1
        return part(a, k) + [k] + part(k, b)

    n = len(p)
    q = np.array(p, float)
    half = int(np.hypot(*(q - q[0]).T).argmax())
    keep = [0] + part(0, half) + [half] + part(half, n)
    return [p[i] for i in keep]


def outlines(out):
    lines = []
    for t in TOYS:
        if not t.solid:
            continue
        svg = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{BOX[0]} {BOX[1]} {BOX[2]} {BOX[3]}"><path d="{t.d}"/></svg>'
        png = subprocess.run(["rsvg-convert", "-w", str(BOX[2] * 2), "-h", str(BOX[3] * 2)], input=svg.encode(), capture_output=True, check=True).stdout
        im = Image.open(BytesIO(png)).getchannel("A").point(lambda v: 255 if v > 127 else 0)
        if t.close:
            k = int(t.close * 2) // 2 * 2 + 1
            im = im.filter(ImageFilter.MaxFilter(k)).filter(ImageFilter.MinFilter(k))
        rings = trace(np.array(im) > 0)
        n = 0
        for r in rings:
            # Holes run the other way round. The hero cannot stand in them.
            area = sum(r[i][0] * r[(i + 1) % len(r)][1] - r[(i + 1) % len(r)][0] * r[i][1] for i in range(len(r))) / 8
            if area < 500:
                continue
            q = simple(r, 3.0)
            n += len(q)
            lines.append(f"{t.name} " + " ".join(f"{x / 2 + BOX[0] - t.pivot[0]:g} {y / 2 + BOX[1] - t.pivot[1]:g}" for x, y in q))
        assert n < 170, f"{t.name} has {n} points"
    (out / "outlines.txt").write_text("\n".join(lines) + "\n")
    print("outlines:", len(lines), "rings,", sum(l.count(" ") // 2 for l in lines), "points")


sheets(Path(sys.argv[1]))
outlines(Path(__file__).parent.parent / "data")
