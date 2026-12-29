"""The sounds of the game, all made from numbers: threads, wooden looms, small bells and the voices of the animals. This writes data/NAME.ogg.

    python3 art/sounds.py            all sounds
    python3 art/sounds.py mew1 baa   only these
"""
import subprocess
import sys
from pathlib import Path

import numpy as np

RATE = 32000
DATA = Path(__file__).parent.parent / "data"
DICE = np.random.default_rng(4)


def bend(t, *points):
    """A soft curve through (time, value)."""
    x = np.array([p[0] for p in points], float)
    y = np.array([p[1] for p in points], float)
    i = np.clip(np.searchsorted(x, t, side="right") - 1, 0, len(x) - 2)
    k = np.clip((t - x[i]) / (x[i + 1] - x[i]), 0, 1)
    k = k * k * (3 - 2 * k)
    return y[i] + (y[i + 1] - y[i]) * k


def voice(long, pitch, mouth, loud, shake=(0, 0), beat=(0, 0), air=0.0, rough=0.0, tilt=1.05):
    """A voice: harmonics of `pitch`, shaped by the `mouth`.

    mouth: rows of (frequency points, width, strength points). shake: how much the pitch trembles, and how fast.
    beat: the same for the loudness. air: breath. rough: how uneven the voice is.
    """
    t = np.arange(int(long * RATE)) / RATE
    f = bend(t, *pitch) * (1 + shake[0] * np.sin(2 * np.pi * shake[1] * t))
    if rough:
        slow = np.interp(t, np.arange(0, long + .02, .012), DICE.uniform(-1, 1, int(long / .012) + 3)[:len(np.arange(0, long + .02, .012))])
        f = f * (1 + rough * .5 * slow)
    phase = 2 * np.pi * np.cumsum(f) / RATE
    out = np.zeros_like(t)

    def gain(h):
        g = np.full_like(t, .02)
        for freq, wide, strong in mouth:
            g = g + bend(t, *strong) * np.exp(-((h - bend(t, *freq)) / wide) ** 2)
        return g

    for n in range(1, 46):
        h = f * n
        if h.min() > 7000:
            break
        out += np.sin(phase * n + n * .7) * gain(h) / n ** tilt * (h < 7500)
    if rough:
        out *= 1 + rough * np.sin(phase * .5)
    if air:
        noise = DICE.normal(0, 1, len(t))
        k = np.exp(-2 * np.pi * 1800 / RATE)
        low = np.zeros_like(noise)
        s = 0.0
        for i, v in enumerate(noise):
            s = s * k + v * (1 - k)
            low[i] = s
        out += low * air
    return out * bend(t, *loud) * (1 - beat[0] * (.5 + .5 * np.sin(2 * np.pi * beat[1] * t)))


def join(*rows):
    """Sounds that start at a time: (start, sound, loudness)."""
    end = max(int(a * RATE) + len(s) for a, s, _ in rows)
    out = np.zeros(end)
    for a, s, k in rows:
        i = int(a * RATE)
        out[i:i + len(s)] += s * k
    return out


def bell(f, long=.7, rows=((1, 1, 1), (2.76, .35, .5), (5.4, .16, .3), (2, .25, .8))):
    t = np.arange(int(long * RATE)) / RATE
    return sum(a * np.sin(2 * np.pi * f * k * t) * np.exp(-t / (long * .28 * d)) for k, a, d in rows) * np.minimum(1, t * 400)


def sweep(a, b, long, shape="sin", curve=1.0, wob=(0, 0)):
    t = np.arange(int(long * RATE)) / RATE
    f = a * (b / a) ** ((t / long) ** curve) * (1 + wob[0] * np.sin(2 * np.pi * wob[1] * t))
    p = 2 * np.pi * np.cumsum(f) / RATE
    y = np.sin(p)
    if shape == "tri":
        y = np.arcsin(np.sin(p)) * 2 / np.pi
    if shape == "soft":
        y = np.sin(p) + .35 * np.sin(2 * p) + .2 * np.sin(3 * p)
    return y


def fade(y, up=.01, down=.05):
    t = np.arange(len(y)) / RATE
    return y * np.minimum(1, t / up) * np.minimum(1, (len(y) / RATE - t) / down)


def wind(long, low, high, q=1.0):
    """Noise between two tones, by taking away the rest."""
    n = int(long * RATE)
    s = np.fft.rfft(DICE.normal(0, 1, n))
    f = np.fft.rfftfreq(n, 1 / RATE)
    mid, wide = np.sqrt(low * high), np.log(high / low) / 2 * q
    return np.fft.irfft(s * np.exp(-(np.log(np.maximum(f, 1) / mid) / wide) ** 2), n) * 12


