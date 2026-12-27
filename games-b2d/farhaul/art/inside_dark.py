"""The dark helpers for the people, the halls and the ship: one hard light, deep ink, wounds, bandages, chains, bottles and blood."""
import random

from inside_kit import *

BLOOD, BLOOD2, BLOOD3 = "#8e1420", "#5c0c16", "#c22a30"
BONE, BONE2, RAG, RAG2 = "#d8c8a0", "#9c8860", "#c9bc9c", "#8f8265"
SOOT, COAL, RUST, RUST2, OLIVE, LEAD = "#2a2630", "#17131c", "#9a4a2a", "#6b2e1e", "#6b6a42", "#5a6070"


def noir(d, c, w=5.5, k=8, inside="", rim=None, deep=.78):
    """A shape under one hard light from the upper left: its colour, a dark tone, and ink at the right and below."""
    i = new_id()
    out = f'<clipPath id="{i}"><path d="{d}"/></clipPath><g clip-path="url(#{i})">'
    out += f'<path d="{d}" fill="{rim or mix(c, INK, .55)}"/>'
    out += f'<path d="{d}" fill="{mix(c, INK, deep)}" transform="translate({-k * .32:.1f},{-k * .2:.1f})"/>'
    out += f'<path d="{d}" fill="{mix(c, INK, .4)}" transform="translate({-k * 1.05:.1f},{-k * .8:.1f})"/>'
    out += f'<path d="{d}" fill="{c}" transform="translate({-k * 2:.1f},{-k * 1.5:.1f})"/>'
    out += inside + "</g>"
    # The outline is heavier at the right and below.
    return out + f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="{w * .8:.1f}" stroke-linejoin="round" transform="translate({w * .22:.1f},{w * .26:.1f})"/><path d="{d}" fill="none" stroke="{INK}" stroke-width="{w}" stroke-linejoin="round"/>'


def nbox(x, y, w, h, c, r=4, o=4.5, k=4, inside="", rim=None):
    return noir(box(x, y, w, h, r), c, o, k, inside, rim)


def wr(d, w=3, c=INK, op=1):
    """A wrinkle."""
    return line(d, c, w, f'opacity="{op}"' if op != 1 else "")


def shadow(d, op=.6):
    return f'<path d="{d}" fill="{INK}" opacity="{op}"/>'


def scar(x, y, n, turn=0, c="#7a2a30", s=7):
    """A long wound with stitches. It goes to the right from the point."""
    w = n * s
    return at(x, y, line(f"M0,0 q{w * .5:.0f},{-s * .5:.1f} {w},0", c, 4.2) + line(f"M0,0 q{w * .5:.0f},{-s * .5:.1f} {w},0", "#e0a0a0", 1.2) + "".join(line(f"M{i * s + s * .5:.1f},{-s * .62:.1f} l1.5,{s * 1.1:.1f}", INK, 2.2) for i in range(n)), turn)


def staples(x, y, n, turn=0, s=7):
    return at(x, y, line(f"M0,0 H{n * s}", "#5c1c24", 2.6) + "".join(line(f"M{i * s + s * .5:.1f},-3.5 V3.5", INK, 3.6) + line(f"M{i * s + s * .5:.1f},-3 V3", "#cdd3df", 1.6) for i in range(n)), turn)


def blood(x, y, r, seed=1, c=BLOOD, drip=0, op=1):
    """A stain with drops around it, and with `drip` it runs down."""
    q = random.Random(seed)
    from math import cos, pi, sin
    n = 11
    pts = [(x + cos(i * 2 * pi / n) * r * q.uniform(.62, 1.12), y + sin(i * 2 * pi / n) * r * q.uniform(.55, 1.0)) for i in range(n)]
    d = f"M{(pts[0][0] + pts[-1][0]) / 2:.1f},{(pts[0][1] + pts[-1][1]) / 2:.1f}" + "".join(f" Q{p[0]:.1f},{p[1]:.1f} {(p[0] + z[0]) / 2:.1f},{(p[1] + z[1]) / 2:.1f}" for p, z in zip(pts, pts[1:] + pts[:1])) + " Z"
    out = f'<path d="{d}" fill="{c}"/>'
    for _ in range(6):
        a, f = q.uniform(0, 2 * pi), r * q.uniform(1.15, 1.75)
        out += oval(round(x + cos(a) * f, 1), round(y + sin(a) * f, 1), round(r * q.uniform(.06, .17), 1), round(r * q.uniform(.06, .15), 1), c)
    for i in range(drip):
        dx, l = q.uniform(-.55, .55) * r, r * q.uniform(.9, 2.2)
        out += line(f"M{x + dx:.1f},{y:.1f} v{l:.1f}", c, max(1.6, r * .15)) + oval(round(x + dx, 1), round(y + l, 1), round(max(1.3, r * .11), 1), round(max(1.8, r * .16), 1), c)
    out += f'<path d="{d}" fill="{BLOOD3}" opacity=".45" transform="translate({x * .45:.1f},{y * .45 - r * .06:.1f}) scale(.55)"/>'
    return f'<g opacity="{op}">{out}</g>' if op != 1 else out


