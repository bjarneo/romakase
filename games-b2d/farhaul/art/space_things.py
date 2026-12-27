"""Stones, treasures, shots, and all who fly by: the taxi, the trader, the customs robot, the singing stone and others."""
from space_kit import *
from space_raider import SKIN, SKIN2, STEEL, STEEL2, GOLD, GOLD2, RED, RED2, COP, COP2, DARK, DARK2, BONE, BONE2, BLOOD, HOT, engine, grump, skull, spike, splash, chain, corpse


def rock(seed, r, n=11, wild=.14):
    d = random.Random(seed)
    pts = [(r * (1 + d.uniform(-wild, wild)) * math.cos(i / n * math.tau), r * .9 * (1 + d.uniform(-wild, wild)) * math.sin(i / n * math.tau)) for i in range(n)]
    out = poly(pts)
    holes = ""
    for _ in range(5):
        a, f, k = d.uniform(0, math.tau), d.uniform(.1, .62), d.uniform(.1, .2)
        x, y = r * f * math.cos(a), r * f * math.sin(a)
        holes += oval(round(x, 1), round(y, 1), round(r * k, 1), round(r * k * .82, 1), "#8f8aa3") + oval(round(x + r * .02, 1), round(y + r * .035, 1), round(r * k * .86, 1), round(r * k * .66, 1), "#aba6bd")
    cracks = "".join(line(f"M{x:.0f},{y:.0f} l{d.uniform(-14, 14):.0f},{d.uniform(6, 18):.0f} l{d.uniform(-14, 14):.0f},{d.uniform(2, 14):.0f}", "#8f8aa3", 3.5) for x, y in [(d.uniform(-.5, .5) * r, d.uniform(-.6, .3) * r) for _ in range(3)])
    light = line("M" + " L".join(f"{x * .86:.1f},{y * .86:.1f}" for x, y in pts[6:9]), "#ffffff", 6, 'opacity=".9"')
    return cel(out, "#dcd8e8", "#8f88a6", 7, -r * .12, -r * .12, None, holes + cracks + light)


def crystal(k=1.0):
    return at(0, 0, path("M-16,10 L-22,-14 L-12,-26 L-4,-12 L0,10 Z M4,10 L0,-24 L10,-42 L20,-22 L16,10 Z M14,10 L22,-10 L30,-14 L30,2 L24,12 Z", "#ffffff", 5) + path("M10,-42 L20,-22 L16,10 L10,10 Z M-12,-26 L-4,-12 L0,10 L-8,10 Z M30,-14 L30,2 L24,12 L20,10 Z", "#a9b4d0") + path("M-16,10 L-22,-14 L-12,-26 L-4,-12 L0,10 Z M4,10 L0,-24 L10,-42 L20,-22 L16,10 Z M14,10 L22,-10 L30,-14 L30,2 L24,12 Z", "none", 5), 0, k)


def window(x, y, r=9):
    return oval(x, y, r, r, "#9be8ff", 4) + oval(round(x - r * .3, 1), round(y - r * .35, 1), round(r * .3, 1), round(r * .3, 1), "#fff")


