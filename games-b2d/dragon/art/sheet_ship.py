"""The sheet of the ship."""
import sys
from pathlib import Path

sys.dont_write_bytecode = True
import ship  # noqa: E402

for sheet in ship.sheets():
    sheet.save(Path(sys.argv[1]))
