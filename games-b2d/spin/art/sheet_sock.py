"""The socks. Each one is a straight strip from its cuff to its toe: the game bends it. Then the parts of their faces."""
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).parent))
from pen import INK, Sheet, at, box, dot, heart, line, path, shade, star  # noqa: E402

OUT = Path(sys.argv[1])
# The strip is 60 wide and 132 long. The back of the leg and the sole are on the left.
BODY = ("M7,8 Q7,3 12,3 L48,3 Q53,3 53,8 L52,24 Q51,29 50.5,36 L50,60 Q50,72 51,82 L51,104 Q50,128 30,129 "
        "Q9,128 9,104 L9,90 Q5,82 6,72 Q7,64 9.5,58 L9.5,36 Q9,29 8,24 Z")
HEEL = "M0,54 L10,56 Q28,62 27,75 Q26,88 8,93 L0,93Z"
TOE = "M0,106 Q30,97 60,106 L60,134 L0,134Z"


def rows(color, ys, h, wave=0.0):
    out = ""
    for y in ys:
        if wave:
            out += path("M0,%g" % y + "".join(f" L{x},{y + (wave if i % 2 else 0):g}" for i, x in enumerate(range(6, 67, 6), 1)) +
                        f" L66,{y + h}" + "".join(f" L{x},{y + h + (wave if i % 2 else 0):g}" for i, x in reversed(list(enumerate(range(6, 61, 6), 1)))) + f" L0,{y + h}Z", color)
        else:
            out += box(0, y, 60, h, color)
    return out


def spots(color, r, dx=15, dy=15, from_y=36):
    return "".join(dot(7 + (j % 2) * dx / 2 + i * dx, from_y + j * dy, r, fill=color) for j in range(10) for i in range(5))


def grid(draw, dx, dy, from_y=40):
    return "".join(draw(6 + (j % 2) * dx / 2 + i * dx, from_y + j * dy) for j in range(8) for i in range(5))


def plaid(a, b):
    return rows(a, [36, 62, 88], 10) + box(16, 0, 9, 180, a, more='opacity=".75"') + box(38, 0, 9, 180, a, more='opacity=".75"') + rows(b, [40, 66, 92], 2.5) + box(19.5, 0, 2.5, 180, b) + box(41, 0, 2.5, 180, b)


def argyle(a, b):
    out = ""
    for j in range(4):
        y = 46 + j * 30
        out += path(f"M30,{y - 16} L44,{y} L30,{y + 16} L16,{y}Z", a)
        out += path(f"M2,{y - 1} L16,{y + 15} L2,{y + 31} L-12,{y + 15}Z M58,{y - 1} L72,{y + 15} L58,{y + 31} L44,{y + 15}Z", a, more='opacity=".6"')
    for j in range(-2, 8):
        y = 48 + j * 30
        out += line(f"M-4,{y - 30} L64,{y + 48} M64,{y - 30} L-4,{y + 48}", b, 1.8, 'stroke-dasharray="4 3.4"')
    return out


def bolt(x, y, c, k=1.0):
    return at(x, y, path("M2,-9 L-5,2 L0,2 L-3,10 L6,-2 L1,-2 L4,-9Z", c), 0, k)


def moon(x, y, c):
    return path(f"M{x + 3},{y - 6.5} A7.4,7.4 0 1 0 {x + 3},{y + 6.5} A6.7,6.7 0 1 1 {x + 3},{y - 6.5}Z", c)


def leaf(x, y, c):
    return "".join(at(x, y, dot(0, -4, 3.2, 4, c), a) for a in (0, 90, 180, 270))


