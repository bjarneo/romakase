"""Glass deep: Shard Tick, Razor Ray, Glass Giant, Nerve Wisp. Everything here cuts."""
from foe_kit import *

CYAN = ("#8fc4d0", "#3a6478", "#ecfcff")
RED = ("#a83a48", "#4a1020", "#f0a0a0")
ROCK = ("#6a6a80", "#33334a", "#b8bcd0")


def crystal(x, y, h, w, turn, c):
    return at(x, y, path(f"M{-w},0 L{-w * .8},{-h * .62} L{w * .2},{-h} L{w},{-h * .5} L{w * .8},0 Z", c[1], 6) + path(f"M{-w},0 L{-w * .8},{-h * .62} L{w * .2},{-h} L0,{-h * .4} L0,0 Z", c[0]) + path(f"M{-w * .7},{-h * .2} L{-w * .55},{-h * .58} L{-w * .1},{-h * .78} L{-w * .3},{-h * .2} Z", c[2], 0, INK, 'opacity=".8"') + path(f"M{-w},0 L{-w * .8},{-h * .62} L{w * .2},{-h} L{w},{-h * .5} L{w * .8},0 Z", "none", 6), turn)


def mite():
    f = Foe(24, "mite", 0.56, (0, -128), MEAT[0])
    f.image("leg", bone("M0,0 C-10,4 -14,10 -12,18", 6, 5) + path("M-17,14 L-6,14 L-12,30 Z", CYAN[0], 4.5), 0, 0)
    for x, ph in ((-22, 3.1), (6, 5.2), (30, 1.1)):
        f.put("leg", "leg", x, -26, ph, .7, c=0xA8A0A8)
    f.part("left", crystal(-32, -56, 62, 12, -34, CYAN) + crystal(-14, -64, 78, 14, -10, CYAN), -20, -56, "sway", .03, .2)
    f.part("right", crystal(34, -54, 56, 12, 36, RED) + crystal(14, -64, 68, 13, 14, CYAN), 20, -56, "sway", .03, .2)
    f.part("body", flesh("M-50,-46 C-52,-74 -26,-86 2,-86 C32,-86 54,-72 52,-46 C50,-24 28,-16 0,-16 C-28,-16 -48,-24 -50,-46 Z", MEAT, 7.5, gash(-28, -38, 24, 30) + "".join(crystal(x, y, 18, 5, a, CYAN) for x, y, a in ((-38, -54, -50), (-22, -64, -20))), 4, 4, (-40, -76, 50, 50)), 0, -44, "breath", .04)
    for x, ph in ((-34, 0), (-6, 2.1), (22, 4.2)):
        f.put("leg", "leg", x, -22, ph, .7)
    f.part("mouth", maw("M-2,-40 C16,-34 38,-34 52,-42 C54,-16 38,-6 26,-6 C10,-8 -4,-20 -2,-40 Z", teeth(-2, -40, 52, -42, 7, 14, 4, 4, 2.4) + teeth(6, -10, 46, -14, 6, -10, 6, 4, 2.4), 5.5), 24, -36, "mouth", .5, 0, "body")
    f.eye(8, -60, 13, "body", 4, .3, 0xC8F4FF)
    f.eye(37, -59, 12, "body", 4, .3, 0xC8F4FF)


