"""The coast: Drowner Crab, Lung Drifter, Nail Urchin, Drowned Harpooner."""
from foe_kit import *

SHELL = ("#7c4438", "#38201f", "#c89078")
DROWNED = ("#7f9a90", "#38504e", "#c8dccc")
LUNG = ("#a85a66", "#54202e", "#eab0a8")


def crab():
    # It sits in the chest of a drowned one and carries his head as a hat.
    f = Foe(32, "pinch", 0.62, (0, -116), SHELL[0], view=(-170, -150, 340, 180))
    f.image("leg", tube("M0,0 C-20,-12 -34,-4 -36,10", SHELL, 9, 6) + path("M-42,6 L-30,6 L-38,28 Z", BONE[0], 5), 0, 0)
    for i, (x, ph) in enumerate(((-44, 0), (-34, 2.1), (-22, 4.2))):
        f.put("leg", "leg", x, -24 + i * 4, ph, .4, c=0xB8A8A8 if i == 0 else 0xFFFFFF)
        f.put("leg", "leg", -x, -24 + i * 4, ph + 2.6, .4, sx=-1, c=0xB8A8A8 if i == 0 else 0xFFFFFF)
    f.part("stalk", tube("M-26,-58 C-36,-70 -36,-80 -34,-88", MEAT, 6, 5), -26, -58, "sway", .08, .5)
    f.part("stalk2", tube("M26,-58 C36,-70 36,-80 34,-88", MEAT, 6, 5), 26, -58, "sway", .08, .5)
    f.eye(-34, -92, 11, "stalk", 4, .1, 0xFFC850)
    f.eye(34, -92, 11, "stalk2", 4, .1, 0xFFC850)
    f.part("body", at(0, -78, skull(0, 0, .82, -6, False, ("#a8b098", "#4e5a4c", "#d8e0c8"), seed=3)) + shape("M-64,-36 C-66,-58 -34,-66 0,-66 C34,-66 66,-58 64,-36 C58,-12 30,-6 0,-6 C-30,-6 -58,-12 -64,-36 Z", SHELL, 8, path(blob(-40, -46, 9, 2), SHELL[1]) + path(blob(42, -44, 10, 3), SHELL[1])) + "".join(line(f"M{s * 14},-58 C{s * 34},-54 {s * 50},-40 {s * 44},-20", INK, 10) + line(f"M{s * 14},-58 C{s * 34},-54 {s * 50},-40 {s * 44},-20", BONE[0], 4.5) for s in (-1, 1)) + line("M-60,-54 l-6,-10 M56,-56 l8,-8 M-48,-60 l-4,-12", "#5a7a50", 4), 0, -30, "breath", .04)
    f.part("mouth", maw("M-26,-40 C-8,-46 10,-46 26,-40 C28,-14 14,-4 0,-4 C-14,-4 -28,-14 -26,-40 Z", teeth(-26, -40, 26, -40, 7, 13, 3, 0, 2.4) + teeth(-18, -8, 18, -8, 5, -11, 5, 2, 2.4), 6), 0, -34, "mouth", .5, 0, "body")
    claw = tube("M0,0 C14,2 22,-8 26,-20", SHELL, 13, 6) + shape("M10,-30 C0,-56 20,-80 48,-78 L36,-66 L42,-60 L32,-54 L36,-46 L46,-54 L50,-48 L64,-62 C68,-36 50,-14 32,-14 C20,-14 12,-20 10,-30 Z", SHELL, 7, path(blob(44, -34, 12, 3), "#6a1420")) + drips((42, -48, 14))
    f.part("claw2", at(52, -40, claw), 52, -40, "arm", 3.1, .9)
    f.part("claw", at(-52, -40, claw, 0, -1.12, 1.12), -52, -40, "arm", 0, -.9)


