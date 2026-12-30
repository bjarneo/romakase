"""The music of the game. This writes MIDI files, plays them with FluidSynth, and makes data/m_NAME.ogg.

    python3 art/music.py            all pieces
    python3 art/music.py title sea  only these

All tunes are made for this game. The sound font is FluidR3 GM, which has the MIT licence.
"""
import random
import struct
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).parent
FONT = Path.home() / "Code/shigure-lofi/sf/FluidR3_GM.sf2"
OUT = Path.home() / ".cache/romakase-b2d/yarn/music"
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
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(wav), *cut, "-af", f"loudnorm=I={loud}:TP=-1.5:LRA=11", "-ar", "44100", "-ac", "2", "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "1.4", str(ogg)], check=True)
        print(f"{self.name}: {long:.0f} s, {ogg.stat().st_size // 1024} KB, {len(self.events)} notes, {len(self.channels)} instruments")


# ---------------------------------------------------------------------------------------------------- the pieces

WALTZ = "C5 F5 A5 | G5*2 F5 | D5 F5 A#5 | A5*3 | C5 F5 A5 | C6*2 A5 | G5 A5/2 G5/2 E5 | F5*3"
WALTZ_C = "F | C | Bb | F | F | F | C7 | F"
WALTZ2 = "D6*2 C6 | A5*2 F5 | A#5 A5 G5 | A5*3 | D6*2 C6 | A5*2 C6 | A#5 G5 E5 | F5*3"
WALTZ2_C = "Bb | F | Gm | F | Bb | F | C7 | F"


def title():
    """A small waltz: a music box, plucked strings and a clarinet."""
    s = Song("title", 3)
    s.speed(162)
    for n, (m, c) in enumerate([(WALTZ, WALTZ_C), (WALTZ, WALTZ_C), (WALTZ2, WALTZ2_C), (WALTZ, WALTZ_C), (WALTZ2, WALTZ2_C)]):
        s.tune(MUSICBOX, m, 84 if n in (0, 3) else 58, 12, 12 if n == 3 else 0, .98, beats=3)
        if n in (1, 2, 4):
            s.tune(CLARINET, m, 78, -14, 0, .94, beats=3)
        if n in (3, 4):
            s.tune(FLUTE, m, 60, 26, 0 if n == 3 else 0, .94, beats=3)
        s.bass(PIZZ, c, 3, [(0, 0, 1)], 36, 90, volume=112)
        s.comp(PIZZ, c, 3, [1, 2], 55, 58, volume=112)
        s.comp(GUITAR, c, 3, [1, 2], 52, 44, -26, 76, .4)
        if n > 1:
            s.drums(8, 3, triangle=("x.....", 24), shaker=("..x.x.", 26))
        s.go(24)
    s.save()


def meadow():
    """World one: a walk through the living room."""
    s = Song("meadow", 5)
    s.speed(124)
    A = "E5/2 G5/2 C6/2 G5/2 A5/2 G5/2 E5 | F5/2 A5/2 G5/2 E5/2 D5*2 | E5/2 G5/2 C6/2 G5/2 A5/2 B5/2 C6 | B5/2 G5/2 A5/2 F#5/2 G5*2 | E5/2 G5/2 C6/2 G5/2 A5/2 G5/2 E5 | F5/2 A5/2 D6/2 C6/2 A5*2 | G5/2 E5/2 F5/2 D5/2 E5/2 C5/2 D5 | C5*3 r"
    ac = "C | F G | C F | G | C | F | C G | C"
    B = "A5 A5/2 B5/2 C6 A5 | G5 E5 G5*2 | F5 F5/2 G5/2 A5 F5 | E5 C5 E5*2 | A5 A5/2 B5/2 C6 E6 | D6 B5 G5*2 | F5/2 E5/2 D5/2 F5/2 E5/2 D5/2 C5/2 E5/2 | D5*3 r"
    bc = "F | C | Dm | Am | F | G | Dm C | G"
    for n, (m, c) in enumerate([(A, ac), (B, bc), (A, ac)]):
        s.tune(MARIMBA if n != 1 else CLARINET, m, 86, -10, 0, .9)
        if n == 2:
            s.tune(FLUTE, m, 60, 24, 0, .9)
        if n == 1:
            s.tune(GLOCK, m, 36, 24, 0, .9, volume=74)
        s.bass(PIZZ, c, 4, [(0, 0, 1), (2, 1, 1)], 36, 92, volume=114)
        s.bass(BASS, c, 4, [(0, 0, 1.4), (2, 1, 1.4)], 28, 58)
        s.comp(GUITAR, c, 4, [1, 1.5, 3, 3.5], 53, 50, 22, 82, .3)
        s.drums(8, 4, shaker=("x.xxx.xxx.xxx.xx", 26), block=("....x.....x.x...", 30), kick=("x.......x.......", 42))
        s.go(32)
    s.save()


