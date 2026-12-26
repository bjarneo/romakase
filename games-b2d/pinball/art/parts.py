"""The parts that move, and what stands above the floor. Each one has the point that it turns around."""
import math
from pathlib import Path

import geo
from floor0 import ghost, tent
from floor1 import gear
from floor2 import coral, fish, shell
from kit import *

LIST = {}


def part(name, box, body, pivot="0,0", defs="", scale=1.5):
    """box: x y w h. The atlas makes 2 pixels for each unit, times data-scale."""
    LIST[name] = (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{box}" data-scale="{scale / 2}"><defs>{defs}</defs>'
                  f'<g id="{name}" data-pivot="{pivot}">{body}</g></svg>')


def write(out):
    for name, svg in LIST.items():
        (Path(out) / f"{name}.svg").write_text(svg)


# ------------------------------------------------------------------ the parts that every table has

def flipper(name, base, shade, light, rubber, badge):
    d = "M-2,-11 A11,11 0 0 0 -2,11 L80.6,7 A7,7 0 0 0 80.6,-7 Z"
    part(name, "-20 -22 116 44", shape(d, rubber, 5) + shape("M-1,-6.500 A6.5,6.5 0 0 0 -1,6.500 L79,3.200 A3.2,3.2 0 0 0 79,-3.200 Z", base, 2.500)
         + flat("M-1,6.500 L79,3.200 A3.2,3.2 0 0 0 82,0 L-7,2 A6.5,6.5 0 0 0 -1,6.500 Z", shade) + line("M6,-3.800 L70,-1.600", light, 2.200) + dot(0, 0, 6, badge, 2.500) + dot(-1.5, -1.5, 1.800, "#fff"))


flipper("flip0", "#fff3e0", "#e3b9c8", "#ffffff", "#ff3f6c", "#ffc83b")
flipper("flip1", "#c9ff7a", "#7cc42e", "#ffffff", "#7b3fe0", "#58d6ff")
flipper("flip2", "#ffd28a", "#e08f4a", "#ffffff", "#18b5c4", "#ff7db0")

SLING = "M99,664 A6,6 0 0 0 93,671 L93,750 A8,8 0 0 0 97,757 L150,783 A5,5 0 0 0 158,777 L105,668 A6,6 0 0 0 99,664 Z"


def sling(name, base, shade, light, picture):
    part(name, "80 650 90 146", f'<path d="{SLING}" fill="#000" opacity=".35" transform="translate(4,8)"/>' + shape(SLING, base, 5)
         + f'<g clip-path="url(#c)">{flat("M93,720 L170,800 L80,800 Z", shade)}{picture}</g>' + line("M99,672 L99,745", light, 3) + dot(101, 676, 5, "#e8eef5", 2.5) + dot(101, 747, 5, "#e8eef5", 2.5) + dot(147, 771, 5, "#e8eef5", 2.5),
         "98,668", f'<clipPath id="c"><path d="{SLING}"/></clipPath>')


sling("sling0", "#ff4f7d", "#c22458", "#ffc0d2", "".join(flat(f"M93,{660 + i * 30} L170,{700 + i * 30} L170,{714 + i * 30} L93,{674 + i * 30} Z", "#ffeed8", 'opacity=".9"') for i in range(4)))
sling("sling1", "#7ce02a", "#3fa51b", "#e6ffb8", "".join(flat(f"M93,{650 + i * 24} L170,{720 + i * 24} L170,{730 + i * 24} L93,{660 + i * 24} Z", "#20181c", 'opacity=".75"') for i in range(6)))
sling("sling2", "#ff8a5c", "#d2503e", "#ffe0c8", "".join(dot(x, y, r, "#ffe0c8", extra='opacity=".85"') for x, y, r in ((106, 700, 4), (104, 722, 6), (120, 735, 4), (112, 748, 5), (130, 760, 5))))


