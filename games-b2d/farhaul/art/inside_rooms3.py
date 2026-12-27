"""What stands in the rooms of the ship, part three: from the garden to the pool."""
from inside_grim import *
from inside_rooms import ROUND, desk, mug


def garden(p):
    """The plants in the large box come from the code, because they grow."""
    box_ = sh("M100,206 L94,164 H250 L244,206 Z", WOOD, 4.5) + line("M98,184 H247", dk(WOOD, .4), 3) + path("M94,164 H250 V172 H94 Z", "#5a3a2c", 4) + bolts([(108, 194), (236, 194), (172, 194)], 2.6)
    p.add("rm13", box_ + at(76, 206, pot(0, 0, 28, 24) + at(0, -26, bush(0, 0, "#5fae5a", .9))) + at(272, 206, pot(0, 0, 32, 28, "#5b8def") + at(0, -30, bush(0, 0, "#8fd96f", 1.15)))
          + line("M80,12 V34 M262,12 V30", INK, 3) + at(80, 48, pot(0, 0, 26, 16, YELLOW, 3) + leaf(-6, -4, 26, 6, "#6fc46a", 150) + leaf(6, -4, 30, 6, "#4f9e54", 205) + leaf(0, -18, 20, 7, "#8fd96f", -20) + leaf(0, -18, 20, 7, "#6fc46a", 28)) + at(262, 44, pot(0, 0, 26, 16, PINK, 3) + leaf(-4, -4, 34, 6, "#4f9e54", 160) + leaf(8, -4, 24, 6, "#6fc46a", 200) + star(0, -22, 9, "#ffb0d9", 2.6, .5) + oval(0, -22, 2.8, 2.8, YELLOW)))
    p.add("rm13can", sh("M-14,-20 H12 L14,2 H-16 Z", TEAL, 3.4) + line("M13,-6 L30,-20", INK, 8) + line("M13,-6 L30,-20", TEAL, 3.4) + path("M25,-26 L37,-18 L33,-12 Z", BRASS, 2.8) + line("M-14,-16 q-14,4 -4,16", INK, 4), "0,0")
    p.add("rm13b", line("M100,24 H246", INK, 9) + line("M100,24 H246", "#ff9be0", 4) + "".join(lamp(x, 24, 3, "#ffe0f6", 1.6) for x in range(112, 244, 22)))
    p.add("rm13c", "".join(leaf(x, 14, l, 7, c, t) for x, l, c, t in ((104, 34, "#4f9e54", 170), (120, 46, "#6fc46a", 184), (228, 44, "#6fc46a", 176), (242, 32, "#4f9e54", 192))) + path("M100,208 L94,164 M250,164 L244,206", "none", 3, "#ffe08a"))
    # what grows: 1 medicine, 2 tea, 3 tomatoes, each from small to large
    stem = lambda h: line(f"M0,0 Q-3,{-h / 2} 0,{-h}", INK, 6.5) + line(f"M0,0 Q-3,{-h / 2} 0,{-h}", "#4f9e54", 3)
    p.add("sprout", stem(12) + leaf(0, -10, 15, 5, "#8fd96f", -42) + leaf(0, -10, 15, 5, "#6fc46a", 42), "0,0")
    p.add("plant1", stem(44) + leaf(0, -12, 20, 7, "#6fc46a", -66) + leaf(0, -18, 20, 7, "#8fd96f", 62) + oval(0, -48, 14, 13, "#ffffff", 3.4) + cross(0, -48, 8, RED), "0,0")
    p.add("plant2", stem(38) + "".join(leaf(0, y, l, 8, c, t) for y, l, c, t in ((-8, 24, "#8f5aa8", -70), (-12, 24, "#a86fc4", 68), (-22, 24, "#a86fc4", -48), (-26, 24, "#c97bd1", 46), (-36, 24, "#e0a0e6", 0))), "0,0")
    p.add("plant3", stem(46) + leaf(0, -14, 20, 8, "#4f9e54", -60) + leaf(0, -28, 20, 8, "#6fc46a", 60) + leaf(0, -44, 14, 7, "#8fd96f", -10) + "".join(oval(x, y, 7.5, 7, RED, 3) + oval(x - 2, y - 2, 1.8, 1.8, "#fff") for x, y in ((-10, -26), (9, -16), (8, -40))), "0,0")


