"""What lives and works in the levels: sheep, crabs, moths, mice, pins, buttons, bells, doors, boats, looms and the whale."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from pen import *

CREAM, WOOD, WOODD, WOODL, GOLD, GOLDD = "#fff3dc", "#d9995a", "#b06f36", "#f0bd7e", "#ffc936", "#e09a1e"


def beings(out):
    s = Sheet("beings", (-90, -90, 180, 180), 1.2)
    # A sheep that sleeps: a large soft cloud.
    s.part("sheep", s.toon(lumps(0, -38, 50, 30, 12, .22, .2, 4), "#fffaf0", path("M-70,-22 C-40,-6 40,-6 70,-22 L70,10 L-70,10Z", "#e6d8ee"), 3.6), (0, 0))
    s.part("sheep_head", s.toon("M-16,-8 C-16,-20 14,-22 18,-8 C22,6 14,19 1,19 C-12,19 -17,6 -16,-8Z", "#5a4660", dot(8, 11, 9, 7, "#7a6382"), 3.4) + s.toon(lumps(-2, -17, 13, 8, 7, .25, seed=2), "#fffaf0", "", 3), (0, 0))
    s.part("sheep_ear", s.toon("M0,-5 C-9,-9 -19,-6 -21,1 C-16,8 -5,7 1,4Z", "#5a4660", path("M-3,-2 C-9,-5 -15,-3 -17,1 C-12,4 -6,3 -2,1Z", "#f0a0b0"), 3), (0, 0))
    s.part("sheep_leg", s.toon("M-6,-9 H6 V10 C6,14 -6,14 -6,10Z", "#5a4660", "", 3), (0, -8))
    s.part("lid", line("M-6,0 C-3,4 3,4 6,0", "#fff3dc", 2.6), (0, 0))
    # A crab with scissors.
    s.part("crab", s.toon("M-38,-4 C-38,-24 -18,-30 0,-30 C18,-30 38,-24 38,-4 C36,8 20,12 0,12 C-20,12 -36,8 -38,-4Z", "#f2603e", dot(-14, -20, 5, 4, "#ffc48a") + dot(6, -24, 4, 3, "#ffc48a") + dot(20, -14, 5, 4, "#ffc48a") + path("M-40,2 H40 V20 H-40Z", "#ffb27e"), 3.4), (0, 0))
    s.part("crab_leg", line("M0,0 C8,-6 16,-2 20,10", INK, 9) + line("M0,0 C8,-6 16,-2 20,10", "#d94a2c", 4.4), (0, 0))
    s.part("crab_arm", line("M0,0 C10,-2 16,-10 18,-20", INK, 12) + line("M0,0 C10,-2 16,-10 18,-20", "#f2603e", 6), (0, 0))
    blade = "M-5,4 C-6,-10 -4,-26 5,-40 C10,-28 8,-8 5,4Z"
    s.part("blade", s.toon(blade, "#cfdcea", path("M2,6 C3,-10 4,-24 5,-40 L12,-40 L12,6Z", "#93a8c0"), 3) + s.toon(oval(0, 9, 8.5, 8.5), "#f2603e", dot(0, 9, 3.6, 3.6, INK), 3), (0, 2))
    s.part("stalk_eye", line("M0,14 L0,4", INK, 6) + dot(0, 0, 8.6, 9.2, INK) + dot(0, 0, 6.8, 7.4, "#fff") + dot(1.5, .6, 3.4, 4, INK) + dot(.4, -1.2, 1.4, 1.5, "#fff"), (0, 14))
    # A moth: velvet wings with eyes on them.
    s.part("moth", s.toon("M-5,-13 C3,-17 7,-10 6,0 C6,10 3,17 0,19 C-4,16 -7,8 -7,0Z", "#8f7ac8", path("M-9,0 h20 v4 h-20Z M-9,8 h20 v4 h-20Z", "#d8ccf6"), 3) + dot(0, -13, 7.4, 7, INK) + dot(0, -13, 5, 4.7, "#b7a6e6") + dot(2, -13.5, 2, 2.4, INK) + line("M-2,-19 C-4,-26 -9,-28 -13,-26 M2,-19 C4,-26 9,-28 13,-26", INK, 2), (0, 0))
    s.part("moth_wing", s.toon("M0,2 C-6,-22 -30,-30 -36,-18 C-40,-6 -30,2 -22,4 C-30,10 -28,22 -18,22 C-8,22 -2,12 0,2Z", "#c9b6f4", dot(-24, -12, 7, 7, "#fff3dc") + dot(-24, -12, 3.6, 3.6, "#7a5fc4") + dot(-17, 14, 4, 4, "#f7a8c4"), 3), (0, 0))
    # A mouse.
    s.part("mouse", s.toon("M-26,6 C-28,-12 -8,-20 6,-17 C18,-15 30,-4 33,4 C30,11 10,14 -6,14 C-18,14 -25,12 -26,6Z", "#a9b4c8", dot(4, 14, 20, 6, "#e8ecf4"), 3.2) + dot(33, 3, 4, 4, "#ff8fa8", INK, 2) + dot(18, -3, 4, 5, INK) + dot(17, -5, 1.6, 1.7, "#fff"), (0, 14))
    s.part("mouse_ear", s.toon(oval(0, -7, 10, 10), "#a9b4c8", dot(1, -6, 6, 6, "#ffb2c2"), 3), (0, 0))
    s.part("mouse_foot", dot(0, 0, 8, 4.6, INK) + dot(0, -.4, 5.6, 2.8, "#ffb2c2"), (0, 0))
    # Wool for tufts, sparks and small signs.
    s.part("fluff", s.toon(lumps(0, 0, 7, 6, 6, .3, seed=9), "#ffffff", "", 0.01))
    s.part("spark", path("M0,-13 C1.5,-3 3,-1.5 13,0 C3,1.5 1.5,3 0,13 C-1.5,3 -3,1.5 -13,0 C-3,-1.5 -1.5,-3 0,-13Z", "#ffffff"))
    s.part("heart", path("M0,9 C-14,-1 -10,-12 -3,-10 C-1,-9 0,-7 0,-6 C0,-7 1,-9 3,-10 C10,-12 14,-1 0,9Z", "#ff6f91", INK, 2.6))
    s.part("zed", line("M-5,-6 H5 L-5,6 H5", INK, 6) + line("M-5,-6 H5 L-5,6 H5", "#ffffff", 3))
    s.part("ringed", dot(0, 0, 30, 30, "none", "#ffffff", 4))
    s.save(out)


def tools(out):
    s = Sheet("tools", (-90, -120, 180, 240), 1.2)
    # A pin with a head of glass, and the knob of a long needle.
    s.part("pin", path("M-2.6,20 H2.6 L1.2,64 H-1.2Z", "#dfe6f0", INK, 2.6) + dot(0, 12, 15.4, 15.4, INK) + dot(0, 12, 12.4, 12.4, "#3ec7bb") + path("M-12,14 A12.4,12.4 0 0 0 12,14 A15,11 0 0 1 -12,14Z", "#23968f") + dot(-4.4, 7.6, 4, 3, "#fff", more='opacity="0.9"'), (0, 0))
    s.part("knob", dot(0, 12, 17.4, 17.4, INK) + dot(0, 12, 14.2, 14.2, "#ffb52e") + path("M-14,15 A14.2,14.2 0 0 0 14,15 A17,12 0 0 1 -14,15Z", "#e0841a") + dot(-5, 7, 4.6, 3.4, "#fff", more='opacity="0.9"'), (0, 0))
    s.part("pole", path("M-6.4,-40 H6.4 V40 H-6.4Z", INK) + path("M-3.6,-40 H3.6 V40 H-3.6Z", "#e8b06c") + path("M-3.6,-40 H-1.2 V40 H-3.6Z", "#ffd9a0") + path("M1.6,-40 H3.6 V40 H1.6Z", "#b9793a"), (0, -40))
    # A wooden ring that hangs on a cord.
    s.part("ring", dot(0, 0, 22, 22, "none", INK, 13) + dot(0, 0, 22, 22, "none", WOOD, 7.4) + dot(-.8, -.8, 22, 22, "none", WOODL, 2.2, 'stroke-dasharray="30 18"'), (0, 0))
    # A large button with four holes.
    hole = "".join(dot(x, y, 4.4, 4.4, INK) for x in (-8, 8) for y in (-8, 8))
    s.part("button", dot(0, 2, 33, 33, INK) + dot(0, 0, 32.4, 32.4, INK) + dot(0, 0, 28.6, 28.6, GOLD) + dot(0, 0, 21, 21, "none", GOLDD, 3.4) + path("M-22,-12 A25,25 0 0 1 -2,-25", "none", "#fff0b0", 4) + hole + line("M-8,-8 L8,8 M8,-8 L-8,8", INK, 5) + line("M-8,-8 L8,8 M8,-8 L-8,8", "#ff6f91", 2.4), (0, 0))
    # Stars: dark, and with light.
    st = star(0, 0, 34, 5, .56)
    s.part("star_off", s.toon(st, "#8d86bc", path(star(0, 0, 18, 5, .56), "#a39cd0"), 4), (0, 0))
    s.part("star_on", s.toon(st, "#ffd23b", path(star(0, 1, 20, 5, .56), "#fff0a0"), 4), (0, 0))
    # Bells, beads and the basket at the end of each level.
    s.part("bell", s.toon("M-17,8 C-14,2 -14,-6 -12,-12 C-9,-21 9,-21 12,-12 C14,-6 14,2 17,8 C10,13 -10,13 -17,8Z", GOLD, path("M4,-24 L20,-24 L20,14 L8,14 C12,2 10,-14 4,-24Z", GOLDD) + dot(-5, -9, 3, 6, "#fff2b8"), 3.2) + dot(0, 14, 6, 5, INK) + dot(0, 13.4, 3.4, 2.8, "#c97a16") + dot(0, -22, 5, 5, "none", INK, 3), (0, -22))
    s.part("bow", s.toon("M0,0 C-8,-12 -20,-12 -20,-2 C-20,8 -8,8 0,0 C8,8 20,8 20,-2 C20,-12 8,-12 0,0Z", "#ff6f91", "", 2.8) + dot(0, 0, 5.4, 5.4, INK) + dot(0, 0, 3.2, 3.2, "#ffb0c4"))
    for n, (c, d) in {"bead_a": ("#ffffff", "#c9c2e6"), "bead_b": ("#ffd84a", "#e59a1e"), "bead_c": ("#7fd8f4", "#3a93c8")}.items():
        s.part(n, dot(0, 0, 11, 11, INK) + dot(0, 0, 8.4, 8.4, c) + path("M-8.4,1 A8.4,8.4 0 0 0 8.4,1 A11,8 0 0 1 -8.4,1Z", d) + dot(-3.0, -3.4, 2.8, 2.0, "#fff"))
    weave = "".join(path(f"M{x},{y} h12 v7 h-12Z", WOODL if (x // 14 + y // 9) % 2 else WOODD) for y in range(-44, 10, 9) for x in range(-70, 70, 14))
    s.part("basket", s.toon("M-58,-42 H58 L50,-4 C48,4 -48,4 -50,-4Z", WOOD, weave, 4) + s.toon("M-64,-52 H64 C68,-52 68,-38 64,-38 H-64 C-68,-38 -68,-52 -64,-52Z", WOODL, "".join(path(f"M{x},-54 l8,18 h-5 l-8,-18Z", WOODD) for x in range(-70, 80, 13)), 3.6), (0, 0))
    s.part("basket_back", s.toon("M-56,-46 C-50,-74 50,-74 56,-46 Z", "#a86a34", "", 4) + s.toon("M-50,-44 C-46,-64 -20,-66 0,-60 C22,-68 46,-64 50,-44Z", "#ff9fb8", dot(-20, -52, 8, 5, "#ffd0dc") + dot(18, -52, 8, 5, "#ffd0dc"), 3), (0, 0))
    s.part("flag", s.toon("M0,-3 L40,8 L0,22Z", "#ff6f91", path("M0,6 L40,8 L0,12Z", "#fff3dc"), 3), (0, 0))
    s.save(out)


def lands(out):
    s = Sheet("lands", (-260, -200, 520, 540), 0.8)
    # A drawer: 192 wide, and its top is at 0.
    s.part("drawer", s.toon(box(-96, 0, 192, 74, 8), WOOD, path("M-96,0 H96 V10 H-96Z", WOODL) + path(box(-80, 20, 160, 42, 6), WOODL) + path(box(-74, 26, 148, 30, 4), "#e2a666"), 4) + dot(0, 41, 10, 10, INK) + dot(0, 40, 7, 7, GOLD), (0, 0))
    # A knitted door: 64 wide and 224 high, its top at 0.
    s.part("door", s.toon(box(-32, 0, 64, 224, 10), "#4aa39a", path("M-40,18 H40 V34 H-40Z M-40,190 H40 V206 H-40Z", CREAM) + path(star(0, 112, 22, 4, .5), "#f8c848") + path("M-40,60 H40 V66 H-40Z M-40,158 H40 V164 H-40Z", "#f27a5a"), 4), (0, 0))
    s.part("door_big", s.toon(box(-48, 0, 96, 320, 14), "#6a5ab8", path("M-60,22 H60 V42 H-60Z M-60,278 H60 V298 H-60Z", "#dfe6ff") + path(star(0, 160, 36, 5, .5), "#ffd45c") + path("M-60,84 H60 V92 H-60Z M-60,228 H60 V236 H-60Z", "#ff8fb4"), 4.4), (0, 0))
    # A boat: 224 wide, its deck at 0.
    s.part("boat", s.toon("M-116,-14 C-112,-6 -100,0 -90,0 H90 C100,0 112,-6 116,-14 C116,30 92,58 60,60 H-60 C-92,58 -116,30 -116,-14Z", "#e8583e", path("M-130,26 H130 V40 H-130Z", CREAM) + path("M-130,46 H130 V70 H-130Z", "#b83c30") + path("M-130,-20 H130 V8 H-130Z", WOODL), 4.2) + dot(-60, 16, 9, 9, INK) + dot(-60, 15, 6, 6, "#9fdcf0") + dot(60, 16, 9, 9, INK) + dot(60, 15, 6, 6, "#9fdcf0") + dot(0, 16, 9, 9, INK) + dot(0, 15, 6, 6, "#9fdcf0"), (0, 0))
    s.part("sail", path("M-4,-150 H4 V0 H-4Z", WOOD, INK, 3.6) + s.toon("M8,-146 C44,-128 62,-92 62,-52 C44,-42 26,-40 8,-42Z", CREAM, path("M0,-120 C40,-112 60,-104 80,-100 L80,-82 C50,-92 30,-98 0,-102Z", "#3aa6b8"), 3.8), (0, 0))
    # A float: 96 wide.
    s.part("buoy", s.toon("M-52,0 C-52,-6 52,-6 52,0 C54,26 34,44 0,44 C-34,44 -54,26 -52,0Z", "#ffd23b", path("M-60,12 H60 V26 H-60Z", "#e8583e"), 4), (0, 0))
    # A loom: a bed of cloth between two posts.
    s.part("loom_bed", s.toon(box(-80, 0, 160, 34, 8), "#f27a9a", "".join(path(f"M{x},-4 h10 v44 h-10Z", "#fff3dc") for x in range(-76, 80, 26)), 4), (0, 0))
    s.part("loom_post", path("M-9,-60 H9 V60 H-9Z", INK) + path("M-5.4,-60 H5.4 V60 H-5.4Z", WOOD) + path("M-5.4,-60 H-2 V60 H-5.4Z", WOODL), (0, -60))
    s.part("loom_top", s.toon(box(-112, -16, 224, 32, 14), WOOD, path("M-120,-18 H120 V-8 H-120Z", WOODL) + "".join(dot(x, 2, 5, 5, WOODD) for x in range(-90, 100, 30)), 4) + dot(-112, 0, 17, 17, INK) + dot(-112, 0, 12.6, 12.6, GOLD) + dot(112, 0, 17, 17, INK) + dot(112, 0, 12.6, 12.6, GOLD), (0, 0))
    # A cloud that carries: 256 wide.
    s.part("cloud_land", s.toon("M-124,14 C-140,-2 -122,-22 -100,-12 C-92,-8 -80,-4 -60,-4 H60 C84,-4 90,-8 102,-12 C124,-20 140,0 124,16 C116,36 86,42 64,30 C46,48 6,48 -8,32 C-30,48 -66,44 -76,30 C-96,40 -120,32 -124,14Z", "#ffffff", path("M-150,18 C-80,34 80,34 150,18 V60 H-150Z", "#dcd2ee"), 4), (0, 0))
    # A sleeve of a jumper as a bridge: 224 wide.
    s.part("book", s.toon(box(-100, 0, 200, 40, 7), "#5a8fd0", path("M-86,8 H110 V32 H-86Z", "#fff6e4") + "".join(line(f"M-84,{y} H98", "#d8c8b0", 1.6) for y in (14, 20, 26)) + path("M60,-6 h18 v14 h-18Z", "#f27a5a"), 4), (0, 0))
    s.save(out)
    b = Sheet("large", (-400, -260, 800, 560), 0.5)
    # The whale: its back is flat in the middle, 448 wide, at 0.
    b.part("whale", b.toon("M-226,0 C-150,-7 130,-7 214,0 C262,8 290,42 292,86 C292,132 232,164 120,170 C-20,178 -150,168 -214,122 C-262,112 -300,70 -326,24 C-296,34 -262,28 -226,0Z", "#3f86c8", path("M-200,120 C-80,150 120,140 300,78 L300,200 L-220,200Z", "#eaf4fb") + "".join(line(f"M{x},{128 + abs(x - 60) * .05} C{x + 14},{150} {x + 10},{170} {x},{184}", "#a8cbe4", 5) for x in range(-90, 250, 38)) + "".join(dot(x, 34 + (x % 5) * 5, 9, 7, "#6fb0e4") for x in (-160, -96, -30, 44, 110)), 5), (0, 0))
    b.part("whale_tail", b.toon("M0,0 C-20,-10 -42,-34 -40,-66 C-66,-60 -84,-72 -96,-96 C-62,-108 -36,-100 -22,-78 C-14,-102 10,-116 44,-108 C38,-82 20,-64 -4,-60 C-6,-38 8,-20 24,-12Z", "#3f86c8", "", 5), (0, 0))
    b.part("whale_fin", b.toon("M-10,-10 C10,10 20,40 4,66 C-24,62 -44,34 -40,-4Z", "#2f6ca8", "", 4.6), (-16, 0))
    # The large pompom that rolls behind the kitten.
    b.part("pompom", b.toon(lumps(0, 0, 146, 146, 26, .07, seed=8), "#ff9fbc", dot(0, 0, 118, 118, "#ffb7cc") + dot(-30, -40, 60, 54, "#ffd3e0"), 5), (0, 0))
    b.save(out)


def main(out):
    beings(out)
    tools(out)
    lands(out)


if __name__ == "__main__":
    main(Path(sys.argv[1]))
