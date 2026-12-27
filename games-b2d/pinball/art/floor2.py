"""The floor of Deep Sea Witch: the ground of the sea, with corals and a ship that sank."""
import math
import random

from kit import *

CABINET = "#04101f"


def coral(x, y, s, c, light, turn=0, flip=False):
    d = "M-8,60 C-10,30 -40,34 -44,4 C-46,-8 -32,-10 -30,2 C-28,14 -14,16 -10,10 C-14,-10 -28,-16 -26,-38 C-24,-50 -12,-48 -12,-36 C-12,-26 -2,-22 0,-30 C2,-44 -4,-52 2,-64 C8,-72 18,-64 14,-52 C10,-36 16,-28 20,-36 C24,-48 40,-46 36,-32 C32,-16 14,-10 12,8 C18,14 28,8 30,-4 C34,-14 46,-8 42,4 C38,28 12,32 10,60 Z"
    dots = "".join(dot(px, py, 2.6, light) for px, py in ((-36, 4), (-20, -36), (6, -56), (28, -34), (36, 0), (0, 0), (2, 28), (-2, 46), (-18, 18)))
    return at(x, y, shape(d, c, 6) + dots, s, turn, flip)


def weed(x, y, h, c, lean=14):
    d = f"M{x},{y} C{x - lean},{y - h * .3} {x + lean},{y - h * .6} {x},{y - h}"
    leaves = "".join(shape(f"M{x},{y - h * k} q{18 * s},-4 {24 * s},-20 q{-20 * s},0 {-24 * s},20 Z", c, 3.5) for k, s in ((.2, 1), (.32, -1), (.46, 1), (.6, -1), (.74, 1), (.86, -1)))
    return leaves + strokes(d, (INK, 9), (c, 5))


def fish(x, y, s, c, stripe, flip=False, turn=0):
    return at(x, y, shape("M20,0 L40,-16 C36,-4 36,4 40,16 Z", stripe, 4) + shape("M-30,0 C-20,-22 12,-22 24,0 C12,22 -20,22 -30,0 Z", c, 5)
              + flat("M-4,-15 C4,-15 8,-12 12,-10 C16,-4 16,4 12,10 C8,12 4,15 -4,15 C2,4 2,-4 -4,-15 Z", stripe) + dot(-15, -4, 5, "#fff", 3) + dot(-16, -4, 2, INK)
              + line("M-12,-12 C-6,-15 0,-16 4,-15", "#fff", 3, 'opacity=".7"'), s, turn, flip)


def shell(x, y, s, c, light, turn=0):
    ribs = "".join(line(f"M0,20 L{22 * math.sin(math.radians(a)):.1f},{20 - 40 * math.cos(math.radians(a)):.1f}", INK, 2.5, 'opacity=".6"') for a in (-50, -26, 0, 26, 50))
    return at(x, y, shape("M-9,20 C-40,4 -30,-26 0,-26 C30,-26 40,4 9,20 L12,28 H-12 Z", c, 5) + ribs + line("M-22,-6 C-20,-16 -10,-20 -4,-20", light, 4), s, turn)


def ship(x, y, s, turn):
    b = shape("M-120,0 C-100,60 60,70 130,20 L140,-30 C90,-10 -60,-4 -120,0 Z", "#6b4a3c", 7)
    b += "".join(line(d, "#4a3029", 4) for d in ("M-100,18 C-40,34 60,34 134,0", "M-84,38 C-30,52 50,50 112,30"))
    b += line("M-30,0 L-46,-130", INK, 14) + line("M-30,0 L-46,-130", "#8a614c", 7) + line("M50,-10 L46,-84", INK, 14) + line("M50,-10 L46,-84", "#8a614c", 7)
    b += shape("M-42,-116 C-10,-120 20,-104 26,-84 C12,-88 6,-78 -2,-60 C-14,-66 -26,-62 -36,-54 Z", "#cfe0d8", 5)
    b += shape("M-20,24 l20,-6 l8,16 l-18,10 Z", "#0b1b2c", 4)
    return at(x, y, f'<g opacity=".75">{b}</g>', s, turn)


