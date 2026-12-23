-- The wreck of the Drowned Queen. Its masts stand out of the sea, and its hold is a cave of two levels below the water.
-- A hero with a charm of breath dives from a boat or from the deck of a ship. Without the charm, nobody stays there for long.
local K={}
local sin,cos,pi,min,max,floor,sqrt=math.sin,math.cos,math.pi,math.min,math.max,math.floor,math.sqrt
local rnd=math.random
local GOOD,BAD,DEEP='aade78','ff6a7a','9ad8e0'
local G,S,World,D,place
-- The things of the sea ground and of the ship.
function K.defs(D,kit)
  local T,solid=kit.thing,kit.solid
  T('sea_coral',solid{v=3}) T('sea_weed',{v=2}) T('sea_shell',solid{light={120,230,255,72}}) T('sea_mast',solid{tall=true}) T('sea_anchor',solid{}) T('sea_cannon',solid{v=2}) T('sea_queen',solid{tall=true})
  D.wall('reefwall',nil,nil,3,true)
end
local function down() return place and World.region[World.at(G.hero.x,G.hero.y)]==200+place.cave end
K.down=function() return G.hero and down() or false end
function K.breathes(h) h=h or G.hero return (h.worn and h.worn.gills or 0)>0 end
-- The ship of the hero that waits near the wreck.
local function waits() local s=S.mine(true) return s and place and (s.x-place.sea[1])^2+(s.y-place.sea[2])^2<44*44 and s or nil end
function K.dive()
  local h=G.hero
  if h.shade or h.cross then return false end
  if not K.breathes(h) then G.say('You hold your breath and look down. It is too deep. You need a charm of breath.',BAD) G.sound('deny') return false end
  if h.mount then G.getOff('boat') end
  h.steers=nil
  local s=h.ship
  if s and s.pilot==h then S.unhelm(h) end
  G.sound('splash') G.burst(h.x,h.y,S.SEA+2,16,206,230,255,1.6,{up=60,life=.7})
  G.travel(place.start[1],place.start[2])
  h.boat=nil
  h.z=World.z(h.x,h.y)
  h.flags.sails_dived=true
  G.say('You sink past the masts. The charm hums, and you breathe water.',DEEP)
  return true
end
function K.surface()
  local h=G.hero
  local s=waits()
  -- A shade needs no deck and no boat. It walks over the water to the next altar.
  if h.shade then G.travel(place.sea[1]+2,place.sea[2]+2) h.x,h.y,h.z=place.sea[1]+2,place.sea[2]+2,S.SEA
  elseif s then S.embark(s) G.say('You climb on the deck of the '..s.name..', wet to the bones.',GOOD)
  else
    local x,y=place.sea[1]+2,place.sea[2]+2
    for r=1,8 do for k=0,7 do local a=k*pi/4 local u,v=place.sea[1]+cos(a)*r*1.2,place.sea[2]+sin(a)*r*1.2 if World.clear(u,v,.28,true) then x,y=u,v break end end if World.clear(x,y,.28,true) then break end end
    G.travel(x,y) h.x,h.y=x,y h.boat,h.z=true,S.SEA
    G.say('You come up between the masts. A small boat drifts there.',GOOD)
  end
  G.sound('splash') h.dirty=true
end
function K.game(game,kit)
  G,S,World,D=game,require 'ship',require 'world',require 'defs'
  place=require('places').sails
  if not place then return end
  K.place=place
  local enter=G.enter
  function G.enter(x,y)
    -- The way up out of the first level ends on the sea.
    if x==place.up[1] and y==place.up[2] then return K.surface() end
    return enter(x,y)
  end
  local bub,choke=0,0
  G.on('update',function(dt)
    local h=G.hero
    if not down() then choke=0 return end
    bub=bub-dt
    if bub<=0 then
      bub=.16
      -- Bubbles rise from the hero and out of the sand.
      if not h.shade and rnd()<.32 then G.burst(h.x,h.y,h.z+26,1+rnd(2),200,240,255,.3,{up=34,life=1.6,fall=-16}) end
      local x,y=h.x+rnd()*20-10,h.y+rnd()*20-10
      if World.block[World.at(x,y)]==0 then G.burst(x,y,World.z(x,y)+2,1,160,220,240,.2,{up=26,life=2,fall=-14}) end
    end
    if h.shade or K.breathes(h) then choke=0 return end
    choke=choke+dt
    if choke>1 then
      choke=choke-1
      h.hp=h.hp-h.max*.05 G.sound('hurt',h,.5)
      if not K.warned or K.warned<G.time then K.warned=G.time+9 G.say('You cannot breathe. Put the charm of breath on.',BAD) end
      if h.hp<=0 then G.die() end
    end
  end)
  -- The dead of the hold stand up with a cloud of sand.
  G.on('kill',function(m,_,mine) if mine and m.mob=='drowned_purser' then local f=G.hero.flags if not f.sails_purser then f.sails_purser=true K.prize(m) end end end)
end
function K.prize(m)
  local it=G.relic('tidefork')
  if not G.add(it) then G.bodies[#G.bodies+1]={body=true,x=m.x,y=m.y,z=m.z,icon='i_tidefork',t=900,age=0,name=G.itemName(it),items={it},tall=-10,lift=0,small=true,raised=true} end
  require('deeds').got(it)
  G.say('The Tidefork lies in his ledger.','ffda48') G.sound('triumph')
end
function K.deeds(M,kit)
  if not place then return end
  local A=M.do_
  local function near(h,r) return h.y<D.LAND and (h.x-place.sea[1])^2+(h.y-place.sea[2])^2<r*r end
  -- This moment comes at the wheel and in the small boat.
  G.on('sail',function(h,offer) if near(h,h.ship and 11 or 5) and not (h.ship and h.ship.v>2.4) then offer(.7,h.x,h.y,{kind='dive',label='Dive to the wreck',x=place.sea[1],y=place.sea[2]}) end end)
  G.on('focus',function(h,offer)
    if h.shade or h.steers or not h.ship or not near(h,11) then return end
    offer(1.6,h.x+h.fx,h.y+h.fy,{kind='dive',label='Dive to the wreck',x=place.sea[1],y=place.sea[2]})
  end)
  function A.dive() K.dive() end
end
return K
