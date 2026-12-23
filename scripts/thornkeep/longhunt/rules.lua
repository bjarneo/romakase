-- The tests of the long hunt: the places, each rare creature, the three great foes, the thunder ox, the dragon of the hero in each state,
-- the Book of Deeds, the trophies, the daily hunt and the words.
return function(kit)
  local G,M,X,D,P,World,check,clean=kit.G,kit.M,kit.X,kit.D,kit.P,kit.World,kit.check,kit.clean
  local floor,min,max,abs,sqrt=math.floor,math.min,math.max,math.abs,math.sqrt
  local shown
  G.open=function(name,arg) shown={name=name,arg=arg} end
  local Pack=require 'more.longhunt'
  local C,R,V,O,L,T,Y,W,E=Pack.part 'core',Pack.part 'rares',Pack.part 'great',Pack.part 'ox',Pack.part 'dragon',Pack.part 'trophies',Pack.part 'daily',Pack.part 'words',Pack.part 'ledger'
  local Q=P.longhunt
  local GW,LAND=D.W,D.LAND
  local step=1/30
  local h
  local function put(x,y) h.x,h.y=x,y h.z=World.z(x,y) h.stun,h.root,h.slow=0,0,0 h.shove,h.rollX,h.poison,h.bleed,h.mount,h.boat,h.wings=nil,nil,nil,nil,nil,nil,nil end
  local function new() h=kit.new() kit.strong() h.max,h.hp=1e5,1e5 clean() G.clock=720 G.hero.bosses={} return h end
  local function wait(seconds,fn,ix,iy) for _=1,seconds/step do G.update(step,ix or 0,iy or 0) M.update(step) if h.hp<h.max*.5 then h.hp=h.max end if fn and fn() then return true end end end
  local function find(id) for _,m in ipairs(G.mobs) do if m.mob==id and not m.dead then return m end end end
  local function count(id) local n=0 for _,m in ipairs(G.mobs) do if m.mob==id and not m.dead then n=n+1 end end return n end
  local function save() local s=assert(M.parse(M.pack()),'the save has a fault') M.unpack(s) h=G.hero h.max,h.hp=1e5,1e5 local l={} for _,m in ipairs(G.mobs) do if m.pet then l[#l+1]=m end end clean() G.mobs=l end
  -- Let only one kind of creature come, as if the hero walked to the place.
  local function wake(id) for _,s in ipairs(P.spawns) do s.alive,s.ready=0,nil end G.populate(true) for i=#G.mobs,1,-1 do local m=G.mobs[i] if m.mob~=id then G.drop(m) table.remove(G.mobs,i) end end G.spawnT=1e9 return find(id) end
  local function gear(id) h.gear.weapon=nil h.gear.shield=nil h.gear.weapon=G.item(id or 'broadsword',1) G.recalc() h.max,h.hp=1e5,1e5 end
  -- Kill it with blows of the hero, so that all rules of a victory run.
  local function beat(m) for _=1,400 do if m.dead then return true end m.kneelT,m.solid,m.extra,m.shut=G.time+1,true,m.mob=='hrym' and 1 or m.extra,nil m.hold=nil G.hurt(m,m.max*.2,h,{fire=0}) G.update(step,0,0) M.update(step) end return m.dead end
  local function loot(id) local n=0 for _,b in ipairs(G.bodies) do for _,it in ipairs(b.items or {}) do if it.id==id then n=n+1 end end end return n end
  new()

  -- The places ------------------------------------------------------------------------------------------------
  check('13 rare creatures',#R.list==13)
  local rows={}
  for _,s in ipairs(P.spawns) do rows[s.k]=rows[s.k] or {} table.insert(rows[s.k],s) end
  for _,q in ipairs(R.list) do
    local l=rows[q.id]
    check('places of '..q.id,l and #l>=3,l and #l)
    for _,s in ipairs(l) do
      local land=World.regionName(s.x,s.y)
      check('the region of '..q.id,land==q.region or q.id=='thornhorn' and land=='The West Wood',land)
      if q.id~='pale_knight' then
        check('a gate for '..q.id,s.on=='longhunt')
        for _,t in ipairs(P.towns) do local d=sqrt((t.x-s.x)^2+(t.y-s.y)^2)-t.r check(q.id..' is away from '..t.name,d>(q.region=='Alvey' and 2 or 13),d) end
        check('free ground for '..q.id,World.clear(s.x+.5,s.y+.5,.4))
      end
    end
    check('the item of '..q.id,X.items[q.item] and X.items[q.item].named and X.creatures[q.id].relic==q.item)
    check('90 minutes for '..q.id,q.id=='pale_knight' or abs(X.creatures[q.id].boss.days*G.DAYTIME-90*60)<1,X.creatures[q.id].boss.days*G.DAYTIME)
    local w=W.rares[q.id]
    check('the words of '..q.id,w and w.clue and #w.story==3 and w.trace and w.rest and w.done and w.label)
  end
  for _,q in ipairs(V.list) do local a=Q.arenas[q.arena] check('the bed of '..q.id,a and World.regionName(a.x,a.y)==q.region) check('the board of '..q.id,Q.posts[q.id] and W.posts[q.id]) end
  check('four braziers',#Q.arenas.queen.fires==4 and #V.fires()==4)
  check('the storm coast',#Q.shore>=3)
  for _,s in ipairs(Q.shore) do check('a beach of the ox',World.clear(s.x,s.y,.4) and World.terrain[floor(s.sy)*GW+floor(s.sx)]==D.t.water) end

  -- Each rare creature appears at one place in its region, and it can be beaten there ---------------------------------------------
  for _,q in ipairs(R.list) do if q.id~='pale_knight' then
    local seen={}
    for day=0,14,3 do
      new() G.clock=day*1440+720
      local s=C.spot(q.id)
      check('a place for '..q.id,s)
      seen[s[1]..','..s[2]]=true
      local n=0 for _,r in ipairs(rows[q.id]) do if G.gates.longhunt(r) then n=n+1 end end
      check('one place on a day '..q.id,n==1,n)
      put(s[1]+.5,s[2]+17.5) if World.block[floor(h.y)*GW+floor(h.x)]>0 then put(s[1]-16.5,s[2]+.5) end
      local m=wake(q.id)
      check(q.id..' appears',m,s[1]..','..s[2])
      if day==0 then
        check('it stays at its place',C.spot(q.id)==s)
        put(m.x+2,m.y) gear()
        wait(1)
        local before=C.won(q.id)
        check(q.id..' falls',beat(m))
        check('one victory '..q.id,C.won(q.id)==before+1 and C.state().kills[q.id]==1)
        check('the named item of '..q.id,loot(q.item)==1,loot(q.item))
        local r=C.state().rest[q.id] check('the stone of '..q.id,r and abs(r[1]-m.x)<2)
        check(q.id..' stays away',not G.bossReady(q.id) and C.back(q.id)>88*60 and C.back(q.id)<=90*60,C.back(q.id))
        local next=C.spot(q.id)
        put(next[1]+.5,next[2]+17.5) check('nobody comes '..q.id,not wake(q.id))
        h.play=h.play+90*60+5
        check(q.id..' is back',G.bossReady(q.id))
        put(next[1]+.5,next[2]+17.5) if World.block[floor(h.y)*GW+floor(h.x)]>0 then put(next[1]-16.5,next[2]+.5) end
        m=wake(q.id) check(q.id..' comes again',m)
        h.named=h.named or {} h.named[q.item]=true G.bodies={}
        put(m.x+2,m.y) check('again',beat(m) and C.won(q.id)==2 and loot(q.item)==0,loot(q.item))
      end
    end
    local n=0 for _ in pairs(seen) do n=n+1 end
    check(q.id..' changes its place',n>=2,n)
  end end

  -- The rules of the rare creatures ----------------------------------------------------------------------------------------------------
  local function stand(id,o) new() put(P.start[1],P.start[2]) gear() local m=G.spawn(id,h.x+2,h.y,o or {}) m.hx,m.hy=m.x,m.y return m end
  local function dent(m,o,source) local a=m.hp G.hurt(m,40,source or h,o or {}) local n=a-m.hp m.hp=m.max return n end
  local function near(a,b) return abs(a-b)<=max(.5,b*.35) end
  local plain
  do
    local m=stand 'hoarback' local a=dent(m) m.bare=G.time+5 local b=dent(m) check('the ice of Hoarback',b>a*1.5,a..' '..b)
    m=stand 'pearlback' m.shut=true a=dent(m) m.shut=nil m.soft=G.time+3 b=dent(m) check('the shell of Pearlback',b>a*5,a..' '..b)
    m=stand 'lampwing' a=dent(m) m.dark=G.time+4 X.creatures.lampwing.update(m,step) b=dent(m) check('the lamp of Lampwing',b>a*1.1,a..' '..b)
    m=stand 'mother_murk' m.open=true a=dent(m) m.softT=G.time+3 b=dent(m) check('the back of Mother Murk',b>a*1.2)
    m=stand 'old_skrik'
    h.gold=1000 m.target=h
    for _,row in ipairs(m.def.deeds) do if row.id=='thief' then G.startDeed(m,row,h,2) end end
    local got=wait(6,function() return m.purse end)
    if got then check('Old Skrik takes gold',h.gold<1000 and m.purse<=24) local g=h.gold beat(m) check('he gives it back',h.gold>=1000,g..' '..h.gold) end
    -- He keeps the gold of a lost fight until the next victory.
    m=stand 'old_skrik' h.gold=500 C.state().stolen=40 beat(m) check('the gold of an old fight',h.gold>=560 and not C.state().stolen,h.gold)
    m=stand 'thornhorn' beat(m) wait(2.5) check('a stag stands up',find 'stag')
    m=stand 'glasstail'
    G.clock=720 local prism for _,row in ipairs(m.def.deeds) do if row.id=='prism' then prism=row end end
    check('light by day',prism.can(m)) G.clock=1430 check('no light at night',not prism.can(m))
    new() h.gear.charm=G.item('lampwing_lamp',1) G.clock=1430 wait(.2) check('the lamp burns at night',(h.lamp or 0)>0)
  end
  -- Each deed of each foe of the pack runs to its end.
  for _,l in ipairs{R.list,V.list,{{id='thunder_ox'},{id='murk_child'},{id='queen_sailor'}}} do for _,q in ipairs(l) do if q.id~='pale_knight' then
    for _,row in ipairs(X.creatures[q.id].deeds or {}) do
      local m=stand(q.id)
      m.trial=true m.hold=nil m.phase=3 m.met=true
      local far=row.near and row.near+.8 or min(3,(row.far or 4)*.6)
      put(h.x,h.y) m.x,m.y=h.x+far,h.y m.fx,m.fy=-.707,-.707 G.face(m,h.x,h.y) m.target=h
      G.startDeed(m,row,h,far)
      check(q.id..' starts '..row.id,m.deed or row.can)
      local ended=wait(14,function() return not m.deed or m.deed.row~=row end)
      check(q.id..' ends '..row.id,ended or not m.deed)
    end
  end end end

  -- The great foes -------------------------------------------------------------------------------------------------------------------------------
  do
    new()
    local a=Q.arenas.scree put(a.x+16,a.y+4)
    local m=wake 'old_scree'
    check('Old Scree sleeps',m and m.hold=='sleep')
    put(m.x+2.6,m.y+1) gear()
    local got G.focusT=0 for _=1,3 do G.update(step,0,0) M.update(step) end
    local friend=G.spawn('wolf',m.x+2,m.y,{pet={},side='ally',fighter=true}) check('a pet leaves the hill alone',not G.hostile(friend,m)) G.hurt(m,20,friend,{}) check('only the hero wakes him',m.hold=='sleep') friend.dead=true
    V.knock{mob=m} check('he wakes up',not m.hold and m.begun)
    wait(4) check('the miners come',count 'hunt_miner'==3,count 'hunt_miner')
    local plate=dent(m) V.kneel(m,2) local soft=dent(m) check('his back is soft',soft>plate*3,plate..' '..soft)
    m.hp=m.max*.55 m.kneelT=0 m.deed=nil m.target=nil local fell=wait(8,function() return (m.extra or 0)>=2 end) check('he loses plates',fell,m.extra)
    local miner=find 'hunt_miner' G.hurt(miner,1e4,m,{}) check('a helper falls and lives',not miner.dead and miner.downT) check('and stands up',wait(12,function() return not miner.downT end))
    beat(m) check('Old Scree falls',m.dead and loot 'heart_of_scree'==1) check('and rests',not G.bossReady 'old_scree')
    wait(12) check('the miners go home',count 'hunt_miner'==0,count 'hunt_miner')
    new() a=Q.arenas.hrym put(a.x+16,a.y+4) m=wake 'hrym' check('Hrym is here',m)
    put(m.x+2,m.y+2) gear() m.fx,m.fy=.707,.707
    local front=dent(m) h.x,h.y=m.x-2,m.y-2 local back=dent(m) check('his shield',back>front*6,front..' '..back)
    h.x,h.y=m.x+2,m.y+2 m.ice=nil local n=0 while m.extra~=1 and n<30 do n=n+1 G.hurt(m,20,h,{fire=5}) end check('fire breaks the shield',n<=4,n)
    m.hp=m.max local bare=dent(m) check('no shield',bare>front*6) beat(m) check('Hrym falls',m.dead and loot 'hrym_axe'==1)
    new() a=Q.arenas.queen G.clock=720 put(a.x+16,a.y+4) check('she sleeps by day',not wake 'drowned_queen')
    G.clock=1430 m=wake 'drowned_queen' check('she sings at night',m)
    put(m.x+2,m.y+2) gear() m.target=h wait(.6) check('mist in the dark',not m.solid,G.lightAt(m.x,m.y)) local mist=dent(m)
    for _,f in ipairs(V.fires()) do G.kindle(floor(f.x),floor(f.y)) end
    local lit=0 for _,f in ipairs(V.fires()) do if f.lit then lit=lit+1 end end check('four fires',lit==4,lit)
    m.x,m.y=a.x+5,a.y m.dowseT=30 m.lightT=0 wait(.1) check('light gives her a body',m.solid,G.lightAt(m.x,m.y)) local flesh=dent(m) check('flesh',flesh>mist*5,mist..' '..flesh)
    m.dowseT=.1 m.deed=nil m.stun=0 local out=wait(5,function() local k=0 for _,f in ipairs(V.fires()) do if f.lit then k=k+1 end end return k<4 end) check('she puts a fire out',out)
    beat(m) check('the queen falls',m.dead and loot 'tide_crown'==1)
  end

  -- The thunder ox and its drum ---------------------------------------------------------------------------------------------------------------------
  do
    new() local s=Q.shore[1] put(s.x+6,s.y) if World.block[floor(h.y)*GW+floor(h.x)]>0 then put(s.x,s.y+6) end
    local real=O.storm
    G.spawnT=1e9
    O.storm=function() return false end wait(12) check('no ox in the sun',not find 'thunder_ox')
    O.storm=function() return true end
    local m wait(20,function() m=find 'thunder_ox' return m end) check('the ox comes with the rain',m)
    check('it swims first',m and m.landing and World.terrain[floor(m.y)*GW+floor(m.x)]==D.t.water)
    wait(7,function() return not m.landing end) check('it climbs out',not m.landing and World.clear(m.x,m.y,.2) and (m.landT or 99)<7,m.landT)
    m.tired=0 local a=dent(m) m.tired=G.time+3 local b=dent(m) check('out of breath',b>a*1.3)
    -- The rain ends far from the hero, and it goes home.
    O.storm=function() return false end m.target=nil put(s.x+15,s.y+2) h.passes=true
    wait(40,function() m.target=nil return m.dead end) check('it goes back into the sea',m.dead and (m.goneT or 99)<19 and not World.clear(m.x,m.y,.2),(m.goneT or -1)..' '..m.x..' '..m.y)
    O.storm=real
    m=stand 'thunder_ox' m.trial=true beat(m) check('its hide',loot 'thunder_hide'==1)
    G.give('thunder_drum',1) new() put(P.start[1],P.start[2]) gear()
    local w=G.spawn('wolf',h.x+2,h.y,{}) local big=G.spawn('thunder_ox',h.x-3,h.y,{trial=true}) wait(.1)
    check('the drum',O.beat()) wait(.5) check('a wolf stands still',(w.stun or 0)>1) check('a great foe only gets slow',(big.stun or 0)<=0 and (big.slow or 0)>0) check('the skin trembles',not O.beat())
    local made for _,r in ipairs(X.recipes) do if r.id=='thunder_drum' then made=r end end check('the drum has a recipe',made and made.station=='bench')
  end

  -- The egg and the dragon ------------------------------------------------------------------------------------------------------------------------------
  do
    local loots new() local m=G.spawn('eldorm',h.x+3,h.y,{}) local l=G.lootOf(m) for _,it in ipairs(l) do if it.id=='dragon_egg' then loots=true end end check('Eldorm leaves the egg',loots)
    -- The four ways.
    local function ground(kinds) for y=30,LAND-31 do for x=30,GW-31 do local ok=World.clear(x+.5,y+.5,.4) and World.floor[y*GW+x]==0 if ok and kinds(x,y) then return x+.5,y+.5 end end end end
    local x,y=ground(function(x,y) return World.terrain[y*GW+x+2]==D.t.lava and World.floor[y*GW+x+2]==0 end)
    new() put(x,y) check('lava wakes fire',L.way()=='fire',L.way())
    x,y=ground(function(x,y) for b=-8,8 do for a=-8,8 do if World.terrain[(y+b)*GW+x+a]~=D.t.snow then return false end end end return World.thing[y*GW+x+1]==0 end)
    put(x,y) World.set(floor(x)+1,floor(y),'campfire') check('a fire in the snow wakes frost',L.way()=='frost',L.way()) World.set(floor(x)+1,floor(y),nil)
    put(P.start[1],P.start[2]) World.set(floor(h.x)+1,floor(h.y),'campfire') local at={floor(h.x)+1,floor(h.y)} check('a hearth wakes bog',L.way()=='bog',L.way()) World.set(at[1],at[2],nil)
    local none,why=L.way() check('a cold place says why',none==nil and #why>20)
    h.ship={} G.clock=720 G.weather=nil check('the sun on a ship wakes storm',L.way()=='storm',L.way()) G.clock=1430 check('not at night',L.way()==nil) h.ship=nil
    for _,kind in ipairs(L.kinds) do
      new() put(P.start[1],P.start[2]) G.quiet=99 h.pets={} h.steeds={}
      G.give('dragon_egg',1)
      check('no dragon yet',not L.state())
      L.begin(kind) check('the egg stands on the ground',find 'lh_egg')
      wait(5) check('it glows',find('lh_egg_'..kind))
      wait(9) local s=L.state()
      check('a warm egg of '..kind,s and s.kind==kind and s.stage==0 and G.count('warm_egg_'..kind)==1 and G.count 'dragon_egg'==0)
      check('two days',s.open-G.clock>2*1440-60 and s.open-G.clock<=2*1440)
      save() s=L.state() check('the warm egg stays in the save',s and s.kind==kind and s.stage==0 and G.count('warm_egg_'..kind)==1)
      shown=nil L.look() check('it is not time',shown and shown.name=='say' and not shown.arg.ask)
      G.clock=G.clock+2*1440+1 G.quiet=99 shown=nil L.look() check('it wants to open',shown and shown.arg.ask)
      shown.arg.ask() shown=nil
      wait(9) s=L.state()
      check('a small dragon',s.stage==1 and find('hatchling_'..kind) and shown and shown.name=='dragon_name',s.stage)
      check('the egg is gone from the pack',G.count('warm_egg_'..kind)==0 and G.count 'dragon_shell'==1)
      wait(10) check('the shell fades',not find('lh_egg_'..kind))
      check('it costs 1 place',G.placesUsed()==1,G.placesUsed())
      s.name='Brann' L.record().name='Brann'
      save() s=L.state() check('the small dragon stays in the save',s.stage==1 and s.name=='Brann' and L.body() and #h.pets==1,#h.pets)
      -- Each food teaches a trick, one time.
      local days=0
      for _,f in ipairs(L.foods) do
        for _,id in ipairs(f.ids) do if id=='gold' then h.gold=500 elseif X.items[id] then G.give(id,f.n) break end end
        local b=L.body() b.eatT=nil b.sleepT=nil b.growT=nil b.target=nil G.quiet=99
        check('it eats '..f.food,L.feed(f)) wait(2.6) check('it learns '..f.trick,s.tricks[f.id])
      end
      check('one day of food',s.fed==1,s.fed)
      check('its breath',#L.deeds(kind,1,s.tricks)==3)
      for day=2,5 do
        G.clock=G.clock+1440 G.give('meat',1) local b=L.body() check('a body on day '..day,b) b.eatT=nil b.growT=nil b.sleepT=nil b.target=nil G.quiet=99
        L.feed(L.foods[1]) wait(5) check('day '..day,s.fed==day,s.fed)
        if day==2 then check('it grows to the middle size',s.stage==2 and find('youngling_'..kind),s.stage) check('it costs 2 places',G.placesUsed()==2,G.placesUsed())
          save() s=L.state() check('the middle one stays in the save',s.stage==2 and s.tricks.breath and L.body()) end
      end
      check('it is large',s.stage==3 and h.steeds['dragon_mount_'..kind],s.stage)
      check('no place among the pets',G.placesUsed()==0,G.placesUsed())
      save() s=L.state() check('the large one stays in the save',s.stage==3 and h.steeds['dragon_mount_'..kind] and h.steeds['dragon_mount_'..kind].name=='Brann')
      local row=X.mounts[X.creatures['dragon_mount_'..kind].ride] check('the best mount',row.speed==1.70 and row.fly.speed==12.5 and row.fly.strike)
      for i,q in ipairs(X.mounts) do check('no steed is faster in the air '..q.name,not q.fly or q.fly.speed<=12.5) end
    end
    -- It never dies. It flies home, rests for one day and comes back.
    new() put(P.start[1],P.start[2]) G.quiet=99
    C.state().dragon={kind='frost',stage=1,open=0,fed=1,tricks={bite=true},name='Pip'} G.give('dragon_shell',1)
    local b=L.join() check('it comes',b and b.pet)
    -- It lives beside the hero while he walks and while he stands.
    C.state().dragon.tricks={bite=true,breath=true,nose=true,fetch=true,lamp=true,dance=true}
    for i=1,2400 do h.hp=h.max G.quiet=99 G.update(1/30,i%200<60 and 1 or i%200>=100 and i%200<160 and -1 or 0,0) end check('it stays beside him',L.body()==b and G.dist(b,h)<9,G.dist(b,h))
    G.hurt(b,1e5,nil,{}) check('it does not die',not b.dead and b.hp>0 and #h.pets==0)
    local s=L.state() check('it rests',s.rest and s.rest>G.clock+1400) check('no call while it rests',not L.call())
    save() s=L.state() check('the rest stays in the save',s.rest and #h.pets==0)
    G.clock=G.clock+1450 G.quiet=99 wait(4) check('it comes back by itself',L.body() and #h.pets==1) check('one dragon',count 'hatchling_frost'==1,count 'hatchling_frost')
    check('it goes home',L.send() and s.away and #h.pets==0) wait(8) check('it stays home',#h.pets==0)
    save() s=L.state() check('home stays in the save',s.away) check('it hears the shell',L.call() and L.body() and not s.away)
    -- Nobody sets it free, and a full party sends it no body.
    G.quiet=99 M.setFree(L.record()) check('free means home',s.away and s.stage==1)
    h.pets={} for i=1,3 do h.pets[i]={mob='wolf',name='W'..i,hp=50} end check('no room',not L.call())
    h.pets={}
    s.stage=3 s.hp=nil local d=L.join() check('a large one joins the steeds',h.steeds.dragon_mount_frost)
    d=L.body() if not d then G.callSteed(h.steeds.dragon_mount_frost) wait(2) d=L.body() end check('the steed is here',d)
    G.hurt(d,1e6,nil,{}) check('a large one lives',h.steeds.dragon_mount_frost and h.steeds.dragon_mount_frost.rest,h.steeds.dragon_mount_frost and h.steeds.dragon_mount_frost.rest)
    -- A dragon on its way home takes no blow and leaves no body.
    new() put(P.start[1],P.start[2]) G.quiet=99 C.state().dragon={kind='fire',stage=1,open=0,fed=1,tricks={},name='Pip'} G.give('dragon_shell',1)
    b=L.join() G.hurt(b,1e5,nil,{}) local bodies=#G.bodies for _=1,5 do G.hurt(b,1e5,nil,{pure=true}) end check('no blow on the way home',not b.dead and #G.bodies==bodies)
    -- An egg that opens beside three pets: the dragon waits, and it comes when there is a place.
    new() put(P.start[1],P.start[2]) G.quiet=99 for i=1,3 do h.pets[i]={mob='wolf',name='W'..i,hp=50} end
    G.give('warm_egg_storm',1) C.state().dragon={kind='storm',stage=0,open=0,fed=0,tricks={}}
    L.hatch() wait(18) s=L.state() check('it waits for a place',s.stage==1 and s.waits and not L.record() and G.count 'dragon_shell'==1)
    h.pets={} G.quiet=99 wait(4) check('it comes to a free place',L.body() and #h.pets==1 and not s.waits)
    -- The hero leaves while the egg opens. The egg stays in the pack.
    new() put(P.start[1],P.start[2]) G.quiet=99 G.give('warm_egg_bog',1) C.state().dragon={kind='bog',stage=0,open=0,fed=0,tricks={}}
    L.hatch() wait(2) G.travel(P.towns[2].x,P.towns[2].y,true) wait(6) s=L.state() check('the egg travels with him',s.stage==0 and G.count 'warm_egg_bog'==1 and not L.birth)
    L.hatch() wait(9) check('and it opens there',L.state().stage==1 and L.body())
    -- Eldorm leaves an egg until the hero has it.
    new() m=G.spawn('eldorm',h.x+3,h.y,{}) local function eggs() local k=0 for _,it in ipairs(G.lootOf(m)) do if it.id=='dragon_egg' then k=k+1 end end return k end
    check('an egg',eggs()==1) check('a lost egg comes again',eggs()==1) G.give('dragon_egg',1) check('one egg is enough',eggs()==0)
    C.state().dragon={kind='fire',stage=1,open=0,fed=1,tricks={}}
    -- A second egg stays asleep. A damaged save does no harm.
    G.give('dragon_egg',1) check('one dragon for one hero',not L.warm())
    h.longhunt.dragon='x' save() check('a damaged dragon',L.state()==nil or type(L.state())=='table')
    h.longhunt='x' save() check('a damaged hunt',type(C.state())=='table')
  end

  -- The Book of Deeds -------------------------------------------------------------------------------------------------------------------------------------------
  do
    new()
    local ids,have={},{}
    for _,p in ipairs(X.book) do check('one page '..p.id,not ids[p.id]) ids[p.id]=p end
    for _,id in ipairs{'lh_contents','mounts','armour','lh_dyes','sky','lh_rares','lh_great','lh_tales','lh_green','lh_hard','lh_far','lh_deep'} do check('the page '..id,ids[id] and #ids[id].rows>0) end
    check('a reward for each page',(function() for _,p in ipairs(X.book) do if p.id~='lh_contents' and not E.rewards[p.id] then return false end end return true end)())
    local where={}
    for _,k in ipairs{'lh_rares','lh_great','lh_green','lh_hard','lh_far','lh_deep'} do for _,r in ipairs(ids[k].rows) do check('one row for '..r.id,not where[r.id],where[r.id]) where[r.id]=k check('a text for '..r.id,type(r.text)=='string' and #r.text>4) check('a figure for '..r.id,G.look(r.look)) check('dark at the start '..r.id,not r.have(h)) end end
    check('the thirteen',#ids.lh_rares.rows==13)
    for _,q in ipairs(V.list) do check('a great foe in the book '..q.id,where[q.id]=='lh_great') end check('the ox in the book',where.thunder_ox=='lh_great')
    -- A hero has one dragon, so one row stands for the four kinds and the page can become full.
    local own,n for _,q in ipairs(ids.mounts.rows) do if q.id:find '^dragon_mount' then own,n=q,(n or 0)+1 end end
    check('one row for the dragon',own and n==1 and not own.have(h),n)
    for _,k in ipairs(L.kinds) do h.steeds['dragon_mount_'..k]={mob='dragon_mount_'..k,name='Brann'} check('the row shows the dragon of '..k,own.have(h) and X.mounts[own.mount].id=='dragon_mount_'..k and type(own.own(h))=='string') h.steeds['dragon_mount_'..k]=nil end
    -- A foe that the hero left in peace, and a lord of an old save, count too.
    h.flags.plains_met=true check('peace counts',not E.beaten 'centaur_chief'(h) and E.met 'centaur_bow'(h)) h.flags.plains_beat=true check('the duel counts',E.beaten 'centaur_chief'(h)) h.flags.plains_met,h.flags.plains_beat=nil,nil check('no peace yet',not E.beaten 'centaur_chief'(h))
    h.seals[X.creatures.the_stag.lord]=true check('a seal counts',E.beaten 'the_stag'(h)) h.seals[X.creatures.the_stag.lord]=nil
    h.flags.elves_k_troll=true check('an old victory counts',E.met 'troll'(h)) h.flags.elves_k_troll=nil
    -- Each thing counts one time.
    local before=E.count(ids.lh_green) G.give('dye_madder',1)
    local m=G.spawn('wolf',h.x+2,h.y,{}) beat(m) local one=E.count(ids.lh_green) m=G.spawn('wolf',h.x+2,h.y,{}) beat(m) check('a wolf counts once',one==before+1 and E.count(ids.lh_green)==one,before..' '..one)
    E.look() check('five shades of one pot',E.count(ids.lh_dyes)==5,E.count(ids.lh_dyes)) E.look() check('dyes count once',E.count(ids.lh_dyes)==5)
    save() check('the book stays in the save',E.count(ids.lh_green)==one and E.count(ids.lh_dyes)==5)
    -- A full page gives its reward one time.
    local s=C.state() for _,r in ipairs(ids.lh_rares.rows) do s.kills[r.id]=1 end
    check('a full page',E.check() and s.full.lh_rares and G.title()=='Master of the Long Hunt',G.title()) check('one time',not E.check() or not s.full.x)
    for _,r in ipairs(ids.lh_great.rows) do s.kills[r.id]=1 end E.check() check('a banner',s.trophies.own and s.trophies.own.banner_hunt)
    save() check('the title stays',G.title()=='Master of the Long Hunt')
  end

  -- Trophies --------------------------------------------------------------------------------------------------------------------------------------------------------
  do
    new() for plan,p in ipairs(X.houses) do local l=T.places(plan) check('places in the '..p.name,#l>=3,#l) end
    h.gold=5000
    check('no head without a victory',not T.buy 'head_old_bramble') C.state().kills.old_bramble=1 check('a head',T.buy 'head_old_bramble' and h.gold==4840,h.gold) check('one head',not T.buy 'head_old_bramble')
    C.state().dragon={kind='fire',stage=1,open=0,fed=1,tricks={}} check('a statue of the dragon',T.buy 'statue_whelp') C.state().dragon=nil
    local q={plan=2,x=100,y=100} T.set(q,1,'head_old_bramble') T.set(q,2,'statue_whelp') T.set(q,3,'head_old_bramble')
    local l=T.state().at['100,100'] check('one place for one head',l[1]=='' and l[3]=='head_old_bramble' and l[2]=='statue_whelp')
    save() l=T.state().at['100,100'] check('the walls stay in the save',l and l[3]=='head_old_bramble' and T.state().own.head_old_bramble)
    local atlas=require('atlas').data
    for _,t in ipairs(T.list) do check('a picture of '..t.id,atlas:find('@'..t.sprite..' ',1,true)) check('a name of '..t.id,#T.name(t.id)>5) if t.mob then check('a foe for '..t.id,X.creatures[t.mob]) end end
    for _,r in ipairs(R.list) do check('a trace of '..r.id,atlas:find('lh_trace_'..r.id..' ',1,true)) check('a flower for '..r.id,atlas:find('lh_after_'..W.rares[r.id].after..' ',1,true)) end
  end

  -- The daily hunt ---------------------------------------------------------------------------------------------------------------------------------------------------------
  do
    new() local kinds,total={},0
    for day=1,12 do G.clock=day*1440+600 for t=1,#P.towns do
      local l=M.jobs(t) local n,q=0 for _,j in ipairs(l) do if j.longhunt then n,q=n+1,j end end
      check('one hunt on a board',n==1,t..' '..n) kinds[q.mob]=true
      check('its place and price',q.x and q.n==1 and q.gold>=150 and q.text and #q.title<48,q.gold)
      check('the same offer',(function() for _,j in ipairs(M.jobs(t)) do if j==q then return true end end end)())
      if P.towns[t].name=='Rowanmere' then check('no great danger for a new hero',X.creatures[q.mob].hp<=700,q.mob) end
    end end
    local n=0 for _ in pairs(kinds) do n=n+1 end check('many foes',n>=8,n)
    new() G.clock=1440+600 local q for _,j in ipairs(M.jobs(1)) do if j.longhunt then q=j end end
    M.accept(q) check('the hero takes it',h.quests[#h.quests]==q)
    save() q=nil for _,j in ipairs(h.quests) do if j.longhunt then q=j end end check('the job stays in the save',q and q.x)
    -- A foe that fell without the job leaves the board.
    local other for _,j in ipairs(M.jobs(2)) do if j.longhunt then other=j end end h.bosses[other.mob]={n=1,back=h.play+3600} local now for _,j in ipairs(M.jobs(2)) do if j.longhunt then now=j end end check('another foe on the board',not now or now.mob~=other.mob)
    local again=0 G.jobs={} for _,j in ipairs(M.jobs(1)) do if j.longhunt then again=again+1 end end check('no second one on the same day',again==0)
    local m=G.spawn(q.mob,h.x+2,h.y,{trial=true}) m.hold=nil m.solid=true gear() beat(m) check('it counts',M.ready(q),q.have)
    local g=h.gold M.finish(q) check('it pays',h.gold>=g+q.gold)
  end

  -- Words ------------------------------------------------------------------------------------------------------------------------------------------------------------------------
  do
    new()
    local s=C.spot 'old_bramble' local tx,ty=W.beside(s) put(tx,ty+1) W.lookAgain()
    shown=nil W.look{of='old_bramble',what='trace'} check('a trace tells a story',shown and #shown.arg.text>=3 and C.state().heard.old_bramble==2)
    W.look{of='old_bramble',what='trace'} check('the second look tells the rule',C.state().heard.old_bramble==3 and shown.arg.text[2]==W.rares.old_bramble.story[3])
    for id in pairs(Q.posts) do shown=nil W.look{of=id,what='post'} check('a board '..id,shown and #shown.arg.text==3) end
    check('the crier knows a great foe',W.cry{name='A',npc={town=2}} and shown.arg.text[1]:find 'Copper Pass')
    local known=W.known() check('the list of the hunt',#known==4 and known[1].id=='old_bramble' and known[1].heard==3 and known[2].id=='old_scree',#known)
    local page=W.page() check('the journal',#page==3 and page[2][1]:find '0 of 13' and page[3][1]:find '4 creatures',#page)
    local names for _,p in ipairs(X.names) do if p.id=='longhunt' then names=p end end check('the Book of Names',#names.rows==17,#names.rows)
    for _,r in ipairs(names.rows) do check('a full row '..r.id,r.name and r.look and G.look(r.look) and r.sign and r.against and r.text) end
    -- The scene makes no tables, and it draws the trace.
    local n=0 local e={} local draw={temp=function() for k in pairs(e) do e[k]=nil end return e end,push=function() n=n+1 end,lamp=function() end,visible=function() return true end}
    package.loaded.render=package.loaded.render or {sprites=setmetatable({},{__index=function(_,k) return k end})}
    check('the scene',pcall(G.tell,'scene',{},draw))
    if package.loaded.render.sprites.lh_post then check('the trace is in the scene',n>=2,n) end
  end
end