def pluck(f, long=.6, damp=.995, bright=.5, slide=0.0):
    """A thread that somebody plucks. slide: how much its tone goes up in the first moment."""
    n = int(long * RATE)
    size = max(2, int(RATE / f))
    line = DICE.uniform(-1, 1, size)
    for _ in range(int(6 * (1 - bright))):
        line = (line + np.roll(line, 1)) / 2
    out = np.zeros(n)
    k = 0
    for i in range(n):
        out[i] = line[k]
        j = (k + 1) % size
        line[k] = damp * (line[k] * (.5 + bright * .3) + line[j] * (.5 - bright * .3))
        k = j
    if slide:
        t = np.arange(n) / RATE
        at = np.cumsum(1 + slide * np.exp(-t * 9))
        out = np.interp(np.minimum(at, n - 1), np.arange(n), out)
    return out / max(.01, np.abs(out).max())


def puff(long, low, high, up=.005):
    """A short soft noise: cloth and wool."""
    y = wind(long, low, high)
    t = np.arange(len(y)) / RATE
    return y * np.minimum(1, t / up) * np.exp(-t / (long * .28))


def thud(f=110, long=.16, end=.5):
    t = np.arange(int(long * RATE)) / RATE
    return sweep(f, f * end, long) * np.exp(-t / (long * .3)) * np.minimum(1, t * 600)


def wood(f=620, long=.09):
    """A small piece of wood."""
    t = np.arange(int(long * RATE)) / RATE
    return (np.sin(2 * np.pi * f * t) + .5 * np.sin(2 * np.pi * f * 2.71 * t) * np.exp(-t * 60)) * np.exp(-t / (long * .22)) * np.minimum(1, t * 2000)


def box(f, long=.8):
    """One tone of a music box."""
    return bell(f, long, ((1, 1, 1), (3.0, .22, .4), (6.1, .10, .2), (2, .10, .7)))


def mew(high=1.0, long=.42, sad=False):
    q = long
    top = [(0, 560 * high), (q * .3, 820 * high), (q, 520 * high)] if not sad else [(0, 760 * high), (q * .2, 840 * high), (q, 400 * high)]
    return voice(q, top, [([(0, 520), (q * .3, 1050), (q, 640)], 330, [(0, .7), (q * .3, 1), (q, .6)]), ([(0, 1900), (q * .35, 2300), (q, 1500)], 420, [(0, .15), (q * .3, .8), (q, .2)]), ([(0, 3900), (q, 3600)], 500, [(0, .05), (q * .3, .25), (q, .03)])],
                 [(0, 0), (.035, .7), (q * .35, 1), (q * .8, .5), (q, 0)], shake=(.012, 7), air=.05, tilt=.75)


def baa(high=1.0, long=.6):
    q = long
    return voice(q, [(0, 330 * high), (.08, 385 * high), (q * .6, 365 * high), (q, 310 * high)],
                 [([(0, 350), (.07, 800), (q, 700)], 210, [(0, .8), (q, 1)]), ([(0, 900), (.07, 1500), (q, 1350)], 260, [(0, .1), (.08, .8), (q, .6)])],
                 [(0, 0), (.03, .6), (.12, 1), (q * .7, .7), (q, 0)], shake=(.03, 9), beat=(.5, 9), rough=.06, air=.08, tilt=.9)


def chirp(rows):
    return join(*[(at, fade(sweep(a, b, d, "soft"), .008, .03) * np.hanning(int(d * RATE)), k) for at, a, b, d, k in rows])


def flutter():
    y = wind(.5, 500, 2600)
    t = np.arange(len(y)) / RATE
    return y * (.5 + .5 * np.sin(2 * np.pi * 21 * t)) ** 2 * np.sin(np.pi * t / .5)


def low_roll():
    y = wind(2.0, 45, 190)
    t = np.arange(len(y)) / RATE
    y = y * (.75 + .25 * np.sin(2 * np.pi * 3 * t))
    # The end goes over into the start, so that it can repeat.
    n = int(.25 * RATE)
    k = np.linspace(0, 1, n)
    y[:n] = y[:n] * k + y[-n:] * (1 - k)
    return y[:-n]


