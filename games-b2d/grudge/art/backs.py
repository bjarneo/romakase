"""What stands behind the maps: two strips for each theme, 1024 by 400 units each, which repeat from side to side.

The upper strip is far away and pale, and the lower one is nearer. They have no outline, so that the figures stand out.
"""
import math
import random

W, H = 1024, 400


def hills(y, waves, color, low=H):
    """Hills that end where they start: `waves` has (how many, how high, where it starts)."""
    top = " ".join(f"L{x},{y - sum(h * math.sin(x / W * math.tau * n + s) for n, h, s in waves):.1f}" for x in range(-8, W + 9, 8))
    return f'<path d="M-8,{low} {top} L{W + 8},{low} Z" fill="{color}"/>'


def at_hill(x, y, waves):
    return y - sum(h * math.sin(x / W * math.tau * n + s) for n, h, s in waves)


def put(x, y, body, size=1.0, flip=False, turn=0):
    """Draw at a place, and again over both sides."""
    return "".join(f'<g transform="translate({x + d:.0f} {y:.0f}) rotate({turn}) scale({-size if flip else size:.2f} {size:.2f})">{body}</g>' for d in (-W, 0, W))


def bare_tree(c, seed, h=150):
    r = random.Random(seed)
    out = []
    def branch(x, y, a, l, w):
        x2, y2 = x + math.cos(a) * l, y + math.sin(a) * l
        bx, by = x + math.cos(a + 0.35) * l * 0.55, y + math.sin(a + 0.35) * l * 0.55
        out.append(f'<path d="M{x:.0f},{y:.0f} Q{bx:.0f},{by:.0f} {x2:.0f},{y2:.0f}" stroke="{c}" stroke-width="{w:.1f}" fill="none" stroke-linecap="round"/>')
        if w > 3.2:
            for s in (-1, 1):
                branch(x2, y2, a + s * r.uniform(0.35, 0.8), l * r.uniform(0.6, 0.8), w * 0.62)
    branch(0, 6, -math.pi / 2 + r.uniform(-0.2, 0.2), h * 0.42, h * 0.13)
    return "".join(out)


def tomb(c, l, kind=0):
    if kind == 0: return f'<path d="M-15,4 V-28 Q0,-46 15,-28 V4 Z" fill="{c}"/><path d="M-9,-26 Q-3,-34 4,-34" stroke="{l}" stroke-width="3.5" fill="none" stroke-linecap="round"/>'
    return f'<path d="M-6,4 V-22 H-18 V-32 H-6 V-46 H6 V-32 H18 V-22 H6 V4 Z" fill="{c}"/><path d="M-14,-29 H-3 M-3,-42 V-34" stroke="{l}" stroke-width="3" stroke-linecap="round"/>'


