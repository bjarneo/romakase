"""Track 7, Doll House: in at the side door, through a large clock, up behind the house, and down from the balcony."""
from room import *

K, U = .9, 43.0
P = [(-30, .8, 104), (-78, .8, 93), (-118, .8, 63), (-134, .8, 22), (-120, .8, -11), (-78, .8, -22), (-30, .8, -17), (16, .8, -24), (62, .8, -20), (106, .8, -22), (139, .8, -46), (130, 3, -82), (88, 12, -98), (38, 24, -98), (-12, 36, -98),
     (-60, U, -92), (-90, U + .8, -64), (-78, U + .8, -30), (-34, U + .8, -14), (12, U + .8, -23), (58, U + .8, -13), (98, U + .2, 6), (122, 37, 40), (112, 28, 80), (70, 15, 104), (20, 3, 107)]
P = [(x * K, y, z) for x, y, z in P]
HX, Z0, Z1 = 102, -66, 22


def wall(x0, x1, y0, y1, holes, c, thick=2.2, back=None):
    """A wall along x with its front to +z. Holes are (middle, bottom, width, height)."""
    m = empty()
    xs = sorted({x0, x1, *[h[0] - h[2] / 2 for h in holes], *[h[0] + h[2] / 2 for h in holes]})
    ys = sorted({y0, y1, *[h[1] for h in holes], *[h[1] + h[3] for h in holes]})
    xs, ys = [x for x in xs if x0 <= x <= x1], [y for y in ys if y0 <= y <= y1]
    for a, b in zip(xs, xs[1:]):
        for p, q in zip(ys, ys[1:]):
            if any(abs((a + b) / 2 - h[0]) < h[2] / 2 and h[1] < (p + q) / 2 < h[1] + h[3] for h in holes):
                continue
            n, k = max(1, round((b - a) / 24)), max(1, round((q - p) / 18))
            m.add(patch((a, p, thick / 2), (b - a, 0, 0), (0, q - p, 0), n, k, c), patch((b, p, -thick / 2), (a - b, 0, 0), (0, q - p, 0), n, k, c if back is None else back))
            # Wallpaper: stripes, and a white board above the floor. So a wall without light is not one flat colour.
            for side, tone in ((1, c), (-1, c if back is None else back)):
                z = side * (thick / 2 + .07)
                for x in np.arange(np.ceil(a / 7) * 7, b - 2.4, 7):
                    m.add(patch((x if side > 0 else x + 2.4, p, z), (2.4 * side, 0, 0), (0, q - p, 0), 1, k, mix(tone, WHITE, .42)))
                # The strip below a door is thinner than the board, so no board crosses a door.
                if p == y0 and q - p > 3:
                    m.add(patch((a if side > 0 else b, p, z + side * .06), ((b - a) * side, 0, 0), (0, 3, 0), n, 1, WHITE))
    for h in holes:
        w, y, hh = h[2], h[1], h[3]
        for s in (-1, 1):
            m.add(rbox(1.8, hh, thick + 1.6, .4, WHITE).move((h[0] + s * w / 2, y, 0)))
        m.add(rbox(w + 3.4, 1.8, thick + 1.6, .4, WHITE).move((h[0], y + hh - .4, 0)))
        if y > y0 + 1:
            m.add(rbox(w + 4, 1.4, thick + 2.4, .4, WHITE).move((h[0], y - .8, 0)))
            m.add(rbox(1, hh, 1, .2, WHITE).move((h[0], y, 0)))
    return m


