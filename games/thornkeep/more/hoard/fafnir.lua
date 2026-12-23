-- Fafnir, the wyrm of the hoard. His plates stop most of each blow, and only his belly is soft.
-- He crawls to the water by the same way each time. A hero in the trench across this way can strike the belly from below.
local C=require 'more.hoard.core'
local F={}
local floor,min,max,abs,sqrt,cos,sin,pi=math.floor,math.min,math.max,math.abs,math.sqrt,math.cos,math.sin,math.pi
local rnd=math.random
local GOLD,GOOD,BAD=C.GOLD,C.GOOD,C.BAD
local G,World,P,kit
F.PLATE=.15                    -- The part of a blow that goes through the plates.
F.OPEN=5.5                     -- The seconds that he lies on his side after a great wound.
local THIRST,FIRST=30,20       -- The seconds of a fight before he crawls to the water.
local NAP=24                   -- The seconds of a sleep. Then he crawls to the water, also when nobody is there.
local CRAWL,PASS=3.3,2.2       -- His speed on the way, and his speed above the trench.
local BELLY1,BELLY2=4,12       -- The links of the soft belly.
local HUM=5.6                  -- The reach of the helmet.
F.track=-999                   -- The time when he crawled the last time. show.lua draws the green track.

-- The trench --------------------------------------------------------------------------
local ditch
function F.inside(x,y) return ditch and x>ditch.x and x<ditch.x+ditch.w and y>ditch.y and y<ditch.y+ditch.h end
-- How deep the hero stands, from 0 at the edge to 1.
function F.depth(x,y)
  if not F.inside(x,y) then return 0 end
  return min(1,2.2*min(x-ditch.x,ditch.x+ditch.w-x,y-ditch.y,ditch.y+ditch.h-y))
end
-- The part of the body above the trench: 'neck', 'belly', 'tail' or nil. The second result is the link.
local function above(m)
  local l=m and not m.dead and m.links
  if not l then return end
  local first,soft,last
  for i=0,16 do
    if l[i*3]>ditch.x-.1 and l[i*3]<ditch.x+ditch.w+.1 and l[i*3+1]>ditch.y-.3 and l[i*3+1]<ditch.y+ditch.h+.3 and l[i*3+2]>-2 then
      first=first or i last=i
      if i>=BELLY1 and i<=BELLY2 then soft=soft or i end
    end
  end
  if soft then return 'belly',soft end
  if first then return first<BELLY1 and 'neck' or 'tail',first end
end
F.above=above

-- Blows ----------------------------------------------------------------------------------
local clang=0
local function harm(t,n,source,o)
  if o.hoard then return n end
  local f=t.faf
  if f and f.openT>G.time then if source==G.hero then o.tone='ffb060' end return n*1.35 end
  -- He rears up before he falls on the hero. In this moment the belly shows, and a blow from the front reaches it.
  local d=t.deed
  if d and d.row.id=='fall' and d.t>.15 and source then
    local dx,dy=source.x-t.x,source.y-t.y
    if dx*t.fx+dy*t.fy>.3*sqrt(dx*dx+dy*dy) then o.tone='ffb060' G.word(t,'Belly','ffb060') return n end
  end
  if o.poison then o.poison=nil end o.bleed=nil
  if source and clang<G.time then
    clang=G.time+.3
    local x,y=t.x,t.y
    local link,_,lx,ly=G.wyrm.near(t,source.x,source.y)
    if link then x,y=lx,ly end
    G.sound('hoard_plate',t,.8,.9+rnd()*.2) G.burst(x,y,World.z(x,y)+16,7,255,226,150,2)
    if f and source==G.hero then
      f.vain=f.vain+1
      if f.vain==1 or f.vain==12 and not C.flag 'belly' then G.say(f.vain==1 and 'His plates stop most of the blow.' or C.flag 'orri' and 'Orri spoke of a trench, and of a soft belly.' or 'A trench crosses his way to the water. It is deep enough for a person.') end
    end
  end
  return max(1,n*F.PLATE)
end

-- The venom that runs into the trench.
local function spill(m,time)
  local f=m.faf
  G.mark('line',ditch.x+ditch.w/2,ditch.y,{r=ditch.h,half=ditch.w/2,dx=0,dy=1,kind='venom',time=time,dmg=26,source=m})
  f.poolT=G.time+time+4.5 f.poolAt=G.time+time
