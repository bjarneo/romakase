"""Make the picture sheets of one game smaller: 256 colors for each sheet, with soft edges.

Usage: python tools/small.py SLUG [--keep NAME,NAME] [--to FOLDER]

Run it as the last step before a commit, because `tools/build.sh SLUG art` writes full pictures again.
A sheet that is small already stays as it is. Use --keep for sheets with soft edges that are drawn large,
such as floors: 256 colors break these edges. Needs the Python package `imagequant`.
"""
import argparse
import io
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import imagequant
from PIL import Image


def small(job):
    path, out = job
    image = Image.open(path)
    before = path.stat().st_size
    if image.mode == "P":
        return path.name, before, before, "is small already"
    result = imagequant.quantize_pil_image(image.convert("RGBA"), dithering_level=0.6, max_colors=256)
    data = io.BytesIO()
    result.save(data, "PNG", optimize=True)
    data = data.getvalue()
    if len(data) >= before:
        return path.name, before, before, "stays, the new file is not smaller"
    (out / path.name).write_bytes(data)
    return path.name, before, len(data), "smaller"


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("slug")
    parser.add_argument("--keep", default="")
    parser.add_argument("--to", type=Path)
    given = parser.parse_args()
    data = Path(__file__).resolve().parent.parent / given.slug / "data"
    keep = set(filter(None, given.keep.split(",")))
    sheets = [p for p in sorted(data.glob("*.png")) if p.stem not in keep]
    with ProcessPoolExecutor(6) as pool:
        rows = list(pool.map(small, [(p, given.to or data) for p in sheets]))
    for name, before, after, what in rows:
        print(f"{name:24} {before // 1024:6} KB  {after // 1024:6} KB  {what}")
    print(f"{'all':24} {sum(r[1] for r in rows) // 1024:6} KB  {sum(r[2] for r in rows) // 1024:6} KB")


if __name__ == "__main__":
    main()