def smear(x, y, w, h, c=BLOOD2, op=.8, turn=0):
    """Blood that somebody tried to wipe away."""
    return at(x, y, f'<g opacity="{op}">' + "".join(line(f"M{-w / 2 + (i * 13) % 9:.0f},{i * h / 4 - h / 2:.1f} q{w * .3:.0f},{-h * .18:.1f} {w * (.72 + .07 * ((i * 3) % 4)):.0f},{(i % 2) * 2 - 1}", c, h * .19) for i in range(5)) + "</g>", turn)


def wrap(x, y, w, h, n, turn=0, c=RAG, spot=None):
    """Bandages around something, as a patch of strips."""
    s = h / n
    d = box(x, y, w, h, 3)
    out = f'<path d="{d}" fill="{c}"/>' + clip(d, "".join(line(f"M{x - 3},{y + i * s + (3 if i % 2 else -2):.1f} L{x + w + 3},{y + i * s + (-2 if i % 2 else 4):.1f}", INK, 2.4) for i in range(n + 1)) + (blood(spot[0], spot[1], spot[2], int(x + y), BLOOD, 0, .9) if spot else "")) + path(d, "none", 4)
    return at(0, 0, out, 0) if not turn else at(x + w / 2, y + h / 2, at(-(x + w / 2), -(y + h / 2), out), turn)


def teeth(x, y, w, n, h=6, up=False, seed=3, c="#d9c98a"):
    """Uneven teeth. Some are missing."""
    q = random.Random(seed)
    s, out = w / n, ""
    for i in range(n):
        if q.random() < .16:
            continue
        t = h * q.uniform(.65, 1.3)
        out += path(f"M{x + i * s + .4:.1f},{y} h{s - .8:.1f} l{q.uniform(-1.6, .4):.1f},{-t if up else t:.1f} h{-(s - 2.2):.1f} Z", mix(c, "#6b4a2a", q.uniform(0, .45)), 1.8)
    return out


def cigar(x, y, turn=0, l=26):
    """The burning end is at the far side. The code adds the glow."""
    return at(x, y, line(f"M0,0 H{l}", INK, 11) + line(f"M0,0 H{l - 1}", "#6b4028", 6) + line(f"M3,-1.5 H{l - 8}", "#9a6a44", 1.8) + line(f"M{l * .3:.0f},-3 V3", BRASS, 3) + oval(l, 0, 3.4, 4, "#ff7a2e", 2) + oval(l + 1, -1, 1.6, 2, "#ffe08a"), turn)


def hole(x, y, r=4):
    """A bullet hole in metal or wood."""
    return "".join(line(f"M{x},{y} l{dx * r:.1f},{dy * r:.1f}", INK, 1.6) for dx, dy in ((2, .6), (-1.7, 1.1), (.4, -2.1), (-1.2, -1.4))) + oval(x, y, r * 1.25, r * 1.2, "#8f8a96") + oval(x + .6, y + .6, r, r, COAL)


def chain(x, y, n, turn=0, c=LEAD, s=9):
    """A chain that hangs down from the point."""
    return at(x, y, "".join(oval(0, i * s + s * .5, 3.4 if i % 2 == 0 else 1.4, s * .66, "none", 0, f'stroke="{INK}" stroke-width="5.4"') + oval(0, i * s + s * .5, 3.4 if i % 2 == 0 else 1.4, s * .66, "none", 0, f'stroke="{lt(c, .25)}" stroke-width="2"') for i in range(n)), turn)


def meathook(x, y, k=1.0, wet=True):
    return at(x, y, line("M0,-10 V6 C0,24 -20,24 -19,8", INK, 8) + line("M0,-10 V6 C0,24 -20,24 -19,8", "#a8adba", 3.6) + (line("M-19,10 v9", BLOOD, 3) if wet else ""), 0, k)


