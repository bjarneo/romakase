-- Old Tales of the bamboo land and the lantern isles. This file holds the things, the looks and the hooks of the pack.
-- The rules are in the folder east:
--   core.lua      Flags, gifts, the actions at the things of the map, red beans, cucumbers, the breath and the shadow of the hero.
--   bow.lua       The bow of the hero, near a kappa and near the elves.
--   jiangshi.lua  The stiff dead man who hops, his coffin, and the call of the rooster.
--   penghou.lua   The very old trees and the black dog that lives in them.
--   xiezhi.lua    The blue ram at the gates, which knows a liar.
--   kappa.lua     The swimmer with the dish of water on its head, and its trick for bones.
--   oni.lua       The band on Drum Rock, the crack in the ground, and the raids on two harbours.
--   ushi.lua      The spider with the head of an ox, which licks the shadow, and its fever.
--   karakasa.lua  The old umbrella on one leg, and the one that is a friend.
--   market.lua    The night market of the Lantern Isles.
--   words.lua     Signs, talk, news and the pages of the books.
--   folk.lua      The figure of the people of the market: the bow, the dance, the masks and the tail of a fox.
--   show.lua      What the scene draws. sound.lua: voices, sounds and music.
-- For other packs: X.creatures[id].beans is true for a creature that runs from red beans, or a function(m,h) with an answer of its own.
-- G.on('bow',fn) tells each bow of the hero. G.marketOpen() tells if the night market is open.
local P={}
local function part(name) return require('more.east.'..name) end
P.parts={'jiangshi','penghou','xiezhi','kappa','oni','ushi','karakasa','market'}

function P.defs(D,kit)
  local T,solid=kit.thing,kit.solid
  T('coffin',solid{low=true}) T('coffin_open',solid{low=true})
  T('oldcamphor',solid{tall=true}) T('oldcamphor_red',solid{tall=true})
  T('eastsign',solid{}) T('stall_shut',solid{v=3}) T('stall_open',solid{v=3})
  T('paperlantern',solid{}) T('paperlantern_lit',solid{light={255,150,70,92}})
  T('marketdrum',solid{}) T('oldumbrella',solid{low=true}) T('clubrack',solid{}) T('loot_pile',solid{low=true})
  if not D.things.blocker then T('blocker',solid{low=true}) end
end
function P.models(M,kit)
  part 'folk'.models(M,kit)
  -- The club of the chief has the form of the clubs of his band: an iron bar with eight sides that grows wider, and studs on it.
  local A=require 'arms'
  A.weapon('oni_club','hammer',20.6,{17,-3.4,17,3.4},function(p)
    local s=p.s
    p.rod(-8,4,1,1.1,0x6a3f2c) p.ball(s,-8.6,0,0,1.6,0xd8a040)
    for i=0,3 do p.ring(-5.6+i*2.6,1.35,.7,0xa83234) end
    p.rod(3.6,17,1.7,3.3,0x4c4654) p.rod(17,18.4,3.3,2.5,0x3a3442) p.ring(3.8,2.2,.8,0xb8bcc8)
    for i=0,3 do
      local x=6.4+i*3.1
      local r=2+(x-3.6)*.12+.5
      -- One bar through the iron shows two studs.
      for j=0,1 do local a=i%2*math.pi/4+j*math.pi/2 local y,z=math.cos(a)*r,math.sin(a)*r p.limb(s,x,-y,-z,x,y,z,.85,.85,0xc8ccd6) end
    end
  end,{fat=2.4,deep=3,stuff=0x8a8694})
end
function P.cast(add,C) part 'folk'.cast(add,C) end
function P.data(X,kit)
  part 'core'.data(X,kit)
  for _,name in ipairs(P.parts) do part(name).data(X,kit) end
  part 'words'.data(X)
end
function P.game(G,kit)
  if not require('world').places.east then return end
  local C=part 'core'
  C.game(G,kit)
  part 'bow'.game(G,kit)
  for _,name in ipairs(P.parts) do part(name).game(G,kit) end
  part 'words'.game(G,kit)
  C.finds()
  local function fresh() C.fresh() for _,name in ipairs(P.parts) do part(name).fresh() end end
  G.on('new',fresh) G.on('load',fresh)
  part 'show'.game(G)
  P.on=true
end
function P.deeds(M,kit)
  if not P.on then return end
  part 'core'.deeds(M,kit)
  part 'bow'.deeds(M,kit)
  for _,name in ipairs(P.parts) do local q=part(name) if q.deeds then q.deeds(M,kit) end end
end
function P.ui(U,kit) if P.on then part 'words'.ui(U,kit) end end
function P.voices(specs,families) part 'sound'.voices(specs,families) end
function P.music(themes,lands) part 'sound'.music(themes,lands) end

-- Speed. The heaviest places of the pack: the band on its rock, the dead of the grave hill, and the night market with all its people.
function P.trial(T)
  local function places() return require('places').east end
  T.scene('oni','the whole band of oni on Drum Rock',function()
    local q=places().rock
    T.go(q.camp[1],q.camp[2]+3) T.hour(20) T.weather 'clear' T.alone()
    T.creatures('oni_chief') T.creatures('oni_red',3) T.creatures('oni_blue',2)
    return T.fight()
  end)
  T.scene('oldtales','five jiangshi, two ushi-oni and four umbrellas in the rain at night',function()
    local q=places().coffins[1]
    T.go(q.x+.5,q.y+4) T.hour(23) T.weather 'rain' T.alone()
    T.creatures('jiangshi',5) T.creatures('ushi_oni',2) T.creatures('karakasa',4)
    return T.fight()
  end)
  T.scene('oniraid','five oni in the harbour of Gullhaven, with its houses and its people',function()
    local O=part 'oni'
    local q=O.harbours[1]
    T.go(q.x-7,q.y+1) T.hour(15) T.weather 'clear' T.alone()
    require 'game'.populate(true)
    T.creatures('oni_red',3) T.creatures('oni_blue',2)
    return T.fight()
  end)
  T.scene('nightmarket','the night market with its lanterns, its people and its dance',function()
    local G,K=require 'game',part 'market'
    local q=places().market
    T.go(q.x+.5,q.y+5) K.fair(true) T.weather 'clear' T.alone()
    G.populate(true) K.watch(0)
    return T.fight()
  end)
end
return P
