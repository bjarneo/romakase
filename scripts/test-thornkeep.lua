-- Test the rules of Thornkeep without a window. Run from the repository root: luajit scripts/test-thornkeep.lua
package.path='games/thornkeep/?.lua;'..package.path
local World,D,X=require 'world',require 'defs',require 'data'
local f=assert(io.open('games/thornkeep/world.bin','rb'))
local worldData=f:read('*a') f:close()
World.load(worldData)
local G,M=require 'game',require 'deeds'
local P=World.places
local opened,arg
G.open=function(name,a) opened,arg=name,a end
local passed=0
local function check(name,ok,extra) if not ok then error('FAILED: '..name..(extra and ' ('..tostring(extra)..')' or ''),2) end passed=passed+1 end
local function run(seconds,ix,iy) for _=1,seconds*30 do G.update(1/30,ix or 0,iy or 0) M.update(1/30) end end
local h
local function new(calling)
  math.randomseed(11)
  G.new(calling or 1,{name='Test'}) h=G.hero
  return h
end
local function strong()
  for k in pairs(h.skills) do h.skills[k]=90 end
  h.base.might,h.base.grace,h.base.wit=90,80,80
  h.gear.body=G.item('plate',1,{mat='ember',q=2}) h.gear.weapon=G.item('longsword',1,{mat='ember',q=2}) h.gear.shield=G.item('kite',1,{mat='ember',q=2})
  G.recalc() h.hp,h.mana,h.stam=h.max,h.maxMana,h.maxStam
end
local function clean() G.mobs,G.bodies,G.shots,G.zones={},{},{},{} G.spawnT=1e9 G.raidT=1e9 G.nightT=1e9 end

-- The shade must change when a tree falls or grows back.
do
  local x,y=math.floor(P.start[1]),math.floor(P.start[2])
  local i=World.at(x,y)
  local old,lit=World.thing[i],World.shade[i+1]
  World.set(x,y,'oak')
  local shade=World.shade[i+1]
  check('tree shade',shade<lit)
  local version=World.mapVersion
  World.swap(x,y,'stump',1)
  check('stump shade',World.shade[i+1]==lit)
  check('map after felling a tree',World.mapVersion~=version)
  version=World.mapVersion
  World.update(2,x+2,y)
  check('shade after regrowth',World.shade[i+1]==shade)
  check('map after regrowth',World.mapVersion~=version)
  World.set(x,y,old)
end

-- Every person, arch and entrance has room for the hero.
for i=1,#X.callings do new(i) check('calling '..i,h.hp==h.max and h.hp>40 and h.max>0 and World.clear(h.x,h.y,.26)) run(20) check('calm start '..i,h.hp==h.max) end
new()
for i,a in ipairs(P.arches) do G.travel(a.x+1,a.y+3) check(a.name,World.clear(h.x,h.y,.26) and h.arches[i]) end
for _,d in ipairs(P.dungeons) do h.won=true G.enter(d.ex,d.ey) check('enter '..d.name,h.y>=D.LAND) for l=1,#d.levels-1 do G.enter(d.levels[l].dx,d.levels[l].dy) end check('floor of '..d.name,World.clear(h.x,h.y,.26)) for _=1,#d.levels do local here for _,v in ipairs(d.levels) do if math.floor(v.uy/64)==math.floor(h.y/64) and math.floor(v.ux/64)==math.floor(h.x/64) then here=v end end if here then G.enter(here.ux,here.uy) end end check('leave '..d.name,h.y<D.LAND) end
h.won=nil
local last=P.dungeons[7]
G.travel(last.ex,last.ey+3) G.enter(last.ex,last.ey) check('Thornkeep stays shut',h.y<D.LAND)

