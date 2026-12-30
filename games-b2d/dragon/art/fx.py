"""Effects and signs: the breath, bubbles for wishes, hearts, stars, coins and the ring that shows how done the food is."""
import math

from pen import INK, Sheet, at, box, bumps, dot, line, oval, path, smooth, star


def arc(r, a, b, c, w, cap="butt"):
    """A part of a circle. The angle starts at the top and goes with the clock, in parts of a turn."""
    p = [(r * math.sin(2 * math.pi * t), -r * math.cos(2 * math.pi * t)) for t in (a, b)]
    return f'<path d="M{p[0][0]:.2f},{p[0][1]:.2f} A{r},{r} 0 {1 if b - a > .5 else 0} 1 {p[1][0]:.2f},{p[1][1]:.2f}" fill="none" stroke="{c}" stroke-width="{w}" stroke-linecap="{cap}"/>'


def sheets():
    s = Sheet("fx", (-116, -124, 232, 240), 0.76)
    s.part("disc", dot(0, 0, 30, fill="#fff"))
    s.part("tongue", path("M-30,0 C-30,-20 -12,-25 6,-20 C26,-14 46,-6 62,0 C46,6 26,14 6,20 C-12,25 -30,20 -30,0 Z", "#fff"), (0, 0))
    s.part("flake", "".join(at(0, 0, line("M0,0 V-24 M0,-13 L-7,-20 M0,-13 L7,-20", INK, 11), a) for a in range(0, 360, 60)) + "".join(at(0, 0, line("M0,0 V-24 M0,-13 L-7,-20 M0,-13 L7,-20", "#ffffff", 4.6), a) for a in range(0, 360, 60)))
    s.part("bubble", dot(0, 0, 27, fill="#cdf0ff", stroke=INK, w=4.4, more='fill-opacity=".66"') + arc(19, -.02, .16, "#ff9ce0", 4, "round") + arc(19, .3, .46, "#9affd8", 4, "round") + dot(-10, -11, 7, 5, "#fff", turn=-40) + dot(-15, -1, 2.6, fill="#fff"))
    s.part("spark", path(star(0, 0, 26, 4, .22), "#fff"))
    s.part("star", s.cel(star(0, 0, 32, 5, .52), "#ffe04a", "#eda21c", "", 5, -3, -4, "#fff7b8"))
    s.part("star_empty", s.toon(star(0, 0, 32, 5, .52), "#5c4560", path(star(0, 3, 26, 5, .5), "#48344e"), 5))
    h = "M0,24 C-34,2 -34,-24 -14,-26 C-6,-26 -2,-20 0,-15 C2,-20 6,-26 14,-26 C34,-24 34,2 0,24 Z"
    s.part("heart", s.cel(h, "#ff4f6e", "#c4284e", dot(-13, -14, 5, 6, "#ffc0cc", turn=30), 5, -3, -4))
    s.part("heart_empty", s.toon(h, "#d8c8d0", "", 5))
    s.part("coin", s.cel(oval(0, 0, 25, 25), "#ffd23b", "#d9921c", path(oval(-1, -1, 17, 17), "#f0b02a") + path(star(-1, 0, 13, 5, .5), "#fff3a6"), 5, -3, -3, "#fff0a0"))
    s.part("note", s.cel("M-6,18 C-6,28 -24,28 -24,17 C-24,8 -12,7 -10,9 V-26 L20,-33 V8 C20,18 2,18 2,8 C2,-1 13,-2 15,0 V-18 L-6,-13 Z", "#ffffff", "#cbbcf0", "", 4.6, -2, -3))
    s.part("flower", line("M0,8 C2,24 -2,36 0,48", INK, 11) + line("M0,8 C2,24 -2,36 0,48", "#4fae4a", 5) + path("M0,34 C10,22 22,24 24,30 C16,38 6,38 0,34 Z", "#6fcf5a", INK, 4) + "".join(at(0, -4, dot(0, -17, 11, 14, "#ff9cc0", INK, 4.4), a) for a in range(0, 360, 60)) + "".join(at(0, -4, dot(0, -17, 9, 12, "#ff9cc0"), a) for a in range(0, 360, 60)) + dot(0, -4, 10, fill="#ffd23b", stroke=INK, w=4))
    s.part("arrow", s.cel("M-18,-48 H18 V-4 H42 L0,44 L-42,-4 H-18 Z", "#ffe04a", "#eda21c", "", 6, -4, -3, "#fff7b8"), (0, 44))
    # How done the food is: half raw, then good, perfect with a star, and burnt.
    ring = dot(0, 0, 47, fill=INK) + dot(0, 0, 42, fill="#fff5de") + arc(33, 0, .36, "#c9b8c4", 16) + arc(33, .36, .56, "#ffcf3a", 16) + arc(33, .56, .88, "#58d06a", 16) + arc(33, .88, 1.0, "#e0483c", 16)
    ring += "".join(line(f"M{25 * math.sin(2 * math.pi * t):.1f},{-25 * math.cos(2 * math.pi * t):.1f} L{41 * math.sin(2 * math.pi * t):.1f},{-41 * math.cos(2 * math.pi * t):.1f}", INK, 3.4) for t in (0, .36, .56, .88))
    a = 2 * math.pi * .72
    ring += path(star(33 * math.sin(a), -33 * math.cos(a), 11, 5, .5), "#fff", INK, 2.4) + dot(0, 0, 25, fill="#fff5de", stroke=INK, w=3.4)
    s.part("ring", ring)
    s.part("needle", line("M0,0 V-34", INK, 12) + line("M0,0 V-34", "#fff", 5) + dot(0, 0, 9, fill="#fff", stroke=INK, w=4.4) + path("M-8,-33 L0,-45 L8,-33 Z", "#fff", INK, 4), (0, 0))
    # The bubble of a wish, with a tail to the left side.
    s.part("wish", s.cel("M-66,-62 C-76,-94 -40,-104 0,-104 C44,-104 78,-94 72,-56 C80,-20 72,30 62,44 C40,58 -30,56 -48,46 C-56,52 -76,58 -94,54 C-82,46 -76,34 -74,22 C-80,-10 -76,-40 -66,-62 Z", "#ffffff", "#d3dcf2", "", 5.4, -4, -5), (0, 0))
    # Small signs of the three breaths.
    s.part("sign0", dot(0, 0, 27, fill="#fff3d6", stroke=INK, w=4.6) + path("M-2,-20 C10,-12 18,-2 15,9 C12,20 -12,20 -15,9 C-17,1 -10,-3 -9,-10 C-5,-8 -3,-5 -2,-2 C1,-8 1,-14 -2,-20 Z", "#ff6a1f", INK, 3) + path("M1,-2 C8,4 8,14 0,15 C-8,14 -7,6 -3,3 C-1,5 1,3 1,-2 Z", "#ffe04a"))
    s.part("sign1", dot(0, 0, 27, fill="#d8f4ff", stroke=INK, w=4.6) + "".join(at(0, 0, line("M0,0 V-17 M0,-10 L-5,-15 M0,-10 L5,-15", "#2f8ad8", 4), a) for a in range(0, 360, 60)))
    s.part("sign2", dot(0, 0, 27, fill="#ffe6f6", stroke=INK, w=4.6) + dot(-6, 3, 10, fill="#9ae0ff", stroke=INK, w=3) + dot(8, -8, 7, fill="#d8f7ff", stroke=INK, w=3) + dot(10, 9, 5, fill="#fff", stroke=INK, w=2.6) + dot(-9, 0, 3, fill="#fff"))
    # The button.
    s.part("btn_a", s.cel(oval(0, 0, 24, 24), "#56c95e", "#2f8f43", "", 5, -2, -5) + line("M-8,10 L0,-11 L8,10 M-5,3 H5", "#fff", 5.4))
    s.part("tick", line("M-18,2 L-5,15 L20,-15", INK, 20) + line("M-18,2 L-5,15 L20,-15", "#6fe06a", 9))
    s.part("lock", path("M-15,-4 V-14 C-15,-34 15,-34 15,-14 V-4", "none", INK, 15) + path("M-15,-4 V-14 C-15,-34 15,-34 15,-14 V-4", "none", "#d8dfee", 6) + s.cel(box(-24, -6, 48, 36, 9), "#ffd23b", "#d9921c", dot(0, 8, 5, fill=INK) + path("M-3,8 H3 L5,20 H-5 Z", INK), 5, -3, -3))
    # Speeds for the day.
    s.part("snail", s.cel("M-38,22 C-34,8 -20,14 -12,12 C10,10 24,14 30,2 C28,-8 30,-16 36,-16 C46,-14 46,8 36,18 C28,26 -20,28 -38,22 Z", "#ffd98a", "#d99c4a", "", 4.6, -3, -3) + line("M34,-14 L30,-28 M40,-14 L44,-27", INK, 5) + dot(30, -29, 4, fill="#fff", stroke=INK, w=3) + dot(44, -28, 4, fill="#fff", stroke=INK, w=3) + s.cel(oval(-4, -6, 23, 22), "#ff8fb8", "#cc4a80", line("M-4,-6 C0,-12 8,-8 6,0 C2,10 -14,8 -15,-6 C-15,-18 0,-24 10,-17", "#a83468", 4), 4.6, -3, -3) + line("M34,8 C36,10 39,10 41,8", INK, 3))
    s.part("hare", s.cel("M-6,-18 C-22,-28 -34,-46 -26,-50 C-14,-50 0,-34 4,-20 Z", "#e8d8c8", "#b89c88", "", 4.6, -2, -2) + s.cel("M8,-20 C0,-38 0,-54 9,-54 C20,-50 22,-32 18,-18 Z", "#e8d8c8", "#b89c88", path("M10,-22 C6,-36 7,-46 10,-47 C15,-42 16,-30 14,-20 Z", "#ff9cb4"), 4.6, -2, -2) + s.cel("M-24,4 C-24,-16 -4,-24 12,-22 C30,-20 38,-6 36,6 C32,22 -20,26 -24,4 Z", "#f6ebdf", "#c8ae98", "", 4.6, -3, -4) + dot(16, -6, 4, 5.4, INK) + dot(15, -8, 1.4, fill="#fff") + dot(35, 1, 4, 3, "#ff8fa8", INK, 2.6) + line("M-46,-8 H-32 M-50,4 H-34 M-46,16 H-32", INK, 5))
    s.part("child", s.cel(oval(0, 4, 26, 25), "#24c3a4", "#168a76", "", 4.6, -4, -4, "#7ff0d2") + path("M-14,-18 L-20,-36 L-6,-23 Z M14,-18 L20,-36 L6,-23 Z", "#ffe3a8", INK, 4) + dot(-9, 0, 5, 6, "#fff", INK, 2.4) + dot(9, 0, 5, 6, "#fff", INK, 2.4) + dot(-8, 1, 2.4, 3, INK) + dot(10, 1, 2.4, 3, INK) + line("M-8,14 C-4,19 4,19 8,14", INK, 3.6))
    s.part("child2", s.cel(oval(0, 4, 26, 25), "#f2659f", "#b83a78", "", 4.6, -4, -4, "#ffb0d2") + path("M-14,-18 L-20,-36 L-6,-23 Z M14,-18 L20,-36 L6,-23 Z", "#ffe3a8", INK, 4) + dot(-9, 0, 5, 6, "#fff", INK, 2.4) + dot(9, 0, 5, 6, "#fff", INK, 2.4) + dot(-8, 1, 2.4, 3, INK) + dot(10, 1, 2.4, 3, INK) + line("M-8,14 C-4,19 4,19 8,14", INK, 3.6))
    s.part("candle", s.cel(box(-14, -20, 28, 60, 6), "#ffffff", "#c9cfe8", path("M-20,-10 L20,-20 V-8 L-20,4 Z M-20,14 L20,4 V16 L-20,28 Z", "#ff7f9c"), 5, -4, -3) + line("M0,-22 V-30", INK, 5), (0, 40))
    s.part("wick_fire", s.toon("M-1,-24 C9,-14 13,-6 10,2 C7,10 -8,10 -11,2 C-13,-6 -5,-12 -1,-24 Z", "#ff9a2e", path("M0,-8 C5,-2 6,4 0,6 C-6,4 -5,-2 0,-8 Z", "#fff3a6"), 4), (0, 8))
    s.part("gust", line("M-60,-14 H20 C40,-14 42,-38 24,-38 C12,-38 10,-24 20,-22 M-74,4 H48 C70,4 72,30 52,32 C40,32 38,18 48,16 M-50,22 H8", "#ffffff", 7))
    s.part("drop", path("M0,-18 C10,-2 14,6 11,12 C7,21 -7,21 -11,12 C-14,6 -10,-2 0,-18 Z", "#fff"))
    s.part("crumb", s.toon("M-9,-4 L2,-10 L10,-2 L6,9 L-6,8 Z", "#fff", "", 3))
    return [s]
