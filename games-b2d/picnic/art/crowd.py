"""The sheet of the crowd: data/ants.png. Each cell is one ant, seen from above at an angle.

An ant is a small model of balls and sticks. This script turns it to 9 directions, from right over down to left.
The game mirrors nothing: 16 directions come from 9 rows, because the other 7 are the mirror pictures of them.
The rows of one team: directions 0 to 8, each with 6 pictures of walking and 6 of carrying.
Then come 4 of flying, 4 of laughing, 4 of holding on in a bridge, and a shadow.
"""
import math
import subprocess
from concurrent.futures import ThreadPoolExecutor
from io import BytesIO
from pathlib import Path

from PIL import Image

INK = "#1d1420"
CELL = 72        # pixels
UNITS = 48.0     # what one cell shows
ACROSS = 16
Q, H = 0.76, 0.66   # how flat the ground looks, and how much of a height shows
TEAMS = [
    dict(base="#ff6a3a", dark="#cf3a1e", light="#ffb48a", leg="#5a1a18"),
    dict(base="#5763b8", dark="#363c80", light="#a9c4ff", leg="#1d1a3c"),
]


def spot(x, y, z):
    return x, y * Q - z * H


def ball(p, r, team, squash=0.92):
    x, y = p
    return (y, f'<ellipse cx="{x:.2f}" cy="{y:.2f}" rx="{r + 1.7:.2f}" ry="{r * squash + 1.7:.2f}" fill="{INK}"/>'
               f'<ellipse cx="{x:.2f}" cy="{y:.2f}" rx="{r:.2f}" ry="{r * squash:.2f}" fill="{team["dark"]}"/>'
               f'<ellipse cx="{x - r * .12:.2f}" cy="{y - r * .16:.2f}" rx="{r * .84:.2f}" ry="{r * .74:.2f}" fill="{team["base"]}"/>'
               f'<ellipse cx="{x - r * .34:.2f}" cy="{y - r * .42:.2f}" rx="{r * .32:.2f}" ry="{r * .2:.2f}" fill="#fff" opacity=".95"/>')


def stick(pts, w, color=INK):
    d = "M" + " L".join(f"{x:.2f},{y:.2f}" for x, y in pts)
    return f'<path d="{d}" fill="none" stroke="{color}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>'


