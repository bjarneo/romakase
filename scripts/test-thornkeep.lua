-- Test the rules of Thornkeep without a window. Run from the repository root:
--   luajit scripts/test-thornkeep.lua           All parts. Each part is a process of its own, and 6 of them run at the same time.
--   luajit scripts/test-thornkeep.lua giants    One part: base, limits or the name of a content pack with a test
package.path='games/thornkeep/?.lua;'..package.path
local part=...
local packs=dofile('scripts/thornkeep/packs.lua')
if not part then
  -- A script that loads this file without the name of a part must not start all parts again in each part.
  assert(not os.getenv 'THORNKEEP_PART','A part of the rules test cannot start all parts. Give the name of a part.')
  local names={'limits','base'}
  packs('test',nil,function(_,name) names[#names+1]=name end)
  -- Start each part with the interpreter and the options of this process.
  local first,command=0,{}
  while arg[first-1] do first=first-1 end
  for i=first,0 do command[#command+1]="'"..arg[i].."'" end
  local f=assert(io.popen("printf '%s\\n' "..table.concat(names,' ')..' | THORNKEEP_PART=1 xargs -P 6 -n 1 '..table.concat(command,' ')..' 2>&1'))
  local passed,done=0,{}
  for line in f:lines() do
    print(line)
    local name,n=line:match('^thornkeep ([%w_]+): (%d+) checks passed$')
    if name then done[name]=true passed=passed+n end
  end
  f:close()
  for _,name in ipairs(names) do if not done[name] then print('FAILED: the part '..name) os.exit(1) end end
  print(('thornkeep: %d checks passed'):format(passed))
  os.exit(0)
end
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
local function finish() print(('thornkeep %s: %d checks passed'):format(part,passed)) end
if part~='base' then
  local kit={G=G,M=M,X=X,D=D,P=P,World=World,check=check,run=run,new=new,strong=strong,clean=clean,limits={},dense={},hero=function() return h end}
  new()
  -- The part limits checks the speed of the handheld. A pack can set limits for its own looks and add to the densest scene.
  if part=='limits' then packs('limits',kit) dofile('scripts/thornkeep/limits.lua')(kit)
  else assert(packs('test',kit,nil,part),'no part with the name '..part) end
  finish()
  os.exit(0)
end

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
  -- What the hero builds on a stump stays. The tree does not come back through it.
  World.swap(x,y,'stump',1) World.set(x,y,'forge') World.update(2,x+9,y)
  check('a forge on a stump',D.things[World.thing[i]].name=='forge')
  World.set(x,y,old)
end

-- Every person, arch and entrance has room for the hero.
for i=1,#X.callings do new(i) check('calling '..i,h.hp==h.max and h.hp>40 and h.max>0 and World.clear(h.x,h.y,.26)) run(20) check('calm start '..i,h.hp==h.max) end
new()
for i,a in ipairs(P.arches) do G.travel(a.x+1,a.y+3) check(a.name,World.clear(h.x,h.y,.26) and h.arches[i]) end
for _,d in ipairs(P.dungeons) do h.won=true G.enter(d.ex,d.ey) check('enter '..d.name,h.y>=D.LAND) for l=1,#d.levels-1 do G.enter(d.levels[l].dx,d.levels[l].dy) end check('floor of '..d.name,World.clear(h.x,h.y,.26)) for _=1,#d.levels do local here for _,v in ipairs(d.levels) do if math.floor(v.uy/64)==math.floor(h.y/64) and math.floor(v.ux/64)==math.floor(h.x/64) then here=v end end if here then G.enter(here.ux,here.uy) end end check('leave '..d.name,World.together(h.x,h.y,d.ex,d.ey)) end
h.won=nil
local last=P.dungeons[7]
G.travel(last.ex,last.ey+3) G.enter(last.ex,last.ey) check('Thornkeep stays shut',h.y<D.LAND)

-- A wrong name in a pack stops the game only near its place, so test each name of the map here.
for _,s in ipairs(P.spawns) do check('a creature of the map',X.creatures[s.k],s.k..' at '..s.x..','..s.y) check('a time of the map',not s.on or G.gates[s.on],s.on) end
for _,d in ipairs(P.dungeons) do check('a lord of a cave',not d.boss or X.creatures[d.boss],d.boss) end
for _,t in ipairs(P.towns) do for _,k in ipairs{'hunts','raiders'} do for _,id in ipairs(t[k] or {}) do check('a creature of a town',X.creatures[id],t.name..', '..id) end end end

-- The size of the map, its lists and its spaces. scripts/test-thornkeep-world.lua tests the tools that build new places.
do
  local W,H,LAND,SLOT=D.W,D.H,D.LAND,D.SLOT
  check('one byte holds each number of the map',#D.things<256 and #P.buildings<=255 and #P.regions<=100 and #P.towns<100 and #P.dungeons<=55)
  check('the light cells and the cave places',W<=64*16 and W%SLOT==0 and (H-LAND)%SLOT==0)
  -- Each level of a cave fills one place below the land. The hero and the creatures never leave it on foot.
  local used={}
  for i,d in ipairs(P.dungeons) do for l,v in ipairs(d.levels) do
    local a,b=World.level(v.ux,v.uy)
    local x0,y0,x1,y1=World.bounds(v.ux,v.uy)
    local key=x0..','..y0
    check('a level has a place of its own',a==d and b==l and not used[key] and x1-x0==SLOT-1 and y1-y0==SLOT-1 and x0%SLOT==0,d.name..' '..l)
    used[key]=true
    check('both stairs lie in the level',not v.dx or v.dx>x0 and v.dx<x1 and v.dy>y0 and v.dy<y1)
    check('the land and a cave are apart',not World.together(v.ux,v.uy,300,300) and World.together(v.ux,v.uy,v.ux+1,v.uy+1) and World.together(300,300,40,40))
    local open=false
    for k=0,SLOT-1 do for _,q in ipairs{{x0+k,y0},{x0+k,y1},{x0,y0+k},{x1,y0+k}} do if World.free(q[1]+.5,q[2]+.5) then open=true end end end
    check('rock closes the edge of the level',not open,d.name..' '..l)
  end end
  check('the land has no level',World.level(300,300)==nil)
  local x0,y0,x1,y1=World.bounds(300,300) check('the land is one space',x0==0 and y0==0 and x1==W-1 and y1==LAND-1)

  -- The banner names the level, and a creature only lives where the hero is.
  new() strong() h.won=true
  local d=P.dungeons[1]
  G.enter(d.ex,d.ey) G.visit()
  check('the banner names level 1',G.where==d.name and G.level==1 and G.part:find('Level 1 of '..#d.levels,1,true)==1,G.part)
  G.enter(d.levels[1].dx,d.levels[1].dy) G.visit()
  check('the banner names level 2',G.level==2 and G.part:find('Level 2 of '..#d.levels,1,true)==1 and G.whereT>3,G.part)
  local said for _,q in ipairs(G.log) do local text=type(q)=='table' and (q.text or q[1]) or q if tostring(text):find(d.name..', level 2 of '..#d.levels,1,true) then said=true end end
  check('the text at a stair',said)
  for _=1,4 do for _,s in ipairs(P.spawns) do s.alive,s.ready=nil,nil end G.populate(true) end
  for _,m in ipairs(G.mobs) do check('no creature of another level',World.together(m.x,m.y,h.x,h.y),m.name) end
  -- People stay in their own place too.
  local left,_,right=World.bounds(h.x,h.y)
  local near,far={name='Near',look='farmer',x=h.x+2,y=h.y},{name='Far',look='farmer',x=left>0 and left-1.5 or right+2.5,y=h.y}
  local x=h.x if left>0 then h.x=left+4.5 else h.x=right-4.5 end near.x=h.x
  P.people[#P.people+1]=near P.people[#P.people+1]=far
  G.populate(true)
  check('people of one place',G.live[near] and not G.live[far])
  P.people[#P.people],P.people[#P.people-1]=nil,nil h.x=x clean()
  G.enter(d.levels[1].ux,d.levels[1].uy) G.visit()
  check('the way out',h.y<LAND and G.level==nil and G.part==nil)
  check('a tile without a way',G.passage(300,300)==nil and G.passage(d.ex,d.ey)~=nil)
  -- The button at a stair or a rope calls the rule for ways. A pack with a deed of the same name would close all ropes.
  G.travel(P.start[1],P.start[2],true) clean() G.live={}
  local x,y=math.floor(h.x)+1,math.floor(h.y)
  local before,enter,went=World.thing[World.at(x,y)],G.enter,nil
  G.enter=function(a,b) went=a..','..b end
  for _,name in ipairs{'rope','shaft','shaft_open','down','up','cavemouth'} do
    World.set(x,y,name) went=nil h.fx,h.fy,h.cool,h.gather=1,0,0,nil G.findFocus()
    check('the button at '..name,G.focus and G.focus.tx==x and G.focus.ty==y and G.focus.label==(D.things[World.thing[World.at(x,y)]].use=='rope' and 'Climb' or 'Enter'),G.focus and G.focus.label)
    M.act(false) check('the way at '..name,went==x..','..y,went)
  end
  G.enter=enter World.set(x,y,before)

  -- World.shore finds the closest free tile at any distance. Compare it with a search over all tiles.
  local function roomy(x,y,boat)
    local list,seen={{x,y}},{[y*W+x]=true}
    local at=1
    while list[at] and #list<40 do
      local a,b=list[at][1],list[at][2] at=at+1
      for _,s in ipairs{{1,0},{-1,0},{0,1},{0,-1}} do local u,v=a+s[1],b+s[2] if not seen[v*W+u] and World.clear(u+.5,v+.5,.3,boat) then seen[v*W+u]=true list[#list+1]={u,v} end end
    end
    return #list>=40
  end
  math.randomseed(5)
  for k=1,24 do
    local boat=k%3==0
    local x,y=math.random(2,W-3),math.random(2,LAND-3)
    if k>18 then local v=P.dungeons[k%8+1].levels[1] x,y=v.ux+math.random(-6,6),v.uy+math.random(-6,6) boat=false end
    local a,b=World.shore(x+.5,y+.5,boat)
    local u0,v0,u1,v1=World.bounds(x,y)
    local best=1e9
    for v=v0,v1 do for u=u0,u1 do
      local q=(u-x)^2+(v-y)^2
      if q<best and World.clear(u+.5,v+.5,.3,boat) and roomy(u,v,boat) then best=q end
    end end
    check('the closest shore',a and math.abs((a-x-.5)^2+(b-y-.5)^2-best)<1e-6 and World.clear(a,b,.3,boat),x..','..y)
  end
  -- A pond is too small for a boat, and a closed yard is too small for the hero.
  for boat=0,1 do
    local px,py
    for y=60,LAND-60 do for x=60,LAND-60 do if not px and World.clear(x+.5,y+.5,.3,boat==1) and not roomy(x,y,boat==1) then px,py=x,y end end end
    check('a small place',px~=nil,boat)
    local a,b=World.shore(px+.5,py+.5,boat==1)
    check('a shore has a way on',a and roomy(math.floor(a),math.floor(b),boat==1),px..','..py)
  end

  -- A gorge stops the feet, but it does not stop the eyes, an arrow or a wing.
  local gx,gy
  for _,d in ipairs(P.dungeons) do for _,v in ipairs(d.levels) do if not gx then
    local x0,y0,x1,y1=World.bounds(v.ux,v.uy)
    for y=y0+4,y1-4 do for x=x0+6,x1-6 do if not gx then
      local fits=true
      for b=-3,3 do for a=-5,5 do local i=(y+b)*W+x+a if World.block[i]~=0 or World.thing[i]>0 then fits=false end end end
      if fits then gx,gy=x,y end
    end end end
  end end end
  check('a wide floor in a cave',gx~=nil)
  check('open ground',World.straight(gx-4,gy+.5,gx+4,gy+.5) and World.sight(gx-4,gy+.5,gx+4,gy+.5))
  for y=gy-2,gy+2 do for x=gx,gx+1 do World.height[y*W+x]=0 end end
  for y=gy-3,gy+2 do for x=gx-2,gx+1 do World.floor[y*W+x]=0 World.refresh(x,y) end end
  check('a gorge stops the feet',World.block[gy*W+gx]==1 and World.block[gy*W+gx-1]==1 and World.block[gy*W+gx-2]==0)
  check('the hero sees across a gorge',World.sight(gx-4,gy+.5,gx+4,gy+.5) and not World.straight(gx-4,gy+.5,gx+4,gy+.5))
  check('an arrow keeps its height above a gorge',math.abs(World.z(gx+.5,gy+.5)-D.RIM*D.HEIGHT)<=16 and World.z(gx+.5,gy+.5)>16)
  World.load(worldData)
  check('the gorge is gone',World.block[gy*W+gx]==0)
  -- A body walks through a gap of one tile, also when it does not stand before the middle of the gap.
  World.set(gx-1,gy,'boulder') World.set(gx+1,gy,'boulder')
  for _,r in ipairs{.26,.28,.34} do for q=2,98,4 do for _,side in ipairs{-.007,0,.007} do
    local e={x=gx+q/100,y=gy+1.6}
    for _=1,80 do if e.y>gy-.5 then World.move(e,side,-.086,r) end end
    check('a gap of one tile',e.y<=gy-.5,r..' '..q..' '..side)
  end end end
  World.load(worldData)

  -- A row in places.late names ground that a version changed. Nobody builds there.
  new() clean()
  local late,plan=P.late,1
  P.late={}
  local ax,ay
  for y=280,330,3 do for x=280,340,3 do if not ax and M.canBuild(plan,x,y) then ax,ay=x,y end end end
  check('a place for a cabin',ax~=nil)
  P.late={{name='A new place',x0=ax-9,y0=ay-9,x1=ax-1,y1=ay+3}}
  local can,why=M.canBuild(plan,ax,ay)
  check('a new place is closed for houses',not can and why=='Nobody may build here.',why)
  P.late[1].homes=true check('an open place',M.canBuild(plan,ax,ay))
  -- The house of an old save stands in the way of a new place. The hero gets back all that it cost.
  P.late={}
  local deed for id,t in pairs(X.items) do if t.house==plan then deed=id end end
  local it=G.item(deed) h.pack={it} h.bank={} h.bankGold=0
  h.x,h.y=G.place(ax-2,ay-2)
  check('a cabin',M.build(it,plan,ax,ay))
  local q=G.houses[1]
  q.store[1]=G.item('ruby',3) h.gold=5000 M.addStation(q,'forge')
  local paid=5000-h.gold
  local s=assert(M.parse(M.pack()))
  local kept=M.parse(M.pack())
  World.load(worldData)
  P.late={{name='A new place',x0=ax+1,y0=ay+1,x1=ax+30,y1=ay+30}}
  M.unpack(s) h=G.hero
  local rubies,deeds=0,0
  for _,l in ipairs{h.pack,h.bank} do for _,t in ipairs(l) do if t.id=='ruby' then rubies=rubies+(t.n or 1) elseif t.id==deed then deeds=deeds+1 end end end
  check('a house leaves a new place',#G.houses==0 and World.build[ay*W+ax]==0 and rubies==3 and deeds==1 and h.bankGold==paid and paid>0,rubies..' '..deeds..' '..tostring(h.bankGold))
  World.load(worldData)
  P.late={{name='A new place',x0=ax-40,y0=ay-40,x1=ax-2,y1=ay+30}}
  M.unpack(kept) h=G.hero
  check('a house beside a new place stays',#G.houses==1 and G.houses[1].store[1].n==3)
  P.late=late
  World.load(worldData)

  -- The hero dies on the sea. The remains lie on the land, and the boat stays on the water.
  new() clean() G.boats={} h.gold=80
  local bx,by
  for x=W-10,20,-3 do if not bx and World.clear(x+.5,LAND-29.5,.3,true) then bx,by=x+.5,LAND-29.5 end end
  h.x,h.y,h.boat=bx,by,true
  G.hurt(h,9999,nil,{pure=true})
  local body=G.bodies[#G.bodies]
  check('the remains lie on a shore',h.shade and body.hero and World.clear(body.x,body.y,.26) and #G.boats==1 and G.boats[1].x==bx and not h.boat)
  M.do_.altar() clean() G.boats={}
  h.x,h.y,h.boat=bx,by,true
  G.travel(P.towns[1].x,P.towns[1].y,true)
  check('the boat waits after a journey by magic',#G.boats==1 and G.boats[1].y==by and not h.boat)
  G.boats={}
  -- A blink over open water keeps the boat. A blink to the land leaves it at the shore.
  strong() h.x,h.y,h.fx,h.fy,h.boat=bx,by,-1,0,true
  G.release(X.spell.blink)
  check('a blink on the sea',h.boat and h.x<bx-4 and World.clear(h.x,h.y,.26,true) and #G.boats==0,h.x-bx)
  local sx,sy
  for y=20,LAND-20 do for x=20,W-20 do if not sx and World.clear(x+.5,y+.5,.3,true) and World.clear(x+6.5,y+.5,.3) and World.sight(x+.5,y+.5,x+6.5,y+.5) then sx,sy=x+.5,y+.5 end end end
  h.roll=0 h.x,h.y,h.fx,h.fy,h.boat=sx,sy,1,0,true
  G.release(X.spell.blink)
  check('a blink from the sea to the land',not h.boat and World.clear(h.x,h.y,.26) and #G.boats==1 and G.boats[1].x==sx,h.x-sx)
  G.boats={}

  -- A goal in a cave shows at the door of the cave, and the map of a level follows each change below the land.
  -- A cave of a pack can have more doors, and it can start in another cave.
  local function door(d,x,y)
    for _,q in ipairs(d.doors or {}) do if q.x==x and q.y==y then return true end end
    if d.ey>=LAND then return door(World.level(d.ex,d.ey),x,y) end
    return d.ex==x and d.ey==y
  end
  for _,d in ipairs(P.dungeons) do for _,v in ipairs(d.levels) do
    local x,y=World.door(v.ux+.5,v.uy+.5)
    check('the door of a level',x and y<LAND and door(d,x,y),d.name)
  end end
  local x,y=World.door(300.5,300.5) check('a place on the land is its own door',x==300.5 and y==300.5)
  local v=P.dungeons[1].levels[1]
  local below,above=World.caveVersion,World.mapVersion
  World.set(v.ux+1,v.uy+1,'boulder') World.set(v.ux+1,v.uy+1,nil)
  check('the map of a level sees a change',World.caveVersion==below+2 and World.mapVersion==above)

  -- One byte holds the number of a house. The numbers of sold houses serve again, and nobody builds without a number.
  new() clean() World.load(worldData)
  local list=P.buildings
  local stock=#list
  ax,ay=nil,nil
  for y=280,330,3 do for x=280,340,3 do if not ax and M.canBuild(plan,x,y) then ax,ay=x,y end end end
  local seen={}
  for n=1,3 do
    local it=G.item(deed) h.pack[#h.pack+1]=it h.gold=0
    h.x,h.y=G.place(ax-2,ay-2)
    check('a cabin again',M.build(it,plan,ax,ay))
    seen[n]=World.build[ay*W+ax]
    check('the number leads to the house',list[seen[n]].house==G.houses[#G.houses] and not list[seen[n]].gone)
    M.raze(G.houses[#G.houses])
    check('the ground is free again',World.build[ay*W+ax]==0 and list[seen[n]].gone)
  end
  check('a sold house gives its number back',seen[1]==stock+1 and seen[2]==seen[1] and seen[3]==seen[1] and #list==stock+1,table.concat(seen,' '))
  list[stock+1]=nil
  while #list<255 do list[#list+1]={} end
  local ok,why=M.canBuild(plan,ax,ay)
  check('no number is free',not ok and why=='The realm has no room for one more house.',why)
  list[200].gone=true
  check('one number is free',World.number()==200 and M.canBuild(plan,ax,ay))
  while #list>stock do list[#list]=nil end
  h.pack={} World.load(worldData)
end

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
local models,cast,hero=require 'models',require 'cast',require 'hero'
do
  local atlas=require 'atlas'
  local icons={}
  local png=assert(io.open('games/thornkeep/atlas.png','rb'))
  local header=assert(png:read(24))
  png:close()
  local function number(offset)
    local a,b,c,d=header:byte(offset,offset+3)
    return ((a*256+b)*256+c)*256+d
  end
  check('world atlas dimensions',number(17)==atlas.w and number(21)==atlas.h)
  for name in atlas.data:gmatch('@(i_%S+) ') do icons[name]=true end
  for id,item in pairs(X.items) do check('item icon '..id,icons[item.icon]) end
  for _,spell in ipairs(X.spells) do check('spell icon '..spell.id,icons['i_s_'..spell.id]) end
end
-- Every figure has a look, and every pose gives shapes with numbers inside the largest picture.
local ffi=require 'ffi'
local rig=require 'rig'
local shapes=ffi.new('tk_shape[?]',4096)
local looks={}
G.look=function(name) looks[name]=looks[name] or models.look(cast[name].model,cast[name].o) return looks[name] end
local function sound(look,pose,angle)
  local n=models.trace(look,angle or 0,pose,shapes,0)
  local x0,y0,x1,y1=rig.bounds()
  return n>0 and n<=look.shapes and x1>x0 and y1>y0 and x1-x0<=1020 and y1-y0<=508 and x0>-1020 and y0>-508
end
local function rest() return {step=0,pace=0,run=0,wind=0,hit=0,follow=0,time=0,fall=0,roll=0,low=0,trail=0,past=ffi.new('float[27]'),cast=false,fly=false} end
for _,c in ipairs(cast) do
  local look=G.look(c.name)
  check('size of '..c.name,look.shapes>0 and look.shapes<=400 and look.leg>0)
  for _,change in ipairs{{},{step=.3,pace=1},{step=.7,pace=1.15,run=1},{step=.9,pace=1,run=2},{wind=1},{hit=1},{follow=1},{fall=1},{fall=.5,time=3.9},{fly=true,time=1.3}} do
    local pose=rest()
    for k,v in pairs(change) do pose[k]=v end
    for a=0,7 do check('pose of '..c.name,sound(look,pose,a*math.pi/4)) end
  end
end
for id,c in pairs(X.creatures) do check('look of '..id,cast[c.look]) end
for _,p in ipairs(P.people) do check('look of '..p.name,cast[p.look]) end
new() strong()
for id,d in pairs(X.items) do if d.slot then
  h.gear[d.slot]=G.item(id,1,{mat='iron'})
  for mount=0,#X.mounts do
    h.mount,h.dirty=mount>0 and mount or nil,true
    local pose=rest() pose.trail,pose.hit=1,1
    check('hero with '..id,sound(hero.look(h),pose,1))
  end
  h.mount=nil
  check('fallen hero with '..id,sound(hero.fallen(h),rest(),1))
end end
-- Weapons and shields: their size, their options and their icons.
do
  local arms=require 'arms'
  local icons=require('atlas').data
  local function count(build,o) return rig.record({build=build},o).count end
  local function gear(id,o) h.gear={weapon=G.item(id,1,o)} h.venom=nil return hero.options(h) end
  -- The rules hold the reach of an item in tiles, and one tile has 22.6 pixels. These are the reach and the length that fit together
  -- for each style. An item with a longer reach needs a longer shape, and each shape stays within 4 pixels.
  local fits={sword={1.75,17.3},knife={1.5,8.6},mace={1.65,14.9},axe={1.65,15},double={1.85,15},hammer={1.8,15.5},spear={2.5,20.4},staff={1.9,15.7}}
  -- Lay a weapon along the picture and measure it without its flames and its mist.
  local function length(name)
    local look=rig.record({build=arms.arm},{weapon=arms.weapons[name].style,shape=name})
    rig.view(0,1)
    local n=rig.N+arms.TOOL*12
    for i=0,11 do n[i]=(i==0 or i==6) and 1 or i==9 and -1 or 0 end
    look.m.roll,look.m.flame,look.m.mist=nil
    for n=168,190 do rig.Z[n]=0 end
    local pose=rest() pose.hit=1
    arms.move(look,pose)
    rig.trace(look,shapes,0)
    local _,_,x=rig.bounds()
    return x
  end
  -- Each shape has an icon for the lists and one for the pack, and each fills its size.
  local function icon(name,size)
    local w,h=icons:match('@i_'..name..(size>32 and '_big' or '')..' %d+ %d+ (%d+) (%d+) ')
    local side=w and math.max(tonumber(w),tonumber(h))
    check('icon of '..name,side and side<=size and side>=size-4,side)
  end
  -- A pose that hides the weapon also hides its chain, its flames, its mist and its drops.
  for _,name in ipairs(arms.order) do
    local look=rig.record({build=arms.arm},{weapon=arms.weapons[name].style,shape=name,flame=true,mist=true,venom=true})
    rig.view(0,1)
    rig.Z[arms.TOOL],look.m.roll=0,nil
    arms.move(look,rest())
    check('no part of a hidden '..name,rig.trace(look,shapes,0)==0)
  end
  check('many shapes',#arms.order>=38 and #arms.shieldOrder>=13)
  local light={sword=true,knife=true,mace=true,axe=true}
  for _,name in ipairs(arms.order) do
    local row=arms.weapons[name]
    local style=row.style
    check('usual shape of '..name,arms.weapons[arms.usual[style]].style==style)
    local fit=fits[style]
    if fit then
      local far,item=length(name),X.items[name]
      check('length of '..name,math.abs(far-row.tip)<=1.7,far)
      if item and item.reach then check('reach of '..name,math.abs(far-fit[2]-(item.reach-fit[1])*22.6)<=4,far) end
    end
    local plain=count(arms.arm,{weapon=style,shape=name})
    check('shapes of '..name,plain>0 and plain<=28,plain)
    for _,o in ipairs{{flame=true},{mist=true},{venom=true},{flame=true,mist=true,venom=true}} do
      o.weapon,o.shape,o.runes=style,name,3
      local more=count(arms.arm,o)-plain
      check('effects of '..name,more>=0 and more<=9,more)
      -- A weapon for one hand and a shield have at most 55 shapes together. Then the hero on a horse stays below his limit in each gear.
      check('the weight of '..name,plain+more<=(light[style] and 32 or 37),plain+more)
    end
    icon(name,32) icon(name,48)
    for mount=0,1 do
      local look=models.look('human',{skin=0xf0c8a4,shirt=0x9a6a3c,weapon=style,shape=name,flame=true,mist=true,tip=fit and row.tip,mount=mount>0 and cast.horse.o or nil})
      for a=0,7 do
        check('pose with '..name,sound(look,rest(),a*math.pi/4))
        -- The turn between the flat side and the viewer. 0 shows only the edge.
        local n=rig.N+arms.TOOL*12
        local turn=math.deg(math.atan2(n[9],n[10]))%180
        check('flat side of '..name,style=='cross' or math.min(turn,180-turn)>=36,turn)
      end
      local pose=rest() pose.trail,pose.hit=1,1 check('blow with '..name,sound(look,pose,1))
      -- The point of a long weapon stays above the ground.
      if fit then
        for _,change in ipairs{{},{pace=1},{pace=1,run=1,step=.5},{low=1},{low=1,pace=.6,step=.25},{hit=1},{hit=.5,follow=.5},{follow=1}} do
          pose=rest() for k,v in pairs(change) do pose[k]=v end
          models.trace(look,0,pose,shapes,0)
          local n=rig.N+arms.TOOL*12
          local up=(n[8]*row.tip+n[11])*.5-(n[4]*row.tip+n[7])*math.cos(math.pi/6)
          check('the height of '..name,up>=0,up)
        end
      end
    end
  end
  for _,name in ipairs(arms.shieldOrder) do
    local n=count(arms.board,{board=name})
    check('shapes of '..name,n>0 and n<=20,n)
    icon(name,32) icon(name,48)
    check('pose with '..name,sound(models.look('human',{skin=0xf0c8a4,shirt=0x9a6a3c,shield=0x24508a,board=name}),rest(),1))
    check('the marks of '..name,count(arms.board,{board=name,wards=2})==n+2 and count(arms.board,{board=name,wards=7})==n+3)
  end
  -- The slow clock starts again at 4 and the stride at 1. A shape that moves by itself must not jump then.
  do
    local nodes={168,190}
    local function places(look,time,step)
      rig.view(0,1)
      for _,n in ipairs{arms.TOOL,arms.GUARD} do for i=0,11 do rig.N[n*12+i]=(i==0 or i==6) and 1 or i==9 and -1 or 0 end end
      local pose=rest() pose.time,pose.step,pose.pace=time,step,1
      arms.move(look,pose)
      local l={}
      for n=nodes[1],nodes[2] do l[#l+1]={rig.N[n*12+3],rig.N[n*12+7],rig.Z[n]} end
      return l
    end
    local function steady(name,look)
      look.m.roll=nil
      for n=nodes[1],nodes[2] do for i=0,11 do rig.N[n*12+i]=0 end rig.Z[n]=1 end
      local a=places(look,.31,.22)
      for _,q in ipairs{{4.31,.22},{.31,1.22}} do
        for _,p in ipairs(places(look,q[1],q[2])) do
          local near=99
          for _,o in ipairs(a) do near=math.min(near,math.abs(p[1]-o[1])+math.abs(p[2]-o[2])+math.abs(p[3]-o[3])) end
          check('no jump of '..name,near<.01,near)
        end
      end
    end
    for _,name in ipairs{'longsword','war_flail','widowkiss','greataxe','bow'} do
      for _,o in ipairs{{flame=true},{mist=true},{venom=true}} do o.weapon,o.shape=arms.weapons[name].style,name steady('the effects of '..name,rig.record({build=arms.arm},o)) end
    end
    for n=1,3 do steady(n..' lights on a shield',rig.record({build=arms.board},{board='kite',wards=n})) end
  end
  -- A polished face that turns away from the light keeps its colour. A plain face there is almost black.
  do
    local sculpt=require 'sculpt'
    local function tone(glow)
      -- The light comes from the upper left. This face looks to the lower right.
      local look=rig.record({build=function(s) rig.quad(s,{-13,7,13},{5,-14,13},{13,-7,-13},{-5,14,-13},0xc0783c,0,glow) end},{})
      rig.view(0,1)
      for i=0,11 do rig.N[i]=(i==0 or i==5 or i==10) and 1 or 0 end
      local n=rig.trace(look,shapes,0)
      local c=sculpt.new(64,64,32,32) sculpt.clear(c) sculpt.face(c,0) sculpt.paint(c,shapes,0,n)
      local most=0
      for i=0,64*64-1 do if c.px[i*4+3]>250 then most=math.max(most,c.px[i*4]) end end
      return most
    end
    local dark,sheen,bright=tone(),tone(rig.SHEEN),tone(true)
    check('the shades of polished metal',dark>0 and sheen>dark and bright>sheen,('%d %d %d'):format(dark,sheen,bright))
  end
  -- Each item names a shape of its own style. A strong creature can hold a great sword in one hand.
  for id,d in pairs(X.items) do
    if d.slot=='weapon' then local row=arms.weapons[d.shape or id] check('shape of '..id,row and row.style==d.style)
    elseif d.slot=='shield' then check('shape of '..id,arms.shields[d.shape or id]) end
  end
  -- The icon of a burning or a cold item has room for its flames and flakes.
  for id,d in pairs(X.items) do
    if d.slot=='weapon' or d.slot=='shield' then
      for _,mat in ipairs{'ember','frost'} do
        local o=hero.options({style={},gear={[d.slot]={id=id,n=1,mat=mat}}},nil,true)
        local name=d.slot=='shield' and arms.guard(o.board).name or arms.find(o.weapon,o.shape).name
        local s=arms.picture(d.slot,name,o,arms.scale(d.slot,name,32),52,52)
        local edge,full=0,0
        for i=0,51 do edge=math.max(edge,s.px[i*4+3],s.px[(i+51*52)*4+3],s.px[i*52*4+3],s.px[(i*52+51)*4+3]) end
        for i=0,52*52-1 do if s.px[i*4+3]>0 then full=full+1 end end
        check('icon of '..mat..' '..id,edge==0 and full>90,full)
      end
    end
  end
  for _,c in ipairs(cast) do
    local o=c.o
    if c.model=='human' and o.shape then check('weapon of '..c.name,o.weapon and arms.weapons[o.shape]) end
    if o.board then check('shield of '..c.name,arms.shields[o.board] and o.shield) end
    -- The streak of a creature has the length of its weapon.
    if c.model=='human' and o.tip then check('streak of '..c.name,models.look('human',o).o.tip==arms.find(o.weapon,o.shape).tip) end
    for _,as in ipairs(c.others or {}) do check('other look of '..c.name,cast[as] and cast[as].model==c.model and cast[as].w==c.w) end
  end
  -- The tools of people who work. A new kind of a pack shows a sword until the pack draws it.
  for _,name in ipairs{'pick','rod','torch'} do
    local look=models.look('human',{skin=0xf0c8a4,shirt=0x9a6a3c,weapon=name})
    check('the tool '..name,arms.find(name)==arms.weapons[name] and arms.find(name).name==name and count(arms.arm,{weapon=name})<=28 and sound(look,rest(),1))
    if name~='torch' then icon(name,32) icon(name,48) end
  end
  check('a new kind of weapon',arms.find('flail')==arms.weapons[arms.usual.sword] and models.look('human',{skin=0xf0c8a4,shirt=0x9a6a3c,weapon='flail'}).count>0)
  check('an unknown shape',arms.find('axe','nothing')==arms.weapons.axe and arms.guard('nothing')==arms.shields.round_shield and models.look('human',{weapon='sword',shape='nothing',shield=0x24508a,board='nothing',skin=0xf0c8a4,shirt=0x9a6a3c}).count>0)
  -- The metal, the marks and the venom change the look.
  new()
  local o=gear('longsword',{mat='iron'}) local plain=o.streak
  check('a plain blade',o.weapon=='sword' and o.shape=='longsword' and o.tip==arms.weapons.longsword.tip and o.runes==0 and not o.flame and not o.mist and not o.glow)
  o=gear('longsword',{mat='ember'}) check('ember burns',o.flame and o.glow and not o.mist and o.streak~=plain)
  o=gear('longsword',{mat='frost'}) check('frost is cold',o.mist and o.glow and not o.flame and o.streak~=plain)
  o=gear('longsword',{mat='iron',marks={fire=5,might=3}}) check('marks on a blade',o.flame and o.runes==2)
  o=gear('longsword',{mat='iron',marks={cold=1,might=1,wit=1,speed=1}}) check('at most three marks show',o.mist and o.runes==3)
  -- The streak of a thrust reaches ahead of the point at the contact. It has no size when the arm rests or pulls back.
  for _,id in ipairs{'spear','dagger'} do
    o=gear(id,{mat='iron'}) check('the streak of a thrust with '..id,o.tip==arms.weapons[id].tip and o.streak==plain)
    local look=models.look('human',o)
    local function reach(new,old,trail)
      local pose=rest()
      pose.trail,pose[new]=trail,1
      for j=0,8 do for k,name in ipairs{'wind','hit','follow'} do pose.past[j*3+k-1]=(name==new and 1-j/8 or 0)+(name==old and j/8 or 0) end end
      -- The thrust goes to the right of the picture, so the light changes the right side.
      check('pose of a thrust with '..id,sound(look,pose,math.pi*1.5))
      return select(3,rig.bounds())
    end
    local far=reach('hit','wind',1)-reach('hit','wind',0)
    check('a thrust with '..id..' shows',far>=5 and far<=18,far)
    check('a thrust with '..id..' ends',reach('hit','hit',1)==reach('hit','hit',0) and reach('follow','hit',1)==reach('follow','hit',0))
  end
  o=gear('bow',{mat='iron'}) check('a bow leaves no streak',not o.tip and not o.streak)
  -- The arrow lies on the string from the draw to the contact. Then the shot flies, and the bow is empty.
  for _,id in ipairs{'bow','crossbow'} do
    local look=models.look('human',gear(id,{mat='iron'}))
    local function parts(wind,hit,follow) local pose=rest() pose.wind,pose.hit,pose.follow=wind,hit,follow return models.trace(look,0,pose,shapes,0) end
    local empty=parts(0,1,0)
    check('the arrow of a '..id,parts(.6,0,0)==empty+2 and parts(.5,.5,0)==empty+2 and parts(.02,.98,0)==empty+2 and parts(0,.4,.6)==empty and parts(.1,0,0)==empty and parts(.05,.1,.2)==empty,empty)
  end
  X.items.trial={id='trial',name='Trial',slot='weapon',style='sword',shape='emberfang'}
  h.gear={weapon={id='trial',n=1,mat='iron'}} check('a blade with its own streak',hero.options(h).streak==arms.weapons.emberfang.streak)
  X.items.trial=nil
  o=gear('bow',{mat='iron'}) check('a bow is of wood',o.metal==arms.weapons.bow.stuff and o.quiver)
  h.gear={weapon=G.item('axe',1,{mat='iron'}),shield=G.item('kite',1,{mat='copper'})} h.venom=nil
  o=hero.options(h) check('the shield follows its metal',o.board=='kite' and o.shield and o.rim~=o.metal and o.wards==0)
  h.gear.shield.marks={might=2,wit=1} check('marks on a shield',hero.options(h).wards==2)
  h.dirty=true
  local dry=hero.look(h) check('the look stays',hero.look(h)==dry)
  h.venom=5 local wet=hero.look(h) check('venom shows',wet~=dry and wet.count>dry.count and hero.look(h)==wet)
  h.venom=0 check('venom ends',hero.look(h)==dry)
  h.venom=5 check('the look of a mount with venom',hero.ready(h,1) and not hero.ready(h,1)) h.venom=0
  -- A burning weapon and a cold one give light by night.
  local function light(mat) h.gear={weapon=G.item('axe',1,{mat=mat})} h.dirty=true return hero.look(h).light end
  check('light of a weapon',light('ember').fire and light('frost') and not light('frost').fire and not light('iron'))
  -- A dropped weapon or shield lies flat around its place and still burns. Armour has its own model, and other items show their icon.
  for id,d in pairs(X.items) do
    local arm=d.slot=='weapon' or d.slot=='shield'
    local look=hero.lying{id=id,n=1,mat='ember'}
    check('the model of '..id..' on the ground',(look~=nil)==(arm or hero.form{id=id}~=nil))
    if look and arm then
      check('the light of '..id..' on the ground',d.slot=='shield' or look.light.fire)
      for a=0,7 do
        local pose=rest() pose.fall=1
        check('pose of '..id..' on the ground',sound(look,pose,a*math.pi/4))
        local x0,y0,x1,y1=rig.bounds()
        check('place of '..id..' on the ground',math.abs(x0+x1)<=24 and math.abs(y0+y1)<=24 and y1-y0<=50,('%d %d %d %d'):format(x0,y0,x1,y1))
      end
    end
  end
  -- An arrow has a shaft and a head, and both show only while the hand draws the string.
  for _,id in ipairs{'bow','crossbow'} do
    local look=models.look('human',gear(id,{mat='iron'}))
    local pose=rest()
    local n=models.trace(look,1,pose,shapes,0)
    pose.wind=1
    check('the arrow of a '..id,models.trace(look,1,pose,shapes,0)==n+2)
  end
  -- An arrow in flight burns, freezes or drips like the bow of its source.
  local function arrow(id,o) h.gear={weapon=G.item(id,1,o)} h.dirty=true return hero.arrow{source=h} end
  h.venom=nil
  local shaft=arrow('bow',{mat='iron'})
  check('a plain arrow',not shaft.light and arrow('longbow',{mat='iron'})==shaft and arrow('crossbow',{mat='iron'})~=shaft)
  check('an arrow of fire and one of frost',arrow('bow',{mat='ember'}).light.fire and arrow('bow',{mat='iron',marks={fire=2}}).light.fire and arrow('bow',{mat='frost'}).m.mist)
  h.venom=3 check('an arrow with venom',arrow('bow',{mat='iron'}).m.drip) h.venom=nil
  check('the arrow of an orc',hero.arrow{source={look=G.look'orc_archer'}}==shaft and hero.arrow{source={look=G.look'orc_archer'},o={fire=2}}.light.fire)
  for _,look in ipairs{shaft,hero.arrow(),arrow('crossbow',{mat='frost'})} do
    for a=0,7 do local pose=rest() pose.fall=1 check('pose of an arrow',sound(look,pose,a*math.pi/4)) end
  end
  h.dirty=true
  for _,name in ipairs{'ranger','orc_archer','skeleton_archer','brigand'} do
    local bare={} for k,v in pairs(cast[name].o) do bare[k]=v end bare.quiver=nil
    check('the quiver of '..name,G.look(name).count>=models.look('human',bare).count+10)
  end
  -- Flames need more pictures of the slow clock than a plain blade.
  local function pictures(mat)
    local e={x=9,y=9,fx=1,fy=0}
    h.gear={weapon=G.item('axe',1,{mat=mat})}
    local look=models.look('human',hero.options(h))
    local n,last=0
    for i=0,240 do local a=motion.update(e,look,i/60) if a.pose.time~=last then n,last=n+1,a.pose.time end end
    return n
  end
  check('the clock of a flame',pictures('ember')>=1.8*pictures('iron'))
  -- A strong creature leaves a streak in its blow, and an orc leaves none. Each picture of a streak has a key of its own.
  local function streaks(name)
    local e={x=9,y=9,fx=1,fy=0,def={time=1.4}}
    local look,keys,n,same=G.look(name),{},0,0
    motion.update(e,look,0)
    e.wind=e.def.time*motion.wind
    for i=1,90 do
      e.wind=e.wind and e.wind>1/60 and e.wind-1/60 or nil
      local a=motion.update(e,look,i/60)
      if a.pose.trail>0 then n=n+1 if keys[a.key] then same=same+1 end keys[a.key]=true check('streak of '..name,sound(look,a.pose,a.angle)) end
    end
    return n,same
  end
  for _,name in ipairs{'hollow_king','cinder_maul','white_pike','the_stag','daemon'} do local n,same=streaks(name) check('streak of '..name,n>=8 and same==0,n) end
  check('no streak of an orc',streaks('orc')==0)
  -- A pack adds a shape with one call. The table for its models holds the module.
  check('the arms in the kit of the packs',models.kit.Arms==arms)
  arms.weapon('trial_blade','sword',18,{3,0,14,0},function(p) p.leaf(.6,{2,1.5,14,1.2,18}) p.grip(-3,1,.8) p.ball(p.s,-3.6,0,0,1,p.f) end)
  arms.shield('trial_board',0x24508a,function(p) p.egg(p.s,0,0,0,1,6,6,p.p) end)
  check('a shape of a pack',models.look('human',{weapon='sword',shape='trial_blade',shield=0x24508a,board='trial_board',skin=0xf0c8a4,shirt=0x9a6a3c}).count>0)
  arms.weapons.trial_blade,arms.shields.trial_board=nil,nil
  arms.order[#arms.order]=nil arms.shieldOrder[#arms.shieldOrder]=nil
  local s,n=arms.picture('weapon','greataxe',{},1.5,64,64) local full=0
  for i=0,64*64-1 do if s.px[i*4+3]>0 then full=full+1 end end
  check('the picture of a weapon',n>0 and full>200 and full<2400,full)
end
-- Armour: the forms, their size, their icons, and what a full set does. The items of the test have the names of the forms.
do
  local plates=require 'plates'
  local icons=require('atlas').data
  local names={body='leather studded ringmail chainmail plate fluted warden dusk bale rime bone drakescale leafsteel firstfire wyrmscale',
    head='helm great visored winged horned warden dusk bale rime bone dragon leafsteel firstfire wyrmscale',
    hands='iron fluted warden dusk bale rime bone leafsteel firstfire wyrmscale plain soft',barding='steel warden dusk bale rime bone leafsteel firstfire wyrmscale'}
  names.shins,names.feet=names.hands,names.hands
  local slots={body='body',head='head',hands='hands',shins='legs',feet='feet',barding='steed'}
  -- One rider has 340 shapes at most. A mount has 111, a weapon for one hand and a shield 71, and a cloak 54. The rest is for the hero and his armour.
  -- A back that no cloak hides has 14 shapes more.
  local most,back={body=47,head=18,hands=10,shins=16,feet=16,barding=40},14
  local added={}
  local function trial(part,form)
    local id='trial_'..part..'_'..form
    X.items[id]=X.items[id] or {id=id,name=id,kind='armor',slot=slots[part],form=form,ar=1,value=1,weight=1} added[id]=true
    return {id=id,n=1}
  end
  local function look(h,mount) return models.look('human',hero.options(h,mount)) end
  local function person(gear) return {hero=true,style={skin=1,cut=1,hair=1,shirt=1},gear=gear or {}} end
  local bare=look(person())
  -- An icon for the lists and one for the pack. Each one fills its size.
  local function icon(name)
    for _,size in ipairs{32,48} do
      local w,h=icons:match('@i_'..name..(size>32 and '_big' or '')..' %d+ %d+ (%d+) (%d+) ')
      local side=w and math.max(tonumber(w),tonumber(h))
      check('icon of '..name,side and side<=size and side>=size-4,side)
    end
  end
  for part,list in pairs(names) do
    local n=0
    for form in list:gmatch('%S+') do
      n=n+1
      check('the form '..form..' of the part '..part,plates.forms[part][form])
      local it=trial(part,form)
      local a,b=hero.form(it) check('the form of an item '..form,a==part and b==form)
      -- The piece on the ground has the shapes of the form, and some for the cloth or the hand inside it.
      local thing=hero.lying(it)
      check('the shapes of '..part..' '..form,thing.count>0 and thing.count<=most[part]+(part=='body' and back or 12),thing.count)
      for a=0,7 do
        for fall=0,1 do local pose=rest() pose.fall=fall check('pose of '..part..' '..form..' on the ground',sound(thing,pose,a*math.pi/4)) end
        local x0,y0,x1,y1=rig.bounds()
        check('place of '..part..' '..form..' on the ground',x0>-32 and x1<32 and y0>-52 and y1<16,('%d %d %d %d'):format(x0,y0,x1,y1))
      end
      if part~='barding' then
        for _,cloak in ipairs{true,false} do
          local s=rig.record({build=function(s) local m=s.m m.w,m.arm,m.shin,m.human=.88,6.25,6.3,true plates.wear(s,s.o,{[part]=plates.forms[part][form]}) end},{[plates.option[part]]=form,cloak=cloak or nil})
          check('the number of shapes of '..part..' '..form,s.count>0 and s.count<=most[part]+(part=='body' and not cloak and back or 0),s.count)
        end
        local worn=look(person{[slots[part]]=it})
        check('the piece '..part..' '..form..' shows',worn.shapes~=bare.shapes or part=='feet')
        for a=0,7 do check('pose with '..part..' '..form,sound(worn,rest(),a*math.pi/4)) end
      end
      -- Its picture in the pack.
      for _,size in ipairs{32,48} do
        local s,k=plates.picture(part,form,hero.alone(it),plates.scale(part,form,size),size+2,size+2)
        local full=0
        for i=0,s.w*s.h-1 do if s.px[i*4+3]>0 then full=full+1 end end
        check('picture of '..part..' '..form,k>0 and full>size*size*.15 and full<size*size,full)
      end
    end
    check('each form of the part '..part..' is in the test',n==#plates.order[part],n)
  end
  for _,name in ipairs{'leather','studded','mail','chain','plate','scale','fluted_plate','gauntlets','greaves','warboots','helm','great','dragonhelm','visored_helm','winged_helm','horned_helm','barding'} do icon(name) end
  -- A full set of four pieces has one name, a small effect that moves, and its own colours.
  local acts={{'rest'},{'walk',1.7},{'run',4.6},{'blow'},{'roll'}}
  for _,act in ipairs(bare.acts) do acts[#acts+1]={act,0,true} end
  local ran=0
  for name,colour in pairs(plates.sets) do
    local function set(n) local g={} for i,part in ipairs{'body','head','hands','shins','feet'} do if i<=n then g[slots[part]]=trial(part,name) end end return g end
    for _,word in ipairs{'plate','helm','gauntlets','greaves'} do icon(name..'_'..word) end
    local full,three=look(person(set(4))),look(person(set(3)))
    check('the effect of the set '..name,full.m.aura and full.fine and not three.m.aura)
    check('the shapes of the set '..name,full.shapes<=100+back,full.shapes)
    -- The heaviest gear of the hero beside a set. A mount has 111 shapes at most, and one rider has 340.
    local heavy=person(set(5))
    for slot,id in pairs{weapon='runeblade',shield='kite',cloak='cloak'} do heavy.gear[slot]={id=id,mat='ember',n=1,marks={fire=9,might=1,wit=1}} end
    if not X.items.runeblade then heavy.gear.weapon.id='longsword' end
    check('the hero with all gear and the set '..name,look(heavy).shapes<=229,look(heavy).shapes)
    -- The effect moves with the slow clock, and each of its shapes stays near the body.
    local seen,pictures={},0
    for i=0,15 do
      local pose=rest() pose.time=i/16
      check('the effect of '..name..' stays near',sound(full,pose,0))
      local x0,y0,x1,y1=rig.bounds()
      check('the place of the effect of '..name,x0>-60 and x1<60 and y0>-130 and y1<40,('%d %d %d %d'):format(x0,y0,x1,y1))
      local sum=0
      for k=0,models.trace(full,0,pose,shapes,0)-1 do sum=sum*1.01+shapes[k].ax*3+shapes[k].ay end
      if not seen[sum] then seen[sum]=true pictures=pictures+1 end
    end
    check('the effect of '..name..' moves',pictures>=8,pictures)
    -- Every movement, on foot and on each mount.
    for mount=0,#X.mounts do
      local rider=look(person(set(5)),mount)
      for _,act in ipairs(acts) do if not act[3] or rider.acts[act[1]] then
        local e={x=0,y=0,z=0,fx=1,fy=0,cool=0,hero=true,def={time=1.2}}
        for i=1,24 do
          e.x=e.x+(act[2] or 0)/12
          if act[3] then e.poseId,e.poseT,e.poseAt,e.pose=act[1],1,.5,1-i/24 elseif act[1]=='blow' then e.swingT,e.swingAt=1.1,1.1*motion.contact*(1-i/24) elseif act[1]=='roll' then e.rollT,e.roll,e.rollX,e.rollY=.26,.26*(1-i/24),1,0 end
          local a=motion.update(e,rider,i/12)
          -- A movement can add the shapes that all people share, such as an open mouth. A picture of the hero stays far below the page.
          if i%6==0 then for side=0,7 do
            local n=models.trace(rider,side*math.pi/4,a.pose,shapes,0)
            local x0,y0,x1,y1=rig.bounds()
            ran=ran+1
            check(('%s in the movement %s on mount %d'):format(name,act[1],mount),n>0 and n<=rider.shapes+rider.spare.count and x1-x0>20 and x1-x0<300 and y1-y0>20 and y1-y0<300,('%d shapes, %.0f by %.0f'):format(n,x1-x0,y1-y0))
          end end
        end
      end end
    end
    -- The same forms fit a body of another size, such as the one of a lord.
    local wide=models.look('human',{skin=0xb06a4a,shirt=0x5a4a4e,wide=1.5,arm=1.7,k=1.36,armor=name,helm=name,hands=name,shins=name,feet=name,weapon='hammer',shape='slagheart',metal=0xff8a3a})
    for a=0,7 do check('a wide body with '..name,sound(wide,rest(),a*math.pi/4)) end
    check('colours of the set '..name,colour.c)
  end
  check('many pictures of the sets',ran>10000,ran)
  -- Each worn piece shows. The body draws its own simple hands and legs only without a piece for them.
  local steel=look(person{body=trial('body','plate')})
  local both=look(person{body=trial('body','plate'),hands=trial('hands','bale'),legs=trial('shins','rime')})
  check('gauntlets and greaves over a plate',both.o.hands=='bale' and both.o.shins=='rime' and plates.suit(both.o).hands.name=='bale' and plates.suit(steel.o).hands.name=='plain')
  check('gloves of another file',plates.suit{armor='plate',hands='softgloves'}.hands==nil and plates.suit{armor='plate',shins='kilt'}.shins==nil)
  check('no armour',next(plates.suit{})==nil)
  -- A robe hides the greaves of a person on foot. A rider has no long robe, so they show.
  local robe={id='robe',n=1}
  local under,plain=person{body=robe,legs=trial('shins','bale'),feet=trial('feet','iron')},person{body=robe,feet=trial('feet','iron')}
  check('greaves below a robe',look(under).shapes==look(plain).shapes and plates.suit(look(under).o).feet and look(under,1).shapes>look(plain,1).shapes)
  -- The metal gives the colour of a plain piece. A set has its own colours. A dye changes both, and a guise changes the form.
  local function options(id,o) local it=trial('body',id) for k,v in pairs(o or {}) do it[k]=v end return hero.options(person{body=it}) end
  local old=X.dyes
  X.dyes={trial_red={name='Red',c=0xff0000}}
  check('the metal of a plate',options('plate',{mat='copper'}).armorc~=options('plate',{mat='silver'}).armorc)
  check('the colours of a set',options('warden',{mat='copper'}).armorc==nil)
  check('a dye on armour',options('plate',{dye='trial_red'}).armorc~=options('plate').armorc and options('warden',{dye='trial_red'}).armorc)
  check('a dye that nobody knows',options('plate',{dye='nothing'}).armorc==options('plate').armorc)
  local function field(dye) return hero.options(person{shield={id='kite',n=1,dye=dye}}).shield end
  check('a dye on a shield and on a cloak',field('trial_red')==0xff0000 and field()~=0xff0000 and hero.options(person{cloak={id='cloak',n=1,dye='trial_red'}}).cloak==0xff0000)
  trial('body','bone') trial('head','bone')
  check('a guise',options('plate',{guise='trial_body_bone'}).armor=='bone' and options('plate',{guise='trial_head_bone'}).armor=='plate' and options('plate',{guise='nothing'}).armor=='plate')
  X.dyes=old
  -- An item without an icon and with a form that nobody draws cannot stop the game.
  X.items.trial_odd={id='trial_odd',name='Odd',kind='armor',slot='body',form='nothing',ar=1,value=1,weight=1} added.trial_odd=true
  local odd={id='trial_odd',n=1}
  check('an unknown form',look(person{body=odd}).shapes>0 and not hero.form(odd) and not hero.lying(odd) and sound(look(person{body=odd}),rest(),1))
  -- The armour of a steed fits each beast that carries the hero, has few shapes, and takes the place of the saddle.
  for id,o in pairs(cast.mounts) do if (o.model or 'beast')=='beast' then
    local more={} for k,v in pairs(o) do more[k]=v end more.saddle,more.pack,more.reins,more.fur,more.ridge=nil,nil,nil,nil,nil
    local plain=models.look('beast',more).count
    for _,form in ipairs(plates.order.barding) do
      local it=trial('barding',form)
      local q=hero.barded(o,it)
      local steed=models.look('beast',q)
      check('the armour '..form..' of the '..id,steed.count-plain>20 and steed.count-plain<=40,steed.count-plain)
      check('one table for one armour',hero.barded(o,it)==q and q~=o)
      for a=0,7 do for step=0,3 do local pose=rest() pose.pace,pose.step=1,step/4 check('pose of the '..id..' in armour',sound(steed,pose,a*math.pi/4)) end end
    end
  end end
  check('no armour for a dragon',hero.barded({model='dragon'},trial('barding','steel')).barding==nil)
  local rider=person{steed=trial('barding','rime'),body=trial('body','rime')}
  check('the look of a rider',look(rider,1).mount.o.barding=='rime' and look(person(),1).mount.o.barding==nil)
  local beast={def={ride=1},mob='horse'}
  check('a beast with its armour',hero.steed(rider,beast).o.barding=='rime' and hero.steed(rider,beast)==hero.steed(rider,beast) and not hero.steed(person(),beast) and not hero.steed(rider,{def={},mob='wolf'}))
  local coat=rider.gear.steed
  local cold=hero.steed(rider,beast)
  rider.gear.steed={id=coat.id,n=1} check('the same armour keeps its look',hero.steed(rider,beast)==cold)
  trial('barding','bale') rider.gear.steed={id=coat.id,n=1,guise='trial_barding_bale'} check('a guise on the armour of a steed',hero.steed(rider,beast).o.barding=='bale')
  rider.gear.steed=coat check('the first armour again',hero.steed(rider,beast).o.barding=='rime')
  rider.steed='bear' check('only the chosen steed wears armour',not hero.steed(rider,beast)) rider.steed=nil
  -- The menu shows a rider on foot, and it does not record his look again.
  rider.mount,rider.dirty=1,true
  local up,foot=hero.look(rider),hero.look(rider,0)
  check('a rider on foot',up.mount and not foot.mount and hero.look(rider,0)==foot and hero.look(rider)==up)
  -- A pack adds a form with one call.
  plates.form('body','trial',function(p) p.on(p.CHEST) p.orb(0,0,0,4,4,4) p.pair(function(y) p.bar(0,y*4,0,0,y*7,3,1,.3,p.f) p.leaf(0,y*4,0,0,y*8,6,1,0,0) end) end,{shirt=0x202020})
  check('a form of a pack',look(person{body=trial('body','trial')}).shapes>0 and hero.lying(trial('body','trial')).count>0)
  -- A helm with the option open shows the face.
  local function cap(open) plates.form('head','trial',function(p) p.on(p.HEAD) p.orb(-.5,0,1.6,3.4,3.4,2.4) end,{open=open}) return look(person{head=trial('head','trial')}).shapes end
  check('an open helm',cap(true)>=cap(false)+3)
  for _,part in ipairs{'body','head'} do plates.forms[part].trial=nil plates.order[part][#plates.order[part]]=nil end
  for id in pairs(added) do X.items[id]=nil end
end
-- The card of the hero in the menu. It is drawn again only after a change of the look, the pose or the size. A stand-in for LÖVE keeps its pixels.
do
  local before,released=love,0
  local function data(w,h) local px=ffi.new('uint8_t[?]',w*h*4) return {getFFIPointer=function() return px end,release=function() end,w=w,h=h,px=px} end
  local function image(d) return {setFilter=function() end,release=function() released=released+1 end,replacePixels=function(q,p) q.px=p.px q.w,q.h=p.w,p.h end} end
  love={graphics={getSupported=function() return {} end,newImage=image},image={newImageData=data}}
  local other=package.loaded.stage
  package.loaded.stage=nil
  local stage=require 'stage'
  stage.load(nil,0)
  check('a card without instancing',not stage.gpu)
  local h=G.hero
  local look=models.look('human',hero.options{style={skin=1,cut=2,hair=3,shirt=2},gear={body={id='plate',n=1},weapon={id='longsword',n=1}}})
  local pose=rest()
  local q={look=look,angle=.7,pose=pose,key=1}
  local function size() local n=models.trace(look,.7,pose,shapes,0) local x0,y0,x1,y1=rig.bounds() return ('%d %.3f %.3f %.3f %.3f'):format(n,x0,y0,x1,y1) end
  local world,c=size(),{camera=12}
  local function drawn(k,w) local n=stage.stats.cells local p=stage.card(c,q,k or 2,w or 120,150,60,130) return stage.stats.cells-n,p end
  local function full(p) local n=0 for i=3,p.w*p.h*4-1,4 do if p.px[i]>0 then n=n+1 end end return n end
  local n,p=drawn()
  check('the first picture of a card',n==1 and p.w==120 and p.h==150 and full(p)>1500 and full(p)<9000,p.px and full(p))
  check('a card keeps its picture',drawn()==0)
  check('a picture in the world after a card',size()==world and look.size==1,size()..' and '..world)
  local small=full(p)
  q.key=2 check('a new pose',drawn()==1 and drawn()==0)
  n,p=drawn(2.6) check('a new size',n==1 and full(p)>small and drawn(2.6)==0)
  q.look=models.look('human',{skin=0xf0c8a4,shirt=0x9a6a3c}) check('a new look',drawn(2.6)==1 and drawn(2.6)==0)
  check('a new window',drawn(2.6,140)==1 and released==1)
  stage.reset() check('a new window mode',drawn(2.6,140)==1)
  love,package.loaded.stage=before,other
end
-- A stride covers the ground, so the feet do not slide. A person walks at a slow speed and runs at a high one.
do
  local man,horse=G.look('farmer'),G.look('horse')
  local tile=motion.TILE
  local slow,walk=motion.stride(man,1*tile,0)
  local fast,run=motion.stride(man,4.7*tile,0)
  check('person walks and runs',walk==0 and run>.9 and slow>20 and slow<32 and fast>50 and fast<70)
  local gaits={}
  for i,v in ipairs{1,2.5,7} do local c,g=motion.stride(horse,v*tile,i-1) gaits[i]=g check('stride of a horse',c>18 and c<90) end
  check('gaits of a horse',gaits[1]==0 and gaits[2]==1 and gaits[3]==2)
  local _,g=motion.stride(horse,8.4*math.sqrt(horse.leg),1) check('a horse keeps its gait',g==1)
  for _,fps in ipairs{30,60} do
    local e={x=10,y=10,fx=1,fy=0}
    local steps,beats=0,0
    local a=motion.update(e,man,0)
    local last=a.step
    for i=1,fps*4 do
      e.x=e.x+4.7/fps
      a=motion.update(e,man,i/fps)
      -- The first move jumps to the leading foot. That jump is not a step.
      if i>1 and a.step<last then steps=steps+1 end last=a.step
      if a.beat then beats=beats+1 end
    end
    local want=4*4.7*tile/fast
    check('strides at '..fps,math.abs(steps-want)<=1.5 and math.abs(beats-2*want)<=2.5 and a.pace>.9)
    for i=1,fps do a=motion.update(e,man,4+i/fps) end
    check('stand at '..fps,a.pace==0 and a.pose.pace==0)
    -- A turn takes the short way and ends exactly.
    e.fx,e.fy=0,1
    for i=1,fps do a=motion.update(e,man,5+i/fps) end
    check('turn at '..fps,math.abs(a.heading-math.pi/4)<.001)
  end
end
-- The weights of a blow stay between 0 and 1 and change without a jump.
do
  local last={0,0,0}
  for i=0,1200 do
    local t=i/1000
    local w,s,f=motion.blow(t,.3,.13,.16,.25)
    check('weights of a blow',w>=0 and s>=0 and f>=0 and w+s+f<=1.0001)
    check('smooth blow',math.abs(w-last[1])<.05 and math.abs(s-last[2])<.05 and math.abs(f-last[3])<.05)
    last={w,s,f}
    if math.abs(t-.3)<.0001 then check('blow lands',s>.99) end
  end
end
-- Animals with four legs, in each of their movements.
do
  local beast=models.beast
  local n,N,pi=beast.nodes,rig.N,math.pi
  local up,out=math.cos(math.rad(30)),math.sin(math.rad(30))
  -- The place of a point on a node: forward, to the left and above the ground.
  local function place(k,x,y,z)
    local m=N+k*12
    local a,b,c=m[0]*x+m[1]*y+m[2]*z+m[3],m[4]*x+m[5]*y+m[6]*z+m[7],m[8]*x+m[9]*y+m[10]*z+m[11]
    return b*out+c*up,a,c*out-b*up
  end
  local function lowest(look)
    local z=1e9
    for i=0,look.limbCount-1 do
      local p=look.limbs[i]
      local _,_,a=place(p.n1,p.x1,p.y1,p.z1) local _,_,b=place(p.n2,p.x2,p.y2,p.z2)
      z=math.min(z,a-p.r1,b-p.r2)
    end
    for i=0,look.eggCount-1 do
      local p=look.eggs[i]
      local m=N+p.n*12
      local a,b,c=m[8]*out-m[4]*up,m[9]*out-m[5]*up,m[10]*out-m[6]*up
      local _,_,q=place(p.n,p.x,p.y,p.z)
      z=math.min(z,q-math.sqrt((a*p.rx)^2+(b*p.ry)^2+(c*p.rz)^2))
    end
    return z
  end
  -- A movement at u. Its blow is in the middle.
  local function moving(act,u)
    local p=rest()
    p.act,p.u,p.k,p.hop=act,u,1,(act=='pounce' or act=='leap') and u>.2 and u<.5 and 1 or 0
    p.wind,p.hit,p.follow=u<.45 and 1 or 0,u>=.45 and u<.6 and 1 or 0,u>=.6 and 1.6*(1-u) or 0
    return p
  end
  local function mouth(look,p)
    rig.view(0,1) look:move(p)
    local a,b=N+n.jaw*12,N+n.skull*12
    return math.acos(math.max(-1,math.min(1,a[0]*b[0]+a[4]*b[4]+a[8]*b[8])))
  end
  check('movements of an animal',#beast.acts<=20)
  -- The most shapes of the animals that come in groups and of the bears. Any other animal has the limit of a boss.
  local most={wolf=90,dire_wolf=90,frost_wolf=90,boar=90,war_boar=90,rat=90,panther=90,sheep=90,ram=90,ox=90,deer=90,stag=90,rabbit=90,horse=90,nightmare=90,bear=60,white_bear=60,saddled=120}
  local count=0
  for _,c in ipairs(cast) do if c.model=='beast' then
    count=count+1
    local look,name,still=G.look(c.name),c.name,{}
    check('shapes of '..name,look.shapes<=(most[name] or 260),look.shapes)
    check('small movements of '..name,#look.idle>=(c.o.idle and 1 or 3)) for _,q in ipairs(look.idle) do check('small movement of '..name,look.acts[q[1]] and q[2]>=.5) end
    rig.view(0,1) look:move(rest()) check(name..' stands on the ground',math.abs(lowest(look))<.3,lowest(look))
    for k=n.trunk,n.tail do still[k]={place(k,0,0,0)} end
    for _,act in ipairs(beast.acts) do
      local far=0
      for u=.1,.91,.1 do
        rig.view(0,1) look:move(moving(act,u))
        check(('%s stays above the ground in %s'):format(name,act),lowest(look)>-.6,lowest(look))
        for k,q in pairs(still) do local x,y,z=place(k,0,0,0) far=math.max(far,math.abs(x-q[1]),math.abs(y-q[2]),math.abs(z-q[3])) end
      end
      check(('%s shows %s'):format(name,act),far>look.m.leg4*.08,far)
      for a=0,7 do for _,u in ipairs{.3,.5,.7} do check(('%s in %s'):format(name,act),sound(look,moving(act,u),a*pi/4)) end end
    end
    local dead=rest() dead.fall=1 rig.view(0,1) look:move(dead) check('a dead '..name..' lies on the ground',lowest(look)>-.6 and lowest(look)<.3,lowest(look))
    check('closed mouth of '..name,mouth(look,rest())<.01)
    for _,act in ipairs{'roar','howl','heavy','breath'} do local wide=0 for u=.1,.91,.1 do wide=math.max(wide,mouth(look,moving(act,u))) end check(name..' opens its mouth in '..act,wide>.3 or act=='heavy' and look.m.heavy=='gore',wide) end
    if look.m.strike=='bite' then local p=rest() p.wind=1 check('bite of '..name,mouth(look,p)>.5) end
    -- A wide blow goes from the left to the right with a front paw in the air, or with the head.
    local function around(u)
      rig.view(0,1) look:move(moving('sweep',u))
      local _,y,z=place(look.m.strike=='paw' and n.paw+2 or n.skull,look.m.strike=='paw' and 0 or look.m.hr*1.5,0,0)
      return y/look.m.L,z/look.m.leg4
    end
    local left,high=around(.3) local right=around(.5)
    check('the wide blow of '..name,left>.35 and right<-.25 and (look.m.strike~='paw' or high>.6),left..' '..right)
    -- The hind paws stand on the ground in the rise of a kick. They fly out behind the body and stay there after the blow.
    local function hind(u)
      rig.view(0,1) look:move(u and moving('kick',u) or rest())
      local x1,_,z1=place(n.paw,0,0,0) local x2,_,z2=place(n.paw+1,0,0,0)
      return (x1+x2)/2/look.m.leg4,(z1+z2)/2/look.m.leg4
    end
    local x0,z0=hind()
    for _,q in ipairs{{.3,0,.02},{.5,1.3,3},{.6,1,3},{1,0,.02}} do local x,z=hind(q[1]) check(('kick of %s at %.1f'):format(name,q[1]),z-z0>=q[2]-.02 and z-z0<=q[3] and (q[2]==0 or x-x0<-.6),z-z0) end
    -- A bow brings the head down between the front legs, and the croup stays up.
    local _,_,head=place(n.skull,0,0,0) local _,_,croup=place(n.rump,0,0,0)
    local bow=moving('kneel',1) bow.wind,bow.hit,bow.follow=0,0,0 rig.view(0,1) look:move(bow)
    local _,_,low=place(n.skull,0,0,0) local _,_,high=place(n.rump,0,0,0)
    check('bow of '..name,(low<head*.7 or c.o.kind=='rat') and high>croup*.95,low/head)
    -- Most animals with hoofs lie down in sit. The other ones have the shoulders high above the croup.
    -- As a short movement, sit starts and ends at the normal pose, and the head turns to both sides.
    local function sit(u)
      local p=moving('sit',u) p.wind,p.hit,p.follow=0,0,0 rig.view(0,1) look:move(p)
      local _,_,a=place(n.front,0,0,0) local _,_,b=place(n.rump,0,0,0)
      local _,y=place(n.skull,0,0,0) local _,y1=place(n.skull,1,0,0)
      return (a-b)/look.m.hip,b/look.m.z,y1-y
    end
    local slope,down,ahead=sit(1)
    check(name..' sits',down<.95 and math.abs(ahead)<.01 and (look.m.hoof and not look.m.haunches and math.abs(slope)<.2 or slope>.5),slope)
    local _,z1,left=sit(.34) local _,z2,right=sit(.67) check(name..' looks to both sides',z1<.95 and z2<.95 and left>.5 and right<-.5,left..' '..right)
    for u=0,.99,.99 do local _,z=sit(u) check('the ends of a short sit of '..name,math.abs(z*look.m.z-croup)<.2,z*look.m.z-croup) end
    -- In the warning of a charge, a front paw scrapes the ground. After the run, the head hangs low and the paws stand apart.
    local function part(act,u,w,f,at,pace)
      local p=moving(act,u) p.wind,p.hit,p.follow,p.at,p.pace,p.run,p.step=w,0,f,at,pace or 0,2,.3 rig.view(0,1) look:move(p)
      local x,y=place(n.paw+3,0,0,0) local _,_,z=place(n.skull,0,0,0)
      check(('%s of %s at %.2f stays above the ground'):format(act,name,u),lowest(look)>-.6,lowest(look))
      return x,z,math.abs(y)
    end
    local front,back=-99,99 for u=.08,.36,.01 do local x=part('charge',u,1,0,.4) front,back=math.max(front,x),math.min(back,x) end
    check(name..' scrapes the ground',front-back>look.m.leg4*.6,(front-back)/look.m.leg4)
    local _,_,beside=part('charge',.1,1,0,.4) part('charge',.6,0,.8,.4,1)
    local _,tired,apart=part('charge',.8,0,.4,.4)
    check('the rest of '..name..' after a charge',(tired<head*.87 or c.o.kind=='rat') and apart>beside+look.m.leg4*.1,tired/head)
    -- The same rest follows a big blow, but only when the animal has the time for it.
    for _,act in ipairs{'heavy','pounce','rear','stomp'} do
      local _,z1=part(act,.75,0,.4,.5) local _,z2=part(act,.75,0,.4,.7)
      check(('the rest of %s after %s'):format(name,act),c.o.kind=='rat' or z1<z2*.85 and z1<head*.87,z1/z2)
    end
    -- The raised front paws come out of the chest, also on short legs. 1 is the radius of the chest.
    for act,least in pairs{rear=1.4,stomp=1.15} do
      local far=0
      for u=.25,.4,.01 do
        part(act,u,1,0,.45)
        local x0,y0,z0=place(n.trunk,look.m.hip,0,0) local x1,y1,z1=place(n.trunk,look.m.hip+1,0,0)
        for paw=n.paw+2,n.paw+3 do
          local x,y,z=place(paw,0,0,0) x,y,z=x-x0,y-y0,z-z0
          -- Behind the shoulders, only the way from the middle line of the body counts.
          local back=math.min(0,x*(x1-x0)+y*(y1-y0)+z*(z1-z0))
          far=math.max(far,math.sqrt(math.max(0,x*x+y*y+z*z-back*back))/look.m.R)
        end
      end
      check(('%s shows its front paws in %s'):format(name,act),far>least,far)
    end
    -- The body sways in a long warning, so the animal is never still before its blow.
    for _,act in ipairs{'heavy','rear','stomp','kick','sweep'} do
      local low,high=99,-99
      for u=.2,.36,.01 do part(act,u,1,0,.7) local _,y=place(n.skull,0,0,0) low,high=math.min(low,y),math.max(high,y) end
      check(('%s sways in the warning of %s'):format(name,act),high-low>look.m.L*.015,(high-low)/look.m.L)
    end
  end end
  check('animals',count>=17)
  -- A wrong name in a row of a pack gives an error with this name.
  for key,value in pairs{kind='wolv',ears='sharp',tail='brush',horn='bul',strike='bit',heavy='rais'} do
    local ok,why=pcall(models.look,'beast',{c=0x808080,[key]=value})
    check('wrong name of '..key,not ok and why:find(value,1,true),why)
  end
  -- A look can have parts of its own, and an animal without a tail is possible.
  local plain={kind='wolf',c=0x808080,tail='none'}
  local bare=models.look('beast',plain).shapes
  plain.saddle=0x4a2a22 check('a light saddle has 12 shapes',models.look('beast',plain).shapes==bare+12) plain.saddle=nil
  plain.more=function(s) s.node=40 rig.ball(s,0,0,0,1,0xffffff) end
  plain.moves=function(s,p) rig.spot(40,n.skull,0,0,9+p.time) end
  local own=models.look('beast',plain)
  rig.view(0,1) own:move(rest())
  local x,y,z=place(40,0,0,0) local x2,y2,z2=place(n.skull,0,0,9)
  check('parts of its own',own.shapes==bare+1 and math.abs(x-x2)+math.abs(y-y2)+math.abs(z-z2)<.001)
  -- The direction of a node on the ground, from the picture itself. It is 0 down the picture and pi/2 to the left, like a heading.
  local function points(k)
    local m=N+k*12
    return math.atan2(-m[0],m[4]*out+m[8]*up)
  end
  -- An animal turns on the spot with steps. A paw that stands on the ground stays there, and equal keys give equal pictures.
  for _,name in ipairs{'wolf','bear','horse','ox','deer','rat'} do
    local look=G.look(name)
    local e={x=300,y=300,fx=1,fy=0,def={time=1}}
    local a=motion.update(e,look,0)
    e.fx,e.fy=-1,0
    local foot,steps,way,drift,seen,lead,count={},0,0,0,{},0,0
    for i=1,150 do
      -- It walks on for the last 60 pictures.
      if i>90 then e.x=e.x-1.7/60 end
      local before=a.heading
      a=motion.update(e,look,i/60,64)
      local p=a.pose
      local text=('%f %f %f %f %f %f'):format(a.angle,p.step,p.pace,p.run,p.time,p.turn)
      check('the key of a turn is exact',a.key%1==0 and a.key<2^53 and (not seen[a.key] or seen[a.key]==text)) seen[a.key]=text
      if i<=90 then
        local s=(a.heading-before+pi)%(2*pi)-pi
        way=way+math.abs(s)*look.tread
        rig.view(a.angle,look.size) look:move(p)
        check(name..' points along its heading',math.abs((points(n.trunk)-a.angle+pi)%(2*pi)-pi)<.3)
        check('the side of a turn',s*p.turn>=0)
        if p.turn~=0 then lead,count=lead+((points(n.skull)-a.angle+pi)%(2*pi)-pi)*(p.turn<0 and -1 or 1),count+1 end
        for l=0,3 do
          -- The place of the paw on the ground, from its place in the picture.
          local _,_,z=place(n.paw+l,0,0,0)
          local x,y=N[(n.paw+l)*12+3],(N[(n.paw+l)*12+7]+z*up)/out
          local q=foot[l]
          if z>(look.m.foot+.12)*look.size then if q then drift=drift+math.sqrt((q[3]-q[1])^2+(q[4]-q[2])^2) end foot[l]=nil
          elseif q then q[3],q[4]=x,y else steps=steps+1 foot[l]={x,y,x,y} end
        end
      end
      if i==6 then check(name..' needs time to turn',a.heading~=before and math.abs(a.heading-3*pi/4)>.5) end
      if i==90 then check(name..' ends its turn',math.abs(a.heading-3*pi/4)<.001 and a.pace==0 and p.turn==0) end
      if i==150 then check(name..' walks on',a.pace>.4 and p.turn==0) end
    end
    check(name..' steps in a turn',steps>=8,steps) check('the paws of '..name..' do not slide',drift<way*.5,drift/way)
    check(name..' looks into the turn',lead/count>.3,lead/count)
  end
  -- The short legs of a small animal make at most 6 strides in one second in a turn.
  for _,name in ipairs{'rabbit','rat'} do
    local look,e=G.look(name),{x=300,y=300,fx=1,fy=0,def={time=1}}
    local a,most=motion.update(e,look,0),0
    e.fx=-1
    -- The first picture brings the legs to the start of a stride.
    for i=1,60 do local before=a.step a=motion.update(e,look,i/60) if i>1 then most=math.max(most,(a.step-before)%1*60) end end
    check(name..' turns with quiet steps',most>1 and most<=6.01,most)
  end
  -- An animal that is alone walks, rests and shows small movements. A person breaks them off at once.
  for _,id in ipairs{'sheep','horse','wolf','bear','rabbit'} do
    new() strong() clean()
    local m=G.spawn(id,h.x+9,h.y+9)
    local look,still,count,last=G.look(m.def.look),0,0
    h.shade=true
    for i=1,240*30 do
      G.updateMob(m,1/30)
      local a=motion.update(m,look,i/30)
      if a.pace==0 then still=still+1 end
      if a.act and a.act~=last then count=count+1 end
      last=a.act
    end
    check(id..' walks and rests',still>240*30*.5 and still<240*30*.97,still/240/30)
    check(id..' shows small movements',count>=16,count)
    h.shade=nil
    for i=1,240 do motion.update(m,look,240+i/30) if m.figure.idle and m.figure.k==1 then break end end
    check(id..' is in a small movement',m.figure.idle)
    m.x,m.y,m.hx,m.hy,m.think=h.x+1.2,h.y,h.x,h.y,0
    -- The creature can start another movement, such as a jump. k is the weight of the small one.
    local away,wind,k,small=0,false,1,m.figure.act
    for i=1,45 do G.updateMob(m,1/30) local a=motion.update(m,look,249+i/30) k=a.act==small and a.k or 0 wind=wind or m.wind or m.pose>0 away=math.max(away,G.dist(m,h)) end
    if id=='wolf' or id=='bear' then check(id..' attacks at once',m.target==h and wind and k==0) elseif id=='rabbit' then check('a rabbit runs away at once',away>3.5 and k==0,away) end
  end
  -- Only an animal at rest and without a rider counts the time to its next small movement three times as fast.
  do
    local look,e=G.look('horse'),{x=300,y=300,fx=1,fy=0,def={time=1},hold='lie'}
    local a=motion.update(e,look,0)
    for i=1,30 do motion.update(e,look,i/30) end
    local before=a.still for i=31,300 do motion.update(e,look,i/30) end check('a pose that stays keeps the time',a.still==before)
    e.hold=nil for i=301,320 do motion.update(e,look,i/30) end check('an animal at rest',a.still>before and look.often)
    check('a rider keeps his own time',not models.look('human',{mount=cast.mounts.horse}).often)
  end
  -- A blow ends a small movement in less than 0.15 seconds, so that the player sees the warning.
  for _,name in ipairs{'wolf','bear','horse','boar'} do
    local look,e,t=G.look(name),{x=300,y=300,fx=1,fy=0,def={time=1}},0
    local a=motion.update(e,look,0)
    for i=1,60*60 do t=t+1/60 motion.update(e,look,t) if a.idle and a.k==1 then break end end
    check(name..' at rest',a.idle and a.k==1)
    e.wind=motion.wind for i=1,9 do t=t+1/60 e.wind=e.wind-1/60 motion.update(e,look,t) end check('the warning of '..name,a.k==0 and not a.pose.act and a.pose.wind>0,a.k)
  end
  -- A mount below a rider at rest makes small movements that the rider does not know. A blow, a ride and a person on foot end them.
  for id,mount in pairs(cast.mounts) do if not mount.model then
    local look,foot=models.look('human',{mount=mount}),models.look('human',{})
    local seen,moves={},0
    for _,q in ipairs(look.idle) do check('the list of a rider on '..id,not seen[q[1]] and q[1]~='sit' and look.acts[q[1]]) seen[q[1]]=true if look.acts[q[1]]>look.acts.own then moves=moves+1 end end
    check('small movements of the mount '..id,moves>=2,moves)
    local e,t={x=300,y=300,fx=1,fy=0,hero=true,def={time=1}},0
    local a=motion.update(e,look,0)
    local function go(v,l) t=t+1/60 e.x=e.x+v/60 return motion.update(e,l or look,t) end
    local function wait() for i=1,60*240 do go(0) if a.idle and a.k==1 and a.act>look.acts.own then return i end end end
    check('a rider at rest on '..id,(wait() or 0)>=2.9*60)
    for i=1,12 do go(6) end check('the head of '..id..' comes up slowly',a.k>.2 and a.pace>0) for i=1,20 do go(6) end check('the ride of '..id,a.k==0)
    for i=1,40 do go(0) end wait()
    e.swingT,e.swingAt=1,motion.contact for i=1,9 do e.swingAt=e.swingAt-1/60 go(0) end check('a blow from the saddle of '..id,a.k==0 and not a.pose.act and a.pose.wind>0)
    e.swingT,e.swingAt=nil,nil for i=1,60 do go(0) end wait()
    go(0,foot) check('on foot after '..id,not a.act and a.k==0 and not a.pose.act)
  end end
  -- A rider keeps his size and his place on the back in each movement that only the mount knows.
  for id,mount in pairs(cast.mounts) do if (mount.model or 'beast')=='beast' then
    local pair=models.look('human',{mount=mount})
    for _,act in ipairs(beast.acts) do if pair.acts[act]>pair.acts.own then for _,u in ipairs{.3,.5,.7} do
      for a=0,7 do check(('rider of %s in %s'):format(id,act),sound(pair,moving(act,u),a*pi/4)) end
      check('the size of a rider',math.abs(math.sqrt(N[2]^2+N[6]^2+N[10]^2)-2*(pair.m.size or 1))<.01)
    end end end
  end end
end
for _,fps in ipairs{30,60} do
  new() strong() clean()
  local m=G.spawn('orc',h.x+1,h.y)
  m.hp,m.max=500,500
  G.time=0
  local look=hero.look(h)
  local a=motion.update(h,look,0)
  G.attack()
  local duration,elapsed,damage,pictures=h.swingT,0,0,0
  local key=a.key
  while h.swingT and elapsed<duration+.1 do
    local hp=m.hp
    G.updateHero(1/fps,0,0)
    elapsed=elapsed+1/fps
    a=motion.update(h,look,elapsed)
    if a.key~=key then pictures=pictures+1 key=a.key end
    if hp>m.hp then
      damage=damage+1
      check('contact pose at '..fps,a.hit==1 and m.flash>0 and m.recoilX>0)
      check('contact time at '..fps,elapsed>=duration*motion.contact and elapsed<duration*motion.contact+1/fps+.001)
    end
  end
  check('single hit at '..fps,damage==1 and h.cool==0)
  check('swing pictures at '..fps,pictures>=fps*.4)
  for i=1,fps/2 do a=motion.update(h,look,elapsed+i/fps) end
  check('guard after a swing at '..fps,a.wind+a.hit+a.follow==0)
  G.attack() G.updateHero(1/fps,0,0) G.dodge()
  local hp=m.hp
  run(1)
  check('roll cancels attack at '..fps,not h.swingT and m.hp==hp)
end
-- A press that comes a moment too early waits for its turn.
new() strong() clean()
G.attack() h.cool,h.swingAt,h.struck=.2,-.5,true
G.attack() check('early attack waits',h.want=='attack')
run(.4) check('early attack starts',h.swingT and h.swingAt>-.5 and not h.want)
h.cool,h.swingT=0,nil h.stam=h.maxStam
G.dodge() local x0,y0=h.x,h.y check('roll starts',h.rollX and h.roll>0)
G.attack() check('attack waits for the roll',h.want=='attack') run(.34) check('attack after the roll',h.swingT and not h.rollX)
h.cool,h.swingT,h.want=0,nil,nil
-- The hero walks away from the foe, but the waiting blow still goes to the foe.
do
  local m=G.spawn('orc',h.x+1,h.y) m.cool,m.max,m.hp=1e9,1e6,1e6
  G.attack() h.cool,h.swingAt,h.struck=.1,-.5,true G.attack()
  local hp,facing=m.hp,nil
  for _=1,30 do m.x,m.y=h.x+1,h.y G.updateHero(1/60,-1,0) if h.swingT and not h.struck then facing=h.fx end end
  check('a waiting blow faces the foe',facing and facing>.9 and m.hp<hp)
  m.dead=true h.cool,h.swingT,h.want,G.target=0,nil,nil,nil clean() run(.1)
  -- The second roll goes in the direction that the player holds.
  h.stam,h.rollX=h.maxStam,nil h.fx,h.fy=1,0 G.dodge() local x1=h.rollX G.dodge() check('the second roll waits',h.want=='dodge')
  for _=1,18 do G.updateHero(1/60,-1,0) end check('the second roll turns',h.rollX and x1*h.rollX<0)
  run(.4) h.stam=h.maxStam
  -- A held button gives one blow after another. It does not store a press, and it does not delete a waiting spell.
  local swings,before=0,nil
  G.focus,G.focusT=nil,1e9 M.act(false)
  for _=1,math.floor((h.cool-.1)*60) do G.updateHero(1/60,0,0) M.act(true) if h.swingT and h.swingT~=before then swings=swings+1 end before=h.swingT end
  for _=1,120 do G.updateHero(1/60,0,0) if h.swingT and h.swingT~=before then swings=swings+1 end before=h.swingT end
  check('one press gives one blow',swings==1 and not h.want)
  M.act(false) h.spells.spark,h.mana=true,h.maxMana G.cast('spark') M.act(true) check('a held button keeps the waiting spell',h.want=='cast')
  h.cool,h.swingT,h.want,h.casting,G.focusT=0,nil,nil,nil,0
end
h.spells.spark,h.mana=true,h.maxMana G.spawn('troll',h.x+2,h.y).cool=1e9
for _,p in ipairs(X.spell.spark.parts) do G.give(p[1],20) end
G.cast('spark') check('cast starts',h.casting) h.stam=h.maxStam G.dodge() check('roll breaks off a spell',not h.casting and h.rollX)
-- The hero can turn and walk on soon after a blow.
new() strong() clean()
h.fx,h.fy=1,0 G.attack()
run(h.swingT*motion.contact*.5,0,1) check('facing holds before the blow',h.fx==1)
for _=1,30 do if h.swingT and h.swingAt<=-.1 then break end run(1/30,0,1) end
run(.1,0,1) check('facing is free after the blow',h.swingT and h.fx~=1)
new() clean()
local orc=G.spawn('orc',h.x+1,h.y,{wind=.05,target=h})
local a=motion.update(orc,orc.look,0)
G.updateMob(orc,1/30) a=motion.update(orc,orc.look,1/30)
check('enemy downswing',a.wind>0 and a.hit>0 and h.hp==h.max)
G.updateMob(orc,1/30) a=motion.update(orc,orc.look,2/30)
check('enemy contact',a.hit==1 and h.hp<h.max and h.recoilX<0)
for i=3,6 do G.updateMob(orc,1/30) a=motion.update(orc,orc.look,i/30) end
check('enemy follow-through',a.follow>0 and a.hit<1)
G.kill(orc,h)
local body=G.bodies[#G.bodies]
check('body takes over the figure',body.figure==a and body.look==orc.look)
for i=1,20 do G.update(1/30,0,0) a=motion.update(body,body.look,.2+i/30) end
check('body lies on the ground',a.fall==1 and a.pose.fall==1)

-- Voices. The test keeps each sound with its source and the time of the game.
do
  local synth=require 'synth'
  local real,heard=G.sound,{}
  G.sound=function(name,e,volume,pitch,far) heard[#heard+1]={name=name,e=e,volume=volume or 1,pitch=pitch or 1,far=far or 14,t=G.time} end
  local function count(name,e) local n=0 for _,q in ipairs(heard) do if q.name==name and (not e or q.e==e) then n=n+1 end end return n end
  local function alone(id,dx) clean() G.time,G.callT,G.restT,heard=G.time+30,0,1e9,{} return G.spawn(id,h.x+(dx or 3),h.y) end
  new() strong() clean()
  for id in ('wolf bear horse boar cat bird bug snake slime man orc giant ghost bone stone wood daemon drake dragon wyrm wisp'):gmatch('%a+') do
    local f=synth.families[id]
    check('voice '..id,f and f.size and f.call and f.hurt and f.blow and f.fall)
  end
  for id,c in pairs(X.creatures) do if c.voice~=false then
    local m=alone(id)
    for _,part in ipairs{'call','hurt','blow','fall'} do G.voice(m,part,1,true) end
    check('voice of '..id,#heard==4)
    local f=synth.families[c.voice]
    for i,part in ipairs{'call','hurt','blow','fall'} do
      local s=synth.specs[heard[i].name]
      check('voice of '..id,s==(f[part] or f.hurt) and heard[i].pitch>=.48 and heard[i].pitch<=2.08 and heard[i].far>=14)
    end
    for _,s in ipairs{c.step or f.step or 'step',c.wing or f.wing or 'step'} do check('feet and wings of '..id,synth.specs[s]) end
  end end
  for _,m in ipairs(X.mounts) do check('feet of the mount '..m.id,synth.specs[m.step]) end
  -- A larger body sounds lower, and a champion sounds lower still.
  local m=alone('wolf') G.voice(m,'call',1,true) local high=heard[1].pitch
  m=alone('dire_wolf') G.voice(m,'call',1,true) local low=heard[1].pitch
  m=alone('dire_wolf') m.champion=true G.voice(m,'call',1,true) check('a large body has a low voice',low<high*.92 and heard[1].pitch<low)
  -- The call at the first sight comes once.
  m=alone('ogre',5) m.think=0 run(1.5) check('a call at the first sight',count('giant_call',m)==1) run(3) check('one call is enough',count('giant_call',m)==1)
  -- A crowd takes turns.
  m=alone('wolf',4) for i=1,11 do G.spawn('wolf',h.x+3+i%3,h.y-3+i*.5) end
  for _=1,24 do h.hp=h.max run(.25) end
  local calls,gap,before=0,9,-9
  for _,q in ipairs(heard) do if q.name=='wolf_call' then calls,gap,before=calls+1,math.min(gap,q.t-before),q.t end end
  check('a crowd takes turns',calls>=3 and calls<=15 and gap>=.399,calls)
  -- Pain needs a hard hit, and one wound gives one cry.
  m=alone('bear') G.hurt(m,m.max*.03,h,{pure=true}) check('a light hit',count('hit')==1 and count('bear_hurt')==0)
  G.hurt(m,m.max*.3,h,{pure=true}) G.hurt(m,m.max*.2,h,{pure=true}) check('a hard hit',count('bear_hurt',m)==1)
  G.time=G.time+1.3 G.hurt(m,m.max*.2,h,{pure=true}) check('the next cry',count('bear_hurt')==2)
  G.hurt(m,m.max,h,{pure=true}) check('the last cry',m.dead and count('bear_fall',m)==1 and count('bear_hurt')==2)
  -- A heavy deed starts with the voice, and its mark has a sound of its own.
  m=alone('ogre',1.5) m.think=0
  for _=1,300 do h.hp=h.max run(1/30) if count('mark_slam')>0 then break end end
  local blow,mark for _,q in ipairs(heard) do if q.name=='giant_blow' then blow=blow or q.t elseif q.name=='mark_slam' then mark=q.t end end
  check('a heavy deed',blow and mark and mark-blow>.3)
  for _,kind in ipairs{'slam','fire','frost','thorns'} do check('sound of the mark '..kind,synth.specs['mark_'..kind]) end
  -- Movements with a name.
  m=alone('troll') G.act(m,'roar',1) check('a roar',count('giant_call',m)==1)
  G.act(m,'flinch',.4) check('a flinch',count('giant_hurt',m)==1) G.act(m,'sit',2) G.act(m,'kneel',2) check('a quiet movement',#heard==2)
  m=alone('horse') G.act(m,'rear',1) check('a horse that rears',count('horse_call',m)==1) G.act(m,'kick',1) check('a kick',count('horse_blow',m)==1)
  for id,part in pairs{bite='blow',cast='blow',split='blow',grow='blow',rattle='call',burst='call'} do check('the movement '..id,G.cries[id]==part) end
  -- A mount snorts when the hero climbs on it. A long call each time would disturb the player.
  m=alone('horse',1) m.pet={mob='horse',name='Test'} G.ride(m) check('a mount snorts',h.mount==1 and count('horse_blow',m)==1 and count('horse_call')==0) h.mount,h.mountPet=nil,nil
  -- A throat makes one sound at a time, but a deed does not wait.
  m=alone('dragon') check('a roar plays',G.voice(m,'call')) check('one throat',not G.voice(m,'blow') and G.voice(m,'blow',1,true))
  G.time=G.time+4 check('the throat is free',G.voice(m,'blow') and not G.voice(m,'call'))
  -- A sound that does not play leaves the creature free to try again.
  m=alone('wolf') local list=G.sound G.sound=function() return false end check('a silent call',not G.voice(m,'call') and not m.callT) G.sound=list check('the next try',G.voice(m,'call'))
  -- The voice of a body plan, of people and of a creature without a voice.
  for look,want in pairs{wolf='wolf_call',spider='bug_call',golem='stone_call',dragon='drake_call',farmer='man_call',weaver='woman_call'} do
    m=alone('wolf') m.def,m.look={name=look},G.look(look) G.voice(m,'call') check('voice of the look '..look,count(want)==1)
  end
  m=alone('wolf') m.def={voice=false} check('no voice',not G.voice(m,'call') and #heard==0 and G.family(m)==false)
  m=alone('wolf') m.def={name='Test'} check('the family of a body plan',G.family(m)=='wolf')
  -- The row of a person can name the voice. The Warden is a woman with the look of an old man.
  for want,p in pairs{woman={role='warden',look='warden'},man={role='smith',look='warden'},orc={role='smith',look='warden',voice='orc'}} do
    clean() G.time,G.callT,heard=G.time+30,0,{} p.name,p.x,p.y='Test',h.x+2,h.y G.voice(G.person(p),'call') check('voice of a person: '..want,count(want..'_call')==1)
  end
  -- An animal at rest calls now and then, and a shy one does not.
  m=alone('sheep',5) G.restT=0 run(.1) check('a sheep at rest',count('sheep_call',m)==1) run(4) check('a sheep is quiet for a time',count('sheep_call')==1)
  m=alone('rabbit',9) G.restT=0 run(.1) check('a rabbit is shy',#heard==0)
  -- The voices do not change the luck of the rules.
  m=alone('wolf') math.randomseed(5) local a=math.random() math.randomseed(5) G.voice(m,'call',1,true) check('the luck stays',math.random()==a)
  -- Feet and wings.
  m=alone('dragon') m.figure,G.shake={beat=true,run=1},0 G.tread(m) check('the ground trembles',count('step_giant',m)==1 and G.shake>.3)
  G.tread(m) check('giant feet are slow',#heard==1)
  m.figure={wing=true,run=0} G.tread(m) check('a wing beat',count('wing_large',m)==1)
  m=alone('dragon',14) m.figure,G.shake=nil,0 G.tread(m,true) check('steps from far away',count('step_giant',m)==1 and heard[1].far>14 and G.shake==0)
  m=alone('sheep') m.figure={beat=true,run=0} G.tread(m) check('a sheep that grazes',#heard==0) m.figure.run=1 G.tread(m) check('a sheep that runs',count('hoof',m)==1)
  -- A wing is at its top at a quarter of a beat. The sound comes when it begins to go down.
  local function down(v) return v%1>=.3 and v%1<.45 end
  for id,beats in pairs{bat=9.2,harpy=6} do
    m=alone(id) local n,late=0,0
    for i=0,120 do local a=motion.update(m,m.look,i/60) if a.wing then n=n+1 if not down(m.look.floats and a.step+.25 or a.time) then late=late+1 end end end
    -- The first beat starts at a random point, and a bat holds its wings still now and then.
    check('wing beats of a '..id,math.abs(n-beats)<=1.6 and late==0,n)
  end
  m=alone('dragon') m.air=40 local beats,n,late=m.look.flap*3,0,0
  for i=0,240 do local a=motion.update(m,m.look,i/60) if a.wing and i>60 then n=n+1 if not down(a.step) then late=late+1 end end end
  check('wing beats in the air',beats>1 and math.abs(n-beats)<=1.5 and late==0,n)
  m.glide=1 for i=241,300 do motion.update(m,m.look,i/60) end n=0 for i=301,420 do if motion.update(m,m.look,i/60).wing then n=n+1 end end check('a glide is quiet',n==0,n)
  m=alone('rat') m.figure={beat=true,run=1} G.tread(m) check('the paws of a rat',count('step_paw',m)==1)
  -- A blade of fire burns in the air, and plain iron does not.
  for mat,want in pairs{ember=1,iron=0} do
    m=alone('troll') m.cool=1e9 h.cool,h.swingT=0,nil h.gear.weapon=G.item('longsword',1,{mat=mat}) G.recalc() h.stam=h.maxStam
    G.attack() run(.8) check('a blade of '..mat,count('swing')==1 and count('blade_fire')==want)
  end
  G.sound=real clean()
end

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
  opened=nil G.cast(s.id) check('cast '..s.id,h.casting) run(h.casting.total+.1)
  check('mana for '..s.id,h.mana<before) run(1.6)
  if s.aim=='foe' or s.dmg then check('damage of '..s.id,m.hp<m.max or m.dead) end
  if s.id=='archway' then check('arch opens',opened=='arches') end
  if s.id=='wisp' then local w for _,q in ipairs(G.mobs) do if q.follow then w=q end end check('wisp comes',w) end
  h.skills.sorcery=90
end
-- Every creature can act for a while without a fault.
for id in pairs(X.creatures) do clean() new() strong() clean() local m=G.spawn(id,h.x+2,h.y+1,{target=h,alert=20}) h.hp=h.max run(8) check('creature '..id,m.x==m.x and h.hp==h.hp) end

-- Marks on the ground and deeds.
do
  local Marks=require 'marks'
  local pi,rnd,floor=math.pi,math.random,math.floor
  local FX,FY=372.5,360.5         -- An open field at Gull Shore.
  for y=-11,11 do for x=-11,11 do assert(World.clear(FX+x,FY+y,.27),'the open field of the test is not free') end end
  local step=1/60
  local hurt,hits=G.hurt,0
  G.hurt=function(e,...) if e==h then hits=hits+1 end return hurt(e,...) end
  local function field(x,y) clean() h.x,h.y=x or FX,y or FY h.z=World.z(h.x,h.y) h.hp,h.root,h.stun,h.slow,h.shove,h.rollX,h.roll,h.poison,h.mount=h.max,0,0,0,nil,nil,0,nil,nil hits=0 end
  -- A creature that does only what the test starts.
  local function calm(id,x,y,o) local m=G.spawn(id,x,y,o) m.ability,m.cool,m.target,m.alert=1e9,1e9,h,1e9 m.straight=true if m.side=='prey' or m.side=='calm' then m.angry=h end return m end
  local function wait(seconds,fn) for _=1,floor(seconds/step+.5) do G.update(step,0,0) if fn and fn() then return true end end end
  new() strong() h.stat.grace=0

  -- A creature that hunts or that is large needs deeds. A small animal can live without them.
  local fighters={}
  for id,c in pairs(X.creatures) do
    check('deeds of '..id,type(c.deeds)=='table' and #c.deeds>0 or c.deeds==nil and (c.size or 2)<3 and c.side~='foe' and c.side~='hunter')
    if c.deeds then fighters[id]=c end
  end
  -- The glow around the hero gives way to a mark near him, but not to one that is far away or old.
  do
    local q=Marks.new('circle',FX,FY,{r=2,time=1})
    check('a mark that is not there yet',Marks.strength({q},{},FX,FY)==0 and Marks.strength({},{},FX,FY)==0)
    q.strength=1
    check('a mark under the hero',Marks.strength({q},{},FX,FY)==1 and Marks.strength({q},{},FX+2.4,FY)==1)
    check('a mark beside the hero',Marks.strength({q},{},FX+3,FY)>.3 and Marks.strength({q},{},FX+3,FY)<.9 and Marks.strength({q},{},FX+3.6,FY)==0)
    q.age=.5 check('a new trace',Marks.strength({},{q},FX,FY)>.5 and Marks.strength({},{q},FX,FY)<.8)
    q.age=1.9 check('an old trace',Marks.strength({},{q},FX,FY)==0 and Marks.strength({},{q},FX+9,FY)==0)
  end
  -- The crown of a tree becomes thin in front of a mark of a foe, and only there.
  do
    local x,y=math.floor(FX),math.floor(FY)
    local function seen() return true end
    -- The tree stands o tiles in front of the mark. With side, it stands beside it.
    local function veil(o,mine,age,side)
      local q=Marks.new('circle',x+.5,y+.5,{r=1.2,time=1},mine)
      q.strength,q.age=1,age or -1
      Marks.lay(age and {} or {q},age and {q} or {},seen)
      return Marks.veil(x+o,y+(side or o),90)
    end
    check('a crown in front of a mark',veil(3)<80 and veil(5)<80,veil(3)..' '..veil(5))
    check('low branches beside a mark',veil(2,nil,nil,-1)<80 and veil(4,nil,nil,-3)==255,veil(2,nil,nil,-1)..' '..veil(4,nil,nil,-3))
    check('a crown that hides no mark',veil(-3)==255 and veil(8)==255,veil(-3)..' '..veil(8))
    check('a crown in front of the mark of a friend',veil(3,true)==255)
    check('the crown comes back with the blow',veil(3,nil,.1)>120 and veil(3,nil,.1)<220 and veil(3,nil,.3)==255,veil(3,nil,.1))
    Marks.lay({},{},seen) check('no crown is thin without a mark',Marks.veil(x+3,y+3,90)==255 and not Marks.on)
  end
  -- The picture shows a point when its tile is in the list and the shader finds it inside. The rule must say the same.
  local vertex=ffi.new('tk_mark')
  local home=P.buildings[1]
  for name in pairs(Marks.forms) do
    local wrong,walls,far,least=0,0,0,1e9
    for trial=1,40 do
      local x,y=FX+rnd()*4,FY+rnd()*4
      if trial%2==0 then x,y=home.x0+rnd()*(home.x1-home.x0+3)-1,home.y0+rnd()*(home.y1-home.y0+3)-1 end
      local r=.5+rnd()*7
      local a=rnd()*2*pi
      local q=Marks.new(name,x,y,{r=r,r0=r*rnd()*.9,half=.15+rnd()*1.3,dx=math.cos(a),dy=math.sin(a),time=1},trial%3==0)
      Marks.write(q,vertex)
      if q.walled then walls=walls+1 end
      local tiles={} for i=0,q.count-1 do tiles[q.tiles[i]]=true end
      local inside=0
      for _=1,2000 do
        local u,v=q.x+(rnd()*2-1)*(q.r+1),q.y+(rnd()*2-1)*(q.r+1)
        -- The shader has 32 bits for a number, so the last ten thousandth of a tile can differ.
        if math.abs(Marks.edge(q,u,v))>1e-4 then
          local a,b=Marks.corner(vertex,u,v)
          local shown=tiles[World.at(u,v)] and Marks.pixel(a,b,vertex.g,vertex.b)<0 or false
          local struck=G.inMark(q,u,v)
          if shown~=struck then wrong=wrong+1 end
          if struck then inside=inside+1 end
          -- A pad widens the mark, and the way out ends at its edge.
          if struck and not G.inMark(q,u,v,.5) then wrong=wrong+1 end
          if struck then
            local dx,dy,l=Marks.out(q,u,v)
            far=math.max(far,math.abs(Marks.edge(q,u+dx*l,v+dy*l)))
          end
        end
      end
      least=math.min(least,inside)
    end
    check('the picture of a '..name..' shows the ground that hurts',wrong==0,wrong)
    check('a wall stops a '..name,walls>5 and least>0,walls..' '..least)
    check('the way out of a '..name,far<.021,far)
  end
  -- The way out of a cone wider than a half circle can go around its point.
  do
    local far=0
    for _=1,40 do
      local q=Marks.new('cone',FX,FY,{r=2+rnd()*4,half=1.6+rnd()*1.3,dx=rnd()-.5,dy=rnd()-.5})
      for _=1,100 do
        local u,v=q.x+(rnd()*2-1)*q.r,q.y+(rnd()*2-1)*q.r
        if G.inMark(q,u,v) then local dx,dy,l=Marks.out(q,u,v) far=math.max(far,-Marks.edge(q,u+dx*l,v+dy*l)) end
      end
    end
    check('the way out of a wide cone',far<.021,far)
  end
  -- A swing starts at the right hand of its source, or at the left hand with a negative cut. The picture has the same way.
  for cut=-2,2,4 do
    local q=Marks.new('cone',FX,FY,{r=3,half=1,dx=1,dy=0,cut=cut})
    Marks.write(q,vertex)
    local right,left=Marks.part(q,FX+2,FY+1.5),Marks.part(q,FX+2,FY-1.5)
    local u,v=Marks.corner(vertex,FX+2,FY+1.5)
    check('the way of a swing',cut>0 and right<.2 and left>.8 or cut<0 and right>.8 and left<.2)
    check('the picture of a swing',math.abs(math.atan2(v%Marks.SPAN-Marks.SPAN/2,u%Marks.SPAN-Marks.SPAN/2)/(2*q.half)+.5-right)<.01)
  end
  -- The points for shapes and particles lie in their mark, and a mark never covers a tile twice.
  for name in pairs(Marks.forms) do for trial=1,20 do
    local q=Marks.new(name,FX,FY,{r=1+trial*.3,half=.2+trial*.05,dx=rnd()-.5,dy=rnd()-.5})
    for i=1,24 do local x,y=Marks.point(q,i,24) check('a point of a '..name,G.inMark(q,x,y)) local u=Marks.part(q,x,y) check('its time in a '..name,u>=0 and u<=1) end
    local seen={} for i=0,q.count-1 do check('one entry for each tile',not seen[q.tiles[i]]) seen[q.tiles[i]]=true end
  end end
  check('the shortest time',math.abs(Marks.new('circle',FX,FY,{r=1.5}).time-.6)<1e-9 and math.abs(Marks.new('circle',FX,FY,{r=3.5}).time-math.max(.9,3.5/4.7+.25))<1e-9)
  check('a friend needs less time',Marks.new('circle',FX,FY,{r=3,time=.2},true).time==.2)
  check('no unknown form or kind',not pcall(G.mark,'star',FX,FY,{}) and not pcall(G.mark,'circle',FX,FY,{kind='toad'}))
  -- Each kind has a pattern in the sheet, a shape that rises and a sound.
  do
    local Art,sounds=require 'markart',require 'synth'.specs
    local png=assert(io.open('games/thornkeep/marks.png','rb')) local head=assert(png:read(24)) png:close()
    local function number(o) local a,b,c,d=head:byte(o,o+3) return ((a*256+b)*256+c)*256+d end
    check('the size of the sheet of marks',number(17)==Art.W and number(21)==Art.H and #Art.kinds==#Marks.kinds)
    for i,k in ipairs(Marks.kinds) do
      check('the kind '..k.name,k.n==i-1 and Art.kinds[i]==k.name and k.life>Marks.FLASH and #k.color==3 and #k.hot==3 and #k.lamp==3 and #k.move==4 and k.hit)
      check('the shape and the sound of '..k.name,sounds[k.sound] and (not k.shape or k.shape=='blaze' or Art.shapes[k.shape]))
    end
    for id,c in pairs(fighters) do for _,row in ipairs(c.deeds) do check('the sound of '..row.id..' of '..id,not row.sound or sounds[row.sound]) check('the shape of '..row.id..' of '..id,not row.shape or Art.shapes[row.shape]) check('the shot of '..row.id..' of '..id,row.cast==nil or row.cast=='rock' or row.cast=='arrows' or row.cast:find'^bolt_') end end
  end

  -- The effects of a mark on a creature and on the hero.
  field() h.warned=nil G.log={}
  local wolf=calm('wolf',FX+3,FY) wolf.hp,wolf.max=5000,5000
  local ended
  local q=G.kit.zone(FX+2,FY,1.6,1,10,nil,'frost') q.fn=function(mark) ended=mark end
  check('the short form for a circle',q.form=='circle' and math.abs(q.r-1.6)<=1/32 and q.kind=='frost' and G.zones[1]==q and q.time==1)
  check('the first mark gives one hint',h.warned and #G.log==1) G.mark('circle',FX,FY-5,{time=.7}) check('only one hint',#G.log==1)
  wait(.95) check('no blow before the end',wolf.hp==5000 and h.hp==h.max and not ended)
  wait(.1) check('the blow of a mark',wolf.hp<5000 and wolf.slow>0 and h.hp==h.max and ended==q and #G.zones==0 and G.traces[#G.traces]==q)
  wait(3) check('a trace fades',#G.traces==0)
  local function effect(hit,kind) field() local m=calm('wolf',FX-2,FY) m.hp,m.max,m.root=5000,5000,9 h.stam=h.maxStam G.mark('circle',FX+.5,FY,{r=1.2,time=.6,dmg=4,source=m,kind=kind or 'slam',hit=hit}) wait(.7) local after=h.x-FX wait(.2) return h.x-FX,m,after end
  check('a push',effect{push=1.5}<-.8) check('a pull goes to the source',effect{push=0,pull=1.5}<-.6,h.x-FX)
  effect{root=1} check('a root holds the hero',h.root>.5) local x0=h.x for _=1,20 do G.update(step,1,0) end check('no step with a root',math.abs(h.x-x0)<1e-9) G.dodge() check('a roll breaks free',h.root==0 and h.rollX)
  effect{root=1} h.mount=1 G.dodge() check('a rider leaves the saddle and is free',not h.mount and h.root==0)
  effect{root=1} check('each root shows what holds the feet',h.bind==1) effect({root=1},'silk') check('silk holds the feet',h.bind==2)
  effect{stun=3} check('a stun of the hero is short',h.stun>0 and h.stun<=.8) x0=h.x G.attack() for _=1,10 do G.update(step,1,0) end check('no step and no blow with a stun',h.x==x0 and not h.swingT) wait(.8) check('the stun ends',h.stun==0)
  effect{slow=2} check('a slow step',h.slow>1) effect({}, 'venom') check('poison',(h.poison or 0)>0 and h.poisonT>0)
  local _,thirsty=effect({},'blood') thirsty.hp=100 G.mark('circle',h.x,h.y,{r=1,time=.6,dmg=20,source=thirsty,kind='blood'}) wait(.7) check('blood heals its master',thirsty.hp>100)
  field() local foe=calm('orc',FX+1,FY) foe.hp,foe.max=5000,5000 local friend=calm('wolf',FX-1,FY) friend.pet,friend.side=true,'ally'
  G.mark('circle',FX,FY,{r=2,time=.1,dmg=9,source=h,kind='holy'}) wait(.2) check('a mark of the hero hurts only foes',foe.hp<5000 and friend.hp==friend.max and hits==0)
  field() local far=calm('orc',FX+1.3,FY) far.hp,far.max=5000,5000 G.mark('circle',FX,FY,{r=2,time=.1,dmg=9,source=h,hit={push=1,stun=1}}) wait(.12) check('a mark of the hero stuns a foe',far.stun>.5) wait(.3) check('and pushes it',far.x>FX+1.9)
  field() h.roll,h.rollT,h.rollX,h.rollY=0,.26,nil,0 G.mark('circle',FX,FY,{r=3,time=.7,dmg=20,source=calm('orc',FX-2,FY)}) wait(.6) h.fx,h.fy=1,0 G.dodge() wait(.2) check('a roll escapes the blow',h.hp==h.max)
  -- A blow with throw ends the ride.
  field() h.mount=1 G.mark('circle',FX,FY,{r=1,time=.6,dmg=5,source=calm('ogre',FX-2,FY),hit={push=1,throw=true}}) wait(.9) check('a heavy blow throws the rider',not h.mount and h.x>FX+.5) field()

  -- A push and a pull never move a body into a wall, water or lava.
  do
    local kinds={wall={},water={},lava={}}
    local T,F=D.t,D.f
    for y=20,D.H-20 do for x=20,D.W-20 do
      local i=y*D.W+x
      local kind=World.thing[i]>0 and D.things[World.thing[i]].solid and 'wall' or (World.terrain[i]==T.lava or World.floor[i]==F.lavapool) and 'lava' or (World.terrain[i]==T.water or World.terrain[i]==T.murk or World.floor[i]==F.waterpool) and 'water'
      if kind and #kinds[kind]<4000 and World.block[i]>0 then
        for a=0,3 do local u,v=x+.5+(a==0 and 1.4 or a==1 and -1.4 or 0),y+.5+(a==2 and 1.4 or a==3 and -1.4 or 0) if World.clear(u,v,.3) then local list=kinds[kind] list[#list+1]={u,v,x+.5-u,y+.5-v} break end end
      end
    end end
    for kind,list in pairs(kinds) do
      check('ground beside '..kind,#list>0)
      for n=1,60 do
        local s=list[rnd(#list)]
        field(s[1],s[2])
        local m=calm('wolf',s[1],s[2]) m.x,m.y,m.max,m.hp=s[1],s[2],1e6,1e6
        local source=calm('orc',s[1]+s[3]*4,s[2]+s[4]*4) source.x,source.y=s[1]+s[3]*4,s[2]+s[4]*4
        local pull=n%2==0
        local b=n%4<2 and rnd()*2*pi or math.atan2(s[4],s[3])
        G.mark(n%3==0 and 'ring' or 'circle',s[1]-math.cos(b)*.3,s[2]-math.sin(b)*.3,{r=2.4,r0=.1,time=.6,dmg=1,source=not pull and calm('orc',s[1]-math.cos(b)*2,s[2]-math.sin(b)*2) or source,hit={push=not pull and 4 or 0,pull=pull and 4 or nil}})
        G.kit.zone(s[1],s[2],1,.6,1,nil,'slam',{push=3})
        local ok=true
        wait(1.4,function() ok=ok and World.clear(h.x,h.y,.26) and (m.dead or World.free(m.x,m.y)) end)
        check('a push beside '..kind,ok,s[1]..' '..s[2])
      end
    end
  end

  -- The rows of all creatures.
  local forms=Marks.forms
  local rowKeys={} for k in ('id act form r r0 half kind hit from track turn back n spread step each time rest wait near far below share dmg push throw leap fade charge bolts call most crowd away raise mend reach cut cast streak mouth shape life ahead sound words start land can'):gmatch'%S+' do rowKeys[k]=true end
  local function start(id,row,l)
    field()
    local a=rnd()*2*pi
    local m=calm(id,FX+math.cos(a)*l,FY+math.sin(a)*l)
    m.max,m.hp=1e6,1e6
    G.startDeed(m,row,h,l)
    return m
  end
  -- This hero reacts after .25 seconds. Then he walks to the closest free ground. Return true when nothing hits him.
  local function free(x,y) for _,q in ipairs(G.zones) do if G.inMark(q,x,y,.1) then return false end end return true end
  local function flee(id,row,l)
    local m=start(id,row,l)
    local t,gx,gy=0,nil,nil
    while (#G.zones>0 or #G.shots>0) and t<8 do
      local ix,iy=0,0
      if t>=.25 then
        if gx and not free(gx,gy) then gx=nil end
        if not gx and not free(h.x,h.y) then
          for r=.2,9,.2 do for k=0,31 do local x,y=h.x+math.cos(k*pi/16)*r,h.y+math.sin(k*pi/16)*r if free(x,y) then gx,gy=x,y break end end if gx then break end end
        end
        if gx then
          local dx,dy=gx-h.x,gy-h.y
          if dx*dx+dy*dy>.004 then ix,iy=(dx-dy)*16,(dx+dy)*8 else gx=nil end
        end
      end
      G.update(step,ix,iy) t=t+step
      if hits>0 then return false,('%.2f'):format(t) end
    end
    return t<8,t
  end
  local kinds,rows=0,0
  local Cast,Plans=require 'cast',require 'models'
  for id,c in pairs(fighters) do
    -- The movements that the body of this creature knows.
    local plan=Cast[c.look or id]
    local moves=plan and Plans[plan.model].acts
    local knows={blow=true} for _,name in ipairs(moves or {}) do knows[name]=true end
    for flag in ('breath slam call raise mend shot2 web'):gmatch'%S+' do check('the old flag '..flag..' of '..id,c[flag]==nil) end
    if c.lord then check('deeds of the lord '..id,#c.deeds>=3 and #c.deeds<=4) end
    local heavy,seen=false,{}
    for _,row in ipairs(c.deeds) do
      local name=row.id..' of '..id
      rows=rows+1
      for k in pairs(row) do check('field '..tostring(k)..' of '..name,rowKeys[k]) end
      check('the name of '..name,row.id and not seen[row.id] and type(row.act)=='string') seen[row.id]=true
      check('the movement of '..name,knows[row.act] or not moves,row.act)
      check('the mouth of '..name,(row.act~='breath' or row.mouth) and (not row.mouth or #row.mouth==2 and row.form))
      check('the times of '..name,row.time>=.4 and row.rest>=.2 and row.wait>=4 and (row.near or 0)<(row.far or 99))
      check('what '..name..' does',row.form or row.bolts or row.call or row.raise or row.mend)
      if row.call then check('who comes for '..name,X.creatures[row.call]) end if row.raise then check('who rises for '..name,X.creatures[row.raise]) end
      if row.form then
        if (row.rest or 0)>=.5 and (row.dmg or 1)>=1 then heavy=true end
        local near,far=row.near or .6,math.min(row.far or 6,9)
        local m=start(id,row,(near+far)/2)
        local first=m.deed.marks[1]
        check('the time of '..name,math.abs(first.time-row.time)<1e-9,first.time)
        for i,q in ipairs(m.deed.marks) do check('a fair time for '..name,q.time>=Marks.least(q)-1e-9) check('the size of '..name,q.r<=12) end
        check('the damage of '..name,math.abs(first.dmg-(c.lo+c.hi)/2*(row.dmg or 1))<1e-6)
        -- A hero who stands still gets the blow, and the others can leave in time from each distance.
        local landed=false
        for i=0,4 do start(id,row,near+(far-near)*i/4) wait(row.time+(row.n or 1)*(row.each or 0)+(row.charge and row.r/row.charge or 0)+.1) if hits>0 then landed=true break end end
        check('the blow of '..name..' lands',landed)
        for i=0,4 do local ok,t=flee(id,row,near+(far-near)*i/4) check('the hero can leave '..name,ok,('distance %.1f, after %s s'):format(near+(far-near)*i/4,tostring(t))) end
      end
    end
    if (c.size or 2)>=3 then check('a heavy deed of '..id,heavy) end
  end
  -- The body of a creature swings to the side to which the cut of its mark goes.
  do
    local Motion,out,last=require 'motion',ffi.new('tk_shape[?]',4096),ffi.new('float[?]',8192)
    for id,c in pairs(fighters) do for _,row in ipairs(c.deeds) do
      local plan=row.cut and row.act=='sweep' and Cast[c.look or id]
      local look=plan and Plans.look(plan.model,plan.o)
      if look and look.acts.sweep then
        -- The figure faces the bottom of the screen, so its left hand is at the right side of the picture.
        local e={def=c,x=0,y=0,z=0,cool=0,fx=1,fy=1,poseId='sweep',poseT=row.time+row.rest,poseAt=row.time}
        local sum,count=0,nil
        for k=0,floor(row.time/step) do
          e.pose=e.poseT-k*step
          local figure=Motion.update(e,look,k*step,64)
          if k*step>row.time-.15 then
            local n=Plans.trace(look,0,figure.pose,out,0)
            for i=0,n-1 do
              local q=out[i]
              local side,front=(q.ax+q.bx)/2,(q.ay+q.by)*.25+(q.az+q.bz)*.433
              if n==count and q.a<96 then
                local s,f=side-last[i*2],front-last[i*2+1]
                sum=sum+(last[i*2+1]*s-last[i*2]*f)*(s*s+f*f)
              end
              last[i*2],last[i*2+1]=side,front
            end
            count=n
          end
        end
        check('the body follows the cut in '..row.id..' of '..id,sum*row.cut>0,sum)
      end
    end end
  end
  local function rowOf(id,name) for _,r in ipairs(X.creatures[id].deeds) do if r.id==name then return r end end error('no deed '..name..' of '..id) end

  -- Each deed can come, and the same deed does not come twice when another one is ready.
  for id,c in pairs(fighters) do
    for _,row in ipairs(c.deeds) do
      local near,far=row.near or .8,math.min(row.far or 6,9)
      field()
      local l=(near+far)/2
      local m=calm(id,FX+l,FY)
      if row.below then m.hp=m.max*row.below*.9 end
      if row.raise then G.bodies[1]={x=m.x+1,y=m.y,z=0,look=m.look,t=99,items={}} end
      if row.mend then calm('orc',m.x+1,m.y+1).hp=1 end
      m.waits={} for _,q in ipairs(c.deeds) do if q~=row then m.waits[q.id]=1e9 end end
      m.ability=0
      check('the deed '..row.id..' of '..id..' can come',G.wantDeed(m,h,l) and m.deed.row==row and m.lastDeed==row.id)
      m.deed=nil m.ability=0
      check('it waits',not G.wantDeed(m,h,l))
      if not row.below and not row.raise and not row.mend then
        -- A creature uses a deed only from the right distance.
        m.waits,m.ability={},0 for _,q in ipairs(c.deeds) do if q~=row then m.waits[q.id]=1e9 end end
        check('the deed '..row.id..' of '..id..' needs its distance',not row.far or not G.wantDeed(m,h,row.far+.2))
        -- A creature that is too close for a charge or a leap runs back first.
        if (row.near or 0)>1.4 then
          m.ability,m.back=0,nil
          local ran=G.wantDeed(m,h,.9)
          check('room for '..row.id..' of '..id,not m.deed and (ran and m.back==row)==((row.charge or row.leap) and true or false))
        end
      end
    end
    if #c.deeds>1 then
      field()
      local m=calm(id,FX+2.1,FY) m.hp=m.max*.4
      local last,again,most=nil,0,0
      for _=1,60 do
        m.waits,m.ability,m.calls,m.back,G.zones={},0,0,nil,{}
        G.wantDeed(m,h,2.1)
        if m.deed then
          if m.lastDeed==last then again=again+1 end
          last=m.lastDeed m.deed=nil most=most+1
        end
      end
      local ready=0 for _,row in ipairs(c.deeds) do if 2.1>=(row.near or 0) and 2.1<=(row.far or 99) and not row.raise and not row.mend then ready=ready+1 end end
      check('no deed of '..id..' twice in a row',ready<2 or again==0 and most>20,again..' '..most)
    end
  end

  -- A creature turns to its target only in the first half of the time. Its mark turns with it, and the rest gives the hero his chance.
  do
    local m=start('dragon',rowOf('dragon','breath'),5)
    local mark=m.deed.marks[1]
    m.x,m.y=FX,FY h.x,h.y=FX+5,FY
    wait(mark.time*.2) h.x,h.y=FX,FY+5 wait(mark.time*.25)
    local function same(a,b) return math.abs(a-b)<1e-6 end
    check('the mark turns first',same(mark.dx,m.fx) and same(mark.dy,m.fy) and G.inMark(mark,h.x,h.y))
    wait(mark.time*.1) local dx,dy=mark.dx,mark.dy h.x,h.y=FX-5,FY
    wait(mark.time*.45-step) check('and stands still after the half',mark.dx==dx and mark.dy==dy and same(m.fx,dx) and same(m.fy,dy) and hits==0)
    h.x,h.y=FX,FY+5 wait(.05) check('the blow lands on the marked ground',hits==1 and m.deed and m.deed.done)
    local x,y=m.x,m.y
    m.cool=0 h.x,h.y=FX+1,FY hits=0
    wait(m.deed.rest-.1) check('a creature rests after a heavy deed',m.deed and m.x==x and m.y==y and hits==0 and h.hp>0)
    wait(.2) check('the rest ends',not m.deed and m.ability>0)
  end
  -- A blow behind a creature needs a target there, and the creature does not turn.
  do
    local row={id='tail',act='sweep',form='cone',r=3,half=1,turn=pi,time=.9,rest=.6,wait=5,far=3,dmg=1}
    field() local m=calm('drake',FX,FY) m.deeds={row} m.fx,m.fy=1,0
    h.x,h.y=FX+2,FY m.ability=0 check('no blow behind for a target in front',not G.wantDeed(m,h,2))
    h.x,h.y=FX-2,FY m.ability=0 check('a blow behind',G.wantDeed(m,h,2) and m.fx==1 and G.inMark(G.zones[1],h.x,h.y) and not G.inMark(G.zones[1],FX+2,FY))
    wait(G.zones[1].time+.05) check('it hits behind',hits==1 and m.fx==1)
    row={id='wings',act='wing',form='cone',r=3,half=.7,turn=pi/2,n=2,time=.9,rest=.6,wait=5,far=3,dmg=1}
    field() m=calm('drake',FX,FY) m.deeds={row} m.fx,m.fy=1,0 h.x,h.y=FX,FY-2 m.ability=0
    check('a blow at both sides',G.wantDeed(m,h,2) and #G.zones==2 and G.inMark(G.zones[2],FX,FY-2) and G.inMark(G.zones[1],FX,FY+2))
  end
  -- A kick goes to the back. The creature turns its back to the target in the first half of the time.
  do
    local m=start('horse',rowOf('horse','kick'),1.3)
    local function behind() return (h.x-m.x)*m.fx+(h.y-m.y)*m.fy<-.95*G.dist(m,h) end
    check('a kick turns the back',behind() and G.inMark(G.zones[1],h.x,h.y))
    h.x,h.y=m.x-(h.y-m.y),m.y+(h.x-m.x) wait(.4) check('and it follows the target',behind() and G.inMark(G.zones[1],h.x,h.y)) wait(.6) check('and it hits',hits==1)
  end
  -- A creature that runs back for a charge forgets it when it gets another target.
  do
    field() local m,orc=calm('boar',FX+1,FY),calm('orc',FX,FY+3)
    m.ability=0 check('a run back',G.wantDeed(m,h,1) and m.back and m.backTo==h)
    m.waits={charge=1e9} check('not for another target',not G.wantDeed(m,orc,3) and not m.back)
  end
  -- A leap goes through the air and lands in its mark. Nothing stops it in the air.
  for _,q in ipairs{{'dragon','crash'},{'wolf','pounce'},{'slime','hop'},{'wraith','drift'},{'gargoyle','leap'}} do
    local row=rowOf(q[1],q[2])
    local m=start(q[1],row,row.near+.6)
    local mark,high,alpha=m.deed.marks[1],0,m.alpha
    wait(row.time*.8,function() high=math.max(high,m.hop or 0) end) m.stun=.5
    wait(row.time*.2+.05) check('a leap of '..q[1],m.deed==nil or m.deed.done) check('it lands in its mark',G.inMark(mark,m.x,m.y) and World.clear(m.x,m.y,m.r) and not m.hop and (row.leap==0 or high>row.leap*.6)) check('it is visible again',m.alpha==alpha)
  end
  -- A large body in the air does not push the hero below it.
  do
    local row=rowOf('dragon','crash')
    local m=start('dragon',row,5) wait(row.time*.6)
    local x,y=m.x+m.fx*.8,m.y+m.fy*.8 h.x,h.y=x,y
    wait(.2) check('no push from the air',m.hop and h.x==x and h.y==y,G.dist(h,{x=x,y=y}))
  end
  -- A creature that dies in the air over a wall falls beside it, so the hero can reach the body.
  do
    local m=start('gargoyle',rowOf('gargoyle','leap'),5) wait(1)
    check('a gargoyle in the air',m.deed.from and m.hop)
    m.x,m.y=home.x0+.5,home.y0+.5 G.kill(m,h)
    local b=G.bodies[#G.bodies]
    check('its body falls on free ground',World.clear(b.x,b.y,.3) and (b.x-m.x)^2+(b.y-m.y)^2<2)
  end
  -- Water rises at a blow on the sea, but stones do not. Cracks do not stay in water.
  do
    local x,y
    for v=30,D.LAND-30,5 do for u=30,D.W-30,5 do local ok=not x for b=-3,3 do for a=-3,3 do ok=ok and World.free(u+a,v+b,true) end end if ok then x,y=u+.5,v+.5 end end end
    field(x,y) h.boat=true
    local function blow(kind) local q=G.mark('circle',x,y,{r=2,time=.6,kind=kind}) local all=q.count wait(.7) local rose=#q.shapes wait(.2) return rose,all,q.count end
    local rose,all,left=blow('water') check('a splash on the sea',rose>3 and left==all)
    rose,all,left=blow('slam') check('no stones on the sea',rose==0 and all>9 and left==0)
    h.boat=nil
  end
  -- A charge stops at a wall, and the creature is stunned. It never ends in a wall.
  do
    local found=0
    for _,b in ipairs(P.buildings) do
      local y=floor((b.y0+b.y1)/2)+.5
      local ok=b.x0>30
      for k=1,8 do ok=ok and World.clear(b.x0-k+.5,y,.4) end
      if ok and World.def(World.at(b.x0+.5,y)) and World.def(World.at(b.x0+.5,y)).solid then
        found=found+1
        for _,id in ipairs{'war_boar','ram','the_stag','ox'} do
          field(b.x0-1.6,y) local m=calm(id,b.x0-5,y) G.startDeed(m,rowOf(id,'charge'),h,3.4)
          local mark=m.deed.marks[1]
          wait(.5) h.x,h.y=b.x0-4,y+3 World.move(h,0,0,.26)
          local most,trace=0,false wait(1.6,function() most=math.max(most,m.stun or 0) trace=trace or G.traces[#G.traces]==mark end)
          check('a wall stops the charge of '..id,most>1.45 and most<=1.5 and not m.deed and m.x>b.x0-2.5 and World.clear(m.x,m.y,m.r) and #G.zones==0 and mark.r<8,('%.2f %.2f'):format(most,m.x-b.x0))
          check('its line leaves a trace',trace)
        end
        if found>=3 then break end
      end
    end
    check('walls for a charge',found>0)
    -- A mark that follows its target stops at the corner of a house, so a leap never goes through a wall.
    found=0
    for _,b in ipairs(P.buildings) do
      local x,y,v=b.x0-1.5,b.y0+1,b.y1+1.7
      local ok=World.clear(x,y,.4) and World.sight(x,y,b.x0-1,v) and not World.sight(x,y,b.x0+2.5,v)
      for k=-2,5 do ok=ok and World.clear(b.x0+k/2,v,.3) end
      if ok and found<3 then
        found=found+1
        field(b.x0-1,v) local m=calm('wolf',x,y) m.x,m.y=x,y G.startDeed(m,rowOf('wolf','pounce'),h,3)
        h.x=b.x0+2.5 wait(.45) check('no leap through a wall',G.zones[1].x>b.x0-.9 and World.sight(x,y,G.zones[1].x,G.zones[1].y))
      end
    end
    check('corners for a leap',found>0)
    field() local m=calm('war_boar',FX-5,FY) G.startDeed(m,rowOf('war_boar','charge'),h,5) wait(2) check('no stun on free ground',(m.stun or 0)==0 and m.x>FX+1 and hits==1)
  end
  -- The marks of a dead creature go out, but a rock in the air still lands. A stun breaks off a deed.
  do
    local m=start('ogre',rowOf('ogre','slam'),1.5) wait(.5) G.kill(m,h) wait(1.2) check('no blow after the death',hits==0 and #G.zones==0)
    m=start('ogre',rowOf('ogre','rock'),5) wait(.9) m.max,m.hp=100,1 G.kill(m,h) wait(.4) check('a rock in the air lands',hits==1)
    m=start('ogre',rowOf('ogre','rock'),5) wait(.2) G.kill(m,h) wait(1.4) check('no rock without a throw',hits==0)
    m=start('ogre',rowOf('ogre','slam'),1.5) wait(.4) m.stun=.3 wait(1.2) check('a stun breaks off a deed',hits==0 and #G.zones==0 and not m.deed)
    m=start('widow_wind',rowOf('widow_wind','drift'),5) local alpha=m.alpha wait(1.2) check('a shade fades',m.alpha~=alpha) m.stun=.3 wait(.6) check('it comes back after a stun',m.alpha==alpha)
    m=start('widow_wind',rowOf('widow_wind','drift'),5) alpha=m.alpha wait(1.1) G.kill(m,h) check('the body of a shade is visible',m.alpha==alpha and G.bodies[#G.bodies].alpha==alpha)
    m=start('dragon',rowOf('dragon','breath'),4) wait(.6) h.hp=.5 G.hurt(h,99,nil,{pure=true}) wait(2) check('the death of the hero ends a deed',h.shade) G.revive(1) h=G.hero
  end
  -- Shots, calls and help.
  do
    local m=start('daemon',rowOf('daemon','fan'),5) wait(.62) check('a fan of bolts',#G.shots==3 and G.shots[1].dx~=G.shots[2].dx) wait(1) check('its middle bolt hits',hits>=1)
    m=start('dire_wolf',rowOf('dire_wolf','howl'),5) wait(1) local near=99 for _,q in ipairs(G.mobs) do if q.caller==m then near=math.min(near,G.dist(q,m)) end end check('a pack comes from a distance',#G.mobs==3 and near>4)
    m=start('lich',rowOf('lich','raise'),5) G.bodies[1]={x=m.x+1,y=m.y,z=0,look=m.look,t=99,items={}} wait(1) check('a body rises',#G.bodies==0 and G.mobs[2].mob=='skeleton')
    m=start('orc_shaman',rowOf('orc_shaman','mend'),5) local q=calm('orc',m.x+1,m.y) q.hp=5 wait(.8) check('a shaman heals',q.hp>15)
  end
  -- A creature that a lord calls in a small house appears on the same side of the wall.
  do
    local house,seen,all=P.buildings[2],0,0
    local x,y=G.place((house.x0+house.x1)/2,(house.y0+house.y1)/2)
    for _=1,20 do
      field(x,y) local m=calm('widow_wind',x,y) G.startDeed(m,rowOf('widow_wind','call'),h,1) wait(.95)
      for _,q in ipairs(G.mobs) do if q.caller==m then all=all+1 if World.sight(m.x,m.y,q.x,q.y) then seen=seen+1 end end end
    end
    check('a call stays on the same side of a wall',all==40 and seen==40,seen..' of '..all)
  end
  -- Friends leave the mark of a foe with a chance of 70 percent, and they do not leave the mark of a friend.
  do
    local left,all=0,0
    for _=1,25 do
      field()
      local foe=calm('ogre',FX,FY) foe.target=nil
      for i=1,12 do local m=calm('wolf',FX+math.cos(i)*1.4,FY+math.sin(i)*1.4) m.side,m.def=i%2==0 and 'ally' or m.side,m.def m.pet=i%2==1 or nil if m.pet then m.side='ally' end m.target,m.ai,m.angry=nil,1e9,nil m.max,m.hp=9999,9999 end
      G.startDeed(foe,rowOf('ogre','slam'),{x=FX+1,y=FY,r=.26},1)
      local mark=G.zones[1] wait(mark.time-.02)
      for _,m in ipairs(G.mobs) do if m~=foe then all=all+1 if not G.inMark(mark,m.x,m.y) then left=left+1 end end end
    end
    check('friends heed a mark',all==300 and left/all>.57 and left/all<.83,left/all)
    field() local m=calm('wolf',FX+1,FY) m.pet,m.side,m.target=true,'ally',nil G.mark('circle',FX,FY,{r=2,time=1,dmg=9,source=h}) wait(.9) check('no fear of a friend',G.inMark(G.zones[1],m.x,m.y) and m.hp==m.max)
    -- A pet uses its deeds too, and they do not hurt the hero.
    field() local bear,orc=calm('bear',FX+1,FY),calm('orc',FX+2,FY) bear.pet,bear.fighter,bear.side,bear.angry=true,true,'ally',nil orc.max,orc.hp=5000,5000 G.startDeed(bear,rowOf('bear','maul'),orc,1) check('the mark of a pet is a friendly one',G.zones[1].mine) wait(1.4) check('the deed of a pet',hits==0 and orc.hp<5000)
  end
  -- A journey ends the deed of a pet, and the mark of a runner that is gone goes out.
  do
    local m=start('wolf',rowOf('wolf','pounce'),2.5) m.pet,m.fighter,m.side={},true,'ally' wait(.6)
    check('a pet in the air',m.deed and m.deed.from) G.travel(P.towns[1].x,P.towns[1].y+4,true) clean() G.mobs[1]=m wait(1) check('the deed of a pet ends with a journey',not m.deed and not m.hop and G.dist(m,h)<4)
    start('boar',rowOf('boar','charge'),3) wait(.5) G.mobs={} wait(7) check('no mark without its runner',#G.zones==0)
  end
  -- A shopkeeper who leaves a mark goes back to the counter.
  do
    field()
    local m=calm('orc',FX+5,FY) m.npc,m.side,m.hx,m.hy,m.ai,m.target={role='smith',look='smith'},'ally',FX+5,FY,0,nil m.think=1e9
    G.shove(m,1,0,1.5) wait(.5) local far=G.dist(m,{x=m.hx,y=m.hy}) for _=1,12 do m.target=nil wait(1) end
    check('a person goes back to a post',far>1 and G.dist(m,{x=m.hx,y=m.hy})<.8,far)
  end
  -- The hint about marks stays in the save.
  do field() h.warned=true local s=M.parse(M.pack()) check('the hint in the save',s.hero.warned) h.warned=nil end
  -- A fight of 30 seconds with each creature, in steps of 1/30 second. Small prey does not fight the hero, so it fights an orc as a pet.
  -- The deeds come by chance, so a fight goes on for up to 160 seconds when a creature has used fewer of them.
  for id,c in pairs(fighters) do
    field()
    local m=G.spawn(id,FX+4,FY,{target=h,alert=1e9})
    if m.side=='prey' or m.side=='calm' then m.angry=h end m.max,m.hp=1e6,1e6
    local foe
    if m.side=='prey' and (c.size or 2)<3 then m.pet,m.fighter,m.side,m.angry={},true,'ally',nil foe=calm('orc',FX+2,FY) foe.max,foe.hp=1e6,1e6 end
    local least=foe and 1 or 3
    local n,first,last,sound=0,0,nil,true
    for i=1,30*160 do
      h.hp,h.poison=h.max,nil
      local t=i/30
      local dx,dy=math.cos(t*.7),math.sin(t*.7)
      G.update(1/30,t%6<3 and (dx-dy)*16 or 0,t%6<3 and (dx+dy)*8 or 0)
      if (h.x-FX)^2+(h.y-FY)^2>64 then h.x,h.y=FX,FY end
      if m.deed and m.deed~=last then last,n=m.deed,n+1 end
      if #G.mobs>4 then table.remove(G.mobs) end
      sound=sound and m.x==m.x and World.free(m.x,m.y) and #G.zones<40
      if i<=30*30 then first=n elseif n>=least then break end
    end
    check('a sound fight with '..id,sound)
    check('the deeds of '..id..' in a fight',n>=least and first<=17,n)
  end
  G.hurt=hurt
  new() strong() clean()
end

-- Death and return.
new() clean() G.give('iron',5) h.gold=100
G.hurt(h,9999,nil,{pure=true})
check('death',h.shade and h.gold==50 and opened=='death' and G.count('tome')==1 and G.count('iron')==0)
M.do_.altar() check('altar',not h.shade and h.hp>0)
M.do_.body{body=G.bodies[#G.bodies]} check('remains',h.gold==100 and G.count('iron')==5)
-- The death of the hero removes all shots while the game still goes through them.
clean() local archer=G.spawn('orc',h.x+6,h.y,{target=h})
for i=1,3 do G.shots[i]={x=h.x,y=h.y,z=h.z+10,dx=1,dy=0,speed=1,life=1,source=archer,dmg=9999,sprite='arrow',o={pure=true}} end
h.roll=0 G.updateShots(1/60) check('an arrow kills the hero',h.shade and #G.shots==0) M.do_.altar() clean()

-- Large bodies: walls, reach and ways.
do
  local W=D.W
  new() strong() clean()
  -- The four corners of a small body stay the rule of the old game.
  local same=true
  for _=1,4000 do
    local x,y,r=math.random()*(W-8)+4,math.random()*(D.H-8)+4,.2+math.random()*.28
    same=same and World.clear(x,y,r)==(World.free(x-r,y-r) and World.free(x+r,y-r) and World.free(x-r,y+r) and World.free(x+r,y+r))
  end
  check('a small body has four corners',same)
  -- A tree on any tile that the circle touches stops a large body. A tree beside the circle does not.
  local ox,oy,open=G.place(300,300,1.6) check('a place for a body of 1.6',open and World.clear(ox,oy,1.6))
  local r=1.6
  for j=math.floor(oy)-2,math.floor(oy)+2 do for i=math.floor(ox)-2,math.floor(ox)+2 do
    local u,v=math.max(i-ox,ox-i-1,0),math.max(j-oy,oy-j-1,0)
    local k=World.at(i,j)
    if World.thing[k]==0 then
      local old=World.thing[k]
      World.set(i,j,'oak') check('a tree at the edge',World.clear(ox,oy,r)==(u*u+v*v>=r*r)) World.set(i,j,nil)
    end
  end end
  check('clear again',World.clear(ox,oy,r))
  local sx,sy=G.place(P.pier[1],P.pier[2],1.6) check('a large body on the pier starts on land',World.clear(sx,sy,1.6))
  -- Without a clear place near, a large body stays where it is.
  local stone={x=ox,y=oy}
  for j=math.floor(oy)-6,math.floor(oy)+6 do for i=math.floor(ox)-6,math.floor(ox)+6 do local k=World.at(i,j) stone[#stone+1]={i,j,World.thing[k]} World.set(i,j,'pillar') end end
  check('no room to move',not World.move(stone,.1,0,1.2) and stone.x==ox and stone.y==oy)
  for _,q in ipairs(stone) do World.set(q[1],q[2],q[3]>0 and q[3] or nil) end
  -- G.gap counts from edge to edge.
  check('gap',math.abs(G.gap({x=0,y=0,edge=1.2},{x=5,y=0,edge=.45})-3.35)<1e-9 and math.abs(G.gap({x=0,y=0},{x=1,y=0})-.48)<1e-9)
  -- Each creature of the game starts its blow from the same distance as before.
  h.x,h.y=ox,oy
  for id,c in pairs(X.creatures) do if (c.side=='foe' or c.side=='hunter') and not c.body and not c.update and not c.deeds and c.reach<4 then
    for _,k in ipairs{-.04,.04} do
      clean() h.hp=h.max h.shade=nil
      local m=G.spawn(id,ox+c.reach+.26+k,oy) m.x,m.y,m.root,m.cool,m.ability,m.target,m.met=ox+c.reach+.26+k,oy,9,0,9,h,true
      G.updateMob(m,1/30) if not m.wind then G.updateMob(m,1/30) end
      check('reach of '..id,(m.wind~=nil)==(k<0))
    end
  end end
  -- A blow of the hero lands within .1 tile of the old rule for each size.
  for id,far in pairs{orc=.15,troll=.5,golem=.5,rat=.15,wolf=.15,war_boar=.5} do
    for _,k in ipairs{-.1,.1} do
      clean() h.gear.weapon=G.item('longsword',1,{mat='iron'}) h.cool,h.swingT,h.stam,h.fx,h.fy=0,nil,h.maxStam,1,0
      local d=X.items.longsword.reach+((X.creatures[id].size or 2)>2 and .5 or .15)+k
      local m=G.spawn(id,ox+d,oy) m.x,m.y,m.z,m.cool,m.root=ox+d,oy,h.z,1e9,99 m.def=setmetatable({sight=0,regen=0},{__index=m.def})
      G.target=m G.attack() h.lunge=0 local hp=m.hp for _=1,40 do m.x,m.y=ox+d,oy h.x,h.y=ox,oy G.updateHero(1/60,0,0) end
      check(('a blow at %s from %.2f'):format(id,d),(m.hp<hp)==(k<0))
    end
  end
  -- A large body gets the same treatment by its edge: reach, aim and shots.
  X.creatures.trial={id='trial',name='Trial',hp=1e6,lo=1,hi=1,ar=0,speed=3.4,time=1.4,reach=1,sight=60,gold=0,side='foe',look='dragon',size=6,body=1.2,tall=70,xp=1,force=false}
  clean() h.x,h.y=ox,oy h.cool,h.swingT,G.target=0,nil,nil
  local big=G.spawn('trial',ox+1.2+.26+.9,oy) big.cool,big.root=1e9,99
  check('the edge of a large body',math.abs(big.edge-1.2)<1e-9 and big.r==1.2 and big.wide==1.2 and big.tall==40)
  big.x,big.y=ox+2.36,oy
  check('aim at the edge',G.aim(1.6)==big and G.aim(1.2)~=big)
  -- 60 seconds with a large body in each cave and in 4 towns. It never stands in a wall, and it comes to the hero.
  math.randomseed(5)
  local places={}
  for _,d in ipairs(P.dungeons) do for l,v in ipairs(d.levels) do places[#places+1]={d.name..' '..l,v.ux+1,v.uy+1} end end
  for i=1,4 do places[#places+1]={P.towns[i].name,P.towns[i].x,P.towns[i].y+3} end
  local wall,near,ways=0,0,0
  for _,p in ipairs(places) do
    clean() h.x,h.y=G.place(p[2],p[3])
    local x,y=G.place(p[2],p[3],1.2)
    local m=G.spawn('trial',x,y) m.target,m.alert=h,1e9
    local start=m.r
    for _=1,12 do
      local a,b
      for _=1,60 do a,b=p[2]+math.random(-14,14)+.5,p[3]+math.random(-14,14)+.5 if World.clear(a,b,.26) then break end end
      if World.clear(a,b,.26) then h.x,h.y=a,b end
      a,b=h.x,h.y
      for _=1,150 do h.x,h.y,h.hp,h.shade,m.hp=a,b,h.max,nil,m.max G.update(1/30,0,0) if not World.clear(m.x,m.y,m.r) then wall=wall+1 end end
      ways=ways+1 if G.gap(m,h)<1.5 then near=near+1 end
    end
    check('a body of 1.2 has room in '..p[1],start==1.2 and m.r==1.2)
  end
  check('a large body never stands in a wall',wall==0,wall..' frames')
  -- The hero also stands in places that are too narrow for the body.
  check('a large body comes to the hero',near>ways/3,near..' of '..ways)
  -- A great body with force fells the trees in its way. They grow again.
  clean() h.x,h.y=ox,oy
  local k=World.at(ox-3,oy) local old=World.thing[k]
  X.creatures.trial.force=nil
  for j=-2,2 do World.set(math.floor(ox-3),math.floor(oy)+j,'oak') end
  local m=G.spawn('trial',ox-7,oy) check('a body with force',m.force)
  G.focusT=1e9
  for _=1,60 do G.walk(m,1,0,3,1/30) end check('it spares the trees without a foe',D.things[World.thing[k]].name=='oak')
  m.target=h for _=1,120 do h.x,h.y=ox,oy h.hp=h.max G.update(1/30,0,0) if D.things[World.thing[k]] and D.things[World.thing[k]].name=='stump' then break end end
  check('it fells a tree',D.things[World.thing[k]].name=='stump' and #G.falls>0)
  clean() run(3) check('the falling trees go away',#G.falls==0)
  for _=1,5 do World.update(400,ox+40,oy) end check('the trees grow again',D.things[World.thing[k]].name=='oak')
  for j=-2,2 do World.set(math.floor(ox-3),math.floor(oy)+j,nil) end World.set(math.floor(ox-3),math.floor(oy),old>0 and old or nil)
  X.creatures.trial=nil
end

-- Bosses and champions.
do
  local Models=require 'models'
  X.creatures.trial=setmetatable({id='trial',name='Old Trial',look='dragon',hp=300,deeds=false,body=1.2,tall=70,xp=240,gold=50,side='foe',phases={.66,.33},boss={days=3,title='Terror of the Test'}},{__index=X.creatures.troll})
  local seen,phases,ends={},{},{}
  G.on('boss',function(m) seen[#seen+1]=m.name end)
  G.on('phase',function(m,n) if m.mob=='trial' then phases[#phases+1]=n end end)
  G.on('kill',function(m,_,_,first) if m.mob=='trial' then ends[#ends+1]=first and 1 or 0 end end)
  new() strong() clean()
  h.x,h.y=G.place(300,300)
  local lair={k='trial',x=math.floor(h.x)+4,y=math.floor(h.y)+3,n=1,r=1,t=60,lord=true}
  table.insert(P.spawns,lair)
  local function boss() for _,m in ipairs(G.mobs) do if m.mob=='trial' then return m end end end
  G.populate(true) local m=boss()
  check('a boss waits in its lair',m and m.boss and m.boss.title=='Terror of the Test' and World.clear(m.x,m.y,m.r))
  check('a boss is ready before the first fight',G.bossReady('trial') and not h.bosses.trial)
  m.target=h run(.5) check('the bar of a boss',G.boss==m and seen[1]=='Old Trial' and h.bosses.trial and h.bosses.trial.n==0)
  m.hp=m.max*.6 G.updateMob(m,1/30) m.hp=m.max*.9 G.updateMob(m,1/30) check('a phase does not go back',m.phase==2)
  m.hp=m.max*.2 G.updateMob(m,1/30) check('phases',m.phase==3 and #phases==2 and phases[2]==3)
  local fame,bodies=h.fame,#G.bodies
  G.hurt(m,1e5,h,{pure=true})
  local b=G.bodies[#G.bodies]
  check('a boss falls',m.dead and #G.bodies==bodies+1 and b.t==600 and h.fame>fame+50 and h.bosses.trial.n==1 and ends[1]==1)
  local good for _,it in ipairs(b.items) do if it.q and it.marks then good=it end end check('a boss has a good item',good)
  check('the time of the return',h.bosses.trial.back==h.play+3*G.DAYTIME and not G.bossReady('trial'))
  for _,s in ipairs(P.spawns) do if s==lair then s.alive,s.ready=0,nil end end
  clean() run(1) check('the bar ends with the fight',not G.boss) G.populate(true) check('the lair is empty',not boss())
  -- The save keeps the time of the return.
  h.flags.door,h.champions={open=true},4
  local s=M.parse(M.pack()) M.unpack(s) h=G.hero clean()
  check('the save keeps bosses, champions and flags',h.bosses.trial.n==1 and not G.bossReady('trial') and h.flags.door.open and h.champions==4)
  local lines=#G.log
  h.play=h.bosses.trial.back run(.5) check('the boss returns',G.bossReady('trial'))
  local told for i=lines+1,#G.log do if G.log[i][1]:find'Old Trial is back in its lair' then told=true end end check('a line tells of the return',told)
  lines=#G.log run(1) check('the line comes once',#G.log==lines)
  G.populate(true) m=boss() check('the boss is in its lair again',m) G.hurt(m,1e5,h,{pure=true}) check('the second victory',h.bosses.trial.n==2 and ends[2]==0)
  table.remove(P.spawns) clean()
  -- A creature that is a boss in its lair only.
  local wild=G.spawn('dragon',h.x+3,h.y) check('a wild dragon is no boss',not wild.boss)
  local hraun for _,s in ipairs(P.spawns) do if s.k=='dragon' and s.lord then hraun=G.spawn('dragon',h.x+3,h.y,{spawner={k='dragon',lord=true,alive=1,t=1}}) end end
  check('the dragon of the lair',hraun and hraun.boss and hraun.name=='Old Hraun') clean()
  -- The lords keep their seals and use the same bar.
  for _,l in ipairs(X.lords) do check('title of '..l.name,type(X.creatures[l.id].title)=='string' and not X.creatures[l.id].boss) end
  m=G.spawn('the_stag',h.x+3,h.y,{target=h}) run(.4) check('a lord has the bar',G.boss==m) clean()
  -- The prize of a great foe is safe: a lich does not raise its body, and the body stays during a journey.
  m=G.spawn('dragon',h.x+2,h.y,{spawner={k='dragon',lord=true,alive=1,t=1}}) G.hurt(m,1e6,h,{pure=true}) G.hurt(G.spawn('orc',h.x+1,h.y),1e6,h,{pure=true})
  check('two bodies',#G.bodies==2) m=G.spawn('lich',h.x+3,h.y,{target=h,alert=60}) m.ability=0
  for _=1,600 do h.hp,h.shade,m.hp=1e5,nil,m.max G.update(1/30,0,0) end
  check('a lich raises the orc and not the boss',#G.bodies==1 and G.bodies[1].prize=='dragon' and #G.bodies[1].items>0,#G.bodies)
  G.hurt(G.spawn('orc',h.x+1,h.y),1e6,h,{pure=true}) G.travel(P.towns[2].x,P.towns[2].y+4,true)
  check('the prize stays during a journey',#G.bodies==1 and G.bodies[1].prize=='dragon') clean() h.hp=h.max
  -- No seal gets lost. When the body of a lord goes away with its seal, the lord comes back.
  local seals,lords=h.seals,h.lords
  h.seals,h.lords={},{}
  local den for _,s in ipairs(P.spawns) do if s.k=='the_stag' and s.lord then den=s end end
  local function stag() den.alive,den.ready=0,nil G.mobs={} G.populate(true) for _,m in ipairs(G.mobs) do if m.mob=='the_stag' then return m end end end
  h.x,h.y=G.place(den.x,den.y+5) G.hurt(stag(),1e6,h,{pure=true}) check('a fallen lord stays away',h.lords.the_stag and not stag())
  G.bodies={} m=stag() check('a lord without a body comes back',m) G.hurt(m,1e6,h,{pure=true})
  b=G.bodies[#G.bodies] M.takeAll(b) check('its seal comes back too',h.seals[1]) G.bodies={} check('with the seal the lord is gone for good',not stag())
  h.seals,h.lords=seals,lords clean()
  -- A great foe that cannot reach the hero goes home and heals. It fights on when the hero is in reach.
  local ox,oy=G.place(300,300,1.6)
  local wall={}
  for j=-9,9 do for i=-9,9 do
    local x,y=math.floor(ox)+i,math.floor(oy)+j
    wall[#wall+1]={x,y,World.thing[World.at(x,y)]}
    World.set(x,y,math.max(math.abs(i),math.abs(j))==2 and 'pillar' or nil)
  end end
  h.x,h.y=ox,oy
  local hx,hy=h.x,h.y
  local function stand(seconds,shoot) for i=1,seconds*30 do h.x,h.y,h.hp,h.shade=hx,hy,1e5,nil if shoot and i%30==0 then G.hurt(m,20,h,{pure=true}) end G.update(1/30,0,0) end end
  m=G.spawn('trial',ox+6,oy) m.hx,m.hy,m.target,m.alert,m.r,m.force=ox+6,oy,h,60,1.2,nil m.hp=150
  stand(4,true) check('it tries to reach the hero',not m.homeT and m.target==h and G.dist(m,h)<4.6,G.dist(m,h))
  stand(6,true) local hp=m.hp check('it turns away from a hero out of reach',m.homeT and not m.target)
  stand(5) check('it heals at home',m.hp>hp+60 and G.dist(m,{x=m.hx,y=m.hy})<1.2,m.hp-hp)
  hx,hy=m.x+m.edge+.8,m.y m.hp=150 stand(1) check('it fights when the hero is in reach',not m.homeT and m.target==h)
  -- The hero leaves his place. After 4 seconds the foe hunts him again.
  hx,hy=ox,oy for _=1,15 do if not m.homeT then stand(1,true) end end local away=m.homeT hx,hy=ox+4,oy+6 stand(2) local early=m.homeT stand(4)
  check('it hunts a hero that left his place',away and early and not m.homeT and m.target==h and G.dist(m,h)<4,G.dist(m,h))
  for _,q in ipairs(wall) do World.set(q[1],q[2],q[3]>0 and q[3] or nil) end
  -- A large pet leaves the people at their posts.
  clean() local seller=G.person(P.people[1]) seller.x,seller.y=ox+.9,oy
  local pet=G.spawn('trial',ox,oy,{pet={},side='ally',stay=true}) for _=1,30 do G.updateMob(pet,1/30) end check('a pet does not push people',seller.x==ox+.9 and seller.y==oy)
  local wolf=G.spawn('wolf',ox+.9,oy) for _=1,30 do G.updateMob(pet,1/30) end check('a large body pushes a wolf',G.dist(wolf,pet)>1.3) clean()
  X.creatures.trial=nil

  -- Champions.
  math.randomseed(3)
  local px,py=h.x,h.y
  for id,c in pairs(X.creatures) do if (c.side=='foe' or c.side=='hunter') and not c.lord then
    -- The blows of the champion before this one have pushed the hero away.
    clean() h.x,h.y=px,py m=G.spawn(id,h.x+2,h.y) local lo,edge=m.def.lo,m.edge
    G.crown(m,3)
    check('champion '..id,m.champion==true and m.hp==c.hp*2 and m.max==m.hp and math.abs(m.def.lo-lo*1.3)<1e-9 and math.abs(m.edge-edge*1.2)<1e-9 and m.name:find(c.name,1,true) and m.name~=c.name and m.def.id==id and X.creatures[id]==c and not m.def.tame)
    check('a deed for champion '..id,({whirl=1,wave=1,volley=1,leap=1})[m.feat])
    m.target=h m.known=true m.featT=0 h.hp=1e5
    local late
    for _=1,240 do
      local before=m.featT
      h.hp=1e5 h.shade=nil G.update(1/30,0,0)
      -- The marks of this deed are new in the frame in which it starts.
      if m.featT>before+5 then for _,z in ipairs(G.zones) do local time=z.time or z.delay if z.source==m and z.t>time-.05 and z.r>(time-.25)*4.7 then late=true end end end
      if m.dead then break end
    end
    check('time to leave the marks of champion '..id,not late)
    check('champion '..id..' lives',m.x==m.x and (m.boat or World.clear(m.x,m.y,math.min(m.r,.26))))
    local n,fame=h.champions,h.fame G.hurt(m,1e6,h,{pure=true}) b=G.bodies[#G.bodies]
    local good for _,it in ipairs(b.items) do if it.q and it.q>0 then good=true end end
    check('the loot of champion '..id,h.champions==n+1 and h.fame>fame+9 and good and b.t==600)
  end end
  -- The deeds of a champion: the ring heats up first, shots follow a draw, and a leap ends before the hero.
  local told=0 G.on('champion',function() told=told+1 end)
  local far for y=100,440,17 do for x=60,460,13 do if not far and World.clear(x+.5,y+.5,.4) and World.way(x+.5,y+.5,x+5.5,y+.5,.5) then far={x+.5,y+.5} end end end
  local function deed(id,stun)
    clean() h.x,h.y,h.hp,h.shade=far[1],far[2],1e5,nil
    m=G.crown(G.spawn(id,far[1]+4.6,far[2]),3) m.known,m.featT,m.target,m.cool,m.alert,m.think=true,0,h,0,60,9
    local at,n,hot
    for i=1,70 do
      if stun and i==15 then m.stun=1 end
      h.x,h.y=far[1],far[2] G.update(1/60,0,0)
      if not at and (#G.shots>0 or m.jump and m.jump.t>=.72) then at,n,hot=i/60,#G.shots,m.heat end
    end
    return at,n,hot
  end
  local at,n,hot=deed('orc_archer') check('five shots after a draw',at and at>.6 and at<.75 and n==5 and hot>.9,(at or 0)..' '..(n or 0))
  at=deed('orc_archer',true) check('a stun breaks off the draw',not at)
  at,n,hot=deed('wolf') check('a leap ends before the hero',at and hot>.9 and G.dist(m,h)>.9 and G.gap(m,h)<=m.arm,G.dist(m,h))
  for _=1,60 do m.featT=1e9 G.update(1/60,0,0) end check('the ring cools down',m.heat==0)
  clean() m=G.crown(G.spawn('wolf',far[1]+1.4,far[2]),3) m.known,m.featT,m.target,m.cool,m.alert,m.think=true,0,h,0,60,9
  local back=0 for _=1,45 do h.x,h.y=far[1],far[2] G.update(1/60,0,0) back=math.max(back,G.dist(m,h)) end
  check('a champion springs back from a close fight and leaps',back>3 and #G.zones==1 and m.jump,back)
  -- The hero comes after it at each step. Without a limit, the champion would spring back again and again.
  clean() m=G.crown(G.spawn('wolf',far[1]+1.4,far[2]),3) m.known,m.featT,m.target,m.cool,m.alert,m.think=true,0,h,0,60,9
  local springs,last=0
  for _=1,360 do
    local dx,dy=m.x-h.x,m.y-h.y
    local step=G.dist(m,h)>.9 and 1 or 0
    -- The step of the hero is a direction on the screen.
    G.update(1/60,(dx-dy)*16*step,(dx+dy)*8*step) h.hp=h.max
    if m.jump and m.jump~=last and m.jump.high then springs=springs+1 end
    last=m.jump
  end
  check('a champion does not run away from a hero that comes after it',springs<=2,springs)
  check('packs hear of each champion',told==5)
  -- A champion of a large body stays below 1.6 tiles, and it does not leap.
  X.creatures.trial=setmetatable({id='trial',name='Trial',body=1.5,reach=1,side='hunter'},{__index=X.creatures.wolf})
  clean() m=G.crown(G.spawn('trial',G.place(300,300,1.6)),3) check('a large champion',m.wide==1.6 and m.edge==1.6 and m.r<=1.6 and m.feat=='wave') X.creatures.trial=nil
  -- The creatures of the night have the same chance.
  local many=0 for _=1,3000 do clean() m=G.spawn('wolf',far[1],far[2]) G.wild(m) if m.champion then many=many+1 end end
  check('1 of 50 also at night',G.danger(far[1],far[2])<2 and many==0 or many>25 and many<100,many)
  h.hp=h.max
  -- 1 of 50 wild creatures at danger 2 and more, and none at danger 1 or in a town.
  local count,crowned={},{}
  for pass=1,3 do for _,s in ipairs(P.spawns) do
    local c=X.creatures[s.k]
    local x,y=s.x+.5,s.y+.5
    local danger=G.danger(x,y)
    if not s.lord and not s.on and (c.side=='foe' or c.side=='hunter') and (danger<2 and pass==1 or danger>1 and (s.x+s.y)%3==pass-1) then
      clean() h.x,h.y=x+16,y s.alive,s.ready=0,nil
      G.populate() for _,m in ipairs(G.mobs) do if m.spawner==s then local d=G.danger(m.x,m.y)>1 count[d]=(count[d] or 0)+1 if m.champion then crowned[d]=(crowned[d] or 0)+1 end end end
      for _,m in ipairs(G.mobs) do if m.spawner then m.spawner.alive=0 end end
    end
  end end
  check('no champion in a safe land',(count[false] or 0)>50 and not crowned[false],count[false])
  check('1 of 50 is a champion',count[true]>800 and crowned[true]/count[true]>.005 and crowned[true]/count[true]<.04,(crowned[true] or 0)..' of '..count[true])
  clean()
  -- The larger look shares the shapes of the normal one, also below a rider.
  for _,c in ipairs(cast) do
    local look=models.measure(G.look(c.name))
    check('height of '..c.name,look.tall>3 and look.tall<230 and look.wide>2 and look.wide<256)
    local one=models.grow(look,1.2)
    check('a larger '..c.name,one.shapes==look.shapes and math.abs(one.tall-look.tall*1.2)<1e-6)
    local pose=rest()
    models.trace(look,1,pose,shapes,0) local x0,y0,x1,y1=rig.bounds()
    models.trace(one,1,pose,shapes,0) local u0,v0,u1,v1=rig.bounds()
    check('the size of a larger '..c.name,math.abs((u1-u0)/(x1-x0)-1.2)<.05 and math.abs((v1-v0)/(y1-y0)-1.2)<.05,(u1-u0)/(x1-x0))
  end
end
-- A fall from a mount.
do
  new() strong() clean()
  local x,y=G.place(300,300,1.6) h.x,h.y=x,y
  h.pets={{mob='horse',name='Horse'}} G.callPet(h.pets[1],x+1,y)
  check('no fall without a mount',not G.throwRider(1,0))
  G.ride() check('on the horse',h.mount==1)
  h.air=20 check('a rider in the air keeps his seat',not G.throwRider(1,0) and h.mount==1) h.air=nil
  x,y=h.x,h.y
  check('a fall',G.throwRider(1,0) and not h.mount and not h.mountPet and #h.pets==1 and h.poseId=='flinch')
  local horse for _,m in ipairs(G.mobs) do if m.pet then horse=m end end
  G.attack() G.dodge() check('no roll in the fall',not h.rollX)
  run(.5) check('the hero lands 1.5 tiles away',math.abs(G.dist(h,{x=x,y=y})-1.5)<.06 and World.clear(h.x,h.y,.26) and not h.fling and (h.hop or 0)==0,G.dist(h,{x=x,y=y}))
  run(2.5) check('the horse runs away',G.dist(horse,{x=x,y=y})>5 and horse.bolted,G.dist(horse,{x=x,y=y}))
  G.ride() check('nobody rides a horse that runs',not h.mount)
  run(7.2) check('the horse calms down after 10 seconds',not horse.bolted) run(4) check('the horse comes back',G.dist(horse,h)<4,G.dist(horse,h))
  G.ride() check('in the saddle again',h.mount==1)
  -- A journey ends the run of the mount.
  G.throwRider(1,0) run(.6) G.travel(P.towns[5].x,P.towns[5].y+4,true) G.spawnT=1e9
  for _,m in ipairs(G.mobs) do if m.pet then horse=m end end run(4) check('the horse stays after a journey',G.dist(horse,h)<5 and not horse.bolted,G.dist(horse,h)) clean()
end

-- The day, the year and the weather.
do
  local Sky=require 'sky'
  local rise,set=Sky.sun(0) check('spring day',rise==6 and set==19)
  local a,b=Sky.sun(12*G.DAY) local c,d=Sky.sun(36*G.DAY) check('summer days are longer',b-a>15.9 and d-c<10.1)
  local w,o,last=Sky.new(),{},nil
  local jump=0
  for m=0,Sky.YEAR*G.DAY-1,3 do
    Sky.light(m,w,o)
    for i=1,3 do assert(o[i]>.2 and o[i]<=1,'light out of range') if last then jump=math.max(jump,math.abs(o[i]-last[i])) end end
    last={o[1],o[2],o[3]}
  end
  check('the light changes slowly',jump<.04)
  local function at(hour) Sky.light(hour*60,w,o) return o[1],o[2],o[3] end
  local r,_,bl=at(2) check('the night is dark and blue',r<.3 and bl>r*1.5)
  r,_,bl=at(18.7) check('the sunset is warm',r>.9 and bl<.6)
  r,_,bl=at(12) check('noon is white',r==1 and bl==1)
  check('night and day',Sky.night(1*60) and Sky.night(23*60) and not Sky.night(12*60))
  for land=1,12 do
    w=Sky.new()
    local seen,changes,run,longest,kind,fall={},0,0,0,w.kind,true
    for _=1,3600*5 do
      Sky.update(w,.2,land) run=run+.2
      if w.kind~=kind then changes,run,kind=changes+1,0,w.kind end
      longest=math.max(longest,run) seen[kind]=true
      if w.show and w.power>0 and not (w.show==Sky.kinds[kind].fall or w.power<=2.6) then fall=false end
    end
    check('weather changes in land '..land,changes>=12 and changes<=45 and longest<=301 and fall)
    check('climate of land '..land,(not seen.snow or land==4) and (not seen.dust or land==8) and (not seen.ash or land==5 or land==10) and (land~=4 or not seen.rain))
  end
  -- The weather of a new land comes soon.
  w=Sky.new() Sky.load(w,{kind='snow',t=200,land=4}) check('a saved weather is there at once',w.show=='snow' and w.power==1)
  for _=1,300 do Sky.update(w,.1,107) end check('no snow in the desert',w.kind~='snow' and w.show~='snow')
  local before=w.kind for _=1,100 do Sky.update(w,.1,201) end check('a dungeon keeps the land above it',w.land==8 and before)
  Sky.load(w,{kind='toads',t=1,land=4}) Sky.load(w,nil) Sky.load(w,{kind='rain',t='x',land=99}) check('a wrong weather in a save',Sky.kinds[w.kind] and w.land==8)
  -- The colour of the haze changes slowly, and the sand stays yellow until it is gone.
  Sky.load(w,{kind='dust',t=200,land=8}) check('sand is yellow',w.sand==1)
  Sky.load(w,{kind='clear',t=200,land=8}) w.kind,w.t='dust',200
  for _=1,200 do Sky.update(w,.05,8) assert(w.sand==1,'a grey sandstorm') end check('a sandstorm starts yellow',w.mist>.4)
  w.kind,w.t='clear',200 for _=1,200 do Sky.update(w,.05,8) if w.mist>0 then assert(w.sand==1,'grey sand') end end check('the sand settles',w.mist==0 and w.sand==0)
  Sky.load(w,{kind='dust',t=200,land=8}) w.kind,w.land,w.t='mist',1,200
  local step,old=0,w.sand for _=1,200 do Sky.update(w,.05,1) step,old=math.max(step,math.abs(w.sand-old)),w.sand end check('sand turns to mist slowly',step<.02 and w.sand==0)
end
-- A bed: 4 hours in the day, and until the morning in the night.
new() clean() G.quiet=99
G.clock=12*60 M.sleep(true) check('a nap',math.abs(G.hour()-16)<.01)
G.quiet=99 G.clock=23*60 M.sleep(true) check('a night',math.abs(G.hour()-6)<.01 and M.day()==2)
G.quiet=99 G.clock=36*G.DAY+2*60 M.sleep(true) check('a winter night',math.abs(G.hour()-7.5)<.01 and not G.night())
check('the hours of the sun',M.sun()=='Sun 07:30 to 17:30')
G.quiet=99 G.clock=36*G.DAY+18*60 M.sleep(true) check('a winter evening',math.abs(G.hour()-7.5)<.01 and M.day()==38)
-- A shade at sea and a boat stay on the map.
for _,q in ipairs{{4.5,30.5,-1,0},{D.W-4.5,30.5,1,0},{60.5,4.5,0,-1},{60.5,D.LAND-4.5,0,1}} do for boat=0,1 do
  local e={x=q[1],y=q[2]}
  for _=1,300 do World.move(e,q[3]*.2,q[4]*.2,.26,boat==1) end
  check('the edge of the map',e.x>=1 and e.y>=1 and e.x<D.W-1 and e.y<D.LAND-1)
end end
-- The hero leaves the weather behind on a journey.
do
  local P,Sky=World.places,require 'sky'
  local function go(k) G.travel(P.towns[k].x,P.towns[k].y+4,true) end
  go(4) Sky.load(G.weather,{kind='blizzard',t=200,land=4})
  go(7) check('no blizzard after a journey to the desert',G.weather.land==8 and G.weather.kind~='blizzard' and G.weather.show~='snow')
  go(4) Sky.load(G.weather,{kind='blizzard',t=200,land=4}) G.weather.kind='clear'
  go(7) check('the last snow stays behind too',G.weather.kind=='clear' and not G.weather.show and G.weather.mist==0)
  go(4) Sky.load(G.weather,{kind='cloudy',t=200,land=4}) go(1) check('clouds stay on a journey',G.weather.kind=='cloudy' and G.weather.land==1)
end

-- Gather, craft, trade.
new() strong() clean()
for _,id in ipairs({'hatchet','pickaxe','rod','shovel'}) do G.give(id) end
-- The button that throws the line is still down in the next frame.
G.focusT=1e9 M.do_.fish{x=h.x,y=h.y+2} M.act(true) check('a held button keeps the line',h.fishing) M.act(false) check('a new press pulls the line',not h.fishing) G.focusT=0
local function find(use,ore) for y=30,480 do for x=30,480 do local t=World.thing[y*D.W+x] if t>0 and D.things[t].use==use and (not ore or D.things[t].ore==ore) and World.clear(x+.5,y+1.5,.27) then return x,y,D.things[t] end end end end
local function work(use,ore) local x,y,t=find(use,ore) h.x,h.y=x+.5,y+1.5 h.fx,h.fy=0,-1 h.cool=0 M.do_[use]{kind=use,x=x+.5,y=y+.5,tx=x,ty=y,thing=t} run(use=='pick' and 1 or 25) clean() end
work('chop') check('logs',G.count('log')>0)
-- A step after each blow does not make the work faster.
do
  local real,blows,last,gap=G.sound,0,-9,9 G.sound=function(n,...) if n=='chop' then blows,gap,last=blows+1,math.min(gap,G.time-last),G.time end return real(n,...) end
  local x,y,t=find('chop') h.x,h.y=x+.5,y+1.5
  for i=1,600 do if not h.gather then M.do_.chop{kind='chop',x=x+.5,y=y+.5,tx=x,ty=y,thing=t} end G.update(1/60,0,0) M.update(1/60) if i%22==0 then h.gather=nil end end
  G.sound=real h.gather=nil clean() check('steady work',blows>=4 and gap>.8)
end
for _,o in ipairs({'stone','copper_ore','iron_ore','silver_ore','ember_ore','frost_ore'}) do work('mine',o) check(o,G.count(o)>0) end
local herbs=0 for _,id in ipairs({'redcap','moonbell','frostfern','emberbloom','berries','grain','cabbage'}) do herbs=herbs+G.count(id) end
work('pick') check('the next plant does not wait',not h.nextBlow) local more=0 for _,id in ipairs({'redcap','moonbell','frostfern','emberbloom','berries','grain','cabbage'}) do more=more+G.count(id) end check('herbs',more>herbs)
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

-- Dragons, in each of their movements and with each of their options.
do
  local dragon=models.dragon
  local n,N,Z,pi,abs,min,max=dragon.nodes,rig.N,rig.Z,math.pi,math.abs,math.min,math.max
  -- Place the nodes without a camera. A node then holds its place forward, to the left and above the ground in units of the body.
  local function bare(look,p) for i=0,11 do N[i]=i%5==0 and 1 or 0 end rig.k=0 look:move(p) end
  local function at(k) return N[k*12+3],N[k*12+7],N[k*12+11] end
  -- The motion module gives the pose, so that it has every field that a body plan can read.
  local function pose(o) local p=motion.update({x=300,y=300,fx=1,fy=0,def={time=1}},G.look('drake'),0).pose p.step,p.time=0,0 for k,v in pairs(o) do p[k]=v end return p end
  -- A movement at u. Its blow is in the middle.
  local function moving(act,u,air) return pose{act=act,u=u,k=1,air=air,wind=u<.45 and 1 or 0,hit=u>=.45 and u<.6 and 1 or 0,follow=u>=.6 and 1.6*(1-u) or 0} end
  local function mouth() local a,b=N+n.jaw*12,N+n.skull*12 return math.acos(min(1,a[0]*b[0]+a[4]*b[4]+a[8]*b[8])) end
  local parts={n.body,n.skull,n.jaw,n.toes,n.toes+1,n.arm+1,n.arm+6,n.arm+22,n.tail+9}
  local function change(name,o) local q={} for k,v in pairs(cast[name].o) do q[k]=v end for k,v in pairs(o) do q[k]=v end return models.look('dragon',q) end
  check('movements of a dragon',#dragon.acts==20)
  local count=0
  for _,c in ipairs(cast) do if c.model=='dragon' then
    count=count+1
    local look,name=G.look(c.name),c.name
    local two,still=look.m.two,{}
    check('shapes of '..name,look.shapes<=(look.size<1.5 and 150 or 260),look.shapes)
    for _,q in ipairs(look.idle) do check('small movement of '..name,look.acts[q[1]] and q[2]>=1) end
    bare(look,pose{})
    for i=0,two and 1 or 3 do local _,_,z=at(n.toes+i) check(name..' stands on its feet',z>.8 and z<1.1,z) end
    if two then for i=0,1 do local _,_,z=at(n.arm+1+16*i) check(name..' stands on its wrists',z>.5 and z<1,z) end end
    check('closed mouth of '..name,mouth()<.05 and Z[n.fire]==0 and Z[n.eyes]==1)
    for _,k in ipairs(parts) do still[k]={at(k)} end
    for _,act in ipairs(dragon.acts) do
      local far=0
      for u=.1,.91,.2 do
        bare(look,moving(act,u))
        for k=n.neck,n.tail+9 do if k<=n.neck+6 or k>=n.tail then local _,_,z=at(k) check(('%s stays above the ground in %s'):format(name,act),z>.3,z) end end
        for k=n.toes,n.toes+(two and 1 or 3) do local _,_,z=at(k) check(('the feet of %s in %s'):format(name,act),z>.8,z) end
        for k,q in pairs(still) do local x,y,z=at(k) far=max(far,abs(x-q[1]),abs(y-q[2]),abs(z-q[3])) end
      end
      check(('%s shows %s'):format(name,act),far>3,far)
      for a=0,7 do for _,u in ipairs{.3,.5,.7} do
        check(('%s in %s'):format(name,act),sound(look,moving(act,u),a*pi/4) and sound(look,moving(act,u,1),a*pi/4))
      end end
    end
  end end
  check('dragons',count>=9)
  -- The largest dragon fits into a picture of 1024 by 512 pixels with a depth of 250. The depth is largest between two of the 8 directions.
  for _,name in ipairs{'great_dragon','white_wyrm'} do
    local look=change(name,{scale=3})
    local w,h,deep=0,0,0
    local function measure(p,a)
      local c=models.trace(look,a*pi/8,p,shapes,0)
      local x0,y0,x1,y1=rig.bounds() w,h=max(w,x1-x0),max(h,y1-y0)
      for i=0,c-1 do local q=shapes[i] if q.a<32 then deep=max(deep,abs(q.az)+q.aw,abs(q.bz)+q.bw) end end
    end
    for a=0,15 do
      for i=0,7 do measure(pose{air=1,step=i/8},a) measure(pose{air=1,step=i/8,glide=1,bank=i%3-1},a) measure(pose{anger=1,step=i/8,pace=i%2,run=i%3},a) end
      for _,act in ipairs(dragon.acts) do for u=.02,.99,.04 do measure(moving(act,u),a) measure(moving(act,u,1),a) end end
    end
    check('the size of the largest dragon',look.size==3 and w<1024 and h<512 and deep<250,('%d %d %.1f'):format(w,h,deep))
  end
  -- Each movement tells what happens.
  for _,name in ipairs{'drake','wyvern','great_dragon'} do
    local look=G.look(name)
    local two=look.m.two
    local function see(act,u,k,o) local p=moving(act,u) for a,b in pairs(o or {}) do p[a]=b end bare(look,p) return at(k) end
    bare(look,pose{})
    local sx,_,sz=at(n.skull) local _,_,bz=at(n.body) local tip=n.arm+6 local _,_,tz=at(tip)
    local _,_,z=see('roar',.6,n.skull) check(name..' roars with a high head and an open mouth',z>sz+2 and mouth()>.5) local _,_,w=at(tip) check(name..' raises its wings in a roar',w>tz+15,w-tz)
    -- A foe in front sees the skin of an open wing, and not its edge. The number is the area of the skin in the picture at angle 0.
    local function flat(k) local x,y,z=at(k) return y,.866*z-.5*x end
    for act,u in pairs{roar=.6,raise=1,breath=.7,land=.4,stretch=.5} do
      see(act,u,tip,{wind=0,hit=0})
      local area,a,b=0,flat(n.arm+1)
      for j=tip,tip+2 do local c,d=flat(j) local e,f=flat(j+1) area=area+abs((c-a)*(f-b)-(d-b)*(e-a))/2 end
      check(('the skin of the wings of %s in %s'):format(name,act),area>120,area)
    end
    local _,_,up=see('heavy',.3,n.body) local _,_,down=see('heavy',.5,n.body) check(name..' rises and stamps',up>bz+3 and down<bz-1)
    if not two then local _,_,a=see('heavy',.3,n.toes+2) local _,_,b=see('heavy',.3,n.toes) local _,_,c=see('heavy',.5,n.toes+2) check(name..' stamps with its front feet',a>8 and b<1.1 and c<1.1) end
    local _,_,up=see('stomp',.3,n.body) for i=0,two and 1 or 3 do local _,_,z=at(n.toes+i) check(name..' lifts all its feet',z>5,z) end
    local _,_,down=see('stomp',.5,n.body) local _,_,w=at(two and n.arm+1 or tip) check(name..' falls flat with its wings',up>bz+5 and down<bz-3 and w<4,('%.1f %.1f %.1f'):format(up-bz,down-bz,w))
    for i=0,two and 1 or 3 do local _,_,z=at(n.toes+i) check(name..' lands on its feet',z<1.1,z) end
    local _,_,z=see('leap',.35,n.toes) check(name..' jumps',z>1.5,z) local _,_,z=see('leap',.5,n.toes) check(name..' lands after a jump',z<1.1,z)
    local _,a=see('sweep',.3,n.tail+9) local x,b=see('sweep',.65,n.tail+9) check('the tail of '..name..' goes around',a<-10 and b>8 and x>-30)
    -- The glow starts at the chest, climbs up the neck without a gap and reaches the mouth before the blow.
    local mx,_,mz=see('breath',.44,n.fire,{at=.45}) check('the glow of '..name..' shows between the teeth',mouth()>.2 and Z[n.fire]>.5 and mz>sz)
    local last,seen=1e9,true
    for i=1,24 do
      local x,_,z=see('breath',i/25*.45,n.fire,{at=.45})
      local d=math.sqrt((x-mx)^2+(z-mz)^2) if i==1 then check('the glow of '..name..' starts at the chest',d>16 and z<mz-9,d) end
      seen,last=seen and Z[n.fire]>.3 and d<last+.1,d
    end
    check('a glow climbs up the neck of '..name,seen and last<.1,last)
    -- A raised foot stands beside the head and is free of the body. Then it strikes in front of the chest.
    local paw=two and n.arm+17 or n.toes+3
    local x,y,z=see('claw',.3,paw) check(name..' raises a claw',z>bz+(two and 2 or 0) and y<(two and -9 or -5.5),('%.1f %.1f'):format(y,z-bz))
    local x2,y2,z2=see('claw',.5,paw) check('the claw of '..name..' strikes',x2>x+3 and x2>14 and y2>y+6 and z2<z-6,('%.1f %.1f %.1f'):format(x2-x,y2-y,z2-z))
    local _,l=see('breath',.5,n.skull,{hit=0,follow=1}) local _,r=see('breath',.9,n.skull,{follow=.2}) check('the head of '..name..' goes from left to right',l>4 and r<-2.5,l..' '..r)
    -- The breath starts at the mouth. At angle 0 the way ahead is x+y, and the left hand is on the side of x-y.
    for a,o in pairs{[1]={u=.5,hit=1},[-1]={u=.8,follow=.3}} do
      local p=pose(o) p.act,p.k='breath',1
      local x,y,lift=models.mouth(look,0,p) local ahead,side=(x+y)/math.sqrt(2),(x-y)/math.sqrt(2)
      check('the mouth of '..name..' in a breath',ahead>1.2*look.size and side*a>.1 and abs(side)<ahead*.42 and lift>5*look.size and lift<16*look.size,('%.2f %.2f %.1f'):format(ahead,side,lift))
      local x2,y2=models.mouth(look,pi,p) check('a dragon that faces the other way',abs(x+x2)<.01 and abs(y+y2)<.01)
    end
    local fx,_,fz=see('breath',.7,n.skull,{follow=.5}) check('the breath of '..name..' goes forward',fx>sx+5 and fz<sz-6 and mouth()>.5 and Z[n.fire]>.5)
    local a=see('wing',.3,tip) local b=see('wing',.5,tip) check('the wings of '..name..' beat to the front',b>a+20)
    local far,_,low=see('bite',.5,n.skull,{act=nil,u=0,k=0}) local far2=see('bite',.3,n.skull,{act=nil,u=0,k=0}) check('the bite of '..name,far>sx+5 and far2<sx and low<sz-5)
    local _,_,z=see('kneel',1,n.body) check(name..' kneels',z<bz-5)
    local x,y=see('sleep',1,n.skull) local ex,ey=at(n.tail+9) check(name..' curls up and shuts its eyes',Z[n.eyes]==0 and (x-ex)^2+(y-ey)^2<120 and y>5)
    local _,_,z=see('pant',1,n.skull) check(name..' hangs its head',z<sz-8) local _,_,z=see('eat',1,n.skull) check(name..' eats from the ground',z<sz-10)
    local _,_,z=see('takeoff',.3,n.body) check(name..' crouches for a start',z<bz-1.5)
    -- The jump and the dive end with their blow.
    for _,q in ipairs{{'leap'},{'dive',1}} do
      bare(look,pose{act=q[1],air=q[2],u=.97,k=.5}) local _,_,a=at(n.skull) local _,_,w=at(tip) bare(look,pose{air=q[2]}) local _,_,b=at(n.skull) local _,_,v=at(tip) check(('%s of %s does not come back'):format(q[1],name),abs(a-b)<2.5 and abs(w-v)<8,('%.1f %.1f'):format(a-b,w-v))
    end
    -- In the air the body moves against the beat, and a glide holds the wings.
    local least,most,wing1,wing2=1e9,-1e9
    for i=0,15 do bare(look,pose{air=1,step=i/16}) local _,_,b=at(n.body) local _,_,w=at(tip) if w<least then least,wing1=w,b end if w>most then most,wing2=w,b end local _,_,f=at(n.toes) check(name..' draws its legs in',f>.8) end
    check('the wings of '..name..' beat',most-least>25 and wing1>wing2+1.5)
    bare(look,pose{air=1,glide=1,step=.1}) local _,_,a=at(tip) bare(look,pose{air=1,glide=1,step=.6}) local _,_,b=at(tip) check('a glide of '..name,abs(a-b)<.01)
    bare(look,pose{air=1,glide=1,bank=1}) local _,_,a=at(tip) local _,_,b=at(tip+16) check(name..' leans to the right hand',a>b+10)
    bare(look,pose{fall=1}) local x,y,z=at(n.body) local _,foot=at(n.toes) check(name..' falls on its side',z<bz-5 and foot>8 and Z[n.eyes]==0)
    -- A death has parts: a cry with the head up, the legs that give way, the fall to the side, and the left wing that comes down last.
    local _,_,cry=see(nil,0,n.skull,{fall=.28,wind=0,k=0}) local open=mouth() local _,_,b=at(n.body) check(name..' cries out',cry>sz+1.5 and open>.4 and b>bz-1.5,('%.1f %.1f %.1f'):format(cry-sz,open,b-bz))
    local _,_,b=see(nil,0,n.body,{fall=.5,wind=0,k=0}) local up=N[n.body*12+10] check('the legs of '..name..' give way first',b<bz-3 and up>.8,('%.1f %.2f'):format(b-bz,up))
    local x,y=see(nil,0,tip,{fall=.84,wind=0,k=0}) local _,_,a=at(n.body) local u,v=see(nil,0,tip,{fall=1,wind=0,k=0}) local _,_,b=at(n.body) local way=math.sqrt((x-u)^2+(y-v)^2)
    check('one wing of '..name..' settles after the body',way>4 and abs(a-b)<.3,('%.1f %.1f'):format(way,a-b))
  end
  check('a large body falls slowly',G.look('drake').falls>.7 and G.look('great_dragon').falls>G.look('drake').falls+.3)
  -- An angry dragon holds its wings half open. A wyvern stays on its wrists and lifts the fingers of its wings.
  for _,c in ipairs(cast) do if c.model=='dragon' then
    local look,name=G.look(c.name),c.name
    local two,tip=look.m.two,n.arm+6
    for _,o in ipairs{{},{pace=1,run=0,step=.3},{pace=1,run=1,step=.7}} do
      bare(look,pose(o)) local _,y,z=at(tip) local shut=mouth()
      o.anger=1 bare(look,pose(o)) local _,y2,z2=at(tip)
      check(name..' opens its wings in anger',two and z2>z+2 or not two and y2>y+5 and z2>z+3,('%.1f %.1f'):format(y2-y,z2-z)) check(name..' shows its teeth',mouth()>shut+.05)
      if two and not o.pace then for i=0,1 do local _,_,z=at(n.arm+1+16*i) check(name..' stays on its wrists',z>.5 and z<1,z) end end
      for k=n.neck,n.tail+9 do if k<=n.neck+6 or k>=n.tail then local _,_,z=at(k) check(name..' stays above the ground in anger',z>.3,z) end end
      for a=0,7 do check(name..' in anger',sound(look,pose(o),a*pi/4)) end
    end
    -- An open wing is not a thin line at any angle. The number is the area of its skin in the picture. A wyvern in anger stands on its wings.
    local open={turn={air=1,glide=1,bank=1},roar={act='roar',k=1,u=.6},raise={act='raise',k=1,u=.5}}
    if not two then open.anger,open.bite,open.flinch={anger=1},{anger=1,wind=1},{anger=1,act='flinch',k=1,u=.5} end
    for text,o in pairs(open) do
      bare(look,pose(o))
      for a=0,7 do
        local c,s=math.cos(a*pi/4),math.sin(a*pi/4)
        local function flat(k) local x,y,z=at(k) return c*y-s*x,.5*(c*x+s*y)-.866*z end
        local most=0
        for i=0,16,16 do
          local area,x,y=0,flat(n.arm+1+i)
          for j=tip+i,tip+i+2 do local p,q=flat(j) local e,f=flat(j+1) area=area+abs((p-x)*(f-y)-(q-y)*(e-x))/2 end
          most=max(most,area)
        end
        check(('the wing of %s in %s at angle %d'):format(name,text,a),most>45,most)
      end
    end
    -- A blow and the other movements take over from the anger. A flinch does not.
    for _,q in ipairs{{'sweep',.5},{'heavy',.3},{'roar',.6},{'kneel',1}} do
      local p=moving(q[1],q[2]) if q[1]=='roar' or q[1]=='kneel' then p.wind,p.hit,p.follow=0,0,0 end
      bare(look,p) local x,y,z=at(tip) p.anger=1 if p.wind+p.hit>0 then p.at=.45 end bare(look,p) local u,v,w=at(tip)
      check(('%s of %s in anger'):format(q[1],name),abs(x-u)+abs(y-v)+abs(z-w)<.01)
    end
  end end
  do
    -- The anger comes with a foe, and it leaves when the foe is gone. Every state has its own key.
    local look=G.look('drake')
    local e={x=300,y=300,fx=1,fy=0,def={time=1}}
    local now,a,seen=0,nil,{}
    local function go(t) for _=1,math.floor(t*60+.5) do now=now+1/60 a=motion.update(e,look,now) local p=a.pose local text=('%g %g %g'):format(p.time,p.anger,p.fall) check('the key of the anger is exact',a.key%1==0 and a.key<2^53 and (not seen[a.key] or seen[a.key]==text)) seen[a.key]=text end end
    go(.5) check('a calm dragon',a.pose.anger==0) e.target={} go(.4) check('an angry dragon',a.pose.anger==1 and a.pose.fall==0)
    e.target=nil go(.5) check('the anger leaves slowly',a.pose.anger>.3 and a.pose.anger<.7) go(.7) check('the anger ends',a.pose.anger==0)
    e.wind=.4 go(.35) check('a blow shows the anger',a.pose.anger==1) e.wind,e.target=nil,{}
    -- The drop from the air gains speed until the body meets the ground. The body that lies still keeps one picture.
    e.air=60 go(.5) e.air,e.body,e.age=nil,true,0
    local function fall(t) for _=1,math.floor(t*60+.5) do now=now+1/60 e.age=e.age+1/60 a=motion.update(e,look,now) end end
    fall(look.falls*.42) check('a slow start of the drop',a.fall>.15 and a.fall<.35 and a.pose.anger<1,a.fall) fall(look.falls*.45) check('the body is on the ground',a.fall==1 and a.pose.fall<1)
    fall(.3) local key,pictures=a.key,0 for _=1,300 do fall(1/60) if a.key~=key then pictures=pictures+1 end end check('a dead dragon keeps its picture',pictures==0 and a.pose.fall==1 and a.pose.anger==0,pictures)
    local rider={hero=true,x=300,y=300,fx=1,fy=0,def={time=1}} for i=0,30 do motion.update(rider,look,i/60) end check('the mount of the hero is calm',rider.figure.pose.anger==0)
    -- A dragon that sleeps does not lie down in front of the player. A dragon that starts to sleep does.
    local s={x=300,y=300,fx=1,fy=0,def={time=1},hold='sleep'} local q=motion.update(s,look,0) check('a sleeping dragon comes into view',q.pose.act=='sleep' and q.pose.k==1 and q.pose.u==1)
    s={x=300,y=300,fx=1,fy=0,def={time=1}} motion.update(s,look,0) s.hold='sleep' q=motion.update(s,look,.1) check('a dragon lies down slowly',q.pose.act=='sleep' and q.pose.k<.3)
    -- A run does not start in one picture.
    s={x=300,y=300,fx=1,fy=0,def={time=1}} motion.update(s,look,0)
    for i=1,20 do s.x=s.x+8/60 q=motion.update(s,look,i/60) if i==1 then check('a soft start of a run',q.pose.pace<.3) end end check('a run',q.pose.pace>=1)
  end
  -- No part of the body jumps between two pictures, and the way back after a blow has small steps too.
  for _,name in ipairs{'drake','wyvern'} do
    local look=G.look(name)
    local function smooth(text,most,count,go)
      local last,far={},0
      for i=0,count do
        bare(look,go(i/count,i))
        for k=1,n.arm+31 do if k~=n.fire then
          local x,y,z=at(k) local q=last[k]
          if q then far=max(far,math.sqrt((x-q[1])^2+(y-q[2])^2+(z-q[3])^2)) end
          last[k]={x,y,z}
        end end
      end
      check(('%s moves without a jump in %s'):format(name,text),far<most,far)
    end
    smooth('death',7.5,32,function(u) return pose{fall=u} end)
    smooth('sleep',4,30,function(u) return pose{act='sleep',u=1,k=u} end)
    local e={x=300,y=300,fx=1,fy=0,def={time=1},poseId='breath',poseT=2.8,pose=2.8,poseAt=.8}
    local function frame(i) e.pose=max(0,2.8-i/60) return motion.update(e,look,i/60).pose end
    for i=0,65 do frame(i) end
    smooth('the end of a breath',4,110,function(_,i) return frame(66+i) end)
    local e={x=300,y=300,fx=1,fy=0,def={time=1},air=60}
    for i=0,60 do motion.update(e,look,i/60) end
    e.air,e.body=nil,true
    smooth('a death in the air',8,60,function(_,i) e.age=i/60 return motion.update(e,look,1+i/60).pose end)
  end
  -- Each option builds a body, and small ones stay cheap.
  for _,horns in ipairs{'back','curled','crown','antler','none'} do for _,crest in ipairs{'spikes','plates','sail','none'} do
    for i,tail in ipairs{'spade','spikes','club','fin','sting','none'} do
      local look=change('drake',{horns=horns,crest=crest,tailEnd=tail,legs=i%2==0 and 2 or nil,young=i%3/2,frill=i==1 and 0xff8040 or nil})
      check(('a drake with %s, %s and %s'):format(horns,crest,tail),look.shapes<=175 and sound(look,moving('roar',.5),1) and sound(look,pose{air=1,step=.3},4),look.shapes)
    end
  end end
  for _,o in ipairs{{horns='wrong'},{tailEnd='wrong'}} do local good,text=pcall(change,'drake',o) check('a clear message for a wrong name',not good and text:find('unknown name')) end
  local child,grown=change('drake',{young=1,k=.62}),G.look('drake')
  bare(child,pose{}) local x=at(n.skull) bare(grown,pose{}) check('a young dragon has a short neck and a large head',x<at(n.skull)-2 and child.m.head>grown.m.head*1.3)
  check('a large body lies down slowly',G.look('great_dragon').held>G.look('drake').held+.2)
  -- A rider sits in front of the wings and stays still while the drake strikes.
  local gear=h.gear
  for _,id in ipairs{'drake','frost_drake','squall_drake'} do for _,weapon in ipairs{'longbow','longsword'} do
    h.gear={} for slot,id in pairs{body='plate',weapon=weapon,head='greathelm',cloak='cloak'} do h.gear[slot]=G.item(id,1) end
    local o=hero.options(h) o.mount=cast.mounts[id]
    local pair=models.look('human',o)
    check('a rider on '..id,pair.shapes<=340 and pair.body=='dragon' and pair.four and pair.tread>0 and pair.acts.own<#pair.acts,pair.shapes)
    check('the seat on '..id,pair.mount.m.seat[2]>4 and pair.mount.o.saddle)
    local x,y,lift=models.mouth(pair,0,moving('breath',.5)) check('the mouth of '..id..' with a rider',x+y>2 and lift>5)
    for _,act in ipairs(pair.acts) do for a=0,7 do for _,air in ipairs{0,1} do
      local p=moving(act,.5,air) p.trail=1 for j=0,8 do p.past[j*3],p.past[j*3+1]=j/8,1-j/8 end check(('the rider on %s in %s'):format(id,act),sound(pair,p,a*pi/4))
      local streak=false for i=0,pair.shapes-1 do if pair.acts[act]>pair.acts.own and shapes[i].a>=128 then streak=true end end
      check('no streak of a sword that rests',not streak and p.trail==1 and p.act==act)
      for i=0,pair.shapes-1 do shapes[i].a=0 end
    end end end
  end end
  h.gear=gear
  check('a wolf has no place for a breath',models.mouth(G.look('wolf'),0,pose{})==nil)
  -- The caller multiplies the place of the mouth by the field grown of a larger look, so the function does not.
  do
    local look=G.look('drake')
    local x,y,lift=models.mouth(look,1,moving('breath',.5))
    local x2,y2,lift2=models.mouth(setmetatable({grown=2,size=look.size*2},{__index=look}),1,moving('breath',.5))
    check('the mouth of a larger look',x==x2 and y==y2 and lift==lift2)
  end
  -- A dragon turns on the spot with steps, and its feet do not slide.
  for _,name in ipairs{'drake','wyvern','dragon'} do
    local look=G.look(name)
    local e={x=300,y=300,fx=1,fy=0,def={time=1}}
    local a=motion.update(e,look,0)
    e.fx,e.fy=-1,0
    local foot,way,drift,steps,seen={},0,0,0,{}
    for i=1,110 do
      local before=a.heading
      a=motion.update(e,look,i/60,64)
      local p=a.pose
      local text=('%f %f %f %f %f %f'):format(a.angle,p.step,p.pace,p.run,p.time,p.turn)
      check('the key of a turn is exact',a.key%1==0 and a.key<2^53 and (not seen[a.key] or seen[a.key]==text)) seen[a.key]=text
      way=way+abs((a.heading-before+pi)%(2*pi)-pi)*look.tread
      bare(look,p)
      for l=0,1 do
        local x,y,z=at(n.toes+l)
        -- The heading counts clockwise, so the left hand lies against it.
        x,y=(x*math.cos(a.heading)+y*math.sin(a.heading))*look.size,(x*math.sin(a.heading)-y*math.cos(a.heading))*look.size
        local q=foot[l]
        if z>1.02 then foot[l]=nil elseif q then drift=drift+math.sqrt((x-q[1])^2+(y-q[2])^2) q[1],q[2]=x,y else steps=steps+1 foot[l]={x,y} end
      end
      if i==8 then check(name..' needs time to turn',abs((a.heading-3*pi/4+pi)%(2*pi)-pi)>.5) end
    end
    check(name..' ends its turn',abs((a.heading-3*pi/4+pi)%(2*pi)-pi)<.01 and a.pace==0 and a.pose.turn==0)
    check(name..' steps in a turn',steps>=4,steps) check('the feet of '..name..' do not slide',drift<way*.6,drift/way)
  end
  -- The hero stores things in a field with the name bank, so his lean in the air is a different field.
  local e={hero=true,bank={},x=300,y=300,fx=1,fy=0,def={time=1},air=60,lean=1}
  for i=0,60 do motion.update(e,G.look('drake'),i/60) end check('the hero leans in a turn',e.figure.pose.bank==1)
end

-- Movements with a name, on a trial figure and its rider.
do
  local Models=require 'models'
  local Rig=Models.kit.Rig
  Models.trial={acts={'roar','rear'},build=function(s) s.node=1 Rig.ball(s,0,0,5,4,0x808080) end,move=function(s,p) s.seen=p.act Rig.spot(1,0,0,0,5) end}
  local look=Models.look('trial',{})
  local e={x=300,y=300,fx=1,fy=0,def={time=1}}
  local now,keys,most=0,{},0
  local a
  local function go(t) for _=1,math.floor(t*60+.5) do now=now+1/60 e.pose=math.max(0,(e.pose or 0)-1/60) a=motion.update(e,look,now) keys[a.key]=true check('the key of a picture is exact',a.key%1==0 and a.key<2^53) most=math.max(most,a.pose.k) end end
  go(.1) check('no movement at first',not a.pose.act and a.pose.k==0)
  G.act(e,'roar',1,.5) go(.4) check('a movement shows',a.pose.act=='roar' and a.pose.k==1 and math.abs(a.pose.u-.4)<.03 and a.pose.wind>.5)
  go(.12) check('its blow lands',a.pose.hit>.8 or a.pose.follow>.5) go(.6) check('it ends in the normal pose',not a.pose.act and a.pose.k==0 and a.pose.hit==0)
  G.act(e,'roar',2) go(.5) check('a movement without a blow',a.pose.act=='roar' and a.pose.wind==0)
  G.act(e,'rear',1) go(.03) check('the last movement fades first',a.pose.act=='roar' and a.pose.k<1) go(.2) check('the next movement follows',a.pose.act=='rear')
  G.act(e,'unknown',1,.5) go(.3) check('an unknown movement shows a normal blow',not a.pose.act and a.pose.wind>.5) go(1)
  e.hold='rear' go(1) check('a pose stays',a.pose.act=='rear' and a.pose.k==1) e.hold=nil go(.3) check('the pose ends',not a.pose.act)
  e.air=60 go(.5) check('in the air',a.pose.air==1 and a.pose.pace==0) local beat=a.step go(.2) check('the wings beat',a.step~=beat)
  e.glide,e.bank=1,-1 go(1.5) check('a glide',a.pose.glide==1 and a.pose.bank==-1) G.act(e,'roar',1) go(.4) check('a movement in the air',a.pose.act=='roar' and a.pose.air==1)
  e.air=nil go(1) check('back on the ground',a.pose.air==0)
  local old=a.key e.extra=3 go(1/60) check('a new state needs a new picture',a.key~=old and a.pose.extra==3) e.extra=nil go(.1) check('most',most==1)
  -- The rider and the mount share one list. A movement that the rider does not know belongs to the mount.
  local own=Models.human.acts Models.human.acts={'roar'}
  local pair=Models.look('human',{weapon='sword',tip=17,mount={model='trial'}}) Models.human.acts=own
  check('a rider on another body plan',pair.body=='trial' and pair.acts.own==1 and #pair.acts==2)
  local out=require('ffi').new('tk_shape[?]',pair.shapes+4)
  local pose=a.pose
  pair.mount.m.seat={1,0,0,4}
  pose.act,pose.hit,pose.trail='rear',1,1 Models.trace(pair,0,pose,out,0) check('the mount rears',pair.mount.seen=='rear' and pose.act=='rear')
  check('a rider who sits still leaves no streak',Rig.Z[110]==0 and pose.hit==1 and pose.trail==1) pose.hit,pose.trail=0,0
  pose.act='roar' Models.trace(pair,0,pose,out,0) check('the rider and the mount roar',pair.mount.seen=='roar' and pose.act=='roar')
  -- The rider sits still while his mount kneels.
  Models.low={acts={'kneel'},build=Models.trial.build,move=Models.trial.move}
  local low=Models.look('human',{mount={model='low'}}) low.mount.m.seat={1,0,0,4} Models.low=nil
  pose.act='kneel' Models.trace(low,0,pose,out,0) check('the mount kneels',low.mount.seen=='kneel' and low.acts.shared.kneel==2 and pose.act=='kneel')
  check('a node above the limit',not pcall(Models.look,'trial2',{}) and not pcall(Rig.record,{build=function(s) s.node=192 Rig.ball(s,0,0,0,1,0) end},{}))
  Models.trial=nil
end

-- The movements of a person, with many kinds of gear, on foot and on a horse.
do
  local human,N=models.human,rig.N
  local CHEST,HEAD,FOOT,HAND,TOOL,TRAIL=3,4,10,16,18,110
  -- The time of each movement and the moment of its blow.
  local times={flinch={.3},roar={1.1},heavy={1.3,.8},sweep={1.2,.7},stomp={1.1,.6},throw={1.1,.6},raise={1.4,.4},leap={1.5,.9},cast={1.4,.9},breath={1.6,.6},charge={1},kneel={1.7},sit={2},drink={1.1},cheer={1.8},whistle={1.2},look={2.6},shift={3.2},scratch={2.2},fold={4.4},wing={1.2,.55},takeoff={1},land={1},dive={1.1,.6},shake={1.3}}
  local function gear(t,mount)
    local g={} for slot,id in pairs(t) do g[slot]=G.item(id,1) end
    return models.look('human',hero.options({style={skin=1,cut=2,hair=3,shirt=2},gear=g},mount))
  end
  local sets={{},{weapon='broadsword',shield='kite',body='plate',cloak='cloak'},{weapon='greataxe',body='plate',cloak='cloak'},{weapon='staff',body='robe',head='hat'},{weapon='spear',shield='buckler',body='robe'},{weapon='longbow',body='leather'},{weapon='dagger'},{weapon='mace'}}
  local people={} for _,name in ipairs{'orc','skeleton','ogre','daemon','farmer'} do people[#people+1]={name,G.look(name)} end
  for i,t in ipairs(sets) do people[#people+1]={'hero '..i,gear(t)} people[#people+1]={'rider '..i,gear(t,1)} end
  -- A point of a node in pixels of the model, measured from the ground or from the seat.
  local function at(n,x,y,z)
    n,y,z=n*12,y or 0,z or 0
    local a,b,c=N[n]*x+N[n+1]*y+N[n+2]*z+N[n+3]-N[3],N[n+4]*x+N[n+5]*y+N[n+6]*z+N[n+7]-N[7],N[n+8]*x+N[n+9]*y+N[n+10]*z+N[n+11]-N[11]
    local k=N[0]*N[0]+N[4]*N[4]+N[8]*N[8]
    return (N[0]*a+N[4]*b+N[8]*c)/k,(N[1]*a+N[5]*b+N[9]*c)/k,(N[2]*a+N[6]*b+N[10]*c)/k
  end
  local function gap(n,x,m,y) local a,b,c=at(n,x) local d,e,f=at(m,y) return math.sqrt((a-d)^2+(b-e)^2+(c-f)^2) end
  -- Draw a pose. Tell whether it stays inside the limits of a picture.
  local function draw(look,pose,angle)
    local n=models.trace(look,angle,pose,shapes,0)
    local x0,y0,x1,y1=rig.bounds()
    local deep=0
    for i=0,n-1 do local p=shapes[i] if p.a<32 then deep=math.max(deep,math.abs(p.az)+p.aw,math.abs(p.bz)+p.bw) end end
    -- A look does not count the 5 shapes of the mouth, the stone and the flask.
    return n<=look.shapes+5 and x1-x0<=1024 and y1-y0<=512 and deep<250,n
  end
  -- The places that make the outline of a person, and the longest way that one of them is from its last place.
  local marks={{CHEST,0},{HEAD,5},{HAND,0},{HAND+1,0},{FOOT,0},{FOOT+1,0},{TOOL,12}}
  local function outline(look) local l={} for i,q in ipairs(marks) do if q[1]~=TOOL or look.o.weapon then l[i]={at(q[1],q[2])} end end return l end
  local function way(a,b) local d=0 for i=1,#a do d=math.max(d,math.sqrt((a[i][1]-b[i][1])^2+(a[i][2]-b[i][2])^2+(a[i][3]-b[i][3])^2)) end return d end
  check('the movements of a person',#human.acts>=16 and #human.acts<=20)
  for _,q in ipairs(people) do
    local name,look=q[1],q[2]
    -- A person with wings has 5 movements of the wings in place of 5 others.
    for i=1,look.acts.own do
      local act=look.acts[i]
      local t,what=times[act] or {1},act..' of '..name
      -- A movement without weight is the normal pose. A pose needs no field that only the new movements use.
      local pose=rest()
      local _,n=draw(look,pose,.7)
      local base,first=outline(look),{}
      for i=0,n-1 do local p=shapes[i] first[i]={p.ax,p.ay,p.az,p.bx,p.by,p.bz} end
      pose.act,pose.u,pose.k=act,.4,0
      local _,m=draw(look,pose,.7)
      local same=n==m
      for i=0,n-1 do local p=shapes[i] for j,v in ipairs{p.ax,p.ay,p.az,p.bx,p.by,p.bz} do same=same and math.abs(v-first[i][j])<.01 end end
      check('the start of '..what,same)
      -- It changes the outline and stays inside the limits. The feet stand on the ground or in the stirrups.
      local e={x=0,y=0,fx=1,fy=0,hero=true,def={time=1},poseId=act,poseT=t[1],pose=t[1],poseAt=t[2]}
      local most,low,slide,fit,last=0,9,0,true,nil
      motion.update(e,look,0)
      for i=1,math.floor(t[1]*30) do
        e.pose=math.max(0,e.pose-1/30)
        local u=(i/30-.35)/.55
        e.hop=act=='leap' and u>0 and u<1 and 80*u*(1-u) or nil
        local a=motion.update(e,look,i/30)
        fit=draw(look,a.pose,i%8*math.pi/4) and draw(look,a.pose,.7) and fit
        local now=outline(look)
        most=math.max(most,way(now,base))
        for f=5,6 do
          if look.mount then slide=math.max(slide,math.abs(now[f][1]-base[f][1])+math.abs(now[f][2]-base[f][2])+math.abs(now[f][3]-base[f][3])) end
          low=math.min(low,now[f][3])
          if last and not look.mount and math.max(now[f][3],last[f][3])<2.2 then slide=math.max(slide,math.sqrt((now[f][1]-last[f][1])^2+(now[f][2]-last[f][2])^2)) end
        end
        last=now
      end
      -- The rider sits still when only the mount moves.
      check(what..' shows',most>(act=='shift' and 1 or act=='look' and 2 or 3.5) or look.acts.shared[act]==2,most)
      check(what..' stays inside the limits',fit)
      check('the feet in '..what,look.mount and slide<.3 or not look.mount and low>1.6 and slide<1.3,low..' '..slide)
      e.pose=0 local a=motion.update(e,look,t[1]+.2) check('the end of '..what,not a.pose.act and a.pose.k==0)
    end
  end
  -- The wings open in a roar and beat down with a heavy blow. The numbers are the way between the tips and their height.
  do
    local look,p=people[4][2],rest()
    -- The first tip of each wing.
    local left,right=149,160
    local function wings() draw(look,p,.7) local _,a,h=at(left,0) local _,b=at(right,0) return a-b,h end
    local wide,high=wings()
    p.act,p.k,p.u='roar',1,.5 local w,h=wings() check('the wings open in a roar',w>wide and h>high+6,w..' '..h)
    p.act,p.free,p.u='heavy',true,.45 w,h=wings() check('the wings rise before a heavy blow',w>wide and h>high+6,w..' '..h)
    p.u=.62 local _,down=wings() check('the wings beat down with a heavy blow',down<h-15,down..' '..h)
  end
  -- A pose that stays: a person who kneels or sits is low. In the air, the legs come together.
  for _,name in ipairs{'kneel','sit'} do
    for _,q in ipairs{people[1],people[5],people[6],people[8]} do
      local look,e=q[2],{x=0,y=0,fx=1,fy=0,def={time=1}}
      draw(look,motion.update(e,look,0).pose,0) local _,_,high=at(HEAD,0)
      e.hold=name for i=1,40 do motion.update(e,look,i/30) end
      local p=e.figure.pose draw(look,p,0) local _,_,low=at(HEAD,0)
      check(q[1]..' stays in '..name,p.act==name and p.u==1 and p.k==1 and low<high-4,high-low)
    end
  end
  do
    local look,e=people[1][2],{x=0,y=0,fx=1,fy=0,def={time=1},poseId='leap',poseT=1.5,pose=1.5,poseAt=.9}
    local wide={}
    motion.update(e,look,0)
    for i=1,45 do e.pose=e.pose-1/30 e.hop=i>10 and i<27 and 20 or nil local p=motion.update(e,look,i/30).pose draw(look,p,0) local a,_,u=at(FOOT,0) local b,_,v=at(FOOT+1,0) wide[i]={math.abs(a-b),math.min(u,v),p.hop} end
    check('the legs in the air',wide[20][3]==1 and wide[20][1]<4 and wide[20][2]>4 and wide[30][3]==0 and wide[30][1]>5,table.concat(wide[20],' ')..' | '..table.concat(wide[30],' '))
  end
  -- The hero changes the form of the blow. The time of the contact stays the same, and the streak starts at the blade.
  for id,want in pairs{broadsword={1,2,3,1},mace={1,2,3,1},axe={1,2,3,1},dagger={1,2,3,1},greataxe={1,2,1},warhammer={1,2,1},staff={1,2,1},spear={1,2,1},longbow={1,1},none={1,2,3,1}} do
    new() strong() clean()
    h.gear={weapon=id~='none' and G.item(id,1) or nil} G.recalc() G.give('arrow',9)
    local look,now=hero.look(h),0
    check('the length of '..id..' for the streak',(look.o.tip~=nil)==(id~='none' and id~='longbow'))
    local shown={}
    for i,form in ipairs(want) do
      h.stam=h.maxStam
      G.attack() check('form '..i..' of '..id,h.form==form and h.swingAt==h.swingT*motion.contact,h.form)
      motion.update(h,look,now)
      local best=0
      while h.swingT do
        G.update(1/60,0,0) now=now+1/60
        local p=motion.update(h,look,now).pose
        if p.wind+p.hit+p.follow>0 then check('the pose has the form',p.form==form) end
        if p.wind>best then best=p.wind draw(look,p,.7) shown[i]=outline(look) end
        if p.trail>0 and look.o.tip then
          -- A spear and a dagger go straight forward in the first form, so they need no streak.
          draw(look,p,.7)
          local straight=form==1 and (id=='spear' or id=='dagger')
          local a,b,c=at(TRAIL+4,0) local d,e,f=at(TRAIL+5,0) local x,y,z=at(TOOL,look.o.tip)
          local far=math.min(gap(TRAIL,0,TOOL,look.o.tip),math.sqrt(((a+d)/2-x)^2+((b+e)/2-y)^2+((c+f)/2-z)^2))
          check('the streak of '..id..' '..form,straight or rig.Z[TRAIL]>0 and far<2,far)
        end
      end
    end
    for i=2,#want-1 do for j=1,i-1 do check('the rise of the forms of '..id,want[i]==want[j] or way(shown[i],shown[j])>6,way(shown[i],shown[j])) end end
    run(2) h.stam=h.maxStam G.attack() check('a pause starts with the first form of '..id,h.form==1)
    -- The large movements leave a streak too, and a throw does not.
    if look.o.tip then
      for _,act in ipairs{'heavy','sweep','leap','throw'} do
        local t=times[act]
        local e={x=0,y=0,fx=1,fy=0,hero=true,def={time=1},poseId=act,poseT=t[1],pose=t[1],poseAt=t[2]}
        local seen=0
        motion.update(e,look,0)
        for i=1,math.floor(t[1]*60) do
          e.pose=math.max(0,e.pose-1/60)
          local p=motion.update(e,look,i/60).pose
          if p.trail>0 and p.k==1 then draw(look,p,.7) if rig.Z[TRAIL]>0 then seen=seen+1 check('the streak of '..act..' with '..id,gap(TRAIL,0,TOOL,look.o.tip)<2,gap(TRAIL,0,TOOL,look.o.tip)) end end
        end
        check('streak in '..act..' with '..id,act=='throw' and seen==0 or act~='throw' and seen>5)
      end
    end
  end
  -- The weapon of a pack can have a new kind. Its blows change too.
  do
    local o,p,shown={weapon='mace'},rest(),{}
    local look=models.look('human',o) o.weapon='flail'
    for form=1,3 do p.wind,p.form=1,form draw(look,p,.7) shown[form]=outline(look) end
    check('the forms of a new kind of weapon',way(shown[1],shown[2])>6 and way(shown[1],shown[3])>4 and way(shown[2],shown[3])>6,way(shown[1],shown[2])..' '..way(shown[1],shown[3])..' '..way(shown[2],shown[3]))
  end
  -- Play a movement in 60 pictures for each second. see gets the time and the pose of each one.
  local function play(look,e,seconds,see)
    e.x,e.y,e.fx,e.fy=e.x or 0,0,1,0 e.def=e.def or {time=1}
    for i=1,math.floor(seconds*60+.5) do
      for _,q in ipairs{'pose','wind','swingT','swingAt'} do if e[q] then e[q]=e[q]-1/60 end end
      if e.pose and e.pose<0 then e.pose=0 end
      if e.wind and e.wind<=0 then e.wind=nil end
      e.clock=(e.clock or 0)+1/60
      local p=motion.update(e,look,e.clock).pose
      draw(look,p,.7) see(i/60,p)
    end
  end
  local function act(e,id,time,blow) e.poseId,e.poseT,e.pose,e.poseAt=id,time,time,blow end
  -- A stone and a spear stay in the hand until the blow, and the next spear is there at the end.
  local ROCK=142
  local function size(n) n=n*12 return math.sqrt((N[n]^2+N[n+4]^2+N[n+8]^2)/(N[0]^2+N[4]^2+N[8]^2)) end
  for _,at_ in ipairs{.3,.6,1} do
    local e,big={},0
    act(e,'throw',at_+.5,at_)
    play(people[1][2],e,at_+.5,function(t,p)
      if t>.12 and t<at_-.03 then big=math.max(big,size(ROCK)) check('the stone keeps its size',rig.Z[ROCK]==1 and size(ROCK)>big*.99 and big>1.5,size(ROCK)) end
      if t>at_+.05 then check('the stone is gone',rig.Z[ROCK]==0 or size(ROCK)<.1) end
    end)
    e={} act(e,'throw',at_+.5,at_)
    play(gear{weapon='spear'},e,at_+.5,function(t,p)
      if t<at_-.03 then check('the spear is in the hand',rig.Z[TOOL]>.99,rig.Z[TOOL]) elseif t>at_+.04 and t<at_+.25 then check('the spear is gone',rig.Z[TOOL]<.1,t..' '..rig.Z[TOOL]) end
    end)
    check('the next spear',rig.Z[TOOL]>.9,rig.Z[TOOL])
  end
  -- The mouth, the stone and the flask show only in their movements. The ettin has two mouths.
  for name,most in pairs{farmer={roar=1,throw=3,drink=2},orc={roar=1,throw=3,drink=2},skeleton={roar=1,throw=3,drink=2},ettin={roar=2}} do
    local look=G.look(name)
    local _,still=draw(look,rest(),.7)
    check('the shapes of '..name,still<=look.shapes,still)
    for id,extra in pairs(most) do
      local e,n={},0 act(e,id,1.2,id=='throw' and .7 or nil)
      play(look,e,1,function(_,p) n=math.max(n,(select(2,draw(look,p,.7)))) end)
      check(name..' shows more in a '..id,n==still+extra,n-still)
    end
  end
  -- A sweep without a weapon reaches far to both sides.
  for _,q in ipairs{people[5],people[6]} do
    local e,right,left={},0,0 act(e,'sweep',1.2,.7)
    play(q[2],e,1.2,function() local _,a=at(HAND+1,0) local _,b=at(HAND,0) right,left=math.max(right,-a),math.max(left,b) end)
    check('the empty hands of '..q[1],right>11 and left>11,right..' '..left)
  end
  -- One movement passes into the next one without a jump, also over a light swing and when it starts again.
  do
    local orc,sword=people[1][2],gear{weapon='broadsword'}
    local function smooth(name,look,e,first,change,most)
      local last,far,low,from=nil,0,99,nil
      local function see()
        local a={at(HEAD,0)}
        if last then far=math.max(far,math.sqrt((a[1]-last[1])^2+(a[2]-last[2])^2+(a[3]-last[3])^2)) end
        last,low=a,math.min(low,a[3])
      end
      play(look,e,first,see) from=last[3] change(e) far,low=0,99 play(look,e,.3,see)
      check(name,far<most,far)
      return from-low
    end
    smooth('from a swing to a heavy blow',orc,{def={time=1.2},wind=1.2*motion.wind},.4,function(e) act(e,'heavy',1.3,.8) end,6)
    local down=smooth('a heavy blow after a light blow',sword,{hero=true,swingT=.7,swingAt=.7*motion.contact,form=1},.2,function(e) act(e,'heavy',1.3) end,4)
    check('a heavy blow starts with the rise',down<1,down)
    smooth('a heavy blow after one without a moment',orc,{poseId='heavy',poseT=1.3,pose=1.3},.9,function(e) act(e,'heavy',1.3,.8) end,6)
    smooth('a roar that starts again',orc,{poseId='roar',poseT=1.1,pose=1.1},.6,function(e) act(e,'roar',1.1) end,4)
    smooth('a person who sits down again',sword,{hero=true,poseId='sit',poseT=2,pose=2},.9,function(e) act(e,'sit',2) end,4)
    -- A new action shows as soon as the last blow has landed.
    local e={hero=true,swingT=.8,swingAt=.8*motion.contact,form=2}
    play(sword,e,.3,function() end) act(e,'sweep',1.2,.7) play(sword,e,.4,function() end)
    check('the rise of a movement after a blow',e.figure.pose.wind>.9 and e.figure.pose.form==1 and e.figure.pose.k==1,e.figure.pose.wind)
  end
end
-- A hard hit throws the body back for a moment, but not twice in 1.2 seconds.
do
  local pure={pure=true}
  local function foe(id) clean() local m=G.spawn(id,h.x+1.5,h.y,{target=h}) m.max,m.hp,m.cool,m.think,m.met,m.pose=1000,1000,1e9,1e9,true,0 return m end
  new() strong()
  local m=foe('orc')
  G.hurt(m,130,h,pure) check('a light hit does not flinch',m.pose==0 and not m.firm)
  m.wind=.3 G.hurt(m,140,h,pure) check('a hard hit flinches',m.poseId=='flinch' and m.pose==.3 and not m.wind)
  local a for i=0,5 do a=motion.update(m,m.look,i/30) end check('the flinch shows',a.pose.act=='flinch' and a.pose.k>.9)
  run(.4) check('the flinch ends',m.pose==0)
  m.wind=.3 G.hurt(m,300,h,pure) check('no second flinch',m.pose==0 and m.wind==.3) m.wind=nil
  run(.7) G.hurt(m,150,h,pure) check('no flinch before 1.2 seconds',m.pose==0) run(.2) m.hp=1000 G.hurt(m,150,h,pure) check('a flinch after 1.2 seconds',m.pose==.3)
  run(1.3) m.hp=1000 G.hurt(m,5,h,{pure=true,crit=true}) check('a critical hit flinches',m.pose==.3)
  run(1.3) m.hp=1000 G.hurt(m,300,h,{pure=true,quiet=true}) G.hurt(m,300,nil,pure) check('no flinch without a blow',m.pose==0)
  G.act(m,'heavy',1.3,.8) G.hurt(m,300,h,pure) check('a deed goes on',m.poseId=='heavy' and m.pose==1.3)
  m=foe('orc') m.hp=100 G.hurt(m,300,h,pure) check('the dead do not flinch',m.dead and m.pose==0)
  for _,id in ipairs{'the_stag','ettin','dragon'} do m=foe(id) m.wind=.2 G.hurt(m,400,h,{pure=true,crit=true}) check(id..' stands firm',m.pose==0 and m.wind==.2) end
  m=foe('ogre') G.hurt(m,200,h,pure) check('an ogre flinches',m.pose==.3)
  -- The hero flinches too, but he keeps his blow, his spell and his steps.
  new() strong() m=foe('orc') m.x=h.x+1.2 h.fx,h.fy=1,0
  G.attack() run(.05) G.hurt(h,h.max*.2,m,pure)
  local x,left=h.x,m.hp
  check('the hero flinches',h.pose==.3 and h.poseId=='flinch' and h.swingT)
  run(.35,0,1) check('the blow of the hero lands',m.hp<left) run(.5) local y=h.y run(.3,0,1) check('the hero walks on',h.y>y+.5)
  G.hurt(h,h.max*.2,m,pure) check('no second flinch of the hero',h.pose==0)
  run(1) h.hp=h.max G.act(h,'heavy',1.3,.8) G.hurt(h,h.max*.2,m,pure) check('a deed of the hero goes on',h.poseId=='heavy')
end
-- A large creature can roar when it sees the hero for the first time. A lord always does.
do
  new() strong()
  local function meet(id)
    clean() local m=G.spawn(id,h.x+3,h.y) m.think,m.target,m.cool,m.ability=0,nil,1e9,1e9 h.hp=h.max
    G.updateMob(m,1/30) return m
  end
  local roars=0
  for _=1,300 do local m=meet('ogre') check('an ogre sees the hero',m.target==h and m.met) if m.pose>0 then roars=roars+1 check('it roars',m.poseId=='roar' and m.pose>1 and m.fx<-.9) end end
  check('one large creature in three roars',roars>75 and roars<135,roars)
  for _,l in ipairs(X.lords) do check(l.name..' roars',meet(l.id).poseId=='roar') end
  for _=1,30 do check('a small creature does not roar',meet('orc').pose==0) end
  local m=meet('the_stag') local x,y=m.x,m.y
  for _=1,30 do G.updateMob(m,1/30) end check('it stands still',m.x==x and m.y==y and m.pose>0)
  for _=1,20 do G.updateMob(m,1/30) end check('then it comes',m.pose==0 and m.x<x)
  m.target,m.think=nil,0 G.updateMob(m,1/30) check('it roars only once',m.target==h and m.pose==0)
  -- An arrow can come first. Then the lord roars as soon as it turns to the hero.
  clean() m=G.spawn('the_stag',h.x+3,h.y) m.cool,m.ability=1e9,1e9 G.hurt(m,20,h,{pure=true}) check('an arrow names the hero',m.target==h and not m.met and not m.pose)
  m.think=0 G.updateMob(m,1/30) check('a lord roars after the first hit',m.poseId=='roar' and m.pose>1)
end
-- Other moments with a movement: a drink, a prayer and the fall of a lord.
do
  new() strong() clean()
  h.hp=h.max*.4 h.potionT=0 local potion for id,d in pairs(X.items) do if d.potion=='heal' then potion=id end end
  G.give(potion,1) for _,it in ipairs(h.pack) do if it.id==potion then M.use(it) break end end check('the hero drinks',h.poseId=='drink' and h.pose>1)
  run(2) h.prayed=nil M.do_.altar() check('the hero kneels',h.poseId=='kneel' and h.pose>1) run(.3) check('he prays on',h.pose>1) run(.1,1,0) check('a step ends the prayer',h.pose==0)
  local m=G.spawn('the_stag',h.x+1.2,h.y) m.hp,m.cool=5,1e9 h.fx,h.fy=1,0
  G.attack() while not m.dead do run(1/30) end check('the blow comes first',h.cheer and h.pose==0) run(.4) check('the hero cheers',not h.cheer and h.poseId=='cheer' and h.pose>1)
  -- The shade of the hero does not go on with a movement.
  G.act(h,'drink',1.1) h.cheer=true G.die() check('death ends a movement',h.shade and h.pose==0 and not h.cheer) G.revive(1)
  G.fade=0 clean()
end
-- Small movements at rest. They need few pictures, and nobody makes them in a fight or on the way. A rider only looks around.
do
  local function rest_(look,e,seconds)
    e.x,e.y,e.fx,e.fy,e.def=0,0,1,0,{time=1}
    local seen,pictures,key,exact={},0,nil,0
    for i=0,seconds*60 do
      if e.go then e.x=e.x+e.go/60 end
      local a=motion.update(e,look,i/60)
      if a.pose.act then seen[a.pose.act]=true end
      if a.key~=key then pictures,key=pictures+1,a.key if key<0 then exact=exact+1 end end
    end
    return seen,pictures/seconds,exact
  end
  local seen,rate=rest_(G.look('farmer'),{},120) check('a farmer at rest',seen.look and seen.shift and seen.scratch and seen.fold and rate<8,rate)
  seen=rest_(G.look('skeleton'),{},90) check('a skeleton at rest',seen.look and seen.shift and not seen.fold)
  seen=rest_(G.look('orc'),{target=h},60) check('no rest in a fight',not next(seen))
  seen=rest_(G.look('farmer'),{go=1.5},60) check('no rest on the way',not next(seen))
  -- The flames of a burning sword need about 15 pictures in one second.
  new() strong() local exact
  seen,rate,exact=rest_(hero.look(h),{hero=true},120) check('the hero at rest with a burning sword',exact==0 and rate>12 and rate<18,rate)
  h.gear.weapon.mat,h.dirty='iron',true
  seen,rate,exact=rest_(hero.look(h),{hero=true},120) check('the hero at rest',seen.look and seen.fold and exact==0 and rate<8,rate)
  h.mount,h.dirty=1,true seen,rate,exact=rest_(hero.look(h),{hero=true},60) check('a rider only looks around',seen.look and not (seen.shift or seen.scratch or seen.fold) and exact==0 and rate<10,rate)
end

-- Creatures that crawl, jump and fly.
do
  local Rig=models.kit.Rig
  local names={'spider','widow','scorpion','snake','sand_snake','sea_serpent','slime','slime_small','ember_slime','bat','hawk','hen','wisp'}
  local every={}
  for _,name in ipairs(names) do every[#every+1]={name,G.look(name)} end
  -- Later creatures use options that no look has today.
  for _,t in ipairs{
    {'crone','spider',{c=0x4a4450,sign='skull',hair=0x8a8090,fur=0x9a90a0,spikes=0x9a90a0,brood=0x8a5a6a,long=1.15,k=2.2}},
    {'beetle','spider',{claws=true,shell=0x4a7a3a,c=0x3a5a30,k=.9}},{'queen','spider',{sting=true,c=0x5a2a30,brood=0xc8a088,k=1.8}},
    {'rattler','serpent',{c=0x9a8a5a,band=0x5a4a3a,rattle=0xe8dcc0}},{'gull','bird',{c=0xf4f6fa,arm=6,hand=9.6,neck=2,k=.8}},
    {'owl','bird',{c=0x9a7a58,hook=true,crest=0x7a5c40,ruff=0xe8dcc8,fly=14}}
  } do every[#every+1]={t[1],models.look(t[2],t[3])} end
  local a,b=ffi.new('tk_shape[?]',512),ffi.new('tk_shape[?]',512)
  local function trace(look,angle,p,out) ffi.fill(out,ffi.sizeof(out)) return models.trace(look,angle,p,out,0) end
  local function pose(q) local p=rest() p.step,p.time,p.u,p.k,p.air,p.glide,p.bank,p.turn=.3,.4,0,0,0,0,0,0 for k,v in pairs(q or {}) do p[k]=v end return p end
  -- The largest difference between two pictures, in pixels.
  local function apart(n,m)
    if n~=m then return 1e9 end
    local x,y,size,most=ffi.cast('float*',a),ffi.cast('float*',b),ffi.sizeof('tk_shape')/4,0
    for i=0,n-1 do for j=i*size,i*size+11 do most=math.max(most,math.abs(x[j]-y[j])) end end
    return most
  end
  -- A picture has 1024 by 512 pixels, and its depth has a limit too.
  local function fits(look,n)
    local x0,y0,x1,y1=Rig.bounds()
    local deep=0
    for i=0,n-1 do if a[i].a<32 then deep=math.max(deep,math.abs(a[i].az),math.abs(a[i].bz)) end end
    return n>0 and n<=look.shapes and x1-x0<=1020 and y1-y0<=508 and deep<=250
  end
  local moments={{.2,1,0,0},{.45,0,1,0},{.7,0,0,1},{.5,0,0,0},{1,0,0,0}}
  for _,q in ipairs(every) do
    local name,look=q[1],q[2]
    local plan=models[look.model]
    check('movements of '..name,#plan.acts>=5 and #plan.acts<=20 and look.acts.flinch and look.acts.heavy and look.acts.roar)
    for _,row in ipairs(look.idle) do check('small movement of '..name,look.acts[row[1]] and row[2]>1 and row[2]<4) end
    for _,act in ipairs(plan.acts) do
      local moved=0
      for i=0,7 do
        local angle=i*math.pi/4
        for _,t in ipairs(moments) do
          local n=trace(look,angle,pose{act=act,u=t[1],k=1,wind=t[2],hit=t[3],follow=t[4]},a)
          check(('%s of %s fits a picture'):format(act,name),fits(look,n))
          moved=math.max(moved,apart(n,trace(look,angle,pose(),b)))
        end
        -- A movement starts and ends in the normal pose, also when another one breaks it off. Only the bubbles of a slime rise on.
        for _,u in ipairs{0,.4,1} do if u~=.4 or act~='bubble' then
          check(('%s of %s starts and ends in the normal pose'):format(act,name),apart(trace(look,angle,pose{act=act,u=u},a),trace(look,angle,pose(),b))<.01)
        end end
      end
      check(('%s of %s shows'):format(act,name),moved>1.5)
    end
  end
  -- A creature in groups has at most 90 shapes, a strong one 140 and a boss spider 160.
  local most={spider=70,widow=140,sea_serpent=140,queen=140,crone=160}
  for _,q in ipairs(every) do check('shapes of '..q[1],q[2].shapes<=(most[q[1]] or 90),q[2].shapes) end

  -- The place of a node on the axes of the ground, in pixels: to the front and to the left hand of a figure with the angle 0.
  local CE,SE=math.cos(math.rad(30)),math.sin(math.rad(30))
  local function place(n) local m=Rig.N+n*12 return (SE*m[7]+CE*m[11])/2,m[3]/2,(SE*m[11]-CE*m[7])/2 end
  local function creature(name,look) return {x=300,y=300,z=0,fx=1,fy=0,look=look or G.look(name),def=X.creatures[name] or {time=1}} end
  -- A foot that touches the ground stays on its point. Return the longest way of a foot and the number of pictures with a foot down.
  local from,stood,slid={},0,0
  local function stand(n,x,y,down)
    if not down then from[n]=nil
    elseif not from[n] then from[n]={x,y}
    else stood,slid=stood+1,math.max(slid,math.abs(x-from[n][1]),math.abs(y-from[n][2])) end
  end
  -- The first node of the feet, the number of feet and the height at which a foot stands.
  for _,f in ipairs{{40,8,.1,'spider'},{40,8,.1,'widow'},{40,8,.1,'scorpion'},{30,2,.35,'hen'}} do for _,fps in ipairs{30,60} do
    local name=f[4]
    for _,speed in ipairs{1.1,X.creatures[name].speed} do
      local e=creature(name)
      from,stood,slid={},0,0
      for i=1,fps*3 do
        e.x=e.x+speed/fps
        local s=motion.update(e,e.look,i/fps,48)
        if i>fps then
          models.trace(e.look,0,s.pose,a,0)
          for n=0,f[2]-1 do local x,y,z=place(f[1]+n) stand(n,x+(e.x-300)*motion.TILE,y,z<f[3]*e.look.size+.02) end
        end
      end
      check(('the feet of %s do not slide'):format(name),stood>fps and slid<.8,slid)
    end
    -- A body with many legs steps around while it turns.
    if f[2]==8 then for side=-1,1,2 do
      local e=creature(name)
      local steps,turn,last=0,0,0
      from,stood,slid={},0,0
      for i=1,fps*2 do
        local g=i/fps*1.6*side
        e.fx,e.fy=math.cos(g),math.sin(g)
        local s=motion.update(e,e.look,i/fps,48)
        if math.abs(s.step-last)>.5 then steps=steps+1 end last=s.step
        if i>fps/2 then
          turn=turn+s.pose.turn*side/fps/1.5
          models.trace(e.look,0,s.pose,a,0)
          local c,q=math.cos(s.heading),math.sin(s.heading)
          for n=0,7 do local x,y,z=place(f[1]+n) stand(n,x*c+y*q,y*c-x*q,z<.12*e.look.size) end
        end
      end
      check(('%s steps around'):format(name),steps>=3 and turn>.95 and stood>fps*3 and slid<.8,slid)
    end end
  end end
  -- The body of a snake lies in the track of its head, and its tail turns later.
  for _,name in ipairs{'snake','sand_snake'} do
    local e=creature(name)
    local track,off,met={},0,0
    for i=1,240 do
      e.x=e.x+2/60
      local s=motion.update(e,e.look,i/60,48)
      if i>60 then
        models.trace(e.look,0,s.pose,a,0)
        for n=8,22 do
          local x,y=place(n)
          local at=math.floor((x+(e.x-300)*motion.TILE)*2+.5)
          if track[at] then met,off=met+1,math.max(off,math.abs(y-track[at])) else track[at]=y end
        end
      end
    end
    check(('%s follows its head'):format(name),met>1000 and off<.9,off)
    e.fx,e.fy=0,1 for i=241,250 do motion.update(e,e.look,i/60,48) end check(('the tail of %s turns later'):format(name),e.figure.pose.turn>.2)
    for i=251,600 do motion.update(e,e.look,i/60,48) end check(('%s lies straight again'):format(name),e.figure.pose.turn==0)
  end
  -- Wings always beat. A hawk also soars, and it comes down to the ground when it perches.
  for _,want in ipairs{{40,0,'bat'},{8,1,'hawk'}} do
    local name=want[3]
    local e=creature(name)
    local beats,glide,last,jump,clock=0,0,0,0
    local function go(from,to,v)
      for i=from,to do
        e.x=e.x+v/60
        local s=motion.update(e,e.look,i/60,48)
        if s.step<last-.5 then beats=beats+1 end
        last,glide=s.step,math.max(glide,s.pose.glide)
        if e.hold then jump=math.max(jump,math.abs(s.pose.time-(clock or s.pose.time))) clock=s.pose.act and s.pose.time end
      end
    end
    go(1,60,0) check(name..' beats its wings at rest',beats>0) go(61,660,3) check(name..' flies',beats>want[1] and glide==want[2])
    e.hold='perch' go(661,720,0) local still=e.figure.step go(721,750,0) check(name..' folds its wings',e.figure.step==still and e.figure.pose.act=='perch')
    check(name..' comes to rest without a jump',jump<=.125,jump)
    models.trace(e.look,0,e.figure.pose,a,0)
    if name=='hawk' then check('the hawk stands on the ground',math.abs(X.creatures.hawk.fly+select(3,place(30)))<.6) end
    e.hold=nil beats=0 go(751,840,0) check(name..' takes off again',beats>0 and not e.figure.pose.act)
  end
  -- Two moments with the same key show the same picture, so they have the same pose. Each creature also moves a little at rest.
  local fields={'step','pace','run','wind','hit','follow','time','fall','low','act','u','k','air','glide','bank','turn'}
  local seed
  local function dice() seed=(seed*16807)%2147483647 return seed/2147483647 end
  local met,text=0,{}
  for i,q in ipairs(every) do
    local name,look=q[1],q[2]
    local e=creature(name,look)
    local seen,v,g,spin,now,small={},0,0,0,0,false
    seed=i*7919
    for _=1,1200 do now=now+1/60 small=small or motion.update(e,look,now,48).pose.act end check(name..' moves at rest',small)
    local function go(n)
      for _=1,n do
        now,g=now+1/60,g+spin/60
        e.fx,e.fy=math.cos(g),math.sin(g) e.x,e.y=e.x+e.fx*v/60,e.y+e.fy*v/60
        e.pose=math.max(0,(e.pose or 0)-1/60) if e.wind then e.wind=e.wind>1/60 and e.wind-1/60 or nil end
        local s=motion.update(e,look,now,48)
        local key=s.key check('the key of a picture is exact',key%1==0 and key<2^53)
        -- A key below 0 belongs to a picture that shows only once.
        if key>0 then
          text[1]=s.angle for j,f in ipairs(fields) do text[j+1]=tostring(s.pose[f]) end
          local t=table.concat(text,' ')
          if seen[key] then met=met+1 check('one key shows one pose of '..name,seen[key]==t,t) end seen[key]=t
        end
      end
    end
    -- Each movement as a pose that stays, without a blow and with one, on the ground and in the air. One pose stays until the slow
    -- clock is round.
    for _,air in ipairs{0,40} do for _,act in ipairs(look.acts) do
      local long=act=='roar'
      e.hold,e.air=act,air>0 and air or nil go(long and 660 or 90) e.hold=nil go(30)
      for n=1,long and 6 or 2 do G.act(e,act,1,n%2==0 and .6 or nil) go(80) end
    end end
    -- Then a mixture of everything.
    for _=1,40 do
      v,spin=dice()<.4 and 0 or dice()*5,dice()<.5 and 0 or dice()*6-3
      if dice()<.5 then G.act(e,look.acts[1+math.floor(dice()*#look.acts)],.4+dice(),dice()<.5 and .3 or nil) end
      e.hold=dice()<.2 and look.acts[1+math.floor(dice()*#look.acts)] or nil
      if dice()<.2 then e.wind=e.def.time*motion.wind end
      e.air=dice()<.2 and 40 or nil e.glide,e.bank=dice()<.5 and 1 or 0,math.floor(dice()*3)-1
      go(40)
    end
  end
  check('the same picture comes again',met>1000)

  -- No part of a body jumps. The largest way of a node between two pictures, in pixels. A node without a size is out of sight,
  -- and the foam of a snake that swims has no fixed place.
  local before,now={},{}
  local function nodes(look,p,t)
    models.trace(look,.6,p,a,0)
    for i=0,191 do
      local m,z=Rig.N+i*12,Rig.Z[i]
      t[i*3+1],t[i*3+2],t[i*3+3]=m[3]/2,m[7]/2,look.o.swim and i>34 and i<43 and 0 or z
    end
  end
  local function way(s,t)
    local most,at=0,0
    for i=1,576,3 do if s[i+2]>.2 and t[i+2]>.2 then
      local d=math.max(math.abs(s[i]-t[i]),math.abs(s[i+1]-t[i+1]))
      if d>most then most,at=d,(i-1)/3 end
    end end
    return most,at
  end
  for _,q in ipairs(every) do
    local name,look=q[1],q[2]
    local size=look.size
    -- The step and the slow clock start again at 0. A wing beat, a hop and a flame have no seam there.
    for _,pace in ipairs{0,.5,1} do for _,f in ipairs{{'step',1},{'time',4}} do
      nodes(look,pose{pace=pace,[f[1]]=f[2]-1e-5},before) nodes(look,pose{pace=pace,[f[1]]=0},now)
      check(('the %s of %s has no seam'):format(f[1],name),way(before,now)<.1,way(before,now))
    end end
    for _,act in ipairs(look.acts) do
      -- A movement can start while a bite is on its way back, and the rules can stop it at any time. The bubbles of a slime rise on.
      for _,w in ipairs(act=='bubble' and {} or {{1,0,0},{.4,.6,0},{0,.3,.7},{0,0,.4}}) do
        local n=trace(look,1,pose{act=act,u=.3,wind=w[1],hit=w[2],follow=w[3]},a)
        check(('%s of %s takes the blow over without a jump'):format(act,name),apart(n,trace(look,1,pose{wind=w[1],hit=w[2],follow=w[3]},b))<.01)
      end
      -- A creature dies in a pose that stays. At its end, it lies like each other one.
      local worst,most=0,0
      for i=0,120 do
        local t=i/240
        nodes(look,pose{act=act,u=1,k=math.max(0,1-8*t),fall=t<.38 and (t/.38)^1.8 or 1},now)
        if i>0 then most=way(before,now) worst=math.max(worst,most) end
        before,now=now,before
      end
      check(('%s dies in %s without a jump'):format(name,act),worst<(act=='dive' and 4 or 2.2)*size,worst)
    end
    -- The neck of a snake comes down and the wings of a flier beat on when it starts to move.
    if look.bend or look.floats then
      local e,worst=creature(name,look),0
      for i=1,480 do
        if i>240 then e.x=e.x+3/240 end
        local s=motion.update(e,look,i/240,48)
        s.pose.step,s.pose.pace=s.step,s.pace
        nodes(look,s.pose,now) if i>1 then worst=math.max(worst,(way(before,now))) end
        before,now=now,before
      end
      check(name..' starts without a jump',worst<2.2*size,worst)
    end
  end
  -- A body that lands goes down in one movement. It does not press itself down in the air and rise again on the ground.
  for name,node in pairs{slime=2,spider=1,scorpion=1} do
    local look,rise,last=G.look(name),0,99
    for i=0,24 do
      trace(look,0,pose{act='leap',u=.5,k=1,wind=1-i/24,hit=i/24},a)
      local z=select(3,place(node)) rise,last=math.max(rise,z-last),z
    end
    check(name..' lands in one movement',rise<.01,rise)
  end
  -- In the middle of a dive, a snake is out of sight. Its head becomes small in the hole and large again on the way out.
  -- A sea serpent also dips its head into the water on the way back to its place.
  for _,name in ipairs{'snake','sand_snake','sea_serpent'} do for _,pace in ipairs{0,1} do
    local look,turns,most,last=G.look(name),0,0,1
    for i=0,480 do
      local u=i/480
      local p=pose{act='dive',u=math.min(u,.9999),k=1,pace=pace}
      trace(look,0,p,a)
      local size=Rig.Z[1]
      if (size>0)~=(last>0) then turns=turns+1 end most,last=math.max(most,math.abs(size-last)),size
      local seen=size for n=8,32 do seen=seen+Rig.Z[n] end
      -- Its shadow goes with it. A dark shape below the water stays.
      check(name..' is below the ground',u<.43 or u>.57 or seen==0 and p.under==(look.o.swim and 0 or 1),seen)
    end
    check(('the head of %s goes in and comes out'):format(name),(turns==2 or look.o.swim) and last==1 and most<.6,turns..' '..most)
  end end
  -- A creature in the ground can change its body, and a rider can leave a mount that dives. The next body has its full shadow.
  do
    local p=pose{act='dive',u=1,k=1}
    trace(G.look'snake',0,p,a) check('a snake in the ground has no shadow',p.under==1,p.under)
    p.act=nil trace(G.look'wolf',0,p,a) check('the shadow comes back with another body',p.under==0,p.under)
  end
  -- A flier beats its wings in each pose but perch. The clock of a pose runs on until the pose is gone, also when the creature moves.
  for _,q in ipairs{{'wisp','raise'},{'bat','screech'},{'snake','spit'}} do for _,v in ipairs{0,3} do
    local e,jump,last=creature(q[1]),0,nil
    for i=1,240 do
      e.hold=i<120 and q[2] or nil if i>=90 then e.x=e.x+v/60 end
      local step=e.figure and e.figure.step
      local s=motion.update(e,e.look,i/60,48)
      if s.pose.act then
        check(q[1]..' beats on',s.step~=step or q[1]=='snake')
        -- The clock starts again at 0 after 4 cycles.
        local d=last and math.abs(s.pose.time-last) or 0 jump=math.max(jump,math.min(d,4-d))
      end
      last=s.pose.act and s.pose.time
    end
    check(('the clock of %s runs to the end of %s'):format(q[1],q[2]),jump>0 and jump<=.125,jump)
  end end
  do
    -- The clock also runs on when a creature starts a movement on its way.
    local e,jump,last=creature('slime'),0,nil
    for i=1,180 do
      if i==60 then G.act(e,'roar',1) end
      e.x,e.pose=e.x+2/60,math.max(0,(e.pose or 0)-1/60)
      local t=motion.update(e,e.look,i/60,48).pose.time
      local d=last and math.abs(t-last) or 0 jump,last=math.max(jump,math.min(d,4-d)),t
    end
    check('the clock of a slime runs on in a movement',jump>0 and jump<=.125,jump)
  end
  -- Each body can carry a rider in each movement. The rider keeps his spell while the mount turns.
  for _,q in ipairs(every) do
    local name,plan=q[1],q[2].model
    local mount={model=plan} for k,v in pairs(q[2].o) do mount[k]=v end
    local pair=models.look('human',{coat=0x5a3a2a,skin=0xc89a70,mount=mount})
    local out=ffi.new('tk_shape[?]',pair.shapes+4)
    local seat=pair.mount.m.seat
    check('a seat on '..name,seat and #seat==4)
    for i=pair.acts.own+1,#pair.acts do
      local n=models.trace(pair,1,pose{act=pair.acts[i],u=.4,k=1},out,0)
      local x0,y0,x1,y1=Rig.bounds()
      check(('%s carries a rider in %s'):format(name,pair.acts[i]),n>pair.count/2 and x1-x0<=1020 and y1-y0<=508)
    end
    if pair.turn or pair.bend or pair.floats then
      local e=creature(name,pair)
      for i=1,60 do
        e.casting={t=1-i/60,total=1} e.fx,e.fy=math.cos(i/20),math.sin(i/20)
        motion.update(e,pair,i/60,48)
      end
      check('a rider on '..name..' casts his spell',e.figure.pose.cast>.9 and e.figure.pose.turn~=0 and e.figure.pose.turn*3%1==0)
    end
  end
end

-- Beasts.
new() strong() clean() h.skills.taming=100
local x,y=G.place(300,300) h.x,h.y=x,y
local horse=G.spawn('horse',x+1,y) M.do_.tame{mob=horse} run(20) check('tame',horse.pet and #h.pets==1)
G.ride(horse) check('mount',h.mount==1 and h.mountPet) run(1,1,0) G.ride() check('dismount',not h.mount)
local pet for _,m in ipairs(G.mobs) do if m.pet then pet=m end end check('mount returns',pet)
M.board(pet) check('stable',#h.stable==1 and #h.pets==0) run(.1) M.claim(1) check('claim',#h.pets==1)
G.ride() check('ride again',h.mount==1) G.die() check('the horse outlives its rider',not h.mount and not h.mountPet and #h.pets==1)
pet=nil for _,m in ipairs(G.mobs) do if m.pet and not m.dead then pet=m end end check('the horse waits beside the body',pet and G.dist(pet,h)<3) G.revive(1)
-- A save of an older version can hold the place of a mount without a rider.
G.ride() local old=M.parse(M.pack()) check('the save keeps the rider',old.hero.mount==1 and old.hero.mountIndex==1)
old.hero.mount=nil M.unpack(old) h=G.hero
pet=nil for _,m in ipairs(G.mobs) do if m.pet and not m.dead then pet=m end end check('an old save gives the horse back',pet and #h.pets==1 and not h.mount and not h.mountPet)
G.focus={kind='talk',mob=pet,x=pet.x,y=pet.y} M.release(pet) check('no command for a free beast',not G.focus and not pet.pet and #h.pets==0)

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
local kept,landOf=G.weather.kind,G.weather.land
M.unpack(s) h=G.hero
check('the weather in the save',G.weather.kind==kept and G.weather.land==landOf)
check('save',h.gold==gold and math.abs(h.skills.blades-skills)<.01 and #G.houses==1 and G.houses[1].store[1].n==3 and h.name=='Test "quote" \\ end' and h.gear.weapon.mat=='ember' and #G.boats==1)
run(3) check('second save',M.parse(M.pack()))
check('a broken save',not M.parse('return {') and not M.parse('') and not M.parse(nil) and not M.parse('return {version=9}') and not M.parse(text:sub(1,#text-40)))
check('a hostile save',not M.parse('return {version=1,hero=os.exit()}'))
-- A save of version 1, and saves with things that this game does not know.
do
  local function load(change)
    local s=assert(M.parse(text)) change(s,s.hero)
    clean() if G.houses[1] then World.raze(G.houses[1].build) end
    M.unpack(s) h=G.hero run(.5) check('the changed save packs again',M.parse(M.pack()))
    return G.log
  end
  local function told(log,word) for _,l in ipairs(log) do if l[1]:find(word,1,true) then return true end end end
  local log=load(function(s,q) s.version,q.bosses,q.champions,q.flags,s.sky=1 end)
  check('a save of version 1',h.gold==gold and #G.houses==1 and h.bosses and h.flags and h.champions==0 and not told(log,'does not know'))
  local n=#h.pack
  log=load(function(s,q)
    q.pack[#q.pack+1]={id='moon_blade',n=1} table.insert(q.pack,1,{id='old_horn',n=2}) q.pack[#q.pack+1]={id='dagger',n=1,mat='cheese',q=9,marks={flight=4,might=2}}
    q.gear.head={id='crown_of_air',n=1} q.gear.shield={id='longsword',n=1,mat='iron'} q.spells.moonfall=true q.spell='moonfall' q.quick='moon_tea'
    q.skills.juggling,q.mode.juggling,q.skills.blades=30,'raise','sharp' q.arches[99]=true q.towns[99]=true q.found[99]=true q.story=77
    q.pets={{mob='moon_cow',name='Moo'},{mob='horse',name='Horse'}} q.stable={{mob='moon_cow',name='Moo'}} q.mount,q.mountIndex=77,2
    q.bosses={moon_king={n=1,back=1e9},dragon='dead'} q.quests={{kind='hunt',mob='moon_cow',n=2,have=0,town=1,title='Hunt cows',gold=5},{kind='hunt',mob='wolf',n=2,have=0,town=1,title='Hunt wolves',gold=5}}
    s.houses[1].add[#s.houses[1].add+1]='moon_forge' s.houses[2]={plan='moon_hut',x=300,y=300,store={{id='ruby',n=5},{id='moon_blade',n=1}},add={}} s.houses[3]={plan=1,x=1e7,y=20,store={},add={}} s.boats[#s.boats+1]={x=1e8,y=5}
  end)
  check('unknown items go away',#h.pack==n+2 and h.pack[#h.pack].id=='longsword' and not h.gear.shield and not h.gear.head)
  local dagger=h.pack[#h.pack-1] check('an unknown metal and an unknown mark',dagger.id=='dagger' and dagger.mat=='iron' and dagger.q==2 and dagger.marks.might==2 and not dagger.marks.flight and #G.itemName(dagger)>0)
  check('unknown spells and skills',not h.spells.moonfall and h.spell=='spark' and h.quick=='bandage' and not h.skills.juggling and h.skills.blades==0)
  check('unknown places',not h.arches[99] and not h.towns[99] and not h.found[99] and h.story==4)
  check('unknown beasts',#h.pets==1 and h.pets[1].mob=='horse' and #h.stable==0 and not h.mount and #h.quests==1 and not h.bosses.dragon)
  check('unknown houses and boats',#G.houses==1 and #G.boats==1 and h.bank[#h.bank].id=='ruby' and h.bank[#h.bank].n==5 and h.bankGold>=X.houses[1].price)
  check('a line names what is gone',told(log,'This realm does not know') and told(log,'moon blade'))
  local horse for _,m in ipairs(G.mobs) do if m.pet then horse=m end end check('the horse waits beside the hero',horse and G.dist(horse,h)<4)
  for _,q in ipairs{{1,1},{P.pier[1],P.pier[2]+9},{-50,1e6},{D.W*2,30},{P.buildings[1].x0+.5,P.buildings[1].y0+.5}} do load(function(_,k) k.x,k.y,k.boat,k.shade=q[1],q[2],nil,nil end) check('a save in a wall or in the sea',World.clear(h.x,h.y,.26)) end
  load(function(s,q) for k in pairs(q) do if k~='x' and k~='y' then q[k]=nil end end s.houses,s.boats,s.clock,s.sky=nil,nil,nil,nil end)
  check('a save with a place only',h.hp>0 and #h.name>0 and h.skills.blades==0 and h.gold==0) G.travel(P.towns[1].x,P.towns[1].y+4) run(1)
  load(function(_,q) q.shade,q.hp=true,0 for i,it in ipairs{{id='waystone',n=1,place={name='Here'}},{id='waystone',n=1,place={name={},x=300,y=300}},{id='waystone',n=1,place={name='Far',x=1e9,y=2}},{id='dagger',n=1,mat='iron',maker={}}} do q.pack[i]=it end end)
  check('broken waystones and makers',not h.pack[1].place and type(h.pack[2].place.name)=='string' and not h.pack[3].place and type(h.pack[4].maker)=='string')
  check('a shade stays a shade',h.shade and h.hp==0,h.hp)
  for _,k in ipairs{'hp','pack','gear','base','skills','quests','pets','style','spells','bosses','gold','play'} do for _,v in ipairs{'broken',-4,true} do load(function(_,q) q[k]=v end) check('a save with a broken '..k,h.hp>0 and h.gold>=0) end end
  M.unpack(assert(M.parse(text))) h=G.hero
end
local house=G.houses[1]
local site=World.at(house.x,house.y)
local version=World.mapVersion
check('house on the map',World.build[site]==house.build and World.floor[site]>0)
local listed=0 for _,i in ipairs(World.changed) do if World.build[i]==house.build then listed=listed+1 end end
local b=P.buildings[house.build] check('the maps draw the house again',listed>=(b.x1-b.x0+1)*(b.y1-b.y0+1) or #World.changed==0)
World.load(worldData)
check('new realm clears the house',World.build[site]==0 and World.floor[site]==0 and World.mapVersion~=version)
finish()
