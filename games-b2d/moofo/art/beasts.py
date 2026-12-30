"""The beings of the farms. Each one looks to the right and is made of parts, which the game moves."""
from pen import INK, Sheet, at, blob, box, curls, dot, ell, line, path, poly, rope, shine, star_, tufts

PINK, PINK2 = "#ffa9b4", "#e97a8e"
COWS = [
    dict(coat="#fff6ea", patch="#4a3346", leg="#fff6ea", hoof="#4a3346", face="#fff6ea", side="#4a3346", horn="#ffe2a6", tuft="#4a3346"),
    dict(coat="#c9793f", patch="#fff0d6", leg="#c9793f", hoof="#4a2a22", face="#c9793f", side="#fff0d6", horn="#ffe9bd", tuft="#8a4a26"),
    dict(coat="#ffe9c9", patch="#ff9a4a", leg="#ffe9c9", hoof="#7a4636", face="#ffe9c9", side="#ff9a4a", horn="#fff6dd", tuft="#ff9a4a"),
]
BODY = "M-41,-5 C-43,-25 -26,-28 0,-26 C22,-28 41,-26 41,-3 C42,17 28,24 2,24 C-26,25 -40,18 -41,-5 Z"
SKULL = "M-9,-30 C-10,-46 6,-52 20,-51 C37,-51 46,-41 44,-26 C44,-16 47,-8 44,2 C40,12 6,13 0,2 C-6,-8 -9,-18 -9,-30 Z"


def cow(s, name, c, w=4.5, rich=False):
    """The body, the head, the leg, the ear and the tail of a cow."""
    udder = s.toon("M-22,18 C-24,34 -4,36 -2,18 Z", PINK, dot(-17, 31, 3, 4, PINK2) + dot(-8, 31, 3, 4, PINK2), w * .8, shade=0)
    patch = path("M-46,-14 C-34,-6 -20,-10 -16,-20 C-13,-30 -30,-36 -46,-30 Z", c["patch"]) + path("M2,-2 C10,-14 28,-12 30,2 C31,14 14,18 6,12 C0,8 -2,4 2,-2 Z", c["patch"]) + path("M-34,30 C-34,14 -18,10 -14,18 C-12,26 -20,32 -34,30 Z", c["patch"])
    if rich:
        patch += path("M22,-30 C22,-20 36,-16 46,-22 L46,-36 L22,-36 Z", c["patch"]) + dot(-6, -16, 4, 3, c["patch"]) + dot(-26, 4, 5, 4, c["patch"])
    s.part(f"{name}_body", udder + s.toon(BODY, c["coat"], patch, w))
    horns = s.toon("M-2,-44 C-12,-50 -13,-60 -8,-67 C-4,-61 2,-56 8,-50 Z", c["horn"], "", w * .85) + s.toon("M32,-48 C38,-54 42,-58 42,-67 C50,-62 50,-50 42,-43 Z", c["horn"], "", w * .85)
    face = path("M18,-60 C30,-44 26,-22 30,-12 L60,-10 L60,-60 Z", c["side"])
    if name.startswith("cow1") or c is COWS[1]:
        face = path("M12,-60 C16,-40 14,-22 12,-12 L32,-12 C30,-24 30,-40 30,-60 Z", c["side"])
    muzzle = s.toon("M-6,-4 C-8,-16 6,-19 20,-19 C36,-19 50,-16 49,-3 C48,12 34,17 20,17 C6,17 -5,10 -6,-4 Z", PINK, "", w * .8, sy=-5)
    muzzle += dot(12, -8, 3.4, 4.2, PINK2) + dot(31, -8, 3.4, 4.2, PINK2)
    tuft = s.toon("M8,-46 C2,-54 8,-60 14,-57 C16,-64 25,-64 27,-57 C33,-59 36,-51 30,-46 C24,-39 14,-39 8,-46 Z", c["tuft"], "", w * .8)
    s.part(f"{name}_head", horns + s.toon(SKULL, c["face"], face, w) + muzzle + tuft, (4, -8))
    s.part(f"{name}_leg", s.toon("M-8,-6 L8,-6 L8,24 C8,27 -8,27 -8,24 Z", c["leg"], path("M-12,13 H12 V30 H-12 Z", c["hoof"]), w, sy=-3))
    s.part(f"{name}_ear", s.toon("M2,4 C-6,8 -22,8 -27,0 C-24,-9 -8,-10 2,-5 Z", c["patch"] if c is not COWS[1] else c["coat"], path("M-3,2 C-9,4 -18,4 -21,0 C-18,-4 -9,-5 -3,-2 Z", PINK), w * .85))
    s.part(f"{name}_tail", rope("M0,0 C-10,2 -14,12 -13,26", c["coat"], 4.5, w * .75) + s.toon("M-18,24 C-8,20 -5,30 -9,42 C-12,46 -16,46 -20,42 C-24,34 -23,28 -18,24 Z", c["tuft"], "", w * .75))


