"""The dark things that all lands share: bones, bodies in suits, bags, crates of the Company, chains, crows, dead trees, flesh.

All people are clearly adults: small heads, broad shoulders, long legs. The step in art/grit.py adds the dirt and the ink.
"""
from la_land_bits import *
from la_land_spec import SPEC

BONE, BONE2, BONE3 = "#dccca4", "#8f7858", "#f6ecd0"
SUIT, SUIT2, SUIT3 = "#d08a4c", "#84503a", "#e8ac6c"
GREY, GREY2, GREY3 = "#98a0a8", "#545c66", "#c8d0d6"
SKIN, SKIN2 = "#b4a288", "#6e6250"
BLOOD, BLOOD2, BLOOD3 = "#a01420", "#5a0a14", "#d8323a"
MEAT, MEAT2, MEAT3 = "#b04a4e", "#642630", "#e08a80"
IRON, IRON2, IRON3 = "#8a8690", "#4a4854", "#c6c2cc"
RUST, RUST2, RUST3 = "#b4683c", "#663a26", "#e09658"
WOOD, WOOD2, WOOD3 = "#947056", "#573f33", "#b89876"
CLOTH, CLOTH2 = "#8c8474", "#4e483e"
STONE, STONE2, STONE3 = "#86828a", "#4a4650", "#b4b0b6"
GLASS_, HOT, HOT2, HOT3 = "#223038", "#ff5a1e", "#ff9a30", "#ffe08a"
BLACK = "#140d12"

_spec = {s[0]: (i, s) for i, s in enumerate(SPEC)}
_done = {}


def D(name, *layers, sway=0.0, wide=None):
    """Draw the thing with this name. All else about it stands in la_land_spec.py."""
    i, (_, land, sort, r, only, many, wide0, scale) = _spec[name]
    assert name not in _done, name
    _done[name] = True
    LIST.append(dict(order=i, name=name, land=land, sort=sort, r=r, layers=layers, only=only, many=many, sway=sway, wide=wide0 if wide is None else wide, scale=scale))


def finish():
    """All in their order, with the drawings of la_land_keep.py for what has no new one."""
    for n, (i, _) in _spec.items():
        if n not in _done:
            LIST.append(dict(OLD[n], order=i))
    LIST.sort(key=lambda p: p["order"])


# ------------------------------------------------------------------------------------------ simple things

def two(d, c, w, ink=4.4):
    """A line with ink around it."""
    return line(d, INK, w + ink) + line(d, c, w)


def bone(x1, y1, x2, y2, w=6, c=BONE):
    t = math.atan2(y2 - y1, x2 - x1)
    s, k = math.sin(t), math.cos(t)
    kn = [(x + s * w * .5 * q, y - k * w * .5 * q) for x, y in ((x1, y1), (x2, y2)) for q in (-1, 1)]
    return "".join(oval(f(x), f(y), f(w * .66 + 2.2), f(w * .66 + 2.2), INK) for x, y in kn) + two(f"M{f(x1)},{f(y1)} L{f(x2)},{f(y2)}", c, w) + "".join(oval(f(x), f(y), f(w * .66), f(w * .66), c) for x, y in kn)


def skull(x, y, s=1.0, turn=0, c=BONE, c2=BONE2, jaw=True):
    """A skull of an adult, seen from the side a little. It is 34 wide. The point is the middle of its lower edge."""
    b = ""
    if jaw:
        b += cel("M-9,-6 L12,-8 L10,1 L4,4 L-6,2 Z", c, c2, 3.6, -2, -2) + line("M-4,-5 V-1 M1,-5 V0 M6,-6 V-1", INK, 1.7)
    b += cel("M-16,-22 C-18,-38 -8,-46 2,-46 C14,-46 20,-36 17,-23 L14,-17 L12,-8 L-8,-7 L-10,-16 Z", c, c2, 4, -3, -2)
    b += path("M-10,-28 L-1,-30 L0,-21 L-7,-19 Z M5,-30 L14,-28 L13,-20 L6,-21 Z M1.4,-19 L4.4,-19 L6,-13 L0,-13 Z", INK) + line("M-5,-12 V-7 M0,-12 V-7 M5,-12 V-7 M9,-13 V-8", INK, 1.8) + line("M-4,-45 L0,-38 L-5,-34", INK, 1.8)
    return at(x, y, b, turn, s)


