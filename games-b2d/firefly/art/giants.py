"""The ten large things that wake at the end of each forest."""
import math

from pen import (INK, Sheet, at, blob, blush, box, curls, dot, ell, eye, leaf, line, path, rope, shine, shut, star, star_, tufts, wow)

W = 6


def faces(s, name, x0, x1, y, r, my, mr):
    """Two faces that lie over the picture: one asleep, and one awake."""
    cheeks = blush(x0 * 1.55 - x1 * .55, y + r * 1.9, r * 1.1, r * .75) + blush(x1 * 1.55 - x0 * .55, y + r * 1.9, r * 1.1, r * .75)
    mx = (x0 + x1) / 2
    s.part(f"{name}_sleep", shut(x0, y, r * 1.2, r * .55) + shut(x1, y, r * 1.2, r * .55) + line(f"M{mx - mr * .5},{my} Q{mx},{my + mr * .5} {mx + mr * .5},{my}", INK, r * .45) + cheeks)
    s.part(f"{name}_awake", eye(x0, y, r) + eye(x1, y, r) + wow(mx, my, mr) + cheeks)


def mushroom(s):
    stem = s.toon(blob([(-66, -230), (-56, -130), (-84, -30), (-60, 0), (60, 0), (84, -30), (56, -130), (66, -230)]), "#fff0dc", path("M20,-240 C34,-140 10,-40 6,20 H140 V-240 Z", "#e6c8a6"), W)
    cap = "M-210,-190 C-226,-300 -120,-400 0,-400 C120,-400 226,-300 210,-190 C110,-150 -110,-150 -210,-190 Z"
    spots = "".join(dot(x, y, r, r * .8, "#fff4ea") for x, y, r in ((-136, -262, 30), (-40, -346, 34), (74, -300, 40), (150, -230, 22), (-64, -238, 18), (10, -226, 13)))
    gills = path("M-190,-186 C-110,-150 110,-150 190,-186 C110,-204 -110,-204 -190,-186 Z", "#d98a7a")
    s.part("giant0", stem + s.toon(cap, "#ff6b5e", path("M-240,-220 C-110,-172 110,-172 250,-280 V-100 H-240 Z", "#cf3d57") + gills + spots, W) + shine(-110, -350, 40, 12, -32))
    beard = s.toon("M-62,-92 C-52,-104 -20,-106 0,-96 C20,-106 52,-104 62,-92 C66,-50 40,-30 30,-34 C26,-16 10,-10 0,-2 C-10,-10 -26,-16 -30,-34 C-40,-30 -66,-50 -62,-92 Z", "#ffffff", path("M0,-90 C10,-50 10,-20 0,10 H80 V-100 Z", "#dfe0f0"), W * .9)
    brow = lambda dy: s.toon(leaf(-6, -146 + dy, 172, 40, 9), "#fff", "", 4.6) + s.toon(leaf(6, -146 + dy, 8, 40, 9), "#fff", "", 4.6)
    nose = s.toon(ell(0, -106, 12, 10), "#ffb9a0", "", 4.4) + blush(-44, -108, 10, 7) + blush(44, -108, 10, 7)
    s.part("giant0_sleep", beard + brow(6) + shut(-24, -122, 11, 5) + shut(24, -122, 11, 5) + nose)
    s.part("giant0_awake", beard + brow(-6) + eye(-24, -124, 9) + eye(24, -124, 9) + nose + wow(0, -80, 13))


