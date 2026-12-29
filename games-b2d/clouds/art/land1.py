"""Trees and things of the hills, the savanna, the village and the desert. Each part stands on 0,0."""
from kit import *


def crown(s, name, base, dark, lite, x=0, y=0, rx=60, ry=48, n=11, seed=1, more="", w=5):
    s.part(name, s.toon(fluff(x, y, rx, ry, n, seed), base, low(y + ry * .28, dark, .75, 8) + "".join(dot(x + dx * rx, y + dy * ry, rx * .2, ry * .13, lite) for dx, dy in ((-.45, -.5), (.1, -.72), (-.7, -.05), (.42, -.32))) + more, w))


def trunk(s, name, base, dark, h=70, w=13, arms=True, more=""):
    d = f"M{-w * 1.6},2 Q{-w * .8},-8 {-w * .7},{-h} L{w * .7},{-h} Q{w * .8},-8 {w * 1.6},2 Q0,8 {-w * 1.6},2 Z"
    g = ""
    if arms:
        for q, k in ((INK, 14), (base, 6)):
            g += line(f"M0,{-h * .55} L{-w * 1.8},{-h * .95} M0,{-h * .7} L{w * 1.7},{-h * 1.08}", q, k)
    s.part(name, g + s.toon(d, base, side(w * .1, dark, .8), W) + more)


def common(s):
    # A tree that waits for rain.
    pts = "M0,-40 C-4,-70 -26,-76 -40,-100 M-16,-78 C-20,-92 -14,-104 -18,-116 M0,-56 C6,-80 24,-84 36,-112 M18,-84 C30,-86 40,-84 50,-92 M0,-56 C-2,-84 4,-100 2,-126"
    s.part("dead", line(pts, INK, 14) + line(pts, "#a5795a", 6) + s.toon("M-20,2 Q-9,-8 -8,-62 L8,-62 Q9,-8 20,2 Q0,8 -20,2 Z", "#a5795a", side(2, "#7f573f", .8), W))
    s.part("rock", s.toon(blob([(-34, -6), (-26, -28), (-4, -36), (22, -26), (34, -6), (0, 4)]), "#b9a08c", low(-12, "#947c6c", .8), W) + dot(-10, -26, 8, 4, "#d8c6b4"))
    s.part("bush", s.toon(fluff(0, -20, 36, 20, 9, 4), "#5cb85a", low(-14, "#3f9148", .8) + dot(-14, -28, 7, 4, "#9adf78") + dot(8, -32, 7, 4, "#9adf78"), W))
    s.part("berry", s.toon(fluff(0, -20, 34, 20, 9, 7), "#4aa85c", low(-14, "#358048", .8) + "".join(dot(x, y, 4.4, 4.4, "#ff5a78", INK, 2.4) for x, y in ((-18, -22), (-4, -30), (12, -20), (20, -30), (-2, -14))), W))


