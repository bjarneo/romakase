-- Old Tales of the north at build time. The art script, the world script and the rules test call these parts.
local A={}
local function part(name) return dofile('scripts/thornkeep/norse/'..name..'.lua') end
function A.art(k) part 'art'(k) end
function A.world(kit) part 'world'(kit) end
function A.test(kit) part 'rules'(kit) end
return A
