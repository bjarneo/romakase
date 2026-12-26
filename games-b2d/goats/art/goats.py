"""The eight teams. Each goat is made of parts, seen from the side, from the front and from the back."""
import math

from pen import INK, Sheet, at, curls, dot, line, path, shag, star, wool

NAMES = ["alp", "disco", "fjord", "punk", "astro", "nanny", "robo", "bat"]
LOOK = {
    # wool, its shade, its deep shade, face, face shade, muzzle, shirt, shirt shade, trim
    "alp": dict(wool="#fff7e8", shade="#ead8b8", deep="#cfb48c", face="#f7e3c4", dark="#d9b98e", nose="#ffd0bd", shirt="#f04444", shirt2="#b92336", trim="#ffffff", beard="#fff7e8", beard2="#dcc49c", iris="#ffb52e", ear="#e9cfa8"),
    "disco": dict(wool="#ff7ac6", shade="#db3f9c", deep="#a82a80", face="#8a5a44", dark="#673c30", nose="#c58a6c", shirt="#ffd23b", shirt2="#e09a16", trim="#ffffff", beard="#ff7ac6", beard2="#db3f9c", iris="#5b3fe0", ear="#a86d52"),
    "fjord": dict(wool="#f0a94e", shade="#cb7a2c", deep="#9c551d", face="#f8cf97", dark="#d99f61", nose="#ffc4a0", shirt="#3a78d8", shirt2="#2553a6", trim="#ffd23b", beard="#f08a35", beard2="#bd5a1c", iris="#4aa8ff", ear="#e2ae6f"),
    "punk": dict(wool="#4b4460", shade="#352f47", deep="#241f33", face="#b9b2cc", dark="#8b83a4", nose="#dccfe0", shirt="#e8325c", shirt2="#a31d42", trim="#1d1420", beard="#9cf03a", beard2="#5fb81e", iris="#8fe02e", ear="#9a92b3"),
    "astro": dict(wool="#f4f8ff", shade="#c3d0e8", deep="#93a4c6", face="#e0a878", dark="#b87c50", nose="#f7cdaa", shirt="#ff8a2b", shirt2="#d15f10", trim="#ffffff", beard="#a3653c", beard2="#7a4526", iris="#7b4a2a", ear="#cb9364"),
    "nanny": dict(wool="#e6dff2", shade="#bfb2da", deep="#9585ba", face="#f6e6e4", dark="#d8b9bd", nose="#ffc7cf", shirt="#25b8a0", shirt2="#138272", trim="#ff8fb8", beard="#ffffff", beard2="#c9bfe0", iris="#6aa5d8", ear="#e5cdd0"),
    "robo": dict(wool="#b5c8dc", shade="#8299b6", deep="#5c7192", face="#c9d8e8", dark="#92a8c2", nose="#93aac6", shirt="#ffc928", shirt2="#d8950c", trim="#2a2233", beard="#8299b6", beard2="#5c7192", iris="#22e0ff", ear="#92a8c2"),
    "bat": dict(wool="#6a4fa0", shade="#4a347a", deep="#33225a", face="#dcd3f2", dark="#a99bd0", nose="#f0d9ea", shirt="#2b1c3f", shirt2="#170d26", trim="#e8203c", beard="#33225a", beard2="#1f1339", iris="#ff2f4a", ear="#a99bd0"),
}


def horn(p, w0, w1, light, dark, ridges=0, w=4.5, s=None):
    """A horn along a curve. It is wide at its foot and thin at its end."""
    pts, n = [], 18
    for i in range(n + 1):
        t = i / n
        q = 1 - t
        x = q**3 * p[0][0] + 3 * q * q * t * p[1][0] + 3 * q * t * t * p[2][0] + t**3 * p[3][0]
        y = q**3 * p[0][1] + 3 * q * q * t * p[1][1] + 3 * q * t * t * p[2][1] + t**3 * p[3][1]
        pts.append((x, y))
    left, right, rib = [], [], ""
    for i, (x, y) in enumerate(pts):
        a, b = pts[max(0, i - 1)], pts[min(n, i + 1)]
        dx, dy = b[0] - a[0], b[1] - a[1]
        k = math.hypot(dx, dy) or 1
        nx, ny = -dy / k, dx / k
        r = (w0 + (w1 - w0) * (i / n) ** 1.25) / 2
        left.append((x + nx * r, y + ny * r))
        right.append((x - nx * r, y - ny * r))
        if ridges and 1 < i < n - 1 and i % max(1, round(n / ridges)) == 0:
            rib += line(f"M{x + nx * r:.1f},{y + ny * r:.1f} Q{x + dx * .8:.1f},{y + dy * .8:.1f} {x - nx * r:.1f},{y - ny * r:.1f}", dark, 3)
    d = "M" + "L".join(f"{x:.1f},{y:.1f}" for x, y in left + right[::-1]) + "Z"
    mid = "M" + "L".join(f"{x:.1f},{y:.1f}" for x, y in pts + right[::-1]) + "Z"
    return s.toon(d, light, path(mid, dark, more='opacity=".55"') + rib, w)


SKULL = "M-20,-8 C-31,-34 -22,-64 8,-66 C27,-67 38,-56 44,-43 C57,-34 70,-26 70,-11 C70,5 55,11 40,9 C27,9 15,16 2,13 C-10,12 -17,3 -20,-8 Z"
FRONT = "M-29,-42 C-32,-70 32,-70 29,-42 C27,-25 24,-18 25,-3 C24,18 -24,18 -25,-3 C-24,-18 -27,-25 -29,-42 Z"
BODY = (0, 0, 46, 27)


def shirt(s, c, d, inner):
    return s.toon(d, c["shirt"], inner, 4)


