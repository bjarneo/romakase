"""Hooks, lost things, coins and small signs."""
import math

from kit import *

W = 4.4


def junk(name, box, body, scale, mouth, long, high):
    creature(name, box, body, scale, (0, 0, 0), mouth, long, high)


def boot():
    d = "M-22,-40 L14,-42 C16,-24 14,-8 20,0 C34,4 50,8 52,24 L52,32 L-26,32 C-28,10 -18,-10 -22,-40 Z"
    body = tones(d, "#9a6238", "#6f4226", None, 74, W, path("M-30,22 L60,22 L60,40 L-30,40 Z", "#4a2e20") + path("M10,-44 C12,-20 8,-4 18,4 L40,10 L30,-40 Z", "#7f4f2c") + path("M-24,-26 L16,-28 L16,-20 L-24,-18 Z", "#c98a4a"), 0.05)
    body += path("M4,-10 L20,-12 M6,-2 L24,-4", "none", "#ffe0a8", 4) + shine([(-12, -34), (-13, -22), (-15, -10)], 4) + path("M42,8 L52,2 M46,14 L57,10", "none", INK, 3)
    body += out("M-6,-46 L-2,-58 L4,-48 L12,-58 L14,-44 Z", "#6fbf4a", W * 1.6)
    junk("boot", "-45 -72 115 120", body, 1.5, (-4, -42), 84, 80)


def tyre():
    body = f'<circle r="45" fill="{INK}"/><circle r="40" fill="#4a4358"/>'
    for i in range(14):
        a = i / 14 * 360
        body += f'<g transform="rotate({a:.0f})"><path d="M34,-4 L42,-6 L42,4 L34,5 Z" fill="#2b2438"/></g>'
    body += f'<circle r="29" fill="none" stroke="#6b6280" stroke-width="4"/><circle r="22" fill="{INK}"/>'
    body += '<circle r="17.5" fill="#1d1420"/>' + path("M-24,-22 A33,33 0 0 1 4,-33", "none", "#a89ec0", 5) + out("M18,24 C24,10 38,14 38,4 C46,14 48,30 34,40 Z", "#6fbf4a", W * 1.6)
    svg("f_tyre", "-55 -55 110 110", f'<g id="f_tyre" data-pivot="0,0"><mask id="m"><rect x="-60" y="-60" width="120" height="120" fill="#fff"/><circle r="16" fill="#000"/></mask><g mask="url(#m)">{body}</g></g>', 1.5)
    fact("tyre", (0, 0, 0), (0, 0), (0, -38), 90, 90)


def radio():
    d = "M-44,-24 C-44,-32 -38,-34 -34,-34 L34,-34 C40,-34 44,-30 44,-24 L44,28 L-44,28 Z"
    body = path("M20,-34 L44,-66", "none", INK, 8) + path("M20,-34 L44,-66", "none", "#dfe8f8", 3) + f'<circle cx="44" cy="-66" r="5" fill="#ff5a5f" stroke="{INK}" stroke-width="3"/>'
    body += tones(d, "#e0445c", "#a82a48", None, 62, W, path("M-50,10 L50,10 L50,40 L-50,40 Z", "#c93650"), 0.08)
    body += f'<circle cx="-18" cy="0" r="19" fill="{INK}"/><circle cx="-18" cy="0" r="15" fill="#ffe9b8"/>' + "".join(path(f"M-31,{y} L-5,{y}", "none", "#b98a4a", 2.6) for y in (-7, 0, 7)) + f'<rect x="8" y="-22" width="28" height="15" rx="3" fill="#bff0c8" stroke="{INK}" stroke-width="4"/>' + path("M26,-20 L26,-9", "none", "#ff5a5f", 3)
    body += f'<circle cx="14" cy="8" r="6.5" fill="#ffc83b" stroke="{INK}" stroke-width="4"/><circle cx="31" cy="8" r="6.5" fill="#ffc83b" stroke="{INK}" stroke-width="4"/>' + shine([(-36, -20), (-33, -27), (-24, -28)], 3.6)
    junk("radio", "-60 -80 125 120", body, 1.6, (0, -36), 96, 70)


