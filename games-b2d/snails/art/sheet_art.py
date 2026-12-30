"""The snails, the presents, the small animals, and the signs of the menus."""
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from pen import (INK, Sheet, at, blob, box, dot, ell, eyes, line, path, petals, rope, shine, smile, spiral, star)

OUT = Path(sys.argv[1])
W, G1, G2 = "#ffffff", "#cdc6d8", "#a49bb4"   # white and two shades for parts that get a colour in the game


def shells():
    s = Sheet("shells", (-40, -40, 80, 80), 1.5)
    # The base gets the colour of the paint. The light on top does not turn with the shell.
    s.part("shell_low", s.toon(ell(0, 0, 25), G1, path("M-30,4 C-14,22 14,22 30,4 V40 H-30 Z", G2), 4.4))
    s.part("shell", s.toon(ell(0, 0, 24.5), W, dot(3, 4, 22, 22, "#eee9f3"), 4.4))
    s.part("shell_shine", path("M-17,-5 C-16,-14 -9,-19 -1,-19.5 C-7,-15 -11,-10 -11.5,-4 C-12,0 -17,0 -17,-5 Z", "#fff", more='opacity=".95"')
           + dot(-13.5, 5, 2.6, 2.6, "#fff", more='opacity=".95"') + path("M20,2 C19,11 13,18 5,20.5 C12,14 16,9 17,1 Z", INK, more='opacity=".16"'))
    cream, dark = "#fff6dc", "#1d1420"
    pat = lambda n, body: s.part(f"pat{n}", body)
    pat(0, line(spiral(2.35, 1.0, 18.5, 2.2), dark, 6.2, 'opacity=".55"') + line(spiral(2.35, 1.0, 18.5, 2.2), cream, 3.6))
    wedge = "".join(f'<path d="M0,0 L{21.5 * math.cos(a):.2f},{21.5 * math.sin(a):.2f} A21.5,21.5 0 0 1 {21.5 * math.cos(a + math.pi / 5):.2f},{21.5 * math.sin(a + math.pi / 5):.2f} Z" fill="{cream}"/>' for a in [i * math.pi * 2 / 5 for i in range(5)])
    pat(1, wedge + dot(0, 0, 5, 5, cream, dark, 2.6))
    pat(2, dot(0, 0, 6.4, None, cream) + "".join(dot(round(14.4 * math.cos(i * math.pi / 3), 2), round(14.4 * math.sin(i * math.pi / 3), 2), 4.7, None, cream) for i in range(6)))
    pat(3, path(star(0, 0, 18.5, .5), cream, dark, 2.4))
    pat(4, path(petals(6, 17.5, .55), cream, dark, 2.4) + dot(0, 0, 6, None, "#ffc21a", dark, 2.4))
    ice = blob([(18, 0), (15, 9), (9, 16), (0, 17), (-9, 15), (-17, 8), (-18, -2), (-13, -12), (-4, -18), (6, -16), (14, -11)])
    bits = "".join(at(x, y, path("M-2.6,0 H2.6", "none", c, 3), t) for x, y, t, c in ((11, -5, 40, "#ff2e7e"), (4, -12, 100, "#14b4f4"), (-7, -10, 10, "#8a4dff"), (-12, 0, 70, "#3ecf4a"), (-8, 9, 120, "#ff7a1a"), (2, 12, 20, "#14b4f4"), (11, 7, 90, "#8a4dff")))
    pat(5, path(ice, "#ffd9ea", dark, 2.4) + bits + dot(0, 0, 5.4, None, INK) + dot(0, 1, 3.6, None, "#5a3c55"))
    pat(6, dot(0, 0, 19, None, "#46c95a") + dot(0, 0, 15.4, None, "#fff2d8") + dot(0, 0, 13.4, None, "#ff4a60")
        + "".join(at(7.4 * math.cos(a), 7.4 * math.sin(a), dot(0, 0, 1.6, 2.7, INK), math.degrees(a) + 90) for a in [i * 2 * math.pi / 6 for i in range(6)]) + dot(0, 0, 1.6, None, INK))
    gem = lambda a, c: at(13.8 * math.cos(a), 13.8 * math.sin(a), dot(0, 0, 3.7, None, c, INK, 2.0) + dot(-1, -1, 1.1, None, "#fff"))
    pat(7, dot(0, 0, 20.5, None, "#ffc21a") + path("M20.5,0 A20.5,20.5 0 0 1 -14,15 A24,24 0 0 0 20.5,0 Z", "#f09a1c") + path(star(0, 0, 9.5, .5), "#fff2a8", INK, 2.2)
        + "".join(gem(i * math.pi / 3 + .5, c) for i, c in enumerate(["#ff2e7e", "#14b4f4", "#8a4dff"] * 2)))
    s.save(OUT)


