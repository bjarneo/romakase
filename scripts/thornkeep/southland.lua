-- The sprites, the places and the tests of the Long Land. Each file in the folder southland holds one part.
local dir='scripts/thornkeep/southland/'
local ground=dofile(dir..'ground.lua')
local P={ground=ground.ground,floors=ground.floors,walls=ground.walls,roofs=ground.roofs}
-- The most shapes of the looks that have more parts than other people: a wide hat, a robe with an apron, or a shield.
local most={dust_guard=148,seamstress=146,game_hunter=132,reed_woman=122,tea_woman=119,drover=103,reed_guard=160,star_mage=191,light_keeper=110,rustler=122}
function P.limits(kit) for name,n in pairs(most) do kit.limits[name]=n end end
function P.test(kit) dofile(dir..'rules.lua')(kit,require 'more.southland'.big) end
function P.art(kit)
  ground.sides(kit)
  dofile(dir..'things.lua')(kit)
  dofile(dir..'big.lua')(kit,require 'more.southland'.big)
end
function P.world(kit)
  local land=dofile(dir..'land.lua')
  -- The number of the pack changes when other packs join, so the land has its own random numbers.
  math.randomseed(52801)
  land.build(kit)
  local x=dofile(dir..'places.lua')(kit,land,require 'more.southland'.big)
  dofile(dir..'dustwall.lua')(kit,land,x)
  dofile(dir..'reedholm.lua')(kit,land,x)
  x.north() x.steppe() x.bridge() x.hills() x.garden() x.mire()
  local y=dofile(dir..'ways.lua')(kit,land,x)
  y.caves() y.gates() y.arches() y.camp()
  local s=dofile(dir..'secrets.lua')(kit,land,x)
  s.steppe() s.hills() s.mire() s.valley() s.mine(y.mine)
  y.roads()
  land.claim(kit)
  kit.grow()
  land.grow(kit)
end
return P
