"""The people, the travellers and the pets. It also writes the numbers of the parts to src/people_parts.blood."""
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import people_bodies
import people_heads

out = Path(sys.argv[1])
for m in (people_heads, people_bodies):
    m.make(out)
names = [n for f in sorted(out.glob("*.svg")) for n in re.findall(r'<g id="([A-Za-z0-9_]+)" data-pivot', f.read_text())]
text = "/// The parts of the sheet `in_people`. art/sheet_in_people.py writes this file.\nnamespace game\n\n"
text += f"const PE_PARTS: u64 = {len(names)}\nconst PE_NAMES: [str; {len(names)}] = [\n" + "".join(f'    "{n}"\n' for n in names) + "]\n"
text += "".join(f"const Y_{n.upper()}: u64 = {i}\n" for i, n in enumerate(names))
(Path(__file__).parent.parent / "src/people_parts.blood").write_text(text)
