"""The toy sounds that no library has: motors, chimes, a boost. All of them are made from plain waves here.

    python sounds.py      writes data/NAME.ogg. It needs numpy and ffmpeg.
"""
import os
import subprocess
import wave
from pathlib import Path

import numpy as np

HERE = Path(__file__).parent
OUT = Path(os.environ.get("OUT", "/tmp")) / "sfx"
R = 44100
dice = np.random.default_rng(4)


def t_(long):
    return np.arange(int(long * R)) / R


def low(x, hz):
    """A soft filter that keeps the low part. `hz` can change over time."""
    k = 1 - np.exp(-2 * np.pi * np.broadcast_to(hz, x.shape) / R)
    out, y = np.empty_like(x), 0.0
    for i in range(len(x)):
        y += (x[i] - y) * k[i]
        out[i] = y
    return out


def sweep(f):
    return np.sin(2 * np.pi * np.cumsum(f) / R)


def fall(t, fast):
    return np.exp(-t * fast) * np.minimum(1, t * 400)


def chime(f, long=.7, fast=7):
    """One tone of a music box."""
    t = t_(long)
    return (np.sin(2 * np.pi * f * t) + .45 * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t * 14) + .3 * np.sin(2 * np.pi * f * 5.4 * t) * np.exp(-t * 30)) * fall(t, fast)


def row(parts, long):
    out = np.zeros(int(long * R))
    for at, x in parts:
        i = int(at * R)
        n = min(len(x), len(out) - i)
        out[i:i + n] += x[:n]
    return out


def loop(make, long, over=.12):
    """Its end goes softly into its start."""
    x = make(t_(long + over))
    n, k = int(long * R), int(over * R)
    u = np.linspace(0, 1, k)
    x[:k] = x[:k] * np.sqrt(u) + x[n:n + k] * np.sqrt(1 - u)
    return x[:n]


def save(name, x, loud=.8, q=3):
    OUT.mkdir(exist_ok=True, parents=True)
    x = x / np.abs(x).max() * loud
    if name not in ("engine", "skid"):
        n = min(len(x), int(.01 * R))
        x[-n:] *= np.linspace(1, 0, n)
    w = wave.open(str(OUT / f"{name}.wav"), "wb")
    w.setparams((1, 2, R, 0, "NONE", ""))
    w.writeframes((x * 32000).astype("<i2").tobytes())
    w.close()
    to = HERE.parent / "data" / f"{name}.ogg"
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(OUT / f"{name}.wav"), "-map_metadata", "-1", "-ar", "32000", "-ac", "1", "-c:a", "libvorbis", "-q:a", str(q), str(to)], check=True)
    print(name, f"{len(x) / R:.2f} s", to.stat().st_size, "bytes")


def engine(t):
    """A small motor with a spring: whole numbers of turns fit in the loop."""
    f = 50.0
    x = sum(np.sin(2 * np.pi * f * k * t + k * k) / k ** 1.15 for k in range(1, 15))
    tick = (np.sin(2 * np.pi * 25 * t) > .82) * np.sin(2 * np.pi * 1450 * t) * .16
    return low(x, 1150.0) * (1 + .16 * np.sin(2 * np.pi * 25 * t)) + tick


def skid(t):
    n = low(dice.normal(size=len(t)), 5200.0) - low(dice.normal(size=len(t)), 900.0)
    return n * .7 + .5 * sweep(np.full(len(t), 940.0) + 26 * np.sin(2 * np.pi * 10 * t)) * (.6 + .4 * np.sin(2 * np.pi * 20 * t))


if __name__ == "__main__":
    save("engine", loop(engine, .8), .6)
    save("skid", loop(skid, .8), .5)
    t = t_(.75)
    save("boost", low(dice.normal(size=len(t)), 500 + 5200 * np.exp(-((t - .16) / .16) ** 2)) * np.minimum(1, t * 14) * np.exp(-t * 3.4) * 2.4 + .55 * sweep(180 + 520 * np.minimum(1, t * 3.2)) * np.exp(-t * 5) * np.minimum(1, t * 50), .8)
    save("level", row([(0, chime(1318.5, .35, 11)), (.05, chime(1975.5, .4, 11))], .45), .6)
    save("count", chime(523.25, .5, 8) + .5 * chime(1046.5, .5, 12), .8)
    save("go", row([(0, chime(1046.5, .9, 4)), (0, chime(1318.5, .9, 4)), (0, chime(1568, .9, 4))], .9), .85)
    save("star", row([(i * .065, chime(f, .8, 6)) for i, f in enumerate((1046.5, 1318.5, 1568, 2093, 2637))], 1.2), .8)
    save("box", row([(i * .035, chime(f, .4, 11) * .8) for i, f in enumerate((880, 1108.7, 1318.5, 1760))] + [(0, low(dice.normal(size=int(.12 * R)), 3000.0) * fall(t_(.12), 40) * 1.6)], .55), .75)
    save("give", row([(0, chime(1568, .3, 12)), (.08, chime(2093, .5, 9))], .6), .7)
    save("lap", row([(0, chime(784, .5, 6)), (.12, chime(1046.5, .5, 6)), (.24, chime(1318.5, .8, 5))], 1.1), .8)
    save("last", row([(k * .11, chime(f, .6, 6)) for k, f in enumerate((784, 784, 784, 1046.5, 1318.5, 1568))], 1.3), .85)
    t = t_(.6)
    save("hit", sweep(520 * np.exp(-t * 3.2) + 90 * np.sin(2 * np.pi * 13 * t)) * fall(t, 5) + .5 * low(dice.normal(size=len(t)), 1800.0) * fall(t, 26), .8)
    t = t_(.22)
    save("wall", low(dice.normal(size=len(t)), 420.0) * fall(t, 20) * 5 + sweep(150 * np.exp(-t * 9) + 60) * fall(t, 16) * 1.5, .8)
    t = t_(.5)
    save("up", sweep(260 + 700 * t ** 1.2 + 18 * np.sin(2 * np.pi * 22 * t)) * np.minimum(1, t * 20) * np.minimum(1, (.5 - t) * 12), .55)
    t = t_(.9)
    save("fall", sweep(980 - 760 * (t / .9) ** .8 + 24 * np.sin(2 * np.pi * 9 * t)) * np.minimum(1, t * 30) * np.minimum(1, (.9 - t) * 5), .5)
    t = t_(.3)
    save("throw", low(dice.normal(size=len(t)), 900 + 3000 * t / .3) * np.minimum(1, t * 30) * np.exp(-t * 9) * 2 + chime(2350, .3, 24) * .5, .7)
