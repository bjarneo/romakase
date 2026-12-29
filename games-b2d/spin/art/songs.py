"""The music of Spin Cycle, own songs. The tunes go up and around, as the drum does. Run with the Python of the tools: songs.py [NAME]"""
import sys

from band import *

VIBES, WHISTLE, UKE, SAX, CLEAN, ORGAN, UPRIGHT, STAB, PICK = 11, 78, 24, 66, 27, 16, 32, 61, 34


def fits(name, text, chords, beats):
    """The tune and its chords have the same length."""
    whole = sum(s[1] for s in Song("x").bars(chords, beats))
    long = sum(d for _, d in notes(text))
    assert abs(long - whole) < .01, f"{name}: the tune has {long} beats, the chords have {whole}"
    for i, bar in enumerate(b for b in text.split("|") if b.strip()):
        d = sum(q for _, q in notes(bar))
        assert abs(d - beats) < .01, f"{name}: bar {i + 1} has {d} beats"


SPIN = ("G4/2 A4/2 B4/2 D5/2 B4/2 A4/2 | B4 D5 G5 | E5/2 D5/2 C5/2 E5/2 G5/2 E5/2 | D5*2 r | G4/2 A4/2 B4/2 D5/2 B4/2 A4/2 | B4 E5 G5 | C5/2 D5/2 E5/2 A5/2 G5/2 E5/2 | F#5 D5 r | "
        "G4/2 A4/2 B4/2 D5/2 B4/2 A4/2 | B4 D5 G5 | C6/2 B5/2 A5/2 G5/2 E5/2 C5/2 | D5/2 E5/2 F#5/2 A5/2 F#5/2 D5/2 | G5 B5 G5 | A5/2 G5/2 F#5/2 E5/2 D5/2 F#5/2 | G5 D5 B4 | G4*2 r")
SPIN_C = "G | G | C | D7 | G | Em | Am | D7 | G | G | C | D7 | Em | D7 | G | G"
FLY = ("E5*2 G5 | C6*2 B5/2 A5/2 | B5 G5 D5 | B4*2 r | C5*2 E5 | A5*2 G5/2 F#5/2 | G5*2 D5 | F5*2 r | E5*2 G5 | Bb5*2 A5/2 G5/2 | B5 D6 B5 | G#5*2 B5 | A5 C6 E5 | F#5 A5 C5 | B4 D5 G5 | F#5/2 E5/2 D5 r")
FLY_C = "C | C | G | G | Am | D7 | G | G7 | C | C#dim | G | E7 | Am | D7 | G | D7"
OOM = [(0, 0, 1)]


def title():
    s = Song("title", 4)
    s.speed(184)
    fits("title a", SPIN, SPIN_C, 3)
    fits("title b", FLY, FLY_C, 3)
    for turn in range(3):
        text, chords = (FLY, FLY_C) if turn == 1 else (SPIN, SPIN_C)
        s.bass(UPRIGHT, chords, 3, OOM, vel=92, hold=1.1)
        if turn == 0:
            s.tune(CLARINET, text, 90, pan=12, hold=.8, beats=3)
            s.comp(PIZZ, chords, 3, [1, 2], low=59, vel=64, pan=-16, hold=.3)
            s.drums(16, 3, triangle=("x.....", 40), hat=("..x.x.", 34))
        elif turn == 1:
            s.tune(ACCORDION, text, 78, pan=-10, hold=.97, beats=3)
            s.tune(FLUTE, text, 58, pan=22, up=12, hold=.95, beats=3)
            s.comp(PIZZ, chords, 3, [1, 2], low=59, vel=62, pan=-16, hold=.3)
            s.pads(STRINGS, chords, 3, low=52, vel=44, volume=78)
            s.drums(16, 3, kick=("x.....", 56), snare=("..x.x.", 26), hat=("x.x.x.", 34))
        else:
            s.tune(CLARINET, text, 82, pan=12, hold=.8, beats=3)
            s.tune(GLOCK, text, 58, pan=-24, up=12, hold=.6, beats=3)
            s.tune(ACCORDION, text, 54, pan=-6, hold=.7, beats=3)
            s.comp(PIZZ, chords, 3, [1, 2], low=59, vel=66, pan=-16, hold=.3)
            s.arp(HARP, chords, 3, [0, 1, 2, 3, 2, 1], low=55, vel=44, pan=26)
            s.drums(16, 3, kick=("x.....", 60), snare=("..x.x.", 30), hat=("x.x.x.", 38), tamb=("..x.x.", 34))
        s.go(48)
    s.save(-19)