def frog(s):
    c, d, b = "#58c95a", "#2f9150", "#eaffc0"
    body = s.toon(ell(-124, -26, 62, 32), d, "", W) + s.toon(ell(124, -26, 62, 32), d, "", W)
    body += s.toon(blob([(-150, -90), (-136, -200), (-70, -244), (70, -244), (136, -200), (150, -90), (90, -8), (-90, -8)]), c, path("M-120,-86 C-84,-130 84,-130 120,-86 L110,20 H-110 Z", b) + "".join(dot(x, y, r, r * .8, d) for x, y, r in ((-104, -196, 13), (-80, -216, 7), (110, -186, 10), (92, -210, 6))), W)
    body += "".join(s.toon(ell(x, -262, 48, 46), c, "", W) for x in (-76, 76))
    body += "".join(s.toon(blob([(x - 18, -90), (x - 14, -40), (x - 34, -4), (x + 34, -4), (x + 14, -40), (x + 18, -90)]), c, path(f"M{x - 50},-20 H{x + 50} V10 H{x - 50} Z", d), W) for x in (-52, 52))
    crown = "".join(at(0, -292, s.toon(leaf(0, 0, t, 62, 18), k, "", 5)) for t, k in ((-160, "#ff9ec6"), (-20, "#ff9ec6"), (-132, "#ffc2dc"), (-48, "#ffc2dc"), (-110, "#fff0f6"), (-70, "#fff0f6"), (-90, "#ffffff")))
    s.part("giant1", body + crown)
    s.part("giant1_sleep", shut(-76, -262, 24, 7) + shut(76, -262, 24, 7) + line("M-74,-172 Q0,-134 74,-172", INK, 7) + blush(-104, -164, 20, 13) + blush(104, -164, 20, 13))
    s.part("giant1_awake", "".join(dot(x, -266, 31, 31) + eye(x + 3, -266, 19, 1.15) for x in (-76, 76)) + s.toon("M-84,-182 Q0,-158 84,-182 C84,-86 -84,-86 -84,-182 Z", "#6b1f35", dot(0, -106, 46, 24, "#ff7b8a"), W) + blush(-112, -164, 18, 12) + blush(112, -164, 18, 12))
    s.part("giant1_throat", s.toon(ell(0, 0, 70, 58), "#f8ffd8", path("M-90,14 C-30,34 30,34 90,8 V80 H-90 Z", "#cfe89a"), W) + shine(-24, -30, 18, 9))


def treehouse(s):
    bark, bark2 = "#a86f48", "#7d4c36"
    tree = s.toon(blob([(-60, -300), (-50, -160), (-78, -60), (-150, 0), (-60, -10), (0, 4), (70, -10), (156, 0), (84, -60), (52, -160), (64, -300)]), bark, path("M10,-320 C24,-180 10,-60 40,20 H200 V-320 Z", bark2) + line("M-40,-20 C-46,-50 -40,-70 -44,-84", bark2, 5), W)
    crown = s.toon(curls(-120, -330, 110, 72, 10, .28, .2, 3), "#4fa35a", path("M-300,-310 C-160,-260 -60,-270 40,-320 V-200 H-300 Z", "#357c4c"), W) + s.toon(curls(130, -340, 106, 70, 10, .28, .5, 5), "#4fa35a", path("M0,-316 C100,-270 180,-270 320,-330 V-200 H0 Z", "#357c4c"), W) + s.toon(curls(0, -388, 130, 66, 11, .28, .1, 7), "#6fc46a", path("M-200,-360 C-60,-320 60,-320 200,-376 V-260 H-200 Z", "#4fa35a"), W)

    def hut(x, y, wall, roof, k):
        g = s.toon(box(-34, -44, 68, 48, 6), wall, path("M8,-60 H60 V20 H8 Z", "#1d1420", more='opacity=".12"'), W * .9)
        g += s.toon("M-50,-40 L0,-88 L50,-40 C30,-34 -30,-34 -50,-40 Z", roof, path("M4,-100 L70,-30 H8 Z", "#1d1420", more='opacity=".16"'), W * .9)
        g += path(ell(0, -22, 13, 13), "#4a3a5e", INK, 5) + line("M-13,-22 H13 M0,-35 V-9", INK, 3.4) + s.toon(box(-46, 2, 92, 10, 4), "#c98d57", "", W * .8)
        return at(x, y, g, 0, k)
    huts = [(-112, -206, "#ffe2b0", "#ff7a5a", 1.0), (118, -176, "#d8f0ff", "#8b6ae0", .95), (-6, -306, "#fff0d0", "#2fb7a0", .92)]
    door = s.toon("M-24,0 V-46 C-24,-72 24,-72 24,-46 V0 Z", "#c9553f", path("M2,-80 H40 V10 H2 Z", "#9c3b34") + dot(13, -26, 4, fill="#ffd23b"), 5)
    s.part("giant2", crown + tree + rope("M-60,-198 C-20,-180 40,-180 72,-176", "#e0b050", 3, 3) + "".join(hut(*h) for h in huts) + at(0, -2, door))
    s.part("giant2_lit", path(ell(0, 0, 13, 13), "#fff3a8", INK, 5) + line("M-13,0 H13 M0,-13 V13", INK, 3.4))
    cheeks = blush(-38, -118, 9, 6) + blush(38, -118, 9, 6)
    s.part("giant2_awake", eye(-20, -136, 9) + eye(20, -136, 9) + wow(0, -112, 11) + cheeks)
    s.part("giant2_sleep", shut(-20, -136, 11, 5) + shut(20, -136, 11, 5) + line("M-6,-114 Q0,-109 6,-114", INK, 4) + cheeks)


