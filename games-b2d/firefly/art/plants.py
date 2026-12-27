"""Trees, flowers and grass. Most are nearly white: each forest gives them its own colours."""
import math
import random

from pen import (INK, Sheet, at, blob, box, curls, dot, ell, leaf, line, path, rope, shine, star_, tufts)

A, B, C = "#ffffff", "#cfd3dd", "#a7adbd"


def heads(s):
    """Flower heads with their middle as the pivot."""
    ring = lambda n, r, long, wide, c, off=0: "".join(at(0, 0, s.toon(leaf(0, 0, off + i * 360 / n, long, wide), c, path(leaf(0, 0, off + i * 360 / n, long * .6, wide * .35), C, more='opacity=".5"'), 3.8)) for i in range(n))
    yolk = lambda r: s.toon(ell(0, 0, r, r), "#ffd84d", path(ell(2, r * .8, r * 1.2, r * .7), "#eda92f"), 3.4)
    fat = lambda n, d, r, c, off=0: "".join(s.toon(ell(d * math.cos(math.radians(off + i * 360 / n)), d * math.sin(math.radians(off + i * 360 / n)), r, r), c, "", 3.8) for i in range(n))
    s.part("head0", ring(10, 0, 36, 10, A))                                     # a daisy
    s.part("head1", fat(5, 18, 15, A) + "".join(line(f"M{10 * math.cos(a):.1f},{10 * math.sin(a):.1f} L{20 * math.cos(a):.1f},{20 * math.sin(a):.1f}", C, 3) for a in [i * 2 * math.pi / 5 for i in range(5)]))   # five round petals
    s.part("head2", s.toon("M-26,-22 C-20,-26 -14,-20 -11,-14 L0,-32 L11,-14 C14,-20 20,-26 26,-22 C30,4 18,22 0,22 C-18,22 -30,4 -26,-22 Z", A, path("M-40,2 C-10,14 10,14 40,0 V40 H-40 Z", B) + line("M-11,-14 C-14,0 -10,12 -4,20 M11,-14 C14,0 10,12 4,20", C, 3)))        # a tulip
    s.part("head3", fat(9, 26, 11, B) + fat(6, 13, 12, A, 20) + s.toon(ell(0, 0, 10, 10), A, line("M-4,1 q4,-6 7,0 q-2,5 -6,3", C, 2.4), 3.4))       # a peony
    s.part("head4", s.toon("M-22,18 C-26,-4 -20,-26 0,-28 C20,-26 26,-4 22,18 L12,12 L6,22 L0,13 L-6,22 L-12,12 Z", A, path("M4,-40 C14,-20 14,0 8,30 H40 V-40 Z", B) + line("M-10,-14 C-13,-4 -13,4 -12,10", "#fff", 3)))        # a bell
    s.part("head5", s.toon(star_(0, 0, 36, 6, .5, soft=True), A, path(star_(0, 0, 20, 6, .5, soft=True), B)))   # a star
    s.part("yolk", yolk(10))
    s.part("puff", "".join(line(f"M0,0 L{26 * math.cos(a):.1f},{26 * math.sin(a):.1f}", "#dfe6f5", 2) + dot(27 * math.cos(a), 27 * math.sin(a), 4.4, fill="#ffffff", more='opacity=".95"') for a in [i * math.pi / 9 for i in range(18)]) + "".join(dot(15 * math.cos(a), 15 * math.sin(a), 4, fill="#ffffff", more='opacity=".8"') for a in [i * math.pi / 5 for i in range(10)]) + dot(0, 0, 6, fill="#c7a86a", stroke=INK, w=3))
    # Stems with their foot as the pivot. They are 100 units long, and the game makes them longer.
    s.part("stem0", rope("M0,0 C-6,-36 8,-64 0,-100", A, 5, 3.6) + s.toon(leaf(0, -20, -30, 40, 12), A, path(leaf(0, -18, -26, 40, 8), B), 3.6) + s.toon(leaf(0, -36, -150, 36, 11), A, "", 3.6))
    s.part("stem1", rope("M0,0 C8,-30 -8,-66 0,-100", A, 5, 3.6) + s.toon(leaf(0, -4, -62, 56, 9), B, "", 3.6) + s.toon(leaf(0, -4, -118, 50, 9), A, "", 3.6))


