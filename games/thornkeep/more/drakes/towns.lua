-- Dragons that come to a place: the Squall Drake that a storm brings to its rock, and the drake that visits a town.
--
-- m.scene is a function that moves a dragon in place of its mind. arrive brings it down in two circles, and depart takes it away.
-- T.storm is the storm that the hero has called: t the seconds that are left, and m the drake.
-- T.visit is the visit to a town: town, kind, s (shadow, down, fight), t the seconds in this state, and x,y the place of the landing.
local T={}
local floor,max,min,abs,sqrt,sin,cos,atan2,pi=math.floor,math.max,math.min,math.abs,math.sqrt,math.sin,math.cos,math.atan2,math.pi
local rnd=math.random
local GOLD,GOOD,BAD='ffda48','9cde66','ff6a7a'
local HIGH,WIDE,PACE,FALL=150,4.6,9.5,1.1  -- The height in pixels, the circle in tiles, the speed on it and the seconds of the landing.
T.STORM,T.DAYS=120,4
local SHADOW,WEAK=8,112     -- The seconds of the shadow, and the health below which a drake does not land.
T.SHADOW,T.WEAK=SHADOW,WEAK
local G,kit,World,X,D,A,F
local function day() return floor((G.clock or 0)/1440) end
local function dist(a,b) return sqrt((a.x-b.x)^2+(a.y-b.y)^2) end

-- The way down and the way up ------------------------------------------------------------------------------
-- A dragon circles two times above x,y and lands there. Its shadow shows the way, and the wind of its wings comes first.
function T.arrive(m,x,y,done)
  local a,round,t,down=rnd()*2*pi,0,0,nil
  m.x,m.y=x+cos(a)*WIDE*2.4,y+sin(a)*WIDE*2.4
  m.x,m.y=max(3,min(D.W-4,m.x)),max(3,min(D.LAND-4,m.y))
  m.z=World.z(m.x,m.y) m.air=HIGH m.alpha=0
  m.target,m.asleep,m.hold=nil,nil,nil
  m.come={x=x,y=y}
  G.sound('wing_large',m)
  m.scene=function(e,dt)
    t=t+dt
    e.moving,e.target,e.wind=.1,nil,nil
    if not down then
      a=a+PACE/WIDE*dt round=round+PACE/WIDE*dt
      local wide=WIDE*(1+1.4*max(0,1-t/1.2))
      local nx,ny=x+cos(a)*wide,y+sin(a)*wide
      local dx,dy=nx-e.x,ny-e.y
      local l=max(.01,sqrt(dx*dx+dy*dy))
      e.fx,e.fy,e.bank=dx/l,dy/l,.8
      e.x,e.y=nx,ny e.z=World.z(nx,ny)
      e.air=max(66,HIGH-(HIGH-66)*round/(4*pi))
      e.alpha=t<.6 and floor(255*t/.6) or nil
      if floor(t/.8)~=floor((t-dt)/.8) then G.sound('wing_large',e,.8) end
      if round>=4*pi then down={x=e.x,y=e.y,air=e.air,t=0} e.bank=nil G.act(e,'land',FALL) end
      return true
    end
    down.t=down.t+dt
    local u=min(1,down.t/FALL)
    e.x,e.y=down.x+(x-down.x)*u,down.y+(y-down.y)*u
    e.z=World.z(e.x,e.y)
    local h=G.hero
    kit.face(e,h.x,h.y)
    e.air=u<1 and down.air*(1-u*u) or nil
    if u<1 then return true end
    e.scene,e.come,e.air,e.hx,e.hy=nil,nil,nil,x,y
    G.burst(x,y,e.z+3,28,206,190,164,3.4,{up=26,life=.5})
    G.shake=min(1,G.shake+.35*max(0,1-dist(e,h)/14))
    G.sound('boom',e)
    G.act(e,'roar',1.5) e.cool,e.ability=1.5,1.6
    e.alert,e.met=12,true
    if done then done(e) end
    return true
  end
