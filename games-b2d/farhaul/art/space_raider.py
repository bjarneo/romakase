"""The raiders: people who cut up ships and the crews in them. Their ships are made of wrecks and bones. All look to the right.
Also the animals of space."""
from space_kit import *

STEEL, STEEL2 = "#9a9ea6", "#4c5058"
COP, COP2 = "#a8582c", "#552414"
GOLD, GOLD2 = "#c8902c", "#6c4414"
RED, RED2 = "#b02a24", "#561016"
SKIN, SKIN2 = "#a88468", "#5c4034"
BONE, BONE2 = "#d8c8a0", "#8a7450"
DARK, DARK2 = "#4a4648", "#201c20"
BLOOD = "#8e1420"
HOT = "#ff7a2a"


def skull(x, y, k=1.0, turn=0):
    """A skull from the front."""
    return at(x, y, cel("M-24,-2 C-28,-30 -14,-40 2,-40 C22,-40 30,-26 26,-4 L18,6 L17,18 H-13 L-14,6 Z", BONE, BONE2, 5, -4, -4) + oval(-9, -8, 7, 8, INK) + oval(12, -8, 7, 8, INK) + path("M1,-2 L-3,7 H5 Z", INK)
              + line("M-6,10 V17 M1,10 V17 M8,10 V17", INK, 2.6), turn, k)


def spike(x, y, turn, k=1.0, c=STEEL):
    return at(x, y, cel("M-4,-9 L34,0 L-4,9 Z", c, STEEL2, 4.5, -2, -3), turn, k)


def splash(x, y, k=1.0, turn=0):
    return at(x, y, path("M-22,-4 C-14,-18 2,-10 10,-16 C24,-16 18,-2 30,2 C22,12 12,4 6,14 C-4,20 -8,8 -18,12 C-26,8 -14,2 -22,-4 Z", BLOOD) + oval(36, 8, 3.4, 3, BLOOD) + oval(-30, 8, 2.8, 2.6, BLOOD), turn, k)


def chain(x0, y0, x1, y1, n):
    out = ""
    a = math.degrees(math.atan2(y1 - y0, x1 - x0))
    for i in range(n):
        f = (i + .5) / n
        out += at(round(x0 + (x1 - x0) * f, 1), round(y0 + (y1 - y0) * f, 1), path(ring(0, 0, 7, 4.4 if i % 2 else 2.4), "none", 6.5) + path(ring(0, 0, 7, 4.4 if i % 2 else 2.4), "none", 2.6, STEEL), a)
    return out


def corpse(x, y, k=1.0, turn=0, c="#7c5c3c", d="#3e2c20"):
    """A dead adult in a torn suit, seen from above."""
    limb = lambda q: line(q, INK, 17) + line(q, c, 9)
    return at(x, y, limb("M-8,-6 L-30,-20 L-46,-12") + limb("M-8,8 L-26,26 L-24,44") + limb("M26,-10 L38,-30 L58,-32") + limb("M26,12 L44,24") + cel("M-18,-14 C-4,-20 22,-20 32,-12 V14 C20,20 -6,20 -18,14 Z", c, d, 5, -3, -3)
              + cel(ring(46, 0, 14, 13), SKIN, SKIN2, 4.5, -3, -3) + line("M42,-7 l6,6 M48,-7 l-6,6 M42,3 l6,6 M48,3 l-6,6", INK, 2.4) + splash(6, 2, .7) + oval(48, 26, 5, 4, BLOOD, 2.6), turn, k)


