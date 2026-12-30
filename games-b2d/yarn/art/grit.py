"""atlas.py gives each finished drawing to this file. Here wool gets its stitches."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from knit import knit

# The start of a name: the width of a stitch in units, how many loose fibres, and how fluffy the edge is.
WOOL = {
    # The kitten and the robin.
    "head": (6.4, .5, 1.0), "ear": (6.4, .4, .9), "body": (6.4, .5, 1.0), "leg": (5.6, .3, .8), "tail": (5.0, .4, .9),
    "scarf": (4.8, .5, 0), "wrap": (4.8, .4, 0), "hat": (5.6, .6, 0), "hat_straw": (4.4, .5, 0),
    "bird_body": (5.6, .5, .5), "bird_wing": (5.0, .4, .3), "bird_tail": (5.0, .4, .3),
    # Those who live in the world.
    "sheep": (9, .5, 1.3), "sheep_head": (6, .4, 0), "sheep_ear": (5.6, .3, 0), "sheep_leg": (5.6, .3, 0),
    "crab": (7, .5, 0), "crab_leg": None, "crab_arm": None, "moth": None, "moth_wing": (5.6, .5, .5), "mouse": (5.6, .4, .5), "mouse_ear": (5, .3, .3), "mouse_foot": None,
    # Things.
    "basket_back": (6, .3, 0), "bow": (5, .3, 0), "flag": (5, .4, 0), "star": (7, .7, 0),
    "door": (9, .5, 0), "sail": (8, .4, 0), "boat": (9, .4, 0), "buoy": (8, .4, 0), "loom_bed": (8, .5, 0), "cloud_land": (10, .5, 1.6), "whale": (14, .3, 0), "pompom": (13, .5, 3.5),
    # The logo, the blanket and grandmother.
    "logo": (9, .5, .9), "patch": (10, .5, .4), "tick": None, "padlock": None, "chair": (12, .4, 0), "chair_arm": (11, .4, 0), "gran_body": (11, .4, 0), "gran_arm": (9, .4, 0),
    "gran_hair": (9, .5, .9), "gran_head": (9, .3, 0), "gran_face": None, "gran_eyes": None, "gran_look": None, "gran_smile": None, "gran_laugh": None, "gran_needle": None, "rug": (11, .5, 0), "cushion": (9, .5, .6),
    # Plants, houses and what hangs in the sky.
    "tree": (10, .5, .9), "bush": (9, .5, .8), "daisy": (6.4, .4, 0), "tulip": (6, .4, 0), "mushroom": (8, .4, 0), "fir": (9, .5, 0), "mitten": (8, .5, 0), "snowman": (8, .4, .8),
    "needles": (8, .3, 0), "palm": (8, .3, 0), "starfish": (8, .4, 0), "coral": (7, .4, .5), "parasol": (9, .3, 0), "lighthouse": (9, .3, 0), "castle": (8, .4, 0),
    "owl": (7, .5, .7), "bloom": (6.4, .4, 0), "house": (9, .4, 0), "glowcap": (8, .4, 0), "cloud_a": (10, .5, 1.4), "cloud_b": (10, .5, 1.4), "hang": (8, .5, 0),
}


def grit(name, im, scale):
    best = max((k for k in WOOL if name.startswith(k)), key=len, default=None)
    if best is None or WOOL[best] is None:
        return im
    cell, fuzz, soft = WOOL[best]
    return knit(im, scale, cell, fuzz=fuzz, soft=soft, name=name)
