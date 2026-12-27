"""All things of all lands, and how they go on the three sheets: the lands 0 to 2 with the marks and the places on data/land.png, 3 to 6 on data/la_land_b.png, 7 to 11 on data/la_land_c.png."""
import re
from pathlib import Path

from kit import Page
from la_land_bits import LIST, MOVES, SORTS, TINTS
import la_land_dark
import la_land_marks
import la_land_places
import la_land_traces
for more in ("keep", "graves_fire", "ice_sand", "night_nest", "glass_city", "coast_sky", "scrap_swamp"):
    __import__(f"la_land_{more}")
la_land_dark.finish()
# One unit is about one pixel at 1280 by 720, and two thirds of a pixel on the handheld.
DENSE = .88
LIGHTS = ("glow", "blink", "flame", "flow")


def is_fire(p, l):
    return p["land"] == 1 and p["only"] == 99 and not l.tint and l.move in LIGHTS


def blue(body):
    """The same fire in blue, for the planet with the cold fire: red and blue change places."""
    return re.sub(r"#(ff)([0-9a-f]{2})([0-9a-f]{2})", r"#\3\2\1", body)


def sheet_of(land):
    return 0 if land < 3 else 1 if land < 7 else 2


def draw(out, sheet):
    for k, p in enumerate(LIST):
        if sheet_of(p["land"]) != sheet:
            continue
        page = Page(out, f"p{k:03}", "-280 -340 560 400", p["scale"] * DENSE)
        for i, l in enumerate(p["layers"]):
            x, y = l.at
            # The numbers are the names on the sheet. What shines has `glow` in its name, so that art/grit.py puts no dirt on it.
            name = f"t{k}.{i}{'glow' if l.move in ('glow', 'blink', 'flame', 'light') else ''}"
            for name, body in ((name, l.body), (f"{name}c", blue(l.body) if is_fire(p, l) else None)):
                if body:
                    page.add(name, f'<g transform="translate({x},{y})">{body}</g>' if (x or y) else body, f"{x},{y}")
        page.save()
    if sheet == 0:
        la_land_marks.make(out)
        la_land_traces.make(out)
        la_land_places.make(out)


def table():
    layers, props = [], []
    for p in LIST:
        first = len(layers)
        for l in p["layers"]:
            x, y = l.at
            layers.append(f"    LaLayer {{ tint: {TINTS.index(l.tint)}, moves: {MOVES.index(l.move)}, x: {x:.1f}, y: {y:.1f}, cold: {str(is_fire(p, l)).lower()} }}")
        props.append(f"    LaProp {{ land: {p['land']}, sort: {SORTS.index(p['sort'])}, only: {p['only']}, many: {p['many']}, from: {first}, layers: {len(p['layers'])}, r: {p['r']:.1f}, wide: {p['wide']:.1f}, sway: {p['sway']:.3f}, text: {str(any('class="text"' in l.body for l in p['layers'])).lower()} }}")
    text = f"""/// The table of all that stands on the planets. art/sheet_land.py writes this file: do not change it by hand.
namespace game

/// `sort`: 0 a landmark, 1 large, 2 middle, 3 small, 4 on the edge of the stones, 5 in the deep. `only` is the one planet that has it, or 99. `text`: there are letters on it, so it is never turned around.
@derive(Copy)
struct LaProp {{ land: u32, sort: u32, only: u32, many: u32, from: u64, layers: u64, r: f32, wide: f32, sway: f32, text: bool }}
/// `cold`: there is a second picture in blue. `tint`: {', '.join(f'{i} {t or "none"}' for i, t in enumerate(TINTS))}. `moves`: {', '.join(f'{i} {t or "none"}' for i, t in enumerate(MOVES))}.
@derive(Copy)
struct LaLayer {{ tint: u32, moves: u32, x: f32, y: f32, cold: bool }}
const LA_PROPS: u64 = {len(LIST)}
const LA_PROP_NAME: [str; {len(LIST)}] = [
""" + "\n".join(f'    "{p["name"]}"' for p in LIST) + f"\n]\nconst LA_PROP: [LaProp; {len(LIST)}] = [\n" + "\n".join(props) + f"\n]\nconst LA_LAYER: [LaLayer; {len(layers)}] = [\n" + "\n".join(layers) + "\n]\n" + la_land_marks.table() + la_land_traces.table()
    f = Path(__file__).parent.parent / "src/land_table.blood"
    if not f.exists() or f.read_text() != text:
        f.write_text(text)
    print(len(LIST), "things,", len(layers), "layers")
