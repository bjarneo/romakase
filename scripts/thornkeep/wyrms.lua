-- The pictures, the cave and the tests of the wyrms. Each file in the folder wyrms holds one part.
local dir='scripts/thornkeep/wyrms/'
local ground=dofile(dir..'ground.lua')
local P={ground=ground.floors,walls=ground.walls}
function P.art(kit) dofile(dir..'things.lua')(kit,require 'more.wyrms'.big) end
function P.world(kit) dofile(dir..'cave.lua')(kit) dofile(dir..'land.lua')(kit) end
function P.test(kit) dofile(dir..'rules.lua')(kit) end
return P
