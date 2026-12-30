"""Write data/lands.txt: the eight lands with their colours, water, clouds, wishes and things.

Run it after a change:  ~/.cache/romakase-b2d/venv/bin/python art/lands.py
prop: PART x y foot wish when how much size late.  wish: 99 is none.
when: 0 always, 1 before the wish, 2 after it, 3 when the ground is awake, 4 while the ground is dry.
how: 0 still, 1 sways, 2 turns, 3 bobs, 4 flutters, 5 rises, 6 hops, 7 drifts."""
import math
import random
from pathlib import Path

OUT = []
ALWAYS, BEFORE, AFTER, AWAKE, DRY = 0, 1, 2, 3, 4
STILL, SWAY, TURN, BOB, FLUTTER, RISE, HOP, DRIFT = range(8)


class Land:
    def __init__(self, name, sky, far, dry, green, grass, flower):
        self.rows, self.props, self.wishes, self.water, self.busy = [], [], [], [], []
        self.sea, self.roofs, self.line = [], [], []
        self.rows += [f"land {name.replace(' ', '_')}", f"sky {sky}", f"far {far}", f"dry {dry}", f"green {green}", f"grass {grass}", f"flower {flower}"]

    def add(self, *row):
        self.rows.append(" ".join(f"{v:g}" if isinstance(v, float) else str(v) for v in row))

    def lake(self, x, y, rx, ry):
        self.add("lake", "none", x, y, rx, ry)
        self.water.append((x, y, rx + 30, ry + 24))

    def bare(self, x, y, rx, ry):
        self.add("bare", x, y, rx, ry)

    def clouds(self, *list_):
        for c in list_:
            self.add("cloud", *c)

    def prop(self, part, x, y, wish=99, when=ALWAYS, how=STILL, much=0.0, size=1.0, late=0.0, foot=None, room=0):
        self.props.append(f"prop {part} {x:g} {y:g} {y if foot is None else foot:g} {wish} {when} {how} {much:g} {size:g} {late:g}")
        if room:
            self.busy.append((x, y if foot is None else foot, room))

    def wish(self, who, x, y, *need, top=112, joy=0, to=(0, 0)):
        k = len(self.wishes)
        self.wishes.append(f"wish {who} {x} {y} {top} {joy} {to[0]} {to[1]} {' '.join(need)}")
        self.busy.append((x, y, 120))
        if to[0]:
            self.busy.append((*to, 110))
        return k

    def tree(self, x, y, trunk, crown, h, size=1.0, how=SWAY, dead="dead", wish=99, back=None):
        on, off = (AWAKE, DRY) if wish == 99 else (AFTER, BEFORE)
        if dead:
            self.prop(dead, x, y, wish, off, STILL, 0, size, room=60)
        self.prop(trunk, x, y, wish, on if dead else ALWAYS, STILL, 0, size, 0.0, room=60)
        self.prop(crown, x, y - h * size, wish, on, how, 0.03, size, 0.25, foot=y + 1)

    def free(self, x, y, room, tall=0):
        # A high tree may not hide an animal that stands behind it.
        if tall and any(abs(x - bx) < r * .55 + 52 and 0 < y - by < tall for bx, by, r in self.busy if r >= 60):
            return False
        for bx, by, r in self.busy:
            if math.hypot(x - bx, (y - by) * 1.4) < r + room:
                return False
        for wx, wy, rx, ry in self.water:
            if ((x - wx) / (rx + room * .7)) ** 2 + ((y - wy) / (ry + room * .6)) ** 2 < 1:
                return False
        for (ax, ay), (bx, by) in zip(self.line, self.line[1:]):
            q = max(0, min(1, ((x - ax) * (bx - ax) + (y - ay) * (by - ay)) / ((bx - ax) ** 2 + (by - ay) ** 2)))
            if math.hypot(x - ax - (bx - ax) * q, (y - ay - (by - ay) * q) * 1.3) < 62 + room * .6:
                return False
        if self.roofs and not any(bx + room * .7 < x < bx + w - room * .7 and by + 24 < y < by + h - 12 for bx, by, w, h in self.roofs):
            return False
        if self.sea and not any(((x - ox) / (rx - 30 - room * .5)) ** 2 + ((y - oy) / (ry - 24 - room * .3)) ** 2 < 1 for ox, oy, rx, ry in self.sea):
            return False
        return True

    def scatter(self, seed, kinds, top=235, low=850):
        """kinds: how many, how much room, and a function that puts one there. Things with much room are high."""
        dice = random.Random(seed)
        for n, room, put in kinds:
            done = 0
            for _ in range(900):
                if done == n:
                    break
                x, y = dice.uniform(50, 1630), dice.uniform(top, low)
                if self.free(x, y, room, 190 if room > 45 else 0):
                    put(round(x), round(y), dice)
                    self.busy.append((x, y, room))
                    done += 1

    def end(self):
        # The golden seed lies far from all wishes, at the edge of the land.
        dice, best = random.Random(len(OUT) + 7), None
        for _ in range(4000):
            x, y = dice.uniform(130, 1550), dice.uniform(290, 810)
            if self.free(x, y, 24):
                near = min(math.hypot(x - a, (y - b) * 1.3) for a, b, r in self.busy if r >= 105)
                if best is None or near > best[0]:
                    best = (near, x, y)
        self.add("gold", round(best[1]), round(best[2]))
        print(self.rows[0], "golden seed", round(best[1]), round(best[2]), "far from a wish", round(best[0]))
        assert len(self.wishes) == 8, self.rows[0]
        OUT.extend(self.rows + self.props + self.wishes + ["end"])


