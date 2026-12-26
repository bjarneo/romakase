"""Draw the parts of Goat Football. tools/atlas.py starts this and gives the folder for the SVG files."""
import sys
from pathlib import Path

sys.dont_write_bytecode = True
import animals  # noqa: E402
import goats  # noqa: E402
import places  # noqa: E402
import things  # noqa: E402

out = Path(sys.argv[1])
for module in (goats, animals, places, things):
    for sheet in module.sheets():
        sheet.save(out)
