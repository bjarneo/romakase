"""The two dragons in parts, seen from the side with the head turned a little to us, and what they can wear."""
from pen import INK, Sheet, at, bumps, dot, line, oval, path, smooth, star

LOOK = {
    "d0": dict(skin="#25c3a6", shade="#12907f", deep="#0b6b64", light="#7ff0cf", belly="#ffeab0", belly2="#efbf6c", horn="#ffd873", horn2="#d99a35", wing="#ff9d45", wing2="#e0662c", spike="#ff9d45", spike2="#e0662c", scarf="#f04a4a", scarf2="#b32a3e", dot="#ffffff"),
    "d1": dict(skin="#f0689f", shade="#bd3f7f", deep="#8b2a66", light="#ffb3cf", belly="#fff2cf", belly2="#e9c58d", horn="#fff0c9", horn2="#cfae7a", wing="#9b7bf0", wing2="#6d4fc6", spike="#9b7bf0", spike2="#6d4fc6", scarf="#ffd23b", scarf2="#dd9720", dot="#ffffff"),
}


def body(s, n, c):
    # The tail points to the left. Its root is at (0, 0).
    tail = "M10,-12 C-8,-10 -22,2 -36,-2 C-48,-6 -50,-18 -46,-28 L-60,-27 C-62,-42 -54,-54 -42,-62 C-32,-54 -26,-42 -29,-29 L-37,-28 C-38,-20 -34,-16 -28,-17 C-16,-20 -8,-32 8,-32 Z"
    s.part(f"{n}_tail", s.cel(tail, c["skin"], c["shade"], path("M-60,-27 C-62,-42 -54,-54 -42,-62 C-32,-54 -26,-42 -29,-29 Z", c["wing"], INK, 4) + path("M-44,-56 C-52,-48 -54,-40 -53,-32 L-44,-32 Z", "#fff", more='opacity=".35"'), 5, -3, -6))
    # The body stands on (0, 0).
    b = "M-30,-10 C-38,-30 -30,-62 -8,-70 C16,-74 32,-56 33,-34 C34,-16 28,-2 12,1 C-4,4 -22,4 -30,-10 Z"
    belly = "M0,-66 C22,-66 36,-50 36,-32 C36,-12 26,6 8,4 C-8,2 -12,-18 -10,-34 C-9,-50 -8,-60 0,-66 Z"
    s.part(f"{n}_body", s.cel(b, c["skin"], c["shade"], path(belly, c["belly2"]) + path(belly, c["belly"], more='transform="translate(-3 -5)"') + line("M-10,-42 C4,-36 20,-36 36,-42 M-10,-26 C4,-20 20,-20 36,-26 M-8,-11 C4,-6 18,-6 32,-11", c["belly2"], 3.4), 5, -5, -6, c["light"])
           + s.cel("M-24,-60 C-8,-52 14,-52 30,-60 L32,-49 C16,-39 -10,-39 -26,-49 Z", c["scarf"], c["scarf2"], "".join(dot(x, y, 2.4, fill=c["dot"]) for x, y in ((-14, -51), (-2, -48), (10, -48), (22, -52))), 4, -2, -3))
    s.part(f"{n}_knot", s.cel("M2,-4 C-8,-14 -24,-14 -28,-4 C-24,0 -26,4 -30,8 C-18,12 -6,8 2,4 Z", c["scarf"], c["scarf2"], "", 4, -1, -4))
    leg = "M-13,-16 C-15,-2 -14,8 -14,13 C-14,18 -10,20 -4,20 L16,20 C23,20 24,12 18,9 C14,6 12,-4 13,-16 C6,-22 -6,-22 -13,-16 Z"
    s.part(f"{n}_leg", s.cel(leg, c["skin"], c["shade"], "".join(dot(x, 18, 4.6, 5.4, c["horn"], INK, 2.6) for x in (3, 11, 19)), 5, -4, -4))
    # The arm hangs down from (0, 0).
    s.part(f"{n}_arm", s.cel("M-8,-4 C-10,8 -9,20 -8,27 C-7,36 9,36 10,27 C11,18 9,6 8,-4 C4,-10 -4,-10 -8,-4 Z", c["skin"], c["shade"], "", 4.6, -3, -3))
    # Two wings: a small one for the baby, and a large one.
    small = "M2,4 C-6,-8 -8,-24 -22,-34 C-26,-26 -32,-24 -38,-24 C-36,-16 -40,-12 -44,-8 C-34,-6 -30,0 -28,6 C-18,2 -8,6 0,12 Z"
    s.part(f"{n}_wing1", s.cel(small, c["wing"], c["wing2"], line("M0,4 C-10,-6 -16,-18 -22,-34 M0,6 C-14,-4 -26,-10 -42,-9", c["wing2"], 3.4), 4.6, -1, -5))
    large = "M4,4 C2,-20 -6,-46 -28,-66 C-36,-56 -46,-54 -56,-56 C-54,-44 -60,-36 -70,-32 C-62,-26 -62,-16 -66,-6 C-52,-10 -42,-4 -38,6 C-28,-2 -12,2 0,14 Z"
    s.part(f"{n}_wing2", s.cel(large, c["wing"], c["wing2"], line("M2,4 C-6,-20 -14,-44 -28,-66 M0,6 C-20,-14 -44,-28 -69,-32 M0,8 C-20,0 -44,-8 -65,-7", c["wing2"], 4), 5, -1, -6) + line("M2,2 C-2,-24 -10,-48 -28,-66", c["shade"], 6))


