#!/usr/bin/env python3
"""Draw the avatars of the profiles: 25 for adults and 25 for children.

Each avatar has 32 by 32 pixels. The sheet has 10 columns, and its order is the
order of AVATARS in packages/romakase-ui/app/avatars.hpp.

Usage: scripts/make-avatars.py [SHEET.png]
Without a name, it writes packages/romakase-theme/art/scenes/avatars.webp with
`magick` and prints the list for avatars.hpp.
"""
import struct
import subprocess
import sys
import tempfile
import zlib
from pathlib import Path

N, COLS = 32, 10
INK, WHITE, BLUSH = "#12131f", "#fbf7ee", "#f08a86"
SKIN = ["#f7d3b0", "#e8b48a", "#c98a5c", "#9a6240", "#6b4230"]


def rgb(c):
    return tuple(int(c[i:i + 2], 16) for i in (1, 3, 5))


class Art:
    """A canvas with an axis in the middle. The names with M draw both sides."""

    def __init__(self):
        self.px = {}

    def fill(self, inside, c, shade=True):
        base, dark, light = rgb(c), None, None
        dark = tuple(int(v * 0.78) for v in base)
        light = tuple(int(v + (255 - v) * 0.28) for v in base)
        cells = {(x, y) for y in range(N) for x in range(N) if inside(x + .5, y + .5)}
        for x, y in cells:
            v = base
            if shade:
                if (x + 1, y + 2) not in cells or (x + 2, y + 1) not in cells:
                    v = dark
                elif (x - 2, y - 1) not in cells and (x - 1, y - 2) not in cells:
                    v = light
            self.px[x, y] = v

    def E(self, cx, cy, rx, ry, c, shade=True):
        self.fill(lambda x, y: ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1, c, shade)

    def ME(self, cx, cy, rx, ry, c, shade=True):
        self.E(cx, cy, rx, ry, c, shade)
        self.E(N - cx, cy, rx, ry, c, shade)

    def P(self, pts, c, shade=True):
        def inside(x, y):
            hit, j = False, len(pts) - 1
            for i, (xi, yi) in enumerate(pts):
                xj, yj = pts[j]
                if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi) + xi:
                    hit = not hit
                j = i
            return hit
        self.fill(inside, c, shade)

    def MP(self, pts, c, shade=True):
        self.P(pts, c, shade)
        self.P([(N - x, y) for x, y in pts], c, shade)

    def R(self, x0, y0, x1, y1, c):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                if 0 <= x < N and 0 <= y < N:
                    self.px[x, y] = rgb(c)

    def MR(self, x0, y0, x1, y1, c):
        self.R(x0, y0, x1, y1, c)
        self.R(N - 1 - x1, y0, N - 1 - x0, y1, c)

    def eyes(self, x=10, y=15, h=3, c=INK, white=False):
        if white:
            self.MR(x - 1, y - 1, x + 2, y + h, WHITE)
        self.MR(x, y, x + 1, y + h - 1, c)
        if h > 1:
            self.R(x, y, x, y, WHITE)
            self.R(N - 2 - x, y, N - 2 - x, y, WHITE)

    def smile(self, y=22, w=2, c=INK):
        self.R(16 - w, y, 15 + w, y, c)
        self.MR(15 - w, y - 1, 15 - w, y - 1, c)

    def blush(self, x=7, y=20, c=BLUSH):
        self.MR(x, y, x + 1, y, c)

    def person(self, skin, shirt, y=17, rx=8, ry=9):
        self.E(16, 33, 13, 7, shirt)
        self.R(13, 24, 18, 27, skin)
        self.ME(16 - rx, y + 1, 2, 2.6, skin)
        self.E(16, y, rx, ry, skin)

    def outline(self):
        ink = rgb(INK)
        edge = {(x + dx, y + dy) for x, y in self.px for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))}
        for x, y in edge - set(self.px):
            if 0 <= x < N and 0 <= y < N:
                self.px[x, y] = ink


# --- For adults ---------------------------------------------------------------

def chef(a):
    a.person(SKIN[0], WHITE)
    a.MR(7, 13, 8, 18, INK)
    a.R(8, 4, 23, 11, WHITE); a.R(7, 9, 24, 12, "#3d6fe0"); a.E(16, 10.5, 2.4, 2.4, "#ff6b4a", False)
    a.eyes(11, 16, 2); a.R(10, 14, 12, 14, INK); a.R(19, 14, 21, 14, INK); a.smile(22, 2)
    a.P([(16, 32), (10, 26), (13, 25), (16, 29)], "#3d6fe0", False)

