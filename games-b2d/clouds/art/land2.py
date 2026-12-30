"""Trees and things of the mountain, the island, the city roofs and the moon."""
from kit import *
from land1 import crown, trunk


def mountain(s):
    trunk(s, "pine", "#8a5a3c", "#64402c", 40, 11, False)
    def tree(name, tones, snow):
        g = ""
        for i, (y, w, h) in enumerate(((-18, 58, 56), (-54, 46, 52), (-88, 34, 50))):
            d = f"M0,{y - h} C{w * .3},{y - h * .5} {w * .7},{y - h * .2} {w},{y} Q{w * .5},{y + 11} 0,{y + 6} Q{-w * .5},{y + 11} {-w},{y} C{-w * .7},{y - h * .2} {-w * .3},{y - h * .5} 0,{y - h} Z"
            g += s.toon(d, tones[0], side(w * .12, tones[1], .8) + (path(f"M0,{y - h - 4} C{w * .3},{y - h * .5} {w * .5},{y - h * .34} {w * .62},{y - h * .26} Q{w * .3},{y - h * .1} {w * .14},{y - h * .34} Q0,{y - h * .02} {-w * .18},{y - h * .32} Q{-w * .4},{y - h * .06} {-w * .62},{y - h * .26} C{-w * .5},{y - h * .4} {-w * .3},{y - h * .5} 0,{y - h - 4} Z", "#ffffff") if snow else ""), 5)
        s.part(name, g)
    tree("pine_c", ("#3f9a6a", "#2c7656"), False)
    tree("pine_s", ("#3f9a6a", "#2c7656"), True)
    s.part("sledge", line("M-56,0 H44 C58,0 60,-16 50,-20 M-34,0 V-18 M24,0 V-18", INK, 11) + line("M-56,0 H44 C58,0 60,-16 50,-20 M-34,0 V-18 M24,0 V-18", "#a8704a", 5) + s.toon(box(-54, -30, 100, 13, 5), "#ff7a5c", line("M-20,-32 V-16 M14,-32 V-16", "#d0503c", 3), W))
    s.part("drift", s.toon("M-98,6 C-80,-16 -52,-8 -36,-22 C-10,-40 18,-16 40,-22 C64,-28 84,-6 98,6 Q0,18 -98,6 Z", "#ffffff", low(-4, "#c9daf4") + dot(-30, -14, 14, 4, "#eef6ff"), W))
    s.part("tubwood", s.toon("M-52,-36 L-46,2 Q0,14 46,2 L52,-36 Z", "#c98a5a", "".join(line(f"M{x},-40 V12", "#96603c", 3) for x in (-32, -12, 10, 32)) + path("M-60,-22 H60 V-15 H-60 Z", "#8a8aa4"), W) + s.toon(ell(0, -36, 52, 13), "#7a4a35", "", W))
    s.part("tubwater", s.toon(ell(0, -36, 48, 11), "#58bdf0", dot(-18, -39, 12, 3, "#c4ecff"), 3) + "".join(dot(x, y, r, r, "#ffffff", INK, 2) for x, y, r in ((-28, -42, 7), (-16, -45, 5), (28, -42, 8), (18, -45, 5))))
    s.part("cabin", s.toon("M-62,0 V-52 H62 V0 Z", "#b9794c", "".join(line(f"M-66,{y} H66", "#8a5636", 3) for y in (-13, -26, -39)), 5) + s.toon("M-80,-44 L0,-116 L80,-44 L62,-40 L0,-94 L-62,-40 Z", "#ffffff", low(-54, "#c9daf4"), 5) + s.toon("M-56,-46 L0,-94 L56,-46 Z", "#c98a5a", "", W) + s.toon("M-14,2 V-28 C-14,-42 14,-42 14,-28 V2 Z", "#5c3a2c", "", W) + "".join(s.toon(box(x - 11, -40, 22, 20, 4), "#ffe08a", line(f"M{x},-40 V-20", INK, 2.6), 3.4) for x in (-38, 38)) + dot(0, -62, 9, 9, "#ffe08a", INK, W))
    s.part("cliff", s.toon(blob([(-76, 4), (-70, -70), (-50, -116), (-16, -128), (22, -120), (54, -110), (74, -60), (78, 4)]), "#a49cb8", low(-44, "#847c9c", .8) + line("M-54,-80 l20,8 M36,-90 l18,10 M-60,-34 l24,6 M44,-36 l22,8", "#6b6486", 4) + path("M-90,-140 H90 V-104 Q60,-90 40,-106 Q16,-88 -10,-108 Q-34,-90 -90,-96 Z", "#ffffff"), 5))
    s.part("fall", s.toon("M-24,-112 C-26,-60 -34,-20 -40,4 Q0,20 40,4 C32,-20 24,-60 22,-112 Q0,-104 -24,-112 Z", "#58bdf0", line("M-12,-104 C-14,-60 -18,-20 -20,4 M4,-104 V6 M16,-104 C18,-60 20,-24 22,2", "#c4ecff", 6), W) + s.toon(fluff(0, 4, 48, 11, 9, 4), "#ffffff", "", 3.4))
    s.part("edelweiss", s.toon(leaf(0, 0, -140, 24, 7), "#6fc07a", "", 3) + s.toon(leaf(0, 0, -40, 24, 7), "#6fc07a", "", 3) + line("M0,0 V-34", INK, 8) + line("M0,0 V-34", "#4f9a5c", 3) + s.toon(star_(0, -44, 22, 8, .55, -90, True), "#ffffff", dot(0, -44, 8, 8, "#ffd23c") + dot(-2, -46, 2, 2, "#f0a83c"), 3.4))
    s.part("edelbud", s.toon(leaf(0, 0, -140, 18, 6), "#a8a878", "", 3) + line("M0,0 V-20 Q0,-28 8,-28", INK, 8) + line("M0,0 V-20 Q0,-28 8,-28", "#a8a878", 3) + dot(10, -24, 7, 8, "#e0dcc4", INK, 3))
    s.part("nest", s.toon("M-50,-20 C-50,8 50,8 50,-20 Q0,-6 -50,-20 Z", "#b98a5c", line("M-44,-12 L-20,-2 M-30,-14 L4,0 M0,-10 L36,-4 M20,-12 L44,-14 M-10,-6 L-34,-8", "#8a6240", 4), W))


