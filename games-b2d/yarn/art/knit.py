"""Real knitting from flat drawings: each stitch is a V with two legs, and it takes its colour from the drawing below it.

    knit(picture, cell)     a drawing with thick dark lines becomes wool. The lines become a dark thread.
    cloth(chart, cell)      a pattern of colours becomes a piece of cloth that repeats at its edges.
"""
import math
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

INK = np.array([29, 20, 32], float)
SLOPE = 0.62


def stitch(h, w, cw, ch, x0=0.0, y0=0.0):
    """For each pixel: its column, its row, how high the wool is there, and how far it is across the leg."""
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    u = (x + 0.5 - x0) / cw
    v = (y + 0.5 - y0) / ch
    col = np.floor(u)
    p = np.abs(u - col - 0.5) * 2            # 0 in the middle of the V, 1 at its outer side
    q = v + SLOPE * p
    row = np.floor(q)
    f = q - row
    across = np.sin(np.pi * np.clip(p * 0.94 + 0.03, 0, 1)) ** 0.62
    along = np.sin(np.pi * np.clip(f, 0, 1)) ** 0.55
    return col, row, across * along, p, f


def shade(rgb, high, p, f, deep=0.70):
    """Light on the wool: dark and more colourful between the legs, light on their backs."""
    k = np.clip(high, 0, 1)[..., None]
    dark = rgb * deep * np.array([0.95, 0.90, 1.05])
    light = rgb + (255 - rgb) * 0.12
    out = dark + (light - dark) * np.clip(k * 1.12 - 0.06, 0, 1)
    # Light comes from the top: the upper part of each leg is lighter.
    top = np.clip(1 - np.abs(f - 0.36) / 0.30, 0, 1) * np.clip(1 - np.abs(p - 0.55) / 0.34, 0, 1)
    out += (255 - out) * (top * 0.20)[..., None]
    # The leg is made of two strands.
    ply = np.exp(-(((f - 0.56) / 0.07) ** 2)) * np.clip(k[..., 0], 0, 1)
    return out * (1 - 0.15 * ply)[..., None]


def blur(a, r):
    """The mean of a square of 2r + 1 pixels around each pixel."""
    for axis in (0, 1):
        n = a.shape[axis]
        pad = [(0, 0)] * a.ndim
        pad[axis] = (r + 1, r)
        c = np.cumsum(np.pad(a, pad, mode="edge"), axis=axis, dtype=np.float64)
        a = (np.take(c, np.arange(2 * r + 1, 2 * r + 1 + n), axis) - np.take(c, np.arange(0, n), axis)) / (2 * r + 1)
    return a


def spread(rgb, good):
    """Colours go on into the places that are not good."""
    a, n = np.where(good[..., None], rgb, 0), good.astype(float)
    out, done, r = a.copy(), good.copy(), 2
    while not done.all() and r < 260:
        w = blur(n, r)
        ok = (w > 1e-3) & ~done
        if ok.any():
            out[ok] = blur(a, r)[ok] / w[ok][:, None]
            done |= ok
        r = int(r * 1.8) + 1
    return out


def seed_of(name):
    return sum(ord(c) * (i + 7) for i, c in enumerate(name))


def knit(im, scale, cell=8.0, tall=0.80, fuzz=1.0, soft=0.0, name="", line=True, hair=None):
    """`cell` is the width of a stitch in units. `fuzz` is how many fibres stand out. `soft` makes a fluffy edge instead of a clean one."""
    a = np.asarray(im).astype(np.float32)
    h, w = a.shape[:2]
    alpha, rgb = a[..., 3] / 255, a[..., :3]
    dist = np.sqrt(((rgb - INK) ** 2).sum(-1))
    dark = np.clip(1 - (dist - 14) / 60, 0, 1) if line else np.zeros((h, w), np.float32)
    # The colours without the lines.
    base = spread(rgb, (alpha > 0.9) & (dist > 70)) if line else spread(rgb, alpha > 0.5)
    cw, ch = cell * scale, cell * scale * tall
    # Whole stitches, from the middle of the picture.
    col, row, high, p, f = stitch(h, w, cw, ch, (w / 2) % cw, (h / 2) % ch)
    cx = ((col + np.where((np.arange(w)[None, :] + 0.5 - (w / 2) % cw) / cw - col > 0.5, 0.73, 0.27)) * cw + (w / 2) % cw).astype(int).clip(0, w - 1)
    cy = ((row + 0.12) * ch + (h / 2) % ch).astype(int).clip(0, h - 1)
    flat = blur(base, max(1, int(cw * .16)))
    wool = shade(flat[cy, cx], high, p, f)
    # The dark thread: twisted, with a little light on it.
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    twist = 0.5 + 0.5 * np.sin((x * 1.0 + y * 1.25) * 2 * np.pi / (4.6 * scale))
    thread = INK + np.array([46, 34, 52]) * (twist ** 3)[..., None]
    out = wool + (thread - wool) * dark[..., None]
    res = np.concatenate([out.clip(0, 255), (alpha * 255)[..., None]], -1).astype("uint8")
    pic = Image.fromarray(res, "RGBA")
    if fuzz or soft:
        pic = fibres(pic, alpha, base, scale, fuzz, soft, seed_of(name), hair)
    return pic