SOUNDS = {
    "jump": lambda: join((0, puff(.16, 500, 2400), .7), (0, fade(sweep(240, 520, .13, "tri"), .01, .06), .35)),
    "land": lambda: join((0, thud(120, .15), .9), (0, puff(.12, 260, 1300), .6)),
    "step": lambda: puff(.07, 350, 1700),
    "tick": lambda: join((0, wood(880, .06), .8), (0, box(1320, .2), .2)),
    "throw": lambda: join((0, fade(wind(.24, 500, 2600), .05, .15), .6), (.02, pluck(262, .3, .985, .5, .5), .45)),
    "hook": lambda: join((0, wood(560, .1), .9), (.02, pluck(392, .4, .99, .6), .6)),
    "tight": lambda: join((0, pluck(220, .7, .996, .6, .45), 1), (.01, pluck(330, .6, .995, .5, .45), .5)),
    "twang": lambda: pluck(165, .9, .997, .6, .12),
    "wind": lambda: join(*[(i * .052, puff(.06, 600 + i * 120, 2200 + i * 200), .9) for i in range(6)], *[(i * .052, wood(500 + i * 45, .04), .3) for i in range(6)]),
    "home": lambda: join((0, fade(sweep(260, 640, .08, "tri"), .004, .03), .8), (.03, thud(170, .12), .8), (.03, puff(.1, 400, 1600), .5)),
    "snap": lambda: join((0, puff(.05, 1500, 6000, .001), 1), (.01, pluck(880, .25, .96, .9), .6), (.05, pluck(587, .25, .95, .8), .4)),
    "whoosh": lambda: fade(wind(.42, 280, 1500), .14, .24),
    "weave": lambda: join((0, wood(330, .1), 1), (.07, wood(440, .08), .7), (.01, puff(.1, 500, 1800), .5)),
    "done": lambda: join((0, box(784, .5), .8), (.09, box(1047, .6), .9), (.18, box(1319, .8), 1)),
    "bump": lambda: join((0, thud(95, .2), 1), (0, puff(.1, 200, 900), .4)),
    "boing": lambda: fade(sweep(150, 420, .38, "soft", .6, (.10, 13)), .01, .22),
    "baa": lambda: baa(),
    "crab": lambda: join((0, wood(1250, .05), .8), (.09, wood(1500, .05), .8), (.18, wood(1250, .05), .8)),
    "snip": lambda: join((0, puff(.07, 2600, 9000, .002), .8), (.0, bell(3100, .12), .25), (.10, puff(.08, 3000, 9500, .001), 1), (.10, bell(3700, .14), .35)),
    "moth": flutter,
    "shoo": lambda: join((0, puff(.22, 400, 2200, .02), .9), (.02, fade(sweep(420, 760, .12, "tri"), .02, .06), .2)),
    "squeak": lambda: chirp([(0, 1500, 2500, .09, .8), (.11, 1700, 2900, .10, 1)]),
    "gift": lambda: join(*[(i * .07, box(f, .7), .8) for i, f in enumerate((659, 784, 988, 1319))]),
    "bell": lambda: join((0, bell(1568, 1.1), .9), (.07, bell(2093, 1.2), .8), (.02, bell(784, .6), .2)),
    "bead": lambda: box(1047, .35),
    "star": lambda: join(*[(i * .06, box(f, 1.0), .7) for i, f in enumerate((784, 988, 1175, 1568, 1976))]),
    "open": lambda: join((0, fade(wind(.4, 160, 700), .05, .2), .5), (.02, wood(260, .12), .7), (.34, wood(200, .14), .9), (.36, box(659, .6), .4), (.44, box(880, .7), .4)),
    "fall": lambda: fade(sweep(760, 190, .55, "tri", .8, (.03, 9)), .02, .2),
    "bird": lambda: chirp([(0, 2600, 3500, .08, .9), (.10, 3300, 2700, .07, .8), (.19, 2800, 3900, .10, 1), (.31, 3500, 3000, .09, .7)]),
    "flip": lambda: join((0, fade(sweep(300, 720, .16, "tri"), .01, .06), .7), (.16, thud(140, .14), .9), (.17, wood(900, .06), .4)),
    "roll": low_roll,
    "mew1": lambda: mew(1.0, .40),
    "mew2": lambda: mew(1.15, .30),
    "mew3": lambda: mew(.95, .55, True),
}


def write(name):
    y = SOUNDS[name]()
    y = y / max(1e-6, np.abs(y).max()) * .8
    raw = (y * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "3", str(DATA / f"{name}.ogg")], input=raw, check=True)


if __name__ == "__main__":
    for name in sys.argv[1:] or SOUNDS:
        write(name)
    print(sum((DATA / f"{n}.ogg").stat().st_size for n in SOUNDS if (DATA / f"{n}.ogg").exists()) // 1024, "KB")
