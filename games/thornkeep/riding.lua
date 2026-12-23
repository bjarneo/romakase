-- Riding: the steeds of the hero, the call, the way into the saddle and out of it, the gallop, and what a rider pays.
-- This module draws nothing.
--
-- hero.steeds[mob]={mob=,name=,hp=,rest=,cloth=} is one steed, and hero.steed is the mob that the hero has chosen.
-- hp is nil for full health. rest is the minute of G.clock at which a steed that fell is well again.
-- hero.mount is the number of a row in X.mounts while the hero rides, and hero.mountPet is the record of the steed below him.
-- A steed that stands in the realm is a creature with pet=record and steed=true. Foes leave it alone, and it does not fight.
--
-- Each ride goes through these functions, so a pack has one place for each step:
--   G.ride(m)        Button R2. In the saddle, the field button(hero) of the row gets the press first. It returns true when it used
--                    the press, for example for a steed that takes off. Else the ride ends. On the ground, R2 calls the steed.
--   G.callSteed(p)   The steed p comes to the hero. The field come(m,dt) of its row can move it in another way than a run,
--                    and returns true while it does. m.comes holds the state of the call.
--   G.nextSteed()    The steed that R2 calls next: the chosen one, or the fastest other one while it rests.
--   G.mountUp(m)     The hero swings into the saddle of the creature m. Moment: ride(hero,p).
--   G.getOff(why)    The hero leaves the saddle. why is nil for the button, or boss, door, boat, death, travel, thrown or leave.
--                    Moment: dismount(hero,p,why).
-- Fields of a row in X.mounts, besides id, mob, name, speed and step:
--   tireless   A gallop costs less stamina.             light   Plants and forest do not slow it.
--   gentle     Prey does not run away from its rider.   push    The first blow after a run pushes the foe this many tiles.
--   quiet      Creatures see its rider later.           steady  Cold and a heavy pack do not slow its rider.
--   pack       A factor for the blows of the pets.      brave   It goes near a boss.
--   fly        The table of a steed that flies. more/wings.lua tells its fields. R2 then takes off and lands, and L2 ends the ride.
local World,X,D=require 'world',require 'data',require 'defs'
local floor,ceil,min,max,abs,sqrt,sin,cos,exp,pi=math.floor,math.ceil,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.exp,math.pi
local rnd=math.random
local LAND=D.LAND
return function(G,kit)
local dist,face,walk,clamp,steps=kit.dist,kit.face,kit.walk,kit.clamp,kit.steps
local REST=1440            -- The minutes of rest after a fall: one day of the realm.
local FLED=10              -- The seconds that a steed runs after its rider fell.
local DASH,DASHTIME=1.45,.9 -- The factor for the speed of a gallop, and its seconds.
local FEAR,CLOSE=12,7      -- A steed stops this many tiles before a boss that it sees, or that is behind a wall.
G.RUSH=4                   -- The tiles of a run that give the next blow more force.
local function no(text) G.say(text,'ff6a7a') G.sound('deny') return false end
local function rowOf(p) return X.mounts[X.creatures[p.mob].ride] end
G.mountOf=rowOf
-- "The Horse", or the own name of a steed.
function G.steedName(p) return (p.name==G.tameName(p.mob) or p.name==X.creatures[p.mob].name) and 'The '..p.name or p.name end
local function full(p) return X.creatures[p.mob].hp end

-- Tell if the place x,y is outside the picture by more pixels than over.
local function hidden(x,y,over)
  local h=G.hero
  local w,tall=G.view()
  local u,v=abs((x-h.x)-(y-h.y))*16,((x-h.x)+(y-h.y))*8
  return u>w/2+over or v>tall/2+over+12 or v<-tall/2-over+4
end

-- Creatures on the ground ------------------------------------------------------------
-- The scene replaces this function with one that shows the saddle and the cloth.
function G.steedLook(p) return G.look(p.mob=='horse' and 'saddled' or X.creatures[p.mob].look) end
function G.saddle(m) m.look=m.steed and G.steedLook(m.pet) or G.look(m.pet and m.mob=='horse' and 'saddled' or m.def.look) end
function G.callPet(p,x,y)
  local steed=G.hero.steeds[p.mob]==p or G.hero.mountPet==p
  local m=G.spawn(p.mob,x,y,{pet=p,side='ally',fighter=not steed or nil,steed=steed or nil,calm=steed or nil,name=p.name})
  G.saddle(m)
  m.hp=min(m.max,p.hp or m.max)
  return m
end
-- The creature of a record, or nil when it is not near the hero.
local function find(p) for _,m in ipairs(G.mobs) do if m.pet==p and not m.dead then return m end end end
G.findPet=find
local function leave(m) m.pet.hp=m.hp m.dead=true end

