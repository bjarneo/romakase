"""Draw the logo and the small pictures of the menus. tools/atlas.py starts this and gives the folder for the SVG files.

The pictures of the cars and the things come from art/icons, which art/icons.py makes from their real shapes.
"""
import base64
import math
import random
import sys
from pathlib import Path

sys.dont_write_bytecode = True
HERE = Path(__file__).parent
sys.path.insert(0, str(HERE))
from letters import Font  # noqa: E402

out = Path(sys.argv[1])
font = Font(HERE.parent / "data/font.ttf")
INK = "#1B1440"
DEFS = f"""
<linearGradient id="gold" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFF0A0"/><stop offset=".5" stop-color="#FFC93C"/><stop offset="1" stop-color="#EE9420"/></linearGradient>
<linearGradient id="silver" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFFFFF"/><stop offset="1" stop-color="#A9B8D8"/></linearGradient>
<linearGradient id="bronze" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFCE9C"/><stop offset="1" stop-color="#C9713C"/></linearGradient>
<linearGradient id="cream" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFFFFF"/><stop offset=".55" stop-color="#FFF3D2"/><stop offset="1" stop-color="#FFC98C"/></linearGradient>
<linearGradient id="sun" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFF3A4"/><stop offset="1" stop-color="#FFB52E"/></linearGradient>
<linearGradient id="wood" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#E79A5E"/><stop offset="1" stop-color="#A9552F"/></linearGradient>
<linearGradient id="sheet" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#7E8BFF"/><stop offset="1" stop-color="#4A4FD0"/></linearGradient>
<radialGradient id="beam" cx="1" cy=".55" r="1"><stop offset="0" stop-color="#FFEFA8" stop-opacity=".95"/><stop offset="1" stop-color="#FFD060" stop-opacity="0"/></radialGradient>
<filter id="line" x="-20%" y="-20%" width="140%" height="140%"><feMorphology in="SourceAlpha" operator="dilate" radius="4" result="d"/><feFlood flood-color="{INK}"/><feComposite in2="d" operator="in" result="o"/><feMerge><feMergeNode in="o"/><feMergeNode in="SourceGraphic"/></feMerge></filter>
"""


def save(name, body, w, h=None):
    h = h or w
    (out / f"{name}.svg").write_text(
        f'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" viewBox="{-w / 2} {-h / 2} {w} {h}"><defs>{DEFS}</defs><g id="{name}" data-pivot="0,0">{body}</g></svg>')


def star(r, inner=.5, turn=0.0, n=5):
    q = [(math.sin(math.pi * k / n + turn) * (r if k % 2 == 0 else r * inner), -math.cos(math.pi * k / n + turn) * (r if k % 2 == 0 else r * inner)) for k in range(2 * n)]
    return "M" + "L".join(f"{x:.1f},{y:.1f}" for x, y in q) + "Z"


def shape(d, fill, line=7, more=""):
    return f'<path d="{d}" fill="{fill}" stroke="{INK}" stroke-width="{line}" stroke-linejoin="round" stroke-linecap="round" {more}/>'


def word(text, size, fill, x=0, y=0, line=14, tilt=(), rise=(), tight=0.0, light=True):
    """Letters side by side with one outline around all of them."""
    letters, at = [], 0.0
    for i, ch in enumerate(text):
        d, w = font.path(ch, size)
        if ch != " ":
            letters.append((d, at, tilt[i % len(tilt)] if tilt else 0, rise[i % len(rise)] if rise else 0, w))
        at += w - tight
    at += tight
    q = ""
    for step in range(3 if light else 2):
        for d, lx, t, r, w in letters:
            place = f'transform="translate({x - at / 2 + lx:.1f},{y + r:.1f}) rotate({t},{w / 2:.1f},{-size * .35:.1f})"'
            if step == 0:
                q += f'<path d="{d}" transform="translate({x - at / 2 + lx:.1f},{y + r + line * .55:.1f}) rotate({t},{w / 2:.1f},{-size * .35:.1f})" fill="{INK}" stroke="{INK}" stroke-width="{line * 2}" stroke-linejoin="round"/>'
                q += f'<path d="{d}" {place} fill="{INK}" stroke="{INK}" stroke-width="{line * 2}" stroke-linejoin="round"/>'
            elif step == 1:
                q += f'<path d="{d}" {place} fill="{fill}"/>'
            else:
                q += f'<path d="{d}" {place} fill="none" stroke="#FFFFFF" stroke-opacity=".55" stroke-width="{size * .022:.1f}" stroke-dasharray="{size * .5:.0f} {size * 9:.0f}" stroke-linecap="round"/>'
    return q


