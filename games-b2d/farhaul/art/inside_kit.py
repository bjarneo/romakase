"""More helpers for the inside of the ship and the stations: plates, pipes, lamps, screens and boxes."""
from kit import INK, Page, at, box, cel, line, new_id, oval, path, ring

STEEL, STEEL2, STEEL3, IRON = "#7f8bb0", "#565f85", "#b4c0de", "#3d4468"
BRASS, COPPER, WOOD, WOOD2 = "#e0a63f", "#c9743f", "#b9794a", "#7d4c34"
RED, YELLOW, CREAM, TEAL, BLUE, GREEN, PINK, PURPLE, ORANGE = "#e0483f", "#ffc83b", "#f3e6c8", "#2f9c8f", "#4f8fd9", "#6fd98a", "#ff8fb8", "#9c7bea", "#ff8a3d"
DARK = "#232747"


def mix(a, b, k):
    a, b = a.lstrip("#"), b.lstrip("#")
    return "#" + "".join(f"{round(int(a[i:i + 2], 16) * (1 - k) + int(b[i:i + 2], 16) * k):02x}" for i in (0, 2, 4))


def dk(c, k=.32):
    return mix(c, "#2a1a3c", k)


def lt(c, k=.4):
    return mix(c, "#ffffff", k)


def sh(d, c, w=4, dx=-4, dy=-4, rim=True, inside="", k=.32):
    """A shape in one colour with its shade, its light and its outline."""
    return cel(d, c, dk(c, k), w, dx, dy, lt(c, .55) if rim else None, inside)


def bolts(pts, r=2.3, c="#d9e0f0"):
    return "".join(oval(x, y, r, r, c, 1.6) for x, y in pts)


def blk(x, y, w, h, c, r=6, o=4, bolt=False, inside="", k=.32):
    out = sh(box(x, y, w, h, r), c, o, -3.5, -3.5, True, inside, k)
    if bolt:
        out += bolts([(x + 8, y + 8), (x + w - 9, y + 8), (x + 8, y + h - 9), (x + w - 9, y + h - 9)])
    return out


def pipe(d, c=COPPER, w=9, o=4):
    k = w * .2
    return line(d, INK, w + o * 2) + line(d, dk(c, .22), w) + line(d, c, w * .62, f'transform="translate({-k:.1f},{-k:.1f})"') + line(d, lt(c, .6), w * .18, f'transform="translate({-k * 1.6:.1f},{-k * 1.6:.1f})"')


def cable(d, c, w=3.5):
    return line(d, INK, w + 4) + line(d, c, w)


def clip(d, inside):
    c = new_id()
    return f'<clipPath id="{c}"><path d="{d}"/></clipPath><g clip-path="url(#{c})">{inside}</g>'


def hazard(x, y, w, h, o=3.5, s=12, r=2):
    bars = "".join(f'<path d="M{x + i},{y + h} l{s},0 l{h},{-h} l{-s},0 Z" fill="{INK}"/>' for i in range(-int(h) - s, int(w) + s, s * 2))
    d = box(x, y, w, h, r)
    return f'<path d="{d}" fill="{YELLOW}"/>' + clip(d, bars) + path(d, "none", o)


def lamp(x, y, r, c, o=3):
    return oval(x, y, r, r, c, o) + oval(x - r * .3, y - r * .35, r * .3, r * .25, "#fff")


def scr(x, y, w, h, c="#5ce1ff", inside="", frame=STEEL2, o=4):
    """A small screen with something that shines on it."""
    d = box(x + 5, y + 5, w - 10, h - 10, 4)
    return blk(x, y, w, h, frame, 7, o) + path(d, "#10203a", 2.5) + clip(d, f'<path d="{d}" fill="{c}" opacity=".22"/>' + inside) + path(f"M{x + 8},{y + 8} L{x + w * .5:.0f},{y + 8} L{x + 9},{y + h * .5:.0f} Z", "#fff", 0, more='opacity=".16"')


def wave(x, y, w, h, c, n=3, sw=2.6):
    s = w / n
    return line(f"M{x},{y}" + "".join(f" q{s / 4:.1f},{-h} {s / 2:.1f},0 q{s / 4:.1f},{h} {s / 2:.1f},0" for _ in range(n)), c, sw)


def gauge(x, y, r, turn=30, c=CREAM, o=3.5):
    return oval(x, y, r, r, c, o) + line(f"M{x - r * .55:.1f},{y + r * .1:.1f} A{r * .6:.1f},{r * .6:.1f} 0 0,1 {x + r * .55:.1f},{y + r * .1:.1f}", RED, 2) + at(x, y, line(f"M0,2 L0,{-r * .62:.1f}", INK, 2.6), turn) + oval(x, y, 2.2, 2.2, INK)


def vent(x, y, w, h, n=4, c=STEEL2):
    s = (h - 8) / n
    return blk(x, y, w, h, c, 5, 3.5) + "".join(path(box(x + 6, y + 6 + i * s, w - 12, s * .55, 2), INK) for i in range(n))


