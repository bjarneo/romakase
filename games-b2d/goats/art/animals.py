"""The guests on the stands, the referee, who is a goose, and the cow that walks over the meadow."""
from pen import INK, Sheet, at, dot, line, path, wool

SMOCK = "M-31,50 C-34,22 -26,6 0,4 C26,6 34,22 31,50 Z"


def arm(color, dark, side, up):
    if up:
        d = f"M{side * 22},22 C{side * 36},10 {side * 40},-12 {side * 38},-34 C{side * 38},-44 {side * 24},-44 {side * 24},-34 C{side * 24},-18 {side * 20},-4 {side * 10},14 Z"
    else:
        d = f"M{side * 20},16 C{side * 34},20 {side * 38},34 {side * 34},44 C{side * 30},52 {side * 18},48 {side * 20},40 C{side * 22},32 {side * 16},28 {side * 10},24 Z"
    return d


def face(cheer, eye=(11, -20), mouth=(0, -2), size=1.0):
    x, y = eye
    quiet = mouth is None
    mouth = mouth or (0, 0)
    if cheer:
        e = line(f"M{-x - 6},{y + 2} C{-x - 4},{y - 7} {-x + 4},{y - 7} {-x + 6},{y + 2} M{x - 6},{y + 2} C{x - 4},{y - 7} {x + 4},{y - 7} {x + 6},{y + 2}", INK, 5)
        m = path(f"M{mouth[0] - 10 * size},{mouth[1] - 4} H{mouth[0] + 10 * size} C{mouth[0] + 10 * size},{mouth[1] + 12} {mouth[0] - 10 * size},{mouth[1] + 12} {mouth[0] - 10 * size},{mouth[1] - 4} Z", "#7a1836", INK, 4) + dot(mouth[0], mouth[1] + 5, 5 * size, 3, "#ff6f92")
    else:
        e = "".join(dot(k * x, y, 7, 8, "#fff", INK, 3.4) + dot(k * x + 1, y + 1, 3.4, 4.2, INK) + dot(k * x - .5, y - 1.4, 1.5) for k in (-1, 1))
        m = line(f"M{mouth[0] - 8 * size},{mouth[1]} C{mouth[0] - 3},{mouth[1] + 5} {mouth[0] + 3},{mouth[1] + 5} {mouth[0] + 8 * size},{mouth[1]}", INK, 4)
    return e if quiet else e + m


def guest(s, name, skin, dark, top, top2, head, behind="", front="", eye=(11, -20), mouth=(0, -2), size=1.0, hands=None, ed=None):
    for cheer in (0, 1):
        body = s.toon(SMOCK, top, path("M4,0 L50,0 L50,60 L-10,60 C6,40 10,20 4,0 Z", top2), 4.5)
        hand = hands or skin
        arms = "".join(s.toon(arm(hand, dark, k, cheer), hand, path("M0,60 L60,60 L60,-60 L30,-60 Z", dark, more='opacity=".7"') if k > 0 else "", 4.5) for k in (-1, 1))
        h = behind + s.toon(head, skin, ed or path("M8,-60 L60,-60 L60,30 L-30,30 C6,16 16,-20 8,-60 Z", dark), 4.5) + front + face(cheer, eye, mouth, size)
        s.part(f"{name}_{'up' if cheer else 'sit'}", (body + arms + h) if not cheer else (arms + body + h), (0, 50))


