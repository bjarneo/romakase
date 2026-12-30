"""Draw all toys, and put them on three sheets: data/ships, data/boss and data/land.

Run it with the Python of the cache, from any folder:

    ~/.cache/romakase-b2d/venv/bin/python art/make_toys.py [ships] [boss] [land]

It takes about seven minutes. The menus and the logo come from `sheet_ui.py`, with `tools/build.sh ducks art ui`, and the
water comes from `make_water.py`.
"""
import sys

sys.dont_write_bytecode = True
from concurrent.futures import ProcessPoolExecutor
from functools import lru_cache
from pathlib import Path

import numpy as np

import bosses
import props
import toys
from toon import Look, compose, layer, march, pack, paint, small

DATA = Path(__file__).resolve().parent.parent / "data"
VIEWS = 13
SHIP = ((-96, -132, 192, 190), 1.28)


def yaw(k):
    """View 0 looks away from us, and the last one looks at us."""
    return np.radians(-90 + 15 * k)


def cached(look, a, groups, colors):
    o = march(look, a, groups)
    if colors is not None:
        o["cache"] = paint(o, colors)
    return o


def duck_view(k):
    """All that a duck needs in one direction: its skins, the open beak, the hats and the sails."""
    look, a = Look(*SHIP), yaw(k)
    out = []
    body, shut, wide = march(look, a, toys.duck()), march(look, a, toys.beak(0)), march(look, a, toys.beak(1))
    bases = {}
    for n in toys.SKIN_NAMES:
        bases[n] = compose(look, [body, shut], toys.SKINS[n])
        out.append((f"{n}_{k}", bases[n]))
    for n, name in (("yellow", "open"), ("gunner", "wide")):
        out.append((f"{name}_{k}", layer(compose(look, [body, wide], toys.SKINS[n]), bases[n])))
    b = bases["yellow"]
    for i, f in enumerate(toys.HATS):
        out.append((f"hat{i}_{k}", layer(compose(look, [body, shut, march(look, a, f())], toys.SKINS["yellow"]), b)))
    for i in range(8):
        out.append((f"sail{i}_{k}", layer(compose(look, [body, shut, march(look, a, toys.sail(i))], toys.SKINS["yellow"]), b)))
    out.append((f"shield_{k}", layer(compose(look, [body, shut, march(look, a, toys.shield())], toys.SKINS["yellow"]), b)))
    return [(n, small(look, f), -look.box[0] * look.px, -look.box[1] * look.px, look.px) for n, f in out]


def one(job):
    """One toy in one direction."""
    kind, name, k = job
    colors = toys.SKINS["yellow"]
    if kind == "ship":
        look, a, groups = Look(*SHIP), yaw(k), getattr(toys, name)()
        if name == "squid":
            a = np.radians(15 * k)
    elif kind == "boss":
        f, box, px = BOSSES[name]
        look, a, groups = Look(box, px), (yaw(k) if name != "claw0" and name != "claw1" else np.radians(15 * k)), f()
    elif kind == "hero":
        look, a = Look((-100, -150, 200, 215), 3.0, 2), np.radians(k)
        groups = toys.duck()
        skin, hat, sail = {"hero0": ("yellow", 0, 1), "hero1": ("pink", 1, 0)}[name]
        o = [march(look, a, g) for g in (groups, toys.beak(0.55), toys.HATS[hat](), toys.sail(sail))]
        return [(name, small(look, compose(look, o, toys.SKINS[skin])), 300, 450, 3.0)]
    else:
        f, box = props.PROPS[name]
        look, a, groups = Look(box, 1.5), 0.0, f()
        return [(name, small(look, compose(look, [march(look, a, groups)], colors)), -box[0] * 1.5, -box[1] * 1.5, 1.5)]
    im = small(look, compose(look, [march(look, a, groups)], colors))
    return [(f"{name}_{k}", im, -look.box[0] * look.px, -look.box[1] * look.px, look.px)]


WIDE = (-215, -205, 430, 330)
BOSSES = {
    "crab": (bosses.crab, (-165, -150, 330, 260), 1.05),
    "claw0": (lambda: bosses.crab_claw(0.12), (-120, -110, 240, 220), 1.05), "claw1": (lambda: bosses.crab_claw(0.8), (-120, -110, 240, 220), 1.05),
    "bristle": (bosses.brush_ship, WIDE, 1.0), "hippo0": (lambda: bosses.hippo(0), WIDE, 1.0), "hippo1": (lambda: bosses.hippo(1), WIDE, 1.0),
    "shark0": (lambda: bosses.shark(0), WIDE, 1.0), "shark1": (lambda: bosses.shark(1), WIDE, 1.0),
}
for _q in range(4):
    BOSSES[f"key{_q}"] = ((lambda q=_q: bosses.crab_key()(np.pi * q / 4)), (-110, -130, 220, 220), 1.05)


def main():
    want = sys.argv[1:] or ["ships", "boss", "land"]
    with ProcessPoolExecutor(6) as pool:
        if "ships" in want:
            parts = [p for l in pool.map(duck_view, range(VIEWS)) for p in l]
            jobs = [("ship", n, k) for n in ("fish", "sub", "frog", "swan", "boat", "chick") for k in range(VIEWS)] + [("ship", "squid", k) for k in range(3)] + [("ship", "buoy", 0)]
            parts += [p for l in pool.map(one, jobs) for p in l]
            pack(parts, 3072, DATA, "ships", 4)
        if "boss" in want:
            jobs = [("boss", n, k) for n in BOSSES for k in range(24 if n.startswith("claw") else VIEWS) if k > 3 or n not in ("hippo1", "shark1")]
            pack([p for l in pool.map(one, jobs) for p in l], 3072, DATA, "boss", 4)
        if "land" in want:
            pack([p for l in pool.map(one, [("prop", n, 0) for n in props.PROPS] + [("hero", "hero0", 52), ("hero", "hero1", 128)]) for p in l], 1536, DATA, "land", 4)


if __name__ == "__main__":
    main()