def trophy(p):
    def cup(x, y, k, c=BRASS):
        return at(x, y, line("M-9,-24 q-12,0 -8,10 q2,4 8,5 M9,-24 q12,0 8,10 q-2,4 -8,5", INK, 4) + sh("M-10,-28 H10 C10,-12 5,-8 3,-6 V-3 H8 V0 H-8 V-3 H-3 V-6 C-5,-8 -10,-12 -10,-28 Z", c, 3) + star(0, -20, 4.5, "#fff6d0", 0), 0, k)
    p.add("rm14", path("M66,206 Q180,188 292,206 Z", "#b8344a", 3.6) + line("M84,204 Q180,192 276,204", "#ffd76a", 2.4)
          + blk(66, 86, 100, 8, WOOD, 2, 3.5) + blk(66, 138, 100, 8, WOOD, 2, 3.5) + cup(84, 86, 1.0) + cup(114, 86, 1.3, STEEL3) + cup(146, 86, 1.0, COPPER) + cup(88, 138, 1.15, COPPER) + at(120, 138, sh("M-12,0 C-16,-18 -6,-30 2,-28 C14,-26 14,-8 10,0 Z", "#9be564", 3) + path("M-2,-20 l4,6 l4,-6 Z", "#fff", 2) + oval(-4, -16, 2, 2, INK)) + cup(150, 138, .9)
          + sh("M196,206 L202,162 H262 L268,206 Z", "#7a5aa8", 4.5) + path(box(198, 154, 68, 11, 3), BRASS, 4) + path(box(214, 176, 36, 16, 2), "#ffe08a", 3))
    p.add("rm14cup", line("M-26,-68 q-34,-2 -22,26 q6,14 24,16 M26,-68 q34,-2 22,26 q-6,14 -24,16", INK, 11) + line("M-26,-68 q-34,-2 -22,26 q6,14 24,16 M26,-68 q34,-2 22,26 q-6,14 -24,16", BRASS, 5) + sh("M-30,-78 H30 C30,-36 16,-26 8,-20 V-10 H20 V0 H-20 V-10 H-8 V-20 C-16,-26 -30,-36 -30,-78 Z", YELLOW, 4.5, -5, -5) + star(0, -54, 13, "#fff6d0", 3) + shine(-22, -70, 7, 22, .7), "0,0")
    p.add("rm14b", "".join(line(f"M{x},206 V172", INK, 7) + line(f"M{x},206 V174", BRASS, 3) + lamp(x, 170, 5, YELLOW, 2.8) for x in (178, 286)) + line("M178,178 Q232,200 286,178", INK, 7) + line("M178,178 Q232,200 286,178", RED, 3.4))
    p.add("rm14c", path("M190,30 q42,18 84,0 l-10,26 q-32,10 -64,0 Z", "#7a2f9c", 3.6) + line("M196,36 q36,14 72,0", "#ffe08a", 2.4) + star(232, 44, 8, "#ffe08a", 2.4))


