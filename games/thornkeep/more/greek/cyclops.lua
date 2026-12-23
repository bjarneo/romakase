-- The shepherds with one eye.
-- One lives with his flock in a cave of the Amber Reach, and one below the open sky of the steppe.
-- A hit on the eye makes him blind for 10 seconds. Then he turns one ear to each sound and throws at it. A hero who sneaks is safe.
-- He cannot walk past strong wine, and it makes him sleep. When he sees a guest in his cave, a rock rolls before the door.
-- Later he opens it and counts his sheep as they go out, and a guest who hangs below the great ram goes out with them.
-- The cave, the rock, the wine, the eye and the ram come from an old Greek tale. Here nobody has to take his eye. It gets well again.
local Y={}
local C=require 'more.greek.core'
local floor,min,max,abs,sqrt=math.floor,math.min,math.max,math.abs,math.sqrt
local rnd=math.random
Y.BLIND,Y.REST=10,7            -- The seconds without sight, and the seconds after them in which the eye is safe.
Y.CALM=9                       -- The seconds without the hero after which he opens his door.
Y.door={open=true,u=0}         -- The rock at the door of the cave. u is its way from the side to the middle.
Y.live=nil

local throw={id='rock',act='throw',form='circle',from='target',r=1.6,cast='rock',time=1.5,rest=.9,wait=5,near=3,far=11,dmg=2.2,push=1.4,throw=true,
  start=function(m) local q=m.deed.marks[1] if q then q.thrown=Y.rock end end}
-- The throw of a blind shepherd goes to a sound. It has no wait, because each sound calls it.
local guess={id='guess',act='throw',form='circle',from='target',r=1.7,cast='rock',time=1.4,rest=.5,wait=0,far=20,dmg=2.2,push=1.4,throw=true,start=throw.start}
local grab={id='grope',act='sweep',form='cone',r=3.1,half=1.2,time=1,rest=.5,wait=0,far=3,cut=1,dmg=1.7,push=1.6}
function Y.data(X,kit)
  kit.mob('cyclops','Cyclops',830,60,97,8,2.5,1.7,2.5,10,150,'foe',{size=5,body=.6,view=30,gear=.6,gifts=1,voice='cyclops',sounds='greek',drinks=36,
    drops={{'wool',2,4},{'goat_cheese',1,3},{'strong_wine',1,1,.4}},xp=190})
  X.creatures.cyclops.deeds={throw,
    {id='club',act='heavy',form='circle',from='ahead',r=1.9,time=1.35,rest=1.4,wait=5,far=3.2,dmg=2.5,push=1.2,throw=true,sound='growl'},
    {id='swing',act='sweep',form='cone',r=3.2,half=1.2,time=1.2,rest=.8,wait=6,far=3,cut=1,dmg=2.1,push=1.6},
    {id='stomp',act='stomp',form='ring',r=3.9,r0=1.5,time=1.1,rest=.8,wait=10,far=3.8,dmg=1.9,push=1.6,throw=true}}
  -- The great ram of his flock. It is calm, and nobody can keep it.
  kit.mob('great_ram','Great Ram',210,8,14,10,3,1.4,1.8,7,0,'prey',{size=3,voice='sheep',pitch=.6,look='great_ram',drops={{'wool',5,8},{'meat',2,4}},xp=16})
  X.creatures.great_ram.deeds={{id='charge',act='charge',form='line',r=6,half=.55,charge=11,time=1,rest=.7,wait=7,near=2,far=6,dmg=2.2,push=1.8,throw=true},
    {id='butt',act='heavy',form='line',r=2.2,half=.5,time=.85,rest=.5,wait=5,far=2,dmg=2,push=1.2}}
end

