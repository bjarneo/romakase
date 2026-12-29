"""Draw data/fx.png: small pictures in fields of 64 pixels, which the game draws in large numbers with `g.many`.

    ~/.cache/romakase-b2d/venv/bin/python art/make_fx.py
"""
import subprocess
import sys

sys.dont_write_bytecode = True
from pathlib import Path

from pen import INK, dot, line, path, star

DATA = Path(__file__).resolve().parent.parent / "data"
W = "#ffffff"


def sparkle(r):
    return f"M0,{-r} Q{r * .14},{-r * .14} {r},0 Q{r * .14},{r * .14} 0,{r} Q{-r * .14},{r * .14} {-r},0 Q{-r * .14},{-r * .14} 0,{-r} Z"


# A shell with a pearl in it, so that nobody takes it for a soap ball.
SHELL = "M0,25 L-9,21 C-29,15 -32,-8 -21,-15 C-18,-26 -7,-29 0,-23 C7,-29 18,-26 21,-15 C32,-8 29,15 9,21 Z"
PEARL = path(SHELL, "#ff8f4e", INK, 5) + path("M0,21 L-8,17 C-25,12 -27,-6 -18,-12 C-10,2 10,2 18,-12 C27,-6 25,12 8,17 Z", "#e8602e") + line("M-13,-19 L-8,-8 M0,-21 V-9 M13,-19 L8,-8", "#ffc48a", 3.6) + dot(0, 3, 14.6, None, INK) + dot(0, 3, 11.4, None, "#f3a9cc") + dot(-1.4, 1.4, 9.4, None, "#fff3fa") + dot(-4, -1.4, 3.4, 2.6, W, turn=-30)

# The number of each picture is its place in this list. White ones get their colour from the game.
CELLS = [
    dot(0, 0, 30, None, W),                                                                      # 0 a disc
    dot(0, 0, 25, None, "none", W, 9),                                                           # 1 a thick ring
    dot(0, 0, 28, None, "none", W, 3.4),                                                         # 2 a thin ring
    path(sparkle(30), W),                                                                        # 3 a sparkle
    dot(0, 0, 26, None, "#d6fbff", INK, 4, more='fill-opacity=".45"') + path("M-16,-3 A16,16 0 0 1 -2,-16", "none", W, 6) + dot(11, 11, 3.4, None, W),  # 4 a bubble
    PEARL,                                                                                       # 5 a pearl in its shell
    dot(0, 0, 30, None, INK) + dot(0, 0, 24, None, "#ffc7df") + dot(-2.5, -3.6, 20, None, W) + path("M-2,13 A15,15 0 0 0 13,-3", "none", "#ffc7df", 4) + dot(-9, -10.5, 5, 3.4, "#bdf1ff", turn=-35),  # 6 a soap ball
    dot(0, 0, 30, None, INK) + dot(0, 0, 24, None, "#8b5fd8") + dot(-2.5, -3.6, 20, None, "#c9a2ff") + dot(-9, -10.5, 6, 4, W, turn=-35),  # 7 the soap of a foe
    path("M0,-28 C10,-10 17,-2 17,9 A17,17 0 0 1 -17,9 C-17,-2 -10,-10 0,-28 Z", W),             # 8 a drop
    path("M-22,-12 L18,-18 L22,12 L-18,18 Z", W),                                                # 9 a piece of paper
    path(star(0, 2, 30, 5, 0.5), W),                                                             # 10 a star
    path("M0,26 C-34,2 -30,-24 -13,-24 C-4,-24 0,-18 0,-13 C0,-18 4,-24 13,-24 C30,-24 34,2 0,26 Z", W),  # 11 a heart
    path("M-28,4 Q-14,-12 0,2 Q14,-12 28,4 Q14,-3 0,9 Q-14,-3 -28,4 Z", W),                       # 12 a small wave
    path("M-26,10 A28,28 0 0 1 26,10 A34,34 0 0 0 -26,10 Z", W),                                  # 13 a bow of foam
    dot(0, 0, 30, None, INK) + dot(0, 0, 24, None, "#4fe0c0") + path("M-20,-8 Q0,4 20,-10 M-20,8 Q0,20 18,8", "none", W, 7) + dot(-9, -13, 5, 3.4, W, turn=-35),  # 14 toothpaste
    dot(0, 0, 30, None, W, more='fill-opacity=".28"') + dot(0, 0, 21, None, W, more='fill-opacity=".4"') + dot(0, 0, 12, None, W),  # 15 a light
]
HIGH = (len(CELLS) + 7) // 8 * 64
body = "".join(f'<svg x="{i % 8 * 64}" y="{i // 8 * 64}" width="64" height="64" viewBox="-32 -32 64 64"><g>{c}</g></svg>' for i, c in enumerate(CELLS))
svg = f'<svg xmlns="http://www.w3.org/2000/svg" width="512" height="{HIGH}">{body}</svg>'
subprocess.run(["rsvg-convert", "-o", str(DATA / "fx.png")], input=svg.encode(), check=True)
print("fx:", len(CELLS), "pictures")
