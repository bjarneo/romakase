-- What happens in the sky: the wind of a storm and its lightning, the dive of the claws, the foes that fly up to the hero, and the
-- ballistas of the camps. This module draws nothing.
--
-- m.sky is the state of a creature in the sky. s is rise, chase, warn, dash, rest or leave, t the seconds in it, alt its height above
-- the sea in pixels, vx and vy its speed, dx and dy the direction of its blow and reach the length of this blow in tiles.
local World,X,D=require 'world',require 'data',require 'defs'
local floor,max,min,abs,sqrt,sin,cos,atan2,exp,pi=math.floor,math.max,math.min,math.abs,math.sqrt,math.sin,math.cos,math.atan2,math.exp,math.pi
local rnd=math.random
return function(G,kit,P)
local clamp,dist,face,threat,hostile,near,wrap=kit.clamp,kit.dist,kit.face,kit.threat,kit.hostile,P.near,P.wrap
local C=X.creatures
local GOLD,GOOD,BAD=P.gold,P.good,P.bad
local function no(text) G.say(text,BAD) G.sound('deny') return false end
local function hint(id,text) local f=G.hero.flags if f['wings_'..id] then return end f['wings_'..id]=true G.say(text,GOLD) end
P.hint=hint

-- Button L2 beside or on a steed that flies: the hero gets off. Return true when the press needs nothing more.
function G.footButton(h)
  if not P.flyer(h) then return false end
  if h.wings then no('Land first. '..G.key('r2')..' brings you down above a green ring.') else G.getOff() end
  return true
end
-- A blow throws the steed about. The hero keeps his seat.
function G.jolt(h)
  local W=h.wings
  if not W then return end
  W.om,W.v,W.vz=W.om+(rnd()<.5 and 5 or -5),W.v*.72,max(-P.RISE,W.vz-50)
end

