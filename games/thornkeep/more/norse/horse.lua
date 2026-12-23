-- The water horse. A calm grey horse stands at a still lake, and its mane drips on a dry day.
-- A hero who mounts it cannot get off, and it runs into the lake. In 3 seconds he can say its name, when he knows it.
-- Then it serves for one day as a mount that swims. Without the name, it pulls him under and comes back in its true form.
local C=require 'more.norse.core'
local H={}
local floor,ceil,min,max,sqrt,cos,sin=math.floor,math.ceil,math.min,math.max,math.sqrt,math.cos,math.sin
local rnd=math.random
local COUNT,PULL=3,1.5         -- The seconds to say the name, and the seconds below the water.
local DAY=1440                 -- The minutes of its service and of its rest.
local COST=.5                  -- The part of the full health that the lake takes.
local NAME='Kelda'
H.COUNT,H.DAY,H.COST,H.NAME=COUNT,DAY,COST,NAME
local G,X,World,walk
local ride                     -- The wild ride: mode is bolt or drag, t is the time, and lake is the row of the lake.
local swims                    -- The body that can go over land and over water in this step.
local mounted=false            -- The hero sits on a water horse that serves him.
local servant,back=nil,0       -- The horse beside the hero, and the time until it comes back to him.
local drops,spray={up=6,life=.7,fall=90,size=1},{up=70,life=.8,fall=150}
local steed                    -- The row in X.mounts.
local function wet(x,y) return World.block[World.at(x,y)]>=2 end
function H.riding() return ride end
function H.serves() return (C.flag 'serve' or 0)>G.clock end
function H.on() return mounted end
function H.servant() return servant end
local function lake(x,y)
  local best,far
  for _,q in ipairs(C.P.lakes) do local d=(q.x-x)^2+(q.y-y)^2 if not far or d<far then best,far=q,d end end
  return best,far
end

-- On land and on water --------------------------------------------------------------------
-- A tile is open when it is free ground or water. A thing that stands there closes it.
local function open(x,y)
  local r=.26
  for k=0,3 do
    local i=World.at(x+(k%2*2-1)*r,y+(floor(k/2)*2-1)*r)
    if World.block[i]==1 then return false end
  end
  return x>2 and y>2 and x<require('defs').W-2 and y<C.LAND-2
end
local function swim(e,dx,dy)
  local x,y=e.x,e.y
  local ox,oy=x,y
  if not open(x,y) then return nil end
  if open(x+dx,y) then x=x+dx end
  if open(x,y+dy) then y=y+dy end
  e.x,e.y=x,y
  return (x-ox)^2+(y-oy)^2>1e-7
end

-- The wild ride --------------------------------------------------------------------------------
local function seat(h)
  h.mount,h.mountPet=steed.index,nil
  h.sneak,h.gather,h.fishing,h.rollX,h.rollT,h.run,h.dash,h.casting,h.swingT=nil,nil,nil,nil,nil,0,nil,nil,nil
  h.vx,h.vy,h.pace=0,0,0
  h.openX,h.openY,h.dreadT,h.seat=nil,nil,.3,nil
  h.dirty=true
  G.act(h,'mount',.45,nil,{move=true})
  G.sound('mount') G.focusT=0
end
local function leave(h)
  h.mount,h.mountPet,h.seat,h.dash,h.run,h.vx,h.vy,h.pace=nil,nil,nil,nil,nil,nil,nil,nil
  h.hop,h.root,h.goal,h.openX,h.openY,h.air,h.extra,h.hold,h.pose=nil,0,nil,nil,nil,nil,nil,nil,0
  h.dirty=true
end
local function mount(f)
  local m,h=f.mob,G.hero
  if m.dead or h.mount or h.shade or h.boat then return end
  local q=lake(m.x,m.y)
  G.drop(m) m.dead=true
  h.x,h.y=m.x,m.y h.z=World.z(h.x,h.y)
  h.fx,h.fy=m.fx,m.fy
  seat(h)
  mounted=false
  -- The way: a run along the shore and then into the middle of the lake. The speed brings it there in 3 seconds.
  local run={{q.turn[1]+.5,q.turn[2]+.5},{q.x+.5,q.y+.5}}
  local far,x,y=0,h.x,h.y
  for _,p in ipairs(run) do far=far+sqrt((p[1]-x)^2+(p[2]-y)^2) x,y=p[1],p[2] end
  ride={mode='bolt',t=COUNT,lake=q,run=run,at=1,speed=max(4,far/COUNT)}
  G.voice(m,'call',1,true) G.sound('norse_mane',h)
  G.say('Its mane closes around your hands. You cannot get off.',C.BAD)
  if G.knowsName 'water_horse' then G.say('Say its name.',C.GOLD) else G.say('It runs for the water, and you do not know its name.','ffb46a') end
  G.focusT=0
