"""The voices of the animals and small sounds, made from waves with numpy. It writes data/v_NAME.ogg and data/s_NAME.ogg.

    ~/.cache/romakase-b2d/venv/bin/python art/voices.py

Each voice is a list of calls: from which tone to which tone, how long, and how the throat sounds."""
import subprocess
from pathlib import Path

import numpy as np

OUT = Path(__file__).parent.parent / "data"
RATE = 32000
dice = np.random.default_rng(4)


def call(f0, f1, long, throat=(700, 1200), wild=0.0, shake=(0, 0), air=0.0, bend=1.0, soft=0.02, rich=0.8):
    """One call. throat: two tones that sound strong. shake: how fast and how much the tone swings."""
    n = int(long * RATE)
    t = np.arange(n) / RATE
    k = (t / long) ** bend
    f = f0 * (f1 / f0) ** k
    f = f * (1 + shake[1] * np.sin(2 * np.pi * shake[0] * t))
    if wild:
        f = f * (1 + wild * np.interp(t, np.linspace(0, long, 24), dice.uniform(-1, 1, 24)))
    p = 2 * np.pi * np.cumsum(f) / RATE
    y = np.zeros(n)
    for h in range(1, 26):
        g = f * h
        loud = sum(np.exp(-((g - q) / (q * .32)) ** 2) for q in throat) + .16 / h
        y += np.where(g < RATE * .45, loud * rich ** (h - 1) * np.sin(p * h), 0)
    if air:
        w = dice.normal(0, 1, n)
        w = np.convolve(w, np.ones(6) / 6, "same")
        y = y + air * w * 2
    e = np.minimum(1, np.minimum(t / soft, (long - t) / (soft * 2.6)))
    return y / (np.abs(y).max() + 1e-6) * np.clip(e, 0, 1)


def rest(long):
    return np.zeros(int(long * RATE))


def save(name, *parts, loud=.75, echo=0.16):
    y = np.concatenate([*parts, rest(.18)])
    for d in (.041, .077):
        n = int(d * RATE)
        y[n:] += y[:-n] * echo
    y = y / np.abs(y).max() * loud
    raw = (y * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "3", str(OUT / f"{name}.ogg")], input=raw, check=True)


def giggle(f, n=4, throat=(900, 1900), step=.11):
    return [q for i in range(n) for q in (call(f * (1 + .06 * (i % 2)), f * 1.22, .075, throat, soft=.012), rest(step - .075))]


def bell(tones, step=.09, long=.7, bright=.35):
    y = np.zeros(int((step * len(tones) + long) * RATE))
    for i, f in enumerate(tones):
        n = int(long * RATE)
        t = np.arange(n) / RATE
        q = (np.sin(2 * np.pi * f * t) + bright * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-9 * t) + .22 * np.sin(2 * np.pi * f * 2 * t)) * np.exp(-6.5 * t) * np.minimum(1, t / .003)
        a = int(i * step * RATE)
        y[a:a + n] += q
    return y