def bottle():
    d = "M-9,-44 L9,-44 L9,-22 C22,-14 24,-6 24,4 L24,36 C24,42 -24,42 -24,36 L-24,4 C-24,-6 -22,-14 -9,-22 Z"
    letter = path("M-13,2 L13,-4 L15,28 L-11,32 Z", "#fff4d8", INK, 3) + path("M-7,9 L8,6 M-6,16 L9,13 M-5,23 L4,21", "none", "#b98a4a", 2.4)
    body = path(d, INK, INK, W * 2) + inside(d, path(d, "#5fc9a0") + letter + path("M10,-50 L30,-50 L30,50 L8,50 C16,20 14,0 4,-20 Z", "#2f9c80", more='opacity=".45"')) + out("M-8,-46 L-6,-58 L6,-58 L8,-46 Z", "#d9a05b", W * 1.8) + shine([(-17, 22), (-17, 4), (-12, -10)], 4)
    junk("bottle", "-40 -70 80 120", body, 1.6, (0, -58), 56, 96)


def duck():
    d = curve([(34, 2), (30, 20), (0, 28), (-30, 20), (-44, -10), (-28, -4), (-8, -2), (-2, -14)])
    head = curve([(28, -20), (20, -38), (2, -38), (-6, -22), (2, -8), (20, -8)])
    body = tones(d, "#ffd23b", "#f0a92a", "#fff0a0", 44, W, "", 0.1, 0.72) + out("M22,-26 C32,-32 44,-28 44,-22 C42,-15 30,-14 22,-17 Z", "#ff7a3c", W * 1.8) + tones(head, "#ffd23b", "#f0a92a", None, 34, W, "", 0.1)
    body += out("M-24,2 C-18,-6 -2,-4 4,6 C-2,14 -18,14 -24,2 Z", "#ffdf6a", W * 1.4) + shine([(-1, -26), (4, -32), (12, -33)], 3.4) + f'<circle cx="14" cy="-26" r="5" fill="{INK}"/><circle cx="12.6" cy="-27.6" r="1.8" fill="#fff"/>'
    junk("duck", "-55 -50 110 90", body, 1.7, (8, -40), 90, 70)


def gramophone():
    horn = "M-4,-10 C2,-30 -14,-52 -36,-62 C-10,-86 40,-74 48,-30 C34,-36 14,-30 8,-8 Z"
    body = out(horn, "#ffc83b", W * 2) + inside(horn, path("M20,-80 C34,-60 30,-36 10,-10 L60,-20 L60,-80 Z", "#d98f1f") + path("M2,-10 C6,-36 -6,-56 -24,-66 M4,-10 C14,-40 12,-60 4,-74 M6,-10 C22,-34 32,-46 40,-50", "none", "#fff0a0", 3)) + out("M-36,-62 C-10,-86 40,-74 48,-30 C36,-44 4,-62 -36,-62 Z", "#8a4a1f", W * 1.7)
    box = "M-40,8 L40,8 L44,36 L-44,36 Z"
    body += tones(box, "#a85a3a", "#7a3b2a", None, 28, W, path("M-44,26 L44,26 L46,40 L-46,40 Z", "#7a3b2a") + dots([(-20, 18, 3), (0, 18, 3), (20, 18, 3)], 3, "#ffc83b"), 0.0) + out("M-34,8 C-20,-2 20,-2 34,8 Z", "#3a3450", W * 1.7) + path("M44,20 L56,20 L56,30", "none", INK, 8) + path("M44,20 L56,20 L56,30", "none", "#dfe8f8", 3)
    junk("gramophone", "-60 -90 130 140", body, 1.5, (6, -76), 104, 120)


