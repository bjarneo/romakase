"""What stands in the rooms of the ship, part two: turret, thick walls, star drive, tractor beam, radar and kitchen."""
from inside_grim import *
from inside_rooms import ROUND, desk, mug


def turret(p):
    p.add("rm7", sh("M120,12 H240 L226,38 H134 Z", STEEL2, 4.5) + bolts([(136, 22), (224, 22), (180, 22)], 3) + desk(66, 164, 44, STEEL) + scr(68, 126, 40, 30, "#ff8a5c", path(ring(88, 141, 8), "none", 2, "#ffb08a") + line("M88,130 V152 M77,141 H99", "#ffb08a", 1.8)) + crate(250, 168, 42, 38, "#7f9a4f") + "".join(path(f"M{x},168 v-12 q4.5,-10 9,0 v12 Z", BRASS, 2.8) for x in (254, 266, 278)) + blk(154, 196, 52, 10, IRON, 3) + hazard(120, 38, 120, 7, 3))
    p.add("rm7ball", blk(-13, -104, 11, 60, STEEL3, 2, 3.5) + blk(3, -104, 11, 60, STEEL3, 2, 3.5) + sh(ring(0, 0, 50, 46), "#e0703f", 5, -7, -8) + path("M-34,-14 C-24,-36 24,-36 34,-14 C20,-4 -20,-4 -34,-14 Z", "#2a3a63", 4) + line("M-22,-16 q8,-10 20,-11", "#9fd0ff", 3.6) + line("M-48,8 H48", INK, 3.5) + bolts([(-36, 16), (-12, 20), (12, 20), (36, 16)], 3) + sh("M-24,28 Q0,40 24,28 L20,46 H-20 Z", STEEL, 4) + blk(-44, -8, 9, 22, YELLOW, 3, 3) + blk(35, -8, 9, 22, YELLOW, 3, 3), "0,0")
    p.add("rm7b", "".join(path(box(236 - i * 11, 62 + i * i * 1.6, 8, 15, 2.5), BRASS, 2.5) for i in range(0, 6)) + path("M240,60 L262,156", "none", 3) + lamp(88, 118, 5, RED))
    p.add("rm7c", path(ring(180, 176, 60, 9), "none", 7) + path(ring(180, 176, 60, 9), "none", 3, "#ffe08a") + at(180, 25, star(0, 0, 10, "#ffe08a", 2.8)))


def walls(p):
    hexes = "".join(path(f"M{x},{y} l13,-7.5 l13,7.5 v15 l-13,7.5 l-13,-7.5 Z", c, 3) for x, y, c in ((88, 46, STEEL3), (114, 46, STEEL), (140, 46, STEEL3), (101, 69, STEEL), (127, 69, "#8fd0ff"), (153, 69, STEEL), (88, 92, STEEL), (114, 92, STEEL3), (140, 92, STEEL)))
    p.add("rm8", blk(74, 30, 116, 100, IRON, 6, 4.5, True) + hexes + "".join(at(x, y, blk(0, 0, 74, 13, c, 2, 3.5) + bolts([(8, 6), (64, 6)], 2), r) for x, y, c, r in ((70, 193, STEEL, 0), (74, 180, STEEL3, 1), (70, 167, "#c98e60", -1), (76, 154, STEEL, 2)))
          + sh("M214,206 V46 Q214,36 224,36 H280 Q290,36 290,46 V206 Z", "#8f98b5", 5) + "".join(line(f"M222,{y} H282", INK, 6) + line(f"M222,{y} H282", STEEL3, 2.4) for y in (66, 106, 146, 186)) + bolts([(222, 48), (282, 48), (222, 126), (282, 126), (222, 196), (282, 196)], 3.4)
          + at(166, 206, "".join(sh(f"M{x},{y} q14,-9 28,0 q4,8 0,12 q-14,5 -28,0 q-4,-6 0,-12 Z", "#c9b083", 3) for x, y in ((-24, -12), (8, -12), (-8, -25)))))
    p.add("rm8spring", line("M0,0 l12,6 l-24,9 l24,9 l-24,9 l24,9 l-12,6", INK, 8) + line("M0,0 l12,6 l-24,9 l24,9 l-24,9 l24,9 l-12,6", "#ffb02e", 3.6), "0,0")
    p.add("rm8b", hazard(214, 80, 76, 14, 3.4) + hazard(74, 30, 116, 9, 3))
    p.add("rm8c", star(252, 126, 20, "#ffe08a", 4) + path(box(210, 32, 84, 176, 10), "none", 3, "#ffe08a"))


