"""Behind Deep Sea Witch: the deep water, with pillars of a lost town."""
import random

from floor2 import coral, weed
from kit import *


def pillar(x, y, h, w, broken):
    top = f"L{x + w * .5},{y - h} L{x + w * .1},{y - h - 14} L{x - w * .2},{y - h + 12} L{x - w * .5},{y - h - 6}" if broken else f"L{x + w * .5},{y - h} L{x - w * .5},{y - h}"
    b = shape(f"M{x - w * .5},{y} L{x + w * .5},{y} {top} Z", "#3f7f9c", 6) + flat(f"M{x + w * .12},{y} L{x + w * .5},{y} L{x + w * .5},{y - h + 4} L{x + w * .12},{y - h + 2} Z", "#285f80")
    b += "".join(line(f"M{x + w * k},{y - 8} V{y - h + 18}", "#1f4f6e", 4) for k in (-.25, 0, .25)) + f'<rect x="{x - w * .68}" y="{y - 20}" width="{w * 1.36}" height="22" rx="5" fill="#3f7f9c" stroke="{INK}" stroke-width="6"/>'
    if not broken:
        b += f'<rect x="{x - w * .7}" y="{y - h - 20}" width="{w * 1.4}" height="24" rx="5" fill="#3f7f9c" stroke="{INK}" stroke-width="6"/>'
    return b


def back():
    dice = random.Random(6)
    defs = '<linearGradient id="deep" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#1ba3b8"/><stop offset=".4" stop-color="#135c96"/><stop offset="1" stop-color="#0a1c50"/></linearGradient>'
    b = ['<rect width="1280" height="720" fill="url(#deep)"/>']
    for x, w in ((40, 60), (190, 40), (330, 70), (900, 60), (1060, 44), (1190, 80)):
        b.append(flat(f"M{x},0 H{x + w} L{x + w * 2 - 80},720 H{x - w - 80} Z", "#c8fff6", 'opacity=".12"'))
    b.append(flat("M0,520 C120,470 260,520 400,500 C700,480 900,520 1040,490 C1140,470 1220,500 1280,480 V720 H0 Z", "#14407c"))
    b.append(pillar(70, 640, 330, 66, False) + pillar(230, 650, 200, 60, True) + pillar(1010, 650, 240, 60, True) + pillar(1190, 640, 380, 70, False))
    b.append(shape("M22,300 H282 L262,268 H42 Z", "#3f7f9c", 6) if False else "")
    b.append(flat("M0,640 C200,600 420,650 640,630 C860,610 1080,650 1280,620 V720 H0 Z", "#b08a5e") + line("M0,640 C200,600 420,650 640,630 C860,610 1080,650 1280,620", INK, 6) + flat("M0,680 C220,650 460,690 700,668 C920,650 1100,690 1280,664 V720 H0 Z", "#8a6446"))
    b.append(weed(140, 670, 260, "#249a5a", 20) + weed(320, 670, 180, "#59a83a") + weed(930, 670, 230, "#249a5a", -20) + weed(1110, 670, 170, "#59a83a"))
    b.append(coral(40, 660, 1.2, "#d85a80", "#ffd0dc") + coral(290, 668, .9, "#a050d8", "#efd0ff") + coral(980, 666, 1.0, "#e0803c", "#ffe0b0") + coral(1250, 660, 1.3, "#d85a80", "#ffd0dc", 0, True))
    for _ in range(40):
        x, y, r = dice.uniform(0, 1280), dice.uniform(20, 600), dice.choice([3, 5, 8])
        b.append(f'<circle cx="{x:.0f}" cy="{y:.0f}" r="{r}" fill="none" stroke="#d8ffff" stroke-width="2" opacity=".45"/>')
    b.append('<rect width="1280" height="720" fill="#041030" opacity=".30"/>')
    return defs, "".join(b)
