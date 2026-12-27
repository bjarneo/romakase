"""The old city: Bone Sweeper, Gibbet Post, Executioner, Hollow Choir. The machines still carry out the sentence."""
from foe_kit import *

IRON = ("#5a626a", "#2a2f38", "#aab4bc")
BRASS = ("#8a6a3c", "#40301f", "#d0b078")


def drone():
    f = Foe(28, "drone", 0.62, (0, -92), IRON[0], view=(-150, -140, 310, 170))
    saw = path(star(0, 0, 28, 20, 9, 0, .1, .3), STEEL[0], 5) + oval(0, 0, 12, 12, "#8a2028", 3) + oval(0, 0, 5, 5, STEEL[1], 3) + path(blob(10, -12, 7, 3), BLOOD)
    f.part("brush2", at(48, -6, saw), 48, -6, "spin", 0, 0, c=0xB0A8A8)
    f.part("brush1", at(-52, -6, saw), -52, -6, "spin", 0, 0, c=0xB0A8A8)
    # The bag is full, and something in it is not dead.
    bag = shape("M-58,-44 C-78,-80 -46,-108 -24,-98 C-4,-90 -4,-60 -18,-46 Z", ("#7a5a48", "#3a2822", "#b89878"), 6.5, line("M-56,-62 C-42,-56 -28,-56 -14,-62", "#3a2822", 4) + path(blob(-32, -56, 15, 4), "#6a1420")) + claw_hand(-42, -92, .8, -110, SKIN) + bone("M-22,-92 L-8,-114", 6, 5) + knob(-7, -116, 6, 4) + line("M-52,-52 C-40,-46 -28,-46 -18,-52", INK, 8) + line("M-52,-52 C-40,-46 -28,-46 -18,-52", "#a08a60", 3.4)
    f.part("bag", bag, -40, -48, "breath", .1)
    f.part("body", shape("M-76,-22 L-70,-46 L-40,-56 L44,-56 L74,-44 L78,-20 C74,-6 40,-2 0,-2 C-42,-2 -74,-6 -76,-22 Z", IRON, 7.5, path("M-80,-18 C-40,-8 40,-8 80,-18 L80,4 L-80,4 Z", RUST[1]) + line("M-76,-20 C-40,-10 40,-10 76,-20", INK, 5) + path(blob(-24, -40, 14, 3), RUST[1]) + path(blob(54, -30, 13, 5), "#6a1420") + line("M-10,-56 V-18", IRON[1], 4)) + rivets("#a8a8a0", (-60, -34), (-22, -28), (62, -36)) + drips((44, -8, 14), (56, -8, 9)), 0, -20, "float", 2, 6)
    f.part("dome", shape("M-6,-52 L0,-76 L16,-86 L42,-84 L56,-66 L56,-50 C40,-46 10,-46 -6,-52 Z", STEEL, 6.5, cracks("M40,-84 L34,-74 L44,-68", w=3)), 26, -54, "head", .08, 1.5, "body")
    f.eye(26, -62, 15, "dome", 3, .1, 0x2A1010)
    f.part("aerial", line("M4,-70 C-2,-86 -8,-92 -6,-104", INK, 8) + line("M4,-70 C-2,-86 -8,-92 -6,-104", STEEL[0], 3) + skull(-8, -112, .36, -8, False), 4, -68, "sway", .12, .8, "dome")
    f.part("front", at(74, -2, saw, 0, 1.1), 74, -2, "spin", 0, 0)


