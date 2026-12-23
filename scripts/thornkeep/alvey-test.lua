-- The rules test of Alvey: the isle and its ways, the letter, the mist, the ferry, the arch, the Star Pool, the secrets and the evening.
-- limits adds the pictures of the town to the search for the densest view.
local A={}
local floor,abs,max,min,sqrt,cos,sin,pi=math.floor,math.abs,math.max,math.min,math.sqrt,math.cos,math.sin,math.pi

function A.test(kit)
  local G,M,X,D,P,World,check,run,clean=kit.G,kit.M,kit.X,kit.D,kit.P,kit.World,kit.check,kit.run,kit.clean
  local pack=require 'more.alvey'
  local Sky=require 'sky'
  local W,LAND=D.W,D.LAND
  local Q,words,place=pack.rules,pack.words,P.alvey
  local h
  local function start() kit.new() h=kit.hero() clean() return h end
  -- A window opens here only on paper. shown holds its name and its content, and answer presses the last button.
  local shown,open=nil,G.open
  G.open=function(name,a) shown={name=name,a=a} end
  local function answer() local s=shown shown=nil if s and s.a and (s.a.done or s.a.ask) then (s.a.done or s.a.ask)() end return s end
  local heard,sound={},G.sound
  local Specs=require 'synth'.specs
  G.sound=function(id) if not Specs[id] then error('no sound '..tostring(id)) end heard[id]=(heard[id] or 0)+1 end
  local function said(text) for _,q in ipairs(G.log) do if q[1]:find(text,1,true) then return true end end return false end
  local function person(role,x,y) for _,m in ipairs(G.mobs) do if m.npc and m.npc.role==role and (not x or (m.x-x)^2+(m.y-y)^2<900) then return m end end end
  local function talk(role) local m=person(role) check('a person with the role '..role,m) shown=nil M.do_.talk({mob=m,x=m.x,y=m.y}) return m end
  local function hour(n) G.clock=G.clock-G.clock%G.DAY+n*60 end
  -- The hour of the sun differs from the hour of the clock. Find the first minute of the day with this sun.
  local function solar(n) local day=G.clock-G.clock%G.DAY for k=0,G.DAY-1 do local s=Sky.solar(day+k) if s>=n and s<n+.1 then G.clock=day+k return end end error('no hour of the sun '..n) end
  local function region(x,y) return World.region[World.at(x,y)] end
  local function guest() h.flags.alvey_letter=true end

  -- The isle --------------------------------------------------------------------------
  -- The pack elves shuts the homes. The search for ways needs each door open, and that is the isle of a hero with a high favour.
  start() h.rep={elf=199} G.addRep('elf',1)
  check('the regions of the isle',P.regions[place.region].name=='Alvey' and P.regions[place.wood].name=='The West Wood')
  check('danger grows to the west',P.regions[place.region].danger==1 and P.regions[place.wood].danger==3)
  local water=D.t.water
  local cells,far={},0
  for y=3,LAND-4 do for x=3,512 do local r=World.region[y*W+x] if World.terrain[y*W+x]~=water and (r==place.region or r==place.wood or r==100+place.town) then cells[#cells+1]={x,y} far=max(far,sqrt((x-52)^2+(y-52)^2)) end end end
  check('the size of the isle',#cells>2800 and far<45,#cells..' '..far)
  -- The closest ground of the old land.
  local strait=1e9
  for y=3,130 do for x=3,130 do local r=World.region[y*W+x] if World.terrain[y*W+x]~=water and World.floor[y*W+x]==0 and r~=place.region and r~=place.wood and r~=100+place.town then
    for k=1,#cells,3 do local c=cells[k] local d=(x-c[1])^2+(y-c[2])^2 if d<strait then strait=d end end
  end end end
  check('a wide strait',sqrt(strait)>=14,sqrt(strait))
  -- The hero can walk from the pier to each door, each person and each place.
  local seen,list={},{}
  local function flood(x,y)
    seen,list={},{{floor(x),floor(y)}} seen[floor(y)*W+floor(x)]=true
    local k=1
    while list[k] do
      local q=list[k] k=k+1
      for _,s in ipairs{{1,0},{-1,0},{0,1},{0,-1}} do
        local u,v=q[1]+s[1],q[2]+s[2]
        if not seen[v*W+u] and World.clear(u+.5,v+.5,.26) then seen[v*W+u]=true list[#list+1]={u,v} end
      end
    end
  end
  local function near(x,y,r) for v=floor(y)-r,floor(y)+r do for u=floor(x)-r,floor(x)+r do if seen[v*W+u] then return true end end end return false end
  flood(place.pier.x+.5,place.pier.y+.5)
  check('the pier is on the isle',#list>1500,#list)
  local houses=0
  for b,r in ipairs(P.buildings) do if r.town==place.town then
    houses=houses+1
    check('the way to the door of house '..b,seen[r.oy*W+r.ox] and seen[r.dy*W+r.dx],r.skin)
    check('the way into house '..b,near(r.cx,r.cy,1),r.skin)
  end end
  check('14 houses of living wood',houses==14,houses)
  -- No tree hides a house from the front.
  for b,r in ipairs(P.buildings) do if r.town==place.town then
    for y=r.y0,r.y1+6 do for x=r.x0,r.x1+6 do local t=D.things[World.thing[y*W+x]] if t and t.use=='chop' and World.build[y*W+x]==0 then check('a free view of house '..b,abs(x-y-r.cx+r.cy)>=r.x1-r.x0+1 or x+y+1<=r.cx+r.cy or x+y+1-r.cx-r.cy>=r.x1-r.x0+7,x..','..y) end end end
  end end
  local roles={}
  for _,p in ipairs(P.people) do if p.town==place.town then
    roles[p.role]=(roles[p.role] or 0)+1
    check('the way to '..p.name,near(p.x,p.y,1))
    local i=World.at(p.x,p.y)
    check('dry feet for '..p.name,World.floor[i]>0 or World.terrain[i]~=water and World.terrain[i+1]~=water and World.terrain[i+W]~=water and World.terrain[i+W+1]~=water)
    check(p.name..' has a figure and talk',G.look(p.look) and X.talk[p.role] and #X.talk[p.role]>=3)
  end end
  for _,role in ipairs{'elf_elder','elf_smith','elf_bowyer','elf_weaver','elf_herbalist','elf_scholar','elf_innkeeper','elf_stable','elf_ferry','elf_guard','elf_child','elf_singer','elf_gardener','elf_hunter'} do check('the role '..role,roles[role]) end
  for _,name in ipairs{'stones','fox','cliff','horse','bell','root','ring','seat','wreck'} do local q=place[name] check('the way to the place '..name,near(q.x,q.y,name=='horse' and 6 or 3),q.x..','..q.y) end
  check('the way to the arch',near(place.arch.x,place.arch.y,2))
  check('the isle stands alone',not near(place.north.x,place.north.y,2))
  flood(place.north.x+.5,place.north.y+.5)
  local pike for _,t in ipairs(P.towns) do if t.name=='Whitepike' then pike=t end end
  check('the ferry of Frostmark has a way to Whitepike',near(pike.x,pike.y,3))
  -- Each use has a word for the button and code behind it.
  for _,name in ipairs{'starpool','drownedbell','fairyring','stoneseat','hollowdoor'} do local t=D.things[name] check('the use of '..name,t and t.use and M.kit.labels[t.use] and M.do_[t.use]) end
  check('the bank of the hall',(function() for y=28,42 do for x=48,60 do local t=D.things[World.thing[y*W+x]] if t and t.use=='bank' then return true end end end end)())
  -- The panes and the windows belong to the houses, and no lamp stands in the water.
  local lamps=0
  for y=20,90 do for x=20,90 do local i=y*W+x local t=D.things[World.thing[i]] if t and t.name=='bellflower' then lamps=lamps+1 check('a lamp on dry ground',not (World.terrain[i]==water and World.terrain[i+1]==water and World.terrain[i+W]==water and World.terrain[i+W+1]==water),x..','..y) end end end
  check('lamps in the town',lamps>=24,lamps)

  for _,s in ipairs(P.spawns) do check('no serpent behind the mist',s.k~='sea_serpent' or (s.x-52)^2+(s.y-52)^2>=49^2) end

  -- The petals and the rain fill the view at each place and at each time.
  for _,kind in ipairs{'petals','sunrain'} do for n=1,300 do
    local x,y,t,w,hh=math.random(-9000,9000),math.random(-9000,9000),math.random()*4000,n%2==0 and 320 or 360,n%2==0 and 240 or 360
    local all,across,down=0,{},{}
    Sky.falls[kind](function(u,v) local i,j=max(1,min(4,1+math.floor(u/w*4))),max(1,min(4,1+math.floor(v/hh*4))) all=all+1 across[i]=(across[i] or 0)+1 down[j]=(down[j] or 0)+1 end,w,hh,1,t,x,y,.5)
    for i=1,4 do check('no gap in the '..kind,all>40 and (across[i] or 0)>all*.08 and (down[i] or 0)>all*.08,x..' '..y..' '..t..' part '..i..': '..(across[i] or 0)..' and '..(down[i] or 0)..' of '..all) end
  end end

  -- The weather and the tunes -----------------------------------------------------------
  local kinds={} for k in pairs(Sky.kinds) do kinds[k]=true end
  check('petals and the shining rain',kinds.petals and kinds.sunrain and Sky.falls.petals and Sky.falls.sunrain)
  local drops=0
  for _,k in ipairs{'petals','sunrain'} do drops=0 Sky.falls[k](function(x,y,w,q,r,g,b,a) drops=drops+1 check('a sound number in '..k,x==x and y==y and w>=0 and a<=255) end,320,240,1,12.3,100,80,.5) check('quads of '..k,drops>20 and drops<160,drops) end
  local Synth=require 'synth'
  for part in pairs{verse=1,refrain=1,close=1} do check('the song '..part,Synth.families.elf_song[part]) end

  -- The letter ------------------------------------------------------------------------
  start()
  check('nobody has the letter at first',not h.flags.alvey_letter and G.count('alvey_letter')==0 and not Q.guest(h))
  G.travel(pike.x+4,pike.y+4,true)
  local veery=talk('elf_messenger')
  check('the messenger speaks',shown and shown.name=='say' and #shown.a.text==#words.messenger)
  answer()
  check('the hero has the letter',h.flags.alvey_letter and G.count('alvey_letter')==1 and shown and shown.a.who=='Leaf Letter')
  shown=nil talk('elf_messenger') check('one letter is enough',G.count('alvey_letter')==1 and not shown and veery.words)
  h.pack={} talk('elf_messenger') answer() check('a lost letter comes back',G.count('alvey_letter')==1)
  check('the letter opens',M.use(h.pack[1])~=false and shown and shown.a.text==words.letter)
  -- A full pack loses no gift.
  start() for i=1,G.SLOTS do h.pack[i]=G.item('sword') end
  Q.letter() check('a full pack drops the letter at the feet',#G.bodies==1 and G.bodies[1].items[1].id=='alvey_letter' and G.bodies[1].t>1000)

  -- The mist --------------------------------------------------------------------------
  for k=0,7 do
    start()
    local a=k*pi/4
    local x,y=52+cos(a)*62,52+sin(a)*62
    if World.clear(x,y,.28,true) then
      h.boat,h.x,h.y=true,x,y
      local least=1e9
      for _=1,900 do
        local dx,dy=52-h.x,52-h.y
        -- The input is a direction on the screen.
        h.x,h.y=h.x+dx/sqrt(dx*dx+dy*dy)*.12,h.y+dy/sqrt(dx*dx+dy*dy)*.12
        if not World.clear(h.x,h.y,.28,true) then break end
        G.update(1/30,0,0)
        least=min(least,sqrt((h.x-52)^2+(h.y-52)^2))
      end
      check('the mist turns a stranger back from the side '..k,least>45 and h.boat and not h.flags.alvey_found,least)
      if sqrt((h.x-52)^2+(h.y-52)^2)<61 then check('the mist is thick',(G.weather.dew or 0)>.05) end
    end
  end
  check('the mist tells the reason',said('Somebody must invite you'))
  start() guest() h.boat,h.x,h.y=true,96,96
  for _=1,2 do h.x,h.y=90,89 G.update(1/30,0,0) end
  check('the mist knows the leaf',h.boat and said('The mist knows the leaf') and (h.x-90)^2+(h.y-89)^2<1)
  run(3) h.x,h.y=52,97 run(.2) check('the boat of a guest passes',(h.x-52)^2+(h.y-97)^2<1)
  -- The banner and the name of the sea.
  G.visit() check('the sea of the isle has its name',G.where=='Alvey',G.where)
  -- A large ship meets the same mist. A stranger comes out of it at the pier of Frostmark, and his ship lies there too.
  if package.loaded.ship then
    local S=package.loaded.ship
    local function voyage(seconds)
      local s=S.new('own',58,114,{a=-pi/2,mine=true,reach=12}) S.aboard(s,h) S.helm(h)
      for _=1,seconds*30 do if h.ship then s.wx,s.wy=0,-1 end G.update(1/30,0,0) h.hp=h.max end
      return s
    end
    start() local s=voyage(24)
    check('the mist turns a ship back',not h.ship and not h.boat and said('The mist turns you around') and (h.x-place.north.x)^2+(h.y-place.north.y)^2<40,h.x..','..h.y)
    check('the ship comes out of the mist',s.mine and not s.sunk and (s.x-52)^2+(s.y-52)^2>59^2 and (s.x-h.x)^2+(s.y-h.y)^2<400,s.x..','..s.y)
    start() guest() s=voyage(24) check('the ship of a guest passes',h.ship==s and said('The mist knows the leaf') and (s.x-52)^2+(s.y-52)^2<48^2,s.x..','..s.y) S.clear()
  end
  -- The maps show the next step.
  do
    local fake,unveil={goals=function() return {} end},pack.unveil
    Q.ui(fake) pack.unveil=unveil
    start() check('no goal without the letter',#fake.goals()==0)
    guest() local l=fake.goals() check('the pier is the goal',#l==1 and l[1].x==place.north.x+.5)
    h.flags.alvey_found=true l=fake.goals() check('the elder is the goal',#l==1 and region(l[1].x,l[1].y)==100+place.town)
    h.flags.alvey_arch=true check('no goal after the talk',#fake.goals()==0)
  end

  -- The ferry -------------------------------------------------------------------------
  local north,pier=place.north,place.pier
  start() G.travel(north.x+.5,north.y+.5,true)
  talk('elf_ferry') check('no trip without a letter',shown and not shown.a.ask and not Q.trip)
  local function sail(from,to,name,each)
    G.travel(from.x+.5,from.y+.5,true) G.log={}
    local boats,hp=#G.boats,h.hp
    talk('elf_ferry') check(name..': the ferry asks',shown and shown.a.ask and shown.a.yes=='Sail') answer()
    check(name..': the trip starts',Q.trip and h.boat and h.hull and M.do_)
    local t,legs,wolf=0,{},{side='hunter'}
    while Q.trip and t<20 do
      G.update(1/30,0,0) M.update(1/30) t=t+1/30
      if Q.trip then
        legs[Q.trip.leg]=true
        check(name..': the boat stays on open water',World.clear(h.x,h.y,.2,true),h.x..','..h.y)
        check(name..': sleep is the word on the button',not G.focus or G.focus.kind=='elfnap' and M.do_.elfnap)
        check(name..': no creature aims at the hero',not G.hostile(wolf,h))
        if each then each(t) end
      end
    end
    check(name..': the trip ends in time',t>6 and t<11 and legs[1] and legs[2],t)
    check(name..': the hero stands on the other pier',(h.x-to.x-.5)^2+(h.y-to.y-.5)^2<9 and World.clear(h.x,h.y,.26) and not h.boat and not h.hull,h.x..','..h.y)
    check(name..': no boat stays behind',#G.boats==boats)
    check(name..': nothing hurts the hero',h.hp>=hp-.01)
    check(name..': the pier is as safe as before',G.hostile(wolf,h))
  end
  start() guest()
  sail(north,pier,'to the isle')
  check('the first step on the isle',h.flags.alvey_found and said('You found Alvey') and heard.triumph)
  run(1) check('the name of the pier',G.where=='Alvey' or G.where=='Lindenhall',G.where)
  sail(pier,north,'to Frostmark')
  -- A pet and a steed come with the hero.
  local dog={mob='wolf',name='Grey'} h.pets[#h.pets+1]=dog G.callPet(dog,h.x+1,h.y)
  local horse={mob='horse',name='Horse'} h.pets[#h.pets+1]=horse
  for k,way in ipairs{{north,pier},{pier,north}} do
    G.travel(way[1].x+.5,way[1].y+.5,true)
    if not h.mount then local m for _,q in ipairs(G.mobs) do if q.pet==horse then m=q end end m=m or G.callPet(horse,h.x+1,h.y) G.ride(m) end
    for _=1,120 do if not h.mount then run(1/30) end end
    check('the hero rides to the pier',h.mount and h.mountPet==horse)
    sail(way[1],way[2],'with two beasts '..k)
    -- A pack can keep the beasts while the hero sits in a boat. They come back in the next moment.
    run(.3)
    local wolves,horses=0,0
    for _,m in ipairs(G.mobs) do
      if m.pet==dog then wolves=wolves+1 check('the wolf stands beside the hero',(m.x-h.x)^2+(m.y-h.y)^2<60 and World.clear(m.x,m.y,.2),m.x..','..m.y) end
      if m.pet==horse then horses=horses+1 check('the horse stands beside the hero',(m.x-h.x)^2+(m.y-h.y)^2<60 and World.clear(m.x,m.y,.2),m.x..','..m.y) end
    end
    -- A steed of the pack steeds goes home from a boat, and it comes at the next call.
    local home=h.steeds and h.steeds.horse==horse
    check('each beast comes one time',wolves==1 and (horses==1 or h.mountPet==horse or home and horses==0),wolves..' '..horses)
    if home and not h.mount then G.ride() run(4) check('the steed comes to the pier',h.mountPet==horse) G.getOff('leave') run(.2) end
  end
  -- The button ends the trip early, on both parts of the way.
  for _,wait in ipairs{1,6} do
    start() guest() G.travel(north.x+.5,north.y+.5,true) Q.sail(north) run(wait)
    check('the trip goes on',Q.trip) M.act(true) check('a held button does nothing',Q.trip) M.act(false)
    check('sleep on the way',not Q.trip and not h.boat and (h.x-pier.x-.5)^2+(h.y-pier.y-.5)^2<9 and #G.boats==0)
  end
  -- A blow, a save, a jump and death on the way.
  start() guest() G.travel(north.x+.5,north.y+.5,true) Q.sail(north) run(1)
  local hp=h.hp G.hurt(h,30) check('nothing hurts the hero on the boat',h.hp==hp)
  local s=assert(M.parse(M.pack())) check('a save on the way lies on the pier',not s.hero.boat and (s.hero.x-north.x-.5)^2+(s.hero.y-north.y-.5)^2<1)
  G.travel(384,398) check('a jump ends the trip',not Q.trip and not h.boat and not h.hull and #G.boats==0)
  G.travel(north.x+.5,north.y+.5,true) Q.sail(north) run(1) h.shade=true run(.2) check('a shade leaves the boat',not Q.trip and not h.boat)

  -- The elder, the arch and the vial ---------------------------------------------------
  start() guest()
  local n=place.arch.n
  G.travel(place.arch.x+1,place.arch.y+3,true) run(1)
  check('the arch sleeps',P.arches[n].locked=='alvey_arch' and not h.arches[n])
  local arch={x=place.arch.x+.5,y=place.arch.y+.5}
  shown=nil M.do_.arch(arch) check('no travel through a closed arch',not shown and said('The arch of Alvey sleeps'))
  G.travel(54.5,36.5,true)
  -- The pack elves gives the story two parts: the vial for a stranger, and the arch for a guest.
  local tale=require 'more.elves'.words.elder
  talk('elf_elder') check('the elder tells her story',shown and shown.a.text==tale.first) local fame=h.fame answer()
  check('the arch waits for a guest',not h.arches[n] and not h.flags.alvey_arch and h.fame==fame+25)
  G.addRep('elf',10) talk('elf_elder') check('the elder speaks to a guest',shown and shown.a.text==tale.guest) fame=h.fame answer()
  check('the arch is open',h.arches[n] and h.flags.alvey_arch)
  check('the hero has a full vial',G.count('star_vial')==1 and h.pack[#h.pack].full)
  M.do_.arch(arch) check('the arch opens its window',shown and shown.name=='arches')
  shown=nil talk('elf_elder') check('the elder does not tell it again',not shown and h.fame==fame and G.count('star_vial')==1)
  local vial for _,it in ipairs(h.pack) do if it.id=='star_vial' then vial=it end end
  h.cool=0 check('no light is wasted',M.use(vial)==nil and vial.full or vial.full)
  h.hp,h.mana,h.poison,h.poisonT=5,1,3,20 M.use(vial)
  check('the vial heals',h.hp==h.max and h.mana==h.maxMana and not h.poison and not vial.full,h.hp)
  h.hp=5 M.use(vial) check('an empty vial does nothing',h.hp<20)
  -- The pool.
  local saves,save=0,pack.save
  pack.save=function() saves=saves+1 return save() end
  G.travel(place.pool.x+2,place.pool.y+2,true)
  h.hp,h.mana,h.stam,h.poison,h.poisonT,h.bleed=5,0,0,4,30,{n=2,t=9}
  M.do_.starpool()
  check('the pool heals and saves',h.hp==h.max and h.mana==h.maxMana and h.stam==h.maxStam and not h.poison and not h.bleed and saves==1)
  check('the pool fills the vial',vial.full and not vial.name)
  local ok=false
  for _,q in ipairs{{2.2,0},{0,2.2},{1.6,1.6}} do h.x,h.y=G.place(place.pool.x+q[1],place.pool.y+q[2]) G.face(h,place.pool.x,place.pool.y) G.findFocus() if G.focus and G.focus.kind=='starpool' then ok=true end end
  check('the hero can reach the pool',ok)
  h.hp,h.shade=0,true G.findFocus() check('a shade sees the pool',G.focus and G.focus.kind=='starpool') M.do_.starpool() check('a shade drinks and lives',not h.shade and h.hp>0)
  pack.save=save

  -- The places of the isle --------------------------------------------------------------
  start() guest() h.flags.alvey_arch=true
  for k,q in ipairs(words.places) do
    local p=place[q.at]
    local x,y=G.place(p.x,p.y) G.travel(x,y,true) G.log={} run(1.2)
    check('the hero finds '..q.name,h.flags['alvey_'..q.id] and said(q.say))
    check('the count of the places',Q.seen()==k,(Q.seen()))
  end
  check('the last place sends the hero to the elder',said('The elder wants to hear of it'))
  G.travel(54.5,36.5,true) h.pack={G.item('star_vial')} talk('elf_elder') check('the elder thanks the hero',shown and shown.a.text==words.all) answer()
  local charm for _,it in ipairs(h.pack) do if it.id=='charm' then charm=it end end
  check('the Linden Charm',charm and charm.name=='Linden Charm' and h.flags.alvey_charm) for k in pairs(charm.marks) do check('a known mark '..k,X.mark[k]) end
  shown=nil talk('elf_elder') check('one charm',not shown)
  -- The bell.
  start() guest() hour(13) G.travel(place.bell.x-2,place.bell.y+1,true) M.do_.drownedbell() check('the bell is silent by day',G.count('pearl')==0)
  hour(23) heard={} M.do_.drownedbell() check('the bell gives a pearl at night',G.count('pearl')==1 and heard.alvey_bell) M.do_.drownedbell() check('one pearl',G.count('pearl')==1)
  heard={} run(75) check('the bell rings at night on its own',heard.alvey_bell)
  -- The ring, the seat, the harp and the door.
  start() guest() hour(12) G.travel(place.ring.x+1,place.ring.y+1,true) M.do_.fairyring() check('light feet by day',h.swift and h.swift>=60)
  hour(23) M.do_.fairyring() check('the dance leads to the stones',(h.x-place.stones.x)^2+(h.y-place.stones.y)^2<20) local ring for _,it in ipairs(h.pack) do if it.id=='ring' then ring=it end end
  check('the ring of the dance',ring and ring.marks.grace==7) for k in pairs(ring.marks) do check('a known mark '..k,X.mark[k]) end
  M.do_.fairyring() local rings=0 for _,it in ipairs(h.pack) do if it.id=='ring' then rings=rings+1 end end check('one ring',rings==1)
  start() guest() G.quiet=60 G.travel(place.seat.x+1,place.seat.y+1,true) local wit,clock=h.base.wit,G.clock h.hp=10 M.do_.stoneseat() check('the seat gives wit one time',h.base.wit==wit+2 and G.clock==clock+60 and h.hp>10) M.do_.stoneseat() check('and not again',h.base.wit==wit+2)
  M.do_.hollowdoor() check('the door stays shut',said('door') or said('knock')) M.do_.elfharp() check('the harp plays',heard.alvey_harp)

  -- The unicorns ------------------------------------------------------------------------
  -- A unicorn at the ring walks a little on its own, so close means 6.5 tiles.
  local function herd() local n,close=0,0 for _,m in ipairs(G.mobs) do if m.mob=='unicorn' and not m.dead then n=n+1 if (m.x-place.stones.x)^2+(m.y-place.stones.y)^2<42 then close=close+1 end end end return n,close end
  start() guest() for _,s in ipairs(P.spawns) do s.alive,s.ready=nil,nil end
  solar(3) G.travel(place.stones.x,place.stones.y+2,true) G.spawnT=0 run(2) check('no unicorn at night',herd()==0)
  solar(5) run(1) check('the unicorns come to a hero who waits',herd()==2,(herd()))
  for _,m in ipairs(G.mobs) do if m.mob=='unicorn' then check('they come from the edge',(m.x-h.x)^2+(m.y-h.y)^2>49) end end
  do
    local cast=require 'cast'
    local function horned(look) local o=cast[look] and cast[look].o return o and (o.horn or o.spike) end
    for _,m in ipairs(G.mobs) do if m.mob=='unicorn' then local look=type(m.look)=='string' and m.look or m.look and m.look.name if look then check('a unicorn has a horn',horned(look),look) end end end
    for _,page in ipairs(X.book) do if page.id=='alvey' then for _,row in ipairs(page.rows) do if row.id=='stones' then check('the unicorn of the book has a horn',horned(row.look),row.look) end end end end
  end
  run(2) check('they are calm and wild',#h.pets==0 and not said('lifts its head'))
  run(7) check('they reach the ring',select(2,herd())==2,select(2,herd()))
  solar(9) run(14) check('they leave in the morning',herd()==0,(herd()))
  solar(5) run(1) check('they come only once in a day',herd()==0)

  -- The evening -------------------------------------------------------------------------
  local function seated() local n=0 for _,g in ipairs(Q.guests) do local m=G.live[g.p] if m and m.sat and (m.x-g.seat[1])^2+(m.y-g.seat[2])^2<2.5 then n=n+1 end end return n end
  check('eight guests for the evening',#Q.guests==8 and #place.dusk==8,#Q.guests)
  for _,q in ipairs(place.dusk) do check('a seat on dry ground',World.clear(q[1],q[2],.2) and World.build[World.at(q[1],q[2])]==0,q[1]..','..q[2]) end
  start() guest() solar(20) G.travel(56.5,60.5,true) run(3) -- One guest can be late, because the numbers of chance decide when he comes into the realm.
  check('the evening is alive when the hero arrives',seated()>=7,seated())
  heard={} run(30) check('the elves sing',heard.elf_song_verse and heard.elf_song_refrain and heard.elf_song_close)
  check('they stay',seated()>=7,seated())
  solar(23.7) run(3) check('the evening ends',seated()==0) run(50)
  local home=0 for _,g in ipairs(Q.guests) do local m=G.live[g.p] if m and (m.abed or (m.x-g.p.x)^2+(m.y-g.p.y)^2<100) then home=home+1 end end check('the people go home',home>=7,home)
  -- The people walk over the bridges while the hero looks.
  start() guest() solar(18.2) G.travel(56.5,60.5,true) run(4) check('nobody sits by day',seated()==0)
  solar(18.65) for _=1,75 do run(1) for _,g in ipairs(Q.guests) do local m=G.live[g.p] if m then local i=World.at(m.x,m.y) check('nobody walks through water or walls',World.clear(m.x,m.y,.15),m.name..' '..m.x..','..m.y) end end end
  check('the people reach the pool on foot',seated()>=7,seated())

  -- The work of the town ----------------------------------------------------------------
  -- A wolf of the evening can reach the innkeeper. Each person is back for this part.
  for _,p in ipairs(P.people) do p.back=nil end
  -- A new figure comes into the realm in a step of its own, so a full town needs a moment.
  start() guest() hour(10) G.travel(place.lake.x+10,place.lake.y+10,true) run(2)
  for role,shop in pairs{elf_smith='smith',elf_bowyer='bow',elf_herbalist='heal',elf_innkeeper='inn',elf_stable='stable',elf_weaver='elf_weaver'} do
    talk(role) check('the work of '..role,shown and shown.name=='elfshop' and shown.a.role==role,shown and shown.name)
    local ok,stock=pcall(M.stock,shop,person(role)) check('the goods of '..role,ok,stock)
  end
  shown=nil M.do_.bank() check('the bank opens',shown and shown.name=='bank')
  h.hp,h.shade=0,true talk('elf_herbalist') check('the healer wakes a shade',not h.shade)
  h.hp,G.quiet=5,60 M.sleep() check('the hero sleeps in the inn',h.hp==h.max,h.hp)
  -- The people greet and nobody of the night comes.
  start() guest() solar(12) G.travel(62.5,62.5,true) run(12) local words2=0 for _,m in ipairs(G.mobs) do if m.greeted and m.greeted>0 then words2=words2+1 end end check('the people greet a guest',words2>=1)
  check('no creature of the night on the isle',P.regions[place.region].calm)
  check('the guards of the town fight',person('elf_guard').fighter and person('elf_guard').def.reach==7)
  -- The town stays off the maps, the lists of jobs and the rumours until the hero knows it.
  check('the town and the arch are hidden',P.towns[place.town].hidden and P.arches[n].hidden)
  for _,t in ipairs(X.rumours) do check('no rumour names the isle',not t:find('Alvey') and not t:find('Lindenhall'),t) end

  -- Saves -----------------------------------------------------------------------------------
  start() guest() for _,f in ipairs{'found','arch','pool','stones','ring','seat','charm','pearl'} do h.flags['alvey_'..f]=true end h.arches[n]=true
  h.pack={G.item('star_vial',1,{full=true}),G.item('alvey_letter')} G.travel(60.5,60.5,true)
  local text=M.pack() M.unpack(assert(M.parse(text))) h=G.hero
  check('a save keeps the isle',h.flags.alvey_found and h.flags.alvey_charm and h.arches[n] and h.pack[1].full and region(h.x,h.y)==100+place.town)
  -- A save of an older version has no flags, and its hero or its boat can stand where the isle is now.
  local old=M.parse(text) old.version=1 old.hero.flags=nil old.hero.arches[n]=nil old.hero.x,old.hero.y,old.hero.boat=60.5,60.5,true old.hero.pack={} old.boats={{x=52.5,y=60.5},{x=420.5,y=300.5}}
  M.unpack(old) h=G.hero
  check('an old save starts outside the mist',(h.x-52)^2+(h.y-52)^2>48^2 and World.clear(h.x,h.y,.2,h.boat) and not h.flags.alvey_found,h.x..','..h.y)
  for _,b in ipairs(G.boats) do check('an old boat lies outside the mist',(b.x-52)^2+(b.y-52)^2>48^2 and World.clear(b.x,b.y,.2,true),b.x..','..b.y) end
  -- Two days on the isle with a hero who goes from place to place.
  start() guest() math.randomseed(3)
  for k=1,24 do
    local q=cells[math.random(#cells)] local x,y=G.place(q[1]+.5,q[2]+.5)
    if World.clear(x,y,.26) then G.travel(x,y,true) hour(k*2%24) h.hp=h.max for _=1,6*30 do G.update(1/30,math.random(-1,1),math.random(-1,1)) M.update(1/30) end check('the hero stays on free ground',h.shade or World.clear(h.x,h.y,.2,h.boat),h.x..','..h.y) h.shade=nil end
  end
  -- Each sound of the pack exists.
  local families={} pack.voices({},families)
  for id,f in pairs(families) do for part,q in pairs(f) do if type(q)=='table' then check('the sound '..id..'_'..part,#q>0 and q.len+(q.tail or 0)<=2.6) end end end
  G.open,G.sound=open,sound
end

-- The limits for the speed ------------------------------------------------------------------
function A.limits(kit)
  local G,P=kit.G,kit.P
  local pack=require 'more.alvey'
  local cast=require 'cast'
  -- The stand-ins wear robes, cloaks and gear like the other people of the towns, who have 110 to 180 shapes.
  for _,c in ipairs(cast) do if c.name:sub(1,4)=='elf_' then kit.limits[c.name]=150 end end
  -- The scene of the isle adds its pictures and its lights. The search for dense views calls this for each place. The hour changes
  -- with the place, so the test also runs the code of each hour.
  local view,base,R
  local list
  local scene2={glows={},time=3.3}
  -- On a ship, the scene has a stand-in with only the place of the hero.
  local proxy={}
  local alone
  local draw={lamp=function() end,push=function(e) list.count=list.count+1 list.list[list.count]=e e.depth=e.depth2 or e.x+e.y end}
  kit.dense[#kit.dense+1]=function(scene,x,y)
    base=base or scene.count
    for k=base+1,scene.count do scene.list[k]=nil end
    scene.count=base
    if y>140 or x>160 then return end
    if not view then
      R=require 'render'
      local old=package.loaded['more.alvey.view'] package.loaded['more.alvey.view']=nil
      view=require 'more.alvey.view'(pack,G,R) package.loaded['more.alvey.view']=old
      G.hero.flags.alvey_letter=true
    end
    G.hero.x,G.hero.y,G.hero.z=x,y,kit.World.z(x,y)
    local hour=(floor(x)*5+floor(y)*3)%24
    G.clock=G.clock-G.clock%1440+hour*60
    scene2.time,scene2.lampPower=scene2.time+.07,(hour<5 or hour>19) and .95 or 0
    list=scene
    scene2.camx,scene2.camy,scene2.x,scene2.y,scene2.hero,scene2.inside=scene.camx,scene.camy,x,y,floor(x)%2==0 and G.hero or proxy,scene.inside
    proxy.x,proxy.y,proxy.z=x,y,G.hero.z
    for k in pairs(scene2.glows) do scene2.glows[k]=nil end
    view.scene(scene2,draw)
    -- The lights have a buffer of their own with 600 quads.
    R.ox,R.oy=floor(R.w/2-scene.camx+.5),floor(R.h/2-scene.camy+.5) R.gx,R.gy=R.ox,R.oy
    if #scene2.glows>0 then R.stats.glows=0 R.glow(scene2) kit.check('lights of the isle',(R.stats.glows or 0)<=560,R.stats.glows)
      -- The title screen has no hero. The lights of the last frame must not need one.
      if not alone then alone=true local h=G.hero G.hero=nil R.glow(scene2) G.hero=h end
    end
  end
end
return A
