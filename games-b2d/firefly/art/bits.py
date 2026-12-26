"""The fireflies, and small things: signs, sparks and the pictures of the menu."""
import math

from pen import (INK, Sheet, at, blob, blush, box, curls, dot, ell, eye, leaf, line, path, rope, shine, shut, smile, star, star_, wow)


def sheets():
    s = Sheet("bits", (-60, -70, 120, 130), 1.3)
    p = s.part
    A, B = "#ffffff", "#d3d6e2"
    # A firefly: its light is its body. The game gives it its colour. The hat shows what it is like.
    body = s.toon(blob([(-17, 0), (-12, -14), (0, -18), (12, -14), (17, 0), (10, 13), (0, 17), (-10, 13)]), A, path("M-30,4 C-8,12 8,12 30,2 V30 H-30 Z", B, more='opacity=".7"'), 3.6)
    feel = line("M-6,-17 q-3,-9 -10,-10 M6,-17 q3,-9 10,-10", INK, 3) + dot(-17, -27, 3, fill=INK) + dot(17, -27, 3, fill=INK)
    p("fly_a", feel + body + eye(-6, -3, 3.6) + eye(6, -3, 3.6) + smile(0, 4, 3.6, 2.2) + blush(-11, 3, 3.4, 2.6) + blush(11, 3, 3.4, 2.6))
    p("fly_s", feel + body + shut(-6, -3, 3.8, 2.4) + shut(6, -3, 3.8, 2.4) + smile(0, 4, 2.6, 2) + blush(-11, 3, 3.4, 2.6) + blush(11, 3, 3.4, 2.6))
    p("fly_wing", s.toon(leaf(0, 0, -40, 30, 9), "#e8f7ff", "", 2.6, 'opacity=".85"'))
    hats = {
        1: at(-9, -15, s.toon("M0,0 C-10,-9 -14,2 -10,6 C-6,8 -2,4 0,0 C2,4 6,8 10,6 C14,2 10,-9 0,0 Z", "#ff9ec6", "", 2.4)),                                                              # shy: a ribbon
        2: s.toon("M-12,-13 C-10,-25 10,-25 12,-13 Z", "#3f6fd0", path("M0,-30 H20 V0 H0 Z", "#ffd23b"), 2.8) + line("M0,-22 V-28", INK, 3) + s.toon(ell(-7, -29, 8, 3), "#ff5f5f", "", 2) + s.toon(ell(7, -29, 8, 3), "#ffd23b", "", 2),   # it goes round: a cap with a propeller
        3: s.toon("M-9,-19 C-12,-26 -4,-28 0,-22 C4,-28 12,-26 9,-19 L0,-12 Z", "#ff5f7a", "", 2.6),                                                                                      # one of two: a heart
        4: s.toon("M-14,-12 C-10,-24 4,-32 20,-24 C16,-22 14,-18 13,-12 C6,-16 -6,-16 -14,-12 Z", "#7a8fe8", path("M-20,-18 H30 V-14 H-20 Z", "#fff"), 2.8) + dot(21, -22, 4.4, fill="#fff", stroke=INK, w=2.4),   # it sleeps: a night cap
        5: s.toon("M-13,-12 L-15,-26 L-7,-20 L0,-30 L7,-20 L15,-26 L13,-12 C6,-15 -6,-15 -13,-12 Z", "#ffce54", "", 2.8) + dot(0, -18, 2.4, fill="#ff5f7a"),                                         # the rainbow: a crown
        6: line("M-15,-4 C-17,-25 17,-25 15,-4", INK, 7) + line("M-15,-4 C-17,-25 17,-25 15,-4", "#ff7a5a", 2.6) + s.toon(box(-21, -7, 8, 13, 4), "#ff7a5a", "", 2.6) + s.toon(box(13, -7, 8, 13, 4), "#ff7a5a", "", 2.6),   # it hears music
        7: s.toon(leaf(-2, -14, -70, 22, 8), "#5fd09a", "", 2.6) + s.toon(leaf(0, -14, -130, 20, 7), "#4fbf7c", "", 2.6),                                                                    # it hides: leaves
        8: s.toon(star_(0, -22, 11, 5, .5), "#ffe27a", "", 2.6),                                                                                                                          # it fell from the sky
        9: s.toon("M4,-34 C-10,-34 -14,-20 -6,-13 C0,-9 8,-10 11,-15 C2,-14 -2,-24 4,-34 Z", "#e6e4ff", "", 2.6),                                                                           # it comes from the moon
    }
    for n, g in hats.items():
        p(f"fly_hat{n}", g)

    p("spark", path(star_(0, 0, 16, 4, .28), A))
    p("star", s.toon(star_(0, 0, 20, 5, .52, soft=True), "#ffe27a", path("M-30,6 C-8,14 8,14 30,4 V30 H-30 Z", "#f2b53a"), 3.4))
    p("ring", dot(0, 0, 26, fill="none", stroke=A, w=4))
    p("bubble", dot(0, 0, 26, fill="#e8f7ff", stroke=A, w=3, more='fill-opacity=".16"') + line("M-16,-8 C-14,-15 -9,-18 -4,-19", A, 5) + dot(12, 12, 3.4, fill=A, more='opacity=".7"'))
    p("note", s.toon("M-4,16 C-4,24 -20,24 -20,15 C-20,8 -10,7 -8,9 V-18 L16,-24 V8 C16,16 1,17 1,9 C1,2 8,0 11,2 V-10 L-4,-6 Z", A, "", 3))
    p("zed", s.toon("M-10,-12 H11 V-6 L-1,7 H11 V14 H-12 V7 L1,-5 H-10 Z", A, "", 3))
    p("heart", s.toon("M0,18 C-24,2 -20,-18 -8,-17 C-3,-17 0,-12 0,-9 C0,-12 3,-17 8,-17 C20,-18 24,2 0,18 Z", "#ff5f7a", path("M-30,4 C-8,12 8,10 30,-4 V30 H-30 Z", "#d93a5c") + shine(-10, -8, 4, 3), 3.6))
    p("flake", line("M0,-14 V14 M-12,-7 L12,7 M-12,7 L12,-7", A, 4))
    p("dot", dot(0, 0, 8, fill=A))
    p("butterfly", s.toon("M0,0 C-6,-22 -30,-24 -28,-8 C-27,0 -14,3 0,0 Z", A, dot(-18, -10, 5, 4, B), 3) + s.toon("M0,0 C-12,2 -22,8 -18,16 C-12,22 -2,12 0,0 Z", B, "", 3), (0, 0))
    p("lock", s.toon("M-20,14 A25,25 0 1 1 12,-24 A20,20 0 0 0 -20,14 Z".replace("-20,14 A25,25 0 1 1 12,-24", "10,-28 A27,27 0 1 0 26,12"), "#fff3b0", "", 3.8) if False else s.toon("M6,-30 C-22,-28 -32,0 -18,18 C-6,32 20,28 28,10 C12,16 -6,8 -6,-8 C-6,-18 -1,-26 6,-30 Z", "#ffe9a0", path("M-40,6 C-10,24 10,24 40,0 V40 H-40 Z", "#e8c46a"), 4) + shut(-12, 2, 4.4, 3))
    p("ui_net", dot(0, -14, 20, 18, "#dff4ff", INK, 5, 'fill-opacity=".8"') + line("M-16,-22 H16 M-19,-12 H19 M-14,-3 H14 M-8,-30 V2 M0,-32 V4 M8,-30 V2", "#7fa8c8", 2) + dot(0, -14, 20, 18, "none", "#ff7a6a", 3) + rope("M0,6 V40", "#c98848", 5, 3.6), (0, 0))
    p("ui_jar", s.toon("M-14,-16 C-22,-12 -22,-4 -22,4 V20 C-22,28 -18,30 -12,30 H12 C18,30 22,28 22,20 V4 C22,-4 22,-12 14,-16 Z", "#cdeeff", dot(-7, 10, 6, 6, "#ffe066") + dot(7, 17, 6, 6, "#ff8a8a") + dot(5, 1, 6, 6, "#7fd0ff"), 4) + s.toon(box(-16, -28, 32, 12, 4), "#e0703e", "", 4))
    p("ui_book", s.toon("M0,-16 C-10,-26 -28,-26 -38,-22 V20 C-28,16 -10,16 0,26 C10,16 28,16 38,20 V-22 C28,-26 10,-26 0,-16 Z", "#fff6e0", path("M0,-40 V40 H60 V-40 Z", "#ecd9b8") + line("M0,-16 V26 M-28,-12 q10,-1 18,4 M-28,-2 q10,-1 18,4 M10,-8 q8,-5 18,-4 M10,2 q8,-5 18,-4", "#b08a5c", 3), 4))
    p("ui_moon", s.toon("M8,-30 C-20,-30 -32,-2 -18,18 C-4,34 22,28 28,10 C12,14 -4,6 -4,-10 C-4,-18 2,-26 8,-30 Z", "#ffe9a0", path("M-40,6 C-10,24 10,24 40,0 V40 H-40 Z", "#e8c46a"), 4))
    p("ui_hand", s.toon("M-8,30 C-22,14 -24,4 -18,0 C-14,-2 -11,2 -9,6 V-24 C-9,-32 2,-32 2,-24 V-6 C6,-10 12,-8 12,-3 C16,-6 21,-3 20,2 C26,1 27,6 26,12 C25,24 18,30 16,32 Z", "#fff0dc", path("M-40,14 C0,28 20,18 40,8 V50 H-40 Z", "#e8caa8"), 4))
    p("ui_arrow", s.toon("M-16,-20 L18,0 L-16,20 C-10,6 -10,-6 -16,-20 Z", "#ffe27a", path("M-30,2 C-4,8 10,4 40,-2 V40 H-30 Z", "#f2b53a"), 4))
    p("ui_ok", s.toon(ell(0, 0, 24, 24), "#5fd06a", path("M-40,6 C-10,16 10,16 40,2 V40 H-40 Z", "#3da34f"), 4) + line("M-10,1 L-2,9 L12,-8", "#fff", 6))
    return [s]
