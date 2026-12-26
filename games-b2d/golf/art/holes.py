"""The 36 holes. art/make.py calls `write`, which makes data/holes.txt from them.

x goes right and y goes down, in units of the world. A lane is about 170 wide, the ball has a radius of 14, and the
cup 21. Each hole has one idea, a safe way, and a short way that needs courage.
"""
import math
from multiprocessing import get_context
from pathlib import Path

import numpy as np

from geom import (area, blob, box, circle, contour, corners_back, inside, join, outlines, oval, path, poly, rect, ring, smooth_loop, soften, thin, triangles, turned)

Q = 0.8  # The camera looks from above at an angle: heights of the ground are drawn at this part of their size.
SAND, ICE, WATER, BOOST, BELT, PLANK = 1, 2, 3, 4, 5, 6
HOLES = []


class Hole:
    def __init__(self, theme, name, par, tee, cup, *forms, round_=24, deck=0, aim=None):
        self.theme, self.name, self.par, self.tee, self.cup, self.round, self.deck, self.aim = theme, name, par, tee, cup, round_, deck, aim
        self.forms, self.cuts, self.isles, self.lines, self.zones, self.keep, self.links = list(forms), [], [], [], [], [], []
        HOLES.append(self)

    def cut(self, *points):
        """Take a piece away at the outside, such as a corner: a bank for the ball."""
        self.cuts.append(poly(points))
        return self

    def isle(self, kind, form, at, low=0):
        """An island in the lane. `at` is a point in it. A ball in the air flies over a low one."""
        self.isles.append((kind, form, at, low))
        return self

    def zone(self, kind, points, a=0.0, b=0.0, skin=0, dx=0, dy=0, period=0, phase=0):
        self.zones.append((kind, points, a, b, skin, dx, dy, period, phase))
        return self

    def add(self, *words):
        self.lines.append(" ".join(f"{w:.2f}".rstrip("0").rstrip(".") if isinstance(w, float) else str(w) for w in words))
        return self

    def hill(self, x, y, r, h):
        return self.add("hill", x, y, r, h)

    def tier(self, x, y, r0, r1, h):
        return self.add("tier", x, y, r0, r1, h)

    def ramp(self, x0, y0, x1, y1, half, h, flat):
        """The ground goes up from the first point to the second, and stays high for `flat` more units."""
        return self.add("ramp", x0, y0, x1, y1, half, h, flat)

    def kick(self, x0, y0, x1, y1, half, h, land):
        """A ramp that ends in the air. `land` is where a good shot comes down."""
        self.links.append((x0, y0, *land))
        return self.add("kick", x0, y0, x1, y1, half, h)

    def link(self, *p):
        self.links.append(p)
        return self

    def bump(self, x, y, r, skin=0):
        return self.add("bump", x, y, r, skin)

    def post(self, x, y, r, skin=0):
        self.keep.append((x, y, r + 10))
        return self.add("post", x, y, r, skin)

    def spin(self, x, y, inner, long, r, turns, arms, skin=0, phase=0.0):
        """Arms that turn. `turns` is in radians for one second."""
        return self.add("spin", x, y, inner, long, r, turns, arms, skin, phase)

    def slide(self, x, y, hx, hy, dx, dy, r, period, phase=0.0, skin=0):
        """A thing between (x-hx, y-hy) and (x+hx, y+hy) that goes from side to side by (dx, dy)."""
        return self.add("slide", x, y, hx, hy, dx, dy, r, period, phase, skin)

    def gate(self, x0, y0, x1, y1, r, period, shut, phase=0.0, skin=0):
        return self.add("gate", x0, y0, x1, y1, r, period, shut, phase, skin)

    def mill(self, x, y, wide, turns, phase=0.0, skin=0):
        """A windmill over the lane: a door in the middle, and a blade that shuts it."""
        d = 30
        self.cuts.append(rect(x - wide, y - 50, x - d, y + 50))
        self.cuts.append(rect(x + d, y - 50, x + wide, y + 50))
        return self.add("mill", x, y + 50, d, turns, phase, skin)

    def pipe(self, x0, y0, r, x1, y1, angle, speed, time, skin=0):
        """In at one place and out at another. A speed below 0 keeps this part of the speed of the ball."""
        self.links.append((x0, y0, x1, y1))
        return self.add("pipe", x0, y0, r, x1, y1, angle, speed, time, skin)

    def cannon(self, x0, y0, r, x1, y1, angle, keep, time, skin=0):
        self.links.append((x0, y0, x1, y1))
        return self.add("cannon", x0, y0, r, x1, y1, angle, keep, time, skin)

    def mole(self, x, y, r, period, up, phase, skin=0):
        return self.add("mole", x, y, r, period, up, phase, skin)

    def loop(self, x, y, way, r, half):
        self.links.append((x, y, x + way * 70, y))
        return self.add("ring", x, y, way, r, half)

    def magnet(self, x, y, r, force, period=0.0, phase=0.0, skin=0):
        return self.add("magnet", x, y, r, force, period, phase, skin)

    def swirl(self, x, y, r0, r1, speed):
        return self.add("swirl", x, y, r0, r1, speed)

    def jelly(self, x, y, r, up, land):
        self.links.append((x, y, *land))
        return self.add("jelly", x, y, r, up)

    def tilt(self, force, period, angle, phase=0.0):
        return self.add("tilt", force, period, angle, phase)


