"""The small theatre: the toys that watch, the valance, and what hangs and stands around the paper wall."""
import sys
from pathlib import Path

from pen import INK, Sheet, at, box, bumps, crescent, dot, flower, heart, line, oval, path, poly, smooth, star

DARK, MID, RIM = "#2b1428", "#45213c", "#f0935a"
out = Path(sys.argv[1])

s = Sheet("crowd", (-90, -130, 180, 200), 0.8)


def back(d, more=""):
    """A toy from behind: dark, with warm light on its upper edge."""
    return (path(d, "#160a16", "#160a16", 7) + path(d, RIM) + f'<g {s.clip(d)}><path d="{d}" fill="{MID}" transform="translate(0 5)"/><path d="{d}" fill="{DARK}" transform="translate(0 20)"/>{more}</g>')


s.part("w_bear", back(oval(-32, -62, 17)) + back(oval(32, -62, 17)) + back("M-52,60 C-60,10 -44,-10 -38,-14 C-60,-40 -44,-76 0,-76 C44,-76 60,-40 38,-14 C44,-10 60,10 52,60 Z"), (0, 50))
s.part("w_bunny", at(-16, -60, back("M-12,10 C-20,-30 -14,-62 0,-62 C14,-62 14,-30 10,10 Z"), -8) + at(18, -60, back("M-12,10 C-20,-30 -14,-62 0,-62 C14,-62 14,-30 10,10 Z"), 12) + back("M-46,60 C-52,16 -40,-2 -30,-8 C-52,-34 -34,-66 0,-66 C34,-66 52,-34 30,-8 C40,-2 52,16 46,60 Z"), (0, 50))
s.part("w_robot", back("M-4,-96 h8 v24 h-8 Z") + back(oval(0, -98, 9)) + back(box(-60, -48, 14, 24, 5)) + back(box(46, -48, 14, 24, 5)) + back(box(-48, -74, 96, 66, 10)) + back(box(-54, -4, 108, 70, 10), "".join(dot(x, 22, 6, fill=MID) for x in (-30, 0, 30))), (0, 50))
s.part("w_duck", back("M-50,60 C-60,20 -40,0 -30,-6 C-44,-40 -26,-70 0,-70 C26,-70 44,-40 30,-6 C40,0 60,20 50,60 Z") + back("M-6,-66 C-14,-84 2,-92 4,-80 C10,-92 22,-82 8,-66 Z"), (0, 50))
s.part("w_king", back("M-48,60 C-56,14 -42,0 -34,-6 C-54,-34 -38,-64 0,-64 C38,-64 54,-34 34,-6 C42,0 56,14 48,60 Z") + path("M-30,-54 L-34,-92 L-16,-74 L0,-98 L16,-74 L34,-92 L30,-54 Z", "#160a16", "#160a16", 7) + path("M-30,-54 L-34,-92 L-16,-74 L0,-98 L16,-74 L34,-92 L30,-54 Z", "#c97a3c") + path("M-28,-50 L-30,-80 L-14,-64 L0,-86 L14,-64 L30,-80 L28,-50 Z", "#8a4a34"), (0, 50))
s.part("w_eleph", back("M-50,60 C-56,20 -44,2 -36,-4 C-90,8 -92,-66 -38,-62 C-24,-80 24,-80 38,-62 C92,-66 90,8 36,-4 C44,2 56,20 50,60 Z", line("M-36,-4 C-46,-18 -46,-44 -36,-58 M36,-4 C46,-18 46,-44 36,-58", MID, 5)), (0, 50))
s.part("w_doll", back(oval(-48, -40, 16)) + back(oval(48, -40, 16)) + back("M-44,60 C-52,18 -36,4 -28,-4 C-52,-30 -40,-72 0,-72 C40,-72 52,-30 28,-4 C36,4 52,18 44,60 Z") + path("M-62,-46 l-14,-12 v20 Z M62,-46 l14,-12 v20 Z", "#b8406a", "#160a16", 4), (0, 50))
s.part("w_croc", back("M-46,60 C-52,16 -40,0 -32,-6 C-46,-20 -50,-40 -44,-54 C-40,-74 -20,-72 -16,-58 H16 C20,-72 40,-74 44,-54 C50,-40 46,-20 32,-6 C40,0 52,16 46,60 Z") + "".join(back(poly([(x - 9, y + 8), (x, y - 12), (x + 9, y + 8)])) for x, y in ((0, -60), (0, -34), (0, -8), (0, 20))), (0, 50))
s.part("paw", back("M-13,30 C-16,4 -16,-14 0,-16 C16,-14 16,4 13,30 Z"), (0, 26))
s.save(out)

