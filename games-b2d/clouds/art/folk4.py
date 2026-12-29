"""The animals of the city roofs and of the moon, the two winds, and the small marks of the clouds."""
from folk2 import beak, wing
from kit import *


def city(s):
    c = ("#a9b2d4", "#7b86b4", "#d8def2", "#ff8fa0")
    plush(s, "pigeon", c, 30, 28, 31, 46, snout=beak(s, -19, 9, 7), arms=False, mouth=(0, -6, .5), eyes=(-12, 12, -34, 8.8), body_marks=path("M-40,-50 H40 V-38 Q0,-22 -40,-38 Z", "#6ac0a8") + path("M-40,-56 H40 V-46 Q0,-32 -40,-46 Z", "#9a7ad0"),
          over=at(-26, -34, wing(s, "#7b86b4", "#5b6494"), 14) + at(26, -34, wing(s, "#7b86b4", "#5b6494"), -14, -1, 1))
    c = ("#5b5478", "#403a5a", "#7d769c", "#ffffff")
    plush(s, "cat", c, 36, 30, 27, 46, pair(at(-25, -50, ear_tip(s, 13, 26, c[0], "#ffb1ba"), -8)), marks=dot(0, -8, 17, 11, "#ffffff"), snout=nose(0, -19, 5, "#ff7b9c") + line("M-20,-14 l-16,-3 M20,-14 l16,-3 M-20,-10 l-15,3 M20,-10 l15,3", INK, 2), mouth=(0, -11, .9),
          tail=line("M0,0 C-30,6 -44,-8 -40,-30", INK, 14) + line("M0,0 C-30,6 -44,-8 -40,-30", c[0], 7), tail_at=(-18, -10))
    c = ("#9a9ab4", "#6f6f8c", "#dcdcec", "#4a4460")
    plush(s, "raccoon", c, 37, 31, 28, 50, pair(at(-26, -52, ear_round(s, 11, c[0], "#dcdcec"))), marks=path("M-46,-40 Q0,-54 46,-40 V-24 Q20,-12 0,-26 Q-20,-12 -46,-24 Z", "#4a4460") + dot(0, -12, 15, 12, "#dcdcec"), snout=nose(0, -20, 6.4), mouth=(0, -11, 1),
          tail=s.toon(blob([(4, 4), (-20, 10), (-46, 0), (-54, -20), (-40, -28), (-10, -14)]), c[0], line("M-16,-20 L-10,14 M-32,-28 L-26,14 M-48,-34 L-42,8", "#4a4460", 7), W), tail_at=(-18, -10))
    # Bat, the electrician.
    c = ("#7a68a8", "#5a4a84", "#b8a8dc", "#7a68a8")
    plush(s, "bat", c, 34, 30, 24, 42, pair(at(-24, -48, ear_tip(s, 15, 32, c[0], "#ffb1ba"), -12)), snout=nose(0, -19, 5, "#ff7b9c"), arms=False, mouth=(0, -10, 1), top=s.toon("M-24,-52 C-24,-74 24,-74 24,-52 Q0,-60 -24,-52 Z", "#ffd23c", "", W) + s.toon("M-28,-52 Q0,-64 28,-52 Q0,-46 -28,-52 Z", "#f0a83c", "", 3),
          back=pair(at(-14, -40, s.toon("M6,0 C-16,-22 -40,-24 -56,-14 C-50,-6 -50,4 -52,12 C-42,6 -34,8 -30,18 C-22,10 -12,12 -6,20 Z", "#5a4a84", line("M0,0 L-52,-12 M0,2 L-30,18", "#403366", 3), W))))
    c = ("#e07f3c", "#b0562a", "#fff0dc", "#fff0dc")
    tail = s.toon(blob([(6, 4), (-16, 12), (-42, -2), (-46, -40), (-28, -64), (-8, -56), (-20, -40), (-20, -16)]), c[0], path(blob([(-20, 4), (-36, -6), (-38, -38), (-26, -54), (-24, -38), (-26, -14)]), "#f0a860"), W)
    plush(s, "squirrel", c, 32, 29, 24, 46, pair(at(-22, -48, ear_tip(s, 8, 26, c[0], "#fff0dc"), -6)), marks=pair(dot(-19, -13, 13, 11, "#fff0dc")), snout=nose(0, -20, 5), mouth=(0, -12, .9), tail=tail, tail_at=(-14, -6),
          top=s.toon("M-24,-46 Q0,-58 24,-46 L22,-40 Q0,-50 -22,-40 Z", "#5ab4f0", "", 3))
    # Ladybird.
    s.part("ladybird_b", line("M-22,-8 L-34,2 M22,-8 L34,2", INK, 6) + s.toon(blob([(-32, -24), (-20, -46), (0, -52), (20, -46), (32, -24), (18, -4), (-18, -4)]), "#ff5a5a", low(-18, "#c93a48") + line("M0,-60 V4", INK, 4) + dot(-16, -32, 6, 6, INK) + dot(16, -32, 6, 6, INK) + dot(-14, -14, 5, 5, INK) + dot(14, -14, 5, 5, INK), W))
    s.part("ladybird_h", pair(line("M-8,-42 C-10,-56 -18,-60 -22,-58", INK, 5) + dot(-23, -58, 5, 5, "#ff5a5a", INK, 3)) + skull(s, "#4a3c58", "#332a44", 31, 27, pair(dot(-13, -28, 15, 15, "#ffe4d0")) + dot(0, -12, 20, 11, "#ffe4d0")))
    rig("ladybird", (0, -38), (-12, 12, -29, 9), (0, -11, 1))
    c = ("#c9b08a", "#9c8260", "#f0e2c4", "#8a6f50")
    plush(s, "sloth", c, 37, 31, 30, 54, marks=dot(0, -26, 28, 24, "#f0e2c4") + pair(path(blob([(-6, -34), (-18, -38), (-34, -24), (-28, -18), (-12, -24)]), "#8a6f50")), snout=nose(0, -20, 6.4), mouth=(0, -12, 1.1), top=s.toon(tufts(0, -61, 13, 8, 8, .5, 4), c[0], "", 3.4),
          body_marks=path("M-20,-50 H20 V4 H-20 Z", "#5ab4f0") + line("M-20,-50 L-28,-60 M20,-50 L28,-60", "#5ab4f0", 6), belly=False)
    c = ("#fbfbff", "#c9cbe0", "#ffffff", "#3a3450")
    plush(s, "panda", c, 39, 34, 32, 52, pair(at(-30, -58, ear_round(s, 12, "#3a3450", "#5b5478"))), marks=pair(path(blob([(-6, -40), (-18, -48), (-31, -34), (-28, -22), (-12, -26)]), "#3a3450")), snout=nose(0, -23, 6), mouth=(0, -14, .9), top=s.toon("M-32,-58 C-34,-78 20,-84 26,-62 C14,-58 -14,-54 -32,-58 Z", "#ff7a5c", "", W) + dot(-4, -77, 4, 4, "#ff7a5c", INK, 3), body_marks=path("M-40,-60 H40 V-34 Q0,-24 -40,-34 Z", "#3a3450"))


