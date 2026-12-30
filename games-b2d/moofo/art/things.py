"""The things that a beam can lift, and the small parts of effects."""
import math

from pen import INK, Sheet, at, blob, box, curls, dot, ell, line, path, poly, rope, shine, star_, tufts


def farm(s):
    swirl = "M0,0 C6,-8 18,-2 14,10 C8,24 -16,20 -19,2 C-21,-20 4,-32 22,-19"
    s.part("hay", s.toon(tufts(0, 0, 38, 38, 26, .07, 5), "#ffce5a", line(swirl, "#d9962e", 4.6) + line("M-30,-14 l-5,3 M-22,-27 l-3,5 M30,14 l5,-3 M10,31 l2,-5 M-16,29 l-2,-5 M32,-6 l5,1", "#d9962e", 4)))
    # The tractor: its middle is the middle of its box, 156 by 108.
    pipe = rope("M34,-22 V-50", "#8a90b0", 7) + s.toon(box(27, -58, 14, 9, 4), "#8a90b0", "", 4)
    seat = s.toon("M-50,-50 L6,-50 L14,-6 L-54,-6 Z", "#ffe9a0", path("M-60,-28 L20,-28 L20,0 L-60,0 Z", "#ffcf5a"), 5) + s.toon(box(-58, -60, 74, 12, 5), "#e0453a", "", 5)
    body = s.toon("M-66,-10 L12,-10 L14,-20 C40,-24 66,-22 70,-12 C74,2 73,18 70,28 L-60,28 C-70,20 -72,0 -66,-10 Z", "#f0503c", path("M20,-2 H80 V6 H20 Z M20,10 H80 V16 H20 Z", "#b8302c") + shine(40, -14, 18, 3, 0, .6), 5)
    s.part("tractor", pipe + seat + body + dot(72, 0, 6, 7, "#ffe98a", INK, 4))
    for name, r, hub in (("wheel_big", 37, 17), ("wheel_small", 23, 10)):
        lugs = "".join(path(f"M{-5},{-r - 3} h10 v8 h-10 Z", "#1d1420", more=f'transform="rotate({k * 30})"') for k in range(12))
        s.part(name, lugs + s.toon(ell(0, 0, r - 2), "#4a4460", "", 4) + s.toon(ell(0, 0, hub), "#ffd34a", dot(0, 0, hub * .4, fill="#c9861e") + line(f"M{-hub},0 H{hub} M0,{-hub} V{hub}", "#c9861e", 3), 3.6))
    # The scarecrow, 44 by 116.
    pole = rope("M0,-20 V56", "#a8703c", 7) + rope("M-40,-12 H40", "#a8703c", 6)
    straw = "".join(line(d, "#ffce5a", 4) for d in ("M-40,-12 l-11,-7 M-40,-12 l-13,0 M-40,-12 l-11,7", "M40,-12 l11,-7 M40,-12 l13,0 M40,-12 l11,7"))
    coat = s.toon("M-34,-20 L34,-20 L34,-4 L17,-3 L20,30 L8,24 L0,32 L-9,24 L-20,30 L-17,-3 L-34,-4 Z", "#5aa86a", path("M-14,2 h12 v12 h-12 Z", "#ffd34a") + line("M-16,6 h16 M-8,0 v16", "#e0453a", 2.6) + line("M10,-20 V30", "#3d7a4c", 3), 4.4)
    head = s.toon("M-17,-38 C-18,-50 -8,-54 0,-54 C10,-54 18,-50 17,-38 C16,-26 8,-22 0,-22 C-8,-22 -16,-26 -17,-38 Z", "#ffe0a0", dot(-7, -40, 3.2, 3.8, INK) + dot(7, -40, 3.2, 3.8, INK) + line("M-8,-30 C-4,-26 4,-26 8,-30 M-5,-31 v5 M0,-30 v5 M5,-31 v5", INK, 2.4) + path("M-3,-36 L3,-36 L0,-31 Z", "#ff7a3c"), 4.4)
    hat = s.toon("M-28,-50 C-14,-57 14,-57 28,-50 C20,-45 -20,-45 -28,-50 Z", "#7a4a8c", "", 4.2) + s.toon("M-14,-51 L-8,-72 C-2,-76 6,-74 9,-70 L14,-51 C6,-49 -6,-49 -14,-51 Z", "#7a4a8c", path("M-20,-58 H20 V-52 H-20 Z", "#ffd34a"), 4.2)
    s.part("scarecrow", straw + pole + coat + head + hat)
    # The outdoor toilet, 74 by 126. The door is a part of its own.
    roof = s.toon("M-46,-46 L-36,-62 L36,-62 L46,-46 Z", "#7a4a3a", "", 5)
    s.part("toilet", s.toon(box(-36, -50, 72, 112, 3), "#c98a52", line("M-14,-60 V70 M-36,-20 H36", "#96602f", 3) + path("M-26,-40 H26 V62 H-26 Z", "#2a1838") + path("M-26,34 H26 V62 H-26 Z", "#8a5a34") + dot(0, 34, 18, 5, "#4a2a30"), 5) + roof)
    heart = "M0,8 C-13,0 -12,-10 -5,-10 C-2,-10 0,-8 0,-6 C0,-8 2,-10 5,-10 C12,-10 13,0 0,8 Z"
    s.part("toilet_door", s.toon(box(0, -51, 54, 102, 3), "#e0a566", line("M18,-60 V60 M36,-60 V60", "#b3773c", 3) + path("M-4,-34 H60 V-27 H-4 Z M-4,28 H60 V35 H-4 Z", "#b3773c") + at(27, -6, path(heart, "#2a1838")), 4) + dot(46, 6, 3.4, fill="#ffd34a", stroke=INK, w=3), (0, 0))
    # Somebody sits in there: a raccoon with a newspaper.
    mask = path("M-24,-20 C-10,-30 10,-30 24,-20 C20,-6 8,-8 0,-14 C-8,-8 -20,-6 -24,-20 Z", "#3a3048")
    ears = "".join(s.toon(ell(x, -34, 8, 9), "#8a84a4", dot(x, -33, 4, 5, "#3a3048"), 4) for x in (-16, 16))
    face = s.toon("M-24,-16 C-24,-32 -12,-38 0,-38 C12,-38 24,-32 24,-16 C24,-2 12,4 0,4 C-12,4 -24,-2 -24,-16 Z", "#b0a8c8", mask + path("M-10,8 C-10,-8 10,-8 10,8 Z", "#f0ecfa"), 4) + dot(0, -7, 4, 3, INK)
    paper = s.toon("M-24,4 L-2,8 L22,4 L22,34 L-2,38 L-24,34 Z", "#f4f0e4", line("M-2,8 V38 M-19,12 l12,2 M-19,18 l12,2 M-19,24 l12,2 M4,14 l13,-2 M4,20 l13,-2 M4,26 l13,-2", "#a89cb0", 2.4), 4)
    s.part("raccoon", ears + face + paper, (0, 0))
    s.part("can", s.toon("M-13,-26 L13,-26 L11,-14 C20,-8 20,-2 20,4 L19,26 L-19,26 L-20,4 C-20,-2 -20,-8 -11,-14 Z", "#b8c4e0", path("M-30,2 H30 V8 H-30 Z", "#7f8cb8") + shine(-11, 14, 3, 9, 0, .7)) + s.toon(box(-15, -31, 30, 8, 4), "#8f9cc8", "", 4))
    ribs = "".join(line(d, "#c9560f", 4) for d in ("M-14,-24 C-24,-8 -24,12 -14,25", "M14,-24 C24,-8 24,12 14,25", "M0,-22 V26"))
    s.part("pumpkin", rope("M0,-22 C0,-30 4,-34 10,-36", "#5c9a3c", 7) + s.toon("M-32,2 C-34,-14 -22,-24 -12,-22 C-6,-26 6,-26 12,-22 C22,-24 34,-14 32,2 C32,18 22,26 12,24 C6,27 -6,27 -12,24 C-22,26 -32,18 -32,2 Z", "#ff8f2b", ribs))
    # The bottle with moon milk that makes the mother ship strong.
    s.part("bottle", s.toon("M-9,-33 L9,-33 L9,-18 C20,-12 20,-4 20,2 L20,26 C20,33 -20,33 -20,26 L-20,2 C-20,-4 -20,-12 -9,-18 Z", "#e8fff0", path("M-30,-4 C-10,-10 10,2 30,-4 V40 H-30 Z", "#9cff9a") + shine(-11, 8, 3.4, 13, 0, .95), 4.4) + s.toon(box(-12, -40, 24, 10, 4), "#ff6a7c", "", 4) + at(1, 12, path("M7,-11 A12,12 0 1 0 7,11 A9.5,9.5 0 1 1 7,-11 Z", "#fff", INK, 2.6)))