local sounds={'Who throws there?','I hear you.','Little feet. Where?','Come here, little guest.','My eye! Where are you?','Hold still!'}
local counts={'One. Two. Three.','Four. Good wool.','Five. You are fat. Good.','Where was I? One. Two.','My ram. You are slow today.'}
function Y.game(G,kit)
  local World,X,D,P=C.World,C.X,C.D,C.P
  local home,bed,sill,door=P.home,P.bedspot,P.sill,P.door
  local function within(e) return e.y>=C.LAND and C.level(P.hollow,e)==1 end
  Y.within=within
  local function said(m,l) if G.time>(m.talkAt or 0) then m.talkAt=G.time+4 kit.speak(m,l[rnd(#l)]) end end

  -- The door ------------------------------------------------------------------------------------
  local D0=Y.door
  function Y.shut()
    if not D0.open then return end
    D0.open=false
    G.sound('greek_boulder',{x=door.x+1,y=door.y+1},1.2,1,60)
    C.once('door','A rock rolls before the door. No person can move it.','ffb46a')
  end
  function Y.free(quiet)
    if D0.open then return end
    D0.open=true
    if not quiet then G.sound('greek_boulder',{x=door.x+1,y=door.y+1},1,1.1,60) end
  end
  local enter=G.enter
  function G.enter(x,y)
    if x==door.x and y==door.y and not D0.open then
      G.say('The rock is as high as a house. It does not move.',C.BAD) G.sound('deny') G.shake=min(1,G.shake+.15)
      C.set('rockseen',true)
      return
    end
    return enter(x,y)
  end
  -- The rock rolls in less than a second. Without an owner in the cave it stays open, so nobody has to stay here.
  G.on('update',function(dt)
    local h=G.hero
    D0.u=max(0,min(1,D0.u+(D0.open and -dt or dt)*1.3))
    if D0.u>0 and D0.u<1 and within(h) then G.shake=min(1,G.shake+dt*1.4) if rnd()<dt*30 then G.burst(door.x+1+rnd()*2,door.y+1.5+rnd(),World.z(door.x+1,door.y+1)+3,2,170,150,128,1.4) end end
    Y.live=nil
    if h.y<C.LAND then if not D0.open then Y.free(true) end return end
    if not within(h) then D0.open=true return end
    for i=1,#G.mobs do local m=G.mobs[i] if m.mob=='cyclops' and not m.dead then Y.live=m end end
    if not Y.live and not D0.open then Y.free() G.say('Nobody holds the rock now. The great ram pushes it away with one horn.',C.GOLD) end
  end)

  -- The eye ----------------------------------------------------------------------------------------
  function Y.blind(m)
    if m.blindT or G.time<(m.eyeT or 0) then return false end
    if m.wine then C.wake(m) end
    if m.deed then G.stopDeed(m) end
    m.blindT,m.target,m.wind,m.hold=Y.BLIND,nil,nil,nil
    m.extra=1 m.heard=G.time m.day=nil
    G.act(m,'hurt_eye',1.3)
    G.word(m,'Blind','c8a0ff') G.voice(m,'hurt',1.2,true) G.shake=min(1,G.shake+.3)
    G.burst(m.x+m.fx*.5,m.y+m.fy*.5,m.z+62,12,255,230,170,2)
    C.once('know_eye','He sees nothing now. He listens. Put your feet down softly.')
    C.set('blinded',(C.flag 'blinded' or 0)+1)
    return true
  end
  local none={}
  -- When the eye is open to a blow: in the draw of his throw, while his head is low after his club, and in his sleep.
  function Y.bare(m,far)
    local d=m.deed
    local w=m.wine
    if w and w.state=='sleep' then return true end
    if not d then return false end
    if (d.row.id=='rock') and not d.done and far then return true end
    return d.row.id=='club' and d.done and d.t>-1.1
  end
  local function harm(m,amount,source,o)
    o=o or none
    local far=o.arrow or o.magic or o.stone
    local ready=not m.blindT and G.time>=(m.eyeT or 0) and source and source~=m
    local eye=ready and Y.bare(m,far) and (C.front(m,source.x,source.y)>.35 or m.wine)
    -- A shot from the front that comes at another time finds the eye one time in seven.
    if ready and not eye and far and C.front(m,source.x,source.y)>.6 and rnd()<1/7 then eye=true end
    if eye and not (o.poison and o.soft) then
      amount=C.sleeper(m,amount,source)
      Y.blind(m)
      return amount*(o.stone and 1 or 1.6)
    end
    if m.wine then amount=C.sleeper(m,amount,source) end
    if m.blindT and source then m.heard=nil end
    if source and source==G.hero and m.day then m.day=nil m.target=source end
    return amount
  end
  local function dark(m,dt)
    m.blindT=m.blindT-dt
    m.target,m.wind=nil,nil
    if m.blindT<=0 then
      m.blindT,m.extra,m.hold=nil,nil,nil
      m.eyeT=G.time+Y.REST
      G.act(m,'clear',1.3)
      -- He looks for his guest again.
      m.alert=8
      return true
    end
    if m.pose>0 then return true end
    m.hold='blind'
    local x,y,t=G.listen(m,m.heard or -9)
    if x and not m.ear then
      m.heard=t
      m.ear={x=x,y=y,t=.55}
      said(m,sounds)
    end
    if m.ear then
      -- First the ear turns to the sound. So the player sees where the rock goes.
      local e=m.ear
      e.t=e.t-dt
      local done=C.turn(m,e.x-m.x,e.y-m.y,4.4,dt)
      if e.t<=0 and done then
        m.ear=nil
        local s={x=e.x,y=e.y,dead=false,edge=.1}
        local d=sqrt((e.x-m.x)^2+(e.y-m.y)^2)
        m.hold=nil
        G.startDeed(m,d<2.9 and grab or guess,s,d)
      end
    elseif rnd()<dt*.35 then G.act(m,'grope',1.7) end
    return true
  end

  -- His day --------------------------------------------------------------------------------------------
  -- In the cave: he sits by the fire. When he sees a guest he shuts the door. When he loses the guest he opens it and counts.
  local function indoors(m,dt)
    local h=G.hero
    if m.target==h then
      m.day,m.hold=nil,nil
      m.lostAt=nil
      if D0.open and not m.stamped then
        m.stamped=true
        G.stopDeed(m) m.wind=nil
        G.face(m,h.x,h.y) G.act(m,'stomp',1.1) kit.speak(m,'A guest! Stay for the meal.')
        m.shutT=G.time+.6
        return true
      end
      if m.shutT then if G.time>m.shutT then m.shutT=nil Y.shut() end return m.pose>0 end
      return false
    end
    -- A beast or a helper of the hero fights him as any other foe does.
    local t=m.target
    if t and not t.dead and G.hostile(m,t) then m.day,m.hold,m.lostAt=nil,nil,nil return false end
    m.stamped=nil
    if m.shutT then if G.time>m.shutT then m.shutT=nil Y.shut() end return true end
    if m.pose>0 then return true end
    -- The guest hides. He looks for a time, and then his sheep are hungry.
    if not D0.open and m.day~='open' then
      m.lostAt=m.lostAt or G.time
      if G.time-m.lostAt<Y.CALM then return false end
      m.day='open'
    end
    if m.day then
      local x,y=sill[1],sill[2]
      if m.day=='open' then
        m.hold=nil
        local d=C.walk(m,x,y,m.def.speed*.75,dt)
        if d<.5 then
          m.day='count' m.countT=G.time+45
          G.face(m,m.x+1,m.y) G.act(m,'heavy',1.4) Y.free()
          kit.speak(m,'Out with you. One. Two.')
          C.once('counts','He opens the door and counts his flock. He looks at faces, and he does not look below a belly.')
        end
        return true
      end
      -- He sits beside the door. A guest who walks past him is a guest that he sees.
      m.fx,m.fy=1,0
      m.hold='sit'
      if rnd()<dt*.3 then G.act(m,'count',3) said(m,counts) end
      if G.time>m.countT then m.day=nil end
      local d=sqrt(C.far(m,h))
      if d<(h.sneak and 5.2 or 9) and G.hostile(m,h) and World.sight(m.x,m.y,h.x,h.y) then m.target,m.alert=h,8 m.hold=nil end
      return true
    end
    -- He sits by the fire.
    local dx,dy=home[1]-m.x,home[2]-m.y
    if dx*dx+dy*dy>.5 then m.hold=nil C.walk(m,home[1],home[2],m.def.speed*.6,dt)
    else
      m.hold='sit' G.face(m,P.fire[1],P.fire[2])
      if rnd()<dt*.12 then G.act(m,rnd()<.5 and 'scratch' or 'count',2.8) end
    end
    m.think=m.think-dt
    if m.think<=0 then
      m.think=.3
      local d=sqrt(C.far(m,h))
      -- He sits with his face to the fire, so the way along the wall behind him is dark.
      local sees=C.front(m,h.x,h.y)>.1
      if G.hostile(m,h) and d<(h.sneak and (sees and 4 or 1.8) or sees and 13 or 6) and World.sight(m.x,m.y,h.x,h.y) then m.hold,m.target,m.alert=nil,h,8 C.set('seen_cyclops',true) return true end
      local x,y,t=G.listen(m,m.heard or -9)
      if x then m.heard=t if d<8 then G.act(m,'look',1.2) G.face(m,x,y) end end
    end
    return true
  end
  local function update(m,dt)
    if m.blindT then return dark(m,dt) end
    if (m.wine or #C.jars>0) and G.thirst(m,dt) then m.day=nil return true end
    if m.wine==nil and m.asleep then m.asleep=nil end
    if within(m) then return indoors(m,dt) end
    if m.target then m.hold=nil if m.target==G.hero then C.set('seen_cyclops',true) end return false end
    -- Outside he sits with his flock for a time, and then he walks.
    m.sitT=(m.sitT or 4+rnd()*6)-dt
    if m.sitT<0 then m.sits=not m.sits m.sitT=m.sits and 14+rnd()*10 or 8+rnd()*8 m.hold=m.sits and 'sit' or nil end
    if m.sits then
      if m.pose<=0 and rnd()<dt*.15 then G.act(m,rnd()<.6 and 'count' or 'scratch',2.8) end
      m.think=m.think-dt
      if m.think<=0 then
        m.think=.3
        local h=G.hero
        local d=sqrt(C.far(m,h))
        if G.hostile(m,h) and d<(h.sneak and 3.6 or 9) and World.sight(m.x,m.y,h.x,h.y) then m.target,m.alert,m.sits,m.hold=h,8,nil,nil end
      end
      return true
    end
    return false
  end
  local c=X.creatures.cyclops
  c.update,c.harm=update,harm
  -- He lives on the pasture by day and in the cave at night, and so does his ram. When one of them falls, both places rest.
  G.on('kill',function(m)
    local s=m.spawner
    if s and (s.on=='greek_day' or s.on=='greek_night') and m.mob~='sheep' then
      for _,q in ipairs(World.places.spawns) do if q~=s and q.k==s.k and (q.on=='greek_day' or q.on=='greek_night') then q.ready=max(q.ready or 0,s.ready or 0) end end
    end
  end)
  G.on('kill',function(m,_,mine)
    if m.mob~='cyclops' then return end
    m.extra,m.hold=nil,nil
    if mine then C.set('cyclops',(C.flag 'cyclops' or 0)+1) end
  end)

  -- The great ram ------------------------------------------------------------------------------------------
  local offers={}
  G.on('focus',function(h,offer)
    if h.shade or C.ride or h.mount or h.boat then return end
    for i=1,#G.mobs do
      local m=G.mobs[i]
      if m.mob=='great_ram' and not m.dead and not m.angry then
        local d=sqrt(C.far(m,h))
        if d<1.9 then
          local o=offers[m]
          if not o then o={kind='greek',label='Hide under the ram',run=Y.climb,mob=m,x=m.x,y=m.y} offers[m]=o end
          o.x,o.y=m.x,m.y
          offer(max(.1,d-.9),m.x,m.y,o)
        end
      end
    end
  end)
  local speed=1.95
  function Y.climb(f)
    local h,m=G.hero,f.mob
    if C.ride or not m or m.dead or h.casting then return false end
    for _,e in ipairs(G.mobs) do
      if e.mob=='cyclops' and not e.dead and not e.blindT and not (e.wine and e.wine.state=='sleep') and e.target==h and C.far(e,h)<200 and World.sight(e.x,e.y,h.x,h.y) then
        G.say('He looks at you. Get out of his sight first.',C.BAD) G.sound('deny') return false
      end
    end
    offers[m]=nil
    h.x,h.y,h.z,h.fx,h.fy=m.x,m.y,m.z,m.fx,m.fy
    C.ride={hp=m.hp,spawner=m.spawner,t=0,bleat=3}
    -- The place of the ram in the flock stays taken while it carries the hero.
    m.spawner=nil C.remove(m)
    h.meek,h.sneak,h.want,h.swingT=true,nil,nil,nil
    -- A creature keeps its old target for a moment, so this ends each hunt at once.
    for _,e in ipairs(G.mobs) do if e.target==h then e.target=nil e.hunt=nil end end
    G.sound('sheep_call',h) G.burst(h.x,h.y,h.z+8,8,240,232,214,1.2)
    C.once('ram','You hang below the belly of the ram, with both hands in the wool. Button '..G.key('b')..' lets go.')
    return true
  end
  function Y.letgo(quiet)
    local r,h=C.ride,G.hero
    if not r then return end
    C.ride=nil h.meek=nil h.greekRam=nil
    local x,y=G.place(h.x-h.fx*.9,h.y-h.fy*.9)
    if (x-h.x)^2+(y-h.y)^2>4 then x,y=h.x,h.y end
    local m=G.spawn('great_ram',h.x,h.y,{hp=r.hp,spawner=r.spawner})
    m.fx,m.fy=h.fx,h.fy
    h.x,h.y=x,y h.z=World.z(x,y)
    h.cool=max(h.cool or 0,.3)
    if not quiet then G.sound('sheep_call',h) end
    return m
  end
  local button=G.button
  function G.button(b,h)
    if C.ride then
      if b=='b' then Y.letgo() return true end
      if b=='start' or b=='back' then return false end
      -- Button A still opens the way out of the cave. All other buttons need a free hand.
      if b=='a' then
        local f=G.focus
        if f and f.kind=='enter' then C.M.do_.enter(f) return true end
      end
      G.sound('deny') return true
    end
    return button and button(b,h) or false
  end
  G.on('update',function(dt)
    local r,h=C.ride,G.hero
    if not r then return end
    if h.hp<=0 or h.shade or h.boat or h.mount then Y.letgo(true) return end
    r.t=r.t+dt
    r.bleat=r.bleat-dt
    if r.bleat<=0 then r.bleat=5+rnd()*5 G.sound('sheep_call',h,.7) end
    -- He counts the back of each animal that goes past.
    for i=1,#G.mobs do
      local e=G.mobs[i]
      if e.mob=='cyclops' and not e.dead and e.day=='count' and not r.counted and C.far(e,h)<12 then
        r.counted=true
        G.act(e,'count',3) kit.speak(e,'My ram. You are slow today. Is the wool so heavy?')
      end
    end
  end)
  -- A held button calls these functions without a press.
  for _,name in ipairs{'attack','dodge','cast'} do
    local plain=G[name]
    G[name]=function(...) if C.ride then return end return plain(...) end
  end
  -- He goes at the pace of an old ram.
  local step=G.updateHero
  function G.updateHero(dt,ix,iy)
    if C.ride then
      local h=G.hero
      local slow=h.slowBy
      h.slowBy=1-speed/(4.7+h.stat.grace*.008)
      step(dt,ix,iy)
      h.slowBy=slow
      return
    end
    return step(dt,ix,iy)
  end
  local travel=G.travel
  -- The dots pass on what another pack gives, such as the flight of a gryphon.
  function G.travel(...)
    local r,h=C.ride,G.hero
    local was=r and within(h)
    local a,b,c=travel(...)
    if r and not within(h) then
      local counted=r.counted
      local m=Y.letgo(true)
      if m and h.y>=C.LAND then C.remove(m) end
      if was and h.y<C.LAND then
        G.say('The ram carries you out into the light.',C.GOLD) G.sound('triumph')
        if counted and C.once 'under' then
          h.fame,h.honour=h.fame+25,h.honour+10
          C.hand(G.relic 'ram_fleece')
          G.say('A thick lock of its wool stays in your hands.',C.GOLD)
        end
      end
    end
    return a,b,c
  end

  -- The food of the shepherd ----------------------------------------------------------------------------------
  C.acts.cheese={r=1.6,label='Take a cheese',able=function(h,q) return h.play>=(C.flag(q.key) or 0) end,use=function(f)
    local q=f.find
    C.set(q.key,floor(G.hero.play+1500))
    C.hand(G.item('goat_cheese',2))
    G.noise(q.x+.5,q.y+.5,6,'hero')
  end}
  C.acts.jar={r=1.7,label='Fill a jar',able=function(h,q) return h.play>=(C.flag(q.key) or 0) end,use=function(f)
    local q=f.find
    C.set(q.key,floor(G.hero.play+2400))
    C.hand(G.item('strong_wine',1))
    G.say('It smells strong enough for three giants.',C.PALE)
  end}
end
function Y.fresh() Y.door.open,Y.door.u,Y.live=true,0,nil if C.G and C.G.hero then C.G.hero.meek=nil end end
return Y
