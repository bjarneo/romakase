-- How a dragon fights: what its breath leaves on the ground, the rest after a landing, the fight with a hero in the air, and the ice.
-- This module draws nothing. blows.lua moves a dragon in a flight, and rows.lua has the blows.
--
-- What stays on the ground is a mark with the field stays, the seconds that are left. what is cloud or ice.
--   cloud   Poison. It hurts each hostile body in it twice in a second.
--   ice     A hero slides on it. Fire takes it away. F.ice holds the list.
-- m.open is true while a dragon rests with its head low. Each blow then does R.OPEN times its damage.
local F={}
local floor,max,min,abs,sqrt,sin,cos,atan2,exp,pi=math.floor,math.max,math.min,math.abs,math.sqrt,math.sin,math.cos,math.atan2,math.exp,math.pi
local rnd=math.random
local GOLD='ffda48'
local G,kit,World,Marks,A,Rows,Lairs,Towns
F.ice={}
F.CLOUD,F.ICE=4,9          -- The seconds of a cloud and of the ice.
local clouds={}
F.clouds=clouds
local function mean(m) return (m.def.lo+m.def.hi)/2 end
F.mean=mean
local function hint(id,text) local f=G.hero.flags if f['drakes_'..id] then return end f['drakes_'..id]=true G.say(text,GOLD) end
F.hint=hint

-- Ground ------------------------------------------------------------------------------------------------
local function lay(m,x,y,r,kind,seconds)
  if not (World.free(x,y) or kind=='frost' and World.free(x,y,true)) or not (World.sight(m.x,m.y,x,y) or y<require 'defs'.LAND) then return end
  local q=G.mark('circle',x,y,{r=r,time=.05,dmg=0,source=m,kind=kind,shape=false,hit={push=0}},true)
  q.held,q.stays,q.tick=true,seconds,.8  -- The cloud needs a moment to become thick.
  -- The master can fall or fly away, and the ground stays as it is.
  q.owner,q.source=m,nil
  q.t,q.age=0,Marks.FLASH
  return q
