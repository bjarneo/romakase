"""The music of the game. This writes MIDI files, plays them with FluidSynth, and makes data/m_NAME.ogg.

    python3 art/music.py             all pieces
    python3 art/music.py act1 act2   only these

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
OUT = Path(tempfile.gettempdir()) / "shadow-theatre-music"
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
# The tune of the moon. Each piece has it in its own way.
MOON = "A4*2 D5 | F#5*2 E5 | D5*2 B4 | A4*3 | G4*2 B4 | D5*2 C#5 | B4*2 A4 | F#4*3 | A4*2 D5 | F#5*2 G5 | A5*2 F#5 | D5*3 | G5*2 E5 | C#5*2 B4/2 C#5/2 | D5*3 | r*3"
MC = "D | D | Bm | F#m | G | G | Em | D | D | Bm | F#m | Bm | Em | A7 | D | D"


def title():
    """A waltz: the lamps go on, and the toys take their places."""
    s = Song("title", 3)
    s.speed(152)
    B = "B4 D5 F#5 | A5*2 G5 | F#5 E5 D5 | E5*3 | G4 B4 E5 | G5*2 F#5 | E5 D5 C#5 | D5*3 | B4 D5 F#5 | B5*2 A5 | G5 F#5 E5 | F#5*3 | G5 F#5 E5 | A5*2 C#5 | D5*3 | r*3"
    bc = "Bm | Bm | G | A | Em | Em | A7 | D | Bm | Bm | G | F#m | Em | A7 | D | A7"

    def band(c, level):
        s.bass(PIZZ, c, 3, [(0, 0, 1)], 38, 88, volume=112)
        s.comp(HARP if level < 2 else PIZZ, c, 3, [1, 2], 57, 54, 18, 88, .6)
        s.drums(16, 3, triangle=("x.....", 38), tamb=("..x.x.", 24 + 8 * level), kick=("x.....", 50 if level else 1))
        if level > 1:
            s.pads(STRINGS, c, 3, 55, 46, -14, 84)

    for n, (m, c, who) in enumerate([(MOON, MC, 0), (B, bc, 1), (MOON, MC, 2)]):
        s.tune(MUSICBOX if who == 0 else CLARINET if who == 1 else VIOLIN, m, 92 if who else 100, -10, 12 if who == 0 else 0, .95, beats=3, volume=108)
        if who == 2:
            s.tune(CELESTA, m, 74, 24, 12, .8, beats=3)
        if who == 1:
            s.tune(GLOCK, m, 40, 24, 12, .5, beats=3, volume=70)
        band(c, n)
        s.go(48)
    s.save(-18)


def act1():
    """The nursery: a march of small wooden toys."""
    s = Song("act1", 5)
    s.speed(112)
    A = "C5/2 A4/2 F4/2 A4/2 C5 F5 | E5/2 D5/2 C5/2 D5/2 C5*2 | Bb4/2 D5/2 F5 D5/2 Bb4/2 D5 | C5/2 A4/2 G4/2 A4/2 F4*2 | C5/2 A4/2 F4/2 A4/2 C5 F5 | G5/2 F5/2 E5/2 F5/2 D5*2 | C5/2 D5/2 E5/2 C5/2 G5 E5 | F5*2 r*2"
    ac = "F | Am F | Bb | C7 F | F | G7 G | C7 | F"
    B = "D5 F5/2 A5/2 G5/2 F5/2 E5/2 D5/2 | C5 E5/2 G5/2 F5/2 E5/2 D5/2 C5/2 | Bb4 D5/2 F5/2 E5/2 D5/2 C5/2 Bb4/2 | A4 C5 F5*2 | D5 F5/2 A5/2 G5/2 F5/2 E5/2 D5/2 | C5 E5/2 G5/2 A5 G5 | F5/2 E5/2 D5/2 F5/2 E5/2 D5/2 C5/2 B4/2 | C5*2 r/2 C5/2 D5/2 E5/2"
    bc = "Dm | Am | Bb | F | Dm | C | G7 | C7"

    def band(c, level):
        s.bass(PIZZ, c, 4, [(0, 0, .8), (1, 1, .6), (2, 0, .8), (3, 1, .6)], 36, 88, volume=112)
        s.comp(MARIMBA, c, 4, [.5, 1.5, 2.5, 3.5], 57, 48, 22, 86, .3)
        s.drums(8, 4, block=("x...x...x...x.x.", 40), shaker=("..x...x...x...x.", 34), snare=("....x.......x.xx", 30 if level else 1), kick=("x.......x.......", 60))

    for n, (m, c, who) in enumerate([(A, ac, 0), (A, ac, 1), (B, bc, 2), (A, ac, 1)]):
        s.tune(XYLO if who == 0 else BASSOON if who == 2 else CLARINET, m, 90, -8, -12 if who == 2 else 0, .72, volume=108, grace=.08)
        if who:
            s.tune(GLOCK, m, 58, 24, 12, .5, volume=84)
        if who == 2:
            s.tune(FLUTE, m, 62, 14, 0, .8, volume=92)
        band(c, n)
        s.go(32)
    s.save(-19)


def act2():
    """The forest at night: a flute, a harp, and leaves in the wind."""
    s = Song("act2", 8)
    s.speed(156)
    A = "E4 B4 E5 | D5*2 B4 | C5 B4 A4 | B4*3 | G4 B4 D5 | C5*2 A4 | F#4 G4 A4 | B4*3 | E4 B4 E5 | G5*2 F#5 | E5 D5 B4 | D5*3 | C5 B4 A4 | F#4*2 D#4 | E4*3 | r*3"
    ac = "Em | Em | Am | Em | G | Am | D | Bm | Em | Em | G | G | Am | B7 | Em | Em"
    B = "G5*2 F#5/2 E5/2 | D5*2 B4 | E5*2 D5/2 C5/2 | B4*3 | A4 C5 E5 | G5*2 E5 | F#5 E5 D5 | E5*3 | G5*2 A5/2 G5/2 | F#5*2 D5 | E5 G5 E5 | C5*3 | A4 B4 C5 | D#5*2 F#5 | E5*3 | r*3"
    bc = "Em | G | C | G | Am | C | D | Em | C | D | Em | Am | Am | B7 | Em | Em"

    def band(c, level):
        s.arp(HARP, c, 3, [0, 1, 2, 3, 2, 1], .5, 52, 54, 16, 96, 1.6)
        s.bass(PIZZ, c, 3, [(0, 0, 1.2)], 40, 74, volume=100)
        s.drums(16, 3, shaker=("x.xx.x", 24 + 6 * level), block2=("....x.", 26), kick=("x.....", 40 if level else 1))
        if level > 1:
            s.pads(STRINGS, c, 3, 52, 44, -18, 84)

    for n, (m, c, who) in enumerate([(A, ac, 0), (B, bc, 1), (A, ac, 2)]):
        s.tune((FLUTE, OBOE, FLUTE)[who], m, 90, -10, 12 if who != 1 else 0, .93, beats=3, volume=106, grace=.1)
        if who:
            s.tune(CELESTA if who == 1 else CLARINET, m, 54, 24, 12 if who == 1 else 0, .8, beats=3, volume=84)
        band(c, n)
        s.go(48)
    s.save(-19)


def act3():
    """The sea: an accordion on waves."""
    s = Song("act3", 11)
    s.speed(168)
    A = "F4 Bb4 D5 | F5*2 D5 | Eb5 D5 C5 | D5*3 | G4 C5 Eb5 | G5*2 Eb5 | D5 C5 A4 | Bb4*3 | F4 Bb4 D5 | F5*2 G5 | A5 G5 F5 | G5*3 | Eb5 F5 G5 | F5*2 A4 | Bb4*3 | r*3"
    ac = "Bb | Bb | F7 | Bb | Cm | Cm | F7 | Bb | Bb | Bb | Dm | Eb | Eb | F7 | Bb | Bb"
    B = "D5 F5 Bb5 | A5*2 F5 | G5 F5 D5 | F5*3 | Eb5 G5 C6 | Bb5*2 G5 | A5 G5 F5 | D5*3 | G5 F5 Eb5 | Bb5*2 G5 | F5 D5 Bb4 | D5*3 | C5 D5 Eb5 | F5*2 A4 | Bb4*3 | r*3"
    bc = "Gm | Dm | Gm | Bb | Cm | Eb | F | Bb | Eb | Eb | Bb | Gm | Cm | F7 | Bb | F7"

    def band(c, level):
        s.bass(PIZZ, c, 3, [(0, 0, 1)], 34, 86, volume=110)
        s.comp(GUITAR, c, 3, [1, 2], 57, 48, 20, 88, .4)
        s.arp(HARP, c, 3, [0, 1, 2, 3, 4, 3], .5, 58, 38, -22, 80, 1.4)
        s.drums(16, 3, triangle=("x.....", 32), shaker=("x..x.x", 24), tamb=("..x.x.", 26 if level else 1))

    for n, (m, c, who) in enumerate([(A, ac, 0), (B, bc, 1), (A, ac, 2)]):
        s.tune((ACCORDION, CLARINET, ACCORDION)[who], m, 84, -8, 0, .95, beats=3, volume=100)
        if who:
            s.tune(GLOCK if who == 2 else FLUTE, m, 56, 24, 12 if who == 2 else 0, .8, beats=3, volume=84)
        band(c, n)
        s.go(48)
    s.save(-19)


def act4():
    """The castle: a harpsichord, and two voices for the two lamps."""
    s = Song("act4", 14)
    s.speed(104)
    HARPSI = 6
    A = "D5/2 A4/2 F5/2 A4/2 E5/2 A4/2 F5/2 D5/2 | C#5/2 A4/2 E5/2 A4/2 A5 G5/2 F5/2 | E5/2 G4/2 C5/2 E5/2 G5 F5/2 E5/2 | F5*2 A5 r | D5/2 Bb4/2 F5/2 Bb4/2 G5/2 Bb4/2 A5/2 G5/2 | F5/2 A4/2 D5/2 F5/2 A5 F5 | G5/2 F5/2 E5/2 D5/2 C#5/2 D5/2 E5/2 C#5/2 | D5*3 r"
    ac = "Dm | A7 | C | F | Bb | Dm | Gm A7 | Dm"
    B = "F5*2 C5 A4 | Bb4 D5 F5*2 | E5*2 C5 G4 | A4 C5 E5*2 | D5*2 Bb4 G4 | A4 D5 F5 A5 | G5 E5 C#5 A4 | D5*3 r"
    bc = "F | Bb | C | Am | Gm | Dm | A7 | Dm"

    def band(c, level):
        s.bass(CELLO, c, 4, [(0, 0, 1.8), (2, 1, 1.8)], 38, 70, -10, 98, .95)
        s.bass(PIZZ, c, 4, [(0, 0, .8), (1, 2, .5), (2, 1, .8), (3, 2, .5)], 38, 72, volume=100)
        s.arp(HARPSI, c, 4, [0, 2, 1, 3, 2, 1, 2, 1], .5, 55, 46, 20, 80, .8)
        s.drums(8, 4, triangle=("x...............", 34), tamb=("....x.......x...", 26), kick=("x.......x.......", 52 if level else 1))
        if level > 1:
            s.pads(STRINGS, c, 4, 53, 46, -20, 84)

    for n, (m, c, who) in enumerate([(A, ac, 0), (B, bc, 1), (A, ac, 2), (B, bc, 3)]):
        s.tune((HARPSI, OBOE, VIOLIN, FLUTE)[who], m, 88, -10, 0, .85, volume=100)
        if who in (1, 3):
            s.tune(BELLS, m, 40, 26, 0, .9, volume=78)
        if who == 2:
            s.tune(CELESTA, m, 60, 26, 12, .7, volume=88)
        band(c, n)
        s.go(32)
    s.save(-19)


def end():
    """The moon is back: its tune as a lullaby, and then with everybody."""
    s = Song("end", 21)
    s.speed(104)
    s.tune(MUSICBOX, MOON, 92, 10, 12, .95, beats=3, volume=108)
    s.arp(HARP, MC, 3, [0, 1, 2, 3, 2, 1], .5, 50, 46, -14, 92, 1.7)
    s.go(48)
    s.speed(116)
    s.tune(VIOLIN, MOON, 92, -10, 0, .97, beats=3, volume=108)
    s.tune(FLUTE, MOON, 66, 18, 12, .95, beats=3, volume=92)
    s.pads(STRINGS, MC, 3, 50, 56, -20, 92)
    s.pads(CHOIR, MC, 3, 57, 44, 20, 80)
    s.arp(HARP, MC, 3, [0, 1, 2, 3, 4, 3], .5, 50, 48, -14, 92, 1.7)
    s.bass(CELLO, MC, 3, [(0, 0, 2.8)], 38, 70, 0, 100, .97)
    s.drums(16, 3, triangle=("x.....", 40), kick=("x.....", 46))
    s.go(48)
    s.save(-18)


def win():
    """The moon is caught: a short flourish."""
    s = Song("win", 2)
    s.speed(150)
    s.tune(CLARINET, "A4/2 D5/2 F#5/2 A5/2 G5/2 F#5/2 E5/2 G5/2 F#5*2 D5*2", 96, -8, 0, .85)
    s.tune(GLOCK, "A4/2 D5/2 F#5/2 A5/2 G5/2 F#5/2 E5/2 G5/2 F#5*2 D5*2", 84, 14, 12, .8)
    s.comp(PIZZ, "D | A7 | D", 4, [0, 1, 2, 3], 50, 76, 0, 110, .4)
    s.pads(STRINGS, "D | A7 | D", 4, 55, 56)
    s.go(10)
    s.save(-17, False)


ALL = {f.__name__: f for f in (title, act1, act2, act3, act4, end, win)}
for name in sys.argv[1:] or ALL:
    ALL[name]()
