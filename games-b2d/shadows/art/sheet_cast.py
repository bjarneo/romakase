"""The paper figures on the wall: the hero in three coats, the moon, small animals, and the things that he uses.
Also the lamps, which hang in front of the wall."""
import math
import sys
from pathlib import Path

from pen import INK, Sheet, at, box, bumps, crescent, dot, drop, flower, heart, line, oval, path, poly, smooth, star

SKIN, SKIN2, CREAM = "#ffe3c4", "#f2b994", "#fffaf0"
COATS = {"r": ("#ef5148", "#b82f42", "#ffd04a"), "a": ("#ff9d2e", "#d86a1c", "#fff0c0"), "b": ("#3f86f0", "#2a55b8", "#fff0c0")}

# The night cap: its cloth, its shade, its stripes, and the band.
CAPS = {"r": ("#54b8f2", "#2f86cc", "#fff3c4", "#e8c98a"), "a": ("#ffc64a", "#ee9a24", "#fff6d8", "#f0cf90"), "b": ("#6ab4ff", "#3a78dc", "#eaf4ff", "#b4ccf0")}


def hero():
    s = Sheet("hero", (-40, -60, 80, 90), 1.5)
    s.part("face", s.paper(oval(0, -14, 19, 18), SKIN, SKIN2, dot(-9.5, -8, 4, 2.8, "#ff9a86") + dot(12, -8, 4, 2.8, "#ff9a86") + dot(4, -10.5, 2.6, 2, "#f0a284") + path("M-20,-22 C-14,-14 -12,-26 -4,-22 C2,-19 6,-25 20,-20 V-40 H-20 Z", "#7a4426"), 3), (0, 0))
    s.part("eyes", dot(-3.5, -15, 3, 4.2, INK) + dot(9.5, -15, 3, 4.2, INK) + dot(-2.6, -16.6, 1.2) + dot(10.4, -16.6, 1.2), (0, 0))
    s.part("blink", line("M-7,-14.5 q3.5,3 7,0 M6,-14.5 q3.5,3 7,0", INK, 2), (0, 0))
    s.part("happy", line("M-7,-13 q3.5,-5 7,0 M6,-13 q3.5,-5 7,0", INK, 2.2), (0, 0))
    s.part("scared", dot(-3.5, -15, 4.6, 5.4, "#fff", INK, 1.6) + dot(9.5, -15, 4.6, 5.4, "#fff", INK, 1.6) + dot(-3, -14.6, 1.7, 1.9, INK) + dot(10, -14.6, 1.7, 1.9, INK), (0, 0))
    s.part("smile", line("M0,-6.5 q3.4,3 7,0", INK, 2), (0, 0))
    s.part("laugh", path("M-1.5,-7 q5,1.2 10,0 q-.6,6.4 -5,6.4 q-4.4,0 -5,-6.4 Z", "#a82a3a", INK, 1.6), (0, 0))
    s.part("ooh", dot(3.5, -5.4, 2.3, 2.8, "#a82a3a", INK, 1.5), (0, 0))
    for k, (c, c2, trim) in COATS.items():
        h1, h2, h3, h4 = CAPS[k]
        cap = "M-19.5,-21 C-19,-42 -3,-47 6,-45 C16,-43 20,-33 19.5,-21 Z"
        s.part(f"cap_{k}", s.paper(cap, h1, h2, f'<g {s.clip(cap)}>' + line("M-16,-46 L-24,-14 M-4,-50 L-8,-14 M8,-50 L9,-14 M19,-46 L26,-14", h3, 4.6) + "</g>", 3)
               + s.paper("M-21,-27 C-8,-31.5 9,-31.5 21,-27 C23,-24.5 23,-21 21,-18.5 C8,-23 -8,-23 -21,-18.5 C-23,-21 -23,-24.5 -21,-27 Z", h3, h4, "", 1.6), (0, 0))
        s.part(f"tail_{k}", s.paper("M4,-7 C-8,-10 -20,-4 -26,8 L-21,11 C-14,4 -4,6 4,8 Z", h1, h2, line("M-3,-10 L-5,9 M-14,-7 L-10,8", h3, 3.6), 3), (2, 0))
        s.part(f"body_{k}", s.paper("M-9,-28 H9 C12,-18 14,-8 15,0 C6,4 -6,4 -15,0 C-14,-8 -12,-18 -9,-28 Z", c, c2, line("M1,-27 V3", trim, 2.4) + dot(5, -18, 1.8, fill=trim) + dot(5, -10, 1.8, fill=trim), 3), (0, 0))
        s.part(f"arm_{k}", s.paper("M-4,-3 C-5,-6 5,-6 4.6,-2 L5.4,12 C5.4,14 -4,14 -4.4,12 Z", c, c2, "", 2.6) + s.paper(oval(0.5, 16, 4), SKIN, SKIN2, "", 2.2) + s.paper("M-4.4,9.5 h10 v4 h-10 Z", trim, trim, "", .5), (0, 0))
    s.part("leg", s.paper("M-4,-2 H4 L4.4,10 C10,10 12,13 11.6,17 H-4.6 Z", "#4a3a6e", "#2e2450", path("M-6,8 H14 V18 H-6 Z", "#7a4426"), 2.6), (0, 0))
    s.part("pom", s.paper(star(0, 0, 8.5, 5, .55), "#ffe04a", "#f0a82a", "", 2.6), (0, 0))
    s.part("scarf", s.paper("M-10,-3 C-4,1 6,1 11,-3 L11,3 C5,7 -5,7 -10,3 Z", "#ffd04a", "#dd972a", "", 2.2), (0, 0))
    s.part("pin", dot(0, 0, 1.9, fill="#ffd87a", stroke="#a86a1a", w=1), (0, 0))
    # The paper plane that brings him back.
    s.part("plane", s.paper("M36,-2 L-32,-24 L-16,-1 L-32,20 Z", CREAM, "#d6ddf0", path("M36,-2 L-16,-1 L-32,20 Z", "#d6ddf0") + line("M36,-2 L-16,-1", "#a8b4d4", 2) + path(heart(-8, -9, 4), "#ef5148"), 1.5), (0, 0))
    return s