# name: base, heel and toe, cuff, second colour of the cuff, pattern
SOCKS = [
    ("solo", "#ff5338", "#25c3b4", "#fff4dc", "#25c3b4", rows("#fff4dc", [35, 54, 92], 9)),
    ("dot", "#ffd43b", "#ff6fa5", "#ff6fa5", "#ffffff", spots("#ff6fa5", 4.6, 16, 14)),
    ("stripy", "#3fa9f5", "#ffd43b", "#ffffff", "#3fa9f5", rows("#ffffff", range(33, 130, 14), 6.5)),
    ("clover", "#6ccf4a", "#2f8f3f", "#fff4dc", "#2f8f3f", grid(lambda x, y: leaf(x, y, "#2f8f3f"), 21, 17)),
    ("berry", "#ff8fc0", "#e0427f", "#8fdc4a", "#4f9f2f", grid(lambda x, y: dot(x, y, 4.4, 5.4, "#e0427f") + path(f"M{x - 4},{y - 4} L{x},{y - 8} L{x + 4},{y - 4}Z", "#3f9a34"), 18, 18)),
    ("sunny", "#ff9d2e", "#fff0b0", "#fff0b0", "#ff9d2e", grid(lambda x, y: star(x, y, 9, "#fff0b0", points=8, inner=.55) + dot(x, y, 3.4, fill="#ff6a2b"), 26, 24, 46)),
    ("navy", "#2f5fd0", "#ffffff", "#ffffff", "#ff4d5e", rows("#ffffff", [32], 4.5) + star(33, 52, 11, "#ff4d5e") + rows("#ffffff", [68, 77, 96], 4.5)),
    ("argyle", "#8f6bff", "#5b3fc4", "#5b3fc4", "#ffd9f2", argyle("#ffb3e1", "#fff4dc")),
    ("plaid", "#e8453c", "#2c3e7a", "#2c3e7a", "#ffe08a", plaid("#2c3e7a", "#ffe08a")),
    ("waffle", "#f6c98a", "#a8653a", "#fff4dc", "#a8653a", "".join(line(f"M0,{y} H60", "#cf955a", 3) for y in range(36, 180, 11)) + "".join(line(f"M{x},30 V180", "#cf955a", 3) for x in range(8, 60, 11))),
    ("mossy", "#8a9b52", "#5b6b2f", "#d9c27a", "#5b6b2f", rows("#d9c27a", [34, 60, 90], 7, 6) + rows("#5b6b2f", [47, 74], 5, 6)),
    ("snow", "#e9f6ff", "#5aa9e6", "#5aa9e6", "#ffffff", grid(lambda x, y: "".join(line(f"M{x - 6},{y} H{x + 6}", "#5aa9e6", 2.2, f'transform="rotate({a} {x} {y})"') for a in (0, 60, 120)), 22, 19)),
    ("pom", "#ff6b6b", "#ffe8c9", "#ffe8c9", "#ff6b6b", rows("#ffe8c9", [32], 11, 5) + spots("#ffe8c9", 3.2, 14, 13, 58)),
    ("luna", "#3c3f8f", "#ffe58a", "#ffe58a", "#3c3f8f", grid(lambda x, y: moon(x, y, "#ffe58a"), 25, 22, 46)),
    ("comet", "#5b2f94", "#4be3e8", "#4be3e8", "#5b2f94", grid(lambda x, y: star(x, y, 6.5, "#ffd43b") + line(f"M{x - 5},{y + 4} L{x - 12},{y + 11}", "#4be3e8", 2.4), 25, 22, 44)),
    ("boo", "#f4f1ff", "#b9a9e8", "#b9a9e8", "#ffffff", grid(lambda x, y: path(f"M{x - 6},{y + 7} V{y - 1} A6,7 0 0 1 {x + 6},{y - 1} V{y + 7} L{x + 3},{y + 4} L{x},{y + 7} L{x - 3},{y + 4}Z", "#8f7ad0") + dot(x - 2, y - 1, 1.2) + dot(x + 2, y - 1, 1.2), 24, 21, 46)),
    ("nox", "#26345e", "#ff7ac8", "#ff7ac8", "#26345e", rows("#ff7ac8", [34, 98], 5) + rows("#4be3e8", [44, 89], 5) + rows("#ffe14a", [54, 80], 5)),
    ("glow", "#1f6f78", "#b6ff5c", "#b6ff5c", "#1f6f78", grid(lambda x, y: dot(x, y, 5.6, fill="none", stroke="#b6ff5c", w=2.6), 19, 17, 44)),
    ("owl", "#a0693f", "#ffcf87", "#ffcf87", "#a0693f", grid(lambda x, y: path(f"M{x - 8},{y - 5} Q{x},{y + 9} {x + 8},{y - 5} Q{x},{y} {x - 8},{y - 5}Z", "#ffcf87"), 16, 13, 42)),
    ("dash", "#ff7a1a", "#2b2b3a", "#2b2b3a", "#ffffff", path("M0,54 L60,32 V46 L0,68Z M0,78 L60,56 V63 L0,85Z M0,108 L60,86 V98 L0,120Z", "#ffffff")),
    ("chili", "#ffc02e", "#e8342e", "#e8342e", "#3f9a34", grid(lambda x, y: path(f"M{x - 6},{y - 6} Q{x + 8},{y - 7} {x + 4},{y + 9} Q{x + 1},{y - 1} {x - 6},{y - 6}Z", "#e8342e") + line(f"M{x - 6},{y - 6} l-3,-3", "#3f9a34", 2.6), 23, 20, 46)),
    ("check", "#ffffff", "#2b2b3a", "#ff4d5e", "#ffffff", "".join(box(i * 12, 32 + j * 12, 12, 12, "#2b2b3a") for j in range(13) for i in range(5) if (i + j) % 2)),
    ("bolt", "#2ad1c9", "#ffe14a", "#ffe14a", "#20405c", grid(lambda x, y: bolt(x, y, "#20405c", 1.15), 22, 23, 48)),
    ("flash", "#d43bff", "#c8ff3b", "#c8ff3b", "#5b1a78", rows("#c8ff3b", [34, 88], 8, 7) + rows("#5b1a78", [50, 68], 6, 7)),
    ("twin", "#25c3b4", "#ff5338", "#fff4dc", "#ff5338", rows("#fff4dc", [35, 54, 92], 9)),
]


