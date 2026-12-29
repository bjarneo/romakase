"""The cloths of the ground: data/cloth_1a.png to cloth_4b.png, and data/shelf.png with the cloth of the thin lands.

One stitch is 20 by 16 pixels, which is 16 by 12.8 units. A cloth is 32 stitches wide and 40 rows high.
Rows 0 to 21 are near the surface. Rows 22 to 39 repeat in the depth.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).parent))
from knit import cloth

CW, CH = 20, 16


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))


def rows(text):
    """Each line is a row of the chart. Short rows repeat to 32 stitches."""
    out = []
    for r in text.split():
        assert 32 % len(r) == 0, r
        out.append(r * (32 // len(r)))
    return out


CLOTHS = {
    # ---------------------------------------------------------------- 1: the meadow
    "1a": (dict(g="#7fb648", d="#69a03c", l="#97c95a", c="#fff0d2", r="#ea6248", y="#f8c848"), """
l g g g
cccccccc
cgcccccg
rrcrrrcr
rcrcrcrc
crrrcrrr
rcrcrcrc
rrcrrrcr
cccccccc
g g
gygggygg
yyygyyyg
gygggygg
g g d g
gdgdgdgd
d g g
""", """
gggggggg
gggdgggg
ggdddggg
gggdgggg
gggggggg
g
ggggggggggggdggg
ggggggggggglllgg
ggggggggggggdggg
g
dgggdggg
gdgdgdgd
ggdgggdg
g
g
gggggggd
ggggggdg
g
"""),
    "1b": (dict(g="#8fbc4e", d="#76a63e", l="#a8d062", c="#fff4da", r="#5aa6d8", y="#f8c848"), """
l g g
gggggggg
gggcgggg
ggcgcggg
gcgygcgg
ggcgcggg
gggcgggg
gggdgggg
ggddddgg
g d
r
crrrcrrr
ccrcccrc
crrrcrrr
r
d g g g
""", """
gggggggg
ggggdggg
gggggggg
g
ggggggggggggdddg
ggggggggggggdldg
ggggggggggggdddg
g
g
dgggdggg
gdgdgdgd
ggdgggdg
g
g
g
ggdggggg
g
g
"""),
    # ---------------------------------------------------------------- 2: the jumper mountains
    "2a": (dict(g="#e08296", d="#c86a82", l="#f2a0ae", c="#fff6f0", t="#3fa39a", y="#f4bc48"), """
c l g
t
ttttcttt
tcttcttc
ttctctct
cccctccc
ttctctct
tcttcttc
ttttcttt
t
c
g
yggggggg
gyggggyg
ggyggygg
gggyyggg
g g g
""", """
gggggggg
ggggdggg
gggdddgg
ggggdggg
g
g
dgdgdgdg
gdgdgdgd
g
g
gggglggg
ggglllgg
gggglggg
g
g
dddddddd
g
g
"""),
    "2b": (dict(g="#9a86c8", d="#8270b0", l="#b4a2dc", c="#fff6f0", t="#f0b23e", y="#58b6ac"), """
c l g
g
tggggggt
ttggggtt
gttggttg
ggttttgg
cggttggc
ccggggcc
gccggccg
ggccccgg
gggccggg
g
y
yyyyyyyy
ycyyycyy
y
g g g
""", """
gggggggg
dggggggg
gdggggdg
ggdggdgg
gggddggg
g
g
g
ggggllgg
gggllllg
ggggllgg
g
g
dgdgdgdg
g
g
g
g
"""),
    # ---------------------------------------------------------------- 3: the islands in the sea
    "3a": (dict(g="#f0c878", d="#dcae5c", l="#fbdc98", c="#fff8e8", r="#f07a62", b="#3aa6b8"), """
