"""Paint the sky of a mountain as one image all around: light, clouds, planets, real 3D mountains with shadows, and what lies far below.

    python3 art/sky.py 0 3 11      # paints data/sky00.webp, data/sky03.webp and data/sky11.webp
    python3 art/sky.py             # paints all

It reads the colours and the sun from src/map_NN.blood, and a line there has what only the image needs:  // sky land=3300 near=6200 eye=1500
The image goes once around. The game finds a direction with u = angle / 2 pi, and v as `row` gives it.
"""
import os, re, sys
from pathlib import Path
if os.environ.get("MALLOC_TOP_PAD_") is None:
    # Large arrays come and go all the time. When the memory stays with the program, this is five times as fast.
    os.environ.update(MALLOC_TOP_PAD_="268435456", MALLOC_MMAP_THRESHOLD_="4294967296", MALLOC_TRIM_THRESHOLD_="8589934592"); os.execv(sys.executable, [sys.executable, *sys.argv])
import numpy as np
from scipy import ndimage as nd
from PIL import Image

HERE = Path(__file__).resolve().parent.parent
# SKY=quick paints a small image in a quarter of the time, to try colours. Paint the final one without it.
W, H = (2048, 512) if os.environ.get("SKY") == "quick" else (4096, 1024)
GRID, CELL = (1536, 32.0) if W < 4096 else (3072, 16.0)  # The land around the eye: so many points, and so many metres between them.

# What each sky has. `land` is the height of the mountains, `capped` is how high the snow on them starts (0 to 1), `near` keeps them away from the eye, `eye` is the height of the eye above the clouds or the sea.
PLAIN = dict(land=2600, near=4600, eye=1200, capped=0.1, cirrus=0.4, stars=0, haze=1.0)

def smooth(a, b, x):
    u = np.clip((x - a) / (b - a), 0, 1); return u * u * (3 - 2 * u)
def mix(a, b, k): return a + (b - a) * np.asarray(k)[..., None]
def unit(v): return np.asarray(v, float) / np.linalg.norm(v)

class Noise:
    """Soft noise that repeats, from a table of directions."""
    def __init__(s, seed, n=256):
        a = np.random.default_rng(seed).random((n, n)) * 2 * np.pi; s.n = n; s.g = np.stack([np.cos(a), np.sin(a)], -1).astype(np.float32)
    def __call__(s, x, y):
        x, y = np.asarray(x, np.float32), np.asarray(y, np.float32); i, j = np.floor(x), np.floor(y); fx, fy = x - i, y - j
        i, j = i.astype(np.int32) % s.n, j.astype(np.int32) % s.n; k, l = (i + 1) % s.n, (j + 1) % s.n
        def dot(a, b, x, y): g = s.g[a, b]; return g[..., 0] * x + g[..., 1] * y
        u = fx * fx * fx * (fx * (fx * 6 - 15) + 10); v = fy * fy * fy * (fy * (fy * 6 - 15) + 10)
        a = dot(i, j, fx, fy); b = dot(k, j, fx - 1, fy); c = dot(i, l, fx, fy - 1); d = dot(k, l, fx - 1, fy - 1)
        return (a + (b - a) * u) * (1 - v) + (c + (d - c) * u) * v
    def sum(s, x, y, parts=5, more=2.03, less=0.5):
        out, k = 0, 1.0
        for q in range(parts): out = out + k * s(x + 17.3 * q, y - 9.1 * q); x, y, k = x * more, y * more, k * less
        return out