# ------------------------------------------------------------------------------------------------ Windmill Garden

Hole(0, "First Bloom", 3, (120, 640), (790, 120), path([(120, 640), (120, 120), (780, 120)], 85)) \
    .cut((30, 30), (190, 30), (30, 190)).isle("bed", circle(470, 120, 34), (470, 120))

Hole(0, "Over the Hill", 2, (120, 310), (980, 310), rect(40, 200, 1070, 420), path([(330, 330), (330, 610), (800, 610), (800, 330)], 68, False)) \
    .cut((255, 545), (255, 690), (400, 690)).cut((875, 545), (875, 690), (730, 690)).hill(565, 310, 150, 54)

Hole(0, "The Old Mill", 3, (450, 860), (450, 110), path([(450, 850), (450, 110)], 85), path([(450, 740), (160, 740), (160, 210), (450, 210)], 70, False)) \
    .cut((85, 670), (85, 815), (230, 815)).cut((85, 285), (85, 135), (235, 135)).mill(450, 470, 90, 1.15)

Hole(0, "Duck Pond", 3, (130, 350), (880, 350), rect(40, 60, 970, 640), round_=90) \
    .zone(WATER, blob(505, 350, 270, 165, 4, 0.1, 11)).zone(PLANK, box(190, 316, 820, 384), 0.0).post(505, 112, 20, 0).post(505, 590, 20, 0)

Hole(0, "Mole Town", 3, (120, 310), (890, 310), rect(40, 60, 980, 560), round_=60) \
    .isle("bed", circle(505, 130, 40), (505, 130)).isle("bed", circle(505, 490, 40), (505, 490)) \
    .mole(300, 200, 27, 3.2, 1.5, 0.0).mole(300, 420, 27, 3.2, 1.5, 0.5).mole(420, 310, 27, 3.2, 1.5, 0.25).mole(600, 310, 27, 3.2, 1.5, 0.75).mole(720, 200, 27, 3.2, 1.5, 0.4).mole(720, 420, 27, 3.2, 1.5, 0.9)

Hole(0, "Snail Mail", 3, (130, 540), (840, 540), path([(130, 540), (130, 130), (480, 130), (480, 540), (830, 540)], 85), rect(200, 508, 400, 572)) \
    .cut((35, 35), (170, 35), (35, 170)).cut((575, 35), (440, 35), (575, 170)) \
    .slide(302, 130, 0, 0, 0, 52, 26, 5.2, 0.0, 0).slide(425, 540, 0, 0, 0, 58, 26, 4.2, 0.0, 0).slide(480, 330, 0, 0, 50, 0, 26, 4.6, 0.3, 0)

Hole(0, "Rabbit Holes", 2, (400, 660), (170, 170), rect(40, 430, 780, 740), rect(40, 40, 780, 300), rect(610, 280, 780, 450), round_=40) \
    .cut((30, 30), (30, 120), (120, 30)).pipe(130, 480, 25, 650, 110, 2.6, 190, 0.8).pipe(290, 480, 16, 330, 170, 3.14159, 232, 0.8).pipe(460, 480, 25, 480, 240, 0.0, 170, 0.8) \
    .zone(SAND, blob(560, 215, 60, 36, 3)).mole(345, 570, 25, 3.2, 1.7, 0.0)

Hole(0, "Toadstool Ring", 3, (430, 710), (430, 130), poly([(310, 800), (550, 800), (800, 500), (800, 230), (590, 40), (270, 40), (60, 230), (60, 500)]), round_=30) \
    .bump(430, 290, 36).bump(300, 390, 30).bump(560, 390, 30).bump(225, 230, 28).bump(635, 230, 28).bump(430, 500, 30)