end
function H.sayName()
  local h=G.hero
  if not ride or ride.mode~='bolt' then return false end
  if not G.knowsName 'water_horse' then
    if (ride.tried or -9)<G.time-1 then ride.tried=G.time G.speak(h,'Stop! Whoa! Horse!') G.sound('deny') end
    return false
  end
  ride=nil mounted=true C.set('saddle',true)
  C.set('serve',floor(G.clock+DAY)) C.set('warned',nil)
  h.vx,h.vy,h.pace=0,0,0
  G.speak(h,NAME..'!')
  G.act(h,'rear',1.1,nil,{move=true})
  G.sound('triumph') G.voice({x=h.x,y=h.y,def=X.creatures.norse_horse},'call',1,true)
  G.burst(h.x,h.y,h.z+20,26,170,214,240,2.4,spray)
  G.say(NAME..' stands still. It carries you for one day, on land and over water.',C.GOLD)
  if C.once('horse_tamed') then h.fame=h.fame+15 end
  G.focusT=0
  return true
end
local function drown(h)
  local q=ride.lake
  ride=nil
  local x,y=World.shore(q.x+.5,q.y+.5)
  if q.shore then local a,b,ok=G.place(q.shore[1]+.5,q.shore[2]+.5) if ok then x,y=a,b end end
  leave(h)
  h.x,h.y=x or h.x,y or h.y h.z=World.z(h.x,h.y)
  G.jump=true
  C.set('horse_rest',floor(G.clock+DAY)) C.set('horse_drowned',true)
  G.act(h,'thrown',.9,nil,{move=true})
  h.stun=.7
  G.burst(h.x,h.y,h.z+8,24,170,214,240,2.4,spray) G.sound('splash')
  G.hurt(h,h.max*COST,nil,{pure=true})
  if h.shade then return end
  G.say('The lake lets you go. Next time you need its name.',C.BAD)
  -- It comes up in its true form, between the hero and the middle of the lake.
  local u,v,ok=G.place(q.deep[1]+.5,q.deep[2]+.5,.5,true)
  if ok then
    local m=G.spawn('norse_horse_true',u,v,{target=h,alert=20})
    G.burst(u,v,m.z+6,30,170,214,240,3,spray)
    G.act(m,'roar',1)
  end
end
-- One step of the wild ride. The hero steers nothing.
local function bolt(h,dt)
  local r=ride
  r.t=r.t-dt
  h.hold,h.root,h.want,h.swingT=nil,0,nil,nil
  if r.mode=='bolt' then
    local left=r.speed*dt
    while left>1e-6 do
      local p=r.run[r.at]
      if not p then break end
      local dx,dy=p[1]-h.x,p[2]-h.y
      local d=sqrt(dx*dx+dy*dy)
      if d<=left then h.x,h.y,left,r.at=p[1],p[2],left-d,r.at+1
      else
        h.x,h.y=h.x+dx/d*left,h.y+dy/d*left left=0
        local k=min(1,dt*9)
        h.fx,h.fy=h.fx+(dx/d-h.fx)*k,h.fy+(dy/d-h.fy)*k
        local l=max(.01,sqrt(h.fx*h.fx+h.fy*h.fy)) h.fx,h.fy=h.fx/l,h.fy/l
      end
    end
    h.pace=r.speed
    h.step=(h.step or 0)+r.speed*dt if h.step>1.05 then h.step=0 end
    if rnd()<dt*30 then G.burst(h.x-h.fx*.5,h.y-h.fy*.5,World.z(h.x,h.y)+4,2,wet(h.x,h.y) and 190 or 198,wet(h.x,h.y) and 224 or 180,wet(h.x,h.y) and 244 or 150,1.6,wet(h.x,h.y) and spray or nil) end
    if r.t<=0 then
      r.mode,r.t='drag',PULL
      h.pace=0
      G.act(h,'drag',PULL) G.sound('norse_under',h) G.shake=.5
      G.burst(h.x,h.y,World.z(h.x,h.y)+4,34,180,220,244,3,spray)
      G.say('It goes under, and you go with it.',C.BAD)
    end
  else
    if rnd()<dt*20 then G.burst(h.x+rnd()-.5,h.y+rnd()-.5,World.z(h.x,h.y)+2,1,220,240,250,.7,spray) end
    if r.t<.4 then G.fade=max(G.fade,1-r.t/.4) end
    if r.t<=0 then G.fade=1 return drown(h) end
  end
