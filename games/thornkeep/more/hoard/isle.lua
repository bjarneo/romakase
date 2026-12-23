-- Redgate Isle: the Omukade with her lights, her way down to the village, the old pillars and the hidden things.
-- Her plates stop each hit. The first hit on the forehead leaves a mark, and the third hit on the same mark goes through.
local C=require 'more.hoard.core'
local I={}
local floor,min,max,abs,sqrt,cos,sin,pi=math.floor,math.min,math.max,math.abs,math.sqrt,math.cos,math.sin,math.pi
local rnd=math.random
local GOLD,GOOD,BAD=C.GOLD,C.GOOD,C.BAD
local G,World,P,kit
I.FADE=12                      -- The seconds until a mark on the forehead closes.
local OPEN,WOUND=3.6,48        -- The seconds without the plate, and what the third hit adds to two times its damage.
local FALL,CRUSH=.5,175        -- The time in which a pillar falls, and what it does to her.
local WRAP,HOLD=15,9           -- The seconds between two pillars, and the seconds on one.

-- The pillars ---------------------------------------------------------------------------
local pillars={}
I.pillars=pillars
local function raise()
  for i,q in ipairs(P.pillars) do
    local p=pillars[i] or {} pillars[i]=p
    p.x,p.y,p.i,p.blows,p.fall=q[1],q[2],i,0,nil
    if p.down then World.set(floor(p.x),floor(p.y),'oldpillar') p.down=nil end
  end
end
I.raise=raise
local function topple(p)
  if p.down then return end
  local h,m=G.hero,I.live
  p.down,p.fall=true,G.time
  World.swap(floor(p.x),floor(p.y),'rubble',2400)
  p.dx,p.dy=p.x-h.x,p.y-h.y
  G.sound('lamps_pillar',p) G.shake=1
  local f=m and m.omu
  local on=f and f.on==p and f.shut
  if on then
    G.wyrm.free(m) m.hold=nil
    f.stage,f.on,f.shut,f.wrapT='fight',nil,nil,WRAP
    m.stun=5 f.openT=G.time+5.2 f.count=0
    G.wyrm.soft(m,0)
    G.hurt(m,CRUSH,h,{hoard=true,pure=true,crit=true})
    if not m.dead then G.say('The pillar falls on her. The plate on her head is loose.',GOLD) G.voice(m,'hurt',1.2,true) end
    if not C.flag 'pillar' then C.set('pillar',true) end
  else
    G.say('The pillar falls. She was not on it.')
  end
  for i=1,3 do G.burst(p.x,p.y,World.z(p.x,p.y)+i*9,14,176,170,160,2.6) end
end
I.topple=topple
function I.chip(p)
  p.blows=p.blows+1
  local h=G.hero
  G.sound(p.blows<3 and 'hoard_clank' or 'boom',p,1,.7) G.shake=max(G.shake,.25)
  G.burst(p.x,p.y,World.z(p.x,p.y)+14,10,186,180,168,1.8)
  if p.blows>=3 then topple(p) return true end
  G.say(p.blows==1 and 'A crack runs through the old pillar.' or 'One more blow brings it down.')
end

-- Her plates -------------------------------------------------------------------------------
local counts={'One','Two','Three'}
local function through(t,n,source,o)
  local f=t.omu
  f.count,f.openT=0,G.time+OPEN
  t.stun=max(t.stun or 0,1.7)
  G.wyrm.soft(t,0)
  local q=G.wyrm.head(t)
  G.word(t,'Three',GOLD) G.sound('lamps_crack',t,1,1.5) G.sound('hoard_wound',t,.8,1.2) G.shake=max(G.shake,.6)
  G.burst(q.x,q.y,q.z+q.tall+26,26,255,220,130,3)
  o.tone=GOLD o.crit=true
  if not C.flag 'three' then C.set('three',true) G.say('The third hit goes through. Her plate is open. Strike now.',GOLD) end
  return n*2+WOUND