def read(n):
    """The colours and the sun of a mountain, from its source file."""
    t = (HERE / f"src/map_{n:02d}.blood").read_text(); card = re.search(r"const CARD_.*", t)[0]; t = t[t.index("fn map_"):]; m = {}
    for a, b in re.findall(r"\b(top|low|snow|shade): b2d\.hex\(0x(\w{6})\)", card): m[a] = np.array([int(b[i:i + 2], 16) for i in (0, 2, 4)]) / 255
    for a, b in re.findall(r"\b(\w+): b2d\.hex\(0x([0-9A-Fa-f]{6})\)", t): m[a] = np.array([int(b[i:i + 2], 16) for i in (0, 2, 4)]) / 255
    if "snow" not in m: q = re.search(r"let snow = b2d\.hex\(0x(\w{6})\)", t); m["snow"] = np.array([int((q[1] if q else "F2F6FF")[i:i + 2], 16) for i in (0, 2, 4)]) / 255
    m["sun"] = unit([float(v) for v in re.search(r"\bsun: b2d\.V3 \{ x: ([-\d.]+), y: ([-\d.]+), z: ([-\d.]+)", t).groups()])
    for a, b in re.findall(r"\b(seed|clouds|disc|halo|peaks): ([\d.]+)", t): m[a] = float(b)
    # A line in the source of the map has what only the painter needs:  // sky land=3300 near=6200 eye=1500 stars=1
    for a, b in re.findall(r"(\w+)=([-\d.]+)", " ".join(re.findall(r"// sky (.*)", t))): m[a] = float(b)
    m["below"] = (re.search(r"\bbelow: \.(\w+)", t) or [0, "Haze"])[1]
    m["orbs"] = [dict(way=unit([float(v) for v in o[:3]]), size=float(o[3]), light=o[4], dark=o[5], ring=float(o[6] or 0)) for o in
        re.findall(r"Orb \{ way: b2d\.v3\(([-\d.]+), ([-\d.]+), ([-\d.]+)\), size: ([\d.]+), light: b2d\.hex\(0x(\w{6})\), dark: b2d\.hex\(0x(\w{6})\)(?:, ring: ([\d.]+))?", t)]
    d = dict(clouds=0.35, halo=1.0, peaks=1.0, disc=0.0, cloud=np.ones(3), cloud_dark=np.array([0.7, 0.77, 0.88]), dark=np.array([0.2, 0.22, 0.31]))
    m = {**d, **PLAIN, **m}
    m.setdefault("mid", (m["low"] + m["top"]) / 2); m.setdefault("disc_color", np.ones(3))
    return m

def row(e):
    """Where an angle above the horizon lies in the image, from 0 at the top to 1. The rows are close together at the horizon."""
    t = e / (np.pi / 2); return 0.5 - 0.5 * 1.6 * t / (1 + 0.6 * np.abs(t))
def angle(v):
    s = (0.5 - v) * 2; return s / (1.6 - 0.6 * np.abs(s)) * np.pi / 2

def ways():
    a = (np.arange(W) + 0.5) / W * 2 * np.pi; e = angle((np.arange(H) + 0.5) / H)
    A, E = np.meshgrid(a, e); return A, E, np.stack([np.sin(A) * np.cos(E), np.sin(E), np.cos(A) * np.cos(E)], -1).astype(np.float32)

def sky(m, to):
    """The light of the sky without anything in it."""
    y = np.clip(to[..., 1], 0, 1); near = np.clip(to @ m["sun"], 0, 1)
    c = np.where(y[..., None] < 0.24, mix(m["low"], m["mid"], smooth(0, 0.24, y)), mix(m["mid"], m["top"], smooth(0.24, 0.85, y)))
    return mix(c, m["disc_color"], np.clip(m["halo"] * (0.55 * near ** 48 + 0.28 * near ** 9 + 0.12 * near ** 3), 0, 0.92))

def put_stars(m, to, c, dice):
    """Stars of many sizes, and a band of light with dust in it."""
    n = Noise(int(m["seed"]) + 9); band = np.exp(-((to @ unit([0.55, 0.6, -0.4])) / 0.24) ** 2)
    dust = 0.5 + n.sum(to[..., 0] * 5 + 9, to[..., 1] * 5 + to[..., 2] * 4, 6)
    up = smooth(0.02, 0.35, to[..., 1]) * m["stars"]
    c = mix(c, np.clip(m["mid"] * 1.5 + 0.12, 0, 1), np.clip(band * dust * 0.75, 0, 1) * up)
    A, E = dice.random(5200) * 2 * np.pi, np.arcsin(dice.random(5200) ** 0.8)
    x, y = (A / (2 * np.pi) * W).astype(int) % W, np.clip(row(E) * H, 1, H - 2).astype(int); k = dice.random(5200) ** 5 * 1.1 + 0.16
    s = np.zeros((H, W, 3)); tint = mix(np.array([0.75, 0.85, 1.0]), np.array([1.0, 0.86, 0.7]), dice.random(5200)); np.add.at(s, (y, x), tint * k[:, None])
    s += nd.gaussian_filter(np.where(s > 0.75, s, 0), (0.9, 0.9, 0), mode="wrap") * 3
    return c + s * up[..., None]

