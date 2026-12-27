"""Draw the parts of Curling Night. tools/atlas.py starts this and gives the folder for the SVG files.

People and things stand in a world where 100 units are one metre. Night colours: pine green, amber, crimson and cream.
"""
import math
import random
import sys
from pathlib import Path

INK = "#1d1420"
OUT = Path(sys.argv[1])
CLIPS = []


def svg(name, box, body, scale=1.0, defs=""):
    d = defs + "".join(CLIPS)
    CLIPS.clear()
    (OUT / f"{name}.svg").write_text(
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{box}" data-scale="{scale}"><defs>{d}</defs>{body}</svg>')


def part(name, body, pivot="0,0"):
    return f'<g id="{name}" data-pivot="{pivot}">{body}</g>'


def toned(d, base, tones=(), w=4.0, light="", more=""):
    """A shape with an outline, and flat tones that stay inside it. `tones` has pairs of a path and a colour."""
    k = f"c{len(CLIPS)}"
    CLIPS.append(f'<clipPath id="{k}"><path d="{d}"/></clipPath>')
    inside = "".join(f'<path d="{p}" fill="{c}"/>' for p, c in tones)
    return (f'<path d="{d}" fill="{base}" stroke="{INK}" stroke-width="{w * 2}" stroke-linejoin="round" {more}/>'
            f'<g clip-path="url(#{k})"><path d="{d}" fill="{base}"/>{inside}{light}</g>')


def line(d, color, w, more=""):
    return f'<path d="{d}" fill="none" stroke="{color}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round" {more}/>'


def shape(d, color, w=3.0, more=""):
    return f'<path d="{d}" fill="{color}" stroke="{INK}" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round" {more}/>'


def oval(x, y, rx, ry, color, w=0, more=""):
    edge = f'stroke="{INK}" stroke-width="{w}"' if w else ""
    return f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry}" fill="{color}" {edge} {more}/>'


def box(x, y, w, h, color, edge=0, more=""):
    e = f'stroke="{INK}" stroke-width="{edge}" stroke-linejoin="round"' if edge else ""
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{color}" {e} {more}/>'


def star(x, y, r, n, inner, turn=-90):
    pts = []
    for i in range(n * 2):
        a = math.radians(turn + i * 180 / n)
        k = r if i % 2 == 0 else r * inner
        pts.append(f"{x + math.cos(a) * k:.1f},{y + math.sin(a) * k:.1f}")
    return "M" + " L".join(pts) + " Z"


# ------------------------------------------------------------------------------------------- the heads
# The middle of a head is at 0,0. It is about 30 in each direction, and it turns around the neck at 0,24.
NECK = "0,24"
SHADE = "M10,-60 C26,-20 22,14 -20,30 L-10,50 L70,50 L70,-60 Z"
SKIN, SKIN2 = "#ffcf9f", "#e8a272"
g = ""

# The troll: long ears, a very large nose, a tuft of hair with a twig in it.
T, T2, T3 = "#8fc46a", "#5f9448", "#b9e08c"
EAR = "M-24,-4 C-44,-26 -62,-22 -66,-10 C-58,-2 -44,12 -24,12 Z"
FACE = "M-30,-2 C-32,-24 -18,-34 0,-34 C18,-34 32,-24 30,-2 C32,18 20,31 0,31 C-20,31 -32,18 -30,-2 Z"
HAIR = "M-24,-22 C-34,-38 -22,-44 -20,-52 C-12,-46 -10,-52 -4,-62 C0,-52 6,-54 14,-58 C12,-48 22,-46 30,-42 C24,-36 28,-30 24,-22 C10,-30 -10,-30 -24,-22 Z"
ears = toned(EAR, T, [("M-60,-12 C-50,-14 -40,-6 -24,6 L-24,14 L-60,10 Z", "#e88f8a")], 3.6) + f'<g transform="scale(-1,1)">{toned(EAR, T2, [("M-60,-12 C-50,-14 -40,-6 -24,6 L-24,14 L-60,10 Z", "#b8635f")], 3.6)}</g>'
hair = toned(HAIR, "#4a3040", [("M4,-66 C14,-44 12,-30 8,-18 L40,-18 L40,-66 Z", "#33202c")], 3.6) + line("M10,-54 L18,-70 M14,-62 L22,-64", INK, 7) + line("M10,-54 L18,-70 M14,-62 L22,-64", "#a5713f", 3) + oval(23, -66, 4, 3, "#e05a3a", 2)
g += part("hf0", ears + toned(FACE, T, [(SHADE, T2)], 4, line("M-21,-12 C-19,-20 -13,-26 -6,-28", T3, 4)) + hair
          + shape("M-7,24 L-11,14 L-2,22 Z", "#fff8e0", 2) + shape("M9,24 L13,15 L4,22 Z", "#fff8e0", 2)
          + toned("M-13,10 C-15,0 -6,-6 0,-6 C8,-6 16,0 14,10 C12,18 -11,18 -13,10 Z", "#a9d880", [("M4,-8 C14,0 10,12 -4,18 L20,20 L20,-8 Z", "#74a857")], 2.8, oval(-5, 1, 4, 3, "#e2f7bf")), NECK)
g += part("hb0", ears + toned(FACE, T2, [("M-34,-34 L4,-34 C-10,0 0,20 8,34 L-34,34 Z", T)], 4) + toned("M-31,-4 C-34,-30 -26,-40 -22,-52 C-14,-46 -10,-52 -4,-62 C0,-52 6,-54 14,-58 C12,-48 22,-46 30,-40 C28,-26 32,-16 30,-2 C24,10 20,0 12,10 C4,2 -4,14 -12,4 C-20,10 -26,6 -31,-4 Z", "#4a3040", [("M4,-66 C16,-40 14,-16 6,14 L40,14 L40,-66 Z", "#33202c")], 3.6), NECK)

# The grandpa: a flat cap, round glasses, white hair and a large moustache.
CAP = "M-34,-10 C-38,-30 -20,-41 2,-41 C24,-41 37,-30 35,-12 C22,-20 -16,-20 -34,-10 Z"
cap = toned(CAP, "#8a5a48", [("M8,-44 C26,-34 26,-20 22,-8 L44,-8 L44,-44 Z", "#633c34")], 3.8, "".join(line(f"M{x},-46 L{x - 6},-6", "#a87560", 1.8) for x in range(-28, 34, 10)) + line("M-36,-26 C-14,-34 14,-34 36,-26", "#a87560", 1.8))
sides = shape("M-30,-8 C-38,0 -36,12 -28,16 L-24,-6 Z", "#f4f1ea", 3) + shape("M30,-8 C38,0 36,12 28,16 L24,-6 Z", "#cfc8d2", 3)
g += part("hf1", sides + toned("M-28,-4 C-30,-22 -16,-30 0,-30 C16,-30 30,-22 28,-4 C29,16 18,27 0,27 C-18,27 -29,16 -28,-4 Z", SKIN, [(SHADE, SKIN2)], 4) + oval(-17, 8, 5.5, 4, "#ff8a72", 0, 'opacity=".6"') + oval(17, 8, 5.5, 4, "#ff8a72", 0, 'opacity=".6"')
          + cap + shape("M-36,-10 C-16,-21 18,-21 37,-12 C32,-4 14,-9 0,-9 C-14,-9 -30,-3 -36,-10 Z", "#74483c", 3)
          + toned("M0,8 C-7,4 -22,8 -27,21 C-18,28 -6,25 0,19 C6,25 18,28 27,21 C22,8 7,4 0,8 Z", "#ffffff", [("M4,6 C16,10 16,22 2,20 L6,34 L34,34 L30,4 Z", "#cfc8d2")], 2.8) + oval(0, 5, 6.5, 5.5, "#f59a78", 2.6) + oval(-2, 3.4, 2, 1.6, "#ffd9c4"), NECK)
g += part("hb1", sides + toned("M-28,-4 C-30,-22 -16,-30 0,-30 C16,-30 30,-22 28,-4 C29,16 18,27 0,27 C-18,27 -29,16 -28,-4 Z", SKIN2, [("M-34,-34 L4,-34 C-10,0 0,20 8,34 L-34,34 Z", SKIN)], 4)
          + toned("M-30,-8 L30,-8 C33,8 26,18 20,14 C12,22 4,14 0,20 C-6,14 -14,22 -20,14 C-28,18 -33,6 -30,-8 Z", "#f4f1ea", [("M4,-10 C10,0 6,10 0,24 L36,24 L36,-10 Z", "#cfc8d2")], 3)
          + toned("M-34,-8 C-38,-30 -20,-41 0,-41 C20,-41 38,-30 34,-8 C20,-3 -20,-3 -34,-8 Z", "#8a5a48", [("M8,-44 C26,-34 24,-14 14,0 L44,0 L44,-44 Z", "#633c34")], 3.8, "".join(line(f"M{x},-46 L{x},2", "#a87560", 1.8) for x in range(-28, 34, 10)) + line("M-36,-24 C-14,-30 14,-30 36,-24", "#a87560", 1.8)), NECK)
g += part("glasses", "".join(oval(x, 0, 9.5, 9, "#d8fbff", 3, 'fill-opacity=".3"') for x in (-11, 11)) + line("M-2,-1 C-1,-3 1,-3 2,-1", INK, 3) + line("M-16,-3 L-12,-6 M6,-3 L10,-6", "#fff", 2.4))

