"""The kitten, its scarves and hats, the ball, the thread and the robin."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from pen import *

FUR, DEEP, CREAM, PINK = "#ffa53c", "#e87a22", "#fff3da", "#fb94a4"


def cat(out):
    s = Sheet("cat", (-60, -60, 120, 120), 1.2)
    head = "M-31,2 C-32,-20 -16,-27 2,-27 C22,-27 34,-18 34,2 C34,18 21,27 2,27 C-16,27 -30,18 -31,2Z"
    inner = (dot(13, 14, 21, 13, CREAM) + dot(-22, 13, 9, 7, "#f7b05c") +
             path("M-2,-30 L1,-14 L5,-14 L7,-30Z M-15,-28 L-9,-15 L-5,-16 L-7,-30Z M14,-30 L12,-15 L16,-14 L22,-28Z", DEEP) +
             path("M-34,-2 L-22,0 L-22,4 L-34,4Z M-34,9 L-23,9 L-24,13 L-34,14Z", DEEP) + dot(-3, 13, 6, 4, "#fb9a78") + dot(30, 12, 6, 4, "#fb9a78"))
    s.part("head", s.toon(head, FUR, inner, 3.4), (0, 20))
    s.part("ear", s.toon("M-13,10 C-13,-6 -8,-18 -3,-22 C4,-18 13,-6 13,8Z", FUR, path("M-6,10 C-6,-2 -4,-9 -2,-12 C2,-8 7,-1 7,10Z", PINK), 3.4), (0, 8))
    s.part("ear_far", s.toon("M-12,10 C-11,-6 -7,-17 -2,-21 C4,-17 12,-6 12,8Z", DEEP, "", 3.4), (0, 8))
    body = "M-30,2 C-31,-14 -18,-20 -2,-19 C16,-19 27,-12 27,3 C27,16 16,20 0,20 C-18,20 -29,15 -30,2Z"
    s.part("body", s.toon(body, FUR, dot(6, 17, 24, 9, CREAM) + path("M-20,-22 L-18,-4 L-13,-4 L-12,-22Z M-6,-22 L-4,-6 L1,-6 L2,-22Z M10,-22 L10,-8 L14,-8 L17,-22Z", DEEP), 3.4), (0, 0))
    s.part("leg", s.toon("M-7,-10 L7,-10 C8,0 9,5 10,8 C11,14 6,15 0,15 C-7,15 -9,13 -8,7Z", FUR, dot(2, 13, 14, 7, CREAM), 3.2), (0, -6))
    s.part("leg_far", s.toon("M-7,-10 L7,-10 C8,0 9,5 10,8 C11,14 6,15 0,15 C-7,15 -9,13 -8,7Z", DEEP, dot(2, 13, 14, 6, "#eed0a0"), 3.2), (0, -6))
    # Eyes are shiny buttons, and the face is made of thread.
    s.part("eye", dot(0, 0, 8.6, 10.2, INK) + dot(0.6, 1.0, 6.4, 7.9, "#3f7a4c") + dot(1.0, 0.8, 4.8, 6.6, INK) + dot(-2.4, -4.0, 3.2, 3.6, "#fff") + dot(3.2, 4.2, 1.7, 1.9, "#fff"))
    s.part("eye_shut", line("M-7,1 C-3,5 4,5 8,1", INK, 3.4))
    s.part("eye_glad", line("M-7,3 C-4,-5 4,-5 7,3", INK, 3.6))
    s.part("eye_wide", dot(0, 0, 10, 11.4, INK) + dot(0, 0, 8, 9.4, "#fff") + dot(0.6, 0.4, 4.4, 5.2, INK) + dot(-1.4, -2.2, 1.8, 2.0, "#fff"))
    nose = path("M-4.4,-3.4 C-2,-4.8 3,-4.8 5.2,-3.4 C5,0 2,2.2 0.4,2.4 C-1.4,2.2 -4,0 -4.4,-3.4Z", PINK, INK, 1.8)
    s.part("mouth", nose + line("M0.4,2.4 C0,7 -5,8 -8,5 M0.4,2.4 C1,7 6,8 9,5", INK, 2.4), (0, 0))
    s.part("mouth_open", nose + path("M-7,4 C-3,7 4,7 8,4 C8,12 4,15 0.5,15 C-3,15 -7,12 -7,4Z", "#8a2438", INK, 2.4) + dot(0.6, 11.6, 4.0, 2.4, "#f58c98"), (0, 0))
    s.part("mouth_oh", nose + dot(0.6, 8.4, 3.8, 4.4, "#8a2438", INK, 2.2), (0, 0))
    s.part("whisk", line("M0,0 C7,-3 13,-4 20,-3 M0,5 C7,4 13,5 19,8", INK, 1.3, 'opacity="0.8"'), (0, 2))
    s.save(out)


def ball(out):
    s = Sheet("ball", (-60, -60, 120, 120), 1.2)
    P, D, L = "#f0407a", "#b81f58", "#ff86ab"
    # The ball is wound from thread: bands of strands in three directions.
    rows = []
    def band(turn, off, n, wide, bow):
        for i in range(n):
            y = off + (i - (n - 1) / 2) * wide
            d = f"M-36,{y + bow} Q0,{y - bow * 1.2} 36,{y + bow}"
            rows.append(at(0, 0, line(d, INK, wide + 1.8, 'opacity="0.55"') + line(d, D, wide * .92) + line(d, P, wide * .74) + line(d.replace(f"M-36,{y + bow}", f"M-36,{y + bow - wide * .16}"), L, wide * .22), turn))
    band(62, 0, 13, 4.6, 5)
    band(-24, -10, 6, 4.6, 7)
    band(20, 12, 6, 4.6, -6)
    band(-70, 11, 4, 4.6, 5)
    circle = oval(0, 0, 26, 26)
    s.part("ball", s.toon(circle, P, "".join(rows) + path("M-26,8 C-18,26 18,26 26,8 L26,30 L-26,30Z", INK, more='opacity="0.16"') + dot(-9, -12, 8, 5, "#fff", more='opacity="0.30" transform="rotate(-35 -9 -12)"'), 3.4))
    s.part("ball_end", line("M0,0 C5,8 14,6 16,13 C17,18 11,21 8,17", INK, 7) + line("M0,0 C5,8 14,6 16,13 C17,18 11,21 8,17", P, 4) + line("M1,1 C6,7 14,5 16,12", L, 1.2))
    s.save(out)


def cord(out):
    """The thread, as a long piece that the game cuts and bends. Two strands turn around each other."""
    s = Sheet("cord", (-60, -20, 120, 40), 1.2)
    P, D, L = "#f0407a", "#a81a50", "#ffa0bd"

    def rope(color, dark, light, r, pitch, name, w=1.7):
        body = path(f"M-44,0 H44", "none", INK, 2 * r + 2 * w).replace('stroke-linecap="round"', "")
        body += path(f"M-44,0 H44", "none", dark, 2 * r).replace('stroke-linecap="round"', "")
        for i in range(-8, 9):
            x = i * pitch
            if abs(x) < 46:
                body += path(f"M{x - pitch * .42},{r * .86} C{x - pitch * .2},{r * .2} {x + pitch * .2},{-r * .2} {x + pitch * .42},{-r * .86}", "none", color, pitch * .62)
                body += path(f"M{x - pitch * .18},{r * .1} L{x + pitch * .3},{-r * .62}", "none", light, pitch * .17)
        s.part(name, body, (0, 0))
    rope(P, D, L, 3.1, 8, "thread")
    rope("#3a2c42", INK, "#57445f", 2.4, 8, "cord", 1.0)
    s.save(out)
    # Long knitted tubes for tails and scarves. The game bends them.
    t = Sheet("tubes", (-60, -30, 120, 60), 1.2)
    stripes = "".join(path(f"M{x},-20 h7 v40 h-7Z", DEEP) for x in (-12, 4, 20))
    t.part("tail", t.toon("M-36,-6 H26 C36,-9 46,-7 46,0 C46,7 36,9 26,6 H-36Z", FUR, stripes + path("M31,-20 h30 v40 h-30Z", CREAM), 3.0), (-36, 0))
    t.save(out)


SCARVES = {
    "red": ("#e8483f", "#fff3dc", "stripe"), "sky": ("#58b9ea", "#ffffff", "stripe"), "sun": ("#ffc936", "#f2803c", "stripe"), "mint": ("#5fd0a8", "#fff3dc", "dot"),
    "plum": ("#8a58c8", "#ffd84a", "dot"), "berry": ("#d83a7c", "#ffd0e0", "check"), "snow": ("#eef6ff", "#5a86d8", "check"), "rainbow": (None, None, "rain"),
}
RAIN = ["#e8483f", "#f59a36", "#ffd84a", "#62c86a", "#4aa8e8", "#8a58c8"]


def scarf_marks(a, b, kind, x0, x1, step=8):
    out, n = "", 0
    x = x0
    while x < x1:
        if kind == "stripe" and n % 2:
            out += path(f"M{x},-20 h{step} v40 h{-step}Z", b)
        if kind == "dot":
            out += dot(x + 4, -3 if n % 2 else 4, 2.8, 2.6, b)
        if kind == "check":
            out += path(f"M{x},{-20 if n % 2 else 0} h{step} v20 h{-step}Z", b)
        if kind == "rain":
            out += path(f"M{x},-20 h{step} v40 h{-step}Z", RAIN[n % 6])
        x += step
        n += 1
    return out


def scarves(out):
    s = Sheet("scarves", (-60, -30, 120, 60), 1.2)
    for name, (a, b, kind) in SCARVES.items():
        a = a or RAIN[0]
        # The end that flies behind, with a fringe, and the part around the neck.
        fringe = "".join(line(f"M26,{y} L35,{y * 1.3}", INK, 4.6) for y in (-5, 0, 5)) + "".join(line(f"M26,{y} L35,{y * 1.3}", b or RAIN[3], 2.2) for y in (-5, 0, 5))
        s.part(f"scarf_{name}", fringe + s.toon("M-28,-7 H28 V7 H-28Z", a, scarf_marks(a, b, kind, -28, 28), 2.8), (-28, 0))
        s.part(f"wrap_{name}", s.toon("M-22,-6 C-10,1 12,1 23,-7 C27,-2 26,5 23,8 C10,14 -10,14 -23,8 C-27,4 -26,-3 -22,-6Z", a, scarf_marks(a, b, kind, -28, 28), 2.8), (0, 0))
    s.save(out)


def hats(out):
    s = Sheet("hats", (-60, -80, 120, 120), 1.2)
    dome = "M-23,0 C-24,-20 -12,-32 1,-32 C14,-32 25,-20 24,0Z"
    brim = "M-27,-5 C-10,-11 12,-11 28,-5 C30,0 30,5 28,8 C12,2 -10,2 -27,8 C-30,4 -30,-1 -27,-5Z"

    def pom(x, y, r, c, seed=3):
        return s.toon(lumps(x, y, r, r, 9, .2, seed=seed), c, "", 2.8)
    s.part("hat_bobble", pom(1, -39, 10, "#fff3dc") + s.toon(dome, "#e8483f", path("M-30,-20 h60 v6 h-60Z", "#fff3dc") + path("M-30,-11 h60 v3 h-60Z", "#fff3dc"), 3) + s.toon(brim, "#fff3dc", "", 3))
    s.part("hat_flower", s.toon(lumps(0, -10, 13, 12, 5, .55, .3), "#ff8fb4", "", 3) + s.toon(oval(0, -10, 6, 6), "#ffd84a", "", 2.4))
    s.part("hat_beret", s.toon("M-30,-4 C-34,-22 -10,-30 6,-28 C26,-26 34,-12 27,-3 C14,3 -18,3 -30,-4Z", "#4a78c8", path("M-40,-9 h80 v5 h-80Z", "#35589c"), 3) + s.toon(oval(4, -30, 4, 4), "#35589c", "", 2.4))
    s.part("hat_straw", s.toon("M-18,-3 C-18,-20 -10,-26 0,-26 C12,-26 19,-20 19,-3Z", "#f4cc68", path("M-30,-13 h60 v8 h-60Z", "#e8483f"), 3) + s.toon("M-38,-2 C-20,-9 20,-9 39,-2 C41,3 38,7 34,7 C16,1 -16,1 -34,7 C-39,7 -41,2 -38,-2Z", "#f4cc68", "", 3))
    s.part("hat_bee", line("M-9,-28 C-14,-40 -20,-42 -24,-42 M12,-28 C16,-40 22,-42 26,-42", INK, 5) + pom(-24, -43, 6, "#ffd84a") + pom(26, -43, 6, "#ffd84a", 5) + s.toon(dome, "#ffd23b", path("M-30,-26 h60 v7 h-60Z M-30,-12 h60 v7 h-60Z", "#94501e"), 3) + s.toon(brim, "#ffd23b", "", 3))
    s.part("hat_bunny", s.toon("M-20,-24 C-30,-50 -22,-66 -14,-64 C-6,-62 -4,-44 -5,-26Z", "#f6eeff", path("M-16,-30 C-22,-46 -18,-58 -14,-56 C-10,-54 -9,-42 -10,-30Z", "#ffb0c4"), 3) + s.toon("M6,-26 C6,-48 12,-64 20,-62 C28,-60 28,-44 21,-23Z", "#f6eeff", path("M12,-30 C12,-46 15,-56 19,-54 C23,-52 22,-42 18,-29Z", "#ffb0c4"), 3) + s.toon(dome, "#f6eeff", "", 3) + s.toon(brim, "#d9c4f2", "", 3))
    s.part("hat_wizard", s.toon("M-22,0 C-14,-20 -8,-40 8,-58 C12,-60 16,-56 12,-50 C10,-34 20,-14 24,0Z", "#5a3fa8", path(star(-2, -16, 7), "#ffd84a") + path(star(9, -34, 5), "#ffd84a") + path(star(12, -8, 4), "#ffd84a"), 3) + s.toon("M-36,0 C-18,-7 18,-7 37,0 C39,5 36,8 32,8 C14,3 -14,3 -32,8 C-37,8 -39,4 -36,0Z", "#6d4fc4", "", 3))
    s.part("hat_crown", s.toon("M-24,2 L-28,-24 L-13,-12 L0,-32 L14,-12 L29,-24 L25,2 C10,6 -10,6 -24,2Z", "#ffce3a", path("M-30,-6 h60 v4 h-60Z", "#f2a02c") + dot(0, -12, 4, 4, "#e8486c") + dot(-16, -8, 3, 3, "#58b9ea") + dot(17, -8, 3, 3, "#58b9ea"), 3) + pom(-28, -26, 5, "#fff3dc") + pom(0, -35, 6, "#fff3dc", 4) + pom(29, -26, 5, "#fff3dc", 5))
    s.save(out)


def robin(out):
    s = Sheet("robin", (-60, -60, 120, 120), 1.2)
    s.part("bird_body", s.toon("M-19,2 C-20,-14 -8,-20 3,-20 C15,-20 21,-11 20,1 C19,14 9,19 -1,19 C-12,19 -18,12 -19,2Z", "#7a5a48", dot(10, 5, 14, 14, "#f0573a") + dot(4, 19, 12, 6, "#fff0d4"), 3.2))
    s.part("bird_wing", s.toon("M-4,-6 C6,-8 12,-2 12,6 C6,14 -10,18 -22,12 C-14,8 -12,-2 -4,-6Z", "#5c4236", path("M-30,8 h40 v3 h-40Z", "#8a6a54"), 3), (4, 0))
    s.part("bird_tail", s.toon("M0,-5 L-20,-9 L-22,2 L-1,6Z", "#5c4236", "", 3), (0, 0))
    s.part("bird_beak", s.toon("M0,-5 L13,0 L0,5Z", "#ffc936", "", 2.4), (0, 0))
    s.part("bird_foot", line("M0,0 L0,7 M0,7 L5,10 M0,7 L-4,10", INK, 3), (0, 0))
    s.save(out)


def main(out):
    cat(out)
    ball(out)
    cord(out)
    scarves(out)
    hats(out)
    robin(out)


if __name__ == "__main__":
    main(Path(sys.argv[1]))
