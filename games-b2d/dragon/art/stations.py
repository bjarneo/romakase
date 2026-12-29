"""What stands on the floor: the stove with its face, the ice table, the cauldron and the crates. (0, 0) is on the floor."""
from pen import INK, Sheet, at, box, bumps, dot, line, oval, path, smooth, star, tufts

W = 5.2


def stove(s):
    leg = s.cel("M-10,-6 H12 L8,24 C6,32 -8,32 -9,24 Z", "#8a4a2c", "#5a2c1c", "", W, -3, 0)
    s.part("stove", at(-56, 8, leg, 8) + at(56, 8, leg, -8, -1, 1) + s.cel("M-82,-40 C-88,-10 -82,18 -66,24 C-30,32 30,32 66,24 C82,18 88,-10 82,-40 Z", "#e8804a", "#a94a2a", path("M-90,14 C-40,26 40,26 90,14 V40 H-90 Z", "#8f3c24") + "".join(dot(x, y, 4, 4, "#ffd9a0") for x, y in ((-70, -22), (70, -22), (-66, 4), (66, 4))) + path(box(-48, -30, 96, 50, 22), "#a94a2a") + path(box(-45, -27, 90, 45, 20), "#5a2430"), W, -7, -5, "#ffb078") + s.cel("M-90,-38 C-92,-52 -60,-60 0,-60 C60,-60 92,-52 90,-38 C84,-24 -84,-24 -90,-38 Z", "#ffb45c", "#c86a2c", dot(0, -46, 66, 9, "#8f3c24"), W, 0, -4), (0, 0))
    s.part("glow_in", path(box(-43, -25, 86, 41, 19), "#ff8a2a") + dot(0, 14, 34, 14, "#ffd24a"), (0, 0))
    # The copper pan: the back, and the front edge that hides the lower part of the food.
    s.part("pan_back", line("M62,-6 L108,-26", INK, 17) + line("M62,-6 L108,-26", "#6b3a26", 7) + dot(110, -27, 6, fill="#ffd9a0", stroke=INK, w=4) + s.cel(oval(0, 0, 70, 20), "#ffb070", "#d2703c", path(oval(0, 3, 59, 14), "#7a3222") + path(oval(0, 6, 54, 11), "#93432c"), W, -2, -3), (0, 0))
    s.part("pan_front", s.cel("M-70,2 C-66,18 -30,23 0,23 C30,23 66,18 70,2 C70,14 66,26 54,31 C30,38 -30,38 -54,31 C-66,26 -70,14 -70,2 Z", "#f0904e", "#b04e2c", line("M-56,17 C-40,26 -16,29 2,29", "#ffd0a0", 5), W, -4, -2), (0, 0))


def ice(s):
    s.part("table", s.cel("M-76,-44 L-84,18 L-58,26 L-30,18 L0,28 L32,18 L60,26 L84,16 L76,-44 Z", "#9fe4ff", "#4e9fd8", path("M-90,-20 L-40,-8 L-20,30 H-90 Z", "#c4f1ff") + path("M30,-50 L52,-10 L44,40 H100 V-50 Z", "#6cbdea") + line("M-60,-30 L-46,-12 M48,-34 L58,-18 M-16,0 L-4,16", "#f0fdff", 5), W, -5, -4, "#e6fbff") + s.cel("M-90,-38 C-92,-52 -60,-60 0,-60 C60,-60 92,-52 90,-38 C86,-30 76,-28 70,-22 C64,-12 56,-20 52,-26 C40,-28 34,-16 28,-14 C20,-14 20,-26 10,-27 C-6,-28 -10,-18 -18,-10 C-26,-6 -28,-24 -38,-26 C-48,-28 -52,-18 -60,-18 C-68,-20 -72,-28 -90,-38 Z", "#ffffff", "#c2dcf6", "", W, 0, -5), (0, 0))
    s.part("bowl_back", s.cel(oval(0, 0, 70, 20), "#f2fbff", "#a6d2f0", path(oval(0, 3, 59, 14), "#3f86c0") + path(oval(0, 6, 54, 11), "#5aa6dc"), W, -2, -3), (0, 0))
    s.part("bowl_front", s.cel("M-70,2 C-66,18 -30,23 0,23 C30,23 66,18 70,2 C70,18 60,32 44,36 C24,41 -24,41 -44,36 C-60,32 -70,18 -70,2 Z", "#c9ecff", "#6fb4e2", line("M-56,18 C-40,28 -16,31 2,31", "#ffffff", 5) + path(star(24, 29, 7, 6, .3), "#fff"), W, -4, -2), (0, 0))


