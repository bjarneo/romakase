"""The music of the game. This writes MIDI files, plays them with FluidSynth, and makes data/m_NAME.ogg.

    python3 art/music.py             all pieces
    python3 art/music.py cave ship   only these

All tunes are made for this game. The sound font is FluidR3 GM, which has the MIT licence.
"""
import os
import random
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).parent
# Set SOUNDFONT to the FluidR3 GM file.
FONT = Path(os.environ.get("SOUNDFONT", "/usr/share/soundfonts/FluidR3_GM.sf2"))
OUT = Path(tempfile.gettempdir()) / "dragon-kitchen-music"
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
        self.name, self.tempo, self.events, self.now, self.dice, self.channels = name, [], [], 0.0, random.Random(seed), {}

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
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(wav), *cut, "-af", f"loudnorm=I={loud}:TP=-1.5:LRA=11", "-ar", "32000", "-ac", "2", "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "0.3", str(ogg)], check=True)
        print(f"{self.name}: {long:.0f} s, {ogg.stat().st_size // 1024} KB, {len(self.events)} notes, {len(self.channels)} instruments")


# ---------------------------------------------------------------------------------------------------- the pieces

def title():
    """A quick dance in six eighths for the cooks."""
    s = Song("title", 3)
    s.speed(176)
    A = "A4/2 B4/2 C5/2 E5/2 D5/2 C5/2 | B4/2 C5/2 D5/2 F5/2 E5/2 D5/2 | C5/2 E5/2 A5/2 G#5/2 A5/2 B5/2 | A5*1.5 E5*1.5 | A4/2 B4/2 C5/2 E5/2 D5/2 C5/2 | B4/2 C5/2 D5/2 F5/2 E5/2 D5/2 | C5/2 B4/2 A4/2 B4/2 C5/2 G#4/2 | A4*1.5 r*1.5"
    ac = "Am | Dm | Am E7 | Am | Am | Dm | Am E7 | Am"
    B = "E5 C5/2 G5 E5/2 | F5 D5/2 A5 F5/2 | G5/2 A5/2 G5/2 F5/2 E5/2 D5/2 | E5*1.5 C5*1.5 | A5 F5/2 C6 A5/2 | G5 E5/2 C6 G5/2 | F5/2 E5/2 D5/2 B4/2 C5/2 D5/2 | C5*1.5 E5*1.5"
    bc = "C | F | G7 | C | F | C | G7 | C E7"

    def band(c, level):
        s.bass(PIZZ, c, 3, [(0, 0, 1), (1.5, 1, 1)], 36, 88, volume=112)
        s.bass(TUBA, c, 3, [(0, 0, .8), (1.5, 1, .8)], 29, 58, volume=80)
        s.comp(ACCORDION, c, 3, [.5, 1, 2, 2.5], 57, 48, 22, 82, .26)
        s.drums(8, 3, tamb=("x.xx.x", 36 + 8 * level), kick=("x..x..", 62), block=("..x..x", 34 * level + 1), clap=("...x..", 40 if level > 1 else 1))

    for n, (m, c, who) in enumerate([(A, ac, 0), (A, ac, 1), (B, bc, 2), (B, bc, 3), (A, ac, 3), (A, ac, 1)]):
        if who in (0, 1):
            s.tune(CLARINET, m, 88, -12, 0, .86, beats=1.5, grace=.12)
        if who in (1, 3):
            s.tune(XYLO, m, 74, 22, 12, .5, beats=1.5, volume=92)
        if who in (2, 3):
            s.tune(ACCORDION, m, 84, 8, 0, .9, beats=1.5, volume=96)
        if who == 3:
            s.tune(VIOLIN, m, 70, -22, 12, .86, beats=1.5)
        band(c, (0, 1, 1, 2, 2, 2)[n])
        if n in (2, 4):
            s.crash(42)
        s.go(24)
    s.save(-18)


