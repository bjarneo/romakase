"""The outside of the Coffin: signs of the rooms, dirt, blood and chains. They take the place of parts of inside_side.py.
One room is 90 by 69 units, and 0, 0 is the middle of the room."""
from inside_dark import *
from inside_kit import *
from inside_lairs import head1, lair, more

FIRE = "#ffb45a"


def pane(x, y, w, h, n=0, c=FIRE):
    """A window with bad light behind it, and bars before it."""
    return nbox(x - 5, y - 5, w + 10, h + 10, "#4a4644", 2, 4, 4) + path(box(x, y, w, h, 1), c, 3.4) + f'<path d="M{x + w * .55:.0f},{y} H{x + w} V{y + h} H{x + w * .25:.0f} Z" fill="#6a2a14" opacity=".6"/>' + "".join(line(f"M{x + (i + 1) * w / (n + 1):.0f},{y - 2} V{y + h + 2}", INK, 5) + line(f"M{x + (i + 1) * w / (n + 1):.0f},{y - 2} V{y + h + 2}", "#6a6460", 2) for i in range(n)) + "".join(line(f"M{x + i},{y + h + 7} v{l}", "#17101a", 3, 'opacity=".7"') for i, l in ((3, 9), (w * .4, 14), (w * .7, 7), (w - 3, 11)))


# ---- the plates: seams, dents, rust that runs down, and holes that somebody closed badly
def wreck(seed):
    q = random.Random(seed)
    out = f'<g opacity=".55">' + "".join(path(f"M{x},{y} h{w} q-2,{h * .5:.0f} -{w * .3:.0f},{h * .4:.0f} q-{w * .15:.0f},{h} -{w * .35:.0f},{h * .2:.0f} q-{w * .1:.0f},{h * .8:.0f} -{w * .35:.0f},{h * .1:.0f} Z", "#5a3020") for x, y, w, h in ((q.randint(-42, -8), -34, q.randint(22, 36), q.randint(14, 30)), (q.randint(-10, 14), q.randint(4, 14), q.randint(18, 28), q.randint(14, 24)))) + "</g>"
    out += '<g opacity=".45">' + "".join(line(f"M{q.randint(-42, 42)},-33 v{q.randint(14, 50)}", "#1a1216", q.choice((2, 3, 5))) for _ in range(9)) + "</g>"
    x, y = q.randint(-30, 22), q.randint(-22, 16)
    return out + line(f"M{x},{y} q10,6 4,18 M{x + 14},{y + 2} l8,-6", INK, 2.2, 'opacity=".7"') + hole(q.randint(-38, 38), q.randint(-28, 28), 3) + staples(q.randint(-20, 14), 31, 4, 0, 6)


for i in range(3):
    more(f"sd_wall{i}", wreck(i + 4))
more("sd_nose", '<g opacity=".5">' + "".join(line(f"M{x},{y} v{l}", "#1a1216", w) for x, y, l, w in ((6, -34, 40, 4), (18, -33, 24, 3), (32, -30, 34, 5), (48, -22, 22, 3))) + path("M0,8 h40 q-4,18 -14,10 q-8,18 -26,8 Z", "#5a3020") + "</g>" + teeth(6, 20, 62, 8, 11, True, 5) + line("M4,20 Q40,26 72,18", INK, 4) + hole(30, 6, 4) + hole(42, 12, 3))
more("sd_tail", '<g opacity=".5">' + path("M-30,-10 q14,10 30,0 V20 q-14,10 -22,-4 Z", "#5a3020") + "</g>" + hole(-14, 14, 3))
more("sd_door", hole(8, -10, 3) + path("M-14,30 C-12,12 -4,18 0,8 C4,20 12,14 15,30 Z", BLOOD2, 0) + smear(-22, -6, 26, 9, BLOOD, .9, 12) + "".join(line(f"M{x},{y} v{l}", BLOOD, 3) for x, y, l in ((-12, 6, 12), (-7, 8, 7), (12, -4, 16))) + tally(-10, -20, 4, "#1a1216", 5, 9, 2))
more("sd_ramp", smear(10, 8, 26, 6, BLOOD, .9, 32) + blood(44, 30, 6, 3, BLOOD2))
lair("sd_hook", chain(0, 0, 5, 90 - 90, "#6a6460", 9) + at(0, 0, "") if False else line("M0,-4 V26", INK, 7) + line("M0,-4 V26", "#6a6460", 3, 'stroke-dasharray="5 3"') + at(0, 26, meathook(0, 0, .8)), "0,0")
lair("sd_bag", line("M0,-4 V10", INK, 6) + line("M0,-4 V10", "#6a6460", 2.4, 'stroke-dasharray="5 3"') + noir("M-6,10 H6 C13,16 12,44 6,54 H-6 C-12,44 -13,16 -6,10 Z", "#4a4640", 4, 5, line("M-10,20 H10 M-11,40 H11", INK, 3)) + blood(0, 50, 5, 4, BLOOD2), "0,0")

