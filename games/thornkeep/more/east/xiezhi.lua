-- The xiezhi: a blue ram with one straight horn of gold. It knows a liar. It scrapes the ground and rams the guilty one: a raider, a
-- thief, or a hero with low honour. It stands at the gate of Dustwall and at the gate of Gullhaven.
local C=require 'more.east.core'
local R={}
local min,max,sqrt=math.min,math.max,math.sqrt
local rnd=math.random
local G,World
local crowd
R.GUILT=-20                    -- Below this honour, the hero is guilty.
local LEASH=12
local HORN={255,214,96,62}
-- It has its deeds in a list of its own, because it fights only the guilty.
local deeds={
  {id='ram',act='charge',form='line',r=8,half=.7,charge=11,time=1.1,rest=.7,wait=5,near=1.8,far=9,dmg=1.8,push=3,throw=true,sound='east_scrape'},
  {id='gore',act='gore',form='cone',r=2.4,half=.7,time=.9,rest=.5,wait=4,far=2.3,dmg=1.3,push=1.6},
  {id='sweep',act='sweep',form='cone',r=2.5,half=1.1,cut=-1,time=1.01,rest=.5,wait=6,far=2.4,dmg=1,push=1}}
R.deedRows=deeds
local ram=deeds[1]
function R.guilty() return G.hero.honour<R.GUILT end
-- Judge somebody. The horn shines.
local function judge(m,who)
  G.face(m,who.x,who.y)
  G.act(m,'judge',1.5) G.sound('east_horn',m)
  m.shine,m.shineT=HORN,G.time+1.5
end
local function charge(m,t) G.startDeed(m,ram,t,G.dist(m,t)) end
R.charge=charge
local function gate(m) local best,g=1e9 for _,q in ipairs(C.P.gates) do local d=(q.x-m.hx)^2+(q.y-m.hy)^2 if d<best then best,g=d,q end end return g end
function R.update(m,dt)
  local h=G.hero
  m.fighter,m.deeds=true,deeds
  local q=m.east
  if not q then q={wait=1+rnd()*2} m.east=q end
  if m.shineT and G.time>m.shineT then m.shine,m.shineT=nil,nil end
  if m.pose>0 and not m.poseMove then return true end
  -- A sentence that waits for its blow.
  local s=q.sentence
  if s then
    if s.dead or s.gone or s==h and (h.shade or h.wings) or G.dist(m,s)>15 then q.sentence=nil m.angry=nil return true end
    -- A creature with the field angry is a foe of the hero too, so only a guilty hero sets it. A thief becomes a foe of the realm.
    if s==h then m.angry=h elseif s.side=='calm' then s.side='foe' G.speak(s,'It was only one purse!') end
    q.sentence=nil q.free=G.time+3
    G.voice(m,'call',1,true)
    charge(m,s)
    return true
  end
  -- It stands on the side of the town.
  if m.side=='calm' then m.side='ally' end
  -- The blow is over. An innocent hero has nothing to fear, and a guilty one gets one blow for each visit.
  if m.angry==h then m.angry=nil m.target=nil end
  local d=G.dist(m,h)
  if m.target and m.target~=h and not m.target.dead then
    if (m.x-m.hx)^2+(m.y-m.hy)^2>LEASH*LEASH then m.target=nil else return end
  end
  if not h.shade and not h.wings and d<4.6 and World.sight(m.x,m.y,h.x,h.y) then
    if not q.judged or G.time-q.judged>90 then
      q.judged=G.time
      judge(m,h)
      if R.guilty() then
        q.sentence=h
        G.word(m,'Guilty','ff6a7a')
        C.once('guilty','The horn shines, and the ram looks at you. It knows what you did.',C.BAD)
      else
        G.word(m,'Innocent','9ae05a')
        C.once('judged','The horn shines. The blue ram looks through you, and then it nods.')
      end
      return true
    elseif d<2.6 then G.face(m,h.x,h.y) end
  elseif d>9 and q.judged and G.time-q.judged>25 then q.judged=nil end
  -- Back to its place at the gate.
  local x,y=m.hx,m.hy
  if (m.x-x)^2+(m.y-y)^2>.3 then C.walk(m,x,y,m.def.speed*.55,dt) return true end
  local g=gate(m)
  m.hold='guard'
  if g and d>4 then m.fx,m.fy=.7,.7 end
  q.wait=q.wait-dt
  if q.wait<=0 then
    q.wait=5+rnd()*6 m.hold=nil
    G.act(m,rnd()<.5 and 'look' or 'shake',1.6)
  end
  -- The mind of a creature chooses the raiders.
  m.think=m.think-dt
  if m.think<=0 then m.think=.4 local _,t=crowd.nearest(m,10,1e9) if t then m.target,m.hold=t,nil G.voice(m,'call',1,true) end end
  return true
end
-- A hero cannot win a fight against the law. The ram only shakes its head.
function R.harm(m,n,source) if source==G.hero then return 0 end return n end