def lamp():
    f = Foe(29, "lamppost", 0.86, (20, -160), IRON[0], view=(-120, -180, 250, 200))
    f.image("foot", path("M-14,-12 L-22,8 L-10,4 L-4,12 L4,4 L14,12 L20,4 L10,-12 Z", IRON[0], 6), 0, -10)
    f.put("foot", "leg", 16, -10, 3.14, .6, c=0xA0A0A8)
    f.put("foot", "leg", -14, -8, 0, .6)
    f.part("post", shape("M-24,-12 L-16,-36 L-8,-40 L-6,-112 L8,-112 L10,-40 L18,-36 L26,-12 C12,-4 -12,-4 -24,-12 Z", IRON, 7, line("M-14,-34 H16 M-6,-60 H8 M-6,-90 H8", IRON[1], 4)) + chain(-6, -60, 10, -44, 3, r=5) + chain(-8, -76, 10, -66, 3, r=5) + drips((0, -104, 26), (5, -104, 16)), 0, -10, "head", .28, 0)
    f.part("arm2", chain(4, -84, 26, -62, 3.2, r=5.5) + hook(26, -58, .62, 0), 4, -84, "arm", 3.1, 1.5, "post")
    # A cage with what is left of the last one who passed at night.
    cage = path("M-28,-154 L-20,-112 L24,-112 L32,-154 Z", "#1c1420", 7.5) + bone("M-10,-118 L6,-122 M14,-116 L20,-128", 5, 4) + line("M-16,-152 L-12,-114 M20,-152 L16,-114", INK, 8) + line("M-16,-152 L-12,-114 M20,-152 L16,-114", IRON[2], 3)
    f.part("head", cage + shape("M-38,-152 C-24,-164 -10,-166 -6,-180 L2,-188 L10,-180 C14,-166 28,-164 42,-152 C20,-146 -16,-146 -38,-152 Z", IRON, 7) + path("M-26,-114 H30 V-104 H-26 Z", IRON[0], 5) + nails((-30, -154, 10, -30), (34, -154, 10, 30)), 2, -110, "head", .25, 1, "post")
    f.glow(2, -134, 90, 0xFF9A50, .5, "head")
    f.part("skull", skull(3, -130, .56, 0, False, seed=3), 2, -112, "sway", .06, .4, "head")
    f.part("mouth", maw("M-5,-121 C4,-124 16,-124 24,-120 C24,-108 16,-104 10,-104 C2,-104 -5,-110 -5,-121 Z", teeth(-5, -121, 24, -120, 6, 6, 4, 0, 1.8) + teeth(0, -106, 20, -106, 5, -5, 7, 0, 1.8), 4), 10, -120, "mouth", .3, 0, "head")
    f.eye(6, -136, 7, "head", 4, 0, 0xFFD060)
    f.eye(20, -135, 6.5, "head", 4, 0, 0xFFD060)
    f.part("arm", chain(-4, -84, -26, -62, 3.2, r=5.5) + hook(-26, -58, .62, 0, flip=-1), -4, -84, "arm", 0, -1.5, "post")


def guard():
    f = Foe(30, "gateguard", 0.92, (8, -156), IRON[0], view=(-150, -200, 320, 230))
    f.image("foot", shape("M-18,-18 L-22,14 L30,14 L24,-6 L14,-18 Z", IRON, 7, line("M-18,-4 H20", IRON[1], 4) + path(blob(18, 10, 10, 2), "#6a1420")) + rivets("#a8a8a0", (-10, 6), (14, 4)), 0, -16)
    f.put("foot", "leg", 24, -20, 3.14, .55, c=0xA0A0A8)
    f.put("foot", "leg", -24, -18, 0, .55)
    f.part("arm2", tube("M40,-92 C58,-88 62,-74 62,-60", IRON, 16, 7) + chain(62, -52, 62, -24, 3.4, r=6) + skull(60, -14, .5, 8, seed=5), 40, -92, "arm", 3.1, 1.6, c=0xB0A8A8)
    f.part("key", line("M0,0 V-22", INK, 15) + line("M0,0 V-22", BRASS[1], 6) + path("M-24,-26 L-20,-42 L20,-42 L24,-26 L8,-18 L-8,-18 Z", BRASS[0], 6), 0, 0, "fix")
    f.bits.pop()
    f.put("key", "spin", -44, -78, 1.4, 0, None)
    body = "M-48,-100 C-30,-112 32,-112 50,-100 L58,-34 C36,-18 -34,-18 -56,-34 Z"
    apron = path("M-30,-84 L36,-84 L42,-22 L28,-30 L20,-18 L4,-28 L-10,-16 L-20,-28 L-36,-22 Z", "#5a3a2c", 5.5) + path(blob(4, -54, 26, 6), "#6a1420") + path(blob(-14, -34, 13, 4), "#8e1220") + drips((-2, -44, 22), (14, -44, 16))
    f.part("body", shape(body, IRON, 8, line("M0,-108 V-84", IRON[1], 5) + path(blob(-40, -90, 10, 3), RUST[1])) + apron + rivets("#a8a8a0", (-38, -92), (40, -92), (-46, -40), (50, -40)) + chain(-34, -100, 38, -86, 3.4, r=6), 0, -28, "breath", .02)
    f.part("jaw", shape("M-14,-108 H42 L38,-86 C24,-78 -2,-78 -12,-86 Z", IRON, 6.5) + teeth(-10, -98, 38, -98, 7, -14, 4, 0, 3, False), 6, -106, "jaw", .06, 10, "body")
    # The hood of a hangman, sewn on a machine.
    head = "M-30,-104 L-30,-136 C-26,-154 -6,-166 8,-174 C20,-164 40,-154 44,-136 L44,-104 C24,-96 -10,-96 -30,-104 Z"
    f.part("head", shape(head, ("#3a2c34", "#1c141c", "#7a6470"), 7.5, line("M8,-172 L6,-146 M-24,-114 L-14,-108 M36,-110 L28,-104", "#1c141c", 4) + path("M-20,-134 L38,-134 L36,-114 L-18,-114 Z", IRON[1], 4)) + teeth(-14, -104, 34, -104, 7, 13, 6, 0, 3, False) + rivets("#a8a8a0", (-22, -124), (40, -124)), 8, -102, "head", .12, 2, "body")
    f.part("plume", nails((-14, -150, 20, -28), (8, -166, 24, 2), (30, -152, 20, 30)), 6, -150, "sway", .02, .2, "head")
    f.eye(0, -125, 10, "head", 3, 0, 0x2A1010)
    f.eye(26, -125, 9.5, "head", 3, 0, 0x2A1010)
    # The blade is his shield. It has a sign that nobody has to read twice.
    arm = tube("M-42,-94 C-60,-84 -60,-70 -50,-58", IRON, 17, 7)
    blade = line("M-46,-12 V-104", INK, 15) + line("M-46,-12 V-104", "#6a4a34", 6) + path("M-84,-98 C-88,-130 -78,-154 -50,-164 L-8,-150 L-12,-94 L-46,-104 Z", STEEL[0], 8) + path("M-84,-98 C-88,-130 -78,-154 -50,-164 L-56,-150 C-72,-140 -76,-124 -74,-100 Z", STEEL[2]) + path(blob(-70, -118, 15, 4), BLOOD) + path(blob(-60, -148, 10, 3), BLOOD) + drips((-66, -110, 20), (-76, -104, 14)) + skull(-36, -128, .5, 0, False, ("#6a727c", "#3a4048", "#a8b0b8")) + path("M-60,-108 L-6,-100 L-8,-92 L-62,-98 Z", RUST[1], 5)
    f.part("arm", blade + arm + claw_hand(-48, -56, .7, 80, IRON, STEEL, n=3), -42, -94, "arm", 0, -1.7)


