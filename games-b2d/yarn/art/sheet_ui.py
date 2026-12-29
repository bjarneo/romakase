"""The letters of the logo, the patches of the blanket, and grandmother in her chair."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from pen import *

LETTERS = {
    "Y": "M-36,-62 L0,-6 L36,-62 M0,-6 V58",
    "a": "M22,30 A25,28 0 1 1 22,29 M25,-6 V58",
    "r": "M-16,-4 V58 M-16,22 C-14,0 4,-8 20,-4",
    "n": "M-24,-4 V58 M-24,24 C-22,-10 24,-12 24,22 V58",
    "C": "M36,-34 C18,-66 -42,-62 -42,-2 C-42,60 18,66 38,30",
    "a2": "M22,30 A25,28 0 1 1 22,29 M25,-6 V58",
    "t": "M-2,-50 V32 C-2,54 14,60 28,52 M-24,-10 H24",
}


def letters(out):
    s = Sheet("letters", (-90, -120, 180, 210), .64)
    for n, d in LETTERS.items():
        cat = n in ("C", "a2", "t")
        c, l, k = ("#f58a26", "#ffc06a", "#c95c12") if cat else ("#f0407a", "#ff8fb4", "#b81f58")
        body = ""
        if n == "C":
            for x, sx in ((-30, 1), (18, -1)):
                body += at(x, -56, s.toon("M-22,14 C-24,-10 -18,-34 -12,-40 C0,-34 18,-16 24,6Z", c, path("M-12,8 C-13,-8 -10,-22 -8,-26 C0,-20 8,-8 12,4Z", "#ffb2c2"), 5), 0, sx, 1)
        body += line(d, INK, 45) + line(d, k, 34) + line(d, c, 30, 'transform="translate(-1.5 -2)"') + line(d, l, 7, 'transform="translate(-6 -8)" opacity="0.8"')
        if n == "C":
            body += "".join(line(q, k, 6) for q in ("M-56,-14 L-34,-10", "M-57,2 L-36,4", "M-54,18 L-34,18"))
        if n == "t":
            body += "".join(line(q, k, 6) for q in ("M-14,4 L10,4", "M-14,18 L10,18"))
        s.part("logo_" + n, body, (0, -62))
    s.save(out)


def patches(out):
    s = Sheet("patches", (-90, -90, 180, 180), .6)
    sq = "M-66,-54 C-40,-58 40,-58 66,-54 C70,-30 70,30 66,54 C40,58 -40,58 -66,54 C-70,30 -70,-30 -66,-54Z"
    rows = lambda c, ys, w=9: "".join(path(f"M-80,{y} H80 V{y + w} H-80Z", c) for y in ys)
    zig = lambda y, c: line(f"M-80,{y} " + " ".join(f"L{x},{y + (9 if i % 2 else -9)}" for i, x in enumerate(range(-72, 90, 18))), c, 8)
    kinds = {
        "patch_1": ("#8fc45a", rows("#fff0d2", (-48, 40)) + zig(-28, "#f2a14e") + zig(30, "#f2a14e")),
        "patch_2": ("#2f9a90", rows("#fff6f0", (-48, 40)) + zig(-28, "#e0508a") + zig(30, "#e0508a")),
        "patch_3": ("#3f98d8", rows("#fff3d8", (-48, 40)) + zig(-28, "#8fdcf0") + zig(30, "#8fdcf0")),
        "patch_4": ("#5a4cae", rows("#ffd45c", (-48, 40)) + zig(-28, "#9a8ae6") + zig(30, "#9a8ae6")),
        "patch_0": ("#cfc3d0", rows("#e2d8e2", (-48, 40)) + zig(-28, "#b9acbd") + zig(30, "#b9acbd")),
    }
    for n, (c, inner) in kinds.items():
        s.part(n, s.toon(sq, c, inner + dot(0, 0, 41, 39, "#fff8ea" if n != "patch_0" else "#dccfdc"), 4.6))
    s.part("tick", line("M-12,0 L-3,10 L14,-11", INK, 13) + line("M-12,0 L-3,10 L14,-11", "#8fe05a", 7))
    s.part("padlock", line("M-10,-6 V-16 C-10,-30 10,-30 10,-16 V-6", INK, 12) + line("M-10,-6 V-16 C-10,-30 10,-30 10,-16 V-6", "#cfdcea", 5.4) + s.toon(box(-18, -8, 36, 30, 7), "#ffc936", path("M-18,12 H18 V24 H-18Z", "#e09a1e") + dot(0, 4, 4.4, 4.4, INK) + path("M-2,4 H2 V14 H-2Z", INK), 3.6))
    s.save(out)


def gran(out):
    s = Sheet("gran", (-260, -420, 520, 580), .5)
    # The chair: a high back, a seat, and two arms that are drawn in front of her.
    flower = lambda x, y, c: "".join(dot(x + 9 * math.cos(a * 1.2566), y + 9 * math.sin(a * 1.2566), 7, 7, c) for a in range(5)) + dot(x, y, 5, 5, "#fff3dc")
    back = "M-140,-60 C-160,-200 -150,-330 -96,-366 C-40,-392 40,-392 96,-366 C150,-330 160,-200 140,-60 L140,-6 H-140Z"
    s.part("chair", at(-108, 6, path("M-12,-14 H12 L8,24 H-8Z", "#b06f36", INK, 7)) + at(108, 6, path("M-12,-14 H12 L8,24 H-8Z", "#b06f36", INK, 7))
           + s.toon(back, "#3f8f9c", "".join(flower(x, y, c) for x, y, c in ((-104, -300, "#ffb0c4"), (-40, -350, "#ffd45c"), (40, -352, "#ffb0c4"), (106, -300, "#ffd45c"), (-118, -210, "#ffd45c"), (118, -210, "#ffb0c4"), (-116, -120, "#ffb0c4"), (116, -120, "#ffd45c"))) + path("M-160,-60 H160 V10 H-160Z", "#2f7480"), 6))
    s.part("chair_arm", s.toon("M-38,0 C-42,-60 -46,-96 -30,-116 C-16,-132 16,-132 30,-116 C46,-96 42,-60 38,0Z", "#4ba3b0", dot(0, -92, 20, 18, "#3f8f9c") + dot(0, -92, 8, 7, "#ffd45c") + path("M-60,-30 H60 V10 H-60Z", "#2f7480"), 6))
    # Her: a skirt over the knees, a cardigan with buttons, a head with a bun.
    s.part("gran_body", s.toon("M-112,4 C-116,-60 -96,-104 -66,-122 H66 C96,-104 116,-60 112,4Z", "#7a5fb8", "".join(line(f"M-130,{y} C-60,{y + 14} 60,{y + 14} 130,{y}", c, 9) for y, c in ((-84, "#ffd45c"), (-56, "#a08ae0"), (-28, "#ff9ab4"))), 5.4)
           + s.toon("M-70,-104 C-84,-170 -70,-222 -34,-232 H34 C70,-222 84,-170 70,-104 C40,-92 -40,-92 -70,-104Z", "#e8607e", path("M-14,-240 H14 L20,-90 H-20Z", "#fff3dc") + "".join(dot(0, y, 5, 5, "#e8607e", INK, 2.4) for y in (-190, -160, -130)) + path("M-90,-112 H90 V-90 H-90Z", "#c23e60"), 5.4)
           + s.toon("M-44,-236 C-30,-218 30,-218 44,-236 L48,-214 C24,-198 -24,-198 -48,-214Z", "#ffd45c", "", 4), (0, 0))
    s.part("gran_arm", s.toon("M-20,-8 C-22,20 -14,58 4,74 C18,84 36,78 40,66 C30,50 24,18 22,-8 C14,-24 -14,-24 -20,-8Z", "#f0738e", path("M-4,58 L44,50 L50,90 L-4,90Z", "#c23e60"), 5) + s.toon(oval(42, 78, 17, 15), "#ffd9bc", "", 4.4), (0, 0))
    s.part("gran_hair", s.toon(lumps(0, -68, 32, 25, 9, .2, seed=3), "#e4e0f0", line("M-14,-70 C-6,-84 10,-82 14,-68", "#bdb4d6", 5), 5) + s.toon(lumps(0, 0, 66, 60, 13, .16, seed=5), "#e4e0f0", "", 5), (0, 0))
    s.part("gran_head", s.toon("M-50,-14 C-50,-46 50,-46 50,-14 C54,30 32,54 0,54 C-32,54 -54,30 -50,-14Z", "#ffd9bc", path("M-60,30 H60 V60 H-60Z", "#f8c4a4"), 5) + s.toon("M-54,-14 C-50,-60 50,-60 54,-14 C40,-32 20,-36 4,-26 C-14,-38 -40,-32 -54,-14Z", "#f2eefc", line("M-40,-30 C-26,-44 -8,-44 2,-32 M8,-34 C20,-46 38,-42 46,-28", "#c9c0e0", 4), 4.4), (0, 40))
    s.part("gran_face", dot(-28, 24, 10, 7, "#ff9aa8", more='opacity="0.75"') + dot(28, 24, 10, 7, "#ff9aa8", more='opacity="0.75"')
           + "".join(dot(x, 4, 17, 17, "#ffffff", INK, 4.6, 'fill-opacity="0.35"') for x in (-21, 21)) + line("M-4,2 C-2,-1 2,-1 4,2", INK, 4.4)
           + s.toon(oval(0, 18, 8, 7), "#f8b496", "", 3), (0, 0))
    s.part("gran_eyes", line("M-28,7 C-25,1 -17,1 -14,7 M14,7 C17,1 25,1 28,7", INK, 4.6), (0, 0))
    s.part("gran_look", dot(-20, 6, 5, 6.4, INK) + dot(22, 6, 5, 6.4, INK) + dot(-21.4, 3.6, 1.8, 2, "#fff") + dot(20.6, 3.6, 1.8, 2, "#fff"), (0, 0))
    s.part("gran_smile", line("M-14,34 C-6,43 6,43 14,34", INK, 4.6), (0, 0))
    s.part("gran_laugh", path("M-15,33 C-6,36 6,36 15,33 C13,50 -13,50 -15,33Z", "#a8284a", INK, 4) + path("M-8,45 C-4,41 4,41 8,45 C4,49 -4,49 -8,45Z", "#ff8fa0"), (0, 0))
    s.part("gran_needle", line("M0,0 L0,-96", INK, 11) + line("M0,0 L0,-96", "#f0bd7e", 5.4) + dot(0, 0, 9, 9, INK) + dot(0, 0, 6, 6, "#3ec7bb"), (0, 0))
    s.part("rug", s.toon(oval(0, 0, 230, 34), "#e0508a", dot(0, 0, 196, 27, "#fff0d2") + dot(0, 0, 168, 22, "#3f98d8") + dot(0, 0, 128, 16, "#ffd45c") + dot(0, 0, 86, 10, "#e0508a"), 5))
    s.part("cushion", s.toon("M-88,-6 C-96,-30 -70,-38 0,-38 C70,-38 96,-30 88,-6 C96,20 70,28 0,28 C-70,28 -96,20 -88,-6Z", "#7a5fb8", path("M-110,-8 H110 V2 H-110Z", "#ffd45c") + path("M-110,12 H110 V40 H-110Z", "#5f479a"), 5), (0, -26))
    s.save(out)


if __name__ == "__main__":
    out = Path(sys.argv[1])
    letters(out)
    patches(out)
    gran(out)
