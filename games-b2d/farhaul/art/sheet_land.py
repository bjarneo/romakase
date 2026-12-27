"""What stands on the first lands, the places, and small things. It also writes src/land_table.blood, the table of all things."""
import sys

import la_land_pages

la_land_pages.draw(sys.argv[1], 0)
la_land_pages.table()
