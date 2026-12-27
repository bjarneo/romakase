"""The drowned coast and the hanging islands."""
from la_land_dark import *

HULL, HULL2, HULL3 = "#6c6a6e", "#33323a", "#a4a09e"
WET, WET2 = "#7a8078", "#3a4240"
DROWN, DROWN2 = "#7a8c88", "#3c4a4a"


def net(x, y, w, h, seed=1, load=""):
    """An old net that hangs from its two upper corners."""
    r = random.Random(seed)
    d = f"M0,0 C{f(w * .1)},{f(h * .7)} {f(w * .3)},{h} {f(w * .5)},{h} C{f(w * .7)},{h} {f(w * .9)},{f(h * .7)} {w},0 Z"
    mesh = "".join(line(f"M{f(i * 13 - h)},0 l{h},{h} M{f(i * 13)},0 l{-h},{h}", "#8a8064", 2) for i in range(int((w + h) / 13) + 2))
    return at(x, y, path(d, "#1c1a1c", 0, more='opacity=".45"') + load + clip(d, mesh) + two(d.replace(" Z", ""), "#8a8064", 2.4, 3))


def coast():
    r = random.Random(4)
    fan = "".join(two(f"M0,2 C{x * .3:.0f},{-h * .4:.0f} {x * .9:.0f},{-h * .6:.0f} {x},{-h}", BONE2, 4) for x, h in ((-52, 70), (-32, 108), (-8, 124), (18, 118), (42, 92), (58, 58)))
    D("coral_fan", L(fan + net(-50, -96, 102, 66, 3, skull(48, 62, .8, 12) + bone(28, 44, 52, 34, 5)) + skull(-24, 10, .74, -20)), sway=.004, wide=44)
    t, e = branch(91, 150, 16, .1, 3, .9, "#8a8478", "#46423e")
    D("coral_tree", L(t + "".join(path(f"M{f(x - 3)},{f(y)} L{f(x)},{f(y + 15)} L{f(x + 4)},{f(y + 1)} Z", "#2c3430", 2) for x, y in e)), L(rope(0, 0, 0, 14) + hanged(0, 20, .7, c=DROWN, c2=DROWN2), "", "swing", (34, -88)), sway=.003, wide=42)
    D("coral_brain", L(pile(7, 15, 96, 56, .92) + drips(10, -6, 3, 30, 12, "#22282a", 4)), wide=60)
    D("tubes", L("".join(cel(f"M{x - w},6 L{x - w * .8:.0f},{-h} H{x + w * .8:.0f} L{x + w},6 Z", RUST, RUST2, 5, -4, 0, RUST3) + oval(x, -h, w * .8, w * .34, BLACK, 4) + drips(x + 2, -h + 6, 2, w, h * .5, "#1c2022", x) for x, w, h in ((-28, 14, 62), (26, 15, 84), (0, 17, 44))) + bone(0, -44, 14, -72, 5) + pool(8, 12, 46, 8, "#22282c", "#14181c")), wide=48)
    D("palm", L(cel("M-10,6 C-2,-60 -16,-110 -6,-168 L8,-168 C2,-110 14,-60 14,6 Z", WET, WET2, 5, -3, 0, inside=line("M-10,-30 h24 M-10,-66 h22 M-12,-102 h20 M-10,-136 h18", WET2, 4)) + "".join(two(f"M2,-166 C{x * .5:.0f},{-190 + abs(x) * .1:.0f} {x},{-180 + abs(x) * .2:.0f} {x * 1.2:.0f},{-130 + abs(x) * .1:.0f}", "#34403a", 6) + "".join(line(f"M{x * (.4 + .2 * k):.0f},{-180 + k * 9 + abs(x) * .1:.0f} l{4 if x > 0 else -4},16", "#34403a", 3) for k in range(4)) for x in (-58, -30, 34, 62))), L(rope(0, 0, 0, 12) + at(0, 10, cage(40, 80, skull(0, 74, .74, 8))), "", "swing", (46, -154)), sway=.004, wide=40)
    hull = "M-130,6 C-148,-50 -120,-110 -64,-130 L-20,-124 L-36,-100 L-12,-86 L-30,-60 L-8,-36 L-20,8 Z M4,8 L20,-34 L0,-60 L22,-88 L4,-112 L20,-128 C84,-130 136,-70 136,6 C100,18 40,18 4,8 Z"
    D("shell_house", L("".join(two(f"M{x},0 C{x - 6},{-50} {x - 4},{-90} {x},{-118}", HULL2, 8) for x in (-20, -4, 10)) + cel(hull, HULL, HULL2, 7, -10, -8, HULL3, inside=line("M-140,-40 H-10 M-124,-84 H0 M10,-40 H140 M10,-84 H122", HULL2, 4.4) + spots(3, 16, 0, -50, 130, 60, 2, 8, RUST2)) + "".join(oval(x, y, 11, 11, BLACK, 5) for x, y in ((-92, -62), (-56, -66), (64, -64), (100, -56))) + drips(-92, -50, 3, 16, 40, "#1c2022", 2) + drips(64, -52, 3, 16, 44, "#1c2022", 5) + skull(-92, -52, .42) + lying(-4, 18, .74, 0, DROWN, DROWN2, blood=False)), L(oval(0, 0, 7, 7, "#ffb050", 4), "", "light", (100, -56)), wide=112)
    D("shell", L(path("M-26,6 C-22,-14 16,-18 28,-2 C24,12 -14,14 -26,6 Z", "#c8c4b0", 4.4) + "".join(two(f"M{x},4 C{x - 6},{-8} {x + 2},{-16} {x + 8},{-14}", BONE, 3) for x in (-14, -4, 6, 16)) + skull(-24, 8, .5, -70)), wide=34)
    D("starfish", L(hand_up(0, 6, .56, 74, DROWN, DROWN2, DROWN2)), wide=20)
    D("sea_grass", L("".join(two(f"M{x * .4:.0f},4 C{x * .3:.0f},{-h * .5:.0f} {x * 1.3:.0f},{-h * .6:.0f} {x},{-h}", "#2e3a34", 4) for x, h in ((-22, 30), (-10, 46), (2, 38), (12, 52), (24, 28)))), sway=.03, wide=24)
    D("anemone", L(flesh("M-24,6 C-30,-14 -22,-32 -14,-36 H16 C24,-30 30,-14 24,6 C10,12 -12,12 -24,6 Z", c="#6e5660", c2="#33262e") + oval(1, -36, 16, 7, "#2a0e16", 4) + fangs(-14, -33, 16, -33, 6, 10, BONE3, 1, 4)), L("".join(two(f"M{x * .4:.0f},0 C{x * .5:.0f},{-h * .5:.0f} {x * 1.2:.0f},{-h * .7:.0f} {x},{-h}", "#8a6a74", 4.6) for x, h in ((-30, 26), (-16, 38), (0, 32), (16, 42), (30, 24))) + bone(-4, -2, 12, -22, 4), "", "sway", (0, -38)), wide=38)
    D("reef_stone", L(boulder(23, 98, 58), "rock"), L(path("M-44,-12 C-20,-4 20,-6 46,-14 L42,4 C20,14 -20,14 -42,4 Z", "#14181c", 0, more='opacity=".6"') + chain(-40, -28, 40, -18, 26, 6) + skull(-30, 14, .7, -20)), wide=62)
    D("reef_wreck", L("".join(two(f"M{x},4 C{x - 30},{-50} {x - 24},{-100 - k * 6} {x + 14},{-130 - k * 9}", WOOD2, 10) for k, x in enumerate((-110, -70, -30, 10))) + cel("M-6,8 L-20,-40 L6,-70 L-8,-100 L30,-150 C90,-160 150,-110 160,-50 L150,8 C100,20 40,18 -6,8 Z", HULL, HULL2, 7, -11, -9, HULL3, inside=line("M-10,-44 H158 M4,-90 H140 M50,-154 V14 M104,-140 V14", HULL2, 4.6) + spots(8, 16, 80, -60, 80, 70, 2, 9, RUST2)) + path("M64,-60 L100,-66 L92,-34 L108,-12 L70,-8 L56,-30 Z", BLACK, 5) + skull(84, -14, .8, 10) + stencil("GH 12", 100, -108, 15, "#c8b890", 3.4) + two("M-124,-26 C-60,-34 -10,-30 10,-36", WOOD, 8) + sitting(-58, 14, .8, DROWN, DROWN2)), L(net(0, 0, 88, 66, 5, skull(44, 56, .8) + bone(24, 40, 60, 34, 5)), "", "", (-64, -112)), L(crow(0, 0, 1.0), "", "", (74, -154)), wide=140)
    D("reef_boat", L(cel("M-60,-4 L-46,14 H44 L62,-6 C30,2 -30,4 -60,-4 Z", WOOD, WOOD2, 5, -4, -3) + at(-6, 0, lying(0, 0, .6, -3, DROWN, DROWN2, blood=False))))
    D("reef_buoy", L(cel("M-22,6 C-18,18 18,18 22,6 L14,-30 H-14 Z", RUST, RUST2, 5, -3, -2, RUST3) + skull(0, -28, .7, 5) + drips(0, -24, 3, 20, 20, "#1c2022", 3) + chain(-16, 8, -30, 20, 4, 5)), L(oval(0, 0, 5, 5, "#ff4a30", 3.4), "", "light", (0, -64)))
    # Drownhead: a head of steel. The sea goes in and out of its mouth.
    D("only_4", L(cel("M-116,8 C-136,-60 -120,-170 -60,-206 C-20,-226 50,-222 86,-190 C126,-150 130,-60 112,8 C50,24 -60,24 -116,8 Z", HULL, HULL2, 8, -14, -12, HULL3, inside=line("M-124,-60 H124 M-112,-130 H112 M-20,-218 V-130 M50,-214 V-130", HULL2, 5) + spots(6, 22, 0, -110, 120, 90, 3, 12, RUST2)) + bolts([(-106, -76), (108, -76), (-94, -146), (94, -146), (-40, -196), (62, -196)], 4, HULL3)
      + path("M-82,-116 C-76,-146 -30,-142 -20,-112 C-34,-92 -70,-92 -82,-116 Z M24,-112 C34,-142 82,-144 90,-114 C78,-92 40,-90 24,-112 Z", BLACK, 7) + path("M-70,8 C-80,-40 -60,-68 0,-70 C62,-68 82,-40 72,8 C30,16 -30,16 -70,8 Z", BLACK, 7) + drips(-50, -98, 4, 40, 56, "#14181c", 5) + drips(58, -98, 4, 40, 60, "#14181c", 6)), L(oval(-50, -116, 8, 8, "#ffb050") + oval(56, -116, 8, 8, "#ffb050"), "", "blink"),
      L(path("M-60,6 C-50,-14 50,-14 62,6 C30,16 -30,16 -60,6 Z", "#1c2a30") + "".join(two(f"M{x},{-62 + abs(x) * .2:.0f} V-30", IRON3, 8) for x in (-44, -22, 0, 22, 44)) + at(10, 6, lying(0, 6, .66, 4, DROWN, DROWN2, blood=False)) + crow(30, -210, 1.0)), wide=124)
    # Wreckers Bay: a false light, and the ships that believed it.
    D("only_14", L(cel("M-160,8 L-170,-40 L-120,-60 L-90,-30 L-60,8 Z M60,8 L80,-50 L130,-80 L176,-50 L166,8 Z", HULL, HULL2, 6, -8, -6, HULL3, inside=line("M-166,-16 H-70 M70,-20 H172", HULL2, 4.4)) + "".join(two(f"M{x},4 C{x - 14},{-50} {x},{-90} {x + 24},{-104}", WOOD2, 8) for x in (-140, -112, 100, 134)) + cel("M-46,10 L-30,-210 H30 L46,10 Z", WET, WET2, 7, -9, -6, "#a8b0a4", inside=line("M-42,-40 H42 M-38,-90 H38 M-34,-140 H34", WET2, 5)) + cel("M-42,-210 H42 V-222 H-42 Z", WOOD, WOOD2, 5, -2, -2) + two("M-32,-222 V-256 M32,-222 V-256", IRON, 6) + cel("M-46,-256 L0,-288 L46,-256 Z", RUST, RUST2, 6, -4, -4, RUST3) + path("M-14,10 V-34 H14 V10 Z", BLACK, 5) + stencil("SAFE", 0, -106, 17, "#d8543a", 3.8) + drips(0, -160, 5, 50, 40, BLOOD, 6) + skull(-46, 14, .8, -20) + skull(-66, 18, .8, 10) + lying(80, 22, .8, 0, DROWN, DROWN2)), L(flame(0, 14, 40, 44, ("#c89020", "#ffd050", "#fff2c0")), "", "light", (0, -240)), L(rope(0, 0, 0, 16) + hanged(0, 22, .72, c=DROWN, c2=DROWN2, head="bag"), "", "swing", (-56, -212)), L(rope(0, 0, 0, 24) + hanged(0, 30, .72, sign="RAT"), "", "swing", (58, -212)), wide=160)


