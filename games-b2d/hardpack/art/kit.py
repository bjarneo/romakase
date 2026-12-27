"""Make models for Hardpack from soft shapes: a function gives the way to the surface, and Blender makes few triangles from it.

    from kit import *
    def rock(p): return smin(.3, ball(p, (0, .6, 0), (1.2, .8, 1)), box(p, (.5, .3, .2), (.6, .4, .5), .1)) + .12 * noise(p, .5)
    m = solid(rock, (-2, -.5, -2), (2, 2, 2), .06, 500)           # low corner, high corner, cell, triangles
    m.paint(lambda p, n: mix(0x5B5468, 0x8A8098, .5 + .5 * noise(p, .4)))
    m.snow(.55).light().save("rock1")                              # data/rock1.glb

y is up, +z is the front, one unit is one metre, and y = 0 is the ground. Let a shape go 0.3 m into the ground.
The game reads the colour, and from the texture coordinates how much snow lies on a corner (u) and how light it is (v), so each mountain gives its own colour to the snow.
Run it with ~/.cache/romakase-b2d/blend/bin/python.
"""
import json, os, struct, sys
from pathlib import Path
if os.environ.get("MALLOC_TOP_PAD_") is None:
    # Large arrays come and go all the time. When the memory stays with the program, this is much faster.
    os.environ.update(MALLOC_TOP_PAD_="268435456", MALLOC_MMAP_THRESHOLD_="4294967296", MALLOC_TRIM_THRESHOLD_="8589934592"); os.execv(sys.executable, [sys.executable, *sys.argv])
import numpy as np
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from skimage import measure

DATA = Path(os.environ.get("KIT_DATA") or Path(__file__).resolve().parent.parent / "data")
PI = np.pi
V = lambda *a: np.array(a, float)

# Two paints that the game replaces: the colours `main` and `other` of the map.
MAIN, OTHER = 0xFF00FF, 0x00FFFF
# Numbers and colours.
def rgb(c): return V(c >> 16, c >> 8 & 255, c & 255) / 255 if isinstance(c, (int, np.integer)) else np.asarray(c, float)
def mix(a, b, k):
    k = np.clip(np.asarray(k, float), 0, 1)[..., None]; return rgb(a) * (1 - k) + rgb(b) * k
def step(a, b, x):
    u = np.clip((x - a) / (b - a), 0, 1); return u * u * (3 - 2 * u)
def unit(v): v = np.asarray(v, float); return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)

def _hash(i, seed):
    i = i.astype(np.int64); n = (i[..., 0] * 73856093) ^ (i[..., 1] * 19349663) ^ (i[..., 2] * 83492791) ^ (seed * 2654435)
    n = (n ^ (n >> 13)) * 1274126177; return ((n ^ (n >> 16)) & 0xffff) / 32767.5 - 1
def noise(p, size, seed=0, parts=1):
    """Soft noise from -1 to 1 at places p (..., 3). `size` is the length of its waves in metres, or three lengths. More parts give small waves too."""
    out, k = 0.0, 1.0
    for q in range(parts):
        x = p / np.asarray(size, float) * 2 ** q + 31.7 * q; i = np.floor(x); f = x - i; f = f * f * (3 - 2 * f); s = 0
        for a in (0, 1):
            for b in (0, 1):
                for c in (0, 1): s = s + (f[..., 0] if a else 1 - f[..., 0]) * (f[..., 1] if b else 1 - f[..., 1]) * (f[..., 2] if c else 1 - f[..., 2]) * _hash(i + V(a, b, c), seed + q)
        out = out + s * k; k *= 0.5
    return out
def ridges(p, size, seed=0, parts=4):
    """Sharp ridges from 0 to 1, as on bark, rock and torn ice."""
    out, k, total = 0.0, 1.0, 0.0
    for q in range(parts): out = out + (1 - np.abs(noise(p, np.asarray(size, float) / 2 ** q, seed + 7 * q))) ** 2 * k; total += k; k *= 0.5
    return out / total

