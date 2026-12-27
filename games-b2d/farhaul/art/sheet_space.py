"""The sheet of the flight: the ship from above, raiders, stones, and what floats around. tools/atlas.py starts this."""
import sys

import space_raider
import space_ship
import space_things

for page in (space_ship, space_raider, space_things):
    page.make(sys.argv[1])