def island(seed, w, h):
    """A stone that hangs in the air, with roots and a chain below."""
    r = random.Random(seed)
    pts = [(-w / 2, -4), (-w * .1, -11), (w * .3, -9), (w / 2, -2)] + [(w * (.42 - i * .14), h * (.35 + .65 * math.sin((i + .6) / 6.4 * math.pi)) * r.uniform(.8, 1.1)) for i in range(7)]
    return cel(poly(pts), T0, T1, 5, -5, -5, T3, inside=line(f"M{f(-w * .2)},4 L{f(-w * .1)},{f(h * .5)} M{f(w * .14)},2 L{f(w * .08)},{f(h * .6)}", T2, 3.4))


def sky():
    D("windmill", L(cel("M-46,8 L-32,-140 H32 L46,8 Z", WOOD, WOOD2, 7, -9, -5, WOOD3, inside=line("M-42,-36 H42 M-38,-86 H38 M-14,-140 V8 M16,-140 V8", WOOD2, 4.4)) + path("M-14,10 V-40 H14 V10 Z", BLACK, 5) + path("M-10,-74 H8 V-56 H-10 Z M4,-118 H20 V-102 H4 Z", BLACK, 4.4) + drips(0, -132, 5, 46, 54, BLOOD, 7) + skull(-44, 14, .8, -20) + pool(20, 14, 30, 7)),
      L("".join(at(0, 0, two("M0,0 V-108", WOOD2, 7) + "".join(line(f"M0,{-34 - i * 18} h24", WOOD2, 4) for i in range(5)) + tatter(3, -106, 26, 74, k + 2, CLOTH, CLOTH2), k * 90) for k in range(4)) + at(0, 0, two("M0,0 V-60", WOOD2, 7), 45) + skull(0, 14, .8), "", "turn", (0, -132)), wide=66)
    t, e = branch(103, 240, 22, -.1, 3, .85, "#7a746c", "#3c3836")
    D("cloud_tree", L(t + crow(-10, -128, .9)), L(rope(0, 0, 0, 24) + hanged(0, 30, .8, sign="THIEF"), "", "swing", (-58, -164)), L(rope(0, 0, 0, 16) + hanged(0, 22, .7, c=GREY, c2=GREY2, head="bag"), "", "swing", (56, -150)), sway=.003, wide=44)
    D("kite_pole", L(cel("M-7,6 L-5,-190 H5 L8,6 Z", WOOD, WOOD2, 5, -2, 0) + two("M-40,-168 H44", WOOD, 7) + rope(-34, -166, -34, -150) + skull(-34, -132, .7, 8) + skull(0, -186, .8)), L(tatter(0, 0, 40, 80, 11, "#8a3630", "#4a1a1c"), "", "sway", (4, -164)), wide=18)
    ball = "M-66,-140 C-74,-210 -30,-250 10,-248 C56,-244 80,-206 66,-150 C52,-116 26,-100 0,-96 C-30,-100 -56,-112 -66,-140 Z"
    D("balloon", L(line("M-24,-60 L-46,-122 M24,-60 L46,-122 M-8,-64 L-14,-100 M8,-64 L12,-100", INK, 4) + cel("M-28,-64 H28 L22,-14 H-22 Z", WOOD, WOOD2, 5.5, -4, -3, WOOD3, inside=line("M-26,-46 H26 M-24,-30 H24", WOOD2, 4)) + skull(6, -58, .84, 10) + hand_up(-14, -54, .62, -40) + drips(4, -26, 4, 32, 30, BLOOD, 5) + chain(-20, -14, -34, 10, 8, 6) + chain(20, -14, 34, 10, 8, 6)), L(cel(ball, CLOTH, CLOTH2, 6.5, -10, -10, "#b4aa94", inside=line("M-30,-244 C-44,-200 -40,-140 -20,-100 M14,-248 C20,-200 20,-140 8,-98 M46,-234 C54,-200 46,-140 30,-110", CLOTH2, 5)) + path("M-46,-190 L-22,-200 L-28,-172 L-14,-154 L-40,-150 L-52,-168 Z M30,-216 L48,-210 L40,-190 Z", BLACK, 4) + logo(12, -164, 1.7, "#a8502c") + line("M-60,-130 L-30,-116 M24,-108 L52,-124", INK, 3), "", "sway", (0, -100)), wide=70)
    D("wind_sock", L(cel("M-6,6 L-4,-126 H5 L7,6 Z", IRON, IRON2, 5, -2, 0) + two("M0,-122 L34,-128", IRON, 5)), L(chain(0, 0, 0, 14, 0, 5) + hook(0, 12, 1.0) + at(4, 32, path("M-10,0 C-16,20 -10,40 2,46 C14,40 16,18 10,0 Z", MEAT, 4.4) + line("M-4,8 C-8,20 -4,32 2,40 M6,8 C8,18 8,28 4,36", MEAT2, 3) + bone(0, 0, 2, -12, 4)) + drips(4, 74, 2, 8, 18), "", "swing", (32, -124)), wide=16)
    D("float_stone", L(chain(0, 8, 2, -84, 8, 8) + cel("M-18,8 L-12,-10 H14 L20,8 Z", IRON, IRON2, 5, -3, -2)), L(at(0, 0, boulder(33, 96, 70)), "rock", "bob", (0, -88)), L(slab(8, 0, 22, 30, 6) + skull(-18, 0, .6, -14), "", "bob", (0, -148)), wide=34)
    D("sky_flower", L("".join(two(f"M0,4 C{x * .3:.0f},{-h * .5:.0f} {x},{-h * .7:.0f} {x},{-h}", "#4e4c44", 3) + bone(x - 3, -h - 4, x + 3, -h + 2, 3.4) for x, h in ((-12, 26), (0, 38), (13, 30)))), sway=.03, wide=16)
    D("pinwheel", L(stake(0, 4, 48, 7) + two("M-12,-38 H14", WOOD, 5)), L(tatter(0, 0, 16, 30, 9, "#8a3630", "#4a1a1c"), "", "sway", (6, -38)), wide=14)
    D("bird_house", L(cel("M-7,6 L-5,-176 H5 L8,6 Z", WOOD, WOOD2, 5, -2, 0) + two("M-4,-170 H50 M0,-138 L32,-168", WOOD, 7) + crow(-6, -176, .9, -1)), L(cage(48, 100, at(0, 98, sitting(-4, 0, .62, GREY, GREY2)))
      + crow(20, 98, .66, -1, 0, True), "", "swing", (46, -168)), wide=22)
    D("sky_column", L(cel("M-34,8 L-28,-120 L-10,-146 L6,-128 L22,-156 L32,-116 L38,8 C18,16 -18,16 -34,8 Z", STONE, STONE2, 6, -8, -5, STONE3, inside=line("M-32,-24 H36 M-30,-60 H34 M-28,-96 H32 M-4,-60 V-24 M10,-96 V-60", STONE2, 4)) + chain(-32, -84, 36, -66, 18, 7) + corpse_on(0, -92) + skull(-34, 14, .7, -14)), wide=46)
    D("cloud_bush", L(cel("M-56,8 C-60,-10 -44,-26 -30,-22 C-24,-42 6,-44 12,-28 C28,-38 52,-24 54,8 C20,16 -20,16 -56,8 Z", "#6e6c62", "#34332e", 5, -5, -6) + "".join(two(f"M{x},{-14} C{x + 2},{-34} {x + d},{-44} {x + d * 1.6:.0f},{-54 + abs(x) * .3:.0f}", "#4a463e", 4) for x, d in ((-34, -10), (-16, -6), (2, 6), (18, 10), (36, 14))) + skull(-6, 2, .9, -8) + ribs(28, 8, .5, 4, 24)), wide=54)
    D("sky_bell", L(two("M-30,6 V-110 M32,6 V-110 M-40,-110 H42", WOOD, 9) + chain(-24, -4, 26, -4, 12, 5)), L(cel("M-20,24 C-18,-2 -14,-14 0,-14 C14,-14 18,-2 20,24 L26,34 H-26 Z", RUST, RUST2, 5, -4, -3, RUST3) + path("M4,-12 L-2,4 L6,14 L2,30", "none", 3) + skull(0, 56, .62) + line("M0,30 V36", INK, 4), "", "swing", (1, -96)), wide=34)
    D("isle", L(island(3, 140, 46), "rock"), L(cel("M-70,-4 C-50,-24 50,-24 72,-4 C50,6 30,-2 14,6 C-4,12 -20,-2 -36,6 C-50,8 -62,4 -70,-4 Z", T0, T1, 5, -4, -4), "cap"), L(two("M-26,-8 V-92 H18 M-26,-66 L0,-92", WOOD, 7) + slab(38, -6, 22, 30, 8) + slab(-52, -4, 18, 24, -8)), L(rope(0, 0, 0, 12) + hanged(0, 16, .44, head="bag"), "", "swing", (14, -90)), L(chain(0, 34, -3, 56, 4, 7)))
    D("isle_low", L(island(8, 80, 34), "rock"), L(cel("M-40,-2 C-26,-16 26,-16 42,-2 C24,5 10,-1 0,5 C-12,7 -28,7 -40,-2 Z", T0, T1, 4.5, -3, -3), "cap"), L(skull(-10, -4, .7, -10) + chain(10, 26, 13, 54, 4, 6)))
    # Vulture Rise: the nest. It is made of those who went up.
    twigs = "".join(two(f"M{r_x},{r_y} L{r_x + dx},{r_y + dy}", c, 6) for r_x, r_y, dx, dy, c in [(-150 + i * 24, -26 + (i % 3) * 14, 60, -14 + (i * 7) % 26, WOOD if i % 2 else WOOD2) for i in range(11)])
    vult = cel("M-40,0 C-60,-50 -44,-110 0,-120 C44,-110 60,-60 40,0 C24,10 -24,10 -40,0 Z", "#3a3640", "#19171f", 7, -8, -8, "#6a6674", inside=line("M-30,-80 L-24,-20 M0,-90 V-10 M28,-80 L24,-20", "#19171f", 5)) + cel(tube([(0, -108), (26, -136), (20, -166)], 22, 16), "#a86a5c", "#5a3230", 5, -3, -2) + cel("M2,-186 C6,-200 34,-200 38,-182 L66,-172 L58,-156 L34,-164 C20,-160 2,-166 2,-186 Z", "#a86a5c", "#5a3230", 5, -3, -3) + path("M36,-182 L68,-172 L60,-152 L52,-164 L36,-168 Z", BONE2, 4.6) + path("M-26,-104 C-16,-126 20,-128 30,-106 C14,-98 -10,-96 -26,-104 Z", "#c8c0b0", 5)
    D("only_10", L(vult), L(oval(0, 0, 4.4, 4.4, "#ff4a30", 2.4), "", "blink", (24, -182)), L(twigs + cel("M-150,-18 C-120,-34 120,-34 152,-18 L120,14 C60,28 -60,28 -120,14 Z", WOOD, WOOD2, 7, -8, -7, inside="".join(line(f"M{-140 + i * 26},{-22 + (i % 2) * 8} l44,{18 - (i * 5) % 20}", WOOD2 if i % 2 else INK, 4) for i in range(11))) + at(-92, -20, sitting(0, 0, .8)) + at(88, -18, sitting(0, 0, .84, GREY, GREY2, flip=-1)) + bone(-30, 6, 20, 14, 8) + skull(56, 18, .86, 14) + skull(-60, 20, .9, -10) + ribs(-128, 22, .5, 4, -64) + bone(110, 14, 140, 26, 6) + tatter(20, -20, 24, 44, 5, SUIT, SUIT2)), wide=150)
    # Gallows Wind: a mast with everybody who said no.
    beam = lambda y, w: cel(f"M{-w},{y} H{w} V{y + 12} H{-w} Z", WOOD, WOOD2, 5, -2, -3, WOOD3)
    D("only_22", L(cel("M-14,10 L-10,-290 H10 L16,10 Z", WOOD, WOOD2, 7, -4, 0, WOOD3) + cel("M-46,12 L-30,-10 H32 L48,12 Z", STONE, STONE2, 6, -5, -4, STONE3) + beam(-282, 92) + beam(-168, 66) + two("M0,-240 L-56,-276 M0,-240 L56,-276 M0,-130 L-40,-162 M0,-130 L40,-162", WOOD, 7) + skull(0, -292, .9, 6) + crow(60, -282, 1.0) + crow(-72, -282, .9, -1) + pool(0, 16, 70, 9)), *[L(rope(0, 0, 0, n) + hanged(0, n + 6, .72, **k), "", "swing", (x, y)) for x, y, n, k in ((-80, -272, 14, dict(sign="NO")), (-40, -272, 26, dict(c=GREY, c2=GREY2, head="bag")), (42, -272, 20, dict(c=GREY, c2=GREY2)), (82, -272, 30, dict(sign="NO")), (-56, -158, 12, dict(head="bag")), (56, -158, 18, dict(c=CLOTH, c2=CLOTH2)))], wide=70)


def corpse_on(x, y):
    """Somebody in chains at a column."""
    return at(x, y, corpse(GREY, GREY2) , 0, .72) + chain(-26, -58, 28, -50, 8, 5)


coast()
sky()
