"""The music of Picnic Heist, own songs. All of them use the same four notes that go on tiptoe. Run with the Python of the tools: songs.py [NAME]"""
import sys

from band import *

VIBES, STEELDRUM, UPRIGHT, SNAP = 11, 114, 32, 39


def fits(name, text, chords, beats):
    """Say which long notes on a strong beat do not belong to their chord."""
    t, bad = 0.0, []
    spans = Song("x").bars(chords, beats)
    for p, d in notes(text):
        if p is not None and abs(t % 2) < .01 and d >= 1:
            for at, long, root, tones in spans:
                if at <= t + .001 < at + long and (p - root) % 12 not in [x % 12 for x in tones] + [2, 9]:
                    bad.append(f"beat {t:g}")
        t += d
    whole = sum(s[1] for s in spans)
    assert abs(t - whole) < .01, f"{name}: the tune has {t} beats, the chords have {whole}"
    if bad:
        print(name, "check:", bad)


TIP = "D5/2 r/2 A4/2 r/2 F4/2 r/2 A4/2 r/2 | D5/2 C#5/2 D5/2 E5/2 F5 r | G5/2 r/2 D5/2 r/2 Bb4/2 r/2 D5/2 r/2 | E5/2 F5/2 E5/2 D5/2 C#5 r |"
TIP += "D5/2 r/2 A4/2 r/2 F4/2 r/2 A4/2 r/2 | D5/2 E5/2 F5/2 G5/2 A5 r | Bb5/2 A5/2 G5/2 F5/2 E5/2 D5/2 C#5/2 E5/2 | D5 r A4/2 r/2 D5"
TIP_C = "Dm | Dm | Gm | A7 | Dm | Dm | Gm A7 | Dm"
LIFT = "A5*1.5 G5/2 F5 C5 | E5*1.5 F5/2 G5*2 | A5*1.5 Bb5/2 C6 A5 | G5/2 F5/2 E5/2 D5/2 C#5*2 | D5*1.5 E5/2 F5 D5 | G5*1.5 F5/2 D5 Bb4 | E5/2 F5/2 G5/2 Bb5/2 A5/2 G5/2 F5/2 E5/2 | A4/2 B4/2 C#5/2 E5/2 A5*2"
LIFT_C = "F | C7 | F | A7 | Dm | Gm | A7 | A7"


def title():
    s = Song("title", 4)
    s.speed(124)
    fits("title a", TIP, TIP_C, 4)
    fits("title b", LIFT, LIFT_C, 4)
    walk = [(0, 0, 1), (1, 1, 1), (2, 2, 1), (3, 1, 1)]
    for turn in range(3):
        chords, text = (LIFT_C, LIFT) if turn == 1 else (TIP_C, TIP)
        s.bass(UPRIGHT, chords, 4, walk, vel=88, hold=.55)
        if turn == 0:
            s.tune(PIZZ, text, 92, pan=-10, hold=.4)
            s.tune(BASSOON, text, 66, pan=20, up=-24, hold=.45)
            s.drums(8, 4, clap=("..x...x.", 50), block=("x.......", 40))
        elif turn == 1:
            s.tune(CLARINET, text, 88, pan=15, hold=.95)
            s.comp(PIZZ, chords, 4, [1, 3], low=57, vel=62, pan=-10)
            s.pads(STRINGS, chords, 4, low=52, vel=40, volume=74)
            s.drums(8, 4, clap=("..x...x.", 54), hat=("x.xxx.xx", 34), kick=("x...x...", 52))
        else:
            s.tune(CLARINET, text, 84, pan=15, hold=.45)
            s.tune(GLOCK, text, 56, pan=-24, up=12, hold=.4)
            s.tune(PIZZ, text, 84, pan=-10, hold=.4)
            s.comp(BASSOON, chords, 4, [1, 3], low=45, vel=54, pan=22, hold=.3)
            s.drums(8, 4, clap=("..x...x.", 58), hat=("x.xxx.xx", 38), kick=("x...x..x", 58), tamb=("..x...x.", 40))
        s.go(32)
    s.save(-19)