end
-- The depth of the legs. The figure of the horse sinks into the water by h.extra.
local function depth(h,dt)
  local deep=wet(h.x,h.y)
  local v=h.extra or 0
  v=deep and min(1,v+dt*3) or max(0,v-dt*4)
  -- The lake pulls the horse and its rider down. At the value 3, both are out of sight.
  if ride and ride.mode=='drag' then local u=max(0,min(1,(PULL-ride.t-.3)/.8)) v=1+2*u*u*(3-2*u) end
  if v~=(h.extra or 0) then h.extra=v>0 and v or nil end
  if ride and ride.mode=='drag' then h.hold='swim' else h.hold=deep and v>.4 and 'swim' or nil end
  -- The rules of the ships put a hero on the water into a boat, unless he is in the air. A swimmer passes in the same way.
  h.air=deep and 0 or nil
  return deep
end

-- The horse beside the hero -----------------------------------------------------------------------
local function serve(x,y)
  local m=G.spawn('norse_horse',x,y,{side='ally',follow=true,fighter=true,name=NAME})
  m.norse={serves=true}
  servant=m
  return m
end
local function depart(m,text)
  C.set('serve',nil) C.set('horse_rest',floor(G.clock+DAY))
  if m then m.follow,m.norse=nil,{} m.leaves=true G.voice(m,'call',1,true) end
  servant=nil
  if text then G.say(text,'9ad0ff') end
end
local function mountServant(m)
  local h=G.hero
  if h.mount or h.shade or h.boat then return end
  h.x,h.y=m.x,m.y h.z=World.z(h.x,h.y) h.fx,h.fy=m.fx,m.fy
  G.drop(m) m.dead=true
  servant,mounted=nil,true C.set('saddle',true)
  seat(h)
end
H.mountServant=mountServant
local function drip(m,dt)
  -- The mane drips. The ground below it is wet, also in the sun.
  m.dripT=(m.dripT or 0)-dt
  if m.dripT<=0 then
    m.dripT=.16+rnd()*.22
    G.burst(m.x+m.fx*.4+rnd()*.2-.1,m.y+m.fy*.4+rnd()*.2-.1,m.z+22,1,150,206,240,.2,drops)
  end
end
function H.update(m,dt)
  drip(m,dt)
  local q=m.norse
  if q and q.serves then
    local h=G.hero
    if q.comes then
      local d=G.dist(m,h)
      q.comes=q.comes-dt
      if h.mount or h.shade then q.comes=nil return end
      if d<1.5 or q.comes<=0 then
        if q.comes<=0 then m.x,m.y=h.x,h.y end
        q.comes=nil mountServant(m) return true
      end
      walk(m,h.x-m.x,h.y-m.y,9,dt)
      return true
    end
    return
  end
  -- A blow makes the lie end at once. Close to a lake, it goes back into the water and shows its true form.
  local l,far=lake(m.x,m.y)
  if m.angry and not m.leaves and far<900 then
    local u,v,ok=G.place(l.deep[1]+.5,l.deep[2]+.5,.5,true)
    G.burst(m.x,m.y,m.z+12,30,170,214,240,3,spray) G.sound('splash',m)
    C.set('horse_rest',floor(G.clock+DAY))
    G.drop(m) m.dead=true
    if ok then local e=G.spawn('norse_horse_true',u,v,{target=m.angry,alert=20}) G.act(e,'roar',1) G.say('That was no horse.',C.BAD) end
    return true
  end
  if (m.pose or 0)<=0 and not m.wx then
    q=q or {} m.norse=q
    q.t=(q.t or rnd()*3)-dt
    if q.t<=0 then
      q.t=4+rnd()*5
      local h=G.hero
      -- It offers its back to a hero who comes close.
      if C.far(m,h)<20 and not h.shade then G.face(m,h.x,h.y) G.act(m,'offer',2) G.voice(m,'call',.4) else G.act(m,rnd()<.5 and 'graze' or 'shake',2) end
    end
  end