def peaks():
    """World two: small bells in the snow."""
    s = Song("peaks", 7)
    s.speed(134)
    A = "D5 G5/2 A5/2 B5 G5 | C6 B5/2 A5/2 B5*2 | D5 G5/2 A5/2 B5 D6 | A5*3 r | E5 G5/2 A5/2 B5 G5 | C6/2 C6/2 B5/2 A5/2 G5 E5 | D5/2 G5/2 B5/2 A5/2 G5/2 F#5/2 E5/2 F#5/2 | G5*3 r"
    ac = "G | C G | G | D | Em | C | G D | G"
    B = "E6 D6/2 C6/2 B5 G5 | A5/2 B5/2 C6/2 A5/2 B5*2 | E6 D6/2 C6/2 B5 D6 | C#6/2 A5/2 B5/2 C#6/2 D6*2 | E6 D6/2 C6/2 B5 G5 | A5/2 B5/2 C6/2 E6/2 D6*2 | C6/2 B5/2 A5/2 G5/2 F#5/2 A5/2 D5 | G5*3 r"
    bc = "C G | Am G | C G | A D | C G | Am G | Am D | G"
    for n, (m, c) in enumerate([(A, ac), (B, bc), (A, ac)]):
        s.tune(ACCORDION if n != 1 else GLOCK, m, 76, -12, 0, .86, volume=84)
        s.tune(GLOCK if n != 1 else CLARINET, m, 50 if n != 1 else 76, 20, 12 if n != 1 else 0, .9, volume=90)
        s.bass(TUBA, c, 4, [(0, 0, .9), (2, 1, .9)], 31, 72, volume=84)
        s.comp(PIZZ, c, 4, [1, 3], 55, 66, volume=110)
        s.comp(STEEL, c, 4, [1, 1.5, 3, 3.5], 54, 42, 26, 74, .25)
        s.drums(8, 4, tamb=("x.x.x.x.x.x.x.x.", 26), kick=("x.......x.......", 50), stick=("....x.......x.xx", 36))
        s.go(32)
    s.save()


def sea():
    """World three: a song that rocks like a boat."""
    s = Song("sea", 9)
    s.speed(126)
    A = "F#5*1.5 A5*1.5 | B5/2 A5/2 F#5/2 D5*1.5 | E5*1.5 G5*1.5 | F#5*3 | F#5*1.5 A5*1.5 | D6/2 C#6/2 B5/2 A5*1.5 | G5/2 F#5/2 E5/2 F#5/2 E5/2 C#5/2 | D5*3"
    ac = "D | G D | A | D | D | G D | A | D"
    B = "B5*1.5 D6*1.5 | A5/2 B5/2 A5/2 F#5*1.5 | G5*1.5 B5*1.5 | A5*3 | B5*1.5 D6*1.5 | C#6/2 B5/2 A5/2 F#5*1.5 | G5/2 A5/2 B5/2 A5/2 G5/2 E5/2 | D5*3"
    bc = "G | D | Em | A | G | F#m | Em A | D"
    for n, (m, c) in enumerate([(A, ac), (B, bc), (A, ac), (B, bc)]):
        s.tune((FLUTE, FIDDLE, CLARINET, FLUTE)[n], m, 80, -12, 0, .94, beats=1.5, volume=96)
        if n == 3:
            s.tune(FIDDLE, m, 60, 18, 0, .94, beats=1.5, volume=96)
        s.bass(BASS, c, 3, [(0, 0, 1.3), (1.5, 1, 1.3)], 28, 78, volume=108)
        s.arp(STEEL, c, 3, [0, 1, 2, 3, 2, 1], .5, 50, 56, 22)
        s.comp(MARIMBA, c, 3, [.5, 1, 2, 2.5], 57, 44, -24, 88, .3)
        s.drums(8, 3, shaker=("xxxxxx", 28), kick=("x..x..", 48), triangle=("...x..", 22))
        s.go(24)
    s.save()