def fibres(pic, alpha, base, scale, fuzz, soft, seed, hair):
    """Loose fibres at the edge. With `soft`, so many that the edge is fluffy."""
    dice = random.Random(seed)
    h, w = alpha.shape
    hard = alpha > 0.5
    gy, gx = np.gradient(np.asarray(Image.fromarray((alpha * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(2.2 * scale))).astype(np.float32))
    edge = hard & ~(np.roll(hard, 1, 0) & np.roll(hard, -1, 0) & np.roll(hard, 1, 1) & np.roll(hard, -1, 1))
    ys, xs = np.nonzero(edge)
    if len(ys) == 0:
        return pic
    big = 2
    over = Image.new("RGBA", (w * big, h * big))
    under = Image.new("RGBA", (w * big, h * big))
    d, e = ImageDraw.Draw(over), ImageDraw.Draw(under)
    length = len(ys) / scale              # units of edge

    def strand(draw, i, long, back, width, color, bend):
        x, y = xs[i], ys[i]
        nx, ny = -gx[y, x], -gy[y, x]
        m = math.hypot(nx, ny)
        if m < 1e-3:
            return
        nx, ny = nx / m, ny / m
        turn = dice.uniform(-.55, .55)
        nx, ny = nx * math.cos(turn) - ny * math.sin(turn), nx * math.sin(turn) + ny * math.cos(turn)
        px, py = x - nx * back * scale, y - ny * back * scale
        pts = []
        for k in range(6):
            t = k / 5
            s = (back + long) * scale * t
            b = bend * scale * t * t
            pts.append(((px + nx * s - ny * b) * big, (py + ny * s + nx * b) * big))
        draw.line(pts, fill=color, width=max(1, round(width * scale * big)), joint="curve")

    if soft:
        # A fluffy coat: many short dark hairs around it, and light hairs over the line.
        for _ in range(int(length * 3.0)):
            strand(e, dice.randrange(len(ys)), dice.uniform(0.6, 2.9) * soft, 3, .85, tuple(int(c) for c in INK) + (255,), dice.uniform(-2.0, 2.0))
        for _ in range(int(length * 1.7)):
            i = dice.randrange(len(ys))
            c = base[ys[i], xs[i]] if hair is None else np.array(hair, float)
            c = (c * dice.uniform(.88, 1.10) + dice.uniform(0, 16)).clip(0, 255)
            strand(d, i, dice.uniform(-3.2, -0.6) * soft, 6.5, .62, tuple(int(v) for v in c) + (240,), dice.uniform(-1.6, 1.6))
    for _ in range(int(length * 0.16 * fuzz)):
        i = dice.randrange(len(ys))
        c = base[ys[i], xs[i]] * .55 + INK * .45
        strand(d, i, dice.uniform(1.5, 5.5), 2, .38, tuple(int(v) for v in c) + (170,), dice.uniform(-5, 5))
    out = Image.new("RGBA", (w, h))
    out.alpha_composite(under.resize((w, h), Image.LANCZOS))
    out.alpha_composite(pic)
    out.alpha_composite(over.resize((w, h), Image.LANCZOS))
    return out


def cloth(chart, cw, ch, dark=None):
    """Cloth from a chart: rows of colours, one for each stitch. It repeats at its left and right side. cw and ch are pixels."""
    rows, cols = chart.shape[:2]
    h, w = int(rows * ch), int(cols * cw)
    col, row, high, p, f = stitch(h, w, cw, ch)
    c = chart[row.astype(int).clip(0, rows - 1), col.astype(int) % cols].astype(np.float32)
    out = shade(c, high, p, f)
    if dark is not None:
        out *= dark[:, None, None] if dark.ndim == 1 else dark[..., None]
    return Image.fromarray(out.clip(0, 255).astype("uint8"), "RGB")
