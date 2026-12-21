#!/usr/bin/env python3
"""Generate the Romakase logo, app icon and PNG renditions.

The logo is a game cartridge. The letters are cut out of the shell label, two
grip lines sit above them and a row of gold pins sits below. Each letter is a
10x13 cell grid, so the logo needs no installed font.

  icon      the cartridge with the R alone, on a dark tile (app icon, favicon)
  wordmark  the cartridge with ROMAKASE

Outputs (default packages/romakase-theme/branding):
  romakase-icon.svg + PNGs 16..1024   app icon (16 to 48 use a 16x16 drawing)
  romakase-mark.svg / -mark-mono.svg  R cartridge on transparent / one-colour white
  romakase-wordmark.svg / -mono.svg   ROMAKASE cartridge / one-colour white
  romakase-logo.svg / -dark-ink.svg   padded wordmark for dark / light grounds
  romakase-mark-512.png, romakase-logo.png, romakase-wordmark.png

The default build also writes the native launcher's palette masks and system logo.

Usage: scripts/make-branding.py [output-dir]
Needs rsvg-convert for PNGs (skipped with a warning if missing).
"""

import os
import shutil
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "packages", "romakase-theme", "branding")

GROUND = "#05182e"
WHITE = "#ffffff"
# Ink order matches the masks in wordmark.hpp: shell and letters, grip, label, neck, pins.
INKS = ("#f6dcac", "#d9b97f", "#134e5a", "#0b3440", "#faa968")
# Light-ground variant.
DARK_INKS = ("#134e5a", "#0b3440", "#f6dcac", "#0b3440", "#c9702b")

GAP = 2
GRIP_H = 8    # shell rows above the letters
FOOT_H = 4    # shell rows below the letters
PINS_H = 4

GLYPHS = {
    "R": ["#########.",
          "##########",
          "##########",
          "####..####",
          "####..####",
          "####..####",
          "##########",
          "#########.",
          "########..",
          "####.####.",
          "####..####",
          "####..####",
          "####..####"],
    "O": [".########.",
          "##########",
          "##########",
          "###....###",
          "##......##",
          "##......##",
          "##......##",
          "##......##",
          "##......##",
          "###....###",
          "##########",
          "##########",
          ".########."],
    "M": ["####....####",
          "#####..#####",
          "############",
          "############",
          "############",
          "####.##.####",
          "####.##.####",
          "####....####",
          "####....####",
          "####....####",
          "####....####",
          "####....####",
          "####....####"],
    "A": [".########.",
          "##########",
          "##########",
          "####..####",
          "####..####",
          "####..####",
          "##########",
          "##########",
          "##########",
          "####..####",
          "####..####",
          "####..####",
          "####..####"],
    "K": ["####..####",
          "####..####",
          "####.####.",
          "########..",
          "#######...",
          "######....",
          "######....",
          "#######...",
          "########..",
          "####.####.",
          "####..####",
          "####..####",
          "####..####"],
    "S": [".#########",
          "##########",
          "##########",
          "####......",
          "####......",
          "#########.",
          "##########",
          ".#########",
          "......####",
          "......####",
          "##########",
          "##########",
          "#########."],
    "E": ["##########",
          "##########",
          "##########",
          "####......",
          "####......",
          "########..",
          "########..",
          "########..",
          "####......",
          "####......",
          "##########",
          "##########",
          "##########"],
}

# Digits are ink indexes. The full cartridge has too many cells for a 16px icon.
SMALL_ICON = [
    "...0000000000...",
    "..000000000000..",
    "..011111111110..",
    "..022222222220..",
    "..022000002220..",
    "..022002200220..",
    "..022002200220..",
    "..022000002220..",
    "..022000022220..",
    "..022002002220..",
    "..022002200220..",
    "..022222222220..",
    "..000000000000..",
    "...3333333333...",
    "...3443443443...",
    "...3443443443...",
]


def cartridge(text):
    """Return rows of ink indexes, with None for empty cells."""
    letters = set()
    x = 0
    for ch in text:
        glyph = GLYPHS[ch]
        letters |= {(x + c, y) for y, row in enumerate(glyph) for c, bit in enumerate(row) if bit == "#"}
        x += len(glyph[0]) + GAP
    side = 4 if len(text) > 1 else 5
    width = x - GAP + 2 * side
    letter_h = 13
    shell_h = GRIP_H + letter_h + FOOT_H
    rows = [[None] * width for _ in range(shell_h + PINS_H)]
    for y in range(shell_h):
        inset = max(0, 2 - y)
        for col in range(inset, width - inset):
            rows[y][col] = 0
    for y in (2, 4):
        for col in range(3, width - 3):
            rows[y][col] = 1
    for y in range(GRIP_H - 2, GRIP_H + letter_h + 2):
        for col in range(2, width - 2):
            rows[y][col] = 2
    for col, y in letters:
        rows[y + GRIP_H][col + side] = 0
    for y in range(shell_h, shell_h + PINS_H):
        for col in range(3, width - 3):
            pin = y > shell_h and 4 <= col < width - 4 and (col - 4) % 3 != 2
            rows[y][col] = 4 if pin else 3
    return rows