end
local function cloud(m,x,y,r) local q=lay(m,x,y,r,'venom',F.CLOUD) if q then q.what='cloud' q.sting=mean(m)*.2 clouds[#clouds+1]=q end return q end
local function ice(m,x,y,r,seconds)
  -- Two sheets on one place would only cost time.
  for _,q in ipairs(F.ice) do if (q.x-x)^2+(q.y-y)^2<r*r*.3 then q.stays=max(q.stays,seconds or F.ICE) return q end end
  if #F.ice>=26 then F.ice[1].out=true table.remove(F.ice,1) end
  local q=lay(m,x,y,r,'frost',seconds or F.ICE)
  if q then q.what='ice' F.ice[#F.ice+1]=q end
  return q
end
F.layIce,F.layCloud=ice,cloud
-- The places that a breath of the length r covers, from the mouth to the end.
function F.cloud(m,_,row) for i=1,3 do local l=row.r*(i*.3+.02) cloud(m,m.x+m.fx*l,m.y+m.fy*l,.3+i*.52) end G.sound('drakes_hiss',m)
  hint('cloud','The breath of the Bog Drake hangs over the ground for 4 seconds. Fight it on clean ground.') end
function F.freeze(m,_,row) for i=1,4 do local l=row.r*(i*.24) ice(m,m.x+m.fx*l,m.y+m.fy*l,.6+i*.42) end G.sound('drakes_ice',m)
  hint('ice','The breath leaves ice, and you slide on it. A roll does not slide. Fire takes the ice away.') end
local function along(m,fn,step,r)
  local q=m.deed and m.deed.marks[1]
  if not q then return end
  for l=step*.5,q.r,step do fn(m,q.x+q.dx*l,q.y+q.dy*l,r or q.half) end
end
function F.trail(m) along(m,cloud,2.2,1.05) end
function F.glaze(m) along(m,ice,1.9,1.35) G.sound('drakes_ice',m) end
function F.burn(m) along(m,function(m,x,y,r) require('bale').scorch(m,x,y,r,3.4,.12) end,2.1,1.15) end
function F.splash(m) for i=0,3 do local a=i*pi/2+.6 cloud(m,m.x+cos(a)*2,m.y+sin(a)*2,1.15) end end
-- The lightning of an angry Squall Drake looks for the place of the hero once more.
function F.arc(m,t) if (m.phase or 1)>=2 and not t.dead then G.mark('circle',t.x,t.y,{r=1.25,time=.85,dmg=mean(m)*1.2,source=m,kind='storm',track=nil}) end end
-- Vetra lands, and a ring of ice shards goes up around her. The place beside her is free.
function F.ring(m) ice(m,m.x,m.y,2.6) G.mark('ring',m.x,m.y,{r=5.6,r0=3.4,time=1.15,dmg=mean(m)*1.4,source=m,kind='frost'}).heavy=true end
-- The ground breaks below Eldorm: six lines of fire. The spaces between them are free.
function F.quake(m)
  local a=rnd()*pi
  for i=0,5 do local b=a+i*pi/3 G.mark('line',m.x,m.y,{r=9,half=.55,time=1.2,dmg=mean(m)*1.5,source=m,kind='fire',dx=cos(b),dy=sin(b)}).heavy=true end
  G.shake=min(1,G.shake+.3)
end

local mist={up=16,life=1.1,fall=-6,size=3}
local function stepGround(dt)
  local h=G.hero
  -- The marks of the game are the truth, and the two lists only repeat them.
  for i=#clouds,1,-1 do clouds[i]=nil end
  for i=#F.ice,1,-1 do F.ice[i]=nil end
  for _,q in ipairs(G.zones) do if q.stays and not q.out then local l=q.what=='ice' and F.ice or clouds l[#l+1]=q end end
  for k=1,2 do
    local l=k==1 and clouds or F.ice
    for i=#l,1,-1 do
      local q=l[i]
      q.stays=q.stays-dt
      q.t,q.age=-.3,Marks.FLASH+.04
      if q.stays<=0 or q.out then
        q.out=true
        q.held=true
        table.remove(l,i)
      elseif k==1 then
        q.tick=q.tick-dt
        if q.tick<=0 then
          q.tick=.5
          local m=q.owner
          if not h.wings and (h.roll or 0)<=0 and not h.shade and kit.hostile(m,h) and Marks.inside(q,h.x,h.y) and h.hp>0 then
            if G.hurt(h,q.sting,m.dead and nil or m,{magic=true,venom=1,soft=true})>0 and not (h.worn.venomproof and h.worn.venomproof>40) then h.poison,h.poisonT=max(h.poison or 0,3),max(h.poisonT or 0,3) end
          end
          for _,e in ipairs(G.mobs) do if e~=m and not e.dead and not e.def.poison and not G.aloft(e) and kit.hostile(m,e) and Marks.inside(q,e.x,e.y) then G.hurt(e,q.sting,m,{magic=true,soft=true}) end end
        end
        if rnd()<dt*9 then local x,y=Marks.point(q,rnd(19),19) G.burst(x,y,World.z(x,y)+5,1,150,196,60,.35,mist) end
      end
    end
  end
end
-- Fire takes ice away. blows.lua and the spells tell the place of each fire.
local steam={up=34,life=.9,fall=-14,size=3}
local function melt(x,y,r)
  for i=#F.ice,1,-1 do
    local q=F.ice[i]
    if (q.x-x)^2+(q.y-y)^2<(q.r+(r or 1))^2*.7 then
      q.out=true table.remove(F.ice,i)
      G.burst(q.x,q.y,World.z(q.x,q.y)+4,10,226,236,244,1.4,steam)
      G.sound('flame_sizzle',q)
    end
  end
end
F.melt=melt
-- The hero slides on ice: his speed changes slowly there. The step of the game has moved him by dx,dy already.
local function onIce(h)
  if #F.ice==0 or h.wings or h.boat or h.shade or (h.air or 0)>0 then return false end
  for i=1,#F.ice do if Marks.inside(F.ice[i],h.x,h.y) then return true end end
  return false
end
F.onIce=onIce
local function slide(h,ox,oy,dt)
  if dt<=0 then return end
  local dx,dy=h.x-ox,h.y-oy
  if dx*dx+dy*dy>1 then h.iceX,h.iceY=nil,nil return end
  local vx,vy=dx/dt,dy/dt
  if (h.roll or 0)>0 or not onIce(h) then
    h.iceX,h.iceY=nil,nil
    return
  end
  if not h.iceX then h.iceX,h.iceY=vx,vy return end
  local k=1-exp(-dt*(h.mount and 2.6 or 1.7))
  h.iceX,h.iceY=h.iceX+(vx-h.iceX)*k,h.iceY+(vy-h.iceY)*k
  local x,y=h.x,h.y
  World.move(h,h.iceX*dt-dx,h.iceY*dt-dy,.26)
  -- A wall ends the slide.
  if abs(h.x-x)+abs(h.y-y)<1e-6 then h.iceX,h.iceY=vx,vy end
  h.z=World.z(h.x,h.y)
end

-- A dragon and its target --------------------------------------------------------------------------------------
local aims={drake='fire',frost_drake='frost',bog_drake='venom',squall_drake='storm',marsh_wyvern='venom',dragon='fire',ember_fang='fire',white_elder='frost',eldorm='fire'}
F.kinds=aims
-- A breath at a hero in the air: a mark that runs ahead of his shadow. The stream starts at the mouth.
local function spit(m,off,dmg)
  local q=A.aim({dmg=dmg,source=m,kind=aims[m.mob],r=1.9,hit={push=0}},off)
  q.stream=m
  return q
end
local function skyBreath(m,dt)
  local s=m.sky
  if not s or s.s~='chase' then return end
  m.spitT=(m.spitT or 2)-dt
  local d=G.dist(m,G.hero)
  if m.spitT>0 or d>10 then return end
  m.spitT=4+rnd()*1.6
  s.wait=max(s.wait,s.t+1.7)
  G.act(m,'breath',1.8,A.AIM+A.LOCK-.1,{move=true})
  spit(m,0,mean(m)*1.35)
  hint('spit','It breathes at the place ahead of your shadow. Turn, and the breath goes past you.')
end
-- A large dragon does not follow a flyer. It stands and breathes at him.
local function upward(m,dt)
  local h=G.hero
  if m.pet or not (h.wings and G.aloft(h)) or m.target~=h or h.shade then return false end
  local d=G.dist(m,h)
  if d>14 or A.quiet then return false end
  local k=min(1,dt*3)
  local dx,dy=(h.x-m.x)/max(d,.1),(h.y-m.y)/max(d,.1)
  local fx,fy=m.fx+(dx-m.fx)*k,m.fy+(dy-m.fy)*k
  local l=max(.05,sqrt(fx*fx+fy*fy))
  m.fx,m.fy,m.alert=fx/l,fy/l,6
  m.spitT=(m.spitT or 1.2)-dt
  if m.spitT<=0 and (m.pose or 0)<=0 then
    m.spitT=3.1-.4*(m.phase or 1)
    G.act(m,'breath',A.AIM+A.LOCK+.7,A.AIM+A.LOCK-.1)
    spit(m,0,mean(m)*1.5)
    if (m.phase or 1)>=2 then spit(m,3.4,mean(m)*1.3) spit(m,-3.4,mean(m)*1.3) end
    hint('spit','It breathes at the place ahead of your shadow. Turn, and the breath goes past you.')
  end
  return true
end
function F.update(m,dt)
  if m.asleep then return Lairs.asleep(m,dt) end
  if m.scene then return m.scene(m,dt) end
  if m.pet or m.npc then return false end
  if Rows.small[m.mob] then
    if A.skyMob(m,dt) then skyBreath(m,dt) return true end
  elseif upward(m,dt) then return true end
  return Lairs.rest(m,dt)
end
-- True while the dragon rests after a landing, with its head low.
local function open(m) local d=m.deed return d and d.done and d.row.after=='pant' and d.t>-d.rest or false end
F.open=open
function F.harm(m,amount,source,o)
  local own=source==G.hero or source and source.pet
  if m.asleep and own then
    Lairs.wake(m)
    G.word(m,'Asleep',GOLD)
    return amount*2
  end
  local low=open(m) or m.sky and m.sky.s=='rest'
  if low then
    if own and (m.openT or 0)<G.time then m.openT=G.time+.8 G.word(m,'Open',GOLD) end
    return amount*Rows.OPEN
  end
  -- Lightning runs off a Squall Drake.
  if m.def.shock and o.shock then amount=amount*.3 end
  if m.mob=='eldorm' and not o.pure then
    if own and (m.hardT or 0)<G.time then m.hardT=G.time+4 G.word(m,'Hard scales','b8b0c4') end
    hint('hard','His scales take a third of each blow. When he lands, his head hangs low, and your blows do their full work and more.')
    return amount*.67
  end
  return amount
end

-- A drake that kneels in the air comes down first. It kneels on free ground, and a hero in the air lands beside it.
local function sink(m,dt)
  local s=m.sky
  if not s or m.scene then
    s=A.lift(m)
    m.scene,m.come,m.alpha=nil,nil,nil
  end
  if s.s~='leave' then
    s.s,s.t,m.hold,m.glide='leave',0,nil,nil
    s.gx,s.gy=Towns.ground(m.x,m.y,0,9)
  end
  if not s.down and (m.air or 0)<30 then s.down=true G.act(m,'land',.9,nil,{move=true}) G.sound('wing_large',m,.7) end
  A.leave(m,dt)
end
function F.game(g,k,air,rows,lairs,towns)
  G,kit,A,Rows,Lairs,Towns=g,k,air,rows,lairs,towns
  World,Marks=require 'world',require 'marks'
  Marks.kinds.storm.hit.shock,Marks.kinds.venom.hit.venom=1,1
  local wait,turn={3.2,4.8},'Its line stands still before it comes. Turn away then.'
  for id,q in pairs{
    drake={speed=12.8,dash=20,warn=.95,rest=2.3,dmg=1.3},frost_drake={speed=12.4,dash=19,warn=1,rest=2.5,dmg=1.35},
    bog_drake={speed=11.6,dash=18,warn=1.05,rest=2.7,dmg=1.4},squall_drake={speed=13.8,dash=23,warn=.9,rest=2,dmg=1.35},
    marsh_wyvern={speed=13.4,dash=21,warn=.85,rest=2,dmg=1.5}} do
    q.reach,q.far,q.wait,q.part,q.orbit,q.hint=8,15,wait,'blow',5.6,turn
    A.foes[id]=q
  end
  local kneel=G.kneel
  function G.kneel(m,dt)
    if m.sky or m.scene then sink(m,dt) return true end
    return kneel(m,dt)
  end
  G.on('kneel',function(m)
    -- A flight of a blow ends, and the drake comes down from its place in the air.
    local d=m.deed
    if m.def.dragon and d and d.row.fly and not d.done then
      local air=m.air or m.hop or 0
      m.air=air
      if air>2 then A.lift(m) m.air=air else G.stopDeed(m) end
    end
    if G.hero.wings and (m.sky or m.scene) then G.say('The '..m.def.name..' flies down. Land beside it.',GOLD) end
  end)
  -- A dragon that dies above a roof or a rock falls to ground that the hero can reach.
  G.on('kill',function(m)
    if m.def.dragon and (m.air or 0)>24 and not G.hero.wings then
      m.lift=max(m.lift or 0,m.air)
      A.fall=Towns.ground
    end
  end)
  local updateHero=G.updateHero
  function G.updateHero(dt,ix,iy)
    local h=G.hero
    local x,y=h.x,h.y
    updateHero(dt,ix,iy)
    if #F.ice>0 or h.iceX then slide(h,x,y,dt) end
  end
  G.on('update',function(dt) if #clouds>0 or #F.ice>0 then stepGround(dt) end end)
  G.on('fire',function(x,y,r,source) if source==G.hero or source and source.side=='ally' or not source then melt(x,y,r) end end)
  G.on('reset',function() for i=#clouds,1,-1 do clouds[i]=nil end for i=#F.ice,1,-1 do F.ice[i]=nil end if G.hero then G.hero.iceX,G.hero.iceY=nil,nil end end)
  -- The first flight of a dragon and the first rest tell the player what to do. Later, a drake has a line for each flight, as a lord has.
  G.on('phase',function(m,n)
    if not m.def.dragon or m.pet then return end
    if n==2 and not G.hero.flags.drakes_fly then hint('fly','It circles two times, and then its mark appears. After each landing its head hangs low. Strike then.')
    elseif Rows.small[m.mob] and m.target==G.hero then G.say(m.def.phases.words[n],'ffb46a') end
  end)
  -- A pet that comes with old wounds does not roar about them.
  local call=G.callPet
  function G.callPet(p,x,y)
    local m=call(p,x,y)
    if m.def.dragon then
      m.phase=1
      for _,v in ipairs(m.def.phases) do if m.hp<=m.max*v then m.phase=m.phase+1 end end
    end
    return m
  end
end
return F