def ray():
    c = ("#56708c", "#24344c", "#a8d0e0")
    f = Foe(25, "manta", 0.72, (10, -112), c[0], view=(-190, -150, 360, 180))
    f.part("tail", "".join(at(-60 - i * 13, -52 + 3 * math.sin(i * 1.3), path("M-7,-4 L0,-10 L7,-4 L5,5 L-5,5 Z", BONE[0], 4), 0, 1.1 - i * .08) for i in range(6)) + path("M-128,-66 L-160,-50 L-128,-36 L-134,-50 Z", CYAN[0], 6), -52, -54, "tail", .25, 4)
    edge = path("M92,-124 L84,-104 L88,-98 L76,-88 L80,-80 L70,-66 L64,-76 L74,-96 Z", CYAN[2], 4)
    f.part("wing2", shape("M20,-74 C30,-104 60,-122 92,-124 C84,-104 82,-84 70,-66 Z", c, 7) + edge, 36, -70, "wing", -.3, 4.5, c=0xB0B8C8)
    d = "M-62,-52 C-50,-84 -8,-94 34,-90 C74,-86 98,-68 100,-54 C96,-36 66,-24 28,-22 C-10,-20 -50,-28 -62,-52 Z"
    f.part("body", flesh(d, c, 7.5, path("M-40,-34 C0,-22 60,-22 98,-46 L98,-10 L-40,-10 Z", "#8a3a44") + gash(-24, -62, 34, -16, 4), 6, 4, (-40, -80, 70, 24)), 10, -50, "breath", .04)
    wd = "M-6,-62 C-30,-54 -62,-30 -84,8 C-50,2 -10,4 34,-24 C44,-44 20,-62 -6,-62 Z"
    glassy = "".join(path(f"M{x},{y} L{x - 12},{y + 18} L{x + 11},{y + 6} Z", CYAN[2] if i % 2 else CYAN[0], 4.5) for i, (x, y) in enumerate(((-78, 0), (-58, 0), (-38, 0), (-18, -2), (2, -8), (20, -16))))
    f.part("wing", glassy + shape(wd, c, 7.5, line("M-10,-50 C-34,-36 -52,-18 -66,0 M10,-46 C-6,-28 -20,-14 -32,-2", c[1], 5)) + drips((-34, 14, 12), (4, 8, 14)), 6, -56, "wing", .35, 4.5, "body")
    f.part("mouth", maw("M48,-46 C64,-42 84,-44 98,-54 C96,-32 76,-24 64,-26 C54,-28 48,-36 48,-46 Z", teeth(48, -46, 98, -54, 8, 11, 4, 4, 2.2) + teeth(54, -30, 90, -36, 6, -8, 7, 4, 2.2), 5), 70, -40, "fix", up="body")
    f.eye(56, -68, 12, "body", 1, .35, 0xC8F4FF)
    f.eye(82, -65, 10, "body", 1, .35, 0xC8F4FF)
    # The mirror in front of it shows a face, and it is not the one of who looks in.
    md = "M96,-104 L124,-84 L130,-40 L112,-4 L98,-22 L94,-60 Z"
    m = path(md, INK, 8) + path(md, "#a8c8d4") + path("M96,-104 L124,-84 L108,-62 L94,-60 Z", "#e8f8ff") + path("M108,-62 L130,-40 L112,-4 L98,-22 Z", "#6a94ac") + oval(107, -58, 3.4, 5, INK) + oval(119, -56, 3.4, 5, INK) + path("M104,-42 C110,-46 118,-46 122,-40 C120,-24 110,-22 106,-30 Z", INK) + cracks("M96,-104 L110,-74 L102,-60 M110,-74 L126,-70", w=2.6) + path(md, "none", 6)
    f.part("mirror", m, 112, -54, "part", 0, 0, "body")


def giant():
    f = Foe(26, "gravel", 1.0, (6, -140), CYAN[0], view=(-150, -190, 310, 230))
    foot = path("M-24,-18 L-34,8 L-22,20 L26,20 L32,4 L20,-20 Z", CYAN[1], 7) + path("M-24,-18 L-34,8 L-12,4 L2,-20 Z", CYAN[0]) + path("M-22,20 L-12,4 L12,8 L26,20 Z", RED[0], 3)
    f.image("foot", foot, 0, -16)
    f.put("foot", "leg", 30, -22, 3.14, .5, c=0xA8A8B8)
    f.put("foot", "leg", -30, -20, 0, .5)
    raw = tube("M0,0 C-10,10 -10,24 -4,38", MEAT, 20, 7) + line("M-4,4 C-10,14 -10,24 -6,34", MEAT[1], 4)
    hand = raw + "".join(crystal(x, y, h, w, a, c) for x, y, h, w, a, c in ((-18, 58, 44, 10, 196, CYAN), (4, 60, 54, 11, 178, CYAN), (22, 54, 42, 10, 158, RED), (24, 40, 34, 9, 90, CYAN))) + path("M-28,40 L-14,26 L12,24 L30,42 L20,66 L-16,68 Z", CYAN[1], 7) + path("M-28,40 L-14,26 L12,24 L-2,46 Z", CYAN[2]) + path("M-2,46 L12,24 L30,42 L20,66 Z", CYAN[0])
    f.part("arm2", at(52, -96, hand, -12), 52, -96, "arm", 3.1, 2.2, c=0xB0B0C0)
    d = "M-56,-44 L-66,-82 L-46,-112 L-8,-124 L38,-122 L62,-94 L58,-52 L44,-30 L-34,-28 Z"
    facets = path("M-56,-44 L-66,-82 L-46,-112 L-26,-78 Z", CYAN[2]) + path("M-46,-112 L-8,-124 L38,-122 L12,-96 L-26,-78 Z", CYAN[0]) + path("M62,-94 L58,-52 L44,-30 L30,-60 Z", CYAN[1]) + cracks("M-26,-78 L-56,-44 M12,-96 L30,-60 L44,-30 M-26,-78 L-34,-28", w=3.5)
    f.part("body", shape(d, ROCK, 8, facets) + ribs(0, -62, 34, 54, 4) + "".join(crystal(x, y, h, 9, a, c) for x, y, h, a, c in ((-40, -108, 44, -28, CYAN), (-18, -118, 34, -8, RED), (4, -60, 30, 40, CYAN))) + drips((-10, -34, 16), (12, -34, 22)), 0, -36, "breath", .025)
    f.part("jaw", shape("M0,-92 C18,-84 44,-84 60,-94 C62,-74 46,-64 30,-64 C14,-64 0,-74 0,-92 Z", MEAT, 6.5) + teeth(6, -82, 56, -84, 8, -16, 4, 5, 2.8), 14, -90, "jaw", .2, 6, "body")
    f.part("head", flesh("M-10,-108 L-6,-134 L12,-148 L44,-146 L66,-130 L68,-104 C62,-88 40,-86 24,-86 C4,-86 -8,-92 -10,-108 Z", MEAT, 7.5, path("M-6,-134 L12,-148 L44,-146 L30,-128 L8,-120 L-10,-108 Z", CYAN[0], 4) + path("M12,-148 L30,-128 L8,-120 Z", CYAN[2], 3), 5, 2, (30, -120, 30, 20)) + teeth(4, -90, 62, -92, 8, 13, 3, 2, 2.8) + crystal(56, -130, 32, 8, 34, CYAN) + crystal(4, -140, 28, 7, -30, RED), 28, -92, "head", .25, 2.5, "body")
    f.eye(16, -112, 11, "head", 4, .3, 0xE0FCFF)
    f.eye(46, -113, 10.5, "head", 4, .3, 0xE0FCFF)
    f.part("arm", at(-52, -100, hand, 8, 1.05), -52, -100, "arm", 0, 2.3)
    # The heap that it is after it falls apart. Two eyes still look out of it.
    heap = "".join(crystal(x, y, h, w, a, c) for x, y, h, w, a, c in ((-54, -4, 50, 12, -58, CYAN), (-34, -8, 58, 13, -28, RED), (52, -4, 48, 12, 60, CYAN), (36, -8, 56, 13, 30, CYAN), (0, -14, 62, 14, 4, CYAN), (-18, -6, 40, 11, -12, RED), (20, -6, 40, 11, 16, CYAN)))
    f.part("pile", heap + shape("M-50,4 C-48,-20 -26,-34 4,-34 C34,-34 52,-18 52,4 C30,14 -30,14 -50,4 Z", MEAT, 6.5, gash(-26, -10, 28, 10)) + bone("M-60,2 L-28,8", 7, 5) + claw_hand(48, 0, .8, 10, MEAT), 0, 0, "pile", .02, 1.5)
    f.eye(-6, -18, 9, "pile", 4, .2, 0xE0FCFF)
    f.eye(16, -18, 9, "pile", 4, .2, 0xE0FCFF)