# The viking: an iron cap with small horns, and a golden beard in two plaits.
HORN = "M-24,-24 C-40,-22 -50,-34 -48,-52 C-40,-42 -30,-40 -18,-38 Z"
horns = toned(HORN, "#fbeecb", [("M-50,-34 C-40,-28 -30,-28 -18,-30 L-18,-18 L-50,-18 Z", "#d4b684")], 3.4) + f'<g transform="scale(-1,1)">{toned(HORN, "#e6d2a2", [("M-50,-34 C-40,-28 -30,-28 -18,-30 L-18,-18 L-50,-18 Z", "#b8976a")], 3.4)}</g>'
iron = toned("M-30,-8 C-32,-30 -17,-42 0,-42 C17,-42 32,-30 30,-8 C14,-13 -14,-13 -30,-8 Z", "#9fb0c4", [("M6,-46 C20,-34 20,-20 14,-4 L40,-4 L40,-46 Z", "#66788f")], 3.8, line("M-20,-20 C-18,-28 -12,-33 -6,-35", "#fff", 4)) + shape("M-32,-9 C-14,-15 14,-15 32,-9 L31,-1 C14,-7 -14,-7 -31,-1 Z", "#d99a3c", 3) + "".join(oval(x, -8.5 + abs(x) * .1, 2, 2, "#fff0bd", 1.4) for x in (-20, 0, 20))
BEARD = "M-28,2 C-22,10 -12,9 0,9 C12,9 22,10 28,2 C31,16 26,26 18,28 C20,38 17,48 13,52 C8,46 7,38 8,30 C3,33 -3,33 -8,30 C-7,38 -8,46 -13,52 C-17,48 -20,38 -18,28 C-26,26 -31,16 -28,2 Z"
g += part("hf2", horns + toned("M-27,-4 C-28,-22 -16,-28 0,-28 C16,-28 28,-22 27,-4 C28,16 18,26 0,26 C-18,26 -28,16 -27,-4 Z", SKIN, [(SHADE, SKIN2)], 4)
          + toned(BEARD, "#f5b93c", [("M8,4 C18,16 10,36 2,56 L40,56 L40,-2 Z", "#c98422")], 3, line("M-18,16 C-14,22 -10,24 -6,24", "#ffe08a", 3)) + "".join(shape(f"M{x - 6},38 L{x + 6},38 L{x + 5},44 L{x - 5},44 Z", "#d8433b", 2) for x in (-13, 13))
          + iron + shape("M-3.5,-10 L3.5,-10 L4,4 C2,8 -2,8 -4,4 Z", "#d99a3c", 2.6), NECK)
g += part("hb2", horns + toned("M-28,-10 L28,-10 C32,8 28,24 20,28 C10,34 -10,34 -20,28 C-28,24 -32,8 -28,-10 Z", "#f5b93c", [("M6,-12 C14,6 10,22 0,36 L40,36 L40,-12 Z", "#c98422")], 3.8, line("M-14,0 C-16,10 -14,20 -10,26 M4,0 C6,10 4,20 2,28", "#c98422", 3))
          + iron, NECK)

# The penguin: ear muffs and a wide beak.
P, P2 = "#36426a", "#242c4c"
BALL = "M-29,0 C-29,-20 -16,-31 0,-31 C16,-31 29,-20 29,0 C29,18 17,28 0,28 C-17,28 -29,18 -29,0 Z"
muffs = line("M-29,-4 C-30,-34 -14,-41 0,-41 C14,-41 30,-34 29,-4", INK, 10) + line("M-29,-4 C-30,-34 -14,-41 0,-41 C14,-41 30,-34 29,-4", "#f0699a", 4.5)
muff = "".join(toned(f"M{x - 9},-2 C{x - 10},-16 {x + 10},-16 {x + 9},-2 C{x + 10},12 {x - 10},12 {x - 9},-2 Z", "#ff9cc0", [(f"M{x + 1},-20 L{x + 14},-20 L{x + 14},16 L{x - 4},16 C{x + 5},4 {x + 5},-8 {x + 1},-20 Z", "#d4588a")], 3.2) for x in (-31, 31))
g += part("hf3", muffs + toned(BALL, P, [(SHADE, P2)], 4)
          + shape("M0,-10 C6,-19 21,-17 22,0 C22,16 12,24 0,24 C-12,24 -22,16 -22,0 C-21,-17 -6,-19 0,-10 Z", "#ffffff", 2) + '<path d="M10,-14 C18,-14 21,-6 21,1 C21,15 11,23 0,23 C12,17 16,2 10,-14 Z" fill="#cbd8ec"/>'
          + oval(-15, 7, 4.5, 3.2, "#ff9aa8", 0, 'opacity=".8"') + oval(15, 7, 4.5, 3.2, "#ff9aa8", 0, 'opacity=".8"')
          + shape("M-11,5 C-5,-1 5,-1 11,5 C6,11 -6,11 -11,5 Z", "#ffb02e", 2.8) + line("M-4,3 L1,2", "#fff2b8", 2.2) + muff, NECK)
g += part("hb3", muffs + toned(BALL, P2, [("M-34,-34 L6,-34 C-8,0 0,20 8,34 L-34,34 Z", P)], 4, line("M-20,-12 C-18,-20 -12,-25 -6,-27", "#6d7cae", 4)) + muff, NECK)

# The lumberjack: a hat with ear flaps, and a black beard as large as the face.
HAT = "M-31,-8 C-34,-32 -18,-43 0,-43 C18,-43 34,-32 31,-8 C14,-14 -14,-14 -31,-8 Z"
check = "".join(f'<path d="M{x},-46 h7 v50 h-7 Z" fill="#7e2420" opacity=".55"/>' for x in range(-32, 34, 14)) + "".join(f'<path d="M-40,{y} h80 v6 h-80 Z" fill="#7e2420" opacity=".55"/>' for y in (-40, -28, -16))
hat = toned(HAT, "#d8453a", [("M8,-48 C24,-34 22,-20 16,-2 L44,-2 L44,-48 Z", "#ab2f2c")], 3.8, check)
flap = "M-33,-10 C-40,4 -38,22 -29,26 C-22,22 -22,4 -23,-8 Z"
flaps = toned(flap, "#d8b48a", [("M-26,-12 L-18,-12 L-18,30 L-32,30 C-26,16 -28,2 -26,-12 Z", "#ad8258")], 3.4) + f'<g transform="scale(-1,1)">{toned(flap, "#ad8258", [], 3.4)}</g>'
g += part("hf4", toned("M-27,-4 C-28,-22 -16,-28 0,-28 C16,-28 28,-22 27,-4 C28,16 18,26 0,26 C-18,26 -28,16 -27,-4 Z", "#f0b988", [(SHADE, "#cc8a5e")], 4)
          + toned("M-29,0 C-22,6 -16,2 -8,7 C-4,4 4,4 8,7 C16,2 22,6 29,0 C34,20 24,38 0,40 C-24,38 -34,20 -29,0 Z", "#3b2a33", [("M8,2 C18,14 12,32 -4,44 L40,44 L40,-2 Z", "#251820")], 3.2, line("M-20,14 C-18,22 -12,28 -6,30", "#6a505c", 3.4))
          + oval(0, 4, 6.5, 5.5, "#f59a78", 2.6) + oval(-2, 2.4, 2, 1.6, "#ffd9c4") + flaps + hat + toned("M-33,-8 C-14,-18 14,-18 33,-8 C35,-2 32,2 28,0 C12,-7 -12,-7 -28,0 C-32,2 -35,-2 -33,-8 Z", "#f0d4ac", [("M4,-20 L40,-20 L40,6 L8,-4 Z", "#c9a071")], 3), NECK)
g += part("hb4", toned("M-27,-4 L27,-4 C28,16 18,26 0,26 C-18,26 -28,16 -27,-4 Z", "#3b2a33", [("M6,-6 L40,-6 L40,30 L0,30 C10,18 12,6 6,-6 Z", "#251820")], 4) + flaps + toned("M-31,0 C-36,-32 -18,-43 0,-43 C18,-43 36,-32 31,0 C14,6 -14,6 -31,0 Z", "#d8453a", [("M8,-48 C24,-34 22,-10 10,10 L44,10 L44,-48 Z", "#ab2f2c")], 3.8, check)
          + toned("M-32,-6 C-14,2 14,2 32,-6 L33,4 C14,12 -14,12 -33,4 Z", "#f0d4ac", [("M4,-8 L40,-8 L40,14 L4,14 Z", "#c9a071")], 3), NECK)

# The ghost: a pale cloth with a knitted hat.
G, G2 = "#e8f6f0", "#a9cfc8"
CLOTH = "M-29,4 C-31,-24 -16,-35 0,-35 C16,-35 31,-24 29,4 C31,16 30,26 26,30 C-10,36 -10,36 -26,30 C-30,26 -31,16 -29,4 Z"
KNIT = "M-30,-10 C-32,-32 -14,-44 4,-44 C22,-46 38,-34 40,-14 C34,-20 31,-16 29,-8 C14,-15 -14,-15 -30,-10 Z"
knit = toned(KNIT, "#8f6fd8", [("M10,-48 C24,-36 22,-20 16,-4 L44,-4 L44,-48 Z", "#6448a8")], 3.6, "".join(line(f"M{x},-44 L{x - 4},-8", "#b49cf0", 2.4) for x in (-22, -11, 0, 11, 22))) + shape("M-32,-11 C-14,-18 14,-18 31,-10 L30,0 C14,-7 -14,-7 -31,-2 Z", "#ffe9b0", 3) + oval(40, -8, 7, 7, "#ffe9b0", 3)
g += part("hf5", toned(CLOTH, G, [(SHADE, G2)], 3.6, line("M-20,-4 C-21,4 -20,12 -18,18", "#fff", 4)) + oval(-17, 8, 5, 3.6, "#c9a6f0", 0, 'opacity=".8"') + oval(17, 8, 5, 3.6, "#c9a6f0", 0, 'opacity=".8"') + knit, NECK)
g += part("hb5", toned(CLOTH, G2, [("M-34,-34 L4,-34 C-10,0 0,20 8,38 L-34,38 Z", G)], 3.6) + f'<g transform="scale(-1,1)">{knit}</g>', NECK)