def heart(s):
    def spike(x, w, h, lean, c):
        c1, c2, c3 = c
        dd = f"M{x - w},0 L{x - w + lean * .6},{-h * .76} L{x + lean},{-h} L{x + w + lean * .6},{-h * .76} L{x + w},0 Z"
        return s.toon(dd, c1, path(f"M{x + w * .25},10 L{x + w * .25 + lean * .6},{-h * .72} L{x + lean},{-h - 6} L{x + w * 4},{-h} V10 Z", c2) + path(f"M{x - w * 2},{-h * .76} L{x + w * .25 + lean * .6},{-h * .7} L{x + w * 2},{-h * .78} L{x + lean},{-h - 20} Z", c3, more='opacity=".55"') + line(f"M{x - w * .55 + lean * .45},{-h * .66} L{x - w * .62},{-h * .3}", "#fff", 6, 'opacity=".8"'), W)
    v, t, p = ("#c78bff", "#8f55dd", "#efd6ff"), ("#5fe0f0", "#2a9fc8", "#d2fbff"), ("#ff8fc8", "#d2559c", "#ffd9ec")
    s.part("giant3", spike(-140, 32, 190, -56, t) + spike(140, 32, 170, 58, p) + spike(-78, 38, 290, -34, p) + spike(80, 38, 270, 38, t) + spike(0, 66, 380, 4, v) + spike(-112, 20, 84, -22, v) + spike(112, 20, 74, 22, v)
           + s.toon(blob([(-180, 6), (-150, -26), (-80, -20), (0, -32), (84, -20), (152, -28), (184, 6)]), "#6a5f92", path("M-200,-6 C-60,4 60,4 220,-10 V30 H-200 Z", "#4c4272"), W))
    faces(s, "giant3", -26, 28, -150, 11, -122, 13)


