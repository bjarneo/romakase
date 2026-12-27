"""What all monsters share: eyes, lids, signs over the head, effects of the weapons, and the things that they throw."""
from foe_kit import *

# Small eyes without a shine: a dot, a slit, blind, a machine, a needle point, and two pupils in one eye.
PUPILS = [
    oval(0, 0, 3.4, 3.8, INK),
    path("M0,-9 C3.4,-3 3.4,3 0,9 C-3.4,3 -3.4,-3 0,-9 Z", INK),
    oval(0, 0, 5.5, 5.5, "#b8b4a0", 0, 'opacity=".8"') + line("M-8,-3 L-3,-1 M8,2 L3,1 M-5,7 L-2,3", "#a03038", 1.8),
    oval(0, 0, 8, 8, "#c4221f") + oval(0, 0, 5, 5, "#ff5a2a") + oval(0, 0, 2.2, 2.2, "#ffe8b0"),
    oval(0, 0, 2.1, 2.3, INK),
    oval(-3.6, 1, 2.6, 3, INK) + oval(3.8, -1.5, 2.2, 2.6, INK),
]


def socket(white="#ffffff"):
    """The black hole, the raw edge of the lids, and the small eye in it."""
    return (path("M-20,2 C-22,-12 -10,-20 2,-20 C14,-20 22,-10 20,2 C19,14 10,21 -2,20 C-12,20 -19,12 -20,2 Z", INK, 3)
            + path("M-13,3 C-13,-8 -6,-13 2,-13 C9,-12 13,-6 13,2 C12,9 6,13 -1,13 C-8,13 -12,9 -13,3 Z", "#7a2028")
            + oval(0, 0, 10, 10, white) + path("M-9,4 A10,10 0 0,0 9,4 A11,14 0 0,1 -9,4 Z", INK, 0, INK, 'opacity=".3"'))


class Shared:
    def __init__(s, name, scale, view):
        s.name, s.scale, s.view, s.images = name, scale, view, []
        SHARED.append(s)

    def add(s, name, body, x=0, y=0):
        s.images.append((name, body, (x, y)))