end
function F.pool() local m=F.live return m and m.faf and m.faf.poolT>G.time and m.faf.poolAt<=G.time and min(1,(m.faf.poolT-G.time)) or 0 end

-- The great wound from below.
function F.strike()
  local m,h=F.live,G.hero
  local part,link=above(m)
  if part~='belly' or m.faf.struck then
    if part=='neck' then G.say('Not yet. These are the plates of the neck.') elseif part=='tail' then G.say('The tail has plates too. The belly is past.') end
    return false
  end
  local f=m.faf
  f.struck,f.openT,f.stage=true,G.time+F.OPEN,'fight'
  f.thirst=THIRST
  G.wyrm.free(m) m.hold=nil
  if m.deed then G.stopDeed(m) end
  local d=C.X.items[G.weapon().id]
  local lo,hi=d.lo,d.hi
  if d.id~='fists' then lo,hi=G.damage(G.weapon()) end
  local n=215+min(130,(lo+hi)*1.6*(.7+(h.skills[d.skill] or 0)*.0075))
  G.act(h,'heavy',.7,.12)
  m.stun=F.OPEN
  G.wyrm.soft(m,link) G.wyrm.lie(m,true)
  G.sound('hoard_wound',m) G.shake=1
  local x,y=ditch.x+ditch.w/2,h.y
  for i=1,3 do G.burst(x,y+(i-2)*.7,World.z(x,y)+14+i*4,16,150,230,60,3.2,{up=70,life=.9,fall=150}) end
  G.hurt(m,n,h,{hoard=true,pure=true,crit=true,tone='ffda48'})
  if m.dead then return true end
  G.voice(m,'hurt',1.2,true)
  if not C.flag 'belly' then C.set('belly',true) G.say('The belly is soft. Fafnir falls on his side. Strike now.',GOLD) else G.say('Fafnir falls on his side.',GOLD) end
  G.say('His blood burns. Get out of the trench.',BAD)
  spill(m,1.15)
  return true
end

-- The helmet ----------------------------------------------------------------------------------
-- It hums for 1.5 seconds. Then each body near him runs away, and the trench is the only place where the sound does not reach.
local crumbs={up=-6,life=.6,fall=90}
local flee={t=0,dx=0,dy=0}
F.flee=flee
local function hum(m)
  G.sound('hoard_howl',m) G.shake=max(G.shake,.5)
  for i=1,18 do local a=i*pi/9 G.burst(m.x+cos(a)*2,m.y+sin(a)*2,m.z+26,2,255,220,110,3,{up=12,life=.7,fall=10}) end
  for i=1,#G.mobs do
    local e=G.mobs[i]
    if e~=m and not e.dead and (e.x-m.x)^2+(e.y-m.y)^2<HUM*HUM and World.sight(m.x,m.y,e.x,e.y) then e.fear=max(e.fear or 0,3) e.target=nil end
  end
  local h=G.hero
  local dx,dy=h.x-m.x,h.y-m.y
  local d=sqrt(dx*dx+dy*dy)
  if h.shade or d>HUM or (h.roll or 0)>0 then return end
  if F.inside(h.x,h.y) then G.float(h,'The sound passes above you',GOOD) return end
  if not World.sight(m.x,m.y,h.x,h.y) then return end
  flee.t,flee.dx,flee.dy=1.3,dx/max(.1,d),dy/max(.1,d)
  h.casting,h.want,h.gather=nil,nil,nil
  if h.mount and G.getOff then flee.t=1.6 end
  G.float(h,'You run',BAD)
  if not C.flag 'hum' then C.set('hum',true) G.say('Your feet run before you think. The helmet does that.',BAD) end
end
local function run(dt)
  local h=G.hero
  if flee.t<=0 then return end
  flee.t=flee.t-dt
  if h.shade or h.hp<=0 then flee.t=0 return end
  local ox,oy=h.x,h.y
  World.move(h,flee.dx*5.8*dt,flee.dy*5.8*dt,.26)
  if abs(h.x-ox)+abs(h.y-oy)<.02 then
    -- A wall turns the way of a hero who runs.
    flee.dx,flee.dy=-flee.dy,flee.dx
  end
  h.fx,h.fy,h.root,h.cool=flee.dx,flee.dy,max(h.root or 0,.08),max(h.cool,.12)
  h.z=World.z(h.x,h.y)
end

