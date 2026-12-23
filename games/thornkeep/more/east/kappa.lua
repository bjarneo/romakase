-- The kappa: a wrestler of the streams with a dish of water on its head. The water is its strength. Before it wrestles, it stamps and
-- opens its arms. A hero who bows in this moment makes it bow too, and then the water runs out and it is weak for 6 seconds.
-- A cucumber ends the fight in peace. After that it teaches a trick for bones.
-- m.east holds its state: st is swim, land, shore or peace, greet the end of its greeting, weak the end of its weakness.
local C=require 'more.east.core'
local R={}
local floor,min,max,abs,sqrt,sin,cos,pi=math.floor,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.pi
local rnd=math.random
local G,World
local GREET,WEAK,AGAIN=2.4,6,9
R.WEAK=WEAK
local drops={up=40,life=.6,fall=150}
local function state(m)
  local q=m.east
  if not q then
    q={st=m.boat and 'swim' or 'land',next=0,turn=0}
    m.east=q
    if C.flag 'kappa' then m.side='calm' end
  end
  return q
end
local function splash(m,n) G.sound('splash',m) G.burst(m.x,m.y,m.z+4,n or 14,170,226,240,2.2,drops) end
-- A jump between the water and the land. The bank does not stop it.
local function over(m,q,x,y,to)
  G.stopDeed(m)
  q.fly={x0=m.x,y0=m.y,z0=m.z,x1=x,y1=y,z1=World.z(x,y),t=0,time=.62,to=to}
  G.face(m,x,y) G.act(m,'leap',.8,.62)
  if q.st=='swim' then splash(m) end
  m.hold=nil
end
local function fly(m,q,dt)
  local f=q.fly
  f.t=f.t+dt
  local u=min(1,f.t/f.time)
  m.x,m.y,m.z=f.x0+(f.x1-f.x0)*u,f.y0+(f.y1-f.y0)*u,f.z0+(f.z1-f.z0)*u
  m.hop=sin(u*pi)*20
  if u<1 then return true end
  m.hop,q.fly=nil,nil
  q.st=f.to
  if f.to=='swim' then m.boat,m.hold=true,'swim' splash(m) else m.boat=nil q.next=0 end
  return true
end
-- The closest free ground to a place, and the closest open water. On land it looks for a place that the player sees: the hero hides
-- what stands behind him.
local function bank(m,x,y,water)
  local best,u,v=1e9
  local h=G.hero
  for r=0,9 do for k=0,max(0,r*8-1) do
    local a=r==0 and 0 or k/(r*8)*2*pi
    local p,q=x+cos(a)*r*.5,y+sin(a)*r*.5
    if World.clear(p,q,m.r+.05,water or nil) then
      local d=(p-m.x)^2+(q-m.y)^2
      if d<42 then
        if not water then
          local a,b=h.x-p,h.y-q
          if abs(a-b)<1.2 and a+b>0 and a+b<5 then d=d+9 end
          if a*a+b*b<2.6 then d=d+5 end
        end
        if d<best then best,u,v=d,p,q end
      end
    end
  end if u and (water or r>5) then break end end
  return u,v
end
local function home(m) local best,p=1e9 for _,s in ipairs(C.P.brook.spots) do local d=(s[1]-m.x)^2+(s[2]-m.y)^2 if d<best then best,p=d,s end end return p,best end
local function swim(m,q,dt)
  m.boat,m.hold=true,'swim'
  m.target=nil
  local h=G.hero
  local d=G.dist(m,h)
  if not h.shade and not h.boat and not h.wings and d<6.2 and not (q.rest and G.time<q.rest) and World.sight(m.x,m.y,h.x,h.y) then
    -- It comes out on the side of the hero, two steps before him.
    local k=min(1,2.6/max(.1,d))
    local x,y=bank(m,h.x+(m.x-h.x)*k,h.y+(m.y-h.y)*k)
    if x then over(m,q,x,y,m.side=='calm' and 'shore' or 'land') m.met=true G.voice(m,'call',1,true) return true end
  end
  q.turn=q.turn-dt
  if q.turn<=0 or not q.x then
    q.turn=2+rnd()*3
    local p=home(m)
    local a,r=rnd()*2*pi,rnd()*2.6
    q.x,q.y=p[1]+cos(a)*r,p[2]+sin(a)*r
  end
  if (q.x-m.x)^2+(q.y-m.y)^2>.2 then G.walk(m,q.x-m.x,q.y-m.y,1.5,dt) end
  if d<14 and rnd()<dt*1.5 then G.burst(m.x,m.y,m.z+2,1,190,232,244,.5,drops) end
  return true
end
local function back(m,q)
  local p,d=home(m)
  if d>140 then return false end
  local x,y=bank(m,p[1],p[2],true)
  if not x then x,y=bank(m,m.x,m.y,true) end
  if x then over(m,q,x,y,'swim') q.rest=G.time+4 return true end
  return false
