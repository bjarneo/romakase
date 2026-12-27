"""Helpers for the monsters: flesh, bones, eyes, teeth, and the list of parts that the code moves.

A monster is drawn in one piece, about 120 units high, with its feet at 0, 0, and it looks to the right. Each part has a pivot
at its joint. The same numbers go to data/fo_rig.txt, so that the code puts the parts together and moves them.
"""
import math
import random
from pathlib import Path

from kit import INK, at, box, cel, line, oval, path, ring

ROLE = {n: i for i, n in enumerate(
    "fix leg arm head jaw tail wing sway turn grow glow spin float breath low high eye mouth orbit roll turnq part slide slideq pile mask".split())}
FOES = []
SHARED = []
DARK = "#1f0610"
TONGUE = "#a83a48"
BONE = ("#e6d6ac", "#9a8054", "#fff8de")
STONE = ("#8d93a0", "#4d5264", "#cfd6e4")
STEEL = ("#a4adba", "#555e70", "#e8f0f8")
RUST = ("#b06a3e", "#5e3022", "#f0b078")
YELLOW = ("#c99a34", "#7c5518", "#f0d890")
MEAT = ("#b23a3c", "#560f1c", "#f0907c")
GUT = ("#c4686a", "#742838", "#f4b8a8")
SKIN = ("#c8b294", "#77593f", "#f2e4c8")
ROT = ("#8f9c6e", "#454f34", "#ccd6a0")
CHAR = ("#463436", "#1e1418", "#8a5a48")
BLOOD = "#8e1220"
WET = "#d8424a"


class Foe:
    """One monster: `size` is the number of units in the game for one unit of the drawing."""

    def __init__(s, kind, name, size, top, skin, scale=0.62, view=(-170, -230, 340, 280)):
        s.kind, s.name, s.size, s.top, s.skin, s.scale, s.view = kind, name, size, top, skin, scale, view
        s.images, s.bits, s.index = [], [], {}
        # `back`: so many parts at the start of the list are drawn last, over all others.
        s.back = 0
        FOES.append(s)

    def image(s, name, body, x, y):
        s.images.append((f"{s.name}_{name}", body, (x, y)))

    def part(s, name, body, x, y, role="fix", a=0.0, b=0.0, up=None, **more):
        """A new picture with its joint at x, y, and one place for it."""
        s.image(name, body, x, y)
        return s.put(name, role, x, y, a, b, up, **more)

    def put(s, image, role="fix", x=0.0, y=0.0, a=0.0, b=0.0, up=None, sx=1.0, sy=1.0, c=0xFFFFFF, c2=0xFFFFFF, id=None, keep=False):
        n = len(s.bits)
        # `keep`: one sees this part also when the monster hides.
        c2 = 1 if keep else c2
        s.index[id or image] = n
        full = image if image.startswith("fo_") else f"{s.name}_{image}"
        s.bits.append((full, ROLE[role], 99 if up is None else s.index[up], x, y, a, b, sx, sy, c, c2))
        return n

    def glow(s, x, y, r, color, a, up=None, keep=False):
        """Soft light: `a` is how bright it is in rest, and p makes it brighter."""
        k = r / 64
        s.put("fo_light", "glow", x, y, a, 0.0, up, k, k, c=color, keep=keep)

    def eye(s, x, y, r, up=None, pupil=0, tilt=0.0, white=0xF0E0A0, lid=None):
        """An eye in a black hole. `r` is the size of the hole, and the eye is half of it. `tilt` turns the lid."""
        s.put(f"fo_pup{pupil}", "eye", x, y, r, tilt, up, c=white, c2=int((lid or s.skin)[1:], 16))


def num(c):
    return int(c[1:], 16)


# ---------------------------------------------------------------------------------------------- shapes

