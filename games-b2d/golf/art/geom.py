"""Shapes for the holes: put forms together, take forms away, and get clean outlines and triangles.

A form is a function of two arrays that gives the distance to its edge, below 0 inside. The outline of all forms
together is where this distance is 0. It is found on a grid, and then the corners are put back and made round.
"""
import math

import numpy as np

STEP = 5.0


# ------------------------------------------------------------------------------------------------ forms

def rect(x0, y0, x1, y1):
    cx, cy, hx, hy = (x0 + x1) / 2, (y0 + y1) / 2, abs(x1 - x0) / 2, abs(y1 - y0) / 2

    def f(x, y):
        dx, dy = np.abs(x - cx) - hx, np.abs(y - cy) - hy
        return np.hypot(np.maximum(dx, 0), np.maximum(dy, 0)) + np.minimum(np.maximum(dx, dy), 0)
    return f


def circle(cx, cy, r, sx=1.0, sy=1.0):
    return lambda x, y: (np.hypot((x - cx) / sx, (y - cy) / sy) - r) * min(sx, sy)


def ring(cx, cy, r, half):
    return lambda x, y: np.abs(np.hypot(x - cx, y - cy) - r) - half


def poly(points):
    p = np.array(points, float)

    def f(x, y):
        best = np.full(np.shape(x), 1e18)
        inside = np.zeros(np.shape(x), bool)
        for i in range(len(p)):
            (ax, ay), (bx, by) = p[i - 1], p[i]
            ex, ey = bx - ax, by - ay
            t = np.clip(((x - ax) * ex + (y - ay) * ey) / max(ex * ex + ey * ey, 1e-9), 0, 1)
            best = np.minimum(best, (x - ax - t * ex) ** 2 + (y - ay - t * ey) ** 2)
            cross = ((ay > y) != (by > y)) & (x < (bx - ax) * (y - ay) / ((by - ay) if by != ay else 1e-9) + ax)
            inside ^= cross
        d = np.sqrt(best)
        return np.where(inside, -d, d)
    return f


def join(*forms):
    def f(x, y):
        d = forms[0](x, y)
        for q in forms[1:]:
            d = np.minimum(d, q(x, y))
        return d
    return f


def path(points, half, caps=True):
    """A lane along points, with corners that are not round. `caps` makes it longer by its half width at both ends."""
    p = [np.array(q, float) for q in points]
    if caps:
        for a, b in ((0, 1), (-1, -2)):
            d = p[a] - p[b]
            p[a] = p[a] + d / np.hypot(*d) * half
    side = []
    for i in range(len(p)):
        def way(k):
            d = p[k + 1] - p[k]
            d = d / np.hypot(*d)
            return np.array([-d[1], d[0]])
        if i == 0:
            m = way(0)
        elif i == len(p) - 1:
            m = way(i - 1)
        else:
            a, b = way(i - 1), way(i)
            m = a + b
            m = m / np.dot(m, m) * 2
        side.append(m * half)
    parts = [poly([p[i] + side[i], p[i + 1] + side[i + 1], p[i + 1] - side[i + 1], p[i] - side[i]]) for i in range(len(p) - 1)]
    return join(*parts)


def smooth_loop(points, each=6):
    """A closed soft curve through points."""
    out = []
    n = len(points)
    for i in range(n):
        p0, p1, p2, p3 = (np.array(points[(i + k) % n], float) for k in (-1, 0, 1, 2))
        for k in range(each):
            t = k / each
            q = 0.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3)
            out.append((float(q[0]), float(q[1])))
    return out


def blob(cx, cy, rx, ry, seed=1, rough=0.16, n=9):
    """A soft form such as a patch of sand: points of a closed curve."""
    rnd = np.random.default_rng(seed)
    pts = []
    for i in range(n):
        a = (i + rnd.uniform(-0.2, 0.2)) / n * math.tau
        k = 1 + rnd.uniform(-rough, rough)
        pts.append((cx + math.cos(a) * rx * k, cy + math.sin(a) * ry * k))
    return smooth_loop(pts)


def oval(cx, cy, rx, ry, n=36):
    return [(cx + math.cos(i / n * math.tau) * rx, cy + math.sin(i / n * math.tau) * ry) for i in range(n)]


def box(x0, y0, x1, y1):
    return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]


def turned(x, y, long, wide, angle):
    """A box with its middle at a point, turned by an angle in degrees."""
    c, s = math.cos(math.radians(angle)), math.sin(math.radians(angle))
    return [(x + a * c - b * s, y + a * s + b * c) for a, b in ((-long / 2, -wide / 2), (long / 2, -wide / 2), (long / 2, wide / 2), (-long / 2, wide / 2))]


# ------------------------------------------------------------------------------------------------ outlines

