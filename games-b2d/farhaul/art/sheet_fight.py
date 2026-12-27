"""The sheet of the ground: what the weapons shoot, the gadgets, bits that fly, treasure, and pictures for the screen."""
import math
import random
import sys

from kit import INK, Page, at, box, cel, line, oval, path, ring

OUT = sys.argv[1]


def poly(pts):
    return "M" + " L".join(f"{x:.1f},{y:.1f}" for x, y in pts) + " Z"


def star(n, a, b, turn=-90.0):
    return poly([(math.cos(math.radians(turn + i * 180 / n)) * (a if i % 2 == 0 else b), math.sin(math.radians(turn + i * 180 / n)) * (a if i % 2 == 0 else b)) for i in range(2 * n)])


def gear(r, teeth, deep):
    pts = []
    for i in range(teeth):
        a = i / teeth * math.tau
        w = math.tau / teeth
        pts += [(math.cos(a) * r, math.sin(a) * r), (math.cos(a + w * .42) * (r + deep), math.sin(a + w * .42) * (r + deep)), (math.cos(a + w * .55) * r, math.sin(a + w * .55) * r)]
    return poly(pts)


def rivets(pts, c="#fff2c0", r=4):
    return "".join(oval(x, y, r, r, INK) + oval(x - 1, y - 1, r * .55, r * .55, c) for x, y in pts)


def torn(seed, r0, r1, n, turn=0.0, squeeze=1.0):
    """A ragged star with points of different length, for fire and bursts."""
    rng = random.Random(seed)
    pts = []
    for i in range(n * 2):
        a = turn + i / (n * 2) * math.tau
        r = rng.uniform(r1 * .62, r1) if i % 2 == 0 else rng.uniform(r0 * .8, r0 * 1.15)
        pts.append((math.cos(a) * r, math.sin(a) * r * squeeze))
    return poly(pts)


def tongue(long, wide, y=0, lean=0):
    return f"M0,{y - wide * .3:.0f} C{long * .3:.0f},{y - wide:.0f} {long * .6:.0f},{y - wide * .7 + lean:.0f} {long},{y + lean:.0f} C{long * .7:.0f},{y + wide * .3 + lean:.0f} {long * .4:.0f},{y + wide:.0f} 0,{y + wide * .3:.0f} Z"


RUST, RUST2, STEEL, STEEL2, SOOT = "#8a4a2a", "#4a2418", "#8d96a6", "#4a5262", "#2a2228"
BLOOD, BLOOD2 = "#8a1420", "#4a0a12"

# ------------------------------------------------------------------------------------------------ what the weapons shoot
p = Page(OUT, "shots", "-150 -150 300 300", 0.6)
p.add("rivet_light", line("M-96,0 L-20,0", "#ff5a1e", 15, 'opacity=".45"') + line("M-70,0 L-20,0", "#ffb52e", 8, 'opacity=".8"') + cel(box(-24, -9, 40, 18, 5), "#ffb04a", "#8a2f14", 7, -3, -4, "#fff0b8") + cel(box(8, -18, 18, 36, 6), "#d9702a", "#5a1c10", 7, -3, -5, "#ffe0a0"))
p.add("bit_light", line("M-60,0 L-8,0", "#ff7a2a", 12, 'opacity=".5"') + cel(ring(0, 0, 15, 12), "#ffc06a", "#7a2614", 7, -4, -4, "#fff0c0"))
teeth = []
for i in range(14):
    a = i / 14 * math.tau
    teeth += [(math.cos(a) * 45, math.sin(a) * 45), (math.cos(a - .1) * 68, math.sin(a - .1) * 68), (math.cos(a + .17) * 50, math.sin(a + .17) * 50)]
