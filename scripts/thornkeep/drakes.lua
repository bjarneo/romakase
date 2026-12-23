-- The pictures, the places and the tests of the dragons. Each file in the folder drakes holds one part.
local dir='scripts/thornkeep/drakes/'
local P={}
function P.art(kit) dofile(dir..'art.lua')(kit) dofile(dir..'coats.lua')(kit) end
function P.world(kit) dofile(dir..'world.lua')(kit) end
function P.limits(kit) dofile(dir..'limits.lua')(kit) end
function P.test(kit) dofile(dir..'rules.lua')(kit) end
return P