def pile(seed, n, w, h, s=.8):
    """A heap of skulls and bones."""
    r = random.Random(seed)
    out = path(f"M{f(-w * .56)},6 C{f(-w * .4)},{f(-h * .7)} {f(-w * .15)},{f(-h * .95)} 0,{f(-h * .9)} C{f(w * .2)},{f(-h * .95)} {f(w * .4)},{f(-h * .6)} {f(w * .56)},6 Z", "#3a2c28", 5)
    spots_ = []
    for _ in range(n):
        v = r.random() ** .7
        spots_.append((r.uniform(-1, 1) * w * .5 * (1 - v * .8), -v * h * .82 + 4))
    for x, y in sorted(spots_, key=lambda p: p[1]):
        out += bone(x - 14 * s, y - 2, x + r.uniform(8, 18) * s, y + r.uniform(-14, 6) * s, 4.6 * s) if r.random() < .34 else skull(x, y + 8, s * r.uniform(.8, 1.08), r.uniform(-34, 34))
    return out


def ribs(x, y, s=1.0, n=5, turn=0, c=BONE, c2=BONE2):
    """A chest without flesh. The point is the lower end of its spine, and it is 70 high."""
    out = two("M0,2 C-4,-20 -3,-50 2,-70", c2, 6)
    for i in range(n):
        yy = -66 + i * 11
        w = 20 + 5 * math.sin((i + 1) / n * 2.6)
        for d in (-1, 1):
            out += two(f"M{d * 2},{yy} C{f(d * w * .8)},{yy - 8} {f(d * w * 1.25)},{yy + 6} {f(d * w)},{yy + 16} C{f(d * w * .85)},{yy + 22} {f(d * w * .5)},{yy + 20} {f(d * w * .4)},{yy + 16}", c, 3.8)
    return at(x, y, out, turn, s)


def helmet(x, y, s=1.0, turn=0, inside="skull", c=GREY3, c2=GREY):
    """The helmet of a hauler, 38 wide. The point is its middle."""
    shell = cel("M-18,12 C-23,-4 -16,-20 0,-20 C16,-20 23,-4 18,12 C10,18 -10,18 -18,12 Z", c, c2, 4.4, -3, -3)
    glass = "M-12,8 C-15,-4 -10,-14 3,-14 C15,-14 19,-3 16,8 C10,13 -6,13 -12,8 Z"
    shell += path(glass, GLASS_, 3.4)
    if inside == "skull":
        shell += clip(glass, skull(3, 17, .66, 0, "#d8cca8", "#8f7a5c"))
    if inside == "face":
        shell += clip(glass, oval(4, 0, 9, 11, "#a89880") + oval(0, -2, 2.6, 2.2, INK) + oval(8, -2, 2.6, 2.2, INK) + line("M0,6 q4,-3 9,0", INK, 2.2) + line("M-4,-8 h16", "#5a5048", 3))
    shell += line("M-9,-6 L-1,0 L-6,8 M-1,0 L9,-9 M-1,0 L12,6", "#d8e4e8", 1.5) + line("M-14,-12 C-10,-17 -4,-18 0,-18", "#fff", 2.4, 'opacity=".5"')
    return at(x, y, shell, turn, s)


def drips(x, y, n, w, h, c=BLOOD, seed=1):
    """Blood that ran down a wall."""
    r = random.Random(seed)
    out = ""
    for i in range(n):
        xx, k = x + (i + .5) * w / n - w / 2 + r.uniform(-2, 2), h * r.uniform(.35, 1)
        out += line(f"M{f(xx)},{f(y)} V{f(y + k)}", c, r.uniform(3, 6)) + oval(f(xx), f(y + k), 3.2, 4, c)
    return out + line(f"M{f(x - w / 2)},{f(y)} H{f(x + w / 2)}", c, 6)


def pool(x, y, rx, ry, c=BLOOD, c2=BLOOD2, seed=1):
    r = random.Random(seed)
    pts = [(x + math.cos(a / 11 * math.tau) * rx * r.uniform(.72, 1.1), y + math.sin(a / 11 * math.tau) * ry * r.uniform(.72, 1.1)) for a in range(11)]
    out = path(sm(pts), c2, 0) + path(sm([(x + (a - x) * .8 - rx * .04, y + (b - y) * .74 - ry * .06) for a, b in pts]), c)
    for _ in range(4):
        a, k = r.uniform(0, 6.3), r.uniform(1.15, 1.4)
        out += oval(f(x + math.cos(a) * rx * k), f(y + math.sin(a) * ry * k), f(rx * .07 + 1), f(ry * .09 + 1), c2)
    return out + line(f"M{f(x - rx * .4)},{f(y - ry * .4)} q{f(rx * .2)},{f(-ry * .2)} {f(rx * .5)},{f(-ry * .1)}", BLOOD3 if c == BLOOD else c, max(1.6, ry * .12), 'opacity=".6"')


def chain(x1, y1, x2, y2, sag=0.0, w=5.0, c=IRON3):
    d = f"M{f(x1)},{f(y1)} Q{f((x1 + x2) / 2)},{f((y1 + y2) / 2 + sag)} {f(x2)},{f(y2)}"
    return line(d, INK, w + 4.4) + f'<path d="{d}" fill="none" stroke="{IRON}" stroke-width="{w * .5:.1f}"/><path d="{d}" fill="none" stroke="{c}" stroke-width="{w}" stroke-dasharray="{w * .9:.1f} {w * 1.1:.1f}" stroke-linecap="round"/>'


