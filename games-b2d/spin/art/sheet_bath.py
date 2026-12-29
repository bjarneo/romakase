"""What the sock sees through the glass: a bathroom at four times of the day, and the cat."""
import math
import random
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).parent))
from pen import Sheet, at, box, cloud, dot, heart, line, path, rounded, shade, star  # noqa: E402

OUT = Path(sys.argv[1])
R = 266
s = Sheet("bath", (-R, -R, 2 * R, 2 * R), 0.5)


def soft(d, base, inner="", edge=None, w=4):
    """A shape far away: its line is a darker tone of its own colour."""
    e = edge or shade(base, -.3)
    return f'<path d="{d}" fill="{base}" stroke="{e}" stroke-width="{2 * w}" stroke-linejoin="round"/>' + s.clip(d, f'<path d="{d}" fill="{base}"/>{inner}')


def tiles(base, joint, light, size=66, seed=1, upto=R):
    dice = random.Random(seed)
    out = box(-R, -R, 2 * R, 2 * R, joint)
    y = -R
    while y < upto:
        x = -R
        while x < R:
            out += box(x + 2.5, y + 2.5, size - 5, size - 5, light if dice.random() < .22 else base, 7)
            x += size
        y += size
    return out


def window(x, y, w, h, frame, view):
    d = f"M{x},{y + h} V{y + w / 2} A{w / 2},{w / 2} 0 0 1 {x + w},{y + w / 2} V{y + h}Z"
    out = soft(d, "#ffffff", view, shade(frame, -.25), 12) + path(d, "none", frame, 13)
    out += line(f"M{x + w / 2},{y} V{y + h} M{x},{y + h * .55} H{x + w}", frame, 9) + box(x - 22, y + h - 2, w + 44, 17, frame, 6, shade(frame, -.25), 4)
    return out


def plant(x, y, pot, leaf, k=1.0):
    out = "".join(at(0, -26, soft("M0,0 C-20,-20 -17,-52 0,-70 C17,-52 20,-20 0,0Z", shade(leaf, .12 if a % 2 else 0), line("M0,-4 V-60", shade(leaf, -.2), 3), w=3), a * 27 - 81) for a in range(7))
    return at(x, y, out + soft("M-27,-32 H27 L20,12 H-20Z", pot, box(-30, -32, 60, 10, shade(pot, .25)), w=3.4), 0, k)


def bottle(x, y, w, h, base, cap):
    return soft(f"M{x - w / 2},{y} V{y - h + 12} Q{x - w / 2},{y - h} {x - w / 4},{y - h} H{x + w / 4} Q{x + w / 2},{y - h} {x + w / 2},{y - h + 12} V{y}Z", base, box(x - w / 2, y - h * .62, w, h * .34, "#ffffff", more='opacity=".75"') + box(x + w * .16, y - h, w, h, shade(base, -.14), more='opacity=".5"'), w=3.2) + box(x - 7, y - h - 15, 14, 13, cap, 3, shade(cap, -.3), 3)


def towel(x, y, w, h, base, stripe):
    return soft(f"M{x},{y} H{x + w} V{y + h} Q{x + w * .75},{y + h + 9} {x + w / 2},{y + h} T{x},{y + h}Z", base, box(x, y + h * .7, w, h * .08, stripe) + box(x, y + h * .84, w, h * .05, stripe) + box(x + w * .7, y, w * .3, h + 20, shade(base, -.12)), w=3.4)


def rail(x, y, w, tone):
    return line(f"M{x},{y} H{x + w}", shade(tone, -.3), 13) + line(f"M{x},{y} H{x + w}", tone, 7) + dot(x, y, 9, fill=tone, stroke=shade(tone, -.3), w=4) + dot(x + w, y, 9, fill=tone, stroke=shade(tone, -.3), w=4)