-- His way -------------------------------------------------------------------------------------
-- stage: drink at the water, home on the way to the bed, sleep, fight, go on the way to the water.
local function begin(m)
  local f={stage='fight',thirst=FIRST,openT=-9,poolT=-9,poolAt=0,vain=0,smell=0,idle=0,bumpT=0,t=0,stuckT=0}
  m.faf=f
  F.live=m
  local a,b=P.water,P.bed
  f.home=World.together(m.x,m.y,b[1],b[2]) and m.x>P.den.x0-3 and m.x<P.den.x1+3 and m.y>P.den.y0-3 and m.y<P.den.y1+3
  if f.home and (m.x-a[1])^2+(m.y-a[2])^2<30 then f.stage,f.t='drink',4 m.fx,m.fy=-1,0 end
  return f
end
F.begin=begin
local function wake(m,f)
  if f.stage=='sleep' or not f.tired and f.stage~='fight' then
    G.wyrm.free(m) m.hold=nil
    f.stage,f.thirst,m.target='fight',FIRST,G.hero
    m.hunt=G.time+20
    G.act(m,'roar',1.5) G.voice(m,'call',1,true)
    G.speak(m,f.met and 'You again.' or 'Mine. All of it. Mine.') f.met=true
  end
end
-- Move him to a point. He digs when something holds him for more than a second. Return true at the point.
local function crawl(m,f,x,y,speed,dt)
  local dx,dy=x-m.x,y-m.y
  local d=sqrt(dx*dx+dy*dy)
  if d<.45 then return true end
  local ox,oy=m.x,m.y
  kit.walk(m,dx,dy,min(speed,d/dt),dt)
  -- The body turns to its side to pass a stone, so only a way that gets shorter counts.
  local now=sqrt((x-m.x)^2+(y-m.y)^2)
  if now>d-speed*dt*.35 and (m.slow or 0)<=0 then f.stuckT=f.stuckT+dt else f.stuckT=max(0,f.stuckT-dt*2) end
  if f.stuckT>1.1 then
    f.stuckT=0
    if G.wyrm.dig(m,x,y,{speed=6}) then G.wyrm.burst(m,x,y,{time=.5}) f.dig=true end
  end
end
-- The body on its way pushes who stands in it. The trench is below the body.
local function touch(m,f)
  if f.bumpT>G.time then return end
  local h=G.hero
  if h.shade or F.inside(h.x,h.y) then return end
  local link,d,x,y,r=G.wyrm.near(m,h.x,h.y)
  if not link or d>(r or .5)+.2 or m.links[link*3+2]>22 then return end
  f.bumpT=G.time+.9
  if G.hurt(h,17,m,{})>0 then G.shove(h,h.x-x,h.y-y,1.2) end
