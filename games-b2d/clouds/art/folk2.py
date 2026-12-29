"""The animals of the village and of the desert."""
from kit import *


def beak(s, y=-18, w=17, h=9, c="#ffb03c", d="#e8862a"):
    return s.toon(f"M{-w},{y} C{-w * .6},{y - h * 1.3} {w * .6},{y - h * 1.3} {w},{y} C{w * .5},{y + h} {-w * .5},{y + h} {-w},{y} Z", c, low(y + h * .1, d, .8, 3), 3.4) + line(f"M{-w * .7},{y + 1} Q0,{y + 5} {w * .7},{y + 1}", INK, 2.2)


def wing(s, base, dark, long=30, wide=13):
    return s.toon(blob([(0, -6), (wide * .7, long * .3), (wide * .3, long), (-wide * .6, long * .7), (-wide * .5, long * .1)]), base, low(long * .55, dark), W)


def village(s):
    c = ("#fff6dc", "#e3d0b0", "#ffffff", "#ff9a3c")
    plush(s, "duck", c, 33, 30, 31, 46, snout=beak(s, -17, 18, 9), top=s.toon(tufts(2, -62, 7, 9, 6, .5, 3), c[0], "", 3.4), arms=False, mouth=(0, -4, .01), eyes=(-13, 13, -36, 9),
          over=at(-25, -34, wing(s, c[0], c[1]), 14) + at(25, -34, wing(s, c[0], c[1]), -14, -1, 1), body_marks=path("M-40,-44 Q0,-26 40,-44 V-34 Q0,-14 -40,-34 Z", "#5ab4f0"))
    c = ("#b9805a", "#8e5a3e", "#e8c49c", "#e8c49c")
    plush(s, "bear", c, 40, 35, 35, 62, pair(at(-31, -62, ear_round(s, 14, c[0], c[2]))), snout=dot(0, -19, 16, 12, c[2]) + nose(0, -25, 7), mouth=(0, -14, 1),
          body_marks=path("M-22,-52 H22 V4 H-22 Z", "#ff8fa8") + dot(-10, -30, 3) + dot(8, -20, 3) + dot(4, -40, 3), belly=False)
    c = ("#ffc98a", "#e09a55", "#fff4e0", "#ffb1ba")
    plush(s, "hamster", c, 38, 31, 29, 46, pair(at(-27, -52, ear_round(s, 12, c[0], "#ffb1ba"))), marks=path("M-9,-70 Q0,-40 0,-30 Q0,-40 9,-70 Z", "#fff4e0") + pair(dot(-24, -13, 15, 12, "#fff4e0")), snout=nose(0, -22, 5, "#ff7b9c"), mouth=(0, -13, .9))
    c = ("#a8704a", "#7a4a35", "#d8a878", "#6b4030")
    plush(s, "beaver", c, 35, 31, 29, 52, pair(at(-26, -54, ear_round(s, 9, c[0], "#6b4030"))), snout=dot(0, -17, 16, 11, "#d8a878") + nose(0, -24, 7) + path("M-6,-12 H6 V-1 H-6 Z", "#ffffff", INK, 2.6) + line("M0,-12 V-2", INK, 2), mouth=(0, -12, .01),
          tail=s.toon(blob([(4, 4), (-22, 10), (-42, 2), (-46, -12), (-30, -16), (0, -8)]), "#6b4030", line("M-40,-12 L-8,8 M-28,-16 L4,4 M-40,4 L-24,-16 M-26,10 L-8,-10", "#4f2d24", 2.6), W), tail_at=(-22, -8))
    c = ("#f2f0fa", "#c6bfdc", "#ffffff", "#ffffff")
    plush(s, "kitten", c, 35, 30, 23, 44, pair(at(-24, -50, ear_tip(s, 12, 24, c[0], "#ffb1ba"), -8)), marks=path("M-60,-60 H-6 Q-4,-40 -22,-24 H-60 Z", "#ffb35c") + path("M12,-70 H50 V-44 Q20,-40 12,-70 Z", "#8d7aa4"), snout=nose(0, -20, 4.6, "#ff7b9c") + line("M-20,-15 l-15,-3 M20,-15 l15,-3 M-20,-11 l-14,3 M20,-11 l14,3", INK, 2), mouth=(0, -11, .9),
          tail=line("M0,0 C-26,4 -34,-16 -24,-34", INK, 14) + line("M0,0 C-26,4 -34,-16 -24,-34", "#ffb35c", 7), tail_at=(-18, -10))
    c = ("#fff2e0", "#dcc3a4", "#ffffff", "#fff2e0")
    plush(s, "dog", c, 36, 32, 27, 50, marks=path("M10,-80 H60 V-26 Q22,-22 12,-46 Z", "#c98a5a"), snout=dot(0, -17, 15, 11, "#ffffff") + nose(0, -24, 7), top=at(-30, -50, ear_flop(s, "#c98a5a", "#a0663e"), 14) + at(30, -50, ear_flop(s, "#c98a5a", "#a0663e"), -14, -1, 1), mouth=(0, -12, 1.1),
          tail=line("M0,0 C-14,-2 -26,-12 -26,-26", INK, 16) + line("M0,0 C-14,-2 -26,-12 -26,-26", c[0], 8), tail_at=(-22, -12), body_marks=path("M-40,-46 Q0,-32 40,-46 V-37 Q0,-22 -40,-37 Z", "#e8505a") + dot(0, -30, 5, 5, "#ffd23c", INK, 2.4))
    c = ("#e86a4a", "#b8432f", "#ffd9a0", "#ffb03c")
    plush(s, "rooster", c, 30, 29, 31, 48, snout=beak(s, -18, 12, 9) + dot(0, -4, 6, 8, "#ff4a5a", INK, 3), top=s.toon(fluff(0, -60, 15, 9, 5, 3), "#ff4a5a", "", W), arms=False, mouth=(0, -4, .01), eyes=(-12, 12, -35, 8.6),
          over=at(-25, -36, wing(s, "#ffb35c", "#e08a3c"), 14) + at(25, -36, wing(s, "#ffb35c", "#e08a3c"), -14, -1, 1),
          tail=s.toon(leaf(6, 8, 200, 46, 15), "#3f7a8c", "", W) + s.toon(leaf(6, 8, 228, 50, 15), "#5ab09a", "", W) + s.toon(leaf(6, 8, 256, 44, 14), "#ffd23c", "", W), tail_at=(-22, -20))
    c = ("#8a86a4", "#5f5a7a", "#efeaf8", "#4a4460")
    plush(s, "badger", c, 35, 31, 29, 50, pair(at(-27, -53, ear_round(s, 9, "#4a4460", "#efeaf8"))), marks=path("M-60,-80 H60 V10 H-60 Z", "#fbf8ff") + pair(path("M-24,-80 C-8,-60 -8,-30 -20,-10 C-32,-20 -34,-60 -24,-80 Z", "#4a4460")), snout=nose(0, -20, 6.4), mouth=(0, -11, .9))