def shine(x, y, w, h, op=.35, r=3):
    return f'<path d="{box(x, y, w, h, r)}" fill="#fff" opacity="{op}"/>'


def crate(x, y, w, h, c=WOOD, o=3.5, cross=True):
    out = blk(x, y, w, h, c, 3, o)
    if cross:
        out += line(f"M{x + 7},{y + h - 7} L{x + w - 7},{y + 7}", dk(c, .35), 4)
    return out + line(f"M{x + 2},{y + 9} H{x + w - 2} M{x + 2},{y + h - 9} H{x + w - 2}", dk(c, .4), 2.4) + bolts([(x + 6, y + 5), (x + w - 6, y + 5), (x + 6, y + h - 5), (x + w - 6, y + h - 5)], 1.5)


def books(x, y, items, h=24, o=2.6):
    out = ""
    for i, (w, k, c) in enumerate(items):
        out += blk(x, y - h * k, w, h * k, c, 1.5, o) + line(f"M{x + 2},{y - h * k + 6:.1f} h{w - 4}", lt(c, .5), 1.6)
        x += w
    return out


def leaf(x, y, l, w, c, turn=0, o=3):
    return at(x, y, path(f"M0,0 C{-w},{-l * .35} {-w * .8},{-l * .8} 0,{-l} C{w * .8},{-l * .8} {w},{-l * .35} 0,0 Z", c, o) + line(f"M0,{-l * .1} V{-l * .78}", dk(c, .3), 1.8), turn)


def bush(x, y, c, k=1.0, o=3):
    return at(x, y, "".join(leaf(0, 0, l, 8, col, t, o) for t, l, col in ((-62, 30, dk(c, .2)), (62, 30, dk(c, .2)), (-34, 38, c), (34, 38, c), (0, 42, lt(c, .15)))), 0, k)


def pot(x, y, w, h, c=COPPER, o=3.5):
    return sh(f"M{x - w / 2},{y - h} H{x + w / 2} L{x + w * .38},{y} H{x - w * .38} Z", c, o, -3, -2) + blk(x - w / 2 - 3, y - h - 5, w + 6, 8, lt(c, .12), 3, o)


def flask(x, y, h, c, o=3):
    w = h * .42
    d = f"M{x - 4},{y - h} V{y - h * .55:.1f} L{x - w},{y - 5} Q{x - w},{y} {x - w + 5},{y} H{x + w - 5} Q{x + w},{y} {x + w},{y - 5} L{x + 4},{y - h * .55:.1f} V{y - h} Z"
    return path(d, "#e8fbff", 0, more='opacity=".5"') + clip(d, f'<rect x="{x - w}" y="{y - h * .38:.1f}" width="{w * 2}" height="{h}" fill="{c}"/>') + path(d, "none", o) + line(f"M{x - 7},{y - h} H{x + 7}", INK, o + 1) + line(f"M{x - w * .55:.1f},{y - 6} L{x - w * .2:.1f},{y - h * .4:.1f}", "#fff", 2)


def bottle(x, y, w, h, c, o=2.8):
    return blk(x - w / 2, y - h * .72, w, h * .72, c, 3.5, o) + blk(x - w * .22, y - h, w * .44, h * .3, lt(c, .5), 1.5, o - .4) + path(box(x - w / 2 + 2.5, y - h * .48, w - 5, h * .22, 1), CREAM)


def star(x, y, r, c, o=3, k=.45, n=5):
    from math import cos, pi, sin
    p = " L".join(f"{x + sin(i * pi / n) * (r if i % 2 == 0 else r * k):.1f},{y - cos(i * pi / n) * (r if i % 2 == 0 else r * k):.1f}" for i in range(n * 2))
    return path(f"M{p} Z", c, o)


def gear(x, y, r, c, n=8, o=4, hole=.3):
    from math import cos, pi, sin
    pts = []
    for i in range(n):
        a = i * 2 * pi / n
        for da, k in ((-.24, .78), (-.15, 1), (.15, 1), (.24, .78)):
            b = a + da * 2 * pi / n * 1.35
            pts.append(f"{x + cos(b) * r * k:.1f},{y + sin(b) * r * k:.1f}")
    return sh("M" + " L".join(pts) + " Z", c, o, -r * .08, -r * .08) + oval(x, y, r * hole, r * hole, IRON, o - .6)


def cross(x, y, r, c, o=0):
    k = r * .36
    return path(f"M{x - k},{y - r} H{x + k} V{y - k} H{x + r} V{y + k} H{x + k} V{y + r} H{x - k} V{y + k} H{x - r} V{y - k} H{x - k} Z", c, o)


def tint(x, y, w, h, c, op, r=4):
    return f'<path d="{box(x, y, w, h, r)}" fill="{c}" opacity="{op}"/>'