def apron(name, base, shade, light, picture):
    d = "M8,966 V868 L44,862 L58,812 L150,858 C180,874 208,902 214,966 Z"
    e = "M512,966 V868 L476,862 L462,812 L370,858 C340,874 312,902 306,966 Z"
    body = "".join(f'<path d="{q}" fill="#000" opacity=".35" transform="translate(0,-5)"/>' + shape(q, base, 6) for q in (d, e))
    body += flat("M8,966 V930 C80,900 160,910 212,948 L214,966 Z M512,966 V930 C440,900 360,910 308,948 L306,966 Z", shade)
    body += line("M64,824 L148,866 C172,878 192,898 200,926 M456,824 L372,866 C348,878 328,898 320,926", light, 3)
    part(name, "0 800 520 160", body + picture, "0,0")


apron("apron0", "#6b2fa8", "#4a1c7c", "#ffc83b", ghost(92, 900, .74, -8) + ghost(428, 900, .74, 8, mood=1) + "".join(shape(star_path(x, y, r), "#ffc83b", 3) for x, y, r in ((146, 892, 11), (374, 892, 11), (40, 914, 9), (480, 914, 9))))
apron("apron1", "#3d5a62", "#29434b", "#7dff5a", gear(92, 902, 27, 10, "#a9c9d0", 9, 4) + gear(130, 926, 18, 8, "#6d929b", 6, 4) + gear(428, 902, 27, 10, "#a9c9d0", 9, 4) + gear(390, 926, 18, 8, "#6d929b", 6, 4))
apron("apron2", "#1f5f9a", "#14447a", "#4fe0e6", shell(88, 900, .8, "#ff9ac0", "#fff", -10) + shell(432, 900, .8, "#ff9ac0", "#fff", 10) + coral(140, 912, .42, "#ff9a4a", "#ffe0b0") + coral(380, 912, .42, "#c56bff", "#efd0ff"))


def ramp(name, i, k, how, scale=1.35, cut=None):
    fine = geo.TABLES[i].paths[k][0]
    pts = [(x, y) for x, y, _ in fine][cut or 0:]
    xs, ys = [p[0] for p in pts], [p[1] for p in pts]
    box = f"{min(xs) - 34:.0f} {min(ys) - 34:.0f} {max(xs) - min(xs) + 68:.0f} {max(ys) - min(ys) + 68:.0f}"
    part(name, box, how(pts), "0,0", scale=scale)


def side(pts, i, d):
    a, b = pts[max(0, i - 1)], pts[min(len(pts) - 1, i + 1)]
    l = math.hypot(b[0] - a[0], b[1] - a[1]) or 1
    return (pts[i][0] - (b[1] - a[1]) / l * d, pts[i][1] + (b[0] - a[0]) / l * d)


def track(base, shade, light, tie, step=2):
    def how(pts):
        ties = "".join(line(P([side(pts, i, -14), side(pts, i, 14)]), INK, 9) + line(P([side(pts, i, -13), side(pts, i, 13)]), tie, 4.500) for i in range(1, len(pts), step))
        rails = ""
        for d in (-13, 13):
            r = P([side(pts, i, d) for i in range(len(pts))])
            rails += strokes(r, (INK, 9), (shade, 5)) + f'<g transform="translate(-.6,-.8)">{strokes(r, (base, 3.4), (light, 1.2))}</g>'
        return ties + rails
    return how


def tube(edge, glass, light, ring):
    def how(pts):
        d = P(pts)
        body = f'<path d="{d}" fill="none" stroke="{glass}" stroke-opacity=".20" stroke-width="31" stroke-linejoin="round"/>'
        for s in (-15, 15):
            r = P([side(pts, i, s) for i in range(len(pts))])
            body += strokes(r, (INK, 6), (edge, 3))
        body += f'<path d="{P([side(pts, i, -8) for i in range(len(pts))])}" fill="none" stroke="#fff" stroke-opacity=".75" stroke-width="3" stroke-linecap="round" stroke-dasharray="46 14 12 30"/>'
        body += f'<path d="{P([side(pts, i, 10) for i in range(len(pts))])}" fill="none" stroke="{light}" stroke-opacity=".55" stroke-width="2.4" stroke-linecap="round" stroke-dasharray="30 60"/>'
        for i in range(2, len(pts) - 1, 11):
            c = P([side(pts, i, -17), side(pts, i, 17)])
            body += line(c, INK, 11) + line(c, ring, 6) + line(P([side(pts, i, -14), side(pts, i, -4)]), "#fff", 2.4)
        return body
    return how


