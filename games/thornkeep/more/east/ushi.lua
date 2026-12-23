-- The ushi-oni: the body of a giant spider with the head and the horns of an ox. Its tongue marks a line on the sand, and then it licks
-- the shadow of the hero, not his body. A hit gives a fever: no wound heals for 20 seconds. A jar of strong wine keeps it calm for one day.
local C=require 'more.east.core'
local R={}
local min,max,sqrt=math.min,math.max,math.sqrt
local rnd=math.random
local G,World
local FEVER=20
R.FEVER=FEVER
R.fever=0
R.top=0                        -- The health of a hero with a fever does not rise above this value.
local clock=0                  -- The clock of the realm in the last frame. A sleep moves it by hours.
local DAY=1440
local tongue
function R.fevered() return R.fever>0 end
function R.infect(h)
  if R.fever<=0 then G.say('It licks your shadow, and you feel it. You burn with fever. No wound heals for 20 seconds.',C.BAD) end
  R.fever,R.top,clock=FEVER,h.hp,G.clock
  G.word(h,'Fever','ffb060') G.sound('east_fever',h)
  C.set('fevers',(C.flag 'fevers' or 0)+1)
end
local function lick(m,t)
  local k=m.deed and m.deed.marks[1]
  local h=G.hero
  if not k then return end
  local s=C.shadow(m)
  -- The mark lies where it was at the blow, so the hero can take his shadow away in time.
  if h.shade or (h.roll or 0)>0 or h.wings or not G.inMark(k,s.x,s.y,.22) or (s.x-m.x)^2+(s.y-m.y)^2>32 then return end
  local n=G.hurt(h,(m.def.lo+m.def.hi)*.35,m,{magic=true})
  if n>0 or not h.dead then R.infect(h) end
end
-- The one of the beach and the one of the cave sleep off the wine for one day.
local function key(m) return m.eastKey end
local function calm(m) local u=key(m) and C.flag(key(m)) return u and G.clock<u or false end
R.calm=calm
function R.update(m,dt)
  if not m.eastKey then
    local best,n=1e9,'cave'
    for k,q in ipairs(C.P.shores) do local d=(q[1]-m.hx)^2+(q[2]-m.hy)^2 if d<best then best,n=d,k end end
    if m.hy>=C.LAND then n='cave' end
    m.eastKey='ushi_'..n
  end
  local w=m.eastWine
  if w then
    if w.done then
      if G.time>w.done then
        m.eastWine=nil
        C.set(m.eastKey,G.clock+DAY)
        C.set('ushi_calm',(C.flag 'ushi_calm' or 0)+1)
        C.once('ushi_wine','It licks the last drop from its nose and lies down. It is calm until tomorrow at this hour.')
        G.word(m,'Calm','9ae05a')
      end
      return true
    end
    w.t=w.t-dt
    if w.jar.empty or w.jar.t<=0 or w.t<=0 then w.jar.by=nil m.eastWine=nil return true end
    m.target=nil
    -- Its tongue also reaches a jar behind a small thing.
    local d=(m.x-w.jar.x)^2+(m.y-w.jar.y)^2
    if d<(m.edge+.9)^2 or w.t<10.5 and d<8 then
      G.face(m,w.jar.x,w.jar.y) w.jar.empty=true
      G.act(m,'drink',2.8) G.sound('greek_gulp',m) w.done=G.time+2.8
    else C.walk(m,w.jar.x,w.jar.y,m.def.speed,dt) end
    return true
  end
  if calm(m) then
    m.side,m.target,m.angry='calm',nil,nil
    m.hold='calm'
    return true
  elseif m.side=='calm' then m.side,m.hold='foe',nil end
  -- It smells an open jar before it sees a hero.
  if m.pose<=0 and not m.wind then
    local J=require('more.greek.core').jars
    for i=1,#J do local j=J[i] if not j.by and not j.empty and (j.x-m.x)^2+(j.y-m.y)^2<100 and World.sight(m.x,m.y,j.x,j.y) then j.by=m m.eastWine={jar=j,t=14} G.word(m,'!','c8a0ff') return true end end
  end
  local h=G.hero
  if m.target==h and not m.wind and m.pose<=0 and G.time>=(m.eastLick or 0) and not h.shade and not h.wings then
    local s=C.shadow(m)
    local d=sqrt((s.x-m.x)^2+(s.y-m.y)^2)
    if d>1.2 and d<4.7 and G.dist(m,h)<5.4 and World.sight(m.x,m.y,h.x,h.y) then
      m.eastLick=G.time+5+rnd()*2
      G.startDeed(m,tongue,s,d)
      C.once('tongue','A line runs over the ground. It does not point at you. It points at your shadow.')
      return true
    end
  end