def faces():
    s = Sheet("faces", (-40, -40, 80, 80), 1.5)
    s.part("eye", dot(0, 0, 9.6, 10.6, "#fff", INK, 3.8) + path("M6,-6 C8.5,0 7,7 0,8.4 C3,4 5,0 6,-6 Z", "#cfc6dc"))
    s.part("pupil", dot(0, 0, 5.1, 5.9, INK) + dot(-1.7, -2.3, 2.1, None, "#fff") + dot(1.8, 2.2, 1.0, None, "#fff"))
    s.part("eye_shut", line("M-9,1 C-4,7 4,7 9,1", INK, 4.4))
    s.part("eye_glad", line("M-9,4 C-5,-7 5,-7 9,4", INK, 4.6))
    s.part("eye_dizzy", dot(0, 0, 9.6, 10.6, "#fff", INK, 3.8) + line(spiral(1.9, .6, 6.6, 0), INK, 2.6))
    s.part("brow", path("M-9,-4 L9,2", "none", INK, 5))
    s.part("m_smile", line("M-7,-2 C-3.5,4.5 3.5,4.5 7,-2", INK, 3.8))
    s.part("m_grin", path("M-9,-4 C-3,-1.5 3,-1.5 9,-4 C8,6 4,9.5 0,9.5 C-4,9.5 -8,6 -9,-4 Z", "#8a1f4d", INK, 3.2) + path("M-4.5,5.5 C-2,2.5 2,2.5 4.5,5.5 C2,8.6 -2,8.6 -4.5,5.5 Z", "#ff8fb0"))
    s.part("m_oh", dot(0, 0, 4.6, 6, "#8a1f4d", INK, 3.2))
    s.part("m_wave", line("M-9,0 C-6,-5 -3,-5 0,0 C3,5 6,5 9,0", INK, 3.8))
    s.part("cheek", dot(0, 0, 5.4, 3.4, "#ff3f7f", more='opacity=".45"'))
    s.part("drop", s.toon("M0,-11 C6,-2 8,2 8,5 C8,10 4,13 0,13 C-4,13 -8,10 -8,5 C-8,2 -6,-2 0,-11 Z", W, path("M4,-6 C8,2 8,10 0,14 L12,14 V-6 Z", G1) + shine(-3, 3, 1.9, 3.6, 10), 3))
    s.part("crown", s.toon("M-17,0 L-20,-20 L-9,-11 L0,-25 L9,-11 L20,-20 L17,0 C8,4 -8,4 -17,0 Z", "#ffc21a", path("M4,-20 L20,-24 V6 H2 C10,-2 8,-10 4,-20 Z", "#f09a1c") + dot(0, -5, 3.6, None, "#ff2e7e", INK, 2), 3.6))
    s.part("star", s.toon(star(0, 0, 17, .52), "#ffc21a", path("M4,-20 L30,-20 V30 H-8 C10,14 10,-4 4,-20 Z", "#f09a1c") + shine(-5, -5, 2.4, 4.4, 35), 3.6))
    s.part("star_grey", s.toon(star(0, 0, 17, .52), "#e8e2ee", path("M4,-20 L30,-20 V30 H-8 C10,14 10,-4 4,-20 Z", "#cbc3d6"), 3.6))
    s.part("glint", path("M0,-13 C1.5,-3 3,-1.5 13,0 C3,1.5 1.5,3 0,13 C-1.5,3 -3,1.5 -13,0 C-3,-1.5 -1.5,-3 0,-13 Z", "#fff"))
    s.part("puff", dot(0, 0, 14, None, "#fff", INK, 3.4) + path("M8,-9 C13,0 8,11 -4,12 C4,6 8,0 8,-9 Z", "#dcd5e6"))
    s.part("heart", s.toon("M0,12 C-20,-3 -13,-16 -5,-14 C-2,-13 0,-10 0,-8 C0,-10 2,-13 5,-14 C13,-16 20,-3 0,12 Z", "#ff4d7a", shine(-6, -6, 2.4, 3.6, 30), 3.2))
    s.part("zed", path("M-7,-8 H7 L-7,8 H7", "none", INK, 8) + path("M-7,-8 H7 L-7,8 H7", "none", "#fff", 4))
    s.save(OUT)