Hole(0, "Twin Mills", 4, (450, 950), (450, 170), rect(170, 60, 730, 1040), round_=40) \
    .cut((160, 50), (290, 50), (160, 180)).cut((740, 50), (610, 50), (740, 180)) \
    .isle("hedge", join(rect(338, 430, 392, 715), rect(508, 430, 562, 715), rect(385, 505, 515, 560)), (375, 600), 1) \
    .cut((160, 645), (225, 645), (160, 750)).cut((345, 645), (285, 645), (345, 712)).cut((740, 645), (675, 645), (740, 750)).cut((555, 645), (615, 645), (555, 712)) \
    .mill(255, 600, 88, 1.1, 0.0, 1).mill(645, 600, 88, -0.8, 0.3, 0).kick(450, 672, 450, 573, 57, 22, (450, 340)).hill(450, 170, 130, -34)

# ------------------------------------------------------------------------------------------------ Pirate Bay

Hole(1, "Low Tide", 3, (130, 600), (770, 130), path([(130, 590), (130, 400), (480, 400), (480, 140), (790, 140)], 85)) \
    .cut((35, 305), (35, 430), (160, 305)).cut((575, 495), (575, 265), (345, 495)).cut((385, 45), (540, 45), (385, 200)) \
    .zone(SAND, blob(215, 462, 60, 22, 2)).zone(SAND, blob(416, 270, 20, 46, 5)).zone(SAND, blob(650, 200, 60, 22, 7)).post(330, 442, 18, 1).zone(BOOST, box(220, 312, 290, 396), 0.0, 520).hill(770, 130, 70, -8)

Hole(1, "Fire", 2, (120, 610), (900, 150), rect(40, 430, 370, 697), path([(200, 625), (900, 625), (900, 200)], 72, False), rect(760, 50, 1030, 330), round_=30) \
    .cut((980, 700), (980, 560), (840, 700)).cannon(300, 500, 28, 810, 270, -0.93, 0.42, 1.15).hill(900, 150, 80, 16).zone(SAND, blob(560, 650, 70, 30, 3)).post(700, 600, 20, 1)

Hole(1, "The Current", 3, (120, 340), (930, 340), rect(40, 100, 1020, 580), round_=50) \
    .zone(BELT, box(400, 100, 640, 480), 1.5708, 210, 1).zone(WATER, box(400, 480, 640, 580)).zone(PLANK, box(385, 150, 655, 206), 0.0).post(780, 340, 22, 2).post(250, 200, 20, 1)

Hole(1, "Rolling Deck", 3, (130, 330), (870, 330), poly([(50, 160), (700, 130), (980, 330), (700, 530), (50, 500)]), round_=26, deck=1) \
    .tilt(140, 6.0, 1.5708).post(360, 330, 27, 3).post(640, 330, 27, 3).post(500, 225, 20, 2).post(500, 435, 20, 2).post(770, 400, 18, 2)

Hole(1, "The Octopus", 3, (480, 790), (480, 120), circle(480, 455, 385), round_=20) \
    .isle("octopus", circle(480, 455, 120), (480, 455)).spin(480, 455, 110, 262, 17, 0.62, 3, 1)

Hole(1, "Crab Walk", 3, (310, 850), (310, 130), rect(50, 50, 570, 930), round_=60) \
    .slide(310, 690, 22, 0, 165, 0, 24, 5.0, 0.0, 1).slide(310, 520, 22, 0, 165, 0, 24, 4.0, 0.35, 1).slide(310, 350, 22, 0, 165, 0, 24, 3.2, 0.7, 1) \
    .zone(SAND, blob(150, 600, 62, 34, 4)).zone(SAND, blob(470, 430, 62, 34, 6)).post(200, 250, 20, 2).post(420, 250, 20, 2)

Hole(1, "Leap of Faith", 3, (120, 325), (960, 325), rect(40, 230, 680, 420), rect(660, 190, 1050, 460), path([(210, 340), (210, 640), (860, 640), (860, 400)], 68, False), round_=26) \
    .cut((135, 575), (135, 715), (275, 715)).cut((935, 575), (935, 715), (795, 715)) \
    .zone(WATER, box(440, 230, 640, 420)).kick(330, 325, 425, 325, 95, 34, (730, 325))

Hole(1, "Whirlpool", 2, (120, 690), (140, 130), circle(560, 410, 300), rect(40, 600, 560, 710), rect(40, 60, 560, 210), round_=16) \
    .swirl(560, 410, 110, 255, 320).zone(WATER, oval(560, 410, 92, 92)).zone(BOOST, box(440, 60, 520, 210), math.pi, 420).hill(140, 130, 80, -12)