def body_parts(s, name, c):
    k = {"alp": 1, "disco": 2, "fjord": 3, "punk": 4, "nanny": 6}.get(name, 1)
    hl = f'<ellipse cx="-34" cy="-16" rx="9" ry="5" fill="#fff" opacity=".55" transform="rotate(-24 -34 -16)"/>'
    # ---------------------------------------------------------------- the side
    if name in ("alp", "fjord"):
        side = shag(0, 0, 45, 27, 20, 0.15, k, 0.34 if name == "fjord" else 0.24)
        front = shag(0, 0, 32, 30, 17, 0.15, k + 9, 0.26)
    elif name == "punk":
        side = shag(0, 0, 45, 27, 17, 0.26, k, 0.12)
        front = shag(0, 0, 32, 30, 15, 0.24, k + 9, 0.1)
    elif name in ("disco", "nanny"):
        n = 12 if name == "disco" else 17
        side = wool(0, 0, 44, 27, n, 0.34 if name == "disco" else 0.24, 0.2, k)
        front = wool(0, 0, 31, 30, n - 3, 0.32 if name == "disco" else 0.22, 0.4, k)
    elif name == "robo":
        side = "M-44,-28 L44,-30 C50,-30 53,-26 53,-20 L51,16 C50,24 46,27 40,27 L-40,27 C-47,27 -51,23 -51,17 L-52,-18 C-52,-25 -50,-28 -44,-28 Z"
        front = "M-26,-33 L26,-33 C34,-33 37,-29 37,-22 L36,18 C36,27 32,30 25,30 L-25,30 C-32,30 -36,27 -36,18 L-37,-22 C-37,-29 -34,-33 -26,-33 Z"
    else:
        side = "M-50,-2 C-54,-26 -30,-33 0,-32 C32,-34 54,-28 53,-2 C52,22 34,31 0,30 C-34,31 -48,20 -50,-2 Z"
        front = "M-36,0 C-39,-28 -22,-36 0,-36 C22,-36 39,-28 36,0 C37,24 22,33 0,33 C-22,33 -37,24 -36,0 Z"
    low = f'<path d="M-70,8 C-30,22 30,20 70,-4 L70,60 L-70,60 Z" fill="{c["shade"]}"/><path d="M-70,24 C-30,34 34,32 70,14 L70,60 L-70,60 Z" fill="{c["deep"]}"/>'
    if name in ("disco", "nanny"):
        inner = low + curls([(-40, -6), (-32, 10), (38, -8), (42, 8)], c["shade"]) + curls([(-36, 20), (36, 20)], c["deep"])
    elif name == "robo":
        rivets = "".join(dot(x, y, 2.6, fill=c["deep"]) + dot(x - .8, y - .8, 1.1) for x in (-44, 44) for y in (-20, 18))
        inner = low + line("M-28,-34 V34 M28,-34 V34", c["deep"], 3) + rivets
    elif name == "astro":
        inner = low + line("M-34,-40 C-30,-10 -30,10 -34,40 M36,-40 C32,-10 32,10 36,40", c["deep"], 3)
    else:
        inner = low + line("M-40,-8 L-44,0 M-34,4 L-39,13 M38,-10 L43,-2 M40,6 L45,13", c["shade"], 4)
    # The shirt is around the middle and a little thicker than the wool.
    sh = "M-27,-32 C-10,-37 12,-37 28,-33 C31,-12 31,12 27,33 C10,38 -12,38 -28,32 C-31,12 -31,-12 -27,-32 Z"
    base = f'<path d="M-50,10 C-10,22 20,18 50,2 L50,60 L-50,60 Z" fill="{c["shirt2"]}"/>'
    if name == "alp":
        mark = star(0, -4, 15, "#fff", INK, 0, 8, 0.55) + dot(0, -4, 5.5, fill="#ffd23b") + line("M-26,-26 C-10,-30 12,-30 27,-27 M-27,27 C-10,32 12,32 27,27", c["trim"], 4)
    elif name == "disco":
        mark = "".join(path(f"M{x},{y - 6} L{x + 5},{y} L{x},{y + 6} L{x - 5},{y} Z", "#fff6b8" if (i + j) % 2 else "#ff9e2b") for i, x in enumerate(range(-24, 30, 12)) for j, y in enumerate(range(-26, 36, 12))) + star(0, 0, 14, "#ff4fb0", INK, 3)
    elif name == "fjord":
        mark = line("M-40,-14 L-24,-22 L-10,-14 L4,-22 L18,-14 L34,-22", c["trim"], 4.5) + line("M-40,16 L-24,8 L-10,16 L4,8 L18,16 L34,8", c["trim"], 4.5) + dot(0, -3, 7, fill="#fff") + dot(0, -3, 3.4, fill="#d8323f")
    elif name == "punk":
        mark = line("M-16,-40 V40 M14,-40 V40", "#1d1420", 7) + line("M-40,-14 H40 M-40,14 H40", "#1d1420", 7) + line("M-3,-40 V40", "#ffe14a", 2.5) + line("M-40,0 H40", "#ffe14a", 2.5)
        mark += at(0, 0, path("M-11,-9 C-11,-20 11,-20 11,-9 C11,-3 7,-2 6,4 L-6,4 C-7,-2 -11,-3 -11,-9 Z", "#fff", INK, 3) + dot(-4.5, -8, 3, 3.6, INK) + dot(4.5, -8, 3, 3.6, INK))
    elif name == "astro":
        mark = path("M-40,-9 H40 V9 H-40 Z", "#fff") + path("M-40,3 H40 V9 H-40 Z", "#cfd9ec") + dot(0, 0, 11, fill="#3b4fc4", stroke=INK, w=3) + line("M-15,5 C-4,8 10,2 15,-6", "#ffd23b", 4)
    elif name == "nanny":
        mark = "".join(line(f"M-36,{y} l9,-7 l9,7 l9,-7 l9,7 l9,-7 l9,7 l9,-7 l9,7", col, 4) for y, col in ((-18, "#ff8fb8"), (-6, "#fff"), (8, "#ff8fb8"), (20, "#ffe08a")))
    elif name == "robo":
        mark = "".join(path(f"M{x},-40 L{x + 11},-40 L{x - 27},40 L{x - 38},40 Z", c["trim"]) for x in range(-30, 90, 24)) + dot(0, 0, 11, fill="#22e0ff", stroke=INK, w=4) + dot(-3, -4, 3.5)
    else:
        mark = path("M-30,20 C-10,30 14,30 32,18 L32,44 L-30,44 Z", c["trim"]) + path("M0,4 C-3,-2 -8,-2 -10,3 C-14,-1 -17,-9 -14,-13 C-10,-9 -6,-11 -4,-15 L0,-10 L4,-15 C6,-11 10,-9 14,-13 C17,-9 14,-1 10,3 C8,-2 3,-2 0,4 Z", "#e8203c")
    jersey = shirt(s, c, sh, base + mark + '<path d="M17,-40 C22,-10 20,20 14,42 L50,42 L50,-40 Z" fill="#1d1420" opacity=".13"/>')
    s.part(f"{name}_side", s.toon(side, c["wool"], inner, 5) + hl + jersey)

    # ---------------------------------------------------------------- from the front and from the back
    fl = f'<path d="M-50,10 C-20,26 20,26 50,6 L50,60 L-50,60 Z" fill="{c["shade"]}"/><path d="M-50,24 C-20,36 20,36 50,20 L50,60 L-50,60 Z" fill="{c["deep"]}"/>'
    if name in ("disco", "nanny"):
        fl += curls([(-22, -8), (20, -10), (0, 4), (-16, 14), (18, 14)], c["shade"])
    if name == "robo":
        fl += line("M-22,-20 H22 M-22,-10 H22 M-22,0 H22", c["deep"], 4) + dot(-28, -25, 2.6, fill=c["deep"]) + dot(28, -25, 2.6, fill=c["deep"])
    band = "M-37,-10 C-20,2 20,2 37,-10 C40,6 38,20 34,27 C14,36 -14,36 -34,27 C-38,20 -40,6 -37,-10 Z"
    s.part(f"{name}_front", s.toon(front, c["wool"], fl, 5) + shirt(s, c, band, f'<path d="M-50,16 C-10,28 20,26 50,8 L50,60 L-50,60 Z" fill="{c["shirt2"]}"/>' + line("M-38,-5 C-20,7 20,7 38,-5", c["trim"], 4)))
    back = f'<path d="M-50,14 C-20,28 20,28 50,10 L50,60 L-50,60 Z" fill="{c["shirt2"]}"/>' + line("M-32,-22 C-14,-30 14,-30 32,-22", c["trim"], 4)
    rump = "M-33,-20 C-15,-38 15,-38 33,-20 C40,-4 39,8 36,16 C16,2 -16,2 -36,16 C-39,8 -40,-4 -33,-20 Z"
    s.part(f"{name}_back", s.toon(front, c["wool"], fl, 5) + shirt(s, c, rump, back))


