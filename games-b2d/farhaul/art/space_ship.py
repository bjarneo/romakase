"""The ship from above: 9 hulls, 26 rooms and the parts that move. The front is on the right.

A room has a pitch of 60 by 54 units. A hull has two layers: `hull` takes the paint, so it is white and gray, and `trim` keeps its own colours.
"""
from space_kit import *
from space_raider import skull, spike, splash, chain, BONE, BONE2, BLOOD

CW, CH = 60, 54
PLATE, PLATE2 = "#f4f0e8", "#8c8680"
IRON, IRON2, IRON3 = "#8b93ad", "#565c7a", "#3a3d57"
GOLD, GOLD2 = "#ffc83b", "#c97a22"
GLASS, GLASS2 = "#a8efff", "#3b86c4"


def hull(p, i, wide, decks, body, inner=""):
    """The upper half of a hull. The code draws it two times, and it takes the paint. So it is white, gray and ink."""
    w, h = wide * CW, decks * CH
    out = path(body, PLATE2) + path(body, PLATE, 0, more='transform="translate(-7,0) scale(.985,.915)"')
    out += "".join(line(f"M{-w / 2 + CW * k},{-h / 2 - 60} V0", "#cdc7dc", 3) for k in range(0, wide + 1, 2))
    out += path(f"M{-w},{-h * .5 + 1} H{w} V{-h * .5 + 8} H{-w} Z", "#978eb0", 0, more='opacity=".6"') + inner
    out += rivets(row(-w / 2 + 14, -h / 2 - 9, w / 2 - 14, -h / 2 - 9, wide * 2), 2.4)
    p.add(f"hull{i}", clip("M-500,-300 H500 V0.8 H-500 Z", clip(body, out) + path(body, "none", 8)), "0,0")


def tyre(x, y, r=13):
    return oval(x, y, r, r, "#3a3348", 5) + oval(x, y, r * .45, r * .45, "#8b7f9c", 3.5) + shine(f"M{x - r * .7:.1f},{y - r * .2:.1f} C{x - r * .6:.1f},{y - r * .6:.1f} {x - r * .3:.1f},{y - r * .75:.1f} {x},{y - r * .75:.1f}", 2.5, .5)


def patch(x, y, turn=0, color="#d98c5f", dark="#8a4a34"):
    return at(x, y, cel(box(-13, -10, 26, 20, 3), color, dark, 3.5, -2, -3) + rivets([(-9, -6), (9, -6), (-9, 6), (9, 6)], 1.7), turn)


def bush(x, y, r=12):
    return cel(blob(int(x * 7 + y), r, 7, .18, 1, 1, x, y), "#6a6450", "#34302a", 4, -3, -3) + oval(x - r * .3, y - r * .3, 2.4, 2.4, "#ffb0d9") + oval(x + r * .3, y + r * .1, 2.4, 2.4, "#fff2a8")


def roof(x, y, w, h, color, dark, turn=0):
    """A small house from above."""
    b = cel(box(-w / 2, -h / 2, w, h, 3), color, dark, 4.5, 0, 0) + path(f"M{-w / 2},0 H{w / 2} V{h / 2} H{-w / 2} Z", dark) + line(f"M{-w / 2},0 H{w / 2}", INK, 3.5)
    b += "".join(line(f"M{-w / 2 + k},{-h / 2 + 3} v{h / 2 - 5}", dark, 2.5) + line(f"M{-w / 2 + k},{4} v{h / 2 - 7}", INK, 2.2, 'opacity=".4"') for k in range(8, int(w) - 3, 9))
    b += path(box(w * .12, -h * .36, 8, 8, 1), "#8b7f9c", 3) + path(box(-w / 2, -h / 2, w, h, 3), "none", 4.5)
    return at(x, y, b, turn)


