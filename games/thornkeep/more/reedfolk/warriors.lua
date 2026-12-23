-- The warriors of the Ashkai.
--   The hunter    throws his spear along a line and pulls it back on its cord. Between the two he has only his hands.
--   The scout     hides in the reeds and blows darts. The first dart makes slow, and the second one brings sleep.
--   The singer    sings until somebody breaks the song. Each warrior in the ring heals and is faster.
--   The rider     sits on a ridge lizard that stamps on the ground. A throwing rope pulls him down.
local C=require 'more.reedfolk.core'
local goods=require 'more.reedfolk.goods'
local T=require 'more.reedfolk.trust'
local W={songs={}}
local floor,min,max,sqrt,sin,cos=math.floor,math.min,math.max,math.sqrt,math.sin,math.cos
local rnd=math.random
local G,World,X,walk,face,speak
local SONG,RING=7,6.5
W.RING=RING
W.catches=1.15                 -- The seconds between the throw of a spear and its way back.

-- The hunter -----------------------------------------------------------------------------------
local function look(m,name) local l=G.look(name) if l then m.look=l end end
-- The spear flies after the blow of the mark. The mark did the harm, so the spear is only a picture.
local function thrown(m,t,row)
  local s=goods.throw(m,m.fx,m.fy,{far=row.r-.4,speed=26,dmg=0})
  m.reedspear=s
  look(m,m.def.bare)
  if G.hero==t and C.once 'saw_throw' then G.say('The hunter has no spear in his hand now. It comes back on its cord along the same line.',C.GOLD) end
end
local function home(m) if m.reedspear then m.reedspear.gone=true end m.reedspear,m.reedpull=nil,nil look(m,m.def.look) end
local function cord(m,dt)
  local s=m.reedspear
  if not s then return end
  if m.dead or s.gone or not s.stuck then return end
  if (m.stun or 0)>0 then return end
  if not m.reedpull and s.t>W.catches then
    local dx,dy=m.x-s.x,m.y-s.y
    local d=max(.01,sqrt(dx*dx+dy*dy))
    if d>13 then home(m) return end
    m.reedpull=.7
    m.reedmark=G.mark('line',s.x,s.y,{r=d,half=.42,dx=dx/d,dy=dy/d,time=.7,dmg=(m.def.lo+m.def.hi)*.3,source=m,kind='slam',shape=false,hit={push=.6}})
    s.back={m,d}
    G.act(m,'raise',.7,.6) G.sound('reed_rope',m)
  elseif m.reedpull then
    m.reedpull=m.reedpull-dt
    if m.reedpull<=.16 then local u=min(1,1-m.reedpull/.16) s.x,s.y=s.x+(m.x-s.x)*u*.5,s.y+(m.y-s.y)*u*.5 s.lift=12*u end
    if m.reedpull<=0 then home(m) end
  end
end
local function hunter(m,dt)
  cord(m,dt)
  return T.step(m,dt)
end
local has=function(m) return m.reedspear==nil end
local throwrow={id='throw',act='throw',form='line',r=7.6,half=.42,time=1,rest=.45,wait=5,near=2.2,far=7.4,dmg=1.35,shape=false,hit={push=.5},can=has,land=thrown}
local hunts={throwrow,
  {id='thrust',act='heavy',form='line',r=3.1,half=.5,time=.9,rest=.5,wait=4,far=2.6,dmg=1.5,push=.7,shape=false,can=has},
  {id='sweep',act='sweep',form='cone',r=2.5,half=1.2,time=1.05,rest=.4,wait=6,far=2.2,dmg=1.1,cut=1,shape=false,can=has}}

-- The scout ------------------------------------------------------------------------------------------
local covers={reeds=true,tallgrass=true,mangrove=true,fern=true,tallreeds=true,lanternbloom=true}
local function cover(x,y) for v=-1,1 do for u=-1,1 do local n=World.name(World.at(x+u,y+v)) if n and covers[n] then return true end end end return false end
W.cover=cover
local function nearest(m,r)
  local best,bx,by=1e9
  local h=G.hero
  for v=-r,r do for u=-r,r do
    local x,y=floor(m.x)+u,floor(m.y)+v
    local n=World.name(y*C.D.W+x)
    if n and covers[n] then
      local d=u*u+v*v
      -- The next place lies away from his foe.
      local t=m.target or h
      if (x-t.x)^2+(y-t.y)^2>12 and d>2 and d<best then local a,b=G.place(x+.5,y+.5) if (a-x-.5)^2+(b-y-.5)^2<3 then best,bx,by=d,a,b end end
    end
  end end
  return bx,by