# Shapes: each gives the way from the places p to its surface. Below 0 is inside.
def ball(p, c, r):
    q = (p - V(*c)) / (V(*r) if np.ndim(r) else r); s = np.min(r) if np.ndim(r) else r; return (np.linalg.norm(q, axis=-1) - 1) * s
def box(p, c, half, r=0.0, turn=0.0):
    """A box with round edges. `turn` turns it around the y axis."""
    q = p - V(*c)
    if turn: s, k = np.sin(turn), np.cos(turn); q = np.stack([q[..., 0] * k - q[..., 2] * s, q[..., 1], q[..., 0] * s + q[..., 2] * k], -1)
    q = np.abs(q) - (V(*half) - r); return np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - r
def limb(p, a, b, ra, rb):
    """A round limb from a to b, with its thickness at both ends."""
    a, b = V(*a), V(*b); d = b - a; q = p - a; t = np.clip(q @ d / max(d @ d, 1e-9), 0, 1); return np.linalg.norm(q - t[..., None] * d, axis=-1) - (ra + (rb - ra) * t)
def path(p, points, radii, k=0.0):
    """Limbs through many points."""
    d = [limb(p, points[i], points[i + 1], radii[i], radii[i + 1]) for i in range(len(points) - 1)]; return smin(k, *d) if k else np.min(d, 0)
def ring(p, c, axis, r, thick):
    q = p - V(*c); a = unit(axis); h = q @ a; w = np.sqrt(np.maximum((q * q).sum(-1) - h * h, 0)); return np.hypot(w - r, h) - thick
def cylinder(p, a, b, r, round_=0.0):
    a, b = V(*a), V(*b); d = b - a; n = np.linalg.norm(d); d = d / n; q = p - (a + b) / 2; h = q @ d; w = np.sqrt(np.maximum((q * q).sum(-1) - h * h, 0))
    x, y = w - r + round_, np.abs(h) - n / 2 + round_; return np.minimum(np.maximum(x, y), 0) + np.hypot(np.maximum(x, 0), np.maximum(y, 0)) - round_
def cone(p, c, r, high):
    """A cone that stands at c."""
    q = p - V(*c); w = np.hypot(q[..., 0], q[..., 2]); k = np.hypot(r, high); return np.maximum((w * high + q[..., 1] * r - r * high) / k, -q[..., 1])
def smin(k, *d):
    """Join shapes softly. A larger k melts them more."""
    m = np.min(d, 0); return m if k <= 0 else m - k * np.log(sum(np.exp(-(x - m) / k) for x in d))
def smax(k, *d): return -smin(k, *[-x for x in d])
def turned(p, angle, axis=1):
    """Look at a shape from another side: call shape(turned(p, a))."""
    s, c = np.sin(angle), np.cos(angle); x, y, z = p[..., 0], p[..., 1], p[..., 2]
    return np.stack([(x * c - z * s, y, x * s + z * c), (x, y * c + z * s, z * c - y * s), (x * c + y * s, y * c - x * s, z)][{1: 0, 0: 1, 2: 2}[axis]], -1)