def picture(name, size, x=0, y=0, flip=False):
    data = base64.b64encode((HERE / "icons" / f"{name}.png").read_bytes()).decode()
    turn = f'transform="translate({x},{y}) scale({-1 if flip else 1},1)"'
    return f'<g {turn} filter="url(#line)"><image x="{-size / 2}" y="{-size / 2}" width="{size}" height="{size}" xlink:href="data:image/png;base64,{data}"/></g>'


def face(x, y, k=1.0, smile=True, wink=False):
    q = ""
    for s in (-1, 1):
        if wink and s > 0:
            q += f'<path d="M{x + 6 * k},{y} q{7 * k},{-7 * k} {14 * k},0" fill="none" stroke="{INK}" stroke-width="{4 * k}" stroke-linecap="round"/>'
        else:
            q += f'<ellipse cx="{x + s * 13 * k}" cy="{y}" rx="{6 * k}" ry="{8 * k}" fill="{INK}"/><circle cx="{x + s * 13 * k + 2 * k}" cy="{y - 3 * k}" r="{2.4 * k}" fill="#fff"/>'
        q += f'<ellipse cx="{x + s * 24 * k}" cy="{y + 10 * k}" rx="{6 * k}" ry="{4 * k}" fill="#FF8FA8" opacity=".8"/>'
    if smile:
        q += f'<path d="M{x - 8 * k},{y + 11 * k} q{8 * k},{10 * k} {16 * k},0" fill="none" stroke="{INK}" stroke-width="{4 * k}" stroke-linecap="round"/>'
    return q


def logo():
    q = ""
    # The bed: two posts, the mattress and the blanket. The word stands on it, and below it is the dark.
    q += f'<circle cx="236" cy="-118" r="58" fill="url(#sun)" stroke="{INK}" stroke-width="9"/><path d="M236,-176 a58,58 0 0 1 0,116 a74,74 0 0 0 0,-116" fill="#F29A2A" opacity=".5"/>'
    q += face(230, -116, .9)
    q += shape("M182,-140 Q196,-198 262,-190 Q300,-184 322,-150 Q292,-164 268,-156 Q236,-172 182,-140Z", "#6E7BFF", 8)
    q += f'<circle cx="324" cy="-146" r="13" fill="#fff" stroke="{INK}" stroke-width="7"/>'
    for x, y, r, t in ((-268, -182, 24, .2), (-354, -36, 20, -.3), (330, -84, 20, .3), (352, 24, 15, .1)):
        q += f'<g transform="translate({x},{y})">{shape(star(r, .56, t), "url(#sun)", 8)}</g>'
    q += '<path d="M-300,96 H300 V176 H-300Z" fill="#0E0A2A"/>'
    q += '<path d="M52,150 L-286,100 V176 H-200Z" fill="url(#beam)"/>'
    for x, h in ((-318, 118), (318, 40)):
        q += shape(f"M{x - 17},{-h} q17,-20 34,0 V178 H{x - 17}Z", "url(#wood)", 9)
        q += f'<circle cx="{x}" cy="{-h - 18}" r="19" fill="#FFC93C" stroke="{INK}" stroke-width="9"/>'
    q += word("UNDER THE", 84, "url(#sun)", -46, -104, 9, (-6, 3, -3, 4, -4, 0, 4, -4, 5), (8, 2, -3, -7, -9, 0, -8, -3, 3), 0)
    q += shape("M-306,66 Q-306,48 -286,48 H286 Q306,48 306,66 V96 H-306Z", "#F4F1FF", 9)
    q += word("BED", 218, "url(#cream)", 0, 64, 12, (-4, 1, 4), (0, -5, 0), -6)
    # The blanket hangs down in waves.
    d = "M-306,62 H306 V108"
    for i in range(9):
        d += f" q-34,{26 if i % 2 == 0 else 14} -68,0"
    q += shape(d + "Z", "url(#sheet)", 9)
    rng = random.Random(3)
    for i in range(8):
        x = -266 + i * 76
        c = ("#FFC93C", "#FF7FA8", "#7CE0C0")[i % 3]
        q += f'<g transform="translate({x},{86 + rng.uniform(-3, 3):.1f}) rotate({rng.uniform(-20, 20):.0f})"><path d="{star(12, .5)}" fill="{c}"/></g>'
    q += f'<path d="M-296,72 H296" stroke="#fff" stroke-opacity=".5" stroke-width="5" stroke-dasharray="16 12" stroke-linecap="round"/>'
    q += picture("car0", 132, 110, 138)
    for x in (-206, -164):
        q += f'<ellipse cx="{x}" cy="150" rx="11" ry="13" fill="#D9FF7A"/><ellipse cx="{x + 2}" cy="151" rx="4" ry="9" fill="#0E0A2A"/>'
    save("logo", q, 760, 440)