def snow(s):
    ball = lambda x, y, r: s.toon(ell(x, y, r), "#f2f8ff", "", 4.6, sx=-5, sy=-8, dark="#4a62b8")
    scarf = s.toon("M-20,-24 C-10,-18 10,-18 20,-24 L22,-15 C10,-8 -10,-8 -22,-15 Z", "#ff5a6e", "", 4) + s.toon("M10,-17 L24,6 L12,10 L2,-12 Z", "#ff5a6e", line("M8,4 L22,-2", "#fff", 4), 4)
    face = dot(-6, -40, 3.2, 3.8, INK) + dot(9, -40, 3.2, 3.8, INK) + "".join(dot(x, y, 1.8, 1.8, INK) for x, y in ((-7, -30), (-2, -28), (4, -28), (9, -30))) + s.toon("M2,-38 L26,-33 L3,-31 Z", "#ff8f2b", "", 3.2)
    hat = s.toon(box(-24, -57, 48, 8, 4), "#4a3a7c", "", 4) + s.toon("M-15,-55 L-16,-76 C-8,-80 8,-80 16,-76 L15,-55 Z", "#4a3a7c", path("M-20,-64 H20 V-57 H-20 Z", "#ffd34a"), 4)
    arms = line("M-24,-6 L-46,-22 M-38,-16 L-46,-10 M24,-6 L46,-20 M39,-16 L48,-10", INK, 10) + line("M-24,-6 L-46,-22 M-38,-16 L-46,-10 M24,-6 L46,-20 M39,-16 L48,-10", "#8a5a3c", 4)
    s.part("snowman", arms + ball(0, 22, 31) + "".join(dot(0, y, 3, 3, INK) for y in (6, 18, 30)) + ball(0, -37, 20) + scarf + face + hat)
    s.part("sledge", line("M-46,16 H34 C52,16 56,2 48,-6", INK, 13) + line("M-46,16 H34 C52,16 56,2 48,-6", "#ff5a6e", 5) + rope("M-30,12 V-4 M10,12 V-4", "#a8703c", 5) + s.toon(box(-50, -14, 92, 12, 5), "#ffcf8a", line("M-60,-8 H60", "#d99a4e", 3), 4.4))


