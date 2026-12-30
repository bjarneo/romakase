"""The short sounds that are made for this game from plain waves, and short tunes of the band. Run with the Python of the tools."""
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


def wave_of(f, harm=.25):
    p = 2 * np.pi * np.cumsum(f) / RATE
    return np.sin(p) + harm * np.sin(2 * p) + harm * .5 * np.sin(3 * p)


def sweep(a, b, sec, curve=1.0, harm=.25, fall=4.2):
    x = t(sec)
    return wave_of(a + (b - a) * (x / sec) ** curve, harm) * np.minimum(1, x / .004) * np.exp(-x / sec * fall)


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


def short(name, lines, bpm=140):
    s = Song(name)
    s.speed(bpm)
    for program, text, more in lines:
        s.tune(program, text, **more)
    s.go(5)
    mid, raw, out = band.OUT / f"{name}.mid", band.OUT / f"{name}.wav", DATA / f"{name}.ogg"
    s.midi(mid, 1)
    subprocess.run(["fluidsynth", "-ni", "-g", "0.6", "-r", "44100", "-o", "synth.reverb.room-size=0.4", "-o", "synth.chorus.active=0", "-F", str(raw), str(band.FONT), str(mid)], check=True, capture_output=True)
    cut = "silenceremove=start_periods=1:start_threshold=-46dB"
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(raw), "-af", f"{cut},areverse,{cut},areverse,loudnorm=I=-16:TP=-1.5", "-map_metadata", "-1", "-ar", "44100", "-ac", "1", "-c:a", "libvorbis", "-q:a", "4", str(out)], check=True)


def zipper(up):
    parts = []
    for k in range(9):
        parts.append((k * .013, tick(1900 + up * k * 60, .012) * .7 + noise(.012, 2500, 8000) * np.exp(-t(.012) * 300) * .6))
    return at(parts, .14)


def main():
    put("jump1", sweep(250, 720, .16, .7, .3), .7)
    put("jump2", sweep(290, 800, .15, .8, .3), .7)
    # The drum: a deep motor that goes up and down again, with water inside.
    x = t(.62)
    body = np.sin(np.pi * x / .62) ** .8
    f = 70 + 75 * np.sin(np.pi * x / .62)
    motor = wave_of(f, .6) * .55 + wave_of(f * 3.01, .4) * .12
    put("turn", (motor + noise(.62, 260, 1500) * .75) * body, .85)
    put("swish", noise(.34, 300, 1700) * np.sin(np.pi * t(.34) / .34) ** 1.5, .6)
    put("again", at([(0, noise(.7, 300, 2600) * np.sin(np.pi * t(.7) / .7) ** 1.3), (.05, sweep(700, 230, .55, .8, .2, 2.5) * .5)], .75), .7)
    x = t(.75)
    put("fling", wave_of(260 + 480 * np.sqrt(x / .75) + 55 * np.sin(2 * np.pi * 17 * x) * np.exp(-x * 4), .5) * np.exp(-x * 4.5) * np.minimum(1, x / .003), .75)
    put("zip1", zipper(1), .6)
    put("zip2", zipper(-1), .6)
    put("zipend", at([(0, zipper(2)), (.09, tick(900, .09)), (.09, noise(.05, 900, 5000) * np.exp(-t(.05) * 90))], .25), .75)
    put("blow", sweep(420, 640, .22, 1.4, .1, 1.5) * np.sin(np.pi * t(.22) / .22), .5)
    put("pop", at([(0, sweep(500, 1500, .05, .8, .2)), (.004, noise(.03, 1500, 7000) * np.exp(-t(.03) * 160) * .5)], .08), .7)
    x = t(.5)
    put("magnet", wave_of(110 + 40 * x + 5 * np.sin(2 * np.pi * 24 * x), .8) * np.sin(np.pi * x / .5) ** .7, .6)
    put("tick", at([(0, tick(1250, .05)), (.0, tick(2500, .02) * .4)], .07), .75)
    put("choose", at([(0, tick(740, .06)), (.045, tick(1110, .09))], .16), .65)

    PIZZ, GLOCK, MARIMBA, BASSOON, CLARINET, CELESTA, HARP, TUBA, VIBES = 45, 9, 12, 70, 71, 8, 46, 58, 11
    short("ok", [(MARIMBA, "G4/4 D5/2", dict(vel=110)), (PIZZ, "G3/4 D4/2", dict(vel=100))], 190)
    short("no", [(BASSOON, "B2/4 Bb2/2", dict(vel=95))], 160)
    short("coin1", [(GLOCK, "B5/4 G6", dict(vel=105, hold=1.5)), (CELESTA, "B4/4 G5", dict(vel=90, hold=1.5))], 200)
    short("coin2", [(GLOCK, "E6/2", dict(vel=80, hold=1.2))], 200)
    short("open", [(CLARINET, "G4/4 B4/4 D5/4 G5", dict(vel=95)), (HARP, "G3/4 B3/4 D4/4 G4", dict(vel=100, hold=2)), (GLOCK, "r/4 r/4 r/4 B6", dict(vel=70, hold=2))], 170)
    short("leave", [(CLARINET, "D5/4 G5/4 B5/2", dict(vel=95)), (MARIMBA, "D5/4 G5/4 B5/2", dict(vel=95)), (TUBA, "G2/2 G2/2", dict(vel=95))], 180)
    short("peg", [(VIBES, "D5/4 A5/2", dict(vel=100, hold=1.8)), (PIZZ, "D4/4 A4/2", dict(vel=95))], 190)
    short("lamp", [(VIBES, "E6/2", dict(vel=95, hold=2)), (CELESTA, "E5/2", dict(vel=80, hold=2))], 150)
    short("star", [(GLOCK, "G5/4 D6/4 G6", dict(vel=105, hold=1.6)), (HARP, "G4/4 D5/4 G5", dict(vel=95, hold=1.6))], 190)


if __name__ == "__main__":
    main()
