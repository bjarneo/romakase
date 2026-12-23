-- The west wood. Something below the isle sends three creatures up through the roots, and each one has a violet light in it.
--   Blight Beetle   It runs in a straight line. A tree in its way breaks, and the beetle lies stunned. A living tree is a loss for the elves.
--   Rotten Treant   Its wounds close in the dark. Fire or a light near it keeps them open.
--   Dark Stag       It has no eyes for the hero, only ears. A hero who stands still or sneaks is not there, and a blow then hurts more.
--                   Who knows its name can stop it.
-- The file also holds two gifts for the creatures of the old tales: strong wine and red beans. A row in X.creatures with drinks=true cannot pass
-- a jar of wine, and one with beans=true runs from red beans. Each pack can write these fields into its own rows.
local F={}

function F.data(A,X,kit)
  local mob,C=kit.mob,X.creatures
  mob('blight_beetle','Blight Beetle',96,9,17,13,2.7,1.25,1.7,6.5,0,'foe',{size=3,dry=true,xp=30,voice='bug',pitch=.62,step='step_heavy',light={150,80,220,30},drops={{'redcap',1,3},{'silk',1,2,.4}}})
  C.blight_beetle.look='beetle_blight'
  C.blight_beetle.deeds={
    {id='ram',act='heavy',form='line',r=8,half=.62,charge=12,time=1.05,rest=1,wait=5,near=1.8,far=8,share=2.4,dmg=2.3,push=1.8,throw=true,sound='growl'},
    {id='tongs',act='snap',form='cone',r=2,half=.75,time=.9,rest=.6,wait=5,far=2,shape=false,dmg=1.7},
    {id='spit',act='spit',form='circle',from='target',r=1.2,kind='venom',cast='bolt_venom',time=1,rest=.5,wait=9,near=3,far=6.5,share=.6,dmg=1.2}}
  mob('rotten_treant','Rotten Treant',185,13,24,8,1.9,1.6,1.9,5.5,0,'foe',{size=3,dry=true,xp=52,voice='wood',pitch=.74,light={140,76,214,26},drops={{'log',2,5},{'bonedust',1,3},{'redcap',2,5}},
    sleep={pose='sleep',part=.5,day=true,chips={120,92,150},text='The dead tree was only waiting.'}})
  C.rotten_treant.deeds={
    {id='roots',act='root',form='circle',from='target',r=1.7,kind='thorns',time=1.05,rest=.8,wait=6,near=1.5,far=7,dmg=1.4,hit={root=1.2}},
    {id='rot',act='heavy',form='cone',r=3.4,half=.6,kind='venom',time=1.15,rest=.9,wait=7,far=3.4,dmg=1.6},
    {id='sweep',act='sweep',form='cone',r=2.8,half=1.1,time=1.2,rest=.9,wait=5,far=2.7,cut=1,dmg=2,push=1.4,throw=true}}
  mob('dark_stag','The Dark Stag',420,15,27,7,5.2,1.2,1.7,9,0,'foe',{title='It hears you',size=3,xp=110,voice='stag',pitch=.66,step='step_heavy',phases={.5,words={[2]='The Dark Stag strikes the ground, and the roots answer.'}},gear=1,gifts=1,
    light={140,76,224,44},boss={days=2,title='The Ear of the Root'},drops={{'horn',2,3},{'hide',3,6},{'moonbell',3,6}}})
  C.dark_stag.deeds={
    {id='charge',act='charge',form='line',r=10,half=.65,kind='shadow',charge=15,time=1.05,rest=1.2,wait=5,near=2.6,far=10,share=2,dmg=2.4,push=2,throw=true,sound='growl'},
    {id='hooves',act='rear',form='circle',r=2.2,time=1.05,rest=.9,wait=6,far=2.4,dmg=2,push=1.1},
    {id='antlers',act='sweep',form='cone',r=2.6,half=.9,time=1,rest=.6,wait=5,far=2.5,cut=-3,shape=false,dmg=1.9,push=.8},
    {id='call',act='howl',opens=2,phase=2,call='blight_beetle',n=1,most=2,crowd=1,away=5,time=1.1,rest=.8,wait=24,far=14,sound='growl'}}
  -- A silver stag that a root holds. Nobody can hurt it, and only its fear is a danger.
  mob('snared_stag','Silver Stag',120,6,10,4,5,1.2,1.4,0,0,'calm',{size=3,peace=true,voice='stag',pitch=1.12,step='hoof',look='silver_stag'})