# ---- the signs of the rooms
lair("sr0", pane(-34, -14, 30, 22, 1) + scr(12, -12, 26, 20, "#a8b070", wave(17, 0, 16, 8, "#a8b070", 2, 2), "#4a4644") + line("M-32,-12 L-20,2 L-26,6", INK, 2))
lair("sr3", pane(-30, -18, 26, 26, 0) + path("M-30,-18 h13 q-1,8 -6,12 l2,8 l-9,8 Z", "#4a2426", 2.6) + board(6, -16, 34, 9, PLANK, 8) + board(6, -2, 34, 9, PLANK2, -7) + line("M10,-20 V14 M36,-20 V14", INK, 0))
lair("sr5", noir("M-30,-24 H30 V10 L0,30 L-30,10 Z", "#5c1a1e", 4.4, 6) + skull(0, -2, 1.25) + bolts([(-23, -17), (23, -17)], 2.4, "#8a8486"))
lair("sr12", noir("M-34,20 C-42,-12 -22,-20 -12,-20 C-2,-20 18,-12 10,20 Z", "#b0602e", 4.4, 6, line("M-36,8 H12", INK, 3)) + pipe("M-12,-20 V-26 H24 V-6 q-10,5 0,10 q10,5 0,10 v8", "#b0602e", 5, 3) + whisky(34, 24, .6, "#a85a1a", .6))
lair("sr13", pane(-36, -20, 72, 38, 2, "#b0402e") + "".join(line(d, INK, 6) for d in ("M-26,18 C-30,2 -18,0 -24,-12", "M-4,18 C-10,0 6,-2 0,-14", "M22,18 C14,4 30,0 22,-12")) + "".join(noir(f"M{x},{y} c8,4 7,12 0,14 c-7,-2 -8,-10 0,-14 Z", "#5a6a2e", 3, 2) for x, y in ((-24, -18), (0, -20), (22, -18))))
lair("sr14", at(0, 6, noir("M-26,-26 H26 V6 C24,20 8,26 0,30 C-8,26 -24,20 -26,6 Z", "#5a3a28", 4.4, 5)) + at(0, 4, head1))
lair("sr15", nbox(-34, -24, 68, 48, "#4a4644", 2, 4.4, 4) + path(box(-27, -17, 54, 34, 1), "#0c080e", 3.4) + "".join(oval(x, y, 3.4, 2.4, "#e0502a") for x, y in ((-12, -3), (-2, -3), (12, 7), (19, 7))) + "".join(line(f"M{x},-18 V18", INK, 7) + line(f"M{x},-18 V18", "#8a8486", 3) for x in (-20, -7, 6, 20)))
lair("sr16", noir("M-26,-24 H14 L6,4 H-18 Z", "#4a4340", 4.4, 5) + oval(-6, -24, 20, 5, "#ff9a3a", 3.4) + path("M14,-24 q12,4 10,22 V20 h-7 V-2 q0,-10 -9,-12 Z", "#ff8a2a", 3.4) + nbox(-6, 18, 44, 10, "#a87e34", 1, 4, 3))
lair("sr18", at(0, -6, path("M-38,-9 H12 V5 " + "".join(f"L{8 - i * 6},{5 if i % 2 else 12} " for i in range(8)) + "L-38,5 Z", "#b8bcc6", 4) + noir("M12,-15 H34 Q40,0 32,11 H12 Z", "#5a3422", 4.4, 4) + oval(24, -2, 4, 5, INK) + smear(-34, -5, 26, 8, BLOOD, .95)) + path("M-20,8 C-8,20 -12,31 -20,31 C-28,31 -32,20 -20,8 Z", BLOOD, 3.4) + line("M-24,22 q0,5 4,5", BLOOD3, 2.4))
lair("sr21", pane(-28, -4, 56, 22, 0) + jar(-14, 18, "#6a7a5a", "", 18, 14) + whisky(4, 18, .5, "#8a2a1a", .7) + skull(18, 12, .5) + path("M-40,-26 H40 V-10 L30,-4 L20,-12 L8,-3 L-4,-12 L-16,-3 L-28,-12 L-40,-5 Z", "#4a3a30", 4.4) + patch_(-20, -24, 14, 10, "#5c1a1e", 5) + hole(20, -18, 3))
lair("sr22", oval(0, 0, 24, 24, "#4a4644", 4.6) + oval(0, 0, 16, 16, "#1a1418", 3.4) + "".join(path(f"M{-r},{-r * .5} A{r},{r} 0 0,1 {r},{-r * .5}", "none", 3, "#a8b070") for r in (6, 11)) + line("M0,-2 V16", INK, 6) + line("M0,-2 V16", "#a8b070", 2.6) + bolts([(-20, 0), (20, 0), (0, -20), (0, 20)], 2, "#8a8486"))
lair("sr23", pane(-26, -20, 52, 32, 0, "#c98a3a") + "".join(line(f"M{x},-22 V14", INK, 8) + line(f"M{x},-22 V14", "#8a8486", 3.4) for x in (-16, 0, 16)) + "".join(line(f"M{x - 6},{y} h12 M{x - 6},{y + 4} h12 M{x - 6},{y + 8} h11", INK, 6) + line(f"M{x - 6},{y} h12 M{x - 6},{y + 4} h12 M{x - 6},{y + 8} h11", "#9a7460", 2.8) for x, y in ((-16, -4), (16, -6))) + tally(-22, 22, 11, "#17101a", 4, 9, 2))
lair("sr25", noir("M-36,-2 H36 L28,24 H-28 Z", "#6a4a38", 4.6, 6) + path("M-34,-2 q8,-7 17,0 t17,0 t17,0 t17,0 V6 H-34 Z", "#5a6a3e", 3.4) + skull(10, 0, .9) + line("M-22,-12 q-6,-6 0,-12 M-10,-12 q-6,-6 0,-12 M28,-12 q-6,-6 0,-12", "#8a8a78", 3))

# ---- on the roof
lair("st9", line("M0,2 V-10", INK, 10) + path(ring(0, -28, 20), "none", 10) + path(ring(0, -28, 20), "none", 4.4, "#6a5a4a") + oval(0, -28, 9, 9, "#ff8a3a", 4) + oval(-2, -30, 3, 3, "#ffe0a0"))
lair("st14", line("M0,2 V-18", INK, 9) + line("M0,2 V-18", "#5a3a28", 4) + at(0, -24, line("M-9,-8 C-26,-8 -28,-24 -18,-28 M9,-8 C26,-8 28,-24 18,-28", INK, 9) + line("M-9,-8 C-26,-8 -28,-24 -18,-28 M9,-8 C26,-8 28,-24 18,-28", BONE2, 4)) + skull(0, -26, 1.1))
lair("st25", pipe("M-18,2 V-20 q0,-10 10,-10 H8 V-20", "#6b4a34", 9) + pipe("M22,2 V-34", "#6b4a34", 8) + line("M14,-36 H30", INK, 7))