def presents():
    s = Sheet("presents", (-60, -80, 120, 120), 1.25)
    d = "M0,24 C-16,24 -27,10 -27,-6 C-27,-22 -15,-33 0,-33 C15,-33 27,-22 27,-6 C27,10 16,24 0,24 Z"
    s.part("balloon", at(0, 24, path("M-6,7 L0,-2 L6,7 C2,9 -2,9 -6,7 Z", G1, INK, 6)) + s.toon(d, W, path("M14,-34 C34,-10 18,24 -16,20 L0,34 H40 V-34 Z", G1) + path("M24,-20 C28,0 14,20 -8,24 L10,34 H40 Z", G2), 4)
           + path("M-17,-10 C-17,-20 -10,-26 -2,-27 C-8,-21 -11,-15 -11,-9 C-12,-5 -17,-5 -17,-10 Z", "#fff") + dot(-13.5, 2, 2.6, None, "#fff"), (0, -4))
    cols = ["#ff2e7e", "#ff7a1a", "#ffc21a", "#3ecf4a", "#14b4f4", "#8a4dff"]
    ball = lambda x, y, c: dot(x, y, 8.6, None, c, INK, 3.6) + dot(x - 2.6, y - 3, 2.4, None, "#fff", more='opacity=".9"')
    pts = [(-14, -12), (0, -16), (14, -12), (-18, 2), (18, 2), (-7, -1), (7, -1), (-12, 13), (12, 13), (0, 12), (0, 23)]
    s.part("berry", "".join(ball(x, y, cols[i % 6]) for i, (x, y) in enumerate(pts)) + at(0, -22, s.toon("M0,4 C-6,-2 -16,-2 -22,-8 C-14,-13 -5,-10 0,-4 C3,-13 12,-15 20,-12 C16,-3 8,0 0,4 Z", "#3ecf4a", path("M2,6 C8,0 14,-4 22,-14 V8 Z", "#239a45"), 3.4)) + line("M0,-24 C1,-31 5,-34 9,-36", INK, 5), (0, 0))
    hair = "M-15,-12 C-18,4 -15,20 -4,33 C-2,28 0,28 1,34 C12,26 18,8 15,-12 Z"
    s.part("brush", at(0, 0, rope("M0,-20 L0,-52", "#ffb55a", 10, 4) + shine(-2.6, -40, 1.6, 9) + s.toon(box(-15, -28, 30, 17, 4), "#cfd6e6", path("M5,-30 H20 V0 H5 Z", "#97a1bd") + path("M-20,-21 H20", "none", "#fff", 2.4), 4)
           + s.toon(hair, "#ffe9c4", path("M4,-14 C10,4 6,20 0,36 H30 V-14 Z", "#e8bd86") + line("M-8,-6 C-9,6 -8,14 -4,24 M2,-6 C3,6 3,14 1,22", "#c98f58", 2.4), 4)), (0, 0))
    s.part("brush_wet", path("M-16,8 C-14,20 -12,26 -4,33 C-2,28 0,28 1,34 C10,27 14,18 16,8 C10,13 6,6 0,11 C-6,15 -10,6 -16,8 Z", W) + path("M6,10 C8,20 6,28 1,34 C10,27 14,18 16,8 C12,12 9,9 6,10 Z", G1) + shine(-9, 15, 2, 4, 10), (0, 0))
    c = lambda x, y, r, t: at(x, y, path(box(-r, -r, 2 * r, 2 * r, r * .4), "#fff", INK, 3.4) + path(box(-r * .1, -r * .7, r * .9, r * 1.6, 1), "#cfe4f4"), t)
    s.part("salt", "".join(c(*q) for q in ((-15, 4, 7, 12), (14, 5, 7.6, -14), (0, 0, 9.4, 30), (-6, 12, 6, -20), (9, 13, 5.4, 16), (-1, -11, 5.4, 8))), (0, 6))
    s.part("grain", path(box(-4.6, -4.6, 9.2, 9.2, 2), "#fff", INK, 2.6))
    s.part("shaker", at(0, 0, s.toon("M-14,30 L-11,-12 H11 L14,30 C6,34 -6,34 -14,30 Z", "#e4f4ff", path("M-16,10 L16,6 V40 H-16 Z", "#fff") + path("M5,-14 L8,34 H20 V-14 Z", "#a9cbe6", more='opacity=".7"') + shine(-7, 6, 2, 10, 4), 4)
           + s.toon("M-13,-11 C-13,-28 13,-28 13,-11 Z", "#ff6a8a", path("M3,-30 C10,-22 10,-14 7,-8 H20 V-30 Z", "#d23a66"), 4) + dot(-5, -18, 1.6, None, INK) + dot(0, -20, 1.6, None, INK) + dot(5, -18, 1.6, None, INK)), (0, 6))
    s.save(OUT)


