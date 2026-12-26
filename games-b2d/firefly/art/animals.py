"""The animals of the ten forests. Each one has three pictures: it sleeps, it stands, and it dances."""
import math

from pen import (INK, Sheet, at, blob, blush, box, curls, dot, ell, eye, eyes, leaf, line, mouth, path, rope, shine, shut, smile, star, star_, tufts, wow)

POSES = ("sleep", "a", "b")


def paw(s, x, y, turn, base, long=22, wide=8.5, tip=None):
    inner = dot(long, 0, 8, 12, tip) if tip else ""
    return at(x, y, s.toon(f"M-2,{-wide * .8} C{long * .5},{-wide} {long},{-wide} {long + 3},0 C{long},{wide} {long * .5},{wide} -2,{wide * .8} Z", base, inner, 4), turn)


def plush(s, name, c, ears, tail=None, face=None, mark="", body_mark="", head=(37, 31), nose="#33232e", r=5.4, muzzle=None):
    """A small soft animal that stands on two feet. `c` has its colours: base, shade, belly and paws."""
    base, dark, belly, tip = c
    hx, hy = head
    low = lambda y, k: path(f"M-80,{y} C-20,{y + 10} 20,{y + 10} 80,{y - 2} V60 H-80 Z", dark, more=f'opacity="{k}"')
    muzzle = belly if muzzle is None else muzzle

    def skull(pose):
        d = blob([(-hx, 2), (-hx * .72, -hy * .8), (0, -hy), (hx * .72, -hy * .8), (hx, 2), (hx * .62, hy * .82), (0, hy), (-hx * .62, hy * .82)])
        m = dot(0, hy * .5, hx * .46, hy * .42, muzzle) if muzzle else ""
        g = s.toon(d, base, path(f"M-60,{hy * .35} C-20,{hy * .75} 20,{hy * .75} 60,{hy * .3} V60 H-60 Z", dark, more='opacity=".5"') + mark + m)
        n = path(f"M-5,{hy * .22} H5 Q3,{hy * .22 + 6} 0,{hy * .22 + 6.5} Q-3,{hy * .22 + 6} -5,{hy * .22} Z", nose, INK, 2)
        return g + eyes(pose, -hx * .42, hx * .42, -2, r) + n + mouth(pose, 0, hy * .22 + 11, 6.2) + blush(-hx * .66, hy * .34) + blush(hx * .66, hy * .34) + shine(-hx * .5, -hy * .66, 7, 4) + (face(pose) if face else "")

    # Asleep: a ball with the head on the paws.
    t = tail("sleep") if tail else ""
    s.part(f"{name}_sleep", (at(-34, -16, t) if t else "") + s.toon(blob([(-48, -18), (-34, -44), (0, -50), (30, -40), (44, -16), (28, 0), (-34, 0)]), base, low(-16, .55) + body_mark)
           + at(16, -29, ears("sleep") + skull("sleep"), 7) + s.toon(ell(2, -3, 11, 6.5), tip, "", 3.6) + s.toon(ell(26, -3, 11, 6.5), tip, "", 3.6))
    for pose in ("a", "b"):
        up = pose == "b"
        t = tail(pose) if tail else ""
        g = at(-20, -18, t, -8 if up else 0) if t else ""
        g += s.toon(ell(-13, -6, 12.5, 7.5), tip, "", 4) + at(14, -14 if up else -6, s.toon(ell(0, 0, 12.5, 7.5), tip, "", 4), -24 if up else 0)
        trunk = s.toon(blob([(-24, -20), (-20, -46), (0, -56), (20, -46), (24, -20), (14, -5), (-14, -5)]), base, low(-16, .6) + dot(0, -24, 14, 19, belly) + body_mark)
        g += (paw(s, -19, -42, 222, base, 23, tip=tip) + paw(s, 19, -42, -42, base, 23, tip=tip) + trunk) if up else (trunk + paw(s, -18, -42, 112, base, 18, tip=tip) + paw(s, 18, -42, 68, base, 18, tip=tip))
        s.part(f"{name}_{pose}", g + at(0, -52 - hy * .72, ears(pose) + skull(pose), 6 if up else 0))


def pair(f):
    """Two ears: the right one is the mirror of the left one."""
    return f + at(0, 0, f, 0, -1, 1)


def rabbit(s, name, c, pink):
    def ears(p):
        one = s.toon(blob([(-6, 2), (-10, -30), (0, -58), (10, -30), (6, 2)]), c[0], path(blob([(-3, 0), (-5, -28), (0, -48), (5, -28), (3, 0)]), pink))
        if p == "sleep":
            return at(-18, -18, one, -78) + at(6, -26, one, -62)
        return at(-15, -20, one, -14) + at(15, -20, one, 34 if p == "a" else 14)
    plush(s, name, c, ears, lambda p: s.toon(curls(-8, -2, 11, 10, 7, .3), "#fff", "", 4), nose="#ff7b9c")