def tower(x, y, r, color="#c9c3d8", dark="#7f779a", top="#d9483f", top2="#8f2438"):
    n = 10
    teeth = "".join(at(x, y, path(box(r - 5, -4, 9, 8, 1.5), color, 3.5), k * 360 / n) for k in range(n))
    return (teeth + cel(ring(x, y, r), color, dark, 5, -3, -3) + cel(ring(x, y, r * .68), top, top2, 4, -4, -4)
            + "".join(line(f"M{x},{y} L{x + r * .66 * math.cos(a):.1f},{y + r * .66 * math.sin(a):.1f}", top2, 2.5) for a in (0.4, 1.4, 2.5, 3.5, 4.6, 5.6)) + oval(x, y, 4, 4, GOLD, 3))


def hulls(p):
    # 0 Kettle, 1 Long Kettle, 2 Barge, 3 House Boat, 4 Freighter, 5 Manor, 6 Whale, 7 Castle, 8 Flying Town.
    hull(p, 0, 3, 2, "M-112,0 C-114,-52 -72,-84 -8,-84 C54,-84 104,-58 112,-22 C128,-20 140,-14 146,-8 C150,-4 150,4 146,8 C140,14 128,20 112,22 C104,58 54,84 -8,84 C-72,84 -114,52 -112,0 Z", shine("M-98,-20 C-92,-48 -70,-66 -44,-72", 6, .9))
    hull(p, 1, 4, 2, "M-138,0 C-140,-56 -112,-82 -60,-84 H62 C114,-84 142,-56 146,-20 C158,-18 168,-12 172,-7 C175,-3 175,3 172,7 C168,12 158,18 146,20 C142,56 114,84 62,84 H-60 C-112,82 -140,56 -138,0 Z", shine("M-124,-22 C-120,-50 -100,-68 -76,-74", 6, .9))
    hull(p, 2, 5, 2, "M-166,-62 L-150,-78 H132 L176,-58 C194,-44 200,-20 200,0 C200,20 194,44 176,58 L132,78 H-150 L-166,62 Z", shine("M-150,-66 H-60", 5, .9))
    hull(p, 3, 5, 3, "M-172,-86 C-168,-104 -150,-108 -134,-108 H92 C156,-108 204,-66 204,0 C204,66 156,108 92,108 H-134 C-150,108 -168,104 -172,86 Z")
    hull(p, 4, 6, 3, "M-200,-92 L-184,-106 H150 L196,-84 C232,-62 246,-30 246,0 C246,30 232,62 196,84 L150,106 H-184 L-200,92 Z")
    hull(p, 5, 7, 3, "M-230,-88 C-228,-104 -216,-108 -204,-108 H-150 C-146,-136 -86,-136 -82,-108 H-14 C-10,-136 50,-136 54,-108 H176 C228,-104 268,-56 270,0 C268,56 228,104 176,108 H-204 C-216,108 -228,104 -230,88 Z")
    hull(p, 6, 8, 3, "M-262,-70 C-240,-112 -180,-122 -120,-122 H120 C230,-122 306,-70 306,0 C306,70 230,122 120,122 H-120 C-180,122 -240,112 -262,70 Z", "".join(line(f"M{x},-104 V-114", "#978eb0", 5) for x in range(60, 180, 20)))
    hull(p, 7, 8, 4, "M-262,-128 H250 C286,-116 300,-60 300,0 C300,60 286,116 250,128 H-262 Z")
    hull(p, 8, 10, 4, "M-322,-130 C-290,-140 -240,-128 -200,-136 C-140,-146 -90,-128 -30,-138 C40,-148 110,-130 180,-140 C240,-146 300,-136 330,-110 C362,-80 376,-40 376,0 C376,40 362,80 330,110 C300,136 240,146 180,140 C110,130 40,148 -30,138 C-90,128 -140,146 -200,136 C-240,128 -290,140 -322,130 C-332,80 -332,-80 -322,-130 Z")


