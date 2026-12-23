-- A fair game: bodies that stand before a wall, foes that are too strong, the pay for a raid, a head that sleeps on the ground, a bow with the
-- button, potions that heal nothing, and the prices.
return function(kit)
local G,M,X,D,P,World,check,run,clean=kit.G,kit.M,kit.X,kit.D,kit.P,kit.World,kit.check,kit.run,kit.clean
local floor,min,max,abs,sqrt=math.floor,math.min,math.max,math.abs,math.sqrt
local h
local function start() h=kit.new() clean() for i=#G.log,1,-1 do G.log[i]=nil end return h end
local function heard(word) for _,l in ipairs(G.log) do if l[1]:find(word,1,true) then return l end end end
-- An open field with grass around the hero.
local FX,FY=265,276
do
  start()
  local best
  for y=230,330 do for x=200,340 do
    if not best then
      local free=true
      for v=-4,4 do for u=-3,9 do if free then local i=World.at(x+u,y+v) if World.thing[i]~=0 or World.build[i]~=0 or World.region[i]>100 or not World.clear(x+u+.5,y+v+.5,.4) then free=false end end end end
      if free then best=true FX,FY=x,y end
    end
  end end
  check('a field for the tests',best)
end
local function field() start() h.x,h.y=FX+.5,FY+.5 h.z=World.z(h.x,h.y) G.live={} return h end

-- A body before a wall ----------------------------------------------------------------------
do
  field()
  -- A wall of three sides. The body wants to go through it.
  local wall={{2,-2},{2,-1},{2,0},{2,1},{2,2},{1,-2},{1,2}}
  for _,q in ipairs(wall) do World.set(FX+q[1],FY+q[2],'pillar') end
  local m=G.spawn('wolf',FX+1.5,FY+.5,{}) m.x,m.y=FX+1.4,FY+.5
  local stopped,first
  for i=1,90 do local ok=G.walk(m,1,.02,3,1/30) if not ok then stopped=stopped or i end end
  check('a body before a wall learns that it cannot go on',stopped and stopped<=40,stopped)
  for _,q in ipairs(wall) do World.set(FX+q[1],FY+q[2],nil) end
  local good=true for _=1,60 do good=G.walk(m,1,.02,3,1/30) and good end
  check('and it goes on when the way is free',good and m.x>FX+4,m.x)
end