def grump(x, y, k=1.0, hat="pot", skin=SKIN, skin2=SKIN2, beard="#3a2c2c"):
    """The head of a raider: a gas mask with red glasses, or a scarred face."""
    if hat == "crown":
        # Baron Clank: a heavy old face, half of it steel, and a crown of rifle rounds.
        b = cel("M-30,0 C-34,-30 -18,-40 2,-40 C24,-40 36,-26 32,0 C32,22 18,32 0,32 C-18,32 -29,20 -30,0 Z", SKIN, SKIN2, 5, -4, -3)
        b += path("M4,-39 C24,-38 36,-26 32,0 C32,20 20,31 6,32 C10,20 2,10 8,0 C2,-14 10,-24 4,-39 Z", STEEL, 4) + oval(19, -9, 8, 8, "#1c1216", 4) + oval(19, -9, 4.4, 4.4, "#ff3a1c")
        b += path("M-20,-10 C-16,-16 -6,-15 -3,-9 C-8,-4 -16,-5 -20,-10 Z", "#e0d4b4", 3) + oval(-11, -10, 3, 3, INK) + line("M-24,-20 L-2,-15", INK, 6) + path("M-18,14 C-6,8 16,8 24,14 C18,24 -10,26 -18,14 Z", "#2a0f12", 4)
        b += "".join(path(f"M{q},13 h6 v6 h-6 Z", GOLD if q % 2 else BONE, 1.8) for q in (-11, -4, 4, 11)) + line("M-24,-2 L-14,8", "#d89a80", 3)
        return at(x, y, b + "".join(cel(f"M{q},-34 V-54 L{q + 5},-66 L{q + 10},-54 V-34 Z", GOLD, GOLD2, 4, -2, -2) for q in (-30, -17, -4, 9, 22)) + path("M-34,-40 H36 V-28 C14,-36 -12,-36 -34,-28 Z", COP, 4.5), 0, k)
    b = cel("M-26,-2 C-28,-28 -14,-38 2,-38 C20,-38 30,-26 28,-2 C28,18 14,28 0,28 C-14,28 -25,18 -26,-2 Z", "#5c5044", "#2c2422", 5, -4, -3)
    b += oval(-9, -10, 10, 10, STEEL2, 4) + oval(15, -10, 9, 10, STEEL2, 4) + oval(-9, -10, 6, 6, "#ff4a20") + oval(15, -10, 5.4, 6, "#ff4a20") + oval(-11, -12, 2, 2, "#ffd890") + oval(13, -12, 2, 2, "#ffd890")
    b += cel(ring(4, 13, 13, 12), STEEL, STEEL2, 4.5, -3, -3) + line("M-2,8 H10 M-3,13 H11 M-2,18 H10", INK, 2.8) + line("M-24,-20 L-19,-28 M22,-26 L27,-18", BLOOD, 4)
    if hat == "funnel":
        b += "".join(spike(q, w, t, .8, BONE) for q, w, t in ((-20, -30, -130), (-6, -38, -105), (8, -39, -80), (22, -32, -52)))
    elif hat == "cap":
        b += path("M-28,-18 C-26,-44 -12,-46 2,-46 C18,-46 32,-42 31,-18 C14,-28 -12,-28 -28,-18 Z", RED2, 4.5) + skull(2, -30, .34)
    else:
        b += cel("M-30,-16 C-30,-44 -12,-50 2,-50 C20,-50 34,-42 33,-16 C14,-26 -12,-26 -30,-16 Z", STEEL, STEEL2, 5, -5, -3) + line("M-8,-46 L-2,-32 L4,-38", INK, 2.6)
    return at(x, y, b, 0, k)


def engine(x, y, k=1.0, turn=0):
    return at(x, y, path("M20,-13 H0 L-18,-19 V19 L0,13 H20 Z", INK, 6) + cel("M18,-12 H0 L-17,-17 V17 L0,12 H18 Z", "#6c645c", "#2c2828", 0.1, 0, -6) + path("M-17,-17 L-9,-14 V14 L-17,17 Z", HOT) + line("M4,-12 V12", INK, 4), turn, k)


def patchwork(pieces):
    """Plates over each other: points, color."""
    return "".join(path(d, c, 5) for d, c in pieces) 


