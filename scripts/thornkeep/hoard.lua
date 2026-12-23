-- The Gold Road and Redgate Isle at build time. The art script, the world script and the rules test call these parts.
local A={}
local function part(name) return dofile('scripts/thornkeep/hoard/'..name..'.lua') end
function A.floors(k) part 'ground'.floors(k) end
function A.walls(k) part 'ground'.walls(k) end
function A.art(k) part 'art'(k) end
function A.world(kit) part 'world'(kit) end
function A.test(kit) part 'rules'(kit) end
function A.limits(kit)
  for look,n in pairs{fafnir=260,centipede=260} do kit.limits[look]=kit.limits[look] or n end
end
return A