def sock(sh, name, base, tip, cuff, cuff2, pattern):
    edge = shade(base, -.32)
    inner = pattern
    inner += path(TOE, tip) + path(HEEL, tip)
    inner += line("M4,106 Q30,97 56,106", shade(tip, -.35), 2, 'stroke-dasharray="3 4"') + line("M10,56 Q28,62 27,75 Q26,88 8,93", shade(tip, -.35), 2, 'stroke-dasharray="3 4"')
    # The ribs of the cuff.
    inner += box(0, 0, 60, 25, cuff) + "".join(box(x, 0, 4.6, 25, cuff2, more='opacity=".9"') for x in range(6, 56, 10)) + line("M2,25 Q30,28 58,25", INK, 3)
    inner += path("M0,25 Q30,28 60,25 V32 Q30,35 0,32Z", edge, more='opacity=".35"')
    inner += path("M-2,0 L17,0 Q15,45 18,75 Q19,110 32,134 L-2,134Z", "#2a1240", more='opacity=".20"')
    inner += line("M45.5,36 Q44.5,60 45.5,78 Q46.5,96 43.5,108", "#ffffff", 3.6, 'opacity=".55"') + line("M47,9 V17", "#ffffff", 3.4, 'opacity=".7"')
    sh.part(f"s_{name}", path("M2,2 h.01 M58,131 h.01", stroke="#000", w=.3, more='opacity=".02"') + sh.toon(BODY, base, inner, 3.6), (30, 0))


sh = Sheet("strips", (-2, -2, 64, 136), 1.0)
for s in SOCKS:
    sock(sh, *s)
sh.save(OUT)