def cauldron(s):
    s.part("big_back", s.cel(oval(0, 0, 140, 36), "#ffc36a", "#c9702c", path(oval(0, 5, 124, 27), "#7a3222") + path(oval(0, 10, 118, 23), "#9a452c"), 6.5, -3, -5), (0, 0))
    ring = lambda x, m: s.toon(oval(x, 40, 19, 22), "#ffd23b", path(oval(x, 40, 9, 11), INK), W)
    s.part("big_front", ring(-150, -1) + ring(150, 1) + line("M-84,104 L-96,128 M84,104 L96,128", INK, 24) + line("M-84,104 L-96,128 M84,104 L96,128", "#8a4a2c", 12) + s.cel("M-140,2 C-132,34 -60,42 0,42 C60,42 132,34 140,2 C150,60 118,118 60,124 C20,129 -20,129 -60,124 C-118,118 -150,60 -140,2 Z", "#f0904e", "#a8462a", line("M-120,36 C-80,58 -30,64 10,63", "#ffd0a0", 9) + "".join(dot(x, y, 6, 6, "#ffd9a0") for x, y in ((-112, 60), (112, 60), (-88, 92), (88, 92))), 6.5, -10, -7, "#ffb57e"), (0, 0))


def faces(s):
    """The face of a stove shows how done the food is. A picture for each state."""
    eye = lambda x, y, r=9: dot(x, y, r, r * 1.15, "#fff8e0") + dot(x, y + 1, r * .55, r * .7, INK) + dot(x - 2, y - 3, r * .22, fill="#fff")
    c = "#ffe6b8"
    s.part("w_sleep", line("M-26,-8 C-22,-3 -16,-3 -12,-8 M12,-8 C16,-3 22,-3 26,-8", c, 4.4) + dot(0, 6, 4, 3, c), (0, 0))
    s.part("w_hungry", eye(-19, -8) + eye(19, -8) + path("M-9,4 C-4,2 4,2 9,4 C9,14 -9,14 -9,4 Z", "#ffb0a0", c, 3), (0, 0))
    s.part("w_ooh", eye(-19, -8, 10) + eye(19, -8, 10) + dot(0, 8, 5, 6, "#ffb0a0", c, 3), (0, 0))
    s.part("w_star", path(star(-20, -6, 13, 5, .5), "#ffe04a", INK, 2.4) + path(star(20, -6, 13, 5, .5), "#ffe04a", INK, 2.4) + path("M-13,3 C-6,6 6,6 13,3 C12,17 -12,17 -13,3 Z", "#ff8f9c", c, 3), (0, 0))
    s.part("w_fear", eye(-19, -7, 11) + eye(19, -7, 11) + line("M-32,-22 L-14,-26 M32,-22 L14,-26", c, 4) + line("M-12,10 C-8,5 -4,13 0,9 C4,5 8,13 12,9", c, 4), (0, 0))
    s.part("w_dizzy", line("M-27,-14 L-13,-2 M-13,-14 L-27,-2 M13,-14 L27,-2 M27,-14 L13,-2", c, 4.6) + line("M-10,11 C-4,6 4,6 10,11", c, 4.4), (0, 0))


