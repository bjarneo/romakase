"""Behind Ghost Carnival: a fair in the night. The picture is dark and soft, so that the table stands out."""
import math
import random

from floor0 import bunting, ghost, tent
from kit import *


def back():
    dice = random.Random(2)
    defs = '''<linearGradient id="sky" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#160a3a"/><stop offset=".5" stop-color="#3f1a72"/><stop offset=".85" stop-color="#a03a8a"/><stop offset="1" stop-color="#e0607a"/></linearGradient>
<radialGradient id="halo"><stop offset="0" stop-color="#fff0c0" stop-opacity=".8"/><stop offset="1" stop-color="#ffb0d0" stop-opacity="0"/></radialGradient>'''
    b = ['<rect width="1280" height="720" fill="url(#sky)"/>']
    for _ in range(110):
        b.append(dot(dice.uniform(0, 1280), dice.uniform(0, 420), dice.choice([1, 1.5, 2.2]), "#fff", extra=f'opacity="{dice.uniform(.3, .9):.2f}"'))
    b.append('<circle cx="1130" cy="140" r="190" fill="url(#halo)"/>' + dot(1130, 140, 70, "#ffe9b0") + dot(1108, 124, 13, "#eec67c") + dot(1150, 164, 18, "#eec67c") + dot(1148, 112, 8, "#eec67c"))
    for x, y, w in ((60, 120, 180), (930, 230, 200), (1120, 320, 170), (240, 260, 150)):
        b.append(f'<g fill="#7a3a9c" opacity=".55"><ellipse cx="{x}" cy="{y}" rx="{w}" ry="22"/><ellipse cx="{x + 40}" cy="{y - 16}" rx="{w * .5}" ry="22"/></g>')
    b.append(flat("M0,560 C100,500 200,540 330,500 C500,470 760,480 940,510 C1080,480 1180,520 1280,490 V720 H0 Z", "#2a1050"))
    # A roller coaster far away.
    d = "M-20,520 C60,520 90,360 160,360 C230,360 240,500 300,500 C360,500 380,420 430,420"
    b.append(line(d, "#1a0838", 9) + line(d, "#ff7db0", 3, 'opacity=".7"') + "".join(line(f"M{x},{y} V600", "#1a0838", 4) for x, y in ((30, 510), (70, 450), (110, 390), (160, 362), (210, 390), (250, 450), (300, 500), (350, 480))))
    b.append(tent(70, 660, 230, 220, "#b02a5c", "#e8c8c0") + tent(270, 680, 190, 170, "#25807e", "#e0d0c0", "#ff7db0"))
    b.append(tent(1010, 670, 210, 200, "#25807e", "#e0d0c0", "#ff7db0") + tent(1210, 660, 230, 230, "#b02a5c", "#e8c8c0"))
    b.append(bunting(-20, 60, 360, 40, 14, 40, ["#ffc83b", "#ff5a7d", "#58d6c8"]) + bunting(900, 40, 1300, 80, 14, 40, ["#58d6c8", "#ffc83b", "#ff5a7d"]))
    b.append(flat("M0,690 C300,650 900,650 1280,690 V720 H0 Z", "#170830"))
    b.append('<rect width="1280" height="720" fill="#12062a" opacity=".34"/>')
    return defs, "".join(b)
