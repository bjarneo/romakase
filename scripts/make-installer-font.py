#!/usr/bin/env -S uv run --script
# /// script
# dependencies = ["pillow"]
# ///
"""Generate installer/font.hpp, the bitmap font of the installer.

The installer runs from the initramfs and needs no font library. Jersey 15 is a
pixel font with an em of 27 pixels, so one bitmap per character is exact.

Usage: scripts/make-installer-font.py
"""

import os

from PIL import ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONT = os.path.join(ROOT, "packages", "romakase-theme", "fonts", "Jersey15-Regular.ttf")
OUT = os.path.join(ROOT, "installer", "font.hpp")
EM = 27
FIRST, LAST = 32, 126

font = ImageFont.truetype(FONT, EM)
ascent, descent = font.getmetrics()
height = ascent + descent

rows = []
for code in range(FIRST, LAST + 1):
    char = chr(code)
    advance = round(font.getlength(char))
    left, top, right, bottom = font.getbbox(char, mode="1")
    mask = font.getmask(char, mode="1")
    bits = [0] * height
    for y in range(mask.size[1]):
        for x in range(mask.size[0]):
            if mask.getpixel((x, y)):
                assert 0 <= left + x < 32 and 0 <= top + y < height, char
                bits[top + y] |= 1 << (left + x)
    rows.append("    {%d, {%s}}," % (advance, ", ".join(hex(b) if b else "0" for b in bits)))

with open(OUT, "w") as f:
    f.write("// Regenerate with scripts/make-installer-font.py. Jersey 15, SIL Open Font License.\n")
    f.write("#pragma once\n\n#include <cstdint>\n\nnamespace rk {\n")
    f.write("inline constexpr int kFontFirst = %d, kFontLast = %d;\n" % (FIRST, LAST))
    f.write("inline constexpr int kFontHeight = %d, kFontBaseline = %d;\n" % (height, ascent))
    f.write("// Bit 0 of a row is the left pixel.\n")
    f.write("struct FontGlyph {\n    int advance;\n    std::uint32_t rows[kFontHeight];\n};\n")
    f.write("inline constexpr FontGlyph kFont[] = {\n%s\n};\n}\n" % "\n".join(rows))
print("wrote %s (%d rows, baseline %d)" % (os.path.relpath(OUT, ROOT), height, ascent))