def pets(p):
    p.add("rm15", path("M62,206 q6,-12 12,0 q6,-14 12,0 q6,-10 12,0 q6,-14 12,0 q6,-12 12,0 q6,-10 12,0 q6,-14 12,0 q6,-10 12,0 q6,-14 12,0 q6,-12 12,0 q6,-10 12,0 q6,-14 12,0 q6,-10 12,0 q6,-12 12,0 q6,-14 12,0 q6,-10 12,0 q6,-12 12,0 q6,-10 12,0 q6,-12 10,0 Z", "#6fc46a", 3.4)
          + sh("M72,202 V160 L98,136 L124,160 V202 Z", "#ff9bb8", 4.5) + path("M64,164 L98,130 L132,164", "none", 11) + path("M64,164 L98,130 L132,164", "none", 5, RED) + path("M86,202 V182 A12,12 0 0,1 110,182 V202 Z", "#3a2030", 3.4) + at(98, 158, path("M0,5 C-10,-3 -6,-10 0,-5 C6,-10 10,-3 0,5 Z", "#fff", 2.4))
          + line("M256,202 V78", INK, 17) + line("M256,202 V78", "#d9b083", 10) + line("".join(f"M251,{y} l10,5 " for y in range(84, 196, 10)), "#a87a50", 2.4) + blk(226, 128, 60, 9, "#8c7bff", 4, 3.6) + blk(230, 70, 54, 10, "#5ce1ff", 5, 3.6) + line("M284,80 V98", INK, 2.6) + oval(284, 103, 6, 6, YELLOW, 3)
          + sh("M150,202 q2,-12 16,-12 h8 q14,0 16,12 Z", BLUE, 3.6) + path("M154,192 q16,-10 32,0 Z", "#c98e60", 3) + blk(66, 62, 74, 7, WOOD, 2, 3.4) + bottle(80, 62, 13, 26, ORANGE) + at(104, 62, sh("M-8,0 V-18 H8 V0 Z", PINK, 3) + path("M-4,-10 h8", "none", 2.4, "#fff")) + at(126, 62, oval(0, -7, 7, 7, RED, 3) + line("M-6,-8 q6,4 12,0", "#fff", 2)))
    p.add("rm15ball", oval(0, -10, 10, 10, RED, 3.4) + line("M-9,-11 Q0,-4 9,-11 M0,-20 Q5,-10 0,0", "#fff", 2.6), "0,-10")
    p.add("rm15b", cable("M150,30 q30,24 60,0 q30,24 60,0", INK, 1) + "".join(path(f"M{x},{y} l-7,12 h14 Z", c, 2.4) for x, y, c in ((164, 37, RED), (180, 42, YELLOW), (196, 37, GREEN), (224, 37, PINK), (240, 42, "#5ce1ff"), (256, 37, ORANGE))))
    p.add("rm15c", at(196, 128, path("M-24,0 C-30,-34 30,-34 24,0 Z", "#8c7bff", 3.6) + path("M-24,0 h48 l-4,8 h-40 Z", "#ffe08a", 3) + star(0, -14, 7, "#ffe08a", 2)))


def lab(p):
    p.add("rm16", path(box(68, 34, 70, 48, 3), "#27453f", 4) + line("M78,48 h18 M100,48 l6,-6 M100,42 l6,6 M112,45 h16 M78,62 h10 l6,8 l8,-14 M108,66 h18", "#dff6ec", 2.4) + blk(64, 80, 78, 6, WOOD, 2, 3)
          + desk(64, 160, 84, STEEL, True, 9) + flask(80, 151, 34, "#ff8fb8") + flask(106, 151, 26, "#6fd98a") + "".join(blk(122 + i * 8, 131, 6, 20, c, 2.5, 2.4) for i, c in enumerate(("#5ce1ff", YELLOW, RED))) + line("M118,140 H150", INK, 3)
          + sh("M160,206 L166,184 H278 L284,206 Z", "#3f8f90", 4.5) + hazard(166, 196, 112, 10, 3) + sh("M170,46 Q170,30 184,30 H260 Q274,30 274,46 Z", STEEL, 4.5) + pipe("M222,30 V12", "#74f2d6", 9) + "".join(lamp(x, 191, 4, c, 2.2) for x, c in ((184, GREEN), (204, YELLOW), (240, "#5ce1ff"), (260, PINK))))
    p.add("rm16tank", path(box(174, 46, 96, 140, 8), "#d8fff8", 0, more='opacity=".18"') + path(box(174, 46, 96, 140, 8), "none", 4.5) + line("M184,58 V120", "#fff", 6, 'opacity=".55"') + line("M184,130 V142", "#fff", 6, 'opacity=".55"') + "".join(blk(170, y, 104, 8, STEEL, 2, 3.4) for y in (46, 178)))
    p.add("rm16b", at(290, 206, line("M-4,0 V-120", INK, 6) + line("M-4,0 V-120", BRASS, 2.4) + lamp(-4, -126, 8, "#ff9be0", 3)) + pipe("M148,150 q14,0 14,-20 V60 h8", "#ff9be0", 6, 3))
    p.add("rm16c", path(box(170, 42, 104, 148, 10), "none", 3, "#ffe08a") + star(222, 38, 10, "#ffe08a", 3))