def sheep(s):
    wool, shade = "#fbf4ff", "#cfc2ea"
    marks = "".join(line(f"M{x - 7},{y} C{x - 7},{y - 9} {x + 6},{y - 9} {x + 6},{y - 1} C{x + 6},{y + 4} {x},{y + 4} {x},{y}", shade, 3.4) for x, y in ((-20, -8), (2, -14), (20, -2), (-8, 8), (-28, 10), (12, 14)))
    s.part("sheep_body", s.toon(curls(0, 0, 35, 23, 12, .3, .2, 4), wool, marks))
    face = "M-6,-22 C-6,-38 6,-42 18,-42 C32,-42 42,-34 42,-20 C42,-4 36,12 20,13 C6,13 -4,0 -6,-22 Z"
    cap = s.toon(curls(16, -37, 20, 10, 8, .38, .1, 7), wool, line("M8,-38 C8,-44 16,-44 16,-38 M22,-36 C22,-41 28,-41 28,-36", shade, 3))
    s.part("sheep_head", s.toon(face, "#5a4a78", path("M4,-2 C6,-12 36,-12 38,-2 L38,20 L0,20 Z", "#7a689c")) + dot(15, -1, 2.6, 3.4, "#2b1d3f") + dot(27, -1, 2.6, 3.4, "#2b1d3f") + cap, (4, -8))
    s.part("sheep_leg", s.toon("M-6,-6 L6,-6 L6,21 C6,24 -6,24 -6,21 Z", "#5a4a78", path("M-12,14 H12 V30 H-12 Z", "#2b1d3f"), 4.5, sy=-3))
    s.part("sheep_ear", s.toon("M2,4 C-6,8 -20,9 -24,2 C-22,-6 -8,-8 2,-5 Z", "#5a4a78", path("M-3,2 C-9,4 -16,4 -18,1 C-15,-3 -9,-4 -3,-2 Z", PINK2), 4))
    s.part("sheep_tail", s.toon(curls(-4, 0, 8, 7, 6, .3, 0, 3), wool, "", 4))


def pig(s):
    a, b = "#ff9fb0", "#f0748c"
    s.part("pig_body", s.toon("M-37,0 C-39,-22 -20,-27 0,-27 C22,-27 38,-22 37,1 C37,18 22,24 0,24 C-24,24 -36,18 -37,0 Z", a, path("M-44,-4 C-30,2 -22,-6 -26,-16 C-28,-24 -38,-24 -44,-20 Z", b, more='opacity=".55"') + dot(8, 8, 9, 7, b, more='opacity=".4"')))
    snout = s.toon("M12,-14 C12,-22 22,-24 30,-24 C40,-24 47,-21 47,-12 C47,-3 40,0 30,0 C20,0 12,-4 12,-14 Z", "#ffc0ca", "", 4, sy=-4) + dot(24, -12, 3, 5, "#b8455f") + dot(36, -12, 3, 5, "#b8455f")
    s.part("pig_head", s.toon("M-10,-20 C-10,-40 4,-46 19,-46 C36,-46 46,-36 45,-20 C44,-2 34,8 18,8 C2,8 -10,-2 -10,-20 Z", a) + snout, (2, -12))
    s.part("pig_leg", s.toon("M-7,-6 L7,-6 L7,17 C7,20 -7,20 -7,17 Z", a, path("M-12,10 H12 V30 H-12 Z", "#a83d58"), 4.5, sy=-3))
    s.part("pig_ear", s.toon("M6,3 C-2,8 -16,14 -19,8 C-20,-2 -10,-12 4,-9 Z", b, "", 4))
    s.part("pig_tail", rope("M2,0 C-8,-2 -14,6 -8,9 C-2,11 -4,-2 -14,0 C-18,1 -20,5 -19,9", a, 4, 3.4))


