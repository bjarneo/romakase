"""What lies in the drum: buttons, zips, pegs, lamps, moths, bubbles, magnets and foam. One cell of a room is 100 wide."""
import math
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).parent))
from pen import INK, Sheet, at, box, cloud, dot, heart, line, path, rounded, shade, star  # noqa: E402

OUT = Path(sys.argv[1])
s = Sheet("things", (-110, -130, 220, 220), 0.6)
W = 6
PINK, GREEN = "#ff3f97", "#22b455"


def shine(x, y, w=16, turn=-35):
    return at(x, y, dot(0, 0, w, w * .42, "#fff", more='opacity=".85"'), turn)


def button(name, base, thread, metal=False):
    d = rounded(0, 0, 88, 88, 27)
    inner = box(-44, 6, 88, 40, shade(base, -.16)) + path(rounded(0, -3, 88, 86, 27), "none", shade(base, .42), 7)
    inner += path(rounded(0, 1, 58, 58, 20), shade(base, -.2)) + path(rounded(0, 5, 56, 52, 19), shade(base, .1))
    if metal:
        inner += star(0, 5, 21, shade(base, -.34)) + star(0, 3, 20, "#ffffff")
    else:
        for x in (-11, 11):
            for y in (-7, 15):
                inner += dot(x, y, 7.4, 7, INK)
        inner += line("M-11,-7 L11,15", INK, 9.5) + line("M11,-7 L-11,15", INK, 9.5) + line("M-11,-7 L11,15", thread, 5.4) + line("M11,-7 L-11,15", thread, 5.4)
    inner += shine(-24, -31, 13)
    s.part(name, s.toon(d, base, inner, W))


button("btn_0", "#ffca1f", "#ffffff")
button("btn_1", "#25c9e8", "#ffffff")
button("btn_2", "#ff7a2f", "#ffffff")
button("btn_3", "#a765ff", "#ffffff")
button("btn_4", "#aebccf", "#ffffff", True)


def hole(name, base, mark):
    d = rounded(0, 0, 92, 92, 30)
    body = path(d, "#1d1420", more='opacity=".28"') + path(rounded(0, 0, 86, 86, 28), "none", INK, 13) + path(rounded(0, 0, 86, 86, 28), "none", base, 7.5, 'stroke-dasharray="9 6"')
    body += at(0, 0, dot(0, 0, 9, 24, INK) + dot(0, 0, 4, 18, shade(base, -.3)), 0) + mark
    s.part(name, body)


hole("hole_0", PINK, "")
hole("hole_1", GREEN, "")


def flap(name, base, mark):
    # The strap of a flap: it closes one cell.
    d = rounded(0, 0, 94, 94, 14)
    inner = "".join(line(f"M{x},-60 L{x - 40},60", shade(base, -.16), 9) for x in range(-60, 110, 26))
    inner += path(rounded(0, 0, 80, 80, 9), "none", "#fff", 3.4, 'stroke-dasharray="8 6" opacity=".9"') + mark
    s.part(name, s.toon(d, base, inner, 3 + W / 2))


flap("flap_0", PINK, dot(0, 0, 25, fill=shade(PINK, -.35)) + heart(0, 2, 17, "#fff"))
flap("flap_1", GREEN, dot(0, 0, 25, fill=shade(GREEN, -.35)) + star(0, 1, 20, "#fff"))
s.part("mark_0", heart(0, 2, 17, "#fff", INK, 4))
s.part("mark_1", star(0, 1, 19, "#fff", INK, 4))


def teeth(shut):
    out = ""
    for i in range(6):
        x = -50 + i * 17 + 2
        out += box(x, -13 if shut else -24, 8, 16, "#ffd34a", 3, INK, 2.6) + box(x + 8.5, -3 if shut else 9, 8, 16, "#ffe58a", 3, INK, 2.6)
    return out


