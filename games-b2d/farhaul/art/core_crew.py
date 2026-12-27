"""The four haulers and the robot Button, in parts. They look to the right, and the point between the feet is 0, 0.
The haulers are adults with a small head, broad shoulders and heavy armour. A figure is about 215 units high."""
from kit import INK, Page, at, box, cel, line, oval, path, ring

RIM = "#d9c3a0"
STEEL, STEEL2, RUST, RUST2, BLOOD = "#7d8794", "#434b5a", "#8a4c2c", "#54291c", "#8e1420"
# suit, shade, armour, its shade, mark
SUITS = {
    "juno": ("#d0642c", "#7c3420", "#a8a498", "#625c58", "#ffb03c"),
    "moss": ("#5f8444", "#33492e", "#a8965c", "#5e5030", "#d8e060"),
    "pip": ("#4a70a8", "#283c64", "#a0aab8", "#565f72", "#f0f4fc"),
    "bolt": ("#b02c40", "#5e1626", "#7c7884", "#423e4a", "#f4ecd8"),
}


def eye(x, y, w, h, white="#e6dcb8", iris="#5a3a20", tilt=0):
    """A narrow, tired eye."""
    return at(x, y, path(f"M{-w},0 C{-w * .4},{-h} {w * .5},{-h} {w},0 C{w * .4},{h * .8} {-w * .5},{h * .8} {-w},0 Z", white, 2.6)
              + oval(w * .22, -.4, h * .72, h * .78, iris) + oval(w * .26, -.4, h * .36, h * .42, INK), tilt)


FACE = "M-24,-6 C-31,-28 -31,-58 -15,-69 C2,-78 24,-73 30,-57 C33,-49 31,-43 33,-37 L40,-25 L34,-20 C35,-9 29,1 16,3 L-6,3 C-16,2 -22,-1 -24,-6 Z"


def head_juno():
    """Vance: about fifty, grey undercut, one white eye, a cigar."""
    skin = "#8a5636", "#4f2a1e", 5, -5, -4, "#d99a68"
    hair = cel("M-28,-36 C-36,-62 -22,-82 4,-83 C26,-84 40,-72 38,-58 C28,-66 10,-66 -4,-60 C-10,-54 -12,-44 -14,-38 Z", "#8f8a88", "#3b3638", 5, -5, -4, "#d8d2cc")
    f = (path("M-24,-40 C-26,-24 -24,-12 -18,-4 C-14,-14 -14,-30 -13,-40 Z", "#3a2824", 0, more='opacity=".7"') + line("M1,-48 L17,-44 M24,-44 L34,-48", INK, 5.5)
         + eye(9, -37, 8, 5) + eye(27, -37, 6, 4.6, "#f2f2ee", "#cfd4d6") + line("M3,-30 C7,-28 13,-28 16,-30 M22,-30 C26,-28 30,-28 32,-31", "#4f2a1e", 3)
         + line("M20,-60 L25,-44 M27,-30 L25,-15", "#e0a08a", 3.6) + line("M21,-55 L26,-56 M24,-48 L29,-49 M24,-24 L30,-23", "#e0a08a", 2.4)
         + line("M8,-13 C16,-17 24,-16 31,-13", INK, 4) + line("M2,-22 C0,-16 2,-10 5,-7 M-3,-52 L7,-55 M0,-57 L10,-60", "#4f2a1e", 2.8)
         + line("M26,-13 L46,-9", INK, 9) + line("M27,-13 L43,-9.6", "#6b4022", 5) + line("M44,-9.4 L46,-9", "#ff7a2a", 5.5))
    ear = cel("M-16,-42 C-24,-46 -27,-34 -21,-26 C-17,-23 -14,-28 -14,-32 Z", *skin) + oval(-19, -25, 2.4, 2.4, "#d9a03f", 1.6)
    back = cel("M-27,-6 C-34,-40 -28,-82 2,-83 C34,-84 38,-40 28,-4 C14,4 -14,4 -27,-6 Z", "#6b6664", "#2f2a2c", 5, -5, -4, "#b8b2ac") + path("M-26,-28 C-10,-22 12,-22 29,-28 L27,-4 C12,4 -12,4 -26,-6 Z", "#6b4028", 4)
    return cel(FACE, *skin) + f + hair + ear, back


