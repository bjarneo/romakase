"""All animals, on one sheet, and data/rigs.txt with the places of their parts."""
import importlib
import sys
from pathlib import Path

sys.dont_write_bytecode = True
here = Path(__file__).parent
sys.path.insert(0, str(here))
import kit  # noqa: E402

out = Path(sys.argv[1])
for name in ("folk1", "folk2", "folk3", "folk4", "faces"):
    if (here / f"{name}.py").exists():
        for sheet in importlib.import_module(name).sheets():
            sheet.save(out)
(here.parent / "data/rigs.txt").write_text("\n".join(kit.RIGS) + "\n")
