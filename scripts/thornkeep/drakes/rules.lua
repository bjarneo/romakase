-- The rules of the dragons: the four places, the flights, the ground after a breath, the lairs, the steeds, the storm, the visit to a
-- town, the scales, the words and the saves.
local floor,max,min,abs,sqrt,sin,cos,atan2,pi=math.floor,math.max,math.min,math.abs,math.sqrt,math.sin,math.cos,math.atan2,math.pi
return function(kit)
  local G,M,X,D,World,check=kit.G,kit.M,kit.X,kit.D,kit.World,kit.check
  local P=require 'more.drakes'
  local A=require('more.wings').air
  local F,L,V,T,R,W=P.fight,P.lairs,P.riders,P.towns,P.rows,P.words
  local C,PL=X.creatures,World.places
  local Q=PL.drakes
  local Marks=require 'marks'
  local STEP=1/30
  jit.opt.start('maxtrace=8000','maxmcode=16384','sizemcode=256')
  local h
  local window,given
  G.open=function(name,a) window,given=name,a end
  local file=assert(io.open('games/thornkeep/world.bin','rb'))
  local land=file:read('*a') file:close()
  local function step(ix,iy) G.update(STEP,ix or 0,iy or 0) M.update(STEP) end
  local function wait(t,fn,ix,iy) for i=1,floor(t/STEP+.5) do step(ix,iy) if fn and fn() then return i*STEP end end return not fn end
  local function clean() for _,m in ipairs(G.mobs) do if m.npc then G.live[m.npc]=nil end if m.spawner then m.spawner.alive=0 end end kit.clean() G.raidOn=nil end
  local function start(x,y,o)
    o=o or {}
    World.load(land) kit.new(1) h=G.hero
    for _,s in ipairs(PL.spawns) do s.alive,s.ready=nil,nil end
    clean() A.free,A.quiet=true,nil
    h.base.hp=nil h.x,h.y=x or 292.5,y or 236.5 h.z=World.z(h.x,h.y) h.max,h.hp=400,400
    require('sky').load(G.weather,{kind=o.weather or 'clear',t=300,land=1}) G.weather.t=1e9
    G.clock=11*60 window=nil
    return h
  end
  local function said(text) for i=#G.log,max(1,#G.log-14),-1 do if G.log[i][1]:find(text,1,true) then return true end end return false end
  local function full() h.hp,h.max,h.stam=1e5,1e5,h.maxStam h.shade=nil end
  local function rowOf(id,name) for _,r in ipairs(C[id].deeds) do if r.id==name then return r end end error('no deed '..name..' of '..id) end
  local function put(id,x,y,o) local m=G.spawn(id,x,y,o or {}) m.target,m.alert,m.met=h,1e9,true return m end
  local function calm(m) m.cool,m.ability=1e9,1e9 return m end
  -- The hero in the air on a steed.
  local function mount(id) h.mount=C[id].ride h.steeds[id]=h.steeds[id] or {mob=id,name=C[id].name,hp=C[id].hp} h.mountPet=h.steeds[id] h.steed=id G.recalc() end
  local function aloft(x,y,a)
    h.x,h.y=x or h.x,y or h.y
    local z=World.z(h.x,h.y) h.z=z
    h.wings={s='air',t=0,a=a or 0,v=8,om=0,vz=0,alt=z+A.HIGH,gz=z,burst=0,beat=0,look=0,peak=0,x=h.x,y=h.y}
    h.air=A.HIGH h.fx,h.fy=cos(a or 0),sin(a or 0)
  end
  local function keys(dx,dy) local ix,iy=dx-dy,(dx+dy)*.5 local l=max(.01,sqrt(ix*ix+iy*iy)) return ix/l,iy/l end
  local all=R.kinds

  -- The rows ------------------------------------------------------------------------------------------------
  do
    check('nine kinds of dragons',#all==9)
    for _,id in ipairs(all) do
      local c=C[id]
      check(id..' is a dragon',c.dragon and c.update==F.update and c.harm==F.harm and #c.deeds>=6)
      check('two changes of '..id,c.phases[1]==.6 and c.phases[2]==.3)
      -- Each place around a dragon has a blow, and a flight begins at 60 and at 30 percent.
      local front,behind,side,head,two,three
      for _,q in ipairs(c.deeds) do
        if not q.turn and q.act=='breath' and not q.fly then front=true end
        if q.turn==pi then behind=true end
        if q.turn==pi/2 and (q.n==2 or q.act=='wing') then side=true end
        if q.id=='claw' then head=true end
        if q.fly and (q.phase==2 or q.opens==2) then two=true end
        if q.fly and (q.phase==3 or q.opens==3) then three=true end
        if q.fly then check('the flight '..q.id..' of '..id..' has its circles',(q.laps==2 or id=='marsh_wyvern' and q.laps==1 or q.burn) and q.after=='pant' and q.rest>=1.5,q.rest) end
      end
      check('the four places around '..id,front and behind and side and head,('%s %s %s %s'):format(tostring(front),tostring(behind),tostring(side),tostring(head)))
      check('the flights of '..id,two and three)
    end
    for id,hp in pairs{bog_drake=210,squall_drake=260,marsh_wyvern=170,white_elder=1150,eldorm=1900} do check('the health of '..id,C[id].hp==hp) end
    check('the days of the great dragon',C.eldorm.boss.days==5 and C.white_elder.boss.days==3 and #C.eldorm.phases==2)
    for id,v in pairs{drake=84,frost_drake=88,squall_drake=92} do
      local q=X.mounts[C[id].ride]
      check('the taming of '..id,C[id].tame==v and C[id].places==3)
      check('the mount '..id,q and q.id==id and q.speed==1.6 and q.fly.speed==12 and q.fly.strike==V.breath and require('cast').mounts[id])
    end
    check('the drakes stand behind the older mounts',C.gryphon.ride==9 and C.drake.ride>10 and C.frost_drake.ride==C.drake.ride+1 and C.squall_drake.ride==C.drake.ride+2)
    for _,id in ipairs{'frost_scale','bog_scale','squall_scale','dragon_tooth','elder_horn','dragon_cup','ring_morning','coal_heart','winter_star','ash_seal','dragon_egg'} do
      check('the picture of '..id,X.items[id] and X.items[id].icon=='i_'..id and #X.items[id].text>20) end
    check('no item waits for its picture',#P.waits==0,P.waits[1])
    for _,id in ipairs(L.things and {'dragon','ember_fang','white_elder','eldorm'} or {}) do check('the thing of '..id,X.items[L.things[id]].fixed) end
  end

  -- What the places of the map say ----------------------------------------------------------------------------
  do
    check('four lairs',#Q.lairs==4 and #L.rows==4)
    for _,q in ipairs(Q.lairs) do
      check('the bed of '..q.k,World.clear(q.x,q.y,C[q.k].body) and World.clear(q.px,q.py,.26))
      check('a way to '..q.k,World.way(q.ex,q.ey,q.px,q.py,.26) and World.sight(q.ex,q.ey,q.px,q.py))
      local n,near=0,0
      for y=-5,5 do for x=-5,5 do local t=World.thing[World.at(q.x+x,q.y+y)] if t>0 and (D.things[t].name=='gold') then n=n+1 end end end
      check('gold around '..q.k,n>=25,n)
      for a=0,7 do local x,y=q.px+cos(a*pi/4)*1.1,q.py+sin(a*pi/4)*1.1 local t=World.thing[World.at(x,y)] if t>0 and D.things[t].name=='gold' then near=near+1 end end
      check('gold beside the thing of '..q.k,near>=3,near)
    end
    -- The whole place of a dragon belongs to one land, so the weather and the sky do not change in the fight.
    for i=3,4 do local q=Q.lairs[i] local land=World.region[World.at(q.x,q.y)] local other=0 for y=-12,12 do for x=-12,12 do if x*x+y*y<=144 and World.region[World.at(q.x+x,q.y+y)]~=land then other=other+1 end end end check('one land around '..q.k,other==0,other) end
    -- The white dragon and the door of The Wyrm Stair stay apart.
    local e=Q.lairs[3] check('far from the Wyrm Stair',sqrt((e.x-175)^2+(e.y-92)^2)>30)
    check('two nests of each kind',#Q.nests==4)
    -- A hero who walks to a nest finds its creature on free ground.
    for i,q in ipairs(Q.nests) do
      start(q.x+12,q.y+12) G.populate(true)
      local m for _,c in ipairs(G.mobs) do if c.mob==q.k and (c.x-q.x)^2+(c.y-q.y)^2<16 then m=c end end
      check('the creature of nest '..i,m and World.clear(m.x,m.y,.3))
    end
    check('the wire',Q.wire and World.clear(Q.wire.x,Q.wire.y+.4,.26) or World.clear(Q.wire.x+.4,Q.wire.y,.26))
    local found for _,p in ipairs(PL.people) do if p.role=='dragon_teacher' then found=p end end
    check('the teacher stands in Copperholt',found and PL.towns[found.town].name=='Copperholt' and found.name==W.teacher)
  end

  -- The ground after a breath ------------------------------------------------------------------------------------
  do
    start() local m=calm(put('bog_drake',h.x+4,h.y)) kit.hero()
    G.startDeed(m,rowOf('bog_drake','breath'),h,4) h.x,h.y=h.x,h.y+7
    wait(1.5) check('the breath leaves a cloud',#F.clouds==3,#F.clouds)
    local q=F.clouds[2] h.x,h.y,h.max,h.hp=q.x,q.y,400,400 wait(1.1)
    check('the cloud hurts and poisons',h.hp<400 and (h.poisonT or 0)>0,h.hp)
    h.x,h.y=q.x+8,q.y h.poison,h.poisonT=nil,nil wait(3) check('the cloud is gone after 4 seconds',#F.clouds==0 and #G.zones==0)
    start() m=calm(put('white_elder',h.x+4,h.y)) G.startDeed(m,rowOf('white_elder','breath'),h,4) h.y=h.y+8 wait(1.8)
    check('the breath leaves ice',#F.ice>=3,#F.ice)
    -- A hero slides on it: after the keys are up, he still moves.
    q=F.ice[#F.ice] m.hp=-1 G.kill(m,h) h.x,h.y=q.x-1.4,q.y local ix,iy=keys(1,0)
    wait(.4,nil,ix,iy) local x=h.x wait(.3) check('a hero slides on ice',h.x-x>.35 and h.iceX,h.x-x)
    h.x,h.y=q.x-6,q.y wait(.1) h.x,h.y=q.x+6,q.y+6 wait(.2) check('and not beside it',not h.iceX)
    x=h.x wait(.4,nil,ix,iy) x=h.x wait(.3) check('no slide on the ground',abs(h.x-x)<.12,h.x-x)
    local n=#F.ice G.tell('fire',q.x,q.y,1.5,h) check('fire takes ice away',#F.ice<n or #G.zones==0,#F.ice)
    wait(10) check('ice melts',#F.ice==0)
    -- The lightning looks for the hero once more in the second phase.
    start() m=calm(put('squall_drake',h.x+4,h.y)) m.phase=2 G.startDeed(m,rowOf('squall_drake','breath'),h,4) wait(1.25) check('the second lightning has a mark',#G.zones>0 and G.zones[#G.zones].kind=='storm' and G.zones[#G.zones].time>=Marks.least(G.zones[#G.zones])-1e-6)
  end

  -- The rest after a landing, and the hard scales -----------------------------------------------------------------
  do
    start() local m=calm(put('drake',h.x+3,h.y)) m.max,m.hp=1e6,1e6
    G.hurt(m,100,h,{pure=true}) local plain=1e6-m.hp
    G.startDeed(m,rowOf('drake','stoop'),h,3) h.max,h.hp=1e6,1e6
    check('it takes off',m.deed.sky) wait(1.2) check('and no blade reaches it',G.aloft(m))
    wait(12,function() return m.deed and m.deed.done end)
    check('it lands on free ground',World.clear(m.x,m.y,m.r) and not m.air)
    wait(.8) check('its head hangs low for 1.5 seconds',F.open(m) and m.poseId=='pant')
    m.hp=1e6 G.hurt(m,100,h,{pure=true}) check('each blow does more then',abs((1e6-m.hp)/plain-R.OPEN)<.02,(1e6-m.hp)/plain)
    wait(3) check('and then it goes on',not F.open(m))
    m=calm(put('eldorm',h.x+4,h.y)) m.max,m.hp=1e6,1e6 local o={magic=true} G.hurt(m,300,h,o) local hard=1e6-m.hp
    m.deed={row=rowOf('eldorm','stoop'),done=true,t=-.6,rest=2,marks={},target=h} m.hp=1e6 G.hurt(m,300,h,{magic=true}) check('the scales of Eldorm are hard until he lands',(1e6-m.hp)/hard>1.9,(1e6-m.hp)/hard) m.deed=nil
    m=calm(put('squall_drake',h.x+4,h.y)) m.max,m.hp=1e6,1e6 G.hurt(m,300,h,{magic=true}) local a=1e6-m.hp m.hp=1e6 G.hurt(m,300,h,{magic=true,shock=1}) check('lightning runs off a Squall Drake',(1e6-m.hp)/a<.4)
  end

  -- An arrow reaches a dragon in the air above a forest -------------------------------------------------------------
  do
    local x0,y0
    for y=300,420 do for x=110,200 do if not x0 and World.clear(x+.5,y+.5,.3) then
      local trees=0 for j=-3,3 do for i=-3,3 do local t=World.thing[World.at(x+i,y+j)] if t>0 and D.things[t].tall then trees=trees+1 end end end
      if trees>=14 then x0,y0=x+.5,y+.5 end
    end end end
    check('a thick forest',x0)
    start(x0,y0) local m=calm(put('drake',h.x+3,h.y)) m.max,m.hp=1e4,1e4 h.max,h.hp=1e6,1e6
    G.startDeed(m,rowOf('drake','fireline'),h,3) wait(1.4) check('a drake above a forest',G.aloft(m))
    local hit
    for i=1,8 do local a=atan2(m.y-h.y,m.x-h.x) G.shots[#G.shots+1]={x=h.x,y=h.y,z=h.z,dx=cos(a),dy=sin(a),speed=22,life=2,friend=true,source=h,dmg=30,sprite='arrow',target=m} wait(.35) if m.hp<1e4 then hit=true break end end
    check('an arrow reaches it',hit)
    local ok=true wait(14,function() ok=ok and (G.aloft(m) or World.clear(m.x,m.y,m.r-.05)) return m.deed==nil end)
    check('it lands only on free ground',ok and World.clear(m.x,m.y,m.r) and not m.air)
  end

  -- 100 fights end without a body in a wall ----------------------------------------------------------------------------
  do
    local fights,bad,flown=0,nil,0
    local spots={}
    for _,s in ipairs(PL.sites) do spots[#spots+1]={s.x+.5,s.y+.5} end
    for _,t in ipairs(PL.towns) do spots[#spots+1]={t.x,t.y+3} end
    start()
    for i=1,100 do
      clean() for j=#F.ice,1,-1 do F.ice[j]=nil end
      local s=spots[(i*7)%#spots+1]
      local x,y=G.place(s[1],s[2]) h.x,h.y,h.z=x,y,World.z(x,y) full()
      local id=all[(i-1)%#all+1]
      local u,v=G.place(x+3*cos(i),y+3*sin(i),C[id].body)
      local m=put(id,u,v) m.max,m.hp=1e6,1e6
      m.phase=1
      for k=1,3 do
        m.hp=m.max*({.9,.55,.25})[k]
        local ix,iy=keys(cos(i+k*2),sin(i+k*2))
        for j=1,90+(i%5)*30 do step(ix,iy) full() if G.aloft(m) then flown=flown+1 elseif not m.hop and not m.deed and not World.clear(m.x,m.y,min(m.r,.3)) then bad=bad or id..' '..m.x..' '..m.y end end
      end
      wait(12,function() full() return not m.deed end)
      if not World.clear(m.x,m.y,min(m.r,.3)) or m.air then bad=bad or id..' at the end '..m.x..' '..m.y end
      m.hp=1 G.kill(m,h) local b=G.bodies[#G.bodies]
      if b and not World.clear(b.x,b.y,.25) then bad=bad or 'the body of '..id end
      if not World.clear(h.x,h.y,.2) then bad=bad or 'the hero beside '..id end
      fights=fights+1
    end
    check('100 fights without a body in a wall',fights==100 and not bad and flown>500,bad or flown)
  end

  -- The sleep on the gold ------------------------------------------------------------------------------------------------
  local function lair(i,o)
    local q=Q.lairs[i]
    start(q.ex,q.ey) h.x,h.y=q.ex,q.ey
    if o and o.before then o.before() end
    for _,s in ipairs(PL.spawns) do if s.k==q.k and s.lord and (not o or not o.none) then local m=G.spawn(s.k,s.x+.5,s.y+.5,{spawner=s}) s.alive=1 return q,m end end
    return q
  end
  for i=1,4 do
    local q,m=lair(i)
    check(q.k..' sleeps in its lair',m.asleep and m.lair==L.rows[i] and m.hold=='sleep' and abs(m.x-q.x)<.1)
    wait(4) check('it sleeps on while nobody comes',m.asleep and m.ear==0)
    -- A walk to the bed wakes it, and it roars before the first blow.
    local dx,dy=q.px-h.x,q.py-h.y local ix,iy=keys(dx,dy)
    local t=wait(8,function() return not m.asleep end,ix,iy)
    check('a walk wakes '..q.k,t and m.poseId=='roar' and m.target==h and #G.zones==0,t)
    local first=wait(1.3,function() return #G.zones>0 end) check('the roar comes first',first==false or first==nil or not first)
    -- A slow thief: he sneaks, and he stops after each step on the gold.
    q,m=lair(i) h.sneak=true
    local got
    for n=1,2400 do
      local ax,ay=q.px-h.x,q.py-h.y
      if ax*ax+ay*ay<1.2 then got=true break end
      if m.ear>.3 then h.still=true elseif m.ear<.06 then h.still=nil end
      h.stam=h.maxStam
      local jx,jy=0,0 if not h.still then jx,jy=keys(ax,ay) jx,jy=jx*.6,jy*.6 end
      G.update(STEP,jx,jy) h.sneak=true
      if not m.asleep then break end
    end
    check('a slow thief comes to the thing of '..q.k,got and m.asleep,('%.2f'):format(m.ear or -1))
    local id=L.prize(L.rows[i])
    G.focusT=0 wait(.1) check('the button takes it',G.focus and G.focus.kind=='drakes_take',G.focus and G.focus.kind)
    M.do_.drakes_take(G.focus) check('the thief has it',G.count(id)==1 and h.flags.drakes_thief and m.asleep)
    check('it is gone from the gold',L.prize(L.rows[i])==nil)
    -- A blow at a dragon that sleeps wakes it.
    G.hurt(m,20,h,{pure=true}) check('a blow wakes it',not m.asleep)
  end
  do
    -- After the fall, a new dragon brings a cup.
    local q,m=lair(3) check('the first thing',L.prize(L.rows[3])=='winter_star') L.wake(m)
    m.hp=0 G.kill(m,h) check('it lies there after the fall',L.prize(L.rows[3])=='winter_star') L.take(L.rows[3]) check('taken once',L.prize(L.rows[3])==nil)
    h.bosses.white_elder.t=-1e9 G.clock=G.clock+4*1440
    if G.bossReady('white_elder') then check('a new dragon has a cup',L.prize(L.rows[3])=='dragon_cup') end
    -- A dragon that loses its foe sleeps again.
    q,m=lair(4) L.wake(m) m.hp=900 m.phase=2 h.x,h.y=q.x+60,q.y-20 m.target=nil m.alert=0
    for _=1,40 do m.target=nil L.rest(m,1) if m.asleep then break end end
    check('it goes back to sleep with its full health',m.asleep and m.hp==m.max and m.phase==1)
  end
  -- A victory over Eldorm gives the egg, and the next one does not when the hero has it.
  do
    local q,m=lair(4) L.wake(m) G.kill(m,h)
    local n=0 for _,b in ipairs(G.bodies) do for _,it in ipairs(b.items or {}) do if it.id=='dragon_egg' then n=n+1 end end end
    check('the egg of Eldorm',n==1 and h.flags.drakes_slew_eldorm,n) check('it is warm',X.items.dragon_egg.text:find('warm',1,true))
    G.give('dragon_egg',1)
    m=G.spawn('eldorm',q.x,q.y) G.bodies={} G.kill(m,h) n=0 for _,b in ipairs(G.bodies) do for _,it in ipairs(b.items or {}) do if it.id=='dragon_egg' then n=n+1 end end end check('only one egg',n==0)
  end

  -- Each drake can be tamed and flown -------------------------------------------------------------------------------------
  for _,id in ipairs{'drake','frost_drake','squall_drake'} do
    start() for k in pairs(h.skills) do h.skills[k]=100 end G.recalc() h.max,h.hp=1e5,1e5
    local m=calm(put(id,h.x+2,h.y))
    check('a hero can win '..id,G.canTame(id) and G.canKeep(id))
    m.hp=m.max*.42 G.hurt(m,m.max*.06,h,{pure=true}) 
    local knelt=wait(8,function() if not m.yield then m.hp=min(m.hp,m.max*.3) G.yields(m,h) end return m.yield end)
    check(id..' kneels',knelt)
    local p=G.adopt(m) check(id..' is a steed',h.steeds[id]==p)
    clean() h.steed=id G.ride() check('it comes',wait(8,function() return h.mount==C[id].ride end))
    wait(.5) G.ride() check('it takes off',h.wings and wait(4,function() return h.wings and h.wings.s=='air' end))
    h.fx,h.fy=1,0 local x,y=h.x,h.y wait(2,nil,keys(1,0)) check('it flies 12 tiles in a second',abs(h.pace-12)<1.2,h.pace)
    -- Its breath hits the ground ahead, and then it needs 8 seconds.
    local foes={} for k=1,7 do local e=G.spawn('bandit',h.x+k*1.8,h.y) e.max,e.hp,e.root,e.r=1e5,1e5,1e9,0 foes[k]=e end
    h.stam=h.maxStam check('the breath',V.breath(h,h.wings) and not V.breath(h,h.wings))
    local mark=G.zones[#G.zones] check('a cone on the ground',mark.form=='cone' or mark.n==2) wait(1,nil,keys(1,0))
    local hits=0 for _,e in ipairs(foes) do if e.hp<1e5 or e.dead then hits=hits+1 end end check('the breath of '..id..' hits',hits>=1,hits)
    wait(6,nil,keys(1,1)) check('it still waits',h.fireT) wait(1.6,nil,keys(1,1)) check('it is ready after 8 seconds',not h.fireT)
    -- A save in the air loads on the ground.
    h.max,h.hp=400,400
    check('still in the air',h.wings) local s=assert(M.parse(M.pack())) World.load(land) M.unpack(s) h=G.hero
    check('the save of a flyer loads on the ground',not h.wings and not h.air and World.clear(h.x,h.y,.2) and h.steeds[id])
  end
  -- A new hero cannot win one, and as a pet it needs all three places.
  do
    start() check('a new hero cannot tame a drake',not G.canTame 'drake') check('three places',G.placesOf 'drake'==3 and G.placesOf 'squall_drake'==3)
  end

  -- A drake that kneels in the air comes down first, from each kind of flight -------------------------------------------------------
  do
    local function skilled() for k in pairs(h.skills) do h.skills[k]=100 end G.recalc() h.max,h.hp=1e5,1e5 end
    local function weaken(m) m.hp=m.max*.42 G.hurt(m,m.max*.15,h,{pure=true}) end
    local function lands(name,m)
      local high=(m.air or 0)>20
      check('it is in the air: '..name,high) check('it gives up in the air: '..name,m.yield)
      local t=wait(4,function() check('no kneel in the air: '..name,m.hold~='kneel' or (m.air or 0)<=2) return m.hold=='kneel' end)
      check('it comes down and kneels: '..name,t and not m.sky and not m.scene and not m.air and World.clear(m.x,m.y,.3),t)
      check('it waits after the way down: '..name,m.yield and m.yield>9,m.yield)
    end
    start() skilled() mount 'gryphon' aloft() local m=calm(put('squall_drake',h.x+4,h.y+2)) wait(3) weaken(m) lands('a fight in the sky',m)
    -- The hero makes a wide turn in the air. The drake waits for him.
    h.x=m.x+22 step() check('it waits for a flyer who turns',m.yield)
    start(Q.wire.x+1,Q.wire.y+1) skilled() T.call() wait(8.5) m=T.storm.m weaken(m) lands('the way down of a storm',m)
    for _,id in ipairs{'fireline','stoop'} do for _,t in ipairs{2,6} do start() skilled() m=calm(put('drake',h.x+3,h.y)) G.startDeed(m,rowOf('drake',id),h,3) wait(t) weaken(m) lands(id..' after '..t..' s',m) check('and its blow is gone',not m.deed) end end
    -- A drake that dies above the roofs falls where the hero can search it.
    for _,name in ipairs{'Rowanmere','Copperholt','Gullhaven'} do
      local town for _,t in ipairs(PL.towns) do if t.name==name then town=t end end
      for turn=0,3 do
        start(town.x,town.y+4) h.x,h.y=G.place(town.x,town.y+4) h.max,h.hp=4000,4000 T.visitTown(town,true) wait(8.6+turn*.9)
        m=T.visit.m m.tagged=G.time G.hurt(m,1e5,h,{pure=true}) local b=G.bodies[#G.bodies] wait(1.2)
        check('the body lies on free ground in '..name,m.dead and World.clear(b.x,b.y,.3) and World.build[World.at(b.x,b.y)]==0,b.x..' '..b.y)
      end
    end
  end
  -- Pets: one does not wake a dragon beside a thief, and one with old wounds does not roar about them.
  do
    local q,m=lair(3) h.x,h.y=q.px+1,q.py+1 h.sneak=true for k in pairs(h.skills) do h.skills[k]=100 end G.adopt(G.spawn('wolf',h.x+1,h.y+1))
    wait(8,function() h.sneak=true return not m.asleep end) check('a pet leaves a dragon asleep',#h.pets==1 and m.asleep and m.hp==m.max)
    start() local p=G.callPet({mob='drake',name='Ruby',hp=C.drake.hp*.5},h.x+1,h.y) wait(.3) check('no roar for old wounds',p.phase==2 and p.poseId~='roar' and not p.turns)
  end

  -- The ice of the Frost Drake -----------------------------------------------------------------------------------------------
  do
    local bx,by
    for y=60,500 do for x=60,600 do if not bx and World.clear(x+.5,y+.5,.3) and World.region[World.at(x,y)]>0 then local ok=true for k=1,14 do for j=-2,2 do local i=World.at(x+k,y+j) ok=ok and World.block[i]>=2 and World.floor[i]==0 and World.thing[i]==0 end end if ok then bx,by=x+.5,y+.5 end end end end
    check('a shore',bx)
    local function cross(id,seconds) start(bx,by) h.x,h.y=bx,by h.max,h.hp=1e5,1e5 mount(id) local ix,iy=keys(1,0) wait(seconds,function() h.stam=h.maxStam end,ix,iy) return h.x-bx end
    local dry=cross('drake',2) check('a Drake stops at the water',dry<1.2,dry)
    local far=cross('frost_drake',4) check('a Frost Drake crosses 9 tiles of water',far>6 and far<11.5 and #V.floes>=9,far)
    check('it stands on ice',V.onWater(h)) wait(6) check('the ice holds below it',V.onWater(h) and World.clear(h.x,h.y,.2))
    local s=assert(M.parse(M.pack())) World.load(land) M.unpack(s) local e=G.hero check('a save on the ice loads on the shore',World.clear(e.x,e.y,.2) and World.block[World.at(e.x,e.y)]==0 and not V.onWater(e)) h=e
    cross('frost_drake',2) local i=V.floes[2].i h.x,h.y=bx-3,by wait(5) check('the ice melts behind it',#V.floes==0 and World.block[i]>=2)
  end
  -- The Squall Drake is faster in a storm.
  do
    start() h.max,h.hp=1e5,1e5 mount 'squall_drake' aloft() wait(2,nil,keys(1,0)) local calmPace=h.pace
    start(nil,nil,{weather='storm'}) h.max,h.hp=1e5,1e5 mount 'squall_drake' wait(8) aloft() wait(2,nil,keys(1,0))
    check('a storm makes it faster',A.gale()>.5 and h.pace>calmPace*1.15,('%.1f to %.1f'):format(calmPace,h.pace))
  end

  -- The wire and the storm ---------------------------------------------------------------------------------------------------
  do
    local w=Q.wire
    local function call(o) start(w.x,w.y+1,o) h.x,h.y=G.place(w.x+.6,w.y+.9) h.max,h.hp=1e5,1e5 return T.call() end
    check('the storm comes',call() and G.weather.kind=='storm' and T.storm.t==120) check('once each day',not T.call())
    G.focusT=0 wait(.1) check('the button is there',G.focus and G.focus.kind=='drakes_wire',G.focus and G.focus.kind)
    wait(10) local m=T.storm.m check('a Squall Drake comes',m and m.mob=='squall_drake' and m.air)
    wait(12,function() return not m.scene end) check('it lands near the hero on free ground',not m.air and World.clear(m.x,m.y,m.r) and G.dist(m,h)<13 and m.target==h,G.dist(m,h))
    -- The storm ends with the drake.
    m.hp=0 G.kill(m,h) wait(.2) check('the storm ends with it',not T.storm and G.weather.t<=2 and h.flags.drakes_slew_squall_drake)
    G.clock=G.clock+1440 check('the wire works on the next day',not T.called())
    call() wait(9) m=T.storm.m check('it is there',m) T.storm.t=.5 wait(1) check('it leaves with the storm',not T.storm and m.scene) wait(5) check('it is gone',m.gone)
    call() wait(20) m=T.storm.m calm(m) for k in pairs(h.skills) do h.skills[k]=100 end m.hp=m.max*.2 G.yields(m,h) check('it kneels in the storm',m.yield) T.storm.t=.5 wait(2) check('the storm waits while it kneels',T.storm and not m.scene) m.yield=nil local p=G.adopt(m) wait(.2) check('it stays with a rider',not T.storm and h.steeds.squall_drake)
    -- The one who flies meets it in the air.
    start(w.x,w.y+1) h.max,h.hp=1e5,1e5 T.call() mount 'drake' aloft(w.x,w.y+6) wait(9) check('it comes to a flyer in the air',T.storm and T.storm.m and T.storm.m.sky)
  end

  -- The shadow over a town ------------------------------------------------------------------------------------------------------
  do
    local town for _,t in ipairs(PL.towns) do if t.name=='Copperholt' then town=t end end
    local function visit(hp) start(town.x,town.y+4) h.x,h.y=G.place(town.x,town.y+4) h.max,h.hp=hp,hp G.populate(true) for i=#G.mobs,1,-1 do if not G.mobs[i].npc then table.remove(G.mobs,i) end end return T.visitTown(town) end
    check('a weak hero sees only the shadow',visit(90)) wait(9) check('it goes on',not T.visit and said 'The shadow goes on')
    check('a shadow comes',visit(4000) and T.visit.s=='shadow') check('people see it before it lands',not T.visit.m)
    do
      for _,o in ipairs(G.mobs) do o.wordsT=0 end
      local before,bad,all={},0,0
      for _=1,40 do
        T.shout(T.shouts)
        for _,o in ipairs(G.mobs) do if (o.wordsT or 0)>0 and not before[o] then before[o]=true all=all+1 for e in pairs(before) do if e~=o and T.covers(e,o) then bad=bad+1 end end end end
      end
      check('people shout',all>0,all) check('no words cover other words',bad==0,bad)
    end
    wait(8.2) local m=T.visit.m check('a drake comes down',m and m.mob=='drake' and T.visit.s=='down')
    wait(12,function() return T.visit.s=='fight' end) check('it lands on free ground in the town',World.clear(m.x,m.y,m.r) and not m.air and World.build[World.at(m.x,m.y)]==0)
    local gold=h.gold m.hp=10 G.hurt(m,400,h,{pure=true}) wait(.2) check('the town pays',m.dead and not T.visit and h.gold>=gold+140 and h.flags.drakes_saved==1,h.gold-gold)
    -- Four days of the game lie between two visits.
    local n=0 h.fame=200 for i=1,4000 do G.update(5,0,0) if T.visit then n=n+1 T.visit=nil end if G.clock-h.flags.drakes_town>T.DAYS*1440 then break end h.hp=h.max G.mobs={} end
    check('at most once in 4 days',n==0,n)
    for name,id in pairs(T.kinds) do local ok for _,t in ipairs(PL.towns) do ok=ok or t.name==name end check('the visitor of '..name,ok and R.small[id]) end
  end

  -- A dragon and a hero in the air ------------------------------------------------------------------------------------------------
  for _,id in ipairs{'eldorm','white_elder','squall_drake','bog_drake'} do
    start() h.max,h.hp=1e5,1e5 mount 'gryphon' aloft() local m=calm(put(id,h.x+6,h.y+2))
    local seen
    -- The flyer goes around in a circle.
    for i=1,14/STEP do step(keys(cos(i*.05),sin(i*.05))) m.target,m.alert=h,9 for _,q in ipairs(G.zones) do if q.stream==m then seen=q end end if seen then break end end
    check(id..' breathes at a flyer',seen and seen.sky and seen.time>=.7,seen and seen.time)
  end

  -- The scales --------------------------------------------------------------------------------------------------------------------
  do
    start() for k in pairs(h.skills) do h.skills[k]=100 end h.base.might=100
    local Plates,Arms=require 'plates',require 'arms'
    for i,s in ipairs(R.sets) do
      for _,id in ipairs(s.pieces) do check('the piece '..id,X.items[id] and X.items[id][s.proof]) end
      if i>1 then check('the forms of '..s.id,Plates.forms.body[s.id] and Plates.forms.head[s.id] and Arms.shields[s.id..'_shield']) end
      h.gear.body,h.gear.head,h.gear.shield=nil,nil,nil G.recalc() local bare=h.worn[s.proof] or 0
      h.gear.body,h.gear.head,h.gear.shield=G.item(s.pieces[1]),G.item(s.pieces[2]),G.item(s.pieces[3]) G.recalc()
      check('three pieces hold back more than half',(h.worn[s.proof] or 0)>=50 and bare==0,h.worn[s.proof])
      check('the set '..s.name,h.sets['drakes_'..s.id]==3)
    end
    for key,o in pairs{venomproof={magic=true,venom=1},stormproof={magic=true,shock=1}} do
      h.gear={} G.recalc() h.max,h.hp=1e5,1e5 G.hurt(h,1000,nil,o) local a=1e5-h.hp
      for _,s in ipairs(R.sets) do if s.proof==key then h.gear.body,h.gear.head,h.gear.shield=G.item(s.pieces[1]),G.item(s.pieces[2]),nil end end G.recalc() h.max,h.hp=1e5,1e5 G.hurt(h,1000,nil,{magic=true,[key=='venomproof' and 'venom' or 'shock']=1}) check(key..' works',(1e5-h.hp)/a<.85,(1e5-h.hp)/a)
    end
    -- The best spear and the best bow of a smith.
    for id,kind in pairs{first_tooth='spears',elder_bow='archery'} do
      local d,most=X.items[id],0
      for n,q in pairs(X.items) do if n~=id and q.skill==kind and (not d.hands or q.hands==d.hands) and q.lo then most=max(most,(q.lo+q.hi)/2/q.time) end end
      local own=(d.lo+d.hi)/2/d.time
      check(id..' is the best',own>most,('%.1f and %.1f'):format(own,most))
      local made for _,r in ipairs(X.recipes) do if r.id==id then made=r.diff end end
      check('the recipe of '..id,made==94)
    end
  end

  -- The words ------------------------------------------------------------------------------------------------------------------------
  do
    local teacher for _,p in ipairs(PL.people) do if p.role=='dragon_teacher' then teacher=p end end
    start(teacher.x+1,teacher.y) local m=G.person(teacher)
    M.do_.talk{kind='talk',mob=m}
    check('the first talk teaches the four places',window=='say' and #given.text>=8 and h.flags.drakes_met) local text=table.concat(given.text,' ')
    for _,w in ipairs{'In front','both sides','Behind','Beside the head','head hangs low'} do check('she says '..w,text:find(w,1,true)) end
    for i=1,6 do M.do_.talk{kind='talk',mob=m} end check('she tells of each kind',h.flags.drakes_told_eldorm and h.flags.drakes_told_white_elder)
    local n=0 local U={goals=function() return {} end} P.ui(U) for _,q in ipairs(U.goals()) do if q.name=='The bed of Eldorm' or q.name=='The bed of Vetra' or q.name=='The copper wire' then n=n+1 end end check('signs on the map',n==3,n)
    h.flags.drakes_slew_drake=true local gold=h.gold M.do_.talk{kind='talk',mob=m} check('she pays for a kind',h.gold==gold+W.pay.drake) gold=h.gold M.do_.talk{kind='talk',mob=m} check('once',h.gold==gold)
    local page for _,p in ipairs(X.book) do if p.id=='drakes' then page=p end end
    check('the page Dragons',page and page.name=='Dragons' and #page.rows==16,page and #page.rows)
    for _,r in ipairs(page.rows) do check('a row of the book: '..r.name,(r.look and require('cast')[r.look] or r.icon and require('atlas').data:find('@'..r.icon..' ',1,true)) and #r.text>15 and type(r.have(h))=='boolean') end
    h.flags.drakes_town=nil
  end
end
