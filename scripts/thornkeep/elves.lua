-- The offline part of the pack elves: sprites, the places on the isle, and the rules test.
local A={}
local art
-- The art script needs sculpt.lua. The world script and the test do not load it.
A.art=function(kit) art=art or dofile('scripts/thornkeep/elves-art.lua') return art.art(kit) end
A.world=function(kit) return dofile('scripts/thornkeep/elves-world.lua')(kit) end
A.test=function(kit) return dofile('scripts/thornkeep/elves-test.lua').test(kit) end
A.limits=function(kit) return dofile('scripts/thornkeep/elves-test.lua').limits(kit) end
return A