def hills(s):
    trunk(s, "trunk", "#a8704a", "#7a4a35")
    crown(s, "oak", "#62be54", "#3f9a48", "#a8e47a", 0, -34, 62, 46, 11, 3)
    crown(s, "apple", "#62be54", "#3f9a48", "#a8e47a", 0, -40, 78, 56, 13, 5, "".join(dot(x, y, 9, 9, "#ff4f5e", INK, 3) + shine(x - 3, y - 3, 2.6, 1.6, 0, .9) for x, y in ((-44, -40), (-14, -62), (22, -44), (48, -30), (-22, -16), (18, -10), (52, -58))))
    crown(s, "blossom", "#ffb3cf", "#ee7fae", "#ffe4ef", 0, -34, 58, 44, 11, 8)
    # The windmill: a tower and its sails.
    s.part("mill", s.toon("M-46,0 L-32,-128 H32 L46,0 Q0,10 -46,0 Z", "#fff3dc", side(10, "#e2c9a4", .8) + path("M-60,-40 H60 V-32 H-60 Z M-60,-88 H60 V-81 H-60 Z", "#d8b48a"), 5) + s.toon("M-42,-124 C-40,-168 40,-168 42,-124 Q0,-114 -42,-124 Z", "#e8605a", low(-132, "#b8433f"), 5)
           + s.toon("M-15,0 V-28 C-15,-44 15,-44 15,-28 V2 Z", "#8a5a3c", "", W) + dot(0, -72, 10, 10, "#7ac8f0", INK, W))
    sail = s.toon("M6,-14 H30 V-104 H6 Z", "#ffffff", line("M6,-36 H30 M6,-58 H30 M6,-80 H30", "#d8cfc0", 3), W) + line("M0,0 V-108", INK, 10) + line("M0,0 V-106", "#a8704a", 4)
    s.part("sails", "".join(at(0, 0, sail, i * 90) for i in range(4)) + dot(0, 0, 9, 9, "#ffd23c", INK, 4))
    s.part("kite", line("M0,42 C-10,58 10,66 0,82 C-8,94 6,100 2,112", INK, 4) + "".join(at(x, y, s.toon("M0,0 L-11,-7 V7 Z M0,0 L11,-7 V7 Z", "#ffd23c", "", 2.6)) for x, y in ((3, 62), (-2, 88))) + s.toon("M0,-50 L36,-6 L0,46 L-36,-6 Z", "#ff6f61", path("M0,-60 L50,-6 H0 Z", "#ffd23c") + path("M0,-6 H-50 L0,60 Z", "#5ab4f0"), W) + line("M0,-50 V46 M-36,-6 H36", INK, 3))
    s.part("carrot", s.toon(leaf(0, -4, -120, 26, 7), "#5cc26a", "", 3.4) + s.toon(leaf(0, -4, -90, 32, 7), "#6fd07c", "", 3.4) + s.toon(leaf(0, -4, -60, 26, 7), "#5cc26a", "", 3.4) + s.toon("M-12,0 Q0,-12 12,0 V4 H-12 Z", "#ff8f3c", "", 3.4))
    s.part("puddle", s.toon(ell(0, 0, 62, 21), "#58bdf0", low(5, "#3a94d8") + dot(-22, -7, 16, 4, "#c4ecff"), 3.4))
    s.part("mud", s.toon(ell(0, 0, 70, 24), "#9a6648", low(6, "#7a4c36") + dot(-24, -8, 18, 4, "#c99878"), 3.4))
    s.part("crack", s.toon(ell(0, 0, 66, 21), "#c08a50", line("M-50,-4 L-20,2 L-6,-10 L22,-4 L54,-8 M-20,2 L-14,16 M22,-4 L16,14", "#8a5a34", 3.4), 0) + path(ell(0, 0, 66, 21), "none", "#8a5a34", 3.4))
    s.part("pond", s.toon(ell(0, 0, 92, 34), "#58bdf0", low(8, "#3a94d8") + dot(-34, -12, 22, 5, "#c4ecff"), 4) + s.toon("M40,4 A20,8 0 1 1 58,12 L48,6 Z", "#5cc26a", "", 3) + s.toon("M-60,12 A16,6 0 1 1 -46,18 L-52,13 Z", "#5cc26a", "", 3) + s.toon(star_(50, -2, 10, 6, .5), "#ffb3cf", "", 2.4))