def graveyard():
    fw, mw = [(1, 26, 0), (3, 12, 1)], [(2, 20, 2), (5, 7, 0)]
    church = '<path d="M-60,30 V-50 H-26 V-104 L-6,-168 L14,-104 V-50 L50,-84 L88,-50 V30 Z" fill="#4a3a86"/><path d="M-6,-190 V-160 M-14,-180 H2" stroke="#4a3a86" stroke-width="5"/><g fill="#ffd777"><path d="M-12,-74 V-88 Q-6,-98 0,-88 V-74 Z"/><path d="M30,-10 V-30 Q38,-42 46,-30 V-10 Z"/><path d="M58,-10 V-30 Q66,-42 74,-30 V-10 Z"/><path d="M-46,-6 V-24 Q-39,-34 -32,-24 V-6 Z"/></g>'
    far = hills(250, fw, "#5a4797") + put(300, at_hill(300, 250, fw), church) + put(790, at_hill(790, 250, fw) + 8, church, 0.62, True)
    for x, s in ((90, 1), (520, 2), (660, 3), (960, 4)): far += put(x, at_hill(x, 250, fw) + 6, bare_tree("#4a3a86", s, 110))
    far += hills(310, [(2, 16, 1), (3, 10, 2)], "#4a3a86")
    mid = hills(270, mw, "#33276a")
    for x, s, h in ((120, 5, 210), (470, 8, 170), (820, 11, 230)): mid += put(x, at_hill(x, 270, mw) + 8, bare_tree("#33276a", s, h))
    fence = "".join(f'<path d="M{x},6 V-40 L{x + 5},-50 L{x + 10},-40 V6 Z" fill="#2a1f5a"/>' for x in range(0, 200, 24)) + '<path d="M-6,-30 H204 M-6,-8 H204" stroke="#2a1f5a" stroke-width="6"/>'
    mid += put(560, 300, fence)
    for x, k in ((210, 0), (270, 1), (330, 0), (640, 0), (700, 1), (930, 0), (985, 1), (30, 0)): mid += put(x, at_hill(x, 270, mw) + 8, tomb("#2a1f5a", "#5a4a94", k), 1.15, turn=random.Random(x).randint(-9, 9))
    return far, mid + hills(330, [(3, 10, 0), (4, 6, 1)], "#2a1f5a")


def swamp():
    fw, mw = [(2, 8, 0)], [(2, 9, 2), (5, 4, 0)]
    def cypress(c, l, h): return f'<path d="M-9,-{h} L-14,-40 Q-20,-10 -46,8 H46 Q20,-10 14,-40 L9,-{h} Z" fill="{c}"/>' + "".join(f'<path d="M{x},{y} c-34,-14 -78,-6 -84,14 c10,12 26,6 34,0 c8,14 28,14 38,2 c10,10 30,10 38,-2 c10,8 28,8 34,-4 c-6,-16 -34,-22 -60,-10 Z" fill="{l}"/><path d="M{x - 56},{y + 14} v38 M{x - 36},{y + 16} v24 M{x + 6},{y + 16} v46 M{x + 26},{y + 12} v28" stroke="{l}" stroke-width="6" stroke-linecap="round"/>' for x, y in ((8, -h), (-24, -h + 52), (34, -h + 80)))
    far = hills(300, fw, "#6fa37a")
    for x, h in ((70, 220), (230, 180), (420, 250), (600, 190), (760, 230), (930, 200)): far += put(x, 306, cypress("#6fa37a", "#7fb285", h), 0.85)
    hut = '<path d="M-60,-60 H60 V0 H-60 Z" fill="#2f5b4c"/><path d="M-80,-56 L0,-112 L80,-56 Z" fill="#274d42"/><path d="M-50,0 V70 M50,0 V70 M0,0 V70" stroke="#274d42" stroke-width="10"/><path d="M-30,-40 h24 v24 h-24 Z M16,-44 h22 v44 h-22 Z" fill="#ffe27a"/><path d="M34,-90 v-40 h16 v52 Z" fill="#274d42"/>'
    mid = put(520, 262, hut)
    for x, h in ((40, 280), (300, 250), (760, 290), (930, 240)): mid += put(x, 306, cypress("#2f5b4c", "#3c6f58", h), 1.1, x > 500)
    mid += hills(310, mw, "#274d42")
    r = random.Random(4)
    for _ in range(26):
        x = r.uniform(0, W)
        h = r.uniform(40, 84)
        mid += put(x, 312, f'<path d="M0,6 Q-3,-{h * .5:.0f} 2,-{h:.0f}" stroke="#274d42" stroke-width="5" fill="none"/><path d="M2,-{h:.0f} v-22" stroke="#1f3f37" stroke-width="10" stroke-linecap="round"/>')
    return far, mid


