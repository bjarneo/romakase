"""Grave hills: Gnawer, Spore Corpse, Grave Ram, Gravecaller."""
from foe_kit import *

DEAD = ("#a8a878", "#525a3a", "#dce0b0")


def nibbler():
    # A head that did not want to stay with its body. It walks on two hands that grow out of the neck.
    f = Foe(0, "nibbler", 0.42, (-6, -122), DEAD[0])
    foot = tube("M0,-16 C-4,-6 0,0 4,6", DEAD, 11, 6) + at(6, 6, claw_hand(0, 0, 1.05, 16, DEAD, n=3, spread=30))
    f.image("foot", foot, 0, -14)
    f.put("foot", "leg", 16, -18, 3.14, 0.8, c=0xA8A890)
    body = "M-58,-66 C-62,-104 -30,-124 4,-122 C40,-120 62,-98 58,-66 C40,-54 20,-50 4,-44 C2,-26 -14,-18 -30,-22 C-50,-28 -56,-46 -58,-66 Z"
    inside = path("M-50,-104 C-40,-126 -8,-130 6,-118 C-4,-108 -12,-110 -16,-98 C-26,-104 -34,-92 -50,-104 Z", MEAT[0], 4) + path("M-40,-104 C-32,-114 -18,-118 -8,-114 C-16,-108 -26,-108 -32,-102 Z", BONE[0], 3)
    inside += path("M-2,-70 C16,-78 46,-76 62,-68 L60,-30 C36,-16 8,-24 -2,-44 Z", DARK) + gash(-34, -58, 26, 70, 3)
    f.part("body", flesh(body, DEAD, 7.5, inside, 3, 7, (-52, -92, 50, 60)), -4, -40, "breath", 0.05)
    f.part("tongue", tongue(22, -36, 24, 9), 4, -36, "jaw", 0.3, 3, "body")
    f.part("teeth", teeth(-2, -70, 60, -68, 8, 22, 5, -3), 20, -66, "fix", up="body")
    jaw = "M-30,-46 C-14,-32 22,-26 60,-46 C66,-28 56,-6 26,-2 C-2,0 -28,-16 -30,-46 Z"
    f.part("jaw", shape(jaw, DEAD, 7, drips((10, -30, 20), (34, -30, 14)), -5, -5) + teeth(-8, -38, 58, -44, 8, -20, 9, 6) + drool((44, -8, 14), (18, -2, 10)), -22, -42, "jaw", 0.42, 2, "body")
    f.eye(14, -92, 13, "body", 0, .3)
    f.eye(42, -90, 10.5, "body", 2, .2, 0xF0F0E0)
    f.put("foot", "leg", -20, -16, 0, 0.8)
    axe = line("M-16,-116 L-56,-146", INK, 13) + line("M-16,-116 L-56,-146", "#7a4a30", 6) + path("M-22,-134 C-6,-140 6,-126 2,-108 L-20,-104 L-30,-122 Z", STEEL[0], 6) + path("M2,-108 L-20,-104 L-18,-112 Z", BLOOD)
    f.part("boot", axe, -14, -112, "sway", 0.03, 0.12, "body")


