"""The animals of the mountain and of the island."""
from folk2 import beak, wing
from kit import *


def mountain(s):
    c = ("#f6f8ff", "#c3cdea", "#ffffff", "#ffffff")
    plush(s, "hare", c, 33, 29, 25, 48, at(-13, -50, ear_long(s, 11, 50, c[0], "#ffb1ba"), -14) + at(15, -50, ear_long(s, 11, 48, c[0], "#ffb1ba"), 20), snout=nose(0, -21, 5, "#ff7b9c"), mouth=(0, -12, .9),
          body_marks=path("M-40,-52 Q0,-36 40,-52 V-40 Q0,-22 -40,-40 Z", "#ff7a5c") + path("M4,-40 h13 v26 h-13 Z", "#ff7a5c", INK, 2.6))
    # Snowman: only its heap is there before the snow.
    c, d = "#f8fbff", "#c3d3f2"
    s.part("snowman_b", s.toon(ell(0, -30, 37, 33), c, low(-24, d), W) + dot(0, -40, 3.4, fill=INK) + dot(0, -26, 3.4, fill=INK) + line("M-32,-46 L-58,-62 M-50,-57 l-3,-9 M32,-46 L58,-64 M50,-58 l9,-1", "#6b4030", 5))
    s.part("snowman_h", skull(s, c, d, 29, 27) + s.toon("M-2,-28 L24,-22 L-1,-18 Z", "#ff9a3c", "", 3) + s.toon("M-24,-50 C-24,-78 24,-78 24,-50 Z", "#5ab4f0", path("M-30,-60 H30 V-46 H-30 Z", "#ffffff"), W) + s.toon(fluff(0, -74, 8, 8, 6), "#ffffff", "", 3.4))
    rig("snowman", (0, -56), (-11, 11, -33, 7.6), (-2, -9, .9))
    c = ("#efe6da", "#c8b8a6", "#ffffff", "#6b5a5a")
    horn = s.toon("M-4,6 C-14,-10 -14,-30 -26,-40 C-6,-40 8,-22 8,4 Z", "#a08a78", line("M-10,-12 l10,-4 M-14,-24 l10,-6", "#7a6656", 3), W)
    plush(s, "goat", c, 32, 30, 28, 52, pair(at(-13, -54, horn)) + pair(at(-29, -40, s.toon(blob([(8, -5), (-14, -4), (-24, 8), (-8, 10), (6, 6)]), c[0], dot(-10, 4, 8, 4, "#ffb1ba"), W))), snout=nose(0, -20, 6), top=s.toon("M-8,-4 Q0,20 8,-4 Z", "#ffffff", "", 3.4), mouth=(0, -11, .9))
    c = ("#c99a6a", "#9a6e45", "#f4dcb4", "#6b4a35")
    plush(s, "marmot", c, 38, 31, 34, 50, pair(at(-28, -50, ear_round(s, 8, c[0], "#6b4a35"))), snout=dot(0, -17, 16, 11, "#f4dcb4") + nose(0, -24, 6.4) + path("M-5,-12 H5 V-4 H-5 Z", "#ffffff", INK, 2.4), mouth=(0, -12, .01))
    # Yeti.
    c, d = "#eef4ff", "#b4c4ec"
    s.part("yeti_b", foot(s, -26, "#8fb0e8", 20, 11, -8) + foot(s, 26, "#8fb0e8", 20, 11, -8) + at(-46, -88, s.toon(tufts(0, 28, 15, 36, 16, .16, 4), c, low(36, d), W), 14) + at(46, -88, s.toon(tufts(0, 28, 15, 36, 16, .16, 4), c, low(36, d), W), -14) + s.toon(tufts(0, -60, 50, 54, 24, .13, 3, 0), c, low(-44, d), W))
    s.part("yeti_h", pair(at(-26, -62, s.toon("M-6,10 C-14,-6 -14,-18 -20,-26 C-4,-26 8,-10 8,8 Z", "#ffe08a", "", W))) + s.toon(tufts(0, -36, 44, 38, 22, .14, 6, 0), c, "", W) + s.toon(blob([(-29, -36), (-18, -54), (0, -48), (18, -54), (29, -36), (20, -14), (-20, -14)]), "#8fb0e8", low(-24, "#6f90cc"), 3.4))
    rig("yeti", (0, -84), (-13, 13, -37, 9.4), (0, -21, 1))
    c = ("#f4e6cc", "#d0b894", "#ffffff", "#ffb03c")
    plush(s, "eaglet", c, 34, 31, 29, 42, snout=beak(s, -20, 12, 10), top=s.toon(tufts(0, -62, 12, 12, 7, .5, 4), "#8a5a3c", "", W), arms=False, mouth=(0, -4, .01), eyes=(-14, 14, -37, 9.4), body_marks=path("M-50,-60 H50 V-30 Q0,-14 -50,-30 Z", "#8a5a3c"), belly=False)
    s.part("eaglet_f", s.toon(blob([(6, -6), (-14, -14), (-40, -8), (-54, 8), (-38, 8), (-36, 16), (-20, 12), (-14, 18), (4, 10)]), "#a8764a", low(4, "#7a4a35"), W))
    RIGS[-1] = RIGS[-1].rsplit(" ", 2)[0] + " -22 -32"
    # Bee.
    s.part("bee_b", s.toon(blob([(-26, -42), (0, -54), (26, -42), (28, -20), (0, 2), (-28, -20)]), "#ffd23c", path("M-40,-40 H40 V-30 H-40 Z M-40,-20 H40 V-10 H-40 Z", "#3a2436"), W))
    s.part("bee_h", pair(line("M-8,-44 C-12,-58 -20,-60 -24,-58", INK, 5) + dot(-25, -58, 5, fill=INK)) + skull(s, "#ffe27a", "#f0b43c", 30, 26))
    s.part("bee_f", s.toon(blob([(4, 2), (-16, -26), (-42, -28), (-46, -8), (-22, 6)]), "#e4f6ff", shine(-28, -18, 9, 4), 3.4))
    rig("bee", (0, -42), (-12, 12, -30, 9.6), (0, -11, 1), None, (-18, -44))
    c = ("#a07a68", "#74503f", "#ecd6bc", "#74503f")
    plush(s, "otter", c, 35, 29, 24, 58, pair(at(-28, -44, ear_round(s, 8, c[0], "#74503f"))), snout=dot(0, -15, 18, 12, "#ecd6bc") + nose(0, -22, 7) + line("M-20,-14 l-14,-3 M20,-14 l14,-3 M-20,-10 l-13,3 M20,-10 l13,3", INK, 2), mouth=(0, -11, 1),
          tail=s.toon(blob([(6, 6), (-20, 12), (-52, 4), (-60, -6), (-34, -8), (0, -12)]), c[0], low(0, c[1]), W), tail_at=(-14, -8))