def clock_house():
    """A clock as high as a room. The road goes through its lower part along z."""
    wood, gold = 0x9A4E2E, 0xF6C452
    m = empty()
    for s in (-1, 1):
        m.add(rbox(5, 19, 9, 1, wood, (1, 2, 1)).move((s * 11, 0, 0)), rbox(6.4, 3, 10.4, .8, 0xB9683C).move((s * 11, 0, 0)))
    m.add(rbox(29, 3, 11, 1, 0xB9683C, (2, 1, 1)).move((0, 18.6, 0)), rbox(23, 15.6, 9, 2, wood, (2, 1, 1)).move((0, 21, 0)))
    for s in (1, -1):
        m.add(disc(6.6, 22, 0xFFF9EA).move((0, 28.4, 4.7), tip=90).shine(.7).move(turn=0 if s > 0 else 180), ring(6.8, .6, gold, 22, 5).move((0, 28.4, 4.6), tip=90).move(turn=0 if s > 0 else 180))
        for k in range(12):
            q = k * PI / 6
            m.add(patch((-.25, 5, 0), (.5, 0, 0), (0, 1.1, 0), 1, 1, INK).move(roll=-np.degrees(q)).move((0, 28.4, 4.85)).move(turn=0 if s > 0 else 180))
        m.add(rbox(.8, 4.4, .2, .08, INK).move(roll=-300).move((0, 28.4, 4.95)).move(turn=0 if s > 0 else 180), rbox(.6, 5.4, .2, .08, INK).move((0, 28.4, 5.0)).move(turn=0 if s > 0 else 180))
    return m


def pendulum():
    m = tube([(0, 0, 0), (0, -14.4, 0)], .35, 0xF6C452, 5, 1)
    return m.add(can(3.4, 1.6, 0xF6C452, 18, .5).move((0, -15.4, -.8), tip=90), disc(2.2, 14, 0xFFE9A8).move((0, -15.4, .84), tip=90), disc(2.2, 14, 0xFFE9A8).move((0, -15.4, -.84), tip=-90))


def dancer():
    """A dancer on a music box. The box is a part of the track, and she turns."""
    m = ball((9, 1.2, 9), 0xFF9DC4, 18, 4).move((0, 12, 0)).add(ball((6.4, 1.4, 6.4), 0xFFD0E2, 16, 4).move((0, 12.8, 0)))
    m.add(lathe([(0, 12), (2.4, 12), (1.5, 15), (2, 18.4), (0, 19.4)], 12, 0xFF7FB0, 60), ball(2.5, 0xFFDDBE, 12, 8).move((0, 22.4, 0)), ball(1.5, 0x8A4A2A, 9, 6).move((0, 25.2, -.6)))
    m.add(lathe([(2.6, 22.6), (2.3, 24.2), (1.2, 25.2), (0, 25.3)], 12, 0x8A4A2A, 60).move((0, 0, -.3)))
    m.add(tube([(0, 1.4, 0), (0, 12, 0)], [.5, 1.0], 0xFFDDBE, 7, 2), tube([(0, 11, 0), (4, 9.4, 2), (.6, 6.6, .6)], [1, .8, .5], 0xFFDDBE, 7, 5), ball((.7, .6, 1.2), 0xFF7FB0, 6, 4).move((0, 1, .3)))
    for s in (-1, 1):
        m.add(tube([(s * 1.7, 17.8, 0), (s * 5, 21, .6), (s * 2.4, 27, .8)], [.6, .5, .4], 0xFFDDBE, 6, 7), ball(.36, INK, 5, 4).move((s * .9, 22.6, 2.3)))
    return m


def sofa(c):
    m = rbox(26, 5, 11, 1.8, c).move((0, 1.4, 0)).add(rbox(26, 11, 4, 1.8, c).move((0, 3, -5)))
    for s in (-1, 1):
        m.add(rbox(4, 8, 11, 1.8, c).move((s * 12.6, 1.4, 0)), rbox(9, 7, 2.4, 1.1, [YELLOW, TEAL][s > 0]).move((s * 5.6, 6, -1.8), tip=-14))
    return m


def bed_small(c):
    m = rbox(17, 4, 26, 1.4, 0xE0A868).move((0, 1.6, 0)).add(rbox(16, 4, 24, 1.8, c, (2, 1, 2)).move((0, 5, 1)), rbox(18, 14, 2, 1, 0xE0A868).move((0, 0, -13)), rbox(18, 9, 2, 1, 0xE0A868).move((0, 0, 13)))
    return m.add(rbox(11, 3, 6, 1.4, WHITE).move((0, 8.6, -8)), flatcut(HEART * 4, WHITE).move((0, 9.1, 4), tip=-90))