end
function F.cast(add,C)
  local function with(o,p) local r={} for k,v in pairs(o) do r[k]=v end for k,v in pairs(p) do r[k]=v end return r end
  local wood=C.blight and C.blight.o or {}
  add('rotten_treant','treant',with(wood,{c=0x3a3036,leaf=0x55612c,leaf2=0x3e4a22,leaf3=0x7a6a9a,beard=0x5c6a34,eye=0xc06aff,bare=true}),56,64)
  local hart=C.great_stag
  add('dark_stag',hart.model,with(hart.o,{c=0x262036,belly=0x1c1828,hornc=0x5c4a7c,muzzle=0x3a3050,patch=0x4a3a68,back=0x14101e,mane=0x120e1a,ruff1=0x120e1a,ruff3=0x2a2040,tailc=0x4a3a68,sock=0x15111f,eye=0xc06aff,k=1.32,light={140,76,224,44}}),hart.w,hart.h)
  add('silver_stag',hart.model,with(hart.o,{c=0xb9bcc4,belly=0xe8e8ec,hornc=0xe0cf9c,muzzle=0xd8d6d8,patch=0xf6f4f0,back=0x8a90a0,mane=0xdfe2ea,ruff1=0xd8dae2,ruff3=0xc0c4d0,sock=0x767c8c,eye=0x2a4a6a}),hart.w,hart.h)
end