def cave():
    """Warm and round: a marimba, a bassoon and a pizzicato bass, like a pot that cooks slowly."""
    s = Song("cave", 5)
    s.speed(108)
    A = "G4/2 r/2 Bb4/2 C5/2 D5 G4/2 r/2 | F4/2 r/2 A4/2 Bb4/2 C5*2 | Bb4/2 r/2 D5/2 Eb5/2 F5 D5/2 r/2 | C5/2 Bb4/2 A4/2 F4/2 G4*2 | G4/2 r/2 Bb4/2 C5/2 D5 G5/2 r/2 | F5/2 r/2 D5/2 Bb4/2 C5*2 | Eb5/2 D5/2 C5/2 Bb4/2 A4/2 C5/2 F#4/2 A4/2 | G4*2 r*2"
    ac = "Gm | F | Bb | F Gm | Gm | Bb F | Cm D7 | Gm"
    B = "Bb4 D5/2 F5/2 r/2 F5/2 G5/2 F5/2 | Eb5 G5/2 Bb5/2 r/2 G5/2 Eb5 | D5 F5/2 Bb5/2 r/2 A5/2 G5/2 F5/2 | G5/2 F5/2 Eb5/2 C5/2 D5*2 | Eb5 G5/2 Bb5/2 r/2 A5/2 G5 | D5 F5/2 A5/2 r/2 G5/2 F5 | Eb5/2 D5/2 C5/2 Eb5/2 D5/2 C5/2 Bb4/2 A4/2 | Bb4*2 F#4*2"
    bc = "Bb | Eb | Bb | Eb Bb | Eb | Bb F | Cm F7 | Bb D7"

    def band(c, level):
        s.bass(PIZZ, c, 4, [(0, 0, .8), (1.5, 0, .4), (2, 1, .8), (3.5, 1, .4)], 34, 92, volume=116)
        s.bass(BASS, c, 4, [(0, 0, .8), (2, 1, .8)], 29, 62)
        s.arp(MARIMBA, c, 4, [0, 2, 1, 2, 3, 2, 1, 2], .5, 55, 56, 24, 92, .9)
        if level:
            s.comp(GUITAR, c, 4, [1, 2.5, 3], 55, 50, -26, 82, .3)
        s.drums(8, 4, kick=("x.....x.x.......", 62), block=("..x...x...x..x..", 36), shaker=("x.x.x.x.x.x.x.xx", 30 + 6 * level), stick=("....x.......x...", 44 if level else 1))

    for n, (m, c, who) in enumerate([(A, ac, 0), (B, bc, 2), (A, ac, 1), (B, bc, 3)]):
        if who in (0, 1):
            s.tune(BASSOON, m, 92, -10, 0, .7, volume=108)
        if who in (1, 3):
            s.tune(XYLO, m, 58, 20, 12, .4, volume=80)
        if who in (2, 3):
            s.tune(CLARINET, m, 80, 10, 0, .85)
        band(c, n > 0)
        s.go(32)
    s.save(-19)


def ship():
    """A song of the sea, with an accordion and a whistle."""
    s = Song("ship", 8)
    s.speed(168)
    A = "D5 D5/2 D5/2 E5/2 F#5/2 | G5 D5/2 B4 D5/2 | E5 C5/2 E5/2 G5/2 E5/2 | D5*1.5 B4*1.5 | D5 D5/2 D5/2 E5/2 F#5/2 | G5 A5/2 B5 G5/2 | A5/2 G5/2 E5/2 D5 F#5/2 | G5*1.5 r*1.5"
    ac = "G | G | C | G | G | G | D7 | G"
    B = "B5 B5/2 B5/2 A5/2 G5/2 | A5 A5/2 A5/2 G5/2 E5/2 | G5 G5/2 G5/2 E5/2 D5/2 | E5*1.5 D5*1.5 | B5 B5/2 B5/2 A5/2 G5/2 | A5 B5/2 C6 A5/2 | B5/2 A5/2 G5/2 A5/2 F#5/2 D5/2 | G5*1.5 r*1.5"
    bc = "Em | D | C | G | Em | Am | D7 | G"

    def band(c, level):
        s.bass(PIZZ, c, 3, [(0, 0, 1), (1.5, 1, 1)], 36, 88, volume=108)
        s.bass(TUBA, c, 3, [(0, 0, .8), (1.5, 1, .8)], 29, 62, volume=88)
        s.comp(STEEL, c, 3, [0, 1, 1.5, 2.5], 55, 50, -26, 80, .3)
        s.comp(ACCORDION, c, 3, [1, 2.5], 57, 44, 18, 78, .3)
        s.drums(8, 3, tom=("x.....", 64), kick=("x..x..", 58), clap=("...x..", 34 + 8 * level), shaker=("x.xx.x", 34))

    for n, (m, c, who) in enumerate([(A, ac, 0), (A, ac, 1), (B, bc, 2), (A, ac, 1), (B, bc, 3), (A, ac, 3)]):
        if who in (0, 1, 3):
            s.tune(ACCORDION, m, 86, -8, 0, .88, beats=1.5, volume=100, grace=.16)
        if who in (1, 2):
            s.tune(FLUTE, m, 74, 22, 12, .86, beats=1.5, grace=.2)
        if who in (2, 3):
            s.tune(VIOLIN, m, 76, -20, 0, .88, beats=1.5)
        band(c, n > 1)
        s.go(24)
    s.save(-19)