def piano():
    m = rbox(26, 16, 8, .8, 0x6A3A6E).move((0, 0, 0)).add(rbox(26, 2, 6, .6, 0x7E4884).move((0, 7, 6)), patch((-12, 9.1, 9), (24, 0, 0), (0, 0, -3.4), 1, 1, WHITE), rbox(28, 1.4, 9, .5, 0x7E4884).move((0, 16, 0)))
    for k in range(12):
        if k % 7 not in (2, 6):
            m.add(patch((-11.4 + k * 2, 9.2, 8), (1, 0, 0), (0, 0, -2.4), 1, 1, INK))
    for s in (-1, 1):
        m.add(rbox(1.6, 7, 1.6, .4, 0x6A3A6E).move((s * 11.6, 0, 7.6)))
    return m


def small_lamp(h, c):
    return lathe([(0, 0), (3, 0), (.6, 1), (.5, h * .66), (0, h * .66)], 9, 0xF6C452, 50).add(lathe([(5, h * .6), (3, h), (0, h)], 12, c, 60).shine(1.6))


def tree(k, h=18):
    m = tube([(0, 0, 0), (0, h * .5, 0)], [1.4, 1], 0x9A5B34, 6, 1)
    for i, (x, y, z, r) in enumerate(((0, h * .78, 0, h * .32), (h * .18, h * .58, h * .1, h * .22), (-h * .18, h * .62, -h * .08, h * .23))):
        m.add(ball(r, [0x5DBB63, 0xFF9DBE, 0x7FCF6E][(k + (i == 0)) % 3], 8, 5).move((x, y, z)))
    return m


