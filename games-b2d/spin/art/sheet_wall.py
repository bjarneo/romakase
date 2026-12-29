"""Behind the washing machine: pipes, wheels, lost things and the sock monsters who live there. Then the letters of the logo."""
import math
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).parent))
from pen import INK, Sheet, at, box, cloud, dot, heart, line, path, rounded, shade, star  # noqa: E402

OUT = Path(sys.argv[1])
s = Sheet("wall", (-190, -190, 380, 380), 0.5)
W = 6


def shine(x, y, w=16, turn=-35):
    return at(x, y, dot(0, 0, w, w * .42, "#fff", more='opacity=".85"'), turn)


# Pipes are light, so that each place gives them its own colour.
PIPE = "#f2f4fb"
s.part("pipe", box(-31, -50, 62, 100, PIPE) + box(8, -50, 23, 100, "#c3c9de") + box(-22, -50, 9, 100, "#ffffff") + line("M-31,-50 V50 M31,-50 V50", INK, 7))
s.part("collar", s.toon(rounded(0, 0, 84, 30, 9), PIPE, box(12, -20, 40, 40, "#c3c9de") + box(-32, -10, 40, 7, "#ffffff"), W) + dot(-27, 1, 4, fill=INK) + dot(27, 1, 4, fill=INK))
bend = "M-31,50 V20 A51,51 0 0 1 20,-31 H50 V31 H31 V50Z"
s.part("bend", path("M-31,51 V10 A41,41 0 0 1 10,-31 H51 V31 H34 Q31,31 31,34 V51Z", PIPE) + path("M9,51 V22 Q10,9 22,9 H51 V31 H34 Q31,31 31,34 V51Z", "#c3c9de") + line("M-18,48 V12 Q-17,-17 12,-18 H48", "#ffffff", 9)
       + line("M-31,51 V10 A41,41 0 0 1 10,-31 H51 M51,31 H34 Q31,31 31,34 V51", INK, 7))
s.part("wheel_big", s.toon("M0,-64 A64,64 0 1 1 -.1,-64Z", "#e9edf7", dot(0, 8, 64, 62, "#bcc5dc") + dot(0, 0, 55, 55, "#e9edf7"), W + 1) + "".join(
    f'<g transform="rotate({a})">' + path("M-13,-22 L-19,-45 Q0,-55 19,-45 L13,-22 Q0,-28 -13,-22Z", "#5b4a86", INK, 5) + "</g>" for a in range(0, 360, 72)) + dot(0, 0, 13, fill="#ffd23b", stroke=INK, w=5) + dot(0, 0, 4, fill=INK))
