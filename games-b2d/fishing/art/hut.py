"""The room in the hut and the goods on its shelves."""
from kit import *

W = 5


def goods():
    r = out("M-34,-34 L34,-34 L34,-24 L-34,-24 Z M-34,34 L34,34 L34,24 L-34,24 Z", "#d9a066", W * 1.9)
    r = path("M22,20 C44,24 50,10 46,-4", "none", INK, 9) + path("M22,20 C44,24 50,10 46,-4", "none", "#fff", 3) + out("M-27,-25 L27,-25 L27,25 L-27,25 Z", "#7af0ff", W * 1.8) + "".join(path(f"M-27,{y} L27,{y - 5}", "none", "#38b0d8", 3.4) for y in range(-16, 24, 9)) + path("M10,-25 L27,-25 L27,25 L10,25 Z", INK, more='opacity=".15"') + r + shine([(-18, -16), (-18, 12)], 4, 0.7)
    svg("g_line", "-55 -50 115 100", g("g_line", r), 1.5)
    q = "M-26,20 C-52,-10 -20,-46 8,-36 C44,-24 38,24 4,26 C-24,26 -26,-10 2,-14 C20,-14 20,8 6,8"
    s = path(q, "none", INK, 19) + path(q, "none", "#e2b878", 10) + path(q, "none", "#a8703a", 10, 'stroke-dasharray="3 9"').replace('stroke-linecap="round"', 'stroke-linecap="butt"')
    svg("g_strong", "-55 -55 110 95", g("g_strong", s), 1.5)
    steel = "#dfe8f8"
    h = path("M14,-34 L14,8 C14,40 -30,40 -30,6", "none", INK, 22) + path("M14,-34 L14,8 C14,40 -30,40 -30,6", "none", steel, 11) + out("M-30,-20 L-42,8 L-20,6 Z", steel, 8) + f'<circle cx="14" cy="-38" r="9" fill="none" stroke="{INK}" stroke-width="15"/><circle cx="14" cy="-38" r="9" fill="none" stroke="{steel}" stroke-width="6"/>' + path("M18,-24 L18,8 C18,22 8,30 -4,31", "none", "#8fa4cc", 4)
    svg("g_hook", "-60 -62 100 108", g("g_hook", h), 1.5)
    lamp = path("M-14,-30 C-14,-54 14,-54 14,-30", "none", INK, 11) + path("M-14,-30 C-14,-54 14,-54 14,-30", "none", "#c98a3a", 4) + out("M-22,-20 L22,-20 L26,22 L-26,22 Z", "#fff0a8", W * 1.9) + path("M0,-14 C12,0 10,16 0,18 C-10,16 -12,0 0,-14 Z", "#ff9a3c") + path("M0,0 C6,6 4,15 0,16 C-4,15 -6,6 0,0 Z", "#ffe14a") + path("M-10,-20 L-12,22 M10,-20 L12,22", "none", INK, 4) + out("M-28,-20 C-18,-36 18,-36 28,-20 Z", "#c98a3a", W * 1.9) + out("M-30,20 L30,20 L25,34 L-25,34 Z", "#c98a3a", W * 1.9)
    svg("g_lamp", "-45 -62 90 106", g("g_lamp", lamp), 1.5)

    def jar(name, inside_, lid):
        d = "M-26,-20 C-30,-10 -30,24 -24,32 C-10,37 10,37 24,32 C30,24 30,-10 26,-20 Z"
        b = out(d, "#d8f4ff", W * 1.9) + inside(d, path("M-40,-6 L40,-6 L40,44 L-40,44 Z", "#a8dcf0") + inside_) + shine([(-19, 20), (-20, 0)], 4.4) + out("M-25,-34 L25,-34 L25,-20 L-25,-20 Z", lid, W * 1.9)
        svg(name, "-45 -48 90 96", g(name, b), 1.5)
    jar("g_corn", "".join(out(f"M{x},{y} c8,-3 13,3 10,10 c-3,6 -12,6 -14,0 c-1,-4 1,-8 4,-10 Z", "#ffd23b", 4.4) for x, y in [(-18, 14), (-4, 18), (10, 13), (-14, 2), (2, 4), (14, 0), (-6, -8), (8, -9)]), "#5fcf5a")
    jar("g_glow", "".join(path(f"M{x},{y} c6,-8 10,6 17,-2", "none", INK, 11) + path(f"M{x},{y} c6,-8 10,6 17,-2", "none", c, 5.5) for x, y, c in [(-22, 22, "#8fff9a"), (2, 24, "#5affe0"), (-16, 8, "#5affe0"), (4, 8, "#8fff9a"), (-8, -6, "#c8ff7a")]), "#5a4070")
    cheese = "M-38,16 L30,-26 C38,-20 40,-8 40,4 L40,16 Z"
    c = tones("M-38,16 L40,16 L40,32 L-38,32 Z", "#ffb52e", "#e8901f", None, 16, W, "", 0.0) + out(cheese, "#ffd23b", W * 1.9) + inside("M-38,16 L30,-26 C38,-20 40,-8 40,4 L40,32 L-38,32 Z", dots([(10, 4, 8), (26, -8, 5), (24, 26, 7), (-8, 14, 5), (-18, 26, 5)], 6, "#e8901f"))
    c += path("M-20,-22 C-26,-30 -14,-34 -20,-42 M0,-32 C-6,-40 6,-44 0,-52", "none", "#a8e05a", 5)
    svg("g_cheese", "-55 -62 110 105", g("g_cheese", c), 1.5)
    soup = path("M-34,-6 L-46,-6 M34,-6 L46,-6", "none", INK, 15) + path("M-34,-6 L-46,-6 M34,-6 L46,-6", "none", "#ff7a5a", 6) + tones("M-36,-14 L36,-14 L32,28 C20,35 -20,35 -32,28 Z", "#ff5a5f", "#c92f48", None, 46, W, path("M10,-20 L44,-20 L44,40 L4,40 Z", "#c92f48"), 0.0) + f'<ellipse cy="-15" rx="37" ry="9" fill="#ffb04a" stroke="{INK}" stroke-width="6"/>' + dots([(-14, -16, 4), (6, -13, 4), (20, -17, 3.4)], 4, "#5fcf5a") + shine([(-26, 14), (-28, 0)], 4.4)
    svg("g_soup", "-62 -32 124 74", g("g_soup", soup), 1.5)
    tnt = "".join(out(f"M{x},-28 L{x + 20},-28 L{x + 20},32 L{x},32 Z", "#ff4d4d", W * 1.8) + path(f"M{x + 13},-28 L{x + 20},-28 L{x + 20},32 L{x + 13},32 Z", "#c92a3a") + f'<ellipse cx="{x + 10}" cy="-28" rx="10" ry="4" fill="#ffc0a8" stroke="{INK}" stroke-width="4"/>' for x in (-32, 12, -10)) + out("M-36,-8 L36,-8 L36,6 L-36,6 Z", "#ffe9b8", W * 1.7) + path("M0,-28 C-2,-46 16,-40 18,-52", "none", INK, 7) + path("M0,-28 C-2,-46 16,-40 18,-52", "none", "#e2b878", 2.6) + path("M18,-64 L21,-55 L30,-54 L22,-49 L24,-40 L17,-46 L9,-42 L13,-50 L6,-56 L15,-56 Z", "#ffe14a", INK, 3.4)
    svg("g_tnt", "-48 -72 96 116", g("g_tnt", tnt), 1.5)
    book = out("M-40,-28 L36,-34 L42,24 L-34,32 Z", "#3f7be0", W * 2) + path("M-34,32 L42,24 L42,32 L-32,40 Z", "#fff", INK, 5) + path("M-34,-28 L-28,31", "none", "#2b55b0", 8) + path("M-14,-4 C-4,-18 16,-18 24,-4 C16,8 -4,10 -14,-4 M24,-4 L34,-13 L34,6 Z", "#ffc83b", INK, 4)
    svg("g_book", "-54 -48 108 100", g("g_book", book), 1.5)
    door = "M-58,0 L-58,-170 C-58,-200 58,-200 58,-170 L58,0 Z"
    b = out("M-72,0 L-72,-176 C-72,-216 72,-216 72,-176 L72,0 Z", "#7a4a3a", W * 2) + out(door, "#4f7fae", W * 2) + inside(door, "".join(path(f"M{x},-210 L{x},10", "none", "#38608c", 5) for x in (-34, -10, 14, 38)) + path("M24,-210 L70,-210 L70,10 L34,10 Z", INK, more='opacity=".12"'))
    b += f'<circle cx="0" cy="-138" r="27" fill="{INK}"/><circle cx="0" cy="-138" r="21" fill="#a8e4ff"/>' + path("M-20,-130 C-8,-138 8,-128 20,-134 L20,-117 L-20,-117 Z", "#fff") + path("M0,-160 V-116 M-22,-138 H22", "none", INK, 5) + f'<circle cx="40" cy="-76" r="7" fill="#ffc83b" stroke="{INK}" stroke-width="5"/>' + path("M-58,-40 L58,-40", "none", "#38608c", 9)
    svg("g_door", "-86 -222 172 232", g("g_door", b), 1.1)