def city(s):
    legs = rope("M-40,6 V25 M40,6 V25", "#3a3f6a", 7)
    s.part("bench", legs + "".join(s.toon(box(-59, y, 118, 9, 4), "#d98a4a", "", 4) for y in (-24, -11, 3)) + rope("M-46,-22 V8 M46,-22 V8", "#3a3f6a", 4, 3))
    awning = "".join(path(f"M{-66 + 22 * i},-46 L{-55 + 18.5 * i},-64 L{-36 + 18.5 * i},-64 L{-44 + 22 * i},-46 Z", "#ff7ab8" if i % 2 == 0 else "#fff") for i in range(6))
    posts = rope("M-44,-46 V0 M44,-46 V0", "#b8c4e0", 5)
    cone = at(0, -6, s.toon("M-9,0 L9,0 L0,20 Z", "#e8a350", line("M-8,2 L4,14 M8,2 L-4,14", "#b8762c", 2), 3.4) + s.toon(curls(0, -5, 10, 8, 7, .28), "#ffb0d8", "", 3.4))
    cart = s.toon("M-56,-6 L56,-6 L50,34 L-50,34 Z", "#7ae0ff", path("M-70,-6 H70 V4 H-70 Z", "#fff"), 5)
    scoops = "".join(s.toon(ell(x, -10, 13, 11), c, "", 4) for x, c in ((-30, "#ff9cc4"), (0, "#fff0c0"), (30, "#9a6a4a")))
    s.part("icecart", posts + scoops + cart + cone.replace('translate(0 -6)', 'translate(0 14)') + s.toon("M-68,-42 L-52,-66 L52,-66 L68,-42 C60,-34 52,-40 45,-42 C38,-34 30,-36 22,-42 C14,-34 8,-36 0,-42 C-8,-34 -14,-36 -22,-42 C-30,-34 -38,-36 -45,-42 C-52,-36 -60,-34 -68,-42 Z", "#fff", awning, 5))
    s.part("cart_wheel", s.toon(ell(0, 0, 16), "#4a4460", "", 4) + s.toon(ell(0, 0, 7), "#ffd34a", "", 3.4))
    glass = path("M-48,-34 L-6,-34 L-6,-8 L-62,-8 Z M2,-34 L30,-34 L48,-8 L2,-8 Z", "#bfe8ff") + line("M-36,-34 L-50,-8 M20,-34 L34,-8", "#fff", 5)
    s.part("taxi", s.toon(box(-22, -50, 34, 12, 4), "#fff6b0", path("M-16,-46 h22 v4 h-22 Z", INK), 4) + s.toon("M-88,14 C-90,-6 -80,-10 -64,-12 L-50,-34 C-46,-40 -40,-40 -30,-40 L22,-40 C32,-40 36,-36 42,-28 L54,-11 C78,-9 89,-4 88,14 C88,24 84,26 78,26 L-78,26 C-86,26 -88,22 -88,14 Z", "#ffc62e", path("M-90,2 " + " ".join(f"h9 v9 h-9 Z M{-90 + 18 * (i + 1)},2" for i in range(10)) + " h9 v9 h-9 Z", INK) + glass, 5) + dot(84, 6, 5, 7, "#fffbd0", INK, 3.6) + dot(-85, 6, 4, 6, "#ff5a5a", INK, 3.6))