def rope(x1, y1, x2, y2, c="#a08a60", w=4):
    return two(f"M{f(x1)},{f(y1)} L{f(x2)},{f(y2)}", c, w, 3.6)


def hook(x, y, s=1.0, c=IRON3):
    """A meat hook. The point is where it hangs."""
    return at(x, y, two("M0,0 V12 C0,18 14,18 13,29 C12,40 -8,42 -11,29 L-13,22", c, 5.4), 0, s)


def limb(pts, w0, w1, c, c2):
    d = tube(pts, w0, w1)
    return cel(d, c, c2, 4.2, -2, -2)


def corpse(c=SUIT, c2=SUIT2, head="skull", sign="", arms=True, blood=True):
    """A body in a suit that hangs by its neck or a chain. The point (0, 0) is its neck, and it is 116 long."""
    o = limb([(-9, 52), (-12, 76), (-10, 104)], 19, 11, c, c2) + limb([(9, 52), (12, 78), (15, 100)], 19, 11, c, c2)
    o += path("M-17,100 h15 v13 h-20 Z M9,97 h14 l5,12 h-19 Z", "#4a4440", 4)
    if arms:
        o += limb([(-19, 12), (-26, 34), (-24, 60)], 14, 8, c, c2) + limb([(20, 12), (27, 36), (28, 58)], 14, 8, c, c2) + oval(-24, 65, 5, 7, SKIN2, 3.4) + oval(28, 63, 5, 7, SKIN2, 3.4)
    o += cel("M-23,6 C-14,-2 14,-2 23,6 L20,30 L18,58 C8,63 -8,63 -18,58 L-20,30 Z", c, c2, 4.6, -5, -2, inside=line("M-20,40 H20 M0,2 V40", c2, 3.4) + path("M-13,14 h12 v10 h-12 Z", c2))
    if blood:
        o += path("M2,18 L16,14 L14,26 L18,34 L8,32 L4,40 L0,28 Z", BLOOD2) + drips(8, 32, 3, 13, 24, BLOOD, 3)
    if head == "bag":
        o = cel("M-14,-22 C-12,-34 12,-34 14,-20 C17,-6 12,4 0,5 C-12,4 -16,-8 -14,-22 Z", CLOTH, CLOTH2, 4.2, -3, -2, inside=line("M-8,-16 l6,8 M2,-14 l6,8 M-10,-2 h20", CLOTH2, 2.6)) + o + two("M-11,3 H12", "#a08a60", 4)
        o = o
    elif head == "none":
        o += path("M-8,0 L-5,-7 L0,-3 L5,-8 L9,0 Z", BLOOD, 3.6) + oval(0, -1, 3, 2, BONE)
    else:
        o = helmet(4, -12, .82, 14, head) + o
    if sign:
        o += line("M-12,4 L-18,22 M12,4 L18,22", "#a08a60", 2.4) + cel(box(-24, 20, 48, 19, 2), WOOD3, WOOD, 4, -2, -2) + stencil(sign, 0, 36, 12, INK, 2.6)
    return o


def hanged(x, y, s=1.0, **k):
    return at(x, y, corpse(**k), 0, s)


def lying(x, y, s=1.0, turn=0, c=SUIT, c2=SUIT2, head="skull", blood=True, flip=1):
    """A body on the ground, 130 long. Its head is at the right."""
    o = pool(16, 6, 58, 13, seed=5) if blood else ""
    o += limb([(-14, -8), (-40, -6), (-62, 0)], 17, 11, c, c2) + limb([(-14, -14), (-38, -22), (-56, -8)], 17, 10, c, c2) + path("M-60,-8 l-12,-4 l-2,15 l12,3 Z M-54,-14 l-10,-7 l-6,12 l10,7 Z", "#4a4440", 4)
    o += limb([(34, -12), (52, 2), (74, 6)], 13, 7, c, c2) + oval(78, 6, 6, 4.4, SKIN, 3.4)
    o += cel("M-20,-20 C-4,-32 26,-34 40,-24 L42,-2 C26,6 -4,6 -20,-2 Z", c, c2, 4.6, -3, -5, inside=line("M-6,-30 V6 M14,-32 L16,4", c2, 3.4))
    if blood:
        o += path("M4,-22 L18,-26 L24,-16 L16,-10 L8,-12 Z", BLOOD2) + line("M10,-12 V2 M18,-12 V4", BLOOD, 4)
    o += (helmet(56, -15, .82, 66, head) if head != "none" else path("M40,-22 L49,-18 L45,-13 L50,-8 L41,-4 Z", BLOOD, 3.6))
    return at(x, y, o, turn, s * flip, s)


