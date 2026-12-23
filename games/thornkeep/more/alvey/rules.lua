-- The rules of Alvey: the letter, the mist, the ferry, the arch, the Star Pool, the secrets and the life of Lindenhall.
-- The flags of the hero start with alvey_. The rules use the letter flag, so a lost item changes nothing.
return function(A,G,kit)
  local D,P,X,World,Sky=require 'defs',require 'places',require 'data',require 'world',require 'sky'
  local floor,min,max,abs,sqrt,sin,cos,pi,rnd=math.floor,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.pi,math.random
  local place,W,LAND=P.alvey,D.W,D.LAND
  local words=A.words
  local pick,face,speak=kit.pick,kit.face,kit.speak
  local gold,blue='ffda48','9ad0ff'
  local Q={}
  local deny                              -- deeds.lua gives this function.
  local function dist2(a,b,x,y) return (a-x)^2+(b-y)^2 end
  -- The scene file needs the renderer, and the tests have none.
  local function view() return A.view end
  -- Return true on the isle, on its sea and at the pier of Frostmark.
  function A.near(h) return h.y<LAND and ((h.x-52)^2+(h.y-52)^2<=70*70 or (h.x-place.north.x)^2+(h.y-place.north.y)^2<=40*40) end
  G.on('scene',function(scene,draw)
    G.lookUp=0
    if not A.near(G.hero) then return end
    if not A.view then A.view=require 'more.alvey.view'(A,G,require 'render') A.view.trip=Q.trip end
    A.view.scene(scene,draw)
  end)
  -- Give an item that the hero has only once. A full pack drops it at his feet, and it stays there for a long time.
  local function gift(id,o)
    if G.give(id,1,o) then return true end
    local h=G.hero
    G.bodies[#G.bodies+1]={body=true,x=h.x+.6,y=h.y+.6,z=World.z(h.x+.6,h.y+.6),name=X.items[id].name,items={G.item(id,1,o)},t=9999,age=9,icon=X.items[id].icon}
    G.say('Your pack is full. The '..X.items[id].name..' lies at your feet.','ff6a7a')
    return true
  end

  -- The letter ---------------------------------------------------------------------
  function Q.read() G.open('say',{who='Leaf Letter',text=words.letter}) return true end
  function Q.letter()
    local h=G.hero
    if h.flags.alvey_letter then return end
    h.flags.alvey_letter=true
    gift('alvey_letter')
    G.say('You have a letter from an unknown town.',gold) G.sound('rank')
  end
  local people={}                         -- The talk of each role. A function returns true when it did the work.
  A.people=people
  function people.elf_messenger(m)
    local h=G.hero
    if h.flags.alvey_letter then
      if G.count('alvey_letter')==0 then G.open('say',{who=m.name,text={'You lost the letter. The leaf has more than one copy. Here.'},done=function() gift('alvey_letter') end}) return true end
      speak(m,h.flags.alvey_found and pick(X.talk.elf_messenger) or 'The new pier lies on the north coast of Frostmark.') return true
    end
    G.open('say',{who=m.name,text=words.messenger,done=function() Q.letter() Q.read() end})
    return true
  end

  -- The elder ----------------------------------------------------------------------
  -- The arch opens after this talk. The pack elves replaces A.trust, and there the arch opens for a Guest.
  function Q.seen() local n,left=0 for _,p in ipairs(words.places) do if G.hero.flags['alvey_'..p.id] then n=n+1 else left=left or p end end return n,left end
  function A.trust(m)
    local h=G.hero
    if not h.flags.alvey_arch then
      G.open('say',{who=m.name,text=words.elder,done=function()
        if h.flags.alvey_arch then return end
        h.flags.alvey_arch=true
        h.arches[place.arch.n]=true
        gift('star_vial',{full=true})
        h.fame,h.honour=h.fame+25,h.honour+10
        G.say('The Alvey Arch now knows you.',gold) G.say('The elder gives you a Star Vial.',gold) G.sound('rank')
      end})
      return true
    end
    if G.count('star_vial')==0 then
      G.open('say',{who=m.name,text={'You lost your vial. The pool does not mind. Take another one.'},done=function() if G.count('star_vial')==0 then gift('star_vial',{full=false,name='Empty Star Vial'}) end end}) return true
    end
    local n,left=Q.seen()
    if not left and not h.flags.alvey_charm then
      G.open('say',{who=m.name,text=words.all,done=function()
        if h.flags.alvey_charm then return end
        h.flags.alvey_charm=true
        gift('charm',{name='Linden Charm',marks={wit=6,regen=2,hp=14},q=2})
        h.fame=h.fame+40 G.sound('triumph')
      end})
      return true
    end
    if left and rnd()<.7 then speak(m,n==0 and 'Walk through the isle. The White Stones lie in the north.' or 'You have not seen '..left.name..' yet.') return true end
    speak(m,pick(X.talk.elf_elder)) return true
  end
  function people.elf_elder(m) return A.trust(m) end

  -- The mist -----------------------------------------------------------------------
  -- A wall of mist lies around the isle. It opens for a hero with the letter and for one who knows the isle.
  local MX,MY,OUT,IN=52,52,59,48
  function Q.guest(h) return h.flags.alvey_letter or h.flags.alvey_found or h.flags.alvey_arch end
  A.guest=Q.guest
  local function rim(x,y,r)
    local a=math.atan2(y-MY,x-MX)
    -- The open sea lies between the east and the south of the isle.
    for k=0,40 do
      local b=a+(k%2==0 and 1 or -1)*floor((k+1)/2)*.12
      local u,v=MX+cos(b)*r,MY+sin(b)*r
      if World.clear(u,v,.28,true) then return u,v end
    end
  end
  function Q.turnBack()
    local h=G.hero
    local ship=h.ship
    local x,y=rim(h.x,h.y,OUT)
    if h.boat and not ship and x then
      h.x,h.y,h.z=x,y,World.z(x,y)
      G.jump,G.fade,G.target,G.focus=true,1,nil,nil
      G.populate(true)
    else
      local p=place.north G.travel(p.x+.5,p.y+.5,true)
      -- A large ship of the hero comes out of the mist at the same coast. A ship of others stays behind.
      if ship and ship.mine and not ship.sunk then package.loaded.ship.call(p.x+.5,p.y+.5) end
      G.fade=1
    end
    G.say('The mist turns you around. You see the same waves again.','c8d8e8')
    if not h.flags.alvey_mist then h.flags.alvey_mist=true G.say('Somebody must invite you to the land behind it.','c8d8e8') end
    G.sound('elfboat_mist')
  end
  local function haze(dt)
    local h,w=G.hero,G.weather
    local want=0
    if h.y<LAND then
      local d=sqrt(dist2(h.x,h.y,MX,MY))
      -- The mist knows a hero on each way over the sea: in a boat, on a large ship and in the air.
      if not Q.trip and (h.boat or h.ship or (h.air or 0)>0) and d<OUT+3 then
        if not Q.guest(h) then
          want=min(1,(OUT+3-d)/9)*.95
          if d<IN then Q.turnBack() end
        else
          -- The mist closes and opens again.
          want=max(0,min((OUT+3-d)/7,(d-44)/7,1))*.9
          if d<54 and not Q.opened then Q.opened=true G.say('The mist knows the leaf. It opens before you.',blue) G.sound('elfboat_mist') G.sound('alvey_chime') end
        end
      elseif not Q.trip and not Q.guest(h) then
        -- A stranger on the coast of Frostmark sees only a wall of mist, which the scene draws. A thin part of it reaches him.
        want=max(0,min(1,(OUT+3-d)/8))*.35
        if d<IN then Q.turnBack() end
      end
      if d>OUT+8 then Q.opened=nil end
      if Q.trip then want=max(want,Q.trip.haze) end
      -- A thin mist lies on the isle in the first hours of the day.
      if d<48 then local s=Sky.solar(G.clock) want=max(want,.34*max(0,1-abs(s-6.1)/1.9)) end
    end
    local now=w.dew or 0
    if want==0 and now<.005 then w.dew=nil else w.dew=now+max(-dt*(Q.trip and 1.2 or .55),min(dt*(Q.trip and 1.2 or .55),want-now)) end
  end

  -- The ferry ----------------------------------------------------------------------
  -- The hero leaves the saddle at once. With G.getOff a normal end of a ride takes a moment, and a reason such as boat ends it now.
  local function dismount(why) if not G.hero.mount then return end if G.getOff then G.getOff(why) else G.ride() end end
  -- The white boat sails alone. It leaves one pier, goes through the mist and comes out in front of the other pier.
  -- Both parts of the way run along the axis x in the west of each pier, where the sea is open. The boat turns around in the mist.
  local LEG,TIME=17,4.4
  local nap={kind='elfnap',label='Sleep',x=0,y=0}   -- The word on the button while the boat sails.
  local other={[place.pier]=place.north,[place.north]=place.pier}
  local function rest(h) Q.trip,G.focus=nil,nil if view() then view().trip=nil end h.boat,h.hull,h.under=nil,nil,nil end
  -- A waystone or an arch can end the trip early. The white boat then goes home on its own and leaves no boat behind.
  local travel=G.travel
  function G.travel(...) if Q.trip then rest(G.hero) end return travel(...) end
  local function row(h,x,y) h.x,h.y=x,y h.z=World.z(x,y) end
  function Q.sail(from)
    local h=G.hero
    if Q.trip or h.shade then return end
    dismount('boat')
    h.sneak,h.swingT,h.gather,h.casting,h.fishing=nil,nil,nil,nil,nil
    local t={from=from,to=other[from],t=0,leg=1,haze=0,speed=0,dx=-1,dy=0,x0=from.bx+.5,x1=from.bx+.5-LEG}
    Q.trip=t
    if view() then view().trip=t end
    -- No creature aims at a body with the field under.
    h.boat,h.hull,h.under=true,'whiteboat_away',true
    row(h,t.x0,from.by+.5) h.fx,h.fy=t.dx,0
    G.jump,G.fade,G.target,G.focus=true,.8,nil,nil
    G.sound('elfboat_sail') G.sound('splash')
    G.say('The white boat leaves the pier. You can sleep on the way.')
  end
  function Q.arrive()
    local t,h=Q.trip,G.hero
    if not t then return end
    rest(h)
    local p=t.to
    if t.leg==1 then G.travel(p.x+.5,p.y+.5,true)
    else
      local x,y=G.place(p.x+.5,p.y+.5)
      row(h,x,y) G.jump,G.fade=true,.7
      for _,m in ipairs(G.mobs) do if m.pet or m.escort then local a,b=G.place(x-p.dx,y-p.dy,m.r) m.x,m.y,m.target,m.path=a,b,nil,nil m.z=World.z(a,b) end end
      G.visit()
    end
    h.fx,h.fy=-p.dx,-p.dy
    G.weather.dew=nil
    G.sound('splash')
    G.say(p==place.pier and 'You step on the pier of Alvey.' or 'You step on the pier of Frostmark.')
  end
  local function voyage(dt)
    local t,h=Q.trip,G.hero
    if h.shade or h.hp<=0 then rest(h) return end
    t.t=t.t+dt
    local u=min(1,t.t/TIME)
    -- The boat starts slowly from a pier and stops slowly at the other one. In the mist it keeps its speed.
    local k=t.leg==1 and u*u*(1.6-.6*u) or 1-(1-u)^2*(1.6-.6*(1-u))
    local x=t.x0+(t.x1-t.x0)*k
    t.speed=abs(x-h.x)/max(dt,.001)
    t.haze=t.leg==1 and max(0,(u-.42)/.5) or max(0,1-u/.5)
    row(h,x,(t.leg==1 and t.from or t.to).by+.5)
    h.fx,h.fy=t.dx,0
    if u<1 then return end
    if t.leg==2 then Q.arrive() return end
    -- The land changes in the thick of the mist. The pets go to the other pier and wait there.
    local p=t.to
    h.boat=nil
    travel(p.x+.5,p.y+.5,true)
    h.boat=true
    t.leg,t.t,t.dx=2,0,1
    t.x0,t.x1=p.bx+.5-LEG,p.bx+.5
    h.hull='whiteboat'
    row(h,t.x0,p.by+.5) G.jump=true
    G.weather.dew=1
    G.sound('elfboat_mist')
    if p==place.pier and not h.flags.alvey_found then G.sound('alvey_chime') end
  end
  function people.elf_ferry(m)
    local h=G.hero
    local from=dist2(m.npc.x,m.npc.y,place.pier.x,place.pier.y)<200 and place.pier or place.north
    if from==place.north and not Q.guest(h) then
      G.open('say',{who=m.name,text={'This boat goes to a place that is on no map. I carry only guests.','Did somebody give you a letter? A messenger of my people went to Whitepike.'}}) return true
    end
    G.open('say',{who=m.name,text={from==place.north and (h.flags.alvey_found and 'Back to the lindens? The boat is ready.' or 'A leaf letter. So you are the one. The boat is ready, and it wants no gold.') or 'The boat goes to the coast of Frostmark. Do you want to leave?'},yes='Sail',ask=function() Q.sail(from) end})
    return true
  end
  -- Nothing hurts the hero on the white boat.
  local hurt=G.hurt
  function G.hurt(t,...) if Q.trip and t==G.hero then return 0 end return hurt(t,...) end
  G.on('save',function(s,h)
    local t=Q.trip
    if t then s.hero.x,s.hero.y,s.hero.boat=t.from.x+.5,t.from.y+.5,nil end
  end)

  -- The first steps on the isle and its places ----------------------------------------
  local isle={[place.region]=true,[place.wood]=true,[100+place.town]=true}
  function Q.find(id,text,fame)
    local h=G.hero
    if h.flags['alvey_'..id] then return false end
    h.flags['alvey_'..id]=true
    if text then G.say(text,gold) end
    h.fame=h.fame+(fame or 5)
    return true
  end
  G.on('visit',function(r)
    if not isle[r] or G.hero.shade or not Q.guest(G.hero) then return end
    if Q.find('found',nil,30) then
      G.say('You found Alvey, the Elf Isle.',gold) G.sound('triumph')
      if A.unveil then A.unveil() end
    end
  end)
  local function look()
    local h=G.hero
    -- The first time at the lake, the view goes up to the crown of the great linden.
    if not h.flags.alvey_vista and not Q.trip and World.build[World.at(h.x,h.y)]==0 and dist2(h.x,h.y,54,56)<180 then
      h.flags.alvey_vista=true
      if view() then view().vista=0 end
      G.sound('alvey_harp')
    end
    for _,p in ipairs(words.places) do
      if not h.flags['alvey_'..p.id] then
        local q=place[p.at]
        if dist2(h.x,h.y,q.x,q.y)<p.r*p.r then
          Q.find(p.id,p.say,8) G.sound('rank')
          local _,left=Q.seen()
          if not left then G.say('You know each place of the isle now. The elder wants to hear of it.',gold) end
        end
      end
    end
  end

  -- The Star Pool --------------------------------------------------------------------
  function Q.drink()
    local h=G.hero
    if h.shade then G.revive(1) end
    G.act(h,'kneel',1.5)
    h.hp,h.mana,h.stam=h.max,h.maxMana,h.maxStam
    h.poison,h.poisonT,h.bleed=nil,0,nil
    if view() then view().blessed=G.time end
    G.burst(place.pool.x,place.pool.y,World.z(h.x,h.y)+6,26,150,200,255,2.4,{up=60}) G.sound('alvey_pool')
    for _,it in ipairs(h.pack) do if it.id=='star_vial' and not it.full then it.full,it.name=true,nil G.say('The vial fills with light.',blue) end end
    if Q.find('pool',nil,10) then G.say('You drink light. It is cool, and it tastes of nothing.',blue) else G.say('The light of the pool runs through you.',blue) end
    if A.save then A.save() end
    return true
  end
  function Q.sip(it,h)
    if not it.full then return deny('The vial is empty. The Star Pool fills it.') end
    if h.hp>=h.max and h.mana>=h.maxMana and not h.poison and not h.bleed then return deny('You need no light now.') end
    it.full,it.name=false,'Empty Star Vial'
    h.hp,h.mana=h.max,h.maxMana h.poison,h.poisonT,h.bleed=nil,0,nil
    G.act(h,'drink',1.1) G.burst(h.x,h.y,h.z+16,22,150,200,255,2,{up=50}) G.sound('alvey_pool')
    return true
  end

  -- The bell, the ring, the seat, the harp and the door -----------------------------------
  function Q.ring(quiet)
    if view() then view().rung=G.time end
    G.sound('alvey_bell',place.bell,quiet and .8 or 1,1,30)
  end
  local do_={}
  A.things=do_
  function do_.starpool() Q.drink() end
  function do_.drownedbell()
    local h=G.hero
    if not G.night() then G.say('You strike the bell. It gives no sound by day.') G.sound('hit',h,.3) return end
    if h.flags.alvey_pearl then Q.ring() G.say('The bell sings back to you.',blue) return end
    h.flags.alvey_pearl=true
    Q.ring() G.burst(place.bell.x,place.bell.y,30,16,150,240,210,2)
    gift('pearl') G.say('The bell opens like a flower. A pearl rolls out of it.',gold)
  end
  -- Nobody tells the hero about the ring of mushrooms. By day it makes his feet light, and at night it carries him to the White Stones.
  function do_.fairyring()
    local h=G.hero
    dismount('leave')
    if G.night() then
      G.sound('blink') G.sound('alvey_chime') G.burst(h.x,h.y,h.z+10,24,170,220,255,2.4,{up=60})
      G.travel(place.stones.x,place.stones.y,true)
      if not h.flags.alvey_ring then
        h.flags.alvey_ring=true h.fame=h.fame+12
        gift('ring',{name='Ring of the Round Dance',marks={grace=7,luck=8,haste=4},q=2}) G.say('You danced all night and it took one breath. A ring is on your finger.',gold) G.sound('rank')
      else G.say('The mushrooms turn, and you stand between white stones.',blue) end
    else
      h.swift=max(h.swift or 0,60) G.sound('alvey_chime') G.burst(h.x,h.y,h.z+6,14,200,240,160,1.6)
      if (h.ringT or -99)<G.time-60 then h.ringT=G.time G.say('Your feet want to dance. You are fast for a minute.',blue) end
    end
  end
  -- Nobody tells the hero about the stone seat on the south coast. An hour goes by like a breath.
  function do_.stoneseat()
    local h=G.hero
    if G.quiet<6 then return deny('You cannot rest with foes near.') end
    dismount('leave')
    G.act(h,'sit',3) h.seated=nil
    G.clock=G.clock+60 Sky.pass(G.weather)
    h.hp,h.mana,h.stam=min(h.max,h.hp+h.max*.3),h.maxMana,h.maxStam
    G.fade=1 G.sound('elfwood_water')
    if not h.flags.alvey_seat then
      h.flags.alvey_seat=true h.fame=h.fame+8
      h.base.wit=h.base.wit+2 G.recalc()
      G.say('You watch the sea for an hour, and a thought comes that was never yours. +2 Wit.',gold) G.sound('rank')
    else G.say('An hour goes by like a breath.') end
  end
  function do_.elfharp()
    local h=G.hero
    G.act(h,'cast',1.4) G.sound('alvey_harp') h.song=true h.songT=G.time+2.4
    if not h.flags.alvey_harp then h.flags.alvey_harp=true G.say('The strings know the song. Your hands only follow.',blue) end
    for _,m in ipairs(G.mobs) do if m.npc and A.elf(m) and dist2(m.x,m.y,h.x,h.y)<30 and not m.sat then face(m,h.x,h.y) G.act(m,'cheer',1.6) end end
  end
  function do_.hollowdoor()
    G.sound('deny')
    G.say(pick{'The door is shut. A slow wind goes in and out below it.','The door has no handle and no lock. The rune is warm.','You knock. Far below, something knocks back.'})
  end
  function A.elf(m) local r=m.npc and m.npc.role return r and r:sub(1,4)=='elf_' end

  -- The hooks of the deeds -----------------------------------------------------------
  function Q.deeds(M,o)
    deny=o.deny
    A.save=M.save
    local L=o.labels
    L.starpool,L.drownedbell,L.fairyring,L.stoneseat,L.elfharp,L.hollowdoor='Drink','Touch','Step in','Sit down','Play','Knock'
    for k,f in pairs(do_) do M.do_[k]=function(f2) return do_[k](f2) end end
    M.do_.elfnap=function() Q.arrive() end
    local talk,arch,act=M.do_.talk,M.do_.arch,M.act
    M.do_.talk=function(f)
      local m=f.mob
      local fn=not G.hero.shade and m and m.npc and people[m.npc.role]
      if fn then
        for _,q in ipairs(G.hero.quests) do if q.kind=='deliver' and q.to==m.npc.name and G.count('letter')>0 then return talk(f) end end
        face(m,G.hero.x,G.hero.y) m.ai,m.wx=5,nil
        if fn(m,f) then return end
      end
      return talk(f)
    end
    M.do_.arch=function(f)
      local q=place.arch
      if f and f.x and dist2(f.x,f.y,q.x+.5,q.y+.5)<36 and not G.hero.flags.alvey_arch then G.sound('deny') G.say('The arch of Alvey sleeps. The elder of Lindenhall can wake it.') return end
      return arch(f)
    end
    -- The action button ends the trip on the white boat early.
    M.act=function(held) if Q.trip then if not held and Q.trip.t>.4 then Q.arrive() end return end return act(held) end
    -- The boat sails alone, so sleep is the only word on the button.
    local find=G.findFocus
    function G.findFocus(...) if Q.trip then nap.x,nap.y=G.hero.x,G.hero.y G.focus=nap return end return find(...) end
    table.insert(M.quickList,2,'star_vial')
  end
  -- A shade can drink from the pool, and nobody can leave the white boat in open water.
  G.on('focus',function(h,offer)
    if h.shade and dist2(h.x,h.y,place.pool.x,place.pool.y)<9 then offer(0,place.pool.x,place.pool.y,{kind='starpool',label='Drink',x=place.pool.x,y=place.pool.y,tx=52,ty=52}) end
  end)
  -- The maps show the next step to a hero with the letter: first the pier of Frostmark, then the hall of the elder.
  -- A.wants(hero) tells if the elder has something for him now. The pack of the elves has a rule of its own.
  function A.wants(h) return not h.flags.alvey_arch end
  function Q.ui(U,o)
    A.unveil=U.unveil
    local goals=U.goals
    function U.goals(...)
      local l=goals(...)
      local h=G.hero
      if h.y<LAND and h.flags.alvey_letter and A.wants(h) then
        local hall=P.towns[place.town].hall
        l[#l+1]=h.flags.alvey_found and {x=hall[1]+.5,y=hall[2]+.5,name='The elder',c=gold} or {x=place.north.x+.5,y=place.north.y+.5,name='The white boat',c=gold}
      end
      return l
    end
  end

  -- The people -----------------------------------------------------------------------
  G.fighters.elf_guard,G.fighters.elf_hunter=true,true
  G.voiceOf.alvey_beast='wolf'
  G.gates.sunrise=function() local s=Sky.solar(G.clock) return s>4.8 and s<8.6 end
  local person=G.person
  function G.person(p)
    local m=person(p)
    if p.role=='elf_guard' or p.role=='elf_hunter' then
      local d=m.def
      d.hp,d.lo,d.hi,d.reach,d.sight,d.shot,d.speed=420,20,34,7,10,'arrow',3.9
      m.hp,m.max,m.arm=d.hp,d.hp,d.reach-m.edge
    end
    return m
  end
  local function act(m,name,other,time) local l=type(m.look)=='table' and m.look.acts G.act(m,l and l[name] and name or other,time) end
  -- One greeting in 5 seconds is enough, and the same person waits for 2 minutes.
  local greetT=0
  -- Return true for a tile with water at one of its corners and no deck.
  local water,terrain=D.t.water,World.terrain
  local function shore(x,y) local i=World.at(x,y) return World.floor[i]==0 and (terrain[i]==water or terrain[i+1]==water or terrain[i+W]==water or terrain[i+W+1]==water) end
  local function greet(dt)
    -- Nobody takes a walk with wet feet.
    for _,m in ipairs(G.mobs) do if m.npc and m.wx and not m.road and A.elf(m) and shore(m.wx,m.wy) then m.wx=nil end end
    greetT=greetT-dt
    if greetT>0 then return end
    greetT=.4
    local h=G.hero
    if h.shade or h.boat or h.sneak or h.wings then return end
    for _,m in ipairs(G.mobs) do
      local role=m.npc and m.npc.role
      if role and A.elf(m) and not m.dead and not m.target and not m.road and dist2(m.x,m.y,h.x,h.y)<16 and (m.greeted or -999)<G.time-120 and World.build[World.at(m.x,m.y)]==World.build[World.at(h.x,h.y)] then
        m.greeted=G.time greetT=5
        face(m,h.x,h.y) m.ai,m.wx=2.4,nil
        local s=role=='elf_messenger' and h.flags.alvey_letter and 'Safe roads, friend.' or G.night() and rnd()<.5 and pick(words.night) or pick(words.greet[role] or words.greet.other)
        speak(m,s)
        if not m.sat then act(m,'greet','raise',1.1) end
        return
      end
    end
  end
  -- The messenger calls the hero.
  local callT=0
  local function call(dt)
    callT=callT-dt
    if callT>0 then return end
    callT=1
    local h=G.hero
    if h.flags.alvey_letter or h.shade then return end
    for _,m in ipairs(G.mobs) do
      if m.npc and m.npc.role=='elf_messenger' and dist2(m.x,m.y,h.x,h.y)<90 then callT=11 face(m,h.x,h.y) m.ai,m.wx=3,nil m.greeted=G.time speak(m,words.greet.elf_messenger[1]) act(m,'greet','raise',1.2) return end
    end
  end

  -- The evening ----------------------------------------------------------------------
  -- At dusk the people of the streets walk over the bridges to the Star Pool. The singers sing, and the others sit and listen.
  local goes={elf_singer=1,elf_gardener=2,elf_child=2,elf_weaver=2,elf_hunter=2}
  local guests={}
  for pass=1,2 do for _,p in ipairs(P.people) do
    if p.town==place.town and goes[p.role]==pass and (p.roam or 0)>0 or p.town==place.town and p.role=='elf_singer' and pass==1 then
      if #guests<#place.dusk then guests[#guests+1]={p=p,seat=place.dusk[#guests+1]} end
    end
  end end
  Q.guests=guests
  -- The way from a street to the pool: to the ring street, along it to the closest bridge, and over the bridge.
  local c=place.lake
  local function way(x,y,tx,ty,back)
    local heads={{0,64.4,54,57,54},{pi/2,54,64.4,54,57},{pi,40.6,54,49.6,54.4},{-pi/2,54,40.6,54,48}}
    local a=math.atan2(y-c.y,x-c.x)
    local best,near=9
    for _,q in ipairs(heads) do local d=abs((q[1]-a+pi)%(2*pi)-pi) if d<best then best,near=d,q end end
    local l={}
    local turn=(near[1]-a+pi)%(2*pi)-pi
    local n=max(1,floor(abs(turn)/.35))
    for i=0,n do local b=a+turn*i/n l[#l+1]={c.x+cos(b)*11.7,c.y+sin(b)*11.7} end
    l[#l+1]={near[2],near[3]} l[#l+1]={near[4],near[5]} l[#l+1]={tx,ty}
    return l
  end
  local function reverse(l,x,y) local r={} for i=#l-1,1,-1 do r[#r+1]=l[i] end r[#r+1]={x,y} return r end
  function Q.evening() local s=Sky.solar(G.clock) return s>18.6 and s<23.6 end
  local function sit(g,m) m.sat,m.hx,m.hy,m.x,m.y,m.wx=g,g.seat[1],g.seat[2],g.seat[1],g.seat[2],nil m.z=World.z(m.x,m.y) m.held=0 end
  local function rise(g,m) m.sat,m.song,m.hx,m.hy=nil,nil,g.p.x,g.p.y m.pose=0 end
  local dinner=0
  local function evening(dt)
    dinner=dinner-dt
    if dinner>0 then return end
    dinner=.5
    local h=G.hero
    local late=Q.evening()
    for _,g in ipairs(guests) do
      local m=G.live[g.p]
      if m and not m.dead and not m.target and not m.escort then
        local s=g.seat
        -- A person who comes into the realm in the evening went to the pool long before the hero came.
        local fresh=not m.known
        m.known=true
        local here=dist2(h.x,h.y,m.x,m.y)<200
        if late and not m.sat and m.road~=g then
          -- A person who is out of sight is at the pool at once.
          if fresh or not here and dist2(h.x,h.y,s[1],s[2])>200 or World.build[World.at(m.x,m.y)]>0 and not here then sit(g,m)
          elseif World.build[World.at(m.x,m.y)]==0 then m.road,m.list,m.step,m.stuck=g,way(m.x,m.y,s[1],s[2]),1,0 end
        elseif not late and m.sat then
          rise(g,m)
          if here or dist2(h.x,h.y,g.p.x,g.p.y)<200 then m.road,m.list,m.step,m.stuck=g,reverse(way(g.p.x,g.p.y,s[1],s[2]),g.p.x,g.p.y),1,0
          else m.x,m.y=g.p.x,g.p.y m.z=World.z(m.x,m.y) end
        end
      end
    end
  end
  -- Lead the persons who walk, and keep the others in their places.
  local function lead(dt)
    for _,g in ipairs(guests) do
      local m=G.live[g.p]
      if m and not m.dead then
        if m.target then m.road=nil
        elseif m.road then
          local q=m.list[m.step]
          m.ai,m.wx,m.wy=2,q[1],q[2]
          local d=dist2(m.x,m.y,q[1],q[2])
          m.stuck=(m.last and abs(m.last-d)<.0004) and m.stuck+dt or max(0,m.stuck-dt) m.last=d
          if d<.5 or m.stuck>3 then
            if m.stuck>3 then m.x,m.y=q[1],q[2] m.z=World.z(m.x,m.y) end
            m.step,m.stuck,m.last=m.step+1,0,nil
            if m.step>#m.list then
              m.road,m.list,m.wx=nil,nil,nil
              if Q.evening() then sit(g,m) else m.hx,m.hy=g.p.x,g.p.y end
            end
          end
        elseif m.sat then
          m.ai,m.wx=2,nil
          m.held=(m.held or 0)-dt
          if m.held<=0 then
            m.held=5.6
            face(m,place.pool.x,place.pool.y)
            local what=g.seat[3]
            if what=='sing' then act(m,'sing','raise',m.song and 5.8 or 1.2)
            elseif what=='play' then act(m,'play','sit',5.8)
            else act(m,'sit','kneel',5.8) end
          end
        end
      end
    end
  end
  -- The singers take turns. The song has three lines, and a pause follows.
  local songT,line=2,0
  local parts={'verse','verse','refrain','close'}
  local function sing(dt)
    songT=songT-dt
    local h=G.hero
    if h.song and (h.songT or 0)<G.time then h.song=nil end
    if songT>0 then return end
    songT=1
    local choir=0
    for _,g in ipairs(guests) do
      local m=G.live[g.p]
      if m and m.sat and g.seat[3]=='sing' and not m.dead then
        choir=choir+1
        m.song=line%2==choir%2 or line%4==2
        if choir==1 and dist2(h.x,h.y,m.x,m.y)<700 then
          line=line+1
          G.sound('elf_song_'..parts[(line-1)%4+1],m,1,line%8>3 and 1.12 or 1,26)
          songT=(line%4==0 and 8 or 2.8)
          m.held=0
        end
      elseif m and m.song and not m.sat then m.song=nil end
    end
  end

  -- Sounds of the isle -----------------------------------------------------------------
  local restT=3
  local ear={x=0,y=0}
  local function hum(dt)
    restT=restT-dt
    if restT>0 then return end
    restT=2.2+rnd()*3.6
    local h=G.hero
    local r=World.region[World.at(h.x,h.y)]
    -- The game releases the sounds that nobody needs. A sound that comes only one time must be ready before its moment.
    local Audio=package.loaded.audio
    if Audio and A.near(h) then
      if dist2(h.x,h.y,place.pier.x,place.pier.y)<900 or dist2(h.x,h.y,place.north.x,place.north.y)<900 then Audio.near('elfboat') end
      Audio.near('alvey')
      if Q.evening() then Audio.near('elf_song') end
    end
    if h.y>=LAND or not isle[r] or World.build[World.at(h.x,h.y)]>0 then return end
    local s=Sky.solar(G.clock)
    local town,wood=r==100+place.town,r==place.wood
    local lake=dist2(h.x,h.y,c.x,c.y)
    ear.x,ear.y=h.x+rnd(-7,7),h.y+rnd(-7,7)
    local id
    local k=rnd()
    if lake<190 and k<.3 then id='elfwood_water' ear.x,ear.y=c.x,c.y
    elseif lake<150 and k<.45 then id='elfwood_leaves' ear.x,ear.y=place.tree.x,place.tree.y
    elseif s>20.6 or s<5 then id=wood and (k<.7 and 'elfwood_owl' or 'elfwood_cricket') or town and k<.75 and 'alvey_chime' or k<.9 and 'elfwood_cricket' or 'elfwood_owl'
    elseif s>18.6 then id=k<.7 and 'elfwood_cricket' or 'elfwood_frog'
    else id=wood and 'elfwood_dove' or pick{'elfwood_robin','elfwood_finch','elfwood_robin','elfwood_dove'} end
    G.sound(id,ear,(id=='elfwood_cricket' or id=='elfwood_frog') and .4 or .8,.94+rnd()*.12,18)
  end
  -- The drowned bell rings by itself at night.
  local bellT=20
  local function toll(dt)
    if not G.night() then return end
    bellT=bellT-dt
    if bellT>0 then return end
    bellT=38+rnd()*30
    if dist2(G.hero.x,G.hero.y,place.bell.x,place.bell.y)<900 and G.hero.y<LAND then Q.ring(true) end
  end

  -- The unicorns ----------------------------------------------------------------------
  -- Creatures come into the realm only far from the hero. A hero who waits at the stones for the sunrise must still see the unicorns,
  -- so they walk to him out of the trees at both sides. In the morning they go back and leave a little light.
  local stones,herd=place.stones
  for _,s in ipairs(P.spawns) do if s.k=='unicorn' and dist2(s.x,s.y,stones.x,stones.y)<100 then herd=s end end
  -- Find the edge of the clearing with a free way to x,y. The search starts at the side a.
  local function edge(x,y,a)
    for k=0,23 do
      local b=a+(k%2==0 and 1 or -1)*floor((k+1)/2)*.26
      local u,v=stones.x+cos(b)*11.5,stones.y+sin(b)*11.5
      if World.clear(u,v,.5) and World.way(u,v,x,y,.45) then return u,v end
    end
    return G.place(x,y,.5)
  end
  -- Another pack can show the unicorn as a white horse until its own look is ready. The herd and the book then keep the look with a horn.
  local cast=require 'cast'
  if cast.unicorn and not (cast.unicorn.o.horn or cast.unicorn.o.spike) then
    G.on('spawn',function(m) if herd and m.spawner==herd then m.look=G.look('alvey_unicorn') end end)
    for _,page in ipairs(X.book) do if page.id=='alvey' then for _,row in ipairs(page.rows) do if row.id=='stones' then row.look='alvey_unicorn' end end end end
  end
  -- The pack of the steeds gives the unicorn a rule: it kneels for an honest hero at The Antler Ring. The herd of the isle stays wild.
  local own=X.creatures.unicorn
  if own and own.update then
    local update=own.update
    function own.update(m,dt) if herd and m.spawner==herd then return false end return update(m,dt) end
  end
  local dawnT=0
  local function dawn(dt)
    dawnT=dawnT-dt
    if dawnT>0 or not herd or not X.creatures.unicorn then return end
    dawnT=.5
    local h=G.hero
    local open=G.gates.sunrise()
    if open and (herd.alive or 0)==0 and (herd.ready or 0)<=G.time and dist2(h.x,h.y,stones.x,stones.y)<256 then
      herd.alive=herd.n
      for i=1,herd.n do
        local side=i%2==0 and 1 or -1
        local a,b=G.place(stones.x+2.4*side,stones.y-1.6*side,.5)
        local x,y=edge(a,b,side>0 and -.7 or 2.3)
        local m=G.spawn('unicorn',x,y,{spawner=herd})
        m.hx,m.hy=a,b
        m.wx,m.wy,m.ai=m.hx,m.hy,9
        G.burst(x,y,m.z+12,12,226,234,255,1.6,{up=30})
      end
      G.sound('alvey_chime',stones,.8,1.2,24)
    elseif not open then
      for i=#G.mobs,1,-1 do
        local m=G.mobs[i]
        if m.spawner==herd and not m.dead and not m.pet and not m.target and not m.angry and not m.hold then
          if not m.homeward then m.homeward=G.time+9 m.hx,m.hy=edge(m.x,m.y,m.x>stones.x and -.7 or 2.3) end
          m.wx,m.wy,m.ai=m.hx,m.hy,2
          if G.time>m.homeward or dist2(m.x,m.y,m.hx,m.hy)<2 then
            G.burst(m.x,m.y,m.z+12,18,226,234,255,1.8,{up=50})
            G.drop(m) table.remove(G.mobs,i) herd.ready=G.time+herd.t
          end
        end
      end
    end
  end

  -- The clock of the pack --------------------------------------------------------------
  local lookT=0
  G.on('update',function(dt)
    local h=G.hero
    if Q.trip then voyage(dt) end
    haze(dt)
    call(dt)
    if h.y>=LAND or dist2(h.x,h.y,MX,MY)>8100 then return end
    lookT=lookT-dt
    if lookT<=0 then lookT=.5 if not h.shade and not h.wings then look() end end
    greet(dt) dawn(dt) evening(dt) lead(dt) sing(dt) hum(dt) toll(dt)
  end)
  local function clear() Q.trip,Q.opened=nil,nil if view() then view().trip=nil end end
  G.on('new',function() clear() end)
  -- In an older save the isle was open sea. A hero or a boat inside the mist moves out of it.
  G.on('load',function(h)
    clear()
    h.hull,h.under=nil,nil
    if A.unveil then A.unveil() end
    if Q.guest(h) then return end
    local function inside(e) return e.y<LAND and dist2(e.x,e.y,MX,MY)<IN*IN end
    -- A hero on a large ship leaves the mist with it in the first moment.
    if inside(h) and not h.ship then local p=place.north local x,y=G.place(p.x+.5,p.y+.5) row(h,x,y) h.boat=nil end
    for _,b in ipairs(G.boats) do if inside(b) then local x,y=rim(b.x,b.y,OUT) if x then b.x,b.y=x,y end end end
  end)
  function Q.trial(T) A.scenes(T,G,X) end
  return Q
end