def crowd(s):
    round_ = "M-28,-16 C-30,-42 -14,-50 0,-50 C14,-50 30,-42 28,-16 C27,4 14,12 0,12 C-14,12 -27,4 -28,-16 Z"

    def ears(d1, c1, d2, c2):
        """The left ear, and the same ear at the right."""
        one = s.toon(d1, c1, path(d2, c2) if d2 else "", 4.5)
        return one + at(0, 0, one, 0, -1, 1)

    guest(s, "cow", "#fff8ef", "#dccfc6", "#4c8fe8", "#2f69bd", round_,
          behind=ears("M-24,-34 C-40,-44 -50,-36 -48,-28 C-42,-20 -30,-22 -22,-26 Z", "#6b4a3c", "", "") + ears("M-16,-46 C-24,-52 -26,-60 -22,-66 C-14,-62 -8,-56 -6,-48 Z", "#ffe7b5", "", ""),
          front=path("M-28,-18 C-30,-44 -14,-50 -3,-50 C2,-36 -8,-20 -28,-18 Z", "#6b4a3c") + dot(0, 0, 21, 13, "#ffb7b0", INK, 4) + dot(-9, -4, 3, 3.6, INK) + dot(9, -4, 3, 3.6, INK), eye=(11, -26), mouth=(0, 3), size=.8)
    guest(s, "pig", "#ffb1bd", "#ee8a9e", "#5cc06a", "#3a9450", round_,
          behind=ears("M-26,-30 C-38,-44 -36,-58 -28,-60 C-18,-58 -10,-50 -8,-44 Z", "#ffb1bd", "M-26,-34 C-32,-44 -30,-52 -26,-54 C-20,-52 -16,-48 -14,-44 Z", "#ee7f95"),
          front=dot(0, -8, 12, 9, "#ff8fa6", INK, 4) + dot(-4, -8, 2.4, 3.6, INK) + dot(4, -8, 2.4, 3.6, INK), eye=(13, -26), mouth=(0, 5), size=.8)
    guest(s, "sheep", "#5a4a5e", "#43364a", "#ffcf47", "#e09c1d", "M-20,-16 C-22,-36 -10,-40 0,-40 C10,-40 22,-36 20,-16 C19,2 10,12 0,12 C-10,12 -19,2 -20,-16 Z",
          behind=ears("M-20,-24 C-34,-32 -44,-24 -42,-18 C-36,-10 -26,-12 -18,-16 Z", "#5a4a5e", "", "") + s.toon(wool(0, -24, 27, 25, 11, .3, .2, 3), "#fffaf0", path("M4,-80 L60,-80 L60,40 L10,40 Z", "#dcd3e6"), 4.5),
          front=s.toon(wool(0, -42, 18, 9, 8, .4, .2, 6), "#fffaf0", "", 4), eye=(9, -20), mouth=(0, 0), size=.7)
    guest(s, "hen", "#fff6e2", "#e8d2ad", "#e85a4a", "#b8372f", "M-22,-14 C-26,-40 -12,-48 0,-48 C12,-48 26,-40 22,-14 C22,2 14,12 0,12 C-14,12 -22,2 -22,-14 Z",
          behind=path("M-12,-44 C-18,-58 -8,-64 -4,-56 C-4,-70 8,-70 8,-56 C14,-64 22,-56 14,-44 Z", "#f0364a", INK, 5), front=path("M-8,-14 L8,-14 L0,-2 Z", "#ffb02e", INK, 4) + dot(0, 4, 4.5, 7, "#f0364a", INK, 3), eye=(11, -24), mouth=None)
    guest(s, "bunny", "#d9c3ae", "#b89a82", "#a06be0", "#7544b3", round_,
          behind=ears("M-20,-42 C-32,-66 -28,-92 -18,-94 C-8,-92 -4,-66 -6,-44 Z", "#d9c3ae", "M-17,-46 C-24,-64 -22,-82 -18,-84 C-12,-82 -10,-64 -10,-46 Z", "#ff9fb2"),
          front=dot(0, -9, 5, 3.6, "#ff7f98", INK, 3) + path("M-5,4 H5 V13 H-5 Z", "#fff", INK, 3), eye=(12, -24), mouth=(0, 1), size=.9)
    guest(s, "cat", "#ff9d45", "#db7426", "#3bb8c8", "#24889a", round_,
          behind=ears("M-28,-24 L-32,-62 L-6,-46 Z", "#ff9d45", "M-25,-34 L-28,-52 L-14,-44 Z", "#ffc3b0"),
          front=line("M-6,-49 V-38 M0,-50 V-36 M6,-49 V-38", "#b8541a", 4) + path("M-5,-12 L5,-12 L0,-6 Z", "#ff6f86", INK, 3) + line("M-20,-6 L-36,-10 M-20,-1 L-36,1 M20,-6 L36,-10 M20,-1 L36,1", INK, 3), eye=(12, -24), mouth=(0, 0), size=.9)
    guest(s, "bear", "#f3f8ff", "#c4d4ea", "#e64a5c", "#aa2d43", "M-31,-16 C-33,-42 -16,-50 0,-50 C16,-50 33,-42 31,-16 C30,6 16,13 0,13 C-16,13 -30,6 -31,-16 Z",
          behind=ears("M-30,-34 C-42,-44 -32,-60 -20,-54 C-14,-52 -14,-44 -16,-40 Z", "#f3f8ff", "", ""), front=dot(0, -4, 15, 11, "#fff", INK, 3.4) + dot(0, -9, 6, 4.4, INK), eye=(13, -26), mouth=(0, 1), size=.7)
    guest(s, "penguin", "#34406e", "#232c52", "#ff9b2e", "#d96f12", round_, hands="#34406e",
          front=path("M-22,-18 C-24,-38 -6,-40 0,-28 C6,-40 24,-38 22,-18 C20,2 10,8 0,8 C-10,8 -20,2 -22,-18 Z", "#fff") + path("M-9,-12 L9,-12 L0,0 Z", "#ffb02e", INK, 4), eye=(10, -22), mouth=None)
    guest(s, "lizard", "#7fce4a", "#549c2c", "#8a4bd0", "#6330a0", "M-30,-20 C-32,-46 -16,-46 0,-44 C16,-46 32,-46 30,-20 C32,4 18,14 0,14 C-18,14 -32,4 -30,-20 Z",
          behind=path("M-16,-42 L-12,-58 L-4,-46 L2,-62 L8,-46 L16,-56 L18,-40 Z", "#ff7a2e", INK, 5), front=dot(-6, -8, 2.2, fill=INK) + dot(6, -8, 2.2, fill=INK) + dot(-22, -4, 4, fill="#549c2c") + dot(20, 2, 3, fill="#3b7a1c"), eye=(17, -32), mouth=(0, 2), size=1.4)
    guest(s, "crab", "#ff6547", "#d63d2b", "#ffe08a", "#e0ae3c", "M-34,-12 C-36,-32 -18,-38 0,-38 C18,-38 36,-32 34,-12 C32,6 18,12 0,12 C-18,12 -32,6 -34,-12 Z",
          behind=line("M-12,-30 V-50 M12,-30 V-50", INK, 12) + line("M-12,-30 V-50 M12,-30 V-50", "#ff6547", 5), front=dot(-22, -8, 5, 3, "#ffb29a") + dot(22, -8, 5, 3, "#ffb29a"), eye=(12, -52), mouth=(0, -8), size=1.1)
    guest(s, "coon", "#a9b0bd", "#7f8798", "#3d4560", "#272d42", round_,
          behind=ears("M-26,-32 C-36,-50 -30,-60 -22,-58 C-12,-56 -8,-50 -8,-46 Z", "#a9b0bd", "", ""), front=path("M-29,-22 C-22,-36 -6,-32 0,-22 C6,-32 22,-36 29,-22 C28,-8 10,-12 0,-14 C-10,-12 -28,-8 -29,-22 Z", "#3a3f52") + dot(0, -4, 11, 8, "#eef1f6") + dot(0, -8, 5, 3.6, INK), eye=(13, -23), mouth=(0, 0), size=.7)
    guest(s, "alien", "#7cf0a0", "#46c274", "#dfe6f5", "#aab6d2", "M-32,-26 C-36,-52 -16,-58 0,-58 C16,-58 36,-52 32,-26 C28,-4 12,14 0,14 C-12,14 -28,-4 -32,-26 Z",
          behind=line("M-12,-52 L-18,-72 M12,-52 L18,-72", INK, 9) + dot(-18, -74, 6, fill="#ffe14a", stroke=INK, w=4) + dot(18, -74, 6, fill="#ffe14a", stroke=INK, w=4), eye=(13, -26), mouth=(0, 0), size=.9)
    guest(s, "blob", "#c08bff", "#9159dd", "#ffb04a", "#d9822a", "M-30,-12 C-34,-34 -20,-54 0,-54 C20,-54 34,-34 30,-12 C30,8 16,12 0,12 C-16,12 -30,8 -30,-12 Z",
          behind=line("M0,-50 C2,-64 10,-66 14,-74", INK, 9) + line("M0,-50 C2,-64 10,-66 14,-74", "#c08bff", 4) + dot(14, -76, 7, fill="#ff6fae", stroke=INK, w=4), front=dot(0, -40, 6.5, 7, "#fff", INK, 3.4) + dot(1, -39, 3, 4, INK) + dot(-20, -4, 4, fill="#dcbcff") + dot(20, 0, 3, fill="#7a43c4"), eye=(13, -24), mouth=(0, -4), size=1.1)