def sitting(x, y, s=1.0, c=SUIT, c2=SUIT2, head="skull", flip=1):
    """A body that sits with its back against something. It is 76 high, and its feet are at the right."""
    o = pool(16, 4, 40, 9, seed=8)
    o += limb([(-16, -50), (-28, -30), (-24, -8)], 13, 8, c, c2) + oval(-23, -4, 5.4, 4.4, SKIN, 3.4)
    o += cel("M-22,-54 C-12,-62 8,-60 14,-50 L16,-8 C6,0 -14,0 -20,-6 Z", c, c2, 4.6, -4, -3, inside=line("M-20,-24 H16 M-2,-58 V-24", c2, 3.4))
    o += limb([(4, -10), (32, -14), (54, 0)], 18, 11, c, c2) + limb([(0, -6), (30, -2), (56, 4)], 17, 11, c, c2) + path("M52,-10 h11 v13 h-12 Z M56,-3 h13 v12 h-14 Z", "#4a4440", 4)
    o += path("M-6,-44 L8,-46 L6,-32 L-4,-34 Z", BLOOD2) + drips(1, -34, 3, 12, 22, BLOOD, 4) + limb([(12, -48), (22, -30), (12, -14)], 12, 8, c, c2) + oval(9, -11, 5.4, 4.6, SKIN, 3.4)
    o += helmet(-2, -70, .84, 16, head) if head != "none" else path("M-12,-56 L-8,-64 L-2,-58 L4,-65 L8,-55 Z", BLOOD, 3.6)
    return at(x, y, o, 0, s * flip, s)


def bag(x, y, s=1.0, turn=0, c="#747c72", c2="#3e443e", open_=False):
    """A body bag on the ground, 120 long. The shape of the dead shows through it."""
    d = "M-60,2 C-64,-10 -54,-16 -44,-17 C-30,-22 -16,-19 -4,-24 C10,-30 24,-28 32,-22 C40,-30 56,-28 60,-16 C64,-4 58,6 46,7 L-46,8 C-54,8 -58,7 -60,2 Z"
    o = cel(d, c, c2, 4.8, -3, -6, "#8a9088", inside=line("M-54,-6 C-20,-12 20,-14 56,-10", BLACK, 3) + "".join(line(f"M{i * 10 - 50},{-9 + abs(i - 5) * .5} v5", IRON3, 1.8) for i in range(11)) + line("M-30,-20 V8 M20,-28 V8", c2, 5))
    o += path("M-58,2 l-12,3 l2,9 l11,-4 Z", "#d8cca8", 3) + line("M-66,8 h5", INK, 1.6)
    if open_:
        o += path("M22,-22 C34,-30 52,-28 56,-14 C48,-4 30,-6 22,-22 Z", BLACK, 4) + skull(42, -6, .62, 78, SKIN, SKIN2, False)
    return at(x, y, o, turn, s)


def bag_up(s=1.0, c="#747c72", c2="#3e443e", blood=True):
    """A bag that hangs from a hook. The point is the hook, and it is 120 long."""
    o = hook(0, 0, .8) + cel("M-6,30 C-20,34 -21,48 -19,60 C-24,82 -20,104 -12,116 C-4,122 8,122 14,116 C22,102 24,80 19,60 C21,46 20,34 6,30 Z", c, c2, 4.8, -5, -3, "#8a9088", inside=line("M1,34 C-2,60 2,90 0,118", BLACK, 3) + "".join(line(f"M-3,{42 + i * 11} h6", IRON3, 1.8) for i in range(7)) + line("M-22,56 H22 M-22,88 H22", c2, 5))
    if blood:
        o += path("M-10,110 C-2,104 8,106 13,112 C8,122 -4,122 -10,110 Z", BLOOD2) + drips(2, 116, 3, 14, 20, BLOOD, 6)
    return at(0, 0, o, 0, s)


def logo(x, y, s=1.0, c="#d8a04a"):
    """The mark of the Company: a flame in a ring with teeth."""
    o = "".join(line(f"M{f(math.cos(k * .785) * 12)},{f(math.sin(k * .785) * 12)} L{f(math.cos(k * .785) * 16)},{f(math.sin(k * .785) * 16)}", c, 5) for k in range(8))
    o += f'<circle r="11" fill="none" stroke="{c}" stroke-width="3.4"/>' + path("M-5,5 C-8,-2 -2,-3 0,-9 C5,-4 8,0 5,5 C3,8 -3,8 -5,5 Z", c)
    return at(x, y, o, 0, s)


