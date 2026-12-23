-- The three great foes of the long hunt: Old Scree in Copper Pass, Hrym of the Ice in Frostmark and the Drowned Queen in Night Fen.
-- Each fight has one rule, and the body of the foe shows it.
--   Old Scree      Plates of rock stop your blade. After his great blow he kneels, and then his back is soft. He loses a plate with each
--                  fifth of his health, and a body with fewer plates takes more. He sleeps as a hill with a tree on it.
--   Hrym           A shield of ice stops each blow from the front. Fire breaks it soon, heavy blows break it late, and his back is free.
--   Drowned Queen  In the dark she is mist, and a blade goes through her. In the light she has a body. Four braziers stand around her
--                  pool. She puts one of them out, again and again, and the hero lights it again. A torch and the spell Lantern work too.
-- Three people of the region come when the fight starts. They fall down, they stand up again, and they go home after the fight.
local V={}
local sin,cos,pi,max,min,abs,sqrt,atan2,floor=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.sqrt,math.atan2,math.floor
local rnd=math.random
local C=require 'more.longhunt.core'
V.list={
  {id='old_scree',region='Copper Pass',arena='scree',item='heart_of_scree',town='Copperholt',c='d8b070'},
  {id='hrym',region='Frostmark',arena='hrym',item='hrym_axe',town='Whitepike',c='bfe8ff'},
  {id='drowned_queen',region='Night Fen',arena='queen',item='tide_crown',town='Fenwatch',c='8fe0d0'}}
V.of={} for i,q in ipairs(V.list) do q.n=i V.of[q.id]=q end
V.PLATE={.34,.44,.56,.72,.9}         -- The part of a blow that goes through 5, 4, 3, 2 and 1 plates.
V.SHIELD=16                          -- What the ice shield holds. A blow of iron takes 1, a very heavy one takes 2, a blow of fire takes 4, and a torch of a helper takes 0.7.
V.MIST=.12                           -- The part of a blow that touches mist.
V.LIGHT=.35                          -- The light that gives the queen a body. A brazier gives it within 3 tiles.
local G
local function dist(a,b) return sqrt((a.x-b.x)^2+(a.y-b.y)^2) end
local function mean(m) return (m.def.lo+m.def.hi)/2 end
local function word(m,text,hex,wait) if G.time>=(m.partT or 0) then m.partT=G.time+(wait or 1.7) G.word(m,text,hex) return true end end

