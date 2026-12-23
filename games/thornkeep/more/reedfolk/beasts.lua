-- The animals of the Lantern Mire.
--   crocodile     It waits below the water. Rings and two eyes show it, and a mark shows its jump. After the jump its soft side is open.
--   giant_frog    It pulls with its tongue. Whoever comes close lands in its mouth.
--   marsh_heron   It fishes only where the water is safe. When herons fly up, something big moves below.
--   ridge_lizard  It stamps on the ground. A rider crosses mud and swamp on it as fast as a road.
local C=require 'more.reedfolk.core'
local goods=require 'more.reedfolk.goods'
local B={}
local floor,min,max,sqrt,sin,cos,pi=math.floor,math.min,math.max,math.sqrt,math.sin,math.cos,math.pi
local rnd=math.random
local G,World,X,D,walk,face
local SEES,JUMPS,LEASH=7.5,4.2,9
local spray,drops={up=70,life=.8,fall=150},{up=6,life=.7,fall=90,size=1}
local function wet(x,y) return World.block[World.at(x,y)]>=2 end
B.wet=function(x,y) return wet(x,y) end
local function splash(m,n) G.burst(m.x,m.y,World.z(m.x,m.y)+4,n or 26,170,214,200,2.6,spray) G.sound('splash',m) end

-- The crocodile -----------------------------------------------------------------------------------
-- The closest water around x,y with a wet tile beside it, so the body has room.
local function pool(x,y,r)
  local best,bx,by=1e9
  for v=-r,r do for u=-r,r do
    local a,b=floor(x)+u+.5,floor(y)+v+.5
    local d=(a-x)^2+(b-y)^2
    if d<best and wet(a,b) and World.clear(a,b,.34,true) then best,bx,by=d,a,b end
  end end
  return bx,by
end
B.pool=function(x,y,r) return pool(x,y,r) end
local function sink(m)
  m.croc,m.crocT,m.boat,m.hold,m.target,m.wind='lurk',2.5+rnd()*2,true,'lurk',nil,nil
  m.meek=3 m.openT=0
end
local function prey(m)
  local h=G.hero
  local best,to=SEES*SEES,nil
  if not h.shade and not h.wings and not h.meek and not (h.sneak and C.far(m,h)>9) and C.far(m,h)<best then best,to=C.far(m,h),h end
  for i=1,#G.mobs do
    local q=G.mobs[i]
    if q~=m and not q.dead and not q.npc and not q.under and (q.side=='ally' or q.side=='prey' or q.pet) and not q.meek and not q.boat and not q.air then
      local d=C.far(m,q)
      -- It watches the hero longer than the others, because a hero has to learn its signs.
      if d<best*(to==h and .4 or 1) then best,to=d,q end
    end
  end
  return to,sqrt(best)