# The snow bear: round ears and a knitted band.
B, B2 = "#fbf6ea", "#cfc7c4"
ears = "".join(toned(f"M{x - 11},-22 C{x - 14},-42 {x + 14},-42 {x + 11},-22 Z", c, [(f"M{x - 5},-22 C{x - 6},-32 {x + 6},-32 {x + 5},-22 Z", "#f0a8a0")], 3.6) for x, c in ((-20, B), (20, B2)))
WIDE = "M-32,0 C-32,-22 -18,-32 0,-32 C18,-32 32,-22 32,0 C32,18 19,29 0,29 C-19,29 -32,18 -32,0 Z"
band = toned("M-32,-12 C-26,-20 26,-20 32,-12 L33,-2 C16,-9 -16,-9 -33,-2 Z", "#2fb0a6", [("M6,-24 L44,-24 L44,4 L2,-2 C8,-8 8,-16 6,-24 Z", "#1f7f7c")], 3, "".join(f'<path d="M{x},-15 l4,4 l-4,4 l-4,-4 Z" fill="#fff4d8"/>' for x in (-22, -11, 0, 11, 22)))
g += part("hf6", ears + toned(WIDE, B, [(SHADE, B2)], 4) + band + toned("M-15,12 C-15,2 -7,0 0,0 C7,0 15,2 15,12 C15,22 7,25 0,25 C-7,25 -15,22 -15,12 Z", "#fff", [("M5,-2 C14,6 10,20 -2,26 L20,28 L20,-2 Z", "#e0d6cf")], 2.4) + shape("M-6,3 C-3,0 3,0 6,3 C5,9 -5,9 -6,3 Z", INK, 1) + oval(-2, 3.4, 1.6, 1, "#fff"), NECK)
g += part("hb6", ears + toned(WIDE, B2, [("M-36,-34 L4,-34 C-10,0 0,20 8,34 L-36,34 Z", B)], 4) + band, NECK)

# The moose: a long nose, and antlers with small lights on them.
M, M2 = "#a86c42", "#7a4a2e"
ANT = "M-14,-28 C-20,-40 -26,-40 -40,-40 C-56,-40 -62,-52 -60,-66 C-54,-62 -52,-56 -48,-54 C-50,-62 -48,-70 -44,-76 C-40,-70 -40,-62 -37,-56 C-36,-64 -32,-70 -27,-74 C-25,-64 -28,-54 -22,-48 C-14,-46 -8,-38 -6,-30 Z"
ant = toned(ANT, "#e6c79a", [("M-62,-46 C-46,-44 -24,-50 -6,-26 L-20,-22 L-62,-34 Z", "#b8935f")], 3.6) + f'<g transform="scale(-1,1)">{toned(ANT, "#cfa974", [("M-62,-46 C-46,-44 -24,-50 -6,-26 L-20,-22 L-62,-34 Z", "#9c7748")], 3.6)}</g>'
wire = line("M-52,-50 C-40,-42 -28,-52 -16,-38 M52,-50 C40,-42 28,-52 16,-38", INK, 2.4) + "".join(oval(x, y, 4, 4.6, c, 2) for x, y, c in ((-50, -46, "#ffd23b"), (-37, -42, "#ff5a5f"), (-25, -42, "#6fe0b0"), (50, -46, "#6fe0b0"), (37, -42, "#ffd23b"), (25, -42, "#ff5a5f")))
MEAR = "M-20,-20 C-34,-30 -44,-24 -46,-14 C-38,-8 -28,-8 -20,-10 Z"
ears = toned(MEAR, M, [("M-42,-16 C-34,-20 -26,-16 -20,-13 L-20,-8 L-42,-8 Z", "#e8a08a")], 3.4) + f'<g transform="scale(-1,1)">{toned(MEAR, M2, [("M-42,-16 C-34,-20 -26,-16 -20,-13 L-20,-8 L-42,-8 Z", "#b87460")], 3.4)}</g>'
LONG = "M-22,-14 C-22,-30 -12,-34 0,-34 C12,-34 22,-30 22,-14 C21,-4 26,2 27,12 C28,27 14,32 0,32 C-14,32 -28,27 -27,12 C-26,2 -21,-4 -22,-14 Z"
g += part("hf7", ant + wire + ears + toned(LONG, M, [(SHADE, M2), ("M-34,4 C-14,-2 14,-2 34,4 L34,40 L-34,40 Z", "#d9a878"), ("M12,0 C22,14 14,28 -4,34 L40,40 L40,0 Z", "#b07f52")], 4, line("M-15,-20 C-13,-26 -8,-29 -3,-30", "#d49a6a", 4)) + oval(-10, 9, 4, 5, INK) + oval(10, 9, 4, 5, INK)
          + shape("M-10,-36 C-4,-46 6,-44 12,-34 C6,-28 -4,-28 -10,-36 Z", "#5a3524", 2.8), NECK)
g += part("hb7", ant + wire + ears + toned("M-23,-12 C-24,-30 -12,-35 0,-35 C12,-35 24,-30 23,-12 C24,10 18,28 0,28 C-18,28 -24,10 -23,-12 Z", M2, [("M-34,-36 L4,-36 C-8,-6 0,16 6,34 L-34,34 Z", M)], 4) + shape("M-10,-34 C-8,-40 8,-40 10,-34 C10,-10 6,14 0,24 C-6,14 -10,-10 -10,-34 Z", "#5a3524", 2.8), NECK)

g += part("eye", oval(0, 0, 7, 8, "#fff", 2.6))
g += part("pupil", oval(0, 0, 3.4, 4.2, INK) + oval(-1.1, -1.7, 1.4, 1.4, "#fff"))
g += part("lid", line("M-6,1 C-3,-4 3,-4 6,1", INK, 3.2))
g += part("wink", line("M-6,-3 C-3,2 3,2 6,-3", INK, 3.2))
g += part("brow", line("M-7,-2 L7,2", INK, 4.4))
g += part("dizzy", line("M-5,-5 L5,5 M5,-5 L-5,5", INK, 3.8))
g += part("smile", shape("M-8,-3 C-3,0 3,0 8,-3 C8,6 4,9 0,9 C-4,9 -8,6 -8,-3 Z", "#7a1730", 2.4) + '<path d="M-6,-1.500 C-2,0 2,0 6,-1.500 L5.600,1.500 L-5.600,1.500 Z" fill="#fff"/>')
g += part("shout", shape("M-9,-4 C-9,-12 9,-12 9,-4 C10,10 6,14 0,14 C-6,14 -10,10 -9,-4 Z", "#7a1730", 2.6) + oval(0, 8, 5, 4, "#ff8fa3") + '<path d="M-6,-7 C-3,-9 3,-9 6,-7 L5,-4 L-5,-4 Z" fill="#fff"/>')
g += part("grit", shape("M-9,-4 L9,-4 C10,0 9,4 8,5 L-8,5 C-9,4 -10,0 -9,-4 Z", "#fff", 2.6) + line("M-4,-4 L-4,5 M1,-4 L1,5 M5.500,-4 L5.500,5 M-9,.5 L9,.5", INK, 1.4))
g += part("sad", line("M-7,4 C-3,-2 3,-2 7,4", INK, 3.2))
g += part("flat", line("M-6,0 C-2,1.500 2,1.500 6,0", INK, 3.2))
g += part("sweat", shape("M0,-8 C5,-1 6,3 4,6 C2,9 -2,9 -4,6 C-6,3 -5,-1 0,-8 Z", "#9fe6ff", 2) + oval(-1.5, 3, 1.4, 2, "#fff"))
svg("heads", "-80 -84 160 150", g, 1.5)

# ------------------------------------------------------------------------------------------- the bodies
# The hips are at 0,0 and the neck is at 0,-42.
TORSO = "M-19,4 C-24,-10 -24,-30 -13,-42 C-4,-47 4,-47 13,-42 C24,-30 24,-10 19,4 C8,10 -8,10 -19,4 Z"
SIDE = "M6,-50 C20,-32 16,-8 2,14 L40,14 L40,-50 Z"
g = ""


def nordic(y, c, kind=0):
    """A band of a knitted pattern."""
    if kind == 0:
        return "".join(f'<path d="M{x},{y - 5} l5,5 l-5,5 l-5,-5 Z" fill="{c}"/>' for x in range(-25, 30, 10))
    if kind == 1:
        return "".join(f'<path d="M{x},{y + 4} l4,-8 l4,8 Z" fill="{c}"/>' for x in range(-28, 28, 8))
    return "".join(f'<path d="M{x - 1.6},{y - 5} h3.2 v3.400 h3.400 v3.200 h-3.400 v3.400 h-3.200 v-3.400 h-3.400 v-3.200 h3.400 Z" fill="{c}"/>' for x in range(-24, 28, 12))


g += part("to0", toned(TORSO, "#9a6844", [(SIDE, "#6e4830"), ("M-30,-12 L30,-12 L30,-4 L-30,-4 Z", "#3a2a2e")], 4, "".join(line(f"M{x},{y} l3,6", "#c08e62", 3) for x, y in ((-14, -34), (-4, -26), (-16, -22), (6, -34))) ) + shape("M-8,-13 L8,-13 L8,-3 L-8,-3 Z", "#ffd23b", 2.6)
          + shape("M-20,-40 L-10,-48 L0,-40 L10,-48 L20,-40 C14,-32 6,-28 0,-28 C-6,-28 -14,-32 -20,-40 Z", "#6fae4a", 3))