def chicken(s):
    tail = s.toon("M-16,-8 C-28,-14 -36,-28 -30,-36 C-24,-34 -20,-28 -18,-24 C-18,-34 -12,-38 -6,-36 C-6,-26 -4,-18 -2,-12 Z", "#f0503c", "", 4)
    s.part("chicken_body", tail + s.toon("M-22,-4 C-22,-20 -8,-22 4,-22 C18,-22 24,-10 22,2 C20,14 10,19 -2,19 C-16,19 -22,10 -22,-4 Z", "#fff3dc", path("M-26,6 C-14,14 8,14 24,2 L24,30 L-26,30 Z", "#ffd9a0")))
    comb = s.toon("M-2,-30 C-8,-38 -2,-44 3,-40 C4,-48 13,-48 14,-40 C20,-44 25,-37 18,-30 Z", "#f0503c", "", 4)
    beak = s.toon("M20,-20 C30,-20 34,-14 36,-10 C30,-6 24,-6 18,-8 Z", "#ffb42e", line("M20,-13 H34", "#c9761a", 2.4), 3.6)
    wattle = s.toon("M15,-7 C22,-6 22,6 16,7 C10,6 10,-4 15,-7 Z", "#f0503c", "", 3.4)
    s.part("chicken_head", comb + beak + s.toon("M-10,-17 C-10,-30 0,-34 9,-34 C20,-34 27,-27 26,-16 C25,-4 18,4 6,5 C-6,5 -10,-5 -10,-17 Z", "#fff3dc") + wattle, (2, -2))
    s.part("chicken_leg", line("M0,-4 V14 M0,14 L10,16 M0,14 L-6,17", INK, 8.4) + line("M0,-4 V14 M0,14 L10,16 M0,14 L-6,17", "#ffb42e", 3.6))
    s.part("chicken_wing", s.toon("M8,-6 C2,-13 -14,-12 -22,-2 C-20,2 -17,3 -14,3 C-14,7 -9,9 -6,8 C-2,12 10,8 8,-6 Z", "#ffe4b4", "", 4))
    s.part("chicken_ear", dot(0, 0, 1, 1, "#fff3dc"))
    s.part("chicken_tail", dot(0, 0, 1, 1, "#f0503c"))


def bull(s):
    a, b = "#7a3f3a", "#57282c"
    s.part("bull_body", s.toon("M-50,2 C-52,-16 -36,-20 -16,-22 C0,-40 36,-42 48,-20 C56,0 48,22 26,26 C0,28 -20,24 -34,22 C-46,20 -50,14 -50,2 Z", a, path("M-6,-50 C-8,-20 10,10 40,34 L70,30 L70,-50 Z", b, more='opacity=".7"')))
    horns = s.toon("M0,-44 C-20,-44 -32,-58 -27,-78 C-18,-66 -6,-62 8,-56 Z", "#fff0cd", path("M-30,-80 L-22,-60 L-34,-58 Z", "#c9a878")) + s.toon("M34,-50 C46,-54 56,-62 58,-79 C70,-62 62,-46 46,-40 Z", "#fff0cd", path("M56,-80 L70,-62 L56,-64 Z", "#c9a878"))
    head = "M-12,-28 C-13,-48 4,-56 20,-56 C40,-56 52,-44 50,-26 C50,-14 52,-6 49,4 C44,16 6,17 0,4 C-7,-8 -12,-16 -12,-28 Z"
    muzzle = s.toon("M-4,0 C-6,-14 8,-18 23,-18 C40,-18 54,-13 53,1 C52,16 38,22 23,22 C8,22 -3,14 -4,0 Z", "#e8b49a", "", 4, sy=-5) + dot(14, -4, 4, 5, "#6b2d30") + dot(33, -4, 4, 5, "#6b2d30")
    ring = line("M16,4 C14,18 33,18 31,4", INK, 9) + line("M16,4 C14,18 33,18 31,4", "#ffd34a", 4)
    tuft = s.toon("M4,-50 C-2,-60 8,-66 14,-61 C18,-70 30,-68 31,-60 C40,-62 42,-52 34,-48 C26,-40 12,-41 4,-50 Z", "#2f1720", "", 4)
    s.part("bull_head", horns + s.toon(head, a, path("M-20,-20 C0,-14 0,20 0,20 L-20,20 Z", b)) + muzzle + ring + tuft, (4, -8))
    s.part("bull_leg", s.toon("M-10,-8 L10,-8 L9,26 C9,29 -9,29 -9,26 Z", a, path("M-14,14 H14 V34 H-14 Z", "#2f1720"), 4.5, sy=-3))
    s.part("bull_ear", s.toon("M2,4 C-6,8 -20,9 -24,2 C-22,-7 -8,-9 2,-5 Z", b, path("M-3,2 C-9,4 -16,4 -18,1 C-15,-3 -9,-4 -3,-2 Z", "#e8b49a"), 4))
    s.part("bull_tail", rope("M0,0 C-12,4 -16,16 -14,30", a, 5, 3.6) + s.toon("M-20,28 C-9,24 -5,36 -10,47 C-13,51 -18,51 -22,47 C-26,38 -25,32 -20,28 Z", "#2f1720", "", 3.6))


