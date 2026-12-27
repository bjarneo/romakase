"""The ship from the side, and the halls of the stations. It also writes the numbers of the parts to src/hall_parts.blood."""
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import inside_halls
import inside_side
import inside_table

out = Path(sys.argv[1])
for m in (inside_side, inside_halls, inside_table):
    m.make(out)
names = [n for f in sorted(out.glob("*.svg")) for n in re.findall(r'<g id="([A-Za-z0-9_]+)" data-pivot', f.read_text())]
text = "/// The parts of the sheet `in_inside_halls`. art/sheet_in_inside_halls.py writes this file.\nnamespace game\n\n"
text += f"const HA_PARTS: u64 = {len(names)}\nconst HA_NAMES: [str; {len(names)}] = [\n" + "".join(f'    "{n}"\n' for n in names) + "]\n"
text += "".join(f"const Z_{n.upper()}: u64 = {i}\n" for i, n in enumerate(names))
for kind, count in (("sr", 26), ("st", 26)):
    text += f"const IN_{kind.upper()}: [u64; {count}] = [" + ", ".join(str(names.index(f"{kind}{i}")) if f"{kind}{i}" in names else "999" for i in range(count)) + "]\n"
(Path(__file__).parent.parent / "src/hall_parts.blood").write_text(text)