def hopper():
    # A dead settler. The thing that grew out of the head moves the legs.
    cap = ("#b0584a", "#5a1f2c", "#e8b090")
    f = Foe(1, "hopper", 0.52, (0, -136), DEAD[0])
    leg = tube("M0,0 C-26,-18 -30,8 -8,16 L-14,34", DEAD, 10, 6) + bone("M-16,0 C-22,4 -20,12 -10,15", 5, 4) + shape("M-26,42 C-26,30 -12,26 4,32 C14,34 26,38 24,46 C8,48 -14,48 -26,42 Z", ("#5a4438", "#2c2220", "#a08068"), 5.5)
    f.image("leg", leg, 0, 0)
    f.put("leg", "turnq", 14, -44, 0.9, 0, c=0xA8A0A0)
    coat = "M-28,-84 C-34,-58 -38,-44 -36,-30 L-24,-18 L-14,-28 L0,-14 L12,-26 L26,-16 L36,-32 C38,-48 32,-62 30,-84 Z"
    f.part("stem", shape(coat, ("#6a6a54", "#34382c", "#a8b080"), 7, "") + ribs(4, -50, 22, 40, 4), 0, -26, "breath", .05)
    f.part("arm", at(26, -58, tube("M0,0 C8,8 6,16 16,22", DEAD, 8, 5) + claw_hand(17, 24, .7, 30, DEAD, n=3)), 26, -58, "arm", 0, 0.8, "stem")
    head = shape("M-20,-76 C-24,-98 40,-100 42,-78 C42,-62 30,-56 16,-56 C-4,-56 -18,-62 -20,-76 Z", DEAD, 6)
    f.part("face", head, 10, -66, "fix", up="stem")
    f.part("mouth", maw("M4,-70 C12,-76 32,-76 40,-70 C42,-54 32,-46 20,-46 C8,-46 2,-56 4,-70 Z", teeth(4, -70, 40, -70, 6, 9, 3, 0, 2) + teeth(8, -50, 36, -50, 5, -8, 5, 2, 2), 5), 20, -68, "mouth", 0.3, 0, "stem")
    f.eye(6, -80, 9, "stem", 2, 0.1, 0xF0F0E0)
    f.eye(30, -80, 8.5, "stem", 2, 0.1, 0xF0F0E0)
    # The fungus has split the skull and stands on it like a wet flower.
    capd = "M-66,-86 C-78,-108 -52,-116 -44,-132 C-30,-146 -14,-136 2,-146 C22,-150 34,-134 50,-130 C72,-122 78,-104 68,-88 C52,-78 38,-92 20,-84 C4,-78 -10,-92 -26,-84 C-42,-78 -54,-76 -66,-86 Z"
    holes = "".join(path(star(x, y, r * 1.25, r, 7, x, .8, .5), "#2a0a14", 4) + oval(x - 1, y + 1, r * .5, r * .4, "#c8d060") for x, y, r in ((-34, -112, 11), (4, -122, 9), (38, -108, 12), (-52, -96, 5), (10, -100, 6), (58, -98, 5)))
    f.part("cap", flesh(capd, cap, 7.5, holes, 4, 4, (-50, -130, 100, 40)) + drips((-40, -84, 14), (-8, -86, 20), (28, -86, 12), (48, -86, 18), color="#8a9a3a"), 0, -84, "head", .06, 2, "stem")
    f.put("leg", "turnq", -16, -40, 0.9, 0)


def mossram():
    # A ram that lay in the rain for a year.
    f = Foe(2, "mossram", 0.66, (34, -112), "#d8c8a0", view=(-190, -190, 340, 230))
    hide = ("#6f7a5a", "#343c30", "#b4c490")
    f.image("leg", tube("M0,0 C4,8 -4,14 2,24", ("#8a7a60", "#40362c", "#d0c0a0"), 11, 6) + bone("M-1,6 L1,16", 6, 4) + shape("M-10,22 L13,22 L17,36 L-12,36 Z", ("#4a4038", "#241c1c", "#8a7a68"), 5.5), 0, 0)
    for x, ph, c in ((28, 3.1, 0xA8A0A0), (-40, 0, 0xA8A0A0)):
        f.put("leg", "leg", x, -38, ph, 0.7, c=c)
    f.part("tail", bone("M-74,-66 C-84,-62 -88,-54 -90,-44", 7, 5), -76, -62, "tail", 0.5, 9)
    d = "M-86,-58 C-94,-84 -76,-104 -56,-106 L-46,-116 L-34,-108 L-20,-120 L-8,-110 L8,-116 C34,-112 48,-88 42,-60 L34,-34 L22,-44 L12,-24 L-2,-38 L-16,-22 L-30,-38 L-46,-22 L-58,-38 L-74,-30 Z"
    b = flesh(d, hide, 7.5, "", 7, 7, (-80, -100, 110, 50))
    b += ribs(-24, -66, 38, 58, 5) + guts(-26, -46, 32, 3, seed=2)
    b += "".join(at(x, y, path("M-8,4 L0,-20 L8,4 Z", BONE[0], 5), a) for x, y, a in ((-66, -100, -24), (-44, -110, -12), (-20, -113, 0), (4, -112, 10)))
    b += line("M-70,-54 l-4,18 M22,-60 l2,20 M-6,-104 l4,-10", "#a8c078", 5)
    f.part("body", b, -22, -40, "breath", 0.035)
    for x, ph in ((14, 0), (-56, 3.1)):
        f.put("leg", "leg", x, -36, ph, 0.7)
    head = "M20,-102 C34,-116 58,-110 66,-94 C74,-80 92,-68 90,-54 C86,-44 74,-46 66,-48 L58,-40 L48,-46 C28,-54 12,-82 20,-102 Z"
    h = shape(head, BONE, 7, path("M26,-108 C36,-114 44,-112 46,-100 C38,-92 30,-86 24,-86 Z", MEAT[0], 3) + cracks("M56,-104 L50,-94 L56,-84")) + path("M76,-68 L86,-62 L80,-58 Z", INK) + teeth(52, -46, 86, -52, 7, 9, 3, 2, 2.2, False)
    f.part("jaw", path("M40,-52 C52,-40 70,-38 82,-44 C80,-32 64,-26 52,-32 C44,-36 40,-44 40,-52 Z", BONE[1], 5.5) + teeth(52, -38, 80, -42, 6, -8, 8, 0, 2, False) + drool((66, -32, 14), color="#b02a30"), 42, -52, "head", 0.75, 2)
    f.part("head", h, 26, -80, "head", 0.5, 2)
    f.eye(50, -86, 12, "head", 0, .4, 0xFF5A38, BONE[0])
    f.part("tuft", line("M40,-108 l-4,-16 M46,-110 l2,-14 M34,-104 l-12,-12", INK, 7) + line("M40,-108 l-4,-16 M46,-110 l2,-14 M34,-104 l-12,-12", hide[0], 3), 34, -106, "sway", 0.05, 0.3, "head")
    d = "M32,-100 C6,-118 -22,-96 -12,-68 C-4,-46 28,-44 40,-62 C46,-72 40,-80 30,-80"
    k = line(d, INK, 27) + line(d, "#6a5a48", 15) + at(-2, -3, line(d, "#a89474", 8)) + line("M20,-112 L18,-96 M0,-106 L7,-93 M-16,-88 L-2,-83 M-14,-64 L0,-68 M4,-48 L10,-61 M30,-52 L24,-64", "#30241c", 4)
    f.part("horn", k, 30, -92, "fix", up="head")