def moon():
    s = Sheet("moon", (-80, -80, 160, 160), 1.0)
    body = path(oval(0, 0, 47), "#5a3a10", more='opacity=".35"') + path(oval(0, 0, 45), "#fffdf0") + f'<g {s.clip(oval(0, 0, 40))}>' + path(oval(0, 0, 40), "#ffc94a") + path(oval(-8, -7, 40), "#ffe68a") + path(crescent(6, 2, 38, 150), "#fff4b8", more='opacity=".7"')
    body += dot(-20, -22, 7, 6, "#ffd866") + dot(24, 16, 8, 7, "#f8c040") + dot(16, -27, 4.5, 4, "#ffd866") + dot(-26, 14, 4, 3.6, "#f8c040") + "</g>"
    s.part("moon", body, (0, 0))
    s.part("m_open", dot(-12, -4, 5, 7, INK) + dot(12, -4, 5, 7, INK) + dot(-10.4, -6.8, 2) + dot(13.6, -6.8, 2), (0, 0))
    s.part("m_shut", line("M-18,-3 q6,5 12,0 M6,-3 q6,5 12,0", INK, 3), (0, 0))
    s.part("m_glad", line("M-18,0 q6,-8 12,0 M6,0 q6,-8 12,0", INK, 3.2), (0, 0))
    s.part("m_smile", line("M-7,8 q7,7 14,0", INK, 3) + dot(-22, 7, 5.5, 3.6, "#ff9a6a") + dot(22, 7, 5.5, 3.6, "#ff9a6a"), (0, 0))
    s.part("m_laugh", path("M-9,7 q9,2 18,0 q-1,12 -9,12 q-8,0 -9,-12 Z", "#a82a3a", INK, 2.4) + dot(-22, 7, 5.5, 3.6, "#ff9a6a") + dot(22, 7, 5.5, 3.6, "#ff9a6a"), (0, 0))
    s.part("m_yawn", dot(0, 13, 6, 8, "#a82a3a", INK, 2.4) + dot(-22, 7, 5.5, 3.6, "#ff9a6a") + dot(22, 7, 5.5, 3.6, "#ff9a6a"), (0, 0))
    s.part("m_cap", s.paper("M-26,-26 C-24,-52 6,-62 34,-50 C46,-44 52,-32 50,-22 C42,-34 30,-34 22,-28 L24,-20 C8,-30 -12,-30 -26,-26 Z", "#6a7fe0", "#4152a8", path(star(-2, -40, 6), "#ffe04a") + path(star(18, -40, 4.4), "#ffe04a"), 3.5) + s.paper(oval(50, -18, 7), "#ffffff", "#dfe5f4", "", 1.5), (0, 0))
    return s