def rags(x0, x1, y, c, seed=1, h=12, o=4):
    """A torn lower edge as path data from right to left."""
    q = random.Random(seed)
    n = max(4, int(abs(x1 - x0) / 9))
    pts = [(x1 + (x0 - x1) * i / n, y + (q.uniform(0, h) if i % 2 else -q.uniform(0, h * .5))) for i in range(n + 1)]
    return " ".join(f"L{a:.1f},{b:.1f}" for a, b in pts)


def poster(x, y, w, h, head, price="5000", turn=0, c="#c9b68c"):
    """WANTED, with a face and a price."""
    face = {"bug": oval(0, 0, 8, 10, INK) + line("M-5,-8 l-6,-8 M5,-8 l6,-8", INK, 2) + oval(-3, -2, 1.8, 2.4, c) + oval(3, -2, 1.8, 2.4, c), "man": oval(0, -2, 7, 8, INK) + path("M-13,14 Q0,0 13,14 Z", INK) + line("M-9,-8 H9", INK, 3.4) + oval(-3, -2, 1.5, 1.5, c) + oval(3, -2, 1.5, 1.5, c), "jaw": path("M-10,-9 Q0,-17 10,-9 L8,9 Q0,14 -8,9 Z", INK) + line("M-6,4 h12 M-4,2 v4 M0,2 v4 M4,2 v4", c, 1.4) + oval(-4, -3, 1.8, 1.8, "#c22a30") + oval(4, -3, 1.8, 1.8, "#c22a30")}[head]
    k = w / 40
    return at(x, y, path(f"M0,0 L{w},2 L{w - 1},{h - 5} L{w - 7},{h} L2,{h - 1} Z", c, 3.4) + shadow(f"M0,{h * .62:.0f} L{w},{h * .5:.0f} V{h} H0 Z", .16) + line(f"M{w * .15:.1f},{h * .13:.1f} H{w * .85:.1f}", INK, h * .1) + at(w / 2, h * .47, face, 0, k) + line(f"M{w * .22:.1f},{h * .84:.1f} H{w * .78:.1f}", BLOOD, h * .09) + oval(w / 2, 3, 2.4, 2.4, "#a8adba", 1.6), turn)


def bodybag(x, y, l=110, c="#2c3038", turn=0):
    """Somebody lies in it. The point is under the feet."""
    return at(x, y, noir(f"M0,-2 C-4,-16 10,-20 {l * .2:.0f},-22 C{l * .4:.0f},-30 {l * .6:.0f},-32 {l * .76:.0f},-26 C{l * .9:.0f},-32 {l + 4},-22 {l},-6 Q{l},0 {l - 8},0 H6 Z", c, 4.6, 4, wr(f"M6,-14 C{l * .3:.0f},-20 {l * .6:.0f},-24 {l - 4},-18", 2.4, "#8f94a3") + "".join(line(f"M{l * k:.0f},{-19 - 6 * k:.0f} v5", "#8f94a3", 1.6) for k in (.15, .25, .35, .45, .55, .65, .75, .85))) + path(f"M8,-8 l-12,6 l2,9 l12,-6 Z", RAG, 2.4) + line("M-3,3 l5,-3", INK, 1.6), turn)


def whisky(x, y, k=1.0, c="#7a4a1e", full=.5, turn=0):
    d = "M-7,0 V-20 C-7,-26 -3,-27 -3,-33 V-42 H3 V-33 C3,-27 7,-26 7,-20 V0 Z"
    return at(x, y, path(d, mix(c, "#cfe0d0", .45), 0, more='opacity=".55"') + clip(d, f'<rect x="-8" y="{-27 * full:.1f}" width="16" height="{27 * full + 1:.1f}" fill="{c}"/>') + path(d, "none", 2.8) + path(box(-6, -17, 12, 9, 0), RAG, 1.6) + line("M-3,-13 h6", INK, 1.6) + line("M-4,-19 v-4", "#fff", 1.6, 'opacity=".7"'), turn, k)


