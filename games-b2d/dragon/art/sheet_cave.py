"""The sheet of the cave."""
import sys
from pathlib import Path

sys.dont_write_bytecode = True
import cave  # noqa: E402

for sheet in cave.sheets():
    sheet.save(Path(sys.argv[1]))
