"""Meshes for Under the Bed: toy shapes with round edges, soft shapes, and the files that the game reads.

    from kit import *
    m = rbox(4, 2, 1, .2, 0xE0503C)                       # a box that stands on y = 0, with round edges
    m.add(ball(1, 0xFFFFFF).move((0, 3, 0)))
    pack("models", {"brick": m})                          # data/models.png

y is up, +z is the front, and one unit is half a toy car. Colours are the ones of the screen, such as 0xE0503C.
Run everything with ~/.cache/romakase-b2d/blend/bin/python. art/light.py bakes the light, and art/map_N.py are the tracks.
"""
import struct
from pathlib import Path

import bpy  # noqa: F401  (mathutils needs it)
import numpy as np

DATA = Path(__file__).resolve().parent.parent / "data"
PI = np.pi


def V(*a):
    return np.array(a, float)


def rgb(c):
    if isinstance(c, (int, np.integer)):
        return V(c >> 16, c >> 8 & 255, c & 255) / 255
    return np.asarray(c, float)


def mix(a, b, k):
    k = np.clip(np.asarray(k, float), 0, 1)
    return rgb(a) * (1 - k[..., None]) + rgb(b) * k[..., None]


def linear(c):
    c = np.clip(c, 0, None)
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def screen(c):
    c = np.clip(c, 0, None)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - 0.055)


def unit(v):
    v = np.asarray(v, float)
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def step(a, b, x):
    u = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1)
    return u * u * (3 - 2 * u)


def _hash(i, seed):
    i = i.astype(np.int64)
    n = (i[..., 0] * 73856093) ^ (i[..., 1] * 19349663) ^ (i[..., 2] * 83492791) ^ (seed * 2654435)
    n = (n ^ (n >> 13)) * 1274126177
    return ((n ^ (n >> 16)) & 0xffff) / 32767.5 - 1


def noise(p, size, seed=0):
    """Soft noise from -1 to 1 at places p (..., 3)."""
    x = np.asarray(p, float) / np.asarray(size, float)
    i = np.floor(x)
    f = x - i
    f = f * f * (3 - 2 * f)
    s = 0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1):
                k = (f[..., 0] if a else 1 - f[..., 0]) * (f[..., 1] if b else 1 - f[..., 1]) * (f[..., 2] if c else 1 - f[..., 2])
                s = s + k * _hash(i + V(a, b, c), seed)
    return s


class Mesh:
    """Corners with a direction, a colour, and how much each one shines by itself."""

    def __init__(m, p, f, n, c=0xFFFFFF, e=0.0):
        m.p, m.f, m.n = np.asarray(p, float).reshape(-1, 3), np.asarray(f, int).reshape(-1, 3), np.asarray(n, float).reshape(-1, 3)
        m.c = np.broadcast_to(rgb(c), m.p.shape).copy()
        m.e = np.broadcast_to(np.asarray(e, float), len(m.p)).copy()

    def copy(m):
        return Mesh(m.p.copy(), m.f.copy(), m.n.copy(), m.c.copy(), m.e.copy())

    def paint(m, c):
        """One colour, or a function of places and directions."""
        m.c = np.broadcast_to(rgb(c(m.p, m.n)) if callable(c) else rgb(c), m.p.shape).copy()
        return m

    def shine(m, k):
        m.e = np.broadcast_to(np.asarray(k(m.p, m.n) if callable(k) else k, float), len(m.p)).copy()
        return m

    def move(m, by=(0, 0, 0), size=1.0, turn=0.0, tip=0.0, roll=0.0):
        """Another size, then a roll around z, a tip around x, a turn around y (degrees), and another place."""
        a, b, c = np.radians(roll), np.radians(tip), np.radians(turn)
        z = np.array([[np.cos(a), -np.sin(a), 0], [np.sin(a), np.cos(a), 0], [0, 0, 1]])
        x = np.array([[1, 0, 0], [0, np.cos(b), -np.sin(b)], [0, np.sin(b), np.cos(b)]])
        y = np.array([[np.cos(c), 0, np.sin(c)], [0, 1, 0], [-np.sin(c), 0, np.cos(c)]])
        r, s = y @ x @ z, np.broadcast_to(np.asarray(size, float), 3)
        o = m.copy()
        o.p = (o.p * s) @ r.T + V(*by)
        o.n = unit(o.n / s) @ r.T
        if np.prod(s) < 0:
            o.f = o.f[:, ::-1]
        return o

    def add(m, *others):
        for o in others:
            m.f = np.vstack([m.f, o.f + len(m.p)])
            m.p, m.n, m.c = np.vstack([m.p, o.p]), np.vstack([m.n, o.n]), np.vstack([m.c, o.c])
            m.e = np.concatenate([m.e, o.e])
        return m

    def flat(m):
        """Hard edges: each triangle gets its own corners."""
        q = m.f.reshape(-1)
        n = unit(np.cross(m.p[m.f[:, 1]] - m.p[m.f[:, 0]], m.p[m.f[:, 2]] - m.p[m.f[:, 0]]))
        return Mesh(m.p[q], np.arange(len(q)), np.repeat(n, 3, 0), m.c[q], m.e[q])

    def cut(m, keep):
        """Keep the triangles whose middle passes."""
        m.f = m.f[keep(m.p[m.f].mean(1))]
        return m.tidy()

    def tidy(m):
        used, back = np.unique(m.f, return_inverse=True)
        m.f = back.reshape(-1, 3)
        m.p, m.n, m.c, m.e = m.p[used], m.n[used], m.c[used], m.e[used]
        return m

    def around(m, by=1):
        """Turn it inside out."""
        m.f, m.n = m.f[:, ::-1], -m.n
        return m

    @property
    def low(m):
        return m.p.min(0)

    @property
    def high(m):
        return m.p.max(0)


