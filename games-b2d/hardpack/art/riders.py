"""Makes the six riders of Hardpack: data/rider0.glb to rider5.glb, and data/rider0_small.glb to rider5_small.glb.

    ~/.cache/romakase-b2d/blend/bin/python art/riders.py [OUT_FOLDER] [NUMBER...]

It needs Blender as a Python module (bpy 5.3), numpy, scipy and scikit-image. Without numbers it makes all six.

Each part of a rider is a soft shape: a function that tells how far a point is from the surface. Marching cubes turn it into
a mesh, Blender reduces the mesh, and the borders of the colours are cut into it. Then each corner gets its bones, its colour,
and the light in the folds. The small riders come from the same shapes with fewer triangles.

Directions in this file: s is the left side of the rider, u is up, and f is the front. The board points to s.
The game wants the board along z and the chest towards -x, so the file has x = -f, y = u, z = s.
"""
import json, math, os, struct, sys, zlib
import numpy as np
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from skimage import measure

HERE = os.path.dirname(os.path.abspath(__file__))
PI = math.pi


def V(*a):
    return np.array(a, float)


def rgb(c):
    return V(c >> 16, c >> 8 & 255, c & 255) / 255


def mix(a, b, k):
    k = np.asarray(k, float)
    return a + (b - a) * (k[..., None] if k.ndim and np.ndim(a - b) else k)


def ramp(a, b, x):
    k = np.clip((x - a) / (b - a), 0, 1)
    return k * k * (3 - 2 * k)


def unit(a):
    a = np.asarray(a, float)
    return a / np.maximum(np.linalg.norm(a, axis=-1, keepdims=True), 1e-9)


# ---------------------------------------------------------------- numbers by chance for a place

def _hash(i, seed):
    n = (i[..., 0] * 73856093) ^ (i[..., 1] * 19349663) ^ (i[..., 2] * 83492791) ^ (seed * 2654435)
    n = (n ^ (n >> 13)) * 1274126177
    return ((n ^ (n >> 16)) & 0xFFFF) / 65535.0


def noise(p, size, seed=0):
    p = p / size + 100.0
    i = np.floor(p).astype(np.int64)
    k = p - i
    k = k * k * (3 - 2 * k)
    out = 0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1):
                w = (k[..., 0] if a else 1 - k[..., 0]) * (k[..., 1] if b else 1 - k[..., 1]) * (k[..., 2] if c else 1 - k[..., 2])
                out = out + w * _hash(i + np.array([a, b, c]), seed)
    return out


# ---------------------------------------------------------------- soft shapes

def smin(k, *d):
    d = np.stack(d)
    m = d.min(0)
    return m - k * np.log(np.exp(-(d - m) / k).sum(0))


def smax(k, *d):
    return -smin(k, *[-x for x in d])


def cap(p, a, b, ra, rb, flat=None):
    """A bone with round ends. `flat` is (direction, factor) and makes it thinner in that direction."""
    a, b = V(*a), V(*b)
    q, d = p - a, b - a
    t = np.clip(q @ d / max(d @ d, 1e-9), 0, 1)
    e = q - t[..., None] * d
    if flat is not None:
        n = unit(V(*flat[0]))
        e = e + (e @ n)[..., None] * n * (1 / flat[1] - 1)
    return np.linalg.norm(e, axis=-1) - (ra + (rb - ra) * t)


def ell(p, c, r, axes=None):
    q = p - V(*c)
    if axes is not None:
        q = q @ np.asarray(axes).T
    q = q / V(*r)
    k = np.linalg.norm(q, axis=-1)
    g = np.linalg.norm(q / V(*r), axis=-1)
    return k * (k - 1) / np.maximum(g, 1e-6)


def box(p, c, half, r, axes=None):
    q = p - V(*c)
    if axes is not None:
        q = q @ np.asarray(axes).T
    q = np.abs(q) - (V(*half) - r)
    return np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - r


def loft(p, rows, power=2.3, soft=0.02):
    """A body from rows (u, half width, half depth, middle of f), from low to high. It is closed at both ends."""
    rows = np.array(rows, float)
    u = p[..., 1]
    w, d, c = (np.interp(u, rows[:, 0], rows[:, k]) for k in (1, 2, 3))
    s, f = p[..., 0], p[..., 2] - c
    k = (np.abs(s / w) ** power + np.abs(f / d) ** power) ** (1 / power)
    r = np.sqrt(s * s + f * f)
    side = np.where(k > 1e-3, r * (1 - 1 / np.maximum(k, 1e-3)), -np.minimum(w, d))
    side = np.maximum(side, -np.minimum(w, d)) * 0.92
    return smax(soft, side, rows[0, 0] - u, u - rows[-1, 0])


def axes_of(front, up=(0, 1, 0)):
    """Three rows: side, up and front of a thing that looks to `front`."""
    f = unit(V(*front))
    s = unit(np.cross(V(*up), f))
    return np.stack([s, np.cross(f, s), f])


def folds(p, along, long, deep, seed=0, bend=1.3):
    """Cloth folds across a direction: round ridges with narrow valleys that start and end by chance."""
    phase = along / long + bend * noise(p, 0.13, seed)
    ridge = np.abs(np.sin(PI * phase)) ** 0.75
    return deep * (ridge - 0.62) * (0.35 + 1.1 * noise(p, 0.17, seed + 7))


def shag(along, around, long, wide, deep, seed=0):
    """Thick fur: rows of locks that lie over each other, with points at their lower ends. Returns the height, and how near the end of its lock a point is."""
    row = np.floor(along / long)
    high, near = np.zeros_like(along), np.zeros_like(along)
    done = np.zeros(along.shape, bool)
    last = None
    for r in (row - 1, row, row + 1, row + 2):
        x = around / wide + 0.5 * r + 0.31 * np.sin(r * 2.4 + seed)
        k = np.floor(x)
        chance = _hash(np.stack([k, r, 0 * r], -1).astype(np.int64), seed)
        end = (r + 0.12 + 0.75 * (1 - np.abs(2 * (x - k) - 1)) ** 0.8 * (0.70 + 0.45 * chance)) * long
        if last is not None:
            here = ~done & (along < end)
            t = np.clip((along - last) / np.maximum(end - last, 1e-4), 0, 1)
            ridge = 1 - 0.55 * np.abs(2 * (x - k) - 1) ** 1.6
            high = np.where(here, deep * (0.10 + 0.90 * t ** 0.9) * ridge * ramp(1.0, 0.90, t), high)
            near = np.where(here, t, near)
            done |= here
        last = end if last is None else np.maximum(last, end)
    return high, near


def quilt(along, long, deep):
    """Tubes of down, side by side."""
    return deep * (np.abs(np.sin(PI * along / long)) ** 0.6 - 0.6)


# ---------------------------------------------------------------- meshes