def cup(name, thing):
    q = ""
    for s in (-1, 1):
        q += f'<path d="M{s * 40},-38 q{s * 44},-6 {s * 34},26 q{s * -8},24 {s * -40},26" fill="none" stroke="{INK}" stroke-width="22" stroke-linecap="round"/><path d="M{s * 40},-38 q{s * 44},-6 {s * 34},26 q{s * -8},24 {s * -40},26" fill="none" stroke="#FFC93C" stroke-width="9" stroke-linecap="round"/>'
    q += shape("M-10,30 H10 L14,56 H-14Z", "#EE9420", 7) + shape("M-36,54 H36 Q42,54 42,62 V74 H-42 V62 Q-42,54 -36,54Z", "url(#wood)", 7)
    q += shape("M-50,-58 H50 Q52,34 0,38 Q-52,34 -50,-58Z", "url(#gold)", 8) + '<path d="M-36,-48 Q-38,-4 -18,18" fill="none" stroke="#fff" stroke-opacity=".8" stroke-width="8" stroke-linecap="round"/>'
    save(name, q + thing, 200)


def button(name, body, w=90):
    save(name, body, w + 20)


logo()
cup("cup0", shape("M-26,-34 Q0,-44 26,-34 Q34,-14 26,6 Q0,14 -26,6 Q-34,-14 -26,-34Z", "#FFFFFF", 5) + '<path d="M-14,-20 q6,-6 12,0 M4,-20 q6,-6 12,0" fill="none" stroke="#1B1440" stroke-width="4" stroke-linecap="round"/><path d="M-5,-6 q5,5 10,0" fill="none" stroke="#1B1440" stroke-width="4" stroke-linecap="round"/>')
cup("cup1", shape("M8,-40 A26,26 0 1 0 22,4 A22,22 0 0 1 8,-40Z", "#FFFFFF", 5) + f'<g transform="translate(20,-20)">{shape(star(11), "#fff", 4)}</g>')
for i, (c, r) in enumerate((("url(#gold)", "#E8415A"), ("url(#silver)", "#4F7BFF"), ("url(#bronze)", "#35B47A"))):
    q = shape("M-30,-58 H-4 L10,-6 H-14Z", r, 7) + shape("M30,-58 H4 L-10,-6 H14Z", r, 7)
    save(f"medal{i + 1}", q + f'<circle cx="0" cy="18" r="38" fill="{c}" stroke="{INK}" stroke-width="8"/><circle cx="0" cy="18" r="27" fill="none" stroke="#fff" stroke-opacity=".6" stroke-width="4"/>' + word(str(i + 1), 46, "#FFFFFF", 0, 34, 4, light=False), 150)