def head_moss():
    """Moss: an old toad with a patch, warts and bad teeth."""
    c = "#66803f", "#33451f", 5, -5, -4, "#a8b868"
    skull = "M-30,-10 C-38,-30 -34,-52 -18,-62 C-6,-72 26,-74 36,-58 C44,-46 46,-30 42,-18 C36,0 18,5 0,4 C-16,4 -26,0 -30,-10 Z"
    brow = cel("M-12,-54 C-10,-70 12,-76 22,-64 C30,-74 44,-66 42,-52 C32,-56 0,-54 -12,-54 Z", *c)
    teeth = "".join(path(f"M{x},{y} l4,{h} l4,{-h + 1} Z", "#d0c290", 1.8) for x, y, h in ((-12, -21, 8), (-2, -18, 10), (9, -17, 7), (19, -17, 11), (30, -20, 8)))
    f = (path("M-24,-26 C-8,-14 28,-13 43,-28 C41,-18 30,-6 8,-6 C-8,-6 -18,-14 -24,-26 Z", "#2a0f14", 4) + teeth + brow
         + path("M20,-52 C28,-58 40,-54 40,-46 C36,-40 26,-40 22,-44 Z", "#d8b030", 3) + path("M31,-54 C34,-50 34,-44 31,-41 C29,-45 29,-50 31,-54 Z", INK)
         + path("M-10,-56 C0,-60 12,-58 15,-50 C14,-40 2,-36 -5,-41 C-9,-46 -10,-51 -10,-56 Z", "#231a1c", 3) + line("M-30,-44 L-8,-54 M14,-54 L38,-66", "#231a1c", 4.4)
         + "".join(oval(x, y, r, r * .85, "#8a9a50", 1.8) for x, y, r in ((-20, -34, 4), (-24, -22, 3), (6, -32, 3), (-14, -10, 3.4), (22, -34, 2.6), (30, -8, 3)))
         + line("M10,-66 L4,-56 M-22,-14 L-12,-4", "#c0784a", 3) + oval(33, -33, 1.8, 2.4, INK) + oval(40, -34, 1.6, 2.2, INK))
    back = cel(skull, *c) + "".join(oval(x, y, r, r * .8, "#8a9a50", 2) for x, y, r in ((-12, -44, 6), (12, -52, 5), (20, -26, 7), (-8, -16, 4), (4, -30, 4)))
    return cel(skull, *c) + f, back


def head_pip():
    """Riggs: a bald man with a red beard, a broken nose and a steel jaw."""
    skin = "#b8835e", "#6e4030", 5, -5, -4, "#e8c098"
    beard = "M-22,-30 C-16,-24 -10,-20 -2,-22 C8,-26 24,-24 36,-20 C40,-6 34,16 16,20 C2,22 -18,10 -23,-8 Z"
    f = (line("M0,-47 L17,-43 M23,-43 L34,-47", "#5a2a18", 6.5) + eye(9, -36, 7.5, 4.6, "#e0d4b4", "#4a6a80") + eye(27, -36, 6, 4.4, "#e0d4b4", "#4a6a80")
         + line("M2,-30 C7,-27 13,-28 16,-30", "#6e4030", 3) + line("M30,-40 L27,-32 L38,-25 L31,-21", INK, 3.4) + line("M29,-34 L36,-33", "#e0a08a", 3)
         + cel(beard, "#8a3c1e", "#451a12", 5, -4, -4, "#c86a34") + line("M-14,-10 C-8,2 -4,8 2,14 M-2,-12 C2,0 6,8 10,14 M12,2 C14,8 16,12 17,16", "#451a12", 3)
         + path("M14,-15 C22,-18 32,-17 38,-13 L36,4 C28,8 18,7 14,2 Z", STEEL, 4) + "".join(oval(x, y, 1.7, 1.7, INK) for x, y in ((18, -11), (18, 1), (33, -9), (31, 3))) + line("M19,-6 H33", INK, 3)
         + line("M-6,-70 L4,-58 M-3,-72 L-6,-62 M4,-68 L0,-58", "#e0a890", 2.6) + line("M-2,-54 H14 M2,-60 H16", "#6e4030", 2.6))
    ear = cel("M-16,-44 C-25,-48 -28,-35 -21,-27 C-17,-24 -14,-29 -14,-33 Z", *skin)
    back = cel("M-26,-6 C-34,-36 -28,-76 2,-77 C32,-78 36,-38 27,-4 C14,4 -14,4 -26,-6 Z", *skin) + line("M-16,-12 H18 M-14,-5 H16", "#6e4030", 4) + line("M-8,-62 L6,-44 M-6,-50 L2,-60", "#e0a890", 3)
    return cel(FACE, *skin) + f + ear, back