def shaman():
    # Who asks the dead to get up. The staff is the spine of the last one who said no.
    cloth = ("#565a4a", "#262a26", "#a0b080")
    f = Foe(3, "shaman", 0.64, (6, -150), "#2a2422", view=(-150, -200, 320, 230))
    f.image("foot", claw_hand(-4, 2, .7, 8, DEAD, n=3, spread=22), 0, -10)
    f.put("foot", "leg", 14, -10, 3.14, 0.7, c=0xA8A8A0)
    f.put("foot", "leg", -12, -8, 0, 0.7)
    robe = rag(-26, 28, -92, -8, 5, 4, 24)
    belt = "".join(skull(x, y, .3, a) for x, y, a in ((-24, -46, -8), (0, -42, 0), (24, -46, 8)))
    f.part("robe", shape(robe, cloth, 7, line("M-18,-80 L-30,-28 M0,-74 L-4,-20 M18,-80 L26,-30", cloth[1], 5)) + belt, 0, -14, "breath", .03)
    hood = "M-38,-84 C-52,-124 -24,-160 10,-162 C16,-172 32,-174 42,-164 C34,-160 34,-152 40,-144 C54,-126 52,-100 44,-82 C24,-70 -18,-70 -38,-84 Z"
    f.part("face", shape(hood, cloth, 7.5, line("M-24,-116 C-20,-136 -4,-148 10,-150", cloth[1], 5)) + path("M-16,-88 C-24,-118 -4,-138 16,-138 C36,-136 46,-114 40,-88 C26,-80 0,-80 -16,-88 Z", INK), 2, -62, "head", .08, 2)
    f.part("beard", shape("M-12,-100 C-14,-122 0,-130 14,-130 C28,-128 38,-118 36,-100 C34,-88 30,-84 28,-74 L4,-74 C0,-84 -10,-88 -12,-100 Z", DEAD, 5) + path("M12,-100 L18,-100 L16,-92 Z", INK) + teeth(0, -86, 32, -87, 7, 9, 2, 0, 2) + line("M4,-88 V-72 M12,-88 V-70 M20,-88 V-70 M28,-88 V-72", INK, 3), 6, -90, "sway", .02, .1, "face")
    f.eye(4, -110, 10, "face", 0, 0, 0xB8FF5A, DEAD[0])
    f.eye(27, -110, 9, "face", 0, 0, 0xB8FF5A, DEAD[0])
    f.glow(14, -110, 64, 0x9AD040, .3, "face")
    horns = at(-26, -140, horn(0, 0, 44, 13, -30, -16, BONE, 3, 6)) + at(38, -148, horn(0, 0, 40, 12, 26, 14, BONE, 3, 6))
    f.part("cap", horns, 4, -140, "sway", .02, .1, "face")
    staff = "".join(at(33 + 2 * math.sin(i * .9), -6 - i * 10.5, path("M-7,4 L-9,-3 L-4,-5 L4,-5 L9,-3 L7,4 Z", BONE[0], 4) + line("M-9,-1 L-15,3 M9,-1 L15,3", INK, 5.5) + line("M-9,-1 L-15,3 M9,-1 L15,3", BONE[1], 2.4)) for i in range(11))
    staff += skull(36, -136, .62, 6) + line("M20,-120 C16,-108 22,-104 18,-94", "#8a2a30", 4) + at(30, -56, claw_hand(-6, 0, .8, 0, DEAD, n=3, spread=20))
    f.part("staff", staff, 20, -56, "arm", 1.5, 0.5, "robe")


def draw():
    nibbler()
    hopper()
    mossram()
    shaman()
