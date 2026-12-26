"""What stands in the lake and on the ice: plants, stones, the village, crystals, and the land far away."""
import math

from kit import *

W = 4.6


def flat(name, box, d, scale=0.7, pivot="0,0"):
    """A white form. The game gives it the colour of its depth."""
    svg(name, box, g(name, path(d, "#fff"), pivot), scale)


def berg():
    d = curve([(-120, 0, 1), (-96, 60), (-70, 88), (-52, 150), (-26, 196), (0, 240, 1), (20, 180), (52, 140), (62, 84), (100, 56), (120, 0, 1)])
    f = path("M-20,-10 L-10,90 L-26,196 L0,240 L-60,240 L-140,60 L-140,-10 Z", "#ffffff") + path("M30,-10 L16,80 L30,160 L0,240 L80,240 L140,0 Z", "#8fd4f5") + path("M-90,10 L-60,70 M-60,8 L-48,60", "none", "#fff", 6)
    body = out(d, "#cdf0ff", W * 2) + inside(d, path(d, "#c8eeff") + f)
    svg("berg1", "-135 -12 270 270", g("berg1", body), 1.0)
    d = curve([(-80, 0, 1), (-60, 40), (-40, 58), (-24, 104), (-6, 130, 1), (10, 90), (34, 64), (50, 30), (72, 0, 1)])
    body = out(d, "#cdf0ff", W * 2) + inside(d, path(d, "#c8eeff") + path("M0,-10 L-6,60 L-6,130 L-100,130 L-100,-10 Z", "#fff") + path("M24,-10 L10,60 L0,130 L80,130 L100,-10 Z", "#8fd4f5"))
    svg("berg2", "-95 -12 185 160", g("berg2", body), 1.0)


def kelp():
    # Upright and straight. The game bends it from the root to the top.
    for name, a, b, c in (("kelp1", "#4fc060", "#2f8f4c", "#a8ec7a"), ("kelp2", "#c9a83a", "#9a7a28", "#f5e07a")):
        leaves = ""
        for i in range(7):
            y = -30 - i * 38
            s = 1 if i % 2 else -1
            k = 1 - i * 0.075
            leaves += out(f"M0,{y} C{s * 18 * k:.0f},{y - 8} {s * 46 * k:.0f},{y - 26 * k:.0f} {s * 58 * k:.0f},{y - 52 * k:.0f} C{s * 30 * k:.0f},{y - 50 * k:.0f} {s * 8 * k:.0f},{y - 34 * k:.0f} 0,{y - 12} Z", a, W * 1.8) + path(f"M{s * 6},{y - 12} C{s * 22 * k:.0f},{y - 18 * k:.0f} {s * 36 * k:.0f},{y - 30 * k:.0f} {s * 46 * k:.0f},{y - 42 * k:.0f}", "none", c, 3.4)
        stem = path("M0,0 C8,-60 -8,-120 4,-180 C8,-220 0,-260 2,-300", "none", INK, 17) + path("M0,0 C8,-60 -8,-120 4,-180 C8,-220 0,-260 2,-300", "none", b, 8)
        svg(name, "-75 -330 150 345", g(name, stem + leaves), 0.95)
    grass = "".join(out(f"M{x - 6},0 C{x - 4},{-h * .5:.0f} {x + b * .4:.0f},{-h * .8:.0f} {x + b},{-h} C{x + b * .6 + 6:.0f},{-h * .6:.0f} {x + 8},{-h * .3:.0f} {x + 7},0 Z", c, W * 1.6) for x, h, b, c in
                    [(-26, 58, -22, "#3aa24c"), (22, 66, 22, "#3aa24c"), (-12, 88, -10, "#5fcf5a"), (10, 80, 8, "#5fcf5a"), (0, 54, 4, "#a8ec7a")])
    svg("grass", "-65 -100 130 110", g("grass", grass), 1.3)
    fern = "".join(out(f"M0,0 C{s * 10},-20 {s * r * .6:.0f},{-h} {s * r},{-h * .9:.0f} C{s * r * .8:.0f},{-h * .4:.0f} {s * 22},-6 0,0 Z", c, W * 1.7) for s, r, h, c in [(-1, 74, 40, "#2f8f6a"), (1, 74, 40, "#2f8f6a"), (-1, 50, 72, "#4fc08a"), (1, 50, 72, "#4fc08a")]) + out("M-8,0 C-14,-40 -6,-70 0,-88 C6,-70 14,-40 8,0 Z", "#8fecb0", W * 1.7)
    svg("fern", "-90 -100 180 110", g("fern", fern), 1.2)
    bud = "".join(out(f"M0,0 C{s * 24},-4 {s * 34},-22 {s * 26},-34 C{s * 12},-28 {s * 2},-16 0,0 Z", "#ffb0d8", W * 1.6) for s in (-1, 1)) + out("M0,0 C-14,-12 -12,-32 0,-42 C12,-32 14,-12 0,0 Z", "#ff7ab8", W * 1.7) + '<circle cy="-10" r="5" fill="#ffe14a"/>'
    svg("flower", "-45 -55 90 65", g("flower", bud), 1.5)