g += part("to1", toned(TORSO, "#c84a40", [("M-30,-40 L30,-40 L30,-26 L-30,-26 Z", "#fff1d6"), (SIDE, "#000")], 4, "") .replace('fill="#000"', 'fill="#5a1224" opacity=".38"').replace("</g>", nordic(-33, "#c84a40", 2) + line("M0,-26 L0,8", INK, 2.4) + "".join(oval(4, y, 2, 2, "#ffd23b", 1.4) for y in (-19, -10, -1)) + "</g>", 1))
g += part("to2", toned(TORSO, "#8c9db2", [(SIDE, "#5e7086")], 4, "".join(line(f"M{x + (y % 8) / 2},{y} q3,3 6,0", "#c4d2e2", 1.8) for y in range(-38, 8, 6) for x in range(-24, 24, 6))) + toned("M-22,-34 C-14,-48 14,-48 22,-34 C16,-24 10,-30 5,-22 C0,-30 -4,-30 -8,-22 C-12,-30 -18,-26 -22,-34 Z", "#6b4a34", [("M4,-50 L30,-50 L30,-18 L4,-20 Z", "#4a3024")], 3)
          + shape("M-22,-9 L22,-9 L21,0 L-21,0 Z", "#5a3524", 2.8) + oval(0, -4.500, 6, 6, "#ffd23b", 2.6))
g += part("to3", toned("M-21,6 C-28,-10 -26,-32 -13,-42 C-4,-47 4,-47 13,-42 C26,-32 28,-10 21,6 C10,12 -10,12 -21,6 Z", P, [(SIDE, P2)], 4)
          + toned("M-20,-40 C-10,-34 10,-34 20,-40 L22,-30 C10,-24 -10,-24 -22,-30 Z", "#f0699a", [("M6,-44 L30,-44 L30,-20 L4,-20 Z", "#b8447a")], 3) + toned("M6,-28 L18,-31 L22,-8 L10,-6 Z", "#f0699a", [("M14,-32 L26,-32 L26,-4 L16,-4 Z", "#b8447a")], 3) + line("M12,-12 L20,-13.500", "#ffd3e2", 3))
g += part("belly", '<path d="M0,-32 C13,-32 17,-20 16,-7 C15,3 7,7 0,7 C-7,7 -15,3 -16,-7 C-17,-20 -13,-32 0,-32 Z" fill="#fff"/><path d="M5,-31 C14,-28 17,-18 16,-7 C15,3 7,7 0,7 C9,-2 12,-18 5,-31 Z" fill="#cbd8ec"/>')
g += part("to4", toned(TORSO, "#d8453a", [(SIDE, "#ab2f2c")], 4, "".join(f'<path d="M{x},-50 h7 v64 h-7 Z" fill="#58161c" opacity=".5"/>' for x in range(-26, 28, 15)) + "".join(f'<path d="M-30,{y} h60 v6 h-60 Z" fill="#58161c" opacity=".5"/>' for y in (-42, -28, -14, 0)))
          + line("M-13,-44 L-11,6 M13,-44 L11,6", INK, 8) + line("M-13,-44 L-11,6 M13,-44 L11,6", "#e6b25a", 4))
g += part("to5", toned("M-18,-40 C-8,-47 8,-47 18,-40 C26,-20 28,4 26,22 C22,28 19,22 16,18 C12,24 9,30 5,24 C2,18 -2,18 -5,24 C-9,30 -12,24 -16,18 C-19,22 -22,28 -26,22 C-28,4 -26,-20 -18,-40 Z", G, [("M8,-50 C20,-20 16,6 4,30 L40,30 L40,-50 Z", G2)], 3.8, line("M-14,-24 C-17,-12 -18,0 -18,8", "#fff", 4))
          + toned("M-19,-42 C-10,-36 10,-36 19,-42 L20,-33 C10,-27 -10,-27 -20,-33 Z", "#8f6fd8", [("M6,-46 L30,-46 L30,-24 L4,-24 Z", "#6448a8")], 3))
g += part("to6", toned("M-22,6 C-29,-10 -27,-32 -14,-42 C-4,-47 4,-47 14,-42 C27,-32 29,-10 22,6 C10,12 -10,12 -22,6 Z", B, [("M8,-50 C22,-32 18,-8 2,14 L44,14 L44,-50 Z", B2)], 4)
          + toned("M-20,-42 C-10,-35 10,-35 20,-42 L22,-31 C10,-24 -10,-24 -22,-31 Z", "#2fb0a6", [("M6,-46 L30,-46 L30,-20 L4,-20 Z", "#1f7f7c")], 3) + toned("M-18,-31 L-6,-28 L-9,-4 L-21,-8 Z", "#2fb0a6", [("M-12,-32 L-2,-32 L-2,0 L-14,0 Z", "#1f7f7c")], 3) + line("M-19,-14 L-8,-11", "#fff4d8", 3.4))
g += part("to7", toned(TORSO, "#e8b83e", [("M-30,-40 L30,-40 L30,-28 L-30,-28 Z", "#fff1d6"), ("M-30,-22 L30,-22 L30,-19 L-30,-19 Z", "#8a3a2c")], 4, nordic(-34, "#8a3a2c", 1) + f'<path d="{SIDE}" fill="#5a2a12" opacity=".34"/>'))
# White ones: the game gives them a colour.
g += part("mitten", toned("M-9,2 C-13,-10 -4,-15 2,-13 C9,-13 13,-5 11,3 C9,11 -6,12 -9,2 Z", "#fff", [("M3,-16 C10,-6 6,6 -4,12 L16,14 L16,-16 Z", "#c0b8c0")], 3))
g += part("boot", toned("M-10,-8 C-10,-13 9,-13 9,-8 L10,0 C20,2 22,10 20,13 L-10,13 C-13,6 -12,0 -10,-8 Z", "#fff", [("M-14,7 L24,7 L24,16 L-14,16 Z", "#a89ca6")], 3.4), "0,-4")
g += part("bootb", toned("M-10,-8 C-10,-13 10,-13 10,-8 L12,8 C12,14 -12,14 -12,8 Z", "#fff", [("M-14,7 L24,7 L24,16 L-14,16 Z", "#a89ca6")], 3.4), "0,-4")
g += part("brush", toned("M-16,-5 L16,-5 L19,7 L-19,7 Z", "#ffd76a", [("M-20,1 L20,1 L20,8 L-20,8 Z", "#d08a34")], 3.4, "".join(line(f"M{x},0 L{x * 1.15:.1f},8", INK, 1.4) for x in range(-14, 16, 5))) + shape("M-14,-11 L14,-11 L16,-4 L-16,-4 Z", "#d8433b", 3), "0,4")
svg("bodies", "-70 -60 140 100", g, 1.5)

# ------------------------------------------------------------------------------------------- the people around the ice
# Their feet are at 0,0, and the head is at about -92.
SK = {"a": ("#ffd2a6", "#e8a272"), "b": ("#c98a5c", "#9c6240"), "c": ("#8a5a40", "#643c2a"), "d": ("#ffdcc0", "#eeb08c")}


def fan(name, skin, coat, dark, hat, scarf, up, hair="", extra="", big=1.0, eyes=0):
    s1, s2 = SK[skin]
    out = ""
    arm = ("M-22,-54 C-34,-60 -44,-76 -42,-92", "M22,-54 C34,-60 44,-76 42,-92") if up else ("M-22,-52 C-32,-44 -32,-30 -18,-26", "M22,-52 C32,-44 32,-30 18,-26")
    hands = ((-42, -96), (42, -96)) if up else ((-14, -26), (14, -26))
    body = toned("M-26,0 C-30,-30 -28,-54 -16,-62 C-6,-67 6,-67 16,-62 C28,-54 30,-30 26,0 Z", coat, [("M8,-70 C22,-46 20,-20 14,4 L40,4 L40,-70 Z", dark)], 3.8, line("M0,-60 L0,2", INK, 2.2) + "".join(oval(-5, y, 2.2, 2.2, "#ffd76a", 1.4) for y in (-44, -30, -16)))
    head = toned("M-24,-92 C-25,-108 -14,-116 0,-116 C14,-116 25,-108 24,-92 C25,-76 15,-67 0,-67 C-15,-67 -25,-76 -24,-92 Z", s1, [("M8,-120 C20,-96 16,-78 -14,-66 L40,-60 L40,-120 Z", s2)], 3.6)
    face = oval(-14, -82, 4.6, 3.2, "#ff7d6b", 0, 'opacity=".55"') + oval(14, -82, 4.6, 3.2, "#ff7d6b", 0, 'opacity=".55"') + oval(0, -86, 3.4, 2.8, s2, 1.8)
    if up:
        face += line("M-13,-92 C-11,-96 -7,-96 -5,-92 M5,-92 C7,-96 11,-96 13,-92", INK, 2.8) + shape("M-8,-81 C-3,-79 3,-79 8,-81 C8,-70 4,-68 0,-68 C-4,-68 -8,-70 -8,-81 Z", "#7a1730", 2) + oval(0, -71.500, 4, 2.2, "#ff8fa3")
    else:
        face += oval(-9, -92, 2.6, 3.4, INK) + oval(9, -92, 2.6, 3.4, INK) + oval(-9.8, -93.200, 1, 1, "#fff") + oval(8.200, -93.200, 1, 1, "#fff") + line("M-5,-78 C-2,-75.500 2,-75.500 5,-78", INK, 2.4)
    neck = toned("M-20,-70 C-10,-63 10,-63 20,-70 L21,-61 C10,-54 -10,-54 -21,-61 Z", scarf, [("M4,-74 L30,-74 L30,-50 L2,-50 Z", "#00000055")], 2.8) if scarf else ""
    limbs = line(arm[0], INK, 19) + line(arm[1], INK, 19) + line(arm[0], coat, 12) + line(arm[1], dark, 12)
    mitts = "".join(oval(x, y, 8, 8.500, scarf or "#fff1d6", 3) for x, y in hands)
    if up:
        out = limbs + mitts + body + neck + head + hair + face + hat
    else:
        out = body + neck + head + hair + face + hat + limbs + mitts + extra
    return f'<g transform="scale({big})">{out}</g>'