s.part("gauge", s.toon("M0,-44 A44,44 0 1 1 -.1,-44Z", "#ffd23b", dot(0, 8, 46, 44, "#f0a01f") + dot(0, 0, 36, 36, "#fffdf2"), W) + path("M-25,12 A28,28 0 0 1 -14,-24", stroke="#3fc977", w=8) + path("M-11,-26 A28,28 0 0 1 14,-24", stroke="#ffc21f", w=8) + path("M17,-22 A28,28 0 0 1 25,12", stroke="#ff4d5e", w=8) + path("M-12,17 Q0,25 12,17", stroke=INK, w=4))
s.part("needle", path("M-4,4 L0,-26 L4,4Z", "#ff3344", INK, 3) + dot(0, 0, 6, fill=INK))
coil = "".join(line(f"M-24,{y} C-24,{y + 12} 24,{y - 4} 24,{y + 9}", INK, 15) for y in range(-60, 60, 17)) + "".join(line(f"M-24,{y} C-24,{y + 12} 24,{y - 4} 24,{y + 9}", "#dfe6f4", 7) for y in range(-60, 60, 17))
s.part("spring", box(-30, -74, 60, 14, "#8f9bbd", 5, INK, 5) + coil + box(-30, 62, 60, 14, "#8f9bbd", 5, INK, 5))
s.part("bolt", dot(0, 0, 11, fill="#e9edf7", stroke=INK, w=5) + line("M-5,-5 L5,5", INK, 4))
s.part("vent", "".join(box(-44, y, 88, 11, INK, 5.5) + box(-40, y + 6, 80, 3, "#ffffff", 1.5, more='opacity=".35"') for y in (-34, -12, 10, 32)))
s.part("plate", s.toon(rounded(0, 0, 128, 76, 10), "#fff4d6", box(-70, 16, 140, 30, "#ecd3a0"), W) + path("M-46,-14 L-40,16 H-14 L-8,-14 M-46,-6 Q-36,-14 -27,-6 T-8,-6", stroke="#3d4a86", w=5) + dot(14, 1, 16, fill="none", stroke="#3d4a86", w=5) + dot(14, 1, 5, fill="#3d4a86") + path("M38,-14 H52 V16 H38Z M38,1 H52", stroke="#3d4a86", w=4.6) + "".join(dot(x, y, 3.6, fill=INK) for x in (-56, 56) for y in (-30, 30)))
s.part("lint", s.toon(cloud(0, 0, 44, 26, 11, .38, 8), "#d9d2ee", path("M-80,8 Q0,28 80,6 V60 H-80Z", "#b5aad6") + line("M-24,-4 C-14,-16 0,2 12,-8", "#ffffff", 4), 5))
s.part("lint_2", s.toon(cloud(0, 0, 25, 17, 8, .4, 4), "#ffc9de", path("M-40,6 Q0,18 40,4 V40 H-40Z", "#f093b8"), 5))
s.part("key", path("M0,-10 H38 V4 M26,-8 V2", stroke=INK, w=17) + dot(-14, -8, 17, 17, "#ffd23b", INK, 5) + path("M0,-10 H38 V2 M26,-8 V0", stroke="#ffd23b", w=8) + dot(-14, -8, 6, fill=INK))
s.part("marble", s.toon("M0,-19 A19,19 0 1 1 -.1,-19Z", "#5fd8ff", path("M-20,8 C-10,-14 10,14 20,-8 V24 H-20Z", "#3f7fe8") + path("M-12,-4 C-4,-14 6,2 13,-6", stroke="#ffd23b", w=6) + shine(-7, -10, 6), 5))
s.part("comb", s.toon("M-40,-12 H40 Q46,-12 46,-6 V0 H-46 V-6 Q-46,-12 -40,-12Z", "#ff8f4a", box(-50, -12, 100, 5, "#ffc79a"), 5) + "".join(box(x, 0, 6, 17, "#ff8f4a", 2, INK, 3) for x in range(-44, 44, 11)))
s.part("belt_bit", box(-8, -5, 16, 10, INK, 3))


# ------------------------------------------------------------------------------------------ the sock monsters
def furry(w, h, base, seed, n=15):
    d = cloud(0, 0, w, h, n, .17, seed)
    return s.toon(d, base, path(f"M{-w * 2},{h * .35} Q0,{h * .9} {w * 2},{h * .3} V{h * 2} H{-w * 2}Z", shade(base, -.2)) + "".join(line(f"M{x},{y} q5,9 10,0", shade(base, -.24), 4) for x, y in ((-w * .7, -h * .1), (w * .5, h * .02), (-w * .3, h * .62), (w * .18, h * .7), (-w * .05, -h * .72))) + shine(-w * .42, -h * .66, w * .2), W)


def horn(x, y, turn, base):
    return at(x, y, s.toon("M-11,8 Q-9,-20 4,-29 Q11,-14 11,8Z", base, box(-20, -14, 40, 7, shade(base, -.25)), 5), turn)


def spot(x, y, r):
    return dot(x, y, r, fill="#ffffff", stroke=INK, w=5)


