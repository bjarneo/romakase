"""Turn the drawings of a game into one picture sheet.

art/*.svg holds parts: each `<g id="name" data-pivot="x,y">` directly in the root is one part. The pivot is the point
that the part turns around, in the units of the SVG. Without it, the pivot is the middle of the part. art/make.py can
write more SVG files: it gets the name of an empty folder. The result is data/art.png and data/art.txt, with
one line for each part: name x y w h pivot_x pivot_y, in pixels of the sheet. The first line is the scale.

A part with the name `fill` is ground that repeats at all four edges.

With art/grit.py, each finished part goes through its function `grit(name, picture, scale)` first.

A large game can have more than one sheet: each art/sheet_NAME.py works like art/make.py, and makes data/NAME.png and
data/NAME.txt. `atlas.py GAME SCALE NAME` makes only that one.
"""
import importlib.util
import re
import subprocess
import sys
import tempfile
import xml.etree.ElementTree as ET
from concurrent.futures import ThreadPoolExecutor
from io import BytesIO
from pathlib import Path

from PIL import Image

SVG = "http://www.w3.org/2000/svg"
GAP = 8
ET.register_namespace("", SVG)
ET.register_namespace("xlink", "http://www.w3.org/1999/xlink")


def render(job):
    head, defs, part, scale = job
    root = ET.Element(f"{{{SVG}}}svg", head)
    for d in defs:
        root.append(d)
    root.append(part)
    _, _, w, h = map(float, head["viewBox"].split())
    out = subprocess.run(["rsvg-convert", "-w", str(round(w * scale)), "-h", str(round(h * scale))],
                         input=ET.tostring(root), capture_output=True, check=True).stdout
    return Image.open(BytesIO(out)).convert("RGBA")


def main():
    game = Path(sys.argv[1])
    scale = float(sys.argv[2]) if len(sys.argv) > 2 else 2.0
    only = sys.argv[3] if len(sys.argv) > 3 else ""
    sheets = sorted((game / "art").glob("sheet_*.py"))
    for s in sheets:
        if only in ("", s.stem[6:]):
            make(game, scale, s, [], s.stem[6:])
    if not sheets:
        make(game, scale, game / "art/make.py", sorted((game / "art").glob("*.svg")), "art")


def make(game, scale, script, files, sheet_name):
    with tempfile.TemporaryDirectory() as made:
        if script.exists():
            subprocess.run([sys.executable, str(script), made], check=True)
        files = files + sorted(Path(made).glob("*.svg"))
        jobs, names = [], []
        for f in files:
            root = ET.parse(f).getroot()
            head = {"viewBox": root.get("viewBox")}
            k = float(root.get("data-scale", "1")) * scale
            defs = [e for e in root if e.tag in (f"{{{SVG}}}defs", f"{{{SVG}}}style")]
            for part in root:
                if part.tag == f"{{{SVG}}}g" and part.get("id") and part.get("data-skip") is None:
                    jobs.append((head, defs, part, k))
                    names.append((part.get("id"), part.get("data-pivot"), head["viewBox"], k))
    with ThreadPoolExecutor(8) as pool:
        pictures = list(pool.map(render, jobs))
    look = game / "art/grit.py"
    if look.exists():
        spec = importlib.util.spec_from_file_location("grit", look)
        grit = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(grit)
        with ThreadPoolExecutor(8) as pool:
            pictures = list(pool.map(lambda j: grit.grit(j[0][0], j[1], j[0][3]), zip(names, pictures)))
    seen, parts = set(), []
    for (name, pivot, box, k), im in zip(names, pictures):
        if name in seen:
            sys.exit(f"two parts have the name {name}")
        seen.add(name)
        if not re.fullmatch(r"[A-Za-z0-9_.-]+", name):
            sys.exit(f"bad name: {name}")
        cut = im.getbbox()
        if cut is None:
            sys.exit(f"{name} is empty")
        vx, vy, _, _ = map(float, box.split())
        x, y = ((cut[0] + cut[2]) / 2, (cut[1] + cut[3]) / 2)
        if pivot:
            px, py = map(float, pivot.split(","))
            x, y = (px - vx) * k, (py - vy) * k
        parts.append((name, im.crop(cut), x - cut[0], y - cut[1], k))
    parts.sort(key=lambda p: (-p[1].height, p[0]))
    wide = max(1024, max(p[1].width for p in parts) + 2 * GAP)
    while True:
        x = y = GAP
        row, places = 0, []
        for _, im, _, _, _ in parts:
            if x + im.width + GAP > wide:
                x, y, row = GAP, y + row + GAP, 0
            places.append((x, y))
            x, row = x + im.width + GAP, max(row, im.height)
        high = y + row + GAP
        if high <= wide * 1.2 or wide >= 4096:
            break
        wide = min(4096, wide + 256)
    if high > 4096:
        sys.exit(f"the sheet is {wide} by {high}: make the drawings smaller")
    sheet = Image.new("RGBA", (wide, high))
    lines = [f"scale {scale:g}"]
    for (name, im, px, py, k), at in zip(parts, places):
        if name == "fill":
            # The ground repeats, so it goes on into the gap. Without this, thin lines show between its tiles on a small screen.
            big = Image.new("RGBA", (im.width + 12, im.height + 12))
            for n in range(9):
                big.paste(im, (6 + (n % 3 - 1) * im.width, 6 + (n // 3 - 1) * im.height))
            sheet.paste(big, (at[0] - 6, at[1] - 6))
        sheet.paste(im, at)
        lines.append(f"{name} {at[0]} {at[1]} {im.width} {im.height} {px:.1f} {py:.1f} {k:g}")
    out = game / "data"
    out.mkdir(exist_ok=True)
    sheet.save(out / f"{sheet_name}.png", optimize=True)
    (out / f"{sheet_name}.txt").write_text("\n".join(lines) + "\n")
    print(f"{sheet_name}: {len(parts)} parts, {wide} by {high}, {(out / f'{sheet_name}.png').stat().st_size // 1024} KB")


main()