def garden():
    s = Song("garden", 7)
    s.speed(112)
    a = "G5/2 r/2 D5/2 r/2 B4/2 r/2 D5 | G5/2 A5/2 B5/2 A5/2 G5 D5 | E5/2 r/2 G5/2 r/2 C5/2 r/2 E5 | D5*2 r D5 | G5/2 r/2 D5/2 r/2 B4/2 r/2 D5 | B5/2 A5/2 G5/2 A5/2 B5 G5 | E5/2 G5/2 C6/2 B5/2 A5/2 G5/2 F#5/2 A5/2 | G5*2 r*2"
    ac = "G | G | C | D | G | Em | C D7 | G"
    b = "B5*1.5 A5/2 G5 E5 | G5*1.5 F#5/2 E5*2 | C6*1.5 B5/2 A5 E5 | F#5/2 G5/2 A5/2 F#5/2 D5*2"
    bc = "Em | Em | Am | D7"
    fits("garden a", a, ac, 4)
    fits("garden b", b, bc, 4)
    for lead, second, text, chords, bars in [(CLARINET, None, a, ac, 8), (FLUTE, MARIMBA, b, bc, 4), (CLARINET, GLOCK, a, ac, 8)]:
        s.arp(GUITAR, chords, 4, [0, 1, 2, 3, 2, 1, 2, 1], low=50, vel=62, pan=-18)
        s.bass(UPRIGHT, chords, 4, [(0, 0, 1.5), (2, 1, 1.5)], vel=80)
        s.tune(lead, text, 80, pan=12, hold=.7)
        if second:
            s.tune(second, text, 48, pan=-24, up=0 if second == MARIMBA else 12, hold=.5)
        s.comp(MARIMBA, chords, 4, [1.5, 3.5], low=60, vel=46, pan=26, hold=.2)
        s.drums(bars, 4, shaker=("x.x.x.x.", 36), block=("...x..x.", 32), kick=("x...x...", 44))
        s.go(bars * 4)
    s.save(-20)


def beach():
    s = Song("beach", 11)
    s.speed(108)
    a = "G4/2 C5/2 E5 r/2 E5/2 D5/2 C5/2 | F5 E5/2 D5/2 r/2 A4/2 C5 | B4/2 D5/2 G5 r/2 G5/2 F5/2 D5/2 | E5*2 r G4 | G4/2 C5/2 E5 r/2 G5/2 E5/2 C5/2 | A5 G5/2 F5/2 r/2 D5/2 F5 | E5/2 D5/2 B4/2 D5/2 G4/2 A4/2 B4/2 D5/2 | C5*2 r*2"
    ac = "C | F | G7 | C | C | F | G7 | C"
    b = "A5*1.5 G5/2 F5 A5 | G5*1.5 E5/2 C5*2 | F5*1.5 E5/2 D5 F5 | G5/2 F5/2 D5/2 B4/2 G4*2"
    bc = "F | C | Dm | G7"
    fits("beach a", a, ac, 4)
    fits("beach b", b, bc, 4)
    for k, (text, chords, bars) in enumerate([(a, ac, 8), (b, bc, 4), (a, ac, 8)]):
        s.tune(STEELDRUM, text, 86, pan=8, hold=.8)
        if k:
            s.tune(FLUTE, text, 50, pan=-22, up=12, hold=.7)
        s.comp(GUITAR, chords, 4, [.5, 1.5, 2.5, 3.5], low=55, vel=54, pan=-20, hold=.25)
        s.comp(MARIMBA, chords, 4, [0, .75, 1.5, 2.5, 3.25], low=48, vel=44, pan=24, hold=.25)
        s.bass(UPRIGHT, chords, 4, [(0, 0, 1), (1.5, 1, 1), (3, 2, .9)], vel=86)
        s.drums(bars, 4, shaker=("xxXxxxXx", 38), block=("x..x..x.", 40), kick=("x...x...", 54), clap=("......x.", 34))
        s.go(bars * 4)
    s.save(-20)


