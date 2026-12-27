"""The monsters: writes one SVG file for each, and data/fo_rig.txt with the joints. The guardians are in sheet_fo_boss.py."""
import sys
from pathlib import Path

import foe_kit
import foe_shared

foe_shared.shared()
boss = __name__ == "boss"
look = len(sys.argv) > 1 and sys.argv[1] == "look"
names = ["foe_moss", "foe_fire", "foe_ice", "foe_sand", "foe_gloam", "foe_hive", "foe_glass", "foe_city", "foe_reef", "foe_sky", "foe_scrap", "foe_bog"]
if boss or look:
    names = (names if look else []) + ["boss_one", "boss_two"]
for name in names:
    if (Path(__file__).parent / f"{name}.py").exists():
        __import__(name).draw()

if look:
    # look OUT.png KIND ...: the monsters side by side, to check the drawing. A name after them takes only one file.
    import subprocess
    kinds = [int(k) for k in sys.argv[3:]]
    s = 1.0 if max(kinds) >= 48 else 2.0
    w, h = (520, 520) if max(kinds) >= 48 else (460, 440)
    row = 4
    body = ""
    for i, k in enumerate(kinds):
        f = next(q for q in foe_kit.FOES if q.kind == k)
        body += foe_kit.preview(f, w * (i % row) + w / 2, h * (i // row) + h - 60, s) + f'<text x="{w * (i % row) + 10}" y="{h * (i // row) + 26}" font-size="22" fill="#fff">{k} {f.name}</text>'
        body += foe_kit.preview(f, w * (i % row) + 40, h * (i // row) + h - 8, 0.34)
    n = (len(kinds) + row - 1) // row
    svg = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w * min(row, len(kinds))} {h * n}"><rect width="100%" height="100%" fill="#5d7f78"/>{body}</svg>'
    subprocess.run(["rsvg-convert", "-o", sys.argv[2]], input=svg.encode(), check=True)
elif boss:
    foe_kit.save(sys.argv[1], Path(__file__).parent.parent / "data/fo_rig2.txt", 48, 60)
else:
    foe_kit.save(sys.argv[1], Path(__file__).parent.parent / "data/fo_rig.txt")
