"""The sheet `core`: the haulers, the robot, and the small pictures that all parts use. tools/atlas.py starts this."""
import sys

import core_crew
import core_items

for page in (core_crew, core_items):
    page.make(sys.argv[1])
