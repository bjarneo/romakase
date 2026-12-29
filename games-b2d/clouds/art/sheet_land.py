"""All trees, houses and things of the lands, on one sheet."""
import importlib
import sys
from pathlib import Path

sys.dont_write_bytecode = True
here = Path(__file__).parent
sys.path.insert(0, str(here))
for name in ("land1", "land2"):
    if (here / f"{name}.py").exists():
        for sheet in importlib.import_module(name).sheets():
            sheet.save(Path(sys.argv[1]))