def room():
    stove = path("M0,-150 L0,-420", "none", INK, 44) + path("M0,-150 L0,-420", "none", "#5a5474", 32) + path("M8,-150 L8,-420", "none", "#46405e", 14)
    body = "M-70,-10 L-76,-120 C-76,-156 76,-156 76,-120 L70,-10 Z"
    stove += out("M-58,0 L-52,-16 L-36,-16 L-40,0 Z M58,0 L52,-16 L36,-16 L40,0 Z", "#46405e", W * 2) + out(body, "#5a5474", W * 2) + inside(body, path("M26,-160 C60,-130 56,-40 40,0 L100,0 L100,-160 Z", "#46405e")) + out("M-84,-128 L84,-128 L84,-116 L-84,-116 Z", "#7a7498", W * 1.9)
    stove += out("M-44,-96 C-44,-108 44,-108 44,-96 L44,-36 L-44,-36 Z", "#2a1420", W * 1.8) + out("M-34,-24 L34,-24 L34,-16 L-34,-16 Z", "#7a7498", W * 1.6) + shine([(-62, -40), (-66, -84), (-62, -104)], 5, 0.5)
    svg("stove", "-95 -425 190 435", g("stove", stove), 1.0)
    bars = path("M-22,-104 L-22,-36 M0,-106 L0,-36 M22,-104 L22,-36 M-44,-68 L44,-68", "none", "#46405e", 6)
    svg("stove_bars", "-95 -165 190 175", g("stove_bars", bars), 1.0)
    fire = path("M-26,0 C-38,-20 -24,-34 -18,-50 C-10,-40 -8,-36 -4,-28 C0,-44 4,-58 0,-72 C18,-58 32,-26 24,0 Z", "#ff7a2e") + path("M-14,0 C-20,-12 -12,-22 -8,-30 C-2,-22 0,-18 4,-14 C6,-24 8,-30 8,-38 C18,-26 20,-10 14,0 Z", "#ffd23b") + path("M-4,0 C-8,-8 -2,-14 2,-18 C8,-12 10,-6 6,0 Z", "#fff6c0")
    svg("fire", "-40 -76 80 80", g("fire", fire), 1.3)
    win = out("M-86,-70 L86,-70 L86,70 L-86,70 Z", "#8a5a3f", W * 2)
    svg("window", "-105 -90 210 185", f'<g id="window" data-pivot="0,0"><mask id="wm"><rect x="-120" y="-100" width="240" height="200" fill="#fff"/><rect x="-70" y="-55" width="140" height="110" fill="#000"/></mask><g mask="url(#wm)">{win}<path d="M-73,-58 H73 V58 H-73 Z" fill="none" stroke="{INK}" stroke-width="6"/></g>' + path("M0,-56 V56 M-72,0 H72", "none", INK, 13) + path("M0,-56 V56 M-72,0 H72", "none", "#8a5a3f", 5) + out("M-92,-78 C-60,-90 -40,-60 -56,-10 C-66,10 -84,16 -96,18 Z M92,-78 C60,-90 40,-60 56,-10 C66,10 84,16 96,18 Z", "#e0445c", W * 1.9) + path("M-84,-66 C-70,-50 -72,-20 -84,6 M84,-66 C70,-50 72,-20 84,6", "none", "#a82a48", 4) + "</g>", 1.1)
    rug = '<ellipse rx="190" ry="34" fill="#1d1420"/><ellipse rx="184" ry="29" fill="#c93650"/><ellipse rx="150" ry="22" fill="#ffc83b"/><ellipse rx="138" ry="19" fill="#c93650"/><ellipse rx="96" ry="13" fill="#5a4070"/><ellipse rx="60" ry="7" fill="#ffc83b"/>'
    svg("rug", "-200 -42 400 84", g("rug", rug), 0.8)
    scale = path("M0,-6 L0,-70 M-50,-70 L50,-70", "none", INK, 13) + path("M0,-6 L0,-70 M-50,-70 L50,-70", "none", "#ffc83b", 5) + out("M-28,0 C-20,-16 20,-16 28,0 Z", "#d98f1f", W * 1.9) + f'<circle cy="-70" r="7" fill="#ffe14a" stroke="{INK}" stroke-width="5"/>'
    svg("scale", "-65 -90 130 145", g("scale", scale) + g("pan", path("M0,0 L-24,34 M0,0 L24,34", "none", INK, 3.4) + out("M-32,34 C-24,50 24,50 32,34 Z", "#ffc83b", W * 1.8)), 1.2)
    s = path("M-150,0 C-90,40 -50,40 0,6 C50,40 90,40 150,0", "none", INK, 5)
    s += "".join(f'<g transform="translate({x},{y})">' + path("M-5,-4 L5,-4 L4,3 L-4,3 Z", "#3f9c5a", INK, 3) + f'<ellipse cy="12" rx="8" ry="10" fill="{c}" stroke="{INK}" stroke-width="4"/><ellipse cx="-3" cy="8" rx="2" ry="3" fill="#fff"/></g>' for x, y, c in [(-122, 19, "#ff5a7d"), (-90, 31, "#ffe14a"), (-56, 31, "#7af0ff"), (-22, 20, "#8fe85a"), (22, 20, "#ff9a3c"), (56, 31, "#ff5a7d"), (90, 31, "#ffe14a"), (122, 19, "#7af0ff")])
    svg("lights", "-160 -10 320 70", g("lights", s, "0,0"), 1.0)


def all_():
    goods()
    room()