def drones(p):
    bay = lambda x, y: path(box(x, y, 64, 46, 8), "#262b4a", 4) + path(box(x + 5, y + 5, 54, 36, 5), "#333a63") + line(f"M{x + 10},{y + 39} H{x + 54}", "#ffd24a", 3)
    p.add("rm17", bay(66, 34) + bay(66, 92) + bay(66, 150) + "".join(lamp(136, y, 4.5, c, 2.6) for y, c in ((58, GREEN), (116, GREEN), (174, YELLOW)))
          + sh("M156,206 V54 Q156,40 170,40 H274 Q288,40 288,54 V206 Z", STEEL2, 5) + hazard(156, 40, 132, 14, 3.5) + path(box(168, 62, 108, 144, 4), "#1b2040", 4) + "".join(line(f"M170,{y} H274", "#343c66", 4) for y in range(80, 206, 20)) + blk(200, 196, 44, 10, IRON, 2, 3.4))
    p.add("drone", blk(-34, -24, 22, 5, STEEL3, 2, 2.6) + blk(12, -24, 22, 5, STEEL3, 2, 2.6) + line("M-23,-20 V-10 M23,-20 V-10", INK, 4) + sh("M-26,-2 C-26,-18 26,-18 26,-2 C26,12 14,16 0,16 C-14,16 -26,12 -26,-2 Z", YELLOW, 4) + oval(4, -1, 9, 9, "#1b2040", 3) + oval(6, -2, 4, 4, "#5ce1ff") + line("M-12,14 l-4,10 M10,14 l4,10", INK, 4), "0,0")
    p.add("rm17b", "".join(tint(71, y, 54, 4, "#5ce1ff", .9, 2) for y in (40, 98, 156)) + lamp(222, 47, 5, RED, 3))
    p.add("rm17c", "".join(path(box(66, y, 64, 46, 8), "none", 2.8, "#ffe08a") for y in (34, 92, 150)) + star(222, 84, 14, "#ffe08a", 3))


def sickbay(p):
    p.add("rm18", blk(66, 36, 62, 58, "#ffffff", 6, 4.5) + cross(97, 65, 16, RED, 3) + line("M66,82 H128", "#b9c4dd", 3) + desk(66, 160, 50, STEEL3, True, 8) + bottle(78, 152, 13, 24, RED) + bottle(94, 152, 12, 20, "#5ce1ff") + at(108, 152, line("M0,0 V-18", INK, 3) + oval(0, -20, 6, 6, PINK, 2.8))
          + blk(146, 176, 136, 10, STEEL, 3, 4) + line("M160,186 L150,206 M160,186 L172,206 M268,186 L258,206 M268,186 L280,206", INK, 5) + blk(148, 162, 132, 16, "#cfeffd", 7, 4) + sh("M244,164 C242,148 278,148 278,164 Z", "#ffffff", 3.4)
          + path(box(138, 34, 30, 44, 2), CREAM, 3) + line("M146,44 h8 M144,52 h12 M147,60 h7 M145,68 h11", INK, 2.4))
    p.add("rm18scan", path("M-30,60 V-6 C-30,-44 30,-44 30,-6 V60", "none", 15) + path("M-30,60 V-6 C-30,-44 30,-44 30,-6 V60", "none", 8, "#ffffff") + path("M-30,60 V-6 C-30,-44 30,-44 30,-6 V60", "none", 2.4, "#74d9ff", 'stroke-dasharray="7 9"') + lamp(0, -34, 6, GREEN), "0,0")
    p.add("rm18b", at(284, 206, line("M-2,0 V-118 h-14", INK, 5) + line("M-2,0 V-118 h-14", STEEL3, 2) + sh("M-24,-118 h16 v24 q-8,8 -16,0 Z", "#ff8fb8", 3)))
    p.add("rm18c", path(box(63, 33, 68, 64, 8), "none", 2.8, "#ffe08a") + at(132, 152, sh("M-9,0 C-13,-18 13,-18 9,0 Z", "#e8fbff", 3) + "".join(oval(x, y, 3.4, 3.4, c, 1.6) for x, y, c in ((-4, -5, RED), (4, -5, YELLOW), (0, -10, GREEN)))))