-- Choice --------------------------------------------------------------------------------
-- The number of the chosen steed among the mounts and its record, or nil.
function G.chosen() local h=G.hero local p=h.steed and h.steeds[h.steed] return p and X.creatures[p.mob].ride,p end
-- The fastest steed that is well, or nil.
local function swiftest()
  local best,fast=nil,0
  for _,p in pairs(G.hero.steeds) do local v=rowOf(p).speed if not p.rest and v>fast then best,fast=p,v end end
  return best
end
-- The steed of the next call, in the same form. main.lua prepares its pictures.
function G.nextSteed()
  local n,p=G.chosen()
  if p and p.rest then p=swiftest() n=p and X.creatures[p.mob].ride end
  return n,p
end
-- A pet that can carry a rider becomes a steed. It leaves its places to others, and it does not fight any more.
function G.toSteed(p)
  local h=G.hero
  if h.steeds[p.mob] then return no('You have a steed of this kind already.') end
  for i,q in ipairs(h.pets) do if q==p then table.remove(h.pets,i) break end end
  h.steeds[p.mob],h.steed=p,p.mob
  local m=find(p)
  if m then m.steed,m.calm,m.fighter,m.target,m.wind,m.stay=true,true,nil,nil,nil,nil G.stopDeed(m) G.saddle(m) end
  return true