end
-- The hero bowed. The good manners of a kappa are stronger than its wish to win.
function R.bowed(m)
  local q=state(m)
  if m.dead or q.fly or q.st~='land' or q.weak or not q.greet or G.time>q.greet+.5 then return false end
  G.stopDeed(m)
  q.greet=nil
  q.bowT=G.time+.85
  q.weak=G.time+1.5+WEAK
  m.wind=nil
  G.face(m,G.hero.x,G.hero.y)
  G.act(m,'bow',1.5)
  G.sound('east_wood',m)
  C.set('bowed',(C.flag 'bowed' or 0)+1)
  return true
end
local function weak(m,q)
  if q.bowT and G.time>=q.bowT then
    q.bowT=nil m.extra=1
    splash(m,20)
    G.word(m,'Weak','ffda48')
    C.once('dish','It bows too. The water runs out of its dish, and its knees shake.')
  end
  if G.time<q.weak then if not q.bowT and m.pose<=0 then m.hold='weak' end return true end
  q.weak,m.hold=nil,nil
  G.act(m,'refill',1.1) m.extra=0
  G.sound('east_drip',m)
  q.next=G.time+AGAIN m.cool=1
  return true
end
function R.greeting(m) local q=m.east return q and q.greet and G.time<q.greet and not m.dead end
-- Peace. A kappa at peace sits at the bank when the hero comes.
local function peace(m)
  local q=state(m)
  G.stopDeed(m)
  q.greet,q.weak,q.bowT=nil,nil,nil
  m.side,m.target,m.angry,m.wind,m.hold='calm',nil,nil,nil,nil
  m.extra=0
  q.st,q.eat='shore',G.time+2.3
  G.face(m,G.hero.x,G.hero.y)
  G.act(m,'eat',2.3) G.sound('eat',m)
  for _,o in ipairs(G.mobs) do if o~=m and o.mob=='kappa' and not o.dead then o.side,o.target='calm',nil end end
  local first=not C.flag 'kappa'
  C.set('kappa',true)
  G.word(m,'Peace','9ae05a')
  if first then G.say('It holds the cucumber with both hands. The fight is over, and it looks at you like at an old friend.',C.GOOD) G.hero.honour=G.hero.honour+6 end
end
R.peace=peace
-- Give a cucumber to the closest kappa. Return true when one took it.
function R.offer(h)
  local best,m=6.5
  for _,o in ipairs(G.mobs) do
    if o.mob=='kappa' and not o.dead then local d=G.dist(o,h) if d<best and World.sight(h.x,h.y,o.x,o.y) then best,m=d,o end end
  end
  if not m then return false end
  local q=state(m)
  if q.fly then return false end
  if m.side=='calm' and C.flag 'fed'==C.today() then G.say('It pats its belly. One cucumber on a day is enough.',C.PALE) return true end
  G.take('cucumber',1) G.act(h,'throw',.5)
  C.set('fed',C.today())
  if q.st=='swim' then
    local x,y=bank(m,h.x+(m.x-h.x)*.4,h.y+(m.y-h.y)*.4)
    if x then over(m,q,x,y,'shore') q.food=true else peace(m) end
  else peace(m) end
  return true
end
function R.update(m,dt)
  local q=state(m)
  if q.fly then
    fly(m,q,dt)
    if not q.fly and q.food then q.food=nil peace(m) end
    return true
  end
  if q.st=='swim' then return swim(m,q,dt) end
  local h=G.hero
  local d=G.dist(m,h)
  if m.side=='calm' then
    m.target=nil
    if q.eat then if G.time<q.eat then return true end q.eat=nil end
    if d>8 or h.shade then if m.pose<=0 and back(m,q) then return true end m.hold='sit' return true end
    if d<5 then G.face(m,h.x,h.y) end
    if m.pose>0 then return true end
    if q.wave==nil then q.wave=true G.act(m,'wave',1.6) G.voice(m,'call',.8,true) return true end
    m.hold='sit'
    q.turn=q.turn-dt
    if q.turn<=0 then q.turn=4+rnd()*5 m.hold=nil G.act(m,({'laugh','look','tip','scratch'})[rnd(4)],1.7) end
    return true
  end
  if q.weak then return weak(m,q) end
  if h.shade or h.wings or d>13 or h.boat then if m.pose<=0 and back(m,q) then return true end return end
  if q.greet then
    G.face(m,h.x,h.y)
    if G.time<q.greet then return true end
    q.greet=nil q.next=G.time+AGAIN
    m.target,m.alert=h,20
    G.voice(m,'call',1,true)
    return true
  end
  if m.pose<=0 and not m.wind and G.time>=q.next and d<5.4 and d>.9 and World.sight(m.x,m.y,h.x,h.y) then
    q.greet=G.time+GREET
    m.hold=nil
    G.face(m,h.x,h.y)
    G.act(m,'threat',GREET) G.sound('east_stamp',m)
    G.burst(m.x,m.y,m.z+2,8,176,196,150,1.6,{up=22,life=.5})
    C.once('greeting','It stamps, opens its arms and waits. It looks like a greeting before a fight.')
    return true
  end