def moon(s):
    glass = lambda x, y, r: dot(x, y, r, r, "#ffffff", INK, 4, 'fill-opacity=".10"') + shine(x - r * .55, y - r * .55, r * .26, r * .13, -40, .9)
    c = ("#d8dcf0", "#a4aace", "#ffffff", "#ffb1c4")
    plush(s, "moonmouse", c, 34, 29, 23, 40, pair(at(-28, -52, ear_round(s, 19, c[0], "#c9a8f0"))), snout=nose(0, -20, 5, "#c98af0", 1) + line("M-18,-15 l-15,-3 M18,-15 l15,-3", INK, 2), top=line("M-4,-56 C-8,-70 2,-78 6,-80", INK, 4) + dot(6, -82, 6, 6, "#ffe27a", INK, 3), mouth=(0, -10, .9),
          tail=line("M0,0 C-24,6 -44,-6 -38,-26", INK, 9) + line("M0,0 C-24,6 -44,-6 -38,-26", "#c9a8f0", 3.6), tail_at=(-16, -8))
    # Rover: a small car with one eye on a neck.
    wheel = lambda x: dot(x, -13, 14, 14, "#4a4460", INK, 4) + dot(x, -13, 6, 6, "#c9cbe0", INK, 2.4)
    s.part("rover_b", line("M10,-50 V-84", INK, 12) + line("M10,-50 V-84", "#c9cbe0", 5) + s.toon(box(-46, -52, 92, 32, 12), "#ff9a5c", low(-34, "#d86a3a") + path("M-46,-46 H46 V-41 H-46 Z", "#fff0dc") + dot(-28, -31, 4, 4, "#ffe27a", INK, 2) + dot(-14, -31, 4, 4, "#7ae0c0", INK, 2), W) + wheel(-32) + wheel(0) + wheel(32)
           + s.toon(blob([(-34, -54), (-58, -68), (-54, -78), (-28, -62)]), "#5ab4f0", line("M-48,-76 L-40,-58", "#ffffff", 2.4), 3.4))
    s.part("rover_h", s.toon(box(-27, -44, 54, 42, 16), "#f4f2ff", low(-14, "#c3c0dc"), W) + s.toon(box(-20, -37, 40, 26, 11), "#2c2a4c", "", 3) + line("M0,-44 V-58", INK, 4) + dot(0, -60, 5, 5, "#ff5a78", INK, 3))
    rig("rover", (10, -78), (-9, 9, -26, 7.6), (0, -5, .01))
    c = ("#c9b8f4", "#9a84d4", "#f4ecff", "#f4ecff")
    plush(s, "moonrabbit", c, 34, 30, 25, 46, at(-14, -52, ear_long(s, 12, 54, c[0], "#ffc4e4"), -10) + at(16, -50, s.toon(blob([(-7, 4), (-10, -26), (6, -40), (28, -26), (30, -12), (14, -20), (8, 4)]), c[0], "", W)), snout=nose(0, -21, 5, "#ff7b9c"), mouth=(0, -12, .9), top=s.toon(star_(0, -50, 7, 5, .5, -90, True), "#ffe27a", "", 2.6))
    # A star that fell down.
    s.part("starling_b", s.toon(star_(0, -44, 48, 5, .56, -90, True), "#ffe27a", low(-30, "#f2b33c") + shine(-14, -66, 8, 5), 5))
    rig("starling", (0, -40), (-11, 11, -12, 9), (0, 5, 1))
    # Moon cat with a glass helmet.
    c = ("#8fd8e8", "#5aa8c4", "#eafcff", "#ffffff")
    plush(s, "mooncat", c, 32, 27, 25, 42, pair(at(-22, -45, ear_tip(s, 10, 20, c[0], "#ffb1ba"), -8)), snout=nose(0, -18, 4.6, "#ff7b9c"), top=glass(0, -30, 43), mouth=(0, -10, .9), body_marks=path("M-40,-50 H40 V-38 H-40 Z", "#ffffff") + dot(0, -22, 6, 6, "#ff7a9c", INK, 2.4), belly=False,
          tail=line("M0,0 C-26,4 -40,-10 -36,-30", INK, 12) + line("M0,0 C-26,4 -40,-10 -36,-30", c[0], 5.4), tail_at=(-16, -8))
    c = ("#fbfbff", "#c3c8e4", "#ffffff", "#ff8f5c")
    face = blob([(-28, -26), (-18, -48), (0, -52), (18, -48), (28, -26), (16, -7), (-16, -7)])
    plush(s, "astro", c, 41, 36, 33, 50, snout=s.toon(face, "#ffc98a", low(-14, "#e09a55") + path("M-7,-70 Q0,-44 0,-34 Q0,-44 7,-70 Z", "#fff4e0") + pair(dot(-18, -14, 11, 9, "#fff4e0")), 3.4) + nose(0, -24, 4.6, "#ff7b9c"), eyes=(-12, 12, -32, 8), mouth=(0, -16, .8),
          body_marks=s.toon(box(-15, -32, 30, 18, 4), "#5a6494", "", 2.6) + dot(-7, -23, 3.4, fill="#ff5a78") + dot(5, -23, 3.4, fill="#7ae0c0"), belly=False, back=s.toon(box(-38, -52, 76, 40, 12), "#a4aace", "", W))
    # Moon calf.
    c, d = "#f4f0ff", "#c3bce4"
    legs = "".join(s.toon(box(x, -26, 14, 26, 5), c, path(f"M{x},-9 h14 v12 h-14 Z", "#6b5f9a"), W) for x in (-34, -16, 10, 26))
    s.part("mooncalf_b", legs + s.toon(blob([(-42, -40), (-34, -62), (0, -66), (34, -60), (44, -40), (32, -22), (-30, -22)]), c, low(-34, d) + dot(-20, -52, 13, 9, "#a898e0") + dot(16, -36, 11, 8, "#a898e0"), W))
    s.part("mooncalf_h", pair(at(-28, -42, s.toon(blob([(6, -4), (-14, -10), (-22, 2), (-6, 8)]), c, dot(-9, 0, 7, 4, "#ffc4e4"), W))) + pair(at(-15, -52, s.toon("M-5,6 C-8,-6 -8,-10 -10,-16 C0,-16 6,-4 6,6 Z", "#ffe27a", "", 3.4))) + skull(s, c, d, 30, 29, dot(-16, -40, 13, 13, "#a898e0")) + s.toon(ell(0, -12, 23, 13), "#ffc4e4", "", W) + dot(-8, -15, 2.6, 3.2, "#a05a8c") + dot(8, -15, 2.6, 3.2, "#a05a8c"))
    s.part("mooncalf_t", line("M0,0 C-14,2 -18,12 -16,24", INK, 9) + line("M0,0 C-14,2 -18,12 -16,24", c, 3.6) + dot(-16, 27, 5, 6, "#a898e0", INK, 3))
    rig("mooncalf", (40, -46), (-12, 12, -34, 9), (0, -6, .9), (-40, -46))
    # The last seed: it sleeps, and then it is the largest flower.
    s.part("seed_b", s.toon(blob([(-30, -22), (-14, -46), (0, -64), (14, -46), (30, -22), (16, 0), (-16, 0)]), "#c98a5a", low(-20, "#96603c") + line("M-14,-40 Q-4,-24 -12,-6 M12,-42 Q18,-24 12,-6", "#96603c", 3), W) + shine(-12, -40, 5, 8, 20))
    s.part("seed_h", "".join(at(0, -56, s.toon(blob([(-16, -38), (-24, -74), (0, -92), (24, -74), (16, -38)]), q, line("M0,-46 V-76", "#ffffff", 4), W), i * 36 + 18) for i, q in enumerate(["#ff8fc8", "#ffb35c", "#ffe27a", "#8fe0a0", "#7ac8ff"] * 2)) + skull(s, "#ffd23c", "#e8a02c", 47, 50, sy=4))
    s.part("seed_f", line("M0,6 C-8,-40 8,-80 0,-124", INK, 20) + line("M0,6 C-8,-40 8,-80 0,-124", "#5cc26a", 11) + s.toon(leaf(-2, -30, 208, 78, 26), "#5cc26a", line("M-12,-34 L-60,-58", "#3f9a52", 4), W) + s.toon(leaf(2, -44, -28, 78, 26), "#6fd07c", line("M12,-50 L60,-74", "#3f9a52", 4), W))
    rig("seed", (0, -24), (-8, 8, -14, 6), (0, 0, .8), None, (0, 0))


