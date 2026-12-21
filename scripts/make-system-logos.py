#!/usr/bin/env python3
"""Generate original MIT-licensed monochrome pixel-arcade system logos.

Uses the same 7x7 arcade title grid as scripts/make-branding.py (2-cell
vertical strokes, 1-cell horizontals) paired with a crisp 3x5 pixel sub-label
where helpful. Every output is pure white on transparent so romakase-ui and
the website tint logos live to any of the 12 Omarchy colour schemes.

Outputs:
  site/public/logos/<id>.svg
  packages/romakase-theme/logos/<id>.png  (192px height, via rsvg-convert)
"""

import os
import shutil
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SVG_DIR = os.path.join(ROOT, "site", "public", "logos")
PNG_DIR = os.path.join(ROOT, "packages", "romakase-theme", "logos")

# 7x7 main arcade alphabet (matches scripts/make-branding.py).
GLYPHS_7 = {
    "A": ["..###..", ".##.##.", "##...##", "##...##", "#######", "##...##", "##...##"],
    "B": ["######.", "##...##", "##...##", "######.", "##...##", "##...##", "######."],
    "C": [".#####.", "##...##", "##.....", "##.....", "##.....", "##...##", ".#####."],
    "D": ["#####..", "##..##.", "##...##", "##...##", "##...##", "##..##.", "#####.."],
    "E": ["#######", "##.....", "##.....", "######.", "##.....", "##.....", "#######"],
    "F": ["#######", "##.....", "##.....", "######.", "##.....", "##.....", "##....."],
    "G": [".#####.", "##...##", "##.....", "##..###", "##...##", "##...##", ".#####."],
    "H": ["##...##", "##...##", "##...##", "#######", "##...##", "##...##", "##...##"],
    "I": [".#####.", "...##..", "...##..", "...##..", "...##..", "...##..", ".#####."],
    "J": ["..#####", "....##.", "....##.", "....##.", "##..##.", "##..##.", ".####.."],
    "K": ["##...##", "##..##.", "##.##..", "####...", "#####..", "##.###.", "##..###"],
    "L": ["##.....", "##.....", "##.....", "##.....", "##.....", "##.....", "#######"],
    "M": ["##...##", "###.###", "#######", "#######", "##.#.##", "##...##", "##...##"],
    "N": ["##...##", "###..##", "####.##", "##.####", "##..###", "##...##", "##...##"],
    "O": [".#####.", "##...##", "##...##", "##...##", "##...##", "##...##", ".#####."],
    "P": ["######.", "##...##", "##...##", "######.", "##.....", "##.....", "##....."],
    "Q": [".#####.", "##...##", "##...##", "##...##", "##.#.##", "##..##.", ".####.#"],
    "R": ["######.", "##...##", "##...##", "##..###", "#####..", "##.###.", "##..###"],
    "S": [".#####.", "##...##", "##.....", ".#####.", ".....##", "##...##", ".#####."],
    "T": ["#######", "..###..", "..###..", "..###..", "..###..", "..###..", "..###.."],
    "U": ["##...##", "##...##", "##...##", "##...##", "##...##", "##...##", ".#####."],
    "V": ["##...##", "##...##", "##...##", "##...##", ".##.##.", "..###..", "...#..."],
    "W": ["##...##", "##...##", "##.#.##", "#######", "#######", "###.###", "##...##"],
    "X": ["##...##", ".##.##.", "..###..", "...#...", "..###..", ".##.##.", "##...##"],
    "Y": ["##...##", "##...##", ".##.##.", "..###..", "..###..", "..###..", "..###.."],
    "Z": ["#######", "....##.", "...##..", "..##...", ".##....", "##.....", "#######"],
    "0": [".#####.", "##..###", "##.###.", "####.##", "###..##", "##...##", ".#####."],
    "1": ["..###..", ".####..", "...##..", "...##..", "...##..", "...##..", ".######"],
    "2": [".#####.", "##...##", "....##.", "..###..", ".##....", "##.....", "#######"],
    "3": [".#####.", "##...##", ".....##", "..####.", ".....##", "##...##", ".#####."],
    "4": ["##...##", "##...##", "##...##", "#######", ".....##", ".....##", ".....##"],
    "5": ["#######", "##.....", "######.", ".....##", ".....##", "##...##", ".#####."],
    "6": [".#####.", "##.....", "######.", "##...##", "##...##", "##...##", ".#####."],
    "7": ["#######", "....##.", "...##..", "..##...", "..##...", "..##...", "..##..."],
    "8": [".#####.", "##...##", "##...##", ".#####.", "##...##", "##...##", ".#####."],
    "9": [".#####.", "##...##", "##...##", ".######", ".....##", "##...##", ".#####."],
    "-": [".......", ".......", ".......", ".#####.", ".......", ".......", "......."],
    " ": ["....", "....", "....", "....", "....", "....", "...."],
}