Hole(1, "Broadside", 3, (110, 370), (980, 450), rect(40, 190, 570, 560), rect(800, 150, 1080, 590), rect(560, 250, 810, 490), round_=30, deck=1) \
    .zone(WATER, box(578, 240, 792, 500)).zone(PLANK, box(560, 338, 810, 402), 0.0).tilt(80, 6.0, 1.5708).cannon(480, 260, 24, 880, 250, 1.1071, 0.5, 1.1) \
    .post(300, 370, 27, 3).post(900, 370, 22, 3).post(440, 480, 20, 2)

# ------------------------------------------------------------------------------------------------ Moon Base

Hole(2, "Small Step", 2, (110, 300), (960, 300), rect(40, 80, 1050, 520), round_=70) \
    .hill(330, 230, 115, -46).hill(560, 390, 125, -50).hill(770, 220, 110, -44).post(450, 180, 22, 4).post(700, 470, 20, 4)

Hole(2, "Portal Pair", 3, (120, 620), (985, 107), rect(40, 380, 480, 690), rect(640, 40, 1080, 340), path([(400, 620), (850, 620), (850, 260)], 70, False), round_=40) \
    .cut((925, 700), (925, 560), (785, 700)).pipe(395, 463, 24, 720, 258, 0.0, -0.95, 0.3, 1).slide(860, 178, 0, 0, 55, 90, 27, 3.6, 0.0, 4)

Hole(2, "Magnet Lane", 3, (120, 330), (960, 330), rect(40, 190, 1050, 470), round_=40) \
    .zone(WATER, blob(380, 235, 75, 30, 3)).zone(WATER, blob(660, 425, 75, 30, 4)).magnet(380, 180, 230, 420, 0.0, 0.0).magnet(660, 480, 230, 420, 0.0, 0.0)

Hole(2, "Rover Road", 3, (500, 850), (500, 140), rect(410, 280, 590, 930), rect(140, 50, 860, 320), round_=40) \
    .slide(500, 225, 40, 0, 230, 0, 27, 6.0, 0.0, 2).hill(500, 560, 88, 36).post(260, 130, 20, 4).post(740, 130, 20, 4)

Hole(2, "Long Jump", 4, (120, 400), (1060, 400), rect(40, 310, 850, 490), rect(820, 270, 1150, 530), path([(200, 380), (200, 120), (950, 120), (950, 330)], 66, False), round_=28) \
    .cut((125, 190), (125, 45), (270, 45)).cut((1025, 190), (1025, 45), (880, 45)).zone(WATER, box(450, 310, 690, 490)).kick(330, 400, 432, 400, 90, 34, (860, 400))

Hole(2, "Airlock", 3, (110, 330), (990, 330), rect(40, 230, 1080, 430), round_=26) \
    .gate(330, 230, 330, 430, 13, 4.0, 0.5, 0.0, 0).gate(560, 230, 560, 430, 13, 4.0, 0.5, 0.86, 0).gate(790, 230, 790, 430, 13, 4.0, 0.5, 0.70, 0)

Hole(2, "Orbit", 3, (500, 830), (500, 130), circle(500, 470, 410), round_=10) \
    .isle("planet", circle(500, 470, 88), (500, 470)).magnet(500, 470, 380, 190, 0.0, 0.0, 1).zone(WATER, blob(205, 420, 34, 50, 3))

Hole(2, "Loop Line", 2, (120, 440), (980, 395), rect(40, 350, 1100, 530), path([(320, 420), (320, 130), (860, 130), (860, 420)], 66, False), round_=28) \
    .cut((245, 200), (245, 55), (390, 55)).cut((935, 200), (935, 55), (790, 55)).isle("vent", rect(575, 340, 605, 540), (590, 440)).zone(BOOST, box(400, 385, 490, 495), 0.0, 900).loop(548, 440, 1, 62, 90).hill(980, 395, 100, -22)

Hole(2, "Lift Off", 3, (120, 690), (330, 180), path([(120, 690), (900, 690), (900, 180), (330, 180)], 88), round_=30) \
    .cut((1000, 640), (1000, 790), (850, 790)).cut((1000, 220), (1000, 80), (850, 80)).cannon(250, 640, 20, 640, 150, 3.0, 0.45, 1.5, 1).spin(560, 690, 0, 66, 11, 1.5, 2, 2) \
    .gate(812, 430, 988, 430, 13, 3.4, 0.5, 0.0, 0).hill(330, 180, 70, 16)

