"""The music of the game. This writes MIDI files, plays them with FluidSynth, and makes data/m_NAME.ogg.

    python3 art/music.py            all pieces
    python3 art/music.py title win  only these

All tunes are made for this game. The sound font is FluidR3 GM, which has the MIT licence.
"""
import random
import struct
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).parent
FONT = Path.home() / "Code/shigure-lofi/sf/FluidR3_GM.sf2"
OUT = Path.home() / ".cache/romakase-b2d/snails/music"
STEP = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
FLUTE, CLARINET, OBOE, BASSOON, MUTED, TUBA, WHISTLE, RECORDER, OCARINA = 73, 71, 68, 70, 59, 58, 78, 74, 79
PIZZ, STRINGS, HARP, UKE, STEEL, JAZZ, BASS, ACOUSTIC = 45, 48, 46, 24, 25, 26, 33, 32
CELESTA, GLOCK, MUSICBOX, VIBES, MARIMBA, XYLO, KALIMBA, STEELDRUM, ORGAN, PIANO, EPIANO = 8, 9, 10, 11, 12, 13, 108, 114, 16, 0, 4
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
        if abs(at % 1 - .5) < .02:      # the second eighth comes late: this makes it swing
            at += self.swing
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
        was = mid.read_bytes() if mid.exists() and wav.exists() else b""
        self.midi(mid, 2 if loop else 1)
        # The synthesizer is slow, so it only plays what changed.
        if mid.read_bytes() != was:
            subprocess.run(["fluidsynth", "-ni", "-g", "0.6", "-r", "44100", "-o", "synth.reverb.room-size=0.62", "-o", "synth.reverb.level=0.75", "-o", "synth.chorus.active=0", "-F", str(wav), str(FONT), str(mid)], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        long = self.seconds(self.now)
        cut = ["-ss", f"{long:.4f}", "-t", f"{long:.4f}"] if loop else []
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(wav), *cut, "-af", f"loudnorm=I={loud}:TP=-1.5:LRA=11", "-ar", "32000", "-ac", "2", "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "0.4", str(ogg)], check=True)
        print(f"{self.name}: {long:.0f} s, {ogg.stat().st_size // 1024} KB, {len(self.events)} notes, {len(self.channels)} instruments")


# ---------------------------------------------------------------------------------------------------- the pieces

def title():
    """A lazy walk with a whistle: the snails are proud of their paint."""
    s = Song("title", 3)
    s.speed(112)
    s.swing = .12
    A = "r/2 G4/2 C5/2 E5/2 G5 E5 | A5/2 G5/2 E5/2 C5/2 D5*2 | r/2 F4/2 A4/2 D5/2 F5 D5 | G5/2 F5/2 D5/2 B4/2 C5*2 | r/2 G4/2 C5/2 E5/2 G5 E5 | A5/2 B5/2 C6/2 A5/2 G5*2 | F5/2 F5/2 E5/2 D5/2 G5 B4 | C5*3 r"
    ac = "C | Am D7 | Dm | G7 C | C | F C | Dm G7 | C"
    B = "A5 A5/2 C6/2 A5/2 F5*1.5 | G5 G5/2 A5/2 G5/2 E5*1.5 | F5 F5/2 A5/2 F5/2 D5*1.5 | E5/2 F5/2 F#5/2 G5*2.5 | A5 A5/2 C6/2 A5/2 F5*1.5 | G5 G5/2 A5/2 G5/2 E5*1.5 | D5/2 E5/2 F5/2 A5/2 G5/2 F5/2 D5 | C5*3 r"
    bc = "F | C | Dm | C G7 | F | C | Dm G7 | C"
    under = "E4*2 G4*2 | A4*2 F#4*2 | F4*2 A4*2 | B4*2 G4*2 | E4*2 G4*2 | C5*2 E4*2 | F4*2 G4*2 | E4*3 r"

    def band(c, full):
        s.bass(ACOUSTIC, c, 4, [(0, 0, .9), (1, 1, .7), (2, 2, .9), (3, 1, .7)] if full else [(0, 0, 1.2), (2, 1, 1.2)], 31, 86, volume=108)
        s.comp(UKE, c, 4, [1, 1.5, 3, 3.5] if full else [1, 3], 57, 58, -26, 88, .3)
        s.drums(8, 4, kick=("x.......x.......", 60), stick=("....x.......x...", 52), hat=("x...x.x.x...x.x.", 34), shaker=("..x...x...x...x.", 30))
        if full:
            s.comp(PIZZ, c, 4, [.5, 2.5], 60, 52, 30, 84, .2)

    for n, (m, c) in enumerate([(A, ac), (A, ac), (B, bc), (A, ac), (B, bc), (A, ac)]):
        full = n in (1, 2, 4, 5)
        s.tune(WHISTLE if n in (0, 1, 3, 5) else CLARINET, m, 84, -8, 12 if n in (0, 1, 3, 5) else 0, .9, grace=.1)
        if n in (1, 5):
            s.tune(MARIMBA, m, 70, 26, 0, .8)
            s.tune(BASSOON, under, 62, -30, 0, .9)
        if n in (2, 4):
            s.tune(GLOCK, m, 36, 34, 12, .8, volume=70)
        band(c, full)
        s.go(32)
    s.save()


def slide():
    """For the pond, the glass house and the chess lawn: quick and light."""
    s = Song("slide", 5)
    s.speed(138)
    s.swing = .07
    A = "C5/2 F5/2 A5/2 F5/2 C6 A5 | G5/2 A5/2 G5/2 E5/2 C5*2 | D5/2 F5/2 Bb5/2 F5/2 D6 Bb5 | A5/2 Bb5/2 A5/2 G5/2 F5*2 | C5/2 F5/2 A5/2 F5/2 C6 A5 | D6/2 C6/2 A5/2 F5/2 G5*2 | Bb5/2 A5/2 G5/2 F5/2 E5 G5 | F5*3 r"
    ac = "F | C | Bb | F | F | Dm G7 | Bb C7 | F"
    B = "D5/2 D5/2 F5/2 A5/2 D6/2 A5*1.5 | C6/2 A5/2 F5/2 A5/2 C6*2 | Bb5/2 Bb5/2 D6/2 Bb5/2 G5/2 D5*1.5 | E5/2 F5/2 G5/2 Bb5/2 C6*2 | D5/2 D5/2 F5/2 A5/2 D6/2 A5*1.5 | C6/2 A5/2 F5/2 A5/2 C6*2 | Bb5/2 D6/2 C6/2 Bb5/2 A5/2 G5/2 E5 | F5 C5 F5 r"
    bc = "Dm | F | Gm | C7 | Dm | F | Gm C7 | F"
    C = "F4 A4 C5 A4 | Bb4 D5 F5 D5 | G4 Bb4 D5 Bb4 | C5 E5 G5 E5 | A4 C5 F5 C5 | Bb4 D5 G5 D5 | C5 E5 Bb5 G5 | A5 F5 C5 r"
    cc = "F | Bb | Gm | C | F | Gm | C7 | F"

    def band(c, level):
        s.bass(TUBA, c, 4, [(0, 0, .7), (1, 1, .5), (2, 0, .7), (3, 1, .5)], 29, 76, volume=92)
        s.comp(UKE, c, 4, [.5, 1.5, 2.5, 3.5], 57, 56, -28, 86, .2)
        if level:
            s.arp(MARIMBA, c, 4, [0, 2, 1, 2, 3, 2, 1, 2], .5, 53, 52, 30, 78, .7)
        s.drums(8, 4, kick=("x..x..x.x..x..x.", 58), snare=("....x.......x..x", 34 + 10 * level), hat=("x.x.x.x.x.x.x.x.", 32), block=("..x..x....x..x..", 38 if level else 20))

    for m, c, who, up, level in [(A, ac, CLARINET, 0, 0), (A, ac, CLARINET, 0, 1), (B, bc, MUTED, 0, 1), (A, ac, FLUTE, 0, 1), (C, cc, MARIMBA, 0, 0), (B, bc, CLARINET, 0, 1), (A, ac, MUTED, 0, 1)]:
        s.tune(who, m, 84, -10, up, .84, grace=.12)
        if level and who != MARIMBA:
            s.tune(XYLO, m, 44, 26, 0, .6, volume=78)
        band(c, level)
        s.go(32)
    s.save()


def wheels():
    """For the train, the roofs and the snow: it rolls without a stop."""
    s = Song("wheels", 7)
    s.speed(148)
    A = "E5/2 E5/2 G5/2 E5/2 A5/2 G5/2 E5 | D5/2 E5/2 D5/2 B4/2 G4 B4 | C5/2 C5/2 E5/2 C5/2 G5/2 E5/2 C5 | B4/2 C5/2 D5/2 E5/2 B4*2 | E5/2 E5/2 G5/2 E5/2 A5/2 G5/2 E5 | D5/2 E5/2 G5/2 A5/2 B5 G5 | C6/2 B5/2 A5/2 G5/2 F#5/2 E5/2 D#5 | E5*3 r"
    ac = "Em | G | C | Em B7 | Em | G | Am B7 | Em"
    B = "G5*1.5 A5/2 B5 D6 | C6/2 B5/2 A5/2 G5/2 A5*2 | F#5*1.5 G5/2 A5 C6 | B5/2 A5/2 G5/2 F#5/2 G5*2 | E5*1.5 F#5/2 G5 B5 | A5/2 G5/2 F#5/2 E5/2 D5*2 | C5/2 E5/2 A5/2 G5/2 F#5/2 E5/2 D#5/2 F#5/2 | E5*3 r"
    bc = "G | C D | D | G | Em | A7 D | Am B7 | Em"

    def band(c, level):
        s.bass(BASS, c, 4, [(0, 0, .45), (.5, 0, .4), (1, 2, .45), (1.5, 0, .4), (2, 1, .45), (2.5, 1, .4), (3, 2, .45), (3.5, 1, .4)], 28, 80, volume=96)
        s.comp(STEEL, c, 4, [1, 1.5, 3, 3.5], 55, 56, -28, 82, .2)
        s.drums(8, 4, kick=("x...x...x...x...", 56), snare=("..x...x...x...xx", 34), shaker=("xxxxxxxxxxxxxxxx", 28), stick=("....x.......x...", 50), block2=("x..x..x...x.x...", 34 if level else 14))
        if level:
            s.comp(ORGAN, c, 4, [0, 1.5, 3], 57, 40, 30, 62, .35)

    for m, c, who, level in [(A, ac, MUTED, 0), (A, ac, MUTED, 1), (B, bc, CLARINET, 0), (B, bc, FLUTE, 1), (A, ac, XYLO, 0), (B, bc, MUTED, 1), (A, ac, CLARINET, 1), (A, ac, MUTED, 1)]:
        s.tune(who, m, 82, -8, 0 if who != XYLO else 0, .8, grace=.1)
        if level:
            s.tune(PIZZ, m, 60, 28, 0, .5)
        band(c, level)
        s.go(32)
    s.save()


def sugar():
    """For the moon and the sweet shop: soft bells that hop."""
    s = Song("sugar", 9)
    s.speed(126)
    s.swing = .1
    A = "B4/2 D5/2 G5/2 B5/2 A5 F#5 | G5/2 E5/2 C5/2 E5/2 G5*2 | A4/2 C5/2 E5/2 A5/2 G5 E5 | F#5/2 D5/2 A4/2 D5/2 F#5*2 | B4/2 D5/2 G5/2 B5/2 A5 F#5 | E5/2 G5/2 C6/2 B5/2 A5*2 | C6/2 A5/2 F#5/2 D5/2 E5/2 F#5/2 A5 | G5*3 r"
    ac = "G D | C | Am | D | G D | C | D7 | G"
    B = "E5 G5/2 B5/2 A5/2 G5*1.5 | F#5 A5/2 D6/2 C6/2 A5*1.5 | G5/2 A5/2 B5/2 C6/2 D6 B5 | C6/2 B5/2 A5/2 G5/2 A5*2 | E5 G5/2 B5/2 A5/2 G5*1.5 | F#5 A5/2 D6/2 C6/2 A5*1.5 | B5/2 G5/2 A5/2 F#5/2 E5/2 D5/2 F#5 | G5*3 r"
    bc = "Em | D | G | C D | Em | D | G D | G"

    def band(c, level):
        s.bass(PIZZ, c, 4, [(0, 0, 1), (1.5, 1, .5), (2, 1, 1), (3.5, 0, .5)], 36, 84, volume=110)
        s.bass(BASS, c, 4, [(0, 0, 1.2), (2, 1, 1.2)], 28, 64, volume=84)
        s.arp(KALIMBA, c, 4, [0, 1, 2, 3, 4, 3, 2, 1], .5, 55, 56, -26, 96, 1.2)
        s.drums(8, 4, kick=("x.....x...x.....", 52), clap=("....x.......x...", 26), shaker=("x.xxx.xxx.xxx.xx", 26), triangle=("x.......x.......", 20))
        if level:
            s.pads(STRINGS, c, 4, 55, 38, 0, 64)

    for m, c, who, level in [(A, ac, VIBES, 0), (A, ac, CELESTA, 1), (B, bc, OCARINA, 1), (A, ac, VIBES, 1), (B, bc, OCARINA, 1), (A, ac, STEELDRUM, 1)]:
        s.tune(who, m, 88 if who != OCARINA else 76, 6, 0, .94, volume=112 if who == CELESTA else 100)
        if level:
            s.tune(GLOCK, m, 30, 32, 12, .8, volume=64)
        band(c, level)
        s.go(32)
    s.save()


def calm():
    """For the free mode and the gallery: time to paint."""
    s = Song("calm", 11)
    s.speed(84)
    s.swing = .08
    A = "A4 C5 E5*2 | D5/2 E5/2 D5/2 C5/2 A4*2 | G4 B4 D5*2 | E5/2 D5/2 C5/2 B4/2 C5*2 | A4 C5 F5*2 | E5/2 F5/2 E5/2 C5/2 G5*2 | F5/2 E5/2 D5/2 C5/2 D5 B4 | C5*4"
    ac = "Fmaj7 | Dm7 | G | C | Fmaj7 | C | Dm7 G | C"
    B = "E5/2 G5/2 C6 B5 G5 | A5*2 F5*2 | D5/2 F5/2 B5 A5 F5 | G5*4 | E5/2 G5/2 C6 B5 G5 | A5/2 G5/2 F5/2 E5/2 D5*2 | F5/2 E5/2 D5/2 F5/2 E5 D5 | C5*4"
    bc = "C | F | G7 | C | Am | Dm7 | F G | C"

    def band(c, level):
        s.bass(ACOUSTIC, c, 4, [(0, 0, 1.6), (2.5, 1, 1.2)], 31, 74, volume=100)
        s.arp(UKE, c, 4, [0, 1, 2, 3, 2, 1, 2, 1], .5, 52, 50, -22, 88, 1.8)
        s.pads(STRINGS, c, 4, 55, 34, 10, 60)
        if level:
            s.drums(8, 4, kick=("x.......x.x.....", 44), stick=("....x.......x...", 36), shaker=("x.x.x.x.x.x.x.x.", 22))

    for m, c, who, level in [(A, ac, VIBES, 0), (A, ac, FLUTE, 1), (B, bc, CLARINET, 1), (A, ac, VIBES, 1)]:
        s.tune(who, m, 76, 8, 0, .97, volume=96)
        if who == VIBES and level:
            s.tune(FLUTE, m, 44, -24, 12, .95, volume=70)
        band(c, level)
        s.go(32)
    s.save(-19)


def win():
    """A short march for the winners."""
    s = Song("win", 13)
    s.speed(132)
    A = "G4/2 G4/2 C5/2 E5/2 G5 G5 | A5/2 G5/2 A5/2 B5/2 C6*2 | A5/2 A5/2 F5/2 A5/2 G5 E5 | D5/2 E5/2 F5/2 D5/2 G5*2 | G4/2 G4/2 C5/2 E5/2 G5 G5 | A5/2 G5/2 A5/2 B5/2 C6*2 | D6/2 C6/2 A5/2 F5/2 G5 B5 | C6*3 r"
    ac = "C | F C | F C | G | C | F C | F G7 | C"
    under = "E4 E4 E5 E5 | F5*2 E5*2 | F5 C5 E5 C5 | B4*2 D5*2 | E4 E4 E5 E5 | F5*2 E5*2 | F5*2 F5 D5 | E5*3 r"
    for n in (0, 1, 2):
        s.tune(MUTED if n != 1 else WHISTLE, A, 88, -10, 0 if n != 1 else 12, .82)
        s.tune(CLARINET, under, 70, 22, 0, .84)
        if n:
            s.tune(XYLO, A, 52, 30, 0, .5)
        s.bass(TUBA, ac, 4, [(0, 0, .8), (1, 1, .5), (2, 0, .8), (3, 1, .5)], 29, 84, volume=100)
        s.comp(UKE, ac, 4, [.5, 1.5, 2.5, 3.5], 57, 60, -26, 88, .2)
        s.drums(8, 4, kick=("x...x...x...x...", 64), snare=("..x.x.xx..x.x.xx", 46), hat=("x.x.x.x.x.x.x.x.", 34), tamb=("....x.......x...", 40))
        s.crash(60)
        s.go(32)
    s.save(-17)


ALL = [title, slide, wheels, sugar, calm, win]
for f in ALL:
    if len(sys.argv) < 2 or f.__name__ in sys.argv[1:]:
        f()