def samurai(a):
    a.MP([(9, 12), (2, 9), (4, 22), (9, 22)], "#a8232c")
    a.person(SKIN[1], "#3a3f5c")
    a.E(16, 11, 11, 8, "#a8232c"); a.R(5, 12, 26, 13, "#f2b632")
    a.P([(16, 8), (6, 0), (9, 7), (13, 11), (19, 11), (23, 7), (26, 0)], "#f2b632")
    a.eyes(11, 16, 2); a.MR(9, 14, 13, 14, INK)
    a.P([(9, 20), (23, 20), (21, 27), (16, 25), (11, 27)], "#5d1620"); a.R(12, 22, 19, 22, WHITE)

def ninja(a):
    a.P([(23, 9), (31, 5), (29, 10), (31, 14), (24, 13)], "#d8344a")
    a.E(16, 33, 13, 7, "#232842"); a.E(16, 16, 10, 11, "#2d3454")
    a.R(6, 9, 25, 11, "#d8344a"); a.R(8, 14, 23, 19, SKIN[1])
    a.eyes(11, 15, 3); a.MR(9, 14, 12, 14, INK)

def maiko(a):
    a.person("#fbeee2", "#d8344a")
    a.E(16, 7, 8, 6, "#1d1a2c"); a.ME(7, 13, 4, 6, "#1d1a2c"); a.P([(8, 12), (16, 7), (24, 12), (24, 9), (16, 4), (8, 9)], "#1d1a2c", False)
    a.E(24, 7, 3, 3, "#ff8fae"); a.R(24, 7, 24, 7, "#f2b632"); a.E(26, 12, 2, 2, "#ff8fae"); a.R(8, 3, 10, 4, "#f2b632")
    a.eyes(11, 17, 2); a.MR(10, 16, 10, 16, "#d8344a"); a.R(15, 22, 16, 23, "#d8344a")
    a.P([(16, 32), (9, 26), (12, 25), (16, 29), (20, 25), (23, 26)], WHITE, False)

def oni(a):
    a.MP([(8, 9), (5, 0), (13, 7)], "#f2d9a0")
    a.E(16, 18, 12, 12, "#d6302f"); a.P([(5, 12), (10, 7), (13, 9), (16, 6), (19, 9), (22, 7), (27, 12), (22, 11), (16, 12), (10, 11)], "#2a1a2e")
    a.MP([(7, 13), (14, 16), (13, 18), (7, 16)], "#7a1420", False); a.eyes(10, 17, 2, INK, True)
    a.E(16, 20.5, 3, 2, "#f0564c"); a.R(9, 24, 22, 26, "#4a0d18"); a.MP([(10, 28), (10, 22), (13, 26)], WHITE, False); a.R(14, 24, 17, 24, WHITE)

def kitsune(a):
    a.MP([(5, 15), (4, 1), (14, 9)], WHITE); a.MP([(7, 11), (6, 5), (11, 9)], "#d8344a", False)
    a.P([(4, 13), (16, 7), (28, 13), (24, 23), (16, 31), (8, 23)], WHITE)
    a.MP([(8, 16), (14, 18), (13, 20), (9, 18)], INK, False); a.MP([(7, 14), (12, 15), (8, 16)], "#d8344a", False)
    a.R(15, 8, 16, 13, "#d8344a"); a.R(14, 10, 17, 11, "#f2b632"); a.R(14, 27, 17, 28, INK); a.MR(7, 21, 11, 21, "#d8344a"); a.MR(9, 23, 12, 23, "#d8344a")

def daruma(a):
    a.E(16, 17, 14, 14, "#d6302f"); a.E(16, 15, 10, 8, "#f7dfc0")
    a.MP([(7, 12), (14, 12), (14, 9), (9, 8)], INK, False); a.ME(11, 16, 3, 3, WHITE, False); a.R(10, 15, 11, 16, INK)
    a.R(15, 18, 16, 19, "#d99b78"); a.R(13, 21, 18, 21, INK); a.MR(8, 20, 9, 21, INK)
    a.MP([(10, 25), (13, 27), (11, 29)], "#f2b632", False); a.R(15, 25, 16, 29, "#f2b632")

def sumo(a):
    a.E(16, 34, 15, 9, SKIN[1]); a.ME(5, 19, 2, 3, SKIN[1]); a.E(16, 19, 11, 9.5, SKIN[1])
    a.E(16, 10.5, 9, 5, "#1d1a2c"); a.E(16, 5, 3.6, 3.4, "#1d1a2c"); a.R(13, 7, 18, 7, WHITE)
    a.eyes(10, 17, 2); a.MR(9, 15, 12, 15, INK); a.R(14, 23, 17, 23, INK); a.blush(7, 21); a.R(14, 25, 17, 25, "#c98a5c")

