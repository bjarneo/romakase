import sys
from pathlib import Path

from back import sheets

for s in sheets()[2:4]:
    s.save(Path(sys.argv[1]))