end
-- Tell if a blow from this place reaches the forehead. The head must be about as close as the rest of the body, and the blow comes from the front.
-- o.link is the link that the blow meets, when the game knows it. A link of the neck can lie close to the head.
local function forehead(t,source,o)
  local l,link=t.links,o.link
  if link==0 then return true end
  if l and link and link>3 and (l[link*3]-l[0])^2+(l[link*3+1]-l[1])^2>5.8 then return false end
  local dx,dy=source.x-t.x,source.y-t.y
  local d=sqrt(dx*dx+dy*dy)
  if d<.3 then return true end
  if dx*t.fx+dy*t.fy<.2*d then return false end
  if not l then return true end
  local _,near=G.wyrm.near(t,source.x,source.y)
  return near and sqrt((source.x-l[0])^2+(source.y-l[1])^2)<near+(d>3 and 2.4 or 1) or false
end
I.forehead=forehead
local function harm(t,n,source,o)
  if o.hoard or n>=C.BREAK then return n end
  local f=t.omu
  if not f then return n end
  if f.openT>G.time then return n end
  if source and (f.hitT or 0)<=G.time then
    f.hitT=G.time+.22
    local q=G.wyrm.head(t)
    if source==G.hero and forehead(t,source,o) then
      -- An arrow that burns counts as one more hit.
      local hot=o.skill=='archery' and (o.fire or 0)>0
      if f.countT<G.time then f.count=0 end
      f.count,f.countT=f.count+(hot and 2 or 1),G.time+I.FADE
      if f.count>=3 then return through(t,n,source,o) end
      G.word(t,counts[f.count],GOLD) G.sound('lamps_crack',t,.9,.75+f.count*.25)
      G.burst(q.x,q.y,q.z+q.tall+24,8+f.count*5,255,226,160,1.8)
      if not C.flag 'count' then C.set('count',true) G.say('A mark stays on the plate of her head. It closes after some seconds.',GOLD) end
    else
      local x,y=t.x,t.y
      local _,_,lx,ly=G.wyrm.near(t,source.x,source.y)
      if lx then x,y=lx,ly end
      G.sound('hoard_plate',t,.7,1.3+rnd()*.2) G.burst(x,y,World.z(x,y)+14,5,255,150,90,1.7)
      if source==G.hero then f.vain=f.vain+1 if f.vain==3 or f.vain==16 then G.say(C.flag 'pip' and 'The plates stop it. Pip counted to three on her forehead.' or 'The plates stop it. Each one is as thick as a door.') end end
    end
  end
  return C.stop(o)
end

-- What she does ------------------------------------------------------------------------------
local function begin(m)
  local f={stage='fight',count=0,countT=0,openT=-9,wrapT=9,hugT=20,digT=8,vain=0,idle=0,k=0,spitT=0,stuckT=0,lateT=0,near=0}
  m.omu=f
  I.live=m
  local n=P.nest
  f.home=World.together(m.x,m.y,n[1],n[2])
  if f.home then f.stage='sleep' raise() end
  if m.walks then f.stage,f.k='walk',#P.climb-1 end
  return f
end
I.begin=begin
local function rouse(m,f)
  G.wyrm.free(m) m.hold=nil
  f.back=f.stage~='sleep' and f.stage or f.back
  f.stage,f.idle='fight',0
  m.target,m.hunt=G.hero,G.time+20
  G.act(m,'roar',1.2) G.voice(m,'call',1,true)
end
local function crawl(m,f,x,y,speed,dt)
  local dx,dy=x-m.x,y-m.y
  local d=sqrt(dx*dx+dy*dy)
  if d<.6 then return true end
  kit.walk(m,dx,dy,min(speed,d/dt),dt)
  local now=sqrt((x-m.x)^2+(y-m.y)^2)
  if now>d-speed*dt*.35 and (m.slow or 0)<=0 then f.stuckT=f.stuckT+dt else f.stuckT=max(0,f.stuckT-dt*2) end
  -- She can also turn around a stone or a gate again and again, and come no closer to her goal.
  if x~=f.toX or y~=f.toY or now<f.near-.3 or (m.slow or 0)>0 then f.toX,f.toY,f.near,f.lateT=x,y,now,0 else f.lateT=f.lateT+dt end
  if f.stuckT>1.1 or f.lateT>3 then f.stuckT,f.lateT=0,0 if G.wyrm.dig(m,x,y,{speed=6}) then G.wyrm.burst(m,x,y,{time=.5}) end end