# Crisp 4x5/5x5 micro pixel font for optional subtitle bar.
GLYPHS_5 = {
    "A": [".##.", "#..#", "####", "#..#", "#..#"],
    "B": ["###.", "#..#", "###.", "#..#", "###."],
    "C": [".###", "#...", "#...", "#...", ".###"],
    "D": ["###.", "#..#", "#..#", "#..#", "###."],
    "E": ["####", "#...", "###.", "#...", "####"],
    "F": ["####", "#...", "###.", "#...", "#..."],
    "G": [".###", "#...", "#.##", "#..#", ".###"],
    "H": ["#..#", "#..#", "####", "#..#", "#..#"],
    "I": ["###", ".#.", ".#.", ".#.", "###"],
    "K": ["#..#", "#.#.", "##..", "#.#.", "#..#"],
    "L": ["#...", "#...", "#...", "#...", "####"],
    "M": ["#...#", "##.##", "#.#.#", "#...#", "#...#"],
    "N": ["#..#", "##.#", "#.##", "#..#", "#..#"],
    "O": [".##.", "#..#", "#..#", "#..#", ".##."],
    "P": ["###.", "#..#", "###.", "#...", "#..."],
    "R": ["###.", "#..#", "###.", "#.#.", "#..#"],
    "S": [".###", "#...", ".##.", "...#", "###."],
    "T": ["#####", "..#..", "..#..", "..#..", "..#.."],
    "U": ["#..#", "#..#", "#..#", "#..#", ".##."],
    "V": ["#...#", "#...#", "#...#", ".#.#.", "..#.."],
    "W": ["#...#", "#...#", "#.#.#", "##.##", "#...#"],
    "X": ["#..#", ".##.", ".##.", "#..#", "#..#"],
    "Y": ["#...#", ".#.#.", "..#..", "..#..", "..#.."],
    "Z": ["####", "..#.", ".#..", "#...", "####"],
    "0": [".##.", "#.##", "##.#", "#..#", ".##."],
    "1": [".#.", "##.", ".#.", ".#.", "###"],
    "4": ["#..#", "#..#", "####", "...#", "...#"],
    "6": [".###", "#...", "###.", "#..#", ".##."],
    "8": [".##.", "#..#", ".##.", "#..#", ".##."],
    "-": ["...", "...", "###", "...", "..."],
    " ": ["...", "...", "...", "...", "..."],
}

# (id, main_line, optional_subtitle)
LOGOS = [
    ("romakase", "ROMAKASE", ""),
    ("recent", "RECENT", "CONTINUE PLAYING"),
    ("nes", "NES", "8-BIT ENTERTAINMENT"),
    ("snes", "SUPER", "NINTENDO"),
    ("n64", "N64", "NINTENDO 64"),
    ("gb", "GAME BOY", ""),
    ("gbc", "GAME BOY", "COLOR"),
    ("gba", "GAME BOY", "ADVANCE"),
    ("megadrive", "MEGA DRIVE", "16-BIT"),
    ("mastersystem", "MASTER", "SYSTEM"),
    ("gamegear", "GAME GEAR", ""),
    ("pcengine", "PC ENGINE", ""),
    ("psx", "PLAYSTATION", ""),
]