def head_bolt():
    """Harrow: a gaunt lynx with a torn ear and old scars."""
    fur = "#8f6a5c", "#4a3034", 5, -5, -4, "#caa088"
    ears = (cel("M-24,-46 L-28,-80 L-20,-76 L-17,-83 C-9,-79 -4,-74 0,-66 Z", *fur) + path("M-19,-56 L-22,-73 C-15,-70 -11,-68 -8,-64 Z", "#3a1c22")
            + cel("M12,-68 C16,-76 22,-80 30,-83 L29,-75 L36,-71 L35,-50 Z", *fur) + path("M20,-66 C22,-71 25,-74 28,-75 L29,-60 Z", "#3a1c22"))
    skull = "M-26,-24 C-34,-48 -20,-70 6,-71 C30,-72 40,-56 38,-42 L47,-27 C48,-18 40,-12 34,-12 C30,-2 18,3 6,3 L-8,2 C-18,0 -24,-10 -26,-24 Z"
    f = (path("M16,-28 C24,-36 40,-36 47,-27 C48,-18 40,-12 32,-12 C22,-12 16,-18 16,-28 Z", "#c0a892", 3) + path("M36,-36 L48,-32 L46,-25 L38,-28 Z", "#231418", 2)
         + path("M16,-16 C24,-10 36,-12 44,-17 C40,-6 26,-2 18,-8 Z", "#3a0f16", 3) + "".join(path(f"M{x},{y} l2.6,{h} l3,{-h} Z", "#e8dcb8", 1.4) for x, y, h in ((21, -13, 9), (28, -12, 5), (37, -14, 9)))
         + line("M-6,-50 L14,-42 M24,-42 L36,-50", INK, 5) + eye(7, -39, 8, 5, "#d8b030", INK) + eye(29, -40, 6, 4.6, "#d8b030", INK)
         + line("M4,-60 L0,-30 L6,-20", "#e0b0a0", 3.4) + line("M-3,-48 L6,-49 M-4,-38 L4,-36 M-2,-27 L6,-29", "#e0b0a0", 2.4)
         + path("M-4,-70 L2,-54 L8,-71 Z M12,-71 L14,-56 L22,-69 Z", "#3a2226") + path("M-26,-24 L-34,-14 L-24,-14 L-28,-2 L-14,-4 C-20,-10 -24,-16 -26,-24 Z", "#6e4c44", 3.4)
         + line("M20,-22 L6,-20 M20,-19 L8,-14", "#231418", 2))
    back = ears + cel("M-28,-10 C-36,-44 -20,-72 4,-72 C30,-72 42,-42 32,-8 C18,3 -14,3 -28,-10 Z", *fur) + path("M-6,-71 L4,-34 L14,-71 Z M-22,-60 L-10,-30 L-8,-68 Z M20,-68 L18,-32 L32,-54 Z", "#3a2226")
    return ears + cel(skull, *fur) + f, back


# The closed lids: x, y, how wide, how high.
EYES = {"juno": ("#7a4a30", (9, -37, 9, 6), (27, -37, 7, 5.6)), "moss": ("#5a7238", (31, -47, 11, 8), (31, -47, 11, 8)),
        "pip": ("#a8754f", (9, -36, 8.5, 5.6), (27, -36, 7, 5.4)), "bolt": ("#7d5a4e", (7, -39, 9, 6), (29, -40, 7, 5.6))}