def bear(s):
    c, d, m = "#a8744e", "#7d4f38", "#f0d0a4"
    ear = lambda x, y: s.toon(ell(x, y, 26, 26), c, dot(x, y + 4, 14, 14, m), W)
    head = lambda: s.toon(tufts(0, 0, 100, 78, 30, .07, 3, 0), c, path("M-140,20 C-40,60 40,60 140,14 V120 H-140 Z", d, more='opacity=".5"') + dot(0, 26, 46, 34, m), W)
    back = at(-30, -104, s.toon(tufts(0, 0, 168, 104, 40, .06, 4, 0), c, path("M-220,20 C-60,70 60,70 220,10 V200 H-220 Z", d), W))
    snow = s.toon("M-176,-150 C-168,-204 -90,-222 -30,-218 C30,-218 70,-204 84,-170 C60,-168 56,-150 38,-160 C20,-170 6,-146 -14,-158 C-40,-172 -58,-140 -84,-156 C-108,-170 -124,-138 -140,-146 C-156,-154 -164,-140 -176,-150 Z", "#ffffff", path("M-200,-160 C-60,-140 40,-150 120,-180 V-100 H-200 Z", "#cfdcf8"), W)
    s.part("giant4_sleep", back + snow + ear(40, -140) + ear(158, -134) + at(98, -82, head() + shut(-38, -8, 14, 6) + shut(38, -8, 14, 6) + dot(0, 10, 15, 11, INK) + dot(-4, 6, 4, 2.6) + line("M0,20 V28 M-13,30 Q0,38 13,30", INK, 5) + blush(-64, 14, 14, 9) + blush(64, 14, 14, 9)) + s.toon(ell(30, -10, 36, 18), d, "", W) + s.toon(ell(130, -8, 36, 18), d, "", W))
    for q in ("a", "b"):
        up = q == "b"
        arm = lambda k: at(92 * k, -196, s.toon(blob([(-24, -10), (0, -28), (26, -8), (30, 60), (22, 92), (-18, 92), (-28, 50)]), c, path("M-40,64 H40 V120 H-40 Z", d), W), (-148 if up else -24) * k)
        g = s.toon(ell(-52, -18, 48, 24), d, "", W) + at(54, -36 if up else -18, s.toon(ell(0, 0, 48, 24), d, "", W), -22 if up else 0) + arm(1) + arm(-1)
        g += s.toon(blob([(-108, -90), (-92, -200), (0, -236), (92, -200), (108, -90), (60, -20), (-60, -20)]), c, path("M-160,-50 C-40,-10 40,-10 160,-60 V20 H-160 Z", d) + dot(0, -104, 64, 74, m), W)
        g += at(0, -296, ear(-70, -58) + ear(70, -58) + head() + (shut(-40, -8, 15, 7, True) + shut(40, -8, 15, 7, True) if up else eye(-40, -10, 13) + eye(40, -10, 13)) + dot(0, 10, 15, 11, INK) + dot(-4, 6, 4, 3) + wow(0, 32, 18) + blush(-68, 18, 16, 10) + blush(68, 18, 16, 10), 7 if up else 0)
        g += s.toon("M-84,-214 C-40,-190 40,-190 84,-214 L88,-190 C40,-164 -40,-164 -88,-190 Z", "#ff5f6d", "", W * .9) + at(52, -186, s.toon("M-14,-6 L16,-10 L24,54 L-10,58 Z", "#ff5f6d", path("M-30,34 H40 V44 H-30 Z", "#fff"), W * .9))
        s.part(f"giant4_{q}", g)


def train(s):
    red, red2, gold, gray = "#e8553f", "#b2332f", "#ffce54", "#3f4664"
    g = s.toon(box(-150, -62, 300, 34, 8), gray, "", W) + s.toon(box(-20, -150, 156, 92, 26), "#3fa08c", path("M-40,-96 H160 V-40 H-40 Z", "#2a7a70") + path("M22,-160 H34 V-40 H22 Z M84,-160 H96 V-40 H84 Z", gold), W)
    g += s.toon(box(-146, -222, 118, 164, 10), red, path("M-160,-110 H0 V-40 H-160 Z", red2) + path(box(-128, -200, 82, 62, 8), "#3a3560", INK, 5), W) + s.toon(box(-164, -240, 154, 24, 10), gray, "", W)
    g += s.toon("M74,-148 L66,-204 H118 L110,-148 Z", gray, path("M50,-206 H130 V-190 H50 Z", gold), W) + s.toon("M22,-148 C20,-178 56,-178 54,-148 Z", gold, "", W)
    g += s.toon("M136,-40 L186,-22 V-14 H120 V-40 Z", red, line("M150,-60 L146,0 M166,-60 L160,0", red2, 5), W) + s.toon(ell(136, -104, 46, 48), "#ffe9c8", path("M80,-90 C110,-70 160,-70 200,-96 V-20 H80 Z", "#e8c79a"), W)
    s.part("giant5", g)
    s.part("giant5_sleep", shut(120, -110, 11, 5) + shut(154, -110, 11, 5) + line("M130,-88 Q137,-82 144,-88", INK, 4.4) + blush(108, -92, 9, 6) + blush(166, -92, 9, 6))
    s.part("giant5_lit", path(box(-128, -200, 82, 62, 8), "#fff3a8", INK, 5))
    s.part("giant5_awake", eye(120, -112, 9) + eye(154, -112, 9) + wow(137, -90, 12) + blush(106, -92, 9, 6) + blush(168, -92, 9, 6))
    s.part("train_wheel", dot(0, 0, 32, fill=gold, stroke=INK, w=12) + dot(0, 0, 21, fill=red2) + "".join(line(f"M0,0 L{25 * math.cos(a):.0f},{25 * math.sin(a):.0f}", gold, 6) for a in (0, 1.05, 2.09, 3.14, 4.19, 5.24)) + dot(0, 0, 8, fill=gold, stroke=INK, w=4))
    s.part("wagon", s.toon(box(-112, -34, 224, 14, 5), gray, "", W) + s.toon("M-108,-94 H108 L100,-30 H-100 Z", "#4f86e8", path("M-140,-58 H140 V-10 H-140 Z", "#3563bd") + path("M-140,-84 H140 V-74 H-140 Z", gold), W) + s.toon(box(-118, -106, 236, 15, 7), "#c98d57", "", W))


