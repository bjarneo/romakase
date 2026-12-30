"""The sheet for the menus: the logo, eyes, buttons, soap and small signs. `tools/build.sh ducks art ui` draws it."""
import sys

sys.dont_write_bytecode = True
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from letters import Font  # noqa: E402
from pen import INK, Sheet, at, box, dot, line, oval, path, smooth, star  # noqa: E402

OUT = Path(sys.argv[1])
FONT = Font(Path(__file__).resolve().parent.parent / "data/font.ttf")


def letter(s, name, d, w, base, shade, hi, inner=""):
    """One letter of the logo: a thick edge, a darker lower part, and a white shine. Its pivot is its foot in the middle."""
    s.n += 1
    c = f"{s.name}{s.n}"
    s.defs.append(f'<clipPath id="{c}"><path d="{d}"/></clipPath>')
    body = f'<g transform="translate({-w / 2:.1f} 0)">' + path(d, INK, INK, 23) + f'<g transform="translate(0 9)">{path(d, INK, INK, 23)}</g>' + path(d, "#ffffff", "#ffffff", 9) + path(d, shade)
    body += f'<g clip-path="url(#{c})"><g transform="translate(-3 -10)">{path(d, base)}</g>{inner}<g opacity=".95">{path(d, "none", hi, 9)}</g><g transform="translate(6 8)">{path(d, base)}{inner}</g></g></g>'
    s.part(name, body, (0, 0))


def logo():
    s = Sheet("logo", (-120, -160, 240, 215), 0.72)
    for i, ch in enumerate("Duck"):
        d, w = FONT.path(ch, 168)
        low = path("M-20,-52 C10,-68 26,-36 48,-52 C66,-66 84,-34 106,-52 C124,-64 140,-40 180,-52 V30 H-20 Z", "#ffb21a") + path("M-20,-24 C6,-38 24,-10 46,-22 C66,-34 86,-8 108,-22 C126,-32 144,-12 180,-22 V30 H-20 Z", "#f7930f")
        letter(s, f"a{i}", d, w, "#ffd928", "#ea7a0c", "#fff6b0", low)
        s.part(f"wa{i}", f'<rect x="0" y="0" width="{w:.1f}" height="4" fill="#fff"/>')
    for i, ch in enumerate("Armada"):
        d, w = FONT.path(ch, 132)
        low = path("M-20,-40 C10,-54 26,-26 48,-40 C66,-52 84,-26 106,-40 C124,-50 140,-30 170,-40 V30 H-20 Z", "#ff5f94")
        letter(s, f"b{i}", d, w, "#ff86b4", "#d83a78", "#ffd6e6", low)
        s.part(f"wb{i}", f'<rect x="0" y="0" width="{w:.1f}" height="4" fill="#fff"/>')
    s.save(OUT)


def eyes():
    s = Sheet("eyes", (-30, -30, 60, 60), 2.2)
    s.part("eye", dot(0, 0, 13.6, 16.6, INK) + dot(0, 0, 10.4, 13.4, "#fff"))
    s.part("pupil", dot(0, 0, 6.6, 8.6, INK) + dot(-2.2, -3.4, 2.7, 3.1, "#fff") + dot(2.6, 3.4, 1.3, 1.5, "#fff"))
    s.part("shut", line("M-10,1 Q0,9 10,1", INK, 5.2))
    s.part("glad", line("M-10,5 Q0,-12 10,5", INK, 5.4))
    s.part("dizzy", dot(0, 0, 13.6, 14.6, INK) + dot(0, 0, 10.4, 11.4, "#fff") + line("M0,0 C2,-3 5,-1 4.4,2 C3.6,6 -2,6.4 -4.6,3 C-7.6,-1.6 -4,-7.4 1,-7.6 C5,-7.6 8,-5 8.4,-2", INK, 2.6))
    s.part("brow", line("M-11,-4 L10,4", INK, 6.6))
    s.part("lash", line("M-9,-9 L-15,-14 M-11,-3 L-18,-6", INK, 3.6))
    s.save(OUT)


