#!/usr/bin/env python3
"""Generate the Romakase logo, app icon and PNG renditions.

The lettering is a 7x7 arcade title font drawn cell by cell: 2-cell vertical
strokes, 1-cell horizontals, the way 8-bit title screens were set. Like a
16-bit title it has two colour bands (light top, accent bottom) and a 1-cell
drop shadow. Nothing depends on installed fonts.

  icon      the R alone on a dark tile (app icon, favicon)
  wordmark  ROMAKASE

Outputs (default packages/romakase-theme/branding):
  romakase-icon.svg + PNGs 16..1024   app icon
  romakase-mark.svg / -mark-mono.svg  the R on transparent / one-colour white R
  romakase-wordmark.svg / -mono.svg   title wordmark / one-colour white wordmark
  romakase-logo.svg / -dark-ink.svg   padded wordmark for dark / light grounds
  romakase-mark-512.png, romakase-logo.png, romakase-wordmark.png

Also writes the wordmark as three white layers (shadow, top band, bottom
band) into the ES-DE theme, which tints each from the active colour scheme.

Usage: scripts/make-branding.py [output-dir]
Needs rsvg-convert for PNGs (skipped with a warning if missing).
"""

import os
import shutil
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "packages", "romakase-theme", "branding")
THEME_BRAND = os.path.join(ROOT, "packages", "romakase-theme", "es-de", "romakase-es-de", "assets", "brand")

# Tokyo Night, the Omarchy default theme.
GROUND = "#1a1b26"
TOP = "#c0caf5"      # bright foreground
BOTTOM = "#7aa2f7"   # accent
SHADOW = "#414868"   # muted
WHITE = "#ffffff"
# Light-ground variant.
INK_TOP = "#1a1b26"
INK_BOTTOM = "#3d59a1"
INK_SHADOW = "#a9b1d6"

BAND = 3   # rows 0-2 take the top colour
GAP = 2    # cells between letters, so the shadow never bridges them

GLYPHS = {
    "R": ["######.",
          "##...##",
          "##...##",
          "##..###",
          "#####..",
          "##.###.",
          "##..###"],
    "O": [".#####.",
          "##...##",
          "##...##",
          "##...##",
          "##...##",
          "##...##",
          ".#####."],
    "M": ["##...##",
          "###.###",
          "#######",
          "#######",
          "##.#.##",
          "##...##",
          "##...##"],
    "A": ["..###..",
          ".##.##.",
          "##...##",
          "##...##",
          "#######",
          "##...##",
          "##...##"],
    "K": ["##...##",
          "##..##.",
          "##.##..",
          "####...",
          "#####..",
          "##.###.",
          "##..###"],
    "S": [".#####.",
          "##...##",
          "##.....",
          ".#####.",
          ".....##",
          "##...##",
          ".#####."],
    "E": ["#######",
          "##.....",
          "##.....",
          "######.",
          "##.....",
          "##.....",
          "#######"],
}


def text_cells(text):
    cells = set()
    x = 0
    for ch in text:
        for y, row in enumerate(GLYPHS[ch]):
            for c, bit in enumerate(row):
                if bit == "#":
                    cells.add((x + c, y))
        x += 7 + GAP
    return cells, x - GAP, 7


def rects(cells, unit, fill, ox=0.0, oy=0.0):
    """Merge horizontal runs into <rect>s."""
    if not cells:
        return ""
    out = []
    for row in sorted({y for _, y in cells}):
        cols = sorted(x for x, y in cells if y == row)
        start = prev = cols[0]
        for col in cols[1:] + [None]:
            if col is None or col != prev + 1:
                out.append(f'<rect x="{ox + start * unit:g}" y="{oy + row * unit:g}" '
                           f'width="{(prev - start + 1) * unit:g}" height="{unit:g}"/>')
                start = col
            prev = col
    return f'<g fill="{fill}">' + "".join(out) + "</g>"


def title(cells, unit, ox, oy, top=TOP, bottom=BOTTOM, shadow=SHADOW):
    """Banded fill with a 1-cell drop shadow down and to the right."""
    drop = {(x + 1, y + 1) for x, y in cells} - cells
    upper = {(x, y) for x, y in cells if y < BAND}
    return (rects(drop, unit, shadow, ox, oy)
            + rects(upper, unit, top, ox, oy)
            + rects(cells - upper, unit, bottom, ox, oy))


