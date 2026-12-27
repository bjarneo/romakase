"""The floor of Ghost Carnival: a circus tent at night."""
import math

from kit import *

GHOST = "M-30,34 C-34,-4 -30,-42 0,-42 C30,-42 34,-4 30,34 C26,26 20,24 15,32 C10,40 4,38 0,30 C-4,38 -10,40 -15,32 C-20,24 -26,26 -30,34 Z"


def ghost(x, y, s=1.0, turn=0, color="#cfe6ff", shade="#8fa6e0", mood=0, op=1.0):
    mouth = ["M-6,2 C-4,10 4,10 6,2 C2,4 -2,4 -6,2 Z", "M0,-2 C6,-2 7,14 0,14 C-7,14 -6,-2 0,-2 Z"][mood]
    return at(x, y, f'''<g opacity="{op}">{shape(GHOST, color, 5)}
<path d="M10,-38 C30,-30 30,0 28,28 C24,24 20,24 15,30 C20,6 22,-20 10,-38 Z" fill="{shade}"/>
<ellipse cx="-10" cy="-14" rx="5" ry="8" fill="{INK}"/><ellipse cx="10" cy="-14" rx="5" ry="8" fill="{INK}"/>
<circle cx="-11.5" cy="-17" r="2" fill="#fff"/><circle cx="8.500" cy="-17" r="2" fill="#fff"/>
<path d="{mouth}" fill="{INK}"/><path d="M-20,-24 C-18,-32 -12,-36 -6,-37" stroke="#fff" stroke-width="4" stroke-linecap="round" fill="none"/>
<ellipse cx="-18" cy="-3" rx="4" ry="2.500" fill="#ff8fc0" opacity=".7"/><ellipse cx="18" cy="-3" rx="4" ry="2.500" fill="#ff8fc0" opacity=".7"/></g>''', s, turn)


def bunting(x0, y0, x1, y1, n, sag, colors):
    out = [line(f"M{x0},{y0} Q{(x0 + x1) / 2},{(y0 + y1) / 2 + sag * 2} {x1},{y1}", INK, 4)]
    def p(t):
        mx, my = (x0 + x1) / 2, (y0 + y1) / 2 + sag * 2
        return ((1 - t) ** 2 * x0 + 2 * t * (1 - t) * mx + t * t * x1, (1 - t) ** 2 * y0 + 2 * t * (1 - t) * my + t * t * y1)
    for i in range(n):
        a, b = p((i + .1) / n), p((i + .9) / n)
        m = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2 + 20)
        out.append(shape(P([a, b, m], True), colors[i % len(colors)], 3))
    return "".join(out)


def tent(x, y, w, h, c1, c2, flag="#ffc83b"):
    """A striped tent: x, y is the middle of its foot."""
    top, eave = y - h, y - h * .42
    out = [shape(f"M{x - w * .44},{y} L{x - w * .5},{eave} L{x + w * .5},{eave} L{x + w * .44},{y} Z", c1, 6)]
    n = 9
    for i in range(n):
        if i % 2:
            a, b = -.44 + .88 * i / n, -.44 + .88 * (i + 1) / n
            out.append(flat(P([(x + w * a * 1.136, eave), (x + w * b * 1.136, eave), (x + w * b, y), (x + w * a, y)], True), c2))
    roof = f"M{x},{top} C{x + w * .1},{top + h * .3} {x + w * .3},{eave - h * .06} {x + w * .56},{eave} L{x - w * .56},{eave} C{x - w * .3},{eave - h * .06} {x - w * .1},{top + h * .3} {x},{top} Z"
    out.append(shape(roof, c1, 6))
    for i in range(n):
        if i % 2:
            a, b = -.56 + 1.12 * i / n, -.56 + 1.12 * (i + 1) / n
            out.append(flat(f"M{x},{top + 4} Q{x + w * a * .35},{eave - h * .16} {x + w * a},{eave} L{x + w * b},{eave} Q{x + w * b * .35},{eave - h * .16} {x},{top + 4} Z", c2))
    out.append(line(roof, INK, 6))
    for i in range(8):
        a, b = -.56 + 1.12 * i / 8, -.56 + 1.12 * (i + 1) / 8
        out.append(shape(f"M{x + w * a},{eave} L{x + w * b},{eave} Q{x + w * (a + b) / 2},{eave + h * .15} {x + w * a},{eave} Z", c2 if i % 2 else flag, 3.500))
    out.append(shape(f"M{x - w * .1},{y} C{x - w * .1},{y - h * .2} {x - w * .05},{y - h * .28} {x},{y - h * .3} C{x + w * .05},{y - h * .28} {x + w * .1},{y - h * .2} {x + w * .1},{y} Z", "#150a22", 4))
    out.append(line(f"M{x},{top} V{top - h * .16}", INK, 5) + shape(f"M{x},{top - h * .16} L{x + w * .14},{top - h * .1} L{x},{top - h * .04} Z", flag, 3.500))
    return "".join(out)


