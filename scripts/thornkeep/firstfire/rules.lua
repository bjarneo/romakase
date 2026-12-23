-- The tests of The First Fire: the stair and its stone, each rule of the six levels, the court, each phase of the fight with Surtar, the way
-- up, and the town after it.
return function(kit)
  local G,M,X,D,P,World,check,run,clean=kit.G,kit.M,kit.X,kit.D,kit.P,kit.World,kit.check,kit.run,kit.clean
  local floor,min,max,abs,sqrt,sin,cos,pi,rnd=math.floor,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.pi,math.random
  local Pack=require 'more.firstfire'
  local R=Pack.rules
  local C,W,K,S,A,N=R.core,R.works,R.court,R.surtar,R.saddle,R.dawn
  local Words=require 'more.firstfire.words'
  local q=P.firstfire
  local step=1/30
  local h
  local opened,arg
  local open=G.open
  G.open=function(name,a) opened,arg=name,a end
  local function new() h=kit.new() kit.strong() h.max,h.hp=1e5,1e5 opened=nil return h end
  local function put(x,y) h.x,h.y=x,y h.z=World.z(x,y) h.vx,h.vy=0,0 h.stun,h.root,h.slow,h.shove,h.rollX,h.poison,h.fling=0,0,0,nil,nil,nil,nil end
  local function at(l,x,y) return q.level[l][1]+x,q.level[l][2]+y end
  local function wait(seconds,fn,ix,iy) for _=1,seconds/step do G.update(step,ix or 0,iy or 0) M.update(step) if fn and fn() then return true end end return false end
  local function toward(gx,gy) local dx,dy=gx-h.x,gy-h.y return (dx-dy)*16,(dx+dy)*8 end
  -- Walk to a place in a straight line. Return true when the hero is there.
  local function walk(gx,gy,seconds,near) return wait(seconds or 20,nil) and false or nil end
  walk=function(gx,gy,seconds,near)
    for _=1,(seconds or 20)/step do
      if (h.x-gx)^2+(h.y-gy)^2<(near or .35)^2 then return true end
      local ix,iy=toward(gx,gy) G.update(step,ix,iy) M.update(step)
    end
    return false
  end
  local function find(id) for _,m in ipairs(G.mobs) do if m.mob==id and not m.dead then return m end end end
  local function count(id) local n=0 for _,m in ipairs(G.mobs) do if m.mob==id and not m.dead then n=n+1 end end return n end
  local function calm() clean() G.spawnT=1e9 end
  local function alone(l,x,y) calm() put(at(l,x,y)) wait(.1) calm() end
  -- Use a thing of the map that the hero can reach, and wait until his work is done.
  local function use(name,x,y,seconds)
    local th=World.def(World.at(x,y))
    check('the thing '..name,th and th.use,World.name(World.at(x,y)))
    M.do_[th.use]{kind=th.use,tx=x,ty=y,thing=th,x=x+.5,y=y+.5}
    wait(seconds or 3)
  end
  local function save() local text=M.pack() M.unpack(assert(M.parse(text))) h=G.hero h.max,h.hp=1e5,1e5 return h end
  local function flag(k) return h.flags and h.flags['firstfire_'..k] end
  -- The way over tiles from one place to another one.
  local function flood(x,y)
    local seen,list={[World.at(x,y)]=true},{World.at(x,y)}
    local i=1
    while list[i] do
      local t=list[i] i=i+1
      for _,d in ipairs{1,-1,D.W,-D.W} do local n=t+d if not seen[n] and World.block[n]==0 then seen[n]=true list[#list+1]=n end end
    end
    return seen
  end
  local dungeon=P.dungeons[q.cave]
  local lv=dungeon.levels

  -- The stair -------------------------------------------------------------------------------------------------------
  new() put(q.gate.x+.5,q.gate.y+2.5) wait(.2) calm()
  local gx,gy=q.gate.x,q.gate.y
  G.enter(gx,gy) check('the stair is shut before the fall of the king',not C.level and not flag 'open')
  check('the stone tells nothing yet',#C.lines()==1)
  -- A save after the old end of the game has only the old fields.
  h.won,h.story=true,4 save() put(gx+.5,gy+2.5)
  check('no ember, three lines',#C.lines()==3)
  for i,e in ipairs(C.embers) do check('the stone names the place of ember '..i,C.lines()[i]:find(e.at,1,true)) end
  G.enter(gx,gy) check('the stair wants the embers',not C.level and not flag 'open')
  M.roles.warden{name='Isolde Thorne'} check('the Warden tells of the ring',opened=='say' and #arg.text==4) arg.done() check('one time',flag 'told0')
  check('three goals',#Words.tasks(C)==3)
  for i=1,3 do
    G.add(G.item('ember_'..i)) check('ember '..i..' glows',C.has(i) and C.lines()[i]:find 'glows')
    opened=nil M.roles.warden{name='Isolde Thorne'} check('the Warden talks after ember '..i,opened=='say' and not flag('told'..i)) arg.done() check('told',flag('told'..i))
  end
  opened=nil M.roles.warden{name='Isolde Thorne'} check('the talk about all three',opened=='say' and arg.text[2]:find 'Surtar') arg.done()
  opened=nil M.roles.warden=M.roles.warden
  -- A lost ember comes back.
  h.bosses=h.bosses or {} h.bosses.orm={n=1,back=0}
  for i=#h.pack,1,-1 do if h.pack[i].id=='ember_3' then table.remove(h.pack,i) end end
  check('the third ember is lost',C.count()==2 and C.earned(3)) opened=nil M.roles.warden{name='Isolde Thorne'} check('the Warden has it',opened=='say') arg.done() check('three again',C.count()==3)
  G.enter(gx,gy) check('three embers open the stair',flag 'open' and not C.level) wait(1)
  save() check('it stays open in a save',flag 'open')
  G.enter(gx,gy) wait(.1) check('the hero is at The Ash Gate',C.level==1,C.level)

  -- The six levels: every way in and out ------------------------------------------------------------------------------
  check('six levels',#lv==6)
  for l=2,6 do local v=lv[l] put(v.ux+.5,v.uy+.5) check('a way up from level '..l,World.together(v.ux,v.uy,h.x,h.y)) end

  -- Each place is in reach on foot, over the ground and the whole way of each float.
  local function ways(l)
    put(lv[l].ux+.5,lv[l].uy+1.5) wait(.1) C.settle()
    local deck={}
    for _,f in ipairs(q.floats) do if f.l==l then
      local way=f.path or {{f.x,f.y}}
      for k=1,#way do local a,b=way[k],way[k+1] or way[k]
        for n=0,24 do local x,y=floor(f.x0+a[1]+(b[1]-a[1])*n/24),floor(f.y0+a[2]+(b[2]-a[2])*n/24) for j=0,f.h-1 do for i=0,f.w-1 do deck[World.at(x+i,y+j)]=true end end end
      end
    end end
    local list,seen={World.at(G.place(lv[l].ux+.5,lv[l].uy+.5))},{} seen[list[1]]=true
    local i=1 while list[i] do for _,d in ipairs{1,-1,D.W,-D.W} do local n=list[i]+d if not seen[n] and (World.block[n]==0 or deck[n]) then seen[n]=true list[#list+1]=n end end i=i+1 end
    return function(name,x,y) local ok for b=-1,1 do for a=-1,1 do ok=ok or seen[World.at(x+a,y+b)] end end check('level '..l..' has a way to the '..name,ok,x..','..y) end
  end
  for l=1,6 do
    local reach=ways(l)
    if l<6 then reach('stair down',lv[l].dx,lv[l].dy) end
    reach('camp',q.camps[l].x,q.camps[l].y)
    for _,c in ipairs(P.chests) do if C.levelOf(c.x,c.y)==l then reach('chest',c.x,c.y) end end
    if l==5 then reach('perch',q.perch.x,q.perch.y) reach('wheel',q.wheels[3].x,q.wheels[3].y) end
  end
  -- 1. The Ash Gate --------------------------------------------------------------------------------------------------------
  alone(1,31,45)
  local hound=G.spawn('cinder_hound',h.x+14,h.y+2) wait(1.4)
  check('a hound smells the hero over 14 tiles',hound.target==h)
  local heap=q.heaps[1]
  use('heap',heap[1],heap[2],1) check('the ash hides him',W.ash>20)
  wait(2) check('the hound loses the scent',hound.target==nil or G.dist(hound,h)<2.4) calm()
  W.ash=.05 wait(.3) check('the ash ends',W.ash<=0)
  check('the port is shut',World.block[World.at(q.port.x+2,q.port.y)]~=0)
  local seen=flood(q.port.x+2,q.port.y+4)
  check('the long way leads around the city',seen[World.at(q.port.x+2,q.port.y-3)]) check('the wheel stands behind the port',q.portWheel.y<q.port.y)
  use('wheel',q.portWheel.x,q.portWheel.y,4) check('the port rises',flag 'port' and World.block[World.at(q.port.x+2,q.port.y)]==0)
  put(q.port.x+2.5,q.port.y+3) check('the hero walks through the gate',walk(q.port.x+2.5,q.port.y-3,6))
  -- The fire of the road shows itself first.
  local v=q.vents[1] put(v.x+.5,v.y+.5) h.hp=h.max
  local marked,hurt=false,false
  wait(W.TURN.vent+1,function() for _,z in ipairs(G.zones) do if abs(z.x-v.x-.5)<.1 and abs(z.y-v.y-.5)<.1 then marked=true end end if h.hp<h.max-1 then hurt=true check('the mark comes before the fire',marked) return true end end)
  check('the road burns',hurt)
  local guard=G.spawn('bale_guard',h.x+3,h.y) G.kill(guard,h) wait(.1) check('his fire is a place to rest',flag 'camp1' and World.name(World.at(q.camps[1].x,q.camps[1].y))=='ff_camp')

  -- 2. The Chain Works --------------------------------------------------------------------------------------------------------
  alone(2,33,32)
  local lift
  for _,f in ipairs(q.floats) do if f.name=='lift1' then lift=f end end
  lift=lift or q.floats[1]
  check('the platform waits',lift.kind=='platform' and lift.s==1) wait(5) check('without the wheel it stands',lift.s==1 and lift.at==1)
  use('wheel 1',q.wheels[1].x,q.wheels[1].y,3.5) check('the wheel turns',flag 'wheel1')
  check('it goes and comes back',wait(20,function() return lift.at==1 and lift.s==1 and lift.t<.5 end)) put(lift.px+1.5,lift.py+1.5)
  local y0=h.y wait(12,function() return lift.at==2 and lift.s==1 end)
  check('the platform carries the hero',lift.at==2 and abs(h.y-y0)>6,h.y-y0) check('he stands on it',C.inside(lift,h),h.x-lift.px..' '..h.y-lift.py..' '..tostring(World.floor[World.at(h.x,h.y)]))
  calm() check('he walks off',walk(h.x,q.level[2][2]+27.5,3.2))
  -- The chains fall in turn, and each fall has a mark.
  local c=q.chains[1] put((c[1]+c[3])/2+.5,(c[2]+c[4])/2+.5) h.hp=h.max marked=false
  check('a chain falls',wait(W.TURN.chain+2,function() if #G.zones>0 then marked=true end return h.hp<h.max-1 end)) check('its mark came first',marked)
  for i=1,9 do
    local e for _,a in ipairs(C.actors) do if a.number==i then e=a end end
    check('captive '..i..' waits',e and e.hold=='work') put(e.x+.9,e.y+.9) calm()
    M.do_.ff_free{actor=e} wait(2.2) check('captive '..i..' is free',flag('free'..i))
    if i==W.ENOUGH then check('three captives light the fire',flag 'camp2') end
  end
  wait(14) for _,a in ipairs(C.actors) do if a.number then check('each captive comes to the fire',(a.x-q.camps[2].x)^2+(a.y-q.camps[2].y)^2<40,a.number) end end
  save() check('nine are free in a save',W.freed()==9)

  -- 3. The Dark Gallery --------------------------------------------------------------------------------------------------------
  alone(3,32,33) h.hp=h.max
  local lord=G.spawn('gloam_lord',h.x+2,h.y) lord.target=h lord.snuffT,lord.moveT=99,99 lord.ability=99
  wait(.3) local hp=lord.hp G.hurt(lord,40,h,{}) local dark=hp-lord.hp
  for _,b in ipairs(q.braziers) do World.set(b.x,b.y,'ff_bowl_lit') end
  lord.x,lord.y=q.braziers[1].x+1.5,q.braziers[1].y+1.5 lord.z=World.z(lord.x,lord.y) put(lord.x+2,lord.y+1) wait(.4) check('the bowl lights him',lord.inLight)
  hp=lord.hp G.hurt(lord,40,h,{}) check('the light opens him',hp-lord.hp>dark*3,(hp-lord.hp)..' '..dark)
  lord.wind=nil lord.pose=0 lord.snuffT=0 lord.target=h wait(2.6) local lit=K.bowls(lord.x,lord.y,40) check('he puts out two bowls',lit==2,lit)
  lord.hp=lord.max*.6 wait(.2) check('he loses two arms',lord.extra==1) lord.hp=lord.max*.3 wait(.2) check('and two more',lord.extra==2)
  G.kill(lord,h) wait(.2) check('the way of light in the south',flag 'dark' and flag 'camp3')
  for i=1,3 do
    local d=q.doors[i]
    put(d.x+.5,d.y+2.5) check('way '..i..' is closed from outside',not flag('door'..i) and C.shut(q.ways[i].x,q.ways[i].y))
    G.enter(d.x,d.y) check('ember '..i..' opens its door',flag('door'..i) and C.level==3) wait(.2)
    G.enter(d.x,d.y) wait(.1) check('the door leads to '..q.ways[i].cave,World.level(h.x,h.y).name==q.ways[i].cave) calm()
    G.enter(q.ways[i].x,q.ways[i].y) wait(.1) check('and back',C.level==3) calm()
  end
  -- Without its ember, the hero gets around no boss.
  do local keep=h.flags.firstfire_door2 h.flags.firstfire_door2=nil check('a door without its flag holds',C.shut(q.ways[2].x,q.ways[2].y)) h.flags.firstfire_door2=keep end
  C.settle() wait(3)
  seen=flood(floor(select(1,at(3,32,33))),floor(select(2,at(3,32,33)))) local v3=lv[3]

  check('the way of light leads to the stair',seen[World.at(v3.dx,v3.dy+1)] or seen[World.at(v3.dx+1,v3.dy)] or seen[World.at(v3.dx-1,v3.dy)] or seen[World.at(v3.dx,v3.dy-1)])

  -- 4. The Lake of Fire -----------------------------------------------------------------------------------------------------------
  alone(4,8,24)
  local stone for _,f in ipairs(q.floats) do if f.kind=='stone' then stone=f break end end
  check('the stone comes up',wait(8,function() return stone.on and not stone.warn end)) local fx,fy=h.x,h.y
  put(stone.px+1.5,stone.py+1.5) h.hp=h.max
  check('it shakes before it sinks',wait(6,function() return stone.warn end)) check('he still stands',h.hp>h.max-1)
  check('it sinks',wait(4,function() return not stone.on end)) wait(.2) check('the lava costs a part of the health',h.hp<h.max*.9) check('he is back on the shore',(h.x-fx)^2+(h.y-fy)^2<9,h.x-fx)
  -- Each stone meets the next one long enough for a step.
  do
    local last
    for _,f in ipairs(q.floats) do if f.kind=='stone' then
      if last and abs(f.x-last.x)+abs(f.y-last.y)==3 then local both=0 for t=0,C.WAVE.turn,.05 do if select(2,C.wave(f,t)) and select(2,C.wave(last,t)) then both=both+.05 end end check('two stones meet',both>1.6,both) end
      last=f
    end end
  end
  local ferry for _,f in ipairs(q.floats) do if f.kind=='ferry' then ferry=f end end
  calm() put(ferry.px+1.5,ferry.py+1.5) check('the ferry leaves with the hero',wait(20,function() return ferry.at==2 and ferry.s==1 end)) check('he is on the other shore',C.inside(ferry,h) and h.hp>0)
  calm() use('bell 1',q.ferryBells[1].x,q.ferryBells[1].y,9) check('the bell calls it back',ferry.at==1) wait(4) check('and he can step off',ferry.at==1 and ferry.s==1)
  -- The priest raises a daemon one time.
  alone(4,34,48) h.hp=h.max
  local priest=G.spawn('ash_priest',q.priest[1]+.5,q.priest[2]+.5) priest.target=h priest.ability=99 priest.cool=99
  local dog=G.spawn('cinder_hound',priest.x+2,priest.y) G.kill(dog,h) check('the body lies there',#G.bodies>0)
  check('the priest prays',wait(4,function() return priest.raises end)) check('the hound stands up',wait(3,function() return count 'cinder_hound'==1 end))
  dog=find 'cinder_hound' check('with half of its health',dog.max<=dog.def.hp+1 and dog.raisedBy==priest) G.kill(dog,h) wait(3) check('only one time',count 'cinder_hound'==0 and not priest.raises)
  dog=G.spawn('cinder_hound',priest.x+2,priest.y) G.kill(dog,h) check('he prays again',wait(4,function() return priest.raises end))
  G.hurt(priest,40,h,{pure=true}) G.hurt(priest,40,h,{pure=true}) check('a hard hit breaks the prayer',not priest.raises) wait(3) check('nobody stands up',count 'cinder_hound'==0)
  local gone=G.spawn('cinder_hound',priest.x+3,priest.y) gone.raisedBy=priest G.kill(priest,h) wait(.1) check('the raised ones fall with him',count 'cinder_hound'==0 and flag 'camp4')

  -- The shield of the Bale Guard ------------------------------------------------------------------------------------------------------
  alone(1,33,24) h.hp=h.max
  guard=G.spawn('bale_guard',h.x+2.2,h.y) guard.target,guard.met=h,true guard.ability,guard.cool=99,99 G.face(guard,h.x,h.y)
  wait(.2) hp=guard.hp G.hurt(guard,50,h,{}) check('the shield stops a blow from the front',guard.hp==hp)
  put(guard.x+2,guard.y) hp=guard.hp G.hurt(guard,50,h,{}) check('his back is free',guard.hp<hp)
  put(guard.x-1.8,guard.y) G.face(guard,h.x,h.y) guard.ability,guard.cool=0,0 check('he strikes',wait(12,function() return guard.openT end)) wait(.1) hp=guard.hp G.hurt(guard,50,h,{}) check('after his blow the shield is down',guard.hp<hp and guard.hold=='open')
  wait(K.OPEN+.3) check('and then it is up again',not guard.openT or guard.lastBlow~=nil or guard.deed)
  -- He turns slower than a hero runs around him.
  guard.x,guard.y=h.x+2,h.y guard.openT,guard.deed,guard.wind=nil,nil,nil guard.pose=0 guard.ability=99
  do local ok local a0=pi for t=1,60 do local a=a0+t*step*4.6/1.9 h.x,h.y=guard.x+cos(a)*1.9,guard.y+sin(a)*1.9 guard.ability=99 G.update(step,0,0) if not K.front(guard,h.x,h.y) then ok=true break end end check('the hero gets behind him',ok) end

  -- 5. The Hall of Wings ----------------------------------------------------------------------------------------------------------------
  alone(5,33,33) h.hp=h.max
  -- The third wheel starts the platform, and the platform carries the hero to the ledge of the steed.
  local lift for _,f in ipairs(q.floats) do if f.l==5 then lift=f end end
  alone(5,33,9) h.x,h.y=G.place(q.wheels[3].x+.5,q.wheels[3].y+1.5) use('of the third platform',q.wheels[3].x,q.wheels[3].y,4) check('the third platform moves',flag 'wheel3')
  local function docked(n) return wait(30,function() return lift.s==1 and lift.at==n end) end
  docked(2) check('it comes to the entry',docked(1)) put(lift.px+1.5,lift.py+1.5) check('it goes to the ledge',docked(2)) check('the hero goes with it',C.inside(lift,h,0) and h.hp>0 and World.free(h.x,h.y))
  local steed for _,a in ipairs(C.actors) do if a.steed then steed=a end end
  check('the gryphon sits on its perch',steed) M.do_.ff_mount{actor=steed} wait(3) check('it is free',flag 'steed' and flag 'camp5')
  M.do_.ff_mount{actor=steed} check('the hero sits on it',h.mount==Pack.mount) wait(.4) save()
  check('a save does not hold the steed of the hall',not h.mount) wait(.2) calm()
  local beast
  for _,a in ipairs(C.actors) do if a.steed then beast=a end end
  check('it waits after a load',beast) A.up(beast) wait(.3)
  local row=X.mounts[Pack.mount] row.button(h) check('it takes off',wait(2,function() return A.state=='fly' end)) check('the hero is high',(h.air or 0)>30)
  check('it flies over the gorge',walk(q.level[5][1]+28,q.level[5][2]+15,14,1)) check('to a ledge',walk(q.nests[1][1]+.5,q.nests[1][2]+.5,14,1),h.x-q.level[5][1]..' '..h.y-q.level[5][2]) check('without a fall',h.hp>h.max-1)
  do local a,b=q.pillars[1][1]+.5,q.pillars[1][2]+.5 check('not through a pillar',not K.airy(a,b,.3)) check('not through a wall',not K.airy(q.level[5][1]+.5,q.level[5][2]+.5,.3)) end
  local foe=G.spawn('gloamling',h.x,h.y) check('no blade from the ground reaches him',G.aloft(foe) and G.aloft(h)) G.kill(foe)
  local bird=G.spawn('balewing_young',h.x+4,h.y) bird.target,bird.met=h,true wait(1.6) check('the balewing flies',(bird.air or 0)>30) check('in the air both can strike',not G.aloft(bird))
  hp=bird.hp put(bird.x+1,bird.y) h.air=A.HIGH h.cool=0 G.attack(bird) wait(.7) check('the hero hits it in the air',bird.hp<hp) G.kill(bird,h) calm()
  put(q.nests[1][1]+.5,q.nests[1][2]+.5) wait(.1) row.button(h) check('he lands',wait(3,function() return not A.state end)) check('on firm ground',World.clear(h.x,h.y,.2) and not h.air)
  -- Over the gorge no landing is possible.
  row.button(h) if not A.state then h.pace=2 row.button(h) end wait(1.2) put(at(5,20,24)) if A.state=='fly' then row.button(h) end check('no landing over the gorge',A.state=='fly')
  G.enter(lv[5].dx,lv[5].dy) check('no stair in the air',C.level==5) put(q.perch.x+2.5,q.perch.y+2.5) row.button(h) wait(2) G.getOff() wait(.2) check('he gets off',not h.mount) calm()
  -- The platform goes away without the steed, and a rider on it can take off.
  beast=nil for _,a in ipairs(C.actors) do if a.steed then beast=a end end A.up(beast) wait(.3) check('the platform waits',docked(2)) put(lift.px+1.5,lift.py+1.5) check('a rider goes with it',wait(9,function() return lift.s==2 end))
  row.button(h) check('he takes off from it',wait(2,function() return A.state=='fly' end)) check('and leaves it',walk(q.level[5][1]+20,q.level[5][2]+24,14,1),h.x-q.level[5][1]..' '..h.y-q.level[5][2]..' '..tostring(A.state)..' '..lift.px-q.level[5][1])
  docked(2) put(lift.px+1.5,lift.py+1.5) row.button(h) wait(1) G.getOff() wait(.1) check('he gets off on the platform',not h.mount)
  beast=nil for _,a in ipairs(C.actors) do if a.steed then beast=a end end check('the steed waits on its perch',beast and not C.deck(beast.x,beast.y) and World.clear(beast.x,beast.y,.2)) calm()
  -- On foot, a balewing dives, and after the dive it stands on the ground.
  put(at(5,33,33)) bird=G.spawn('balewing_young',h.x-6,h.y) bird.target,bird.met=h,true
  local dived,stood=false,false
  wait(24,function() if bird.sky and bird.sky.s=='dive' then dived=true check('a mark shows the dive',#G.zones>0 or bird.sky.t>1.3) end if dived and bird.sky and bird.sky.s=='down' then stood=true return true end end)
  check('it dives',dived) check('then it stands',stood and not bird.air) check('a blade reaches it there',not G.aloft(bird)) calm()

  -- 6. The Hearth --------------------------------------------------------------------------------------------------------------------------
  local cx,cy=q.hearth.x+.5,q.hearth.y+.5
  local function boss(phase) alone(6,32,45) h.hp=h.max S.clear() local m=G.spawn('surtar',cx-3,cy-1) wait(.1) if phase then m.intro=false m.target,m.met=h,true m.phase=phase m.hp=m.max*({1,.6,.3})[phase] end return m end
  local m=boss()
  check('he sits',m.hold=='sit' and m.intro) hp=m.hp G.hurt(m,500,h,{}) check('nobody hurts him in his seat',m.hp>hp-3)
  put(cx,cy+8) check('he gets up',wait(6,function() return not m.intro end)) check('all his health is there',m.hp>m.max-5)
  check('the hall has no lock',World.together(h.x,h.y,lv[6].ux,lv[6].uy) and flood(floor(h.x),floor(h.y))[World.at(lv[6].ux+1,lv[6].uy+1)] or flood(floor(h.x),floor(h.y))[World.at(lv[6].ux,lv[6].uy-1)])
  put(at(6,32,56)) wait(14) check('he forgets the hero who left',m.intro and m.hp==m.max)
  -- Phase 1: the winches.
  m=boss(1) put(cx,cy+3) S.arms[1],S.arms[2]=0,0
  use('winch 1',q.winches[1].x,q.winches[1].y,1.6) check('one arm is bound',S.arms[1]>0 and S.arms[2]<=0) check('no sword',not S.armed(m))
  use('winch 2',q.winches[2].x,q.winches[2].y,1.6) wait(.1) check('both arms are bound',S.arms[1]>0 and S.arms[2]>0 and m.hold=='bound')
  local d0=sqrt((q.fire[1]+.5-m.x)^2+(q.fire[2]+.5-m.y)^2) hp=m.hp put(m.x+1.5,m.y+1.5) h.hp=h.max
  local n=0 wait(8,function() if m.kneels then return true end n=n+1 if n%8==0 then G.hurt(m,20,h,{}) end end)
  check('blows push him to the hearth',m.kneels and hp-m.hp>m.max*.08,hp-m.hp) check('then his arms are free',S.arms[1]<=0 and S.arms[2]<=0)
  check('the winch needs time',S.cool[1]>0) use('winch 1',q.winches[1].x,q.winches[1].y,1.6) check('so it stays loose',S.arms[1]<=0)
  -- The sword on its own way.
  m=boss(1) put(cx+2,cy+6) m.ability=99 S.throw(m,h) check('the sword flies',wait(3,function() return S.sword and S.sword.s=='stand' end)) check('he has none',m.extra>=4)
  check('he calls it back',wait(16,function() h.hp=h.max m.ability=99 return not S.sword end)) check('it is in his hand',m.extra<4)
  -- The end of phase 1.
  m.hp=m.max*.66 G.hurt(m,m.max*.03,h,{pure=true}) check('phase 2 starts',wait(4,function() return m.phase==2 end))
  check('the iron breaks',wait(8,function() h.hp=h.max return m.extra==1 end))
  check('he flies',wait(20,function() h.hp=h.max return m.air and m.air>40 end)) check('no blade reaches him',G.aloft(m))
  check('he burns a line',wait(12,function() h.hp=h.max return #S.lines>0 end)) local l=S.lines[1] check('the line burns',S.burns(l.x+l.dx*2,l.y+l.dy*2))
  hp=h.max h.hp=h.max put(l.x+l.dx*2,l.y+l.dy*2) check('it hurts',wait(1,function() return h.hp<h.max-1 end))
  for i=1,2 do S.loads[i]=0 put(q.ballistas[i].x+1.5,q.ballistas[i].y+1.5) h.hp=h.max use('ballista '..i,q.ballistas[i].x,q.ballistas[i].y,1.2) end
  check('two bolts bring him down',wait(2,function() return m.kneels end)) check('he kneels',not m.air and m.hold=='kneel') check('a ballista needs time',S.loads[2]>0)
  wait(S.DOWN+1) check('he gets up again',not m.kneels)
  -- Without a ballista, he comes down by himself.
  m=boss(2) m.extra=1 m.groundT=0 check('he flies again',wait(3,function() return m.sky end)) check('he lands by himself',wait(S.AIR+12,function() h.hp=h.max return not m.sky end))
  -- A rider reaches him in the air, and the heat ends the flight.
  m=boss(2) m.extra=1 m.groundT=0 wait(2.5) check('he is high',(m.air or 0)>40)
  h.flags.firstfire_steed=true W.steed() for _,a in ipairs(C.actors) do if a.steed then beast=a end end A.rest=0 A.up(beast) row.button(h) wait(1.2) check('the steed flies in the hall',A.state=='fly') check('a rider reaches him',not G.aloft(m))
  check('the heat ends the flight',wait(A.LONG+3,function() h.hp=h.max m.sky.air=0 return not A.state end)) check('the steed rests',A.rest>5) row.button(h) h.pace=2 row.button(h) check('it does not fly',not A.state) h.pace=0 row.button(h) calm()
  if h.mount then G.getOff() end
  -- Phase 3.
  m=boss(2) m.extra=1 m.hp=m.max*.36 G.hurt(m,m.max*.03,h,{pure=true}) check('phase 3 starts',wait(4,function() h.hp=h.max return m.phase==3 end))
  local places={}
  local function stay() h.hp=h.max if (h.x-cx)^2+(h.y-cy)^2>60 then put(cx,cy+5) end end
  for round=1,6 do
    check('the pillars shine',wait(14,function() stay() return S.floor.s=='show' end)) local t=S.floor.t local p=S.places[S.floor.safe] places[S.floor.safe]=true
    check('the light comes long before the fire',t>2) check('the place is ground',World.clear(p.x,p.y,.3)) local o=S.places[(S.floor.safe+3)%8+1] check('and the other one too',World.clear(o.x,o.y,.3))
    -- From the middle of the hall, both places are in reach before the fire comes.
    check('the hero can run there',max(0,sqrt((p.x-cx)^2+(p.y-cy)^2)-2.25)/4.6<S.STEP.show,sqrt((p.x-cx)^2+(p.y-cy)^2))
    check('the floor burns',wait(5,function() stay() return S.floor.s=='burn' end),round..' '..tostring(S.floor.s)..' '..tostring(m.dead)..' '..tostring(m.phase)..' '..h.hp..' '..tostring(h.shade)..' '..tostring(C.level)..' '..tostring(m.intro)) check('the cool place is cool',not S.burns(p.x,p.y) and not S.burns(o.x,o.y)) check('the middle burns',S.burns(q.hearth.x,q.hearth.y))
  end
  local kinds=0 for _ in pairs(places) do kinds=kinds+1 end check('the safe places move',kinds>=2,kinds)
  S.floor.s,S.floor.t,S.arms[1]='calm',.1,3 wait(1.4) check('a bound arm holds the fire of the floor back',S.floor.s=='calm') S.arms[1]=0 wait(2) check('then the floor goes on',S.floor.s=='show')
  -- The way up is shut until he falls.
  local top=q.top seen=flood(floor(cx),floor(cy)+6) check('no way up before his fall',not seen[World.at(top[1],top[2]+1)] and not seen[World.at(top[1]-1,top[2])] and not seen[World.at(top[1]+1,top[2])] and not seen[World.at(top[1],top[2]-1)])
  check('his door holds',C.shut(top[1],top[2]) and C.shut(q.morning.x,q.morning.y))
  G.kill(m,h) wait(.3) check('Surtar fell',flag 'won' and flag 'camp6') check('the title',G.title()==N.TITLE)
  local ember for _,b in ipairs(G.bodies) do for _,it in ipairs(b.items or {}) do if it.id=='surtar_ember' then ember=it.n or 1 end end end check('his ember lies there',ember==4,ember)
  check('he stays away',not G.gates.ff_hearth())
  seen=flood(floor(cx),floor(cy)+6) check('the way up is open',seen[World.at(top[1],top[2]+1)] or seen[World.at(top[1]-1,top[2])] or seen[World.at(top[1]+1,top[2])] or seen[World.at(top[1],top[2]-1)])
  wait(7.5) local cheers=0 for _,a in ipairs(C.actors) do if a.cheers then cheers=cheers+1 end end check('the free captives wait on the path',cheers==5,cheers)
  local lit={0,0,0} G.ambient(lit) local dusk=lit[1]
  -- Walk the whole way up.
  calm() local p=q.path put(p.x+cos(p.a0)*12,p.y+sin(p.a0)*12) check('through the arch',walk(p.x+cos(p.a0)*p.inner,p.y+sin(p.a0)*p.inner,6,.6))
  local began=G.time
  for i=1,60 do local a=p.a0+(p.a1-p.a0)*i/60 check('the inner path '..i,walk(p.x+cos(a)*p.inner,p.y+sin(a)*p.inner,6,.7)) end
  check('to the outer path',walk(p.x+cos(p.a1)*p.outer,p.y+sin(p.a1)*p.outer,6,.7))
  for i=1,58 do local a=p.a1+(p.a2-p.a1)*i/60 check('the outer path '..i,walk(p.x+cos(a)*p.outer,p.y+sin(a)*p.outer,6,.7)) end
  check('it has the tune of the morning',World.tune(h.x,h.y)=='ff_dawn')
  wait(1.5) G.ambient(lit) check('the morning gets brighter',lit[1]>dusk+.4 and N.dawn(cx,cy)==0 and N.dawn(q.top[1]+.5,q.top[2]+.5)>.95,lit[1])
  kit.wayUp=G.time-began
  save() check('the end stays in a save',flag 'won')
  opened=nil G.enter(top[1],top[2]) wait(.2) check('the hero is on the land',h.y<D.LAND and not C.level) check('the last text',opened=='ff_ending' and flag 'ended')
  local hour=G.hour() check('it is morning',hour>4.4 and hour<8.5,hour) check('the sky is clear',G.weather.kind=='clear') check('the names of the helpers',#N.names()>=10,#N.names())
  -- He leaves The Bale Sword one time.
  local named,lord=h.named,{def=X.creatures.surtar,boss=true}
  local function blades() local n=0 for _,it in ipairs(G.lootOf(lord)) do if it.id=='bale_sword' then n=n+1 end end return n end
  h.named=nil check('Surtar leaves The Bale Sword',blades()==1) h.named={bale_sword=true} check('he leaves it one time',blades()==0) h.named=named
  -- The feast.
  local T0=N.square put(T0[1]-2.5,T0[2]+5.5) wait(1.2) check('the tables stand',World.name(World.at(N.tables[1][1],N.tables[1][2]))=='ff_table') check('guests are here',#N.guests>=3 and G.live[N.guests[1]])
  local isolde for person,mob in pairs(G.live) do if person.role=='warden' then isolde=mob end end check('Isolde is at the feast',isolde and (isolde.x-T0[1])^2+(isolde.y-T0[2])^2<60)
  opened=nil M.roles.warden(isolde) check('her last talk',opened=='say' and #arg.text==6) arg.done() check('told one time',flag 'told5')
  M.roles.ff_guest(G.live[N.guests[1]])
  -- Every friend comes, one after the other. The dancers dance on free ground, and a dancer goes on after a talk.
  local old={} for _,k in ipairs{'silk_weaver','alvey_harp','hoard_friend','hoard_pip','winterway_end','wyrms_orm','captain_won','southland_knell'} do old[k]=h.flags[k] end
  h.flags.silk_weaver,h.flags.alvey_harp,h.flags.hoard_friend,h.flags.hoard_pip,h.flags.winterway_end,h.flags.wyrms_orm,h.flags.captain_won,h.flags.southland_knell=true,true,true,true,'peace',true,true,3
  N.town() wait(4) check('the feast is full',#N.guests==N.most,#N.guests)
  local names,dancers={},0
  for _,p in ipairs(N.guests) do
    local m=G.live[p]
    check(p.name..' is here one time',m and not names[p.name]) names[p.name]=true check(p.name..' has a line and a voice',#p.line>9 and (p.voice=='man' or p.voice=='woman'))
    if p.act then dancers=dancers+1 check(p.name..' dances',m.hold==p.act) check(p.name..' has free ground',World.clear(p.x,p.y,.3)) M.roles.ff_guest(m) check('a talk stops the dance',not m.hold) wait(4) check('and it goes on',m.hold==p.act) end
  end
  check('the floor has dancers, a singer and a drum',dancers==5,dancers)
  check('the feast has its own tune',World.tune(T0[1],T0[2])=='ff_feast' and World.tune(T0[1]+60,T0[2])~='ff_feast')
  for k in pairs{silk_weaver=1,alvey_harp=1,hoard_friend=1,hoard_pip=1,winterway_end=1,wyrms_orm=1,captain_won=1,southland_knell=1} do h.flags[k]=old[k] end N.town() wait(.5)
  check('the fire of the hall burns',World.name(World.at(N.fire[1],N.fire[2]))=='ff_eternal') check('the way through the hall is free',flood(262,246)[World.at(262,240)])
  G.clock=G.clock+2*1440 wait(1.2) check('the feast ends',not N.on and World.name(World.at(N.tables[1][1],N.tables[1][2]))~='ff_table' and World.name(World.at(N.fire[1],N.fire[2]))=='ff_eternal')
  save() check('the fire never goes out',World.name(World.at(N.fire[1],N.fire[2]))=='ff_eternal')
  G.enter(q.morning.x,q.morning.y) wait(.1) check('the Morning Door leads back',C.level==6)
  -- A new realm has nothing of this.
  new() check('a new realm is new',not flag 'open' and World.name(World.at(N.fire[1],N.fire[2]))~='ff_eternal' and World.block[World.at(q.port.x+2,q.port.y)]~=0)
  -- A wrong save does no harm.
  h.won,h.story=true,4 h.flags={firstfire_open='x',firstfire_ferry='abc',firstfire_won=0/0,firstfire_feast='never'} save() check('a broken save opens',h.flags.firstfire_ferry==nil and h.flags.firstfire_won==nil,tostring(h.flags.firstfire_ferry)..' '..tostring(h.flags.firstfire_won))

  -- The rewards ----------------------------------------------------------------------------------------------------------------------------------
  new()
  for _,id in ipairs(Pack.set) do check('the item '..id,X.items[id]) local made for _,r in ipairs(X.recipes or {}) do if r.id==id or r.out==id then made=r end end if X.recipes then check('a recipe for '..id,made) end end
  check('the set has four pieces',#X.setOf[Pack.set[1]].pieces==4) check('The Bale Sword needs two hands',X.items.bale_sword.hands==2)
  check('the bosses have their health',X.creatures.surtar.hp==2600 and X.creatures.bale_guard.hp==420 and X.creatures.gloam_lord.hp==380)
  G.open=open
end