def suit(p, n, c, s, c2, s2, mark):
    torso = "M-31,8 C-35,-14 -46,-42 -42,-62 C-34,-78 28,-79 42,-64 C48,-44 38,-14 34,8 C16,14 -14,14 -31,8 Z"
    chest = "M-34,-62 C-20,-73 26,-74 38,-62 C43,-48 38,-34 32,-25 C16,-18 -8,-18 -24,-25 C-32,-36 -37,-48 -34,-62 Z"
    ribs = "".join(line(f"M{-25 + i * 2},{-16 + i * 9} C-8,{-10 + i * 9} 14,{-10 + i * 9} {31 - i},{-17 + i * 9}", s, 3.4) for i in range(2))
    belt = path("M-33,-2 C-12,5 16,5 35,-2 L35,11 C14,17 -14,17 -33,11 Z", "#2b2226", 5)
    holes = "".join(oval(x, y, 3.2, 3, INK) + line(f"M{x - 5},{y + 3} L{x - 8},{y + 7} M{x + 4},{y - 4} L{x + 7},{y - 7}", INK, 1.8) for x, y in ((-20, -52), (24, -34)))
    ammo = line("M-38,-58 C-14,-46 12,-26 33,-6", INK, 15) + line("M-38,-58 C-14,-46 12,-26 33,-6", "#3a2c24", 10) + "".join(at(x, y, path(box(-2.4, -6, 5, 12, 2), "#c9963f", 1.8), -56) for x, y in ((-27, -52), (-17, -46), (-7, -39), (3, -31), (12, -24), (21, -16)))
    p.add(f"{n}_body", cel(torso, c, s, 6.5, -7, -4, RIM, ribs) + cel(chest, c2, s2, 5.5, -6, -4, "#d8d4c8", path("M-40,-40 L46,-52 L46,-45 L-40,-33 Z", mark, 0, more='opacity=".55"'))
          + line("M4,-70 L2,-21", s2, 3) + holes + ammo + belt + path(box(-6, -1, 18, 15, 3), "#8a6a34", 4) + path(box(-30, -1, 17, 19, 3), "#54402c", 4.5) + path(box(18, 0, 14, 17, 3), "#54402c", 4.5)
          + path("M12,-56 C18,-52 24,-56 27,-50 C30,-42 24,-40 22,-32 C19,-38 14,-36 13,-44 C8,-48 8,-54 12,-56 Z", BLOOD, 0, more='opacity=".75"')
          + path("M-24,-72 C-10,-63 16,-63 30,-72 L27,-59 C12,-53 -8,-53 -21,-59 Z", STEEL2, 5))
    p.add(f"{n}_body2", cel(torso, c, s, 6.5, -7, -4, RIM, ribs) + belt)
    # The backpack with the air tanks, for the side and for the back.
    tank = lambda x, y, w, h: cel(box(x, y, w, h, 8), RUST, RUST2, 5, -4, -3, "#d08a54") + path(box(x + 3, y - 7, w - 6, 9, 3), STEEL2, 4) + line(f"M{x + 1},{y + h * .62} H{x + w - 1}", "#d8b040", 5)
    p.add(f"{n}_pack", cel(box(-26, -76, 32, 74, 7), STEEL2, "#232833", 6, -5, -4, "#8f98a8") + tank(-36, -68, 21, 54) + line("M-26,-76 C-24,-92 -4,-94 8,-80", INK, 9) + line("M-26,-76 C-24,-92 -4,-94 8,-80", "#5c5048", 4) + line("M-10,-60 V-40", mark, 4))
    p.add(f"{n}_pack2", cel(box(-34, -78, 68, 74, 9), STEEL2, "#232833", 6.5, -6, -4, "#8f98a8") + tank(-29, -66, 24, 56) + tank(5, -66, 24, 56) + path(box(-13, -10, 26, 11, 3), "#231c20", 4) + oval(-6, -4, 2.6, 2.6, "#d8281c") + line("M0,-70 V-22", INK, 4))
    p.add(f"{n}_leg", cel("M-15,-8 C-17,10 -14,28 -14,44 H12 C13,28 16,10 15,-8 Z", c, s, 6, -4, -2, RIM) + cel("M-13,14 C-8,8 10,8 15,14 L13,32 C6,37 -6,37 -11,32 Z", c2, s2, 4.6, -4, -3, "#d8d4c8") + line("M-6,20 L4,26 M8,14 L4,20", INK, 2)
          + cel("M-17,38 H14 L16,46 C24,48 28,54 28,62 H-18 Z", "#4c4240", "#241c20", 5.5, -4, -3, "#9a8a7a") + line("M-18,61 H28", INK, 6) + line("M-14,46 H12", "#8a6a34", 3.4))
    # The arm hangs from the shoulder, and the shoulder plate lies over it.
    p.add(f"{n}_arm", cel("M-13,-6 C-16,10 -13,24 -11,38 L11,38 C14,24 16,10 13,-6 Z", c, s, 6, -4, -2, RIM) + cel("M-13,18 L13,18 L11,38 L-11,38 Z", c2, s2, 4.6, -4, -2, "#d8d4c8") + line("M-10,27 H10", mark, 3)
          + cel("M-12,36 C-16,46 -12,57 0,58 C12,58 15,47 12,36 Z", "#3c3436", "#1e181c", 5, -3, -2, "#8a7c70") + line("M-3,47 V56 M4,47 V55", INK, 2.6))
    spikes = "".join(path(f"M{x},{y} L{x + dx},{y - 15} L{x + 9},{y + 1} Z", "#a8a294", 3) for x, y, dx in ((-17, -17, -2), (-2, -22, 5), (11, -17, 10)))
    p.add(f"{n}_pad", (spikes if n in ("bolt", "moss") else "") + cel("M-26,12 C-32,-14 -14,-29 4,-28 C22,-27 31,-10 27,13 C10,4 -8,4 -26,12 Z", c2, s2, 5.5, -6, -4, "#d8d4c8", path("M-30,-4 L30,-13 L30,-5 L-30,4 Z", mark, 0, more='opacity=".7"'))
          + line("M-12,-14 L-2,-20 M6,-6 L16,-14 M10,-3 L15,-7", INK, 2) + oval(-18, 3, 2.2, 2.2, INK) + oval(20, 3, 2.2, 2.2, INK))
    p.add(f"{n}_glove", cel("M-12,-9 C-4,-15 11,-13 14,-4 C17,8 9,15 -2,14 C-13,13 -17,0 -12,-9 Z", "#3c3436", "#1e181c", 5, -3, -3, "#8a7c70") + line("M3,-3 C7,-2 11,-3 13,-5 M3,4 C7,5 10,4 13,3", INK, 2.8))


