"""Helpers for the three kitchens. A room is one picture from (-700, -110) to (700, 870), with holes for what moves behind."""
import random

from pen import INK, at, box, bumps, dot, line, oval, path, smooth, star, tufts

BOX = (-700, -110, 1400, 980)


def soft(s, name, cx, cy, r, stops, fy=None):
    """A round, soft light. `stops` is a list of (place, colour, opacity)."""
    s.defs.append(f'<radialGradient id="{s.name}_{name}" gradientUnits="userSpaceOnUse" cx="{cx}" cy="{cy}" r="{r}">'
                  + "".join(f'<stop offset="{o}" stop-color="{c}" stop-opacity="{a}"/>' for o, c, a in stops) + "</radialGradient>")
    return f"url(#{s.name}_{name})"


def tiles(rows, tones, gap, seed, unit=.30, vanish=-160, light="#fff", inlay=None):
    """The tiles of a floor. All lines between them go to one point far behind the kitchen."""
    dice = random.Random(seed)
    out = ""
    for i in range(len(rows) - 1):
        y, y2 = rows[i] + gap / 2, rows[i + 1] - gap / 2
        a, b = (y - vanish) * unit, (y2 - vanish) * unit
        n = int(740 / a) + 2
        for k in range(-n, n):
            g = gap / 2
            x0, x1, x2, x3 = k * a + g, (k + 1) * a - g, (k + 1) * b - g, k * b + g
            if max(x1, x2) < -720 or min(x0, x3) > 720:
                continue
            c = tones[(i + k) % 2][dice.randrange(len(tones[0]))]
            r = min(9, (y2 - y) * .22)
            out += path(f"M{x0 + r:.1f},{y:.1f} H{x1 - r:.1f} Q{x1:.1f},{y:.1f} {x1 + (x2 - x1) * .15:.1f},{y + r:.1f} L{x2 - (x2 - x1) * .15:.1f},{y2 - r:.1f} Q{x2:.1f},{y2:.1f} {x2 - r:.1f},{y2:.1f} "
                        f"H{x3 + r:.1f} Q{x3:.1f},{y2:.1f} {x3 + (x0 - x3) * .15:.1f},{y2 - r:.1f} L{x0 - (x0 - x3) * .15:.1f},{y + r:.1f} Q{x0:.1f},{y:.1f} {x0 + r:.1f},{y:.1f} Z", c)
            if dice.random() < .4:
                out += path(box(x0 + 12, y + 4, (x1 - x0) * dice.uniform(.2, .5), 3.6, 1.8), light, more='opacity=".3"')
            if inlay and (i + k) % 2 == 0:
                cx, cy, w, h = (x0 + x1 + x2 + x3) / 4, (y + y2) / 2, a * .16, (y2 - y) * .2
                out += path(f"M{cx - w:.1f},{cy:.1f} L{cx:.1f},{cy - h:.1f} L{cx + w:.1f},{cy:.1f} L{cx:.1f},{cy + h:.1f} Z", inlay)
    return out


def counter(s, name, top, top2, front, front2, inner, y=292):
    """The counter between the guests and the dragons."""
    body = s.toon(box(-720, y + 12, 1440, 52, 4), front, path(f"M-720,{y + 48} H720 V{y + 70} H-720 Z", front2) + inner + path(f"M-720,{y + 10} H720 V{y + 24} H-720 Z", INK, more='opacity=".28"'), 5)
    body += s.toon(box(-726, y - 10, 1452, 24, 9), top, path(f"M-730,{y - 12} H730 V{y - 4} H-730 Z", top2), 5)
    s.part(name, body, (0, y))


def bench(s, top, top2, front, front2, inner):
    """The long bench at the front, where the crates stand."""
    return (path("M-740,634 H740 V640 H-740 Z", INK, more='opacity=".16"') + s.toon(box(-740, 640, 1480, 74, 6), top, inner + path("M-740,700 H740 V720 H-740 Z", top2), 5)
            + s.toon(box(-740, 714, 1480, 190, 0), front, path("M-740,714 H740 V734 H-740 Z", front2), 5))


def puffs(items, c):
    """A cloud from circles: (x, y, r) for each one."""
    return "".join(dot(x, y, r, fill=c) for x, y, r in items)


def cloud(w, h, seed, white="#ffffff", low="#dfe6ff"):
    dice = random.Random(seed)
    n = max(4, int(w / h * 1.7))
    top = [(-w / 2 + w * (i + .5) / n, -h * .25 * dice.uniform(.2, 1.4) * (1 - abs(2 * (i + .5) / n - 1)), h * dice.uniform(.42, .62) * (1.15 - .55 * abs(2 * (i + .5) / n - 1))) for i in range(n)]
    return puffs(top, low) + puffs([(x - 3, y - h * .13, r * .94) for x, y, r in top], white)