def skull(x, y, k=1.0, c=BONE, turn=0, jaw=True):
    return at(x, y, noir("M-13,2 C-17,-22 -8,-28 0,-28 C10,-28 18,-20 13,2 L8,4 V11 H-8 V4 Z", c, 3.6, 3) + path("M-10,-8 q5,-6 8,1 q-1,8 -6,6 q-4,-2 -2,-7 Z M3,-7 q4,-6 8,1 q0,7 -4,7 q-5,-1 -4,-8 Z M-1,3 l2,-5 l2,5 Z", INK) + line("M-5,5 v6 M-1,5 v6 M3,5 v6", INK, 1.6) + (path("M-8,13 H8 L6,20 H-6 Z", c, 2.8) if jaw else ""), turn, k)


def lampcage(x, y, k=1.0, c="#ffb45a"):
    """A bulb in a cage. 0, 0 is where it hangs."""
    return at(x, y, nbox(-9, 0, 18, 9, SOOT, 2, 3.6, 2) + path("M-8,9 C-13,22 -6,32 0,32 C6,32 13,22 8,9 Z", c, 3) + oval(-2, 18, 3.4, 6, "#fff2c8") + line("M-10,10 V26 Q0,40 10,26 V10 M-11,16 H11 M-10,25 H10 M-4,10 V34 M4,10 V34", INK, 2.4), 0, k)


def web(x, y, k=1.0, turn=0):
    return at(x, y, f'<g opacity=".45">{line("M0,0 L34,4 M0,0 L26,22 M0,0 L4,34 M14,2 Q13,10 10,9 Q6,13 2,14 M25,3 Q22,16 19,16 Q11,22 3,25", "#c9c9d4", 1.3)}</g>', turn, k)


def grime(x, y, w, h, seed=2, n=7, c=COAL, op=.4):
    """Dark water stains that run down a wall."""
    q = random.Random(seed)
    return f'<g opacity="{op}">' + "".join(path(f"M{(a := x + q.uniform(0, w)):.1f},{y} q{(b := q.uniform(3, 9)):.1f},{(l := h * q.uniform(.35, 1)) * .5:.1f} {b * .4:.1f},{l:.1f} q{-b * .9:.1f},{-l * .4:.1f} {-b * 1.3:.1f},{-l:.1f} Z", c) for _ in range(n)) + "</g>"


