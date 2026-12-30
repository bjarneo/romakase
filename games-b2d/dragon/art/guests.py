"""The eight guests. Each one stands behind the counter: (0, 0) is the edge of the counter, and the body goes up."""
from pen import INK, Sheet, at, box, bumps, dot, line, oval, path, smooth, star, tufts

W = 5.6


def spots(items, c):
    return "".join(dot(x, y, rx, ry, c) for x, y, rx, ry in items)


def bodies(s):
    # 0 Gulp: a lime ball that is nearly all mouth, with eyes on stalks.
    horn = lambda x, a: at(x, -150, s.cel("M-12,14 C-14,-6 -6,-22 4,-30 C10,-18 14,0 12,14 Z", "#ffe9b8", "#d9ad6a", line("M-14,4 C-4,8 6,8 14,2", "#d9ad6a", 4), W, -3, -2), a)
    s.part("g0_body", horn(-78, -34) + horn(78, 34) + s.cel("M-106,40 C-122,-20 -112,-92 -78,-128 C-50,-156 50,-156 78,-128 C112,-92 122,-20 106,40 Z", "#a6e23c", "#5fae2a", spots([(-84, -92, 12, 9), (-96, -66, 7, 6), (88, -98, 11, 8), (70, -122, 7, 5), (99, -70, 6, 6)], "#7cc832") + path("M-60,60 C-64,8 -40,-14 0,-14 C40,-14 64,8 60,60 Z", "#d9f78c"), W, -12, -9, "#cdf56a"))
    s.part("g0_stalk", s.cel("M-13,34 C-10,16 -10,0 -13,-10 H13 C10,0 10,16 13,34 Z", "#a6e23c", "#5fae2a", "", W, -5, 0))
    # 1 Dozy: long lilac fur, a night cap, and eyes that close.
    s.part("g1_body", s.cel("M-98,40 C-112,-10 -108,-70 -88,-106 L-96,-120 L-76,-122 C-66,-140 -52,-150 -36,-154 L-40,-168 L-22,-160 C-8,-164 14,-164 26,-160 L40,-170 L42,-154 C58,-148 70,-138 80,-122 L98,-122 L90,-106 C110,-70 112,-10 98,40 Z", "#b79cf5", "#7c5fc8", line("M-84,-62 l6,14 l7,-12 M-66,-34 l6,14 l7,-12 M70,-66 l6,14 l7,-12 M58,-30 l6,14 l7,-12 M-92,-20 l5,12 l7,-10 M84,-12 l5,12 l7,-10", "#8f72da", 5) + path(oval(0, -66, 62, 50), "#efe4ff") + path("M-52,44 C-52,14 52,14 52,44 Z", "#d3c0ff"), W, -11, -9, "#d6c4ff"))
    s.part("g1_cap", s.cel("M-62,8 C-58,-34 -26,-60 14,-56 C52,-52 84,-30 96,6 C78,-10 60,-10 52,2 C46,10 -50,16 -62,8 Z", "#4a7be8", "#2d4fae", path(star(-18, -22, 11, 5, .5), "#ffe06a") + path(star(26, -34, 9, 5, .5), "#ffe06a") + path(star(62, -20, 7, 5, .5), "#ffe06a"), W, -5, -6, "#8ab0ff") + s.cel(box(-68, 0, 124, 22, 11), "#ffffff", "#c3cfee", "", W, -2, -5) + s.cel(bumps(97, 12, 13, 13, 8, .25), "#ffffff", "#c3cfee", "", W, -3, -3), (-6, 10))
    # 2 Lala: a round pink bird with pearls.
    s.part("g2_body", s.cel(tufts(0, -52, 88, 88, 20, .13, .12, 4, .06), "#ff86b8", "#d3427f", "".join(line(f"M{x - 9},{y} q9,11 18,0", "#e85c98", 5) for x, y in ((-52, -30), (52, -30), (-66, -4), (66, -4), (-34, -8), (34, -8))) + path(oval(0, -78, 58, 42), "#ffd3e4"), W, -11, -10, "#ffb8d6") + "".join(dot(x, y, 9, fill="#fffdf0", stroke=INK, w=4) + dot(x - 2, y - 3, 3, fill="#fff") for x, y in ((-52, -20), (-36, -8), (-18, 0), (0, 3), (18, 0), (36, -8), (52, -20))))
    crest = "".join(at(0, 0, s.cel(f"M-9,6 C-16,-20 -12,-{h - 14} 0,-{h} C12,-{h - 14} 16,-20 9,6 Z", c, d, path(oval(0, -h + 20, 6, 9), e), W, -3, -2), a) for a, h, c, d, e in ((-52, 58, "#7fe0c0", "#40a88a", "#ffe06a"), (52, 58, "#7fe0c0", "#40a88a", "#ffe06a"), (-26, 72, "#ffd23b", "#d99a1c", "#ff6f9c"), (26, 72, "#ffd23b", "#d99a1c", "#ff6f9c"), (0, 82, "#6fc1ff", "#3a86cc", "#ffe06a")))
    s.part("g2_crest", crest, (0, 4))
    s.part("g2_beak", s.cel("M-32,2 C-26,-20 -8,-28 0,-28 C8,-28 26,-20 32,2 C16,8 6,16 0,20 C-6,16 -16,8 -32,2 Z", "#ffc83a", "#e08a1c", dot(-9, -9, 3, 4, "#a85a10") + dot(9, -9, 3, 4, "#a85a10"), W, -3, -4, "#ffe58a"), (0, 0))
    s.part("g2_low", s.cel("M-26,-4 C-20,14 -8,24 0,24 C8,24 20,14 26,-4 C10,-10 -10,-10 -26,-4 Z", "#f0a02a", "#c06a14", path(oval(0, 2, 13, 8), "#ff6f8c"), W, -2, -3), (0, 0))
    s.part("g2_lash", line("M-24,-8 C-20,-26 16,-28 24,-10 M-23,-10 L-35,-18 M-16,-19 L-25,-30 M-5,-23 L-8,-36", INK, 5.4) + path("M-24,-8 C-20,-26 16,-28 24,-10 C12,-16 -12,-16 -24,-8 Z", "#8a5cf0"))
    # 3 Pinch: an orange thief with a mask and a stripe tail.
    s.part("g3_tail", s.cel("M-24,20 C-44,-20 -36,-70 0,-96 C24,-108 44,-90 34,-68 C20,-40 26,-10 24,20 Z", "#ff9a3c", "#cc6420", path("M-60,-78 L60,-58 V-34 L-60,-54 Z M-60,-34 L60,-14 V8 L-60,-12 Z", "#5a3550") + path("M-40,-120 H60 V-84 L-40,-84 Z", "#fff1da"), W, -6, -4), (0, 16))
    ear = lambda x, a: at(x, -130, s.cel("M-28,24 C-30,-6 -16,-34 -4,-46 C12,-34 28,-8 26,24 Z", "#ff9a3c", "#cc6420", path("M-14,24 C-14,2 -8,-16 -2,-24 C8,-14 14,2 13,24 Z", "#5a3550"), W, -4, -2), a)
    s.part("g3_body", ear(-58, -20) + ear(58, 20) + s.cel("M-86,40 C-84,10 -78,-6 -84,-22 C-110,-40 -112,-96 -76,-124 C-48,-146 48,-146 76,-124 C112,-96 110,-40 84,-22 C78,-6 84,10 86,40 Z", "#ff9a3c", "#cc6420", path("M-120,-82 C-80,-116 -30,-110 0,-92 C30,-110 80,-116 120,-82 C96,-44 34,-46 0,-64 C-34,-46 -96,-44 -120,-82 Z", "#5a3550") + path("M-44,60 C-46,10 -30,-6 0,-6 C30,-6 46,10 44,60 Z", "#ffe0ae") + path("M-52,-34 C-40,-60 40,-60 52,-34 C40,-10 -40,-10 -52,-34 Z", "#ffe6c4") + path("M-10,-150 H10 L4,-104 H-4 Z", "#5a3550"), W, -10, -8, "#ffc27a") + s.cel(oval(0, -52, 13, 9.5), "#3a2236", "#1d1420", dot(-4, -55, 4, 2.4, "#fff"), 3, -2, -2))
    # 4 Peep: a shy one with a mushroom cap that comes down over its eyes.
    s.part("g4_body", s.cel("M-66,40 C-72,0 -70,-60 -50,-88 C-30,-108 30,-108 50,-88 C70,-60 72,0 66,40 Z", "#d8f7e6", "#8fcdb4", spots([(-46, -4, 8, 6), (48, 2, 7, 6), (-38, 16, 5, 4)], "#b4e6cf"), W, -10, -6, "#f2fff8"))
    s.part("g4_cap", s.cel("M-112,8 C-116,-52 -62,-100 0,-100 C62,-100 116,-52 112,8 C70,30 -70,30 -112,8 Z", "#ff6a5c", "#c2363e", spots([(-56, -46, 20, 17), (8, -72, 17, 12), (62, -40, 18, 17), (-14, -24, 13, 11), (-92, -10, 10, 12), (32, -8, 9, 8), (98, -10, 9, 12)], "#fff3dc"), W, -9, -9, "#ff9c8a") + s.cel("M-108,9 C-66,-8 66,-8 108,9 C70,30 -70,30 -108,9 Z", "#ffe3c4", "#d8a888", line("M-70,14 L-60,4 M-36,18 L-32,4 M0,20 V4 M36,18 L32,4 M70,14 L60,4", "#d8a888", 4), 4, 0, -4), (0, 0))
    # 5 Crunch: a troll of stone with moss and square teeth.
    rock = "M-108,40 L-116,-24 L-100,-78 L-72,-122 L-28,-146 L30,-150 L76,-126 L104,-80 L116,-20 L108,40 Z"
    s.part("g5_body", s.cel(rock, "#a9b0c4", "#6c7390", path("M-100,-78 L-60,-72 L-72,-122 Z", "#c6ccdc") + path("M60,-60 L104,-80 L116,-20 L78,-16 Z", "#5d6480") + path("M-116,-24 L-78,-30 L-86,40 H-112 Z", "#8a91aa") + line("M-60,-72 L-78,-30 M60,-60 L78,-16 M30,-150 L36,-124 L60,-112 M-52,10 L-40,24 L-46,44 M40,14 L54,26", "#5d6480", 4.6), W, -9, -8, "#c9cfe0") + s.cel("M-82,-112 C-84,-146 -46,-166 -8,-166 C36,-168 78,-150 84,-112 C76,-104 70,-116 62,-110 C54,-96 46,-112 36,-116 C28,-104 18,-108 12,-122 C2,-108 -8,-108 -14,-124 C-24,-110 -34,-104 -40,-118 C-48,-104 -58,-100 -62,-112 C-68,-104 -78,-104 -82,-112 Z", "#7ec850", "#4c9440", line("M-50,-146 l4,10 M-20,-154 l3,10 M14,-154 l3,10 M46,-144 l3,10", "#a8e06c", 5), W, -3, -5) + line("M44,-160 C46,-176 52,-184 58,-188", INK, 8) + line("M44,-160 C46,-176 52,-184 58,-188", "#4c9440", 3.6) + "".join(at(60, -192, dot(0, -10, 6.4, 8, "#fff", INK, 3.4), a) for a in range(0, 360, 60)) + dot(60, -192, 6, fill="#ffd23b", stroke=INK, w=3))
    # 6 Bit: a very small ball of fluff with one eye, on three cushions.
    cushion = lambda y, w, c, d, e: s.cel(f"M-{w},{y} C-{w + 10},{y - 8} -{w + 8},{y - 26} -{w - 4},{y - 30} C-{w * .4},{y - 38} {w * .4},{y - 38} {w - 4},{y - 30} C{w + 8},{y - 26} {w + 10},{y - 8} {w},{y} C{w * .5},{y + 8} -{w * .5},{y + 8} -{w},{y} Z", c, d, line(f"M-{w * .5},{y - 36} C-{w * .6},{y - 20} -{w * .6},{y - 10} -{w * .5},{y + 8} M{w * .5},{y - 36} C{w * .6},{y - 20} {w * .6},{y - 10} {w * .5},{y + 8}", e, 6), W, -5, -5) + dot(-w - 3, y - 14, 6, fill="#ffd23b", stroke=INK, w=3.4) + dot(w + 3, y - 14, 6, fill="#ffd23b", stroke=INK, w=3.4)
    s.part("g6_seat", cushion(34, 78, "#5aa8f0", "#2f6cb8", "#a8d6ff") + cushion(4, 70, "#ff6f9c", "#c23a6c", "#ffc0d4") + cushion(-26, 62, "#7fd86a", "#469a40", "#c8f5a8"))
    s.part("g6_body", line("M-20,-60 C-30,-84 -26,-96 -36,-104 M20,-60 C30,-84 26,-96 36,-104", INK, 10) + line("M-20,-60 C-30,-84 -26,-96 -36,-104 M20,-60 C30,-84 26,-96 36,-104", "#ffd23b", 4) + dot(-37, -106, 8, fill="#ff8a3c", stroke=INK, w=4.4) + dot(37, -106, 8, fill="#ff8a3c", stroke=INK, w=4.4) + s.cel(tufts(0, -32, 48, 40, 17, .24, .16, 7), "#ffe04a", "#e0982a", "", W, -7, -7, "#fff6b0"), (0, 0))
    # 7 Twins: one jumper, two heads. The picture is one head for each colour.
    s.part("g7_body", s.cel("M-104,44 C-108,-6 -84,-36 -50,-42 C-22,-32 22,-32 50,-42 C84,-36 108,-6 104,44 Z", "#8a5cf0", "#5a34b4", path("M-120,0 H120 V14 H-120 Z M-120,26 H120 V40 H-120 Z", "#ffd23b") + path("M6,-60 H120 V60 H6 Z", INK, more='opacity=".12"'), W, -9, -7, "#b496ff"))
    for n, c, d, h, cheek in (("a", "#ff6a5a", "#bd3040", "#ffa08c", "#ffb08a"), ("b", "#4fb8f0", "#2878b8", "#9fe0ff", "#9fdcff")):
        s.part(f"g7_{n}", line("M0,-56 C-2,-74 6,-80 2,-92", INK, 11) + line("M0,-56 C-2,-74 6,-80 2,-92", c, 4.6) + s.cel(bumps(3, -96, 11, 11, 6, .3), h, d, "", 4.6, -3, -3) + s.cel("M-52,-4 C-60,-44 -34,-66 0,-66 C34,-66 60,-44 52,-4 C44,26 -44,26 -52,-4 Z", c, d, dot(-38, 0, 10, 7, cheek) + dot(38, 0, 10, 7, cheek), W, -8, -7, h) + line("M-16,20 C-18,32 -16,40 -14,46 M16,20 C18,32 16,40 14,46", INK, 0.1), (0, 22))