def volcano():
    fw = [(2, 18, 0), (5, 8, 1)]
    cone = '<path d="M-230,60 C-150,20 -90,-90 -54,-170 Q-20,-154 0,-166 Q26,-152 50,-172 C90,-90 150,20 240,60 Z" fill="#7c2a3e"/><path d="M-54,-170 Q-20,-154 0,-166 Q26,-152 50,-172 L60,-146 Q44,-120 40,-140 Q28,-90 16,-134 Q0,-60 -14,-132 Q-30,-104 -38,-138 Q-52,-116 -64,-148 Z" fill="#ffb13d"/><path d="M-120,-20 C-90,-60 -80,-100 -66,-130" stroke="#9c3a48" stroke-width="10" fill="none" stroke-linecap="round"/>'
    far = put(280, 270, cone) + put(800, 290, cone, 0.62, True) + hills(300, fw, "#682238")
    mid = ""
    r = random.Random(3)
    for x in range(20, 1024, 92):
        h, w, lean = r.uniform(70, 190), r.uniform(28, 50), r.uniform(-24, 24)
        mid += put(x, 330, f'<path d="M-{w:.0f},20 L{-w * .6 + lean * .6:.0f},-{h * .6:.0f} L{lean:.0f},-{h:.0f} L{w * .5 + lean * .5:.0f},-{h * .5:.0f} L{w:.0f},20 Z" fill="#43182f"/><path d="M{lean:.0f},-{h:.0f} L{w * .5 + lean * .5:.0f},-{h * .5:.0f} L{w:.0f},20 L{w * .3:.0f},20 Z" fill="#371228"/>')
    mid += hills(330, [(3, 12, 0), (7, 5, 1)], "#371228")
    for x in (150, 480, 860): mid += put(x, 352, '<path d="M-60,30 Q-20,-8 0,10 Q30,-14 70,30 Z" fill="#ff7a2a"/><path d="M-34,30 Q-10,8 4,20 Q24,4 44,30 Z" fill="#ffc34d"/>')
    return far, mid


def ice():
    peak = '<path d="M-190,60 L-60,-150 L-20,-110 L30,-190 L200,60 Z" fill="#6ea7d8"/><path d="M-60,-150 L-20,-110 L30,-190 L78,-110 L44,-126 L30,-96 L4,-120 L-24,-74 L-46,-104 L-86,-84 L-100,-86 Z" fill="#eaf8ff"/><path d="M30,-190 L200,60 H70 L20,-60 Z" fill="#5a93c8" opacity=".55"/>'
    far = put(200, 280, peak) + put(560, 290, peak, 0.8, True) + put(880, 285, peak, 0.95) + hills(310, [(2, 12, 0)], "#8cc3e6")
    def pine(c, s): return "".join(f'<path d="M{-w},{y} Q0,{y - 14} {w},{y} L0,{y - 62} Z" fill="{c}"/><path d="M{-w * .7:.0f},{y - 8} Q0,{y - 22} {w * .3:.0f},{y - 12} L0,{y - 62} Z" fill="{s}"/>' for w, y in ((44, 0), (34, -36), (24, -72))) + f'<path d="M-6,0 h12 v16 h-12 Z" fill="{c}"/>'
    mid = ""
    r = random.Random(9)
    for x in range(10, 1024, 64): mid += put(x + r.uniform(-14, 14), 306 + r.uniform(-8, 10), pine("#2f6296", "#dff3ff"), r.uniform(0.75, 1.5))
    igloo = '<path d="M-70,20 C-70,-70 70,-70 70,20 Z" fill="#cfeaf8"/><path d="M20,-42 C60,-30 70,0 70,20 H30 Z" fill="#a8d2ec"/><path d="M-24,20 v-22 q0,-22 24,-22 q24,0 24,22 v22 Z" fill="#234f80"/><path d="M-62,-8 H-30 M-44,-32 H38 M32,-8 H62" stroke="#8fbfe0" stroke-width="4"/>'
    mid += put(430, 320, igloo)
    return far, mid + hills(326, [(2, 10, 1), (3, 6, 0)], "#c4e3f5") + hills(356, [(3, 8, 2)], "#a4cfea")


