#!/usr/bin/env python3
"""Make data/art.png smaller: fewer steps between the colours, and no colour where nothing is seen.

Run this after `tools/build.sh fishing art`. The game then stays below 6 MB.
"""
import os
import numpy as np
from PIL import Image

path = os.path.join(os.path.dirname(__file__), "..", "data", "art.png")
a = np.array(Image.open(path).convert("RGBA")).astype(np.int32)
step = 4
rgb = np.clip((a[..., :3] + step // 2) // step * step, 0, 255)
alpha = np.where(a[..., 3] >= 254, 255, np.clip((a[..., 3] + 4) // 8 * 8, 0, 255))
rgb[a[..., :3] >= 254] = 255
out = np.dstack([rgb, alpha]).astype(np.uint8)
out[alpha == 0] = 0
Image.fromarray(out).save(path, "PNG", optimize=True)
print(path, os.path.getsize(path) // 1024, "KB")