-- The thief. A traveller comes to the gate, and the ram knows him.
local lines={'Good day. I am only a traveller.','Nice horn. I have nothing in my coat.','I carry bread. Only bread.'}
local thief
local function visit(g,m)
  local x,y=G.place(g.x+(rnd()<.5 and -7 or 7),g.y-7)
  thief=G.spawn('east_thief',x,y,{side='calm',eastGate=g,eastRam=m})
  thief.name='Traveller'
end
function R.thief(m,dt)
  if m.side~='calm' then return end
  local g=m.eastGate
  if not g then return end
  local r=m.eastRam
  m.target=nil
  local d=C.walk(m,g.x+.4,g.y+1.4,2.1,dt)
  if not m.said and G.dist(m,G.hero)<8 then m.said=true G.speak(m,lines[rnd(#lines)]) end
  if r and not r.dead and not r.gone then
    if G.dist(m,r)<4.4 and not (r.east and r.east.sentence) and not r.deed and (r.pose or 0)<=0 then
      judge(r,m) G.word(r,'Liar','ff6a7a')
      r.east=r.east or {wait=1} r.east.sentence=m
      m.eastGate=nil m.root=1.2
      C.once('thief','The horn shines at a traveller. He puts one hand on his coat.')
    end
  elseif d<1 then C.remove(m) end
  return true
end
function R.data(X,kit)
  kit.mob('xiezhi','Xiezhi',420,20,30,14,5.2,1.2,2,11,0,'calm',{size=4,body=.5,xp=0,voice='xiezhi',step='hoof',tall=34,update=R.update,harm=R.harm,peace=true})
  kit.mob('east_thief','Thief',58,5,10,2,3.6,1,1.4,8,36,'foe',{deeds={{id='slash',act='sweep',form='cone',r=1.9,half=.8,cut=1,time=.84,rest=.4,wait=5,far=1.8,dmg=1.3}},folk=true,xp=16,look='merchant',update=R.thief,gear=.1,drops={{'east_purse',1,1},{'lockpick',1,2,.4}}})
  kit.supply('east_purse','Stolen Purse','east_purse',48,.2,{kind='good',text='A name is sewn into it. It is not the name of the thief.'})
end
function R.game(g)
  G,World,crowd=g,C.World,require 'crowd'
  local slow=9
  G.on('update',function(dt)
    slow=slow-dt
    if slow>0 then return end
    slow=2
    if thief and (thief.dead or thief.gone) then thief=nil end
    local h=G.hero
    if thief or h.shade or G.night() or G.raidOn or C.flag 'thief_day'==C.today() then return end
    for _,q in ipairs(C.P.gates) do
      if (q.x-h.x)^2+(q.y-h.y)^2<90 then
        for i=1,#G.mobs do local m=G.mobs[i]
          if m.mob=='xiezhi' and not m.dead and (m.x-q.x)^2+(m.y-q.y)^2<9 and m.east and m.east.judged and G.time-m.east.judged>4 and not R.guilty() then
            C.set('thief_day',C.today()) visit(q,m) return
          end
        end
      end
    end
  end)
  G.on('kill',function(m,source,mine)
    if m.mob~='east_thief' then return end
    -- The ram did not judge him yet, so the people see a blow at a traveller.
    if m.side=='calm' then
      if mine then G.hero.honour=G.hero.honour-12 G.say('You struck down a traveller. Nobody asks what is in his coat.',C.BAD) end
      return
    end
    C.set('thieves',(C.flag 'thieves' or 0)+1)
    G.hero.honour=G.hero.honour+4
    if C.near(m.x,m.y,14) then G.say('The gate is safer now. The people of the town saw it.',C.GOOD) end
  end)
end
function R.deeds()
  -- The hero can ask the ram at each time.
  local row={kind='east',label='Stand before it',run=function(f)
    local m,h=f.mob,G.hero
    G.face(h,m.x,m.y) m.hold=nil
    if m.east then m.east.judged=G.time end
    judge(m,h)
    local n=math.floor(h.honour)
    if R.guilty() then G.word(m,'Guilty','ff6a7a') m.east=m.east or {wait=1} m.east.sentence=h G.say('The horn shines. Your honour is '..n..'. That is not enough.',C.BAD)
    else G.say(n>120 and 'The horn shines like the sun. Your honour is '..n..'.' or 'The horn shines, and the ram nods. Your honour is '..n..'.',C.GOOD) end
  end}
  G.on('focus',function(h,offer)
    if h.shade or h.mount then return end
    for i=1,#G.mobs do
      local m=G.mobs[i]
      if m.mob=='xiezhi' and not (m.dead or m.target or m.deed or m.angry) then
        local d=G.dist(m,h)-(m.wide or 0)
        if d<1.8 then row.mob,row.x,row.y,row.name=m,m.x,m.y,m.name offer(d+.2,m.x,m.y,row) return end
      end
    end
  end)
end
function R.fresh() thief=nil end
return R