tape = box(-51, -47, 102, 94, "#3d57d6") + box(-51, -47, 102, 16, "#2f42ad") + box(-51, 31, 102, 16, "#2f42ad")
tape += line("M-51,-28 H51 M-51,28 H51", "#a9b8ff", 3, 'stroke-dasharray="8 6"') + line("M-51,-47 H51 M-51,47 H51", INK, 6)
s.part("zip", tape + teeth(True))
s.part("zip_open", box(-51, -47, 102, 13, "#3d57d6") + box(-51, 34, 102, 13, "#3d57d6") + line("M-51,-33 H51 M-51,33 H51", INK, 4) + line("M-51,-47 H51 M-51,47 H51", INK, 5) + "".join(
    box(-48 + i * 17, -37, 8, 11, "#ffd34a", 3, INK, 2.4) + box(-40 + i * 17, 26, 8, 11, "#ffe58a", 3, INK, 2.4) for i in range(6)))
slider = s.toon("M-22,-20 Q-22,-30 -8,-29 L16,-20 Q24,-16 24,0 Q24,16 16,20 L-8,29 Q-22,30 -22,20Z", "#ffb81f",
                box(-30, 4, 60, 30, "#e08a12") + dot(-4, -16, 14, 5, "#fff3c4"), W)
s.part("slider", slider + path("M-34,-9 h20 a9,9 0 0 1 0,18 h-20 a22,16 0 0 1 0,-18Z", "#ffe58a", INK, 5) + dot(-30, 0, 7, 5, INK))

s.part("coin", s.toon("M0,-27 A27,27 0 1 1 -.1,-27Z", "#ffc61f", dot(0, 5, 27, 27, "#f29a12") + dot(0, 0, 25, 25, "#ffd84a") + dot(0, 1, 18.5, 18.5, "#f5a81a") + dot(0, 2.4, 17, 17, "#ffcf37")
                       + star(0, 1.5, 13, "#fff6cf") + shine(-11, -16, 8), W - .5))


def peg(name, base, awake):
    leg = "M-15,-44 Q-15,-50 -9,-50 H-3 L-2,-20 L-4,6 L-5,44 Q-6,50 -12,48 L-20,8 Q-24,-8 -17,-22Z"
    other = "M15,-44 Q15,-50 9,-50 H3 L2,-20 L4,6 L5,44 Q6,50 12,48 L20,8 Q24,-8 17,-22Z"
    body = s.toon(leg, base, path("M-30,-60 H-14 V60 H-30Z", shade(base, .3)), W) + s.toon(other, shade(base, -.08), path("M12,-60 H30 V60 H12Z", shade(base, -.24)), W)
    body += box(-23, -3, 46, 13, "#c9d3e2", 5, INK, 4.6) + box(-18, -1, 36, 4, "#fff", 2)
    if awake:
        body += dot(-8, -24, 7, 8, "#fff", INK, 3) + dot(8, -24, 7, 8, "#fff", INK, 3) + dot(-7, -23, 3.4, 4, INK) + dot(9, -23, 3.4, 4, INK) + path("M-7,-12 Q0,-6 7,-12", stroke=INK, w=3.4)
    else:
        body += path("M-14,-24 Q-8,-19 -3,-24 M3,-24 Q8,-19 14,-24", stroke=INK, w=3.6)
    s.part(name, body)


peg("peg", "#d29a5e", False)
peg("peg_on", "#ffd23b", True)


def snap(name, gap):
    # It throws the sock up. The game turns it to its side.
    body = s.toon("M-44,34 H44 Q48,34 48,38 V48 H-48 V38 Q-48,34 -44,34Z", "#5c6b86", box(-50, 34, 100, 5, "#9fb0cc"), W)
    for k in (-1, 1):
        arm = s.toon("M-7,38 L-15,2 Q-20,-22 -9,-42 Q-3,-48 4,-40 L3,-18 L8,10 L8,38Z", "#ff3d3d", path("M-30,-60 H-9 L-6,40 H-30Z", "#ff8f7a") + box(-30, 14, 60, 9, "#ffd23b"), W)
        body += at(k * (13 + gap * .3), 0, arm, k * gap, k, 1)
    body += dot(0, 22, 13, fill="#ffd23b", stroke=INK, w=5) + path("M-6,25 L0,17 L6,25", stroke=INK, w=5)
    s.part(name, body)


