"""The sheet for the guests, and for the three giants of the feasts."""
import sys
from pathlib import Path

sys.dont_write_bytecode = True
import guests  # noqa: E402

out = Path(sys.argv[1])
mods = [guests]
if (Path(__file__).parent / "giants.py").exists():
    import giants  # noqa: E402
    mods.append(giants)
for module in mods:
    for sheet in module.sheets():
        sheet.save(out)