def smooth(points, closed=True, k=0.5):
    """A soft line through the points. A point with a third number is a corner."""
    p = [(q[0], q[1]) for q in points]
    sharp = [len(q) > 2 for q in points]
    n = len(p)
    out = f"M{p[0][0]:.1f},{p[0][1]:.1f}"
    last = n if closed else n - 1
    for i in range(last):
        a, b = p[i], p[(i + 1) % n]
        z = p[i - 1] if closed or i > 0 else a
        c = p[(i + 2) % n] if closed or i + 2 < n else b
        t1 = (0, 0) if sharp[i] else ((b[0] - z[0]) * k / 3 * 1.0, (b[1] - z[1]) * k / 3 * 1.0)
        t2 = (0, 0) if sharp[(i + 1) % n] else ((c[0] - a[0]) * k / 3, (c[1] - a[1]) * k / 3)
        out += f" C{a[0] + t1[0]:.1f},{a[1] + t1[1]:.1f} {b[0] - t2[0]:.1f},{b[1] - t2[1]:.1f} {b[0]:.1f},{b[1]:.1f}"
    return out + (" Z" if closed else "")


def star(x, y, r, r2, n, turn=0.0, ry=1.0, k=0.0):
    """A shape with n points. With k it is a soft one, such as fur."""
    pts = []
    for i in range(n * 2):
        a = turn + math.pi * i / n
        q = r if i % 2 == 0 else r2
        pts.append((x + math.cos(a) * q, y + math.sin(a) * q * ry))
    if k:
        return smooth(pts, True, k)
    return "M" + " L".join(f"{a:.1f},{b:.1f}" for a, b in pts) + " Z"


def poly(*pts):
    return "M" + " L".join(f"{a},{b}" for a, b in pts) + " Z"


def shape(d, colors, w=7, inside="", dx=-8, dy=-6):
    """A part with an outline and three tones: base, shade and rim."""
    return cel(d, colors[0], colors[1], w, dx, dy, colors[2], inside)


def shine(x, y, rx, ry, turn=0, o=0.6, color="#fff"):
    return f'<ellipse cx="0" cy="0" rx="{rx}" ry="{ry}" fill="{color}" opacity="{o}" transform="translate({x},{y}) rotate({turn})"/>'


def dots(color, *list_, o=1.0):
    """Spots: x, y, rx, and ry if it is not round."""
    return "".join(f'<ellipse cx="{q[0]}" cy="{q[1]}" rx="{q[2]}" ry="{q[3] if len(q) > 3 else q[2]}" fill="{color}" opacity="{o}"/>' for q in list_)


def rivets(color, *list_, r=3.6):
    return "".join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="{color}" stroke="{INK}" stroke-width="2.4"/>' for x, y in list_)


def fangs(*list_, color="#e8d8ae", w=3.5):
    """Teeth: x, y, width and length. A negative length points up."""
    return "".join(path(f"M{x - b / 2:.1f},{y} L{x:.1f},{y + l} L{x + b / 2:.1f},{y} Z", color, w) for x, y, b, l in list_)


def horn(x, y, long, wide, turn=0, bend=20, colors=BONE, rings=3, w=6, flip=1):
    """A bent horn that starts at x, y and points up."""
    d = f"M{-wide / 2},0 C{-wide / 2 - 2},{-long * .45} {bend * .3 - wide * .3},{-long * .8} {bend},{-long} C{bend * .75 + wide * .25},{-long * .6} {wide / 2 + 3},{-long * .35} {wide / 2},0 Z"
    lines = "".join(line(f"M{-wide / 2 + 1 + i * 1.6},{-long * (.16 + .2 * i)} Q{i * 2},{-long * (.10 + .2 * i)} {wide / 2 + i * .5},{-long * (.2 + .19 * i)}", colors[1], 3) for i in range(rings))
    return at(x, y, shape(d, colors, w, lines, -wide * .16, -2), turn, flip, 1)


def tube(d, colors, wide, w=7):
    """A long thing such as a leg, a tail or a pipe, along a line."""
    return line(d, INK, wide + w * 1.7) + line(d, colors[1], wide) + f'<g transform="translate({-wide * .13:.1f},{-wide * .13:.1f})">{line(d, colors[0], wide * .62)}</g>'


def mouth_hole(d, tongue="", teeth="", w=6):
    from kit import new_id
    c = new_id()
    return f'<clipPath id="{c}"><path d="{d}"/></clipPath><g clip-path="url(#{c})"><path d="{d}" fill="{DARK}"/>{tongue}{teeth}</g>' + path(d, "none", w)


def tongue(x, y, rx, ry):
    return oval(x, y, rx, ry, TONGUE, 3.5) + line(f"M{x - rx * .7},{y - ry * .1} L{x + rx * .6},{y - ry * .2}", "#5a1422", 3)