f = Sheet("face", (-40, -40, 80, 80), 1.0)
f.part("eye", dot(0, 0, 11, 12.5, "#fff", INK, 3.4) + path("M-9,5 Q0,12 9,5 Q6,11.5 0,11.6 Q-6,11.5 -9,5Z", "#c9d6ee"))
f.part("pupil", dot(0, 0, 5.8, 6.8, INK) + dot(-1.9, -2.6, 2.3) + dot(2, 2.5, 1.1))
f.part("pupil_big", dot(0, 0, 7.6, 8.8, INK) + dot(-2.4, -3.2, 3.2) + dot(2.8, 3, 1.6))
f.part("lid", path("M-10,1 Q0,-8 10,1", stroke=INK, w=4))
f.part("glad", path("M-9,3 Q0,-9 9,3", stroke=INK, w=4.4))
f.part("shut", path("M-10,-2 Q0,7 10,-2", stroke=INK, w=4))
f.part("half", path("M-12,1 Q-12,-13 0,-13 Q12,-13 12,1 Q0,4 -12,1Z", "#fff", INK, 3.2))
f.part("dizzy", path("M0,0 C3,-3 6,1 2,4 C-3,7 -8,2 -6,-3 C-3,-10 7,-10 9,-2", stroke=INK, w=3.2))
f.part("brow", path("M-8,2 Q0,-4 8,1", stroke=INK, w=4.6))
f.part("lash", path("M-9,-8 L-14,-13 M-2,-12 L-3,-18 M6,-10.5 L10,-16", stroke=INK, w=3))
f.part("cheek", dot(0, 0, 6, 3.8, "#ff5a7d", more='opacity=".5"'))
f.part("smile", path("M-8,-2 Q0,7 8,-2", stroke=INK, w=3.6))
f.part("laugh", path("M-9,-4 Q0,-1 9,-4 Q8,10 0,10 Q-8,10 -9,-4Z", "#8a1f3d", INK, 3.2) + path("M-4,6 Q0,3 5,6 Q2,9 -1,8.6 Q-3,8 -4,6Z", "#ff8fa3"))
f.part("oh", dot(0, 1, 5, 6.4, "#8a1f3d", INK, 3.2) + dot(0, 4, 2.6, 2, "#ff8fa3"))
f.part("grit", box(-9, -4, 18, 9, "#fff", 4, INK, 3.2) + line("M-3,-3 V4 M3,-3 V4", INK, 1.8))
f.part("flat", path("M-6,0 H6", stroke=INK, w=3.6))
f.part("sad", path("M-7,4 Q0,-4 7,4", stroke=INK, w=3.6))
f.part("tooth", path("M-9,-3 Q0,5 9,-3", stroke=INK, w=3.6) + box(1, .4, 5, 6, "#fff", 1.4, INK, 2.2))
f.part("fangs", path("M-9,-3 Q0,4 9,-3", stroke=INK, w=3.6) + path("M-6,-.6 L-4,6 L-1.6,.8Z M6,-.6 L4,6 L1.6,.8Z", "#fff", INK, 2))
f.part("tongue", path("M-8,-2 Q0,5 8,-2", stroke=INK, w=3.6) + path("M0,1.4 V7 Q3,11 6,7 V.4Z", "#ff7a9a", INK, 2.4))
f.part("muzzle", path("M0,-3 C-6,-9 -18,-5 -17,4 C-13,1 -6,6 0,1 C6,6 13,1 17,4 C18,-5 6,-9 0,-3Z", "#4a2f3c", INK, 2.6))
f.part("glasses", dot(-12.5, 0, 12.5, 12.5, "#cfeaff", INK, 3.4, 'fill-opacity=".35"') + dot(12.5, 0, 12.5, 12.5, "#cfeaff", INK, 3.4, 'fill-opacity=".35"') + line("M-2,-2 Q0,-5 2,-2", INK, 3.4))
f.part("bow", path("M0,0 C-8,-13 -20,-12 -18,0 C-20,12 -8,12 0,0 C8,-13 20,-12 18,0 C20,12 8,12 0,0Z", "#ff4d8d", INK, 3.2) + dot(0, 0, 4.4, 5, "#ffb3d1", INK, 2.8))
f.part("tuft", path("M-2,6 C-12,0 -14,-10 -8,-14 C-8,-6 -4,-6 -2,-4 C-4,-14 2,-20 8,-18 C4,-12 6,-8 5,-3 C10,-8 14,-6 15,-3 C10,-2 8,4 4,6Z", "#fff", INK, 3))
f.part("ear", path("M-7,6 C-9,-6 -4,-15 2,-16 C8,-10 9,0 7,6Z", "#fff", INK, 3.2))
f.part("cap", path("M-20,4 C-22,-14 -8,-22 4,-20 C16,-18 20,-8 19,4Z", "#ff4d5e", INK, 3.4) + path("M-22,3 H24 Q27,9 20,9 H-20 Q-25,8 -22,3Z", "#fff", INK, 3.2) + dot(3, -22, 5.5, fill="#fff", stroke=INK, w=3))
f.part("star_eye", star(0, 0, 11, "#ffd43b", INK, 3))
f.part("mitt", path("M-6.5,1 C-8,-6 -2,-8 1,-7.4 C7,-7 8.6,-1 6.6,3 C4.6,7.6 -3,8 -6.5,1Z", "#fff", INK, 3))
f.part("zed", path("M-7,-8 H7 L-7,8 H7", stroke=INK, w=8) + path("M-7,-8 H7 L-7,8 H7", stroke="#fff", w=3.6))
f.part("drop", path("M0,-9 C5,-2 7,1 7,4 A7,7 0 0 1 -7,4 C-7,1 -5,-2 0,-9Z", "#bff0ff", INK, 2.6) + dot(-2.4, 3, 1.6))
f.part("bang", path("M-3,-14 H3 L2,3 H-2Z M-2.6,8 H2.6 V13 H-2.6Z", "#ffd43b", INK, 3))
f.save(OUT)
