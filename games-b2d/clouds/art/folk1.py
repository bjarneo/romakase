"""The animals of the hills and of the savanna."""
from kit import *


def hills(s):
    # Snail: the house is the body, the head with its two stalks looks out of it.
    shell = s.toon(ell(-10, -46, 40, 38), "#ff9d6b", path("M-60,-34 C-30,-10 20,-10 40,-34 V20 H-60 Z", "#e0704a", more='opacity=".6"')
                   + line("M-10,-46 C-10,-54 2,-54 2,-44 C2,-32 -22,-32 -22,-48 C-22,-66 14,-68 16,-44 C18,-20 -36,-18 -36,-50", "#fff0d8", 6) + line("M-10,-46 C-10,-54 2,-54 2,-44 C2,-32 -22,-32 -22,-48 C-22,-66 14,-68 16,-44 C18,-20 -36,-18 -36,-50", "#c9543a", 2.6), W) + shine(-26, -68, 9, 5)
    slug = s.toon("M-56,0 C-50,-14 -20,-20 10,-20 C24,-22 26,-40 34,-44 C50,-46 56,-30 50,-14 C48,-4 44,0 38,0 Z", "#ffe08a", low(-8, "#e8b04c"), W)
    s.part("snail_b", slug + shell)
    s.part("snail_h", at(-12, -34, line("M0,8 V-14", INK, 10) + line("M0,8 V-14", "#ffe08a", 4)) + at(14, -34, line("M0,8 V-14", INK, 10) + line("M0,8 V-14", "#ffe08a", 4)) + skull(s, "#ffe08a", "#e8b04c", 25, 21))
    rig("snail", (42, -30), (-12, 14, -52, 9.4), (4, -13, .9))

    # Sheep: a cloud with legs.
    c = "#fffaf0"
    legs = "".join(s.toon(box(x, -22, 11, 22, 4), "#5b4658", "", W) for x in (-28, -10, 6, 20))
    s.part("sheep_b", legs + s.toon(fluff(0, -46, 42, 28, 12, 3), c, low(-38, "#d9cfe4", .8) + "".join(line(f"M{x},{y} q6,-7 12,0", "#d9cfe4", 3) for x, y in ((-28, -52), (-4, -60), (14, -48), (-14, -40))), W))
    s.part("sheep_h", pair(at(-31, -30, s.toon(blob([(6, -6), (-14, -8), (-22, 4), (-8, 10), (6, 6)]), "#6b5368", "", W))) + skull(s, "#6b5368", "#4c3a4c", 27, 27, dot(0, -10, 17, 13, "#8a6d84"), light=False) + s.toon(fluff(0, -48, 25, 14, 8, 5), c, low(2, "#d9cfe4", .8, 0).replace("M-200,2", "M-200,-44"), W))
    s.part("sheep_t", s.toon(fluff(-6, 0, 11, 10, 7, 2), c, "", W))
    rig("sheep", (36, -40), (-11, 11, -26, 8.6), (0, -9, .9), (-40, -48))

    # Frog.
    c, d, b = "#7fd65a", "#4aa845", "#f2ffc4"
    s.part("frog_b", foot(s, -26, d, 18, 9) + foot(s, 26, d, 18, 9) + pear(s, c, d, 33, 48, b, bw=.7) + arm(s, -16, -26, 92, c, 17, 6.5) + arm(s, 16, -26, 88, c, 17, 6.5))
    s.part("frog_h", pair(at(-20, -44, s.toon(ell(0, 0, 15, 15), c, "", W))) + s.toon(blob([(-42, -20), (-30, -40), (0, -46), (30, -40), (42, -20), (28, -2), (0, 2), (-28, -2)]), c, low(-14, d) + dot(-28, -14, 3, fill=d) + dot(28, -14, 3, fill=d) + dot(0, 4, 30, 14, b), W) + dot(-4, -30, 1.8, fill=INK) + dot(4, -30, 1.8, fill=INK))
    rig("frog", (0, -38), (-20, 20, -45, 10.4), (0, -17, 1.4))

    # Mouse with a kite.
    c = ("#b3a6d4", "#8576ab", "#f7f0ff", "#ffb7c8")
    plush(s, "mouse", c, 34, 29, 22, 46, pair(at(-29, -52, ear_round(s, 20, c[0], "#ffb7c8"))), snout=nose(0, -20, 5, "#ff7b9c", 1) + line("M-18,-16 l-16,-4 M-18,-12 l-15,3 M18,-16 l16,-4 M18,-12 l15,3", INK, 2),
          tail=line("M0,0 C-22,4 -40,-6 -36,-26", INK, 9) + line("M0,0 C-22,4 -40,-6 -36,-26", "#ffb7c8", 3.6), tail_at=(-16, -10), body_marks=path("M-40,-40 H40 V-26 H-40 Z", "#ff6f61") + path("M-40,-22 H40 V-12 H-40 Z", "#ff6f61"), belly=False, mouth=(0, -9, .9), long=19)

    # Mole, the miller.
    c = ("#7a6a92", "#574a70", "#c3b4d8", "#ffb1ba")
    cap = s.toon("M-27,-56 C-30,-84 30,-84 27,-56 C12,-62 -12,-62 -27,-56 Z", "#fff6e4", path("M-40,-64 C-10,-70 10,-70 40,-64 V-50 H-40 Z", "#e3d3bb"), W)
    plush(s, "mole", c, 36, 31, 27, 50, snout=s.toon(ell(0, -22, 17, 12), "#c3b4d8", "", 0) + nose(0, -28, 8, "#ff7b9c", 1), top=cap, body_marks=path("M-18,-46 H18 V0 H-18 Z", "#fff6e4") + line("M-18,-44 L-26,-56 M18,-44 L26,-56", "#fff6e4", 5), er=7, mouth=(0, -12, .9))

    # Pig.
    c = ("#ffb0c0", "#ee7f9b", "#ffd6dd", "#c9607c")
    plush(s, "pig", c, 40, 34, 33, 54, pair(at(-28, -58, at(0, 0, ear_tip(s, 12, 24, c[0], "#ee7f9b"), -24))), snout=s.toon(ell(0, -24, 16, 11.5), "#ff8fa8", "", 3.4) + dot(-5.5, -24, 2.8, 4, "#a83f5e") + dot(5.5, -24, 2.8, 4, "#a83f5e"),
          tail=line("M0,0 C-14,-2 -10,-16 -18,-14 C-26,-10 -16,0 -26,2", INK, 9) + line("M0,0 C-14,-2 -10,-16 -18,-14 C-26,-10 -16,0 -26,2", "#ff8fa8", 3.4), tail_at=(-28, -20), mouth=(0, -9, 1), eyes=(-19, 19, -39, 8.6))

    # Rabbit.
    c = ("#f3d9b8", "#d3ab80", "#fff8ea", "#fff8ea")
    plush(s, "rabbit", c, 35, 30, 25, 50, at(-14, -52, ear_long(s, 12, 54, c[0], "#ffb1ba"), -10) + at(16, -52, ear_long(s, 12, 50, c[0], "#ffb1ba"), 16), snout=dot(0, -16, 13, 9, "#fff8ea") + nose(0, -22, 5, "#ff7b9c"),
          tail=s.toon(fluff(-4, 0, 10, 10, 7), "#ffffff", "", W), tail_at=(-22, -16), mouth=(0, -13, .9))

    # Hedgehog.
    f, d = "#ffe4c2", "#e8bd94"
    s.part("hedgehog_b", s.toon(tufts(-4, -36, 36, 34, 20, .2, 5, 0), "#8d6350", low(-26, "#5f3d33"), W) + foot(s, -13, d) + foot(s, 14, d) + s.toon(blob([(-18, -40), (0, -46), (20, -40), (25, -18), (12, -4), (-10, -4), (-22, -18)]), f, low(-14, d), W) + arm(s, -14, -32, 100, f, 15, 6.5) + arm(s, 18, -32, 80, f, 15, 6.5))
    s.part("hedgehog_h", s.toon(tufts(-2, -34, 36, 33, 20, .22, 8, 0), "#8d6350", line("M-24,-54 l-6,-7 M-6,-62 l-1,-8 M14,-60 l5,-7 M-32,-38 l-8,-2", "#b98a6c", 3.4), W) + s.toon(blob([(-27, -26), (-16, -44), (2, -47), (22, -44), (30, -26), (18, -5), (2, -1), (-14, -5)]), f, low(-14, d), W) + nose(2, -20, 5.6, kind=1))
    rig("hedgehog", (2, -38), (-10, 15, -29, 8), (2, -10, .9))


