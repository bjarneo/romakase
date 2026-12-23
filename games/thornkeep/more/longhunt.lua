-- The Long Hunt: a rare creature in each region, three great foes that come back, the thunder ox, the dragon of the hero, trophies for his
-- house, a hunt for each day, and the complete Book of Deeds.
-- The folder longhunt holds the parts:
--   core.lua      the saved table, the days, the places, and small tools      looks.lua     the bodies of the rare creatures
--   rares.lua     the thirteen rare creatures and their named items           great.lua     Old Scree, Hrym and the Drowned Queen
--   ox.lua        the thunder ox and its drum                                 dragon.lua    the egg and the dragon of the hero
--   ledger.lua    the pages of the Book of Deeds and their rewards            trophies.lua  heads, statues and banners in a house
--   daily.lua     the hunt of the day on each notice board                    words.lua     traces, stories, posts, criers and journal
--   sound.lua     the sounds, a voice and the music                           arms.lua      the shapes of the named weapons
-- The figures of the great foes are in greatfoes.lua, those of the dragon in hatchling.lua, and the ox is in the folder wildtales.
-- scripts/thornkeep/longhunt.lua draws the pictures, finds the places and tests the rules. World.places.longhunt holds the places.
local P={}
local function part(name) return require('more.longhunt.'..name) end
P.part=part
-- The foes of the hunt. core.lua counts the victories over them.
P.prey={thunder_ox=true}

function P.defs(D,kit) end
function P.data(X,kit)
  for _,q in ipairs(part 'rares'.list) do P.prey[q.id]=true end
  for _,q in ipairs(part 'great'.list) do P.prey[q.id]=true end
  part 'rares'.creatures(X,kit) part 'rares'.items(X,kit)
  part 'great'.creatures(X,kit) part 'great'.items(X,kit)
  part 'ox'.creatures(X,kit) part 'ox'.items(X,kit)
  part 'dragon'.creatures(X,kit) part 'dragon'.items(X,kit)
  part 'words'.data(X,P)
  for id in pairs(P.prey) do if X.creatures[id] and not X.creatures[id].tune then X.creatures[id].tune=id=='drowned_queen' and 'lh_queen' or (X.creatures[id].size or 2)>=5 and 'lh_great' or 'lh_hunt' end end
  -- The rows of the mounts come last, because a save holds their numbers.
  part 'dragon'.mounts(X)
end
function P.models(M,kit) part 'looks'.models(M,kit) part 'arms'(kit and kit.Arms) end
function P.cast(add,C) part 'looks'.cast(add,C) part 'great'.cast(add,C) end
function P.game(G,kit)
  P.words=part 'words'
  for _,name in ipairs{'core','rares','great','ox','dragon','trophies','daily','words'} do part(name).game(G,kit,P) end
  -- The Book reads all packs, so it comes last.
  part 'ledger'.game(G,kit,P)
end
function P.deeds(M,kit)
  kit.keep[#kit.keep+1]='longhunt'
  part 'dragon'.acts(M,kit) part 'daily'.deeds(M,kit) part 'words'.deeds(M,kit)
end
function P.ui(U,kit) part 'dragon'.ui(U,kit) part 'trophies'.ui(U,kit) part 'words'.ui(U,kit,P) end
function P.voices(specs,families) part 'sound'.voices(specs,families) end
function P.music(themes) part 'sound'.music(themes) end
-- The heaviest views of this pack: Old Scree with his helpers and the dragon of the hero, and a house full of trophies.
function P.trial(T)
  T.scene('hunt','Old Scree with four plates off, three miners, the young dragon and a shower of rocks',function()
    local G=require 'game'
    local a=require('world').places.longhunt.arenas.scree
    T.go(a.x+3,a.y+4) T.hour(11) T.weather 'clear' T.alone()
    part 'core'.state().dragon={kind='fire',stage=2,open=0,fed=3,tricks={breath=true},name='Brann'}
    part 'dragon'.join()
    local m=G.spawn('old_scree',a.x,a.y,{}) m.hold,m.secret=nil,nil m.extra=4 m.target=G.hero m.hp,m.max=1e6,1.2e6 m.trial=true
    part 'great'.come(m)
    return T.fight()
  end)
  T.scene('trophies','a manor with a head, a banner or a statue on each place',function()
    local G,M,X,World=require 'game',require 'deeds',require 'data',require 'world'
    local t=part 'trophies'
    local plan=#X.houses
    local p=X.houses[plan]
    T.hour(12) T.weather 'clear'
    for y=240,340 do for x=240,340 do if M.canBuild(plan,x,y) then
      M.build(nil,plan,x,y)
      local q=G.houses[#G.houses]
      for i=1,#t.places(plan) do local id=t.list[(i*4-1)%#t.list+1].id t.state().own[id]=true t.set(q,i,id) end
      T.go(x+p.w/2,y+p.h/2+.5) T.alone()
      return
    end end end
  end)
end
return P