def join(*all):
    m = all[0].copy()
    return m.add(*all[1:])


def empty():
    return Mesh(np.zeros((0, 3)), np.zeros((0, 3), int), np.zeros((0, 3)))


# ---------------------------------------------------------------------------------------------------- shapes with edges

def patch(o, u, v, n=1, m=1, c=0xFFFFFF):
    """A flat surface from the corner o along u and v, in n by m parts. Its front is u x v."""
    o, u, v = V(*o), V(*u), V(*v)
    a, b = np.meshgrid(np.linspace(0, 1, n + 1), np.linspace(0, 1, m + 1), indexing="ij")
    p = (o + a[..., None] * u + b[..., None] * v).reshape(-1, 3)
    i = (np.arange(n)[:, None] * (m + 1) + np.arange(m)).reshape(-1)
    f = np.vstack([np.stack([i, i + m + 1, i + m + 2], -1), np.stack([i, i + m + 2, i + 1], -1)])
    return Mesh(p, f, np.broadcast_to(unit(np.cross(u, v)), p.shape), c)


def rbox(w, h, d, r=0.2, c=0xFFFFFF, parts=(1, 1, 1), stand=True):
    """A box with round edges. `parts` cuts its sides along x, y and z, for softer light. With `stand`, it stands on y = 0."""
    half, r = V(w, h, d) / 2, min(r, min(w, h, d) * 0.49)
    out = empty()
    corner = {}
    for axis in range(3):
        for side in (1, -1):
            a, b = (axis + 1) % 3, (axis + 2) % 3
            if side < 0:
                a, b = b, a
            na, nb = parts[a], parts[b]
            u, v, o = np.zeros(3), np.zeros(3), np.zeros(3)
            u[a], v[b] = 2 * (half[a] - r), 2 * (half[b] - r)
            o[axis], o[a], o[b] = side * half[axis], -(half[a] - r), -(half[b] - r)
            first = len(out.p)
            out.add(patch(o, u, v, na, nb, c))
            for i in range(na + 1):
                for j in range(nb + 1):
                    if i in (0, na) or j in (0, nb):
                        q = out.p[first + i * (nb + 1) + j]
                        corner[axis, side, tuple(np.round(q, 5))] = first + i * (nb + 1) + j
    faces = []
    rim = {}
    for (axis, side, q), k in corner.items():
        rim.setdefault((axis, side), []).append((np.array(q), k))
    # Strips between two sides.
    for a1 in range(3):
        a2, a3 = (a1 + 1) % 3, (a1 + 2) % 3
        for s1 in (1, -1):
            for s2 in (1, -1):
                one = sorted([(q[a3], k) for q, k in rim[a1, s1] if abs(q[a2] - s2 * (half[a2] - r)) < 1e-4])
                two = sorted([(q[a3], k) for q, k in rim[a2, s2] if abs(q[a1] - s1 * (half[a1] - r)) < 1e-4])
                for i in range(len(one) - 1):
                    faces += [(one[i][1], two[i][1], two[i + 1][1]), (one[i][1], two[i + 1][1], one[i + 1][1])]
    for sx in (1, -1):
        for sy in (1, -1):
            for sz in (1, -1):
                s = V(sx, sy, sz)
                t = []
                for axis in range(3):
                    q = s * (half - r)
                    q[axis] = s[axis] * half[axis]
                    t.append(corner[axis, int(s[axis]), tuple(np.round(q, 5))])
                faces.append(t)
    f = np.array(faces)
    out_n = np.cross(out.p[f[:, 1]] - out.p[f[:, 0]], out.p[f[:, 2]] - out.p[f[:, 0]])
    back = (out_n * out.p[f].mean(1)).sum(1) < 0
    # The middle of a long box is far from its edges, so look at the directions of the corners.
    back = (out_n * out.n[f].sum(1)).sum(1) < 0
    f[back] = f[back][:, ::-1]
    out.f = np.vstack([out.f, f])
    if stand:
        out.p[:, 1] += h / 2
    return out


