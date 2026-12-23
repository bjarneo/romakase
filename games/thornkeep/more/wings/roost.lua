-- The roost beside Rowanmere: the keeper, her calm gryphons, the trial of the twelve rings, the price of a gryphon and the flights
-- to the caves. This module draws the rings, the tower and the clock. window.lua has the list of the keeper.
--
-- A gryphon that the keeper lends has the record P.loan. It is not one of the steeds of the hero, and a save does not hold it.
-- P.trial is the state of the trial: n is the next ring, t the seconds since the first ring, and over tells how it ended.
-- P.fare is the place at the end of a flight to a cave, from the take-off until the hero lands.
local World,X,D=require 'world',require 'data',require 'defs'
local floor,max,min,abs,sqrt,sin,cos,atan2,pi=math.floor,math.max,math.min,math.abs,math.sqrt,math.sin,math.cos,math.atan2,math.pi
local rnd=math.random
return function(G,kit,P)
local dist=kit.dist
local C=X.creatures
local GOLD,GOOD,BAD=P.gold,P.good,P.bad
local PL=World.places.wings or {}
local roost=PL.roost
P.PRICE=2500               -- The gold for a gryphon.
P.LIMIT=50                 -- The seconds of the trial.
P.OWN=22                   -- The time of the keeper. A hero who is faster gets her ring.
local RING=1.75            -- The radius of a ring in tiles, with a little help for the player.
local function flags() return G.hero.flags end

-- The rings: a way around Rowanmere, above the pond, the roads and the roofs.
P.rings={}
do
  local a=roost and {roost.x,roost.y} or {300,276}
  for i,q in ipairs{{-2,-22},{-6,-44},{-28,-58},{-52,-46},{-66,-28},{-72,-2},{-60,22},{-40,34},{-36,10},{-24,-12},{-14,14},{4,24}} do P.rings[i]={x=a[1]+q[1],y=a[2]+q[2]} end
end

-- The gryphons of the roost ------------------------------------------------------------------------------
-- m.kept marks a gryphon of the keeper. Nothing hurts it. It sleeps at night, and by day it looks after its feathers.
local habits={'preen','look','shake','preen','scratch'}
local function keep(m)
  if not roost or m.pet or m.mob~='gryphon' or (m.x-roost.x)^2+(m.y-roost.y)^2>100 then return end
  m.kept,m.name,m.root=true,'Gryphon of the roost',0
  m.hold=G.night() and 'sleep' or 'sit'
  m.nextT=G.time+2+rnd()*6