def tail_part(s, name, c):
    if name == "robo":
        t = line("M0,0 C10,-6 -12,-10 0,-16 C12,-20 -10,-26 0,-30", INK, 11) + line("M0,0 C10,-6 -12,-10 0,-16 C12,-20 -10,-26 0,-30", "#dfe9f5", 5) + dot(0, -35, 7, fill="#ff4d4d", stroke=INK, w=4)
    elif name == "astro":
        t = s.toon("M-7,4 C-9,-10 -8,-20 0,-26 C8,-20 9,-10 7,4 Z", c["wool"], path("M1,-30 L12,-30 L12,6 L2,6 Z", c["shade"]), 4.5) + dot(0, -27, 6, fill=c["shirt"], stroke=INK, w=4)
    elif name in ("disco", "nanny"):
        t = s.toon(wool(0, -13, 11, 13, 8, .3, .3, 3), c["wool"], path("M2,-40 L30,-40 L30,10 L0,10 Z", c["shade"]), 4.5)
    elif name == "bat":
        t = s.toon("M-6,3 C-8,-14 -4,-24 -14,-32 C2,-34 14,-22 7,3 Z", c["wool"], path("M2,-40 L30,-40 L30,10 L2,10 Z", c["shade"]), 4.5)
    else:
        t = s.toon("M-7,4 C-13,-8 -14,-18 -10,-27 L-4,-20 L0,-33 L4,-20 L11,-25 C13,-14 12,-6 7,4 Z", c["wool"], path("M2,-40 L30,-40 L30,10 L0,10 Z", c["shade"]), 4.5)
    s.part(f"{name}_tail", t)


def ear_part(s, name, c):
    """It points to the left. Its root is at the right."""
    if name == "bat":
        t = s.toon("M4,-9 C-10,-16 -26,-24 -44,-24 C-40,-18 -42,-14 -38,-10 C-34,-10 -32,-4 -28,0 C-22,0 -18,6 -12,8 C-4,8 3,6 4,-9 Z", c["face"], path("M2,-4 C-12,-10 -24,-17 -36,-19 C-30,-8 -18,3 -8,4 Z", "#ff9ab0"), 4.5)
    elif name == "robo":
        t = s.toon("M4,-8 L-8,-13 L-30,-10 L-30,6 L-8,10 L4,7 Z", c["face"], path("M4,2 L-34,-1 L-34,14 L4,14 Z", c["dark"]) + dot(-20, -2, 3.4, fill="#22e0ff"), 4.5)
    else:
        t = s.toon("M5,-7 C-8,-17 -30,-15 -42,0 C-32,13 -12,14 4,7 Z", c["ear"], path("M2,-2 C-10,-8 -24,-7 -33,1 C-24,7 -12,7 0,4 Z", "#ff9aa8"), 4.5)
    s.part(f"{name}_ear", t)