class Mesh:
    def __init__(m, p, f, n, fn=None): m.p, m.f, m.n, m.fn = np.asarray(p, float), np.asarray(f, int), np.asarray(n, float), fn; m.c = np.ones((len(m.p), 3)); m.s = np.zeros(len(m.p)); m.v = np.ones(len(m.p)); m.glow = np.zeros(len(m.p)); m.uv = np.zeros((len(m.p), 2))
    def paint(m, col):
        """Give colours: one colour, or a function of the places and the normals."""
        m.c = np.broadcast_to(rgb(col(m.p, m.n) if callable(col) else col), m.p.shape).copy(); return m
    def cut(m, inside):
        """Take the triangles away whose middle lies inside: a function of places that is below 0 there."""
        m.f = m.f[inside(m.p[m.f].mean(1)) >= 0]; return m
    def inner(m):
        """Turn it inside out, for the walls of a tunnel."""
        m.f = m.f[:, ::-1]; m.n = -m.n; return m
    def shine(m, k):
        """These corners shine by themselves: baked light and snow leave them alone."""
        m.glow = np.broadcast_to(np.clip(k(m.p, m.n) if callable(k) else k, 0, 1), len(m.p)).astype(float); return m
    def snow(m, most=0.6, wind=(0, 0, 0), rough=0.18, size=0.5):
        """Lay snow on all that looks up. A smaller `most` gives more snow."""
        k = m.n[:, 1] + m.n @ V(*wind) + rough * noise(m.p, size, 5, 2); m.s = np.maximum(m.s, step(most - 0.1, most + 0.1, k) * (1 - m.glow)); return m
    def move(m, by=(0, 0, 0), size=1.0, turn=0.0, tip=0.0):
        """Another place, size and turn around y, and `tip` around x before it."""
        a, b, c, s = np.cos(tip), np.sin(tip), np.cos(turn), np.sin(turn); r = np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]]) @ np.array([[1, 0, 0], [0, a, -b], [0, b, a]])
        o = m.copy(); o.p = (o.p * size) @ r.T + V(*by); o.n = o.n @ r.T; return o
    def copy(m): o = Mesh(m.p.copy(), m.f.copy(), m.n.copy()); o.c, o.s, o.v, o.glow, o.uv = m.c.copy(), m.s.copy(), m.v.copy(), m.glow.copy(), m.uv.copy(); return o
    def add(m, *others):
        for o in others: k = len(m.p); m.p, m.n, m.c, m.uv = (np.vstack([a, b]) for a, b in ((m.p, o.p), (m.n, o.n), (m.c, o.c), (m.uv, o.uv))); m.f = np.vstack([m.f, o.f + k]); m.s, m.v, m.glow = (np.concatenate([a, b]) for a, b in ((m.s, o.s), (m.v, o.v), (m.glow, o.glow)))
        return m
    def light(m, far=None, dark=0.35, rays=64, floor=True):
        """Bake how open each corner is to the sky: folds and undersides get dark. Call it when all parts are together."""
        far = far or float(np.ptp(m.p, axis=0).max()) * 0.35; tree = BVHTree.FromPolygons([Vector(q) for q in m.p], [tuple(int(k) for k in t) for t in m.f]); i = np.arange(rays) + .5; z = 1 - 2 * i / rays; h = PI * (1 + 5 ** .5) * i
        dirs = np.stack([np.sqrt(1 - z * z) * np.cos(h), z, np.sqrt(1 - z * z) * np.sin(h)], -1); out = np.ones(len(m.p))
        for k, (q, n) in enumerate(zip(m.p, m.n)):
            o = Vector(q + n * far * .012); total = free = 0.0
            for d in dirs:
                c = d @ n
                if c < .08: continue
                c *= 0.55 + 0.45 * d[1]; total += c; hit = tree.ray_cast(o, Vector(d), far); free += c * (hit[3] / far if hit[0] is not None else 1) * (0.55 if floor and d[1] < 0 else 1)
            out[k] = free / max(total, 1e-6)
        m.v = m.v * np.maximum(dark + (1 - dark) * step(0.05, 0.9, out), m.glow); return m
    def flat(m):
        """Hard edges: each triangle gets its own corners."""
        o = Mesh(m.p[m.f].reshape(-1, 3), np.arange(len(m.f) * 3).reshape(-1, 3), np.repeat(unit(np.cross(m.p[m.f[:, 1]] - m.p[m.f[:, 0]], m.p[m.f[:, 2]] - m.p[m.f[:, 0]])), 3, 0)); q = m.f.reshape(-1); o.c, o.s, o.v, o.glow, o.uv = m.c[q], m.s[q], m.v[q], m.glow[q], m.uv[q]; return o
    def fewer(m, faces):
        """A copy with fewer triangles, for far away."""
        p, f = decimate(m.p, m.f, faces); from scipy.spatial import cKDTree; j = cKDTree(m.p).query(p)[1]; o = Mesh(p, f, m.n[j]); o.c, o.s, o.v, o.glow, o.uv = m.c[j], m.s[j], m.v[j], m.glow[j], m.uv[j]; return o
    def skin(m, size=8.0):
        """Give a solid shape texture coordinates for a skin that repeats every `size` metres: each triangle takes the side of the world that it looks at most."""
        o = m.flat(); o.n = m.n[m.f.reshape(-1)]; t = np.abs(np.cross(o.p[o.f[:, 1]] - o.p[o.f[:, 0]], o.p[o.f[:, 2]] - o.p[o.f[:, 0]])).argmax(1).repeat(3); a, b = np.where(t == 0, 2, 0), np.where(t == 1, 2, 1); i = np.arange(len(o.p)); o.uv = np.stack([o.p[i, a], -o.p[i, b]], -1) / size
        key, first, back = np.unique(np.round(np.hstack([o.p, o.n, o.uv]), 4), axis=0, return_index=True, return_inverse=True); f = back.reshape(-1)[o.f]
        for k in ("p", "n", "c", "s", "v", "glow", "uv"): setattr(o, k, getattr(o, k)[first])
        o.f = f; return o
    def save(m, name, snow=None, shade=None):
        """Write data/NAME.glb. With a skin (`Model.image`) the texture coordinates go into the file, so give the colours of the snow and of its shade here."""
        if snow is not None: k = m.s[:, None]; m = m.copy(); m.c = m.c * m.v[:, None] * (1 - k) + mix(shade, snow, m.v) * k
        else: m = m.copy(); m.uv = np.stack([m.s, m.v], -1)
        assert np.isfinite(m.p).all() and len(m.p) < 65536, (name, len(m.p)); c = np.clip(m.c, 0, 1); lin = np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
        parts = [(m.p.astype("<f4"), 5126, "VEC3"), (np.round(np.pad(unit(m.n), ((0, 0), (0, 1))) * 127).astype("i1"), 5120, "VEC3"), (m.uv.astype("<f4"), 5126, "VEC2"), (np.round(np.hstack([lin, np.ones((len(c), 1))]) * 65535).astype("<u2"), 5123, "VEC4"), (m.f.astype("<u2").reshape(-1), 5123, "SCALAR")]
        views, acc, blob = [], [], b""
        for a, kind, shape in parts:
            b = a.tobytes(); views.append(dict(buffer=0, byteOffset=len(blob), byteLength=len(b), **(dict(byteStride=4) if kind == 5120 else {}))); acc.append(dict(bufferView=len(views) - 1, componentType=kind, count=len(a), type=shape, **(dict(normalized=True) if kind == 5120 or shape == "VEC4" else {}))); blob += b + b"\0" * (-len(b) % 4)
        acc[0].update(min=[float(x) for x in m.p.min(0)], max=[float(x) for x in m.p.max(0)])
        head = json.dumps(dict(asset=dict(version="2.0"), scene=0, scenes=[dict(nodes=[0])], nodes=[dict(mesh=0, name=name)], meshes=[dict(primitives=[dict(attributes=dict(POSITION=0, NORMAL=1, TEXCOORD_0=2, COLOR_0=3), indices=4)])], accessors=acc, bufferViews=views, buffers=[dict(byteLength=len(blob))]), separators=(",", ":")).encode(); head += b" " * (-len(head) % 4)
        DATA.mkdir(exist_ok=True); (DATA / f"{name}.glb").write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(head) + len(blob)) + struct.pack("<I4s", len(head), b"JSON") + head + struct.pack("<I4s", len(blob), b"BIN\0") + blob)
        lo, hi = m.p.min(0), m.p.max(0); print(f"{name:18} {len(m.f):6} triangles {len(m.p):6} corners  {hi[0] - lo[0]:.1f} x {hi[1] - lo[1]:.1f} x {hi[2] - lo[2]:.1f} m"); return m

