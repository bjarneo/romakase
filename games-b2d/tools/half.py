"""Copy the data of a game for a small screen: each picture sheet has half the size, and a quarter of the memory.

Usage: python tools/half.py DATA OUT

Only a sheet with a list NAME.txt beside NAME.png becomes smaller, because the list holds the place of each part.
All other files stay as they are.
"""
import shutil
import sys
from pathlib import Path

from PIL import Image


def half(data: Path, out: Path) -> None:
    shutil.copytree(data, out, dirs_exist_ok=True)
    for png in sorted(data.glob("*.png")):
        names = png.with_suffix(".txt")
        if not names.exists():
            continue
        image = Image.open(png).convert("RGBA")
        wide, high = image.size
        # An even size keeps each part at exactly half of its place.
        full = Image.new("RGBA", (wide + wide % 2, high + high % 2))
        full.paste(image, (0, 0))
        small = full.convert("RGBa").resize((full.width // 2, full.height // 2), Image.Resampling.BOX).convert("RGBA")
        small.save(out / png.name, optimize=True)
        lines = []
        for line in names.read_text().splitlines():
            f = line.split(" ")
            if len(f) >= 8:
                f[1:8] = [f"{float(v) / 2:g}" for v in f[1:8]]
            lines.append(" ".join(f))
        (out / names.name).write_text("\n".join(lines) + "\n")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    half(Path(sys.argv[1]), Path(sys.argv[2]))
