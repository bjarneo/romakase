"""Draw the parts of Firefly Jar. tools/atlas.py starts this and gives the folder for the SVG files."""
import importlib
import sys
from pathlib import Path

sys.dont_write_bytecode = True
here = Path(__file__).parent
out = Path(sys.argv[1])
for name in ("kids", "pets", "animals", "lamps", "giants", "plants", "toys", "bits"):
    if (here / f"{name}.py").exists():
        for sheet in importlib.import_module(name).sheets():
            sheet.save(out)