def squirrel(s):
    c = ("#e8803c", "#b8562a", "#fff0dc", "#c4642c")
    ears = lambda p: pair(at(-22, -22, s.toon("M-9,6 C-14,-10 -10,-22 -4,-30 C4,-22 10,-10 9,4 Z", c[0], path("M-4,2 C-7,-8 -5,-14 -2,-19 C2,-14 5,-8 4,2 Z", "#ffc9a8"), 4), -12))
    tail = lambda p: s.toon(blob([(6, 6), (-22, 8), (-48, -12), (-52, -46), (-32, -66), (-12, -54), (-18, -36), (-8, -20), (8, -14)]), c[0], path(blob([(-8, 0), (-34, -14), (-38, -42), (-28, -54), (-22, -44), (-26, -26), (-6, -8)]), "#ffbe7d")) if p != "sleep" else s.toon(blob([(10, 12), (-20, 14), (-34, -8), (-20, -30), (6, -34), (24, -24), (2, -16), (-2, -4), (16, 4)]), c[0], path(blob([(0, 6), (-20, 2), (-16, -18), (4, -26), (-4, -12), (-8, -2)]), "#ffbe7d"))
    plush(s, "squirrel", c, ears, tail)


def mouse(s):
    c = ("#a9a3c4", "#7d769e", "#f4eefc", "#ffb7c8")
    ears = lambda p: pair(at(-27, -20, s.toon(ell(0, 0, 19, 19), c[0], dot(1, 2, 11, 12, "#ffb7c8"), 4)))
    tail = lambda p: rope("M10,10 C-10,18 -34,10 -36,-8 C-37,-18 -28,-22 -24,-14", "#ffb7c8", 4.4, 3.6)
    plush(s, "mouse", c, ears, tail, head=(33, 28), nose="#ff7b9c", face=lambda p: line("M-22,8 l-14,-3 M-22,12 l-14,3 M22,8 l14,-3 M22,12 l14,3", INK, 2))


def fox(s):
    c = ("#ff8f3f", "#d9641f", "#fff5e8", "#5a3040")
    ears = lambda p: pair(at(-24, -20, s.toon("M-13,8 L-9,-28 L14,-2 Z", c[0], path("M-6,2 L-4,-14 L6,0 Z", "#5a3040"), 4)))
    tail = lambda p: s.toon(blob([(8, 8), (-20, 12), (-46, -4), (-54, -34), (-38, -28), (-24, -12), (4, -8)]), c[0], path("M-70,-50 L-34,-34 L-44,-6 L-70,0 Z", c[2]))
    plush(s, "fox", c, ears, tail, mark=path("M-60,0 C-34,2 -16,8 0,30 C16,8 34,2 60,0 V60 H-60 Z", c[2]), muzzle="", head=(39, 30))


def badger(s):
    c = ("#8a8fa8", "#5f647f", "#f7f4ff", "#3a3550")
    ears = lambda p: pair(at(-29, -20, s.toon(ell(0, 0, 11, 11), "#3a3550", dot(1, 2, 5, 6, "#f7f4ff"), 4)))
    hat = lambda p: s.toon("M-25,-22 C-24,-46 24,-46 25,-22 C12,-28 -12,-28 -25,-22 Z", "#3f6fd0", path("M-30,-30 H30 V-24 H-30 Z", "#ffd23b"), 4) + s.toon("M-28,-20 C-12,-30 12,-30 28,-20 C34,-12 12,-16 0,-16 C-12,-16 -34,-12 -28,-20 Z", "#2b3f7a", "", 3.6) + dot(0, -36, 4.4, fill="#ffd23b", stroke=INK, w=2.4)
    plush(s, "badger", c, ears, None, face=hat, mark=path("M-40,-40 H40 V40 H-40 Z", "#f7f4ff") + path("M-22,-40 C-26,-10 -24,10 -16,34 L-4,34 C-8,10 -8,-10 -8,-40 Z M22,-40 C26,-10 24,10 16,34 L4,34 C8,10 8,-10 8,-40 Z", "#4a4468") + dot(-16, -2, 9, 11) + dot(16, -2, 9, 11), muzzle="#f7f4ff",
          body_mark=path("M-30,-60 L-6,-60 L-6,20 L-30,20 Z M30,-60 L6,-60 L6,20 L30,20 Z", "#3f6fd0", more='opacity=".95"') + dot(-10, -34, 3, fill="#ffd23b") + dot(-10, -20, 3, fill="#ffd23b"))


def mole(s):
    c = ("#6a5a86", "#4a3c66", "#a898c8", "#ffa9b8")
    lamp = lambda p: s.toon("M-24,-16 C-24,-42 24,-42 24,-16 C10,-22 -10,-22 -24,-16 Z", "#ffcb35", path("M-30,-20 C-10,-26 10,-26 30,-20 V-10 H-30 Z", "#e09a1c"), 4) + s.toon(ell(0, -31, 9, 9), "#5f6480", dot(0, -31, 6, 6, "#fff6c0" if p != "sleep" else "#8a90b0"), 3.4)
    plush(s, "mole", c, lambda p: "", None, face=lamp, nose="#ff7b9c", r=4.4, head=(36, 29))