def floor(t):
    defs = f'''<clipPath id="pf"><path d="{PLAYFIELD}"/></clipPath>
<radialGradient id="deep" gradientUnits="userSpaceOnUse" cx="262" cy="380" r="560"><stop offset="0" stop-color="#ff4fa0" stop-opacity=".60"/><stop offset=".28" stop-color="#a22fc0" stop-opacity=".34"/><stop offset=".62" stop-color="#2a1160" stop-opacity=".18"/><stop offset="1" stop-color="#05020c" stop-opacity=".78"/></radialGradient>
<radialGradient id="warm"><stop offset="0" stop-color="#ffd88a" stop-opacity=".75"/><stop offset="1" stop-color="#ffd88a" stop-opacity="0"/></radialGradient>
<linearGradient id="lane" x1="0" x2="1"><stop offset="0" stop-color="#3a2358"/><stop offset="1" stop-color="#1c0f30"/></linearGradient>'''
    b = []
    # The rays of the tent.
    n = 26
    for i in range(n):
        a, c = math.radians(i * 360 / n + 3), math.radians((i + 1) * 360 / n + 3)
        b.append(flat(P([(262, 352), (262 + 1100 * math.cos(a), 352 + 1100 * math.sin(a)), (262 + 1100 * math.cos(c), 352 + 1100 * math.sin(c))], True), "#5a2190" if i % 2 else "#37125f"))
    b.append(f'<rect width="560" height="960" fill="url(#deep)"/>')
    # The big wheel far behind, as lines.
    wheel = "".join(line(f"M0,0 L{130 * math.cos(math.radians(k * 30)):.1f},{130 * math.sin(math.radians(k * 30)):.1f}", "#ffb7ea", 3, 'opacity=".28"') for k in range(12))
    b.append(at(120, 560, f'<circle r="130" fill="none" stroke="#ffb7ea" stroke-width="5" opacity=".28"/><circle r="104" fill="none" stroke="#ffb7ea" stroke-width="2.5" opacity=".28"/>{wheel}'))
    # The moon, with the wheel of missions around it.
    b.append('<circle cx="260" cy="592" r="190" fill="url(#warm)" opacity=".5"/>')
    b.append(tent(92, 772, 170, 170, "#e23a63", "#ffeed8") + tent(428, 772, 170, 170, "#2fa39a", "#ffeed8", "#ff7db0"))
    b.append(dot(260, 592, 104, "#24103f", 6) + dot(260, 592, 96, "#3a1a66"))
    for i in range(24):
        a = math.radians(i * 15)
        b.append(dot(260 + 100 * math.cos(a), 592 + 100 * math.sin(a), 4.500, "#ffd86b", 2.500))
    b.append(dot(260, 592, 40, "#ffe7a0", 5) + '<path d="M276,556 A40,40 0 0 1 262,631 A52,52 0 0 0 276,556 Z" fill="#e7a94e"/>')
    b.append(dot(244, 582, 5, "#eebd62") + dot(254, 612, 7, "#eebd62") + dot(238, 604, 3.500, "#eebd62"))
    b.append('<path d="M246,592 C252,606 270,606 276,592 C268,597 254,597 246,592 Z" fill="#1d1420"/><ellipse cx="252" cy="580" rx="4" ry="6.500" fill="#1d1420"/><ellipse cx="270" cy="580" rx="4" ry="6.500" fill="#1d1420"/>')
    # Ghosts that fly to the clown.
    b.append(ghost(150, 508, .84, -14, mood=1) + ghost(372, 512, .92, 12))
    b.append(bunting(120, 455, 236, 452, 6, 10, ["#ffc83b", "#ff5a7d", "#58d6c8"]) + bunting(286, 452, 402, 455, 6, 10, ["#58d6c8", "#ffc83b", "#ff5a7d"]))
    # The tongue of the clown is a carpet that shows the way.
    b.append(shape("M238,352 L286,352 L290,420 C288,448 236,448 234,420 Z", "#ff3f6c", 5) + flat("M266,352 L286,352 L290,420 C289,434 278,440 266,441 Z", "#c81f55") + line("M262,372 V424", "#ff8fae", 4))
    # The platform of the carousel.
    b.append('<ellipse cx="266" cy="212" rx="104" ry="104" fill="#000" opacity=".4"/>')
    # Lamps.
    for x, y, c, r in ((85, 492, "#ffb52e", 17), (435, 492, "#58d6ff", 17), (262, 470, "#ff4f8b", 17), (37, 492, "#a7ff5a", 12), (483, 492, "#a7ff5a", 12)):
        b.append(lamp("arrow", x, y, r, c))
    for x in (218, 262, 306):
        b.append(lamp("round", x, 78, 13, "#ffe14a"))
    for k, (x, y) in enumerate(((186, 592), (260, 518), (334, 592), (260, 666))):
        b.append(lamp("round", x, y, 23, ["#58d6ff", "#ffb52e", "#c78bff", "#ff4f8b"][k]))
    b.append(lamp("round", 260, 792, 24, "#ff5a5f"))
    for x in (78, 442):
        b.append(lamp("round", x, 716, 11, "#ffe14a"))
    for x in (37, 483):
        b.append(lamp("round", x, 722, 11, "#ff5a5f"))
    for i in range(3):
        b.append(lamp("round", 66, 549 + i * 39, 9, "#ffe14a"))
    for i in range(4):
        b.append(lamp("round", 455, 543 + i * 32, 9, "#58d6c8"))
    # The lane of the plunger.
    b.append('<rect x="504" y="222" width="44" height="740" fill="url(#lane)"/>')
    for i in range(12):
        b.append(line(f"M516,{880 - i * 50} L524,{868 - i * 50} L532,{880 - i * 50}", "#ffc83b", 4, f'opacity="{.65 - i * .045:.2f}"'))
    # Solid parts.
    b.append(island([(58, 322), (112, 390), (112, 452), (106, 396), (58, 336)], "#8a5b1c", "#d99a34", "#ffd98a"))
    b.append(island([(462, 322), (408, 390), (408, 452), (414, 396), (462, 336)], "#8a5b1c", "#d99a34", "#ffd98a"))
    for m in (lambda x: x, lambda x: 520 - x):
        d = P([(m(8), 498), (m(16), 498), (m(36), 526), (m(36), 654), (m(16), 690), (m(8), 690)], True)
        b.append(flat(d, "#5b2a8c"))
    # The face of the clown lies around its mouth.
    b.append(clown_floor())
    b.append(walls(t, ("#8a5b1c", "#e9b04a", "#fff0b8"), ("#a01a3c", "#ff5a7d", "#ffd0dc"), ("#1f7f86", "#58d6c8", "#e0fff8")))
    return defs, "".join(b)


