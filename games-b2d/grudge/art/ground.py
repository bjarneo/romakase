"""The materials of the ground: pictures of 512 by 512 units that repeat in both directions."""
import math
import random

S = 512


class Tile:
    def __init__(self, base, seed=1):
        self.r = random.Random(seed)
        self.out = [f'<rect width="{S}" height="{S}" fill="{base}"/>']

    def add(self, body):
        """Draw this at its place, and again over each edge."""
        for dx in (-S, 0, S):
            for dy in (-S, 0, S):
                self.out.append(f'<g transform="translate({dx} {dy})">{body}</g>')

    def spots(self, n, gap):
        """Places that are not too near to each other, also over the edges."""
        got = []
        for _ in range(n * 60):
            x, y = self.r.uniform(0, S), self.r.uniform(0, S)
            if all(math.hypot(min(abs(x - a), S - abs(x - a)), min(abs(y - b), S - abs(y - b))) > gap for a, b in got):
                got.append((x, y))
                if len(got) == n:
                    break
        return got

    def rock(self, x, y, w, tones, corners=8, rough=0.16):
        """A stone with a light top: tones are dark edge, body and light."""
        turn = self.r.uniform(0, 6)
        pts = []
        for i in range(corners):
            a = turn + i / corners * math.tau
            k = 1 - self.r.uniform(0, rough)
            pts.append((x + math.cos(a) * w * k, y + math.sin(a) * w * 0.74 * k))
        def d(s, ox, oy):
            q = [(x + (a - x) * s + ox, y + (b - y) * s + oy) for a, b in pts]
            m = [((q[i][0] + q[(i + 1) % corners][0]) / 2, (q[i][1] + q[(i + 1) % corners][1]) / 2) for i in range(corners)]
            return f"M{m[-1][0]:.1f},{m[-1][1]:.1f} " + " ".join(f"Q{q[i][0]:.1f},{q[i][1]:.1f} {m[i][0]:.1f},{m[i][1]:.1f}" for i in range(corners)) + "Z"
        self.add(f'<path d="{d(1.16, 0, 1.5)}" fill="{tones[0]}"/><path d="{d(1, 0, 0)}" fill="{tones[1]}"/><path d="{d(0.72, -w * 0.1, -w * 0.16)}" fill="{tones[2]}"/>')

    def patches(self, n, color, lo=40, hi=90, opacity=1):
        for x, y in self.spots(n, 70):
            w = self.r.uniform(lo, hi)
            self.add(f'<ellipse cx="{x:.0f}" cy="{y:.0f}" rx="{w:.0f}" ry="{w * .5:.0f}" fill="{color}" opacity="{opacity}" transform="rotate({self.r.uniform(-25, 25):.0f} {x:.0f} {y:.0f})"/>')

    def at(self, x, y, body, size=1.0, turn=None):
        turn = self.r.uniform(-60, 60) if turn is None else turn
        self.add(f'<g transform="translate({x:.0f} {y:.0f}) rotate({turn:.0f}) scale({size:.2f})">{body}</g>')

    def svg(self):
        return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {S} {S}">{"".join(self.out)}</svg>'


def bone(c, d):
    return f'<g stroke="{d}" stroke-width="16" stroke-linecap="round"><path d="M-22,0 H22"/></g><g fill="{d}"><circle cx="-26" cy="-7" r="11"/><circle cx="-26" cy="7" r="11"/><circle cx="26" cy="-7" r="11"/><circle cx="26" cy="7" r="11"/></g><g stroke="{c}" stroke-width="9" stroke-linecap="round"><path d="M-22,0 H22"/></g><g fill="{c}"><circle cx="-26" cy="-7" r="7.5"/><circle cx="-26" cy="7" r="7.5"/><circle cx="26" cy="-7" r="7.5"/><circle cx="26" cy="7" r="7.5"/></g>'


def skull(c, d):
    return f'<path d="M-24,4 C-28,-30 28,-30 24,4 L15,12 L14,26 L-14,26 L-15,12 Z" fill="{c}" stroke="{d}" stroke-width="5" stroke-linejoin="round"/><circle cx="-10" cy="1" r="7" fill="{d}"/><circle cx="10" cy="1" r="7" fill="{d}"/><path d="M-5,18 V26 M5,18 V26" stroke="{d}" stroke-width="3"/>'


