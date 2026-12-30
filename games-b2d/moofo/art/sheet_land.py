"""The sheet with the farms. tools/atlas.py starts this and gives the folder for the SVG files."""
import sys
from pathlib import Path

sys.dont_write_bytecode = True
import land  # noqa: E402

out = Path(sys.argv[1])
for sheet in land.sheets():
    sheet.save(out)
