"""What stands in the rooms of the ship, part one. A room is 300 by 230, its floor is at 206, and the ladder takes x 14 to 58."""
from inside_grim import *


def desk(x, y, w, c=WOOD, legs=True, h=8):
    out = ""
    if legs:
        out += blk(x + 5, y, 9, 206 - y, dk(c, .15), 2, 3.5) + blk(x + w - 14, y, 9, 206 - y, dk(c, .15), 2, 3.5)
    return out + blk(x, y - h, w, h, c, 3, 3.5)


def mug(x, y, c=RED):
    return line(f"M{x + 6},{y - 9} q8,0 7,5 q0,4 -7,3", INK, 3) + blk(x - 6, y - 13, 12, 13, c, 2.5, 2.8)


ROUND = ((1, 0), (.7, .7), (0, 1), (-.7, .7), (-1, 0), (-.7, -.7), (0, -1), (.7, -.7))


def cockpit(p):
    keys = "".join(oval(x, 148 - (x - 200) * .16, 3.6, 3.2, c, 1.8) for x, c in zip(range(202, 284, 11), [RED, YELLOW, GREEN, "#5ce1ff", RED, YELLOW, "#ffffff", ORANGE]))
    p.add("rm0", sh("M184,206 L190,160 Q191,150 200,148 L284,132 Q292,131 292,140 V206 Z", "#5f6fae", 4) + sh("M186,162 L190,150 L286,126 Q292,125 292,130 V142 Z", "#93a3dc", 4, -2, -3) + keys
          + scr(206, 160, 38, 28, "#5ce1ff", wave(212, 175, 26, 12, "#5ce1ff")) + scr(250, 154, 36, 34, GREEN, "".join(path(box(256 + i * 6, 180 - h, 4, h, 0), GREEN) for i, h in enumerate((8, 14, 11, 18)))) + hazard(190, 194, 101, 9, 3)
          + line("M210,146 L204,124", INK, 6) + line("M210,146 L204,124", STEEL3, 2.5) + lamp(203, 120, 6, RED) + line("M224,142 L222,122", INK, 6) + line("M224,142 L222,122", STEEL3, 2.5) + lamp(221, 118, 6, YELLOW)
          + scr(66, 66, 40, 34, YELLOW, path("M74,92 l8,-14 l6,8 l4,-5 l8,11 Z", YELLOW) + oval(96, 78, 3, 3, "#fff")) + line("M86,24 V66", INK, 5) + line("M262,14 q-4,14 0,22 M262,14 q8,16 5,30", INK, 2.4)
          + at(260, 42, blk(-6, -6, 12, 12, "#ffffff", 3, 2.6) + oval(-1, -1, 1.8, 1.8, INK), 14) + at(268, 50, blk(-6, -6, 12, 12, "#ffffff", 3, 2.6) + oval(-1, -1, 1.8, 1.8, INK), -10))
    p.add("rm0chair", blk(-6, 26, 12, 24, STEEL2, 2, 3.5) + sh("M-24,50 H24 L18,42 H-18 Z", STEEL, 3.5) + sh("M-34,-40 C-36,-52 -18,-54 -16,-42 L-10,14 H22 Q30,14 28,26 H-20 Q-28,26 -29,16 Z", "#c9493f", 4) + line("M-27,-36 L-21,12 M-14,20 H18", "#ff9a86", 2.6) + line("M-2,2 H20", INK, 7) + line("M-2,2 H20", STEEL3, 3), "0,50")
    p.add("rm0wheel", line("M0,0 L-16,14", INK, 8) + line("M0,0 L-16,14", STEEL, 3.6) + at(0, 0, path(ring(0, 0, 8, 19), "none", 10) + path(ring(0, 0, 8, 19), "none", 4.5, "#ffd76a") + lamp(0, 0, 4, RED, 2.5), 20), "0,0")
    p.add("rm0b", scr(66, 108, 40, 30, "#ff8fb8", wave(72, 124, 28, 10, "#ff8fb8", 2)) + line("M86,100 V108", INK, 5) + blk(236, 118, 26, 10, STEEL2, 3, 3) + "".join(lamp(x, 122, 3, c, 1.6) for x, c in ((242, GREEN), (249, YELLOW), (256, RED))))
    p.add("rm0c", line("M116,24 H284", INK, 7) + line("M116,24 H284", "#ffe08a", 3) + at(140, 152, path("M-14,8 H14 L10,16 H-10 Z", BRASS, 3) + oval(0, -8, 13, 13, "#74f2d6", 0, 'opacity=".5"') + path(ring(0, -8, 13, 5), "none", 2, "#bffcf0") + path(ring(0, -8, 13), "none", 2, "#bffcf0")))