# Voices for groups of animals. The game changes their tone a little for each animal.
save("v_squeak", *giggle(980, 3, (1500, 2600)), call(1100, 1700, .16, (1500, 2600), soft=.02))
save("v_giggle", *giggle(620, 5))
save("v_baa", call(420, 390, .62, (800, 1500), shake=(13, .055), rich=.86, soft=.05))
save("v_ribbit", call(240, 330, .13, (700, 1300), shake=(38, .16), rich=.9), rest(.05), call(260, 420, .2, (800, 1500), shake=(40, .16), rich=.9))
save("v_oink", call(270, 420, .12, (800, 1400), .05, (45, .10), .10), rest(.06), call(300, 220, .2, (700, 1300), .05, (45, .10), .12))
save("v_trumpet", call(300, 620, .22, (900, 1500), .01, (24, .02), .03, soft=.04), call(620, 520, .5, (1000, 1700), .01, (22, .03), .03, soft=.05))
save("v_purr", call(150, 190, .5, (500, 1000), .02, (26, .05), .04, soft=.08), call(300, 420, .3, (700, 1400), soft=.06))
save("v_moo", call(170, 240, .3, (450, 850), .01, soft=.08, rich=.88), call(240, 160, .7, (420, 800), .01, soft=.1, rich=.88))
save("v_quack", call(430, 330, .16, (1000, 1800), .02, (34, .05), .03, rich=.93), rest(.06), call(450, 330, .2, (1000, 1800), .02, (34, .05), .03, rich=.93))
save("v_woof", call(300, 200, .12, (600, 1100), .03, air=.05), rest(.1), call(330, 210, .15, (650, 1150), .03, air=.05))
save("v_chirp", *[q for f in (2100, 2500, 2300, 2900) for q in (call(f, f * 1.25, .07, (2600, 4000), soft=.012), rest(.04))])
save("v_hoot", call(360, 340, .2, (400, 700), soft=.06, rich=.5), rest(.12), call(360, 310, .5, (400, 700), shake=(6, .012), soft=.09, rich=.5))
save("v_roar", call(120, 210, .25, (450, 900), .05, (28, .08), .08, soft=.08, rich=.9), call(210, 130, .6, (450, 900), .05, (28, .08), .08, soft=.1, rich=.9))
save("v_meow", call(520, 780, .2, (900, 1700), soft=.05), call(780, 460, .42, (800, 1500), soft=.08))
save("v_buzz", call(220, 260, .5, (700, 1400), .02, (30, .03), .02, rich=.94, soft=.08))
save("v_whale", call(260, 520, .6, (500, 900), shake=(5, .02), soft=.15, rich=.6), call(520, 300, .7, (500, 900), shake=(5, .02), soft=.2, rich=.6), echo=.4)
save("v_robot", *[q for f in (520, 780, 660, 1040) for q in (call(f, f, .09, (1000, 2000), soft=.006, rich=.9), rest(.03))])
save("v_star", bell([1046, 1318, 1568, 2093], .08))
save("v_hey", call(420, 620, .16, (700, 1300), soft=.03), call(620, 540, .24, (700, 1500), soft=.05))
# Small sounds.
save("s_yawn", call(260, 420, .45, (500, 900), .01, soft=.16, air=.05), call(420, 200, .8, (500, 900), .01, soft=.2, air=.08), loud=.6)
save("s_burp", call(300, 560, .1, (600, 1100), soft=.02), rest(.03), call(520, 760, .16, (700, 1400), soft=.03), loud=.6)
save("s_empty", call(420, 300, .2, (600, 1000), soft=.04), rest(.05), call(330, 230, .34, (500, 900), soft=.07), loud=.55)
save("s_join", bell([523, 659, 784], .06, .5), loud=.6)
save("s_part", bell([784, 659, 523], .06, .4), loud=.5)
save("s_wish", bell([784, 988, 1175, 1568, 1976], .075, .9), loud=.8, echo=.28)
save("s_stage", bell([784, 1175], .09, .6), loud=.6)
save("s_all", bell([523, 659, 784, 1046, 1318, 1568, 2093, 2637], .085, 1.2), loud=.8, echo=.35)
save("s_gold", bell([1318, 1661, 1976, 2637, 3322], .07, 1.0), loud=.75, echo=.35)
save("s_bow", bell([523, 587, 659, 784, 880, 1046, 1175, 1318], .1, 1.0), loud=.6, echo=.35)
save("s_ice", bell([2093, 2637, 3136], .05, .5, .6), loud=.5, echo=.3)
save("s_catch", call(500, 900, .1, (900, 1800), soft=.01), loud=.5)
save("s_tick", bell([1318], .05, .12), loud=.4)
save("s_choose", bell([784, 1175, 1568], .055, .4), loud=.55)
save("s_flower", bell([1046], .05, .55, .25), loud=.5)