def slide(edge, base, light):
    def how(pts):
        body = f'<path d="{P(pts)}" fill="none" stroke="{base}" stroke-opacity=".42" stroke-width="30" stroke-linejoin="round" stroke-linecap="butt"/>'
        for i in range(3, len(pts) - 1, 4):
            a, m, c = side(pts, i, -12), pts[min(len(pts) - 1, i + 1)], side(pts, i, 12)
            body += line(f"M{a[0]:.1f},{a[1]:.1f} Q{m[0]:.1f},{m[1]:.1f} {c[0]:.1f},{c[1]:.1f}", light, 2.4, 'opacity=".6"')
        for s in (-15, 15):
            r = P([side(pts, i, s) for i in range(len(pts))])
            body += strokes(r, (INK, 10), (edge, 6)) + f'<g transform="translate(-.8,-1)">{line(r, light, 1.8)}</g>'
        return body
    return how


def eel(pts):
    """The long body of an eel is the tube. Its head is where the ball goes in."""
    n = len(pts)
    left, right = [], []
    for i in range(n):
        w = 17 * min(1, (n - i) / 14 + .25)
        left.append(side(pts, i, -w))
        right.append(side(pts, i, w))
    d = P(left + right[::-1], True)
    body = f'<path d="{d}" fill="#8f5bff" fill-opacity=".34" stroke="{INK}" stroke-width="7" stroke-linejoin="round"/><path d="{d}" fill="none" stroke="#b98bff" stroke-width="3" stroke-linejoin="round"/>'
    for i in range(5, n - 2, 4):
        a, b, c = side(pts, i, -13), side(pts, i, -5), side(pts, i + 1, -9)
        body += dot(*c, 2.6, "#ffe14a", extra='opacity=".9"')
        if i % 8 == 1:
            body += line(P([side(pts, i, 6), side(pts, i, 13)]), "#ffe14a", 4, 'opacity=".9"')
    fin = [side(pts, i, 17) for i in range(8, 30)]
    out = [side(pts, i, 27 + 4 * math.sin(i * 1.4)) for i in range(8, 30)]
    body = shape(P(fin + out[::-1], True), "#ff7db0", 4) + body
    return body


ramp("ramp0a", 0, 0, track("#ff9a3c", "#c25a14", "#ffe0a0", "#7a4a2a"))
ramp("ramp0b", 0, 1, track("#c9d6ff", "#7d86c8", "#ffffff", "#5b2a8c"))
ramp("ramp1a", 1, 0, tube("#9ff5ff", "#8fe8ff", "#7dff5a", "#ffb52e"))
ramp("ramp1b", 1, 1, tube("#d6b8ff", "#b98bff", "#ffffff", "#8dff4a"))
ramp("ramp2a", 2, 0, slide("#ff6fa8", "#ff9ac0", "#ffe0ee"))
ramp("ramp2b", 2, 1, eel)


def target(name, body):
    part(name, "-40 -40 80 80", body)


# ------------------------------------------------------------------ Ghost Carnival