def ground(s):
    dice = random.Random(4)
    for n in range(3):
        blades = ""
        for i in range(6):
            x = -18 + i * 7
            h = dice.uniform(22, 40)
            blades += s.toon(f"M{x - 4},2 Q{x - 2 + dice.uniform(-6, 2):.0f},{-h * .6:.0f} {x + dice.uniform(-13, 13):.0f},{-h:.0f} Q{x + 5},{-h * .5:.0f} {x + 5},2 Z", A if i % 2 else B, "", 3)
        s.part(f"tuft{n}", blades)
    s.part("fern", "".join(at(0, 0, line("M0,0 C4,-30 16,-54 38,-66", INK, 9) + "".join(s.toon(leaf(x, y, q, l, 6), A if k % 2 else B, "", 2.8) for k, (x, y, l) in enumerate(((2, -16, 22), (6, -28, 24), (12, -40, 22), (20, -51, 18), (30, -61, 13)), 0) for q in (-10, -115)) + line("M0,0 C4,-30 16,-54 38,-66", B, 3.4), t, k2, 1) for t, k2 in ((-34, 1), (34, -1), (-4, 1))))
    s.part("bush", s.toon(curls(0, -34, 58, 32, 11, .3, .2, 9), A, path("M-100,-30 C-40,-8 40,-8 100,-38 V20 H-100 Z", B) + line("M-30,-44 q8,-10 18,-6 M8,-52 q9,-8 18,-3", C, 4)))
    s.part("reed", rope("M-10,0 C-12,-40 -8,-70 -12,-96 M12,0 C14,-30 10,-60 16,-78", A, 4, 3.2) + s.toon(box(-18, -122, 12, 32, 6), "#b5713c", path("M-12,-130 H0 V-80 H-12 Z", "#8a5230"), 3.6) + s.toon(box(10, -104, 12, 30, 6), "#b5713c", path("M16,-110 H30 V-60 H16 Z", "#8a5230"), 3.6) + s.toon(leaf(0, 0, -72, 84, 8), B, "", 3.2) + s.toon(leaf(0, 0, -112, 74, 8), A, "", 3.2))
    s.part("rock", s.toon(blob([(-40, 0), (-44, -18), (-22, -38), (8, -42), (36, -24), (42, 0)], .8), A, path("M0,-60 C10,-30 0,-10 6,20 H70 V-60 Z", B) + line("M-22,-26 L-10,-32", "#fff", 4)))
    s.part("shrooms", "".join(at(x, y, s.toon("M-5,0 L-4,-20 H4 L5,0 Z", "#fff0dc", "", 3.4) + s.toon("M-18,-16 C-18,-38 18,-38 18,-16 C8,-12 -8,-12 -18,-16 Z", A, path("M-30,-20 C-8,-14 8,-16 30,-26 V0 H-30 Z", B) + dot(-6, -26, 3.4) + dot(6, -22, 2.6), 3.6), t, k) for x, y, t, k in ((-18, 0, -10, .9), (16, 0, 12, 1), (0, 3, 0, 1.25))))
    s.part("heap", s.toon(blob([(-62, 0), (-44, -22), (-14, -34), (18, -28), (46, -16), (64, 0)]), "#ffffff", path("M-80,-8 C-20,4 20,2 80,-14 V20 H-80 Z", "#c9d8f6")))
    s.part("leaf", s.toon(leaf(-15, 0, 0, 30, 11), A, line("M-13,0 H11", B, 2.6), 3))
    s.part("petal", path(leaf(-9, 0, 0, 18, 7), A))
    s.part("pebbles", s.toon(ell(-12, -5, 11, 6), A, "", 3) + s.toon(ell(10, -4, 8, 5), B, "", 3) + s.toon(ell(26, -3, 5, 3.4), A, "", 3))