# Cotton: a fresh morning.
sun = box(-R, -R, 2 * R, 2 * R, "#aee6ff") + dot(-88, -120, 46, fill="#fff6c9") + dot(-88, -120, 31, fill="#ffe27a") + path(cloud(-170, -92, 44, 15, 8, .5, 3), "#ffffff") + path("M-260,0 Q-170,-70 -90,-14 T60,-20 V90 H-260Z", "#a9e08a") + path("M-260,30 Q-150,-20 -60,20 T90,10 V90 H-260Z", "#86cf74")
b = tiles("#e4f8f1", "#c4ebe1", "#f2fffa", seed=2) + box(-R, 62, 2 * R, 30, "#9fdccf") + box(-R, 62, 2 * R, 7, "#ffffff", more='opacity=".6"')
b += window(-196, -206, 178, 200, "#ffffff", sun)
b += box(46, -64, 190, 15, "#ffffff", 5, "#a5d3c9", 4) + plant(84, -76, "#ff9d8a", "#6fc98a", .92) + bottle(138, -65, 36, 66, "#ffc4dc", "#ff8fb8") + bottle(182, -65, 30, 50, "#b9dcff", "#6fb2f2") + dot(222, -82, 16, fill="#fff2a8", stroke="#e2c65c", w=4)
b += rail(52, 22, 170, "#e9f2f6") + towel(76, 22, 74, 104, "#ffe58f", "#ffffff") + towel(158, 22, 48, 74, "#ffffff", "#ffb3c8")
b += path("M-266,130 H266 V266 H-266Z", "#ffffff") + path("M-266,130 H266 V148 H-266Z", "#d5efe9")
s.part("bath_0", b)