def astronaut(a):
    a.E(16, 34, 14, 8, "#d5dbe6"); a.ME(4, 16, 3, 4, "#8b95ab"); a.E(16, 15, 13, 13, "#eef1f6")
    a.E(16, 16, 10, 8.5, "#1b2a55"); a.P([(9, 13), (15, 9), (17, 9), (9, 17)], "#6fb7f2", False); a.R(20, 20, 22, 20, "#6fb7f2")
    a.R(11, 16, 11, 16, WHITE); a.R(19, 13, 19, 13, WHITE); a.R(16, 19, 16, 19, "#f2b632"); a.R(14, 29, 17, 31, "#ff6b4a")

def pirate(a):
    a.person(SKIN[1], "#3a3f5c"); a.P([(8, 19), (24, 19), (22, 28), (16, 31), (10, 28)], "#5a3423"); a.R(13, 22, 18, 22, "#f7d3b0")
    a.P([(2, 12), (6, 4), (16, 1), (26, 4), (30, 12), (16, 9)], "#1f2233"); a.P([(3, 12), (16, 9), (29, 12), (16, 11)], "#f2b632", False)
    a.E(16, 6, 2, 2, WHITE, False); a.R(15, 6, 15, 6, INK); a.R(17, 6, 17, 6, INK)
    a.R(11, 16, 12, 17, INK); a.R(18, 14, 22, 18, INK); a.P([(8, 11), (22, 14), (22, 15), (8, 12.5)], INK, False)

def viking(a):
    a.MP([(7, 11), (1, 8), (2, 1), (6, 6), (9, 7)], "#f2e2c0")
    a.person(SKIN[0], "#6b4a35"); a.P([(6, 17), (26, 17), (23, 29), (16, 32), (9, 29)], "#d9772b"); a.E(16, 17, 6.5, 4, SKIN[0], False)
    a.E(16, 10, 10, 7, "#8d96a8"); a.R(6, 11, 25, 13, "#5e677a"); a.R(15, 3, 16, 17, "#5e677a")
    a.eyes(10, 15, 2); a.R(13, 23, 18, 23, INK); a.P([(9, 21), (16, 19), (23, 21), (16, 22)], "#b85c1c", False)

def wizard(a):
    a.person(SKIN[0], "#4a3a9a"); a.P([(7, 18), (25, 18), (22, 28), (16, 32), (10, 28)], "#e6e9f0"); a.E(16, 17, 6.5, 3.5, SKIN[0], False)
    a.P([(4, 14), (13, 2), (21, 0), (19, 5), (28, 14)], "#4a3a9a"); a.E(16, 13.5, 14, 2.4, "#5f4cc0")
    a.R(12, 8, 13, 9, "#f2b632"); a.R(18, 6, 18, 7, "#f2b632"); a.R(20, 10, 21, 10, "#f2b632")
    a.eyes(11, 17, 2); a.P([(10, 21), (16, 20), (22, 21), (16, 23)], WHITE, False)

def knight(a):
    a.P([(15, 5), (17, 0), (25, 1), (28, 8), (22, 6), (17, 8)], "#d8344a")
    a.E(16, 34, 14, 7, "#7c879c"); a.P([(6, 9), (16, 4), (26, 9), (26, 21), (21, 29), (11, 29), (6, 21)], "#a9b3c6")
    a.R(8, 14, 23, 17, INK); a.R(15, 6, 16, 28, "#d9deea"); a.MR(11, 15, 12, 16, "#7fd4ff")
    a.MR(10, 21, 10, 25, INK); a.MR(12, 22, 12, 26, INK)

def detective(a):
    a.person(SKIN[1], "#b8895a"); a.MP([(16, 32), (5, 26), (8, 21), (12, 26)], "#9a6e42")
    a.P([(9, 10), (10, 3), (16, 2), (22, 3), (23, 10)], "#6e5138"); a.E(16, 11, 13, 2.6, "#8a6748"); a.R(9, 8, 22, 9, INK)
    a.eyes(11, 16, 2); a.ME(13.4, 21.4, 3, 1.6, "#4a2f20", False); a.MR(9, 20, 10, 20, "#4a2f20"); a.R(15, 24, 16, 24, INK)

def punk(a):
    a.person(SKIN[2], "#232842"); a.P([(8, 14), (9, 9), (16, 7), (23, 9), (24, 14), (21, 11), (11, 11)], "#4a2f20", False)
    a.P([(12, 12), (11, 5), (13, 1), (16, 0), (19, 1), (21, 5), (20, 12), (16, 14)], "#ff3d8b"); a.R(15, 2, 15, 10, "#ff9cc4"); a.R(18, 4, 18, 10, "#b81e5f"); a.eyes(11, 15, 3); a.MR(9, 13, 12, 13, INK); a.smile(22, 2); a.R(17, 19, 17, 19, "#f2e2c0"); a.MR(7, 20, 7, 21, "#f2b632")
    a.MR(9, 28, 10, 28, "#d5dbe6"); a.R(15, 29, 16, 29, "#d5dbe6")