def animals():
    s = Sheet("animals", (-70, -90, 140, 140), 1.25)
    g, g2, g3 = "#6fd34a", "#3fa63a", "#d9f7a6"
    foot = lambda x, m: at(x, 18, path("M-10,4 C-14,-2 -6,-6 0,-5 C6,-6 14,-2 10,4 C6,8 4,3 0,7 C-4,3 -6,8 -10,4 Z", "#ffb52e", INK, 3.4), 0, m, 1)
    eye = lambda x: s.toon(ell(x, -31, 10.5), g, "", 4) + dot(x, -34, 7, 7.2, "#fff") + dot(x, -33.6, 3.9, 4.7, INK) + dot(x - 1.4, -36, 1.6, None, "#fff")
    body = blob([(-26, 0), (-20, -22), (0, -28), (20, -22), (26, 0), (18, 17), (0, 21), (-18, 17)])
    s.part("frog_sit", foot(-18, 1) + foot(18, 1) + eye(-13) + eye(13) + s.toon(body, g, path("M8,-30 C30,-10 22,14 -10,24 H40 V-30 Z", g2) + shine(-14, -15, 5, 3, -24), 4) + dot(0, 6, 17, 13, g3) + line("M-13,-10 C-6,-3 6,-3 13,-10", INK, 3.6) + dot(-17, -8, 4, 2.6, "#ff5a8a", more='opacity=".5"') + dot(17, -8, 4, 2.6, "#ff5a8a", more='opacity=".5"'), (0, 20), True)
    s.part("frog_belly", dot(0, 6, 17, 13, W) + path("M6,-6 C18,0 16,16 -2,19 C14,20 22,8 14,-2 Z", G1) + shine(-7, 1, 3, 5, 20), (0, 20))
    leg = lambda m: at(17 * m, 6, rope("M0,0 C12,6 16,14 12,26", g, 8, 3.6) + at(12, 28, path("M-8,3 C-10,-3 8,-3 10,3 C6,7 -4,7 -8,3 Z", "#ffb52e", INK, 3)), 0, m, 1)
    s.part("frog_jump", leg(-1) + leg(1) + eye(-13) + eye(13) + s.toon(blob([(-23, 0), (-18, -24), (0, -30), (18, -24), (23, 0), (14, 16), (0, 19), (-14, 16)]), g, path("M8,-30 C28,-10 20,14 -10,24 H40 V-30 Z", g2) + shine(-12, -17, 5, 3, -24), 4) + dot(0, 4, 14, 11, g3) + path("M-12,-11 C-5,-6 5,-6 12,-11 C10,2 -10,2 -12,-11 Z", "#8a1f4d", INK, 3), (0, 20))
    s.part("frog_shut", dot(-13, -34, 7.6, 7.8, g) + dot(13, -34, 7.6, 7.8, g) + line("M-19,-33 C-16,-29 -10,-29 -7,-33 M7,-33 C10,-29 16,-29 19,-33", INK, 3.6), (0, 20))
    s.part("tongue", dot(0, 0, 8, 6, "#ff6a92", INK, 3.2) + shine(-2, -2, 2.4, 1.4))
    s.save(OUT)
    s = Sheet("clouds", (-80, -70, 160, 120), 1.0)
    d = "M-44,18 C-62,16 -62,-8 -44,-10 C-42,-32 -16,-38 -6,-24 C6,-38 34,-32 34,-12 C54,-14 60,14 42,18 C20,22 -24,22 -44,18 Z"
    s.part("cloud", s.toon(d, "#dfe6f2", path("M-60,6 C-30,16 20,16 60,-6 V40 H-60 Z", "#b4c0d8") + shine(-24, -17, 10, 5, -14), 4.4) + eyes(0, -2, 12, 4) + smile(0, 5, 5, 3, 3) + dot(-20, 5, 5, 3, "#ff7aa0", more='opacity=".6"') + dot(20, 5, 5, 3, "#ff7aa0", more='opacity=".6"'))
    s.part("wing", s.toon("M0,2 C2,-20 22,-30 28,-18 C33,-8 22,0 12,2 C24,6 22,20 12,20 C4,20 0,10 0,2 Z", W, dot(20, -13, 5, 6, G1) + dot(12, 13, 4, None, G1), 3.2), (0, 0))
    s.part("moth", rope("M0,-10 L0,12", "#4a3a5c", 4, 2) + line("M0,-11 C-2,-17 -6,-19 -9,-19 M0,-11 C2,-17 6,-19 9,-19", INK, 2.4))
    s.part("bug", dot(0, -10, 7, 6, INK) + s.toon(ell(0, 2, 12, 11), "#ff4338", path("M4,-12 C16,-2 12,12 -4,14 H20 V-12 Z", "#c41f2b"), 3.2) + line("M0,-9 V13", INK, 2.8) + dot(-5.5, 0, 2.5, None, INK) + dot(5.5, 0, 2.5, None, INK) + dot(-5, 7, 2, None, INK) + dot(5, 7, 2, None, INK))
    s.part("bee", at(-4, -10, dot(0, 0, 8, 5, "#eaf7ff", INK, 2.6), -20) + s.toon(ell(0, 0, 13, 9.5), "#ffc21a", path("M-4,-14 H2 V14 H-4 Z M7,-14 H12 V14 H7 Z", INK), 3.2) + dot(-8, -1, 1.8, None, INK) + shine(-3, -5, 4, 1.8))
    s.save(OUT)


