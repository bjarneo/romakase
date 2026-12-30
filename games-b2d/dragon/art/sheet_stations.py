"""The sheet stations."""
import sys
from pathlib import Path

sys.dont_write_bytecode = True
import stations  # noqa: E402

for sheet in stations.sheets():
    sheet.save(Path(sys.argv[1]))
