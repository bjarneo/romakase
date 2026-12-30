"""The road of a track: a band that goes through points, with ramps, holes, short ways and soft walls."""
import numpy as np
from scipy.interpolate import CubicSpline, PchipInterpolator
from scipy.ndimage import gaussian_filter1d

from kit import Mesh, V, empty, mix, rgb, unit

STEP = 2.0


def way(yaw):
    return np.stack([np.sin(yaw), 0 * yaw, np.cos(yaw)], -1)


def left_of(yaw):
    return np.stack([np.cos(yaw), 0 * yaw, -np.sin(yaw)], -1)


class Road:
    """Points are (x, y, z) or (x, y, z, half width). A closed road goes back to its first point."""

    def __init__(s, points, wide=6.5, closed=True, bank=1.0):
        q = np.array([(*p, wide) if len(p) == 3 else p for p in points], float)
        s.closed = closed
        if closed:
            q = np.vstack([q, q[:1]])
        t = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q[:, [0, 2]], axis=0), axis=1) ** 0.75)])
        fine = np.linspace(0, t[-1], 6000)
        xz = CubicSpline(t, q[:, [0, 2]], bc_type="periodic" if closed else "natural")(fine)
        if closed:
            tt = np.concatenate([t[:-1] - t[-1], t, t[1:] + t[-1]])
            hw = np.vstack([q[:-1, [1, 3]], q[:, [1, 3]], q[1:, [1, 3]]])
        else:
            tt, hw = t, q[:, [1, 3]]
        yw = PchipInterpolator(tt, hw)(fine)
        far = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(xz, axis=0), axis=1))])
        n = int(round(far[-1] / STEP))
        at = np.linspace(0, far[-1], n + 1)
        if closed:
            at = at[:-1]
        f = lambda a: np.interp(at, far, a)
        mode = "wrap" if closed else "nearest"
        s.x, s.z = f(xz[:, 0]), f(xz[:, 1])
        s.y, s.wide = gaussian_filter1d(f(yw[:, 0]), 2.2, mode=mode), gaussian_filter1d(f(yw[:, 1]), 2, mode=mode)
        s.long = far[-1]
        s.n = len(s.x)
        s.mode = mode
        s.turned()
        s.bank = np.clip(gaussian_filter1d(s.bow, 3, mode=mode) * 7.0 * bank, -0.2, 0.2)
        # The lower side of a leaning road stays at its height, so that it does not dip into the floor.
        s.y = s.y + gaussian_filter1d(np.abs(np.tan(s.bank)) * (s.wide + .6), 2, mode=mode)
        s.lift = np.zeros(s.n)
        s.hole = np.zeros(s.n, int)
        s.roof = np.zeros(s.n)
        s.marks = {}
        # Where the control points are, for marks in the scripts.
        s.at_point = [float(np.interp(a, fine, far)) for a in t[: len(points)]]

    def turned(s):
        if s.closed:
            dx, dz = np.roll(s.x, -1) - np.roll(s.x, 1), np.roll(s.z, -1) - np.roll(s.z, 1)
        else:
            dx, dz = np.gradient(s.x), np.gradient(s.z)
        s.yaw = np.unwrap(np.arctan2(dx, dz))
        ext = np.concatenate([[s.yaw[-1]], s.yaw, [s.yaw[0]]])
        ext[0] -= np.round((ext[0] - s.yaw[0]) / (2 * np.pi)) * 2 * np.pi if s.closed else ext[0] - s.yaw[0]
        ext[-1] -= np.round((ext[-1] - s.yaw[-1]) / (2 * np.pi)) * 2 * np.pi if s.closed else ext[-1] - s.yaw[-1]
        s.bow = (ext[2:] - ext[:-2]) / (2 * STEP)

    def i(s, far):
        k = int(round(far / STEP))
        return k % s.n if s.closed else max(0, min(s.n - 1, k))

    def jump(s, far, high=2.2, long=12, gap=0):
        """A ramp that ends at `far`, and a hole behind it."""
        m = int(round(long / STEP))
        for q in range(m + 1):
            k = (q / m)
            s.lift[s.i(far - long + q * STEP)] += high * k ** 1.5
        for q in range(1, int(round(gap / STEP)) + 1):
            s.hole[s.i(far + q * STEP)] = 1
        # The edge of a ramp is a hard end, also without a hole.
        if gap == 0:
            s.hole[s.i(far + STEP)] = 1

    def under(s, a, b, high):
        """A roof over the road from a to b."""
        for q in range(int((b - a) / STEP) + 1):
            s.roof[s.i(a + q * STEP)] = high

    def spot(s, far, side=0.0, up=0.0):
        """A place on the road, or above it. `side` goes to the left."""
        i = s.i(far)
        l = left_of(s.yaw[i])
        return V(s.x[i], s.y[i] + s.lift[i], s.z[i]) + l * side + V(0, np.tan(s.bank[i]) * side + up, 0)

    def turn(s, far):
        """The direction of the road there, in degrees, for `move`."""
        return float(np.degrees(s.yaw[s.i(far)]))

    def nearest(s, p, y=None, tall=9.0):
        """For places (n, 3): the node, the way to the left, and the height over the road."""
        p = np.asarray(p, float).reshape(-1, 3)
        out = np.full(len(p), -1), np.full(len(p), 1e9), np.full(len(p), 1e9)
        best = np.full(len(p), 1e18)
        for a in range(0, len(p), 4000):
            q = p[a:a + 4000]
            d2 = (q[:, 0, None] - s.x) ** 2 + (q[:, 2, None] - s.z) ** 2
            top = s.y + s.lift
            # A road can go over itself, so the height counts too.
            dy = q[:, 1, None] - top
            cost = d2 + np.where(dy < -1.5, 900 + dy * dy, np.where(dy > tall, (dy - tall) ** 2 + 100, 0))
            i = cost.argmin(1)
            l, w = left_of(s.yaw[i]), way(s.yaw[i])
            dx, dz = q[:, 0] - s.x[i], q[:, 2] - s.z[i]
            side = dx * l[:, 0] + dz * l[:, 2]
            along = dx * w[:, 0] + dz * w[:, 2]
            out[0][a:a + 4000], out[1][a:a + 4000] = i, np.where(np.abs(along) > STEP * 1.6, np.sqrt(d2[np.arange(len(q)), i]) * np.sign(side + 1e-9), side)
            out[2][a:a + 4000] = q[:, 1] - top[i] - np.tan(s.bank[i]) * side
            best[a:a + 4000] = cost[np.arange(len(q)), i]
        return out

    # ------------------------------------------------------------------------------------------------ the mesh
    def stations(s):
        """The nodes that the mesh needs: more of them where the road bends."""
        keep, last = [], None
        for i in range(s.n):
            nxt, prv = (i + 1) % s.n, (i - 1) % s.n
            hard = s.hole[i] != s.hole[nxt] or s.hole[i] != s.hole[prv] or s.lift[i] != 0
            bend = abs(s.bow[i])
            rise = abs(s.y[nxt] - 2 * s.y[i] + s.y[prv]) if 0 < i < s.n - 1 else 0
            gap = 1 if hard or bend > .035 or rise > .05 else 2 if bend > .012 or rise > .02 else 3
            if last is None or i - last >= gap or i == s.n - 1:
                keep.append(i)
                last = i
            elif hard and keep[-1] != i:
                keep.append(i)
                last = i
        return keep

    def band(s, d0, d1, up0=0.0, up1=0.0, c=0xFFFFFF, parts=1, skip=None, c2=None, dash=None):
        """A strip of the road between two ways to the left. `skip` tells for a node whether the strip ends there."""
        ks = s.stations()
        rows, p, n, f, col = {}, [], [], [], []
        at = V(0, 0, 0) + np.stack([s.x, s.y + s.lift, s.z], -1)
        l = left_of(s.yaw)
        slope = np.gradient(s.y + s.lift) if not s.closed else (np.roll(s.y + s.lift, -1) - np.roll(s.y + s.lift, 1)) / 2
        for i in ks:
            up = unit(V(0, 1, 0) - way(s.yaw[i]) * slope[i] / STEP - l[i] * np.tan(s.bank[i]))
            a, b = (d0[i] if np.ndim(d0) else d0), (d1[i] if np.ndim(d1) else d1)
            ds, us = np.linspace(a, b, parts + 1), np.linspace(up0, up1, parts + 1)
            side = l[i] + V(0, np.tan(s.bank[i]), 0)
            face = unit(np.cross(way(s.yaw[i]), side * (b - a) + up * (up1 - up0)))
            if face @ up < -1e-6 or (abs(face @ up) < 1e-6 and False):
                face = -face
            rows[i] = len(p)
            for d, u in zip(ds, us):
                p.append(at[i] + side * d + up * u)
                n.append(face)
                col.append(rgb(c))
        pairs = list(zip(ks, ks[1:] + ks[:1])) if s.closed else list(zip(ks, ks[1:]))
        for q, (i, j) in enumerate(pairs):
            if s.hole[i] or s.hole[j] or (skip is not None and skip[i] and skip[j]):
                continue
            if dash is not None and not dash(i):
                continue
            a, b = rows[i], rows[j]
            for k in range(parts):
                f += [(a + k, a + k + 1, b + k + 1), (a + k, b + k + 1, b + k)]
        if not f:
            return empty()
        m = Mesh(p, f, n, np.array(col))
        g = np.cross(m.p[m.f[:, 1]] - m.p[m.f[:, 0]], m.p[m.f[:, 2]] - m.p[m.f[:, 0]])
        back = (g * m.n[m.f[:, 0]]).sum(1) < 0
        m.f[back] = m.f[back][:, ::-1]
        return m.tidy()

    def wall(s, side, r, colors, skip, up=0.0, thick=0.75, every=14.0):
        """A soft tube along one side: three faces are enough. Its colours change every few units."""
        ks = [i for i in s.stations()]
        l = left_of(s.yaw)
        at = np.stack([s.x, s.y + s.lift, s.z], -1)
        p, n, f, col, rows = [], [], [], [], {}
        shape = [(-1.0, -0.35, (-1, 0.15)), (-0.5, 0.85, (-0.45, 0.9)), (0.5, 0.85, (0.45, 0.9)), (1.0, -0.9, (1, 0.1))]
        piece = max(1, int(round(every / STEP)))
        def row(i, c):
            first = len(p)
            sd = l[i] + V(0, np.tan(s.bank[i]), 0)
            for d, u, (nd, nu) in shape:
                p.append(at[i] + sd * side * (s.wide[i] + thick * (1 + d)) + V(0, up + r * (u + 0.35), 0))
                n.append(unit(sd * side * nd + V(0, nu, 0)))
                col.append(rgb(c))
            return first
        pairs = list(zip(ks, ks[1:] + ks[:1])) if s.closed else list(zip(ks, ks[1:]))
        last = None
        for i, j in pairs:
            if s.hole[i] or s.hole[j] or skip[i] or skip[j]:
                last = None
                continue
            c = colors[(i // piece) % len(colors)]
            a = last[1] if last and last[0] == i and last[2] is c else row(i, c)
            b = row(j, c)
            last = (j, b, c)
            for k in range(len(shape) - 1):
                f += [(a + k, a + k + 1, b + k + 1), (a + k, b + k + 1, b + k)]
        if not f:
            return empty()
        m = Mesh(p, f, n, np.array(col))
        g = np.cross(m.p[m.f[:, 1]] - m.p[m.f[:, 0]], m.p[m.f[:, 2]] - m.p[m.f[:, 0]])
        back = (g * m.n[m.f].sum(1)).sum(1) < 0
        m.f[back] = m.f[back][:, ::-1]
        return m.tidy()


def branch(main, a, b, side, mid, wide=4.6, y=None):
    """A short way from `a` to `b` of the main road, through the points `mid`. It leaves and comes back on `side`: 1 is the left, -1 the right."""
    out = []
    for far, more in ((a, 0), (a + 7, 0.25), (a + 14, 0.8)):
        i = main.i(far)
        out.append((*main.spot(far, side * (main.wide[i] - wide + more * wide)), wide))
    back = []
    for far, more in ((b - 14, 0.8), (b - 7, 0.25), (b, 0)):
        i = main.i(far)
        back.append((*main.spot(far, side * (main.wide[i] - wide + more * wide)), wide))
    r = Road([*out, *[(*m, wide) if len(m) == 3 else m for m in mid], *back], wide, closed=False, bank=0.6)
    # In the part that both share, the short way has the height of the main road.
    p = np.stack([r.x, r.y, r.z], -1)
    k, d, h = main.nearest(p, tall=30)
    inside = np.abs(d) < main.wide[k] + 0.5
    ends = np.minimum(np.arange(r.n), np.arange(r.n)[::-1]) < 14
    top = main.y[k] + main.lift[k] + np.tan(main.bank[k]) * d
    m = (inside & ends).astype(float)
    soft = np.maximum(m, gaussian_filter1d(m, 2.5, mode="nearest"))
    r.y = r.y * (1 - soft) + top * soft
    r.y = np.where(m > 0, top, r.y)
    r.bank = r.bank * (1 - soft) + main.bank[k] * soft
    r.side = side
    r.span = (main.i(a), main.i(b))
    return r
