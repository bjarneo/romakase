-- The pictures, the cave and the tests of The First Fire. Each file in the folder firstfire holds one part.
local dir='scripts/thornkeep/firstfire/'
local ground=dofile(dir..'ground.lua')
local P={ground=ground.floors,walls=ground.walls}
function P.art(kit) dofile(dir..'things.lua')(kit,require 'more.firstfire'.big) end
function P.world(kit) dofile(dir..'land.lua')(kit,dofile(dir..'cave.lua')(kit)) end
-- The young balewing has the body of the balewing, which can have 170 shapes. Four of them fly in the largest hall.
function P.limits(kit) kit.limits.balewing_young=160 end
function P.test(kit) dofile(dir..'rules.lua')(kit) end
return P