def decimate(p, f, faces):
    me = bpy.data.meshes.new("m"); me.from_pydata([tuple(q) for q in p], [], [tuple(int(k) for k in t) for t in f]); me.update(); ob = bpy.data.objects.new("m", me); bpy.context.scene.collection.objects.link(ob)
    d = ob.modifiers.new("few", "DECIMATE"); d.ratio = min(1.0, faces / max(1, len(f))); d.use_collapse_triangulate = True; ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()); me2 = ev.to_mesh()
    q = np.array([v.co[:] for v in me2.vertices]); me2.calc_loop_triangles(); t = np.array([x.vertices[:] for x in me2.loop_triangles]); ev.to_mesh_clear(); bpy.data.objects.remove(ob); bpy.data.meshes.remove(me); return q, t
def solid(fn, low, high, cell, faces):
    """Make a mesh of a shape between two corners. `cell` is the smallest detail, and `faces` is how many triangles stay."""
    low, high = V(*low), V(*high); n = np.ceil((high - low) / cell).astype(int) + 1; assert n.prod() < 3e7, ("too many cells", n); ax = [low[i] + np.arange(n[i]) * cell for i in range(3)]; vol = np.empty(n, np.float32)
    for i in range(0, n[0], 8): vol[i:i + 8] = fn(np.stack(np.meshgrid(ax[0][i:i + 8], ax[1], ax[2], indexing="ij"), -1))
    # A shape that goes out of the box gets closed there.
    for a in range(3): s = [slice(None)] * 3; s[a] = 0; vol[tuple(s)] = np.maximum(vol[tuple(s)], cell * .5); s[a] = -1; vol[tuple(s)] = np.maximum(vol[tuple(s)], cell * .5)
    assert vol.min() < 0, "the shape is empty in this box"; p, f, _, _ = measure.marching_cubes(vol, 0, spacing=(cell,) * 3); p, f = decimate(p + low, f, faces); e = cell * .7
    g = np.stack([fn(p + V(*(e * (k == i) for k in range(3)))) - fn(p - V(*(e * (k == i) for k in range(3)))) for i in range(3)], -1); g = unit(g)
    a, b, c = p[f[:, 0]], p[f[:, 1]], p[f[:, 2]]; back = (np.cross(b - a, c - a) * (g[f].sum(1))).sum(1) < 0; f[back] = f[back][:, ::-1]; return Mesh(p, f, g, fn)