def stones():
    for i, (pts, a, b, c) in enumerate([
        ([(-44, 10), (-34, -20), (0, -32), (34, -22), (46, 8), (20, 18), (-22, 18)], "#c4cfe0", "#8f9cba", "#eef4ff"),
        ([(-60, 10), (-50, -10), (-16, -22), (30, -18), (58, -2), (56, 12), (0, 18)], "#c4cfe0", "#8f9cba", "#eef4ff"),
        ([(-26, 8), (-22, -14), (2, -22), (24, -10), (26, 8), (0, 14)], "#c4cfe0", "#8f9cba", "#eef4ff")]):
        d = curve(pts)
        body = out(d, a, W * 2) + inside(d, path(d, b) + path(d, a, more='transform="translate(-5,-6)"') + path(d, c, more='transform="translate(-16,-22) scale(.8)"'))
        svg(f"stone{i + 1}", "-75 -45 150 75", g(f"stone{i + 1}", body), 1.2)
    coral = path("M0,0 L0,-34 M0,-18 L-22,-44 L-24,-66 M-13,-34 L-34,-42 M0,-34 L14,-60 M6,-46 L30,-52 L34,-70 M0,-34 L-6,-72", "none", INK, 17) + path("M0,0 L0,-34 M0,-18 L-22,-44 L-24,-66 M-13,-34 L-34,-42 M0,-34 L14,-60 M6,-46 L30,-52 L34,-70 M0,-34 L-6,-72", "none", "#ff7a8f", 8) + path("M-2,-4 L-2,-32 M-20,-46 L-22,-62 M12,-56 L10,-52", "none", "#ffc0c8", 2.6)
    svg("coral", "-50 -90 100 100", g("coral", coral), 1.3)
    shell = "M0,14 C-10,12 -34,2 -32,-12 C-26,-30 26,-30 32,-12 C34,2 10,12 0,14 Z"
    svg("shell", "-42 -36 84 60", g("shell", tones(shell, "#ffd8c0", "#f0a890", None, 40, W, path("M0,14 L-22,-20 M0,14 L-8,-26 M0,14 L8,-26 M0,14 L22,-20", "none", "#e08a78", 3), 0.12) + shine([(-22, -10), (-14, -18), (-6, -20)], 3)), 1.3)
    sponge = "".join(out(curve([(x - w, 0), (x - w + 2, -h), (x, -h - 8), (x + w - 2, -h), (x + w, 0)]), c, W * 1.8) + f'<ellipse cx="{x}" cy="{-h - 2}" rx="{w * .55}" ry="5" fill="#4a2360"/>' for x, w, h, c in [(-24, 15, 40, "#c060d8"), (24, 14, 32, "#c060d8"), (0, 17, 64, "#e08af0")])
    svg("sponge", "-50 -85 100 95", g("sponge", sponge), 1.3)


def bones():
    skull = curve([(-54, -10), (-40, -44), (0, -54), (36, -40), (70, -20), (84, 0), (60, 12), (20, 12), (-6, 24), (-36, 18)])
    body = tones(skull, "#efe6cc", "#c9b890", None, 70, W, path("M-60,8 C-20,18 40,12 90,4 L90,40 L-60,40 Z", "#d9caa0"), 0.0) + f'<ellipse cx="4" cy="-20" rx="14" ry="16" fill="{INK}"/><ellipse cx="54" cy="-14" rx="7" ry="5" fill="{INK}"/>' + path("M-30,-30 C-24,-38 -14,-42 -6,-42", "none", "#fff", 5)
    body += out("M24,12 L30,24 L36,12 Z M42,12 L48,24 L54,11 Z M60,11 L66,22 L72,8 Z", "#fff", 6)
    svg("skull", "-70 -70 170 105", g("skull", body), 1.1)
    amm = f'<circle r="36" fill="{INK}"/><circle r="31" fill="#e2c890"/>' + path("M28,0 A26,26 0 1 0 0,26 A20,20 0 1 0 -18,2 A14,14 0 1 0 0,-12 A8,8 0 0 1 4,4", "none", "#a8814a", 5) + "".join(path(f"M{22 * math.cos(a):.0f},{22 * math.sin(a):.0f} L{30 * math.cos(a):.0f},{30 * math.sin(a):.0f}", "none", "#a8814a", 3.4) for a in [i * 0.5 for i in range(13)])
    svg("ammonite", "-42 -42 84 84", g("ammonite", amm), 1.1)
    bone = "M-34,-6 C-48,-22 -60,-6 -50,0 C-60,8 -48,22 -34,8 L34,8 C48,22 60,8 50,0 C60,-6 48,-22 34,-6 Z"
    svg("bone", "-66 -30 132 60", g("bone", out(bone, "#efe6cc", W * 2) + path("M-34,4 L34,4", "none", "#c9b890", 5)), 1.1)
    mole = path("M-60,30 C-60,-34 60,-34 60,30 Z", "#3a2430") + tones(curve([(-26, 30), (-26, -2), (0, -20), (26, -2), (26, 30)]), "#5f4a5a", "#43323f", None, 50, W, "", 0.1) + out("M-10,2 C-6,-6 8,-6 11,2 C10,10 -8,10 -10,2 Z", "#ffa0b0", W * 1.5) + f'<circle cx="-10" cy="-5" r="3" fill="{INK}"/><circle cx="11" cy="-5" r="3" fill="{INK}"/><circle cx="0" cy="-20" r="9" fill="#ffe14a" stroke="{INK}" stroke-width="5"/>' + out("M-34,26 L-24,12 L-16,28 Z M34,26 L24,12 L16,28 Z", "#ffc0c8", W * 1.5)
    svg("mole", "-66 -44 132 84", g("mole", mole), 1.2)