def winds(s):
    """A wind is a round head with a curl. The game draws its tail. The second one looks different also without colour."""
    for name, base, dark, lite in (("wind0", "#8ff2de", "#4fc4b8", "#e2fff6"), ("wind1", "#ffc49c", "#f0925c", "#fff0e0")):
        d = blob([(-27, 2), (-22, -20), (0, -29), (22, -20), (28, 2), (18, 22), (0, 27), (-18, 22)])
        g = s.toon(d, base, low(8, dark, .6) + dot(-9, -15, 9, 5, lite), W)
        if name == "wind0":
            curl = "M-6,-24 C-16,-46 14,-60 20,-42 C24,-28 6,-26 8,-38"
            g = line(curl, INK, 16) + line(curl, base, 8) + g + line("M-6,-24 C-14,-40 0,-50 8,-50", lite, 3)
        else:
            curls_ = "M-14,-22 C-34,-34 -26,-56 -12,-48 C-4,-42 -14,-34 -18,-40 M12,-24 C30,-36 26,-58 10,-50 C2,-44 12,-36 16,-42"
            g = line(curls_, INK, 15) + line(curls_, base, 7.4) + g
        s.part(name, g)
        s.part(name + "s", s.toon(leaf(0, 0, 180, 30, 11), base, low(2, dark, .5), W))
    # Marks of the clouds.
    s.part("cap", s.toon("M-30,8 C-26,-18 -4,-34 22,-34 C44,-34 56,-20 54,-2 C44,-10 34,-12 28,-6 C30,2 30,6 28,12 Q0,-2 -30,8 Z", "#ff8fa8", path("M-40,-14 L60,-34 V-24 L-40,-2 Z", "#fff0f4") + path("M-40,6 L60,-14 V-6 L-40,16 Z", "#fff0f4", more='opacity=".9"'), W) + dot(54, 4, 9, 9, "#ffffff", INK, W) + s.toon("M-34,10 C-20,-2 14,-4 32,8 L30,17 C12,8 -16,10 -32,20 Z", "#fff0f4", "", 3.4))
    s.part("bow", s.toon(blob([(0, 0), (-20, -14), (-27, 2), (-20, 15)]), "#5ab4f0", "", W) + s.toon(blob([(0, 0), (20, -14), (27, 2), (20, 15)]), "#5ab4f0", "", W) + dot(0, 0, 7, 7, "#8fd4ff", INK, 3.4))
    s.part("tuft", s.toon("M-14,10 C-20,-10 -10,-22 -2,-30 C0,-20 2,-16 8,-26 C16,-16 18,0 12,10 Z", "#ffffff", low(0, "#d5e2f7"), W))
    s.part("scarf", s.toon("M-54,-8 Q0,18 54,-8 L56,8 Q0,36 -56,8 Z", "#5ab4f0", "".join(path(f"M{x},-20 h12 l4,50 h-12 Z", "#ffffff", more='opacity=".85"') for x in (-44, -16, 12, 38)), W))


def sheets():
    s = Sheet("folk4", (-190, -230, 380, 300), .8)
    city(s)
    moon(s)
    winds(s)
    return [s]
