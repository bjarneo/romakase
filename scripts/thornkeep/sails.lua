-- Black Sails at build time. The art script, the world script and the rules test call these parts.
local A={}
local function part(name) return dofile('scripts/thornkeep/sails/'..name..'.lua') end
function A.walls(kit) part 'wall'(kit) end
function A.art(k) part 'art'(k) end
function A.world(kit) part 'land'(kit) end
function A.test(kit) part 'test'(kit) end
-- Each ship has one captain, and each harbour has one master, so they can have more shapes than a common person.
function A.limits(kit)
  kit.limits.sea_captain,kit.limits.harbour_master,kit.limits.harbour_master_2=120,100,100
end
return A
