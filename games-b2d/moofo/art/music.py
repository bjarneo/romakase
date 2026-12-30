"""The music of the game. This writes MIDI files, plays them with FluidSynth, and makes data/m_NAME.ogg.

    python3 art/music.py              all pieces
    python3 art/music.py corn city    only these
    python3 art/music.py -c           show where notes rub against each other

All tunes are made for this game: a whistle that sounds like an old film about space, and a banjo from the farm.
The sound font is FluidR3 GM, which has the MIT licence.
"""
import random
import struct
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).parent
FONT = Path.home() / "Code/shigure-lofi/sf/FluidR3_GM.sf2"
OUT = Path.home() / ".cache/romakase-b2d/moofo/music"
STEP = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
FLUTE, OBOE, CLARINET, BASSOON, HORN, TRUMPET, TROMBONE, TUBA = 73, 68, 71, 70, 60, 56, 57, 58
VIOLIN, FIDDLE, CELLO, PIZZ, STRINGS, HARP, TREMOLO = 40, 110, 42, 45, 48, 46, 44
ACCORDION, GUITAR, STEEL, CELESTA, GLOCK, MUSICBOX, MARIMBA, BELLS, CHOIR, TAIKO, TIMPANI, BASS, XYLO, WHISTLE, BANJO, KALIMBA, VIBES, HARMONICA, OCARINA, UPRIGHT, HALO, SAX = 21, 24, 25, 8, 9, 10, 12, 14, 52, 116, 47, 32, 13, 78, 105, 108, 11, 22, 79, 32, 94, 66
KICK, STICK, SNARE, TAMB, SHAKER, BLOCK, BLOCK2, TOM, CYMBAL, HAT, TRIANGLE, CLAP, COWBELL = 36, 37, 38, 54, 70, 76, 77, 41, 49, 42, 81, 39, 56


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
        names = {"kick": KICK, "stick": STICK, "snare": SNARE, "tamb": TAMB, "shaker": SHAKER, "block": BLOCK, "block2": BLOCK2, "tom": TOM, "hat": HAT, "clap": CLAP, "triangle": TRIANGLE, "cowbell": COWBELL}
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
        if "-c" in sys.argv:
            return check(self, 3 if self.name == "snow" else 4)
        self.midi(mid, 2 if loop else 1)
        subprocess.run(["fluidsynth", "-ni", "-g", "0.6", "-r", "44100", "-o", "synth.reverb.room-size=0.62", "-o", "synth.reverb.level=0.75", "-o", "synth.chorus.active=0", "-F", str(wav), str(FONT), str(mid)], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        long = self.seconds(self.now)
        cut = ["-ss", f"{long:.4f}", "-t", f"{long:.4f}"] if loop else []
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(wav), *cut, "-af", f"loudnorm=I={loud}:TP=-1.5:LRA=11", "-ar", "44100", "-ac", "2", "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "1.8", str(ogg)], check=True)
        print(f"{self.name}: {long:.0f} s, {ogg.stat().st_size // 1024} KB, {len(self.events)} notes, {len(self.channels)} instruments")


# ---------------------------------------------------------------------------------------------------- the pieces

def farm_band(s, c, bars, full, low=33):
    s.bass(TUBA, c, 4, [(0, 0, 1), (2, 1, 1)], low, 80, volume=92)
    s.comp(BANJO, c, 4, [1, 1.5, 3, 3.5] if full else [1, 3], 57, 60, -26, 84, .35)
    s.drums(bars, 4, kick=("x.......x.......", 64), stick=("....x.......x...", 54), shaker=("x.x.x.x.x.x.x.x.", 30), cowbell=("..............x." if full else "............x...", 42))


def title():
    s = Song("title", 3)
    s.speed(116)
    space = "E5*3 D#5/2 E5/2 | C5*2 A4*2 | D5*3 C5/2 D5/2 | B4*4 | C5*3 B4/2 C5/2 | A4*2 F4*2 | E4*2 G#4*2 | A4*4"
    sc = "Am | Am | G | G | F | Dm | E | Am"
    barn = "G4/2 A4/2 C5 C5/2 D5/2 E5 | G5/2 E5/2 D5/2 C5/2 A4 G4 | A4/2 C5/2 F5 E5/2 D5/2 C5 | E5/2 D5/2 C5/2 A4/2 G4*2 | G4/2 A4/2 C5 C5/2 D5/2 E5 | G5/2 A5/2 G5/2 E5/2 C5 A4 | D5/2 E5/2 D5/2 C5/2 B4 G4 | C5*3 r"
    bc = "C | C | F | C | C | Am | G | C"
    for n in range(2):
        s.tune(WHISTLE, space, 84, 8, 0, .99, volume=96)
        s.pads(HALO, sc, 4, 52, 40, 0, 64)
        s.arp(PIZZ, sc, 4, [0, 1, 2, 1], .5, 52, 56, -22)
        s.bass(UPRIGHT, sc, 4, [(0, 0, 1), (1.5, 0, .5), (2, 1, 1)], 33, 80)
        s.drums(8, 4, block=("x.....x...x.....", 46), shaker=("..x...x...x...x.", 34), kick=("x.......x.......", 50 if n else 30))
        s.go(32)
        s.tune(BANJO, barn, 86, -8, 0, .8, volume=100)
        if n:
            s.tune(WHISTLE, "E5*4 | C5*4 | A4*4 | G4*4 | C5*4 | E5*4 | D5*2 B4*2 | C5*3 r", 58, 14, 12, .98, volume=96)
            s.tune(HARMONICA, barn, 58, 20, 0, .8, volume=74)
        farm_band(s, bc, 8, n == 1)
        s.go(32)
    s.save(-18)


def meadow():
    s = Song("meadow", 5)
    s.speed(122)
    A = "D5/2 B4/2 G4/2 B4/2 D5 G5 | F#5/2 E5/2 D5/2 B4/2 A4*2 | C5/2 B4/2 A4/2 C5/2 E5 C5 | B4/2 A4/2 G4/2 A4/2 B4*2 | D5/2 B4/2 G4/2 B4/2 D5 G5 | A5/2 G5/2 E5/2 D5/2 E5*2 | D5/2 C5/2 B4/2 A4/2 G4 F#4 | G4*3 r"
    ac = "G | D | C | G | G | C | D | G"
    B = "E5*2 G5 E5 | D5*2 B4*2 | C5*2 E5 C5 | D5*4 | E5*2 G5 A5 | B5*2 G5*2 | A5 G5 E5 F#5 | G5*3 r"
    bc = "C | G | Am | D | C | G | D | G"
    under = "B4*4 | A4*4 | E4*4 | D4*4 | B4*4 | C5*4 | A4*4 | B4*3 r"
    for n, (m, c, lead) in enumerate(((A, ac, BANJO), (A, ac, BANJO), (B, bc, WHISTLE), (A, ac, FIDDLE), (B, bc, WHISTLE))):
        s.tune(lead, m, 82, -6 if lead == BANJO else 10, 0, .84 if lead == BANJO else .97, volume=98)
        if n in (1, 3):
            s.tune(WHISTLE, under, 48, 20, 12, .98)
        if n in (2, 4):
            s.arp(BANJO, c, 4, [0, 1, 2, 3, 2, 1, 2, 1], .5, 55, 58, -18)
        farm_band(s, c, 8, n in (1, 3, 4), 31)
        s.go(32)
    s.save(-19)


def corn():
    # The way of the old films: low, quiet, and somebody whistles in the field.
    s = Song("corn", 7)
    s.speed(104)
    A = "A4*1.5 C5/2 D5*2 | E5*1.5 D5/2 C5*2 | D5*1.5 E5/2 G5*2 | E5*4 | A5*1.5 G5/2 E5*2 | D5*1.5 E5/2 C5*2 | B4*1.5 C5/2 D5 B4 | A4*4"
    ac = "Am | Am | G | Am | Am | F | G | Am"
    B = "C5 E5 G5 E5 | D5 F#5 A5*2 | C5 E5 G5 A5 | B5*2 A5 G5 | A5*2 E5*2 | F5*2 C5*2 | D5 E5 D5 B4 | A4*4"
    bc = "C | D | C | G | Am | F | G | Am"
    for n, (m, c) in enumerate(((A, ac), (B, bc), (A, ac), (B, bc))):
        s.tune(WHISTLE if n % 2 == 0 else OCARINA, m, 80, 6, 0, .98, volume=100)
        s.arp(KALIMBA, c, 4, [0, 2, 1, 2, 3, 2, 1, 2], .5, 57, 62, -20, 100)
        if n > 1:
            s.arp(MARIMBA, c, 4, [2, 0, 1], .5, 50, 46, 24, 90)
        s.bass(UPRIGHT, c, 4, [(0, 0, 1.4), (1.5, 2, .5), (2.5, 1, .5), (3, 0, .8)], 33, 82)
        s.pads(HALO, c, 4, 52, 36, 0, 58)
        s.drums(8, 4, kick=("x.....x...x.....", 52), stick=("....x.......x...", 46), shaker=("x.xxx.xxx.xxx.xx", 30), cowbell=("..........x.....", 32 if n % 2 else 1), block=("......x.......x.", 34))
        s.go(32)
    s.save(-19)


def snow():
    s = Song("snow", 9)
    s.speed(138)
    A = "C5 F5 A5 | G5*2 E5 | F5 D5 Bb4 | C5*3 | C5 F5 A5 | C6*2 A5 | G5 A5 G5 | F5*3"
    ac = "F | C | Bb | F | F | Am | C | F"
    B = "D5 F5 Bb5 | A5*2 F5 | G5 E5 C5 | F5*3 | D5 F5 Bb5 | C6*2 A5 | G5 E5 C5 | F5*3"
    bc = "Bb | F | C | F | Bb | F | C | F"
    for n, (m, c) in enumerate(((A, ac), (B, bc), (A, ac), (B, bc))):
        s.tune(CELESTA, m, 88, 8, 0, .95, volume=110, beats=3)
        if n > 0:
            s.tune(GLOCK, m, 38, 22, 0, .9, beats=3, volume=80)
        if n in (1, 3):
            s.tune(WHISTLE, "Bb4*3 | A4*3 | G4*3 | A4*3 | Bb4*3 | C5*3 | E5*3 | F5*3", 52, -10, 0, .99, beats=3)
        s.arp(HARP, c, 3, [0, 1, 2, 3, 2, 1], .5, 53, 50, -22, 90)
        s.pads(STRINGS, c, 3, 53, 40, 0, 70)
        s.bass(PIZZ, c, 3, [(0, 0, 1), (2, 1, .8)], 36, 80, volume=104)
        s.drums(8, 3, triangle=("x..........." if n % 2 == 0 else "x.......x...", 40), tamb=("....x...x...", 28), shaker=("x.x.x.x.x.x.", 22))
        s.go(24)
    s.save(-19)


def city():
    s = Song("city", 11)
    s.speed(112)
    A = "D5/2 F5/2 G5 r/2 G5/2 F5/2 D5/2 | C5/2 D5/2 r D5*2 | F5/2 G5/2 A5 r/2 A5/2 G5/2 F5/2 | G5*3 r | D5/2 F5/2 G5 r/2 G5/2 F5/2 D5/2 | C5/2 D5/2 r Bb4*2 | A4/2 Bb4/2 C5 D5 F5 | G5*3 r"
    ac = "Gm | F | Dm | Gm | Gm | Eb | F | Gm"
    B = "Bb5*1.5 A5/2 G5 F5 | D5*1.5 F5/2 G5*2 | A5*1.5 G5/2 F5 C5 | D5*4 | Eb5*1.5 F5/2 G5 Bb5 | A5*1.5 F5/2 D5*2 | C5 D5 F5 A5 | G5*3 r"
    bc = "Gm | Gm | F | Dm | Eb | Dm | F | Gm"
    B = B.replace("Eb5", "D#5")
    for n, (m, c) in enumerate(((A, ac), (B, bc), (A, ac), (B, bc))):
        s.tune(VIBES if n % 2 == 0 else SAX, m, 84, 8, 0 if n % 2 == 0 else -12, .86, volume=104)
        if n == 2:
            s.tune(CLARINET, m, 54, -18, 0, .84)
        if n == 3:
            s.tune(WHISTLE, m, 48, 24, 0, .95)
        s.bass(UPRIGHT, c, 4, [(0, 0, .8), (1, 0, .4), (1.5, 1, .5), (2.5, 2, .4), (3, 1, .8)], 31, 90, volume=112)
        s.comp(GUITAR, c, 4, [.5, 1.5, 2.5, 3.5], 55, 54, -24, 86, .22)
        s.drums(8, 4, kick=("x..x..x...x.....", 72), snare=("....x.......x..x", 44), hat=("x.xxx.xxx.xxx.xx", 38), cowbell=("..x.....x.....x." if n % 2 else "........x.......", 34))
        s.go(32)
    s.save(-19)


def giant():
    s = Song("giant", 13)
    s.speed(132)
    A = "D5*1.5 A4/2 D5 F5 | E5*1.5 C5/2 A4*2 | Bb4*1.5 D5/2 F5 G5 | A5*4 | D5*1.5 A4/2 D5 F5 | G5*1.5 F5/2 E5*2 | F5 D5 E5 C#5 | D5*4"
    ac = "Dm | Am | Bb | F | Dm | C | Dm A | Dm"
    B = "F#5*2 A5*2 | G5*1.5 F#5/2 E5*2 | D5 E5 F#5 G5 | A5*4 | B5*2 A5*2 | A5*1.5 G5/2 F#5*2 | E5 F#5 E5 C#5 | D5*4"
    bc = "D | G | D | A | G | D | A | D"
    for n, (m, c) in enumerate(((A, ac), (A, ac), (B, bc), (A, ac), (B, bc))):
        bright = n in (2, 4)
        s.tune(HORN if not bright else TRUMPET, m, 84, -8, 0 if bright else 0, .94, volume=100)
        if n in (1, 3, 4):
            s.tune(WHISTLE, m, 66, 16, 12 if n < 4 else 0, .97)
        s.arp(PIZZ, c, 4, [0, 1, 2, 1], .5, 50, 64, -20)
        s.pads(STRINGS, c, 4, 50, 54, 0, 86)
        s.bass(TUBA, c, 4, [(0, 0, .9), (1.5, 0, .4), (2, 1, .9), (3.5, 0, .4)], 31, 86)
        s.drums(8, 4, kick=("x..x..x.x..x..x.", 74), snare=("....x..x....x.xx", 48), tamb=("x.x.x.x.x.x.x.x.", 34), cowbell=("x.......x.......", 40 if bright else 1), tom=("..............xx", 46))
        if n in (0, 2, 4):
            s.crash(64)
        s.go(32)
    s.save(-18)


def win():
    s = Song("win", 15)
    s.speed(126)
    s.tune(BANJO, "G4/4 B4/4 D5/4 G5/4 B5/2 G5/2 | A5/2 F#5/2 D5/2 F#5/2 | G5*2", 92, -10, 0, .85)
    s.tune(WHISTLE, "D5*1.5 G5/2 | F#5*2 | G5*2", 70, 12, 12, .98)
    s.comp(ACCORDION, "G | D | G", 2, [0, 1], 55, 58, 20)
    s.bass(TUBA, "G | D | G", 2, [(0, 0, .8), (1, 1, .8)], 31, 90)
    s.drums(3, 2, kick=("x...x...", 66), cowbell=("..x...x.", 56), tamb=("x.x.x.x.", 40))
    s.go(8)
    s.save(-16, False)


def check(s, beats):
    """Where two notes a semitone apart sound together for long: often a wrong chord."""
    bad = {}
    ev = [e for e in s.events if e[2] != 9 and e[1] > .3]
    ev.sort()
    for i, a in enumerate(ev):
        for b in ev[i + 1:]:
            if b[0] > a[0] + a[1]:
                break
            if (a[3] - b[3]) % 12 in (1, 11):
                long = min(a[0] + a[1], b[0] + b[1]) - b[0]
                if long > .3:
                    bar = int((b[0] + .05) // beats)
                    bad[bar] = bad.get(bar, 0) + long
    print("  semitones in bar: " + ", ".join(f"{k}: {v:.1f}" for k, v in sorted(bad.items(), key=lambda q: -q[1])[:14]))


if __name__ == "__main__":
    for name in [a for a in sys.argv[1:] if a != "-c"] or ["title", "meadow", "corn", "snow", "city", "giant", "win"]:
        if "-c" in sys.argv:
            print(name)
        globals()[name]()