def savanna(s):
    s.part("acacia", line("M0,0 C-2,-30 -4,-50 -30,-84 M-2,-44 C6,-62 20,-70 34,-90", INK, 19) + line("M0,0 C-2,-30 -4,-50 -30,-84 M-2,-44 C6,-62 20,-70 34,-90", "#a8704a", 11))
    d = blob([(-104, -88), (-84, -112), (-40, -124), (0, -132), (48, -124), (88, -108), (104, -86), (50, -78), (0, -84), (-50, -78)])
    s.part("acacia_c", s.toon(d, "#86b84a", low(-94, "#5f9438", .8, 4) + "".join(dot(x, y, 16, 4, "#c0dc78") for x, y in ((-52, -112), (4, -122), (52, -112))), 5))
    s.part("baobab", line("M-20,-90 L-52,-130 M-4,-96 L-10,-140 M14,-94 L40,-134 M-44,-120 L-70,-124 M34,-124 L58,-122", INK, 16) + line("M-20,-90 L-52,-130 M-4,-96 L-10,-140 M14,-94 L40,-134 M-44,-120 L-70,-124 M34,-124 L58,-122", "#b98a6c", 8)
           + s.toon("M-40,2 C-28,-20 -44,-70 -34,-100 Q0,-114 30,-100 C42,-70 28,-20 40,2 Q0,12 -40,2 Z", "#b98a6c", side(8, "#93674f", .8), 5))
    s.part("baobab_c", "".join(s.toon(fluff(x, y, r, r * .62, 8, i + 2), "#9ac24e", low(y + 2, "#6f9c3a", .8, 3) + dot(x - 8, y - 9, 8, 3.4, "#d2e486"), W) for i, (x, y, r) in enumerate(((-62, -136, 26), (52, -138, 27), (-8, -154, 32)))))
    s.part("tub", s.toon("M-74,-20 L-62,6 H62 L74,-20 Z", "#58bdf0", "", 0) + s.toon(ell(0, 0, 104, 34), "#58bdf0", low(8, "#3a94d8") + dot(-52, -12, 24, 5, "#c4ecff"), 4))
    s.part("hill", s.toon("M-34,2 C-30,-34 -22,-62 -8,-76 C4,-84 14,-66 16,-52 C26,-46 32,-20 34,2 Q0,10 -34,2 Z", "#c97a4a", side(6, "#a25a34", .8) + dot(-6, -44, 5, 7, "#5c2f2a") + dot(10, -20, 6, 8, "#5c2f2a"), W))