def bits(s):
    s.part("b_dust", dot(0, 0, 15, 13, "#fff", more='opacity=".95"') + dot(-9, 5, 8, 7, "#fff") + dot(9, 4, 9, 8, "#fff"))
    s.part("b_star", s.toon(star_(0, 0, 14, 5, .5), "#ffe14a", "", 3.6, shade=.18))
    s.part("b_feather", s.toon("M-12,6 C-8,-8 6,-12 14,-8 C10,4 0,10 -12,6 Z", "#fff", line("M-14,8 C-4,2 4,-3 11,-7", "#d8c8a8", 2), 2.8, shade=0))
    s.part("b_note", line("M-6,10 V-12 C2,-10 8,-8 9,0", INK, 9) + dot(-10, 10, 8.5, 7, INK) + line("M-6,10 V-12 C2,-10 8,-8 9,0", "#fff", 3.6) + dot(-10, 10, 5.4, 4.2))
    s.part("b_heart", s.toon("M0,12 C-18,0 -16,-14 -7,-14 C-3,-14 0,-11 0,-8 C0,-11 3,-14 7,-14 C16,-14 18,0 0,12 Z", "#ff5a7c", "", 3.4))
    s.part("b_ring", line("M-40,0 a40,40 0 1 0 80,0 a40,40 0 1 0 -80,0", "#fff", 6))
    s.part("b_dot", dot(0, 0, 9, fill=s.ball([("#ffffff", 1), ("#ffffff", .55), ("#ffffff", 0)])))
    s.part("b_straw", line("M-10,4 L10,-4", INK, 7) + line("M-10,4 L10,-4", "#ffd96a", 3.4))
    s.part("b_flake", dot(0, 0, 6))
    s.part("b_what", line("M-6,-9 C-5,-17 8,-17 7,-8 C6,-2 0,-3 0,4", INK, 11) + dot(0, 13, 5.6, 5.6, INK) + line("M-6,-9 C-5,-17 8,-17 7,-8 C6,-2 0,-3 0,4", "#fff", 5) + dot(0, 13, 2.8))
    s.part("b_paper", path("M-6,-4 L6,-6 L6,4 L-6,6 Z", "#fff"))
    s.part("b_bang", line("M0,-18 V2", INK, 14) + dot(0, 13, 7, 7, INK) + line("M0,-18 V2", "#ffe14a", 7) + dot(0, 13, 3.6, 3.6, "#ffe14a"))
    s.part("b_sweat", s.toon("M0,-12 C8,-2 8,8 0,8 C-8,8 -8,-2 0,-12 Z", "#8fe0ff", "", 2.8, shade=0))
    s.part("b_zed", line("M-7,-8 H7 L-7,8 H7", INK, 10) + line("M-7,-8 H7 L-7,8 H7", "#fff", 4))
    s.part("star_on", s.toon(star_(0, 2, 30, 5, .52, soft=False), "#ffd34a", path("M-30,-30 L6,-30 L-14,30 L-40,30 Z", "#fff", more='opacity=".25"'), 5, shade=.22))
    s.part("star_off", path(star_(0, 2, 30, 5, .52), "#3a3470", INK, 9, 'opacity=".9"') + path(star_(0, 2, 30, 5, .52), "#3a3470"))
    s.part("check", line("M-12,0 L-3,10 L14,-11", INK, 13) + line("M-12,0 L-3,10 L14,-11", "#9cff6a", 6.4))
    s.part("arrow", s.toon("M-16,-15 L18,0 L-16,15 L-8,0 Z", "#fff", "", 4, shade=.15))
    s.part("lock", line("M-9,-4 V-13 C-9,-24 9,-24 9,-13 V-4", INK, 12) + line("M-9,-4 V-13 C-9,-24 9,-24 9,-13 V-4", "#c8ccec", 5) + s.toon(box(-16, -6, 32, 26, 6), "#ffd34a", dot(0, 5, 4, fill=INK) + path("M-2,5 h4 v9 h-4 Z", INK), 4))


def sheets():
    a = Sheet("things", (-120, -100, 240, 200))
    farm(a)
    snow(a)
    city(a)
    bits(a)
    return [a]
