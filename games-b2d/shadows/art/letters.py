"""Read the outlines of letters from the font of the game, for the logo."""
import struct
from pathlib import Path


class Font:
    def __init__(self, file):
        d = self.d = Path(file).read_bytes()
        n = struct.unpack(">H", d[4:6])[0]
        self.t = {}
        for i in range(n):
            tag, _, at, long = struct.unpack(">4sIII", d[12 + 16 * i:28 + 16 * i])
            self.t[tag.decode()] = (at, long)
        self.em = self.u16(self.t["head"][0] + 18)
        self.long = self.u16(self.t["head"][0] + 50) == 1
        self.wide = self.u16(self.t["hhea"][0] + 34)
        self.map = self.cmap()

    def u16(self, at):
        return struct.unpack(">H", self.d[at:at + 2])[0]

    def i16(self, at):
        return struct.unpack(">h", self.d[at:at + 2])[0]

    def cmap(self):
        at = self.t["cmap"][0]
        out = {}
        for i in range(self.u16(at + 2)):
            sub = at + struct.unpack(">I", self.d[at + 4 + 8 * i + 4:at + 4 + 8 * i + 8])[0]
            if self.u16(sub) != 4:
                continue
            seg = self.u16(sub + 6) // 2
            for k in range(seg):
                end, start = self.u16(sub + 14 + 2 * k), self.u16(sub + 16 + 2 * seg + 2 * k)
                delta, ro = self.u16(sub + 16 + 4 * seg + 2 * k), sub + 16 + 6 * seg + 2 * k
                off = self.u16(ro)
                for c in range(start, min(end, 0x17F) + 1):
                    g = (c + delta) & 0xFFFF if off == 0 else self.u16(ro + off + 2 * (c - start))
                    if off and g:
                        g = (g + delta) & 0xFFFF
                    if g:
                        out[c] = g
        return out

    def advance(self, ch):
        g = min(self.map[ord(ch)], self.wide - 1)
        return self.u16(self.t["hmtx"][0] + 4 * g)

    def contours(self, g):
        loca, glyf = self.t["loca"][0], self.t["glyf"][0]
        a, b = (struct.unpack(">II", self.d[loca + 4 * g:loca + 4 * g + 8]) if self.long else [2 * v for v in struct.unpack(">HH", self.d[loca + 2 * g:loca + 2 * g + 4])])
        if a == b:
            return []
        p = glyf + a
        n = self.i16(p)
        if n < 0:
            out, q = [], p + 10
            while True:
                flags, sub = self.u16(q), self.u16(q + 2)
                q += 4
                if flags & 1:
                    dx, dy, q = self.i16(q), self.i16(q + 2), q + 4
                else:
                    dx, dy = struct.unpack(">bb", self.d[q:q + 2])
                    q += 2
                q += 2 if flags & 8 else 4 if flags & 0x40 else 8 if flags & 0x80 else 0
                out += [[(x + dx, y + dy, on) for x, y, on in c] for c in self.contours(sub)]
                if not flags & 0x20:
                    return out
        ends = [self.u16(p + 10 + 2 * i) for i in range(n)]
        q = p + 10 + 2 * n
        q += 2 + self.u16(q)
        flags = []
        while len(flags) <= ends[-1]:
            f = self.d[q]
            q += 1
            flags.append(f)
            if f & 8:
                flags += [f] * self.d[q]
                q += 1
        axes = []
        for short, same in ((2, 16), (4, 32)):
            v, row = 0, []
            for f in flags:
                if f & short:
                    v += self.d[q] if f & same else -self.d[q]
                    q += 1
                elif not f & same:
                    v += self.i16(q)
                    q += 2
                row.append(v)
            axes.append(row)
        pts = [(x, y, f & 1) for x, y, f in zip(axes[0], axes[1], flags)]
        out, s = [], 0
        for e in ends:
            out.append(pts[s:e + 1])
            s = e + 1
        return out

    def path(self, ch, size):
        """The outline of a letter with its base line at y = 0, from x = 0."""
        k = size / self.em
        d = ""
        for c in self.contours(self.map[ord(ch)]):
            pts = []
            for i, (x, y, on) in enumerate(c):
                nx, ny, non = c[(i + 1) % len(c)]
                pts.append((x, y, on))
                if not on and not non:
                    pts.append(((x + nx) / 2, (y + ny) / 2, 1))
            first = next(i for i, q in enumerate(pts) if q[2])
            pts = pts[first:] + pts[:first] + [pts[first]]
            d += f"M{pts[0][0] * k:.1f},{-pts[0][1] * k:.1f}"
            i = 1
            while i < len(pts):
                if pts[i][2]:
                    d += f"L{pts[i][0] * k:.1f},{-pts[i][1] * k:.1f}"
                    i += 1
                else:
                    d += f"Q{pts[i][0] * k:.1f},{-pts[i][1] * k:.1f} {pts[i + 1][0] * k:.1f},{-pts[i + 1][1] * k:.1f}"
                    i += 2
            d += "Z"
        return d, self.advance(ch) * k