def candy():
    fw = [(2, 26, 0), (3, 12, 1)]
    def lolly(c, d, h): return f'<path d="M0,10 V-{h}" stroke="#fff3e6" stroke-width="11"/><circle cy="-{h + 40}" r="46" fill="{c}"/><path d="M0,-{h + 40} m0,0 c10,-14 28,-2 18,14 c-14,20 -46,6 -40,-20 c8,-30 52,-26 60,2 c6,30 -20,52 -46,44" fill="none" stroke="{d}" stroke-width="9" stroke-linecap="round"/>'
    far = hills(280, fw, "#ffb3cf") + "".join(put(x, at_hill(x, 280, fw) + 4, lolly(c, d, h), s) for x, c, d, h, s in ((90, "#ffd0e2", "#ff9cc4", 90, .9), (330, "#c9f2e8", "#93dfcf", 120, .8), (610, "#fff0b8", "#ffd766", 100, .95), (850, "#e1d2ff", "#b99cf2", 130, .8)))
    def cone(): return '<path d="M-56,-90 L0,60 L56,-90 Z" fill="#f2b56a"/><path d="M-40,-60 L20,20 M-20,-86 L34,-30 M40,-60 L-20,20 M20,-86 L-34,-30" stroke="#d99346" stroke-width="5"/><path d="M-66,-84 C-84,-134 -40,-150 -36,-150 C-34,-200 40,-200 40,-150 C84,-144 78,-90 62,-82 C50,-66 36,-90 20,-74 C4,-60 -10,-88 -26,-74 C-44,-62 -56,-72 -66,-84 Z" fill="#ff8ab4"/><path d="M-46,-128 C-30,-140 -20,-130 -18,-150 C-14,-172 0,-178 12,-178" stroke="#ffd3e3" stroke-width="9" fill="none" stroke-linecap="round"/><circle cx="4" cy="-196" r="17" fill="#e8324f"/>'
    mw = [(2, 18, 2), (5, 5, 0)]
    mid = put(200, 300, cone(), 1.05) + put(720, 306, cone(), 0.85, True)
    cane = '<path d="M0,20 V-120 q0,-44 40,-44 q38,0 38,40" fill="none" stroke="#ffffff" stroke-width="24" stroke-linecap="round"/><path d="M0,20 V-120 q0,-44 40,-44 q38,0 38,40" fill="none" stroke="#ef4f74" stroke-width="24" stroke-dasharray="18 20"/>'
    mid += put(450, 310, cane) + put(930, 316, cane, 0.85, True)
    mid += hills(300, mw, "#ff86b3") + hills(306, mw, "#f7709f")
    for x, c in ((60, "#ffd35c"), (330, "#8fe3d0"), (580, "#b79cf0"), (840, "#8fe3d0")): mid += put(x, at_hill(x, 300, mw) + 16, f'<path d="M-40,14 C-40,-48 40,-48 40,14 Z" fill="{c}"/><path d="M-26,-8 C-22,-24 -10,-28 -2,-28" stroke="#fff" stroke-width="7" stroke-linecap="round" fill="none" opacity=".8"/>')
    return far, mid