HOP = ("C5/2 D5/2 E5/2 G5/2 E5/2 D5/2 C5 | A4/2 C5/2 F5/2 A5/2 F5/2 C5/2 A4 | G4/2 C5/2 E5/2 C5/2 G5 E5 | D5/2 E5/2 F5/2 D5/2 B4 r | "
       "C5/2 D5/2 E5/2 G5/2 E5/2 D5/2 C5 | A5/2 G5/2 F5/2 E5/2 F5 A5 | G5/2 F5/2 E5/2 D5/2 B4/2 D5/2 F5 | E5/2 D5/2 C5 C5 r")
HOP_C = "C | F | C | G7 | C | F | G7 | C"
SKY = "A4*1.5 C5/2 E5*2 | G5*1.5 E5/2 B4*2 | A5*1.5 G5/2 F5 A5 | G5*2 E5*2 | F5*1.5 E5/2 D5 F5 | D5/2 D5/2 F5/2 G5/2 B5 G5 | C6/2 G5/2 E5/2 G5/2 C5 E5 | D5/2 E5/2 D5/2 B4/2 G4 r"
SKY_C = "Am | Em | F | C | Dm | G7 | C | G7"


def cotton():
    s = Song("cotton", 7)
    s.speed(126)
    fits("cotton a", HOP, HOP_C, 4)
    fits("cotton b", SKY, SKY_C, 4)
    walk = [(0, 0, 1), (1.5, 0, .5), (2, 1, 1), (3.5, 1, .5)]
    for turn in range(4):
        text, chords = (SKY, SKY_C) if turn == 2 else (HOP, HOP_C)
        s.bass(UPRIGHT, chords, 4, walk, vel=88, hold=.7)
        s.comp(UKE, chords, 4, [.5, 1, 1.5, 2.5, 3, 3.5], low=60, vel=56, pan=-22, hold=.22)
        if turn == 2:
            s.tune(WHISTLE, text, 74, pan=8, up=0, hold=.95)
            s.arp(MARIMBA, chords, 4, [0, 2, 1, 3], low=60, vel=50, pan=26, step=.5, hold=.6)
            s.drums(8, 4, kick=("x...x...", 58), clap=("..x...x.", 44), shaker=("xxxxxxxx", 30))
        else:
            s.tune(MARIMBA, text, 96, pan=14, hold=.7)
            if turn != 0:
                s.tune(PIZZ, text, 66, pan=-12, up=-12, hold=.4)
            if turn == 3:
                s.tune(GLOCK, text, 52, pan=24, up=12, hold=.5)
            s.drums(8, 4, kick=("x..xx...", 56), clap=("..x...x.", 46), shaker=("xxxxxxxx", 32), block=("x..x..x.", 36 if turn else 26))
        s.go(32)
    s.save(-20)