STROKES = {"A": "0,10 5,0 10,10|2,6 8,6", "B": "0,0 0,10 7,10 9,7.5 6,5 0,5|0,0 6,0 8,2.5 6,5", "C": "10,1 3,0 0,3 0,7 3,10 10,9", "D": "0,0 0,10 6,10 10,6 10,4 6,0 0,0", "E": "9,0 0,0 0,10 9,10|0,5 7,5", "F": "9,0 0,0 0,10|0,5 7,5", "G": "10,1 3,0 0,3 0,7 3,10 10,9 10,5 6,5", "H": "0,0 0,10|10,0 10,10|0,5 10,5", "I": "5,0 5,10", "K": "0,0 0,10|10,0 0,6 10,10", "L": "0,0 0,10 9,10", "M": "0,10 0,0 5,6 10,0 10,10", "N": "0,10 0,0 10,10 10,0", "O": "3,0 7,0 10,3 10,7 7,10 3,10 0,7 0,3 3,0", "P": "0,10 0,0 8,0 10,3 8,5 0,5", "R": "0,10 0,0 8,0 10,3 8,5 0,5|5,5 10,10", "S": "10,1 2,0 0,3 10,6 8,10 0,9", "T": "0,0 10,0|5,0 5,10", "U": "0,0 0,8 3,10 7,10 10,8 10,0", "V": "0,0 5,10 10,0", "W": "0,0 2,10 5,4 8,10 10,0", "X": "0,0 10,10|10,0 0,10", "Y": "0,0 5,5 10,0|5,5 5,10", "0": "3,0 7,0 10,3 10,7 7,10 3,10 0,7 0,3 3,0", "1": "2,2 5,0 5,10", "2": "0,2 4,0 9,2 8,5 0,10 10,10", "4": "7,10 7,0 0,7 10,7", "6": "8,0 2,3 0,7 4,10 9,8 8,5 1,6", "7": "0,0 10,0 4,10", "8": "5,5 1,3 3,0 7,0 9,3 5,5 0,7 3,10 7,10 10,7 5,5", "3": "0,0 9,0 5,4 9,6 8,10 0,10", "5": "9,0 1,0 0,5 7,4 9,7 7,10 0,10", "9": "2,10 8,7 10,3 6,0 1,2 2,5 9,4", "J": "9,0 9,8 6,10 2,10 0,8", "Q": "3,0 7,0 10,3 10,7 7,10 3,10 0,7 0,3 3,0|6,6 10,10", "Z": "0,0 10,0 0,10 10,10", " ": ""}


def stencil(text, x, y, h, c="#e0d4b0", w=3.0):
    """Painted letters, made of strokes. (x, y) is the middle of their lower edge."""
    k, step = h / 10 * .72, h * .72 + w * 1.7
    x0, out = x - (len(text) * step - w * 1.7) / 2, ""
    for i, ch in enumerate(text):
        for part_ in STROKES[ch].split("|"):
            if part_:
                pts = [p.split(",") for p in part_.split(" ")]
                out += line("M" + " L".join(f"{f(x0 + i * step + float(a) * k)},{f(y - h + float(b) * h / 10)}" for a, b in pts), c, w)
    return f'<g class="text">{out}</g>'


def claws(x, y, s=1.0, turn=0, c="#d8d4cc"):
    """Scratches that somebody made from the inside: the metal bends out along them."""
    return at(x, y, "".join(line(f"M{i * 7},{abs(i - 1.5) * 3} C{i * 7 - 3},{12} {i * 7 + 3},{22} {i * 7 - 2},{34 - abs(i - 1.5) * 3}", INK, 4.6) + line(f"M{i * 7 - 1.4},{abs(i - 1.5) * 3 + 2} C{i * 7 - 4},{12} {i * 7 + 1},{22} {i * 7 - 3},{31 - abs(i - 1.5) * 3}", c, 1.5) for i in range(4)), turn, s)


def crate(x, y, w, h, c=IRON, c2=IRON2, c3=IRON3, scratched=True, leak=True, mark=True, seed=1):
    """A sealed crate of the Company."""
    d = box(x - w / 2, y - h, w, h, 4)
    o = cel(d, c, c2, 5.4, -6, -5, c3, inside=line(f"M{f(x - w / 2)},{f(y - h * .16)} h{w} M{f(x - w / 2)},{f(y - h * .84)} h{w} M{f(x - w * .36)},{f(y - h)} v{h} M{f(x + w * .36)},{f(y - h)} v{h}", c2, 4))
    o += bolts([(x - w * .43, y - h * .92), (x + w * .43, y - h * .92), (x - w * .43, y - h * .08), (x + w * .43, y - h * .08)], 2, c3)
    if mark:
        o += logo(x - w * .12, y - h * .56, h / 78)
    if scratched:
        o += claws(x + w * .1, y - h * .74, h / 74, -10)
    if leak:
        o += drips(x + w * .1, y - h * .14, 4, w * .4, h * .16 + 5, BLOOD, seed) + pool(x + w * .12, y + 4, w * .36, 6, seed=seed)
    return o