def air(p):
    p.add("rm19", blk(68, 30, 100, 100, STEEL, 12, 5, True) + oval(118, 80, 41, 41, "#1b2744", 5) + blk(182, 30, 60, 60, STEEL, 9, 4.5) + oval(212, 60, 23, 23, "#1b2744", 4.5)
          + "".join(sh(f"M{x},206 V152 Q{x},138 {x + 15},138 Q{x + 30},138 {x + 30},152 V206 Z", c, 4.5) + blk(x + 9, 128, 12, 11, BRASS, 2, 3.4) + path(box(x + 1.5, 164, 27, 12, 0), "#fff", 2.6) for x, c in ((70, "#5b8def"), (106, "#74d9ff"), (142, "#5b8def")))
          + pipe("M85,128 V116", STEEL3, 7) + pipe("M212,92 V120 q0,10 10,10 h20", "#74d9ff", 11) + at(262, 206, pot(0, 0, 38, 30, "#f3e6c8") + at(0, -32, bush(0, 0, "#6fc46a", 1.5))))
    p.add("rm19fan", "".join(at(0, 0, sh("M-4,-6 C-20,-14 -20,-34 -4,-36 C10,-36 12,-20 5,-6 Z", "#bfe4ff", 3), i * 90) for i in range(4)) + oval(0, 0, 8, 8, BRASS, 3), "0,0")
    p.add("rm19lung", sh("M-26,-20 H26 L30,0 H-30 Z", "#ff9a86", 4) + line("M-27,-10 H27", dk("#ff9a86", .4), 3) + blk(-32, -28, 64, 9, WOOD, 3, 3.6), "0,0")
    p.add("rm19b", "".join(lamp(x, 40, 4, c, 2.4) for x, c in ((252, GREEN), (264, GREEN), (276, YELLOW))) + blk(246, 50, 40, 26, "#1b2744", 4, 3.6) + wave(250, 64, 32, 12, "#74f2d6", 2))
    p.add("rm19c", path(ring(118, 80, 44), "none", 3.4, "#ffe08a") + path(ring(212, 60, 26), "none", 3, "#ffe08a"))


def music(p):
    p.add("rm20", sh("M70,206 V92 Q70,62 104,62 Q138,62 138,92 V206 Z", "#c9493f", 5) + path("M80,120 V94 Q80,74 104,74 Q128,74 128,94 V120 Z", "#ffe08a", 4) + "".join(line(f"M{x},84 V116", c, 5) for x, c in ((90, RED), (99, GREEN), (109, "#5b8def"), (118, PURPLE))) + blk(82, 128, 44, 12, STEEL3, 3, 3.4) + "".join(blk(84 + i * 11, 148, 8, 8, c, 2, 2.4) for i, c in enumerate((YELLOW, PINK, GREEN, "#5ce1ff"))) + path(box(82, 166, 44, 30, 4), "#3a2030", 3.4) + line("M88,172 V190 M96,172 V190 M104,172 V190 M112,172 V190 M120,172 V190", BRASS, 2.4)
          + sh("M250,206 V96 H292 V206 Z", IRON, 4.5) + at(212, 206, line("M-28,0 L-20,-26 M28,0 L20,-26 M-46,0 V-52 M46,0 V-58", INK, 4) + oval(0, -20, 24, 22, "#5b8def", 4.5) + oval(0, -20, 17, 15, CREAM, 3) + star(0, -20, 8, "#ffc83b", 2) + oval(-46, -54, 15, 4, YELLOW, 3) + oval(40, -60, 16, 4, YELLOW, 3) + sh("M-32,-54 h24 v14 h-24 Z", RED, 3.4) + sh("M8,-54 h24 v14 h-24 Z", RED, 3.4)))
    p.add("rm20cone", oval(0, 0, 16, 16, "#262b4a", 4) + oval(0, 0, 9, 9, STEEL, 3) + oval(-2, -2, 3, 3, "#fff"), "0,0")
    p.add("rm20ball", line("M0,-40 V-16", INK, 3) + oval(0, 0, 17, 17, "#b9c4e6", 4) + clip(ring(0, 0, 15), line("M-16,-6 H16 M-16,3 H16 M-7,-16 V16 M3,-16 V16 M11,-16 V16", "#7f8bb0", 2) + '<rect x="-7" y="-6" width="10" height="9" fill="#ffffff"/><rect x="3" y="3" width="8" height="9" fill="#ffb0d9"/><rect x="-16" y="3" width="9" height="9" fill="#9fe8ff"/>'), "0,-40")
    p.add("rm20note", oval(-4, 6, 6, 4.6, "#fff", 2.8) + line("M1,5 V-14 q10,2 9,10", INK, 6) + line("M1,5 V-14 q10,2 9,10", "#fff", 2.4), "0,0")
    p.add("rm20b", at(160, 110, line("M0,-60 L6,-14", INK, 9) + line("M0,-60 L6,-14", WOOD, 4) + sh("M-14,-8 C-18,-24 0,-22 6,-22 C16,-24 22,-10 18,-2 C26,14 16,26 2,24 C-14,24 -20,8 -14,-8 Z", ORANGE, 3.8) + oval(3, 2, 6, 6, INK) + line("M-6,-66 h12", INK, 5)))
    p.add("rm20c", path("M66,206 V92 Q66,58 104,58 Q142,58 142,92 V206", "none", 3.4, "#ffe08a") + star(104, 52, 10, "#ffe08a", 3))