def graveyard():
    t = Tile("#5d4569", 3)
    t.patches(9, "#533c60", 50, 100)
    for i, (x, y) in enumerate(t.spots(26, 74)):
        if i % 5 == 1: t.at(x, y, bone("#b7a3b8", "#432f50"), 0.8)
        elif i % 9 == 4: t.at(x, y, skull("#b7a3b8", "#432f50"), 0.9, t.r.uniform(-30, 30))
        else: t.rock(x, y, t.r.uniform(9, 26), ("#432f50", "#765c82", "#8b7096"))
    return t.svg()


def swamp():
    t = Tile("#6d5c38", 5)
    t.patches(9, "#60502f", 50, 110)
    for _ in range(9):
        x, y = t.r.uniform(0, S), t.r.uniform(0, S)
        d = f"M{x:.0f},{y:.0f} q{t.r.uniform(-60, 60):.0f},{t.r.uniform(20, 70):.0f} {t.r.uniform(-40, 40):.0f},{t.r.uniform(90, 160):.0f}"
        t.add(f'<path d="{d}" fill="none" stroke="#46391f" stroke-width="13" stroke-linecap="round"/><path d="{d}" fill="none" stroke="#8d7647" stroke-width="6" stroke-linecap="round"/>')
    for i, (x, y) in enumerate(t.spots(22, 80)):
        if i % 6 == 2: t.at(x, y, '<path d="M0,0 m-18,8 C-22,-18 18,-24 20,2 C20,16 -8,18 -8,4 C-8,-6 8,-6 8,3" fill="#a8925c" stroke="#46391f" stroke-width="6"/>', 0.9)
        else: t.rock(x, y, t.r.uniform(8, 22), ("#46391f", "#84803f", "#9a9a50"))
    return t.svg()


def volcano():
    t = Tile("#4a3846", 8)
    for x, y in t.spots(34, 66):
        t.rock(x, y, t.r.uniform(26, 44), ("#33242f", "#57434f", "#64505b"), 6, 0.3)
    for _ in range(7):
        x, y = t.r.uniform(0, S), t.r.uniform(0, S)
        p = [f"M{x:.0f},{y:.0f}"]
        for _ in range(5): p.append(f"l{t.r.uniform(-26, 40):.0f},{t.r.uniform(8, 38):.0f}")
        d = " ".join(p)
        t.add(f'<path d="{d}" fill="none" stroke="#2a1b26" stroke-width="13" stroke-linejoin="round" stroke-linecap="round"/><path d="{d}" fill="none" stroke="#e2502a" stroke-width="6.5" stroke-linejoin="round" stroke-linecap="round"/><path d="{d}" fill="none" stroke="#ffb347" stroke-width="2.5" stroke-linejoin="round" stroke-linecap="round"/>')
    return t.svg()


def ice():
    t = Tile("#69aede", 4)
    for x, y in t.spots(26, 76):
        a = [t.r.uniform(30, 74) for _ in range(5)]
        pts = " ".join(f"{x + math.cos(i / 5 * math.tau) * a[i]:.0f},{y + math.sin(i / 5 * math.tau) * a[i]:.0f}" for i in range(5))
        t.add(f'<polygon points="{pts}" fill="{t.r.choice(["#5b9fd2", "#79bce8", "#61a6d8"])}"/>')
    for x, y in t.spots(16, 90):
        l = t.r.uniform(16, 44)
        t.add(f'<path d="M{x:.0f},{y:.0f} l{l:.0f},{-l:.0f} M{x + 14:.0f},{y + 6:.0f} l{l * .5:.0f},{-l * .5:.0f}" stroke="#b9e6fb" stroke-width="5" stroke-linecap="round" opacity=".8"/>')
    for x, y in t.spots(3, 180):
        t.at(x, y, '<path d="M-30,0 C-14,-20 14,-20 26,0 C14,20 -14,20 -30,0 Z M22,0 L44,-15 L40,0 L44,15 Z" fill="#4d8cc2"/><path d="M-19,-9 l7,7 m0,-7 l-7,7" stroke="#a9daf5" stroke-width="3"/><path d="M-4,-10 q6,10 0,20 M6,-9 q6,9 0,18" stroke="#69aede" stroke-width="3" fill="none"/>', 0.9)
    return t.svg()