end
-- A dragon takes off and is gone.
function T.depart(m,text)
  if m.dead or m.pet then return end
  G.stopDeed(m)
  m.sky,m.asleep,m.hold,m.target,m.angry,m.yield=nil,nil,nil,nil,nil,nil
  m.stun,m.root=0,0
  local t,a,from=0,atan2(m.fy,m.fx),m.air or 0
  G.act(m,'takeoff',1)
  if text then G.say(text,'b4c4ea') end
  m.scene=function(e,dt)
    t=t+dt
    e.moving,e.target,e.wind=.1,nil,nil
    if t<.4 then return true end
    local u=min(1,(t-.4)/3)
    e.air=max(from,HIGH*1.4*u)
    a=a+dt*.5
    local v=11*min(1,(t-.4)/.8)
    e.fx,e.fy=cos(a),sin(a)
    e.x,e.y=max(3,min(D.W-4,e.x+e.fx*v*dt)),max(3,min(D.LAND-4,e.y+e.fy*v*dt))
    e.z=World.z(e.x,e.y)
    e.alpha=u>.7 and floor(255*(1-u)/.3) or nil
    if u>=1 then
      G.drop(e) e.dead=true
      if e.spawner then e.spawner.ready=G.time+300 end
    end
    return true
  end
end
-- Free ground for a landing: the wide body needs room, and the hero needs a way to it.
function T.ground(x,y,least,far)
  local h=G.hero
  for r=least or 0,far or 9,.75 do
    local n=max(1,floor(r*6))
    local o=rnd()*2*pi
    for k=0,n-1 do
      local a=o+k/n*2*pi
      local u,v=x+cos(a)*r,y+sin(a)*r
      if u>4 and v>4 and u<D.W-5 and v<D.LAND-5 and World.build[World.at(u,v)]==0 and World.clear(u,v,.6) and (h.wings or World.way(u,v,h.x,h.y,.26)) then return u,v end
    end
  end
  -- A way around a corner is good too.
  for r=least or 0,far or 9 do for k=0,15 do
    local a=k*pi/8
    local u,v=x+cos(a)*r,y+sin(a)*r
    if u>4 and v>4 and u<D.W-5 and v<D.LAND-5 and World.build[World.at(u,v)]==0 and World.clear(u,v,.6) then return u,v end
  end end
end

-- The rock of the Squall Drake -----------------------------------------------------------------------------------
local wire
local natural=0            -- 1 when this storm had its drake.
T.wire=function() return wire end
function T.called() return (G.hero.flags.drakes_wire or -1)==day() end
-- Pull the wire. A storm of 120 seconds comes, and the drake comes with it. Return false and tell the reason when nothing can come.
function T.call()
  local h=G.hero
  if h.y>=D.LAND then return false end
  if T.called() then G.say('The wire is warm and quiet. It needs a night.',BAD) G.sound('deny') return false end
  if T.storm then return false end
  h.flags.drakes_wire=day()
  h.flags.drakes_perch=true
  local w=G.weather
  w.kind,w.t='storm',T.STORM
  T.storm={t=T.STORM,wait=7}
  G.flash=max(G.flash,.12) G.sound('thunder') G.sound('drakes_wire',nil,1)
  G.shake=min(1,G.shake+.2)
  G.say('The wire sings. The sky over Copper Pass goes dark.','b4c4ea')
  F.hint('wire','The storm lasts 120 seconds. Something lives in it, and it knows this wire.')
  return true
end
-- Bring the drake: to a hero on the ground it comes down, and to a hero in the air it comes from the side.
local function send()
  local h,s=G.hero,T.storm
  local m
  if h.wings and G.aloft(h) then
    local a=atan2(h.fy,h.fx)+pi*.8
    m=G.spawn('squall_drake',kit.clamp(h.x+cos(a)*13,4,D.W-5),kit.clamp(h.y+sin(a)*13,4,D.LAND-5),{target=h,alert=60})
    local k=A.lift(m)
    k.alt,k.s,k.wait=h.wings.alt+14,'chase',2.2
    A.climb(m,0,k.alt)
  else
    local x,y=T.ground(h.x,h.y,5,10)
    if not x then return false end
    m=G.spawn('squall_drake',x,y,{})
    T.arrive(m,x,y,function(e) e.target,e.alert=G.hero,30 end)
  end
  s.m=m
  G.voice(m,'call',1,true)
  G.say('A Squall Drake comes out of the clouds.','b4c4ea')
  return true
