-- The Balewing and Grimbrand, the two great daemons of fire. The rows of their blows are in more/gloam.lua.
-- Both: a body of fire. Its heat hurts what stands within heat tiles, a field of its row. The heat gathers in the sword during a deed, so
-- nothing burns then. After the deed, the ring of flames needs a second to grow again.
--   m.hot      The heat around the body, from 0 to 1. It hurts from .9.   m.coolT   The seconds that frost keeps it cold.
-- The Balewing has four parts of a fight: on the ground, in the air, with fire that stays on the ground, and the last fire.
--   m.flight   {s='up' 'round' 'dive' 'down' 'fall'}: a flight. m.air is its height in pixels.
--   m.last     The last fire: it kneels in the dark, and then three waves of fire go out from it.
-- Grimbrand drinks the fire of the braziers in his hall. Each fire that he holds protects him. The hero lights a brazier and takes it back.
--   m.hall     The groups of braziers. A group is one fire for him, and one flame lights all of it.   m.orbs   The number of fires that he holds.
local D,X,World,Marks=require 'defs',require 'data',require 'world',require 'marks'
local B={}
local floor,ceil,min,max,abs,sqrt,sin,cos,atan2,pi=math.floor,math.ceil,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.atan2,math.pi
local rnd=math.random
local W,LAND=D.W,D.LAND
local G,kit,Shades
B.HIGH=50                  -- The height of a flight, in pixels.
B.UP,B.DIVE,B.REST=1.3,1.9,1.7   -- The seconds of the start, of the fall behind the mark and of the pause after it.
B.ORB=.15                  -- The part of the damage that one fire keeps away from Grimbrand.
B.WEAK=1.4                 -- The factor for the damage when he has lost all his fires.
local steam,ash,flare={up=48,life=1,fall=-18,size=3},{up=30,life=.9,fall=-6,size=3},{up=70,life=.6,fall=40}
local dust={up=20,life=.6,size=2}
local ember={255,150,60,lamp={255,140,54,44}}
local function ease(a,b,v) v=max(0,min(1,(v-a)/(b-a))) return v*v*(3-2*v) end
local function mean(m) return (m.def.lo+m.def.hi)/2 end
local function act(m,name,time,at,o) G.act(m,require('more.gloam').act(m.def.id,name),time,at,o) end
local function ready(m) return not m.wind and not ((m.pose or 0)>0 and not m.poseMove) and m.cool<=0 end
local great={balewing=true,grimbrand=true}

-- Fire that stays on the ground ------------------------------------------------------
-- It is a mark that burns on. It hurts each hostile body in it twice in a second, and it goes out after some seconds or with its master.
function B.scorch(m,x,y,r,seconds,share)
  if not World.free(x,y) then return end
  local q=G.mark('circle',x,y,{r=r,time=.6,dmg=mean(m)*(share or .16),source=m,kind='fire',shape=false,hit={push=0}})
  q.held,q.scorch,q.tick=true,min(3.9,seconds),0
  return q
end
-- The burning arc of a wide cut, and the burning line of a cut from above.
function B.fury(m)
  local a=atan2(m.fy,m.fx)
  for i=-2,2 do B.scorch(m,m.x+cos(a+i*.34)*2.55,m.y+sin(a+i*.34)*2.55,.85,2.6+rnd()*.5) end
end
function B.rift(m)
  for i=1,5 do local l=.6+i*1.15 if not World.sight(m.x,m.y,m.x+m.fx*l,m.y+m.fy*l) then break end B.scorch(m,m.x+m.fx*l,m.y+m.fy*l,.75,2.8+i*.15) end
end
function B.brand(m) if (m.phase or 1)>=3 then B.rift(m) end end
-- The wind of two wings: dust and streaks of air fly over the whole cone.
local wind={up=14,life=.6,fall=8,size=3}
function B.wind(m,_,row)
  local a=atan2(m.fy,m.fx)
  m.windT,m.windA,m.windR,m.windH=.45,a,row.r,row.half
  for _=1,30 do
    local b,l,k=a+(rnd()*2-1)*row.half*.9,.5+rnd()*row.r*.5,4+rnd()*row.r*1.1
    local dx,dy=cos(b),sin(b)
    wind.dx,wind.dy=dx*k,dy*k
    G.burst(m.x+dx*l,m.y+dy*l,m.z+2+rnd()*16,1,216,204,184,.4,wind)
  end