def lighthouse(s):
    red, red2 = "#ff5f5f", "#c93a4c"
    g = s.toon(blob([(-52, -330), (-60, -200), (-78, -20), (0, -8), (78, -20), (60, -200), (52, -330)], .5), "#fff6ec", "".join(path(f"M-100,{y} C-30,{y + 16} 30,{y + 16} 100,{y} V{y + 58} C30,{y + 74} -30,{y + 74} -100,{y + 58} Z", red) for y in (-300, -106)) + path("M22,-360 C40,-200 34,-80 40,20 H140 V-360 Z", "#1d1420", more='opacity=".13"'), W)
    roof = s.toon("M-58,-400 C-40,-446 40,-446 58,-400 Z", red, path("M6,-460 H80 V-380 H6 Z", red2), W)
    bars = line("M-14,-420 V-330 M14,-420 V-330", INK, 5)
    g += s.toon(box(-76, -346, 152, 20, 8), "#3f4c78", "", W) + s.toon(box(-42, -404, 84, 60, 6), "#7f8fc0", bars, W) + roof + s.toon(ell(0, -446, 9, 9), "#ffd23b", "", W * .8)
    g += s.toon("M-20,-8 V-46 C-20,-68 20,-68 20,-46 V-8 Z", "#3f6fc0", dot(9, -28, 3.6, fill="#ffd23b"), 5) + s.toon(blob([(-140, 10), (-110, -20), (-60, -16), (0, -4), (60, -18), (112, -22), (142, 10)]), "#8f98b8", path("M-160,0 C-60,8 60,8 180,-4 V40 H-160 Z", "#6a7298"), W)
    s.part("giant6", g)
    s.part("giant6_sleep", shut(-22, -196, 12, 5.4) + shut(22, -196, 12, 5.4) + line("M-7,-168 Q0,-162 7,-168", INK, 4.6) + blush(-38, -176, 11, 7) + blush(38, -176, 11, 7))
    s.part("giant6_lit", s.toon(box(-42, -404, 84, 60, 6), "#fff6a8", bars, W) + roof)
    s.part("giant6_awake", eye(-22, -198, 10) + eye(22, -198, 10) + wow(0, -170, 13) + blush(-40, -176, 11, 7) + blush(40, -176, 11, 7))