def cabin():
    s = Song("cabin", 13)
    s.speed(156)
    a = "A4 E5 E5 | D5/2 C5/2 B4 C5 | A4 E5 A5 | G5*3 | F5 E5 D5 | E5 D5/2 C5/2 A4 | D5 B4 G#4 | A4*3"
    ac = "Am | Am | Am | C | Dm | Am | E7 | Am"
    b = "C5 E5 G5 | E5*2 C5 | B4 D5 G5 | D5*3 | A4 C5 F5 | E5 C5 A4 | B4 D5 G#4 | A4*3"
    bc = "C | C | G | G | F | Am | E7 | Am"
    fits("cabin a", a, ac, 3)
    fits("cabin b", b, bc, 3)
    for lead, second, text, chords in [(ACCORDION, None, a, ac), (CLARINET, None, b, bc), (ACCORDION, CELESTA, a, ac), (ACCORDION, CELESTA, b, bc)]:
        s.tune(lead, text, 74, pan=8, hold=.86, beats=3)
        if second:
            s.tune(second, text, 50, pan=-24, up=12, hold=.7, beats=3)
        s.bass(UPRIGHT, chords, 3, [(0, 0, 1)], vel=88)
        s.comp(GUITAR, chords, 3, [1, 2], low=55, vel=54, pan=-16, hold=.4)
        s.drums(8, 3, tamb=(".xx", 30), kick=("x..", 40), triangle=("x..", 20))
        s.go(24)
    s.save(-20)


def party():
    s = Song("party", 17)
    s.speed(132)

    def swing(text):
        """Two short notes in one beat become a long one and a short one."""
        out, half = [], False
        for t in text.replace("|", " ").split():
            if t.endswith("/2"):
                out.append(t[:-2] + ("*0.333333" if half else "*0.666667"))
                half = not half
            else:
                out.append(t)
        return " ".join(out)

    a = "F5 C5/2 A4/2 C5*2 | D5/2 E5/2 F5/2 G5/2 A5*2 | Bb5 G5/2 F5/2 D5*2 | E5/2 F5/2 G5/2 E5/2 C5*2 | F5 C5/2 A4/2 C5*2 | D5/2 E5/2 F5/2 A5/2 D5*2 | G5 Bb5/2 A5/2 G5/2 F5/2 E5/2 G5/2 | F5 r F5 r"
    ac = "F | Dm7 | Gm7 | C7 | F | Dm7 | Gm7 C7 | F"
    b = "D5*1.5 F5/2 Bb5*2 | A5 F5/2 C5/2 F5*2 | D5*1.5 G5/2 B5*2 | Bb5/2 A5/2 G5/2 E5/2 C5*2"
    b = b.replace("D5*1.5 F5/2", "D5 r/2 F5/2").replace("D5*1.5 G5/2", "D5 r/2 G5/2").replace("r/2 F5/2 Bb5", "D5/2 F5/2 Bb5").replace("r/2 G5/2 B5", "D5/2 G5/2 B5")
    bc = "Bb | F | G7 | C7"
    fits("party a", a, ac, 4)
    fits("party b", b, bc, 4)
    ride = ("x..x.xx..x.x", 34)
    for k, (lead, text, chords, bars) in enumerate([(VIBES, a, ac, 8), (CLARINET, b, bc, 4), (VIBES, a, ac, 8)]):
        s.tune(lead, swing(text), 86, pan=8, hold=.85)
        if k == 2:
            s.tune(CLARINET, swing(text), 60, pan=-20, hold=.7)
        s.bass(UPRIGHT, chords, 4, [(0, 0, 1), (1, 3, 1), (2, 1, 1), (3, 2 if k else 1, 1)], vel=88)
        s.comp(GUITAR, chords, 4, [1, 3], low=55, vel=56, pan=-20, hold=.3)
        s.drums(bars, 4, hat=ride, clap=("...x.....x..", 50), kick=("x.....x.....", 48), tamb=("...x.....x..", 26))
        s.go(bars * 4)
    s.save(-20)