def teeth(x0, y0, x1, y1, n, long, seed=1, sag=0.0, w=2.6, gum=True):
    """A row of uneven teeth from one point to the other. A negative length points up. `sag` bends the row down."""
    rnd = random.Random(seed * 97 + n)
    at_ = lambda k: (x0 + (x1 - x0) * k, y0 + (y1 - y0) * k + sag * 4 * k * (1 - k))
    out = ""
    if gum:
        out += line(f"M{x0:.1f},{y0:.1f} Q{(x0 + x1) / 2:.1f},{(y0 + y1) / 2 + sag * 2:.1f} {x1:.1f},{y1:.1f}", INK, abs(long) * .42 + 5) + line(f"M{x0:.1f},{y0:.1f} Q{(x0 + x1) / 2:.1f},{(y0 + y1) / 2 + sag * 2:.1f} {x1:.1f},{y1:.1f}", "#8a2a34", abs(long) * .42)
    for i in range(n):
        if n > 5 and rnd.random() < .1:
            continue
        a, b = at_((i + rnd.uniform(-.08, .16)) / n), at_((i + rnd.uniform(.84, 1.08)) / n)
        l, lean = long * rnd.uniform(.5, 1.25), rnd.uniform(-.24, .24) * abs(long)
        c = rnd.choice(("#f2e6c0", "#e0cc98", "#cbb078"))
        m = ((a[0] + b[0]) / 2 + lean, (a[1] + b[1]) / 2 + l)
        out += path(f"M{a[0]:.1f},{a[1]:.1f} L{m[0]:.1f},{m[1]:.1f} L{b[0]:.1f},{b[1]:.1f} Z", c, w)
        if rnd.random() < .4:
            out += line(f"M{a[0]:.1f},{a[1]:.1f} L{(a[0] + m[0]) / 2:.1f},{(a[1] + m[1]) / 2:.1f}", BLOOD, w)
    return out


def maw(d, inside="", w=6):
    """An open mouth: black at the back, wet red at its edge."""
    from kit import new_id
    c = new_id()
    return f'<clipPath id="{c}"><path d="{d}"/></clipPath><g clip-path="url(#{c})"><path d="{d}" fill="{DARK}"/><path d="{d}" fill="none" stroke="#7a1a28" stroke-width="{w * 2.6}"/>{inside}</g>' + path(d, "none", w)


def drool(*list_, color="#d8d0a0"):
    """Threads of spit: x, y and length."""
    return "".join(line(f"M{x},{y} C{x + 1},{y + l * .4} {x - 1.5},{y + l * .6} {x},{y + l}", INK, 5.5) + line(f"M{x},{y} C{x + 1},{y + l * .4} {x - 1.5},{y + l * .6} {x},{y + l}", color, 2.4) + oval(x, y + l, 3.4, 4.6, color, 2.4) for x, y, l in list_)


def drips(*list_, color=BLOOD):
    """Blood that runs down: x, y and length."""
    return "".join(path(f"M{x - 4},{y} C{x - 3},{y + l * .5} {x - 4},{y + l * .8} {x},{y + l} C{x + 4},{y + l * .8} {x + 3},{y + l * .5} {x + 4},{y} Z", color) for x, y, l in list_)


def gash(x, y, l, turn=0, stitch=0, k=.26):
    """An open wound with a wet inside. With `stitch` somebody tried to close it."""
    h = l * k
    b = path(f"M{-l / 2},0 C{-l * .2},{-h} {l * .2},{-h * .9} {l / 2},0 C{l * .22},{h * .8} {-l * .18},{h} {-l / 2},0 Z", "#5a0c18", 4.5) + path(f"M{-l * .34},{h * .1} C{-l * .1},{-h * .4} {l * .14},{-h * .3} {l * .34},{h * .05} C{l * .1},{h * .5} {-l * .1},{h * .5} {-l * .34},{h * .1} Z", WET)
    b += "".join(line(f"M{-l * .36 + l * .72 * (i + .5) / stitch:.1f},{-h * 1.15:.1f} l{(-1) ** i * 2.5},{h * 2.2:.1f}", INK, 3.2) for i in range(stitch))
    return at(x, y, b, turn)


