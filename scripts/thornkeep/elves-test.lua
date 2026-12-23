-- The rules test of the elves: the favour, the shops, the jobs, the doors, the wrong acts, the foes of the west wood, the hippogriff and
-- the Book of Names. limits adds the looks of the pack to the check for the speed.
local A={}
local floor,abs,max,min,sqrt=math.floor,math.abs,math.max,math.min,math.sqrt

function A.test(kit)
  local G,M,X,D,P,World,check,run,clean=kit.G,kit.M,kit.X,kit.D,kit.P,kit.World,kit.check,kit.run,kit.clean
  local pack,Isle=require 'more.elves',require 'more.alvey'
  local spots,isle=P.elves,P.alvey
  local F,J,L,B,foal,people=pack.favour,pack.jobs,pack.foes,pack.names,pack.foal,pack.people
  local W=D.W
  local h
  local shown,open,sound=nil,G.open,G.sound
  local all={}
  G.open=function(name,a) shown={name=name,a=a} all[#all+1]=shown end
  local Specs=require 'synth'.specs
  local heard={}
  G.sound=function(id) if not Specs[id] then error('no sound '..tostring(id)) end heard[id]=(heard[id] or 0)+1 end
  local function answer() local s=shown shown=nil if s and s.a then local fn=s.a.ask or s.a.done if fn then fn() end end return s end
  local function said(text) for _,q in ipairs(G.log) do if q[1]:find(text,1,true) then return true end end return false end
  local function rep(n) h.rep.elf=n>-20 and n-1 or n+1 h.flags.elves_level2,h.flags.elves_level3,h.flags.elves_level4=true,true,true G.addRep('elf',n>-20 and 1 or -1) F.news=nil end
  local function start(n) kit.new() h=kit.hero() clean() h.flags.alvey_letter,h.flags.alvey_found=true,true G.log={} shown=nil if n then rep(n) end return h end
  local function hour(n) G.clock=G.clock-G.clock%G.DAY+n*60 end
  local function nextDay() G.clock=G.clock+G.DAY end
  local function goto_(x,y) local a,b=G.place(x,y,.28) G.travel(a,b,true) G.spawnT=1e9 end
  local function person(name) for _,m in ipairs(G.mobs) do if m.npc and m.name==name then return m end end end
  -- Go to a person of the town and talk to him.
  local function talk(name)
    local p=J.people[name]
    goto_(p.x+.5,p.y+1.6) G.populate() run(.1)
    local m=person(name)
    check('the person '..name,m) m.jobT,m.foalT=nil,nil shown=nil M.do_.talk({mob=m,x=m.x,y=m.y}) return m
  end
  local function count(id) return G.count(id) end
  local function thing(x,y) return World.name(y*W+x) end
  local function foe(id,dx,dy) local m=G.spawn(id,h.x+(dx or 3),h.y+(dy or 0)) m.hx,m.hy=m.x,m.y return m end

  -- The favour ------------------------------------------------------------------------------
  start()
  check('a new hero is a stranger',G.rep 'elf'==0 and F.level()==F.STRANGER)
  local moves={}
  G.on('rep',function(key,now,old) moves[#moves+1]={key,now,old} end)
  check('the favour rises',G.addRep('elf',9,'A test.')==9 and F.level()==1 and said('A test.'))
  check('the moment of the favour',#moves==1 and moves[1][2]==9 and moves[1][3]==0)
  G.addRep('elf',1) check('10 make a guest',F.level()==F.GUEST and said('You are now a Guest of the elves'))
  run(3) check('the window for a new level',shown and shown.name=='say' and #shown.a.text==3)
  shown=nil G.addRep('elf',-1) G.addRep('elf',1) run(3) check('the window comes one time',not shown)
  G.addRep('elf',30) check('40 make a friend',F.level()==F.FRIEND) G.addRep('elf',60) check('100 make kin',F.level()==F.KIN)
  G.addRep('elf',1e6) check('the highest favour',G.rep 'elf'==200) G.addRep('elf',-1e6) check('the lowest favour',G.rep 'elf'==-20 and F.level()==F.STRANGER)
  check('raise the favour',G.raiseRep('elf',12)==32 and G.rep 'elf'==12 and G.raiseRep('elf',5)==0)
  -- Another people uses the same table.
  G.reps.elves_test={name='the testers',levels={{0,'Nobody'},{5,'Somebody'}}}
  check('another people',G.addRep('elves_test',6)==6 and select(2,G.repLevel 'elves_test')=='Somebody' and G.rep 'elf'==12) G.reps.elves_test=nil
  local low
  for lv,n in ipairs{0,10,40,100} do rep(n) local p=F.price(10) check('the price of level '..lv,p==({13,10,9,7})[lv],p) check('a higher level pays less',not low or p<low) low=p check('no price below 1 leaf',F.price(1)>=1) end
  start() F.pay(3,'Test.') check('a leaf in the pack',F.leaves()==3 and count 'leaf'==3)
  check('no payment without leaves',not F.spend(4) and F.leaves()==3 and G.rep 'elf'==0) check('the favour rises with the leaves',F.spend(2) and F.leaves()==1 and G.rep 'elf'==2)
  for i=1,G.SLOTS do h.pack[i]=G.item('broadsword') end F.pay(2) check('a full pack takes leaves',F.leaves()==2)

  -- The goods ---------------------------------------------------------------------------------
  -- Each row of each shop can be bought by the right level, and it is refused below it.
  -- The interface loads with a stand-in for LÖVE that answers each call with itself.
  local stub stub=setmetatable({},{__index=function() return stub end,__call=function() return stub end})
  local before=love love=stub
  local U=require 'ui'
  local make=U.make
  local reach={}
  local function win(name,a) local w=make[name](a) w.tab,w.i=1,1 U.stack={w} return w end
  for role,shop in pairs(pack.goods.shops) do
    local name for _,p in ipairs(P.people) do if p.town==isle.town and p.role==role and p.name~='Hazel Threadlight' then name=p.name end end
    start(0) hour(10) local m=talk(name)
    for _=1,4 do if shown and shown.a.ask then shown=nil h.flags.elves_t_skip=true local q for _,k in ipairs(J.list) do if k.who==name then q=k end end if q then J.accept(q) h.flags[q.run]=1 end M.do_.talk({mob=m,x=m.x,y=m.y}) if shown and shown.name=='elfanswer' then h.flags[q.run]=nil h.flags[q.back]=1e9 M.do_.talk({mob=m,x=m.x,y=m.y}) end end end
    check('the shop of '..role,shown and shown.name=='elfshop' and shown.a.role==role,shown and shown.name)
    for i,r in ipairs(shop) do
      check('an item of the shop',X.items[r[1]],r[1])
      local need=r.need or 1
      if need>1 then
        start(({0,10,40})[need-1]) h.pack={} F.pay(200) local w=win('elfshop',{mob=m,role=role}) local l=w.rows(w,1)
        local n=F.leaves() w.act(l[i],'a',w) check(role..' keeps '..r[1]..' for a higher level',count(r[1])==0 and F.leaves()==n)
      end
      start(({0,10,40,100})[need]) h.pack={} F.pay(200) local w=win('elfshop',{mob=m,role=role}) local l=w.rows(w,1)
      local n,old=F.leaves(),G.rep 'elf'
      w.detail(l[i],w) w.hints(l[i])
      w.act(l[i],'a',w)
      check(role..' sells '..r[1],count(r[1])==(r.n or 1) and F.leaves()==n-l[i].cost and G.rep 'elf'==min(200,old+l[i].cost),count(r[1])) reach[r[1]]=true
      h.pack={} for k=1,G.SLOTS do h.pack[k]=G.item('broadsword') end F.pay(200) n=F.leaves() w.act(l[i],'a',w) check('a full pack keeps the leaves',F.leaves()==n)
    end
    -- The other pages.
    start(40) F.pay(300) local w=win('elfshop',{mob=m,role=role})
    for t=2,#w.tabs do w.tab=t for _,r in ipairs(w.rows(w,t)) do check('a row has text',r.text and w.detail(r,w)) end end
    if shop.teach then
      w.tab=#w.tabs local r=w.rows(w,w.tab)[1]
      h.skills[r.teach]=10 w.act(r,'a',w) check('a lesson at '..role,h.skills[r.teach]==15,h.skills[r.teach])
      h.skills[r.teach]=38 w.act(r,'a',w) check('a lesson ends at 40',h.skills[r.teach]==40) local n=F.leaves() w.act(r,'a',w) check('no lesson above 40',F.leaves()==n)
      rep(0) h.skills[r.teach]=10 w.act(r,'a',w) check('no lesson for a stranger',h.skills[r.teach]==10)
    end
  end
  for _,id in ipairs{'elf_bow','leaf_blade','moon_glaive','leaf_cloak','elf_gown','leaf_circlet','leafsteel_plate','leafsteel_helm','leafsteel_gauntlets','leafsteel_greaves','strong_wine','red_beans','dye_moon_silver','dye_spring_green'} do check('a way to get '..id,reach[id]) end
  local function sells(role,id) for _,v in ipairs(X.shops[role].sell) do if v==id then return true end end end
  check('wine and beans in the towns',sells('inn','strong_wine') and sells('goods','red_beans'))
  -- The services.
  local function service(role,id,n) local w=win('elfshop',{mob={name='Test',npc={title=''}},role=role}) w.tab=2 for _,r in ipairs(w.rows(w,2)) do if r.id==id then return r,w end end error('no service '..id) end
  start(0) F.pay(60) h.gear.body=G.item('plate',1,{wear=60}) do local r,w=service('elf_smith','mend') check('a price to mend',r.cost>=1) w.act(r,'a',w) check('the smith mends',not h.gear.body.wear and F.leaves()==60-r.cost) end
  start(0) F.pay(9) h.hp=5 do local r,w=service('elf_herbalist','heal') check('a stranger pays the healer',r.cost==2) w.act(r,'a',w) check('the wounds close',h.hp==h.max and F.leaves()==7) end
  start(10) h.hp=5 do local r,w=service('elf_herbalist','heal') check('the first care is free for a guest',r.cost==0) w.act(r,'a',w) check('the guest is well',h.hp==h.max) h.hp=5 r=service('elf_herbalist','heal') check('one time each day',r.cost==1) nextDay() r=service('elf_herbalist','heal') check('and again on the next day',r.cost==0) end
  start(40) G.quiet=60 h.hp=5 do local r,w=service('elf_innkeeper','rest') check('a friend sleeps for free',r.cost==0) w.act(r,'a',w) check('the friend sleeps',h.hp==h.max) end
  start(10) F.pay(9) h.pack={G.item('dye_moon_silver'),G.item('dye_spring_green'),G.item('leaf',9)} h.gear.cloak=G.item('leaf_cloak')
  do
    local w=win('elfdye') local l=w.rows(w,1) check('pieces to dye',#l>=1 and l[1].dye.name=='Moon Silver')
    local at for i,r in ipairs(l) do if r.item==h.gear.cloak then at=i end end check('the cloak takes a dye',at)
    w.side(1) l=w.rows(w,1) check('another colour',l[at].dye.name=='Spring Green') w.detail(l[at]) w.act(l[at],'a',w)
    check('the dye is on the cloak',h.gear.cloak.dye=='spring_green' and count 'dye_spring_green'==0 and F.leaves()==8)
    local look=require 'hero'.look(h) check('the figure wears it',look)
  end

  -- The gear ------------------------------------------------------------------------------------
  start() run(.1)
  do
    local q=pack.goods.set
    for i,id in ipairs(q.pieces) do h.gear[X.items[id].slot]=G.item(id) G.recalc() end
    check('four pieces of leafsteel hide the hero',(h.worn.leafy or 0)>=30,h.worn.leafy)
    h.gear.cloak=G.item('leaf_cloak') G.recalc() check('the cloak helps too',h.worn.leafy>=55,h.worn.leafy)
    local bare=h.maxMana h.gear.body=G.item('elf_gown') G.recalc() check('the gown gives mana',h.maxMana>=bare+28,h.maxMana-bare)
    hour(12) goto_(47.5,66.5) local a=G.damage(G.item('moon_glaive')) hour(23) check('the glaive wakes at night',abs(G.damage(G.item('moon_glaive'))/a-1.2)<.001)
    G.enter(P.dungeons[1].ex,P.dungeons[1].ey) check('and only below the sky',abs(G.damage(G.item('moon_glaive'))/a-1)<.001)
  end
  -- A hero with the cloak is seen later between trees, and not in the open.
  do
    local function seen(cloak,wood)
      start() hour(12) h.sneak=true
      if cloak then h.gear.cloak=G.item('leaf_cloak') G.recalc() end
      local x,y
      for v=60,86 do for u=17,48 do local n=0 for b=-2,2 do for a=-2,2 do local t=World.thing[(v+b)*W+u+a] if t>0 and D.things[t].use=='chop' then n=n+1 end end end if not x and World.clear(u+.5,v+.5,.28) and (wood and n>=4 or not wood and n==0) then x,y=u+.5,v+.5 end end end
      h.x,h.y=x,y G.time=G.time+2
      return G.wooded()==wood
    end
    check('the wood is a wood',seen(true,true)) check('a meadow is none',seen(true,false))
  end

  -- The people ------------------------------------------------------------------------------------
  start() hour(10)
  local elves=0
  for _,p in ipairs(P.people) do if p.town==isle.town and p.role:sub(1,4)=='elf_' then
    elves=elves+1
    local q=pack.words.people[p.name]
    if q then for lv=1,4 do check(p.name..' has words for level '..lv,#q[lv]>=(p.role=='elf_elder' and lv==1 and 0 or 1),p.name) end end
  end end
  check('at least 14 elves',elves>=14,elves)
  for n,lv in pairs{[0]=1,[10]=2,[40]=3,[100]=4} do start(n) hour(10) check('the mood of the town',Isle.words.greet.other==pack.words.greet[lv].other) end
  -- The elder: her gift for a stranger, the arch for a guest, the door for a friend.
  start(0) hour(10)
  talk('Ithrene Goldbough') check('the first words of the elder',shown and shown.a.text==pack.words.elder.first) answer()
  check('the vial, and no arch yet',count 'star_vial'==1 and not h.flags.alvey_arch and not h.arches[isle.arch.n])
  talk('Ithrene Goldbough') check('she waits',not shown) rep(10) check('the map shows her again',Isle.wants(h))
  talk('Ithrene Goldbough') check('the words for a guest',shown and shown.a.text==pack.words.elder.guest) answer() check('the arch is open',h.flags.alvey_arch and h.arches[isle.arch.n] and not Isle.wants(h))
  rep(40) talk('Ithrene Goldbough') check('the words about the door below the linden',shown and shown.a.text==pack.words.elder.door) answer() check('she tells them one time',h.flags.elves_door)
  -- The doors.
  local homes=people.homes
  check('homes with doors',#homes==6,#homes)
  local function doors() local n=0 for _,q in ipairs(homes) do if thing(q.x,q.y)=='leafdoor' then n=n+1 end end return n end
  start(0) goto_(47.5,66.5) run(.2) check('each home is shut for a stranger',doors()==6,doors())
  rep(40) check('a friend opens five',doors()==1,doors()) rep(100) check('the house of the kin',doors()==0) rep(0) check('they shut again',doors()==6)
  check('a knock',pcall(M.do_.elves_door,{tx=homes[1].x,ty=homes[1].y,x=homes[1].x+.5,y=homes[1].y+.5}))
  rep(100) do local q for _,o in ipairs(homes) do if o.need==F.KIN then q=o end end goto_(q.cx+.5,q.cy+.5) check('the hero is in his house',World.build[World.at(h.x,h.y)]==q.b) rep(-10) check('no door closes on the hero',thing(q.x,q.y)~='leafdoor') G.quiet=60 h.hp=5 M.sleep() check('the bed of the kin',h.hp==h.max) goto_(47.5,66.5) people.doors() check('then it shuts',thing(q.x,q.y)=='leafdoor') end
  -- The night: who has a home sleeps there, and the town has its people again in the morning.
  start(40) hour(1) goto_(42.5,75.5) G.populate() run(4)
  do local n=0 for _,r in ipairs(people.rows) do local m=G.live[r.p] if m and m.abed and (m.x-r.x)^2+(m.y-r.y)^2<1 then n=n+1 end end check('the elves sleep in their beds',n>=3,n) end
  hour(9) run(40) do local n=0 for _,r in ipairs(people.rows) do local m=G.live[r.p] if m then check(m.name..' is up',not m.abed) n=n+1 end end check('people in the morning',n>=3,n) end
  -- The guards walk, and they never leave free ground.
  start(0) hour(11) goto_(isle.lake.x+11,isle.lake.y+4) G.populate() run(1)
  do local m=person 'Larke Greave' check('the guard of the ring',m) local far,x,y=0,m.x,m.y for _=1,60 do run(1) far=max(far,(m.x-x)^2+(m.y-y)^2) check('the guard walks on free ground',World.clear(m.x,m.y,.15),m.x..','..m.y) end check('the guard walks a round',far>40,far) end

  -- Wrong acts --------------------------------------------------------------------------------------
  start(20) hour(12) goto_(47.5,66.5)
  local function linden() for v=20,90 do for u=20,90 do if thing(u,v)=='linden' and (u-52)^2+(v-52)^2<35^2 then for _,s in ipairs{{1,0},{0,1},{-1,0},{0,-1}} do if World.clear(u+s[1]+.5,v+s[2]+.5,.28) then return u,v,s[1],s[2] end end end end end end
  do
    local u,v,a,b=linden() check('a linden',u)
    h.x,h.y=u+a+.5,v+b+.5 G.face(h,u+.5,v+.5) h.gear.weapon=G.item('axe')
    local f={tx=u,ty=v,x=u+.5,y=v+.5,thing=D.things[World.thing[v*W+u]]}
    M.do_.chop(f) check('a warning first',not h.gather and said('Press again')) run(.6)
    M.do_.chop(f) for _=1,60 do if thing(u,v)=='linden' then if not h.gather then M.do_.chop(f) end run(.5) end end
    check('the linden falls',thing(u,v)~='linden',thing(u,v)) check('a felled linden costs 3',G.rep 'elf'==17,G.rep 'elf') run(5) check('and only one time',G.rep 'elf'==17)
  end
  start(20) hour(12)
  do
    local p=J.people['Larke Greave'] goto_(p.x+.5,p.y+1.6) G.populate() run(.1)
    local m=person 'Larke Greave' h.x,h.y=G.place(m.x+1.1,m.y) h.gear.weapon=G.item('broadsword') h.gear.shield=nil G.recalc()
    local function hit() h.x,h.y=G.place(m.x+1.1,m.y) G.face(h,m.x,m.y) h.stam,h.cool=h.maxStam,0 h.hotT=0 G.attack() run(1.2) end
    local hp=m.hp hit() check('a blow costs 5',G.rep 'elf'==15,G.rep 'elf') check('no elf gets hurt',m.hp==hp and not m.dead)
    check('an angry elf does not talk',(function() shown=nil M.do_.talk({mob=m,x=m.x,y=m.y}) return not shown end)())
    hit() check('one quarrel costs one time',G.rep 'elf'==15) hit() check('the guards bring the hero to the pier',(h.x-isle.pier.x)^2+(h.y-isle.pier.y)^2<20 and G.rep 'elf'==15,h.x..','..h.y)
  end
  start(20) goto_(47.5,66.5) do local m=foe('unicorn',2,0) G.kill(m,h) check('a dead unicorn costs 8',G.rep 'elf'==12,G.rep 'elf') end
  -- A fight beside an elf is no blow against him.
  start(20) hour(12) do local p=J.people['Larke Greave'] goto_(p.x+.5,p.y+1.6) G.populate() run(.1) local m=person 'Larke Greave' h.x,h.y=G.place(m.x+1.1,m.y) G.face(h,m.x,m.y) local w=foe('wolf',1.5,.5) w.target=h h.stam,h.cool=h.maxStam,0 h.hotT=0 G.attack() run(.5) check('a fight is no quarrel',G.rep 'elf'==20,G.rep 'elf') end

  -- The jobs -----------------------------------------------------------------------------------------
  check('seven jobs',#J.list==7)
  local sum=0 for _,q in ipairs(J.list) do sum=sum+q.pay check('a giver',J.people[q.who],q.who) check('texts',#pack.words.jobs[q.id].ask>=1 and #pack.words.jobs[q.id].thanks>=1) end check('the pay of one round',sum==68,sum)
  start(0) for _,q in ipairs(J.list) do local s,n=J.state(q) check('the job '..q.id,s==(q.need>1 and 'level' or 'open'),s) end
  local function give(id) local q=J.by[id] talk(q.who) check('the question for '..id,shown and shown.a.ask) answer() check('the job runs: '..id,J.runs(id)) return q end
  local function done(id)
    local q=J.by[id] check('the job is ready: '..id,J.state(q)=='ready',J.state(q))
    local l={} J.goals(l) check('the map shows the giver',#l>=1)
    local n=F.leaves() talk(q.who) check('the thanks for '..id,shown and shown.a.done) answer() check('the pay of '..id,F.leaves()==n+q.pay,F.leaves()-n)
    return q
  end
  -- The page.
  start(0) hour(11) give 'page' do
    run(.2) local p=J.page check('the page lies somewhere',p and p.x) goto_(p.x+6,p.y) run(.3)
    local flew=0 for _=1,900 do
      p=J.page if p.to then flew=flew+1 end
      local d=sqrt((p.x-h.x)^2+(p.y-h.y)^2) if p.n>=6 and not p.to and d<1.5 then break end
      if not p.to then h.x,h.y=G.place(p.x+1,p.y) end run(1/10)
    end
    check('the page flies from a hasty hero',flew>5 and J.page.n==6,J.page.n)
    -- An elf on his way can stand closer than the page. The hero waits until he is gone.
    for _=1,200 do G.findFocus() if G.focus and G.focus.kind=='elves_page' then break end h.x,h.y=G.place(J.page.x+.4,J.page.y) run(.1) end
    check('the button catches it',G.focus and G.focus.kind=='elves_page',G.focus and G.focus.kind)
    M.do_.elves_page(G.focus) check('the page is in the pack',count 'song_page'==1) local q=done 'page' check('Linnet takes it',count 'song_page'==0) check('the job comes back later',J.state(q)=='later') nextDay() nextDay() check('it is open again',J.state(q)=='open')
  end
  start(0) hour(11) give 'page' do run(.2) local p=J.page h.sneak=true h.x,h.y=G.place(p.x+2.6,p.y) for _=1,6 do run(.3) h.x=h.x+(p.x-h.x)*.4 h.y=h.y+(p.y-h.y)*.4 end check('the page waits for soft feet',J.page.n==0 and not J.page.to) end
  -- The child.
  start(0) hour(11) give 'child' do
    local q=spots.hides[h.flags.elves_hide] goto_(q.x+4,q.y) run(3) check('the child hides',J.kid and J.kid.name=='Wren Rushlight') check('one child in the world',(function() local n=0 for _,m in ipairs(G.mobs) do if m.name=='Wren Rushlight' then n=n+1 end end return n end)()==1)
    check('it giggles',heard.elves_giggle)
    -- A tree can stand beside a hide, and then the button chops from one side. The hero finds the child from most sides.
    local sides,x,y=0 for a=0,7 do local u,v=q.x+.5+math.cos(a*math.pi/4)*1.2,q.y+.5+math.sin(a*math.pi/4)*1.2 if World.clear(u,v,.26) then h.x,h.y=u,v G.face(h,q.x+.5,q.y+.5) G.findFocus() if G.focus and (G.focus.kind=='elves_found' or G.focus.kind=='talk') then sides,x,y=sides+1,u,v end end end
    check('the button finds it',sides>=2,sides) h.x,h.y=x,y G.face(h,q.x+.5,q.y+.5) G.findFocus() M.do_[G.focus.kind](G.focus) local job=done 'child' check('a day of rest',select(2,J.state(job))==1)
  end
  for i,q in ipairs(spots.hides) do check('a place to hide '..i,World.clear(q.x+.5,q.y+.5,.2)) end
  -- A no and a riddle that waits do not close the shop of the scholar.
  start(0) hour(11) do
    local m=talk 'Quillon Moss' check('he asks first',shown and shown.a.ask) shown=nil M.do_.talk({mob=m,x=m.x,y=m.y}) check('after a no, he shows his goods',shown and shown.name=='elfshop',shown and shown.name)
    J.accept(J.by.riddle) shown=nil M.do_.talk({mob=m,x=m.x,y=m.y}) check('the riddle waits for an answer',shown and shown.name=='elfanswer')
    h.pack={} local w=win('elfanswer',shown.a) local l=w.rows(w,1) check('his goods stand in this window too',#l==1 and l[1].shop) w.detail(l[1]) w.hints(l[1]) w.act(l[1],'a',w) check('they open',#U.stack==2)
  end
  start(10) hour(11) do local m=talk 'Ash Longstep' shown=nil M.do_.talk({mob=m,x=m.x,y=m.y}) check('after a no, a person talks',not shown) m.askT=-99 M.do_.talk({mob=m,x=m.x,y=m.y}) check('and asks again later',shown and shown.a.ask) end
  -- The riddles. Each answer is an item that a hero can get.
  start(0) hour(11) give 'riddle'
  for i=1,#pack.words.riddles do
    h.flags.elves_n_riddle,h.flags.elves_j_riddle=i-1,1
    local r=J.riddle() check('the riddle '..i,r[2] and X.items[r[2]] and #r[1]>10 and r[3])
    h.pack={G.item(r[2],2),G.item('stick' and 'bandage',1)} shown=nil J.answer(r[2]=='bandage' and 'log' or 'bandage') check('a wrong answer',J.runs 'riddle' and shown) J.answer(r[2]=='bandage' and 'log' or 'bandage') check('a hint after two',shown.a.text[2]==r[3])
    local w=win('elfanswer') check('the answer is in the list',#w.rows(w,1)>=1) local n=F.leaves() J.answer(r[2]) answer() check('the pay for riddle '..i,F.leaves()==n+7 and count(r[2])==1) h.flags.elves_d_riddle=nil
  end
  -- The saplings.
  start(0) hour(11) give 'saplings' check('five saplings',count 'sapling'==5) do
    for i,q in ipairs(spots.beds) do
      check('a bed',thing(q.x,q.y)=='seedbed',thing(q.x,q.y)) goto_(q.x+.5,q.y+1.5) for _,s in ipairs{{0,.8},{.8,0},{0,-.8},{-.8,0}} do h.x,h.y=G.place(q.x+.5+s[1],q.y+.5+s[2]) G.face(h,q.x+.5,q.y+.5) G.findFocus() if G.focus and G.focus.kind=='elves_bed' then break end end check('the button plants',G.focus and G.focus.kind=='elves_bed',G.focus and G.focus.kind)
      M.do_.elves_bed(G.focus) run(2) check('the sapling stands',thing(q.x,q.y)=='seedling' and J.count 'saplings'==i,thing(q.x,q.y))
    end
    local q=done 'saplings' check('one time',J.state(q)=='done') nextDay() nextDay() goto_(47.5,66.5) run(.2) check('five young lindens',thing(spots.beds[1].x,spots.beds[1].y)=='younglinden')
    -- The state is in the save, and a new hero finds empty beds.
    local text=M.pack() M.unpack(assert(M.parse(text))) h=G.hero run(.1) check('the trees stand after a load',thing(spots.beds[3].x,spots.beds[3].y)=='younglinden') start(0) check('a new hero finds beds',thing(spots.beds[3].x,spots.beds[3].y)=='seedbed')
  end
  -- A full pack drops the saplings, and a journey loses them. The giver replaces them.
  start(0) hour(11) for i=1,G.SLOTS do h.pack[i]=G.item('broadsword') end give 'saplings' check('no room for the saplings',count 'sapling'==0) goto_(47.5,66.5) h.pack={} h.flags.elves_c_saplings=2 talk 'Sorrel Fernhand' check('the lost saplings come back',count 'sapling'==3,count 'sapling') talk 'Sorrel Fernhand' check('and not more',count 'sapling'==3)
  h.flags.elves_c_saplings=5 J.ready 'saplings' G.give('sapling',2) done 'saplings' check('no sapling is left',count 'sapling'==0)
  -- The stag.
  start(10) hour(11) give 'stag' do
    local q=spots.snare goto_(q.x+4,q.y+2) run(.5) check('the snare',thing(q.x,q.y)=='snare') local m=J.beast check('the held stag',m and m.mob=='snared_stag')
    for _,s in ipairs{{0,1.6},{1.6,0},{-1.6,0},{0,-1.6},{1.6,1.6},{-1.6,1.6}} do if World.clear(q.x+.5+s[1],q.y+.5+s[2],.28) then h.x,h.y=q.x+.5+s[1],q.y+.5+s[2] break end end
    h.x,h.y=m.x+1.4,m.y+.6 G.findFocus() check('the root comes before a tree',G.focus and G.focus.kind=='elves_snare',G.focus and G.focus.kind) M.do_.elves_snare() check('no cut in fear',not h.gather) local hp=m.hp G.hurt(m,50,h) check('nobody can hurt it',m.hp==hp)
    for k=1,3 do for _=1,12 do if not m.serene then run(.5) end end check('it lies down for a still hero',m.serene,m.trust) M.do_.elves_snare() run(1.4) check('a cut root',J.count 'stag'==k or J.state(J.by.stag)=='ready',J.count 'stag') end
    check('the stag is free',m.freeT and thing(q.x,q.y)~='snare') done 'stag' run(12) check('it is gone',J.beast==nil)
  end
  -- A hero who runs around it gets a kick.
  start(10) hour(11) give 'stag' do local q=spots.snare goto_(q.x+4,q.y+2) run(.4) local hp=h.hp h.sneak=nil for _=1,14 do h.x,h.y=J.beast.x+1.5,J.beast.y h.hp=max(h.hp,30) for i=1,15 do h.moving=true G.update(1/30,i%2==0 and 1 or -1,0) end if h.hp<hp then break end end check('fear kicks',h.hp<hp,h.hp) end
  -- The light.
  start(10) hour(23) give 'light' do
    goto_(isle.pool.x+2,isle.pool.y+2) h.hp=h.max run(.1) M.do_.elves_light() check('a light in the hand',J.carry) run(.2) check('it is a lamp',h.lamp>0 and G.lightAt(h.x+1,h.y,true)>=0)
    G.hurt(h,3,foe('wolf',2,0),{pure=true}) G.mobs[#G.mobs]=nil check('a blow puts it out',not J.carry) M.do_.elves_light()
    for i,q in ipairs(spots.lamps) do goto_(q.x+.5,q.y+1.6) check('the hero keeps the light',J.carry) M.do_.elves_lamp({tx=q.x,ty=q.y,x=q.x+.5,y=q.y+.5,thing=D.things[World.thing[q.y*W+q.x]]}) check('the lamp burns',thing(q.x,q.y)=='watchlamp_lit') if i==1 then J.lose() M.do_.elves_lamp({tx=q.x,ty=q.y,x=q.x+.5,y=q.y+.5,thing=D.things[World.thing[q.y*W+q.x]]}) check('a burning lamp gives its light',J.carry) end end
    check('no light is left',not J.carry) done 'light' nextDay() hour(12) goto_(47.5,66.5) run(.2) check('the lamps sleep by day',thing(spots.lamps[1].x,spots.lamps[1].y)=='watchlamp') hour(23) run(.2) check('and they burn at night',thing(spots.lamps[1].x,spots.lamps[1].y)=='watchlamp_lit')
  end
  start(10) hour(23) give 'light' goto_(isle.pool.x+2,isle.pool.y+2) M.do_.elves_light() hour(9) run(.2) check('the sun ends the light',not J.carry)
  start(10) hour(23) give 'light' goto_(isle.pool.x+2,isle.pool.y+2) M.do_.elves_light() h.wings={} G.tell('update',1/30) h.wings=nil check('no flight with the light',not J.carry)
  -- The beetles.
  start(10) hour(11) give 'beetles' goto_(47.5,66.5) for i=1,5 do G.kill(foe('blight_beetle',3,0),h) end done 'beetles'
  start(10) hour(11) give 'beetles' goto_(47.5,66.5) G.tell('elves_tree') G.tell('elves_tree') for i=1,5 do G.kill(foe('blight_beetle',3,0),h) end do local n=F.leaves() talk('Alder Greave') answer() check('a broken tree costs 2 leaves',F.leaves()==n+10,F.leaves()-n) end
  start(10) hour(11) give 'beetles' J.drop(J.by.beetles) check('the hero gives a job back',J.state(J.by.beetles)=='open') give 'saplings' J.drop(J.by.saplings) check('but not the saplings',J.runs 'saplings')
  -- Kin comes only from jobs: a hero who does each job when it is open and spends all leaves needs weeks and not hours.
  do
    start(0) local days,round=0,0
    while G.rep 'elf'<100 and days<60 do
      for _,q in ipairs(J.list) do if J.state(q)=='open' then J.accept(q) h.flags[q.run]=2 J.pay(q) round=round+1 h.pack=h.pack end end
      h.flags.elves_page=nil while F.leaves()>0 and G.rep 'elf'<100 do F.spend(min(F.leaves(),5)) end
      nextDay() days=days+1
    end
    check('the way to the kin',days>=3 and days<=12 and round>=10,days..' days, '..round..' jobs')
  end
  -- The windows of the jobs.
  start(10) do local w=win('elfjobs') local l=w.rows(w,1) check('the board',#l==10) for _,r in ipairs(l) do w.detail(r,w) w.hints(r,w) end shown=nil w.act(l[2],'a',w) check('the board gives a job',shown and shown.a.ask) answer() l=w.rows(w,1) check('it is taken',l[2].state=='runs') w.act(l[2],'x',w) check('and given back',J.state(l[2].job)=='open') end
  do shown=nil G.travel(P.start[1],P.start[2],true) M.do_.board({x=h.x,y=h.y}) check('the board of another town',shown and shown.name=='jobs') goto_(47.5,66.5) M.do_.board({x=isle.lake.x,y=isle.lake.y+4}) check('the board on the isle',shown and shown.name=='elfjobs') end

  -- The foes of the west wood ----------------------------------------------------------------------------
  do
    local ids={blight_beetle=0,rotten_treant=0,dark_stag=0}
    for _,s in ipairs(P.spawns) do if ids[s.k] and s.y<100 and s.x<100 then ids[s.k]=ids[s.k]+1 check('a foe stands in the west wood',World.region[World.at(s.x,s.y)]==isle.wood,s.k..' '..s.x..','..s.y) end end
    check('beetles, treants and the stag',ids.blight_beetle==4 and ids.rotten_treant==3 and ids.dark_stag==1)
  end
  local function field() local x,y for v=100,300 do for u=150,350 do if not x and World.clear(u+.5,v+.5,3) and World.clear(u+7.5,v+.5,3) and World.clear(u-4.5,v+.5,2.5) and World.region[World.at(u,v)]<100 then x,y=u+.5,v+.5 end end end return x,y end
  local fx,fy=field() check('a free field',fx)
  local function arena(n) start(n or 0) kit.strong() clean() hour(12) G.travel(fx,fy,true) clean() h.hp=h.max end
  -- The beetle runs into a tree behind the hero.
  arena() do
    local tx=floor(fx)+5 World.set(tx,floor(fy),'deadtree') local tree
    local seen G.on('elves_tree',function() tree=true end) G.on('update',function() end)
    local m=foe('blight_beetle',-2.6,0) m.ai=0 local row for _,q in ipairs(m.def.deeds) do if q.id=='ram' then row=q end end
    h.x=fx+2.5 h.y=fy local stunned
    m.target=h G.startDeed(m,row,h) for k=1,150 do h.x,h.y=fx+2.5,k<26 and fy or fy+3.4 h.hp=h.max m.cool=9 G.update(1/30,0,0) if m.stun>1.2 then stunned=true break end end
    check('the beetle stuns itself at a tree',stunned) run(.1) check('the dead tree breaks',thing(tx,floor(fy))=='stump',thing(tx,floor(fy))) check('nobody blames the hero for a dead tree',not tree)
    check('it lies on its back',m.hold=='over' and m.extra==1 and m.stun>1,m.hold)
    local hp=m.hp G.hurt(m,20,h,{pure=true}) local a=hp-m.hp m.stun=0 run(.1) check('it stands up again',not m.hold and not m.extra) hp=m.hp G.hurt(m,20,h,{pure=true}) check('its belly is soft while it lies',a>(hp-m.hp)*1.3,a..' and '..hp-m.hp) World.set(tx,floor(fy),nil)
  end
  -- The treant heals in the dark and not in the light.
  arena() hour(1) do
    local m=foe('rotten_treant',6,0) m.asleep=nil m.hp=60 h.lamp,h.shade=0,nil h.gear.shield=nil G.recalc() for _=1,8 do m.root=3 h.hp=h.max h.x,h.y=fx-4,fy run(.5) end check('its wounds close in the dark',m.hp>75,m.hp)
    m.hp=60 h.x,h.y=m.x-1.5,m.y for _=1,8 do h.lamp=5 h.x,h.y=m.x-1.5,m.y h.hp=h.max run(.5) end check('light keeps them open',m.hp<=61,m.hp) h.lamp=0 G.hurt(m,5,h,{fire=6,pure=true}) local hp=m.hp for _=1,4 do h.hp=h.max h.x,h.y=fx-4,fy m.burnT=nil run(.5) end check('fire too',m.hp<=hp+1,m.hp-hp)
  end
  -- The dark stag hears.
  arena() hour(1) do
    local m=foe('dark_stag',5,0) h.sneak=nil m.grazeT=99 -- A stag that grazes can push the hero, and it hears that.
    for _=1,20 do G.update(1/30,0,0) end run(2) check('a still hero is not there',not m.target,m.target and 'target')
    for k=1,60 do G.update(1/30,k%20<10 and 1 or -1,0) h.hp=h.max end check('steps wake it',m.target==h or m.deed or m.alert)
    local hit=h.hp for _=1,200 do G.update(1/30,0,0) h.hp=h.max if m.lost then break end end check('it loses a quiet hero',m.lost,m.target and 'target')
    local hp=m.hp G.hurt(m,20,h,{pure=true}) local a=hp-m.hp m.lost,m.target=nil,h m.named=nil hp=m.hp G.hurt(m,20,h,{pure=true}) check('an unheard blow hurts more',a>(hp-m.hp)*1.4,a..' and '..hp-m.hp)
    check('no name yet',not G.knowsName 'dark_stag') G.learnName('dark_stag','Eskerin') m.target=h G.findFocus() check('the button says the name',G.focus and G.focus.kind=='elves_name',G.focus and G.focus.kind) m.x,m.y=h.x+1,h.y G.findFocus() h.cool=0 M.act() check('the name comes before a blow, also in reach',m.named and h.cool<=0,h.cool) check('the name holds it',m.named and m.hold=='kneel') run(3) check('it stays down',m.named) run(2) check('and it stands up',not m.named and not m.hold) M.do_.elves_name({mob=m}) check('it closes its ears for a time',not m.named)
  end
  -- A blade without a sound: the stag does not find the hero, but it kicks around itself.
  arena() hour(1) do
    local m=foe('dark_stag',1.4,0) m.grazeT=99 h.gear.weapon=G.item('leaf_blade') G.recalc() run(2) check('it does not find the hero',not m.target and not L.hears()) m.x,m.y,m.wx,m.root=h.x+1.4,h.y,nil,9
    G.face(h,m.x,m.y) G.attack() local hp,kick=m.hp for _=1,24 do G.update(1/30,0,0) kick=kick or m.deed and m.deed.row.id if kick then break end end check('the blow lands',m.hp<hp) check('nobody hears it',not L.hears()) check('the stag kicks around itself',kick=='hooves',kick) check('the player learns why',h.flags.elves_t_kick)
  end
  -- No step sounds from the sky.
  arena() hour(1) do local m=foe('dark_stag',5,0) run(2) h.wings={} for k=1,30 do h.x=h.x+(k%2==0 and .1 or -.1) G.tell('update',1/30) end h.wings=nil check('a steed in the air makes no steps',not L.hears()) end
  -- Two waits, then a second phase that calls beetles.
  arena() hour(1) do local m=foe('dark_stag',4,0) m.target=h m.hp=m.max*.4 for _=1,900 do h.hp=h.max G.update(1/30,math.random(-1,1),math.random(-1,1)) M.update(1/30) end check('it fights for 30 seconds',not m.dead) check('it is a boss with a wait',X.creatures.dark_stag.boss.days==2) end
  -- Each foe fights without an error against a hero who moves.
  for _,id in ipairs{'blight_beetle','rotten_treant','dark_stag'} do for _=1,2 do arena() hour(1) local m=foe(id,4,0) m.asleep=nil m.target=h local least=h.hp for _=1,600 do h.hp=max(h.hp,60) G.update(1/30,math.random(-1,1),math.random(-1,1)) M.update(1/30) least=min(least,h.hp) end check(id..' hurts',least<h.max,least) check(id..' stands on free ground',World.clear(m.x,m.y,.2)) end end
  -- Wine and beans.
  arena() do
    local jars=require 'more.greek.core'.jars
    local m=foe('ogre',5,0) m.target=h h.pack={G.item('strong_wine',2),G.item('red_beans',5)} check('wine is an item to use',M.use(h.pack[1])~=false and jars[1]) for _=1,240 do h.hp=h.max h.x,h.y=fx-3,fy G.update(1/30,0,0) if m.asleep then break end end check('the ogre drinks',m.asleep and not jars[1]) run(1) check('and it sleeps',m.wine and m.hold and not m.target)
    local hp=m.hp G.hurt(m,20,h,{pure=true}) check('the first blow counts double and wakes it',not m.asleep and hp-m.hp>=30,hp-m.hp) M.use(h.pack[1]) check('it is not thirsty again at once',(function() run(3) return jars[1] and not jars[1].by end)()) jars[1]=nil
    clean() local i=foe('imp',2.5,0) i.target=h G.face(h,i.x,i.y) h.beanT=0 local n=count 'red_beans' local at for k,it in ipairs(h.pack) do if it.id=='red_beans' then at=k end end M.use(h.pack[at]) check('a bean for the imp',count 'red_beans'==n-1 and (i.fear or 0)>0 and not i.target)
    clean() local w=foe('wolf',2.5,0) w.target=h h.beanT=0 G.face(h,w.x,w.y) for k,it in ipairs(h.pack) do if it.id=='red_beans' then at=k end end M.use(h.pack[at]) check('no wolf fears beans',(w.fear or 0)==0)
  end

  -- The hippogriff ------------------------------------------------------------------------------------------
  local row=X.mounts[X.creatures.hippogriff.ride]
  check('the row of the hippogriff',row.speed==1.62 and row.fly.speed==12.5 and row.fly.turn>3 and row.air)
  start(40) hour(11) goto_(spots.nest.x+1.5,spots.nest.y+1.5) run(.3) check('the young one lies in the stable',foal.m and foal.m.mob=='hippogriff_foal_1') h.pack={G.item('cooked_fish',2)} foal.care() run(1.5) check('a friend may only look',foal.stage()==0 and count 'cooked_fish'==2)
  rep(100) h.flags.alvey_arch=nil foal.care() run(1.5) check('the elder comes first',foal.stage()==0 and count 'cooked_fish'==2 and not foal.ready()) shown=nil talk('Rowan Fleetfoot') check('Rowan sends the hero to the elder',not h.flags.elves_foal_talk) h.flags.alvey_arch=true for _,m in ipairs(G.mobs) do m.foalT=nil end
  shown=nil talk('Rowan Fleetfoot') check('Rowan tells about it',shown and shown.name=='say') answer() goto_(spots.nest.x+1.5,spots.nest.y+1.5) run(.2) h.pack={} foal.care() check('no fish, no friend',foal.stage()==0 and not h.gather)
  h.pack={G.item('cooked_fish',2)} foal.care() run(1.5) check('the first day',foal.stage()==1 and count 'cooked_fish'==1) foal.care() run(4) check('one step in a day',foal.stage()==1)
  nextDay() hour(11) foal.care() run(4) check('the second day',foal.stage()==2) nextDay() hour(11) goto_(47.5,66.5) run(.5) goto_(spots.nest.x+1.5,spots.nest.y+1.5) run(.5) check('it grows',foal.m and foal.m.mob=='hippogriff_foal_3',foal.m and foal.m.mob)
  foal.care() check('it follows',foal.m.follow) do
    local way=people and pack.way(foal.m.x,foal.m.y,floor(isle.cliff.x)+.5,floor(isle.cliff.y)+.5) check('a way to the cliff',way and #way>10)
    for _,q in ipairs(way) do for _=1,40 do local dx,dy=q[1]-h.x,q[2]-h.y local d=sqrt(dx*dx+dy*dy) if d<.4 then break end h.x,h.y=h.x+dx/d*min(d,.09),h.y+dy/d*min(d,.09) G.update(1/30,0,0) M.update(1/30) end if foal.fly then break end end
    for _=1,20 do if not foal.fly and not foal.won() then run(1) end end check('it jumps from the cliff',foal.fly or foal.won()) run(7) check('the hippogriff is a steed',h.steeds.hippogriff and foal.won() and shown and shown.a.who=='The Nest Cliff')
    h.shade=nil G.travel(fx,fy,true) clean() if not h.mount then G.ride() run(5) end check('the hero rides it',h.mount and h.mountPet and h.mountPet.mob=='hippogriff',h.mount)
    local text=M.pack() M.unpack(assert(M.parse(text))) h=G.hero check('it is in the save',h.steeds.hippogriff)
  end
  -- A save in the flight over the sea keeps it too.
  start(100) h.flags.elves_foal,h.flags.elves_foal_won=3,true do local text=M.pack() M.unpack(assert(M.parse(text))) h=G.hero check('a load brings the hippogriff',h.steeds.hippogriff) end

  -- The Book of Names -----------------------------------------------------------------------------------------
  start(0) F.pay(60) do
    local pages=B.pages() check('pages',#pages>=2) local n,total=B.count() check('no page is known',n==0 and total>=10,n..' of '..total)
    for _,p in ipairs(pages) do for _,r in ipairs(p.rows) do check('a row of the book',r.text and r.sign and r.against and (X.creatures[r.id] or r.look),r.id) check('a picture',require 'cast'[r.look or X.creatures[r.id].look] or type(X.creatures[r.id] and X.creatures[r.id].look)=='table',r.id) end end
    local stag=B.row.dark_stag local l=F.leaves() check('shut for a stranger',not B.read(stag) and F.leaves()==l) rep(10) check('a guest reads',B.read(stag) and F.leaves()==l-4 and B.knows(stag) and G.knowsName 'dark_stag' and B.trueName(stag)=='Eskerin') check('one time',not B.read(stag))
    local beetle=B.row.blight_beetle check('no line without a victory',not B.write(beetle)) goto_(47.5,66.5) G.kill(foe('blight_beetle',3,0),h) check('a victory',B.canWrite(beetle) and B.write(beetle) and B.knows(beetle) and B.free()==1 and not B.canWrite(beetle)) l=F.leaves() check('a free page',B.read(B.row.ogre) and B.free()==0 and F.leaves()==l)
    local w=win('elfnames') for t=1,#w.tabs do w.tab=t for _,r in ipairs(w.rows(w,t)) do w.detail(r,w) w.hints(r) end end
    local text=M.pack() M.unpack(assert(M.parse(text))) h=G.hero check('the book is in the save',B.knows(B.row.ogre) and B.wrote(B.row.blight_beetle) and G.knowsName 'dark_stag')
    shown=nil M.do_.elves_names() check('the lectern opens the book',shown and shown.name=='elfnames')
  end
  -- The four counters stand in the book.
  do local t='' for _,p in ipairs(B.pages()) do for _,r in ipairs(p.rows) do t=t..' '..r.against:lower() end end for _,k in ipairs{'wine','beans','name','light','fire'} do check('the book teaches '..k,t:find(k)) end end

  -- Saves --------------------------------------------------------------------------------------------------------
  start(57) F.pay(12) J.accept(J.by.page) J.accept(J.by.beetles) h.flags.elves_c_beetles=3
  do
    local text=M.pack() start(0) M.unpack(assert(M.parse(text))) h=G.hero
    check('a save keeps the favour, the leaves and the jobs',G.rep 'elf'==57 and F.leaves()==12 and J.runs 'page' and J.count 'beetles'==3)
    local old=M.parse(text) old.hero.rep=nil for k in pairs(old.hero.flags) do if k:sub(1,6)=='elves_' then old.hero.flags[k]=nil end end M.unpack(old) h=G.hero check('a save from before this part',G.rep 'elf'==0 and F.level()==1) run(.5)
    local bad=M.parse(text) bad.hero.rep='x' M.unpack(bad) h=G.hero check('a damaged favour',G.rep 'elf'==0) bad=M.parse(text) bad.hero.rep={elf=1e9} M.unpack(bad) h=G.hero check('a favour out of the limits',G.rep 'elf'==200)
  end
  -- A hero who goes through the isle at each hour, with and without favour.
  math.randomseed(7)
  for k=1,16 do start(({0,10,40,100})[k%4+1]) G.spawnT=0 for _,q in ipairs(J.list) do if k%2==0 then J.accept(q) end end local x,y=G.place(20+math.random(60),24+math.random(60)) if (x-52)^2+(y-52)^2<44^2 then G.travel(x,y,true) hour(k*3%24) for _=1,8*30 do h.hp=h.max G.update(1/30,math.random(-1,1),math.random(-1,1)) M.update(1/30) end check('the hero stays on free ground',h.shade or World.clear(h.x,h.y,.2,h.boat),h.x..','..h.y) end end
  -- The map goals and the journal.
  start(10) J.accept(J.by.page) run(.1) do goto_(47.5,66.5) run(.2) local l=U.goals() local ok for _,q in ipairs(l) do ok=ok or q.name=='The song page' end check('the map shows the page',ok) check('the journal',#pack.page()>=4) end
  -- Each sound of the pack exists and is small.
  local families={} pack.voices({},families)
  for id,f in pairs(families) do for part,q in pairs(f) do if type(q)=='table' then check('the sound '..id..'_'..part,q.len+(q.tail or 0)<=2.6 and Specs[id..'_'..part]) end end end
  for name in pairs(heard) do check('a sound '..name,Specs[name]) end
  G.open,G.sound,love=open,sound,before
end

-- The limits for the speed ------------------------------------------------------------------
function A.limits(kit)
  kit.limits.rotten_treant,kit.limits.dark_stag,kit.limits.silver_stag=140,140,140
  for i=1,3 do kit.limits['hippogriff_foal_'..i]=200 end
end
return A