def disc(r, n=8, c=0xFFFFFF):
    """A flat round spot that looks up."""
    q = circle(r, n)
    p = np.c_[q[:, 0], np.zeros(n), -q[:, 1]]
    return Mesh(p, [(0, i, i + 1) for i in range(1, n - 1)], np.tile(V(0, 1, 0), (n, 1)), c)


def lathe(profile, around=12, c=0xFFFFFF, sharp=35, arc=360):
    """Turn a line of points (r, y) around the y axis, from the bottom to the top. Edges sharper than `sharp` degrees stay hard."""
    q = np.asarray(profile, float)
    d = unit(np.diff(q, axis=0))
    side = np.stack([d[:, 1], -d[:, 0]], -1)
    rows = []
    for i in range(len(q)):
        a, b = side[max(i - 1, 0)], side[min(i, len(side) - 1)]
        if np.degrees(np.arccos(np.clip(a @ b, -1, 1))) > sharp:
            rows += [(q[i], a, True), (q[i], b, False)]
        else:
            rows += [(q[i], unit(a + b), False)]
    full = arc >= 360
    t = np.radians(np.linspace(0, arc, around + 1))
    n = around if full else around + 1
    s, k = np.sin(t[:n]), np.cos(t[:n])
    p = np.concatenate([np.stack([s * a[0], np.full(n, a[1]), k * a[0]], -1) for a, _, _ in rows])
    nn = np.concatenate([np.stack([s * b[0], np.full(n, b[1]), k * b[0]], -1) for _, b, _ in rows])
    f = []
    for j in range(len(rows) - 1):
        if rows[j][2]:
            continue
        for i in range(around):
            a, b = j * n + i, j * n + (i + 1) % n if full else j * n + i + 1
            if rows[j][0][0] > 1e-6:
                f.append((a, b, b + n))
            if rows[j + 1][0][0] > 1e-6:
                f.append((a, b + n, a + n))
    return Mesh(p, f, nn, c).tidy()


def can(r, h, c=0xFFFFFF, around=12, edge=0.12, top=None, parts=1):
    """A cylinder with round edges on y = 0. `top` is its radius at the top."""
    t = r if top is None else top
    edge = min(edge, h * 0.45, r * 0.45, t * 0.45 if t > 0 else 9)
    ys = np.linspace(edge, h - edge, parts + 1)
    mid = [(r + (t - r) * (y / h), y) for y in ys]
    return lathe([(0, 0), (r - edge, 0), *mid, (t - edge, h), (0, h)], around, c, 50)


