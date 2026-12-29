"""A small renderer for toys: solid forms, flat tones, a white highlight and thick dark outlines.

A model is a list of groups. Each group has a distance function and a material. The camera looks down at the same
angle as in the game. Each model is drawn in some directions from "away from us" (0) to "to us" (the last one).
The game mirrors them for the other half of the circle, so the light comes from the middle.
"""
import numpy as np
from PIL import Image

Q, UP = 0.72, 0.694
INK = np.array([0x1d, 0x14, 0x20], np.float32)
VIEW = np.array([0, UP, Q], np.float32)            # from the toy to the eye
LIGHT = np.array([0, 0.34, 0.94], np.float32)
LIGHT /= np.linalg.norm(LIGHT)
SHINE = LIGHT + VIEW
SHINE /= np.linalg.norm(SHINE)
FAR = 1e6


def rgb(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], np.float32)


# ------------------------------------------------------------------------------------------------ distances
def ball(p, c, r):
    return np.sqrt(((p - np.float32(c)) ** 2).sum(1)) - r


def egg(p, c, r, turn=0.0, axis=1):
    """An ellipsoid. `turn` leans it around the side axis (1), the up axis (2) or the forward axis (0)."""
    q = p - np.float32(c)
    if turn:
        q = spin(q, turn, axis)
    r = np.float32(r)
    k0 = np.sqrt(((q / r) ** 2).sum(1))
    k1 = np.sqrt(((q / (r * r)) ** 2).sum(1)) + 1e-6
    return k0 * (k0 - 1) / k1


def spin(q, a, axis):
    c, s = np.float32(np.cos(a)), np.float32(np.sin(a))
    i, j = {1: (0, 2), 2: (0, 1), 0: (1, 2)}[axis]
    out = q.copy()
    out[:, i] = q[:, i] * c - q[:, j] * s
    out[:, j] = q[:, i] * s + q[:, j] * c
    return out


def cone(p, a, b, ra, rb):
    """A stick with round ends and two sizes."""
    a, b = np.float32(a), np.float32(b)
    d = b - a
    h = np.clip(((p - a) @ d) / (d @ d), 0, 1)
    return np.sqrt(((p - a - h[:, None] * d) ** 2).sum(1)) - (ra + (rb - ra) * h)


def box(p, c, h, r=0.0):
    q = np.abs(p - np.float32(c)) - np.float32(h) + r
    return np.sqrt((np.maximum(q, 0) ** 2).sum(1)) + np.minimum(q.max(1), 0) - r


def ring(p, c, big, small, axis=2):
    q = p - np.float32(c)
    o = [i for i in range(3) if i != axis]
    a = np.sqrt(q[:, o[0]] ** 2 + q[:, o[1]] ** 2) - big
    return np.sqrt(a * a + q[:, axis] ** 2) - small


def tube(p, c, r, h, round_=0.0, axis=2):
    q = p - np.float32(c)
    o = [i for i in range(3) if i != axis]
    a = np.sqrt(q[:, o[0]] ** 2 + q[:, o[1]] ** 2) - r + round_
    b = np.abs(q[:, axis]) - h + round_
    return np.minimum(np.maximum(a, b), 0) + np.sqrt(np.maximum(a, 0) ** 2 + np.maximum(b, 0) ** 2) - round_


def join(k, *ds):
    """A soft union."""
    d = ds[0]
    for e in ds[1:]:
        h = np.clip(0.5 + 0.5 * (e - d) / k, 0, 1)
        d = e + (d - e) * h - k * h * (1 - h)
    return d


def cut(k, d, e):
    """Take the form `e` out of `d`, with a soft edge."""
    return -join(k, -d, e)


both = np.minimum


# ------------------------------------------------------------------------------------------------ drawing
class Look:
    """The place and the size of a picture: `box` is x, y, width and height in units, and (0, 0) is the middle of the toy at the water."""

    def __init__(self, box=(-90, -120, 180, 180), px=1.5, ss=3):
        self.box, self.px, self.ss = box, px, ss
        self.w, self.h = round(box[2] * px * ss), round(box[3] * px * ss)
        k = 1 / (px * ss)
        x = box[0] + (np.arange(self.w, dtype=np.float32) + 0.5) * k
        y = box[1] + (np.arange(self.h, dtype=np.float32) + 0.5) * k
        self.sx, self.sy = np.meshgrid(x, y)


