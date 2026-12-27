"""Large traces that lie flat on the ground: old blood, cracks, graves, wheel tracks, people in the ice. They are painted into the ground."""
from kit import Page
from la_land_dark import *

DARK = "#120c0e"


def crack(seed, n, long, w=5, c=DARK, core=None, split=.5):
    """Cracks that go out from the middle, flat as the ground."""
    r = random.Random(seed)
    out, inner = "", ""
    for k in range(n):
        a = k / n * math.tau + r.uniform(-.3, .3)
        x = y = 0.0
        ww = w
        for i in range(5):
            a += r.uniform(-.55, .55)
            step = long / 5 * r.uniform(.7, 1.2)
            nx, ny = x + math.cos(a) * step, y + math.sin(a) * step * .72
            out += line(f"M{f(x)},{f(y)} L{f(nx)},{f(ny)}", c, max(1.2, ww))
            if core and ww > 1.6:
                inner += line(f"M{f(x)},{f(y)} L{f(nx)},{f(ny)}", core, ww * .42)
            if r.random() < split:
                b = a + r.choice((-1, 1)) * r.uniform(.6, 1.1)
                out += line(f"M{f(nx)},{f(ny)} l{f(math.cos(b) * step * .7)},{f(math.sin(b) * step * .5)}", c, max(1, ww * .6))
            x, y, ww = nx, ny, ww * .74
    return out + inner


def print_(x, y, t, c=BLOOD2, a=1.0):
    """One boot, seen from above."""
    return at(x, y, path("M-5,-12 C-8,-4 -6,2 -5,4 H4 C7,-2 6,-10 4,-13 C1,-16 -3,-16 -5,-12 Z M-4,8 H4 L3,16 C1,18 -2,18 -4,16 Z", c, 0, more=f'opacity="{a:.2f}"'), t)


def under(x, y, s, pose, t=0):
    """Somebody below the ice who looks up."""
    c, dark = "#24384a", "#16222e"
    arms = ["M-15,-30 L-38,-52 L-34,-72 M15,-30 L40,-46 L44,-66", "M-15,-30 L-34,-8 L-30,14 M15,-30 L36,-54 L30,-76"][pose]
    b = line(arms, c, 10) + path("M-19,-36 C-8,-44 8,-44 19,-36 L14,4 L20,50 H6 L0,14 L-6,50 H-20 L-14,4 Z", c) + oval(0, -56, 12, 15, c)
    b += oval(0, -55, 9, 12, "#8ea6b0") + oval(-3.6, -58, 2.2, 2.8, dark) + oval(4, -58, 2.2, 2.8, dark) + oval(0, -48, 2.8, 4.4, dark)
    hands = ((-34, -76), (45, -70)) if pose == 0 else ((30, -80),)
    b += "".join(oval(hx, hy, 6, 6.6, "#7e98a4") + "".join(line(f"M{hx + d},{hy - 4} l{d * .4},-6", "#7e98a4", 2.6) for d in (-4, 0, 4)) for hx, hy in hands)
    return at(x, y, b, t, s, s * .8)