def contour(d, x0, y0, step):
    """The closed lines where an array of distances is 0. The inside is on the right hand of the way (y goes down)."""
    ny, nx = d.shape
    d = np.where(np.abs(d) < 1e-6, 1e-6, d)
    inn = d < 0
    code = inn[:-1, :-1] * 1 + inn[:-1, 1:] * 2 + inn[1:, 1:] * 4 + inn[1:, :-1] * 8
    ways = {}

    def top(j, i):
        return ("h", j, i)

    def left(j, i):
        return ("v", j, i)
    # Edges of a cell: 0 top, 1 right, 2 bottom, 3 left. The lines go so that the inside is on one side.
    table = {1: [(3, 0)], 2: [(0, 1)], 3: [(3, 1)], 4: [(1, 2)], 5: [(3, 2), (1, 0)], 6: [(0, 2)], 7: [(3, 2)],
             8: [(2, 3)], 9: [(2, 0)], 10: [(0, 3), (2, 1)], 11: [(2, 1)], 12: [(1, 3)], 13: [(1, 0)], 14: [(0, 3)]}
    for j, i in zip(*np.nonzero((code > 0) & (code < 15))):
        edge = [top(j, i), left(j, i + 1), top(j + 1, i), left(j, i)]
        for a, b in table[int(code[j, i])]:
            ways[edge[a]] = edge[b]

    def place(e):
        k, j, i = e
        if k == "h":
            a, b = d[j, i], d[j, i + 1]
            return (x0 + (i + a / (a - b)) * step, y0 + j * step)
        a, b = d[j, i], d[j + 1, i]
        return (x0 + i * step, y0 + (j + a / (a - b)) * step)
    loops = []
    while ways:
        first, at = ways.popitem()
        line = [first]
        while at != first:
            line.append(at)
            at = ways.pop(at)
        loops.append([place(e) for e in line])
    return loops


def thin(points, tol):
    """Fewer points for the same line (closed)."""
    p = np.array(points)
    far = int(np.argmax(np.hypot(*(p - p[0]).T)))

    def run(a, b):
        if b - a < 2:
            return []
        q = p[a + 1:b]
        d = p[b % len(p)] - p[a]
        l = max(np.hypot(*d), 1e-9)
        off = np.abs(d[0] * (q[:, 1] - p[a][1]) - d[1] * (q[:, 0] - p[a][0])) / l
        k = int(np.argmax(off))
        if off[k] <= tol:
            return []
        m = a + 1 + k
        return run(a, m) + [m] + run(m, b)
    keep = [0] + run(0, far) + [far] + run(far, len(p))
    return [tuple(map(float, p[i])) for i in keep]


def _turn(a, b, c):
    u, v = (b[0] - a[0], b[1] - a[1]), (c[0] - b[0], c[1] - b[1])
    return math.atan2(u[0] * v[1] - u[1] * v[0], u[0] * v[0] + u[1] * v[1])


def corners_back(p, step):
    """The grid cuts each corner by a short piece. Put the corner back where the two long sides meet."""
    p = list(p)
    changed = True
    while changed:
        changed = False
        n = len(p)
        for i in range(n):
            a, b, c, d = p[i], p[(i + 1) % n], p[(i + 2) % n], p[(i + 3) % n]
            if math.dist(b, c) > step * 1.7 or math.dist(a, b) < step * 2.2 or math.dist(c, d) < step * 2.2:
                continue
            turn = _turn(a, b, c) + _turn(b, c, d)
            if abs(turn) < 0.35 or abs(turn) > 2.9:
                continue
            ux, uy, vx, vy = b[0] - a[0], b[1] - a[1], d[0] - c[0], d[1] - c[1]
            det = ux * vy - uy * vx
            t = ((c[0] - a[0]) * vy - (c[1] - a[1]) * vx) / det
            q = (a[0] + ux * t, a[1] + uy * t)
            if math.dist(q, b) > step * 4:
                continue
            j, k = (i + 1) % n, (i + 2) % n
            p[j] = q
            del p[k]
            changed = True
            break
    return p


def soften(p, radius):
    """Make each corner round. The small turns of a curve stay as they are."""
    out = []
    n = len(p)
    for i in range(n):
        a, b, c = p[i - 1], p[i], p[(i + 1) % n]
        turn = _turn(a, b, c)
        if abs(turn) < 0.35 or radius <= 0:
            out.append(b)
            continue
        la, lc = math.dist(a, b), math.dist(b, c)
        half = math.tan(abs(turn) / 2)
        cut = min(radius * half, la * 0.45, lc * 0.45)
        r = cut / half
        ux, uy = (a[0] - b[0]) / la, (a[1] - b[1]) / la
        s = (b[0] + ux * cut, b[1] + uy * cut)
        # The middle of the arc is beside the line.
        side = 1 if turn > 0 else -1
        mx, my = s[0] + side * uy * r, s[1] - side * ux * r
        start = math.atan2(s[1] - my, s[0] - mx)
        steps = max(2, int(math.ceil(abs(turn) / 0.13)))
        for k in range(steps + 1):
            w = start + turn * k / steps
            out.append((mx + math.cos(w) * r, my + math.sin(w) * r))
    # Two points at the same place make no line.
    return [q for i, q in enumerate(out) if math.dist(q, out[i - 1]) > 0.05]