def decor(p):
    """What one sees on the hulls and beside them. The code puts these at their places."""
    p.add("d_handle", path("M0,-46 C-68,-60 -68,60 0,46", "none", 25) + path("M0,-46 C-68,-60 -68,60 0,46", "none", 15, "#5a3f4a") + path("M-12,-44 C-54,-44 -56,20 -36,34", "none", 4, "#a8746a"), "0,0")
    p.add("d_lid", path("M-52,6 C-32,-6 32,-6 52,6 L46,16 C28,6 -26,6 -46,16 Z", GOLD, 5) + shine("M-30,3 C-14,-1 10,-1 26,3", 2.5), "0,0")
    p.add("d_spout", path("M-20,-15 C-6,-13 6,-7 7,0 C6,7 -6,13 -20,15 Z", GOLD, 4.5) + oval(8, 0, 5, 7, INK), "0,0")
    p.add("d_band", cel("M-9,-10 H9 V10 H-9 Z", "#e89a5c", "#a35a34", 4.5, -2, -3) + rivets([(0, 0)], 2.6), "0,0")
    p.add("d_tyre", tyre(0, 0), "0,0")
    p.add("d_patch0", patch(0, 0), "0,0")
    p.add("d_patch1", patch(0, 0, 0, "#9fb0c9", "#55637f"), "0,0")
    p.add("d_block", cel(box(-20, -46, 40, 92, 8), IRON, IRON2, 6) + rivets([(-10, -34), (-10, 34), (6, -34), (6, 34)], 3), "0,0")
    p.add("d_pod", cel(box(-27, -16, 54, 32, 10), IRON, IRON2, 5) + shine("M-14,-9 H8", 3), "0,0")
    nose = "M-32,-66 C-12,-46 -4,-22 -4,0 C-4,22 -12,46 -32,66 L-44,58 C-28,40 -22,20 -22,0 C-22,-20 -28,-40 -44,-58 Z"
    p.add("d_nose", hazard(nose, -54, -70, 6, 70, 26, w=4.5), "0,0")
    p.add("d_porch", cel(box(-24, -58, 48, 116, 6), "#c98e60", "#7a4a34", 6, -3, -4) + "".join(line(f"M{x},-54 V54", "#7a4a34", 3) for x in (-14, -4, 6)) + path(box(-20, -16, 20, 32, 3), "#6fd98a", 4) + line("M-14,-10 V10 M-7,-10 V10", "#2f8a63", 3), "0,0")
    p.add("d_flowers", chain(-26, 0, 26, 0, 5) + skull(-12, 6, .42) + skull(10, 6, .42), "0,0")
    for k, (c, d) in enumerate((("#e0703f", "#8f3a2c"), ("#5b8def", "#30509c"), ("#ffc83b", "#b8702a"), ("#4fc79a", "#26735f"), ("#9fb0c9", "#55637f"))):
        p.add(f"d_crate{k}", cel(box(-28, -15, 56, 30, 3), c, d, 5, -3, -4) + "".join(line(f"M{x},-10 V10", d, 3) for x in (-18, -9, 0, 9, 18)), "0,0")
    p.add("d_bay", dome(0, 0, 24, 11, "#ffe9a8", "#c98a3c", 4.5) + line("M-8,-9 V9 M8,-9 V9", INK, 3), "0,0")
    p.add("d_bush", spike(0, 0, -90, .8, BONE) + spike(-6, 2, -125, .7, BONE) + spike(6, 2, -55, .7, BONE))
    blue, blue2 = "#6f86c4", "#3b4a86"
    p.add("d_tail", cel("M20,-30 C-16,-34 -36,-66 -72,-92 C-86,-100 -92,-88 -86,-76 C-74,-46 -66,-20 -66,0 C-66,20 -74,46 -86,76 C-92,88 -86,100 -72,92 C-36,66 -16,34 20,30 Z", blue, blue2, 7, -8, -8) + line("M-66,-70 C-48,-44 -26,-22 2,-12 M-66,70 C-48,44 -26,22 2,12", blue2, 5), "0,0")
    p.add("d_fin", cel("M20,14 C10,-32 -40,-60 -84,-58 C-98,-56 -96,-42 -84,-36 C-60,-24 -54,-4 -56,14 Z", blue, blue2, 7, 5, 6), "0,0")
    p.add("d_eye", oval(0, 0, 15, 15, "#241a1c", 5) + oval(0, 0, 8, 9, "#ff4a1c") + oval(1, -1, 3, 3.4, "#ffe0a0"))
    p.add("d_smile", "".join(path(f"M{-10 + 14 * math.cos(y / 52 * 1.35):.0f},{y - 8} l-17,8 l17,8 Z", BONE, 4) for y in range(-44, 45, 16)))
    for k, (c, d) in enumerate((("#d9483f", "#8f2438"), ("#5b8def", "#30509c"), ("#9c8cff", "#4f3f9c"), (GOLD, GOLD2))):
        p.add(f"d_tower{k}", tower(0, 0, 27, top=c, top2=d), "0,0")
    p.add("d_teeth", "".join(path(box(x - 9, -7, 18, 14, 2), "#c9c3d8", 4.5) for x in (-54, -18, 18, 54)), "0,0")
    p.add("d_gate", path("M-15,-34 H15 V34 H-15 Z", "#8a5a3c", 6) + line("M-6,-30 V30 M4,-30 V30", "#54301f", 4) + oval(10, 0, 4, 4, GOLD, 3), "0,0")
    for k in range(2):
        p.add(f"d_isle{k}", cel(blob((3, 11)[k], 50, 9, .12, 1.3, .8), "#6a6450", "#34302a", 6, -5, -6) + "".join(oval(x, y, 3, 2, "#a09468") for x, y in ((-30, -10), (10, 18), (34, -6), (-12, 22), (-46, 6))), "0,0")
    for k, (c, d) in enumerate((("#ff8a5c", "#a8432e"), ("#5b8def", "#30509c"), ("#ffc83b", "#b8702a"), ("#6fd98a", "#2f8a63"), ("#9c8cff", "#4f3f9c"))):
        p.add(f"d_house{k}", roof(0, 0, 40, 30, c, d), "0,0")
    p.add("d_lampr", lamp(0, 0, 6, "#ff8a5c"), "0,0")
    p.add("d_lampg", lamp(0, 0, 6, "#9be564"), "0,0")