-- A small beast never leaps into the corner of a wall ------------------------------------------
do
  field()
  local posts={} for v=-3,3,2 do for u=-2,8,2 do if u~=0 or v~=0 then posts[#posts+1]={FX+u,FY+v} end end end
  for _,q in ipairs(posts) do World.set(q[1],q[2],'pillar') end
  local leaps,inside=0,0
  for k=1,12 do
    clean() h.hp,h.x,h.y=9e9,FX+2.5+k%3,FY+(k%2==0 and 1.5 or .5) if not World.clear(h.x,h.y,.26) then h.x,h.y=G.place(h.x,h.y,.26) end
    local x,y=G.place(h.x+(k%2*2-1)*2.4,h.y+(k%3-1)*1.7,.26)
    local m=G.spawn('wolf',x,y,{target=h})
    for _=1,360 do h.hp=9e9 G.update(1/30,0,0) if m.hop then leaps=leaps+1 end if not World.clear(m.x,m.y,m.r*.9) then inside=inside+1 end end
  end
  check('the wolf leaps between the pillars',leaps>40,leaps) check('and never into one',inside==0,inside)
  for _,q in ipairs(posts) do World.set(q[1],q[2],nil) end
end

-- A creature without a list of deeds can do the deed of a pack -----------------------------------
do
  field()
  local m=G.spawn('wolf',h.x+2,h.y,{}) m.def=setmetatable({deeds=false},{__index=m.def}) m.deeds=nil m.target=h
  G.startDeed(m,{id='bash',act='heavy',form='circle',r=1,time=.3,rest=.2,wait=5,far=3,dmg=.1},h,2)
  check('the deed ends',pcall(run,2) and not m.deed)
end

-- Foes that are too strong ------------------------------------------------------------------------
do
  field()
  local function of(id) return G.peril{def=X.creatures[id]} end
  check('a new hero has 87 health',h.max==87,h.max)
  for _,id in ipairs{'wolf','boar','orc','skeleton','bandit','spider','draugr_chief'} do if X.creatures[id] then check('a new hero can fight '..id,of(id)==0,of(id)) end end
  check('the stag is dangerous',of 'the_stag'==1) check('Eldorm and the dragon are deadly',of 'eldorm'==2 and of 'dragon'==2)
  local m=G.spawn('dragon',h.x+9,h.y,{}) m.target=nil
  run(1) check('a hint names the danger in time',heard 'Danger: Dragon')
  for i=#G.log,1,-1 do G.log[i]=nil end
  run(1) check('one hint for each kind',not heard 'Danger:')
  G.mobs={} G.spawn('ember_fang',h.x+9,h.y,{}) run(3) check('two hints never come together',not heard 'Danger:')
  -- The player sees a close foe over a tree or a wall.
  field() h.flags={} run(25) local sight=World.sight World.sight=function() return false end
  m=G.spawn('dragon',h.x+6,h.y,{}) m.think=99 run(1) check('a tree between them does not hide the danger',h.flags.peril_dragon) World.sight=sight G.mobs={}
  kit.strong() check('a strong hero has less to fear',of 'minotaur'<2 and of 'the_stag'==0,of 'minotaur')
end

-- A line does not repeat itself ---------------------------------------------------------------------
do
  field() for _=1,20 do G.say 'You have no arrows.' run(.1) end check('one line for a button that stays down',#G.log==1 and G.time-G.log[1][2]<.3,#G.log)
  G.say 'A' G.say 'B' G.say 'A' check('other lines come in between',#G.log==4) run(4) G.say 'A' check('it comes again later',#G.log==5)
  h.hp=9e9 for _=1,30 do G.hurt(h,1,nil,{poison=2}) end local n=0 for _,l in ipairs(G.log) do if l[1]:find 'Poison burns' then n=n+1 end end check('one word about one poison',n==1 and h.poison==2,n)
end

-- The first minute has few words -----------------------------------------------------------------
do
  h=kit.new() run(8) check('a new game starts with few lines',#G.log<=3 and h.towns[1],#G.log)
end

-- The pay for a raid -----------------------------------------------------------------------------------
do
  local function raid(n)
    field()
    G.raidOn={town=1,n=n}
    local l={} for i=1,n do l[i]=G.spawn('orc',h.x+3,h.y+i*.4-2,{raid=true}) end
    return l,h.gold
  end
  local l,gold=raid(6) for i=1,6 do l[i].dead=true end G.mobs={} run(.1) check('a hero who ran away gets nothing',h.gold==gold and not G.raidOn and heard 'Nobody pays')
  l,gold=raid(6) for i=1,6 do G.kill(l[i],nil) end run(.1) check('the guards did it alone',h.gold==gold and heard 'thanks its guards')
  l,gold=raid(6) local loot=0 for i=1,6 do G.kill(l[i],i<=3 and h or nil) end h.gold=gold local fame=h.fame run(.1) check('half of the band is worth the full pay',h.gold==gold+120+floor(fame*.2) and heard 'The town pays you',h.gold-gold)
  l,gold=raid(6) for i=1,6 do G.kill(l[i],i<=1 and h or nil) end h.gold=gold run(.1) check('one raider is worth a third of it',h.gold>=gold+40 and h.gold<=gold+45,h.gold-gold)
end

-- The map in a cave opens also before the banner knows the level --------------------------------------------
do
  start() h.won=true
  local d=P.dungeons[1] G.enter(d.ex,d.ey) G.level=nil
  -- The interface loads with a stand-in for LÖVE. A picture has a buffer, because the map writes its points there.
  local buffer=require 'ffi'.new('uint8_t[?]',4*2048*2048)
  local stub stub=setmetatable({getFFIPointer=function() return buffer end,getPointer=function() return buffer end,getWidth=function() return 80 end,getHeight=function() return 16 end},{__index=function() return stub end,__call=function() return stub end})
  local old=love love=stub
  local U=require 'ui'
  pcall(U.load)
  local ok,why=pcall(U.open,'map') check('the map opens in a cave',ok,why) U.stack={}
  -- The journal of a new hero is short. The journal of an old hero has groups.
  start() local w=U.open('menu',6) local l=w.rows(w,6) for _,r in ipairs(l) do check('a new hero has a short journal',not r.head) end check('it has few rows',#l<=6,#l)
  for _,f in ipairs{'alvey_found','southland_seen','east_seen','reed_saw_spear'} do h.flags[f]=true end
  h.bosses={the_stag={n=2,back=0},eldorm={n=0,back=0},dragon={n=1,back=0}}
  l=w.rows(w,6) local at={} for i,r in ipairs(l) do at[r.text]=i end
  check('the journal has groups',at['Tales of the lands'] and at['Your days'] and at['Great foes'] and at['The elves of Alvey']>at['Tales of the lands'] and at['Rumours']>at['Your days'] and at['The elves of Alvey']<at['Your days'],#l)
  check('a foe that waits comes first',l[at['Great foes']+1].foe=='eldorm')
  for i,r in ipairs(l) do check('no heading without a row',not r.head or l[i+1] and not l[i+1].head,r.text) end
  U.stack={}
  love=old
end

-- A blade reaches a head that sleeps on the ground ------------------------------------------------------------
do
  start() kit.strong()
  local S,N=require 'more.root.serpent',G.necks
  local v=P.eight_valley
  h.won=true h.x,h.y=v.cx+7,v.cy+7 G.populate(true) clean()
  local m=G.spawn('eight_serpent',v.cx,v.cy,{}) S.rouse(m)
  N.set(m,4,'asleep') m.naps[4]=20
  local x,y=N.bed(m,4)
  h.x,h.y=G.place(x+(x-m.x)*.2,y+(y-m.y)*.2,.26)
  check('the head lies outside the body',G.dist(h,m)-m.edge>1.6,G.dist(h,m)-m.edge)
  G.face(h,x,y) h.cool=0 local hp=m.pool[4] G.attack() for _=1,20 do G.update(1/30,0,0) end
  check('the blade cuts it there',m.pool[4]<hp-5,hp-m.pool[4])
end

-- A bow with the button ---------------------------------------------------------------------------------------------
do
  field() local bows=0 G.on('bow',function() bows=bows+1 end)
  h.sneak=true G.focus=nil M.act(false) check('a hero who sneaks bows',bows==1 and h.poseId=='bow' and not h.sneak)
  run(2) G.focus=nil M.act(false) check('a hero who stands strikes',bows==1)
  run(2) G.spawn('wolf',h.x+3,h.y,{target=h}) h.sneak=true G.focus=nil M.act(false) check('nobody bows to a wolf',bows==1)
end

-- The first blow from hiding is more than a bow ----------------------------------------------------------------------
do
  field() local bows=0 G.on('bow',function() bows=bows+1 end)
  local function press(id,far,weapon)
    clean() run(2) h.gear.weapon=G.item(weapon) G.recalc() h.pack={} G.give('arrow',20) h.sneak,G.target,h.cool=true,nil,0
    local m=G.spawn(id,h.x+far,h.y,{}) m.root=9 G.face(h,m.x,m.y) G.focus=nil bows=0 M.act(false) return m
  end
  press('deer',1,'dagger') check('a dagger strikes a deer from hiding',bows==0 and h.swingT)
  press('deer',6,'bow') check('an arrow flies at a deer from hiding',bows==0 and h.swingT)
  press('deer',6,'dagger') check('nobody strikes a deer 6 tiles away',bows==1)
end

-- A hard blow makes the bandage slip ----------------------------------------------------------------------------------
do
  field() local wolf=G.spawn('wolf',h.x+9,h.y,{}) wolf.root,wolf.think=99,99
  wolf.boss={days=3,title='A test'}
  local function bind(n,part)
    h.gear.shield=nil G.recalc() h.block,h.bandage,h.hp=0,nil,h.max*.3 h.pack={} G.give('bandage',1)
    M.use(h.pack[1])
    for _=1,n do h.hp=h.max*.3+h.max*part G.hurt(h,h.max*part,wolf,{pure=true}) end
    h.hp=h.max*.3 local from=h.hp run(3.6) return h.hp-from
  end
  local whole=G.binding() check('a bandage heals a lot',whole>25 and abs(bind(0,0)-whole)<3)
  check('a hard blow takes half of it',abs(bind(1,.2)-whole/2)<3) check('two take three quarters',abs(bind(2,.2)-whole/4)<3)
  check('small bites take nothing',abs(bind(5,.05)-whole)<3) check('the next bandage is whole again',abs(bind(0,0)-whole)<3)
  wolf.boss=nil check('the blow of a wolf changes nothing',abs(bind(2,.2)-whole)<3)
  local n=0 for _,l in ipairs(G.log) do if l[1]:find('pulls at the bandage',1,true) then n=n+1 end end check('one hint about it',n==1,n)
end

-- A potion that heals nothing stays in the pack ------------------------------------------------------------------------
do
  field() local Ushi=require 'more.east.ushi'
  h.pack={} G.give('heal_potion',2) G.give('bandage',3) G.give('cure_potion',1) h.hp=20 h.potionT=0
  local function item(id) for _,it in ipairs(h.pack) do if it.id==id then return it end end end
  Ushi.infect(h) for i=#G.log,1,-1 do G.log[i]=nil end
  check('the fever refuses a red potion',M.use(item 'heal_potion')==false and G.count 'heal_potion'==2 and heard 'helps against the fever')
  check('and a bandage',M.use(item 'bandage')==false and G.count 'bandage'==3 and not h.bandage)
  h.poison,h.poisonT=3,9 check('a bandage still closes a poisoned wound',M.use(item 'bandage')) h.bandage,h.poison=nil,nil
  h.potionT=0 M.use(item 'cure_potion') check('the cure ends it',not Ushi.fevered()) h.potionT=0 check('then the red potion works',M.use(item 'heal_potion') and G.count 'heal_potion'==1)
end

-- The dancer from Reedholm is not a person who stays at home -----------------------------------------------------------------------------------------
do
  local at={} for _,p in ipairs(P.people) do if p.town==11 then at[p.name]=true end end
  for _,f in ipairs(require('more.firstfire.dawn').friends or {}) do if f[5] and f[5]:find 'of Reedholm' then check('the guest '..f[1]..' has a name of his own',not at[f[1]]) end end
end

-- Trades and lessons ------------------------------------------------------------------------------------------------------------
do
  start()
  local n=0
  -- The best trader: the most honour, fine clothes, and clothes for work that save a fifth of the parts.
  for _,deal in ipairs{0,20} do
    h.honour,h.worn.deal=deal*20,deal
    for _,r in ipairs(X.recipes) do local d=X.items[r.id]
      local it={id=r.id,n=1,mat=r.parts[1][1]=='metal' and 'iron' or nil,made=not d.stack and (r.magic and 'magic' or true) or nil,q=d.slot and not r.magic and 2 or nil}
      local cost=M.partsPrice(it)
      if cost then n=n+1 check('nobody gets rich between two shops with '..r.id,M.price(it,true)<=max(1,cost*(deal==20 and .8 or .64)),M.price(it,true)..' for parts of '..cost) end
    end
  end
  check('the shops sell the parts of many things',n>200,n)
  h.honour,h.worn.deal=0,0
  local found=M.price({id='plate',n=1,mat='iron'},true) check('a find keeps its price',found==floor(G.value{id='plate',mat='iron'}*.45),found)
  -- The hero makes a bow from boards.
  for id in pairs(h.skills) do h.skills[id]=100 end h.pack={} G.give('board',30)
  local bow for _,r in ipairs(X.recipes) do if r.id=='bow' then bow=r end end
  for _,p in ipairs(bow.parts) do G.give(p[1],p[2]) end
  local it for _=1,9 do it=M.canMake(bow) and M.make(bow) if it then break end end
  check('a bow by hand is worth less than its parts',it and it.made and M.price(it,true)<M.partsPrice(it),it and M.price(it,true))
  -- Each skill with recipes goes up to 99 in fewer than 700 pieces.
  for _,id in ipairs{'alchemy','cooking','smithing','carpentry'} do
    for k in pairs(h.skills) do h.skills[k]=0 end h.skills[id]=60 h.mode[id]='raise'
    local n=0
    while h.skills[id]<99 and n<700 do
      local best for _,r in ipairs(X.recipes) do if r.skill==id and r.diff<=h.skills[id]+14 and (not best or r.diff>best.diff) then best=r end end
      n=n+1 G.train(id,M.lesson(best,best.diff),1.9)
    end
    check('a hero can master '..id,h.skills[id]>=99,h.skills[id])
  end
  for _,r in ipairs(X.recipes) do check('an easy recipe stays an easy lesson',M.lesson(r,r.diff)<=100.01 and M.lesson(r,r.diff)>=r.diff+6) end
end
end