def engine(p):
    p.add("rm1", pipe("M104,70 V12", COPPER, 14) + pipe("M250,80 V40 q0,-10 -10,-10 H190 V12", COPPER, 11) + blk(100, 172, 34, 34, IRON, 3) + blk(220, 172, 34, 34, IRON, 3)
          + sh("M112,52 H242 Q276,56 276,114 Q276,172 242,176 H112 Q78,172 78,114 Q78,56 112,52 Z", "#e0703f", 5, -7, -8) + line("M112,55 Q96,114 112,173 M242,55 Q258,114 242,173", INK, 4) + bolts([(x, y) for x in (104, 250) for y in (70, 92, 114, 136, 158)], 3)
          + oval(177, 114, 55, 55, STEEL2, 5) + bolts([(177 + 48 * cx, 114 + 48 * cy) for cx, cy in ROUND], 3) + oval(177, 114, 41, 41, "#2a1430", 4.5)
          + shine(120, 60, 34, 7, .4) + gauge(264, 64, 14, -40) + gauge(284, 92, 11, 50) + hazard(140, 178, 74, 10, 3) + blk(150, 188, 54, 18, IRON, 2) + line("M158,194 H196 M158,200 H196", ORANGE, 3) + sh("M64,206 L68,184 H86 L90,206 Z", STEEL, 3.5) + line("M68,186 q9,-14 18,0", INK, 3) + path("M70,186 q8,-7 14,0 Z", "#2b2b3a", 2))
    p.add("rm1rotor", "".join(at(0, 0, sh("M-5,-8 C-14,-20 -10,-36 6,-37 C16,-30 10,-16 5,-8 Z", STEEL3, 3), i * 60) for i in range(6)) + oval(0, 0, 11, 11, BRASS, 3.5) + oval(-3, -3, 3, 3, "#fff3c0"), "0,0")
    p.add("rm1piston", blk(-5, 0, 10, 34, STEEL3, 2, 3.2) + blk(-14, -12, 28, 15, BRASS, 4, 3.5), "0,0")
    p.add("rm1b", pipe("M88,40 H62 V170 H84", "#5ce1ff", 8, 3.5) + blk(56, 90, 14, 34, STEEL, 4, 3.5) + "".join(lamp(63, y, 3, "#bff4ff", 1.6) for y in (98, 107, 116)))
    p.add("rm1c", "".join(sh(f"M{x},50 L{x + 7},26 H{x + 15} L{x + 22},50 Z", BRASS, 3.5) for x in (124, 154, 184, 214)) + path(ring(177, 114, 58), "none", 4, "#ffe08a"))


def hold(p):
    """The racks. The boxes come from the code."""
    def rack(c, c2):
        out_ = "".join(path(box(x, 26, 9, 180, 1), c2, 3.5) for x in (66, 172, 281)) + line("M75,92 L172,146 M181,146 L281,92", INK, 5) + line("M75,92 L172,146 M181,146 L281,92", c2, 2)
        return out_ + "".join(blk(62, y, 231, 9, c, 2, 3.5) for y in (80, 140)) + bolts([(x, y) for x in (70, 176, 285) for y in (84, 144)], 2.2)
    p.add("rm2", rack(COPPER, "#7d4c34"))
    p.add("rm2b", rack("#8fa0cf", "#4a5590") + hazard(62, 80, 231, 9, 3.2, 9) + "".join(lamp(x, 34, 4, GREEN, 2.4) for x in (70, 176, 285)))
    p.add("rm2c", rack("#e8c15a", "#8f6a2c") + line("M62,30 H293", INK, 9) + line("M62,30 H293", STEEL3, 4) + "".join(lamp(x, 84, 3.4, "#5ce1ff", 2) for x in range(80, 290, 18)))
    p.add("crate0", crate(-21, -38, 42, 38, "#c98e60"), "0,0")
    p.add("crate1", crate(-21, -34, 42, 34, "#8fa0cf", cross=False) + path(box(-13, -24, 26, 14, 2), CREAM, 2), "0,0")
    p.add("crate2", sh("M-18,-40 H18 Q23,-20 18,0 H-18 Q-23,-20 -18,-40 Z", "#d9803a", 3.5) + line("M-20,-30 H20 M-21,-20 H21 M-20,-10 H20", dk("#d9803a", .45), 2.6), "0,0")
    p.add("rm2hook", line("M0,-60 V0", INK, 5) + blk(-10, -8, 20, 14, YELLOW, 3, 3) + line("M0,6 v8 q0,10 10,8 q6,-2 5,-9", INK, 7) + line("M0,6 v8 q0,10 10,8 q6,-2 5,-9", STEEL3, 3), "0,0")


