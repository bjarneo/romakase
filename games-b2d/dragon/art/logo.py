"""The logo: letters of fire, and letters like icing. Each letter is one part, so that it can hop."""
from pathlib import Path

from letters import Font
from pen import INK, Sheet, at, bumps, dot, line, oval, path, star


def letter(s, name, d, w, base, shade, hi, inner=""):
    """One letter with a thick edge, a darker lower half and a light upper edge. Its pivot is its foot in the middle."""
    body = f'<g transform="translate({-w / 2:.1f} 0)">'
    body += path(d, INK, INK, 21) + f'<g transform="translate(0 7)">{path(d, INK, INK, 21)}</g>'
    body += path(d, shade, shade, 5)
    s.n += 1
    c = f"{s.name}{s.n}"
    s.defs.append(f'<clipPath id="{c}"><path d="{d}"/></clipPath>')
    body += path(d, base) + f'<g clip-path="url(#{c})">{path(d, shade)}<g transform="translate(-4 -6)">{path(d, base)}</g>{inner}<g>{path(d, "none", hi, 7, "opacity=\".9\"")}</g><g transform="translate(5 6)">{path(d, base)}</g>{inner}</g></g>'
    s.part(name, body, (0, 0))


def sheets():
    f = Font(Path(__file__).parent.parent / "data/font.ttf")
    s = Sheet("logo", (-110, -150, 220, 200), 0.68)
    for i, ch in enumerate("Dragon"):
        d, w = f.path(ch, 150)
        fire = path("M-20,-46 C10,-62 26,-30 48,-46 C66,-60 84,-28 106,-46 C124,-58 140,-34 170,-46 V30 H-20 Z", "#ff8a24") + path("M-20,-22 C6,-36 24,-8 46,-20 C66,-32 86,-6 108,-20 C126,-30 144,-10 170,-20 V30 H-20 Z", "#f4511e")
        letter(s, f"a{i}", d, w, "#ffc53a", "#ff8a24", "#fff3b0", fire)
        s.part(f"wa{i}", f'<rect x="0" y="0" width="{w:.1f}" height="4" fill="#fff"/>')
    for i, ch in enumerate("Kitchen"):
        d, w = f.path(ch, 112)
        letter(s, f"b{i}", d, w, "#fff8ec", "#ff9cc0", "#ffffff", path("M-20,-26 C-4,-36 6,-14 20,-26 C34,-36 46,-12 62,-26 C76,-36 88,-14 104,-26 C116,-34 126,-20 140,-26 V30 H-20 Z", "#ff7fae"))
        s.part(f"wb{i}", f'<rect x="0" y="0" width="{w:.1f}" height="4" fill="#fff"/>')
    s.part("hat", s.cel("M-34,8 C-60,0 -62,-40 -30,-42 C-24,-68 24,-68 30,-42 C62,-40 60,0 34,8 L31,30 C14,37 -14,37 -31,30 Z", "#ffffff", "#c9d1ec", line("M-12,6 L-14,-14 M12,6 L14,-14", "#aab4d8", 4) + path("M-60,10 C-20,20 20,20 60,10 V50 H-60 Z", "#eef1ff"), 6, -5, -5), (0, 30))
    # The cloche that covers the dish of a day, the tray under it, and the stall of the shop.
    s.part("cloche", s.cel("M-52,0 C-52,-66 52,-66 52,0 Z", "#dfe6f8", "#8f9cc4", path("M-38,-8 C-38,-36 -22,-46 -10,-48 C-26,-38 -28,-24 -28,-8 Z", "#ffffff"), 5, -6, -5) + dot(0, -54, 9, 8, "#ffd23b", INK, 5), (0, 0))
    s.part("tray", s.cel(oval(0, 4, 62, 13), "#ffd87a", "#cc9430", "", 5, -2, -4), (0, 0))
    s.part("stall", s.cel("M-50,-10 H50 V40 H-50 Z", "#b06a3c", "#74401f", line("M-50,14 H50", "#74401f", 5), 5, -5, -4) + dot(0, 14, 17, fill="#ffd23b", stroke=INK, w=5) + path(star(0, 14, 10, 5, .5), "#fff3a6") + "".join(s.toon(f"M{x - 12.5},-46 H{x + 12.5} V-10 C{x + 12.5},4 {x - 12.5},4 {x - 12.5},-10 Z", c, "", 4.4) for x, c in ((-50, "#ff5a5a"), (-25, "#ffffff"), (0, "#ff5a5a"), (25, "#ffffff"), (50, "#ff5a5a"))), (0, 0))
    s.part("hall", s.cel("M-40,36 V-20 C-40,-52 40,-52 40,-20 V36 Z", "#8a5cf0", "#5a34b4", path(star(0, -6, 24, 5, .5), "#ffe04a"), 5, -5, -4) + "".join(path(bumps(x, y, 6, 6, 5, .4), c, INK, 3) for x, y, c in ((-48, -36, "#ff6f9c"), (48, -36, "#6fd6e8"), (0, -58, "#8fe07a"))), (0, 0))
    s.part("house", s.cel("M-34,34 V-4 H34 V34 Z", "#fff1d6", "#d9b98a", path("M-10,34 V10 C-10,2 10,2 10,10 V34 Z", "#8a4a2c"), 5, -4, -3) + s.cel("M-48,0 L0,-42 L48,0 Z", "#ff6a4a", "#b83428", "", 5, -3, -4), (0, 0))
    return [s]