def bits(l, *names, **kw):
    """Small things that stand on the ground. Those that are green come with the grass."""
    def put(x, y, dice):
        n = dice.choice(names)
        green = n in ("bush", "berry", "fern", "gardenbed", "globes", "pots")
        l.prop(n, x, y, 99, AWAKE if green else ALWAYS, SWAY if green else STILL, 0.03 if green else 0, dice.uniform(.72, 1.0), dice.uniform(0, .5))
    return put


def green_hills():
    l = Land("Green Hills", "e9c78c f8e6bc 5fbcf4 d6f3ff", "dcb67e cda063 b98a50 a6dcae 86cc88 66b66a", "dca860 d09a52 e6b973", "5eb04a 52a243 6cbd52", "4fae3e 66c247 83d152 a0dc5c", 16)
    l.lake(300, 500, 150, 72)
    l.lake(1290, 770, 130, 54)
    l.clouds((500, 700, .7), (840, 520, 0.2), (1310, 660, 0))
    l.add("wind", 340, 668)
    k = l.wish("snail", 780, 690, "rain", top=92)
    l.prop("crack", 780, 700, k, BEFORE, foot=600)
    l.prop("puddle", 780, 700, k, AFTER, size=1.1, foot=600)
    k = l.wish("mouse", 560, 330, "wind", top=104)
    l.prop("kite", 632, 300, k, ALWAYS, RISE, 118, .82, foot=326)
    l.wish("sheep", 960, 320, "grow", top=100)
    k = l.wish("pig", 1010, 760, "rain", top=112, joy=1)
    l.prop("crack", 1010, 768, k, BEFORE, foot=680)
    l.prop("mud", 1010, 768, k, AFTER, size=1.2, foot=680)
    k = l.wish("mole", 1390, 340, "wind", top=104)
    l.prop("mill", 1494, 326, room=90)
    l.prop("sails", 1494, 222, k, ALWAYS, TURN, 1.9, .86, foot=328)
    k = l.wish("rabbit", 180, 730, "rain", top=140)
    for i, (dx, dy) in enumerate(((66, 12), (100, -4), (134, 14), (84, 34), (120, 38))):
        l.prop("carrot", 180 + dx, 730 + dy, k, AFTER, SWAY, .05, 1.0, .1 * i)
    k = l.wish("frog", 1190, 500, "rain", top=100, joy=1)
    l.prop("crack", 1190, 508, k, BEFORE, size=1.35, foot=420)
    l.prop("pond", 1190, 508, k, AFTER, foot=420)
    k = l.wish("hedgehog", 1480, 560, "big", top=104)
    l.tree(1576, 540, "trunk", "apple", 62, 1.05, wish=k)
    l.scatter(3, ((9, 58, lambda x, y, d: l.tree(x, y, "trunk", d.choice(("oak", "oak", "blossom")), 62, d.uniform(.72, .95))), (15, 26, bits(l, "bush", "rock", "berry", "bush"))))
    l.end()


