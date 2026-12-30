"""The sheet of the castle on the clouds."""
import sys
from pathlib import Path

sys.dont_write_bytecode = True
import cloud  # noqa: E402

for sheet in cloud.sheets():
    sheet.save(Path(sys.argv[1]))