def soap_ball(x, y, r):
    return dot(x, y, r + 4, None, INK) + dot(x, y, r, None, "#ffa9ce") + dot(x - r * .1, y - r * .14, r * .84, None, "#ffffff") + path(f"M{x - r * .1},{y + r * .5} A{r * .62},{r * .62} 0 0 0 {x + r * .5},{y - r * .06}", "none", "#ffc7df", r * .16) + dot(x - r * .4, y - r * .45, r * .2, r * .14, "#bdf1ff", turn=-35)


def bubble(x, y, r, w=3.4):
    return dot(x, y, r, None, "#c9f6ff", INK, w * 1.5, more='fill-opacity=".55"') + path(f"M{x - r * .62},{y - r * .12} A{r * .64},{r * .64} 0 0 1 {x - r * .06},{y - r * .63}", "none", "#fff", r * .17) + dot(x + r * .42, y + r * .42, r * .12, None, "#fff")


def ringer(x, y, r, turn=0):
    """The soap boomerang."""
    d = "M-24,10 C-26,-14 -10,-26 14,-24 C22,-23 23,-13 15,-11 C1,-8 -7,-1 -10,12 C-12,21 -23,20 -24,10 Z"
    return at(x, y, path(d, INK, INK, 8) + path(d, "#7ff0cf") + path("M-20,8 C-20,-10 -8,-20 13,-19", "none", "#ffffff", 4), turn, r / 24)