def drive(p):
    p.add("rm9", sh("M130,206 L142,172 H216 L228,206 Z", "#6f5fc0", 4.5) + hazard(134, 196, 90, 10, 3) + "".join(sh(f"M{x},206 L{x + s * 8},150 Q{x + s * 14},120 {x + s * 34},108 L{x + s * 40},120 Q{x + s * 26},132 {x + s * 26},206 Z", STEEL, 4.5) for x, s in ((82, 1), (276, -1))) + blk(150, 12, 58, 14, STEEL2, 3, 4) + pipe("M96,206 V176", "#5ce1ff", 8) + scr(66, 116, 30, 24, PURPLE, star(81, 128, 7, "#d9ccff", 0)) + "".join(lamp(x, 184, 5, c, 2.6) for x, c in ((160, "#ff9be0"), (179, "#fff2a8"), (198, "#74f2d6"))) + pipe("M284,30 V104", "#9c8cff", 7))
    p.add("rm9ring", path(ring(0, 0, 60), "none", 15) + path(ring(0, 0, 60), "none", 8, "#8f98b5") + path(ring(0, 0, 60), "none", 2.6, "#e0e6f5", 'stroke-dasharray="40 22"') + "".join(at(0, 0, blk(-7, -69, 14, 18, "#ffd76a", 4, 3.2), i * 90) for i in range(4)), "0,0")
    p.add("rm9ring2", path(ring(0, 0, 43), "none", 11) + path(ring(0, 0, 43), "none", 5, "#9c8cff") + "".join(at(0, 0, lamp(0, -43, 6, "#ffffff"), i * 120) for i in range(3)), "0,0")
    p.add("rm9star", star(0, 0, 27, "#fff2a8", 4, .52, 7) + oval(0, 0, 11, 11, "#fff") + oval(-4, -1, 2.2, 3.4, INK) + oval(5, -1, 2.2, 3.4, INK) + line("M-3,5 q3.5,3.5 7,0", INK, 2), "0,0")
    p.add("rm9b", "".join(path(f"M{x},40 l10,16 h-8 l6,18 l-18,-22 h9 l-6,-12 Z", "#fff2a8", 2.8) for x in (108, 246)))
    p.add("rm9c", path(ring(179, 100, 73), "none", 2.6, "#ffe08a", 'opacity=".8"') + "".join(oval(x, y, 3, 3, "#ffe08a", 1.8) for x, y in ((106, 100), (252, 100), (179, 27))))


def beam(p):
    p.add("rm10", sh("M138,12 H226 L216,32 H148 Z", STEEL2, 4.5) + pipe("M182,32 V44", STEEL3, 14) + sh("M126,78 C126,50 150,42 182,42 C214,42 238,50 238,78 L224,86 H140 Z", "#4fb477", 5, -6, -7) + line("M132,70 C160,60 204,60 232,70", dk("#4fb477", .4), 4) + path("M140,84 H224 L214,94 H150 Z", "#bff6d0", 4) + bolts([(150, 58), (214, 58), (182, 52)], 3)
          + sh("M136,206 L146,190 H218 L228,206 Z", IRON, 4) + hazard(142, 198, 80, 8, 3) + sh("M70,206 V138 L104,128 V206 Z", STEEL, 4) + scr(70, 142, 34, 26, GREEN, path(ring(87, 155, 7), "none", 2, GREEN)) + line("M92,132 L98,112", INK, 6) + line("M92,132 L98,112", STEEL3, 2.4) + lamp(99, 108, 6, GREEN) + lamp(80, 182, 4, RED, 2.4) + lamp(92, 180, 4, YELLOW, 2.4) + crate(252, 172, 38, 34, "#c98e60") + at(270, 172, gear(0, -8, 12, STEEL3, 7, 3)))
    p.add("rm10boot", sh("M-12,-22 H4 V-4 C14,-4 18,2 18,10 H-12 Z", "#8a4f2a", 3.2) + line("M-10,-14 H2 M-10,-7 H2", "#ffd76a", 2) + line("M-12,10 H18", INK, 4), "0,0")
    p.add("rm10duck", sh("M-18,2 C-20,14 16,16 18,0 C14,-4 8,-2 6,-4 C12,-14 4,-22 -4,-20 C-12,-18 -12,-8 -8,-4 C-12,-2 -18,-6 -18,2 Z", YELLOW, 3.2) + path("M6,-14 L18,-11 L6,-7 Z", ORANGE, 2.6) + oval(1, -13, 2.4, 2.8, INK) + line("M-8,3 q6,6 12,1", dk(YELLOW, .3), 2.6), "0,0")
    p.add("rm10b", path(ring(182, 36, 40, 7), "none", 6) + path(ring(182, 36, 40, 7), "none", 2.6, "#ffd76a") + pipe("M238,66 H270 V120", "#6fd98a", 7))
    p.add("rm10c", path("M126,78 C126,50 150,42 182,42 C214,42 238,50 238,78", "none", 3, "#ffe08a") + star(182, 68, 10, "#ffe08a", 2.8))


