-- The offline part of the pack alvey: sprites, the isle with its town, and the rules test.
local A={}
local art
-- The art script needs sculpt.lua. The world script and the test do not load it.
local function draw(name) return function(kit) art=art or dofile('scripts/thornkeep/alvey-art.lua') return art[name](kit) end end
A.ground,A.walls,A.roofs,A.art=draw 'ground',draw 'walls',draw 'roofs',draw 'art'
A.world=function(kit) return dofile('scripts/thornkeep/alvey-world.lua')(kit) end
-- The tests need the rules of the game, so they have a file of their own.
A.test=function(kit) return dofile('scripts/thornkeep/alvey-test.lua').test(kit) end
A.limits=function(kit) return dofile('scripts/thornkeep/alvey-test.lua').limits(kit) end
return A