def skull(a):
    a.E(16, 14, 13, 12, "#f1ead8"); a.R(10, 23, 21, 29, "#f1ead8"); a.ME(10.5, 15, 3.6, 4, INK, False); a.MR(10, 15, 11, 16, "#ff6b4a")
    a.P([(16, 18), (18.4, 22), (13.6, 22)], INK, False); a.MR(12, 26, 12, 29, INK); a.R(15, 26, 16, 29, INK); a.P([(20, 3), (22, 8), (19, 9), (21, 6)], "#b9ae95", False)

def wolf(a):
    a.MP([(5, 15), (4, 1), (14, 9)], "#66708a"); a.MP([(7, 11), (6, 5), (11, 9)], "#2d3454", False)
    a.P([(2, 19), (6, 9), (16, 6), (26, 9), (30, 19), (24, 25), (16, 31), (8, 25)], "#7c879c")
    a.P([(5, 21), (13, 17), (16, 12), (19, 17), (27, 21), (16, 31)], "#e6e9f0"); a.eyes(9, 15, 2, "#f2b632"); a.MR(10, 15, 10, 16, INK)
    a.MR(8, 13, 11, 13, INK); a.E(16, 23, 2.6, 1.8, INK, False); a.R(15, 25, 16, 27, INK); a.MR(12, 27, 15, 27, INK)

def lion(a):
    a.E(16, 16, 15, 15, "#b0561f"); a.ME(7, 7, 3, 3, "#e09a3a"); a.E(16, 17, 10, 10, "#f0b34a")
    a.E(16, 22, 5.5, 4.5, "#fbe3b4"); a.eyes(10, 14, 3); a.MR(9, 12, 12, 12, "#b0561f"); a.P([(13, 18), (19, 18), (16, 21)], "#6b2d1a", False)
    a.R(15, 21, 16, 23, "#6b2d1a"); a.MR(12, 24, 15, 24, "#6b2d1a")

def owl(a):
    a.MP([(5, 12), (4, 1), (13, 7)], "#6e4a32"); a.E(16, 18, 12, 13, "#8a6040"); a.E(16, 25, 7, 6, "#e0c096")
    a.MR(12, 24, 13, 24, "#8a6040"); a.R(15, 26, 16, 26, "#8a6040"); a.MR(11, 28, 12, 28, "#8a6040")
    a.ME(10.5, 13, 5.4, 5.4, "#f3e2c0"); a.ME(11, 13, 3.2, 3.2, "#f2b632", False); a.ME(11, 13, 1.7, 1.7, INK, False); a.P([(14, 16), (18, 16), (16, 21)], "#e8842a")

def raven(a):
    a.P([(15, 7), (11, 0), (17, 3), (22, 0), (20, 7)], "#363d66"); a.E(16, 31, 13, 9, "#2b3050"); a.E(16, 16, 12, 12, "#363d66")
    a.ME(10.5, 14, 3.4, 3.4, "#f2b632", False); a.ME(11, 14, 1.7, 1.7, INK, False); a.MP([(6, 10), (14, 12), (14, 10), (8, 7)], "#232842", False)
    a.P([(12, 17), (20, 17), (16, 27)], "#a9b3c6"); a.R(15, 18, 15, 22, "#5e677a"); a.MR(8, 27, 10, 27, "#4d5690"); a.MR(6, 29, 8, 29, "#4d5690")

def racer(a):
    a.E(16, 34, 13, 7, "#1f2233"); a.E(16, 16, 13, 14, "#ff6b4a"); a.R(14, 2, 17, 11, WHITE)
    a.P([(4, 13), (28, 13), (27, 22), (5, 22)], "#141a33"); a.P([(7, 14), (14, 14), (10, 20), (7, 20)], "#6fb7f2", False); a.P([(16, 14), (18, 14), (14, 20), (12, 20)], "#6fb7f2", False)
    a.R(12, 25, 19, 27, "#c23a1c"); a.MR(5, 24, 8, 24, WHITE)