def ribs(x, y, w, h, n=4, turn=0, heart=True, color=BONE):
    """An open chest: a black hole with ribs over it, and something in it that still beats."""
    b = path(f"M{-w * .86},{-h * .4} C{-w * .5},{-h * .62} {w * .5},{-h * .62} {w * .9},{-h * .36} C{w * 1.08},{h * .1} {w * .7},{h * .56} {w * .1},{h * .56} C{-w * .6},{h * .56} {-w * 1.1},{h * .1} {-w * .86},{-h * .4} Z", "#2a060f", 5) + path(f"M{-w * .7},{-h * .3} C{-w * .5},{-h * .5} {-w * .2},{-h * .5} 0,{-h * .46} L{-w * .1},{h * .4} C{-w * .5},{h * .4} {-w * .9},{h * .1} {-w * .7},{-h * .3} Z", "#6a1420")
    if heart:
        b += oval(w * .16, h * .04, w * .3, h * .2, "#a81e2c", 3.5) + oval(w * .08, -h * .03, w * .1, h * .06, "#e8685a")
    for i in range(n):
        q = -h * .38 + h * .76 * i / max(1, n - 1)
        r = w * (1 - .34 * abs(i / max(1, n - 1) - .35))
        d = f"M{-r:.1f},{q - h * .04:.1f} C{-r * .5:.1f},{q + h * .15:.1f} {r * .3:.1f},{q + h * .15:.1f} {r * .86:.1f},{q - h * .02:.1f}"
        b += line(d, INK, h * .1 + 5.5) + line(d, color[1], h * .1) + f'<g transform="translate(-.6,-1.2)">{line(d, color[0], h * .062)}</g>'
    return at(x, y, b, turn)


def bone(d, wide=9, w=5.5):
    return tube(d, BONE, wide, w)


def knob(x, y, r=7, w=5):
    """The end of a bone."""
    return path(ring(x - r * .5, y, r * .8) , BONE[0], w) + path(ring(x + r * .5, y, r * .8), BONE[0], w) + oval(x, y, r * .9, r * .7, BONE[0])


def guts(x, y, l, n=3, colors=GUT, wide=9, seed=1):
    """What hangs out of an open belly."""
    rnd = random.Random(seed)
    out = ""
    for i in range(n):
        q = x + (i - (n - 1) / 2) * wide * 1.5
        k, s = l * rnd.uniform(.65, 1.1), rnd.choice((-1, 1)) * wide
        out += tube(f"M{q:.1f},{y} C{q + s:.1f},{y + k * .35:.1f} {q - s:.1f},{y + k * .6:.1f} {q + s * .5:.1f},{y + k:.1f}", colors, wide, 5)
    return out


def skull(x, y, k=1.0, turn=0, jaw=True, c=BONE, holes=True, seed=1, flip=1):
    """A head without a face. It looks to the right."""
    b = ""
    if jaw:
        b += path("M-8,16 L28,13 C30,28 22,36 8,36 C-4,36 -10,28 -8,16 Z", c[1], 5.5) + teeth(-2, 24, 27, 21, 6, -8, seed + 3, w=2, gum=False)
    b += shape("M-32,-6 C-36,-36 -10,-46 8,-44 C30,-42 38,-22 34,-6 C33,2 31,6 30,14 C20,20 8,18 0,16 C-6,12 -12,12 -18,12 C-28,8 -31,2 -32,-6 Z", c, 6, line("M-20,-34 L-12,-24 L-18,-16", c[1], 3))
    if holes:
        b += path("M-4,-10 C-4,-20 12,-22 14,-10 C14,0 8,4 4,4 C-2,2 -4,-4 -4,-10 Z", INK) + path("M20,-10 C21,-19 31,-18 32,-9 C32,-2 28,2 25,2 C21,0 20,-4 20,-10 Z", INK)
    b += path("M15,0 L20,0 L19,9 L13,9 Z", INK) + teeth(1, 15, 29, 13, 7, 8, seed, w=2, gum=False)
    return at(x, y, b, turn, k * flip, k)