end
local function surface(m) m.meek,m.croc,m.crocT=nil,'land',9+rnd()*3 end
function B.croc(m,dt)
  if not m.croc then
    if wet(m.x,m.y) then sink(m) else m.croc,m.crocT='land',6 m.boat=nil end
    m.poolx,m.pooly=m.hx,m.hy
  end
  m.crocT=m.crocT-dt
  if m.croc=='lurk' then
    m.hold='lurk'
    if m.hp<m.max then m.hp=min(m.max,m.hp+m.max*.03*dt) end
    local h=G.hero
    -- The mask of the heron and the drum show where it is, so an arrow can reach it.
    m.reedshown=(m.reedshownT or 0)>G.time or goods.wears 'heron' and C.far(m,h)<196
    if m.reedshown then m.meek=nil else m.meek=1 end
    if m.angry and not m.reedshown then m.angry=nil end
    local t,d=prey(m)
    if not t then
      -- Without prey it goes back to the middle of its pool.
      if (m.x-m.poolx)^2+(m.y-m.pooly)^2>1.2 then walk(m,m.poolx-m.x,m.pooly-m.y,1,dt) end
      m.stalks=nil
      return true
    end
    if not m.stalks then m.stalks=true B.warn(m) end
    face(m,t.x,t.y)
    if d<JUMPS and m.crocT<=0 and World.sight(m.x,m.y,t.x,t.y) and not (t==h and h.boat) then
      m.meek=nil
      G.startDeed(m,m.def.jumps,t,d)
      return true
    end
    -- It glides closer below the water, but not far from its pool.
    if d>2.2 and (m.x-m.poolx)^2+(m.y-m.pooly)^2<LEASH*LEASH or (t.x-m.poolx)^2+(t.y-m.pooly)^2<(m.x-m.poolx)^2+(m.y-m.pooly)^2 then walk(m,t.x-m.x,t.y-m.y,1.9,dt) end
    return true
  end
  m.meek=nil
  if m.croc=='land' then
    m.hold=nil
    if m.boat and not wet(m.x,m.y) then m.boat=nil end
    local out=(m.x-m.poolx)^2+(m.y-m.pooly)^2>(LEASH+3)^2
    if (m.crocT<=0 or out) and not m.wind then m.croc,m.crocT='back',9 end
    return false
  end
  -- Back to the water. It fights on when somebody holds it.
  m.target=nil
  if wet(m.x,m.y) then sink(m) splash(m) return true end
  if not m.goalx or m.crocT<-9 then m.crocT=min(m.crocT,0)+9 m.goalx,m.goaly=pool(m.x,m.y,9) if not m.goalx then m.goalx,m.goaly=m.poolx,m.pooly end end
  local dx,dy=m.goalx-m.x,m.goaly-m.y
  local d=sqrt(dx*dx+dy*dy)
  if d<1.9 or m.crocT<0 and d<4 then
    -- The last step is a slide into the water.
    m.x,m.y=m.goalx,m.goaly m.z=World.z(m.x,m.y) m.goalx,m.goaly=nil,nil
    sink(m) splash(m)
    return true
  end
  if not walk(m,dx,dy,m.def.speed*1.25,dt) and m.crocT<0 then m.goalx=nil m.croc,m.crocT='land',3 end
  return true
end
-- Herons near a crocodile that moves fly up, and the hero sees them before he sees it.
function B.warn(m)
  for i=1,#G.mobs do local q=G.mobs[i] if q.mob=='marsh_heron' and not q.dead and not q.reedaway and C.far(q,m)<100 then B.flight(q,m.x,m.y) end end
end
local function open(m) m.openT=G.time+1.7 m.hold=nil end
-- The soft side: a hit in this time counts double.
local function crocharm(m,amount,source)
  if amount>0 and (m.openT or 0)>G.time and source then
    if (m.openW or 0)<G.time then m.openW=G.time+.8 G.word(m,'Soft side','ffda48') end
    return amount*2
  end
  return amount
end
local function rolled(m) G.burst(m.x,m.y,m.z+6,16,150,130,90,2.4,spray) end

-- The frog ----------------------------------------------------------------------------------------------
local function frogland(m) splash(m,14) end
local function gulp(m,t)
  if t==G.hero and (t.root or 0)>0 then C.once('saw_gulp','The frog holds you in its mouth. Roll to get out.',C.GOLD) end
end

-- The heron -------------------------------------------------------------------------------------------------
function B.flight(m,x,y)
  m.reedaway={t=0,x=x,y=y}
  m.hold=nil m.wx,m.target=nil,nil
  G.voice(m,'call',1,true) G.act(m,'screech',.5)
end
function B.heron(m,dt)
  local h=G.hero
  local f=m.reedaway
  if f then
    f.t=f.t+dt
    local dx,dy=m.x-f.x,m.y-f.y
    local l=max(.01,sqrt(dx*dx+dy*dy))
    m.fx,m.fy=dx/l,dy/l
    m.air=min(120,f.t*f.t*60)
    m.x,m.y=m.x+dx/l*5.4*dt,m.y+dy/l*5.4*dt
    m.moving=.12
    if f.t>1.5 then m.alpha=max(0,floor(255*(1-(f.t-1.5)/.8))) end
    if f.t>2.3 then G.drop(m) m.dead=true if m.spawner then m.spawner.ready=G.time+40 end end
    return true
  end
  local d=C.far(m,h)
  if m.angry or not h.shade and d<(h.sneak and 2.2 or h.mount and 25 or 12) then
    B.flight(m,h.x,h.y)
    if d<30 then C.once('saw_heron','A heron stands only where the water is safe. When it flies up, look at the water.',C.GOLD) end
    return true
  end
  if (m.pose or 0)<=0 then
    m.fishT=(m.fishT or rnd()*4)-dt
    if m.fishT<=0 then m.fishT=3+rnd()*5 local r=rnd() G.act(m,r<.4 and 'fish' or r<.6 and 'preen' or r<.8 and 'look' or 'stand',1.8) end
  end
  return true