def curly(a):
    for x, y in ((8, 9), (13, 5), (19, 5), (24, 9), (5, 15), (27, 15), (6, 21), (26, 21)):
        a.E(x, y, 5, 5, "#2e1a1a")
    a.person(SKIN[3], "#f2b632"); a.P([(8, 13), (16, 8), (24, 13), (24, 9), (16, 5), (8, 9)], "#2e1a1a", False)
    a.eyes(11, 16, 3); a.smile(23, 2, WHITE); a.MR(6, 21, 6, 23, "#f2e2c0")

def hijab(a):
    a.E(16, 33, 14, 8, "#1f8a84"); a.E(16, 16, 12, 14, "#2aa79f"); a.E(16, 17, 7.5, 9, SKIN[2])
    a.eyes(11, 16, 3); a.MR(10, 14, 12, 14, INK); a.smile(22, 2, "#7a2f28"); a.P([(8, 24), (16, 29), (26, 22), (24, 28), (14, 32)], "#46c4bb", False)

def beard(a):
    a.person(SKIN[0], "#4f8a5b"); a.P([(7, 16), (11, 20), (21, 20), (25, 16), (23, 26), (16, 30), (9, 26)], "#6b3f26")
    a.P([(7, 15), (8, 6), (16, 3), (25, 6), (25, 15), (22, 10), (10, 10)], "#6b3f26"); a.R(13, 22, 18, 22, "#f7d3b0")
    a.MR(9, 14, 13, 14, INK); a.MR(9, 14, 9, 18, INK); a.MR(13, 14, 13, 18, INK); a.MR(9, 18, 13, 18, INK); a.R(14, 15, 17, 15, INK); a.MR(11, 16, 11, 16, INK)

def granny(a):
    a.E(16, 6, 5, 4.6, "#d5d3e0"); a.E(16, 13, 11, 9, "#d5d3e0"); a.person(SKIN[1], "#8a5bb0"); a.P([(8, 14), (12, 9), (20, 9), (24, 14), (24, 8), (16, 5), (8, 8)], "#e6e4ee", False)
    a.ME(11.5, 17, 3.4, 3.2, "#f2b632", False); a.ME(11.5, 17, 2.4, 2.2, "#dff1ff", False); a.MR(11, 16, 12, 17, INK); a.R(15, 17, 16, 17, "#f2b632"); a.smile(23, 2); a.MR(12, 28, 13, 28, WHITE); a.R(15, 29, 16, 29, WHITE)


# --- For children -------------------------------------------------------------

def cat(a):
    a.MP([(4, 15), (4, 2), (14, 8)], "#f29a3a"); a.MP([(6, 11), (6, 6), (11, 8)], "#ffc9b8", False); a.E(16, 18, 13, 11, "#f5a847")
    a.R(15, 7, 16, 11, "#c96f1c"); a.MR(12, 8, 12, 10, "#c96f1c"); a.E(16, 22, 5, 3.6, "#fff0d8"); a.eyes(9, 16, 4); a.P([(14, 20), (18, 20), (16, 22)], "#e8636b", False)
    a.R(15, 22, 16, 23, INK); a.MR(13, 24, 14, 24, INK); a.MR(3, 20, 6, 20, "#c96f1c"); a.MR(3, 23, 6, 23, "#c96f1c")

def dog(a):
    a.E(16, 17, 11, 12, "#f3e6d2"); a.P([(16, 5), (26, 9), (27, 20), (19, 20), (17, 12)], "#b57a45", False); a.ME(5, 15, 4, 8.5, "#8a5530")
    a.eyes(10, 14, 4); a.E(16, 22, 5.6, 4.4, "#fffaf0"); a.E(16, 20, 2.8, 2, INK, False); a.R(15, 22, 16, 23, INK); a.P([(14, 24), (18, 24), (18, 28), (14, 28)], "#f0727a")

def panda(a):
    a.ME(6, 6, 4.4, 4.4, "#23263a"); a.E(16, 17, 14, 12.5, "#fdfaf4"); a.ME(10, 17, 4, 4.8, "#23263a", False); a.MR(10, 16, 11, 18, WHITE); a.MR(11, 17, 11, 18, INK)
    a.E(16, 21.5, 2.2, 1.6, INK, False); a.smile(25, 2); a.blush(5, 23)

def fox(a):
    a.MP([(4, 16), (3, 1), (14, 8)], "#e8632a"); a.MP([(6, 11), (5, 5), (11, 9)], "#3a1f2a", False); a.P([(2, 17), (8, 8), (24, 8), (30, 17), (16, 31)], "#f0752f")
    a.MP([(3, 18), (13, 18), (16, 30)], "#fff5e6", False); a.eyes(9, 15, 3); a.E(16, 27, 2.2, 1.8, INK, False)