def crow(x, y, s=1.0, flip=1, turn=0, eat=False):
    """A crow that waits. The point is its feet, and it is 40 long."""
    o = line("M-2,-8 L-3,0 M4,-8 L5,0", INK, 3)
    o += path("M-24,-6 L-34,-1 L-20,-2 Z", "#2c2a34", 3)
    o += cel("M-24,-8 C-20,-22 -4,-28 8,-22 C10,-34 26,-36 28,-25 L39,-21 L28,-19 C26,-10 10,-3 -4,-4 C-14,-4 -20,-4 -24,-8 Z", "#34323e", "#17151d", 3.6, -2, -3, "#6e7488")
    o += path("M26,-26 L41,-21 L27,-18 Z", "#6a665c", 2.4) + oval(20, -26, 2.6, 2.6, "#ff4a30") + oval(20.4, -26, 1, 1, INK) + line("M-16,-12 C-8,-16 0,-16 6,-12", "#6e7488", 2)
    if eat:
        o += path("M38,-21 l8,3 l-2,9 l-6,-6 Z", BLOOD, 2)
    return at(x, y, o, turn, s * flip, s)


def branch(seed, h, w, lean=0.0, depth=3, spread=.6, c=WOOD, c2=WOOD2, ink=4.6):
    """A dead tree. It returns its drawing and the ends of its branches."""
    r = random.Random(seed)
    ends, parts = [], []

    def grow(x, y, a, n, ww, left):
        pts = [(x, y)]
        for i in range(4):
            a += r.uniform(-.26, .26)
            x, y = x + math.sin(a) * n / 4, y - math.cos(a) * n / 4
            pts.append((x, y))
        parts.append((ww, pts))
        if left == 0:
            ends.append((x, y))
            return
        for k in range(r.choice((2, 2, 3))):
            i = r.choice((2, 3, 4)) if k else 4
            b = a + (spread if k % 2 else -spread) * r.uniform(.7, 1.4)
            grow(*pts[i], b, n * r.uniform(.5, .72), ww * .56, left - 1)
    grow(0, 4, lean, h * .5, w, depth)
    out = "".join(line("M" + " L".join(f"{f(a)},{f(b)}" for a, b in pts), INK, ww + ink) for ww, pts in parts[1:])
    out += "".join(line("M" + " L".join(f"{f(a)},{f(b)}" for a, b in pts), c2, ww) for ww, pts in parts[1:])
    ww, pts = parts[0]
    root = tube(pts, w * 1.25, w * .62)
    out += path(f"M{f(-w * .5)},0 L{f(-w * 1.3)},7 L{f(-w * .2)},9 L{f(w * .4)},12 L{f(w * 1.4)},6 L{f(w * .5)},0 Z", c2, ink) + cel(root, c, c2, ink, -w * .2, 0)
    for i in range(3):
        a, b = pts[i], pts[i + 1]
        out += line(f"M{f(a[0] - w * .14)},{f(a[1] - 5)} L{f(b[0] - w * .1)},{f(b[1] + 5)}", c2, 2.6)
    return out, ends


def fangs(x1, y1, x2, y2, n, h, c=BONE3, side=1, seed=1, ink=2.8):
    """A row of uneven teeth from one point to another."""
    r = random.Random(seed)
    dx, dy = (x2 - x1) / n, (y2 - y1) / n
    m = max(.1, math.hypot(dx, dy))
    nx, ny = -dy / m * side, dx / m * side
    out = ""
    for i in range(n):
        k = h * r.uniform(.55, 1.15)
        a, b = (x1 + dx * (i + .06), y1 + dy * (i + .06)), (x1 + dx * (i + .94), y1 + dy * (i + .94))
        t = (x1 + dx * (i + r.uniform(.3, .7)) + nx * k, y1 + dy * (i + r.uniform(.3, .7)) + ny * k)
        out += path(poly([a, t, b]), c, ink)
    return out


def plank(x1, y1, x2, y2, w=13, c=WOOD, c2=WOOD2):
    t = math.atan2(y2 - y1, x2 - x1)
    s, k = math.sin(t) * w / 2, math.cos(t) * w / 2
    d = poly([(x1 + s, y1 - k), (x2 + s, y2 - k), (x2 + k * .4, y2 + s * .4), (x2 - s, y2 + k), (x1 - s, y1 + k), (x1 + k * .4, y1 + s * .4)])
    return cel(d, c, c2, 4.2, -2, -2) + line(f"M{f(x1 * .8 + x2 * .2)},{f(y1 * .8 + y2 * .2)} L{f(x1 * .3 + x2 * .7)},{f(y1 * .3 + y2 * .7)}", c2, 1.8) + bolts([(x1 * .92 + x2 * .08, y1 * .92 + y2 * .08), (x1 * .08 + x2 * .92, y1 * .08 + y2 * .92)], 1.4, IRON3)