def raiders(p):
    # 0 Scavenger: a saw frame around a cockpit, with bones tied to it.
    p.add("r0", engine(-58, -24) + engine(-58, 24) + "".join(spike(54 * math.cos(math.radians(a)), 50 * math.sin(math.radians(a)), a, 1.0) for a in (-75, -45, -18, 18, 45, 75))
          + cel("M-56,-30 L-30,-54 L20,-56 L56,-30 L62,0 L54,32 L18,56 L-32,52 L-58,28 Z", COP, COP2, 7, -7, -7, "#d89060") + path("M-30,-54 L20,-56 L6,-30 L-34,-30 Z", STEEL, 5) + path("M18,56 L54,32 L36,22 L2,34 Z", STEEL2, 5)
          + line("M-52,8 L-20,14 M30,-42 L46,-26", INK, 3.4) + oval(-2, 0, 27, 27, "#1c181c", 5) + grump(-4, 8, .78, "funnel") + at(-34, 34, line("M-16,0 H16", INK, 13) + line("M-16,0 H16", BONE, 7), 30) + splash(34, -10, .6))
    # 1 Leech: a fat tank that spits acid.
    p.add("r1", engine(-98, -20) + engine(-98, 20) + cel("M-92,0 C-92,-46 -66,-54 -36,-54 H40 C66,-54 78,-40 82,-22 L104,-14 V14 L82,22 C78,40 66,54 40,54 H-36 C-66,54 -92,46 -92,0 Z", "#5c6438", "#2a3018", 7.5, -6, -7, "#a8b070")
          + path("M-64,-34 H34 C50,-34 58,-22 58,0 C58,22 50,34 34,34 H-64 C-74,14 -74,-14 -64,-34 Z", "#1a2010", 6) + path("M-58,-6 C-40,-20 -20,4 0,-8 C20,-20 40,0 54,-4 C54,20 46,29 34,29 H-60 C-66,16 -64,4 -58,-6 Z", "#98c02c")
          + "".join(oval(x, y, r, r, "#d0f060", 2) for x, y, r in ((-40, 12, 6), (-16, 18, 4), (24, 14, 6), (40, 8, 4))) + corpse(-22, 6, .62, 12) + line("M-30,-54 V54 M14,-54 V54", INK, 6) + line("M-30,-52 V52 M14,-52 V52", STEEL, 2.6)
          + "".join(path(f"M96,{y} l16,{d} l-10,{-d * .2} Z", BONE, 3) for y, d in ((-14, 4), (-4, 2), (8, -2), (16, -4))) + grump(66, 0, .5, "pot"))
    # 2 Screamer: horns that scream with recorded voices.
    horn = lambda y, k, c, d: at(0, y, cel("M-30,-9 L20,-14 C44,-18 56,-30 74,-36 V36 C56,30 44,18 20,14 L-30,9 Z", c, d, 6, -4, -5) + oval(74, 0, 9, 36, "#1c1014", 5) + path("M72,-20 C80,-10 80,10 72,20 C68,8 68,-8 72,-20 Z", BLOOD), 0, k)
    p.add("r2", engine(-80, 0, 1.1) + horn(-36, .74, STEEL, STEEL2) + horn(36, .74, STEEL, STEEL2) + horn(0, 1.0, GOLD, GOLD2) + cel("M-74,-30 L-20,-44 L4,-28 V28 L-20,44 L-74,30 Z", DARK, DARK2, 7, -6, -6, "#98908c") + grump(-34, 6, .84, "cap") + chain(-70, -34, -20, -56, 5) + skull(-66, 32, .5, 20))
    # 3 Torch Rat: two flame tanks and a long pipe.
    p.add("r3", engine(-76, 0, 1.1) + "".join(cel(box(-66, y, 84, 34, 14), RED, RED2, 6.5, -4, -6, "#f08060") + line(f"M-40,{y + 2} V{y + 32} M-10,{y + 2} V{y + 32}", INK, 4) for y in (-56, 22)) + cel("M-50,-26 H34 L52,-12 V12 L34,26 H-50 Z", STEEL, STEEL2, 6.5, -5, -5, "#e0e0dc")
          + cel(box(44, -10, 48, 20, 3), DARK, DARK2, 6, -2, -4) + oval(93, 0, 5, 10, HOT, 4) + "".join(oval(x, 0, 3, 4, INK) for x in (58, 70, 82)) + line("M8,-40 C28,-42 36,-30 40,-14 M8,40 C28,42 36,30 40,14", INK, 9) + line("M8,-40 C28,-42 36,-30 40,-14 M8,40 C28,42 36,30 40,14", COP, 4)
          + grump(-14, 6, .8, "funnel") + path("M58,-10 C70,-16 84,-14 92,-10 V-4 C80,-8 70,-6 58,-4 Z", "#17120f"))
    # 4 Sawblade: it turns and turns.
    teeth = "".join(at(0, 0, path("M54,-14 L80,4 L54,14 Z", STEEL, 5), a) for a in range(0, 360, 30))
    p.add("r4", teeth + cel(ring(0, 0, 60), STEEL, STEEL2, 7.5, -6, -7, "#e8e8e4") + path(ring(0, 0, 42), "none", 4) + "".join(at(0, 0, splash(62, 0, .7), a) for a in (10, 100, 160, 250, 310)) + "".join(at(0, 0, oval(50, 0, 5, 5, INK), a) for a in range(15, 360, 60)) + oval(0, 0, 31, 31, "#1c181c", 6) + skull(-1, 8, .9))
    # 5 Cannibal: a kitchen on engines, with what is left of the last crew.
    p.add("r5", engine(-70, -26) + engine(-70, 26) + "".join(spike(x, y, t, 1.0, BONE) for x, y, t in ((60, -34, -20), (66, -12, -8), (66, 12, 8), (60, 34, 20))) + cel("M-64,-48 L44,-56 L66,-34 V34 L44,56 L-64,48 Z", "#6a4a38", "#33221c", 7.5, -8, -7, "#b08a6a") + path(box(-50, -36, 60, 72, 4), "#1c1416", 5.5)
          + corpse(-22, 0, .62, 90, "#8a6a4c", "#4a3424") + "".join(line(f"M{x},-34 V34", INK, 5) + line(f"M{x},-34 V34", STEEL, 2) for x in (-36, -20, -4)) + grump(36, 6, .74, "cap") + skull(-58, -52, .5, -20) + skull(-34, -56, .5) + skull(-56, 60, .5, 10) + splash(20, 40, .8))
    # 6 Grave Robber: it drags in what floats around.
    claw = lambda s: line(f"M40,{s * 26} C70,{s * 60} 104,{s * 56} 118,{s * 22}", INK, 18) + line(f"M40,{s * 26} C70,{s * 60} 104,{s * 56} 118,{s * 22}", STEEL, 9) + path(f"M108,{s * 30} L126,{s * 26} L122,{s * 2} Z", STEEL2, 5)
    p.add("r6", engine(-86, 0, 1.2) + claw(-1) + claw(1) + chain(-20, -48, -90, -52, 7) + corpse(-116, -50, .5, 170) + chain(-20, 48, -84, 54, 6) + at(-104, 56, cel(box(-18, -10, 36, 20, 3), "#5c4028", "#2c1c14", 5, -2, -3) + line("M-10,-9 V9 M6,-9 V9", INK, 3), 12)
          + cel("M-74,-34 L-20,-50 H30 L60,-24 V24 L30,50 H-20 L-74,34 Z", "#54606a", "#262c34", 7.5, -7, -7, "#a0b0b8") + path("M-20,-50 H30 L18,-28 H-26 Z", COP, 5) + oval(58, 0, 13, 20, "#101418", 5) + oval(60, 0, 6, 12, "#70e0c0") + grump(-6, 6, .9, "pot"))
    # 7 Meat Grinder: straight ahead, with teeth.
    fangs = "".join(at(64, 0, path("M34,-12 L66,0 L34,12 Z", STEEL, 5), a) for a in range(-90, 91, 30))
    p.add("r7", engine(-84, -24, 1.15) + engine(-84, 24, 1.15) + fangs + cel(ring(64, 0, 42, 48), STEEL, STEEL2, 7, -5, -6) + oval(70, 0, 28, 33, "#24080c", 5) + "".join(at(70, 0, path("M8,-6 L30,0 L8,6 Z", BONE, 3), a) for a in range(0, 360, 40)) + splash(88, -20, .9, 40) + splash(84, 26, .9, -20)
          + cel("M-80,-46 L20,-52 L36,-30 V30 L20,52 L-80,46 Z", COP, COP2, 7.5, -7, -7, "#d89060") + hazard("M8,-46 H28 V46 H8 Z", 6, -46, 30, 46, 18, w=4.5) + grump(-32, 6, .86, "pot") + "".join(spike(x, s * 50, s * 100, .9) for x in (-64, -36, -8) for s in (-1, 1)))
    # 8 Bulwark: nothing goes through its shield from the front.
    p.add("r8", engine(-92, 0, 1.0) + line("M-60,-16 H40 M-60,16 H40", INK, 15) + line("M-60,-16 H40 M-60,16 H40", STEEL2, 7) + cel(ring(-52, 0, 34, 32), DARK, DARK2, 7, -5, -6, "#98908c") + grump(-54, 8, .8, "funnel")
          + cel("M10,-92 L46,-78 L72,-40 L80,0 L72,40 L46,78 L10,92 L4,58 L18,30 V-30 L4,-58 Z", STEEL, STEEL2, 7.5, -7, -7, "#e8e8e4", "".join(line(f"M10,{y} H90", INK, 4) for y in (-48, -16, 16, 48)) + path("M20,-90 L56,-70 L50,-50 L14,-60 Z", COP) + path("M20,50 H80 V74 H20 Z", RED2))
          + skull(48, 8, 1.05) + "".join(oval(x, y, 4, 4, INK) for x, y in ((30, -36), (60, -44), (34, 44), (66, 30))) + splash(40, -66, .8, 50))
    # 9 Butcher Barge: hooks live in it.
    hook = lambda x, y: at(x, y, line("M0,-22 V6 C0,20 -18,20 -18,6", INK, 10) + line("M0,-22 V6 C0,20 -18,20 -18,6", STEEL, 4.4))
    p.add("r9", engine(-100, -34, 1.2) + engine(-100, 34, 1.2) + cel("M-88,-76 H70 L96,-52 V52 L70,76 H-88 Z", "#5c3830", "#2a1816", 8, -8, -8, "#a8786a") + path(box(-74, -62, 66, 124, 4), "#170f12", 5.5) + path(box(2, -62, 66, 124, 4), "#170f12", 5.5) + corpse(-40, -26, .58, 80) + corpse(-38, 40, .5, 96, "#5c6c7c", "#2c3440")
          + "".join(hook(x, y) for x, y in ((24, -32), (52, -32), (24, 22), (52, 22))) + skull(82, 8, .72) + "".join(spike(94, y, 0, 1.0) for y in (-44, 44)) + splash(-2, 56, 1.0) + splash(-60, -66, .8))
    # 10 Meat Hook: small and quick.
    shape = "M-46,-5 H2 C10,-24 40,-28 54,-6 L58,2 L44,2 C38,-10 22,-10 18,2 C16,8 10,6 4,5 H-46 C-54,5 -54,-5 -46,-5 Z"
    p.add("r10", path(shape, INK, 9) + cel(shape, STEEL, STEEL2, 0.1, -1, -4) + path("M34,-20 C44,-20 52,-10 57,1 L46,1 C44,-8 40,-12 34,-13 Z", BLOOD) + chain(-50, 0, -84, 4, 4))