def tally(x, y, n, c="#d9c9a0", s=4, h=12, w=2):
    """Counted days: four lines and one across."""
    out = ""
    for g in range((n + 4) // 5):
        k = min(5, n - g * 5)
        gx = x + g * (s * 4 + 8)
        out += "".join(line(f"M{gx + i * s},{y} v{h}", c, w) for i in range(min(4, k)))
        if k == 5:
            out += line(f"M{gx - 3},{y + h * .8:.1f} L{gx + s * 3 + 3},{y + h * .2:.1f}", c, w)
    return out


def rat(x, y, k=1.0, c="#4a4048"):
    return at(x, y, line("M-12,-3 q-14,2 -18,-6", INK, 3.6) + line("M-12,-3 q-14,2 -18,-6", "#8a6068", 1.4) + noir("M-14,0 C-16,-12 2,-15 10,-9 L19,-3 Q16,1 10,0 Z", c, 3, 2) + oval(5, -10, 3.4, 3.4, c, 2) + oval(12, -6, 1.3, 1.3, "#ff5a3a"), 0, k)


def knife(x, y, turn=0, k=1.0):
    return at(x, y, path("M-4,0 L-5,-30 L0,-40 L5,-30 L4,0 Z", "#b9bfcc", 3) + line("M1,-32 V-3", "#6a7080", 2) + nbox(-7, -2, 14, 5, "#7a5a2e", 1, 3, 2) + nbox(-4, 3, 8, 14, "#3a2a28", 2, 3, 2), turn, k)


def pistol(x, y, turn=0, k=1.0, c="#4a4f5c"):
    return at(x, y, noir("M-6,-6 H30 V3 H8 L6,8 H0 L-2,20 H-12 L-8,4 Z", c, 3.4, 3) + line("M10,-3 H28", "#8f94a3", 1.8), turn, k)


PLANK, PLANK2, HULL, HULL2, OLD = "#6a4a32", "#4a3224", "#555a68", "#3a3e4a", "#8a6a34"


def pole(x, y0, y1, c, w=7):
    return line(f"M{x},{y0} V{y1}", INK, w + 7) + line(f"M{x},{y0} V{y1}", c, w) + line(f"M{x - w * .25:.1f},{y0} V{y1}", lt(c, .3), w * .25)


def board(x, y, w, h, c=PLANK, t=0, nails=True):
    return at(x, y, nbox(0, 0, w, h, c, 1, 4, 3, wr(f"M4,{h * .4:.0f} h{w * .5:.0f} M{w * .3:.0f},{h * .7:.0f} h{w * .5:.0f}", 1.6, op=.6)) + (bolts([(5, h / 2), (w - 5, h / 2)], 1.8, "#8f8a96") if nails else ""), t)


def planks(x, y, w, h, n, c=PLANK, seed=1):
    q = random.Random(seed)
    return "".join(board(x + i * w / n, y + q.uniform(-3, 3), w / n - 1, h + q.uniform(-2, 4), mix(c, INK, q.uniform(0, .25)), 0) for i in range(n))


def jar(x, y, c, what="", h=26, w=20):
    return at(x, y, path(box(-w / 2, -h, w, h, 4), mix(c, "#1a2420", .35), 3.6) + what + line(f"M{-w / 2 + 4},{-h + 6} v{h * .4:.0f}", "#cfe0d8", 2, 'opacity=".7"') + nbox(-w / 2 - 1, -h - 6, w + 2, 7, "#6a6f7c", 1, 3, 2))


def candle(x, y, h=20, on=True):
    return at(x, y, noir(f"M-5,0 V{-h} H5 V0 Z", "#c9b890", 3, 3) + line(f"M-4,{-h} q-2,6 0,{h * .5:.0f}", "#e8dcb8", 2.4) + line(f"M0,{-h} v-5", INK, 2.4) + (path(f"M0,{-h - 16} q6,7 0,13 q-6,-6 0,-13 Z", "#ffb43a", 2.2) if on else line(f"M0,{-h - 6} q4,-8 -1,-14", "#8a8590", 1.8, 'opacity=".6"')))


def meat(x, y, l=60, c="#7a2a2c", turn=0):
    return at(x, y, line("M0,-14 V2", INK, 5) + line("M0,-14 V2", "#a8adba", 2) + noir(f"M-7,0 C-22,{l * .3:.0f} -20,{l * .7:.0f} -6,{l} C6,{l + 6} 18,{l * .8:.0f} 16,{l * .5:.0f} C15,{l * .25:.0f} 10,{l * .1:.0f} 7,0 Z", c, 4, 5, line(f"M-10,{l * .4:.0f} q10,-6 18,4 M-10,{l * .6:.0f} q10,-6 18,4 M-8,{l * .8:.0f} q8,-5 14,3", "#c9a890", 3)) + oval(0, l * .16, 5, 4, BONE, 2.4) + line(f"M2,{l + 4} v8", BLOOD, 2.4), turn)


def gun(x, y, k=1.0, turn=0, c="#4a4f5c"):
    return at(x, y, noir("M-34,-5 H46 V2 H14 L12,8 H0 L-4,20 H-12 L-10,6 L-30,12 L-36,10 Z", c, 3.6, 3) + line("M-28,6 L-34,8", "#6a4a32", 5) + line("M14,-3 H44", "#9aa0b0", 1.8), turn, k)


def patch_(x, y, w, h, c, t=0):
    return at(x, y, path(box(0, 0, w, h, 1), c, 2.6) + "".join(line(f"M{i},-4 v7 M{i},{h - 3} v7", INK, 1.8) for i in range(4, w, 7)), t)


def standing(c, coat="#4a4a44", hat=True):
    """Somebody who stands still, about 150 high."""
    return noir("M-14,0 L-13,-60 H13 L14,0 H4 L0,-46 L-4,0 Z", mix(coat, INK, .3), 4, 5) + noir("M-26,-54 L-24,-104 C-20,-116 20,-116 24,-104 L26,-54 Q0,-46 -26,-54 Z", coat, 4.4, 6) + line("M-24,-100 C-32,-84 -30,-70 -14,-72 M24,-100 C32,-84 30,-70 14,-72", INK, 12) + line("M-24,-100 C-32,-84 -30,-70 -14,-72 M24,-100 C32,-84 30,-70 14,-72", mix(coat, INK, .15), 6) + noir("M-13,-118 C-15,-144 15,-144 13,-118 C12,-106 -12,-106 -13,-118 Z", c, 4.2, 4) + line("M-7,-124 h4 M4,-124 h4 M-4,-114 q4,-3 8,0", INK, 2.6) + (noir("M-18,-130 C-14,-152 14,-152 18,-130 L22,-127 H-22 Z", "#33292a", 4, 4) if hat else "")