def small(p):
    for k, seed in enumerate((4, 9, 17, 26)):
        p.add(f"rock{k}", rock(seed, 74), "0,0")
    p.add("crystal", crystal(1.25))
    p.add("face_sing", path("M-34,-22 C-26,-32 -10,-28 -8,-14 C-12,-4 -28,-4 -34,-22 Z M34,-22 C26,-32 10,-28 8,-14 C12,-4 28,-4 34,-22 Z", INK) + oval(-19, -16, 4, 4, "#ff5a2a") + oval(19, -16, 4, 4, "#ff5a2a") + path("M-18,6 C-14,-2 14,-2 18,6 C20,30 12,44 0,44 C-12,44 -20,30 -18,6 Z", INK) + "".join(path(f"M{x},4 l4,10 l4,-10 Z M{x},40 l4,-9 l4,9 Z", BONE, 2) for x in (-14, -5, 4)))
    # Treasures and what one can catch.
    p.add("chest", cel(box(-36, -26, 72, 54, 4), "#5c646c", "#2a3036", 6, -4, -5, "#b8c0c8") + hazard(box(-32, -4, 64, 12, 1), -32, -4, 32, 8, 14) + path(box(-9, -14, 18, 24, 3), DARK, 4.5) + oval(0, -4, 4, 4, "#ff3a1c") + line("M-28,-20 L-14,-14 M16,18 L28,22", INK, 2.6) + splash(20, 18, .5))
    p.add("chest_open", cel("M-36,-22 L-30,-52 H34 L38,-22 Z", "#3c4248", "#1c2024", 6, -4, -5) + path(box(-36, -26, 72, 18, 3), "#120c10", 5) + "".join(oval(x, y, 7, 6, GOLD, 3) for x, y in ((-20, -20), (-4, -24), (12, -20), (24, -23))) + skull(2, -18, .5) + cel(box(-36, -12, 72, 40, 4), "#5c646c", "#2a3036", 6, -4, -5, "#b8c0c8") + hazard(box(-32, 2, 64, 12, 1), -32, 2, 32, 14, 14))
    p.add("parcel", cel(box(-32, -22, 64, 44, 3), "#4c4a44", "#24221f", 6, -4, -4, "#a09a88") + hazard(box(-30, -20, 60, 9, 1), -30, -20, 30, -11, 12) + line("M-14,-8 V18 M14,-8 V18", INK, 5) + line("M-14,-8 V18 M14,-8 V18", STEEL, 2) + skull(0, 6, .42) + path("M22,14 C30,18 28,30 34,38 L26,38 C24,30 20,26 16,20 Z", BLOOD, 3) + line("M-28,2 l6,10 M-24,0 l6,10", BONE, 2))
    p.add("scrap", path("M-14,-8 L-2,-16 L12,-10 L16,2 L6,14 L-10,12 Z", "#9fb0c9", 5) + path("M-2,-16 L12,-10 L16,2 L4,-2 Z", "#d6dfee", 3) + oval(-3, 3, 4, 4, INK), "0,0")
    p.add("wrench", at(0, 0, path("M-6,-4 C-18,-6 -24,-18 -18,-26 L-10,-18 L-2,-24 L-6,-34 C6,-34 12,-22 8,-12 L20,20 C24,30 12,36 7,27 Z", "#6fd98a", 5.5), 0, .9), "0,0")
    p.add("bubble", full(42) + corpse(-10, 0, .82, 24, "#6a5a4c", "#342a26") + line("M-14,-10 C-30,-30 -4,-40 10,-34", "#8e1420", 4) + "".join(oval(x, y, r, r, "#8e1420") for x, y, r in ((22, -30, 4), (30, -22, 3), (-30, 22, 3), (12, 34, 4))))
    spikes = "".join(at(0, 0, cel(box(24, -6, 16, 12, 3), STEEL, STEEL2, 4, -1, -3), a) for a in range(0, 360, 45))
    p.add("mine", spikes + cel(ring(0, 0, 30), DARK, DARK2, 6, -5, -5, "#a8a09c") + path(ring(0, 0, 18), "none", 3) + oval(0, 0, 9, 9, "#5c0e0c", 4) + oval(0, 0, 5.5, 5.5, "#ff3a1c") + line("M-22,-8 L-12,-14 M12,16 L20,10", INK, 2.6))
    p.add("egg", "".join(at(0, 0, path("M12,-4 L25,0 L12,4 Z", STEEL, 3), a) for a in range(0, 360, 60)) + cel(ring(0, 0, 15), DARK, DARK2, 4.5, -3, -3, "#a8a09c") + oval(0, 0, 5, 5, "#ff3a1c", 2.4))
    # Shots. All look to the right.
    p.add("s_pea", path("M-26,0 C-14,-8 -2,-9 4,-9 C12,-9 16,-4 16,0 C16,4 12,9 4,9 C-2,9 -14,8 -26,0 Z", "#ffe08a") + oval(4, 0, 9, 6, "#ffffff"), "0,0")
    p.add("s_rocket", path("M-18,0 L-30,-9 L-24,0 L-30,9 Z", "#ff9a4a", 3) + cel("M-18,-7 H6 C14,-7 20,-3 22,0 C20,3 14,7 6,7 H-18 Z", "#ff6b6b", "#9c2f4f", 4, -1, -3) + path("M-18,-7 L-24,-13 L-10,-7 Z M-18,7 L-24,13 L-10,7 Z", "#fff", 3), "0,0")
    p.add("s_soap", path(ring(0, 0, 19), "#6c9420", 4) + oval(-5, -5, 8, 7, "#c8f050") + oval(7, 7, 3.4, 3.4, "#e8ff9c") + path("M-18,4 C-30,2 -34,8 -42,4 C-34,14 -24,14 -14,12 Z", "#98c02c", 3))
    p.add("s_drop", path("M-22,0 C-10,-4 -4,-12 6,-12 C14,-12 18,-6 18,0 C18,6 14,12 6,12 C-4,12 -10,4 -22,0 Z", "#ff8a3d", 4) + oval(6, -2, 6, 5, "#ffe08a"), "0,0")
    p.add("s_toast", skull(0, 8, .72, 90) + path("M-20,-10 C-36,-14 -40,-4 -52,-8 C-46,0 -52,6 -46,12 C-36,6 -30,12 -20,10 Z", "#ff7a2a", 3) + path("M-20,-5 C-28,-6 -30,-2 -38,-2 C-32,4 -28,6 -20,5 Z", "#ffd070"))
    p.add("s_coal", cel(poly([(-16, -6), (-4, -16), (12, -12), (17, 2), (8, 15), (-10, 13)]), "#ff7a3d", "#8a2a2e", 5, -4, -4) + path("M-4,-6 L6,-8 L8,2 L-2,5 Z", "#ffe08a"), "0,0")
    p.add("s_ice", cel(box(-15, -15, 30, 30, 7), "#d8f8ff", "#6fb8e0", 5, -4, -4) + shine("M-8,-7 H2", 3.5), "0,0")
    p.add("s_note", "".join(path(f"M{x},{-r} C{x + r * .7},{-r * .5} {x + r * .7},{r * .5} {x},{r} L{x - 5},{r * .8} C{x + r * .4},{r * .4} {x + r * .4},{-r * .4} {x - 5},{-r * .8} Z", c, 3) for x, r, c in ((-14, 11, "#a03020"), (-2, 17, "#d8501c"), (10, 23, "#ffb040"))))
    p.add("s_dumpling", cel(poly([(-17, -4), (-6, -16), (10, -14), (18, -2), (10, 15), (-10, 14)]), "#8a4030", "#401814", 5, -4, -4) + line("M-8,-6 L6,-2 M-4,6 L8,8", BONE, 3))
    p.add("s_ball", glow(0, 0, 44, "#c9b8ff", .9) + path(star(0, 0, 30, 15, 6), "#e8dcff", 4.5) + oval(0, 0, 11, 11, "#ffffff"), "0,0")
    # What flies when something breaks.
    p.add("boom", path(star(0, 0, 60, 34, 9), "#ffffff", 7), "0,0")
    p.add("puff", path(blob(6, 40, 8, .12), "#ffffff") + path("M-30,14 C-12,30 24,28 36,2 C40,24 20,40 0,40 C-18,40 -30,28 -30,14 Z", "#d3cce4", 0, more='opacity=".8"'), "0,0")
    p.add("spark", path(star(0, 0, 26, 6, 4), "#ffffff"), "0,0")
    p.add("shard", path("M-14,-3 L6,-10 L15,2 L-4,9 Z", "#ffffff", 4), "0,0")
    p.add("flame2", path("M0,-14 C-20,-16 -44,-8 -74,0 C-44,8 -20,16 0,14 C8,8 8,-8 0,-14 Z", "#3f8fff") + path("M0,-9 C-14,-10 -32,-5 -50,0 C-32,5 -14,10 0,9 C5,5 5,-5 0,-9 Z", "#7fe0ff") + path("M0,-5 C-8,-5 -18,-3 -28,0 C-18,3 -8,5 0,5 C3,3 3,-3 0,-5 Z", "#ffffff"), "0,0")
    p.add("flame", path("M0,-14 C-20,-16 -44,-8 -74,0 C-44,8 -20,16 0,14 C8,8 8,-8 0,-14 Z", "#ff7a2d") + path("M0,-9 C-14,-10 -32,-5 -50,0 C-32,5 -14,10 0,9 C5,5 5,-5 0,-9 Z", "#ffc83b") + path("M0,-5 C-8,-5 -18,-3 -28,0 C-18,3 -8,5 0,5 C3,3 3,-3 0,-5 Z", "#fff6d0"), "0,0")