def frog(a):
    a.ME(8.5, 8, 5.5, 5.5, "#55b848"); a.E(16, 19, 14, 11, "#63c955"); a.ME(8.5, 8, 3.6, 3.6, WHITE, False); a.MR(8, 7, 9, 9, INK)
    a.E(16, 25, 9, 4.4, "#d6f2a0"); a.R(8, 20, 23, 20, "#1f5a2a"); a.MR(6, 18, 7, 19, "#1f5a2a"); a.R(14, 16, 14, 16, "#1f5a2a"); a.R(17, 16, 17, 16, "#1f5a2a"); a.blush(4, 21)

def bunny(a):
    a.ME(10, 8, 3.6, 8, "#fdf3f6"); a.ME(10, 8, 1.6, 5.6, "#ffb3c4", False); a.E(16, 21, 12, 10, "#fdf3f6"); a.eyes(9, 18, 4); a.P([(14, 22), (18, 22), (16, 24)], "#f0727a", False)
    a.R(15, 24, 16, 25, INK); a.R(14, 26, 17, 28, WHITE); a.R(15, 26, 15, 28, "#cfc4d0"); a.blush(5, 23)

def bear(a):
    a.ME(6.5, 7, 4.6, 4.6, "#8a5530"); a.ME(6.5, 7, 2.4, 2.4, "#d9a070", False); a.E(16, 18, 13, 12, "#a4693d"); a.E(16, 23, 6, 4.8, "#ecc79a"); a.eyes(9, 15, 3); a.E(16, 20.8, 2.6, 1.8, INK, False); a.smile(25, 2)

def penguin(a):
    a.E(16, 17, 13, 14, "#28345c"); a.ME(11, 16, 6, 7, "#fdfaf4", False); a.E(16, 24, 9, 7, "#fdfaf4", False); a.P([(14, 5), (16, 12), (18, 5)], "#28345c", False)
    a.eyes(10, 14, 4); a.P([(12, 19), (20, 19), (16, 24)], "#f2a02a"); a.blush(7, 20); a.P([(7, 28), (25, 28), (24, 31), (8, 31)], "#e8455a")

def koala(a):
    a.ME(5.5, 11, 5.4, 6, "#8f9ab4"); a.ME(5.5, 11.5, 3, 3.6, "#f6c6d0", False); a.E(16, 18, 11, 12, "#a5b0c8"); a.eyes(9, 15, 3); a.E(16, 19, 3, 4.6, "#2b3050"); a.smile(26, 2); a.blush(7, 22)

def tiger(a):
    a.ME(7, 7, 4, 4, "#f0912b"); a.E(16, 18, 13, 12, "#f7a23b"); a.ME(12, 23, 5, 4, "#fff5e6", False); a.ME(10, 13, 3, 2.4, "#fff5e6", False)
    a.R(15, 6, 16, 11, INK); a.MR(11, 7, 12, 9, INK); a.MR(3, 15, 6, 15, INK); a.MR(3, 19, 6, 19, INK); a.MR(5, 23, 7, 23, INK); a.eyes(9, 15, 3); a.P([(13, 19), (19, 19), (16, 22)], "#e8636b", False); a.R(15, 22, 16, 23, INK); a.MR(12, 24, 15, 24, INK)

def monkey(a):
    a.ME(4.5, 17, 4, 4.6, "#7a4a2c"); a.ME(4.5, 17, 2, 2.6, "#efc096", False); a.E(16, 16, 12, 13, "#8a5633"); a.ME(12, 15, 5, 5.4, "#f4cda4", False); a.E(16, 23, 8, 6, "#f4cda4", False)
    a.eyes(11, 14, 4); a.MR(14, 20, 14, 20, "#7a4a2c"); a.P([(11, 23), (21, 23), (16, 28)], "#b8323c"); a.P([(14, 5), (16, 0), (19, 4)], "#8a5633")

def chick(a):
    a.P([(14, 6), (13, 0), (16, 3), (20, 0), (18, 6)], "#f2a02a"); a.E(16, 18, 13, 13, "#ffd84d"); a.eyes(9, 15, 4); a.P([(12, 19), (20, 19), (16, 24)], "#f08a2a"); a.R(13, 20, 18, 20, "#b85c1c"); a.blush(6, 21); a.ME(4, 23, 3, 3.6, "#f7c02e")

def octopus(a):
    for x in (5, 11, 21, 27):
        a.E(x, 26, 3.4, 5, "#e0567e")
    a.E(16, 27, 3, 4.4, "#e0567e"); a.E(16, 14, 13, 13, "#f06d92"); a.eyes(9, 14, 4); a.E(16, 21, 2.4, 2.2, "#7a1f45", False); a.blush(6, 19, "#ffb3c4"); a.ME(8, 7, 1.6, 1.2, "#ffb3c4", False)
    a.MR(4, 28, 5, 28, "#ffc6d4"); a.MR(10, 29, 11, 29, "#ffc6d4")