def traces():
    yield "blood", pool(-22, 4, 54, 24, BLOOD2, "#34060c", 3) + "".join(line(f"M{16 + i * 3},{-8 + i * 7} C{44 + i * 4},{-14 + i * 8} {66 + i * 5},{-20 + i * 9} {92 - i * 6},{-22 + i * 8}", "#4a0a12", 6 - i, f'opacity="{.85 - i * .14:.2f}"') for i in range(4)) + drops_(4, 9, 60)
    yield "scorch", "".join(oval(0, 0, 76 - k * 13, 52 - k * 9, "#0e0a0a", 0, 'opacity=".34"') for k in range(5)) + crack(3, 7, 60, 3.4) + splinter(6, 4, 4, 4, 20)
    yield "crack", crack(8, 5, 104, 8, split=.7)
    rib = "".join(two(f"M{-72 + i * 24},{20 - i * 2} C{-84 + i * 24},{-14 - (i % 3) * 5} {-62 + i * 24},{-38 - (3 - abs(i - 3)) * 6} {-44 + i * 24},{-34 - (3 - abs(i - 3)) * 6}", BONE, 8) for i in range(6))
    yield "ribs", oval(-4, 18, 88, 16, DARK, 0, 'opacity=".5"') + rib + "".join(oval(-70 + i * 22, 20 - i * 2, 8, 6, BONE2, 3.6) for i in range(7)) + skull(84, 22, 1.0, 30)
    ice = path("M-84,-10 L-50,-60 L20,-68 L78,-36 L90,16 L40,60 L-40,62 L-88,30 Z", "#7c9cb0", 0, more='opacity=".42"')
    glint = line("M-60,-30 L-20,-56 M-70,10 L-46,-16 M40,40 L70,4 M10,54 L24,40", "#dcecf0", 3, 'opacity=".7"')
    yield "iced0", ice + under(0, 14, 1.0, 0, -8) + glint + crack(5, 4, 46, 2.6, "#dcecf0")
    yield "iced1", ice + under(-26, 12, .86, 1, 12) + under(34, 8, .78, 0, -14) + glint
    yield "drain", path(box(-40, -28, 80, 56, 6), "#2a282c", 5) + "".join(path(box(-32 + i * 13, -20, 7, 40, 2), BLACK, 0) for i in range(5)) + pool(20, 16, 44, 20, BLOOD2, "#34060c", 9) + "".join(line(f"M{-26 + i * 13},{-8 + i * 3} v{14 - i}", BLOOD2, 5) for i in range(4))
    yield "mark", at(0, 0, logo(0, 0, 3.4, "#a87c3c"), 0, 1, .72) + "".join(line(f"M{-50 + i * 17},{-34 + (i * 23) % 40} l{12 + (i * 7) % 14},{-5 + (i * 5) % 9}", DARK, 5, 'opacity=".55"') for i in range(7)) + stencil("PAY", 0, 62, 16, "#a87c3c", 3.6)
    yield "steps", "".join(print_(-84 + i * 22, (12 if i % 2 else -8) - i * 2, 80 + (i % 3) * 5, "#4e0a12", .95 - i * .09) for i in range(8)) + drops_(8, 6, 70)
    yield "grave", path("M-72,24 C-80,-8 -60,-34 -20,-38 C20,-42 66,-34 76,-4 C82,20 60,38 16,40 C-30,42 -62,40 -72,24 Z", "#3a2e26", 5) + path("M-50,14 L-40,-22 H48 L56,12 L40,28 H-40 Z", "#080607", 4) + lying(-12, 16, .56, -4) + path("M-40,-22 H48 L44,-12 H-36 Z", "#1c1412") + "".join(oval(x, y, s, s * .7, "#4e4036", 2.6) for x, y, s in ((-78, 30, 9), (-60, 40, 7), (70, 34, 10), (84, 18, 6))) + stake(78, 8, 44, 8, 12)
    yield "claws", "".join(line(f"M{-60 + i * 22},{-34 + (i % 2) * 6} C{-56 + i * 22},{-8} {-40 + i * 22},{12} {-26 + i * 20},{36 - (i % 2) * 8}", DARK, 8) + line(f"M{-58 + i * 22},{-30 + (i % 2) * 6} C{-53 + i * 22},{-8} {-38 + i * 22},{12} {-26 + i * 20},{32 - (i % 2) * 8}", "#4a3e3a", 2) for i in range(4)) + drops_(5, 6, 50)
    yield "oil", pool(0, 0, 76, 36, "#16161c", "#0a0a0e", 6) + line("M-44,-10 C-20,-24 20,-22 44,-10", "#5a6a7c", 4, 'opacity=".5"') + line("M-34,2 C-14,-10 10,-10 26,0", "#7c5a6e", 3, 'opacity=".5"')
    yield "veins", veins(12, 9, 0, 0, 12, "#3a0c14", 9, 9, 13) + veins(12, 9, 0, 0, 12, "#8a3040", 5, 9, 13) + oval(0, 0, 20, 13, "#6a2430", 4) + oval(0, 0, 9, 6, BLACK)
    yield "glassface", path("M-60,-20 L-20,-52 L40,-48 L74,-10 L50,38 L-14,50 L-66,24 Z", "#0c1626", 0, more='opacity=".6"') + at(0, 4, path("M-24,-34 C-28,-56 28,-56 24,-34 C24,-8 14,18 0,22 C-14,18 -24,-8 -24,-34 Z", "#b8ccd4", 0, more='opacity=".62"') + path("M-15,-30 l12,-3 l0,10 l-10,1 Z M5,-33 l12,3 l-2,8 l-10,-1 Z", INK) + oval(0, 4, 6, 10, INK), -8, 1, .8) + crack(14, 8, 84, 3, "#c8e4f0", split=.6)
    yield "bones", oval(0, 14, 72, 18, DARK, 0, 'opacity=".45"') + "".join(bone(x, y, x + dx, y + dy, 6) for x, y, dx, dy in ((-60, 10, 34, -12), (-10, 20, 38, 6), (30, -8, 34, 14), (-34, -14, 30, 8))) + skull(-28, 14, .9, -20) + skull(16, 8, 1.0, 14) + skull(50, 24, .8, -8) + ribs(-62, 0, .5, 4, 70)
    track = "".join(line(f"M{-96 + i * 13},{d - 9 - i * .8} l5,18", DARK, 5, 'opacity=".75"') for d in (-24, 24) for i in range(15))
    yield "tracks", "".join(path(f"M-100,{d - 10} L98,{d - 24} L98,{d - 2} L-100,{d + 12} Z", DARK, 0, more='opacity=".3"') for d in (-24, 24)) + track
    yield "hot", crack(21, 6, 88, 10, "#2a0e0a", "#ff6a20", .6)
    yield "chain", chain(-88, 22, -10, -8, 26, 9) + chain(-10, -8, 70, 14, -30, 9) + f'<ellipse cx="80" cy="16" rx="15" ry="10" fill="none" stroke="{INK}" stroke-width="12"/><ellipse cx="80" cy="16" rx="15" ry="10" fill="none" stroke="{IRON}" stroke-width="6"/>' + bone(74, 14, 98, 32, 6)
    net = clip("M-76,-10 C-50,-46 40,-50 78,-20 C88,20 40,44 -10,40 C-60,38 -84,20 -76,-10 Z", "".join(line(f"M{-130 + i * 16},-60 l120,120 M{-130 + i * 16 + 120},-60 l-120,120", "#6e6650", 2.6) for i in range(17)))
    yield "net", oval(0, 0, 78, 40, DARK, 0, 'opacity=".4"') + skull(-20, 14, .9, -12) + bone(10, 16, 46, 2, 6) + bone(-54, 6, -36, -14, 5) + net
    yield "outline", line("M-70,-18 L-34,-16 C-28,-30 20,-34 30,-20 C36,-34 62,-32 62,-14 C62,2 38,4 32,-6 L52,22 L44,30 L18,6 L-28,8 L-66,34 L-74,24 L-40,2 L-74,-6 Z", "#c8bca4", 5, 'opacity=".8"') + pool(12, -4, 26, 12, BLOOD2, "#34060c", 2) + path("M66,14 L82,14 L86,36 H62 Z", "#c89a34", 3.4) + stencil("7", 74, 32, 11, INK, 2.4)


