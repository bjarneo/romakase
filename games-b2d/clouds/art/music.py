"""The music of Cloud Shepherd. This writes MIDI files, plays them with FluidSynth, and makes data/m_NAME.ogg.

    python3 art/music.py            all pieces
    python3 art/music.py hills      only these

All tunes are made for this game. Each land has its song two times with the same length: a sleepy one for the dry land and
an awake one for the green land. The game goes from one to the other at the same place of the tune.
The sound font is FluidR3 GM, which has the MIT licence. The folder CLOUDS_TMP keeps the files between the steps.
"""
import os
import random
import struct
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).parent
FONT = Path.home() / "Code/shigure-lofi/sf/FluidR3_GM.sf2"
OUT = Path(os.environ.get("CLOUDS_TMP", "/tmp/clouds-music"))
STEP = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
FLUTE, CLARINET, OCARINA, WHISTLE, PIZZ, STRINGS, HARP = 73, 71, 79, 78, 45, 48, 46
GUITAR, CELESTA, GLOCK, MUSICBOX, VIBES, MARIMBA, KALIMBA, CHOIR, BASS, WARM, BASSOON, BELLS = 24, 8, 9, 10, 11, 12, 108, 52, 32, 89, 70, 14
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
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(wav), *cut, "-af", f"loudnorm=I={loud}:TP=-1.5:LRA=11", "-ar", "32000", "-ac", "2", "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "1.4", str(ogg)], check=True)
        print(f"{self.name}: {long:.0f} s, {ogg.stat().st_size // 1024} KB, {len(self.events)} notes, {len(self.channels)} instruments")


# ---------------------------------------------------------------------------------------------------- the pieces

def hills(awake):
    """A slow waltz."""
    s = Song("hills1" if awake else "hills0", 3)
    s.speed(120)
    a1 = "E5*2 G5 | D5*2 G5 | C5*2 E5 | B4*3 | A4*2 C5 | G4*2 C5 | D5 E5 F5 | D5*3"
    a2 = "E5*2 G5 | D5*2 G5 | C5 D5 E5 | G5*3 | A5*2 F5 | B4 D5 G5 | C5*3 | C5*2 r"
    b1 = "A5*2 C6 | B5*2 G5 | G5*2 E5 | A5*3 | F5*2 A5 | G5 F5 D5 | E5*3 | E5*2 r"
    b2 = "A5*2 C6 | B5*2 G5 | G5 E5 G5 | C6*3 | A5 F5 D5 | B4 D5 F5 | C5*3 | C5*2 r"
    ac1, ac2 = "C | G | Am | Em | F | C | Dm | G", "C | G | Am | Em | F | G | C | C"
    bc1, bc2 = "F | G | Em | Am | F | G | C | C7", "F | G | Em | Am | Dm | G | C | C"
    for n, (m, c) in enumerate(((a1, ac1), (a2, ac2), (b1, bc1), (b2, bc2))):
        if awake:
            s.tune(OCARINA, m, 84, -8, 0, .95)
            s.tune(GLOCK, m, 44, 26, 12, .9)
            if n > 1:
                s.tune(CLARINET, m, 56, -30, -12, .95)
            s.bass(PIZZ, c, 3, [(0, 0, 1)], 36, 82)
            s.comp(GUITAR, c, 3, [1, 2], 55, 56, 24, 88, .6)
            s.pads(STRINGS, c, 3, 55, 40, 0, 70)
            s.drums(8, 3, shaker=("..x.xx", 30), triangle=("x.....", 22), block=("....x.", 26 if n % 2 else 1))
        else:
            s.tune(MUSICBOX, m, 70, 6, 0, 1.4)
            s.arp(HARP, c, 3, [0, 1, 2], 1, 48, 38, -20, 80, 2.4)
            s.pads(WARM, c, 3, 48, 34, 0, 62)
        s.go(24)
    s.save(-20 if awake else -22)