# ---------------------------------------------------------------------------------------------- the rooms

def base(color, dark, d=None, inside="", w=5):
    d = d or box(-27, -24, 54, 48, 9)
    return path(d, "#1d1420", 0, more='opacity=".28" transform="translate(4,6)"') + cel(d, color, dark, w, -4, -5, None, inside)


def rooms(p):
    R = {}
    R[0] = base("#6a7396", "#434a6b", box(-28, -25, 56, 50, 16)) + dome(3, 0, 25, 20, GLASS, GLASS2, 5, path("M-20,-14 L-6,-14 L-6,14 L-20,14 Z", "#3a3d57") + oval(-3, 0, 11, 11, "#ff8a3d", 4) + oval(1, 0, 7, 8, "#ffe0b8", 3) + line("M12,-9 C17,-4 17,4 12,9", INK, 5)) + rivets([(-23, -18), (-23, 18)], 2.4)
    R[1] = base("#d97a3f", "#8f4028", box(-28, -23, 56, 46, 6)) + cel(box(-24, -16, 44, 32, 14), "#a9b2cb", "#626988", 5, -3, -5) + "".join(line(f"M{x},-14 V14", "#4a4f6d", 5) for x in (-12, 0, 12)) + shine("M-16,-10 H10", 3.5, .8) + oval(22, 0, 7, 9, "#ffb35c", 4) + oval(22, 0, 3, 5, "#fff3b0") + rivets([(-24, -19), (24, -19), (-24, 19), (24, 19)], 2)
    net = "".join(line(f"M{x},-20 L{x + 16},20 M{x + 16},-20 L{x},20", "#fff3dc", 2, 'opacity=".55"') for x in (-24, -8, 8))
    R[2] = base("#7a6a5c", "#4a3d3c", box(-28, -25, 56, 50, 5)) + cel(box(-23, -20, 22, 19, 3), "#d99a5c", "#94582f", 4, -2, -3) + cel(box(1, -20, 22, 24, 3), "#c98e60", "#7d4a30", 4, -2, -3) + cel(box(-23, 2, 26, 18, 3), "#e8b45c", "#a86a2c", 4, -2, -3) + cel(box(6, 7, 17, 13, 3), "#9fb0c9", "#55637f", 4, -2, -3) + line("M-12,-20 V-1 M12,-20 V4 M-10,2 V20", "#fff3dc", 3, 'opacity=".5"') + net
    R[3] = base("#5b8def", "#30509c") + path(box(-20, -16, 24, 20, 4), "#ffe9a8", 4.5) + line("M-8,-15 V3 M-19,-6 H3", INK, 3) + cel(box(-20, 8, 40, 10, 4), "#ffffff", "#c9c3e0", 3.5, 0, -2) + path("M-6,8 h8 v10 h-8 Z M10,8 h6 v10 h-6 Z", "#ff8fa3") + path(box(-20, 8, 40, 10, 4), "none", 3.5) + oval(15, -8, 6.5, 6.5, "#8b93ad", 4) + oval(15, -8, 2.5, 2.5, INK)
    R[4] = base("#ffc83b", "#b8702a") + "".join(path(f"M{x},-19 h12 v38 h-12 Z", "#8b6a3a", 3.5) + path(f"M{x},-19 h6 v38 h-6 Z", "#9be8ff") + path(f"M{x},-19 h12 v38 h-12 Z", "none", 3.5) for x in (-23, -9)) + gear(14, 6, 13, 8, "#c9d0e2", "#7a829e", 4) + line("M6,-18 L20,-10", INK, 8) + line("M6,-18 L20,-10", "#e0703f", 4)
    R[5] = base("#d9483f", "#8f2438", box(-28, -25, 56, 50, 4)) + path(ngon(0, 0, 19, 8, .39), "#4a2036", 4.5) + path(star(0, 0, 14, 6, 5), GOLD, 4) + "".join(cel(box(x, y, 6, 11, 3), "#ffe08a", "#c97a22", 3, -1, -1) for x in (-24, 18) for y in (-22, 11))
    R[6] = base("#4a6fc4", "#2a3f86", ring(0, 0, 27, 25)) + oval(0, 0, 19, 18, "#1f2f6a", 4) + "".join(at(0, 0, path(box(12, -4, 11, 8, 3), "#c9d6f2", 3.5), k * 60 + 30) for k in range(6)) + glow(0, 0, 18, "#9be8ff", .9) + oval(0, 0, 9, 9, "#bff3ff", 4) + oval(-3, -3, 3, 3, "#fff")
    R[7] = base("#8b93ad", "#565c7a", box(-28, -25, 56, 50, 8)) + cel(ring(0, 0, 21), "#e0703f", "#94392c", 5, -3, -4) + oval(0, 0, 14, 14, "#3a3348", 4) + rivets([(-23, -20), (23, -20), (-23, 20), (23, 20)], 2.6)
    R[8] = base("#9fb0c9", "#5a6784", box(-29, -26, 58, 52, 4), "", 6) + path(box(-22, -19, 44, 38, 3), "#b9c6dc", 5) + line("M-22,-19 L22,19 M22,-19 L-22,19", "#6f7f9e", 7) + line("M-22,-19 L22,19 M22,-19 L-22,19", "#d6dfee", 2.5) + rivets([(-24, -21), (24, -21), (-24, 21), (24, 21), (0, -21), (0, 21)], 3.6) + oval(0, 0, 8, 8, "#d6dfee", 4)
    R[9] = base("#5a4a9c", "#33286a", ngon(0, 0, 30, 6, 0, 27)) + oval(0, 0, 20, 18, "#231a4a", 4) + glow(0, 0, 20, "#c9b8ff", .8) + path(star(0, 0, 15, 5, 4, 0.0), "#e8dcff", 3.5) + oval(0, 0, 4.5, 4.5, "#fff") + "".join(oval(round(24 * math.cos(a), 1), round(21 * math.sin(a), 1), 3, 3, "#ffd24a", 2.5) for a in (.52, 1.57, 2.62, 3.67, 4.71, 5.76))
    R[10] = base("#4c9a6a", "#26604a") + path("M18,-19 H-4 C-26,-19 -26,19 -4,19 H18 V7 H-2 C-11,7 -11,-7 -2,-7 H18 Z", "#e0455a", 4.5) + path("M18,-19 h-9 v12 h9 Z M18,7 h-9 v12 h9 Z", "#ffffff", 4) + line("M20,-3 l5,3 l-5,3", "#d8ffe0", 3)
    R[11] = base("#4fc79a", "#26735f") + path(ngon(0, 0, 20, 8, .39), "#1f4a4a", 4) + path(ring(0, 0, 13), "none", 2, "#6ff0c0") + path(ring(0, 0, 6), "none", 2, "#6ff0c0") + rivets([(-22, -19), (22, -19), (-22, 19), (22, 19)], 2.4)
    aw = "".join(path(f"M{-26 + k * 9},8 h9 v12 c0,5 -9,5 -9,0 Z", "#ff6b6b" if k % 2 == 0 else "#fff6e6", 2.5) for k in range(6))
    R[12] = base("#8a6a4c", "#46301f") + cel(ring(-7, 0, 15), "#c07a3c", "#5e3414", 4.5, -3, -3) + line("M6,-6 C18,-16 24,-4 18,4 C12,10 22,18 14,20", INK, 7) + line("M6,-6 C18,-16 24,-4 18,4 C12,10 22,18 14,20", "#d89858", 3.4) + oval(-7, 0, 5, 5, "#241814", 3)
    plants = "".join(oval(x, y, r, r * .85, c, 2.5) for x, y, r, c in ((-12, -6, 9, "#3f9a5c"), (2, -10, 8, "#5fc46a"), (12, 0, 9, "#3f9a5c"), (-4, 6, 10, "#6fd06a"), (-14, 8, 6, "#8fe07a"), (10, 11, 7, "#5fc46a"))) + "".join(oval(x, y, 2.6, 2.6, c) for x, y, c in ((-10, -8, "#ff6b6b"), (4, -8, "#ffe08a"), (13, 2, "#ff8fa3"), (-2, 8, "#ff6b6b"), (8, 12, "#ffffff")))
    R[13] = base("#c9d6e8", "#7f8fae", ring(0, 0, 28, 25)) + dome(0, 0, 24, 21, "#d8ffe8", "#2f6a4a", 4.5, plants) + line("M0,-21 V21 M-24,0 H24", "#ffffff", 2.5, 'opacity=".55"')
    R[14] = base("#6a4a34", "#33221a") + skull(0, 4, .82) + line("M-22,-20 L22,-20", "#98a0a8", 4)
    R[15] = base("#7c6450", "#3c2c24") + path(box(-20, -17, 40, 34, 3), "#17100f", 4) + "".join(line(f"M{x},-17 V17", INK, 6) + line(f"M{x},-17 V17", "#98a0a8", 2.8) for x in (-13, -4, 5, 14)) + oval(-1, 4, 3, 2.4, "#ff4a1c") + oval(9, 4, 3, 2.4, "#ff4a1c")
    R[16] = base("#3f9a96", "#1f5a5e", ngon(0, 0, 30, 8, .39, 27)) + dome(0, 0, 20, 19, "#d6fff6", "#1d6a6e", 4.5, path("M-5,-13 H5 V-5 L13,11 H-13 L-5,-5 Z", "#eafffb", 3) + path("M-9,4 H9 L13,11 H-13 Z", "#ff9be0")) + "".join(lamp(round(26 * math.cos(a), 1), round(23 * math.sin(a), 1), 2.8, "#74f2d6", 2.5) for a in (.8, 2.35, 3.93, 5.5))
    R[17] = base("#ffd24a", "#b87a22", box(-28, -25, 56, 50, 5)) + hazard(box(-23, -20, 46, 40, 4), -23, -20, 23, 20, 14, w=4) + path(box(-16, -14, 32, 28, 4), "#3a3348", 4) + line("M0,-13 V13", "#6a5f7c", 4)
    R[18] = base("#a8a498", "#5c5850") + path(box(-20, -11, 40, 22, 4), "#4c6470", 4.5) + splash(2, 0, .74) + line("M-22,-19 H-4 M8,18 L22,12", "#d8dce0", 4)
    R[19] = base("#8fdcea", "#3f8fa8") + oval(0, 0, 21, 20, "#2a4a5c", 4.5) + "".join(line(f"M{x},-19 V19", "#4a7a8c", 2.5) for x in (-12, -4, 4, 12)) + rivets([(-23, -20), (23, -20), (-23, 20), (23, 20)], 2.4)
    R[20] = base("#a05fb8", "#5c2f76") + oval(-9, -4, 14, 14, "#2a1c33", 4.5) + oval(-9, -4, 9, 9, "#6a5f7c", 3) + oval(-9, -4, 4, 4, "#ffd24a", 2.5) + oval(15, 10, 8, 8, "#2a1c33", 4) + oval(15, 10, 3.4, 3.4, "#ffd24a", 2) + path("M10,-17 L20,-19 V-6 a4,3.4 0 1,1 -4,-3 V-13 L14,-12 V-4 a4,3.4 0 1,1 -4,-3 Z", "#fff", 2.5)
    aw = "".join(path(f"M{-27 + k * 9},-23 h9 v26 c0,6 -9,6 -9,0 Z", "#ff9be0" if k % 2 == 0 else "#fff6fb", 3) for k in range(6))
    R[21] = base("#4c3c34", "#241a18") + path(box(-21, -16, 42, 20, 2), "#120e10", 4) + "".join(path(box(x, -12, 8, 12, 1), c, 2.6) for x, c in ((-17, "#a86020"), (-5, "#5c6a40"), (7, "#8a2434"))) + skull(0, 15, .4)
    R[22] = base("#6a5fc4", "#3a3286", ring(0, 0, 28, 26)) + path(ring(0, 0, 21, 19), "#8c7bff", 4) + path("M-5,-19 H5 V4 H-5 Z", "#1f1a4a", 3.5) + cel(box(-5, -12, 34, 12, 4), "#e8dcff", "#9a8cd0", 4, -1, -3) + oval(29, -6, 4, 7, "#9be8ff", 3.5) + shine("M-15,-8 C-14,-13 -10,-15 -8,-15", 3)
    R[23] = base("#d98c5f", "#8f4a34") + "".join(path(box(x, -17, 17, 16, 3), "#ffe9a8", 4) + line(f"M{x + 8.5},-16 V-2 M{x + 1},-9 H{x + 16}", INK, 2.6) for x in (-21, 4)) + path(box(-13, 7, 26, 11, 2), "#6fd98a", 3.5) + line("M-7,12 H7", "#2f8a63", 3)
    R[24] = base("#a83a50", "#5e1a34", box(-28, -25, 56, 50, 4)) + path(box(-20, -17, 40, 34, 14), "#3a2338", 4.5) + hazard("M-28,-25 h56 v7 h-56 Z", -28, -25, 28, -18, 12) + hazard("M-28,18 h56 v7 h-56 Z", -28, 18, 28, 25, 12) + path(box(-28, -25, 56, 50, 4), "none", 5)
    R[25] = base("#f0ead8", "#b0a48c", box(-29, -26, 58, 52, 10)) + path(box(-22, -19, 44, 38, 9), "#3fb4d0", 4) + clip(box(-22, -19, 44, 38, 9), path("M-24,-20 C-10,-8 0,-24 24,-10 V-24 H-24 Z", "#2a86b0") + line("M-18,2 C-12,-3 -6,7 0,2 C6,-3 12,7 18,2 M-14,12 C-8,8 -2,16 4,12", "#d6f8ff", 3)) + path(ring(9, -3, 7), "none", 8.5) + path(ring(9, -3, 7), "none", 4.5, "#ff8fa3") + line("M-26,-8 h7 M-26,-1 h7", "#8b93ad", 3)
    for k, d in R.items():
        p.add(f"room{k}", d, "0,0")
    b = box(-27, -24, 54, 48, 6)
    p.add("room99", path(b, "#3a3550", 4.5) + clip(b, path("M-27,-24 H27 V-14 H-27 Z", "#2a2440") + line("M-27,-24 L27,24 M27,-24 L-27,24", INK, 10) + line("M-27,-24 L27,24 M27,-24 L-27,24", "#7a739a", 5)) + path(b, "none", 4.5) + oval(0, 0, 6, 6, "#a59cc4", 4), "0,0")
    # Parts that move.
    p.add("gun", path("M-6,-9 H34 V9 H-6 Z", INK, 5) + cel(box(4, -8, 30, 6, 2), "#c9d0e2", "#7a829e", 3, 0, -1) + cel(box(4, 2, 30, 6, 2), "#c9d0e2", "#7a829e", 3, 0, -1) + cel(ring(0, 0, 13), "#ff9a5c", "#b34a30", 5, -3, -3) + shine("M-7,-4 C-6,-7 -3,-8 0,-8", 3), "0,0")
    p.add("bigcannon", path(box(-22, -14, 92, 28, 8), INK) + cel(box(-20, -11, 66, 22, 7), "#c9d0e2", "#7a829e", 4.5, -2, -4) + cel(box(44, -14, 22, 28, 5), "#d9365a", "#7a1a3a", 5, -2, -4) + oval(66, 0, 5, 10, "#2a1c33", 4) + line("M-6,-10 V10 M10,-10 V10 M26,-10 V10", "#5a6080", 4) + shine("M-12,-6 H38", 3), "0,0")
    p.add("dish", path("M-3,-21 C13,-13 13,13 -3,21 C-7,10 -7,-10 -3,-21 Z", "#eafff6", 4.5) + path("M-3,-14 C6,-8 6,8 -3,14 Z", "#a8d8c8") + line("M-2,0 H15", INK, 6) + line("M-2,0 H15", "#ff8a5c", 2.6) + oval(16, 0, 4, 4, "#ff6b6b", 3), "0,0")
    p.add("fan", "".join(at(0, 0, path("M2,-3 C8,-12 18,-10 17,-2 C16,3 8,4 2,3 Z", "#dffaff", 3), k * 90) for k in range(4)) + oval(0, 0, 4.5, 4.5, "#ff8a5c", 3), "0,0")
    p.add("nozzle", path("M14,-10 H0 L-14,-16 V16 L0,10 H14 Z", INK, 5) + cel("M12,-9 H0 L-13,-14 V14 L0,9 H12 Z", "#8b93ad", "#4a4f6d", 0.1, 0, -5) + path("M-13,-14 L-7,-12 V12 L-13,14 Z", "#ff9a4a") + line("M2,-9 V9", INK, 3.5), "0,0")
    p.add("drone", cel(ring(0, 0, 13, 11), "#ffd24a", "#b87a22", 4.5, -3, -3) + oval(4, 0, 6, 5.5, "#2a1c33") + oval(5.5, 0, 2.6, 2.6, "#74f2d6") + "".join(path(box(x - 7, y - 3, 14, 6, 3), "#dffaff", 3, more='opacity=".85"') for x, y in ((-6, -15), (-6, 15))), "0,0")


def make(out):
    p = Page(out, "ship_hulls", "-400 -160 800 170", 0.6)
    hulls(p)
    p.save()
    p = Page(out, "ship_decor", "-110 -120 220 240", 0.66)
    decor(p)
    p.save()
    p = Page(out, "ship_rooms", "-80 -50 160 100", 0.9)
    rooms(p)
    p.save()