def ball(r, c=0xFFFFFF, around=12, rows=None):
    rows = rows or max(4, around // 2)
    a = np.linspace(-PI / 2, PI / 2, rows + 1)
    q = np.stack([np.cos(a), np.sin(a)], -1)
    q[0, 0] = q[-1, 0] = 0
    m = lathe(q, around, c, 180)
    m.n = unit(m.p)
    rr = np.broadcast_to(np.asarray(r, float), 3)
    m.p = m.p * rr
    m.n = unit(m.n / rr)
    return m


def ring(r, thick, c=0xFFFFFF, around=16, tube_=6):
    """A ring that lies flat around y."""
    a = np.linspace(0, 2 * PI, tube_ + 1) - PI / 2
    m = lathe(np.stack([r + np.cos(a) * thick, np.sin(a) * thick], -1), around, c, 180)
    t = np.arctan2(m.p[:, 0], m.p[:, 2])
    mid = np.stack([np.sin(t) * r, 0 * t, np.cos(t) * r], -1)
    m.n = unit(m.p - mid)
    return m


def frames(q, up=(0, 1, 0), closed=False):
    """The way along a line of points, and two sides."""
    d = unit(np.roll(q, -1, 0) - np.roll(q, 1, 0)) if closed else unit(np.gradient(q, axis=0))
    side = []
    u = V(*up)
    if abs(d[0] @ unit(u)) > .98:
        u = V(0, 0, 1) if abs(d[0][2]) < .9 else V(1, 0, 0)
    for w in d:
        u = unit(u - w * (u @ w))
        side.append(u)
    side = np.array(side)
    return d, side, np.cross(d, side)


def tube(points, radii, c=0xFFFFFF, around=8, seg=None, close=True, soft=True, flat=1.0, up=(0, 1, 0)):
    """A limb through points: a leg, a cable, a tail. `flat` makes it lower than wide."""
    from scipy.interpolate import CubicSpline, PchipInterpolator
    q = np.asarray(points, float)
    r = np.broadcast_to(np.asarray(radii, float), len(q))
    t = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))])
    n = seg or max(1, len(q) - 1) * 3
    s = np.linspace(0, t[-1], n + 1)
    w = CubicSpline(t, q)(s) if len(q) > 2 and soft else np.stack([np.interp(s, t, q[:, k]) for k in range(3)], -1)
    rr = PchipInterpolator(t, r)(s) if len(q) > 1 else r
    d, a, b = frames(w, up)
    ang = np.linspace(0, 2 * PI, around, endpoint=False)
    out = np.cos(ang)[None, :, None] * b[:, None] + np.sin(ang)[None, :, None] * a[:, None] * flat
    p = w[:, None] + out * rr[:, None, None]
    nn = unit(np.cos(ang)[None, :, None] * b[:, None] * flat + np.sin(ang)[None, :, None] * a[:, None])
    f = []
    for i in range(n):
        for j in range(around):
            k = (j + 1) % around
            f += [(i * around + j, i * around + k, (i + 1) * around + k), (i * around + j, (i + 1) * around + k, (i + 1) * around + j)]
    m = Mesh(p.reshape(-1, 3), f, nn.reshape(-1, 3), c)
    g = np.cross(m.p[m.f[:, 1]] - m.p[m.f[:, 0]], m.p[m.f[:, 2]] - m.p[m.f[:, 0]])
    if (g * m.n[m.f[:, 0]]).sum() < 0:
        m.f = m.f[:, ::-1]
    if close:
        for e, s_ in ((0, -1), (n, 1)):
            if rr[e] < 1e-3:
                continue
            k = len(m.p)
            cap = Mesh(np.vstack([w[e] + d[e] * s_ * rr[e] * .45, p[e]]), [(0, 1 + j, 1 + (j + 1) % around) for j in range(around)], np.vstack([d[e] * s_, unit(nn[e] + d[e] * s_)]), c)
            g = np.cross(cap.p[cap.f[:, 1]] - cap.p[cap.f[:, 0]], cap.p[cap.f[:, 2]] - cap.p[cap.f[:, 0]])
            if (g @ (d[e] * s_)).sum() < 0:
                cap.f = cap.f[:, ::-1]
            m.add(cap)
    return m


def slab(outline, thick, c=0xFFFFFF, r=0.0, side=None, holes=()):
    """A flat shape cut from a board: `outline` has points (x, y) against the clock, and its front looks to +z. `r` makes the edge round."""
    from mathutils import Vector
    from mathutils.geometry import tessellate_polygon
    q = np.asarray(outline, float)
    if ((q[:, 0] * np.roll(q[:, 1], -1) - np.roll(q[:, 0], -1) * q[:, 1]).sum()) < 0:
        q = q[::-1]
    d1, d2 = unit(q - np.roll(q, 1, 0)), unit(np.roll(q, -1, 0) - q)
    n1, n2 = np.stack([d1[:, 1], -d1[:, 0]], -1), np.stack([d2[:, 1], -d2[:, 0]], -1)
    out = n1 + n2
    out = out / np.maximum((out * out).sum(1, keepdims=True), 0.5) * 2 / 1
    inner = q - out * 0.5 * r * 2 if r else q
    tri = np.array(tessellate_polygon([[Vector((*a, 0)) for a in inner]]))
    e1, e2 = inner[tri[:, 1]] - inner[tri[:, 0]], inner[tri[:, 2]] - inner[tri[:, 0]]
    g = e1[:, 0] * e2[:, 1] - e1[:, 1] * e2[:, 0]
    tri[g < 0] = tri[g < 0][:, ::-1]
    k, z = len(q), thick / 2
    m = Mesh(np.c_[inner, np.full(k, z)], tri, np.tile([0, 0, 1.], (k, 1)), c)
    m.add(Mesh(np.c_[inner, np.full(k, -z)], tri[:, ::-1], np.tile([0, 0, -1.], (k, 1)), c))
    sidec = c if side is None else side
    n = unit(out)
    for i in range(k):
        j = (i + 1) % k
        hard = n1[i] @ n2[i] < 0.8, n1[j] @ n2[j] < 0.8
        ni, nj = n2[i] if hard[0] else n[i], n1[j] if hard[1] else n[j]
        ni, nj = np.append(ni, 0), np.append(nj, 0)
        a, b = z - r, -z + r
        m.add(Mesh([[*q[i], b], [*q[j], b], [*q[j], a], [*q[i], a]], [(0, 1, 2), (0, 2, 3)], [ni, nj, nj, ni], sidec))
        if r:
            up = V(0, 0, 1)
            m.add(Mesh([[*q[i], a], [*q[j], a], [*inner[j], z], [*inner[i], z]], [(0, 1, 2), (0, 2, 3)], [ni, nj, up, up], c))
            m.add(Mesh([[*inner[i], -z], [*inner[j], -z], [*q[j], b], [*q[i], b]], [(0, 1, 2), (0, 2, 3)], [-up, -up, nj, ni], c))
    return m