def head(s, n, c):
    # The neck is at (0, 0). The face looks to the right.
    jaw = "M-10,-8 C0,-2 40,-2 61,-15 C68,-6 58,10 38,13 C16,17 -8,12 -14,2 Z"
    s.part(f"{n}_jaw", s.toon(jaw, "#a02848", path("M4,2 C16,-6 40,-6 52,-3 C52,10 30,14 14,10 Z", "#ff7d92") + path("M-20,-2 C-6,10 40,12 66,-10 L70,20 L-20,24 Z", c["shade"]) + path("M-20,2 C-6,14 38,14 64,-4 L66,8 L20,8 Z", c["belly"], more='opacity="0"'), 5)
           + path("M40,-7 L47,-17 L52,-10 Z", "#fff", INK, 2.6), (-6, -10))
    s.part(f"{n}_chin", s.cel("M-14,-12 C0,-10 40,-10 60,-16 C66,-4 54,7 34,9 C14,12 -8,8 -14,-2 Z", c["light"], c["shade"], path("M-20,-20 L66,-20 L66,-3 C40,2 10,2 -20,-4 Z", c["shade"]), 5, 0, -3), (-6, -10))
    s.part(f"{n}_maw", path("M-8,-14 C10,-24 44,-26 62,-18 C62,-2 40,6 20,4 C4,4 -8,-2 -8,-14 Z", "#7a1735"))
    skull = "M-37,-32 C-40,-64 -14,-84 14,-80 C36,-78 48,-62 50,-48 C64,-47 76,-38 75,-25 C74,-12 56,-9 38,-9 C16,-8 0,-6 -14,-5 C-28,-6 -36,-18 -37,-32 Z"
    muzzle = "M40,-40 C52,-50 80,-42 78,-24 C76,-6 50,-6 34,-7 C22,-7 14,-6 8,-6 C14,-20 26,-34 40,-40 Z"
    spots = dot(-24, -56, 5, 6, c["shade"]) + dot(-29, -42, 3.6, 4.4, c["shade"]) + dot(-14, -66, 3.4, 4, c["shade"])
    inner = path(muzzle, c["light"], more='opacity=".45"') + spots + dot(-6, -23, 11, 7.5, "#ff8d80", more='opacity=".85"')
    fin = lambda d: s.cel(d, c["spike"], c["spike2"], "", 4.4, -2, -4)
    crest = fin("M-34,-58 C-46,-64 -52,-60 -58,-52 C-48,-50 -42,-44 -36,-38 Z") + fin("M-37,-40 C-50,-42 -56,-36 -60,-28 C-50,-28 -42,-24 -36,-20 Z") + fin("M-22,-74 C-30,-86 -40,-86 -48,-82 C-42,-74 -38,-66 -34,-56 Z")
    s.part(f"{n}_head", crest + s.cel(skull, c["skin"], c["shade"], inner, 5, -4, -7, c["light"])
           + dot(60, -36, 3.2, 4.4, INK, turn=24) + dot(70, -33, 2.6, 3.8, INK, turn=24)
           + dot(-10, -70, 12, 5, "#fff", turn=-28, more='opacity=".7"'))
    s.part(f"{n}_smile", line("M72,-22 C64,-12 40,-8 24,-10 C16,-11 10,-14 8,-20", INK, 4.6) + line("M4,-22 C6,-19 10,-18 13,-20", INK, 4))
    s.part(f"{n}_lid", path("M-12,1 C-13,-17 13,-17 12,1 C6,-3 -6,-3 -12,1 Z", c["skin"], INK, 3.6))
    # Horns for three ages.
    for k, (d, r) in enumerate((("M-7,2 C-8,-8 -4,-14 1,-15 C7,-13 9,-6 8,2 Z", ""), ("M-9,3 C-14,-10 -14,-24 -22,-33 C-6,-34 8,-18 9,3 Z", "M-15,-18 L-2,-20 M-12,-8 L6,-9"), ("M-10,3 C-18,-14 -18,-34 -40,-50 C-14,-54 8,-30 10,3 Z", "M-22,-32 L-6,-36 M-16,-20 L2,-23 M-13,-8 L7,-10"))):
        s.part(f"{n}_horn{k + 1}", s.cel(d, c["horn"], c["horn2"], line(r, c["horn2"], 3) if r else "", 4.4, -2.5, -2))