def island(s):
    s.part("mango", "".join(line(f"M0,-4 V6", INK, 4) + s.toon(blob([(x - 9, 12), (x - 2, 2), (x + 8, 8), (x + 9, 22), (x, 28), (x - 8, 22)]), "#ffb03c", dot(x + 5, 20, 6, 8, "#ff6f4a"), 3.4) for x in (-22, 2, 24)))
    s.part("banana", "".join(s.toon(f"M{x},0 C{x - 10},14 {x - 8},30 {x + 4},38 C{x + 2},24 {x + 6},12 {x + 8},2 Z", "#ffe04a", side(x + 2, "#f0b83c", .5), 3) for x in (-20, -9, 2, 13)) + s.toon(box(-20, -6, 42, 10, 5), "#8aa83c", "", 3))
    blade = lambda c: s.toon("M0,0 L0,-46 C18,-40 26,-22 22,-6 Z", c, "", W)
    s.part("pinwheel", "".join(at(0, 0, blade(c), i * 90) for i, c in enumerate(("#ff5a78", "#ffd23c", "#5ab4f0", "#5cc26a"))) + dot(0, 0, 7, 7, "#ffffff", INK, W))
    s.part("stick", line("M0,2 V-74", INK, 11) + line("M0,0 V-74", "#fff0dc", 4))
    s.part("ship", s.toon("M-62,-26 C-52,2 -40,8 0,8 C40,8 54,0 64,-34 Q0,-16 -62,-26 Z", "#b9794c", line("M-60,-12 Q0,-2 60,-18", "#ffe08a", 5) + low(-2, "#8a5636"), 5) + line("M0,-24 V-112", INK, 11) + line("M0,-22 V-110", "#a8704a", 5) + s.toon("M6,-104 C44,-92 52,-58 46,-38 Q24,-30 6,-36 Z", "#ffffff", path("M0,-84 L70,-76 V-62 L0,-66 Z", "#ff6f61"), W) + s.toon("M-6,-96 C-28,-80 -36,-58 -38,-42 L-6,-36 Z", "#ffffff", "", W) + s.toon("M0,-112 L-22,-120 L0,-128 Z", "#ffd23c", "", 3))
    s.part("umbrella", line("M0,2 V-96", INK, 11) + line("M0,0 V-96", "#fff0dc", 4) + s.toon("M-72,-74 C-60,-124 60,-124 72,-74 Q54,-86 36,-74 Q18,-86 0,-74 Q-18,-86 -36,-74 Q-54,-86 -72,-74 Z", "#ff6f61", path("M-36,-70 C-34,-100 -14,-116 0,-118 C14,-116 34,-100 36,-70 Z", "#fff0dc") + path("M-12,-70 C-12,-96 -4,-112 0,-118 C4,-112 12,-96 12,-70 Z", "#ff6f61"), W))
    s.part("shell", s.toon("M0,2 L-22,-20 C-18,-36 18,-36 22,-20 Z", "#ffc4b4", line("M0,0 L-12,-26 M0,0 V-32 M0,0 L12,-26", "#f08a7a", 3), 3.4))
    s.part("chest", s.toon("M-34,0 V-28 H34 V0 Z", "#b9794c", line("M-20,-30 V2 M20,-30 V2", "#ffd23c", 6), W) + s.toon("M-36,-26 C-36,-52 36,-52 36,-26 Z", "#c98a5a", line("M-20,-50 V-24 M20,-50 V-24", "#ffd23c", 6), W) + dot(0, -24, 7, 7, "#ffd23c", INK, 3))
    s.part("fern", "".join(s.toon(leaf(0, 0, t, l, 13), c, "", W) for t, l, c in ((-160, 44, "#3f9a52"), (-20, 44, "#3f9a52"), (-130, 54, "#4fb35c"), (-50, 54, "#4fb35c"), (-90, 58, "#66c86a"))))
    s.part("foam", line("M-60,0 q15,-12 30,0 q15,-12 30,0 q15,-12 30,0 q15,-12 30,0", "#ffffff", 6))


