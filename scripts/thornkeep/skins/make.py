"""Model the skins of the large monsters in Blender and write games/thornkeep/skins.bin.

  python -m venv v && v/bin/pip install bpy scikit-image
  v/bin/python scripts/thornkeep/skins/make.py [scene.blend]

One unit is one unit of the figure in the game: x to the front, y to the left hand, z up. With a name, the finished models also go into
a Blender file."""
import json, os, subprocess, sys
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(HERE + '/../../..')
sys.path.insert(0, HERE)
from kit import *

BIND = json.loads(subprocess.check_output(['luajit', HERE + '/bind.lua', 'hydra', 'hydra_young', 'eight_heads', 'kraken_head', 'kraken_arm'], cwd=ROOT))
bpy.ops.wm.read_factory_settings(use_empty=True)
BONE = rgb(0xf1e6c8)
UP = V(0, 0, 1)

def horned(m, pts, rs, colour, tip, b, part=0, n=6):
    """A bent horn along points."""
    x = np.array(pts, float); k = len(x)
    p, f = [], []
    for i in range(k):
        d = x[min(k - 1, i + 1)] - x[max(0, i - 1)]; d /= np.linalg.norm(d)
        s = np.cross(d, UP if abs(d[2]) < .9 else V(1, 0, 0)); s /= np.linalg.norm(s); t = np.cross(d, s)
        p += [x[i] + rs[i] * (np.cos(a) * s + np.sin(a) * t) for a in np.arange(n) / n * 2 * np.pi]
        if i:
            for j in range(n):
                q = (j + 1) % n; o = (i - 1) * n
                f += [[o + j, o + q, o + n + q], [o + j, o + n + q, o + n + j]]
    p.append(x[-1]); f += [[(k - 1) * n + j, (k - 1) * n + (j + 1) % n, len(p) - 1] for j in range(n)]
    p, f = np.array(p), np.array(f)
    g = normals(p, f); mid = np.repeat(x, n, 0)
    if (g[:-1] * (p[:-1] - mid)).sum() < 0: f = f[:, ::-1]
    u = np.append(np.repeat(np.linspace(0, 1, k), n), 1)
    m.add(Mesh(p, f, c=mix(np.broadcast_to(colour, p.shape), tip, step(.45, 1, u)), part=part, w=rigid(len(p), b)))

def tooth(m, a, b, r, bone, colour=BONE):
    p, f = spike(a, b, r, n=4); m.add(Mesh(p, f, c=colour, w=rigid(len(p), bone)))

def fin(m, line, high, lean, thick, colour, edge, w):
    """A sail along the back: a row of rays with skin between them. line holds the foot points, and high the height at each one."""
    line = np.array(line, float); k = len(line); p, f = [], []
    for i in range(k):
        up = V(0, 0, 1) * high[i] + V(-1, 0, 0) * lean * high[i]
        p += [line[i] + V(0, thick, -.4), line[i] + V(0, -thick, -.4), line[i] + up]
        if i:
            a, b = (i - 1) * 3, i * 3
            f += [[a, b, b + 2], [a, b + 2, a + 2], [a + 1, b + 2, b + 1], [a + 1, a + 2, b + 2]]
    p, f = np.array(p), np.array(f); q = p[f]; g = np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0])
    f = np.where(((g[:, 1] > 0) != (np.arange(len(f)) % 4 < 2))[:, None], f[:, ::-1], f)
    c = np.tile(np.array([colour, colour, edge]), (k, 1))
    m.add(Mesh(p, f, c=c, w=tuple(np.repeat(np.asarray(v), 3) for v in w)))

# Heads and necks ---------------------------------------------------------------------------------------------
def scales(p, s): return step(.02, .22, cells(p, s))

