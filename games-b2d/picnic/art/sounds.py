"""The sounds that are made for this game: short tunes of a small band, and pops from plain waves.

    python3 art/sounds.py          all
"""
import subprocess
import wave
from pathlib import Path

import numpy as np

import band
from band import Song

DATA = Path(__file__).resolve().parent.parent / "data"
RATE = 44100
rnd = np.random.default_rng(5)


def put(name, x, peak=.8):
    x = x / max(1e-6, np.abs(x).max()) * peak
    raw = band.OUT / f"{name}.wav"
    with wave.open(str(raw), "wb") as w:
        w.setnchannels(1), w.setsampwidth(2), w.setframerate(RATE)
        w.writeframes((x * 32000).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(raw), "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "4", str(DATA / f"{name}.ogg")], check=True)


def t(sec):
    return np.arange(int(sec * RATE)) / RATE


def sweep(a, b, sec, curve=1.0, harm=.25):
    x = t(sec)
    f = a + (b - a) * (x / sec) ** curve
    p = 2 * np.pi * np.cumsum(f) / RATE
    env = np.minimum(1, x / .004) * np.exp(-x / sec * 4.2)
    return (np.sin(p) + harm * np.sin(2 * p) + harm * .5 * np.sin(3 * p)) * env


def noise(sec, lo, hi):
    n = int(sec * RATE)
    f = np.fft.rfft(rnd.normal(size=n))
    k = np.fft.rfftfreq(n, 1 / RATE)
    f *= np.exp(-((np.log2(np.maximum(k, 1) / np.sqrt(lo * hi)) / np.log2(hi / lo) * 2) ** 2))
    y = np.fft.irfft(f, n)
    return y / np.abs(y).max()


def tick(f, sec=.03):
    x = t(sec)
    return np.sin(2 * np.pi * f * x) * np.exp(-x / sec * 7)


def at(parts, sec):
    out = np.zeros(int(sec * RATE))
    for when, x in parts:
        i = int(when * RATE)
        n = min(len(x), len(out) - i)
        out[i:i + n] += x[:n]
    return out


def short(name, program_lines, bpm=140, loud=-16):
    s = Song(name)
    s.speed(bpm)
    for args in program_lines:
        s.tune(*args[:2], **args[2])
    s.go(6)
    mid, raw, out = band.OUT / f"{name}.mid", band.OUT / f"{name}.wav", DATA / f"{name}.ogg"
    s.midi(mid, 1)
    subprocess.run(["fluidsynth", "-ni", "-g", "0.6", "-r", "44100", "-o", "synth.reverb.room-size=0.4", "-o", "synth.chorus.active=0", "-F", str(raw), str(band.FONT), str(mid)], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(raw), "-af", f"loudnorm=I={loud}:TP=-1.5,silenceremove=start_periods=1:start_threshold=-46dB,areverse,silenceremove=start_periods=1:start_threshold=-46dB,afade=t=in:d=0.12,areverse", "-ar", "44100", "-ac", "1", "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "2.5", str(out)], check=True)


def main():
    put("born", sweep(320, 980, .1, .7))
    put("hold", at([(0, tick(620, .04)), (.002, noise(.02, 1500, 5000) * .3 * np.exp(-t(.02) * 200))], .06), .6)
    put("link", at([(0, tick(880, .05)), (.02, tick(1320, .05) * .5)], .09), .6)
    put("hop", sweep(420, 900, .13, 1.3), .7)
    put("tick", tick(1100, .045), .6)
    put("choose", at([(0, tick(880, .07)), (.06, tick(1320, .12))], .2), .7)
    # Many small feet: a loop of 2 seconds with soft ticks in a rhythm that is not quite even.
    parts = []
    for k in range(150):
        when = (k / 150 * 2 + rnd.uniform(-.006, .006)) % 1.97
        parts.append((when, tick(rnd.uniform(900, 2300), .014) * rnd.uniform(.3, 1) + noise(.014, 2500, 7000)[:int(.014 * RATE)] * .35 * np.exp(-t(.014) * 260)))
    put("feet", at(parts, 2.0), .6)
    # A deep breath in, then the sneeze.
    x = t(1.2)
    put("breath", noise(1.2, 500, 2600) * (x / 1.2) ** 1.6 * (1 + .5 * np.sin(2 * np.pi * 9 * x)) + .25 * np.sin(2 * np.pi * np.cumsum(180 + 150 * x) / RATE) * (x / 1.2) ** 2, .7)
    a = noise(.12, 1800, 7000) * np.minimum(1, t(.12) / .02) * .8
    x = t(.62)
    f = 330 * np.exp(-x * 2.2) + 90
    b = (np.sign(np.sin(2 * np.pi * np.cumsum(f) / RATE)) * .3 + np.sin(2 * np.pi * np.cumsum(f * 2) / RATE) * .4) * np.exp(-x * 7) + noise(.62, 700, 4500) * np.exp(-x * 5.5) * 1.1
    put("sneeze", at([(0, a), (.09, b)], .8), .95)
    x = t(.2)
    put("sniff", at([(0, noise(.2, 900, 4200) * np.sin(np.pi * x / .2) ** 1.5), (.24, noise(.16, 1200, 5000) * np.sin(np.pi * t(.16) / .16) ** 1.5 * .8)], .42), .6)
    x = t(.9)
    put("fall", sweep(900, 220, .7, .8), .5)

    PIZZ, GLOCK, MARIMBA, BASSOON, CLARINET, CELESTA, TIMPANI, WHISTLE, TRUMPET, HORN, HARP, TUBA = 45, 9, 12, 70, 71, 8, 47, 78, 56, 60, 46, 58
    short("send", [(PIZZ, "D5/4 A5/4", dict(vel=100)), (MARIMBA, "D5/4 A5/4", dict(vel=80))], 170)
    short("no", [(BASSOON, "Bb2/4 A2/2", dict(vel=95))], 150)
    short("whistle", [(WHISTLE, "D6/4 A6/2 F6/4 A6", dict(vel=110, hold=1.0))], 190)
    short("lift", [(BASSOON, "D3/4 F3/4 A3/4 D4/2", dict(vel=100)), (PIZZ, "D3/4 F3/4 A3/4 D4/2", dict(vel=100))], 190)
    short("home", [(MARIMBA, "D4/4 F#4/4 A4/4 D5/2", dict(vel=105)), (GLOCK, "r/4 r/4 r/4 D6/2", dict(vel=80)), (TUBA, "D2/2", dict(vel=90))], 180)
    short("bridge", [(HARP, "D4/4 G4/4 A4/4 D5/4 G5/4 A5/4 D6", dict(vel=100, hold=2.0)), (GLOCK, "r r/2 D6 ", dict(vel=80))], 170)
    short("gold", [(CELESTA, "A5/4 D6/4 F#6/4 A6/4 D7", dict(vel=110, hold=2.0)), (GLOCK, "A5/4 D6/4 F#6/4 A6/4 D7", dict(vel=90, hold=2.0)), (HARP, "D4/4 A4/4 D5/4 F#5/4 A5", dict(vel=80, hold=2.0))], 150)
    short("found", [(CELESTA, "D6/4 G#6/4 D7/2", dict(vel=100, hold=1.6))], 160)
    short("star", [(GLOCK, "D6/4 A6", dict(vel=105, hold=1.6)), (CELESTA, "D5/4 A5", dict(vel=90, hold=1.6))], 170)
    short("heart", [(CLARINET, "D5/4 F#5/4 A5/2 B5", dict(vel=95)), (GLOCK, "r r/4 B6", dict(vel=70))], 150)
    short("placed", [(MARIMBA, "A4/4 E5/2", dict(vel=110)), (PIZZ, "A3/4 E4/2", dict(vel=100))], 180)
    short("heavy", [(TIMPANI, "D2/2 D2/2 A2", dict(vel=115, hold=1.6)), (HORN, "D3/2 F#3/2 A3", dict(vel=100)), (TRUMPET, "D4/2 F#4/2 A4", dict(vel=95)), (TUBA, "D2/2 D2/2 D2", dict(vel=105))], 150)


if __name__ == "__main__":
    main()