def bobble(c, d, band, ball):
    return (toned("M-26,-98 C-27,-118 -14,-128 0,-128 C14,-128 27,-118 26,-98 C12,-104 -12,-104 -26,-98 Z", c, [("M6,-130 C20,-120 18,-108 14,-94 L40,-94 L40,-130 Z", d)], 3.4)
            + shape("M-28,-99 C-12,-107 12,-107 28,-99 L27,-91 C12,-98 -12,-98 -27,-91 Z", band, 2.8) + oval(0, -131, 7.500, 7.500, ball, 3))


cocoa = shape("M-9,-38 L9,-38 L7,-20 L-7,-20 Z", "#fff1d6", 2.8) + shape("M9,-34 C16,-34 16,-24 8,-25", "none", 2.8) + oval(0, -38, 8, 2.6, "#7a4a2e", 2)
flag = line("M14,-26 L30,-84", INK, 5) + line("M14,-26 L30,-84", "#e6c79a", 2) + shape("M30,-84 C40,-90 48,-78 60,-84 L56,-64 C46,-58 38,-70 25,-64 Z", "#d8433b", 2.8)
FANS = [
    dict(skin="a", coat="#c8433c", dark="#8e2a30", hat=bobble("#fff1d6", "#d8b88e", "#c8433c", "#c8433c"), scarf="#f0a930", extra=cocoa),
    dict(skin="b", coat="#2f7a68", dark="#1f5450", hat=toned("M-27,-94 C-30,-120 -14,-127 0,-127 C14,-127 30,-120 27,-94 C30,-84 26,-76 22,-74 L20,-96 C10,-102 -10,-102 -20,-96 L-22,-74 C-26,-76 -30,-84 -27,-94 Z", "#e8842e", [("M6,-130 C20,-116 20,-100 16,-70 L40,-70 L40,-130 Z", "#b45a1c")], 3.2), scarf="#fff1d6"),
    dict(skin="d", coat="#e8b83e", dark="#b07f22", hat="", scarf="#2f7a68", hair=toned("M-26,-88 C-32,-112 -18,-124 0,-124 C18,-124 32,-112 26,-88 C24,-98 18,-106 6,-108 C-6,-102 -20,-102 -26,-88 Z", "#d86a2c", [("M8,-128 C22,-112 20,-100 18,-84 L40,-84 L40,-128 Z", "#a8481c")], 3.2) + oval(-20, -120, 10, 10, "#d86a2c", 3.2) + oval(20, -120, 10, 10, "#a8481c", 3.2), extra=flag),
    dict(skin="c", coat="#7a4e8a", dark="#54345f", hat=bobble("#f0a930", "#c07a1c", "#fff1d6", "#fff1d6"), scarf="#6fe0b0"),
    dict(skin="a", coat="#54606e", dark="#38424f", hat=toned("M-30,-100 C-26,-106 -20,-108 -18,-112 C-16,-128 16,-128 18,-112 C20,-108 26,-106 30,-100 C14,-94 -14,-94 -30,-100 Z", "#5a3f38", [("M6,-130 C18,-116 16,-104 10,-92 L40,-92 L40,-130 Z", "#3f2a28")], 3.2) + line("M-18,-109 C-6,-104 6,-104 18,-109", "#d8433b", 4), scarf="#d8433b", hair=toned("M-20,-84 C-12,-88 12,-88 20,-84 C22,-68 12,-58 0,-58 C-12,-58 -22,-68 -20,-84 Z", "#d9d2d6", [("M4,-90 L30,-90 L30,-54 L0,-54 C8,-66 8,-78 4,-90 Z", "#a89ea8")], 2.8)),
    dict(skin="b", coat="#d86a8c", dark="#a2446a", hat=bobble("#2f7a68", "#1f5450", "#ffd76a", "#ffd76a"), scarf="#ffd76a", big=0.78, extra=cocoa),
    dict(skin="d", coat="#3a6a9a", dark="#264a70", hat=bobble("#d8433b", "#a02c30", "#fff1d6", "#fff1d6"), scarf="#fff1d6", big=0.74),
]
g = ""
for i, f in enumerate(FANS):
    g += part(f"fan{i}", fan(f"fan{i}", up=False, **f)) + part(f"fan{i}u", fan(f"fan{i}", up=True, **f))
# A reindeer in a scarf.
for up in (0, 1):
    y = -8 if up else 0
    deer = (line("M-12,-112 C-20,-124 -30,-124 -32,-138 M-24,-126 L-20,-140 M12,-112 C20,-124 30,-124 32,-138 M24,-126 L20,-140", INK, 10) + line("M-12,-112 C-20,-124 -30,-124 -32,-138 M-24,-126 L-20,-140 M12,-112 C20,-124 30,-124 32,-138 M24,-126 L20,-140", "#e6c79a", 5)
            + shape("M-18,-104 C-34,-114 -40,-104 -38,-98 C-30,-94 -24,-94 -18,-96 Z", "#b98a5e", 3) + shape("M18,-104 C34,-114 40,-104 38,-98 C30,-94 24,-94 18,-96 Z", "#8f6440", 3)
            + toned("M-20,-98 C-20,-112 -10,-116 0,-116 C10,-116 20,-112 20,-98 C19,-88 22,-84 20,-74 C16,-64 -16,-64 -20,-74 C-22,-84 -19,-88 -20,-98 Z", "#b98a5e", [("M6,-120 C16,-98 14,-78 0,-62 L40,-62 L40,-120 Z", "#8f6440")], 3.6)
            + oval(0, -78, 8, 6.500, "#e0483c", 3) + oval(-2.500, -80, 2.400, 1.800, "#ffb0a0")
            + (line("M-13,-94 C-11,-98 -7,-98 -5,-94 M5,-94 C7,-98 11,-98 13,-94", INK, 2.8) if up else oval(-9, -94, 2.8, 3.6, INK) + oval(9, -94, 2.8, 3.6, INK) + oval(-10, -95, 1, 1, "#fff") + oval(8, -95, 1, 1, "#fff")))
    g += part("fan7u" if up else "fan7", toned("M-24,0 C-30,-30 -26,-56 -14,-64 C-6,-68 6,-68 14,-64 C26,-56 30,-30 24,0 Z", "#b98a5e", [("M8,-70 C22,-46 20,-20 14,4 L40,4 L40,-70 Z", "#8f6440"), ("M-12,-50 C-4,-56 4,-56 12,-50 C14,-30 10,-10 0,0 C-10,-10 -14,-30 -12,-50 Z", "#ead2ae")], 3.8)
              + f'<g transform="translate(0,{y}) rotate({5 if up else 0})">{deer}</g>' + toned("M-20,-68 C-10,-61 10,-61 20,-68 L21,-59 C10,-52 -10,-52 -21,-59 Z", "#2fb0a6", [("M4,-72 L30,-72 L30,-50 L2,-50 Z", "#1f7f7c")], 2.8))
svg("fans", "-70 -164 140 170", g, 1.0)

# ------------------------------------------------------------------------------------------- the village
WARM, WARM2 = "#ffd98a", "#ffb347"


def window(x, y, w, h):
    return box(x, y, w, h, WARM, 3.4) + f'<path d="M{x + 2},{y + h * .55} h{w - 4} v{h * .4} h{-(w - 4)} Z" fill="{WARM2}"/>' + line(f"M{x + w / 2},{y} v{h} M{x},{y + h / 2} h{w}", INK, 2.6)


def roof(x0, x1, y0, y1, over, sag=8):
    """Thick snow on a roof."""
    m = (x0 + x1) / 2
    d = f"M{x0 - over},{y1} C{x0 - over - 8},{y1 - 14} {x0},{y1 - 20} {x0 + 6},{y1 - 26} L{m - 12},{y0 - 4} C{m - 4},{y0 - 14} {m + 4},{y0 - 14} {m + 12},{y0 - 4} L{x1 - 6},{y1 - 26} C{x1},{y1 - 20} {x1 + over + 8},{y1 - 14} {x1 + over},{y1} "
    n = 5
    for i in range(n):
        a = x1 + over - (x1 - x0 + 2 * over) * (i + 1) / n
        b = x1 + over - (x1 - x0 + 2 * over) * (i + .5) / n
        top = y1 - (1 - abs(b - m) / ((x1 - x0) / 2 + over)) * (y1 - y0) * .62
        e = y1 - (1 - abs(a - m) / ((x1 - x0) / 2 + over)) * (y1 - y0) * .72
        d += f"Q{b:.1f},{top + sag * 2:.1f} {a:.1f},{e:.1f} "
    return d + "Z"


def cabin(name, w, h, wall, dark, seed, windows, door, chimney):
    r = random.Random(seed)
    x0, x1 = -w / 2, w / 2
    top = -h - w * .42
    body = ""
    if chimney:
        cx = chimney
        body += box(cx - 9, top + 2, 18, 50, "#8a5a50", 4) + shape(f"M{cx - 13},{top + 6} C{cx - 14},{top - 6} {cx + 14},{top - 6} {cx + 13},{top + 6} Z", "#eaf6ee", 3.4)
    gable = f"M{x0},0 L{x0},{-h} L0,{top + 8} L{x1},{-h} L{x1},0 Z"
    planks = "".join(line(f"M{x0},{y} H{x1}", dark, 2.4) for y in range(-8, int(top), -13))
    body += toned(gable, wall, [(f"M{w * .16},0 L{w * .16},{top} L{x1 + 10},{top} L{x1 + 10},0 Z", dark + "88")], 4.4, planks)
    for x, y, a, b in windows:
        body += box(x - 4, y - 4, a + 8, b + 8, "#fff1d6", 3) + window(x, y, a, b)
    if door is not None:
        body += box(door - 3, -46, 30, 46, "#fff1d6", 3) + box(door + 1, -42, 22, 42, "#b8433c", 3) + oval(door + 18, -20, 2.4, 2.4, "#ffd23b", 1.4) + oval(door + 12, -33, 6.500, 6.500, "none", 0) + f'<circle cx="{door + 12}" cy="-31" r="6" fill="none" stroke="#3f8a4a" stroke-width="4"/>'
    body += toned(roof(x0, x1, top, -h + 12, 14), "#e6f4ea", [(f"M0,{top - 20} L{x1 + 40},{top - 20} L{x1 + 40},40 L{w * .3},-{h - 30} Z", "#a8cdc8")], 4.2)
    body += toned(f"M{x0 - 22},6 C{x0 - 10},-8 {x0 + 20},-10 {x0 + 34},-3 C{-10},-6 {10},-6 {x1 - 34},-3 C{x1 - 20},-10 {x1 + 12},-8 {x1 + 22},6 Z", "#d2ebe4", [(f"M{x0 - 30},2 H{x1 + 30} V12 H{x0 - 30} Z", "#8fbcb8")], 3.4)
    return part(name, body)