disc = dot(0, 0, 101, "#7a1f58", 6) + "".join(flat(P([(0, 0), (97 * math.cos(math.radians(a)), 97 * math.sin(math.radians(a))), (97 * math.cos(math.radians(a + 15)), 97 * math.sin(math.radians(a + 15))), (97 * math.cos(math.radians(a + 30)), 97 * math.sin(math.radians(a + 30)))], True), "#ffeed8" if (a // 30) % 2 else "#ff5a7d") for a in range(0, 360, 30))
disc += '<circle r="97" fill="none" stroke="#7a1f58" stroke-width="12"/><circle r="38" fill="#7a1f58" stroke="#1d1420" stroke-width="4"/><circle r="70" fill="none" stroke="#1d1420" stroke-opacity=".22" stroke-width="14"/>' + "".join(dot(97 * math.cos(math.radians(a)), 97 * math.sin(math.radians(a)), 4, "#ffd86b", 2) for a in range(0, 360, 20))
part("disc", "-110 -110 220 220", disc, scale=1.35)
part("pole", "-40 -46 80 80", '<ellipse cx="3" cy="8" rx="27" ry="24" fill="#000" opacity=".35"/>' + dot(0, 0, 25, "#ffc83b", 5) + "".join(flat(P([(0, -8), (22 * math.cos(math.radians(a)), 22 * math.sin(math.radians(a))), (22 * math.cos(math.radians(a + 30)), 22 * math.sin(math.radians(a + 30)))], True), "#e23a63") for a in range(0, 360, 60))
     + dot(0, 0, 23, "none") + shape("M-5,-8 L0,-30 L5,-8 Z", "#ffe7a0", 4) + dot(0, -32, 6, "#ff5a7d", 4) + dot(-2, -34, 1.800, "#fff"))
part("horse", "-44 -56 88 88", '<ellipse cx="3" cy="8" rx="24" ry="20" fill="#000" opacity=".35"/>' + dot(0, 0, 21, "#ffc83b", 5) + dot(0, 0, 14.5, "#58d6c8", 3)
     + line("M0,6 V-50", INK, 8) + line("M0,6 V-50", "#ffe7a0", 4)
     + shape("M-17,2 C-24,-14 -14,-22 -2,-21 C2,-30 8,-40 18,-40 C17,-36 20,-34 25,-30 C30,-25 29,-20 23,-20 C18,-20 15,-18 14,-12 C14,-4 12,2 9,4 L7,-3 C0,-1 -6,-1 -11,-3 Z", "#eaf4ff", 4.500)
     + flat("M-11,-3 C-6,-1 0,-1 7,-3 L9,4 C12,2 14,-4 14,-12 C8,-8 -8,-6 -18,-8 C-19,-4 -18,0 -17,2 Z", "#a9bdf0")
     + shape("M10,-37 C2,-36 -5,-28 -5,-19 C1,-21 6,-25 7,-28 Z", "#ff5a9c", 3) + shape("M-17,-14 C-27,-14 -29,-6 -26,0 C-24,-5 -20,-7 -16,-6 Z", "#ff5a9c", 3)
     + dot(17, -30, 2.4, INK) + shape("M-7,-20 L4,-20 L4,-11 L-6,-11 Z", "#ffc83b", 2.500))
part("clown", "-90 -110 180 170", shape("M-26,-34 L-8,-92 C4,-100 14,-90 18,-84 L26,-34 Z", "#58d6c8", 5) + flat("M10,-88 C16,-86 18,-84 18,-84 L26,-34 L8,-34 Z", "#2fa39a") + "".join(line(d, "#ffc83b", 5) for d in ("M-20,-52 L21,-58", "M-15,-68 L19,-74")) + dot(4, -96, 11, "#ffc83b", 5) + dot(1, -99, 3.500, "#fff6d0")
     + shape("M-36,-4 C-40,-38 -20,-50 0,-50 C20,-50 40,-38 36,-4 C24,-22 -24,-22 -36,-4 Z", "#fff3e6", 5) + flat("M36,-4 C40,-38 20,-50 8,-50 C24,-42 30,-28 26,-14 C30,-10 34,-8 36,-4 Z", "#e4c3d0")
     + shape("M-26,-20 C-30,-34 -20,-44 -13,-44 C-5,-44 -4,-32 -6,-22 Z", "#8fe0ff", 3) + shape("M26,-20 C30,-34 20,-44 13,-44 C5,-44 4,-32 6,-22 Z", "#8fe0ff", 3)
     + oval(-14, -30, 7.500, 9.500, "#fff", 3.500) + oval(14, -30, 7.500, 9.500, "#fff", 3.500) + line("M-26,-46 L-9,-41 M26,-46 L9,-41", INK, 5))
part("nose", "-20 -20 40 40", dot(0, 0, 11, "#ff2f4f", 4.500) + '<path d="M10,2 A11,11 0 0 1 -6,9 A14,14 0 0 0 10,2 Z" fill="#b3122f"/><ellipse cx="-4" cy="-4" rx="3.500" ry="2.600" fill="#fff"/>')
part("teeth", "-60 -40 120 80", shape("M-36,-10 C-20,-22 20,-22 36,-10 L34,14 C18,24 -18,24 -34,14 Z", "#ffffff", 5) + line("M-34,2 C-16,10 16,10 34,2 M-18,-15 V16 M0,-18 V20 M18,-15 V16", INK, 3))
target("bottle", '<ellipse cx="2" cy="16" rx="13" ry="5" fill="#000" opacity=".35"/>' + shape("M-4,-20 H4 V-10 C10,-6 11,-2 11,2 V12 C11,16 8,17 5,17 H-5 C-8,17 -11,16 -11,12 V2 C-11,-2 -10,-6 -4,-10 Z", "#36d18c", 4)
       + flat("M4,-10 C10,-6 11,-2 11,2 V12 C11,16 8,17 5,17 H1 C6,12 6,-2 2,-9 Z", "#1c8f66") + flat("M-9,1 H9 V10 H-9 Z", "#fff3e0") + line("M-7,-2 V-4", "#d5ffe8", 3) + shape("M-5,-24 H5 V-19 H-5 Z", "#ffc83b", 3) + dot(0, 5.500, 2.500, "#ff5a7d"))
target("ring", '<ellipse rx="17" ry="7" fill="none" stroke="#1d1420" stroke-width="10"/><ellipse rx="17" ry="7" fill="none" stroke="#ff5a7d" stroke-width="5"/><path d="M-15,-4 A17,7 0 0 1 4,-7" stroke="#ffd0dc" stroke-width="2.400" fill="none" stroke-linecap="round"/>')
target("ticket", shape("M-7,-17 H8 V17 H-7 Z", "#ffc83b", 4) + flat("M2,-17 H8 V17 H2 Z", "#e09a28") + shape(star_path(0, 0, 7), "#fff3e0", 2))
target("train", '<ellipse cx="2" cy="6" rx="34" ry="17" fill="#000" opacity=".3"/>' + shape("M-30,-13 H16 C28,-13 34,-6 34,0 C34,6 28,13 16,13 H-30 Z", "#2c2350", 5) + shape("M-30,-16 H-8 V16 H-30 Z", "#ff5a7d", 4.500) + flat("M-30,8 H-8 V16 H-30 Z", "#c22458")
       + shape("M-25,-10 H-13 V10 H-25 Z", "#ffe7a0", 3) + dot(10, 0, 8, "#c9d6ff", 4) + dot(10, 0, 3.500, INK) + dot(30, 0, 6, "#ffe14a", 3.500) + line("M-4,-9 H18", "#6b5bb0", 3))
target("wagon", '<ellipse cx="2" cy="6" rx="27" ry="17" fill="#000" opacity=".3"/>' + shape("M-24,-15 H22 C26,-15 26,15 22,15 H-24 C-28,15 -28,-15 -24,-15 Z", "#58d6c8", 5) + shape("M-17,-9 H15 V9 H-17 Z", "#1d1230", 3) + flat("M-24,9 H22 C24,9 24,15 22,15 H-24 Z", "#2fa39a"))
target("ghost", ghost(0, 0, .86))
target("ghost2", ghost(0, 0, .86, color="#ffd9f0", shade="#e08fc8", mood=1))


def spinner(name, base, light, mark):
    part(name, "-30 -14 60 28", shape("M-17,-8 H17 V8 H-17 Z", base, 4) + line("M-13,-4 H13", light, 2.4) + mark)


spinner("spin0", "#ffc83b", "#fff3c0", shape(star_path(0, 1, 6), "#ff5a7d", 1.6))
spinner("spin1", "#ffc21f", "#fff3c0", line("M-8,6 L-2,-6 M2,6 L8,-6", "#20181c", 4))
spinner("spin2", "#4fe0e6", "#ffffff", oval(0, 1, 7, 3.5, "#fff", 1.6) + dot(0, 1, 2, INK))

# ------------------------------------------------------------------ Mad Doctor

part("coil", "-50 -60 100 100", '<ellipse cx="4" cy="8" rx="28" ry="24" fill="#000" opacity=".35"/>' + dot(0, 0, 23, "#3d5a62", 5) + dot(0, 0, 17, "#8a4bff", 4) + '<path d="M16,4 A17,17 0 0 1 -10,13 A22,22 0 0 0 16,4 Z" fill="#5a2fb0"/>'
     + "".join(shape(f"M{-11 + i * 1.2:.1f},{-3 - i * 7} C{-6 + i},{2 - i * 7} {6 - i},{2 - i * 7} {11 - i * 1.2:.1f},{-3 - i * 7} L{10 - i * 1.2:.1f},{-9 - i * 7} C{6 - i},{-5 - i * 7} {-6 + i},{-5 - i * 7} {-10 + i * 1.2:.1f},{-9 - i * 7} Z", "#ff9a3c", 3) for i in range(4))
     + dot(0, -39, 13, "#d7f6ff", 5) + '<path d="M12,-37 A13,13 0 0 1 -5,-27 A17,17 0 0 0 12,-37 Z" fill="#7fb8d8"/><ellipse cx="-5" cy="-44" rx="4" ry="3" fill="#fff"/>')
SKIN, SHADE = "#c3a6ff", "#8c6be0"
part("m_head", "-60 -60 120 120", shape("M-24,-6 C-34,-20 -44,-18 -48,-12 C-48,2 -38,10 -26,8 Z M24,-6 C34,-20 44,-18 48,-12 C48,2 38,10 26,8 Z", SKIN, 4.500) + flat("M28,-4 C34,-13 40,-13 44,-10 C43,-1 36,5 28,4 Z M-28,-4 C-34,-13 -40,-13 -44,-10 C-43,-1 -36,5 -28,4 Z", "#ff8fb8")
     + shape("M-26,-14 C-26,-36 26,-36 26,-14 L30,8 C28,32 -28,32 -30,8 Z", SKIN, 5) + flat("M26,-14 L30,8 C28,32 -4,31 -14,26 C12,24 20,4 16,-28 C23,-26 26,-21 26,-14 Z", SHADE)
     + shape("M-27,-12 L-34,-32 L-19,-27 L-16,-48 L-3,-32 L8,-51 L14,-31 L31,-39 L27,-12 C16,-25 -14,-25 -27,-12 Z", "#b6ff4a", 4.500) + line("M-14,-30 L-12,-38 M8,-32 L9,-40", "#ecffc4", 3)
     + line("M-16,17 C-6,12 6,12 16,17", INK, 4) + shape("M-12,15 L-9,6 L-5,14 Z M6,13 L10,5 L13,15 Z", "#fff", 2.6) + line("M-22,-6 L-14,-12 M-20,-12 L-15,-6", "#5b3fa8", 2.6))
part("m_eyes", "-40 -20 80 40", dot(-10, 0, 8, "#fff6c0", 4) + dot(11, 0, 6.500, "#fff6c0", 4) + dot(-9, 1, 3, INK) + dot(11, 1, 2.6, INK))
part("m_lids", "-40 -20 80 40", line("M-17,1 C-13,5 -7,5 -3,1 M5,1 C8,5 14,5 17,1", INK, 4))
part("m_chest", "-60 -50 120 100", shape("M-40,-26 C-20,-34 20,-34 40,-26 L34,24 C18,31 -18,31 -34,24 Z", "#ff8a3c", 5.500) + flat("M40,-26 L34,24 C18,31 0,31 -12,29 C16,24 24,0 20,-31 C28,-30 34,-29 40,-26 Z", "#d65f1f")
     + shape("M-14,-30 L0,-6 L14,-30 Z", SKIN, 4) + line("M-26,6 L-12,2 M-24,1 L-22,9 M-17,-1 L-15,7", "#ffe0a0", 2.6) + dot(12, 8, 11, "#2a1230", 3.500))
part("m_heart", "-24 -24 48 48", shape("M0,9 C-14,0 -10,-11 -4,-9 C-1,-8 0,-5 0,-4 C0,-5 1,-8 4,-9 C10,-11 14,0 0,9 Z", "#ff3f6c", 3) + dot(-4, -4, 1.800, "#ffd0dc"))
part("m_arm", "-20 -24 100 48", shape("M-6,-12 C8,-16 30,-14 40,-12 L40,12 C30,14 8,16 -6,12 Z", "#ff8a3c", 5) + flat("M-6,12 C8,16 30,14 40,12 L40,3 C26,6 8,6 -6,3 Z", "#d65f1f")
     + shape("M38,-10 C46,-16 60,-16 64,-10 C70,-8 70,-2 66,-1 C70,2 68,7 64,7 C64,12 58,14 52,12 C46,13 40,12 38,9 Z", SKIN, 4.500) + line("M54,-3 H66 M54,5 H64", INK, 2.6) + line("M4,-6 L14,-7", "#ffc08a", 3))
part("m_legs", "-20 -40 110 80", shape("M-6,-24 L44,-22 L44,-4 L4,-2 L4,2 L44,4 L44,22 L-6,24 Z", "#3f5fae", 5.500) + flat("M-6,24 L44,22 L44,12 L-6,12 Z M4,-2 L44,-4 L44,-11 L0,-10 Z", "#2c4384")
     + shape("M42,-26 H58 C66,-26 66,-4 58,-2 H42 Z", "#33263f", 4.500) + shape("M42,2 H58 C66,4 66,26 58,26 H42 Z", "#33263f", 4.500) + line("M48,-21 H57 M48,7 H57", "#6b5a7c", 3))
target("strap", shape("M-5,-26 H5 V26 H-5 Z", "#8a5b3a", 4) + shape("M-7,-5 H7 V5 H-7 Z", "#ffc83b", 3))
target("plate", shape("M-14,-7 H14 V7 H-14 Z", "#7dff5a", 4) + line("M-10,-3 H10", "#e6ffd0", 2.6))
target("lever", shape("M-7,-16 H8 V16 H-7 Z", "#a9c9d0", 4) + flat("M2,-16 H8 V16 H2 Z", "#6d929b") + dot(0, 0, 6, "#ff4338", 3) + dot(-2, -2, 1.800, "#ffd0c8"))
part("fan", "-34 -34 68 68", dot(0, 0, 27, "#122226", 4.500) + "".join(at(0, 0, shape("M0,0 C-10,-6 -10,-20 0,-23 C8,-20 6,-8 0,0 Z", "#b98bff", 3), turn=a) for a in (0, 90, 180, 270)) + dot(0, 0, 6, "#ffc21f", 3))

# ------------------------------------------------------------------ Deep Sea Witch

part("octo", "-90 -100 180 170", '<ellipse cx="6" cy="14" rx="58" ry="50" fill="#000" opacity=".3"/>' + shape("M-46,16 C-62,-24 -44,-70 0,-72 C44,-70 62,-24 46,16 C36,42 -36,42 -46,16 Z", "#ff6a5a", 6.500)
     + flat("M10,-70 C46,-64 60,-22 46,16 C36,42 -20,42 -38,28 C16,30 40,-20 10,-70 Z", "#cf3a4c") + flat("M40,26 C30,40 -20,42 -38,28 C-10,34 24,32 40,26 Z", "#a02846")
     + "".join(oval(x, y, a, b, "#ffb08a", extra='opacity=".9"') for x, y, a, b in ((-24, -46, 9, 6), (-6, -58, 5, 3.500), (-36, -28, 4, 6), (22, -48, 5, 4))) + dot(-30, 14, 8, "#ff9ab0", extra='opacity=".8"') + dot(30, 14, 8, "#ff9ab0", extra='opacity=".8"'))
part("octo_eye", "-30 -30 60 60", oval(0, 0, 14, 17, "#fff", 5))
part("octo_pupil", "-20 -20 40 40", oval(0, 0, 7, 9, INK) + dot(-2.5, -4, 2.8, "#fff"))
part("octo_lid", "-30 -30 60 60", flat("M-16,2 C-16,-22 16,-22 16,2 Z", "#ff6a5a") + line("M-15,2 C-8,8 8,8 15,2", INK, 5))
part("octo_mouth", "-30 -20 60 40", shape("M-13,-5 C-8,10 8,10 13,-5 C5,-1 -5,-1 -13,-5 Z", "#7a1638", 4) + flat("M-5,3 C-2,0 3,0 6,2 C3,6 -2,6 -5,3 Z", "#ff8fa3"))
part("sucker", "-34 -34 68 68", '<ellipse cx="3" cy="6" rx="20" ry="18" fill="#000" opacity=".3"/>' + dot(0, 0, 18, "#ff6a5a", 5) + '<path d="M17,3 A18,18 0 0 1 -10,14 A23,23 0 0 0 17,3 Z" fill="#cf3a4c"/>' + dot(0, 0, 10.5, "#ffe0c8", 3.5) + dot(0, 0, 4.500, "#ff7db0", 2.4) + dot(-6, -11, 2.8, "#ffd0c0"))
part("lid", "-70 -60 140 80", shape("M-46,0 V-16 C-44,-38 44,-38 46,-16 V0 Z", "#a5642e", 5.500) + flat("M46,0 V-16 C44,-30 26,-34 8,-33 C28,-28 32,-14 30,0 Z", "#77421c") + shape("M-46,-8 H46 V0 H-46 Z", "#ffc83b", 4) + shape("M-34,-28 H-24 V0 H-34 Z M24,-28 H34 V0 H24 Z", "#ffc83b", 3.500)
     + shape("M-9,-12 H9 V6 C9,12 -9,12 -9,6 Z", "#ffe7a0", 4) + dot(0, -2, 3, INK) + line("M0,-2 V5", INK, 3))
part("gold", "-60 -30 120 50", "".join(dot(x, y, 8, c, 3.500) for x, y, c in ((-34, 0, "#ffc83b"), (-20, -7, "#ffe14a"), (-5, -10, "#ffc83b"), (12, -8, "#ffe14a"), (26, -4, "#ffc83b"), (36, 2, "#ffe14a"), (-26, 4, "#ffe14a"), (-10, 2, "#ffc83b"), (6, 3, "#ffe14a"), (20, 5, "#ffc83b"))) + shape("M-4,-16 L4,-22 L12,-16 L4,-6 Z", "#ff5a9c", 3))
swirl = "".join(at(0, 0, f'<path d="M0,0 C14,-6 26,6 22,22 C16,42 -14,52 -36,40 C-20,46 6,36 12,20 C16,10 8,2 0,0 Z" fill="{c}" opacity="{o}"/>', 1.35, a) for a, c, o in ((0, "#9ff5ff", .75), (120, "#9ff5ff", .75), (240, "#9ff5ff", .75), (60, "#ffffff", .45), (180, "#ffffff", .45), (300, "#ffffff", .45)))
part("whirl", "-80 -80 160 160", swirl)
target("clam", '<ellipse cx="2" cy="12" rx="15" ry="6" fill="#000" opacity=".3"/>' + shell(0, 0, .62, "#ff9ac0", "#fff"))
target("starfish", shape(star_path(0, 0, 18, 5, .5, -90), "#ffb52e", 4.500) + "".join(dot(9 * math.cos(math.radians(a)), 9 * math.sin(math.radians(a)), 1.800, "#fff0c0") for a in range(-90, 270, 72)) + dot(-3, -1, 1.800, INK) + dot(3, -1, 1.800, INK))
part("bubble", "-24 -24 48 48", '<circle r="18" fill="#c8fff6" fill-opacity=".22" stroke="#e8ffff" stroke-width="3"/><path d="M-11,-5 A12,12 0 0 1 -2,-12" stroke="#fff" stroke-width="4" stroke-linecap="round" fill="none"/><circle cx="8" cy="8" r="2.600" fill="#fff" opacity=".8"/>')
part("fish_a", "-50 -30 100 60", fish(0, 0, .8, "#ffb52e", "#ff6f3c"))
part("fish_b", "-50 -30 100 60", fish(0, 0, .8, "#7dff9a", "#22a06a"))
part("eel_head", "-50 -40 100 80", shape("M-30,-17 C-10,-26 18,-26 30,-12 C36,-4 36,4 30,12 C18,26 -10,26 -30,17 Z", "#8f5bff", 5.500) + flat("M-30,17 C-10,26 18,26 30,12 C16,16 -8,14 -30,6 Z", "#6636c8") + dot(12, -13, 7, "#ffe14a", 4) + dot(12, 13, 7, "#ffe14a", 4) + dot(14, -13, 2.6, INK) + dot(14, 13, 2.6, INK) + shape("M22,-7 L31,-4 L31,4 L22,7 Z", "#2a1030", 3))
part("star", "-30 -30 60 60", shape(star_path(0, 0, 22), "#ffe14a", 5) + dot(-5, -5, 2.6, "#fff"))
part("bolt", "-30 -40 60 80", shape("M6,-30 L-16,4 H-3 L-8,30 L16,-6 H3 Z", "#ffe14a", 5))
importlib_figures = __import__("figures")
importlib_figures.add(part)