def beard_part(s, name, c):
    sh = path("M3,-10 C6,10 4,30 0,60 L40,60 L40,-10 Z", c["beard2"])
    d = {
        "alp": "M-11,-3 C-15,14 -8,22 -9,34 C-3,30 -2,36 2,42 C5,34 8,32 11,30 C10,20 16,10 12,-3 Z",
        "disco": wool(0, 12, 12, 12, 9, 0.35, 0.2, 5),
        "fjord": "M-13,-3 C-17,8 -13,14 -10,16 C-14,22 -12,28 -8,30 C-10,36 -6,42 0,48 C6,42 10,36 8,30 C12,28 14,22 10,16 C13,14 17,8 13,-3 Z",
        "punk": "M-10,-3 L-13,18 L-6,13 L-4,34 L2,16 L8,28 L12,-3 Z",
        "astro": "M-9,-3 C-12,12 -6,20 0,24 C6,20 12,12 9,-3 Z",
        "nanny": "M-10,-3 C-14,8 -12,20 -4,26 C-6,32 4,34 5,27 C13,20 14,8 10,-3 Z",
        "robo": "M-8,-4 L-8,8 L-4,12 L-4,26 L5,26 L5,12 L9,8 L9,-4 Z",
        "bat": "M-9,-3 C-10,10 -4,20 1,33 C6,20 11,10 9,-3 Z",
    }[name]
    more = ""
    if name == "fjord":
        more = path("M-9,14 H9 V19 H-9 Z", "#ffd23b", INK, 3) + path("M-7,29 H7 V34 H-7 Z", "#ffd23b", INK, 3)
    s.part(f"{name}_beard", s.toon(d, c["beard"], sh, 4.5) + more)