p.add("saw", cel(poly(teeth), "#b4bcc8", "#525a6a", 8, -7, -6, "#ffffff", path("M-70,20 C-40,2 -30,40 0,30 C30,20 30,60 70,40 V80 H-70 Z", BLOOD) + path("M10,-70 C20,-40 50,-50 70,-20 V-80 Z", BLOOD)) + path(ring(0, 0, 27), "#3a3038", 7) + path(ring(-2, -2, 15), RUST) + oval(0, 0, 8, 8, INK) + line("M-36,-24 C-30,-35 -18,-42 -4,-43", "#fff", 5) + line("M-24,14 L-38,26 M26,8 L44,14", INK, 4))
p.add("tar", path("M-34,14 C-54,8 -50,-20 -30,-20 C-26,-46 8,-48 16,-28 C42,-38 60,-6 40,10 C44,34 8,42 -4,28 C-18,40 -38,32 -34,14 Z", "#1a1216", 8, "#000000") + path("M-26,8 C-10,20 14,18 26,2 C20,26 -14,30 -26,8 Z", "#e0581e") + path("M-14,12 C-4,18 8,16 16,8 C8,22 -8,22 -14,12 Z", "#ffc04a") + line("M-26,-10 C-20,-28 -4,-34 8,-28", "#7a6a74", 7))
p.add("rocket", path("M-46,-14 L-80,-32 L-66,0 L-80,32 L-46,14 Z", "#5a2018", 7) + cel("M-50,-19 H22 C48,-19 64,-6 70,0 C64,6 48,19 22,19 H-50 Z", "#4a4650", "#201a24", 8, -4, -7, "#c8c4d0", path("M30,-24 H76 V24 H30 Z", "#a02420") + path("M30,-24 H76 V-7 H30 Z", "#d9483a") + path("M-34,-24 h12 l-6,48 h-12 Z M-12,-24 h12 l-6,48 h-12 Z", "#c9942a")) + line("M30,-17 V17", INK, 5) + line("M34,2 L40,10 L46,2 L52,9 L58,3", "#f0e0c0", 4) + oval(48, -7, 4, 4, "#f0e0c0"))
p.add("acid", cel(ring(0, 0, 44, 40), "#a8d83a", "#3f5a14", 9, -8, -9, "#f0ffa0", oval(14, 12, 13, 11, "#2a3a0e") + oval(-14, 18, 8, 7, "#2a3a0e") + oval(10, -16, 6, 5, "#d8ff70")) + path("M-20,-38 L-8,-54 L16,-52 L22,-36 Z", "#5a4a42", 8) + line("M-30,-4 C-28,-20 -18,-28 -8,-30", "#fbffd0", 7) + path("M-6,40 C-10,56 4,60 2,40 Z", "#a8d83a", 5))
p.add("bubble", path(ring(0, 0, 40, 36), "#7a9a24", 7) + oval(-12, -12, 12, 9, "#d8f070") + oval(14, 14, 7, 5, "#3a4a10"))
p.add("bee", line("M-6,16 L-18,36 M6,18 L4,40 M16,14 L28,34", INK, 6) + cel("M-46,2 C-42,-22 -10,-26 6,-16 C20,-22 40,-14 40,2 C40,18 18,24 4,16 C-12,28 -44,22 -46,2 Z", "#4a3038", "#1c1016", 7, -5, -6, "#a88a90", path("M-34,-26 h7 v54 h-7 Z M-20,-26 h7 v54 h-7 Z", "#8a1a20")) + oval(27, -5, 8, 9, "#ff3a2a", 4) + oval(29, -7, 2.5, 3, "#ffd0a0") + path("M38,4 L58,-4 L46,8 L58,18 L36,14 Z", "#d8c8a8", 5))
p.add("wing", path("M0,0 C-26,-22 -20,-58 6,-54 C24,-50 20,-18 0,0 Z", "#a8a49a", 6, more='fill-opacity=".7"') + line("M0,-4 L2,-46 M0,-14 L-10,-36 M2,-18 L12,-36", "#4a3a3a", 3), "0,0")
# A steel tag of a dead worker: it counts the secrets.
p.add("star", cel("M-26,-50 H26 L38,-36 V40 L26,52 H-26 L-38,40 V-36 Z", "#b8bcc4", "#5a5e6a", 9, -5, -6, "#ffffff") + oval(0, -34, 8, 8, INK) + line("M-20,-8 H20 M-20,10 H12 M-20,28 H18", "#2a2630", 6) + path("M6,14 C20,8 40,22 38,46 L26,52 H4 C10,40 0,26 6,14 Z", "#7a1420", 0, more='opacity=".85"'))
p.add("flake", "".join(at(0, 0, line("M0,-46 V46 M-14,-34 L0,-20 L14,-34 M-14,34 L0,20 L14,34", INK, 17), i * 60) for i in range(3)) + "".join(at(0, 0, line("M0,-46 V46 M-14,-34 L0,-20 L14,-34 M-14,34 L0,20 L14,34", "#dff8ff", 8), i * 60) for i in range(3)))
# Bits without a color of their own: white, so that the code gives them one.
p.add("puff", path("M-46,16 C-72,10 -64,-22 -44,-20 C-46,-50 -8,-58 2,-34 C18,-58 54,-38 44,-18 C74,-14 66,20 42,20 C36,46 4,44 -2,28 C-18,48 -46,38 -46,16 Z", "#fff") + path("M-46,16 C-16,28 24,16 44,-18 C74,-14 66,20 42,20 C36,46 4,44 -2,28 C-18,48 -46,38 -46,16 Z", "#a89ca4") + line("M-20,-14 C-12,-26 0,-24 4,-12 M14,4 C24,-4 34,0 34,8 M-26,14 C-18,4 -8,8 -8,16", "#8a7c86", 5))
p.add("boom_light", path(torn(3, 50, 104, 11), "#fff", 10) + path(torn(8, 34, 74, 9, .3), "#ffe9b0"))
# Fire at the end of a weapon: a long one, and a wide one for the Coach Gun.
p.add("muzzle_fire", path(tongue(140, 34), "#ff8a2a") + path(tongue(84, 22, -14, -26), "#ff8a2a") + path(tongue(80, 22, 14, 28), "#ff8a2a") + path(tongue(104, 20), "#ffe08a") + path(tongue(58, 12), "#fff"), "0,0")
p.add("flash_fire", "".join(path(tongue(l, w), "#ff7a22", more=f'transform="rotate({r})"') for l, w, r in ((142, 30, -26), (148, 34, 4), (134, 28, 30), (92, 20, -50), (90, 20, 54), (116, 24, -11), (120, 24, 18))) + "".join(path(tongue(l, w), "#ffd873", more=f'transform="rotate({r})"') for l, w, r in ((96, 20, -22), (112, 24, 3), (92, 20, 26))) + path(tongue(66, 26), "#fff"), "0,0")
p.add("spark", path(star(4, 60, 12), "#fff"))
p.add("chunk1", cel("M-30,10 L-24,-20 L4,-28 L30,-8 L22,22 L-10,26 Z", "#ffffff", "#8a7c86", 8, -6, -7))
p.add("chunk2", cel("M-22,16 L-26,-8 L-4,-24 L24,-14 L20,18 Z", "#ffffff", "#8a7c86", 8, -5, -6))
p.add("leaf", path("M-34,6 C-20,-26 14,-28 36,-8 C20,18 -10,26 -34,6 Z", "#fff", 7) + line("M-24,4 C-6,-4 10,-6 24,-6", "#b8a8b8", 5))
p.add("drop", path("M0,-34 C14,-12 24,0 24,12 C24,28 12,36 0,36 C-12,36 -24,28 -24,12 C-24,0 -14,-12 0,-34 Z", "#fff", 7) + oval(-8, 12, 5, 8, "#ffffff"))
p.add("splat", "".join(oval(math.cos(i * .9) * (30 + 12 * (i % 3)), math.sin(i * .9) * (26 + 9 * (i % 2)), 17 - i % 4 * 2, 13 - i % 3 * 2, "#fff") for i in range(8)) + oval(0, 0, 38, 32, "#fff"))
p.add("ember", path("M0,-44 C6,-22 16,-28 18,-34 C22,-18 32,-8 28,12 C25,31 12,36 0,36 C-14,36 -28,28 -27,10 C-27,-2 -20,-8 -18,-20 C-12,-16 -4,-24 0,-44 Z", "#fff"))
p.save()

