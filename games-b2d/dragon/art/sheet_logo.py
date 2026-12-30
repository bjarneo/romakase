"""The sheet for the logo and the menus."""
import sys
from pathlib import Path

sys.dont_write_bytecode = True
import logo  # noqa: E402

for sheet in logo.sheets():
    sheet.save(Path(sys.argv[1]))