def stake(x, y, h, w=10, turn=0, c=WOOD, c2=WOOD2):
    return at(x, y, cel(f"M{-w / 2},4 L{-w / 2},{-h + w} L0,{-h - w * .4} L{w / 2},{-h + w} L{w / 2},4 Z", c, c2, 4.2, -2, 0), turn)


def wire(x1, y1, x2, y2, sag=0.0, n=7):
    out = line(f"M{f(x1)},{f(y1)} Q{f((x1 + x2) / 2)},{f((y1 + y2) / 2 + sag)} {f(x2)},{f(y2)}", INK, 4) + line(f"M{f(x1)},{f(y1)} Q{f((x1 + x2) / 2)},{f((y1 + y2) / 2 + sag)} {f(x2)},{f(y2)}", IRON3, 1.7)
    for i in range(1, n):
        t = i / n
        x, y = (1 - t) ** 2 * x1 + 2 * t * (1 - t) * (x1 + x2) / 2 + t * t * x2, (1 - t) ** 2 * y1 + 2 * t * (1 - t) * ((y1 + y2) / 2 + sag) + t * t * y2
        out += line(f"M{f(x - 4)},{f(y - 4)} l8,8 M{f(x + 4)},{f(y - 4)} l-8,8", INK, 2.4)
    return out


def tatter(x, y, w, h, seed=1, c=T0, c2=T1, more=""):
    """A torn piece of cloth that hangs from a point at its left top."""
    r = random.Random(seed)
    pts = [(0, 0), (w * .5, r.uniform(-3, 5)), (w, 2)]
    n = 6
    for i in range(n + 1):
        pts.append((w * (1 - i / n) + r.uniform(-3, 3), h * (r.uniform(.5, .74) if i % 2 else r.uniform(.84, 1.06))))
    return at(x, y, cel(poly(pts), c, c2, 4.2, -4, -3, inside=line(f"M{f(w * .3)},4 L{f(w * .26)},{f(h * .7)} M{f(w * .66)},4 L{f(w * .7)},{f(h * .6)}", c2, 2.6) + path(f"M{f(w * .42)},{f(h * .3)} l7,3 l-2,9 l-8,-3 Z", INK) + more))


def candle(x, y, h, w=9, c="#d8ccb0", c2="#8f7f64"):
    return cel(f"M{x - w / 2},{y} V{y - h} Q{x},{y - h - 4} {x + w / 2},{y - h} V{y} Z", c, c2, 3.4, -2, 0) + line(f"M{x - w / 2 + 1},{y - h + 2} v{h * .4}", c, 3) + line(f"M{x},{y - h} v-4", INK, 2)


def candles(pts, w=9):
    """Only the flames, for a layer of their own."""
    return "".join(flame(x, y - h - 2, w * 1.1, w * 2.2) for x, y, h in pts)


def mound(w, h, c="#6a5a48", c2="#3a3028", seed=1):
    r = random.Random(seed)
    pts = [(-w / 2, 6)] + [(-w / 2 + w * i / 7, -h * math.sin(i / 7 * math.pi) * r.uniform(.8, 1.08)) for i in range(1, 7)] + [(w / 2, 6), (w * .2, 12), (-w * .22, 12)]
    return cel(sm(pts), c, c2, 5, -5, -6) + spots(seed, 7, 0, -h * .3, w * .34, h * .3, 1.6, 4, c2)


def slab(x, y, w, h, turn=0, text="", c=STONE, c2=STONE2, c3=STONE3):
    """A grave plate of stone or steel with a broken corner. No signs of faith: only numbers and debts."""
    d = f"M{-w / 2},4 L{-w / 2 + 1},{-h + 6} L{-w / 2 + 8},{-h} L{w * .2},{-h - 2} L{w * .28},{-h + 7} L{w / 2 - 1},{-h + 9} L{w / 2},4 Z"
    o = cel(d, c, c2, 4.6, -4, -4, c3, inside=line(f"M{w * .28},{-h + 7} L{w * .1},{-h * .6} L{w * .2},{-h * .3}", c2, 2.6))
    if text:
        o += stencil(text, -1, -h * .42, min(12, h * .26), INK, 2.2)
    return at(x, y, o, turn)


def hand_up(x, y, s=1.0, turn=0, c=SKIN, c2=SKIN2, sleeve=SUIT2):
    """An arm that comes out of the ground."""
    o = path("M-8,6 L-6,-20 H8 L9,6 Z", sleeve, 4) + cel("M-6,-18 L-9,-34 C-16,-38 -20,-44 -17,-47 C-13,-48 -9,-43 -7,-42 L-11,-58 C-10,-62 -6,-62 -5,-58 L-2,-46 L0,-63 C2,-66 6,-65 6,-61 L6,-46 L12,-57 C15,-59 18,-57 17,-53 L11,-38 L8,-18 Z", c, c2, 3.8, -2, -2)
    return at(x, y, o, turn, s)