end
-- Two darts in 8 seconds bring sleep. The hero gets a roll between them.
function W.dart(t)
  if t==G.hero then
    if (t.roll or 0)>0 or t.shade then return end
    local n=(W.dartT or 0)>G.time and 2 or 1
    W.dartT=G.time+8
    if n==1 then t.slow=max(t.slow or 0,2.2) G.word(t,'Drowsy','c8a8ff') C.once('saw_dart','The dart makes you slow. A second one brings sleep. Roll out of its line.',C.GOLD)
    else W.dartT=0 W.napT=G.time+1.7 t.stun=max(t.stun or 0,1.7) G.word(t,'Sleep','c8a8ff') G.sound('reed_sleep') end
  elseif t.def then
    t.darts=(t.dartT or 0)>G.time and (t.darts or 0)+1 or 1
    t.dartT=G.time+8 t.slow=max(t.slow or 0,3)
    if t.darts>=2 and (t.def.size or 2)<4 and not t.boss then goods.sleep(t,2.6) t.darts=0 end
  end
end
local function puff(m,t,row)
  local s=goods.throw(m,m.fx,m.fy,{far=row.r-.4,speed=24,dmg=0})
  s.dart=true
  local h=G.hero
  for i=0,#G.mobs do
    local e=i==0 and h or G.mobs[i]
    if e and not e.dead and G.hostile(m,e) then
      local dx,dy=e.x-m.x,e.y-m.y
      local p=dx*m.fx+dy*m.fy
      if p>0 and p<row.r and math.abs(dx*m.fy-dy*m.fx)<row.half+(e.r or .26)*.6 then W.dart(e) break end
    end
  end
end
local function scout(m,dt)
  if T.step(m,dt) then return true end
  local t=m.target
  m.reedslipT=max(0,(m.reedslipT or 0)-dt)
  local hid=not m.dead and (t or T.state()~='friend') and cover(m.x,m.y) and (m.pose or 0)<=0 and not m.reedslip
  m.veil=max(0,min(1,(m.veil or 0)+(hid and dt*1.6 or -dt*4)))
  m.alpha=m.veil>.02 and floor(255-m.veil*(t and 165 or 120)) or nil
  if m.reedslip then
    -- He runs bent down to the next reeds.
    m.reedslip.t=m.reedslip.t-dt
    local dx,dy=m.reedslip.x-m.x,m.reedslip.y-m.y
    if m.reedslip.t<=0 or dx*dx+dy*dy<.3 then m.reedslip=nil m.reedslipT=4+rnd()*2 return false end
    walk(m,dx,dy,5.6,dt)
    return true
  end
  if t and m.reedslipT<=0 and C.far(m,t)<9 and (m.root or 0)<=0 and not m.wind then
    local x,y=nearest(m,7)
    if x then
      m.reedslip={x=x,y=y,t=1.7} m.reedslipT=5
      G.burst(m.x,m.y,m.z+8,10,150,160,90,1.4) G.sound('reed_rustle',m) G.word(m,'Hides','c8e0a0')
      if t==G.hero and C.once 'saw_scout' then G.say('The scout runs to the reeds. Reeds that move show where he is.',C.GOLD) end
      return true
    end
    m.reedslipT=3
  end
  return false
end

-- The singer ------------------------------------------------------------------------------------------------
-- One row for each kind of warrior with more speed. The song changes the row of a warrior for as long as it reaches him.
local swift=setmetatable({},{__mode='k'})
local function faster(c) if not swift[c] then swift[c]=setmetatable({speed=c.speed*1.35,time=c.time*.78,base=c},{__index=c}) end return swift[c] end
local function tune(m,on)
  local base=rawget(m.def,'base') or m.def
  local new=on and faster(base) or base
  if m.def~=new then m.def=new end