def sheet(points, across):
    """A net from rows of points, with normals. It has one side only: use both_sides in the game."""
    q = np.asarray(points, float).reshape(-1, across, 3); r = len(q); i = np.arange((r - 1) * across).reshape(r - 1, across)[:, :-1].reshape(-1); f = np.vstack([np.stack([i, i + across, i + across + 1], -1), np.stack([i, i + across + 1, i + 1], -1)])
    p = q.reshape(-1, 3); n = np.zeros_like(p); t = np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]]); [np.add.at(n, f[:, k], t) for k in range(3)]; return Mesh(p, f, unit(n))

def tube(points, radii, around=12, seg=None, tile=8.0, bump=None, close=True):
    """A limb through points: a trunk, a root, a bone, a tentacle, an arch. `radii` is one number for each point, or (wide, high).
    `seg` makes so many rings with a soft curve through the points. bump(p, a, t) gives metres outwards for the places, their angle and the way from 0 to 1.
    It has texture coordinates: v goes along the limb, and both repeat every `tile` metres."""
    from scipy.interpolate import PchipInterpolator, CubicSpline
    q, r = np.asarray(points, float), np.asarray(radii, float); r = np.stack([r, r], -1) if r.ndim == 1 else r; t = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]); far = t[-1]; n = seg or len(q) * 3; s = np.linspace(0, far, n + 1)
    c = CubicSpline(t, q)(s) if len(q) > 2 else np.stack([np.interp(s, t, q[:, k]) for k in range(3)], -1); w = PchipInterpolator(t, r)(s); d = unit(np.gradient(c, axis=0)); up = unit(np.cross(d[0], (0, 0, 1) if abs(d[0][2]) < .9 else (1, 0, 0))); rows, uv = [], []; turns = max(1, round(2 * PI * r.mean() / tile))
    for i in range(n + 1):
        up = unit(up - d[i] * (up @ d[i])); side = np.cross(d[i], up); a = np.linspace(0, 2 * PI, around + 1); p = c[i] + side * np.cos(a)[:, None] * w[i, 0] + up * np.sin(a)[:, None] * w[i, 1]
        if bump is not None: b = np.asarray(bump(p, a, np.full(around + 1, s[i] / far)), float) * np.ones(around + 1); b[-1] = b[0]; p = p + unit(p - c[i]) * b[:, None]
        rows.append(p); uv.append(np.stack([a / (2 * PI) * turns, np.full(around + 1, s[i] / tile)], -1))
    m = sheet(rows, around + 1); m.uv = np.array(uv).reshape(-1, 2); ring_ = np.arange(n + 1) * (around + 1)
    for i in ring_: e = unit(m.n[i] + m.n[i + around]); m.n[i] = m.n[i + around] = e
    if ((m.p - np.repeat(c, around + 1, 0)) * m.n).sum(-1).mean() < 0: m.f = m.f[:, ::-1]; m.n = -m.n
    if close:
        for e in (0, n):
            k, first = len(m.p), e * (around + 1); m.p = np.vstack([m.p, c[e]]); m.n = np.vstack([m.n, -d[e] if e == 0 else d[e]]); m.uv = np.vstack([m.uv, m.uv[first]]); m.c = np.vstack([m.c, m.c[-1]]); m.s, m.v, m.glow = np.append(m.s, 0), np.append(m.v, 1), np.append(m.glow, 0); f = np.stack([np.full(around, k), np.arange(around) + first, np.arange(around) + first + 1], -1)
            g = np.cross(m.p[f[0, 1]] - m.p[k], m.p[f[0, 2]] - m.p[k]) @ m.n[k]; m.f = np.vstack([m.f, f if g > 0 else f[:, ::-1]])
    return m