def crafts(p):
    """Those who fly by. They look to the right."""
    taxi = "M-70,-6 C-70,-26 -58,-32 -40,-34 C-26,-52 16,-54 32,-34 C60,-32 76,-22 78,0 C78,14 70,20 56,20 H-54 C-66,20 -70,10 -70,-6 Z"
    p.add("taxi", engine(-82, -16, 1.1) + engine(-82, 14, 1.1) + cel("M-76,-16 L-40,-30 H20 L96,-4 L98,6 L30,26 H-60 L-78,16 Z", RED, RED2, 7, -5, -6, "#f08060") + path("M-70,2 L84,-2 L92,4 L30,14 H-70 Z", INK) + path("M-14,-28 H14 L40,-14 H-10 Z", "#17242c", 5) + line("M-6,-24 L10,-16", "#8fb8c8", 4) + skull(-40, -8, .56) + "".join(spike(x, -30, -110, .7) for x in (-46, -30)) + path("M-60,-28 L-88,-52 H-66 L-34,-30 Z", DARK, 5.5) + splash(72, 2, .6))
    p.add("trader", engine(-104, 6, 1.3) + cel("M-100,-16 L-84,-34 H70 L108,-8 L104,22 L60,44 H-70 L-98,28 Z", "#4c4a5c", "#22202c", 7.5, -6, -7, "#9890a8") + path(box(-78, -28, 112, 40, 2), "#120e14", 5) + "".join(line(f"M{x},-28 V-14", INK, 4) + b for x, b in ((-62, corpse(-58, 2, .36, 80)), (-34, skull(-34, -2, .5)), (-8, at(-8, 0, cel(box(-9, -14, 18, 26, 3), "#a86020", "#54300c", 4, -2, -2) + path(box(-5, -20, 10, 7, 1), STEEL, 3))), (18, at(18, -2, path(box(-10, -12, 20, 22, 2), "#5c6a40", 4) + line("M-10,-2 H10", INK, 3))))) + oval(80, 2, 13, 13, "#17242c", 5) + oval(78, 0, 5, 5, "#ffb040") + line("M10,-34 V-66", INK, 7) + path("M10,-66 L50,-60 L38,-52 L50,-42 L10,-46 Z", RED, 5) + chain(-90, 34, 30, 46, 9))
    p.add("customs", engine(-70, -22, 1.1) + engine(-70, 22, 1.1) + cel("M-66,-40 L10,-48 L70,-20 L84,0 L70,20 L10,48 L-66,40 Z", "#2c323c", "#12161c", 7.5, -7, -7, "#8a98a8") + hazard(box(-60, -8, 56, 16, 1), -60, -8, -4, 8, 18) + path(box(10, -58, 60, 14, 2), DARK, 5.5) + path(box(10, 44, 60, 14, 2), DARK, 5.5) + oval(34, 0, 20, 17, "#0c1014", 5) + oval(36, 0, 9, 8, "#ff3a1c") + oval(34, -2, 3, 3, "#ffd8a0") + line("M-50,-28 H-10 M-50,28 H-10", GOLD, 5))
    p.add("lostship", engine(-62, 0, 1) + cel("M-58,-26 H20 C54,-24 70,-10 72,2 C70,16 54,28 20,28 H-58 C-66,14 -66,-12 -58,-26 Z", "#6c7c84", "#303c44", 7, -5, -6, "#c8d8e0") + path("M14,-20 C40,-18 52,-8 54,2 L14,4 Z", "#17242c", 5) + line("M22,-14 L34,0 L42,-8", "#c8e0ea", 2.6) + path("M-46,-26 L-30,-20 L-34,-8 L-18,-4 L-22,12 L-8,16 L-14,28 H-30 L-34,14 L-48,8 L-42,-8 Z", "#120c10", 5) + corpse(-34, 34, .42, 60) + path("M-20,-26 L-34,-50 H-10 L2,-26 Z", COP, 6) + splash(34, 8, .7))
    p.add("picnic", engine(-96, -14, 1.1) + engine(-96, 22, 1.1) + cel("M-90,-30 L-60,-50 H50 L94,-18 V18 L50,46 H-60 L-90,32 Z", "#b8b0a0", "#645c50", 7.5, -6, -7, "#f8f4e8") + path(box(-66, -34, 90, 66, 4), "#241c1e", 5.5) + corpse(-34, -12, .5, 6, "#9a8a74", "#5c5044") + corpse(-32, 18, .5, 4, "#7c8c98", "#44525c") + line("M-60,2 H20", STEEL, 5) + "".join(cel(box(x, -28, 12, 20, 4), "#a81828", "#50080f", 3.6, -2, -2) for x in (4,)) + path("M52,-34 L84,-14 V10 L56,14 Z", "#17242c", 5) + line("M60,-22 L74,-8", "#8fb8c8", 4) + line("M-44,-50 C-40,-78 0,-78 8,-60", INK, 11) + line("M-44,-50 C-40,-78 0,-78 8,-60", STEEL, 5) + at(8, -58, "".join(path(f"M{12 * math.cos(q):.0f},{12 * math.sin(q):.0f} L{20 * math.cos(q + .3):.0f},{20 * math.sin(q + .3):.0f} L{12 * math.cos(q + .6):.0f},{12 * math.sin(q + .6):.0f} Z", STEEL, 2.4) for q in [i / 8 * math.tau for i in range(8)]) + cel(ring(0, 0, 14), STEEL, STEEL2, 4, -2, -2)) + splash(-70, 34, 1.0))
    p.add("barge", engine(-150, -14, 1.4) + engine(-150, 26, 1.4) + cel("M-140,-34 H120 L152,-6 V26 L128,46 H-140 Z", "#54504c", "#262424", 8, -6, -7, "#a89c90") + "".join(cel(box(x, -74, 50, 44, 2), "#3c3c38", "#1c1c1a", 6, -4, -5) + hazard(box(x + 3, -72, 44, 8, 1), x + 3, -72, x + 47, -64, 12) + "".join(line(f"M{x + q},-58 V-36", STEEL2, 5) for q in (10, 20, 30, 40)) + (line(f"M{x + 14},-46 L{x + 20},-54 M{x + 16},-44 L{x + 24},-50", SKIN, 5) if k in (0, 2) else "") for k, x in enumerate((-128, -74, -20, 34))) + path("M92,-32 V-66 H124 L132,-30 Z", "#17242c", 6) + oval(110, -46, 6, 6, "#ffb040") + hazard("M-138,24 H130 V38 H-138 Z", -138, 24, 130, 38, 22, w=4.5) + skull(134, 16, .5) + splash(-96, -30, .9, 80))
    p.add("giantduck", cel("M-170,20 C-190,-50 -120,-104 -50,-96 C-10,-128 70,-124 104,-84 C168,-70 186,0 150,46 C120,98 30,112 -30,98 C-100,108 -160,80 -170,20 Z", "#8c7a5c", "#40342c", 10, -12, -14, "#d8c8a0") + "".join(path(f"M{x},{y} C{x + 16},{y - 40} {x + 34},{y - 40} {x + 40},{y - 4} L{x + 32},{y + 2} C{x + 26},{y - 26} {x + 16},{y - 26} {x + 8},{y + 4} Z", BONE, 5) for x, y in ((-60, -76), (-20, -90), (22, -90), (62, -78))) + path("M-120,-10 C-90,-40 -40,-20 -10,-30 C30,-44 70,-10 100,-20 C90,20 60,50 10,44 C-30,60 -100,50 -120,-10 Z", "#5c1018", 7) + path("M-90,0 C-60,-16 -30,8 0,-8 C30,-16 50,8 76,0 C60,26 30,20 6,24 C-30,36 -70,30 -90,0 Z", "#a02430", 4) + "".join(line(f"M{x},-14 C{x + 8},4 {x - 4},20 {x + 6},36", "#e0a090", 5) for x in (-70, -30, 14, 50)) + "".join(oval(x, y, r, r * .8, "#a8b040", 4) + oval(x, y, r * .4, r * .34, "#5c1018") for x, y, r in ((-130, 30, 14), (120, 30, 16), (70, 72, 13), (-60, 78, 15), (130, -30, 10))) + skull(-140, -40, 1.7, -50) + "".join(oval(x, y, 3.4, 3, INK) for x, y in ((-20, -110), (40, -128), (150, -80), (-90, -112))))
    p.add("buoy", path("M-16,-4 L-9,-58 H9 L16,-4 Z", RED, 6) + path("M-13,-24 L-11,-40 H11 L13,-24 Z", "#fff", 4) + cel(ring(0, 6, 30, 16), GOLD, GOLD2, 6, -4, -3) + lamp(0, -66, 9, "#fff3b0", 5), "0,0")
    # A wreck in two pieces.
    p.add("wreck0", cel("M-140,-46 H-10 L6,-22 L-14,-4 L10,18 L-8,48 H-126 C-150,30 -152,-28 -140,-46 Z", "#8b93ad", "#4a4f6d", 8, -7, -7, "#c9d0e2", "".join(line(f"M{x},-60 V60", "#6a7090", 5) for x in (-112, -80, -46))) + path("M-10,-44 L6,-22 L-14,-4 L10,18 L-8,46 L-24,46 V-44 Z", "#2a2446", 5) + "".join(oval(x, -14, 10, 10, "#2a2446", 5) for x in (-104, -66)) + engine(-150, 0, 1.3) + path("M-70,20 h34 v16 h-34 Z", "#d98c5f", 4.5), "0,0")
    p.add("wreck1", cel("M-6,-44 H60 C112,-40 146,-16 150,2 C144,24 110,46 58,48 H-10 L6,20 L-10,0 L10,-20 Z", "#8b93ad", "#4a4f6d", 8, -7, -7, "#c9d0e2") + path("M66,-30 C98,-26 118,-12 122,0 L70,2 Z", "#3f5f8a", 6) + line("M84,-24 L92,-10 L82,-2 M100,-18 L98,-6", "#dff6ff", 3) + path("M-6,-44 H14 L24,-20 L6,0 L22,22 L8,48 H-10 L6,20 L-10,0 L10,-20 Z", "#2a2446", 5) + path("M20,48 L34,82 H50 L46,48 Z", "#6a7090", 6), "0,0")
    p.add("comet", cel(poly([(-46, -30), (-16, -52), (24, -46), (52, -16), (48, 24), (16, 50), (-28, 44), (-54, 10)]), "#dff8ff", "#6fb0e0", 7.5, -8, -9, "#fff") + path("M-30,-20 L-4,-34 L6,-10 L-18,2 Z M14,8 L36,0 L34,24 L12,30 Z", "#ffffff", 0, more='opacity=".7"') + line("M6,-10 L20,-24 M-18,2 L-32,20 M12,30 L2,40", "#9cd0f0", 4) + eye(-2, 4, 8, (2, 0), None, 4) + eye(24, -6, 7, (2, 0), None, 4) + path("M4,20 C10,26 20,24 26,16", "none", 4.5), "0,0")