g = cabin("cabin0", 130, 62, "#b8433c", "#7e2a30", 3, [(-48, -48, 26, 26)], 18, 34)
g += cabin("cabin1", 150, 58, "#d9a24a", "#a06a2a", 5, [(-60, -46, 24, 24), (-26, -46, 24, 24)], 26, -38)
g += cabin("cabin2", 112, 70, "#3f7f72", "#285650", 8, [(-38, -54, 24, 28), (14, -54, 24, 28)], None, 26)
# The church: a tower with a bell, and a lit star on its top.
g += part("church", toned("M-70,0 L-70,-64 L-22,-108 L22,-108 L70,-64 L70,0 Z", "#efe6d0", [("M20,-130 L80,-130 L80,4 L20,4 Z", "#b9ab9a")], 4.4) + box(-28, -190, 56, 190, "#fbf3df", 4.4) + box(6, -188, 20, 186, "#cdbfae")
          + toned("M-38,-186 C-14,-216 -8,-246 0,-276 C8,-246 14,-216 38,-186 Z", "#e6f4ea", [("M2,-280 C10,-240 18,-216 44,-180 L6,-180 Z", "#a8cdc8")], 4.2)
          + toned("M-84,-54 C-60,-76 -40,-94 -28,-112 L-28,-88 C-44,-74 -60,-58 -84,-54 Z", "#e6f4ea", [], 4) + toned("M84,-54 C60,-76 40,-94 28,-112 L28,-88 C44,-74 60,-58 84,-54 Z", "#a8cdc8", [], 4)
          + shape("M-13,-128 C-13,-152 13,-152 13,-128 Z", WARM, 3.4) + shape("M-7,-128 C-7,-142 7,-142 7,-128 L10,-125 L-10,-125 Z", "#c98422", 2.4) + oval(0, -86, 13, 13, WARM, 3.4) + line("M0,-99 V-73 M-13,-86 H13", INK, 2.6)
          + shape("M-14,0 L-14,-34 C-14,-52 14,-52 14,-34 L14,0 Z", "#8a5a3a", 3.4) + line("M0,-46 V0", INK, 2.6) + "".join(shape(f"M{x - 8},-20 L{x - 8},-42 C{x - 8},-54 {x + 8},-54 {x + 8},-42 L{x + 8},-20 Z", WARM, 3.2) for x in (-50, 50))
          + shape(star(0, -286, 15, 5, .45), "#ffe27a", 3)
          + toned("M-92,6 C-76,-8 -50,-10 -34,-3 C-12,-6 12,-6 34,-3 C50,-10 78,-8 92,6 Z", "#d2ebe4", [("M-100,2 H100 V12 H-100 Z", "#8fbcb8")], 3.4))
svg("village", "-120 -310 240 326", g, 1.15)


def tier(yt, yb, w, green, dark, seed):
    r = random.Random(seed)
    h = yb - yt
    n = 5
    d = f"M0,{yt} C{w * .2:.1f},{yt + h * .45:.1f} {w * .6:.1f},{yb - h * .3:.1f} {w},{yb - h * .08:.1f} "
    last = w
    for i in range(n):
        x = w - 2 * w * (i + 1) / n
        dip = h * r.uniform(.1, .2)
        d += f"Q{(last + x) / 2:.1f},{yb + dip:.1f} {x:.1f},{yb - h * (.08 if i == n - 1 else .02):.1f} "
        last = x
    d += f"C{-w * .6:.1f},{yb - h * .3:.1f} {-w * .2:.1f},{yt + h * .45:.1f} 0,{yt} Z"
    snow = f"M0,{yt - 6} L{w * .5:.1f},{yb - h * .5:.1f} L{w * 1.1:.1f},{yb - h * .2:.1f} L{w * .7:.1f},{yb - h * .06:.1f} Q{w * .45:.1f},{yb - h * .34:.1f} {w * .2:.1f},{yb - h * .1:.1f} Q{-w * .05:.1f},{yb - h * .5:.1f} {-w * .3:.1f},{yb - h * .16:.1f} Q{-w * .5:.1f},{yb - h * .34:.1f} {-w * .8:.1f},{yb - h * .02:.1f} L{-w * 1.1:.1f},{yb - h * .2:.1f} L{-w * .5:.1f},{yb - h * .5:.1f} Z"
    return toned(d, green, [(f"M{w * .1:.1f},{yt} L{w * .3:.1f},{yb + 20} L{w * 1.3:.1f},{yb + 20} L{w * 1.3:.1f},{yt} Z", dark), (snow, "#d9efe4"), (f"M{w * .12:.1f},{yt} L{w * .34:.1f},{yb - h * .3:.1f} L{w * .2:.1f},{yb - h * .1:.1f} L{w * 1.2:.1f},{yb} L{w * 1.2:.1f},{yb - h * .2:.1f} L{w * .5:.1f},{yb - h * .5:.1f} Z", "#93bdb8")], 4)


def tree(name, tiers, seed, lights=()):
    b = shape("M-8,2 L-6,-30 L6,-30 L8,2 C4,5 -4,5 -8,2 Z", "#6e452e", 4)
    for i, (a, c, w) in enumerate(tiers):
        b += tier(a, c, w, "#2c6a58", "#1b4844", seed + i)
    b += "".join(oval(x, y, 5, 5.6, c, 2.4) + oval(x - 1.4, y - 1.8, 1.6, 1.6, "#fff") for x, y, c in lights)
    return part(name, b)


C1, C2, C3, C4 = "#ffd23b", "#ff6a5a", "#6fe8b4", "#c49bff"
g = tree("tree0", [(-96, -22, 50), (-140, -66, 40), (-184, -112, 29)], 3)
g += tree("tree1", [(-84, -20, 44), (-122, -62, 33)], 9)
g += tree("tree2", [(-104, -22, 56), (-154, -72, 45), (-204, -124, 32)], 21, [(-34, -34, C1), (-10, -28, C2), (18, -32, C3), (38, -38, C4), (-26, -82, C3), (0, -78, C1), (24, -84, C2), (-14, -132, C4), (10, -136, C1), (0, -176, C2)]).replace('</g></g>', '</g></g>')
g += part("star", shape(star(0, 0, 20, 5, .45), "#ffe27a", 3.4) + line("M-6,-6 L-3,-1", "#fff", 3))
svg("trees", "-70 -230 140 240", g, 1.0)

# The food stall: a striped roof, a pot, waffles, and a cook with a tall hat.
awn = "".join(f'<path d="M{-92 + i * 23},-150 L{-104 + i * 26},-112 C{-104 + i * 26},-100 {-78 + i * 26},-100 {-78 + i * 26},-112 L{-69 + i * 23},-150 Z" fill="{"#d8433b" if i % 2 == 0 else "#fff1d6"}" stroke="{INK}" stroke-width="3.6" stroke-linejoin="round"/>' for i in range(8))
g = part("stall", box(-86, -118, 172, 118, "#5a3a30", 4.4) + box(-80, -112, 160, 58, "#ffcf7a") + '<path d="M-80,-112 H80 V-96 H-80 Z" fill="#e09a45"/>'
         # The cook.
         + toned("M-34,-54 C-36,-76 -26,-84 -14,-84 C-2,-84 8,-76 6,-54 Z", "#fff8ea", [("M-8,-88 L14,-88 L14,-50 L-14,-50 C-6,-62 -6,-76 -8,-88 Z", "#d8ccc4")], 3.4)
         + toned("M-30,-88 C-31,-100 -22,-105 -14,-105 C-6,-105 3,-100 2,-88 C2,-78 -6,-73 -14,-73 C-22,-73 -30,-78 -30,-88 Z", SKIN, [("M-10,-108 C0,-92 -4,-80 -20,-72 L10,-70 L10,-108 Z", SKIN2)], 3.2) + oval(-20, -90, 2.2, 2.8, INK) + oval(-9, -90, 2.2, 2.8, INK) + toned("M-14,-83 C-20,-86 -27,-83 -28,-78 C-22,-74 -16,-76 -14,-79 C-12,-76 -6,-74 0,-78 C-1,-83 -8,-86 -14,-83 Z", "#7a4a2e", [], 2.2)
         + toned("M-30,-100 C-40,-112 -28,-122 -22,-117 C-18,-126 -8,-126 -5,-117 C2,-122 12,-112 2,-100 Z", "#ffffff", [("M-10,-126 L14,-126 L14,-98 L-12,-98 C-4,-108 -6,-118 -10,-126 Z", "#d8ccc4")], 3.2)
         # The pot.
         + shape("M22,-72 L62,-72 L58,-52 L26,-52 Z", "#3a4654", 3.6) + oval(42, -72, 21, 6, "#e8842e", 3.4) + line("M50,-74 L62,-94", INK, 6) + line("M50,-74 L62,-94", "#c7d2de", 2.6)
         + toned("M-92,-56 H92 V-42 H-92 Z", "#c98a4e", [("M-92,-49 H92 V-40 H-92 Z", "#96602f")], 4) + toned("M-86,-42 H86 V0 H-86 Z", "#a86a3c", [("M30,-42 H90 V4 H30 Z", "#7e4a2a")], 4.4, "".join(line(f"M{x},-42 V0", "#7e4a2a", 2.6) for x in range(-66, 80, 20)))
         + "".join(shape(f"M{x},-58 h18 v-12 h-18 Z", "#f0b04a", 2.6) + line(f"M{x + 6},-70 v12 M{x + 12},-70 v12 M{x},-64 h18", "#b8742a", 1.8) for x in (-78, -58))
         + shape("M-40,-34 h80 v24 h-80 Z", "#fff1d6", 3) + "".join(shape(star(x, -22, 8, 5, .5), c, 1.8) for x, c in ((-24, "#d8433b"), (0, "#f0a930"), (24, "#2f7a68")))
         + awn + toned("M-98,-146 C-104,-160 -86,-168 -70,-166 C-40,-174 40,-174 70,-166 C86,-168 104,-160 98,-146 C80,-138 70,-148 54,-142 C36,-136 20,-148 0,-142 C-20,-136 -40,-148 -56,-142 C-72,-138 -84,-140 -98,-146 Z", "#e6f4ea", [("M-104,-150 C-40,-150 40,-152 104,-154 L104,-134 L-104,-134 Z", "#a8cdc8")], 4))