def look(name, meshes, size=720, turn=0.7, up=0.35):
    """Draw meshes side by side into a picture, to check them without the game. Snow is white, and the sun comes from the left."""
    from PIL import Image
    pics = []
    for m in meshes:
        s, c = np.sin(turn), np.cos(turn); su, cu = np.sin(up), np.cos(up); mid = (m.p.min(0) + m.p.max(0)) / 2; q = m.p - mid; x = q[:, 0] * c - q[:, 2] * s; z = q[:, 0] * s + q[:, 2] * c; y = q[:, 1] * cu - z * su; z = z * cu + q[:, 1] * su
        k = size * 0.9 / max(np.ptp(x), np.ptp(y)); X, Y = size / 2 + (x - (x.min() + x.max()) / 2) * k, size / 2 - (y - (y.min() + y.max()) / 2) * k; col = (mix(0, 0xF4F8FF, np.ones(len(m.p))) * m.s[:, None] + m.c * (1 - m.s[:, None])) * m.v[:, None]
        lit = np.clip(m.n @ unit((-.5, .7, .5)), 0, 1)[:, None] * 0.75 + 0.42; col = col * np.where(m.glow[:, None] > .5, 1, lit); img = np.full((size, size, 3), (.46, .56, .68)); deep = np.full((size, size), -1e9)
        for t in m.f:
            a, b, d = t; x0, x1, y0, y1 = int(max(0, min(X[a], X[b], X[d]))), int(min(size - 1, max(X[a], X[b], X[d]) + 1)), int(max(0, min(Y[a], Y[b], Y[d]))), int(min(size - 1, max(Y[a], Y[b], Y[d]) + 1)); area = (X[b] - X[a]) * (Y[d] - Y[a]) - (X[d] - X[a]) * (Y[b] - Y[a])
            if x1 < x0 or y1 < y0 or abs(area) < 1e-9: continue
            gx, gy = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1)); u = ((X[b] - gx) * (Y[d] - gy) - (X[d] - gx) * (Y[b] - gy)) / area; v = ((X[d] - gx) * (Y[a] - gy) - (X[a] - gx) * (Y[d] - gy)) / area; w = 1 - u - v
            zz = u * z[a] + v * z[b] + w * z[d]; ok = (u >= 0) & (v >= 0) & (w >= 0) & (zz > deep[y0:y1 + 1, x0:x1 + 1]); deep[y0:y1 + 1, x0:x1 + 1][ok] = zz[ok]; img[y0:y1 + 1, x0:x1 + 1][ok] = (u[..., None] * col[a] + v[..., None] * col[b] + w[..., None] * col[d])[ok]
        pics.append(np.clip(img, 0, 1))
    Image.fromarray((np.hstack(pics) * 255).astype(np.uint8)).save(name)