def giants(p):
    # The sleeping giant: a stone as large as a hill, with a face and an arm.
    body = blob(12, 230, 13, .08, 1.1, .95)
    p.add("giant", cel(body, "#6c685e", "#2c2c30", 13, -18, -20, "#b0a890", "".join(oval(x, y, rx, ry, "#54504a") for x, y, rx, ry in ((-150, -90, 34, 24), (110, -130, 40, 26), (150, 90, 44, 30), (-120, 120, 46, 28), (10, -170, 30, 18))) + "".join(path(blob(s, r, 8, .2, 1.2, .8, x, y), "#8a7c5c") + "".join(oval(x + a, y + b, 4, 3, "#c8b88c") for a, b in ((-10, -4), (8, 6), (14, -8))) for s, r, x, y in ((1, 60, -60, -180), (2, 44, 120, -170), (3, 40, -200, 20)))) + line("M-84,-60 C-64,-80 -30,-78 -14,-58 M44,-58 C62,-78 96,-80 114,-60", "#241c1c", 15) + "".join(skull(x, y, k, q) for x, y, k, q in ((-150, 60, .9, -20), (130, 60, 1.1, 14), (90, -170, .8, 30), (-60, 170, 1.0, -8))) + chain(-215, -60, 215, -96, 24), "0,0")
    p.add("giant_shut", path("M-88,-18 C-72,-40 -30,-40 -14,-16 C-30,6 -72,6 -88,-18 Z M38,-16 C54,-40 96,-40 112,-18 C96,6 54,6 38,-16 Z", "#241c1c", 9) + "".join(line(f"M{x},-34 L{x + 5},0", "#b0a080", 5) for x in (-72, -54, -36, 54, 72, 90)) + path("M-6,14 L12,-10 L28,14 L12,30 Z", "#241c1c", 7) + line("M-60,70 C-20,56 50,56 86,70", INK, 11) + "".join(line(f"M{x},52 V78", "#b0a080", 5) for x in range(-46, 80, 17)))
    p.add("giant_awake", path("M-92,-18 C-72,-50 -30,-50 -10,-16 C-30,14 -72,14 -92,-18 Z M34,-16 C54,-50 96,-50 116,-18 C96,14 54,14 34,-16 Z", "#170e10", 9) + "".join(oval(x, -18, 14, 16, "#ff4a1c") + oval(x, -18, 5, 12, "#ffe0a0") for x in (-50, 75)) + path("M-6,14 L12,-10 L28,14 L12,30 Z", "#241c1c", 7) + path("M-66,56 C-30,40 60,40 92,56 C100,110 60,140 12,140 C-36,140 -74,110 -66,56 Z", "#1c0a0c", 10) + "".join(path(f"M{x},50 l9,30 l9,-28 Z M{x + 4},134 l8,-26 l8,26 Z", BONE, 5) for x in range(-54, 78, 21)))
    p.add("giant_hand", cel("M-70,24 C-84,-12 -64,-40 -34,-34 C-26,-56 4,-56 10,-36 C26,-52 50,-44 48,-22 C70,-26 82,-4 70,14 C60,40 -40,50 -70,24 Z", "#6c685e", "#2c2c30", 10, -8, -9, "#b0a890") + line("M-32,-30 C-26,-14 -26,-8 -30,2 M12,-32 C14,-16 12,-8 8,0 M48,-20 C46,-8 42,-2 38,4", "#566162", 7), "0,0")
    # Gates: one piece of the ring, a lock for each lamp, and the whirl inside.
    seg = "M-88,-46 C-40,-66 40,-66 88,-46 L76,22 C36,6 -36,6 -76,22 Z"
    p.add("gate", cel(seg, "#8a86b8", "#4a4678", 9, -6, -9, "#e0dcff", path("M-60,-34 C-24,-46 24,-46 60,-34 L56,-16 C22,-28 -22,-28 -56,-16 Z", "#5d5894") + line("M-44,-28 l8,7 l8,-9 l9,7 l9,-8 l9,8 l9,-7 l9,9 l8,-7", "#a8f4ff", 4)) + rivets([(-70, -26), (70, -26), (-64, 4), (64, 4)], 5), "0,0")
    p.add("gate_lamp", cel("M-26,24 L-34,-6 L-18,-34 H18 L34,-6 L26,24 Z", "#6a6698", "#3a3668", 7, -4, -5) + oval(0, -6, 18, 18, "#2a2446", 5), "0,0")
    arms = ""
    for k in range(5):
        a = k / 5 * math.tau
        pts, back = [], []
        for i in range(15):
            f = i / 14
            r = 18 + 230 * f
            t = a + f * 2.7
            w = (.05 + .5 * f * (1 - f) + .1 * f)
            pts.append((r * math.cos(t - w * .5), r * math.sin(t - w * .5)))
            back.append((r * math.cos(t + w * .5), r * math.sin(t + w * .5)))
        arms += path(poly(pts + back[::-1]), "#ffffff", 0, more=f'opacity="{.85 if k % 2 else .6}"')
    p.add("whirl", arms, "0,0")


def make(out):
    p = Page(out, "things", "-100 -100 200 200", 0.62)
    small(p)
    p.save()
    p = Page(out, "crafts", "-200 -210 400 420", 0.55)
    crafts(p)
    p.save()
    p = Page(out, "giants", "-290 -270 580 540", 0.5)
    giants(p)
    p.save()
