-- The offline part of the pack plains: sprites, places, the rules test and the limits.
local A={}
local function part(name) return dofile('scripts/thornkeep/plains/'..name..'.lua') end
-- The art script needs sculpt.lua. The world script and the test do not load it.
A.art=function(k) return part 'art'(k) end
A.world=function(kit) return part 'world'(kit) end
A.test=function(kit) return part 'rules'(kit) end
A.limits=function(kit) return part 'limits'(kit) end
return A
