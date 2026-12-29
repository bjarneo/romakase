"""The pirate ship: a deck of honey wood, a rail, a sail above, and the sea that leans behind it."""
import random

from pen import Sheet
from room import BOX, bench, box, bumps, cloud, counter, dot, INK, line, at, oval, path, smooth, soft, star, tiles, tufts


def planks(rows):
    """Long boards that go to one point far behind the ship."""
    dice, out, vy, u = random.Random(6), "", -160, .17
    y, y2 = 330, 650
    for k in range(-9, 9):
        a, b = (y - vy) * u, (y2 - vy) * u
        c = ["#dfa663", "#d59a58", "#e6b06f", "#cf9250"][dice.randrange(4)]
        out += path(f"M{k * a + 1.5:.1f},{y} H{(k + 1) * a - 1.5:.1f} L{(k + 1) * b - 2.5:.1f},{y2} H{k * b + 2.5:.1f} Z", c)
        for _ in range(2):
            t = dice.uniform(.08, .92)
            yy = y + (y2 - y) * t * t
            w = (yy - vy) * u
            out += line(f"M{k * w + 2:.1f},{yy:.1f} H{(k + 1) * w - 2:.1f}", "#9a6234", 3.4) + dot(k * w + w * .16, yy - 7, 2.6, 2, "#8a5228") + dot(k * w + w * .84, yy - 7, 2.6, 2, "#8a5228") + dot(k * w + w * .16, yy + 8, 2.6, 2, "#8a5228") + dot(k * w + w * .84, yy + 8, 2.6, 2, "#8a5228")
        for t in (.3, .62):
            w1, w2 = (y + 90 - vy) * u, (y2 - 60 - vy) * u
            out += line(f"M{k * w1 + w1 * t:.1f},{y + 90} L{k * w2 + w2 * t:.1f},{y2 - 60}", "#bf8446", 2.4)
    return out


def room(s):
    out = ""
    # The rail with its posts.
    for x in range(-470, 480, 47):
        out += s.cel(f"M{x - 9},224 C{x - 14},244 {x - 5},254 {x - 9},268 L{x - 11},300 H{x + 11} L{x + 9},268 C{x + 5},254 {x + 14},244 {x + 9},224 Z", "#c27a42", "#84482a", "", 4, -3, 0)
    out += s.toon(box(-520, 206, 1040, 24, 8), "#e2a05c", path("M-530,206 H530 V212 H-530 Z", "#ffce8e") + path("M-530,222 H530 V240 H-530 Z", "#a5653c"), 4.6)
    # The cabin walls at both sides, with a round window.
    for k in (-1, 1):
        wall = "M-740,-140 H-520 C-500,-60 -500,60 -508,330 H-740 Z M-632,150 a46,46 0 1 0 0.1,0 Z"
        inner = f'<g transform="scale({k} 1)"><path d="{wall}" fill="#8f4f36" stroke="{INK}" stroke-width="10" stroke-linejoin="round" fill-rule="evenodd"/><path d="{wall}" fill="#8f4f36" fill-rule="evenodd"/>'
        inner += "".join(line(f"M-740,{y} H-{504 + (4 if y > 100 else 8)}", "#6f3a28", 4) for y in (-70, -10, 50, 280)) + path("M-534,-140 C-516,-60 -516,60 -524,330 H-508 C-500,60 -500,-60 -520,-140 Z", "#b06a44")
        inner += path("M-632,140 a56,56 0 1 0 0.1,0 Z M-632,154 a42,42 0 1 0 0.1,0 Z", "#ffd23b", INK, 4.6, 'fill-rule="evenodd"') + "".join(dot(-632 + 49 * c, 196 + 49 * d, 4, fill="#a86a14") for c, d in ((0, 1), (0, -1), (1, 0), (-1, 0), (.7, .7), (-.7, .7), (.7, -.7), (-.7, -.7))) + "</g>"
        out += inner
    # The sail above, with stripes.
    d = "M-520,-140 H520 C500,-90 470,-40 440,-26 C300,30 -300,30 -440,-26 C-470,-40 -500,-90 -520,-140 Z"
    out += s.cel(d, "#fff4dc", "#d9bfa0", "".join(path(f"M{x},-150 L{x * .93 + 6:.0f},60 H{x * .93 + 60:.0f} L{x + 62},-150 Z", "#ff6a5c") for x in range(-520, 540, 124)) + path("M-540,-40 C-300,30 300,30 540,-40 V80 H-540 Z", "#7a3a4a", more='opacity=".22"'), 5, 0, -9)
    out += line("M-440,-26 C-470,20 -490,60 -506,96 M440,-26 C470,20 490,60 506,96", INK, 9) + line("M-440,-26 C-470,20 -490,60 -506,96 M440,-26 C470,20 490,60 506,96", "#e8c78e", 4)
    # The deck.
    out += path("M-740,300 H740 V660 H-740 Z", "#8a5228") + planks(None)
    out += path("M-740,300 H740 V880 H-740 Z", soft(s, "sun", 0, 480, 640, [(0, "#fff2b8", .34), (.55, "#ffd08a", .05), (1, "#3a1430", .42)]))
    out += path("M-740,330 H740 V376 H-740 Z", "#3a1430", more='opacity=".26"')
    out += bench(s, "#c98a50", "#965a34", "#2f5f86", "#234a6c", "".join(line(f"M{x},646 V700", "#ad7040", 4) for x in range(-640, 700, 118)))
    out += "".join(at(x, 806, line("M0,-34 V22 M-14,-20 H14 M-26,4 C-22,24 22,24 26,4", "#6fb2d8", 8) + dot(0, -42, 7, fill="#2f5f86", stroke="#6fb2d8", w=6)) for x in range(-520, 560, 208)) + "".join(line(f"M{x - 34},796 q17,-14 34,0 t34,0", "#4a86ae", 6) for x in range(-416, 460, 208))
    s.part("room", out, (0, 0))