end

-- The lizard ------------------------------------------------------------------------------------------------------
function B.lizard(m,dt)
  if m.pet or m.angry or m.target then return false end
  if (m.pose or 0)<=0 and not m.wx then
    m.idleT=(m.idleT or rnd()*5)-dt
    if m.idleT<=0 then m.idleT=4+rnd()*6 G.act(m,G.night() and 'sleep' or rnd()<.4 and 'fan' or rnd()<.5 and 'look' or 'shake',G.night() and 4 or 1.8) end
  end
  return false
end
local steed
function B.data(X,kit)
  local mob=kit.mob
  local C0=X.creatures
  local function crocs(k,n) return {
    {id='snap',act='snap',form='cone',r=2.1*k,half=.62,time=.62+.24*k,rest=.45,wait=4,far=1.9*k,dmg=1.25,push=.4,shape=false,cut=3},
    {id='tail',act='sweep',form='cone',r=2.7*k,half=.95,turn=pi,time=.58+.46*k,rest=.5,wait=4,far=2.5*k,dmg=1.1,push=2.4,shape=false},
    {id='roll',act='roll',form='circle',from='ahead',r=1.05*k,time=1.15,rest=1.5,wait=7,far=2.2*k,dmg=1.7,push=0,hit={root=1.1},kind='water',after='gape',land=function(m) rolled(m) open(m) end},
    n} end
  local function jump(r,dmg) return {id='jump',act='leap',form='circle',from='target',track=true,r=r,leap=26,time=1.35,rest=1.7,wait=1,dmg=dmg,push=.9,throw=true,kind='water',sound='reed_ripple',after='gape',
    start=function(m) surface(m) m.boat=nil G.burst(m.x,m.y,World.z(m.x,m.y)+4,18,170,214,200,1.6,spray) G.voice(m,'blow',1,true) C.once('saw_croc','Something jumps out of the water. The mark shows where it lands. After the jump its soft side is open.',C.GOLD) end,
    land=function(m) splash(m) open(m) end} end
  mob('crocodile','Crocodile',150,12,21,12,3.3,1.3,1.9,7,0,'hunter',{size=3,swim=true,xp=62,voice='crocodile',step='step_heavy',reedbeast=true,update=B.croc,harm=crocharm,deeds=crocs(1),drops={{'croc_hide',1,2,.9},{'croc_tooth',1,3,.8},{'meat',2,4}}})
  C0.crocodile.jumps=jump(1.15,1.9)
  mob('crocodile_old','Old Crocodile',460,18,30,16,3.4,1.35,2.6,9,0,'hunter',{size=4,body=.55,swim=true,xp=210,voice='crocodile',pitch=.72,step='step_heavy',reedbeast=true,tame=false,update=B.croc,harm=crocharm,
    deeds=crocs(1.35,{id='surge',act='heavy',form='ring',r=5,r0=1.8,time=1.35,rest=.9,wait=10,far=5,below=.6,dmg=1.2,push=2,kind='water'}),drops={{'croc_hide',3,5},{'croc_tooth',4,8},{'meat',5,8}}})
  C0.crocodile_old.jumps=jump(1.6,1.9)
  mob('giant_frog','Giant Frog',120,9,16,4,3.1,1.3,1.7,7,0,'hunter',{size=3,xp=46,voice='giantfrog',reedbeast=true,drops={{'frog_leg',2,2,.9},{'moonbell',1,2,.3}},deeds={
    {id='tongue',act='tongue',form='line',r=6.4,half=.36,time=1.05,rest=.8,wait=4.5,near=2.2,far=6.2,dmg=.5,push=0,hit={pull=5},kind='water',shape=false,sound='reed_tongue',words=nil},
    {id='gulp',act='swallow',form='cone',r=1.9,half=.8,time=.85,rest=.9,wait=5,far=1.8,dmg=1.5,push=0,hit={root=1.6},kind='water',shape=false,land=gulp},
    {id='leap',act='leap',form='circle',from='target',track=true,r=1.5,leap=46,time=1.25,rest=.7,wait=6,near=2.4,far=7,dmg=1.5,push=1.4,land=frogland}}})
  mob('marsh_heron','Marsh Heron',22,2,4,0,3.4,1.2,1.4,4,0,'calm',{size=2,xp=3,voice='marshheron',tame=false,update=B.heron,drops={{'heron_plume',1,3,.8},{'feather',2,6}}})
  mob('ridge_lizard','Ridge Lizard',190,13,21,10,4.8,1.3,1.8,6,0,'calm',{size=3,xp=36,voice='ridgelizard',step='step_heavy',tame=48,regen=.6,update=B.lizard,drops={{'hide',3,5},{'meat',2,4}},
    accept='Take the reins',greets={'Easy. Your rider landed in soft mud.','You can walk with me.'},accepts='It lost its rider to a rope. It carries you now.',deeds={
    {id='stamp',act='stomp',form='ring',r=3.7,r0=1,time=1.1,rest=.7,wait=5.5,far=3.2,dmg=1.4,push=1.6,hit={slow=1.3}},
    {id='ram',act='ram',form='cone',r=2.2,half=.6,time=.85,rest=.5,wait=4,far=2,dmg=1.4,push=1.6,shape=false}}})
  -- The mount. It walks through the shallow water of the mire, but not through the sea.
  steed={id='ridge_lizard',mob='ridge_lizard',name='Ridge Lizard',speed=1.58,step='step_heavy',light=true,steady=true,wades=true,brave=true,gift='Mud and swamp do not slow it.',
    from='The Ashkai ride it. A throwing rope pulls the rider down.',
    button=function(h) if wet(h.x,h.y) then G.say('You are in the swamp. Ride to dry land first.',C.BAD) G.sound('deny') return true end return false end}
  X.mounts[#X.mounts+1]=steed
  steed.index=#X.mounts
  C0.ridge_lizard.ride=steed.index
  B.steed=steed
end

-- The ride through the swamp ------------------------------------------------------------------------------------------
local wader
local deep={}                 -- True for each liquid that is too deep for the lizard.
-- A tile is open when it is free ground, murk, or low ground below shallow water. A thing on it closes it, and deep water does too.
local function passable(x,y)
  local r=.26
  for k=0,3 do
    local i=World.at(x+(k%2*2-1)*r,y+(floor(k/2)*2-1)*r)
    local b=World.block[i]
    if b==1 or b>=2 and deep[World.terrain[i]] then return false end
  end
  return x>2 and y>2 and x<D.W-2 and y<C.LAND-2
end
B.passable=function(x,y) return passable(x,y) end
local function wade(e,dx,dy)
  local x,y=e.x,e.y
  if not passable(x,y) then return nil end
  local ox,oy=x,y
  if passable(x+dx,y) then x=x+dx end
  if passable(x,y+dy) then y=y+dy end
  e.x,e.y=x,y
  return (x-ox)^2+(y-oy)^2>1e-7
end
B.wade=function(e,dx,dy) return wade(e,dx,dy) end
-- The figure of the lizard stands in the water up to its knees by e.extra, from 0 to 1. The steps of a quarter keep the pictures few.
function B.sinks(e,dt)
  local deep=e.y<C.LAND and wet(e.x,e.y)
  local v=deep and min(1,(e.reedlow or 0)+dt*5) or max(0,(e.reedlow or 0)-dt*6)
  e.reedlow=v
  local n=floor(v*4+.5)/4
  e.extra=n>0 and n or nil
  return deep
end
function B.game(g,kit)
  G,World,X,D,walk,face=g,C.World,C.X,C.D,kit.walk,kit.face
  for name in pairs(D.wet) do if name~='murk' then deep[D.t[name]]=true end end
  local move,step,throw=World.move,G.rideStep,G.throwRider
  function World.move(e,dx,dy,r,boat)
    if e==wader then local ok=wade(e,dx,dy) if ok~=nil then return ok end end
    return move(e,dx,dy,r,boat)
  end
  local function depth(h,dt)
    local deep=B.sinks(h,dt)
    -- The rules of the ships put a hero on the water into a boat, unless he is in the air. A rider passes in the same way.
    h.air=deep and 0 or nil
    return deep
  end
  -- The lizard finds its way around a post or a root in the water. riding.lua does the same for a steed on the land.
  local function around(h,ux,uy,k)
    for q=1,4 do for s=1,-1,-2 do
      local side=s*(h.veer or 1)
      local o=q*.3*side
      local x,y=h.x-uy*o,h.y+ux*o
      if passable(x,y) and passable(x+ux*.7,y+uy*.7) then h.veer=side wade(h,-uy*k*side,ux*k*side) return end
    end end
  end
  function G.rideStep(h,row,wx,wy,speed,dt)
    if row~=steed then return step(h,row,wx,wy,speed,dt) end
    local x,y=h.x,h.y
    wader=h
    step(h,row,wx,wy,speed,dt)
    wader=nil
    if (wx~=0 or wy~=0) and h.mount and h.y<C.LAND and (h.root or 0)<=0 and (h.x-x)*wx+(h.y-y)*wy<speed*dt*.1 and (wet(h.x,h.y) or wet(h.x+wx*.7,h.y+wy*.7)) then around(h,wx,wy,speed*dt*.7) end
    if h.mount then
      local deep=depth(h,dt)
      steed.step=deep and 'reed_wade' or 'step_heavy'
      if deep then
        h.z=World.z(h.x,h.y)
        if (h.pace or 0)>1 and rnd()<dt*14 then G.burst(h.x-h.fx*.5,h.y-h.fy*.5,h.z+2,2,150,190,170,1,spray) end
        if C.once 'waded' then G.say('The lizard walks through the swamp. No path binds you here.',C.GOLD) end
      end
    end
  end
  function G.throwRider(dx,dy,always)
    local h=G.hero
    if h.mount==steed.index and h.y<C.LAND and wet(h.x,h.y) then return false end
    return throw(dx,dy,always)
  end
  G.on('dismount',function(h)
    if h.y<C.LAND and wet(h.x,h.y) and not h.boat and not h.ship then
      local x,y=World.shore(h.x,h.y)
      if x then h.x,h.y=x,y h.z=World.z(x,y) end
    end
    if h.air==0 then h.air=nil end
    h.extra,h.reedlow=nil,nil
  end)
  G.on('save',function(s,h)
    if h.mount==steed.index and h.y<C.LAND and wet(h.x,h.y) then local x,y=World.shore(h.x,h.y) if x then s.hero.x,s.hero.y=x,y end end
    s.hero.air,s.hero.extra=nil,nil
  end)
  -- A beast that dies in the water drifts to the shore, so the hero can reach it.
  G.on('kill',function(m)
    if (m.mob=='crocodile' or m.mob=='crocodile_old') and wet(m.x,m.y) then local x,y=World.shore(m.x,m.y) if x then m.x,m.y=x,y m.z=World.z(x,y) end end
  end)
  -- A beat of the drum brings up what hides below the water.
  goods.beats[#goods.beats+1]=function(h)
    local n=0
    for i=1,#G.mobs do local m=G.mobs[i] if m.croc and not m.dead and C.far(m,h)<256 then n=n+1 m.reedshownT=G.time+25 G.word(m,'Seen','8fd6e8') G.burst(m.x,m.y,World.z(m.x,m.y)+4,12,170,214,200,1.6,spray) end end
    if n>0 then G.say(n==1 and 'One crocodile comes up to look.' or n..' crocodiles come up to look.',C.PALE) end
    return n
  end
  G.on('update',function()
    local h=G.hero
    if h.air==0 and h.mount~=steed.index and not h.boat and not h.ship then h.air=nil end
  end)
  C.onFresh[#C.onFresh+1]=function() wader=nil steed.step='step_heavy' end
end
return B