# ------------------------------------------------------------------------------------------------ Sweet Shop

Hole(3, "Jelly Jump", 3, (120, 330), (930, 330), rect(40, 220, 1020, 440), path([(240, 350), (240, 640), (770, 640), (770, 350)], 68, False), round_=26) \
    .cut((165, 575), (165, 715), (305, 715)).cut((845, 575), (845, 715), (705, 715)).isle("wafer", rect(490, 200, 530, 450), (510, 330), 1) \
    .jelly(400, 280, 32, 330, (640, 330)).jelly(400, 380, 32, 330, (640, 330))

Hole(3, "Candy Belts", 3, (120, 330), (930, 330), rect(40, 110, 1020, 550), round_=40) \
    .zone(BELT, box(260, 110, 370, 550), 1.5708, 230).zone(BELT, box(470, 110, 580, 550), -1.5708, 230).zone(BELT, box(680, 110, 790, 550), 1.5708, 230).post(425, 330, 20, 5).post(635, 330, 20, 5)

Hole(3, "Chocolate River", 3, (120, 330), (930, 330), rect(40, 90, 1020, 570), round_=50) \
    .zone(WATER, box(430, 90, 610, 570)).zone(PLANK, box(416, 262, 624, 408), 0.0, 0.0, 1, 0, 95, 6.0, 0.0).zone(PLANK, box(416, 100, 624, 178), 0.0)

Hole(3, "Gumball Rush", 4, (430, 800), (430, 130), poly([(330, 890), (530, 890), (780, 560), (780, 40), (80, 40), (80, 560)]), round_=40) \
    .ramp(430, 700, 430, 230, 500, 60, 300).bump(270, 330, 34, 1).bump(430, 260, 34, 1).bump(590, 330, 34, 1).bump(350, 450, 30, 1).bump(510, 450, 30, 1).bump(190, 180, 28, 1).bump(670, 180, 28, 1)

Hole(3, "The Doughnut", 2, (480, 760), (480, 120), circle(480, 440, 400), round_=10) \
    .zone(WATER, oval(480, 440, 215, 215)).zone(PLANK, box(450, 205, 510, 675), 1.5708).zone(ICE, [(480 + math.cos(a) * r, 440 + math.sin(a) * r) for r, a0, a1 in ((395, 1.95, 4.3), (232, 4.3, 1.95)) for a in np.linspace(a0, a1, 18)]) \
    .zone(SAND, blob(790, 440, 40, 75, 4)).zone(SAND, blob(690, 240, 42, 42, 6)).zone(SAND, blob(690, 640, 42, 42, 9))

Hole(3, "Rolling Pins", 4, (120, 330), (960, 330), rect(40, 200, 1050, 460), round_=40) \
    .slide(380, 330, 0, 48, 105, 0, 21, 5.4, 0.0, 3).slide(690, 330, 0, 48, 105, 0, 21, 4.6, 0.4, 3).zone(SAND, blob(535, 230, 52, 22, 3)).zone(SAND, blob(535, 430, 52, 22, 5))

Hole(3, "Candy Cane Slalom", 3, (410, 900), (410, 110), rect(200, 30, 620, 980), round_=40) \
    .isle("cane", poly(turned(285, 700, 200, 26, 18)), (285, 700)).isle("cane", poly(turned(535, 570, 200, 26, -18)), (535, 570)) \
    .isle("cane", poly(turned(285, 430, 200, 26, 18)), (285, 430)).isle("cane", poly(turned(535, 290, 200, 26, -18)), (535, 290))

Hole(3, "Swiss Roll", 3, (110, 640), (430, 420), path([(110, 640), (110, 110), (700, 110), (700, 640), (380, 640), (380, 400)], 78), round_=28) \
    .cut((20, 20), (170, 20), (20, 170)).cut((790, 20), (640, 20), (790, 170)).cut((790, 730), (640, 730), (790, 580)).cut((290, 730), (440, 730), (290, 580)) \
    .zone(BOOST, box(300, 45, 390, 175), 0.0, 800).zone(BOOST, box(635, 300, 765, 390), 1.5708, 800).isle("wafer", rect(180, 330, 310, 560), (245, 500), 1).jelly(110, 440, 30, 330, (380, 470))

Hole(3, "The Big Cake", 3, (500, 900), (500, 440), circle(500, 440, 380), rect(410, 740, 590, 980), round_=30) \
    .tier(500, 440, 215, 285, 42).tier(500, 440, 85, 150, 40).post(390, 390, 13, 6).post(610, 390, 13, 6).post(440, 545, 13, 6).post(560, 545, 13, 6).zone(SAND, blob(220, 560, 50, 34, 3)).zone(SAND, blob(780, 560, 50, 34, 5))


