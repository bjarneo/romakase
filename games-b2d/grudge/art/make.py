"""Draw everything of Grudge Monsters. tools/atlas.py starts this and gives the folder for the SVG files.

The figures and the things become data/art.png. world.py writes the maps, the materials and the pictures behind the
maps, but only after a change of its files.
"""
import hashlib
import sys
from pathlib import Path

here = Path(__file__).parent
sys.path.insert(0, str(here))
import figures
import things

figures.draw()
things.draw()

if __name__ == "__main__":
    import world
    for what, files in {"maps": ["maps.py"], "tiles": ["ground.py"], "backs": ["backs.py"]}.items():
        mark = hashlib.sha1(b"".join((here / f).read_bytes() for f in [*files, "world.py"])).hexdigest()
        note = here.parent.parent.parent / f"work/b2d/{here.parent.name}/{what}.done"
        if not note.exists() or note.read_text() != mark:
            world.main([what])
            note.parent.mkdir(parents=True, exist_ok=True)
            note.write_text(mark)
            import thumbs
            thumbs.main()
