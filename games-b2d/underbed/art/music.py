"""The music of the game. This writes MIDI files, plays them with FluidSynth, and makes data/m_NAME.ogg.

    python3 art/music.py              all pieces
    python3 art/music.py title race1  only these

All tunes are made for this game. The sound font is FluidR3 GM, which has the MIT licence.
"""
import os
import random
import struct
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).parent
FONT = Path.home() / "Code/shigure-lofi/sf/FluidR3_GM.sf2"
OUT = Path(os.environ.get("OUT", "/tmp")) / "music"
STEP = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
FLUTE, OBOE, CLARINET, BASSOON, HORN, TRUMPET, TROMBONE, TUBA = 73, 68, 71, 70, 60, 56, 57, 58
VIOLIN, FIDDLE, CELLO, PIZZ, STRINGS, HARP, TREMOLO = 40, 110, 42, 45, 48, 46, 44
ACCORDION, GUITAR, STEEL, CELESTA, GLOCK, MUSICBOX, MARIMBA, BELLS, CHOIR, TAIKO, TIMPANI, BASS, XYLO = 21, 24, 25, 8, 9, 10, 12, 14, 52, 116, 47, 32, 13
KICK, STICK, SNARE, TAMB, SHAKER, BLOCK, BLOCK2, TOM, CYMBAL, HAT, TRIANGLE, CLAP = 36, 37, 38, 54, 70, 76, 77, 41, 49, 42, 81, 39


def pitch(s):
    n = STEP[s[0]]
    i = 1
    while s[i] in "#b":
        n += 1 if s[i] == "#" else -1
        i += 1
    return n + 12 * (int(s[i:]) + 1)


def notes(text):
    """'D5 E5/2 r*2': a note, a half of its length, a rest of two beats."""
    out = []
    for t in text.replace("|", " ").split():
        d = 1.0
        if "*" in t:
            t, k = t.split("*")
            d = float(k)
        elif "/" in t:
            t, k = t.split("/")
            d = 1 / float(k)
        out.append((None if t == "r" else pitch(t), d))
    return out


CHORDS = {"": (0, 4, 7), "m": (0, 3, 7), "7": (0, 4, 7, 10), "m7": (0, 3, 7, 10), "dim": (0, 3, 6), "sus": (0, 5, 7), "maj7": (0, 4, 7, 11)}


def chord(s):
    i = 2 if len(s) > 1 and s[1] in "#b" else 1
    root = STEP[s[0]] + (0 if i == 1 else 1 if s[1] == "#" else -1)
    return root % 12, CHORDS[s[i:]]


