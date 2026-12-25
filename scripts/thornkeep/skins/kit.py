"""Tools to model a skin in Blender: soft shapes, tubes, colours, light in the folds, bones, and the file for the game."""
import json, struct
import numpy as np
import bpy, bmesh
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from skimage import measure

V = lambda *a: np.array(a, float)

def rgb(c): return V(c >> 16, c >> 8 & 255, c & 255)
def mix(a, b, u): return a + (b - a) * np.clip(u, 0, 1)[..., None]
def step(a, b, x):
    u = np.clip((x - a) / (b - a), 0, 1)
    return u * u * (3 - 2 * u)

# Numbers by chance for a place. noise is soft, and cells gives the way to the border between two scales.
def _hash(i):
    i = i.astype(np.int64)
    n = (i[..., 0] * 73856093) ^ (i[..., 1] * 19349663) ^ (i[..., 2] * 83492791)
    n = (n ^ (n >> 13)) * 1274126177
    return ((n ^ (n >> 16)) & 0xffff) / 65535.0
def noise(p, s=1.0):
    p = p / s
    i = np.floor(p); f = p - i; f = f * f * (3 - 2 * f)
    out = 0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1):
                w = (f[..., 0] if a else 1 - f[..., 0]) * (f[..., 1] if b else 1 - f[..., 1]) * (f[..., 2] if c else 1 - f[..., 2])
                out = out + w * _hash(i + V(a, b, c))
    return out
def cells(p, s=1.0):
    p = p / s
    i = np.floor(p); d1 = np.full(p.shape[:-1], 9.0); d2 = d1.copy()
    for a in (-1, 0, 1):
        for b in (-1, 0, 1):
            for c in (-1, 0, 1):
                j = i + V(a, b, c)
                q = j + np.stack([_hash(j + V(k * 17, k * 5, k * 31)) for k in (1, 2, 3)], -1)
                d = np.linalg.norm(p - q, axis=-1)
                d2 = np.where(d < d1, d1, np.minimum(d2, d)); d1 = np.minimum(d1, d)
    return d2 - d1

# Soft shapes: each one gives the way from a place to its surface.
def ball(p, c, r):
    q = (p - V(*c)) / V(*r)
    k = np.linalg.norm(q, axis=-1)
    g = np.linalg.norm(q / V(*r), axis=-1)
    return k * (k - 1) / np.maximum(g, 1e-6)
def cone(p, a, b, r1, r2, flat=1.0):
    a, b = V(*a), V(*b)
    q = p - a; d = b - a
    t = np.clip((q @ d) / max(1e-9, d @ d), 0, 1)
    e = q - t[..., None] * d
    if flat != 1.0: e = e * V(1, 1, 1 / flat)
    return np.linalg.norm(e, axis=-1) - (r1 + (r2 - r1) * t)
def path(p, pts, rs):
    return np.min([cone(p, pts[i], pts[i + 1], rs[i], rs[i + 1]) for i in range(len(pts) - 1)], axis=0)
def join(ds, k):
    ds = np.array(ds)
    if k <= 0: return ds.min(0)
    m = ds.min(0)
    return m - k * np.log(np.exp(-(ds - m) / k).sum(0))

class Mesh:
    """Corners with normals, colours, light, parts and two bones."""
    def __init__(s, p, f, n=None, c=None, part=0, w=None, ao=None):
        s.p = np.asarray(p, float); s.f = np.asarray(f, int)
        s.n = n if n is not None else normals(s.p, s.f)
        s.c = np.broadcast_to(c, s.p.shape).astype(float).copy() if c is not None else np.zeros_like(s.p)
        s.part = np.full(len(s.p), part)
        s.w = w; s.ao = ao if ao is not None else np.ones(len(s.p))
    def add(s, *others):
        for o in others:
            k = len(s.p)
            s.p = np.vstack([s.p, o.p]); s.f = np.vstack([s.f, o.f + k]); s.n = np.vstack([s.n, o.n]); s.c = np.vstack([s.c, o.c])
            s.part = np.concatenate([s.part, o.part]); s.ao = np.concatenate([s.ao, o.ao])
            s.w = tuple(np.concatenate([a, b]) for a, b in zip(s.w, o.w))
        return s

def normals(p, f):
    a, b, c = p[f[:, 0]], p[f[:, 1]], p[f[:, 2]]
    n = np.cross(b - a, c - a); out = np.zeros_like(p)
    for k in range(3): np.add.at(out, f[:, k], n)
    return out / np.maximum(1e-9, np.linalg.norm(out, axis=1))[:, None]

def to_blender(name, p, f):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(q) for q in p], [], [tuple(int(k) for k in t) for t in f]); me.update()
    ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob)
    return ob