def hedgehog(s):
    c, d, f, f2 = "#8a5f4a", "#5f3d33", "#ffe4c4", "#e8bd94"
    s.part("hedgehog_sleep", s.toon(tufts(0, -28, 40, 30, 22, .2, 2, 0), c, path("M-60,-20 C-20,-4 20,-4 60,-24 V20 H-60 Z", d) + line("M-20,-44 l-4,-8 M-4,-48 l-1,-9 M12,-46 l3,-9 M-30,-30 l-8,-5 M26,-36 l6,-7 M-10,-34 l-3,-8 M8,-34 l2,-9", "#c99a78", 3.4))
           + s.toon(ell(14, -17, 21, 15), f, dot(14, -6, 24, 7, f2)) + shut(8, -18, 5) + shut(24, -18, 5) + dot(17, -11, 3.6, 3, INK) + blush(2, -11, 5, 3.4))
    for p in ("a", "b"):
        up = p == "b"
        g = s.toon(tufts(-3, -46, 41, 41, 24, .19, 5, 0), c, path("M-60,-34 C-20,-14 20,-14 60,-38 V20 H-60 Z", d) + line("M-26,-66 l-5,-7 M-10,-74 l-2,-8 M8,-74 l3,-8 M24,-66 l5,-6 M-34,-50 l-8,-3 M-38,-34 l-8,1", "#c99a78", 3.4))
        g += s.toon(ell(-13, -6, 12, 7), f2, "", 4) + at(15, -12 if up else -6, s.toon(ell(0, 0, 12, 7), f2, "", 4), -20 if up else 0)
        g += s.toon(blob([(-24, -44), (0, -62), (26, -44), (26, -20), (12, -7), (-12, -7), (-24, -20)]), f, path("M-40,-18 C-10,-8 10,-8 40,-20 V20 H-40 Z", f2))
        g += (paw(s, -20, -30, 215, f, 17, 7) + paw(s, 22, -30, -35, f, 17, 7)) if up else (paw(s, -20, -28, 80, f, 13, 7) + paw(s, 22, -28, 100, f, 13, 7))
        s.part(f"hedgehog_{p}", g + eyes(p, -9, 13, -43, 5.2) + dot(2, -35, 5, 4, INK) + dot(0.6, -36.4, 1.6, 1.2) + mouth(p, 2, -28, 5.6) + blush(-16, -33) + blush(20, -33))


def frog(s):
    for n, (c, d, b) in enumerate((("#6fd651", "#3da33a", "#e9ffb8"), ("#ffb63b", "#dd8420", "#fff3c0"), ("#4fc3f0", "#2a8fc4", "#d8f8ff"))):
        def face(p, y):
            out = ""
            for x in (-19, 19):
                out += s.toon(ell(x, y - 16, 12, 12), c, "" if p != "sleep" else path(f"M{x - 20},{y - 14} H{x + 20} V{y + 20} H{x - 20} Z", d, more='opacity=".5"'), 4)
                out += (dot(x, y - 17, 7.6, 7.6, "#fff") + eye(x + 1, y - 17, 4.8, 1.15)) if p != "sleep" and p != "b" else shut(x, y - 16, 6.4, 3.4, p == "b")
            return out
        s.part(f"frog{n}_sleep", s.toon(ell(-26, -7, 15, 8), d, "", 4) + s.toon(ell(26, -7, 15, 8), d, "", 4) + s.toon(blob([(-38, -16), (-28, -38), (0, -44), (28, -38), (38, -16), (22, -2), (-22, -2)]), c, path("M-60,-16 C-20,-4 20,-4 60,-18 V20 H-60 Z", b)) + face("sleep", -34) + line("M-16,-22 Q0,-14 16,-22", INK, 3) + blush(-25, -22) + blush(25, -22))
        for p in ("a", "b"):
            up = p == "b"
            g = s.toon(ell(-28, -8, 16, 9), d, "", 4) + s.toon(ell(28, -8, 16, 9), d, "", 4)
            g += (paw(s, -22, -28, 215, c, 24, 6.5) + paw(s, 22, -28, -35, c, 24, 6.5)) if up else ""
            g += s.toon(blob([(-36, -22), (-31, -50), (0, -60), (31, -50), (36, -22), (20, -3), (-20, -3)]), c, path("M-30,-22 C-20,-34 20,-34 30,-22 L26,20 H-26 Z", b)) + face(p, -50)
            g += "" if up else paw(s, -16, -22, 88, c, 16, 6) + paw(s, 16, -22, 92, c, 16, 6)
            g += (path("M-19,-41 Q0,-36 19,-41 C19,-16 -19,-16 -19,-41 Z", "#6b1f35", INK, 3.4) + dot(0, -27, 10, 5.4, "#ff7b8a")) if up else line("M-18,-39 Q0,-26 18,-39", INK, 3.4)
            s.part(f"frog{n}_{p}", g + blush(-26, -38) + blush(26, -38) + shine(-8, -54, 7, 3, -10, .5))