save("lock", f'<path d="M-20,-8 V-26 a20,20 0 0 1 40,0 V-8" fill="none" stroke="{INK}" stroke-width="22"/><path d="M-20,-8 V-26 a20,20 0 0 1 40,0 V-8" fill="none" stroke="url(#silver)" stroke-width="9"/>' + shape("M-32,-10 H32 Q38,-10 38,-3 V32 Q38,40 30,40 H-30 Q-38,40 -38,32 V-3 Q-38,-10 -32,-10Z", "url(#gold)", 7) + f'<circle cy="10" r="7" fill="{INK}"/><path d="M0,10 V26" stroke="{INK}" stroke-width="7" stroke-linecap="round"/>', 120)
# How to drive: a chick in its egg, a happy car, and a rocket star.
save("level0", f'<circle cy="-8" r="42" fill="#FFD84A" stroke="{INK}" stroke-width="8"/><path d="M-6,-50 q-4,-14 -14,-14 M2,-50 q0,-16 10,-18" stroke="{INK}" stroke-width="6" fill="none" stroke-linecap="round"/>' + face(0, -14, 1.0, False) + shape("M-10,-4 H10 L0,10Z", "#FF9A3A", 5) + shape("M-46,8 L-32,22 L-16,8 L0,22 L16,8 L32,22 L46,8 Q50,58 0,60 Q-50,58 -46,8Z", "#FFFFFF", 8), 150)
save("level1", picture("car7", 112), 150)
save("level2", '<path d="M-62,30 q20,-8 36,-6 M-66,6 q22,-6 34,-4" stroke="#FFC93C" stroke-width="8" stroke-linecap="round" fill="none"/>' + picture("car6", 116, 6, 0), 170)
save("item1", f'<circle r="44" fill="#4F9BFF" stroke="{INK}" stroke-width="8"/><path d="M-34,14 Q-10,-34 34,-16 Q8,4 -4,34 Q-24,32 -34,14Z" fill="#FFD84A"/><path d="M-22,-32 Q8,-22 14,30 Q30,20 36,2 Q14,-34 -22,-32Z" fill="#FF6A8A" opacity=".9"/><ellipse cx="-15" cy="-20" rx="13" ry="8" fill="#fff" transform="rotate(-35 -15 -20)"/>', 120)
for i in range(2, 6):
    save(f"item{i}", picture(f"item{i}", 92), 120)
save("box", picture("box", 92), 120)
for i in range(8):
    save(f"car{i}", picture(f"car{i}", 118), 150)
save("star", shape(star(27, .52), "url(#sun)", 7) + face(0, 0, .55), 70)
save("star0", f'<path d="{star(27, .52)}" fill="#2B2560" stroke="{INK}" stroke-width="7" stroke-linejoin="round"/><path d="{star(17, .52)}" fill="#4A4390"/>', 70)
flag = "".join(f'<rect x="{-24 + i * 14}" y="{-44 + j * 13}" width="14" height="13" fill="{"#1B1440" if (i + j) % 2 else "#fff"}"/>' for i in range(5) for j in range(4))
save("race", f'<path d="M-32,-52 V56" stroke="{INK}" stroke-width="18" stroke-linecap="round"/><path d="M-32,-52 V56" stroke="#FFC93C" stroke-width="6" stroke-linecap="round"/><rect x="-26" y="-46" width="74" height="56" rx="6" fill="#fff" stroke="{INK}" stroke-width="8"/>{flag}<rect x="-24" y="-44" width="70" height="52" rx="4" fill="none" stroke="{INK}" stroke-width="5"/>', 150)
save("watch", f'<rect x="-9" y="-62" width="18" height="18" rx="4" fill="#FF5B6E" stroke="{INK}" stroke-width="7"/><circle cy="6" r="44" fill="url(#silver)" stroke="{INK}" stroke-width="8"/><circle cy="6" r="33" fill="#fff" stroke="{INK}" stroke-width="4"/><path d="M0,6 V-18 M0,6 L15,14" stroke="{INK}" stroke-width="7" stroke-linecap="round"/><circle cy="6" r="5" fill="#FF5B6E"/>', 150)
for name, k in (("left", -1), ("right", 1)):
    save(name, shape(f"M{k * 20},0 L{k * -14},-26 V26Z", "url(#sun)", 8), 80)
pad = "M-16,-46 H16 V-16 H46 V16 H16 V46 H-16 V16 H-46 V-16 H-16Z"
for name, lit in (("pad", 0), ("pad_l", -1), ("pad_r", 1)):
    q = shape(pad, "#F2F0FF", 8) + '<circle r="10" fill="#CFCBEA"/>'
    for s in (-1, 1):
        q += f'<path d="M{s * 38},0 L{s * 24},-9 V9Z" fill="{"#FF7A3A" if s == lit else INK}"/><path d="M0,{s * 38} L-9,{s * 24} H9Z" fill="#CFCBEA"/>'
    if lit:
        q += f'<rect x="{16 if lit > 0 else -46}" y="-16" width="30" height="32" fill="#FFC93C" opacity=".45"/>'
    save(name, q, 120)
save("tick", '<path d="M-20,2 L-6,16 L22,-16" fill="none" stroke="#1B1440" stroke-width="22" stroke-linecap="round" stroke-linejoin="round"/><path d="M-20,2 L-6,16 L22,-16" fill="none" stroke="#7CF08A" stroke-width="10" stroke-linecap="round" stroke-linejoin="round"/>', 80)