def savanna():
    l = Land("Lion Land", "f0b070 fbe0a0 4fb4ee fdf0c8", "e0a868 d09050 bc7a40 c4d890 a4c468 88ae50", "e0a652 d39640 ecbc6c", "86b444 78a63a 98c450", "7aa834 92bc40 acce50 c4dc64", 19)
    l.lake(850, 560, 165, 76)
    l.lake(150, 640, 104, 50)
    l.clouds((640, 610, .5), (1120, 550, 0), (420, 370, .3))
    l.add("wind", 560, 680)
    l.wish("lion", 250, 360, "shade", top=112, joy=6)
    k = l.wish("giraffe", 560, 420, "rain", top=218)
    l.tree(668, 404, "acacia", "acacia_c", 6, .95, wish=k)
    k = l.wish("elephant", 1180, 390, "big", top=170)
    l.prop("crack", 1180, 398, k, BEFORE, size=1.7, foot=300)
    l.prop("tub", 1180, 398, k, AFTER, size=1.12, foot=300)
    k = l.wish("hippo", 1190, 750, "rain", top=120, joy=1)
    l.prop("crack", 1190, 758, k, BEFORE, size=1.4, foot=670)
    l.prop("mud", 1190, 758, k, AFTER, size=1.4, foot=670)
    l.wish("zebra", 460, 760, "rain", top=120)
    k = l.wish("meerkat", 1500, 420, "grow", top=118)
    l.prop("hill", 1580, 412, room=60)
    l.wish("ostrich", 850, 320, "wind", top=180, joy=3)
    l.wish("chameleon", 1500, 740, "bow", top=100)
    l.add("sun", 1500, 740)
    l.scatter(8, ((3, 88, lambda x, y, d: l.tree(x, y, "baobab", "baobab_c", 0, .9, dead=None)), (5, 80, lambda x, y, d: l.tree(x, y, "acacia", "acacia_c", 6, d.uniform(.8, .95))), (14, 26, bits(l, "rock", "bush", "hill", "berry", "bush"))))
    l.end()