def desert():
    pyr = '<path d="M-170,40 L0,-130 L170,40 Z" fill="#e8a860"/><path d="M0,-130 L170,40 H40 Z" fill="#d08e4c"/><path d="M-70,-54 H-10 M-110,-14 H-30 M-40,-90 H-10" stroke="#f3c07c" stroke-width="6"/>'
    far = put(260, 270, pyr, 1.2) + put(520, 276, pyr, 0.7) + put(850, 274, pyr, 0.95) + hills(290, [(1, 14, 1), (3, 9, 0)], "#f0b468")
    cactus = '<path d="M0,10 V-120" stroke="#5e8f58" stroke-width="32" stroke-linecap="round"/><path d="M0,-46 H-36 V-84 M0,-66 H38 V-108" stroke="#5e8f58" stroke-width="22" stroke-linecap="round" stroke-linejoin="round" fill="none"/><path d="M-6,0 V-122" stroke="#7fb06e" stroke-width="7" stroke-linecap="round"/><circle cx="2" cy="-142" r="9" fill="#ff7f8a"/>'
    pillar = '<path d="M-26,20 L-22,-120 H22 L26,20 Z" fill="#c98549"/><path d="M4,20 L6,-120 H22 L26,20 Z" fill="#b57340"/><path d="M-34,-120 h68 v-20 h-68 Z" fill="#d6935a"/><path d="M-22,-90 H8 M-23,-50 H9 M-24,-10 H10" stroke="#a9683a" stroke-width="5"/>'
    mw = [(2, 22, 2), (3, 8, 0)]
    mid = "".join(put(x, at_hill(x, 300, mw) + 8, b, s, f, t) for x, b, s, f, t in ((90, cactus, 1.1, False, 0), (330, pillar, 1.1, False, -4), (420, pillar, 0.7, False, 9), (640, cactus, 0.85, True, 0), (720, cactus, 0.55, False, 0), (890, pillar, 1.25, False, 3)))
    return far, mid + hills(300, mw, "#dc954e") + hills(340, [(1, 12, 0), (4, 6, 2)], "#cb8343")


def mushroom():
    def shroom(c, l, stem, h, w, dots): return f'<path d="M-{w * .16:.0f},10 Q-{w * .05:.0f},-{h * .5:.0f} -{w * .1:.0f},-{h} H{w * .1:.0f} Q{w * .05:.0f},-{h * .5:.0f} {w * .2:.0f},10 Z" fill="{stem}"/><path d="M-{w},-{h - 10} C-{w},-{h + w * 1.05:.0f} {w},-{h + w * 1.05:.0f} {w},-{h - 10} C{w * .5:.0f},-{h - 26} -{w * .5:.0f},-{h - 26} -{w},-{h - 10} Z" fill="{c}"/><path d="M-{w * .74:.0f},-{h + w * .3:.0f} C-{w * .5:.0f},-{h + w * .66:.0f} -{w * .2:.0f},-{h + w * .74:.0f} 0,-{h + w * .74:.0f}" stroke="{l}" stroke-width="7" fill="none" stroke-linecap="round"/>' + (f'<g fill="{l}"><ellipse cx="{w * .3:.0f}" cy="-{h + w * .38:.0f}" rx="{w * .16:.0f}" ry="{w * .11:.0f}"/><ellipse cx="-{w * .25:.0f}" cy="-{h + w * .2:.0f}" rx="{w * .12:.0f}" ry="{w * .08:.0f}"/><ellipse cx="{w * .66:.0f}" cy="-{h + w * .1:.0f}" rx="{w * .09:.0f}" ry="{w * .07:.0f}"/></g>' if dots else "")
    far = "".join(put(x, 306, shroom("#3a5aa8", "#4e74c4", "#3a5aa8", h, w, True)) for x, h, w in ((80, 150, 80), (250, 210, 100), (430, 120, 60), (590, 190, 92), (770, 140, 70), (930, 220, 90))) + hills(300, [(2, 12, 0), (5, 5, 1)], "#33509a")
    mid = "".join(put(x, 330, shroom(c, l, "#2a3d86", h, w, True), 1, f) for x, c, l, h, w, f in ((40, "#7a4fc0", "#b78cf0", 190, 74, False), (330, "#2f8fb0", "#7ce8dc", 150, 92, False), (560, "#7a4fc0", "#b78cf0", 110, 50, True), (720, "#2f8fb0", "#7ce8dc", 220, 84, True), (910, "#7a4fc0", "#b78cf0", 130, 62, False)))
    r = random.Random(5)
    for _ in range(18):
        x, h = r.uniform(0, W), r.uniform(24, 60)
        mid += put(x, 334, f'<path d="M0,6 Q-4,-{h * .6:.0f} 6,-{h:.0f}" stroke="#223272" stroke-width="5" fill="none"/><circle cx="6" cy="-{h:.0f}" r="8" fill="#8ff5e6"/>')
    return far, mid + hills(330, [(3, 12, 0), (4, 7, 1)], "#223272")