if __name__ == "__main__":
    r = Road(P)
    a = r.at_point
    t = Track(7, r, surface=0xE9516A, line=0xF6C452, dash=0xF6C452, walls=(0xFFF3E4, 0xF6C452), side=0xA83348, thick=.7)
    t.start = 6
    t.low = .3
    r.jump(a[21] + 6, 1.8, 12, 8)
    w = t.short(a[21] + 32, a[24] + 14, -1, [(93, 32.5, 54), (80, 22.5, 78)])
    here = Place((56, 0, -30), 1.35, 0)
    t.around(here({**furniture(("bear",)), "shell": shell()}), (0, 30, 60))

    walls = [0xF7A8B8, 0xFFE09A, 0x86CFC4]
    ups = [0xC7A8F0, 0x9EDDB4, 0x8FB8F4]
    split = (-34, 36)
    span = [(-HX, split[0]), (split[0], split[1]), (split[1], HX)]
    # Rooms: back walls with windows, side walls with doors.
    for i, (x0, x1) in enumerate(span):
        mid = (x0 + x1) / 2
        t.put(wall(x0, x1, 0, U - 3, [(mid + 14, 14, 14, 14)] if i != 1 else [], walls[i], back=0xF3E2C8), (0, 0, Z0))
        t.put(wall(x0, x1, U, U + 38, [(-80.5, U + .1, 22, 19)] if i == 0 else [(mid - 10, U + 12, 14, 14)], ups[i], back=0xF3E2C8), (0, 0, Z0))
    t.put(rbox(3, 38, 3, .5, WHITE), (HX, U, 6.4))
    def at_far(x, which):
        q = [k for k in range(r.n) if abs(r.x[k] - x) < 1.2 and (r.y[k] > 40) == (which > 0) and r.z[k] < 30 and r.z[k] > -60]
        return float(r.z[q[len(q) // 2]])
    for x, down, up in ((-HX, True, False), (split[0], True, True), (split[1], False, True), (HX, True, False)):
        i = 0 if x < -90 else 1 if x < 0 else 2 if x < 90 else 2
        left, right = walls[max(0, i - (x > -90))], walls[min(2, i)]
        ul, ur = ups[max(0, i - (x > -90))], ups[min(2, i)]
        if x < -90:
            left = ul = 0xF3E2C8
        if x > 90:
            right = ur = 0xF3E2C8
            left, ul = walls[2], ups[2]
        # A wall along x that is turned: its own x goes to -z.
        z = at_far(x, 0)
        t.put(wall(-Z1, -Z0, 0, U - 3, [(-z, .1, 21, 17)] if down else [(-at_far(x, 0), .1, 29, 26)], right, back=left), (x, 0, 0), 90)
        z = at_far(x, 1) if up else None
        # The last room is open at its corner, where the road jumps out.
        t.put(wall(-7 if x > 90 else -Z1, -Z0, U, U + 38, [(-z, U + .1, 21, 17)] if up else ([(30, U + 12, 14, 14)] if x < 0 else [(18, U + 12, 14, 14)]), ur, back=ul), (x, 0, 0), 90)
    floor2 = rbox(HX * 2 + 6, 3, Z1 - Z0 + 4, .8, 0xD9A566, (8, 1, 4)).move((0, U - 3, (Z0 + Z1) / 2))
    t.put(floor2)
    for i, (x0, x1) in enumerate(span):
        t.put(patch((x0 + 1.4, U + .04, Z0 + 1.4), (0, 0, Z1 - Z0 - 2), (x1 - x0 - 2.8, 0, 0), 4, 4, [0xBFA0E6, 0xE8C78E, 0x7FA0E0][i]))
    # The roof, open at the front, with a round window and a chimney.
    for s in (-1, 1):
        long = np.hypot(HX + 10, 42)
        q = rbox(long, 2.4, Z1 - Z0 + 14, .7, 0xE5483A, (7, 1, 4)).move((-long / 2, 0, 0)).move(roll=np.degrees(np.arctan2(42, HX + 10)))
        q = q if s > 0 else q.move(turn=180)
        t.put(q.move((0, U + 38 + 40, (Z0 + Z1) / 2)))
    t.put(patch((-HX, U + 38, Z0 + 1.2), (2 * HX, 0, 0), (0, 1, 0), 6, 1, 0xF3E2C8).add(Mesh([(-HX, U + 38, Z0 + 1.2), (HX, U + 38, Z0 + 1.2), (0, U + 76, Z0 + 1.2)], [(0, 1, 2)], [(0, 0, 1)] * 3, 0xF7D8B0)))
    t.put(rbox(12, 30, 12, 1, 0xD9704A).move((56, U + 50, -40)))
    for x in (-HX, split[0], split[1], HX):
        # The last one ends under the road that jumps out there.
        t.put(rbox(3.4, U - 3 if x > 90 else U + 38, 3, .6, WHITE, (1, 5, 1)).move((x, 0, Z1)))

    # Furniture of the ground floor, and the clock.
    f = next(k * 2 for k in range(r.n) if r.y[k] < 5 and r.z[k] < 0 and r.x[k] > split[1] and k * 2 > a[5])
    t.put(clock_house(), r.spot(f, 0, -.8), r.turn(f))
    r.under(f - 6, f + 6, 16)
    t.part("pendulum", pendulum(), r.spot(f, 0, 18.6), r.turn(f))
    t.mark("pendulum", *r.spot(f, 0, 18.6), np.radians(r.turn(f)))
    for x in (-HX, split[0], HX):
        k = next(k * 2 for k in range(r.n) if r.y[k] < 5 and r.z[k] < 0 and r.x[k] > x and k * 2 > a[4])
        r.under(k - 4, k + 4, 15)
    for x in split:
        k = next(k * 2 for k in range(r.n) if r.y[k] > 40 and -50 < r.z[k] < 10 and r.x[k] > x and k * 2 > a[17])
        r.under(k - 4, k + 4, 15)
    t.put(sofa(0x5C86E0), (-62, 0, -50), 0)
    t.put(small_lamp(20, 0xFFE0A0), (-42, 0, -54))
    t.glow((-42, 17, -54), 0xFFC870, 20)
    t.mid(rbox(12, 5, 8, 1, 0xC98A54).move((0, 0, 0)), (-62, 0, 8), 12)
    t.put(join(rbox(20, 16, 5, 1, 0xE8E0F4), rbox(11, 9, 1, .5, INK).move((0, 0, 2.4)), ball((3.4, 3, 1), ORANGE, 8, 5).shine(1.8).move((0, 3, 2.6)), ball((1.8, 2, 1), YELLOW, 8, 5).shine(2.2).move((0, 2.6, 3.4)), rbox(23, 2, 7, .7, WHITE).move((0, 16, 0))), (-88, 0, 12), 130)
    t.glow((-86, 4, 9), 0xFF9A40, 16)
    t.put(join(rbox(16, 17, 9, 1, 0xF07BA8), patch((-6, 3, 4.6), (12, 0, 0), (0, 7, 0), 1, 1, 0x5A2A44), *[disc(2, 9, INK).move((sx * 3.6, 17.1, sz * 2.2)) for sx in (-1, 1) for sz in (-1, 1)], lathe([(0, 17), (3, 17), (3.4, 21), (0, 21)], 11, RED, 40).move((-3.6, 0, -2))), (-16, 0, -56), 0)
    t.put(join(rbox(13, 28, 10, 1.4, 0x86CFC4), rbox(.8, 6, .8, .3, WHITE).move((5, 16, 5.4))), (6, 0, -56))
    t.put(join(lathe([(0, 0), (4, 0), (1, 2), (1, 9), (11, 10), (11, 11), (0, 11)], 16, 0xE0A868, 40), lathe([(5, 11), (5, 15), (0, 15)], 14, 0xFFD0E2, 40), lathe([(3.4, 15), (3.4, 18), (0, 18)], 12, WHITE, 40), ball(1.2, RED, 8, 5).move((0, 19, 0))), (6, 0, 8))
    t.put(piano(), (76, 0, -56), 0)
    t.mid(small_lamp(18, 0xFF9DBE), (56, 0, 10))
    t.glow((56, 15, 10), 0xFF8AB0, 18)
    # The upper floor.
    t.put(join(rbox(24, 8, 13, 3, WHITE).move((0, 2, 0)), *[ball(2.4 - (k % 3) * .5, 0xF4F0FF, 8, 5).move((-8 + k * 2.7, 10, (k % 2) * 4 - 2)) for k in range(7)], tube([(10, 8, 0), (10, 15, 0), (7, 14, 0)], .8, YELLOW, 6, 5)), (-50, U, -46), -20)
    t.put(bed_small(0xF2608A), (78, U, -46), 0)
    t.mid(small_lamp(17, 0xFFE0A0), (60, U, -56))
    t.glow((60, U + 14, -56), 0xFFC870, 18)
    t.put(join(can(12, 5, 0x8A5BD6, 20, .8), ring(11.4, .7, YELLOW, 20, 5).move((0, 5, 0)), can(8, 1.6, 0xF6C452, 18, .3).move((0, 5, 0))), (2, U, -49))
    t.part("dancer", dancer(), V(2, U + 6, -49))
    t.put(small_lamp(20, 0xA0E8FF), (25, U, -56))
    t.glow((25, U + 17, -56), 0x8FE0FF, 18)
    t.lights([(x, U + 33 + 2 * (i % 2), Z1 - 1) for i, x in enumerate(range(-96, 104, 24))], FAIRY, .75, 5)
    t.lights([(x, U - 5, Z1 + 1) for x in range(-96, 104, 24)], FAIRY, .75, 5)

    # The road behind the house and in front of the balcony stands on pillars.
    t.props(lambda h, k: pillar(h, k, 1.9, 8.5), 27, 3, skip=((a[16] - 24, a[21]),))
    # The garden.
    for k, (x, z, s) in enumerate(((-54, 52, 1.2), (-12, 56, 1), (-140, -30, 1.3), (34, 50, 1.1), (-24, 134, 1.3), (-92, 122, 1.2), (142, 10, 1.4), (118, 118, 1.3), (-146, 92, 1.1), (148, -86, 1.2), (4, 78, .8))):
        if t.free((x, 0, z), 7 * s):
            t.mid(tree(k), (x, 0, z), k * 50, s)
            t.keep.append((x, z, 7 * s))
    for x in range(-88, 60, 9):
        m = join(*[slab([(-.8, 0), (.8, 0), (.8, 6 + i % 2), (0, 7 + i % 2), (-.8, 6 + i % 2)], .8, WHITE, 0).move((i * 2.4 - 3.4, 0, 0)) for i in range(4)], slab([(-4.7, 3.4), (4.7, 3.4), (4.7, 4.6), (-4.7, 4.6)], .5, WHITE, 0))
        if t.free((x, 0, 34), 5) and not -100 < x < -90:
            t.small(m, (x, 0, 34))
            t.keep.append((x, 34, 5))
    flower = lambda c: join(tube([(0, 0, 0), (0, 4, 0)], .3, GREEN, 4, 1), *[ball((1.1, .5, 1.1), c, 6, 3).move((np.cos(q * 1.257) * 1.4, 4.2, np.sin(q * 1.257) * 1.4)) for q in range(5)], ball(.9, YELLOW, 6, 4).move((0, 4.4, 0)))
    t.scatter([flower(PINK), button(2.6, TEAL), flower(WHITE), marble(2, RED), flower(0xC7A8F0), spool(2.4, 5, ORANGE), flower(RED)], 24, 8)

    for f in (a[1] + 20, a[8] + 10, a[14], a[19] + 6):
        t.box_row(f)
    t.pad(a[3] + 6)
    t.pad(a[11] + 6)
    t.pad(a[20] + 14)
    t.star(a[6] + 6, -4)
    t.star(a[12] + 10, 4)
    t.star(a[17] + 6, 4)
    t.star(a[21] + 12, 0, 3.6)
    t.star(60, 0, 1.4, w)

    def paint(x, z):
        k = noise(np.stack([x, z, 0 * x], -1), 26, 6)
        lawn = np.where((k > .05)[..., None], rgb(0x74C47A), rgb(0x67B870))
        gx, gz = np.floor(x / 15), np.floor(z / 15)
        d = np.hypot(x - gx * 15 - 7 - 4 * np.sin(gx * 5 + gz), z - gz * 15 - 7 - 4 * np.sin(gz * 7 + gx))
        lawn = np.where((d < .9)[..., None], rgb(0xF6F2D0), lawn)
        inside = (np.abs(x) < HX) & (z > Z0) & (z < Z1)
        i = np.where(x < split[0], 0, np.where(x < split[1], 1, 2))
        check = (np.floor(x / 7) + np.floor(z / 7)) % 2 == 0
        a_ = wooden(x, z, 6, (0xD9A06A, 0xCF9560, 0xE0AA74, 0xD49C66))
        b_ = np.where(check[..., None], rgb(0xFBF1E0), rgb(0xF0B8A0))
        c_ = wooden(z, x, 6, (0xB98AD0, 0xB082C8, 0xC294D8, 0xB687CC))
        rug = np.hypot((x + 68) / 26, (z + 18) / 24)
        a_ = np.where((rug < 1)[..., None], np.where(((rug * 5).astype(int) % 2 == 0)[..., None], rgb(0xF7E3C0), rgb(0x5C86E0)), a_)
        room = np.where((i == 0)[..., None], a_, np.where((i == 1)[..., None], b_, c_))
        path = (np.abs(z - 24 - 10) < 6) & (np.abs(x) < 0)
        out = (np.abs(x) > 172) | (z > 146) | (z < -128)
        rim = (np.abs(x) > 166) | (z > 140) | (z < -122)
        c = np.where(inside[..., None], room, lawn)
        c = np.where((~inside & rim)[..., None], rgb(0xF6EAD0), c)
        return np.where(out[..., None], wooden(x, z, 23), c)
    t.floor(-386, -243, 235, 324, paint, 0, 2048)
    l = Light(0x4A5CA8, 1.0, 1.6)
    if not t.plan_only:
        moonlight(l, 1.1, here)
        for x, y, c in ((-68, 30, 0xFFC27A), (0, 30, 0xFFE0A0), (70, 30, 0xFFA8C8), (-68, U + 30, 0xD8B0FF), (0, U + 30, 0xA8FFD0), (70, U + 30, 0x9FC8FF)):
            l.point((x, y, -6), c, .42, 34, 4)
        l.point((-60, 50, 90), 0xFFD0A0, .2, 60, 8)
        l.point((70, 50, 80), 0x9FC8FF, .2, 60, 8)
    t.build(l)