def neck(o):
    """A neck with its head. It lies straight along x, and its joints are the ones of necks.lua."""
    L, r, g = o['neck'], o['r'], o['g']
    J = np.array([0, .2, .39, .57, .74, .88, 1]) * L
    skin, back, belly, belly2, horn, tip, crest = (rgb(o[k]) for k in ('c', 'c2', 'belly', 'belly2', 'horn', 'tip', 'crest'))
    count = o.get('scutes', 13)
    def radius(u): return r * (1.62 - .95 * u + .28 * u * u) * (1 + .5 * (1 - step(0, .16, u)))
    def soft(a): return np.abs((a + np.pi) % (2 * np.pi) - np.pi)
    def bump(u, a):
        k = soft(a); s = (u * count + 1e-6) % 1
        low = step(1.95, 2.25, k)
        return low * r * (.13 * s - .05) + (1 - step(0, .5, k)) * r * .16
    x = []
    for i in range(count): x += [i / count * L, (i + .16) / count * L, (i + .97) / count * L]
    p, f, n, u, a = tube(L * 1.02, 0, o.get('around', 12), radius, bump, np.array(x + [L * 1.02]) * 1.0)
    k = soft(a); s = (u * count + 1e-6) % 1
    c = np.broadcast_to(skin, p.shape)
    c = mix(c, back, (1 - step(.45, 1.05, k + .35 * np.sin(u * L * 1.15) * step(.5, 1, k))))
    c = mix(c, back, .55 * (np.sin(u * L * .82) > .55) * step(2.0, 1.5, k))
    if 'ring' in o: c = mix(c, rgb(o['ring']), .7 * (np.sin(u * L * .5) > .3) * step(2.0, 1.7, k))
    if o.get('own'): c = mix(np.broadcast_to(rgb(o['own']), p.shape), c, step(.30, .55, u + .06 * np.sin(k * 5)))
    c = mix(c, np.where((np.floor(u * count + 1e-6) % 2 == 0)[:, None], belly, belly2), step(1.98, 2.14, k))
    m = Mesh(p, f, n, c, w=chain(p[:, 0], J)); m.w = (m.w[0], np.where(m.w[1] > 5, 6, m.w[1]), m.w[2])
    m.ao = 1 - .55 * step(1.9, 2.2, k) * (s < .1)
    # A row of blades on the back.
    many = o.get('rays', 9)
    for i in range(many):
        v = (i + .9) / (many + .4); z = radius(np.array(v)) * 1.05; h = o.get('high', 2.7) * (1 - .35 * v) * (1 if i % 2 == 0 else .72)
        q, e = spike((v * L + .5, 0, z - .5), (v * L - 1.7, 0, z + h), 1.25, thin=.42, n=4)
        w = chain(np.full(len(q), v * L), J)
        m.add(Mesh(q, e, c=mix(np.broadcast_to(crest, q.shape), tip, step(z + h * .35, z + h, q[:, 2])), w=w))
    # The head. All its numbers are relative to the last joint, and g is its size.
    dragon = o['head'] == 'dragon'
    H = V(L, 0, 0); long = 1.17 if dragon else 1.0
    def P(*q): return V(q[0] * long, q[1], q[2]) * g
    def skull(q):
        q = (q - H) / g; q = q / V(long, 1, 1); e = q * V(1, 1, 1); e[..., 1] = np.abs(e[..., 1])
        d = [ball(e, (.2, 0, .75), (3.5, 2.75, 2.3)), cone(e, (1.8, 0, .75), (7.2, 0, .25), 2.0, 1.28, .84), ball(e, (7.5, .62, .75), (1.1, .85, .8)),
             cone(e, (4.7, 1.25, 1.85), (-.6, 2.35, 2.75), .55, .8), ball(e, (-.7, 2.1, -.1), (2.1, 1.35, 1.7)), cone(e, (-3.6, 0, .1), (-1, 0, .5), 1.6, 2.2),
             cone(e, (3.0, 0, 1.6), (6.4, 0, 1.25), .75, .5)]
        d = join(d, .32)
        d = np.maximum(d, -ball(e, (4.2, 2.3, 1.55), (1.25, .75, .75)) * .8)            # The socket of the eye.
        d = np.maximum(d, -ball(e, (8.35, .75, .95), (.5, .32, .32)))                    # The nostril.
        d = np.maximum(d, -ball(e, (3.6, 0, -1.55), (4.6, 1.35, 1.15)))                  # The roof of the mouth.
        return d * g
    p, f, n = solid(skull, H + P(-5.6, -4, -3), H + P(9.4, 4, 4.4), .3 * g, o.get('faces', 620))
    q = (p - H) / g / V(long, 1, 1)
    face, face2, mouth = rgb(o['face']), rgb(o['c2']), rgb(o['mouth'])
    c = mix(np.broadcast_to(face, p.shape), face2, step(1.5, 2.4, q[:, 2] + .5 * noise(q, 1.1) - .1 * q[:, 0]))
    c = mix(c, belly, step(-.1, -1.0, q[:, 2]) * .8)
    c = mix(c, mouth, step(-.35, -.75, q[:, 2]) * (np.abs(q[:, 1]) < 1.3) * step(-1, .2, q[:, 0]) * (n[:, 2] < -.2))
    c = mix(c, V(18, 12, 16), step(.6, .35, np.linalg.norm((q - V(8.35, 0, .95)) * V(1, 0, 1) + (np.abs(q[:, 1:2]) - .75) * V(0, 1, 0), axis=1)))
    c = mix(c, V(20, 14, 18), .85 * step(1.15, .7, np.linalg.norm((np.abs(q) * V(0, 1, 0) + q * V(1, 0, 1) - V(4.2, 2.0, 1.55)) * V(.8, 1, 1.2), axis=1)))
    m.add(Mesh(p, f, n, c, part=1, w=rigid(len(p), 6)))
    D = V(.4, 0, -.7)                                        # The hinge of the jaw does not grow with the head.
    def jaw(q):
        q = (q - H) / g / V(long, 1, 1); e = q.copy(); e[..., 1] = np.abs(e[..., 1])
        d = join([cone(e, (-.6, 0, -1.35), (6.5, 0, -1.45), 1.75, 1.0, .72), ball(e, (6.7, 0, -1.35), (1.1, 1.05, .8)), ball(e, (-.5, 1.6, -1), (1.5, .9, 1.2))], .25)
        return np.maximum(d, -ball(e, (3.6, 0, -.35), (4.4, 1.15, .95))) * g
    p, f, n = solid(jaw, H + P(-3.4, -3.4, -4), H + P(8.6, 3.4, 1), .3 * g, o.get('faces', 620) * 2 // 5)
    q = (p - H) / g / V(long, 1, 1)
    c = mix(np.broadcast_to(face, p.shape), belly, step(-1.3, -2.0, q[:, 2]))
    c = mix(c, mouth, (n[:, 2] > .25) * (np.abs(q[:, 1]) < 1.05) * step(-1, 0, q[:, 0]) * step(7.1, 6.6, q[:, 0]))
    m.add(Mesh(p, f, n, c, part=2, w=rigid(len(p), 7)))
    for d in (-1, 1):
        for x, y, l in ((7.3, .75, 1.75), (6.0, 1.15, 1.1), (4.6, 1.4, 1.35), (3.2, 1.6, .95)): tooth(m, H + P(x, d * y, -.55), H + P(x + .15, d * y * 1.04, -.55 - l), .4 * g, 6)
        for x, y, l in ((6.7, .85, 1.3), (5.3, 1.1, .85), (3.9, 1.25, 1.0)): tooth(m, H + P(x, d * y, -1.1), H + P(x, d * y * 1.1, -1.1 + l), .34 * g, 7)
        for pts, rs in o['horns']: horned(m, [H + P(a, d * b, c) for a, b, c in pts], [q * g for q in rs], horn, tip, 6)
        # The frill: three rays with skin between them.
        if o.get('frill'):
            z = o['frill']; hub = [(-1.5, 2.3, 1.7), (-1.9, 2.5, .3), (-1.7, 2.1, -1.2)]; end = [(-4.6 * z, 2.6 + 2.6 * z, 3.2 * z + .8), (-5.4 * z, 2.6 + 3.2 * z, .1), (-4.4 * z, 2.2 + 2.3 * z, -3.0 * z)]
            mid = [(-3.3 * z, 2.5 + 1.9 * z, 1.5 * z), (-3.2 * z, 2.4 + 1.9 * z, -1.3 * z)]
            t = [H + P(a, d * b, c) for a, b, c in hub + end + mid]
            F = [[0, 3, 6], [0, 6, 1], [6, 4, 1], [1, 4, 7], [1, 7, 2], [7, 5, 2]]; a = np.array(t); F = np.array(F)
            both = np.vstack([a, a + V(-.12, -.12 * d, 0)]); G = np.vstack([F, F[:, ::-1] + len(a)])
            cc = np.array([crest * .75] * 3 + [tip] * 3 + [crest] * 2)
            m.add(Mesh(both, G, c=np.vstack([cc, cc * .7]), w=rigid(len(both), 6)))
    if o.get('mane'):
        for i in range(7):
            a = -.9 + i * .3
            m_ = rgb(o['mane'])
            horned(m, [H + P(-1.6, 1.9 * np.sin(a), 1.2 + 1.7 * np.cos(a)), H + P(-4.4, 3.2 * np.sin(a), 2.0 + 2.6 * np.cos(a)), H + P(-7.4 + .6 * (i % 2), 3.6 * np.sin(a), 1.2 + 2.6 * np.cos(a))], [.9 * g, .75 * g, .15 * g], m_, m_ * .7, 6, n=4)
        for d in (-1, 1):
            horned(m, [H + P(7.3, d * .9, .1), H + P(8.6, d * 2.3, -.6), H + P(7.2, d * 3.8, -2.2), H + P(5.2, d * 4.4, -2.6)], [.3 * g, .28 * g, .22 * g, .1 * g], horn, tip, 6, n=4)
    light(m, 7)
    back = [straight((x, 0, 0)) for x in J[:6]] + [straight(H), straight(H + D)]
    return m, back

# Bodies ------------------------------------------------------------------------------------------------------
def places(name): return [np.array(q[9:12]) for q in BIND[name]]

def trunk(o):
    name = o['name'] + '_body'
    at = places(name); back = [inverse(q) for q in BIND[name]]
    BODY, CHEST, RUMP = at[:3]; big = o['H'] / 6.2; L, W, H, leg = o['L'], o['W'], o['H'], o['leg']
    n = (len(at) - 12) ; tails, links = o['tails'], o['links']; T = [at[15 + t * links:15 + t * links + links] for t in range(tails)]
    hill = 'moss' in o
    def bones(p):
        d = {}
        d[0] = ball(p, BODY + V(-.5, 0, -.2), (L * .95, W * .98, H * .95))
        d[1] = join([ball(p, CHEST + V(-.5, 0, .3), (8.6 * big, W * 1.13, H * 1.12)), ball(p, CHEST + V(1.4 * big, 0, 1.6 * big), (5.6 * big, W * 1.18, H * .8))], .8 * big)
        d[2] = ball(p, RUMP + V(.4, 0, .1), (7.8 * big, W * .96, H * .98))
        for l in range(4):
            a, b, c = at[3 + l * 3:6 + l * 3]; s = 1 if l % 2 == 0 else -1; hind = l < 2
            d[3 + l * 3] = join([cone(p, a + V(0, 0, .4), b, 4.4 * leg, 2.9 * leg), ball(p, a + V(-.6 if hind else .4, .8 * s, .2), (4.9 * leg, 3.7 * leg, 5.2 * leg))], .5)
            d[4 + l * 3] = cone(p, b, c + V(0, 0, .8 * leg), 2.9 * leg, 1.9 * leg)
            y = V(0, .25 * s, 0)
            toes = [cone(p, c + V(0, 0, .2), c + V(3.7 * leg, k * 2.0 * leg + s * .8, -.6 * leg), 1.7 * leg, 1.05 * leg) for k in (-1, 0, 1)]
            d[5 + l * 3] = join([ball(p, c + V(.4 * leg, 0, .1), (2.7 * leg, 2.4 * leg, 1.7 * leg))] + toes, .3)
        for t in range(tails):
            q0 = 4.9 * big if tails == 1 else 3.9
            v = o['spread'][t] if tails > 1 else 0
            r = [max(.62, q0 * (1 - .93 * ((i + 1) / (links + .5)) ** .9)) for i in range(links)]
            root = RUMP + V(-3.6 * big, v * W * .6, 0)
            for i in range(links):
                k = 15 + t * links + i
                a = T[t][i]; b = T[t][i + 1] if i + 1 < links else a + (a - T[t][i - 1]) * .8
                e = cone(p, a, b, r[i], r[i + 1] if i + 1 < links else .5)
                if i == 0: e = np.minimum(e, cone(p, root, a, q0 * 1.18, r[0]))
                d[k] = e
        return d
    keys = list(range(len(at)))
    def fn(p):
        d = bones(p); legs = [join([d[3 + l * 3], d[4 + l * 3], d[5 + l * 3]], .35) for l in range(4)]
        body = join([d[0], d[1], d[2]] + [np.min([d[15 + t * links + i] for i in range(links)], 0) for t in range(tails)], 1.0 * big)
        q = join([body] + legs, .55)
        if hill: q = q - (.9 * noise(p, 5) + .5 * noise(p, 2.2)) * step(H * .1, H * .6, p[..., 2] - BODY[2]) * step(L * 1.75, L * 1.3, np.abs(p[..., 0] - BODY[0]))
        return q
    every = np.array(at); lo = every.min(0) - V(12 * big, 9 * big, 0); hi = every.max(0) + V(16 * big, 9 * big, H * 1.6); lo[2] = -.6
    p, f, nn = solid(fn, lo, hi, .62 * big ** .5, o['faces'])
    d = bones(p); w = nearest([d[k] for k in keys], 1.1)
    c, c2, belly, belly2, moss = (rgb(o.get(k, o['c'])) for k in ('c', 'c2', 'belly', 'belly2', 'moss'))
    cell = cells(p, 2.1 * big ** .5); grain = noise(p, 2.4)
    col = mix(np.broadcast_to(c, p.shape), c2, step(.25, .75, nn[:, 2] + .5 * (grain - .5)) * (0 if hill else 1))
    stripe = np.sin(p[:, 0] * .72 / big + 1.6 * np.abs(p[:, 1]) / W + 2.2 * noise(p, 5)); trunkish = np.isin(w[0], [0, 1, 2]) | (w[0] >= 15)
    col = mix(col, c2 * .82, .75 * step(.35, .6, stripe) * trunkish * step(-.35, .1, nn[:, 2]))
    if hill:
        top = step(.12, .45, nn[:, 2] + .5 * (grain - .5)) * step(-H * .2, H * .25, p[:, 2] - BODY[2]) * np.isin(w[0], [0, 1, 2, 3, 6, 9, 12])
        col = mix(col, mix(np.broadcast_to(moss, p.shape), rgb(o['moss2']), step(.4, .65, noise(p + 9, 3.6))), top)
        tail = w[0] >= 15; col = mix(col, rgb(o['ring']), .6 * tail * (np.sin(p[:, 0] * .8 + p[:, 1] * .5) > .2))
    low = step(-.35, -.65, nn[:, 2]) * np.isin(w[0], [0, 1, 2]) + 0
    # Plates on the chest and the belly.
    plate = step(.1, .5, np.abs(nn[:, 0]) + -nn[:, 2]) * step(W * .62, W * .5, np.abs(p[:, 1])) * (nn[:, 2] < .25) * np.isin(w[0], [0, 1]) * (p[:, 0] > CHEST[0] - 6 * big)
    band = np.floor(p[:, 2] / (1.75 * big) + .2 * p[:, 0] / big)
    col = mix(col, np.where((band % 2 == 0)[:, None], belly, belly2), np.maximum(low, plate))
    m = Mesh(p, f, nn, col, w=w)
    m.ao = (1 - .45 * step(.14, .03, cell) * (1 - np.maximum(low, plate))) * (1 - .5 * plate * (((p[:, 2] / (1.75 * big) + .2 * p[:, 0] / big) % 1) < .16))
    horn, tip, crest = rgb(o['horn']), rgb(o['tip']), rgb(o['crest'])
    for l in range(4):
        q = at[5 + l * 3]; s = 1 if l % 2 == 0 else -1
        for k in (-1, 0, 1):
            a = q + V(4.2 * leg, k * 2.15 * leg + s * .8, -.3 * leg)
            horned(m, [a, a + V(1.4 * leg, k * .3, -.1), a + V(2.6 * leg, k * .45, -1.0 * leg)], [.85 * leg, .6 * leg, .12], BONE, BONE * .8, 5 + l * 3, n=5)
    if tails == 1 and o.get('blades'):
        # Blades along the back and the tail.
        line = [CHEST + V(1, 0, H * 1.3)] + [CHEST + V(-3.5 * big, 0, H * 1.2), BODY + V(1.0 * big, 0, H * 1.0), BODY + V(-2.6 * big, 0, H * .98), RUMP + V(.4 * big, 0, H * .98), RUMP + V(-3.6 * big, 0, H * .86), RUMP + V(-6.6 * big, 0, H * .58)]
        own = [1, 1, 0, 0, 2, 2, 2]
        for i in range(links - 1):
            for e in (0, .5): line.append(T[0][i] * (1 - e) + T[0][i + 1] * e + V(0, 0, 4.9 * big * (1 - .93 * ((i + 1 + e) / links) ** .9) * .95)); own.append(15 + i)
        for i, (a, b) in enumerate(zip(line[1:], own[1:])):
            h = o['blades'] * (1.0 - .55 * i / len(line)) * (1 if i % 2 == 0 else .7)
            q, e = spike(a + V(.9, 0, -1.2), a + V(-1.9 * big, 0, h), 1.75 * big * (1 - .4 * i / len(line)), thin=.36, n=4)
            m.add(Mesh(q, e, c=mix(np.broadcast_to(crest, q.shape), tip, step(a[2] + h * .3, a[2] + h, q[:, 2])), w=rigid(len(q), b)))
    if hill: garden(m, o, BODY, CHEST, RUMP, fn)
    light(m, 9 * big ** .5)
    return m, back

def garden(m, o, BODY, CHEST, RUMP, fn):
    """Rocks and small pines on the back of the serpent."""
    L, W, H = o['L'], o['W'], o['H']
    def top(x, y):
        z = np.linspace(BODY[2], BODY[2] + H * 2, 160); d = fn(np.stack([np.full(160, x), np.full(160, y), z], -1)); return z[np.argmax(d > 0)]
    for i, (x, y, g) in enumerate(((-.62, .28, 1.15), (-.1, -.12, 1.5), (-.75, -.36, .95), (.3, .42, 1.05), (-.3, .62, .8), (.12, -.62, .8), (-1.05, .05, .9))):
        x, y = BODY[0] + x * L, y * W; z = top(x, y); b = 0 if abs(x - BODY[0]) < L * .5 else 1 if x > BODY[0] else 2
        horned(m, [(x, y, z - 1), (x, y, z + 3 * g)], [.7 * g, .5 * g], rgb(0x4a3626), rgb(0x4a3626), b, n=5)
        for k, (h, r, t) in enumerate(((1.8, 3.1, 5.2), (4.4, 2.5, 4.9), (6.9, 1.8, 5.0))):
            q, e = spike((x, y, z + h * g), (x, y, z + (h + t) * g), r * g, side=(1, 0, 0), n=7)
            q[:-1, 2] += .5 * g * (np.arange(7) % 2) - .3 * g
            col = mix(np.broadcast_to(rgb(o['pine']) * .8, q.shape), rgb(o['pine']) * 1.35, V(*[0] * 7, 1)); m.add(Mesh(q, e, c=col, w=rigid(len(q), b)))
    for x, y, r in ((.34, .66, 3.2), (.02, .8, 2.3), (-.42, -.75, 3.0), (.42, -.42, 2.6), (-.85, .55, 2.6)):
        x, y = BODY[0] + x * L, y * W; z = top(x, y); C = V(x, y, z)
        def rock(p): return np.maximum(ball(p, C, (r, r * .85, r * .9)), np.max([(p - C) @ (V(*k) / np.linalg.norm(k)) - r * .72 for k in ((1, .4, .8), (-.8, 1, .7), (-.3, -1, .9), (.2, .1, 1), (1, -1, .1))], 0)) - .25 * noise(p, 1.2)
        p, f, n = solid(rock, C - r * 1.4, C + r * 1.4, r / 7, 90)
        b = 0 if abs(x - BODY[0]) < L * .5 else 1 if x > BODY[0] else 2
        m.add(Mesh(p, f, n, mix(np.broadcast_to(rgb(o['rock']), p.shape), rgb(o['moss']), step(.55, .75, noise(p, 1.5) * .6 + n[:, 2] * .4)), w=rigid(len(p), b)))

# The kraken --------------------------------------------------------------------------------------------------
SKIN, DARK, PALE, SPOT, SUCK, HOLE = (rgb(k) for k in (0x9a3a34, 0x4e1c30, 0xd98a6c, 0xc65a40, 0xf4dcc0, 0x7c3038))

def flesh(p, n, up, size=1.0):
    """The skin of the kraken: dark on the back, warm at the sides, pale below, with spots. up is 1 on the back and -1 below."""
    a = noise(p, 9 * size); b = noise(p + 31, 3.2 * size)
    c = mix(np.broadcast_to(SKIN, p.shape), DARK, step(-.05, .75, up + .9 * (a - .5) + .35 * (b - .5)))
    c = mix(c, PALE, step(-.25, -.75, up + .3 * (b - .5)))
    s = cells(p, 5.2 * size)
    return mix(c, SPOT, .8 * step(.42, .56, s) * step(-.4, .1, up))

def sucker(m, at, n, d, r, w):
    """A cup with a pale rim and a dark middle. n is the way out of the skin."""
    d = d - (d @ n) * n; d /= np.linalg.norm(d); t = np.cross(n, d); k = 8; p = []
    for h, q in ((-.25, 1.0), (.42, 1.0), (.5, .72), (.12, .42)): p += [at + r * (h * n + q * (np.cos(a) * d + np.sin(a) * t)) for a in np.arange(k) / k * 2 * np.pi]
    p.append(at + r * .02 * n); f = []
    for l in range(3):
        for j in range(k): i = (j + 1) % k; f += [[l * k + j, l * k + i, l * k + k + i], [l * k + j, l * k + k + i, l * k + k + j]]
    f += [[3 * k + j, 3 * k + (j + 1) % k, 4 * k] for j in range(k)]
    c = np.vstack([np.tile(SUCK * .8, (k, 1)), np.tile(SUCK, (2 * k, 1)), np.tile(HOLE, (k + 1, 1))])
    m.add(Mesh(np.array(p), np.array(f), c=c, w=tuple(np.full(len(p), q[0]) for q in w)))

def arm(length, joints, radius, rings, around, cups, tip, back):
    """An arm along x with two rows of suckers on its inner side, which is -z. Behind the last joint, the tip curls."""
    x = np.concatenate([np.linspace(0, 1, rings) ** .92])
    def bump(u, a): return radius(u) * (.05 * np.sin(u * length * .9) + .07 * np.cos(2 * a))
    p, f, n, u, a = tube(length, rings, around, radius, bump, x * length)
    up = np.cos(a); c = flesh(p * V(1, 1.4, 1.4), n, up, .8)
    c = mix(c, DARK, .55 * (np.sin(u * length * .42 + .8 * np.sin(a * 2)) > .55) * step(-.1, .4, up))
    m = Mesh(p, f, n, c, w=chain(p[:, 0], joints))
    # Warts on the back.
    rnd = np.random.default_rng(4)
    for i in range(int(length / 4.2)):
        v = (i + .5) * 4.2 / length * .82; e = rnd.uniform(-1.0, 1.0); r = radius(np.array(v)) ; b = V(0, np.sin(e), np.cos(e)); o = V(v * length, 0, 0) + b * r * .98
        q, g = spike(o - b * .4, o + b * r * .2 + V(-.4, 0, 0), max(.45, r * .2), side=(1, 0, 0), n=5)
        m.add(Mesh(q, g, c=mix(np.broadcast_to(SKIN, q.shape), SPOT, V(*[0] * 5, 1)), w=chain(np.full(len(q), v * length), joints)))
    v = cups[0]
    side = 0
    while v < cups[1]:
        r = float(radius(np.array(v / length))); q = r * .43
        for d in (-1, 1):
            e = .5 * d; o = V(0, np.sin(e), -np.cos(e)); X = v + (q * .95 if d > 0 else 0)
            rr = float(radius(np.array(X / length)))
            sucker(m, V(X, 0, 0) + o * rr * .97, o, V(1, 0, 0), q, chain(np.array([X]), joints))
        v += max(1.1, q * 2.35)
    if tip:
        # The tip bends to the back while it stays on its last bone.
        s = np.clip((m.p[:, 0] - tip[0]) / (length - tip[0]), 0, 1); h = length - tip[0]
        z = m.p[:, 2].copy(); a = s * tip[1]; R = h / tip[1]
        far = m.p[:, 0] > tip[0]
        m.p[:, 0] = np.where(far, tip[0] + (R - z) * np.sin(a), m.p[:, 0]); m.p[:, 2] = np.where(far, R - (R - z) * np.cos(a), z)
        nx, nz = m.n[:, 0].copy(), m.n[:, 2].copy(); m.n[:, 0] = nx * np.cos(a) - nz * np.sin(a); m.n[:, 2] = nx * np.sin(a) + nz * np.cos(a)
    light(m, 6)
    return m, back

def kraken():
    back = [inverse(q) for q in BIND['kraken_body']]; MANTLE, FACE, BILL, JAW = 0, 1, 2, 3
    def folds(p, C):
        q = p - C; a = np.arctan2(q[..., 1], q[..., 2] + 1e-9); return np.sin(a * 9 + .035 * q[..., 0] + 2 * noise(p, 26)) * step(.05, .5, np.hypot(q[..., 1], q[..., 2]) / 30)
    def mantle(p):
        d = join([ball(p, (-20, 0, 30), (34, 32, 31)), ball(p, (-42, 0, 38), (29, 28, 27)), ball(p, (-55, 0, 27), (19.5, 20, 19)), ball(p, (-38, 0, 8), (34, 32, 22))], 3.5)
        return d + .9 * folds(p, V(-34, 0, 24)) - 1.1 * step(.35, .6, cells(p, 8.5)) * step(.3, .8, noise(p + 7, 14))
    def face(p):
        e = p.copy(); e[..., 1] = np.abs(e[..., 1])
        roots = [cone(p, (34, 0, -4), (40 + 17 * np.cos(t), 17 * np.sin(t), -2.5), 13, 10) for a in (.5, 1.25, 1.95) for t in (a, -a)]
        d = join([ball(p, (8, 0, 9), (31, 28, 23)), ball(e, (22, 21, 17), (12.5, 11, 13)), cone(e, (33, 14, 28), (15, 26, 31), 3.6, 5.4), cone(e, (32, 22, 7.5), (18, 31, 11), 3.4, 3.8),
                  cone(p, (26, 0, 21), (36, 0, 13), 9, 8)] + roots, 2.6)
        d = np.maximum(d, -ball(e, (30.5, 28.5, 19), (9.5, 10.5, 9.5)))
        return np.maximum(d, -ball(p, (46, 0, 6), (13, 11, 9.5))) + .35 * np.sin(p[..., 0] * .8) * step(14, 24, p[..., 2])
    def fn(p): return join([mantle(p), face(p)], 3.0)
    p, f, n = solid(fn, (-84, -46, -16), (72, 46, 72), 1.5, 6200)
    c = flesh(p, n, n[:, 2] + .012 * (p[:, 2] - 14), 1.5)
    near = np.linalg.norm((p - V(46, 0, 6)) * V(.8, 1, 1.1), axis=1)
    c = mix(c, PALE, .8 * step(22, 13, near)); c = mix(c, V(60, 14, 24), step(12.5, 9.5, near))
    e = np.abs(p) * V(0, 1, 0) + p * V(1, 0, 1); c = mix(c, V(40, 14, 26), .85 * step(13.5, 10.5, np.linalg.norm(e - V(30.5, 28.5, 19), axis=1)))
    m = Mesh(p, f, n, c, w=nearest([mantle(p), face(p)], 4.0))
    m.ao = 1 - .4 * step(.35, .8, -(-folds(p, V(-34, 0, 24)))) * (m.w[0] == 0)
    # The beak: an upper half with a hook, and a lower half. They hang on their own bones.
    horn, tip = rgb(0xe6cc92), rgb(0x3c2a26)
    def shell(pts, rs, b, faces):
        def g(q): return join([cone(q, pts[i], pts[i + 1], rs[i], rs[i + 1], .82) for i in range(len(pts) - 1)], .6)
        a = np.array(pts); q, h, k = solid(g, a.min(0) - 12, a.max(0) + 12, .8, faces); u = (q[:, 0] - a[0][0]) / (a[-1][0] - a[0][0])
        m.add(Mesh(q, h, k, mix(np.broadcast_to(horn, q.shape), tip, step(.45, 1.0, u)), part=1, w=rigid(len(q), b)))
    shell([(38, 0, 8), (48, 0, 12.5), (57, 0, 10), (62, 0, 1.5)], [9.5, 8.4, 5.2, .8], BILL, 240)
    shell([(38, 0, 0), (48, 0, -1.5), (56, 0, 1.5)], [8.2, 6.4, 1.4], JAW, 140)
    # Spines on the back and shells on the skin.
    for i in range(6):
        x = -4 - i * 12.5; z = np.linspace(80, 0, 400); d = fn(np.stack([np.full(400, x), np.zeros(400), z], -1)); t = z[np.argmax(d < 0)]; l = 11 - i * .7 + 2 * (i % 2)
        horned(m, [(x, 0, t - 2), (x - l * .35, 0, t + l * .6), (x - l * 1.0, 0, t + l * .95)], [3.6, 2.2, .4], rgb(0xcf9a72), rgb(0x5a2430), MANTLE if x < 2 else FACE, n=6)
    rnd = np.random.default_rng(11)
    for cx, cy, k in ((-26, 24, 5), (-52, -18, 5), (-6, -22, 4), (-60, 12, 3)):
        for i in range(k):
            x, y = cx + rnd.uniform(-6, 6), cy + rnd.uniform(-5, 5); z = np.linspace(80, 0, 400); d = fn(np.stack([np.full(400, x), np.full(400, y), z], -1)); o = V(x, y, z[np.argmax(d < 0)])
            g = V(x + 34, y, o[2] - 20); g /= np.linalg.norm(g); r = rnd.uniform(1.7, 3.1)
            s = Mesh(np.zeros((0, 3)), np.zeros((0, 3), int), np.zeros((0, 3)), w=(np.zeros(0),) * 3); sucker(s, o + g * r * .5, g, V(0, 1, .2), r, tuple(np.array([q]) for q in (0, 0, 0)))
            s.c = np.where((s.c == HOLE).all(1)[:, None], V(46, 44, 56), V(196, 188, 176)); m.add(s)
    light(m, 16)
    return m, back

# The looks ---------------------------------------------------------------------------------------------------
HORNS = [([(-.8, 1.6, 2.3), (-3.4, 2.7, 4.0), (-6.4, 3.0, 4.6)], [.95, .62, .12]), ([(-1.2, 2.7, .2), (-3.4, 3.9, .4), (-5.2, 4.3, 1.0)], [.62, .42, .1])]
CROWN = [([(-.4, 1.5, 2.3), (-2.6, 2.7, 4.8), (-3.6, 3.2, 8.0)], [1.0, .72, .12]), ([(-1.4, 2.4, 1.6), (-4.4, 4.2, 3.0), (-7.2, 4.8, 5.2)], [.85, .6, .12]), ([(-1.2, 2.7, -.2), (-3.8, 4.4, -.4), (-6.0, 5.0, .2)], [.65, .45, .1])]
ANTLER = [([(-.6, 1.5, 2.3), (-3.2, 3.0, 4.8), (-6.8, 3.6, 7.0)], [.95, .65, .14]), ([(-2.9, 2.9, 4.5), (-2.4, 4.0, 6.6), (-2.6, 4.6, 8.0)], [.55, .38, .1])]
hydra = dict(name='hydra', L=11, W=7.8, H=6.2, leg=1.08, tails=1, links=8, neck=30, r=2.6, g=1.1, head='snake', faces=4600, blades=5.4,
             c=0x468a52, c2=0x24564a, face=0x529a5a, belly=0xe4d08a, belly2=0xcfb46c, horn=0xeadab4, tip=0x4a3a34, crest=0xb8402e, mouth=0xc03a3a, horns=HORNS, frill=1.0)
young = dict(hydra, name='young', leg=1.0, links=5, neck=20, g=1.28, faces=2000, blades=3.2, scutes=9, c=0x5a9a50, c2=0x35704a, face=0x6cb25a, belly=0xe8dc96, belly2=0xccb868, frill=.8,
             horns=[([(-.8, 1.6, 2.2), (-2.6, 2.5, 3.4), (-4.4, 2.8, 3.8)], [.8, .5, .12])], high=2.0)
eight = dict(name='eight', L=17, W=13, H=10.4, leg=1.6, tails=8, links=5, neck=36, r=3.3, g=1.2, head='dragon', faces=6400, spread=[(t - 4.5) / 3.5 for t in range(1, 9)],
             c=0x7a6444, c2=0x4e5a38, ring=0x5f7842, face=0x808a50, belly=0xccc09a, belly2=0xb4a67e, horn=0xe8dcc0, tip=0x5a4636, crest=0x55783a, mouth=0xb0302e, moss=0x5a7c3c, moss2=0x7c9a48,
             rock=0x8e8e94, pine=0x2c5a3a, horns=ANTLER, mane=0x4c6e30, rays=8)

def main():
    skins = []
    b = {k: v for k, v in hydra.items() if k != 'faces'}
    skins.append(('hydra_body', *trunk(hydra))); skins.append(('hydra_neck', *neck(b)))
    skins.append(('hydra_gold', *neck(dict(b, g=1.1 * 1.3, own=hydra['c'], c=0xe8b83c, c2=0xb87a24, face=0xf0c448, belly=0xfff0b0, belly2=0xe0b860, crest=0xd0502c, horn=0xfff0cc, tip=0x9a5a20, horns=CROWN, frill=1.15, faces=760))))
    y = {k: v for k, v in young.items() if k not in ('faces',)}
    skins.append(('young_body', *trunk(young))); skins.append(('young_neck', *neck(dict(y, rays=5))))
    e = {k: v for k, v in eight.items() if k not in ('faces',)}
    skins.append(('eight_body', *trunk(eight))); skins.append(('eight_neck', *neck(dict(e, high=2.2, crest=0x4c6e30))))
    skins.append(('kraken_body', *kraken()))
    J = [0, 20, 40, 59, 78]
    def thick(u): return 12.2 * (1 - u) ** .95 * (1 - .25 * np.sin(np.pi * u)) + .5
    skins.append(('kraken_limb', *arm(88, J, thick, 38, 12, (17, 79), (71, .35), [straight((x, 0, 0)) for x in J])))
    J = np.concatenate([[0], np.cumsum([15, 14, 13, 12, 11, 10, 9, 6.6, 5.8, 5, 4.4, 3.8])])
    def slim(u): return 9.6 * (1 - u) ** .82 * (1 - .12 * np.sin(np.pi * u)) + .45
    skins.append(('kraken_arm', *arm(J[-1] + 3, J, slim, 58, 12, (14, 106), None, [straight((x, 0, 0)) for x in J])))
    save(ROOT + '/games/thornkeep/skins.bin', skins)
    if len(sys.argv) > 1:
        for i, (name, m, _) in enumerate(skins): show(name, m, (0, i * 110, 0))
        bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(sys.argv[1]))
main()