def village(s):
    def house(name, wall, shade, roof, rdark, w=62, h=62, top=46, door="#8a5a3c", smoke=True):
        g = ""
        if smoke:
            g += s.toon(box(w * .3, -h - top - 8, 20, 40, 3), "#b98a7a", "", W)
        g += s.toon(f"M{-w},0 V{-h} H{w} V0 Z", wall, side(w * .35, shade, .7), 5)
        g += s.toon(f"M{-w - 14},{-h + 6} L{-w * .55},{-h - top} H{w * .55} L{w + 14},{-h + 6} Z", roof, "".join(line(f"M{-w - 20},{-h + 6 - i * 15} H{w + 20}", rdark, 4) for i in range(4)), 5)
        g += s.toon("M-14,0 V-26 C-14,-42 14,-42 14,-26 V0 Z", door, "", W) + dot(7, -16, 2.4, fill="#ffd23c")
        for x in (-w * .62, w * .62):
            g += s.toon(box(x - 11, -44, 22, 22, 4), "#ffe08a", line(f"M{x},-44 V-22 M{x - 11},-33 H{x + 11}", INK, 2.6), 3.4)
        s.part(name, g)
    house("house0", "#fff0dc", "#e0c4a4", "#e86a5a", "#c24c42")
    house("house1", "#ffe0a8", "#e0b878", "#5a9ac8", "#40789e", 54, 70, 40, "#c2503f")
    house("house2", "#f4d4c8", "#d6a898", "#8a70b8", "#6a5494", 66, 56, 52, "#3f7a8c")
    s.part("watermill", s.toon("M-56,0 V-84 H56 V0 Z", "#e8d0b0", side(20, "#c8a880", .7) + line("M-60,-24 H60 M-60,-50 H60", "#c8a880", 3), 5) + s.toon("M-70,-78 L0,-136 L70,-78 Z", "#c97a4a", line("M-70,-92 H70 M-50,-108 H50", "#a25a34", 4), 5) + dot(0, -62, 11, 11, "#ffe08a", INK, W))
    spoke = line("M0,0 V-46", INK, 9) + line("M0,0 V-44", "#a8704a", 4) + s.toon(box(-12, -56, 24, 12, 3), "#c98a5a", "", 3.4)
    s.part("wheel", path(ell(0, 0, 38, 38), "none", INK, 13) + path(ell(0, 0, 38, 38), "none", "#a8704a", 6) + "".join(at(0, 0, spoke, i * 45) for i in range(8)) + dot(0, 0, 8, 8, "#ffd23c", INK, W))
    s.part("poles", line("M-100,0 V-104 M100,0 V-104", INK, 13) + line("M-100,0 V-104 M100,0 V-104", "#a8704a", 6) + line("M-100,-100 Q0,-84 100,-100", INK, 4))
    s.part("shirt", s.toon("M-20,0 H20 L34,16 L24,26 L18,20 V48 H-18 V20 L-24,26 L-34,16 Z", "#5ab4f0", line("M-20,26 H20 M-20,38 H20", "#ffffff", 5), W))
    s.part("sock", s.toon("M-9,0 H9 V22 L22,34 Q24,44 12,44 H0 Q-9,42 -9,32 Z", "#ff8fa8", path("M-12,8 H12 V16 H-12 Z", "#ffffff"), W))
    s.part("cloth", s.toon("M-26,0 H26 V42 Q12,50 0,42 Q-12,36 -26,44 Z", "#ffe08a", "".join(dot(x, y, 4, 4, "#ff9a5c") for x, y in ((-14, 12), (4, 18), (16, 32), (-8, 32), (16, 8))), W))
    s.part("tulip", s.toon(leaf(0, 0, -120, 26, 7), "#5cc26a", "", 3) + s.toon(leaf(0, 0, -60, 26, 7), "#5cc26a", "", 3) + line("M0,0 V-32", INK, 8) + line("M0,0 V-32", "#3f9a52", 3) + s.toon("M-13,-50 L-6,-44 L0,-54 L6,-44 L13,-50 C16,-30 8,-26 0,-26 C-8,-26 -16,-30 -13,-50 Z", "#ff6f8a", side(3, "#d8486a", .6), 3.4))
    s.part("boat", s.toon("M-46,-22 L-24,2 H26 L48,-22 L2,-14 Z", "#ffffff", side(0, "#cfd8ee", .8), W) + s.toon("M-2,-16 L0,-66 L30,-20 Z", "#ffffff", side(8, "#cfd8ee", .8), W))
    s.part("dock", "".join(line(f"M{x},-6 V16", INK, 12) + line(f"M{x},-6 V16", "#8a5a3c", 5) for x in (-50, 0, 50)) + s.toon(box(-64, -16, 128, 14, 4), "#c98a5a", line("M-34,-20 V0 M-4,-20 V0 M28,-20 V0", "#96603c", 3), W))
    s.part("balloon", line("M0,-20 C-8,0 8,10 0,34", INK, 3) + s.toon(blob([(-32, -58), (0, -92), (32, -58), (18, -28), (0, -18), (-18, -28)]), "#ff5a78", low(-46, "#d83a5e") + shine(-13, -70, 6, 11, 25), W) + s.toon("M-6,-12 L0,-20 L6,-12 Z", "#ff5a78", "", 3))
    s.part("tower", s.toon("M-34,0 L-28,-84 H28 L34,0 Z", "#fff0dc", side(8, "#e0c4a4", .7) + path("M-40,-30 H40 V-24 H-40 Z", "#e0c4a4"), 5) + s.toon("M-42,-80 L0,-124 L42,-80 Z", "#e86a5a", line("M-40,-96 H40", "#c24c42", 4), 5) + dot(0, -56, 12, 12, "#fff", INK, W) + line("M0,-56 V-63 M0,-56 H5", INK, 2.6))
    s.part("vane", line("M0,0 V-34", INK, 7) + s.toon("M-40,-34 L-26,-42 V-38 H26 L20,-48 H40 L34,-34 L40,-22 H20 L26,-30 H-26 V-26 Z", "#ffd23c", "", W))
    s.part("pumpkin", s.toon(ell(0, -13, 18, 14), "#ff9a3c", line("M0,-28 V2 M-9,-26 Q-14,-12 -8,2 M9,-26 Q14,-12 8,2", "#d8702a", 3), W) + line("M0,-27 q2,-8 8,-9", INK, 8) + line("M0,-27 q2,-8 8,-9", "#5cc26a", 3.4))
    s.part("pumpkin_big", s.toon(blob([(-82, -46), (-62, -92), (0, -104), (62, -92), (82, -46), (54, -4), (0, 4), (-54, -4)]), "#ff9a3c", low(-34, "#e07a2c") + line("M0,-110 V6 M-34,-104 Q-56,-50 -30,6 M34,-104 Q56,-50 30,6", "#d8702a", 5) + shine(-42, -74, 14, 9, -30, .6), 5) + line("M0,-100 q2,-18 18,-22", INK, 17) + line("M0,-100 q2,-18 18,-22", "#5cc26a", 8) + s.toon(leaf(6, -102, 10, 40, 14), "#5cc26a", "", W)
           + s.toon("M-16,-2 V-26 C-16,-42 16,-42 16,-26 V2 Z", "#8a5a3c", "", W) + s.toon(ell(-44, -46, 10, 10), "#ffe08a", line("M-44,-56 V-36 M-54,-46 H-34", INK, 2.6), 3.4) + s.toon(ell(44, -46, 10, 10), "#ffe08a", line("M44,-56 V-36 M34,-46 H54", INK, 2.6), 3.4))
    s.part("fence", line("M-46,-12 H46 M-46,-24 H46", INK, 11) + line("M-46,-12 H46 M-46,-24 H46", "#fff0dc", 4) + "".join(s.toon(f"M{x - 6},2 V-28 L{x},-36 L{x + 6},-28 V2 Z", "#fff0dc", "", 3.4) for x in (-36, -12, 12, 36)))
    s.part("spring", s.toon(blob([(-64, 0), (-60, -30), (-34, -44), (-8, -34), (20, -46), (52, -34), (64, -4), (30, 8), (-30, 8)]), "#a8a0b4", low(-14, "#847c94", .8) + dot(-36, -32, 10, 5, "#cfc8da") + dot(24, -34, 10, 5, "#cfc8da") + dot(0, -8, 20, 12, "#4a4460"), 5))


