"""Small painted things that lie on the ground: six for each land. They are drawn into the ground, and never move."""
from kit import Page
from la_land_dark import *

A = 2.8


def tuft(n=5, h=20, spread=62, seed=1):
    """Dead grass."""
    r = random.Random(seed)
    return "".join(path(leaf((i - (n - 1) / 2) * 3, 0, h * r.uniform(.7, 1.1), 2.6, (i - (n - 1) / 2) / max(1, (n - 1) / 2) * spread * .6), T0 if i % 2 else T1, A) for i in range(n))


def stones(seed):
    return at(-9, 0, boulder(seed, 22, 13, ink=A, cracks=False)) + at(9, 3, boulder(seed + 1, 16, 10, ink=A, cracks=False)) + oval(1, 8, 3.4, 2.4, T1, 2.6)


def shards(seed, n=4, w=9, h=26):
    r = random.Random(seed)
    return "".join(crystal((i - (n - 1) / 2) * w * .9, r.uniform(-2, 4), w * r.uniform(.8, 1.1), h * r.uniform(.5, 1.1), (i - (n - 1) / 2) * 17, ink=A) for i in range(n))


def drops(seed, n=7, r_=17, c=BLOOD2, big=5):
    """Drops of something that somebody lost."""
    r = random.Random(seed)
    return "".join(oval(f(r.uniform(-r_, r_)), f(r.uniform(-r_, r_) * .6), f(s), f(s * .66), c) for s in [big * r.uniform(.25, 1) for _ in range(n)])


def shells(seed, n=6):
    """Empty shells of a gun."""
    r = random.Random(seed)
    return "".join(at(f(r.uniform(-16, 16)), f(r.uniform(-9, 9)), path("M-6,-2 H5 V2.4 H-6 Z", "#a8843c", 2.2) + line("M-5,-2 V2", "#5e4420", 1.6), r.uniform(0, 180)) for _ in range(n))