def star(r, inner=0.45, points=5):
    a = PI / 2 + np.arange(points * 2) * PI / points
    k = np.where(np.arange(points * 2) % 2 == 0, r, r * inner)
    return np.stack([np.cos(a) * k, np.sin(a) * k], -1)


def circle(r, n=16, x=0.0, y=0.0):
    a = np.arange(n) * 2 * PI / n
    return np.stack([x + np.cos(a) * r, y + np.sin(a) * r], -1)


# ---------------------------------------------------------------------------------------------------- soft shapes

def s_ball(p, c, r):
    q = (p - V(*c)) / (V(*r) if np.ndim(r) else r)
    return (np.linalg.norm(q, axis=-1) - 1) * (np.min(r) if np.ndim(r) else r)


def s_box(p, c, half, r=0.0):
    q = np.abs(p - V(*c)) - (V(*half) - r)
    return np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - r


def s_limb(p, a, b, ra, rb=None):
    a, b = V(*a), V(*b)
    rb = ra if rb is None else rb
    d = b - a
    t = np.clip((p - a) @ d / max(d @ d, 1e-9), 0, 1)
    return np.linalg.norm(p - a - t[..., None] * d, axis=-1) - (ra + (rb - ra) * t)


def smin(k, *d):
    m = np.min(d, 0)
    return m if k <= 0 else m - k * np.log(sum(np.exp(-(x - m) / k) for x in d))


def smax(k, *d):
    return -smin(k, *[-x for x in d])


def turned(p, angle, axis=1, at=(0, 0, 0)):
    """Look at a soft shape from another side: call shape(turned(p, degrees))."""
    s, c = np.sin(np.radians(angle)), np.cos(np.radians(angle))
    q = p - V(*at)
    x, y, z = q[..., 0], q[..., 1], q[..., 2]
    r = [(x, y * c + z * s, z * c - y * s), (x * c - z * s, y, x * s + z * c), (x * c + y * s, y * c - x * s, z)][axis]
    return np.stack(r, -1) + V(*at)


def few(p, f, faces):
    me = bpy.data.meshes.new("m")
    me.from_pydata(p.tolist(), [], f.tolist())
    me.update()
    ob = bpy.data.objects.new("m", me)
    bpy.context.scene.collection.objects.link(ob)
    d = ob.modifiers.new("few", "DECIMATE")
    d.ratio = min(1.0, faces / max(1, len(f)))
    d.use_collapse_triangulate = True
    ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
    m2 = ev.to_mesh()
    q = np.array([v.co[:] for v in m2.vertices])
    m2.calc_loop_triangles()
    t = np.array([x.vertices[:] for x in m2.loop_triangles])
    ev.to_mesh_clear()
    bpy.data.objects.remove(ob)
    bpy.data.meshes.remove(me)
    return q, t