def heads(s, name, c):
    face = f'<path d="M-30,-6 C-6,8 30,2 74,-14 L74,40 L-30,40 Z" fill="{c["dark"]}" opacity=".8"/>'
    muzzle = dot(55, -9, 24, 19, c["nose"], more='transform="rotate(24 55 -9)"')
    nostril = dot(62, -17, 3.4, 4.6, INK, more='transform="rotate(20 62 -17)"') + dot(51, -20, 2.8, 4, INK, more='transform="rotate(20 51 -20)"')
    smile = line("M66,-4 C58,4 46,4 38,-3 C35,-6 34,-8 34,-11", INK, 4)
    blaze = ""
    if name in ("alp", "astro", "nanny"):
        blaze = path("M18,-70 C34,-60 44,-46 60,-34 L44,-28 C34,-42 24,-52 12,-60 Z", "#fff", more='opacity=".75"')
    if name == "robo":
        muzzle = path("M34,-40 L80,-40 L80,20 L38,20 Z", c["nose"]) + line("M36,-42 L39,14", c["deep"], 3.5)
        smile = path("M44,-6 H68 V3 H44 Z", "#2a3550", INK, 3) + line("M50,-6 V3 M56,-6 V3 M62,-6 V3", "#22e0ff", 2.5)
        nostril = dot(56, -20, 2.8, fill=INK) + dot(64, -18, 2.8, fill=INK)
    blush = dot(20, -8, 9, 5.5, "#ff6f86", more='opacity=".45"') if name not in ("robo",) else ""
    skull = SKULL if name != "robo" else "M-20,-6 L-24,-50 C-24,-60 -18,-66 -8,-66 L22,-68 C32,-68 38,-62 40,-52 L44,-40 L64,-32 C70,-29 73,-24 73,-18 L71,2 C70,9 66,12 59,12 L4,14 C-10,14 -18,8 -20,-6 Z"
    side = s.toon(skull, c["face"], face + blaze + muzzle, 5) + smile + nostril + blush
    fside = f'<path d="M-40,4 C-10,18 16,14 40,-4 L40,40 L-40,40 Z" fill="{c["dark"]}" opacity=".7"/>'
    fm = dot(0, -2, 23, 16, c["nose"])
    if name == "robo":
        fm = path("M-40,-14 H40 V40 H-40 Z", c["nose"]) + line("M-40,-14 H40", c["deep"], 3.5)
        fmouth = path("M-14,0 H14 V9 H-14 Z", "#2a3550", INK, 3) + line("M-7,0 V9 M0,0 V9 M7,0 V9", "#22e0ff", 2.5)
    else:
        fmouth = line("M-13,2 C-8,9 -2,8 0,3 C2,8 8,9 13,2", INK, 4)
    fn = dot(-8, -8, 3, 4.2, INK, more='transform="rotate(16 -8 -8)"') + dot(8, -8, 3, 4.2, INK, more='transform="rotate(-16 8 -8)"')
    fr = FRONT if name != "robo" else "M-27,-62 H27 C32,-62 34,-58 33,-52 L27,6 C26,12 23,14 18,14 H-18 C-23,14 -26,12 -27,6 L-33,-52 C-34,-58 -32,-62 -27,-62 Z"
    front = s.toon(fr, c["face"], fside + (path("M-7,-80 H7 L5,-14 H-5 Z", "#fff", more='opacity=".7"') if blaze else "") + fm, 5) + fmouth + fn
    if name != "robo":
        front += dot(-21, -20, 7, 4.5, "#ff6f86", more='opacity=".45"') + dot(21, -20, 7, 4.5, "#ff6f86", more='opacity=".45"')
    hb = wool(0, -34, 27, 27, 10, .16, .3, 7) if name in ("disco", "nanny") else (fr if name == "robo" else shag(0, -30, 28, 30, 15, 0.12, 5, 0.2))
    hc = c["wool"] if name not in ("astro",) else c["beard"]
    hs = c["shade"] if name not in ("astro",) else c["beard2"]
    back = s.toon(hb, hc, path("M-50,-20 C-20,-4 20,-6 50,-28 L50,40 L-50,40 Z", hs), 5)

    # What is behind the head, and what is on it, for the side, the front and the back.
    B = {"side": "", "front": "", "back": ""}
    A = {"side": "", "front": "", "back": ""}
    tuft = s.toon("M-12,-52 C-14,-64 -6,-74 4,-74 C14,-78 28,-70 30,-60 C24,-60 22,-54 16,-50 C10,-56 6,-50 2,-46 C-2,-52 -8,-46 -12,-52 Z", c["wool"], path("M-14,-54 C0,-52 16,-58 34,-66 L34,-40 L-14,-40 Z", c["shade"]), 4)
    ftuft = s.toon("M-20,-54 C-20,-70 -8,-74 0,-73 C10,-75 21,-68 20,-54 C14,-58 10,-50 6,-46 C2,-54 -3,-50 -6,-45 C-9,-52 -14,-57 -20,-54 Z", c["wool"], path("M2,-80 L30,-80 L30,-40 L4,-40 Z", c["shade"]), 4)
    if name == "alp":
        lt, dk = "#c79a63", "#7f5a34"
        B["side"] = horn([(20, -56), (24, -96), (-14, -112), (-40, -88)], 16, 4, "#a87c4a", "#6b4826", 6, s=s)
        A["side"] = horn([(4, -56), (4, -104), (-44, -112), (-62, -72)], 20, 5, lt, dk, 7, s=s) + tuft
        for v in ("front", "back"):
            B[v] = horn([(-13, -54), (-18, -98), (-52, -104), (-62, -70)], 18, 5, lt, dk, 7, s=s) + horn([(13, -54), (18, -98), (52, -104), (62, -70)], 18, 5, lt, dk, 7, s=s)
        A["front"] = ftuft
        # A small flower behind the ear.
        A["side"] += at(-10, -56, star(0, 0, 11, "#fff", INK, 3, 7, .55) + dot(0, 0, 4, fill="#ffd23b"))
        A["front"] += at(22, -60, star(0, 0, 10, "#fff", INK, 3, 7, .55) + dot(0, 0, 4, fill="#ffd23b"))
    elif name == "disco":
        lt, dk = "#ffe28a", "#e0a02a"
        B["side"] = horn([(20, -70), (24, -94), (34, -104), (46, -104)], 12, 3, lt, dk, 0, s=s)
        A["side"] = s.toon(wool(0, -74, 32, 25, 12, .3, .1, 11), c["wool"], path("M-50,-70 C-20,-54 20,-60 50,-84 L50,-30 L-50,-30 Z", c["shade"]) + curls([(-16, -84), (4, -90), (16, -76), (-8, -70)], c["shade"]), 5)
        A["side"] += horn([(-2, -92), (0, -112), (12, -120), (24, -120)], 13, 3, lt, dk, 0, s=s) + dot(-16, -92, 7, 4, "#fff", more='opacity=".7" transform="rotate(-30 -16 -92)"')
        puff = s.toon(wool(0, -72, 40, 25, 14, .28, .1, 12), c["wool"], path("M-60,-70 C-20,-54 20,-60 60,-84 L60,-30 L-60,-30 Z", c["shade"]) + curls([(-22, -80), (0, -88), (22, -78), (-8, -70), (12, -68)], c["shade"]), 5)
        hh = horn([(-20, -88), (-24, -106), (-34, -114), (-44, -112)], 13, 3, lt, dk, 0, s=s) + horn([(20, -88), (24, -106), (34, -114), (44, -112)], 13, 3, lt, dk, 0, s=s)
        A["front"] = puff + hh
        A["back"] = puff + hh
    elif name == "fjord":
        lt, dk = "#fff4d8", "#d9bd88"
        steel = path("M10,-110 L70,-110 L70,-30 L22,-30 Z", "#8495b0")
        B["side"] = horn([(26, -72), (46, -84), (48, -102), (40, -114)], 17, 3, lt, dk, 0, s=s)
        cap = s.toon("M-26,-48 C-30,-84 -8,-98 10,-97 C30,-96 42,-78 40,-54 C22,-62 -4,-60 -26,-48 Z", "#b9c7dc", steel + line("M6,-100 C10,-84 10,-70 8,-56", "#ffd23b", 7), 5)
        rim = s.toon("M-30,-52 C-6,-66 22,-68 43,-59 L42,-48 C22,-57 -6,-55 -28,-41 Z", "#ffd23b", path("M-40,-44 C-6,-56 22,-58 50,-50 L50,-40 L-40,-36 Z", "#d9951c"), 4)
        A["side"] = cap + horn([(-14, -74), (-44, -84), (-50, -106), (-38, -122)], 20, 3, lt, dk, 0, s=s) + dot(-13, -74, 9, 9, "#ffd23b", INK, 4) + rim
        fcap = s.toon("M-34,-46 C-36,-86 -18,-98 0,-98 C18,-98 36,-86 34,-46 C18,-56 -18,-56 -34,-46 Z", "#b9c7dc", path("M8,-110 L60,-110 L60,-30 L18,-30 Z", "#8495b0") + line("M0,-100 V-50", "#ffd23b", 8), 5)
        frim = s.toon("M-37,-52 C-18,-64 18,-64 37,-52 L36,-41 C18,-52 -18,-52 -36,-41 Z", "#ffd23b", path("M-40,-44 C-18,-54 18,-54 40,-44 L40,-36 L-40,-36 Z", "#d9951c"), 4)
        hh = horn([(-28, -70), (-58, -76), (-66, -98), (-54, -118)], 20, 3, lt, dk, 0, s=s) + horn([(28, -70), (58, -76), (66, -98), (54, -118)], 20, 3, lt, dk, 0, s=s)
        A["front"] = hh + fcap + frim
        A["back"] = hh + fcap + frim
    elif name == "punk":
        lt, dk = "#6d647f", "#39324a"
        B["side"] = horn([(22, -60), (30, -80), (36, -94), (34, -108)], 13, 2, lt, dk, 4, s=s)
        spikes = "M-30,-34 L-52,-52 L-32,-54 L-46,-82 L-24,-72 L-26,-108 L-4,-82 L6,-116 L18,-82 L36,-100 L36,-62 C20,-68 -8,-66 -18,-34 Z"
        A["side"] = s.toon(spikes, "#a4f53d", path("M-60,-40 L-30,-60 L-10,-70 L10,-72 L40,-72 L40,-30 L-40,-20 Z", "#5fb81e"), 5) + horn([(2, -58), (0, -80), (4, -98), (-4, -114)], 15, 2, lt, dk, 4, s=s)
        A["side"] += dot(-12, -36, 5, 5, "none", INK, 8) + dot(-12, -36, 5, 5, "none", "#ffd23b", 4)
        fsp = s.toon("M-9,-50 L-13,-84 L-6,-80 L0,-122 L6,-80 L13,-84 L9,-50 Z", "#a4f53d", path("M2,-130 L30,-130 L30,-40 L4,-40 Z", "#5fb81e"), 5)
        hh = horn([(-19, -56), (-26, -78), (-30, -92), (-26, -108)], 15, 2, lt, dk, 4, s=s) + horn([(19, -56), (26, -78), (30, -92), (26, -108)], 15, 2, lt, dk, 4, s=s)
        A["front"] = fsp + hh + line("M-4,-4 C-4,4 4,4 4,-4", INK, 7) + line("M-4,-4 C-4,4 4,4 4,-4", "#ffd23b", 3.5)
        A["back"] = hh + s.toon("M-9,-20 L-14,-50 L-9,-52 L-13,-84 L-6,-80 L0,-122 L6,-80 L13,-84 L9,-52 L14,-50 L9,-20 Z", "#a4f53d", path("M2,-130 L30,-130 L30,0 L4,0 Z", "#5fb81e"), 5)
    elif name == "astro":
        lt, dk = "#d9b98a", "#9c7647"
        B["side"] = horn([(18, -58), (22, -74), (18, -82), (8, -86)], 12, 3, lt, dk, 3, s=s)
        A["side"] = horn([(4, -58), (4, -78), (-6, -84), (-16, -82)], 14, 3, lt, dk, 3, s=s) + s.toon("M-10,-52 C-10,-64 0,-70 10,-68 C20,-70 28,-62 28,-56 C20,-58 14,-52 10,-50 C4,-56 -2,-48 -10,-52 Z", c["beard"], "", 4)
        hh = horn([(-12, -56), (-16, -76), (-26, -80), (-32, -76)], 13, 3, lt, dk, 3, s=s) + horn([(12, -56), (16, -76), (26, -80), (32, -76)], 13, 3, lt, dk, 3, s=s)
        A["front"] = hh + s.toon("M-16,-54 C-16,-66 -6,-70 0,-69 C8,-70 17,-65 16,-54 C10,-58 6,-52 0,-50 C-5,-54 -10,-57 -16,-54 Z", c["beard"], "", 4)
        A["back"] = hh
    elif name == "nanny":
        lt, dk = "#efe0c8", "#c3a987"
        bun = s.toon(wool(-12, -86, 17, 14, 9, .25, .2, 4), "#cfc4e6", path("M-40,-84 L20,-90 L20,-60 L-40,-60 Z", "#a798cc"), 5)
        needles = line("M-40,-106 L14,-72 M-36,-68 L16,-100", INK, 9) + line("M-40,-106 L14,-72", "#ff8fb8", 4.5) + line("M-36,-68 L16,-100", "#ffd23b", 4.5) + dot(-40, -106, 4.5, fill="#ff8fb8", stroke=INK, w=3) + dot(16, -100, 4.5, fill="#ffd23b", stroke=INK, w=3)
        B["side"] = needles + bun + horn([(22, -60), (30, -76), (38, -78), (42, -72)], 11, 4, lt, dk, 3, s=s)
        A["side"] = horn([(2, -60), (2, -80), (-20, -84), (-24, -66)], 13, 4, lt, dk, 4, s=s) + s.toon(wool(6, -62, 22, 10, 9, .35, .1, 6), "#cfc4e6", path("M-30,-60 L40,-66 L40,-40 L-30,-40 Z", "#a798cc"), 4)
        fb = s.toon(wool(0, -88, 18, 14, 9, .25, .2, 4), "#cfc4e6", path("M-40,-84 L30,-90 L30,-60 L-40,-60 Z", "#a798cc"), 5)
        fnd = line("M-28,-108 L24,-74 M28,-108 L-24,-74", INK, 9) + line("M-28,-108 L24,-74", "#ff8fb8", 4.5) + line("M28,-108 L-24,-74", "#ffd23b", 4.5) + dot(-28, -108, 4.5, fill="#ff8fb8", stroke=INK, w=3) + dot(28, -108, 4.5, fill="#ffd23b", stroke=INK, w=3)
        hh = horn([(-20, -58), (-26, -78), (-46, -76), (-44, -60)], 13, 4, lt, dk, 4, s=s) + horn([(20, -58), (26, -78), (46, -76), (44, -60)], 13, 4, lt, dk, 4, s=s)
        B["front"] = fnd + fb + hh
        A["front"] = s.toon(wool(0, -62, 24, 9, 9, .4, .1, 6), "#cfc4e6", path("M-40,-60 L40,-62 L40,-40 L-40,-40 Z", "#a798cc"), 4)
        B["back"] = hh
        A["back"] = fnd + fb
    elif name == "robo":
        def rod(x0, y0, x1, y1, r):
            return line(f"M{x0},{y0} L{x1},{y1}", INK, 11) + line(f"M{x0},{y0} L{x1},{y1}", "#dfe9f5", 5) + dot(x1, y1, r, fill="#ff4d4d", stroke=INK, w=5) + dot(x1 - 3, y1 - 3, 2.6)
        def coil(x, d):
            return s.toon(f"M{x - 9},-62 L{x - 9 + d},-74 L{x + 9 + d},-74 L{x + 9},-62 Z", "#8299b6", "", 4)
        B["side"] = rod(24, -64, 36, -98, 8)
        A["side"] = rod(-6, -64, -22, -106, 9) + coil(-5, -2) + dot(-12, -44, 3, fill=c["deep"]) + dot(-14, -10, 3, fill=c["deep"]) + line("M-16,-58 L10,-60", "#fff", 5, 'opacity=".7"')
        both = rod(-18, -60, -32, -102, 9) + rod(18, -60, 32, -102, 9)
        B["front"] = both
        B["back"] = both
        A["front"] = line("M-20,-55 H4", "#fff", 5, 'opacity=".7"')
        A["back"] = path("M-16,-44 H16 V-20 H-16 Z", c["deep"], INK, 4) + line("M-10,-38 H10 M-10,-32 H10 M-10,-26 H10", INK, 3)
    else:
        lt, dk = "#8a2a44", "#4d1226"
        B["side"] = horn([(22, -60), (34, -78), (28, -96), (14, -104)], 13, 2, lt, dk, 4, s=s)
        A["side"] = horn([(0, -60), (-2, -86), (-14, -100), (-30, -102)], 16, 2, lt, dk, 5, s=s) + s.toon("M-24,-40 C-28,-62 -6,-74 10,-72 C28,-72 40,-60 43,-46 C34,-54 30,-50 24,-40 C18,-52 6,-54 -6,-42 C-12,-46 -18,-40 -24,-40 Z", "#33225a", path("M-30,-46 C0,-56 20,-56 46,-50 L46,-30 L-30,-30 Z", "#1f1339"), 4) + line("M-6,-62 C2,-66 10,-66 16,-65", "#7f68b8", 4.5)
        hh = horn([(-16, -60), (-18, -86), (-34, -96), (-46, -92)], 15, 2, lt, dk, 5, s=s) + horn([(16, -60), (18, -86), (34, -96), (46, -92)], 15, 2, lt, dk, 5, s=s)
        A["front"] = hh + s.toon("M-30,-40 C-34,-72 -12,-74 0,-73 C12,-74 34,-72 30,-40 C22,-54 10,-54 0,-38 C-10,-54 -22,-54 -30,-40 Z", "#33225a", path("M0,-80 L40,-80 L40,-30 L4,-30 Z", "#1f1339"), 4)
        A["back"] = hh
        A["side"] += path("M44,4 L48,14 L52,4 Z", "#fff", INK, 2.6) + path("M57,3 L60,11 L64,1 Z", "#fff", INK, 2.6)
        A["front"] += path("M-11,5 L-8,14 L-4,6 Z", "#fff", INK, 2.6) + path("M11,5 L8,14 L4,6 Z", "#fff", INK, 2.6)
    s.part(f"{name}_head", B["side"] + side + A["side"])
    s.part(f"{name}_face", B["front"] + front + A["front"])
    s.part(f"{name}_nape", B["back"] + back + A["back"])


