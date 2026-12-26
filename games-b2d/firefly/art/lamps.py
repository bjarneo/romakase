"""What gets light: mushrooms, flowers, lanterns, stones and stars. White ones get their colour in the game."""
import math

from pen import (INK, Sheet, at, blob, blush, box, curls, dot, ell, eye, eyes, leaf, line, mouth, path, rope, shine, shut, smile, star_)


def shroom(s, name, cap, cap2, spot, stem, stem2, w, h, tall, fat=1.0):
    """A mushroom with a face on its stem. Asleep, its cap hangs down."""
    for p in ("sleep", "a", "b"):
        dip = 14 if p == "sleep" else 0
        g = s.toon(blob([(-w * .30 * fat, -tall * .9), (-w * .27 * fat, -tall * .45), (-w * .40 * fat, -8), (-w * .24 * fat, 0), (w * .24 * fat, 0), (w * .40 * fat, -8), (w * .27 * fat, -tall * .45), (w * .30 * fat, -tall * .9)]), stem,
                   path(f"M{w * .1},{-tall} C{w * .14},{-tall * .5} {w * .06},-10 {w * .02},10 H{w} V{-tall} Z", stem2))
        y = -tall * .42
        g += eyes(p, -13, 13, y, 5.6) + mouth(p, 0, y + 12, 6.4) + blush(-22, y + 8) + blush(22, y + 8)
        top, low = -tall - h, -tall * .78
        d = (f"M{-w},{low + dip} C{-w * 1.06},{top + h * .35 + dip} {-w * .5},{top + dip * .6} 0,{top + dip * .6} C{w * .5},{top + dip * .6} {w * 1.06},{top + h * .35 + dip} {w},{low + dip} "
             f"C{w * .5},{-tall * .62 + dip} {-w * .5},{-tall * .62 + dip} {-w},{low + dip} Z")
        spots = "".join(dot(x * w, low + dip - q * h, r * w, r * w * .8, spot) for x, q, r in ((-.62, .42, .15), (-.18, .8, .17), (.34, .6, .2), (.74, .26, .12), (-.3, .3, .1), (.08, .25, .08)))
        g += s.toon(d, cap, path(f"M{-w * 1.2},{low - h * .1 + dip} C{-w * .5},{-tall * .6 - h * .02 + dip} {w * .5},{-tall * .62 - h * .05 + dip} {w * 1.2},{low - h * .45 + dip} V20 H{-w * 1.2} Z", cap2) + spots) + shine(-w * .5, top + h * .3 + dip, w * .16, h * .08, -30)
        s.part(f"{name}_{p}", g)


