-- The rules test of the old tales of the north.
return function(kit)
  local G,M,X,D,World,check,new,clean=kit.G,kit.M,kit.X,kit.D,kit.World,kit.check,kit.new,kit.clean
  local C,Dead,W,Giant,Troll,Horse,N=require 'more.norse.core',require 'more.norse.draugr',require 'more.norse.dwarf',require 'more.norse.giant',require 'more.norse.troll',require 'more.norse.horse',require 'more.norse.words'
  local floor,min,max,abs,sqrt,pi,cos,sin=math.floor,math.min,math.max,math.abs,math.sqrt,math.pi,math.cos,math.sin
  local places=World.places
  local P=places.norse
  local h=kit.hero()
  local STEP=1/30
  local function step(ix,iy) G.update(STEP,ix or 0,iy or 0) M.update(STEP) end
  -- Let the game run. each(t) can stop it, and the hero cannot fall.
  local function run(t,each,ix,iy) for i=1,floor(t*30+.5) do step(ix,iy) if each and each(i*STEP) then return i*STEP end end end
  local function safe(t,each) return run(t,function(at) h.hp,h.stam,h.mana,h.poison=h.max,h.maxStam,h.maxMana,nil G.spawnT=1e9 return each and each(at) end) end
  -- Set the hour of the sun, not the hour of the clock, because the nights are longer in winter.
  local Sky=require 'sky'
  local function hour(v)
    local day=floor(G.clock/G.DAY)*G.DAY
    local best,at=1e9
    for k=0,1439 do local d=abs(Sky.solar(day+k)-v) if d<best then best,at=d,day+k end end
    G.clock=at
  end
  local function go(x,y,v)
    hour(v or 12)
    if h.shade then G.revive() end
    G.travel(x,y,true) clean() h.x,h.y=x,y h.z=World.z(x,y) h.cool,h.roll,h.root,h.gather,h.hop,h.stun=0,0,0,nil,nil,0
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
  local function fresh() h=new() strong() clean() quiet() window,arg=nil,nil end
  local function focus() G.findFocus() return G.focus end
  local function use(why) local f=focus() check('the action '..why,f and f.kind=='norse',f and f.kind) M.do_.norse(f) return f end
  local function beside(q,r) for d=1.1,r or 1.9,.2 do for k=0,31 do local x,y=q.x+.5+cos(k*pi/16)*d,q.y+.5+sin(k*pi/16)*d if World.clear(x,y,.27) then h.x,h.y=x,y h.z=World.z(x,y) G.face(h,q.x+.5,q.y+.5) return end end end error('no place beside '..q.x..','..q.y) end
  local function has(l,v) for _,q in ipairs(l) do if q==v then return true end end end
  local field=P.passes[1]
  -- Write a save and read it again, as the game does.
  local function reload()
    local text=M.pack()
    local s=M.parse(text)
    check('the save is a table',type(s)=='table')
    fresh()
    M.unpack(s)
    h=G.hero
    clean()
    return s
  end

  -- Rows ------------------------------------------------------------------------------------------
  fresh()
  local cast=require 'cast'
  for _,id in ipairs{'draugr','draugr_chief','norse_watch','rime_giant','three_troll','troll_stone','norse_horse','norse_horse_true'} do
    local c=X.creatures[id]
    check('the creature '..id,c and cast[c.look or id],c and c.look)
    for _,k in ipairs(c.carries or {}) do check(id..' carries '..k,X.items[k]) end
    for _,k in ipairs(c.drops or {}) do check(id..' drops '..k[1],X.items[k[1]]) end
  end
  check('the troll has 1100 health',X.creatures.three_troll.hp==1100 and X.creatures.three_troll.boss)
  check('the troll has one group of blows for each head',(function() local n=0 for _,d in ipairs(X.creatures.three_troll.deeds) do if d.can then n=n+1 end end return n==6 end)())
  check('the bell is an item with a use',X.items.troll_bell and X.items.troll_bell.use and has(M.quickList,'troll_bell'))
  for _,k in ipairs{'troll_bell','kite','round_shield','warhammer','pickaxe'} do check('the smith sells '..k,has(X.shops.norse_smith.sell,k)) end
  check('the smith sells the bell',has(X.shops.norse_smith.sell,'troll_bell'))
  check('the picture of the bell',(function() local a=io.open('games/thornkeep/atlas.lua'):read('*a') for _,s in ipairs{'i_troll_bell','runestone','trollbell','icepillar'} do if not a:find('@?'..s..' ') then return false,s end end return true end)())
  -- Each creature has a page, and each home has a text that teaches the rule.
  local page for _,q in ipairs(X.names) do if q.id=='norse' then page=q end end
  check('a page of the Book of Names',page and #page.rows==5)
  for _,r in ipairs(page.rows) do
    check('the row of '..r.id,r.name and r.text and #r.text<170 and cast[r.look] and type(r.have)=='function' and r.sign and r.against,#(r.text or ''))
    check(r.id..' is unknown at the start',not r.have())
  end
  local runes=0
  for _,q in ipairs(P.finds) do
    check('an action for '..q.key,q.run and C[q.key]==q)
    if q.act=='read' then runes=runes+1 check('a text for '..q.key,N.runes[q.key] and #N.runes[q.key].text>=2) for _,s in ipairs(N.runes[q.key].text) do check('a short line on the stone '..q.key,#s<120,s) end end
    local ok
    for b=-2,2 do for a=-2,2 do if World.clear(q.x+a+.5,q.y+b+.5,.27) then ok=true end end end
    check('the way to '..q.key,ok)
  end
  check('10 rune stones and 2 bells',runes==10 and #P.finds==12,#P.finds)
  for k,v in pairs(N.talk) do check('the talk of '..k,X.talk[k] and #v>=4) end
  for _,s in ipairs(N.rumours) do check('the news '..s:sub(1,20),has(X.rumours,s) and #s<150) end
  local spawned={}
  for _,s in ipairs(places.spawns) do spawned[s.k]=(spawned[s.k] or 0)+1 end
  check('the homes',spawned.draugr==11 and spawned.draugr_chief==2 and spawned.rime_giant==2 and spawned.three_troll==2 and spawned.norse_watch==1 and spawned.norse_horse==2,('%s %s %s %s'):format(spawned.draugr,spawned.draugr_chief,spawned.rime_giant,spawned.three_troll))
  local level={}
  for _,s in ipairs(places.spawns) do if s.k=='draugr' and s.y>=D.LAND then local d,l=World.level(s.x,s.y) check('a draugr of the barrow',d.name=='The Old Barrow') level[l]=(level[l] or 0)+1 end end
  check('draugr on the levels 2 and 3',not level[1] and level[2]==2 and level[3]==3)
  check('the regions of the trolls',places.regions[World.region[World.at(P.passes[1].x,P.passes[1].y)]].name=='Copper Pass' and places.regions[World.region[World.at(P.passes[2].x,P.passes[2].y)]].name=='Frostmark')
  check('the regions of the lakes',places.regions[World.region[World.at(P.lakes[1].shore[1],P.lakes[1].shore[2])]].name=='Elder Weald' and places.regions[World.region[World.at(P.lakes[2].shore[1],P.lakes[2].shore[2])]].name=='Night Fen')

  -- The draugr ---------------------------------------------------------------------------------------
  local function dead(o) local m=G.spawn(o and o.mob or 'draugr',h.x+1.4,h.y,{target=h,alert=20}) m.cool=99 m.ability=99 return m end
  go(field.x,field.y,12)
  do
    local m=dead()
    m.hp=10
    h.form=1
    G.hurt(m,14,h,{skill='blades'})
    check('he falls and is not dead',not m.dead and Dead.down(m) and m.hold=='lie' and m.hp==1,m.hp)
    check('the first fall teaches',heard 'his eyes do not go out')
    check('he does nothing while he lies',safe(3,function() if not Dead.down(m) or m.x~=m.x or m.wind or m.deed then return true end end)==nil)
    G.hurt(m,12,h,{skill='blades'})
    check('a weak blow does nothing to him on the ground',not m.dead and m.hp==1)
    local blinked
    local t=safe(5,function() if m.poseId=='blink' then blinked=true end return m.norse.rise end)
    check('he stands up 6 seconds after his fall',t and abs(3+t-Dead.DOWN)<.2,t)
    check('his eyes blink before that',blinked)
    check('he gets a part of his health back',m.hp>=m.max*.4 and m.hp<m.max*.6,m.hp)
    safe(2) check('he fights again',not Dead.down(m) and m.hold==nil and m.target==h)
    check('the second line teaches',heard 'He stands up again')
    -- The last blow of a row ends him.
    m.hp=5 h.form=3 G.hurt(m,14,h,{skill='blades'})
    check('a heavy last blow ends him',m.dead)
    safe(8) check('he stays dead',#G.mobs==0)
  end
  do
    local m=dead() m.hp=5 h.form=1
    G.hurt(m,8,h,{skill='blades',fire=4})
    check('a blow of fire ends him',m.dead)
    m=dead() m.hp=5 G.hurt(m,8,h,{skill='blades'})
    check('he falls again',Dead.down(m))
    h.gear.shield=G.item('torch') h.gear.shield.burn=100
    check('the hero holds a fire',C.flame())
    h.x,h.y=m.x-1,m.y G.face(h,m.x,m.y)
    safe(.4)
    local f=focus()
    check('the torch burns him',f and f.label=='Burn',f and f.label)
    M.act()
    check('fire keeps him down',m.dead)
    check('the hero knows it',C.flag 'draugr_burned')
    clean() safe(8) check('no draugr after the fire',#G.mobs==0)
    -- Fire on his body at the moment of the fall counts too, and so does a quarter of his health in one blow.
    m=dead() m.hp=5 G.ignite(m,4) G.hurt(m,8,h,{skill='blades'}) check('a burning draugr stays down',m.dead)
    m=dead() m.hp=5 G.hurt(m,m.max,h,{skill='blades'}) check('a great blow ends him',m.dead)
    m=dead() m.hp=5 h.form=1 h.gear.weapon=G.item 'bow' G.recalc() G.hurt(m,9,h,{skill='archery',arrow=true}) check('an arrow does not end him',Dead.down(m))
    clean()
  end
  strong()
  do
    -- The chief calls the fallen back.
    local m,c=dead(),dead{mob='draugr_chief'}
    c.x,c.y=h.x+3,h.y+2 m.hp=4 h.form=1
    G.hurt(m,9,h,{skill='blades'})
    local called
    local t=safe(4,function() called=called or c.deed and c.deed.row.id=='rally' return m.norse.rise end)
    check('the chief calls when a man falls',called)
    check('the call lifts him before his time',t and t<3,t)
    clean()
  end
  do
    -- The dead of a grave field lie there at night and wait.
    local s for _,q in ipairs(places.spawns) do if q.k=='draugr' and q.on=='night' then s=q break end end
    go(s.x+12.5,s.y+.5,12) G.spawnT=0 G.populate(true)
    local n=0 for _,m in ipairs(G.mobs) do if m.mob=='draugr' then n=n+1 end end
    check('no draugr in a grave field by day',n==0)
    hour(23) G.populate(true)
    local m for _,q in ipairs(G.mobs) do if q.mob=='draugr' then m=q end end
    check('a draugr in a grave field at night',m and Dead.sleeps(m))
    for i=#G.mobs,1,-1 do if G.mobs[i]~=m then G.mobs[i].dead=true end end
    safe(1) check('he waits in the grass',Dead.sleeps(m) and m.hold=='lie')
    h.x,h.y=G.place(m.x+3.4,m.y) safe(.4)
    check('he gets up when somebody comes close',not Dead.sleeps(m) and m.norse.rise)
    safe(2) check('he keeps his full health',m.hp==m.max)
    h.x,h.y=G.place(m.x+16,m.y+3) m.target=nil h.sneak=true hour(8) m.alert=nil
    safe(3,function() m.target=nil m.angry=nil return m.dead end) check('the morning takes him',m.dead)
    h.sneak=nil clean()
  end

  -- The dwarfs -----------------------------------------------------------------------------------------
  fresh()
  do
    local q=P.watch[2]
    go(q[1]+1.6,q[2],23)
    local m=G.spawn('norse_watch',q[1],q[2])
    check('the watch has a name',m.name=='Vestri Nightwalker')
    safe(1) check('he is calm in the dark',m.side=='calm' and not m.angry)
    h.gear.shield=G.item('torch') h.gear.shield.burn=400
    safe(1.2) check('he asks for less light',m.words and not m.angry,m.words)
    h.gear.shield=nil safe(3) check('he calms down in the dark',not m.angry and not m.norse.bright)
    h.gear.shield=G.item('torch') h.gear.shield.burn=400 m.used=nil
    local t=safe(14,function() return m.angry==h end)
    check('he loses his patience',t and t>W.PATIENCE-.3,t)
    clean() h.gear.shield=nil
    m=G.spawn('norse_watch',q[1],q[2]) h.x,h.y=q[1]+1.2,q[2] G.face(h,m.x,m.y)
    use 'at the watch' check('he tells his name',window=='say' and #arg.text>=4) answer()
    check('he is a friend now',C.flag 'watch_friend')
    h.gear.shield=G.item('torch') h.gear.shield.burn=400 safe(9) check('a friend can carry a torch',not m.angry) h.gear.shield=nil
    local text=W.news() check('he tells about the troll',text:find 'bell' and text:find 'morning')
    -- The sun makes him stone, and the night wakes him.
    hour(12) local s=safe(6,function() return m.petrified end) check('the sun makes him stone',s and m.look==G.look 'stone_dwarf_guard_stone',s)
    G.hurt(m,60,h,{skill='blades'}) check('no blow hurts the stone',m.hp==m.max)
    hour(23) safe(2) check('the night wakes him',not m.petrified and m.side=='calm')
    -- He walks his way.
    clean() m=G.spawn('norse_watch',P.watch[1][1],P.watch[1][2]) h.x,h.y=q[1]+9,q[2] local far=0
    safe(70,function() far=max(far,abs(m.y-P.watch[1][2])) end) check('he walks along the road',far>6,far)
    clean()
  end
  do
    local p for _,q in ipairs(places.people) do if q.name==W.SMITH then p=q end end
    check('the smith is on the map',p and p.role=='norse_smith')
    go(p.x-1.4,p.y+.8,23) local m=G.person(p)
    safe(3) check('she stands at her forge at night',not m.petrified and abs(m.x-p.x)<.01)
    local forged safe(5,function() if m.poseId=='forge' then forged=true end end) check('she works',forged)
    G.face(h,m.x,m.y)
    M.do_.talk{mob=m} check('she tells about the bell',window=='say') answer() check('her shelf opens',window=='shop' and arg.role=='norse_smith')
    window=nil
    h.gear.shield=G.item('kite',1,{wear=100}) h.gold=5000 G.recalc()
    M.do_.talk{mob=m} check('she offers to mend',window=='say' and arg.ask) local gold=h.gold answer(true)
    check('the shield is whole again',not h.gear.shield.wear and h.gold<gold)
    G.speak(m,'One more bell.') hour(12) safe(2.2) check('her last words end with the sun',m.words and m.wordsT==0) safe(1.8) check('she is stone by day',m.petrified and m.look==G.look 'stone_dwarf_smith_stone')
    window=nil M.do_.talk{mob=m} check('the stone sells nothing',window=='say') answer() window=nil M.do_.talk{mob=m} check('no shop by day',window==nil)
    G.hurt(m,900,nil,{}) check('nobody hurts her',not m.dead)
    local stock=M.stock('norse_smith',{npc={}}) check('her stock',#stock>=8,#stock)
    clean()
  end

  -- The rime giant ----------------------------------------------------------------------------------------
  fresh()
  local gx,gy=field.x-1,field.y
  local gaze for _,d in ipairs(X.creatures.rime_giant.deeds) do if d.id=='gaze' then gaze=d end end
  local function giant(far)
    go(gx,gy,12)
    local m=G.spawn('rime_giant',gx-0,gy,{target=h,alert=20}) m.x,m.y=gx,gy
    h.x,h.y=gx+(far or 5),gy m.ability,m.cool=99,99 G.face(m,h.x,h.y)
    return m
  end
  do
    local m=giant(5)
    h.gear.shield=nil G.recalc()
    G.startDeed(m,gaze,h,5)
    check('the look waits more than one second',m.deed.time>=1.4)
    local lost,min_t=nil,nil
    run(3,function(t) if h.hp<h.max-20 and not lost then lost=t end return lost end)
    check('the look hits a hero in the open',lost and lost>1.3,lost)
    -- A step to the side is enough.
    m=giant(5) G.startDeed(m,gaze,h,5) safe(.9) h.x,h.y=gx+5,gy+2.4 h.hp=h.max
    run(1.6) check('a step to the side is enough',h.hp>h.max-2,h.max-h.hp)
  end
  do
    -- A pillar stops the look and falls.
    local px,py=floor(gx+3),floor(gy)
    local m=giant(5) World.set(px,py,'icepillar') h.hp=h.max
    h.y=py+.5 m.y=py+.5
    G.startDeed(m,gaze,h,5) run(.3)
    check('the mark ends at the pillar',m.deed.marks[1].r<4,m.deed.marks[1].r)
    local hp=m.hp
    local t=run(3,function() return Giant.crushed(m) end)
    check('the pillar falls on him',t,World.name(World.at(px,py)))
    check('the hero behind the pillar is safe',h.hp>h.max-2,h.max-h.hp)
    check('the pillar is rubble',World.name(World.at(px,py))=='rubble')
    check('it takes a fifth of his health',abs(hp-m.hp-m.max*Giant.SHARE)<6,hp-m.hp)
    check('it teaches',heard 'The pillar lies on his back')
    local a=m.hp G.hurt(m,20,h,{skill='blades'}) local soft=a-m.hp
    local held=safe(8,function() return not Giant.crushed(m) end) check('it holds him for 4 seconds',held and abs(held-Giant.CRUSH)<.4,held)
    safe(2) check('he gets up',m.hold==nil and not m.norse.down)
    a=m.hp h.x,h.y=m.x-1.5,m.y m.fx,m.fy=1,0 G.hurt(m,20,h,{skill='blades'})
    check('blows hurt more below the pillar',soft>(a-m.hp)*1.4,soft..' '..(a-m.hp))
    World.set(px,py)
    -- Far away, the pillar does not reach him.
    m=giant(7.5) World.set(floor(gx+5.6),py,'icepillar') m.y,h.y=py+.5,py+.5 h.hp=h.max
    G.startDeed(m,gaze,h,7.5) run(2.6) check('a pillar far away does not reach him',not Giant.crushed(m) and World.name(World.at(floor(gx+5.6),py))=='rubble',World.name(World.at(floor(gx+5.6),py)))
    World.set(floor(gx+5.6),py)
    -- An old pillar of stone does the same.
    check('the pillars of a ruin count',Giant.pillars[D.things.pillar.id] and Giant.pillars[D.things.icepillar.id])
    -- The look breaks a tree and goes on.
    m=giant(5) World.set(px,py,'snowpine') m.y,h.y=py+.5,py+.5 h.gear.shield=nil G.recalc() h.hp=h.max
    G.startDeed(m,gaze,h,5) run(2.2) check('the look breaks a tree and goes on',World.name(World.at(px,py))~='snowpine' and h.hp<h.max-10,World.name(World.at(px,py)))
    World.set(px,py)
  end
  do
    -- A shield takes most of the look, and two looks break it.
    local m=giant(4.5) h.gear.shield=nil G.recalc() h.x,h.y=gx+4.5,gy G.face(h,m.x,m.y)
    G.startDeed(m,gaze,h,4.5) run(2.2,function() G.face(h,m.x,m.y) end) local bare=h.max-h.hp
    m=giant(4.5) h.gear.shield=G.item 'kite' G.recalc() h.hp=h.max G.face(h,m.x,m.y)
    local block=h.block h.block=0
    G.startDeed(m,gaze,h,4.5) run(2.2,function() G.face(h,m.x,m.y) end) local held=h.max-h.hp
    check('a shield takes most of the look',held<bare*.6,held..' '..bare)
    check('the look cracks the shield',(h.gear.shield.wear or 0)>=Giant.BREAK,h.gear.shield.wear)
    m=giant(4.5) h.block=0 G.face(h,m.x,m.y) G.startDeed(m,gaze,h,4.5) run(2.2,function() G.face(h,m.x,m.y) end)
    check('the second look breaks it',h.gear.shield.wear==100 and heard 'breaks in the cold',h.gear.shield.wear)
  end
  do
    -- Hits on the head do no damage.
    local m=giant(5) G.face(m,h.x,h.y)
    G.hurt(m,60,h,{arrow=true,skill='archery'}) check('an arrow at the face does nothing',m.hp==m.max)
    G.hurt(m,60,h,{magic=true}) check('a bolt at the face does nothing',m.hp==m.max)
    check('the word teaches',heard 'His head is ice')
    m.fx,m.fy=-1,0 G.hurt(m,60,h,{arrow=true,skill='archery'}) check('an arrow in the back hurts him',m.hp<m.max)
    h.x=gx+1.6 m.fx=1 local a=m.hp G.hurt(m,60,h,{skill='blades'}) check('a blade at his legs hurts him',m.hp<a)
    G.startDeed(m,gaze,h,1.6) a=m.hp G.hurt(m,60,h,{skill='blades'}) check('a blow at the head that he holds low does nothing',m.hp==a)
    h.x=gx-1.6 G.hurt(m,60,h,{skill='blades'}) check('a blow from behind hurts him then',m.hp<a)
    G.stopDeed(m)
    -- He uses the look by himself.
    clean() strong() m=giant(6) m.ability,m.cool=0,0 local used
    safe(40,function() if m.deed and m.deed.row.id=='gaze' then used=true end return used end) check('he uses his look in a fight',used)
  end

  -- The troll ------------------------------------------------------------------------------------------------
  fresh()
  local function troll(far,n)
    n=n or 1
    local q=P.passes[n]
    go(q.x,q.y,23)
    local s for _,v in ipairs(places.spawns) do if v.k=='three_troll' and v.on=='norse_pass'..n then s=v end end
    check('the gate opens at night',G.gates[s.on](s)) s.alive=1
    local m=G.spawn('three_troll',q.x,q.y,{spawner=s,target=h,alert=30}) m.x,m.y=q.x,q.y
    h.x,h.y=G.place(q.x-(far or 4),q.y+.4) m.cool,m.ability=0,99
    return m,s
  end
  do
    local m=troll(4)
    check('it is a boss with a name',m.boss and m.name=='The Old Three')
    safe(.2)
    local seen={}
    for far,want in pairs{[1.6]=true,[7]=2} do
      m.norse.head=nil h.x,h.y=G.place(m.x-far-1,m.y) m.target=h m.deed=nil Troll.give(m,m.norse)
      if want==2 then check('the middle head throws from far away',m.which==2,m.which) end
    end
    -- Each blow belongs to the head with the red nose.
    m,_=troll(3) local heads={}
    local wrong
    G.on('deed',function(q,row) if q==m and row.can then local e=({shout=1,scream=1,stone=2,stones=2,club=3,sweep=3})[row.id] heads[e]=true if q.which~=e then wrong=row.id end end end)
    local i=0
    safe(75,function(t) m.hp=m.max if m.ability and m.ability>1.2 then m.ability=1.2 end i=floor(t/8)%2 local d=i==0 and 2.6 or 6 if not m.deed then h.x,h.y=G.place(m.x-d,m.y+.3) end hour(23) return heads[1] and heads[2] and heads[3] end)
    check('all three heads fight',heads[1] and heads[2] and heads[3],tostring(heads[1])..tostring(heads[2])..tostring(heads[3]))
    check('the red nose tells who strikes',not wrong,wrong)
    -- They argue in short lines.
    local words={} m.norse.talkT=0 m.target=nil h.x,h.y=G.place(m.x-13,m.y) clean() G.mobs[1]=m m.hp=m.max
    h.sneak=nil
    safe(9,function() m.target=nil m.norse.sniffT=9 if m.words then words[m.words]=true end end) local n=0 for s in pairs(words) do n=n+1 check('a short line',#s<60,s) end
    check('the heads argue',n>=2,n)
  end
  do
    -- The bell.
    local m=troll(3) safe(.2) m.norse.head=1 local shout=m.def.deeds[1] G.startDeed(m,shout,h,2)
    local n=Troll.ring(h.x,h.y) check('the bell reaches him',n==1)
    check('the bell stops his blow',not m.deed and Troll.covers(m))
    for i=#G.mobs,1,-1 do if G.mobs[i]~=m then table.remove(G.mobs,i) end end
    local x,y=m.x,m.y local hurt=h.hp
    local t=run(5,function() for i=#G.mobs,1,-1 do if G.mobs[i]~=m then table.remove(G.mobs,i) end end return not Troll.covers(m) end) check('it holds all three heads for 3 seconds',t and abs(t-Troll.BELL)<.15,t)
    check('he does nothing in this time',h.hp>=hurt-1 and abs(m.x-x)<.01,('%s %s %s %s'):format(h.hp,hurt,m.x,x))
    check('the second bell does nothing',Troll.ring(h.x,h.y)==0 and not Troll.covers(m))
    safe(Troll.DEAF+.3) check('later he hears it again',Troll.ring(h.x,h.y)==1)
    -- The item and the post do the same.
    m=troll(3) h.pack={G.item 'troll_bell'} h.quick='troll_bell' M.quick() check('the bell in the hand works',Troll.covers(m) and G.count 'troll_bell'==1)
    m=troll(3) local post=C.bell1 beside(post) safe(.2) m.x,m.y=G.place(post.x+4,post.y) m.norse={turn=0,talkT=9,sniffT=9} for i=#G.mobs,1,-1 do if G.mobs[i]~=m then table.remove(G.mobs,i) end end
    C.acts.bell.use{find=post} check('the bell of the pass works',Troll.covers(m))
    clean() m=G.spawn('troll',h.x+2,h.y) Troll.ring(h.x,h.y) check('a small troll hears it too',m.stun>=3)
    clean()
  end
  do
    -- The third head smells a hidden hero.
    local m=troll(6) m.target,m.alert=nil,nil h.sneak=true safe(.1) m.norse.sniffT=0
    local sniff
    local t=safe(4,function() h.sneak=h.sneak or m.target==nil m.think=m.target and m.think or 9 if m.poseId=='sniff' then sniff=m.which end return m.target==h end)
    check('the nose finds a hero who sneaks',t and sniff==3 and not h.sneak,tostring(sniff)..' '..tostring(t))
    m=troll(6) m.target,m.alert=nil,nil h.sneak=true safe(.1) m.norse.sniffT=0 safe(.3) check('the breath starts',m.norse.sniff)
    h.x,h.y=G.place(m.x-16,m.y+4) safe(2.6,function() m.think=9 h.sneak=true end) check('it does not find a hero who left',m.target~=h)
    h.sneak=nil clean()
  end
  do
    -- The dawn turns him to stone, and the save keeps the stone.
    local m,s=troll(3) safe(.3) m.hp=600 m.norse.fought=true
    local kills,fame=h.kills,h.fame
    hour(4.6) safe(1) check('he warns before the morning',m.norse.warned and heard 'smells the morning')
    check('he is not stone at night',not m.norse.stone)
    hour(5.6) safe(.2) check('the morning takes him',m.norse.stone and m.poseId=='petrify')
    local hp=m.hp G.hurt(m,90,h,{skill='blades'}) check('no blow hurts the stone that climbs',m.hp==hp)
    safe(Troll.TURNING+.4)
    check('the troll is gone',m.dead)
    local st=Troll.statues[1]
    check('a stone stands there',st and st.mob=='troll_stone' and st.look==G.look 'three_troll_stone')
    check('the hero gets the victory',h.kills==kills+1 and h.fame>fame and h.bosses.three_troll.n==1)
    local loot for _,b in ipairs(G.bodies) do if b.name=='What the troll carried' then loot=b end end
    check('his things lie there',loot and #loot.items>=3)
    check('the page knows him',(function() for _,r in ipairs(page.rows) do if r.id=='three_troll' then return true end end end)())
    G.hurt(st,900,h,{skill='blades'}) check('nothing breaks the stone',not st.dead and st.hp==st.max)
    local x,y=st.x,st.y
    local function solid() return World.block[World.at(x,y)]>0 end
    check('nobody walks through it',solid())
    check('the gate of this pass is closed for good',not G.gates.norse_pass1{}) hour(23) check('and at night too',not G.gates.norse_pass1{} and G.gates.norse_pass2{})
    -- A walk around the stone still works.
    local function reach(ax,ay,bx,by)
      local q,seen={World.at(ax,ay)},{} seen[q[1]]=true local i,goal=1,World.at(bx,by)
      while q[i] do if q[i]==goal then return true end for _,d in ipairs{1,-1,D.W,-D.W} do local j=q[i]+d if not seen[j] and World.block[j]==0 and #q<9000 then seen[j]=true q[#q+1]=j end end i=i+1 end
    end
    local ax,ay=G.place(280,84) local bx,by=G.place(276,112)
    check('the road stays open',reach(ax,ay,bx,by))
    check('nobody says that he is back',not heard 'back in its lair')
    -- He is still there after a journey and after a load.
    go(262,266,12) check('the stone is away with the hero',st.gone) go(P.passes[1].x-8,P.passes[1].y,12) run(.2) st=Troll.statues[1]
    check('it stands there after a journey',st and not st.gone and abs(st.x-x)<.02 and abs(st.y-y)<.02)
    reload() check('the save keeps the stone',C.flag 'stone1' and abs(C.flag 'stone1x'-x)<.02)
    check('its ground is closed after the load',solid())
    go(P.passes[1].x-8,P.passes[1].y,12) run(.2) st=Troll.statues[1] check('it stands there after a load',st and abs(st.x-x)<.02 and st.mob=='troll_stone')
    h.x,h.y=G.place(st.x-2,st.y) G.face(h,st.x,st.y) use 'at the stone'
    -- A new game has no stone.
    fresh() check('a new game has no stone',not C.flag 'stone1' and Troll.statues[1]==nil)
    World.load(io.open('games/thornkeep/world.bin','rb'):read('*a'))
    -- Without a fight, he goes home.
    m=troll(9) m.target,m.alert=nil,nil h.sneak=true h.x,h.y=G.place(m.x-14,m.y) safe(.1,function() m.target=nil end) m.norse.fought=nil hour(5.7) safe(8,function() m.target=nil return m.dead end)
    check('without a fight he goes home',m.dead and not C.flag 'stone1') h.sneak=nil
    -- A short meeting just before the sun is no fight, and a dead hero does not hold him.
    m=troll(3) m.def=setmetatable({deeds={}},{__index=m.def}) m.cool=99 hour(5.3) safe(2,function() m.cool=99 end) check('a short meeting does not hold him',m.norse.fight and not m.norse.fought,m.norse.fight)
    hour(5.6) safe(9,function() return m.dead end) check('he goes home from a short meeting',m.dead and not C.flag 'stone1' and heard 'smelled the sun in time')
    m=troll(3) m.norse=nil m.def=setmetatable({deeds={}},{__index=m.def}) safe(Troll.LONG+4,function() m.cool=99 if m.norse and m.norse.fought then return true end end) check('a long fight holds him',m.norse.fought)
    h.shade=true hour(5.6) run(9,function() return m.dead end) check('a dead hero gets no stone',m.dead and not C.flag 'stone1') h.shade=nil fresh()
    -- A tree that he broke does not grow again through his stone.
    m=troll(3) safe(.2) World.swap(floor(m.x),floor(m.y),'stump',300) m.norse.fought=true hour(5.6) safe(Troll.TURNING+.5)
    do local z=Troll.statues[1] local i=World.at(z.x,z.y) check('no tree grows through the stone',not World.timed[i] and World.block[i]>0,World.name(i)) end
    fresh() World.load(io.open('games/thornkeep/world.bin','rb'):read('*a'))
    -- A troll without a pass leaves no stone on the map.
    m=troll(3) m.spawner=nil safe(.2) m.norse.fought=true hour(5.7) safe(Troll.TURNING+.5) check('a stray troll leaves no stone',m.dead and not C.flag 'stone1' and Troll.statues[1]==nil)
    -- The second pass.
    m=troll(3,2) check('the troll of Frostmark has a name of his own',m.name==Troll.NAME[2] and Troll.NAME[2]~=Troll.NAME[1],m.name) safe(.3) m.norse.fought=true hour(5.6) safe(Troll.TURNING+.5) check('the stone of Frostmark',C.flag 'stone2' and Troll.statues[2] and C.flag 'stones'==1)
    ax,ay=G.place(190,122) bx,by=G.place(193,136) check('the road of Frostmark stays open',reach(ax,ay,bx,by))
    fresh() World.load(io.open('games/thornkeep/world.bin','rb'):read('*a'))
    -- A blade can end him too, and then he comes back.
    m=troll(3) m.hp=1 G.hurt(m,900,h,{skill='blades'}) check('a blade ends him too',m.dead and h.bosses.three_troll.n==1 and not C.flag 'stone1') check('he comes back after two days',not G.bossReady 'three_troll')
    h.play=h.play+2*G.DAYTIME+1 check('then the pass has a troll again',G.bossReady 'three_troll')
    clean()
  end

  -- The water horse ---------------------------------------------------------------------------------------------
  for n,q in ipairs(P.lakes) do
    fresh()
    local function horse(v)
      go(q.shore[1]+.5,q.shore[2]+.5,v or 12)
      local m=G.spawn('norse_horse',q.shore[1]+.5,q.shore[2]+.5) h.x,h.y=G.place(m.x+1.2,m.y) G.face(h,m.x,m.y) return m
    end
    local where='at lake '..n..': '
    local m=horse()
    check(where..'the gate is open',G.gates.norse_lake{})
    check(where..'its place is dry and the lake is deep',World.block[World.at(m.x,m.y)]==0 and World.block[World.at(q.x,q.y)]>=2 and World.clear(q.deep[1]+.5,q.deep[2]+.5,.3,true))
    local f=focus() check(where..'the hero can mount it',f and f.label=='Mount',f and f.label)
    use 'at the horse'
    check(where..'he sits on it',h.mount and X.mounts[h.mount].mob=='norse_horse' and Horse.riding() and m.dead)
    local index=h.mount
    G.ride() check(where..'he cannot get off',h.mount==index and heard 'The mane holds your hands')
    check(where..'nothing throws him off',G.throwRider(1,0)==false and h.mount==index)
    check(where..'button A without a name does nothing',G.button('a',h)==true and Horse.riding().mode=='bolt')
    h.hp=h.max
    local wet
    local t=run(4,function() return Horse.riding().mode=='drag' end,20,20)
    check(where..'it reaches the water in 3 seconds',t and abs(t-Horse.COUNT)<.1 and World.block[World.at(h.x,h.y)]>=2,t)
    t=run(3,function() return not Horse.riding() end)
    check(where..'it lets him go at the shore',t and not h.mount and not h.boat and World.clear(h.x,h.y,.26),t)
    check(where..'it costs half of his health',abs(h.hp-h.max*(1-Horse.COST))<8,h.hp..' of '..h.max)
    local e for _,v in ipairs(G.mobs) do if v.mob=='norse_horse_true' then e=v end end
    check(where..'its true form comes up',e and World.block[World.at(e.x,e.y)]>=2)
    check(where..'it stays away for one day',not G.gates.norse_lake{})
    -- The true form fights from the water.
    local near=h.hp local struck
    h.x,h.y=G.place(q.shore[1]+.5,q.shore[2]+.5) safe(40,function() h.hp=h.max return e.deed and e.deed.t<.1 end) check(where..'it fights',e.deed)
    check(where..'it stays in the water',World.block[World.at(e.x,e.y)]>=2)
    clean()
    G.clock=G.clock+Horse.DAY check(where..'it is back the next day',G.gates.norse_lake{})
    -- The name.
    check('nobody knows the name at the start',not G.knowsName 'water_horse')
    h.x,h.y=h.x,h.y
    beside(C.weald) use 'at the stone of the Weald' check('half of a name',window=='say') answer()
    check('one half is not enough',C.flag 'half1' and not G.knowsName 'water_horse')
    beside(C.fen) use 'at the stone of the Fen' answer()
    check('both halves make the name',G.knowsName 'water_horse' and heard 'Kelda')
    m=horse() use 'at the horse again' run(1.2)
    check(where..'the action shows the name',focus() and G.focus.label=='Say its name')
    check(where..'the name stops it',G.button('a',h)==true and not Horse.riding() and Horse.on() and h.mount==index)
    check(where..'it serves for one day',Horse.serves() and abs(C.flag 'serve'-G.clock-1440)<2)
    -- It swims.
    h.x,h.y=G.place(q.shore[1]+.5,q.shore[2]+.5)
    local a,b=q.x-h.x,q.y-h.y
    local ix,iy=(a-b)*16,(a+b)*8
    local l=sqrt(ix*ix+iy*iy)
    local swam
    safe(6,function() swam=swam or World.block[World.at(h.x,h.y)]>=2 and h.extra==1 return swam end) 
    local t2=run(6,function() h.hp=h.max return World.block[World.at(h.x,h.y)]>=2 and h.extra==1 end,ix/l,iy/l)
    check(where..'it carries him over the water',t2 and h.mount==index and not h.boat,tostring(t2)..' '..tostring(h.mount)..' '..tostring(h.boat))
    check(where..'the pose swims',h.hold=='swim' and h.air==nil)
    G.ride() check(where..'no way off on the water',h.mount==index)
    -- Back on land, he can get off, and it waits.
    run(8,function() return World.block[World.at(h.x,h.y)]==0 end,-ix/l,-iy/l) run(.6,nil,-ix/l,-iy/l) check(where..'it leaves the water',h.hold==nil and World.block[World.at(h.x,h.y)]==0)
    G.ride() run(.8) check(where..'he gets off on land',not h.mount) check(where..'it waits beside him',Horse.servant() and G.dist(Horse.servant(),h)<4)
    h.x,h.y=G.place(h.x,h.y) G.ride() local t3=run(4,function() return h.mount==index end) check(where..'the whistle brings it',t3,t3)
    -- The save keeps its service.
    if n==1 then
      local until_=C.flag 'serve'
      reload() check('the save keeps the service',Horse.serves() and C.flag 'serve'==until_ and G.knowsName 'water_horse')
      check('he sits in the saddle after the load',h.mount==index and Horse.on())
    end
    -- After one day it goes back.
    G.clock=C.flag 'serve'+1 if World.block[World.at(h.x,h.y)]>0 then h.x,h.y=G.place(h.x,h.y) end
    run(.4) check(where..'it leaves after one day',not Horse.serves() and not h.mount and not Horse.servant() and C.flag 'horse_rest')
    clean() h.extra=nil
  end
  -- A rider who dies on the water lies at the shore, on the wild ride and in the service.
  for _,named in ipairs{false,true} do
    fresh() local q=P.lakes[1] go(q.shore[1]+.5,q.shore[2]+.5,12)
    if named then G.learnName('water_horse','Kelda') end
    local m=G.spawn('norse_horse',h.x,h.y) h.x,h.y=G.place(m.x+1.2,m.y) G.face(h,m.x,m.y) use 'at the horse of the dead rider'
    if named then
      run(.4) focus() check('the name needs no place on the ground',G.focus.x==nil) M.act() check('the action button says the name',Horse.on() and not Horse.riding())
      h.x,h.y=q.x+.5,q.y+.5 run(.8)
    else run(2.8) end
    check('the rider is on the water',World.block[World.at(h.x,h.y)]>=2)
    h.pack={G.item('bandage',2)} G.hurt(h,99999,nil,{pure=true})
    local b for _,v in ipairs(G.bodies) do if v.hero then b=v end end
    check('the remains lie on the land',h.shade and b and World.block[World.at(b.x,b.y)]==0 and World.block[World.at(h.x,h.y)]==0,b and World.block[World.at(b.x,b.y)])
    run(.3) check('nothing holds the shade',not h.mount and not Horse.riding() and h.hold==nil and h.extra==nil)
    G.revive() clean()
  end
  do
    -- The lake takes the rider out of sight, and it gives him back.
    fresh() local q=P.lakes[1] go(q.shore[1]+.5,q.shore[2]+.5,12) local m=G.spawn('norse_horse',h.x,h.y) h.x,h.y=G.place(m.x+1.2,m.y) G.face(h,m.x,m.y) use 'at the horse of the lake'
    local deep=0 run(5,function() h.hp=h.max deep=max(deep,h.extra or 0) return not Horse.riding() end)
    check('the horse and the rider go below the water',deep>2.9,deep) check('he comes up as before',h.extra==nil and h.hold==nil)
    check('the water cuts the figure of the rider',cast[X.creatures.norse_horse.look] and require('cast').mounts.water_horse.wet)
    clean()
  end
  do
    -- A blow shows what it is. The woman at the lake knows the name.
    fresh() local q=P.lakes[1] go(q.shore[1]+.5,q.shore[2]+.5,12)
    local m=G.spawn('norse_horse',h.x+1.4,h.y) G.hurt(m,20,h,{skill='blades'}) run(.2)
    local e for _,v in ipairs(G.mobs) do if v.mob=='norse_horse_true' then e=v end end check('a blow shows its true form',m.dead and e and heard 'That was no horse')
    e.hp=1 G.hurt(e,900,h,{skill='blades'}) check('the lake is quiet for some days',C.flag 'horse_rest'>G.clock+2*1440)
    clean() local p for _,v in ipairs(places.people) do if v.name==N.REED then p=v end end check('the woman at the lake',p)
    go(p.x+1,p.y+.6,12) local w=G.person(p) M.do_.talk{mob=w} check('she warns',window=='say' and C.flag 'know_horse'==nil or C.flag 'know_horse') answer()
    check('she does not tell the name at once',not G.knowsName 'water_horse')
    C.set('horse_drowned',true) M.do_.talk{mob=w} answer() check('she tells the name to a wet hero',G.knowsName 'water_horse')
    clean()
  end
  do
    -- A wild ride is not in the save.
    fresh() local q=P.lakes[2] go(q.shore[1]+.5,q.shore[2]+.5,12) local m=G.spawn('norse_horse',h.x,h.y) h.x,h.y=G.place(m.x+1,m.y) G.face(h,m.x,m.y) use 'at the horse' run(1.5)
    reload() check('no wild ride after a load',not h.mount and not Horse.riding() and World.clear(h.x,h.y,.26))
    -- A damaged save.
    h.flags.norse_serve='x' h.flags.norse_stone1x=0/0 h.flags.norse_watch_met=true G.tell('load',h,{})
    check('a damaged flag goes away',h.flags.norse_serve==nil and h.flags.norse_stone1x==nil and h.flags.norse_watch_met==1)
  end
  do
    -- Sight fills the pages, and the journal shows them.
    fresh() go(field.x,field.y,12)
    G.spawn('rime_giant',h.x+5,h.y) safe(1.2) check('a page after the first sight',page.rows[3].have())
    local l=N.lines() check('the journal shows it',#l>=2 and l[2][1]:find 'Rime Giant')
    for _,r in ipairs(X.book) do if r.id=='norse' then for _,q in ipairs(r.rows) do check('the row '..q.id,(q.look and cast[q.look] or q.icon) and type(q.have())=='boolean') end end end
    clean()
  end
  G.say,G.open=say,open
end