def cloud():
    """A light waltz with bells, high in the air."""
    s = Song("cloud", 11)
    s.speed(152)
    A = "A5*2 F5 | C5*2 F5 | G5*2 Bb5 | A5*3 | D6*2 A5 | Bb5*2 G5 | G5/2 A5/2 Bb5 G5 | F5*2 C5 | A5*2 F5 | C5*2 F5 | G5*2 Bb5 | C6*3 | D6*2 Bb5 | A5*2 F5 | G5 Bb5 E5 | F5*3"
    ac = "F | F | C7 | F | Dm | Gm | C7 | F | F | F | C7 | F | Bb | F | C7 | F"
    B = "D5 F5 Bb5 | A5*2 F5 | C5 E5 G5 | F5*3 | D5 F5 Bb5 | D6*2 C6 | A5 G5 E5 | C5*3 | D5 F5 Bb5 | A5*2 F5 | C5 E5 G5 | A5*3 | Bb5 A5 G5 | F5 E5 D5 | C5 E5 G5 | F5*3"
    bc = "Bb | F | C7 | F | Bb | Bb | C7 | C7 | Bb | F | C7 | F | Gm | Dm | C7 | F"

    def band(c, level):
        s.bass(PIZZ, c, 3, [(0, 0, 1)], 34, 86, volume=112)
        s.bass(BASS, c, 3, [(0, 0, 1.6)], 29, 56)
        s.comp(HARP, c, 3, [1, 2], 57, 58, 20, 96, .5)
        s.drums(16, 3, triangle=("x.....", 32), shaker=("..x.x.", 32), kick=("x.....", 44))
        if level:
            s.pads(STRINGS, c, 3, 55, 48)

    for n, (m, c, who) in enumerate([(A, ac, 0), (B, bc, 1), (A, ac, 2)]):
        if who in (0, 2):
            s.tune(CELESTA, m, 88, 12, 0, .95, beats=3, volume=112)
        if who in (1, 2):
            s.tune(FLUTE, m, 78, -14, 0, .95, beats=3)
        if n == 2:
            s.tune(GLOCK, m, 38, 28, 12, .9, beats=3, volume=72)
        band(c, n > 0)
        s.go(48)
    s.save(-19)