def savanna(s):
    # Elephant: large, with a trunk that the game moves.
    c, d, p = "#a9b7dc", "#7d8cbd", "#ffb9c6"
    legs = "".join(s.toon(box(x, -40, 30, 40, 9), c, low(-22, d) + "".join(dot(x + 7 + i * 8, -2, 4, 5, "#f4f0ff") for i in range(3)), W) for x in (-52, 22))
    s.part("elephant_b", legs + s.toon(blob([(-60, -58), (-44, -104), (0, -116), (44, -104), (60, -58), (44, -22), (-44, -22)]), c, low(-54, d) + dot(0, -42, 34, 28, "#c6d1ec"), W))
    ear = s.toon(blob([(10, -30), (-20, -46), (-50, -26), (-52, 10), (-28, 32), (4, 20)]), c, path(blob([(2, -18), (-18, -32), (-38, -18), (-40, 8), (-24, 20), (0, 10)]), p), W)
    s.part("elephant_h", at(-34, -54, ear) + at(34, -54, ear, 0, -1, 1) + skull(s, c, d, 46, 44, dot(-24, -28, 9, 6, p) + dot(24, -28, 9, 6, p)) + s.toon(fluff(0, -84, 13, 8, 7, 3), "#6b78a8", "", 3.4))
    s.part("elephant_f", s.toon("M-14,-6 C-15,14 -17,30 -10,44 C-2,58 20,58 26,46 C29,38 18,32 14,38 C10,42 6,38 8,28 C10,16 13,4 14,-6 Z", c, "".join(line(f"M-16,{y} Q0,{y + 7} 16,{y}", d, 3) for y in (6, 17, 28)), W))
    s.part("elephant_t", line("M0,0 C-14,2 -22,12 -20,26", INK, 10) + line("M0,0 C-14,2 -22,12 -20,26", c, 4) + s.toon(tufts(-20, 32, 6, 9, 7, .3), "#6b78a8", "", 3))
    rig("elephant", (0, -84), (-19, 19, -48, 10), (15, -13, .8), (-54, -70), (0, -106))

    # Lion.
    c = ("#ffc75a", "#e09a34", "#fff0c4", "#fff0c4")
    mane = s.toon(tufts(0, -34, 47, 44, 16, .2, 4, 0), "#c4622e", dot(0, -34, 40, 37, "#e07f3c"), W)
    plush(s, "lion", c, 35, 31, 29, 54, mane + pair(at(-27, -58, ear_round(s, 11, c[0], "#e09a34"))), snout=dot(0, -17, 15, 11, "#fff0c4") + nose(0, -23, 7),
          tail=line("M0,0 C-26,2 -40,-10 -38,-30", INK, 11) + line("M0,0 C-26,2 -40,-10 -38,-30", c[0], 4.6) + s.toon(tufts(-38, -36, 8, 10, 9, .3), "#c4622e", "", W), tail_at=(-24, -12), mouth=(0, -12, 1))

    # Giraffe: a long neck.
    c, d, sp = "#ffd67a", "#e6a944", "#c97a3a"
    spots = lambda pts: "".join(path(blob([(x - r, y), (x - r * .3, y - r), (x + r, y - r * .4), (x + r * .6, y + r * .8), (x - r * .5, y + r * .9)]), sp) for x, y, r in pts)
    legs = "".join(s.toon(box(x, -54, 14, 54, 5), c, path(f"M{x},-9 h14 v12 h-14 Z", "#7a4a35") + low(-30, d), W) for x in (-30, -12, 8, 24))
    s.part("giraffe_b", legs + s.toon(blob([(-36, -62), (-26, -88), (10, -92), (18, -120), (22, -168), (42, -168), (42, -110), (40, -66), (20, -48), (-24, -48)]), c, low(-62, d) + spots([(-20, -72, 8), (2, -64, 7), (18, -84, 8), (30, -108, 7), (28, -132, 6), (36, -152, 6), (-6, -84, 6), (30, -62, 6)]), W))
    s.part("giraffe_h", pair(at(-11, -54, line("M0,8 V-10", INK, 11) + line("M0,8 V-10", c, 4) + dot(0, -13, 6, 6, "#7a4a35", INK, 3))) + pair(at(-28, -42, s.toon(blob([(6, -4), (-16, -10), (-22, 2), (-6, 8)]), c, dot(-10, 0, 8, 4, "#ffc0a0"), W))) + skull(s, c, d, 28, 28, spots([(-14, -46, 6), (15, -48, 5)]))
           + s.toon(ell(0, -13, 23, 14), "#fff0cf", low(-8, "#e8cf9c"), W) + dot(-8, -16, 2.6, 3.4, "#7a4a35") + dot(8, -16, 2.6, 3.4, "#7a4a35"))
    s.part("giraffe_t", line("M0,0 C-12,4 -16,14 -14,26", INK, 9) + line("M0,0 C-12,4 -16,14 -14,26", c, 3.4) + s.toon(tufts(-14, 32, 5, 8, 7, .3), "#7a4a35", "", 3))
    rig("giraffe", (32, -160), (-12, 13, -34, 8.4), (0, -7, .8), (-34, -78))

    # Hippo.
    c, d = "#b58ac0", "#8a609a"
    s.part("hippo_b", foot(s, -26, d, 17, 10, -7) + foot(s, 26, d, 17, 10, -7) + pear(s, c, d, 46, 62, "#d9b8e0", bw=.68) + arm(s, -34, -42, 106, c, 22, 10) + arm(s, 34, -42, 74, c, 22, 10))
    s.part("hippo_h", pair(at(-26, -66, ear_round(s, 11, c, "#ffb1ba"))) + skull(s, c, d, 40, 35) + s.toon(blob([(-46, -20), (-32, -36), (0, -40), (32, -36), (46, -20), (34, 2), (0, 7), (-34, 2)]), "#cda3d6", low(-10, "#a67cb4", .7), W) + dot(-14, -28, 4, 5, "#6b4478") + dot(14, -28, 4, 5, "#6b4478") + shine(-30, -26, 7, 4))
    rig("hippo", (0, -50), (-18, 18, -49, 9), (0, -13, 1.5))

    # Zebra: the game shows it brown until the rain washes it.
    c = ("#fdfbff", "#cfc8dc", "#fdfbff", "#4a3c58")
    st = "#4a3c58"
    stripes = line("M-46,-52 Q-26,-50 -20,-42 M-46,-38 Q-28,-38 -24,-32 M46,-52 Q26,-50 20,-42 M46,-38 Q28,-38 24,-32 M-12,-72 Q-8,-60 -4,-54 M12,-72 Q8,-60 4,-54", st, 6)
    plush(s, "zebra", c, 34, 32, 27, 56, pair(at(-24, -58, ear_tip(s, 9, 26, c[0], "#ffb1ba"))), marks=stripes, snout=s.toon(ell(0, -14, 21, 14), "#6b5a7a", low(-8, "#4a3c58"), W) + dot(-7, -18, 2.6, 3.4, INK) + dot(7, -18, 2.6, 3.4, INK), top=s.toon(tufts(0, -64, 9, 16, 9, .25, 2), st, "", W),
          body_marks=line("M-40,-46 Q-18,-44 -8,-36 M-40,-30 Q-18,-30 -8,-24 M-40,-14 Q-16,-14 -8,-10 M40,-46 Q18,-44 8,-36 M40,-30 Q18,-30 8,-24 M40,-14 Q16,-14 8,-10", st, 6), belly=False, eyes=(-14, 14, -40, 8.4), mouth=(0, -7, .9),
          tail=line("M0,0 C-14,2 -20,12 -18,24", INK, 9) + line("M0,0 C-14,2 -20,12 -18,24", "#fdfbff", 3.4) + s.toon(tufts(-18, 30, 5, 8, 7, .3), st, "", 3), tail_at=(-22, -22))

    # Meerkat.
    c = ("#e8c08a", "#c4935a", "#fff2da", "#a8764a")
    mask = pair(at(-15, -34, dot(0, 0, 13, 12, "#8a5a3c")))
    plush(s, "meerkat", c, 30, 28, 19, 72, pair(at(-28, -40, ear_round(s, 8, "#8a5a3c", "#6b4430"))), marks=mask, snout=dot(0, -14, 12, 9, "#fff2da") + nose(0, -19, 5.4), mouth=(0, -10, .8), eyes=(-14, 14, -33, 8), arm_turn=(70, 110), long=20,
          tail=line("M0,0 C-20,8 -36,2 -44,-8", INK, 13) + line("M0,0 C-20,8 -36,2 -44,-8", c[0], 6) + dot(-44, -8, 3.4, fill="#8a5a3c"), tail_at=(-12, -8))

    # Ostrich, who wants to fly.
    legs = line("M-10,-44 L-12,-3 H-24 M12,-44 L12,-3 H26", INK, 11) + line("M-10,-44 L-12,-3 H-24 M12,-44 L12,-3 H26", "#ffa9a0", 4.6)
    s.part("ostrich_b", legs + s.toon(fluff(-4, -66, 34, 24, 11, 4), "#5b4a70", low(-58, "#3f3254") + line("M-26,-68 q8,8 18,2 M-6,-60 q8,8 18,2", "#7d6a96", 4), W) + s.toon("M18,-76 C24,-96 16,-118 24,-136 L36,-134 C32,-116 40,-96 34,-70 Z", "#ffc2b8", side(28, "#f09a90"), W))
    s.part("ostrich_h", s.toon(tufts(0, -40, 10, 12, 7, .5, 2), "#5b4a70", "", 3.4) + skull(s, "#ffc2b8", "#f09a90", 22, 20) + s.toon("M-14,-16 C-6,-22 10,-22 18,-14 C10,-4 -8,-4 -14,-16 Z", "#ffb03c", low(-11, "#e8862a"), 3.4))
    s.part("ostrich_t", s.toon(fluff(-12, -4, 17, 15, 8, 6), "#fff6f0", "", W))
    s.part("ostrich_f", s.toon(blob([(10, -4), (-8, -12), (-30, -4), (-38, 12), (-16, 14), (6, 10)]), "#fff6f0", low(4, "#dccfe0") + line("M-26,6 q8,4 14,-2 M-14,8 q8,4 14,-2", "#cdbfd6", 3), W))
    rig("ostrich", (32, -130), (-9, 11, -27, 9), (3, -5, .01), (-34, -72), (6, -72))

    # Chameleon: grey stripes that the game paints.
    c, d = "#cfd6c4", "#a3ad98"
    s.part("chameleon_b", s.toon("M-58,-4 C-70,-30 -48,-62 -10,-62 C24,-62 44,-44 44,-22 C44,-8 36,-2 24,-2 Z", "#ffffff", low(-22, "#d2d2d2"), W) + foot(s, -34, "#e4e4e4", 12, 7) + foot(s, 20, "#e4e4e4", 12, 7))
    s.part("chameleon_h", s.toon("M-30,-20 C-34,-50 -14,-66 6,-62 C30,-58 40,-38 38,-22 C34,-2 -22,2 -30,-20 Z", "#ffffff", low(-20, "#d2d2d2"), W) + s.toon(ell(10, -42, 15, 15), "#ececec", "", W))
    s.part("chameleon_t", s.toon("M8,8 C-20,14 -48,2 -46,-20 C-44,-38 -20,-38 -18,-22 C-18,-12 -30,-10 -31,-19 C-26,-24 -34,-28 -36,-18 C-36,-6 -16,-2 -8,-12 C-6,-34 -56,-44 -58,-16 C-58,14 -20,24 10,18 Z", "#ffffff", low(2, "#d2d2d2"), W))
    rig("chameleon", (34, -36), (10, 10, -42, 9.4), (14, -17, 1.1), (-48, -14))


def sheets():
    s = Sheet("folk1", (-150, -210, 300, 280), .8)
    hills(s)
    savanna(s)
    return [s]
