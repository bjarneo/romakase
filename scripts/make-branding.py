#!/usr/bin/env python3
"""Generate the Romakase logo, app icon and PNG renditions.

The mark is a maki roll seen from above — nori ring, rice, and a D-pad for
the filling — drawn on a pixel grid. The wordmark uses a hand-drawn 5x7
pixel font so the artwork never depends on installed fonts.

Usage: scripts/make-branding.py [output-dir]   (default: packages/romakase-theme/branding)
Needs rsvg-convert for PNGs (skipped with a warning if missing).
"""

import math
import os
import shutil
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "packages", "romakase-theme", "branding")

PALETTE = {
    "bg0": "#16161b",
    "bg1": "#0b0b0e",
    "N": "#22362a",   # nori
    "n": "#36513f",   # nori highlight
    "d": "#16231b",   # nori shadow
    "R": "#f3efe4",   # rice
    "r": "#ddd6c4",   # rice shadow
    "w": "#ffffff",   # rice highlight
    "S": "#ff6a4d",   # salmon (D-pad)
    "s": "#ff9b80",   # salmon highlight
    "x": "#d8462c",   # salmon shadow
    "c": "#b8371f",   # D-pad centre dimple
}
INK = "#f3efe4"
ACCENT = "#ff6a4d"
GRID = 32


def maki_pixels():
    """Return {(col, row): colour-key} for the 32x32 icon grid."""
    px = {}
    cx = cy = GRID / 2
    r_out, r_in = 13.0, 10.6
    for row in range(GRID):
        for col in range(GRID):
            x, y = col + 0.5 - cx, row + 0.5 - cy
            dist = math.hypot(x, y)
            if dist > r_out:
                continue
            light = (-x - y) / (dist or 1)  # +1 towards top-left
            if dist > r_in:
                px[(col, row)] = "n" if light > 0.55 and dist > r_out - 1.2 else "d" if light < -0.55 else "N"
            else:
                edge = dist > r_in - 1.1
                px[(col, row)] = "r" if edge and light < -0.2 else "R"

    # D-pad: 6-wide arms, 16 long, centred, lit from the top-left.
    lo, hi, a0, a1 = 8, 24, 13, 19
    cross = {(c, r) for r in range(lo, hi) for c in range(lo, hi) if a0 <= c < a1 or a0 <= r < a1}
    for col, row in cross:
        if (col, row - 1) not in cross or (col - 1, row) not in cross:
            px[(col, row)] = "s"
        elif (col, row + 1) not in cross or (col + 1, row) not in cross:
            px[(col, row)] = "x"
        else:
            px[(col, row)] = "S"
    # Rounded arm tips.
    for col, row in ((a0, lo), (a1 - 1, lo), (a0, hi - 1), (a1 - 1, hi - 1),
                     (lo, a0), (lo, a1 - 1), (hi - 1, a0), (hi - 1, a1 - 1)):
        px[(col, row)] = "R"
    # Centre dimple.
    for col, row in ((15, 15), (16, 15), (15, 16), (16, 16)):
        px[(col, row)] = "c"
    # Arrow notches on each arm.
    for col, row in ((15, 10), (16, 10), (15, 21), (16, 21), (10, 15), (10, 16), (21, 15), (21, 16)):
        px[(col, row)] = "x"
    # A few rice grains catching the light.
    for col, row in ((9, 7), (22, 9), (7, 20), (24, 21), (19, 25), (11, 24)):
        if px.get((col, row)) == "R":
            px[(col, row)] = "w"
    return px


def rects(pixels, unit, ox=0.0, oy=0.0):
    """Merge horizontal runs of equal colour into <rect>s."""
    out = []
    rows = sorted({r for _, r in pixels})
    for row in rows:
        cols = sorted(c for c, r in pixels if r == row)
        start = prev = None
        key = None
        for col in cols + [None]:
            k = pixels.get((col, row)) if col is not None else None
            if start is not None and (col != prev + 1 or k != key):
                out.append(f'<rect x="{ox + start * unit:g}" y="{oy + row * unit:g}" width="{(prev - start + 1) * unit:g}" '
                           f'height="{unit:g}" fill="{PALETTE.get(key, key)}"/>')
                start = None
            if col is not None and start is None:
                start, key = col, k
            prev = col
    return "\n    ".join(out)


