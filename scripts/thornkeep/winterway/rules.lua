-- The rules test of The Winterway: the road in both directions, 30 minutes of war, the four ends, the queens, the eye, the spirits and the jobs.
return function(kit)
  local G,M,X,D,P,World,check=kit.G,kit.M,kit.X,kit.D,kit.P,kit.World,kit.check
  local C,W,B,F,N=require 'more.winterway.core',require 'more.winterway.war',require 'more.winterway.beasts',require 'more.winterway.folk',require 'more.winterway.words'
  local floor,min,max,abs,sqrt=math.floor,math.min,math.max,math.abs,math.sqrt
  local Q,row=C.P,C.row
  local STEP=1/30
  local LAND=D.LAND
  local h
  local said={}
  local say=G.say
  G.say=function(s,c) said[#said+1]=s return say(s,c) end
  local function heard(text) for _,s in ipairs(said) do if s:find(text,1,true) then return true end end return false end
  local window,arg
  local open=G.open
  G.open=function(name,a) window,arg=name,a end
  local function answer(yes) local a=arg window,arg=nil,nil if yes and a.ask then a.ask() elseif a.done then a.done() end end
  local function step(ix,iy) G.update(STEP,ix or 0,iy or 0) M.update(STEP) end
  local function heal() h.hp,h.stam,h.mana,h.poison,h.bleed=h.max,h.maxStam,h.maxMana,nil,nil end
  local function run(t,each) for i=1,floor(t/STEP+.5) do heal() step() if each and each(i*STEP) then return i*STEP end end end
  local function put(x,y) h.x,h.y=x,y h.z=World.z(x,y) h.root,h.slow,h.stun=0,0,0 G.focus,G.focusT=nil,0 end
  local function tile(l,x,y) local o=Q.levels[l] return o[1]+x+.5,o[2]+y+.5 end
  -- Go to a tile of a level. bare takes all bodies away.
  local function at(l,x,y,bare)
    local a,b=tile(l,x,y)
    G.travel(a,b,true) G.visit()
    if bare then kit.clean() G.live={} end
    G.raidT,G.nightT=1e9,1e9
    return a,b
  end
  local function fresh()
    kit.new() kit.strong() h=kit.hero() h.gold=5000 said={} window,arg=nil,nil
    G.clock=G.DAY*2+600       -- A day without a siege.
    C.look()
  end
  local function count(id) local n=0 for _,m in ipairs(G.mobs) do if m.mob==id and not m.dead then n=n+1 end end return n end
  local function person(role) for _,m in ipairs(G.mobs) do if m.npc and m.npc.role==role and not m.dead then return m end end end
  -- The first blow at a neutral fighter is only a warning, so the hero strikes again one second later.
  local function kill(m,by)
    G.hurt(m,1e6,by or h,{sure=true})
    if not m.dead and m.side=='calm' then G.time=G.time+1 G.hurt(m,1e6,by or h,{sure=true}) end
    return m.dead
  end
  local function beat(k,n)
    -- The hero wins against n fighters of the people k.
    for i=1,n do
      local id=W.ranks[k][i%2+1]
      local m=G.spawn(id,G.place(h.x+2,h.y))
      check('a fighter falls by the hero',kill(m),id)
    end
  end

  -- The rows ------------------------------------------------------------------------------------
  fresh()
  check('five levels between two lands',#row.levels==5 and row.name=='The Winterway' and #row.doors==1 and row.doors[1].level==5)
  do
    local copper,frost for _,r in ipairs(P.regions) do if r.name=='Copper Pass' then copper=r elseif r.name=='Frostmark' then frost=r end end
    check('the lands of the doors',P.regions[World.region[World.at(row.ex,row.ey)]]==copper and P.regions[World.region[World.at(row.doors[1].x,row.doors[1].y)]]==frost)
    local names={'The Copper Gate','The Silk Camp','The Long Bridge','The Coil Camp','The Ice Gate'}
    for l=1,5 do check('the title of level '..l,row.levels[l].title==names[l],row.levels[l].title) end
  end
  for id,hp in pairs{silk_drone=60,silk_blade=130,silk_matron=460,coil_spear=140,coil_seer=110,coil_mother=770,deep_eye=150} do check('health of '..id,X.creatures[id].hp==hp) end
  for id in pairs(W.people) do check('the clan of '..id,X.creatures[id].clan==W.people[id]) end
  for _,s in ipairs(P.spawns) do check('no fighter lives in the spawn list',not W.people[s.k]) end
  for role,shop in pairs(X.shops) do for _,list in ipairs{shop.sell,shop.buy} do for _,id in ipairs(list) do check('nobody trades the story',id~='ember_2' and id~='first_egg',role) end end end
  for _,id in ipairs{'silk_bow','fang_spear','ember_2','first_egg'} do check('no recipe for '..id,(function() for _,r in ipairs(X.recipes) do if r.id==id then return false end end return true end)()) end
  do -- Each spirit has one home.
    local home={}
    for _,s in ipairs(P.spawns) do local c=X.creatures[s.k] if c.spirit then local d,l=World.level(s.x,s.y) check('a spirit lives on the road',d==row,s.k) home[s.k]=home[s.k] or l check('one level for '..s.k,home[s.k]==l) end end
    check('the homes of the spirits',home.earth_spirit==1 and home.storm_spirit==3 and home.ember_spirit==4 and home.ice_spirit==5)
  end
  for l,plan in ipairs(W.PLAN) do for k,side in pairs(plan) do for _,list in pairs(side) do if type(list)=='table' then for _,q in ipairs(list) do
    local x,y=tile(l,q[1],q[2])
    check('a place of the war is free',World.clear(x,y,.3),('%s %d: %d,%d'):format(k,l,q[1],q[2]))
    local o=Q.levels[l] local f=W.field(l,Q.levels[l].west[1]-o[1],Q.levels[l].west[2]-o[2])
    check('a way to each place of the war',f[q[2]*64+q[1]]>=0,('%s %d: %d,%d'):format(k,l,q[1],q[2]))
  end end end end end

  -- The way through ------------------------------------------------------------------------------
  -- The hero walks with the direction buttons from door to door, once in each direction and once on a horse.
  local function walk(l,gx,gy)
    local o=Q.levels[l]
    local f=W.field(l,gx-o[1],gy-o[2])
    local t=0
    while (h.x-gx-.5)^2+(h.y-gy-.5)^2>2.2 do
      local x,y=W.ahead(h,f,l)
      if not x then x,y=gx+.5,gy+.5 end
      local dx,dy=x-h.x,y-h.y
      G.mobs,G.zones,G.shots={},{},{}
      heal() step(16*(dx-dy),8*(dx+dy))
      t=t+STEP
      if t>60 then error(('The hero cannot walk to %d,%d on level %d. He stands at %.1f,%.1f.'):format(gx-o[1],gy-o[2],l,h.x-o[1],h.y-o[2])) end
    end
    return t
  end
  local function through(back,steed)
    fresh() kit.clean()
    h.flags.winterway_through=nil
    if steed then h.mount=X.creatures.horse and X.creatures.horse.ride or 'horse' h.mountPet={mob='horse',name='Horse',hp=90,max=90} end
    local a={row.ex,row.ey} local b={row.doors[1].x,row.doors[1].y}
    local from,to=back and b or a,back and a or b
    G.travel(from[1]+1,from[2]+3,true) G.visit() G.enter(from[1],from[2]) G.visit()
    local t=0
    for i=1,5 do
      local l=back and 6-i or i
      check('the way stands on level '..l,C.level(h)==l,C.level(h))
      local v=row.levels[l]
      local x,y
      if back then x,y=v.ux,v.uy else x,y=v.dx,v.dy if l==5 then x,y=row.doors[1].tx,row.doors[1].ty end end
      -- The stair is solid for a way, so the goal is the closest free tile beside it.
      local gx,gy for r=0,3 do for v2=-r,r do for u=-r,r do if not gx and World.clear(x+u+.5,y+v2+.5,.3) then gx,gy=x+u,y+v2 end end end end
      t=t+walk(l,gx,gy)
      if steed then check('the hero still rides',h.mount) end
      -- A player can stop in the middle of the road and come back another day.
      if i==3 and back then M.unpack(assert(M.parse(M.pack()))) h=G.hero G.visit() end
      G.enter(x,y) G.visit()
    end
    check('the hero comes out at the other door',h.y<LAND and (h.x-to[1])^2+(h.y-to[2])^2<40,('%.0f,%.0f'):format(h.x,h.y))
    check('the way through counts',h.flags.winterway_through)
    return t
  end
  local foot,home,ride=through(false),through(true),through(false,true)
  check('a horse is faster',ride<foot*.8,ride..' '..foot)
  print(('The way through takes %.0f s and %.0f s on foot and %.0f s on a horse.'):format(foot,home,ride))
  h.mount,h.mountPet=nil,nil

  -- The war ----------------------------------------------------------------------------------------
  -- 30 minutes: 5 minutes on each level, and 5 minutes of a siege. The hero is a shade, so nobody sees him and he hits nobody.
  do
    local most,least,fallen,slow,steps,bodies,mine=0,99,0,0,0,0,0
    local real=G.bodies
    local worst={}
    local function watch(l,x,y,t)
      fresh() at(l,x,y) h.shade=true
      local clock=os.clock()
      for i=1,t*30 do
        heal() h.shade=true
        step()
        if i%15==0 then
          local s,c=W.alive 'silk',W.alive 'coil'
          least=min(least,s,c) most=max(most,s+c)
          local n=0 for _,b in ipairs(G.bodies) do if b.look and not b.hero then n=n+1 for _,it in ipairs(b.items or {}) do mine=mine+1 end end end
          bodies=max(bodies,n)
          for _,m in ipairs(G.mobs) do if m.people then
            check('a fighter stays on its level',C.level(m)==l)
            -- A blow can push a body against the edge of a rail for a moment. It must come free again.
            m.jam=World.clear(m.x,m.y,.05) and 0 or (m.jam or 0)+1
            check('no fighter stays in a wall',m.jam<8,('%s %.1f,%.1f'):format(m.mob,m.x,m.y))
          end end
        end
      end
      steps=steps+t*30 slow=slow+os.clock()-clock
    end
    W.fallen=0
    for l=1,5 do watch(l,l==3 and 32 or 32,l==3 and 27 or 34,300) end
    check('a siege day',(function() G.clock=G.DAY*5+600 return W.siege(2) and not W.siege(4) end)() and (function() G.clock=G.DAY*7+600 return W.siege(4) and not W.siege(2) end)())
    local old=fresh fresh=function() old() G.clock=G.DAY*5+600 end watch(2,20,48,150) check('the horns of the siege',heard 'attack The Silk Camp') fresh=function() old() G.clock=G.DAY*7+600 end watch(4,20,48,150) check('the horns of the other siege',heard 'attack The Coil Camp') fresh=old
    check('no side has nobody',least>=1,least) check('at most 14 fighters',most<=W.MOST,most) check('they really fight',W.fallen>150,W.fallen)
    check('few bodies on the ground',bodies<=12,bodies) check('no loot for a hero who only watches',mine==0,mine)
    check('no fame and no victory for a watcher',(C.rep().silk or 0)==0 and (C.rep().coil or 0)==0)
    check('the rules of the war are cheap',slow/steps<.004,slow/steps)
    print(('30 minutes of war: %d fighters fell, %d to %d were on a level, at most %d bodies, %.2f ms of rules for a step.'):format(W.fallen,least,most,bodies,slow/steps*1000))
  end
  do -- Loot and fame come only when the hero hit the fighter.
    fresh() at(3,20,40,true)
    local a=G.spawn('silk_blade',G.place(h.x+4,h.y)) local b=G.spawn('coil_spear',G.place(h.x+5,h.y))
    local fame,kills=h.fame,h.kills
    G.hurt(a,1e6,b,{sure=true}) if not a.dead then a.hp=1 for _=1,9 do if not a.dead then G.hurt(a,50,b,{sure=true}) end end end
    check('a snake can kill a spider',a.dead) check('no reward for that',h.fame==fame and h.kills==kills and #(G.bodies[#G.bodies].items or {})==0)
    local c=G.spawn('silk_blade',G.place(h.x+4,h.y)) G.hurt(c,20,h,{sure=true}) for _=1,20 do if not c.dead then G.hurt(c,50,b,{sure=true}) end end
    check('a reward when the hero hit it',c.dead and h.kills==kills+1)
    check('a duel lasts',X.creatures.silk_blade.harm(a,100,b,{})<=80 and X.creatures.silk_blade.harm(a,100,h,{})==100)
  end
  do -- A hero in the middle of the bridge does not end the war: a few hunt him, and the others fight each other.
    fresh() local x,y=at(3,32,24)
    local sum,n,duels,last=0,0,0,0
    for i=1,120*30 do
      heal() put(x,y) step()
      if i>10*30 and i%15==0 then
        local k,q=0,0 for _,m in ipairs(G.mobs) do if m.people and not m.dead then if m.target==h then k=k+1 elseif m.target then q=q+1 end end end
        sum,n,duels=sum+k,n+1,duels+q
        last=k>W.PACK+2 and last+1 or 0 check('a whole army hunts the hero only for a moment',last<8,k)
      end
    end
    check('at most four hunters as a rule',sum/n<=W.PACK+.8,sum/n) check('some hunt him',sum/n>.7,sum/n) check('the war goes on around him',duels/n>1,duels/n)
    print(('On the bridge, %.1f fighters hunt the hero and %.1f fight each other.'):format(sum/n,duels/n))
  end
  do -- A new fighter does not appear in the picture.
    fresh() local x,y=at(5,32,32) local n=0
    for i=1,90*30 do
      local old={} for _,m in ipairs(G.mobs) do old[m]=true end
      heal() put(x,y) h.shade=true step()
      for _,m in ipairs(G.mobs) do if m.people and not old[m] then n=n+1 check('a new fighter comes from outside of the picture',abs(m.x-x-m.y+y)*16>320 or abs(m.x-x+m.y-y)*8>240,('%.1f,%.1f'):format(m.x-x,m.y-y)) end end
      if i%450==0 then for _,m in ipairs(G.mobs) do if m.people=='silk' then G.kill(m) break end end end
    end
    check('new fighters came',n>1,n)
  end
  do -- A siege starts and ends with its day, also when the hero is there.
    fresh() G.clock=G.DAY*5-60 at(2,12,50) check('no siege in the evening',not heard 'attack The Silk Camp' and W.state().coil.stage==nil)
    run(50,function() h.shade=true end) check('the siege starts at midnight',heard 'attack The Silk Camp' and W.state().coil.stage=='deep')
    G.clock=G.DAY*6-20 run(20,function() h.shade=true end) check('and ends one day later',W.state().coil.stage==nil)
  end
  do -- The hero is an enemy of both, and both fight each other at the same time.
    fresh() at(3,20,40,true)
    local a,b=G.spawn('silk_blade',G.place(h.x+3,h.y)),G.spawn('coil_spear',G.place(h.x+3,h.y+1))
    check('the two peoples are enemies',G.hostile(a,b) and G.hostile(b,a)) check('they are enemies of the hero',G.hostile(a,h) and G.hostile(b,h))
    local c=G.spawn('silk_drone',G.place(h.x+4,h.y)) check('no fight inside a people',not G.hostile(a,c))
    local z=G.spawn('ember_spirit',G.place(h.x+6,h.y)) check('a spirit fights no fighter',not G.hostile(z,a) and not G.hostile(a,z))
  end

  -- The truce ---------------------------------------------------------------------------------------
  do
    fresh() at(3,20,40,true)
    beat('coil',9) check('nine victories are not enough',C.mood 'silk'=='war' and C.rep().silk==9)
    check('no banner yet',World.thing[World.at(Q.flag[1],Q.flag[2])]==0)
    beat('coil',1) C.look()
    check('ten victories make them neutral',C.mood 'silk'=='truce' and C.mood 'coil'=='war' and C.rep().silk==0)
    check('their banner stands on the bridge',D.things[World.thing[World.at(Q.flag[1],Q.flag[2])]].name=='winter_flag_silk')
    -- The second sunrise.
    local t=h.flags.winterway_truce_silk
    local Sky=require 'sky'
    local hour=(t%G.DAY)/60
    check('the truce ends at a sunrise',abs(hour-Sky.sun(t))<.05,hour) check('it is the second one',t-G.clock>G.DAY and t-G.clock<2*G.DAY,(t-G.clock)/G.DAY)
    local a=G.spawn('silk_blade',G.place(h.x+2,h.y)) local b=G.spawn('coil_spear',G.place(h.x-3,h.y))
    check('a neutral fighter leaves the hero alone',not G.hostile(a,h) and G.hostile(b,h) and G.hostile(a,b))
    at(2,28,36) run(.6) check('the camp trades',person 'winter_silk' and person 'winter_silk_heal') check('and the queen is a person',person 'winter_silk_queen' and count 'silk_matron'==0)
    check('the shop has goods',#M.stock('winter_silk',person 'winter_silk')>=5)
    check('the healer heals',X.shops.winter_silk_heal.heals)
    run(8) local p=person 'winter_silk' check('nobody attacks the trader',p and p.hp==p.max)
    G.clock=t+1 run(1.2)
    check('the truce is over',C.mood 'silk'=='war' and not person 'winter_silk') check('the banner is away',World.thing[World.at(Q.flag[1],Q.flag[2])]==0)
    at(2,33,18) run(.7) check('the queen fights again',count 'silk_matron'==1 and not person 'winter_silk_queen')
    -- A hero who kills a neutral fighter ends the truce.
    fresh() at(3,20,40,true) C.set('truce_coil',C.dawn()) C.look()
    beat('coil',1) check('a murder ends the truce',C.mood 'coil'=='war' and heard 'You broke the truce')
    -- Beside an enemy, no blow of the hero lands on a neutral fighter. In a quiet place the first one is a warning.
    fresh() at(3,20,40,true) C.set('truce_silk',C.dawn()) C.look()
    local a=G.spawn('silk_blade',G.place(h.x+1.5,h.y)) local b=G.spawn('coil_spear',G.place(h.x+2.5,h.y+1))
    for _=1,3 do G.hurt(a,40,h,{}) G.time=G.time+1 end check('no accident in a battle',a.hp==a.max and not a.angry and not heard 'Careful')
    G.hurt(b,40,h,{}) check('the enemy takes the blow',b.hp<b.max)
    kit.clean() a=G.spawn('silk_blade',G.place(h.x+1.5,h.y)) local c=G.spawn('silk_drone',G.place(h.x+1.5,h.y+1))
    G.hurt(a,40,h,{}) G.hurt(c,40,h,{}) check('one swing gives one warning',a.hp==a.max and c.hp==c.max and heard 'Careful')
    G.hurt(a,40,{pet={},x=h.x,y=h.y,side='ally',def={}},{}) check('a pet does not break a truce',a.hp==a.max)
    G.time=G.time+1 G.hurt(a,40,h,{}) check('the second blow counts',a.hp<a.max and a.angry==h and G.hostile(a,h))
  end

  -- The four ends -----------------------------------------------------------------------------------
  local function talk(role)
    local p=person(role) check('somebody to talk to',p,role)
    window=nil M.roles[role](p) check('the talk opens',window=='say' and #arg.text>0,role)
    local text=table.concat(arg.text,' ')
    return text
  end
  local function queen(k)
    local q=Q[k].queen
    G.travel(q[1]+.5,q[2]+3.5,true) G.visit() run(.7)
    for _,m in ipairs(G.mobs) do if m.queen==k and not m.dead then return m end end
  end
  for _,k in ipairs{'silk','coil'} do
    local o=C.other[k]
    fresh()
    local m=queen(o) check('the queen sits in her camp',m and m.mob==C.queens[o])
    for _,e in ipairs(G.mobs) do if e.people==k then e.target=m end end
    -- The other people cannot win without the hero.
    for _=1,60 do G.hurt(m,50,{x=m.x,y=m.y,side='foe',clan=k,def={},r=.3},{sure=true}) end
    check('only the hero can kill a queen',not m.dead and m.hp>=m.max*.3,m.hp)
    kill(m) check('the queen falls',m.dead)
    local b=G.bodies[#G.bodies] local ember for _,b in ipairs(G.bodies) do for i,it in ipairs(b.items or {}) do if it.id=='ember_2' then ember={b,i} end end end
    check('she carries the second ember',ember)
    C.look() check('the war has a winner',C.flag 'end'==k and C.mood(k)=='friend' and C.mood(o)=='war')
    -- The hero leaves the body behind, and the winner keeps the ember for him.
    table.remove(ember[1].items,ember[2]) G.bodies={}
    run(2.5) check('no ember yet',not C.flag 'ember')
    queen(k) local p=person('winter_'..k..'_queen') check('the winner sits as a person',p)
    talk('winter_'..k..'_queen') answer() check('she gives the lost ember',C.count 'ember_2'==1 and C.flag 'ember')
    talk('winter_'..k..'_queen') answer() check('she gives a weapon',C.count(k=='silk' and 'silk_bow' or 'fang_spear')==1)
    G.give('first_egg',1) check('the winner sees the egg',talk('winter_'..k..'_queen'):find('she is dead',1,true)) G.take('first_egg',1)
    talk('winter_'..k..'_queen') answer() check('one gift only',C.count(k=='silk' and 'silk_bow' or 'fang_spear')==1 and C.count 'ember_2'==1)
    check('the banner of the winner',D.things[World.thing[World.at(Q.flag[1],Q.flag[2])]].name=='winter_flag_'..k)
    -- The other queen does not come back while the winner lives.
    h.play=h.play+3*G.DAYTIME+5 check('no new queen for the loser',not queen(o))
    local s,c=W.numbers(3) check('the winner holds the bridge',k=='silk' and s>c or k=='coil' and c>s,s..' '..c)
    -- A friend stays a friend, and a murder makes his people angry.
    local x=G.spawn(W.ranks[k][1],G.place(h.x+2,h.y)) check('a friend does not attack',not G.hostile(x,h)) kill(x)
    check('a murder has a price',C.mood(k)=='war' and C.flag 'end'==k and heard 'You killed a friend')
    local w=queen(k) check('the angry queen fights',w) kill(w) C.look()
    check('without a queen the war starts again',not C.flag 'end' and not queen(k)) check('no second ember',C.count 'ember_2'==1)
    for _,b in ipairs(G.bodies) do for _,it in ipairs(b.items or {}) do check('a queen carries one ember in a life of the hero',it.id~='ember_2') end end
    h.play=h.play+2*G.DAYTIME check('the other camp waits too',not queen(o))
    h.play=h.play+G.DAYTIME+5 check('a new queen after 3 days',queen(k) and queen(o))
  end
  local function peace(giver)
    fresh()
    -- The stories of both sides. Each queen says that the other people stole the first egg.
    for _,k in ipairs{'silk','coil'} do
      C.set('truce_'..k,C.dawn()) C.look() queen(k)
      local text=talk('winter_'..k..'_queen')
      check('a queen tells her side',text:find('stole the first egg',1,true) and text:find(k=='silk' and 'snakes' or 'spiders',1,true),text) answer()
      check('she trusts the hero',C.flag('trust_'..k))
    end
    check('the journal shows the way',N.tasks()[1].text:find('waterfall',1,true))
    -- The nest.
    local n=Q.nest
    G.travel(n[1]+2.5,n[2]+.5,true) G.visit() put(n[1]+1.6,n[2]+.7) G.face(h,n[1]+.5,n[2]+.5) G.findFocus()
    check('the button at the nest',G.focus and G.focus.kind=='winter_nest' and G.focus.label=='Take the egg',G.focus and G.focus.label)
    M.do_.winter_nest(G.focus) check('the hero has the egg',G.count 'first_egg'==1 and C.flag 'egg') M.do_.winter_nest(G.focus) check('one egg',G.count 'first_egg'==1)
    check('the nest is empty',D.things[World.thing[World.at(n[1],n[2])]].name=='winter_nest_empty')
    C.set('truce_silk',nil) C.set('truce_coil',nil) C.look()
    check('nobody attacks who carries it',C.mood 'silk'=='truce' and C.mood 'coil'=='truce')
    -- A fighter in the middle of a duel, whose anger must end with the war.
    at(3,20,40,true) local v=G.spawn('silk_blade',G.place(h.x+2,h.y)) kill(v) C.look() check('the egg does not protect a murderer',C.mood 'silk'=='war')
    h.flags.winterway_grudge_silk=nil C.look()
    queen(giver)
    check('she sees the egg',talk('winter_'..giver..'_queen'):find('both of us',1,true)) check('the hero has a choice',arg.ask and arg.yes=='Give the egg') answer()
    check('he can keep it',G.count 'first_egg'==1 and not C.flag 'end')
    local gold=h.gold
    talk('winter_'..giver..'_queen') answer(true) answer()
    check('the war is over',C.flag 'end'=='peace' and G.count 'first_egg'==0) check('the gifts of the peace',C.count 'ember_2'==1 and C.count 'silk_bow'==1 and C.count 'fang_spear'==1 and h.gold==gold+F.GOLD)
    check('the banner of both',D.things[World.thing[World.at(Q.flag[1],Q.flag[2])]].name=='winter_flag_peace')
    -- The market.
    at(3,32,23) run(1)
    for i,p in ipairs(Q.stalls) do check('stall '..i,D.things[World.thing[World.at(p[1],p[2])]].name=='stall') end
    for _,role in ipairs{'winter_silk','winter_coil','winter_market','winter_guest','winter_silk_queen','winter_coil_queen'} do check('on the market',person(role),role) end
    check('nobody fights',(function() run(20) for _,m in ipairs(G.mobs) do if m.people and (m.target or G.hostile(m,h)) then return false end end return true end)())
    check('both queens talk',talk 'winter_silk_queen' and talk 'winter_coil_queen')
    for _,k in ipairs{'silk','coil'} do local q=Q[k].trade G.travel(q[1]+1.5,q[2]+1.5,true) G.visit() run(.6) check('both camps trade',person('winter_'..k) and person('winter_'..k..'_heal')) check('no queen in her camp',not queen(k)) end
    -- Nobody goes on with an old anger. A murder in the peace has a price too, and the peace itself holds.
    at(1,20,33) run(1) for _,m in ipairs(G.mobs) do if m.people then check('no old anger',not m.angry and not G.hostile(m,h)) end end
    kit.clean() local x=G.spawn('silk_blade',G.place(h.x+2,h.y)) kill(x) C.look()
    check('a murder in the peace',C.flag 'end'=='peace' and C.mood 'silk'=='war' and C.mood 'coil'=='peace' and heard 'You killed a friend')
    at(2,33,18) run(.7) check('no second Silk Matron',count 'silk_matron'==0) at(3,32,23) run(1) talk 'winter_silk_queen'
    G.clock=h.flags.winterway_grudge_silk+1 run(1.2) check('the hunt ends',C.mood 'silk'=='peace')
    -- The way over the bridge stays open.
    local o=Q.levels[3] local f=W.field(3,Q.west[1]-o[1],Q.west[2]-o[2]) check('a way through the market',f[(Q.east[2]-o[2])*64+Q.east[1]-o[1]]>0)
  end
  peace 'silk' peace 'coil'
  do -- No end: the war goes on, and nothing of it changes on its own.
    fresh() at(3,20,40) run(30) check('no end without the hero',not C.flag 'end' and C.mood 'silk'=='war' and C.mood 'coil'=='war')
    -- An egg that got lost goes back to its nest.
    C.set('egg',true) G.visit() C.look() check('a lost egg goes back',not C.flag 'egg' and D.things[World.thing[World.at(Q.nest[1],Q.nest[2])]].name=='winter_nest')
  end

  -- Saves ---------------------------------------------------------------------------------------
  do
    fresh() C.rep().silk=7 C.set('truce_coil',G.clock+900) C.set('trust_silk',true) C.set('end','peace')
    local text=M.pack()
    kit.new() C.look() check('a new game knows nothing',not C.flag 'end' and (C.rep().silk or 0)==0 and World.thing[World.at(Q.flag[1],Q.flag[2])]==0)
    M.unpack(assert(M.parse(text))) h=G.hero
    check('a save keeps the story',h==G.hero and C.flag 'end'=='peace' and C.flag 'trust_silk' and C.rep().silk==7) check('and the market',D.things[World.thing[World.at(Q.flag[1],Q.flag[2])]].name=='winter_flag_peace')
    -- A save from before the road has no favour, and a damaged one has wrong values.
    fresh() h.rep=nil local old=M.pack() check('an old save has no favour',not old:find('rep=',1,true))
    M.unpack(assert(M.parse(old))) h=G.hero check('an old save opens',type(h.rep)=='table' and C.mood 'silk'=='war') at(3,20,40,true) beat('coil',1) check('and counts',C.rep().silk==1)
    fresh() h.rep={silk='x',coil=99,elf=4} h.flags.winterway_end='nobody' h.flags.winterway_truce_silk='soon' M.unpack(assert(M.parse(M.pack()))) h=G.hero G.tell('load',h,{hero=h})
    check('a damaged save is repaired',h.rep.silk==nil and h.rep.coil==C.WINS-1 and h.rep.elf==4 and not C.flag 'end' and not C.flag 'truce_silk')
  end

  -- The queens and the deeds ---------------------------------------------------------------------
  do
    fresh() local m=queen 'silk' kit.clean() G.mobs={m} m.met=true
    local n=0
    m.ability,m.cool=0,0
    for _=1,60*30 do heal() put(m.x+3,m.y+2) step() n=max(n,count 'silk_drone') if n>0 then break end end
    check('the Silk Matron calls drones',n>0,n)
    -- A long fight with her in her camp: her calls take no more room than the level has.
    fresh() at(2,33,16) run(.7) local most=0 m=queen 'silk'
    for i=1,70*30 do heal() if m.hp<m.max*.3 or i==300 then m.hp=m.max*.45 end put(m.x+2.5,m.y+2) step() if i%10==0 then most=max(most,W.alive 'silk'+W.alive 'coil') end end
    check('her calls keep the limit',most<=W.MOST and most>5,most)
    fresh() m=queen 'silk' kit.clean() G.mobs={m} m.met=true
    m.hp=m.max*.45 run(.2) check('her second phase',m.phase==2,m.phase)
    fresh() m=queen 'coil' kit.clean() local s=G.spawn('coil_spear',G.place(m.x+2,m.y+1)) s.hp=s.max*.3
    local hp=s.hp
    m.target=h m.alert=9
    for _=1,40*30 do heal() put(m.x+4,m.y+3) step() if s.dead or s.hp>hp then break end end
    check('the Coil Mother heals her people',s.hp>hp and not s.dead,s.hp)
    -- A queen comes back to her seat.
    fresh() m=queen 'silk' local q=Q.silk.queen m.x,m.y=G.place(q[1]+.5,q[2]+16) m.target=nil h.shade=true at(2,12,50)
    run(25,function() h.shade=true end) check('a queen goes back to her seat',(m.x-q[1]-.5)^2+(m.y-q[2]-.5)^2<12 or m.gone,('%.1f,%.1f'):format(m.x-q[1],m.y-q[2]))
  end

  -- The Deep Eye --------------------------------------------------------------------------------
  do
    fresh() local x,y=at(3,32,7,true)
    local function eye(a,b) local m=G.spawn('deep_eye',tile(3,a,b)) m.target=h m.fx,m.fy=1,0 m.stun=0 m.cool=9 m.ability=99 return m end
    -- The middle row of the lair is free between the pillars.
    local m=eye(26,7) put(tile(3,31,7)) h.maxMana=max(h.maxMana,100) h.mana=100
    B.open(m) check('an open gaze',m.gazeT and #B.eyes==1)
    local mana,hp=h.mana,h.hp
    for _=1,30 do put(tile(3,31,7)) G.updateMarks(STEP) G.tell('update',STEP) end
    check('the gaze takes mana',h.mana<mana-10 and h.hp==hp,h.mana) local took=mana-h.mana
    for _=1,60 do G.tell('update',STEP) end check('the gaze closes',not m.gazeT and #B.eyes==0)
    -- A pillar between the two.
    local col for yy=3,10 do for xx=22,41 do local o=Q.levels[3] local t=World.thing[(o[2]+yy)*D.W+o[1]+xx] if t>0 and D.things[t].name=='winter_column' and not col then if World.clear(o[1]+xx-2.5,o[2]+yy+.5,.3) and World.clear(o[1]+xx+3.5,o[2]+yy+.5,.3) then col={xx,yy} end end end end
    check('a pillar in the lair',col)
    kit.clean() m=eye(col[1]-3,col[2]) put(tile(3,col[1]+3,col[2])) h.mana=100
    B.open(m) check('the pillar ends the line',m.far<4.2,m.far)
    for _=1,55 do put(tile(3,col[1]+3,col[2])) G.tell('update',STEP) end check('a pillar stops the gaze',h.mana==100,h.mana)
    -- A step to the side is faster than the eye.
    kit.clean() m=eye(26,7) put(tile(3,31,7)) h.mana=100 B.open(m)
    local a,b=tile(3,31,7) for i=1,50 do put(a-.5,min(b+2.6,b+i*.13)) G.tell('update',STEP) end check('the hero can leave the line',h.mana>70,h.mana)
    -- Stun ends it.
    B.open(m) m.stun=1 G.tell('update',STEP) check('a stun closes the eye',not m.gazeT)
    -- Without mana it takes a little health.
    kit.clean() m=eye(26,7) put(tile(3,31,7)) h.mana=0 local hp=h.hp B.open(m) for _=1,20 do put(tile(3,31,7)) h.mana=0 G.tell('update',STEP) end check('without mana it hurts',h.hp<hp and h.hp>hp*.5,h.hp)
    -- The deed opens the gaze.
    kit.clean() m=eye(26,7) m.ability,m.cool=0,0 local seen for _=1,12*30 do heal() put(tile(3,31,7)) step() if m.gazeT then seen=true break end end check('the deed opens it',seen)
    print(('The gaze took %d of 100 mana in one second.'):format(took))
  end

  -- The spirits ------------------------------------------------------------------------------------
  do
    fresh() for _,s in ipairs(P.spawns) do s.alive,s.ready=nil,nil end
    at(1,35,28) local ex,ey=tile(1,44,20) local e for _,q in ipairs(G.mobs) do if q.mob=='earth_spirit' and (q.x-ex)^2+(q.y-ey)^2<9 then e=q end end
    check('an Earth Spirit sleeps as stones',e and e.asleep and e.side=='still')
    for i=#G.mobs,1,-1 do if G.mobs[i]~=e then table.remove(G.mobs,i) end end G.spawnT=1e9
    local sx,sy for k=0,15 do local x,y=e.x+math.cos(k*math.pi/8)*2.2,e.y+math.sin(k*math.pi/8)*2.2 if not sx and World.clear(x,y,.3) and World.sight(e.x,e.y,x,y) then sx,sy=x,y end end
    h.sneak=true for _=1,60 do put(sx,sy) h.sneak=true step() end check('a hero who sneaks passes it',e.asleep)
    h.sneak=nil for _=1,60 do put(sx,sy) step() end check('a loud step wakes it',not e.asleep and e.side=='foe')
    fresh() at(5,34,40,true)
    -- A fire on the road melts ice.
    local fire
    local o=Q.levels[5]
    for yy=4,60 do for xx=4,60 do local t=World.thing[(o[2]+yy)*D.W+o[1]+xx] if t>0 and D.things[t].light and D.things[t].light.fire and not fire then fire={o[1]+xx,o[2]+yy} end end end
    check('a fire at The Ice Gate',fire)
    local cx,cy=G.place(fire[1]+1.5,fire[2]+1.5) check('the warm place',B.warm(cx,cy))
    local i=G.spawn('ice_spirit',cx,cy) h.x,h.y=cx+1,cy+1 h.shade=true step() step() check('it melts beside a fire',i.melts and X.creatures.ice_spirit.harm(i,10,h,{})==20)
    i.hp=60 for _=1,30 do i.stun=0 i.x,i.y=cx,cy step() end check('no healing there',i.hp<=60,i.hp)
    local far for yy=8,58 do for xx=8,58 do if not far and World.clear(o[1]+xx+.5,o[2]+yy+.5,.5) and not B.warm(o[1]+xx+.5,o[2]+yy+.5) then far={o[1]+xx+.5,o[2]+yy+.5} end end end
    kit.clean() h.x,h.y=far[1]+1,far[2]+1 i=G.spawn('ice_spirit',far[1],far[2]) i.hp=60 for _=1,60 do h.shade=true i.x,i.y=far[1],far[2] step() end check('the cold heals it',i.hp>64 and X.creatures.ice_spirit.harm(i,10,h,{})==10,i.hp)
    -- The Ember Spirit.
    fresh() at(4,33,52,true) local m=G.spawn('ember_spirit',G.place(h.x+1.2,h.y)) kill(m) check('a mark after the fall',#G.zones==1 and #G.mobs>=1)
    local hp=h.hp for _=1,50 do put(m.x+1,m.y) step() end check('the burst hurts who stays',h.hp<hp,h.hp)
    fresh() at(4,33,52,true) m=G.spawn('ember_spirit',G.place(h.x+1.2,h.y)) local mx,my=m.x,m.y kill(m) hp=h.hp local px,py=G.place(mx+4,my+4) for _=1,50 do put(px,py) step() end check('a step back is enough',h.hp>=hp,h.hp)
    -- The Storm Spirit and the rods.
    fresh() at(3,32,54,true) local r=Q.rods[1]
    check('three rods',#Q.rods==3)
    m=G.spawn('storm_spirit',G.place(r[1]+4.5,r[2]+1.5)) local hx,hy=G.place(r[1]+1.6,r[2]+1.4) m.target=h m.alert=9 local dazed
    for _=1,40*30 do heal() put(hx,hy) if (m.x-hx)^2+(m.y-hy)^2<9 then m.x,m.y=G.place(r[1]+5.5,r[2]+1.5) end m.ability=min(m.ability or 0,.1) step() if (m.stun or 0)>2 then dazed=true break end end
    check('a rod takes the bolt and the spirit is dazed',dazed)
    -- Away from the rods nothing holds the bolt.
    check('no rod in the open',B.rod(tile(3,15,35))==nil)
  end

  -- The two gifts ------------------------------------------------------------------------------------
  do
    fresh() at(3,15,35,true) h.gear.shield=nil h.gear.weapon=G.item 'silk_bow' h.pack={G.item('arrow',80)} G.recalc() h.skills.archery=100
    local m=G.spawn('coil_spear',G.place(h.x+4,h.y)) m.hp,m.max=1e6,1e6 local laced=0
    for _=1,60*30 do heal() m.x,m.y=G.place(h.x+4,h.y) m.stun=1 m.slow=0 G.target=m h.fx,h.fy=1,0 G.attack() step() if (m.slow or 0)>2 then laced=laced+1 end if laced>3 then break end end
    check('the threads of the Silk Bow slow a foe',laced>3,laced)
    check('the Fang Spear has poison',X.items.fang_spear.venom==5 and X.items.fang_spear.brace)
  end

  -- The board jobs ------------------------------------------------------------------------------------
  for t,chain in pairs(N.chains) do
    fresh() local town=P.towns[t]
    check('the towns of the jobs',town.name==(t==2 and 'Copperholt' or 'Whitepike'),town.name)
    for n=1,3 do
      local list=M.jobs(t) local q=list[1]
      check('job '..n..' of '..town.name,q.winter==chain.key and q.winterN==n and #list>=6,q.title) check('the same offer again',M.jobs(t)[1]==q)
      M.accept(q) check('no second job of the chain',(function() for _,j in ipairs(M.jobs(t)) do if j.winter then return false end end return true end)())
      M.unpack(assert(M.parse(M.pack()))) h=G.hero q=h.quests[1] check('a save keeps the job',q and q.winter==chain.key)
      if q.kind=='hunt' then at(3,15,35,true) for _=1,q.n do kill(G.spawn(q.mob,G.place(h.x+2,h.y))) end else G.give(q.item,q.n) end
      check('the job is done',M.ready(q),q.title) h.pack=q.kind=='bring' and h.pack or {} G.weigh() M.finish(q)
    end
    -- After the peace, nobody pays for the death of a friend.
    local gift=C.count(chain.gift)
    fresh() local first=M.jobs(t)[1] M.accept(first) C.set('end','peace') C.changed=true C.look()
    check('a job of the war is done with the war',first.have==first.n and M.ready(first)) M.finish(first)
    for _=1,3 do local q=M.jobs(t)[1] if q.winter then check('no hunt for a friend',not W.people[q.mob],q.title) C.set(chain.key,q.winterN) end end check('the chain ends',not M.jobs(t)[1].winter)
    fresh() C.set(chain.key,3) for _=1,gift do G.give(chain.gift,1) end
    check('the reward of '..town.name,C.count(chain.gift)==1 and not M.jobs(t)[1].winter)
  end

  -- The Book of Deeds and the journal ------------------------------------------------------------------
  do
    local page for _,q in ipairs(X.book) do if q.id=='winterway' then page=q end end
    check('a page in the book',page and #page.rows==6)
    fresh() for _,r in ipairs(page.rows) do check('a new hero has nothing',not r.have(h),r.id) end
    h.flags.winterway_seen='1' for _,e in ipairs{false,'silk','coil','peace'} do C.set('end',e or nil) C.look() for _,q in ipairs(N.page()) do check('a line of the journal',type(q[1])=='string' and #q[1]>0 and type(q[2])=='string') end end
    C.set('end','peace') C.set('grudge_coil',G.clock+150) local hunted for _,q in ipairs(N.page()) do hunted=hunted or q[1]=='The snake people hunt you for 3 more hours.' end check('the journal names a hunt',hunted)
  end
  fresh() G.open=open G.say=say
end
