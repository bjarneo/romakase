"""The second sheet of the flight: planets and stations. tools/atlas.py starts this and makes data/sp_space.png."""
import sys

import space_planet

for page in (space_planet,):
    page.make(sys.argv[1])