def carry():
    """All hands on the largest thing: a small march."""
    s = Song("carry", 19)
    s.speed(138)
    a = "D5/2 D5/2 D5 A4 D5 | F5/2 E5/2 D5/2 E5/2 F5 A5 | G5/2 G5/2 G5 D5 G5 | A5*2 E5 C#5 | D5/2 D5/2 D5 A4 D5 | F5/2 G5/2 A5/2 G5/2 F5 D5 | G5/2 F5/2 E5/2 D5/2 C#5/2 D5/2 E5/2 C#5/2 | D5*2 r D5"
    ac = "Dm | Dm | Gm | A7 | Dm | Dm | Gm A7 | Dm"
    b = "F#5 A5 D6 A5 | B5/2 A5/2 G5/2 F#5/2 G5*2 | E5 G5 C#6 G5 | A5/2 G5/2 F#5/2 E5/2 F#5*2 | F#5 A5 D6 A5 | B5/2 C#6/2 D6/2 B5/2 G5*2 | E5/2 F#5/2 G5/2 B5/2 A5/2 G5/2 F#5/2 E5/2 | D5 r D6 r"
    bc = "D | G | A7 | D | D | G | A7 | D"
    fits("carry a", a, ac, 4)
    fits("carry b", b, bc, 4)
    for k, (text, chords) in enumerate([(a, ac), (b, bc)]):
        s.crash(66)
        s.tune(TRUMPET, text, 84, pan=10, hold=.62, volume=92)
        s.tune(FLUTE, text, 66, pan=-22, up=12, hold=.6)
        s.tune(PIZZ, text, 74, pan=-8, hold=.4)
        s.bass(TUBA, chords, 4, [(0, 0, 1), (1, 1, 1), (2, 0, 1), (3, 1, 1)], low=31, vel=88, hold=.5)
        s.comp(HORN, chords, 4, [.5, 1.5, 2.5, 3.5], low=53, vel=58, pan=18, hold=.25)
        s.drums(8, 4, kick=("x...x...", 78), snare=("..x.xxx...x.xxxx", 46), clap=("..x...x.", 40), tamb=("x.x.x.x.", 26) if k else ("........", 20))
        s.go(32)
    s.save(-18)


def win():
    s = Song("win", 23)
    s.speed(138)
    text = "D5/2 F#5/2 A5 F#5/2 A5/2 D6 | B5/2 D6/2 G6 A5/2 C#6/2 E6 | D6*3 r"
    chords = "D | G A7 | D"
    fits("win", text, chords, 4)
    s.crash(80)
    s.tune(TRUMPET, text, 92, pan=8, hold=.8)
    s.tune(GLOCK, text, 74, pan=-20, up=0)
    s.tune(CLARINET, text, 70, pan=20, up=-12)
    s.comp(PIZZ, chords, 4, [0, 1, 2, 3], low=55, vel=78, pan=-8)
    s.bass(TUBA, chords, 4, [(0, 0, 1), (2, 1, 1)], low=31, vel=88)
    s.drums(2, 4, kick=("x...x...", 78), clap=("..x...x.", 66), snare=("....x.xx....xxxx", 46))
    s.go(8)
    s.crash(84)
    s.go(5)
    s.save(-17, loop=False)


ALL = {"title": title, "garden": garden, "beach": beach, "cabin": cabin, "party": party, "carry": carry, "win": win}
for n in sys.argv[1:] or ALL:
    ALL[n]()
