"""The sheet for the game itself: dragons and food."""
import sys
from pathlib import Path

sys.dont_write_bytecode = True
import dragon  # noqa: E402

out = Path(sys.argv[1])
mods = [dragon]
for name in ("food",):
    if (Path(__file__).parent / f"{name}.py").exists():
        mods.append(__import__(name))
for module in mods:
    for sheet in module.sheets():
        sheet.save(out)