def radar(p):
    p.add("rm11", desk(66, 160, 60, STEEL, True, 9) + scr(68, 116, 54, 34, "#5ce1ff", wave(74, 134, 42, 16, "#5ce1ff", 3)) + sh("M76,151 h36 l4,-5 h-44 Z", STEEL3, 3) + mug(118, 151, BLUE)
          + sh("M150,206 L158,168 H252 L260,206 Z", "#3f9a80", 4.5) + oval(205, 104, 66, 66, STEEL2, 5) + bolts([(205 + 59 * cx, 104 + 59 * cy) for cx, cy in ROUND], 3) + oval(205, 104, 52, 52, "#0c3030", 4.5) + "".join(path(ring(205, 104, r), "none", 1.8, "#2f8f70") for r in (17, 34)) + line("M155,104 H255 M205,54 V154", "#2f8f70", 1.8)
          + "".join(blk(164 + i * 15, 180, 11, 9, c, 2, 2.6) for i, c in enumerate((RED, YELLOW, GREEN, "#5ce1ff", PINK, CREAM))) + sh("M272,206 L276,160 H284 L290,206 Z", IRON, 3.6))
    p.add("rm11dish", path("M-2,-2 L-16,-20", "none", 5) + sh("M-34,-16 C-30,10 -8,20 14,12 C4,-2 -16,-16 -34,-16 Z", STEEL3, 4, -4, -4) + lamp(-20, -24, 5, RED), "0,0")
    p.add("rm11b", scr(258, 30, 34, 28, YELLOW, "".join(path(box(265 + i * 6, 50 - h, 4, h, 0), YELLOW) for i, h in enumerate((8, 12, 6)))) + line("M275,58 V76", INK, 4))
    p.add("rm11c", path(ring(205, 104, 58), "none", 3.4, "#ffe08a") + at(205, 36, star(0, 0, 11, "#ffe08a", 2.8)))


def kitchen(p):
    p.add("rm12", "".join(line(f"M{x},40 V{y}", INK, 3) for x, y in ((86, 54), (112, 50), (138, 56))) + line("M70,40 H156", INK, 7) + line("M70,40 H156", BRASS, 3) + sh("M74,54 H98 Q96,72 86,72 Q76,72 74,54 Z", COPPER, 3.4) + oval(112, 62, 12, 12, IRON, 3.4) + sh("M128,56 H148 L145,72 H131 Z", STEEL3, 3.4)
          + blk(66, 134, 92, 72, "#e8dcc0", 4, 4.5) + blk(62, 126, 100, 11, STEEL2, 3, 4) + blk(76, 150, 50, 40, IRON, 4, 4) + tint(82, 156, 38, 26, "#ff8a3d", .85) + tint(82, 170, 38, 12, "#ffd24a", .8) + line("M80,146 H122", INK, 4.5) + "".join(oval(x, 146, 4, 4, RED, 2.4) for x in (138, 150)) + line("M134,160 H152 M134,170 H152 M134,180 H152", dk("#e8dcc0", .25), 3)
          + sh("M176,206 V112 Q176,102 186,102 H222 Q232,102 232,112 V206 Z", "#74c9c0", 4.5) + line("M178,142 H230", INK, 3.5) + line("M184,116 V132 M184,152 V176", INK, 5) + line("M184,116 V132 M184,152 V176", STEEL3, 2.2) + star(212, 118, 6, YELLOW, 2) + path(box(200, 150, 16, 20, 1), "#fff", 2) + line("M203,156 h10 M203,161 h7", "#5b8def", 1.8) + oval(222, 128, 3.6, 3.6, RED, 1.8)
          + desk(240, 170, 52, WOOD, True, 8) + sh("M250,162 C250,150 282,150 282,162 Z", "#ffffff", 3) + oval(259, 152, 5.5, 5.5, RED, 2.4) + oval(270, 151, 5.5, 5.5, GREEN, 2.4) + blk(238, 60, 54, 7, WOOD, 2, 3.2) + bottle(248, 60, 11, 24, GREEN) + bottle(262, 60, 11, 28, RED) + bottle(277, 60, 12, 22, YELLOW))
    p.add("rm12pot", sh("M-22,-26 H22 V-6 Q22,0 14,0 H-14 Q-22,0 -22,-6 Z", RED, 4) + line("M-30,-18 H-22 M22,-18 H30", INK, 6) + path("M-24,-30 H24 V-24 H-24 Z", STEEL3, 3.2), "0,0")
    p.add("rm12lid", sh("M-20,0 Q0,-14 20,0 Z", STEEL3, 3.2) + oval(0, -9, 3.6, 3.6, INK), "0,0")
    p.add("rm12b", at(206, 102, blk(-20, -20, 40, 20, STEEL, 4, 3.5) + tint(-14, -14, 20, 9, "#ffd24a", .9, 2) + lamp(13, -10, 3, RED, 2)) + "".join(path(f"M{x},206 h15 v-7 h-15 Z", c) for x, c in zip(range(66, 172, 15), [CREAM, RED] * 4)) + path(box(66, 199, 105, 7, 0), "none", 2.6))
    p.add("rm12c", at(114, 126, sh("M-30,-90 H30 L44,-66 H-44 Z", BRASS, 4) + line("M-40,-70 H40", "#fff0b0", 2.6)) + at(266, 160, path("M-16,0 q16,-26 32,0 Z", "#fff6d0", 3)))


def make(out):
    p = Page(out, "in_rooms2", "-130 -130 490 420", 0.65)
    for f in (turret, walls, drive, beam, radar, kitchen):
        f(p)
    p.save()