def paint(rows, unit, inks, ox=0.0, oy=0.0):
    """Merge horizontal runs of one ink into <rect>s. An ink of None stays empty."""
    out = []
    for index, fill in enumerate(inks):
        if fill is None:
            continue
        runs = []
        for y, row in enumerate(rows):
            col = 0
            while col < len(row):
                if row[col] != index:
                    col += 1
                    continue
                start = col
                while col < len(row) and row[col] == index:
                    col += 1
                runs.append(f'<rect x="{ox + start * unit:g}" y="{oy + y * unit:g}" '
                            f'width="{(col - start) * unit:g}" height="{unit:g}"/>')
        out.append(f'<g fill="{fill}">' + "".join(runs) + "</g>")
    return "".join(out)


# The one-colour version keeps the shell, the letters and the pins.
MONO = (WHITE, None, None, None, WHITE)


def svg(w, h, body, title_text="Romakase"):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w:g}" height="{h:g}" '
            f'viewBox="0 0 {w:g} {h:g}" shape-rendering="crispEdges">\n'
            f'  <title>{title_text}</title>\n  {body}\n</svg>\n')


def icon_svg():
    size, unit = 512, 16
    rows = cartridge("R")
    return svg(size, size, f'<rect width="{size}" height="{size}" fill="{GROUND}"/>'
               + paint(rows, unit, INKS, (size - len(rows[0]) * unit) / 2, (size - len(rows) * unit) / 2))


def small_icon_svg():
    rows = [[None if c == "." else int(c) for c in row] for row in SMALL_ICON]
    return svg(16, 16, f'<rect width="16" height="16" fill="{GROUND}"/>' + paint(rows, 1, INKS))


def mark_svg(mono=False):
    unit = 16
    rows = cartridge("R")
    if mono:
        return svg(len(rows[0]) * unit, len(rows) * unit, paint(rows, unit, MONO))
    side = len(rows) * unit
    return svg(side, side, paint(rows, unit, INKS, (side - len(rows[0]) * unit) / 2))


def wordmark_svg(mono=False):
    unit = 16
    rows = cartridge("ROMAKASE")
    return svg(len(rows[0]) * unit, len(rows) * unit, paint(rows, unit, MONO if mono else INKS))


def logo_svg(light_ground=False):
    unit = 16
    pad = 3 * unit
    rows = cartridge("ROMAKASE")
    return svg(len(rows[0]) * unit + 2 * pad, len(rows) * unit + 2 * pad,
               paint(rows, unit, DARK_INKS if light_ground else INKS, pad, pad))


def native_wordmark():
    def table(name, rows):
        lines = "".join('    "' + "".join("." if c is None else str(c) for c in row) + '",\n' for row in rows)
        return f"inline constexpr char {name}[][{len(rows[0]) + 1}] = {{\n{lines}}};\n"
    return ("// Regenerate with scripts/make-branding.py.\n#pragma once\n\nnamespace rk {\n"
            "// Ink indexes: 0 shell and letters, 1 grip, 2 label, 3 neck, 4 pins.\n"
            f"inline constexpr int kLogoInks = {len(INKS)};\n"
            + table("kWordmark", cartridge("ROMAKASE")) + table("kMark", cartridge("R")) + "}\n")


def write(name, text):
    path = os.path.join(OUT, name)
    with open(path, "w", encoding="utf-8") as fh:
        fh.write(text)
    return path


def main():
    os.makedirs(OUT, exist_ok=True)
    icon = write("romakase-icon.svg", icon_svg())
    small = write("romakase-icon-small.svg", small_icon_svg())
    mark = write("romakase-mark.svg", mark_svg())
    write("romakase-mark-mono.svg", mark_svg(mono=True))
    word = write("romakase-wordmark.svg", wordmark_svg())
    mono = write("romakase-wordmark-mono.svg", wordmark_svg(mono=True))
    logo = write("romakase-logo.svg", logo_svg())
    write("romakase-logo-dark-ink.svg", logo_svg(light_ground=True))
    if len(sys.argv) == 1:
        write("../../romakase-ui/app/wordmark.hpp", native_wordmark())

    if not shutil.which("rsvg-convert"):
        print("make-branding: rsvg-convert not found, skipping PNGs", file=sys.stderr)
        return
    for size in (16, 24, 32, 48, 64, 128, 256, 512, 1024):
        subprocess.run(["rsvg-convert", "-w", str(size), "-h", str(size), small if size < 64 else icon,
                        "-o", os.path.join(OUT, f"romakase-icon-{size}.png")], check=True)
    subprocess.run(["rsvg-convert", "-w", "512", mark, "-o", os.path.join(OUT, "romakase-mark-512.png")], check=True)
    subprocess.run(["rsvg-convert", "-w", "1040", logo, "-o", os.path.join(OUT, "romakase-logo.png")], check=True)
    subprocess.run(["rsvg-convert", "-h", "116", word, "-o", os.path.join(OUT, "romakase-wordmark.png")], check=True)
    if len(sys.argv) == 1:
        subprocess.run(["rsvg-convert", mono, "-o", os.path.join(OUT, "../logos/romakase.png")], check=True)
    print(f"make-branding: wrote {OUT}")


if __name__ == "__main__":
    main()