# 5x7 pixel font, just the glyphs we need.
FONT = {
    "R": ["####.", "#...#", "#...#", "####.", "#.#..", "#..#.", "#...#"],
    "O": [".###.", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
    "M": ["#...#", "##.##", "#.#.#", "#.#.#", "#...#", "#...#", "#...#"],
    "A": [".###.", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
    "K": ["#...#", "#..#.", "#.#..", "##...", "#.#..", "#..#.", "#...#"],
    "S": [".####", "#....", "#....", ".###.", "....#", "....#", "####."],
    "E": ["#####", "#....", "#....", "####.", "#....", "#....", "#####"],
    " ": ["....."] * 7,
}


def word_pixels(text, colours):
    px = {}
    x = 0
    for i, ch in enumerate(text):
        for row, line in enumerate(FONT[ch]):
            for col, bit in enumerate(line):
                if bit == "#":
                    px[(x + col, row)] = colours[i]
        x += 6
    return px, x - 1


def icon_svg():
    unit = 512 / GRID
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="0 0 512 512" shape-rendering="crispEdges">
  <title>Romakase</title>
  <defs>
    <linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="{PALETTE['bg0']}"/>
      <stop offset="1" stop-color="{PALETTE['bg1']}"/>
    </linearGradient>
  </defs>
  <rect width="512" height="512" rx="112" fill="url(#bg)" shape-rendering="geometricPrecision"/>
  <rect x="1" y="1" width="510" height="510" rx="111" fill="none" stroke="#ffffff" stroke-opacity="0.06" stroke-width="2" shape-rendering="geometricPrecision"/>
  <g>
    {rects(maki_pixels(), unit)}
  </g>
</svg>
'''


def mark_svg():
    """The maki alone on a transparent background."""
    unit = 16
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="48 48 416 416" shape-rendering="crispEdges">
  <title>Romakase</title>
  <g>
    {rects(maki_pixels(), unit)}
  </g>
</svg>
'''


def logo_svg(ink=INK):
    colours = [ACCENT] * 3 + [ink] * 5
    word, width = word_pixels("ROMAKASE", colours)
    mark_unit = 6            # 26 visible maki cells * 6 = 156 px tall
    word_unit = 18           # 7 rows * 18 = 126 px tall
    mark_size = 26 * mark_unit
    gap = 56
    pad = 24
    total_w = pad + mark_size + gap + width * word_unit + pad
    total_h = pad * 2 + mark_size
    word_y = pad + (mark_size - 7 * word_unit) / 2
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="{total_w:g}" height="{total_h:g}" viewBox="0 0 {total_w:g} {total_h:g}" shape-rendering="crispEdges">
  <title>Romakase</title>
  <g>
    {rects(maki_pixels(), mark_unit, pad - 3 * mark_unit, pad - 3 * mark_unit)}
  </g>
  <g>
    {rects(word, word_unit, pad + mark_size + gap, word_y)}
  </g>
</svg>
'''


def wordmark_svg(ink=INK):
    word, width = word_pixels("ROMAKASE", [ACCENT] * 3 + [ink] * 5)
    unit = 16
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="{width * unit}" height="{7 * unit}" viewBox="0 0 {width * unit} {7 * unit}" shape-rendering="crispEdges">
  <title>Romakase</title>
  {rects(word, unit)}
</svg>
'''


def write(name, text):
    path = os.path.join(OUT, name)
    with open(path, "w", encoding="utf-8") as fh:
        fh.write(text)
    return path


def main():
    os.makedirs(OUT, exist_ok=True)
    icon = write("romakase-icon.svg", icon_svg())
    mark = write("romakase-mark.svg", mark_svg())
    logo = write("romakase-logo.svg", logo_svg())
    write("romakase-logo-dark-ink.svg", logo_svg(ink="#16161b"))
    word = write("romakase-wordmark.svg", wordmark_svg())

    if not shutil.which("rsvg-convert"):
        print("make-branding: rsvg-convert not found, skipping PNGs", file=sys.stderr)
        return
    for size in (16, 24, 32, 48, 64, 128, 256, 512, 1024):
        subprocess.run(["rsvg-convert", "-w", str(size), "-h", str(size), icon,
                        "-o", os.path.join(OUT, f"romakase-icon-{size}.png")], check=True)
    subprocess.run(["rsvg-convert", "-w", "512", mark, "-o", os.path.join(OUT, "romakase-mark-512.png")], check=True)
    subprocess.run(["rsvg-convert", "-h", "256", logo, "-o", os.path.join(OUT, "romakase-logo.png")], check=True)
    subprocess.run(["rsvg-convert", "-h", "112", word, "-o", os.path.join(OUT, "romakase-wordmark.png")], check=True)
    print(f"make-branding: wrote {OUT}")


if __name__ == "__main__":
    main()
