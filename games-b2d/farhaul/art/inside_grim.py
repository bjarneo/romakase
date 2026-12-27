"""The same helpers as inside_kit, but each color gets old: rust, soot and bone. The rooms, the shell and the side of the ship use this file.
A second copy of inside_kit is loaded, and its drawing functions pass each color through `grim`."""
import importlib.util
import re
from colorsys import hsv_to_rgb, rgb_to_hsv
from pathlib import Path

import inside_dark as D
import kit as K

_s = importlib.util.spec_from_file_location("inside_kit_grim", Path(__file__).parent / "inside_kit.py")
_m = importlib.util.module_from_spec(_s)
_s.loader.exec_module(_m)
_done = {}


def grim(c):
    """A color of the clean ship becomes a color of the Coffin."""
    if not isinstance(c, str) or not c.startswith("#") or c == K.INK:
        return c
    if c not in _done:
        x = c.lstrip("#")
        x = "".join(q * 2 for q in x) if len(x) == 3 else x
        h, s, v = rgb_to_hsv(*(int(x[i:i + 2], 16) / 255 for i in (0, 2, 4)))
        h *= 360
        if s < .16:
            h, s, v = 36, .2, v * .62
        elif h < 18 or h > 342:
            h, s, v = 4, min(.74, s * .95), v * .5
        elif h < 41:
            h, s, v = h * .9, s * .82, v * .56
        elif h < 68:
            h, s, v = 38, s * .78, v * .58
        elif h < 172:
            h, s, v = 72, s * .62, v * .44
        elif h < 262:
            h, s, v = 28 if v < .55 else 205, s * .3, v * .5
        else:
            h, s, v = 356, s * .5, v * .4
        _done[c] = "#" + "".join(f"{round(q * 255):02x}" for q in hsv_to_rgb(h / 360, s, v))
    return _done[c]


def _path(d, fill="none", w=0.0, ink=K.INK, more=""):
    return K.path(d, grim(fill), w, grim(ink), more)


def _oval(cx, cy, rx, ry, fill, w=0.0, more=""):
    return K.oval(cx, cy, rx, ry, grim(fill), w, more)


def _line(d, c, w, more=""):
    return K.line(d, grim(c), w, more)


def _sh(d, c, w=4, dx=-4, dy=-4, rim=True, inside="", k=.32):
    """One hard light from the left, and the rest is nearly black."""
    g = grim(c)
    return K.cel(d, g, _m.mix(g, K.INK, .66), w, dx * 1.5, dy * .9, _m.lt(g, .22) if rim else None, inside)


for n, f in (("path", _path), ("oval", _oval), ("line", _line), ("sh", _sh)):
    setattr(_m, n, f)
globals().update({n: getattr(_m, n) for n in dir(_m) if not n.startswith("_")})



def lift(m):
    """The dirt step makes all darker, so the parts start with more light. Ink and black stay."""
    c = m.group(0)
    q = [int(c[i:i + 2], 16) for i in (1, 3, 5)]
    if max(q) < 46:
        return c
    k = 1.38 if max(q) < 150 else 1.22
    return "#" + "".join(f"{min(236, round(x * k)):02x}" for x in q)


LAIRS = {}
EXTRA = {}


class Page(K.Page):
    """A page where inside_lairs.py can take the place of a part, or put more on it."""

    def add(self, name, body, pivot="0,0"):
        if name in LAIRS:
            body, pivot = LAIRS[name], LAIRS[name + " at"]
        super().add(name, re.sub("#[0-9a-f]{6}", lift, body + EXTRA.get(name, "")), pivot)
