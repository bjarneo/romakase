-- The rules test of the old tales of the bamboo land and the lantern isles.
return function(kit)
  local G,M,X,D,World,check,new,clean=kit.G,kit.M,kit.X,kit.D,kit.World,kit.check,kit.new,kit.clean
  local function part(name) return require('more.east.'..name) end
  local C,B,Dead,Tree,Ram,Kappa,Oni,Ushi,Kara,Fair,N=part 'core',part 'bow',part 'jiangshi',part 'penghou',part 'xiezhi',part 'kappa',part 'oni',part 'ushi',part 'karakasa',part 'market',part 'words'
  local floor,min,max,abs,sqrt,pi,cos,sin=math.floor,math.min,math.max,math.abs,math.sqrt,math.pi,math.cos,math.sin
  local places=World.places
  local P=places.east
  local h=kit.hero()
  local STEP=1/30
  local function step(ix,iy) G.update(STEP,ix or 0,iy or 0) M.update(STEP) end
  -- Let the game run. each(t) can stop it, and the hero cannot fall.
  local function run(t,each,ix,iy) for i=1,floor(t*30+.5) do G.spawnT=1e9 step(ix,iy) if each and each(i*STEP) then return i*STEP end end end
  local function safe(t,each,ix,iy) return run(t,function(at) h.hp,h.stam,h.mana,h.poison=h.max,h.maxStam,h.maxMana,nil return each and each(at) end,ix,iy) end
  local Sky=require 'sky'
  -- Set the hour of the sun, not the hour of the clock, because the nights are longer in winter.
  local function hour(v)
    local day=floor(G.clock/G.DAY)*G.DAY
    local best,at=1e9
    for k=0,1439 do local d=abs(Sky.solar(day+k)-v) if d<best then best,at=d,day+k end end
    G.clock=at
  end
  local function go(x,y,v)
    if v then hour(v) end
    if h.shade then G.revive() end
    G.travel(x,y,true) clean() h.x,h.y=x,y h.z=World.z(x,y) h.cool,h.roll,h.root,h.gather,h.hop,h.stun,h.rollX=0,0,0,nil,nil,0,nil
    h.hp=h.max
    Sky.load(G.weather,{kind='clear',t=1e6,land=1})
  end
  local said={}
  local say=G.say
  G.say=function(s,c) said[#said+1]=s return say(s,c) end
  local function heard(text) for i=#said,1,-1 do if said[i]:find(text,1,true) then return true end end end
  local function quiet() for i=#said,1,-1 do said[i]=nil end end
  local open=G.open
  local window,arg
  G.open=function(name,a) window,arg=name,a end
  local function answer(yes) local a=arg window,arg=nil,nil if yes and a.ask then a.ask() elseif a.done then a.done() end end
  local function strong() kit.strong() h.gear.weapon=G.item('longsword',1,{mat='iron'}) G.recalc() h.hp,h.stam,h.mana=h.max,h.maxStam,h.maxMana end
  local function fresh() h=new() strong() clean() quiet() window,arg=nil,nil Fair.fair(nil) end
  local function focus() G.findFocus() return G.focus end
  local function use(why,label) local f=focus() check('the action '..why,f and f.kind=='east' and (not label or f.label==label),f and (f.kind..' '..tostring(f.label))) M.do_.east(f) return f end
  local function beside(q,r) for d=1.1,r or 2.2,.15 do for k=0,31 do local x,y=q.x+.5+cos(k*pi/16)*d,q.y+.5+sin(k*pi/16)*d if World.clear(x,y,.27) and World.sight(x,y,q.x+.5+cos(k*pi/16)*.9,q.y+.5+sin(k*pi/16)*.9) then h.x,h.y=x,y h.z=World.z(x,y) G.face(h,q.x+.5,q.y+.5) return end end end error('no place beside '..q.x..','..q.y) end
  local function has(l,v) for _,q in ipairs(l) do if q==v then return true end end end
  local function reload()
    local s=M.parse(M.pack())
    check('the save is a table',type(s)=='table')
    fresh() M.unpack(s) h=G.hero clean()
  end
  local function item(id) for _,it in ipairs(h.pack) do if it.id==id then return it end end end
  -- A free field for the fights.
  local fx,fy
  for y=440,486 do for x=40,96 do
    local ok=not fx
    for b=-5,6 do for a=-5,6 do if ok and a*a+b*b<27 and World.block[World.at(x+a,y+b)]>0 then ok=false end end end
    if ok then fx,fy=x+.5,y+.5 end
  end end
  check('a free field for the fights',fx)
  local function away(m,d) m.x,m.y=G.place(h.x+d,h.y,m.r) m.z=World.z(m.x,m.y) m.hx,m.hy=m.x,m.y end

  -- Rows ------------------------------------------------------------------------------------------
  fresh()
  local cast=require 'cast'
  local text=io.open('games/thornkeep/atlas.lua'):read('*a')
  local function pic(s) return text:find('\n@?'..s..' ') and true end
  for _,id in ipairs{'jiangshi','jiangshi_old','penghou','xiezhi','kappa','oni_red','oni_blue','oni_chief','ushi_oni','karakasa','karakasa_friend','east_thief'} do
    local c=X.creatures[id]
    check('the creature '..id,c and cast[c.look or id],c and c.look)
    for _,k in ipairs(c.drops or {}) do check(id..' drops '..k[1],X.items[k[1]]) end
    if id~='xiezhi' and id~='karakasa_friend' then check('the deeds of '..id,c.deeds and #c.deeds>0) end
    for _,d in ipairs(c.deeds or {}) do check('a sweep cuts',d.act~='sweep' or d.cut and d.cut~=0,id) end
  end
  for _,k in ipairs{'red_beans','cucumber','jade_cicada','rooster_whistle','bark_charm','east_purse','oni_club','old_paper','skewer','rice_ball','lantern_cake','paper_lantern','fox_mask','oni_mask','frog_mask'} do
    check('the item '..k,X.items[k] and #(X.items[k].text or '')>10) check('the picture of '..k,pic(X.items[k].icon) and pic('i_'..k))
  end
  for _,k in ipairs{'coffin','coffin_open','oldcamphor','oldcamphor_red','eastsign','stall_shut_1','stall_open_3','paperlantern','paperlantern_lit','marketdrum','oldumbrella','clubrack','loot_pile','east_bean_1','east_shade_2','east_glow'} do check('the picture '..k,pic(k)) end
  check('beans and cucumbers in the towns',has(X.shops.goods.sell,'red_beans') and has(X.shops.goods.sell,'cucumber'))
  check('the quick items',has(M.quickList,'red_beans') and has(M.quickList,'cucumber') and has(M.quickList,'rooster_whistle'))
  for _,r in ipairs{'east_cook','east_farmer','east_lampman','east_stranger'} do for _,id in ipairs(X.shops[r].sell) do check(r..' sells '..id,X.items[id]) end end
  local page for _,q in ipairs(X.names) do if q.id=='east' then page=q end end
  check('a page of the Book of Names',page and #page.rows==7)
  for _,r in ipairs(page.rows) do check('the row of '..r.id,r.name and r.text and #r.text<170 and cast[r.look] and type(r.have)=='function' and r.sign and r.against and r.source,#(r.text or '')) check(r.id..' is unknown at the start',not r.have()) end
  local book for _,q in ipairs(X.book) do if q.id=='east' then book=q end end
  check('a page of the Book of Deeds',book and #book.rows==12)
  for _,r in ipairs(book.rows) do check('the deed '..r.id,not r.have() and pic(r.icon),r.icon) end
  local signs=0
  for _,q in ipairs(P.finds) do
    check('an action for '..q.key,q.run and C[q.key]==q)
    if q.act=='read' then signs=signs+1 check('a text for '..q.key,N.signs[q.key] and #N.signs[q.key]>=2) for _,s in ipairs(N.signs[q.key]) do check('a short line on '..q.key,#s<120,s) end end
    local ok for b=-2,2 do for a=-2,2 do if World.clear(q.x+a+.5,q.y+b+.5,.27) then ok=true end end end
    check('the way to '..q.key,ok)
  end
  for k in pairs(N.signs) do check('a place for the text '..k,C[k]) end
  check('13 signs',signs==13,signs)
  for _,s in ipairs(N.rumours) do check('the news '..s:sub(1,20),has(X.rumours,s) and #s<150) end
  local homes={} for _,s in ipairs(places.spawns) do homes[s.k]=(homes[s.k] or 0)+1 end
  check('the homes',homes.jiangshi==3 and homes.jiangshi_old==1 and homes.xiezhi==2 and homes.kappa==3 and homes.oni_red==2 and homes.oni_blue==1 and homes.oni_chief==1 and homes.ushi_oni==4 and homes.karakasa==5)
  local function region(x,y) return (places.regions[World.region[World.at(x,y)]] or {}).name end
  check('the coffins stand on Cloudstair',region(P.coffins[1].x,P.coffins[1].y)==region(606,258),region(P.coffins[1].x,P.coffins[1].y))
  check('two old trees in Elder Weald',region(P.trees[1].x,P.trees[1].y)=='Elder Weald' and region(P.trees[2].x,P.trees[2].y)=='Elder Weald',region(P.trees[2].x,P.trees[2].y))
  check('the brook is on the Lantern Isles',region(floor(P.brook.shore[1]),floor(P.brook.shore[2]))=='Lantern Isles')
  check('the number of the new cave',P.cave.number==20 and places.dungeons[20].name=='Salt Mouth')
  -- No foe has its home close to the square.
  for _,s in ipairs(places.spawns) do local c=X.creatures[s.k] if c and (c.side=='foe' or c.side=='hunter') and s.y<D.LAND and not s.on then check('no foe lives near the market',(s.x-P.market.x)^2+(s.y-P.market.y)^2>=Fair.CALM^2,s.k..' '..s.x..','..s.y) end end

  -- The bow -----------------------------------------------------------------------------------------------
  go(fx,fy,12)
  do
    local told G.on('bow',function() told=(told or 0)+1 end)
    check('the hero bows',G.salute() and h.poseId=='bow' and told==1)
    check('one bow at a time',not G.salute())
    safe(1.3) check('and again',G.salute() and told==2)
    check('the figure knows the bow',(function() for _,v in ipairs(require('models').human.acts) do if v=='bow' then return true end end end)())
    safe(1.4)
  end
  -- An elf bows back, and the first bow of a day gives favour.
  do
    local e=G.person{role='elf_guard',name='Test Elf',look='elf_guard',x=floor(h.x)+3,y=floor(h.y),roam=0}
    e.x,e.y=h.x+3,h.y e.root=9
    G.face(h,e.x,e.y)
    local before=G.rep and G.rep('elf') or 0
    local f=focus()
    check('a bow near an elf',f and f.kind=='east' and f.label=='Bow',f and f.label)
    M.do_.east(f) safe(1.5)
    check('the elf answers',(e.wordsT or 0)>0 or e.words)
    check('one point of favour',not G.rep or G.rep('elf')==before+1,G.rep and G.rep('elf'))
    f=focus() check('one bow for each elf and day',not (f and f.label=='Bow'))
  end

  -- The jiangshi ------------------------------------------------------------------------------------------------
  local coffin=Dead.coffins[2]
  local night=23
  local function dead(d) local m=G.spawn('jiangshi',h.x+(d or 5),h.y,{}) m.x,m.y=G.place(m.x,m.y,m.r) m.cool,m.ability=99,99 return m end
  do
    -- The hops. No hop ends in a wall, also in the middle of a wood and beside houses.
    local hops,bad,far,crouch=0,0,0,1e9
    for _,q in ipairs{{fx,fy},{coffin.x,coffin.y+4},{384.5,398.5},{P.trees[1].x+3.5,P.trees[1].y+2.5},{49.5,472.5},{606.5,264.5}} do
      go(q[1],q[2],night)
      h.x,h.y=G.place(h.x,h.y,.3)
      local m=dead(6) m.def=setmetatable({deeds=false},{__index=X.creatures.jiangshi}) m.def.deeds=nil m.deeds={}
      local last,start
      local a=0
      safe(24,function(t)
        -- The hero walks in a circle, so the dead man hears him.
        a=a+STEP*.7 step(cos(a),sin(a))
        local e=m.eastHop
        if e and e~=last then last=e hops=hops+1 start=G.time far=max(far,sqrt((e.x-m.x)^2+(e.y-m.y)^2)) crouch=min(crouch,e.t-G.time) if not World.clear(e.x,e.y,m.r) then bad=bad+1 end end
        -- In the air he can pass over a low stone.
        if not e and not World.clear(m.x,m.y,m.r-.02) then bad=bad+1 end
      end)
    end
    check('he hops',hops>60,hops)
    check('no hop ends in a wall',bad==0,bad)
    check('no hop is longer than 2 tiles',far<=2.001 and far>1.6,far)
    check('a crouch comes before each hop',crouch>.12,crouch)
  end
  do
    -- The breath.
    go(coffin.x,coffin.y+5,night) quiet()
    h.x,h.y=G.place(h.x,h.y,.3)
    local m=dead(5) m.deeds={}
    check('he finds a hero who moves',safe(3,function() return m.target==h end,.2,0),m.target)
    -- A hero who walks away and then stands still is lost.
    safe(.2,nil,-1,0)
    m.x,m.y=G.place(h.x+5,h.y,m.r)
    check('he loses a hero who stands still',safe(4,function() return m.target==nil end) and heard 'he cannot find your breath')
    local near=1e9
    m.x,m.y=G.place(h.x+6,h.y,m.r) m.east.hunt=0
    check('he does not find him again',not safe(4,function() near=min(near,G.dist(m,h)) return m.target==h and near>1.2 end),near)
    m.x,m.y=G.place(h.x+4,h.y,m.r)
    check('a step tells him where the hero is',safe(3,function() return m.target==h end,.3,0))
  end
  do
    -- The grip.
    go(fx,fy,night) quiet()
    local m=dead(1.4) m.target=h
    local grab for _,d in ipairs(m.def.deeds) do if d.id=='grab' then grab=d end end
    G.startDeed(m,grab,h,1.4)
    local hp=h.hp
    check('he takes hold',run(2,function() return m.hold=='drain' end),m.hold)
    run(1) check('he drinks the breath',h.hp<hp and h.stam<h.maxStam and (h.root or 0)>0,h.hp-hp)
    G.hurt(m,5,h,{}) check('a blow opens his hands',m.hold==nil and m.east.drain==nil)
  end
  do
    -- The coffin, the beans and the rooster.
    go(coffin.x,coffin.y+3,night) quiet()
    check('the gate is open at night',G.gates.east_dead{x=P.coffins[2].x+1,y=P.coffins[2].y+1})
    hour(12) check('and shut by day',not G.gates.east_dead{x=P.coffins[2].x+1,y=P.coffins[2].y+1}) hour(night)
    safe(.5) check('the coffin is open at night',World.name(World.at(coffin.x,coffin.y))=='coffin_open')
    h.pack[#h.pack+1]=G.item('red_beans',3)
    beside(C.coffin2)
    use('at the coffin','Lay red beans')
    check('the beans lie there',coffin.beans and G.count 'red_beans'==2 and heard 'He cannot go home')
    local m=dead(5) m.east=nil m.x,m.y=G.place(coffin.x+5,coffin.y+2,m.r) m.deeds={}
    safe(.2) check('it is his coffin',m.east and m.east.c==coffin)
    h.x,h.y=G.place(coffin.x-9,coffin.y+5,.3)
    G.clock=G.clock+G.DAY hour(4.6)
    local near=1e9
    safe(16,function() if m.gone then return true end near=min(near,sqrt((m.x-coffin.x)^2+(m.y-coffin.y)^2)) end)
    check('he cannot go into his coffin',not m.gone and not m.dead and near>1.72,near) check('he stands before the beans',heard 'cannot take one step more')
    hour(5.55)
    check('the rooster calls',safe(1.5,function() return heard 'A rooster calls' end))
    check('he falls for good',safe(5,function() return m.dead end) and Dead.done(coffin) and heard 'He rests now')
    check('a gift of the first one',item 'jade_cicada')
    safe(1) check('the lid is shut',World.name(World.at(coffin.x,coffin.y))=='coffin')
    hour(night) check('he does not come back',not G.gates.east_dead{x=P.coffins[2].x+1,y=P.coffins[2].y+1})
    -- Without beans he goes home.
    local c=Dead.coffins[3]
    go(c.x,c.y+8,night) h.x,h.y=G.place(h.x,h.y,.3) quiet()
    m=dead(3) m.east=nil m.x,m.y=G.place(c.x+4,c.y+1,m.r) m.deeds={} safe(.2)
    G.clock=G.clock+G.DAY hour(4.6)
    check('he goes home before the morning',safe(20,function() return m.gone end) and not m.dead)
    check('and he is not at rest',not Dead.done(c))
    hour(night+0) G.clock=G.clock+0
    check('the beans know the night',C.flag 'rested'==1)
  end
  do
    -- One that dies without beans comes back in the next night. The whistle calls the morning.
    fresh() coffin=Dead.coffins[2]
    go(coffin.x,coffin.y+4,night) h.x,h.y=G.place(h.x,h.y,.3)
    local m=dead(3) safe(.2) G.hurt(m,9999,h,{pure=true})
    check('he is dead for this night',m.dead and not Dead.done(coffin) and not G.gates.east_dead{x=P.coffins[2].x+1,y=P.coffins[2].y+1})
    G.clock=G.clock+G.DAY check('he comes back in the next night',G.gates.east_dead{x=P.coffins[2].x+1,y=P.coffins[2].y+1})
    clean() m=dead(4) safe(.2)
    h.pack[#h.pack+1]=G.item 'rooster_whistle' M.use(item 'rooster_whistle')
    check('the whistle sends him home',m.east.homeT and Dead.going(m.east)) check('it needs a moment',M.use(item 'rooster_whistle')==false)
    h.pack[#h.pack+1]=G.item('red_beans',2) h.beanT=0 Dead.lay(coffin) h.eastWhistle=0 M.use(item 'rooster_whistle')
    check('with beans the whistle ends it',safe(5,function() return m.dead end) and Dead.done(coffin))
    -- Beans in his face.
    clean() go(fx,fy,night) m=dead(2.5) m.east={hunt=0,searchT=9,sx=0,sy=0} m.target=h h.pack[#h.pack+1]=G.item('red_beans',2) h.beanT=0 G.face(h,m.x,m.y)
    M.use(item 'red_beans') check('he hides his face from beans',m.target==nil and m.poseId=='shy',m.poseId)
    -- The night ends far away from the coffin.
    fresh() local c=Dead.coffins[4] go(c.x,c.y+3,night) h.pack[#h.pack+1]=G.item('red_beans',2) safe(.5) Dead.lay(c) go(fx,fy) safe(.5) hour(8) G.clock=G.clock+G.DAY safe(1)
    check('the beans work without the hero',Dead.done(c) and heard 'fell before his beans')
  end

  -- The penghou -----------------------------------------------------------------------------------------------------
  fresh()
  do
    local t=Tree.trees[1]
    go(t.x,t.y+2.5,12) beside(C.tree1) quiet()
    h.pack[#h.pack+1]=G.item 'hatchet'
    local function thing() return World.name(World.at(t.x,t.y)) end
    use('at the old tree','Chop')
    check('red drops after the second blow',safe(6,function() return thing()=='oldcamphor_red' end) and t.blows==2 and heard 'Red drops')
    check('the work stops there',not h.gather)
    check('a hero who stops gets the dog in peace',safe(8,function() return t.m end) and t.m.side=='calm' and not t.m.target)
    check('and a gift',safe(4,function() return item 'bark_charm' end) and C.flag 'tree1' and C.flag 'stopped'==1)
    local m=t.m
    check('it goes back into the tree',safe(12,function() return m.gone end) and thing()=='oldcamphor')
    h.hp=h.max*.3 local f=focus() check('the bark',f and f.label=='Touch the bark',f and f.label) M.do_.east(f) check('the tree heals once a day',h.hp>h.max*.6) h.hp=h.max*.3 M.do_.east(f) check('only once',h.hp<h.max*.4)
    t=Tree.trees[3]
    go(t.x,t.y+2.5,12) beside(C.tree3)
    use('at the third tree','Chop') safe(6,function() return t.red end)
    use('to go on','Chop on')
    check('the third blow frees the dog',safe(3,function() return t.m end) and t.m.side=='foe' and t.m.target==h and thing()=='stump',thing())
    check('it fights',safe(14,function() return t.m.deed or t.m.wind end))
    -- A hero who leaves before the gift finds a tree that waits for him again.
    t=Tree.trees[2] go(t.x,t.y+2.5,12) beside(C.tree2)
    use('at the second tree','Chop') safe(6,function() return t.red end) safe(8,function() return t.m end)
    m=t.m G.drop(m) for i=#G.mobs,1,-1 do if G.mobs[i]==m then table.remove(G.mobs,i) end end
    safe(.2) check('no gift is lost',not C.flag 'tree2' and not t.m and not t.red and thing()=='oldcamphor',thing())
  end

  -- The xiezhi ----------------------------------------------------------------------------------------------------------
  fresh()
  do
    local g=P.gates[1]
    local function ram() clean() local m=G.spawn('xiezhi',g.x,g.y,{hx=g.x,hy=g.y}) return m end
    go(g.x,g.y+3,12) h.x,h.y=G.place(g.x,g.y+2.5,.3)
    local m=ram() h.honour=0 C.set('thief_day',C.today()) local hp=h.hp
    check('it looks at the hero',safe(6,function() return heard 'nods' end))
    check('the horn shines',m.shine)
    check('it never touches an innocent hero',not run(12,function() return m.deed or m.angry==h end) and h.hp>=hp-.01)
    G.hurt(m,50,h,{}) check('a blow does nothing to it',m.hp==m.max) run(4) check('and it does not strike back',h.hp>=hp-.01)
    fresh() go(g.x,g.y+3,12) h.x,h.y=G.place(g.x,g.y+3.5,.3) h.honour=-50
    m=ram() hp=h.hp
    check('it rams a hero with low honour',run(8,function() return m.deed and m.deed.row.id=='ram' end) and heard 'It knows what you did')
    check('the scrape warns for one second',m.deed.time>=1)
    run(3) check('the blow hurts',h.hp<hp,h.hp) hp=h.hp
    check('one blow for one visit',not run(8,function() return m.deed end))
    local f=(function() h.x,h.y=G.place(m.x,m.y+1.3,.3) return focus() end)()
    check('the hero can stand before it',f and f.label=='Stand before it',f and f.label)
    -- A thief comes to the gate.
    fresh() go(g.x,g.y+3,12) h.x,h.y=G.place(g.x+1,g.y+4,.3) m=ram() local thief
    check('a traveller comes',safe(30,function() for _,q in ipairs(G.mobs) do if q.mob=='east_thief' then thief=q return true end end end) and thief.side=='calm' and thief.name=='Traveller')
    check('the ram finds the thief',safe(24,function() return thief.side=='foe' or thief.dead end))
    check('and it rams him',safe(24,function() return thief.hp<thief.max or thief.dead end))
    check('the guard work ends',safe(30,function() return thief.dead end) and C.flag 'thieves'==1)
    -- An innocent hero who stands between the ram and a thief gets nothing.
    clean() m=ram() m.side='ally' run(.1) m.east.judged=G.time m.x,m.y=G.place(g.x,g.y,m.r)
    thief=G.spawn('east_thief',m.x+4,m.y+3,{side='calm'}) thief.x,thief.y=G.place(thief.x,thief.y,.3) thief.root=9
    h.x,h.y=(m.x+thief.x)/2,(m.y+thief.y)/2 h.hp=h.max hp=h.hp m.pose=0 m.east.sentence=thief
    check('the ram runs at the thief',run(2,function() thief.root=9 return m.deed end) and thief.side=='foe')
    thief.cool,thief.ability=99,99
    run(2.2,function() thief.deed,thief.wind,thief.cool,thief.root=nil,nil,99,9 end) check('the hero in its way is safe',h.hp>=hp-.01 and thief.hp<thief.max,h.hp-hp)
    -- Nobody thanks the hero for a blow at a traveller whom the ram did not judge.
    clean() local n,honour=C.flag 'thieves',h.honour thief=G.spawn('east_thief',h.x+1,h.y,{side='calm',eastGate=g}) G.hurt(thief,999,h,{pure=true}) check('no thanks for a blow at a traveller',thief.dead and C.flag 'thieves'==n and h.honour<honour-8,h.honour-honour)
    m=ram() run(.1)
    -- It rams raiders.
    local o=G.spawn('orc',g.x+5,g.y+3,{raid=true,alert=60}) o.x,o.y=G.place(o.x,o.y,.3)
    check('it fights raiders',safe(20,function() return o.hp<o.max end) and m.side=='ally')
  end

  -- The kappa --------------------------------------------------------------------------------------------------------------
  fresh()
  do
    local s=P.brook.shore
    local function swim() clean() local q=P.brook.spots[1] return G.spawn('kappa',q[1],q[2],{}) end
    go(s[1],s[2],12) local m=swim()
    check('it swims',m.boat and m.east.st=='swim' and m.hold=='swim')
    check('it comes out of the water',safe(12,function() return m.east.st=='land' end) and not m.boat and World.clear(m.x,m.y,m.r),m.east.st)
    check('it greets with a stamp',safe(4,function() return Kappa.greeting(m) end) and m.poseId=='threat',m.poseId)
    check('it does not fight in its greeting',not m.deed and not m.wind)
    local f=focus() check('the bow comes before the blow',f and f.label=='Bow' and f.soon(f),f and f.label)
    M.act() check('the button bows',h.poseId=='bow',h.poseId)
    check('it bows too',m.poseId=='bow' and m.east.weak)
    check('the water runs out',safe(2,function() return m.extra==1 end) and heard 'The water runs out')
    local from=G.time safe(1) check('it is weak',m.hold=='weak')
    local hp=m.hp G.hurt(m,10,h,{pure=true}) check('a blow hurts it twice as much',abs(hp-m.hp-20)<.1,hp-m.hp)
    safe(9,function() return not m.east.weak end)
    check('it is weak for 6 seconds',abs(G.time-from-Kappa.WEAK)<1.2,G.time-from)
    check('it fills its dish again',m.extra==0 and m.poseId=='refill')
    check('it wrestles',safe(14,function() return m.deed or m.wind end))
    -- A hero who walks away has no greeting, so he stays beside it.
    check('it greets again after some time',safe(16,function() if G.dist(m,h)>4.5 then h.x,h.y=G.place(m.x+2.5,m.y+1,.3) end return Kappa.greeting(m) end))
    -- Poison does not end the greeting. A blow does.
    G.hurt(m,1,nil,{pure=true}) check('poison is not rude',Kappa.greeting(m))
    -- A blow in the greeting makes it angry. A cucumber ends the fight.
    G.hurt(m,1,h,{pure=true}) check('a blow ends the greeting',not Kappa.greeting(m) and heard 'finds that rude')
    h.pack[#h.pack+1]=G.item('cucumber',3)
    M.use(item 'cucumber') check('a cucumber brings peace',m.side=='calm' and m.poseId=='eat' and G.count 'cucumber'==2 and C.flag 'kappa')
    local hp2=h.hp check('it does not fight any more',not run(8,function() return m.deed or m.wind end) and h.hp>=hp2-.01)
    h.x,h.y=G.place(m.x+1,m.y+.8,.3) safe(.2)
    f=focus() check('the hero can talk to it',f and f.label=='Talk',f and f.label) M.do_.east(f) check('it says something',window=='say') answer()
    check('it teaches the trick for bones',C.flag 'bones')
    h.hp=20 local function bind() h.hp,h.bandage=20,.2 run(.4) return h.hp-20 end
    local with=bind() C.set('bones',nil) local without=bind() check('a bandage gives 60 percent more',with/without>1.5 and with/without<1.72,with/without)
    C.set('bones',true)
    M.do_.east(f) answer() check('a gift of fish',G.count 'fish'==3)
    M.use(item 'cucumber') check('one cucumber for one day',G.count 'cucumber'==2 and heard 'enough')
    check('it goes back into the water',(function() h.x,h.y=G.place(s[1]+14,s[2]+6,.3) return safe(10,function() return m.east.st=='swim' and m.boat end) end)())
    check('and a new one is a friend',swim().side=='calm')
    -- A rider gets down and bows.
    C.set('kappa',nil) go(s[1],s[2],12) m=swim() h.mount=1
    check('it greets a rider',safe(16,function() return Kappa.greeting(m) end))
    f=focus() check('a rider can bow',f and f.label=='Bow',f and f.label) M.act()
    check('he gets down first',safe(1.2,function() return m.east.weak end) and not h.mount and h.poseId=='bow',h.poseId)
    h.mount=nil
    -- Without a kappa, a cucumber is food.
    go(fx,fy,12) h.stam=0 local n=G.count 'cucumber' check('a cucumber is food',M.use(item 'cucumber') and G.count 'cucumber'==n-1 and h.stam>=30)
  end

  -- The oni -----------------------------------------------------------------------------------------------------------------
  fresh()
  do
    go(P.rock.beach[1],P.rock.beach[2],12)
    local function oni(d) clean() local m=G.spawn('oni_red',h.x+(d or 3),h.y,{target=h,alert=30}) m.met=true return m end
    go(fx,fy,12)
    local m=oni(3)
    local crack=m.def.deeds[1]
    G.startDeed(m,crack,h,3) local k=m.deed.marks[1]
    check('the crack runs 4 tiles',k.form=='line' and k.r>=4 and k.time>=1.1,k.r) check('he lifts the club',m.poseId=='heavy')
    local x,y=m.x+m.fx*4.2,m.y+m.fy*4.2 h.x,h.y=x,y local hp=h.hp
    run(1.4) check('it hurts at 4 tiles',h.hp<hp,h.hp-hp)
    -- Beans.
    m=oni(2.5) h.pack[#h.pack+1]=G.item('red_beans',5) G.face(h,m.x,m.y) h.beanT=0 G.startDeed(m,crack,h,2.5)
    M.use(item 'red_beans')
    check('beans break off his blow',not m.deed and m.hold=='cover') local from=G.time
    hp=m.hp G.hurt(m,10,h,{pure=true}) check('he is open',abs(hp-m.hp-15)<.1,hp-m.hp)
    check('he does nothing for 2 seconds',not safe(1.8,function() return m.deed or m.wind end))
    safe(2,function() return m.hold~='cover' end) check('then he looks again',abs(G.time-from-Oni.COVER)<.15,G.time-from)
    h.beanT=0 G.face(h,m.x,m.y) M.use(item 'red_beans') check('the second bag comes too soon',m.hold~='cover')
    check('he sleeps from strong wine',type(X.creatures.oni_red.drinks)=='number')
    check('the club of the chief',X.creatures.oni_chief.drops[1][1]=='oni_club')
    -- The band rests on its rock until it sees somebody.
    go(P.rock.camp[1]+8,P.rock.camp[2]+8,12) h.x,h.y=G.place(h.x,h.y,.3) clean()
    m=G.spawn('oni_blue',P.rock.camp[1]-2,P.rock.camp[2]-4,{})
    check('the band sits or dances',safe(120,function() return m.hold=='sit' or m.hold=='dance' end),m.hold)
    h.x,h.y=G.place(m.x+3,m.y+3,.3) check('it sees the hero',safe(8,function() return m.target==h end) and m.hold~='sit')
    -- Pirates land on the rock, and both bands fight.
    clean() m=G.spawn('oni_red',P.rock.camp[1]+1,P.rock.camp[2]+3,{})
    local s for _,q in ipairs(places.spawns) do if q.on=='east_pirates' then s=q end end
    check('pirates come to the rock',s)
    h.x,h.y=G.place(P.rock.camp[1]-10,P.rock.camp[2]+9,.3)
    local p=G.spawn('pirate_deckhand',m.x+3,m.y+2,{spawner=s}) p.x,p.y=G.place(p.x,p.y,.3)
    check('the oni and the pirates fight',safe(25,function() return p.dead or p.hp<p.max or m.hp<m.max end),(m.clan or '')..' '..(p.clan or ''))
    if not p.dead then G.drop(p) for i=#G.mobs,1,-1 do if G.mobs[i]==p then table.remove(G.mobs,i) end end end
    safe(1.2) check('the clans end with the fight',m.clan==nil)
    -- The raid on the harbour.
    fresh() h.fame=300 h.flags.captain_next=1e9 local l=Oni.harbours[1] go(l.x-3,l.y,12) clean() G.raidT=1e9 quiet()
    check('no raid at the first visit',not safe(6,function() return G.raidOn end) and C.flag 'raid_next')
    h.play=C.flag 'raid_next'+1 G.quiet=20
    check('the band raids the harbour',safe(20,function() G.quiet=20 return G.raidOn end) and Oni.raid and heard 'Oni wade out of the sea')
    local n=0 for _,q in ipairs(G.mobs) do if q.def.oni then n=n+1 check('each oni stands on land',World.clear(q.x,q.y,.2)) end end check('5 oni',n==5,n)
    for i=#G.mobs,1,-1 do if G.mobs[i] and G.mobs[i].raid then G.hurt(G.mobs[i],9999,h,{pure=true}) end end
    check('the raid is over',safe(3,function() return not Oni.raid end) and C.flag 'raid_won'==1 and G.count 'red_beans'>=5 and not G.raidOn)
    check('the next raid comes later',C.flag 'raid_next'>h.play+4*G.DAYTIME)
    -- The second harbour stands above the water. A hero who leaves gets no thanks.
    local t for _,q in ipairs(places.towns) do if q.name=='Reedholm' then t=q end end
    local beans=G.count 'red_beans'
    go(t.x+.5,t.y+.5,12) clean() h.play,G.quiet,G.raidT=C.flag 'raid_next'+1,20,1e9
    check('the band raids Reedholm too',safe(3,function() G.quiet=20 return G.raidOn end) and heard 'the water at Reedholm')
    n=0 for _,q in ipairs(G.mobs) do if q.def.oni then n=n+1 check('each oni stands on the planks',World.clear(q.x,q.y,.2)) end end check('5 oni at Reedholm',n==5,n)
    local close=safe(40,function() for _,q in ipairs(G.mobs) do if q.def.oni and G.dist(q,h)<6 then return true end end end) check('they find the way into the town',close)
    go(fx,fy) clean() safe(1.5) check('a hero who leaves gets no thanks',not Oni.raid and not G.raidOn and C.flag 'raid_won'==1 and G.count 'red_beans'==beans)
  end

  -- The ushi-oni --------------------------------------------------------------------------------------------------------------
  fresh()
  do
    go(fx,fy,12)
    local function ushi(d) clean() local m=G.spawn('ushi_oni',h.x+(d or 3),h.y,{target=h,alert=30}) m.met=true m.deeds={} m.cool=99 return m end
    local m=ushi(3)
    local s=C.shadow(m) check('the shadow has a length',abs(sqrt((s.x-h.x)^2+(s.y-h.y)^2)-C.REACH)<.01)
    hour(8) local a=C.shadow(m).x-h.x hour(17) check('the shadow turns with the sun',abs(C.shadow(m).x-h.x-a)>.5,C.shadow(m).x-h.x-a)
    hour(12)
    check('it marks a line at the shadow',safe(12,function() return m.deed and m.deed.row.id=='tongue' end) and heard 'It points at your shadow')
    local k=m.deed.marks[1] s=C.shadow(m) check('the line lies on the shadow',G.inMark(k,s.x,s.y,.05))
    check('the fever comes',run(2,function() return Ushi.fevered() end) and heard 'fever',Ushi.fever)
    clean()
    h.hp=h.max*.4 Ushi.top=h.hp local hp=h.hp
    G.heal(50) run(1) check('no wound heals',h.hp<=hp+.01,h.hp-hp)
    h.pack[#h.pack+1]=G.item('heal_potion',2) h.potionT=0 M.use(item 'heal_potion') run(.2) check('also no potion helps',h.hp<=hp+.01)
    local t=run(25,function() return not Ushi.fevered() end) check('the fever ends after 20 seconds',t and t>17 and t<20,t)
    hp=h.hp G.heal(20) check('then wounds heal',h.hp>hp+15)
    Ushi.infect(h) h.pack[#h.pack+1]=G.item('cure_potion',1) h.potionT=0 M.use(item 'cure_potion') check('a cure ends the fever',not Ushi.fevered())
    -- A long sleep ends the fever, and the health of the morning stays.
    h.hp=5 Ushi.infect(h) run(.1) G.quiet=20 M.sleep() run(.2) check('a sleep ends the fever',not Ushi.fevered() and h.hp>=h.max-1,h.hp) hour(12)
    -- A hero who takes his shadow away is safe, also when the body stands in the line.
    m=ushi(3) m.eastLick=0 safe(6,function() return m.deed end)
    local dx,dy=m.fx,m.fy s=C.shadow(m) local px,py=s.x-h.x,s.y-h.y
    -- Stand on the line with the body, so that the shadow falls beside it.
    local best for r=1.4,4,.2 do local x,y=m.x+dx*r,m.y+dy*r if World.clear(x,y,.26) and not G.inMark(m.deed.marks[1],x+px,y+py,.3) then best={x,y} end end
    if best then h.x,h.y=best[1],best[2] end hp=h.hp
    run(2) check('the body in the line gets nothing',best and not Ushi.fevered() and h.hp>=hp-.01,h.hp-hp)
    -- The wine.
    m=ushi(4) m.deeds=nil h.pack[#h.pack+1]=G.item('strong_wine',1) M.use(item 'strong_wine')
    check('it drinks the wine',safe(14,function() return m.poseId=='drink' end)) check('it is calm',safe(6,function() return m.side=='calm' and m.hold=='calm' end) and Ushi.calm(m))
    check('it does nothing to the hero',not run(10,function() return m.deed or m.wind end))
    G.clock=G.clock+1300 safe(1) check('still calm after 21 hours',m.side=='calm') G.clock=G.clock+200 safe(1) check('one day later it is awake',m.side=='foe')
  end

  -- The karakasa -----------------------------------------------------------------------------------------------------------------
  fresh()
  do
    go(fx,fy,night)
    check('no umbrella in a dry night',not G.gates.east_rain()) Sky.load(G.weather,{kind='rain',t=1e6,land=1}) G.weather.show='rain' check('they come in the rain',G.gates.east_rain()) hour(12) check('but not by day',not G.gates.east_rain()) hour(night)
    local m=G.spawn('karakasa',h.x+5,h.y,{}) m.x,m.y=G.place(m.x,m.y,m.r)
    local hops,last=0
    local px,py
    local t=safe(20,function() if m.east and m.east.hops~=last then last=m.east.hops hops=max(hops,last) end if m.deed and m.deed.row.id=='snap' then return true end end)
    check('three hops, and then the snap',t and hops>=3,hops)
    check('the snap pushes',m.deed.marks[1].hit.push>=2.5 and m.deed.marks[1].time>=.7)
    check('it opens',run(2,function() return Kara.opened(m) end) and m.hold=='float')
    local fx1,fy1=m.fx,m.fy h.x,h.y=G.place(m.x-m.fx*2,m.y-m.fy*2,.3)
    safe(.4) local top=m.hop or 0 safe(1.3) check('it cannot turn',abs(m.fx-fx1)+abs(m.fy-fy1)<.01 and Kara.opened(m)) check('it floats down',(m.hop or 0)<top-8)
    local hp=m.hp check('the open paper stops an arrow',G.hurt(m,20,h,{arrow=true})==0 and m.hp==hp)
    G.hurt(m,10,h,{pure=true}) check('a blow from behind is strong',abs(hp-m.hp-17)<.1,hp-m.hp) hp=m.hp
    h.x,h.y=m.x+m.fx,m.y+m.fy G.hurt(m,10,h,{pure=true}) check('the paper takes a blow from the front',abs(hp-m.hp-3)<.1,hp-m.hp)
    check('it closes again',safe(4,function() return not Kara.opened(m) end)) hp=m.hp check('a closed one feels an arrow',G.hurt(m,20,h,{arrow=true})>0)
    -- The friend.
    clean() go(Kara.place.x,Kara.place.y+3,12) beside(C.umbrella)
    use('at the broken umbrella','Repair') check('it needs fabric and wood',heard 'You need 2 Fabric')
    h.pack[#h.pack+1]=G.item('fabric',2) h.pack[#h.pack+1]=G.item('log',1) use('to repair it','Repair')
    check('the umbrella wakes up',safe(5,function() return C.flag 'umbrella' end) and Kara.pal and Kara.pal.side=='ally' and G.count 'fabric'==0)
    local pal=Kara.pal
    safe(2) h.x,h.y=G.place(h.x+7,h.y+3,.3) check('it follows',safe(12,function() return G.dist(pal,h)<2.4 end),G.dist(pal,h))
    Sky.load(G.weather,{kind='rain',t=1e6,land=1})
    check('it hangs over the hero in the rain',safe(8,function() G.quiet=20 return pal.east.over and (pal.hop or 0)>Kara.OVER-3 end),pal.hop)
    run(.5) h.hp=h.max*.5 local a=h.hp run(2) check('a dry hero rests better',h.hp>a+4,h.hp-a)
    Sky.load(G.weather,{kind='clear',t=1e6,land=1})
    G.weather.show='clear' check('it comes down after the rain',safe(6,function() return not pal.east.lift end))
    local w=G.spawn('wolf',h.x+1,h.y,{target=h,alert=20}) G.quiet=0 pal.x,pal.y=h.x+.6,h.y+.4
    check('it helps in a fight',safe(9,function() w.target=h return Kara.opened(pal) end)) 
    -- The foe lives on, and the friend goes on after its blow.
    w.max=1e6 w.hp=1e6 safe(6,function() w.target=h end) check('it goes on after its snap',not pal.dead and not pal.deed)
    check('foes leave it alone',not G.hostile(w,pal)) clean() Kara.pal=nil
    reload() safe(1.5) check('the friend stays after a load',C.flag 'umbrella'==1 and Kara.pal and World.name(World.at(Kara.place.x,Kara.place.y))~='oldumbrella')
  end

  -- The night market -----------------------------------------------------------------------------------------------------------
  fresh()
  do
    local q=P.market
    local function name(l) return World.name(World.at(l[1],l[2])) end
    local days=0
    for d=0,7 do G.clock=d*G.DAY+20*60 local v=Fair.time() if v then days=days+1 check('each fourth day',d%4==3,d) end G.clock=d*G.DAY+12*60 check('never at noon',not Fair.time()) end
    check('2 evenings in 8 days',days==2,days)
    G.clock=3*G.DAY+17*60 go(q.x+.5,q.y+5.5) safe(1) quiet()
    check('shut in the afternoon',not G.marketOpen() and name(q.stalls[1])=='stall_shut' and name(q.lamps[1])=='paperlantern')
    G.clock=3*G.DAY+17.6*60
    check('the market opens',safe(3,function() return G.marketOpen() end) and name(q.stalls[1])=='stall_open' and name(q.lamps[1])=='paperlantern_lit' and heard 'The night market is open')
    G.populate(true) run(1)
    local who={} for _,m in ipairs(G.mobs) do if m.npc and m.npc.on=='east_market' then who[m.npc.role]=m end end
    for _,r in ipairs{'east_cook','east_farmer','east_lampman','east_stranger','east_drummer','east_dancer1','east_dancer4'} do check('the market has '..r,who[r] and cast[r]) end
    check('they dance',who.east_dancer1.hold=='dance' and who.east_drummer.hold=='drum')
    local a=who.east_dancer1 local x=a.x run(2) check('the circle turns',abs(a.x-x)>.2)
    -- No foe comes near it.
    local w=G.spawn('wolf',q.x+12,q.y+2,{target=h,alert=30}) w.x,w.y=G.place(w.x,w.y,.3)
    check('a wolf turns around',safe(6,function() return w.gone or (w.fear or 0)>0 end) and not run(4,function() return w.wind or w.deed end))
    G.nightT=0 run(1) check('the night sends nobody',G.nightT>4)
    -- The dance.
    beside{x=q.x,y=q.y} h.x,h.y=G.place(q.x+.5+1.7,q.y+.5+1.2,.3) G.face(h,q.x+.5,q.y+.5)
    use('to dance','Join the dance') check('the hero dances',run(9,function() return C.flag 'danced' end) and h.boost and h.boost.stat=='luck')
    M.do_.east(focus()) run(2) check('a step ends the dance',run(1,function() return not Fair.dance end,1,0) and C.flag 'danced'==1)
    -- The stranger buys and sells, and she is a fox.
    check('the shop of the stranger',X.shops.east_stranger and has(X.shops.east_stranger.sell,'rooster_whistle'))
    local wares=G.item 'longsword' check('she buys a sword',M.buys==nil or M.buys('east_stranger',wares))
    G.clock=4*G.DAY+1
    check('the market closes at midnight',safe(3,function() return not G.marketOpen() end) and name(q.stalls[1])=='stall_shut' and heard 'The lanterns go out')
    local left=0 for _,m in ipairs(G.mobs) do if m.npc and m.npc.on=='east_market' then left=left+1 end end check('everybody goes home',left==0,left)
    check('the stranger was a fox',heard 'The stranger was a fox' and Fair.tail)
    check('the fox leaves',safe(8,function() return not Fair.tail end))
    check('4 days until the next one',Fair.days()==3,Fair.days())
    -- A save in the open market.
    G.clock=7*G.DAY+20*60 safe(1) check('the second market',G.marketOpen()) reload() safe(1) check('it is still open after a load',G.marketOpen() and name(q.stalls[2])=='stall_open')
    -- The food and the light.
    h.pack[#h.pack+1]=G.item 'skewer' h.pack[#h.pack+1]=G.item 'paper_lantern' h.foodT=0 check('the food makes strong',M.use(item 'skewer') and h.boost.stat=='might') M.use(item 'paper_lantern') check('the lantern shines',h.lamp>200)
    for _,k in ipairs{'fox_mask','oni_mask','frog_mask'} do h.pack[#h.pack+1]=G.item(k) M.use(item(k)) check('the hero wears '..k,h.gear.head and h.gear.head.id==k) end
  end

  -- People, signs and the journal -----------------------------------------------------------------------------------------------
  fresh()
  do
    for _,q in ipairs(P.finds) do if q.act=='read' then go(q.x+.5,q.y+2,12) beside(q) local f=focus() check('the sign '..q.key..' is in reach',f and f.kind=='east' and f.find==q,f and f.label) M.do_.east(f) check('it has a text',window=='say' and #arg.text>=2) window=nil end end
    for _,n in ipairs{'Greta Vane','Osme Tarn'} do
      local p for _,q in ipairs(places.people) do if q.name==n then p=q end end check('the person '..n,p)
      go(p.x+.5,p.y+.5,23) local m=G.person(p) M.do_.talk{mob=m} check(n..' tells the rule',window=='say') answer()
    end
    check('their gifts',G.count 'cucumber'==2 and G.count 'red_beans'==4)
    local l=N.tasks() check('the journal has goals',#l>=4,#l) for _,t in ipairs(l) do check('a short goal',#t.text<150 and t.x) end check('the page',#N.page()>=5)
    for _,r in ipairs(page.rows) do go(fx,fy,12) local id=(r.mob or {r.id})[1] local m=G.spawn(id,h.x+3,h.y,{root=9}) safe(1.4) check('the page of '..id..' opens',r.have()) end
    -- A flag of the first day comes back from a save.
    G.clock=600 h.flags.east_fed=C.today() reload() check('the first day counts',C.flag 'fed'==C.today())
    -- A damaged save.
    h.flags.east_coffin1='x' h.flags.east_tree1=0/0 h.flags.east_umbrella=true reload() check('wrong values go away',h.flags.east_coffin1==nil and h.flags.east_tree1==nil and h.flags.east_umbrella==1,tostring(h.flags.east_coffin1)..' '..tostring(h.flags.east_tree1)..' '..tostring(h.flags.east_umbrella))
  end
  fresh()
  G.say,G.open=say,open
end
