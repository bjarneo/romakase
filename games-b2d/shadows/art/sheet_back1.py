import sys
from pathlib import Path

from back import sheets

for s in sheets()[0:2]:
    s.save(Path(sys.argv[1]))