def clown_floor():
    hair = "".join(dot(x, y, r, "#ff8a2a", 5) for x, y, r in ((196, 318, 17), (184, 342, 18), (190, 368, 16), (328, 318, 17), (340, 342, 18), (334, 368, 16)))
    hair += "".join(dot(x, y, r, "#ffb052") for x, y, r in ((193, 314, 9), (180, 338, 10), (187, 365, 8), (325, 314, 9), (337, 338, 10), (331, 365, 8)))
    face = shape("M262,288 C306,288 326,322 324,356 C322,388 312,404 300,412 L294,352 A32,32 0 0 0 230,352 L224,412 C212,404 202,388 200,356 C198,322 218,288 262,288 Z", "#fff3e6", 6)
    face += flat("M300,412 L296,372 C304,350 304,320 284,294 C310,302 326,330 324,356 C322,388 312,404 300,412 Z", "#d9b8c8")
    face += dot(212, 366, 9, "#ff7da0", extra='opacity=".8"') + dot(312, 366, 9, "#ff7da0", extra='opacity=".8"')
    lips = line("M223,410 L228,352 A34,34 0 0 1 296,352 L301,410", INK, 24) + line("M223,410 L228,352 A34,34 0 0 1 296,352 L301,410", "#e8264f", 16) + line("M220,404 L225,352 A37,37 0 0 1 250,317", "#ff8aa0", 4)
    return hair + face + lips