def solid(fn, low, high, cell, faces, name='solid'):
    """Turn a soft shape into a mesh, and let Blender reduce it to a number of faces. The normals come from the shape itself."""
    low, high = V(*low), V(*high)
    n = np.ceil((high - low) / cell).astype(int) + 1
    ax = [low[i] + np.arange(n[i]) * cell for i in range(3)]
    vol = np.empty(n, np.float32)
    for i, x in enumerate(ax[0]):
        g = np.stack(np.meshgrid([x], ax[1], ax[2], indexing='ij'), -1)[0]
        vol[i] = fn(g)
    p, f, _, _ = measure.marching_cubes(vol, 0, spacing=(cell,) * 3)
    p = p + low; f = f[:, ::-1]
    ob = to_blender(name, p, f)
    bpy.context.view_layer.objects.active = ob
    m = ob.modifiers.new('few', 'DECIMATE'); m.ratio = min(1, faces / len(f)); m.use_collapse_triangulate = True
    dg = bpy.context.evaluated_depsgraph_get(); me = ob.evaluated_get(dg).to_mesh()
    p = np.array([v.co[:] for v in me.vertices]); me.calc_loop_triangles(); f = np.array([t.vertices[:] for t in me.loop_triangles])
    bpy.data.objects.remove(ob)
    e = cell * .6
    g = np.stack([fn(p + V(*(e * (k == i) for k in range(3)))) - fn(p - V(*(e * (k == i) for k in range(3)))) for i in range(3)], -1)
    g /= np.maximum(1e-9, np.linalg.norm(g, axis=1))[:, None]
    # The corners of a face run against the clock, as seen from outside.
    a, b, c = p[f[:, 0]], p[f[:, 1]], p[f[:, 2]]
    turn = (np.cross(b - a, c - a) * (g[f[:, 0]] + g[f[:, 1]] + g[f[:, 2]])).sum(1) < 0
    f[turn] = f[turn][:, ::-1]
    return p, f, g

def tube(length, rings, around, radius, bump=None, x=None):
    """A tube along x. The angle 0 is the back (+z) and pi is the belly. radius(u) and bump(u,a) give its thickness."""
    u = np.linspace(0, 1, rings) if x is None else np.asarray(x) / length
    a = np.arange(around) / around * 2 * np.pi
    U, A = np.meshgrid(u, a, indexing='ij')
    R = radius(U) + (bump(U, A) if bump else 0)
    p = np.stack([U * length, R * np.sin(A), R * np.cos(A)], -1).reshape(-1, 3)
    f = []
    for i in range(len(u) - 1):
        for j in range(around):
            k = (j + 1) % around
            q = [i * around + j, (i + 1) * around + j, (i + 1) * around + k, i * around + k]
            f += [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]
    p = np.vstack([p, [0, 0, 0], [length, 0, 0]])
    n, e = len(p) - 2, len(p) - 1
    for j in range(around):
        k = (j + 1) % around
        f += [[n, j, k], [e, (len(u) - 1) * around + k, (len(u) - 1) * around + j]]
    f = np.array(f); g = normals(p, f)
    out = (g * np.stack([0 * p[:, 0], p[:, 1], p[:, 2]], -1)).sum(1).mean()
    if out < 0: f = f[:, ::-1]; g = -g
    return p, f, g, np.append(U.reshape(-1), [0, 1]), np.append(A.reshape(-1), [0, 0])

def spike(a, b, r, side=None, thin=1.0, n=5, bend=None):
    """A cone from a to b. thin makes it a blade along the direction side."""
    a, b = V(*a), V(*b); d = b - a; d /= np.linalg.norm(d)
    s = V(*(side if side is not None else (0, 1, 0))); s = s - (s @ d) * d; s /= np.linalg.norm(s); t = np.cross(d, s)
    p = []; lev = [(0, 1), (.55, .62)] if bend is not None else [(0, 1)]
    for h, w in lev:
        m = a + (b - a) * h + (V(*bend) * h * (1 - h) * 4 if bend is not None else 0)
        p += [m + r * w * (np.cos(q) * s * thin + np.sin(q) * t) for q in np.arange(n) / n * 2 * np.pi]
    p.append(b); f = []
    for l in range(len(lev) - 1):
        for j in range(n):
            k = (j + 1) % n; f += [[l * n + j, l * n + k, (l + 1) * n + k], [l * n + j, (l + 1) * n + k, (l + 1) * n + j]]
    o = (len(lev) - 1) * n
    f += [[o + j, o + (j + 1) % n, len(p) - 1] for j in range(n)]
    p, f = np.array(p), np.array(f)
    c = p.mean(0); q = p[f]; g = np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0])
    if (g * (q.mean(1) - c)).sum() < 0: f = f[:, ::-1]
    return p, f