def goat(s):
    a, b, c = "#c8d2e4", "#96a4c4", "#6f7ca4"
    s.part("goat_body", s.toon("M-35,-2 C-37,-20 -22,-23 0,-22 C20,-24 35,-20 35,0 C35,16 22,22 0,22 C-24,22 -34,16 -35,-2 Z", a, path("M-12,-30 C-16,-10 -14,10 -8,30 L12,30 C6,10 6,-12 10,-30 Z", b) + line("M-26,10 L-29,18 M-20,12 L-22,21 M22,10 L24,19 M28,6 L31,14", b, 3.6)))
    horns = "".join(s.toon(d, "#e9c98e", line(r, "#b98d4c", 2.6), 4) for d, r in (("M-2,-36 C-14,-46 -28,-46 -34,-36 C-33,-56 -10,-64 8,-46 Z", "M-9,-52 L-6,-42 M-18,-52 L-17,-44"), ("M12,-42 C6,-56 -6,-62 -16,-60 C-4,-74 20,-70 24,-46 Z", "M2,-66 L2,-56 M11,-62 L8,-53")))
    beard = s.toon("M8,4 C6,18 12,28 18,32 C26,26 30,14 28,2 Z", "#f2f5fb", line("M14,10 L17,24 M21,10 L20,22", b, 2.6), 4)
    face = "M-8,-22 C-9,-38 4,-44 16,-44 C31,-44 39,-36 38,-24 C38,-12 41,-6 38,2 C33,11 8,11 3,2 C-3,-6 -8,-12 -8,-22 Z"
    s.part("goat_head", horns + beard + s.toon(face, a, path("M10,-50 C14,-34 13,-20 12,-14 L25,-14 C23,-24 24,-38 24,-50 Z", "#f2f5fb") + path("M0,-6 C10,-12 34,-12 44,-6 L44,20 L0,20 Z", "#f2f5fb")) + dot(17, -3, 2.6, 3.4, c) + dot(28, -3, 2.6, 3.4, c), (3, -8))
    s.part("goat_leg", s.toon("M-6,-6 L6,-6 L6,22 C6,25 -6,25 -6,22 Z", a, path("M-12,14 H12 V30 H-12 Z", "#3c3558"), 4.5, sy=-3))
    s.part("goat_ear", s.toon("M2,3 C-6,10 -20,12 -25,6 C-22,-3 -8,-8 2,-5 Z", b, path("M-4,2 C-9,6 -16,7 -19,5 C-15,0 -9,-3 -4,-2 Z", PINK), 4))
    s.part("goat_tail", s.toon("M4,4 C-6,4 -14,-4 -14,-14 C-6,-14 4,-10 6,-4 Z", "#f2f5fb", "", 4))


