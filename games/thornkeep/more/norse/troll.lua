-- The three-headed troll of the passes. One head shouts, one throws stones, and one smells who hides.
-- The head that attacks next looks at the hero, and its nose turns red. m.which is the number of this head.
-- A bell stops all three for 3 seconds. When the fight lasts until dawn, the troll becomes stone, and the stone stays on the map.
local C=require 'more.norse.core'
local R={}
local floor,min,max,sqrt,cos,sin,pi=math.floor,math.min,math.max,math.sqrt,math.cos,math.sin,math.pi
local rnd=math.random
local BELL,DEAF,HEAR=3,9,11    -- The seconds of a bell, the seconds after it in which they do not hear it, and its reach in tiles.
local TURN=3.4                 -- A head that finds no use for its blow gives the turn to the next one after this time.
local SMELL,NOSE=10,2.4        -- The reach of the nose in tiles, and the time of one deep breath.
local WARN=75                  -- The minutes of the realm before dawn in which they smell the morning.
local TURNING=2                -- The seconds in which the stone climbs.
local DAWN=5.5
local LONG,HURT=20,.9        -- He forgets the time after a fight of 20 seconds, or when he lost a tenth of his health.
local NAME={'The Old Three','The Cold Three'} -- The troll of each pass.
R.BELL,R.DEAF,R.HEAR,R.TURNING,R.LONG,R.NAME=BELL,DEAF,HEAR,TURNING,LONG,NAME
local G,X,World
-- The names of the flags for the stone of each pass: its place and its direction.
local KEY={{on='stone1',x='stone1x',y='stone1y',a='stone1a'},{on='stone2',x='stone2x',y='stone2y',a='stone2a'}}

-- What they say ---------------------------------------------------------------------------
-- Each argument is a list of lines. The number names the head that speaks.
local talk={
  {{1,'I saw him first.'},{2,'You see nothing. You shout.'},{3,'Quiet. I smell soup.'}},
  {{2,'Whose turn is the belly?'},{1,'Mine.'},{3,'It was yours yesterday.'}},
  {{3,'Somebody washed. Close by.'},{1,'Washed? Horrible.'},{2,'I get my stone.'}},
  {{1,'I want to sleep on the left side.'},{2,'You are the left side.'}},
  {{2,'One of us snores.'},{1,'Not me.'},{3,'It was the bell again. In my dream.'},{1,'Do not say that word.'}},
  {{3,'What is behind the hill?'},{2,'Another hill.'},{1,'I shout at both.'}}}
local fight={
  {{1,'Stand still!'},{2,'He does not stand still because you shout.'}},
  {{2,'I throw. You two duck.'},{3,'I have a nose. I cannot duck.'}},
  {{3,'He smells of iron.'},{1,'I hate iron.'}},
  {{1,'My turn!'},{3,'It is never your turn.'},{2,'It is my turn.'}}}
local dawn={{{3,'I smell morning.'},{1,'It is night. I say so.'},{2,'Then why do I see my feet?'}},{{2,'We go home. Now.'},{1,'After this one.'},{3,'You said that last time.'}}}
local bells={'Not the bell!','My ears! All six!','Make it stop!'}
local used={'We know that bell now.','Ring it again. I put moss in.'}
R.talk,R.fight,R.dawn=talk,fight,dawn

local function state(m) local q=m.norse if not q then q={turn=0,talkT=2+rnd()*3,sniffT=4} m.norse=q m.which=1 end return q end
-- Hand the next blow to a head. A head that cannot use its blow at this distance does not get it.
local function give(m,q)
  local t=m.target
  local d=t and G.dist(m,t)-(m.wide or 0) or 5
  local n=q.head or 0
  for k=1,3 do
    local i=(n+k-1)%3+1
    if i==1 and d<4.6 or i==2 and d>2.2 or i==3 and d<3.4 then n=i break end
    if k==3 then n=d>4 and 2 or 1 end
  end
  q.head,q.turn,m.which=n,TURN,n