def flesh(d, inside="", c=MEAT, c2=MEAT2, w=5.4, dx=-9, dy=-8):
    return cel(d, c, c2, w, dx, dy, MEAT3, inside)


def veins(seed, n, x, y, r_, c, w=3.0, long=5, step=9):
    r = random.Random(seed)
    out = ""
    for _ in range(n):
        t, k = r.uniform(0, 6.3), r.uniform(0, 1)
        px, py = x + math.cos(t) * r_ * k, y + math.sin(t) * r_ * k
        d = f"M{f(px)},{f(py)}"
        for _ in range(long):
            t += r.uniform(-.8, .8)
            px, py = px + math.cos(t) * step, py + math.sin(t) * step
            d += f" L{f(px)},{f(py)}"
        out += line(d, c, w * r.uniform(.6, 1.1))
    return out


def eye(x, y, r, c="#e8e0b0", slit=True):
    return oval(x, y, r, r * .86, c, 3.6) + (path(f"M{f(x)},{f(y - r * .7)} q{f(r * .22)},{f(r * .7)} 0,{f(r * 1.4)} q{f(-r * .22)},{f(-r * .7)} 0,{f(-r * 1.4)} Z", INK) if slit else oval(x, y, r * .2, r * .2, INK)) + line(f"M{f(x - r * .7)},{f(y - r * .1)} l{f(r * .3)},{f(r * .2)} M{f(x + r * .7)},{f(y + r * .1)} l{f(-r * .3)},{f(r * .14)}", BLOOD, 1.4)


def cage(w, h, inside="", c=IRON, broken=False):
    """An iron cage that hangs from the point (0, 0)."""
    a = w / 2
    back = path(f"M{-a},{h} V34 C{-a},16 {-a * .4:.1f},12 0,12 C{a * .4:.1f},12 {a},16 {a},34 V{h} Z", BLACK, 0, more='opacity=".55"')
    bars = "".join(two(f"M{f(-a + a * 2 * i / 5)},{f(h)} V{f(34 - 6 * math.sin(i / 5 * math.pi))}", c, 3.4) for i in range(6) if not (broken and i in (3, 4)))
    dome = two(f"M{-a},34 C{-a},16 {f(-a * .4)},12 0,12 C{f(a * .4)},12 {a},16 {a},34", c, 4.4) + two(f"M0,12 C-3,18 {f(-a * .36)},22 {f(-a * .4)},32 M0,12 C3,18 {f(a * .36)},22 {f(a * .4)},32", c, 3)
    rings = "".join(two(f"M{-a - 2},{f(yy)} H{a + 2}", IRON3 if yy == h else c, 5) for yy in (34, h * .62, h))
    return chain(0, 0, 0, 12, 0, 5) + back + inside + bars + dome + rings


def pod(x, y, s=1.0, turn=0, c=GREY, c2=GREY2, c3=GREY3):
    """A drop pod: a bell of steel, 96 wide and 120 high, with an open door."""
    o = cel("M-46,4 L-40,-60 C-36,-100 -16,-118 0,-118 C16,-118 36,-100 40,-60 L46,4 C20,12 -20,12 -46,4 Z", c, c2, 6, -8, -5, c3, inside=line("M-44,-16 H44 M-40,-62 H40 M-22,-106 L-26,-62 M22,-106 L26,-62", c2, 4)) + path("M-46,4 L-44,-14 H44 L46,4 C20,12 -20,12 -46,4 Z", BLACK, 4, more='opacity=".7"')
    o += path("M-20,2 V-46 C-20,-56 20,-56 20,-46 V4 Z", BLACK, 5) + bolts([(-32, -24), (32, -24), (-31, -52), (31, -52)], 2.2, c3) + path("M-10,-78 H12 L14,-70 H-12 Z", GLASS_, 4) + line("M-8,-76 L2,-71 M4,-77 L10,-71", "#9ab0b8", 2)
    return at(x, y, o, turn, s)


def splinter(seed, x, y, n, long, c=IRON, c2=IRON2):
    """Bent pieces of steel that stand out of the ground."""
    r = random.Random(seed)
    out = ""
    for i in range(n):
        a = (i / max(1, n - 1) - .5) * 1.9 + r.uniform(-.2, .2)
        k, w = long * r.uniform(.5, 1), r.uniform(8, 16)
        tx, ty = x + math.sin(a) * k, y - math.cos(a) * k
        out += cel(poly([(x - w * .6 + a * 14, y + 3), (tx - 2, ty), (tx + w * .4, ty + w * .6), (x + w * .6 + a * 14, y + 4)]), c if i % 2 else c2, c2, 4.2, -2, -2)
    return out


def bullet(pts, s=1.0):
    return "".join(oval(x, y, f(3.4 * s), f(3 * s), INK) + line(f"M{x - 5},{y - 3} l2,1 M{x + 4},{y + 4} l2,2", IRON3, 1.2) for x, y in pts)