def dog(s):
    a, b, c = "#e0954e", "#fff0d8", "#8a4c26"
    s.part("dog_body", s.toon("M-27,-2 C-28,-15 -16,-17 0,-16 C16,-17 27,-14 27,1 C27,12 16,16 0,16 C-18,16 -26,11 -27,-2 Z", a, path("M4,20 C6,4 18,-2 34,0 L34,24 Z", b) + path("M-18,-20 C-16,-6 -2,-4 2,-20 Z", c)) + "")
    s.part("dog_head", s.toon("M-10,-16 C-10,-32 2,-37 14,-37 C28,-37 35,-29 34,-18 C44,-16 48,-10 46,-3 C44,6 34,8 18,8 C0,8 -10,0 -10,-16 Z", a, path("M14,-44 C10,-30 18,-22 16,-12 C22,-14 30,-18 50,-20 L50,14 L4,14 C6,4 4,-6 6,-14 C0,-24 4,-36 8,-44 Z", b)) + s.toon("M36,-17 C46,-19 51,-12 46,-8 C41,-5 35,-9 36,-17 Z", "#33202e", "", 3, rim=0.7, shade=0), (0, -6))
    s.part("dog_leg", s.toon("M-5,-5 L5,-5 L5,14 C9,14 9,18 5,18 L-5,18 Z", a, path("M-12,9 H12 V30 H-12 Z", b), 4.2, sy=-3))
    s.part("dog_ear", s.toon("M6,-4 C-4,-10 -14,-4 -16,8 C-17,18 -8,22 -2,16 C4,10 8,4 6,-4 Z", c, "", 4))
    s.part("dog_tail", s.toon("M4,4 C-8,4 -18,-6 -18,-20 C-8,-20 4,-10 7,-3 Z", a, path("M-22,-24 L-4,-22 L-18,-6 Z", b), 4))
    s.part("collar", line("M-8,0 C-2,5 8,5 14,0", INK, 11) + line("M-8,0 C-2,5 8,5 14,0", "#ff4d5e", 5) + dot(4, 8, 5, 5, "#ffd34a", INK, 3))