def snail(s):
    c, d = "#ffd9a0", "#e8a864"
    shell = lambda x, y: s.toon(ell(x, y, 31, 30), "#ff8f7a", path(ell(x + 6, y + 12, 34, 28), "#d85f62") + line(f"M{x + 2},{y + 2} q6,-8 -2,-11 q-14,-2 -13,12 q2,16 18,13 q18,-5 14,-24", INK, 4.4)) + shine(x - 14, y - 18, 7, 4)
    foot = s.toon("M-46,0 C-44,-14 -20,-16 10,-14 C24,-14 30,-24 32,-34 C38,-40 52,-36 52,-22 C52,-6 44,0 34,0 Z", c, path("M-60,-5 H80 V20 H-60 Z", d))
    s.part("snail_sleep", s.toon("M-38,0 C-38,-10 -10,-14 16,-13 C36,-14 42,-6 40,0 Z", c, path("M-60,-5 H80 V20 H-60 Z", d)) + shell(-4, -30) + shut(27, -7, 4.6, 3))
    for p in ("a", "b"):
        k = 6 if p == "b" else 0
        s.part(f"snail_{p}", rope(f"M38,-34 L{34 - k},-56 M47,-32 L{54 + k},-54", c, 4, 3.4) + foot + shell(-8, -36) + s.toon(ell(34 - k, -58, 8, 8), "#fff", "", 3.4) + s.toon(ell(54 + k, -56, 8, 8), "#fff", "", 3.4)
               + ((dot(35 - k, -58, 4, 4.6, INK) + dot(55 + k, -56, 4, 4.6, INK) + smile(44, -20, 5)) if p == "a" else (shut(34, -58, 4.4, 3, True).replace("34", "34") if False else shut(34 - k, -57, 4.4, 3, True) + shut(54 + k, -55, 4.4, 3, True) + wow(43, -20, 5))) + blush(34, -18, 4, 3))


def ladybird(s):
    c, d = "#ff4a4a", "#c22b3c"
    spots = "".join(dot(x, y, r, fill=INK) for x, y, r in ((-20, -34, 6), (-6, -46, 5), (-10, -22, 6), (-28, -20, 5), (6, -32, 5)))
    s.part("ladybird_sleep", s.toon(ell(24, -16, 19, 15), "#ffe4c4", dot(26, -34, 24, 14, "#4a3a5a")) + s.toon("M-44,0 C-46,-30 -26,-50 -6,-50 C14,-50 24,-28 22,0 Z", c, path("M-60,-12 C-20,-2 10,-4 40,-16 V20 H-60 Z", d) + spots + line("M-6,-52 C-2,-30 -2,-14 -4,4", INK, 3.4)) + shut(33, -14, 4.6, 3))
    for p in ("a", "b"):
        up = p == "b"
        w = (at(-14, -46, s.toon(leaf(0, 0, -128, 42, 12), "#dff4ff", "", 3.4)) + at(4, -46, s.toon(leaf(0, 0, -60, 40, 12), "#dff4ff", "", 3.4))) if up else ""
        g = rope("M20,-46 q2,-14 12,-17 M34,-44 q8,-10 18,-8", "#4a3a5a", 2.4, 2.6) + dot(33, -64, 4, fill=INK) + dot(53, -52, 4, fill=INK)
        g += line("M-24,-6 v8 M-4,-6 v8 M14,-6 v8", INK, 6) + w
        g += s.toon(ell(28, -28, 21, 20), "#4a3a5a", "") + s.toon("M-42,-4 C-46,-36 -24,-56 -4,-56 C14,-56 24,-34 22,-4 Z", c, path("M-60,-16 C-20,-6 10,-8 40,-20 V20 H-60 Z", d) + spots + line("M-6,-58 C-2,-34 -2,-18 -4,0", INK, 3.4)) + shine(-26, -44, 7, 4)
        g += s.toon(ell(34, -28, 13, 13), "#ffe4c4", "", 3) + eyes(p, 30, 41, -31, 3.6, 2.6) + mouth(p, 36, -22, 4) + ""
        s.part(f"ladybird_{p}", g)