def choir():
    # Three death masks and one cloth. They sing the names of the condemned.
    robe = ("#4a3a44", "#221a24", "#907888")
    f = Foe(31, "choir", 0.86, (0, -176), "#c8b894", view=(-140, -200, 280, 220))
    f.part("robe", shape(rag(-34, 34, -96, 0, 6, 9, 22), robe, 7.5, line("M-18,-92 C-24,-60 -30,-34 -30,-18 M4,-94 C4,-60 2,-34 2,-16 M24,-90 C30,-60 34,-36 32,-20", robe[1], 5)) + ribs(0, -74, 24, 30, 4, heart=False) + chain(-42, -52, 44, -50, 3.4, r=6), 0, -60, "sway", .05, .3)
    f.part("dark", shape("M-34,-94 C-36,-128 -18,-150 0,-150 C18,-150 36,-128 34,-94 C16,-84 -16,-84 -34,-94 Z", robe, 7) + oval(0, -108, 22, 24, INK), 0, -92, "head", .08, 2)

    def mask(color, shade, mouth, more):
        m = shape("M-26,-20 C-26,-38 26,-38 26,-20 C28,8 14,34 0,36 C-14,34 -28,8 -26,-20 Z", (color, shade, "#f4ecd8"), 6.5, more)
        return m + path("M-18,-8 C-16,-18 -4,-18 -3,-8 C-4,0 -16,2 -18,-8 Z M4,-8 C5,-18 18,-18 19,-8 C17,2 5,0 4,-8 Z", INK) + oval(-10, -8, 2, 2.4, "#ff5a3a") + oval(12, -8, 2, 2.4, "#ff5a3a") + drips((-10, -1, 14), (12, -1, 18)) + mouth
    scream = mask("#d0c098", "#7a6644", path("M-11,8 C-6,2 8,2 12,8 C16,24 8,31 0,31 C-8,31 -15,24 -11,8 Z", INK) + teeth(-10, 8, 11, 8, 4, 7, 3, -2, 1.8, False) + teeth(-8, 28, 8, 28, 4, -6, 5, 0, 1.8, False), cracks("M-10,-34 L-4,-22 L-12,-14", w=2.6))
    sewn = mask("#a89c90", "#564a48", line("M-13,16 H14", INK, 5) + line("M-10,10 V22 M-3,10 V22 M4,10 V22 M11,10 V22", INK, 3), gash(16, -24, 16, 40))
    burst = mask("#a87060", "#4e2826", path("M-14,8 L14,6 L12,24 L-10,26 Z", INK) + teeth(-13, 8, 13, 7, 6, 10, 7, 0, 1.8, False), path("M4,-36 L26,-30 L26,-10 L12,-18 Z", "#5a0c18", 3))
    f.part("mask2", at(-50, -122, sewn, -10, .92), -50, -122, "mask", 1, 6)
    f.part("mask3", at(50, -120, burst, 10, .92), 50, -120, "mask", 2, 6)
    f.part("mask1", at(1, -112, scream, 0, 1.12), 1, -112, "mask", 0, 4)
    f.part("hand2", claw_hand(48, -58, .85, 60, BONE), 50, -58, "float", 7, 2.4)
    f.part("hand", claw_hand(-48, -56, .85, 60, BONE, flip=-1), -50, -56, "float", 7, 2.9)


def draw():
    drone()
    lamp()
    guard()
    choir()