def jelly():
    # Two lungs that did not need the rest.
    f = Foe(33, "jelly", 0.62, (0, -140), LUNG[0], view=(-110, -160, 220, 180))
    f.glow(0, -84, 100, 0x6AB8A0, .25)
    for i, (x, l) in enumerate(((-32, 58), (-12, 70), (10, 66), (32, 56))):
        if i in (1, 2):
            b = "".join(at(x + 3 * math.sin(k * 1.2 + i), -58 + k * l / 6, path("M-7,-4 L0,-7 L7,-4 L5,4 L-5,4 Z", BONE[0], 3.5)) for k in range(6)) if i == 1 else guts(x, -60, l, 1, GUT, 8, 3)
        else:
            d = f"M{x},-60 C{x - 12},{-60 + l * .35} {x + 12},{-60 + l * .6} {x - 2},{-60 + l}"
            b = line(d, INK, 13) + line(d, "#8a3040", 5.5) + path(f"M{x - 8},{-64 + l} L{x - 2},{-46 + l} L{x + 5},{-64 + l} Z", BONE[0], 4)
        f.part(f"arm{i}", b, x, -60, "tail", .22, 2.4 + i * .3)
    left = "M-4,-134 C-30,-140 -58,-108 -58,-74 C-58,-54 -44,-46 -30,-54 C-20,-46 -6,-50 -4,-64 Z"
    right = "M4,-134 C30,-140 58,-108 58,-74 C58,-54 44,-46 30,-54 C20,-46 6,-50 4,-64 Z"
    vein = lambda s: line(f"M{s * 6},-118 C{s * 20},-112 {s * 30},-96 {s * 34},-74 M{s * 20},-108 L{s * 40},-104 M{s * 28},-92 L{s * 14},-74 M{s * 33},-80 L{s * 48},-72", LUNG[1], 4)
    f.part("bell", tube("M0,-104 V-146", ("#c8b0a0", "#7a5a58", "#f0e0d0"), 12, 6) + line("M-6,-118 H6 M-6,-128 H6 M-6,-138 H6", "#7a5a58", 3) + flesh(left, LUNG, 7.5, vein(-1), 3, 5, (-50, -120, 40, 60)) + flesh(right, LUNG, 7.5, vein(1), 5, 5, (12, -120, 40, 60)) + line("M0,-116 V-62", INK, 5), 0, -70, "breath", .1)
    f.part("smile", maw("M-22,-76 C-8,-82 12,-82 26,-76 C28,-56 14,-48 2,-48 C-12,-48 -24,-58 -22,-76 Z", teeth(-22, -76, 26, -76, 7, 11, 5, 0, 2.2) + teeth(-14, -52, 18, -52, 5, -8, 7, 2, 2.2), 5.5), 2, -70, "fix", up="bell")
    f.eye(-16, -94, 12, "bell", 2, 0, 0xD8E8D8)
    f.eye(20, -94, 12, "bell", 2, 0, 0xD8E8D8)


def urchin():
    f = Foe(34, "urchin", 0.6, (0, -128), MEAT[0], view=(-90, -140, 180, 150))
    b = ""
    for i in range(16):
        a = i * math.pi / 8
        x, y = math.sin(a) * 34, -54 - math.cos(a) * 34
        b += nails((x, y, 34 + (i * 7 % 3) * 4, a * 57.3)) if i % 2 else at(x, y, path("M-7,4 L-3,-32 L4,-34 L8,4 Z", BONE[0], 5), a * 57.3)
    f.part("spikes", b, 0, -54, "fix")
    f.part("body", flesh(ring(0, -54, 42, 41), MEAT, 7.5, gash(-22, -40, 26, 70, 3) + line("M-34,-66 C-20,-78 -8,-82 4,-80", MEAT[1], 4), 8, 5, (-32, -84, 50, 50)), 0, -54, "breath", .04)
    f.part("mouth", maw("M-12,-46 C6,-40 26,-40 42,-47 C42,-20 26,-12 14,-12 C2,-12 -12,-24 -12,-46 Z", teeth(-12, -46, 42, -47, 7, 13, 6, 4, 2.4) + teeth(-4, -17, 34, -18, 6, -11, 4, 4, 2.4), 5.5), 14, -42, "mouth", .5, 0, "body")
    f.eye(0, -66, 13, "body", 4, .2)
    f.eye(28, -65, 12, "body", 4, .2)