end
local function update(m,dt)
  local f=m.faf or begin(m)
  local h=G.hero
  F.live=m
  if f.openT>-9 and f.openT<=G.time then f.openT=-9 G.wyrm.soft(m,nil) G.wyrm.lie(m,nil) G.act(m,'roar',1.2) G.speak(m,'Small. Thing.') end
  if m.under or m.wyrm and m.wyrm.mode=='dig' then return true end
  f.dig=nil
  if not f.home then return end
  local dx,dy=h.x-m.x,h.y-m.y
  local d=sqrt(dx*dx+dy*dy)
  local near=not h.shade and World.together(h.x,h.y,m.x,m.y) and not F.inside(h.x,h.y)
  local seen=near and d<(h.sneak and 2.6 or f.stage=='sleep' and 5 or 6.5)
  if (m.flash or 0)>0 then f.hit=true end
  local s=f.stage
  if s=='drink' then
    f.t=f.t-dt
    m.hold='gnaw'
    if seen or f.hit and not f.tired then f.hit=nil wake(m,f) if f.stage=='fight' then m.hold=nil return end end
    if f.t<=0 then
      m.hold=nil f.stage,f.struck='home',false
      if f.tired and m.hp<m.max then local n=min(m.max-m.hp,m.max*.03) m.hp=m.hp+n G.float(m,'+'..floor(n),GOOD) end
      G.speak(m,f.tired and 'Now. Where is it.' or 'Good water. My water.')
    end
    return true
  elseif s=='home' or s=='go' then
    local goal=s=='go' and P.water or P.bed
    if not f.tired and (seen or f.hit) then f.hit=nil wake(m,f) return end
    f.hit=nil
    -- First he goes to his way, and then along it.
    local x,y=goal[1],goal[2]
    if abs(m.y-y)>.9 and abs(m.x-x)>2 then x=m.x+(x>m.x and 1.4 or -1.4) x=max(P.water[1],min(P.bed[1],x)) end
    local part=above(m)
    if part then F.over=G.time end
    local v=part and PASS or CRAWL
    F.track=G.time
    if crawl(m,f,x,y,v,dt) and x==goal[1] then
      if s=='go' then f.stage,f.t='drink',2.6 m.hold='gnaw' G.sound('splash',m)
      elseif f.tired and near and d<16 or f.tired and F.inside(h.x,h.y) then f.stage,f.tired,f.thirst='fight',nil,THIRST m.target=h m.hunt=G.time+8 G.act(m,'roar',1)
      else f.stage,f.tired,f.t='sleep',nil,NAP m.hold='sleep' end
    end
    touch(m,f)
    m.target=nil
    return true
  elseif s=='sleep' then
    m.hold='sleep'
    if m.hp<m.max then m.hp=min(m.max,m.hp+m.max*.02*dt) end
    if seen or f.hit then f.hit=nil wake(m,f) if f.stage=='fight' then return end end
    f.t=f.t-dt
    if f.t<=0 then
      -- A hero who waits in the trench hears him before he sees him.
      G.wyrm.free(m) m.hold=nil f.stage,f.struck='go',false
      G.act(m,'yawn',1.4) G.voice(m,'call',.6,true)
      if F.inside(h.x,h.y) and not h.shade then G.say(C.flag 'orri' and 'Fafnir leaves his bed. Lie still, as Orri said.' or 'Fafnir leaves his bed. The ground shakes a little.',GOLD) end
    end
    return true
  end
  -- The fight.
  f.hit=nil
  if m.target or near and d<13 then
    f.idle=0
    f.thirst=f.thirst-dt
    if f.thirst<=0 then
      f.stage,f.struck,f.tired,m.wind='go',false,true,nil
      G.speak(m,'Thirst. First the water.') G.voice(m,'call',.8,true)
      G.say(C.flag 'belly' and 'Fafnir crawls to the water.' or 'Fafnir turns away from you. He crawls to the water, over the green track.',GOLD)
      return true
    end
  else
    f.idle=f.idle+dt
    if f.idle>7 then f.idle,f.stage,f.tired=0,'home',nil return true end
  end
  -- He smells a hero who stays in the trench during the fight.
  if F.inside(h.x,h.y) and not h.shade and d<13 then
    f.smell=f.smell+dt
    m.target=nil kit.face(m,h.x,h.y)
    if f.smell>2.4 and f.poolT<G.time then
      f.smell=0 G.act(m,'breath',1.6,.9) G.sound('breath',m) G.speak(m,'I smell you down there.')
      spill(m,1.3)
    end
    return true
  end
  f.smell=max(0,f.smell-dt)
end

function F.data(X,kit)
  kit.mob('fafnir','Fafnir',1300,46,74,20,3.1,1.5,2.4,13,700,'foe',{size=5,body=.78,tall=60,phases={.5},gear=1,gifts=3,xp=760,voice='fafnir',step='step_giant',relic='last_ring',
    boss={lair=true,days=4,title='Who lay down on the gold',away='The gold lies alone for %s of play.',again='The green track is wet again. Fafnir is back.'},
    drops={{'wyrm_blood',1,1},{'hoard_band',1,2},{'scale',4,8},{'ruby',1,3},{'emerald',1,2}}})
  local c=X.creatures.fafnir
  c.update,c.harm=update,harm
  c.deeds={
    {id='bite',act='bite',form='cone',r=3.3,half=.7,time=1.1,rest=.75,wait=4,far=3.1,dmg=1.8,push=.9,throw=true},
    {id='tail',act='sweep',form='cone',r=4,half=1.35,time=1.4,rest=.9,wait=7,far=3.6,dmg=1.6,push=2.2,throw=true,cut=-1,sound='swing'},
    {id='fall',act='heavy',form='circle',from='ahead',r=2.3,time=1.6,rest=1.2,wait=9,far=4.2,dmg=2.4,push=1.2,throw=true,sound='growl'},
    {id='venom',act='breath',mouth={1.9,20},form='cone',r=7.5,half=.4,kind='venom',time=1.55,rest=1.1,wait=8,near=1.8,far=8,dmg=1.8,hit={poison=5},sound='breath'},
    {id='hum',act='roar',form='circle',r=HUM,kind='holy',shape=false,time=1.5,rest=.7,wait=17,far=6,share=.8,dmg=.25,sound='hoard_hum',land=function(m) hum(m) end},
    {id='rain',act='roar',opens=X.slots and 2 or nil,form='circle',n=5,spread=2.6,each=.22,r=1.2,kind='fire',time=1.35,rest=.9,wait=11,far=11,dmg=1.5,sound='hoard_gold',words={'Do you want it? Take it hot.','Count it as it falls.'},below=.5}}