end
-- A steed fights beside the hero as a pet again, when there are places for it.
function G.toPet(p)
  local h=G.hero
  if X.creatures[p.mob].peace then return no(G.steedName(p)..' fights nobody.') end
  if p.rest then return no(G.steedName(p)..' needs its rest first.') end
  if not G.hasPlace(p.mob) then return no(G.noPlace(p.mob)) end
  if h.wings and h.mountPet==p then return no('Land first.') end
  if h.mountPet==p then G.getOff('leave') end
  local m=find(p)
  G.lose(p)
  h.pets[#h.pets+1]=p
  if m then m.steed,m.calm,m.fighter,m.comes=nil,nil,true,nil G.saddle(m)
  else local x,y=G.place(h.x+1,h.y+1) G.callPet(p,x,y) end
  return true
end
-- Take a steed out of the list. The hero chooses the fastest one of the others.
function G.lose(p)
  local h=G.hero
  if h.mountPet==p then G.getOff('leave') end
  h.steeds[p.mob]=nil
  if h.steed==p.mob then
    local q=swiftest() or select(2,next(h.steeds))
    h.steed=q and q.mob
  end
end

-- The boss that a steed fears near the hero, or nil. A creature with joust in its row does not frighten a steed.
function G.dread()
  local h=G.hero
  for _,m in ipairs(G.mobs) do
    if (m.boss or m.def.lord) and not m.dead and not m.pet and not m.def.joust then
      local d=dist(m,h)-(m.wide or 0)
      if d<FEAR and World.together(m.x,m.y,h.x,h.y) and (d<CLOSE or World.sight(m.x,m.y,h.x,h.y)) then return m end
    end
  end
end
-- The hero stands in a house. A steed stays outside, except in a stable.
local function indoors(x,y)
  local b=World.build[World.at(x,y)]
  local r=b>0 and World.places.buildings[b]
  return r and r.kind~='stable' and r or nil
end
local function hours(p) local n=max(1,ceil((p.rest-G.clock)/60)) return n==1 and '1 hour' or n..' hours' end
G.restLeft=hours
-- The hero is on the water: in his boat, on a ship, or on the plank between a ship and the shore.
local function afloat(h) return h.boat or h.ship or h.cross end
-- Why the steed p cannot come now, or nil.
local function reason(p)
  local h=G.hero
  if h.shade then return 'No steed carries a shade.' end
  if afloat(h) then return 'No steed walks on the water.' end
  if p.rest then return G.steedName(p)..' rests after its fall for '..hours(p)..' more. Your sleep helps.' end
  if (p.fled or 0)>G.time then return ('%s still runs from the fight. Call it in %d seconds.'):format(G.steedName(p),ceil(p.fled-G.time)) end
  if indoors(h.x,h.y) then return G.steedName(p)..' waits outside.' end
  local b=not rowOf(p).brave and G.dread()
  if b then return G.steedName(p)..' does not come near '..b.name..'.' end
end

-- Button R2 ------------------------------------------------------------------------------------
function G.ride(m)
  local h=G.hero
  if h.shade or h.fling then return end
  if h.mount then
    local row=X.mounts[h.mount]
    if row.button and row.button(h) or row.fly and G.flyButton(h) then return end
    G.getOff() return
  end
  if afloat(h) then return no('No steed walks on the water.') end
  local p=m and m.pet
  if p and h.steeds[p.mob]~=p then
    if h.steeds[p.mob] or not m.def.ride then return no('You have a steed of this kind already.') end
    G.toSteed(p)
  end
  -- The steed that the hero mounts by hand is the one of his choice.
  if p then h.steed=p.mob end
  p=p or h.steed and h.steeds[h.steed]
  if not p or p.rest then
    local other=swiftest()
    if other and p then G.say(G.steedName(p)..' rests. '..G.steedName(other)..' comes.') end
    -- A hero of an older realm can have a beast in his pack that carries him.
    if not other and not p then
      local fast=0
      for _,q in ipairs(h.pets) do local c=X.creatures[q.mob] if c.ride and X.mounts[c.ride].speed>fast then other,fast=q,X.mounts[c.ride].speed end end
      if other then G.toSteed(other) G.say(G.steedName(other)..' is your steed now.','ffda48') end
    end
    p=other or p
  end
  if not p then return no('You have no steed. Tame a beast that can carry you, or buy a horse at a stable.') end
  return G.callSteed(p)
end

-- The chosen steed waits beside the hero after a load.
function G.waits()
  local h=G.hero
  local _,p=G.chosen()
  if p and not h.mount and not h.shade and not reason(p) then G.callPet(p,G.place(h.x+1,h.y+1)) end
end

-- The call -----------------------------------------------------------------------------------------
-- A place outside the picture from which a way leads to the hero, and the length of this way in tiles.
-- The steed likes a short way, a straight one, and one from behind a hero who walks.
local function entrance(r)
  local h=G.hero
  G.wide,G.flow=G.time+8,nil
  local cx,cy=floor(h.x)+.5,floor(h.y)+.5
  local deep=h.y>=LAND
  local best,bx,by,way=1e9
  local tests=60
  for j=-30,30 do for i=-30,30 do
    local x,y=cx+i,cy+j
    local n=steps(x,y)
    if n and n>=7 and n<=34 then
      -- In a cave, the light of the hero ends before the picture does.
      if (hidden(x,y,30) or deep and i*i+j*j>90) and World.clear(x,y,r) and World.build[World.at(x,y)]==0 then
        local d=sqrt(i*i+j*j)
        local score=n+(h.moving and 5 or 1.5)*(i*h.fx+j*h.fy)/d+rnd()*2
        -- A test of the whole way takes time, so only the good places get one.
        if score<best+5 and tests>0 then tests=tests-1 if World.way(x,y,h.x,h.y,r) then score=score-5 end end
        if score<best then best,bx,by,way=score,x,y,max(d,n*.8) end
      end
    end
  end end
  return bx,by,way
end
-- A place near the hero for a room without a way from outside: as far from him as the room allows.
local function corner(r)
  local h=G.hero
  local best,bx,by=0
  for j=-6,6 do for i=-6,6 do
    local x,y=floor(h.x)+.5+i,floor(h.y)+.5+j
    local n=steps(x,y)
    if n and n>best and n<=8 and World.clear(x,y,r) and World.build[World.at(x,y)]==0 then best,bx,by=n,x,y end
  end end
  return bx,by
end
local dust,ground={up=16,life=.6,fall=30,size=2},{up=22,life=.5,fall=60,size=2}
local function kick(x,y,z,n,power) G.burst(x,y,z+2,n,198,180,150,power or 1.1,ground) end
-- The hero can swing up now. A blow, a spell and a roll end first.
local function ready(h) return not (h.rollX or h.fling or h.casting or h.swingT and not h.struck or (h.stun or 0)>0 or h.shade or afloat(h)) end
function G.callSteed(p)
  local h=G.hero
  local why=reason(p)
  if why then return no(why) end
  -- The hero can call another steed from the saddle. He gets off first.
  if h.mount then
    if h.mountPet==p then return true end
    if h.wings then return no('No other steed comes up here. Land first.') end
    G.getOff('leave')
  end
  local m=find(p)
  if m and m.comes then return true end
  if m and dist(m,h)<1.3 and ready(h) and World.way(h.x,h.y,m.x,m.y,.26) then G.mountUp(m) return true end
  local far=m and dist(m,h)
  -- A whistle for a steed that is far away, and a click of the tongue for one that waits here.
  local loud=not far or far>5
  if loud then
    if (h.pose or 0)<=0 and not h.swingT and not h.casting then G.act(h,'whistle',.6,nil,{move=true}) end
    G.sound('whistle')
  else G.sound('click') end
  h.sneak,h.gather,h.fishing=nil,nil,nil
  local r=.34
  local way
  if m then
    G.wide,G.flow=G.time+8,nil
    m.bolted,m.stay,m.leaves=nil,nil,nil
    way=World.way(m.x,m.y,h.x,h.y,r) and far or (steps(m.x,m.y) or 99)*.8
    -- A gorge or a river lies between them. The steed takes another way.
    if way>24 then kick(m.x,m.y,m.z,8) leave(m) m=nil end
  end
  if not m then
    local x,y
    x,y,way=entrance(r)
    if not x then
      G.flow=nil
      x,y=corner(r)
      way=6
      if not x then x,y,way=h.x,h.y,0 end
      G.burst(x,y,World.z(x,y)+8,16,198,180,150,1.6,dust)
    end
    m=G.callPet(p,x,y)
    face(m,h.x,h.y)
  end
  -- It is here after 1.5 seconds, from each distance.
  m.comes={t=0,speed=clamp(way/1.25,7.5,16),cry=loud and .35,side=rnd()<.5 and 1 or -1,look=0}
  m.target,m.wind=nil,nil
  return true
end
-- Move a steed in short steps, because a quick body must not pass through a wall. Return the way that it went.
local function go(m,dx,dy,speed,dt)
  local l=sqrt(dx*dx+dy*dy)
  local far=min(l,speed*dt)
  if far<1e-4 then return 0 end
  dx,dy=dx/l,dy/l
  local n=ceil(far/.25)
  local x,y=m.x,m.y
  for _=1,n do World.move(m,dx*far/n,dy*far/n,m.r) end
  local a,b=m.x-x,m.y-y
  local d=sqrt(a*a+b*b)
  if d>1e-4 then m.moving,m.z,m.fx,m.fy=.12,World.z(m.x,m.y),a/d,b/d end
  return d
end
-- The farthest place on the way to the hero that the steed reaches in a straight line.
local function lead(m,tx,ty)
  if World.way(m.x,m.y,tx,ty,m.r) then return tx,ty end
  local x,y=floor(m.x)+.5,floor(m.y)+.5
  local s=steps(x,y)
  if not s then return end
  local gx,gy
  for _=1,10 do
    local best,bx,by=s
    for j=-1,1 do for i=-1,1 do
      local v=(i~=0 or j~=0) and steps(x+i,y+j)
      if v and v<best and (i==0 or j==0 or steps(x+i,y) and steps(x,y+j)) then best,bx,by=v,x+i,y+j end
    end end
    if not bx then break end
    if World.way(m.x,m.y,bx,by,m.r) then gx,gy=bx,by elseif gx then break end
    x,y,s=bx,by,best
  end
  return gx or x,gy or y
end
local function come(m,dt)
  local h,c=G.hero,m.comes
  if h.shade or h.mount or afloat(h) then m.comes=nil return end
  if indoors(h.x,h.y) then m.comes=nil G.say(G.steedName(m.pet)..' waits outside.') return end
  c.t=c.t+dt
  if c.cry and c.t>=c.cry then c.cry=nil G.voice(m,'call',.9,true) end
  local row=X.mounts[m.def.ride]
  if row.come and row.come(m,dt) or row.fly and G.flyIn(m,dt) then return end
  local dx,dy=h.x-m.x,h.y-m.y
  local d=sqrt(dx*dx+dy*dy)
  -- No wall is thin enough to stand between them now. Only the corner of one can.
  local near=d<1.05
  if not c.here then
    -- The steed runs to a place beside the hero, so it stops with its flank to him. It keeps this side at the end of the way.
    if d>2.4 or not c.ax then
      local ax,ay=dx/max(.01,d),dy/max(.01,d)
      if h.moving then ax,ay=h.fx,h.fy end
      if World.clear(h.x-ay*c.side*.75,h.y+ax*c.side*.75,m.r) then c.ax,c.ay=ax,ay
      elseif World.clear(h.x+ay*c.side*.75,h.y-ax*c.side*.75,m.r) then c.ax,c.ay,c.side=ax,ay,-c.side
      else c.ax,c.ay=0,0 end
    end
    local tx,ty=h.x-c.ay*c.side*.75,h.y+c.ax*c.side*.75
    c.look=c.look-dt
    if c.look<=0 or not c.gx then c.look=.06 c.gx,c.gy=lead(m,tx,ty) end
    if c.gx and World.way(m.x,m.y,tx,ty,m.r) then c.gx,c.gy=tx,ty end
    local rest=sqrt((tx-m.x)^2+(ty-m.y)^2)
    -- A hero who runs away needs a faster steed.
    local speed=max(c.speed,h.moving and 9 or 0)*(rest<1.8 and .45+.55*rest/1.8 or 1)
    if c.gx then
      go(m,c.gx-m.x,c.gy-m.y,speed,dt)
      c.puff=(c.puff or 0)-dt
      if c.puff<=0 then c.puff=.09 kick(m.x-m.fx*.5,m.y-m.fy*.5,m.z,1,.7) end
    end
    if rest<.2 or near and (h.moving or d<.6 or c.t>2.2) then
      c.here=true
      kick(m.x+m.fx*.4,m.y+m.fy*.4,m.z,7,1.4)
      if c.ax~=0 or c.ay~=0 then m.fx,m.fy=c.ax,c.ay end
    end
  elseif d>1.5 then c.here=nil end
  if c.here and near and ready(h) then G.mountUp(m) return end
  -- Something holds the steed. It jumps to the hero, because a call always works.
  if c.t>3.4 and ready(h) then
    kick(m.x,m.y,m.z,8)
    m.x,m.y,m.z=h.x,h.y,h.z
    G.mountUp(m)
  end
end

-- The saddle ---------------------------------------------------------------------------------------------
function G.mountUp(m)
  local h,p=G.hero,m.pet
  if World.way(h.x,h.y,m.x,m.y,.26) then h.x,h.y,h.z=m.x,m.y,World.z(m.x,m.y) end
  p.hp=m.hp<m.max and m.hp or nil
  h.mount,h.mountPet=m.def.ride,p
  h.fx,h.fy=m.fx,m.fy
  m.dead=true
  h.sneak,h.gather,h.fishing,h.rollX,h.rollT,h.run,h.dash=nil,nil,nil,nil,nil,0,nil
  h.vx,h.vy,h.pace=0,0,0
  h.openX,h.openY,h.dreadT=nil,nil,.3
  if G.knows('mount',h.mount) then
    h.seat={t=0,time=.2}
    G.act(h,'mount',.45,nil,{move=true})
  else
    h.pose=0
    h.seat={t=0,time=.12,drop=true}
  end
  kick(h.x,h.y,h.z,5,.9)
  G.sound('mount')
  G.voice(m,'blow',.6,true)
  G.focusT=0
  G.tell('ride',h,p)
end
-- The free place beside the pair for the feet of the hero. The side that is closer to the player comes first, so the steed does not hide him.
local function beside(x,y,fx,fy)
  local s=fx-fy>0 and 1 or -1
  for k=1,6 do
    local a,b
    if k==1 then a,b=-fy*s,fx*s elseif k==2 then a,b=fy*s,-fx*s elseif k==3 then a,b=-fx,-fy elseif k==4 then a,b=fx,fy elseif k==5 then a,b=.707,.707 else a,b=-.707,-.707 end
    local u,v=x+a*.8,y+b*.8
    if World.way(x,y,u,v,.26) and not (indoors(u,v) and not indoors(x,y)) then return u,v end
  end
  return x,y
end
-- The end of a ride. The steed stands where the pair stood, and the hero stands beside it.
local function down(why)
  local h=G.hero
  local p,x,y,fx,fy=h.mountPet,h.x,h.y,h.fx,h.fy
  h.mount,h.mountPet,h.seat,h.dash,h.run,h.vx,h.vy,h.pace=nil,nil,nil,nil,nil,nil,nil,nil
  -- What holds the feet of the steed does not hold the rider.
  h.hop,h.root,h.goal=nil,0,nil
  if h.poseId=='dismount' or h.poseId=='mount' then h.pose=0 end
  local m
  -- A steed does not stand on a deck or in the water. It goes home.
  if p and not h.ship and World.block[World.at(x,y)]<2 then
    m=G.callPet(p,x,y)
    m.fx,m.fy,m.think,m.ai=fx,fy,.5,2
  end
  if why=='door' then
    -- The hero stands in the doorway. The steed waits at its last place outside.
    if m and h.openX then m.x,m.y=h.openX,h.openY m.z=World.z(m.x,m.y) end
  elseif why~='death' and why~='boat' then
    h.x,h.y=beside(x,y,fx,fy) h.z=World.z(h.x,h.y)
  end
  h.openX,h.openY=nil,nil
  if why~='death' then G.sound('mount') end
  G.focusT=0
  G.tell('dismount',h,p,why)
  return m
end
local atOnce={death=true,boat=true,travel=true,thrown=true,leave=true}
function G.getOff(why)
  local h=G.hero
  if not h.mount then h.seat=nil return false end
  -- In the air, the hero stays in the saddle. A pack that takes the steed away finds the pair on the ground.
  if h.wings then
    if not atOnce[why] then return false end
    local x,y=World.shore(h.x,h.y)
    if x then h.x,h.y,h.z=x,y,World.z(x,y) end
    G.grounded(h)
  end
  if atOnce[why] or not G.knows('dismount',h.mount) then down(why) return true end
  if h.seat and h.seat.down then return true end
  h.seat={t=0,time=.35,down=true,why=why}
  h.gather,h.swingT,h.casting,h.want=nil,nil,nil,nil
  -- The movement goes to the side on which the hero lands: the tiles forward and to the left.
  local x,y=beside(h.x,h.y,h.fx,h.fy)
  x,y=x-h.x,y-h.y
  h.goal={x*h.fx+y*h.fy,x*h.fy-y*h.fx}
  G.act(h,'dismount',.35)
  return true
end
-- Go on with the way into the saddle or out of it. Return true while the hero cannot steer.
function G.seatStep(h,dt)
  local s=h.seat
  s.t=s.t+dt
  if s.down then
    if s.t>=s.time or not h.mount then if h.mount then down(s.why) else h.seat=nil end end
    return true
  end
  -- Without a movement of its own, the pair sinks a little below the new weight.
  if s.drop then h.hop=s.t<s.time and 5*(1-s.t/s.time) or nil end
  if s.t>=s.time then h.seat=nil return false end
  return true
end
-- End a state between the ground and the saddle at once, for example before a journey.
function G.settleRide()
  local h=G.hero
  if not h.seat then return end
  if h.seat.down and h.mount then down('travel') else h.seat,h.hop=nil,nil end
end

-- The ride -------------------------------------------------------------------------------------------------
local soft={}              -- 1 for each plant that slows a mount.
for i,t in ipairs(D.things) do for name in ('bush berries fern reeds tallgrass wheat cabbage redcap'):gmatch('%a+') do if t.name==name then soft[i]=true end end end
local forest,mud=D.t.forest,D.t.mud
-- The speed of a rider before spells, wounds and a heavy pack.
function G.ridePace(h,row,speed,dt)
  speed=speed*row.speed
  if h.dash then
    h.dash=h.dash-dt
    if h.dash<=0 then h.dash=nil else speed=speed*DASH end
  end
  if not row.light then
    local i=World.at(h.x,h.y)
    if soft[World.thing[i]] or World.floor[i]==0 and (World.terrain[i]==forest or World.terrain[i]==mud) then speed=speed*.86 end
  end
  return speed
end
-- A mount finds its way around a tree. It takes the side on which the way ahead is free.
local function veer(h,ux,uy,k)
  for q=1,3 do for s=1,-1,-2 do
    local side=s*(h.veer or 1)
    local o=q*.3*side
    local x,y=h.x-uy*o,h.y+ux*o
    if World.way(h.x,h.y,x,y,.26) and World.way(x,y,x+ux*.7,y+uy*.7,.26) then
      h.veer=side
      World.move(h,-uy*k*.9*side,ux*k*.9*side,.26)
      return true
    end
  end end
  return false
end
-- One step of a ride in the direction wx,wy. The pair needs a moment to speed up, to turn and to stop.
function G.rideStep(h,row,wx,wy,speed,dt)
  local vx,vy=h.vx or 0,h.vy or 0
  local moving=wx~=0 or wy~=0
  -- A gallop without a direction goes ahead.
  if h.dash and not moving and not h.seat and (h.stun or 0)<=0 then wx,wy,moving=h.fx,h.fy,true end
  if moving and not (h.swingT and h.swingAt>-.1 and (h.pace or 0)<2) then h.fx,h.fy=wx,wy end
  if (h.root or 0)>0 or h.gather and not moving then moving,wx,wy,vx,vy=false,0,0,0,0 end
  local k=1-exp(-dt*(moving and 9 or 14))
  vx,vy=vx+(wx*speed-vx)*k,vy+(wy*speed-vy)*k
  local pace=sqrt(vx*vx+vy*vy)
  if pace<.2 then vx,vy,pace=0,0,0 end
  local ox,oy=h.x,h.y
  if pace>0 then
    local far=pace*dt
    local n=ceil(far/.25)
    local ux,uy,a=vx/pace,vy/pace,far/n
    local stuck
    for _=1,n do
      local x,y=h.x,h.y
      World.move(h,ux*a,uy*a,.26)
      if (h.x-x)*ux+(h.y-y)*uy<a*.4 then stuck=true if not veer(h,ux,uy,a) then break end end
    end
    if stuck then vx,vy=(h.x-ox)/dt,(h.y-oy)/dt end
  end
  local dx,dy=h.x-ox,h.y-oy
  local d=sqrt(dx*dx+dy*dy)
  h.vx,h.vy=vx,vy
  h.pace=(h.pace or 0)+(d/dt-(h.pace or 0))*min(1,dt*12)
  -- A run without a stop gives the next blow its force.
  h.run=d>speed*dt*.4 and (h.run or 0)+d or 0
  if d>0 then
    if moving then h.gather=nil end
    h.step=(h.step or 0)+d
    if h.step>1.05 then h.step=0 end
    if h.dash then
      h.puff=(h.puff or 0)-dt
      if h.puff<=0 then h.puff=.07 kick(h.x-h.fx*.6,h.y-h.fy*.6,World.z(h.x,h.y),2,1) end
    end
  end
  -- The rules of the place: a steed does not go near a boss, and it does not go into a house.
  h.dreadT=(h.dreadT or 0)-dt
  if indoors(h.x,h.y) then
    if (h.air or 0)<=0 and h.openX and not (h.seat and h.seat.down) then
      if h.mountPet then G.say(G.steedName(h.mountPet)..' waits outside.') end
      G.getOff('door')
    end
  else h.openX,h.openY=h.x,h.y end
  if h.dreadT<=0 and h.mount then
    h.dreadT=.2
    local b=not row.brave and (h.air or 0)<=0 and G.dread()
    if b and not (h.seat and h.seat.down) then
      if h.mountPet then G.say(G.steedName(h.mountPet)..' does not go near '..b.name..'. You get off.','ffb46a') G.sound('deny') end
      G.getOff('boss')
    end
  end
end
-- Button B in the saddle. again is true for a button that stays down: the gallop goes on without a break while the hero has stamina.
function G.gallop(again)
  local h=G.hero
  if not h.mount or h.shade or h.seat or h.fling or (h.stun or 0)>0 then return false end
  if h.wings then return G.wingBurst(h,again) end
  if again and ((h.dash or 0)>.08 or not h.dash and h.stam<35) then return false end
  local row=X.mounts[h.mount]
  local cost=row.tireless and 9 or 14
  if h.stam<cost then if not again then G.sound('deny') end return false end
  local fresh=not h.dash
  h.stam,h.dash,h.root=h.stam-cost,DASHTIME,0
  h.gather=nil
  if fresh then
    -- The pair leaps ahead at once.
    local v=3.5
    h.vx,h.vy=(h.vx or 0)+h.fx*v,(h.vy or 0)+h.fy*v
    kick(h.x-h.fx*.5,h.y-h.fy*.5,h.z,9,1.6)
    G.sound('dodge')
    if h.mountPet then G.neigh(h.mountPet,'blow',.55) end
  end
  return true
end
-- Play a part of the voice of the steed below the hero.
local seat={}
function G.neigh(p,part,volume)
  local h=G.hero
  if seat.mob~=p.mob then seat={mob=p.mob,def=X.creatures[p.mob],look=G.steedLook(p)} end
  seat.x,seat.y=h.x,h.y
  return G.voice(seat,part,volume,true)
end

-- Blows of a rider -----------------------------------------------------------------------------------------------
-- The rider passes his target. His blow then lands a moment earlier.
function G.passes(h)
  local t=G.target
  if not t or t.dead or (h.pace or 0)<2 then return false end
  local d=X.items[G.weapon().id]
  if d.ranged or kit.gap(t,h)>d.reach-.05 then return false end
  return (t.x-h.x)*(h.vx or 0)+(t.y-h.y)*(h.vy or 0)<=0
end
-- The first blow after a run. game.lua has added its damage.
function G.rushHit(m,row,dx,dy)
  local h=G.hero
  h.run=0
  if G.time>(h.rushT or 0) then h.rushT=G.time+.2 G.word(m,'Charge','ffda48') G.sound('thump',m) G.shake=min(1,G.shake+.12) end
  if row.push and not m.dead and not m.yield then G.shove(m,dx,dy,row.push) end
end

-- What a rider pays ----------------------------------------------------------------------------------------------------
-- A blow at the rider also hurts his steed. G.guardSteed and G.firmSeat are the rules of the armour of the chosen steed. A pack adds them.
function G.steedHurt(amount,source)
  local h=G.hero
  local p=h.mountPet
  if not p then return end
  amount=amount*.5
  p.hp=(p.hp or full(p))-(G.guardSteed and p.mob==h.steed and G.guardSteed(amount) or amount)
  h.steedT=G.time
  if p.hp>0 then return end
  p.hp=1
  -- No ground is sure below a steed in the air. It sinks to the closest free ground with its rider, or it falls at the first blow after it lands.
  if h.wings then G.sink(h,'steed') return end
  if (h.air or 0)>0 then return end
  p.rest=G.clock+REST
  G.neigh(p,'fall',.8)
  G.throwRider(h.x-source.x,h.y-source.y,true)
  G.say(G.steedName(p)..' falls. It rests for one day.','ff6a7a')
end
-- A hard blow throws the hero from the saddle. dx and dy give the direction of the fall.
-- The steed runs 8 tiles away, and the hero can call it again after 10 seconds. Return false when the hero does not fall.
-- A rider in the air keeps his seat, because no ground is sure below him. always is true for a steed that falls.
function G.throwRider(dx,dy,always)
  local h=G.hero
  if not h.mount or (h.air or 0)>0 then return false end
  local p,x,y=h.mountPet,h.x,h.y
  if not always and G.firmSeat and (not p or p.mob==h.steed) and G.firmSeat() then return false end
  local l=sqrt(dx*dx+dy*dy)
  if l<.01 then dx,dy,l=-h.fx,-h.fy,1 end
  dx,dy=dx/l,dy/l
  h.mount,h.mountPet,h.seat,h.dash,h.run,h.vx,h.vy,h.pace=nil,nil,nil,nil,nil,nil,nil,nil
  h.openX,h.openY=nil,nil
  h.rollX,h.rollT,h.gather,h.swingT,h.casting,h.want,h.fishing=nil,nil,nil,nil,nil,nil,nil
  h.fling,h.cool={x=dx,y=dy,t=0},max(h.cool,.55)
  -- He falls backward, so he looks at the place from which the blow came.
  h.fx,h.fy=-dx,-dy
  if G.knows('thrown') then G.act(h,'thrown',.9,nil,{move=true}) else G.act(h,'flinch',.45) end
  G.burst(x,y,h.z+6,12,200,180,150,2,{up=30}) G.shake=min(1,G.shake+.35) G.sound('mount')
  if not always then G.say('You fall from the saddle!','ff6a7a') end
  if G.cry then G.cry('hurt') end
  if p then
    p.fled=G.time+FLED
    local m=G.callPet(p,x,y)
    -- Of 16 directions, take the one with the longest free way that leads away from the fall.
    local best,bx,by=-1e9,x,y
    for k=0,15 do
      local a=k*pi/8
      local cx,cy=cos(a),sin(a)
      local far=0
      for s=1,8 do if World.way(x,y,x+cx*s,y+cy*s,m.r,m.boat) then far=s else break end end
      local score=far-2*(cx*dx+cy*dy)
      if score>best then best,bx,by=score,x+cx*far,y+cy*far end
    end
    m.bolted,m.runX,m.runY=always and 1.5 or FLED,bx,by
    face(m,bx,by)
    if always then m.leaves=G.time+3 end
  end
  G.tell('dismount',h,p,'thrown')
  return true
end

-- A steed on the ground ----------------------------------------------------------------------------------------------------
-- It waits near the hero, follows him, and keeps away from a fight and from a boss. G.updateMob calls this.
function G.steedStep(m,dt)
  local h=G.hero
  local d=dist(m,h)
  if m.leaves then
    -- It limps out of the picture and rests.
    walk(m,m.x-h.x,m.y-h.y,m.def.speed,dt)
    if G.time>m.leaves and (hidden(m.x,m.y,10) or G.time>m.leaves+5) then kick(m.x,m.y,m.z,6) leave(m) end
    return
  end
  if m.comes then return come(m,dt) end
  if d>18 or d>8 and afloat(h) or not World.together(m.x,m.y,h.x,h.y) then
    -- It goes home when the player does not see it.
    if d>24 or hidden(m.x,m.y,30) or not World.together(m.x,m.y,h.x,h.y) then leave(m) return end
  end
  m.think=m.think-dt
  if m.think<=0 then
    m.think=.3
    m.goes,m.gx=nil,nil
    -- The hero can buy a cloth or change the armour of his steed.
    m.look=G.steedLook(m.pet)
    local near,q=3.6,nil
    for _,e in ipairs(G.mobs) do
      if e~=m and not e.dead and kit.hostile(e,h) and e.target then local s=dist(e,m)-(e.wide or 0) if s<near then near,q=s,e end end
    end
    if q then
      -- A step away from a foe, and not away from the hero.
      local dx,dy=m.x-q.x,m.y-q.y
      m.goes,m.gx,m.gy='aside',m.x+dx,m.y+dy
    elseif not m.stay and not indoors(h.x,h.y) and not h.shade then
      if d>4.6 or m.follows and d>3 then
        m.follows=true
        if not (d<30 and G.dread()) then m.goes='follow' m.gx,m.gy=lead(m,h.x,h.y) end
      else m.follows=nil end
    end
  end
  if m.goes and m.gx then
    local dx,dy=m.gx-m.x,m.gy-m.y
    if dx*dx+dy*dy>.05 and d>2.2 or m.goes=='aside' then walk(m,dx,dy,m.goes=='aside' and 4 or d>7 and 8.5 or d>5 and 6.2 or 4.4,dt) end
  end
end

-- Rest ------------------------------------------------------------------------------------------------------------------------
G.on('update',function(dt)
  local h=G.hero
  for mob,p in pairs(h.steeds) do
    if p.rest and G.clock>=p.rest then
      p.rest,p.hp,p.fled=nil,nil,nil
      G.say(G.steedName(p)..' has rested. It comes when you call.','9cde66')
      G.tell('steed',h,p)
    elseif p.hp and not p.rest and G.quiet>5 then
      -- A creature on the map heals on its own.
      local m=p~=h.mountPet and find(p)
      if not m then
        p.hp=p.hp+full(p)*.02*dt
        if p.hp>=full(p) then p.hp=nil end
      end
    end
  end
end)
end