def chest():
    w = 5
    low = "M-54,-6 L54,-6 L48,38 L-48,38 Z"
    lid = "M-56,-6 C-56,-40 -30,-44 0,-44 C30,-44 56,-40 56,-6 Z"
    iron = path("M-38,-50 L-28,-50 L-28,44 L-38,44 Z M38,-50 L28,-50 L28,44 L38,44 Z", "#ffc83b") + path("M-32,-50 L-28,-50 L-28,44 L-32,44 Z M34,-50 L38,-50 L38,44 L34,44 Z", "#d98f1f")
    planks = path("M-60,10 L60,10 M-60,25 L60,25", "none", "#6f3f24", 3.4)
    lock = out("M-10,-12 L10,-12 L10,8 C4,14 -4,14 -10,8 Z", "#ffe14a", w * 1.8) + path("M0,-5 L0,3", "none", INK, 5)
    shut = tones(low, "#b5703a", "#8a4f2a", None, 44, w, planks + iron, 0.12) + tones(lid, "#c98146", "#8f5630", None, 38, w, iron, 0.12) + lock + shine([(-46, -18), (-40, -31), (-22, -36)], 5)
    junk("chest", "-70 -60 140 110", shut, 1.5, (0, -44), 118, 86)
    gold = "".join(f'<ellipse cx="{x}" cy="{y}" rx="13" ry="9" fill="#ffd23b" stroke="{INK}" stroke-width="3.4"/><ellipse cx="{x - 2}" cy="{y - 2}" rx="6" ry="3.6" fill="#fff0a0"/>' for x, y in [(-34, -12), (-14, -18), (8, -14), (30, -17), (40, -8), (-24, -6), (-2, -8), (20, -6)])
    gems = path("M-8,-34 L4,-40 L14,-30 L4,-16 Z", "#4fe0ff", INK, 4) + path("M22,-32 L32,-34 L36,-24 L28,-18 L20,-24 Z", "#ff5a8f", INK, 4)
    top = '<g transform="translate(-6,-34) rotate(-14)">' + out("M-52,0 C-56,-32 -30,-40 0,-40 C30,-40 54,-34 52,0 C30,-8 -30,-8 -52,0 Z", "#8f5630", w * 2) + out("M-46,-3 C-44,-22 -28,-28 0,-28 C28,-28 44,-22 46,-3 C28,-9 -28,-9 -46,-3 Z", "#5a3320", w) + "</g>"
    open_ = top + gems + gold + tones(low, "#b5703a", "#8a4f2a", None, 44, w, planks + iron, 0.12) + lock.replace("M0,-5 L0,3", "M0,-3 L0,4")
    svg("chest_open", "-75 -100 150 150", g("chest_open", open_), 1.5)


def bell():
    d = "M-14,-46 C-30,-40 -34,-10 -38,14 C-40,24 -50,28 -50,36 L50,36 C50,28 40,24 38,14 C34,-10 30,-40 14,-46 Z"
    body = f'<circle cy="-52" r="10" fill="none" stroke="{INK}" stroke-width="13"/><circle cy="-52" r="10" fill="none" stroke="#d98f1f" stroke-width="5"/>' + f'<circle cy="42" r="11" fill="#8a5a2a" stroke="{INK}" stroke-width="5"/>'
    body += tones(d, "#ffbf3b", "#c97f1f", None, 84, 5, path("M12,-50 C30,-20 24,20 30,40 L60,40 L60,-50 Z", "#d98f1f") + path("M-50,16 C-20,24 20,24 50,16 M-36,-4 C-10,2 10,2 36,-4", "none", "#8a5a1f", 4), 0.06) + shine([(-28, 14), (-25, -14), (-16, -34)], 6)
    body += path("M-4,-26 l4,-7 l4,7 l7,1 l-6,5 l2,7 l-7,-4 l-7,4 l2,-7 l-6,-5 Z", "#fff0a0")
    junk("bell", "-65 -75 130 135", body, 1.5, (0, -60), 104, 110)


def tools():
    steel = "#dfe8f8"
    h = path("M0,-26 L0,8 C0,30 -30,30 -30,8", "none", INK, 17) + path("M0,-26 L0,8 C0,30 -30,30 -30,8", "none", steel, 7.5) + out("M-30,-14 L-38,8 L-24,6 Z", steel, 7) + path("M3,-20 L3,8 C3,20 -4,26 -12,27", "none", "#8fa4cc", 3)
    h += f'<circle cy="-32" r="7" fill="none" stroke="{INK}" stroke-width="11"/><circle cy="-32" r="7" fill="none" stroke="{steel}" stroke-width="4"/>'
    svg("hook", "-60 -60 100 110", g("hook", h, "0,-32"), 2)
    # The body over the hook: a red one, a yellow one for the second player.
    for name, a, b, c in (("float1", "#ff4d5f", "#c42a48", "#fff"), ("float2", "#ffc83b", "#d98f1f", "#3f5fd0")):
        d = "M0,-26 C16,-24 20,-6 14,10 C10,20 -10,20 -14,10 C-20,-6 -16,-24 0,-26 Z"
        body = tones(d, a, b, None, 44, W, path("M-24,-6 L24,-6 L24,4 L-24,4 Z", c) + path("M6,-30 C16,-14 12,8 4,20 L26,20 L26,-30 Z", INK, more='opacity=".16"'), 0.0) + shine([(-9, 6), (-10, -8), (-4, -18)], 3.6)
        svg(name, "-32 -40 64 70", g(name, body), 2)
    lamp = out("M-12,-14 L12,-14 L15,10 L-15,10 Z", "#fff0a8", W * 1.8) + path("M-5,-14 L-6,10 M5,-14 L6,10", "none", INK, 3) + out("M-15,-14 C-10,-26 10,-26 15,-14 Z", "#c98a3a", W * 1.8) + out("M-17,9 L17,9 L14,18 L-14,18 Z", "#c98a3a", W * 1.8)
    svg("lamp", "-28 -36 56 62", g("lamp", lamp), 2)