def drops_(seed, n, r_):
    r = random.Random(seed)
    return "".join(oval(f(r.uniform(-r_, r_)), f(r.uniform(-r_, r_) * .6), f(s), f(s * .66), "#4a0a12") for s in [r.uniform(1.6, 5) for _ in range(n)])


# Which of them each land has. A name that stands two times comes two times as often.
LANDS = ["grave grave ribs blood steps bones", "hot hot scorch crack bones claws", "iced0 iced1 iced0 iced1 crack blood", "ribs bones crack steps blood tracks", "claws veins blood bones crack claws", "veins veins blood bones claws ribs",
         "glassface glassface crack blood steps bones", "drain mark outline steps tracks oil", "net ribs oil chain blood net", "blood steps chain crack bones grave", "oil tracks mark blood scorch outline", "oil bones ribs grave claws chain"]
ALL = list(traces())
NAMES = [n for n, _ in ALL]


def make(out):
    p = Page(out, "traces", "-112 -92 224 172", .46)
    for i, (_, body) in enumerate(ALL):
        p.add(f"dc{i}", body.replace(INK, "#1c1416"))
    p.save()


def table():
    return f"/// The large traces on the ground: how many pictures there are, and six for each land.\nconst LA_TRACES: u64 = {len(NAMES)}\nconst LA_TRACE: [u64; 72] = [" + ", ".join(str(NAMES.index(n)) for land in LANDS for n in land.split()) + "]\n"