def counter(p):
    awn = "".join(path(f"M{66 + i * 28},26 H{94 + i * 28} L{96 + i * 28.4:.0f},58 q-14,14 -28,0 Z", c, 3) for i, c in enumerate([RED, CREAM] * 4))
    p.add("rm21", blk(74, 84, 208, 7, WOOD, 2, 3.4) + blk(74, 122, 208, 7, WOOD, 2, 3.4) + bottle(88, 84, 12, 22, GREEN) + bottle(104, 84, 12, 18, RED) + crate(120, 62, 26, 22) + books(152, 84, [(8, .8, BLUE), (8, .7, YELLOW), (8, .85, RED)]) + sh("M190,84 q-4,-20 12,-20 q16,0 12,20 Z", "#ffb0d9", 3) + bottle(230, 84, 14, 20, "#5ce1ff") + crate(246, 64, 28, 20, "#8fa0cf")
          + at(94, 122, gear(0, -10, 10, STEEL3, 7, 3)) + crate(112, 102, 30, 20, "#d9803a") + bottle(156, 122, 12, 22, PURPLE) + bottle(172, 122, 12, 18, ORANGE) + sh("M190,122 C188,104 214,104 212,122 Z", "#6fd98a", 3) + books(224, 122, [(9, .8, RED), (9, .9, TEAL), (9, .7, PINK), (9, .8, YELLOW)]) + awn + line("M64,26 H292", INK, 7) + line("M64,26 H292", BRASS, 3))
    p.add("rm21front", sh("M72,206 L78,162 H284 L290,206 Z", WOOD, 4.5) + blk(68, 154, 224, 11, "#e0a66a", 3, 4) + "".join(path(box(x, 174, 44, 22, 3), dk(WOOD, .25), 3) for x in (92, 158, 224)) + star(180, 185, 8, YELLOW, 2.4)
          + sh("M92,154 L96,130 H128 L134,154 Z", TEAL, 4) + path(box(99, 118, 26, 15, 3), "#1b2744", 3.4) + "".join(oval(x, 144, 2.6, 2.6, "#fff", 1.4) for x in (103, 111, 119)) + at(250, 154, sh("M-12,0 C-12,-14 12,-14 12,0 Z", BRASS, 3.2) + oval(0, -13, 3.4, 3.4, INK)) + at(206, 154, line("M-20,-24 H20 M0,-30 V0", INK, 5) + line("M-20,-24 H20 M0,-30 V0", BRASS, 2) + path("M-28,-14 h16 q-2,8 -8,8 q-6,0 -8,-8 Z M12,-14 h16 q-2,8 -8,8 q-6,0 -8,-8 Z", STEEL3, 2.8) + path("M-10,0 h20", "none", 5)))
    p.add("rm21b", "".join(lamp(x, 70, 4, "#ffe9a0", 2.2) for x in range(80, 290, 26)) + cable("M64,66 Q180,76 292,66", INK, .5))
    p.add("rm21c", at(180, 40, path(box(-38, -16, 76, 30, 8), "#2a1a3c", 4) + path(box(-34, -12, 68, 22, 6), "none", 2.6, "#ff9be0") + line("M-25,-8 a5.5,6.5 0 1,0 .1,0 Z M-12,5 V-8 h6 q6,3.5 0,7 h-6 M10,-8 h-8 v13 h8 M2,-2 h7 M17,5 V-8 l10,13 V-8", "#ffe08a", 2.4)))