end
local function stepStorm(dt)
  local s,h,w=T.storm,G.hero,G.weather
  s.t=s.t-dt
  local m=s.m
  if m and m.gone and not (m.dead or m.pet) then T.storm,natural=nil,1 return end
  if not m then
    s.wait=s.wait-dt
    if s.wait<=0 and not h.shade then if not send() then s.wait=1.5 end end
  end
  local fell=m and (m.dead or m.pet)
  local over=s.t<=0 or fell or h.y>=D.LAND or h.shade or m and dist(m,h)>45
  -- A drake that kneels waits for the answer of the hero.
  if m and m.yield and s.t<=1 then s.t=1 over=false end
  if m and m.leaves and not fell then over=true end
  if not over then if w.kind=='storm' then w.t=max(w.t,3) end return end
  T.storm,natural=nil,1
  if w.kind=='storm' then w.t=min(w.t,2) end
  if m and not fell then T.depart(m,s.t<=0 and 'The storm goes, and the drake goes with it.' or nil)
  elseif m then G.say(m.dead and 'The storm breaks. The rock above Copper Pass is empty.' or 'The storm breaks. The drake looks at it, and stays with you.','b4c4ea') end
end
-- A storm of nature can bring the drake too, when the hero is close to the rock.
local function wild(dt)
  local h,w=G.hero,G.weather
  if not wire or T.storm or h.y>=D.LAND or h.shade then return end
  if w.kind~='storm' then natural=0 return end
  if natural==1 or not (w.show=='rain' and w.power>1.3) or dist(wire,h)>34 then return end
  natural=1
  if rnd()<.5 then T.storm={t=T.STORM,wait=2} end
end

-- The visit to a town ---------------------------------------------------------------------------------------------
-- What comes to each town. The towns of the elves, of the dwarfs and of the far isles have other troubles.
T.kinds={Rowanmere='drake',Copperholt='drake',Fenwatch='bog_drake',Whitepike='frost_drake',Cinderford='drake',Alderglen='marsh_wyvern',Saltmarket='drake',Gullhaven='marsh_wyvern'}
T.shouts={'A shadow! Look up!','Inside! Get inside!','Wings over the roofs!','It turns. It turns around!','Bows! Where are the bows?'}
T.fights={'Hold the square!','Aim for the wings!','Stay away from its tail!','When it lands, strike!'}
local function here()
  local h=G.hero
  local r=World.region[World.at(h.x,h.y)]
  if r<=100 or r>200 then return end
  local t=World.places.towns[r-100]
  return t and T.kinds[t.name] and t or nil
end
function T.visitTown(t,force)
  local h=G.hero
  local kind=T.kinds[t.name]
  if not kind or T.visit or G.raidOn then return false end
  local x,y=T.ground(h.x,h.y,5,11)
  if not x and not force then return false end
  h.flags.drakes_town=G.clock
  T.visit={town=t,kind=kind,s='shadow',t=0,x=x or t.x,y=y or t.y,a=rnd()*2*pi,talk=0,land=x and (h.max>=WEAK or force) and true or false}
  G.sound('horn') G.sound('wing_large',nil,.7)
  G.say('A shadow goes over '..t.name..'.','ffb46a')
  return true