def sky():
    def puff(c, l): return f'<path d="M-130,30 C-170,26 -162,-24 -122,-20 C-118,-66 -52,-78 -36,-44 C-14,-92 66,-88 66,-34 C104,-56 146,-24 120,6 C140,20 126,32 110,30 Z" fill="{c}"/><path d="M-116,-10 C-108,-46 -70,-54 -52,-40 M-24,-50 C0,-72 34,-66 46,-48" stroke="{l}" stroke-width="9" stroke-linecap="round" fill="none"/>'
    isle = '<path d="M-110,0 C-70,-18 70,-18 110,0 C90,40 40,60 20,110 C0,80 -20,90 -30,60 C-60,50 -100,30 -110,0 Z" fill="#8fb4e6"/><path d="M-110,0 C-70,-18 70,-18 110,0 C80,16 -80,16 -110,0 Z" fill="#a9dcc0"/>'
    far = put(180, 180, isle + '<path d="M-20,-10 v-60 h40 v60 Z" fill="#c2d8f4"/><path d="M-30,-68 L0,-104 L30,-68 Z" fill="#a9c4ec"/>', 1) + put(700, 120, isle + '<path d="M-40,-8 q10,-60 20,0 M0,-10 q12,-80 24,0 M34,-8 q8,-46 18,0" fill="#93cdb0"/>', 0.8) + put(440, 300, puff("#d9f0ff", "#ffffff"), 1) + put(900, 310, puff("#d9f0ff", "#ffffff"), 1.15) + put(60, 330, puff("#cfeaff", "#f4fbff"), 1.2) + put(660, 340, puff("#cfeaff", "#f4fbff"), 1.25) + f'<rect x="-8" y="356" width="{W + 16}" height="50" fill="#cfeaff"/>'
    balloon = '<path d="M-56,-90 C-56,-170 56,-170 56,-90 C56,-46 20,-24 12,0 H-12 C-20,-24 -56,-46 -56,-90 Z" fill="#ff9a8a"/><path d="M-20,-146 C-34,-110 -24,-40 -8,0 H8 C24,-40 34,-110 20,-146 Z" fill="#ffe3b0"/><path d="M-12,2 L-10,22 M12,2 L10,22" stroke="#8a6a5a" stroke-width="3"/><path d="M-15,20 h30 l-4,20 h-22 Z" fill="#b98a5e"/>'
    mid = put(230, 190, balloon, 0.9) + put(780, 130, balloon, 0.6, True)
    for x, y, s in ((100, 330, 1.2), (380, 345, 1.0), (620, 325, 1.3), (900, 342, 1.15)): mid += put(x, y, puff("#ffffff", "#ffffff") + '<path d="M-130,30 C-90,20 40,28 110,-4 C126,-2 130,4 120,6 C140,20 126,32 110,30 Z" fill="#c9e4f8"/>', s)
    return far, mid + f'<rect x="-8" y="366" width="{W + 16}" height="40" fill="#dff1fd"/>'


THEMES = {"graveyard": graveyard, "swamp": swamp, "volcano": volcano, "ice": ice, "candy": candy, "desert": desert, "mushroom": mushroom, "sky": sky}


def svg(name):
    far, mid = THEMES[name]()
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H * 2}"><defs><clipPath id="a"><rect width="{W}" height="{H}"/></clipPath></defs><g clip-path="url(#a)">{far}</g><g transform="translate(0 {H})"><g clip-path="url(#a)">{mid}</g></g></svg>'