def area(p):
    return sum(p[i - 1][0] * p[i][1] - p[i][0] * p[i - 1][1] for i in range(len(p))) / 2


def inside(q, p):
    x, y = q
    odd = False
    for i in range(len(p)):
        (ax, ay), (bx, by) = p[i - 1], p[i]
        if (ay > y) != (by > y) and x < (bx - ax) * (y - ay) / (by - ay) + ax:
            odd = not odd
    return odd


def outlines(form, box_, radius, step=STEP, tol=0.12):
    """All closed lines around a form, the outer ones and the ones around islands."""
    x0, y0, x1, y1 = box_
    xs, ys = np.arange(x0, x1 + step, step), np.arange(y0, y1 + step, step)
    gx, gy = np.meshgrid(xs, ys)
    d = form(gx + 0.013, gy + 0.017)
    out = []
    for q in contour(d, x0 + 0.013, y0 + 0.017, step):
        if len(q) < 6:
            continue
        out.append(soften(corners_back(thin(q, tol), step), radius))
    return out


# ------------------------------------------------------------------------------------------------ triangles

def triangles(outer, holes=()):
    """Cut a form with islands into triangles. `outer` and `holes` are lists of points."""
    ring_ = list(outer) if area(outer) > 0 else list(outer)[::-1]
    todo = [list(h) if area(h) < 0 else list(h)[::-1] for h in holes]
    todo.sort(key=lambda h: -max(q[0] for q in h))
    for h in todo:
        k = max(range(len(h)), key=lambda i: h[i][0])
        m = h[k]
        # A line to the right meets an edge of the ring. Connect to its corner that is free to see.
        best = None
        for i in range(len(ring_)):
            a, b = ring_[i], ring_[(i + 1) % len(ring_)]
            if (a[1] <= m[1] <= b[1] or b[1] <= m[1] <= a[1]) and a[1] != b[1]:
                x = a[0] + (m[1] - a[1]) / (b[1] - a[1]) * (b[0] - a[0])
                if x >= m[0] - 1e-9 and (best is None or x < best[0]):
                    best = (x, i)
        x, i = best
        j = (i + 1) % len(ring_)
        pick = i if ring_[i][0] > ring_[j][0] else j
        tri = [m, (x, m[1]), ring_[pick]]
        if area(tri) < 0:
            tri = tri[::-1]
        near = None
        for q in range(len(ring_)):
            v = ring_[q]
            if v == ring_[pick] or v[0] < m[0]:
                continue
            if all((tri[(z + 1) % 3][0] - tri[z][0]) * (v[1] - tri[z][1]) - (tri[(z + 1) % 3][1] - tri[z][1]) * (v[0] - tri[z][0]) >= 0 for z in range(3)):
                a = abs(math.atan2(v[1] - m[1], v[0] - m[0]))
                if near is None or a < near[0]:
                    near = (a, q)
        if near:
            pick = near[1]
        ring_ = ring_[:pick + 1] + h[k:] + h[:k + 1] + ring_[pick:]
    out = []
    p = ring_
    idx = list(range(len(p)))
    guard = 0
    while len(idx) > 3 and guard < 20000:
        guard += 1
        n = len(idx)
        done = False
        best = None
        for i in range(n):
            a, b, c = p[idx[i - 1]], p[idx[i]], p[idx[(i + 1) % n]]
            cr = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
            if cr <= 1e-7:
                if abs(cr) <= 1e-7:
                    best = (9e9, i, None)
                    break
                continue
            ok = True
            for k in idx:
                v = p[k]
                if v == a or v == b or v == c:
                    continue
                if ((b[0] - a[0]) * (v[1] - a[1]) - (b[1] - a[1]) * (v[0] - a[0]) >= -1e-9 and (c[0] - b[0]) * (v[1] - b[1]) - (c[1] - b[1]) * (v[0] - b[0]) >= -1e-9
                        and (a[0] - c[0]) * (v[1] - c[1]) - (a[1] - c[1]) * (v[0] - c[0]) >= -1e-9):
                    ok = False
                    break
            if ok:
                q = cr / (math.dist(a, b) ** 2 + math.dist(b, c) ** 2 + math.dist(a, c) ** 2)
                if best is None or q > best[0]:
                    best = (q, i, (a, b, c))
                if q > 0.12:
                    break
        if best is None:
            raise SystemExit("this form cannot be cut into triangles")
        if best[2]:
            out.append(best[2])
        del idx[best[1]]
    if len(idx) == 3:
        out.append(tuple(p[k] for k in idx))
    return out