def ant(team, turn, step=0.0, walk=1.0, up=0.0, glad=0.0, splay=0.0, lift=0.0):
    """`turn`: 0 looks right, a quarter looks down to the player. `up`: the front legs hold something over the head."""
    c, s = math.cos(turn), math.sin(turn)

    def at(f, side, z):
        return spot(f * c - side * s, f * s + side * c, z + lift)

    low, high = [], []
    bob = math.sin(step * 4 * math.pi) * 0.5 * walk
    # The legs: three on each side, and always three on the ground.
    for i, (f, reach, lean) in enumerate([(3.2, 10.2, .75), (0, 11.2, 0), (-3.2, 11.0, -.8)]):
        for side in (-1, 1):
            tri = (i + (side > 0)) % 2
            k = math.sin((step + tri * .5) * 2 * math.pi)
            air = max(0, math.cos((step + tri * .5) * 2 * math.pi)) * 2.6 * walk
            fx = f + lean * reach * .72 + k * 3.2 * walk
            sy = side * reach * (.86 if lean else 1.0) * (1 + splay * .35)
            if up and i == 0:
                hip, knee, foot = at(4, side * 3, 7), at(8, side * 9, 11), at(8.5, side * 6.5, 21)
                high.append(stick([hip, knee, foot], 2.7, INK))
                continue
            hip, knee = at(f * .6, side * 2.6, 6 + bob), at((f + fx) / 2, side * reach * .62, 9.5 + air)
            foot = at(fx, sy, air if not splay else 5 + 4 * k)
            low.append((knee[1], stick([hip, knee, foot], 2.5, INK)))
    out = "".join(p for _, p in sorted(low))
    balls = [ball(at(-9.4, 0, 7.5 + bob), 6.9, team), ball(at(-1, 0, 7 + bob), 4.2, team)]
    hx, hy = at(8.6, 0, 9.5 + bob * 1.4 + up)
    head = ball((hx, hy), 7.3, team, .95)
    face = ""
    # The eyes sit on the front of the head. They show only when the front looks to the player.
    for side in (-1, 1):
        a = turn + side * .62
        ex, ey, ez = math.cos(a) * .86, math.sin(a) * .86, .38
        seen = ey * .66 + ez * .75
        if seen > .02:
            x, y = hx + ex * 6.6, hy + ey * 6.6 * Q - ez * 6.6 * H * .4 + .6
            k = min(1, .45 + seen)
            if glad:
                face += f'<path d="M{x - 2.4:.2f},{y + .8:.2f} Q{x:.2f},{y - 3:.2f} {x + 2.4:.2f},{y + .8:.2f}" fill="none" stroke="{INK}" stroke-width="1.7" stroke-linecap="round"/>'
            else:
                face += (f'<ellipse cx="{x:.2f}" cy="{y:.2f}" rx="{3.7 * k:.2f}" ry="4.1" fill="#fff" stroke="{INK}" stroke-width="1"/>'
                         f'<circle cx="{x + math.cos(turn) * .9:.2f}" cy="{y + math.sin(turn) * .8:.2f}" r="{2.1 * k:.2f}" fill="{INK}"/>')
    if glad and s > .3:
        face += f'<ellipse cx="{hx + c * 4:.2f}" cy="{hy + 5:.2f}" rx="2.4" ry="2" fill="#8a1f3d"/>'
    feelers = ""
    for side in (-1, 1):
        w = math.sin((step + side * .2) * 2 * math.pi) * 1.4
        feelers += stick([at(12, side * 3, 13 + up), at(15.5, side * 6.4, 17 + up + w), at(19.5, side * 6 + w * .5, 15.5 + up + w)], 2.1)
    body = sorted(balls)
    if s >= -.05:
        body = "".join(b for _, b in body) + feelers + head[1] + face if s < .5 else "".join(b for _, b in body) + head[1] + face + feelers
    else:
        body = feelers + head[1] + "".join(b for _, b in sorted(balls))
    return out + body + "".join(high)


def main(out):
    cells = []
    for team in TEAMS:
        first = len(cells)
        for d in range(9):
            turn = math.pi / 2 + (d - 4) * math.pi / 8 * -1  # 0: right ... see below
            turn = -math.pi / 2 + d * math.pi / 8             # 0 looks up, 4 looks right, 8 looks down
            for up in (0, 1):
                for i in range(6):
                    cells.append(ant(team, turn, i / 6, 1.0, up * 1.0))
        for i in range(4):  # flying through the air, glad about it
            cells.append(ant(team, math.pi / 2 - .5, i / 4, .4, 0, 1, 1, 0))
        for i in range(4):  # laughing on the ground
            cells.append(ant(team, math.pi / 2 - .35, i / 4, .2, 0, 1, .4, abs(math.sin(i / 4 * math.pi)) * 5))
        for i in range(4):  # a part of a bridge
            cells.append(ant(team, (0, math.pi / 4, math.pi / 2, math.pi * .75)[i], .25, .6, 0, 0, .9))
        cells.append(f'<ellipse cx="0" cy="-1" rx="17" ry="9" fill="{INK}" opacity=".3"/>')   # its shadow
        while len(cells) % ACROSS:
            cells.append("")
        print("team", first, len(cells) - first)
    rows = len(cells) // ACROSS

    def draw(body):
        if not body:
            return None
        svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{CELL}" height="{CELL}" viewBox="{-UNITS / 2} {-UNITS / 2 - 5} {UNITS} {UNITS}">{body}</svg>')
        return Image.open(BytesIO(subprocess.run(["rsvg-convert"], input=svg.encode(), capture_output=True, check=True).stdout)).convert("RGBA")

    sheet = Image.new("RGBA", (ACROSS * CELL, rows * CELL))
    with ThreadPoolExecutor(8) as pool:
        for i, im in enumerate(pool.map(draw, cells)):
            if im:
                sheet.paste(im, (i % ACROSS * CELL, i // ACROSS * CELL))
    sheet.save(out, optimize=True)
    print(f"ants: {len(cells)} cells, {sheet.width} by {sheet.height}")


if __name__ == "__main__":
    main(Path(__file__).resolve().parent.parent / "data/ants.png")