TANGO = ("E5/2 D5/2 C5/2 B4/2 C5 A4 | r/2 A4/2 C5/2 E5/2 A5*2 | F5/2 E5/2 D5/2 C#5/2 D5 F5 | E5*1.5 G#4/2 B4 r | E5/2 D5/2 C5/2 B4/2 C5 A4 | r/2 A4/2 C5/2 F5/2 A5*2 | F5/2 D5/2 A4 G#4/2 B4/2 E5 | A4*2 r*2")
TANGO_C = "Am | Am | Dm | E7 | Am | F | Dm E7 | Am"
WARM = "A5*1.5 G5/2 F5 C5 | G5*1.5 F5/2 E5*2 | D5/2 E5/2 D5/2 B4/2 G4 B4 | C5*2 A4*2 | A5*1.5 Bb5/2 A5 F5 | G5 E5 C5 E5 | G#5/2 B5/2 G#5/2 E5/2 D5 B4 | E5*3 r"
WARM_C = "F | C | G | Am | F | C | E7 | E7"


def wool():
    s = Song("wool", 11)
    s.speed(116)
    fits("wool a", TANGO, TANGO_C, 4)
    fits("wool b", WARM, WARM_C, 4)
    for turn in range(4):
        text, chords = (WARM, WARM_C) if turn == 2 else (TANGO, TANGO_C)
        s.bass(UPRIGHT, chords, 4, [(0, 0, 1), (1.5, 0, .5), (2, 1, 1), (3, 0, 1)], vel=90, hold=.6)
        s.comp(PIZZ, chords, 4, [1, 1.5, 3, 3.5], low=57, vel=64, pan=-18, hold=.25)
        if turn == 2:
            s.tune(VIOLIN, text, 78, pan=14, hold=.97)
            s.pads(ACCORDION, chords, 4, low=52, vel=46, pan=-12, volume=74)
            s.drums(8, 4, kick=("x...x...", 50), shaker=("x.xxx.xx", 32), triangle=("x.......", 36))
        else:
            s.tune(ACCORDION, text, 86, pan=8, hold=.72, grace=.25)
            if turn:
                s.tune(CLARINET, text, 60, pan=26, up=-12 if turn == 1 else 0, hold=.7)
            if turn == 3:
                s.tune(PIZZ, text, 70, pan=-14, up=12, hold=.4)
            s.drums(8, 4, kick=("x..x..x.", 52), stick=("....x...", 40), shaker=("x.xxx.xx", 32), tamb=("..x...x.", 26))
        s.go(32)
    s.save(-20)


SLEEP = "C5 A4 F5 | E5 D5*2 | D5 Bb4 G5 | F5 E5*2 | C5 A4 F5 | A5 E5*2 | D5/2 F5/2 Bb5/2 G5/2 E5/2 C5/2 | F5*3"
SLEEP_C = "F | Dm | Bb | C7 | F | Am | Bb C7 | F"
MOON = "D5*2 F5 | A5*2 F5 | Bb5*2 G5 | A5 E5 C#5 | D5*2 F5 | B4 D5 G5 | E5 G5 Bb5 | C5*3"
MOON_C = "Bb | F | Gm | A7 | Dm | G7 | C7 | C7"


def night():
    s = Song("night", 13)
    s.speed(104)
    fits("night a", SLEEP, SLEEP_C, 3)
    fits("night b", MOON, MOON_C, 3)
    for turn in range(4):
        text, chords = (MOON, MOON_C) if turn == 2 else (SLEEP, SLEEP_C)
        s.bass(UPRIGHT, chords, 3, [(0, 0, 1.6), (2, 1, 1)], vel=74, hold=.95)
        s.arp(HARP, chords, 3, [0, 1, 2, 3, 2, 1], low=53, vel=50, pan=-22)
        s.pads(STRINGS, chords, 3, low=50, vel=34, volume=66)
        if turn == 2:
            s.tune(VIBES, text, 80, pan=12, hold=1.2, beats=3)
            s.tune(FLUTE, text, 54, pan=26, hold=.97, beats=3)
            s.drums(8, 3, triangle=("x.....", 30), shaker=("x.xxx.", 24), kick=("x.....", 42))
        else:
            s.tune(CELESTA, text, 92, pan=10, up=0, hold=1.3, beats=3)
            if turn:
                s.tune(MUSICBOX, text, 56, pan=-10, up=12, hold=1.2, beats=3)
            if turn == 3:
                s.pads(CHOIR, chords, 3, low=55, vel=34, volume=60)
            s.drums(8, 3, block2=("....x.", 26), shaker=("x.xxx.", 22), kick=("x.....", 40 if turn else 30))
        s.go(24)
    s.save(-20)