class Song:
    def __init__(self, name, seed=1):
        self.name, self.tempo, self.events, self.now, self.dice, self.channels, self.swing = name, [], [], 0.0, random.Random(seed), {}, 0.0

    def speed(self, bpm, at=None):
        self.tempo.append((self.now if at is None else at, bpm))

    def channel(self, program, pan=0, volume=100, room=50):
        # One channel for each instrument: its first place and volume stay.
        if program not in self.channels:
            n = len(self.channels)
            n += n >= 9
            assert n < 16, "too many instruments"
            self.channels[program] = (n, room, pan, volume)
        return self.channels[program][0]

    def hit(self, ch, p, at, long, vel):
        shift = self.dice.uniform(-.008, .008)
        # With swing, the second half of each beat comes later.
        if self.swing and .45 < at % 1 < .55:
            shift += self.swing
        self.events.append((max(0, at + shift), max(.03, long), ch, p, max(1, min(127, int(vel + self.dice.uniform(-5, 5))))))

    def tune(self, program, text, vel=90, pan=0, up=0, hold=.92, at=None, volume=100, accent=9, beats=2, grace=0.0):
        """A melody. Returns how many beats it is long."""
        ch, t = self.channel(program, pan, volume), 0.0
        start = self.now if at is None else at
        for p, d in notes(text):
            if p is not None:
                strong = accent if t % beats < .01 else accent * .3 if t % 1 < .01 else -accent * .4
                if grace and d >= .5 and self.dice.random() < grace:
                    self.hit(ch, p + up + 2, start + t - .07, .07, vel - 12)
                self.hit(ch, p + up, start + t, d * hold, vel + strong)
            t += d
        return t

    def bars(self, text, beats):
        """'D G | A' to (start, length, root, tones)."""
        out, t = [], 0.0
        for bar in text.split("|"):
            c = bar.split()
            for k, one in enumerate(c):
                out.append((t + k * beats / len(c), beats / len(c), *chord(one)))
            t += beats
        return out

    def pads(self, program, text, beats, low=55, vel=60, pan=0, volume=90, hold=.98):
        ch = self.channel(program, pan, volume)
        for t, d, root, tones in self.bars(text, beats):
            for k in tones[:4]:
                self.hit(ch, low + (root + k - low) % 12, self.now + t, d * hold, vel)

    def comp(self, program, text, beats, rhythm, low=55, vel=66, pan=0, volume=90, hold=.4):
        """Short chords at these places of each bar."""
        ch, spans = self.channel(program, pan, volume), self.bars(text, beats)
        for b in range(int(sum(s[1] for s in spans) / beats + .5)):
            for r in rhythm:
                at = b * beats + r
                for t, d, root, tones in spans:
                    if t <= at + .001 < t + d:
                        for k in tones[:3]:
                            self.hit(ch, low + (root + k - low) % 12, self.now + at, hold, vel)

    def bass(self, program, text, beats, pattern, low=33, vel=84, pan=0, volume=100, hold=.7):
        """pattern: (place in the bar, 0 root, 1 fifth or 2 octave, length)."""
        ch, spans = self.channel(program, pan, volume), self.bars(text, beats)
        for b in range(int(sum(s[1] for s in spans) / beats + .5)):
            for r, what, long in pattern:
                at = b * beats + r
                for t, d, root, tones in spans:
                    if t <= at + .001 < t + d:
                        p = low + (root - low) % 12
                        p += {0: 0, 1: tones[2] - (12 if p + 7 > low + 14 else 0), 2: 12, 3: tones[1]}[what]
                        self.hit(ch, p, self.now + at, long * hold, vel + (8 if r == 0 else 0))

    def arp(self, program, text, beats, order, step=.5, low=52, vel=60, pan=0, volume=90, hold=1.6):
        """Broken chords: `order` counts through the tones of the chord, upwards."""
        ch, spans = self.channel(program, pan, volume), self.bars(text, beats)
        for t, d, root, tones in spans:
            base = low + (root - low) % 12
            for k in range(int(d / step + .001)):
                o = order[int((t % beats) / step + k + .001) % len(order)]
                self.hit(ch, base + tones[o % len(tones[:3])] + 12 * (o // 3), self.now + t + k * step, step * hold, vel + (7 if k == 0 else 0))

    def drums(self, bars, beats, **parts):
        """name='x..x' with a velocity, for example KICK=('x.x.', 80)."""
        names = {"kick": KICK, "stick": STICK, "snare": SNARE, "tamb": TAMB, "shaker": SHAKER, "block": BLOCK, "block2": BLOCK2, "tom": TOM, "hat": HAT, "clap": CLAP, "triangle": TRIANGLE}
        for name, (pattern, vel) in parts.items():
            for b in range(bars):
                for i, c in enumerate(pattern):
                    if c != ".":
                        self.hit(9, names[name], self.now + b * beats + i * beats / len(pattern), .1, vel + (12 if c == "X" else 0))

    def crash(self, vel=80):
        self.hit(9, CYMBAL, self.now, 1, vel)

    def go(self, beats):
        self.now += beats

    # ------------------------------------------------------------------------------------------------ to a file
    def seconds(self, beat):
        s, last, bpm = 0.0, 0.0, 120
        for at, b in self.tempo:
            if at >= beat:
                break
            s += (at - last) * 60 / bpm
            last, bpm = at, b
        return s + (beat - last) * 60 / bpm

    def midi(self, path, passes=2):
        T = 480
        ev = []
        for k in range(passes):
            off = k * self.now
            for at, bpm in self.tempo:
                ev.append((int((at + off) * T), 0, b"\xff\x51\x03" + int(6e7 / bpm).to_bytes(3, "big")))
            for at, long, ch, p, vel in self.events:
                a, b = int((at + off) * T), int((at + off + long) * T)
                ev.append((a, 2, bytes((0x90 | ch, p, vel))))
                ev.append((max(a + 1, b), 1, bytes((0x80 | ch, p, 0))))
        for program, (ch, room, pan, volume) in self.channels.items():
            ev += [(0, -1, bytes((0xC0 | ch, program))), (0, -1, bytes((0xB0 | ch, 10, 64 + pan))), (0, -1, bytes((0xB0 | ch, 7, volume))), (0, -1, bytes((0xB0 | ch, 91, room)))]
        ev += [(0, -1, bytes((0xB9, 7, 92))), (0, -1, bytes((0xB9, 91, 30)))]
        ev.sort(key=lambda e: (e[0], e[1]))

        def length(n):
            out = [n & 127]
            while n > 127:
                n >>= 7
                out.append(n & 127 | 128)
            return bytes(out[::-1])

        data, last = b"", 0
        for t, _, m in ev:
            data += length(t - last) + m
            last = t
        data += length(0) + b"\xff\x2f\x00"
        path.write_bytes(b"MThd" + struct.pack(">IHHH", 6, 0, 1, T) + b"MTrk" + struct.pack(">I", len(data)) + data)

    def save(self, loud=-18, loop=True):
        """A loop is the second of two passes, so that its start has the echo of its end."""
        OUT.mkdir(parents=True, exist_ok=True)
        mid, wav, ogg = OUT / f"{self.name}.mid", OUT / f"{self.name}.wav", HERE.parent / "data" / f"m_{self.name}.ogg"
        self.midi(mid, 2 if loop else 1)
        subprocess.run(["fluidsynth", "-ni", "-g", "0.6", "-r", "44100", "-o", "synth.reverb.room-size=0.62", "-o", "synth.reverb.level=0.75", "-o", "synth.chorus.active=0", "-F", str(wav), str(FONT), str(mid)], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        long = self.seconds(self.now)
        cut = ["-ss", f"{long:.4f}", "-t", f"{long:.4f}"] if loop else []
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(wav), *cut, "-af", f"loudnorm=I={loud}:TP=-1.5:LRA=11", "-ar", "32000", "-ac", "2", "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "0", str(ogg)], check=True)
        print(f"{self.name}: {long:.0f} s, {ogg.stat().st_size // 1024} KB, {len(self.events)} notes, {len(self.channels)} instruments")


def fits(name, tune, chords, beats):
    """A tune must be as long as its chords."""
    a, b = sum(d for _, d in notes(tune)), len(chords.split("|")) * beats
    assert abs(a - b) < .01, f"{name}: the tune has {a} beats, and the chords have {b}"


def title():
    """A slow waltz from a music box."""
    s = Song("title", 3)
    s.speed(116)
    A = "C5 F5 A5 | G5*2 E5 | F5 D5 A4 | C5*3 | Bb4 D5 F5 | A5*2 G5 | E5 G5 Bb5 | A5*3"
    ac = "F | C | Dm | F | Bb | F | C7 | F"
    B = "A5 A5/2 Bb5/2 C6 | Bb5*2 G5 | A5 F5 D5 | E5*3 | F5 F5/2 G5/2 A5 | G5*2 D5 | E5 F5 G5 | F5*3"
    bc = "F | Gm | Dm | A7 | Bb | Gm | C7 | F"
    under = "F4*3 | E4*3 | F4*3 | A4*3 | F4*3 | C5*3 | Bb4*3 | A4*3"
    for m, c in ((A, ac), (B, bc), (under, ac)):
        fits("title", m, c, 3)
    for n, (m, c) in enumerate([(A, ac), (A, ac), (B, bc), (A, ac)]):
        s.tune(MUSICBOX, m, 92, 12, 12 if n != 2 else 0, 1.4, beats=3, volume=112)
        s.arp(HARP, c, 3, [0, 1, 2, 3, 2, 1], .5, 48, 44, -20)
        if n > 0:
            s.bass(PIZZ, c, 3, [(0, 0, 1.4)], 36, 74, volume=104)
            s.comp(CELESTA, c, 3, [1, 2], 60, 40, 26, 84, .6)
        if n in (1, 3):
            s.tune(CLARINET, under, 52, -12, 0, .98, beats=3, volume=84)
        if n >= 2:
            s.pads(STRINGS, c, 3, 53, 40)
            s.tune(FLUTE, m, 58, -24, 0, .96, beats=3, volume=84)
        if n > 0:
            s.drums(8, 3, triangle=("x.....", 26), shaker=("..x.x.", 22))
        s.go(24)
    s.save(-19)


def race1():
    """Quiet feet at night: a swing tune."""
    s = Song("race1", 5)
    s.speed(152)
    s.swing = .15
    A = "E4/2 G4/2 B4 A4/2 G4/2 E4 | r/2 E4/2 G4 B4 D5 | C5/2 B4/2 A4 G4/2 A4/2 F#4 | E4*2 r*2 | E4/2 G4/2 B4 A4/2 G4/2 E4 | r/2 G4/2 B4 D5 E5 | G5/2 E5/2 D5/2 B4/2 C5/2 A4/2 F#4 | E4 E5 r*2"
    ac = "Em | Em | Am B7 | Em | Em | G | G D7 | Em"
    B = "B4*1.5 C5/2 B4 A4 | G4*1.5 A4/2 B4*2 | A4*1.5 B4/2 C5 B4 | A4/2 G4/2 F#4 D#4*2 | B4*1.5 C5/2 B4 G4 | E5*1.5 D5/2 B4*2 | C5/2 B4/2 A4/2 G4/2 F#4/2 A4/2 D#5 | E5*3 r"
    bc = "Em | G | Am | B7 | Em | C | Am B7 | Em"
    fits("race1", A, ac, 4)
    fits("race1", B, bc, 4)
    for n, (m, c) in enumerate([(A, ac), (A, ac), (B, bc), (A, ac)]):
        s.bass(BASS, c, 4, [(0, 0, .9), (1, 1, .9), (2, 2, .9), (3, 1, .9)], 28, 92, volume=118)
        s.drums(8, 4, hat=("x..x..x..x..".replace("x..x..", "x..x.x"), 40), stick=("...x.....x..", 58), kick=("x.....x.....", 58), shaker=("x..x..x..x..", 24))
        s.comp(PIZZ, c, 4, [1, 3] if n != 2 else [.5, 1.5, 2.5, 3.5], 55, 66, 22, 100, .3)
        if n == 0:
            s.tune(CLARINET, m, 92, -12, 0, .7)
        elif n == 1:
            s.tune(CLARINET, m, 84, -12, 0, .7)
            s.tune(XYLO, m, 70, 20, 12, .6, volume=88)
            s.tune(BASSOON, m, 58, 0, -12, .6, volume=88)
        elif n == 2:
            s.tune(TROMBONE, m, 70, -16, 0, .9, volume=88)
            s.tune(CELESTA, m, 74, 20, 12, .9)
            s.crash(40)
        else:
            s.tune(TRUMPET, m, 62, 10, 12, .6, volume=78)
            s.tune(CLARINET, m, 80, -12, 0, .7)
            s.tune(XYLO, m, 66, 20, 12, .6, volume=86)
        s.go(32)
    s.save(-18)


def race2():
    """A bright tune with a guitar on the light beats."""
    s = Song("race2", 7)
    s.speed(168)
    A = "D5/2 F#5/2 A5 F#5/2 A5/2 D6 | C#6/2 A5/2 E5 A5*2 | B5/2 G5/2 D5 B5/2 A5/2 G5 | A5/2 F#5/2 E5/2 D5/2 E5*2 | D5/2 F#5/2 A5 F#5/2 A5/2 D6 | C#6/2 A5/2 E5 A5*2 | B5/2 A5/2 G5/2 F#5/2 E5/2 F#5/2 G5/2 C#5/2 | D5 F#5 D5 r"
    ac = "D | A | G | D A | D | A | G A | D"
    B = "F#5*1.5 E5/2 D5 B4 | G5*1.5 F#5/2 E5*2 | E5*1.5 F#5/2 G5 A5 | F#5/2 E5/2 D5/2 C#5/2 A4*2 | B4/2 C#5/2 D5 F#5*2 | G5/2 F#5/2 E5 B5*2 | A5/2 G5/2 F#5/2 E5/2 C#5/2 E5/2 G5 | F#5 D5 D5 r"
    bc = "Bm | Em | A | D A | Bm | Em | A7 | D"
    fits("race2", A, ac, 4)
    fits("race2", B, bc, 4)
    for n, (m, c) in enumerate([(A, ac), (A, ac), (B, bc), (B, bc), (A, ac)]):
        s.bass(TUBA, c, 4, [(0, 0, .8), (1, 1, .8), (2, 0, .8), (3, 1, .8)], 31, 80, volume=104)
        s.bass(BASS, c, 4, [(0, 0, .8), (1, 1, .8), (2, 2, .8), (3, 1, .8)], 28, 76)
        s.comp(STEEL, c, 4, [.5, 1.5, 2.5, 3.5], 57, 76, -26, 100, .22)
        s.comp(ACCORDION, c, 4, [.5, 1.5, 2.5, 3.5], 59, 48, 26, 80, .2)
        s.drums(8, 4, kick=("x...x...x...x...", 64), snare=("....x.......x..." if n % 2 == 0 else "....x.......x.xx", 58), hat=("..x...x...x...x.", 46), tamb=("....x.......x...", 34 if n > 0 else 1))
        if n in (0, 1, 4):
            s.tune(XYLO, m, 88, 14, 0, .6, volume=104)
        if n in (1, 4):
            s.tune(TRUMPET, m, 60, -14, 0, .6, volume=78)
        if n == 2:
            s.tune(CLARINET, m, 88, -8, 0, .9)
        if n == 3:
            s.tune(CLARINET, m, 72, -8, 0, .9)
            s.tune(FLUTE, m, 72, 18, 12, .9)
        if n in (0, 2, 4):
            s.crash(48)
        s.go(32)
    s.save(-18)


def race3():
    """A tune for the kitchen and the bath, with marimba and a round bass."""
    s = Song("race3", 9)
    s.speed(132)
    A = "A4/2 C5/2 D5/2 E5/2 r/2 E5/2 G5 | E5/2 D5/2 C5/2 A4/2 r/2 A4/2 G4 | A4/2 C5/2 D5/2 E5/2 r/2 G5/2 A5 | G5/2 E5/2 D5/2 C5/2 D5*2 | A4/2 C5/2 D5/2 E5/2 r/2 E5/2 G5 | A5/2 G5/2 E5/2 D5/2 r/2 C5/2 D5 | E5/2 D5/2 C5/2 A4/2 B4/2 C5/2 G#4 | A4*2 r*2"
    ac = "Am | Am | Am7 | G | Am | D7 | F E | Am"
    B = "C5*1.5 D5/2 E5 G5 | F5*1.5 E5/2 C5*2 | D5*1.5 E5/2 F5 A5 | G5/2 F5/2 E5/2 D5/2 B4*2 | C5*1.5 D5/2 E5 G5 | A5*1.5 G5/2 F5*2 | E5/2 F5/2 E5/2 D5/2 C5/2 B4/2 G#4 | A4*3 r"
    bc = "C | F | Dm | G | C | F | E7 | Am"
    fits("race3", A, ac, 4)
    fits("race3", B, bc, 4)
    ROUND, KEYS = 33, 7
    for n, (m, c) in enumerate([(A, ac), (A, ac), (B, bc), (A, ac)]):
        s.bass(ROUND, c, 4, [(0, 0, .7), (.75, 0, .3), (1.5, 2, .4), (2, 0, .7), (2.75, 1, .3), (3.5, 2, .4)], 28, 88, volume=110)
        s.comp(KEYS, c, 4, [.5, 1.25, 2.5, 3.25], 57, 54, -24, 84, .15)
        s.drums(8, 4, kick=("x.....x.x.x.....", 74), snare=("....x..x....x...", 58), hat=("x.x.x.x.x.x.x.xx", 40), clap=("....x.......x...", 40 if n else 1), block=("..x...x...x.x...", 30))
        s.tune(MARIMBA, m, 92, 10, 0 if n != 2 else 12, .8, volume=116)
        if n in (1, 3):
            s.tune(FLUTE, m, 70, -16, 12, .7, volume=90)
        if n == 2:
            s.pads(STRINGS, c, 4, 55, 46)
            s.tune(TRUMPET, m, 60, -14, 0, .9, volume=78)
            s.crash(44)
        if n == 3:
            s.tune(XYLO, m, 58, 26, 12, .6, volume=80)
        s.go(32)
    s.save(-18)


def race4():
    """A fast ride for the castle, the doll house and the snow."""
    s = Song("race4", 11)
    s.speed(196)
    A = "D5/2 F5/2 A5/2 A5 F5/2 | G5/2 Bb5/2 G5/2 E5 C5/2 | F5/2 A5/2 F5/2 D5 A4/2 | Bb4/2 C5/2 D5/2 E5*1.5 | D5/2 F5/2 A5/2 A5 F5/2 | G5/2 Bb5/2 D6/2 C6 Bb5/2 | A5/2 G5/2 F5/2 E5/2 F5/2 C#5/2 | D5*3"
    ac = "Dm | Gm C | F Dm | Bb C | Dm | Gm C7 | Dm A | Dm"
    B = "A5*1.5 G5 F5/2 | E5*1.5 C5*1.5 | D5*1.5 E5 F5/2 | G5*3 | A5*1.5 Bb5 A5/2 | G5*1.5 D5*1.5 | F5/2 E5/2 D5/2 C#5/2 D5/2 E5/2 | D5*3"
    bc = "F | C | Dm Bb | C | F | Gm | Dm A | Dm"
    fits("race4", A, ac, 3)
    fits("race4", B, bc, 3)
    for n, (m, c) in enumerate([(A, ac), (A, ac), (B, bc), (B, bc), (A, ac), (A, ac)]):
        s.bass(PIZZ, c, 3, [(0, 0, 1), (1.5, 1, 1)], 36, 90, volume=112)
        s.bass(BASS, c, 3, [(0, 0, 1.2), (1.5, 0, 1.2)], 28, 70)
        s.arp(HARP, c, 3, [0, 1, 2, 3, 2, 1], .5, 50, 54, 24)
        s.drums(8, 3, kick=("x..x..", 60), snare=("..x..x" if n % 2 else "...x..", 34), tamb=("x.xx.x", 32 if n > 0 else 18), triangle=("x.....", 26))
        if n in (0, 4):
            s.tune(FLUTE, m, 90, -10, 0, .85, beats=1.5)
        if n in (1, 5):
            s.tune(VIOLIN, m, 82, -14, 0, .85, beats=1.5, grace=.15)
            s.tune(GLOCK, m, 48, 22, 12, .8, beats=1.5, volume=76)
        if n == 2:
            s.tune(HORN, m, 84, 0, -12, .95, beats=1.5, volume=110)
            s.pads(STRINGS, c, 3, 57, 44)
        if n == 3:
            s.tune(HORN, m, 74, 0, -12, .95, beats=1.5, volume=100)
            s.tune(VIOLIN, m, 76, -14, 0, .95, beats=1.5)
            s.pads(STRINGS, c, 3, 57, 48)
        if n in (0, 2, 4):
            s.crash(42)
        s.go(24)
    s.save(-18)


def morning():
    """The podium, and the end of the game."""
    s = Song("morning", 13)
    s.speed(124)
    A = "G4/2 C5/2 E5 G5*2 | A5/2 G5/2 E5 C5*2 | D5/2 E5/2 F5 A5 G5 | E5*3 r | G4/2 C5/2 E5 G5*2 | A5/2 B5/2 C6 A5*2 | G5/2 E5/2 F5/2 D5/2 B4 D5 | C5*3 r"
    ac = "C | Am | Dm G | C | C | F | G7 | C"
    B = "E5*1.5 F5/2 G5*2 | F5*1.5 E5/2 D5*2 | E5*1.5 D5/2 C5 A4 | B4*3 r | C5/2 D5/2 E5/2 F5/2 G5 C6 | A5*1.5 G5/2 F5*2 | E5/2 G5/2 F5/2 D5/2 B4 D5 | C5*3 r"
    bc = "C | Dm | Am | G | C | F | G7 | C"
    fits("morning", A, ac, 4)
    fits("morning", B, bc, 4)
    for n, (m, c) in enumerate([(A, ac), (B, bc), (A, ac)]):
        s.bass(TUBA, c, 4, [(0, 0, 1), (2, 1, 1)], 31, 76, volume=92)
        s.bass(PIZZ, c, 4, [(0, 0, .8), (1, 1, .8), (2, 2, .8), (3, 1, .8)], 36, 80, volume=104)
        s.comp(STEEL, c, 4, [1, 1.5, 3, 3.5], 57, 56, -24, 90, .3)
        s.drums(8, 4, kick=("x.......x.......", 62), snare=("....x..x....x...", 44), shaker=("x.xxx.xxx.xxx.xx", 30), tamb=("....x.......x...", 36))
        s.tune(VIOLIN if n != 1 else OBOE, m, 86, -10, 0, .92)
        s.tune(GLOCK, m, 52, 24, 12, .9, volume=80)
        if n > 0:
            s.tune(FLUTE, m, 66, 16, 12, .92, volume=88)
            s.pads(STRINGS, c, 4, 55, 46)
        if n == 2:
            s.tune(TRUMPET, m, 62, 0, 0, .8, volume=82)
        s.crash(44)
        s.go(32)
    s.save(-18)


def win():
    """A short call for the end of a race."""
    s = Song("win", 15)
    s.speed(150)
    for who, up, vel in ((TRUMPET, 0, 92), (HORN, -12, 84), (GLOCK, 12, 70), (XYLO, 0, 70)):
        s.tune(who, "G4/2 G4/2 C5/2 E5/2 G5 E5/2 G5/2 C6*4", vel, 0, up, .9)
    s.pads(STRINGS, "C | F G | C | C", 2, 55, 70)
    s.bass(TUBA, "C | F G | C | C", 2, [(0, 0, .8), (1, 0, .8)], 31, 92)
    s.drums(2, 2, snare=("x.xxx.xx", 66), kick=("x...x...", 80))
    s.go(4)
    s.crash(96)
    s.go(7)
    s.save(-17, loop=False)


if __name__ == "__main__":
    pieces = dict(title=title, race1=race1, race2=race2, race3=race3, race4=race4, morning=morning, win=win)
    for name in sys.argv[1:] or pieces:
        pieces[name]()