def candy():
    t = Tile("#8a4c3c", 6)
    t.patches(9, "#7b4134", 50, 100)
    c = ["#ffd35c", "#ff8fb8", "#8fe3d0", "#f7efe2", "#b79cf0"]
    for i, (x, y) in enumerate(t.spots(44, 56)):
        if i % 7 == 3: t.rock(x, y, t.r.uniform(17, 24), ("#5f2f26", "#f3dcc6", "#fff3e4"), 7, 0.1)
        elif i % 7 == 5: t.rock(x, y, t.r.uniform(13, 20), ("#5f2f26", "#a35f49", "#b8745a"))
        else: t.at(x, y, f'<path d="M-9,0 H9" stroke="#5f2f26" stroke-width="13" stroke-linecap="round"/><path d="M-9,0 H9" stroke="{t.r.choice(c)}" stroke-width="7.5" stroke-linecap="round"/>', 0.95, t.r.uniform(0, 180))
    return t.svg()


def desert():
    t = Tile("#dc9f56", 9)
    for i, (y, h, c) in enumerate([(30, 40, "#d0904a"), (110, 26, "#e8b06a"), (190, 52, "#cf8d48"), (290, 24, "#ecb873"), (350, 44, "#d3944d"), (450, 34, "#e6ad66")]):
        def wave(o): return " ".join(f"{'M' if x == 0 and o == 0 else 'L'}{x},{y + o + math.sin(x / S * math.tau * (1 + i % 2) + i) * 9:.1f}" for x in (range(0, S + 1, 16) if o == 0 else range(S, -1, -16)))
        t.out.append(f'<path d="{wave(0)} {wave(h)} Z" fill="{c}"/>')
    for i, (x, y) in enumerate(t.spots(17, 92)):
        if i % 4 == 1: t.at(x, y, '<circle r="21" fill="#f2ca8c" stroke="#a96a30" stroke-width="5"/><path d="M0,0 C4,-6 11,-2 9,5 C6,13 -7,12 -10,3 C-13,-9 0,-17 10,-13" fill="none" stroke="#a96a30" stroke-width="4" stroke-linecap="round"/>', 0.85)
        elif i % 7 == 2: t.at(x, y, bone("#f7e2b6", "#a96a30"), 0.8)
        else: t.rock(x, y, t.r.uniform(8, 19), ("#a96a30", "#c98a48", "#efc081"))
    return t.svg()


def mushroom():
    t = Tile("#454a8c", 2)
    t.patches(10, "#3b3f7c", 50, 110)
    for _ in range(8):
        x, y = t.r.uniform(0, S), t.r.uniform(0, S)
        d = f"M{x:.0f},{y:.0f} c30,-40 60,30 100,-6 s40,40 {t.r.uniform(40, 90):.0f},{t.r.uniform(-20, 40):.0f} M{x + 50:.0f},{y:.0f} q10,30 40,44"
        t.add(f'<path d="{d}" fill="none" stroke="#6a70bd" stroke-width="4" stroke-linecap="round"/>')
    for i, (x, y) in enumerate(t.spots(30, 70)):
        if i % 4 == 1: t.at(x, y, '<path d="M-5,0 V16 H5 V0 Z" fill="#c8cdf6" stroke="#2f3268" stroke-width="4"/><path d="M-19,2 C-19,-22 19,-22 19,2 C8,7 -8,7 -19,2 Z" fill="#5fd9d0" stroke="#2f3268" stroke-width="5"/>', 0.8, t.r.uniform(-25, 25))
        elif i % 4 == 2: t.add(f'<circle cx="{x:.0f}" cy="{y:.0f}" r="{t.r.uniform(4, 8):.1f}" fill="#7ce8dc"/>')
        else: t.rock(x, y, t.r.uniform(8, 21), ("#2f3268", "#5c62ab", "#7279c4"))
    return t.svg()


def sky():
    t = Tile("#a8703f", 12)
    t.patches(9, "#986236", 50, 100)
    for i, (x, y) in enumerate(t.spots(27, 72)):
        if i % 6 == 2: t.at(x, y, '<path d="M-14,14 L-18,-8 L-6,-26 L4,-6 L12,-18 L20,0 L15,14 Z" fill="#6fd6ee" stroke="#6b4021" stroke-width="5" stroke-linejoin="round"/><path d="M-6,-20 L-8,12 M12,-12 L8,12" stroke="#d6f7ff" stroke-width="4"/>', 0.95, t.r.uniform(-30, 30))
        else: t.rock(x, y, t.r.uniform(8, 25), ("#6b4021", "#bd8755", "#d3a06c"))
    return t.svg()


# ---------------------------------------------------------------------------------------------- the second materials