end
function R.harm(m,n,source)
  -- A blow at the calm one ends the peace.
  if m.side=='calm' and source then C.set(m.eastKey or 'ushi_1',nil) m.side,m.hold,m.target='foe',nil,source end
  return n
end
function R.data(X,kit)
  tongue={id='tongue',act='tongue',form='line',r=4.6,half=.42,kind='blood',time=1.1,rest=.7,dmg=0,hit={leech=false},shape=false,life=.6,sound='east_lick',land=lick}
  R.tongue=tongue
  kit.mob('ushi_oni','Ushi-oni',390,17,27,11,3.4,1.5,1.7,10,30,'foe',{size=4,body=.6,tall=44,xp=175,voice='ushi_oni',light={255,120,60,40},update=R.update,harm=R.harm,drops={{'silk',3,6},{'hide',2,4},{'pearl',1,2,.4},{'sapphire',1,1,.25}},
    deeds={
      {id='gore',act='gore',form='cone',r=2.9,half=.65,time=.97,rest=.6,wait=4,far=2.7,dmg=1.4,push=1.8,throw=true},
      {id='legs',act='heavy',form='circle',from='ahead',r=1.6,time=1.2,rest=.6,wait=4,far=2.8,dmg=1.5,push=.8},
      {id='leap',act='leap',form='circle',from='target',r=1.8,leap=36,time=1.15,rest=.8,wait=9,near=3,far=7,dmg=1.5,push=1.2}}})
end
function R.game(g)
  G,World=g,C.World
  -- Nothing heals a hero with a fever: no potion, no bandage, no rest and no spell.
  local heal=G.heal
  local told=0
  function G.heal(n)
    if R.fever>0 and not G.hero.shade then
      if G.time>told then told=G.time+3 G.float(G.hero,'Fever','ffb060') end
      return 0
    end
    return heal(n)
  end
  G.on('update',function(dt)
    if R.fever<=0 then return end
    local h=G.hero
    if h.shade or h.dead then R.fever=0 return end
    -- A hero who sleeps for some hours sleeps the fever off.
    if G.clock-clock>20 then R.fever=0 else R.fever=max(0,R.fever-dt) end
    clock=G.clock
    if R.fever<=0 then G.say('The fever is over. Your wounds heal again.',C.GOOD) return end
    if h.hp>R.top then h.hp=R.top else R.top=h.hp end
    if rnd()<dt*5 then G.burst(h.x+rnd()*.4-.2,h.y+rnd()*.4-.2,h.z+34,1,255,176,96,.2,{up=12,life=.8,fall=-16}) end
  end)
end
function R.deeds(M)
  -- A cure potion ends the fever at once. A potion or a bandage that heals nothing stays in the pack.
  local use=M.use
  function M.use(it,...)
    local h,d=G.hero,it and C.X.items[it.id]
    if R.fever>0 and d and not h.shade and (d.potion=='heal' or d.heal=='bandage' and not h.poison and not h.bleed) then
      G.say('No '..(d.potion and 'red potion' or 'bandage')..' helps against the fever. It ends in '..math.ceil(R.fever)..' seconds, and a cure potion ends it at once.',C.BAD) G.sound('deny')
      return false
    end
    local before=G.count 'cure_potion'
    local r=use(it,...)
    if R.fever>0 and it and it.id=='cure_potion' and G.count 'cure_potion'<before then R.fever=0 G.say('The cure cools your blood. The fever is over.',C.GOOD) end
    return r
  end
end
function R.fresh() R.fever,R.top=0,0 end
return R