def desert(s):
    s.part("palm", line("M0,0 C8,-40 -4,-80 10,-118", INK, 21) + line("M0,0 C8,-40 -4,-80 10,-118", "#b98a5c", 12) + line("M-6,-16 q8,5 16,0 M-4,-36 q8,5 14,0 M-5,-58 q8,5 14,0 M-3,-80 q8,5 14,0", "#8a6240", 3.4))
    fr = lambda t, l, c: s.toon(leaf(0, 0, t, l, 24), c, line(f"M0,0 L{l * .8 * math.cos(math.radians(t)):.0f},{l * .8 * math.sin(math.radians(t)):.0f}", "#2f8a4a", 3), W)
    s.part("palm_c", "".join(fr(t, l, c) for t, l, c in ((165, 76, "#3f9a52"), (15, 76, "#3f9a52"), (200, 82, "#4fb35c"), (-20, 82, "#4fb35c"), (235, 66, "#66c86a"), (-55, 66, "#66c86a"), (140, 56, "#4fb35c"), (40, 56, "#4fb35c"))))
    s.part("palm_d", "".join(fr(t, l, c) for t, l, c in ((128, 60, "#c9a05a"), (52, 60, "#c9a05a"), (105, 52, "#dcb870"), (75, 52, "#dcb870"))))
    s.part("dates", "".join(line(f"M0,0 L{x},{y}", INK, 3) + dot(x, y, 7, 9, "#e8632c", INK, 3) for x, y in ((-16, 18), (0, 26), (16, 18), (-8, 34), (9, 36))))
    s.part("sand", s.toon("M-82,4 C-60,-14 -34,-64 0,-66 C32,-64 54,-18 82,4 Q0,14 -82,4 Z", "#f0c67c", low(-18, "#d8a55a") + line("M-40,-24 q14,-8 28,0 M8,-40 q12,-6 22,2 M-6,-12 q14,-6 28,2", "#d8a55a", 4), 5))
    s.part("fountain", s.toon(ell(0, -6, 66, 22), "#f4e2c8", low(2, "#d0b490"), 5) + s.toon(ell(0, -12, 52, 14), "#c9ac84", "", 3) + s.toon("M-11,-10 L-8,-46 H8 L11,-10 Z", "#f4e2c8", side(2, "#d0b490", .8), W) + s.toon("M-28,-50 Q0,-34 28,-50 Q0,-58 -28,-50 Z", "#f4e2c8", "", W))
    s.part("fountain_w", s.toon(ell(0, -12, 52, 14), "#58bdf0", dot(-20, -15, 12, 3, "#c4ecff"), 3))
    s.part("sail", line("M0,0 V-96", INK, 10) + line("M0,0 V-94", "#a8704a", 4) + s.toon("M4,-92 C44,-84 54,-40 40,-14 L4,-18 Z", "#ff6f61", path("M0,-76 L70,-60 V-42 L0,-52 Z", "#fff0dc"), W))
    s.part("tent", s.toon("M-78,2 C-40,-30 -16,-70 0,-104 C16,-70 40,-30 78,2 Q0,14 -78,2 Z", "#e8505a", "".join(path(f"M0,-110 L{x},20 H{x + 20} Z", "#fff0cf") for x in (-70, -22, 26, 66)), 5) + s.toon("M-22,6 C-14,-10 -4,-34 0,-46 C4,-34 14,-10 22,6 Z", "#5c2f44", "", W) + line("M0,-102 V-122", INK, 5) + s.toon("M0,-122 L22,-114 L0,-106 Z", "#ffd23c", "", 3))
    s.part("arch", s.toon("M-84,2 V-92 C-84,-168 84,-168 84,-92 V2 H46 V-84 C46,-124 -46,-124 -46,-84 V2 Z", "#f0d4a0", side(30, "#cfa870", .7) + line("M-86,-34 H-44 M-86,-68 H-44 M44,-34 H86 M44,-68 H86 M-50,-140 L-34,-112 M50,-140 L34,-112 M0,-152 V-114", "#cfa870", 4) + dot(0, -132, 10, 10, "#5ab4c8", INK, 3), 5))
    s.part("gardenbed", "".join(s.toon(leaf(x, 0, t, l, 14), c, "", W) for x, t, l, c in ((-40, -120, 56, "#4fb35c"), (-24, -80, 70, "#66c86a"), (0, -100, 60, "#3f9a52"), (20, -84, 72, "#4fb35c"), (38, -58, 56, "#66c86a"))) + "".join(s.toon(star_(x, y, 15, 6, .55, -90, True), c, dot(x, y, 4, 4, "#ffe27a"), 3.4) for x, y, c in ((-44, -44, "#ff8fc8"), (-10, -62, "#ffb35c"), (28, -50, "#b48cff"), (4, -22, "#ff6f8a"))))
    s.part("bones", s.toon("M-40,0 q4,-26 16,-26 q-6,12 -2,26 Z M-14,0 q4,-34 18,-34 q-8,16 -4,34 Z M14,0 q4,-26 16,-26 q-6,12 -2,26 Z", "#fff4e0", "", W))


def sheets():
    s = Sheet("land1", (-190, -230, 380, 380), .8)
    common(s)
    hills(s)
    savanna(s)
    village(s)
    desert(s)
    return [s]