end
-- A chain that found the hero pulls him to the feet of the daemon. The next blow follows at once.
function B.pulled(m) m.poundT=G.time+1.6 end
local pound={id='pound',act='heavy',form='circle',r=2.6,kind='fire',time=1.2,rest=1.05,wait=4,far=4,dmg=2,push=1.4,throw=true}
B.pound=pound
-- A wheel of fire: four lines at right angles, and a moment later four lines between them.
function B.spokes(m,t,d,row)
  local time=m.deed.time
  for k=1,7 do
    local late=k%2==1
    local q=G.mark('line',m.x,m.y,{r=row.r,half=row.half,kind=row.kind,time=time+(late and .8 or 0),dmg=m.deed.dmg,source=m,follow=true,dx=m.fx,dy=m.fy,hit={push=row.push,throw=true}})
    q.turn,q.heavy=k*pi/4,true
    m.deed.marks[#m.deed.marks+1]=q
  end
end

-- Heat ----------------------------------------------------------------------------------
local function burnGround(dt)
  local h=G.hero
  for i=1,#G.zones do
    local q=G.zones[i]
    if q.scorch and q.t<=0 and not q.out then
      -- The ground keeps the look of a fresh trace, without a rim, because it burns now.
      q.age=max(Marks.FLASH,min(Marks.FLASH+.05,(q.age or 0)+dt))
      q.tick=q.tick-dt
      if q.tick<=0 then
        q.tick=.5
        if (h.roll or 0)<=0 and not Shades.wears(h,'heatproof') and kit.hostile(q.source,h) and Marks.inside(q,h.x,h.y) then G.hurt(h,q.dmg,q.source,{magic=true,fire=1}) end
        for _,e in ipairs(G.mobs) do if e~=q.source and not e.dead and not e.def.fire and kit.hostile(q.source,e) and Marks.inside(q,e.x,e.y) then G.hurt(e,q.dmg,q.source,{magic=true,fire=1,soft=true}) end end
      end
      if rnd()<dt*5 then local x,y=Marks.point(q,rnd(12),12) G.burst(x,y,World.z(x,y)+4,1,255,150+rnd(70),50,.3,ash) end
      if q.t<=-q.scorch then q.out=true end
    end
  end
end
local function heat(m,dt)
  local h=G.hero
  if m.coolT then
    m.coolT=m.coolT-dt
    if m.steam and rnd()<dt*12 then G.burst(m.x+rnd()*.6-.3,m.y+rnd()*.6-.3,m.z+(m.air or 0)+10+rnd()*30,1,226,234,244,.5,steam) end
    if m.coolT<=0 then m.coolT,m.steam=nil,nil end
  end
  -- The first look at a target lights the fire around the body. A creature that rests in its hall is warm, but it does not burn anybody.
  local want=m.target and not m.coolT and not m.deed and not m.flight and not m.last and not m.drink and (m.weakT or 0)<=0 and 1 or 0
  m.hot=want>(m.hot or 0) and min(1,(m.hot or 0)+dt*.8) or max(0,(m.hot or 0)-dt*5)
  m.hotT=(m.hotT or 0)-dt
  if m.hot<.9 or m.hotT>0 then return end
  m.hotT=.5
  if kit.hostile(m,h) and (h.roll or 0)<=0 and G.dist(m,h)<=m.def.heat and not Shades.wears(h,'heatproof') then
    G.hurt(h,4*(1-(h.fireproof or 0)/100),m,{pure=true,magic=true})
    G.sound('flame_sizzle',h)
    if G.time>=(m.hotWord or 0) then m.hotWord=G.time+3 G.word(h,'Too hot','ffa040') end
    Shades.teach('hot','The heat burns you. Strike from the edge of the flames.','ffb060')
  end
  for _,e in ipairs(G.mobs) do if e~=m and not e.dead and not e.def.fire and kit.hostile(m,e) and G.dist(m,e)<=m.def.heat+(e.wide or 0) then G.hurt(e,4,m,{pure=true,magic=true,soft=true}) end end
end

-- The flight of the Balewing --------------------------------------------------------------
-- The wings push each body away. dust shows the wind.
local function gust(m,r,far)
  G.sound('deep_gale',m)
  for k=0,17 do local a=k*pi/9 G.burst(m.x+cos(a)*.8,m.y+sin(a)*.8,m.z+3,1,206,190,166,3.4,dust) end
  local function blow(e)
    local dx,dy=e.x-m.x,e.y-m.y
    if dx*dx+dy*dy<=r*r then if e==G.hero and e.mount and G.throwRider(dx,dy) then return end G.shove(e,dx,dy,far) end
  end
  if kit.hostile(m,G.hero) and (G.hero.roll or 0)<=0 then blow(G.hero) end
  for _,e in ipairs(G.mobs) do if e~=m and not e.dead and kit.hostile(m,e) then blow(e) end end
end
function B.takeOff(m)
  m.flight={s='up',t=0,drops=0,side=rnd()<.5 and 1 or -1}
  m.wind,m.back,m.root=nil,nil,0
  act(m,'takeoff',B.UP,nil,{move=true})
  G.voice(m,'call',1,true)
  Shades.teach('fly','It flies. Frost or many arrows bring it down.','ffb060')
end
local function high(m,k) m.air=k>.01 and B.HIGH*k or nil end
-- Fly to the place at the angle a and the distance far from x,y. Return true when a wall stops it.
local function glide(m,x,y,a,far,speed,dt)
  local dx,dy=x+cos(a)*far-m.x,y+sin(a)*far-m.y
  local l=sqrt(dx*dx+dy*dy)
  if l<=.05 then return false end
  local step=min(l,speed*dt)
  local ox,oy=m.x,m.y
  World.move(m,dx/l*step,dy/l*step,m.r)
  m.z=World.z(m.x,m.y)
  return (m.x-ox)^2+(m.y-oy)^2<step*step*.1
end
-- This angle points up on the screen.
local BACK=-pi*.75
-- It falls out of the air: the hero has a long moment.
local function tumble(m)
  m.flight={s='fall',t=0,from=(m.air or 0)/B.HIGH}
  act(m,'flinch',.5,nil,{move=true})
  G.voice(m,'hurt',1,true)
  G.word(m,'It falls','9fdcff')
end
B.tumble=tumble
local function crash(m)
  m.flight,m.air=nil,nil
  local x,y=G.place(m.x,m.y,m.r)
  m.x,m.y=x,y m.z=World.z(x,y)
  m.flyT=G.time+20
  m.coolT,m.steam=max(m.coolT or 0,2.8),true
  act(m,'kneel',2.6)
  m.stun=2.6
  G.sound('boom',m) G.shake=min(1,G.shake+.6*max(0,1-G.dist(m,G.hero)/12))
  G.burst(m.x,m.y,m.z+4,30,206,186,156,3.6,dust) G.burst(m.x,m.y,m.z+16,14,255,150,60,2.6,flare)
end
local function touch(m,q)
  -- The mark strikes in the same moment.
  m.flight,m.air=nil,nil
  m.flyT=G.time+22+rnd()*5
  m.calmT=B.REST
  if (m.phase or 1)>=3 then for k=0,4 do local a=k*2*pi/5+rnd()*.4 B.scorch(m,m.x+cos(a)*2,m.y+sin(a)*2,.8,2.8) end end
end
-- Return true when a large body can stand at this place and also leave it. A gap between two pillars is a trap.
local function room(m,x,y)
  if not World.clear(x,y,m.r) or not World.together(x,y,m.x,m.y) then return false end
  local n=0
  for k=0,7 do if World.way(x,y,x+cos(k*pi/4)*1.6,y+sin(k*pi/4)*1.6,m.r) then n=n+1 end end
  return n>=3
end
-- Return the place where the dive ends: beside the middle of the mark, on the side of the daemon, or the closest place with room.
function B.landing(m,q)
  local a,b=m.x-q.x,m.y-q.y
  local l=max(.01,sqrt(a*a+b*b))
  local s=min(l,.9)
  local x,y=G.place(q.x+a/l*s,q.y+b/l*s,m.r)
  if room(m,x,y) then return x,y end
  local turn=atan2(b,a)
  for far=.9,2.5,.8 do for k=0,15 do
    local w=turn+(k%2*2-1)*floor((k+1)/2)*pi/8
    x,y=q.x+cos(w)*far,q.y+sin(w)*far
    if room(m,x,y) then return x,y end
  end end
  return m.x,m.y
end
local function fly(m,dt)
  local f=m.flight
  local t=m.target
  local h=G.hero
  f.t=f.t+dt
  m.stun,m.root,m.slow=0,0,0
  if f.s=='up' then
    local u=f.t/B.UP
    if u>=.4 and not f.gust then f.gust=true gust(m,2.7,1.5) end
    high(m,ease(.38,1,u))
    if u>=1 then
      f.s,f.t,f.dropT='round',0,.35
      -- Start at the side where it is now.
      f.a=t and (m.x-m.y>t.x-t.y and .9 or -.9) or 0
    end
    return true
  end
  if f.s=='fall' then
    local u=f.t/.5
    high(m,f.from*(1-u*u))
    if u>=1 then crash(m) end
    return true
  end
  if not t or t.dead or t==h and h.shade or G.dist(m,t)>15 then
    -- Nobody is there. It lands where it is.
    if f.s~='down' then if f.q then G.unmark(f.q) end f.s,f.t='down',0 act(m,'land',1.4) end
  end
  if f.s=='down' then
    local u=f.t/.6
    high(m,1-ease(0,1,u))
    if u>=1 then m.flight,m.air,m.flyT=nil,nil,G.time+10 end
    return true
  end
  if f.s=='round' then
    high(m,1)
    -- It swings from one side of its target to the other, over the far side of the screen, so it never hides the hero. Fire falls from its mouth.
    f.a=f.a+f.side*dt*1.15
    local k=sin(f.a)
    if glide(m,t.x,t.y,BACK+pi*.38*k,2.9+1.3*abs(k),6,dt) then f.stuck=(f.stuck or 0)+dt if f.stuck>.4 then f.side,f.stuck=-f.side,0 end end
    f.dropT=f.dropT-dt
    if f.dropT<=0 and f.drops<((m.phase or 1)>=3 and 4 or 3) then
      f.drops,f.dropT=f.drops+1,.82
      -- The fire falls where the hero goes, not where he stands.
      local ax,ay=0,0
      if t==h and h.moving and f.drops>1 then ax,ay=h.fx*1.1,h.fy*1.1 end
      local px,py=t.x+ax,t.y+ay
      if not World.free(px,py) then px,py=t.x,t.y end
      local q=G.mark('circle',px,py,{r=1.5,time=1.15,dmg=mean(m)*1.2,source=m,kind='fire',hit={push=.4}})
      q.cast='bolt_fire'
      act(m,'breath',.8,.45,{move=true})
      kit.face(m,t.x,t.y)
      f.lookT=.5
    end
    f.lookT=(f.lookT or 0)-dt
    if f.lookT<=0 then
      local dx,dy=m.x-(f.px or m.x),m.y-(f.py or m.y)
      local l=sqrt(dx*dx+dy*dy)
      if l<1e-4 then dx,dy=m.fx,m.fy else dx,dy=dx/l,dy/l end
      local k=min(1,dt*6)
      local fx,fy=m.fx+(dx-m.fx)*k,m.fy+(dy-m.fy)*k
      local l=max(.01,sqrt(fx*fx+fy*fy))
      m.fx,m.fy=fx/l,fy/l
    end
    f.px,f.py=m.x,m.y
    if f.drops>=((m.phase or 1)>=3 and 4 or 3) and f.dropT<=0 then
      -- The great blow: a mark follows the hero, and the daemon falls into it with its sword.
      f.s,f.t='dive',0
      f.x,f.y=m.x,m.y
      f.q=G.mark('circle',t.x,t.y,{r=2.7,time=B.DIVE,dmg=mean(m)*2.3,source=m,kind='fire',track=t,hit={push=1.7,throw=true}})
      f.q.heavy=true
      act(m,'dive',f.q.time+B.REST,f.q.time,{move=true})
      G.voice(m,'blow',1,true) G.sound('growl',m)
    end
    return true
  end
  -- The dive. It climbs a little, and then it falls in a third of a second.
  local q=f.q
  local u=1-max(0,q.t)/q.time
  -- First it goes to the far side of the mark, in the middle of the picture, so the hero sees the whole fall.
  if u<.5 then f.tx,f.ty=nil,nil glide(m,q.x,q.y,BACK,2.6,7,dt) elseif not f.tx then
    f.tx,f.ty=B.landing(m,q)
    f.x,f.y,f.u=m.x,m.y,u
  end
  kit.face(m,q.x,q.y)
  if f.tx then
    local k=(u-f.u)/(1-f.u)
    local v=ease(.1,1,k)
    m.x,m.y=f.x+(f.tx-f.x)*v,f.y+(f.ty-f.y)*v
    m.z=World.z(m.x,m.y)
    m.air=(B.HIGH+10*sin(pi*min(1,k*1.4)))*(1-ease(.62,1,k)^1.6)
  else high(m,1+.12*u) end
  if q.t<=dt or q.out then
    m.x,m.y=f.tx or m.x,f.ty or m.y
    m.poseMove=nil
    touch(m,q)
  end
  return true
end

-- The last fire -----------------------------------------------------------------------------
B.KNEEL,B.WAVES=1.5,{{form='circle',r=2.7,time=1.6},{form='ring',r=5.2,r0=2.7,time=2.4},{form='ring',r=7.7,r0=5.2,time=3.2}}
function B.lastFire(m)
  m.last={t=0}
  m.wind,m.back=nil,nil
  m.shine={255,90,36,46}
  act(m,'kneel',B.KNEEL+.1)
  G.sound('deep_drink',m)
  G.burst(m.x,m.y,m.z+20,20,120,110,120,1.6,ash)
  Shades.teach('last','Its fire goes out. This is not the end. Step in behind each wave.','ffb060')
end
local function lastStep(m,dt)
  local l=m.last
  l.t=l.t+dt
  m.stun,m.root=0,0
  if not l.waves then
    if l.t<B.KNEEL then
      if rnd()<dt*18 then local a,s=rnd()*2*pi,1+rnd()*1.6 G.spark(m.x+cos(a)*s,m.y+sin(a)*s,m.z+4,m,.5,ember) end
      return true
    end
    l.waves,l.i={},0
    for i,w in ipairs(B.WAVES) do
      local q=G.mark(w.form,m.x,m.y,{r=w.r,r0=w.r0,time=w.time,dmg=mean(m)*1.9,source=m,kind='fire',hit={push=.8,throw=true}})
      q.heavy=true
      l.waves[i]=q
    end
    act(m,'roar',B.WAVES[3].time+.5,l.waves[1].time)
    G.voice(m,'call',1,true)
    return true
  end
  local first=l.waves[1]
  if first.t<=0 and not l.lit then
    -- The fire is back, and it is white.
    l.lit=true
    m.shine={255,206,150,130,fire=true}
    G.flash=max(G.flash,.1) G.shake=1
    G.burst(m.x,m.y,m.z+30,40,255,230,160,4.5,flare)
  end
  -- A mark that did strike leaves the list and its clock stops, so the clock of the fire counts here.
  if l.t>B.KNEEL+B.WAVES[3].time+.4 then m.last=nil m.white=true m.cool=.3 m.ability=.4 end
  return true
end

-- One Balewing --------------------------------------------------------------------------------
-- The next blow of a chain of blows, when the target is near enough for it.
local function follow(m)
  local t=m.target
  if m.poundT then
    if G.time>m.poundT then m.poundT=nil
    elseif t and not t.dead and G.dist(m,t)<2.5 then m.poundT=nil G.startDeed(m,pound,t,G.dist(m,t)) return true end
  end
end
local function open(m)
  -- A flight needs room for the wings: 4 of 8 ways around it are free.
  local n=0
  for k=0,7 do if World.way(m.x,m.y,m.x+cos(k*pi/4)*2.6,m.y+sin(k*pi/4)*2.6,.5) then n=n+1 end end
  return n>=4
end
local function balewing(m,dt)
  if m.flight then return fly(m,dt) end
  if m.last then return lastStep(m,dt) end
  local t=m.target
  if m.pet or not t or t.dead then return end
  if m.wind or (m.pose or 0)>0 and not m.poseMove then return end
  if follow(m) then return true end
  if m.wantLast then m.wantLast=nil B.lastFire(m) return true end
  -- The deed that opens a part of the fight comes before the flight.
  if (m.phase or 1)>=2 and not m.turns and G.time>=(m.flyT or 0) and G.dist(m,t)<9 and ready(m) then
    if (t~=G.hero or World.build[World.at(t.x,t.y)]==0) and open(m) then B.takeOff(m) return true end
    m.flyT=G.time+4
  end
end

-- Grimbrand and his hall --------------------------------------------------------------------------
local SAY={sight={'The stair is mine.'},drink={'Burn for me.','To me, my fires.','Come home, little lights.'},stolen={'My fire!','Give it back!','Thief of flames!'},last={'Then we burn together.'}}
local function speak(m,list) kit.speak(m,list[rnd(#list)]) end
-- Find the braziers around his place, at most 5 groups. A fight that ended early can leave them cold.
local function findHall(m)
  local hall={}
  local x0,y0,x1,y1=World.bounds(m.x,m.y)
  for y=max(y0,floor(m.hy)-10),min(y1,floor(m.hy)+10) do for x=max(x0,floor(m.hx)-10),min(x1,floor(m.hx)+10) do
    local name=World.name(y*W+x)
    if name=='brazier' or name=='brazier_out' then
      local group
      for _,q in ipairs(hall) do if (q.x-x)^2+(q.y-y)^2<=12 then group=q break end end
      if not group then group={x=x,y=y,far=(x+.5-m.hx)^2+(y+.5-m.hy)^2} hall[#hall+1]=group end
      group[#group+1]={x=x,y=y}
      if name=='brazier_out' and m.spawner then World.set(x,y,'brazier') end
    end
  end end
  table.sort(hall,function(a,b) return a.far<b.far end)
  for i=#hall,6,-1 do hall[i]=nil end
  m.hall,m.orbs=hall,0
end
local function burns(b) return World.name(b.y*W+b.x)=='brazier' end
local function lit(group) for _,b in ipairs(group) do if burns(b) then return true end end end
function B.drinkFire(m)
  local n=0
  for _,q in ipairs(m.hall) do if lit(q) then n=n+1 end end
  if n==0 then return false end
  m.drink={t=0,next=0}
  m.wind,m.back=nil,nil
  act(m,'raise',3)
  speak(m,SAY.drink) G.sound('deep_drink',m)
  Shades.teach('drink','He drinks the fire of the braziers, and it protects him. Light them again.','ffb060')
  return true
end
local function drinkStep(m,dt)
  local d=m.drink
  d.t,d.next=d.t+dt,d.next-dt
  if d.t<1.9 and d.next<=0 then
    d.next=.13
    for _,q in ipairs(m.hall) do for _,b in ipairs(q) do if burns(b) and rnd()<.7 then G.spark(b.x+.5,b.y+.5,World.z(b.x+.5,b.y+.5)+20,m,.75+rnd()*.3,ember) end end end
  end
  if d.t>=2 and not d.done then
    d.done=true
    for _,q in ipairs(m.hall) do if lit(q) then
      for _,b in ipairs(q) do if burns(b) then
        World.swap(b.x,b.y,'brazier_out',900)
        G.burst(b.x+.5,b.y+.5,World.z(b.x+.5,b.y+.5)+18,9,120,112,130,.8,ash)
      end end
      if not q.held then q.held,m.orbs=true,m.orbs+1 end
    end end
    G.focusT=0
    G.sound('flame_snuff',m)
    G.shake=min(1,G.shake+.25)
  end
  if d.t>=2.9 then m.drink=nil m.cool,m.ability=.3,.5 return false end
  return true
end
-- A brazier of his hall burns again: the flame jumps to the others of its group, and one fire leaves him.
local function groupOf(m,x,y)
  for _,q in ipairs(m.hall) do for _,b in ipairs(q) do if b.x==x and b.y==y then return q end end end
end
local function steal(x,y)
  for _,m in ipairs(G.mobs) do
    if m.hall and not m.dead then
      local q=groupOf(m,x,y)
      if q then for i,b in ipairs(q) do if not burns(b) then
        G.spark(x+.5,y+.5,World.z(x+.5,y+.5)+18,{x=b.x+.5,y=b.y+.5,z=World.z(b.x+.5,b.y+.5),heart=18},.22+i*.1,ember,function() if not burns(b) then G.kindle(b.x,b.y) end end)
      end end end
      if q and q.held then
        q.held=nil
        m.orbs=m.orbs-1
        G.spark(m.x,m.y,m.z+40,{x=x+.5,y=y+.5,z=World.z(x+.5,y+.5),heart=20},.6,ember,function() G.burst(x+.5,y+.5,World.z(x+.5,y+.5)+20,14,255,190,90,1.8,flare) end)
        speak(m,SAY.stolen) G.voice(m,'hurt',1,true)
        if not m.deed and not m.drink then act(m,'flinch',.55) end
        if m.orbs==0 then
          m.weakT=3.6
          if m.deed then G.stopDeed(m) end
          if m.drink then m.drink=nil end
          m.wind=nil
          act(m,'kneel',3.6)
          m.drinkT=G.time+24
          G.word(m,'Weak','ffe08a') G.sound('flame_burn',m) G.shake=min(1,G.shake+.4)
          G.burst(m.x,m.y,m.z+30,26,255,236,180,3,flare)
        end
      end
      if q then return end
    end
  end
end
local function grimbrand(m,dt)
  if m.drink and drinkStep(m,dt) then return true end
  local t=m.target
  if m.pet or not t or t.dead then return end
  if not m.hall then findHall(m) end
  if m.calls then
    -- Out of the dark corners come his small servants, while he roars.
    local n=m.calls
    m.calls=nil
    for k=1,n do
      local a=k*2*pi/n+rnd()
      local x,y=G.place(m.x+cos(a)*4.5,m.y+sin(a)*4.5)
      if World.together(x,y,m.x,m.y) then
        local q=G.spawn('gloamling',x,y,{caller=m,target=t,alert=20,side=m.side})
        G.act(q,require('more.gloam').act('gloamling','rise'),.8) G.burst(x,y,q.z+6,16,130,90,210,1.6,ash)
      end
    end
  end
  if m.wind or (m.pose or 0)>0 and not m.poseMove then return end
  if follow(m) then return true end
  if not m.spoke then m.spoke=true speak(m,SAY.sight) m.drinkT=G.time+4 end
  if m.orbs==0 and not m.turns and G.time>=(m.drinkT or 0) and ready(m) then
    m.drinkT=G.time+30
    if B.drinkFire(m) then return true end
  end
end

-- The hooks --------------------------------------------------------------------------------------------
function B.game(g,k)
  G,kit=g,k
  Shades=require 'shades'
  local rows=X.creatures
  rows.balewing.update,rows.grimbrand.update=balewing,grimbrand
  local function harm(m,amount,source,o)
    if o.soft then return amount end
    if o.cold then
      amount=amount*1.35
      if (o.cold or 0)>=2 then
        if not m.steam then G.word(m,'Cooled','9fdcff') G.sound('flame_sizzle',m) end
        m.coolT,m.steam=3.6,true
        o.tone='9fdcff'
        G.burst(m.x,m.y,m.z+(m.air or 0)+26,12,226,236,246,1.8,steam)
        if m.flight and (m.air or 0)>30 and m.flight.s~='fall' then if m.flight.q then G.unmark(m.flight.q) end tumble(m) end
      end
    end
    -- Many arrows bring it down too.
    if m.flight and (m.air or 0)>30 and m.flight.s~='fall' and source then
      m.flight.hurt=(m.flight.hurt or 0)+amount
      if m.flight.hurt>=m.max*.1 then if m.flight.q then G.unmark(m.flight.q) end tumble(m) end
    end
    if (m.orbs or 0)>0 then amount=amount*(1-B.ORB*min(5,m.orbs)) o.tone='c08a66' G.sound('flame_dark',m) end
    if (m.weakT or 0)>0 then amount=amount*B.WEAK o.tone='ffe08a' G.sound('flame_lit',m) end
    return amount
  end
  rows.balewing.harm,rows.grimbrand.harm=harm,harm
  G.on('phase',function(m,n)
    local id=m.def.id
    if not great[id] or m.pet then return end
    -- A new part of the fight starts with a cry. A body in the air and a daemon that drinks fire end their movement first.
    if m.flight then
      local q=m.flight.s=='dive' and m.flight.q
      if q and q.t>0 then act(m,'dive',q.t+B.REST,q.t,{move=true}) end
    elseif m.drink then act(m,'raise',max(.3,3-m.drink.t))
    else
      if m.deed then G.stopDeed(m) end
      m.wind=nil
      act(m,'roar',1.15) G.sound('deep_gale',m) G.voice(m,'call',1,true)
      G.burst(m.x,m.y,m.z+30,22,255,170,70,3,flare)
    end
    if id=='balewing' then
      if n>=4 then m.wantLast=true end
      if n==2 then m.flyT=0 end
      if n==3 then
        -- Below half of its health it is faster.
        m.def=setmetatable({speed=m.def.speed*1.2,time=m.def.time*.8},{__index=m.def})
        G.say('The sword of the Balewing burns white. Its fire stays on the ground now.','ffb060')
      end
    else
      m.calls=n+1
      if m.orbs==0 then m.drinkT=0 end
      if n==3 then speak(m,SAY.last) m.def=setmetatable({speed=m.def.speed*1.15,time=m.def.time*.85},{__index=m.def}) end
    end
  end)
  G.on('kindle',steal)
  G.on('spawn',function(m) if m.def.id=='grimbrand' then findHall(m) end if great[m.def.id] then m.heart=44 m.hot=0 end end)
  G.on('update',burnGround)
  G.on('update',function(dt)
    local up,work=0,false
    local h=G.hero
    if h.pullT then h.pullT=h.pullT-dt if h.pullT<=0 then h.pullT,h.pullBy=nil,nil end work=true end
    for i=1,#G.mobs do
      local m=G.mobs[i]
      if m.pullT then m.pullT=m.pullT-dt if m.pullT<=0 then m.pullT,m.pullBy=nil,nil end work=true end
      if m.windT then m.windT=m.windT-dt if m.windT<=0 then m.windT=nil end work=true end
      if great[m.def.id] and not m.dead then
        work=true
        -- The view looks up to a great daemon that is behind the hero or in the air.
        if not m.pet and m.target==h and G.dist(m,h)<9 then up=max(up,min(40,((h.x+h.y-m.x-m.y)*8-h.z+m.z+(m.air or 0)*.8)*.6)) end
        if m.calmT then m.calmT=m.calmT-dt if m.calmT<=0 then m.calmT=nil end end
        if m.weakT then m.weakT=m.weakT-dt if m.weakT<=0 then m.weakT=nil end end
        -- Nothing holds or stuns a body in the air or in its last fire.
        if (m.flight and m.flight.s~='fall' or m.last or m.drink) then m.stun,m.root=0,0 end
        if not m.pet then heat(m,dt) end
        if m.calmT then m.hot=0 end
      end
    end
    G.up=up
    return work
  end,.1)
  G.on('kill',function(m)
    if not great[m.def.id] then return end
    m.flight,m.last,m.drink,m.shine=nil,nil,nil,nil
    G.burst(m.x,m.y,m.z+(m.lift or 0)+30,40,255,190,90,4.2,flare) G.burst(m.x,m.y,m.z+10,24,120,108,116,2,ash)
    G.flash=max(G.flash,.12) G.sound('burst',m)
    -- The fires go home, and the hall is bright again.
    for i,q in ipairs(m.hall or {}) do for _,b in ipairs(q) do if not burns(b) then
      local x,y=b.x,b.y
      G.spark(m.x,m.y,m.z+40,{x=x+.5,y=y+.5,z=World.z(x+.5,y+.5),heart=20},.8+i*.18,ember,function() if World.name(y*W+x)=='brazier_out' then World.set(x,y,'brazier') G.sound('flame_kindle',{x=x+.5,y=y+.5}) G.burst(x+.5,y+.5,World.z(x+.5,y+.5)+20,16,255,196,90,1.8,flare) end end)
    end end end
  end)
  -- Grimbrand comes to the hall of Ember Fang when the hero has its seal and has gone away for half a day.
  local AWAY=G.DAYTIME/2
  function G.gates.ember_fallen()
    local h=G.hero
    return h.seals[5] and h.flags.gloam_stair and h.play>=h.flags.gloam_stair or false
  end
  local askT=0
  G.on('update',function(dt)
    askT=askT-dt
    if askT>0 then return end
    askT=1
    local h=G.hero
    local f=h.flags
    if h.seals[5] and not f.gloam_stair then f.gloam_stair=floor(h.play+AWAY) end
    if f.gloam_stair and h.play>=f.gloam_stair and not f.gloam_told and h.y<LAND and not h.shade then
      f.gloam_told=true
      G.say('Smoke rises over the Ember Stair again. Somebody new keeps the hall.','ffb060') G.sound('horn')
    end
  end)
  -- An old realm with the seal finds him at once. An older realm does not know that Ember Fang fell, so the two could meet there.
  G.on('load',function(h)
    h.flags=h.flags or {}
    -- The news of the smoke waits until the hero has read the lines of the load.
    askT=8
    if not (h.seals and h.seals[5]) then return end
    h.lords=h.lords or {} h.lords.ember_fang=true
    if not h.flags.gloam_stair then h.flags.gloam_stair=0 end
  end)
end

-- The picture ----------------------------------------------------------------------------------------------
local white={255,248,226}
local warm,cold={255,150,60},{200,220,240}
-- The pictures of each row, by their number. The renderer gives them to the game after the start.
local flame,blaze,link,edge,gale
local function row(ids,name) local t={} for i=0,7 do t[i]=ids[name..i] end return t end
local function flames(draw,x,y,z,scale,alpha,seed,time,depth)
  local e=draw.temp()
  e.x,e.y,e.z,e.sprite,e.scale,e.alpha=x,y,z,flame[floor(time*11+seed)%8],scale,alpha
  if depth then e.depth2=depth end
  draw.push(e)
end
-- The chain around a body that it pulls: six links in a ring at the height of the arms.
local function bonds(e,draw,ids)
  if not e.pullT or not (e.pullBy and e.pullBy.def and great[e.pullBy.def.id]) then return end
  for i=0,5 do
    local a=i*pi/3+.3
    local b=draw.temp()
    b.x,b.y,b.z,b.lift=e.x+cos(a)*.36,e.y+sin(a)*.36,e.z,(e.lift or 0)+13+2*sin(i*2.1)
    local tx,ty=-sin(a),cos(a)
    b.sprite=(i%2==0 and link or edge)[floor(atan2(-(tx+ty)*8,(tx-ty)*16)/pi*8+.5)%8]
    b.scale,b.alpha=.8,floor(255*min(1,e.pullT*6))
    draw.push(b)
  end
end
function B.scene(scene,draw)
  local ids=require('render').sprites
  local time=G.time
  if not flame then flame,blaze,link,edge,gale=row(ids,'flame_'),row(ids,'blaze_'),row(ids,'bale_link_'),row(ids,'bale_edge_'),row(ids,'gale_') end
  for _,q in ipairs(G.zones) do
    -- The fire on the ground.
    if q.scorch and q.t<.3 and draw.visible(q) then
      local k=min(1,(.3-q.t)*2)*min(1,(q.scorch+q.t)*2.5)
      if k>0 then
        local n=q.r>.9 and 5 or 4
        for i=1,n do
          local x,y=Marks.point(q,i,n)
          if World.free(x,y) then
            local e=draw.temp()
            e.x,e.y,e.z,e.sprite,e.scale,e.alpha=x,y,World.z(x,y),blaze[floor(time*11+i*3+q.x*7)%8],(.74+.17*(i%3))*k,floor(235*min(1,k*1.6))
            draw.push(e)
          end
        end
      end
    end
  end
  bonds(G.hero,draw,ids)
  for _,m in ipairs(G.mobs) do
    bonds(m,draw,ids)
    -- Streaks of wind leave the wings.
    if m.windT and draw.visible(m) then
      local u=1-m.windT/.45
      for i=0,13 do
        local a=m.windA+((i*.618)%1*2-1)*m.windH*.92
        local s=.6+(i*.37)%1*m.windR*.35+u*m.windR*.8
        if s<m.windR*1.1 then
          local dx,dy=cos(a),sin(a)
          local x,y=m.x+dx*s,m.y+dy*s
          local e=draw.temp()
          e.x,e.y,e.z,e.lift,e.sprite,e.alpha=x,y,World.z(x,y),6+(i*7)%22,gale[floor(atan2(-(dx+dy)*8,(dx-dy)*16)/pi*8+.5)%8],floor(200*(1-u)*min(1,u*8))
          draw.push(e)
        end
      end
    end
    if great[m.def.id] and not m.dead and draw.visible(m) then
      -- Small flames stand in a ring where the heat ends. Frost puts them out.
      local hot=m.hot or 0
      if hot>.05 and not m.air then
        for i=0,11 do
          local a=i*pi/6+time*.25
          local x,y=m.x+cos(a)*m.def.heat,m.y+sin(a)*m.def.heat
          if World.free(x,y) then flames(draw,x,y,World.z(x,y),(.34+.14*(i%3))*hot*(.85+.15*sin(time*9+i*2)),floor(230*hot),i*3,time) end
        end
      end
      -- The fires that Grimbrand holds go around him. They get smaller when he is about to lose them.
      for i=1,m.orbs or 0 do
        local a=time*1.7+i*2*pi/max(1,m.orbs)
        local x,y=m.x+cos(a)*1.45,m.y+sin(a)*1.45
        local z=46+7*sin(time*2.3+i*2)
        for j=0,1 do
          local e=draw.temp()
          e.x,e.y,e.z,e.lift,e.sprite,e.tint,e.scale,e.alpha=x,y,m.z,z,ids.halo,j==0 and warm or white,j==0 and .6 or .2,j==0 and 170 or 250
          e.depth2=x+y+j*.01
          draw.push(e)
        end
        flames(draw,x,y,m.z,.8,245,i*5,time,x+y+.02)
        draw.lamp(x,y,m.z+z-10,ember.lamp)
      end
      -- The chain flies along its mark, and it comes back with the hero.
      local d=m.deed
      if d and d.row.id=='chain' and d.marks[1] then
        local q=d.marks[1]
        local out=0
        if not d.done then out=d.t<.16 and 1-d.t/.16 or 0 else out=1-max(0,-d.t-.08)/.42 end
        if out>0 and out<=1 then
          -- A figure that has a chain of its own shows only the light of its end.
          local own=m.look and m.look.m.chain
          local l,first=q.r*out,.8
          local px,py=(q.dx-q.dy)*16,(q.dx+q.dy)*8
          local step=8.6/sqrt(px*px+py*py)
          local way=floor(atan2(-py,px)/pi*8+.5)%8
          local n=own and -1 or floor((l-first)/step)
          for i=0,n do
            local s=first+i*step
            local u=(s-first)/max(.1,q.r-first)
            local x,y=m.x+q.dx*s,m.y+q.dy*s
            local e=draw.temp()
            e.x,e.y,e.z,e.sprite=x,y,World.z(x,y),i==n and ids.bale_hook or (i%2==0 and link or edge)[way]
            e.lift=17-9*u+sin(s*2.2+time*26)*1.6*(1-out*.6)
            draw.push(e)
          end
          draw.lamp(m.x+q.dx*l,m.y+q.dy*l,World.z(m.x+q.dx*l,m.y+q.dy*l)+10,ember.lamp)
        end
      end
      -- The steam of the frost.
      if m.steam then
        for i=0,3 do
          local u=(time*.6+i*.25)%1
          local e=draw.temp()
          e.x,e.y,e.z,e.lift,e.sprite,e.tint,e.scale,e.alpha=m.x+sin(i*2.4+time)*.4,m.y+cos(i*1.9)*.4,m.z,(m.air or 0)+14+u*46,ids.halo,cold,.7+u*.8,floor(90*(1-u)*min(1,u*5))
          e.depth2=m.x+m.y+.3
          draw.push(e)
        end
      end
    end
  end
end
return B