def goose(s):
    d = "M34,-22 C44,-4 30,24 0,26 C-24,28 -40,14 -52,-8 C-60,-14 -62,-24 -58,-28 C-46,-24 -30,-32 -10,-34 C10,-36 28,-34 34,-22 Z"
    stripes = "".join(path(f"M{x},-50 L{x + 9},-50 L{x + 5},40 L{x - 4},40 Z", "#1d1420") for x in (-24, -6, 12, 30))
    s.part("goose_body", s.toon(d, "#ffffff", path("M-70,-2 C-20,22 20,18 50,-8 L50,50 L-70,50 Z", "#cfd8ea") + '<g clip-path="url(#gsh)">' + stripes + "</g>", 5) + line("M-34,-30 C-30,-8 -28,10 -30,20", INK, 4))
    s.defs.append('<clipPath id="gsh"><path d="M-32,-60 L60,-60 L60,60 L-28,60 Z"/></clipPath>')
    s.part("goose_wing", s.toon("M12,-12 C16,4 4,18 -14,18 C-28,18 -40,12 -50,2 C-40,2 -38,-2 -34,-4 C-24,-10 0,-20 12,-12 Z", "#fff", path("M-60,4 C-20,14 4,6 20,-8 L20,40 L-60,40 Z", "#cfd8ea"), 5))
    neck = "M-10,4 C-16,-20 -6,-34 -8,-52 C-10,-74 22,-80 28,-60 C30,-46 16,-42 14,-30 C12,-16 16,-6 14,6 Z"
    beak = path("M24,-66 C36,-68 50,-62 54,-56 C46,-50 34,-50 24,-52 Z", "#ff9b2e", INK, 5)
    cap = s.toon("M-14,-64 C-14,-88 22,-92 30,-70 C18,-74 0,-70 -14,-64 Z", "#e8323f", path("M6,-100 L50,-100 L50,-50 L10,-50 Z", "#b01f31"), 4.5) + path("M18,-74 C32,-80 44,-76 48,-70 C38,-68 28,-68 20,-68 Z", "#e8323f", INK, 4.5)
    whistle = line("M40,-52 C30,-34 20,-24 12,-18", INK, 4) + path("M40,-58 H56 V-50 C56,-40 40,-40 40,-50 Z", "#ffd23b", INK, 4)
    s.part("goose_head", s.toon(neck, "#fff", path("M6,-90 L40,-90 L40,20 L4,20 Z", "#cfd8ea"), 5) + beak + cap + dot(14, -60, 4.6, 5.6, INK) + dot(12.6, -62, 1.7) + line("M6,-70 L18,-68", INK, 4))
    s.part("goose_puff", s.toon(neck, "#fff", path("M6,-90 L40,-90 L40,20 L4,20 Z", "#cfd8ea"), 5) + beak + cap + dot(18, -52, 11, 9, "#ffd9dd", INK, 4) + line("M8,-61 C11,-67 17,-67 20,-61", INK, 4.5) + whistle)