snap("snap", 21)
snap("snap_shut", 2)


def lamp(name, on):
    base, dark = ("#ffe14a", "#ffb01f") if on else ("#8f86b8", "#6d6399")
    p = []
    for i in range(10):
        a = math.radians(-90 + i * 36)
        r = 42 if i % 2 == 0 else 26
        p.append((r * math.cos(a), r * math.sin(a)))
    d = "M" + "L".join(f"{x:.1f},{y:.1f}" for x, y in p) + "Z"
    body = f'<path d="{d}" fill="{base}" stroke="{INK}" stroke-width="22" stroke-linejoin="round"/><path d="{d}" fill="{base}" stroke="{dark}" stroke-width="11" stroke-linejoin="round"/><path d="{d}" fill="{base}"/>'
    if on:
        body += dot(-9, -2, 4.8, 6.4, INK) + dot(9, -2, 4.8, 6.4, INK) + path("M-9,8 Q0,17 9,8Z", "#8a1f3d", INK, 3) + dot(-16, 7, 5, 3, "#ff7a5a") + dot(16, 7, 5, 3, "#ff7a5a") + shine(-14, -18, 8)
    else:
        body += path("M-14,-1 Q-9,4 -4,-1 M4,-1 Q9,4 14,-1 M-4,11 H4", stroke=INK, w=3.8)
    s.part(name, body)


lamp("lamp", False)
lamp("lamp_on", True)

wing = "M2,4 C-6,-26 -30,-46 -50,-38 C-62,-30 -56,-8 -44,0 C-54,8 -48,28 -34,28 C-18,28 -4,18 2,4Z"
s.part("wing", s.toon(wing, "#c9a2ff", path("M-60,-10 L10,4 V40 H-60Z", "#a87bee") + dot(-36, -20, 10, fill="#fff3a8", stroke=INK, w=3) + dot(-36, -20, 4, fill=INK) + dot(-31, 15, 6, fill="#ff9fd0"), 5))
s.part("moth", s.toon(cloud(0, 6, 15, 21, 9, .3, 4), "#f4e4c8", path("M-30,8 H30 V16 H-30Z M-30,22 H30 V30 H-30Z", "#d6b98d"), 5) + line("M-7,-22 Q-14,-36 -24,-36 M7,-22 Q14,-36 24,-36", INK, 4.4) + dot(-25, -36, 4.4, fill=INK) + dot(25, -36, 4.4, fill=INK)
       + s.toon("M0,-28 A17,15 0 1 1 -.1,-28Z", "#fff6e2", "", 5) + dot(-7, -13, 6.6, 7.4, "#fff", INK, 3) + dot(7, -13, 6.6, 7.4, "#fff", INK, 3) + dot(-6, -12, 3.2, 3.8, INK) + dot(8, -12, 3.2, 3.8, INK) + path("M-3,-3 Q0,0 3,-3", stroke=INK, w=3))

wool = path(rounded(0, 0, 104, 104, 20), "#ffdf9e")
wool = s.toon(cloud(0, 0, 43, 43, 12, .26, 3), "#ffe2ae", dot(14, 18, 44, 42, "#f3c98a") + dot(-4, -4, 42, 42, "#ffe9c2") + line("M-28,-8 C-28,-30 6,-34 10,-12 C12,4 -14,8 -14,-6 C-13,-14 -2,-14 -2,-7", "#c99656", 4.6) + line("M2,24 C16,28 32,18 28,4", "#c99656", 4.6) + line("M-32,18 C-26,28 -14,30 -8,26", "#c99656", 4.6), W)
s.part("wool", wool)
s.part("wool_bit", s.toon(cloud(0, 0, 12, 10, 6, .3, 2), "#ffe2ae", "", 4))

