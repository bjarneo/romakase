"""Draw the way down of a mountain from above and from the side, before the game builds it.

    ~/.cache/romakase-b2d/blend/bin/python art/plan.py 0 OUT.png          reads src/map_00.blood
It prints where each leg starts, how low the track is there, and where two parts of the track come too near to each other. Two parts must stay
2 x (wide + rim) apart, because the ground is one net of heights and cannot lie over itself. `turn` is to the left, and left is +x at the start.
Blue numbers are the metres down the way. A cross with a name comes from a line like:  // mark trunk 120 -40 90   (x, z and the radius)
"""
import math, re, sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
STEP = 3.0
SIDES = dict(HILL=8, WALL=8, CLIFF=8, OPEN=4, PIPE=9, DROP=4)
def read(n):
    text = (Path(__file__).resolve().parent.parent / f"src/map_{n:02d}.blood").read_text(); legs = []
    for m in re.finditer(r"^\s*Leg \{(.*)\}", text, re.M):
        d = dict(long=0, turn=0, drop=0.26, wide=14, fall=0, rim=4, ramp=0, gap=0, body="Hill")
        for k, v in re.findall(r"(\w+): (-?[\w.]+)", m[1]):
            if k in d: d[k] = v.strip(".") if k == "body" else float(v)
        legs.append(d)
    marks = [(a, float(x), float(z), float(r)) for a, x, z, r in re.findall(r"// mark (\w+) (-?[\d.]+) (-?[\d.]+) ([\d.]+)", text)]; return legs, marks
def line(legs):
    x = y = z = yaw = 0.0; drop, wide = legs[0]["drop"], legs[0]["wide"]; out, starts = [], []
    for i, l in enumerate(legs):
        n = max(int(l["long"] / STEP), 1); y -= l["fall"]; starts.append(len(out))
        if l["fall"]: drop = max(drop, l["drop"])
        for q in range(n):
            drop += (l["drop"] - drop) / 6; wide += (l["wide"] - wide) / 6; u = (q + .5) / n; yaw += math.radians(l["turn"]) / n * 6 * u * (1 - u); x += math.sin(yaw) * STEP; z += math.cos(yaw) * STEP; y -= drop * STEP; out.append((x, y, z, wide, l["rim"] if l["body"] != "Hill" else 40, i, yaw))
    return np.array(out), starts
if __name__ == "__main__":
    legs, marks = read(int(sys.argv[1])); p, starts = line(legs)
    for i, s in enumerate(starts): print(f"leg {i:2}  far {s * 3:5}  x {p[s, 0]:7.0f}  y {p[s, 1]:7.0f}  z {p[s, 2]:7.0f}  yaw {math.degrees(p[s, 6]):6.0f}")
    print(f"end     far {len(p) * 3:5}  x {p[-1, 0]:7.0f}  y {p[-1, 1]:7.0f}  z {p[-1, 2]:7.0f}  yaw {math.degrees(p[-1, 6]):6.0f}    size {np.ptp(p[:, 0]):.0f} x {np.ptp(p[:, 2]):.0f} m")
    bad = [(i, j) for i in range(0, len(p), 4) for j in range(i + 30, len(p), 4) if math.hypot(p[i, 0] - p[j, 0], p[i, 2] - p[j, 2]) < p[i, 3] + p[j, 3] + min(p[i, 4], 9) + min(p[j, 4], 9) + 8]
    print("too near:", [(i * 3, j * 3) for i, j in bad[:: max(1, len(bad) // 8)]] or "nothing")
    gx, gz = np.meshgrid(np.arange(p[:, 0].min(), p[:, 0].max(), 8), np.arange(p[:, 2].min(), p[:, 2].max(), 8)); free = np.min([np.hypot(gx - q[0], gz - q[2]) - q[3] - min(q[4], 9) for q in p[::3]], 0); k = free.argmax(); print(f"largest free circle between the tracks: x {gx.flat[k]:.0f}  z {gz.flat[k]:.0f}  radius {free.flat[k]:.0f}")
    for a, x, z, r in marks: d = np.hypot(p[:, 0] - x, p[:, 2] - z) - r - p[:, 3] - np.minimum(p[:, 4], 9); print(f"mark {a}: the edge of the track comes to {d.min():.0f} m at far {d.argmin() * 3}")
    size = 900; lo = np.array([p[:, 0].min(), p[:, 2].min()]) - 60; k = (size - 20) / (max(np.ptp(p[:, 0]), np.ptp(p[:, 2])) + 120); f = lambda x, z: (size - 10 - (x - lo[0]) * k, size - 10 - (z - lo[1]) * k)
    im = Image.new("RGB", (size * 2, size), 0xF4F0EA); d = ImageDraw.Draw(im)
    for a, x, z, r in marks: cx, cy = f(x, z); d.ellipse((cx - r * k, cy - r * k, cx + r * k, cy + r * k), fill=(196, 160, 120)); d.text((cx, cy), a, fill=0)
    for q in p:
        cx, cy = f(q[0], q[2]); r = q[3] * k; c = [(70, 120, 200), (230, 120, 60)][int(q[5]) % 2]; d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=c)
    for i in range(0, len(p), 33): cx, cy = f(p[i, 0], p[i, 2]); d.text((cx + 4, cy - 5), str(i * 3), fill=(0, 0, 0))
    h = (size - 40) / max(-p[-1, 1], len(p) * 3 / 1)
    d.line([(size + 20 + i * 3 * h, 20 - q[1] * h) for i, q in enumerate(p)], fill=(40, 60, 120), width=3); im.save(sys.argv[2])
