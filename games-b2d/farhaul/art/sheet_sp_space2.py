"""The third sheet of the flight: the stations. tools/atlas.py starts this and makes data/sp_space2.png."""
import sys

import space_station

for page in (space_station,):
    page.make(sys.argv[1])