def trees(s):
    t = Sheet("trees", (-210, -520, 430, 720), 0.46)
    W = 6
    t.part("trunk0", t.toon("M-30,-330 C-24,-200 -26,-90 -58,0 C-30,-14 -16,-4 0,2 C16,-6 34,-14 62,0 C30,-90 24,-200 32,-330 Z", A, path("M6,-340 C18,-200 4,-90 20,20 H120 V-340 Z", B) + line("M-12,-60 C-16,-90 -10,-110 -13,-140 M-4,-190 q-8,-24 -2,-46", C, 5), W))
    t.part("trunk1", t.toon("M-18,-340 C-44,-250 10,-170 -20,-90 C-28,-50 -40,-20 -54,0 C-24,-10 -10,0 4,2 C22,-8 34,-8 52,0 C26,-40 18,-80 26,-110 C44,-190 -4,-250 22,-340 Z", A, path("M4,-350 C-16,-250 36,-190 4,-100 C0,-60 8,-20 14,20 H120 V-350 Z", B), W) + at(18, -170, t.toon("M-6,10 C16,-10 40,-20 66,-60 L74,-54 C56,-10 30,10 0,26 Z", B, "", W)))
    t.part("trunk2", t.toon("M-16,-350 C-14,-220 -18,-100 -30,0 H30 C18,-100 14,-220 16,-350 Z", "#fff8ee", "".join(path(f"M{x},{y} h{w} v9 h{-w} Z", "#5a4a5e") for x, y, w in ((-30, -60, 26), (2, -100, 30), (-30, -150, 20), (-2, -190, 30), (-30, -240, 26), (4, -290, 30))) + path("M8,-360 V20 H60 V-360 Z", "#cbbfcc", more='opacity=".6"'), W))
    t.part("crown0", t.toon(curls(0, 0, 150, 96, 13, .24, .2, 4), A, path("M-240,14 C-80,70 80,70 240,-10 V200 H-240 Z", B) + path("M-240,62 C-60,106 80,106 240,46 V200 H-240 Z", C, more='opacity=".6"') + line("M-90,-30 q18,-20 40,-12 M-10,-56 q20,-16 42,-6 M60,-10 q16,-14 34,-6", B, 7), W))
    t.part("crown1", t.toon(curls(0, -20, 100, 140, 13, .22, .2, 7), A, path("M-240,30 C-80,80 80,80 240,0 V200 H-240 Z", B) + path("M-240,84 C-60,120 80,120 240,66 V200 H-240 Z", C, more='opacity=".6"') + line("M-50,-60 q18,-18 36,-10 M10,-90 q16,-14 34,-6 M-10,0 q16,-14 34,-6", B, 7), W))
    droop = "".join(t.toon(f"M{x - 17},-20 C{x - 22},{h * .5:.0f} {x - 14},{h * .9:.0f} {x},{h} C{x + 14},{h * .9:.0f} {x + 22},{h * .5:.0f} {x + 17},-20 Z", A if i % 2 else B, "", W) for i, (x, h) in enumerate(((-150, 90), (-112, 150), (-70, 118), (-28, 170), (16, 124), (58, 166), (100, 112), (142, 140))))
    t.part("crown2", droop + t.toon(curls(0, -40, 164, 62, 12, .24, .1, 2), A, path("M-240,-30 C-80,10 80,10 240,-40 V200 H-240 Z", B), W))
    layers = ""
    for y, w, h in ((-70, 150, 130), (-160, 124, 120), (-244, 96, 110), (-320, 66, 110)):
        layers += t.toon(f"M0,{y - h} C{w * .3},{y - h * .4} {w * .8},{y - 20} {w},{y} C{w * .7},{y + 12} {w * .5},{y - 4} {w * .3},{y + 10} C{w * .1},{y + 18} {-w * .1},{y + 18} {-w * .3},{y + 10} C{-w * .5},{y - 4} {-w * .7},{y + 12} {-w},{y} C{-w * .8},{y - 20} {-w * .3},{y - h * .4} 0,{y - h} Z", A, path(f"M10,{y - h - 10} C{w * .3},{y - h * .4} {w * .2},{y - 10} {w * .1},{y + 30} H{w * 2} V{y - h - 10} Z", B), W)
    t.part("pine", t.toon(box(-18, -80, 36, 84, 6), C, "", W) + layers)
    t.part("snowcaps", "".join(path(f"M0,{y - h + 2} C{w * .24},{y - h * .5} {w * .5},{y - h * .28} {w * .66},{y - h * .2} C{w * .4},{y - h * .14} {w * .3},{y - h * .3} {w * .12},{y - h * .2} C0,{y - h * .12} {-w * .2},{y - h * .3} {-w * .3},{y - h * .2} C{-w * .46},{y - h * .14} {-w * .5},{y - h * .2} {-w * .66},{y - h * .2} C{-w * .5},{y - h * .28} {-w * .24},{y - h * .5} 0,{y - h + 2} Z", "#ffffff") for y, w, h in ((-70, 150, 130), (-160, 124, 120), (-244, 96, 110), (-320, 66, 110))))
    # A mushroom as large as a tree: its foot, and its cap.
    t.part("bigfoot", t.toon("M-34,-330 C-30,-200 -36,-90 -56,0 H56 C36,-90 30,-200 34,-330 Z", "#fff0dc", path("M6,-340 C16,-200 4,-90 16,20 H120 V-340 Z", "#dcc0a4") + line("M-14,-60 V-150 M-20,-190 V-240", "#e6d0b4", 5), W) + t.toon("M-44,-262 C-20,-250 20,-250 44,-262 L52,-236 C20,-222 -20,-222 -52,-236 Z", "#fff8ec", "", W))
    t.part("bigcap", t.toon("M-190,40 C-206,-60 -100,-130 0,-130 C100,-130 206,-60 190,40 C100,70 -100,70 -190,40 Z", A, path("M-240,20 C-100,64 100,64 240,-30 V120 H-240 Z", B) + "".join(dot(x, y, r, r * .8, "#fff", more='opacity=".85"') for x, y, r in ((-120, -20, 26), (-40, -84, 30), (60, -44, 36), (130, 0, 18), (-50, 10, 16), (10, 16, 12))), W))
    t.part("column", t.toon("M-60,0 L-66,-150 L-40,-300 L-52,-470 L50,-470 L42,-310 L66,-160 L58,0 Z", A, path("M10,-480 L2,-300 L20,-160 L6,20 H120 V-480 Z", B) + line("M-34,-60 L-38,-140 M-22,-330 L-30,-420", C, 6), W))
    t.part("ball", t.toon(box(-12, -110, 24, 112, 4), "#b98a5c", "", W) + "".join(t.toon(curls(0, y, r, r * .92, 12, .12, .1, int(r)), A, path(ell(r * .3, y + r * .5, r * 1.1, r * .9), B), W) for y, r in ((-300, 44), (-226, 62), (-134, 82))))
    t.part("cone", t.toon(box(-12, -70, 24, 72, 4), "#b98a5c", "", W) + t.toon("M0,-372 C24,-290 74,-160 84,-76 C40,-56 -40,-56 -84,-76 C-74,-160 -24,-290 0,-372 Z", A, path("M8,-390 C20,-250 30,-140 24,-30 H140 V-390 Z", B) + line("M-60,-120 C-20,-104 20,-104 74,-128 M-46,-190 C-16,-176 20,-176 56,-198 M-30,-256 C-10,-246 14,-246 38,-262", C, 6), W))
    t.part("cloudtree", t.toon("M-24,-250 C-14,-160 -20,-80 -44,0 H44 C20,-80 14,-160 24,-250 Z", "#d9b8e8", path("M6,-260 V20 H80 V-260 Z", "#b992cf"), W) + t.toon(curls(0, -300, 140, 74, 12, .34, .2, 5), A, path("M-240,-290 C-80,-240 80,-240 240,-310 V-100 H-240 Z", B), W))
    return t