def city(s):
    s.part("chimney", s.toon("M-20,0 V-60 H20 V0 Z", "#d08a6c", side(4, "#a8644a", .7) + line("M-24,-20 H24 M-24,-40 H24 M-8,-60 V-40 M8,-40 V-20 M-8,-20 V0", "#a8644a", 3), W) + s.toon(box(-26, -72, 52, 14, 4), "#e8a888", "", W))
    s.part("tank", line("M-30,0 L-24,-40 M30,0 L24,-40 M-28,-16 L26,-28 M28,-16 L-26,-28", INK, 10) + line("M-30,0 L-24,-40 M30,0 L24,-40 M-28,-16 L26,-28 M28,-16 L-26,-28", "#8a6a5c", 4) + s.toon("M-38,-38 V-98 H38 V-38 Z", "#c98a5a", side(10, "#96603c", .7) + line("M-40,-56 H40 M-40,-82 H40", "#6b6486", 4), 5) + s.toon("M-46,-94 L0,-128 L46,-94 Z", "#7a86b8", "", 5))
    s.part("antenna", line("M0,0 V-84 M-26,-78 H26 M-18,-62 H18 M-10,-46 H10", INK, 9) + line("M0,0 V-84 M-26,-78 H26 M-18,-62 H18 M-10,-46 H10", "#c9cbe0", 3.4))
    s.part("hut", s.toon("M-50,0 V-70 H50 V0 Z", "#f0b8a0", side(16, "#d08a74", .7), 5) + s.toon("M-60,-66 L-44,-90 H62 L58,-66 Z", "#7a86b8", "", 5) + s.toon("M-18,2 V-46 H18 V2 Z", "#5a9ac8", "", W) + dot(10, -22, 2.8, fill="#ffd23c") + s.toon(box(28, -52, 14, 18, 3), "#ffe08a", "", 3))
    s.part("greenhouse", s.toon("M-66,0 V-52 L0,-92 L66,-52 V0 Z", "#c8f0ea", "".join(s.toon(leaf(x, 4, -90, 46 + (x % 3) * 8, 14), "#5cc26a", "", 3) for x in (-44, -18, 12, 40)) + path("M-80,-100 L-20,-100 L-60,20 H-90 Z", "#ffffff", more='opacity=".35"'), 5) + line("M-66,-52 H66 M0,-92 V0 M-34,-72 V0 M34,-72 V0", INK, 4))
    s.part("tomato", s.toon("M-34,-14 L-28,4 H28 L34,-14 Z", "#d08a5a", low(-6, "#a8643c"), W) + line("M0,-12 V-74 M0,-34 L-20,-48 M0,-46 L20,-60", INK, 9) + line("M0,-12 V-74 M0,-34 L-20,-48 M0,-46 L20,-60", "#4fa85a", 4))
    s.part("tomato_c", s.toon(fluff(0, -58, 34, 34, 10, 5), "#5cc26a", low(-48, "#3f9a52") + dot(-14, -74, 8, 4, "#a8e47a"), W) + "".join(dot(x, y, 9, 9, "#ff4a4a", INK, 3) + shine(x - 3, y - 3, 2.6, 1.8, 0, .9) for x, y in ((-20, -54), (4, -76), (20, -52), (-2, -38))))
    s.part("turbine", s.toon("M-13,2 L-6,-126 H6 L13,2 Z", "#ffffff", side(1, "#c9cbe0", .8), W))
    s.part("rotor", "".join(at(0, 0, s.toon("M-6,0 C-16,-24 -8,-60 2,-74 C8,-52 10,-20 6,0 Z", "#ffffff", side(2, "#c9cbe0", .6), W), i * 120) for i in range(3)) + dot(0, 0, 9, 9, "#ff7a5c", INK, W))
    s.part("lamps", line("M-130,-78 Q-65,-46 0,-74 Q65,-46 130,-78", INK, 4) + "".join(s.toon(ell(x, y, 8, 10), c, "", 3) for x, y, c in ((-96, -56, "#ff5a78"), (-64, -50, "#ffd23c"), (-32, -56, "#5ab4f0"), (32, -56, "#5cc26a"), (64, -50, "#ff9a3c"), (96, -56, "#b48cff"))))
    s.part("lamps_d", line("M-130,-78 Q-65,-46 0,-74 Q65,-46 130,-78", INK, 4) + "".join(s.toon(ell(x, y, 8, 10), "#a8a4b8", "", 3) for x, y in ((-96, -56), (-64, -50), (-32, -56), (32, -56), (64, -50), (96, -56))))
    s.part("plane", s.toon("M52,-8 L-44,-38 L-24,-10 L-34,14 Z", "#ffffff", path("M52,-8 L-24,-10 L-34,14 Z", "#c9d2ec"), W) + line("M52,-8 L-24,-10", INK, 3))
    win = lambda c, k: "".join(s.toon(box(x, y, 34, 36, 4), c, k + "", W) + line(f"M{x + 17},{y} V{y + 36}", INK, 3) for x in (-78, -17, 44) for y in (-104, -54))
    s.part("glass_d", s.toon("M-98,2 V-122 H98 V2 Z", "#e8a07c", low(-24, "#c97a5a"), 5) + win("#8a7a70", "") + "".join(dot(x, y, 9, 6, "#6b5a50") for x, y in ((-66, -84), (-4, -40), (64, -90), (56, -34), (-8, -96), (-60, -30))) + s.toon(box(-106, -134, 212, 16, 4), "#c97a5a", "", 5))
    s.part("glass", s.toon("M-98,2 V-122 H98 V2 Z", "#ffb88c", low(-24, "#e8946c"), 5) + win("#a8e4ff", "") + "".join(path(f"M{x + 6},{y + 26} L{x + 24},{y + 5} H{x + 30} L{x + 8},{y + 32} Z", "#ffffff", more='opacity=".85"') for x in (-78, -17, 44) for y in (-104, -54)) + s.toon(box(-106, -134, 212, 16, 4), "#e8946c", "", 5) + "".join(s.toon(fluff(x, -14, 20, 8, 7, 3), "#5cc26a", dot(x - 8, -16, 4, 4, "#ff6f8a") + dot(x + 7, -14, 4, 4, "#ffd23c"), 3) for x in (-61, 0, 61)))
    s.part("mural_d", s.toon("M-88,0 V-100 H88 V0 Z", "#e4dccf", "".join(line(f"M{-86 + i * 11},8 A{86 - i * 11},{92 - i * 11} 0 0 1 {86 - i * 11},8", "#bdb3a6", 4) for i in range(7)), 5))
    cols = ("#ff5a5a", "#ff9a3c", "#ffe04a", "#5cc26a", "#5ab4f0", "#9a6ae0")
    s.part("mural", s.toon("M-88,0 V-100 H88 V0 Z", "#d8f3ff", "".join(dot(0, 6, 86 - i * 11, 92 - i * 11, c) for i, c in enumerate(cols)) + dot(0, 6, 20, 26, "#d8f3ff") + s.toon(fluff(-60, -8, 24, 13, 7, 2), "#ffffff", "", 3) + s.toon(fluff(60, -8, 24, 13, 7, 5), "#ffffff", "", 3), 5))
    s.part("pots", "".join(s.toon(f"M{x - 13},-16 L{x - 9},2 H{x + 9} L{x + 13},-16 Z", "#d08a5a", "", 3.4) + s.toon(star_(x, -34, 14, 6, .55, -90, True), c, dot(x, -34, 5, 5, "#ffe27a"), 3.4) for x, c in ((-34, "#ff8fc8"), (0, "#ffb35c"), (34, "#b48cff"))))
    s.part("deck", line("M-34,0 L-24,-30 H16 L40,-62 M20,0 L10,-30", INK, 12) + line("M-34,0 L-24,-30 H16 L40,-62 M20,0 L10,-30", "#c98a5a", 5) + s.toon("M-28,-36 H14 L36,-66 L44,-60 L20,-26 H-28 Z", "#5ab4f0", line("M-14,-40 V-24 M2,-40 V-24", "#ffffff", 5), 3.4))


