"""Small things: coins, crates, hearts, goo, smoke, light, and signs for the shop."""
import math
import random

from kit import INK, Page, at, box, cel, line, oval, path, ring


def splat(seed, r, arms):
    """A flat drop of goo with round arms, and small drops around it."""
    d = random.Random(seed)
    out = oval(0, 0, r, r * .92, "#fff")
    turn = d.uniform(0, 6)
    for i in range(arms):
        a = turn + i / arms * math.tau + d.uniform(-.25, .25)
        far, end = r * d.uniform(1.15, 1.75), r * d.uniform(.16, .34)
        x, y = math.cos(a) * far, math.sin(a) * far
        out += line(f"M{x * .5:.1f},{y * .5:.1f} L{x:.1f},{y:.1f}", "#fff", round(end * 1.5, 1)) + oval(round(x, 1), round(y, 1), round(end, 1), round(end, 1), "#fff")
        if d.random() < .6:
            k = d.uniform(1.25, 1.5)
            out += oval(round(x * k, 1), round(y * k, 1), round(end * .6, 1), round(end * .6, 1), "#fff")
    return out


def make(out):
    p = Page(out, "bits", "-120 -120 240 240", 0.6)
    p.add("coin", cel(ring(0, 0, 25, 25), "#ffd23b", "#e0851f", 7, -5, -5, "#fff3b0") + oval(-1, -1, 15, 15, "#ffe88a", 3.5, 'stroke-opacity=".35"') + path("M-9,6 V-4 C-9,-13 7,-13 7,-4 V6 Z", "#e0851f"))
    p.add("skullcoin", cel(ring(0, 0, 34, 34), "#c9f0ff", "#5aa8d9", 8, -6, -6, "#fff") + path("M-14,2 C-20,-22 18,-22 13,2 L8,6 V14 H-8 V6 Z", "#fff", 4) + oval(-6, -3, 4, 5, INK) + oval(6, -3, 4, 5, INK))
    heart = "M0,30 C-46,0 -44,-36 -20,-36 C-8,-36 -2,-28 0,-20 C2,-28 8,-36 20,-36 C44,-36 46,0 0,30 Z"
    p.add("heart", cel(heart, "#ff4d6d", "#b81f52", 8, -6, -5, "#ffc0cc") + path("M-26,-14 C-28,-24 -22,-28 -16,-28", "none", 6, "#fff"))
    p.add("heart0", path(heart, "#3a2b52", 8) + path("M-26,-14 C-28,-24 -22,-28 -16,-28", "none", 5, "#5a4a78"))
    p.add("crate", cel(box(-38, -58, 76, 60, 8), "#c98e55", "#8f5a36", 7.5, -6, -6, "#ffe2b0") + path(box(-38, -40, 76, 24, 0), "#e0483f", 6) + line("M-22,-28 H22 M-22,-34 V-22 M-8,-34 V-22 M8,-34 V-22 M22,-34 V-22", "#ffe14a", 5) + path("M-38,-58 h76 v10 h-76 Z", "#e6b27a", 6))
    p.add("gift", cel(box(-38, -56, 76, 58, 8), "#8a5fe0", "#5232a0", 7.5, -6, -6, "#e0d0ff") + path("M-9,-56 H9 V2 H-9 Z", "#ffd23b", 5) + path("M0,-58 C-30,-90 -44,-62 -8,-56 Z M0,-58 C30,-90 44,-62 8,-56 Z", "#ffd23b", 6) + path(box(-42, -60, 84, 16, 5), "#a07af0", 6) + path("M-9,-60 H9 V-44 H-9 Z", "#ffd23b"))
    p.add("lunch", path("M-34,4 C-38,-12 -30,-20 0,-20 C30,-20 38,-12 34,4 Z", "#e0a562", 6) + path("M-38,4 C-30,-2 -22,10 -12,3 C-4,-2 4,10 14,3 C22,-2 30,8 38,3 C40,14 30,14 0,14 C-30,14 -40,14 -38,4 Z", "#7fd06a", 5) + path("M-34,12 H34 C36,26 26,28 0,28 C-26,28 -36,26 -34,12 Z", "#e0483f", 5) + path("M-36,20 H36 C38,36 26,38 0,38 C-26,38 -38,36 -36,20 Z", "#c98240", 6) + "".join(oval(x, y, 3, 2, "#fff3dc") for x, y in ((-16, -10), (0, -14), (14, -9), (24, -4), (-24, -2))))
    for i, (seed, r, arms) in enumerate(((3, 34, 7), (8, 30, 9), (15, 26, 6))):
        p.add(f"goo{i + 1}", splat(seed, r, arms))
    p.add("drop", oval(0, 0, 22, 22, "#fff", 9) + oval(-6, -7, 6, 5, "#fff"))
    p.add("boom", path("M0,-94 L18,-46 L62,-72 L46,-26 L96,-12 L54,14 L80,58 L32,44 L14,92 L-10,50 L-56,74 L-42,30 L-94,20 L-50,-8 L-76,-54 L-28,-42 Z", "#fff", 9))
    p.add("puff", path("M-44,18 C-70,14 -66,-20 -44,-20 C-42,-48 -8,-54 2,-36 C16,-54 50,-40 44,-18 C70,-16 68,18 44,20 C34,42 6,42 -2,28 C-16,44 -42,38 -44,18 Z", "#fff", 0) + path("M-44,18 C-16,28 24,16 44,-18 C70,-16 68,18 44,20 C34,42 6,42 -2,28 C-16,44 -42,38 -44,18 Z", "#d9d3ea"))
    p.add("flame", path("M0,-62 C12,-36 40,-22 36,12 C34,38 16,48 0,48 C-18,48 -36,36 -36,10 C-36,-8 -22,-16 -20,-34 C-10,-28 -4,-40 0,-62 Z", "#ff6a2a") + path("M2,-26 C8,-10 24,-4 22,16 C20,34 10,42 0,42 C-12,42 -22,32 -20,16 C-18,4 -8,2 -8,-10 C-2,-8 0,-16 2,-26 Z", "#ffb52e") + path("M0,2 C6,10 12,14 10,26 C8,36 4,38 0,38 C-6,38 -12,34 -10,24 C-8,16 -2,14 0,2 Z", "#fff3b0"))
    p.add("spit", cel(ring(0, 0, 24, 20), "#a8f04a", "#4f9a35", 7, -5, -5, "#f2ffb8") + path("M-20,-6 C-44,-10 -46,4 -22,8 Z", "#4f9a35", 5) + oval(-6, -6, 5, 4, "#fff"))
    p.add("dirt", path("M-62,14 C-66,-2 -48,-14 -34,-10 C-26,-28 -4,-28 4,-18 C16,-30 38,-22 38,-8 C56,-12 68,2 60,14 C40,26 -40,26 -62,14 Z", "#7a5442", 6.5) + path("M-52,10 C-46,0 -36,-2 -28,0 M-12,-10 C-4,-14 4,-10 8,-6", "none", 5, "#a87a5c") + path("M20,-26 l7,-9 l8,8 l-6,7 Z M-40,-18 l5,-8 l8,5 l-4,7 Z", "#7a5442", 5))
    p.add("chunk", path("M-14,8 L-12,-10 L4,-14 L15,-2 L8,13 Z", "#7a5442", 6) + line("M-6,-4 L2,-7", "#a87a5c", 4))
    p.add("bone", line("M-20,0 H20", INK, 17) + "".join(oval(x, y, 9, 9, "#fff6df", 6) for x in (-23, 23) for y in (-6, 6)) + line("M-20,0 H20", "#fff6df", 8))
    p.add("star", path("M0,-30 L8,-10 L30,-8 L13,6 L19,28 L0,16 L-19,28 L-13,6 L-30,-8 L-8,-10 Z", "#ffe14a", 6))
    p.add("moon", path("M20,-80 C-40,-90 -90,-40 -84,18 C-78,70 -20,98 30,78 C-14,70 -44,40 -44,0 C-44,-40 -16,-70 20,-80 Z", "#fff3c0", 0))
    p.add("lock", path("M-20,-10 V-28 C-20,-56 20,-56 20,-28 V-10", "none", 19) + path("M-20,-10 V-28 C-20,-56 20,-56 20,-28 V-10", "none", 8, "#c9d4e6") + cel(box(-34, -14, 68, 52, 10), "#ffc53d", "#d9862f", 8, -6, -6, "#fff3b0") + path("M-7,6 a7,7 0 1,1 14,0 l-3,14 h-8 Z", INK))
    p.add("tick", line("M-24,2 L-6,20 L28,-20", INK, 24) + line("M-24,2 L-6,20 L28,-20", "#8fe05a", 12))
    p.add("arrow", path("M-20,-34 L28,0 L-20,34 Z", "#ffd23b", 8))
    p.add("tomb", cel("M-34,0 V-50 C-34,-90 34,-90 34,-50 V0 Z", "#aeb9d2", "#7380a5", 7, -6, -5, "#fff", line("M0,-62 V-24 M-13,-48 H13", "#7380a5", 8)) + path("M-46,4 C-36,-10 36,-10 46,4 C36,12 -36,12 -46,4 Z", "#7a5442", 6))
    p.save()