def village():
    def windows(ps):
        return "".join(f'<rect x="{x - 3.5}" y="{y - 3.5}" width="{w + 7}" height="{h + 7}" rx="3" fill="{INK}"/><rect x="{x}" y="{y}" width="{w}" height="{h}" fill="#ffd97a"/><path d="M{x + w / 2},{y} V{y + h} M{x},{y + h / 2} H{x + w}" stroke="{INK}" stroke-width="3"/>' for x, y, w, h in ps)

    def lit(name, box, ps, scale):
        svg(name, box, g(name, "".join(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="#ffe9a8"/>' for x, y, w, h in ps)), scale)

    def house(name, w, h, wall, wall2, roof, roof2, win, door, lean=0, chimney=None):
        roof_d = f"M{-w / 2 - 16},{-h + 4} L{-w * .08 + lean},{-h - w * .52:.0f} L{w / 2 + 16},{-h + 4} Z"
        d = f"M{-w / 2},{-h} L{w / 2},{-h} L{w / 2 + 3},0 L{-w / 2 - 3},0 Z"
        planks = "".join(path(f"M{-w / 2 - 5},{y} L{w / 2 + 5},{y}", "none", wall2, 3) for y in range(-h + 16, 0, 17)) + path(f"M{w * .22:.0f},{-h - 4} L{w},{-h - 4} L{w},4 L{w * .3:.0f},4 Z", wall2, more='opacity=".55"')
        tiles = scales(-w / 2 - 20, w / 2 + 20, -h - w * .52, -h, 17, roof2, 0.9, 3) + path(f"M{-w * .08 + lean},{-h - w * .52:.0f} L{w / 2 + 20},{-h + 6} L{w * .1:.0f},{-h + 6} Z", roof2, more='opacity=".45"')
        body = ""
        if chimney:
            body += out(f"M{chimney},{-h - w * .5:.0f} L{chimney + 20},{-h - w * .5:.0f} L{chimney + 20},{-h} L{chimney},{-h} Z", "#a8606a", W * 2)
        body += out(d, wall, W * 2) + inside(d, planks) + out(roof_d, roof, W * 2) + inside(roof_d, tiles) + windows(win)
        x = door
        body += out(f"M{x},0 L{x},-34 C{x},-46 {x + 24},-46 {x + 24},-34 L{x + 24},0 Z", "#5a4070", W * 1.8) + f'<circle cx="{x + 18}" cy="-18" r="3" fill="#ffc83b"/>'
        # Moss hangs from the roof.
        body += path(f"M{-w / 2 - 12},{-h + 2} C{-w / 2},{-h + 24} {-w / 2 + 6},{-h + 4} {-w / 2 + 14},{-h + 14} C{-w / 2 + 20},{-h + 30} {-w / 2 + 28},{-h + 6} {-w / 2 + 36},{-h + 2} Z", "#5fbf8a", INK, 3)
        box = f"{-w / 2 - 30:.0f} {-h - w * .62:.0f} {w + 60:.0f} {h + w * .62 + 12:.0f}"
        svg(name, box, g(name, body), 1.0)
        lit(f"{name}_on", box, win, 1.0)

    house("house1", 130, 92, "#8f7ac0", "#6b589c", "#4f8fa8", "#33687f", [(-46, -72, 26, 26), (22, -72, 26, 26)], -12, chimney=26)
    house("house2", 104, 118, "#c98a9a", "#9c6478", "#6a5a9c", "#4a3f78", [(-36, -100, 24, 28), (12, -100, 24, 28), (-36, -52, 24, 26)], 12, lean=6)
    house("house3", 160, 78, "#6f9fae", "#4f7a8c", "#b0607a", "#84405c", [(-62, -60, 30, 24), (32, -60, 30, 24)], -12, chimney=-50)
    # The church. Its bell hangs in the open tower.
    wall, wall2 = "#a8a0d0", "#7f76ac"
    nave = "M-10,-130 L170,-130 L174,0 L-10,0 Z"
    tower = "M-96,-250 L-6,-250 L-2,0 L-100,0 Z"
    body = out("M-20,-126 L20,-200 L150,-200 L190,-126 Z", "#4f6fa8", W * 2) + inside("M-20,-126 L20,-200 L150,-200 L190,-126 Z", scales(-30, 200, -205, -120, 18, "#38517f", 0.9, 3))
    body += out(nave, wall, W * 2) + inside(nave, path("M90,-140 L190,-140 L190,10 L120,10 Z", wall2) + "".join(path(f"M{x},{y} l24,0", "none", wall2, 3.4) for x, y in [(10, -110), (50, -20), (140, -100), (20, -56), (100, -14), (0, -20), (60, -112)]))
    win = [(18, -98, 28, 60), (68, -98, 28, 60), (118, -98, 28, 60)]
    glass = ["#ffb05a", "#ff7a9a", "#7ad8ff"]
    for (x, y, w, h), c in zip(win, glass):
        p = f"M{x},{y + h} L{x},{y + 14} C{x},{y - 6} {x + w},{y - 6} {x + w},{y + 14} L{x + w},{y + h} Z"
        body += out(p, c, W * 1.8) + path(f"M{x + w / 2},{y} V{y + h} M{x},{y + 26} H{x + w}", "none", INK, 3)
    body += out(tower, wall, W * 2) + inside(tower, path("M-34,-260 L10,-260 L10,10 L-24,10 Z", wall2) + "".join(path(f"M{x},{y} l22,0", "none", wall2, 3.4) for x, y in [(-90, -160), (-60, -140), (-86, -100), (-50, -110), (-90, -40), (-58, -70), (-50, -20)]))
    body += out("M-78,-176 L-78,-214 C-78,-240 -24,-240 -24,-214 L-24,-176 Z", "#2a2148", W * 1.8)
    body += out("M-112,-246 L-51,-370 L10,-246 Z", "#4f6fa8", W * 2) + inside("M-112,-246 L-51,-370 L10,-246 Z", scales(-120, 20, -372, -240, 18, "#38517f", 0.9, 3) + path("M-51,-370 L20,-240 L-30,-240 Z", "#38517f", more='opacity=".5"'))
    body += path("M-51,-370 L-51,-404 M-64,-390 L-38,-390", "none", INK, 13) + path("M-51,-370 L-51,-404 M-64,-390 L-38,-390", "none", "#ffc83b", 5.5)
    body += out("M-72,0 L-72,-46 C-72,-66 -30,-66 -30,-46 L-30,0 Z", "#6a4070", W * 1.8) + path("M-51,-60 L-51,0", "none", INK, 3) + f'<circle cx="-51" cy="-110" r="15" fill="#fff4d8" stroke="{INK}" stroke-width="5"/>' + path("M-51,-110 L-51,-119 M-51,-110 L-45,-106", "none", INK, 3)
    body += path("M-108,-248 C-96,-222 -90,-246 -80,-236 C-74,-216 -66,-240 -56,-248 Z", "#5fbf8a", INK, 3) + path("M110,-128 C120,-104 130,-122 138,-112 C146,-100 152,-118 164,-128 Z", "#5fbf8a", INK, 3)
    box = "-130 -420 330 432"
    svg("church", box, g("church", body), 0.95)
    svg("church_on", box, g("church_on", "".join(path(f"M{x},{y + h} L{x},{y + 14} C{x},{y - 6} {x + w},{y - 6} {x + w},{y + 14} L{x + w},{y + h} Z", c) for (x, y, w, h), c in zip(win, glass)) + '<circle cx="-51" cy="-110" r="12" fill="#fff4d8"/>'), 0.95)
    post = path("M0,0 L0,-96 C0,-112 24,-112 24,-98", "none", INK, 13) + path("M0,0 L0,-96 C0,-112 24,-112 24,-98", "none", "#6f7fae", 5) + out("M12,-96 L36,-96 L32,-70 L16,-70 Z", "#ffe9a8", W * 1.8) + out("M8,-96 L40,-96 L30,-106 L18,-106 Z", "#6f7fae", W * 1.8) + out("M-12,0 L-8,-12 L8,-12 L12,0 Z", "#6f7fae", W * 1.8)
    svg("post", "-22 -122 70 130", g("post", post), 1.2)
    fence = "".join(out(f"M{x},0 L{x},-34 L{x + 7},-42 L{x + 14},-34 L{x + 14},0 Z", "#b59ad0", W * 1.6) for x in (-52, -26, 0, 26)) + out("M-58,-28 L46,-24 L46,-17 L-58,-21 Z", "#8f76b0", W * 1.6)
    svg("fence", "-66 -52 122 60", g("fence", fence), 1.1)
    hull = "M-110,-30 C-60,-22 40,-20 96,-46 C90,-10 60,6 0,6 C-50,6 -90,0 -110,-30 Z"
    boat = path("M-10,-24 L4,-130", "none", INK, 16) + path("M-10,-24 L4,-130", "none", "#a87a5a", 7) + out("M2,-120 C40,-110 50,-80 40,-52 L-4,-44 Z", "#d8cfe8", W * 1.8) + path("M10,-104 L30,-90 M4,-80 L22,-66", "none", "#9a8fb8", 4) + tones(hull, "#a8705a", "#7a4a40", None, 50, W, path("M-110,-14 C-40,-4 40,-6 96,-26 M-100,-2 C-40,8 40,6 90,-12", "none", "#6a3f38", 4) + path("M20,-10 C30,-20 48,-16 46,-4 C40,8 22,6 20,-10 Z", "#2a2148"), 0.12)
    svg("boat", "-125 -145 235 160", g("boat", boat), 1.0)


def crystals():
    def shard(x, y, a, h, w, c):
        # A crystal from its foot, turned by an angle.
        lite, mid, dark = c
        r = f'<g transform="translate({x},{y}) rotate({a})">'
        r += out(f"M{-w},0 L{-w},{-h * .78:.0f} L0,{-h} L{w},{-h * .78:.0f} L{w},0 Z", mid, W * 2) + path(f"M{-w},0 L{-w},{-h * .78:.0f} L0,{-h} L{-w * .2:.0f},{-h * .7:.0f} L{-w * .2:.0f},0 Z", lite) + path(f"M{w * .45:.0f},0 L{w * .45:.0f},{-h * .72:.0f} L0,{-h} L{w},{-h * .78:.0f} L{w},0 Z", dark)
        return r + path(f"M{-w * .6:.0f},{-h * .2:.0f} L{-w * .6:.0f},{-h * .6:.0f}", "none", "#fff", 3.4, 'opacity=".9"') + "</g>"
    sets = {"pink": ("#ffc0f0", "#f070d8", "#b03fb0"), "blue": ("#c0f4ff", "#5ac8f5", "#3a7fd0"), "violet": ("#dcc8ff", "#a57af5", "#6a45c0")}
    for name, c in sets.items():
        svg(f"crystal_{name}", "-95 -170 190 185", g(f"crystal_{name}", shard(-26, 4, -34, 84, 13, c) + shard(30, 4, 36, 92, 14, c) + shard(-10, 4, -12, 128, 18, c) + shard(16, 4, 12, 108, 15, c) + shard(0, 6, 2, 60, 12, c)), 1.1)
        svg(f"shard_{name}", "-40 -90 80 105", g(f"shard_{name}", shard(-8, 4, -18, 56, 10, c) + shard(8, 4, 16, 70, 11, c)), 1.3)
    m = out("M-7,0 C-10,-20 -6,-30 -5,-40 L6,-40 C8,-28 8,-16 8,0 Z", "#e8d8ff", W * 1.7) + out("M-34,-36 C-30,-66 30,-66 34,-36 C20,-28 -20,-28 -34,-36 Z", "#4fe0d0", W * 1.9) + dots([(-14, -48, 5), (8, -52, 6), (20, -42, 4)], 4, "#d0fff4")
    svg("shroom", "-45 -72 90 80", g("shroom", m), 1.3)


def deep():
    vent = out("M-54,0 C-40,-50 -30,-90 -24,-130 L22,-134 C28,-90 44,-50 58,0 Z", "#5a4a6f", W * 2) + inside("M-54,0 C-40,-50 -30,-90 -24,-130 L22,-134 C28,-90 44,-50 58,0 Z", path("M10,-140 C12,-90 24,-40 20,10 L70,10 L40,-140 Z", "#3f3352") + path("M-40,-24 C-20,-18 0,-30 20,-22 M-30,-66 C-14,-60 0,-70 16,-64", "none", "#3f3352", 5) + dots([(-20, -44, 7), (-6, -92, 6), (-26, -14, 5)], 6, "#7a689a")) + f'<ellipse cx="-1" cy="-132" rx="23" ry="8" fill="#ff8a3a" stroke="{INK}" stroke-width="7"/><ellipse cx="-1" cy="-131" rx="13" ry="3.6" fill="#ffe08a"/>'
    svg("vent", "-68 -150 138 160", g("vent", vent), 1.1)
    tubes = ""
    for x, h, b in [(-30, 70, -10), (-12, 100, -4), (10, 86, 6), (30, 60, 12)]:
        tubes += path(f"M{x * .5},0 C{x * .6},{-h * .5:.0f} {x},{-h * .6:.0f} {x + b * .3:.0f},{-h}", "none", INK, 17) + path(f"M{x * .5},0 C{x * .6},{-h * .5:.0f} {x},{-h * .6:.0f} {x + b * .3:.0f},{-h}", "none", "#d8d0f0", 8.5)
        tubes += out(f"M{x - 9 + b * .3:.0f},{-h + 2} C{x - 16},{-h - 18} {x - 4},{-h - 30} {x + b * .3:.0f},{-h - 26} C{x + 14},{-h - 28} {x + 16},{-h - 12} {x + 9 + b * .3:.0f},{-h + 2} Z", "#ff4d6d", W * 1.7)
    svg("tubes", "-65 -140 130 148", g("tubes", tubes), 1.2)
    ribs = ""
    for i, (x, h) in enumerate([(-170, 120), (-110, 170), (-44, 196), (24, 196), (90, 168), (150, 116)]):
        ribs += path(f"M{x},0 C{x - 30},{-h * .6:.0f} {x + 6},{-h} {x + 60},{-h - 6}", "none", INK, 27) + path(f"M{x},0 C{x - 30},{-h * .6:.0f} {x + 6},{-h} {x + 60},{-h - 6}", "none", "#d8d0e8", 16) + path(f"M{x - 5},-10 C{x - 34},{-h * .6:.0f} {x},{-h + 2} {x + 40},{-h - 6}", "none", "#fff", 4)
    svg("ribs", "-225 -225 460 235", g("ribs", ribs), 0.7)
    for name, a, b in (("anemone1", "#5affd8", "#1f9f98"), ("anemone2", "#ff7af0", "#a03fc0")):
        s = "".join(path(f"M{x},-14 C{x * 1.2:.0f},-40 {x * 1.9:.0f},-44 {x * 2 + (3 if x > 0 else -3):.0f},{-60 + abs(x) * .9:.0f}", "none", INK, 14) for x in (-24, -14, -5, 5, 14, 24))
        s += "".join(path(f"M{x},-14 C{x * 1.2:.0f},-40 {x * 1.9:.0f},-44 {x * 2 + (3 if x > 0 else -3):.0f},{-60 + abs(x) * .9:.0f}", "none", a, 6.5) for x in (-24, -14, -5, 5, 14, 24))
        svg(name, "-65 -75 130 82", g(name, s + out("M-30,0 C-32,-14 -28,-22 0,-22 C28,-22 32,-14 30,0 Z", b, W * 1.8)), 1.2)


def far():
    """The land in the back, in one tone."""
    flat("far_berg", "-300 -20 600 400", "M-290,-20 L-240,120 L-190,140 L-150,300 L-110,180 L-60,140 L-20,370 L40,200 L90,150 L130,250 L190,120 L240,90 L290,-20 Z", 0.4)
    k = "".join(f"M{x},400 C{x + b},250 {x - b},120 {x + b * .5:.0f},{-t} C{x + b + 14},120 {x + 24 - b},250 {x + 26},400 Z " + "".join(f"M{x + 12},{y} C{x + s * 30},{y - 20} {x + s * 60},{y - 40} {x + s * 74},{y - 76} C{x + s * 30},{y - 66} {x + 6 * s},{y - 30} {x + 8},{y + 10} Z " for y, s in zip(range(360, -t + 60, -54), [1, -1] * 12)) for x, b, t in [(-240, 24, 300), (-90, -20, 380), (70, 26, 250), (220, -22, 350)])
    flat("far_kelp", "-340 -400 680 800", k, 0.4)
    town = "M-420,200 L-420,60 L-360,10 L-300,60 L-300,90 L-270,90 L-270,30 L-220,-20 L-170,30 L-170,80 L-140,80 L-140,-90 L-100,-190 L-60,-90 L-60,20 L60,20 L90,60 L90,90 L130,90 L130,30 L190,-24 L250,30 L250,100 L290,100 L290,64 L350,20 L410,64 L410,200 Z"
    flat("far_town", "-430 -200 860 400", town, 0.4)
    c = "".join(f"M{x},{y0} L{x - w},{y0 - s * h * .8:.0f} L{x + lean},{y0 - s * h} L{x + w},{y0 - s * h * .74:.0f} L{x + w + 10},{y0} Z " for x, y0, s, h, w, lean in [(-300, 300, 1, 300, 34, -30), (-220, 300, 1, 440, 44, -20), (-120, 300, 1, 220, 30, 20), (40, 300, 1, 360, 40, 10), (130, 300, 1, 260, 34, 40), (270, 300, 1, 420, 44, 20), (-260, -300, -1, 200, 40, 10), (-60, -300, -1, 300, 44, -10), (90, -300, -1, 180, 34, 0), (220, -300, -1, 260, 40, 20)])
    flat("far_crystal", "-360 -310 720 620", c, 0.4)
    r = "M-400,300 L-380,180 L-330,160 L-300,60 L-260,40 L-240,160 L-190,190 L-160,300 Z M-60,300 C-110,120 -40,-60 60,-120 C0,-40 -40,100 -10,300 Z M60,300 C20,140 80,-20 170,-70 C120,20 90,140 110,300 Z M180,300 C150,180 200,60 270,20 C240,100 210,200 230,300 Z M290,300 L310,200 L340,180 L350,120 L390,120 L400,300 Z"
    flat("far_deep", "-410 -130 820 440", r, 0.4)


def above():
    """The land over the ice."""
    m = "M-500,0 L-420,-90 L-380,-70 L-300,-190 L-250,-140 L-210,-170 L-110,-60 L-60,-100 L40,-250 L90,-190 L130,-210 L230,-80 L280,-120 L360,-60 L420,-90 L500,0 Z"
    snow = "M-300,-190 L-250,-140 L-210,-170 L-180,-137 L-206,-124 L-222,-140 L-250,-112 L-276,-134 L-300,-116 L-344,-126 Z M40,-250 L90,-190 L130,-210 L170,-160 L136,-150 L112,-168 L84,-136 L56,-164 L30,-140 L-10,-172 Z M-420,-90 L-380,-70 L-368,-88 L-352,-112 L-402,-110 Z M280,-120 L310,-98 L280,-92 L262,-106 Z"
    svg("mountains", "-510 -260 1020 270", g("mountains", path(m, "#fff")) + g("mountain_snow", path(snow, "#fff")), 0.7)
    for i, (h, w) in enumerate([(190, 60), (150, 52), (120, 44)]):
        t = out("M-8,0 L-7,-22 L7,-22 L8,0 Z", "#6f4a3a", W * 1.8)
        n = 4
        for j in range(n):
            y = -18 - j * (h - 40) / n
            k = 1 - j * 0.21
            t2 = f"M{-w * k:.0f},{y:.0f} C{-w * k * .5:.0f},{y + 8:.0f} {w * k * .5:.0f},{y + 8:.0f} {w * k:.0f},{y:.0f} L0,{y - h * .42:.0f} Z"
            t += out(t2, "#2f7f7a", W * 1.8) + inside(t2, path(f"M{w * .1:.0f},{y - h * .5:.0f} L{w * k + 6:.0f},{y + 14:.0f} L{w * .16:.0f},{y + 14:.0f} Z", "#1f5f66") + path(f"M{-w * k - 4:.0f},{y + 2:.0f} L0,{y - h * .44:.0f} L{w * k + 4:.0f},{y + 2:.0f} L{w * k * .55:.0f},{y - h * .1:.0f} L{w * k * .2:.0f},{y - h * .06:.0f} L{-w * k * .1:.0f},{y - h * .14:.0f} L{-w * k * .5:.0f},{y - h * .05:.0f} Z", "#fff"))
        svg(f"pine{i + 1}", f"{-w - 12} {-h - 30} {2 * w + 24} {h + 40}", g(f"pine{i + 1}", t), 1.0)
    # The hut on the ice.
    wall = "M-120,0 L-116,-128 L116,-128 L120,0 Z"
    roof = "M-150,-116 L-8,-214 L150,-116 L134,-100 L-4,-190 L-136,-100 Z"
    gable = "M-116,-126 L-4,-200 L116,-126 Z"
    body = out("M56,-150 L56,-216 L84,-216 L84,-132 Z", "#8a5a6a", W * 2) + out("M50,-216 L90,-216 L90,-226 L50,-226 Z", "#fff", W * 1.8)
    body += out(wall, "#d9574a", W * 2) + inside(wall, "".join(path(f"M{x},-140 L{x},10", "none", "#b03f3f", 4) for x in range(-104, 120, 20)) + path("M70,-140 L130,-140 L130,10 L84,10 Z", "#b03f3f", more='opacity=".5"')) + out(gable, "#d9574a", W * 2) + inside(gable, "".join(path(f"M{x},-210 L{x},-120", "none", "#b03f3f", 4) for x in range(-104, 120, 20)))
    snow = "M-160,-104 C-164,-124 -20,-226 -6,-226 C10,-226 164,-124 160,-104 C150,-92 134,-98 126,-108 C116,-104 104,-112 98,-124 C84,-122 74,-136 66,-146 C50,-146 20,-176 -4,-190 C-20,-178 -40,-164 -52,-152 C-62,-150 -72,-140 -78,-130 C-92,-128 -100,-116 -108,-106 C-124,-94 -150,-90 -160,-104 Z"
    body += out(snow, "#fff", W * 2) + inside(snow, path("M-10,-196 C40,-170 90,-130 130,-96 L180,-100 L160,-80 L60,-120 Z", "#c4e0f8"))
    body += out("M-86,0 L-86,-88 C-86,-98 -34,-98 -34,-88 L-34,0 Z", "#4f7fae", W * 2) + path("M-72,-80 L-72,-6 M-60,-84 L-60,-6 M-48,-80 L-48,-6", "none", "#38608c", 3.4) + f'<circle cx="-44" cy="-42" r="4" fill="#ffc83b"/>' + path("M-66,-68 a8,8 0 1 0 .1,0", "none", "#ffd23b", 4)
    body += out("M2,-92 L72,-92 L72,-40 L2,-40 Z", "#fff", W * 2) + path("M9,-85 L65,-85 L65,-47 L9,-47 Z", "#ffd97a", INK, 4) + path("M37,-85 V-47 M9,-66 H65", "none", INK, 4) + path("M10,-84 L24,-84 L14,-60 L10,-60 Z M64,-84 L50,-84 L60,-60 L64,-60 Z", "#ff7a7a") + out("M-4,-40 C10,-52 60,-54 78,-40 L76,-30 L-2,-30 Z", "#fff", W * 1.8)
    body += out("M-130,0 C-110,-16 -90,-10 -86,-2 L-30,0 C0,-14 100,-16 134,0 L134,8 L-130,8 Z", "#fff", W * 1.6)
    # A sign with a fish.
    body += path("M-104,-108 L-104,-96", "none", INK, 4) + out("M-128,-98 L-92,-98 L-92,-72 L-128,-72 Z", "#e2b878", W * 1.7) + path("M-122,-85 C-116,-92 -106,-92 -102,-85 C-106,-78 -116,-78 -122,-85 M-102,-85 L-97,-90 L-97,-80 Z", "#5a3a2a")
    svg("hut", "-175 -240 350 260", g("hut", body), 1.15)
    svg("hut_on", "-175 -240 350 260", g("hut_on", path("M9,-85 L65,-85 L65,-47 L9,-47 Z", "#ffe9a8")), 1.15)
    bulbs = "".join(f'<circle cx="{x}" cy="{y}" r="6" fill="{c}" stroke="{INK}" stroke-width="3.4"/>' for x, y, c in [(-128, -92, "#ffe14a"), (-90, -104, "#ff7ab8"), (-60, -126, "#7af0ff"), (60, -122, "#ffe14a"), (92, -100, "#8fe85a"), (126, -92, "#ff7ab8")])
    svg("bulbs", "-175 -240 350 260", g("bulbs", bulbs), 1.15)
    stool = out("M-24,0 L-18,-30 L-10,-30 L-14,0 Z M24,0 L18,-30 L10,-30 L14,0 Z", "#a8704a", W * 1.8) + out("M-32,-40 L32,-40 L32,-30 L-32,-30 Z", "#d9a066", W * 1.8)
    svg("stool", "-42 -52 84 60", g("stool", stool), 1.5)
    bucket = out("M-30,-46 L30,-46 L23,0 L-23,0 Z", "#7fb0d8", W * 2) + inside("M-30,-46 L30,-46 L23,0 L-23,0 Z", path("M8,-50 L40,-50 L30,4 L4,4 Z", "#5a86b8") + path("M-40,-32 L40,-32 M-40,-10 L40,-10", "none", "#4f749f", 4)) + f'<ellipse cy="-46" rx="30" ry="8" fill="#3a5a80" stroke="{INK}" stroke-width="6"/>'
    svg("bucket", "-42 -66 84 76", g("bucket", bucket), 1.4)
    sign = out("M-5,0 L-5,-60 L5,-60 L5,0 Z", "#a8704a", W * 1.8) + out("M-46,-96 L46,-100 L44,-58 L-44,-56 Z", "#e2b878", W * 2)
    svg("sign", "-58 -112 116 120", g("sign", sign), 1.2)


def all_():
    for f in (berg, kelp, stones, bones, village, crystals, deep, far, above):
        f()