def cabin(p):
    quilt = "".join(path(box(152 + i * 17, 158 + j * 15, 17, 15, 0), [RED, YELLOW, TEAL, "#5b8def", PINK][(i * 2 + j) % 5]) for i in range(7) for j in range(3))
    p.add("rm3", blk(280, 126, 12, 80, WOOD2, 4) + blk(140, 150, 10, 56, WOOD2, 4) + blk(146, 184, 140, 16, WOOD, 3) + blk(148, 164, 136, 22, CREAM, 8) + sh("M246,166 C244,146 282,146 282,166 Z", "#ffffff", 3.5)
          + desk(70, 172, 52, WOOD) + mug(84, 164) + line("M108,164 V146", INK, 5) + sh("M94,148 L101,130 H117 L124,148 Z", "#ffe08a", 3.5)
          + blk(66, 84, 78, 8, WOOD, 2, 3.5) + books(70, 84, [(9, 1, RED), (8, .85, TEAL), (10, .95, YELLOW), (7, .8, "#5b8def")]) + at(124, 84, sh("M-8,0 C-10,-20 -4,-30 0,-34 C4,-30 10,-20 8,0 Z", "#ffffff", 3) + path("M-8,-4 L-15,2 L-8,3 Z M8,-4 L15,2 L8,3 Z", RED, 2.6) + oval(0, -18, 3.4, 3.4, "#5ce1ff", 2))
          + at(100, 34, path(box(-22, -8, 44, 36, 2), "#28356e", 3) + star(-8, 6, 8, YELLOW, 0) + oval(10, 14, 6, 6, "#ff8fb8") + path(ring(10, 14, 11, 3), "none", 1.8, "#fff"), -3) + sh("M66,206 q2,-9 12,-8 q8,0 10,8 Z", PINK, 3) + sh("M92,206 q2,-9 12,-8 q8,0 10,8 Z", PINK, 3))
    d = "M150,186 V170 Q152,156 170,157 H238 Q246,158 246,170 V194 Q200,204 150,196 Z"
    p.add("rm3quilt", clip(d, quilt) + path(d, "none", 4) + line("M160,164 q30,-5 70,-1", "#fff", 3, 'opacity=".5"'))
    p.add("rm3star", line("M0,-40 V-8", INK, 2.4) + star(0, 2, 12, YELLOW, 3), "0,-40")
    p.add("rm3b", path("M176,40 q10,40 -4,72 h16 q12,-30 6,-72 Z M276,40 q-10,40 4,72 h-14 q-12,-30 -8,-72 Z", "#e0557f", 3.5) + line("M170,38 H284", INK, 7) + line("M170,38 H284", BRASS, 3) + path("M120,206 Q180,196 262,206 Z", "#9c5ad0", 3) + line("M134,204 Q180,199 248,204", "#ffd76a", 2.2))
    p.add("rm3c", sh("M138,150 C146,122 284,122 292,128 L292,140 C270,134 160,136 150,152 Z", "#5b8def", 4) + "".join(lamp(x, y, 4, c, 2) for x, y, c in ((160, 148, YELLOW), (180, 143, PINK), (200, 140, GREEN), (228, 139, "#5ce1ff"), (250, 139, YELLOW), (272, 140, PINK))))