def guards(p):
    """One large raider ship for each sun."""
    # 20 The Cauldron: a pot in which they boil what they catch.
    bubbles = "".join(oval(x, y, r, r * .92, c, 5) for x, y, r, c in ((-72, -56, 20, "#c03a28"), (40, -92, 16, "#c03a28"), (86, 20, 18, "#d85a34"), (-96, 30, 14, "#d85a34"), (30, 92, 18, "#c03a28"), (-40, 98, 13, "#d85a34")))
    p.add("g0", engine(-196, -60, 2) + engine(-196, 60, 2) + "".join(at(0, 0, spike(158, 0, 0, 2.0), a) for a in range(0, 360, 30)) + cel(ring(0, 0, 168), DARK, DARK2, 12, -14, -14, "#98908c") + "".join(at(0, 0, oval(154, 0, 6, 6, STEEL, 4), a) for a in range(15, 360, 30))
          + oval(0, 0, 138, 138, "#1c0a0c", 9) + cel(ring(0, 0, 126), "#8a1c1c", "#4c0a10", 5, -10, -12) + bubbles + corpse(-60, 66, 1.0, 40) + corpse(70, -56, .95, 200, "#5c6c7c", "#2c3440") + skull(94, 62, .9, 20) + skull(-104, -18, .8, -30)
          + cel(ring(0, 0, 62), STEEL, STEEL2, 8, -7, -7) + grump(0, 14, 1.6, "pot"))
    p.add("g0_arm", path("M0,-9 H150 V9 H0 Z", INK, 9) + path("M0,-7 H150 V7 H0 Z", STEEL2) + splash(110, 0, 1.0) + path("M144,-10 C150,-54 214,-52 222,-6 L228,14 L204,8 C200,-22 170,-24 166,4 L144,10 Z", STEEL, 9) + path("M196,-36 C214,-26 220,-10 224,8 L206,5 C204,-10 202,-22 196,-36 Z", BLOOD) + cel(ring(0, 0, 16), RED, RED2, 6, -3, -3), "0,0")
    # 21 The Blast Furnace.
    vent = lambda x, y: oval(x, y, 42, 42, "#17120f", 7) + oval(x, y, 30, 30, "#ff6a1c") + oval(x, y, 16, 16, "#ffd070") + line(f"M{x - 34},{y - 14} H{x + 34} M{x - 38},{y + 2} H{x + 38} M{x - 34},{y + 18} H{x + 34}", INK, 8)
    p.add("g1", engine(-206, -90, 2) + engine(-206, 0, 2) + engine(-206, 90, 2) + "".join(cel(box(-150, y, 44, 70, 4), DARK, DARK2, 8, -4, -5) + oval(-128, y + 35, 13, 24, "#0e0a0c", 4) for y in (-216, 146)) + cel("M-180,-140 L-150,-166 H110 L150,-130 V130 L110,166 H-150 L-180,140 Z", "#544a48", "#241e20", 11, -14, -14, "#a89c94")
          + path("M-150,-166 H-30 L-50,-120 H-176 Z", COP, 6) + path("M20,166 H110 L150,130 L60,112 Z", COP2, 6) + vent(-104, -78) + vent(-104, 78) + vent(4, -96) + vent(4, 96) + skull(-104, 6, 1.1)
          + cel("M66,-100 L150,-90 H200 L216,-60 V60 L200,90 H150 L66,100 Z", STEEL, STEEL2, 9, -8, -8, "#e8e8e4") + path("M112,-66 H206 V66 H112 Z", "#1a0a08", 7) + "".join(path(f"M206,{y - 11} L176,{y} L206,{y + 11} Z M112,{y - 2} L140,{y + 9} L112,{y + 20} Z", BONE, 4) for y in (-50, -26, -2, 22, 46)) + oval(150, 0, 18, 44, "#ff7a2a") + grump(34, 12, 1.4, "funnel") + splash(120, 84, 1.4))
    # 22 One of the two Bleeding Twins: a surgery that flies, with saws and bags of blood.
    p.add("g2", engine(-162, -34, 1.7) + engine(-162, 34, 1.7) + "".join(line(f"M60,{s * 70} C110,{s * 120} 160,{s * 110} 178,{s * 64}", INK, 22) + line(f"M60,{s * 70} C110,{s * 120} 160,{s * 110} 178,{s * 64}", STEEL, 11) + at(184, s * 50, "".join(path(f"M{18 * math.cos(q):.0f},{18 * math.sin(q):.0f} L{33 * math.cos(q + .2):.0f},{33 * math.sin(q + .2):.0f} L{18 * math.cos(q + .5):.0f},{18 * math.sin(q + .5):.0f} Z", STEEL, 3) for q in [i / 10 * math.tau for i in range(10)]) + cel(ring(0, 0, 21), STEEL, STEEL2, 5, -3, -3) + splash(4, 2, .6)) for s in (-1, 1))
          + cel("M-150,0 C-150,-70 -116,-90 -64,-90 H70 C126,-86 150,-44 156,0 C150,44 126,86 70,90 H-64 C-116,90 -150,70 -150,0 Z", "#b0a898", "#5c544c", 10, -10, -11, "#f4f0e4") + path(box(-112, -56, 120, 112, 8), "#241418", 8) + corpse(-60, 0, 1.0, 8, "#9a7a5c", "#5c4434") + line("M-100,-30 H-6 M-100,34 H-6", INK, 8) + line("M-100,-30 H-6 M-100,34 H-6", "#7c5c34", 4)
          + "".join(cel(box(x, y, 26, 36, 8), "#a81828", "#50080f", 5, -3, -4, "#f08070") for x, y in ((22, -74), (54, -70), (22, 40), (54, 36))) + grump(76, 6, 1.25, "pot", beard="#fff") + splash(-90, 62, 1.6) + splash(20, -20, 1.2, 60))
    # 23 The Dirge: an organ of horns with voices in it.
    pipes = "".join(cel(box(-176 - abs(y) * .2, y - 13, 126, 26, 5), STEEL if i % 2 else COP, STEEL2 if i % 2 else COP2, 7, -3, -5) + path(box(-166 - abs(y) * .2, y - 6, 16, 12, 2), "#17100f") for i, y in enumerate((-126, -96, -66, 66, 96, 126)))
    p.add("g3", engine(-196, 0, 2.2) + pipes + cel("M112,-168 C80,-130 40,-112 -40,-106 C-116,-100 -160,-60 -160,0 C-160,60 -116,100 -40,106 C40,112 80,130 112,168 C132,172 146,158 138,140 V-140 C146,-158 132,-172 112,-168 Z", GOLD, GOLD2, 11, -14, -16, "#f0d090")
          + line("M44,-116 C58,-50 58,50 44,116 M20,-112 C34,-50 34,50 20,112", GOLD2, 7) + oval(124, 0, 26, 142, "#1c0a0c", 9) + "".join(path(f"M{140 - abs(y) * .06:.0f},{y - 13} L108,{y} L{140 - abs(y) * .06:.0f},{y + 13} Z", BONE, 4) for y in range(-112, 113, 28)) + path("M26,-60 L38,-20 L22,10 L36,50", "none", 6) + skull(-56, 14, 2.1) + chain(-150, -70, -40, -112, 8) + splash(84, 112, 1.6) + splash(-110, 62, 1.2))
    p.add("g3_arm", line("M0,0 H64", INK, 24) + line("M0,0 H64", STEEL2, 12) + "".join(at(84, 0, spike(28, 0, 0, 1.2), a) for a in range(0, 360, 60)) + cel(ring(84, 0, 32), DARK, DARK2, 9, -6, -6, "#a8a09c") + splash(90, 6, .9), "0,0")
    # 24 Madam Morgue: a cold ship with drawers, and somebody in each.
    drawers = "".join(path(box(x, y, 66, 58, 4), "#2c4454", 6) + corpse(x + 28, y + 30, .56, 90, c, d) + line(f"M{x + 20},{y + 4} H{x + 46}", STEEL, 5) for x, y, c, d in ((-160, -112, "#8aa4b0", "#4c6470"), (-84, -112, "#7c8c98", "#44525c"), (-160, 54, "#7c8c98", "#44525c"), (-84, 54, "#8aa4b0", "#4c6470")))
    p.add("g4", engine(-210, -70, 2) + engine(-210, 70, 2) + cel("M-190,-120 L-170,-140 H110 L152,-100 V100 L110,140 H-170 L-190,120 Z", "#90a8b4", "#465c68", 11, -14, -14, "#f0fcff") + drawers + path(box(8, -116, 96, 232, 6), "#1a2a34", 7) + "".join(path(f"M{x},-116 l10,40 l10,-40 Z M{x + 6},116 l9,-32 l9,32 Z", "#d8f0fa", 4) for x in (12, 40, 70)) + skull(54, 24, 2.2)
          + oval(34, 8, 8, 9, "#70d8ff") + oval(80, 8, 8, 9, "#70d8ff") + "".join(spike(148, y, 0, 1.9, "#d8f0fa") for y in (-76, -38, 38, 76)) + line("M-176,-4 H-6", INK, 6))
    p.add("g4_arm", cel("M0,-128 L30,-116 L38,0 L30,116 L0,128 Z", "#90a8b4", "#465c68", 10, -5, -8, "#f0fcff") + cel(box(-14, -40, 18, 80, 3), STEEL, STEEL2, 6, -2, -4) + "".join(path(f"M34,{y - 11} L62,{y} L34,{y + 11} Z", "#d8f0fa", 4.5) for y in (-84, -42, 0, 42, 84)) + splash(18, 60, 1.0, 90), "0,0")
    # 25 The throne of Baron Clank, on the skulls of his debtors.
    spikes = "".join(at(0, 0, cel("M150,-30 L236,0 L150,30 Z", STEEL, STEEL2, 9, -4, -6), a) for a in (-150, -120, -90, -62, 62, 90, 120, 150))
    p.add("g5", engine(-216, -56, 2.4) + engine(-216, 56, 2.4) + spikes + cel(ring(0, 0, 178), DARK, DARK2, 12, -14, -14, "#b09878") + "".join(at(0, 0, path(box(146, -15, 26, 30, 3), COP, 6), a) for a in range(15, 360, 30)) + oval(0, 0, 136, 136, "#1c0f10", 9)
          + "".join(skull(110 * math.cos(q), 110 * math.sin(q) + 5, .92, math.degrees(q) * .12) for q in [i / 12 * math.tau for i in range(12)]) + cel(ring(0, 0, 84), RED, RED2, 8, -8, -8, "#e07060") + grump(-2, 24, 1.9, "crown")
          + cel("M176,-46 H236 L250,-30 V30 L236,46 H176 Z", STEEL, STEEL2, 9, -5, -6) + path("M206,-24 H252 V24 H206 Z", "#170f12", 6) + oval(238, 0, 8, 17, HOT) + splash(-120, 100, 2.0) + chain(-150, -92, -60, -150, 7))
    p.add("g5_arm", path("M-20,-7 L104,-4 L120,0 L104,4 L-20,7 Z", INK, 7) + path("M-16,-4 L102,-2 L110,0 L102,2 L-16,4 Z", "#ff5a2a"), "0,0")