end
-- She spits at the place of the hero from the pillar.
local function spit(m)
  local h=G.hero
  local q=G.mark('circle',h.x,h.y,{r=1.25,time=1.05,dmg=30,source=m,kind='venom',hit={poison=4}})
  q.cast='bolt_venom'
  G.sound('bolt',m)
end
local function warn(m,x,y,time) G.mark('circle',x,y,{r=2,time=max(.5,time),dmg=52,source=m,kind='slam',hit={push=1.6}}) G.sound('growl',m) end
local function update(m,dt)
  local f=m.omu or begin(m)
  local h=G.hero
  I.live=m
  if f.openT>-9 and f.openT<=G.time then f.openT=-9 G.wyrm.soft(m,nil) end
  if f.count>0 and f.countT<G.time then f.count=0 G.word(m,'The mark closes','c0b0a0') end
  if m.poison then m.poison,m.poisonT=nil,0 end
  if m.under or m.wyrm and m.wyrm.mode=='dig' then return true end
  local dx,dy=h.x-m.x,h.y-m.y
  local d=sqrt(dx*dx+dy*dy)
  local near=not h.shade and World.together(h.x,h.y,m.x,m.y)
  if (m.flash or 0)>0 then f.hit=true end
  local s=f.stage
  if s=='sleep' then
    m.hold='coil'
    if m.hp<m.max then m.hp=min(m.max,m.hp+m.max*.02*dt) end
    if near and d<(h.sneak and 4 or 8) and World.sight(m.x,m.y,h.x,h.y) or f.hit then f.hit=nil rouse(m,f) end
    return true
  elseif s=='walk' or s=='prowl' or s=='up' then
    if f.hit or near and not h.boat and d<(h.sneak and 2.5 or 6) and World.sight(m.x,m.y,h.x,h.y) then f.hit=nil rouse(m,f) return true end
    I.stroll(m,f,dt)
    return true
  elseif s=='wrap' then
    f.t=f.t-dt
    local p=f.on
    if not p or p.down or f.t<=0 or near and d>15 then G.wyrm.free(m) f.stage,f.on,f.shut,f.wrapT='fight',nil,nil,WRAP return end
    if f.shut then
      f.spitT=f.spitT-dt
      if near and f.spitT<=0 then f.spitT=1.5 spit(m) end
      if not C.flag 'pillar' and not f.told then f.told=true G.say('She winds herself around the old pillar. It is full of cracks.') end
    end
    return true
  elseif s=='hug' then
    f.t=f.t-dt
    if f.t<=0 then G.wyrm.free(m) f.stage='fight' end
    return true
  end
  -- The fight.
  f.hit=nil
  if near and (m.target or d<12) and not h.boat then f.idle=0 else
    f.idle=f.idle+dt
    if f.idle>7 then
      f.idle=0
      if f.home then f.stage='sleep' elseif m.walks then f.stage=f.back or 'up' else return end
      return true
    end
    if not near then return end
  end
  f.wrapT,f.hugT,f.digT=f.wrapT-dt,f.hugT-dt,f.digT-dt
  if (m.pose or 0)>0 or f.openT>G.time then return end
  if f.home and f.wrapT<=0 then
    local best,p=1e9
    for i=1,#pillars do local q=pillars[i] if not q.down then local a=(q.x-m.x)^2+(q.y-m.y)^2+((q.x-h.x)^2+(q.y-h.y)^2)*.7 if a<best and a<340 then best,p=a,q end end end
    f.wrapT=5
    if p and G.wyrm.ring(m,p.x,p.y,1.55,{speed=6.5,close=2.2,climb=44,fn=function() f.shut=true f.spitT=.4 end}) then
      f.stage,f.on,f.t,f.shut='wrap',p,HOLD+3,nil
      G.voice(m,'call',.8,true)
      return true
    end
  end
  if f.hugT<=0 and d<6 and d>1.4 then
    f.hugT=9
    if G.wyrm.ring(m,h.x,h.y,2.5,{speed=8,close=.55}) then
      f.stage,f.t,f.hugT='hug',2.5,24
      G.mark('circle',h.x,h.y,{r=2.15,time=2.3,dmg=46,source=m,kind='slam',hit={push=.2}})
      G.sound('growl',m)
      return true
    end
  end
  if (m.phase or 1)>1 and f.digT<=0 and d<13 and d>2.5 then
    f.digT=13
    if G.wyrm.dig(m,h.x,h.y,{speed=7}) then G.wyrm.burst(m,h.x,h.y,{time=1,warn=warn}) return true end
  end