def crates(s):
    """One kind for each kitchen: a box of wood, a barrel, and a basket on a small cloud. The thing lies on top."""
    s.part("crate0", s.cel(box(-50, -34, 100, 66, 8), "#c98246", "#8a4c28", line("M-56,-10 H56 M-56,12 H56", "#8a4c28", 4) + path("M-40,-40 H-26 V40 H-40 Z M26,-40 H40 V40 H26 Z", "#e2a468") + "".join(dot(x, y, 3, fill="#5f3018") for x in (-33, 33) for y in (-22, 1, 22)), W, -4, -4, "#f0bc84") + s.cel(oval(0, -34, 53, 13), "#ffdca4", "#d49a5c", path(oval(0, -32, 43, 8), "#6a3820"), W, 0, -3), (0, 0))
    s.part("crate1", s.cel("M-46,-34 C-58,-10 -56,14 -44,32 H44 C56,14 58,-10 46,-34 Z", "#b06a3c", "#74401f", line("M-20,-40 C-26,-10 -26,14 -20,40 M20,-40 C26,-10 26,14 20,40", "#74401f", 4) + path("M-70,-20 C-30,-12 30,-12 70,-20 V-8 C30,0 -30,0 -70,-8 Z M-70,10 C-30,18 30,18 70,10 V22 C30,30 -30,30 -70,22 Z", "#c8d2e6"), W, -5, -3, "#d8925c") + s.cel(oval(0, -34, 49, 13), "#e2a468", "#a8683a", path(oval(0, -32, 40, 8), "#4e2a18"), W, 0, -3), (0, 0))
    s.part("crate2", s.cel(bumps(0, 28, 56, 15, 10, .3, .1, 6), "#ffffff", "#b9cdf0", "", W, -3, -5) + s.cel("M-48,-34 L-38,20 C-20,28 20,28 38,20 L48,-34 Z", "#ffd98a", "#d99c4a", line("M-54,-20 L54,-12 M-54,-4 L54,4 M-34,-34 L-24,26 M-10,-34 L-7,26 M14,-34 L10,26 M36,-34 L26,26", "#d99c4a", 4), W, -5, -3, "#fff0c0") + s.cel(oval(0, -34, 52, 13), "#ff9cc0", "#d85a8c", path(oval(0, -32, 42, 8), "#8a4c58"), W, 0, -3), (0, 0))


def pet(s):
    """The small animal of soot that eats what is burnt."""
    s.part("soot_body", line("M-8,-52 C-12,-62 -8,-68 -14,-74 M8,-52 C12,-62 8,-68 14,-74", INK, 5) + path(tufts(0, -28, 32, 27, 17, .24, .16, 9), "#33283f") + path(tufts(-4, -31, 25, 19, 15, .16, .16, 3), "#4a3c5a") + dot(-14, -75, 5, fill="#ff9a2e", stroke=INK, w=3) + dot(14, -75, 5, fill="#ff9a2e", stroke=INK, w=3), (0, 0))
    s.part("soot_foot", s.cel("M-10,2 C-12,-8 12,-8 11,2 C10,7 -9,7 -10,2 Z", "#ff9a2e", "#c8641a", "", 3.6, -2, -2), (0, 0))
    s.part("soot_mouth", s.toon("M-17,-6 C-10,-11 10,-11 17,-6 C18,12 8,17 0,17 C-8,17 -18,12 -17,-6 Z", "#7a1a34", path(oval(0, 15, 11, 8), "#ff6f8c") + path("M-14,-12 L-8,-2 L-2,-12 Z M2,-12 L8,-2 L14,-12 Z", "#fff"), 3.6), (0, 0))


def sheets():
    s = Sheet("stations", (-190, -150, 380, 300), 0.72)
    stove(s)
    ice(s)
    cauldron(s)
    faces(s)
    crates(s)
    pet(s)
    return [s]