def people(s):
    skin, skin2 = "#ffc9a2", "#e89a78"
    # The farmer comes in a nightshirt, with a cap that has a ball at its end.
    for name in ("farmer", "guard"):
        night = name == "farmer"
        coat = "#8fc6ff" if night else "#3d4f9c"
        if night:
            stripes = "".join(line(f"M{x},-40 C{x - 2},0 {x - 1},20 {x * 1.25},44", "#fff", 6) for x in (-20, -7, 7, 20))
            body = s.toon("M-17,-30 C-22,-10 -30,10 -29,27 C-20,33 -12,25 -4,31 C6,25 14,33 29,26 C29,8 22,-12 17,-30 C8,-36 -8,-36 -17,-30 Z", coat, stripes)
            body += dot(1, -14, 2.4, fill=INK) + dot(1, 0, 2.4, fill=INK)
        else:
            body = s.toon("M-18,-30 C-27,-12 -29,8 -27,27 C-14,31 14,31 27,27 C29,8 26,-12 18,-30 C8,-36 -8,-36 -18,-30 Z", coat, path("M-40,8 H40 V16 H-40 Z", "#26316b") + path("M-6,-40 L0,-20 L6,-40 Z", "#fff")) + s.toon(box(-6, 6, 13, 12, 3), "#ffd34a", "", 3) + dot(0, -8, 2.6, fill="#ffd34a") + s.toon(star_(-14, -14, 7), "#ffd34a", "", 2.6, shade=0)
        s.part(f"{name}_body", body)
        head = "M-27,-26 C-28,-46 -14,-54 2,-54 C20,-54 31,-44 30,-26 C30,-8 18,4 2,4 C-16,4 -27,-8 -27,-26 Z"
        ear = s.toon(ell(-25, -22, 7, 9), skin, dot(-25, -21, 3, 5, skin2), 4)
        nose = s.toon("M12,-26 C22,-32 34,-25 32,-16 C29,-8 14,-10 12,-18 Z", "#ff9c86", "", 3.6)
        brush = s.toon("M6,-10 C12,-16 20,-14 23,-10 C28,-14 38,-12 40,-2 C34,2 28,2 23,-2 C16,4 6,4 0,-2 C0,-6 2,-9 6,-10 Z", "#fff4e4" if night else "#6e3b22", "", 3.6)
        if night:
            hat = s.toon("M-31,-36 C-32,-62 -8,-72 12,-64 C2,-78 -26,-82 -44,-64 C-50,-56 -52,-46 -50,-38 C-46,-44 -42,-48 -36,-50 Z M-31,-36 C-32,-62 -4,-76 18,-60 C30,-52 34,-44 33,-36 Z", "#ff6a7c", line("M-20,-60 C-10,-46 -8,-40 -8,-34 M4,-66 C10,-54 12,-46 12,-34", "#fff", 6))
            hat += s.toon("M-34,-34 C-34,-42 -30,-43 0,-43 C32,-43 36,-42 36,-34 C36,-27 30,-28 2,-28 C-28,-28 -34,-27 -34,-34 Z", "#fff", "", 4) + s.toon(curls(-50, -33, 7, 7, 7, .3), "#fff", "", 4)
        else:
            hat = s.toon("M-28,-42 C-42,-58 -20,-72 4,-72 C28,-72 46,-60 32,-42 Z", "#3d4f9c", "") + s.toon("M-30,-36 C-30,-46 -22,-47 2,-47 C28,-47 34,-46 34,-36 Z", "#26316b", "") + s.toon("M4,-38 C22,-42 44,-38 47,-29 C34,-33 16,-31 6,-32 Z", "#1c2247", "", 3.8) + s.toon(star_(4, -57, 9), "#ffd34a", "", 3, shade=0)
        s.part(f"{name}_head", ear + s.toon(head, skin, path("M-34,-8 C-16,4 20,4 34,-10 L34,10 L-34,10 Z", skin2, more='opacity=".5"')) + nose + brush + hat, (0, -2))
        s.part(f"{name}_arm", s.toon("M-7,-6 C-2,-10 6,-9 8,-3 L10,22 C8,28 -6,28 -8,22 Z", coat, line("M-10,18 H12", "#fff" if night else "#26316b", 6)) + s.toon(ell(1, 31, 8, 8), skin, "", 4))
    s.part("man_leg", s.toon("M-6,-6 L6,-6 L6,16 L-6,16 Z", skin, "", 4.2))
    # The slipper is a pink rabbit.
    ears = s.toon("M-4,-8 C-14,-14 -26,-24 -22,-30 C-14,-32 -4,-20 2,-11 Z", "#ff9cc4", "", 3.6) + s.toon("M2,-9 C-2,-20 -6,-34 1,-37 C9,-34 9,-20 9,-10 Z", "#ff9cc4", path("M2,-14 C1,-22 0,-29 2,-31 C5,-28 5,-20 5,-13 Z", "#fff"), 3.6)
    slipper = ears + s.toon("M-18,6 C-20,-6 -10,-8 -2,-9 C12,-13 26,-8 27,3 C27,10 20,11 4,11 L-12,11 C-16,11 -18,10 -18,6 Z", "#ff9cc4", path("M-24,-12 C-16,-2 -10,-2 -6,-12 Z", "#c9527f"), 4) + dot(13, -2, 2.4, 3.2, INK) + dot(22, -1, 2.2, 3, INK) + dot(18, 4, 2.6, 2, "#e0407a") + line("M-15,11 H23", "#fff", 3)
    s.part("slipper", slipper, (4, 0))
    s.part("torch", s.toon("M-4,-6 L16,-7 L16,7 L-4,6 Z", "#5a6a92", "", 4) + s.toon("M14,-7 L26,-13 L26,13 L14,7 Z", "#ffd34a", "", 4) + dot(26, 0, 3.4, 11, "#fffbe0", INK, 3))
    s.part("lamp_eye", dot(0, 0, 3))