t = Sheet("frame", (-140, -80, 280, 240), 1.0)
# One swag of the valance. It repeats after 120 units.
t.part("swag", path("M-61,-46 H61 V4 C44,46 -44,46 -61,4 Z", "#5a1226") + path("M-61,-46 H61 V-2 C44,38 -44,38 -61,-2 Z", "#c22a3e") + path("M-61,-46 H61 V-20 C44,14 -44,14 -61,-20 Z", "#d83c4a") + path("M-61,-46 H61 V-38 C44,-14 -44,-14 -61,-38 Z", "#e85a5c")
       + line("M-61,-2 C-44,38 44,38 61,-2", "#7a4a12", 9) + line("M-61,-3 C-44,37 44,37 61,-3", "#ffcf5a", 5) + "".join(line(f"M{x},{29 - abs(x) ** 1.6 * .024:.1f} v9", "#ffcf5a", 3.4) for x in range(-48, 49, 8)), (0, -46))
t.part("tassel", line("M0,-46 V-6", "#7a4a12", 7) + line("M0,-46 V-6", "#ffcf5a", 4) + t.toon("M-9,-6 C-9,-16 9,-16 9,-6 L14,30 H-14 Z", "#ffcf5a", path("M2,-14 H20 V34 H6 Z", "#d8912a") + line("M-6,2 L-8,30 M0,2 V30 M6,2 L8,30", "#b06a1c", 2.4), 3.5), (0, -46))
t.part("crest", t.toon("M-92,-60 H92 C88,-20 60,2 36,8 C24,30 -24,30 -36,8 C-60,2 -88,-20 -92,-60 Z", "#ffcf5a", path("M0,-64 H94 C90,-18 60,6 38,10 C26,32 0,30 0,26 Z", "#e09a34") + line("M-80,-52 C-74,-22 -50,-6 -30,-2 C-18,16 18,16 30,-2 C50,-6 74,-22 80,-52", "#fff0b8", 4)
       + path(crescent(-2, -22, 20, -20), "#fffaf0", INK, 3) + path(star(16, -24, 10), "#fffaf0", INK, 2.6) + path(star(-54, -36, 9), "#c22a3e") + path(star(54, -36, 9), "#c22a3e"), 5), (0, -60))
# A foot light in the form of a shell, seen from behind.
t.part("shell", t.toon("M-24,16 C-30,-18 30,-18 24,16 Z", "#a85a2c", line("M0,16 V-10 M-9,16 L-14,-6 M9,16 L14,-6", "#6a3218", 3) + path("M-30,-12 C-12,-14 12,-14 30,-12 V-4 C12,-9 -12,-9 -30,-4 Z", "#ffd87a"), 4), (0, 16))
# Signs for the four acts, on a round medal.
def medal(name, inner):
    t.part(name, t.toon(oval(0, 0, 52), "#ffcf5a", path("M10,-60 H60 V60 H-30 C30,50 50,10 10,-60 Z", "#e09a34") + dot(0, 0, 41, fill="#fff3d6", stroke="#b06a1c", w=3) + inner, 5), (0, 0))


medal("act1", path(box(-26, -2, 26, 26, 4), "#ef5148", INK, 3) + path(box(2, -2, 26, 26, 4), "#3f86f0", INK, 3) + path(box(-12, -30, 26, 26, 4), "#ffb43a", INK, 3))
medal("act2", path("M0,-32 C22,-18 26,8 2,24 L1,32 L-3,32 L-2,24 C-26,8 -22,-18 0,-32 Z", "#6fb84a", INK, 3) + line("M0,-20 V26 M0,0 L12,-10 M0,0 L-12,-10 M0,12 L12,2 M0,12 L-12,2", "#e8f8b0", 3))
medal("act3", path("M-34,6 C-26,-8 -20,-6 -14,2 C-8,-10 0,-8 4,2 C10,-10 20,-8 34,4 V10 C24,32 -24,32 -34,10 Z", "#3f9ad0", INK, 3) + path("M-14,-4 L0,-32 L14,-4 Z", "#fffaf0", INK, 3))
medal("act4", path("M-26,26 V-24 H-14 V-14 H-6 V-24 H6 V-14 H14 V-24 H26 V26 Z", "#a47ed0", INK, 3) + path("M-8,26 V8 C-8,-4 8,-4 8,8 V26 Z", "#4a2a6e"))
t.part("lock", t.toon("M-12,-6 V-16 C-12,-34 12,-34 12,-16 V-6 H4 V-15 C4,-23 -4,-23 -4,-15 V-6 Z", "#cfd6ea", "", 4) + t.toon(box(-20, -8, 40, 32, 7), "#ffcf5a", path("M0,-10 H24 V28 H4 C12,16 12,2 0,-10 Z", "#e09a34") + dot(0, 5, 5, fill=INK) + path("M-3,6 h6 l2,11 h-10 Z", INK), 4), (0, 0))
t.part("hand2", t.toon("M-10,30 V6 C-22,-2 -20,-14 -10,-8 L-8,-6 V-30 C-8,-38 4,-38 4,-30 V-12 C10,-16 14,-14 14,-8 C20,-10 24,-6 22,2 L18,30 Z", "#fff1e0", path("M6,-14 H26 V34 H10 Z", "#e0c0a8"), 4), (0, 0))
t.save(out)
