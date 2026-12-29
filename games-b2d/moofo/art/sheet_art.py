"""The sheet with everything that moves. tools/atlas.py starts this and gives the folder for the SVG files."""
import sys
from pathlib import Path

sys.dont_write_bytecode = True
import beasts  # noqa: E402
import logo  # noqa: E402
import ships  # noqa: E402
import things  # noqa: E402

out = Path(sys.argv[1])
for module in (beasts, logo, ships, things):
    for sheet in module.sheets():
        sheet.save(out)