def faces(s):
    s.part("eye", dot(0, 0, 10.6, 12.2, INK) + dot(0, 0, 7.4, 9))
    s.part("pupil", dot(0, 0, 4.7, 6, "#1d1420") + dot(1.6, -2.4, 1.9, 2.1) + dot(-1.6, 2.6, 0.9, 0.9))
    s.part("shut", line("M-8,-1 C-4,5 4,5 8,-1", INK, 4.4))
    s.part("glad", line("M-8,3 C-5,-6 5,-6 8,3", INK, 4.6))
    s.part("brow", line("M-9,-3 L8,4", INK, 6))
    s.part("m_smile", line("M-8,-2 C-5,5 5,5 8,-2", INK, 3.6))
    s.part("m_oh", dot(0, 0, 6.6, 8, INK) + dot(0, 1.6, 4, 4.6, "#ff6f86"))
    s.part("m_wide", path("M-11,-4 C-4,-1 4,-1 11,-4 C12,9 6,12 0,12 C-6,12 -12,9 -11,-4 Z", "#6b1f35", INK, 3.4) + dot(0, 7, 5.6, 3, "#ff8b9a"))
    s.part("m_chew", line("M-6,0 C-2,3 2,-2 6,1", INK, 3.6))
    # The calf has a pacifier while it is calm.
    s.part("m_dummy", path(ell(0, 11, 7.5, 7), "none", INK, 8.4) + path(ell(0, 11, 7.5, 7), "none", "#FFD34A", 3.8) + path(ell(0, 1, 13.5, 9), "#4FB4F2", INK, 3.4) + path(ell(0, 1, 5, 4.4), "#FFFFFF", INK, 2.6) + shine(-6.5, -2.5, 2.6, 1.6))
    s.part("cheek", dot(0, 0, 7, 4.6, "#ff5f7e", more='opacity=".55"'))
    s.part("grass", line("M0,0 C6,2 12,-2 16,-8 M6,1 C10,6 14,5 18,3", INK, 7) + line("M0,0 C6,2 12,-2 16,-8 M6,1 C10,6 14,5 18,3", "#86e06a", 3))


def clothes(s):
    """What hangs on the washing line. The same picture sits on a head."""
    pants = "M-22,-10 L22,-10 C25,-9 25,2 27,12 C18,18 9,16 5,8 C2,4 -2,4 -5,8 C-9,16 -18,18 -27,12 C-25,2 -25,-9 -22,-10 Z"
    heart = "M0,6 C-9,0 -8,-7 -3,-7 C-1,-7 0,-5 0,-4 C0,-5 1,-7 3,-7 C8,-7 9,0 0,6 Z"
    s.part("wear1", s.toon(pants, "#fff", "".join(at(x, y, path(heart, "#ff5a78"), 0, .8) for x, y in ((-13, 4), (13, 4), (0, -1), (-20, -6), (20, -6))) + line("M-30,-8 H30", "#ff5a78", 4), 4), (0, 6))
    s.part("wear2", s.toon("M-11,-26 L11,-26 L11,2 C12,8 26,8 27,16 C27,24 18,24 6,23 C-6,22 -11,14 -11,4 Z", "#ffd34a", line("M-20,-18 H20 M-20,-8 H20 M-20,2 H20 M-10,12 H30", "#4fb8ff", 4.6), 4), (2, -4))
    s.part("wear3", s.toon("M-34,6 C-22,-2 22,-2 34,6 C28,15 -28,15 -34,6 Z", "#ffe08a", "", 4) + s.toon("M-18,4 C-19,-18 -8,-22 0,-22 C8,-22 19,-18 18,4 C8,8 -8,8 -18,4 Z", "#ffe08a", path("M-30,-4 C-8,3 8,3 30,-4 L30,10 L-30,10 Z", "#ff6a9c"), 4), (0, 6))
    s.part("wear4", s.toon("M-28,-7 C-10,2 10,2 28,-7 C32,-2 31,5 27,8 C10,16 -10,16 -27,8 C-31,5 -32,-2 -28,-7 Z", "#ff6a5c", line("M-18,-6 L-20,14 M-4,-4 V18 M12,-6 L14,16", "#fff", 5), 4) + s.toon("M14,4 L30,30 C24,36 18,36 13,34 L2,8 Z", "#ff6a5c", line("M10,18 L26,12 M14,28 L30,22", "#fff", 5), 4), (0, 0))
    s.part("peg", s.toon(box(-3, -8, 6, 16, 2), "#ffcf8a", "", 3))


def sheets():
    a = Sheet("beasts", (-130, -110, 260, 200))
    for i, c in enumerate(COWS):
        cow(a, f"cow{i}", c)
    sheep(a)
    pig(a)
    chicken(a)
    bull(a)
    goat(a)
    dog(a)
    people(a)
    faces(a)
    clothes(a)
    # The calf has the lines of the others, so its drawing is thicker before it gets small.
    b = Sheet("calf", (-130, -110, 260, 200), 0.68)
    cow(b, "calf", COWS[0], 6.2)
    # The giant cow is the same cow with thin lines, many spots, and more pixels.
    c = Sheet("giant", (-130, -110, 260, 200), 2.6)
    cow(c, "giant", COWS[0], 1.7, rich=True)
    return [a, b, c]