bottle = s.toon("M-16,-14 H16 Q27,-8 27,6 V38 Q27,46 19,46 H-19 Q-27,46 -27,38 V6 Q-27,-8 -16,-14Z", "#5ff0b0", box(-30, 8, 60, 40, "#22c98a") + dot(-12, 22, 5, fill="#d8ffee") + dot(8, 32, 7, fill="#d8ffee") + dot(12, 14, 3.4, fill="#d8ffee"), W)
s.part("bottle", bottle + box(-17, -24, 34, 12, "#ff6fb5", 4, INK, 5) + line("M0,-24 V-30", INK, 11) + line("M0,-23 V-30", "#ffd23b", 5) + dot(0, -39, 11, 11, "none", INK, 11) + dot(0, -39, 11, 11, "#c8f4ff", "#ffd23b", 5, 'fill-opacity=".5"') + shine(-15, 4, 7, -80))

ring = dot(0, 0, 53, 53, "#bff0ff", more='fill-opacity=".20"') + dot(0, 0, 52, 52, "none", "#ffffff", 4.4) + path("M-46,18 A49,49 0 0 0 40,28", stroke="#ff9fe0", w=5, more='opacity=".85"') + path("M44,-16 A47,47 0 0 0 20,-42", stroke="#8ff5d8", w=5, more='opacity=".85"') + path("M-41,-14 A43,43 0 0 1 -14,-41", stroke="#fff", w=9) + dot(-42, 2, 4, fill="#fff") + dot(24, 34, 7, 4, "#fff", more='opacity=".8" transform="rotate(-40 24 34)"')
s.part("bubble", dot(0, 0, 55, 55, "none", "#2b6a9a", 3, 'opacity=".55"') + ring)

magnet = "M-44,-48 H-16 V2 A16,16 0 0 0 16,2 V-48 H44 V4 A44,42 0 0 1 -44,4Z"
s.part("magnet", s.toon(magnet, "#ff3344", box(-60, -52, 120, 21, "#f2f6ff") + box(8, -52, 60, 21, "#cdd8ea") + path("M-60,12 Q0,60 60,12 V60 H-60Z", "#c8182e") + line("M-35,-24 V4", "#ff98a0", 6), W) + path("M-5,14 L4,14 L0,22 L8,22 L-5,38 L-2,27 L-9,27Z", "#ffe14a", INK, 3))


def switch(name, base, on):
    k = 1 if on else -1
    body = s.toon("M0,-36 A36,36 0 1 1 -.1,-36Z", "#f2f6ff", dot(0, 12, 38, 34, "#c5d0e6") + dot(0, 0, 31, 31, "#f2f6ff"), W) + dot(0, 0, 25, 25, base, INK, 4.6) + path("M-5,-15 H7 L2,-3 H11 L-7,17 L-2,3 H-11Z", "#fff", INK, 3)
    s.part(name, body + shine(-15, -23, 8) + dot(k * 0, 0, .1, fill="none"))


switch("switch", "#7d88a3", False)
switch("switch_on", "#ff3344", True)

s.part("foam", s.toon(cloud(0, 2, 44, 21, 11, .42, 6), "#ffffff", path("M-70,10 Q0,30 70,8 V60 H-70Z", "#c4e6fb") + dot(-22, -6, 9, fill="#e2f4ff") + dot(18, -4, 12, fill="#e2f4ff") + dot(-22, -6, 9, fill="none", stroke="#9ed4f2", w=2.4) + dot(18, -4, 12, fill="none", stroke="#9ed4f2", w=2.4) + dot(-2, 8, 6, fill="none", stroke="#9ed4f2", w=2.4), W))
s.part("suds", s.toon(cloud(0, 0, 25, 13, 8, .5, 5), "#ffffff", path("M-40,5 Q0,14 40,4 V30 H-40Z", "#cdeafc"), 4), (0, 8))
s.part("suds_2", s.toon(cloud(0, 0, 15, 11, 6, .5, 9), "#ffffff", path("M-40,4 Q0,12 40,3 V30 H-40Z", "#cdeafc"), 4), (0, 7))
s.part("fleck", dot(0, 0, 8, fill="#fff", stroke=INK, w=3) + dot(-2.5, -2.5, 2.6, fill="#bfe6fb"))

