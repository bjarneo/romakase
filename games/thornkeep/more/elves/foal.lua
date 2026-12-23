-- The hippogriff. A young one lies in the stable of Lindenhall. The kin of the elves can care for it on three days: food, a brush and the
-- way to the Nest Cliff. Then it carries the hero. The pack wings makes it fly, and without that pack it runs.
-- hero.flags.elves_foal is the number of the days that are done, and elves_foal_day is the last of these days.
local N={}
function N.data(A,X,kit)
  local C=X.creatures
  if not C.hippogriff then
    kit.mob('hippogriff','Hippogriff',230,14,24,7,5,1.15,1.9,9,0,'calm',{size=4,body=.45,xp=80,voice='bird',step='step_paw',pitch=.72,tame=false,drops={{'feather',15,30}},sheds={'feather',0x98948f},
      accept='Touch the neck',greets={'It bows its head. Its mane smells of hay.','It pulls at your sleeve and lets go.'},accepts='The Hippogriff carries you from now on.',
      deeds={{id='pounce',act='pounce',form='circle',from='target',track=true,r=1.6,leap=40,time=1.25,rest=.9,wait=6,near=2,far=6.5,dmg=2.1,push=1.2,throw=true},{id='claws',act='claw',form='cone',r=2.4,half=.95,time=1.05,rest=.6,wait=5,far=2.4,cut=-3,shape=false,dmg=1.9}}})
    -- Its row stands behind the mounts of the packs before, so the numbers of the others stay.
    X.mounts[#X.mounts+1]={id='hippogriff',name='Hippogriff',speed=1.62,air=true,fly={speed=12.5,burst=19,glide=4,turn=4.1,cost=13,claws=.9},step='step_paw',gift='It flies, and it turns tighter than a gryphon.',from='The kin of the elves can raise a young one in the stable of Lindenhall.'}
    C.hippogriff.ride=#X.mounts
  end
  for i,k in ipairs{'Small','Young','Grown'} do kit.mob('hippogriff_foal_'..i,'Young Hippogriff',90,1,2,1,4.6,1,1,0,0,'calm',{size=i>1 and 3 or 2,peace=true,voice='bird',pitch=({1.15,1,.86})[i],step='step_paw',look='hippogriff_foal_'..i}) end
end
function N.cast(add,C)
  local o=C.hippogriff and C.hippogriff.o
  for i,k in ipairs{.6,.76,.94} do
    local q={} for key,v in pairs(o or {}) do q[key]=v end
    q.k,q.young=(o and o.k or 1.32)*k,({1.42,1.26,1.1})[i]
    -- The down of a young one is pale.
    if i<3 and o then q.hood,q.hood2,q.c,q.belly=0xf0ece2,0xd8d2c6,i==1 and 0x9a948e or 0x86807c,0xc0bab2 end
    add('hippogriff_foal_'..i,'gryphon',q,120,100)
  end
end

function N.game(A,G,kit)
  local X,World,D,P=require 'data',require 'world',require 'defs',require 'places'
  local floor,min,max,sqrt,rnd=math.floor,math.min,math.max,math.sqrt,math.random
  local F,spots,isle=A.favour,P.elves,P.alvey
  local face,speak,dist,pick=kit.face,kit.speak,kit.dist,kit.pick
  local GOLD,GOOD,BAD,BLUE='ffda48','9ae05a','ff6a7a','9ad0ff'
  local L={}
  A.foal=L
  local function safe() return 0 end
  for i=1,3 do X.creatures['hippogriff_foal_'..i].harm=safe end
  local row=X.mounts[X.creatures.hippogriff.ride]
  -- Without the pack wings, nobody promises a flight.
  function L.flies() return G.flyStep and true or false end
  if not (package.loaded['more.wings'] or G.flyStep) then row.gift='It outruns each horse, and it turns fast.' end
  local function day() return floor(G.clock/G.DAY) end
  local function flags() return G.hero.flags end
  function L.stage() return flags().elves_foal or 0 end
  function L.won() local h=G.hero return h.flags.elves_foal_won or h.steeds and h.steeds.hippogriff and true or false end
  -- The elder comes first. She also wakes the arch, and the sky of the isle opens with the arch.
  local function known() return flags().alvey_arch and true or false end
  -- True when the hero can care for it now.
  function L.ready() return F.level()>=F.KIN and known() and not L.won() and L.stage()<3 and (flags().elves_foal_day or -1)<day() end
  local words={'Feed it','Brush it','Lead it'}
  local offer1={kind='elves_foal',label='Feed it',x=0,y=0,name='Young Hippogriff'}
  local nest={x=spots.nest.x+.5,y=spots.nest.y+.5}

  local function done(text)
    local f=flags()
    f.elves_foal,f.elves_foal_day=L.stage()+1,day()
    G.hero.dirty=true
    G.say(text,GOOD) G.sound('elves_foal',L.m)
    if L.m then G.act(L.m,'shake',1.4) G.burst(L.m.x,L.m.y,L.m.z+22,14,255,200,220,1.3,{up=36}) end
  end
  function L.care()
    local h,m=G.hero,L.m
    if not m then return end
    if L.m.follow then G.act(m,'look',1.4) G.say('It wants to see the sea from the Nest Cliff. Go on.',BLUE) return end
    if F.level()<F.KIN then G.act(m,'threat',1) A.deny('It backs away. Only the kin of the elves may touch it.') return end
    if not known() then G.act(m,'look',1.4) G.say('Rowan calls: Speak with Ithrene first. She wants to see who takes it.',BLUE) return end
    if not L.ready() then G.act(m,'look',1.4) G.say('It has had enough for today. Come back tomorrow.',BLUE) return end
    local s=L.stage()
    if s==0 then
      if G.count('cooked_fish')<1 then return A.deny('It smells your hands and finds nothing. Bring a Cooked Fish.') end
      G.act(h,'raise',1) h.gather={t=1,time=1,still=true,fn=function() G.take('cooked_fish',1) G.act(m,'pounce',.6) G.sound('eat',m) done('It takes the fish, and it leaves you all 5 fingers. Come back tomorrow.') return false end}
    elseif s==1 then
      -- It holds still for a calm hand. Three strokes, and none of them too early.
      G.act(h,'gather',1)
      h.gather={t=.8,time=.8,still=true,n=0,fn=function(a)
        a.n=a.n+1
        G.act(h,'gather',.8) G.sound('elves_breath',m) G.burst(m.x,m.y,m.z+20,5,230,226,216,.8,{up=14,fall=20,life=1}) G.word(m,({'Hm','Hmm','Purr'})[a.n] or '','ffe0c0')
        if a.n<3 then return true end
        done('Its down comes off in clouds. Below it are real feathers. Come back tomorrow.') return false
      end}
    else
      m.follow,m.side=true,'calm'
      G.act(m,'rear',1.2) G.sound('elves_foal',m)
      G.say('It follows you. Lead it to the Nest Cliff in the north of the isle. Walk, because it stops to look at things.',GOLD)
    end
  end
  -- It leaps from the cliff, and it comes back.
  local function leap(m)
    local f=flags()
    f.elves_foal,f.elves_foal_day,f.elves_foal_won=3,day(),true
    m.follow=nil
    -- The middle of its circles stands between it and the hero.
    local h=G.hero
    local dx,dy=h.x-m.x,h.y-m.y
    local d=max(.01,sqrt(dx*dx+dy*dy))
    local r=max(1.9,min(3,d))
    L.fly={t=0,x=m.x,y=m.y,m=m,r=r,cx=m.x+dx/d*r,cy=m.y+dy/d*r,a=math.atan2(-dy,-dx)}
    G.act(m,'takeoff',1) G.sound('elves_foal',m)
    G.say('It looks down. It looks at you. Then it jumps.',GOLD)
  end
  local function flying(dt)
    local q=L.fly
    local m,h=q.m,G.hero
    q.t=q.t+dt
    -- Two circles around the hero, so that he sees all of it, and down again to the place where it jumped.
    local u=min(1,q.t/6)
    local a=q.a+math.pi*4*u*u*(3-2*u)
    m.x,m.y=q.cx+math.cos(a)*q.r,q.cy+math.sin(a)*q.r
    m.fx,m.fy=-math.sin(a),math.cos(a)
    m.air=max(0,math.sin(u*math.pi))^.7*46
    m.z=World.z(q.x,q.y) m.wx,m.target=nil,nil m.root=1
    if u<1 then return end
    L.fly=nil m.air=nil
    local x,y=m.x,m.y
    m.gone=true for i,k in ipairs(G.mobs) do if k==m then table.remove(G.mobs,i) break end end L.m=nil
    local p=G.win('hippogriff')
    local a2,b2=G.place(h.x+1.4,h.y+.6,.45)
    local e=G.callPet(p,a2,b2)
    face(e,h.x,h.y) G.act(e,'rear',1.4)
    G.burst(e.x,e.y,e.z+20,30,255,230,180,2.4,{up=60}) G.sound('triumph')
    h.fame=h.fame+60 h.dirty=true
    G.say('The Hippogriff is yours. Press '..G.key('r2')..' to call it.',GOLD)
    G.open('say',{who='The Nest Cliff',text={'It lands beside you as if it did this each day of its life.','Then it bows its head and waits. It chose you, and it wants to go somewhere.'}})
  end
  -- The words of Rowan. Return true when the talk is about the foal.
  function L.talk(m)
    local h,f=G.hero,flags()
    if L.won() then return false end
    if F.level()<F.KIN then if (m.foalT or -99)<G.time-60 and L.m then m.foalT=G.time speak(m,pick{'Look at it, but do not touch. It knows only kin.','It lost its flock in a storm. It trusts nobody yet.'}) end return false end
    if not known() then if (m.foalT or -99)<G.time-20 then m.foalT=G.time speak(m,'Kin, and you never spoke with Ithrene? She is in the hall. Then come back.') return true end return false end
    if not f.elves_foal_talk then
      G.open('say',{who=m.name,text={'You are kin now, so listen. This one fell out of a storm in spring. Its flock did not come back.','It is a hippogriff: half horse, half eagle, and all pride. It does not take a master. It takes a friend.','Give it three days. On the first day it wants a cooked fish. On the second day a brush. On the third day it wants to see the cliff.'},done=function() f.elves_foal_talk=true end}) return true
    end
    if (m.foalT or -99)<G.time-20 then
      m.foalT=G.time
      local s=L.stage()
      speak(m,not L.ready() and 'Let it sleep now. Tomorrow is another day.' or ({'A cooked fish. Hold your hand flat.','Today the brush. Slowly, and with the feathers.','Today it wants the cliff in the north. It follows you.'})[s+1])
    end
    return false
  end
  local lookT=6
  G.on('update',function(dt)
    local h,m=G.hero,L.m
    if L.fly then flying(dt) return end
    if m and (m.gone or m.dead) then m,L.m=nil,nil end
    if not A.near(h) or L.won() then if m then m.gone=true for i,k in ipairs(G.mobs) do if k==m then table.remove(G.mobs,i) break end end L.m=nil end return end
    local id='hippogriff_foal_'..min(3,L.stage()+1)
    if not m then
      if (h.x-nest.x)^2+(h.y-nest.y)^2>700 then return end
      m=G.spawn(id,nest.x,nest.y,{fx=.7,fy=.7}) L.m=m
    elseif m.mob~=id and not m.follow and (h.x-m.x)^2+(h.y-m.y)^2>40 then m.gone=true for i,k in ipairs(G.mobs) do if k==m then table.remove(G.mobs,i) break end end L.m=nil return end
    if not m.follow then
      m.x,m.y,m.hx,m.hy,m.wx,m.ai=nest.x,nest.y,nest.x,nest.y,nil,2
      m.hold=G.night() and 'sleep' or 'sit'
      lookT=lookT-dt
      if lookT<=0 then lookT=5+rnd()*6 if dist(m,h)<7 and not G.night() then face(m,h.x,h.y) G.act(m,pick{'look','shake','preen'},1.6) if rnd()<.3 then G.sound('elves_foal',m,.5) end end end
      return
    end
    m.hold=nil
    if (h.x-m.x)^2+(h.y-m.y)^2>30*30 then m.follow=nil G.say('The young one went back to its stable.',BLUE) return end
    -- A young one looks at everything. It stands still for a moment and then runs after the hero.
    lookT=lookT-dt
    if lookT<=0 then lookT=9+rnd()*8 m.root=1.6 G.act(m,'look',1.6) G.word(m,pick{'?','!','...'},'ffe0c0') end
    local c=isle.cliff
    if not h.wings and (m.x-c.x)^2+(m.y-c.y)^2<30 and (h.x-c.x)^2+(h.y-c.y)^2<60 then leap(m) end
  end)
  G.on('focus',function(h,offer)
    local m=L.m
    if not m or L.fly or h.shade or L.won() then return end
    local d=dist(m,h)
    if d<(m.follow and 1.6 or 2.3) then
      offer1.x,offer1.y=m.x,m.y
      offer1.label=m.follow and 'Look at it' or L.ready() and words[L.stage()+1] or 'Look at it'
      offer(d-(m.follow and .2 or 1),m.x,m.y,offer1)
    end
  end)
  function L.goals(l) if L.m and L.m.follow and not L.fly then l[#l+1]={x=isle.cliff.x,y=isle.cliff.y,name='The Nest Cliff',c=GOLD} elseif L.ready() and flags().elves_foal_talk then l[#l+1]={x=nest.x,y=nest.y,name='The young hippogriff',c=GOLD} end end
  local function clear() L.m,L.fly=nil,nil end
  G.on('reset',clear) G.on('new',clear) G.on('load',clear)
  -- A save in the short flight must not lose the steed. The flag stands already, so the load gives it.
  G.on('load',function(h) if h.flags.elves_foal_won and not (h.steeds and h.steeds.hippogriff) and not L.stabled(h) then local old=h.steed G.win('hippogriff') if old then h.steed=old end end end)
  function L.stabled(h) for _,p in ipairs(h.stable or {}) do if p.mob=='hippogriff' then return true end end return h.flags.elves_foal_free end
  A.onDeeds[#A.onDeeds+1]=function(M,o)
    o.labels.elves_foal='Look at it' M.do_.elves_foal=function() L.care() end
    -- A hero who sets the hippogriff free keeps nothing, and the load brings none back.
    local free=M.setFree
    function M.setFree(p,...) if p.mob=='hippogriff' then flags().elves_foal_free=true end return free(p,...) end
  end
end
return N