# A lantern on a post, a barrel with fire, a heap of snow, and a snowman with a broom.
g += part("post", line("M0,0 L0,-222", INK, 15) + line("M0,0 L0,-222", "#7a4e34", 7.5) + line("M2.5,0 L2.5,-222", "#553220", 2.5) + line("M0,-216 L22,-226 L22,-214", INK, 9) + line("M0,-216 L22,-226 L22,-214", "#7a4e34", 4)
          + toned("M12,-206 L32,-206 L36,-176 L8,-176 Z", WARM, [("M8,-188 L36,-188 L36,-174 L8,-174 Z", WARM2)], 3.6) + line("M22,-206 V-176", INK, 2.4) + shape("M8,-206 L22,-220 L36,-206 Z", "#3a4654", 3.4) + shape("M6,-176 L38,-176 L36,-170 L8,-170 Z", "#3a4654", 3.2)
          + toned("M-14,4 C-14,-10 14,-10 14,4 Z", "#d2ebe4", [], 3) + shape("M-8,-222 C-8,-230 8,-230 8,-222 Z", "#e6f4ea", 3))
g += part("barrel", toned("M-24,-52 L24,-52 L21,0 C10,4 -10,4 -21,0 Z", "#6a4a44", [("M6,-56 L30,-56 L30,6 L2,6 Z", "#48302e")], 4, line("M-26,-40 H26 M-24,-14 H24", "#9a7468", 4) + "".join(oval(x, -27, 3.4, 4.4, "#ffb347", 1.6) for x in (-12, 0, 12))) + oval(0, -52, 24, 6, "#ffb347", 4))
g += part("flame", shape("M-14,0 C-22,-16 -8,-22 -10,-38 C0,-32 2,-24 4,-20 C6,-26 8,-28 8,-34 C18,-24 20,-10 13,0 C6,5 -7,5 -14,0 Z", "#ff8a2e", 3.4) + '<path d="M-7,0 C-11,-10 -3,-14 -2,-22 C3,-16 4,-12 5,-9 C9,-8 8,-2 6,0 C2,2 -3,2 -7,0 Z" fill="#ffe27a"/>')
g += part("heap", toned("M-60,4 C-64,-14 -40,-16 -34,-26 C-22,-42 2,-40 10,-28 C24,-32 38,-24 40,-14 C54,-16 64,-6 60,4 Z", "#d9efe4", [("M10,-44 C20,-20 0,-8 -40,4 L70,10 L70,-44 Z", "#93bdb8")], 4, line("M-28,-20 C-22,-30 -12,-32 -6,-31", "#fff", 4)))
svg("things", "-110 -240 220 250", g, 1.0)

# The mountains and the moon.
r = random.Random(12)


def ridge(name, w, high, low, steps, seed, c1, c2, c3):
    r = random.Random(seed)
    pts = [(-w / 2 + w * i / steps, -(low + (high - low) * (r.random() if i % 2 else r.random() * .35))) for i in range(steps + 1)]
    pts[0] = (pts[0][0], -low)
    pts[-1] = (pts[-1][0], -low)
    d = f"M{-w / 2},4 " + " ".join(f"L{x:.0f},{y:.0f}" for x, y in pts) + f" L{w / 2},4 Z"
    b = f'<path d="{d}" fill="{c1}"/>'
    for i in range(1, steps):
        x, y = pts[i]
        if y < pts[i - 1][1] and y < pts[i + 1][1]:
            nx, ny = pts[i + 1]
            b += f'<path d="M{x:.0f},{y:.0f} L{nx:.0f},{ny:.0f} L{nx - (nx - x) * .3:.0f},4 L{x + 6:.0f},4 L{x - 10:.0f},{y + (4 - y) * .6:.0f} L{x + 8:.0f},{y + (4 - y) * .35:.0f} Z" fill="{c2}"/>'
            k = .32
            lx, ly = pts[i - 1]
            b += f'<path d="M{x:.0f},{y:.0f} L{x + (nx - x) * k:.0f},{y + (ny - y) * k:.0f} L{x + 10:.0f},{y + 22:.0f} L{x + 2:.0f},{y + 34:.0f} L{x - 8:.0f},{y + 20:.0f} L{x + (lx - x) * k:.0f},{y + (ly - y) * k:.0f} Z" fill="{c3}"/>'
    return part(name, b)


g = ridge("ridge0", 900, 150, 46, 15, 4, "#1d4450", "#17363f", "#7fb8ae")
g += ridge("ridge1", 900, 74, 22, 22, 9, "#143640", "#102c34", "#3f7c7c")
g += part("moon", oval(0, -150, 40, 40, "#fff1cf") + oval(-10, -160, 9, 8, "#f3dba8") + oval(14, -140, 12, 10, "#f3dba8") + oval(8, -170, 5, 4, "#f3dba8"), "0,-150")
svg("far", "-460 -200 920 210", g, 0.75)

# ------------------------------------------------------------------------------------------- the ice
# The house from above, 100 units for a metre. The colours are those of a warm sweater, with a pattern in the rings.
RED, GREEN, CREAM = "#cf4238", "#2f8a72", "#fff4dc"
g = f'<circle r="183" fill="{INK}" opacity=".2"/><circle r="180" fill="{RED}"/>'
g += "".join(f'<g transform="rotate({i * 11.25})"><path d="M0,-164 l7,11 l-7,11 l-7,-11 Z" fill="#ffd9a8" opacity=".9"/><path d="M0,-172 l3,5 l-3,5 l-3,-5 Z" fill="#ffd9a8" opacity=".6"/></g>' for i in range(32))
g += f'<circle r="120" fill="{CREAM}"/>' + "".join(f'<g transform="rotate({i * 15})"><path d="M-2.500,-98 h5 v5 h5 v5 h-5 v5 h-5 v-5 h-5 v-5 h5 Z" fill="#e8a83e" opacity=".75"/></g>' for i in range(24))
g += f'<circle r="60" fill="{GREEN}"/>' + "".join(f'<g transform="rotate({i * 30})"><path d="M0,-52 l6,12 h-12 Z" fill="#c8f0d4" opacity=".8"/></g>' for i in range(12))
g += f'<circle r="21" fill="{CREAM}"/><path d="{star(0, 0, 15, 8, .5)}" fill="{RED}"/>'
g += "".join(f'<circle r="{r}" fill="none" stroke="#fff" stroke-width="2.500" opacity=".5"/>' for r in (180, 120, 60, 21))
svg("house", "-190 -190 380 380", part("house", g), 0.95)

# The stones from above: a ring of granite and a coloured cap. 50 units are the edge.
CAPS = ["#6fb83f", "#f0a930", "#3f7fd0", "#f0699a", "#d13a34", "#9c7be0", "#2fb0a6", "#a06a42"]
DARK = ["#447a28", "#b07416", "#27548f", "#b0406c", "#8e2226", "#6448a8", "#1c7672", "#6c4228"]
LITE = ["#b6ea84", "#ffdf8c", "#9cc8ff", "#ffc0d8", "#ff9a8c", "#d8c6ff", "#9cf0e4", "#e0b088"]
r = random.Random(5)
specks = "".join(oval(round(math.cos(a) * d, 1), round(math.sin(a) * d, 1), 1.6, 1.6, r.choice(["#7f8a96", "#dfe6ea"])) for a, d in ((r.uniform(0, 6.28), r.uniform(39, 47)) for _ in range(46)))
g = ""


def top(name, granite, cap, dark, lite, mark):
    return part(name, oval(0, 0, 50, 50, INK) + oval(0, 0, 46, 46, granite) + specks + oval(0, 0, 36, 36, INK) + oval(0, 0, 32.500, 32.500, dark) + oval(-1.500, -2.500, 30, 29, cap) + mark(lite) + '<path d="M-24,-14 C-20,-23 -10,-28 -2,-28" fill="none" stroke="#fff" stroke-width="5" stroke-linecap="round" opacity=".75"/>')


def dots(c):
    return "".join(f'<g transform="rotate({i * 45})"><path d="M0,-25 l4,6 l-4,6 l-4,-6 Z" fill="{c}"/></g>' for i in range(8))


for i in range(8):
    g += top(f"top{i}", "#a7b1ba", CAPS[i], DARK[i], LITE[i], dots)