function F.game(A,G,kit)
  local X,World,D=require 'data',require 'world',require 'defs'
  local floor,min,max,abs,sqrt,rnd=math.floor,math.min,math.max,math.abs,math.sqrt,math.random
  local C,W=X.creatures,D.W
  local dist,walk,face=kit.dist,kit.walk,kit.face
  local GOLD,GOOD,BAD,VIOLET='ffda48','9ae05a','ff6a7a','c89aff'
  local L={}
  A.foes=L
  -- Say a rule one time for each hero. The flag keeps it in the save.
  local function teach(id,text,c) local f=G.hero.flags if not f['elves_t_'..id] then f['elves_t_'..id]=true G.say(text,c or VIOLET) return true end end
  L.teach=teach

  -- Trees ---------------------------------------------------------------------------------
  -- G.wooded() is true when the hero stands between trees. The Leaf Cloak hides him there.
  local woodT,wooded=-1,false
  function G.wooded()
    if G.time<woodT and G.time>woodT-1 then return wooded end
    woodT=G.time+.5
    local h=G.hero
    local n,x0,y0=0,floor(h.x),floor(h.y)
    for y=max(0,y0-2),min(D.H-1,y0+2) do for x=max(0,x0-2),min(W-1,x0+2) do
      local t=World.thing[y*W+x]
      if t>0 and D.things[t].use=='chop' then n=n+1 end
    end end
    wooded=n>=2
    return wooded
  end
  local dead={deadtree=true,blightthorn=true,ashtree=true}
  -- Break the tree on a tile. Return the row of the thing, or nil without a tree.
  function L.breaks(x,y,dx,dy)
    local i=y*W+x
    local t=World.thing[i]
    local thing=t>0 and D.things[t]
    if not thing or thing.use~='chop' then return end
    World.swap(x,y,'stump',300+rnd(100))
    G.topple(x+.5,y+.5,thing,dx,dy)
    G.sound('fall',{x=x+.5,y=y+.5})
    return thing,not dead[thing.name]
  end

  -- The beetle ------------------------------------------------------------------------------
  G.on('blow',function(q)
    local m=q.source
    if not m or m.mob~='blight_beetle' or m.dead or not q.spent or m.stun<1.2 then return end
    -- extra tells the figure that a beetle that dies now lies on its back already.
    m.hold,m.extra='over',1
    for k=1,6 do
      local x,y=floor(m.x+q.dx*k*.22),floor(m.y+q.dy*k*.22)
      local thing,alive=L.breaks(x,y,q.dx,q.dy)
      if thing then
        m.stun=3
        G.burst(x+.5,y+.5,m.z+14,18,130,92,60,2.2,{up=30})
        if alive then G.tell('elves_tree',thing,x,y,m) end
        teach('beetle',alive and 'The tree breaks, and the beetle lies on its back. A dead tree or a rock would do the same.' or 'The beetle lies on its back. Strike now.')
        return
      end
    end
    teach('beetle_rock','The beetle ran against stone. Strike now.')
  end)
  -- A stun stops the update of a creature, so this runs again when the beetle can stand up.
  function C.blight_beetle.update(m) if m.hold=='over' then m.hold,m.extra,m.root=nil,nil,.4 return true end end
  -- A beetle that lies on its back shows a soft belly.
  function C.blight_beetle.harm(m,amount,source,o)
    if m.hold=='over' and source and not o.soft then o.tone='ffe08a' return amount*1.5 end
    return amount
  end

  -- The rotten treant --------------------------------------------------------------------------
  local rot={up=26,life=.8,fall=-14}
  function C.rotten_treant.update(m,dt)
    m.knitT=(m.knitT or 0)-dt
    if m.knitT>0 then return end
    m.knitT=.5
    if m.hp>=m.max or m.asleep then return end
    local near=dist(m,G.hero)<12
    if (m.seared or 0)>G.time or (m.burnT or 0)>0 or G.lightAt(m.x,m.y,true)>=G.LIT then
      if near and m.closed then m.closed=nil G.word(m,'Open','ffd27a') teach('light','Light keeps the wounds of a Rotten Treant open.','ffd27a') end
      return
    end
    m.hp=min(m.max,m.hp+5.5)
    G.burst(m.x,m.y,m.z+16+rnd()*14,3,150,90,220,.8,rot)
    if near then
      if not m.closed then G.word(m,'Heals',VIOLET) G.sound('elves_knit',m) end
      m.closed=true
      teach('rot','The wounds of a Rotten Treant close in the dark. Bring fire or a light.')
    end
  end
  function C.rotten_treant.harm(m,amount,source,o) if o.fire then m.seared=G.time+5 return amount+o.fire*.7 end return amount end

  -- No blow reaches the stag that a root holds, and none reaches the young hippogriff.
  local function safe() return 0 end
  C.snared_stag.harm=safe
  -- The dark stag -------------------------------------------------------------------------------
  -- hero.noise is not in the save. It is the second in which the stag heard him last.
  local heardAt,hx,hy=-99,0,0
  local px,py=0,0
  function L.noise(x,y) heardAt,hx,hy=G.time,x or G.hero.x,y or G.hero.y end
  local QUIET=1.3                    -- Seconds without a sound until the stag loses the hero.
  function L.hears() return G.time-heardAt<QUIET end
  -- A blow without a sound still hurts. The stag kicks around itself then, and who stays beside it gets the hooves.
  local kick for _,row in ipairs(C.dark_stag.deeds) do if row.id=='hooves' then kick=row end end
  local KICK=2.6                     -- Seconds between two of these kicks.
  G.on('swing',function(d) if not d.mute then L.noise() end end)
  G.on('update',function(dt)
    local h=G.hero
    local v=sqrt((h.x-px)^2+(h.y-py)^2)/max(.001,dt)
    px,py=h.x,h.y
    -- Nobody hears steps from a steed in the air.
    if v>1 and v<40 and not h.sneak and not h.wings or h.rollX or h.casting then heardAt,hx,hy=G.time,h.x,h.y end
  end)
  function C.dark_stag.update(m,dt)
    local h=G.hero
    if m.wind or m.deed or (m.pose or 0)>0 and not m.named or m.target and m.target~=h then return end
    if m.named then
      m.named=m.named-dt
      if m.named<=0 then m.named,m.hold=nil,nil end
      return true
    end
    if m.struck then
      m.struck=nil
      if not L.hears() and (m.kickT or 0)<=G.time and dist(m,h)<4 then
        m.kickT=G.time+KICK
        teach('kick','It did not hear that blow, but it felt it. Step back from its hooves.')
        G.startDeed(m,kick,h,dist(m,h)) return true
      end
    end
    -- The deeds of a new phase come first, and they need no sound.
    if m.turns and m.turns[1] and m.target==h then return end
    local d=dist(m,h)
    if L.hears() and d<15 then
      if m.lost then m.lost=nil m.alert=6 G.word(m,'!',VIOLET) face(m,h.x,h.y) end
      -- It needs no eyes, so the dark and the trees do not hide a loud hero.
      if not m.target and d<11 and not h.shade and World.together(m.x,m.y,h.x,h.y) then m.target=h end
      return
    end
    if m.target==h or m.alert and m.alert>0 and d<15 then
      if not m.lost then G.word(m,'?',VIOLET) teach('stag','The Dark Stag hears steps and blows, and it sees nothing. Stand still, or sneak.') end
      m.lost=m.lost or 0
      m.target,m.hunt,m.angry,m.angryT,m.hail=nil,nil,nil,nil,nil
      m.alert=nil
    end
    if m.lost then
      -- It goes to the last sound and listens there.
      m.lost=m.lost+dt
      m.target=nil
      local dx,dy=hx-m.x,hy-m.y
      if dx*dx+dy*dy>1.6 and m.lost<9 then walk(m,dx,dy,2.1,dt) elseif rnd()<dt*.5 then G.act(m,'look',1.4) end
      if m.lost>14 or d>18 then m.lost=nil end
      return true
    end
    if d>16 then return end
    -- Without a sound, it does not find the hero at all. It walks a little and listens.
    m.grazeT=(m.grazeT or 1)-dt
    if m.grazeT<=0 then m.grazeT=3+rnd()*4 m.wx,m.wy=m.hx+rnd(-4,4),m.hy+rnd(-4,4) end
    if m.wx then
      local dx,dy=m.wx-m.x,m.wy-m.y
      if dx*dx+dy*dy<.5 or not walk(m,dx,dy,1.1,dt) then m.wx=nil G.act(m,'look',1.4) end
    end
    return true
  end
  function C.dark_stag.harm(m,amount,source,o)
    if source==G.hero and not o.soft then
      local deaf=m.lost or m.named or not m.target
      if X.items[G.weapon().id].mute then m.struck=true else L.noise(source.x,source.y) end
      if deaf then o.crit=true G.word(m,'Unheard','ffda48') return amount*1.6 end
    end
    return amount
  end
  -- Its name ends each deed for a moment. It learns to close its ears, so a word helps again only after some time.
  local NAME,HOLD,WAIT='Eskerin',4,18
  L.name=NAME
  function L.sayName(m)
    G.word(G.hero,NAME..'!','e8d8ff')
    if (m.deafT or 0)>G.time then return end
    m.deafT=G.time+WAIT
    G.stopDeed(m) m.wind,m.target,m.lost=nil,nil,nil
    m.named,m.hold=HOLD,'kneel'
    G.word(m,NAME,'e8d8ff') G.sound('elves_name',m) G.burst(m.x,m.y,m.z+20,20,190,140,255,2,{up=40})
    if not G.hero.flags.elves_named then G.hero.flags.elves_named=true G.hero.fame=G.hero.fame+15 end
  end
  local offer1={kind='elves_name',label='Say its name',x=0,y=0}
  G.on('focus',function(h,offer)
    if not (G.knowsName and G.knowsName 'dark_stag') or h.shade then return end
    for _,m in ipairs(G.mobs) do
      if m.mob=='dark_stag' and not m.dead and not m.pet and (m.deafT or 0)<=G.time and dist(m,h)<9 and (m.target==h or m.deed) then
        offer1.x,offer1.y,offer1.mob,offer1.name=m.x,m.y,m,m.name offer(-2,m.x,m.y,offer1) return
      end
    end
  end)

  -- Strong wine ----------------------------------------------------------------------------------
  -- A jar stands on the ground for 25 seconds. The first creature that drinks from it sleeps, and the first blow wakes it.
  L.jar=nil
  X.items.strong_wine.use=X.items.strong_wine.use or function(_,h)
    if h.boat then G.say('Not in a boat.',BAD) return false end
    G.take('strong_wine',1)
    L.jar={x=h.x+h.fx*.7,y=h.y+h.fy*.7,t=25}
    if not World.free(L.jar.x,L.jar.y) then L.jar.x,L.jar.y=h.x,h.y end
    L.jar.z=World.z(L.jar.x,L.jar.y)
    G.sound('drink') G.say('You put the jar down. The smell goes far.',GOLD)
    G.tell('wine',L.jar)
    return true
  end
  local NAP=8
  local function wake(m) m.drunk,m.hold=nil,nil m.sated=G.time+30 m.cool=.5 G.act(m,'roar',.8) end
  local function thirst(m,dt)
    if m.drunk then
      m.drunk=m.drunk-dt
      m.target,m.wind=nil,nil
      if m.drunk<=0 then wake(m) return true end
      m.snoreT=(m.snoreT or 0)-dt
      if m.snoreT<=0 then m.snoreT=1.6 G.word(m,'Zzz','c8d8ff') end
      return true
    end
    local j=L.jar
    if not j or m.pet or m.yield or m.asleep or (m.sated or 0)>G.time or (m.dryT or 0)>G.time then return end
    local dx,dy=j.x-m.x,j.y-m.y
    local d=sqrt(dx*dx+dy*dy)-(m.wide or 0)
    if d>11 or not World.together(m.x,m.y,j.x,j.y) then return end
    if d>1.1 then
      m.wind,m.target=nil,nil
      if not walk(m,dx,dy,m.def.speed,dt) then m.tryT=(m.tryT or 0)+dt if m.tryT>2 then m.tryT,m.dryT=0,G.time+12 end end
      return true
    end
    L.jar=nil
    face(m,j.x,j.y)
    m.drunk=m.def.lord and 3.5 or NAP
    local acts=type(m.look)=='table' and m.look.acts
    m.hold=acts and (acts.sit and 'sit' or acts.kneel and 'kneel' or acts.sleep and 'sleep') or 'kneel'
    m.snoreT=1
    G.sound('drink',m) G.word(m,'Wine','ffda48') G.burst(j.x,j.y,j.z+8,10,150,30,70,1.4)
    teach('wine','It drinks, and it sleeps. The first blow wakes it, and that blow counts double.',GOLD)
    return true
  end
  -- Red beans ------------------------------------------------------------------------------------
  X.items.red_beans.use=X.items.red_beans.use or function(_,h)
    if (h.beanT or 0)>G.time then return false end
    h.beanT=G.time+.8
    G.take('red_beans',1)
    G.act(h,'throw',.5)
    G.sound('elves_beans')
    local some
    for k=1,14 do local a=(rnd()-.5)*1.5 local r=1+rnd()*3.4 local c,s=math.cos(a),math.sin(a) G.burst(h.x+(h.fx*c-h.fy*s)*r,h.y+(h.fy*c+h.fx*s)*r,h.z+14,1,214,40,44,.6,{up=16,life=.7}) end
    for _,m in ipairs(G.mobs) do
      if m.def.beans and not m.dead and not m.pet and not m.npc then
        local dx,dy=m.x-h.x,m.y-h.y
        local d=sqrt(dx*dx+dy*dy)
        if d<5 and (d<1.2 or (dx*h.fx+dy*h.fy)/d>.45) and World.sight(h.x,h.y,m.x,m.y) then
          some=true
          G.stopDeed(m)
          G.word(m,'Beans','ff8a7a')
          G.hurt(m,8,h,{pure=true,quiet=true})
          m.fear,m.target=(m.def.size or 2)>2 and 2.5 or 5,nil
        end
      end
    end
    G.tell('beans',h)
    if some then teach('beans','A daemon runs from red beans.',GOLD) elseif not h.flags.elves_t_beans then G.say('The beans roll away. Nobody here fears them.','c8c0b0') end
    return true
  end
  for _,c in pairs(C) do
    if c.drinks then
      local update,harm=c.update,c.harm
      c.update=function(m,dt) return thirst(m,dt) or update and update(m,dt) end
      c.harm=function(m,amount,source,o)
        if m.drunk and source then wake(m) o.crit=true amount=amount*2 end
        return harm and harm(m,amount,source,o) or amount
      end
    end
  end
  G.on('update',function(dt) local j=L.jar if j then j.t=j.t-dt if j.t<=0 or not World.together(j.x,j.y,G.hero.x,G.hero.y) then L.jar=nil end end end)
  local function clear() L.jar=nil heardAt=-99 px,py=G.hero.x,G.hero.y woodT=-1 end
  G.on('new',clear) G.on('load',clear)
  A.onDeeds[#A.onDeeds+1]=function(M,o) o.labels.elves_name='Say its name' M.do_.elves_name=function(f) if f.mob and not f.mob.dead then L.sayName(f.mob) end end end
end
return F
