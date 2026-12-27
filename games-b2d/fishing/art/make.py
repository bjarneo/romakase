"""Draw all pictures of Ice Fishing. tools/atlas.py starts this and gives the folder for the SVG files.

kit.py has the tools. fish1.py, fish2.py and fish3.py have the creatures, and the other files have the rest.
data/fish.txt gets the places of the eyes, the fins and the mouths, which src/art.blood reads.
"""
import sys
from pathlib import Path

HERE = Path(__file__).parent
sys.path.insert(0, str(HERE))
sys.dont_write_bytecode = True
import kit

kit.OUT = Path(sys.argv[1])
import fish1
fish1.all_()
for name in ("fish2", "fish3", "things", "lake", "figures", "hut"):
    if (HERE / f"{name}.py").exists():
        __import__(name).all_()
kit.write_facts(HERE.parent / "data/fish.txt")
