"""What all drawings of Ice Fishing share: smooth lines, thick outlines and flat tones."""
from pathlib import Path

INK = "#1d1420"
OUT = None          # the folder for the SVG files
FACTS = {}          # name of a creature: where its eyes, its fin and its mouth are


def svg(name, box, body, scale=1.0, defs=""):
    scale *= 0.58  # atlas.py makes 2 pixels for each unit at 1
    (OUT / f"{name}.svg").write_text(
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{box}" data-scale="{scale:.3f}"><defs>{defs}</defs>{body}</svg>')


def curve(pts, closed=True, t=0.5):
    """A smooth line through points. A point with a third value is a corner."""
    n = len(pts)
    p = [(q[0], q[1]) for q in pts]
    sharp = [len(q) > 2 for q in pts]
    d = f"M{p[0][0]:.1f},{p[0][1]:.1f}"
    for i in range(n if closed else n - 1):
        a, b = p[i], p[(i + 1) % n]
        z = p[(i - 1) % n] if closed or i > 0 else a
        c = p[(i + 2) % n] if closed or i + 2 < n else b
        k = t / 3 * 2
        c1 = a if sharp[i] else (a[0] + (b[0] - z[0]) * k / 2, a[1] + (b[1] - z[1]) * k / 2)
        c2 = b if sharp[(i + 1) % n] else (b[0] - (c[0] - a[0]) * k / 2, b[1] - (c[1] - a[1]) * k / 2)
        d += f" C{c1[0]:.1f},{c1[1]:.1f} {c2[0]:.1f},{c2[1]:.1f} {b[0]:.1f},{b[1]:.1f}"
    return d + (" Z" if closed else "")


def path(d, fill="none", line=None, w=0, more=""):
    s = f' stroke="{line}" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round"' if line else ""
    return f'<path d="{d}" fill="{fill}"{s} {more}/>'


def out(d, fill, w, more=""):
    """A filled form with a dark outline that lies outside of it. Half of `w` is seen."""
    return path(d, INK, INK, w, more) + path(d, fill, more=more)


_clip = 0


def inside(d, body):
    """Draw only inside a form."""
    global _clip
    _clip += 1
    return f'<clipPath id="c{_clip}"><path d="{d}"/></clipPath><g clip-path="url(#c{_clip})">{body}</g>'


def tones(d, base, dark, light, high, w, inner="", up=0.16, low=0.56, shift=0.0):
    """A body with a dark back, a light belly and a pattern. `high` is how high it is."""
    body = path(d, dark)
    body += path(d, base, more=f'transform="translate({shift},{high * up:.1f})"')
    body += path(d, light, more=f'transform="translate({shift * 2},{high * low:.1f})"') if light else ""
    return out(d, base, w * 2) + inside(d, body + inner)


def scales(x0, x1, y0, y1, step, color, op=0.5, w=2.0):
    s = ""
    row = 0
    y = y0
    while y < y1:
        x = x0 + (step / 2 if row % 2 else 0)
        while x < x1:
            s += f"M{x:.1f},{y:.1f} q{-step * .62:.1f},{step * .5:.1f} 0,{step:.1f} "
            x += step
        y += step * 0.92
        row += 1
    return path(s, "none", color, w, f'opacity="{op}"')


def shine(pts, w, op=0.85):
    return path(curve(pts, False), "none", "#fff", w, f'opacity="{op}"')


def dots(ps, r, color, op=1.0):
    return "".join(f'<circle cx="{x}" cy="{y}" r="{r if len(q) == 0 else q[0]}" fill="{color}" opacity="{op}"/>' for x, y, *q in ps)


def g(name, body, pivot="0,0"):
    return f'<g id="{name}" data-pivot="{pivot}">{body}</g>'


def fact(name, eye=(0, 0, 8), fin=(0, 0), mouth=(0, 0), long=100, high=50):
    FACTS[name] = (long, high, *eye, *fin, *mouth)


def creature(name, box, body, scale, eye, mouth, long, high, fin=None, fin_at=(0, 0)):
    """One creature that looks to the right, with (0, 0) in its middle. The eyes are drawn by the game."""
    parts = g(f"f_{name}", body)
    if fin:
        parts += g(f"fin_{name}", fin)
    svg(f"f_{name}", box, parts, scale)
    fact(name, eye, fin_at, mouth, long, high)


def write_facts(file):
    Path(file).write_text("".join(f"{k} " + " ".join(f"{v:g}" for v in q) + "\n" for k, q in FACTS.items()))