def things():
    s = Sheet("things", (-90, -110, 180, 180), 1.0)
    # The hidden star: only a pale line in the light, and gold in the dark.
    s.part("star_pale", path(star(0, 2, 25), "none", "#fffbe8", 3.4, 'stroke-dasharray="7 6"') + path(star(0, 2, 13), "#fffbe8", more='opacity=".5"'), (0, 0))
    s.part("star", s.paper(star(0, 2, 25, 5, .52), "#ffe04a", "#f5ac2a", path(star(-2, -1, 12, 5, .52), "#fff6b0"), 4.5), (0, 0))
    s.part("star_none", path(star(0, 2, 25, 5, .52), "#3a1c34", "#7a4a5a", 4), (0, 0))
    # The bow: a ribbon on a small post. It opens when he touches it.
    s.part("post", s.paper(box(-4, -58, 8, 62, 3), "#d99a5b", "#a96a38", "", 3) + s.paper(oval(0, -60, 7), "#ffd04a", "#dd972a", "", 2.6), (0, 0))
    for n, c, c2 in (("bow_off", "#cdb8c8", "#a08aa0"), ("bow_on", "#ff5f7a", "#c9344f")):
        s.part(n, s.paper("M-2,0 C-8,18 -14,26 -20,34 L-12,32 L-9,39 C-4,28 0,16 3,2 Z M2,0 C8,18 14,26 20,34 L12,32 L9,39 C4,28 0,16 -3,2 Z", c, c2, "", 2.6)
               + s.paper("M0,0 C-12,-20 -36,-22 -36,-4 C-36,14 -14,14 0,0 Z", c, c2, path("M-8,-3 C-16,-12 -26,-12 -27,-5 C-24,2 -16,2 -8,-1 Z", c2), 2.6) + s.paper("M0,0 C12,-20 36,-22 36,-4 C36,14 14,14 0,0 Z", c, c2, path("M8,-3 C16,-12 26,-12 27,-5 C24,2 16,2 8,-1 Z", c2), 2.6) + s.paper(oval(0, -1, 7, 8), c, c2, "", 2.2), (0, 0))
    # A flower that opens in the dark: the stalk, the bud and its petals.
    s.part("stalk", s.paper("M-3,4 C-6,-10 5,-18 0,-32 L5,-32 C10,-18 0,-10 4,4 Z", "#5fae58", "#3c7c44", "", 2.6) + s.paper("M0,2 C-10,-12 -28,-12 -36,-4 C-24,6 -10,8 0,4 Z M2,2 C12,-12 30,-12 38,-4 C26,6 12,8 2,4 Z", "#7cc95e", "#4f9a4c", "", 2.6), (0, 0))
    s.part("bud", s.paper("M0,12 C-16,6 -14,-14 0,-26 C14,-14 16,6 0,12 Z", "#9a86e8", "#6a55b8", line("M0,8 V-18 M-6,4 C-8,-4 -6,-10 -3,-16 M6,4 C8,-4 6,-10 3,-16", "#d6ccff", 1.8), 3), (0, 0))
    s.part("petal", s.paper("M0,0 C-13,-10 -12,-30 0,-40 C12,-30 13,-10 0,0 Z", "#d8ccff", "#9a86e8", line("M0,-4 V-30", "#ffffff", 2), 3), (0, 0))
    s.part("heart_of", s.paper(oval(0, 0, 10, 8), "#fff6b0", "#ffd04a", "", 2), (0, 0))
    # The bell with its rope.
    s.part("rope", path(box(-2.5, 0, 5, 74, 2), "#fff3d6", "#a96a38", 1.6) + "".join(line(f"M-2,{6 + i * 9} l4,5", "#c97a3c", 1.6) for i in range(8)) + s.paper("M-5,70 h10 l5,22 h-20 Z", "#ff5f7a", "#c9344f", line("M-3,74 L-5,90 M2,74 V90", "#ffd0dc", 1.6), 2.6), (0, 0))
    s.part("bell", s.paper("M-6,-34 H6 V-26 C22,-22 20,-2 28,8 H-28 C-20,-2 -22,-22 -6,-26 Z", "#ffd04a", "#dd972a", path("M-14,2 C-12,-8 -14,-16 -4,-20 C-9,-12 -7,-6 -8,2 Z", "#fff6c0"), 4) + s.paper(oval(0, 12, 6), "#dd972a", "#a86a1a", "", 2), (0, -34))
    # Small paper animals.
    P = lambda *a, **k: s.paper(*a, **{"rim": 2.8, **k})
    s.part("mouse", P("M-26,0 C-28,-20 -8,-28 8,-22 C18,-18 28,-8 32,-2 C30,2 20,2 14,0 Z", "#b7a6c4", "#8a7a9c", dot(20, -8, 2.2, fill=INK) + dot(31, -2, 2.4, fill="#ff8a9a")) + P(oval(8, -24, 9), "#b7a6c4", "#8a7a9c", dot(9, -23, 5, fill="#ffc0cc")) + line("M-26,-3 C-44,2 -46,-16 -58,-10", CREAM, 6) + line("M-26,-3 C-44,2 -46,-16 -58,-10", "#8a7a9c", 3), (0, 0))
    s.part("moth", P("M0,0 C-10,-26 -34,-26 -34,-8 C-34,4 -16,8 0,2 Z", "#fff0c8", "#e8c48a", dot(-22, -10, 5, fill="#ff9a6a")), (0, 0))
    s.part("moth_body", P(oval(0, 0, 4.5, 11), "#a96a38", "#7a4426", "", rim=2) + line("M-2,-10 q-4,-8 -9,-8 M2,-10 q4,-8 9,-8", "#7a4426", 2), (0, 0))
    s.part("bird", P("M-30,4 L-46,-4 L-30,-8 C-20,-24 4,-30 18,-20 L30,-16 L20,-10 C18,8 -8,14 -30,4 Z", "#5ec6f0", "#2f8cc4", path("M18,-20 L32,-16 L18,-10 Z", "#ffb43a") + dot(10, -16, 2.4, fill=INK) + path("M-16,-6 C-10,-16 4,-14 6,-6 C0,2 -12,2 -16,-6 Z", "#c4eeff")), (0, 0))
    s.part("snail", P("M-34,0 C-20,-8 -8,-6 14,-8 C18,-14 20,-20 26,-22 C34,-20 34,-8 28,0 Z", "#ffcf9a", "#e09a5c", dot(26, -16, 2, fill=INK)) + P(oval(-6, -20, 19, 18), "#ff8a5c", "#d1553f", line("M-6,-20 m-1,0 a4,4 0 1 1 5,5 a9,9 0 1 1 -10,-10 a13,13 0 0 1 16,-1", "#ffe0b0", 3)) + line("M24,-22 l-3,-9 M29,-21 l4,-8", "#e09a5c", 3), (0, 0))
    s.part("frog", P("M-28,0 C-34,-14 -22,-20 -16,-20 C-18,-34 -4,-36 -2,-28 H6 C8,-36 22,-34 20,-20 C30,-18 34,-10 28,0 Z", "#8fd45a", "#5aa040", dot(-8, -28, 4.4, fill="#fff") + dot(12, -28, 4.4, fill="#fff") + dot(-7, -27.4, 2.2, fill=INK) + dot(13, -27.4, 2.2, fill=INK) + line("M-10,-12 q12,8 24,0", INK, 2.2)), (0, 0))
    s.part("bug", P("M-20,0 C-20,-26 20,-26 20,0 Z", "#ff5f5a", "#c9344f", line("M0,-20 V0", INK, 2.4) + dot(-9, -9, 3, fill=INK) + dot(9, -8, 3, fill=INK) + dot(-4, -15, 2, fill=INK)) + P(oval(21, -5, 7, 6), "#4a3a5e", "#2e2440", dot(23, -6, 1.6)), (0, 0))
    s.part("crab", P("M-26,-4 C-26,-26 26,-26 26,-4 C18,4 -18,4 -26,-4 Z", "#ff7a5c", "#d1443f", dot(-8, -14, 3.4, fill="#fff") + dot(8, -14, 3.4, fill="#fff") + dot(-7, -13, 1.8, fill=INK) + dot(9, -13, 1.8, fill=INK) + line("M-5,-5 q5,4 10,0", INK, 2)), (0, 0))
    s.part("claw", P("M0,2 C-6,-8 -14,-12 -12,-24 C-6,-20 -4,-18 -2,-22 C6,-18 6,-8 4,2 Z", "#ff7a5c", "#d1443f"), (0, 0))
    s.part("jelly", P("M-24,0 C-26,-34 26,-34 24,0 C16,-5 10,-5 6,0 C2,-5 -4,-5 -8,0 C-12,-5 -18,-5 -24,0 Z", "#ff9ac8", "#c86aa8", dot(-6, -14, 2.4, fill=INK) + dot(8, -14, 2.4, fill=INK) + line("M-2,-8 q3,3 6,0", INK, 2)) + "".join(line(f"M{x},4 q6,8 0,16 q-6,8 0,14", CREAM, 5) + line(f"M{x},4 q6,8 0,16 q-6,8 0,14", "#c86aa8", 2.6) for x in (-14, 0, 14)), (0, 0))
    s.part("bat", P("M0,-2 C-8,-18 -26,-20 -40,-10 C-34,-8 -34,0 -34,6 C-26,0 -20,2 -16,8 C-10,2 -6,4 0,8 Z", "#8a6ac0", "#5a4090"), (0, 0))
    s.part("bat_body", P("M-9,-10 L-8,-20 L-2,-14 H2 L8,-20 L9,-10 C12,6 6,14 0,16 C-6,14 -12,6 -9,-10 Z", "#8a6ac0", "#5a4090", dot(-3.4, -5, 1.9) + dot(3.4, -5, 1.9) + dot(-3.4, -4.6, 1, fill=INK) + dot(3.4, -4.6, 1, fill=INK)), (0, 0))
    s.part("cat", P("M-20,0 C-24,-26 -16,-34 -14,-40 C-24,-50 -20,-62 -20,-72 L-10,-64 H4 L14,-72 C14,-62 18,-50 8,-40 C14,-30 22,-14 20,0 Z", "#6a5a8e", "#453a68", dot(-9, -53, 4, 4.6, "#ffe04a") + dot(4, -53, 4, 4.6, "#ffe04a") + dot(-8, -53, 1.6, 3.8, INK) + dot(5, -53, 1.6, 3.8, INK) + path("M-5,-47 h5 l-2.5,3 Z", "#ff9a9a")), (0, 0))
    s.part("cat_tail", line("M0,0 C24,-2 30,-20 20,-34", CREAM, 13) + line("M0,0 C24,-2 30,-20 20,-34", "#6a5a8e", 7.5), (0, 0))
    return s


