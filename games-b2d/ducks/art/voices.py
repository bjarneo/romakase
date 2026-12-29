"""The voices of the toys, made from numbers: the squeak of a rubber duck, a peep, giggles, a key that winds, and pops.

    python3 art/voices.py        writes data/v_NAME.ogg
"""
import subprocess
import tempfile
import wave
from pathlib import Path

import numpy as np

HERE = Path(__file__).parent
RATE = 32000
dice = np.random.default_rng(4)


def save(name, x):
    x = np.asarray(x, dtype=np.float64)
    x = x / max(1e-6, np.abs(x).max()) * .8
    n = min(len(x), 160)
    x[:n] *= np.linspace(0, 1, n)
    x[-n:] *= np.linspace(1, 0, n)
    with tempfile.NamedTemporaryFile(suffix=".wav") as f:
        with wave.open(f.name, "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(RATE)
            w.writeframes((x * 32767).astype("<i2").tobytes())
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", f.name, "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "3", str(HERE.parent / "data" / f"v_{name}.ogg")], check=True)


def curve(points, long):
    """A line through (time, value) points, soft at the corners."""
    t = np.arange(int(long * RATE)) / RATE
    y = np.interp(t, [p[0] for p in points], [p[1] for p in points])
    k = np.hanning(int(.012 * RATE))
    pad = len(k) // 2
    return np.convolve(np.pad(y, pad, mode="edge"), k / k.sum(), "same")[pad:-pad]


def tone(hz, amp, formants, breath=.0, top=14, slope=1.0):
    """Many overtones of a gliding tone, stronger near the formants."""
    phase = np.cumsum(hz) / RATE
    out = np.zeros(len(hz))
    for h in range(1, top + 1):
        f = hz * h
        k = .12 / h ** slope
        for mid, wide, much in formants:
            k = k + much * np.exp(-((f - mid) / wide) ** 2) / h ** .3
        out += np.where(f < RATE * .45, k, 0) * np.sin(2 * np.pi * h * phase)
    noise = dice.normal(0, 1, len(hz))
    noise = noise - np.convolve(noise, np.ones(9) / 9, "same")
    return (out + breath * noise) * amp


def squeak(low, high, long, back=.5):
    """Press a rubber duck: up, and with less air down again."""
    a = long * (1 - back * .5)
    hz = curve([(0, low), (a * .35, high), (a * .8, high * .93), (a, low * 1.05), (long, low * .8)], long)
    amp = curve([(0, 0), (.012, 1), (a * .75, .85), (a, .1), (a + .02, .45), (long - .01, 0)], long)
    return tone(hz, amp, [(1500, 420, .5), (3100, 700, .35)], .10)


def quack(hz, long):
    """A short nasal call."""
    f = curve([(0, hz * 1.25), (long * .3, hz * 1.05), (long, hz * .82)], long)
    amp = curve([(0, 0), (.01, 1), (long * .55, .8), (long, 0)], long)
    return tone(f, amp, [(1150, 260, .7), (2300, 420, .55), (3400, 500, .2)], .05, 22, .8)


def gap(x):
    return np.zeros(int(x * RATE))


def giggle(hz, n, seed):
    d = np.random.default_rng(seed)
    out = []
    for i in range(n):
        base = hz * (1.12 - .05 * i + d.uniform(-.05, .05)) * (1.12 if i % 2 else 1)
        long = .085 + d.uniform(-.01, .015)
        f = curve([(0, base * .9), (long * .4, base * 1.18), (long, base * .95)], long)
        amp = curve([(0, 0), (.012, 1), (long * .5, .8), (long, 0)], long) * (1 - .08 * i)
        out += [tone(f, amp, [(820, 260, .6), (1750, 380, .5), (3000, 500, .15)], .07, 16), gap(.035)]
    return np.concatenate(out)


def pop(hz, long=.09):
    t = np.arange(int(long * RATE)) / RATE
    f = hz * (1 + 2.2 * np.minimum(1, t / long) ** 1.5)
    return np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.exp(-t * 34) * np.minimum(1, t * 900)


def wind(n):
    """A key that turns: small hard clicks that get higher."""
    out = []
    for i in range(n):
        t = np.arange(int(.052 * RATE)) / RATE
        k = 1 + .5 * i / n
        out.append((np.sin(2 * np.pi * 2100 * k * t) + .6 * np.sin(2 * np.pi * 3370 * k * t) + .5 * dice.normal(0, 1, len(t))) * np.exp(-t * 150) * (.6 + .4 * i / n))
    return np.concatenate(out)


def growl(low, long, open_):
    """A large boss, deep but friendly."""
    f = curve([(0, low * .8), (long * .3, low * 1.3), (long * .7, low * 1.15), (long, low * .7)], long)
    t = np.arange(len(f)) / RATE
    f = f * (1 + .06 * np.sin(2 * np.pi * 21 * t))
    amp = curve([(0, 0), (.05, 1), (long * .7, .9), (long, 0)], long) * (.8 + .2 * np.sin(2 * np.pi * 27 * t))
    return tone(f, amp, [(open_, 200, .7), (open_ * 2.3, 320, .4)], .10, 30, .7)


def balloon(long):
    """Air goes out of the shark."""
    t = np.arange(int(long * RATE)) / RATE
    f = 520 + 180 * np.sin(2 * np.pi * 5.3 * t) + 90 * np.sin(2 * np.pi * 13 * t) + 260 * (t / long) ** 3
    amp = np.minimum(1, t * 30) * np.minimum(1, (long - t) * 3) * (.75 + .25 * np.sin(2 * np.pi * 31 * t))
    return tone(f, amp, [(900, 300, .5), (2100, 500, .45)], .35, 16)


save("squeak1", squeak(700, 1250, .26))
save("squeak2", squeak(820, 1480, .20))
save("squeak3", squeak(560, 1020, .32))
save("quack1", quack(370, .19))
save("quack2", np.concatenate([quack(395, .13), gap(.03), quack(350, .2)]))
save("quack3", quack(300, .27))
save("peep", np.concatenate([squeak(1500, 2300, .11, .2), gap(.04), squeak(1700, 2700, .13, .2)]))
save("hurra", np.concatenate([squeak(1200, 1900, .14, .2), gap(.02), squeak(1500, 2300, .12, .2), gap(.02), squeak(1800, 2900, .24, .3)]))
save("giggle1", giggle(520, 5, 1))
save("giggle2", giggle(640, 6, 2))
save("giggle3", giggle(420, 5, 3))
save("pop1", pop(420))
save("pop2", pop(620, .08))
save("wind", wind(14))
save("growl", growl(120, .9, 520))
save("roar", growl(96, 1.2, 640))
save("yawn", growl(150, 1.1, 480))
save("balloon", balloon(3.6))
print("done")