SKULL = skull(0, 12, .66, -12)
BONES = bone(-15, 5, 8, -5, 4) + bone(-4, 9, 15, 5, 3.6)
JAW = path("M-13,-4 C-12,8 10,10 14,-2 L10,-4 C6,3 -6,2 -9,-6 Z", BONE, A) + fangs(-9, -5, 10, -3, 6, 5, BONE3, -1, 3, 1.6)
SPINE = "".join(at(x, y, oval(0, 0, 4.4, 3.4, BONE, 2.6) + line("M0,-3 V-7 M0,3 V7", BONE2, 2.4), t) for x, y, t in ((-16, 4, -20), (-9, 1, -12), (-1, 0, 0), (7, 2, 12), (14, 6, 24)))
TAG = path("M-10,-6 L8,-9 L12,3 L-6,7 Z", "#a89c84", A) + line("M-5,-3 L6,-5 M-4,1 L8,-1", INK, 1.8) + line("M-9,-3 C-18,-4 -20,6 -14,10", IRON3, 1.8)
NUT = path(poly([(math.cos(i * 1.047) * 10, math.sin(i * 1.047) * 8) for i in range(6)]), T0, A) + oval(0, 0, 4, 3.2, INK)
GEAR = f'<g transform="scale(1,.75)">{gear(0, 0, 17, 8, T0, 4, .34)}</g>'
LINKS = chain(-20, 5, 18, -3, 12, 6)
FISH = line("M-16,2 L10,-2", BONE, 2.8) + "".join(line(f"M{x},{-5 + abs(x) * .1:.0f} L{x - 3},{7 - abs(x) * .1:.0f}", BONE, 2) for x in (-10, -5, 0, 5)) + path("M9,-8 L20,-3 L10,5 Z", BONE, 2.6) + path("M-16,2 l-7,-6 l1,11 Z", BONE, 2.2)
WORM = line("M-16,5 C-10,-8 -4,10 4,-1 C8,-7 14,-4 17,2", INK, 7.6) + line("M-16,5 C-10,-8 -4,10 4,-1 C8,-7 14,-4 17,2", "#a07a70", 4.6) + line("M-9,0 v3 M-2,3 v3 M6,-3 v3", "#5e3e3c", 1.6)
SPLIT = line("M-22,6 L-8,-2 L2,4 L14,-7 L24,-4 M-8,-2 L-12,-12 M2,4 L6,14", INK, 3.4)
BOOT = path("M-9,8 C-12,-2 -9,-12 -2,-12 C5,-12 6,-2 4,7 Z", INK, 0, more='opacity=".5"') + line("M-8,-3 h12 M-8,2 h12", T1, 2) + path("M8,14 C6,8 9,2 13,3 C18,4 17,11 15,15 Z", INK, 0, more='opacity=".36"')
MARKS = [
    [("b", tuft()), ("", BONES), ("b", tuft(7, 27, 76, 3)), ("rock", stones(3)), ("", WORM), ("", SKULL)],
    [("", line("M-18,4 L-6,0 L2,8 L14,2 M-6,0 L-4,-10 M2,8 L6,14", "#8e2410", 7) + line("M-18,4 L-6,0 L2,8 L14,2 M-6,0 L-4,-10 M2,8 L6,14", "#ff8a30", 2.6)), ("rock", stones(5)), ("other", oval(0, 2, 20, 9, T1, 0) + oval(-2, 0, 14, 6, T0) + oval(12, 7, 3, 2, T0)), ("rock", boulder(9, 26, 18, ink=A) + line("M-6,-6 L2,-2 L6,-9", "#ff8a30", 2)), ("shade", line("M-18,6 L0,-2 L18,2 M0,-2 L6,-14 M-8,2 L-12,-8", INK, 6.4)), ("", skull(0, 12, .66, 20, "#8a7866", "#463a34"))],
    [("cap", path("M-20,6 C-20,-6 -8,-10 0,-6 C8,-14 22,-4 20,6 C8,11 -10,11 -20,6 Z", T0, 0) + path("M-20,6 C-10,2 8,8 20,4 C16,11 -14,12 -20,6 Z", T1)), ("a", shards(4, 3, 9, 22)), ("", drops(4, 9, 19, "#6e1c22", 6)), ("shade", tuft(4, 17, 40, 5)), ("rock", stones(8)), ("", hand_up(-2, 8, .4, 62, "#8ca0ac", "#4c5e6c", "#4a4038"))],
    [("rock", stones(12)), ("", SKULL), ("b", tuft(6, 22, 70, 7)), ("", BONES), ("", JAW), ("", SPINE)],
    [("a", "".join(oval(x, y, s, s * .8, T0, 2.4) for x, y, s in ((-12, 0, 5), (0, -6, 3.6), (6, 6, 6), (14, -3, 3)))), ("b", "".join(two(f"M{x},4 V{-h}", T0, 3, 2.6) + path(f"M{x - w},{-h + 1} C{x - w},{-h - w * 1.1:.0f} {x + w},{-h - w * 1.1:.0f} {x + w},{-h + 1} L{x + w * .4:.0f},{-h + 4} L{x},{-h + 1} L{x - w * .5:.0f},{-h + 5} Z", T0, A) for x, h, w in ((-9, 8, 7), (6, 12, 9)))), ("b", tuft(6, 24, 80, 9)), ("", BONES), ("rock", stones(14)), ("", SKULL)],
    [("a", "".join(two(f"M{x},6 C{x + 2},{-h * .5:.0f} {x + d},{-h * .7:.0f} {x + d},{-h}", T0, 4, 3) for x, h, d in ((-10, 16, -4), (0, 22, 3), (10, 14, 6)))), ("a", line("M-22,4 C-10,-6 0,8 10,-2 C16,-8 20,-2 24,-6 M-6,2 C-8,10 0,12 4,14", INK, 7) + line("M-22,4 C-10,-6 0,8 10,-2 C16,-8 20,-2 24,-6 M-6,2 C-8,10 0,12 4,14", T0, 3.6)), ("", drops(7, 9, 18, "#5a0e16", 7)), ("a", oval(0, 0, 14, 9, T1, A) + oval(0, 0, 8, 5, INK) + fangs(-10, -4, 10, -4, 5, 6, BONE3, 1, 3, 1.6)), ("", SPINE), ("", JAW)],
    [("a", shards(21)), ("b", shards(22, 3, 11, 20)), ("", drops(8, 7, 16, "#5a1420", 5)), ("rock", path("M-18,4 L-8,-8 L6,-10 L18,0 L8,9 L-8,10 Z", T1, A) + path("M-18,4 L-8,-8 L-2,2 L-8,10 Z", T0) + path("M6,-10 L18,0 L-2,2 Z", T3)), ("a", "".join(path(f"M{x},{y} l9,-7 l2,9 Z", T0, 2.4) for x, y in ((-16, 4), (-3, -4), (6, 9)))), ("", TAG)],
    [("rock", NUT + at(18, 6, NUT, 20, .6)), ("", shells(3)), ("shade", line("M-22,6 C-10,-12 0,12 8,0 C14,-8 20,-4 24,-8", INK, 7) + line("M-22,6 C-10,-12 0,12 8,0 C14,-8 20,-4 24,-8", T1, 3)), ("shade", path(box(-19, -10, 38, 20, 3), T1, A) + line("M-12,-5 H12 M-12,0 H12 M-12,5 H12", INK, 2.6)), ("", drops(11, 8, 18, "#4e0c14", 7)), ("", TAG)],
    [("", FISH), ("", LINKS), ("", BONES), ("rock", stones(17)), ("b", tuft(5, 24, 50, 11)), ("", drops(13, 6, 18, "#121418", 9))],
    [("b", tuft(6, 22, 66, 13)), ("", LINKS), ("shade", path("M-18,6 C-12,-6 6,-14 20,-12 C14,0 0,8 -12,8 Z", "#24222a", A) + line("M-20,9 L14,-9", "#5c5a68", 2)), ("", BONES), ("rock", stones(19)), ("", SKULL)],
    [("rock", NUT + at(17, 5, NUT, 14, .7)), ("a", GEAR), ("", shells(9, 7)), ("a", cel("M-12,-6 H12 V8 C8,12 -8,12 -12,8 Z", T0, T1, A, -3, 0) + oval(0, -6, 12, 4.4, T2, A)), ("shade", drops(15, 7, 19, "#141216", 10)), ("", TAG)],
    [("b", tuft(5, 30, 40, 15)), ("", WORM), ("", SPINE), ("other", path(leaf(-12, 5, 26, 7, 62), T0, A) + path(leaf(6, 12, 17, 5, 20), T1, A)), ("shade", line("M-22,6 C-10,-8 -4,8 6,-2 C10,-8 18,0 24,-5 M-4,3 C-6,12 2,14 6,16", INK, 8) + line("M-22,6 C-10,-8 -4,8 6,-2 C10,-8 18,0 24,-5 M-4,3 C-6,12 2,14 6,16", T1, 4)), ("", SKULL)],
]
assert all(len(m) == 6 for m in MARKS)


def make(out):
    p = Page(out, "marks", "-40 -40 80 80", .6)
    for land, six in enumerate(MARKS):
        for i, (_, body) in enumerate(six):
            # A soft line, so that the ground stays behind what walks on it.
            p.add(f"m{land}_{i}", body.replace(INK, "#2c2428"))
    p.save()


def table():
    return "/// The colours of the small things on the ground: six for each land.\nconst LA_MARK_TINT: [u32; 72] = [" + ", ".join(str(10 if t == "dots" else TINTS.index(t)) for six in MARKS for t, _ in six) + "]\n"