def warm(awake):
    """Wooden sounds for the lands of the sun."""
    s = Song("warm1" if awake else "warm0", 5)
    s.speed(100)
    a = "C5/2 F5/2 A5 F5/2 C5/2 F5 | D5/2 F5/2 Bb5 F5/2 D5/2 F5 | C5/2 F5/2 A5 C6/2 A5/2 F5 | G5*2 E5 C5 | C5/2 F5/2 A5 F5/2 C5/2 F5 | D5/2 F5/2 Bb5 F5/2 D5/2 F5 | E5/2 G5/2 Bb5 G5/2 E5/2 C5 | F5*3 r"
    b = "D5 F5 A5*2 | F5 D5 Bb4*2 | A4 C5 F5*2 | E5 G5 C5*2 | D5 F5 A5*2 | D6 Bb5 F5*2 | E5/2 F5/2 G5 A5/2 G5/2 E5 | C5*3 r"
    ac, bc = "F | Bb | F | C | F | Bb | C | F", "Dm | Bb | F | C | Dm | Bb | C | C"
    for n, (m, c) in enumerate(((a, ac), (b, bc), (a, ac))):
        if awake:
            s.tune(MARIMBA, m, 86, -10, 0, .8)
            s.tune(FLUTE, m, 62, 22, 0 if n == 1 else 12, .9)
            s.bass(BASS, c, 4, [(0, 0, 1), (1.5, 1, .5), (2, 2, 1), (3.5, 1, .5)], 29, 88)
            s.comp(GUITAR, c, 4, [.5, 1.5, 2.5, 3.5], 57, 50, 26, 84, .3)
            s.drums(8, 4, kick=("x.....x.x.......", 58), shaker=("x.xxx.xxx.xxx.xx", 30), block=("...x..x....x..x.", 34), tom=("..............x.", 40), tamb=("....x.......x...", 26))
        else:
            s.tune(KALIMBA, m, 80, 0, 0, 1.3)
            s.arp(HARP, c, 4, [0, 1, 2, 1], 1, 48, 34, -22, 76, 2.2)
            s.pads(WARM, c, 4, 48, 32, 0, 60)
            s.drums(8, 4, shaker=("x.......x.......", 18))
        s.go(32)
    s.save(-20 if awake else -22)


def cool(awake):
    """Bright bells for the mountain and the roofs of the city."""
    s = Song("cool1" if awake else "cool0", 7)
    s.speed(96)
    a1 = "F#5 D5 A5*2 | E5 C#5 A4*2 | D5 F#5 B5*2 | A5 F#5 C#5*2 | B4 D5 G5*2 | F#5 A5 D5*2 | E5 G5 B5 A5/2 G5/2 | E5*4"
    a2 = "F#5 D5 A5*2 | E5 C#5 A4*2 | D5 F#5 B5*2 | A5 F#5 C#5*2 | B4 D5 G5 A5 | B5 A5 G5 E5 | D5*4 | D5*2 r*2"
    b = "B5 G5 D5*2 | C#5 E5 A5*2 | A5 F#5 C#5*2 | D5 F#5 B5*2 | G5 F#5 E5 G5 | F#5 E5 C#5 E5 | D5*4 | D5*2 r*2"
    c1, c2, cb = "D | A | Bm | F#m | G | D | Em | A", "D | A | Bm | F#m | G | A | D | D", "G | A | F#m | Bm | Em | A | D | D"
    for n, (m, c) in enumerate(((a1, c1), (b, cb), (a2, c2))):
        if awake:
            s.tune(WHISTLE, m, 78, -6, 0, .95)
            s.tune(CELESTA, m, 60, 24, 0, .9)
            s.bass(PIZZ, c, 4, [(0, 0, 1), (2, 1, 1)], 36, 82)
            s.comp(GUITAR, c, 4, [1, 2.5, 3], 54, 52, -24, 86, .5)
            s.arp(HARP, c, 4, [0, 1, 2, 3, 2, 1], .5, 50, 36, 18, 74, 1.8)
            s.pads(STRINGS, c, 4, 54, 36, 0, 64)
            s.drums(8, 4, kick=("x.......x.......", 46), shaker=("..x...x...x...x.", 28), triangle=("....x.......x...", 20), stick=("....x.......x...", 26))
        else:
            s.tune(CELESTA, m, 72, 4, 0, 1.4)
            s.arp(HARP, c, 4, [0, 2, 1, 2], 1, 50, 34, -20, 76, 2.4)
            s.pads(CHOIR, c, 4, 50, 26, 0, 50)
        s.go(32)
    s.save(-20 if awake else -22)


