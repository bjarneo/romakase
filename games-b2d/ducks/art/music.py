"""The music of the game. This writes MIDI files, plays them with FluidSynth, and makes data/m_NAME.ogg.

    python3 art/music.py             all pieces
    python3 art/music.py home boss   only these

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
FONT = Path(os.environ.get("SOUNDFONT", Path.home() / "Code/shigure-lofi/sf/FluidR3_GM.sf2"))
OUT = Path(tempfile.gettempdir()) / "duck-armada-music"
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
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(wav), *cut, "-af", f"loudnorm=I={loud}:TP=-1.5:LRA=11", "-ar", "28000", "-ac", "2", "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "0", str(ogg)], check=True)
        print(f"{self.name}: {long:.0f} s, {ogg.stat().st_size // 1024} KB, {len(self.events)} notes, {len(self.channels)} instruments")


# ---------------------------------------------------------------------------------------------------- the pieces
HARPSICHORD, OCARINA, WHISTLE, VIBES, NYLON = 6, 79, 78, 11, 24

SHANTY = "A4/2 D5/2 D5/2 D5/2 E5/2 F#5/2 | G5 F#5/2 E5*1.5 | E5/2 F#5/2 G5/2 A5/2 G5/2 E5/2 | F#5*1.5 D5*1.5 | A4/2 D5/2 D5/2 D5/2 E5/2 F#5/2 | G5 A5/2 B5*1.5 | A5/2 G5/2 F#5/2 E5/2 D5/2 C#5/2 | D5*1.5 r*1.5"
SHANTY_C = "D | G A | A7 | D | D | G | A7 | D"
CHORUS = "B5 B5/2 A5*1.5 | G5 G5/2 F#5*1.5 | E5/2 F#5/2 G5/2 B5/2 A5/2 G5/2 | F#5*1.5 A5*1.5 | B5 B5/2 D6*1.5 | A5 F#5/2 D5*1.5 | G5/2 F#5/2 E5/2 A5/2 G5/2 C#5/2 | D5*1.5 r*1.5"
CHORUS_C = "G D | Em D | A7 | D | G | D | Em A7 | D"


def shanty(name, bpm, plan, bells, loud):
    """The song of the pirate ducks, in six eighths."""
    s = Song(name, 3)
    s.speed(bpm)
    for n, (m, c, who) in enumerate(plan):
        if who in (0, 1, 3):
            s.tune(ACCORDION, m, 88, -8, 0, .88, beats=1.5, volume=104, grace=.14)
        if who in (1, 2):
            s.tune(WHISTLE, m, 74, 22, 0, .9, beats=1.5, volume=88)
        if who in (2, 3):
            s.tune(FIDDLE, m, 74, -22, 0, .88, beats=1.5, volume=92)
        if who == 3:
            s.tune(TRUMPET, m, 60, 12, 0, .8, beats=1.5, volume=72)
        if bells:
            s.tune(GLOCK, m, 42, 28, 12, .9, beats=1.5, volume=74)
        s.bass(PIZZ, c, 3, [(0, 0, 1), (1.5, 1, 1)], 36, 90, volume=112)
        s.bass(TUBA, c, 3, [(0, 0, .8), (1.5, 1, .8)], 29, 64, volume=88)
        s.comp(STEEL, c, 3, [0, 1, 1.5, 2.5], 55, 50, -26, 80, .3)
        if n:
            s.comp(ACCORDION, c, 3, [1, 2.5], 57, 42, 18, 78, .3)
        s.drums(8, 3, tom=("x.....", 66), kick=("x..x..", 60), clap=("...x..", 50 if n else 1), tamb=("x.xx.x", 34 + 4 * min(n, 3)))
        if n in (2, 4):
            s.crash(44)
        s.go(24)
    s.save(loud)


def title():
    shanty("title", 172, [(SHANTY, SHANTY_C, 0), (SHANTY, SHANTY_C, 1), (CHORUS, CHORUS_C, 2), (SHANTY, SHANTY_C, 3), (CHORUS, CHORUS_C, 3), (SHANTY, SHANTY_C, 1)], False, -18)


def end():
    shanty("end", 152, [(CHORUS, CHORUS_C, 3), (SHANTY, SHANTY_C, 1), (CHORUS, CHORUS_C, 2), (SHANTY, SHANTY_C, 3)], True, -18)


def home():
    """The bath at home: plucked, light and a little cheeky."""
    s = Song("home", 5)
    s.speed(118)
    A = "E5/2 G5/2 r/2 E5/2 C5 r/2 C5/2 | D5/2 E5/2 F5/2 D5/2 B4 r | F5/2 A5/2 r/2 F5/2 D5 r/2 D5/2 | E5/2 F5/2 G5/2 E5/2 C5 r | E5/2 G5/2 r/2 E5/2 C6 B5/2 A5/2 | G5/2 F5/2 A5/2 F5/2 D5 r | G5/2 F5/2 E5/2 D5/2 B4/2 D5/2 F5/2 B4/2 | C5 E5/2 G5/2 C6 r"
    ac = "C | G7 | Dm | C | C Am | Dm | G7 | C"
    B = "A4/2 C5/2 E5/2 A5/2 G5 E5 | F5/2 E5/2 D5/2 C5/2 D5*2 | G4/2 B4/2 D5/2 G5/2 F5 D5 | E5/2 D5/2 C5/2 B4/2 C5*2 | A4/2 C5/2 E5/2 A5/2 C6 A5 | B5/2 A5/2 G5/2 F#5/2 G5*2 | A5/2 r/2 F5/2 r/2 D5/2 E5/2 F5 | G5*2 G5/2 A5/2 B5"
    bc = "Am | Dm | G7 | C | Am | Em | Dm | G7"
    for n, (m, c, who) in enumerate([(A, ac, 0), (B, bc, 1), (A, ac, 2), (B, bc, 3), (A, ac, 3)]):
        if who in (0, 2):
            s.tune(MARIMBA, m, 92, 10, 0, .6, volume=116)
        if who in (1, 3):
            s.tune(WHISTLE, m, 78, -14, 0, .88, volume=92)
        if who in (2, 3):
            s.tune(CLARINET, m, 72, 18, 0, .8, volume=88)
        s.bass(PIZZ, c, 4, [(0, 0, .8), (1.5, 0, .4), (2, 1, .8), (3, 1, .4), (3.5, 2, .4)], 36, 90, volume=116)
        s.comp(NYLON, c, 4, [.5, 1.5, 2.5, 3.5], 57, 58, -22, 92, .24)
        s.drums(8, 4, kick=("x.....x.x.......", 62), stick=("....x.......x...", 46), shaker=("x.xxx.xxx.xxx.xx", 32), block=("..x...x...x..x..", 34 if n else 1), triangle=("....x.......x...", 26 if n > 1 else 1))
        s.go(32)
    s.save(-19)


def castle():
    """The bath of the king: a harpsichord and a bassoon."""
    s = Song("castle", 6)
    s.speed(122)
    A = "D5 A4/2 D5/2 F5 E5/2 D5/2 | C#5 A4/2 C#5/2 E5 D5/2 C#5/2 | D5/2 E5/2 F5/2 G5/2 A5 F5 | E5/2 F5/2 E5/2 C#5/2 A4*2 | D5 A4/2 D5/2 F5 E5/2 D5/2 | G5 D5/2 G5/2 Bb5 A5/2 G5/2 | F5/2 E5/2 D5/2 F5/2 E5/2 D5/2 C#5/2 E5/2 | D5*2 r*2"
    ac = "Dm | A7 | Dm F | A7 | Dm | Gm | Dm A7 | Dm"
    B = "F5 C5/2 F5/2 A5 G5/2 F5/2 | G5 C5/2 E5/2 G5 F5/2 E5/2 | D5/2 F5/2 Bb5/2 F5/2 D5/2 F5/2 Bb5 | A5/2 G5/2 F5/2 E5/2 F5*2 | F5 C5/2 F5/2 A5 G5/2 F5/2 | E5/2 G5/2 C6/2 G5/2 E5 C5 | D5/2 E5/2 F5/2 D5/2 G5/2 F5/2 E5/2 D5/2 | C#5 E5 A5*2"
    bc = "F | C7 | Bb | C7 F | F | C7 | Bb Gm | A7"
    for n, (m, c, who) in enumerate([(A, ac, 0), (B, bc, 1), (A, ac, 2), (B, bc, 3), (A, ac, 3)]):
        if who in (0, 2, 3):
            s.tune(HARPSICHORD, m, 86, 12, 0, .8, volume=104)
        if who in (1, 2):
            s.tune(OBOE, m, 74, -14, 0, .86, volume=88)
        if who in (0, 3):
            s.tune(BASSOON, m, 84, -10, -12, .8, volume=104)
        if who == 3:
            s.tune(TRUMPET, m, 58, 20, 0, .78, volume=70)
        s.bass(PIZZ, c, 4, [(0, 0, .8), (1, 1, .8), (2, 0, .8), (3, 1, .8)], 36, 88, volume=112)
        s.bass(CELLO, c, 4, [(0, 0, 1.8), (2, 1, 1.8)], 33, 58, volume=88)
        s.arp(HARP, c, 4, [0, 1, 2, 3, 2, 1, 2, 1], .5, 55, 46, 24, 84, .9)
        s.drums(8, 4, tom=("x.....x.x.......", 58), tamb=("....x.......x.x.", 44), snare=("x...x.xxx...x.xx", 22 if n else 1))
        s.go(32)
    s.save(-19)


def garden():
    """The pool in the garden: an ocarina and guitars in the sun."""
    s = Song("garden", 7)
    s.speed(130)
    A = "B4/2 D5/2 G5 r/2 F#5/2 E5/2 D5/2 | E5 C5 r/2 D5/2 E5/2 G5/2 | F#5/2 A5/2 r/2 F#5/2 D5 E5/2 F#5/2 | G5*1.5 D5/2 B4 r | B4/2 D5/2 G5 r/2 F#5/2 G5/2 A5/2 | B5 G5/2 E5/2 C5 E5 | D5/2 E5/2 F#5/2 A5/2 C6/2 A5/2 F#5/2 D5/2 | G5*2 r*2"
    ac = "G | C | D7 | G | G | Em C | D7 | G"
    B = "E5/2 G5/2 B5*1.5 A5/2 G5 | D5/2 G5/2 B5*1.5 A5/2 G5 | C5/2 E5/2 A5*1.5 G5/2 E5 | F#5/2 G5/2 A5/2 F#5/2 D5*2 | E5/2 G5/2 B5*1.5 C6/2 B5 | A5/2 G5/2 E5/2 G5/2 D5*2 | C5/2 E5/2 G5/2 C6/2 B5/2 A5/2 G5/2 E5/2 | D5/2 E5/2 F#5/2 G5/2 A5*2"
    bc = "Em | G | Am | D7 | Em | G | C Am | D7"
    for n, (m, c, who) in enumerate([(A, ac, 0), (B, bc, 1), (A, ac, 2), (B, bc, 3), (A, ac, 3)]):
        if who in (0, 2):
            s.tune(OCARINA, m, 88, -10, 0, .88, volume=104)
        if who in (1, 3):
            s.tune(CLARINET, m, 82, 12, 0, .88, volume=100)
        if who in (2, 3):
            s.tune(FIDDLE, m, 62, 24, 0, .85, volume=78)
        s.bass(BASS, c, 4, [(0, 0, 1), (1.5, 0, .4), (2, 1, 1), (3.5, 1, .4)], 31, 84, volume=108)
        s.comp(STEEL, c, 4, [0, 1, 1.5, 2.5, 3, 3.5], 55, 52, -26, 88, .34)
        s.arp(NYLON, c, 4, [0, 2, 1, 2, 3, 2, 1, 2], .5, 59, 42, 26, 78, .9)
        s.drums(8, 4, kick=("x.....x.x.......", 58), clap=("....x.......x...", 34), shaker=("x.xxx.xxx.xxx.xx", 36), tamb=("..x...x...x...x.", 30 if n else 1))
        s.go(32)
    s.save(-19)


def spa():
    """The hotel spa: a soft bossa with bars of metal and a flute."""
    s = Song("spa", 9)
    s.speed(128)
    A = "A5*1.5 G5/2 E5 C5 | D5/2 E5/2 G5 E5*2 | Bb5*1.5 A5/2 F5 D5 | E5/2 F5/2 G5 C5*2 | A5*1.5 C6/2 A5 F5 | G5/2 A5/2 Bb5 D6*2 | C6/2 Bb5/2 A5/2 G5/2 E5/2 G5/2 Bb5/2 D5/2 | F5*3 r"
    ac = "Fmaj7 | Am7 Dm7 | Gm7 | C7 | Fmaj7 | Gm7 | C7 | Fmaj7"
    B = "D6*1.5 C6/2 A5 F5 | G5/2 A5/2 Bb5/2 A5/2 G5*2 | C6*1.5 Bb5/2 G5 E5 | F5/2 G5/2 A5/2 G5/2 F5*2 | D6*1.5 C6/2 A5 F5 | B5/2 A5/2 G5/2 F5/2 D5*2 | E5/2 G5/2 Bb5/2 C6/2 Bb5/2 G5/2 E5/2 G5/2 | C5*2 C5/2 E5/2 G5"
    bc = "Dm7 | Gm7 | C7 | Fmaj7 | Dm7 | G7 | C7 | C7"
    for n, (m, c, who) in enumerate([(A, ac, 0), (B, bc, 1), (A, ac, 2), (B, bc, 3), (A, ac, 2)]):
        if who in (0, 2, 3):
            s.tune(VIBES, m, 88, 12, 0, .95, volume=116)
        if who in (1, 2, 3):
            s.tune(FLUTE, m, 74, -14, 0, .92, volume=92)
        s.bass(BASS, c, 4, [(0, 0, 1.3), (1.5, 1, .4), (2, 1, 1.3), (3.5, 0, .4)], 31, 86, volume=110)
        s.comp(NYLON, c, 4, [0, 1, 1.5, 2.5, 3.5], 57, 56, -22, 96, .5)
        if n:
            s.pads(STRINGS, c, 4, 57, 38, volume=70)
        s.drums(8, 4, kick=("x.....x.x.....x.", 54), stick=("x..x..x...x..x..", 40), shaker=("xxxxxxxxxxxxxxxx", 26), triangle=("....x.......x...", 22))
        s.go(32)
    s.save(-19)


def boss():
    """A boss comes: fast, with brass, but not too dark."""
    s = Song("boss", 12)
    s.speed(152)
    A = "A4/2 A4/4 A4/4 C5/2 E5/2 D#5/2 E5/2 C5 | F5/2 E5/2 D5/2 C5/2 B4 G#4 | A4/2 A4/4 A4/4 C5/2 E5/2 A5/2 G#5/2 A5 | B5/2 A5/2 G#5/2 F5/2 E5*2 | D5/2 D5/4 D5/4 F5/2 A5/2 G#5/2 A5/2 F5 | E5/2 E5/4 E5/4 A5/2 C6/2 B5/2 A5/2 E5 | F5/2 E5/2 D#5/2 E5/2 G#5/2 B5/2 D6/2 B5/2 | A5 E5 A4 r"
    ac = "Am | Dm E7 | Am | E7 | Dm | Am | F E7 | Am"
    B = "C6*1.5 B5/2 A5 E5 | F5/2 G5/2 A5/2 B5/2 C6*2 | B5*1.5 A5/2 G5 D5 | E5/2 F5/2 G5/2 A5/2 B5*2 | A5*1.5 G5/2 F5 C5 | D5/2 E5/2 F5/2 G5/2 A5 D5 | E5/2 G#5/2 B5/2 G#5/2 D6/2 B5/2 G#5/2 E5/2 | A5/2 r/2 E5/2 r/2 E5/2 F5/2 F#5/2 G#5/2"
    bc = "Am | F | G | Em | F | Dm | E7 | Am E7"
    for n, (m, c, who) in enumerate([(A, ac, 0), (A, ac, 1), (B, bc, 2), (A, ac, 3), (B, bc, 3)]):
        if who in (0, 1):
            s.tune(ACCORDION, m, 88, -10, 0, .8, volume=104)
        if who in (1, 3):
            s.tune(XYLO, m, 74, 24, 12, .4, volume=88)
        if who in (2, 3):
            s.tune(TRUMPET, m, 84, 10, 0, .82, volume=92)
            s.tune(TROMBONE, m, 66, -20, -12, .82, volume=80)
        s.bass(TUBA, c, 4, [(0, 0, .5), (.5, 0, .4), (1, 1, .5), (2, 0, .5), (2.5, 0, .4), (3, 1, .5)], 29, 88, volume=108)
        s.bass(PIZZ, c, 4, [(k, (0, 1)[k % 2], .6) for k in range(4)], 36, 74)
        s.comp(STRINGS, c, 4, [.5, 1.5, 2.5, 3.5], 57, 56, 18, 88, .3)
        s.drums(8, 4, kick=("x...x...x...x...", 78), snare=("..x.x.x...x.x.xx", 44), tom=("x.....x.x.....x.", 60), hat=("x.x.x.x.x.x.x.x.", 34), tamb=("....x.......x...", 48 if n else 1))
        if n in (0, 2, 4):
            s.crash(60)
        s.go(32)
    s.save(-18)


def duel():
    """A hornpipe for four ships."""
    s = Song("duel", 14)
    s.speed(138)
    A = "G5/2 F#5/4 G5/4 B5/2 G5/2 D5/2 G5/2 B4/2 D5/2 | E5/2 D5/4 E5/4 G5/2 E5/2 C5/2 E5/2 A4/2 C5/2 | D5/2 F#5/2 A5/2 C6/2 B5/2 A5/2 G5/2 F#5/2 | G5/2 B5/2 G5/2 D5/2 B4 r | G5/2 F#5/4 G5/4 B5/2 G5/2 D5/2 G5/2 B4/2 D5/2 | E5/2 D5/4 E5/4 G5/2 E5/2 C5/2 E5/2 A4/2 C5/2 | D5/2 F#5/2 A5/2 C6/2 B5/2 A5/2 G5/2 A5/2 | G5 G5/2 G5/2 G5 r"
    ac = "G | C Am | D7 | G | G | C Am | D7 | G"
    B = "B5/2 A5/4 B5/4 D6/2 B5/2 G5/2 B5/2 A5/2 G5/2 | A5/2 G5/4 A5/4 C6/2 A5/2 F#5/2 A5/2 G5/2 F#5/2 | G5/2 F#5/4 G5/4 B5/2 G5/2 E5/2 G5/2 F#5/2 E5/2 | D5/2 E5/2 F#5/2 G5/2 A5 D5 | B5/2 A5/4 B5/4 D6/2 B5/2 G5/2 B5/2 A5/2 G5/2 | A5/2 G5/4 A5/4 C6/2 A5/2 F#5/2 A5/2 G5/2 F#5/2 | G5/2 E5/2 C5/2 E5/2 D5/2 F#5/2 A5/2 C6/2 | B5/2 G5/2 A5/2 F#5/2 G5 r"
    bc = "G | D | Em | D7 | G | D | C D7 | G"
    for n, (m, c, who) in enumerate([(A, ac, 0), (A, ac, 1), (B, bc, 2), (A, ac, 3), (B, bc, 3)]):
        if who in (0, 1, 3):
            s.tune(FIDDLE, m, 84, -14, 0, .8, volume=104)
        if who in (1, 2):
            s.tune(WHISTLE, m, 76, 18, 0, .8, volume=90)
        if who in (2, 3):
            s.tune(ACCORDION, m, 78, 8, 0, .8, volume=92)
        s.bass(PIZZ, c, 4, [(0, 0, .8), (1, 1, .8), (2, 0, .8), (3, 1, .8)], 36, 92, volume=116)
        s.comp(STEEL, c, 4, [.5, 1.5, 2.5, 3.5], 55, 58, -26, 92, .3)
        s.drums(8, 4, kick=("x...x...x...x...", 70), clap=("....x.......x...", 48), tamb=("x.xxx.xxx.xxx.xx", 34), block=("..x...x...x...x.", 34 if n else 1))
        if n in (2, 4):
            s.crash(50)
        s.go(32)
    s.save(-18)


def win():
    """A short song after a fight."""
    s = Song("win", 17)
    s.speed(160)
    m = "D5/2 D5/2 E5/2 F#5/2 G5 E5/2 A5/2 | B5/2 A5/2 G5/2 C#6/2 D6*2"
    s.tune(ACCORDION, m, 92, -8, 0, .85, volume=108)
    s.tune(TRUMPET, m, 84, 10, 0, .8, volume=92)
    s.tune(WHISTLE, m, 70, 22, 0, .85, volume=80)
    s.tune(GLOCK, "r*4 | r*2 D6/4 F#6/4 A6/4 D7/4 r", 64, 28, 0, .9)
    s.bass(TUBA, "D G | G D", 4, [(0, 0, .8), (1, 1, .8), (2, 0, .8), (3, 1, .8)], 31, 90)
    s.drums(2, 4, snare=("x.x.x.xxx.x.x...", 46), kick=("x...x...x...x...", 74), tamb=("x.x.x.x.x.x.xxxx", 40), clap=("....x.......x...", 50))
    s.now = 6
    s.crash(80)
    s.go(4)
    s.save(-17, False)


ALL = {"title": title, "home": home, "castle": castle, "garden": garden, "spa": spa, "boss": boss, "duel": duel, "end": end, "win": win}
if __name__ == "__main__":
    for name in [a for a in sys.argv[1:] if a in ALL] or ALL:
        ALL[name]()