def march(look, yaw, groups, water=-2.0):
    """One object, seen from this side: how deep each pixel is, its normal, its place on the toy and its material."""
    c, s = np.float32(np.cos(yaw)), np.float32(np.sin(yaw))
    way = np.float32([-UP * s, -UP * c, -Q])

    def starts(sx, sy):
        x, y, z = sx, sy * Q + UP * 230, -sy * UP + Q * 230
        return np.stack([x * c + y * s, -x * s + y * c, z], 1).astype(np.float32)

    def dist(p):
        best, mat = np.full(len(p), FAR, np.float32), np.zeros(len(p), np.int16)
        for i, (f, _) in enumerate(groups):
            d = f(p)
            m = d < best
            best[m], mat[m] = d[m], i
        return best, mat

    def walk(eye, fat, first):
        n = len(eye)
        t = first.copy()
        live, hit = np.arange(n), np.zeros(n, bool)
        for _ in range(80):
            p = eye[live] + t[live, None] * way
            d, _m = dist(p)
            d -= fat
            t[live] += d * 0.88
            done = d < 0.05
            hit[live[done]] = True
            live = live[~done & (p[:, 2] > water - 14) & (t[live] < 460)]
            if len(live) == 0:
                break
        return t, hit

    # First a few rough rays: they show where the toy is.
    r = 9
    cx, cy = look.sx[r // 2::r, r // 2::r], look.sy[r // 2::r, r // 2::r]
    fat = r / (look.px * look.ss) * 0.75
    t0, h0 = walk(starts(cx.ravel(), cy.ravel()), fat, np.zeros(cx.size, np.float32))
    big = np.repeat(np.repeat(h0.reshape(cx.shape), r, 0), r, 1)
    deep = np.repeat(np.repeat(np.where(h0, t0, 0).reshape(cx.shape), r, 0), r, 1)
    full, fdeep = np.zeros((look.h, look.w), bool), np.zeros((look.h, look.w), np.float32)
    h, w = min(look.h, big.shape[0]), min(look.w, big.shape[1])
    full[:h, :w], fdeep[:h, :w] = big[:h, :w], deep[:h, :w]
    idx = np.nonzero(full.ravel())[0]
    eye = starts(look.sx.ravel()[idx], look.sy.ravel()[idx])
    t, hit = walk(eye, 0.0, np.maximum(0, fdeep.ravel()[idx] - 6))
    idx, t, eye = idx[hit], t[hit], eye[hit]
    p = eye + t[:, None] * way
    # What is under the water is not drawn.
    dry = p[:, 2] > water
    idx, p, t = idx[dry], p[dry], t[dry]
    _, mat = dist(p)
    e = 0.35
    nm = np.zeros((len(p), 3), np.float32)
    for a in range(3):
        o = np.zeros(3, np.float32)
        o[a] = e
        nm[:, a] = dist(p + o)[0] - dist(p - o)[0]
    nm /= np.linalg.norm(nm, axis=1, keepdims=True) + 1e-9
    world = np.stack([nm[:, 0] * c - nm[:, 1] * s, nm[:, 0] * s + nm[:, 1] * c, nm[:, 2]], 1)
    return {"idx": idx, "t": t, "n": world, "p": p, "mat": mat, "groups": groups}


def paint(o, colors):
    """The colour of each point, and a number for each patch of colour, so that a line goes between two patches."""
    n, p = o["n"], o["p"]
    out = np.zeros((len(p), 3), np.float32)
    key = np.zeros(len(p), np.int32)
    lit = n @ LIGHT
    # A wide highlight: far to both sides, but not high.
    side = n[:, 0]
    up = n @ np.cross(SHINE, np.float32([1, 0, 0]))
    front = n @ SHINE
    for i, (_, mat) in enumerate(o["groups"]):
        m = o["mat"] == i
        if not m.any():
            continue
        tones = mat(p[m], n[m], colors) if callable(mat) else (mat if isinstance(mat, dict) else colors[mat], np.zeros(m.sum(), np.int32))
        if isinstance(tones[0], dict):
            lists = [(tones[0], np.ones(m.sum(), bool), 0)]
        else:
            lists = tones[0]
        k = tones[1] if not isinstance(tones[0], dict) else tones[1]
        res = np.zeros((m.sum(), 3), np.float32)
        l, sd, uu, fr, nz = lit[m], side[m], up[m], front[m], n[m][:, 2]
        pz = p[m][:, 2]
        for tone, where, _x in lists:
            base, shade = rgb(tone["base"]), rgb(tone["shade"])
            light = rgb(tone.get("light", tone["base"]))
            deep = rgb(tone.get("deep", tone["shade"]))
            col = np.where((l > tone.get("at", 0.34))[:, None], base, shade)
            col = np.where((l < tone.get("at2", -0.12))[:, None], deep, col)
            col = np.where((l > tone.get("top", 0.9))[:, None], light, col)
            g = tone.get("shine", 1.0)
            if g > 0:
                spot = (sd / (0.36 * g)) ** 2 + ((uu - 0.02) / (0.13 * g)) ** 2 < 1
                spot |= ((sd - 0.50 * g) / (0.075 * g)) ** 2 + ((uu - 0.0) / (0.085 * g)) ** 2 < 1
                spot |= ((sd + 0.50 * g) / (0.075 * g)) ** 2 + ((uu - 0.0) / (0.085 * g)) ** 2 < 1
                col = np.where((spot & (fr > 0.3))[:, None], rgb(tone.get("glint", "#ffffff")), col)
            res[where] = col[where]
        out[m] = res
        key[m] = (i + 1) * 100 + k
    return out, key


def grow(mask, r):
    """Make a mask larger by a circle."""
    out = mask.copy()
    h, w = mask.shape
    for q, turns in ((r, max(16, int(r * 4))), (r * 0.5, 12)):
        for a in np.arange(turns) * 2 * np.pi / turns:
            dx, dy = int(round(q * np.cos(a))), int(round(q * np.sin(a)))
            y0, y1, x0, x1 = max(0, dy), min(h, h + dy), max(0, dx), min(w, w + dx)
            out[y0:y1, x0:x1] |= mask[y0 - dy:y1 - dy, x0 - dx:x1 - dx]
    return out


def even(mask, r):
    """Close small holes in a line, and make its sides smooth: each point asks its neighbours two times."""
    m = mask.astype(np.float32)
    for _ in range(2):
        for axis in (0, 1):
            pad = [(0, 0), (0, 0)]
            pad[axis] = (r + 1, r)
            c = np.cumsum(np.pad(m, pad), axis=axis)
            m = (c[2 * r + 1:] - c[:-2 * r - 1] if axis == 0 else c[:, 2 * r + 1:] - c[:, :-2 * r - 1]) / (2 * r + 1)
    return m > 0.62


def compose(look, objects, colors, outer=5.0, inner=3.0):
    """Put objects together by their depth, and draw the lines. The result has 4 numbers for each fine pixel."""
    n = look.w * look.h
    depth = np.full(n, FAR, np.float32)
    col = np.zeros((n, 3), np.float32)
    key = np.zeros(n, np.int32)
    for num, o in enumerate(objects):
        c, k = o["cache"] if "cache" in o else paint(o, colors)
        idx = o["idx"]
        m = o["t"] < depth[idx]
        at = idx[m]
        depth[at], col[at], key[at] = o["t"][m], c[m], k[m] + 10000 * (num + 1)
    shape = (look.h, look.w)
    depth, key, col = depth.reshape(shape), key.reshape(shape), col.reshape(*shape, 3)
    solid = key > 0
    k = look.px * look.ss
    edge, strong, weak = (np.zeros(shape, bool) for _ in range(3))
    for dy, dx in ((0, 1), (1, 0)):
        cut_ = (slice(0, shape[0] - dy), slice(0, shape[1] - dx))
        a, b = key[cut_], key[dy:, dx:]
        jump = np.abs(depth[cut_] - depth[dy:, dx:])
        two = (a > 0) & (b > 0)
        edge[cut_] |= two & (a != b)
        strong[cut_] |= two & (jump > 11.0)
        weak[cut_] |= two & (jump > 5.0)
    # A soft fold gets a line only where it goes on from a hard one.
    edge |= weak & grow(strong, 5 * k)
    lines = even(grow(edge, inner * 0.5 * k), max(1, round(inner * 0.22 * k)))
    around = grow(solid, outer * k)
    out = np.zeros((*shape, 4), np.float32)
    out[around] = [*INK, 255]
    fill = solid & ~lines
    out[fill, :3] = col[fill]
    return out


def small(look, fine):
    """From fine pixels to a picture."""
    s = look.ss
    h, w = fine.shape[0] // s, fine.shape[1] // s
    f = fine[:h * s, :w * s].reshape(h, s, w, s, 4)
    a = f[..., 3:4] / 255
    rgb_ = (f[..., :3] * a).sum((1, 3))
    al = a.sum((1, 3))
    out = np.zeros((h, w, 4), np.float32)
    out[..., :3] = rgb_ / np.maximum(al, 1e-6)
    out[..., 3] = al[..., 0] / (s * s) * 255
    return Image.fromarray(np.clip(out + 0.5, 0, 255).astype(np.uint8), "RGBA")


def layer(full, base):
    """Only what is new in `full`."""
    m = (np.abs(full - base) > 0.5).any(2)
    out = np.zeros_like(full)
    out[m] = full[m]
    return out


# ------------------------------------------------------------------------------------------------ the sheet
def pack(parts, wide, out, name, gap=6):
    """parts: name, picture, pivot in pixels, pixels for a unit. Writes data/NAME.png and data/NAME.txt."""
    cut_ = []
    for n, im, px, py, k in parts:
        b = im.getbbox()
        if b is None:
            b = (0, 0, 1, 1)
        cut_.append((n, im.crop(b), px - b[0], py - b[1], k))
    cut_.sort(key=lambda p: (-p[1].height, p[0]))
    x = y = gap
    row, places = 0, []
    for _, im, *_x in cut_:
        if x + im.width + gap > wide:
            x, y, row = gap, y + row + gap, 0
        places.append((x, y))
        x, row = x + im.width + gap, max(row, im.height)
    high = y + row + gap
    assert high <= 4096, f"{name} is {high} high"
    sheet = Image.new("RGBA", (wide, high))
    lines = [f"scale {cut_[0][4]:g}"]
    for (n, im, px, py, k), at in zip(cut_, places):
        sheet.paste(im, at)
        lines.append(f"{n} {at[0]} {at[1]} {im.width} {im.height} {px:.1f} {py:.1f} {k:g}")
    sheet.save(out / f"{name}.png", optimize=True)
    (out / f"{name}.txt").write_text("\n".join(lines) + "\n")
    print(f"{name}: {len(parts)} parts, {wide} by {high}, {(out / f'{name}.png').stat().st_size // 1024} KB")