SURF = "E5/2 E5/2 G5/2 E5/2 B5 G5 | E5/2 D5/2 B4/2 D5/2 E5*2 | C5/2 C5/2 E5/2 C5/2 G5 E5 | F#5/2 E5/2 D5/2 F#5/2 A5*2 | E5/2 E5/2 G5/2 E5/2 B5 G5 | D6/2 B5/2 G5/2 B5/2 D5*2 | E5/2 G5/2 C5 D#5/2 F#5/2 B4 | E5*2 r*2"
SURF_C = "Em | Em | C | D | Em | G | C B7 | Em"
BEACH = "B5*1.5 A5/2 G5 D5 | A5*1.5 G5/2 F#5 D5 | C6*1.5 B5/2 A5 E5 | G5 E5 B4*2 | E5/2 G5/2 C6/2 G5/2 E5 G5 | D5/2 G5/2 B5/2 G5/2 D5 B4 | C#5/2 E5/2 A5/2 E5/2 G5 E5 | D#5/2 F#5/2 B5/2 F#5/2 A5 r"
BEACH_C = "G | D | Am | Em | C | G | A7 | B7"


def hot():
    s = Song("hot", 17)
    s.speed(152)
    fits("hot a", SURF, SURF_C, 4)
    fits("hot b", BEACH, BEACH_C, 4)
    for turn in range(4):
        text, chords = (BEACH, BEACH_C) if turn == 2 else (SURF, SURF_C)
        s.bass(PICK, chords, 4, [(0, 0, .5), (.5, 0, .5), (1, 1, .5), (1.5, 0, .5), (2, 0, .5), (2.5, 1, .5), (3, 2, .5), (3.5, 1, .5)], vel=88, hold=.8)
        s.comp(CLEAN, chords, 4, [.5, 1.5, 2.5, 3.5], low=59, vel=70, pan=-24, hold=.16)
        if turn == 2:
            s.tune(SAX, text, 84, pan=10, hold=.92, up=0)
            s.pads(ORGAN, chords, 4, low=55, vel=44, pan=20, volume=66)
            s.drums(8, 4, kick=("x...x.x.", 72), snare=("..x...x.", 62), hat=("xxxxxxxx", 40))
        else:
            s.tune(CLEAN, text, 92, pan=8, hold=.8)
            if turn:
                s.tune(TRUMPET, text, 66, pan=22, hold=.6)
            if turn == 3:
                s.tune(SAX, text, 62, pan=-8, up=-12, hold=.7)
            s.drums(8, 4, kick=("x..xx...", 72), snare=("..x...x.", 62), hat=("xxxxxxxx", 42), clap=("..x...x.", 36))
        s.go(32)
    s.save(-19)


RUN = "E5/2 F#5/2 G5/2 B5/2 G5/2 F#5/2 E5 | B4/2 E5/2 G5/2 B5/2 E6 B5 | A4/2 C5/2 E5/2 A5/2 E5/2 C5/2 A4 | D#5/2 F#5/2 A5/2 F#5/2 B5 r | E5/2 F#5/2 G5/2 B5/2 G5/2 F#5/2 E5 | C6/2 B5/2 G5/2 E5/2 C5 E5 | F#5/2 A5/2 C6/2 A5/2 B5/2 A5/2 F#5/2 D#5/2 | E5*2 r*2"
RUN_C = "Em | Em | Am | B7 | Em | C | F#dim B7 | Em"
OUT_ = "B5*2 D6 B5 | A5*2 F#5 A5 | G5*2 E5 G5 | F#5*3 r | B5/2 C6/2 B5/2 A5/2 G5 D5 | A5/2 B5/2 A5/2 G5/2 F#5 D5 | G5/2 A5/2 G5/2 F#5/2 E5 C5 | D#5/2 E5/2 F#5/2 A5/2 B5 r"
OUT_C = "G | D | C | B7 | G | D | C | B7"


