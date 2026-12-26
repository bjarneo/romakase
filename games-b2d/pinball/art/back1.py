"""Behind Mad Doctor: the wall of the laboratory, with shelves, a window and machines."""
import math
import random

from kit import *


def jar(x, y, w, h, c, thing):
    return (f'<rect x="{x - w / 2}" y="{y - h}" width="{w}" height="{h}" rx="9" fill="#c8f4ec" fill-opacity=".28" stroke="{INK}" stroke-width="5"/><rect x="{x - w / 2 + 4}" y="{y - h * .76}" width="{w - 8}" height="{h * .76 - 4}" rx="6" fill="{c}" opacity=".85"/>'
            + thing + f'<rect x="{x - w / 2 - 3}" y="{y - h - 9}" width="{w + 6}" height="13" rx="4" fill="#7a5a48" stroke="{INK}" stroke-width="4"/>' + line(f"M{x - w * .3},{y - h * .7} V{y - h * .3}", "#fff", 4, 'opacity=".5"'))


def back():
    dice = random.Random(3)
    defs = '''<linearGradient id="wall" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#123238"/><stop offset="1" stop-color="#0a1a20"/></linearGradient><radialGradient id="glow"><stop offset="0" stop-color="#8dff4a" stop-opacity=".5"/><stop offset="1" stop-color="#8dff4a" stop-opacity="0"/></radialGradient>
<linearGradient id="storm" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#1c2a66"/><stop offset="1" stop-color="#5a5ab0"/></linearGradient>'''
    b = ['<rect width="1280" height="720" fill="url(#wall)"/>']
    for y in range(0, 15):
        for x in range(-1, 14):
            if dice.random() < .5:
                b.append(f'<rect x="{x * 100 + (y % 2) * 50 + 3}" y="{y * 48 + 3}" width="94" height="42" rx="7" fill="{dice.choice(["#1b454a", "#173c42", "#1f4d50"])}"/>')
    for wx in (190, 1096):
        b.append(shape(f"M{wx - 92},{330} V{140} A92,92 0 0 1 {wx + 92},{140} V{330} Z", "#3d5a62", 8) + f'<path d="M{wx - 74},{314} V{140} A74,74 0 0 1 {wx + 74},{140} V{314} Z" fill="url(#storm)" stroke="{INK}" stroke-width="6"/>')
        b.append(flat(f"M{wx - 70},{312} L{wx - 40},{270} L{wx - 20},{290} L{wx + 14},{240} L{wx + 40},{282} L{wx + 70},{260} V312 Z", "#141c40"))
        b.append(line(f"M{wx},{66} V{314} M{wx - 74},{190} H{wx + 74}", INK, 12) + line(f"M{wx},{66} V{314} M{wx - 74},{190} H{wx + 74}", "#6d929b", 5))
    for x0, x1, y in ((10, 340, 450), (930, 1270, 450), (10, 340, 590), (930, 1270, 590)):
        b.append(f'<rect x="{x0}" y="{y}" width="{x1 - x0}" height="16" rx="4" fill="#5a3f34" stroke="{INK}" stroke-width="5"/>')
        x = x0 + 34
        while x < x1 - 20:
            w, h = dice.randint(34, 54), dice.randint(56, 92)
            c = dice.choice(["#7ce02a", "#b98bff", "#ff8a2a", "#27b6e8"])
            k = dice.randint(0, 2)
            thing = [dot(x, y - h * .34, 11, "#fff", 4) + dot(x + 2, y - h * .34, 5, "#2f7de0") + dot(x + 2, y - h * .34, 2.4, INK), shape(f"M{x - 12},{y - h * .30} c-2,-16 24,-16 24,0 c0,12 -24,12 -24,0 Z", "#ff9ab0", 4) + line(f"M{x - 6},{y - h * .36} q6,5 0,8 M{x + 5},{y - h * .38} q-6,5 1,9", INK, 2.4), "".join(dot(x + dice.randint(-10, 10), y - dice.randint(12, 40), 4, "#e6ffb8") for _ in range(5))][k]
            b.append(jar(x, y, w, h, c, thing))
            x += w + dice.randint(16, 30)
    b.append('<circle cx="180" cy="520" r="260" fill="url(#glow)"/><circle cx="1100" cy="520" r="260" fill="url(#glow)"/>')
    b.append(flat("M0,660 H1280 V720 H0 Z", "#0a1418") + line("M0,660 H1280", INK, 7))
    b.append('<rect width="1280" height="720" fill="#04100f" opacity=".40"/>')
    return defs, "".join(b)
