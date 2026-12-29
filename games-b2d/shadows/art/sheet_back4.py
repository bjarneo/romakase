import sys
from pathlib import Path

from back import sheets

for s in sheets()[6:8]:
    s.save(Path(sys.argv[1]))