end
R.give=give
-- Before the first turn, each head can strike.
local function by(n) return function(m) local q=m.norse return not q or not q.head or q.head==n end end
local function argue(m,q,l)
  q.list,q.line,q.lineT=l,0,0
end
local function chat(m,q,dt)
  if not q.list then return end
  q.lineT=q.lineT-dt
  if q.lineT>0 then return end
  q.line=q.line+1
  local s=q.list[q.line]
  if not s then q.list=nil return end
  G.speak(m,s[2]) q.lineT=max(1.5,#s[2]*.055+.7)
  G.voice(m,s[1]==1 and 'blow' or 'call',.5)
  if not m.target then m.which=s[1] if (m.pose or 0)<=0 then G.act(m,'argue',q.lineT*.95) end end
end

-- The bell ----------------------------------------------------------------------------------
-- Ring a bell at a place. The smaller trolls of the land hear it too. It returns the number of trolls that hold their ears.
function R.ring(x,y)
  local n,deaf=0,nil
  for i=1,#G.mobs do
    local m=G.mobs[i]
    if not m.dead and m.def.troll and (m.x-x)^2+(m.y-y)^2<=HEAR*HEAR then
      local q=state(m)
      if q.stone then
      elseif (q.deaf or 0)>G.time then deaf=m
      else
        n=n+1
        q.deaf=G.time+BELL+DEAF
        G.stopDeed(m)
        m.wind,m.wx,q.list=nil,nil,nil
        if m.mob=='three_troll' then q.cover=G.time+BELL G.act(m,'cover',BELL) G.speak(m,bells[rnd(#bells)]) else m.stun=max(m.stun or 0,BELL) end
        G.word(m,'Bell','ffda48') G.voice(m,'hurt',1,true)
      end
    end
  end
  if n>0 then C.once('troll_bell_used','Three pairs of hands would not be enough. Strike now.',C.GOLD)
  elseif deaf then G.speak(deaf,used[rnd(#used)]) end
  return n
end
function R.covers(m) local q=m.norse return q and (q.cover or 0)>G.time or false end

-- The nose -------------------------------------------------------------------------------------
-- A hero who hides or runs out of sight does not lose the third head. One deep breath finds him, when he stays within 10 tiles.
local function hunt(m,q,dt)
  local h=G.hero
  if h.shade or m.target then q.sniff=nil return false end
  local d=G.dist(m,h)
  if q.sniff then
    q.sniff=q.sniff-dt
    m.which=3
    if q.sniff<=.8 and not q.found then
      q.found=true
      if d<=SMELL and World.together(m.x,m.y,h.x,h.y) then
        h.sneak=nil
        m.target,m.alert,m.hunt=h,8,G.time+12
        G.speak(m,'There. Behind the smell of fear.') G.word(h,'Found','ff8a6a')
        C.once('troll_nose','The third head smells who hides. Its nose needs a moment, so leave before the breath ends.',C.PALE)
      else G.speak(m,'Gone. Only grass.') end
    end
    if q.sniff<=0 then q.sniff,q.found=nil,nil end
    return true
  end
  q.sniffT=q.sniffT-dt
  if q.sniffT<=0 and d<SMELL+1.5 and World.together(m.x,m.y,h.x,h.y) then
    q.sniffT,q.sniff=9+rnd()*3,NOSE
    m.which,m.wx,m.wind=3,nil,nil
    G.stopDeed(m)
    G.face(m,h.x,h.y) G.act(m,'sniff',NOSE,1.6) G.sound('norse_sniff',m)
    return true
  end
  return false
end

-- Dawn ------------------------------------------------------------------------------------------
-- The number of the pass where this troll lives, or nil for a troll without a pass.
local function pass(m) local s=m.spawner return s and s.pass end
local function clearance(x,y)
  -- The stone closes the tiles below it. The ground around it must stay one piece, so it never closes a road.
  local cx,cy=floor(x),floor(y)
  local open,seen,n={}, {}, 0
  for v=-4,4 do for u=-4,4 do
    local free=World.free(cx+u+.5,cy+v+.5) and u*u+v*v>2
    if free then open[v*20+u]=true n=n+1 end
  end end
  local list={}
  for k in pairs(open) do list[1]=k seen[k]=true break end
  local i=1
  while list[i] do
    local k=list[i] i=i+1
    for _,s in ipairs{1,-1,20,-20} do local j=k+s if open[j] and not seen[j] then seen[j]=true list[#list+1]=j end end
  end
  return n>20 and #list==n
end
-- Put the stone on the map. It is a creature that does nothing, and the tiles below it are closed.
local function settle(n)
  local x,y=C.flag(KEY[n].x),C.flag(KEY[n].y)
  if not x or not y or x<2 or y<2 or y>=C.LAND then return end
  local cx,cy=floor(x),floor(y)
  for v=-1,1 do for u=-1,1 do
    local i=World.at(cx+u,cy+v)
    -- A tree that he broke there does not grow again through the stone.
    if u*u+v*v<2 and (World.thing[i]==0 or World.timed[i]) then World.timed[i]=nil World.set(cx+u,cy+v,'blocker') end
  end end
end
local statues={}
R.statues=statues
local function statue(n)
  local m=statues[n]
  if m and not m.dead and not m.gone then return m end
  local x,y,a=C.flag(KEY[n].x),C.flag(KEY[n].y),C.flag(KEY[n].a) or 0
  if not x or not y then return end
  m=G.spawn('troll_stone',x,y,{fx=cos(a),fy=sin(a)})
  -- With a small radius, the rules for large bodies do not push it off its closed tiles.
  m.x,m.y,m.hx,m.hy,m.r=x,y,x,y,.26 m.z=World.z(x,y)
  statues[n]=m
  settle(n)
  return m
end
-- A troll of stone gives what a troll gives who falls. His things lie before his feet.
local function reward(m)
  local h=G.hero
  local c=m.def
  h.kills=h.kills+1
  h.fame,h.honour=h.fame+c.xp/12+20+c.xp/6,h.honour+c.xp/40
  local b=h.bosses.three_troll or {n=0}
  h.bosses.three_troll=b
  local first=b.n==0
  b.n=b.n+1
  if (b.back or 0)<h.play then b.back=h.play end
  -- The stone never comes back, so the game does not tell of a return.
  b.told=true
  G.hunted(m)
  local items=G.lootOf(m,first)
  local x,y=G.place(m.x+m.fx*2,m.y+m.fy*2)
  C.trove(x,y,'What the troll carried',items)
  G.say('Morning. '..m.name..' stands still, for good.',C.GOLD) G.sound('triumph') G.shake=1
end
local function harden(m,q)
  local n=pass(m)
  G.burst(m.x,m.y,m.z+30,30,176,172,166,3)
  G.drop(m) m.dead,m.killed=true,true
  -- A troll without a pass falls apart. Only the two passes keep their stone on the map.
  if n then
    local x,y=m.x,m.y
    -- Move the stone a little when it would close a way.
    if not clearance(x,y) then
      local done
      for r=1,7 do for k=0,11 do
        local u,v=m.x+cos(k*pi/6)*r,m.y+sin(k*pi/6)*r
        if not done and World.clear(u,v,m.r) and clearance(u,v) then x,y,done=u,v,true end
      end if done then break end end
    end
    local key=KEY[n]
    C.set(key.on,true)
    C.set(key.x,floor(x*100+.5)/100) C.set(key.y,floor(y*100+.5)/100) C.set(key.a,floor(math.atan2(m.fy,m.fx)*100+.5)/100)
    C.set('stones',(C.flag(KEY[1].on) and 1 or 0)+(C.flag(KEY[2].on) and 1 or 0))
    statues[n]=nil
    statue(n)
  end
  if q.fought then reward(m) end
  G.boss=nil
  if G.target==m then G.target=nil end
end
local function petrify(m,q)
  q.stone=G.time+TURNING
  G.stopDeed(m)
  m.wind,m.target,m.hold,m.wx,q.cover,q.sniff,q.list,m.stun=nil,nil,nil,nil,nil,nil,nil,0
  G.act(m,'petrify',TURNING+.3,TURNING*.9)
  G.speak(m,'Is that... oh.') G.sound('hoard_petrify',m,1.2,.7) G.sound('norse_ice',m,.6,.6)
end
-- The minutes until the next dawn.
local function left() local t=require('sky').solar(G.clock) return t>12 and 9e9 or (DAWN-t)*60 end
R.left=left
function R.update(m,dt)
  local q=state(m)
  if q.stone then
    if G.time>=q.stone then harden(m,q) end
    return true
  end
  local h=G.hero
  if m.target==h then q.fight=(q.fight or 0)+dt end
  if (q.fight or 0)>=LONG or m.hp<m.max*HURT then q.fought=true end
  -- The night is over.
  if not G.night() then
    -- Without a long fight, he is in his cave before the sun comes. A dead hero does not hold him here either.
    if q.fought and not h.shade and C.far(m,h)<600 then petrify(m,q) return true end
    if m.target==h then C.once('troll_left','He smelled the sun in time and goes home. A longer fight makes him forget it.',C.PALE) end
    m.leaves=true
    return false
  end
  local t=left()
  if t<WARN and not q.warned then q.warned=true argue(m,q,dawn[1]) C.once('troll_dawn','The third head smells the morning. Hold him here until the sun comes.',C.GOLD) end
  if t<WARN*.4 and q.warned==true then q.warned=2 argue(m,q,dawn[2]) end
  chat(m,q,dt)
  if (q.cover or 0)>G.time then return true end
  if hunt(m,q,dt) then return true end
  if m.target then
    m.which=q.head or 1
    q.turn=(q.turn or 0)-dt
    if not q.head or q.turn<=0 then give(m,q) end
    q.talkT=q.talkT-dt
    if q.talkT<=0 and not q.list then q.talkT=11+rnd()*8 argue(m,q,fight[rnd(#fight)]) end
  else
    q.head=nil
    q.talkT=q.talkT-dt
    if q.talkT<=0 and not q.list then q.talkT=9+rnd()*7 q.n=(q.n or rnd(#talk))%#talk+1 argue(m,q,talk[q.n]) end
  end
end
function R.harm(m,n,source,o)
  local q=m.norse
  if q and q.stone then return C.stop(o) end
  if q and (q.cover or 0)>G.time then o.tone='ffda48' return n*1.25 end
  return n
end
local shoutHit={stun=.55}
local rung=0
function R.data(X,kit)
  kit.supply('troll_bell','Troll Bell','troll_bell',140,1.2,{text='Its sound makes a troll hold his ears for 3 seconds.'})
  X.items.troll_bell.use=function(_,h)
    if rung>G.time and rung<G.time+2 then return false end
    rung=G.time+1.2
    G.act(h,'raise',.6,nil,{move=true})
    G.sound('norse_bell',h)
    if R.ring(h.x,h.y)==0 then C.once('bell_quiet','A clear note. Nothing near you minds it.') end
    return true
  end
  kit.mob('three_troll','Three-Headed Troll',1100,66,99,14,2.4,2.1,2.9,11,420,'foe',{size=5,body=1,xp=420,folk=true,troll=true,dark=true,voice='three_troll',step='step_giant',tune='norse_troll',light={255,206,158,92},gear=1,gifts=3,
    boss={days=2,title='three heads and one belly',name='The Old Three',away='The pass stays quiet for %s of play.'},phases={.55,words={[2]='Three voices agree for the first time. They are angry.'}},
    carries={'greataxe','warhammer','greathelm'},drops={{'ruby',1,2,.6},{'silver_ore',3,8}},update=R.update,harm=R.harm,deeds={
      {id='shout',act='shout',form='cone',r=5.2,half=.75,kind='wind',time=1.45,rest=.8,wait=4,far=5.2,dmg=.9,push=2.6,throw=true,hit=shoutHit,can=by(1)},
      {id='scream',act='shout',form='ring',r=5.6,r0=2.2,kind='wind',time=1.5,rest=.8,wait=7,far=6,dmg=.9,push=2,hit=shoutHit,phase=2,can=by(1)},
      {id='stone',act='throw',form='circle',from='target',r=1.5,cast='rock',track=true,time=1.6,rest=.8,wait=4,near=2.6,far=11,dmg=1.5,push=1.2,can=by(2)},
      {id='stones',act='throw',form='circle',from='target',r=1.25,cast='rock',n=4,spread=2.3,each=.12,time=1.6,rest=1,wait=8,near=2.6,far=11,dmg=1.2,phase=2,can=by(2)},
      {id='club',act='heavy',form='circle',from='ahead',r=1.8,time=1.35,rest=.9,wait=4,far=3.6,dmg=1.7,push=1.6,throw=true,can=by(3)},
      {id='sweep',act='sweep',form='cone',r=4.2,half=1.15,cut=1,time=1.35,rest=.8,wait=5,far=3.8,dmg=1.35,push=2,can=by(3)},
      {id='stamp',act='stomp',form='ring',r=5,r0=2,time=1.4,rest=1,wait=9,far=5,dmg=1.4,push=1,opens=2,phase=2}}})
  -- The stone of the troll. Nobody fights it, and nothing moves it.
  kit.mob('troll_stone','Troll of Stone',9999,0,0,60,0,2,1,0,0,'still',{size=5,body=1,force=false,look='three_troll_stone',peace=true,xp=0,voice=false,harm=function(m,n,source,o) return C.stop(o) end,update=function() return true end})
end
function R.game(g)
  G,X,World=g,C.X,C.World
  for i=1,2 do G.gates['norse_pass'..i]=function(s) s.pass=i return G.night() and not C.flag(KEY[i].on) end end
  G.on('spawn',function(m) if m.mob=='three_troll' then m.name=NAME[pass(m)] or m.name end end)
  G.on('deed',function(m,row) if m.mob=='three_troll' and m.norse then m.which=m.norse.head or m.which end end)
  G.on('update',function()
    local h=G.hero
    if h.y>=C.LAND then return end
    for n=1,2 do
      local x=C.flag(KEY[n].x)
      if x and (x-h.x)^2+((C.flag(KEY[n].y) or 0)-h.y)^2<700 then statue(n) end
    end
    -- After each deed, the next head gets its turn.
    for i=1,#G.mobs do
      local m=G.mobs[i]
      if m.mob=='three_troll' and m.deed and m.norse then
        m.norse.turn=0
        -- The morning does not wait for the end of a blow.
        if m.norse.fought and not G.night() then G.stopDeed(m) end
      end
    end
  end,.1)
  local function fresh() statues[1],statues[2]=nil,nil if G.hero.y<C.LAND then for n=1,2 do settle(n) end end end
  R.fresh=fresh
  G.on('new',fresh) G.on('load',fresh)
end
-- The bell on the post beside a pass. Everybody can ring it.
C.acts.bell={label='Ring',r=2.4,wide=.4,use=function(f)
  local q=f.find
  if (q.rung or -9)>G.time-1.4 and q.rung<=G.time then return end
  q.rung=G.time
  G.sound('norse_bell',{x=q.x+.5,y=q.y+.5},1.2,.8)
  G.burst(q.x+.5,q.y+.5,World.z(q.x+.5,q.y+.5)+34,8,255,226,150,1.2)
  if R.ring(q.x+.5,q.y+.5)==0 then C.once('bell_post','The bell of the pass. The rope is new, so somebody uses it often.') end
end}
local words={'Three faces of stone. The left mouth is open, and the right nose points at the hills.','Birds sit on the middle head. It would hate that.','The moss grows already. Somebody hung a hat on a nose.'}
function R.deeds(M)
  M.quickList[#M.quickList+1]='troll_bell'
  local function gaze(f) local n=(C.flag 'stone_said' or 0)%#words+1 C.set('stone_said',n) G.say(words[n]) end
  G.on('focus',function(h,offer)
    if h.shade then return end
    for n=1,2 do local m=statues[n] if m and not m.gone and G.dist(m,h)<2.7 then offer(G.dist(m,h)-1,m.x,m.y,{kind='norse',label='Look',run=gaze,mob=m,x=m.x,y=m.y,name=NAME[n]}) end end
  end)
end
return R