def harpoon():
    # A whaler. The sea gave him back, but not all of him.
    c = DROWNED
    f = Foe(35, "harpoon", 0.74, (8, -140), c[0], view=(-120, -170, 250, 200))
    hole = shape("M-58,2 C-62,-14 -44,-22 -30,-20 C-14,-28 16,-28 32,-20 C48,-22 62,-12 58,2 C50,16 -50,16 -58,2 Z", ("#6a5a50", "#33292a", "#a89a88"), 7, path(blob(-36, 2, 9, 2), "#33292a") + path(blob(40, 0, 10, 3), "#6a1420")) + bone("M-52,-4 L-34,6", 6, 5) + skull(46, -10, .4, 20, False)
    f.part("hole", oval(0, -4, 44, 16, INK), 0, 0, "fix", keep=True)
    weed = lambda *q: "".join(line(f"M{x},{y} C{x - 6},{y + 8} {x + 5},{y + 14} {x - 2},{y + 24}", INK, 7) + line(f"M{x},{y} C{x - 6},{y + 8} {x + 5},{y + 14} {x - 2},{y + 24}", "#4a6a3c", 3.4) for x, y in q)
    f.part("low", shape("M-24,0 C-28,-24 -16,-34 -18,-56 L20,-60 C26,-36 16,-24 24,0 C10,8 -10,8 -24,0 Z", ("#4a4a44", "#24262a", "#8a9080"), 7, line("M-14,-50 L-12,-4 M10,-54 L8,-4", "#24262a", 4)) + chain(-22, -28, 24, -22, 3.4, r=6), 0, 0, "sway", .07, .2)
    f.part("neck", shape("M-24,-50 C-32,-72 -26,-90 -10,-98 L26,-98 C40,-82 34,-66 26,-50 C10,-44 -10,-44 -24,-50 Z", ("#4a4a44", "#24262a", "#8a9080"), 7, "") + ribs(6, -72, 20, 34, 4) + weed((-18, -80), (26, -66)), 0, -54, "sway", .09, .3, "low")
    f.part("fin", chain(-10, -106, -40, -78, 3.4, r=6) + hook(-42, -76, .55, 0, flip=-1), -8, -104, "tail", .2, 5, "neck")
    f.part("spear", line("M50,-104 L98,-104", INK, 14) + line("M50,-104 L98,-104", "#6a4a34", 5.5) + path("M88,-120 L122,-104 L88,-88 L96,-104 Z", STEEL[0], 6) + path("M104,-112 L122,-104 L104,-96 Z", BLOOD) + tube("M22,-88 C32,-84 44,-92 54,-102", c, 10, 5.5) + claw_hand(52, -103, .62, 0, c, n=3), 60, -104, "slideq", 26, 0, "neck")
    # He is old: a wet grey beard, and lines around the eyes.
    beard = shape("M-4,-104 C-4,-88 0,-78 -2,-62 L8,-70 L10,-50 L20,-66 L28,-44 L36,-64 L46,-50 L48,-72 L58,-64 C56,-80 62,-90 60,-104 Z", ("#a8b0a8", "#58645e", "#d8e0d0"), 6, line("M12,-78 L14,-62 M28,-74 L28,-56 M42,-78 L44,-62", "#58645e", 3))
    f.part("jaw", beard + shape("M2,-102 C18,-92 40,-92 56,-102 C56,-82 42,-74 28,-74 C12,-74 2,-86 2,-102 Z", c, 6) + teeth(8, -94, 52, -96, 7, -10, 4, 4, 2.2) + weed((14, -80), (34, -78)), 10, -100, "jaw", .4, 1, "neck")
    f.part("head", flesh("M-18,-106 C-22,-134 2,-146 24,-144 C48,-142 62,-126 58,-106 C48,-98 28,-98 10,-98 C-6,-98 -16,-100 -18,-106 Z", c, 7.5, path("M30,-112 L38,-112 L36,-102 L27,-102 Z", INK), 6, 3, (-10, -136, 26, 24)) + teeth(4, -100, 56, -102, 8, 10, 6, 2, 2.2) + path("M-26,-124 C-24,-152 6,-160 28,-156 C46,-152 56,-140 56,-128 C36,-138 0,-138 -26,-124 Z", "#3a3a34", 6.5) + weed((-16, -126), (-8, -132)) + line("M8,-107 C14,-104 22,-104 27,-107 M38,-106 C44,-104 50,-104 55,-107 M-10,-112 L-2,-108 M-12,-105 L-3,-103", c[1], 3), 4, -98, "head", .15, 2, "neck")
    f.eye(18, -121, 11, "head", 2, 0, 0xE0F0D8)
    f.eye(45, -120, 10, "head", 2, 0, 0xE0F0D8)
    f.part("rim", hole, 0, 0, "fix", keep=True)


def draw():
    crab()
    jelly()
    urchin()
    harpoon()