def workshop(p):
    tools = path("M84,40 l5,30 h-6 Z", STEEL3, 2.6) + path(box(83, 70, 8, 16, 3), RED, 2.6) + line("M108,42 V84", INK, 8) + line("M108,46 V82", WOOD, 3.6) + blk(98, 38, 22, 11, STEEL, 3, 3) + line("M134,46 V82", INK, 8) + line("M134,46 V82", STEEL3, 4) + path("M126,44 a9,9 0 1,1 16,0 l-4,-6 h-8 Z", STEEL3, 2.8) + path("M150,40 L170,48 L168,56 L148,52 Z M150,52 l-3,30 h8 l1,-28", "#ffb02e", 2.8)
    p.add("rm4", path(box(72, 30, 112, 64, 4), "#7a4f3a", 4) + '<g opacity=".3">' + "".join(oval(x, y, 1.6, 1.6, INK) for x in range(80, 182, 11) for y in range(38, 92, 11)) + "</g>" + tools
          + desk(66, 146, 156, WOOD, True, 11) + blk(80, 150, 60, 30, "#c9493f", 3, 3.5) + line("M88,158 H132 M88,170 H132", INK, 2.6) + blk(104, 156, 12, 4, BRASS, 2, 2) + blk(104, 168, 12, 4, BRASS, 2, 2)
          + sh("M70,135 V122 H84 V128 H98 V122 H110 V135 Z", STEEL, 3.5) + line("M62,128 H72", INK, 5) + gear(136, 126, 11, BRASS, 8, 3) + blk(150, 124, 30, 11, "#5b8def", 3, 3) + blk(186, 118, 12, 17, RED, 2, 3) + line("M192,118 v-7 l9,-4", INK, 3)
          + sh("M236,206 L242,176 H234 Q230,166 240,164 H292 V176 H280 L286,206 Z", IRON, 4) + shine(244, 166, 40, 3, .5) + blk(150, 196, 40, 10, STEEL2, 2, 3) + at(204, 206, sh("M-10,0 L-8,-18 H8 L10,0 Z", "#6fd98a", 3)))
    p.add("rm4wheel", oval(0, 0, 20, 20, "#a7a2b8", 4) + oval(0, 0, 13, 13, "#8d87a2") + line("M-9,-12 L-4,-5 M10,8 L5,3 M10,-10 L5,-4", "#d9d5e6", 3) + oval(0, 0, 4.5, 4.5, BRASS, 2.8), "0,0")
    p.add("rm4arm", line("M0,0 L-24,30 L-6,62", INK, 17) + line("M0,0 L-24,30 L-6,62", "#ffb02e", 9) + oval(-24, 30, 9, 9, STEEL, 3.5) + oval(0, 0, 11, 11, STEEL2, 3.5) + path("M-12,60 L2,58 L-2,74 L-6,78 Z", STEEL3, 3), "0,0")
    p.add("rm4b", blk(196, 34, 30, 16, STEEL, 3, 3.5) + blk(204, 50, 14, 40, STEEL3, 2, 3.2) + path("M207,90 h8 l-4,16 Z", BRASS, 2.8) + line("M226,40 L240,34", INK, 4) + lamp(242, 33, 4, RED, 2.4) + hazard(66, 146, 156, 6, 2.6, 7))
    p.add("rm4c", blk(238, 92, 52, 8, BRASS, 3, 3.4) + line("M242,100 V160 M286,100 V160", INK, 5) + path("M246,160 L252,104 H276 L282,160 Z", "#5ce1ff", 0, more='opacity=".3"') + path("M254,150 l10,-24 l10,24 Z", "none", 2.6, "#bff4ff") + path(ring(264, 140, 16, 5), "none", 2.2, "#bff4ff"))