def duckling(s):
    c, d = "#ffe05a", "#f0b02a"
    s.part("duck_sleep", s.toon(blob([(-44, -22), (-30, -14), (0, -36), (28, -30), (36, -12), (20, 0), (-26, 0)]), c, path("M-60,-8 C-20,2 20,0 60,-12 V20 H-60 Z", d)) + s.toon(ell(-4, -32, 23, 20), c, "") + s.toon("M-28,-30 C-38,-32 -42,-26 -38,-22 C-34,-20 -28,-22 -26,-24 Z", "#ff8a2b", "", 3.4) + shut(-12, -34, 5) + s.toon(leaf(22, -18, 178, 40, 13), "#fff0a0", "", 3.6))
    for p in ("a", "b"):
        up = p == "b"
        g = rope("M-9,-10 V-3 M11,-10 V-3", "#ff8a2b", 4, 3) + s.toon(ell(-13, -3, 9, 4), "#ff8a2b", "", 3) + s.toon(ell(14, -3, 9, 4), "#ff8a2b", "", 3)
        wing = lambda q: at(24 * q, -32, s.toon(leaf(0, 0, (-50 if up else 62), 28, 10), "#fff0a0", "", 3.8), 0, q, 1)
        g += (wing(1) + wing(-1)) if up else ""
        g += s.toon(blob([(-30, -26), (-18, -46), (18, -46), (30, -26), (18, -8), (-18, -8)]), c, path("M-60,-20 C-20,-8 20,-8 60,-22 V20 H-60 Z", d) + dot(0, -24, 15, 14, "#fff3b8"))
        g += "" if up else wing(1) + wing(-1)
        g += s.toon("M-5,-91 C-10,-104 2,-106 2,-100 C8,-106 14,-98 6,-90 Z", c, "", 3.4) + s.toon(ell(0, -66, 28, 26), c, path("M-40,-56 C-10,-46 10,-46 40,-58 V-30 H-40 Z", d, more='opacity=".5"'))
        g += eyes(p, -12, 12, -70, 5) + (path("M-10,-60 Q0,-66 10,-60 Q6,-44 0,-44 Q-6,-44 -10,-60 Z", "#ff8a2b", INK, 3) + dot(0, -53, 4, 4, "#8a2f2f") if up else path("M-10,-60 Q0,-66 10,-60 Q0,-50 -10,-60 Z", "#ff8a2b", INK, 3)) + blush(-19, -58) + blush(19, -58)
        s.part(f"duck_{p}", g)


def dragonfly(s):
    c, d = "#46d6c8", "#1f9ea0"
    wing = lambda t, a: at(0, -58, s.toon(leaf(0, 0, t, 50, 12), "#d6f6ff", line(f"M0,0 L{44 * math.cos(math.radians(t)):.0f},{44 * math.sin(math.radians(t)):.0f}", "#8fd8f0", 2.4), 3.4, f'opacity="{a}"'))
    s.part("dragonfly_sleep", at(0, 38, wing(150, .95) + wing(170, .95) + wing(30, .95) + wing(10, .95)) + s.toon("M-9,-20 C-10,-6 -4,4 0,8 C4,4 10,-6 9,-20 Z", c, path("M-20,-10 H20 V-5 H-20 Z M-20,0 H20 V5 H-20 Z", d)) + s.toon(ell(0, -28, 20, 17), c, "") + shut(-9, -28, 5) + shut(9, -28, 5) + smile(0, -19, 4))
    for p in ("a", "b"):
        q = -22 if p == "b" else 0
        g = wing(200 - q, .95) + wing(164 - q, .95) + wing(-20 + q, .95) + wing(16 + q, .95)
        g += s.toon("M-9,-56 C-10,-36 -6,-12 0,-2 C6,-12 10,-36 9,-56 Z", c, "".join(path(f"M-20,{y} H20 V{y + 5} H-20 Z", d) for y in (-44, -32, -20, -10)), 4)
        g += s.toon(ell(0, -72, 25, 21), c, path("M-40,-66 C-10,-56 10,-56 40,-68 V-40 H-40 Z", d, more='opacity=".6"')) + eyes(p, -11, 11, -74, 5.4) + mouth(p, 0, -62, 5) + blush(-18, -64) + blush(18, -64)
        g += rope("M-8,-92 q-4,-10 -12,-10 M8,-92 q4,-10 12,-10", c, 2.4, 2.4)
        s.part(f"dragonfly_{p}", g)


def turtle(s):
    c, d = "#9be06a", "#64b84a"
    shell = lambda y: s.toon(f"M-46,{y} C-48,{y - 34} -24,{y - 50} 0,{y - 50} C24,{y - 50} 48,{y - 34} 46,{y} Z", "#5a8fe0", path(f"M-60,{y - 10} C-20,{y} 20,{y} 60,{y - 12} V{y + 20} H-60 Z", "#3a63b4") + "".join(path(star_(x, y + q, r, 6, .8), "#8fd0ff", INK, 3) for x, q, r in ((0, -28, 13), (-27, -16, 9), (27, -16, 9)))) + s.toon(box(-49, y - 7, 98, 12, 6), "#ffe27a", "", 4)
    s.part("turtle_sleep", s.toon(ell(44, -11, 17, 13), c, "") + shut(48, -11, 4.6, 3) + shell(-6))
    for p in ("a", "b"):
        up = p == "b"
        g = s.toon(ell(-30, -5, 13, 8), d, "", 4) + s.toon(ell(28, -5, 13, 8), d, "", 4) + s.toon("M-44,-12 L-62,-8 L-46,-2 Z", d, "", 3.6)
        g += rope("M34,-22 L48,-40", c, 14, 4) + shell(-12) + s.toon(ell(54, -50, 23, 21), c, path("M20,-44 C40,-34 60,-34 90,-46 V-10 H20 Z", d, more='opacity=".5"')) + eyes(p, 48, 64, -54, 4.8) + mouth(p, 57, -43, 5.4) + blush(42, -44, 5, 3.4)
        s.part(f"turtle_{p}", g)