def claw_hand(x, y, k=1.0, turn=0, c=SKIN, nails=BONE, n=4, spread=26, flip=1):
    """A hand with long nails that reaches to the right."""
    b = ""
    for i in range(n):
        a = (i - (n - 1) / 2) * spread
        l = (20, 26, 25, 19, 15)[i]
        b += at(6, 0, tube(f"M0,0 L{l * .55:.1f},-2 L{l},3", c, 6.5, 4.5) + path(f"M{l - 1},-2 L{l + 15},5 L{l - 1},7 Z", nails[0], 3.2), a)
    b += at(4, 2, tube("M0,0 L10,9 L20,8", c, 6, 4.5) + path("M18,4 L30,9 L18,12 Z", nails[0], 3), 58)
    b += shape("M-10,-9 C-4,-14 10,-13 14,-6 C16,2 14,10 8,12 C-2,14 -12,10 -12,2 Z", c, 5)
    return at(x, y, b, turn, k * flip, k)


def rag(x0, x1, top, low, n=5, seed=1, bulge=0):
    """The outline of a torn cloth that hangs down."""
    rnd = random.Random(seed)
    pts = [f"M{x0},{top}", f"C{x0 + (x1 - x0) * .3},{top - 8} {x0 + (x1 - x0) * .7},{top - 8} {x1},{top}"]
    xs = [x1 + bulge + (x0 - x1 - 2 * bulge) * i / (2 * n) for i in range(2 * n + 1)]
    for i, x in enumerate(xs):
        y = low + (rnd.uniform(-2, 12) if i % 2 == 0 else -rnd.uniform(10, 26))
        pts.append(f"L{x:.1f},{y:.1f}")
    return " ".join(pts) + " Z"


def chain(x0, y0, x1, y1, w=3.4, color="#8f98a8", r=6.0):
    """A chain from one point to the other."""
    far = math.hypot(x1 - x0, y1 - y0)
    n = max(2, int(far / (r * 1.45)))
    a = math.degrees(math.atan2(y1 - y0, x1 - x0))
    out = ""
    for i in range(n):
        k = (i + .5) / n
        ry = r * (.62 if i % 2 == 0 else .2)
        out += at(x0 + (x1 - x0) * k, y0 + (y1 - y0) * k, path(ring(0, 0, r, ry), "none", w * 2.3) + path(ring(0, 0, r, ry), "none", w, color), a)
    return out


def hook(x, y, k=1.0, turn=0, color="#c8d0dc", flip=1, blood=True):
    """A meat hook that hangs from its ring."""
    d = "M0,0 V20 C0,28 16,30 18,42 C20,58 -2,64 -12,52 L-16,42"
    return at(x, y, line(d, INK, 13) + line(d, color, 5.5) + (line("M18,40 C20,58 -2,64 -12,52 L-16,42", BLOOD, 4) if blood else "") + path(ring(0, -4, 5.5), "none", 8) + path(ring(0, -4, 5.5), "none", 3.2, color), turn, k * flip, k)


def nails(*list_, color="#b8a890"):
    """Rusty nails: x, y, length and angle."""
    return "".join(at(x, y, line(f"M0,0 V{-l}", INK, 7.5) + line(f"M0,0 V{-l}", color, 3) + line(f"M-4,{-l} H4", INK, 7) + line(f"M-4,{-l} H4", color, 2.6), a) for x, y, l, a in list_)


def cracks(*lines_, color=INK, w=3.2):
    return "".join(line(d, color, w) for d in lines_)


def blob(x, y, r, seed=1, ry=.75):
    """An uneven spot."""
    rnd = random.Random(int(seed * 31 + x * 7 + y * 3))
    n = rnd.choice((7, 8, 9))
    return smooth([(x + math.cos(i * 6.283 / n) * r * (q := rnd.uniform(.55, 1.2)), y + math.sin(i * 6.283 / n) * r * q * ry) for i in range(n)], True, .9)