end
W.tune=tune
function W.sing(m)
  m.song={t=SONG,beat=0}
  W.songs[#W.songs+1]=m
  G.voice(m,'call',1,true)
end
function W.hush(m,broken)
  if not m.song then return end
  m.song=nil
  for i=#W.songs,1,-1 do if W.songs[i]==m then table.remove(W.songs,i) end end
  if broken then
    m.stun=max(m.stun or 0,1.4) G.word(m,'The song breaks','ffda48') G.sound('reed_broken',m) G.act(m,'flinch',.5)
    m.waits=m.waits or {} m.waits.song=G.time+9
    if C.once 'broke_song' then G.say('The song breaks. The warriors lose its strength.',C.GOLD) end
  end
end
local function singer(m,dt)
  local s=m.song
  if s then
    if (m.stun or 0)>0 or m.dead then W.hush(m,true) return true end
    s.t,s.beat=s.t-dt,s.beat-dt
    if s.beat<=0 then
      s.beat=.75
      G.act(m,'sing',.8) G.sound('reed_song',m,.9,1+(floor(s.t/.75)%4)*.06)
      for i=1,#G.mobs do
        local q=G.mobs[i]
        if not q.dead and (q.def.reed or q.def.base and q.def.base.reed) and q.side==m.side and C.far(q,m)<RING*RING then
          q.reedsong=G.time+1.6 tune(q,true)
          if q.hp<q.max then q.hp=min(q.max,q.hp+q.max*(q==m and .015 or .045)) G.burst(q.x,q.y,q.z+20,2,150,235,230,.6) end
        end
      end
      local h=G.hero
      if m.side=='ally' and C.far(h,m)<RING*RING and not h.shade then if h.hp<h.max then h.hp=min(h.max,h.hp+h.max*.03) end h.swift=max(h.swift or 0,1) end
    end
    if s.t<=0 then W.hush(m) m.waits=m.waits or {} m.waits.song=G.time+7+rnd()*4 end
    m.wx,m.ai=nil,1
    return true
  end
  return T.step(m,dt)
end
local function hurtsong(m,amount,source) if m.song and source then W.hush(m,true) end return amount end

-- The rider ----------------------------------------------------------------------------------------------------
local function rider(m,dt) if m.racer then return true end return T.step(m,dt) end
local function rope(m,t,row)
  local s=goods.loop(m,nil,{far=row.r}) s.mine=false
end
-- The rider falls. His lizard kneels, and it takes the next one who comes with a calm hand.
function W.unseat(m,source)
  if m.mob~='ashkai_rider_mob' or m.dead then return false end
  local share=m.hp/m.max
  G.stopDeed(m) tune(m,false)
  local x,y=m.x,m.y
  local fx,fy=m.fx,m.fy
  G.drop(m) m.dead=true
  local a,b=G.place(x+fy*1.1,y-fx*1.1)
  local r=G.spawn('ashkai_rider_foot_mob',a,b,{side=m.side,angry=m.angry,angryT=m.angryT,fighter=m.fighter})
  r.hp=max(12,r.max*share) r.stun=1.2 G.act(r,'flinch',.5)
  if m.spawner then r.spawner=m.spawner m.spawner.alive=(m.spawner.alive or 0)+1 end
  local l=G.spawn('ridge_lizard',x,y,{free=true})
  l.fx,l.fy=fx,fy
  G.bow(l,16) l.hold='kneel'
  G.word(r,'Falls','ffda48') G.sound('thump',r) G.sound('reed_lizard',l) G.shake=max(G.shake,.3)
  G.burst(x,y,l.z+8,18,190,170,130,2)
  if source==G.hero then G.say('The rope pulls the rider down. His lizard waits, and it looks at you.',C.GOLD) C.set('unseated',true) end
  return true,l,r
end

function W.data(X,kit)
  local mob=kit.mob
  local function warrior(id,name,hp,lo,hi,ar,speed,time,reach,o)
    o.reed,o.folk,o.gold,o.voice=true,true,0,o.voice or 'man'
    o.drops=o.drops or {{'dried_fish',1,2,.6}}
    mob(id,name,hp,lo,hi,ar,speed,time,reach,10,0,'ally',o)
  end
  -- Men and women hunt. The huntress is a little faster, and the hunter bears more.
  for _,q in ipairs{{'ashkai_hunter','Ashkai Hunter',96,3.5,'ashkai_hunter','man'},{'ashkai_huntress','Ashkai Huntress',86,3.75,'ashkai_huntress_spear','woman'}} do
    warrior(q[1],q[2],q[3],9,15,5,q[4],1.05,2.4,{look=q[5],bare=q[1]..'_bare',voice=q[6],throws=true,xp=34,deeds=hunts,update=hunter,drops={{'dried_fish',1,2,.6},{'hunting_spear',1,1,.5}}})
  end
  warrior('ashkai_scout','Ashkai Scout',70,6,11,3,3.8,1.2,2,{look='ashkai_scout',xp=32,update=scout,drops={{'sleep_dart',3,8,.8},{'dried_fish',1,1,.4}},deeds={
    {id='dart',act='blow',form='line',r=8.6,half=.26,time=1,rest=.35,wait=4,near=2,far=8.4,dmg=.3,push=0,shape=false,kind='venom',land=puff},
    {id='kick',act='sweep',form='cone',r=1.9,half=1,time=.9,rest=.4,wait=5,far=1.7,dmg=.9,push=1.3,shape=false}}})
  warrior('ashkai_singer_mob','Ashkai Singer',84,6,10,3,3.2,1.3,2,{look='ashkai_singer',xp=40,voice='woman',update=singer,harm=hurtsong,drops={{'heal_potion',1,1,.5},{'dried_fish',1,2,.5}},deeds={
    {id='song',act='sing',time=.7,rest=.2,wait=9,far=9,share=3,words={'Hear me!','Stand, hunters!'},land=function(m) W.sing(m) end,
      can=function(m) for i=1,#G.mobs do local q=G.mobs[i] if q~=m and q.def.reed and not q.dead and q.side==m.side and C.far(q,m)<64 then return true end end return m.hp<m.max*.7 end},
    {id='shout',act='roar',form='cone',r=3.6,half=.7,time=1.15,rest=.5,wait=7,far=3.2,dmg=.9,push=2,kind='water',shape=false,sound='reed_shout'}}})
  warrior('ashkai_rider_mob','Ashkai Rider',150,12,20,8,4.4,1.3,2.2,{look='ashkai_rider',size=3,xp=70,step='step_heavy',update=rider,drops={{'croc_hide',1,1,.4},{'dried_fish',1,2,.6}},deeds={
    {id='stamp',act='stomp',form='ring',r=3.9,r0=1.1,time=1.15,rest=.7,wait=6,far=3.4,dmg=1.5,push=1.6,hit={slow=1.4},sound='reed_lizard'},
    {id='rope',act='throw',form='line',r=6.6,half=.4,time=1,rest=.4,wait=7,near=2.6,far=6.4,dmg=.4,push=0,shape=false,hit={pull=3.4,slow=1.2},kind='water',land=rope},
    {id='run',act='charge',form='line',r=6.4,half=.7,charge=9,time=.95,rest=.6,wait=9,near=3,far=6.4,dmg=1.5,push=1.8,throw=true}}})
  warrior('ashkai_rider_foot_mob','Ashkai Rider',90,8,14,5,3.5,1,1.9,{look='ashkai_rider_foot',xp=30,update=rider,deeds={
    {id='rope',act='throw',form='line',r=6,half=.4,time=1,rest=.4,wait=5,near=2,far=6,dmg=.5,push=0,shape=false,hit={pull=3,slow=1},kind='water',land=rope},
    {id='kick',act='sweep',form='cone',r=1.9,half=1,time=.9,rest=.4,wait=5,far=1.7,dmg=1.1,push=1.4,shape=false}}})
  W.hunts,W.throwrow=hunts,throwrow
end
function W.cast(add,Cast)
  for _,id in ipairs{'ashkai_hunter','ashkai_huntress'} do
    local o={}
    for k,v in pairs(Cast[id].o) do o[k]=v end
    o.weapon,o.shape,o.metal,o.quiver=nil,nil,nil,nil
    add(id..'_bare',Cast[id].model,o,60,62)
  end
end
function W.game(g,kit)
  G,World,X,walk,face,speak=g,C.World,C.X,kit.walk,kit.face,kit.speak
  goods.caught[#goods.caught+1]=function(m,source) return W.unseat(m,source) end
  goods.caught[#goods.caught+1]=function(m) if m.song then W.hush(m,true) m.root,m.bind=2.6,2 return true end end
  local songT=0
  G.on('update',function(dt)
    songT=songT-dt
    if songT<=0 then
      songT=.3
      for i=1,#G.mobs do local m=G.mobs[i] if m.reedsong and m.reedsong<G.time then m.reedsong=nil tune(m,false) end end
      for i=#W.songs,1,-1 do local m=W.songs[i] if m.dead or m.gone or not m.song then m.song=nil table.remove(W.songs,i) end end
    end
  end)
  -- Pain wakes the hero.
  G.on('hit',function() if (W.napT or 0)>G.time then W.napT=0 G.hero.stun=min(G.hero.stun or 0,.12) G.word(G.hero,'Awake','c8d0e0') end end)
  C.onFresh[#C.onFresh+1]=function() W.songs={} W.dartT,W.napT=0,0 end
end
return W
