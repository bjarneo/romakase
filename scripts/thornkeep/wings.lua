-- The pictures, the places and the tests of the flight. Each file in the folder wings holds one part.
local dir='scripts/thornkeep/wings/'
local P={}
function P.art(kit) dofile(dir..'art.lua')(kit) end
function P.world(kit) dofile(dir..'world.lua')(kit) end
function P.limits(kit) dofile(dir..'limits.lua')(kit) end
function P.test(kit) dofile(dir..'rules.lua')(kit) end
return P
