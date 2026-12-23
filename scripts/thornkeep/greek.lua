-- The Old Tales of the dry land at build time. The art script, the world script and the rules test call these parts.
local A={}
local function part(name) return dofile('scripts/thornkeep/greek/'..name..'.lua') end
function A.floors(k) part 'ground'.floors(k) end
function A.walls(k) part 'ground'.walls(k) end
function A.art(k) part 'art'(k) end
function A.world(kit) part 'world'(kit) end
function A.test(kit) part 'rules'(kit) end
return A