function V.creatures(X,kit)
  local X_C,mob=X.creatures,kit.mob
  local function great(id,name,hp,lo,hi,ar,speed,time,reach,gold,o)
    o.boss={days=5,title=o.title,lair=true,again=name,away=o.away} o.title,o.away=nil,nil
    o.gear,o.gifts,o.relic,o.great,o.force=1,3,V.of[id].item,true,false
    mob(id,name,hp,lo,hi,ar,speed,time,reach,o.sight or 12,gold,'foe',o)
  end
  great('old_scree','Old Scree',1200,34,52,16,2.4,1.7,3.2,620,{size=6,body=1,tall=96,title='The Mountain that Stood Up',away='The hill lies in other stones now. It stands up again in %s of play.',
    voice='stone',pitch=.6,xp=620,stone=true,phases={.6,.3,words={[2]='Old Scree breaks a piece out of the ground, and he looks at you.',[3]='The tree on the shoulder of Old Scree shakes. He has only a few plates left.'}},
    drops={{'silver_ore',6,10},{'iron_ore',8,14},{'ruby',1,2},{'sapphire',1,2}},deeds={
    {id='slam',act='heavy',form='circle',from='ahead',r=3,time=1.8,rest=3,wait=8,far=5,dmg=2,push=2.4,throw=true,land=function(m) V.kneel(m,2.9) end},
    {id='throw',act='throw',opens=2,form='circle',from='target',r=1.7,n=3,spread=2.8,each=.25,cast='rock',time=1.6,rest=.9,wait=8,near=3,far=12,dmg=1.5,push=1.4},
    {id='stomp',act='stomp',form='ring',r=5.6,r0=2.4,time=1.6,rest=.9,wait=9,far=5.8,dmg=1.5,push=1.4},
    {id='arm',act='sweep',form='cone',r=4.6,half=.95,time=1.45,rest=.8,wait=6,far=4.4,dmg=1.5,push=2.4,throw=true},
    {id='slide',act='heavy',phase=3,opens=3,form='line',r=9,half=1.1,time=1.7,rest=1.1,wait=10,near=1.5,far=10,dmg=1.8,push=2,throw=true,sound='lh_rocks'}}})
  great('hrym','Hrym of the Ice',1350,34,50,16,2.9,1.6,3,640,{size=6,body=.85,tall=92,sight=9,cold=8,title='The Shield of the White North',away='The ice closes over his bed. He comes back in %s of play.',
    voice='giant',pitch=.72,xp=660,phases={.6,.3,words={[2]='Hrym breathes in, and the air around you gets still.',[3]='Hrym throws pieces of the ice itself.'}},
    drops={{'frost_ore',6,10},{'sapphire',2,3},{'hide',3,5}},deeds={
    {id='slam',act='slam',form='circle',from='ahead',r=2.6,kind='frost',time=1.7,rest=1.3,wait=5,far=4.4,dmg=1.9,push=2,throw=true,sound='growl'},
    {id='axe',act='sweep',form='cone',r=4.4,half=1,time=1.4,rest=.9,wait=5,far=4.2,cut=-2,dmg=1.5,push=1.8},
    {id='breath',act='breath',opens=2,phase=2,form='cone',r=7.6,half=.42,kind='frost',mouth={1.8,30},time=1.7,rest=1.3,wait=9,near=1.8,far=8,dmg=1.5,hit={slow=2},sound='breath'},
    {id='throw',act='throw',opens=3,phase=2,form='circle',from='target',r=1.5,n=4,spread=2.6,each=.2,kind='frost',cast='bolt_frost',time=1.5,rest=1,wait=8,near=3,far=12,dmg=1.4},
    {id='stomp',act='stomp',form='ring',r=5.4,r0=2.3,kind='frost',time=1.55,rest=.9,wait=10,far=5.6,dmg=1.4,hit={slow=1.4}}}})
  great('drowned_queen','The Drowned Queen',1000,22,34,10,3.3,1.5,2.6,600,{size=5,body=.6,tall=74,dead=true,sight=9,title='The Song below the Water',away='The pool is only water now. She sings again in %s of play.',
    voice='ghost',pitch=.8,xp=640,phases={.66,.33,words={[2]='The Drowned Queen calls those who served her.',[3]='The Drowned Queen stops her song. That is worse.'}},
    drops={{'pearl',4,7},{'silk',4,8},{'emerald',1,2}},deeds={
    {id='wave',act='cast',form='line',r=9,half=.75,kind='water',time=1.35,rest=.9,wait=5,near=1.4,far=9.5,dmg=1.6,hit={push=2.2}},
    {id='hands',act='raise',form='circle',from='target',r=1.35,n=4,spread=2.2,each=.16,kind='water',time=1.35,rest=.9,wait=8,near=1.5,far=10,dmg=1.3,hit={root=.7,push=0}},
    {id='song',act='sing',opens=3,form='ring',r=7,r0=2.6,kind='shadow',time=1.75,rest=.8,wait=12,near=2.2,far=8,dmg=.9,hit={pull=3.5,slow=1.4},sound='lh_song'},
    {id='sink',act='sink',phase=2,form='circle',from='target',track=true,r=2.1,leap=2,fade=true,kind='water',time=1.7,rest=1.3,wait=11,near=2,far=11,dmg=1.8,push=1.6,throw=true},
    {id='court',act='raise',opens=2,phase=2,call='queen_sailor',n=2,most=6,crowd=1,time=1.2,rest=.8,wait=24,far=14,away=5},
    {id='grab',act='grab',form='circle',from='ahead',r=1.7,kind='water',time=1.25,rest=.9,wait=5,far=3,dmg=1.8,hit={push=0,slow=1.2}}}})
  mob('queen_sailor','Drowned Sailor',70,9,15,4,2.8,1.3,1.6,10,8,'foe',{size=2,dead=true,xp=20,voice='dead',look='drowned_sailor',deeds={
    {id='clutch',act='heavy',form='circle',from='ahead',r=1.3,kind='water',time=1.1,rest=.8,wait=5,far=2.2,dmg=1.6,hit={slow=1}}}})
  -- The people who help. They fight, and a blow of them does little.
  local function folk(id,name,look,o) o.size,o.peace,o.xp,o.look=2,true,0,look mob(id,name,240,7,11,8,4.4,1.2,o.arm or 1.7,10,0,'ally',o) end
  folk('hunt_miner','Miner','lh_miner',{voice='man'}) folk('hunt_hunter','Hunter','lh_hunter',{voice='woman',fire=1}) folk('hunt_warden','Lantern warden','lh_warden',{voice='man',fire=1})

  -- Old Scree ------------------------------------------------------------------------------------------------
  local scree=X_C.old_scree
  function scree.harm(m,n,source,o)
    -- Only the hero wakes him. A pet or a friend leaves a hill alone.
    if m.hold=='sleep' then if source==G.hero then V.wake(m) end return 0 end
    if (m.kneelT or 0)>G.time then return n*1.5 end
    if o.quiet then return n*.4 end
    if source==G.hero and word(m,'Plate','d8c8a8') then G.sound('clang',m,.8) C.once('t_plate','His plates stop your blade. After his great blow he kneels, and then he is soft.') end
    return n*V.PLATE[min(5,(m.extra or 0)+1)]
  end
  function scree.update(m,dt)
    if m.trial then return end
    m.secret=m.hold=='sleep' or nil m.asleep=m.secret
    if m.hold=='sleep' then m.target=nil m.fx,m.fy=.707,.707 return true end
    -- A plate falls with each fifth of his health.
    local lost=min(4,floor((1-m.hp/m.max)*5))
    if lost>(m.extra or 0) and not m.deed then
      m.extra=(m.extra or 0)+1
      G.act(m,'crack',1.1,.55) m.crackT=1.1
      G.say(({'A plate of rock falls off Old Scree. His body takes more now.','Another plate falls.','Old Scree has two plates left.','The last plate but one falls. You see the old red rock below it.'})[m.extra],'ffb46a')
      G.sound('lh_rocks',m)
    end
    if m.crackT then m.crackT=m.crackT-dt if m.crackT<=0 then m.crackT=nil end return true end
    return V.leash(m,dt,function(q) q.hold,q.extra='sleep',0 q.hp=q.max q.phase=1 end)
  end

  -- Hrym --------------------------------------------------------------------------------------------------------
  local hrym=X_C.hrym
  function hrym.harm(m,n,source,o)
    if m.extra==1 then return n end
    if not source or o.quiet then return n*.6 end
    local dx,dy=source.x-m.x,source.y-m.y
    local l=max(.01,sqrt(dx*dx+dy*dy))
    local hot=C.hot(source,o)
    if (dx*m.fx+dy*m.fy)/l>-.05 or hot then
      m.ice=(m.ice or V.SHIELD)-(hot and (source.huntFor and .7 or 4) or (o.sunder or n>=45) and 2 or 1)
      if m.ice<=0 then V.shatter(m) return n end
      if word(m,hot and 'It melts' or 'Ice shield',hot and 'ffb46a' or 'bfe8ff') then G.sound('lh_ice',m,.7) C.once('t_ice','His shield of ice stops blows from the front. Fire breaks it, and his back is free.') end
      G.burst(m.x+m.fx*.9,m.y+m.fy*.9,m.z+30,hot and 10 or 5,190,230,255,1.6)
      return hot and n*.5 or n*.08
    end
    word(m,'His back','9ae05a')
    return n*1.15
  end
  function hrym.update(m,dt)
    if m.trial then return end
    if m.breakT then m.breakT=m.breakT-dt if m.breakT<=0 then m.breakT=nil end return true end
    -- He turns slowly behind his shield, so a step around him is worth it.
    return V.leash(m,dt,function(q) q.extra,q.ice=0,nil q.hp=q.max q.phase=1 end)
  end

  -- The Drowned Queen ----------------------------------------------------------------------------------------
  local queen=X_C.drowned_queen
  function queen.harm(m,n,source,o)
    if m.solid then return n end
    if o.quiet then return n*.3 end
    if C.hot(source,o) then return n end
    if source==G.hero and word(m,'Mist','8fe0d0') then C.once('t_mist','Your blade goes through her. Light gives her a body: a brazier, a torch or a lantern.') end
    return n*V.MIST
  end
  function queen.update(m,dt)
    if m.trial then m.solid=true return end
    m.lightT=(m.lightT or 0)-dt
    if m.lightT<=0 then
      m.lightT=.2
      local was=m.solid
      m.solid=G.lightAt(m.x,m.y)>V.LIGHT
      m.alpha=m.solid and 255 or 112
      if m.solid and not was then word(m,'Flesh','9ae05a',.8) end
    end
    -- Her cold breath puts a brazier out. The water needs a moment to rise, so the hero sees which one she takes.
    if m.target and not m.deed then
      m.dowseT=(m.dowseT or 9)-dt
      if m.dowseT<=0 then
        m.dowseT=max(9,15-2*(m.phase or 1))
        local best,l=nil,1e9
        for _,q in ipairs(V.fires()) do local d=dist(m,q) if q.lit and d<l then best,l=q,d end end
        if best then
          G.act(m,'cast',1.2,.55) G.sound('lh_song',m,.6)
          G.mark('circle',best.x,best.y,{r=1.1,time=1.3,dmg=mean(m)*.5,source=m,kind='water',cast='bolt_frost',fn=function() G.snuff(best.x,best.y,.9,600) end})
          C.once('t_dowse','She puts a brazier out. Light it again with your hand, a torch or a spell of fire.')
        end
      end
    end
    return V.leash(m,dt,function(q) q.hp=q.max q.phase=1 end)
  end
  for _,id in ipairs{'hunt_miner','hunt_hunter','hunt_warden'} do
    local c=X_C[id]
    -- A helper falls down, and stands up again.
    function c.harm(m,n)
      if m.downT then return 0 end
      if n>=m.hp-1 then m.downT=8 m.hp=1 m.hold='kneel' m.target,m.wind=nil,nil G.speak(m,V.down[rnd(#V.down)]) return 0 end
      return n
    end
    function c.update(m,dt)
      if m.downT then m.downT=m.downT-dt m.target=nil if m.downT<=0 then m.downT,m.hold=nil,nil m.hp=m.max*.6 end return true end
      if m.goneT then m.goneT=m.goneT-dt if m.goneT<=0 then m.goneT=nil m.leaves=true end return true end
    end
  end
end

function V.items(X,kit)
  local add,weapon=kit.add,kit.weapon
  add('heart_of_scree','Heart of Scree','heart_of_scree','jewel',1500,.6,{slot='charm',named=true,fixed={hp=45,ward=8},text='A warm stone. It beats one time in each hour.'})
  weapon('hrym_axe','Hrymfall','hrym_axe',2800,38,58,1.45,1.9,'hafted',{style='axe',shape='hrym_axe',hands=2,w=9,might=50,cold=8,cleave=true,named=true,fixed={might=7,crit=6},text='The edge is ice that never saw a summer. It fell out of his hand, and the lake rang.'})
  add('tide_crown','Tear of the Queen','tide_crown','jewel',1500,.1,{slot='charm',named=true,fixed={mana=34,wit=7,regen=1.2},text='It came from below the pool, and it is still wet.'})
end
function V.cast(add)
  add('lh_miner','human',{skin=0xc89070,hair=0x5a3a24,shirt=0x7a5a34,sleeve=0x9a8a6a,legs=0x4a4038,boots=0x2c2420,helm='cap',helmc=0xb08a3a,beard=0x5a3a24,weapon='axe',metal=0xb8bcc8,belt=0x5a3a24})
  add('lh_hunter','human',{skin=0xf0c8a8,hair=0xd8a850,long=true,shirt=0x5a7a98,sleeve=0x8aa8c0,legs=0x4a4a5a,boots=0x3a2a24,cape=0xe0e4ec,weapon='torch',metal=0xffb04a,belt=0x7a4a2a})
  add('lh_warden','human',{skin=0xa87858,hair=0x2a2420,shirt=0x3a5a4a,sleeve=0x5a7a62,legs=0x3a3430,boots=0x241c1c,helm='brim',helmc=0x6a7a4a,weapon='torch',metal=0xffb04a,belt=0xc8a45c})
end
V.down={'I need a breath.','Go on. I am up in a moment.','My knee.','That was a tree. No, it was a hand.'}
V.folk={
  old_scree={kind='hunt_miner',names={'Dagna Holt','Little Orrin','Bram Tully'},come='We saw the hill stand up. We brought hammers.',won='Copperholt drinks for a week. You do not pay.'},
  hrym={kind='hunt_hunter',names={'Sunna Ake','Ylva Marsh','Tove Ravn'},come='Fire at his shield. We have fire.',won='Listen. The lake sings when it is free.'},
  drowned_queen={kind='hunt_warden',names={'Corin Reed','Maud Sallow','Old Pell'},come='Keep the lights up. We keep her busy.',won='The frogs come back. Do you hear them?'}}
V.starts={
  old_scree='The hill stands up. It has arms, and a tree on its shoulder.',
  hrym='Hrym of the Ice lifts his shield. It is as large as a gate.',
  drowned_queen='The water rises, and it wears a crown.'}

function V.game(g,kit,P)
  G=g
  local World,X=require 'world',require 'data'
  local fires={}
  -- The four braziers around the pool, with the field lit.
  function V.fires()
    local a=C.places.arenas.queen
    for i,q in ipairs(a and a.fires or {}) do
      local f=fires[i] or {} fires[i]=f
      f.x,f.y,f.lit=q[1]+.5,q[2]+.5,World.name(q[2]*C.D.W+q[1])=='brazier'
    end
    return fires
  end
  function V.kneel(m,t) m.kneelT=G.time+t G.act(m,'kneel',t) G.word(m,'He kneels','9ae05a') end
  function V.shatter(m)
    m.ice=0 m.extra=1 m.breakT=1.8
    if m.deed then G.stopDeed(m) end
    G.act(m,'break',1.8,.76) G.sound('lh_ice',m) G.shake=1
    G.say('The shield of Hrym breaks. Now he fights with both hands.','bfe8ff')
    for i=1,3 do G.burst(m.x+m.fx,m.y+m.fy,m.z+12*i,14,200,236,255,2.4) end
  end
  function V.wake(m)
    if m.hold~='sleep' then return end
    m.hold,m.secret,m.asleep=nil,nil,nil
    m.target,m.alert,m.met=G.hero,9,true
    m.crackT=2.4
    G.act(m,'wake',2.4) G.sound('lh_rocks',m) G.shake=1 G.voice(m,'call',1.2,true)
    V.start(m)
  end
  -- The fight ends when the hero is far away. The foe goes to its bed and heals there.
  function V.leash(m,dt,rest)
    local h=G.hero
    if m.spawner and (not C.here(m) or (h.x-m.hx)^2+(h.y-m.hy)^2>23^2) and m.met then
      m.awayT=(m.awayT or 0)+dt
      if m.awayT>6 then
        m.target=nil
        local dx,dy=m.hx-m.x,m.hy-m.y
        if dx*dx+dy*dy<.8 or m.awayT>22 then m.awayT,m.met,m.begun=nil,nil,nil rest(m) V.leave(m.mob) return true end
        kit.walk(m,dx,dy,m.def.speed*1.3,dt)
        return true
      end
    else m.awayT=nil end
    if m.target==h and not m.begun then V.start(m) end
  end
  -- The people of the region -----------------------------------------------------------------------------
  function V.start(m)
    if m.begun then return end
    m.begun=true
    G.say(V.starts[m.mob],C.HUNT)
    V.lateT,V.lateFor=3.2,m
  end
  function V.come(m)
    local q=V.folk[m.mob]
    local h=G.hero
    if not q or m.dead or not C.here(m) then return end
    local n=0 for _,e in ipairs(G.mobs) do if e.huntFor==m.mob and not e.dead then n=n+1 end end
    if n>0 then return end
    local dx,dy=h.x-m.x,h.y-m.y
    local a=atan2(dy,dx)
    for i=1,3 do
      local b=a+(i-2)*.5
      local x,y=G.place(m.x+cos(b)*(7.5+i%2),m.y+sin(b)*(7.5+i%2))
      local e=G.spawn(q.kind,x,y,{side='ally',fighter=true,follow=true,name=q.names[i],huntFor=m.mob,peace=true})
      G.face(e,m.x,m.y)
      if i==1 then G.speak(e,q.come) end
    end
  end
  function V.leave(id,won)
    local said
    for _,e in ipairs(G.mobs) do if e.huntFor==id and not e.dead then
      e.target,e.hold,e.downT,e.follow=nil,nil,nil,nil
      e.goneT=won and 5 or .1
      if won then G.act(e,'cheer',2) if not said then said=true G.speak(e,V.folk[id].won) end end
    end end
  end
  local call={kind='longhunt_knock',label='Knock on the rock'}
  G.on('update',function(dt)
    if V.lateT then
      V.lateT=V.lateT-dt
      if V.lateT<=0 then local m=V.lateFor V.lateT,V.lateFor=nil,nil if m and not m.dead and not m.gone then V.come(m) end end
    end
  end)
  G.on('spawn',function(m) if m.mob=='old_scree' and m.spawner then m.hold='sleep' m.fx,m.fy=.707,.707 m.secret,m.asleep=true,true elseif m.mob=='drowned_queen' then m.alpha=112 end end)
  G.on('kill',function(m,source,mine) if V.of[m.mob] then V.leave(m.mob,mine) end end)
  G.on('focus',function(h,offer)
    for i=1,#G.mobs do local m=G.mobs[i]
      if m.mob=='old_scree' and m.hold=='sleep' and not m.dead then
        local d=dist(m,h)
        if d<3.4 then call.x,call.y,call.mob=m.x,m.y,m offer(d-1.4,m.x,m.y,call) end
        return
      end
    end
  end)
  function V.knock(f) local m=f.mob if m and m.hold=='sleep' then G.sound('chop') V.wake(m) end end
  for _,name in ipairs{'reset','new','load'} do G.on(name,function() V.lateT,V.lateFor=nil,nil end) end
  -- She sings only at night. A queen who fights stays until the end.
  function G.gates.longhunt_queen() return G.night() or C.living 'drowned_queen'~=nil end
end
return V