g += top("top_bomb", "#5a5566", "#3a3444", "#211c2a", "#ff6a4a", lambda c: f'<path d="{star(0, 0, 25, 8, .55)}" fill="{c}"/><path d="{star(0, 0, 15, 8, .55)}" fill="#ffe27a"/>')
g += top("top_ghost", "#d8efe8", "#eefaf5", "#a9cfc8", "#6a5a9a", lambda c: oval(-9, -3, 5, 7, c) + oval(9, -3, 5, 7, c) + oval(0, 13, 5, 6, c))
g += top("top_heavy", "#6a7684", "#55606e", "#343c48", "#ffd76a", lambda c: f'<path d="M-14,14 L-9,-6 H9 L14,14 Z" fill="{c}"/><circle cy="-11" r="6" fill="none" stroke="{c}" stroke-width="4"/>')
g += top("top_magnet", "#c4ccd4", "#e2463c", "#9c2428", "#fff", lambda c: f'<path d="M-17,16 V-2 C-17,-22 17,-22 17,-2 V16 H7 V-2 C7,-10 -7,-10 -7,-2 V16 Z" fill="#fff"/><path d="M-17,16 V8 H-7 V16 Z M17,16 V8 H7 V16 Z" fill="{INK}"/>')
g += top("top_hot", "#6a3a34", "#ff8a2e", "#c8381c", "#ffe27a", lambda c: f'<path d="M-14,14 C-22,-2 -8,-8 -10,-22 C0,-16 2,-8 4,-4 C6,-10 8,-12 8,-18 C18,-8 20,4 13,14 C6,20 -7,20 -14,14 Z" fill="{c}"/>')
g += top("top_split", "#a7b1ba", "#ffd23b", "#c08a1c", "#fff", lambda c: line("M0,0 L0,-31 M0,0 L27,16 M0,0 L-27,16", INK, 6) + oval(-13, -9, 5, 5, "#d13a34", 2) + oval(13, -9, 5, 5, "#3f7fd0", 2) + oval(0, 17, 5, 5, "#6fb83f", 2))
svg("tops", "-54 -54 108 108", g, 1.0)

# ------------------------------------------------------------------------------------------- the cat
O, O2, O3 = "#f09a3e", "#c06c1e", "#fff1d6"


def cat_head(x, y, mood=0):
    e = line("M-9,-2 C-7,-5 -4,-5 -2,-2 M4,-2 C6,-5 9,-5 11,-2", INK, 2.6) if mood == 1 else oval(-6, -2, 3.6, 4.6, "#c8f08a", 1.8) + oval(7, -2, 3.6, 4.6, "#c8f08a", 1.8) + oval(-5, -2, 1.5, 3.4, INK) + oval(8, -2, 1.5, 3.4, INK)
    return (f'<g transform="translate({x},{y})">' + shape("M-17,-8 L-16,-26 L-4,-17 Z", O, 3.2) + shape("M17,-8 L17,-26 L5,-17 Z", O2, 3.2)
            + toned("M-20,0 C-20,-13 -10,-18 0,-18 C10,-18 20,-13 20,0 C20,11 11,15 0,15 C-11,15 -20,11 -20,0 Z", O, [("M8,-20 C16,-6 12,8 -4,16 L26,18 L26,-20 Z", O2), ("M-10,4 C-6,0 8,0 12,4 C12,12 4,16 0,16 C-4,16 -10,12 -10,4 Z", O3)], 3.2, line("M-4,-18 L-3,-11 M2,-18 L2,-10 M8,-17 L7,-11", O2, 3))
            + e + shape("M-1.500,4 L3.500,4 L1,7 Z", "#e8606a", 1.4) + line("M1,7 C-1,10 -4,10 -5,8 M1,7 C3,10 6,10 7,8", INK, 1.8) + line("M-14,4 L-26,2 M-14,7 L-25,9 M16,4 L28,2 M16,7 L27,9", INK, 1.6) + "</g>")


def cat_body(legs, d="M-30,-22 C-32,-40 -14,-44 4,-42 C22,-44 32,-36 30,-20 C28,-10 14,-10 0,-11 C-16,-10 -28,-10 -30,-22 Z"):
    return "".join(line(p, INK, 14) for p in legs) + "".join(line(p, O2 if i % 2 else O, 8) for i, p in enumerate(legs)) + toned(d, O, [("M-40,-20 C-10,-14 10,-14 40,-22 L40,0 L-40,0 Z", O2)], 3.6, line("M-16,-44 L-14,-32 M-5,-44 L-4,-32 M7,-44 L7,-33", O2, 4))


g = part("cat0", cat_body(["M-22,-18 L-30,-2", "M-14,-18 L-8,-2", "M16,-18 L10,-2", "M24,-18 L32,-2"]) + cat_head(34, -42))
g += part("cat1", cat_body(["M-22,-18 L-18,-2", "M-14,-18 L-22,-2", "M16,-18 L20,-2", "M24,-18 L18,-2"]) + cat_head(34, -40))
g += part("cat_hit", cat_body(["M-22,-18 L-26,-2", "M-14,-18 L-10,-2", "M16,-18 L14,-2", "M24,-24 L52,-20"]) + cat_head(30, -46))
SIT = "M-18,0 C-26,-20 -16,-44 2,-46 C18,-44 24,-20 18,0 C8,4 -8,4 -18,0 Z"
g += part("cat_sit", toned(SIT, O, [("M6,-50 C16,-30 12,-8 0,6 L30,6 L30,-50 Z", O2), ("M-6,-32 C0,-36 8,-34 8,-26 C8,-12 4,-4 0,0 C-6,-6 -8,-20 -6,-32 Z", O3)], 3.6) + shape("M-10,2 C-11,-6 -2,-6 -2,2 Z", O3, 2.6) + shape("M3,2 C3,-6 12,-6 11,2 Z", O3, 2.6) + cat_head(1, -54, 1))
TAIL = "M0,0 C-14,-4 -22,-14 -18,-28 C-16,-36 -10,-38 -6,-34"
g += part("cat_tail", line(TAIL, INK, 14) + line(TAIL, O, 8) + line("M-18,-26 C-16,-36 -10,-38 -6,-34", O3, 8))
svg("cat", "-60 -90 130 100", g, 1.2)

# ------------------------------------------------------------------------------------------- signs
g = part("cup", toned("M-34,-60 C-56,-62 -58,-34 -30,-28 L-28,-36 C-44,-40 -44,-52 -32,-50 Z", "#f0a930", [], 4) + toned("M34,-60 C56,-62 58,-34 30,-28 L28,-36 C44,-40 44,-52 32,-50 Z", "#c07a1c", [], 4)
         + toned("M-36,-68 L36,-68 C36,-40 26,-16 8,-12 L10,2 L-10,2 L-8,-12 C-26,-16 -36,-40 -36,-68 Z", "#ffcf4a", [("M8,-72 L44,-72 L44,8 L2,8 C14,-16 18,-46 8,-72 Z", "#d0891e")], 4.4, line("M-24,-58 C-24,-44 -20,-32 -14,-26", "#fff", 5)) + toned("M-24,2 L24,2 L28,20 L-28,20 Z", "#7a4e34", [("M6,0 L34,0 L34,24 L2,24 Z", "#553220")], 4) + shape(star(0, -44, 14, 5, .48), "#fff1d6", 3), "0,20")
g += part("star1", shape(star(0, 0, 26, 5, .5), "#ffcf4a", 4.6) + f'<path d="M0,-22 L6,-7 L23,-7 L9,3 L15,20 L0,10 Z" fill="#e0962a"/>' + line("M-9,-8 L-4,-9", "#fff", 4))
g += part("star0", shape(star(0, 0, 26, 5, .5), "#2a4a4e", 4.6) + f'<path d="{star(0, 0, 17, 5, .5)}" fill="#1d383c"/>')
g += part("hammer", '<g transform="rotate(35)">' + line("M0,26 L0,-10", INK, 14) + line("M0,26 L0,-10", "#c98a4e", 7) + toned("M-18,-26 L18,-26 L18,-8 L-18,-8 Z", "#c7d2de", [("M4,-30 L22,-30 L22,-4 L2,-4 Z", "#8494a6")], 4) + "</g>")
g += part("lock", line("M-10,-6 L-10,-14 C-10,-28 10,-28 10,-14 L10,-6", INK, 13) + line("M-10,-6 L-10,-14 C-10,-28 10,-28 10,-14 L10,-6", "#c7d2de", 6) + toned("M-18,-8 L18,-8 L16,20 L-16,20 Z", "#f0a930", [("M4,-10 L22,-10 L22,24 L0,24 Z", "#c07a1c")], 4) + oval(0, 4, 4, 5, INK))
g += part("curl", line("M-16,14 C-26,-8 -8,-26 12,-20", INK, 14) + shape("M8,-34 L30,-16 L6,-4 Z", INK, 8) + line("M-16,14 C-26,-8 -8,-26 12,-20", "#ffd76a", 7) + '<path d="M9,-30 L26,-16 L8,-8 Z" fill="#ffd76a"/>')
g += part("snowtop", toned("M-60,0 C-64,-12 -50,-20 -38,-15 C-30,-26 -10,-25 -4,-16 C6,-24 26,-24 32,-14 C46,-20 64,-12 60,0 C56,10 44,4 36,8 C26,14 18,2 8,6 C-2,12 -10,2 -22,6 C-34,14 -56,10 -60,0 Z", "#eefaf0", [("M-70,-2 C-30,2 30,0 70,-6 L70,16 L-70,16 Z", "#b0d4cc")], 4))
g += part("bigbroom", line("M0,0 L0,-150", INK, 12) + line("M0,0 L0,-150", "#c98a4e", 6))
svg("signs", "-70 -160 140 190", g, 1.2)