-- The story: five lords, five seals, then the king.
new() strong() clean()
h.story=2
for i,l in ipairs(X.lords) do
  clean() h.hp=h.max h.cool=0
  G.travel(P.towns[1].x,P.towns[1].y+3,true) clean()
  local m=G.spawn(l.id,h.x+1.2,h.y) m.hp=5
  G.hurt(m,50,h,{})
  check(l.name..' falls',m.dead and #G.bodies>0)
  M.takeAll(G.bodies[#G.bodies])
  check(l.seal,h.seals[i])
  if i==6 then check('the ending opens',opened=='ending' and h.won and h.story==4) end
end

-- Combat, armour, weapons and spells.
local motion=require 'motion'
check('hero poses fit the atlas',#motion.poses<=D.heroCell.columns*D.heroCell.rows)
do
  local atlas=require 'atlas'
  local cell=D.heroCell
  local icons={}
  local function size(file)
    local png=assert(io.open('games/thornkeep/'..file,'rb'))
    local header=assert(png:read(24))
    png:close()
    local function number(offset)
      local a,b,c,d=header:byte(offset,offset+3)
      return ((a*256+b)*256+c)*256+d
    end
    return number(17),number(21)
  end
  local w,h=size('atlas.png')
  check('world atlas dimensions',w==atlas.w and h==atlas.h)
  for name in atlas.data:gmatch('@(i_%S+) ') do icons[name]=true end
  for id,item in pairs(X.items) do check('item icon '..id,icons[item.icon]) end
  for _,spell in ipairs(X.spells) do check('spell icon '..spell.id,icons['i_s_'..spell.id]) end
  w,h=size('figures.png')
  check('hero texture dimensions',atlas.heroW==2*cell.columns*cell.w and atlas.heroH==2*cell.rows*cell.h and w>=atlas.heroW and h>=atlas.heroH)
  for name,x,y,sw,sh in atlas.figures:gmatch('(%S+) (%d+) (%d+) (%d+) (%d+) ') do
    x,y=tonumber(x),tonumber(y)
    check('figure bounds '..name,x+sw<=w and y+sh<=h and (x>=atlas.heroW or y>=atlas.heroH))
  end
end
local strides={}
for i=0,11 do strides[motion.walk(i/3)]=true end
local steps=0 for _ in pairs(strides) do steps=steps+1 end
check('walk cycle',steps==12 and motion.walk(4)==motion.walk(0))
for _,fps in ipairs{30,60} do
  new() strong() clean()
  local m=G.spawn('orc',h.x+1,h.y)
  m.hp,m.max=500,500
  G.attack()
  local duration,elapsed,damage,frames=h.swingT,0,0,0
  local last=h.frame
  while h.swingT and elapsed<duration+.1 do
    local hp=m.hp
    G.updateHero(1/fps,0,0)
    elapsed=elapsed+1/fps
    if h.frame~=last then frames=frames+1 last=h.frame end
    if hp>m.hp then
      damage=damage+1
      check('contact pose at '..fps,h.frame==7 and m.flash>0 and m.recoilX>0)
      check('contact time at '..fps,elapsed>=duration*.62 and elapsed<duration*.62+1/fps)
    end
  end
  check('single hit at '..fps,damage==1 and h.cool==0 and h.frame==1)
  check('swing poses at '..fps,frames>=18)
  G.attack() G.updateHero(1/fps,0,0) G.dodge()
  local hp=m.hp
  run(1)
  check('roll cancels attack at '..fps,not h.swingT and m.hp==hp)
end
new() clean()
local orc=G.spawn('orc',h.x+1,h.y,{wind=.05,target=h})
G.updateMob(orc,1/30)
check('enemy downswing',orc.frame==10 and h.hp==h.max)
G.updateMob(orc,1/30)
check('enemy contact',orc.frame==7 and h.hp<h.max and h.recoilX<0)
G.updateMob(orc,.1)
check('enemy recovery',orc.frame==8)

new() strong() clean()
for id,d in pairs(X.items) do if d.kind=='weapon' then
  clean() h.gear.shield=nil h.gear.weapon=G.item(id,1,{mat='iron'}) G.recalc() h.hp=h.max h.stam=h.maxStam G.give('arrow',10)
  local m=G.spawn('troll',h.x+1.1,h.y) m.def=setmetatable({regen=0,sight=0},{__index=X.creatures.troll}) m.cool=1e9
  h.cool,h.swingT=0,nil h.fx,h.fy=1,0
  for _=1,3 do G.attack() run(2.4) end
  check('weapon '..id,m.hp<m.max)
end end
for _,s in ipairs(X.spells) do
  clean() h.spells[s.id]=true h.mana=h.maxMana h.cool=0 h.shade=nil h.hp=h.max*.5 h.poison,h.poisonT=3,9
  for _,p in ipairs(s.parts) do G.give(p[1],20) end
  if s.id=='bind' or s.id=='homeward' then if G.count('waystone')==0 then G.give('waystone') end end
  local m=G.spawn('troll',h.x+2,h.y) m.cool=1e9 m.root=30
  local before=h.mana
  h.skills.sorcery=100
  opened=nil G.cast(s.id) check('cast '..s.id,h.casting) run(2)
  check('mana for '..s.id,h.mana<before)
  if s.aim=='foe' or s.dmg then check('damage of '..s.id,m.hp<m.max or m.dead) end
  if s.id=='archway' then check('arch opens',opened=='arches') end
  if s.id=='wisp' then local w for _,q in ipairs(G.mobs) do if q.follow then w=q end end check('wisp comes',w) end
  h.skills.sorcery=90
end
-- Every creature can act for a while without a fault.
for id in pairs(X.creatures) do clean() new() strong() clean() local m=G.spawn(id,h.x+2,h.y+1,{target=h,alert=20}) h.hp=h.max run(8) check('creature '..id,m.x==m.x and h.hp==h.hp) end

-- Death and return.
new() clean() G.give('iron',5) h.gold=100
G.hurt(h,9999,nil,{pure=true})
check('death',h.shade and h.gold==50 and opened=='death' and G.count('tome')==1 and G.count('iron')==0)
M.do_.altar() check('altar',not h.shade and h.hp>0)
M.do_.body{body=G.bodies[#G.bodies]} check('remains',h.gold==100 and G.count('iron')==5)

-- Gather, craft, trade.
new() strong() clean()
for _,id in ipairs({'hatchet','pickaxe','rod','shovel'}) do G.give(id) end
local function find(use,ore) for y=30,480 do for x=30,480 do local t=World.thing[y*D.W+x] if t>0 and D.things[t].use==use and (not ore or D.things[t].ore==ore) and World.clear(x+.5,y+1.5,.27) then return x,y,D.things[t] end end end end
local function work(use,ore) local x,y,t=find(use,ore) h.x,h.y=x+.5,y+1.5 h.fx,h.fy=0,-1 h.cool=0 M.do_[use]{kind=use,x=x+.5,y=y+.5,tx=x,ty=y,thing=t} run(use=='pick' and 1 or 25) clean() end
work('chop') check('logs',G.count('log')>0)
for _,o in ipairs({'stone','copper_ore','iron_ore','silver_ore','ember_ore','frost_ore'}) do work('mine',o) check(o,G.count(o)>0) end
local herbs=0 for _,id in ipairs({'redcap','moonbell','frostfern','emberbloom','berries','grain','cabbage'}) do herbs=herbs+G.count(id) end
work('pick') local more=0 for _,id in ipairs({'redcap','moonbell','frostfern','emberbloom','berries','grain','cabbage'}) do more=more+G.count(id) end check('herbs',more>herbs)
local caught=false
for _=1,40 do M.do_.fish{x=h.x,y=h.y+2} for _=1,400 do run(1/30) if h.fishing and not h.fishing.wait then break end end if h.fishing then M.hook() end if G.count('anyfish')>0 then caught=true break end end check('fish',caught)
for _,r in ipairs(X.recipes) do
  h.pack={} G.weigh()
  local ok
  for _=1,25 do for _,p in ipairs(M.partsFor(r,'iron')) do local id=p[1]=='gem' and 'ruby' or p[1]=='anyfish' and 'fish' or p[1] G.give(id,p[2]) end ok=M.make(r,'iron') if ok then break end end
  check('recipe '..r.id,ok and G.count(r.id)>0)
end
for role,shop in pairs(X.shops) do
  local mob={npc={},name='x'}
  if #shop.sell>0 then local st=M.stock(role,mob) check('stock of '..role,#st>0) h.gold=99999 h.pack={} for i=#st,1,-1 do check('buy '..st[i].id,M.buy(st[i],1,st)) end local g=h.gold for i=#h.pack,1,-1 do if M.buys(role,h.pack[i]) then M.sell(h.pack[i],h.pack[i].n) end end check('sell at '..role,h.gold>g and h.gold<99999) end
end
for _=1,400 do local it=G.loot(math.random(1,6),math.random(0,3)) check('loot',X.items[it.id] and G.value(it)>0 and #G.itemName(it)>0) end

-- Skills stop at the cap and fade when asked.
new() for k in pairs(h.skills) do h.skills[k]=50 end
for _=1,3000 do G.train('blades',60) end check('skill cap',G.skillTotal()<=X.SKILLCAP+.001 and h.skills.blades<=50.001)
h.mode.fishing='fade' for _=1,3000 do G.train('blades',h.skills.blades+5) end check('skill fades',h.skills.blades>60 and h.skills.fishing<40 and G.skillTotal()<=X.SKILLCAP+.001)

-- Jobs.
new() strong() clean()
local kinds={}
for t=1,8 do for d=0,6 do
  G.clock=D.W and (d*1440+600)
  for _,q in ipairs(M.jobs(t)) do
    h.quests={} h.pack={} q.taken=nil M.accept(q) kinds[q.kind]=true
    local gold=h.gold
    if q.kind=='hunt' then for _=1,q.n do local m=G.spawn(q.mob,h.x+1,h.y) G.hurt(m,9999,h,{pure=true}) end check('hunt '..q.mob,M.ready(q)) M.finish(q)
    elseif q.kind=='bring' then G.give(q.item,q.n) check('bring '..q.item,M.ready(q)) M.finish(q)
    else local who for _,p in ipairs(P.people) do if p.name==q.to and p.town==q.toTown then who=p end end check('letter to '..q.to,who) M.do_.talk{mob={npc=who,name=who.name,x=h.x+1,y=h.y}} end
    check('pay',h.gold>gold and #h.quests==0)
    clean()
  end
end end
check('all job kinds',kinds.hunt and kinds.bring and kinds.deliver)
G.travel(P.towns[1].x,P.towns[1].y+4) clean()
local v=G.spawn('hen',h.x+1,h.y) v.def={name='x',hp=50,speed=3,side='ally',sight=0,ar=0} v.side='ally' v.npc={role='folk'}
local e=M.escort(v) M.startEscort(v,e) local t=P.towns[e.toTown] G.travel(t.x,t.y+4) G.spawnT=1e9 run(1) check('escort',#h.quests==0)

-- Beasts.
new() strong() clean() h.skills.taming=100
local x,y=G.place(300,300) h.x,h.y=x,y
local horse=G.spawn('horse',x+1,y) M.do_.tame{mob=horse} run(20) check('tame',horse.pet and #h.pets==1)
G.ride(horse) check('mount',h.mount==1 and h.mountPet) run(1,1,0) G.ride() check('dismount',not h.mount)
local pet for _,m in ipairs(G.mobs) do if m.pet then pet=m end end check('mount returns',pet)
M.board(pet) check('stable',#h.stable==1 and #h.pets==0) run(.1) M.claim(1) check('claim',#h.pets==1)

-- A house, a boat, a dig and the save.
clean() local built
for yy=280,330,3 do for xx=280,340,3 do h.x,h.y=xx+.5,yy+.5 local a,b=M.siteFor(1) if M.canBuild(1,a,b) then local deed=G.item('cabin_deed') h.pack={deed} built=M.build(deed,1,a,b) break end end if built then break end end
check('house',built and #G.houses==1 and G.count('cabin_deed')==0)
G.houses[1].store[1]=G.item('ruby',3) h.gold=5000 M.addStation(G.houses[1],'forge') check('station',#G.houses[1].add==1)
h.x,h.y=G.place(P.pier[1],P.pier[2]) G.give('boat') local kit for _,it in ipairs(h.pack) do if it.id=='boat' then kit=it end end
h.x,h.y=413.5,405.5 M.use(kit) check('boat',#G.boats==1) M.do_.board_boat{boat=G.boats[1]} check('board',h.boat) run(2,0,1) G.findFocus() M.do_.land{x=h.x,y=h.y} check('land',not h.boat and #G.boats==1)
local map=G.item('treasure_map',1,{dig=1}) G.add(map) G.give('shovel') M.use(map) h.x,h.y=G.place(P.digs[1][1],P.digs[1][2]) M.do_.treasure{x=h.x,y=h.y} for _=1,150 do h.hp=h.max run(1/30) end check('treasure',G.count('treasure_map')==0 and #G.bodies>0)
h.name='Test "quote" \\ end'
clean()
local text=M.pack() local s=assert(M.parse(text),'save does not parse')
World.raze(G.houses[1].build)
local gold,skills=h.gold,h.skills.blades
M.unpack(s) h=G.hero
check('save',h.gold==gold and math.abs(h.skills.blades-skills)<.01 and #G.houses==1 and G.houses[1].store[1].n==3 and h.name=='Test "quote" \\ end' and h.gear.weapon.mat=='ember' and #G.boats==1)
run(3) check('second save',M.parse(M.pack()))
check('a broken save',not M.parse('return {') and not M.parse('') and not M.parse(nil) and not M.parse('return {version=9}') and not M.parse(text:sub(1,#text-40)))
check('a hostile save',not M.parse('return {version=1,hero=os.exit()}'))
local house=G.houses[1]
local site=World.at(house.x,house.y)
local version=World.mapVersion
check('house on the map',World.build[site]==house.build and World.floor[site]>0)
World.load(worldData)
check('new realm clears the house',World.build[site]==0 and World.floor[site]==0 and World.mapVersion~=version)
print(('thornkeep: %d checks passed'):format(passed))
