"""The ship from the side. One room is 90 by 69 units, and 0, 0 is the middle of the room. White parts get the paint of the ship in the code."""
import inside_wreck  # noqa: F401  it fills the tables of inside_grim first
from inside_grim import *

W, H = 90, 69
WHITE = "#ffffff"
GLASS = "#ffe7a3"


def wall(extra):
    d = box(-45, -34.5, 90, 69, 3)
    return (path(d, "#cfcbd6", 0) + path(box(-45, -34.5, 90, 62, 3), WHITE, 0) + '<g opacity=".5">' + line("M-45,-34.5 H45 M-45,34.5 H45 M-45,-34.5 V34.5 M45,-34.5 V34.5", INK, 2.6) + "</g>"
            + '<g opacity=".42">' + "".join(oval(x, y, 1.9, 1.9, INK) for x in (-39, -13, 13, 39) for y in (-29, 28)) + extra + "</g>")


def glow_win(x, y, r, c=GLASS, frame=STEEL):
    return oval(x, y, r + 5, r + 5, INK) + oval(x, y, r + 3, r + 3, frame) + oval(x - .8, y - .8, r + 2, r + 2, lt(frame, .3)) + oval(x, y, r, r, c, 3) + f'<ellipse cx="{x - r * .3}" cy="{y - r * .35}" rx="{r * .3}" ry="{r * .22}" fill="#fff" opacity=".9"/>'


def glow_box(x, y, w, h, c=GLASS, frame=STEEL, r=5):
    return blk(x - 4, y - 4, w + 8, h + 8, frame, r + 2, 3.4) + path(box(x, y, w, h, r - 1), c, 2.8) + f'<path d="M{x + 3},{y + 3} H{x + w * .5} L{x + w * .25},{y + h - 3} H{x + 3} Z" fill="#fff" opacity=".45"/>'