tap = box(-11, -46, 22, 30, "#c9d5e6", 4, INK, 5.4) + s.toon("M-30,-18 H30 Q36,-18 34,-10 L26,14 H-26 L-34,-10 Q-36,-18 -30,-18Z", "#8fa4c4", box(-40, -20, 80, 10, "#dfe8f6") + box(10, -20, 40, 40, "#6f84a6"), W)
s.part("tap", tap + "".join(dot(x, 20, 4, 4.4, "#5cc8ff", INK, 3) for x in (-17, 0, 17)))
s.part("wheel", "".join(line(f"M0,0 L{30 * math.cos(a):.1f},{30 * math.sin(a):.1f}", INK, 15) for a in (0, 2.094, 4.189)) + "".join(dot(30 * math.cos(a), 30 * math.sin(a), 11, fill="#2f9bff", stroke=INK, w=5) for a in (0, 2.094, 4.189))
       + "".join(line(f"M0,0 L{30 * math.cos(a):.1f},{30 * math.sin(a):.1f}", "#2f9bff", 7) for a in (0, 2.094, 4.189)) + dot(0, 0, 12, fill="#fff", stroke=INK, w=4.6) + path("M0,-7 C5,0 5,5 0,6 C-5,5 -5,0 0,-7Z", "#2f9bff"))

# The way out is a small round door in the machine.
s.part("door_ring", dot(0, 0, 47, 47, "#2a1a4a", INK, 24) + dot(0, 0, 47, 47, "none", "#eef3fb", 12) + "".join(dot(47 * math.cos(math.radians(a)), 47 * math.sin(math.radians(a)), 3, fill="#8fa0bd") for a in range(22, 382, 45)))
s.part("door_light", dot(0, 0, 41, 41, "#fff7c8") + "".join(path(f"M0,0 L{44 * math.cos(math.radians(a - 8)):.1f},{44 * math.sin(math.radians(a - 8)):.1f} L{44 * math.cos(math.radians(a + 8)):.1f},{44 * math.sin(math.radians(a + 8)):.1f}Z", "#ffe14a") for a in range(0, 360, 36)) + dot(0, 0, 17, fill="#fff"))
s.part("door", s.toon("M0,-39 A39,39 0 1 1 -.1,-39Z", "#ff7a3c", path("M-50,8 Q0,40 50,8 V60 H-50Z", "#e0561f") + dot(0, 0, 27, 27, "none", "#ffb48a", 5), 5) + path("M-17,-6 Q-11,0 -5,-6 M5,-6 Q11,0 17,-6 M-5,12 H5", stroke=INK, w=4.4) + shine(-20, -24, 9))

# Signs.
s.part("round", "".join(path("M-26,17 A31,31 0 1 1 25,18", stroke=c, w=w) for c, w in ((INK, 23), ("#ffffff", 12))) + path("M45,31 L6,3 L4,46Z", "#ffffff", INK, 6.5))
s.part("arrow", s.toon("M-15,-44 H15 V0 H38 L0,44 L-38,0 H-15Z", "#ffffff", path("M0,-60 H60 V60 H0Z", "#d5e4f7"), W))
s.part("pad", s.toon(rounded(0, 0, 74, 74, 22), "#ffffff", box(-40, 14, 80, 30, "#cfd9ec"), W))
s.part("star", s.toon("M0,-34 L10,-12 L34,-9 L16,8 L21,32 L0,20 L-21,32 L-16,8 L-34,-9 L-10,-12Z", "#ffd23b", path("M0,-40 L60,-40 V60 H0Z", "#ffb01f") + shine(-9, -12, 6), W))
s.part("star_no", s.toon("M0,-34 L10,-12 L34,-9 L16,8 L21,32 L0,20 L-21,32 L-16,8 L-34,-9 L-10,-12Z", "#5a4a78", "", W))
s.part("clock", s.toon("M0,-28 A28,28 0 1 1 -.1,-28Z", "#ffffff", dot(0, 0, 25, 25, "none", "#b9c8e4", 5), W) + line("M0,0 V-15 M0,0 L10,6", INK, 5))
s.part("spark", star(0, 0, 20, "#ffffff", points=4, inner=.3))
s.part("ring", dot(0, 0, 40, 40, "none", "#ffffff", 9))
s.part("flake", dot(0, 0, 9, 7, "#ffffff"))
s.save(OUT)