# ------------------------------------------------------------------------------------------------ what stands around

# name: half width, height, room around its foot, how often, how near to the lane it can be
PROPS = [
    {"tree": (62, 158, 52, 5, 60), "poplar": (30, 168, 34, 4, 50), "bush": (40, 46, 40, 6, 36), "tulips": (28, 40, 30, 7, 30), "daisies": (30, 26, 32, 8, 28), "sunflower": (24, 88, 26, 3, 34), "rock": (30, 32, 34, 3, 32),
     "beehive": (28, 60, 34, 1, 44), "can": (30, 40, 34, 1, 40), "gnome": (20, 58, 28, 1, 36), "tuft": (16, 16, 18, 10, 26)},
    {"palm": (74, 172, 54, 6, 60), "fern": (42, 44, 40, 5, 36), "rock1": (38, 44, 42, 4, 40), "shell": (16, 20, 20, 5, 28), "starfish": (16, 14, 20, 5, 28), "barrel": (22, 48, 28, 2, 34), "crate": (28, 50, 34, 2, 36),
     "chest": (34, 46, 40, 1, 40), "anchor": (30, 64, 36, 1, 40), "reed": (22, 56, 24, 4, 32)},
    {"dome": (78, 92, 82, 2, 70), "dish": (46, 96, 48, 2, 56), "crystal": (34, 66, 38, 5, 40), "crystal2": (30, 50, 34, 5, 38), "moonrock": (36, 36, 40, 5, 38), "pebble": (16, 14, 20, 7, 26), "panel": (48, 58, 48, 2, 50), "flagpole": (28, 90, 28, 1, 44),
     "lamp": (14, 74, 26, 3, 34), "probe": (34, 66, 40, 1, 46)},
    {"lolly": (34, 124, 36, 5, 44), "lolly2": (30, 104, 34, 5, 42), "floss": (52, 142, 48, 4, 56), "gumdrop": (30, 40, 34, 6, 34), "gumdrop2": (30, 40, 34, 6, 34), "cupcake": (34, 58, 38, 3, 40), "cone": (28, 78, 32, 2, 40), "cookie": (30, 40, 34, 3, 36),
     "sweet": (22, 20, 24, 7, 28), "house": (76, 132, 76, 1, 80), "macaron": (28, 40, 32, 3, 36)},
]
FANS = [["rabbit", "hedgehog", "cat", "duck", "bear"], ["parrot", "turtle", "seal", "pirate", "monkey"], ["alien", "robot", "spacecat", "blobby", "spaceman"], ["ginger", "gummy", "cherry", "marsh", "penguin"]]


def scatter(h, dist, box_, seed):
    """Put trees, flowers and people around a hole, so that nothing hides the lane."""
    rnd = np.random.default_rng(seed)
    x0, y0, x1, y1 = box_
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    zoom = min(1.45, 960 / (x1 - x0 + 110), 720 / ((y1 - y0) * Q + 240))
    # A wide screen shows more at both sides.
    wide, high = max(1280 / zoom / 2, (x1 - x0) / 2 + 330), max(720 / zoom / Q / 2, (y1 - y0) / 2 + 300)
    done, props, fans = [], [], []

    def free(x, y, w, up, room, near):
        if float(dist(np.array(x), np.array(y))) < near:
            return False
        xs = np.linspace(x - w, x + w, 5)
        for k in (0, 0.2, 0.4, 0.6, 0.8, 1.0):
            if dist(xs, np.full(5, y - up * k / Q)).min() < 14:
                return False
        return all(math.hypot(x - a, y - b) > room + c for a, b, c in done)

    names = FANS[h.theme]
    order = list(rnd.permutation(len(names))) * 2
    for k, i in enumerate(order[:7]):
        # Most of them stand at the cup and at the tee.
        ax, ay = (h.cup if k % 2 == 0 else h.tee) if k < 5 else (rnd.uniform(x0, x1), rnd.uniform(y0, y1))
        for t in range(260):
            r = 90 + t * 1.1
            a = rnd.uniform(0, math.tau)
            x, y = ax + math.cos(a) * r, ay + math.sin(a) * r
            if free(x, y, 30, 92, 34, 44) and float(dist(np.array(x), np.array(y))) < 120:
                done.append((x, y, 34))
                fans.append((names[i], x, y))
                break
    table = PROPS[h.theme]
    keys = list(table)
    weight = np.array([table[k][3] for k in keys], float)
    weight /= weight.sum()
    used = {}
    for t in range(2600):
        k = str(rnd.choice(keys, p=weight))
        w, up, room, often, near = table[k]
        x, y = cx + rnd.uniform(-wide, wide), cy + rnd.uniform(-high, high + 90)
        s = rnd.uniform(0.85, 1.15)
        if len(props) > 150 or h.deck:
            break
        if often == 1 and used.get(k, 0) >= 2:
            continue
        d = float(dist(np.array(x), np.array(y)))
        if h.theme == 1 and d > 150 + 26 * math.sin(x * 0.011) + 20 * math.sin(y * 0.013 + 1) - room * 0.7:
            continue  # the sea
        if free(x, y, w * s, up * s, room * s * 0.8, near + room * 0.35 * s):
            done.append((x, y, room * s * 0.8))
            props.append((k, x, y, s * (-1 if rnd.random() < 0.5 else 1), abs(s)))
            used[k] = used.get(k, 0) + 1
    return props, fans, (cx - wide, cy - high, cx + wide, cy + high)