def village():
    l = Land("Mill Village", "e8c090 f8e4c0 6cc4f4 e4f6ff", "d8ae78 c89860 b08050 b4dca0 90c880 70b064", "d8a868 cc9858 e4ba7c", "62b058 54a24c 74be60", "52aa48 68be50 86d060 a4da70", 22)
    l.line = [(250, 402), (380, 520), (640, 570), (900, 560), (1130, 610), (1370, 600), (1690, 690)]
    l.add("river", 62, 0, *[v for p in l.line for v in p])
    l.lake(900, 400, 130, 56)
    l.clouds((520, 470, .6), (1050, 760, 0), (1290, 360, .2))
    l.add("wind", 660, 400)
    k = l.wish("duck", 330, 330, "rain", top=104, joy=1)
    l.prop("spring", 236, 384, room=80)
    l.prop("watermill", 556, 500, room=80)
    l.prop("wheel", 636, 512, k, ALWAYS, TURN, 1.4, 1, foot=502)
    k = l.wish("bear", 640, 310, "wind", top=128)
    l.prop("poles", 760, 306, room=100)
    for i, (part, dx) in enumerate((("shirt", -58), ("sock", -14), ("cloth", 30), ("sock", 72))):
        l.prop(part, 760 + dx, 306 - (92, 88, 88, 92)[i], k, ALWAYS, FLUTTER, .55, .82, i * .3, foot=307)
    k = l.wish("hamster", 190, 700, "grow", top=108)
    for i, (dx, dy) in enumerate(((62, 6), (92, -12), (120, 10), (80, 30), (150, -6), (110, 36))):
        l.prop("tulip", 190 + dx, 700 + dy, k, AFTER, SWAY, .06, 1.0, .08 * i)
    k = l.wish("beaver", 860, 772, "carry", top=112, to=(1200, 800))
    l.prop("dock", 1290, 816, room=60)
    k = l.wish("kitten", 1120, 330, "carry", top=112, to=(1600, 350))
    k = l.wish("dog", 530, 760, "rain", top=112, joy=1)
    l.prop("crack", 530, 768, k, BEFORE, foot=680)
    l.prop("puddle", 530, 768, k, AFTER, size=1.2, foot=680)
    k = l.wish("rooster", 1300, 480, "wind", top=108)
    l.prop("tower", 1398, 470, room=60)
    l.prop("vane", 1398, 354, k, ALWAYS, FLUTTER, 1.0, 1, foot=471)
    k = l.wish("badger", 1440, 800, "big", top=112)
    l.prop("pumpkin", 1548, 800, k, BEFORE, room=70)
    l.prop("pumpkin_big", 1552, 806, k, AFTER, size=1.12, how=HOP)
    for x, y, n in ((70, 330, 0), (1070, 270, 2), (900, 288, 1), (1610, 560, 0), (320, 830, 2)):
        if l.free(x, y, 20):
            l.prop(f"house{n}", x, y, room=92)
    l.scatter(5, ((6, 60, lambda x, y, d: l.tree(x, y, "trunk", d.choice(("oak", "blossom")), 62, d.uniform(.72, .9))), (14, 28, bits(l, "bush", "fence", "berry", "bush", "rock"))))
    l.end()


def desert():
    l = Land("Secret Desert", "f0a868 fbdc9c 58b8f0 fff0d0", "eab070 dc9a58 c88448 d8d890 b8cc78 98b860", "ecb868 e0a854 f4c87c", "8ec05c 7eb250 a0ce68", "7cb448 94c654 b0d464 c8e07c", 25)
    l.lake(820, 610, 150, 68)
    l.lake(1300, 560, 96, 44)
    l.clouds((620, 640, .6), (1080, 470, .2), (1090, 740, 0))
    l.add("wind", 480, 700)
    l.wish("camel", 560, 760, "rain", top=172)
    l.wish("cactus", 330, 430, "rain", top=142)
    l.wish("fennec", 620, 370, "shade", top=132, joy=6)
    l.wish("tortoise", 1000, 310, "wind", top=140, joy=2)
    k = l.wish("jerboa", 200, 720, "wind", "rain", top=118)
    l.prop("fountain", 300, 730, foot=700, room=70)
    l.prop("fountain_w", 300, 730, k, AFTER, foot=701)
    l.prop("sand", 300, 740, k, BEFORE, DRIFT, 1, 1.06, foot=702)
    l.wish("snake", 1140, 780, "bow", top=122)
    l.add("sun", 1140, 780)
    k = l.wish("gecko", 1430, 380, "big", top=112)
    l.prop("palm", 1520, 372, room=60)
    l.prop("palm_d", 1530, 254, k, BEFORE, SWAY, .03, 1, foot=373)
    l.prop("palm_c", 1530, 254, k, AFTER, SWAY, .04, 1.1, foot=373)
    l.prop("dates", 1530, 258, k, AFTER, SWAY, .09, 1.1, .5, foot=374)
    k = l.wish("owl", 1450, 760, "grow", top=120)
    l.prop("arch", 1560, 748, room=90)
    l.prop("gardenbed", 1560, 742, k, AFTER, SWAY, .04, 1.0, .2, foot=747)
    l.prop("gardenbed", 1610, 790, k, AFTER, SWAY, .04, .9, .5)
    l.prop("tent", 120, 330, room=90)
    l.scatter(4, ((7, 60, lambda x, y, d: palm(l, x, y, d.uniform(.8, 1.0))), (15, 28, bits(l, "rock", "bones", "bush", "fern", "bush"))))
    l.end()