def shared():
    e = Shared("fo_eyes", 1.3, (-30, -30, 60, 60))
    e.add("fo_ball", socket())
    e.add("fo_lid", path("M-20,-2 A20,20 0 0,1 20,-2 C20,20 12,20 0,20 C-12,20 -20,20 -20,-2 Z", "#ffffff") + line("M-20,3 C-20,17 -11,20 0,20 C11,20 20,17 20,3", INK, 6.5) + path("M-20,0 A20,20 0 0,1 20,0", "none", 5.5) + line("M-12,-8 C-6,-12 6,-12 12,-8", INK, 2.5), 0, -20)
    for i, p in enumerate(PUPILS):
        e.add(f"fo_pup{i}", p)
    e.add("fo_shut", line("M-15,-2 C-9,9 9,9 15,-2", INK, 6))
    # A hit: the eye is a wet red slit. Stunned: it rolls up.
    e.add("fo_wince", path("M-15,1 C-6,-7 7,-7 15,-1 C6,7 -7,7 -15,1 Z", "#c22a30", 5) + line("M-8,1 L8,-1", "#f0c8a0", 2.5))
    e.add("fo_dizzy", oval(0, 0, 9, 9, "#d8d0b8") + line("M-8,3 L-3,0 L-4,-5 M7,4 L3,1 M1,8 L1,3", "#a82a34", 2))

    m = Shared("fo_marks", 0.9, (-70, -70, 140, 140))
    m.add("fo_wow", path("M-11,-52 L9,-50 L5,-15 L-4,-14 Z", "#d8302c", 6.5) + path("M-6,-7 L6,-9 L8,3 L-5,5 Z", "#d8302c", 6), 0, 0)
    m.add("fo_what", line("M-13,-34 C-12,-52 14,-52 13,-34 C12,-22 0,-24 0,-13", INK, 17) + oval(0, 0, 8, 8, INK) + line("M-13,-34 C-12,-52 14,-52 13,-34 C12,-22 0,-24 0,-13", "#d8ccb0", 6.5) + oval(0, 0, 4, 4, "#d8ccb0"), 0, 0)
    # Flies are over all that sleeps, and over all that cannot see straight.
    m.add("fo_zed", oval(0, 2, 6, 9, INK) + path("M-2,-2 C-14,-14 -18,-4 -4,2 Z M2,-2 C14,-14 18,-4 4,2 Z", "#c8d0c8", 2.4, INK, 'fill-opacity=".8"') + oval(0, -7, 4.5, 4, "#5a1a20", 2))
    m.add("fo_star", oval(0, 2, 7, 11, INK) + path("M-2,-2 C-18,-18 -24,-6 -5,3 Z M2,-2 C18,-18 24,-6 5,3 Z", "#c8d0c8", 3, INK, 'fill-opacity=".8"') + oval(0, -9, 6, 5, "#6a1a20", 2.5))
    # A scream that flies: a mouth in a ring of teeth.
    m.add("fo_note", path(star(0, 0, 26, 19, 9, .2, 1, .3), "#d8c090", 5) + oval(0, 0, 15, 17, "#7a1a28") + oval(0, 1, 10, 13, DARK) + teeth(-11, -10, 11, -10, 5, 10, 4, 3, 1.6, False) + teeth(-10, 12, 10, 12, 5, -9, 6, -2, 1.6, False))
    crown = "".join(at(x, y, path("M-6,4 L0,-26 L6,4 Z", c, 4.5), a) for x, y, a, c in ((-24, 4, -26, BONE[0]), (-12, 0, -10, "#a8a090"), (1, -2, 2, BONE[0]), (14, 0, 13, "#a8a090"), (26, 4, 28, BONE[0])))
    m.add("fo_crown", crown + path("M-32,4 C-14,12 14,12 33,3 L31,14 C14,22 -14,22 -30,14 Z", "#7a4a30", 5.5) + rivets("#c8b8a0", (-18, 12), (2, 14), (20, 11), r=3) + drips((-10, 16, 10), (12, 16, 14)), 0, 12)
    m.add("fo_scar", gash(0, 0, 40, 60, 3))
    # A wound of one that has lost much blood: a hole, a hole with bones in it, and a wound from which something hangs.
    m.add("fo_wound0", path(star(0, 0, 24, 15, 8, .3, .8, .4), "#4a0a16", 4.5) + path(star(1, 0, 17, 9, 7, .8, .8, .4), WET) + oval(3, 1, 7, 5, "#2a0610") + drips((-8, 8, 18), (6, 8, 26)))
    m.add("fo_wound1", path(star(0, 0, 27, 18, 7, .1, .8, .4), "#4a0a16", 4.5) + line("M-15,-7 C-4,-1 6,-1 16,-7 M-16,2 C-4,8 6,8 16,2", INK, 9) + line("M-15,-7 C-4,-1 6,-1 16,-7 M-16,2 C-4,8 6,8 16,2", BONE[0], 4) + drips((-4, 11, 20)))
    m.add("fo_wound2", path(star(0, 0, 24, 14, 7, .5, .8, .4), "#4a0a16", 4.5) + guts(1, 3, 30, 2, seed=4, wide=7))

    f = Shared("fo_effects", 0.8, (-90, -110, 180, 170))
    f.add("fo_ice", path("M-62,40 L-70,-30 L-44,-78 L-6,-92 L46,-80 L70,-34 L64,38 L20,48 L-30,50 Z", "#9ccbe0", 7, INK, 'fill-opacity=".55"') + path("M-62,40 L-52,-22 L-44,-78 M-52,-22 L10,-40 L46,-80 M10,-40 L20,48 M10,-40 L70,-34", "none", 3.5, "#e8f8ff", 'opacity=".7"')
          + path("M-46,-14 L-36,-62 L-22,-68 L-34,-10 Z", "#ffffff", 0, INK, 'opacity=".6"'), 0, 46)
    f.add("fo_bubble", oval(0, 0, 72, 72, "#a8b878", 0, 'opacity=".3"') + oval(0, 0, 69, 69, "none", 0, 'stroke="#d8e0a8" stroke-width="7" opacity=".85"') + oval(0, 0, 63, 63, "none", 0, 'stroke="#6a7a3a" stroke-width="4" opacity=".6"')
          + line("M-48,-24 C-42,-40 -30,-50 -16,-54", "#f0f4d0", 9) + dots("#6a7a3a", (30, 40, 7, 5), (44, 20, 4, 4), (-30, 48, 5, 4), o=.8))
    f.add("fo_flame", path("M0,30 C-26,30 -34,8 -24,-12 C-20,-4 -14,-4 -12,-8 C-16,-30 -2,-46 10,-60 C10,-40 30,-26 30,-2 C30,20 18,30 0,30 Z", "#e8541a", 6) + path("M2,28 C-14,28 -18,12 -10,-2 C-6,4 -2,0 0,-14 C8,-6 18,2 17,14 C16,24 10,28 2,28 Z", "#ffb83a") + oval(2, 18, 6, 8, "#fff0c0"), 0, 28)
    f.add("fo_glue", path("M-60,-14 C-50,-40 46,-42 60,-12 C66,6 54,18 48,6 C44,-4 38,2 38,20 C38,38 22,36 22,18 C22,4 12,6 10,24 C8,42 -10,40 -10,20 C-10,4 -22,6 -24,16 C-28,34 -42,28 -40,8 C-40,-4 -48,0 -52,8 C-62,12 -64,-2 -60,-14 Z", "#2c2226", 6, INK, 'fill-opacity=".95"') + shine(-26, -20, 18, 5, -8, .35, "#c8b8a8") + shine(20, -22, 9, 3, 6, .3, "#c8b8a8"), 0, -8)

    b = Shared("fo_bads", 0.86, (-90, -90, 180, 180))
    # A shot, which the code tints. The bright warm edge says that it hurts.
    b.add("fo_shot", oval(0, 0, 21, 21, INK) + oval(0, 0, 17.5, 17.5, "#ffd070") + oval(0, 0, 13.5, 13.5, "#e03a2e") + oval(-3, -4, 6, 5, "#ffb090"))
    b.add("fo_stone", shape("M-26,6 C-30,-12 -16,-28 2,-28 C20,-28 30,-14 28,4 C26,22 12,28 -4,26 C-16,26 -24,18 -26,6 Z", ("#a87a58", "#5a3426", "#f0c090"), 6, line("M-10,-10 L0,-2 L-4,8 M12,-12 L14,0", "#4a2418", 4) + gash(6, 12, 22, -12)))
    b.add("fo_snow", oval(0, 0, 24, 24, INK) + oval(0, 0, 19, 19, "#9cb8d0") + oval(-3, -4, 14.5, 14, "#f0f4f8") + path(star(6, 4, 9, 5, 6, .4, .8, .5), "#a02430") + line("M-14,6 L2,12", BONE[0], 4))
    b.add("fo_thorn", path("M-30,-7 L30,0 L-30,7 L-20,0 Z", "#f0e0b0", 6) + path("M-26,0 L20,0 L-28,6 Z", "#c23a2a"))
    b.add("fo_quill", path("M-36,-3 C-20,-8 10,-6 38,0 C10,5 -18,8 -36,4 Z", "#e8d8a8", 5.5) + knob(-36, 0, 6, 4.5) + line("M6,-1 L34,0", "#c22a26", 4))
    b.add("fo_puff", oval(-24, 8, 30, 26, "#ffffff", 0, 'opacity=".8"') + oval(22, 10, 32, 26, "#ffffff", 0, 'opacity=".8"') + oval(0, -14, 34, 30, "#ffffff", 0, 'opacity=".9"') + oval(-10, -22, 14, 10, "#ffffff"))
    b.add("fo_blot", path("M-70,4 C-76,-26 -50,-30 -40,-44 C-26,-62 -6,-46 12,-56 C34,-66 46,-46 58,-32 C78,-20 76,6 62,18 C58,40 34,36 20,48 C2,60 -14,44 -32,48 C-56,48 -54,26 -70,4 Z", "#ffffff") + path("M-52,-8 C-50,-28 -30,-34 -18,-38 C-28,-24 -40,-20 -52,-8 Z", "#ffffff", 0, "#fff", 'opacity=".6"'))
    b.add("fo_ringo", oval(0, 0, 78, 78, "none", 0, 'stroke="#ffffff" stroke-width="9"') + oval(0, 0, 68, 68, "none", 0, 'stroke="#ffffff" stroke-width="7" opacity=".4"'))
    b.add("fo_mark", oval(0, 0, 80, 80, "#d8281e", 0, 'opacity=".32"') + oval(0, 0, 76, 76, "none", 0, 'stroke="#ffb03a" stroke-width="8" stroke-dasharray="34 17"') + oval(0, 0, 52, 52, "none", 0, 'stroke="#ff4a30" stroke-width="5" opacity=".8"'))
    # A dead hand that breaks out of the ground.
    arm = tube("M-4,62 C-8,40 4,24 -2,4", ROT, 24, 7) + gash(-2, 34, 26, 80) + bone("M-6,64 L-4,46", 8, 5)
    b.add("fo_shroom", arm + at(-2, -4, claw_hand(0, 0, 1.55, 0, ROT, n=4, spread=24), -90) + path("M-40,64 C-30,52 -18,58 -8,54 C6,50 22,56 38,64 Z", "#4a3a2c", 5.5), 0, 62)
    b.add("fo_light", '<radialGradient id="fo_soft"><stop offset="0" stop-color="#fff" stop-opacity="1"/><stop offset=".35" stop-color="#fff" stop-opacity=".55"/><stop offset=".7" stop-color="#fff" stop-opacity=".16"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></radialGradient><circle r="64" fill="url(#fo_soft)"/>')
    b.add("fo_seed", path("M-24,0 C-20,-18 8,-20 26,0 C8,20 -20,18 -24,0 Z", "#d88a3a", 6) + path("M-18,4 C-8,14 8,12 18,2 C6,6 -8,8 -18,4 Z", "#8a2418") + line("M-14,-4 L10,-6", "#ffd890", 3))
    b.add("fo_bolt", path("M-44,6 L-12,-14 L-10,-2 L44,-10 L10,14 L8,2 Z", "#fff6a8", 6))
    b.add("fo_drop", path("M0,-30 C10,-12 20,0 20,12 C20,24 10,30 0,30 C-10,30 -20,24 -20,12 C-20,0 -10,-12 0,-30 Z", "#ffffff", 6))
    b.add("fo_can", path("M-22,-16 L6,-26 L24,-8 L18,20 L-10,24 L-26,8 Z", STEEL[0], 6) + path("M-22,-16 L6,-26 L2,0 L-26,8 Z", STEEL[2]) + path(star(6, 8, 13, 7, 6, .4, .8, .5), "#a02028", 3) + line("M-6,14 L20,26", BONE[0], 5))
    b.add("fo_tooth", path("M-16,-20 C-6,-26 6,-26 16,-20 C18,0 10,24 0,28 C-10,24 -18,0 -16,-20 Z", "#ecdcae", 6) + path("M-15,-20 C-6,-26 6,-26 15,-20 L12,-12 L4,-16 L-4,-10 L-12,-15 Z", "#a02430"))
    b.add("fo_spit", path("M-40,0 C-24,-6 -16,-20 4,-20 C20,-20 28,-10 28,0 C28,12 20,20 4,20 C-16,20 -24,6 -40,0 Z", "#ffffff", 6) + oval(8, -6, 7, 4, "#ffffff"))

    d = Shared("fo_ground", 1.0, (-90, -70, 180, 110))
    d.add("fo_mound", path("M-44,8 C-40,-4 -32,-8 -26,-20 C-18,-34 14,-36 24,-20 C30,-10 40,-4 46,8 C30,18 -28,18 -44,8 Z", "#ffffff", 6.5) + path("M-44,8 C-28,18 30,18 46,8 C44,2 38,-2 34,-4 C20,8 -20,8 -34,-2 C-38,0 -42,4 -44,8 Z", INK, 0, INK, 'opacity=".22"') + line("M-8,-22 L-14,-10 M10,-18 L16,-6", INK, 4) + oval(-30, 6, 6, 5, "#ffffff", 4) + oval(32, 9, 7, 5, "#ffffff", 4), 0, 8)
    d.add("fo_hole", oval(0, 0, 56, 26, INK) + oval(0, 3, 48, 20, "#3a2430") + oval(0, 8, 36, 12, "#1d1420"))
