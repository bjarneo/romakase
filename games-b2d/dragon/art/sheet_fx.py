"""The sheet fx."""
import sys
from pathlib import Path

sys.dont_write_bytecode = True
import fx  # noqa: E402

for sheet in fx.sheets():
    sheet.save(Path(sys.argv[1]))