def coin_():
    c = f'<circle r="21" fill="{INK}"/><circle r="17" fill="#ffc83b"/><path d="M12,-12 A17,17 0 0 1 -12,12 Z" fill="#ee9a2a"/><circle r="11.5" fill="none" stroke="#fff0a0" stroke-width="2.6"/>'
    c += path("M-6,0 C-2,-6 6,-5 8,0 C6,5 -2,6 -6,0 L-11,-5 L-11,5 Z", "#a8601a")
    svg("coin", "-25 -25 50 50", g("coin", c), 2)
    star = "M" + " L".join(f"{math.sin(i * math.pi / 5) * (24 if i % 2 == 0 else 11):.1f},{-math.cos(i * math.pi / 5) * (24 if i % 2 == 0 else 11):.1f}" for i in range(10)) + " Z"
    svg("star", "-34 -34 68 68", g("star", out(star, "#ffe14a", 9) + path("M-3,-14 L-6,-6 L-13,-5", "none", "#fff", 3)), 2)
    heart = out("M0,20 C-34,-4 -20,-28 0,-12 C20,-28 34,-4 0,20 Z", "#ff5a7d", 9) + path("M-13,-8 C-12,-13 -9,-14 -6,-13", "none", "#fff", 3.4)
    svg("heart", "-34 -34 68 68", g("heart", heart), 1.6)
    spark = path("M0,-24 C2,-6 6,-2 24,0 C6,2 2,6 0,24 C-2,6 -6,2 -24,0 C-6,-2 -2,-6 0,-24 Z", "#fff")
    svg("spark", "-26 -26 52 52", g("spark", spark), 1.5)
    ring = f'<circle r="30" fill="none" stroke="{INK}" stroke-width="13"/><circle r="30" fill="none" stroke="#ffd23b" stroke-width="6.5"/><path d="M-26,-12 A29,29 0 0 1 -4,-29" fill="none" stroke="#fff" stroke-width="4" stroke-linecap="round"/>'
    svg("ring", "-42 -42 84 84", g("ring", ring), 1.5)
    tick = path("M-14,0 L-4,11 L16,-13", "none", INK, 17) + path("M-14,0 L-4,11 L16,-13", "none", "#8fe85a", 8)
    svg("tick", "-30 -28 60 56", g("tick", tick), 1.6)
    lock = path("M-10,-4 L-10,-14 C-10,-28 10,-28 10,-14 L10,-4", "none", INK, 14) + path("M-10,-4 L-10,-14 C-10,-28 10,-28 10,-14 L10,-4", "none", "#dfe8f8", 5.5) + out("M-17,-6 L17,-6 L17,18 L-17,18 Z", "#8fa4cc", 8) + path("M0,3 L0,9", "none", INK, 6)
    svg("lock", "-28 -38 56 64", g("lock", lock), 1.6)
    puff = path("M-30,8 C-44,4 -40,-16 -24,-14 C-20,-32 10,-32 14,-16 C32,-22 42,-2 28,8 C20,18 -20,18 -30,8 Z", "#fff")
    svg("cloud", "-50 -40 100 70", g("cloud", puff), 1.6)
    svg("splash", "-70 -100 140 120", g("splash", out("M-52,8 C-62,-10 -56,-40 -48,-52 C-42,-32 -36,-22 -26,-18 C-30,-50 -14,-74 -2,-90 C2,-60 8,-44 14,-22 C24,-28 34,-46 40,-62 C54,-40 60,-8 52,8 C30,18 -30,18 -52,8 Z", "#e8fbff", 10) + path("M10,-4 C24,-10 36,-26 42,-44 C48,-24 50,-6 46,5 C30,12 10,12 -8,12 Z", "#8fdcf5")), 1.4)


def all_():
    for f in (boot, tyre, radio, bottle, duck, gramophone, chest, bell, tools, coin_):
        f()