def far(s):
    wave = lambda a, w, y: "M-560," + str(y) + " " + "".join(f"q{w / 4},-{a} {w / 2},0 t{w / 2},0 " for _ in range(int(1120 / w) + 1))
    for n, (c, d, a, w) in enumerate((("#2f9fd0", "#57c1e4", 8, 112), ("#2486bc", "#3fa9da", 11, 160), ("#1d6da2", "#3090c6", 14, 224))):
        s.part(f"sea{n}", path(wave(a, w, 0) + "V130 H-560 Z", c) + line(wave(a, w, 0), "#e4faff", 5) + line(wave(a * .6, w, 24), d, 5) + line(wave(a * .6, w, 58), d, 5), (0, 0))
    s.part("island", path("M-120,8 C-100,-26 -50,-30 -20,-22 C20,-44 90,-28 120,8 Z", "#f7dc9a") + path("M-70,-14 C-54,-54 0,-60 26,-24 C44,-40 78,-30 86,-8 Z", "#4fb06a") + path("M-60,-16 C-50,-44 -10,-52 10,-24 Z", "#74cc7c") + line("M44,-20 C40,-50 46,-70 56,-84", "#8a5a34", 8) + "".join(at(56, -86, path("M0,0 C14,-16 34,-12 42,4 C28,-2 14,2 0,0 Z", "#3f9a58"), a, k, abs(k)) for a, k in ((0, 1), (-40, .9), (30, .8), (0, -1), (40, -.9))), (0, 0))
    s.part("cloud0", cloud(190, 56, 3, "#ffffff", "#e3f1ff"), (0, 0))
    s.part("cloud1", cloud(110, 38, 5, "#ffffff", "#e3f1ff"), (0, 0))
    s.part("gull", line("M-24,2 C-16,-12 -6,-10 0,0 C6,-10 16,-12 24,2", INK, 8) + line("M-24,2 C-16,-12 -6,-10 0,0 C6,-10 16,-12 24,2", "#fff", 3), (0, 0))
    s.part("whale", s.cel("M-52,10 C-50,-28 10,-34 30,-6 C38,-10 44,-22 42,-34 C54,-32 58,-26 60,-20 C66,-26 74,-28 80,-24 C76,-10 62,2 46,14 C20,26 -30,26 -52,10 Z", "#5a8ee8", "#34599e", path("M-56,8 C-20,20 10,18 40,14 L20,40 H-56 Z", "#dfeeff"), 4, -3, -4) + dot(-30, -4, 3.4, 4.4, INK), (0, 0))
    s.part("lantern", line("M0,-26 V0", INK, 6) + s.toon("M-16,4 H16 L20,44 H-20 Z", "#ffe06a", path("M-9,10 H-1 L-3,44 H-12 Z", "#fff6c0"), 4.6) + s.cel("M-20,6 C-16,-12 16,-12 20,6 Z", "#5a4a78", "#3a2f54", "", 4.6, -2, -2) + s.toon(box(-23, 42, 46, 10, 4), "#5a4a78", "", 4.6), (0, -26))