def extras(s):
    """What some teams wear over the eyes and around the neck."""
    lens = '<path d="{}" fill="#5b3fe0" fill-opacity=".30" stroke="#1d1420" stroke-width="10" stroke-linejoin="round"/><path d="{}" fill="none" stroke="#ffd23b" stroke-width="4.5" stroke-linejoin="round"/>'

    def st(x, y, r):
        p = []
        for i in range(10):
            a = math.radians(-90 + i * 36)
            k = r if i % 2 == 0 else r * .62
            p.append(f"{x + k * math.cos(a):.1f},{y + k * math.sin(a):.1f}")
        d = "M" + "L".join(p) + "Z"
        return lens.format(d, d)

    s.part("disco_over", st(37, -44, 19) + st(13, -38, 24))
    s.part("disco_overface", st(-16, -38, 23) + st(16, -38, 23))

    def glass(x, y, r):
        return dot(x, y, r, fill="#dff4ff", stroke=INK, w=9, more='fill-opacity=".25"') + dot(x, y, r, fill="none", stroke="#ff8fb8", w=4) + line(f"M{x - r * .5},{y - r * .1} L{x - r * .1},{y - r * .5}", "#fff", 3.5)

    s.part("nanny_over", line("M22,-42 L28,-44", INK, 6) + line("M-4,-40 L-18,-46", INK, 6) + glass(37, -44, 14) + glass(13, -38, 18))
    s.part("nanny_overface", line("M-4,-40 L4,-40", INK, 6) + glass(-16, -38, 17) + glass(16, -38, 17))

    def bubble(x, y, r):
        return (dot(x, y, r, fill="#bfeaff", stroke=INK, w=5, more='fill-opacity=".22"') + dot(x, y, r - 4, fill="none", stroke="#ffffff", w=3.5, more='stroke-opacity=".55"')
                + line(f"M{x - r * .66},{y - r * .12} C{x - r * .62},{y - r * .5} {x - r * .4},{y - r * .7} {x - r * .1},{y - r * .76}", "#fff", 8, 'opacity=".95"') + dot(x - r * .7, y + r * .12, 4.5)
                + line(f"M{x + r * .5},{y + r * .6} C{x + r * .7},{y + r * .4} {x + r * .78},{y + r * .1} {x + r * .74},{y - r * .12}", "#fff", 4, 'opacity=".6"'))

    s.part("astro_over", bubble(18, -34, 66), (0, 0))
    s.part("astro_overface", bubble(0, -34, 58), (0, 0))
    # Around the neck. The pivot is the middle of the neck.
    s.part("alp_neck", line("M-17,-4 C-8,4 8,4 17,-4", INK, 12) + line("M-17,-4 C-8,4 8,4 17,-4", "#8a4b2a", 6) + s.toon("M-9,6 C-9,-3 9,-3 9,6 L13,22 C6,26 -6,26 -13,22 Z", "#ffc93b", path("M2,-6 L20,-6 L20,30 L5,30 Z", "#d9951c") + line("M-5,6 L-7,16", "#fff", 3.5), 4) + dot(0, 26, 4, fill="#8a4b2a", stroke=INK, w=3))
    s.part("disco_neck", line("M-18,-6 C-10,12 10,12 18,-6", INK, 11) + line("M-18,-6 C-10,12 10,12 18,-6", "#ffd23b", 5) + star(0, 14, 13, "#ffd23b", INK, 4))
    s.part("fjord_neck", s.toon(shag(0, 2, 25, 10, 14, .3, 4, .5), "#8a5a34", path("M-40,4 C-10,12 10,12 40,0 L40,30 L-40,30 Z", "#5f3a1f"), 4) + dot(0, 6, 7, fill="#ffd23b", stroke=INK, w=4))
    s.part("punk_neck", line("M-19,-2 C-8,6 8,6 19,-2", INK, 17) + line("M-19,-2 C-8,6 8,6 19,-2", "#3a3247", 9) + "".join(path(f"M{x - 5},{y} L{x},{y + 14} L{x + 5},{y} Z", "#e4e9f2", INK, 3) for x, y in ((-15, 2), (-5, 5), (5, 5), (15, 2))))
    s.part("astro_neck", s.toon("M-24,-7 C-8,2 8,2 24,-7 L25,5 C8,14 -8,14 -25,5 Z", "#dfe8f7", path("M2,-10 L40,-10 L40,20 L2,20 Z", "#9fb0d0"), 4) + dot(-9, 5, 3, fill="#ff4d4d") + dot(0, 6, 3, fill="#5fe06a"))
    s.part("nanny_neck", "".join(dot(x, y, 5.4, fill="#fff", stroke=INK, w=3.4) for x, y in ((-18, -4), (-10, 3), (0, 6), (10, 3), (18, -4))))
    s.part("robo_neck", line("M-16,-3 H16 M-16,5 H16", INK, 11) + line("M-16,-3 H16 M-16,5 H16", "#dfe9f5", 4.5))
    s.part("bat_neck", s.toon("M-34,-26 C-26,-10 -14,-2 0,2 C14,-2 26,-10 34,-26 C36,-6 24,14 0,20 C-24,14 -36,-6 -34,-26 Z", "#e8203c", path("M-40,2 C-10,16 10,16 40,-2 L40,30 L-40,30 Z", "#a31029"), 4.5) + dot(0, 12, 6, fill="#ffd23b", stroke=INK, w=4))
    # The cape flies behind the vampire.
    s.part("bat_cape", s.toon("M6,-22 C-20,-34 -52,-34 -84,-14 C-76,-8 -80,0 -88,8 C-74,8 -72,16 -76,28 C-60,20 -52,24 -50,36 C-34,22 -12,24 6,18 Z", "#2b1c3f", path("M10,2 C-20,-4 -50,0 -90,14 L-90,60 L10,60 Z", "#e8203c"), 5), (0, 0))


