-- The penghou: a black dog with a pale face that lives in a very old tree. After the second blow of the hatchet, red drops run down
-- the bark. A hero who stops is safe and gets a gift. A hero who goes on meets the dog.
local C=require 'more.east.core'
local R={}
local floor,min,max,abs=math.floor,math.min,math.max,math.abs
local rnd=math.random
local G,World
local WAIT=4.5                 -- The tree waits this long after the second blow. Then it knows that the hero stopped.
R.WAIT=WAIT
R.trees={}                     -- t: n, x and y of the middle, blows, red, m
local red={up=8,life=.9,fall=70}
local leaf={up=30,life=1.1,fall=16}
local function put(t,name) if World.name(World.at(t.x,t.y))~=name then World.set(floor(t.x),floor(t.y),name) end end
-- The place for the dog. r is its distance from the middle of the tree.
local function beside(t,r)
  local h=G.hero
  local a=math.atan2(h.y-t.y,h.x-t.x)
  -- A free place near the hero that the player sees: nothing stands between it and the bottom of the screen.
  local best,u,v=-1e9
  for k=0,23 do
    local b=a+k*math.pi/12
    for j=0,3 do
      local x,y=t.x+math.cos(b)*(r+j*.35),t.y+math.sin(b)*(r+j*.35)
      local l=math.sqrt((x-h.x)^2+(y-h.y)^2)
      if l>1 and World.clear(x,y,.36) then
        local n=-l*.6+(x-t.x+y-t.y)*.5
        for o=0,2 do for q=0,1 do
          if World.block[World.at(floor(x+o+q),floor(y+o+1))]>0 then n=n-1.5+o*.4 end
        end end
        -- The hero himself hides what stands behind him.
        if abs((h.x-x)-(h.y-y))<1.1 and h.x+h.y>x+y then n=n-2 end
        if n>best then best,u,v=n,x,y end
      end
    end
  end
  if u then return u,v end
  return G.place(h.x+(h.x-t.x)*.4,h.y+(h.y-t.y)*.4,.4)
end
local function calm(t) t.blows,t.red,t.at=0,nil,nil put(t,'oldcamphor') end
local gifts={
  function() C.hand(G.relic 'bark_charm') end,
  function() C.hand(G.item('emerald',2)) end,
  function() C.hand(G.item('log',12)) C.hand(G.item('heal_potion',3)) end,
  function() C.hand(G.item('emberbloom',8)) C.hand(G.item('gold',180)) end}
-- The dog comes out in peace.
local function thanks(t)
  local x,y=beside(t,1.75)
  local m=G.spawn('penghou',x,y,{side='calm',eastTree=t,gift=0})
  t.m=m
  G.face(m,G.hero.x,G.hero.y)
  G.act(m,'gift',2) G.sound('east_bark',m) G.voice(m,'call',.7,true)
  G.burst(t.x,t.y,World.z(t.x,t.y)+34,16,120,150,70,2,leaf)
  C.set('tree'..t.n,true) C.set('stopped',(C.flag 'stopped' or 0)+1)
  G.hero.honour=G.hero.honour+5
  m.eastGift=G.time+1.1
  -- The wood knows its soul. The wild foes near the tree go away.
  for i=1,#G.mobs do
    local q=G.mobs[i]
    if q~=m and not q.dead and not q.pet and not q.boss and (q.side=='foe' or q.side=='hunter') and G.dist(q,m)<9 then q.target,q.wind,q.fear=nil,nil,max(q.fear or 0,9) end
  end
end
-- It breaks out of the trunk, and the tree falls.
local function anger(t)
  local h=G.hero
  local x,y=beside(t,1.6)
  local thing=require('defs').things.oldcamphor
  t.blows,t.red=0,nil
  put(t,'oldcamphor')
  World.swap(floor(t.x),floor(t.y),'stump',1500)
  G.topple(t.x,t.y,thing,t.x-h.x,t.y-h.y) G.sound('fall') G.shake=min(1,G.shake+.3)
  G.burst(t.x,t.y,World.z(t.x,t.y)+16,30,90,66,44,3,leaf)
  local m=G.spawn('penghou',x,y,{target=h,alert=30,eastTree=t})
  t.m=m m.met=true m.cool=1
  G.act(m,'burst',1.1) G.voice(m,'call',1,true)
  C.set('felled',(C.flag 'felled' or 0)+1)
  G.say('The trunk breaks open. Somebody lived in there.',C.BAD)
end
function R.chop(t)
  local h=G.hero
  local d=C.X.items[G.weapon().id]
  if not d.chop and G.count 'hatchet'==0 and G.count 'axe'==0 then G.say('You need a hatchet or an axe.',C.BAD) G.sound('deny') return end
  C.mkit.work(.85,function()
    if World.name(World.at(t.x,t.y))~=(t.red and 'oldcamphor_red' or 'oldcamphor') then return false end
    t.blows=(t.blows or 0)+1 t.at=G.time
    G.sound('chop') G.burst(t.x+(h.x-t.x)*.4,t.y+(h.y-t.y)*.4,World.z(t.x,t.y)+12,7,130,96,62,3)
    G.train('forestry',30)
    if t.blows==2 then
      t.red=G.time
      put(t,'oldcamphor_red')
      G.sound('east_sigh',t) G.burst(t.x+(h.x-t.x)*.4,t.y+(h.y-t.y)*.4,World.z(t.x,t.y)+20,14,200,24,36,1,red)
      G.say('Red drops run down the bark. The tree breathes out.',C.BAD)
      return false
    elseif t.blows>=3 then anger(t) return false end
    return true
  end)
