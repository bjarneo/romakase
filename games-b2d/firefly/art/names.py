"""Write src/parts.blood: a number for each picture in data/art.txt. Start it after tools/build.sh firefly art."""
from pathlib import Path

here = Path(__file__).resolve().parent.parent
names = sorted(line.split()[0] for line in (here / "data/art.txt").read_text().splitlines()[1:])
out = ["/// The numbers of all pictures. art/names.py writes this file from data/art.txt.", "namespace game", "", f"const PARTS: [str; {len(names)}] = ["]
for i in range(0, len(names), 10):
    out.append("    " + ", ".join(f'"{n}"' for n in names[i:i + 10]))
out.append("]")
out += [f"const P_{n.upper()}: u64 = {i}" for i, n in enumerate(names)]
(here / "src/parts.blood").write_text("\n".join(out) + "\n")
