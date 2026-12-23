-- The offline part of The Winterway: its floors, walls and pictures, the five levels of the road on the map, its rules test and its limits.
-- Each part has a file of its own in the folder winterway.
local T={}
local function part(name) return dofile('scripts/thornkeep/winterway/'..name..'.lua') end
function T.floors(kit) part 'ground'.floors(kit) end
function T.walls(kit) part 'ground'.walls(kit) end
function T.art(kit) part 'things'(kit) end
function T.world(kit) part 'land'(kit) end
function T.test(kit) part 'rules'(kit) end
function T.limits(kit) part 'limits'(kit) end
return T