# ------------------------------------------------------------------------------------------------ gadgets that stand in the world
p = Page(OUT, "gear", "-150 -200 300 300", 0.6)
p.add("bomb", cel("M-30,-26 C-44,-10 -42,22 -24,36 H24 C42,22 44,-10 30,-26 Z", "#5a6238", "#262a18", 9, -6, -8, "#b0b880", line("M-46,-8 H46 M-46,14 H46 M-12,-40 V44 M12,-40 V44", "#1c1e12", 6)) + path(box(-15, -46, 30, 22, 4), "#6a6e78", 7) + path("M-15,-48 L30,-54 L44,-20 L36,2 L30,0 L34,-20 L24,-40 L-15,-36 Z", "#8d96a6", 6) + f'<ellipse cx="-28" cy="-46" rx="12" ry="12" fill="none" stroke="{INK}" stroke-width="10"/><ellipse cx="-28" cy="-46" rx="12" ry="12" fill="none" stroke="#c9b060" stroke-width="4"/>', "0,0")
p.add("fuse_spark", path(star(7, 30, 13), "#fff3b0") + path(star(7, 18, 8, 20), "#ff5a2a"), "0,0")
legs = line("M-8,-34 L-46,2 M8,-34 L46,2 M0,-34 L0,10", INK, 21) + line("M-8,-34 L-46,2 M8,-34 L46,2 M0,-34 L0,10", "#5a5560", 9)
p.add("turret_leg", legs + path(box(-28, -54, 56, 28, 5), "#3a3640", 7) + path("M-26,-46 h12 l-8,18 h-4 Z M2,-54 h12 l-14,28 h-12 Z M28,-48 v12 l-6,10 h-10 Z", "#b98a22", 0) + path(box(-28, -54, 56, 28, 5), "none", 7) + path("M-30,-26 C-34,-8 -52,-4 -58,10 L-46,14 C-40,2 -22,-4 -18,-26 Z", "#a07a2a", 6) + line("M-36,-10 L-28,-6 M-46,-2 L-38,4", INK, 4), "0,0")
p.add("turret_head", path(box(18, -26, 70, 13, 2), "#6a6e78", 7) + path(box(18, 3, 70, 13, 2), "#6a6e78", 7) + line("M36,-26 v13 M52,-26 v13 M68,-26 v13 M36,3 v13 M52,3 v13 M68,3 v13", INK, 4) + cel("M-50,-30 L-34,-44 H22 L38,-26 V20 L22,32 H-36 L-50,16 Z", "#5a4a42", "#2a1e1e", 8, -6, -7, "#b89a80", path("M-60,8 L60,-10 V8 L-60,26 Z", "#8a2a20")) + path(box(0, -24, 26, 12, 3), INK) + oval(15, -18, 6, 5, "#ff3a2a") + rivets([(-38, -26), (-38, 14), (-14, 24), (-12, -34)], "#a0a0a8") + line("M-20,-14 L-6,-2 M-24,-2 L-14,6", INK, 4), "-4,0")
# Half a dead man on a stick, with a loudspeaker box. He is old, with a beard and a bald head.
man = line("M0,14 V44", INK, 17) + line("M0,14 V44", "#6a5a52", 8)
man += line("M-18,8 C-34,20 -22,30 -32,40 M-4,12 C-10,28 4,30 -4,44 M14,8 C28,18 16,28 26,36", INK, 17) + line("M-18,8 C-34,20 -22,30 -32,40 M-4,12 C-10,28 4,30 -4,44 M14,8 C28,18 16,28 26,36", "#9a2a34", 9)
man += line("M-30,-38 C-50,-52 -64,-52 -72,-36 L-70,-18", INK, 21) + line("M-30,-38 C-50,-52 -64,-52 -72,-36 L-70,-18", "#a89a88", 11) + line("M-74,-14 L-78,0 M-69,-13 L-69,2 M-65,-15 L-60,-2", INK, 9) + line("M-74,-14 L-78,0 M-69,-13 L-69,2 M-65,-15 L-60,-2", "#a89a88", 4)
man += line("M30,-36 C46,-22 44,-4 50,8", INK, 21) + line("M30,-36 C46,-22 44,-4 50,8", "#5a5048", 11)
man += cel("M-34,-44 C-20,-54 20,-54 34,-44 L28,8 L16,2 L8,16 L-2,4 L-12,16 L-20,4 L-30,10 Z", "#6a5e50", "#2e2622", 8, -5, -6, "#b0a490", path("M-12,-30 C-2,-36 14,-34 18,-20 C18,-4 2,2 -10,-6 Z", BLOOD) + line("M-8,-24 C0,-28 10,-26 14,-20 M-8,-14 C0,-18 10,-16 14,-10", "#e0d0b0", 5))
man += cel("M-22,-82 C-24,-108 22,-110 22,-82 C22,-66 16,-56 12,-46 H-10 C-18,-56 -22,-66 -22,-82 Z", "#a89c88", "#5c5246", 8, -4, -6, "#d8ccb8") + path("M-18,-68 C-18,-40 16,-40 18,-68 C10,-60 -10,-60 -18,-68 Z", "#6a6460", 6) + path("M-10,-67 C-8,-76 10,-76 11,-67 C13,-46 -11,-46 -10,-67 Z", INK) + line("M-5,-70 h11", "#d8ccb0", 4) + oval(-9, -84, 7, 6, INK) + oval(9, -84, 7, 6, INK) + oval(-8, -83, 2, 2, "#d8ccb0") + oval(9, -82, 2, 2, "#d8ccb0") + line("M-9,-76 V-60 M10,-76 V-62", "#7a1420", 5) + line("M-14,-98 L-2,-104 M6,-100 L14,-94", "#7a2028", 5)
man += line("M12,-96 C30,-110 40,-90 28,-70 C24,-60 34,-50 30,-40", INK, 7) + line("M12,-96 C30,-110 40,-90 28,-70 C24,-60 34,-50 30,-40", "#c9942a", 3) + path(box(14, -44, 30, 24, 3), "#3a3640", 6) + oval(29, -32, 7, 7, "#ff3a2a", 4)
p.add("bait", man, "0,40")
p.add("can", cel("M-26,-44 H26 V36 C10,42 -10,42 -26,36 Z", "#6a7252", "#2e3222", 9, -5, -6, "#b8c090", path("M-40,-18 H40 V0 H-40 Z", "#c9942a") + path("M-40,-18 l14,0 l-10,18 h-10 Z M-8,-18 h14 l-10,18 h-14 Z M22,-18 h14 l-10,18 h-14 Z", INK)) + path(box(-32, -52, 64, 14, 4), "#5a5560", 7) + oval(-10, -46, 5, 3, INK) + oval(10, -46, 5, 3, INK) + line("M-12,16 L2,24 M8,12 L14,22", INK, 5), "0,36")
p.add("post", path("M-24,6 L-16,-16 H16 L24,6 C10,14 -10,14 -24,6 Z", "#3a3036", 8) + cel(box(-10, -92, 20, 80, 2), RUST, RUST2, 7, -3, -4, "#d08a5a") + line("M-16,-34 C-4,-24 6,-40 18,-28 M-16,-60 C-4,-50 6,-66 18,-54", INK, 9) + line("M-16,-34 C-4,-24 6,-40 18,-28 M-16,-60 C-4,-50 6,-66 18,-54", "#8d96a6", 4) + line("M-12,-38 l-5,-6 M12,-24 l5,-8 M-12,-64 l-5,-6 M12,-50 l5,-8", "#8d96a6", 4) + at(0, -102, cel("M-20,-4 C-22,-26 22,-26 20,-4 C20,4 14,6 13,14 H-13 C-14,6 -20,4 -20,-4 Z", "#d8c8a4", "#7a6248", 7, -3, -4, "#fff0d0") + oval(-8, -3, 6, 7, "#ff4a1e", 4) + oval(8, -3, 6, 7, "#ff4a1e", 4) + line("M-5,14 V8 M5,14 V8", INK, 4)), "0,0")
p.add("egg", cel("M0,-78 C32,-78 48,-34 46,-8 C44,20 22,30 0,30 C-22,30 -44,20 -46,-8 C-48,-34 -32,-78 0,-78 Z", "#7a4a4e", "#341a22", 9, -7, -7, "#c89a90") + line("M-34,10 C-20,-10 -30,-30 -14,-46 M-20,-22 C-8,-26 -4,-40 4,-56 M34,6 C22,-8 28,-26 14,-36 M24,-14 C12,-14 6,-6 2,8 M-8,22 C-4,12 4,16 8,2", "#a8303a", 5) + path("M2,-30 C16,-34 26,-20 18,-8 C8,-2 -4,-12 2,-30 Z", "#e0803a", 5) + path("M9,-26 C12,-20 12,-14 9,-10 C6,-14 6,-20 9,-26 Z", INK), "0,20")
p.add("nest_hay", path("M-66,14 C-70,-6 -40,-10 0,-10 C40,-10 70,-6 66,14 C56,34 -56,34 -66,14 Z", "#4a2c26", 8) + "".join(line(d, INK, 15) + line(d, "#cbbb98", 7) for d in ("M-54,8 L-16,20", "M-36,22 L6,6", "M-6,24 L40,10", "M22,24 L58,6")) + path("M-20,-6 C-22,-22 6,-24 6,-8 L2,2 H-14 Z", "#cbbb98", 6) + oval(-12, -8, 3.5, 4.5, INK) + oval(-2, -8, 3.5, 4.5, INK) + path("M20,12 C28,4 46,8 48,18 C40,26 24,24 20,12 Z", BLOOD, 5), "0,20")
p.add("song", path(ring(0, 0, 62), "#1c161e", 9) + "".join(f'<ellipse cx="0" cy="0" rx="{r}" ry="{r}" fill="none" stroke="#4a4048" stroke-width="4"/>' for r in (50, 41, 32)) + path(ring(0, 0, 23), "#a02a24", 6) + oval(0, 0, 5, 5, INK) + line("M-13,-9 H13 M-11,10 H11", "#e0c8a0", 4) + line("M-44,-22 C-36,-38 -24,-46 -10,-49", "#b8b0b8", 6) + line("M22,20 L52,34 M34,14 L46,20", "#8a8088", 3), "0,0")
p.add("lamp_fire", path("M0,-86 C14,-52 48,-36 46,8 C44,36 22,48 0,48 C-24,48 -46,34 -46,8 C-46,-18 -28,-24 -26,-48 C-14,-40 -6,-58 0,-86 Z", "#ff8a22") + path("M2,-44 C8,-20 30,-10 28,14 C26,34 12,42 0,42 C-14,42 -28,32 -26,14 C-24,0 -12,-4 -12,-20 C-4,-16 0,-28 2,-44 Z", "#ffe28a"), "0,40")
# Two links of a chain, and the hook at its end.
link = f'<ellipse cx="0" cy="0" rx="17" ry="10" fill="none" stroke="{INK}" stroke-width="15"/><ellipse cx="0" cy="0" rx="17" ry="10" fill="none" stroke="#9a8a80" stroke-width="7"/>'
p.add("chain", at(-14, 0, link) + line("M2,0 H28", INK, 13) + line("M2,0 H28", "#6a5a54", 6), "0,0")
p.add("hook", line("M-30,0 H4 C40,0 40,38 10,38 C-4,38 -8,28 -6,20", INK, 19) + line("M-30,0 H4 C40,0 40,38 10,38 C-4,38 -8,28 -6,20", "#a89a90", 9) + path("M-14,24 L-6,8 L6,20 Z", "#a89a90", 5), "-30,0")
p.save()