# ------------------------------------------------------------------------------------------------ the file

def num(v):
    s = f"{v:.1f}"
    return s[:-2] if s.endswith(".0") else s


def fine(v):
    return f"{v:.2f}".rstrip("0").rstrip(".") or "0"


def mitres(p):
    """For each point, how far to go to be 1 unit away from both lines at it, to the outside of the floor."""
    out = []
    n = len(p)
    for i in range(n):
        a, b, c = p[i - 1], p[i], p[(i + 1) % n]
        u = ((b[0] - a[0]) / math.dist(a, b), (b[1] - a[1]) / math.dist(a, b))
        v = ((c[0] - b[0]) / math.dist(b, c), (c[1] - b[1]) / math.dist(b, c))
        # The floor is at one side of the way: `outlines` gives all loops in the same sense.
        m = (-(u[1] + v[1]), u[0] + v[0])
        k = max((m[0] * -u[1] + m[1] * u[0]), 0.35)
        out.append((m[0] / k, m[1] / k))
    return out


def write_hole(h, n, out):
    solid = join(*h.forms)
    cuts = h.cuts + [f for _, f, _, _ in h.isles]

    def floor(x, y):
        d = solid(x, y)
        for c in cuts:
            d = np.maximum(d, -c(x, y))
        return d
    gx, gy = np.meshgrid(np.arange(-400, 1700, 10.0), np.arange(-400, 1600, 10.0))
    on = floor(gx, gy) < 0
    x0, x1, y0, y1 = gx[on].min() - 5, gx[on].max() + 5, gy[on].min() - 5, gy[on].max() + 5
    loops = outlines(floor, (x0 - 40, y0 - 40, x1 + 40, y1 + 40), h.round)
    # Two points at nearly the same place would give a wall with a wild corner.
    loops = [[q for i, q in enumerate(p) if math.dist(q, p[i - 1]) > 1.0] for p in loops]
    loops.sort(key=lambda p: -abs(area(p)))
    # The floor has to be on the same side of all lines: the outer one goes round in one sense, islands in the other.
    outer = [p for i, p in enumerate(loops) if not any(inside(p[0], q) for j, q in enumerate(loops) if j != i)]
    inner = [p for p in loops if p not in outer]
    outer = [p if area(p) < 0 else p[::-1] for p in outer]
    inner = [p if area(p) > 0 else p[::-1] for p in inner]
    out.append(f"hole {h.theme} {n} {h.par} {h.name.replace(' ', '_')}")
    out.append("box " + " ".join(num(v) for v in (x0, y0, x1, y1)))
    out.append(f"tee {h.tee[0]} {h.tee[1]}")
    out.append(f"cup {h.cup[0]} {h.cup[1]}")
    out.append(f"deck {h.deck}")
    for p in outer + inner:
        island = p in inner
        kind, low = "none", 0
        if island:
            for k, _, at, lo in h.isles:
                if inside(at, p):
                    kind, low = k, lo
        m = mitres(p)
        # A ball in the air can fly over a line of a low island, also where the island touches the outer wall.
        lows = []
        for i, q in enumerate(p):
            mx, my = (q[0] + p[(i + 1) % len(p)][0]) / 2, (q[1] + p[(i + 1) % len(p)][1]) / 2
            lows.append(int(any(lo and abs(float(f(np.array(mx), np.array(my)))) < 8 for _, f, _, lo in h.isles)))
        out.append(f"loop {kind} {low} " + " ".join(f"{fine(q[0])} {fine(q[1])} {fine(a[0])} {fine(a[1])} {l}" for q, a, l in zip(p, m, lows)))
        if island and kind != "none":
            out.append("isle " + kind + " " + " ".join(num(v) for t in triangles(p) for q in t for v in q))
    # An island that touches the outer wall has no line of its own. It gets a top that lies over both walls.
    for k, f, at, lo in h.isles:
        if any(inside(at, p) for p in inner):
            continue
        for p in outlines(lambda x, y, f=f: np.maximum(f(x, y) - 1, solid(x, y) - 15), (x0 - 40, y0 - 40, x1 + 40, y1 + 40), 5):
            p = p if area(p) < 0 else p[::-1]
            out.append(f"cover {k} " + " ".join(f"{num(x)} {num(y)}" for x, y in p))
            out.append("lid " + " ".join(num(v) for t in triangles(p) for q in t for v in q))
    for p in outer:
        mine = [q for q in inner if inside(q[0], p)]
        out.append("floor " + " ".join(num(v) for t in triangles(p, mine) for q in t for v in q))
    for kind, pts, a, b, skin, dx, dy, period, phase in h.zones:
        out.append(f"zone {kind} {fine(a)} {fine(b)} {skin} {dx} {dy} {fine(period)} {fine(phase)} " + " ".join(f"{num(x)} {num(y)}" for x, y in pts))
        # What a player sees of it: only the part on the floor. A raft moves, so it keeps its form.
        form = poly(pts)
        if period <= 0:
            form = lambda x, y, z=form: np.maximum(z(x, y), floor(x, y) - 3)
        zx, zy = [q[0] for q in pts], [q[1] for q in pts]
        for p in outlines(form, (min(zx) - 12, min(zy) - 12, max(zx) + 12, max(zy) + 12), 3):
            if abs(area(p)) < 300:
                continue
            p = p if area(p) < 0 else p[::-1]
            out.append("edge " + " ".join(f"{num(x)} {num(y)}" for x, y in p))
            out.append("mesh " + " ".join(num(v) for t in triangles(p) for q in t for v in q))
    out.extend(h.lines)
    for q in h.links:
        out.append("link " + " ".join(num(v) for v in q))
    # The ground around the hole: soft lines at some distance from the lane.
    solid_far = join(*h.forms)
    props, fans, far = scatter(h, solid_far, (x0, y0, x1, y1), 100 * h.theme + n)

    def wave(x, y):
        return 26 * np.sin(x * 0.011) + 20 * np.sin(y * 0.013 + 1) + 8 * np.sin(x * 0.031 + y * 0.023)
    levels = [(62, 0.35), (0, 0)][:1] if h.theme in (0, 2) else [] if h.deck else [(222, 1), (172, 1), (150, 1)] if h.theme == 1 else [(80, 0.5)]
    for k, (level, rough) in enumerate(levels):
        s = 12.0
        bx = (x0 - 330, y0 - 330, x1 + 330, y1 + 330)
        ax, ay = np.meshgrid(np.arange(bx[0], bx[2], s), np.arange(bx[1], bx[3], s))
        d = solid_far(ax, ay) - level - rough * wave(ax, ay)
        for p in contour(d, bx[0], bx[1], s):
            if len(p) < 12 or abs(area(p)) < 9000:
                continue
            p = thin(p, 1.2)
            if area(p) > 0:
                p = p[::-1]
            try:
                t = triangles(p)
            except (SystemExit, TypeError):
                continue
            out.append(f"area {k} " + " ".join(f"{num(x)} {num(y)}" for x, y in p))
            out.append(f"fill {k} " + " ".join(num(v) for q in t for w in q for v in w))
            break
    out.append("far " + " ".join(num(v) for v in far))
    for k, x, y, sx, sy in sorted(props, key=lambda p: p[2]):
        out.append(f"prop {k} {num(x)} {num(y)} {fine(sx)} {fine(sy)}")
    for k, x, y in fans:
        out.append(f"fan {k} {num(x)} {num(y)}")
    out.append("end")


def one(i):
    out = []
    write_hole(HOLES[i], sum(h.theme == HOLES[i].theme for h in HOLES[:i]), out)
    return "\n".join(out) + "\n"


def write(to: Path):
    with get_context("fork").Pool() as pool:
        to.write_text("".join(pool.map(one, range(len(HOLES)), 1)))


if __name__ == "__main__":
    write(Path(__file__).parent.parent / "data/holes.txt")