def signs():
    """Pictures for the menus and the lesson. The cards have twins: a card in the menu gets its colours when you choose it."""
    s = Sheet("signs", (-80, -80, 160, 160), 1.0)
    s.part("i_cup", s.toon("M-24,-36 H24 C24,-6 16,8 5,11 V20 C14,21 19,26 19,33 H-19 C-19,26 -14,21 -5,20 V11 C-16,8 -24,-6 -24,-36 Z", "#ffc21a", path("M8,-40 C10,-10 4,4 -4,12 V40 H30 V-40 Z", "#f09a1c") + shine(-14, -22, 3.4, 9, 6), 4.4)
           + line("M-26,-28 C-44,-30 -42,-6 -21,-4 M26,-28 C44,-30 42,-6 21,-4", INK, 12) + line("M-26,-28 C-44,-30 -42,-6 -21,-4 M26,-28 C44,-30 42,-6 21,-4", "#ffc21a", 4.6) + path(star(0, -16, 9.5, .5), "#fff6dc"), twin=True)
    s.part("i_garden", rope("M0,34 C-2,14 1,4 0,-8", "#3ecf4a", 6) + s.toon("M1,26 C10,8 26,8 34,10 C30,26 16,32 1,28 Z", "#3ecf4a", path("M4,28 C16,26 26,18 34,10 V40 H4 Z", "#239a45"), 4) + s.toon("M-1,32 C-10,16 -24,16 -32,19 C-28,32 -14,37 -1,34 Z", "#3ecf4a", "", 4)
           + at(0, -14, s.toon(petals(7, 26, .55), "#ff2e7e", path("M6,-30 C30,-14 22,20 -8,28 H40 V-30 Z", "#c81f66"), 4.2) + dot(0, 0, 10, None, "#ffc21a", INK, 4)), twin=True)
    s.part("i_clock", dot(0, 2, 32, None, "#fff", INK, 5) + path("M20,-17 C30,2 21,25 -3,29 C12,18 20,2 20,-17 Z", "#d9d0e6") + s.toon("M0,2 L0,-25 A27,27 0 0 1 24,14 Z", "#14b4f4", "", 2.2) + line("M0,2 V-17 M0,2 L12,8", INK, 5.4) + dot(0, 2, 4, None, INK) + s.toon(box(-8, -44, 16, 9, 3), "#ff2e7e", "", 3.8), twin=True)
    pal = blob([(-36, 2), (-28, -24), (2, -34), (32, -22), (38, 4), (24, 14), (16, 22), (18, 32), (0, 34), (-26, 26)])
    s.part("i_palette", s.toon(pal, "#ffcf8a", path("M-40,14 C-14,34 14,26 40,4 V50 H-40 Z", "#e8a35a"), 4.4) + "".join(dot(x, y, 7, None, c, INK, 3) for x, y, c in ((-20, -8, "#ff2e7e"), (-4, -20, "#ffc21a"), (15, -17, "#3ecf4a"), (24, -2, "#14b4f4"), (-20, 12, "#8a4dff"))) + dot(2, 14, 7, 6, "#fff6ea", INK, 3.4), twin=True)
    s.part("i_frame", s.toon(box(-38, -32, 76, 64, 6), "#ffb55a", path("M-40,-2 L40,-34 V40 H-40 Z", "#e08a34"), 4.4) + s.toon(box(-26, -21, 52, 42, 2), "#bfeaff", dot(12, -8, 7, None, "#ffc21a") + path("M-30,24 C-18,-4 -6,2 0,10 C8,-2 20,0 30,14 V30 H-30 Z", "#3ecf4a") + path("M-30,26 C-14,10 6,20 30,16 V30 H-30 Z", "#ff2e7e"), 3), twin=True)
    s.part("i_shell", s.toon(ell(0, 0, 31), "#8a4dff", path("M12,-34 C36,-8 20,28 -16,30 H44 V-34 Z", "#6a33d6"), 5) + line(spiral(2.4, 1, 23, 2.2), INK, 10, 'opacity=".5"') + line(spiral(2.4, 1, 23, 2.2), "#fff6dc", 5.4) + shine(-15, -18, 4, 7, 40), twin=True)
    # Buttons.
    pad = "M-13,-38 H13 V-13 H38 V13 H13 V38 H-13 V13 H-38 V-13 H-13 Z"
    s.part("pad", s.toon(pad, "#5a4a72", path("M-13,13 H38 V38 H-40 V24 Z M20,-13 H40 V20 H20 Z", "#43355a"), 5) + dot(0, 0, 7, None, "#43355a"))
    s.part("pad_arrow", path("M0,-9 L9,6 H-9 Z", W, INK, 4))
    s.part("key_a", s.toon(ell(0, 4, 28), "#c4246a", "", 5) + s.toon(ell(0, -2, 28), "#ff2e7e", shine(-12, -14, 7, 4, -30), 1.5), (0, 0))
    s.part("lock", rope("M-11,-4 V-14 C-11,-30 11,-30 11,-14 V-4", "#cfd6e6", 5) + s.toon(box(-19, -6, 38, 29, 7), "#ffc21a", path("M4,-8 H24 V30 H-6 C4,18 6,6 4,-8 Z", "#f09a1c"), 4.2) + dot(0, 6, 4.6, None, INK) + path("M-2.4,6 L-3.6,16 H3.6 L2.4,6 Z", INK))
    s.part("pin", dot(0, 0, 9, None, "#ff2e7e", INK, 3.6) + shine(-3, -3, 2.6, None))
    s.part("cam", s.toon(box(-30, -18, 60, 40, 8), "#5a4a72", path("M6,-20 H34 V30 H-10 Z", "#43355a"), 4.4) + s.toon(box(-13, -27, 26, 11, 3), "#5a4a72", "", 4) + dot(0, 2, 13, None, "#cfd6e6", INK, 4) + dot(0, 2, 7.4, None, "#14b4f4", INK, 3) + dot(-3, -1, 2.4, None, "#fff") + dot(21, -10, 3, None, "#ffc21a"))
    s.part("hand", s.toon("M-6,30 C-22,20 -24,8 -18,4 C-14,2 -10,6 -7,10 V-24 C-7,-32 5,-32 5,-24 V-2 C12,-6 26,-2 24,10 C23,24 18,30 14,34 Z", "#fff", path("M8,-4 C16,6 12,24 -2,36 H34 V-6 Z", "#d9d0e6"), 4.4), (-1, -28))
    # A bucket for each snail at the end of a round, and the block of the winner.
    s.part("jar", s.toon("M-34,-52 H34 L29,40 C12,48 -12,48 -29,40 Z", "#eef6ff", path("M10,-54 L6,46 H40 V-54 Z", "#cfe0f2") + shine(-22, -10, 3.4, 26, 3), 4.6))
    s.part("jar_front", dot(0, -52, 35, 8, "none", INK, 4.6) + dot(0, -52, 35, 8, "none", "#fff", 1.6) + shine(-22, -12, 3, 24, 3, .85) + shine(-20, 24, 3, 4, 3, .85))
    s.part("arrow", path("M-14,-20 L16,0 L-14,20 L-6,0 Z", W, INK, 5))
    s.part("tick", rope("M-14,0 L-4,11 L16,-12", "#3ecf4a", 8, 4))
    s.save(OUT)


shells()
faces()
presents()
animals()
signs()