def svg(w, h, body, title_text="Romakase"):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w:g}" height="{h:g}" '
            f'viewBox="0 0 {w:g} {h:g}" shape-rendering="crispEdges">\n'
            f'  <title>{title_text}</title>\n  {body}\n</svg>\n')


def icon_svg():
    size, unit = 512, 40                 # R + shadow is 8x8 cells = 320px
    cells, _, _ = text_cells("R")
    off = (size - 8 * unit) / 2
    return svg(size, size, f'<rect width="{size}" height="{size}" fill="{GROUND}"/>'
               + title(cells, unit, off, off))


def mark_svg(mono=False):
    unit = 32
    cells, _, _ = text_cells("R")
    if mono:
        return svg(7 * unit, 7 * unit, rects(cells, unit, WHITE))
    return svg(8 * unit, 8 * unit, title(cells, unit, 0, 0))


def wordmark_svg(mono=False):
    unit = 16
    cells, w, h = text_cells("ROMAKASE")
    if mono:
        return svg(w * unit, h * unit, rects(cells, unit, WHITE))
    return svg((w + 1) * unit, (h + 1) * unit, title(cells, unit, 0, 0))


def logo_svg(light_ground=False):
    unit = 16
    pad = 3 * unit
    cells, w, h = text_cells("ROMAKASE")
    colours = dict(top=INK_TOP, bottom=INK_BOTTOM, shadow=INK_SHADOW) if light_ground else {}
    return svg((w + 1) * unit + 2 * pad, (h + 1) * unit + 2 * pad,
               title(cells, unit, pad, pad, **colours))


def wordmark_layers():
    """Shadow, top band and bottom band as separate white SVGs, same canvas."""
    unit = 16
    cells, w, h = text_cells("ROMAKASE")
    drop = {(x + 1, y + 1) for x, y in cells} - cells
    upper = {(x, y) for x, y in cells if y < BAND}
    size = ((w + 1) * unit, (h + 1) * unit)
    return {
        "wordmark-shadow.svg": svg(*size, rects(drop, unit, WHITE)),
        "wordmark-top.svg": svg(*size, rects(upper, unit, WHITE)),
        "wordmark-bottom.svg": svg(*size, rects(cells - upper, unit, WHITE)),
    }


def write(name, text):
    path = os.path.join(OUT, name)
    with open(path, "w", encoding="utf-8") as fh:
        fh.write(text)
    return path


def main():
    os.makedirs(OUT, exist_ok=True)
    icon = write("romakase-icon.svg", icon_svg())
    mark = write("romakase-mark.svg", mark_svg())
    write("romakase-mark-mono.svg", mark_svg(mono=True))
    word = write("romakase-wordmark.svg", wordmark_svg())
    write("romakase-wordmark-mono.svg", wordmark_svg(mono=True))
    logo = write("romakase-logo.svg", logo_svg())
    write("romakase-logo-dark-ink.svg", logo_svg(light_ground=True))
    if len(sys.argv) <= 1:
        os.makedirs(THEME_BRAND, exist_ok=True)
        for name, text in wordmark_layers().items():
            with open(os.path.join(THEME_BRAND, name), "w", encoding="utf-8") as fh:
                fh.write(text)

    if not shutil.which("rsvg-convert"):
        print("make-branding: rsvg-convert not found, skipping PNGs", file=sys.stderr)
        return
    for size in (16, 24, 32, 48, 64, 128, 256, 512, 1024):
        subprocess.run(["rsvg-convert", "-w", str(size), "-h", str(size), icon,
                        "-o", os.path.join(OUT, f"romakase-icon-{size}.png")], check=True)
    subprocess.run(["rsvg-convert", "-w", "512", mark, "-o", os.path.join(OUT, "romakase-mark-512.png")], check=True)
    subprocess.run(["rsvg-convert", "-h", "256", logo, "-o", os.path.join(OUT, "romakase-logo.png")], check=True)
    subprocess.run(["rsvg-convert", "-h", "128", word, "-o", os.path.join(OUT, "romakase-wordmark.png")], check=True)
    print(f"make-branding: wrote {OUT}")


if __name__ == "__main__":
    main()
