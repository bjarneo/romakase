-- The rules test of the Ashkai: the spear of the warning, each way to win and to lose trust, the warriors, the animals of the mire,
-- the hunt, the race, the feast, Taru, the items, the windows, and a save.
return function(kit)
  local G,M,X,D,P,World,check,run,clean=kit.G,kit.M,kit.X,kit.D,kit.P,kit.World,kit.check,kit.run,kit.clean
  local floor,abs,max,min,sqrt=math.floor,math.abs,math.max,math.min,math.sqrt
  local C,T,Q,War,B,goods,V,Mate,words=unpack((function() local l={} for i,n in ipairs{'core','trust','games','warriors','beasts','goods','village','mate','words'} do l[i]=require('more.reedfolk.'..n) end return l end)())
  local place=P.reedfolk
  local h
  local shown,open,sound=nil,G.open,G.sound
  local Specs=require 'synth'.specs
  G.open=function(name,a) shown={name=name,a=a} end
  G.sound=function(id) if not Specs[id] and id:sub(1,5)=='reed_' then error('no sound '..tostring(id)) end end
  local function rep(n) h.rep.reed=n end
  local function said(text) for _,q in ipairs(G.log) do if q[1]:find(text,1,true) then return true end end return false end
  local function go(x,y) local a,b=G.place(x,y,.28) G.travel(a,b,true) G.spawnT=1e9 end
  local seed=tonumber(os.getenv 'REED_SEED')
  local function start(n,x,y) kit.new() if seed then seed=seed+1 math.randomseed(seed) end h=kit.hero() h.rep=h.rep or {} rep(n or 0) go(x or place.fire[1]-9,y or place.fire[2]+1) clean() G.log={} shown=nil T.news=nil for i=2,5 do C.set('level'..i,true) end return h end
  local function tough() for k in pairs(h.skills) do h.skills[k]=90 end h.base.might,h.base.grace,h.base.wit=90,90,90 G.recalc() h.hp,h.stam=h.max,h.maxStam end
  local function foe(id,dx,dy,o) local x,y=G.place(h.x+dx,h.y+dy) local m=G.spawn(id,x,y,o) m.hx,m.hy=m.x,m.y return m end
  local function nextDay() G.clock=G.clock+G.DAY end
  local function hour(n) local Sky=require 'sky' for k=0,95 do local t=floor(G.clock/G.DAY)*G.DAY+k*15 if abs(Sky.solar(t)-n)<.3 then G.clock=t return end end end
  local function until_(sec,fn) for _=1,sec*30 do G.update(1/30,0,0) M.update(1/30) if fn() then return true end end return false end
  -- The stick gives a direction on the screen. This takes a direction on the ground.
  local function steer(dx,dy) G.update(1/30,(dx-dy)*.7071,(dx+dy)*.7071) M.update(1/30) end
  local function person(name) for _,m in ipairs(G.mobs) do if m.npc and m.npc.name==name then return m end end end
  local function people() G.live={} G.mobs={} G.populate(true) G.spawnT=1e9 for i=#G.mobs,1,-1 do if not G.mobs[i].npc then G.drop(G.mobs[i]) table.remove(G.mobs,i) end end end

  -- Names and words -----------------------------------------------------------------------------
  do
    local bad={'tribal','savage','primitive','native','god','shaman','spirit','witch'}
    local function scan(v,where,seen)
      if type(v)=='string' then local s=v:lower() for _,w in ipairs(bad) do check('no word '..w..' in '..where,not s:find('%f[%a]'..w..'%f[%A]'),v) end
      elseif type(v)=='table' and not seen[v] then seen[v]=true for _,q in pairs(v) do scan(q,where,seen) end end
    end
    scan(words,'the talk',{}) scan(T.words,'the calls',{}) scan(Q.hunts,'the hunts',{}) scan(goods.paints,'the paints',{})
    for _,id in ipairs{'reed_spear','blowpipe','sleep_dart','hunting_spear','throw_rope','lizard_shield','heron_mask','antler_mask','lizard_mask','kin_mask','paint_white','paint_ochre','paint_blue','reed_stew','frog_leg','croc_hide','croc_tooth','heron_plume','firefly_jar','reed_drum'} do
      local d=X.items[id] check('the item '..id,d and d.name and d.text and #d.text>8) scan(d.text,'the items',{})
    end
  end
  local folk={}
  for _,p in ipairs(P.people) do if p.role:sub(1,7)=='ashkai_' then folk[p.name]=p end end
  local n=0 for name in pairs(folk) do n=n+1 check(name..' has words',words.topics[name] and #words.topics[name]>0 and words.hello[name] and words.hello[name][C.KIN]) end
  check('eleven people live in the village',n==11,n)
  check('hunts, race and banks',#place.hunts==3 and #place.race==16 and #place.banks>=6 and #place.herons>=5)
  for _,q in ipairs(place.hunts) do for i,s in ipairs(q.signs) do check('sign '..i..' of the hunt '..q.key,World.free(s[1],s[2])) end end
  -- Each lair is on the way of a hero on foot. The old crocodile lies in the water, and its bank is close.
  for _,q in ipairs(place.hunts) do
    local s=q.signs[3] local far=99
    local seen,l,k={[floor(s[2])*D.W+floor(s[1])]=true},{{floor(s[1]),floor(s[2])}},1
    while l[k] and k<4000 do local a=l[k] k=k+1 far=min(far,sqrt((a[1]+.5-q.x)^2+(a[2]+.5-q.y)^2)) for _,d in ipairs{{1,0},{-1,0},{0,1},{0,-1}} do local u,v=a[1]+d[1],a[2]+d[2] if not seen[v*D.W+u] and World.free(u,v) then seen[v*D.W+u]=true l[#l+1]={u,v} end end end
    check('the way to the lair of '..q.key,far<(q.key=='croc' and 4 or 2),far)
  end
  -- The whole way between two gates is open, two tiles to each side. A fence of the pen can close one side.
  for k,g in ipairs(place.race) do
    check('gate '..k..' is open',B.passable(g[1],g[2]))
    local b=place.race[k%#place.race+1]
    local dx,dy=b[1]-g[1],b[2]-g[2] local l=sqrt(dx*dx+dy*dy) dx,dy=dx/l,dy/l
    for s=0,l,.25 do local open=0 for o=-2,2 do if B.passable(g[1]+dx*s-dy*o,g[2]+dy*s+dx*o) then open=open+1 end end check('the way after gate '..k,open>=3 and B.passable(g[1]+dx*s,g[2]+dy*s),('%.1f of %.1f, %d open'):format(s,l,open)) end
  end

  -- The sign ----------------------------------------------------------------------------------------
  start(0) check('a new hero is a stranger',T.level()==C.STRANGER and T.state()=='stranger')
  T.quiet(0)
  local m=foe('ashkai_hunter',6.5,0) h.sneak=nil
  check('no warrior attacks at once',not G.hostile(m,h))
  check('a spear lands first',until_(3,function() return T.warn end) and not m.target and h.hp==h.max)
  local w=T.warn
  check('the spear lands between them',w and sqrt((w.x-h.x)^2+(w.y-h.y)^2)<3 and (w.x-m.x)^2+(w.y-m.y)^2<(h.x-m.x)^2+(h.y-m.y)^2)
  run(1) check('they only look while they wait',T.warn and h.hp==h.max and not m.target)
  check('the player reads what to do',said 'spear lands')
  check('answers: weapon and back',(function() local l={} for _,q in ipairs(T.answers()) do l[q.id]=true end return l.weapon and l.back end)())
  run(T.WAIT+1) check('no answer ends in a fight',T.anger>G.time and T.state()=='angry')
  run(.5) check('a warrior in anger fights the hero',G.hostile(m,h) and m.side=='calm' and m.angry==h)
  check('the hero can hit him',G.aim(20,true)==m)
  -- Four answers.
  for _,kind in ipairs{'weapon','food','mask','paint','back'} do
    start(0) G.add(G.item('meat',2)) if kind=='mask' then G.add(G.item('heron_mask')) end
    T.quiet(0) m=foe('ashkai_hunter',6.5,0) until_(3,function() return T.warn and T.warn.landed end)
    check('a warning for '..kind,T.warn)
    if kind=='mask' then h.gear.head=G.item('heron_mask') G.recalc() elseif kind=='paint' then C.set('paint',1) C.set('paint_end',G.clock+900) G.recalc() end
    local row for _,q in ipairs(T.answers()) do if q.id==kind then row=q end end
    check('the answer '..kind,row)
    local meat=G.count 'meat'
    T.answer(row)
    if kind=='back' then
      check('the hero has time to leave',T.warn) h.x=h.x-6 run(.3) check('they let him go',not T.warn and T.anger<=G.time and T.rep()==0)
    else
      check(kind..' ends the warning',not T.warn and T.state()=='truce') check(kind..' wins trust',T.rep()>=9,T.rep())
      run(6) check('peace after '..kind,h.hp==h.max and not m.target and T.anger<=G.time)
      if kind=='food' then check('they take one piece of food',G.count 'meat'==meat-1) end
      if kind=='weapon' then
        check('the weapon lies on the ground',not h.gear.weapon and h.reed.weapon) local it=h.reed.weapon
        T.pick() check('the hero takes his weapon back',h.gear.weapon==it and not h.reed.weapon)
      end
    end
  end
  start(0) T.quiet(0) m=foe('ashkai_hunter',6.5,0) until_(3,function() return T.warn and T.warn.landed end) G.tell('swing',X.items.broadsword) check('a raised weapon ends the talk',T.anger>G.time)
  start(0) T.quiet(0) m=foe('ashkai_hunter',6.5,0) until_(3,function() return T.warn and T.warn.landed end) h.x,h.y=m.x-1.5,m.y run(.4) check('the first moment behind the spear is a warning',T.warn and T.anger<=G.time) run(1.2) check('a step past the spear ends the talk',T.anger>G.time)
  -- A hero who runs, on foot or on a horse, stops at the spear and has time for an answer.
  for _,ride in ipairs{false,'horse'} do
    start(0) T.quiet(0) m=foe('ashkai_hunter',9,0) if ride then h.mount=1 end
    local late=0
    for _=1,150 do local w=T.warn if w and w.landed then late=late+1 end if late>8 then break end local dx,dy=m.x-h.x,m.y-h.y local l=sqrt(dx*dx+dy*dy) steer(dx/l,dy/l) end
    for _=1,20 do steer(0,0) end
    check('time for an answer '..(ride or 'on foot'),T.warn and T.warn.landed and T.anger<=G.time) G.focusT=0 run(.1) check('the answer has a button '..(ride or 'on foot'),G.focus and G.focus.label=='Answer',G.focus and G.focus.label)
    for _,q in ipairs(T.answers()) do if q.id=='weapon' then T.answer(q) end end check('the hero stands on the ground '..(ride or 'on foot'),not h.mount and T.state()=='truce' and h.reed.weapon,tostring(h.mount)..' '..T.state()..' '..tostring(h.reed)..' '..#T.answers())
  end
  -- Two weapons one after the other: none of them gets lost.
  start(0) local first,second=h.gear.weapon,G.item('spear') T.lay() h.gear.weapon=second T.lay() local kept=false for _,q in ipairs(h.pack) do kept=kept or q==first end check('the first weapon is in the pack',kept and h.reed.weapon==second)
  -- The peace of a day goes on after midnight for a hero who is still in the village, and it ends for one who left.
  start(0,place.fire[1]-3,place.fire[2]+2) C.mark 'truce' C.set('truce_kind',2) run(1) nextDay() run(1) check('peace after midnight',T.state()=='truce') go(620,352) run(1) nextDay() go(place.fire[1]-3,place.fire[2]+2) T.quiet(1e9) run(1) check('a new day asks again',T.state()=='stranger')
  -- The mask and the paint speak before the spear.
  start(0) h.gear.head=G.item('lizard_mask') G.recalc() T.quiet(0) m=foe('ashkai_hunter',6,0) run(2) check('a mask is a word',T.state()=='truce' and not T.warn and T.rep()>0)
  -- A child brings the weapon back.
  start(0) T.lay() check('the weapon lies there',h.reed.weapon) go(660,352) run(1.5) check('the weapon comes back',h.gear.weapon and not h.reed.weapon)
  -- The end of a fight.
  start(0) m=foe('ashkai_hunter',6.5,0) T.attack() h.x=h.x-60 run(30) check('the fight ends far away',T.anger<=G.time)

  -- Trust up and down ---------------------------------------------------------------------------------
  start(30) m=foe('ashkai_hunter',4,0) run(1) check('a guest walks free',not T.warn and T.anger<=G.time and not G.hostile(m,h) and m.side=='ally')
  T.offend(m) check('a blow lowers trust',T.rep()<30,T.rep()) T.offend(m) T.offend(m) check('three blows end the peace',T.anger>G.time)
  start(30) m=foe('ashkai_hunter',2,0) T.attack() run(.3) m.hp=1 G.hurt(m,50,h,{skill='blades'}) check('a dead warrior costs much trust',T.rep()<=12 and m.dead,T.rep())
  start(0) m=foe('ashkai_hunter',5,0) local c=foe('crocodile',4,2) c.target=m c.lastTarget=m c.croc='land' c.crocT=9 c.meek=nil G.hurt(c,1e4,h,{}) check('help against a crocodile',c.dead and T.rep()>=12,T.rep()) check('and it makes peace',T.state()=='truce')
  start(0) m=foe('ashkai_hunter',5,0) c=foe('orc',4,2) c.target=m run(.05) c.target=h G.hurt(c,1e4,h,{}) check('help against an orc',c.dead and T.rep()>=4,T.rep())
  start(0) c=foe('orc',4,2) G.hurt(c,1e4,h,{}) check('nobody saw it',T.rep()==0)
  start(-70) m=foe('ashkai_hunter',6.5,0) T.quiet(0) run(2) check('a foe gets no sign',T.anger>G.time and not T.warn)
  start(0) check('the limits of trust',G.addRep('reed',1e4)==100 and G.addRep('reed',-1e4)==-200)
  check('one time in a day',T.gain('sweet',3,nil,1)==3 and T.gain('sweet',3,nil,1)==0) nextDay() check('and again tomorrow',T.gain('sweet',3,nil,1)==3)
  start(0) for i=2,5 do C.set('level'..i,nil) end G.addRep('reed',25) run(4) check('the news of a level',shown and shown.name=='say') shown=nil G.addRep('reed',-10) G.addRep('reed',10) run(4) check('one time only',not shown)

  -- They fight others on their own ----------------------------------------------------------------------------
  start(30) m=foe('ashkai_hunter',5,0) c=foe('orc',9,0) check('hunters and orcs are foes',G.hostile(m,c) and G.hostile(c,m)) check('a hunter attacks an orc',until_(12,function() return c.hp<c.max end))
  start(30) m=foe('ashkai_scout',5,0) c=foe('pirate_deckhand',9,0) check('a scout attacks a pirate',until_(12,function() return c.hp<c.max or (c.darts or 0)>0 end))

  -- The warriors --------------------------------------------------------------------------------------------------
  start(0) tough() T.attack() m=foe('ashkai_hunter',5,0) m.target=h run(.2) m.ability,m.deed,m.waits=1e9,nil,nil G.startDeed(m,War.throwrow,h,5) run(War.throwrow.time+.15)
  check('the huntress has the same deeds',X.creatures.ashkai_huntress.deeds==War.hunts and G.look('ashkai_huntress_bare')) check('the spear leaves the hand',m.reedspear and m.look==G.look('ashkai_hunter_bare')) check('no second throw without a spear',not War.throwrow.can(m))
  check('it comes back',until_(4,function() return not m.reedspear end) and m.look==G.look('ashkai_hunter'))
  start(0) tough() War.dart(h) check('the first dart makes slow',(h.slow or 0)>1 and (h.stun or 0)<=0) War.dart(h) check('the second dart brings sleep',(h.stun or 0)>1) G.hurt(h,3,foe('rat',1,0),{pure=true}) check('pain wakes the hero',h.stun<.3)
  start(0) h.roll=.3 War.dart(h) check('a roll escapes the dart',(h.slow or 0)<=0)
  start(30) m=foe('ashkai_singer_mob',4,0) c=foe('ashkai_hunter',6,0) c.hp=20 local speed=c.def.speed War.sing(m) run(1.2) check('a song heals and gives speed',c.hp>20 and c.def.speed>speed*1.2,c.hp)
  G.hurt(m,2,foe('rat',4,1),{}) check('a blow breaks the song',not m.song and (m.stun or 0)>0) run(2.5) check('and its strength ends',c.def.speed==speed)
  start(30) m=foe('ashkai_singer_mob',4,0) War.sing(m) run(9) check('a song has an end',not m.song and #War.songs==0)
  start(0) tough() T.attack() m=foe('ashkai_rider_mob',4,0) run(.1)
  h.pack[#h.pack+1]=G.item('throw_rope') G.target=m goods.loop(h,m) check('the rope pulls the rider down',until_(2,function() return m.dead end))
  local foot,liz for _,q in ipairs(G.mobs) do if q.mob=='ashkai_rider_foot_mob' then foot=q elseif q.mob=='ridge_lizard' then liz=q end end
  check('a rider on foot and a free lizard',foot and liz and liz.free and liz.yield)
  check('the lizard accepts the hero',G.tameLabel(liz)=='Take the reins')
  G.adopt(liz) check('a steed of his own',h.steeds.ridge_lizard)
  local steed=X.mounts[X.creatures.ridge_lizard.ride]
  check('the row of the mount',steed.speed==1.58 and steed.id=='ridge_lizard')

  -- The swamp ---------------------------------------------------------------------------------------------------------
  do
    start(30) T.quiet(1e9)
    local x,y
    for r=16,26 do for a=0,63 do local u,v=floor(place.village[1]+r*math.cos(a/10))+.5,floor(place.village[2]+r*math.sin(a/10))+.5
      if not x and World.terrain[World.at(u,v)]==D.t.murk then
        -- The water around the post is open, so the check does not depend on the other things of the map.
        local open=true for k=0,6 do for l=-2,2 do open=open and B.passable(u+k,v+l) end end
        if open then x,y=u,v end
      end end end
    check('a place in the swamp',x)
    h.steeds.ridge_lizard={mob='ridge_lizard'} h.mount,h.mountPet=steed.index,h.steeds.ridge_lizard h.x,h.y=x,y h.z=World.z(x,y)
    local x0=h.x run(.6,1,0) check('a rider crosses the swamp',h.x>x0+1.5 and not h.boat,h.x-x0)
    -- A post in the water does not stop a rider who holds the stick straight ahead.
    local i=World.at(x+3,y) local old,name=World.block[i],nil World.block[i]=1 h.x,h.y=x,y h.vx,h.vy=0,0 for _=1,60 do steer(1,0) end check('the lizard goes around a post',h.x>x+4,h.x-x) World.block[i]=old
    h.x,h.y=x,y check('nobody gets off in the swamp',steed.button(h)==true) check('no throw in the swamp',G.throwRider(1,0)==false and h.mount)
    local s={hero={mount=h.mount,x=h.x,y=h.y}} G.tell('save',s,h) check('a save puts him on land',World.free(s.hero.x,s.hero.y))
    h.mount,h.mountPet=nil,nil
    -- Land is faster than on foot, and mud costs nothing.
    check('mud does not slow it',G.ridePace(h,steed,1,0)==1.58)
  end

  -- The animals ------------------------------------------------------------------------------------------------------------
  do
    local b=place.banks[1]
    local sx,sy
    local best=1e9
    for v=-6,6 do for u=-6,6 do local x,y=floor(b[1])+u+.5,floor(b[2])+v+.5 local d=u*u+v*v if d>2 and d<best and World.clear(x,y,.28) then best,sx,sy=d,x,y end end end
    check('a bank beside the pool',sx)
    start(0,sx,sy) tough() h.hp=h.max
    h.x,h.y=sx+0,sy c=G.spawn('crocodile',b[1],b[2]) c.hx,c.hy=b[1],b[2]
    run(.2) check('it waits below the water',c.croc=='lurk' and not G.hostile(c,h) and c.hold=='lurk') check('no blade finds it',G.aim(9)~=c)
    check('a mark shows its jump',until_(12,function() return c.deed and c.deed.row.id=='jump' and #c.deed.marks>0 end))
    check('the mark gives time',c.deed.time>=1.2)
    check('it lands with an open side',until_(3,function() return (c.openT or 0)>G.time end)) local hp=c.hp c.def.ar=0 G.hurt(c,10,h,{pure=true}) check('the soft side counts double',hp-c.hp>=19,hp-c.hp)
    h.x,h.y=sx+60,sy check('it goes back to the water',until_(40,function() return c.croc=='lurk' or c.gone end))
    start(0,sx,sy) c=G.spawn('crocodile',b[1],b[2]) run(.2) h.gear.head=G.item('heron_mask') G.recalc() run(.3) check('the mask of the heron shows it',c.dead or c.reedshown or c.deed)
    start(0,sx,sy) h.sneak=true c=G.spawn('crocodile',b[1],b[2]) run(.1) goods.beat(h) check('the drum calls it',(c.reedshownT or 0)>G.time)
    start(0,sx,sy) c=G.spawn('crocodile',b[1],b[2]) run(.1) c.meek=nil G.hurt(c,1e4,h,{}) local body=G.bodies[#G.bodies] check('its body reaches the shore',body and World.free(body.x,body.y))
  end
  start(0) tough() m=foe('giant_frog',4.5,0) m.ability=1e9 local row for _,q in ipairs(m.def.deeds) do if q.id=='tongue' then row=q end end m.x,m.y=h.x+4.5,h.y G.startDeed(m,row,h,4.5) local d0=G.dist(m,h) run(1.6) check('the tongue pulls the hero',G.dist(m,h)<d0-1.2,G.dist(m,h))
  start(0) m=foe('marsh_heron',8,0) run(.3) check('a heron stands',not m.reedaway) h.x=m.x-2.5 run(.2) check('it flies from the hero',m.reedaway) run(3) check('and it is gone',m.dead or m.gone)
  start(0) m=foe('marsh_heron',5,0) c=foe('crocodile',8,0) B.warn(c) check('a crocodile makes it fly',m.reedaway)

  -- The village -------------------------------------------------------------------------------------------------------------------
  start(0) people() run(.2) m=person 'Mesha' check('Mesha is here',m) M.do_.talk({mob=m}) check('no word for a stranger',not shown)
  for _,lv in ipairs{25,55,85} do
    start(lv) people() hour(12) run(.2)
    for name in pairs(folk) do m=person(name) check(name..' is here',m) shown=nil M.do_.talk({mob=m}) check(name..' talks to a guest',shown and shown.name=='reedtalk') for _,r in ipairs(V.actions(m)) do check('a note for '..r.text,r.note and (r.fn or r.why)) end end
    check('the bed at '..lv,V.sleepOk{tx=place.beds[1]+1,ty=place.beds[2]+1}==(lv>=50))
  end
  check('another bed is free',V.sleepOk{tx=5,ty=5}==nil)
  -- A guest crosses the village, and nobody stops him.
  start(30) G.live={} G.populate(true) T.quiet(0) local way=C.way(place.gate[1],place.gate[2],place.penGate[1],place.penGate[2]) check('a way through the village',way and #way>10)
  for _,p in ipairs(way) do h.x,h.y=p[1],p[2] run(.1) check('nobody attacks a guest',not T.warn and T.anger<=G.time and h.hp==h.max) end
  start(55) people() hour(12) for _=1,40 do run(1) end check('the people live',person 'Dorro') hour(20.5) run(4) local n1=0 for _,q in ipairs(G.mobs) do if q.reedseat=='ring' then n1=n1+1 end end check('people dance in the evening',n1>=3,n1)
  hour(1) run(20) check('people rest at night',person 'Tavren'.reedrest)
  start(-100) check('the lowest level',T.level()==C.FOE)
  -- The button at the story wall, and each button in its window.
  start(30,place.wall[1],place.wall[2]+.5) h.fx,h.fy=0,-1 shown=nil G.focusT=0 run(.1) check('the story wall has a button',G.focus and G.focus.label=='Look at the story wall',G.focus and G.focus.label) h.cool=0 M.act() check('it opens',shown and shown.name=='reedwall')
  -- Prices.
  local spear=G.item('reed_spear') start(25) C.dealer=true local p1=M.price(spear) rep(55) local p2=M.price(spear) rep(85) local p3=M.price(spear) h.worn.deal=20 h.honour=1000 check('no money from nothing',M.price(spear)>=M.price(spear,true)) C.dealer=nil check('friends pay less',p1>p2 and p2>p3)
  for _,r in ipairs{'ashkai_huntmaster','ashkai_carver','ashkai_cook'} do for _,id in ipairs(X.shops[r].sell) do check(r..' sells '..id,X.items[id]) end end

  -- The hunt ------------------------------------------------------------------------------------------------------------------------
  for i,k in ipairs(Q.order) do
    start(55) tough()
    for _=1,3 do if Q.today()~=k then nextDay() end end
    check('the hunt of the day '..k,Q.today()==k)
    Q.startHunt() check('two hunters go along',#Q.party()==2 and Q.party()[1].follow)
    for s=1,3 do local p=Q.place().signs[s] go(p[1],p[2]) for _,b in ipairs(Q.party()) do b.x,b.y=h.x,h.y end G.focusT=0 run(.1) check('the sign comes before a talk',G.focus and G.focus.label=='Read the sign',G.focus and G.focus.label) local _,at=Q.hunt() check('sign '..s,at==s) Q.readSign() end
    local q=Q.place() go(q.x+6,q.y) run(.3) check('the beasts of '..k,#Q.beasts()>0)
    for _,b in ipairs(Q.beasts()) do b.meek=nil G.hurt(b,1e5,h,{pure=true}) end run(.3)
    local _,at=Q.hunt() check('the hunt is over',at==5,at)
    if k=='croc' then for _,b in ipairs(Q.party()) do check('the hunters go along',b.follow) end end
    local r0=T.rep() people() Q.claim(person 'Tavren' or {name='Tavren'}) check('trust and meat',T.rep()>r0 and Q.pot()>0 and C.flag 'hunts'==1)
    check('a gift',G.count 'reed_spear'==1) check('one hunt in a day',C.today 'hunted')
  end

  start(55) tough() Q.startHunt() T.attack() run(.2) check('no hunt with a foe',not Q.hunt() and #Q.party()==0)

  -- The feast -----------------------------------------------------------------------------------------------------------------------------
  start(55) people() hour(12) G.add(G.item('roast',8)) local pot=0 local post=foe('ashkai_hunter',-4,0) local px,py=post.x,post.y
  while Q.pot()<Q.FULL and pot<20 do for _,it in ipairs(h.pack) do if it.id=='roast' then Q.give(it) break end end pot=pot+1 end
  check('the pot is full',Q.pot()==Q.FULL and World.name(place.pot[2]*D.W+place.pot[1])=='feastpot_full') check('it is time to eat',Q.canFeast())
  Q.startFeast() check('guests come',#Q.feast.guests>=8,#Q.feast.guests) go(place.fire[1]+1,place.fire[2]+4)
  h.hp=20 for _=1,Q.LONG+2 do run(.5) if Q.feast then Q.dance() end run(.5) end
  run(20) check('a warrior goes back to his post',post.gone or (post.hx-px)^2+(post.hy-py)^2<2)
  check('the feast ends and heals',not Q.feast and h.hp>=h.max-1 and h.boost and Q.pot()==0) check('one feast in a day',not Q.canFeast())

  -- The race -----------------------------------------------------------------------------------------------------------------------------------
  do
    start(30) hour(12) Q.startRace() check('a race has two riders',Q.race and #Q.race.riders==2 and h.mount==steed.index) local x0=h.x run(1,1,0) check('nobody starts early',abs(h.x-x0)<.5) run(2.6)
    -- The test rides along the gates like a player who holds the stick to the next post.
    local limit=0
    while Q.race and limit<200*30 do
      local g=Q.gateAt(Q.race.gate) local dx,dy=g[1]-h.x,g[2]-h.y local l=max(.01,sqrt(dx*dx+dy*dy))
      if limit%40==0 then G.gallop() end
      steer(dx/l,dy/l) limit=limit+1
      if limit==300 then check('nobody attacks a rider in the race',h.meek and Q.race.gate>3) end
    end
    check('the race has an end',not Q.race and C.flag 'races'==1,limit) check('a time',C.flag 'best' and C.flag 'best'>20,C.flag 'best')
    check('a good rider wins',C.flag 'won'==1) check('the peace of the race ends',not h.meek) check('the lent lizard goes home',not h.mount and World.free(h.x,h.y))
    -- An arch in the middle of the race, on a lent lizard and on a horse of his own.
    for _,to in ipairs{{300,300},{P.caves and P.caves[1] and P.caves[1].x or 40,(P.caves and P.caves[1] and P.caves[1].y) or 800}} do
      start(30) Q.startRace() run(4) G.travel(to[1],to[2],true) run(.2) local x,y=h.x,h.y run(1) check('a journey ends the race',not Q.race and not h.mount and not h.meek and (h.x-x)^2+(h.y-y)^2<4)
    end
    start(30) h.mount=1 Q.startRace() check('the race lends a lizard to a rider',h.mount==steed.index and Q.race.lent) run(4) Q.endRace(2) check('and takes it back',not h.mount)
    start(30) Q.startRace() run(4) G.throwRider(1,0,true) h.mount=nil run(8) check('a fall ends the race',not Q.race and not h.meek)
  end

  for id,c in pairs(X.creatures) do if c.greets then check('the words for '..id..' are a list',type(c.greets)=='table' and #c.greets>0) end end

  -- Kin and Taru --------------------------------------------------------------------------------------------------------------------------------------
  start(85) people() m=person 'Maruk' local act for _,r in ipairs(V.actions(m)) do if r.text=='Become kin' then act=r end end check('Maruk calls the kin',act and act.fn)
  act.fn() check('the words of Maruk',shown and shown.a.done) shown.a.done() check('a mask, a name and a friend',G.count 'kin_mask'==1 and V.name() and Mate.state()==1)
  run(3) local t=Mate.body() check('Taru walks along',t and t.follow and t.side=='ally')
  t.x,t.y=h.x+.3,h.y for _=1,20 do steer(1,0) end check('the hero walks against her',Mate.body())
  h.x,h.y=G.place(h.x+30,h.y-0) run(4) check('she follows',Mate.body() and G.dist(Mate.body(),h)<14)
  go(place.fire[1]-9,place.fire[2]+1) clean() run(2) t=Mate.body() check('she comes back',t) c=foe('orc',4,0) check('she fights',until_(12,function() return c.hp<c.max end))
  t.def.ar=0 G.hurt(t,1e5,c,{pure=true}) check('she does not die',not t.dead and t.downT and t.hold=='kneel') check('nobody hits her now',not G.hostile(c,t)) c.dead=true run(10) check('she stands up',not t.downT and t.hp>t.max*.4)
  check('the hero cannot hurt her',(function() local a=t.hp G.hurt(t,50,h,{}) return t.hp==a end)())
  do -- A door: she stands in it, and the hero walks through.
    local b for _,r in ipairs(P.buildings) do if r.x0==place.beds[1] and r.y0==place.beds[2] then b=r end end check('the guest hut',b)
    clean() run(2) t=Mate.body()
    local dx,dy=b.ox-b.dx,b.oy-b.dy
    h.x,h.y=b.ox+dx*.6+.5,b.oy+dy*.6+.5 t.x,t.y=b.dx+.5,b.dy+.5
    for _=1,60 do steer(-dx,-dy) end
    check('she does not close a door',World.build[World.at(h.x,h.y)]>0 and (h.x-b.ox-.5)*-dx+(h.y-b.oy-.5)*-dy>1.2,h.x..','..h.y)
  end
  do -- On a ship, in a cave, and when no list holds her any more.
    local S=require 'ship'
    local function mates() local n=0 for _,q in ipairs(G.mobs) do if q.mob=='ashkai_mate' and not q.dead then n=n+1 end end return n end
    go(place.fire[1]-9,place.fire[2]+1) clean() run(2) t=Mate.body()
    S.clear() h.boat=true h.x,h.y=396,470 local s=S.new('own',h.x,h.y,{a=0,mine=true}) h.boat=nil S.aboard(s,h,.1,.9) S.fetch(s,true) run(3)
    check('she comes on board',t.ship==s and Mate.body()==t and mates()==1,mates())
    S.clear() h.ship=nil go(place.fire[1]-9,place.fire[2]+1) run(5) check('she is there after the ship',Mate.body() and G.dist(Mate.body(),h)<14 and mates()==1,mates())
    t=Mate.body() for i,q in ipairs(G.mobs) do if q==t then table.remove(G.mobs,i) break end end run(5) check('she comes back from nowhere',Mate.body() and Mate.body()~=t and mates()==1,mates())
    local l=P.dungeons[1].levels[1] G.travel(l.ux+1,l.uy+1,true) run(4) check('she follows into a cave',h.y>=D.LAND and Mate.body() and G.dist(Mate.body(),h)<14 and mates()==1,mates()) clean()
    go(place.fire[1]-9,place.fire[2]+1) clean() run(3)
  end
  Mate.wait() run(2) check('she waits',Mate.state()==2 and not Mate.body())

  -- The items -----------------------------------------------------------------------------------------------------------------------------------------------
  start(0) tough() G.add(G.item('hunting_spear',2)) c=foe('orc',5,0) c.stun=9 c.def=setmetatable({ar=0},{__index=c.def}) G.target=c check('a spear flies',X.items.hunting_spear.use(nil,h) and G.count 'hunting_spear'==1) run(.8) check('it hits',c.hp<c.max)
  c.dead=true run(1) local s for _,q in ipairs(goods.spears) do s=q end check('it stands in the ground',s and s.stuck) h.x,h.y=s.x,s.y run(.5) check('the hero takes it back',G.count 'hunting_spear'==2)
  start(0) tough() c=foe('orc',5,0) c.target=h c.moving=.2 goods.loop(h,c) check('the rope holds a runner',until_(2,function() return (c.root or 0)>0 end)) run(.1) check('one rope each 5 seconds',X.items.throw_rope.use(nil,h) and X.items.throw_rope.use(nil,h)==false)
  start(0) c=foe('orc',5,0) goods.sleep(c,3) check('a sleeper',c.stun>2) h.stat.might=1 local hp=c.hp G.hurt(c,5,h,{skill='blades'}) check('a blow wakes it and hurts more',c.stun<.5 and hp-c.hp>8)
  start(0) h.gear.weapon=G.item('blowpipe') h.gear.shield=nil G.recalc() G.add(G.item('sleep_dart',20)) h.skills.archery=100 c=foe('orc',5,0) c.stun,G.target=9,c c.slow=0 check('a dart makes slow',until_(6,function() G.target=c c.stun=max(c.stun,.2) if h.cool<=0 then G.attack() end return (c.slow or 0)>1 end)) check('the darts get fewer',G.count 'sleep_dart'<20)
  for i,q in ipairs(goods.paints) do start(0) local a,b=h.sum.crit or 0,h.worn.hide or 0 goods.wear(q) check('the paint '..q.name,goods.paint()==q and ((h.sum.crit or 0)>a or (h.worn.hide or 0)>b or (h.worn.breath or 0)>0)) nextDay() run(.2) check('it goes after a day',not goods.paint() and (h.sum.crit or 0)==a) end
  start(0) h.gear.head=G.item('antler_mask') G.recalc() h.hp=20 G.quiet=0 h.fed=0 local before=h.hp run(4) check('the mask of the singer heals',h.hp>before+3,h.hp) 
  start(0) h.gear.head=G.item('lizard_mask') G.recalc() c=foe('orc',1.5,0) c.stun=.1 h.roll,h.rollX,h.rollY=.1,1,0 G.update(1/30,0,0) h.roll,h.rollX=0,nil G.update(1/30,0,0) check('the mask of the rider shakes the ground',(c.slow or 0)>1)

  -- A save -------------------------------------------------------------------------------------------------------------------------------------------------------
  start(85) C.set('kin',true) C.set('name',2) C.set('pot',7) C.set('mate',1) T.lay() local kept=h.reed.weapon.id
  local text=M.pack() h.rep.reed=0 h.flags={} h.reed=nil
  M.unpack(assert(M.parse(text))) h=G.hero
  check('trust, name, pot and weapon stay',T.rep()==85 and C.flag 'kin' and V.name()=='Loud Bank' and Q.pot()==7 and h.reed and h.reed.weapon and h.reed.weapon.id==kept) run(4) check('Taru is there after a load',Mate.body())
  local bad=M.parse(text) bad.hero.rep.reed='x' bad.hero.flags.reedfolk_pot='x' bad.hero.flags.reedfolk_paint=9 bad.hero.flags.reedfolk_paint_end='x' bad.hero.reed='x' M.unpack(bad) h=G.hero run(1) check('a damaged save',T.rep()==0 and Q.pot()==0 and h.reed==nil)
  local old=M.parse(text) old.hero.rep=nil old.hero.reed=nil for k in pairs(old.hero.flags) do if k:sub(1,9)=='reedfolk_' then old.hero.flags[k]=nil end end M.unpack(old) h=G.hero run(1) check('a save from before this part',T.rep()==0 and T.level()==C.STRANGER)
  G.open,G.sound=open,sound
end