def bat(s):
    c, d = "#a88ae8", "#7458b8"
    def w(q, up):
        one = "M0,0 C14,-22 34,-32 58,-30 C54,-22 58,-12 62,-6 C52,-8 46,-2 44,6 C36,0 28,4 24,12 C18,6 8,8 0,10 Z"
        return at(18 * q, -40, s.toon(one, d, line("M4,2 L54,-28 M4,4 L42,4 M4,2 L58,-8", "#5a3f98", 2.6)), 0, q, 1) if up else at(18 * q, -44, s.toon("M0,0 C14,-6 18,12 12,38 C4,30 -6,34 -14,40 C-18,20 -10,4 0,0 Z", d, line("M0,2 L-2,34 M2,2 L10,34", "#5a3f98", 2.4)), 0, q, 1)
    ears = pair(at(-17, -76, s.toon("M-10,8 L-12,-22 L12,2 Z", c, path("M-5,2 L-6,-11 L6,1 Z", "#ffb0d0"), 4)))
    head = lambda p: ears + s.toon(ell(0, -62, 28, 24), c, path("M-40,-54 C-10,-42 10,-42 40,-56 V-30 H-40 Z", d, more='opacity=".5"')) + eyes(p, -11, 11, -64, 5.4) + path("M-3,-56 H3 L0,-53 Z", "#ff7b9c", INK, 1.6) + mouth(p, 0, -49, 5) + blush(-19, -54) + blush(19, -54) + path("M-5,-46 l2,5 l2,-4 Z M5,-46 l-2,5 l-2,-4 Z", "#fff")
    trunk = s.toon(ell(0, -26, 18, 22), c, dot(0, -22, 11, 15, "#e4d6ff"))
    feet = rope("M-7,-6 V0 M7,-6 V0", "#ffb0d0", 3.4, 3)
    # Asleep it hangs with the head down, and its wings are its blanket.
    s.part("bat_sleep", at(0, -86, feet + trunk + w(1, False) + w(-1, False) + head("sleep"), 180), (0, 0))
    s.part("bat_a", feet + trunk + w(1, False) + w(-1, False) + head("a"))
    s.part("bat_b", w(1, True) + w(-1, True) + feet + trunk + head("b"))


def crab(s):
    c, d = "#ff6b4a", "#cf3f33"
    claw = lambda x, y, t, q: at(x, y, s.toon("M-7,8 C-20,-2 -20,-26 -4,-32 C-8,-20 0,-16 3,-16 C6,-20 8,-28 6,-34 C22,-28 22,-4 9,8 Z", c, path("M-30,-4 H30 V20 H-30 Z", d, more='opacity=".6"'), 4), t, q, 1)
    s.part("crab_sleep", claw(-32, -10, -60, 1) + claw(32, -10, 60, -1) + s.toon(blob([(-38, -12), (-26, -34), (0, -38), (26, -34), (38, -12), (22, 0), (-22, 0)]), c, path("M-60,-10 C-20,0 20,0 60,-12 V20 H-60 Z", d)) + shut(-11, -20, 5.4) + shut(11, -20, 5.4) + smile(0, -12, 4))
    for p in ("a", "b"):
        up = p == "b"
        g = line("M-24,-12 L-40,-14 L-44,2 M-20,-8 L-32,-6 L-34,4 M24,-12 L40,-14 L44,2 M20,-8 L32,-6 L34,4", INK, 9) + line("M-24,-12 L-40,-14 L-44,2 M-20,-8 L-32,-6 L-34,4 M24,-12 L40,-14 L44,2 M20,-8 L32,-6 L34,4", d, 3.4)
        g += line("M-28,-24 L-40,-38 M28,-24 L40,-38", INK, 12) + line("M-28,-24 L-40,-38 M28,-24 L40,-38", c, 5)
        g += claw(-44, -44, 0 if up else -22, 1) + claw(44, -44, 0 if up else 22, -1)
        g += rope("M-10,-38 V-52 M10,-38 V-52", c, 4, 3.2) + s.toon(blob([(-38, -20), (-26, -42), (0, -46), (26, -42), (38, -20), (22, -5), (-22, -5)]), c, path("M-60,-16 C-20,-6 20,-6 60,-18 V20 H-60 Z", d)) + shine(-18, -36, 7, 3.6)
        g += "".join(s.toon(ell(x, -58, 9, 10), "#fff", "", 3.4) + (eye(x + 1, -58, 4.6, 1.2) if p == "a" else shut(x, -57, 5, 3, True)) for x in (-11, 11))
        g += (path("M-13,-27 Q0,-23 13,-27 C13,-10 -13,-10 -13,-27 Z", "#6b1f35", INK, 3) + dot(0, -17, 6, 3.4, "#ff9a8a")) if up else line("M-11,-25 Q0,-15 11,-25", INK, 3.2)
        s.part(f"crab_{p}", g + blush(-23, -24) + blush(23, -24))