def island(s):
    c, d = "#7ad6a0", "#4aa87a"
    s.part("turtle_b", s.toon(leaf(-24, -14, 150, 40, 18), c, "", W) + s.toon(leaf(20, -10, 40, 40, 18), c, low(2, d), W) + s.toon("M-48,-14 C-50,-66 36,-68 38,-14 Q-6,-2 -48,-14 Z", "#3f8f9c", low(-28, "#2c6a7c") + "".join(s.toon(ell(x, y, 9, 8), "#7ac8c0", "", 2.4) for x, y in ((-26, -32), (-2, -44), (20, -32), (-4, -22))), W))
    s.part("turtle_h", skull(s, c, d, 28, 26))
    rig("turtle", (50, -24), (-10, 12, -31, 9), (2, -12, 1))
    c = ("#ff5c5c", "#c93a48", "#ffd9a0", "#8a8aa4")
    plush(s, "parrot", c, 32, 31, 27, 52, marks=pair(dot(-14, -36, 14, 14, "#fff6e4")), snout=s.toon("M-12,-26 C-6,-36 8,-36 13,-26 C14,-12 4,-4 -2,-2 C0,-12 -8,-14 -12,-26 Z", "#ffd23c", "", 3.4), arms=False, top=s.toon(leaf(-2, -58, -110, 22, 8), "#ffd23c", "", W) + s.toon(leaf(2, -58, -76, 26, 8), "#5ab4f0", "", W), mouth=(0, 0, .01), eyes=(-14, 14, -37, 8.8), belly=False,
          tail=s.toon(leaf(0, 0, 118, 50, 11), "#3f8fe0", "", W) + s.toon(leaf(0, 0, 138, 44, 10), "#5ad08a", "", W), tail_at=(-10, -14))
    s.part("parrot_f", s.toon(blob([(4, -6), (-14, -8), (-36, 6), (-44, 22), (-24, 20), (-6, 14)]), "#3f8fe0", path("M-60,-20 H60 V2 H-60 Z", "#ffd23c"), W))
    RIGS[-1] = RIGS[-1].rsplit(" ", 2)[0] + " -20 -40"
    # Crab.
    c, d = "#ff7a4a", "#d04a2c"
    legs = "".join(line(f"M{x * 26},-14 L{x * 44},-20 L{x * 52},0 M{x * 22},-10 L{x * 36},-10 L{x * 40},2", INK, 11) + line(f"M{x * 26},-14 L{x * 44},-20 L{x * 52},0 M{x * 22},-10 L{x * 36},-10 L{x * 40},2", d, 4.6) for x in (-1, 1))
    s.part("crab_b", legs + pair(line("M-8,-40 V-54", INK, 9) + line("M-8,-40 V-54", c, 3.6), 4) + s.toon(blob([(-38, -26), (-24, -42), (0, -46), (24, -42), (38, -26), (24, -8), (0, -4), (-24, -8)]), c, low(-20, d) + dot(-22, -28, 5, 4, "#ffc08a") + dot(20, -34, 4, 3, "#ffc08a"), W))
    s.part("crab_f", s.toon("M6,8 C-6,8 -20,-2 -22,-16 C-26,-40 -4,-48 6,-40 L-4,-26 L14,-30 C18,-12 14,4 6,8 Z", c, low(-8, d), W))
    rig("crab", (0, -30), (-13, 13, -30, 9.4), (0, 8, 1.2), None, (-44, -30))
    # Pelican, the captain.
    c = ("#fdfdff", "#c9cfe4", "#ffffff", "#ff9a3c")
    plush(s, "pelican", c, 30, 28, 31, 50, snout=s.toon("M-10,-24 C4,-32 40,-26 62,-14 C44,6 6,10 -10,-24 Z", "#ffb35c", path("M-20,-18 Q24,-20 70,-14 V20 H-20 Z", "#ff8f5c"), W), arms=False, mouth=(0, 0, .01), eyes=(-12, 10, -37, 8.8),
          top=s.toon("M-26,-48 C-30,-70 30,-70 26,-48 Q0,-56 -26,-48 Z", "#3f5fa8", dot(0, -58, 5, 5, "#ffd23c"), W) + s.toon("M-20,-50 Q8,-58 32,-46 Q8,-44 -20,-50 Z", "#26365c", "", 3), over=at(-26, -38, wing(s, "#8d9ac4", "#6b78a4"), 14) + at(26, -38, wing(s, "#8d9ac4", "#6b78a4"), -14, -1, 1))
    c = ("#a8704a", "#7a4a35", "#ffdcb4", "#ffdcb4")
    plush(s, "monkey", c, 33, 30, 23, 46, pair(at(-35, -32, ear_round(s, 13, c[0], "#ffdcb4"))), marks=pair(dot(-12, -34, 15, 16, "#ffdcb4")) + dot(0, -14, 23, 15, "#ffdcb4"), snout=dot(-3.4, -21, 1.8, fill=INK) + dot(3.4, -21, 1.8, fill=INK), top=s.toon(tufts(0, -62, 8, 9, 6, .5, 3), c[0], "", 3.4), mouth=(0, -12, 1.2),
          tail=line("M0,0 C-26,4 -48,-10 -42,-34 C-38,-48 -22,-42 -28,-32", INK, 11) + line("M0,0 C-26,4 -48,-10 -42,-34 C-38,-48 -22,-42 -28,-32", c[0], 4.6), tail_at=(-14, -10))
    # Whale in the water.
    c, d = "#6fa8f0", "#4a78c8"
    s.part("whale_b", s.toon("M-70,0 C-74,-56 -36,-82 6,-80 C52,-78 74,-44 72,0 Z", c, path("M-90,-20 Q0,6 90,-20 V20 H-90 Z", "#e8f4ff") + line("M-40,-6 v10 M-24,-3 v10 M-8,-2 v10 M8,-2 v10 M24,-3 v10 M40,-6 v10", "#b8cff0", 3.4) + dot(-30, -62, 7, 5, "#a4ccff") + dot(-14, -70, 4, 3, "#a4ccff"), W))
    s.part("whale_t", s.toon("M8,10 C2,-10 -8,-20 -12,-34 C-30,-30 -40,-42 -40,-56 C-26,-56 -12,-52 -6,-40 C0,-52 12,-60 26,-58 C26,-44 16,-32 4,-32 C8,-18 18,-8 24,6 Z", c, low(-20, d, .5), W))
    rig("whale", (12, -20), (-26, 26, -22, 10), (0, -10, 1.3), (-86, 2))
    c = ("#9dc85a", "#6b9a3c", "#eef8c0", "#6b9a3c")
    spikes = "".join(s.toon(leaf(x, y, t, 20, 10), "#ff9a5c", "", 3.4) for x, y, t in ((-12, -58, -110), (2, -60, -88), (16, -56, -66)))
    plush(s, "iguana", c, 35, 28, 24, 50, spikes, snout=dot(-4, -22, 1.8, fill=INK) + dot(4, -22, 1.8, fill=INK), top=s.toon("M-14,-4 Q0,18 14,-4 Z", "#ff9a5c", "", 3.4), eyes=(-18, 18, -33, 9), mouth=(0, -12, 1.2),
          tail=line("M0,0 C-26,8 -56,4 -62,-14", INK, 15) + line("M0,0 C-26,8 -56,4 -62,-14", c[0], 7.4) + line("M-30,3 v-10 M-44,1 v-10 M-56,-6 l-6,-6", "#ff9a5c", 4), tail_at=(-12, -8))
    # Volcano.
    s.part("volcano_b", s.toon("M-150,0 C-110,-20 -80,-90 -56,-160 Q0,-180 56,-160 C80,-90 110,-20 150,0 Q0,16 -150,0 Z", "#8a6a7a", side(40, "#6b4d62", .7) + path("M-70,-190 H70 V-140 Q52,-116 40,-138 Q26,-96 8,-134 Q-10,-104 -24,-136 Q-44,-112 -70,-150 Z", "#ff8a3c") + path("M-70,-190 H70 V-150 Q30,-140 0,-148 Q-30,-140 -70,-152 Z", "#ffd23c") + dot(-86, -26, 14, 8, "#a08494") + dot(66, -34, 11, 6, "#a08494"), 5) + dot(0, -164, 48, 11, "#5c2f44", INK, 4) + dot(0, -162, 38, 7, "#ffb03c"))
    s.part("volcano_f", s.toon("M-150,0 C-110,-20 -80,-90 -56,-160 Q0,-180 56,-160 C80,-90 110,-20 150,0 Q0,16 -150,0 Z", "#7aa07a", side(40, "#588262", .7) + path("M-90,-190 H90 V-144 Q52,-124 40,-140 Q26,-108 8,-138 Q-10,-112 -24,-140 Q-44,-120 -90,-150 Z", "#5cc26a") + dot(-86, -26, 16, 9, "#9ad08a") + dot(66, -34, 13, 7, "#9ad08a") + dot(-40, -60, 9, 6, "#9ad08a"), 5) + dot(0, -164, 48, 11, "#3f7a52", INK, 4))
    rig("volcano", (0, -60), (-28, 28, -26, 15), (0, 10, 2), None, (0, 0))


def sheets():
    s = Sheet("folk3", (-190, -230, 380, 300), .8)
    mountain(s)
    island(s)
    return [s]