def feast():
    """A fast polka for the giant guests."""
    s = Song("feast", 14)
    s.speed(136)
    A = "G5/4 F#5/4 G5/4 E5/4 C5/2 E5/2 | A5/4 G5/4 A5/4 F5/4 C5/2 F5/2 | B5/4 A5/4 G5/4 F5/4 E5/4 D5/4 B4/4 D5/4 | C5/2 E5/2 G5 | G5/4 F#5/4 G5/4 E5/4 C5/2 E5/2 | A5/4 G5/4 A5/4 B5/4 C6/2 A5/2 | G5/4 E5/4 F5/4 D5/4 B4/2 D5/2 | C5/2 G5/2 C6"
    ac = "C | F | G7 | C | C | F | G7 | C"
    B = "E5 A5/2 C6/2 | B5/4 A5/4 G#5/4 A5/4 E5 | F5 A5/2 D6/2 | C6/4 B5/4 A5/4 B5/4 C6 | D6/2 B5/2 G5/2 B5/2 | C6/2 G5/2 E5/2 G5/2 | F5/4 E5/4 D5/4 F5/4 A5/2 G#5/2 | A5/2 B5/2 G5"
    bc = "Am | Am E7 | Dm | F G7 | G7 | C | Dm E7 | Am G7"

    def band(c, level):
        s.bass(TUBA, c, 2, [(0, 0, .8), (1, 1, .8)], 29, 84, volume=100)
        s.comp(ACCORDION, c, 2, [.5, 1.5], 57, 56, 22, 90, .22)
        s.comp(TROMBONE, c, 2, [.5, 1.5], 50, 44, -24, 76, .2)
        s.drums(8, 2, kick=("x...x...", 74), snare=("..x...x.", 46), hat=("x.x.x.x.", 34), tamb=("..x...xx", 30 + 10 * level))

    for n, (m, c, who) in enumerate([(A, ac, 0), (A, ac, 1), (B, bc, 2), (B, bc, 3), (A, ac, 1), (A, ac, 3)]):
        if who in (0, 1):
            s.tune(CLARINET, m, 88, -12, 0, .8, volume=104)
        if who in (1, 3):
            s.tune(XYLO, m, 72, 24, 12, .4, volume=88)
        if who in (2, 3):
            s.tune(TRUMPET, m, 76, 10, 0, .78, volume=88)
        band(c, n > 0)
        if n in (0, 2, 4):
            s.crash(52)
        s.go(16)
    s.save(-18)


def win():
    """The end of a good day."""
    s = Song("win", 17)
    s.speed(150)
    s.tune(TRUMPET, "G5/2 G5/2 A5/2 B5/2 C6*2 | A5/2 C6/2 B5/2 D6/2 C6*2.5", 96, 0, 0, .85)
    s.tune(XYLO, "G5/2 G5/2 A5/2 B5/2 C6*2 | A5/2 C6/2 B5/2 D6/2 C6*2.5", 76, 20, 12, .5)
    s.tune(GLOCK, "r*2 C6/4 E6/4 G6/4 C7/4 r | r*2 C6/4 E6/4 G6/4 C7*1.5", 60, 28, 0, .9)
    s.tune(CLARINET, "E5/2 E5/2 F5/2 G5/2 G5*2 | F5/2 A5/2 G5/2 F5/2 E5*2.5", 80, -18, 0, .85)
    s.bass(TUBA, "C C | F C", 4, [(0, 0, .8), (1, 1, .8), (2, 0, 1.6)], 31, 88)
    s.drums(2, 4, snare=("x.xxx...x.xxx...", 48), kick=("x...x...x...x...", 74), tamb=("....x.x.x.x.xxxx", 44))
    s.now = 2
    s.crash(70)
    s.now = 6
    s.crash(80)
    s.go(4)
    s.save(-17, False)


def oops():
    """The day needs another try. It is soft and not sad for long."""
    s = Song("oops", 18)
    s.speed(118)
    s.tune(BASSOON, "E4/2 Eb4/2 D4/2 C4/2 r | E4/2 G4/2 C5*1.5", 92, 0, 0, .8, volume=112)
    s.tune(CELESTA, "r*3 | E5/2 G5/2 C6*1.5", 78, 16, 0, .9)
    s.bass(PIZZ, "C | C", 3, [(0, 0, .8), (1, 1, .8)], 36, 84)
    s.go(6)
    s.save(-18, False)


ALL = {"title": title, "cave": cave, "ship": ship, "cloud": cloud, "feast": feast, "win": win, "oops": oops}
if __name__ == "__main__":
    for name in [a for a in sys.argv[1:] if a in ALL] or ALL:
        ALL[name]()