def put_orbs(m, to, c):
    for i, o in enumerate(m["orbs"]):
        col = lambda h: np.array([int(h[k:k + 2], 16) for k in (0, 2, 4)]) / 255
        w = o["way"]; l = unit(np.cross([0, 1, 0], w)); u = np.cross(w, l); f = to @ w; ok = f > 0.05
        x, y = np.where(ok, to @ l / np.maximum(f, 0.05), 9) / o["size"], np.where(ok, to @ u / np.maximum(f, 0.05), 9) / o["size"]
        def ring(front):
            if not o["ring"]: return 0 * x
            X, Y = x * 0.94 + y * 0.34, (y * 0.94 - x * 0.34) / 0.24; r = np.hypot(X, Y) / o["ring"]
            lines = 0.62 + 0.38 * np.sin(r * 41) * np.sin(r * 17 + 1)
            return smooth(1.22, 1.27, r) * (1 - smooth(2.0, 2.1, r)) * (1 - 0.85 * smooth(1.58, 1.6, r) * (1 - smooth(1.65, 1.67, r))) * lines * ((Y < 0) if front else (Y >= 0)) * 0.85
        c = mix(c, col(o["light"]) * 0.6 + 0.4, ring(False))
        r = np.hypot(x, y); z = np.sqrt(np.clip(1 - r * r, 0, 1)); n = Noise(int(m["seed"]) + 30 + i)
        lit = smooth(-0.12, 0.8, x * (l @ m["sun"]) + y * (u @ m["sun"]) - z * (w @ m["sun"]) + 0.12)
        q = n.sum(x * 1.6 / (0.55 + z) + 3, y * 3.4 / (0.55 + z) + n.sum(x * 2, y * 2, 3) * 0.7, 6)
        holes = np.clip(np.abs(n.sum(x * 5, y * 5, 3)) * 3, 0, 1)
        d = mix(col(o["dark"]), col(o["light"]), np.clip(0.55 + q * 0.95, 0, 1) * (0.8 + 0.2 * holes)) * (0.72 + 0.28 * z[..., None])
        c = mix(c, mix(c * 0.72 + col(o["dark"]) * 0.18, d, lit), 1 - smooth(1 - 0.012 / o["size"] * 0.12, 1.002, r))
        c = mix(c, col(o["light"]), 0.22 * np.exp(-np.clip(r - 1, 0, 9) * 5) * (r > 1))
        c = mix(c, col(o["light"]) * 0.6 + 0.4, ring(True))
    return c

def put_clouds(m, to, c):
    """Heaps of clouds on a flat roof, with a light side, a dark side and a bright edge at the sun, and thin ice clouds above them."""
    n = Noise(int(m["seed"]) + 3); y = to[..., 1]; k = 1 / (np.clip(y, 0, 1) + 0.11); x, z = to[..., 0] * k, to[..., 2] * k; near = np.clip(to @ m["sun"], 0, 1)
    if m["cirrus"]:
        t = n.sum(x * 0.5, z * 0.5, 3); a, b = x * 0.8 + z * 0.6, z * 0.8 - x * 0.6
        thin = smooth(0.02, 0.5, n.sum(a * 0.55 + t, b * 2.6 + t * 1.6, 7, less=0.56)) * smooth(0.05, 0.3, y)
        c = mix(c, m["cloud"], thin * 0.6 * m["cirrus"])
    if m["clouds"] <= 0: return c
    def dense(x, z):
        w = n.sum(x * 0.7 + 5, z * 0.7, 3) * 0.55
        return n.sum(x * 0.75 + w, z * 0.75 - w, 8, less=0.53)
    d = dense(x, z); at = 0.34 - 0.62 * m["clouds"]; thick = smooth(at, at + 0.2, d) * smooth(0.0, 0.1, y)
    s = m["sun"]; far = sum(np.clip(dense(x + s[0] * q, z + s[2] * q) - at, 0, 1) * w for q, w in ((0.05, 0.4), (0.12, 0.35), (0.25, 0.25)))
    fine = n.sum(x * 3.1 + d * 2, z * 3.1 - d * 2, 6, less=0.6)
    lit = np.exp(-far * 2.1) * 0.95 + 0.75 * fine + 0.18 * smooth(0.5, 0.0, d - at) + 0.3 * near ** 8
    body = mix(m["cloud_dark"], m["cloud"], np.clip(lit, 0, 1)); body = mix(body, m["disc_color"], np.clip((1 - thick) * near ** 10, 0, 1) * 0.8)
    return mix(c, mix(body, sky(m, to), smooth(0.24, 0.03, y) * 0.7), thick * 0.96)

def puffs(dice, parts):
    """The top of a sea of clouds: heaps of round balls in many sizes."""
    h = np.zeros((GRID, GRID), np.float32)
    for size, high, share in parts:
        n = GRID // 4; mark = np.ones((n, n), bool); step = size / CELL / 4; many = int((n / step) ** 2 * share)
        mark[dice.integers(0, n, many), dice.integers(0, n, many)] = False
        d = nd.distance_transform_edt(mark) / step
        h += high * np.sqrt(np.clip(1 - np.minimum(d, 1) ** 2, 0, 1)).repeat(4, 0).repeat(4, 1)[:GRID, :GRID]
    return nd.gaussian_filter(h, 1.1)