def rigid(n, b): return np.full(n, b), np.full(n, b), np.zeros(n)
def chain(x, joints):
    """Weights along a chain: a corner between two joints follows both of them."""
    j = np.clip(np.searchsorted(joints, x, side='right') - 1, 0, len(joints) - 2)
    a, b = np.asarray(joints)[j], np.asarray(joints)[j + 1]
    return j, j + 1, np.clip((x - a) / (b - a), 0, 1)
def nearest(ds, soft):
    """Weights from the ways to the shapes of each bone."""
    ds = np.array(ds).T
    o = np.argsort(ds, 1); r = np.arange(len(ds)); a, b = o[:, 0], o[:, 1]
    return a, b, 1 / (1 + np.exp(np.clip((ds[r, b] - ds[r, a]) / soft, 0, 30)))

def light(m, far, more=None, rays=64):
    """How open each corner is to the light. Folds and joints get dark."""
    p = [Vector(q) for q in m.p]; f = [tuple(int(k) for k in t) for t in m.f]
    if more: k = len(p); p += [Vector(q) for q in more[0]]; f += [tuple(int(j) + k for j in t) for t in more[1]]
    tree = BVHTree.FromPolygons(p, f)
    i = np.arange(rays) + .5; z = 1 - 2 * i / rays; h = np.pi * (1 + 5 ** .5) * i
    dirs = np.stack([np.sqrt(1 - z * z) * np.cos(h), np.sqrt(1 - z * z) * np.sin(h), z], -1)
    out = np.empty(len(m.p))
    for k, (q, n) in enumerate(zip(m.p, m.n)):
        o = Vector(q + n * far * .03); total = free = 0
        for d in dirs:
            c = d @ n
            if c > .1:
                total += c; hit = tree.ray_cast(o, Vector(d), far)
                free += c * (min(1, hit[3] / far) ** 1.0 if hit[0] else 1)
        out[k] = free / total
    m.ao = m.ao * out
    return m

def save(path, skins):
    """skins is a list of (name, mesh, back): back holds the inverse of the bind matrix of each bone, as 3 rows of 4."""
    out = [b'NSK1', struct.pack('<I', len(skins))]
    for name, m, back in skins:
        a, b, w = (np.asarray(x) for x in m.w); w8 = np.round(np.clip(w, 0, 1) * 255).astype(int)
        # Corners that look the same become one.
        c = np.clip(np.round(m.c), 0, 255).astype(int); n = np.clip(np.round((m.n + 1) * 127.5), 0, 255).astype(int)
        ao = np.clip(np.round(m.ao * 255), 0, 255).astype(int)
        assert len(m.p) < 65536 and a.max() < len(back) and b.max() < len(back), name
        out.append(struct.pack('<24sIII', name.encode(), len(m.p), len(m.f), len(back)))
        for k, q in enumerate(back):
            s = ((a == k) & (w8 < 255)) | ((b == k) & (w8 > 0))
            if s.any():
                l = m.p[s] @ q[:, :3].T + q[:, 3]; lo, hi = l.min(0), l.max(0)
            else: lo = hi = np.zeros(3)
            out.append(struct.pack('<18f', *q.reshape(-1), *((lo + hi) / 2), *((hi - lo) / 2)))
        for i in range(len(m.p)):
            out.append(struct.pack('<3f12B', *m.p[i], *n[i], int(m.part[i]), *c[i], ao[i], int(a[i]), int(b[i]), w8[i], 0))
        s = m.f.astype('<u2').tobytes(); out.append(s)
        size = sum(len(x) for x in out); out.append(b'\0' * (-size % 4))
        print('%-14s %5d corners %5d faces %3d bones' % (name, len(m.p), len(m.f), len(back)))
    open(path, 'wb').write(b''.join(out))

def show(name, m, at=(0, 0, 0)):
    """Put a finished skin into the Blender scene with its colours, for a look at it."""
    ob = to_blender(name, m.p, m.f); ob.location = at
    c = ob.data.color_attributes.new('skin', 'BYTE_COLOR', 'POINT')
    k = (m.c / 255) * (.35 + .65 * m.ao[:, None])
    c.data.foreach_set('color_srgb', np.hstack([k, np.ones((len(k), 1))]).reshape(-1))
    for q in ob.data.polygons: q.use_smooth = True
    return ob

def straight(x):
    """The inverse of a bind matrix for a bone without a turn at the place x."""
    return np.hstack([np.eye(3), -np.asarray(x, float).reshape(3, 1)])
def inverse(m):
    """m holds the three axes and the place of a bone, as rig.lua gives them at rest."""
    r = np.array(m[:9]).reshape(3, 3); r = r / np.linalg.norm(r, axis=1)[:, None]
    return np.hstack([r, -(r @ np.array(m[9:12])).reshape(3, 1)])