def make(out):
    p = Page(out, "side", "-110 -110 230 200", 0.7)
    p.add("sd_wall0", wall(line("M-45,6 H45 M4,-34 V6", INK, 1.8)), "0,0")
    p.add("sd_wall1", wall(line("M-20,-34 V34 M22,-34 V34", INK, 1.8) + path("M-45,16 h20 q-3,10 -9,7 q-5,9 -11,3 Z", "#b5562f")), "0,0")
    p.add("sd_wall2", wall(line("M-45,-12 H45 M-10,-12 V34", INK, 1.8) + path("M12,-34 h24 q-3,11 -10,7 q-6,8 -14,-1 Z", "#b5562f")), "0,0")
    p.add("sd_bare", path(box(-45, -34.5, 90, 69, 3), "#39426e", 0) + line("M-45,-34 L45,34 M45,-34 L-45,34 M-45,0 H45 M0,-34 V34", INK, 8) + line("M-45,-34 L45,34 M45,-34 L-45,34 M-45,0 H45 M0,-34 V34", STEEL2, 4) + path(box(-34, -26, 40, 30, 2), "#a5795a", 3) + line("M-32,-16 H4 M-32,-6 H4", dk("#a5795a"), 2.4) + bolts([(-30, -22), (2, -22), (-30, 0), (2, 0)], 1.6) + path(box(8, 6, 28, 22, 2), "#8f98b5", 3), "0,0")
    p.add("sd_patch0", at(0, 0, blk(-15, -11, 30, 22, "#c98e60", 3, 3) + bolts([(-11, -7), (11, -7), (-11, 7), (11, 7)], 1.7), -6), "0,0")
    p.add("sd_patch1", at(0, 0, blk(-11, -13, 22, 26, "#9fb0c9", 3, 3) + bolts([(-7, -9), (7, -9), (-7, 9), (7, 9)], 1.7), 8), "0,0")
    # the ends of the hull, white
    p.add("sd_nose", sh("M0,-36 C46,-34 78,-10 82,14 C82,28 60,35 0,36 Z", WHITE, 5, -6, -7, k=.22) + line("M22,-30 V33 M50,-18 V28", "#b9b4c4", 2.4) + "".join(oval(x, y, 2, 2, INK) for x, y in ((9, -26), (9, 26), (36, 26), (66, 20))), "0,0")
    p.add("sd_glass", sh("M4,-26 C34,-24 58,-10 64,6 H10 Q4,6 4,0 Z", "#8fe4ff", 4.6, -4, -5) + line("M34,-20 V6", INK, 4) + path("M9,-20 C18,-20 24,-19 28,-17 L18,2 H9 Z", "#fff", 0, more='opacity=".5"') + f'<path d="M36,-14 L58,4 H44 Z" fill="{GLASS}" opacity=".7"/>', "0,0")
    p.add("sd_tail", sh("M0,-36 C-26,-34 -34,-16 -34,0 C-34,18 -26,34 0,36 Z", WHITE, 5, -4, -6, k=.22) + line("M-14,-30 V31", "#b9b4c4", 2.4), "0,0")
    p.add("sd_nozzle", sh("M0,-13 L-14,-15 L-38,-25 V25 L-14,15 L0,13 Z", COPPER, 4.6, -3, -6) + line("M-14,-15 V15 M-26,-20 V20", INK, 3.4) + sh(ring(-38, 0, 7, 24), "#4a2b2a", 4) + oval(-39, 0, 3.4, 15, ORANGE), "0,0")
    p.add("sd_leg", line("M0,-6 L-9,20 M0,-6 L10,20", INK, 11) + line("M0,-6 L-9,20 M0,-6 L10,20", STEEL, 5) + blk(-9, -14, 20, 16, STEEL2, 4, 4) + sh("M-24,34 Q-22,20 0,20 Q22,20 26,34 Z", YELLOW, 4) + line("M-10,24 l-5,9 M4,22 l-2,11 M16,25 l1,8", INK, 3.4), "0,0")
    p.add("sd_hook", "", "0,0")
    p.add("sd_bag", "", "0,0")
    p.add("sd_door", blk(-17, -30, 38, 62, STEEL, 8, 4) + path(box(-11, -24, 26, 56, 6), "#ffd98a", 3.4) + path(box(-11, -24, 26, 14, 6), "#fff4cf", 0) + oval(2, -37, 5, 5, RED, 3.4) + line("M-3,-37 a5,5 0 0,1 5,-5", "#fff", 1.6), "0,0")
    p.add("sd_ramp", sh("M-12,-2 L6,-4 L62,30 V35 H44 Z", STEEL, 4.4) + line("M8,4 l-6,5 M20,11 l-6,6 M32,18 l-6,6 M44,25 l-6,6", INK, 3) + line("M4,-6 V-22 L56,10 V26", INK, 6) + line("M4,-6 V-22 L56,10 V26", YELLOW, 2.6), "0,0")
    p.add("sd_cap", sh("M-46,2 L-40,-9 H40 L46,2 Z", WHITE, 4, -3, -3, k=.25) + bolts([(-28, -3), (0, -3), (28, -3)], 1.6), "0,0")
    p.add("sd_belly", sh("M-46,-2 H46 L38,10 H-38 Z", "#565f85", 4, -3, -3) + bolts([(-28, 3), (0, 3), (28, 3)], 1.6), "0,0")

    # what each room shows on the wall
    w = {}
    w[0] = glow_win(-16, -2, 13, "#9fe8ff") + scr(12, -12, 26, 20, "#6fd98a", wave(17, 0, 16, 8, "#6fd98a", 2, 2))
    w[1] = vent(-34, -22, 30, 40, 4, STEEL) + gear(20, 0, 19, ORANGE, 8, 3.6) + pipe("M-34,26 H34", COPPER, 6, 2.6)
    w[2] = blk(-34, -24, 68, 50, WOOD, 4, 4) + hazard(-34, 14, 68, 10, 3, 9) + line("M0,-22 V14 M-28,-10 H-6 M6,-10 H28", INK, 3.4) + oval(-8, 4, 2.4, 2.4, YELLOW, 2) + oval(8, 4, 2.4, 2.4, YELLOW, 2)
    w[3] = glow_box(-28, -18, 24, 30, "#ffd27a", BLUE) + path("M-28,-18 h9 q-1,16 -9,20 Z M-4,-18 h-9 q1,16 9,20 Z", "#ff8f6b", 2.4) + glow_win(20, -3, 11)
    w[4] = blk(-32, -22, 44, 42, STEEL2, 4, 4) + "".join(line(f"M-28,{y} H8", INK, 2.6) for y in (-13, -5, 3, 11)) + at(29, 0, line("M0,18 V-6", INK, 9) + line("M0,18 V-6", YELLOW, 4) + path("M-10,-8 a10,10 0 1,1 20,0 l-5,-6 h-10 Z", STEEL3, 3.4))
    w[5] = sh("M-28,-20 H28 V8 C28,22 10,28 0,32 C-10,28 -28,22 -28,8 Z", RED, 4) + star(0, 2, 15, YELLOW, 3.4)
    w[6] = oval(0, 0, 25, 25, "#1b2744", 4.4) + path(ring(0, 0, 18), "none", 3, "#7fc4ff") + path(ring(0, 0, 11), "#bfe4ff", 3) + bolts([(-22, -22), (22, -22), (-22, 22), (22, 22)], 3, BRASS)
    w[7] = oval(0, 0, 22, 22, STEEL, 4.4) + oval(-1, -1, 14, 14, ORANGE, 3.6) + blk(4, -11, 38, 9, STEEL3, 3, 3.6) + blk(4, 3, 38, 9, STEEL3, 3, 3.6)
    w[8] = blk(-38, -28, 36, 26, STEEL, 3, 3.6, True) + blk(2, -28, 36, 26, STEEL3, 3, 3.6, True) + blk(-38, 2, 36, 26, STEEL3, 3, 3.6, True) + blk(2, 2, 36, 26, STEEL, 3, 3.6, True)
    w[9] = oval(0, 0, 26, 26, "#2a1f4a", 4.4) + path(ring(0, 0, 21, 9), "none", 3, "#b9a8ff") + at(0, 0, path(ring(0, 0, 21, 9), "none", 3, "#8ce8ff"), 60) + at(0, 0, path(ring(0, 0, 21, 9), "none", 3, "#ff9be0"), 120) + star(0, 0, 9, "#fff2a8", 2.8)
    w[10] = sh("M-26,-18 H26 L14,2 H-14 Z", GREEN, 4) + path("M-12,4 H12 L22,30 H-22 Z", "#a8ffcb", 0, more='opacity=".7"') + line("M-12,4 L-22,30 M12,4 L22,30", INK, 3) + oval(0, -9, 5, 5, "#fff", 3)
    w[11] = oval(0, 0, 24, 24, "#0f3a34", 4.4) + path(ring(0, 0, 15), "none", 2, "#5cf5a8") + path("M0,0 L20,-10 A22,22 0 0,1 21,6 Z", "#5cf5a8", 0, more='opacity=".7"') + line("M0,-22 V22 M-22,0 H22", "#5cf5a8", 1.6) + oval(8, -10, 3, 3, "#fff")
    w[12] = glow_box(-30, -16, 34, 26, "#ffcf8a", COPPER) + sh("M10,-16 h22 l-3,10 h-16 Z", CREAM, 3.4) + path("M-22,4 q5,-12 10,0 M-10,4 q5,-12 10,0", "none", 2.6) + line("M21,0 V22", INK, 5)
    w[13] = glow_box(-34, -20, 68, 40, "#bff5c0", STEEL) + at(-18, 20, bush(0, 0, "#4f9e54", .72)) + at(2, 20, bush(0, 0, "#6fc46a", .86)) + at(20, 20, bush(0, 0, "#3f8f5a", .7)) + line("M-10,-20 V20 M12,-20 V20", INK, 3) + oval(4, -4, 4, 4, RED, 2.4)
    w[14] = glow_box(-24, -22, 48, 42, "#fff0b8", BRASS) + star(0, 0, 15, YELLOW, 3.6)
    w[15] = glow_win(0, -2, 20, "#ffd9ec", PINK) + oval(-9, -18, 6, 7, "#b98561", 2.8) + oval(9, -18, 6, 7, "#b98561", 2.8) + oval(0, 0, 15, 13, "#d9a47a", 3) + oval(-5, -2, 2.4, 3, INK) + oval(5, -2, 2.4, 3, INK) + oval(0, 4, 3, 2, INK)
    w[16] = blk(-26, -26, 52, 9, STEEL, 3, 3.6) + blk(-26, 18, 52, 9, STEEL, 3, 3.6) + path(box(-19, -17, 38, 35, 3), "#74f2d6", 3.6) + "".join(oval(x, y, r, r, "#fff", 0, 'opacity=".8"') for x, y, r in ((-8, 8, 3), (4, -2, 4), (10, 10, 2.4), (-4, -9, 2.4)))
    w[17] = blk(-34, -22, 68, 44, "#1b2744", 5, 4.4) + hazard(-34, -22, 68, 9, 3, 9) + sh("M-14,8 q14,-16 28,0 l-5,8 h-18 Z", YELLOW, 3.6) + line("M-22,-2 h16 M6,-2 h16", STEEL3, 3.4) + oval(0, 7, 4, 4, "#5ce1ff", 2.6)
    w[18] = blk(-24, -24, 48, 48, "#ffffff", 9, 4) + cross(0, 0, 15, RED)
    w[19] = blk(-28, -26, 56, 52, STEEL2, 8, 4) + oval(0, 0, 21, 21, "#1b2744", 3.6) + "".join(at(0, 0, path("M0,-3 C8,-10 8,-17 0,-19 C-6,-15 -5,-8 0,-3 Z", "#d5f2ff", 2.8), t) for t in (0, 90, 180, 270)) + oval(0, 0, 4.4, 4.4, YELLOW, 2.8)
    w[20] = blk(-30, -25, 38, 50, "#6d3a86", 6, 4) + oval(-11, -10, 9, 9, "#2a1a3c", 3) + oval(-11, -10, 3.4, 3.4, "#ff9be0") + oval(-11, 11, 12, 12, "#2a1a3c", 3) + oval(-11, 11, 4.6, 4.6, "#ff9be0") + line("M22,14 V-14 l12,-5 V9", INK, 7) + oval(18, 15, 6, 5, YELLOW, 3) + oval(30, 10, 6, 5, YELLOW, 3) + line("M22,14 V-14 l12,-5 V9", YELLOW, 2.6)
    w[21] = glow_box(-30, -6, 60, 26, "#ffe1b0", WOOD) + "".join(path(f"M{-38 + i * 15.2:.1f},-24 h15.2 v14 q-7.6,9 -15.2,0 Z", "#ff6f9a" if i % 2 == 0 else "#fff4f8", 3) for i in range(5)) + "".join(oval(x, 12, 5, 6, c, 2.6) for x, c in ((-18, GREEN), (-2, ORANGE), (14, "#5ce1ff")))
    w[22] = glow_win(0, 0, 21, "#4a3fa8", BRASS) + star(-6, -5, 6, "#fff", 0) + star(8, 4, 5, YELLOW, 0) + oval(4, -10, 1.6, 1.6, "#fff") + oval(-9, 8, 1.8, 1.8, "#fff") + line("M-6,-5 L8,4", "#fff", 1.4)
    w[23] = glow_box(-24, -20, 48, 28, "#ffd98a", "#d98c5f") + path("M-24,-20 h15 q-2,20 -15,24 Z M24,-20 h-15 q2,20 15,24 Z", "#e0a63f", 2.6) + blk(-28, 12, 56, 11, WOOD, 3, 3.4) + "".join(at(x, 13, leaf(0, 0, 12, 5, GREEN, t, 2.4) + oval(t * .25, -12, 4, 4, c, 2.4)) for x, t, c in ((-16, -14, RED), (0, 8, YELLOW), (16, 14, PINK)))
    w[24] = oval(-14, 0, 24, 24, IRON, 4.6) + oval(-14, 0, 14, 14, RED, 4) + blk(-10, -13, 62, 26, STEEL, 6, 4.6) + blk(44, -17, 14, 34, STEEL2, 5, 4.6) + hazard(6, -13, 18, 26, 3, 8)
    w[25] = glow_box(-37, -20, 74, 42, "#bff0ff", TEAL) + path("M-37,0 q9,-6 18,0 t18,0 t18,0 t20,0 V22 H-37 Z", "#3fb6e8", 2.6) + sh("M2,-2 q2,-10 12,-8 l6,3 l-6,3 q8,8 -4,9 h-10 q-6,-4 2,-7 Z", YELLOW, 2.8) + oval(-20, -8, 6, 6, "#fff", 3)
    for i, d in w.items():
        p.add(f"sr{i}", d, "0,0")

    # what stands on the roof, with its foot at 0, 0
    t = {}
    t[6] = line("M0,2 V-18", INK, 9) + line("M0,2 V-18", STEEL, 4) + oval(0, -24, 11, 11, "#bfe4ff", 4) + path(ring(0, -24, 17, 6), "none", 3, "#7fc4ff")
    t[7] = blk(-18, -8, 36, 12, STEEL2, 4, 4) + sh("M-15,-8 C-15,-30 15,-30 15,-8 Z", ORANGE, 4.4) + blk(8, -24, 34, 8, STEEL3, 3, 3.6) + blk(8, -14, 34, 8, STEEL3, 3, 3.6)
    t[9] = line("M0,2 V-10", INK, 10) + path(ring(0, -28, 20), "none", 9) + path(ring(0, -28, 20), "none", 4, "#b9a8ff") + star(0, -28, 9, "#fff2a8", 3)
    t[11] = line("M0,2 V-18", INK, 8) + line("M0,2 V-18", STEEL, 3.6) + at(0, -24, sh("M-20,-12 C-18,12 18,12 20,-12 Z", "#e4e9f7", 4.4) + line("M0,-2 V-20", INK, 4) + oval(0, -22, 4, 4, RED, 3), 28)
    t[12] = blk(-9, -26, 18, 28, COPPER, 3, 4) + sh("M-15,-26 L0,-38 L15,-26 Z", STEEL, 4)
    t[13] = sh("M-40,2 C-40,-46 40,-46 40,2 Z", "#c8f7dc", 4.6, -5, -6) + at(-18, 0, bush(0, 0, "#4f9e54", .7)) + at(4, 0, bush(0, 0, "#6fc46a", .95)) + at(23, 0, bush(0, 0, "#3f8f5a", .62)) + line("M-22,-30 V2 M0,-34 V2 M22,-30 V2", INK, 2.6) + path("M-32,-10 C-30,-24 -22,-30 -14,-32", "none", 4, "#ffffff") + blk(-43, -2, 86, 7, STEEL, 3, 3.6)
    t[14] = line("M0,2 V-12", INK, 7) + star(0, -26, 16, YELLOW, 4)
    t[19] = blk(-20, -14, 40, 16, STEEL, 4, 4) + "".join(oval(x, -16, 7, 4, "#1b2744", 3.4) for x in (-10, 10))
    t[20] = line("M0,2 V-10", INK, 7) + sh("M-6,-8 L22,-28 V4 Z", "#c97bd1", 4.4) + oval(23, -12, 6, 16, "#5a2f70", 4)
    t[22] = sh("M-28,2 C-28,-34 28,-34 28,2 Z", "#8c7bff", 4.6, -5, -5) + path("M-4,-26 C6,-26 10,-10 10,2 H-6 Z", "#1b1840", 3) + at(4, -16, blk(-5, -5, 38, 11, BRASS, 3, 4) + blk(28, -8, 8, 17, BRASS, 3, 4), -32)
    t[24] = blk(-24, -8, 48, 12, IRON, 4, 4.4) + sh("M-20,-8 C-20,-36 20,-36 20,-8 Z", RED, 4.6) + at(8, -20, blk(0, -9, 56, 18, STEEL, 5, 4.6) + blk(50, -13, 13, 26, STEEL2, 4, 4.6), -12)
    t[25] = line("M-24,2 V-26 M-24,-26 H4", INK, 7) + line("M-24,2 V-26 M-24,-26 H4", YELLOW, 3) + blk(-4, -31, 26, 7, "#5ce1ff", 3, 3.4) + at(26, 0, line("M0,2 V-30", INK, 5) + sh("M-20,-26 C-14,-44 14,-44 20,-26 Q10,-31 0,-26 Q-10,-31 -20,-26 Z", RED, 4))
    for i, d in t.items():
        p.add(f"st{i}", d, "0,0")
    p.save()