def shade(h, sun, soft=0.0):
    """Light on heights: the normal, the shadow that other heights throw, and how open each place is."""
    gz, gx = np.gradient(h, CELL); n = np.stack([-gx, np.ones_like(h), -gz], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
    lit = np.clip((n @ sun + soft) / (1 + soft), 0, 1); flat = np.hypot(sun[0], sun[2]); rise = max(sun[1], 0.12) / max(flat, 1e-3); dark = np.zeros_like(h)
    for q in np.unique(np.round(np.geomspace(2, 170, 34))):
        moved = nd.shift(h, (-sun[2] / flat * q, -sun[0] / flat * q), order=0, mode="nearest"); dark = np.maximum(dark, smooth(0, 26 + q * 0.7, moved - h - rise * q * CELL))
    free = np.clip(0.62 + (h - nd.gaussian_filter(h, 14)) / 230 + (h - nd.gaussian_filter(h, 50)) / 900, 0.2, 1)
    return n, lit * (1 - dark * 0.93), free

def land(m, dice):
    """High mountains with ridges. The steep parts take less of the small waves, as in real mountains."""
    p = (np.arange(GRID) - GRID / 2) * CELL; X, Z = np.meshgrid(p, p); far = np.hypot(X, Z); n = Noise(int(m["seed"]) + 70)
    x, y = X / 5200, Z / 5200; w = n.sum(x * 0.7, y * 0.7, 3) * 0.6; x, y = x + w, y - w; h = np.zeros_like(X); k, dx, dz, last = 1.0, 0.0, 0.0, 1.0
    for q in range(9):
        r = 1 - np.abs(n(x, y)) * 2.1; r = np.clip(r, 0, 1) ** 2; h += r * k * last / (1 + 0.35 * q * (dx * dx + dz * dz)); gz, gx = np.gradient(r * k); dx, dz = dx + gx * 9, dz + gz * 9
        last = np.clip(r * 1.7, 0, 1) if q else np.clip(r * 1.3, 0, 1); x, y = x * 1.93 + 3.7, y * 1.93 - 1.9; k *= 0.52
    ring = smooth(m["near"] * 0.55, m["near"] * 1.25, far); group = 0.45 + 1.1 * smooth(-0.35, 0.45, n.sum(X / 9000 + 7, Z / 9000, 2))
    return h * m["land"] * m["peaks"] * ring * group * 0.92 - 420 * (1 - ring) - 60, X, Z

def paint(n):
    m = read(n); dice = np.random.default_rng(int(m["seed"]) * 7 + 1); A, E, to = ways(); sun = m["sun"]
    c = sky(m, to).astype(np.float64)
    if m["stars"]: c = put_stars(m, to, c, dice)
    c = put_orbs(m, to, c)
    if m["disc"]:
        r = np.arccos(np.clip(to @ sun, -1, 1)) / m["disc"]; c = mix(c, m["disc_color"], 1 - smooth(0.96, 1.03, r)); c = mix(c, m["disc_color"], 0.5 * np.exp(-np.clip(r - 1, 0, 99) * 1.4) * (r > 1))
    c = put_clouds(m, to, c); clear = sky(m, np.stack([to[..., 0], np.abs(to[..., 1]) * 0.35 + 0.02, to[..., 2]], -1))
    # The land, and the clouds or the water between the mountains.
    h, X, Z = land(m, dice); eye = m["eye"]; level = np.full_like(h, -9e3); kind = m["below"]
    if kind == "Clouds": level = puffs(dice, ((3400, 420, 1.1), (1300, 300, 1.3), (520, 150, 1.6), (210, 70, 1.9), (90, 26, 2.2))) - 420
    elif kind == "Sea": level = np.zeros_like(h)
    elif kind in ("Lava", "Forest", "Haze", "Dark"): level = Noise(int(m["seed"]) + 71).sum(X / 1500, Z / 1500, 6) * (150 if kind != "Haze" else 60) - 40
    g, light, free = shade(np.maximum(h, level), sun * [1, 1, 1], 0.12); top = np.maximum(h, level); is_land = h > level
    slope = g[..., 1]; nn = Noise(int(m["seed"]) + 72); small = nn.sum(X / 420, Z / 420, 6)
    white = smooth(0.5, 0.66, slope + small * 0.16 + np.clip((top / max(1.0, m["land"] * m["peaks"]) - m["capped"]) * 0.5, -0.4, 0.3))
    stone = mix(m["dark"], m["rock"], np.clip(0.55 + small * 0.8 + 0.12 * np.sin(top / 34 + small * 5), 0, 1)); warm = np.clip(m["light"] * 1.15 + 0.1, 0, 1.3); cool = m["air"]
    def lit(col, wrap=0.0): return col * (np.clip(light + wrap, 0, 1)[..., None] * warm * 0.95 + free[..., None] * cool * 0.75)
    col = lit(mix(stone, m["snow"], white))
    if kind == "Clouds": soft = np.clip(light * 0.75 + free * 0.75 - 0.36, 0, 1); other = mix(m["cloud_dark"], m["cloud"], soft)
    elif kind == "Forest": trees = nd.gaussian_filter(dice.random(h.shape), 0.8); other = lit(mix(m["dark"], m["skin"], np.clip((trees - 0.35) * 3.2, 0, 1))) * 0.9
    elif kind == "Lava": crack = np.abs(nn.sum(X / 900, Z / 900, 4)); other = lit(np.broadcast_to(m["dark"], h.shape + (3,)) * 0.8) + np.exp(-crack * 26)[..., None] * [1.0, 0.36, 0.06] + np.exp(-crack * 7)[..., None] * [0.28, 0.05, 0.0]
    elif kind == "Sea": other = np.broadcast_to(m["air"] * 0.55 + m["top"] * 0.25, h.shape + (3,)) * (0.92 + 0.3 * small[..., None])
    elif kind == "Dark": other = lit(mix(m["dark"] * 0.5, m["dark"], np.clip(0.5 + small, 0, 1)))
    else: other = np.broadcast_to(m["low"], h.shape + (3,))
    col = np.where(is_land[..., None], col, other)
    # Go away from the eye in rings. What a ring shows above all nearer rings gets its colour.
    a = (np.arange(W) + 0.5) / W * 2 * np.pi; sa, ca = np.sin(a), np.cos(a); best = np.full(W, float(H)); end = GRID / 2 * CELL * 0.995
    out, filled = np.zeros((H, W, 3)), np.zeros((H, W), bool); low = clear
    v = np.arange(H)[:, None]
    for r in np.concatenate([np.geomspace(60, 3500, 520), np.linspace(3500, end, 1500)[1:]]):
        at = np.stack([(ca * r) / CELL + GRID / 2, (sa * r) / CELL + GRID / 2]); y = nd.map_coordinates(top, at, order=1, mode="nearest")
        line = row(np.arctan2(y - eye - r * r / 9.0e7 * 0, r)) * H; new = line < best
        if not new.any(): continue
        i0 = int(max(0, np.floor(line[new].min()))); i1 = int(min(H, np.ceil(best[new].max()) + 1)); part = (v[i0:i1] >= np.floor(line)) & (v[i0:i1] < np.ceil(best)) & ~filled[i0:i1]
        if part.any():
            colour = np.stack([nd.map_coordinates(col[..., k], at, order=1, mode="nearest") for k in range(3)], -1)
            fog = np.clip(1 - np.exp(-(r / 15500) ** 1.25 * m["haze"] * 1.25), 0, 1) if kind != "Dark" else np.clip(1 - np.exp(-r / 9000), 0, 1)
            fog = np.clip(fog + smooth(end * 0.7, end, r) * 0.6 * (1 - fog), 0, 1); q, p = np.nonzero(part); out[q + i0, p] = colour[p] * (1 - fog) + low[q + i0, p] * fog; filled[i0:i1] |= part
        best = np.minimum(best, line)
    edge = nd.gaussian_filter(filled.astype(np.float32), 0.55, mode=("nearest", "wrap"))[..., None]
    out[~filled] = c[~filled]; c = c * (1 - edge) + out * edge
    if kind == "Haze" or m["peaks"] <= 0: c = mix(c, m["low"] * 0.75 + m["air"] * 0.25, smooth(0.0, -0.35, to[..., 1]) * 0.8)
    near = np.clip(to @ sun, 0, 1); c = c + (m["disc_color"] * m["halo"])[None, None] * (0.16 * near ** 14)[..., None] * filled[..., None]
    c += (dice.random(c.shape) - 0.5) / 255 * 1.5
    im = Image.fromarray((np.clip(c, 0, 1) * 255 + 0.5).astype(np.uint8)); im.save(HERE / f"data/sky{n:02d}.webp", quality=88, method=6)
    print(f"sky{n:02d}.webp", (HERE / f"data/sky{n:02d}.webp").stat().st_size // 1024, "KB"); return im

if __name__ == "__main__":
    for n in [int(a) for a in sys.argv[1:]] or range(12): paint(n)