def sheets():
    s = Sheet("lamps", (-130, -230, 260, 320), 0.8)
    shroom(s, "shroom0", "#ff5f6b", "#cf3557", "#fff4ea", "#fff0dc", "#e8caa8", 72, 62, 76)
    shroom(s, "shroom1", "#8b7bff", "#5b48d0", "#d6f4ff", "#eaf0ff", "#c0c6ec", 52, 74, 92, 1.6)
    shroom(s, "shroom2", "#ffb53b", "#e0761f", "#fff3c0", "#ffe9d2", "#e3bd98", 84, 44, 64)

    # ---------------------------------------------------------------- a large flower: a bud, and then open. It gets its colour in the game
    w1, w2, w3 = "#ffffff", "#d9d9e6", "#b4b4c8"
    s.part("bloom_sleep", "".join(at(0, -40, s.toon(leaf(0, 0, t, 62, 19), w1 if i % 2 else w2, "", 4.4)) for i, t in enumerate((-128, -52, -108, -72, -90))))

    def petals(ts, long, wide, c):
        return "".join(at(0, 0, s.toon(leaf(0, 0, t, long, wide), c, path(leaf(0, 0, t, long * .62, wide * .4), w3, more='opacity=".6"'), 4.4), 0, 1, .82) for t in ts)
    s.part("bloom_a", petals([i * 45 + 22 for i in range(8)], 66, 21, w2) + petals([i * 45 for i in range(8)], 54, 19, w1))
    s.part("bloom_eye", s.toon(ell(0, 0, 21, 18), "#ffe169", path("M-30,4 C-10,12 10,12 30,2 V30 H-30 Z", "#f2b53a"), 4) + eye(-7, -3, 3.8) + eye(7, -3, 3.8) + smile(0, 5, 4.4, 2.6))
    s.part("bloom_leaf", s.toon(leaf(0, 0, -158, 52, 15), "#4fc48a", "", 4.2) + s.toon(leaf(0, 0, -22, 52, 15), "#4fc48a", "", 4.2) + rope("M0,6 C-3,-10 3,-24 0,-40", "#3aa877", 6, 4))

    # ---------------------------------------------------------------- a lantern on a stick. Its glass gets its colour in the game
    s.part("lantern_post", rope("M0,0 C-4,-40 -6,-90 -2,-138 C0,-164 26,-170 42,-158", "#9b6a43", 8, 4) + s.toon(blob([(-16, 2), (-9, -10), (8, -10), (15, 2)]), "#6fae6a", "", 4) + rope("M42,-157 V-146", "#e0b050", 2, 2.6))
    s.part("lantern_glass", s.toon(blob([(-24, 14), (-27, 38), (-14, 58), (14, 58), (27, 38), (24, 14), (10, 5), (-10, 5)]), "#ffffff", path("M-40,40 C-10,52 10,52 40,36 V80 H-40 Z", "#d4d4e0") + line("M-9,0 C-13,20 -13,42 -7,62 M9,0 C13,20 13,42 7,62", "#c4c4d4", 2.6)))
    s.part("lantern_cap", s.toon(box(-15, -2, 30, 10, 4), "#6b4a86", "", 4) + s.toon(box(-13, 55, 26, 9, 4), "#6b4a86", "", 4) + rope("M0,64 V74", "#ffd23b", 3, 2.6))

    # ---------------------------------------------------------------- a crystal with a face. White: it gets its colour in the game
    def rock(x, w, h, lean, c1="#ffffff", c2="#cfd2e6", c3="#a9aecb"):
        d = f"M{x - w},0 L{x - w + lean * .6},{-h * .72} L{x + lean},{-h} L{x + w + lean * .6},{-h * .72} L{x + w},0 Z"
        return s.toon(d, c1, path(f"M{x + w * .25},10 L{x + w * .25 + lean * .6},{-h * .68} L{x + lean},{-h - 6} L{x + w * 3},{-h} V10 Z", c2) + path(f"M{x - w * 2},{-h * .72} L{x + w * .25 + lean * .6},{-h * .66} L{x + w * 2},{-h * .74} L{x + lean},{-h - 10} Z", c3, more='opacity=".5"') + line(f"M{x - w * .55 + lean * .4},{-h * .62} L{x - w * .62},{-h * .3}", "#fff", 4))
    for p in ("sleep", "a", "b"):
        g = rock(-34, 15, 74, -14) + rock(34, 15, 62, 16) + rock(0, 25, 132, 2) + rock(-20, 9, 34, -7) + rock(24, 9, 30, 7)
        s.part(f"crystal_{p}", g + eyes(p, -10, 10, -56, 5) + mouth(p, 0, -45, 5.4) + blush(-15, -47, 4.6, 3.4) + blush(16, -47, 4.6, 3.4))

    # ---------------------------------------------------------------- a signal of the railway
    s.part("signal_post", s.toon(box(-15, -8, 30, 10, 4), "#6f7690", "", 4) + s.toon(box(-5, -124, 10, 120, 3), "#dfe4f2", "".join(path(f"M-10,{y} H10 V{y + 14} H-10 Z", "#ff6b5e") for y in (-104, -74, -44)), 4)
           + s.toon(blob([(-29, -150), (-22, -182), (22, -182), (29, -150), (22, -118), (-22, -118)], .6), "#3c4564", path("M-40,-138 H40 V-100 H-40 Z", "#2a314c")) + s.toon("M-30,-168 C-24,-196 24,-196 30,-168 C14,-176 -14,-176 -30,-168 Z", "#55608a", "", 4))
    s.part("signal_glass", s.toon(ell(0, 0, 18, 18), "#ffffff", path("M-30,6 C-10,14 10,14 30,4 V30 H-30 Z", "#ccd0e0"), 3.6) + shine(-6, -8, 5, 3))

    # ---------------------------------------------------------------- a shell with a pearl
    ribs = lambda c: "".join(line(f"M0,-4 L{x},{-58 + abs(x) * .4:.0f}", c, 3.4) for x in (-42, -28, -14, 0, 14, 28, 42))
    fan = "M-10,0 C-40,-6 -62,-26 -56,-44 C-50,-50 -44,-50 -40,-54 C-34,-64 -26,-64 -20,-64 C-12,-72 12,-72 20,-64 C26,-64 34,-64 40,-54 C44,-50 50,-50 56,-44 C62,-26 40,-6 10,0 Z"
    s.part("shell_sleep", s.toon(fan, "#ffb3c7", path("M-80,-20 C-30,0 30,0 80,-24 V10 H-80 Z", "#e57f9f") + ribs("#e57f9f")) + s.toon("M-54,-14 C-30,6 30,6 54,-14 C50,4 24,8 0,8 C-24,8 -50,4 -54,-14 Z", "#ffd6e0", "", 4.4) + shut(-12, -18, 6) + shut(12, -18, 6))
    s.part("shell_a", at(0, -14, s.toon(fan, "#ffd0dc", ribs("#f3a3ba")), 0, 1.02, 1.12) + s.toon(ell(0, -30, 23, 23), "#fff7e8", path("M-40,-22 C-10,-12 14,-12 40,-28 V10 H-40 Z", "#e8d8ec")) + eye(-8, -32, 5) + eye(9, -32, 5) + smile(0, -22, 5.6) + shine(-9, -44, 6, 3.6) + blush(-14, -24, 4) + blush(15, -24, 4)
           + s.toon("M-58,-20 C-36,2 36,2 58,-20 C56,4 28,10 0,10 C-28,10 -56,4 -58,-20 Z", "#ffb3c7", path("M-80,0 H80 V20 H-80 Z", "#e57f9f") + "".join(line(f"M{x * .5},12 L{x},-14", "#e57f9f", 3) for x in (-42, -24, -8, 8, 24, 42))))

    # ---------------------------------------------------------------- a lamp of snowballs
    ball = lambda x, y, r: s.toon(ell(x, y, r, r), "#ffffff", path(ell(x + 3, y + r * .9, r * 1.2, r * .7), "#c6d6f6"), 4)
    pile = "".join(ball(x, y, r) for x, y, r in ((-40, -13, 15), (40, -13, 15), (-14, -12, 15), (14, -12, 15), (-32, -37, 14), (32, -37, 14)))
    s.part("snowlamp_sleep", path(blob([(-26, -30), (0, -74), (26, -30), (0, -10)]), "#39406e") + pile + "".join(ball(x, y, r) for x, y, r in ((-20, -58, 13), (20, -58, 13), (0, -76, 14))) + ball(0, -34, 16) + shut(-6, -36, 4.4, 3) + shut(6, -36, 4.4, 3))
    s.part("snowlamp_a", path(blob([(-28, -30), (0, -76), (28, -30), (0, -10)]), "#ffcf5a") + dot(0, -38, 15, 18, "#fff3b0") + pile + "".join(ball(x, y, r) for x, y, r in ((-20, -60, 13), (20, -60, 13), (0, -78, 14)))
           + s.toon("M0,-56 C12,-44 14,-32 9,-25 C4,-18 -4,-18 -9,-25 C-14,-32 -8,-42 0,-56 Z", "#ff9a3b", path("M0,-44 C6,-36 6,-30 3,-26 C1,-22 -3,-22 -4,-26 C-6,-32 -4,-36 0,-44 Z", "#fff3b0"), 3.6))

    # ---------------------------------------------------------------- a star that sits on a small cloud. White: it gets its colour in the game
    for p in ("sleep", "a", "b"):
        s.part(f"starlamp_{p}", s.toon(star_(0, 0, 50, 5, .62, soft=True), "#ffffff", path("M-80,12 C-20,28 20,28 80,8 V80 H-80 Z", "#d6d6e6")) + eyes(p, -12, 12, -2, 5.6) + mouth(p, 0, 9, 6) + blush(-20, 7, 5) + blush(20, 7, 5) + shine(-14, -26, 7, 4))
    s.part("cloud", s.toon(curls(0, -22, 58, 21, 10, .42, .2, 6), "#ffffff", path("M-120,-18 C-30,0 30,0 120,-22 V40 H-120 Z", "#cdd3f4")) + shine(-24, -40, 10, 4))

    # ---------------------------------------------------------------- a flower that is a clock. The hands move in the game
    stalk = rope("M0,0 C-6,-26 6,-44 0,-78", "#3f9f6a", 7, 4) + s.toon(leaf(0, -18, -28, 46, 14), "#4fbf7c", "", 4) + s.toon(leaf(0, -26, -152, 42, 13), "#4fbf7c", "", 4)
    s.part("clock_sleep", stalk + "".join(at(0, -76, s.toon(leaf(0, 0, t, 64, 20), c, "", 4.4)) for t, c in ((-130, "#d9476a"), (-50, "#d9476a"), (-108, "#f56a86"), (-72, "#f56a86"), (-90, "#ff8fa3"))))
    s.part("clock_a", stalk + "".join(at(0, -104, s.toon(leaf(0, 0, i * 60 + 30, 66, 20), "#d9476a", "", 4.4)) for i in range(6)) + "".join(at(0, -104, s.toon(leaf(0, 0, i * 60, 60, 20), "#ff7d95", "", 4.4)) for i in range(6))
           + s.toon(ell(0, -104, 34, 34), "#fff7de", "".join(dot(28 * math.sin(i * math.pi / 6), -104 - 28 * math.cos(i * math.pi / 6), 3 if i % 3 == 0 else 1.6, fill="#b5813a") for i in range(12))) + dot(0, -104, 33, fill="none", stroke="#f0b83c", w=4))

    # ---------------------------------------------------------------- a stone of the moon
    for p in ("sleep", "a", "b"):
        s.part(f"moonstone_{p}", s.toon(blob([(-38, -4), (-42, -46), (-22, -84), (10, -92), (36, -66), (42, -26), (34, -2), (0, 2)]), "#e6e4ff", path("M16,-110 C2,-70 4,-30 14,14 H90 V-110 Z", "#b0acd8") + dot(-20, -66, 8, 6, "#c9c5ec") + dot(22, -70, 6, 5, "#9a95c6") + dot(24, -16, 8, 6, "#9a95c6"))
               + eyes(p, -13, 13, -44, 6) + mouth(p, 0, -31, 6.4) + blush(-22, -34) + blush(22, -34) + shine(-24, -76, 7, 4))

    # ---------------------------------------------------------------- ice around something that sleeps
    s.part("ice", s.toon("M-56,0 L-62,-52 L-44,-104 L4,-120 L50,-98 L62,-46 L54,0 Z", "#ffffff", path("M20,-130 L14,-60 L24,10 H90 V-130 Z", "#d4e2ff") + path("M-70,-50 L-30,-62 L-20,-120 L-70,-120 Z", "#eef6ff") + line("M-40,-78 L-46,-40 M-26,-92 L-30,-72", "#fff", 6)))
    return [s]