def floor(t):
    dice = random.Random(8)
    defs = f'''<clipPath id="pf"><path d="{PLAYFIELD}"/></clipPath>
<linearGradient id="sea" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#1fb0bf"/><stop offset=".32" stop-color="#1276a8"/><stop offset=".66" stop-color="#123f86"/><stop offset="1" stop-color="#0c1c4e"/></linearGradient>
<radialGradient id="edge" gradientUnits="userSpaceOnUse" cx="260" cy="430" r="580"><stop offset=".45" stop-color="#020616" stop-opacity="0"/><stop offset="1" stop-color="#020616" stop-opacity=".72"/></radialGradient>
<radialGradient id="pool"><stop offset="0" stop-color="#020a20"/><stop offset=".5" stop-color="#0a2f6e"/><stop offset="1" stop-color="#19c3d6" stop-opacity="0"/></radialGradient>
<linearGradient id="lane" x1="0" x2="1"><stop offset="0" stop-color="#1b3f73"/><stop offset="1" stop-color="#0b1c3e"/></linearGradient>'''
    b = ['<rect width="560" height="960" fill="url(#sea)"/>']
    # Light from above, and the net of light that water makes.
    for x, w in ((60, 50), (170, 34), (270, 70), (410, 40)):
        b.append(flat(f"M{x},0 L{x + w},0 L{x + w * 2.4 - 60},700 L{x - w - 60},700 Z", "#b8fff4", 'opacity=".10"'))
    for i in range(46):
        x, y = dice.uniform(20, 500), dice.uniform(30, 640)
        w = dice.uniform(18, 44)
        b.append(line(f"M{x:.0f},{y:.0f} q{w * .3:.0f},-{w * .3:.0f} {w * .6:.0f},0 t{w * .6:.0f},0", "#c8fff6", 3, f'opacity="{dice.uniform(.08, .28):.2f}"'))
    b.append(ship(150, 610, 1.05, -10))
    # Sand in waves.
    b.append(shape("M0,716 C90,676 170,712 260,700 C350,688 430,720 520,690 V960 H0 Z", "#d9b37c", 6))
    b.append(flat("M0,744 C110,712 180,752 280,734 C360,722 440,748 520,726 V960 H0 Z", "#c0925f") + flat("M0,812 C120,786 200,820 290,806 C380,792 440,816 520,800 V960 H0 Z", "#9a6c4c"))
    for i in range(40):
        b.append(dot(dice.uniform(20, 500), dice.uniform(725, 940), dice.choice([1.6, 2.2, 3]), "#ffe6b0", extra='opacity=".6"'))
    b.append(weed(60, 730, 150, "#2fb56a") + weed(470, 730, 180, "#2fb56a", -14) + weed(446, 740, 110, "#7bd14a") + weed(204, 712, 76, "#7bd14a"))
    b.append(coral(112, 712, 1.0, "#ff6f91", "#ffd0dc") + coral(420, 716, 1.12, "#ff9a4a", "#ffe0b0", 0, True) + coral(360, 744, .6, "#c56bff", "#efd0ff"))
    b.append(shell(150, 780, .7, "#ffd0b0", "#fff", -14) + shell(372, 790, .6, "#ffb0d0", "#fff", 18))
    b.append('<rect width="560" height="960" fill="url(#edge)"/>')
    b.append(fish(100, 470, .8, "#ffb52e", "#ff6f3c", True) + fish(330, 470, .62, "#ff7db0", "#fff0f6", False, 8) + fish(388, 498, .5, "#ff7db0", "#fff0f6", False, -6) + fish(420, 170, .7, "#7dff9a", "#22a06a", True))
    # The whirlpool, and the hole of the octopus.
    b.append('<circle cx="392" cy="372" r="76" fill="url(#pool)"/><ellipse cx="254" cy="224" rx="76" ry="70" fill="#020a20" opacity=".45"/>')
    # The wheel of missions: a ship's wheel around a pearl.
    b.append('<circle cx="265" cy="602" r="108" fill="#000" opacity=".35"/>')
    for i in range(8):
        a = math.radians(i * 45 + 22.5)
        p = [(260 + r * math.cos(a), 592 + r * math.sin(a)) for r in (90, 128)]
        b.append(line(P(p), INK, 20) + line(P(p), "#b8743a", 11) + dot(*p[1], 8, "#e0a05a", 4))
    b.append(dot(260, 592, 105, "#8a5228", 6) + dot(260, 592, 98, "#c98846") + dot(260, 592, 90, "#0c2c62", 5))
    for i in range(24):
        a = math.radians(i * 15)
        b.append(dot(260 + 97 * math.cos(a), 592 + 97 * math.sin(a), 2.600, "#ffe0a0"))
    b.append(shell(260, 602, 1.35, "#ff9ac0", "#fff") + dot(260, 604, 17, "#fff6ff", 4) + dot(254, 598, 6, "#ffffff") + '<path d="M273,596 A17,17 0 0 1 256,620 A22,22 0 0 0 273,596 Z" fill="#c9b8ec"/>')
    for x, y, c, r in ((143, 494, "#ff7db0", 17), (66, 492, "#ffd23b", 17), (392, 456, "#58d6ff", 17), (483, 492, "#7dffb0", 12), (250, 444, "#c56bff", 17)):
        b.append(lamp("arrow", x, y, r, c))
    for x in (174, 218, 262):
        b.append(lamp("round", x, 78, 13, "#7dffe8"))
    for k, (x, y) in enumerate(((190, 592), (260, 522), (330, 592), (260, 662))):
        b.append(lamp("round", x, y, 21, ["#ff7db0", "#ffd23b", "#58d6ff", "#c56bff"][k]))
    b.append(lamp("round", 260, 792, 24, "#ff5a5f"))
    for x in (78, 442):
        b.append(lamp("round", x, 716, 11, "#7dffe8"))
    for x in (37, 483):
        b.append(lamp("round", x, 722, 11, "#ff5a5f"))
    for i in range(3):
        b.append(lamp("round", 66, 549 + i * 39, 9, "#ffb52e"))
    for i in range(4):
        b.append(lamp("round", 455, 543 + i * 32, 9, "#ff7db0"))
    b.append('<rect x="504" y="222" width="44" height="740" fill="url(#lane)"/>')
    for i in range(12):
        b.append(line(f"M516,{880 - i * 50} L524,{868 - i * 50} L532,{880 - i * 50}", "#7dffe8", 4, f'opacity="{.65 - i * .045:.2f}"'))
    b.append(shape("M20,404 H112 V436 H20 Z", "#061226", 4))
    b.append(island([(16, 314), (170, 396), (170, 452), (164, 400), (16, 326)], "#a34a5e", "#ff8a8a", "#ffd6c8"))
    b.append(coral(60, 322, .55, "#c56bff", "#efd0ff", -8) + coral(100, 344, .42, "#ff9a4a", "#ffe0b0", 6))
    for m in (lambda x: x, lambda x: 520 - x):
        b.append(flat(P([(m(8), 498), (m(16), 498), (m(36), 526), (m(36), 654), (m(16), 690), (m(8), 690)], True), "#a34a5e"))
    b.append(walls(t, ("#b8743a", "#ffd28a", "#fffbe0"), ("#a8285e", "#ff6fa8", "#ffe0ee"), ("#1b7f9a", "#4fe0e6", "#ffffff")))
    return defs, "".join(b)