def face(s):
    """Eyes for both dragons and for all guests."""
    s.part("eye", dot(0, 0, 13, 15.5, "#ffffff", INK, 4.4) + path("M-11,4 C-6,14 6,14 11,4 C8,12 4,15.5 0,15.5 C-4,15.5 -8,12 -11,4 Z", "#c9d3ee"))
    s.part("pupil", dot(0, 0, 7.6, 9.4, INK) + dot(-2.6, -3.8, 3.3, 3.8) + dot(3, 3.4, 1.7, 2))
    s.part("eye_glad", line("M-12,5 C-9,-9 9,-9 12,5", INK, 5.4))
    s.part("eye_shut", line("M-12,-3 C-8,7 8,7 12,-3 M-13,2 L-17,5 M13,2 L17,5", INK, 4.6))
    s.part("brow", path("M-13,3 C-8,-7 6,-8 13,-2 C6,-2 -4,0 -13,3 Z", INK, INK, 3))


def hats(s):
    """Each hat sits on (0, 0), the top of the head."""
    s.part("hat0", s.cel("M-25,4 C-26,-6 -24,-12 -22,-16 C-42,-18 -44,-46 -22,-46 C-18,-64 14,-66 19,-48 C42,-50 44,-20 24,-16 C25,-10 26,-4 25,4 C10,10 -10,10 -25,4 Z", "#ffffff", "#ccd3ea", line("M-9,-18 L-11,-32 M9,-18 L11,-34", "#a9b4d4", 3.4), 5, -5, -5)
           + s.cel("M-26,6 C-27,-1 -26,-6 -25,-11 C-10,-5 10,-5 25,-11 C27,-6 27,0 26,6 C10,13 -10,13 -26,6 Z", "#ffffff", "#ccd3ea", "", 4.6, -3, -3))
    s.part("hat1", s.cel("M-40,2 C-36,-20 -20,-38 0,-40 C20,-38 36,-20 40,2 C20,-10 -20,-10 -40,2 Z", "#3a2f4a", "#261e33", line("M-44,4 C-20,-12 20,-12 44,4", "#ffd23b", 6), 5, -4, -5) + dot(0, -20, 7.5, 7, "#fff", INK, 3) + dot(-2.8, -20, 1.9, 2.3, INK) + dot(2.8, -20, 1.9, 2.3, INK) + line("M-9,-10 L9,-6 M9,-10 L-9,-6", INK, 6) + line("M-9,-10 L9,-6 M9,-10 L-9,-6", "#fff", 3))
    s.part("hat2", s.cel("M-26,4 L-32,-26 L-15,-12 L0,-36 L15,-12 L32,-26 L26,4 C10,9 -10,9 -26,4 Z", "#ffd23b", "#e39a1c", "", 5, -4, -4) + dot(0, -5, 5.5, 6.5, "#f0483e", INK, 3) + dot(-16, -4, 4, 4.6, "#3a9be8", INK, 3) + dot(16, -4, 4, 4.6, "#3a9be8", INK, 3) + dot(0, -38, 5, fill="#fff", stroke=INK, w=3.4) + dot(-32, -28, 4.4, fill="#fff", stroke=INK, w=3.4) + dot(32, -28, 4.4, fill="#fff", stroke=INK, w=3.4))
    s.part("hat3", s.cel("M-24,4 C-14,-20 -8,-40 4,-62 C12,-40 18,-20 26,4 C10,10 -10,10 -24,4 Z", "#7a5be0", "#5439ad", line("M-30,-14 L30,-28 M-20,-34 L24,-46", "#ffd23b", 6) + dot(-8, -4, 3.6, fill="#ff8fb8") + dot(10, -8, 3.6, fill="#7ff0cf"), 5, -4, -4) + path(star(4, -64, 13, 5, .5), "#ffd23b", INK, 4))
    s.part("hat4", s.cel("M-31,2 C-33,-22 -18,-34 0,-34 C18,-34 33,-22 31,2 Z", "#3a9be8", "#2570b8", line("M-14,-36 C-20,-20 -20,-8 -18,4 M12,-36 C18,-20 18,-8 16,4", "#fff", 6), 5, -4, -5) + s.cel("M-35,8 V-6 C-18,-13 18,-13 35,-6 V8 C18,2 -18,2 -35,8 Z", "#ffffff", "#c9d3ee", line("M-22,-8 V2 M-10,-10 V0 M2,-10 V0 M14,-9 V1 M26,-7 V3", "#a9b4d4", 3), 4.6, -2, -3) + path(bumps(0, -42, 9, 9, 8, .35), "#fff", INK, 4.4))
    petal = "".join(at(0, -14, path("M0,0 C-10,-6 -9,-20 0,-21 C9,-20 10,-6 0,0 Z", "#ff8fb8", INK, 3.6), a) for a in range(0, 360, 60))
    s.part("hat5", line("M-22,2 C-8,-6 8,-6 24,2", INK, 11) + line("M-22,2 C-8,-6 8,-6 24,2", "#4fb85a", 5) + petal + dot(0, -14, 7.5, fill="#ffd23b", stroke=INK, w=3.6) + at(-20, -4, "".join(at(0, 0, path("M0,0 C-6,-4 -5,-12 0,-13 C5,-12 6,-4 0,0 Z", "#fff", INK, 2.8), a) for a in range(0, 360, 72)) + dot(0, 0, 3.6, fill="#ffd23b")) + at(22, -4, "".join(at(0, 0, path("M0,0 C-6,-4 -5,-12 0,-13 C5,-12 6,-4 0,0 Z", "#9be0ff", INK, 2.8), a) for a in range(0, 360, 72)) + dot(0, 0, 3.6, fill="#ffd23b")))
    s.part("hat6", line("M22,-14 C44,-24 52,-26 62,-36", INK, 14) + line("M22,-14 C44,-24 52,-26 62,-36", "#8a5a3c", 7) + s.cel("M-31,6 C-34,-8 -34,-20 -31,-30 C-10,-37 10,-37 31,-30 C34,-20 34,-8 31,6 C10,12 -10,12 -31,6 Z", "#e08a4a", "#a9562c", path("M-20,-30 C-24,-16 -24,-8 -22,2", "none", "#ffd0a0", 6), 5, -5, -4) + dot(0, -31, 31, 7, "#c06c38", INK, 4.4) + dot(0, -30, 23, 4, "#8a4426"))
    s.part("hat7", s.cel("M-46,6 C-48,-4 -30,-10 -22,-9 C-24,-24 -16,-38 0,-38 C16,-38 24,-24 22,-9 C30,-10 48,-4 46,6 C24,14 -24,14 -46,6 Z", "#ffd98a", "#dfa650", line("M-24,-14 C-10,-8 10,-8 24,-14", "#f0483e", 8) + line("M-38,4 C-20,10 20,10 38,4 M-14,-30 C-6,-34 6,-34 14,-30", "#c98d3c", 3), 5, -3, -4))


def sheets():
    s = Sheet("dragon", (-120, -120, 240, 200), 0.86)
    for n, c in LOOK.items():
        body(s, n, c)
        head(s, n, c)
    face(s)
    hats(s)
    return [s]