def far():
    """Shapes without a line. They stand far away, or close to the eye, and get their colour in the game."""
    f = Sheet("far", (-290, -540, 580, 580), 0.36)
    w = "#ffffff"
    f.part("far_pine", path("M0,-480 L46,-370 L26,-372 L76,-262 L44,-266 L104,-140 L60,-146 L128,-20 H14 V10 H-14 V-20 H-128 L-60,-146 L-104,-140 L-44,-266 L-76,-262 L-26,-372 L-46,-370 Z", w, w, 8))
    f.part("far_round", path(curls(0, -330, 140, 116, 14, .2, .2, 3), w) + path("M-18,-260 C-12,-120 -16,-60 -40,10 H40 C16,-60 12,-120 18,-260 Z", w))
    f.part("far_tall", path("M-24,-520 C-18,-300 -20,-120 -44,10 H44 C20,-120 18,-300 24,-520 Z", w) + line("M0,-260 C40,-300 80,-310 120,-370 M0,-330 C-40,-370 -70,-380 -110,-450 M0,-170 C-30,-196 -56,-200 -86,-240", w, 13))
    f.part("far_shroom", path("M-190,-250 C-196,-350 -90,-420 0,-420 C90,-420 196,-350 190,-250 C110,-222 -110,-222 -190,-250 Z", w) + path("M-34,-260 C-28,-140 -30,-60 -50,10 H50 C30,-60 28,-140 34,-260 Z", w))
    f.part("far_spike", path("M-150,10 L-120,-180 L-90,-230 L-64,-170 L-50,-60 L-40,-330 L0,-420 L44,-330 L54,-60 L70,-200 L104,-270 L136,-200 L160,10 Z", w))
    f.part("far_cloud", path(curls(0, -120, 190, 74, 11, .4, .2, 8), w))
    f.part("far_cone", path("M0,-420 C40,-300 90,-160 96,-60 C50,-40 16,-44 14,-40 V10 H-14 V-40 C-16,-44 -50,-40 -96,-60 C-90,-160 -40,-300 0,-420 Z", w))
    f.part("near_fern", "".join(at(0, 20, line("M0,0 C10,-80 40,-150 100,-190", w, 9) + "".join(path(leaf(x, y, q, l, 15), w) for x, y, l in ((4, -40, 56), (14, -76, 62), (28, -110, 58), (48, -142, 48), (74, -170, 36)) for q in (-14, -112)), t, k, abs(k)) for t, k in ((-46, 1), (46, -1), (-10, .9), (14, -.9))))
    f.part("near_grass", "".join(path(f"M{x - 13},20 Q{x - 8 + d * .3:.0f},{-h * .5:.0f} {x + d},{-h} Q{x + 12 + d * .3:.0f},{-h * .5:.0f} {x + 13},20 Z", w) for x, h, d in ((-150, 90, -30), (-116, 140, 14), (-84, 104, -18), (-50, 160, 24), (-16, 116, -8), (18, 172, -26), (50, 120, 20), (84, 150, 32), (118, 96, -10), (150, 124, 26))))
    f.part("near_leaves", line("M-210,-500 C-120,-470 -20,-470 60,-400", w, 12) + "".join(path(leaf(x, y, t, l, 26), w) for x, y, t, l in ((-190, -496, 70, 100), (-150, -484, 100, 110), (-110, -478, 60, 110), (-70, -474, 96, 104), (-30, -462, 58, 104), (10, -440, 90, 90), (44, -412, 40, 80), (60, -400, 70, 70))), (-210, -500))
    return f


def sheets():
    s = Sheet("plants", (-110, -140, 220, 200), 0.9)
    heads(s)
    ground(s)
    return [s, trees(s), far()]