def palm(l, x, y, k):
    l.prop("palm", x, y, size=k, room=50)
    l.prop("palm_d", x + 10 * k, y - 118 * k, 99, DRY, SWAY, .03, k, foot=y + 1)
    l.prop("palm_c", x + 10 * k, y - 118 * k, 99, AWAKE, SWAY, .04, k, .2, foot=y + 1)


def mountain():
    l = Land("Frosty Mountain", "c8c4d4 f0e4dc 5ab0f0 e0f4ff", "c4b4b8 b0a0a8 988c98 c8dcf4 a4c8dc 7cb498", "c8b09c bca28e d6c0ac", "6cb878 5caa6c 7ec688", "58ac64 6cbc70 86cc80 a4dc94", 28)
    l.lake(430, 660, 145, 66)
    l.lake(1010, 780, 120, 50)
    l.add("cold", 850, 420, 185, 96)
    l.clouds((600, 590, .8), (300, 560, .3), (1180, 560, 0))
    l.add("wind", 520, 760)
    k = l.wish("hare", 330, 350, "snow", top=142, joy=2)
    l.prop("drift", 330, 366, k, AFTER, size=1.3, foot=300)
    l.prop("sledge", 420, 356, foot=350)
    k = l.wish("snowman", 1230, 700, "snow", top=142)
    l.prop("drift", 1230, 712, k, AFTER, size=1.1, foot=640)
    l.wish("goat", 590, 340, "grow", top=124)
    k = l.wish("marmot", 720, 660, "rain", top=112)
    l.prop("tubwood", 818, 660, room=60)
    l.prop("tubwater", 818, 660, k, AFTER, BOB, 1, 1, foot=661)
    k = l.wish("yeti", 1140, 390, "snow", top=172)
    l.prop("drift", 1140, 404, k, AFTER, size=1.4, foot=330)
    k = l.wish("eaglet", 1400, 330, "wind", top=108, joy=3)
    l.prop("nest", 1400, 346, foot=331)
    k = l.wish("bee", 1480, 530, "rain", top=120, joy=3)
    for i, (dx, dy) in enumerate(((66, 4), (98, -14), (92, 26), (130, 8))):
        l.prop("edelbud", 1480 + dx, 530 + dy, k, BEFORE)
        l.prop("edelweiss", 1480 + dx, 530 + dy, k, AFTER, SWAY, .06, 1.1, .1 * i)
    k = l.wish("otter", 1460, 780, "big", top=116, joy=1)
    l.prop("cliff", 1580, 760, room=90)
    l.prop("fall", 1580, 762, k, AFTER, foot=761)
    l.prop("cabin", 110, 330, room=90)
    l.prop("cabin", 160, 800, size=.9, room=90)
    def pine(x, y, d):
        k = d.uniform(.7, .95)
        l.prop("pine", x, y, size=k, room=50)
        l.prop("pine_s", x, y - 14 * k, 99, DRY, SWAY, .015, k, foot=y + 1)
        l.prop("pine_c", x, y - 14 * k, 99, AWAKE, SWAY, .02, k, .1, foot=y + 1)
    l.scatter(6, ((13, 48, pine), (12, 26, bits(l, "rock", "bush", "berry", "rock"))))
    l.end()