# What the clothes have on them. White parts get their colour in the game.
c = Sheet("cloth", (-110, -130, 220, 220), 0.6)
c.part("pocket", path("M-34,-30 H34 V18 Q34,24 28,27 L0,38 L-28,27 Q-34,24 -34,18Z", "#ffffff", INK, 5) + line("M-28,-16 H28 M-28,-10 V16 L0,31 L28,16 V-10", "#00000055", 3, 'stroke-dasharray="7 5"') + box(-34, -30, 68, 11, "#00000022"))
c.part("tag", path("M-27,-18 H27 V18 H-27Z", "#ffffff", INK, 4) + path("M-20,-4 L-17,8 H-5 L-2,-4 M-20,-1 Q-15,-5 -11,-1 T-2,-1", stroke="#4a5a8a", w=2.8) + path("M4,8 L12,-6 L20,8Z", stroke="#4a5a8a", w=2.8) + line("M-20,13 H20", "#ff5a7d", 2.6))
c.part("patch_heart", path(rounded(0, 0, 60, 60, 12), "#ffffff", INK, 5) + path(rounded(0, 0, 49, 49, 8), "none", "#00000066", 2.6, 'stroke-dasharray="6 4"') + heart(0, 2, 15, "#ff3f6f"))
c.part("patch_star", path(rounded(0, 0, 60, 60, 12), "#ffffff", INK, 5) + path(rounded(0, 0, 49, 49, 8), "none", "#00000066", 2.6, 'stroke-dasharray="6 4"') + star(0, 1, 19, "#3d57d6"))
c.part("patch_sun", path("M0,-30 A30,30 0 1 1 -.1,-30Z", "#ffffff", INK, 5) + star(0, 0, 22, "#ff9d2e", points=9, inner=.66) + dot(0, 0, 11, fill="#ffd84a"))
c.part("little", dot(0, 0, 13, 13, "#ffffff", INK, 4.6) + dot(-4, -4, 2, fill=INK) + dot(4, -4, 2, fill=INK) + dot(-4, 4, 2, fill=INK) + dot(4, 4, 2, fill=INK))
c.part("fold", path("M-60,-6 C-30,-16 20,-14 62,2 C24,0 -20,2 -60,-6Z", "#ffffff"))
c.part("m_star", star(0, 1, 22, "#ffffff"))
c.part("m_flower", "".join(dot(13 * math.cos(math.radians(a)), 13 * math.sin(math.radians(a)), 9, fill="#ffffff") for a in range(0, 360, 72)))
c.part("m_heart", heart(0, 1, 15, "#ffffff"))
c.part("m_moon", path("M7,-17 A18,18 0 1 0 7,17 A15,15 0 1 1 7,-17Z", "#ffffff"))
c.part("m_drop", path("M0,-20 C10,-4 13,2 13,8 A13,13 0 0 1 -13,8 C-13,2 -10,-4 0,-20Z", "#ffffff"))
c.part("m_leaf", path("M0,-22 C18,-10 16,10 0,22 C-16,10 -18,-10 0,-22Z", "#ffffff"))
c.part("m_ring", dot(0, 0, 14, 14, "none", "#ffffff", 6))
c.part("m_flash", path("M4,-22 L-12,4 H0 L-6,22 L13,-5 H2 L10,-22Z", "#ffffff"))
c.part("m_cross", line("M-13,-13 L13,13 M13,-13 L-13,13", "#ffffff", 7))
c.save(OUT)