def solid(fn, low, high, cell, faces, c=0xFFFFFF):
    """A mesh of a soft shape: fn gives the way to its surface, and is below 0 inside. `cell` is the smallest detail."""
    from skimage import measure
    low, high = V(*low), V(*high)
    n = np.ceil((high - low) / cell).astype(int) + 1
    assert n.prod() < 3e7, ("too many cells", n)
    ax = [low[i] + np.arange(n[i]) * cell for i in range(3)]
    vol = np.empty(n, np.float32)
    for i in range(0, n[0], 8):
        vol[i:i + 8] = fn(np.stack(np.meshgrid(ax[0][i:i + 8], ax[1], ax[2], indexing="ij"), -1))
    for a in range(3):
        s = [slice(None)] * 3
        for e in (0, -1):
            s[a] = e
            vol[tuple(s)] = np.maximum(vol[tuple(s)], cell * .5)
    p, f, _, _ = measure.marching_cubes(vol, 0, spacing=(cell,) * 3)
    p, f = few(p + low, f, faces)
    e = cell * .7
    g = np.stack([fn(p + V(*(e * (k == i) for k in range(3)))) - fn(p - V(*(e * (k == i) for k in range(3)))) for i in range(3)], -1)
    g = unit(g)
    a, b, d = p[f[:, 0]], p[f[:, 1]], p[f[:, 2]]
    back = (np.cross(b - a, d - a) * g[f].sum(1)).sum(1) < 0
    f[back] = f[back][:, ::-1]
    return Mesh(p, f, g, c)


# ---------------------------------------------------------------------------------------------------- files

def order_of(m):
    """Triangles that lie side by side come one after the other, and corners in the order of their use."""
    f = m.f
    if len(f) > 2:
        mid = m.p[f].mean(1)
        q = ((mid - mid.min(0)) / max(np.ptp(mid, axis=0).max(), 1e-6) * 63).astype(int)
        key = np.zeros(len(q), int)
        for b in range(6):
            for a in range(3):
                key |= ((q[:, a] >> b) & 1) << (3 * b + a)
        f = f[np.argsort(key, kind="stable")]
    first = {}
    for k in f.reshape(-1):
        first.setdefault(int(k), len(first))
    old = np.array(list(first))
    return np.vectorize(first.get)(f), old


def body_of(m, scale, normals):
    """One mesh as bytes: the places as steps of 16 bits, the colours, and the triangles."""
    f, old = order_of(m)
    p = np.round(m.p[old] * scale).astype(int)
    assert np.abs(p).max() < 32760, ("too large", m.low, m.high)
    assert len(p) < 65536, ("too many corners", len(p))
    d = np.diff(np.vstack([np.zeros((1, 3), int), p]), axis=0) & 0xffff
    out = struct.pack("<HHB", len(p), len(f), int(normals))
    out += b"".join((d[:, a] & 255).astype("u1").tobytes() + (d[:, a] >> 8).astype("u1").tobytes() for a in range(3))
    c = np.round(np.clip(m.c[old], 0, 1) * 255).astype(int)
    c = np.diff(np.vstack([np.zeros((1, 3), int), c]), axis=0) & 255
    out += b"".join(c[:, a].astype("u1").tobytes() for a in range(3))
    if normals:
        n = np.round(unit(m.n[old]) * 127).astype(int) & 255
        out += b"".join(n[:, a].astype("u1").tobytes() for a in range(3))
        out += np.round(np.clip(m.e[old], 0, 1) * 255).astype("u1").tobytes()
    # A corner as the way back from the newest one, so most numbers are small.
    new, idx = 0, []
    for k in f.reshape(-1):
        idx.append(new - int(k))
        new = max(new, int(k) + 1)
    idx = np.array(idx)
    out += (idx & 255).astype("u1").tobytes() + (idx >> 8).astype("u1").tobytes()
    return out


def write_png(path, body):
    """Bytes as a picture: this keeps the file small, and the engine can read it."""
    import io
    from PIL import Image
    body = struct.pack("<I", len(body)) + body
    wide = 512
    body += b"\0" * (-len(body) % (wide * 3))
    a = np.frombuffer(body, "u1").reshape(-1, wide, 3)
    b = io.BytesIO()
    Image.fromarray(a, "RGB").save(b, "PNG", optimize=True)
    path.write_bytes(b.getvalue())
    return len(b.getvalue())


def pack(name, models, scale=512, normals=True):
    """Models with names in one file, for things that move and get the light of the game."""
    out = struct.pack("<HH", len(models), scale)
    for k, m in models.items():
        out += struct.pack("<B", len(k)) + k.encode() + body_of(m, scale, normals)
    size = write_png(DATA / f"{name}.png", out)
    print(f"{name}: {len(models)} models, {sum(len(m.f) for m in models.values())} triangles, {size // 1024} KB")