def faces(s):
    """Mouths, lids and hands that all guests share. The lids and the hands get their colour in the game."""
    lip = 5.0
    # The open mouth: large, with teeth above, a tongue and a dark throat.
    m = "M-58,-16 C-50,-34 50,-34 58,-16 C66,30 34,52 0,52 C-34,52 -66,30 -58,-16 Z"
    teeth = lambda c, n, y, h: "".join(path(f"M{-52 + i * 104 / n:.1f},{y} L{-52 + (i + .5) * 104 / n:.1f},{y + h} L{-52 + (i + 1) * 104 / n:.1f},{y} Z", c) for i in range(n))
    s.part("m_open", s.toon(m, "#5a1228", path(oval(0, 20, 34, 22), "#36081a") + path("M-40,60 C-44,26 -16,22 0,30 C16,22 44,26 40,60 Z", "#ff6f8c") + line("M0,34 V56", "#d94a6c", 4) + teeth("#fffdf4", 6, -34, 24), lip), (0, 0))
    s.part("m_block", s.toon(m, "#4a1026", path(oval(0, 22, 36, 22), "#2c0716") + path("M-36,60 C-40,34 40,34 36,60 Z", "#ff6f8c") + "".join(path(box(x, -34, 21, 26, 4), "#fff8e0", INK, 3) for x in (-45, -22, 1, 24)) + "".join(path(box(x, 34, 20, 24, 4), "#fff8e0", INK, 3) for x in (-34, -10, 14)), lip), (0, 0))
    s.part("m_smile", s.toon("M-34,-8 C-20,-2 20,-2 34,-8 C32,18 16,28 0,28 C-16,28 -32,18 -34,-8 Z", "#5a1228", path(oval(0, 26, 20, 11), "#ff6f8c") + path("M-40,-12 C-20,-4 20,-4 40,-12 V2 C20,8 -20,8 -40,2 Z", "#fffdf4"), 4.6), (0, 0))
    s.part("m_line", line("M-28,-4 C-14,8 14,8 28,-4 M-33,-8 C-31,-4 -28,-2 -24,-3 M33,-8 C31,-4 28,-2 24,-3", INK, 6.4), (0, 0))
    s.part("m_flat", line("M-20,2 C-8,-2 8,4 20,0", INK, 6.4), (0, 0))
    s.part("m_sad", line("M-24,10 C-12,-8 12,-8 24,10", INK, 6.4) + line("M-9,18 C-4,14 4,14 9,18", INK, 4), (0, 0))
    s.part("m_chew", line("M-24,2 C-18,-6 -12,-6 -6,1 C0,8 6,8 12,1 C16,-4 20,-4 25,1", INK, 6.4), (0, 0))
    s.part("m_ooh", s.toon(oval(0, 4, 13, 16), "#5a1228", path(oval(0, 16, 10, 8), "#ff6f8c"), 4.6), (0, 0))
    s.part("lid", s.toon("M-28,2 C-30,-36 30,-36 28,2 C14,8 -14,8 -28,2 Z", "#ffffff", path("M-40,-8 H40 V12 H-40 Z", "#d2cbe0"), 4.6), (0, -14))
    s.part("tear", s.cel("M0,-16 C10,-2 13,4 11,11 C7,20 -7,20 -11,11 C-13,4 -10,-2 0,-16 Z", "#7fd4ff", "#3a94dc", dot(-4, 8, 3, 4, "#fff"), 3.6, -2, -2))
    s.part("cheek", dot(0, 0, 13, 9, "#ff5f7a", more='opacity=".45"'))
    s.part("paw", s.cel("M-22,8 C-28,-10 -18,-22 -8,-20 C-2,-26 10,-26 14,-19 C26,-18 28,-2 22,10 C14,20 -16,20 -22,8 Z", "#ffffff", "#c4bcd4", line("M-5,-18 C-6,-12 -6,-8 -5,-4 M9,-18 C8,-12 8,-8 9,-4", "#8d829f", 3.6), W, -4, -5))
    s.part("fork", line("M0,30 V-20", INK, 15) + path("M-15,-52 V-34 C-15,-14 15,-14 15,-34 V-52 M-5,-50 V-30 M5,-50 V-30", "none", INK, 13) + line("M0,30 V-20", "#e8edf8", 7) + path("M-15,-52 V-34 C-15,-14 15,-14 15,-34 V-52 M-5,-50 V-30 M5,-50 V-30", "none", "#e8edf8", 5.4), (0, 20))
    s.part("spoon", line("M0,30 V-20", INK, 15) + s.cel(oval(0, -40, 15, 21), "#eef2fb", "#a9b5d2", "", 4.6, -3, -4) + line("M0,30 V-20", "#e8edf8", 7), (0, 20))
    s.part("glove", s.cel("M-30,2 C-34,-14 -20,-20 -12,-14 C-16,-30 -2,-36 6,-26 C14,-34 28,-28 24,-14 C34,-14 36,0 28,8 C18,24 -22,24 -30,2 Z", "#fffdf4", "#c6bcd2", line("M-10,-12 C-8,-6 -4,-4 0,-4 M7,-24 C8,-16 10,-10 12,-6", "#a89cb8", 3.6), W, -4, -5), (0, 0))
    s.part("soot", path(bumps(0, 0, 40, 26, 10, .3, .2, 6), "#2a1f33", more='opacity=".72"') + dot(-44, -22, 8, 6, "#2a1f33", more='opacity=".7"') + dot(48, 16, 9, 7, "#2a1f33", more='opacity=".7"'))
    s.part("zzz", path("M-10,-12 H10 L-8,12 H12", "none", INK, 12) + path("M-10,-12 H10 L-8,12 H12", "none", "#cfe6ff", 5.4))


def sheets():
    s = Sheet("guests", (-150, -230, 300, 300), 0.72)
    bodies(s)
    faces(s)
    return [s]