end

-- Her way to the village -----------------------------------------------------------------------
-- In a dark night she comes out of the cave, walks down between the gates, circles the square and goes back before the day.
local walk={}
I.walk=walk
-- She walks until she falls, goes home, or the hero leaves her far behind.
local function walks() local m=walk.m return m and not m.dead and not m.gone end
local ring={{4,0},{0,4},{-4,1},{0,-4}}
function I.stroll(m,f,dt)
  if f.stage=='prowl' then
    local q=ring[f.k%4+1]
    if crawl(m,f,P.square[1]+q[1],P.square[2]+q[2],2.4,dt) then f.k=f.k+1 if rnd()<.5 then G.act(m,'look',1.2) end end
    f.t=(f.t or 75)-dt
    local t=G.hour()
    if f.t<=0 or t>4 and t<18 then f.stage,f.k='up',2 end
    return
  end
  local l=P.climb
  local q=l[f.k]
  if crawl(m,f,q[1]+.5,q[2]+.5,f.stage=='up' and 3 or 2.1,dt) then
    if f.stage=='up' then f.k=f.k+1 if f.k>#l then I.leave(m) end
    else f.k=f.k-1 if f.k<1 then f.stage,f.k,f.t='prowl',0,75 end end
  end
end
function I.leave(m)
  m.dead,m.gone=true,true
  if I.live==m then I.live=nil end
  walk.m=nil