def make(out):
    p = Page(out, "crew", "-240 -260 480 420", 0.8)
    for n, draw in (("juno", head_juno), ("moss", head_moss), ("pip", head_pip), ("bolt", head_bolt)):
        front, behind = draw()
        p.add(f"{n}_head", front)
        p.add(f"{n}_head2", behind)
        lid, *two = EYES[n]
        p.add(f"{n}_lids", "".join(oval(x, y, w, h, lid, 2) + line(f"M{x - w + 1},{y + 1} C{x - w * .4},{y + h * .6} {x + w * .4},{y + h * .6} {x + w - 1},{y + 1}", INK, 3) for x, y, w, h in two))
        c, s, c2, s2, mark = SUITS[n]
        suit(p, n, c, s, c2, s2, mark)
        # The ring of the helmet and its small lamp.
        p.add(f"{n}_ring", cel("M-38,-4 C-24,-14 32,-14 46,-4 C48,8 40,16 30,18 C12,24 -12,24 -26,18 C-36,14 -42,6 -38,-4 Z", STEEL, STEEL2, 5.5, -5, -4, "#c8ccd0") + path(box(-40, -20, 11, 20, 3), "#2b2226", 4) + oval(-34, -12, 3, 3, "#d8281c")
              + "".join(oval(x, y, 1.9, 1.9, INK) for x, y in ((-20, 10), (4, 14), (28, 9))))
    glass = ring(5, -36, 44, 48)
    p.add("glass", f'<path d="{glass}" fill="#a8c4c0" fill-opacity=".10"/>' + path(glass, "none", 6.5) + path(glass, "none", 2.4, "#a8b8b8")
          + '<path d="M-31,-46 C-28,-66 -16,-78 0,-82" fill="none" stroke="#e8f4f0" stroke-width="5" stroke-linecap="round" opacity=".6"/>'
          + '<path d="M46,-62 L36,-54 L40,-46 L32,-40 M36,-54 L28,-58" fill="none" stroke="#e8f4f0" stroke-width="1.8" stroke-linecap="round" opacity=".6"/>')
    # The drill: the grip is at 0, 0.
    p.add("drill", cel(box(-18, -18, 56, 33, 6), "#a87a28", "#5c3a16", 6, -5, -4, "#e8c878", path("M0,-20 L12,-20 L-4,18 L-16,18 Z M24,-20 L36,-20 L20,18 L8,18 Z", INK)) + path(box(-12, 12, 14, 18, 4), "#2b2226", 5)
          + cel("M36,-17 L50,-15 L98,-1 L50,14 L36,15 Z", STEEL, STEEL2, 5.5, -2, -4, "#d8dce0") + line("M50,-13 L54,12 M63,-10 L67,8 M76,-6 L79,5", INK, 4.4) + path("M80,-6 L98,-1 L82,4 C76,2 76,-3 80,-6 Z", BLOOD))
    p.save()

    # Button was built to clean up after accidents: a dented drum with a saw and a hook.
    r = Page(out, "button", "-120 -140 240 240", 0.8)
    shell = "M-38,-34 L-30,-44 H30 L40,-34 L42,22 L30,38 H-28 L-40,24 Z"
    r.add("bot_body", line("M-14,-44 L-20,-62 L-12,-74", INK, 7) + line("M-14,-44 L-20,-62 L-12,-74", STEEL, 3) + oval(-12, -76, 6, 6, "#d8281c", 4)
          + cel(shell, "#77796f", "#3c3d3c", 7, -7, -5, "#c8c6b4", path("M-50,20 H50 V32 H-50 Z", "#a87a28") + "".join(path(f"M{x},20 h9 l-9,12 h-9 Z", INK) for x in range(-44, 50, 18)))
          + path("M-38,-6 C-28,-10 -26,4 -18,2 C-12,8 -20,14 -16,22 C-24,20 -30,24 -39,18 Z", BLOOD) + line("M-40,-2 H-26 M22,-40 L34,-26 M8,12 L16,17", INK, 2.6) + "".join(oval(x, y, 2.4, 2.4, INK) for x, y in ((-30, -34), (32, -32), (36, 10), (-34, 10))))
    r.add("bot_face", path("M-22,-22 L-16,-30 H32 L37,-22 V-2 L30,6 H-16 L-22,-2 Z", "#160f14", 5) + line("M-10,1 H26", "#4a4a48", 2.4) + line("M-4,-1 V4 M4,-1 V4 M12,-1 V4 M20,-1 V4", "#4a4a48", 2))
    r.add("bot_eye", oval(0, 0, 7, 7, "#5c1410", 2.4) + oval(0, 0, 4.6, 4.6, "#ff3a1c") + oval(-.4, -.6, 1.9, 1.9, "#ffd8a0"))
    r.add("bot_happy", line("M-7,1 L0,-3 L7,1", "#ff3a1c", 4.4))
    r.add("bot_arm", line("M0,0 L-7,10 L0,20", INK, 9) + line("M0,0 L-7,10 L0,20", STEEL, 4) + path("M-5,18 L5,18 L4,28 C12,28 14,38 6,42 C-2,44 -8,38 -7,32 L-2,33 C-1,38 5,38 5,34 C4,31 -2,32 -4,28 Z", "#a8a294", 3))
    r.add("bot_jet", path("M-16,0 H16 L11,12 H-11 Z", "#3a3c40", 5))
    r.save()
