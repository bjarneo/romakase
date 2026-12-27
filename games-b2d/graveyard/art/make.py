"""Draw the parts of Graveyard Shift. tools/atlas.py starts this and gives the folder for the SVG files."""
import sys

import bits
import bosses
import heroes
import places
import zombies

for page in (zombies, heroes, bosses, bits, places):
    page.make(sys.argv[1])