def animals(p):
    p.add("jelly", cel("M34,-54 C78,-46 92,-22 92,0 C92,22 78,46 34,54 C24,46 34,34 24,26 C32,14 22,8 28,0 C22,-8 32,-14 24,-26 C34,-34 24,-46 34,-54 Z", "#8a4a6c", "#401c34", 7, -6, -6, "#e0a0b8") + skull(58, 6, .8, 90)
          + "".join(line(f"M28,{y} C0,{y - 12} -30,{y + 14} -{70 + abs(y) % 17},{y * 1.2:.0f}", INK, 9) + line(f"M28,{y} C0,{y - 12} -30,{y + 14} -{70 + abs(y) % 17},{y * 1.2:.0f}", "#b86080", 4) for y in (-38, -14, 12, 38)))
    p.add("moth", cel("M-24,0 C-20,-10 6,-11 20,-6 C28,-3 28,3 20,6 C6,11 -20,10 -24,0 Z", "#8a7a5c", "#40342a", 4.5, -2, -3) + skull(12, 3, .42, 90) + line("M22,-5 C30,-10 34,-12 38,-10 M22,5 C30,10 34,12 38,10", INK, 3))
    p.add("mothwing", cel("M8,0 C14,-22 0,-46 -24,-42 C-30,-34 -24,-30 -30,-22 C-24,-18 -26,-8 -12,0 Z", "#6c6054", "#322a28", 4.5, -2, -3) + oval(-10, -24, 7, 8, BONE, 3) + oval(-10, -24, 3, 3.6, INK), "0,0")
    W, W2 = "#46566c", "#1e2838"
    body = "M-250,0 C-250,-40 -190,-70 -120,-96 C-20,-134 150,-136 236,-84 C290,-52 308,-24 308,0 C308,24 290,52 236,84 C150,136 -20,134 -120,96 C-190,70 -250,40 -250,0 Z"
    scars = "".join(line(f"M{x},{y} l{a},{b}", "#93a4b4", 5) for x, y, a, b in ((-120, -60, 60, 24), (-108, -72, 54, 26), (20, 50, 70, -20), (40, 70, 60, -14), (130, -90, 24, 44), (-30, -20, 30, 40)))
    harpoon = lambda x, y, t: at(x, y, line("M0,0 H-86", INK, 11) + line("M0,0 H-86", "#7c5c34", 5) + path("M-4,-8 L16,0 L-4,8 Z", STEEL, 4), t) + splash(x, y, .9, t)
    p.add("whale", cel(body, W, W2, 10, -14, -14, "#a8bccc", scars + path("M196,-116 C260,-80 280,-30 280,0 C280,30 260,80 196,116 L330,120 V-120 Z", "#76889c", 0, more='opacity=".5"')) + "".join(oval(222, s * 74, 15, 12, "#d8c060", 6) + oval(226, s * 75, 4, 9, INK) for s in (-1, 1))
          + "".join(path(f"M{300 - abs(y) * .34:.0f},{y - 9} L{270 - abs(y) * .3:.0f},{y} L{300 - abs(y) * .34:.0f},{y + 9} Z", BONE, 4) for y in range(-54, 55, 18)) + harpoon(-30, -92, 60) + harpoon(80, 86, -50) + harpoon(-130, 40, -20))
    p.add("whale_tail", cel("M30,-26 C-10,-30 -40,-60 -74,-108 C-90,-126 -112,-108 -104,-88 L-84,-74 L-98,-60 C-90,-40 -84,-24 -84,0 C-84,24 -92,50 -104,88 C-112,108 -90,126 -74,108 C-40,60 -10,30 30,26 Z", W, W2, 9, -9, -9, "#a8bccc"), "10,0")
    p.add("whale_fin", cel("M40,10 C36,-40 -10,-104 -70,-112 C-92,-114 -92,-92 -78,-82 L-62,-80 L-64,-64 C-48,-50 -40,-24 -40,10 Z", W, W2, 9, 6, 8, "#a8bccc"), "0,0")


def make(out):
    p = Page(out, "raiders", "-170 -110 340 220", 0.62)
    raiders(p)
    p.save()
    g = Page(out, "guards", "-280 -240 560 480", 0.46)
    guards(g)
    g.save()
    a = Page(out, "animals", "-360 -170 720 340", 0.5)
    animals(a)
    a.save()
