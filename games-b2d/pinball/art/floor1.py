"""The floor of Mad Doctor: tiles, cables and spilled slime."""
import math
import random

from kit import *

CABINET = "#08110f"


def cable(d, base, light, w=9):
    return f'<g transform="translate(3,6)" opacity=".4">{line(d, "#000", w + 4)}</g>' + strokes(d, (INK, w + 5), (base, w)) + f'<g transform="translate(-1,-2)">{line(d, light, 2.2)}</g>'


def puddle(x, y, s, turn=0):
    d = "M-60,4 C-70,-22 -40,-34 -20,-26 C-8,-44 26,-40 30,-22 C54,-30 74,-8 58,8 C66,26 34,36 16,24 C0,40 -30,34 -30,20 C-44,26 -60,20 -60,4 Z"
    return at(x, y, shape(d, "#7ce02a", 6) + flat("M58,8 C66,26 34,36 16,24 C0,40 -30,34 -30,20 C-10,24 20,20 36,8 C46,2 54,0 58,8 Z", "#3fa51b")
              + '<ellipse cx="-26" cy="-10" rx="13" ry="7" fill="#dcff8a"/><circle cx="8" cy="-18" r="5" fill="#dcff8a"/><circle cx="26" cy="-2" r="6" fill="none" stroke="#dcff8a" stroke-width="3"/>', s, turn)


def gear(x, y, r, n, fill, hole, w=5):
    pts = []
    for i in range(n):
        for k, q in ((-.30, .86), (-.20, 1), (.20, 1), (.30, .86)):
            a = 2 * math.pi * (i + k) / n
            pts.append((x + math.cos(a) * r * q, y + math.sin(a) * r * q))
    return shape(P(pts, True), fill, w) + dot(x, y, hole, "#0d1f22", w)


def blueprint(x, y, s):
    """A plan of the monster, in thin light lines."""
    c, o = "#7df3ff", 'opacity=".5"'
    b = f'<circle r="118" fill="none" stroke="{c}" stroke-width="2" {o} stroke-dasharray="7 6"/><rect x="-92" y="-92" width="184" height="184" fill="none" stroke="{c}" stroke-width="2" {o}/>'
    b += "".join(line(d, c, 3, o) for d in (
        "M-24,-92 H24 L28,-52 C24,-40 -24,-40 -28,-52 Z", "M-44,-36 H44 L36,30 H-36 Z", "M-44,-36 L-104,-70 M-40,-18 L-98,-52", "M44,-36 L104,-70 M40,-18 L98,-52",
        "M-36,30 L-62,108 M-8,30 L-34,112", "M36,30 L62,108 M8,30 L34,112", "M-32,-66 H-40 M32,-66 H40", "M-14,-76 H-6 M6,-76 H14 M-10,-58 H10 M-6,-62 V-54 M2,-62 V-54"))
    return at(x, y, b, s)