def observatory(p):
    p.add("rm22", sh("M66,206 V146 H104 V206 Z", WOOD, 4) + line("M68,166 H102 M68,186 H102", dk(WOOD, .4), 3) + "".join(oval(x, y, 2.6, 2.6, BRASS, 1.6) for x in (85,) for y in (156, 176, 196)) + at(85, 146, sh("M-14,0 h28 l-4,-6 h-20 Z", BRASS, 3) + oval(0, -20, 14, 14, "#5b8def", 3.4) + path("M-10,-24 q8,-8 12,0 q-2,8 -8,6 Z M2,-14 q8,-4 8,4 q-6,4 -8,-4 Z", "#6fd98a") + path(ring(0, -20, 18, 5), "none", 2.6, BRASS))
          + at(272, 206, line("M0,0 V-34 M-14,0 L0,-34 L14,0", INK, 7) + line("M0,0 V-34 M-14,0 L0,-34 L14,0", WOOD, 3)))
    p.add("rm22scope", line("M0,54 V0 M-26,60 L0,8 L26,60", INK, 9) + line("M0,54 V0 M-26,60 L0,8 L26,60", WOOD, 4.4) + at(0, 0, sh("M-46,-11 H-6 V11 H-46 Q-52,0 -46,-11 Z", BRASS, 4) + sh("M-6,-16 H40 V16 H-6 Z", "#7a5aa8", 4.5) + sh("M40,-21 H58 V21 H40 Z", BRASS, 4.5) + line("M4,-9 H34", "#d9c4ff", 3) + oval(58, 0, 5, 18, "#bff4ff", 3.4), -32) + oval(0, 2, 7, 7, STEEL3, 3.4), "0,0")
    p.add("rm22b", at(272, 166, lamp(0, -8, 9, YELLOW, 3) + path(ring(0, -8, 20, 7), "none", 2.4, BRASS) + oval(20, -8, 4, 4, "#6fd98a", 2.2) + oval(-16, -12, 3.4, 3.4, "#ff8fb8", 2.2)))
    p.add("rm22c", star(118, 178, 8, "#ffe08a", 2.6) + star(196, 182, 6, "#ffe08a", 2.4) + path("M118,178 L156,192 L196,182", "none", 2, "#ffe08a", 'stroke-dasharray="4 5"'))


def guests(p):
    p.add("rm23", "".join(blk(x, 44, 9, 162, WOOD2, 3, 4) for x in (170, 282)) + blk(174, 96, 112, 13, WOOD, 3, 4) + blk(174, 176, 112, 13, WOOD, 3, 4) + blk(178, 82, 104, 16, CREAM, 6, 3.6) + blk(178, 162, 104, 16, CREAM, 6, 3.6) + path("M180,96 V84 Q210,78 246,84 V98 Z", "#5b8def", 3.4) + path("M180,176 V164 Q210,158 246,164 V178 Z", "#e0557f", 3.4) + sh("M250,84 q0,-12 14,-12 q14,0 14,12 Z", "#ffffff", 3) + sh("M250,164 q0,-12 14,-12 q14,0 14,12 Z", "#ffffff", 3)
          + line("M196,109 V176 M196,126 H174 M196,144 H174 M196,160 H174", INK, 4) + desk(68, 170, 60, WOOD, True, 8) + at(88, 162, sh("M-14,0 C-18,-20 14,-20 10,0 Z", "#ffffff", 3.2) + line("M10,-10 l10,-6", INK, 5) + oval(-2, -16, 2.6, 2.6, RED, 2)) + mug(114, 162, PINK)
          + at(90, 86, path(box(-22, -34, 46, 58, 3), "#8a5a3c", 4) + path(box(-16, -28, 34, 46, 2), "#8fd0ff", 2.6) + path("M-16,10 L-4,-10 L6,4 L12,-4 L18,8 V18 H-16 Z", "#6fc46a", 2.4) + oval(8, -18, 5, 5, YELLOW)) + sh("M136,206 V182 H166 V206 Z", "#c9743f", 3.8) + line("M144,182 v-7 h14 v7", INK, 4) + bolts([(141, 194), (161, 194)], 2.4))
    p.add("rm23b", path("M164,40 H296 V52 H164 Z", "#9c5ad0", 3.6) + "".join(path(f"M{x},52 q6,10 12,0", "#ffd76a", 2.6) for x in range(170, 288, 12)))
    p.add("rm23c", at(140, 206, line("M-4,-24 V-88", INK, 5) + sh("M-24,-86 L-14,-112 H6 L16,-86 Z", "#ffe08a", 3.6)))


