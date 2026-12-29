"""The name of the game: three letters are a cow, and two are a ship. Each letter is a part, so that it can jump."""
import math

from pen import INK, Sheet, at, blob, box, dot, ell, line, path, rope, shine

SPOT = "#4a3346"


def soft(pts, r=9):
    """A shape with straight sides and round corners."""
    n, d = len(pts), ""
    for i in range(n):
        (x0, y0), (x, y), (x1, y1) = pts[i - 1], pts[i], pts[(i + 1) % n]
        a, b = math.hypot(x0 - x, y0 - y), math.hypot(x1 - x, y1 - y)
        q = min(r, a / 2, b / 2)
        p = (x + (x0 - x) * q / a, y + (y0 - y) * q / a)
        e = (x + (x1 - x) * q / b, y + (y1 - y) * q / b)
        d += ("M" if i == 0 else "L") + f"{p[0]:.1f},{p[1]:.1f} Q{x},{y} {e[0]:.1f},{e[1]:.1f} "
    return d + "Z"


def logo(s):
    m = soft([(-66, 0), (-66, -122), (-30, -122), (0, -66), (30, -122), (66, -122), (66, 0), (32, 0), (32, -58), (6, -14), (-6, -14), (-32, -58), (-32, 0)])
    horn = s.toon("M-58,-116 C-78,-124 -84,-146 -74,-164 C-68,-148 -54,-140 -34,-130 Z", "#ffe2a6", "", 6)
    ear = s.toon("M-60,-92 C-84,-84 -112,-92 -116,-112 C-98,-124 -72,-118 -60,-108 Z", SPOT, path("M-68,-98 C-84,-94 -100,-98 -104,-108 C-92,-114 -76,-110 -68,-104 Z", "#ffa9b4"), 6)
    flip = lambda b: f'<g transform="scale(-1 1)">{b}</g>'
    spots = path("M-80,-60 C-50,-70 -40,-40 -52,-24 C-60,-10 -76,-20 -80,-30 Z", SPOT) + path("M20,-130 C34,-104 60,-100 80,-110 L80,-140 Z", SPOT) + path("M28,-20 C44,-36 64,-30 72,-10 L72,8 L28,8 Z", SPOT)
    s.part("logo_m", ear + flip(ear) + horn + flip(horn) + s.toon(m, "#fff6ea", spots, 8, dx=3, dy=4, sx=-6, sy=-9))
    for i, spot in enumerate(("M-70,-80 C-40,-90 -24,-110 -30,-126 L-70,-126 Z M20,8 C24,-14 44,-24 70,-20 L70,8 Z", "M8,-126 C10,-100 40,-90 70,-96 L70,-126 Z M-70,-40 C-44,-40 -34,-20 -40,8 L-70,8 Z")):
        s.part(f"logo_o{i}", s.toon(ell(0, -51, 56, 57), "#fff6ea", path(spot, SPOT), 8, dx=3, dy=4, sx=-6, sy=-9) + dot(0, -51, 33, 35, "#fff", INK, 6), (0, 0))
    s.part("logo_pupil", dot(0, 0, 17, 20, INK) + dot(6, -8, 6.5, 7.5) + dot(-6, 9, 3, 3))
    s.part("logo_dash", s.toon(box(-27, -13, 54, 26, 13), "#ffd34a", "", 8, dx=3, dy=3, sx=-3, sy=-6))
    green, low = "#7dff8f", "#2fc27c"
    f = soft([(-46, 0), (-46, -122), (46, -122), (46, -88), (-10, -88), (-10, -72), (32, -72), (32, -42), (-10, -42), (-10, 0)])
    s.part("logo_f", s.toon(f, green, path("M-60,-46 H60 V10 H-60 Z", low, more='opacity=".45"'), 8, dx=3, dy=4, sx=-6, sy=-9))
    # The last letter has a glass dome and lamps, and light comes out below.
    ring = "M-64,-56 C-64,-96 -38,-122 0,-122 C38,-122 64,-96 64,-56 C64,-20 38,2 0,2 C-38,2 -64,-20 -64,-56 Z"
    hole = "M-34,-62 C-34,-84 -20,-98 0,-98 C20,-98 34,-84 34,-62 C34,-38 20,-22 0,-22 C-20,-22 -34,-38 -34,-62 Z"
    saucer = s.toon("M-108,-40 C-98,-56 -56,-62 0,-62 C56,-62 98,-56 108,-40 C98,-26 56,-18 0,-18 C-56,-18 -98,-26 -108,-40 Z", "#cfd6f4", path("M-120,-38 C-60,-24 60,-24 120,-38 L120,-10 L-120,-10 Z", "#ff6f61"), 7)
    lamps = "".join(dot(x, -42 + 9 * (1 - (x / 108) ** 2), 7.5, 7.5, "#ffe14a", INK, 4) for x in (-78, -40, 0, 40, 78))
    s.part("logo_u", s.toon(ring, green, path("M-80,-50 H80 V10 H-80 Z", low, more='opacity=".45"'), 8, dx=3, dy=4, sx=-6, sy=-9) + path(hole, "#22306e", INK, 7) + path("M-26,-58 C-26,-78 -16,-88 -6,-90 C-14,-80 -18,-70 -16,-58 Z", "#9ff0ff", more='opacity=".6"') + saucer + lamps)


def sheets():
    s = Sheet("logo", (-130, -180, 260, 200))
    logo(s)
    return [s]