def desert(s):
    c, d = "#e8b46a", "#c08a45"
    legs = "".join(s.toon(box(x, -48, 15, 48, 6), c, low(-26, d), W) for x in (-44, -24, 14, 34))
    s.part("camel_b", legs + s.toon(blob([(-56, -58), (-46, -84), (-32, -116), (-14, -90), (2, -88), (18, -116), (34, -88), (52, -78), (56, -52), (36, -40), (-40, -40)]), c, low(-60, d) + path("M-60,-96 Q-30,-84 -6,-96 V-140 H-60 Z M4,-96 Q30,-84 40,-96 V-140 H4 Z", "#fff0cf", more='opacity=".0"'), W)
           + s.toon("M-20,-94 Q-6,-86 6,-94 L14,-60 Q-6,-52 -26,-60 Z", "#e8505a", line("M-24,-72 Q-6,-64 14,-72", "#ffd23c", 5), W) + s.toon("M40,-60 C62,-56 64,-84 60,-112 L84,-112 C90,-76 84,-40 50,-40 Z", c, side(74, d), W))
    s.part("camel_h", pair(at(-24, -44, ear_round(s, 8, c, "#ffc0a0"))) + s.toon(tufts(0, -52, 12, 8, 7, .4), "#a86a35", "", 3.4) + skull(s, c, d, 28, 27) + s.toon(ell(0, -12, 25, 14), "#f8dcaa", low(-7, "#e0ba80"), W) + dot(-8, -16, 2.6, 3.2, "#8a5a30") + dot(8, -16, 2.6, 3.2, "#8a5a30"))
    s.part("camel_t", line("M0,0 C-10,4 -12,14 -10,24", INK, 10) + line("M0,0 C-10,4 -12,14 -10,24", c, 4) + s.toon(tufts(-10, 30, 5, 8, 7, .3), "#a86a35", "", 3))
    rig("camel", (74, -104), (-12, 12, -34, 8.6), (0, -6, .9), (-54, -62))
    # Cactus.
    c, d = "#6fc06a", "#46934f"
    sp = lambda pts: "".join(line(f"M{x - 4},{y - 3} L{x},{y} L{x + 4},{y - 3}", "#d8f2b8", 2.4) for x, y in pts)
    s.part("cactus_b", s.toon("M-30,-40 H-46 C-60,-40 -62,-54 -62,-74 C-62,-88 -42,-88 -42,-74 V-62 H-30 Z", c, low(-52, d), W) + s.toon("M30,-52 H42 C58,-52 60,-66 60,-88 C60,-102 40,-102 40,-88 V-74 H30 Z", c, low(-64, d), W) + s.toon("M-34,0 C-38,-40 -36,-118 0,-120 C36,-118 38,-40 34,0 Q0,6 -34,0 Z", c, side(14, d) + sp(((-16, -100), (14, -104), (-22, -28), (0, -20), (22, -34), (-4, -112))), W))
    rig("cactus", (0, -50), (-14, 14, -28, 9.4), (0, -8, 1.1))
    c = ("#ffe0ae", "#e8b87a", "#fff8ea", "#fff8ea")
    plush(s, "fennec", c, 32, 27, 22, 42, at(-24, -42, ear_tip(s, 20, 54, c[0], "#ffb1ba"), -20) + at(24, -42, ear_tip(s, 20, 54, c[0], "#ffb1ba"), 20, -1, 1), marks=pair(dot(-21, -12, 14, 11, "#fff8ea")), snout=nose(0, -18, 5.4), mouth=(0, -10, .9),
          tail=s.toon(blob([(4, 4), (-22, 8), (-44, -8), (-48, -28), (-30, -26), (-6, -12)]), c[0], path("M-70,-40 H-34 V20 H-70 Z", "#fff8ea"), W), tail_at=(-16, -8))
    # Tortoise.
    shell = s.toon("M-46,-14 C-46,-70 38,-70 38,-14 Z", "#c98a4a", low(-28, "#9a6232") + "".join(s.toon(blob([(x - 11, y + 6), (x - 7, y - 8), (x + 7, y - 8), (x + 11, y + 6), (x, y + 11)]), "#f0c06a", "", 2.6) for x, y in ((-22, -32), (4, -42), (24, -28), (-2, -20))), W)
    s.part("tortoise_b", foot(s, -32, "#9dc06a", 12, 10, -8) + foot(s, 20, "#9dc06a", 12, 10, -8) + shell + s.toon(box(-50, -20, 92, 11, 5), "#e8b46a", "", W))
    s.part("tortoise_h", skull(s, "#b4d47c", "#86ac54", 26, 24))
    s.part("tortoise_t", s.toon(leaf(8, 0, 170, 22, 9), "#9dc06a", "", W))
    rig("tortoise", (52, -26), (-9, 11, -29, 8.4), (2, -11, .9), (-46, -12))
    # Snake in a coil.
    c, d = "#ff9fb8", "#e06a92"
    coil = lambda y, w, h: s.toon(ell(0, y, w, h), c, low(y + 2, d) + "".join(dot(x, y - 2, 6, 5, "#ffe08a") for x in range(-int(w) + 12, int(w), 22)), W)
    s.part("snake_b", coil(-13, 48, 14) + coil(-32, 37, 13) + coil(-49, 25, 12))
    s.part("snake_t", s.toon("M0,-6 C-14,-8 -24,-16 -30,-32 C-16,-28 -4,-20 6,6 Z", c, "", W) + dot(-27, -30, 5, 5, "#ffe08a", INK, 3))
    s.part("snake_h", skull(s, c, d, 30, 26, dot(-20, -40, 5, 4, "#ffe08a") + dot(20, -40, 5, 4, "#ffe08a")) + line("M0,-4 V8 M0,8 l-5,6 M0,8 l5,6", "#e8505a", 3))
    rig("snake", (0, -52), (-13, 13, -31, 9), (0, -10, 1), (-40, -14))
    c = ("#8fdcb4", "#58b48c", "#f4ffd8", "#ffb35c")
    plush(s, "gecko", c, 37, 28, 21, 44, marks="".join(dot(x, y, 4.4, 4, "#ffb35c") for x, y in ((-24, -44), (0, -50), (24, -44))), mouth=(0, -12, 1.3), eyes=(-20, 20, -34, 10), snout=dot(-4, -22, 1.8, fill=INK) + dot(4, -22, 1.8, fill=INK),
          tail=line("M0,0 C-22,6 -46,0 -40,-20 C-36,-32 -22,-26 -28,-16", INK, 15) + line("M0,0 C-22,6 -46,0 -40,-20 C-36,-32 -22,-26 -28,-16", c[0], 7.4), tail_at=(-12, -8))
    c = ("#d8a070", "#b0744a", "#fff0dc", "#ffc0a0")
    plush(s, "jerboa", c, 30, 27, 23, 36, at(-19, -46, ear_long(s, 11, 44, c[0], "#ffb1ba"), -20) + at(19, -46, ear_long(s, 11, 44, c[0], "#ffb1ba"), 20, -1, 1), snout=nose(0, -20, 5, "#ff7b9c") + line("M-16,-15 l-16,-3 M16,-15 l16,-3", INK, 2), mouth=(0, -11, .9), eyes=(-13, 13, -31, 9.6), long=16,
          tail=line("M0,0 C-30,6 -44,-20 -40,-44", INK, 9) + line("M0,0 C-30,6 -44,-20 -40,-44", c[0], 3.6) + s.toon(tufts(-40, -50, 6, 9, 8, .3), "#6b4030", "", W), tail_at=(-16, -8))
    c = ("#c9a27c", "#9a7354", "#f8e8cc", "#ffb03c")
    plush(s, "owl", c, 37, 34, 32, 48, pair(at(-26, -58, ear_tip(s, 9, 20, c[0], c[1]), -18)), marks=pair(dot(-15, -36, 17, 17, "#f8e8cc")), snout=path("M-6,-26 Q0,-31 6,-26 L0,-14 Z", "#ffb03c", INK, 3), arms=False, eyes=(-15, 15, -36, 11.4), mouth=(0, -6, .7),
          over=at(-27, -36, wing(s, "#9a7354", "#7a5840"), 14) + at(27, -36, wing(s, "#9a7354", "#7a5840"), -14, -1, 1), body_marks=line("M-9,-24 q4,5 8,0 M2,-24 q4,5 8,0 M-4,-15 q4,5 8,0", "#c9a27c", 3))


def sheets():
    s = Sheet("folk2", (-150, -210, 300, 280), .8)
    village(s)
    desert(s)
    return [s]