def floor(t):
    dice = random.Random(4)
    defs = f'''<clipPath id="pf"><path d="{PLAYFIELD}"/></clipPath>
<radialGradient id="deep" gradientUnits="userSpaceOnUse" cx="256" cy="430" r="600"><stop offset="0" stop-color="#6dffc0" stop-opacity=".30"/><stop offset=".35" stop-color="#1d8f8a" stop-opacity=".12"/><stop offset=".7" stop-color="#04100f" stop-opacity=".35"/><stop offset="1" stop-color="#010504" stop-opacity=".85"/></radialGradient>
<linearGradient id="lane" x1="0" x2="1"><stop offset="0" stop-color="#22363a"/><stop offset="1" stop-color="#0c1719"/></linearGradient>
<pattern id="haz" width="22" height="22" patternUnits="userSpaceOnUse" patternTransform="rotate(45)"><rect width="22" height="22" fill="#ffc21f"/><rect width="11" height="22" fill="#20181c"/></pattern>'''
    b = ['<rect width="560" height="960" fill="#0c2428"/>']
    for y in range(0, 25):
        for x in range(0, 14):
            c = dice.choice(["#1f5a5c", "#1c5254", "#226164"]) if (x + y) % 2 else dice.choice(["#143e44", "#123940", "#164449"])
            b.append(f'<rect x="{x * 40 + 1.5}" y="{y * 40 + 1.5}" width="37" height="37" rx="4" fill="{c}"/>')
            if dice.random() < .5:
                b.append(line(f"M{x * 40 + 7},{y * 40 + 8} h{dice.randint(6, 16)}", "#8fe8dc", 2, 'opacity=".25"'))
            if dice.random() < .06:
                b.append(line(f"M{x * 40 + 8},{y * 40 + 30} l9,-7 l3,-9 l10,-8", "#081c20", 2.5))
    b.append('<rect width="560" height="960" fill="url(#deep)"/>')
    # Cables from the coils to the bed, to the turbine, and to the tube.
    b.append(cable("M78,224 C40,330 130,360 118,420 C110,470 170,470 200,440 C230,420 236,400 236,360", "#e8542e", "#ffb08a"))
    b.append(cable("M170,188 C240,210 300,170 350,200 C400,230 380,300 420,320", "#8a4bff", "#d7b8ff"))
    b.append(cable("M116,306 C160,330 150,250 190,250", "#27b6e8", "#b8f2ff", 7))
    b.append(cable("M470,460 C470,520 400,480 380,530 C366,566 352,570 340,580", "#27b6e8", "#b8f2ff", 7))
    b.append(cable("M62,620 C100,640 96,580 140,586 C160,588 170,590 180,592", "#e8542e", "#ffb08a", 7))
    b.append(puddle(420, 742, 1.15) + puddle(98, 762, .9, 14) + puddle(424, 566, .5, 30) + puddle(120, 470, .42))
    # The wheel of missions is a machine with dials.
    b.append('<circle cx="264" cy="600" r="112" fill="#000" opacity=".4"/>')
    b.append(gear(260, 592, 122, 18, "#51727a", 98, 6))
    b.append('<circle cx="260" cy="592" r="96" fill="#0b2a3a"/>' + blueprint(260, 598, .70))
    for i in range(12):
        a = math.radians(i * 30 + 15)
        b.append(dot(260 + 102 * math.cos(a), 592 + 102 * math.sin(a), 4.500, "#c9dde2", 2.500))
    # Danger stripes in front of the machines.
    b.append(shape("M168,360 H340 V378 H168 Z", "url(#haz)", 5) + shape("M432,456 H502 V472 H432 Z", "url(#haz)", 5) + shape("M4,466 L92,512 L84,528 L4,486 Z", "url(#haz)", 5))
    b.append('<ellipse cx="78" cy="232" rx="36" ry="34" fill="#000" opacity=".4"/><ellipse cx="170" cy="196" rx="36" ry="34" fill="#000" opacity=".4"/><ellipse cx="116" cy="314" rx="36" ry="34" fill="#000" opacity=".4"/>')
    for x, y, c, r in ((403, 498, "#ffb52e", 17), (466, 496, "#b98bff", 17), (357, 470, "#7dff5a", 14), (150, 424, "#58d6ff", 16)):
        b.append(lamp("arrow", x, y, r, c))
    for i in range(5):
        b.append(lamp("round", 192 + i * 31, 396, 10, "#7dff5a"))
    b.append(lamp("arrow", 254, 436, 18, "#7dff5a"))
    for x, y in ((91, 128), (133, 108), (175, 94)):
        b.append(lamp("round", x, y - 2, 12, "#58d6ff"))
    for k, (x, y) in enumerate(((190, 592), (260, 522), (330, 592), (260, 662))):
        b.append(lamp("round", x, y, 22, ["#7dff5a", "#58d6ff", "#ffb52e", "#b98bff"][k]))
    b.append(lamp("round", 260, 792, 24, "#ff5a5f"))
    for x in (78, 442):
        b.append(lamp("round", x, 716, 11, "#7dff5a"))
    for x in (37, 483):
        b.append(lamp("round", x, 722, 11, "#ff5a5f"))
    for i in range(2):
        b.append(lamp("round", 66, 549 + i * 39, 9, "#ffb52e"))
    for i in range(3):
        b.append(lamp("round", 455, 549 + i * 39, 9, "#ffb52e"))
    b.append('<rect x="504" y="222" width="44" height="740" fill="url(#lane)"/>')
    for i in range(12):
        b.append(line(f"M516,{880 - i * 50} L524,{868 - i * 50} L532,{880 - i * 50}", "#7dff5a", 4, f'opacity="{.65 - i * .045:.2f}"'))
    # The bed of the monster, and the roof over the machines.
    b.append(shape("M178,320 H330 V352 H178 Z", "#0a1416", 5))
    b.append(island([(172, 300), (254, 234), (336, 300), (336, 352), (330, 316), (178, 316), (172, 352)], "#3d5a62", "#6d929b", "#b9dbe0"))
    b.append(island([(504, 288), (378, 392), (378, 452), (384, 396), (504, 300)], "#3d5a62", "#6d929b", "#b9dbe0"))
    b.append(shape("M428,404 L504,404 L504,452 L428,452 Z", "#0a1416", 4))
    for m, y in ((lambda x: x, 612), (lambda x: 520 - x, 652)):
        b.append(flat(P([(m(8), 498), (m(16), 498), (m(36), 526), (m(36), y), (m(16), y + 38), (m(8), y + 38)], True), "#35525a"))
    b.append(walls(t, ("#4c6a72", "#a9c9d0", "#ffffff"), ("#3c8f1c", "#7ce02a", "#e6ffb8"), ("#5a2fb0", "#9b6bff", "#e6d8ff")))
    return defs, "".join(b)