def moon(s):
    s.part("crater", s.toon(ell(0, 0, 68, 23), "#8a84b8", dot(4, 6, 54, 16, "#6b659a"), W) + dot(-26, -12, 16, 4, "#b8b2de"))
    s.part("crater_w", s.toon(ell(0, 0, 68, 23), "#8a84b8", "", W) + s.toon(ell(2, 4, 54, 16), "#7ae4f4", dot(-18, -2, 14, 4, "#e4ffff"), 3))
    gem = lambda x, y, w, h, c, d: s.toon(f"M{x},{y} L{x - w},{y - h * .7} L{x - w * .3},{y - h} L{x + w * .6},{y - h * .82} L{x + w},{y - h * .4} Z", c, path(f"M{x},{y} L{x - w * .1},{y - h * .72} L{x + w * .6},{y - h * .84} L{x + w},{y - h * .4} Z", d) + shine(x - w * .5, y - h * .66, 3, 8, 10, .8), W)
    s.part("crystal_d", gem(-26, 2, 15, 48, "#a8a4c8", "#8a84b0") + gem(24, 2, 16, 54, "#a8a4c8", "#8a84b0") + gem(0, 4, 20, 74, "#b8b4d8", "#948eba"))
    s.part("crystal", gem(-40, 2, 18, 66, "#ff9fe0", "#e06ac0") + gem(40, 2, 18, 72, "#8fe8ff", "#4fb8e8") + gem(-16, 4, 22, 104, "#c9a8ff", "#9a70e8") + gem(20, 4, 19, 88, "#ffe27a", "#f0b03c"))
    s.part("rocket", s.toon("M-26,-20 L-48,6 H-22 Z M26,-20 L48,6 H22 Z", "#ff6f61", "", W) + s.toon("M-28,0 C-40,-60 -26,-116 0,-142 C26,-116 40,-60 28,0 Z", "#ffffff", side(8, "#c9cbe0", .7) + path("M-50,-150 H50 V-104 H-50 Z", "#ff6f61") + path("M-50,-20 H50 V-10 H-50 Z", "#ff6f61"), 5) + dot(0, -76, 14, 14, "#7ac8ff", INK, W) + shine(-4, -81, 5, 3, -20, .9))
    s.part("dome", s.toon("M-70,0 C-70,-88 70,-88 70,0 Z", "#c8f0f8", path("M-90,4 C-50,-14 60,-10 90,4 V20 H-90 Z", "#7ac070") + s.toon(leaf(-30, 0, -90, 40, 14), "#5cc26a", "", 3) + s.toon(leaf(24, 0, -90, 46, 14), "#6fd07c", "", 3) + path("M-60,-30 C-54,-56 -30,-66 -16,-68 C-34,-54 -44,-40 -46,-18 Z", "#ffffff", more='opacity=".7"'), 5) + s.toon(box(-78, -8, 156, 14, 6), "#e8e4f8", "", 5))
    s.part("pole", line("M0,2 V-112", INK, 11) + line("M0,0 V-112", "#e8e4f8", 4) + dot(0, -114, 6, 6, "#ffd23c", INK, 3))
    s.part("flag", s.toon("M0,-28 C20,-38 40,-18 68,-28 V14 C40,24 20,4 0,14 Z", "#5ab4f0", s.toon(fluff(32, -4, 15, 9, 7, 2), "#ffffff", "", 3), W))
    s.part("flag_d", s.toon("M0,-28 C10,-16 14,10 8,34 L-2,30 Z", "#5ab4f0", "", W))
    s.part("hook", s.toon("M-28,0 L-10,-34 H10 L28,0 Z", "#b8b2de", side(2, "#948eba", .8), W) + line("M0,-30 V-96", INK, 12) + line("M0,-28 V-96", "#e8e4f8", 5) + "".join(line(f"M0,-96 L{x},{y}", INK, 6) for x, y in ((-20, -106), (20, -106))))
    s.part("globes", line("M0,0 V-60 M0,-30 L-24,-56 M0,-40 L26,-70", INK, 10) + line("M0,0 V-60 M0,-30 L-24,-56 M0,-40 L26,-70", "#8a84b8", 4) + "".join(s.toon(ell(x, y, r, r), c, dot(x - r * .35, y - r * .4, r * .3, r * .2, "#ffffff"), W) for x, y, r, c in ((-28, -66, 18, "#ff9fe0"), (30, -80, 20, "#8fe8ff"), (0, -86, 24, "#c9a8ff"))))
    s.part("rubble", s.toon(blob([(-34, -6), (-26, -28), (-4, -36), (22, -26), (34, -6), (0, 4)]), "#b8b2de", low(-12, "#948eba", .8), W) + dot(-10, -24, 7, 5, "#948eba") + dot(12, -14, 5, 4, "#948eba"))
    # The home world in the sky.
    s.part("earth", s.toon(ell(0, 0, 58, 58), "#5ab4f0", path(blob([(-50, -20), (-30, -44), (-8, -38), (-4, -18), (-24, -4), (-34, 10)]), "#6fd07c") + path(blob([(8, 4), (30, -8), (50, 4), (42, 30), (20, 44), (6, 26)]), "#6fd07c") + side(18, "#3f86d0", .35), 5) + s.toon(fluff(-18, 24, 24, 7, 7, 3), "#ffffff", "", 0) + s.toon(fluff(20, -30, 20, 6, 7, 3), "#ffffff", "", 0))
    s.part("blanket", s.toon("M-46,6 C-52,-20 -30,-34 0,-34 C30,-34 52,-20 46,6 Q30,-4 16,6 Q0,-4 -16,6 Q-30,-4 -46,6 Z", "#ffffff", low(-10, "#c9daf4"), W))


def sheets():
    s = Sheet("land2", (-190, -230, 380, 380), .8)
    mountain(s)
    island(s)
    city(s)
    moon(s)
    return [s]
