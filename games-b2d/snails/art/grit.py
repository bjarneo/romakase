"""Turn the twins, whose names start with `p_`, into pencil drawings on white paper: grey lines, and hatching for each tone."""
import numpy as np
from PIL import Image, ImageFilter

PAPER, SOFT, LEAD = np.array([252, 250, 245.]), np.array([168, 162, 176.]), np.array([88, 83, 100.])


def grit(name, im, scale):
    if not name.startswith("p_"):
        return im
    a = np.asarray(im).astype(float)
    alpha = a[..., 3:] / 255
    rgb = a[..., :3]
    tone = (rgb @ np.array([.30, .59, .11]))[..., None] / 255
    ink = np.clip((0.36 - tone) / 0.16, 0, 1)
    # The outline must not make hatching beside it, so the tone comes from the picture without lines.
    h, w = tone.shape[:2]
    y, x = np.mgrid[0:h, 0:w].astype(float)
    wob = 2.2 * np.sin(x * .031 + y * .017) + 1.6 * np.sin(y * .052 - x * .021)
    step = 12.0

    def lines(u, wide):
        d = np.abs(((u / step) % 1.0) - .5) * step
        return np.clip((wide / 2 - d) + .5, 0, 1)[..., None]
    fat = 2.4 + .9 * np.sin(x * .07) * np.sin(y * .06)
    one = lines(x + y + wob * 2, fat) * (tone < .80)
    two = lines(x * .9 - y * 1.1 + wob * 2, fat) * (tone < .58)
    base = PAPER * (1 - .10 * (tone < .80) - .08 * (tone < .58))
    out = base + (SOFT - base) * np.maximum(one, two) * .85
    # The line of the pencil is a little uneven.
    press = (.80 + .20 * np.sin(x * .11 + y * .23) * np.sin(x * .19 - y * .07))[..., None]
    out = out + (LEAD - out) * ink * press
    return Image.fromarray(np.concatenate([np.clip(out, 0, 255), alpha * 255], 2).round().astype("uint8"), "RGBA")
