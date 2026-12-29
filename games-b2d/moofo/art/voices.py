"""The voices of the animals and the sounds of the ship, all made from numbers. This writes data/NAME.ogg.

    python3 art/voices.py           all sounds
    python3 art/voices.py moo baa   only these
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


def moo(high=1.0, long=1.15, rough=.05, end=.82):
    # The mouth is shut for the "m", and opens for the "oo".
    q = long
    return voice(q, [(0, 118 * high), (q * .25, 150 * high), (q * .55, 158 * high), (q, 118 * high * end)],
                 [([(0, 230), (q * .22, 260), (q * .4, 420), (q, 360)], 130, [(0, 1), (q, 1)]),
                  ([(0, 700), (q * .35, 820), (q, 700)], 170, [(0, .08), (q * .2, .1), (q * .4, .8), (q * .8, .5), (q, .1)]),
                  ([(0, 2100), (q, 2000)], 260, [(0, .02), (q * .4, .16), (q, .04)])],
                 [(0, 0), (.06, .55), (q * .3, 1), (q * .75, .9), (q, 0)], shake=(.008, 5.5), rough=rough, air=.05)


def baa(high=1.0, long=.85):
    q = long
    return voice(q, [(0, 300 * high), (.08, 345 * high), (q * .6, 330 * high), (q, 280 * high)],
                 [([(0, 350), (.07, 780), (q, 700)], 210, [(0, .8), (q, 1)]), ([(0, 900), (.07, 1500), (q, 1350)], 260, [(0, .1), (.08, .8), (q, .6)]), ([(0, 2600), (q, 2600)], 350, [(0, .05), (.1, .4), (q, .2)])],
                 [(0, 0), (.03, .6), (.12, 1), (q * .7, .8), (q, 0)], shake=(.035, 8.5), beat=(.55, 8.5), rough=.1, air=.12, tilt=.8)


def meh(long=.62):
    q = long
    return voice(q, [(0, 380), (.06, 470), (q, 390)],
                 [([(0, 500), (.06, 820), (q, 760)], 200, [(0, 1), (q, 1)]), ([(0, 1300), (q, 1750)], 260, [(0, .3), (.08, .9), (q, .7)]), ([(0, 2900), (q, 2900)], 380, [(0, .1), (q, .4)])],
                 [(0, 0), (.02, .8), (.1, 1), (q * .7, .7), (q, 0)], shake=(.05, 15), beat=(.7, 15), rough=.12, air=.1, tilt=.7)


def oink():
    def snort(q, a, b):
        t = np.arange(int(q * RATE)) / RATE
        n = wind(q, 260, 1500)
        return n * (.35 + .65 * (np.sin(2 * np.pi * (52 + 30 * t / q) * t) > 0)) * bend(t, (0, 0), (.02, 1), (q * .6, .7), (q, 0)) * .5 + voice(q, [(0, a), (q * .4, b), (q, a * .9)], [([(0, 700), (q, 900)], 300, [(0, 1), (q, 1)]), ([(0, 1700), (q, 2000)], 400, [(0, .5), (q, .5)])], [(0, 0), (.02, 1), (q, 0)], rough=.35, tilt=.7) * .8
    return join((0, snort(.17, 210, 330), 1), (.21, snort(.24, 260, 460), 1.1))


def cluck():
    def bok(q, a, b, k=1):
        return voice(q, [(0, a), (q * .5, b), (q, a * .85)], [([(0, 900), (q, 1200)], 330, [(0, 1), (q, 1)]), ([(0, 2300), (q, 2600)], 500, [(0, .5), (q, .5)])], [(0, 0), (.008, 1), (q * .5, .8), (q, 0)], rough=.2, tilt=.6) * k
    return join((0, bok(.07, 520, 620), .7), (.13, bok(.07, 520, 640), .8), (.26, bok(.3, 560, 1150), 1.1))


def bull():
    q = 1.0
    return join((0, wind(.26, 200, 1200) * bend(np.arange(int(.26 * RATE)) / RATE, (0, 0), (.04, 1), (.26, 0)) * .35, 1), (.2, moo(.62, q, .22, .8), 1.1))


def yip():
    def bark(q, a, k):
        return voice(q, [(0, a), (q * .25, a * 1.55), (q, a * .8)], [([(0, 700), (q * .3, 1000), (q, 700)], 300, [(0, 1), (q, 1)]), ([(0, 1700), (q, 1800)], 420, [(0, .6), (q, .3)])], [(0, 0), (.01, 1), (q * .45, .8), (q, 0)], rough=.25, air=.25, tilt=.75) * k
    return join((0, bark(.14, 420, 1), 1), (.2, bark(.17, 450, 1), 1))


def hey():
    q = .5
    return voice(q, [(0, 190), (.12, 285), (.3, 250), (q, 170)],
                 [([(0, 560), (.2, 560), (.34, 330), (q, 300)], 140, [(0, 1), (q, 1)]), ([(0, 1700), (.2, 1800), (.34, 2200), (q, 2250)], 220, [(0, .6), (q, .6)]), ([(0, 2600), (q, 2900)], 300, [(0, .3), (q, .25)])],
                 [(0, .0), (.03, .5), (.09, 1), (.3, .8), (q, 0)], shake=(.01, 6), rough=.08, air=.14, tilt=.75)


def whoa():
    q = 1.15
    return voice(q, [(0, 240), (.16, 420), (.5, 330), (q, 170)],
                 [([(0, 330), (.2, 620), (q, 420)], 160, [(0, 1), (q, 1)]), ([(0, 700), (.2, 1050), (q, 800)], 200, [(0, .7), (q, .6)]), ([(0, 2500), (q, 2500)], 300, [(0, .1), (q, .15)])],
                 [(0, 0), (.05, .8), (.2, 1), (.8, .7), (q, 0)], shake=(.02, 6.5), air=.08, tilt=.8)


def crow():
    def call(q, pts, k=1):
        return voice(q, pts, [([(0, 950), (q, 1100)], 330, [(0, 1), (q, 1)]), ([(0, 2100), (q, 2300)], 460, [(0, .8), (q, .8)]), ([(0, 3300), (q, 3300)], 600, [(0, .3), (q, .3)])], [(0, 0), (.02, 1), (q * .7, .9), (q, 0)], shake=(.012, 13), rough=.15, tilt=.6) * k
    return join((0, call(.13, [(0, 480), (.06, 620), (.13, 560)]), .8), (.17, call(.13, [(0, 600), (.06, 760), (.13, 700)]), .9), (.33, call(.32, [(0, 700), (.12, 960), (.32, 880)]), 1), (.68, call(.75, [(0, 760), (.14, 900), (.4, 740), (.75, 480)]), 1))


def hum():
    # Exactly 2 seconds, and every wave fits: so it goes on without a gap.
    t = np.arange(2 * RATE) / RATE
    y = np.zeros_like(t)
    for f, a in ((110, .5), (165, .32), (220, .42), (330, .2), (440.5, .14), (660, .07)):
        y += a * np.sin(2 * np.pi * f * t + 2.2 * np.sin(2 * np.pi * 3 * t) * f / 330)
    return y * (.78 + .22 * np.sin(2 * np.pi * 6 * t))


def gulp():
    return join((0, fade(sweep(520, 190, .11, "soft"), .004, .03), .9), (.13, fade(sweep(170, 620, .12, "soft"), .004, .05), .8), (.34, voice(.34, [(0, 120), (.1, 150), (.34, 85)], [([(0, 420), (.34, 300)], 160, [(0, 1), (.34, 1)]), ([(0, 900), (.34, 700)], 220, [(0, .6), (.34, .3)])], [(0, 0), (.03, 1), (.34, 0)], rough=.5), .7))


def dark():
    return join((0, fade(sweep(700, 90, .6, "soft", .7, (.04, 13)), .005, .12), .9))


def wish():
    return join(*[(i * .075, bell(f, .9), .8) for i, f in enumerate((784, 988, 1175, 1568, 1976))])


def star():
    return join((0, bell(1318, .8), .9), (.06, bell(1976, .9), .7))


def press():
    t = np.arange(int(.42 * RATE)) / RATE
    y = sum(a * np.sin(2 * np.pi * 523 * k * t) * np.exp(-t / d) for k, a, d in ((1, 1, .12), (2, .3, .06), (6.2, .2, .025)))
    return y * np.minimum(1, t * 600) + wind(.42, 1500, 6000) * np.exp(-t / .03) * .12


def catch():
    return join((0, fade(sweep(280, 760, .12, "tri", .8), .004, .05), .8), (.09, bell(1046, .3), .35))


def inside():
    return join((0, fade(sweep(900, 300, .10, "tri"), .004, .02), .5), (.08, fade(sweep(260, 900, .14, "tri", .7), .004, .06), .9), (.18, bell(1568, .5), .5))


def beam():
    return fade(sweep(170, 520, .3, "soft", .6, (.05, 22)), .01, .16)


def drop():
    return fade(sweep(620, 210, .22, "tri", 1.2), .004, .1)


def boost():
    t = np.arange(int(.42 * RATE)) / RATE
    return wind(.42, 500, 3800) * bend(t, (0, 0), (.05, 1), (.42, 0)) * .45 + fade(sweep(240, 760, .42, "soft", .5), .01, .3) * .5


def big():
    t = np.arange(int(1.9 * RATE)) / RATE
    y = sweep(55, 220, 1.9, "soft", .7) * .7 + sweep(82.5, 330, 1.9, "soft", .7) * .5 + sweep(110, 442, 1.9, "tri", .7, (.01, 5)) * .5
    return y * bend(t, (0, 0), (.5, .7), (1.4, 1), (1.9, 0))


def long_():
    return join((0, fade(sweep(500, 1700, .42, "sin", 1.0, (.02, 9)), .02, .1), .7), (.42, bell(1568, .7), .7), (.5, bell(2093, .8), .6))


def chute():
    t = np.arange(int(.5 * RATE)) / RATE
    return join((0, fade(sweep(300, 1100, .22, "tri"), .004, .05), .7), (.2, wind(.5, 250, 2400) * bend(t, (0, 0), (.03, 1), (.5, 0)), .5))


def bonk():
    t = np.arange(int(.3 * RATE)) / RATE
    y = np.sin(2 * np.pi * (180 + 160 * np.exp(-t / .03)) * t) * np.exp(-t / .07) + .5 * np.sin(2 * np.pi * 640 * t) * np.exp(-t / .03)
    return join((0, y, 1), (.1, bell(1244, .5), .25), (.18, bell(1396, .5), .2), (.26, bell(1175, .5), .18))


def whine():
    # The wind of the snow farm: exactly 4 seconds, made from waves that fit.
    n = 4 * RATE
    s = np.fft.rfft(DICE.normal(0, 1, n))
    f = np.fft.rfftfreq(n, 1 / RATE)
    a = np.fft.irfft(s * np.exp(-(np.log(np.maximum(f, 1) / 520) / .35) ** 2), n)
    b = np.fft.irfft(s * np.exp(-(np.log(np.maximum(f, 1) / 900) / .25) ** 2), n)
    t = np.arange(n) / RATE
    return a * (.7 + .3 * np.sin(2 * np.pi * .5 * t)) + b * (.4 + .4 * np.sin(2 * np.pi * .25 * t))


SOUNDS = {
    "v_cow": (moo, -4), "v_cow2": (lambda: moo(1.18, .95, .06, .7), -4), "v_calf": (lambda: moo(1.95, .7, .04, .8), -5), "v_sheep": (baa, -5), "v_goat": (meh, -5), "v_pig": (oink, -5),
    "v_chicken": (cluck, -6), "v_bull": (bull, -4), "v_dog": (yip, -6), "v_hey": (hey, -5), "v_whoa": (whoa, -5), "crow": (crow, -5), "giant": (lambda: moo(.5, 2.1, .1, .8), -3),
    "l_beam": (hum, -10), "l_wind": (whine, -10), "gulp": (gulp, -4), "dark": (dark, -5), "wish": (wish, -5), "star": (star, -5), "press": (press, -6), "catch": (catch, -6), "in": (inside, -5),
    "beam": (beam, -7), "drop": (drop, -7), "boost": (boost, -6), "big": (big, -5), "long": (long_, -5), "chute": (chute, -5), "bonk": (bonk, -4),
}


def save(name):
    make, peak = SOUNDS[name]
    y = make()
    if not name.startswith("l_"):
        y = fade(y, .003, .02)
    y = y / np.abs(y).max() * 10 ** (peak / 20)
    raw = (y * 32767).astype("<i2").tobytes()
    out = DATA / f"{name}.ogg"
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "3", str(out)], input=raw, check=True)
    print(f"{name}: {len(y) / RATE:.2f} s, {out.stat().st_size // 1024} KB")


if __name__ == "__main__":
    for n in sys.argv[1:] or SOUNDS:
        save(n)