end
local function dark() local t=G.hour() return t>=21 or t<3.4 end
-- The walk begins once in a night, while the hero is on the isle or on the water close to it.
local function watch()
  local h=G.hero
  if walks() then return end
  walk.m=nil
  if h.y>=C.LAND or h.shade or not dark() or not G.bossReady 'omukade' then return end
  local s=P.square
  if (h.x-s[1])^2+(h.y-s[2])^2>34*34 then return end
  local night=floor(G.clock/G.DAY+.5)
  if walk.night==night then return end
  walk.night=night
  local q=P.climb[#P.climb]
  local m=G.spawn('omukade',q[1]+.5,q[2]+.5,{walks=true,spawner={k='omukade',x=q[1],y=q[2],lord=true,alive=1,n=1,t=600}})
  walk.m,walk.bell,walk.t,walk.hid=m,9,1.5,{}
  G.sound('lamps_rattle',m,1,1,40)
end
I.watch=watch
local shout={'Inside! Inside!','The lights! Close the door!','Not again.','Leave the nets!'}
local function alarm(dt)
  if not walks() then return end
  walk.t=walk.t-dt
  if walk.t<=0 and walk.bell>0 then
    walk.t,walk.bell=1.5,walk.bell-1
    G.sound('lamps_bell',{x=P.bell[1],y=P.bell[2]},1,1,46)
    G.burst(P.bell[1],P.bell[2],World.z(P.bell[1],P.bell[2])+50,3,255,220,150,.8)
    if walk.bell==7 then G.say('A bell rings in Tidewick. Two rows of lights come down the mountain.',BAD) end
  end
  -- The people close their doors behind them.
  for i=#G.mobs,1,-1 do
    local m=G.mobs[i]
    if m.npc and m.npc.y<C.LAND and I.lives[m.npc.name] then
      -- A person who hid already stays in the house until the lights are gone.
      if walk.hid[m.npc.name] then m.hide=0 end
      if not m.hide then m.hide=.8+rnd()*1.6 if rnd()<.6 then G.speak(m,shout[rnd(#shout)]) end end
      m.hide=m.hide-dt m.alpha=max(0,min(255,floor(m.hide*320)))
      if m.hide<=0 then walk.hid[m.npc.name]=true m.npc.back=G.time+25 G.drop(m) table.remove(G.mobs,i) end
    end
  end
end
I.lives={['Mother Osa']=true,['Pip Halyard']=true,['Renn Gull']=true,['Tamsa Weir']=true}

function I.data(X,kit)
  kit.mob('omukade','Omukade',1170,91,144,16,3.4,1.4,2.2,12,420,'foe',{size=5,body=.6,look='centipede',phases={.5},sheds='ichor',gear=1,gifts=3,xp=720,voice='omukade',relic='crawling_shield',
    boss={lair=true,days=4,title='The lights on the mountain',away='No lights come down the mountain for %s of play.',again='Two rows of lights move on the mountain again.'},
    drops={{'red_plate',2,4},{'silk',2,4},{'pearl',1,3}}})
  local c=X.creatures.omukade
  c.update,c.harm=update,harm
  c.deeds={
    {id='bite',act='bite',form='cone',r=3,half=.6,time=1,rest=.8,wait=4,far=2.9,dmg=1.8,push=.7,throw=true,hit={poison=4}},
    {id='legs',act='sweep',opens=X.slots and 2 or nil,form='ring',r=3.9,r0=1.3,time=1.2,rest=.8,wait=8,far=3.7,dmg=1.6,push=1.4},
    {id='rush',act='bite',form='line',r=8,half=.75,charge=10,time=1.05,rest=1,wait=9,near=2.8,far=8,dmg=1.9,push=1.6,throw=true,sound='lamps_rattle'},
    {id='spit',act='breath',mouth={1.4,18},form='cone',r=6,half=.42,kind='venom',time=1.35,rest=.9,wait=9,near=1.6,far=6.5,dmg=1.6,hit={poison=4},sound='breath'}}
  -- A small red crab of the beach.
  kit.mob('red_crab','Red Crab',9,1,2,0,2,1.4,1,0,0,'prey',{size=1,xp=1,look='red_crab',voice=false,drops={{'fish',1,1,.35}}})
end

-- The hidden things -------------------------------------------------------------------------------
local acts=C.acts
acts.cove={label='Open',r=2,able=function() return not C.flag 'cove' end,use=function(h,q)
  G.say('Sand, an old hat, and a box that waits for its captain.') C.take(q)
  C.trove(q.x+.5,q.y+.5,'A chest below the cliff',{G.item('gold',260+rnd(90)),G.item('moon_pearl',1),G.prize(4,1),G.item('pearl',2)},true)
  C.found 'cove'
end}
-- The stone answers with as many knocks as it hears. Three knocks and then silence open it.
local knock={n=0,t=0,say=0}
I.knock=knock
acts.knock={label='Knock',r=1.9,use=function(h,q)
  knock.n,knock.t,knock.x,knock.y=knock.n+1,1.7,q.x+.5,q.y-.4
  G.sound('lamps_knock',nil,.9,1.25) G.act(h,'heavy',.35,.1)
end}
local function answer(dt)
  if knock.say>0 then
    knock.wait=knock.wait-dt
    if knock.wait<=0 then
      knock.wait,knock.say=.42,knock.say-1
      G.sound('lamps_knock',knock,1,.7) G.shake=max(G.shake,.12) G.burst(knock.x,knock.y,World.z(knock.x,knock.y)+18,4,180,176,170,.9)
      if knock.say==0 and knock.open then
        knock.open=nil
        G.say('The stone turns on its foot. It kept something dry for a long time.',GOLD)
        C.trove(knock.x+.9,knock.y+1.1,'What the stone kept',{G.item('gold',180+rnd(60)),G.item('sapphire',2),G.prize(4,2)},true)
        C.found 'knock'
      end
    end
    return
  end
  if knock.n<=0 then return end
  knock.t=knock.t-dt
  if knock.t>0 then return end
  knock.say,knock.wait,knock.open=min(5,knock.n),.1,knock.n==3 and not C.flag 'knock' or nil
  if not C.flag 'knock' and knock.n~=3 then G.say(knock.n==1 and 'One knock comes back out of the stone.' or 'The stone gives the knocks back, all of them.') end
  knock.n=0
end
-- A lamp of paper comes over the sea in some nights and lands on the east beach.
local paper={}
I.paper=paper
acts.paperlamp={label='Take the lamp',r=2,able=function() return paper.on and paper.high<8 end,use=function(h,q)
  paper.on,paper.done=nil,C.day()
  G.sound('coin')
  if C.flag 'paperlamp' then G.say('Another lamp from the other shore. You let its light burn out.') h.mana=min(h.maxMana,h.mana+30) return end
  G.say('A note sticks to the paper: we are well, the nets are full, do not look for us.',GOLD)
  C.hand(G.item('moon_pearl',1)) C.found 'paperlamp'
end}
local function drift(dt)
  local h=G.hero
  local q=C.paperlamp
  local t=G.hour()
  if paper.on then
    paper.t=min(1,paper.t+dt/26)
    local u=paper.t
    paper.x,paper.y=q.x+.5+(1-u)*22,q.y+.5-(1-u)*9+sin(u*17)*.7*(1-u)
    paper.high=(1-u)*62+3
    if t>5 and t<19 then paper.on=nil end
    return
  end
  if (t>20.2 or t<4) and paper.done~=C.day() and (h.x-q.x)^2+(h.y-q.y)^2<20*20 then paper.on,paper.t=true,0 paper.x,paper.y,paper.high=q.x+22,q.y-9,62 end
end
-- Seven gates, from the lowest to the highest, in one night. Each gate gives a light to who passes it in this order.
local gates={n=0,t=0}
I.gates=gates
local function pass(dt)
  local h=G.hero
  if gates.n>0 then
    gates.t=gates.t-dt
    if gates.t<=0 or not G.night() then gates.n=0 return end
  end
  if not G.night() or h.boat or h.mount then return end
  for i=1,7 do local q=P.gates[i]
    if (q[1]-h.x)^2+(q[2]-h.y)^2<1.4 and i~=gates.last then
      gates.last=i
      if i==gates.n+1 then
        gates.n,gates.t=i,i<7 and 60 or 200
        G.sound('lamps_chime',nil,.8,.8*2^((({0,2,4,7,9,12,14})[i])/12)) G.burst(q[1],q[2],World.z(q[1],q[2])+44,12,255,190,110,1.6,{up=14,life=1.2,fall=18})
        if i==7 and not C.flag 'gates' then
          G.say('Seven lights stand over the way behind you. Something hangs on the last gate.',GOLD)
          C.hand(G.relic('gate_charm')) C.found 'gates'
        end
      elseif i>1 and gates.n>0 then gates.n=0 G.sound('lamps_chime',nil,.4,.5)
      elseif i==1 then gates.n,gates.t=1,60 G.sound('lamps_chime',nil,.8,.8) end
    end
  end
  if gates.last then local q=P.gates[gates.last] if (q[1]-h.x)^2+(q[2]-h.y)^2>5 then gates.last=nil end end
end

-- The gate of the closed valley. A later part of the game calls C.valley(true) to open it.
acts.valegate={label='Look',r=2.6,wide=1,able=function() return not C.state.valley end,use=function()
  G.say('Eight knots hold this gate, and each one is as thick as an arm. Nothing moves behind it.')
end}
function C.valley(open)
  local g=World.places.eight_valley.gate
  C.state.valley=open and true or nil
  for y=g[2],g[4] do World.set(g[1],y,not open and 'blocker' or nil) end
end

-- Rags with lamp oil make the next arrows burn.
local OIL=6
local flame={255,140,60,54,fire=true}
local function oil(s)
  local roll=s.roll
  if not roll then return end
  s.oiled,s.light=true,flame
  s.roll=function(m) local n,o=roll(m) o.fire=(o.fire or 0)+4 return n,o end
end
I.OIL=OIL
-- Put oil on the next n arrows. The save keeps the number.
function I.soak(n) I.oil=n C.set('oil',n>0 and n or nil) end
local last={n=0}
local function shots()
  for i=1,#G.shots do local s=G.shots[i]
    if s.source==G.hero and s.friend and s.sprite=='arrow' and not s.seen then
      s.seen=true
      if (I.oil or 0)>0 then I.soak(I.oil-1) oil(s) if I.oil==0 then G.say('The last oiled arrow leaves the string.') end end
      if G.weapon().id=='lamplight_bow' then
        s.light=flame
        -- Each third arrow on one foe hits harder and goes on through it.
        if last.t==s.target and s.target then last.n=last.n+1 else last.t,last.n=s.target,1 end
        if last.n%3==0 then
          s.through=(s.through or 0)+2
          local roll=s.roll
          if roll then s.roll=function(m) local n,o=roll(m) o.crit=true return n*1.7,o end end
          G.sound('lamps_chime',nil,.5,1.6)
        end
      end
    end
  end
end

function I.game(game,k)
  G,World,P,kit=game,require 'world',C.P,k
  raise()
  G.gates.hoard_den=function() return not walks() end
  G.on('phase',function(m) if m.mob=='omukade' then G.act(m,'roar',1.4) G.voice(m,'call',1,true) G.say('She goes below the stones. Watch the ground.',BAD) end end)
  G.on('kill',function(m,source,mine)
    if m.mob~='omukade' then return end
    if walk.m==m then walk.m=nil end
    if I.live==m then I.live=nil end
    if not mine then return end
    if (C.flag 'lamps' or 0)<2 then C.set('lamps',2) G.say('No lights come down the mountain any more. Tidewick wants to hear it.',GOLD) end
  end)
  local slow=0
  G.on('update',function(dt)
    local h=G.hero
    if I.live and (I.live.dead or I.live.gone) then I.live=nil end
    if #G.shots>0 then shots() end
    if h.shade or h.y>=C.LAND then return end
    if h.x>80 or h.y<330 then return end
    slow=slow-dt
    if slow<=0 then slow=.5 watch() end
    alarm(dt)
    -- A hero in the air passes above the gates and the lights of the isle.
    if h.wings or not C.on(P.region) then return end
    answer(dt) drift(dt) pass(dt)
  end)
end
function I.fresh()
  I.live,walk.m,walk.night,paper.on,paper.done=nil,nil,nil,nil,nil
  I.oil=C.flag 'oil' or nil
  if C.state.valley then C.valley(false) end
  knock.n,knock.say,knock.open,gates.n,gates.last,last.n,last.t=0,0,nil,0,nil,0,nil
  raise()
  if C.flag 'cove' then C.take(C.cove) end
end
function I.deeds(M,kit)
  local function near(p) local o=p.offer or {kind='hoard_pillar',label='Break the pillar',pillar=p,x=p.x,y=p.y} p.offer=o return o end
  -- She lies around the pillar, so each blow at her would meet a plate. Close to this pillar, the button of the weapon works on the stone.
  local attack=G.attack
  function G.attack(...)
    local h,m=G.hero,I.live
    local f=m and m.omu
    local p=f and f.shut and f.on
    if p and not p.down and not h.shade and (p.x-h.x)^2+(p.y-h.y)^2<7.8 then
      if not h.gather and h.cool<=0 then G.face(h,p.x,p.y) M.do_.hoard_pillar(near(p)) end
      return
    end
    return attack(...)
  end
  M.do_.hoard_pillar=function(f)
    local p=f.pillar
    kit.work(.62,function()
      if p.down or (G.hero.x-p.x)^2+(G.hero.y-p.y)^2>9 then return false end
      G.face(G.hero,p.x,p.y)
      return not I.chip(p)
    end)
  end
  G.on('focus',function(h,offer)
    if h.shade or h.y<C.LAND or not World.together(h.x,h.y,P.nest[1],P.nest[2]) then return end
    -- Near her, the button of the weapon is for her. It works on a pillar only while she lies around it.
    local m=I.live
    local f=m and not m.dead and m.omu
    local busy=f and f.stage~='sleep' and (m.x-h.x)^2+(m.y-h.y)^2<49
    for i=1,#pillars do local p=pillars[i] if not p.down then
      local d=(p.x-h.x)^2+(p.y-h.y)^2
      if d<7.8 and (not busy or f.shut and f.on==p) then
        offer(sqrt(d)-.6,p.x,p.y,near(p))
      end
    end end
  end)
end
return I