end

function F.game(game,k)
  G,World,P,kit=game,require 'world',C.P,k
  ditch=P.trench
  G.on('phase',function(m) if m.mob=='fafnir' then G.speak(m,'I had two hands once. I need none for you.') G.say('The gold below Fafnir begins to melt.',BAD) G.act(m,'roar',1.4) end end)
  G.on('kill',function(m,source,mine)
    if m.mob~='fafnir' or not mine then return end
    local before=C.flag 'fafnir'
    F.live=nil
    C.set('fafnir',(before or 0)+1)
    F.last={t=1.9,first=not before,home=m.faf and m.faf.home}
  end)
  G.on('update',function(dt)
    run(dt)
    local h=G.hero
    local m=F.live
    if m and (m.dead or m.gone) then F.live,m=nil,nil end
    local q=F.last
    if q then
      q.t=q.t-dt
      if q.t<=0 and not h.shade then
        F.last=nil
        G.open('say',{who='Fafnir',text=q.first and {'So. A small thing in a ditch.','I had a name and two hands. Then I saw the gold, and I lay down on it for one night.','Take the ring. It counts. All night long it counts.'} or {'Again. The gold remembers me longer than you do.'},done=function() if q.home then F.reward(q.first) end end})
      end
    end
    if not m or not World.together(h.x,h.y,m.x,m.y) then return end
    -- The body goes over the trench. Where a wyrm pushes who stands in its way, passes is the time until it does so again.
    if F.inside(h.x,h.y) then h.passes=max(h.passes or 0,G.time+.3) end
    -- The venom in the trench.
    local f=m.faf
    if f and f.poolT>G.time and f.poolAt<=G.time and F.inside(h.x,h.y) and not h.shade then
      f.sting=(f.sting or 0)-dt
      if f.sting<=0 then f.sting=.5 G.hurt(h,7,nil,{pure=true,magic=true}) end
    end
    -- The heart of a hero beats while the body passes above him.
    if F.inside(h.x,h.y) and above(m) then
      f.heart=(f.heart or 0)-dt
      if f.heart<=0 then f.heart=.62 G.sound('hoard_heart') end
      if rnd()<dt*9 then G.burst(ditch.x+rnd()*ditch.w,h.y-1+rnd()*2,World.z(h.x,h.y)+22,1,150,130,110,.6,crumbs) end
    end
  end)
end
function F.reward(first)
  local b=P.bed
  local items=first and {G.item('gold',1250+rnd(300)),G.item('hoard_band',3),G.prize(6,3),G.item('ruby',3),G.item('sapphire',3)} or {G.item('gold',420+rnd(160)),G.item('hoard_band',1),G.prize(5,2)}
  C.trove(b[1],b[2],'The hoard of Fafnir',items)
  G.say(first and 'The hoard lies open in the middle of the bed.' or 'More gold lies in the bed. It is always more.',GOLD)
end
function F.fresh() F.live,F.last,F.track,flee.t=nil,nil,-999,0 end
function F.deeds(M)
  local wait,go={kind='hoard_strike',label='Wait'},{kind='hoard_strike',label='Strike'}
  M.do_.hoard_strike=function() F.strike() G.focusT=0 end
  G.on('focus',function(h,offer)
    local m=F.live
    if h.shade or not m or not F.inside(h.x,h.y) then return end
    local part=above(m)
    if not part or m.faf.struck then return end
    local o=part=='belly' and go or wait
    o.x,o.y=h.x,h.y
    offer(.01,h.x,h.y,o)
  end)
  -- The button of the weapon does the same in the trench.
  local attack=G.attack
  function G.attack(...)
    local h,m=G.hero,F.live
    if m and not h.shade and F.inside(h.x,h.y) and not m.faf.struck and above(m)=='belly' then return F.strike() end
    return attack(...)
  end
end
return F
