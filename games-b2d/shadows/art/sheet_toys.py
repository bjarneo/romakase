"""The toys in full colour, one pixel for one unit of their shadow."""
import sys
from pathlib import Path

from pen import Sheet
from toys import TOYS

out = Path(sys.argv[1])
for t in TOYS:
    s = Sheet(f"toy_{t.name}", (-280, -240, 560, 480), 0.42)
    s.part(t.name, t.art(s), t.pivot)
    s.save(out)