-- Aims ---------------------------------------------------------------------------------------------------
-- An aim at a flyer is a mark in the sky. It starts on his shadow and runs ahead of it, so he sees it from each direction. In the last
-- LOCK seconds it stays at one place. This is the place that he reaches when he flies on in a straight line, so a turn saves him.
local AIM,LOCK=.9,.5
P.AIM,P.LOCK=AIM,LOCK
local aims={}
function P.aim(o,off)
  local h=G.hero
  o.r,o.sky,o.shape,o.time=o.r or 1.8,true,false,AIM+LOCK
  local q=G.mark('circle',h.x,h.y,o)
  q.off=off or 0
  aims[#aims+1]=q
  return q
end
local function follow(dt)
  local h=G.hero
  for i=#aims,1,-1 do
    local q=aims[i]
    if q.out or q.t<=0 or q.age and q.age>=0 then table.remove(aims,i)
    elseif q.t>LOCK then
      local u=1-(q.t-LOCK)/AIM
      u=min(1,u*1.15) u=u*u*(3-2*u)
      local lead=LOCK*u
      q.x,q.y=clamp(h.x+(h.vx or 0)*lead+q.off*u,2,D.W-3),clamp(h.y+(h.vy or 0)*lead,2,D.LAND-3)
    end
  end
end

-- The weather -----------------------------------------------------------------------------------------
-- The strength of a storm around a flyer, from 0 to 1.
function P.gale() local w=G.weather return w.show and clamp((w.wind-1.2)/.9,0,1) or 0 end
local bolt=6
local function storm(h,W,dt)
  local w=G.weather
  if not (w.show=='rain' and w.power>1.4) or W.s~='air' or P.quiet then bolt=max(bolt,4) return end
  bolt=bolt-dt
  if bolt>0 then return end
  bolt=8+rnd()*6
  hint('storm','The storm looks for the highest head in the land. It is yours. Turn away from the blue ring, or land.')
  local q=P.aim{r=2,dmg=16+h.max*.12,kind='storm',hit={stun=.5}}
  q.lightning=true
  G.sound('thunder',nil,.35,1.5)
end

-- The dive of the claws ---------------------------------------------------------------------------------
local MISS=5               -- The dive goes this many tiles ahead when no foe is near.
local CLAWS=1.5            -- The radius of its blow.
local function prey(h)
  local best,t=1e9
  for _,m in ipairs(G.mobs) do
    if not (m.dead or m.under or m.pet or m.npc) and (threat(m) or m==G.target) then
      local dx,dy=m.x-h.x,m.y-h.y
      local d=sqrt(dx*dx+dy*dy)
      if d<8.5 then
        local score=d-(d>.01 and (dx*h.fx+dy*h.fy)/d or 1)*2.4-(m==G.target and 1.5 or 0)
        if score<best then best,t=score,m end
      end
    end
  end
  return t
end
-- What the blow of the steed below the hero does.
function P.clawPower(h)
  local c=C[X.mounts[h.mount].mob] or C.gryphon
  return (c.lo+c.hi)*.95*(X.mounts[h.mount].fly.claws or 1)*(.8+h.skills.taming*.006)
end
function G.skyAttack(h)
  local W=h.wings
  if W.s~='air' or W.pilot or (h.stun or 0)>0 or (W.clawT or 0)>G.time then return false end
  local q=X.mounts[h.mount].fly
  if q.strike and q.strike(h,W) then return true end
  if h.stam<8 then G.sound('deny') return false end
  h.stam=h.stam-8
  local m=prey(h)
  G.target=m or G.target
  W.s,W.t,W.prey,W.burst,W.hit='dive',0,m,0,nil
  W.high=m and G.aloft(m) and m or nil
  if not W.high then
    local x,y
    if m then x,y=m.x,m.y else x,y=clamp(h.x+h.fx*MISS,2,D.W-3),clamp(h.y+h.fy*MISS,2,D.LAND-3) end
    -- The claws stay above roofs and crowns.
    W.low=World.z(x,y)+14+(P.cover and P.cover(x,y) or 0)
    local time=clamp((W.alt-W.low)/P.RISE+.12,.35,1.4)
    W.mark=G.mark('circle',x,y,{r=CLAWS,time=time,dmg=P.clawPower(h),source=h,kind='slam',track=m,hit={push=1,magic=nil}})
    W.gx,W.gy,W.left=x,y,W.mark.time
  else W.left=.9 end
  G.act(h,'dive',max(.5,W.left),nil,{move=true})
  G.sound('gryphon_glide')
  if h.mountPet then G.neigh(h.mountPet,'blow',.7) end
  G.tell('dive',h,W.gx,W.gy)
  return true
end
local function claw(h,W)
  W.hit=true
  if not h.poseId or h.poseId~='claw' then G.act(h,'claw',.5,nil,{move=true}) end
end
function P.states.dive(h,W,q,wx,wy,dt)
  W.left=W.left-dt
  local m=W.high
  if m then
    -- A foe in the sky: the steed goes for it in a straight line.
    if m.dead or m.under then W.s,W.t='air',0 return end
    local dx,dy=m.x-h.x,m.y-h.y
    local d=sqrt(dx*dx+dy*dy)
    W.a=wrap(W.a+clamp(wrap(atan2(dy,dx)-W.a)*12,-8,8)*dt)
    W.v=near(W.v,d>1 and 19 or 8,dt*70)
    local alt=(m.sky and m.sky.alt or World.z(m.x,m.y)+(m.air or 0))
    W.vz=near(W.vz,clamp((alt-W.alt)*5,-P.RISE,P.RISE),dt*600)
    h.x,h.y=clamp(h.x+cos(W.a)*W.v*dt,2,D.W-3),clamp(h.y+sin(W.a)*W.v*dt,2,D.LAND-3)
    if not W.hit and d<1.35+(m.edge or .3) and abs(alt-W.alt)<46 then
      claw(h,W)
      G.hurt(m,P.clawPower(h),h,{sky=true,skill='claws'})
      G.sound('gryphon_beat') G.shake=min(1,G.shake+.15)
      W.left=min(W.left,.18)
    end
  else
    -- The mark follows its foe for the first half of the time, and the steed follows the mark.
    local k=W.mark
    local gx,gy=k.x,k.y
    local dx,dy=gx-h.x,gy-h.y
    local d=sqrt(dx*dx+dy*dy)
    if d>.4 then W.a=wrap(W.a+clamp(wrap(atan2(dy,dx)-W.a)*10,-7,7)*dt) end
    local v=min(20,d/max(.06,W.left))
    W.v=near(W.v,v,dt*90)
    if d>.05 then local s=min(d,v*dt) h.x,h.y=h.x+dx/d*s,h.y+dy/d*s end
    W.vz=near(W.vz,-clamp((W.alt-W.low)*9,20,P.RISE),dt*900)
    if W.left<.2 and not W.hit then claw(h,W) end
  end
  W.alt=W.alt+W.vz*dt
  if W.low and not m then W.alt=max(W.alt,W.low-3) end
  local z=World.z(h.x,h.y)
  W.alt=max(W.alt,z+8)
  h.air=W.alt-z
  W.om=0
  P.show(h,W,q,dt)
  h.glide=1
  if W.left<=0 or W.t>1.7 then
    W.s,W.t,W.v,W.vz,W.clawT='air',0,max(W.v,10),30,G.time+.35
    W.high,W.mark,W.prey=nil,nil,nil
    h.cool=max(h.cool,.2)
    G.sound('gryphon_beat')
  end
end
-- The spell Blink in the air: six tiles ahead, and never into a closed sky.
function G.skyBlink(h)
  local W=h.wings
  local z=World.z(h.x,h.y)+(h.air or 0)
  G.burst(h.x,h.y,z+12,14,200,150,255,2)
  for k=12,2,-1 do
    local x,y=h.x+h.fx*k*.5,h.y+h.fy*k*.5
    if x>3 and y>3 and x<D.W-4 and y<D.LAND-4 and (P.free or not P.closed(x,y)) then
      h.x,h.y=x,y
      break
    end
  end
  h.z=World.z(h.x,h.y)
  W.alt=max(W.alt,h.z+30) h.air=W.alt-h.z
  h.roll=.15
  G.burst(h.x,h.y,W.alt+12,14,200,150,255,2) G.sound('blink')
end

-- Foes in the sky ---------------------------------------------------------------------------------------------
-- Each kind has one rule. A harpy screams and then flies along a straight line. A gargoyle is slow and heavy, and it falls when it misses.
-- Both follow the hero, show the line of their blow, and hang in the air after it. A blow at a creature that hangs there hurts more.
-- reach is the shortest way of a blow in tiles, and far is the longest one.
P.foes={
  harpy={speed=13.4,dash=21,warn=.75,rest=1.9,reach=7,wait={2.4,3.8},dmg=1.7,part='call',orbit=4.4,
    hint='The Harpy screams, and then it flies in a straight line. Turn away from it when you hear it.'},
  gargoyle={speed=13.4,dash=22,warn=1.05,lock=.5,rest=2.6,reach=8,far=17,wait={3.2,4.6},dmg=1.9,part='blow',orbit=5,drop=58,
    hint='The Gargoyle aims at the place ahead of you, and then it falls. Turn away from it, or use a burst.'}}
-- Move a creature in the sky to the height alt above the sea. It changes its height as a gryphon does.
function P.climb(m,dt,alt)
  local s=m.sky
  s.alt=near(s.alt,alt,P.RISE*dt)
  m.z=World.z(m.x,m.y)
  m.air=max(0,s.alt-m.z)
  m.depth2=m.air>24 and 1e6+m.x+m.y or nil
end
-- Bring a creature to the ground. The end of m.sky is the end of its flight.
local function leave(m,dt)
  local s=m.sky
  if not s.gx then
    s.gx,s.gy=World.shore(m.x,m.y)
    if not s.gx then m.dead=true return end
  end
  local dx,dy=s.gx-m.x,s.gy-m.y
  local d=sqrt(dx*dx+dy*dy)
  local v=min(d/max(dt,1e-3),min(12,2+d*2))
  if d>.05 then m.x,m.y=m.x+dx/d*v*dt,m.y+dy/d*v*dt m.fx,m.fy=dx/d,dy/d end
  local z=World.z(s.gx,s.gy)
  P.climb(m,dt,d>5 and max(World.z(m.x,m.y),z)+70 or z+d*10)
  if d<.4 and m.air<2 then
    m.x,m.y=s.gx,s.gy
    m.sky,m.air,m.depth2,m.bank=nil,nil,nil,nil
    m.z=World.z(m.x,m.y) m.hx,m.hy=m.x,m.y
  end
end
P.leave=leave
function P.lift(m)
  m.sky={s='rise',t=0,alt=World.z(m.x,m.y)+(m.air or 0),vx=0,vy=0,side=rnd()<.5 and 1 or -1,wait=1+rnd()*1.2,a=0}
  m.wind,m.wx,m.homeT=nil,nil,nil
  G.stopDeed(m)
  return m.sky
end
local turn=0                 -- Only one foe strikes at a time.
function P.skyMob(m,dt)
  local h,s=G.hero,m.sky
  local q=P.foes[m.mob] or P.foes.harpy
  if not s then
    if m.pet or not (h.wings and G.aloft(h)) or m.target~=h or dist(m,h)>15 then return false end
    s=P.lift(m)
    G.voice(m,'call',.9)
  end
  s.t=s.t+dt
  m.moving=.1
  if s.s~='leave' and (h.shade or not h.wings or h.wings.s=='fall' or h.wings.s=='down' or P.quiet or dist(m,h)>24 or (m.fear or 0)>0) then s.s,s.t,s.gx='leave',0,nil end
  if s.s=='leave' then leave(m,dt) return true end
  m.target,m.alert=h,6
  local W=h.wings
  local alt=W.alt
  local dx,dy=h.x-m.x,h.y-m.y
  local d=sqrt(dx*dx+dy*dy)
  local hx,hy=h.vx or 0,h.vy or 0
  local tx,ty,pull=0,0,34
  if s.s=='rise' or s.s=='chase' then
    -- It keeps a place beside the hero, and it moves around him.
    s.a=s.a+dt*.8*s.side
    local a=atan2(-dy,-dx)+.35*s.side
    local ox,oy=h.x+cos(a)*q.orbit-m.x,h.y+sin(a)*q.orbit-m.y
    tx,ty=hx+ox*2.4,hy+oy*2.4
    alt=alt+6+5*sin(G.time*2.2+m.think*9)
    if s.s=='rise' and abs(s.alt-W.alt)<24 then s.s,s.t='chase',0 end
    if s.s=='chase' and s.t>s.wait and d<q.reach-.6 and G.time>turn and (h.roll or 0)<=0 then
      s.s,s.t,s.hit='warn',0,nil
      turn=G.time+q.warn+1.2
      G.voice(m,q.part,1,true)
      G.act(m,'raise',q.warn+.2,q.warn)
      if P.foes[m.mob] then hint(m.mob,q.hint) end
    end
  elseif s.s=='warn' then
    -- It flies beside the hero while it takes its aim. In the last part, the line stays.
    if s.t<q.warn*(q.lock or .62) or not s.dx then
      -- It aims at the place where it meets a flyer who keeps his way. rx,ry is the way between the two at the start of its blow.
      local left=q.warn-s.t
      local rx,ry=dx+(hx-s.vx)*left,dy+(hy-s.vy)*left
      local k=max(30,q.dash*q.dash-hx*hx-hy*hy)
      local b=rx*hx+ry*hy
      local t=min(.8,(b+sqrt(b*b+k*(rx*rx+ry*ry)))/k)
      local ax,ay=rx+hx*t,ry+hy*t
      local l=max(.01,sqrt(ax*ax+ay*ay))
      s.dx,s.dy=ax/l,ay/l
      s.reach=clamp(l+2,q.reach,q.far or 14)
    end
    tx,ty=hx*.92,hy*.92
    if s.t>=q.warn then s.s,s.t='dash',0 G.sound('gryphon_glide',m,.8,1.3) end
  elseif s.s=='dash' then
    s.vx,s.vy=s.dx*q.dash,s.dy*q.dash
    tx,ty,pull=s.vx,s.vy,999
    if not s.hit and d<1.05+m.edge and abs(s.alt-W.alt)<44 then
      s.hit=true
      local c=m.def
      if G.hurt(h,(c.lo+rnd()*(c.hi-c.lo))*q.dmg,m,{sky=true})>0 then G.jolt(h) end
    end
    if s.t>s.reach/q.dash then
      if not s.hit then
        G.word(m,'Missed','9cde66')
        hint('miss','It missed. It hangs in the air for a moment, so strike now.')
      end
      s.s,s.t,s.down='rest',0,not s.hit and q.drop or nil
    end
  else                         -- rest
    tx,ty,pull=s.vx*.2,s.vy*.2,16
    if s.down then alt=alt-s.down end
    if s.t>q.rest*(s.hit and .45 or 1) then s.s,s.t,s.wait,s.dx='chase',0,q.wait[1]+rnd()*(q.wait[2]-q.wait[1]),nil end
  end
  if s.s~='dash' then
    local l=sqrt(tx*tx+ty*ty)
    if l>q.speed then tx,ty=tx/l*q.speed,ty/l*q.speed end
  end
  if (m.slow or 0)>0 then tx,ty=tx*.6,ty*.6 end
  local ax,ay=tx-s.vx,ty-s.vy
  local l=sqrt(ax*ax+ay*ay)
  if l>0 then local k=min(1,pull*dt/l) s.vx,s.vy=s.vx+ax*k,s.vy+ay*k end
  m.x,m.y=clamp(m.x+s.vx*dt,2,D.W-3),clamp(m.y+s.vy*dt,2,D.LAND-3)
  if s.dx and (s.s=='warn' or s.s=='dash') then m.fx,m.fy=s.dx,s.dy
  else
    local v=sqrt(s.vx*s.vx+s.vy*s.vy)
    if v>3 and d>2 then local k=min(1,dt*8) local a,b=m.fx+(s.vx/v-m.fx)*k,m.fy+(s.vy/v-m.fy)*k local e=max(.01,sqrt(a*a+b*b)) m.fx,m.fy=a/e,b/e
    elseif d>.1 then m.fx,m.fy=dx/d,dy/d end
  end
  P.climb(m,dt,alt)
  return true
end
for _,id in ipairs{'harpy','gargoyle'} do
  local c=C[id]
  local update,harm=c.update,c.harm
  c.update=function(m,dt) if P.skyMob(m,dt) then return true end return update and update(m,dt) or false end
  c.harm=function(m,amount,source,o)
    if harm then amount=harm(m,amount,source,o) end
    if m.sky and m.sky.s=='rest' then amount=amount*1.5 if source==G.hero then G.word(m,'Open',GOLD) end end
    return amount
  end
end
-- A foe that dies in the sky falls to ground that the hero can reach. Above the open sea, the hero catches what it held.
-- P.fall is a function that a pack sets when a body falls from the sky and the hero is on the ground. It returns the place for the body.
local slides={}
local function fallen()
  for i=#G.bodies,1,-1 do
    local b=G.bodies[i]
    if b.age and b.age>.12 or b.slid then if (b.age or 9)>.12 then break end
    elseif (b.drop or 0)>24 and b.items then
      b.slid=true
      local x,y
      if P.fall then x,y=P.fall(b.x,b.y) else x,y=P.ground(b.x,b.y,8) end
      if x then slides[#slides+1]={b=b,x0=b.x,y0=b.y,x1=x,y1=y}
      elseif #b.items>0 then
        local names={}
        for _,it in ipairs(b.items) do if G.add(it) then names[#names+1]=G.itemName(it) end end
        b.items,b.empty={},true
        if #names>0 then G.say('Your steed catches it before the water does: '..table.concat(names,', ')..'.') G.sound('coin') end
      end
    end
  end
  P.fall=nil
end
local function slide(dt)
  for i=#slides,1,-1 do
    local q=slides[i]
    local u=min(1,(q.b.age or 1)/.7)
    q.b.x,q.b.y=q.x0+(q.x1-q.x0)*u,q.y0+(q.y1-q.y0)*u
    q.b.z=World.z(q.b.x,q.b.y)
    if u>=1 then table.remove(slides,i) end
  end
end

-- The wild sky: some lands send a foe up to a flyer from time to time.
local meet=35
local function patrol(h,W,dt)
  if W.s~='air' or P.quiet or W.pilot then return end
  meet=meet-dt
  if meet>0 then return end
  meet=38+rnd()*36
  local r=P.skyOf(h.x,h.y)
  local row=World.places.regions[r]
  if not row or row.calm or (row.danger or 0)<2 or #G.mobs>30 or G.weather.show then return end
  for _,t in ipairs(World.places.towns) do if (t.x-h.x)^2+(t.y-h.y)^2<(t.r+14)^2 then return end end
  for _,m in ipairs(G.mobs) do if m.sky and not m.dead then return end end
  if rnd()>.35+.12*row.danger then return end
  local kind=row.danger>=4 and rnd()<.6 and 'gargoyle' or 'harpy'
  for i=1,row.danger>=3 and kind=='harpy' and 2 or 1 do
    local a=atan2(h.fy,h.fx)+(rnd()-.5)*1.4
    local x,y=clamp(h.x+cos(a)*17,3,D.W-4),clamp(h.y+sin(a)*17,3,D.LAND-4)
    local m=G.spawn(kind,x,y,{target=h,alert=20})
    local s=P.lift(m)
    s.alt,s.s,s.wait=W.alt+10,'chase',1.6+i*.9
    P.climb(m,0,s.alt)
    if i==1 then G.voice(m,'call',1,true) end
  end
end

-- Ballistas -----------------------------------------------------------------------------------------------------
-- A ballista stands in a camp. It shoots only at a flyer, and only while somebody of the camp stands beside it.
local FAR,LOAD=15,3.6
local FLIGHT=AIM+LOCK
local function crew(m) for _,q in ipairs(G.mobs) do if q~=m and not q.dead and q.side=='foe' and not q.def.lifeless and not q.sky and dist(q,m)<6.5 then return q end end end
local function shoot(m,dt)
  local h=G.hero
  m.load=max(0,(m.load or 1.2)-dt)
  m.pose=max(0,(m.pose or 0)-dt)
  if not (h.wings and G.aloft(h)) or h.shade or P.quiet or not hostile(m,h) then return true end
  local d=dist(m,h)
  if d>FAR then return true end
  m.asleep=nil
  -- It turns to the place that the flyer reaches.
  local x,y=h.x+(h.vx or 0)*FLIGHT,h.y+(h.vy or 0)*FLIGHT
  local k=min(1,dt*3)
  local dx,dy=x-m.x,y-m.y
  local l=max(.1,sqrt(dx*dx+dy*dy))
  local fx,fy=m.fx+(dx/l-m.fx)*k,m.fy+(dy/l-m.fy)*k
  local e=max(.05,sqrt(fx*fx+fy*fy))
  m.fx,m.fy=fx/e,fy/e
  if m.load>0 or h.wings.s~='air' then return true end
  local hand=crew(m)
  if not hand then
    if not m.lonely then m.lonely=true hint('crew','Nobody stands at the ballista now. It is only wood and rope.') end
    m.load=1
    return true
  end
  m.load=LOAD*(.85+rnd()*.3)
  face(hand,m.x,m.y)
  hint('ballista','A ballista! Its ring runs ahead of your shadow, and then it stops. Turn before you reach it.')
  local danger=max(1,G.danger(m.x,m.y))
  local q=P.aim({dmg=12+danger*5,source=m,kind='slam',hit={push=0,pierce=true,arrow=true}},rnd()*.7-.35)
  q.shot={x=m.x+m.fx*.4,y=m.y+m.fy*.4,z=m.z+22,at=AIM/FLIGHT}
  G.act(m,'shot',AIM+.5,AIM)
  G.sound('gryphon_crank',m,1,nil,24)
  P.later(AIM,function() if not m.dead then G.sound('gryphon_twang',m,1,nil,26) G.burst(m.x,m.y,m.z+20,5,200,180,150,1.2) end end)
  return true
end
for _,id in ipairs{'ballista','ballista_bandit'} do
  if C[id] then C[id].update=shoot end
end
-- Do something after a time in seconds. A journey and a new realm end it.
local waits={}
function P.later(t,fn) waits[#waits+1]={t=t,fn=fn} end

G.on('reset',function() waits,slides,aims,bolt,meet,turn={},{},{},6,35,0 P.quiet,P.fall=nil,nil end)
G.on('update',function(dt)
  for i=#waits,1,-1 do local q=waits[i] q.t=q.t-dt if q.t<=0 then table.remove(waits,i) q.fn() end end
  if #slides>0 then slide(dt) end
  if #aims>0 then follow(dt) end
  local h=G.hero
  local W=h.wings
  if W or P.fall then fallen() end
  if not W then return end
  storm(h,W,dt)
  patrol(h,W,dt)
end)
-- What a new flyer has to know.
G.on('takeoff',function() if not P.quiet and not P.start then hint('first','You fly. '..G.key('b')..' gives a burst, and '..G.key('a')..' strikes with the claws. '..G.key('r2')..' lands when the ring on the ground is green.') end end)
G.on('land',function(h,why) if not why and h.mount and not P.quiet and not P.loan and not P.trial then hint('landed',G.key('r2')..' takes off again. '..G.key('l2')..' ends the ride.') end end)
-- The voice and the wings are ready before the first take-off.
local function warm(h) if h.mount and P.flyer(h) then G.near('gryphon') end end
G.on('ride',warm)
G.on('load',function(h) if next(h.steeds) then G.near('gryphon') end warm(h) end)
end