# Wool: a warm afternoon with a washing line.
hill = box(-R, -R, 2 * R, 2 * R, "#ffe0b0") + path("M-260,70 Q-40,-10 40,40 T260,30 V200 H-260Z", "#f2a866") + "".join(path(cloud(x, y, 25, 30, 8, .35, x), c) + line(f"M{x},{y + 20} V{y + 58}", "#a8633f", 6) for x, y, c in ((74, -104, "#ff9d4a"), (128, -92, "#f07a4a"), (184, -110, "#ffc04a")))
b = box(-R, -R, 2 * R, 2 * R, "#ffdcd6") + "".join(box(x, -R, 25, 2 * R, "#ffcfc9") for x in range(-R, R, 50)) + "".join(heart(x + 37, y + (x // 50 % 2) * 34, 5, "#f7a9ab") for x in range(-R, R, 50) for y in range(-240, 60, 68))
b += box(-R, 60, 2 * R, 220, "#e9a59d") + box(-R, 60, 2 * R, 11, "#fff1ec") + "".join(line(f"M{x},76 V266", "#d98f88", 4) for x in range(-250, R, 44))
b += window(48, -196, 172, 186, "#fff4ea", hill)
b += line("M-270,-150 Q-120,-96 40,-150", "#c9867e", 5)


def jumper(x, y, base, mark, turn, k=1.0):
    d = "M-30,-28 Q0,-14 30,-28 L62,2 L46,22 L34,12 V54 H-34 V12 L-46,22 L-62,2Z"
    body = soft(d, base, box(-70, 14, 140, 9, mark) + box(-70, 29, 140, 5, mark) + box(-70, 45, 140, 12, shade(base, -.14)) + "".join(dot(q, -2, 3.4, fill=mark) for q in range(-50, 60, 14)), w=3.6)
    return at(x, y, body + box(-24, -38, 8, 18, "#f7d9a0", 2, "#b98a52", 3) + box(16, -38, 8, 18, "#f7d9a0", 2, "#b98a52", 3), turn, k)


b += jumper(-186, -92, "#8fd0cb", "#ffffff", 4) + jumper(-58, -78, "#f7c25c", "#fff6df", -2)
b += rail(-226, 8, 130, "#fff4ea") + towel(-206, 8, 80, 84, "#c9a4e8", "#f6ecff") + plant(20, 62, "#8fd0cb", "#8fbf6a", .8)
b += path("M-266,140 H266 V266 H-266Z", "#fff4ea") + box(-R, 140, 2 * R, 15, "#eec7ba")
s.part("bath_1", b)

# Night: the moon looks in.
dice = random.Random(5)
night = box(-R, -R, 2 * R, 2 * R, "#33408f") + "".join(star(dice.uniform(-150, 150), dice.uniform(-250, 20), dice.uniform(3, 6), "#fff3b8", points=4, inner=.35) for _ in range(46)) + dot(8, -128, 60, fill="#4c5cb4") + dot(8, -128, 45, fill="#fff3c2") + dot(-6, -140, 9, fill="#f2dc94") + dot(22, -120, 13, fill="#f2dc94") + dot(4, -106, 6, fill="#f2dc94") + path("M-260,40 L-120,-10 L-70,22 L10,-20 L90,26 L150,-4 L260,40 V120 H-260Z", "#232c6b")
b = tiles("#3a3f8a", "#2f3376", "#434a9a", seed=7) + box(-R, 74, 2 * R, 26, "#5a5fb8")
b += window(-104, -214, 218, 226, "#8f94dc", night)
b += box(-250, -34, 118, 13, "#6d72c4", 5, "#282c69", 4) + bottle(-222, -35, 28, 52, "#7f6fd0", "#b9a9ff") + bottle(-188, -35, 34, 40, "#4f8fc4", "#a4dcff") + plant(-152, -48, "#7f6fd0", "#3f7f8f", .62)
b += dot(190, -36, 74, fill="#ffd98a", more='opacity=".16"') + dot(190, -36, 48, fill="#ffd98a", more='opacity=".28"') + soft("M168,-10 L176,-58 H204 L212,-10Z", "#ffe6a4", w=3.4) + box(186, -8, 8, 30, "#6d72c4") + box(138, 20, 112, 13, "#6d72c4", 5, "#282c69", 4)
b += path("M-266,132 H266 V266 H-266Z", "#6a70c6") + box(-R, 132, 2 * R, 13, "#484da0")
s.part("bath_2", b)

# Spin dryer: a hot evening.
sea = box(-R, -R, 2 * R, 2 * R, "#ffb45c") + box(-R, -90, 2 * R, 90, "#ff9a56") + dot(0, -30, 66, fill="#ffd97a") + dot(0, -30, 49, fill="#fff2b0") + box(-R, -18, 2 * R, 300, "#f0706a") + "".join(line(f"M{-34 + (i % 3) * 9},{-6 + i * 13} H{30 - (i % 2) * 12}", "#ffd08a", 5) for i in range(6))
palm = line("M-92,110 Q-84,20 -62,-44", "#a34a5a", 13) + "".join(at(-62, -46, path("M0,0 Q34,-26 74,6 Q36,-6 0,8Z", "#b8506a"), a) for a in (-160, -115, -62, -18, 24, 160))
b = box(-R, -R, 2 * R, 2 * R, "#ffcf8a") + "".join(path(f"M-270,{y} Q-200,{y - 18} -130,{y} T10,{y} T150,{y} T290,{y} V{y + 14} Q220,{y - 4} 150,{y + 14} T10,{y + 14} T-130,{y + 14} T-270,{y + 14}Z", "#ffc274") for y in range(-250, 100, 44))
b += window(-120, -216, 246, 300, "#fff0d0", sea + palm)
b += box(-250, -90, 96, 13, "#fff0d0", 5, "#d98f4a", 4) + bottle(-222, -91, 30, 58, "#ff8f7a", "#fff0d0") + bottle(-184, -91, 34, 44, "#ffe07a", "#ff8f7a") + plant(200, 86, "#ff8f7a", "#9fae4a", 1.15)
b += rail(-246, 6, 100, "#fff0d0") + towel(-230, 6, 66, 90, "#ff9d86", "#fff0d0")
b += path("M-266,136 H266 V266 H-266Z", "#fff0d0") + box(-R, 136, 2 * R, 15, "#f0b878")
s.part("bath_3", b)
s.save(OUT)

# The cat. It is large, and it stays behind the glass.
c = Sheet("cat", (-190, -190, 380, 380), 0.5)
FUR, DARK, LIGHT, EDGE = "#b7b2dc", "#918bc2", "#f5f2ff", "#5d5690"


def fur(d, base, inner="", w=5):
    return f'<path d="{d}" fill="{base}" stroke="{EDGE}" stroke-width="{2 * w}" stroke-linejoin="round"/>' + c.clip(d, f'<path d="{d}" fill="{base}"/>{inner}')


ear = "M-52,22 C-50,-22 -34,-52 -18,-62 C4,-46 26,-14 34,18Z"
c.part("cat_ear", fur(ear, FUR, path("M-38,24 C-34,-14 -24,-34 -16,-42 C-2,-26 12,-4 16,24Z", "#f7b3cf") + path("M20,-70 H60 V30 H30Z", DARK)), (0, 16))
head = "M0,-92 C54,-94 100,-66 112,-16 C120,26 104,60 70,76 C44,88 20,90 0,90 C-20,90 -44,88 -70,76 C-104,60 -120,26 -112,-16 C-100,-66 -54,-94 0,-92Z"
stripes = "".join(path(d, DARK) for d in ("M-9,-100 H9 L5,-50 Q0,-42 -5,-50Z", "M-40,-100 L-22,-100 L-22,-60 Q-27,-54 -31,-62Z", "M40,-100 L22,-100 L22,-60 Q27,-54 31,-62Z",
                                             "M-130,-4 L-84,4 Q-78,10 -86,13 L-130,14Z", "M130,-4 L84,4 Q78,10 86,13 L130,14Z", "M-130,30 L-86,30 Q-80,35 -87,39 L-124,48Z", "M130,30 L86,30 Q80,35 87,39 L124,48Z"))
c.part("cat_head", fur(head, FUR, stripes + path("M-120,60 Q0,110 120,60 V110 H-120Z", DARK, more='opacity=".6"') + dot(-24, 48, 38, 31, LIGHT) + dot(24, 48, 38, 31, LIGHT) + dot(0, 68, 26, 24, LIGHT))
       + path("M-10,25 Q0,20 10,25 Q8,37 0,39 Q-8,37 -10,25Z", "#ff8fb4", EDGE, 4) + "".join(line(f"M{k * 46},{44 + i * 11} L{k * 116},{34 + i * 17}", "#ffffff", 3.4, 'opacity=".9"') for k in (-1, 1) for i in range(3)))
c.part("cat_smile", path("M0,38 V47 M-20,45 Q-11,58 0,47 Q11,58 20,45", stroke=EDGE, w=5))
c.part("cat_open", path("M0,38 V45", stroke=EDGE, w=5) + path("M-20,45 Q0,51 20,45 Q18,76 0,77 Q-18,76 -20,45Z", "#9a3f68", EDGE, 5) + path("M-10,70 Q0,58 10,70 Q0,78 -10,70Z", "#ff9fb8"))
c.part("cat_eye", dot(0, 0, 27, 29, "#ffd65a", EDGE, 6) + path("M-24,-10 Q0,-30 24,-10 Q0,-20 -24,-10Z", "#f2a93a"))
c.part("cat_pupil", dot(0, 0, 12, 19, "#2a2050") + dot(-4, -8, 5, 6, "#ffffff"))
c.part("cat_big", dot(0, 0, 20, 23, "#2a2050") + dot(-7, -9, 7.4, 8.4, "#ffffff") + dot(7, 9, 3.6, fill="#ffffff"))
c.part("cat_shut", path("M-24,-2 Q0,18 24,-2", stroke=EDGE, w=7))
c.part("cat_glad", path("M-24,8 Q0,-18 24,8", stroke=EDGE, w=7))
c.part("cat_lid", path("M-32,2 C-32,-24 -18,-34 0,-34 C18,-34 32,-24 32,2 Q0,10 -32,2Z", FUR, EDGE, 5))
c.part("cat_paw", fur("M-30,64 V0 C-34,-34 34,-34 30,0 V64Z", FUR, path("M-40,-40 H40 V16 Q0,28 -40,16Z", LIGHT)) + line("M-10,-24 V-8 M10,-24 V-8", EDGE, 4.6))
c.part("cat_pads", fur("M-32,64 V0 C-36,-38 36,-38 32,0 V64Z", LIGHT) + dot(0, 6, 14, 11, "#ff9fc0") + "".join(dot(x, y, 6, 7, "#ff9fc0") for x, y in ((-19, -9), (-7, -18), (7, -18), (19, -9))))
c.part("cat_body", fur("M-96,150 C-110,60 -70,0 0,0 C70,0 110,60 96,150Z", FUR, path("M-130,60 L-72,70 L-130,90Z M130,60 L72,70 L130,90Z M-130,104 L-78,110 L-130,130Z M130,104 L78,110 L130,130Z", DARK) + dot(0, 90, 50, 76, LIGHT)), (0, 0))
c.part("cat_tail", fur("M-14,120 C-20,60 20,40 14,-10 C10,-44 -34,-48 -36,-14 C-36,0 -20,2 -16,-6 C-14,20 -46,50 -40,120Z", FUR, path("M-60,-60 H60 V-20 H-60Z M-60,20 H60 V40 H-60Z M-60,70 H60 V90 H-60Z", DARK)), (-26, 116))
c.save(OUT)