def island():
    l = Land("Volcano Island", "f0a88c fcdcb4 48b8f4 dcf8ff", "7ac4d4 68b4cc 58a4c0 6cd0f0 58c0ec 48b0e4", "f0cc8c e4bc78 f8dca4", "5cb85c 4caa50 70c868", "44a848 5cbc4c 7cd05c 9ce070", 31)
    l.sea = [(560, 560, 430, 250), (1140, 540, 480, 290), (860, 600, 420, 240)]
    l.add("sea", 1)
    for o in l.sea:
        l.add("isle", *o)
    l.clouds((180, 420, .4), (900, 440, .3), (1540, 490, .5))
    l.add("wind", 330, 470)
    l.wish("turtle", 340, 660, "rain", top=92)
    k = l.wish("parrot", 540, 420, "rain", top=138, joy=3)
    palm(l, 640, 416, 1.0)
    l.prop("mango", 650, 308, k, AFTER, SWAY, .08, 1.2, .4, foot=418)
    k = l.wish("crab", 730, 760, "wind", top=104)
    l.prop("stick", 820, 762, room=40)
    l.prop("pinwheel", 820, 690, k, ALWAYS, TURN, 4.0, 1, foot=763)
    l.wish("pelican", 1470, 330, "carry", top=112, to=(1560, 700))
    k = l.wish("monkey", 880, 560, "big", top=112, joy=1)
    l.tree(968, 556, "palm", "palm_c", 118, 1.05, dead=None, wish=k)
    l.prop("banana", 978, 440, k, AFTER, SWAY, .08, 1.2, .4, foot=558)
    l.wish("whale", 130, 700, "bow", top=108, joy=1)
    l.add("sun", 130, 700)
    k = l.wish("iguana", 1400, 640, "shade", top=132, joy=6)
    l.prop("chest", 1480, 650, room=40)
    l.wish("volcano", 1180, 470, "giant", top=190, joy=5)
    l.busy.append((1180, 460, 175))
    l.scatter(9, ((6, 56, lambda x, y, d: palm(l, x, y, d.uniform(.75, .95))), (14, 24, bits(l, "shell", "fern", "rock", "fern", "bush"))), top=330)
    l.end()


def city():
    l = Land("City Roofs", "e4a8a0 fbd8c4 5cbcf4 e4f6ff", "c89ca8 b48898 987490 acd0ec 90b8dc 789cc8", "ceb4a4 c2a696 dcc6b8", "64b868 56aa5c 78c878", "50ac54 68c05c 88d26c a8e080", 34)
    l.roofs = [(36, 232, 484, 250), (590, 222, 500, 214), (1160, 236, 484, 258), (56, 548, 560, 300), (690, 502, 430, 340), (1194, 560, 450, 288)]
    for r in l.roofs:
        l.add("roof", *r)
    l.lake(905, 650, 126, 56)
    l.lake(1400, 440, 92, 34)
    l.clouds((760, 560, .5), (1060, 500, .2), (320, 640, .3))
    l.add("wind", 640, 640)
    k = l.wish("pigeon", 180, 360, "rain", top=104, joy=3)
    l.prop("fountain", 280, 366, room=60)
    l.prop("fountain_w", 280, 366, k, AFTER, foot=367)
    k = l.wish("cat", 740, 360, "shade", top=112, joy=6)
    l.prop("deck", 830, 366, room=40)
    k = l.wish("raccoon", 190, 740, "rain", top=112)
    for i, dx in enumerate((90, 166)):
        l.prop("tomato", 190 + dx, 742, room=30)
        l.prop("tomato_c", 190 + dx, 742, k, AFTER, SWAY, .03, 1, .2 * i, foot=743)
    k = l.wish("bat", 960, 340, "wind", top=118, joy=3)
    l.prop("turbine", 1050, 330, room=40)
    l.prop("rotor", 1050, 204, k, ALWAYS, TURN, 3.4, .95, foot=331)
    l.prop("lamps_d", 890, 306, k, BEFORE, foot=250)
    l.prop("lamps", 890, 306, k, AFTER, foot=250)
    l.wish("squirrel", 480, 610, "carry", top=112, to=(1010, 790))
    l.wish("ladybird", 420, 420, "grow", top=104, joy=3)
    k = l.wish("sloth", 1280, 760, "big", top=120)
    l.prop("glass_d", 1440, 754, k, BEFORE, size=.95, room=120)
    l.prop("glass", 1440, 754, k, AFTER, size=.95)
    k = l.wish("panda", 1250, 380, "bow", top=122)
    l.add("sun", 1250, 380)
    l.prop("mural_d", 1540, 340, k, BEFORE, room=100)
    l.prop("mural", 1540, 340, k, AFTER)
    l.prop("tank", 90, 316, room=60)
    l.prop("hut", 640, 306, room=60)
    l.prop("greenhouse", 540, 800, room=80)
    l.prop("tank", 780, 580, size=.9, room=60)
    l.scatter(12, ((4, 40, lambda x, y, d: l.prop("chimney", x, y, room=40)), (3, 40, lambda x, y, d: l.prop("antenna", x, y, room=40)), (16, 24, bits(l, "pots", "bush", "pots", "berry"))))
    l.end()