def signs():
    s = Sheet("signs", (-60, -60, 120, 120), 1.0)
    s.part("soap0", soap_ball(0, 0, 20))
    s.part("soap1", soap_ball(0, 0, 36))
    s.part("soap2", soap_ball(-19, 14, 15) + soap_ball(19, 14, 15) + soap_ball(0, -17, 15))
    s.part("soap3", ringer(4, 4, 34))
    s.part("soap4", bubble(0, 0, 36))
    st = star(0, 3, 44, 5, 0.52)
    s.part("star", path(st, INK, INK, 14) + path(st, "#ffb01c", "#ffb01c", 5) + path(star(-1, 0, 40, 5, 0.54), "#ffd93a", "#ffd93a", 5) + dot(-13, -13, 6, 9, "#fff", turn=35))
    s.part("star_off", path(st, INK, INK, 14) + path(st, "#3f5a8a", "#3f5a8a", 5) + path(star(-1, 0, 40, 5, 0.54), "#54719f", "#54719f", 5))
    shell = "M0,16 L-6,13.4 C-18.6,9.6 -20.5,-5 -13.4,-9.6 C-11.5,-16.6 -4.5,-18.6 0,-14.7 C4.5,-18.6 11.5,-16.6 13.4,-9.6 C20.5,-5 18.6,9.6 6,13.4 Z"
    s.part("pearl", path(shell, "#ff8f4e", INK, 6.4) + path(shell, "#ff8f4e") + path("M0,13.4 L-5,11 C-16,7.7 -17.3,-4 -11.5,-7.7 C-6.4,1.3 6.4,1.3 11.5,-7.7 C17.3,-4 16,7.7 5,11 Z", "#e8602e") + line("M-8.3,-12 L-5,-5 M0,-13.4 V-6 M8.3,-12 L5,-5", "#ffc48a", 2.4) + dot(0, 2, 9.4, None, INK) + dot(0, 2, 7.3, None, "#f3a9cc") + dot(-.9, 1, 6, None, "#fff3fa") + dot(-2.6, -.9, 2.2, 1.7, "#fff", turn=-30))
    s.part("tick", line("M-22,2 L-6,20 L25,-19", INK, 21) + line("M-22,2 L-6,20 L25,-19", "#6fe04f", 11))
    lock = box(-22, -6, 44, 36, 9)
    s.part("lock", line("M-13,-6 V-16 A13,13 0 0 1 13,-16 V-6", INK, 17) + line("M-13,-6 V-16 A13,13 0 0 1 13,-16 V-6", "#cdd8ee", 7) + path(lock, "#ffca3a", INK, 7) + path(box(-19, 14, 38, 13, 6), "#ee9d1c") + dot(0, 8, 5, None, INK) + line("M0,9 V18", INK, 5))
    s.part("arrow", path("M-12,-22 L16,0 L-12,22 Z", INK, INK, 14) + path("M-12,-22 L16,0 L-12,22 Z", "#fff", "#fff", 3))
    s.part("mark", path("M-15,-13 L0,-6 L15,-13 L0,13 Z", INK, INK, 11) + path("M-15,-13 L0,-6 L15,-13 L0,13 Z", "#fff", "#fff", 2))
    plus = "M-15,-44 H15 V-15 H44 V15 H15 V44 H-15 V15 H-44 V-15 H-15 Z"
    s.part("dpad", path(plus, INK, INK, 15) + path(plus, "#eef3ff", "#eef3ff", 5) + path("M0,-38 L9,-25 H-9 Z M0,38 L9,25 H-9 Z M-38,0 L-25,9 V-9 Z M38,0 L25,9 V-9 Z", "#56679a") + dot(0, 0, 9, None, "#c4d0ea"))
    arm = "M-13,-42 H13 V-14 L0,0 L-13,-14 Z"
    s.part("dpad_on", path(arm, "#ffb01c", "#ffb01c", 6) + path("M0,-40 L10,-25 H-10 Z", "#fff"))
    for n, c, d in (("A", "#ff5470", "#c42c50"), ("B", "#ffc42e", "#dd8a14")):
        gl, w = FONT.path(n, 58)
        s.part(f"key_{n.lower()}", dot(0, 6, 40, None, INK) + dot(0, 0, 40, None, INK) + dot(0, 5, 34, None, d) + dot(0, -1, 34, None, c) + dot(-9, -20, 13, 6, "#fff", turn=-16, more='opacity=".7"') + at(-w / 2, 21, path(gl, INK, INK, 9) + path(gl, "#fff")))
    s.part("bubble", bubble(0, 0, 50, 3))
    heart = "M0,34 C-46,4 -40,-32 -17,-32 C-6,-32 0,-24 0,-17 C0,-24 6,-32 17,-32 C40,-32 46,4 0,34 Z"
    s.part("heart", path(heart, INK, INK, 12) + path(heart, "#ff5470", "#ff5470", 2) + dot(-17, -16, 8, 5, "#ffd0da", turn=-35))
    s.part("flame", path("M0,-34 C10,-18 17,-10 15,4 C13,17 -13,17 -15,4 C-17,-8 -6,-14 0,-34 Z", INK, INK, 7) + path("M0,-34 C10,-18 17,-10 15,4 C13,17 -13,17 -15,4 C-17,-8 -6,-14 0,-34 Z", "#ff8a1f") + path("M0,-16 C6,-7 10,-3 9,4 C7,12 -7,12 -9,4 C-10,-3 -4,-6 0,-16 Z", "#ffe66a"), (0, 14))
    wing = "M0,0 C-10,-34 -40,-38 -42,-18 C-43,-6 -26,4 0,2 C-26,4 -34,18 -26,26 C-16,34 -2,20 0,2 Z"
    s.part("fly", path(wing, INK, INK, 9) + path(wing, "#fff") + dot(-26, -16, 8, None, "#ffdfec") + dot(-18, 15, 5, None, "#ffdfec"), (0, 0))
    s.part("knob", dot(0, 0, 23, None, INK) + dot(0, 0, 18, None, "#fff") + dot(0, 0, 14, None, "#ffd23b") + dot(-5, -5, 4, None, "#fff"))
    s.part("fin", path("M-46,24 C-34,-6 -14,-34 16,-40 C10,-14 16,8 34,24 Z", INK, INK, 12) + path("M-46,24 C-34,-6 -14,-34 16,-40 C10,-14 16,8 34,24 Z", "#3f95ea") + path("M-28,24 C-16,2 -2,-16 9,-26 C4,-6 8,10 20,24 Z", "#2058ae"), (0, 24))
    s.save(OUT)


logo()
eyes()
signs()
