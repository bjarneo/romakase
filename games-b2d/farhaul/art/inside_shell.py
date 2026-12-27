"""The hull, the walls, the windows, the lamps and the ladders of the ship, seen from the side."""
from inside_grim import *


def make(out):
    p = Page(out, "in_shell", "-130 -130 490 420", 0.65)
    # ---- the wall: seams, rivets and dents over a colour that the code paints
    def seams(op=.32):
        s = f'<g opacity="{op}">' + line("M8,58 H292 M8,150 H292 M98,14 V58 M204,14 V58 M150,58 V150 M62,150 V206 M238,150 V206 M246,58 V150", INK, 2.6) + "</g>"
        return s + '<g opacity=".16">' + line("M10,61 H290 M10,153 H290 M101,16 V56 M207,16 V56 M153,62 V148 M65,154 V204 M241,154 V204 M249,62 V148", "#fff", 2) + "</g>"
    def dots(op=.35):
        return f'<g opacity="{op}">' + "".join(oval(x, y, 2, 2, INK) + oval(x - .6, y - .8, .9, .9, "#fff") for x, y in ((18, 24), (90, 24), (108, 24), (196, 24), (214, 24), (282, 24), (18, 68), (142, 68), (160, 68), (238, 68), (256, 68), (282, 68), (18, 140), (142, 140), (160, 140), (238, 140), (282, 140), (72, 196), (228, 196), (282, 196), (18, 196), (72, 160), (228, 160), (282, 160))) + "</g>"
    dent = '<g opacity=".28">' + line("M112,84 q14,8 6,26 M190,126 l12,-8 M34,96 q10,-10 22,-4 M262,96 q8,12 2,26", INK, 2.6) + line("M115,88 q12,8 5,24 M192,129 l12,-8", "#fff", 1.6) + "</g>"
    patch = at(196, 92, path(box(0, 0, 38, 28, 3), "#8a5a44", 0, more='opacity=".75"') + path(box(0, 0, 38, 28, 3), "none", 2.4, more='opacity=".6"') + bolts([(6, 6), (32, 6), (6, 22), (32, 22)], 1.8), -5)
    rust = '<g opacity=".3">' + "".join(path(d, "#b5562f") for d in ("M8,150 h34 q-4,14 -10,10 q-4,16 -10,6 q-6,14 -14,2 Z", "M246,58 h30 q-3,14 -9,8 q-4,14 -10,4 q-6,8 -11,-2 Z")) + "</g>"
    p.add("wall1", seams() + dots() + dent + patch + rust)
    p.add("wall2", seams(.26) + dots(.3) + tint(8, 150, 284, 56, "#fff", .10, 0) + tint(8, 146, 284, 7, "#fff", .32, 0) + '<g opacity=".12">' + "".join(path(f"M{x},206 L{x + 28},153 H{x + 42} L{x + 14},206 Z", "#fff") for x in range(12, 270, 44)) + "</g>")
    p.add("wall3", seams(.2) + dots(.3) + tint(8, 146, 284, 60, "#fff", .14, 0) + tint(8, 142, 284, 5, "#ffe08a", .95, 0) + tint(8, 149, 284, 2, "#ffe08a", .6, 0) + tint(8, 56, 284, 4, "#ffe08a", .75, 0)
          + '<g opacity=".22">' + "".join(path(f"M{x},196 l16,-20 l16,20 l-16,-9 Z", "#ffe9a8") for x in range(20, 270, 40)) + "</g>")
    # an empty place: bare plates, open cables and the chalk drawing
    chalk = line("M118,150 V92 H214 V150 Z M110,96 L166,60 L222,96 M150,150 V120 H178 V150 M130,108 h12 v12 h-12 Z M190,108 h12 v12 h-12 Z", "#dfe6f5", 3.2, 'opacity=".75" stroke-dasharray="26 3"')
    p.add("bare", '<g opacity=".55">' + line("M8,58 H292 M8,150 H292 M98,14 V206 M204,14 V206", INK, 4) + line("M8,58 L98,150 M204,150 L292,58 M98,150 L62,206 M204,58 L292,14", INK, 3) + "</g>" + dots(.5) + patch + rust + chalk
          + cable("M250,12 C252,50 236,60 246,88 C252,104 262,98 262,112", RED) + cable("M262,12 C270,40 258,56 272,76", YELLOW) + oval(262, 114, 3.4, 3.4, YELLOW, 2))
    p.add("bare_box", crate(0, -34, 44, 34, "#a5795a") + crate(48, -26, 32, 26, "#8f98b5", cross=False) + sh("M8,-34 q14,-22 30,0 Z", "#d9b98a", 3) + line("M60,-26 v-14 l10,-6", INK, 3.5))

    # ---- windows: the hole shows what is outside
    def hole(d_out, d_in, c, extra=""):
        return f'<path d="{d_out} {d_in}" fill="{dk(c, .3)}" fill-rule="evenodd"/>' + f'<g transform="translate(-2,-2)"><path d="{d_out} {d_in}" fill="{c}" fill-rule="evenodd"/></g>' + path(d_out, "none", 4) + path(d_in, "none", 4.5) + extra
    r = 27
    ringbolts = bolts([(-33, -33), (33, -33), (-33, 33), (33, 33)], 2.8)
    glass = line(f"M{-r + 9},-4 A{r - 8},{r - 8} 0 0,1 -5,{-r + 9}", "#fff", 4, 'opacity=".5"')
    p.add("win", hole(box(-42, -42, 84, 84, 14), ring(0, 0, r), STEEL) + line("M-36,-30 V26 M-28,-37 H24", STEEL3, 2.5) + path(ring(0, 0, r + 5), "none", 1.6, more='opacity=".5"') + ringbolts + glass)
    p.add("win_gold", hole(box(-42, -42, 84, 84, 26), ring(0, 0, r), BRASS) + line("M-34,-24 A42,42 0 0,1 -20,-36", "#fff3c0", 3) + path(ring(0, 0, r + 5), "none", 1.8, "#8a5a1f") + bolts([(0, -36), (0, 36), (-36, 0), (36, 0)], 2.8, "#fff0b0") + glass)
    w, h = 176, 98
    inner = f"M20,0 H{w - 6} Q{w},0 {w},6 V{h - 8} Q{w},{h} {w - 8},{h} H8 Q0,{h} 2,{h - 10} Z"
    p.add("win_big", hole(box(-10, -10, w + 18, h + 20, 14), inner, STEEL) + line(f"M{w * .56:.0f},0 L{w * .5:.0f},{h}", INK, 11) + line(f"M{w * .56:.0f},0 L{w * .5:.0f},{h}", STEEL, 5) + line(f"M26,14 L16,{h - 40} M40,12 L34,34", "#fff", 5, 'opacity=".45"') + bolts([(-3, 10), (-3, h + 2), (w * .3, h + 5), (w * .75, h + 5), (w + 2, h + 4)], 2.6))
    w, h = 190, 128
    dome = f"M0,{h} V70 C4,24 50,0 {w / 2},0 C{w - 50},0 {w - 4},24 {w},70 V{h} Z"
    p.add("win_dome", hole(f"M-10,{h + 10} V-8 H{w + 10} V{h + 10} Z", dome, PURPLE) + line(f"M{w / 2},0 V{h} M0,76 H{w} M{w * .22:.0f},22 L{w * .26:.0f},{h} M{w * .78:.0f},22 L{w * .74:.0f},{h}", INK, 7) + line(f"M{w / 2},0 V{h} M0,76 H{w} M{w * .22:.0f},22 L{w * .26:.0f},{h} M{w * .78:.0f},22 L{w * .74:.0f},{h}", "#c9b4ff", 2.6) + line("M16,64 C20,40 34,26 50,18", "#fff", 5, 'opacity=".5"') + bolts([(-3, 0), (w + 3, 0), (-3, 60), (w + 3, 60), (-3, h), (w + 3, h)], 2.6))
    w, h = 200, 92
    p.add("win_glass", hole(box(-9, -9, w + 18, h + 18, 8), box(0, 0, w, h, 4), "#5fae7a") + line(f"M50,0 V{h} M100,0 V{h} M150,0 V{h} M0,46 H{w}", INK, 7.5) + line(f"M50,0 V{h} M100,0 V{h} M150,0 V{h} M0,46 H{w}", "#8fe0a8", 3) + line("M10,34 L24,10 M22,36 L34,16 M112,34 L126,10", "#fff", 4, 'opacity=".45"'))

    # ---- lamps
    p.add("lamp1", line("M0,-6 V8", INK, 4) + sh("M-16,18 C-16,4 16,4 16,18 Z", STEEL2, 3.5, -2, -2) + path("M-12,18 H12 C10,28 -10,28 -12,18 Z", "#ffe9a0", 3.5))
    p.add("lamp2", blk(-34, 0, 68, 12, STEEL, 4, 3.5) + path(box(-29, 9, 58, 8, 4), "#fff3c4", 3.2))
    p.add("lamp3", line("M-18,-4 L-22,12 M18,-4 L22,12", INK, 3.5) + sh("M-38,20 C-34,6 34,6 38,20 Z", BRASS, 3.5, -2, -2) + path("M-34,20 H34 C30,30 -30,30 -34,20 Z", "#fff6d0", 3.5) + oval(0, 6, 4, 4, "#fff0b0", 2.6))
    p.add("siren", blk(-14, -4, 28, 8, STEEL2, 3, 3.5) + path("M-10,4 H10 V12 A10,10 0 0,1 -10,12 Z", "#ff4f4f", 3.5) + line("M-5,7 V13", "#ffd0d0", 3))

    # ---- the ladder and the hatch
    rungs = "".join(f"M-15,{y} H15 " for y in range(16, 230, 21))
    p.add("ladder", line("M-15,-14 V222 M15,-14 V222", INK, 9) + line(rungs, INK, 8) + line(rungs, "#ffd76a", 3.6) + line("M-15,-14 V222 M15,-14 V222", YELLOW, 4.4) + line("M-16.4,-14 V222 M13.6,-14 V222", "#fff0b8", 1.4))
    p.add("ladder0", line("M-15,60 V206 M15,60 V206", INK, 9) + line("".join(f"M-15,{y} H15 " for y in range(76, 204, 21)), INK, 8) + line("".join(f"M-15,{y} H15 " for y in range(76, 204, 21)), "#c9b26a", 3.6) + line("M-15,60 V206 M15,60 V206", "#c9a03b", 4.4))
    p.add("hatch", path(box(-24, 0, 48, 24, 2), "#14142a", 3.5) + hazard(-28, -3, 7, 30, 2.6, 6) + hazard(21, -3, 7, 30, 2.6, 6))

    # ---- the floor with what runs in it, and the wall between two rooms
    slab = path("M-2,0 H302 V24 H-2 Z", STEEL2) + path("M-2,0 H302 V7 H-2 Z", STEEL3) + path("M-2,7 H302 V10 H-2 Z", STEEL) + path("M-2,15 H302 V24 H-2 Z", "#2b3054")
    slab += line("M-2,19.5 H60 q8,0 8,-3 H190 q6,0 6,3 H302", COPPER, 3.4) + line("M-2,22 H110 q6,0 6,-4 H302", "#5ce1ff", 1.8, 'opacity=".7"') + "".join(path(box(x, 8.6, 9, 6.6, 1.5), "#2b3054", 1.6) for x in range(20, 300, 40)) + bolts([(x, 3.6) for x in range(12, 300, 46)], 1.7)
    p.add("slab", slab + line("M-2,0 H302 M-2,24 H302", INK, 3.6))
    p.add("wall_top", path("M-9,8 H9 V62 H-9 Z", STEEL2) + path("M-9,8 H-3 V62 H-9 Z", STEEL) + line("M-9,8 V62 M9,8 V62", INK, 3.6) + blk(-14, 58, 28, 10, STEEL, 3, 3.5) + bolts([(0, 22), (0, 40)], 2) + oval(0, 63, 2.6, 2.6, "#9be564", 1.6))
    p.add("wall_foot", blk(-7, 198, 14, 10, YELLOW, 2, 3))
    p.add("wall_end", path("M-10,0 H10 V230 H-10 Z", STEEL2) + path("M-10,0 H-3 V230 H-10 Z", STEEL) + line("M-10,0 V230 M10,0 V230", INK, 3.6) + bolts([(2, y) for y in range(20, 230, 38)], 2.2))
    p.add("ceil_pipe", pipe("M8,20 H120 q10,0 10,8 v2 q0,8 10,8 H292", COPPER, 7, 3) + "".join(blk(x, 13, 9, 14, BRASS, 2, 3) for x in (40, 92)) + blk(200, 31, 9, 14, BRASS, 2, 3))
    p.add("ceil_cable", cable("M8,16 q40,20 84,2 q50,22 104,0 q46,18 96,0", "#e0483f", 2.6) + cable("M8,20 q60,24 120,2 q60,26 164,-2", "#5ce1ff", 2.2))

    # ---- the hull: white parts, which the code paints in the colour of the ship
    W, W2, W3 = "#ffffff", "#c4c4cf", "#8d8d9c"
    p.add("nose", path("M-6,-30 C70,-26 120,40 128,115 C120,186 70,236 -6,250 Z", W2, 6) + path("M-6,-30 C66,-24 110,40 116,104 C60,120 30,100 -6,110 Z", W) + line("M20,-24 C70,30 76,180 20,246", W3, 4) + path("M-6,-30 C70,-26 120,40 128,115 C120,186 70,236 -6,250 Z", "none", 6) + bolts([(8, y) for y in range(-10, 240, 36)], 3, "#fff"))
    p.add("rivet", oval(0, 0, 4.2, 4.2, "#fff", 2.4) + oval(1, 1, 2.4, 2.4, "#c4c4cf"))
    p.add("nozzle", sh("M10,-52 L-30,-44 C-40,-20 -40,20 -30,44 L10,52 Z", STEEL2, 5, -5, -5) + sh("M-28,-46 L-74,-60 C-88,-24 -88,24 -74,60 L-28,46 C-36,20 -36,-20 -28,-46 Z", COPPER, 5, -5, -6) + path("M-74,-60 C-62,-26 -62,26 -74,60 C-88,24 -88,-24 -74,-60 Z", "#3a2030", 4.5) + line("M-48,-50 C-58,-20 -58,20 -48,50", dk(COPPER, .4), 4) + bolts([(-6, -36), (-6, 0), (-6, 36)], 3))
    p.add("skirt", path("M0,0 H60 L52,16 H8 Z", W2, 4.5) + path("M4,2 H56 L54,7 H6 Z", W))
    p.add("leg", line("M-14,0 L8,58 M14,0 L-2,40", INK, 15) + line("M-14,0 L8,58 M14,0 L-2,40", STEEL, 7) + sh("M-26,76 L-20,58 H34 L42,76 Z", STEEL2, 5) + hazard(-12, 60, 40, 8, 2.6, 7))
    # ---- small things for the place of the ladder on the highest deck
    p.add("strip0", blk(-13, -58, 26, 46, RED, 9, 4) + blk(-6, -70, 12, 12, IRON, 2, 3.4) + line("M5,-66 q16,2 12,22 l-2,8", INK, 5) + path(box(-8, -44, 16, 14, 2), CREAM, 2.4) + path("M0,-42 q7,8 0,10 q-7,-2 0,-10 Z", ORANGE) + line("M-15,-10 H15", INK, 5) + path(box(-12, -104, 24, 20, 3), YELLOW, 3) + line("M0,-100 V-92 M0,-88 v.1", INK, 3.4), "0,0")
    p.add("strip1", pot(0, 0, 34, 30, "#5b8def") + line("M0,-32 V-70", INK, 6) + line("M0,-32 V-70", "#4f9e54", 3) + at(0, -34, bush(0, 0, "#6fc46a", .95)) + at(0, -62, bush(0, 0, "#8fd96f", .8)), "0,0")
    p.add("strip2", line("M8,0 L-6,-108", INK, 8) + line("M8,0 L-6,-108", WOOD, 3.6) + path("M-2,-14 L18,-18 L24,2 L0,4 Z", YELLOW, 3.4) + line("M4,-8 L6,0 M12,-10 L15,0", dk(YELLOW, .4), 2.4) + sh("M-22,-24 H2 L-2,0 H-18 Z", STEEL3, 3.6) + line("M-20,-24 q10,-16 20,0", INK, 3), "0,0")
    p.add("strip3", line("M-16,-120 H16", INK, 6) + line("M-16,-120 H16", BRASS, 2.6) + sh("M-13,-116 H13 L20,-52 H-20 Z", ORANGE, 4) + line("M0,-114 V-54 M-14,-84 H-4 M4,-84 H14", dk(ORANGE, .4), 3) + sh("M-14,0 V-16 H-2 V-6 H4 V0 Z M4,0 V-16 H14 V-6 H20 V0 Z", IRON, 3.4), "0,0")
    p.save()
