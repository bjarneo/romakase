#!/usr/bin/env python3
"""Put the files of a folder in a b2d program, so that the game is one file.

Usage: tools/pack.py PROGRAM FOLDER OUT.b2d

b2d can do this itself with B2D_PACK, but then each name starts with the name of
the folder. The games here load `font.ttf`, not `data/font.ttf`. This tool also
does not start the program, so it can pack a program for another processor.

The format is the one of native/files.c in b2d v0.8.0: the program, the files,
a list with the place, the size and the name of each file, and an end mark.
"""
import os
import struct
import sys

MAGIC = b"B2DPACK1"

if len(sys.argv) != 4:
    sys.exit(__doc__)
program, folder, out = sys.argv[1:]
with open(program, "rb") as f:
    body = f.read()
if body[-8:] == MAGIC:
    sys.exit(f"{program} is packed already")
names = sorted(
    os.path.relpath(os.path.join(top, name), folder)
    for top, _, files in os.walk(folder)
    for name in files
)
if not names:
    sys.exit(f"there are no files in {folder}")

at, entries = len(body), b""
with open(out + ".new", "wb") as f:
    f.write(body)
    for name in names:
        with open(os.path.join(folder, name), "rb") as one:
            data = one.read()
        if not data:
            sys.exit(f"{name} is empty")
        f.write(data)
        entries += struct.pack("<QQQ", at, len(data), len(name.encode())) + name.encode()
        at += len(data)
    f.write(entries + struct.pack("<QQ", at, len(names)) + MAGIC)
os.chmod(out + ".new", 0o755)
os.replace(out + ".new", out)
print(f"{out}: {len(names)} files, {os.path.getsize(out) / 1e6:.1f} MB")