def wisp():
    # A head that hangs in the air with all its nerves.
    pale = ("#d0b0a0", "#7a4a50", "#f8e8d8")
    f = Foe(27, "wisp", 0.48, (2, -132), pale[0])
    f.glow(0, -66, 100, 0x9FE8FF, .4)
    nerve = ""
    for i in range(9):
        a = i * 6.283 / 9 + .3
        x0, y0 = math.sin(a) * 34, -64 - math.cos(a) * 34
        x1, y1 = math.sin(a + .16) * 58, -64 - math.cos(a + .16) * 58
        x2, y2 = math.sin(a - .1) * 82, -64 - math.cos(a - .1) * 82
        q = f"M{x0:.1f},{y0:.1f} L{x1:.1f},{y1:.1f} L{x2:.1f},{y2:.1f}"
        nerve += line(q, INK, 9) + line(q, "#c8465a", 4) + oval(x2, y2, 4.5, 4.5, "#d8f8ff", 3)
    f.part("rays", nerve, 0, -64, "spin", .8, .1)
    f.part("body", flesh("M-42,-66 C-46,-96 -22,-110 2,-110 C30,-110 48,-94 44,-64 C42,-40 26,-22 4,-20 C-20,-22 -38,-42 -42,-66 Z", pale, 7.5, line("M-34,-84 L-22,-78 L-26,-66 M34,-96 L22,-88 L26,-80 M-8,-108 L-4,-94", "#4aa0c8", 3.4), 4, 3, (-32, -90, 60, 40)), 0, -64, "breath", .07)
    f.part("mouth", maw("M-16,-54 C0,-60 20,-60 34,-54 C38,-30 24,-18 10,-18 C-6,-18 -18,-32 -16,-54 Z", teeth(-16, -54, 34, -54, 7, 11, 3, 0, 2.4) + teeth(-8, -24, 28, -24, 5, -9, 6, 4, 2.4), 5.5), 10, -50, "mouth", .45, 0, "body")
    f.eye(-9, -76, 12, "body", 4, 0, 0xD8FCFF)
    f.eye(24, -76, 11, "body", 4, 0, 0xD8FCFF)
    f.part("hand", claw_hand(60, -58, .8, 0, pale) + line("M48,-58 L34,-52 L38,-46", INK, 8) + line("M48,-58 L34,-52 L38,-46", "#c8465a", 3.4), 60, -58, "float", 7, 4)
    f.part("hand2", claw_hand(-58, -56, .8, 0, pale, flip=-1) + line("M-46,-56 L-32,-50 L-36,-44", INK, 8) + line("M-46,-56 L-32,-50 L-36,-44", "#c8465a", 3.4), -58, -56, "float", 7, 4.6)
    q = "M-10,-104 L-16,-122 L-8,-136 M4,-106 L6,-124 L0,-142 M16,-104 L22,-118 L16,-132"
    f.part("tuft", line(q, INK, 9) + line(q, "#c8465a", 4), 2, -104, "sway", .12, .6, "body")


def draw():
    mite()
    ray()
    giant()
    wisp()