def blocks(seed, w, h, gap, base, tones, light, dark, more=None):
    t = Tile(gap, seed)
    for row in range(S // h):
        for col in range(S // w):
            x, y = col * w + (w // 2 if row % 2 else 0), row * h
            c = t.r.choice(tones)
            body = f'<rect x="{x + 3}" y="{y + 3}" width="{w - 6}" height="{h - 6}" rx="7" fill="{dark}"/><rect x="{x + 3}" y="{y + 3}" width="{w - 9}" height="{h - 11}" rx="7" fill="{c}"/><path d="M{x + 12},{y + 9} H{x + w - 24}" stroke="{light}" stroke-width="4" stroke-linecap="round"/>'
            if more: body += more(t, x, y, w, h)
            t.add(body)
    return t.svg()


def brick():
    def more(t, x, y, w, h):
        if t.r.random() < 0.3: return f'<path d="M{x + t.r.uniform(20, w - 30):.0f},{y + 6} l{t.r.uniform(-6, 8):.0f},12 l{t.r.uniform(-8, 8):.0f},9" stroke="#5c5878" stroke-width="3.5" fill="none" stroke-linecap="round"/>'
        return ""
    return blocks(2, 64, 32, "#4b4766", None, ["#8c88ac", "#9591b4", "#837fa3", "#8c88ac"], "#b1adcc", "#6d698c", more)


def sandstone():
    signs = ['<path d="M-20,2 Q0,-16 20,2 Q0,16 -20,2 Z M20,2 l12,8" fill="none"/><circle cy="1" r="5" stroke="none" fill="#a8692e"/>', '<path d="M-22,-6 l7,8 l7,-8 l7,8 l7,-8 l7,8 l7,-8 M-22,8 l7,8 l7,-8 l7,8 l7,-8 l7,8 l7,-8" fill="none"/>', '<path d="M0,16 V-2 M-10,4 H10" fill="none"/><ellipse cy="-9" rx="7" ry="9" fill="none"/>', '<path d="M-16,14 L0,-16 L16,14 Z M-8,14 L0,-2 L8,14" fill="none"/>', '<path d="M-18,12 C-14,-10 -2,-14 6,-14 L16,-8 L6,-4 C8,6 2,12 -4,12 Z M-4,12 v8" fill="none"/>']
    def more(t, x, y, w, h):
        if t.r.random() < 0.34: return f'<g transform="translate({x + w / 2} {y + h / 2 - 1})" stroke="#a8692e" stroke-width="4" stroke-linecap="round" stroke-linejoin="round">{t.r.choice(signs)}</g>'
        return ""
    return blocks(4, 128, 64, "#9a5f2a", None, ["#ebbd72", "#f1c67e", "#e4b267"], "#fbe0a8", "#c98f45", more)


def wood():
    t = Tile("#5a321c", 6)
    h = 64
    for row in range(S // h):
        c = ["#b87440", "#c07c46", "#ad6b3a", "#bb7843"][row % 4]
        y = row * h
        t.add(f'<rect x="-4" y="{y + 3}" width="{S + 8}" height="{h - 6}" fill="#8d5229"/><rect x="-4" y="{y + 3}" width="{S + 8}" height="{h - 14}" fill="{c}"/><path d="M-4,{y + 7} H{S + 4}" stroke="#dc9f63" stroke-width="5"/>')
        for _ in range(4):
            x = t.r.uniform(0, S)
            yy = y + t.r.uniform(20, h - 18)
            t.add(f'<path d="M{x:.0f},{yy:.0f} q{t.r.uniform(20, 40):.0f},{t.r.uniform(-6, 6):.0f} {t.r.uniform(50, 110):.0f},0" stroke="#93582e" stroke-width="4" fill="none" stroke-linecap="round"/>')
        if row % 2 == 0:
            x = t.r.uniform(40, S - 40)
            t.add(f'<ellipse cx="{x:.0f}" cy="{y + 32}" rx="15" ry="9" fill="#8d5229"/><ellipse cx="{x:.0f}" cy="{y + 32}" rx="8" ry="4.5" fill="#6e3d1f"/>')
        x = (row * 197 + 60) % S
        t.add(f'<path d="M{x},{y + 3} V{y + h - 3}" stroke="#5a321c" stroke-width="6"/><circle cx="{x - 14}" cy="{y + 18}" r="4.5" fill="#5a321c"/><circle cx="{x + 14}" cy="{y + 18}" r="4.5" fill="#5a321c"/><circle cx="{x - 14}" cy="{y + 44}" r="4.5" fill="#5a321c"/><circle cx="{x + 14}" cy="{y + 44}" r="4.5" fill="#5a321c"/>')
    return t.svg()


def bones():
    t = Tile("#f3e6c4", 3)
    t.patches(12, "#e9d8b0", 40, 90)
    for x, y in t.spots(12, 110):
        t.add(f'<path d="M{x:.0f},{y:.0f} l{t.r.uniform(-14, 14):.0f},18 l{t.r.uniform(-16, 16):.0f},14 l{t.r.uniform(-10, 10):.0f},20 M{x:.0f},{y + 14:.0f} l14,10" stroke="#b79d6c" stroke-width="4.5" fill="none" stroke-linecap="round" stroke-linejoin="round"/>')
    for x, y in t.spots(24, 70):
        t.add(f'<ellipse cx="{x:.0f}" cy="{y:.0f}" rx="{t.r.uniform(3, 7):.0f}" ry="{t.r.uniform(3, 5):.0f}" fill="#cbb382"/>')
    return t.svg()


def cookie():
    t = Tile("#ff8fc3", 7)
    t.patches(10, "#ffa3cf", 40, 90)
    c = ["#ffe066", "#7de3f0", "#ffffff", "#9c7bf0", "#8be27a", "#ff5a7d"]
    for x, y in t.spots(56, 50):
        t.at(x, y, f'<path d="M-11,1.5 H11" stroke="#d9609a" stroke-width="12" stroke-linecap="round"/><path d="M-11,0 H11" stroke="{t.r.choice(c)}" stroke-width="9" stroke-linecap="round"/><path d="M-9,-2 H5" stroke="#fff" stroke-width="2.5" stroke-linecap="round" opacity=".7"/>', 1, t.r.uniform(0, 180))
    return t.svg()


def cake():
    t = Tile("#ffdf9c", 5)
    for x, y in t.spots(60, 44):
        t.add(f'<ellipse cx="{x:.0f}" cy="{y:.0f}" rx="{t.r.uniform(4, 9):.0f}" ry="{t.r.uniform(3, 5):.0f}" fill="#efc478"/>')
    for i in range(4):
        y = i * 128 + 40
        c, d = [("#ff6b8e", "#d9436b"), ("#fffaf0", "#e6d3ba")][i % 2]
        edge = " ".join(f"L{x},{y + 30 + math.sin(x / S * math.tau * 8 + i) * 5:.1f}" for x in range(S + 8, -9, -8))
        t.out.append(f'<path d="M-8,{y} H{S + 8} {edge} Z" fill="{d}"/><path d="M-8,{y} H{S + 8} V{y + 20} H-8 Z" fill="{c}"/><path d="M-8,{y + 5} H{S + 8}" stroke="#fff" stroke-width="4" opacity=".5"/>')
        for x in range(20, S, 90):
            if i % 2 == 0: t.add(f'<circle cx="{x + i * 20}" cy="{y + 14}" r="10" fill="#e33b5e"/><circle cx="{x + i * 20 - 3}" cy="{y + 11}" r="3" fill="#ffc0cf"/>')
    return t.svg()


def cap():
    t = Tile("#e8483f", 8)
    t.patches(10, "#d63a37", 50, 100)
    for x, y in t.spots(17, 96):
        w = t.r.uniform(16, 36)
        t.add(f'<ellipse cx="{x:.0f}" cy="{y + 4:.0f}" rx="{w + 3:.0f}" ry="{w * .8 + 3:.0f}" fill="#b52b2f"/><ellipse cx="{x:.0f}" cy="{y:.0f}" rx="{w:.0f}" ry="{w * .8:.0f}" fill="#fff0d8"/><path d="M{x - w * .2:.0f},{y + w * .7:.0f} a{w:.0f},{w * .8:.0f} 0 0 0 {w * 1.1:.0f},{-w * .75:.0f} a{w * 1.3:.0f},{w:.0f} 0 0 1 {-w * 1.1:.0f},{w * .75:.0f}" fill="#eccfae"/>')
    return t.svg()


def metal():
    t = Tile("#39425a", 9)
    for row in range(4):
        for col in range(4):
            x, y = col * 128, row * 128
            c = t.r.choice(["#7d8ba6", "#8895b0", "#73819c"])
            rivets = "".join(f'<circle cx="{x + a}" cy="{y + b + 2}" r="7" fill="#4a5570"/><circle cx="{x + a}" cy="{y + b}" r="6" fill="#b4c0d6"/>' for a in (18, 110) for b in (18, 110))
            t.add(f'<rect x="{x + 3}" y="{y + 3}" width="122" height="122" rx="6" fill="#58657f"/><rect x="{x + 3}" y="{y + 3}" width="118" height="116" rx="6" fill="{c}"/><path d="M{x + 30},{y + 10} H{x + 96}" stroke="#a9b6ce" stroke-width="5" stroke-linecap="round"/>{rivets}')
            if t.r.random() < 0.5: t.add(f'<path d="M{x + 44},{y + 84} l34,-34 M{x + 64},{y + 88} l18,-18" stroke="#a9b6ce" stroke-width="5" stroke-linecap="round"/>')
            else: t.add(f'<path d="M{x + 36},{y + 66} q20,-16 34,2 q14,12 24,-4 q4,30 -22,30 q-34,4 -36,-28 Z" fill="#9a6a55" opacity=".8"/>')
    return t.svg()


def cloud():
    t = Tile("#f2faff", 3)
    t.patches(9, "#e2f2fd", 40, 90)
    for x, y in t.spots(12, 110):
        t.at(x, y, '<path d="M-30,10 C-34,-14 -4,-20 2,-2 C6,-16 32,-14 28,6" fill="none" stroke="#c6e2f6" stroke-width="7" stroke-linecap="round"/>', t.r.uniform(0.7, 1.2), t.r.uniform(-15, 15))
    return t.svg()


def whale():
    t = Tile("#3f7cc4", 4)
    t.patches(10, "#386fb4", 50, 110)
    for x, y in t.spots(24, 76):
        w = t.r.uniform(6, 20)
        t.add(f'<ellipse cx="{x:.0f}" cy="{y:.0f}" rx="{w:.0f}" ry="{w * .7:.0f}" fill="#6ea6e2"/>')
    for x, y in t.spots(7, 150):
        t.at(x, y, '<circle r="15" fill="#e9dcc0" stroke="#2b568f" stroke-width="5"/><path d="M0,-13 V13 M-12,-5 L12,5 M-12,5 L12,-5" stroke="#b9a57e" stroke-width="4"/>', t.r.uniform(0.7, 1))
    return t.svg()


def scales():
    t = Tile("#1d7f74", 5)
    for row in range(17):
        for col in range(9):
            x, y = col * 64 + (32 if row % 2 else 0), row * 32
            c = t.r.choice(["#2fae96", "#38b9a0", "#29a08b"])
            t.out.append(f'<g transform="translate({x} {y - 16})"><path d="M-33,-10 A33,38 0 0 0 33,-10 Z" fill="#14655e"/><path d="M-29,-10 A29,32 0 0 0 29,-10 Z" fill="{c}"/><path d="M-18,-4 A20,20 0 0 0 -2,14" stroke="#7fe3cb" stroke-width="4.5" fill="none" stroke-linecap="round"/></g>')
    return t.svg()


def slab():
    t = Tile("#6a6078", 11)
    for x, y in t.spots(30, 68):
        t.rock(x, y, t.r.uniform(28, 46), ("#4c4359", "#7a6f8a", "#887d98"), 6, 0.28)
    runes = ['M-9,-14 V14 M-9,-6 L9,-14 M-9,4 L9,-4', 'M0,-14 V14 M-10,-4 L0,-14 L10,-4', 'M-9,14 V-14 L9,0 L-9,6', 'M-9,-14 L9,14 M9,-14 L-9,14', 'M0,-14 L10,0 L0,14 L-10,0 Z']
    for x, y in t.spots(8, 150):
        d = t.r.choice(runes)
        t.at(x, y, f'<path d="{d}" fill="none" stroke="#3a3146" stroke-width="12" stroke-linecap="round" stroke-linejoin="round"/><path d="{d}" fill="none" stroke="#ffab4a" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/>', 1.1, t.r.uniform(-15, 15))
    return t.svg()


SOILS = {"graveyard": graveyard, "swamp": swamp, "volcano": volcano, "ice": ice, "candy": candy, "desert": desert, "mushroom": mushroom, "sky": sky}
SECOND = {"brick": brick, "sandstone": sandstone, "wood": wood, "bone": bones, "cookie": cookie, "cake": cake, "cap": cap, "metal": metal, "cloud": cloud, "whale": whale, "scales": scales, "slab": slab}