# ------------------------------------------------------------------------------------------------ pictures for the screen
p = Page(OUT, "hud", "-150 -100 300 200", 0.7)
p.add("tank", cel(box(-128, -26, 246, 52, 14), "#5a5054", "#2a2228", 9, -4, -5, "#a89a94", path("M-60,-40 L-30,40 H-80 L-100,-40 Z", "#7a4a2e", 0, more='opacity=".7"') + path("M70,-40 L96,40 H50 L40,-40 Z", "#7a4a2e", 0, more='opacity=".6"')) + path(box(-112, -15, 206, 30, 6), "#0e0a10", 6) + path(box(114, -14, 20, 28, 4), "#a02a24", 7) + path(box(-138, -18, 14, 36, 4), "#8a4a2a", 7) + rivets([(-119, -20), (-119, 20), (103, -20), (103, 20)], "#b8b0b0", 4), "0,0")
p.add("tank_shine", path(box(-106, -11, 196, 5, 2), "#ffffff", 0, more='opacity=".3"') + line("M20,-13 L34,2 L28,12 M34,2 L48,8", "#ffffff", 2, 'opacity=".5"'), "0,0")
p.add("bag", cel("M-46,46 C-58,40 -56,-6 -46,-26 C-36,-44 36,-44 46,-26 C56,-6 58,40 46,46 C30,54 -30,54 -46,46 Z", "#7a5a3c", "#3a2620", 9, -7, -7, "#c0a078") + path("M-22,-38 C-22,-70 22,-70 22,-38", "none", 9) + cel("M-50,-22 C-36,-48 36,-48 50,-22 C52,0 40,14 0,14 C-40,14 -52,0 -50,-22 Z", "#8f6a44", "#4a3024", 8, -5, -6, "#d8b88a", path("M10,-30 C30,-34 40,-10 26,14 H0 C10,0 -4,-20 10,-30 Z", BLOOD, 0, more='opacity=".8"')) + path(box(-10, 2, 20, 24, 3), "#8d96a6", 7) + path(box(-32, 26, 64, 18, 3), "#5a3a2a", 6) + line("M-40,-8 l8,8 M-32,-12 l8,8", "#d8c8a0", 4), "0,0")
p.add("pin", path("M0,44 L-24,4 C-46,-34 -22,-62 0,-62 C22,-62 46,-34 24,4 Z", "#fff", 9) + oval(0, -26, 17, 17, INK), "0,44")
p.add("ship_pin", cel("M-44,16 C-52,-18 -20,-34 0,-34 C34,-34 56,-12 60,8 C48,26 -38,30 -44,16 Z", "#a85a34", "#5a2a1e", 9, -5, -6, "#e8b88a") + path("M20,-22 C36,-18 46,-8 50,2 H22 Z", "#e0a83a", 6) + path("M-44,-4 L-66,-22 V26 L-44,14 Z", "#5a5560", 7) + line("M-20,24 V38 M24,24 V38", INK, 8) + path(box(-24, -14, 26, 20, 2), "#6a6e78", 5), "0,0")
p.add("gate_pin", path("M-36,40 V-6 C-36,-50 36,-50 36,-6 V40 Z", "#6a6058", 9) + path("M-20,40 V0 C-20,-26 20,-26 20,0 V40 Z", "#0a060a") + oval(-7, 8, 4, 3, "#ffb02a") + oval(9, 8, 4, 3, "#ffb02a"), "0,0")
p.add("box_pin", cel(box(-36, -26, 72, 56, 4), "#8a6a48", "#42281c", 9, -5, -6, "#d8b890") + line("M-36,-2 H36", INK, 7) + path(box(-9, -10, 18, 18, 2), "#c9942a", 6), "0,0")
p.add("nest_pin", path("M-40,30 C-44,-10 -20,-36 0,-36 C20,-36 44,-10 40,30 C20,40 -20,40 -40,30 Z", "#8a1a28", 9) + path("M-28,14 C-14,-10 14,-10 28,14 C14,28 -14,28 -28,14 Z", INK) + path("M-22,8 L-16,18 L-10,4 L-3,18 L3,3 L10,18 L15,5 L21,14 L12,2 L-12,2 Z", "#e8d8b0"), "0,0")
p.add("note_pin", path(box(-32, -36, 64, 66, 3), "#cbbfa0", 9) + line("M-16,-16 H16 M-16,0 H16 M-16,16 H4", INK, 7) + path("M12,10 C24,6 32,18 32,30 H8 Z", BLOOD), "0,0")
p.add("help_pin", path(ring(0, 0, 38), "#c9942a", 9) + line("M-14,22 V-8 M-14,-8 V-20 M-3,6 V-26 M8,6 V-24 M18,10 V-12", INK, 11) + path("M-19,2 H23 V14 C20,28 -10,30 -19,18 Z", INK), "0,0")
p.add("boss_pin", cel("M-40,-8 C-44,-46 44,-46 40,-8 L30,12 V30 H-30 V12 Z", "#d8c8a8", "#7a6450", 9, -5, -6, "#fff") + oval(-16, -8, 10, 12, INK) + oval(16, -8, 10, 12, INK) + oval(-15, -7, 3, 3, "#ff4a2a") + oval(17, -7, 3, 3, "#ff4a2a") + line("M-12,30 V18 M0,30 V18 M12,30 V18", INK, 6) + path("M-38,-26 L-54,-62 L-18,-40 Z M38,-26 L54,-62 L18,-40 Z", "#6a5a50", 7), "0,0")
p.add("ray", path("M0,0 L-26,-96 L26,-96 Z", "#fff"), "0,0")
p.save()

import fight_gore  # noqa: E402
fight_gore.add_all(Page, OUT)