def lamps():
    s = Sheet("lamps", (-90, -110, 180, 200), 1.0)
    for n, (glass, hot, trim, trim2) in {"a": ("#ffb43a", "#fff6c4", "#c97a3c", "#8a4a2c"), "b": ("#4a9af5", "#dff2ff", "#7a86b8", "#4a5488")}.items():
        s.part(f"lamp_{n}", line("M0,-74 C-20,-74 -20,-52 -12,-46 M0,-74 C20,-74 20,-52 12,-46", INK, 11) + line("M0,-74 C-20,-74 -20,-52 -12,-46 M0,-74 C20,-74 20,-52 12,-46", trim, 5)
               + s.cel("M-26,-34 C-22,-50 22,-50 26,-34 Z", trim, trim2, "", 4.5, -2, -3, "#ffe0b0") + s.cel("M-32,34 V-22 C-32,-32 32,-32 32,-22 V34 C32,44 -32,44 -32,34 Z", glass, glass, dot(0, 6, 27, 32, hot) + path("M-24,-18 C-26,0 -26,14 -24,28 L-17,28 C-19,12 -19,0 -16,-20 Z", "#ffffff", more='opacity=".75"'), 4.5, 0, 0)
               + s.cel(box(-37, -36, 74, 11, 5), trim, trim2, "", 4.5, 0, -4) + s.cel(box(-37, 36, 74, 13, 5), trim, trim2, "", 4.5, 0, -4), (0, 6))
    s.part("l_open", dot(-10, 2, 5.4, 7.4, INK) + dot(10, 2, 5.4, 7.4, INK) + dot(-8, -1, 2.2) + dot(12, -1, 2.2) + line("M-5,14 q5,5 10,0", INK, 3), (0, 0))
    s.part("l_shut", line("M-16,3 q6,5 12,0 M4,3 q6,5 12,0", INK, 3) + line("M-3,14 q3,3 6,0", INK, 2.6), (0, 0))
    s.part("l_glad", line("M-16,5 q6,-8 12,0 M4,5 q6,-8 12,0", INK, 3.4) + path("M-6,12 q6,2 12,0 q-1,8 -6,8 q-5,0 -6,-8 Z", "#a82a3a", INK, 2), (0, 0))
    s.part("arrow", s.toon("M0,-13 L15,5 H6 V14 H-6 V5 H-15 Z", "#fff6e0", "", 4), (0, 0))
    return s


out = Path(sys.argv[1])
for one in (hero(), moon(), things(), lamps()):
    one.save(out)
