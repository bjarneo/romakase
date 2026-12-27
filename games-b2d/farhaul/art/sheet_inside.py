"""The pictures of the inside of the ship. It also writes the numbers of the parts to src/inside_parts.blood."""
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import inside_lairs  # noqa: F401  it fills the tables of inside_grim first
import inside_rooms
import inside_rooms2
import inside_rooms3
import inside_shell

out = Path(sys.argv[1])
for m in (inside_shell, inside_rooms, inside_rooms2, inside_rooms3):
    m.make(out)
names = [n for f in sorted(out.glob("*.svg")) for n in re.findall(r'<g id="([A-Za-z0-9_]+)" data-pivot', f.read_text())]
text = "/// The parts of the sheet `inside`. art/sheet_inside.py writes this file.\nnamespace game\n\n"
text += f"const IN_PARTS: u64 = {len(names)}\nconst IN_NAMES: [str; {len(names)}] = [\n" + "".join(f'    "{n}"\n' for n in names) + "]\n"
text += "".join(f"const X_{n.upper()}: u64 = {i}\n" for i, n in enumerate(names))
(Path(__file__).parent.parent / "src/inside_parts.blood").write_text(text)