def moon(awake):
    s = Song("moon1" if awake else "moon0", 9)
    s.speed(84)
    a = "G5*2 Bb5 D6 | C6*2 A5 F5 | Bb5*2 G5 D5 | F5*4 | G5*2 Bb5 D6 | C6 D6 C6 A5 | Bb5*4 | Bb5*2 r*2"
    b = "Eb5 G5 Bb5*2 | A5 F5 C5*2 | D5 F5 Bb5*2 | A5*2 G5 F5 | Eb5 G5 C6*2 | A5 C6 F5*2 | G5*4 | F5*3 r"
    ac, bc = "Eb | F | Gm | Bb | Eb | F | Bb | Bb", "Eb | F | Bb | F | Cm | F | Eb | F"
    for n, (m, c) in enumerate(((a, ac), (b, bc))):
        if awake:
            s.tune(OCARINA, m, 74, -8, 0, .97)
            s.tune(GLOCK, m, 48, 24, 12, 1.2)
            s.bass(BASS, c, 4, [(0, 0, 1.5), (2, 1, 1), (3, 2, 1)], 34, 76)
            s.arp(VIBES, c, 4, [0, 1, 2, 3, 2, 1], .5, 50, 44, 20, 80, 1.8)
            s.pads(CHOIR, c, 4, 53, 36, 0, 66)
            s.drums(8, 4, kick=("x.........x.....", 42), shaker=("x.x.x.x.x.x.x.x.", 22), triangle=("........x.......", 24))
        else:
            s.tune(MUSICBOX, m, 64, 8, 0, 1.6)
            s.arp(VIBES, c, 4, [0, 2, 1, 2], 1, 50, 30, -18, 74, 2.6)
            s.pads(WARM, c, 4, 46, 34, 0, 62)
        s.go(32)
    s.save(-20 if awake else -22)


def title():
    s = Song("title", 11)
    s.speed(112)
    a = "D5 G5/2 A5/2 B5 G5 | E5 G5/2 A5/2 G5*2 | D5 G5/2 A5/2 B5 D6 | A5*3 r | C6 B5/2 A5/2 G5 E5 | B5 A5/2 G5/2 D5*2 | E5/2 F#5/2 G5 A5 F#5 | G5*3 r"
    b = "E5 G5 C6*2 | B5/2 A5/2 G5 D5*2 | E5 G5 A5/2 B5/2 A5/2 G5/2 | A5*2 D5*2 | E5 G5 C6*2 | B5/2 C6/2 D6 G5*2 | A5 B5/2 A5/2 G5 F#5 | G5*3 r"
    ac, bc = "G | C | G | D | C | G | C D | G", "C | G | Am | D | C | G | D | G"
    for n, (m, c) in enumerate(((a, ac), (b, bc), (a, ac))):
        s.tune(OCARINA if n != 1 else WHISTLE, m, 84, -8, 0, .92)
        if n:
            s.tune(GLOCK, m, 46, 26, 12, .9)
        s.bass(BASS, c, 4, [(0, 0, 1), (2, 1, 1), (3.5, 0, .5)], 31, 84)
        s.comp(GUITAR, c, 4, [1, 1.5, 3], 55, 58, 22, 88, .45)
        s.comp(PIZZ, c, 4, [.5, 2.5], 60, 46, -26, 84, .3)
        s.pads(STRINGS, c, 4, 55, 34, 0, 60)
        s.drums(8, 4, kick=("x.......x.......", 58), shaker=("x.xxx.xxx.xxx.xx", 28), clap=("....x.......x...", 30 if n else 1), triangle=("x...............", 24))
        s.go(32)
    s.save(-19)


def win():
    """The whole land dances."""
    s = Song("win", 13)
    s.speed(132)
    a = "G5/2 G5/2 E5/2 G5/2 C6 G5 | A5/2 A5/2 F5/2 A5/2 G5*2 | G5/2 G5/2 E5/2 G5/2 C6 E6 | D6*3 r | E6/2 D6/2 C6/2 B5/2 A5 C6 | G5/2 A5/2 G5/2 E5/2 C5*2 | D5/2 E5/2 F5 G5/2 A5/2 B5 | C6*3 r"
    ac = "C | F C | C | G | F | C | G | C"
    s.crash(56)
    for n in range(2):
        s.tune(OCARINA, a, 88, -8, 0, .85)
        s.tune(GLOCK, a, 56, 26, 12, .8)
        s.tune(CLARINET, a, 58, -28, -12, .85)
        s.bass(BASS, ac, 4, [(0, 0, 1), (1, 1, 1), (2, 0, 1), (3, 1, 1)], 31, 88)
        s.comp(GUITAR, ac, 4, [.5, 1.5, 2.5, 3.5], 55, 60, 22, 90, .3)
        s.pads(STRINGS, ac, 4, 55, 42, 0, 70)
        s.drums(8, 4, kick=("x...x...x...x...", 66), clap=("....x.......x...", 48), shaker=("x.xxx.xxx.xxx.xx", 36), tamb=("..x...x...x...x.", 34))
        s.go(32)
    s.save(-18)


if __name__ == "__main__":
    names = [n for n in sys.argv[1:]] or ["title", "hills", "warm", "cool", "moon", "win"]
    for n in names:
        if n in ("title", "win"):
            globals()[n]()
        else:
            globals()[n](False)
            globals()[n](True)
