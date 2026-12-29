"""The logo: letters of cut paper on strings, and small pictures for the menus."""
import sys
from pathlib import Path

sys.dont_write_bytecode = True
from letters import Font  # noqa: E402
from pen import INK, Sheet, dot, line, oval, path, star  # noqa: E402

f = Font(Path(__file__).parent.parent / "data/font.ttf")
s = Sheet("logo", (-120, -150, 240, 210), 0.68)


def letter(name, ch, size, base, shade, hi):
    """One letter with a pale rim. Its pivot is the middle of its foot."""
    d, w = f.path(ch, size)
    s.n += 1
    c = f"logo{s.n}"
    s.defs.append(f'<clipPath id="{c}"><path d="{d}"/></clipPath>')
    body = f'<g transform="translate({-w / 2:.1f} 0)">' + path(d, INK, INK, 21, 'opacity=".92"') + path(d, "#fffaf0", "#fffaf0", 13)
    body += f'<g clip-path="url(#{c})">{path(d, shade)}<g transform="translate(-4 -7)">{path(d, base)}</g>{path(d, "none", hi, 5)}<g transform="translate(5 6)">{path(d, base)}</g><rect x="-10" y="{-size * .24:.0f}" width="{w + 20:.0f}" height="{size}" fill="{shade}" opacity=".55"/></g></g>'
    s.part(name, body, (0, 0))
    s.part("w" + name, f'<rect x="0" y="0" width="{w:.1f}" height="4" fill="#fff"/>')


for i, ch in enumerate("Shadow"):
    letter(f"a{i}", ch, 146, "#33408e", "#1c2456", "#6a7ad8")
for i, ch in enumerate("Theatre"):
    letter(f"b{i}", ch, 116, "#ffc83b", "#ef8a24", "#fff2b0")
# A paper card with a fold for each place of the programme, and the marks on it.
s.part("tick", s.toon("M-22,0 L-8,14 L22,-18 L14,-26 L-8,-2 L-15,-9 Z", "#7ed36a", "", 5), (0, 0))
s.part("play", s.toon("M-14,-20 L22,0 L-14,20 Z", "#fff6e0", "", 5), (0, 0))
s.part("two", s.toon(oval(-13, -12, 11) + "M-32,24 C-32,-2 6,-2 6,24 Z", "#ff5f5a", "", 4.5) + s.toon(oval(15, -12, 11) + "M-4,24 C-4,-2 34,-2 34,24 Z", "#3f86f0", "", 4.5), (0, 0))
s.save(Path(sys.argv[1]))