def seal(s):
    c, d, b = "#b9c8e0", "#8397bc", "#f2f7ff"
    s.part("seal_sleep", s.toon("M-40,-8 L-64,-22 L-58,-6 L-66,4 L-40,2 Z", d, "") + s.toon(blob([(-48, -8), (-28, -30), (6, -38), (36, -40), (50, -22), (40, -2), (-30, 0)]), c, path("M-60,-12 C-20,-2 20,-2 70,-14 V20 H-60 Z", b)) + shut(24, -22, 5) + shut(42, -22, 4.6) + dot(35, -14, 5, 3.6, INK) + s.toon(leaf(0, -8, 150, 26, 9), d, "", 3.6))
    for p in ("a", "b"):
        up = p == "b"
        g = at(-34, -10, s.toon("M4,-8 L-22,-24 L-18,-6 L-26,4 L4,6 Z", d, ""), 20 if up else 0)
        g += (paw(s, -14, -40, 205, d, 26, 8) + paw(s, 24, -40, -28, d, 26, 8)) if up else ""
        g += s.toon(blob([(-42, -8), (-26, -30), (-20, -70), (6, -90), (32, -72), (32, -40), (30, -12), (12, 0), (-28, 0)]), c, path("M-10,-46 C10,-52 30,-46 50,-40 V20 H-40 C-20,-6 -12,-20 -10,-46 Z", b) + dot(-20, -26, 5, fill=d) + dot(-12, -38, 3.6, fill=d) + dot(-28, -14, 4, fill=d))
        g += "" if up else paw(s, -8, -30, 100, d, 22, 8) + paw(s, 26, -30, 66, d, 20, 8)
        g += eyes(p, -3, 20, -70, 6) + dot(10, -60, 6.4, 4.6, INK) + dot(8, -61.6, 2, 1.4) + (wow(10, -48, 6) if up else line("M10,-55 q-4,6 -9,2 M10,-55 q4,6 9,2", INK, 2.8)) + line("M-6,-56 l-14,-3 M-6,-52 l-13,3 M26,-56 l13,-3 M26,-52 l12,3", INK, 2) + blush(-12, -60) + blush(28, -60)
        s.part(f"seal_{p}", g)


def puffin(s):
    k, k2, w = "#3f4568", "#2a2e4a", "#ffffff"

    def beak(p, x, y):
        low = 9 if p == "b" else 3
        o = s.toon(f"M{x - 10},{y - 7} C{x - 6},{y - 13} {x + 6},{y - 13} {x + 10},{y - 7} C{x + 9},{y + 2} {x + 4},{y + low} {x},{y + low + 3} C{x - 4},{y + low} {x - 9},{y + 2} {x - 10},{y - 7} Z", "#ff7a2b",
                   path(f"M{x - 20},{y - 20} H{x + 20} V{y - 8} H{x - 20} Z", "#ffd23b") + path(f"M{x - 20},{y - 8} H{x + 20} V{y - 5} H{x - 20} Z", "#e8414e"), 3.2)
        return o + (dot(x, y + 3, 3.4, 4, "#8a2030") if p == "b" else "")

    def eye2(p, x, y):
        if p == "a":
            return eye(x, y, 4.8)
        return shut(x, y, 5.4, 3.2, p == "b")
    s.part("puffin_sleep", s.toon(blob([(-38, -16), (-28, -46), (2, -60), (30, -44), (38, -14), (22, 0), (-24, 0)]), k, path("M-20,-12 C0,-22 30,-18 50,-8 V20 H-30 Z", w))
           + s.toon(blob([(-22, -36), (-12, -50), (14, -50), (26, -36), (16, -20), (-12, -20)]), w, "", 3) + eye2("sleep", -10, -37) + eye2("sleep", 15, -37) + beak("sleep", 2, -27) + s.toon(leaf(-24, -30, 62, 28, 9), k2, "", 3.8))
    for p in ("a", "b"):
        up = p == "b"
        g = s.toon(ell(-12, -4, 11, 5), "#ff8a2b", "", 3.6) + s.toon(ell(13, -10 if up else -4, 11, 5), "#ff8a2b", "", 3.6)
        wing = lambda q: at(25 * q, -40, s.toon(leaf(0, 0, -40 if up else 74, 30, 11), k2, "", 4), 0, q, 1)
        g += (wing(1) + wing(-1)) if up else ""
        g += s.toon(blob([(-29, -26), (-26, -54), (-27, -78), (0, -100), (27, -78), (26, -54), (29, -26), (16, -7), (-16, -7)]), k, dot(0, -22, 19, 25, w))
        g += "" if up else wing(1) + wing(-1)
        g += s.toon(blob([(-24, -72), (-12, -87), (12, -87), (24, -72), (15, -53), (-15, -53)]), w, "", 3) + eye2(p, -13, -73) + eye2(p, 13, -73) + beak(p, 0, -62) + blush(-18, -62, 4.6, 3.2) + blush(18, -62, 4.6, 3.2)
        s.part(f"puffin_{p}", g)