end
function R.update(m,dt)
  local t=m.eastTree
  if m.side~='calm' then
    if not m.target and t and C.far(m,t)>200 then m.hx,m.hy=t.x,t.y+1 end
    return
  end
  -- The thankful one: it lays a gift down, sits for a moment and goes back into the bark.
  m.target=nil
  if m.eastGift and G.time>=m.eastGift then
    m.eastGift=nil
    G.say('A black dog with a pale face looks at you for a long time. It puts something before your feet.',C.GOLD)
    gifts[t and t.n or 1]() G.sound('triumph')
    m.eastSit=G.time+5
  elseif m.eastSit then
    m.hold='sit'
    if G.time>m.eastSit then
      m.eastSit,m.hold=nil,nil m.eastGo=G.time+1.2
      G.act(m,'root',1.4) G.sound('east_bark',m)
    end
  elseif m.eastGo and G.time>m.eastGo then
    G.burst(m.x,m.y,m.z+12,22,96,120,60,1.8,leaf)
    if t then t.m=nil calm(t) end
    C.remove(m)
  end
  return true
end
-- A hero who strikes at the thankful one gets a fight.
function R.harm(m,n,source) if m.side=='calm' and source==G.hero then m.side,m.hold,m.eastSit,m.eastGift='foe',nil,nil,nil m.target=source end return n end
function R.data(X,kit)
  kit.mob('penghou','Penghou',235,14,22,8,4.3,1.1,1.8,11,0,'foe',{size=3,xp=120,voice='penghou',light={120,210,120,30},update=R.update,harm=R.harm,drops={{'log',4,9},{'hide',1,3},{'emerald',1,1,.3}},
    deeds={
      {id='bite',act='bite',form='cone',r=2.2,half=.7,time=.87,rest=.4,wait=4,far=2.1,dmg=1.5},
      {id='leap',act='leap',form='circle',from='target',r=1.5,leap=30,time=1.05,rest=.7,wait=6,near=2.2,far=6.5,dmg=1.6,push=1},
      {id='roots',act='root',form='circle',from='target',track=true,r=1.5,kind='thorns',time=1.2,rest=.7,wait=9,near=1.6,far=8,dmg=.9,hit={poison=false,root=1.1},sound='east_bark'},
      {id='twigs',act='shake',form='ring',r=3,r0=.9,kind='thorns',time=1.1,rest=.6,wait=9,far=2.6,dmg=.8,hit={poison=false,root=false,push=1}}}})
  kit.add('bark_charm','Charm of Old Bark','bark_charm','jewel',540,.1,{slot='charm',named=true,fixed={hp=25,might=4,regen=2},text='It is warm on the side that lies on your chest.'})
end
function R.game(g)
  G,World=g,C.World
  for n,q in ipairs(C.P.trees) do R.trees[n]={n=n,x=q.x+.5,y=q.y+.5,blows=0} end
  C.acts.oldtree={r=2.2,wide=.5,label='Chop',able=function(h,q)
    local t=R.trees[q.n]
    if t.m and not t.m.dead and not t.m.gone then return false end
    if World.name(World.at(t.x,t.y))=='stump' then return false end
    q.offer.label=C.flag('tree'..t.n) and 'Touch the bark' or t.blows>=2 and 'Chop on' or 'Chop'
    return true
  end,use=function(f)
    local t=R.trees[f.find.n]
    if not C.flag('tree'..t.n) then R.chop(t) return end
    local h=G.hero
    G.act(h,'raise',1)
    if C.flag('touch'..t.n)==C.today() then G.say('The bark is warm. The tree breathes slowly.',C.PALE) return end
    C.set('touch'..t.n,C.today())
    G.heal(h.max*.4) h.poison,h.poisonT,h.bleed=nil,0,nil
    G.sound('heal') G.burst(h.x,h.y,h.z+16,16,150,230,120,1.6,leaf)
    G.say('Two pale eyes open in the bark and close again. Your wounds hurt less.',C.GOOD)
  end}
  G.on('update',function()
    for i=1,#R.trees do
      local t=R.trees[i]
      local m=t.m
      if m and (m.dead or m.gone) then
        t.m=nil
        -- The hero left before the dog gave its gift. The tree waits for him again.
        if m.gone and not m.dead and m.eastGift then C.set('tree'..t.n,nil) C.set('stopped',(C.flag 'stopped' or 1)-1) end
        if t.red then calm(t) end
      end
      if t.red then
        local d=C.far(t,G.hero)
        if rnd()<.03 and d<200 then G.burst(t.x+.35,t.y+.35,World.z(t.x,t.y)+22,1,200,24,36,.2,red) end
        if not t.m and t.blows==2 and G.time-t.at>WAIT then
          if d<64 and not G.hero.shade and not G.hero.gather then thanks(t) t.blows=0
          elseif d>=64 and G.time-t.at>30 then calm(t) end
        end
      elseif t.blows==1 and G.time-(t.at or 0)>30 then t.blows=0 end
    end
  end)
end
function R.fresh() for _,t in ipairs(R.trees) do t.blows,t.red,t.at,t.m=0,nil,nil,nil put(t,World.name(World.at(t.x,t.y))=='stump' and 'stump' or 'oldcamphor') end end
return R
