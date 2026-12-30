"""How the animals of Cloud Shepherd are built: a body, a head that nods, sometimes a tail and a part in front.
The game draws the eyes and the mouth, because they look at the clouds. `rig` keeps the places of all these parts."""
import math

from pen import INK, Sheet, at, blob, box, curls, dot, ell, leaf, line, path, shine, star_, tufts

RIGS = []
W = 4.0


def rig(name, neck, eyes=None, mouth=None, tail=None, front=None):
    """neck: from the feet. eyes: (left x, right x, y, size) and mouth: (x, y, size), both from the neck. tail and front: from the feet."""
    e, m, t, f = eyes or (0, 0, 0, 0), mouth or (0, 0, 0), tail or (0, 0), front or (0, 0)
    RIGS.append(" ".join(["rig", name] + [f"{v:g}" for v in (*neck, *e, *m, *t, *f)]))


def low(y, color, a=.55, bend=10):
    """The shade on the lower part of a shape."""
    return path(f"M-200,{y} Q0,{y + bend * 2} 200,{y} V300 H-200 Z", color, more=f'opacity="{a}"')


def side(x, color, a=.5):
    """The shade on the right side of a shape."""
    return path(f"M{x},-300 Q{x + 14},-60 {x - 6},200 H300 V-300 Z", color, more=f'opacity="{a}"')


def skull(s, base, dark, w, h, marks="", cheeks=None, d=None, light=True, sy=0.0):
    """A big round head. Its lowest point is the neck at 0,0."""
    y = -h * .94
    d = d or blob([(-w, y + h * .12), (-w * .78, y - h * .72), (0, y - h), (w * .78, y - h * .72), (w, y + h * .12), (w * .64, y + h * .8), (0, y + h * .98), (-w * .64, y + h * .8)])
    g = s.toon(d, base, at(0, y, low(h * .38 + sy, dark)) + marks, W)
    if light:
        g += shine(-w * .46, y - h * .60, w * .2, h * .12, -28, .55)
    return g


def pear(s, base, dark, w, h, belly=None, marks="", bw=.62, bh=.62):
    """A soft body that stands on 0,0."""
    d = blob([(-w * .62, -h * .92), (0, -h * 1.02), (w * .62, -h * .92), (w, -h * .34), (w * .74, -3), (0, 0), (-w * .74, -3), (-w, -h * .34)])
    inner = low(-h * .26, dark) + (dot(0, -h * .36, w * bw, h * bh * .62, belly) if belly else "") + marks
    return s.toon(d, base, inner, W)


def foot(s, x, base, rx=13, ry=8, y=-6, toes=""):
    return s.toon(ell(x, y, rx, ry), base, at(x, y, toes), W)


def arm(s, x, y, turn, base, long=24, wide=8, tip=None):
    inner = dot(long, 0, 8, 12, tip) if tip else ""
    return at(x, y, s.toon(f"M-2,{-wide * .8} C{long * .5},{-wide} {long},{-wide} {long + 4},0 C{long},{wide} {long * .5},{wide} -2,{wide * .8} Z", base, inner, W), turn)


def pair(f, x=0):
    return at(-x, 0, f) + at(x, 0, f, 0, -1, 1)


def nose(x, y, w=6, c="#3a2436", kind=0):
    if kind == 1:
        return dot(x, y, w, w * .72, c, INK, 2) + shine(x - w * .3, y - w * .28, w * .3, w * .18, -20, .8)
    return path(f"M{x - w},{y - w * .5} Q{x},{y - w * .9} {x + w},{y - w * .5} Q{x + w * .6},{y + w * .6} {x},{y + w * .7} Q{x - w * .6},{y + w * .6} {x - w},{y - w * .5} Z", c, INK, 2) + shine(x - w * .3, y - w * .3, w * .3, w * .16, -10, .7)


def ear_round(s, r, base, inner):
    return s.toon(ell(0, 0, r, r), base, dot(1, 2, r * .58, r * .62, inner), W)


def ear_tip(s, w, h, base, inner):
    return s.toon(f"M{-w},8 C{-w * 1.05},{-h * .5} {-w * .5},{-h * .9} {-w * .1},{-h} C{w * .5},{-h * .7} {w},{-h * .2} {w},8 Z", base, path(f"M{-w * .5},6 C{-w * .5},{-h * .4} {-w * .3},{-h * .6} {-w * .05},{-h * .72} C{w * .3},{-h * .5} {w * .5},{-h * .1} {w * .5},6 Z", inner), W)


def ear_long(s, w, h, base, inner):
    return s.toon(blob([(-w * .6, 4), (-w, -h * .5), (-w * .2, -h), (w * .8, -h * .6), (w * .6, 4)]), base, path(blob([(-w * .25, 0), (-w * .5, -h * .5), (-w * .1, -h * .82), (w * .4, -h * .55), (w * .25, 0)]), inner), W)


def ear_flop(s, base, dark, long=34, wide=13):
    return s.toon(blob([(-6, -6), (8, -8), (wide, long * .5), (4, long), (-wide, long * .7), (-wide, 6)]), base, low(long * .5, dark), W)


def plush(s, name, c, hw=38, hh=32, bw=27, bh=56, ears="", marks="", body_marks="", snout="", top="", tail=None, tail_at=(-20, -14), arms=True, feet=True, er=8.6, eyes=None,
          mouth=None, belly=True, front=None, front_at=(0, -40), neck_y=None, over="", back="", arm_turn=(112, 68), long=22):
    """A soft animal that stands. c: base, shade, belly, paws."""
    base, dark, light, paw = c
    g = back
    if feet:
        g += foot(s, -bw * .52, paw) + foot(s, bw * .52, paw)
    g += pear(s, base, dark, bw, bh, light if belly else None, body_marks)
    if arms:
        g += arm(s, -bw * .74, -bh * .74, arm_turn[0], base, long, tip=paw if paw != base else None) + arm(s, bw * .74, -bh * .74, arm_turn[1], base, long, tip=paw if paw != base else None)
    s.part(f"{name}_b", g + over)
    s.part(f"{name}_h", ears + skull(s, base, dark, hw, hh, marks) + snout + top)
    if tail:
        s.part(f"{name}_t", tail)
    if front:
        s.part(f"{name}_f", front)
    e = eyes or (-hw * .42, hw * .42, -hh * 1.04, er)
    rig(name, (0, neck_y if neck_y is not None else -bh * .86), e, mouth or (0, -hh * .42, 1), tail_at if tail else None, front_at if front else None)


def fluff(cx, cy, rx, ry, n=10, seed=1):
    return curls(cx, cy, rx, ry, n, .32, 0, seed)


__all__ = [n for n in dir() if not n.startswith("__")]
