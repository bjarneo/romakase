"""Put a track together: the road, the things beside it, the floor and the light. This writes the files that the game reads.

    data/map_N.txt      the nodes of the road, the short ways, and where boxes, arrows, stars and lamps are
    data/map_N.png      the meshes, with their light (kit.write_png)
    data/floor_N.webp   the floor with its light

`python art/map_N.py` builds everything, `python art/map_N.py plan` draws only the plan of the road, which is quick.
"""
import os
import struct
import sys
import tempfile

import numpy as np

import kit
from kit import DATA, V, Mesh, body_of, empty, linear, rgb, unit, write_png
from light import Light, finish, tone
from road import STEP, branch, left_of, way

OUT = os.environ.get("OUT", tempfile.gettempdir())


class Track:
    def __init__(s, number, road, surface=0xC9A06A, line=0xF6EBD0, dash=0xF6EBD0, walls=(0xE8503A, 0xF6EBD0), side=0x8A6238, thick=0.7, wall_r=0.62, dash_every=8):
        s.number, s.road, s.ways = number, road, []
        s.look = dict(surface=surface, line=line, dash=dash, walls=walls, side=side, thick=thick, wall_r=wall_r, dash_every=dash_every)
        s.still, s.half, s.tiny = [], [], []
        s.boxes, s.pads, s.stars, s.glows, s.marks, s.notes = [], [], [], [], [], []
        # Round places that `scatter` leaves empty: x, z and radius.
        s.keep = []
        s.lamps, s.floor_ = [], None
        s.room, s.eye, s.parts, s.count = [], None, [], {}
        # The far view shows the floor too, but not when the floor is a table with an end.
        s.island = False
        s.start = 0.0
        s.plan_only = "plan" in sys.argv
        # The least light, so that no place is black.
        s.low = .1
        s.quick = "quick" in sys.argv

    # Things.
    def put(s, m, at=(0, 0, 0), turn=0.0, size=1.0, tip=0.0, roll=0.0, far=True):
        """A thing that never moves. The game hides it when it is far away: with far=False soon, with far="mid" later."""
        (s.half if far == "mid" else s.still if far else s.tiny).append(m.move(at, size, turn, tip, roll))
        up = sys._getframe(1)
        while "map_" not in up.f_code.co_filename and up.f_back:
            up = up.f_back
        line = up.f_lineno
        s.count[line] = s.count.get(line, 0) + len(m.f)

    def mid(s, m, at=(0, 0, 0), turn=0.0, size=1.0, tip=0.0, roll=0.0):
        s.put(m, at, turn, size, tip, roll, far="mid")

    def small(s, m, at=(0, 0, 0), turn=0.0, size=1.0, tip=0.0, roll=0.0):
        s.put(m, at, turn, size, tip, roll, far=False)

    def around(s, things, eye, real=()):
        """The room: it gives shadows and the far view from `eye`, and the game does not draw it. The names in `real` are also things of the track."""
        s.eye = eye
        for name, m in things.items():
            s.room.append((m, name in real))
            if name in real:
                s.put(m)

    def part(s, name, m, at, turn=0.0, size=1.0):
        """A thing that the game moves. It gets the light of its first place, and it turns around `at`."""
        s.parts.append((name, m.move((0, 0, 0), size, turn), V(*at)))

    def short(s, a, b, side, mid, wide=4.6):
        s.ways.append(branch(s.road, a, b, side, mid, wide))
        return s.ways[-1]

    def box_row(s, far, n=4, road=None):
        """Surprise boxes across the road."""
        r = road or s.road
        w = r.wide[r.i(far)] - 1.6
        for k in range(n):
            s.boxes.append(r.spot(far, -w + 2 * w * k / max(1, n - 1) if n > 1 else 0, 1.0))

    def pad(s, far, side=0.0, road=None):
        r = road or s.road
        s.pads.append((*r.spot(far, side, 0.06), float(r.yaw[r.i(far)]), r))

    def star(s, far, side=0.0, up=1.2, road=None):
        s.stars.append((road or s.road).spot(far, side, up))

    def glow(s, at, color, size):
        """A soft light around a lamp, which the game draws over the picture."""
        s.glows.append((*at, size, *rgb(color)))

    def mark(s, name, *numbers):
        """A place that the game needs, such as where a train goes."""
        s.marks.append((name, *numbers))

    def lights(s, points, colors, r=0.55, glow=3.2, wire=0x20242E, hang=1.2, power=9.0):
        """A string of little lamps between points."""
        n = 0
        for a, b in zip(points[:-1], points[1:]):
            a, b = V(*a), V(*b)
            k = max(2, int(np.linalg.norm(b - a) / 6))
            q = [a + (b - a) * t - V(0, hang * 4 * t * (1 - t), 0) for t in np.linspace(0, 1, k + 1)]
            s.put(kit.tube(q, 0.12, wire, around=3, seg=k, close=False), far=False)
            for w in q[:-1]:
                c = colors[n % len(colors)]
                n += 1
                s.put(kit.ball((r * .8, r * 1.15, r * .8), c, 6, 4).shine(power), w - V(0, r, 0))
                s.glow(w - V(0, r, 0), c, glow)

    def free(s, at, r):
        """Is there room for a round thing on the ground, beside all roads and in the floor?"""
        x, z = at[0], at[2]
        for o in [s.road, *s.ways]:
            d = np.hypot(o.x - x, o.z - z)
            if (d < o.wide + r + 2.4).any():
                return False
        for m in s.still + s.half:
            if m.low[1] < 4 and m.low[0] - r < x < m.high[0] + r and m.low[2] - r < z < m.high[2] + r and m.high[0] - m.low[0] < 90:
                return False
        return all(np.hypot(q[0] - x, q[1] - z) > r + q[2] for q in s.keep)

    def scatter(s, things, n, seed=1, near=9.5, far=20.0, y=0.0, inside=None):
        """Small things beside the road, where there is room for them."""
        rng = np.random.default_rng(seed)
        put = 0
        for k in range(n * 12):
            if put >= n:
                break
            m = things[put % len(things)]
            r = max(m.high[0] - m.low[0], m.high[2] - m.low[2]) / 2
            at = s.road.spot(rng.uniform(0, s.road.long), rng.choice([-1, 1]) * rng.uniform(near + r, far + r))
            if inside and not (inside[0] + r < at[0] < inside[2] - r and inside[1] + r < at[2] < inside[3] - r):
                continue
            if s.free(at, r):
                s.small(m, (at[0], y, at[2]), rng.uniform(0, 360))
                s.keep.append((at[0], at[2], r))
                put += 1

    # The road.
    def covered(s, r, others, side, extra):
        """Nodes of a road whose wall on this side lies on another road."""
        l = left_of(r.yaw)
        p = np.stack([r.x, r.y + r.lift, r.z], -1) + (l + np.stack([0 * r.x, np.tan(r.bank), 0 * r.x], -1)) * (side * (r.wide + 0.6))[:, None]
        out = np.zeros(r.n, bool)
        for o in others:
            k, d, h = o.nearest(p, tall=4)
            ok = (np.abs(d) < o.wide[k] + extra) & (np.abs(h) < 3.0)
            if not o.closed:
                ok &= (k > 1) & (k < o.n - 2)
            out |= ok
        return out

    def road_mesh(s):
        L = s.look
        out = empty()
        for r in [s.road, *s.ways]:
            others = [s.road, *s.ways]
            others.remove(r)
            own = r is s.road
            p = np.stack([r.x, r.y + r.lift, r.z], -1)
            skip = np.zeros(r.n, bool)
            if not own:
                k, d, h = s.road.nearest(p, tall=4)
                skip = (np.abs(d) + r.wide < s.road.wide[k] + 0.3) & (np.abs(h) < 1)
            low = 0.0 if own else -0.03
            surf = L["surface"] if own else L.get("short", kit.mix(L["surface"], L["line"], 0.25))
            e = 0.55
            half = max(1, 2 if own else 1)
            if own:
                # The dashes lie between the two halves, so that they do not make the road dark in the bake.
                out.add(r.band(-r.wide + e, -0.28, low, low, surf, half, skip))
                out.add(r.band(0.28, r.wide - e, low, low, surf, half, skip))
                every = L["dash_every"]
                line = lambda i: i // max(1, every // 2) % 2 == 0
                out.add(r.band(-0.28, 0.28, low, low, L["dash"], 1, skip, dash=line))
                out.add(r.band(-0.28, 0.28, low, low, surf, 1, skip, dash=lambda i: not line(i)))
            else:
                out.add(r.band(-r.wide + e, r.wide - e, low, low, surf, 2, skip))
            for sd in (1, -1):
                c = s.covered(r, others, sd, -0.2)
                a, b = (r.wide - e, r.wide) if sd > 0 else (-r.wide, -r.wide + e)
                out.add(r.band(a, b, low, low, L["line"], 1, skip | c))
                out.add(r.wall(sd, L["wall_r"], [rgb(w) for w in L["walls"]] if own else [rgb(w) for w in L["walls"]][::-1], skip | c, low))
                if L["thick"]:
                    d = sd * (r.wide + 1.45)
                    m = r.band(d, d, low + 0.35, low - L["thick"], L["side"], 1, skip | c)
                    if len(m.f):
                        # The outer side of the board looks away from the road.
                        l = left_of(r.yaw)
                        k, dd, h = r.nearest(m.p)
                        want = l[k] * sd
                        g = np.cross(m.p[m.f[:, 1]] - m.p[m.f[:, 0]], m.p[m.f[:, 2]] - m.p[m.f[:, 0]])
                        back = (g * want[m.f[:, 0]]).sum(1) < 0
                        m.f[back] = m.f[back][:, ::-1]
                        m.n = want
                        out.add(m)
            # The end of a ramp and the edge behind a hole.
            for i in range(r.n):
                j = (i + 1) % r.n
                if r.hole[i] != r.hole[j] and L["thick"]:
                    k = i if r.hole[j] else j
                    f = way(r.yaw[k]) * (1 if r.hole[j] else -1)
                    l = left_of(r.yaw[k]) * (r.wide[k] + 1.4)
                    c = p[k]
                    deep = V(0, max(r.lift[k], 0) + L["thick"], 0)
                    q = [c + l - deep, c - l - deep, c - l, c + l]
                    m = Mesh(q, [(0, 1, 2), (0, 2, 3)], [f] * 4, L["line"])
                    g = np.cross(V(*m.p[1]) - m.p[0], V(*m.p[2]) - m.p[0])
                    if g @ f < 0:
                        m.f = m.f[:, ::-1]
                    out.add(m)
        return out

    def props(s, make, every=16.0, low=1.6, base=0.0, skip=(), wide=6):
        """Stand something under the parts of the road that are high: make(height, k) gives a mesh of that height."""
        n = 0
        for r in [s.road, *s.ways]:
            m = max(1, int(round(every / STEP)))
            for i in range(m // 2, r.n, m):
                if r.hole[i] or any(a <= i * STEP <= b for a, b in skip) and r is s.road:
                    continue
                near = [r.i(i * STEP + q) for q in np.arange(-wide, wide + 1, STEP)]
                high = (r.y + r.lift)[near].min() - np.abs(np.tan(r.bank[near])).max() * r.wide[i] - s.look["thick"] - base
                if high < low:
                    continue
                at = V(r.x[i], base, r.z[i])
                # Nothing stands on another part of the road.
                bad = False
                for o in [s.road, *s.ways]:
                    d = np.hypot(o.x - at[0], o.z - at[2])
                    own = o is r
                    k = np.where((d < o.wide + 3.2) & (o.y + o.lift < r.y[i] - 2.5))[0]
                    bad |= len(k) > 0
                if bad:
                    continue
                s.put(make(high, n), at, turn=np.degrees(r.yaw[i]))
                n += 1

    # Files.
    def plan(s):
        from PIL import Image, ImageDraw
        size = 1000
        allx = np.concatenate([[r.x.min() - 10, r.x.max() + 10] for r in [s.road, *s.ways]] + ([[s.floor_[0], s.floor_[2]]] if s.floor_ else []))
        allz = np.concatenate([[r.z.min() - 10, r.z.max() + 10] for r in [s.road, *s.ways]] + ([[s.floor_[1], s.floor_[3]]] if s.floor_ else []))
        k = (size - 40) / max(np.ptp(allx), np.ptp(allz))
        f = lambda x, z: (20 + (x - allx.min()) * k, 20 + (z - allz.min()) * k)
        im = Image.new("RGB", (size, size), 0x2A2030)
        d = ImageDraw.Draw(im)
        for m in s.still + s.half + s.tiny:
            q = m.p[m.f].mean(1)
            high = np.clip(m.p[:, 1].max() / 40, 0, 1)
            c = tuple(int(v * 255) for v in (rgb(0x5A5070) * (1 - high) + rgb(0xC0B0D0) * high))
            x0, z0 = f(m.low[0], m.low[2])
            x1, z1 = f(m.high[0], m.high[2])
            d.rectangle((x0, z0, x1, z1), outline=c)
        hi = max(s.road.y.max(), 1)
        for r in [s.road, *s.ways]:
            for i in np.argsort(r.y):
                x, y = f(r.x[i], r.z[i])
                w = r.wide[i] * k
                h = r.y[i] / hi
                c = (40, 40, 40) if r.hole[i] else (int(90 + 160 * h), 130, int(220 - 150 * h)) if r is s.road else (120, 220, 120)
                d.ellipse((x - w, y - w, x + w, y + w), fill=c)
        for r in [s.road, *s.ways]:
            for i in range(0, r.n, 10):
                x, y = f(r.x[i], r.z[i])
                d.text((x - 8, y - 5), f"{int(i * STEP)}", fill=(255, 255, 255) if r is s.road else (0, 0, 0))
        for b in s.boxes:
            x, y = f(b[0], b[2])
            d.rectangle((x - 3, y - 3, x + 3, y + 3), fill=(255, 210, 40))
        for b in s.stars:
            x, y = f(b[0], b[2])
            d.ellipse((x - 4, y - 4, x + 4, y + 4), fill=(80, 255, 120))
        for b in s.pads:
            x, y = f(b[0], b[2])
            d.ellipse((x - 4, y - 4, x + 4, y + 4), fill=(255, 80, 200))
        im.save(f"{OUT}/plan_{s.number}.png")
        print("  triangles by line:", " ".join(f"{k}:{v}" for k, v in sorted(s.count.items(), key=lambda q: -q[1])[:14]))
        r = s.road
        tight = np.abs(r.bow).max()
        slope = np.abs(np.gradient(r.y)) / STEP
        print(f"track {s.number}: {r.long:.0f} units, smallest radius {1 / max(tight, 1e-6):.0f} at {np.abs(r.bow).argmax() * STEP:.0f}, steepest {slope.max():.2f} at {slope.argmax() * STEP:.0f}, x {r.x.min():.0f}..{r.x.max():.0f}, z {r.z.min():.0f}..{r.z.max():.0f}, y {r.y.min():.0f}..{r.y.max():.0f}")
        for w in s.ways:
            a, b = w.span
            print(f"  short way: {w.long:.0f} units in place of {((b - a) % r.n) * STEP:.0f}, smallest radius {1 / max(np.abs(w.bow).max(), 1e-6):.0f}, steepest {(np.abs(np.gradient(w.y)) / STEP).max():.2f}")
        # Two parts of the road at the same height must not touch.
        p = np.stack([r.x, r.y, r.z], -1)
        for i in range(0, r.n, 3):
            q = (np.arange(r.n) - i) % r.n
            far = (q > 14) & (q < r.n - 14)
            d2 = np.hypot(p[:, 0] - p[i, 0], p[:, 2] - p[i, 2])
            bad = far & (d2 < r.wide + r.wide[i] + 2.5) & (np.abs(p[:, 1] - p[i, 1]) < 6)
            if bad.any():
                print(f"  too near: {i * STEP:.0f} and {np.where(bad)[0][0] * STEP:.0f}")

    def check(s, all_):
        """Nothing may stand in the way of the cars or of the camera."""
        t = all_.p[all_.f]
        area = np.linalg.norm(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]), axis=-1) / 2
        rng = np.random.default_rng(1)
        n = np.minimum(np.ceil(area * 0.8).astype(int) + 1, 4000)
        k = np.repeat(np.arange(len(t)), n)
        a, b = rng.random(len(k)), rng.random(len(k))
        a, b = np.where(a + b > 1, 1 - a, a), np.where(a + b > 1, 1 - b, b)
        p = t[k, 0] + (t[k, 1] - t[k, 0]) * a[:, None] + (t[k, 2] - t[k, 0]) * b[:, None]
        for r in [s.road, *s.ways]:
            i, d, h = r.nearest(p, tall=7.5)
            top = np.where(r.roof[i] > 0, r.roof[i] - 0.1, 7.5)
            bad = (np.abs(d) < r.wide[i] - 0.1) & (h > 0.35) & (h < top)
            if bad.any():
                where = np.unique(i[bad]) * STEP
                q = p[bad][len(p[bad]) // 2]
                print(f"  in the way of {'the road' if r is s.road else 'a short way'}: {len(where)} nodes at {[int(x) for x in where[:: max(1, len(where) // 12)]]}, such as {np.round(q)}")

    def build(s, light, samples=128):
        s.plan()
        if s.plan_only:
            return
        road = s.road_mesh()
        still = kit.join(empty(), *s.still) if s.still else empty()
        tiny = kit.join(empty(), *s.tiny) if s.tiny else empty()
        half = kit.join(empty(), *s.half) if s.half else empty()
        s.check(kit.join(still, half, tiny))
        # The start: a band of squares across the road.
        r = s.road
        lines = empty()
        for a in range(2):
            for b in range(12):
                w = r.wide[r.i(s.start)] - 0.6
                q = [r.spot(s.start + a * 1.0 + da - 0.0, -w + 2 * w * (b + db) / 12, 0.05) + V(0, 0, 0) for da, db in ((0, 0), (0, 1), (1, 1), (1, 0))]
                f0 = way(r.yaw[r.i(s.start)])
                base = r.spot(s.start, 0, 0.05)
                l = left_of(r.yaw[r.i(s.start)])
                q = [base + f0 * (a + da) * 1.1 + l * (-w + 2 * w * (b + db) / 12) for da, db in ((0, 0), (1, 0), (1, 1), (0, 1))]
                m = Mesh(q, [(0, 1, 2), (0, 2, 3)], [(0, 1, 0)] * 4, 0xFFFFFF if (a + b) % 2 else 0x241C2C)
                g = np.cross(m.p[1] - m.p[0], m.p[2] - m.p[0])
                if g[1] < 0:
                    m.f = m.f[:, ::-1]
                lines.add(m)
        road.add(lines)
        road.shine(s.look.get("shine", .1))
        if s.quick:
            samples = 24
        moved = [m.move(at) for _, m, at in s.parts]
        parts = [road, still, half, tiny, *moved]
        whole = kit.join(*parts)
        o = light.thing(whole)
        for m, real in s.room:
            if not real:
                light.thing(m)
        floor_light = None
        if s.floor_:
            x0, z0, x1, z1, paint, y = s.floor_
            light.floor(x0, z0, x1, z1, paint, y)
        room = DATA / f"room_{s.number}.webp"
        if s.eye and ("room" in sys.argv or not room.exists()):
            from pano import far_view
            hide = [o] + ([light.ground[0]] if s.floor_ and s.island else [])
            far_view(light, s.eye, s.number, hide=hide)
        l = light.bake(o, whole, samples)
        c = finish(whole, l, s.low)
        whole = Mesh(whole.p, whole.f, whole.n, c)
        first = 0
        chunks = []
        for m, far in zip(parts, [1, 1, 3, 0] + [2] * len(moved)):
            n = len(m.p)
            part = Mesh(whole.p[first:first + n], m.f, m.n, whole.c[first:first + n])
            first += n
            if far == 2:
                k = len([1 for _, f in chunks if f == 2])
                chunks.append((part.move(-s.parts[k][2]), 2))
            else:
                chunks += [(q, far) for q in s.pieces(part, 74.0 if far else 60.0)]
        scale = 64
        out = struct.pack("<HH", len(chunks), scale)
        for q, far in chunks:
            out += struct.pack("<B", int(far)) + body_of(q, scale, False)
        size = write_png(DATA / f"map_{s.number}.png", out)
        if s.floor_:
            from PIL import Image
            pic, _ = light.bake_floor(max(16, samples // 3), s.low)
            Image.fromarray((np.clip(pic, 0, 1) * 255).astype("u1")).save(DATA / f"floor_{s.number}.webp", quality=76, method=6)
        s.words(whole, l)
        print(f"  {len(road.f)} triangles of road, {len(still.f)} large, {len(half.f)} middle, {len(tiny.f)} small, {sum(len(m.f) for m in moved)} moving, {len(chunks)} pieces, {size // 1024} KB")

    def pieces(s, m, cell):
        if not len(m.f):
            return []
        mid = m.p[m.f].mean(1)
        key = np.floor(mid[:, [0, 2]] / cell).astype(int)
        out = []
        for k in np.unique(key, axis=0):
            f = m.f[(key == k).all(1)]
            out.append(Mesh(m.p, f, m.n, m.c).tidy())
        # Tiny pieces go to their neighbour.
        out.sort(key=lambda q: -len(q.f))
        big = [q for q in out if len(q.f) >= 90]
        for q in out:
            if len(q.f) >= 90:
                continue
            if not big:
                big.append(q)
                continue
            c = q.p.mean(0)
            min(big, key=lambda b: np.linalg.norm(b.p.mean(0) - c)).add(q)
        return big

    def words(s, whole, l):
        """The text file: `l` is the light on all corners, which gives the light for the cars."""
        from scipy.spatial import cKDTree
        near = cKDTree(whole.p)
        text = [f"track {s.number} {s.road.n} {s.start:.1f}"]
        for r in [s.road, *s.ways]:
            if r is not s.road:
                a, b = r.span
                text.append(f"way {r.n} {a} {b} {r.side}")
            p = np.stack([r.x, r.y + r.lift, r.z], -1)
            q = np.where(r.hole[:, None] > 0, 1, 0)
            light = np.zeros((r.n, 3))
            for d in (-0.5, 0, 0.5):
                w = p + left_of(r.yaw) * (r.wide * d)[:, None]
                dist, k = near.query(w, 4)
                light += l[k].mean(1) / 3
            for i in np.where(r.hole)[0]:
                light[i] = light[(i - 14) % r.n] * .5 + light[(i + 14) % r.n] * .5
            from scipy.ndimage import gaussian_filter1d
            light = gaussian_filter1d(light, 2.0, axis=0, mode=r.mode)
            c = np.clip(tone(light * 0.8), 0.2, 1)
            for i in range(r.n):
                text.append(f"{r.x[i]:.2f} {r.y[i] + r.lift[i]:.2f} {r.z[i]:.2f} {r.yaw[i]:.4f} {np.tan(r.bank[i]):.3f} {r.wide[i]:.2f} {r.hole[i]} {r.roof[i]:.1f} {c[i, 0]:.2f} {c[i, 1]:.2f} {c[i, 2]:.2f}")
        for b in s.boxes:
            text.append("box " + " ".join(f"{v:.2f}" for v in b))
        for b in s.pads:
            text.append("pad " + " ".join(f"{v:.3f}" for v in b[:4]))
        for b in s.stars:
            text.append("star " + " ".join(f"{v:.2f}" for v in b))
        for b in s.glows:
            text.append("glow " + " ".join(f"{v:.2f}" for v in b))
        for name, m, at in s.parts:
            text.append(f"part_{name} " + " ".join(f"{v:.2f}" for v in at))
        for name, *v in s.marks:
            text.append(name + " " + " ".join(f"{x:.3f}" for x in v))
        if s.floor_:
            text.append("floor " + " ".join(f"{v:.1f}" for v in (*s.floor_[:4], s.floor_[5])))
        (DATA / f"map_{s.number}.txt").write_text("\n".join(text) + "\n")

    def floor(s, x0, z0, x1, z1, paint, y=0.0, size=1024):
        """The ground: paint(x, z) gives the colours of the screen for two arrays of places."""
        if s.quick or s.plan_only:
            size = 512
        x = x0 + (np.arange(size) + .5) / size * (x1 - x0)
        z = z0 + (np.arange(size) + .5) / size * (z1 - z0)
        xx, zz = np.meshgrid(x, z)
        c = paint(xx, zz) if callable(paint) else rgb(paint)
        s.floor_ = (x0, z0, x1, z1, np.broadcast_to(c, (size, size, 3)).copy(), y)