end
function R.harm(m,n,source)
  local q=state(m)
  if m.side=='calm' then
    if source~=G.hero then return 0 end
    m.side='foe' q.st='land' m.hold=nil q.eat=nil
    G.say('It looks at you, and then at the cucumber. Then it puts the cucumber away.',C.BAD)
    C.set('kappa',nil)
  end
  if q.greet and source then q.greet=nil q.next=G.time+AGAIN C.once('rude','You strike in the middle of its greeting. It finds that rude.',C.BAD) end
  if q.weak and not q.bowT then return n*2 end
  return n
end
function R.data(X,kit)
  kit.mob('kappa','Kappa',165,10,17,9,3.9,1.1,1.5,8,42,'foe',{size=2,xp=74,voice='kappa',swim=true,update=R.update,harm=R.harm,drops={{'fish',1,3},{'pearl',1,1,.3}},
    deeds={
      {id='grab',act='grab',form='cone',r=2,half=.6,kind='water',time=.81,rest=.5,wait=4,far=1.9,dmg=1.2,hit={magic=false,push=2.4}},
      {id='slam',act='heavy',form='circle',from='ahead',r=1.2,time=1.01,rest=.5,wait=4,far=2,dmg=1.5,push=1.2},
      {id='stomp',act='stomp',form='circle',r=2.1,time=1,rest=.5,wait=7,far=2,dmg=1,push=1},
      {id='leap',act='leap',form='circle',from='target',r=1.2,leap=26,time=.95,rest=.5,wait=6,near=2.2,far=5,dmg=1.2,push=.8}}})
end
function R.game(g)
  G,World=g,C.World
  G.on('spawn',function(m) if m.mob=='kappa' then m.boat=World.clear(m.x,m.y,m.r,true) or nil state(m) if m.boat then m.hold='swim' end end end)
  G.on('bow',function(h,with)
    for _,m in ipairs(G.mobs) do if m.mob=='kappa' and not m.dead and G.dist(m,h)<5.6 and C.front(h,m.x,m.y)>.3 and R.bowed(m) then return end end
    -- A friend always bows back. It holds one hand on its dish.
    for _,m in ipairs(G.mobs) do if m.mob=='kappa' and m.side=='calm' and not m.dead and m.east and m.east.st=='shore' and G.dist(m,h)<5 then m.hold=nil G.act(m,'tip',1.6) end end
  end)
  -- The trick for bones: a bandage gives 60 percent more health, and it closes each wound.
  local bound=0
  G.on('update',function()
    local h=G.hero
    if h.bandage then bound=h.bandage
    elseif bound>0 then
      if bound<.1 and C.flag 'bones' and not h.shade then
        G.heal((16+h.skills.healing*.55+h.stat.wit*.1)*.6)
        h.bleed,h.root=nil,0
        G.burst(h.x,h.y,h.z+16,8,150,230,170,1)
      end
      bound=0
    end
  end)
end
local function talk(f)
  local m,h=f.mob,G.hero
  G.face(h,m.x,m.y)
  m.name='The kappa'
  if not C.flag 'bones' then
    C.say(m,{'You bow. You bring green things. You are not like the man with the boat.','I pull arms out, for fun. So I know how arms go in again. Wrestlers must know both.','Give me your hand. Bend here. No, here. Hear it? That is a good sound.','Now bind it like this, from the thumb to the heart. Wounds close faster. Tell nobody that I am nice.'},
      {done=function() C.set('bones',true) G.act(m,'laugh',1.6) G.say('You know the trick for bones now. A bandage gives 60 percent more health and closes each wound.',C.GOLD) G.sound('triumph') end})
    return
  end
  if C.flag 'fish'~=C.today() then
    C.say(m,{({'I sat on a fish for you.','The brook was loud today. I told it to be quiet.','Do you want to wrestle? Only a little? No?','My dish is full. I carried it with great care.'})[rnd(4)],'Here. Fish. They are not green, but nobody is perfect.'},{done=function() C.set('fish',C.today()) C.hand(G.item('fish',3)) end})
  else C.say(m,{({'Cucumber? No? Then look at the water with me.','I won against a horse once. The horse says something else.','The market comes on each fourth evening. I go there with a hat.'})[rnd(3)]}) end
end
function R.deeds()
  local B=require 'more.east.bow'
  local bow={kind='east',label='Bow',name='Kappa',soon=function(f) return B.ready(G.hero) and R.greeting(f.mob) end,run=function(f) B.greet(f.mob) end}
  local say={kind='east',label='Talk',name='The kappa',run=talk}
  G.on('focus',function(h,offer)
    for i=1,#G.mobs do
      local m=G.mobs[i]
      if m.mob=='kappa' and not m.dead then
        local d=G.dist(m,h)
        if R.greeting(m) and d<5.6 and B.ready(h) then bow.mob,bow.x,bow.y=m,m.x,m.y offer(.05,m.x,m.y,bow) return end
        if m.side=='calm' and d<2.2 and m.east and m.east.st=='shore' and not m.east.fly and not m.east.eat then say.mob,say.x,say.y=m,m.x,m.y offer(d,m.x,m.y,say) return end
      end
    end
  end)
end
function R.fresh() end
return R
