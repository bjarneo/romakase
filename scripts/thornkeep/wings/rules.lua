-- The rules of the flight: the way through the sky, the landings, the fights up there, the roost, the nests and the wild gryphons.
local floor,max,min,abs,sqrt,sin,cos,atan2,pi=math.floor,math.max,math.min,math.abs,math.sqrt,math.sin,math.cos,math.atan2,math.pi
return function(kit)
  local G,M,X,D,World,check=kit.G,kit.M,kit.X,kit.D,kit.World,kit.check
  local A=require('more.wings').air
  local words=require 'more.wings.words'
  local PL=World.places
  local W=PL.wings
  local C=X.creatures
  local STEP=1/30
  -- The long flights need more room for the compiler. Without it, the compiler starts again and again, and the test takes up to 2 minutes.
  jit.opt.start('maxtrace=8000','maxmcode=16384','sizemcode=256')
  local h
  -- The windows of the test: the last one that opened.
  local window,given
  G.open=function(name,a) window,given=name,a end
  local function closeSay() local a=given window,given=nil,nil if a and a.done then a.done() end end
  local function has(text) for i=#G.log,max(1,#G.log-12),-1 do if G.log[i][1]:find(text,1,true) then return true end end return false end
  -- A direction of the map, turned to the direction of the keys on the screen.
  local function step(x,y)
    local ix,iy=0,0
    if x and (x~=0 or y~=0) then
      ix,iy=x-y,(x+y)*.5
      local l,k=sqrt(ix*ix+iy*iy),min(1,sqrt(x*x+y*y))
      ix,iy=ix/l*k,iy/l*k
    end
    G.update(STEP,ix,iy) M.update(STEP)
  end
  local function wait(t,fn,ix,iy) for i=1,floor(t/STEP) do step(ix,iy) if fn and fn() then return i*STEP end end return not fn end
  local function clean() for _,m in ipairs(G.mobs) do if m.npc then G.live[m.npc]=nil end if m.spawner then m.spawner.alive=0 end end kit.clean() end
  local file=assert(io.open('games/thornkeep/world.bin','rb'))
  local land=file:read('*a') file:close()
  -- Each start has the same luck. With WINGS_SEED=7, the test plays with other luck.
  local seed,starts=tonumber(os.getenv 'WINGS_SEED' or nil),0
  -- A new hero with a gryphon. All skies are open, except when the test asks for the borders.
  local function start(x,y,o)
    o=o or {}
    World.load(land)
    kit.new(1) h=G.hero
    -- main.lua does this for a new realm.
    for _,s in ipairs(PL.spawns) do s.alive,s.ready=nil,nil end
    starts=starts+1
    if seed then math.randomseed(seed*1000+starts) end
    clean()
    A.free=not o.borders
    -- The mist around Alvey lets this hero pass.
    h.flags.alvey_found=not o.borders or nil
    A.quiet=nil
    h.max,h.hp=400,400
    h.x,h.y=x or 292.5,y or 236.5
    h.z=World.z(h.x,h.y)
    h.steeds.gryphon={mob='gryphon',name='Gryphon'} h.steed='gryphon'
    require('sky').load(G.weather,{kind=o.weather or 'clear',t=1e6,land=1}) G.weather.t=1e9
    G.clock=11*60
    return h
  end
  local function mount(id) id=id or 'gryphon' h.mount=C[id].ride h.mountPet=h.steeds[id] or {mob=id,name=id} h.steeds[id]=h.mountPet end
  -- Bring the hero into the air by the button, as a player does it.
  local function up(x,y,o) start(x,y,o) mount() G.ride() check('the take-off starts',h.wings and h.wings.s=='up') wait(3,function() return h.wings.s=='air' end) return h end
  -- Put the hero into the air at any place.
  local function aloft(x,y,a)
    h.x,h.y=x,y
    if not h.mount then mount() end
    local z=World.z(x,y)
    h.z=z
    h.wings={s='air',t=0,a=a or 0,v=12,om=0,vz=0,alt=z+A.HIGH,gz=z,burst=0,beat=0,look=0,peak=0,x=x,y=y}
    h.air=A.HIGH
  end
  local function toward(x,y) local dx,dy=x-h.x,y-h.y local l=max(.01,sqrt(dx*dx+dy*dy)) return dx/l,dy/l,l end
  -- Fly to a place with the direction keys. fn runs in each frame.
  local function flyTo(x,y,limit,fn)
    for i=1,limit/STEP do
      local dx,dy,l=toward(x,y)
      if l<1.6 then return i*STEP end
      step(dx,dy)
      if fn and fn(i) then return end
      if not h.wings then return end
    end
  end
  local function settle(limit) return wait(limit or 6,function() return not h.wings end) end

  -- The rows --------------------------------------------------------------------------------------------------
  do
    local n=C.gryphon.ride
    -- A later pack can add mounts behind them, but the numbers of these two stay.
    check('the gryphons stand behind the older mounts',n==C.gryphon_white.ride-1 and X.mounts[n-1].id=='unicorn',X.mounts[n-1].id)
    for _,id in ipairs{'gryphon','gryphon_white'} do local q=X.mounts[C[id].ride] check(id..' flies',q.fly and q.fly.speed==12 and q.air and #q.gift>4 and #q.from>8) end
    check('8 high nests',#W.nests==8 and #words.nests==8)
    for _,q in ipairs(words.nests) do check('a place for the nest '..q.id,A.nestAt[q.id] and X.icons==nil or A.nestAt[q.id]) check('texts of the nest '..q.id,#q.text>20 and #q.sees==2 and #q.gift>10) end
    check('2 wild nests',#W.wild>=2 and W.wild[1].id=='brown' and W.wild[2].id=='white')
    check('ballistas in the camps',#W.engines>=6)
    for _,e in ipairs(W.engines) do check('no ballista beside the roost',(e.x-W.roost.x)^2+(e.y-W.roost.y)^2>1200) end
    for _,id in ipairs{'gryphon_egg','hawk_egg','golden_acorn','squall_scale','north_eye','ring_wind','dye_moon_silver','sky_letter'} do check('the item '..id,X.items[id] and X.items[id].text and #X.items[id].text>10) end
  end

  -- The call, the take-off, the way and the landing ------------------------------------------------------------------
  do
    start()
    wait(1)
    G.ride()
    check('the gryphon comes through the air',wait(6,function() return h.mount end))
    wait(1)
    G.ride()
    check('it takes off',h.wings and h.wings.s=='up')
    local top,last,fast=0,World.z(h.x,h.y),0
    for i=1,90 do step(1,0) local alt=h.wings.alt fast=max(fast,abs(alt-last)/STEP) last=alt top=max(top,h.air or 0) end
    check('the height changes by at most 90 pixels in one second',fast<=90.5,fast)
    check('it flies 96 pixels above the ground',h.wings.s=='air' and h.air>86 and h.air<112,h.air)
    check('12 tiles in one second',abs(h.pace-12)<.3,h.pace)
    check('nothing on the ground is in reach',not G.focus)
    local x=h.x wait(1,nil,1,0) check('the way of one second',abs(h.x-x-12)<.6,h.x-x)
    -- A turn is a curve, and the body leans into it.
    local lean=0
    local a=h.wings.a
    for i=1,24 do step(0,1) lean=max(lean,abs(h.lean)) end
    check('a turn of a quarter takes less than .8 seconds',abs(h.wings.a-pi/2)<.25,h.wings.a)
    check('it leans',lean>.6,lean)
    h.stam=h.maxStam local s=h.stam
    G.dodge(1,0) wait(.4,nil,0,1) check('a burst is faster',h.pace>15,h.pace) check('a burst needs stamina',h.stam<s)
    h.flags.wings_quill=true h.stam=h.maxStam wait(1.5,nil,0,1) h.stam=h.maxStam A.burst(h) check('the long quill',abs(h.maxStam-h.stam-14*.67)<.01,h.maxStam-h.stam)
    wait(4) check('without a direction it glides on',h.pace>3 and h.pace<5,h.pace)
    check('the button for the ground needs a landing',G.footButton(h) and h.mount and h.wings)
    G.ride() check('it comes down',h.wings.s=='down')
    local t=settle(5) check('the landing takes less than 2 seconds',t and t<2,t)
    check('the hero is on free ground',World.clear(h.x,h.y,.26) and not h.air and h.mount)
    G.footButton(h) check('the hero gets off',not h.mount)
  end
  -- High ground: the body never comes close to a rock, and the height still changes slowly.
  do
    start()
    for _,q in ipairs{{660,250,712,268},{712,280,664,262},{230,90,250,120},{640,240,700,300},{318,214,318,234}} do
      aloft(q[1],q[2],atan2(q[4]-q[2],q[3]-q[1]))
      local least,fast,last=999,0,h.wings.alt
      flyTo(q[3],q[4],12,function() A.burst(h) h.stam=h.maxStam least=min(least,h.air) fast=max(fast,abs(h.wings.alt-last)/STEP) last=h.wings.alt end)
      check('room above the rocks of '..q[1]..','..q[2],least>24,least)
      check('the height changes slowly there',fast<=90.5,fast)
    end
  end

  -- The routes between all towns. No roof opens, nobody notes the hero, and nothing on the ground touches him ------------------------
  do
    start()
    -- No harpy meets this hero on his way.
    A.quiet=true
    local n,towns=0,#PL.towns
    for i=1,towns do for j=1,towns do if i~=j then
      local a,b=PL.towns[i],PL.towns[j]
      h.towns,h.arches,h.found={},{},{}
      aloft(a.x+.5,a.y+.5,atan2(b.y-a.y,b.x-a.x))
      h.stam=h.maxStam
      local d=sqrt((a.x-b.x)^2+(a.y-b.y)^2)
      local least,open=999,false
      local t=flyTo(b.x+.5,b.y+.5,d/12*1.15+4,function() least=min(least,h.air) if G.inside()~=0 then open=true end end)
      if not t or open or least<30 or h.hp<h.max or next(h.towns) or next(h.found) then check('the route from '..a.name..' to '..b.name,false,('%s %s %.0f %d %s %s'):format(tostring(t),tostring(open),least,h.hp,tostring(next(h.towns)),tostring(next(h.found)))) end
      n=n+1
    end end end
    check('all routes between '..towns..' towns',n==towns*(towns-1) and n>=56,n)
  end

  -- 500 flights of 60 seconds with landings at any moment ------------------------------------------------------------------------------
  do
    start()
    A.quiet=true
    local landed,refused,tries=0,0,0
    local rnd=math.random
    for n=1,500 do
      local x,y=rnd(12,D.W-12),rnd(12,D.LAND-12)
      aloft(x,y,rnd()*2*pi)
      A.free=true
      h.hp,h.stam=h.max,h.maxStam
      local ix,iy=1,0
      for i=1,60/STEP do
        if i%20==1 then local a=rnd()*2*pi if rnd()<.15 then ix,iy=0,0 else ix,iy=cos(a),sin(a) end end
        if h.wings then
          if rnd()<.01 then A.burst(h) elseif rnd()<.004 then G.attack() elseif rnd()<.008 then tries=tries+1 G.ride() if h.wings.s=='air' then refused=refused+1 end end
        elseif rnd()<.03 then G.ride() end
        -- No creature wakes up where he lands.
        if #G.mobs>0 then clean() end
        G.spawnT,h.hp=1e9,h.max
        step(ix,iy)
        if h.wings then
          if h.x<2 or h.y<2 or h.x>D.W-2 or h.y>D.LAND-2 or h.air and h.air<0 then check('a flight stays above the land',false,('%d %.1f %.1f %.1f'):format(n,h.x,h.y,h.air)) end
        elseif not World.clear(h.x,h.y,.24) then check('the hero stands on free ground',false,('%d %.1f %.1f'):format(n,h.x,h.y))
        end
      end
      h.stam=h.maxStam
      -- The end: he looks for free ground and lands there.
      if h.wings then
        if h.wings.s=='down' then settle() end
        for k=1,40 do
          if not h.wings then break end
          wait(.4)
          G.ride()
          if h.wings.s=='down' then settle() else local sx,sy=World.shore(h.x,h.y) if sx then flyTo(sx,sy,30) else flyTo(262,262,60) end end
        end
      end
      if h.wings or not World.clear(h.x,h.y,.24) then check('each flight ends on the ground',false,('%d %.1f %.1f %s %s %s'):format(n,h.x,h.y,h.wings and h.wings.s or 'down',tostring(World.shore(h.x,h.y)),G.log[#G.log][1])) end
      landed=landed+1
    end
    check('500 flights end on free ground',landed==500)
    check('most landings work at any place',tries>300 and refused<tries*.8,refused..' of '..tries)
  end

  -- The landing above bad ground --------------------------------------------------------------------------------------------------------------
  do
    local function over(name,x,y,text)
      start() aloft(x,y) h.wings.v=0
      for k in pairs(G.log) do G.log[k]=nil end
      G.ride() check('no landing above '..name,h.wings.s=='air' and has(text),G.log[#G.log] and G.log[#G.log][1])
    end
    over('a large roof',262.5,242.5,'A roof is in the way')
    over('the sea',430.5,470.5,'No steed lands on water')
    -- A ship below the hero has its own words.
    start() aloft(430.5,470.5)
    local S=require 'ship'
    local at=S.at S.at=function() return {} end
    for k in pairs(G.log) do G.log[k]=nil end
    G.ride() S.at=at check('no landing on a ship',h.wings.s=='air' and has('The masts leave no room'))
    -- Lava, and the thickest part of the forest.
    local fire,tree
    for y=20,D.LAND-20 do for x=20,D.W-20 do
      if not fire and A.blocked(x+.5,y+.5)=='fire' and not A.ground(x+.5,y+.5,3) then fire={x+.5,y+.5} end
      if not tree and A.blocked(x+.5,y+.5)=='tree' and not A.ground(x+.5,y+.5,3) then tree={x+.5,y+.5} end
    end end
    check('a place of lava',fire) over('lava',fire[1],fire[2],'The ground burns')
    if tree then over('trees',tree[1],tree[2],'The trees stand too close') end
    -- In a town the gryphon lands beside the fountain, and on the square of each other town.
    for _,t in ipairs(PL.towns) do
      start() aloft(t.x+.5,t.y+.5) h.wings.v=0
      local x,y=A.ground(h.x,h.y,8)
      check('free ground in '..t.name,x)
      h.x,h.y=x,y
      G.ride() check('a landing in '..t.name,settle() and World.clear(h.x,h.y,.26) and h.mount)
      wait(.5) G.ride() check('and a take-off there',h.wings)
    end
    -- The same button breaks a landing off.
    start() aloft(292.5,236.5) G.ride() check('down',h.wings.s=='down') G.ride() check('and up again',h.wings.s=='air')
  end

  -- The borders of the sky ----------------------------------------------------------------------------------------------------------------------
  do
    local frost,blight,vale
    for i,r in ipairs(PL.regions) do if r.name=='Frostmark' then frost=i elseif r.name=='The Blight' then blight=i elseif r.name=='Briar Vale' then vale=i end end
    local function cross(tx,ty,r,name,opened)
      local deep,turned=0,false
      flyTo(tx,ty,40,function() if h.wings.back then turned=true end if A.skyOf(h.x,h.y)==r then deep=deep+STEP end return turned and deep>4 end)
      return turned,deep
    end
    start(220,200,{borders=true}) h.arches={} aloft(230.5,205.5,-2.3)
    for k in pairs(G.log) do G.log[k]=nil end
    local turned,deep=cross(150.5,120.5,frost)
    check('the closed sky of Frostmark turns the gryphon',turned and deep<.6,deep) check('with a message',has('The sky of ') and has('turns back'))
    start(220,200,{borders=true}) for i in ipairs(PL.arches) do h.arches[i]=true end aloft(230.5,205.5,-2.3)
    turned,deep=cross(150.5,120.5,frost) check('an arch opens it',not turned and deep>1,deep)
    -- The Blight stays closed until the end of the Hollow King, also with its arch.
    local east=80 while A.skyOf(east,214)==blight do east=east+8 end east=east+24.5
    aloft(east,214.5,pi) turned,deep=cross(80.5,214.5,blight) check('no flight into The Blight',turned and deep<.6 and has('Hollow King'),deep)
    aloft(east,214.5,pi) h.won=true turned,deep=cross(80.5,214.5,blight) check('the sky of The Blight opens at the end',not turned and deep>1,deep)
    -- The mist around Alvey.
    start(150,40,{borders=true}) for i in ipairs(PL.arches) do h.arches[i]=true end
    aloft(150.5,60.5,pi) local far=999
    flyTo(52.5,52.5,25,function() far=min(far,sqrt((h.x-52)^2+(h.y-52)^2)) end)
    check('the mist of Alvey turns the gryphon',h.wings and far>50 and has('The mist has no end'),far)
    h.flags.alvey_found=true aloft(150.5,60.5,pi) check('and a guest passes',flyTo(60.5,60.5,20) and h.wings)
    -- The end of the map.
    start(300,20,{borders=true}) for i in ipairs(PL.arches) do h.arches[i]=true end h.won=true
    aloft(300.5,30.5,-pi/2)
    local least=99 wait(12,function() least=min(least,h.y) end,0,-1) check('the end of the map',least>4 and has('behind this sea'),least)
    -- Nobody takes off in a land with a closed sky, or with somebody who walks behind him.
    start(150,150,{borders=true}) h.arches={} mount() local x,y=G.place(150.5,150.5) h.x,h.y=x,y G.ride() check('no take-off below a closed sky',not h.wings)
    start() mount() G.mobs[1]=G.spawn('wolf',h.x+2,h.y,{}) G.mobs[1].escort=true G.ride() check('no take-off with a companion on foot',not h.wings and has('walks with you'))
    start() mount() h.hp=h.max*.2 G.ride() check('no take-off for a weak hero',not h.wings and has('too weak'))
    start() mount() h.root=2 G.ride() check('no take-off with bound feet',not h.wings)
  end

  -- Nothing on the ground notes a flyer: no secret place opens, no raid starts, and nothing pushes him ------------------------------------------------
  do
    local function over(x,y) start() h.flags.alvey_found=true aloft(x,y) h.wings.pilot=function() return 0,0 end wait(2.5) end
    local n=0
    for _,q in ipairs(PL.southland or {}) do over(q.x,q.y) if h.flags[q.flag] then n=n+1 end end check('no place of the Long Land from the air',n==0,n)
    over(54,56) check('no vista of the great linden from the air',not h.flags.alvey_vista)
    G.shove(h,1,0,3) check('no push in the air',not h.shove)
  end

  -- What the ground can do to a flyer ----------------------------------------------------------------------------------------------------------------
  do
    start() aloft(292.5,236.5) h.wings.pilot=function() return 0,0 end
    local wolf=G.spawn('wolf',h.x+2,h.y,{target=h,alert=9}) wolf.hp,wolf.max=1e5,1e5
    wait(8) check('a wolf does not reach a flyer',h.hp==h.max and wolf.target~=h)
    G.mark('circle',h.x,h.y,{r=4,time=.2,dmg=50,source=wolf}) wait(2) check('a mark on the ground does not either',h.hp==h.max)
    G.mark('circle',h.x,h.y,{r=12,time=.2,dmg=50,source=wolf,sky=true}) wait(3) check('a mark in the sky does',h.hp<h.max)
    -- An archer shoots up, also over trees and walls.
    start() aloft(292.5,236.5)
    local a=G.spawn('orc_archer',h.x+5,h.y+2,{target=h,alert=60}) a.hp,a.max=1e5,1e5
    h.wings.pilot=function() local dx,dy,l=toward(a.x,a.y) return l>5 and dx*.5 or 0,l>5 and dy*.5 or 0 end
    check('an archer reaches a flyer',wait(25,function() a.target=h a.alert=60 return h.hp<h.max end))
    -- A golem that sleeps does not wake up below the wings.
    start() aloft(292.5,236.5) h.wings.pilot=function() return 0,0 end
    local g=G.spawn('golem',h.x+1,h.y+1,{}) g.asleep,g.side,g.hold=true,'still','kneel'
    if g.def.update then wait(3) check('a golem sleeps on below a flyer',g.asleep) end
  end

  -- Shots and the claws ----------------------------------------------------------------------------------------------------------------------------------
  do
    -- Above the Elder Weald nobody sees a foe between the trees, and the sight in the sky is free.
    start() h.skills.archery=100
    h.gear.weapon=G.item('longbow') G.give('arrow',200)
    aloft(154.5,358.5)
    local m=G.spawn('harpy',h.x+5,h.y+1,{target=h,alert=60}) m.hp,m.max=1e5,1e5 A.lift(m) m.sky.alt=h.wings.alt
    local shots=0
    check('a bow hits a harpy above the forest',wait(20,function() if h.cool<=0 and not h.swingT then G.attack() shots=shots+1 end return m.hp<m.max and not (h.wings.s=='dive') end),shots)
    check('no dive with a bow in the hand',h.wings.s=='air')
    -- Each spell from the saddle, with a harpy in the air and a wolf on the ground.
    for _,q in ipairs(X.spells) do
      start() h.skills.sorcery=100 aloft(292.5,236.5) h.wings.pilot=function() return 0,0 end
      h.mana,h.maxMana=500,500 h.spells[q.id]=true
      for _,part in ipairs(q.parts) do G.give(part[1],60) end
      local sky=G.spawn('harpy',h.x+2,h.y,{target=h}) sky.hp,sky.max=1e4,1e4 A.lift(sky)
      local low=G.spawn('wolf',h.x-2,h.y,{}) low.hp,low.max=1e4,1e4
      for k in pairs(G.log) do G.log[k]=nil end
      -- The creatures stay below the hero and beside him.
      local function near() low.x,low.y,sky.x,sky.y=h.x-2,h.y,h.x+2,h.y end
      for _=1,8 do h.cool=0 near() G.cast(q.id) if not h.casting then break end wait(q.circle*.14+.6,function() if h.wings and h.casting then near() end end) h.mana=500 if window then closeSay() break end if not h.wings then break end end
      local name=q.name..' in the air'
      if q.id=='wisp' or q.id=='thorns' or q.id=='bind' then check(name..' tells why it does not work',has(q.id=='bind' and 'waystone' or 'Land first') and h.wings and h.mana==500)
      elseif q.id=='homeward' then check(name..' ends on the ground',not h.wings and World.clear(h.x,h.y,.26))
      elseif q.id=='storm' then check(name..' strikes both',sky.hp<1e4 and low.hp<1e4)
      elseif q.id=='rime' then check(name..' strikes the harpy only',sky.hp<1e4 and low.hp==1e4)
      elseif q.aim=='foe' then check(name..' hits',sky.hp<1e4 or low.hp<1e4)
      else check(name..' keeps the flight',h.wings or q.id=='archway',h.wings) end
    end
    local hidden
    for r=3,6 do for k=0,31 do local x,y=154.5+cos(k*pi/16)*r,358.5+sin(k*pi/16)*r if not hidden and World.clear(x,y,.3) and not World.sight(154.5,358.5,x,y) then hidden={x,y} end end end
    check('a place behind the trees',hidden)
    start() h.skills.archery=100 h.gear.weapon=G.item('longbow') G.give('arrow',200) aloft(154.5,358.5) h.wings.pilot=function() return 0,0 end
    local o=G.spawn('orc',hidden[1],hidden[2],{target=h,alert=60}) o.hp,o.max=1e5,1e5
    check('and a foe between the trees',wait(20,function() h.x,h.y=154.5,358.5 if h.cool<=0 and not h.swingT then G.attack() end return o.hp<o.max end))
    -- The claws.
    start() aloft(286.5,236.5,0)
    o=G.spawn('orc',h.x+5,h.y,{}) o.hp,o.max=5000,5000
    local alt=h.wings.alt
    G.attack() check('the dive starts',h.wings.s=='dive')
    local low=999
    wait(3,function() low=min(low,h.air) return h.wings.s=='air' end)
    check('the claws strike the foe',o.hp<5000-20,5000-o.hp) check('close to the ground',low<30,low)
    wait(2,nil,1,0) check('and the gryphon climbs again',h.air>84,h.air)
    -- A dive between houses stays above the roofs.
    start() aloft(262.5,242.5,0) low=999 G.attack() wait(2,function() if World.build[World.at(h.x,h.y)]>0 then low=min(low,h.air) end return h.wings.s=='air' end) check('a dive stays above a roof',low>14,low)
  end

  -- Foes in the air ------------------------------------------------------------------------------------------------------------------------------------------
  do
    -- A flyer goes straight on, or he turns as soon as the foe screams. Return the hits and the blows.
    local function duel(id,turns)
      local hits,blows=0,0
      for n=1,10 do
        start() A.quiet=nil aloft(60.5,300.5,0) h.max,h.hp=1e6,1e6
        local m=G.spawn(id,h.x+4*cos(n),h.y+4*sin(n),{target=h,alert=60}) m.hp,m.max=1e6,1e6
        local s=A.lift(m) s.alt,s.s=h.wings.alt,'chase'
        local a,way,seen=0,0,nil
        for i=1,40/STEP do
          local state=m.sky and m.sky.s
          if not state then break end
          if state=='warn' or state=='dash' then
            -- He sees the line and turns away from the foe by a third of a circle.
            if turns and m.sky.t>.35 and not seen then seen=true a=h.wings.a+(h.fx*(m.y-h.y)-h.fy*(m.x-h.x)>0 and -2 or 2) end
          else
            seen=nil
            if h.x>600 then way=pi elseif h.x<60 then way=0 end
            a=way+max(-1,min(1,(300-h.y)*.05))*(way==0 and 1 or -1)
          end
          local before=h.hp
          step(cos(a),sin(a))
          if h.hp<before then hits=hits+1 end
          if m.sky and m.sky.s=='dash' and state~='dash' then blows=blows+1 end
          if blows>=n*6 and state=='rest' then break end
        end
      end
      return hits,blows
    end
    local function show(id)
      local a,b=duel(id) local c,d=duel(id,true)
      if os.getenv 'WINGS_SHOW' then print(id,'straight',a..' of '..b,'with a turn',c..' of '..d) end
      check('blows of the '..id,b>=8 and d>=12,b..' '..d)
      check('the '..id..' strikes a flyer who goes straight on',a>=b*.6,a..' of '..b)
      check('a turn saves him from the '..id,c<=d*.3,c..' of '..d)
    end
    show 'harpy' show 'gargoyle'
    -- After a miss it hangs in the air, and a blow hurts it more.
    start() aloft(150.5,330.5)
    local m=G.spawn('harpy',h.x+3,h.y,{}) m.hp,m.max=1e5,1e5 A.lift(m) m.sky.s='rest'
    local a=C.harpy.harm(m,100,h,{}) m.sky.s='chase' local b=C.harpy.harm(m,100,h,{}) check('a foe that hangs in the air is open',abs(a/b-1.5)<.01,a/b)
    -- It lands when the hero lands.
    h.x,h.y=292.5,236.5 m.x,m.y=295.5,236.5 G.ride() check('the hero lands',settle()) check('and the harpy comes down',wait(12,function() return not m.sky end) and World.clear(m.x,m.y,.2))
  end

  -- Ballistas -----------------------------------------------------------------------------------------------------------------------------------------------------------
  do
    local function salvo(turns,crew,ground)
      start() h.max,h.hp=1e6,1e6
      local ex,ey=292.5,236.5
      local e=G.spawn('ballista',ex,ey,{}) e.hp,e.max=1e6,1e6
      if crew then local o=G.spawn('orc',ex+1.4,ey,{}) o.hp,o.max=1e6,1e6 o.root=1e9 end
      if not ground then aloft(ex-8,ey,0) else h.x,h.y=ex-8,ey end
      local marks,hits=0,0
      local ix,iy=1,0
      for i=1,40/STEP do
        local aim
        for _,q in ipairs(G.zones) do if q.sky then aim=q end end
        if turns and aim then ix,iy=-h.fy,h.fx elseif not ground then local dx,dy,l=toward(ex,ey) if l>9 then ix,iy=dx,dy end end
        if ground then ix,iy=0,0 end
        local before,n=h.hp,#G.zones
        step(ix,iy)
        for _,q in ipairs(G.zones) do if q.sky and not q.seen then q.seen=true marks=marks+1 end end
        if h.hp<before then hits=hits+1 end
      end
      return hits,marks
    end
    local hits,marks=salvo(false,true)
    check('a ballista shoots at a flyer',marks>=5,marks) 
    -- A hero who flies straight over the camp, 16 times.
    hits,marks=0,0
    for n=1,16 do
      start() h.max,h.hp=1e6,1e6
      local e=G.spawn('ballista',292.5,236.5,{}) e.hp,e.max=1e6,1e6
      local o=G.spawn('orc',293.9,236.5,{}) o.hp,o.max,o.root=1e6,1e6,1e9
      local a=n*pi/8
      aloft(292.5-cos(a)*13,236.5-sin(a)*13,a)
      for _=1,3/STEP do
        local before=h.hp
        step(cos(a),sin(a))
        for _,q in ipairs(G.zones) do if q.sky and not q.seen then q.seen=true marks=marks+1 end end
        if h.hp<before then hits=hits+1 end
      end
    end
    if os.getenv 'WINGS_SHOW' then print('ballista','straight',hits..' of '..marks) end
    check('it hits the one who flies on',marks>=12 and hits>=marks*.5,hits..' of '..marks)
    local h2,m2=salvo(true,true) check('a turn saves him',m2>=5 and h2<=m2*.2,h2..' of '..m2)
    local _,m3=salvo(false,false) check('no shot without a crew',m3==0,m3)
    local _,m4=salvo(false,true,true) check('no shot at a walker',m4==0,m4)
  end

  -- The storm --------------------------------------------------------------------------------------------------------------------------------------------------------------------
  do
    start(nil,nil,{weather='storm'}) wait(2) aloft(292.5,236.5) h.max,h.hp=1e6,1e6
    check('a storm shakes a flyer',A.gale()>.5,A.gale())
    local bolts=0
    for i=1,60/STEP do local a=i/30 step(cos(a),sin(a)) for _,q in ipairs(G.zones) do if q.lightning and not q.seen then q.seen=true bolts=bolts+1 end end end
    check('lightning looks for a flyer',bolts>=3 and bolts<=9,bolts)
    start(nil,nil,{weather='rain'}) aloft(292.5,236.5) wait(30,function() for _,q in ipairs(G.zones) do if q.lightning then bolts=-1 end end end) check('rain has no lightning',bolts>=0)
  end

  -- A hero who knows all arches. The rules of the borders and of the strength count for him.
  local function open(...) start(...) A.free=nil h.won=true for i in ipairs(PL.arches) do h.arches[i]=true end end
  -- The soft fall ------------------------------------------------------------------------------------------------------------------------------------------------------------------------
  do
    for _,q in ipairs{{430.5,470.5},{30.5,250.5},{470.5,300.5},{200.5,16.5},{560.5,420.5}} do
      open() aloft(q[1],q[2]) h.hp=h.max*.15
      step() check('a hero without strength sinks',h.wings.s=='fall')
      local hp=h.hp
      local t=settle(40)
      check('the fall above '..q[1]..','..q[2]..' ends on a shore',t and World.clear(h.x,h.y,.26),t)
      check('and it does not hurt',h.hp>=hp-1 and h.mount)
      local x,y=World.shore(h.x,h.y) check('with ways to other places',x and (x-h.x)^2+(y-h.y)^2<4)
    end
    -- The gryphon falls.
    start() aloft(292.5,236.5) local p=h.mountPet
    G.sink(h,'steed') check('the gryphon falls',h.wings.s=='fall') check('both reach the ground',settle(20)) check('it rests for one day',not h.mount and p.rest and p.rest>G.clock+1000)
    -- A blow in the air that would kill the hero.
    open() aloft(292.5,236.5) h.hp=h.max*.21 local m=G.spawn('harpy',h.x+3,h.y,{}) for _=1,20 do if h.hp>h.max*.17 then G.hurt(h,h.max*.05,m,{sky=true,pure=true}) end end step() check('a wound can end a flight',h.wings.s=='fall',('%s %.0f of %.0f'):format(h.wings.s,h.hp,h.max))
  end

  -- A save in the air -----------------------------------------------------------------------------------------------------------------------------------------------------------------------------
  do
    for _,q in ipairs{{292.5,236.5},{262.5,242.5},{430.5,470.5},{154.5,358.5}} do
      start() aloft(q[1],q[2])
      local s=assert(M.parse(M.pack()))
      World.load(land) M.unpack(s) h=G.hero
      check('a save above '..q[1]..','..q[2]..' loads on the ground',not h.wings and not h.air and World.clear(h.x,h.y,.26),h.x..' '..h.y)
    end
  end

  -- The roost ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
  local R=W.roost
  -- Walk up to the roost, so that its gryphons are there.
  local function roost(gold)
    start(R.x+24,R.y) A.free=nil h.steeds.gryphon,h.steed=nil,nil h.gold=gold or 0
    G.spawnT=0 wait(.3) h.x,h.y=R.x-1,R.y+1 wait(.5) G.spawnT=1e9
    local n=0
    for _,m in ipairs(G.mobs) do if m.kept then n=n+1 elseif not m.npc then m.dead=true end end
    return n
  end
  -- Fly through the rings. burst uses each bit of stamina. Return the time.
  local function lap(burst)
    check('the trial starts',A.startTrial())
    check('the clock waits for the first ring',wait(8,function() return h.wings and h.wings.s=='air' end) and A.trial.t==0)
    local T=A.trial
    for i=1,90/STEP do
      local q=A.rings[min(T.n,#A.rings)]
      if T.over then break end
      local dx,dy,l=toward(q.x,q.y)
      if burst and l>7 and h.stam>30 and h.wings.burst<=0 then A.burst(h) end
      step(dx,dy)
    end
    return T
  end
  do
    check('12 rings',#A.rings==12)
    for i,q in ipairs(A.rings) do local z=World.z(q.x,q.y) check('the ring '..i..' hangs above the land',q.x>8 and q.y>8 and z<60,z) end
    check('2 gryphons live in the roost',roost()==2)
    local keep for _,m in ipairs(G.mobs) do if m.kept then keep=m end end
    G.hurt(keep,100,h) check('nobody hurts them',keep.hp==keep.max)
    local person for _,m in ipairs(G.mobs) do if m.npc and m.npc.role=='roost' then person=m end end
    check('Hild Skarrow stands there',person and person.name=='Hild Skarrow')
    M.roles.roost(person) check('she opens her list',window=='wings_roost')
    h.gold=9000 check('no gryphon before the trial',not A.buy() and not h.steeds.gryphon and h.gold==9000)
    -- A slow hero. The gryphon goes home on her own.
    check('the trial',A.startTrial()) wait(4) A.trial.n=2 A.trial.t=A.LIMIT-.5
    check('the time ends',wait(3,function() return A.trial.over=='late' end)) window=nil
    check('the gryphon goes home',wait(40,function() return window=='wings_result' end)) check('he stands on his feet',not h.mount and not h.wings and not A.loan and not h.flags.wings_trial)
    -- A hero with a steady hand and no burst.
    roost(3000) window=nil
    local T=lap() check('12 rings without a burst',T.over=='won' and T.time<A.LIMIT*.75 and T.time>A.OWN,T.time)
    check('she lands beside the keeper',wait(30,function() return window=='wings_result' end) and (h.x-R.x)^2+(h.y-R.y)^2<36) check('the best time stands in the save',h.flags.wings_trial and h.flags.wings_best==T.time)
    check('no ring for this time',not given.ring)
    check('now she sells a gryphon',A.buy() and h.steeds.gryphon and h.gold==500) check('only one',not A.buy() and h.gold==500)
    h.gold=100 check('the hero cannot pay twice',not A.buy())
    -- A fast hero, on his own gryphon.
    window=nil roost() mount() T=lap(true)
    if os.getenv 'WINGS_SHOW' then print('with bursts',T.time) end
    check('a fast hero',T.over=='won' and T.time<=A.OWN,T.time)
    check('the end',wait(30,function() return window=='wings_result' end)) check('wins the ring',given.ring) check('and keeps his own steed',h.mount and h.mountPet==h.steeds.gryphon and not A.loan)
    -- A landing in the middle of the trial ends it.
    roost() A.startTrial() wait(6,function() return h.wings and h.wings.s=='air' end) A.free=true h.wings.pilot=nil A.lower(h,h.wings,A.ground(R.x,R.y,5)) settle() wait(2)
    check('a landing ends the trial',not A.trial and not A.loan and not h.mount)
    -- A save during the trial.
    roost() A.startTrial() wait(5) local s=assert(M.parse(M.pack())) World.load(land) M.unpack(s) h=G.hero check('a save of the trial loads beside the keeper',not h.mount and not h.wings and not A.loan and not A.trial and (h.x-R.x)^2+(h.y-R.y)^2<40)
  end
  -- The flights to caves.
  do
    roost(1000) h.found={} check('no flight without a cave',#A.caves()==0)
    for i in ipairs(PL.dungeons) do h.found[i]=true end for i in ipairs(PL.arches) do h.arches[i]=true end
    local l=A.caves() check('a flight to each cave',#l>=11,#l)
    local far for i,q in ipairs(l) do check('the price of '..q.name,q.cost>=20 and q.cost<=300,q.cost) check('free ground beside '..q.name,q.why or A.ground(q.x,q.y,7)) if not q.why and (q.x-h.x)^2+(q.y-h.y)^2>80^2 then far=far or q end end
    h.arches={} local shut=0 for _,q in ipairs(A.caves()) do if q.why then shut=shut+1 end end check('a closed sky closes its caves',shut>3,shut) for i in ipairs(PL.arches) do h.arches[i]=true end
    for _,q in ipairs{l[1],far} do
      roost(1000) for i in ipairs(PL.arches) do h.arches[i]=true end
      check('the flight to '..q.name,A.carry(q) and h.gold==1000 and wait(3,function() return h.gold==1000-q.cost end))
      check('it ends there',wait(60,function() return h.mount==nil and not A.loan and not h.wings end) and (h.x-q.x)^2+(h.y-q.y)^2<100,('%.1f %.1f'):format(h.x-q.x,h.y-q.y)) check('the hero can walk',World.clear(h.x,h.y,.26) and not A.quiet)
      wait(8) for _,m in ipairs(G.mobs) do check('the gryphon went home',not m.away) end
    end
    roost(5) check('no flight without gold',not A.carry(l[1]) and h.gold==5)
    -- A flight that ends at another place: a spell, a wound, or a hero who gets off before the take-off. Nobody keeps the gryphon.
    local function free(name) wait(4) check(name..': the gryphon goes home',not h.mount and not A.loan and not A.trial and not A.quiet and not A.fare) end
    local function all() roost(1000) for i in ipairs(PL.arches) do h.arches[i]=true end end
    all() A.startTrial() wait(4) check('a trial',A.trial and h.wings) G.travel(262,262) free('a journey by magic in the trial')
    all() A.carry(far) wait(1.6) check('a flight for gold',A.fare and h.wings) G.travel(262,262) free('a journey by magic on the way')
    all() A.carry(far) wait(1.6) h.hp=h.max*.15 check('a wound on the way',settle(20)) free('a wound on the way')
    all() A.carry(far) G.footButton(h) free('no flight') check('and no price',h.gold==1000,h.gold)
    all() h.steeds.gryphon={mob='gryphon',name='Gryphon'} mount() A.startTrial() wait(4) G.travel(262,262) wait(2) check('the own steed stays',h.mount and not A.trial and not A.quiet)
    -- A save on the way loads at the cave, because the hero has paid.
    all() A.carry(far) wait(1.6) local s=assert(M.parse(M.pack())) World.load(land) M.unpack(s) h=G.hero check('a save on the way loads at the cave',not h.mount and (h.x-far.x)^2+(h.y-far.y)^2<100 and h.gold==1000-far.cost,h.x..' '..h.y)
  end

  -- The high nests ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
  do
    start()
    local page for _,q in ipairs(X.book) do if q.id=='sky' then page=q end end
    check('a page in the Book of Deeds',page and #page.rows==9)
    for i,q in ipairs(words.nests) do
      local at=A.nestAt[q.id]
      clean() A.quiet=true
      if h.mount then G.getOff('leave') end
      aloft(at.x-12,at.y+3,0) mount() flyTo(at.x-1,at.y+1.5,6) wait(1.2)
      -- He looks for the place above the nest and lands there.
      for k=1,14 do if h.wings and h.wings.s=='air' then local x,y=A.ground(h.x,h.y) if x and (x-at.x)^2+(y-at.y)^2<12 then G.ride() settle() end end if not h.wings then break end flyTo(at.x-.5,at.y+1,3) wait(.3) end
      check('a landing beside '..q.name,not h.wings and (h.x-at.x)^2+(h.y-at.y)^2<12,('%.1f %.1f'):format(h.x-at.x,h.y-at.y))
      -- No walker comes here or leaves.
      local sx,sy=World.shore(h.x,h.y) check(q.name..' has no way for a walker',(sx-h.x)^2+(sy-h.y)^2>1 and (sx-at.x)^2+(sy-at.y)^2>7,('%.1f %.1f'):format(sx-at.x,sy-at.y))
      check('the page is open',not page.rows[i].have(h))
      local n,fame=#h.pack,h.fame
      G.spawnT=1e9 h.x,h.y=at.x-1,at.y+1 wait(.3)
      check('an offer at '..q.name,G.focus and G.focus.kind=='wings_nest',G.focus and G.focus.kind)
      M.act() check('a window',window=='say' and given.who==q.name and #given.text>=2) closeSay()
      check('a gift',#h.pack>n or q.id=='quill',#h.pack-n) check('fame',h.fame>=fame+8) check('the page tells it',page.rows[i].have(h))
      wait(.3) check('only once',not (G.focus and G.focus.kind=='wings_nest'))
      -- A hero without his steed climbs down.
      if q.id=='map' then
        G.getOff('leave') clean() wait(1.2) check('a way down',G.focus and G.focus.kind=='wings_down',G.focus and G.focus.kind) M.act() check('he stands below the rock',(h.x-at.x)^2+(h.y-at.y)^2>9 and World.clear(h.x,h.y,.26))
      end
    end
    check('the story of all nests pays',h.gold>=1000) check('the quill',h.flags.wings_quill)
    for _,id in ipairs{'hawk_egg','sky_letter','golden_acorn','dye_moon_silver','treasure_map','north_eye','squall_scale'} do check('the pack holds '..id,G.count(id)==1,G.count(id)) end
    -- The acorn, the letter and the egg of the hawk.
    local a,b,c=h.base.might,h.base.grace,h.base.wit
    X.items.golden_acorn.use(nil,h) check('the golden acorn',h.base.might==a+2 and h.base.grace==b+2 and h.base.wit==c+2 and G.count('golden_acorn')==0)
    X.items.sky_letter.use() check('the letter opens',window=='say')
    clean() h.pets={} wait(2) check('the egg needs a day',#h.pets==0) G.clock=G.clock+1450 wait(2) check('the hawk hatches',#h.pets==1 and h.pets[1].mob=='cliff_hawk' and G.count('hawk_egg')==0)
    -- It flies beside the hero in the air and strikes the foes there.
    h.x,h.y=292.5,236.5 local hawk=G.findPet(h.pets[1]) or G.callPet(h.pets[1],293.5,236.5) hawk.x,hawk.y=293.5,236.5
    A.quiet=nil aloft(292.5,236.5) wait(3,nil,1,0) check('the hawk follows a flyer',hawk.sky and hawk.air>60 and G.dist(hawk,h)<5,('%.0f %.1f'):format(hawk.air or 0,G.dist(hawk,h)))
    local m=G.spawn('harpy',h.x+3,h.y,{target=h,alert=60}) m.hp,m.max=1e5,1e5 A.lift(m) m.sky.alt=h.wings.alt h.max,h.hp=1e6,1e6
    local moved=h.x check('and it strikes a harpy',wait(20,function() return m.hp<m.max end,.6,.6))
    m.dead=true h.x,h.y=292.5,236.5 h.wings.alt=World.z(h.x,h.y)+96 wait(.1) A.lower(h,h.wings,A.ground(h.x,h.y,5)) settle() check('it lands after the hero',wait(15,function() return not hawk.sky end) and World.clear(hawk.x,hawk.y,.2))
  end

  -- The wild gryphons and the stolen egg ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
  do
    local function nest(i)
      local q=W.wild[i]
      start(q.x+26,q.y) h.steeds={} h.steed=nil h.max,h.hp=1e6,1e6
      G.spawnT=0 wait(.2) G.spawnT=1e9
      local l={}
      for _,m in ipairs(G.mobs) do if m.nest then l[#l+1]=m elseif not m.pet then m.dead=true end end
      wait(.1)
      return q,l
    end
    local q,l=nest(1)
    check('2 gryphons guard the nest',#l==2 and (l[1].x-l[2].x)^2+(l[1].y-l[2].y)^2>2,#l)
    -- Look from far away: they show their wings and stay.
    local function stand(d) for r=0,3 do for k=0,15 do local x,y=q.x+cos(k*pi/8)*(d+r*.3),q.y+sin(k*pi/8)*(d+r*.3) if World.clear(x,y,.3) and (x-l[1].x)^2+(y-l[1].y)^2>4 and (x-l[2].x)^2+(y-l[2].y)^2>4 then h.x,h.y=x,y return end end end end
    stand(6.5) wait(6) check('they warn',l[1].hold=='threat' and l[2].hold=='threat',tostring(l[1].hold)..' '..tostring(l[2].hold)) check('and they do no harm',h.hp==h.max)
    stand(2.2) check('they attack a hero beside the eggs',wait(12,function() return h.hp<h.max end))
    h.x,h.y=q.x+13,q.y wait(3) check('and they let him go',not l[1].angry and not l[2].angry and not l[1].target) local hp=h.hp wait(5) check('for good',h.hp>=hp)
    -- The stolen egg.
    start(W.camp.x+1,W.camp.y+.6) h.steeds={} wait(.3)
    check('the egg in the camp',G.focus and G.focus.kind=='wings_steal',G.focus and G.focus.kind) M.act() check('the hero has it',G.count('gryphon_egg')==1) wait(.3) check('only one egg',not (G.focus and G.focus.kind=='wings_steal'))
    q,l=nest(2) G.add(G.item('gryphon_egg')) h.x,h.y=q.x-1.5,q.y+1.5 wait(3) check('the white pair lets him come with the egg',h.hp==h.max and not l[1].angry)
    check('he can lay it down',G.focus and G.focus.kind=='wings_lay',G.focus and G.focus.kind) M.act() check('the egg is at home',h.flags.wings_home and G.count('gryphon_egg')==0)
    check('one of the two kneels',wait(3,function() return l[1].yield or l[2].yield end) and not (l[1].yield and l[2].yield))
    local m=l[1].yield and l[1] or l[2]
    h.x,h.y=m.x-1,m.y+.4
    for i=1,12 do wait(1.5) if G.focus and G.focus.mob==m then M.act() end if h.steeds.gryphon_white then break end end
    check('it is a friend',h.steeds.gryphon_white and h.steed=='gryphon_white') wait(3)
    h.x,h.y=q.x+10,q.y wait(1) clean() if not h.mount then G.ride() wait(6,function() return h.mount end) wait(1) end
    check('it carries the hero',h.mount==C.gryphon_white.ride) G.ride() wait(2) check('and it flies',h.air and h.air>40)
  end

  -- A mount of another pack: a young dragon with its own speed, turn and blow --------------------------------------------------------------------------------------------------------------------------------------------------------------------
  do
    start()
    local called
    local n=#X.mounts+1
    X.mounts[n]={id='dragon_mount_frost',name='Young Dragon',speed=1.6,air=true,mob='gryphon',fly=require('more.wings').fly{speed=13,turn=2.4,strike=function(hero,wings) called=hero==h and wings==h.wings return true end}}
    h.mount,h.mountPet=n,h.steeds.gryphon
    G.ride() wait(3,nil,1,0) check('a dragon flies with its own speed',abs(h.pace-13)<.3,h.pace)
    G.attack() check('button A is its own blow',called and h.wings.s=='air')
    h.x,h.y=292.5,236.5 G.ride() check('and it lands',settle())
    X.mounts[n]=nil
  end
end