def sheep(s):
    w, w2, f, f2 = "#ffffff", "#cdd6f5", "#ffd6c8", "#f0aea4"
    s.part("sheep_sleep", s.toon(curls(-4, -28, 42, 25, 12, .26, .2, 3), w, path("M-80,-20 C-20,-4 20,-4 80,-24 V20 H-80 Z", w2)) + at(24, -22, s.toon(blob([(-19, -8), (0, -16), (19, -8), (14, 13), (-14, 13)]), f, "", 4) + shut(-7, 0, 4.8) + shut(8, 0, 4.8) + smile(0, 7, 3) + s.toon(curls(0, -14, 14, 8, 7, .4, 0, 2), w, "", 3.6)))
    for p in ("a", "b"):
        up = p == "b"
        g = "".join(at(x, -12, s.toon(box(-5.5, 0, 11, 13, 4), f2, "", 4), t) for x, t in ((-18, 20 if up else 0), (18, -20 if up else 0), (-6, 0), (7, 0)))
        g += s.toon(curls(0, -40, 38, 28, 12, .28, .2, 4), w, path("M-80,-30 C-20,-12 20,-12 80,-34 V20 H-80 Z", w2) + line("M-22,-40 q4,-8 10,-4 M8,-26 q4,-8 10,-4 M16,-48 q4,-7 9,-3", w2, 3.6))
        ear = lambda q: at(23 * q, -66, s.toon(leaf(0, 0, -24 if up else 18, 23, 8), f2, "", 3.8), 0, q, 1)
        g += ear(1) + ear(-1) + s.toon(blob([(-24, -72), (0, -84), (24, -72), (19, -46), (0, -39), (-19, -46)]), f, path("M-40,-52 C-10,-42 10,-42 40,-54 V-20 H-40 Z", f2, more='opacity=".5"')) + eyes(p, -10, 10, -64, 5) + mouth(p, 0, -52, 5.2) + blush(-17, -54) + blush(17, -54) + s.toon(curls(0, -84, 19, 11, 8, .4, 0, 5), w, "", 4)
        s.part(f"sheep_{p}", g)


def bird(s):
    c, d, b = "#5aa9ff", "#2f78d0", "#fff2d8"
    s.part("bird_sleep", s.toon(blob([(-30, -20), (-16, -44), (16, -44), (30, -20), (18, 0), (-18, 0)]), c, dot(0, -10, 20, 18, b)) + s.toon("M-28,-20 L-50,-12 L-30,-6 Z", d, "", 4) + shut(-9, -28, 5) + shut(11, -28, 5) + path("M-5,-22 H7 L1,-14 Z", "#ffb02e", INK, 2.6) + s.toon(leaf(-22, -24, 60, 24, 8), d, "", 3.6))
    for p in ("a", "b"):
        up = p == "b"
        g = rope("M-7,-10 V-1 M8,-10 V-1", "#ffb02e", 3.2, 2.8) + s.toon("M-24,-26 L-50,-34 L-44,-22 L-50,-12 L-24,-16 Z", d, "", 4)
        wing = lambda q: at(24 * q, -38, s.toon(leaf(0, 0, -52 if up else 70, 32, 11), d, "", 4), 0, q, 1)
        g += (wing(1) + wing(-1)) if up else ""
        g += s.toon("M-4,-72 C-12,-84 -4,-92 2,-84 C8,-92 14,-82 6,-72 Z", d, "", 3.6) + s.toon(blob([(-32, -36), (-22, -66), (0, -74), (22, -66), (32, -36), (18, -10), (-18, -10)]), c, dot(0, -24, 22, 20, b) + path("M-60,-26 C-40,-14 -30,-10 -20,0 H-60 Z", d))
        g += "" if up else wing(1) + wing(-1)
        g += eyes(p, -11, 11, -52, 5.4) + (path("M-7,-46 H7 L0,-40 Z M-6,-37 H6 L0,-30 Z", "#ffb02e", INK, 2.6) if up else path("M-7,-45 H7 L0,-35 Z", "#ffb02e", INK, 2.6)) + blush(-20, -42) + blush(20, -42)
        s.part(f"bird_{p}", g)


def sheets():
    s = Sheet("animals", (-100, -160, 200, 190), 0.84)
    rabbit(s, "rabbit", ("#d9b08c", "#b0805e", "#fff4e6", "#fff4e6"), "#ffb7b0")
    rabbit(s, "hare", ("#f4f8ff", "#b7c6ea", "#ffffff", "#ffffff"), "#ffc2d6")
    for f in (squirrel, mouse, fox, badger, mole, hedgehog, frog, snail, ladybird, duckling, dragonfly, turtle, bat, crab, seal, puffin, sheep, bird):
        f(s)
    return [s]
