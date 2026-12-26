"""The four children, seen from the side with the face to the right. Each one is made of parts."""
from pen import INK, Sheet, at, blob, blush, box, curls, dot, ell, eye, leaf, line, path, rope, shine, shut, smile, star, star_, tufts, wow

SKIN = ["#a8683e", "#ffdcc2", "#e6b07e", "#74462f"]
DARK = ["#84492a", "#f0b797", "#c98a58", "#573221"]
HEAD = blob([(-33, -30), (-24, -56), (4, -66), (30, -54), (37, -28), (28, -6), (4, 2), (-22, -5)])


def head(s, n, hair, front, ear=True):
    """The head: the ear is at the back, and the hair goes over the forehead."""
    skin, dark = SKIN[n], DARK[n]
    e = s.toon(ell(-22, -24, 8, 9), skin, dot(-21, -23, 4, 5, dark), 4) if ear else ""
    shade = path("M-50,-20 C-20,8 20,10 50,-14 L50,30 L-50,30 Z", dark, more='opacity=".45"')
    s.part(f"kid{n}_head", s.toon(HEAD, skin, shade + hair) + e + front)


def sheets():
    s = Sheet("kids", (-90, -120, 180, 180), 1.3)

    # ---------------------------------------------------------------- 0: two puffs and a yellow raincoat
    h, h2, h3 = "#3b2438", "#5a3a52", "#2a1829"
    puff = lambda x, y, r, q: s.toon(curls(x, y, r, r, 9, .28, .3, q), h, path(ell(x + 5, y + 8, r, r), h3, more='opacity=".7"') + line(f"M{x - 9},{y - 4} q3,-7 9,-7 M{x - 2},{y + 5} q4,-6 9,-4", h2, 3.2))
    s.part("kid0_back", puff(-35, -62, 18, 3) + puff(30, -72, 17, 5) + dot(-22, -55, 5, fill="#ff7ab0", stroke=INK, w=4) + dot(20, -62, 5, fill="#ff7ab0", stroke=INK, w=4))
    head(s, 0, "", s.toon(blob([(-35, -24), (-34, -50), (-10, -70), (18, -69), (35, -52), (36, -40), (22, -53), (6, -57), (-8, -50), (-22, -44), (-29, -26)]), h, line("M-4,-70 C-6,-62 -5,-56 -2,-52", h2, 3) + line("M-26,-50 q6,-9 14,-11 M12,-63 q9,1 14,7", h2, 3.2)))
    coat, coat2 = "#ffcb35", "#eda01f"
    s.part("kid0_body", s.toon(blob([(-15, -42), (0, -45), (15, -42), (21, -18), (24, 6), (0, 10), (-24, 6), (-21, -18)], .8), coat,
           path("M-40,-8 C-10,6 14,4 40,-12 L40,30 L-40,30 Z", coat2) + line("M4,-46 C7,-26 7,-8 6,12", INK, 2.6) + dot(12, -28, 3, fill="#fff") + dot(13, -13, 3, fill="#fff"))
           + s.toon("M-14,-44 C-6,-36 8,-36 16,-43 C18,-39 17,-35 15,-33 C6,-29 -6,-29 -15,-34 C-17,-37 -17,-41 -14,-44 Z", "#ffe07a", "", 3.4))
    s.part("kid0_arm", s.toon(blob([(-7, -4), (0, -8), (7, -4), (9, 12), (7, 21), (-7, 21), (-9, 10)]), coat, path("M-20,14 H20 V40 H-20 Z", coat2), 4) + "")
    s.part("kid0_hand", s.toon(ell(0, 0, 6.5, 6), SKIN[0], "", 3.8))
    s.part("kid0_leg", s.toon(box(-6, -6, 12, 18, 4), "#5b6fb8", "", 4) + s.toon(blob([(-9, 8), (8, 8), (9, 16), (17, 19), (17, 26), (-9, 26)], .7), "#1fb7a6", path("M-20,20 H30 V30 H-20 Z", "#138a80") + shine(-3, 13, 2.4, 4, 0, .5), 4))

    # ---------------------------------------------------------------- 1: red hair, stripes and dungarees
    h, h2, h3 = "#f27a34", "#ffa25e", "#c9511d"
    s.part("kid1_back", s.toon(tufts(-6, -38, 38, 34, 13, .22, 4, -.12), h3, "", 4.5))
    front = s.toon("M-36,-22 C-44,-46 -30,-72 -2,-74 C6,-82 20,-82 24,-76 C22,-74 20,-73 19,-71 C32,-68 42,-54 38,-38 C35,-44 31,-47 27,-48 C28,-44 27,-41 25,-39 C20,-47 13,-51 6,-51 C7,-47 5,-43 2,-41 C-3,-48 -9,-50 -15,-48 C-13,-43 -15,-38 -19,-36 C-22,-38 -25,-38 -27,-36 C-26,-29 -30,-24 -36,-22 Z", h,
                   line("M-26,-50 C-20,-60 -10,-65 0,-65 M10,-66 C20,-64 27,-58 30,-52", h2, 4) + path("M-50,-34 L-24,-38 L-30,-10 L-50,-10 Z", h3, more='opacity=".6"'))
    freckles = "".join(dot(x, y, 1.7, fill="#e08a5c") for x, y in ((-6, -17), (-1, -14), (4, -17), (24, -17), (29, -14)))
    head(s, 1, freckles, front)
    st = "".join(path(f"M-40,{y} C-10,{y + 5} 10,{y + 5} 40,{y} V{y + 6} C10,{y + 11} -10,{y + 11} -40,{y + 6} Z", "#ff5a5a") for y in (-44, -32, -20))
    dung = path("M-14,-24 C-6,-20 8,-20 16,-25 L18,-8 L40,-8 L40,30 L-40,30 L-40,-8 L-17,-8 Z", "#3f7fd8", INK, 3.4) + path("M-40,2 C-10,12 10,12 40,0 V30 H-40 Z", "#2c5fb0") + box_pocket()
    straps = line("M-12,-23 L-15,-44 M14,-24 L13,-44", INK, 9) + line("M-12,-23 L-15,-44 M14,-24 L13,-44", "#3f7fd8", 4.5) + dot(-11, -20, 3.2, fill="#ffd23b", stroke=INK, w=2.4) + dot(13, -21, 3.2, fill="#ffd23b", stroke=INK, w=2.4)
    s.part("kid1_body", s.toon(blob([(-15, -42), (0, -45), (15, -42), (20, -20), (21, 2), (0, 9), (-21, 2), (-20, -20)], .8), "#fff4e4", st + straps + dung))
    s.part("kid1_arm", s.toon(blob([(-7, -4), (0, -8), (7, -4), (8, 12), (6, 21), (-6, 21), (-8, 10)]), "#fff4e4", "".join(path(f"M-20,{y} H20 V{y + 6} H-20 Z", "#ff5a5a") for y in (-6, 5, 16)), 4))
    s.part("kid1_hand", s.toon(ell(0, 0, 6.5, 6), SKIN[1], "", 3.8))
    s.part("kid1_leg", s.toon(box(-6.5, -6, 13, 18, 4), "#3f7fd8", "", 4) + s.toon(blob([(-9, 9), (7, 9), (9, 16), (16, 19), (17, 26), (-9, 26)], .7), "#e8414e", path("M-20,21 H30 V30 H-20 Z", "#fff4e4"), 4))

    # ---------------------------------------------------------------- 2: black hair with a flower, and a wheelchair with stars
    h, h2, h3 = "#2f2742", "#5b4d80", "#221a33"
    s.part("kid2_back", s.toon(blob([(-34, -52), (-10, -72), (20, -68), (34, -46), (30, -20), (10, -10), (-14, 14), (-34, 18), (-42, 6), (-40, -24)]), h, path("M-60,-10 C-30,0 -20,4 -10,30 L-60,30 Z", h3) + line("M-32,-20 C-34,-8 -33,2 -31,8", h2, 3.6)))
    front = s.toon(blob([(-36, -10), (-37, -44), (-20, -68), (6, -74), (30, -62), (39, -40), (36, -34), (27, -42), (4, -47), (-12, -42), (-22, -26), (-27, -8)], .9), h, line("M-12,-60 C0,-67 16,-64 25,-56", h2, 4.4) + line("M-28,-40 C-31,-30 -31,-22 -30,-16", h2, 3.4))
    f = "".join(dot(-20 + 8 * a, -58 + 8 * b, 6, fill="#ff86b8", stroke=INK, w=3.2) for a, b in ((0, -1), (.95, -.3), (.6, .8), (-.6, .8), (-.95, -.3)))
    head(s, 2, "", front + f + dot(-20, -58, 5, fill="#ffd23b"), False)
    # She sits: the body, the dress and the legs are one part.
    dress = s.toon(blob([(-14, -42), (0, -45), (14, -42), (17, -24), (34, -14), (38, 2), (20, 8), (-16, 8), (-20, -18)], .8), "#b868e8", path("M-40,-4 C0,2 20,0 60,-8 V30 H-40 Z", "#8f45c4") + star(-4, -26, 6, "#ffe27a") + star(16, -8, 5, "#ffe27a") + star(-10, -6, 4, "#ffe27a"))
    legs = s.toon(blob([(28, -8), (40, -4), (42, 10), (40, 20), (28, 20), (27, 6)], .8), "#ffb0d0", "", 4) + s.toon(blob([(26, 16), (40, 16), (52, 20), (53, 27), (26, 27)], .7), "#ff5f8f", path("M10,22 H60 V32 H10 Z", "#c93a6c"), 4)
    s.part("kid2_body", legs + dress + s.toon("M-13,-44 C-5,-38 7,-38 14,-43 C16,-39 12,-33 0,-33 C-12,-33 -16,-39 -13,-44 Z", "#fff0fa", "", 3.2))
    s.part("kid2_arm", s.toon(blob([(-7, -4), (0, -8), (7, -4), (9, 6), (7, 12), (-7, 12), (-9, 6)]), "#c987f2", "", 4) + s.toon(box(-4.6, 10, 9.2, 13, 4), SKIN[2], "", 3.8))
    s.part("kid2_hand", s.toon(ell(0, 0, 6.5, 6), SKIN[2], "", 3.8))
    teal, teal2 = "#22c3c0", "#138f97"
    s.part("chair", line("M-24,-52 L-34,-56", INK, 13) + line("M-24,-52 L-34,-56", "#ff5f8f", 5)
           + s.toon(box(-26, -52, 11, 56, 5), teal, path("M-20,-60 H0 V20 H-20 Z", teal2)) + s.toon(box(-24, -4, 52, 13, 6), teal, path("M-30,3 H40 V20 H-30 Z", teal2))
           + rope("M26,4 C36,8 38,16 40,27", teal2, 5) + s.toon(box(30, 26, 24, 7, 3), teal, "", 4), (0, 0))
    spokes = "".join(line(f"M0,0 L{27 * c:.1f},{27 * d:.1f}", "#dff4f4", 2.6) for c, d in ((1, 0), (-1, 0), (0, 1), (0, -1), (.707, .707), (-.707, .707), (.707, -.707), (-.707, -.707)))
    s.part("wheel", dot(0, 0, 29, fill="none", stroke=INK, w=14) + dot(0, 0, 29, fill="none", stroke="#4a4560", w=5) + dot(0, 0, 23.5, fill="#1f6f86", more='opacity=".5"') + spokes + path(star_(0, 0, 21, soft=True), "#ffe066", INK, 3.6) + dot(0, 0, 5, fill="#ff8fb8", stroke=INK, w=3))
    s.part("caster", dot(0, 0, 8, fill="#4a4560", stroke=INK, w=5) + dot(0, 0, 3, fill="#dff4f4"))

    # ---------------------------------------------------------------- 3: a suit like a small dinosaur
    g, g2, g3 = "#7ed957", "#4fb23a", "#ff9a3d"
    spikes = "".join(s.toon(f"M{x},{y} L{x + dx},{y + dy} L{x + ex},{y + ey} Z", g3, "", 4) for x, y, dx, dy, ex, ey in ((-8, -66, -4, -20, 17, 0), (-27, -54, -14, -14, 14, -10), (-36, -34, -19, -6, 4, -18), (-35, -12, -17, 4, -4, -17)))
    s.part("kid3_back", spikes)
    hood = s.toon("M-38,-16 C-46,-50 -28,-76 4,-76 C32,-76 48,-54 42,-24 C41,-20 38,-17 36,-18 C40,-42 30,-57 8,-58 C-16,-58 -26,-40 -20,-14 C-18,-4 -8,2 -10,8 C-26,6 -35,-4 -38,-16 Z", g, path("M-60,-40 C-34,-34 -30,0 -4,14 L-60,20 Z", g2, more='opacity=".7"') + line("M-24,-58 q8,-9 18,-10", "#c4f7a0", 4))
    he = s.toon(ell(-12, -72, 9, 10), g, "", 4) + s.toon(ell(22, -76, 9, 10), g, "", 4) + dot(-10, -73, 5, 6, INK) + dot(24, -77, 5, 6, INK) + dot(-8.6, -76, 2) + dot(25.4, -80, 2)
    curl = s.toon(curls(6, -53, 17, 6, 7, .5, .2, 8), "#33202c", line("M-4,-55 q4,-4 8,-2 M8,-56 q5,-3 8,1", "#5e4252", 2.6), 3.6)
    head(s, 3, "", curl + he + hood, False)
    s.part("kid3_body", s.toon(blob([(-15, -42), (0, -45), (15, -42), (22, -18), (22, 4), (0, 10), (-22, 4), (-22, -18)], .8), g, path("M-40,-2 C-10,8 10,8 40,-4 V30 H-40 Z", g2) + dot(8, -14, 15, 22, "#ffe9a8") + line("M-4,-24 C4,-21 12,-21 22,-24 M-6,-13 C4,-10 12,-10 23,-13 M-4,-2 C4,1 12,1 22,-2", "#e9b95a", 2.8)))
    s.part("kid3_tail", s.toon("M6,-14 C-10,-12 -24,-6 -38,-18 C-36,0 -18,12 6,8 Z", g, path("M-50,0 C-20,8 0,4 20,-4 V20 H-50 Z", g2)) + s.toon("M-14,-9 L-20,-22 L-26,-10 Z", g3, "", 3.6), (4, -2))
    s.part("kid3_arm", s.toon(blob([(-7, -4), (0, -8), (7, -4), (9, 12), (7, 21), (-7, 21), (-9, 10)]), g, path("M-20,14 H20 V40 H-20 Z", g2), 4))
    s.part("kid3_hand", s.toon(ell(0, 0, 6.5, 6), SKIN[3], "", 3.8))
    s.part("kid3_leg", s.toon(blob([(-8, -6), (7, -6), (8, 12), (17, 17), (17, 26), (-10, 26), (-9, 8)], .8), g, path("M-20,16 H30 V30 H-20 Z", g2) + dot(9, 26, 2.6, fill="#fff") + dot(15, 26, 2.6, fill="#fff") + dot(3, 26, 2.6, fill="#fff"), 4))

    # ---------------------------------------------------------------- the faces, which all of them share
    cheeks = blush(-5, -17, 6, 4.4, "#ff4f6a", .42) + blush(31, -18, 5, 4.4, "#ff4f6a", .42)
    nose = line("M16,-21 q3.4,2.2 0,4", INK, 2.4, 'opacity=".7"')
    brows = line("M-3,-42 q5,-4 9,-2 M20,-44 q5,-1 8,2", INK, 2.8, 'opacity=".8"')
    s.part("face_a", cheeks + nose + brows + eye(3, -28, 5.4) + eye(25, -28, 5) + smile(14, -12, 7))
    s.part("face_s", cheeks + nose + brows + shut(3, -28, 6) + shut(25, -28, 5.6) + smile(14, -12, 6))
    s.part("face_b", cheeks + nose + shut(3, -28, 6.6, 3.6, True) + shut(25, -28, 6, 3.6, True) + wow(14, -13, 8))
    s.part("face_w", cheeks + nose + line("M-3,-45 q5,-5 9,-2 M20,-47 q5,-1 8,3", INK, 2.8, 'opacity=".8"') + eye(3, -28, 6.6) + eye(25, -28, 6.2) + path(ell(15, -9, 4.6, 5.6), "#6b1f35", INK, 2.6) + dot(15, -6.6, 2.4, 1.8, "#ff7b8a"))

    # ---------------------------------------------------------------- what they hold
    glass = path("M-13,-24 C-19,-20 -20,-14 -20,-6 V8 C-20,15 -16,18 -10,18 H10 C16,18 20,15 20,8 V-6 C20,-14 19,-20 13,-24 Z", "#bfeaff", more='fill-opacity=".20"')
    s.part("jar", glass + path("M-13,-24 C-19,-20 -20,-14 -20,-6 V8 C-20,15 -16,18 -10,18 H10 C16,18 20,15 20,8 V-6 C20,-14 19,-20 13,-24 Z", "none", INK, 4.4)
           + line("M-13,-8 V6", "#fff", 4, 'opacity=".8"') + line("M13,8 q-1,4 -5,4", "#fff", 3, 'opacity=".5"')
           + s.toon(box(-15, -33, 30, 11, 4), "#e0703e", path("M-20,-27 H20 V-20 H-20 Z", "#b44d26") + line("M-8,-33 V-22 M0,-33 V-22 M8,-33 V-22", "#ffa776", 2), 3.6)
           + line("M-15,-32 C-16,-50 16,-50 15,-32", INK, 5.5) + line("M-15,-32 C-16,-50 16,-50 15,-32", "#ffe2a0", 2), (0, -45))
    net = path("M-19,-66 C-24,-40 -10,-26 4,-24 C16,-30 22,-46 19,-66 Z", "#f4fbff", INK, 3.4, 'fill-opacity=".55"') + line("M-12,-62 C-13,-46 -6,-34 3,-26 M0,-60 C1,-46 2,-36 4,-26 M11,-62 C12,-46 8,-36 5,-26 M-19,-52 C-6,-46 8,-46 20,-52 M-15,-40 C-4,-35 8,-35 16,-40", "#8fb4d0", 1.8, 'opacity=".9"')
    s.part("net", rope("M0,26 L0,-58", "#c98848", 4.4, 3.6) + net + dot(0, -67, 20, 8, "none", INK, 9) + dot(0, -67, 20, 8, "none", "#ff7a6a", 3.4), (0, 0))
    return [s]


def box_pocket():
    return path(box(-7, -14, 16, 12, 3), "#2c5fb0", INK, 2.4)
