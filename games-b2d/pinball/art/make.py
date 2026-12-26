"""Draw Midnight Pinball. tools/atlas.py starts this and gives the folder for the SVG files of the sheet.

The floors of the tables and the pictures behind them are large, so they are files of their own in data/. This script
also writes data/table0.txt to table2.txt, which the physics reads. With a name as its second value, it makes only that one.
"""
import os
import sys
from pathlib import Path

HERE = Path(__file__).parent
DATA = HERE.parent / "data"
OUT = Path(sys.argv[1])
ONLY = sys.argv[2:] or ["floor0", "floor1", "floor2", "back0", "back1", "back2"]
# The fonts of the game, without the fonts of the system.
(OUT / "fonts.conf").write_text(f"<fontconfig><dir>{DATA}</dir><cachedir>{OUT}/cache</cachedir></fontconfig>")
os.environ["FONTCONFIG_FILE"] = str(OUT / "fonts.conf")
sys.path.insert(0, str(HERE))
import importlib  # noqa: E402

import geo  # noqa: E402
import kit  # noqa: E402

for i, t in enumerate(geo.TABLES):
    (DATA / f"table{i}.txt").write_text(t.text())
for name in ONLY:
    try:
        m = importlib.import_module(name)
    except ModuleNotFoundError:
        continue
    if name.startswith("floor"):
        defs, body = m.floor(geo.TABLES[int(name[-1])])
        # Nothing is drawn outside the round frame.
        edge = '<clipPath id="cabinet_edge"><path d="M0,960 V166 A166,166 0 0 1 166,0 H394 A166,166 0 0 1 560,166 V960 Z"/></clipPath>'
        svg = (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 560 960"><defs>{defs}{edge}</defs><g clip-path="url(#cabinet_edge)"><rect width="560" height="960" fill="{m.CABINET if hasattr(m, "CABINET") else "#120a1c"}"/>'
               f'<g clip-path="url(#pf)">{body}</g></g></svg>')
        kit.render(svg, 840, 1440).save(DATA / f"{name}.webp", quality=88, method=6)
    else:
        defs, body = m.back()
        kit.render(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1280 720"><defs>{defs}</defs>{body}</svg>', 1280, 720).convert("RGB").save(DATA / f"{name}.webp", quality=86, method=6)
if (HERE / "parts.py").exists() and len(sys.argv) < 3:
    importlib.import_module("parts").write(OUT)