def cannon(p):
    p.add("rm24", "".join(sh(f"M{x},206 q-2,-46 12,-52 q14,6 12,52 Z", c, 4) + path(box(x - 1, 186, 26, 7, 0), BRASS, 2.6) for x, c in ((68, RED), (96, "#c9d4e6"), (124, RED))) + sh("M152,206 L176,160 H262 L286,206 Z", IRON, 5) + hazard(160, 196, 118, 10, 3.2) + blk(66, 28, 84, 9, STEEL, 3, 3.6) + "".join(blk(x, 37, 6, 26, STEEL3, 2, 3) for x in (76, 132)) + gauge(108, 60, 15, 60))
    p.add("rm24gun", sh("M-60,-40 H6 V40 H-60 Q-74,40 -74,22 V-22 Q-74,-40 -60,-40 Z", "#b8344a", 5.5, -6, -7) + sh("M6,-32 H92 V32 H6 Z", STEEL, 5.5, -4, -8) + blk(24, -38, 16, 76, STEEL2, 4, 4.5) + blk(62, -38, 16, 76, STEEL2, 4, 4.5) + bolts([(-52, -28), (-52, 28), (-4, -28), (-4, 28)], 3.6) + oval(-34, 0, 18, 18, BRASS, 4.5) + "".join(at(-34, 0, blk(-3, -26, 6, 14, STEEL3, 2, 2.8), i * 90) for i in range(4)) + shine(12, -25, 74, 6, .5), "0,0")
    p.add("rm24b", at(108, 124, path(ring(0, 0, 17), "none", 9) + path(ring(0, 0, 17), "none", 4, RED) + line("M-15,0 H15 M0,-15 V15", INK, 5) + oval(0, 0, 4, 4, BRASS, 2.6)))
    p.add("rm24c", star(218, 180, 11, "#ffe08a", 3) + path("M152,206 L176,160 H262 L286,206", "none", 3, "#ffe08a"))


def pool(p):
    tiles = "".join(path(box(62 + i * 21, 140, 21, 13, 0), c, 2) for i, c in enumerate(["#fff", "#8fe0ff"] * 5 + ["#fff"]))
    p.add("rm25", at(82, 140, line("M0,0 C-2,-34 4,-58 12,-78", INK, 13) + line("M0,0 C-2,-34 4,-58 12,-78", "#b9794a", 7) + "".join(leaf(12, -78, 46, 9, c, t) for t, c in ((-100, "#4f9e54"), (-64, "#6fc46a"), (100, "#4f9e54"), (62, "#6fc46a"), (-20, "#8fd96f"), (22, "#6fc46a"))) + oval(9, -72, 5, 5, "#8a4f2a", 2.6))
          + tiles + sh("M252,140 V96 H258 V140 Z M276,140 V96 H282 V140 Z", STEEL3, 3.4) + blk(196, 90, 92, 8, YELLOW, 3, 4) + line("M254,110 H280 M254,124 H280", INK, 4))
    p.add("rm25rim", path("M58,206 V140 H70 V206 Z M284,206 V140 H296 V206 Z", "#e6eefb", 4))
    p.add("rm25ring", path(ring(0, 0, 20, 8), "none", 13) + path(ring(0, 0, 20, 8), "none", 7, "#ffffff") + path(ring(0, 0, 20, 8), "none", 7, RED, 'stroke-dasharray="12 12"'), "0,0")
    p.add("rm25b", at(160, 140, line("M-20,0 L-12,-18 H16 L30,-34", INK, 8) + line("M-20,0 L-12,-18 H16 L30,-34", "#ff8fb8", 4) + line("M12,-18 L20,0", INK, 5)))
    p.add("rm25c", cable("M62,28 q58,26 116,0 q58,26 114,0", INK, 1) + "".join(lamp(x, y, 6, c, 2.4) for x, y, c in ((84, 40, YELLOW), (112, 44, PINK), (146, 40, GREEN), (208, 40, "#5ce1ff"), (240, 44, ORANGE), (270, 39, YELLOW))))


def make(out):
    p = Page(out, "in_rooms3", "-130 -130 490 420", 0.65)
    for f in (garden, trophy, pets, lab, drones, sickbay, air, music, counter, observatory, guests, cannon, pool):
        f(p)
    p.save()