def solid(fn, low, high, cell, hide=None):
    """Marching cubes, only where the surface is. `hide` is a function that is below 0 where nobody can see the surface."""
    low, high = V(*low), V(*high)
    B = 6
    n = (np.ceil((high - low) / cell / B).astype(int)) * B
    grid = np.full(n + 1, 9.0, np.float32)
    mids = np.stack(np.meshgrid(*[low[i] + (np.arange(n[i] // B) + 0.5) * B * cell for i in range(3)], indexing="ij"), -1)
    d = fn(mids.reshape(-1, 3)).reshape(mids.shape[:3])
    near = np.abs(d) < B * cell * 0.95 + 0.035
    grid[:] = 1.0
    inside = np.argwhere(d < 0)
    for i, j, k in inside:
        grid[i * B:i * B + B + 1, j * B:j * B + B + 1, k * B:k * B + B + 1] = -1.0
    todo = np.argwhere(near)
    off = np.stack(np.meshgrid(*[np.arange(B + 1)] * 3, indexing="ij"), -1)
    for part in np.array_split(todo, max(1, len(todo) // 400)):
        at = part[:, None, None, None, :] * B + off
        v = fn((low + at * cell).reshape(-1, 3)).astype(np.float32)
        ix = at.reshape(-1, 3)
        grid[ix[:, 0], ix[:, 1], ix[:, 2]] = v
    p, f, _, _ = measure.marching_cubes(grid, 0.0, spacing=(cell,) * 3)
    p = p + low
    if hide is not None:
        f = f[(hide(p) > 0)[f].any(1)]
    return tidy(p, f)


def tidy(p, f):
    f = f[(f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 2] != f[:, 0])]
    used = np.unique(f)
    to = np.full(len(p), -1)
    to[used] = np.arange(len(used))
    return p[used], to[f]


def fewer(p, f, faces):
    if len(f) <= faces:
        return p, f
    me = bpy.data.meshes.new("part")
    me.from_pydata(p.tolist(), [], f.tolist())
    me.update()
    ob = bpy.data.objects.new("part", me)
    bpy.context.scene.collection.objects.link(ob)
    m = ob.modifiers.new("few", "DECIMATE")
    m.ratio = faces / len(f)
    m.use_collapse_triangulate = True
    deps = bpy.context.evaluated_depsgraph_get()
    out = ob.evaluated_get(deps).to_mesh()
    out.calc_loop_triangles()
    p2 = np.array([v.co[:] for v in out.vertices])
    f2 = np.array([t.vertices[:] for t in out.loop_triangles])
    bpy.data.objects.remove(ob)
    bpy.data.meshes.remove(me)
    return tidy(p2, f2)


def smooth_normals(p, f):
    a, b, c = p[f[:, 0]], p[f[:, 1]], p[f[:, 2]]
    n = np.cross(b - a, c - a)
    out = np.zeros_like(p)
    for k in range(3):
        np.add.at(out, f[:, k], n)
    return unit(out)


def slope(fn, p, e):
    g = np.stack([fn(p + V(*(e * (k == i) for k in range(3)))) - fn(p - V(*(e * (k == i) for k in range(3)))) for i in range(3)], -1)
    return unit(g)


def edges_of(f):
    return np.unique(np.sort(np.vstack([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]), axis=1), axis=0)


def split(p, f, g, locked):
    """A narrow band can lie between two corners. Put a corner on such an edge first."""
    v = g(p)
    e = edges_of(f)
    e = e[v[e[:, 0]] * v[e[:, 1]] > 0]
    t = np.linspace(0, 1, 11)[1:-1]
    a, b = p[e[:, 0]], p[e[:, 1]]
    x = np.stack([g(a + (b - a) * k) for k in t], 1) * np.sign(v[e[:, 0]])[:, None]
    i = x.argmin(1)
    hit = x[np.arange(len(e)), i] < 0
    if not hit.any():
        return p, f, locked
    new = {(int(m), int(n)): len(p) + j for j, (m, n) in enumerate(e[hit])}
    pts = np.vstack([p, (a + (b - a) * t[i][:, None])[hit]])
    out = []
    for tri in f:
        tri = [int(k) for k in tri]
        for _ in range(3):
            if (min(tri[0], tri[1]), max(tri[0], tri[1])) in new:
                break
            tri = tri[1:] + tri[:1]
        a, b, c = tri
        ab, bc, ca = (new.get((min(m, n), max(m, n))) for m, n in ((a, b), (b, c), (c, a)))
        if ab is None:
            out.append((a, b, c))
        elif bc is None and ca is None:
            out += [(a, ab, c), (ab, b, c)]
        elif bc is not None and ca is not None:
            out += [(a, ab, ca), (ab, b, bc), (bc, c, ca), (ab, bc, ca)]
        elif bc is not None:
            out += [(ab, b, bc), (a, ab, bc), (a, bc, c)]
        else:
            out += [(a, ab, ca), (ab, b, ca), (b, c, ca)]
    return pts, np.array(out), np.concatenate([locked, np.ones(len(pts) - len(p), bool)])


def cut(p, f, g, locked, snap):
    """Bring the line g = 0 into the edges of a mesh. A corner that is near the line moves onto it, so few triangles are new."""
    p, f, locked = split(p, f, g, locked)
    v = g(p)
    e = edges_of(f)
    e = e[v[e[:, 0]] * v[e[:, 1]] < 0]
    t = v[e[:, 0]] / (v[e[:, 0]] - v[e[:, 1]])
    p = p.copy()
    moved = locked.copy()
    for i in np.argsort(np.minimum(t, 1 - t)):
        a, b = e[i]
        k = t[i]
        if v[a] * v[b] >= 0:
            continue
        if min(k, 1 - k) > snap:
            break
        who, other, q = (a, b, k) if k < 0.5 else (b, a, 1 - k)
        if moved[who]:
            continue
        p[who] = p[who] + (p[other] - p[who]) * q
        v[who] = 0
        moved[who] = True
    pts, out, made = list(p), [], {}

    def between(a, b):
        key = (min(a, b), max(a, b))
        if key not in made:
            k = v[a] / (v[a] - v[b])
            made[key] = len(pts)
            pts.append(p[a] + (p[b] - p[a]) * k)
        return made[key]

    for tri in f:
        a, b, c = tri
        sides = [v[x] * v[y] < 0 for x, y in ((a, b), (b, c), (c, a))]
        n = sum(sides)
        if n == 0:
            out.append((a, b, c))
        elif n == 1:
            while not v[a] * v[b] < 0:
                a, b, c = b, c, a
            m = between(a, b)
            out += [(a, m, c), (m, b, c)]
        else:
            while v[a] * v[b] >= 0 or v[c] * v[a] >= 0:
                a, b, c = b, c, a
            m, q = between(a, b), between(c, a)
            out += [(a, m, q), (m, b, c), (m, c, q)]
    lock = np.concatenate([moved, np.ones(len(pts) - len(p), bool)])
    lock[:len(p)] |= v == 0
    return np.array(pts), np.array(out), lock


class Skin:
    """A list of corners with all that the game needs, and triangles."""

    def __init__(s):
        s.p, s.n, s.c, s.w, s.uv, s.f, s.open, s.ghost, s.parts = [], [], [], [], [], [], [], [], []
        s.many = 0

    def add(s, p, f, n, c, w, uv=None, light=1.0, ghost=False, name="part"):
        """`light` is how much of the light in the folds counts here. A ghost throws no shade on other parts, such as a scarf."""
        k = len(p)
        s.f.append(np.asarray(f, int) + s.many)
        s.p.append(np.asarray(p, float))
        s.n.append(np.asarray(n, float))
        s.c.append(np.broadcast_to(c, (k, 3)).astype(float).copy())
        s.w.append(w)
        s.uv.append(np.broadcast_to(WHITE, (k, 2)).copy() if uv is None else uv)
        s.open.append(np.broadcast_to(light, (k,)).astype(float).copy())
        s.ghost.append(np.full(len(f), ghost))
        s.many += k
        s.parts.append((name, len(f)))

    def done(s):
        for k in ("p", "n", "c", "w", "uv", "f", "open", "ghost"):
            setattr(s, k, np.concatenate(getattr(s, k)))
        return s


def shaded(skin, by, far=0.24, rays=72):
    """How open each corner is to the light, from 0 to 1. `by` are the skins that throw the shade."""
    p, f, k = [], [], 0
    for b in by:
        keep = b.f[~b.ghost]
        p += [Vector(q) for q in b.p]
        f += [tuple(int(j) + k for j in t) for t in keep]
        k += len(b.p)
    tree = BVHTree.FromPolygons(p, f)
    i = np.arange(rays) + 0.5
    z = 1 - 2 * i / rays
    h = PI * (1 + 5 ** 0.5) * i
    ways = np.stack([np.sqrt(1 - z * z) * np.cos(h), z, np.sqrt(1 - z * z) * np.sin(h)], -1)
    # More light comes from above.
    much = 0.75 + 0.35 * ways[:, 1]
    vecs = [Vector(w) for w in ways]
    out = np.empty(len(skin.p))
    for j, (q, n) in enumerate(zip(skin.p, skin.n)):
        o = Vector(q + n * 0.006)
        dots = ways @ n
        total = free = 0.0
        for d in np.nonzero(dots > 0.12)[0]:
            w = dots[d] * much[d]
            total += w
            hit = tree.ray_cast(o, vecs[d], far)
            free += w * (min(1.0, hit[3] / far) ** 0.8 if hit[0] else 1.0)
        out[j] = free / max(total, 1e-6)
    return out


# ---------------------------------------------------------------- the skeleton

BONES = ["root", "board", "hips", "spine", "chest", "head"]
for _s in "LR":
    BONES += [f"arm.{_s}", f"fore.{_s}", f"hand.{_s}"]
for _s in "LR":
    BONES += [f"thigh.{_s}", f"shin.{_s}", f"foot.{_s}"]
UP = {"root": None, "board": "root", "hips": "root", "spine": "hips", "chest": "spine", "head": "chest"}
for _s in "LR":
    UP |= {f"arm.{_s}": "chest", f"fore.{_s}": f"arm.{_s}", f"hand.{_s}": f"fore.{_s}", f"thigh.{_s}": "hips", f"shin.{_s}": f"thigh.{_s}", f"foot.{_s}": f"shin.{_s}"}
MOST = 25  # The root does not move, and 24 bones do.


class Body:
    """Where the bones of a rider are at rest: the knees a little bent, the arms half way up."""

    def __init__(s, hip=0.095, stand=0.262, shoulder=(0.178, 1.275, -0.005), arm=0.245, fore=0.225, head=(0, 1.385, 0.0), tails=()):
        at = {"root": V(0, 0, 0), "board": V(0, 0.02, 0), "hips": V(0, 0.80, -0.02), "spine": V(0, 0.92, -0.02), "chest": V(0, 1.07, -0.015), "head": V(*head)}
        for n, k in (("L", 1), ("R", -1)):
            side = V(k, 1, 1)
            a = V(*shoulder)
            b = a + unit(V(0.70, -0.70, 0.02)) * arm
            c = b + unit(V(0.66, -0.70, 0.30)) * fore
            at |= {f"arm.{n}": a * side, f"fore.{n}": b * side, f"hand.{n}": c * side}
            at |= {f"thigh.{n}": V(hip, 0.79, -0.02) * side, f"shin.{n}": V(stand - 0.02, 0.475, 0.085) * side, f"foot.{n}": V(stand, 0.155, -0.02) * side}
        s.at = at
        s.up = dict(UP)
        s.names = list(BONES)
        for name, up, place in tails:
            s.names.append(name)
            s.up[name] = up
            at[name] = V(*place)
        assert len(s.names) <= MOST, len(s.names)

    def zero(s, p):
        return np.zeros((len(p), MOST))

    def only(s, p, name):
        w = s.zero(p)
        w[:, s.names.index(name)] = 1
        return w

    def torso(s, p):
        w = s.zero(p)
        a, b = ramp(0.80, 0.97, p[:, 1]), ramp(0.95, 1.15, p[:, 1])
        w[:, 2], w[:, 3], w[:, 4] = 1 - a, a * (1 - b), a * b
        return w

    def limb(s, p, names, holder, first, second, third=None):
        """Weights along an arm or a leg. The numbers say how far a corner follows two bones at each joint."""
        a, b, c = (s.at[n] for n in names)
        one, two = unit(b - a), unit(c - b)
        w = s.zero(p)
        k = ramp(-first[0], first[1], (p - a) @ one)
        e = ramp(-second, second, (p - b) @ unit(one + two))
        h = ramp(-third, third, (p - c) @ two) if third else 0 * k
        ids = [s.names.index(n) for n in (holder, *names)]
        w[:, ids[0]] = 1 - k
        w[:, ids[1]] = k * (1 - e)
        w[:, ids[2]] = k * e * (1 - h)
        w[:, ids[3]] += k * e * h
        return w

    def arm(s, p, n, third=0.02):
        return s.limb(p, (f"arm.{n}", f"fore.{n}", f"hand.{n}"), "chest", (0.05, 0.075), 0.055, third)

    def leg(s, p, n):
        w = s.limb(p, (f"thigh.{n}", f"shin.{n}", f"foot.{n}"), "hips", (0.06, 0.10), 0.075)
        # Between the legs, the cloth stays with the hips.
        k = 1 - 0.8 * ramp(0.09, 0.0, np.abs(p[:, 0])) * ramp(0.62, 0.74, p[:, 1])
        out = w * k[:, None]
        out[:, 2] += 1 - k
        return out

    def legs(s, p):
        k = ramp(-0.03, 0.03, p[:, 0])[:, None]
        return s.leg(p, "L") * k + s.leg(p, "R") * (1 - k)

    def coat(s, p, torso, arms, hem=1.0, low=0.87):
        """A jacket: the body, two sleeves, and a hem that goes with the legs, most of all in front."""
        d = np.stack([torso(p), arms(p, 1), arms(p, -1)])
        w = np.exp(-(d - d.min(0)) / 0.016)
        w /= w.sum(0)
        body = s.torso(p)
        k = (hem * ramp(low, low - 0.09, p[:, 1]) * (0.7 + 0.3 * ramp(-0.10, 0.04, p[:, 2])))[:, None]
        body = body * (1 - k) + s.legs(p) * k
        return body * w[0][:, None] + s.arm(p, "L") * w[1][:, None] + s.arm(p, "R") * w[2][:, None]

    def chain(s, p, names, along, places, soft=0.5):
        """Weights along a row of bones, such as a scarf. `places` says where each bone starts on `along`, and the first bone is the holder."""
        w = s.zero(p)
        left = np.ones(len(p))
        for i in range(len(names) - 1, 0, -1):
            gap = (places[i] - places[i - 1]) if i > 1 else (places[2] - places[1] if len(places) > 2 else 0.1)
            k = ramp(places[i] - gap * soft, places[i] + gap * soft, along)
            w[:, s.names.index(names[i])] += left * k
            left = left * (1 - k)
        w[:, s.names.index(names[0])] += left
        return w


# ---------------------------------------------------------------- the maker of one rider

WHITE = V(0.5, 0.998)  # A white point of the picture, for all that is not the board.
SHADE = V(0.30, 0.27, 0.46)  # The colour of the deepest folds, over the colour of the cloth.


def flip(p):
    return p * V(-1, 1, 1)


class Maker:
    def __init__(s, body):
        s.b = body
        s.shade = SHADE
        s.near, s.small = Skin(), Skin()

    def soft(s, name, fn, low, high, faces, base, zones=(), w=None, small=0, cell=0.010, hide=None, both=False, tone=None, ridge=1.0, light=1.0, ghost=False, snap=0.36, small_zones=None, even=0.8, small_hide=None, fat=0.0):
        """A part from a soft shape. `zones` are (line, colour): the colour goes where the line is above 0, or where all lines of a list are.
        `w` gives the bones: a name, or a function of the corners. `both` makes the other side too, and then `w` gets "L" or "R".
        The small model can hide other faces, and it can be thicker by `fat` metres."""
        p, f = solid(fn, low, high, cell, hide)
        for skin, n, sn, zs in ((s.near, faces, snap, zones), (s.small, small, 0.5, zones if small_zones is None else small_zones)):
            if n == 0:
                continue
            if skin is s.small and (small_hide or fat):
                p, f = solid(lambda q: fn(q) - fat, low, high, cell, small_hide or hide)
            q, t = fewer(p, f, n)
            lock = np.zeros(len(q), bool)
            # A band has more than one line. Each one is cut alone, so that no corner jumps over it.
            for g, _ in zs:
                for one in g if isinstance(g, tuple) else (g,):
                    q, t, lock = cut(q, t, one, lock, sn)
            mid = q[t].mean(1)
            zone = np.zeros(len(t), int)
            for i, (g, _) in enumerate(zs):
                zone[(np.min([one(mid) for one in g], axis=0) if isinstance(g, tuple) else g(mid)) > 0] = i + 1
            colours = np.array([base] + [c for _, c in zs])
            # A corner between two colours becomes two corners.
            keys, which = np.unique(np.stack([t.reshape(-1), np.repeat(zone, 3)], 1), axis=0, return_inverse=True)
            q, c, t = q[keys[:, 0]], colours[keys[:, 1]], which.reshape(-1, 3)
            n = slope(fn, q, cell * (even if skin is s.near else 1.8))
            # Ridges catch light, and valleys do not.
            a = unit(np.cross(n, np.where(np.abs(n[:, 1:2]) < 0.9, V(0, 1, 0), V(1, 0, 0))))
            b = np.cross(n, a)
            e = 0.02
            bow = sum(fn(q + d * e) for d in (a, -a, b, -b)) / 4 / e
            c = c * (1 + ridge * np.clip(bow * 1.0, -0.22, 0.20))[:, None]
            if tone is not None:
                c = tone(q, n, c)
            for side in ("LR" if both else "-"):
                m = side == "R"
                weights = s.b.only(q, w) if isinstance(w, str) and not both else s.b.only(q, f"{w}.{side}") if isinstance(w, str) else w(flip(q), side) if m else w(q, side) if both else w(q)
                skin.add(flip(q) if m else q, t[:, ::-1] if m else t, flip(n) if m else n, c, weights, light=light, ghost=ghost, name=name)

    def sheet(s, name, rows, colour, w, near=True, small=False, round_=False, back=False, thick=0.0, light=1.0, ghost=False, both=False, out=None):
        """A sheet from rows of points (n, m, 3). Its front is where rows x points show. `round_` joins the last point of a row to the first one.
        `back` adds the other side, `thick` metres behind the front."""
        rows = np.asarray(rows, float)
        n, m = rows.shape[:2]
        p = rows.reshape(-1, 3)
        f = []
        for i in range(n - 1):
            for j in range(m if round_ else m - 1):
                a, b, c, d = i * m + j, i * m + (j + 1) % m, (i + 1) * m + (j + 1) % m, (i + 1) * m + j
                f += [(a, b, c), (a, c, d)]
        f = np.array(f)
        c = np.broadcast_to(colour, (n, m, 3)).reshape(-1, 3)
        g = p[f]
        big = np.linalg.norm(np.cross(g[:, 1] - g[:, 0], g[:, 2] - g[:, 0]), axis=1) > 1e-9
        f = f[big]
        nrm = smooth_normals(p, f)
        if out is not None and ((nrm * (p - V(*out))).sum(1).mean() < 0):
            f, nrm = f[:, ::-1], -nrm
        if back:
            k = len(p)
            p, f = np.vstack([p, p - nrm * thick]), np.vstack([f, f[:, ::-1] + k])
            nrm, c = np.vstack([nrm, -nrm]), np.vstack([c, c * 0.72])
        for skin, on in ((s.near, near), (s.small, small)):
            if not on:
                continue
            for side in ("LR" if both else "-"):
                r = side == "R"
                q = flip(p) if r else p
                weights = w(q, side) if both and callable(w) else w(q) if callable(w) else s.b.only(q, f"{w}.{side}" if both else w)
                skin.add(q, f[:, ::-1] if r else f, flip(nrm) if r else nrm, c, weights, light=light, ghost=ghost, name=name)

    def strap(s, name, path, across, surface, wide, thick, colour, w, near=True, small=False, edge=None, loop=False, both=False, lift=0.0):
        """A band that lies on a surface. `path` are points outside of it with the way inwards: (points, ways)."""
        pts, ways = (np.asarray(x, float) for x in path)
        across = np.broadcast_to(unit(np.asarray(across, float)), pts.shape)
        rows = []
        for k, up in ((-1.0, 0.0), (-0.8, 1.0), (0.8, 1.0), (1.0, 0.0)):
            q = pts + across * (wide * k)
            q = land(surface, q, unit(ways))
            rows.append(q - unit(ways) * (thick * up - 0.003 * (1 - up) + lift))
        rows = np.stack(rows, 1)
        if loop:
            rows = np.concatenate([rows, rows[:1]])
        c = np.array([edge if edge is not None else colour * 0.8, colour, colour, edge if edge is not None else colour * 0.8])
        s.sheet(name, rows, c[None], w, near, small, out=None, both=both) if facing_out(rows, ways) else s.sheet(name, rows[:, ::-1], c[None, ::-1], w, near, small, both=both)

    def spikes(s, name, at, way, nrm, long, wide, low, tip, w, near=True, small=False, light=1.0, flat=0.55, curl=0.35, tone=None, soft=0.12):
        """Tufts of fur: three sides that end in a point."""
        k = len(at)
        long, wide = np.broadcast_to(long, (k,)), np.broadcast_to(wide, (k,))
        side = unit(np.cross(way, nrm))
        lift = unit(np.cross(side, way))
        a = at + side * wide[:, None] - nrm * 0.004
        b = at - side * wide[:, None] - nrm * 0.004
        c = at + lift * (wide * flat)[:, None] * 1.4 + way * (long * 0.10)[:, None]
        t = at + way * long[:, None] + lift * (long * curl * 0.3)[:, None]
        p = np.stack([a, b, c, t], 1).reshape(-1, 3)
        i = np.arange(k)[:, None] * 4
        f = np.concatenate([i + np.array([[0, 2, 3]]), i + np.array([[2, 1, 3]])])
        g = p[f]
        turn = (np.cross(g[:, 1] - g[:, 0], g[:, 2] - g[:, 0]) * np.concatenate([nrm, nrm])).sum(1) < 0
        f[turn] = f[turn][:, ::-1]
        n = np.stack([unit(nrm + side * soft), unit(nrm - side * soft), nrm, unit(nrm + way * 0.20)], 1).reshape(-1, 3)
        low, tip = np.broadcast_to(low, (k, 3)), np.broadcast_to(tip, (k, 3))
        col = np.stack([low, low, mix(low, tip, 0.55), tip], 1).reshape(-1, 3)
        if tone is not None:
            col = tone(p, n, col)
        for skin, on in ((s.near, near), (s.small, small)):
            if on:
                skin.add(p, f, n, col, np.repeat(w(at) if callable(w) else s.b.only(at, w), 4, 0), light=np.tile([0.30, 0.30, 0.22, 0.05], k) * light, ghost=True, name=name)

    def patch(s, name, fn, shapes, c, w, center, way, up=(0, 1, 0), small=False, lift=0.0045, light=0.6):
        """Flat pictures on a surface, such as a badge. `shapes` are lists of points (left, up) in metres, and `way` goes to the surface."""
        A = axes_of(-V(*way), up)
        for pts in shapes:
            pts = np.array(pts, float)
            pts = np.vstack([pts.mean(0), pts])
            q = V(*center) + pts[:, :1] * A[0] + pts[:, 1:] * A[1]
            q = land(fn, q, np.broadcast_to(unit(V(*way)), q.shape)) - unit(V(*way)) * lift
            n = len(q) - 1
            f = np.array([(0, i + 1, (i + 1) % n + 1) for i in range(n)])
            nrm = slope(fn, q, 0.01)
            g = q[f]
            if (np.cross(g[:, 1] - g[:, 0], g[:, 2] - g[:, 0]) @ -V(*way)).sum() < 0:
                f = f[:, ::-1]
            for skin, on in ((s.near, True), (s.small, small)):
                if on:
                    skin.add(q, f, nrm, c, w(q) if callable(w) else s.b.only(q, w), light=light, ghost=True, name=name)

    def ribbon(s, name, path, across, wide, thick, colours, bones, near=True, small=False, light=0.5, bend=0.0, turn=0.0):
        """A band of cloth in the air: a scarf, the ends of a head band. `bones` are the holder and the row of bones."""
        path = np.asarray(path, float)
        n = len(path)
        way = unit(np.gradient(path, axis=0))
        across = np.broadcast_to(unit(np.asarray(across, float)), path.shape)
        side = unit(across - way * (across * way).sum(1)[:, None])
        up = unit(np.cross(way, side))
        a = np.linspace(0, turn, n)[:, None]
        side, up = side * np.cos(a) + up * np.sin(a), up * np.cos(a) - side * np.sin(a)
        wide, thick = np.broadcast_to(wide, (n,)), np.broadcast_to(thick, (n,))
        loops = np.stack([path + side * (wide * a)[:, None] + up * (thick * b + bend * wide * (1 - a * a))[:, None] for a, b in ((-1, 0), (0, 1), (1, 0), (0, -1))], 1)
        far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
        starts = [0.0] + [np.linalg.norm(s.b.at[k] - path[0]) for k in bones[1:]]

        def w(q):
            along = np.repeat(far, 4)[: len(q)]
            return s.b.chain(q, bones, along, starts, 0.45)
        rows = np.concatenate([loops, np.broadcast_to(path[-1] + way[-1] * 0.004, (1, 4, 3))])
        c = np.concatenate([colours, colours[-1:]])[:, None]
        far = np.append(far, far[-1])
        s.sheet(name, rows, c, w, near, small, round_=True, light=light, ghost=True, out=rows[: n].mean((0, 1)))
        for skin, on in ((s.near, near), (s.small, small)):
            if on:
                # The outer side is where the corners are away from the path.
                q = skin.p[-1]
                mid = np.repeat(np.vstack([path, path[-1:]]), 4, 0)
                if ((q - mid) * skin.n[-1]).sum() < 0:
                    skin.f[-1], skin.n[-1] = skin.f[-1][:, ::-1], -skin.n[-1]

    def finish(s, folder, number, picture, small_picture):
        near, small = s.near.done(), s.small.done()
        for skin, pic, end in ((near, picture, ""), (small, small_picture, "_small")):
            a = shaded(skin, [near] if skin is near else [small], rays=72 if skin is near else 56)
            a = 1 - (1 - a) * skin.open
            k = ramp(0.12, 0.92, a)[:, None]
            c = skin.c * (s.shade + (1 - s.shade) * k) * (0.93 + 0.10 * skin.n[:, 1:2])
            write(os.path.join(folder, f"rider{number}{end}.glb"), s.b, skin, np.clip(c, 0, 1), pic)
            what = {}
            for n, t in skin.parts:
                what[n] = what.get(n, 0) + t
            print(f"rider{number}{end}: {len(skin.f)} triangles, {len(skin.p)} corners, {len(s.b.names) - 1} bones that move;", " ".join(f"{n} {t}" for n, t in what.items()), flush=True)


def land(fn, p, way, far=0.5):
    """Go along a way until the surface."""
    t = np.zeros(len(p))
    best = np.full(len(p), 9.0)
    keep = t.copy()
    for _ in range(60):
        d = fn(p + way * t[:, None])
        near = np.abs(d) < best
        keep[near], best[near] = t[near], np.abs(d)[near]
        t = np.minimum(t + np.clip(d, -0.05, 0.05) * 0.8, far)
    return p + way * keep[:, None]


def facing_out(rows, ways):
    a = np.cross(rows[1:, 1] - rows[:-1, 1], rows[1:, 2] - rows[1:, 1])
    k = ways[:len(a)]
    # sheet() goes along the row first and then to the next row.
    return (a * k).sum() > 0


def around(c, r, n, start=0.0, end=2 * PI, tilt=0.0, loop=True):
    """Points on a ring around the axis u, far outside, and the ways to its middle. The angle 0 is the front, and PI / 2 the left side."""
    a = np.linspace(start, end, n + 1)[:n] if loop else np.linspace(start, end, n)
    out = np.stack([np.sin(a), 0 * a, np.cos(a)], -1)
    p = V(*c) + out * r
    p[:, 1] += tilt * np.cos(a) * r
    return p, -out


def scatter(p, f, gap, seed=0, keep=None):
    """Points on a mesh that are at least `gap` away from each other."""
    dice = np.random.default_rng(seed)
    a, b, c = p[f[:, 0]], p[f[:, 1]], p[f[:, 2]]
    size = np.linalg.norm(np.cross(b - a, c - a), axis=1)
    n = int(size.sum() / 2 / (gap * gap) * 9)
    i = dice.choice(len(f), n, p=size / size.sum())
    u, v = dice.random((2, n))
    k = u + v > 1
    u[k], v[k] = 1 - u[k], 1 - v[k]
    q = a[i] + (b[i] - a[i]) * u[:, None] + (c[i] - a[i]) * v[:, None]
    if keep is not None:
        q = q[keep(q)]
    out = []
    cells = {}
    for x in q:
        key = tuple((x // gap).astype(int))
        if all(np.linalg.norm(x - y) >= gap for d in np.ndindex(3, 3, 3) for y in cells.get((key[0] + d[0] - 1, key[1] + d[1] - 1, key[2] + d[2] - 1), ())):
            cells.setdefault(key, []).append(x)
            out.append(x)
    return np.array(out)


# ---------------------------------------------------------------- the file

def light_of(c):
    """From the colour that one sees to the amount of light, as a .glb file wants it."""
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def png(a):
    h, w = a.shape[:2]
    raw = b"".join(b"\0" + a[y].tobytes() for y in range(h))

    def piece(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))
    return b"\x89PNG\r\n\x1a\n" + piece(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0)) + piece(b"IDAT", zlib.compress(raw, 9)) + piece(b"IEND", b"")


def write(path, body, skin, colour, picture):
    def game(v):
        return np.stack([-v[:, 2], v[:, 1], v[:, 0]], -1).astype("<f4")
    names = body.names
    at = {n: game(body.at[n][None])[0] for n in names}
    order = np.argsort(-skin.w, axis=1)[:, :4]
    w = np.take_along_axis(skin.w, order, 1)
    w = np.where(w < 0.02, 0, w)
    w = np.round(w / w.sum(1, keepdims=True) * 255).astype(int)
    w[:, 0] += 255 - w.sum(1)
    order = np.where(w > 0, order, 0)
    # Corners that are the same in all numbers become one.
    p, n = game(skin.p), game(skin.n)
    c = np.round(light_of(colour) * 65535).astype("<u2")
    all_ = np.hstack([np.round(p * 20000), np.round(n * 60), np.round(colour * 255), order, w, np.round(skin.uv * 4096)]).astype(np.int64)
    _, first, to = np.unique(all_, axis=0, return_index=True, return_inverse=True)
    f = to.reshape(-1)[skin.f]
    f = f[(f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 2] != f[:, 0])]
    data, views, lists = b"", [], []

    def put(a, kind, parts, target=None, norm=False, ends=False):
        nonlocal data
        raw = a.tobytes()
        view = {"buffer": 0, "byteOffset": len(data), "byteLength": len(raw)}
        if target:
            view["target"] = target
        views.append(view)
        data += raw + b"\0" * (-len(raw) % 4)
        item = {"bufferView": len(views) - 1, "componentType": kind, "count": len(a) if parts != "SCALAR" else a.size, "type": parts}
        if norm:
            item["normalized"] = True
        if ends:
            item["min"], item["max"] = a.min(0).tolist(), a.max(0).tolist()
        lists.append(item)
        return len(lists) - 1
    four = np.hstack([c[first], np.full((len(first), 1), 65535, "<u2")]).astype("<u2")
    attributes = {
        "POSITION": put(p[first], 5126, "VEC3", 34962, ends=True), "NORMAL": put(n[first], 5126, "VEC3", 34962), "TEXCOORD_0": put(skin.uv[first].astype("<f4"), 5126, "VEC2", 34962),
        "COLOR_0": put(four, 5123, "VEC4", 34962, True), "JOINTS_0": put(order[first].astype("u1"), 5121, "VEC4", 34962), "WEIGHTS_0": put(w[first].astype("u1"), 5121, "VEC4", 34962, True),
    }
    index = put(f.astype("<u2").reshape(-1), 5123, "SCALAR", 34963)
    back = np.tile(np.eye(4, dtype="<f4"), (len(names), 1, 1))
    for i, name in enumerate(names):
        back[i, 3, :3] = -at[name]
    back = put(back.reshape(-1, 16), 5126, "MAT4")
    raw = png(picture)
    views.append({"buffer": 0, "byteOffset": len(data), "byteLength": len(raw)})
    data += raw + b"\0" * (-len(raw) % 4)
    nodes = []
    for name in names:
        up = body.up[name]
        node = {"name": name, "translation": [float(x) for x in at[name] - (at[up] if up else 0)]}
        kids = [i for i, k in enumerate(names) if body.up[k] == name]
        if kids:
            node["children"] = kids
        nodes.append(node)
    nodes.append({"name": "rider", "mesh": 0, "skin": 0})
    text = {
        "asset": {"version": "2.0", "generator": "riders.py"}, "scene": 0, "scenes": [{"nodes": [0, len(names)]}], "nodes": nodes,
        "meshes": [{"name": "rider", "primitives": [{"attributes": attributes, "indices": index, "material": 0}]}],
        "skins": [{"joints": list(range(len(names))), "inverseBindMatrices": back, "skeleton": 0}],
        "materials": [{"name": "rider", "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0, "roughnessFactor": 0.9}}],
        "textures": [{"source": 0, "sampler": 0}], "samplers": [{"magFilter": 9729, "minFilter": 9987, "wrapS": 33071, "wrapT": 33071}],
        "images": [{"bufferView": len(views) - 1, "mimeType": "image/png"}], "accessors": lists, "bufferViews": views, "buffers": [{"byteLength": len(data)}],
    }
    raw = json.dumps(text, separators=(",", ":")).encode()
    raw += b" " * (-len(raw) % 4)
    with open(path, "wb") as out:
        out.write(struct.pack("<III", 0x46546C67, 2, 28 + len(raw) + len(data)) + struct.pack("<II", len(raw), 0x4E4F534A) + raw + struct.pack("<II", len(data), 0x004E4942) + data)


# ---------------------------------------------------------------- the board

LONG, WIDE = 0.83, 0.152  # Half of the length and of the width.
PIC_W, PIC_H = 512, 1024


def outline(k, tip=2.3):
    """Half of the width at a place from -1 to 1. The middle is narrower, so that the edge cuts a bow into the snow."""
    k = np.abs(k)
    waist = 0.86 + 0.14 * np.clip(k / 0.72, 0, 1) ** 2
    end = np.clip((k - 0.72) / 0.28, 0, 1)
    return WIDE * waist * np.maximum(1 - end ** tip, 0) ** (1 / tip)


def rise(k):
    return 0.115 * np.clip((np.abs(k) - 0.70) / 0.30, 0, 1) ** 1.8


def spot(a, b, base):
    """The point of the picture for a place on the board: a goes across, b along, both in metres."""
    x = (0.75 if base else 0.25) + a / WIDE * 0.235
    return np.stack([x, 0.4975 - b / LONG * 0.488], -1)


def board(m, tip, trim):
    steel = rgb(0xC9D4E0)
    for near, n in ((True, 30), (False, 10)):
        t = np.linspace(-1, 1, n + 1)
        t = np.sign(t) * (1 - (1 - np.abs(t)) ** 1.25)
        w = np.maximum(outline(t, tip), 0.004)
        w[0], w[-1] = 0.03, 0.03
        u = rise(t)
        s = t * LONG
        across = [-1.0, 0.0, 1.0] if near else [-1.0, 1.0]
        top = np.stack([np.stack([s, 0.030 + u - 0.003 * abs(q), q * w * 0.985], -1) for q in across], 1)
        low = np.stack([np.stack([s, 0.0 + u + 0.004 * abs(q), q * w * 0.97], -1) for q in across[::-1]], 1)
        for rows, base in ((top, False), (low, True)):
            before = len(m.near.p) if near else len(m.small.p)
            m.sheet("board", rows, V(1, 1, 1), "board", near, not near, light=0.55)
            skin = m.near if near else m.small
            q = skin.p[before]
            skin.uv[before] = spot(q[:, 2] * (-1 if base else 1), q[:, 0], base)
            good = V(0, -1 if base else 1, 0)
            if (skin.n[before] @ good).mean() < 0:
                skin.f[before], skin.n[before] = skin.f[before][:, ::-1], -skin.n[before]
        # The side: a dark core and an edge of steel that shines.
        for q in (-1, 1):
            rows = np.stack([np.stack([s, 0.027 + u, q * w * 0.985], -1), np.stack([s, 0.013 + u, q * w * 1.02], -1), np.stack([s, 0.004 + u, q * w * 0.97], -1)], 1)
            if not near:
                rows = rows[:, ::2]
            c = np.array([trim, steel, steel])[: rows.shape[1]]
            if q < 0:
                rows, c = rows[:, ::-1], c[::-1]
            m.sheet("board", rows, c[None], "board", near, not near, light=0.4)
            skin = m.near if near else m.small
            if (skin.n[-1][:, 2] * q).mean() < 0:
                skin.f[-1], skin.n[-1] = skin.f[-1][:, ::-1], -skin.n[-1]
        # The short edge at the nose and at the tail.
        for i, way in ((0, -1), (-1, 1)):
            a = w[i] * 0.985
            rows = np.array([[(s[i] + way * d, h + u[i], q * a) for q in (-1, 1)] for h, d in (((0.030, 0), (0.014, 0.004), (0.004, 0)) if near else ((0.030, 0), (0.004, 0)))])
            m.sheet("board", rows, np.array([trim, steel, steel])[:len(rows), None], "board", near, not near, light=0.4, out=(s[i] - way * 0.1, 0.02 + u[i], 0))


class Canvas:
    """A picture in metres: x goes across from -WIDE to WIDE, and y along from -LONG to LONG. The nose is at y = LONG."""

    def __init__(s, w=PIC_W // 2, h=PIC_H):
        x = (np.arange(w) + 0.5) / w
        y = (np.arange(h) + 0.5) / h
        s.x = np.broadcast_to((x - 0.5) / 0.47 * WIDE, (h, w))
        s.y = np.broadcast_to(((0.4975 - y) / 0.488 * LONG)[:, None], (h, w))
        s.c = np.zeros((h, w, 3))
        s.one = 2 * LONG / h

    def fill(s, c):
        s.c[:] = c
        return s

    def paint(s, d, c, much=1.0, soft=1.0):
        """Paint where d is below 0. d is a distance in metres."""
        s.c = mix(s.c, np.asarray(c, float), np.clip(0.5 - d / (s.one * soft), 0, 1) * much)
        return s

    def at(s, x, y, turn=0.0, size=1.0):
        a, b = s.x - x, s.y - y
        k, q = math.cos(turn), math.sin(turn)
        return (a * k + b * q) / size, (-a * q + b * k) / size


def disc(x, y, r):
    return np.hypot(x, y) - r


def egg(x, y, a, b):
    k = np.hypot(x / a, y / b)
    return (k - 1) * min(a, b)


def poly(x, y, pts):
    """The distance to a shape with corners."""
    pts = np.array(pts, float)
    best = np.full(np.shape(x), 9.0)
    odd = np.zeros(np.shape(x), bool)
    for (ax, ay), (bx, by) in zip(pts, np.roll(pts, -1, 0)):
        dx, dy = bx - ax, by - ay
        t = np.clip(((x - ax) * dx + (y - ay) * dy) / max(dx * dx + dy * dy, 1e-12), 0, 1)
        best = np.minimum(best, np.hypot(x - ax - t * dx, y - ay - t * dy))
        odd ^= ((ay > y) != (by > y)) & (x < (bx - ax) * (y - ay) / (by - ay + 1e-12) + ax)
    return np.where(odd, -best, best)


def line(x, y, pts, wide):
    best = np.full(np.shape(x), 9.0)
    for i, ((ax, ay), (bx, by)) in enumerate(zip(pts[:-1], pts[1:])):
        dx, dy = bx - ax, by - ay
        t = np.clip(((x - ax) * dx + (y - ay) * dy) / max(dx * dx + dy * dy, 1e-12), 0, 1)
        w = wide if np.ndim(wide) == 0 else wide[i] + (wide[i + 1] - wide[i]) * t
        best = np.minimum(best, np.hypot(x - ax - t * dx, y - ay - t * dy) - w)
    return best


def star(x, y, n, r1, r2, turn=0.0):
    a = [turn + i * PI / n for i in range(2 * n)]
    return poly(x, y, [(math.sin(k) * (r1 if i % 2 == 0 else r2), math.cos(k) * (r1 if i % 2 == 0 else r2)) for i, k in enumerate(a)])


def spiral(x, y, step, turns, wide, start=0.0):
    """A band that turns around a point and gets wider to the outside."""
    r, a = np.hypot(x, y), np.arctan2(y, x) + start
    k = np.round(r / step - a / (2 * PI))
    at = k + a / (2 * PI)
    mid = at * step
    d = np.abs(r - mid) - wide * np.clip(at / turns, 0.25, 1.2)
    return np.where((at < 0.0) | (at > turns), 1.0, d)


def framed(c, tip, edge, inner):
    """A line along the edge of the board, and soft brush marks over all of it."""
    k = np.clip(c.y / LONG, -1, 1)
    d = np.abs(c.x) - outline(k, tip)
    c.paint(-(d + 0.013), edge).paint(np.abs(d + 0.019) - 0.0022, inner)
    p = np.stack([c.x, c.y * 0.12, 0 * c.x], -1)
    c.c = c.c * (0.93 + 0.10 * noise(p, 0.022, 3) + 0.04 * noise(p, 0.006, 8))[..., None]
    return c


def art_juno():
    """Sparks from a flint."""
    red, sun, cream, ink, hot = rgb(0xE8412E), rgb(0xFFC52E), rgb(0xFFF0CE), rgb(0x2A2438), rgb(0xFF8A24)
    c = Canvas().fill(sun)
    c.c = mix(c.c, hot, ramp(0.25, -0.75, c.y))
    bolt = [(-0.10, 0.60), (0.075, 0.66), (0.018, 0.30), (0.105, 0.34), (-0.010, -0.06), (0.080, -0.02), (-0.045, -0.70), (-0.015, -0.24), (-0.100, -0.28), (-0.050, 0.10), (-0.115, 0.06)]
    d = poly(c.x, c.y, bolt)
    c.paint(d - 0.016, cream).paint(d, red).paint(d + 0.018, mix(red, sun, 0.35))
    for x, y, r in ((0.085, 0.48, 0.030), (-0.095, 0.40, 0.022), (0.095, 0.12, 0.020), (-0.085, -0.42, 0.030), (0.080, -0.30, 0.018), (0.060, -0.52, 0.024), (-0.02, 0.74, 0.030)):
        c.paint(star(c.x - x, c.y - y, 4, r * 1.35, r * 0.40), ink).paint(star(c.x - x, c.y - y, 4, r * 0.85, r * 0.26), cream)
    a = Canvas().fill(red)
    x, y = a.at(0, -0.12)
    a.c = mix(a.c, rgb(0x9C1F2E), ramp(0.25, 0.85, np.abs(y)))
    ang, r = np.arctan2(x, y), np.hypot(x, y)
    for i in range(18):
        w = 0.055 + 0.05 * (i % 2)
        k = np.abs((ang - i * 2 * PI / 18 + PI) % (2 * PI) - PI)
        long = 0.62 if i % 2 == 0 else 0.36
        a.paint(np.maximum((k - w * (1 - r / long)) * np.maximum(r, 0.02), r - long), sun if i % 2 == 0 else hot)
    a.paint(star(x, y, 7, 0.125, 0.070, 0.2), cream).paint(star(x, y, 7, 0.090, 0.050, 0.2), ink).paint(star(x, y, 4, 0.052, 0.016, 0.2), sun)
    for x0, y0, r in ((0.05, 0.62, 0.040), (-0.055, 0.50, 0.026), (0.03, -0.70, 0.034), (-0.05, -0.58, 0.022)):
        a.paint(star(a.x - x0, a.y - y0, 4, r * 1.3, r * 0.36), cream)
    return framed(c, 2.3, red, cream), framed(a, 2.3, sun, ink)


def paw(c, x, y, size, colour, turn=0.0):
    p, q = c.at(x, y, turn, size)
    c.paint(np.minimum(egg(p, q + 0.018, 0.040, 0.032), np.minimum(disc(np.abs(p) - 0.022, q + 0.030, 0.024), 1.0)) * size, colour)
    for px, py, r in ((0.050, 0.014, 0.0155), (0.020, 0.040, 0.0170)):
        c.paint(egg(np.abs(p) - px, q - py, r * 0.86, r * 1.18) * size, colour)


def art_taro():
    """A cat that is as long as the board, and its face below."""
    pink, teal, cream, plum = rgb(0xE23A8C), rgb(0x18A999), rgb(0xFFF3DC), rgb(0x3A2C5A)
    c = Canvas().fill(pink)
    c.c = mix(c.c, rgb(0xA82378), ramp(0.1, -0.85, c.y))
    # The cat: it stretches from the nose to the tail.
    body = line(c.x, c.y, [(0.0, 0.46), (0.018, 0.25), (-0.012, 0.0), (0.012, -0.22), (0.0, -0.36)], [0.060, 0.070, 0.078, 0.072, 0.050])
    tail = line(c.x, c.y, [(0.0, -0.36), (-0.060, -0.46), (-0.050, -0.56), (0.030, -0.62), (0.052, -0.70), (0.010, -0.755)], [0.026, 0.024, 0.022, 0.020, 0.017, 0.012])
    head = egg(c.x, c.y - 0.56, 0.098, 0.082)
    ears = poly(np.abs(c.x), c.y, [(0.022, 0.62), (0.072, 0.735), (0.100, 0.57)])
    legs = np.minimum(line(np.abs(c.x), c.y, [(0.05, 0.34), (0.105, 0.42), (0.108, 0.47)], [0.026, 0.021, 0.020]), line(np.abs(c.x), c.y, [(0.05, -0.28), (0.106, -0.34), (0.108, -0.40)], [0.028, 0.022, 0.020]))
    cat = np.minimum.reduce([body, tail, head, ears, legs])
    c.paint(cat - 0.010, plum).paint(cat, cream)
    for y in np.arange(-0.70, 0.42, 0.075):
        k = np.abs(c.y - y - 0.35 * np.abs(c.x)) - 0.013 * np.clip(np.abs(c.x + 0.0) / 0.05, 0.1, 1)
        c.paint(np.maximum(k, np.maximum(cat + 0.004, 0.012 - np.abs(c.x))), teal)
    c.paint(poly(np.abs(c.x), c.y, [(0.040, 0.63), (0.069, 0.705), (0.085, 0.60)]), pink)
    x, y = np.abs(c.x), c.y
    c.paint(egg(x - 0.040, y - 0.565, 0.024, 0.017), teal).paint(egg(x - 0.040, y - 0.565, 0.006, 0.016), plum)
    c.paint(poly(x, y, [(-0.012, 0.534), (0.012, 0.534), (0.0, 0.520)]), pink)
    c.paint(line(x, y, [(0.0, 0.520), (0.014, 0.507), (0.028, 0.512)], 0.0028), plum)
    for k in (0.012, -0.010):
        c.paint(line(x, y, [(0.045, 0.530 + k * 0.3), (0.092, 0.526 + k * 1.4)], 0.0018), plum)
    a = Canvas().fill(teal)
    a.c = mix(a.c, rgb(0x0C6E78), ramp(0.2, 0.8, np.abs(a.y)))
    # The face, wide over the board: it looks to the side, so one can read it when the board lies across.
    x, y = np.abs(a.y), a.x
    face_ = egg(x, y + 0.018, 0.225, 0.104)
    ear = poly(x, y, [(0.055, 0.050), (0.165, 0.142), (0.215, 0.000)])
    d = np.minimum(face_, ear)
    a.paint(d - 0.010, plum).paint(d, cream).paint(poly(x, y, [(0.105, 0.066), (0.158, 0.118), (0.188, 0.040)]), pink)
    a.paint(egg(x - 0.095, y + 0.004, 0.052, 0.036), plum).paint(egg(x - 0.095, y + 0.004, 0.045, 0.030), rgb(0xFFD23C)).paint(egg(x - 0.095, y + 0.004, 0.011, 0.029), plum).paint(disc(x - 0.108, y - 0.010, 0.007), cream)
    a.paint(poly(x, y, [(-0.022, -0.040), (0.022, -0.040), (0.0, -0.062)]), pink)
    a.paint(line(x, y, [(0.0, -0.060), (0.024, -0.082), (0.052, -0.070)], 0.0045), plum)
    for k in (0.0, 0.020):
        a.paint(line(x, y, [(0.120, -0.048 - k), (0.275, -0.040 - k * 2.2)], 0.0030), plum)
    for px, py in ((0.045, 0.72), (-0.050, 0.60), (0.050, 0.47), (-0.045, 0.36), (0.045, -0.36), (-0.050, -0.48), (0.050, -0.60), (-0.040, -0.72)):
        paw(a, px, py, 0.80, pink, 0.0)
    return framed(c, 1.9, teal, cream), framed(a, 1.9, pink, cream)


def art_wren():
    """Feathers on top, a bird that flies on the base."""
    night, yellow, cyan, blue = rgb(0x1E2450), rgb(0xFFD23C), rgb(0x40E0FF), rgb(0x3A62D8)
    c = Canvas().fill(night)
    for i in range(15):
        y0 = 0.74 - i * 0.108
        for k in (1, -1):
            # Each feather goes from the middle to the edge, and back to the tail.
            x, y = c.at(0.0, y0, 0.0)
            q = np.stack([x * k, y], -1)
            way = np.array([0.50, -0.866])
            t = q @ way / 0.205
            s = q @ np.array([0.866, 0.50])
            w = 0.040 * np.sqrt(np.clip(np.sin(PI * np.clip(t, 0, 1) ** 0.75), 0, 1))
            d = np.where((t > 0) & (t < 1), np.abs(s) - w, 1.0)
            tone = mix(blue, cyan, 0.15 + 0.60 * (i % 2))
            c.paint(d - 0.006, night).paint(d, tone).paint(np.where(t > 0.66, d, 1.0), yellow).paint(np.where((t > 0.02) & (t < 0.9), np.abs(s) - 0.0020, 1.0), night)
    c.paint(np.abs(c.x) - 0.006, yellow)
    a = Canvas().fill(cyan)
    a.c = mix(a.c, rgb(0x2C7BE8), ramp(-0.75, 0.75, a.y))
    a.paint(disc(a.x + 0.02, a.y - 0.02, 0.125), rgb(0xFFF1C0)).paint(disc(a.x + 0.02, a.y - 0.02, 0.105), yellow)
    # The wings go along the board, and the body across.
    x, y = np.abs(a.y), a.x
    wing = [(0.0, 0.030), (0.10, 0.075), (0.26, 0.092), (0.44, 0.060), (0.60, 0.010), (0.52, 0.018), (0.55, -0.028), (0.45, -0.008), (0.46, -0.060), (0.36, -0.030), (0.35, -0.080), (0.26, -0.044), (0.24, -0.088), (0.17, -0.048), (0.08, -0.040), (0.0, -0.060)]
    a.paint(poly(x, y, wing) - 0.007, rgb(0xFFF1C0)).paint(poly(x, y, wing), night)
    a.paint(poly(x, y, [(0.05, 0.030), (0.26, 0.068), (0.42, 0.042), (0.26, 0.044), (0.06, 0.008)]), blue)
    tail = poly(x, y, [(-0.03, 0.0), (0.03, 0.0), (0.060, -0.128), (0.0, -0.098)])
    head = np.minimum(egg(x, y - 0.050, 0.034, 0.042), poly(x, y, [(-0.013, 0.082), (0.013, 0.082), (0.0, 0.120)]))
    a.paint(np.minimum(tail, head) - 0.006, rgb(0xFFF1C0)).paint(np.minimum(tail, head), night).paint(poly(x, y, [(-0.012, 0.086), (0.012, 0.086), (0.0, 0.118)]), rgb(0xFF8A24)).paint(disc(x - 0.013, y - 0.064, 0.0055), yellow)
    return framed(c, 2.0, yellow, cyan), framed(a, 2.0, night, yellow)


def art_mads():
    """Arrows for one direction."""
    green, orange, brown, pale = rgb(0x58B848), rgb(0xF08A24), rgb(0x2E2218), rgb(0xFFF0CE)
    c = Canvas().fill(green)
    c.c = mix(c.c, rgb(0x2E7E4C), ramp(0.3, -0.8, c.y))
    for i, y0 in enumerate(np.arange(0.64, -0.80, -0.148)):
        k = c.y - y0 + 1.05 * np.abs(c.x)
        w = 0.060 - 0.0045 * i
        c.paint((np.abs(k) - w) * 0.69, brown if i % 2 else orange).paint((np.abs(k - w * 0.52) - 0.006) * 0.69, pale)
    c.paint(np.abs(np.abs(c.x) - 0.030) - 0.0035, pale).paint(np.abs(c.x) - 0.014, brown)
    a = Canvas().fill(orange)
    a.c = mix(a.c, rgb(0xC2481C), ramp(-0.1, -0.85, a.y))
    x = np.abs(a.x)
    arrow = poly(x, a.y, [(-0.01, 0.70), (0.118, 0.36), (0.058, 0.36), (0.034, -0.52), (-0.01, -0.52)])
    a.paint(arrow - 0.012, pale).paint(arrow, brown)
    a.paint(poly(x, a.y, [(-0.01, 0.60), (0.072, 0.40), (0.030, 0.40), (0.014, -0.30), (-0.01, -0.30)]), rgb(0x90F060))
    for i in range(5):
        y0 = 0.16 - i * 0.17
        a.paint(np.maximum(np.abs(a.y - y0 + 1.3 * x) - 0.026, 0.066 - x), brown if i % 2 else pale)
    return framed(c, 3.0, brown, orange), framed(a, 3.0, brown, pale)


def art_pilar():
    """Spirals without an end."""
    violet, lime, white, ink = rgb(0x8C44C8), rgb(0xB8F04A), rgb(0xF7F3FF), rgb(0x2B2450)
    c = Canvas().fill(white)
    for x0, y0, step, turns, col, start in ((0.0, 0.52, 0.046, 3.6, violet, 0.4), (0.0, 0.0, 0.040, 3.4, rgb(0x5FC22E), 2.0), (0.0, -0.52, 0.046, 3.6, violet, 1.2), (0.085, 0.27, 0.030, 2.0, ink, 0.0), (-0.085, 0.24, 0.022, 2.0, lime, 0.9), (-0.085, -0.27, 0.030, 2.0, ink, 3.0), (0.090, -0.24, 0.022, 2.0, lime, 1.7)):
        d = spiral(c.x - x0, c.y - y0, step, turns, step * 0.30, start)
        c.paint(d, col)
    a = Canvas().fill(violet)
    r = np.hypot(a.x, a.y)
    ang = np.arctan2(a.y, a.x)
    # Arms like those of a galaxy, over the whole board.
    k = (ang * 5 / (2 * PI) - 2.3 * np.log(r + 0.05)) % 1.0
    a.paint((np.abs(k - 0.5) - 0.25) * (r + 0.03) * 0.9, lime)
    k2 = (ang * 5 / (2 * PI) - 2.3 * np.log(r + 0.05) + 0.5) % 1.0
    a.paint((np.abs(k2 - 0.5) - 0.045) * (r + 0.03) * 0.9, white)
    a.c = mix(a.c, ink, ramp(0.45, 0.95, r) * 0.55)
    a.paint(disc(a.x, a.y, 0.060), ink).paint(disc(a.x, a.y, 0.046), white)
    a.paint(spiral(a.x, a.y, 0.020, 2.1, 0.0062, 1.0), violet)
    return framed(c, 2.0, violet, lime), framed(a, 2.0, ink, lime)


def art_bo():
    """Mountains, and the paw of a bear."""
    blue, red, white, deep = rgb(0x3AA0FF), rgb(0xD8342E), rgb(0xFBF6EA), rgb(0x1E3F7C)
    c = Canvas().fill(blue)
    c.c = mix(rgb(0xBFE6FF), c.c, ramp(-0.25, 0.65, c.y))
    c.paint(disc(c.x - 0.045, c.y - 0.50, 0.066), white).paint(disc(c.x - 0.045, c.y - 0.50, 0.056), red)
    for top, side, tone in ((0.34, 0.045, rgb(0x5B8FD0)), (0.12, -0.050, rgb(0x3565AE)), (-0.14, 0.040, deep)):
        peak = np.maximum(c.y - top + 2.3 * np.abs(c.x - side), -9)
        peak2 = c.y - top + 0.10 + 1.9 * np.abs(c.x + side * 1.8)
        d = np.minimum(peak, peak2) * 0.40
        c.paint(d, tone)
        zig = 0.028 * np.abs(((c.x * 26) % 2) - 1)
        c.paint(np.maximum(d, (top - 0.085 - zig - c.y)), white)
    for i, y0 in enumerate((-0.36, -0.50, -0.64)):
        zig = 0.034 * np.abs(((c.x * 19 + 0.5 * i) % 2) - 1)
        c.paint(c.y - y0 - zig, (red, white, red)[i])
    a = Canvas().fill(white)
    a.c = mix(a.c, rgb(0xC9DBF2), ramp(0.2, 0.85, np.abs(a.y)))
    # The paw: a large pad, five toes, and claws.
    x, y = a.x, a.y
    pad = np.minimum(egg(x, y + 0.045, 0.112, 0.105), egg(np.abs(x) - 0.052, y + 0.115, 0.058, 0.060))
    a.paint(pad, red)
    for px, py, r in ((-0.104, 0.095, 0.026), (-0.056, 0.145, 0.030), (0.0, 0.165, 0.032), (0.056, 0.145, 0.030), (0.104, 0.095, 0.026)):
        a.paint(egg(x - px, y - py, r, r * 1.30), red)
        a.paint(poly(x - px * 1.06, y - py - 0.052 - r * 0.3, [(-0.011, 0.0), (0.011, 0.0), (0.0, 0.050)]), deep)
    for s in (1, -1):
        zig = 0.036 * np.abs(((a.x * 19) % 2) - 1)
        a.paint(np.abs(a.y * s - 0.46 - zig) - 0.018, blue).paint(np.abs(a.y * s - 0.54 - zig) - 0.018, red).paint(-(a.y * s - 0.60 - zig), deep)
    return framed(c, 2.5, red, white), framed(a, 2.5, blue, deep)


def picture_of(top, base):
    pic = np.concatenate([top.c, base.c], 1)
    # The last rows are white, for the clothes.
    out = np.round(np.clip(pic, 0, 1) * 255).astype(np.uint8)
    out[-6:] = 255
    small = np.round(np.clip(pic, 0, 1).reshape(PIC_H // 8, 8, PIC_W // 8, 8, 3).mean((1, 3)) * 255).astype(np.uint8)
    small[-1:] = 255
    return out, small


def bindings(m, dark, strap, boot, size=1.0):
    """What holds the boots: a plate, a high back and two straps."""
    b = m.b
    c, yaw = b.at["foot.L"], 0.20
    front = V(math.sin(yaw), 0, math.cos(yaw))
    side = V(math.cos(yaw), 0, -math.sin(yaw))
    o = V(c[0], 0, c[2] + 0.045)

    def place(a, u, f):
        return o + side * a + V(0, u, 0) + front * f
    # The plate under the boot.
    ring = [(-0.062, -0.115), (0.062, -0.115), (0.07, 0.03), (0.055, 0.125), (-0.055, 0.125), (-0.07, 0.03)]
    rows = np.array([[place(a * 1.12, 0.026, f * 1.05) for a, f in ring], [place(a, 0.050, f) for a, f in ring], [place(0, 0.050, 0) for _ in ring]])
    m.sheet("binding", rows, np.array([dark * 0.8, dark * 1.3, dark])[:, None], lambda q, _: b.only(q, "board"), small=False, round_=True, both=True, out=place(0, -0.2, 0))
    # The high back: a shell behind the leg.
    a = np.linspace(-1.15, 1.15, 6)
    rows = np.array([[place(math.sin(t) * r * size * 0.98, u - 0.05 * (1 - math.cos(t)) * k, -0.068 - lean - math.cos(t) * r * size * 0.95) for t in a] for u, r, lean, k in ((0.045, 0.080, 0.0, 0), (0.115, 0.083, 0.004, 0), (0.185, 0.086, 0.003, 0.5), (0.240, 0.082, 0.0, 1.2))])
    tones = np.array([dark, dark * 1.25, strap, strap * 1.1])[:, None]
    m.sheet("binding", rows, tones, lambda q, _: b.only(q, "board"), small=False, both=True, back=True, thick=0.010, out=place(0, 0.15, -0.04))
    # The straps go over the boot, from one side of the plate to the other one.
    for u, f, lean, wide in ((0.135, 0.005, 0.75, 0.021), (0.062, 0.085, 0.25, 0.017)):
        t = np.linspace(-0.25, PI + 0.25, 8)
        mid = place(0, u, f)
        up = unit(V(0, 1, 0) + front * lean)
        pts = np.array([mid + side * math.cos(x) * 0.17 + up * math.sin(x) * 0.17 for x in t])
        m.strap("binding", (pts, mid - pts), front - V(0, 1, 0) * lean * 0.8, boot, wide, 0.009, strap, lambda q, _: b.only(q, "board"), both=True, edge=dark)


# ---------------------------------------------------------------- parts that more than one rider has

def shaft(b, p, size=1.0, more=0.0):
    """The upper part of a boot. The trousers go around it."""
    c, yaw = b.at["foot.L"], 0.20
    F = V(math.sin(yaw), 0, math.cos(yaw))
    o = V(c[0], 0, c[2])
    return cap(p, o + V(0, 0.12, 0) - F * 0.030, o + V(0, 0.255, 0) - F * 0.004, 0.064 * size + more, 0.064 * size + more)


def boots(m, c, sole, mark, legs, faces=180, small=26, size=1.0):
    at = m.b.at["foot.L"]
    yaw = 0.20
    A = axes_of((math.sin(yaw), 0, math.cos(yaw)))
    o = V(at[0], 0, at[2])
    F, S = A[2], A[0]

    def place(a, u, f):
        return o + S * a + V(0, u, 0) + F * f

    def fn(p):
        heel = cap(p, place(0, 0.115, -0.035), place(0, 0.105, 0.075), 0.068 * size, 0.060 * size)
        toe = ell(p, place(0, 0.092, 0.125), V(0.068, 0.052, 0.072) * size, A)
        leg = shaft(m.b, p, size)
        tongue = cap(p, place(0, 0.15, 0.050), place(0, 0.275, 0.044), 0.038, 0.036)
        d = smin(0.012, heel, toe, leg, tongue)
        # The top layer has a step where the laces start, and the sole stands out a little.
        d = smax(0.008, d, 0.052 - p[:, 1])
        low = box(p, place(0, 0.060, 0.038), (0.070 * size, 0.018, 0.158 * size), 0.017, A)
        return np.minimum(d, low)
    m.soft("boots", fn, place(-0.13, 0.03, -0.16) - 0.03, place(0.13, 0.37, 0.24) + V(0.05, 0.03, 0.03), faces, c, [
        (lambda p: 0.079 - p[:, 1], sole),
        (lambda p: np.minimum(np.minimum(p[:, 1] - 0.080, 0.112 - p[:, 1]), (p - o) @ F - 0.075), mark),
        (lambda p: np.minimum(0.022 - np.abs((p - o) @ S), np.minimum((p - o) @ F - 0.03, p[:, 1] - 0.15)), mix(c, mark, 0.35)),
    ], w=lambda q, side: boot_weights(m.b, q, side), small=small, both=True, cell=0.0085, ridge=0.8, hide=lambda p: legs(p) + 0.012, small_zones=[(lambda p: 0.079 - p[:, 1], sole)])
    # The small model has no bindings, so its soles go down to the board.
    for q in m.small.p[-2:]:
        q[:, 1] -= (q[:, 1].min() - 0.030) * ramp(0.13, 0.07, q[:, 1])
    return fn


def boot_weights(b, q, side):
    w = b.zero(q)
    k = ramp(0.17, 0.27, q[:, 1])
    w[:, b.names.index(f"foot.{side}")] = 1 - k
    w[:, b.names.index(f"shin.{side}")] = k
    return w


def gloves(m, c, cuff, palm, faces=170, small=20, size=1.0, fat=1.0, wrist=0.066):
    b = m.b
    a, h = b.at["fore.L"], b.at["hand.L"]
    d = unit(h - a)
    # The thumb looks to the front, and the back of the hand to the outer side.
    front = unit(V(0, 0, 1) - d * d[2])
    out = unit(np.cross(front, d))
    if out[0] < 0:
        out = -out

    def place(x, f, o):
        return h + (d * x + front * f + out * o) * size
    A = np.stack([out, front, d])

    def fn(p):
        hand = ell(p, place(0.055, 0.004, 0.004), V(0.040 * fat, 0.052, 0.062) * size, A)
        # The fingers bend to the inner side.
        fingers = cap(p, place(0.085, 0.004, 0.002), place(0.130, 0.004, -0.028), 0.043 * size, 0.036 * size, flat=(out * 1.0, 0.86))
        thumb = cap(p, place(0.035, 0.040, -0.008), place(0.085, 0.066, -0.020), 0.022 * size, 0.018 * size)
        ring = smax(0.006, cap(p, place(-0.110, 0, 0), place(-0.005, 0, 0), wrist * 1.10, wrist * 0.86), -0.066 - (p - h) @ d)
        return smin(0.010, smin(0.008, hand, fingers), thumb, ring)
    zones = [(lambda p: -0.012 - (p - h) @ d, cuff)]
    if palm is not None:
        zones.append((lambda p: np.minimum((p - h) @ d - 0.030 * size, -0.012 * size - (p - h) @ out - 0.10 * ((p - h) @ d)), palm))

    def weights(q, side):
        w = b.zero(q)
        at, way = b.at[f"hand.{side}"], unit(b.at[f"hand.{side}"] - b.at[f"fore.{side}"])
        k = ramp(-0.03, 0.02, (q - at) @ way)
        w[:, b.names.index(f"fore.{side}")] = 1 - k
        w[:, b.names.index(f"hand.{side}")] = k
        return w
    m.soft("gloves", fn, h - 0.16, h + 0.20, faces, c, zones, w=weights, small=small, both=True, cell=0.0075, small_zones=zones[:1])
    return fn


HEAD = V(0, 1.512, 0.012)
K = 1.16  # The heads are larger than in life, so that one sees a face from far away.


def head_at(s, u, f):
    return HEAD + V(s, u, f) * K


def face(m, skin, lips, small=60, faces=330, grin=0.35, jaw=1.0, blush=0.16, hide=None, nose=1.0, flat=False, top=None):
    """A head with a face. `top` is the colour of the hair above the goggles."""
    def fn(p):
        skull = ell(p, head_at(0, 0.018, -0.004), V(0.096, 0.112, 0.110) * K)
        chin = ell(p, head_at(0, -0.058, 0.040), V(0.062 * jaw, 0.056, 0.058) * K)
        cheeks = ell(p, head_at(0, -0.022, 0.050), V(0.078, 0.050, 0.055) * K)
        d = smin(0.022, skull, chin, cheeks)
        bridge = cap(p, head_at(0, 0.022, 0.104), head_at(0, -0.022, 0.128 + 0.004 * nose), 0.012 * K, 0.0185 * K * nose)
        neck = cap(p, V(0, 1.27, -0.012), head_at(0, -0.05, -0.012), 0.062, 0.060)
        return smin(0.014, d, neck) if flat else smin(0.014, smin(0.009, d, bridge), neck)

    def tone(p, n, c):
        q = (p - HEAD) / K
        red = np.exp(-(((np.abs(q[:, 0]) - 0.052) / 0.030) ** 2 + ((q[:, 1] + 0.028) / 0.024) ** 2)) * ramp(0.02, 0.06, q[:, 2])
        tip = np.exp(-((q[:, 0] / 0.02) ** 2 + ((q[:, 1] + 0.02) / 0.02) ** 2)) * ramp(0.10, 0.12, q[:, 2])
        c = mix(c, c * V(1.06, 0.74, 0.70), (red + tip * 0.8) * blush * 3)
        return c * (1 - 0.18 * ramp(-0.075, -0.115, q[:, 1]))[:, None]
    m.soft("face", fn, HEAD - V(0.17, 0.27, 0.17), HEAD + V(0.17, 0.19, 0.20), faces, skin, [] if top is None else [(lambda p: (p - HEAD)[:, 1] / K - 0.060 - 0.9 * np.abs(p[:, 0]) ** 1.5, top)], w=lambda p: neck_weights(m.b, p), small=small, cell=0.0085, hide=hide, tone=tone, ridge=0.5)
    if lips is not None:
        t = np.linspace(-1, 1, 7)
        rows = []
        for k in (1, 0, -1):
            q = np.stack([t * 0.034, -0.062 + grin * 0.030 * t ** 2 + 0.0085 * k * (1 - t ** 2) - 0.004 * grin + 0.002 * (1 - np.abs(t)) * (k > 0), 0 * t + 0.2], -1) * K + HEAD
            rows.append(land(fn, q, np.broadcast_to(V(0, 0, -1.0), q.shape), 0.3) + V(0, 0, 0.0022))
        c = np.array([lips * 0.55, lips * 0.45, lips * 1.05])[:, None]
        m.sheet("face", np.stack(rows), c, "head", out=HEAD, light=0.3, ghost=True)
    return fn


def neck_weights(b, p):
    w = b.zero(p)
    k = ramp(1.30, 1.42, p[:, 1])
    w[:, 4], w[:, 5] = 1 - k, k
    return w


def goggles(m, glass, frame, lift=0.0, size=1.0, out=0.0, small=True, tall=1.0, notch=0.36):
    """Goggles that go around the face, with a bright bow of the sky in the glass."""
    n = 22
    a = np.arange(n) / n * 2 * PI
    x = np.sign(np.cos(a)) * np.abs(np.cos(a)) ** 0.62
    y = np.sign(np.sin(a)) * np.abs(np.sin(a)) ** 0.70
    y = y + notch * np.exp(-(x / 0.26) ** 2) * (y < 0)

    def on(k, far):
        """A loop around the glass: k is its size, and far how much it stands out."""
        t = x * k * 0.98 * size
        h = 0.021 + lift + y * k * 0.0445 * size * tall * (1 - 0.10 * x * x)
        r = far + out
        return np.stack([np.sin(t) * (0.103 + r), h, np.cos(t) * (0.121 + r) - 0.002 - 0.10 * np.maximum(h - 0.03, 0) + 0.0], -1) * K + HEAD
    dark = frame * 0.62
    m.sheet("goggles", np.stack([on(1.27, -0.022), on(1.24, 0.004), on(1.12, 0.017), on(1.0, 0.013), on(0.985, 0.006)]), np.array([dark, frame, mix(frame, V(1, 1, 1), 0.18), dark, dark * 0.6])[:, None], "head", round_=True, out=HEAD, light=0.5, small=False)
    far = [on(0.99, 0.0065), on(0.62, 0.0125), on(0.0, 0.0145)]
    rows = np.stack(far)
    q = (rows - HEAD) / K
    k = np.clip((q[..., 1] - lift + 0.03) / 0.10, 0, 1)
    deep = glass * V(0.42, 0.34, 0.50)
    c = mix(mix(np.broadcast_to(deep, rows.shape), glass, ramp(0.05, 0.65, k)), mix(glass, V(1, 1, 1), 0.55), ramp(0.62, 1.0, k))
    m.sheet("goggles", rows, c, "head", round_=True, out=HEAD, light=0.25, small=False)
    # Two bright strips.
    for x0, x1, w in ((-0.62, -0.38, 0.13), (-0.30, -0.18, 0.05)):
        t = np.linspace(0, 1, 4)
        for_ = []
        for side in (0, 1):
            xx = x0 + (x1 - x0) * t + w * side
            yy = -0.50 + 1.12 * t
            tt = xx * 0.98 * size
            h = 0.021 + lift + yy * 0.0445 * size * tall
            r = 0.0165 + out
            for_.append(np.stack([np.sin(tt) * (0.103 + r), h, np.cos(tt) * (0.121 + r) - 0.002 - 0.10 * np.maximum(h - 0.03, 0)], -1) * K + HEAD)
        m.sheet("goggles", np.stack(for_), mix(glass, V(1, 1, 1), 0.86), "head", out=HEAD, light=0.0, ghost=True)
    if small:
        # Far away, the glass and a frame around it are enough.
        pick = [0, 3, 5, 8, 11, 14, 16, 19]
        rows = np.stack([on(1.22, 0.004), on(1.0, 0.014), on(0.0, 0.016)])[:, pick]
        q = (rows - HEAD) / K
        k = np.clip((q[..., 1] - lift + 0.03) / 0.09, 0, 1)
        c = mix(np.broadcast_to(glass * 0.62, rows.shape), mix(glass, V(1, 1, 1), 0.45), k)
        c[0] = frame
        m.sheet("goggles", rows, c, "head", round_=True, out=HEAD, light=0.3, near=False, small=True)


# ---------------------------------------------------------------- clothes

def jacket(b, rows, legs, r=(0.086, 0.074, 0.066), sleeve=0.010, body=0.008, tubes=0.0, tube=0.085, seed=1, power=2.4, cuff=0.0, join=0.026, over=0.016):
    """The shape of a jacket: (body, arms, all). The rows go from the hem to the neck, and the hem lies over the legs."""
    where = {k: (b.at[f"arm.{n}"], b.at[f"fore.{n}"], b.at[f"hand.{n}"]) for n, k in (("L", 1), ("R", -1))}
    hem, neck = rows[0][0], rows[-1][0]

    def torso(p):
        u = p[:, 1]
        d = loft(p, rows, power)
        if legs is not None:
            d = smin(0.014, d, smax(0.010, legs(p) - over, hem - u, u - 0.93))
        if tubes:
            wave = u + 0.006 * np.sin(p[:, 0] * 9) - 0.02 * (noise(p, 0.12, seed) - 0.5)
            d = d - quilt(wave - hem, tube, tubes) * ramp(neck - 0.04, neck - 0.09, u)
        # Folds gather at the waist and run to the arms.
        k = 0.45 + 0.9 * np.exp(-((u - 0.96) / 0.10) ** 2) + 0.5 * np.exp(-((u - 1.17) / 0.06) ** 2) * ramp(0.06, 0.15, np.abs(p[:, 0]))
        return d - folds(p, u + 0.35 * np.abs(p[:, 0]) - 0.15 * p[:, 2], 0.075, body, seed) * k

    def arms(p, k):
        a, c, h = where[k]
        one, two = unit(c - a), unit(h - c)
        d = smin(0.012, cap(p, a - one * 0.02, c, r[0], r[1]), cap(p, c, h - two * 0.030, r[1], r[2]))
        x = np.where((p - c) @ unit(one + two) < 0, (p - c) @ one, (p - c) @ two)
        inner = 0.7 + 0.5 * np.clip((p[:, 2] - c[2]) / 0.06, -1, 1)
        if tubes:
            d = d - quilt(x + 0.02, tube * 0.86, tubes * 0.85)
        near = 0.55 + 0.75 * np.exp(-((x) / 0.07) ** 2) * inner + 0.6 * ramp(0.09, 0.17, x)
        d = d - folds(p, x + 0.25 * (p[:, 1] - c[1]) * k, 0.062, sleeve, seed + 3 + (k > 0)) * near
        if cuff:
            d = d - cuff * ramp(0.135, 0.145, x) * ramp(0.20, 0.19, x)
        # The end of the sleeve is flat, and it lies in the glove.
        return smax(0.004, d, (p - h) @ two + 0.036)

    def all_(p):
        return smin(join, torso(p), arms(p, 1), arms(p, -1))

    def ends(p):
        """Below 0 where the glove hides the sleeve."""
        d = []
        for _, c, h in where.values():
            two = unit(h - c)
            x = (p - h) @ two
            d.append(np.maximum(-0.046 - x, np.linalg.norm(p - h - x[:, None] * two, axis=1) - r[2] * 1.05))
        return np.minimum(*d)
    all_.ends = ends
    return torso, arms, all_


def trousers(b, r=(0.106, 0.092, 0.096), hip=(0.150, 0.122), fold=0.011, seed=5, flare=0.0, pocket=True, low=0.215, top=0.90, tight=False, stack=1.0, boot=1.0):
    where = {k: (b.at[f"thigh.{n}"], b.at[f"shin.{n}"], b.at[f"foot.{n}"]) for n, k in (("L", 1), ("R", -1))}

    def leg(p, k):
        a, c, h = where[k]
        one, two = unit(c - a), unit(h - c)
        end = c + two * ((c[1] - low) / max(-two[1], 0.1)) + V(0, 0, -0.022)
        d = smin(0.018, cap(p, a, c, r[0], r[1]), cap(p, c, end, r[1], r[2]))
        x = np.where((p - c) @ unit(one + two) < 0, (p - c) @ one, (p - c) @ two)
        if not tight:
            behind = 1.0 + 0.4 * np.clip((c[2] - p[:, 2]) / 0.07, -1, 1)
            much = 0.45 + 0.9 * np.exp(-(x / 0.08) ** 2) * behind + 1.0 * stack * ramp(0.08, 0.16, x) * ramp(0.27, 0.22, x)
            d = d - folds(p, x + 0.22 * (p[:, 0] - c[0]) * k + 0.12 * p[:, 2], 0.075, fold, seed + (k > 0)) * much
        d = smin(0.012, d, shaft(b, p if k > 0 else flip(p), boot, 0.010 if tight else 0.016))
        if pocket:
            o = a + one * 0.235 + V(k, 0, 0) * (r[0] * 0.80)
            way = unit(V(k, 0, 0) - one * (one[0] * k))
            A = np.stack([way, -one, np.cross(way, -one)])
            d = smin(0.006, d, box(p, o, (0.030, 0.062, 0.056), 0.014, A), box(p, o - one * 0.050 + way * 0.004, (0.031, 0.020, 0.060), 0.010, A))
        if flare:
            d = d - flare * ramp(0.04, 0.26, x)
        return smax(0.008, d, low - p[:, 1])

    def seat(p):
        return loft(p, [(0.70, hip[0] * 0.55, hip[1] * 0.8, -0.02), (0.76, hip[0] * 0.96, hip[1], -0.022), (0.84, hip[0], hip[1], -0.022), (top, hip[0] * 0.97, hip[1] * 0.97, -0.02)])

    def all_(p):
        return smin(0.022, seat(p), leg(p, 1), leg(p, -1))
    return leg, seat, all_


def collar(m, c, r=0.098, high=0.10, w="chest", faces=170, small=18, lean=0.25, back=0.0, inner=None, low=1.325, fold=0.004):
    """A high collar that is open at the top."""
    o = V(0, low, -0.004)

    def fn(p):
        q = p - o
        k = np.clip(q[:, 1] / high, -0.5, 1.2)
        s, f = q[:, 0], q[:, 2] - lean * q[:, 1] * 0.55
        ring = np.sqrt(s * s + (f * 0.98) ** 2)
        rr = r * (1.06 - 0.05 * k) + 0.006 * np.sin(PI * np.clip(k, 0, 1))
        top = high * (1 + 0.16 * -q[:, 2] / r) + back * ramp(0.0, -r, q[:, 2])
        d = np.abs(ring - rr + 0.013) - 0.014
        return smax(0.012, d, -0.04 - q[:, 1], q[:, 1] - top) - folds(p, q[:, 1] + 0.3 * s, 0.06, fold, 9)

    def inside(p):
        return np.minimum((r - 0.012) - np.hypot(p[:, 0], p[:, 2] + 0.004 - lean * (p[:, 1] - low) * 0.55), p[:, 1] - low)
    m.soft("collar", fn, o - V(0.17, 0.06, 0.17), o + V(0.17, 0.19, 0.19), faces, c, [(inside, inner if inner is not None else c * 0.45)], w=w, small=small, cell=0.0075, small_zones=[])
    return fn


def mop(m, c, face_fn, faces, small, long=0.0, seed=3):
    """Hair that looks out below a hat, at the sides and behind."""
    def fn(p):
        q = (p - HEAD) / K
        a = np.arctan2(q[:, 0], q[:, 2])
        lock = np.abs(np.sin(a * 5.5 + 5 * noise(p, 0.10, seed)))
        d = smin(0.02, ell(p, head_at(0, 0.004, -0.014), V(0.107, 0.112, 0.120) * K), ell(p, head_at(0, -0.060 - long * 0.5, -0.062), V(0.070, 0.060 + long, 0.055) * K))
        d = d - 0.007 * lock
        # Points at the end, and no hair on the face.
        end = -0.088 - long * 1.6 + 0.030 * lock
        return smax(0.008, d, (end - q[:, 1]) * K, (q[:, 2] - 0.022 - 0.4 * np.maximum(q[:, 1] + 0.02, 0)) * K, (q[:, 1] - 0.09) * K)
    m.soft("hair", fn, HEAD - V(0.17, 0.26 + long * 2, 0.24), HEAD + V(0.17, 0.14, 0.14), faces, c, [], w="head", small=small, cell=0.0085, hide=lambda p: np.minimum(face_fn(p) + 0.004, 0.075 * K - (p - HEAD)[:, 1]), ridge=2.0)


def zip_line(m, fn, u0, u1, c, wide=0.009, n=12, w=None, s=0.0):
    u = np.linspace(u0, u1, n)
    pts = np.stack([0 * u + s, u, 0 * u + 0.36], -1)
    m.strap("zip", (pts, np.broadcast_to(V(0, 0, -1), pts.shape)), V(1, 0, 0), fn, wide, 0.004, c, w or m.b.torso)


def fur(m, name, fn, low, high, gap, long, wide, dark, light, w, way, seed=1, keep=None, cell=0.014, curl=0.35, tone=None, soft=0.12):
    """Tufts of fur on a soft shape, for the large model only. `way` gives the direction of each tuft from its place and the normal."""
    p, f = solid(fn, low, high, cell)
    q = scatter(p, f, gap, seed, keep)
    n = slope(fn, q, 0.012)
    some = np.random.default_rng(seed + 5).random((len(q), 2))
    shift = (0.86 + 0.24 * some[:, 1])[:, None]
    m.spikes(name, q, unit(way(q, n)), n, long * (0.8 + 0.45 * some[:, 0]), wide * (0.85 + 0.3 * some[:, 1]), dark * shift, light * shift, w, curl=curl, tone=tone, soft=soft)


# ---------------------------------------------------------------- the six

def juno():
    """The all-rounder: a red jacket, much curly hair with a band, a small bag."""
    b = Body(tails=[("hair0", "head", (0, 1.50, -0.03)), ("hair1", "hair0", (0, 1.45, -0.16)), ("band0", "head", (-0.07, 1.525, -0.165)), ("band1", "band0", (-0.09, 1.525, -0.305))])
    m = Maker(b)
    red, cream, navy, black = rgb(0xE8412E), rgb(0xFFE3AE), rgb(0x2F3862), rgb(0x20222E)
    skin, hair = rgb(0xA9683F), rgb(0x2E2229)
    legs = trousers(b, seed=21)[2]
    rows = [(0.735, 0.186, 0.150, -0.018), (0.775, 0.190, 0.154, -0.018), (0.80, 0.180, 0.146, -0.018), (0.93, 0.166, 0.134, -0.016), (1.06, 0.182, 0.142, -0.010), (1.18, 0.192, 0.144, -0.008), (1.26, 0.178, 0.128, -0.010), (1.315, 0.132, 0.108, -0.010), (1.36, 0.092, 0.088, -0.006)]
    torso, arms, all_ = jacket(b, rows, legs, seed=11)
    boot = boots(m, black, cream, red, legs)
    bindings(m, black, red, boot)
    m.soft("trousers", legs, V(-0.42, 0.18, -0.22), V(0.42, 0.92, 0.26), 740, navy, [], w=b.legs, small=130, hide=lambda p: np.minimum(torso(p) + 0.03, np.minimum(boot(p), boot(flip(p))) + 0.03))

    slant = lambda p: p[:, 1] - 1.115 - 0.32 * p[:, 0]
    band = (lambda p: 0.034 - slant(p), lambda p: 0.034 + slant(p), lambda p: np.minimum(arms(p, 1), arms(p, -1)) - torso(p) + 0.03)
    wear = lambda p: b.coat(p, torso, arms)
    m.soft("jacket", all_, V(-0.62, 0.70, -0.24), V(0.62, 1.38, 0.26), 1330, red, [(lambda p: 0.790 - p[:, 1], mix(red, navy, 0.6)), (band, cream)], w=wear, small=196, hide=lambda p: np.minimum(all_.ends(p), np.maximum(legs(p) + 0.05, 0.76 - p[:, 1])), small_hide=lambda p: np.maximum(legs(p) + 0.05, 0.76 - p[:, 1]), small_zones=[(band, cream)])
    zip_line(m, all_, 0.76, 1.33, black)
    # Pockets with a flap.
    for k in (1, -1):
        m.strap("pocket", (np.stack([np.linspace(0.055, 0.135, 4) * k, np.full(4, 0.90) + np.linspace(0, 0.02, 4), np.full(4, 0.36)], -1), np.broadcast_to(V(0, 0, -1), (4, 3))), V(0, 1, 0), all_, 0.014, 0.008, red * 0.86, wear, edge=red * 0.45)
    collar(m, red, inner=rgb(0x7A1E1C))
    # A bag on the back, with two straps.
    bag = lambda p: smin(0.010, box(p, V(0, 1.105, -0.190), (0.100, 0.130, 0.050), 0.040), box(p, V(0, 1.055, -0.236), (0.072, 0.055, 0.022), 0.016), box(p, V(0, 1.215, -0.180), (0.104, 0.034, 0.062), 0.026)) - folds(p, p[:, 1], 0.09, 0.005, 3)
    m.soft("bag", bag, V(-0.16, 0.93, -0.30), V(0.16, 1.29, -0.08), 190, navy, [(lambda p: p[:, 1] - 1.178, cream)], w="chest", small=26, hide=lambda p: torso(p) + 0.01)
    t = np.radians(np.linspace(-28, 172, 11))
    ways = np.stack([0 * t, -np.sin(t), -np.cos(t)], -1)
    pts = V(0.104, 1.175, -0.010) - ways * 0.46
    m.strap("bag", (pts, ways), V(1, 0, 0), all_, 0.017, 0.010, navy * 1.25, lambda p, _: b.only(p, "chest"), both=True, edge=navy * 0.6, lift=0.003)
    face_fn = face(m, skin, rgb(0x8C3C34), grin=0.6)
    goggles(m, rgb(0xFFB020), rgb(0xFFF0D0))
    gloves(m, black, cream, None, wrist=0.083)
    # The hair: many round curls on a large shell. The band lies where the shell is narrow.
    dice = np.random.default_rng(4)
    n = 118
    i = np.arange(n) + 0.5
    y = 1 - 2 * i / n
    a = PI * (1 + 5 ** 0.5) * i
    ways = np.stack([np.sqrt(1 - y * y) * np.sin(a), y, np.sqrt(1 - y * y) * np.cos(a)], -1)
    ways = unit(ways + dice.normal(0, 0.07, (n, 3)))
    ways = ways[(ways[:, 2] < 0.42 + 0.9 * np.maximum(ways[:, 1] - 0.45, 0)) & ((ways[:, 1] > 0.40) | (ways[:, 2] < 0.12)) & (ways[:, 1] > -0.80)]
    big = V(0.158, 0.156, 0.156) * (1 + 0.34 * np.maximum(ways[:, 1:2], 0) + 0.24 * np.maximum(-ways[:, 2:], 0))
    places = head_at(0, 0.022, -0.020) + ways * big * (0.96 + 0.12 * dice.random((len(ways), 1)))
    sizes = 0.044 + 0.020 * dice.random(len(ways))

    def curls(p):
        d = np.stack([np.linalg.norm(p - q, axis=1) - r for q, r in zip(places, sizes)])
        core = ell(p, head_at(0, 0.030, -0.030), V(0.122, 0.128, 0.132) * K)
        d = smin(0.013, d.min(0), core)
        # Where the band ties the hair together.
        ring = np.abs((p - HEAD)[:, 1] - 0.052 * K - 0.25 * (p - HEAD)[:, 2])
        tied = ell(p, head_at(0, 0.030, -0.018), V(0.126, 0.130, 0.136) * K)
        d = d + (np.maximum(d, tied) - d) * np.exp(-(ring / 0.034) ** 4)
        face_hole = ell(p, head_at(0, -0.030, 0.135), V(0.108, 0.098, 0.130) * K)
        return smax(0.012, d, -face_hole)

    def hair_bones(p):
        w = b.zero(p)
        q = (p - HEAD) / K
        k = ramp(0.115, 0.22, np.linalg.norm(q - V(0, 0.02, -0.01), axis=1)) * 0.85 * (1 - np.exp(-((q[:, 1] - 0.052 - 0.25 * q[:, 2]) / 0.045) ** 2))
        low = ramp(0.03, -0.09, q[:, 1]) * ramp(-0.02, -0.10, q[:, 2])
        w[:, 5], w[:, 18], w[:, 19] = 1 - k, k * (1 - low), k * low
        return w

    def shine(p, n, c):
        return c * (0.80 + 0.55 * ramp(0.1, 0.9, n[:, 1]))[:, None] + V(0.05, 0.02, 0.02) * ramp(0.35, 0.95, n[:, 1])[:, None]
    m.soft("hair", curls, HEAD - V(0.29, 0.26, 0.31), HEAD + V(0.29, 0.38, 0.22), 680, hair, [], w=hair_bones, cell=0.0095, hide=lambda p: face_fn(p) + 0.006, tone=shine, ridge=2.0, even=1.7)

    # The small model has few curls, and each one is large, so that the form stays round and full.
    far_ways = [(0, 1, 0), (0.62, 0.80, 0.25), (-0.62, 0.80, 0.25), (0.45, 0.80, -0.55), (-0.45, 0.80, -0.55), (0, 0.72, 0.70), (0.98, 0.25, -0.05), (-0.98, 0.25, -0.05), (0.72, 0.25, -0.75), (-0.72, 0.25, -0.75), (0, 0.35, -1.05), (0.88, -0.45, -0.20), (-0.88, -0.45, -0.20), (0.50, -0.50, -0.80), (-0.50, -0.50, -0.80)]
    far_at = head_at(0, 0.030, -0.020) + np.array(far_ways) * 0.150

    def lumps(p):
        d = np.stack([np.linalg.norm(p - q, axis=1) - 0.083 for q in far_at])
        return smax(0.012, smin(0.010, d.min(0), ell(p, head_at(0, 0.030, -0.030), V(0.128, 0.134, 0.138) * K)), -ell(p, head_at(0, -0.040, 0.150), V(0.100, 0.105, 0.130) * K))
    m.soft("hair", lumps, HEAD - V(0.32, 0.30, 0.34), HEAD + V(0.32, 0.38, 0.28), 0, hair, [], w=hair_bones, small=128, cell=0.012, hide=lambda p: face_fn(p) + 0.006, tone=shine, ridge=1.6)
    head = lambda p: np.minimum(curls(p), face_fn(p))
    pts, ways = around(head_at(0, 0.060, -0.01), 0.30, 20, tilt=0.25)
    m.strap("band", (pts, ways), V(0, 1, 0.0), head, 0.021, 0.010, cream, "head", loop=True, edge=red, lift=0.006)
    pts, ways = around(head_at(0, 0.060, -0.01), 0.36, 8, tilt=0.25)
    m.strap("band", (pts, ways), V(0, 1, 0.0), lambda p: np.minimum(lumps(p), face_fn(p)), 0.026, 0.014, cream, "head", loop=True, near=False, small=True, lift=0.004)
    for off, long in ((0.0, 0.30), (0.035, 0.24)):
        t = np.linspace(0, 1, 6)
        path = V(-0.07, 1.525, -0.165) + np.stack([-0.045 * t - off, 0 * t - off * 0.4, -long * t], -1)
        m.ribbon("band", path, V(0, 1, 0.1), 0.012 + 0.018 * t, 0.003, np.array([red, cream, cream, cream, cream, red]), ["head", "band0", "band1"], small=off == 0.0)
    board(m, 2.3, cream)
    return m


def taro():
    """Turns like a cat: slim, a hat with ears, a very long scarf."""
    b = Body(hip=0.086, stand=0.255, shoulder=(0.158, 1.270, -0.005), arm=0.25, fore=0.235, tails=[
        ("ear.L", "head", (0.095, 1.640, 0.0)), ("ear.R", "head", (-0.095, 1.640, 0.0)),
        ("scarf0", "chest", (0.06, 1.365, -0.105)), ("scarf1", "scarf0", (0.06, 1.365, -0.355)), ("scarf2", "scarf1", (0.06, 1.365, -0.615)), ("scarf3", "scarf2", (0.06, 1.365, -0.875)), ("scarf4", "chest", (-0.05, 1.355, -0.105))])
    m = Maker(b)
    teal, cream, plum, pink = rgb(0x18A999), rgb(0xF7F2DE), rgb(0x4A3A6A), rgb(0xE23A8C)
    legs = trousers(b, r=(0.090, 0.074, 0.078), hip=(0.132, 0.112), fold=0.008, seed=31, pocket=False, low=0.225)[2]
    rows = [(0.785, 0.152, 0.130, -0.020), (0.82, 0.154, 0.132, -0.020), (0.845, 0.144, 0.122, -0.020), (0.95, 0.134, 0.112, -0.018), (1.08, 0.150, 0.120, -0.010), (1.18, 0.162, 0.124, -0.008), (1.255, 0.152, 0.110, -0.010), (1.315, 0.112, 0.092, -0.010), (1.36, 0.082, 0.078, -0.006)]
    torso, arms, all_ = jacket(b, rows, legs, r=(0.070, 0.060, 0.055), sleeve=0.007, body=0.006, seed=12, over=0.012)
    boot = boots(m, cream, plum, pink, legs)
    bindings(m, plum, teal, boot)
    # The knees have a patch.
    knee = b.at["shin.L"]
    patch = lambda p: 0.062 - np.linalg.norm((np.abs(p * V(1, 0, 0)) + p * V(0, 1, 1) - knee - V(0, 0.0, 0.055)) * V(1, 0.8, 1), axis=1)
    m.soft("trousers", legs, V(-0.40, 0.19, -0.20), V(0.40, 0.92, 0.24), 640, plum, [(patch, mix(plum, pink, 0.45))], w=b.legs, small=130, small_zones=[], hide=lambda p: np.minimum(torso(p) + 0.03, np.minimum(boot(p), boot(flip(p))) + 0.03))
    wear = lambda p: b.coat(p, torso, arms)
    # The sleeves are cream from the elbow on, like the paws of a cat.
    fore = lambda p: np.maximum(*[(p - b.at[f"fore.{n}"]) @ unit(b.at[f"hand.{n}"] - b.at[f"fore.{n}"]) - 0.055 - 0.5 * np.abs(p[:, 0] * k < 0.25) for n, k in (("L", 1), ("R", -1))])
    m.soft("jacket", all_, V(-0.62, 0.75, -0.22), V(0.62, 1.38, 0.22), 1250, teal, [(lambda p: 0.832 - p[:, 1], teal * V(0.5, 0.55, 0.62)), (fore, cream)], w=wear, small=222, hide=lambda p: np.minimum(all_.ends(p), np.maximum(legs(p) + 0.05, 0.81 - p[:, 1])), small_hide=lambda p: np.maximum(legs(p) + 0.05, 0.81 - p[:, 1]), small_zones=[(fore, cream)])
    zip_line(m, all_, 0.80, 1.30, pink)
    # Marks of claws, on the back and on the chest.
    claws = []
    for i in range(3):
        x = (i - 1) * 0.050
        claws.append([(x + 0.050, 0.115 - 0.012 * abs(i - 1)), (x + 0.034, 0.040), (x - 0.004, -0.045), (x - 0.050, -0.115 + 0.02 * abs(i - 1)), (x - 0.028, -0.040), (x + 0.012, 0.045)])
    m.patch("claws", all_, claws, cream, "chest", (0, 1.12, -0.36), (0, 0, 1), small=True)
    m.patch("claws", all_, [[(x * 0.55 - 0.085, y * 0.55) for x, y in c] for c in claws], cream, "chest", (0, 1.15, 0.36), (0, 0, -1))
    face_fn = face(m, rgb(0xF0BE96), rgb(0xB8504E), grin=0.45, jaw=0.86, nose=0.75, blush=0.26, small=52)
    goggles(m, pink, plum)
    gloves(m, cream, plum, pink, fat=1.05, wrist=0.066)
    mop(m, rgb(0xE07A2E), face_fn, 220, 40)
    # The hat: ribs of wool, a thick rim, two large ears.
    A = {k: axes_of((0.34 * k, 0.0, 1.0), (0.42 * k, 1, -0.10)) for k in (1, -1)}

    def ear(p, k):
        q = (p - head_at(0.078 * k, 0.098, -0.006)) @ A[k].T
        h = np.clip(q[:, 1] / 0.170, -0.2, 1.0)
        wide = 0.052 * (1 - np.clip(h, 0, 1) ** 1.3) ** 0.9 + 0.009
        d = np.sqrt((q[:, 0] / wide) ** 2 + (q[:, 2] / (0.036 * (1 - 0.6 * np.clip(h, 0, 1)) + 0.004)) ** 2)
        r = np.hypot(q[:, 0], q[:, 2])
        side = np.where(d > 1e-3, r * (1 - 1 / np.maximum(d, 1e-3)), -0.02)
        # The front of an ear is hollow.
        hollow = ell(q, V(0, 0.070, 0.040), V(0.032, 0.070, 0.024))
        return smax(0.008, smax(0.006, side, q[:, 1] - 0.170, -0.03 - q[:, 1]), -hollow)

    def cap_(p):
        q = p - HEAD
        a = np.arctan2(q[:, 0], q[:, 2])
        top = ell(p, head_at(0, 0.034, -0.010), V(0.110, 0.116, 0.122) * K) - 0.0022 * np.abs(np.sin(a * 13)) * ramp(0.15, 0.10, q[:, 1])
        top = smax(0.012, top, 0.045 * K - q[:, 1] - 0.45 * np.minimum(q[:, 2] + 0.02, 0) * -1.0)
        ring = np.hypot(q[:, 0] / 0.114, (q[:, 2] + 0.011) / 0.126) * 0.120
        rim_at = 0.062 * K + 0.42 * np.minimum(q[:, 2] - 0.0, 0) + 0.10 * np.maximum(q[:, 2], 0)
        rim = np.hypot((ring - 0.120 * K) * 1.5, q[:, 1] - rim_at) - 0.029 - 0.0030 * np.abs(np.sin(a * 15))
        return smin(0.010, top, rim)

    def hat(p):
        return smin(0.014, cap_(p), ear(p, 1), ear(p, -1))

    def in_ear(p):
        g = [-(ell((p - head_at(0.078 * k, 0.098, -0.006)) @ A[k].T, V(0, 0.072, 0.030), V(0.033, 0.072, 0.030))) for k in (1, -1)]
        return np.maximum(*g)

    def rim(p):
        q = p - HEAD
        return 0.032 - np.abs(q[:, 1] - (0.062 * K + 0.42 * np.minimum(q[:, 2], 0) + 0.10 * np.maximum(q[:, 2], 0)))

    def hat_bones(p):
        w = b.only(p, "head")
        for k, i in ((1, 18), (-1, 19)):
            e = ramp(0.02, 0.09, (p - head_at(0.078 * k, 0.098, -0.006)) @ A[k][1]) * (p[:, 0] * k > 0)
            w[:, i], w[:, 5] = e, w[:, 5] - e
        return w
    def knit(p, n, c):
        a = np.arctan2(p[:, 0], p[:, 2] - HEAD[2])
        up = (p - HEAD)[:, 1]
        return c * (0.90 + 0.10 * np.abs(np.sin(a * 13)))[:, None] * mix(V(0.86, 0.84, 0.92), np.ones(3), ramp(0.06, 0.20, up) if up.ndim else 1.0)

    at_ring = lambda p: (p - HEAD)[:, 1] - 0.110 * K - 0.10 * (p - HEAD)[:, 2]
    ring = (lambda p: 0.012 - at_ring(p), lambda p: 0.012 + at_ring(p), lambda p: 0.047 - np.abs(np.abs(p[:, 0]) * 0) - 0.047 * (np.minimum(ear(p, 1), ear(p, -1)) < 0.004) - 0.001)
    m.soft("hat", hat, HEAD - V(0.22, 0.12, 0.20), HEAD + V(0.22, 0.36, 0.20), 640, cream, [(rim, pink), (in_ear, pink), (ring, plum)], w=hat_bones, small=130, cell=0.0085, hide=lambda p: face_fn(p) + 0.012, small_zones=[(rim, pink), (in_ear, pink)], ridge=0.8, tone=knit)
    # The scarf: two turns around the neck and two ends, one of them longer than an arm.
    def wrap(p):
        q = p - V(0, 1.345, -0.002)
        q = q + np.stack([0 * q[:, 0], 0.16 * q[:, 2] + 0.05 * q[:, 0], 0 * q[:, 0]], -1)
        ring = np.hypot(q[:, 0], q[:, 2] * 0.97)
        one = np.hypot((ring - 0.094) * 0.95, q[:, 1] + 0.020) - 0.036
        two = np.hypot((ring - 0.086) * 1.0, q[:, 1] - 0.028) - 0.031
        a = np.arctan2(q[:, 0], q[:, 2])
        knot = ell(p, V(0.012, 1.345, -0.108), (0.050, 0.046, 0.034))
        return smin(0.007, one, two, knot) - folds(p, a * 0.085 + q[:, 1] * 0.8, 0.055, 0.007, 14, 0.8)
    m.soft("scarf", wrap, V(-0.17, 1.26, -0.18), V(0.17, 1.44, 0.17), 300, pink, [], w="chest", small=36, cell=0.0085, hide=lambda p: all_(p) + 0.02)
    n = 17
    t = np.linspace(0, 1, n)
    path = V(0.02, 1.345, -0.112) + np.stack([0.04 * ramp(0, 0.1, t), 0.02 * ramp(0, 0.1, t), -1.10 * t], -1)
    c = np.array([cream if i in (3, 7, 11, 15) else pink for i in range(n)])
    m.ribbon("scarf", path, V(1, 0.15, 0), 0.044 + 0.040 * ramp(0, 0.2, t), 0.012, c, ["chest", "scarf0", "scarf1", "scarf2", "scarf3"], bend=0.10, turn=1.1)
    m.ribbon("scarf", path[::4], V(1, 0.15, 0), 0.046 + 0.044 * ramp(0, 0.2, t[::4]), 0.013, np.array([pink, pink, cream, pink, cream]), ["chest", "scarf0", "scarf1", "scarf2", "scarf3"], near=False, small=True, turn=1.1)
    t = np.linspace(0, 1, 7)
    path = V(-0.02, 1.340, -0.112) + np.stack([-0.03 * ramp(0, 0.2, t), 0.01 * t, -0.42 * t], -1)
    m.ribbon("scarf", path, V(1, -0.15, 0), 0.036 + 0.026 * t, 0.010, np.array([pink, pink, pink, cream, pink, pink, cream]), ["chest", "scarf4"], bend=0.10, turn=-0.8)
    board(m, 1.9, teal)
    return m


def wren():
    """Flies the highest: a coat with sleeves like wings, a hood with a long point."""
    shoulder = (0.166, 1.275, -0.005)
    b = Body(shoulder=shoulder, arm=0.25, fore=0.23, tails=[("tip0", "head", (0, 1.655, -0.085)), ("tip1", "tip0", (0, 1.770, -0.215))])
    # The feathers hang on the arms. Two bones for each side let them open and swing.
    for n, k in (("L", 1), ("R", -1)):
        a, c, h = (b.at[f"{x}.{n}"] for x in ("arm", "fore", "hand"))
        for i, (hold, q) in enumerate(((f"arm.{n}", mix(a, c, 0.55)), (f"fore.{n}", mix(c, h, 0.55)))):
            b.names.append(f"wing{i}.{n}")
            b.up[f"wing{i}.{n}"] = hold
            b.at[f"wing{i}.{n}"] = q + V(0, -0.05, -0.02)
    b.names.append("tail")
    b.up["tail"] = "hips"
    b.at["tail"] = V(0, 0.86, -0.145)
    m = Maker(b)
    blue, yellow, sky, night = rgb(0x3A62D8), rgb(0xFFD23C), rgb(0x6FA8FF), rgb(0x232B63)
    legs = trousers(b, r=(0.098, 0.086, 0.094), seed=41, fold=0.010, pocket=False)[2]
    rows = [(0.755, 0.180, 0.150, -0.020), (0.80, 0.176, 0.146, -0.020), (0.90, 0.156, 0.126, -0.018), (0.955, 0.150, 0.122, -0.016), (1.06, 0.164, 0.130, -0.010), (1.18, 0.174, 0.132, -0.008), (1.26, 0.162, 0.118, -0.010), (1.315, 0.120, 0.100, -0.010), (1.36, 0.088, 0.084, -0.006)]
    torso, arms, all_ = jacket(b, rows, legs, r=(0.078, 0.074, 0.080), sleeve=0.008, body=0.006, seed=13)
    boot = boots(m, night, yellow, sky, legs)
    bindings(m, night, yellow, boot)
    m.soft("trousers", legs, V(-0.40, 0.18, -0.22), V(0.40, 0.92, 0.26), 560, night, [], w=b.legs, small=120, hide=lambda p: np.minimum(torso(p) + 0.03, np.minimum(boot(p), boot(flip(p))) + 0.03))
    wear = lambda p: b.coat(p, torso, arms)
    hands = lambda p: np.maximum(*[(p - b.at[f"fore.{n}"]) @ unit(b.at[f"hand.{n}"] - b.at[f"fore.{n}"]) - 0.158 - 9.0 * (p[:, 0] * k < 0.25) for n, k in (("L", 1), ("R", -1))])
    m.soft("coat", all_, V(-0.62, 0.72, -0.24), V(0.62, 1.38, 0.24), 960, blue, [(lambda p: 0.783 - p[:, 1], yellow), (hands, yellow)], w=wear, small=210, hide=lambda p: np.minimum(all_.ends(p), np.maximum(legs(p) + 0.05, 0.78 - p[:, 1])), small_hide=lambda p: np.maximum(legs(p) + 0.05, 0.78 - p[:, 1]), small_zones=[(hands, yellow)])
    pts, ways = around((0, 0.955, -0.016), 0.34, 18)
    m.strap("belt", (pts, ways), V(0, 1, 0), all_, 0.017, 0.008, yellow, b.torso, loop=True, edge=yellow * 0.6)
    # A bird on the back: two wings and a tail.
    bird = [[(0.0, 0.020), (0.040, 0.062), (0.110, 0.078), (0.076, 0.040), (0.060, 0.012), (0.020, -0.020)], [(0.0, 0.020), (-0.040, 0.062), (-0.110, 0.078), (-0.076, 0.040), (-0.060, 0.012), (-0.020, -0.020)], [(0.0, 0.052), (0.020, 0.0), (0.026, -0.085), (0.0, -0.050), (-0.026, -0.085), (-0.020, 0.0)]]
    m.patch("bird", all_, bird, yellow, "chest", (0, 1.13, -0.36), (0, 0, 1), small=True)
    zip_line(m, all_, 0.98, 1.28, yellow)
    face_fn = face(m, rgb(0xE9B48C), rgb(0xB34A48), grin=0.35, jaw=0.9, nose=0.9, blush=0.22, top=rgb(0x6A3E26))
    goggles(m, rgb(0x40E0FF), yellow)
    gloves(m, night, blue, None, wrist=0.062)

    def tip(p):
        a, c, e = b.at["tip0"], b.at["tip1"], b.at["tip1"] + V(0, 0.015, -0.13)
        return smin(0.02, cap(p, a - V(0, 0.05, -0.05), c, 0.098, 0.044), cap(p, c, e, 0.044, 0.009))

    def hood(p):
        shell = ell(p, head_at(0, 0.012, -0.018), V(0.126, 0.146, 0.142) * K)
        cape = loft(p, [(1.275, 0.170, 0.140, -0.012), (1.32, 0.150, 0.130, -0.012), (1.39, 0.108, 0.112, -0.012), (1.46, 0.100, 0.110, -0.010)], 2.1)
        d = smin(0.030, shell, cape, tip(p)) - folds(p, p[:, 1] * 0.8 - 0.7 * p[:, 2], 0.09, 0.007, 17)
        return smax(0.010, d, -hole(p))

    def hole(p):
        return smax(0.02, ell(p, head_at(0, 0.004, 0.120), V(0.090, 0.116, 0.120) * K), 1.36 - p[:, 1])

    def hood_bones(p):
        w = b.zero(p)
        k = ramp(1.32, 1.44, p[:, 1])
        w[:, 4], w[:, 5] = 1 - k, k
        x = ramp(-0.05, 0.07, (p - b.at["tip0"]) @ unit(b.at["tip1"] - b.at["tip0"]))
        y = ramp(-0.05, 0.05, (p - b.at["tip1"]) @ unit(V(0, 0.3, -1)))
        w[:, 5] *= 1 - x
        w[:, 18], w[:, 19] = k * x * (1 - y), k * x * y
        return w
    lining = lambda p: 0.030 - hole(p) - 9 * (p[:, 1] < 1.34)
    inside = lambda p: 0.006 - hole(p)
    m.soft("hood", hood, V(-0.23, 1.25, -0.42), V(0.23, 1.86, 0.21), 700, blue, [(lambda p: 1.300 - p[:, 1], yellow), (lining, yellow), (inside, night)], w=hood_bones, small=130, cell=0.009, hide=lambda p: np.minimum(all_(p) + 0.02, face_fn(p) + 0.004), small_zones=[(lining, yellow)])
    # The feathers. Long ones at the hand, short ones at the shoulder, and a row of small ones on top.
    a, c, h = (b.at[f"{x}.L"] for x in ("arm", "fore", "hand"))
    one, two = unit(c - a), unit(h - c)

    def on_arm(x):
        return a + one * x if x < 0.25 else c + two * (x - 0.25)

    def feather(x, long, wide, turn, deep, base, end, layer, small=False, tone=1.0):
        root = on_arm(x) + V(0, -0.045, -0.018 - layer)
        way = unit(V(math.sin(turn), -math.cos(turn), -0.10))
        side = unit(np.cross(way, V(0, 0, 1)))
        t = np.array([0, 0.30, 0.62, 0.66, 0.86, 1.0])
        w = np.array([0.55, 0.95, 1.0, 1.0, 0.72, 0.10]) * wide
        rows = np.stack([np.stack([root + way * long * q + side * v * z + V(0, 0, deep * (1 - z * z) - 0.05 * q * q) for z in (-1, 0, 1)]) for q, v in zip(t, w)])
        col = np.array([base * 0.7, base * 0.95, base * 1.05, end, end, end * 1.0])[:, None] * np.array([0.90, 1.10, 0.90])[None, :, None]
        big = ("wing0", "arm") if x < 0.25 else ("wing1", "fore")

        def w_(q, n):
            z = b.zero(q)
            far = np.clip((q - (root if n == "L" else flip(root))) @ (way if n == "L" else flip(way)) / 0.13, 0, 1)
            z[:, b.names.index(f"{big[0]}.{n}")] = far
            z[:, b.names.index(f"{big[1]}.{n}")] = 1 - far
            return z
        m.sheet("wings", rows, col * tone, w_, both=True, back=True, thick=0.010, light=0.6, ghost=True, small=small, out=root + V(0, 0, -1))
    n = 7
    for i in range(n):
        k = i / (n - 1)
        feather(0.07 + 0.375 * k, 0.23 + 0.20 * k, 0.046, 0.02 + 0.55 * k * k, 0.010, mix(blue, sky, 0.15 + 0.5 * (i % 2)), yellow, 0.006 * (i % 2))
    for i in range(n - 1):
        k = i / (n - 2)
        feather(0.085 + 0.35 * k, 0.115 + 0.05 * k, 0.040, 0.05 + 0.5 * k * k, 0.012, blue * 0.92, sky, -0.016)
    # Far away, one sheet with a jagged edge.
    xs = np.array([0.04, 0.12, 0.20, 0.28, 0.36, 0.44, 0.47])
    top = np.array([on_arm(x) + V(0, -0.03, -0.02) for x in xs])
    low = np.array([on_arm(x) + V(math.sin(0.5 * (x / 0.47) ** 2), -math.cos(0.5 * (x / 0.47) ** 2), -0.10) * (0.22 + 0.42 * x - (0.07 if i % 2 == 0 else 0)) for i, x in enumerate(xs)])

    def sheet_bones(q, n):
        z = b.zero(q)
        far = np.repeat([0.0, 0.8, 1.0], len(xs))
        far = np.concatenate([far, far])[: len(q)]
        x = np.tile(xs, 6)[: len(q)]
        k = ramp(0.19, 0.31, x)
        for i, v in ((f"wing0.{n}", far * (1 - k)), (f"arm.{n}", (1 - far) * (1 - k)), (f"wing1.{n}", far * k), (f"fore.{n}", (1 - far) * k)):
            z[:, b.names.index(i)] = v
        return z
    m.sheet("wings", np.stack([top, mix(top, low, 0.62), low]), np.array([blue * 0.8, sky, yellow])[:, None], sheet_bones, near=False, small=True, both=True, back=True, thick=0.012, light=0.4, ghost=True, out=a + V(0, 0, -1))
    # The tail of the coat: two long points.
    s = np.linspace(-1, 1, 9)
    rows = []
    for t in (0.0, 0.25, 0.55, 0.80, 1.0):
        fall = 0.36 * t * (0.55 + 0.45 * np.abs(np.sin(s * PI * 0.5 + 0.0)) ** 0.8) * (1 - 0.25 * (np.abs(s) > 0.95))
        ang = s * (1.25 - 0.10 * t)
        rows.append(np.stack([np.sin(ang) * (0.176 + 0.050 * t), 0.845 - fall, -0.022 - np.cos(ang) * (0.146 + 0.075 * t)], -1))
    col = np.array([blue * 0.95, blue, blue, yellow, yellow])[:, None]

    def tail_bones(q):
        z = b.zero(q)
        k = ramp(0.87, 0.70, q[:, 1]) * ramp(0.05, -0.08, q[:, 2])
        side = ramp(-0.10, 0.10, q[:, 0])
        leg_ = ramp(0.80, 0.60, q[:, 1]) * ramp(-0.10, 0.02, q[:, 2]) * 0.8
        z[:, 24] = k * (1 - leg_)
        z[:, b.names.index("thigh.L")] = leg_ * side
        z[:, b.names.index("thigh.R")] = leg_ * (1 - side)
        z[:, 2] = np.clip(1 - z.sum(1), 0, 1)
        return z
    m.sheet("tail", np.stack(rows), col, tail_bones, back=True, thick=0.012, light=0.6, ghost=True, out=(0, 0.75, 0))
    m.sheet("tail", np.stack(rows)[[0, 2, 4]][:, ::2], np.array([blue, blue, yellow])[:, None], tail_bones, near=False, small=True, back=True, thick=0.012, light=0.5, ghost=True, out=(0, 0.75, 0))
    board(m, 2.0, yellow)
    return m


def mads():
    """The fastest straight down: a tight suit with plates, a helmet like a drop with a fin."""
    b = Body(hip=0.092, shoulder=(0.176, 1.272, -0.005), arm=0.245, fore=0.23, tails=[("ribbon0", "head", (0, 1.545, -0.300)), ("ribbon1", "ribbon0", (0, 1.545, -0.460)), ("ribbon2", "ribbon1", (0, 1.545, -0.620))])
    m = Maker(b)
    orange, brown, rust, green, pale = rgb(0xF08A24), rgb(0x40301E), rgb(0x8E3018), rgb(0x90F060), rgb(0xFFE7C2)
    leg, _, legs = trousers(b, r=(0.097, 0.074, 0.068), hip=(0.142, 0.118), fold=0.003, seed=51, tight=True, pocket=False, low=0.20)
    rows = [(0.80, 0.146, 0.122, -0.020), (0.87, 0.146, 0.120, -0.020), (0.95, 0.138, 0.112, -0.018), (1.06, 0.160, 0.124, -0.010), (1.18, 0.180, 0.130, -0.008), (1.26, 0.168, 0.116, -0.010), (1.315, 0.118, 0.096, -0.010), (1.37, 0.078, 0.076, -0.004)]
    torso, arms, all_ = jacket(b, rows, legs, r=(0.074, 0.062, 0.054), sleeve=0.003, body=0.003, seed=14, over=0.006)
    boot = boots(m, brown, rust, orange, legs)
    bindings(m, brown, green, boot)
    seam = lambda p: p[:, 2] - np.interp(p[:, 1], [0.2, 0.475, 0.79], [-0.03, 0.075, -0.02])
    m.soft("trousers", legs, V(-0.40, 0.16, -0.20), V(0.40, 0.92, 0.24), 560, brown, [((lambda p: 0.024 - seam(p), lambda p: 0.024 + seam(p), lambda p: np.abs(p[:, 0]) - np.interp(p[:, 1], [0.2, 0.475, 0.79], [0.262, 0.240, 0.10])), orange)], w=b.legs, small=120, small_zones=[], hide=lambda p: np.minimum(torso(p) + 0.03, np.minimum(boot(p), boot(flip(p))) + 0.03))
    wear = lambda p: b.coat(p, torso, arms)

    def flank(p):
        """Dark sides and dark inner sleeves."""
        return np.minimum(np.abs(p[:, 0]) - 0.118 + 0.10 * (p[:, 1] - 0.95), 1.20 - p[:, 1] - 0.0) - 9.0 * (np.minimum(arms(p, 1), arms(p, -1)) < torso(p))

    def low_arm(p):
        return np.maximum(*[(p - b.at[f"fore.{n}"]) @ unit(b.at[f"hand.{n}"] - b.at[f"fore.{n}"]) - 0.02 - 9.0 * (p[:, 0] * k < 0.25) for n, k in (("L", 1), ("R", -1))])
    m.soft("suit", all_, V(-0.62, 0.76, -0.22), V(0.62, 1.40, 0.22), 1000, orange, [(flank, brown), (low_arm, brown)], w=wear, small=230, hide=lambda p: np.minimum(all_.ends(p), np.maximum(legs(p) + 0.05, 0.83 - p[:, 1])), small_hide=lambda p: np.maximum(legs(p) + 0.05, 0.83 - p[:, 1]))
    zip_line(m, all_, 0.88, 1.00, pale, n=4)
    pts, ways = around((0, 0.862, -0.018), 0.32, 16)
    m.strap("belt", (pts, ways), V(0, 1, 0), all_, 0.017, 0.009, green, b.torso, loop=True, edge=brown)
    # Plates: on the back one below the other, on the shoulders, the arms, the thighs, the knees and the shins.
    def spine(p):
        d = [box(p, V(0, 0.965 + i * 0.072, np.interp(0.965 + i * 0.072, [0.95, 1.06, 1.18, 1.26], [-0.132, -0.138, -0.142, -0.130])), (0.052 + 0.011 * i, 0.040, 0.022), 0.017, axes_of((0, 0.12, -1))) for i in range(5)]
        return np.min(d, axis=0)
    m.soft("plates", spine, V(-0.15, 0.90, -0.20), V(0.15, 1.33, -0.06), 260, rust, [], w=b.torso, small=22, cell=0.0085, hide=lambda p: all_(p) + 0.004, small_zones=[])

    six = [(math.cos(i * PI / 3) * 0.020, math.sin(i * PI / 3) * 0.020) for i in range(6)]
    for i in range(1, 5):
        u = 0.972 + i * 0.072
        m.patch("marks", spine, [[(x * (0.7 + 0.12 * i), y * (0.7 + 0.12 * i)) for x, y in six]], green, "chest" if i > 2 else "spine", (0, u, -0.36), (0, 0, 1), small=False, light=0.3)

    def breast(p):
        g = np.abs(p[:, 0])
        return smax(0.012, torso(p) - 0.013 - 0.010 * np.clip(1 - g / 0.10, 0, 1), 1.010 + 0.55 * g - p[:, 1], p[:, 1] - 1.235 + 0.12 * g, g - 0.128, 0.03 - p[:, 2])
    m.patch("marks", breast, [[(0.0, 0.055), (0.034, 0.020), (0.0, -0.045), (-0.034, 0.020)]], green, "chest", (0, 1.15, 0.36), (0, 0, -1), light=0.3)
    m.soft("plates", breast, V(-0.16, 0.99, 0.02), V(0.16, 1.27, 0.20), 120, rust, [], w="chest", small=0, cell=0.0085, hide=lambda p: torso(p) + 0.004)
    a, c, h = (b.at[f"{x}.L"] for x in ("arm", "fore", "hand"))
    one, two = unit(c - a), unit(h - c)

    def arm_plates(p):
        out1, out2 = unit(V(0.72, 0.72, 0)), unit(V(0.72, 0.62, -0.2))
        cap1 = smax(0.010, arms(p, 1) - 0.020, (p - a) @ one - 0.085, -0.045 - (p - a) @ one, 0.018 - (p - a) @ out1)
        cap2 = smax(0.008, arms(p, 1) - 0.014, (p - c) @ two - 0.150, 0.030 - (p - c) @ two, 0.006 - (p - c) @ unit(out2 - two * (out2 @ two)))
        return np.minimum(cap1, cap2)
    m.soft("plates", arm_plates, V(0.10, 0.90, -0.14), V(0.62, 1.42, 0.16), 130, rust, [], w=lambda q, s: wear(q), both=True, small=14, fat=0.010, cell=0.0085, hide=lambda p: arms(p, 1) + 0.004)
    t0, k0, f0 = (b.at[f"{x}.L"] for x in ("thigh", "shin", "foot"))
    d1, d2 = unit(k0 - t0), unit(f0 - k0)

    def stiff(p, n):
        """The plate of a knee stays flat: it goes half with the thigh and half with the shin."""
        at = b.at[f"shin.{n}"]
        d = np.linalg.norm(p - at, axis=1)
        half = 0.5 * (b.only(p, f"thigh.{n}") + b.only(p, f"shin.{n}"))
        return mix(b.leg(p, n), half, 0.45 * ramp(0.095, 0.075, d))

    def leg_plates(p):
        x, y = (p - t0) @ d1, (p - k0) @ d2
        out = unit(V(0.45, 0.2, 1.0))
        skin = leg(p, 1)
        thigh = smax(0.010, skin - 0.014, 0.110 - x, x - 0.275, 0.010 - (p - t0) @ unit(out - d1 * (out @ d1)))
        knee = ell(p, k0 + V(0.008, 0.010, 0.050), (0.060, 0.066, 0.054))
        shin = smax(0.010, skin - 0.016, 0.055 - y, y - 0.215 - 0.0, 0.004 - (p - k0) @ unit(V(0.12, 0, 1) - d2 * (V(0.12, 0, 1) @ d2)))
        return np.minimum(np.minimum(thigh, knee), shin)
    m.soft("plates", leg_plates, V(0.02, 0.20, -0.10), V(0.40, 0.74, 0.24), 200, rust, [], w=lambda q, s: stiff(q, s), both=True, small=18, fat=0.010, cell=0.0085, hide=lambda p: leg(p, 1) + 0.004)
    for k, n in ((1, "L"), (-1, "R")):
        m.patch("marks", lambda p: leg_plates(p * V(k, 1, 1)), [[(x * 1.3, y * 1.3) for x, y in six]], green, lambda q: b.leg(q, n), (k0 + V(0.010, 0.010, 0.25)) * V(k, 1, 1), (0, 0, -1), light=0.3)
    face_fn = face(m, rgb(0x6E432C), rgb(0x5A2A26), grin=0.1, jaw=1.08, faces=200, small=30, flat=True)
    gloves(m, brown, orange, None, wrist=0.066)

    def shell(p):
        q = p - V(0, 0, 0)
        ball_ = ell(p, head_at(0, 0.020, -0.014), V(0.123, 0.132, 0.146) * K)
        back = cap(p, head_at(0, 0.034, -0.060), head_at(0, 0.030, -0.250), 0.112 * K, 0.022, flat=((0, 1, 0), 0.86))
        chin = smax(0.012, ell(p, head_at(0, -0.050, 0.050), V(0.092, 0.050, 0.108) * K), -ell(p, head_at(0, 0.012, 0.130), V(0.110, 0.054, 0.120) * K))
        d = smin(0.020, smin(0.030, ball_, back), chin)
        return smax(0.012, d, -0.092 * K - (q - HEAD)[:, 1])

    def fin(p):
        q = (p - HEAD) / K
        top = 0.262 - 1.10 * np.abs(q[:, 2] + 0.215) * (q[:, 2] < -0.215) - 0.50 * np.maximum(q[:, 2] + 0.215, 0) - 0.6 * np.maximum(q[:, 2] - 0.02, 0)
        return smax(0.006, np.abs(p[:, 0]) - 0.011 - 0.03 * np.maximum(0.17 - q[:, 1], 0), (q[:, 1] - top) * 0.8, 0.02 - q[:, 1], (-0.262 - q[:, 2]))

    def helmet(p):
        return smin(0.010, shell(p), fin(p))
    hole = lambda p: ell(p, head_at(0, 0.014, 0.135), V(0.106, 0.050, 0.085) * K)

    m.soft("helmet", lambda p: smax(0.010, helmet(p), -hole(p)), HEAD - V(0.17, 0.16, 0.36), HEAD + V(0.17, 0.36, 0.22), 620, orange, [(lambda p: 0.0185 - np.abs(p[:, 0]) - 9.0 * ((p - HEAD)[:, 1] < 0.10), rust), (lambda p: -0.050 * K - (p - HEAD)[:, 1], brown), (lambda p: 0.010 - hole(p), brown)], w="head", small=130, cell=0.009, hide=lambda p: face_fn(p) - 0.002, small_zones=[(lambda p: 0.0185 - np.abs(p[:, 0]) - 9.0 * ((p - HEAD)[:, 1] < 0.10), rust)], ridge=0.5)
    goggles(m, green, brown, size=1.20, out=0.016, tall=1.10, lift=-0.004, notch=0.0)
    # Two stripes along the helmet, and ribbons of speed at its end.
    for k in (1, -1):
        f = np.linspace(0.075, -0.25, 10)
        pts = np.stack([0 * f + 0.066 * k, 0 * f + 1.95, f], -1)
        m.strap("helmet", (pts, np.broadcast_to(V(0, -1, 0), pts.shape)), V(1, 0, 0), shell, 0.012, 0.003, pale, "head", lift=0.003)
        t = np.linspace(0, 1, 7)
        path = V(0.012 * k, 1.545, -0.290) + np.stack([0.03 * k * t, 0.0 * t, -(0.46 if k > 0 else 0.36) * t], -1)
        m.ribbon("ribbon", path, V(1, 0.6 * k, 0), 0.016 + 0.014 * t, 0.003, np.array([green] * 7), ["head", "ribbon0", "ribbon1", "ribbon2"], small=k > 0, turn=0.9 * k)
    board(m, 3.0, orange)
    return m


def pilar():
    """Spins without end: a hood of fur as round as a moon, a short jacket, very wide trousers."""
    b = Body(hip=0.094, shoulder=(0.172, 1.270, -0.005), tails=[
        ("fur0", "head", (0, 1.50, -0.03)), ("cuff.L", "shin.L", (0.258, 0.255, 0.010)), ("cuff.R", "shin.R", (-0.258, 0.255, 0.010)), ("string.L", "chest", (0.050, 1.255, 0.150)), ("string.R", "chest", (-0.050, 1.255, 0.150)), ("ribbon0", "hips", (-0.135, 0.850, -0.075)), ("ribbon1", "ribbon0", (-0.150, 0.690, -0.090))])
    m = Maker(b)
    violet, lime, ink, white = rgb(0x8C44C8), rgb(0xB8F04A), rgb(0x2B2450), rgb(0xF6F2FF)
    legs = trousers(b, r=(0.114, 0.108, 0.116), hip=(0.148, 0.124), fold=0.015, seed=61, flare=0.034, pocket=False, low=0.120, stack=0.7)[2]
    rows = [(0.868, 0.166, 0.138, -0.020), (0.90, 0.184, 0.154, -0.018), (0.96, 0.184, 0.152, -0.016), (1.08, 0.196, 0.156, -0.010), (1.18, 0.202, 0.154, -0.008), (1.26, 0.184, 0.136, -0.010), (1.315, 0.136, 0.112, -0.010), (1.37, 0.095, 0.090, -0.006)]
    torso, arms, all_ = jacket(b, rows, None, r=(0.094, 0.086, 0.080), sleeve=0.004, body=0.003, tubes=0.030, tube=0.092, seed=15)
    boot = boots(m, white, ink, violet, legs)
    bindings(m, ink, lime, boot)

    def leg_bones(p):
        w = b.legs(p)
        k = ramp(0.36, 0.16, p[:, 1])
        for n, s in (("L", 1), ("R", -1)):
            i, j = b.names.index(f"shin.{n}"), b.names.index(f"foot.{n}")
            w[:, i] += w[:, j]
            w[:, j] = 0
            w[:, b.names.index(f"cuff.{n}")] = w[:, i] * k * 0.8
            w[:, i] *= 1 - 0.8 * k
        return w
    m.soft("trousers", legs, V(-0.46, 0.08, -0.26), V(0.46, 0.92, 0.30), 860, ink, [(lambda p: 0.150 - p[:, 1], lime)], w=leg_bones, small=170, hide=lambda p: np.minimum(torso(p) + 0.03, np.maximum(0.145 - p[:, 1], np.minimum(boot(p), boot(flip(p))) + 0.02) + 0.0))
    u = np.linspace(0.845, 0.165, 15)
    s = np.interp(u, [0.16, 0.475, 0.80], [0.262, 0.240, 0.085])
    f = np.interp(u, [0.16, 0.475, 0.80], [-0.030, 0.082, -0.020])
    pts = np.stack([s + 0.40, u, f], -1)
    m.strap("stripe", (pts, np.broadcast_to(V(-1, 0, 0), pts.shape)), V(0, 0, 1), legs, 0.022, 0.006, lime, lambda q, _: leg_bones(q), both=True, edge=lime * 0.8, lift=0.004)
    pts = pts[[0, 4, 7, 11]]
    m.strap("stripe", (pts, np.broadcast_to(V(-1, 0, 0), pts.shape)), V(0, 0, 1), legs, 0.026, 0.006, lime, lambda q, _: leg_bones(q), both=True, near=False, small=True)
    wear = lambda p: b.coat(p, torso, arms, hem=0.0)
    way_ = unit(b.at["fore.L"] - b.at["arm.L"])
    shoulders = lambda p: np.where(np.minimum(arms(p, 1), arms(p, -1)) < torso(p) - 0.004, 0.082 - (np.abs(p * V(1, 0, 0)) + p * V(0, 1, 1) - b.at["arm.L"]) @ way_, p[:, 1] - 1.190)
    m.soft("jacket", all_, V(-0.64, 0.84, -0.26), V(0.64, 1.40, 0.26), 1330, violet, [(shoulders, mix(violet, white, 0.80)), (lambda p: 0.884 - p[:, 1], ink)], w=wear, small=250, small_zones=[(shoulders, mix(violet, white, 0.80))], hide=lambda p: np.minimum(all_.ends(p), np.maximum(legs(p) + 0.05, 0.90 - p[:, 1])), small_hide=lambda p: np.maximum(legs(p) + 0.05, 0.90 - p[:, 1]))
    zip_line(m, all_, 0.88, 1.30, lime)
    # A shell of a snail on the back: it turns and turns.
    t = np.linspace(0, 2.35 * 2 * PI, 40)
    r = 0.012 + 0.0062 * t
    rows = np.stack([np.stack([np.cos(t) * (r + w), 1.055 + np.sin(t) * (r + w), 0 * t - 0.40], -1) for w in (-0.0095, 0.0095)], 1)
    q = land(torso, rows.reshape(-1, 3), np.broadcast_to(V(0, 0, 1.0), (80, 3))).reshape(40, 2, 3) - V(0, 0, 0.004)
    m.sheet("badge", q, lime, "chest", out=(0, 1.055, 0), light=0.3, ghost=True)
    face_fn = face(m, rgb(0xC98A5E), rgb(0xA03E48), grin=0.75, nose=0.9, faces=260, small=40)
    goggles(m, rgb(0xFF7030), white)
    gloves(m, lime, violet, None, fat=1.05, wrist=0.092)
    # The fur: a ball with a hole for the face.
    mid = head_at(0, 0.010, -0.034)

    def hole(p):
        return smax(0.02, ell(p, head_at(0, 0.000, 0.165), V(0.108, 0.122, 0.165) * K), -0.02 - p[:, 2] + HEAD[2])

    def moon(p):
        q = p - mid
        d = np.linalg.norm(q * V(0.97, 1.04, 1.06), axis=1) - 0.205 - 0.022 * (noise(p, 0.065, 9) - 0.5) * 2
        return smax(0.020, d, -hole(p), 1.285 - p[:, 1])

    def moon_bones(p):
        w = b.zero(p)
        k = ramp(0.12, 0.24, np.linalg.norm(p - mid, axis=1)) * ramp(0.10, -0.06, p[:, 2])
        w[:, 5], w[:, 18] = 1 - 0.8 * k, 0.8 * k
        return w

    def fur_tone(p, n, c):
        return mix(c * V(0.62, 0.72, 0.55), c, ramp(-0.8, 0.5, n[:, 1]))
    dark = rgb(0x7FBF2A)
    m.soft("fur", moon, mid - 0.27, mid + V(0.27, 0.27, 0.27), 330, dark, [(lambda p: 0.012 - hole(p), rgb(0x3E6A20))], w=moon_bones, cell=0.012, hide=lambda p: face_fn(p) + 0.004, tone=fur_tone, ridge=1.5)

    def way(q, n):
        some = unit(np.random.default_rng(3).normal(size=q.shape))
        rim = np.exp(-(hole(q) / 0.03) ** 2)[:, None]
        out = unit(q - mid)
        # All tufts turn the same way around, as if the rider never stops.
        spin = np.stack([-out[:, 1], out[:, 0], 0 * out[:, 0]], -1)
        return out * 0.42 + spin * 0.62 + some * 0.22 + V(0, 0, -0.35) * (1 - rim) + rim * out * 0.5
    fur(m, "fur", moon, mid - 0.27, mid + 0.27, 0.050, 0.098, 0.044, mix(dark, lime, 0.35), mix(lime, white, 0.18), moon_bones, way, seed=8, keep=lambda q: (hole(q) > 0.004) & (q[:, 1] > 1.30), curl=0.7, tone=fur_tone, soft=0.16)

    # The small model has no tufts: one shape with large points, which turn the same way.
    i = np.arange(26) + 0.5
    high = 1 - 2 * i / 26
    flat_, around_ = np.sqrt(1 - high ** 2), i * PI * (1 + math.sqrt(5))
    points = np.stack([np.cos(around_) * flat_, np.sin(around_) * flat_, high], -1)

    def star_(p):
        q = p - mid
        r = np.linalg.norm(q, axis=1)
        sin, cos = np.sin(2.2 * (r - 0.20)), np.cos(2.2 * (r - 0.20))
        q = np.stack([q[:, 0] * cos + q[:, 1] * sin, q[:, 1] * cos - q[:, 0] * sin, q[:, 2]], -1) / np.maximum(r, 1e-6)[:, None]
        away = np.arccos(np.clip((q @ points.T).max(1), -1, 1))
        return smax(0.010, (r - 0.192 - 0.105 * np.clip(1 - away / 0.36, 0, 1)) * 0.7, -hole(p), 1.275 - p[:, 1])

    def star_tone(p, n, c):
        return fur_tone(p, n, mix(dark * 0.95, mix(lime, white, 0.25), ramp(0.180, 0.255, np.linalg.norm(p - mid, axis=1))))
    m.soft("fur", star_, mid - 0.32, mid + 0.32, 0, dark, [], w=moon_bones, small=170, cell=0.014, hide=lambda p: face_fn(p) + 0.004, tone=star_tone, ridge=0.5)
    # Cords of the hood, and a long ribbon on the belt.
    for k, n in ((1, "L"), (-1, "R")):
        path = b.at[f"string.{n}"] + np.stack([np.array([0, 0.004, 0.006, 0.006]) * k, np.array([0.02, -0.05, -0.115, -0.150]), np.array([-0.02, 0.022, 0.028, 0.030])], -1)
        m.ribbon("cord", path, V(1, 0, 0), np.array([0.006, 0.006, 0.013, 0.010]), np.array([0.006, 0.006, 0.013, 0.010]), np.array([lime, lime, white, white]), ["chest", f"string.{n}"])
    t = np.linspace(0, 1, 7)
    path = V(-0.135, 0.865, -0.080) + np.stack([-0.03 * t, -0.36 * t, -0.03 * t], -1)
    m.ribbon("cord", path, V(0.5, 0, 1), 0.018 + 0.010 * t, 0.004, np.array([lime, lime, white, lime, lime, white, lime]), ["hips", "ribbon0", "ribbon1"], small=False, turn=0.8)
    board(m, 2.0, violet)
    return m


def bo():
    """Heavy, and hard to stop: broad, a coat of thick fur, a large beard."""
    b = Body(hip=0.112, stand=0.278, shoulder=(0.226, 1.268, -0.010), arm=0.235, fore=0.215, head=(0, 1.385, 0.012), tails=[
        ("beard0", "head", (0, 1.400, 0.115)), ("beard1", "beard0", (0, 1.285, 0.165)), ("flap.L", "head", (0.140, 1.560, -0.010)), ("flap.R", "head", (-0.140, 1.560, -0.010)), ("hem", "hips", (0, 0.830, -0.205))])
    m = Maker(b)
    white, red, wine, gold, dark = rgb(0xF6F1E4), rgb(0xD8342E), rgb(0xA32A2C), rgb(0xFFC94A), rgb(0x4A2E28)
    copper = rgb(0xA8481C)
    legs = trousers(b, r=(0.128, 0.112, 0.114), hip=(0.190, 0.160), fold=0.013, seed=71, pocket=False, low=0.225, boot=1.10)[2]
    rows = [(0.605, 0.262, 0.226, -0.020), (0.68, 0.262, 0.226, -0.020), (0.80, 0.248, 0.212, -0.020), (0.925, 0.224, 0.194, -0.016), (1.03, 0.240, 0.200, -0.010), (1.15, 0.250, 0.194, -0.010), (1.24, 0.226, 0.166, -0.012), (1.31, 0.160, 0.132, -0.010), (1.37, 0.110, 0.104, -0.004)]
    torso, sleeves, skin_ = jacket(b, rows, legs, r=(0.108, 0.100, 0.094), sleeve=0.002, body=0.002, seed=16, over=0.016, join=0.035)
    belt = lambda p: ramp(0.034, 0.060, np.abs(p[:, 1] - 0.925))
    sash = lambda p: np.maximum(ramp(0.030, 0.050, np.abs((p - V(0, 1.125, 0)) @ unit(V(0.68, -0.73, 0)))), ramp(0.95, 0.93, p[:, 1]))

    def locks(p):
        """The rows of fur: how high they stand, and how near the end of a lock each point is. They lie down below the belt and the sash."""
        a = np.arctan2(p[:, 0], p[:, 2] + 0.015)
        one, k1 = shag(1.40 - p[:, 1], a * 0.215, 0.098, 0.090, 0.040, 2)
        one = one * belt(p) * sash(p) * ramp(1.36, 1.31, p[:, 1])
        two, k2 = 0, 0
        for n, k in (("L", 1), ("R", -1)):
            s, c, h = b.at[f"arm.{n}"], b.at[f"fore.{n}"], b.at[f"hand.{n}"]
            d1, d2 = unit(c - s), unit(h - c)
            x = np.where((p - c) @ unit(d1 + d2) < 0, (p - c) @ d1, (p - c) @ d2)
            side = unit(np.cross(d1, V(0, 0, 1)))
            q = p - c - x[:, None] * d1
            high, near = shag(x + 0.40, np.arctan2(q[:, 2], q @ side) * 0.105, 0.088, 0.082, 0.034, 5)
            high = high * ramp(0.185, 0.170, x)
            mine = p[:, 0] * k > 0
            two, k2 = np.where(mine, high, two), np.where(mine, near, k2)
        on = np.exp(-(np.minimum(sleeves(p, 1), sleeves(p, -1)) - torso(p)) / 0.02).clip(0, 50)
        on = on / (1 + on)
        return one * (1 - on) + two * on, k1 * (1 - on) + k2 * on
    arms = sleeves

    def all_(p):
        d = skin_(p)
        near = np.abs(d) < 0.09
        out = d.copy()
        if near.any():
            out[near] = d[near] - locks(p[near])[0]
        return out
    boot = boots(m, dark, wine, red, legs, size=1.10)
    bindings(m, rgb(0x2A2030), gold, boot, size=1.12)
    m.shade = V(0.52, 0.47, 0.60)
    m.soft("trousers", legs, V(-0.46, 0.18, -0.26), V(0.46, 0.92, 0.30), 420, red, [], w=b.legs, small=90, hide=lambda p: np.maximum(np.minimum(torso(p) + 0.03, np.minimum(boot(p), boot(flip(p))) + 0.03), -9.0) - 9.0 * (p[:, 1] > 0.70))

    def wear(p):
        w = b.coat(p, torso, arms, hem=1.0, low=0.88)
        k = ramp(-0.02, -0.12, p[:, 2]) * ramp(0.86, 0.72, p[:, 1])
        w = w * (1 - k[:, None])
        w[:, 22] += k
        return w

    def fur_tone(p, n, c):
        # Cool and darker below, warm above.
        return mix(c * V(0.80, 0.78, 0.88), c, ramp(-0.7, 0.6, n[:, 1] + 0.5 * n[:, 2] * 0)) * (1 - 0.06 * ramp(0.75, 0.60, p[:, 1]))[:, None]
    def coat_tone(p, n, c):
        k = locks(p)[1]
        c = mix(c * V(0.84, 0.80, 0.86), c * 1.10, ramp(0.0, 0.65, k))
        return fur_tone(p, n, c)

    def hem(p):
        a = np.arctan2(p[:, 0], p[:, 2] + 0.02) * 0.24
        return 0.590 + 0.055 * np.abs(2 * ((a / 0.095) % 1) - 1) - p[:, 1]
    whole = lambda p: smax(0.006, all_(p), hem(p))
    m.soft("coat", whole, V(-0.72, 0.56, -0.34), V(0.72, 1.42, 0.34), 1620, white * 0.94, [], w=wear, small=250, cell=0.0115, hide=lambda p: np.minimum(skin_.ends(p), np.maximum(legs(p) + 0.06, 0.66 - p[:, 1])), small_hide=lambda p: np.maximum(legs(p) + 0.06, 0.66 - p[:, 1]), tone=coat_tone, ridge=1.3, even=0.9)
    # Fur at the hem and around the hands.
    pts, ways = around((0, 0.925, -0.016), 0.42, 20)
    m.strap("belt", (pts, ways), V(0, 1, 0), torso, 0.030, 0.012, red, b.torso, loop=True, edge=wine, lift=0.008)
    pts, ways = around((0, 0.925, -0.016), 0.42, 8)
    m.strap("belt", (pts, ways), V(0, 1, 0), torso, 0.032, 0.020, red, b.torso, loop=True, edge=wine, near=False, small=True, lift=0.026)
    buckle = lambda p: smax(0.004, box(p, V(0, 0.925, 0.208), (0.046, 0.042, 0.016), 0.010), -box(p, V(0, 0.925, 0.227), (0.024, 0.020, 0.020), 0.004))
    m.soft("belt", buckle, V(-0.07, 0.86, 0.15), V(0.07, 0.99, 0.24), 90, gold, [], w=b.torso, small=10, cell=0.006)
    # A sash from the shoulder to the belt, in front and behind.
    for k in (1, -1):
        t = np.linspace(0, 1, 8)
        pts = np.stack([mix(0.185, -0.190, t), mix(1.300, 0.950, t), 0 * t + 0.42 * k], -1)
        m.strap("sash", (pts, np.broadcast_to(V(0, 0, -k), pts.shape)), V(0.68, -0.73, 0), torso, 0.032, 0.012, red, b.torso, edge=wine, lift=0.008)
        m.strap("sash", (pts[::7], np.broadcast_to(V(0, 0, -k), pts[::7].shape)), V(0.68, -0.73, 0), torso, 0.034, 0.030, red, b.torso, near=False, small=True, lift=0.016)
    face_fn = face(m, rgb(0xE2A27E), None, jaw=1.12, nose=1.35, blush=0.30, faces=240, small=36)
    goggles(m, rgb(0x3AA0FF), wine)
    gloves(m, dark, red, None, size=1.12, fat=1.10, wrist=0.096)

    mop(m, copper, face_fn, 170, 30, long=0.012)
    # The beard, with a moustache on top.
    def beard(p):
        q = (p - HEAD) / K
        side = np.abs(q[:, 0])
        a = np.abs(p * V(1, 0, 0)) + p * V(0, 1, 1)
        jaw = ell(p, head_at(0, -0.078, 0.045), V(0.098, 0.070, 0.082) * K)
        main = cap(p, head_at(0, -0.095, 0.085), V(0, 1.225, 0.195), 0.082, 0.050, flat=((0, 0, 1), 0.75))
        end = cap(p, V(0, 1.225, 0.195), V(0, 1.130, 0.205), 0.050, 0.014)
        cheek = cap(a, head_at(0.092, 0.000, 0.010), head_at(0.070, -0.070, 0.055), 0.022 * K, 0.034 * K)
        d = smin(0.020, jaw, main, end, cheek)
        lock = np.abs(np.sin(side * 62 + 3.0 * noise(p, 0.07, 6) + 5 * (HEAD[1] - p[:, 1]))) ** 0.8
        d = d - 0.011 * (lock - 0.5) * ramp(0.02, -0.06, q[:, 1])
        lash = cap(a, head_at(0.004, -0.040, 0.128), head_at(0.052, -0.058, 0.108), 0.0175 * K, 0.0150 * K)
        curl = cap(a, head_at(0.052, -0.058, 0.108), head_at(0.082, -0.036, 0.088), 0.0150 * K, 0.0050 * K)
        return smin(0.005, d, smin(0.008, lash, curl))

    def beard_bones(p):
        w = b.zero(p)
        x, y = ramp(1.44, 1.35, p[:, 1]) * ramp(0.02, 0.10, p[:, 2]), ramp(1.33, 1.22, p[:, 1])
        w[:, 5], w[:, 18], w[:, 19] = 1 - x, x * (1 - y), x * y
        return w
    # The upper lip is darker, so that one sees a mouth.
    m.soft("beard", beard, V(-0.18, 1.08, -0.06), V(0.18, 1.60, 0.27), 560, copper, [], w=beard_bones, small=80, cell=0.0085, hide=lambda p: np.minimum(face_fn(p) + 0.004, all_(p) + 0.03), ridge=2.4, tone=lambda p, n, c: c * mix(np.ones(3), V(1.18, 1.12, 1.0), ramp(1.30, 1.13, p[:, 1])))
    # The hat: a red crown, a rim of white fur, and two flaps for the ears.
    crown = lambda p: smax(0.012, ell(p, head_at(0, 0.066, -0.014), V(0.119, 0.140, 0.130) * K) - folds(p, np.arctan2(p[:, 0], p[:, 2] - HEAD[2]) * 0.1, 0.10, 0.004, 3), 0.045 * K - (p - HEAD)[:, 1])
    m.soft("hat", crown, HEAD - V(0.18, 0.05, 0.20), HEAD + V(0.18, 0.24, 0.18), 180, red, [], w="head", small=40, cell=0.010, hide=lambda p: (p - HEAD)[:, 1] - 0.05)

    def rim(p):
        q = (p - HEAD) / K
        ring = np.hypot(q[:, 0] / 0.121, (q[:, 2] + 0.012) / 0.131) * 0.126
        at = 0.074 + 0.10 * np.maximum(q[:, 2], 0) + 0.10 * np.minimum(q[:, 2], 0)
        d = np.hypot((ring - 0.128) * 1.35, (q[:, 1] - at) * 0.85) - 0.030
        # The fur stands up higher over the forehead.
        front = box(p, head_at(0, 0.108, 0.112), V(0.066, 0.040, 0.020) * K, 0.018, axes_of((0, 0.25, 1)))
        a = np.arctan2(q[:, 0], q[:, 2])
        return smin(0.012, d * K, front) - shag(0.40 - q[:, 1], a * 0.15, 0.060, 0.058, 0.016, 3)[0]

    def flap(p, k):
        return cap(p, head_at(0.118 * k, 0.050, -0.012), head_at(0.150 * k, -0.075, -0.004), 0.034 * K, 0.044 * K, flat=((1, 0.3 * k, 0), 0.62)) - shag(1.8 - p[:, 1], p[:, 2] + 0.5, 0.062, 0.050, 0.016, 4)[0]
    brim = lambda p: smin(0.010, rim(p), flap(p, 1), flap(p, -1))

    def brim_bones(p):
        w = b.only(p, "head")
        k = ramp(0.045, -0.02, (p - HEAD)[:, 1] / K) * ramp(0.10, 0.12, np.abs(p[:, 0]))
        w[:, 5] = 1 - k
        w[:, 20], w[:, 21] = k * (p[:, 0] > 0), k * (p[:, 0] <= 0)
        return w
    m.soft("hat", brim, HEAD - V(0.25, 0.18, 0.21), HEAD + V(0.25, 0.22, 0.22), 420, white * 0.92, [], w=brim_bones, small=74, cell=0.0105, hide=lambda p: np.minimum(crown(p), face_fn(p)) + 0.006, tone=fur_tone, ridge=1.8)
    board(m, 2.5, red)
    return m


ART = [art_juno, art_taro, art_wren, art_mads, art_pilar, art_bo]
RIDERS = [juno, taro, wren, mads, pilar, bo]


def main():
    args = sys.argv[1:]
    folder = args[0] if args else os.path.join(HERE, "..", "data")
    for i in [int(a) for a in args[1:]] or range(len(RIDERS)):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        RIDERS[i]().finish(folder, i, *picture_of(*ART[i]()))


main()