def armoury(p):
    """The weapons on the wall come from the code."""
    p.add("rm5", path(box(70, 28, 142, 96, 6), "#3b3157", 4) + "".join(line(f"M{x},{y} h10", INK, 6) + line(f"M{x},{y} h10", BRASS, 2.6) for y in (54, 84, 112) for x in (84, 122, 154, 190)) + tint(74, 32, 134, 6, "#ff9a86", .5)
          + sh("M224,206 V40 Q224,28 236,28 H280 Q292,28 292,40 V206 Z", "#b8443f", 4.5) + line("M258,30 V204", INK, 4) + "".join(path(box(x, y, 16, 4, 2), INK) for x in (234, 266) for y in (46, 54, 62)) + blk(250, 112, 6, 20, BRASS, 2, 2.6) + blk(261, 112, 6, 20, BRASS, 2, 2.6) + star(241, 90, 9, YELLOW, 2.4) + star(276, 90, 9, YELLOW, 2.4)
          + crate(70, 176, 48, 30, "#7f9a4f") + crate(122, 182, 40, 24, "#c98e60") + "".join(path(f"M{x},176 v-10 q4,-9 8,0 v10 Z", BRASS, 2.6) for x in (76, 88, 100)))
    p.add("rm5b", hazard(70, 124, 142, 8, 3) + "".join(line(f"M{x},14 V20", INK, 4) + sh(f"M{x - 9},27 L{x - 5},18 H{x + 5} L{x + 9},27 Z", STEEL3, 3) for x in (100, 141, 182)))
    p.add("rm5c", path(box(66, 24, 150, 104, 8), "none", 7) + path(box(66, 24, 150, 104, 8), "none", 3, "#ffd76a") + at(141, 24, star(0, 0, 13, "#ffe08a", 3)))
    p.add("rm5dummy", line("M0,0 V-30", INK, 9) + line("M0,0 V-30", WOOD, 4) + line("M-18,0 H18", INK, 6) + sh("M-18,-32 C-26,-60 -14,-72 0,-72 C14,-72 26,-60 18,-32 Z", "#e8cf9a", 3.5) + path(ring(0, -52, 13), RED, 2.6) + oval(0, -52, 7.5, 7.5, "#fff") + oval(0, -52, 3.4, 3.4, RED) + sh(ring(0, -84, 13, 12), "#e8cf9a", 3.5) + line("M-7,-88 l5,5 m0,-5 l-5,5 M3,-88 l5,5 m0,-5 l-5,5 M-4,-77 h9", INK, 2), "0,0")


def shield(p):
    p.add("rm6", sh("M126,206 C126,170 150,160 178,160 C206,160 232,170 232,206 Z", "#5b7fd0", 4.5) + hazard(128, 196, 103, 10, 3) + "".join(sh(f"M{x},206 V96 Q{x},84 {x + 12},84 Q{x + 24},84 {x + 24},96 V206 Z", STEEL, 4) + "".join(line(f"M{x + 1},{y} H{x + 23}", INK, 7) + line(f"M{x + 1},{y} H{x + 23}", COPPER, 3.4) for y in range(110, 190, 13)) + lamp(x + 12, 78, 10, "#bfe4ff") for x in (72, 262)) + sh("M150,12 H208 L198,34 H160 Z", STEEL2, 4) + lamp(179, 38, 6, "#7fc4ff") + gauge(150, 184, 9, -20) + gauge(208, 184, 9, 40))
    p.add("rm6ring", path(ring(0, 0, 58, 17), "none", 10) + path(ring(0, 0, 58, 17), "none", 4.6, "#ffd76a") + lamp(-58, 0, 6, "#ffffff") + lamp(58, 0, 6, "#ffffff"), "0,0")
    p.add("rm6b", "".join(lamp(x, 52, 5, "#7fc4ff", 2.6) for x in (84, 274)) + cable("M84,68 C100,30 140,30 158,24", "#7fc4ff", 3) + cable("M274,68 C258,30 220,30 200,24", "#7fc4ff", 3))
    p.add("rm6c", path("M126,206 C126,170 150,160 178,160 C206,160 232,170 232,206", "none", 3, "#ffe08a") + star(179, 172, 9, "#ffe08a", 2.6) + "".join(path(box(x, 90, 24, 6, 2), "#ffe08a", 2.6) for x in (72, 262)))


def make(out):
    p = Page(out, "in_rooms1", "-130 -130 490 420", 0.65)
    for f in (cockpit, engine, hold, cabin, workshop, armoury, shield):
        f(p)
    p.save()