def moon():
    l = Land("Silver Moon", "1c1a48 3c3478 2c2c78 6c5cb8", "5a5490 4a447e 3c366c 7c70c0 6458a8 504690", "a8a4c8 9a96bc b8b4d6", "5cb8a0 4eaa94 70c8ac", "48ac98 60c0a4 84d4b0 a8e4bc", 37)
    l.lake(430, 640, 140, 62)
    l.lake(1530, 500, 90, 42)
    l.add("cold", 1250, 560, 130, 70)
    l.clouds((610, 590, .8), (1000, 520, .3))
    l.add("wind", 480, 760)
    k = l.wish("moonmouse", 190, 420, "rain", top=130)
    l.prop("crater", 290, 440, foot=400, room=60)
    l.prop("crater_w", 290, 440, k, AFTER, foot=401)
    l.wish("rover", 500, 350, "wind", top=150, joy=2)
    k = l.wish("moonrabbit", 700, 800, "grow", top=140, joy=1)
    k = l.wish("starling", 780, 560, "carry", top=112, to=(1090, 330))
    l.prop("hook", 1090, 330, foot=300, room=60)
    k = l.wish("mooncat", 800, 340, "rain", top=112)
    l.prop("crystal_d", 890, 336, k, BEFORE, room=50)
    l.prop("crystal", 890, 338, k, AFTER)
    k = l.wish("astro", 1400, 340, "wind", top=126)
    l.prop("pole", 1480, 340, room=40)
    l.prop("flag_d", 1483, 266, k, BEFORE, foot=341)
    l.prop("flag", 1483, 266, k, AFTER, FLUTTER, .22, 1.1, foot=341)
    k = l.wish("mooncalf", 1480, 750, "snow", top=126)
    l.prop("drift", 1480, 760, k, AFTER, size=1.2, foot=690)
    l.wish("seed", 1080, 760, "giant", top=104, joy=5)
    l.busy.append((1080, 740, 150))
    l.prop("rocket", 110, 330, room=70)
    l.prop("dome", 180, 780, room=90)
    l.scatter(10, ((6, 50, lambda x, y, d: l.prop("globes", x, y, 99, AWAKE, SWAY, .03, d.uniform(.8, 1.0), .1)), (9, 46, lambda x, y, d: l.prop("crater", x, y, size=d.uniform(.45, .8), foot=200)), (9, 26, bits(l, "rubble", "fern"))))
    l.end()


for f in (green_hills, savanna, village, desert, mountain, island, city, moon):
    f()
file = Path(__file__).parent.parent / "data/lands.txt"
file.write_text("\n".join(OUT) + "\n")
print(f"{len(OUT)} lines")