def flesh(d, colors, w=7, inside="", seed=1, spots=5, box_=(-50, -90, 90, 80)):
    """A body with wounds in the skin: raw spots and dark veins in the box x, y, width, height."""
    rnd = random.Random(seed)
    b = ""
    for _ in range(spots):
        x, y, r = box_[0] + rnd.random() * box_[2], box_[1] + rnd.random() * box_[3], rnd.uniform(3, 8)
        b += path(blob(x, y, r * 1.4, seed), colors[1]) if rnd.random() < .5 else path(blob(x, y, r * 1.4, seed), "#6a1420") + path(blob(x - 1, y - 1, r * .8, seed), WET)
    for _ in range(spots // 2 + 1):
        x, y = box_[0] + rnd.random() * box_[2], box_[1] + rnd.random() * box_[3]
        b += line(f"M{x:.1f},{y:.1f} l{rnd.uniform(-9, 9):.1f},{rnd.uniform(5, 12):.1f} l{rnd.uniform(-9, 9):.1f},{rnd.uniform(4, 10):.1f}", colors[1], 2.6)
    return shape(d, colors, w, b + inside)


# ---------------------------------------------------------------------------------------------- the files

def eye_svg(x, y, r, tilt, white, skin, pupil):
    from foe_shared import socket
    k = r / 20
    lid = "" if tilt == 0 else at(x, y, path("M-20,-8 A20,20 0 0,1 20,-8 Z", skin, 5), tilt * 57.3, k)
    return at(x, y, socket(f"#{white:06x}"), 0, k) + at(x + r * .1, y + r * .03, pupil, 0, k) + lid


def preview(foe, x, y, scale):
    """The whole monster in rest, to look at."""
    pic = {n: b for n, b, _ in foe.images}
    piv = {n: p for n, _, p in foe.images}
    from foe_shared import PUPILS
    out = ""
    for full, role, up, px, py, a, b, sx, sy, c, c2 in (foe.bits[:foe.back - 1:-1] + foe.bits[:foe.back] if foe.back else foe.bits):
        if role == ROLE["eye"]:
            out += eye_svg(px, py, a, b, c, f"#{c2:06x}", PUPILS[int(full[6:])])
        elif full in pic and role not in (ROLE["glow"], ROLE["high"], ROLE["pile"]):
            q = piv[full]
            op = ' opacity=".35"' if role == ROLE["grow"] else ""
            out += f'<g transform="translate({px},{py}) scale({sx},{sy}) translate({-q[0]},{-q[1]})"{op}>{pic[full]}</g>'
    return at(x, y, out, 0, scale)


def lift(body):
    """Lighter middle tones, because the grit and the night of the game take much light away. Ink stays dark."""
    import colorsys
    import re

    def one(m):
        r, g, b = (int(m[1][i:i + 2], 16) / 255 for i in (0, 2, 4))
        grey = 0.3 * r + 0.59 * g + 0.11 * b
        if grey < 0.1:
            return m[0]
        h, l, s = colorsys.rgb_to_hls(r, g, b)
        l = l ** 0.66 * 0.97
        r, g, b = colorsys.hls_to_rgb(h, l, min(1.0, s * 1.16))
        return "#" + "".join(f"{round(q * 255):02x}" for q in (r, g, b))

    return re.sub(r"#([0-9a-fA-F]{6})\b", one, body)


def save(out, rig, low=0, high=47):
    """Write the pictures and the joints of the kinds from `low` to `high`. The shared pictures are with the first ones."""
    from kit import part
    names = []
    own = [f for f in FOES if low <= f.kind <= high]
    for f in own + (SHARED if low == 0 else []):
        # A part can be drawn away from its place, so the picture has room on all sides. The sheet cuts the empty room away.
        v = (-320, -360, 660, 600) if 48 <= getattr(f, "kind", 99) <= 60 else (-240, -260, 480, 380)
        body = "".join(part(n, b, f"{p[0]},{p[1]}") for n, b, p in f.images)
        if f in own:
            body = lift(body)
        (Path(out) / f"{f.name}.svg").write_text(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{v[0]} {v[1]} {v[2]} {v[3]}" data-scale="{round(f.size * 1.0, 3) if getattr(f, "kind", 99) < 48 else f.scale}">{body}</svg>')
    for f in sorted(own, key=lambda q: q.kind):
        names.append(f"foe {f.kind} {f.size} {f.top[0]} {f.top[1]} {num(f.skin)} {int(f.back)}")
        for b in f.bits:
            names.append(" ".join(f"{q:g}" if isinstance(q, float) else str(q) for q in b))
    Path(rig).write_text("\n".join(names) + "\n")
