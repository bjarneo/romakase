"""The dark look of Far Haul: tools/atlas.py sends each finished part through `grit`.

It takes the sweetness out of the colors, puts hard ink shadows on the side away from the light, and adds dirt,
scratches and grain. White parts are colored by the game later, so they only get shadows and grain.
A part whose name is in CLEAN stays as it is.
"""
import zlib

import numpy as np
from PIL import Image, ImageFilter

CLEAN = ("glow", "beam", "ray", "light", "spark", "shine", "halo", "button", "sign", "fire", "flame", "lava", "jet", "star", "tick", "arrow", "coin")
# The haulers and the small pictures must stay clear on dark ground, so they get less of it.
SOFT = ("juno_", "moss_", "pip_", "bolt_", "bot_", "item", "gun", "gadget", "cannon", "suit", "heart", "drill")
INK = np.array([18, 11, 17], np.float32)


def noise(rng, h, w, size):
    """Soft noise from 0 to 1 with spots of about `size` pixels."""
    small = rng.random((max(2, int(h / size) + 2), max(2, int(w / size) + 2))).astype(np.float32)
    im = Image.fromarray((small * 255).astype(np.uint8)).resize((w, h), Image.Resampling.BICUBIC)
    return np.asarray(im, np.float32) / 255


def soft(mask, r):
    return np.asarray(Image.fromarray(np.clip(mask, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r)), np.float32)


def grit(name, image, k):
    if any(word in name for word in CLEAN) or image.width < 10 or image.height < 10:
        return image
    a = np.asarray(image.convert("RGBA"), np.float32)
    rgb, alpha = a[..., :3].copy(), a[..., 3]
    h, w = alpha.shape
    rng = np.random.default_rng(zlib.crc32(name.encode()))
    on = alpha > 8
    high, low = rgb.max(2), rgb.min(2)
    grey = rgb @ np.array([0.3, 0.59, 0.11], np.float32)
    white = float((high - low)[on].mean()) < 14 and float(grey[on].mean()) > 150
    lines = grey < 58
    easy = name.startswith(SOFT) and not name.startswith("suit_")
    # Less color, more contrast, and the middle tones go down.
    if not white:
        t = np.clip(rgb / 255, 0, 1)
        t = grey[..., None] / 255 + (t - grey[..., None] / 255) * (0.95 if easy else 0.74)
        t = np.clip(t, 0, 1) ** (0.86 if easy else 1.28)
        t *= np.array([1.0, 0.965, 0.93], np.float32)
        rgb = t * 255
    # The side away from the light: the shape minus itself, moved up and to the left.
    r = max(2.0, min(w, h) * 0.13)
    s = int(max(2, min(w, h) * 0.10))
    base = np.pad(alpha, ((0, s), (0, s)))[s:, s:]
    dark = np.clip((alpha - soft(base, r * 0.55)) / 255, 0, 1)
    lower = np.linspace(0, 1, h, dtype=np.float32)[:, None] ** 2.2
    shade = np.clip(dark * 1.05 + lower * 0.34, 0, 1)
    # Hatching where the shadow begins, and solid ink where it is deep.
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    step = 7.0 * max(0.7, k / 2)
    wave = ((xx + yy * 1.0) + noise(rng, h, w, 18 * k / 2) * 6) % step / step
    hatch = ((shade > 0.36) & (wave < np.clip((shade - 0.36) * 1.5, 0, 0.62))).astype(np.float32)
    hatch = soft(hatch * 255, 0.55) / 255
    force = 0.45 if white or easy else 0.78
    mix = np.clip(shade * 0.42 + hatch * 0.62, 0, 0.92) * force
    rgb = rgb * (1 - mix[..., None]) + INK * mix[..., None]
    # Dirt in large spots, more of it near the ground, and scratches.
    dirt = noise(rng, h, w, 26 * k / 2) * 0.6 + noise(rng, h, w, 7 * k / 2) * 0.4
    dirt = np.clip((dirt - 0.52 + lower * 0.12) * 5, 0, 1) * (0.12 if white else 0.2 if easy else 0.3)
    rgb = rgb * (1 - dirt[..., None]) + np.array([46, 32, 26], np.float32) * dirt[..., None]
    grain = (rng.random((h, w)).astype(np.float32) - 0.5) * (9 if white else 15)
    rgb += np.where(lines, 0, grain)[..., None]
    out = np.dstack([np.clip(rgb, 0, 255), alpha])
    return Image.fromarray(out.astype(np.uint8), "RGBA")