end
-- One person shouts at a time. Two people who are close together do not shout at the same time, because their words would cover each other.
-- A line is up to 110 pixels wide. Near the top of the screen, the words move down, so the height is 70 pixels.
local function covers(a,b) return abs((a.x-a.y)-(b.x-b.y))*16<120 and abs((a.x+a.y)-(b.x+b.y))*8<70 end
T.covers=covers
local turn=0
local function shout(list)
  local h,free=G.hero,{}
  for _,m in ipairs(G.mobs) do
    if m.npc and not m.dead and (m.wordsT or 0)<=0 and dist(m,h)<12 then
      local ok=true
      for _,o in ipairs(G.mobs) do if o~=m and (o.wordsT or 0)>0 and covers(m,o) then ok=false break end end
      if ok then free[#free+1]=m end
    end
  end
  if #free==0 then return end
  turn=turn+1
  kit.speak(free[rnd(#free)],list[turn%#list+1])
end
T.shout=shout
local function pay(v)
  local h,m=G.hero,v.m
  local c=X.creatures[v.kind]
  if m.pet then G.say(v.town.name..' sees you beside the drake, and nobody says a word for a while.',GOLD) return end
  if m.tagged then
    local gold=140+floor(min(400,h.fame*.25))
    h.gold,h.fame,h.honour=h.gold+gold,h.fame+16,h.honour+12
    h.flags.drakes_saved=(h.flags.drakes_saved or 0)+1
    G.sound('coin') G.sound('rank')
    G.say('The '..c.name..' is dead. '..v.town.name..' pays you '..gold..' gold.',GOLD)
  else G.say('The guards of '..v.town.name..' have killed the '..c.name..'.') end
  shout{'It is dead! It is dead!','Somebody bring the good barrel!','I never saw one so close.'}
end
local function stepVisit(dt)
  local v,h=T.visit,G.hero
  v.t=v.t+dt
  v.talk=v.talk-dt
  G.chatT=max(G.chatT or 0,3)  -- The people do not chat during a visit.
  local away=dist(v.town,h)>v.town.r+26 or h.y>=D.LAND
  if v.s=='shadow' then
    -- The shadow goes around the square two times. show.lua draws it.
    v.a=v.a+dt*1.5
    if v.talk<=0 then v.talk=1.7 shout(T.shouts) G.sound('wing_large',nil,.5) end
    if away or h.shade then T.visit=nil return end
    if v.t>=SHADOW then
      if not v.land then
        T.visit=nil
        h.fame=h.fame+1
        G.say('The shadow goes on over the hills. '..v.town.name..' breathes again.','b4c4ea')
        F.hint('shadow','A dragon is no fight for you yet. Train, and wear good armour, before you stand below that shadow.')
        return
      end
      local x,y=T.ground(h.x,h.y,5,11)
      if not x then x,y=v.x,v.y end
      v.s,v.t,v.x,v.y='down',0,x,y
      v.m=G.spawn(v.kind,x,y,{})
      v.m.visitor=true
      T.arrive(v.m,x,y,function(e) if T.visit==v then v.s,v.t='fight',0 end e.target,e.alert=G.hero,30 end)
      G.voice(v.m,'call',1,true)
      G.say('A '..X.creatures[v.kind].name..' lands in '..v.town.name..'. The guards run to it.','ff8a4a')
    end
    return
  end
  local m=v.m
  if m.dead or m.pet then pay(v) T.visit=nil return end
  if m.gone then T.visit=nil return end
  if v.talk<=0 then v.talk=2.2 shout(T.fights) end
  -- A drake that kneels on its way down has no landing of its own.
  if v.s=='down' and not m.scene then v.s,v.t='fight',0 end
  if v.s=='fight' and (m.leaves or v.t>150 and not m.yield or away or h.shade) then
    if not m.leaves then T.depart(m,'The '..m.name..' has had enough of '..v.town.name..'.') end
    T.visit=nil
  end
end
-- The first visit comes after some fame, and the next one not before 4 days of the game are over.
local askT=0
local function ask(dt)
  askT=askT-dt
  if askT>0 then return end
  askT=5
  local h=G.hero
  if T.visit or T.storm or G.raidOn or h.shade or h.wings or h.boat or h.y>=D.LAND or h.fame<45 or h.hp<h.max*.6 or G.inside()>0 then return end
  local last=h.flags.drakes_town
  if last and G.clock-last<T.DAYS*1440 then return end
  if rnd()>.035 then return end
  local t=here()
  if t then T.visitTown(t) end
end

function T.game(g,k,air,f)
  G,kit,A,F=g,k,air,f
  World,X,D=require 'world',require 'data',require 'defs'
  wire=(World.places.drakes or {}).wire
  local nest=A.nestAt.storm
  G.on('reset',function() T.storm,T.visit,natural,askT=nil,nil,0,20 end)
  G.on('update',function(dt)
    if T.storm then stepStorm(dt) else wild(dt) end
    if T.visit then stepVisit(dt) else ask(dt) end
    return T.storm~=nil or T.visit~=nil
  end,0.1)
  G.on('focus',function(h,offer)
    if not wire or h.shade or h.mount and h.wings then return end
    local d=dist(wire,h)
    if d<2.1 then offer(d-1.5,wire.x,wire.y,{kind='drakes_wire',label='Pull the wire',x=wire.x,y=wire.y,name='Copper wire'}) end
    if nest then
      local x,y=nest.x-1.5,nest.y-1.5
      local e=sqrt((x-h.x)^2+(y-h.y)^2)
      if e<2 then offer(e-1,x,y,{kind='drakes_wire',label='Pull the wire',x=x,y=y,name='The dead tree'}) end
    end
  end)
end
return T
