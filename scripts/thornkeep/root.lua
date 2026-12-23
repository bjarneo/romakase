-- The pictures, the cave, the places on the land and the tests of the pack root. Each file in the folder root holds one part.
local dir='scripts/thornkeep/root/'
local ground=dofile(dir..'ground.lua')
local P={ground=ground.floors,walls=ground.walls}
function P.art(kit) dofile(dir..'things.lua')(kit,require 'more.root'.big) end
function P.world(kit) dofile(dir..'cave.lua')(kit) dofile(dir..'land.lua')(kit) end
-- The densest views have the flowers of the great linden and the bluebells of the town too.
function P.limits(kit) kit.new() require 'more.root'.rules.after.dress(1) kit.check('the linden blooms',kit.G.bloom==1) end
function P.test(kit) dofile(dir..'rules.lua')(kit) end
return P