def unicorn(a):
    a.MP([(7, 12), (6, 3), (12, 8)], "#fdf6ff"); a.P([(13, 9), (16, 0), (19, 9)], "#f7c948"); a.E(16, 17, 11, 11, "#fdf6ff"); a.E(16, 25, 8, 6, "#ffd9e6")
    a.P([(16, 6), (27, 7), (30, 17), (26, 26), (24, 14), (18, 11)], "#b57cf0"); a.P([(17, 6), (25, 9), (24, 13), (18, 10)], "#5cc8f0", False); a.R(26, 18, 27, 22, "#ff7fae")
    a.eyes(9, 15, 4); a.MR(13, 25, 13, 26, "#e08aa8"); a.smile(28, 1, "#c0607f")

def dragon(a):
    a.MP([(8, 9), (4, 0), (13, 6)], "#f2d9a0"); a.MP([(6, 14), (0, 9), (2, 20)], "#2c9a7a"); a.E(16, 17, 12, 12, "#37b98f"); a.P([(13, 6), (16, 1), (19, 6)], "#f0752f"); a.E(16, 24, 8.5, 5.6, "#8fe3c0")
    a.eyes(9, 13, 4, INK, True); a.MR(12, 21, 13, 21, "#1c5f4c"); a.R(10, 25, 21, 25, "#1c5f4c"); a.MP([(11, 25), (14, 25), (12.5, 28)], WHITE, False)

def dino(a):
    for i, (x, y) in enumerate(((5, 11), (10, 5), (16, 2), (22, 5), (27, 11))):
        a.P([(x - 3, y + 5), (x, y - 1), (x + 3, y + 5)], "#f2a02a")
    a.E(16, 18, 13, 12, "#6aa7f0"); a.E(16, 24, 10, 6, "#cfe4ff"); a.eyes(9, 14, 4); a.MR(13, 21, 13, 21, "#28457a"); a.R(9, 25, 22, 25, "#28457a"); a.R(11, 26, 12, 27, WHITE); a.R(19, 26, 20, 27, WHITE); a.blush(5, 22)

def robot(a):
    a.R(15, 2, 16, 6, "#8b95ab"); a.E(16, 2.5, 2.4, 2.4, "#ff6b4a"); a.MR(2, 14, 4, 20, "#8b95ab"); a.P([(5, 6), (27, 6), (28, 8), (28, 25), (27, 27), (5, 27), (4, 25), (4, 8)], "#c3cde0")
    a.R(7, 10, 24, 18, "#1b2a55"); a.MR(9, 12, 12, 15, "#5ff0d0"); a.MR(9, 12, 10, 13, WHITE); a.R(10, 21, 21, 24, "#5e677a"); a.MR(12, 21, 12, 24, "#c3cde0"); a.R(15, 21, 16, 24, "#c3cde0"); a.R(10, 28, 21, 30, "#8b95ab")

def ghost(a):
    a.E(16, 14, 12, 12, "#e9f0ff"); a.P([(4, 13), (28, 13), (28, 29), (24, 25), (20, 30), (16, 26), (12, 30), (8, 25), (4, 29)], "#e9f0ff"); a.E(16, 14, 10, 10, "#f4f8ff", False); a.eyes(10, 12, 5); a.E(16, 20, 2, 2.6, "#3a3f70", False); a.blush(7, 18, "#ffb3c4")

def alien(a):
    a.MR(8, 2, 8, 7, "#58b84a"); a.ME(8.5, 2.4, 2, 2, "#ffd84d"); a.P([(3, 14), (7, 7), (16, 5), (25, 7), (29, 14), (24, 25), (16, 31), (8, 25)], "#86db5f")
    a.ME(10, 16, 4, 5, INK, False); a.MR(9, 13, 10, 14, WHITE); a.MR(11, 18, 11, 18, "#6fb7f2"); a.smile(26, 2, "#2c6a2c")

def onigiri(a):
    a.P([(16, 1), (20, 3), (30, 24), (28, 29), (4, 29), (2, 24), (12, 3)], "#fdfaf2"); a.R(10, 22, 21, 30, "#20342e"); a.eyes(10, 15, 3); a.smile(19, 1); a.blush(7, 18); a.MR(12, 24, 12, 24, "#35524a"); a.R(17, 27, 18, 27, "#35524a"); a.R(15, 6, 16, 6, "#e3ddcc"); a.R(12, 10, 13, 10, "#e3ddcc")