def cow(s):
    d = "M-66,-26 C-50,-40 50,-42 64,-26 C74,-8 70,18 58,24 C30,34 -34,36 -58,26 C-74,18 -76,-10 -66,-26 Z"
    spots = path("M-60,-40 C-30,-50 -20,-20 -40,-8 C-54,-2 -70,-10 -70,-24 Z M4,-46 C36,-50 40,-22 24,-14 C8,-8 -6,-26 4,-46 Z M-20,40 C-24,14 10,12 14,40 Z", "#5b4038")
    s.part("cow_body", s.toon(d, "#fffaf2", path("M-90,10 C-30,26 40,24 90,-2 L90,60 L-90,60 Z", "#dccfc9") + spots, 5.5) + dot(-26, 32, 12, 8, "#ffaeb0", INK, 4.5))
    h = "M-26,-20 C-30,-44 -10,-54 6,-52 C24,-50 28,-36 34,-24 C44,-14 46,4 34,12 C16,20 -8,14 -18,4 C-24,-2 -25,-10 -26,-20 Z"
    horns = path("M-10,-48 C-20,-58 -18,-70 -12,-76 C-4,-70 0,-62 0,-52 Z M14,-50 C16,-62 24,-68 32,-68 C32,-60 28,-50 22,-46 Z", "#ffe7b5", INK, 5)
    s.part("cow_head", horns + s.toon("M-20,-38 C-36,-52 -50,-44 -50,-36 C-44,-26 -30,-26 -20,-28 Z", "#5b4038", "", 4.5) + s.toon(h, "#fffaf2", path("M-40,-10 C-34,-60 0,-60 2,-46 C4,-26 -14,-10 -40,-6 Z", "#5b4038") + path("M-30,6 C0,20 30,16 50,0 L50,30 L-30,30 Z", "#dccfc9") + dot(28, 2, 24, 16, "#ffb7b0"), 5.5)
           + dot(26, -4, 3, 4, INK) + dot(38, -4, 2.6, 4, INK) + line("M20,10 C26,14 34,12 38,8", INK, 4) + dot(-2, -30, 7.5, 9, "#fff", INK, 4) + dot(0, -29, 3.6, 4.6, INK) + dot(16, -32, 6.5, 8, "#fff", INK, 4) + dot(18, -31, 3.2, 4.2, INK) + line("M-10,-41 C-4,-43 2,-42 5,-38", INK, 4)
           + line("M14,16 C18,24 28,26 36,20", "#6cae3a", 4) + dot(38, 18, 4, fill="#fff", stroke=INK, w=2.5))


def sheets():
    s = Sheet("a_crowd", (-60, -110, 120, 170), 0.62)
    crowd(s)
    yield s
    s = Sheet("a_goose", (-110, -140, 220, 220), 0.7)
    goose(s)
    cow(s)
    yield s