def whale(s):
    c, d, b = "#6f8df2", "#4560c4", "#e8f0ff"
    w = s.toon("M-196,-14 C-200,-90 -110,-138 10,-134 C130,-130 206,-76 206,-6 C206,64 130,104 30,104 C-90,104 -190,66 -196,-14 Z", c, path("M-230,24 C-110,50 60,60 240,-10 V160 H-230 Z", b) + "".join(line(f"M{x},{60 - abs(x - 90) * .05:.0f} C{x - 8},80 {x - 14},96 {x - 24},116", "#b9c8ee", 5) for x in (20, 54, 88, 122, 154)) + path("M-230,-10 C-150,-20 -150,60 -120,130 H-230 Z", d, more='opacity=".35"') + "".join(star(x, y, r, "#fff3a8") for x, y, r in ((-120, -50, 10), (-70, -96, 8), (-20, -66, 11), (40, -108, 8), (-150, 0, 7), (-70, -26, 6))), W)
    s.part("giant7", w + shine(-60, -112, 46, 9, -8))
    s.part("giant7_tail", s.toon("M14,16 C-30,18 -62,2 -76,-26 C-104,-22 -126,-40 -130,-74 C-104,-74 -84,-62 -74,-46 C-70,-74 -50,-90 -24,-92 C-20,-68 -30,-46 -46,-34 C-34,-18 -6,-16 14,-20 Z", c, path("M-140,-20 C-70,-20 -40,6 20,2 V40 H-140 Z", d), W), (6, 0))
    s.part("giant7_fin", s.toon("M-26,-10 C-40,30 -30,70 6,88 C22,70 36,30 30,-6 Z", d, "", W), (0, -8))
    s.part("giant7_sleep", shut(104, -14, 16, 6.4) + shut(170, -18, 13, 6.4) + line("M120,24 Q146,38 174,18", INK, 6) + blush(84, 12, 16, 10))
    s.part("giant7_awake", eye(104, -18, 14) + eye(170, -22, 12) + wow(142, 22, 20) + blush(82, 12, 16, 10) + blush(190, 6, 9, 8))


def clock(s):
    wood, wood2, gold = "#b5563f", "#8a3a38", "#ffce54"
    k = s.toon(box(-94, -30, 188, 34, 10), gold, path("M-120,-12 H120 V20 H-120 Z", "#d99a2f"), W) + s.toon(box(-70, -214, 140, 188, 10), wood, path("M24,-230 H90 V0 H24 Z", wood2) + path(box(-42, -190, 84, 142, 30), "#5a2436", INK, 5), W)
    k += s.toon(blob([(-120, -300), (-100, -390), (0, -430), (100, -390), (120, -300), (96, -214), (-96, -214)], .8), wood, path("M40,-450 C56,-330 40,-260 30,-190 H160 V-450 Z", wood2), W) + s.toon(ell(0, -312, 88, 88), gold, "", W * .9)
    k += s.toon(ell(0, -312, 74, 74), "#fff7de", "".join(dot(62 * math.sin(i * math.pi / 6), -312 - 62 * math.cos(i * math.pi / 6), 6 if i % 3 == 0 else 3, fill=wood) for i in range(12)), 4.4) + s.toon(star_(0, -434, 24, 5, .5, soft=True), "#ffe27a", "", W * .9)
    s.part("giant8", k)
    faces(s, "giant8", -26, 26, -318, 10, -290, 13)
    s.part("pendulum", rope("M0,0 V92", gold, 5, 4) + s.toon(ell(0, 104, 24, 24), "#ffe27a", path("M-40,110 C-10,122 10,122 40,106 V140 H-40 Z", "#e0a93a"), 5) + shine(-8, 95, 6, 4))
    s.part("clock_hand", s.toon("M-5,8 L-4,-44 L-10,-44 L0,-60 L10,-44 L4,-44 L5,8 Z", "#5a2436", "", 2))


def moon(s):
    s.part("giant9", s.toon(ell(0, 0, 150, 150), "#fff6d0", path("M60,-170 C130,-60 90,90 -60,160 H190 V-170 Z", "#ecd9a4") + "".join(dot(x, y, r, r * .86, "#e6cf98") for x, y, r in ((-96, -56, 24), (-56, 104, 20), (92, -84, 18), (104, 40, 26), (-20, -118, 13), (40, 116, 12))), W + 1) + shine(-84, -96, 26, 12, -42, .7))
    faces(s, "giant9", -42, 42, -8, 16, 34, 22)


def sheets():
    s = Sheet("giants", (-300, -480, 600, 640), 0.54)
    for f in (mushroom, frog, treehouse, heart, bear, train, lighthouse, whale, clock, moon):
        f(s)
    return [s]