s.part("mon_0", horn(-36, -50, -16, "#ffe9a8") + horn(36, -50, 22, "#ffe9a8") + furry(62, 60, "#a55bff", 3) + spot(0, -16, 26))
s.part("mon_1", line("M-22,-50 Q-30,-72 -42,-74 M22,-50 Q30,-72 42,-74", INK, 9) + dot(-44, -76, 9, fill="#ff6fb5", stroke=INK, w=5) + dot(44, -76, 9, fill="#ff6fb5", stroke=INK, w=5) + furry(70, 52, "#4fd06a", 8) + spot(-22, -14, 19) + spot(22, -14, 19))
s.part("mon_2", s.toon("M-34,-46 C-54,-66 -52,-92 -34,-96 C-30,-80 -22,-72 -10,-60Z", "#ff8a2f", "", W) + s.toon("M34,-46 C54,-66 52,-92 34,-96 C30,-80 22,-72 10,-60Z", "#ff8a2f", "", W) + furry(52, 66, "#ff8a2f", 5) + spot(-24, -10, 13) + spot(0, -24, 16) + spot(24, -10, 13))
s.part("mon_pupil", dot(0, 0, 9.4, 11, INK) + dot(-3, -4, 3.6, fill="#fff"))
s.part("mon_shut", path("M-15,-2 Q0,12 15,-2", stroke=INK, w=6))
s.part("mon_glad", path("M-15,5 Q0,-13 15,5", stroke=INK, w=6))
s.part("mon_mouth", path("M-24,-4 Q0,10 24,-4", stroke=INK, w=6) + path("M-15,0 L-11,11 L-6,3.4Z M15,0 L11,11 L6,3.4Z", "#fff", INK, 3))
s.part("mon_yell", path("M-26,-6 Q0,2 26,-6 Q26,30 0,31 Q-26,30 -26,-6Z", "#6b1440", INK, 6) + path("M-15,24 Q0,8 15,24 Q0,34 -15,24Z", "#ff7fa6") + path("M-20,-3 L-15,9 L-9,-1Z M20,-3 L15,9 L9,-1Z", "#fff", INK, 2.6))
s.part("mon_hand", s.toon("M-17,10 C-24,-2 -20,-16 -12,-12 C-11,-22 -2,-22 0,-13 C4,-22 13,-20 12,-10 C20,-12 23,0 16,10 Q0,20 -17,10Z", "#ffffff", path("M-30,4 H30 V30 H-30Z", "#d9d4ea"), 5))
s.save(OUT)

# ------------------------------------------------------------------------------------------ the logo
g = Sheet("logo", (-120, -120, 240, 240), 0.62)
LETTERS = {
    "S": "M34,-38 C20,-60 -34,-58 -34,-26 C-34,4 36,-6 36,28 C36,60 -22,62 -38,38",
    "P": "M-28,54 V-48 H4 C46,-48 46,12 4,12 H-20",
    "I": "M0,-50 V52",
    "N": "M-34,54 V-46 L34,50 V-50",
    "C": "M38,-30 C16,-62 -40,-52 -40,2 C-40,56 18,64 40,32",
    "Y": "M-38,-50 L0,2 L38,-50 M0,2 V54",
    "L": "M-28,-50 V50 H32",
    "E": "M34,-48 H-28 V50 H36 M-28,0 H22",
}
LOOK = [("S", "#ff4d3a", "#ffe9c4"), ("P", "#ffc21f", "#ff7ab0"), ("I", "#2fb7ff", "#ffffff"), ("N", "#58cf4a", "#e9ffb0"),
        ("C", "#ff5fa8", "#ffe14a"), ("Y", "#9a6bff", "#ffc4f0"), ("C", "#20cfc0", "#ffffff"), ("L", "#ff8a1f", "#ffe9a8"), ("E", "#3d6bff", "#a8f0ff")]
for i, (ch, base, second) in enumerate(LOOK):
    d = LETTERS[ch]
    k = f"cut{i}"
    g.defs.append(f'<mask id="{k}">{line(d, "#fff", 43)}</mask>')
    # Each letter is a piece of cloth with its own pattern.
    if i % 3 == 0:
        pattern = "".join(box(-120, y, 240, 11, second) for y in range(-100, 120, 30))
    elif i % 3 == 1:
        pattern = "".join(dot(x + (y // 24 % 2) * 13, y, 6.4, fill=second) for y in range(-96, 120, 24) for x in range(-104, 120, 26))
    else:
        pattern = "".join(line(f"M{x},-120 L{x + 140},120", second, 7) for x in range(-260, 140, 30))
    inner = f'<g mask="url(#{k})">{box(-120, -120, 240, 240, base)}{pattern}</g>'
    body = at(0, 9, line(d, INK, 64)) + line(d, INK, 62) + line(d, shade(base, -.35), 50) + inner
    body += at(-6, -9, line(d, "#ffffff", 5.4, 'stroke-dasharray="15 900" opacity=".95"'))
    g.part(f"logo_{i}", body)
g.save(OUT)