end
function H.data(X,kit)
  local mob=kit.mob
  mob('norse_horse','Grey Horse',240,14,24,6,5,1.3,1.7,6,0,'calm',{look='water_horse',size=3,xp=8,voice='horse',step='hoof',regen=1.2,update=H.update,deeds={
    {id='kick',act='heavy',form='circle',from='ahead',r=1.2,kind='water',time=1.05,rest=.5,wait=5,far=2.2,dmg=1.6,push=1}}})
  mob('norse_horse_true','Water Horse',280,16,27,6,4.6,1.4,2.2,12,0,'foe',{look='water_horse_true_lake',size=3,swim=true,xp=96,voice='horse',pitch=.7,light={176,232,214,26},drops={{'pearl',1,2},{'sapphire',1,1,.5}},gear=.4,deeds={
    -- The mark lies on the shore, so the hero sees how far its teeth reach.
    {id='drag',act='drag',form='line',r=4.6,half=.55,kind='water',time=1.05,rest=.8,wait=5,far=4.8,dmg=1.5,push=0,hit={pull=2.6}},
    {id='wave',act='stomp',form='ring',r=5,r0=1.4,kind='water',time=1.25,rest=.8,wait=7,far=5,dmg=1.2,push=1.6},
    {id='spit',act='roar',form='circle',from='target',r=1.2,kind='water',cast='bolt_frost',track=true,time=1.2,rest=.6,wait=6,near=3.4,far=9,dmg=1.1}}})
  steed={id='water_horse',mob='norse_horse',name='Grey Horse',speed=1.75,step='hoof',swims=true,brave=true,quiet=true,gift='It swims. It serves for one day.',
    from='A grey horse with a wet mane stands at a still lake. It obeys its name.',
    button=function(h)
      if ride then if (ride.told or -9)<G.time-1.2 then ride.told=G.time G.say('The mane holds your hands.',C.BAD) G.sound('deny') end return true end
      if wet(h.x,h.y) then G.say('You are on the water. Ride to the shore first.',C.BAD) G.sound('deny') return true end
      return false
    end}
  X.mounts[#X.mounts+1]=steed
  steed.index=#X.mounts
  X.creatures.norse_horse.ride=steed.index
end
function H.game(g,kit)
  G,X,World,walk=g,C.X,C.World,kit.walk
  G.gates.norse_lake=function() return not H.serves() and (C.flag 'horse_rest' or 0)<=G.clock and not ride end
  -- The last wrapper of World.move, so that it sees each step of the rider first.
  local move,step,throw,call=World.move,G.rideStep,G.throwRider,G.ride
  function World.move(e,dx,dy,r,boat)
    if e==swims then local ok=swim(e,dx,dy) if ok~=nil then return ok end end
    return move(e,dx,dy,r,boat)
  end
  function G.rideStep(h,row,wx,wy,speed,dt)
    if row~=steed then return step(h,row,wx,wy,speed,dt) end
    if ride then bolt(h,dt) if h.mount then depth(h,dt) end return end
    swims=h
    if wet(h.x,h.y) then speed=speed*.72 end
    step(h,row,wx,wy,speed,dt)
    swims=nil
    if h.mount then
      local deep=depth(h,dt)
      steed.step=deep and 'norse_swim' or 'hoof'
      if deep and (h.pace or 0)>1 and rnd()<dt*12 then G.burst(h.x-h.fx*.6,h.y-h.fy*.6,World.z(h.x,h.y)+2,2,190,224,244,1,spray) end
    end
  end
  -- Nothing throws a rider whose hands are in the mane, and nobody falls from it on the water.
  function G.throwRider(dx,dy,always)
    local h=G.hero
    if h.mount==steed.index and (ride or wet(h.x,h.y)) then return false end
    return throw(dx,dy,always)
  end
  -- Button R2 calls the horse of the lake while it serves.
  function G.ride(m)
    local h=G.hero
    if not h.mount and not m and servant and not servant.dead and not servant.gone and not (h.shade or h.boat or h.ship or h.fling) and World.build[World.at(h.x,h.y)]==0 then
      servant.norse.comes=2.6
      if (h.pose or 0)<=0 and not h.swingT then G.act(h,'whistle',.6,nil,{move=true}) end
      G.sound('whistle')
      return
    end
    return call(m)
  end
  G.on('dismount',function(h,p,why)
    -- A rider who dies on the water lies at the shore, because nobody can search the deep water. The time of the horse goes on.
    if why=='death' and (ride or mounted) and wet(h.x,h.y) then
      local x,y=World.shore(h.x,h.y)
      if ride then local q=ride.lake.shore x,y=q[1]+.5,q[2]+.5 end
      if x then h.x,h.y=x,y h.z=World.z(x,y) G.jump=true end
    end
    if not mounted then return end
    mounted=false C.set('saddle',nil)
    h.air,h.extra,h.hold=nil,nil,nil
    if why=='death' or not H.serves() or h.y>=C.LAND then back=3 return end
    local x,y=h.x,h.y
    if wet(x,y) then x,y=World.shore(x,y) end
    if x then serve(G.place(x+.6,y+.6)) end
  end)
  G.on('kill',function(m)
    if m==servant then servant=nil C.set('serve',nil) C.set('horse_rest',floor(G.clock+DAY*2)) G.say(NAME..' falls apart into clear water. The lake makes a new one.','9ad0ff') end
    if m.mob=='norse_horse_true' then C.set('horse_rest',floor(G.clock+DAY*3)) C.once('horse_slain','The lake is only a lake for some days.',C.GOLD) end
  end)
  G.on('update',function(dt)
    local h=G.hero
    -- The ships had their look at the hero in this frame. Now the other rules see him on his mount again.
    if h.air==0 then h.air=nil end
    if (ride or mounted) and h.mount~=steed.index then ride,mounted=nil,false C.set('saddle',nil) if h.hold=='swim' then h.hold=nil end h.extra=nil end
    if mounted or servant then
      local left=(C.flag 'serve' or 0)-G.clock
      if left<90 and not C.flag 'warned' then C.set('warned',true) G.say(NAME..' looks to the water. Its day is almost over.','ffb46a') end
      if left<=0 then
        if servant then depart(servant,NAME..' shakes its mane and walks back to its lake.')
        elseif not wet(h.x,h.y) then
          local x,y=h.x,h.y
          mounted=false C.set('saddle',nil)
          G.getOff('leave')
          local m=G.spawn('norse_horse',x,y,{side='calm'}) m.norse={}
          depart(m,'The mane opens. '..NAME..' walks back to its lake.')
        end
      end
    end
    if servant and (servant.dead or servant.gone) then servant=nil end
    -- After a journey or a load, it waits beside the hero again.
    if not mounted and not servant and not ride and H.serves() then
      back=back-dt
      if back<=0 then
        back=2
        if h.y<C.LAND and not (h.shade or h.boat or h.ship or h.mount) and World.build[World.at(h.x,h.y)]==0 then serve(G.place(h.x+1.2,h.y+1.2)) end
      end
    end
  end)
  local function fresh() ride,mounted,servant,back,swims=nil,false,nil,1,nil steed.step='hoof' end
  G.on('new',fresh)
  G.on('load',function(h)
    fresh()
    h.extra=nil if h.hold=='swim' then h.hold=nil end
    -- This mount is no pet, so the save does not know it. The flag of the saddle puts the hero back on it.
    if h.mount==steed.index then h.mount=nil end
    if C.flag 'saddle' and H.serves() and not (h.shade or h.boat) then h.mount,h.mountPet,mounted=steed.index,nil,true else C.set('saddle',nil) end
  end)
  -- The save must not hold a hero on the wild ride. He stands at the shore again.
  G.on('save',function(s,h)
    if ride then s.hero.mount=nil local q=ride.lake.shore s.hero.x,s.hero.y=q[1]+.5,q[2]+.5 end
  end)
end
function H.deeds()
  local button=G.button
  function G.button(b,h)
    if ride and h.mount==steed.index then
      if b=='a' then H.sayName() return true end
      if b=='r2' or b=='b' then steed.button(h) return true end
      return b~='start' and b~='back'
    end
    return button and button(b,h) or false
  end
  -- The prompt has no place on the ground, so no cursor lies there.
  local prompt={kind='norse',label='Say its name',run=function() H.sayName() end,soon=function() return true end}
  local find=G.findFocus
  function G.findFocus()
    if ride then
      G.focus=nil
      if ride.mode=='bolt' and G.knowsName 'water_horse' then G.focus=prompt end
      return
    end
    return find()
  end
  G.on('focus',function(h,offer)
    if h.shade or h.mount then return end
    for i=1,#G.mobs do
      local m=G.mobs[i]
      if m.mob=='norse_horse' and not m.dead and not m.leaves and not m.angry then
        local d=G.dist(m,h)
        if d<2.3 then offer(d-.4,m.x,m.y,{kind='norse',label='Mount',run=(m.norse and m.norse.serves) and function(f) mountServant(f.mob) end or mount,mob=m,x=m.x,y=m.y,name=m.name}) end
      end
    end
  end)
end
return H