c l g g
rggggggr
rrggggrr
grrggrrg
ggrrrrgg
gggrrggg
g
bbbbbbbb
bbbcbbbb
bcccccbc
ccccccbb
bcccccbc
bbbcbbbb
b
g g g
""", """
gggggggg
ggdggggg
g
gggggdgg
g
dgggdggg
gdgdgdgd
ggdgggdg
g
g
gggggglg
ggggglll
gggggglg
g
g
gdgggggg
g
g
"""),
    "3b": (dict(g="#f4a48a", d="#e08870", l="#ffc0a8", c="#fff8e8", r="#e25a78", b="#fbd070"), """
c l g
g
bggbbggb
gbbggbbg
g
ccccrccc
cccrrrcc
crrrrrrr
cccrrrcc
ccccrccc
c
g
bggbbggb
gbbggbbg
g g g
""", """
gggggggg
gggddggg
ggdggdgg
gggddggg
g
g
dggggggd
gd
g
g
gggglggg
gggllggg
ggggllgg
g
g
dgggdggg
g
g
"""),
    # ---------------------------------------------------------------- 4: the night
    "4a": (dict(g="#6a4a94", d="#573c80", l="#8462ae", c="#dfe6ff", y="#ffd45c", b="#3e2f6c"), """
c l g g
b
bbbbcbbbbbbbbbbb
bbbcccbbbbbbybbb
bcccccccbbbbbbbb
bbcccccbbbybbbyb
bbcccccbbbbbbbbb
bccbbbccbbbbybbb
b
c
g g
cgggcggg
gcgcgcgc
ggcgggcg
g g
""", """
gggggggg
gggggdgg
g
gdgggggg
g
g
ggggggglgggggggg
gggggglllggggggg
ggggggglgggggggg
g
dgggdggg
gdgdgdgd
ggdgggdg
g
g
ggggggggggggglgg
g
g
"""),
    "4b": (dict(g="#3f5fa0", d="#33508c", l="#5678b8", c="#dfe6ff", y="#ffd45c", b="#2b3f74"), """
c l g
g
bbbbbbbbbbbbbbbb
bbbbyyybbbbbbbbb
bbyyybbbbbbbcbbb
bbyybbbbbbbcccbb
bbyybbbbbbbbcbbb
bbyyybbbbbbbbbbb
bbbbyyybbbbcbbbb
b
g
lgggglgg
gl
gggggggg
g g g
""", """
gggggggg
dggggggg
gdggggdg
ggdggdgg
gggddggg
g
g
g
gggggggglggggggg
g
g
dgdgdgdg
g
g
g
gggglggg
g
g
"""),
}

SHELVES = [("#d8935a", "#f4c890", "#b87242"), ("#3fa39a", "#fff6f0", "#2f8a84"), ("#e25a50", "#fff8e8", "#c4423e"), ("#8a78d0", "#ffd45c", "#6e5cb8")]


def fit(r, n):
    """A list of rows with exactly n rows. Too few rows get the last one again. Only rows of one colour may fall away."""
    assert all(len(set(x)) <= 2 for x in r[n:]), f"{len(r)} rows, only {n} fit"
    return r[:n] + [r[-1]] * (n - len(r))


def save(im, path):
    """256 colours without dots of other colours: small files, and the wool stays clean."""
    im.convert("RGB").quantize(256, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).save(path, optimize=True)
    print(f"{path.name}: {im.width} by {im.height}, {path.stat().st_size // 1024} KB")


def main(out):
    for name, (pal, top, deep) in CLOTHS.items():
        chart = fit(rows(top), 22) + fit(rows(deep), 18)
        a = np.array([[rgb(pal[c]) for c in r] for r in chart], float)
        dark = np.ones(40 * CH)
        save(cloth(a, CW, CH, dark), out / f"cloth_{name}.png")
    shelf = []
    for a, b, c in SHELVES:
        shelf += [[a] * 32, ([b, a] * 16), [c] * 32]
    save(cloth(np.array([[rgb(h) for h in r] for r in shelf], float), CW, CH), out / "shelf.png")
    # One light stitch pattern for the sky. The game gives it its colours.
    save(cloth(np.full((8, 16, 3), 255.0), 32, 26), out / "sky.png")


if __name__ == "__main__":
    main(Path(__file__).parent.parent / "data")