def final():
    s = Song("final", 19)
    s.speed(174)
    fits("final a", RUN, RUN_C, 4)
    fits("final b", OUT_, OUT_C, 4)
    for turn in range(4):
        text, chords = (OUT_, OUT_C) if turn == 2 else (RUN, RUN_C)
        s.bass(PICK, chords, 4, [(0, 0, .5), (1, 1, .5), (2, 0, .5), (3, 1, .5)], vel=94, hold=.9)
        s.comp(PIZZ, chords, 4, [.5, 1.5, 2.5, 3.5], low=59, vel=76, pan=-20, hold=.2)
        s.pads(TREMOLO, chords, 4, low=52, vel=52, volume=74)
        if turn == 2:
            s.tune(TRUMPET, text, 88, pan=10, hold=.9)
            s.tune(HORN, text, 70, pan=-14, up=-12, hold=.95)
            s.drums(8, 4, kick=("x...x...", 78), snare=("..x...xx", 58), hat=("x.x.x.x.", 42))
        else:
            s.tune(XYLO, text, 92, pan=16, up=0, hold=.5)
            s.tune(CLARINET, text, 78, pan=-6, hold=.7)
            if turn:
                s.tune(VIOLIN, text, 66, pan=20, hold=.6)
            if turn == 3:
                s.tune(TRUMPET, text, 62, pan=4, hold=.5)
            s.drums(8, 4, kick=("x...x...", 76), snare=("..x...x.", 56), hat=("xxxxxxxx", 34), tamb=("..x...x.", 40))
        if turn in (0, 2):
            s.crash(64)
        s.go(32)
    s.save(-19)


def end():
    s = Song("end", 23)
    s.speed(196)
    for turn in range(2):
        text, chords = (FLY, FLY_C) if turn else (SPIN, SPIN_C)
        s.bass(TUBA, chords, 3, OOM, vel=88, hold=.9)
        s.comp(HORN, chords, 3, [1, 2], low=55, vel=58, pan=-18, hold=.3)
        s.tune(TRUMPET, text, 82, pan=8, hold=.8, beats=3)
        s.tune(CLARINET, text, 74, pan=-12, up=12 if not turn else 0, hold=.8, beats=3)
        s.tune(GLOCK, text, 58, pan=24, up=12, hold=.6, beats=3)
        s.pads(STRINGS, chords, 3, low=52, vel=50, volume=80)
        s.drums(16, 3, kick=("x.....", 72), snare=("..x.x.", 42), hat=("x.x.x.", 40), clap=("..x.x.", 44), tamb=("x.x.x.", 34))
        s.crash(70)
        s.go(48)
    s.save(-19)


def win():
    s = Song("win", 29)
    s.speed(150)
    text = "G4/2 A4/2 B4/2 D5/2 G5 D5/2 G5/2 | B5*3 r"
    s.tune(CLARINET, text, 92, pan=10)
    s.tune(GLOCK, text, 70, pan=-20, up=12, hold=1.2)
    s.tune(PIZZ, text, 80, pan=-8, hold=.5)
    s.bass(UPRIGHT, "G | G", 4, [(0, 0, 1), (2, 1, 1)], vel=88)
    s.drums(1, 4, clap=("x.x.x.xx", 50), kick=("x...x...", 60))
    s.go(4)
    s.pads(STRINGS, "G", 4, low=55, vel=62, hold=.7)
    s.crash(70)
    s.go(4)
    s.save(-17, loop=False)


SONGS = dict(title=title, cotton=cotton, wool=wool, night=night, hot=hot, final=final, end=end, win=win)
for name in sys.argv[1:] or SONGS:
    SONGS[name]()