def decor(s):
    s.part("d0", s.cel("M-186,-46 L-150,-54 L-60,-50 L40,-56 L150,-50 L188,-42 L180,-10 L190,20 L178,48 L90,54 L-20,50 L-120,56 L-184,46 L-178,10 Z", "#f2d79a", "#c79a56", path("M-120,-30 C-90,-48 -50,-34 -56,-14 C-60,4 -110,2 -120,-10 Z M40,8 C70,-14 130,-6 128,14 C120,36 60,36 40,20 Z", "#7fc08a") + path("M-20,-34 q12,-8 24,0 t24,0 M-60,30 q12,-8 24,0 t24,0 M100,-30 q10,-7 20,0 t20,0", "none", "#5aa6c8", 5) + f'<path d="M-90,-14 C-60,30 -10,20 10,0 S60,-30 86,8" fill="none" stroke="#d8383f" stroke-width="6" stroke-dasharray="14 11"/>' + line("M76,0 L98,18 M98,0 L76,18", "#d8383f", 7), 4.6, -3, -5), (0, 0))
    s.part("d1", s.cel("M-118,0 C-70,74 70,74 118,0 C76,34 -76,34 -118,0 Z", "#ff9a5c", "#c9602c", "".join(path(f"M{x},-10 L{x + 16},90 H{x + 34} L{x + 20},-10 Z", "#fff1d6") for x in (-94, -40, 14, 68)), 5, 0, -5) + line("M-118,0 L-134,-26 M118,0 L134,-26", INK, 7), (0, -26))
    s.part("d1b", "".join(at(k * 30, 4, s.cel("M-6,8 C-22,2 -26,-14 -16,-24 L-8,-12 L2,-22 C10,-12 6,4 -6,8 Z", "#ff5a4e", "#b82c34", "", 3.6, -2, -2), 0, k, 1) for k in (-1, 1)) + s.cel("M-28,10 C-32,-14 32,-14 28,10 C20,20 -20,20 -28,10 Z", "#ff6a5a", "#c23440", "", 4, -3, -3, "#ff9c8a") + line("M-14,-6 C-11,-2 -7,-2 -4,-6 M4,-6 C7,-2 11,-2 14,-6", INK, 3.4) + dot(0, 5, 3.4, 3, "#5a1228"), (0, 10))
    tents = "".join(line(f"M{x},60 C{x - 10},80 {x + 10},96 {x},{h}", INK, 10) + line(f"M{x},60 C{x - 10},80 {x + 10},96 {x},{h}", c, 4.6) for x, h, c in ((-34, 122, "#b79bff"), (-17, 134, "#ff9cc0"), (0, 126, "#b79bff"), (17, 136, "#ff9cc0"), (34, 120, "#b79bff")))
    s.part("d2", line("M0,-20 V14", INK, 7) + tents + s.cel("M-50,62 C-58,-2 58,-2 50,62 C40,72 34,54 25,64 C16,74 9,56 0,66 C-9,56 -16,74 -25,64 C-34,54 -40,72 -50,62 Z", "#c9b2ff", "#8a68dc", dot(-20, 30, 9, 6, "#fff", turn=-30, more='opacity=".8"'), 5, -5, -4, "#efe6ff") + dot(-13, 46, 4, 5, INK) + dot(13, 46, 4, 5, INK) + line("M-6,53 C-3,57 3,57 6,53", INK, 3), (0, -10))
    s.part("d3", line("M0,-20 V10", INK, 7) + s.cel("M-13,10 C-14,-2 14,-2 13,10 C34,22 36,54 40,80 L52,96 H-52 L-40,80 C-36,54 -34,22 -13,10 Z", "#ffd23b", "#cc861c", line("M-42,74 H42", "#cc861c", 6), 5, -6, -4, "#fff0a0"), (0, -10))
    s.part("d3b", dot(0, 8, 13, 12, "#a86a14", INK, 4.6), (0, -70))
    s.part("d3c", s.cel("M-30,2 C-30,-16 -8,-22 6,-18 C10,-34 34,-34 34,-16 C36,2 16,14 -6,12 L-36,14 Z", "#ffffff", "#c2cde2", path("M-34,4 C-24,-10 0,-12 8,0 C-2,10 -20,12 -34,10 Z", "#9aa8c4"), 4, -3, -3) + dot(24, -20, 2.8, 3.6, INK) + path("M32,-18 L50,-13 L33,-8 Z", "#ff9a2e", INK, 3) + line("M-4,12 V22 M8,12 V22", "#ff9a2e", 4), (0, 22))
    s.part("d4", line("M0,0 V-52 M-30,-52 H30", INK, 14) + line("M0,0 V-52 M-30,-52 H30", "#b06a3c", 6) + s.cel(oval(0, 2, 28, 10), "#c98246", "#8a4c28", "", 4.6, -2, -3), (0, 0))
    s.part("d4b", s.cel("M-10,30 L-22,56 L-6,50 L2,58 L8,30 Z", "#3f7ae0", "#2a50a8", "", 4, -2, -2) + s.cel("M-20,24 C-30,-10 -20,-46 4,-46 C28,-44 26,-16 20,8 C16,26 0,36 -20,24 Z", "#ff4f4a", "#b8242e", path("M-26,6 C-14,-8 4,-6 8,10 C2,26 -14,30 -24,24 Z", "#ffd23b") + path("M-26,16 C-14,8 0,10 6,18 L-6,34 L-26,28 Z", "#3f7ae0"), 4.6, -4, -4, "#ff8a7a") + dot(8, -26, 9, 10, "#fff", INK, 3) + dot(10, -25, 3.6, 4.6, INK) + s.cel("M18,-32 C36,-34 40,-18 28,-6 C26,-14 20,-16 16,-18 Z", "#ffb52e", "#cc7a1c", "", 3.8, -2, -2) + path("M-2,-44 C-10,-58 -2,-66 4,-62 C2,-56 8,-52 10,-46 Z", "#ffd23b", INK, 3.6), (0, 32))
    s.part("d5", s.cel("M-44,-34 H44 V2 C20,8 -20,8 -44,2 Z", "#a5653a", "#74401f", path("M-34,-40 H-22 V10 H-34 Z M22,-40 H34 V10 H22 Z", "#ffd23b") + line("M-50,-16 H50", "#74401f", 3.6), 5, -4, -2) + path("M-9,-34 H9 V-14 H-9 Z", "#ffd23b", INK, 3.6) + dot(0, -25, 3, fill=INK), (0, 0))
    s.part("d5b", path("M-40,2 C-40,-16 40,-16 40,2 Z", "#ffd23b", INK, 4) + "".join(dot(x, y, 7, fill="#ffe06a", stroke=INK, w=3) for x, y in ((-26, -6), (-10, -12), (8, -11), (24, -6))) + path("M-4,-16 L4,-26 L13,-18 L5,-9 Z", "#ff4f7e", INK, 3), (0, 0))
    s.part("d5c", s.cel("M-46,0 C-46,-34 46,-34 46,0 Z", "#c27a42", "#84482a", path("M-34,-40 H-22 V10 H-34 Z M22,-40 H34 V10 H22 Z", "#ffd23b"), 5, -4, -3, "#e8a86a"), (0, 0))


def sheets():
    a = Sheet("ship", BOX, 0.45)
    room(a)
    rope = "".join(line(f"M{x},330 q14,-12 28,0", "#e8c78e", 6) for x in range(-714, 714, 28))
    counter(a, "counter", "#c98246", "#f0b878", "#7a4630", "#5a3022", rope + "".join(path(star(x, 330, 13, 5, .5), "#ff8a5c", INK, 3) for x in range(-630, 700, 210)))
    b = Sheet("shipbits", (-590, -170, 1180, 340), 0.54)
    far(b)
    decor(b)
    return [a, b]