end
local function rest(m,dt)
  m.target,m.angry,m.wind=nil,nil,nil
  local h=G.hero
  local hold=G.night() and 'sleep' or 'sit'
  if dist(m,h)<3 and not h.wings and hold=='sit' then
    hold=nil
    if (h.x-m.x)^2+(h.y-m.y)^2>.1 then kit.face(m,h.x,h.y) end
  end
  if m.hold~=hold and (m.pose or 0)<=0 then m.hold=hold end
  if G.time>m.nextT and (m.pose or 0)<=0 and hold~='sleep' then
    m.nextT=G.time+5+rnd()*8
    G.act(m,habits[rnd(#habits)],1.5)
    if rnd()<.3 then G.voice(m,'call',.5) end
  end
  return true
end
-- A gryphon flies away from the hero and out of the picture. The land then forgets it.
function P.fly(m)
  m.pet,m.steed,m.calm,m.comes,m.target=nil,nil,nil,nil,nil
  m.side,m.away='calm',true
  local h=G.hero
  local a=atan2(m.y-h.y,m.x-h.x)+(rnd()-.5)*.8
  m.sky={s='off',t=0,alt=World.z(m.x,m.y),a=a,v=1.5}
  G.act(m,'takeoff',.9,nil,{move=true})
  G.sound('gryphon_beat',m)
end
local function off(m,dt)
  local s=m.sky
  s.t=s.t+dt
  if s.t>.38 then
    s.v=min(13,s.v+dt*9)
    m.fx,m.fy=cos(s.a),sin(s.a)
    m.x,m.y=min(D.W-3,max(3,m.x+m.fx*s.v*dt)),min(D.LAND-3,max(3,m.y+m.fy*s.v*dt))
    P.climb(m,dt,World.z(m.x,m.y)+P.HIGH*1.2)
    m.glide=s.t%3>2 and 1 or 0
  end
  if s.t>5 then G.drop(m) m.dead=true end
  return true
end
for _,id in ipairs{'gryphon','gryphon_white'} do
  local c=C[id]
  local harm=c.harm
  c.harm=function(m,amount,source,o)
    if m.kept or m.away then
      if source==G.hero and G.time>(P.chide or 0) then P.chide=G.time+6 G.word(m,'Unhurt',GOLD) G.say('Hild Skarrow calls: Hands off, or you walk for the rest of your days.',BAD) end
      return 0
    end
    if harm then return harm(m,amount,source,o) end
    return amount
  end
  local update=c.update
  c.update=function(m,dt)
    if m.away then return off(m,dt) end
    if m.kept then return rest(m,dt) end
    return update and update(m,dt) or false
  end
end
G.on('spawn',keep)

-- A gryphon on loan -----------------------------------------------------------------------------------------
local function near()
  local best,m=400
  for _,q in ipairs(G.mobs) do if q.kept and not q.dead then local d=dist(q,G.hero) if d<best then best,m=d,q end end end
  return m
end
-- The keeper puts the hero on one of her gryphons, and it takes off. The hero can have a gryphon of his own below him already.
function P.lend(fn)
  local h=G.hero
  local why=P.refuse(h)
  if why then G.say(why,BAD) G.sound('deny') return false end
  if h.mount and P.flyer(h) and not h.seat then
    if not P.takeoff(h) then return false end
    if fn then fn() end
    return true
  end
  if h.mount then G.getOff('leave') end
  local m=near()
  local x,y,fx,fy=h.x,h.y,h.fx,h.fy
  if m then
    fx,fy=m.fx,m.fy
    if World.way(h.x,h.y,m.x,m.y,.26) then x,y=m.x,m.y end
    G.drop(m) m.dead=true
    if m.spawner then m.spawner.ready=G.time+20 end
  end
  local p={mob='gryphon',name='Skarra',loan=true}
  P.loan=p
  h.mountPet=p
  local q=G.callPet(p,x,y)
  q.fx,q.fy=fx,fy
  h.mountPet=nil
  G.mountUp(q)
  P.start={t=.5,fn=fn}
  return true
end
-- The end of a loan: the hero stands on the ground, and the gryphon flies home.
local function giveBack()
  local h=G.hero
  local p=P.loan
  if not p then return end
  if h.mountPet==p then G.getOff('leave') end
  P.loan=nil
  local m=G.findPet(p)
  if not m then return end
  -- Below the ground, nobody sees it leave.
  if m.y>=D.LAND then G.drop(m) m.dead=true else P.fly(m) end
end
P.giveBack=giveBack
G.on('dismount',function(h,p)
  if not p or not p.loan then return end
  P.loan=nil
  local m=G.findPet(p)
  if m then P.fly(m) end
  if P.trial and not P.trial.over then P.trial,P.quiet=nil,nil G.say('The trial ends here. The gryphon flies home without you.',BAD) end
end)
-- A save does not know the gryphon of the keeper. The hero then stands at the roost, or at the cave when he paid for the way.
G.on('save',function(s,h)
  if h.mountPet and h.mountPet.loan then
    s.hero.mount,s.hero.mountIndex=nil,nil
    if P.fare then s.hero.x,s.hero.y=P.fare.x,P.fare.y
    elseif roost then s.hero.x,s.hero.y=roost.keeper[1]+1,roost.keeper[2]+1.5 end
  end
end)

-- A flight without the hand of the hero: the steed goes to x,y and lands there. done runs after the touch.
function P.pilot(x,y,done)
  local h=G.hero
  local W=h.wings
  if not W then return end
  W.pilotDone=done
  W.pilot=function(h,W,dt)
    local dx,dy=x-h.x,y-h.y
    local d=sqrt(dx*dx+dy*dy)
    if d<2.2+W.v*.22 then
      local u,v=P.ground(x,y,4)
      if u then P.lower(h,W,u,v) G.sound('gryphon_glide') else W.pilot=nil end
      return 0,0
    end
    -- It gets slower in time.
    local k=d<9 and .5 or 1
    return dx/d*k,dy/d*k
  end
end

-- The trial -----------------------------------------------------------------------------------------------------
function P.startTrial()
  if not P.lend() then return false end
  G.say('Fly through the first ring to start the clock. '..G.key('b')..' gives a burst.',GOLD)
  P.quiet=true
  P.trial={n=1,t=0,flash=0}
  return true
end
local pitch={}
local function finish(T,won)
  T.over,T.endT=won and 'won' or 'late',G.time
  local h=G.hero
  if won then
    local f=h.flags
    local t=floor(T.t*10+.5)/10
    T.time=t
    local best=f.wings_best
    T.record=not best or t<best
    if T.record then f.wings_best=t end
    T.first=not f.wings_trial
    f.wings_trial=true
    G.sound('rank')
    G.say(('Twelve rings in %.1f seconds.%s'):format(t,T.record and best and ' Your best time.' or ''),GOLD)
  else
    G.sound('deny')
    G.say('The time is over. The gryphon turns home on her own.',BAD)
  end
  if roost then
    P.pilot(roost.x,roost.y+1,function() P.closeTrial(T) end)
  end
end
-- The words of the keeper after the landing.
function P.closeTrial(T)
  P.quiet=nil
  P.trial=nil
  local own=T.over=='won' and T.time<=P.OWN and not flags().wings_ring
  local h=G.hero
  h.hp=max(h.hp,h.max*.5)
  if P.loan then giveBack() end
  G.open('wings_result',{trial=T,ring=own})
end
G.on('land',function(h)
  local T=P.trial
  local fn=P.landed
  P.landed=nil
  if fn then fn() return end
  if T and not T.over then P.trial,P.quiet=nil,nil G.say('You landed, so the trial ends. Talk to Hild Skarrow to try again.',BAD) if P.loan then P.homeT=G.time+.6 end end
end)
-- Tell if the way from x0,y0 to x1,y1 passes the ring q.
local function through(q,x0,y0,x1,y1)
  local dx,dy=x1-x0,y1-y0
  local l=dx*dx+dy*dy
  local u=l>1e-9 and max(0,min(1,((q.x-x0)*dx+(q.y-y0)*dy)/l)) or 0
  local a,b=x0+dx*u-q.x,y0+dy*u-q.y
  return a*a+b*b<RING*RING
end
local lx,ly=0,0
G.on('update',function(dt)
  local h=G.hero
  if P.start then
    local s=P.start
    s.t=s.t-dt
    if not h.mount then P.start=nil elseif s.t<=0 and not h.seat then
      P.start=nil
      -- A blow in this moment can hold the hero on the ground. The gryphon then goes back.
      if not P.takeoff(h) then giveBack() elseif s.fn then s.fn() end
    end
  end
  if P.homeT and G.time>P.homeT then P.homeT=nil if P.loan and not h.wings then giveBack() end end
  if P.loan and h.mountPet==P.loan then P.loan.hp=nil end
  local W=h.wings
  -- A spell or a wound can end the flight at another place. The trial then ends too, and the gryphon on loan goes home.
  if W then P.out=P.trial or P.quiet or P.loan
  elseif P.out then
    if P.trial then G.say('The trial ends here.',BAD) end
    if P.loan and not P.homeT then P.homeT=G.time+.6 G.say('The gryphon flies home without you.',BAD) end
    P.out,P.trial,P.quiet,P.landed,P.fare=nil,nil,nil,nil,nil
  end
  local T=P.trial
  if not (T and W) then lx,ly=h.x,h.y return end
  T.flash=max(0,T.flash-dt*2)
  if not T.over then
    if T.n>1 then T.t=T.t+dt end
    local q=P.rings[T.n]
    if q and W.s=='air' and through(q,lx,ly,h.x,h.y) then
      T.last,T.flash,T.hitX,T.hitY=T.n,1,q.x,q.y
      G.sound('gryphon_ring',nil,1,.8+.055*T.n)
      G.burst(q.x,q.y,W.alt+14,16,255,216,110,2,{up=10,life=.7,fall=20,size=2})
      T.n=T.n+1
      if T.n>#P.rings then finish(T,true) end
    elseif T.t>P.LIMIT then finish(T,false) end
  end
  lx,ly=h.x,h.y
end)
G.on('reset',function() P.trial,P.loan,P.start,P.homeT,P.landed,P.out,P.fare=nil,nil,nil,nil,nil,nil,nil end)

-- The purchase --------------------------------------------------------------------------------------------------------
function P.buy()
  local h=G.hero
  if h.steeds.gryphon or not h.flags.wings_trial then return false end
  if h.gold<P.PRICE then G.say('You need '..P.PRICE..' gold.',BAD) G.sound('deny') return false end
  h.gold=h.gold-P.PRICE
  G.sound('coin') G.sound('rank')
  local p=G.win('gryphon')
  h.flags.wings_bought=true
  local m=near()
  local x,y
  if m then x,y=m.x,m.y G.drop(m) m.dead=true if m.spawner then m.spawner.ready=G.time+120 end else x,y=G.place(h.x+1,h.y+1) end
  local q=G.callPet(p,x,y)
  G.burst(x,y,World.z(x,y)+20,18,255,220,130,1.6)
  G.voice(q,'call',1,true)
  G.say('The gryphon is yours. Press '..G.key('r2')..' to call it, and again to take off.',GOLD)
  return true
end

-- A flight to a cave ---------------------------------------------------------------------------------------------------
-- The caves that the hero knows: a list of {name=,cost=,x=,y=,why=}. why tells why nobody flies there.
function P.caves()
  local h,l=G.hero,{}
  for i,d in ipairs(World.places.dungeons) do
    if d.ey<D.LAND and h.found and h.found[i] then
      local dx,dy=d.ex-h.x,d.ey-h.y
      l[#l+1]={name=d.name,cost=floor((20+sqrt(dx*dx+dy*dy)*.4)/5+.5)*5,x=d.ex+.5,y=d.ey+3.5,why=P.closed(d.ex+.5,d.ey+3.5) or World.block[World.at(d.ex,d.ey+3)]>=2 and 'There is only water around this place.' or nil}
    end
  end
  table.sort(l,function(a,b) return a.cost<b.cost end)
  return l
end
function P.carry(q)
  local h=G.hero
  if q.why or h.gold<q.cost then G.sound('deny') return false end
  local gx,gy=P.ground(q.x,q.y,7)
  if not gx then G.say('No gryphon can land there today.',BAD) return false end
  -- The hero pays when the gryphon leaves the ground.
  return P.lend(function()
    local W=h.wings
    h.gold=max(0,h.gold-q.cost) G.sound('coin')
    P.quiet,P.fare=true,{x=gx,y=gy}
    local a=atan2(gy-h.y,gx-h.x)
    local far=sqrt((gx-h.x)^2+(gy-h.y)^2)
    W.pilot=function(h,W,dt)
      W.hold=(W.hold or 0)+dt
      -- After the first part of the way, the picture goes dark, and the last part follows.
      if W.hold>2.1 and far>46 and not W.cut then
        W.cut=true
        G.travel(gx-cos(a)*19,gy-sin(a)*19,true,true)
        if G.hero.wings~=W then return 0,0 end
        W.alt=max(World.z(h.x,h.y),World.z(gx,gy))+P.HIGH h.air=W.alt-World.z(h.x,h.y)
      end
      if W.cut or far<=46 then
        P.landed=function()
          P.quiet=nil
          G.say('You are at '..q.name..'.'..(P.loan and ' The gryphon does not wait.' or ''),GOLD)
          if P.loan then giveBack() end
        end
        P.pilot(gx,gy)
        return W.pilot(h,W,dt)
      end
      return cos(a),sin(a)
    end
  end)
end
end