def maki(a):
    a.E(16, 17, 14, 13, "#20342e"); a.E(16, 16, 11.4, 10.4, "#fdfaf2"); a.P([(11, 7), (21, 7), (22, 11), (10, 11)], "#ff7a55"); a.R(13, 8, 14, 9, "#ffc4b2"); a.R(18, 8, 18, 9, "#ffc4b2")
    a.eyes(10, 15, 4); a.smile(22, 2); a.blush(7, 20)

def nigiri(a):
    a.E(16, 23, 13, 7.6, "#fdfaf2"); a.P([(2, 19), (4, 10), (12, 6), (22, 6), (29, 10), (31, 18), (24, 16), (10, 16)], "#ff7a55"); a.P([(8, 8), (11, 7), (8, 15), (5, 16)], "#ffc4b2", False); a.P([(22, 7), (25, 8), (27, 15), (24, 15)], "#ffc4b2", False)
    a.R(13, 5, 18, 17, "#20342e"); a.MR(13, 18, 13, 18, "#20342e"); a.eyes(9, 20, 3); a.smile(25, 2); a.blush(6, 24)

def hero(a):
    a.MP([(4, 32), (7, 23), (14, 27)], "#d8344a"); a.person(SKIN[3], "#3d6fe0"); a.P([(7, 13), (8, 5), (17, 2), (25, 6), (25, 13), (21, 9), (13, 11)], "#2e1a1a")
    a.P([(7, 14), (25, 14), (24, 19), (19, 19), (16, 17), (13, 19), (8, 19)], "#f2b632", False); a.eyes(10, 15, 3, INK, True); a.smile(23, 2, WHITE); a.P([(13, 27), (19, 27), (16, 31)], "#f2b632", False)

def mermaid(a):
    a.E(16, 17, 13, 14, "#1fae9e"); a.person(SKIN[1], "#8a5bd8"); a.P([(7, 15), (9, 7), (16, 4), (25, 8), (25, 15), (19, 9)], "#29c4b1"); a.MP([(3, 32), (4, 16), (8, 21), (9, 30)], "#1fae9e")
    a.P([(21, 9), (23, 4), (25, 8), (30, 8), (26, 11), (27, 15), (23, 13), (20, 15)], "#ffb03a"); a.eyes(11, 16, 4); a.smile(23, 2); a.blush(9, 21)

def snowman(a):
    a.E(16, 19, 12, 12, "#f4f8ff"); a.R(9, 1, 22, 7, "#2b3050"); a.R(9, 6, 22, 7, "#d8344a"); a.R(5, 8, 26, 9, "#2b3050"); a.eyes(10, 15, 3); a.P([(15, 18), (27, 21), (15, 22)], "#f08a2a")
    a.MR(9, 23, 9, 23, INK); a.MR(11, 25, 11, 25, INK); a.R(14, 26, 14, 26, INK); a.R(17, 26, 17, 26, INK); a.P([(5, 27), (27, 27), (26, 31), (6, 31)], "#37b98f"); a.R(20, 28, 22, 31, "#2c9a7a")


ADULTS = [chef, samurai, ninja, maiko, oni, kitsune, daruma, sumo, astronaut, pirate, viking, wizard, knight, detective,
          punk, skull, wolf, lion, owl, raven, racer, curly, hijab, beard, granny]
CHILDREN = [cat, dog, panda, fox, frog, bunny, bear, penguin, koala, tiger, monkey, chick, octopus, unicorn, dragon, dino,
            robot, ghost, alien, onigiri, maki, nigiri, hero, mermaid, snowman]


def main():
    every = ADULTS + CHILDREN
    width, height = COLS * N, (len(every) + COLS - 1) // COLS * N
    data = bytearray(width * height * 4)
    for i, draw in enumerate(every):
        art = Art()
        draw(art)
        art.outline()
        for (x, y), c in art.px.items():
            at = ((i // COLS * N + y) * width + i % COLS * N + x) * 4
            data[at:at + 4] = bytes((*c, 255))
    rows = b"".join(b"\0" + data[y * width * 4:(y + 1) * width * 4] for y in range(height))
    chunk = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">2I5B", width, height, 8, 6, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(rows, 9)) + chunk(b"IEND", b"")
    if len(sys.argv) > 1:
        Path(sys.argv[1]).write_bytes(png)
        return
    out = Path(__file__).resolve().parent.parent / "packages/romakase-theme/art/scenes/avatars.webp"
    with tempfile.NamedTemporaryFile(suffix=".png") as f:
        f.write(png)
        f.flush()
        subprocess.run(["magick", f.name, "-define", "webp:lossless=true", "-define", "webp:exact=true", str(out)], check=True)
    print(", ".join(f'"{d.__name__}"' for d in every))


main()