ALIASES = {
    "famicom": "nes",
    "fds": "nes",
    "sfc": "snes",
    "sg-1000": "mastersystem",
    "genesis": "megadrive",
    "segacd": "megadrive",
    "megacd": "megadrive",
    "pcenginecd": "pcengine",
    "tg16": "pcengine",
    "tg-cd": "pcengine",
}


def raster_cells(text, glyphs, gap):
    cells = set()
    x = 0
    for ch in text:
        g = glyphs[ch]
        w = len(g[0])
        for y, row in enumerate(g):
            for c, bit in enumerate(row):
                if bit == "#":
                    cells.add((x + c, y))
        x += w + gap
    return cells, max(1, x - gap), len(next(iter(glyphs.values())))


def merge_rects(cells, unit, ox, oy):
    out = []
    for row in sorted({y for _, y in cells}):
        cols = sorted(x for x, y in cells if y == row)
        start = prev = cols[0]
        for col in cols[1:] + [None]:
            if col is None or col != prev + 1:
                out.append(
                    f'<rect x="{ox + start * unit:g}" y="{oy + row * unit:g}" '
                    f'width="{(prev - start + 1) * unit:g}" height="{unit:g}"/>'
                )
                start = col
            prev = col
    return "".join(out)


def build_logo_svg(title_text, main_line, sub_line):
    main_unit = 16
    sub_unit = 8
    m_cells, mw, mh = raster_cells(main_line, GLYPHS_7, 2)
    m_px_w = mw * main_unit
    m_px_h = mh * main_unit

    if sub_line:
        s_cells, sw, sh = raster_cells(sub_line, GLYPHS_5, 1)
        s_px_w = sw * sub_unit
        s_px_h = sh * sub_unit
        total_w = max(m_px_w, s_px_w)
        gap_y = 20
        total_h = m_px_h + gap_y + s_px_h
        m_ox = (total_w - m_px_w) / 2
        s_ox = (total_w - s_px_w) / 2
        body = (
            f'<g fill="#ffffff">'
            + merge_rects(m_cells, main_unit, m_ox, 0)
            + merge_rects(s_cells, sub_unit, s_ox, m_px_h + gap_y)
            + "</g>"
        )
    else:
        total_w = m_px_w
        total_h = m_px_h
        body = f'<g fill="#ffffff">{merge_rects(m_cells, main_unit, 0, 0)}</g>'

    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{total_w:g}" height="{total_h:g}" '
        f'viewBox="0 0 {total_w:g} {total_h:g}" shape-rendering="crispEdges">\n'
        f"  <title>{title_text}</title>\n"
        f"  {body}\n"
        f"</svg>\n"
    )


def main():
    os.makedirs(SVG_DIR, exist_ok=True)
    os.makedirs(PNG_DIR, exist_ok=True)
    has_rsvg = shutil.which("rsvg-convert") is not None

    for logo_id, main_line, sub_line in LOGOS:
        svg_text = build_logo_svg(logo_id, main_line, sub_line)
        svg_path = os.path.join(SVG_DIR, f"{logo_id}.svg")
        with open(svg_path, "w", encoding="utf-8") as fh:
            fh.write(svg_text)
        if has_rsvg:
            png_path = os.path.join(PNG_DIR, f"{logo_id}.png")
            subprocess.run(["rsvg-convert", "-h", "192", svg_path, "-o", png_path], check=True)

    for alias, target in ALIASES.items():
        link = os.path.join(PNG_DIR, f"{alias}.png")
        if os.path.lexists(link):
            os.unlink(link)
        os.symlink(f"{target}.png", link)

    print(f"make-system-logos: wrote {len(LOGOS)} original MIT logos")


if __name__ == "__main__":
    main()