def eyes(s):
    s.part("eye", dot(0, 0, 14.5, 16, "#fff", INK, 5) + path("M10,-10 C15,-2 14,8 4,13 C9,6 11,-2 10,-10 Z", "#d5dcec"))
    s.part("eye_robo", s.toon("M-12,-13 H12 C15,-13 16,-11 16,-8 V9 C16,12 15,13 12,13 H-12 C-15,13 -16,12 -16,9 V-8 C-16,-11 -15,-13 -12,-13 Z", "#14304a", line("M-20,-6 H20 M-20,2 H20 M-20,10 H20", "#1d4566", 2.5), 4))
    for name in NAMES:
        c = LOOK[name]
        if name == "robo":
            s.part(f"{name}_pupil", dot(0, 0, 8.5, 6.5, "#22e0ff") + dot(0, 0, 5, 3.4, "#d8fbff"))
        else:
            s.part(f"{name}_pupil", dot(0, 0, 8.6, 8.8, c["iris"], INK, 2.6) + path("M-6,-2.8 C-3,-4 3,-4 6,-2.8 C7.4,0 7.4,0 6,2.8 C3,4 -3,4 -6,2.8 C-7.4,0 -7.4,0 -6,-2.8 Z", INK) + dot(-2.8, -4.2, 2.8))
        s.part(f"{name}_lid", s.toon("M-15,2 C-15,-22 15,-22 15,2 C6,-3 -6,-3 -15,2 Z", c["face"], "", 0) + line("M-15,2 C-6,-3 6,-3 15,2", INK, 5))
    s.part("eye_shut", line("M-13,3 C-6,-7 6,-7 13,3", INK, 6))
    s.part("eye_dizzy", dot(0, 0, 14.5, 16, "#fff", INK, 5) + line("M0,0 C3,-4 7,-1 5,4 C2,9 -7,7 -8,0 C-9,-8 2,-12 9,-7", INK, 3.4))
    s.part("eye_x", line("M-10,-10 L10,10 M10,-10 L-10,10", INK, 8))
    s.part("eye_glad", line("M-12,4 C-9,-9 9,-9 12,4", INK, 6.5))
    s.part("eye_heart", path("M0,14 C-20,0 -16,-16 -7,-14 C-3,-13 0,-9 0,-6 C0,-9 3,-13 7,-14 C16,-16 20,0 0,14 Z", "#ff3d6a", INK, 4.5) + dot(-6, -6, 3))
    s.part("brow", line("M-14,-5 L13,6", INK, 9))
    s.part("tongue", s.toon("M-7,-2 C-9,12 -8,24 0,25 C8,24 9,12 7,-2 Z", "#ff6f92", line("M0,2 V16", "#d63f68", 3.2), 4))
    s.part("mouth", s.toon("M-15,-5 C-6,1 6,1 15,-6 C17,8 8,18 -1,17 C-10,16 -17,7 -15,-5 Z", "#7a1836", dot(1, 15, 10, 8, "#ff6f92"), 4))
    s.part("grit", s.toon("M-15,-6 C-6,-2 8,-3 15,-7 L14,5 C6,9 -8,9 -14,5 Z", "#fff", line("M-6,-8 V12 M3,-8 V12 M10,-8 V12", INK, 3), 4))


def sheets():
    # The sheet makes 2 pixels for a unit. A goat has 1.0 to 1.5 on a large screen, so 1.6 is enough.
    for name in NAMES:
        s = Sheet(f"g_{name}", (-110, -140, 220, 220), 0.85)
        body_parts(s, name, LOOK[name])
        heads(s, name, LOOK[name])
        tail_part(s, name, LOOK[name])
        ear_part(s, name, LOOK[name])
        beard_part(s, name, LOOK[name])
        yield s
    s = Sheet("g_more", (-110, -140, 220, 220), 0.85)
    extras(s)
    eyes(s)
    yield s