def night():
    """World four: stars on threads."""
    s = Song("night", 11)
    s.speed(98)
    A = "E5 A5 B5 C6 | B5*2 G5*2 | A5 C6 D6 E6 | D6*4 | C6 E6 D6 C6 | B5*2 G5*2 | A5 G5 E5 D5 | E5*4"
    ac = "Am | Em | F | G | F | Em | F G | Am"
    B = "C6*2 G5*2 | A5*2 E5*2 | F5 A5 C6 E6 | D6*4 | C6*2 G5*2 | A5*2 C6*2 | B5 A5 G5 B5 | A5*4"
    bc = "C | Am | F | G | C | F | Em | Am"
    for n, (m, c) in enumerate([(A, ac), (B, bc), (A, ac)]):
        s.tune(MUSICBOX if n != 1 else CELESTA, m, 82, 10, 0, .98)
        if n:
            s.tune(FLUTE, m, 58, -18, 0 if n == 1 else 0, .96)
        s.pads(STRINGS, c, 4, 53, 44, 0, 84)
        s.arp(HARP, c, 4, [0, 1, 2, 3, 4, 3, 2, 1], .5, 48, 54, 24)
        s.bass(PIZZ, c, 4, [(0, 0, 1.6), (2.5, 1, 1)], 36, 76, volume=108)
        s.drums(8, 4, triangle=("x...............", 24), shaker=("....x.......x...", 20))
        s.go(32)
    s.save()


def end():
    """The waltz of the title again, slow and warm."""
    s = Song("end", 13)
    s.speed(120)
    for n, (m, c) in enumerate([(WALTZ, WALTZ_C), (WALTZ2, WALTZ2_C), (WALTZ, WALTZ_C)]):
        s.tune((MUSICBOX, VIOLIN, VIOLIN)[n], m, 80, -8, 0, .98, beats=3)
        if n:
            s.tune(MUSICBOX, m, 60, 16, 12, .98, beats=3)
        if n == 2:
            s.tune(HORN, m, 62, 24, -12, .96, beats=3, volume=92)
            s.pads(CHOIR, c, 3, 55, 46, 0, 80)
        s.pads(STRINGS, c, 3, 53, 46 + 6 * n, 0, 88)
        s.arp(HARP, c, 3, [0, 1, 2, 3, 2, 1], .5, 48, 56, 26)
        s.bass(PIZZ, c, 3, [(0, 0, 1.4)], 36, 80, volume=110)
        s.go(24)
    s.save()


def win():
    s = Song("win", 15)
    s.speed(138)
    s.tune(MARIMBA, "C5/2 E5/2 G5/2 C6/2 A5/2 C6/2 G5/2 C6/2 | E6*2.5 r*1.5", 96, -10)
    s.tune(GLOCK, "C5/2 E5/2 G5/2 C6/2 A5/2 C6/2 G5/2 C6/2 | E6*2.5 r*1.5", 60, 16, 12, volume=92)
    s.tune(CLARINET, "r*2 F5 G5 | C6*2.5 r*1.5", 76, 20)
    s.pads(STRINGS, "C | F G | C", 2, 55, 60)
    s.bass(PIZZ, "C | F G | C", 2, [(0, 0, 1), (1, 0, 1)], 36, 92, volume=112)
    s.go(8)
    s.save(-17, False)


if __name__ == "__main__":
    for name in sys.argv[1:] or ["title", "meadow", "peaks", "sea", "night", "end", "win"]:
        globals()[name]()
