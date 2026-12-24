-- Test the rules of Norn without a window. Run from the repository root:
--   luajit scripts/test-thornkeep.lua           All parts. Each part is a process of its own, and 6 of them run at the same time.
--   luajit scripts/test-thornkeep.lua giants    One part: base, limits, a name in blocks below, or the name of a content pack with a test
--   TK_SEED=7 luajit scripts/test-thornkeep.lua giants    The same with other numbers of chance. A check must not fail with any seed.
package.path='games/thornkeep/?.lua;'..package.path
local part=...
local other=tonumber(os.getenv 'TK_SEED' or '')
if other then local seed=math.randomseed math.randomseed=function(n) seed((n or 0)+other*7919) end end
local packs=dofile('scripts/thornkeep/packs.lua')
-- The tests of the figures and the marks need the most time. Each one is a file in scripts/thornkeep/rules, and a part of its own.
local blocks={'worker','heroes','extreme','people','crawlers','dragons','arms','marks','moves','beasts','plates','pace','fair','cheats'}
if not part then
  -- A script that loads this file without the name of a part must not start all parts again in each part.
  assert(not os.getenv 'THORNKEEP_PART','A part of the rules test cannot start all parts. Give the name of a part.')
  local names={'limits','base'}
  for _,name in ipairs(blocks) do names[#names+1]=name end
  packs('test',nil,function(_,name)
    for _,other in ipairs(names) do assert(name~=other,'a pack cannot have the name of a part of the rules test: '..name) end
    names[#names+1]=name
  end)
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
-- Tell if a pose with this number of new bytes makes no table. A table has 64 bytes or more. When the compiler gives up on a loop, a
-- pose makes pointers of 24 bytes, so 3 of them are 72 bytes. No table with pointers has this size.
local function lean(bytes) return bytes<60 or math.abs(bytes-72)<4 end
local kit={lean=lean,G=G,M=M,X=X,D=D,P=P,World=World,check=check,run=run,new=new,strong=strong,clean=clean,limits={},dense={},hero=function() return h end}
-- The sea has no patrols and no monsters in the parts of the other packs, so a voyage there meets only the ships that its test made.
require('more.sails').empty=part~='sails'
if part~='base' then
  new()
  -- The part limits checks the speed of the handheld. A pack can set limits for its own looks and add to the densest scene.
  if part=='limits' then packs('limits',kit) dofile('scripts/thornkeep/limits.lua')(kit)
  else
    local block
    for _,name in ipairs(blocks) do block=block or name==part end
    if block then dofile('scripts/thornkeep/rules/figures.lua')(kit) dofile('scripts/thornkeep/rules/'..part..'.lua')(kit)
    else assert(packs('test',kit,nil,part),'no part with the name '..part) end
  end
  finish()
  os.exit(0)
end

-- Each scene of the speed test has a name of its own. The scene of a pack must not replace one of trial.lua.
do
  local home={}
  local files=io.popen("find games/thornkeep -name '*.lua'")
  for file in files:lines() do for line in io.lines(file) do
    local name=line:match("^%s*T%.scene%('([%w_]+)'")
    if name then check('one scene has the name '..name,not home[name],home[name]) home[name]=file end
  end end
  files:close()
  check('the scenes of the speed test',home.raid=='games/thornkeep/trial.lua')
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
-- An arch with the field locked waits for a flag of the hero.
for i,a in ipairs(P.arches) do G.travel(a.x+1,a.y+3) check(a.name,World.clear(h.x,h.y,.26) and (h.arches[i] or a.locked)) end
-- The field needs of a cave is the flag of the hero that opens its door.
for _,d in ipairs(P.dungeons) do h.won=true if d.needs then h.flags[d.needs]=true end G.enter(d.ex,d.ey) check('enter '..d.name,h.y>=D.LAND) for l=1,#d.levels-1 do G.enter(d.levels[l].dx,d.levels[l].dy) end check('floor of '..d.name,World.clear(h.x,h.y,.26)) for _=1,#d.levels do local here for _,v in ipairs(d.levels) do if math.floor(v.uy/64)==math.floor(h.y/64) and math.floor(v.ux/64)==math.floor(h.x/64) then here=v end end if here then G.enter(here.ux,here.uy) end end check('leave '..d.name,World.together(h.x,h.y,d.ex,d.ey)) end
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
  check('the map has room for each number',#D.things<D.MOST and #P.buildings<=255 and #P.regions<=100 and #P.towns<100 and #P.dungeons<=55)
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

-- The story: five lords hold five seals, these five open Thornkeep, and the king holds the sixth.
new() strong() clean()
h.story=2
local function said(s) for _,l in ipairs(G.log) do if l[1]==s then return true end end end
local function gate() for _,d in ipairs(P.dungeons) do if d.seal==6 then G.enter(d.ex,d.ey) return World.level(math.floor(h.x),math.floor(h.y))==d end end end
for i,l in ipairs(X.lords) do
  if i<6 then check('the gate stays shut with '..(i-1)..' seals',not gate() and said('Thorns hold the stair shut. You hold '..(i-1)..' of the 5 seals that open it.'))
  else check('five seals open the gate',G.seals()==5 and gate()) end
  clean() h.hp=h.max h.cool=0
  G.travel(P.towns[1].x,P.towns[1].y+3,true) clean()
  local m=G.spawn(l.id,h.x+1.2,h.y) m.hp=5
  G.hurt(m,50,h,{})
  check(l.name..' falls',m.dead and #G.bodies>0)
  M.takeAll(G.bodies[#G.bodies])
  check(l.seal,h.seals[i] and G.seals()==math.min(i,5))
  check('the count of '..l.seal,said(i<5 and 'You hold '..i..' of the 5 seals that open Thornkeep.' or i==5 and 'You hold the five seals that open Thornkeep.' or 'You hold the sixth seal, the seal of the Hollow King.'))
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
  check('the graphics chip takes the atlas',atlas.w<=4096 and atlas.h<=4096,atlas.w..' by '..atlas.h)
  for name in atlas.data:gmatch('@(i_%S+) ') do icons[name]=true end
  for id,item in pairs(X.items) do check('item icon '..id,icons[item.icon]) end
  for _,spell in ipairs(X.spells) do check('spell icon '..spell.id,icons['i_s_'..spell.id]) end
end
-- Every figure has a look, and every pose gives shapes with numbers inside the largest picture.
dofile('scripts/thornkeep/rules/figures.lua')(kit)
local ffi,rig,shapes,sound,rest=kit.ffi,require 'rig',kit.shapes,kit.sound,kit.rest
for _,c in ipairs(cast) do
  -- The scene reads this light as red, green, blue and the size. A plain colour stops the game in the dark.
  local lamp=c.o and c.o.light if lamp then check('the light of '..c.name,type(lamp)=='table' and #lamp==4) end
  local look=G.look(c.name)
  check('size of '..c.name,look.shapes>0 and look.shapes<=400 and look.leg>0)
  for _,change in ipairs{{},{step=.3,pace=1},{step=.7,pace=1.15,run=1},{step=.9,pace=1,run=2},{wind=1},{hit=1},{follow=1},{fall=1},{fall=.5,time=3.9},{fly=true,time=1.3}} do
    local pose=rest()
    for k,v in pairs(change) do pose[k]=v end
    for a=0,7 do check('pose of '..c.name,sound(look,pose,a*math.pi/4)) end
  end
end
for id,c in pairs(X.creatures) do check('look of '..id,cast[c.look]) end
-- The rules calculate with these fields of each creature, also of a calm one. A blow reads xp, so a row without it stops the game.
for id,c in pairs(X.creatures) do for _,k in ipairs{'hp','lo','hi','ar','speed','time','reach','sight','gold','xp'} do check('the field '..k..' of '..id,type(c[k])=='number') end end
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
-- The shadow and the rings follow a body that moves away from its place in a movement. They stay still at rest and in a gait.
do
  local function way(id,side,play)
    local look,e=G.look(id),{x=0,y=0,fx=side,fy=-side,def={time=1.2}}
    local most,least=0,0
    motion.update(e,look,0)
    for i=1,48 do
      play(e,1/30) local a=motion.update(e,look,i/30)
      models.trace(look,a.angle,a.pose,shapes,0)
      most,least=math.max(most,a.pose.wayx),math.min(least,a.pose.wayx)
    end
    return most,least
  end
  local function act(name,at) return function(e,dt) e.poseId,e.poseT,e.poseAt=name,1.4,at e.pose=math.max(0,(e.pose or 1.4)-dt) end end
  for id in pairs(models.trunks) do check('a plan with a middle '..id,models[id] and models[id].build) end
  for _,q in ipairs{{'widow','flinch',nil,-1},{'widow','heavy',.9,-1},{'spider','spit',.8,1},{'snake','leap',.8,1},{'bat','dive',.8,1}} do
    -- The number 1 is a way to the front, and -1 is a way back. A figure with side 1 faces the right edge of the screen.
    for side=-1,1,2 do
      local most,least=way(q[1],side,act(q[2],q[3]))
      if side*q[4]>0 then check('the shadow below '..q[1]..' in '..q[2],most>3,most..' '..least) else check('the shadow below '..q[1]..' in '..q[2]..' to the left',least<-3,most..' '..least) end
    end
  end
  for _,id in ipairs{'farmer','wolf','horse','spider','golem','orc','dragon'} do
    local most,least=way(id,1,function() end) check('the shadow at rest '..id,most==0 and least==0,most..' '..least)
    most,least=way(id,1,function(e,dt) e.x,e.y=e.x+1.7*dt,e.y-1.7*dt end) check('the shadow in a gait '..id,most<1.6 and least>-1.6,most..' '..least)
  end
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
  m=alone('bear') G.hurt(m,m.max*.03,h,{pure=true}) check('a light hit',count('hit_cut')==1 and count('bear_hurt')==0)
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
  -- The look of a person gives the voice, and the row can name one. The Warden is a woman in each look.
  for _,p in ipairs{{'woman',role='smith',look='warden'},{'woman',role='warden',look='smith'},{'man',role='smith',look='smith'},{'orc',role='smith',look='warden',voice='orc'}} do
    clean() G.time,G.callT,heard=G.time+30,0,{} p.name,p.x,p.y='Test',h.x+2,h.y G.voice(G.person(p),'call') check('voice of a person: '..p[1],count(p[1]..'_call')==1)
  end
  -- The moment spawn comes for a person too, so the voice of a person is ready before the first word.
  do
    clean() local met={} G.on('spawn',function(m) if met then met[#met+1]=G.family(m) end end)
    local m=G.person{name='Test',role='smith',look='smith',x=h.x+2,y=h.y}
    check('the voice of a person is ready',m.npc and not m.mob and #met==1 and met[1]=='man') G.spawn('wolf',h.x+3,h.y) check('the voice of a creature is ready',#met==2 and met[2]=='wolf') met=nil
  end
  -- An animal at rest calls now and then, and a shy one does not.
  m=alone('sheep',5) G.restT=0 run(.1) check('a sheep at rest',count('sheep_call',m)==1) run(4) check('a sheep is quiet for a time',count('sheep_call')==1)
  m=alone('rabbit',9) G.restT=0 run(.1) check('a rabbit is shy',#heard==0)
  -- The voices do not change the luck of the rules.
  m=alone('wolf') math.randomseed(5) local a=math.random() math.randomseed(5) G.voice(m,'call',1,true) check('the luck stays',math.random()==a)
  -- Feet and wings.
  m=alone('dragon') m.x,m.y=h.x+3,h.y m.figure,G.shake={beat=true,run=1},0 G.tread(m) check('the ground trembles',count('step_giant',m)==1 and G.shake>.3)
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
  clean() h.gear.shield=nil h.gear.weapon=G.item(id,1,{mat='iron'}) G.recalc() h.hp=h.max h.stam=h.maxStam G.give(d.shoots and d.shoots.ammo or 'arrow',10)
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
-- What a blow knocks from a body.
do
  local Sheds,Models,cast=require 'sheds',require 'models',require 'cast'
  local function kind(id) local c=cast[id] return (Sheds.kind(X.creatures[id],Models.look(c.model,c.o))) end
  local want={golem='stone',gargoyle='stone',ember_golem='ember',ice_golem='ice',treant='wood',blight='wood',wraith='mist',widow_wind='mist',skeleton='bone',lich='bone',spider='ichor',widow='ichor',scorpion='ichor',
    slime='slime',slime_small='slime',ember_slime='slime',drowned='slime',daemon='fire',imp='fire',nightmare='fire',dragon='fire',cinder_maul='fire',frost_wolf='frost',frost_drake='frost',white_pike='ice',hollow_king='shade',
    hen='feather',hawk='feather',harpy='feather',wisp='light',orc='blood',wolf='blood',bandit='blood',snake='blood',bat='blood'}
  for id,name in pairs(want) do check('the kind of '..id,kind(id)==name,kind(id)) end
  for id in pairs(X.creatures) do if cast[id] then check('a kind for '..id,Sheds.kinds[kind(id)]) end end
  -- A slime has its own colour, and a row can name a kind and a colour.
  local green=Sheds.parts{def=X.creatures.slime,look=Models.look(cast.slime.model,cast.slime.o)}[1].colors[1]
  check('the colour of a slime',green[1]==0x58 and green[2]==0xc0 and green[3]==0x4a)
  local own=Sheds.parts{def={sheds={'stone',0x204060}}}[1].colors[2] check('a kind and a colour in a row',own[1]==0x20 and own[2]==0x40 and own[3]==0x60)
  -- A critical hit draws more. The pieces fall to the ground, stay there and go away. The pool gives them back without their form.
  new() strong() clean()
  G.particles={}
  local function count() local n=0 for _,p in ipairs(G.particles) do if p.form>0 then n=n+1 end end return n end
  local function hit(id,o) G.particles={} local m=G.spawn(id,h.x+2,h.y) m.max=1000 m.hp=1000 G.hurt(m,10,h,o) return count(),m end
  for _,id in ipairs{'orc','golem','slime','wraith','skeleton'} do
    local a,b=hit(id,{}),hit(id,{crit=true})
    check('a critical hit on '..id..' draws more',a>=4 and b>=a*2,a..' '..b)
  end
  -- One hit has only a few pieces, so the middle of their way comes from 12 hits.
  local all,away=0,0
  for _=1,12 do clean() hit('orc',{crit=true}) for _,p in ipairs(G.particles) do all,away=all+1,away+p.vx end end
  clean() local n,m=hit('orc',{crit=true})
  local red=0
  for _,p in ipairs(G.particles) do if p.r>p.g*3 then red=red+1 end end
  check('an orc bleeds red',red==n) check('the pieces fly away from the blow',away/all>1,away/all)
  -- Each piece has its own time in the air, so the count takes the most that lie there at one time.
  local down=0
  clean()
  for i=1,80 do
    G.update(1/60,0,0)
    local lie=0
    for _,p in ipairs(G.particles) do if p.down>0 then lie=lie+1 if i==40 then check('a piece lies on the ground',math.abs(p.z-World.z(p.x,p.y))<6 and p.vx==0) end end end
    down=math.max(down,lie)
  end
  check('pieces land',down>5,down)
  for _=1,140 do G.update(1/60,0,0) end check('the pieces go away',#G.particles==0,#G.particles)
  G.burst(h.x,h.y,h.z,12,255,255,255) check('a plain spark has no form',count()==0 and #G.particles==12)
  G.particles={} m=G.spawn('orc',h.x+2,h.y) G.kill(m,h) check('the fall draws more',count()>=14,count())
  -- A wound that bleeds has the kind of the body.
  clean() G.particles={} m=G.spawn('spider',h.x+2,h.y) m.max=1000 m.hp=1000 m.root=9 G.wound(m,2) for _=1,40 do G.woundTick(m,1/30) end
  local ichor=count()>=4 for _,p in ipairs(G.particles) do ichor=ichor and p.g>p.r and p.g>p.b end check('the wound of a spider',ichor)
  -- A shield throws sparks in place of blood.
  local block=h.block h.block,h.cool=1,0 G.particles={} m.def=setmetatable({},{__index=m.def}) G.hurt(h,10,m,{}) h.block=block
  local pale=count()==6 for _,p in ipairs(G.particles) do pale=pale and p.g>150 end check('a blocked blow throws sparks',pale,count())
  -- A large fight never holds more than the pool.
  for _=1,60 do G.hurt(m,1,h,{crit=true}) end check('the pool',#G.particles==220)
  for name,l in pairs(Sheds.kinds) do for _,q in ipairs(l) do check('a part of '..name,q[1]>=1 and q[1]<=6 and q[2]>0 and q[3]>0 and #q[4]>0) end end
  G.particles={} clean()
end

-- The voice of the hero, and the lairs on the map.
do
  local real,heard=G.sound,{}
  G.sound=function(name) local part=name:match('^hero_%a+_(%a+)') if part then heard[#heard+1]={name=name,part=part,t=G.time} end end
  local function fresh(cut,voice) new() strong() clean() h.style={skin=1,cut=cut or 1,hair=1,shirt=1,voice=voice} G.quiet,G.target,heard=0,nil,{} G.time=G.time+30 end
  local function parts(list) local n=0 for _,q in ipairs(heard) do if list:find(q.part,1,true) then n=n+1 end end return n end
  for _,q in ipairs{{1,nil,'low'},{2,nil,'high'},{3,nil,'low'},{5,nil,'low'},{2,1,'low'},{1,2,'high'}} do check('the voice of the hair '..q[1],G.heroVoice{cut=q[1],voice=q[2]}=='hero_'..q[3]) end
  fresh(2) G.dodge() check('the breath of a roll',#heard==1 and heard[1].name=='hero_high_roll')
  fresh() G.hurt(h,h.max*.3,nil,{pure=true}) check('a hard hit',parts('hurt')==1 and heard[1].name:find('^hero_low_hurt')) G.time=G.time+3
  heard={} G.hurt(h,h.max*.02,nil,{pure=true}) G.hurt(h,h.max*.2,nil,{pure=true,soft=true}) check('a scratch and a wound that bleeds are silent',#heard==0)
  h.hp=h.max*.2 G.hurt(h,h.max*.2+1,nil,{pure=true}) check('the last breath',h.shade and heard[#heard].part=='fall') G.time=G.time+5 heard={} check('a shade is silent',G.cry('blow')==false and #heard==0)
  -- Low health: a hard breath in a fight, and none when the fight is over.
  fresh() h.hp=h.max*.2 for _=1,30*30 do h.hp,G.quiet=h.max*.2,0 run(1/30) end check('hard breaths in 30 seconds',parts('low')>=5 and parts('low')<=8,parts('low'))
  heard={} for _=1,30*20 do h.hp,G.quiet=h.max*.2,20 run(1/30) end check('a quiet hero after the fight',#heard==0)
  -- A long fight with a crowd: he never makes two sounds in one second, and his death is the only one that does not wait.
  for _,id in ipairs{'longsword','dagger','greatsword'} do
    fresh() h.gear.weapon=G.item(id,1,{mat='ember'}) if X.items[id].hands==2 then h.gear.shield=nil end G.recalc()
    for i=1,4 do G.spawn('orc',h.x+math.cos(i)*1.4,h.y+math.sin(i)*1.4,{target=h}) end
    for _=1,60*30 do h.hp,h.stam=h.max,h.maxStam for _,m in ipairs(G.mobs) do m.hp=m.max end G.aim(3) G.attack() run(1/30) end
    local ok=true for i=2,#heard do if heard[i].t-heard[i-1].t<.999 then ok=false end end
    check('one sound in a second with '..id,ok and parts('blow')>5 and #heard<=60,#heard)
  end
  G.sound=real
  -- The map.
  fresh()
  check('a new hero knows no lair',#M.lairs()==0)
  h.story=2 local l=M.lairs() local red=0 for _,q in ipairs(l) do if q.left==0 and not q.news and q.y<D.LAND then red=red+1 end end check('the lords of the story',#l==6 and red==6,#l)
  local function find(name) for _,q in ipairs(M.lairs()) do if q.name==name then return q end end end
  h.lords={the_stag=true} h.seals[1]=true check('a fallen lord',find('The Stag').news=='fallen' and not find('The Stag').left)
  h.lords.cinder_maul=true check('a lord without his seal waits again',find('Cinder Maul').left==0)
  for i,d in ipairs(P.dungeons) do if d.name=="Dragon's Cradle" then h.found={[i]=true} check('the owner of a new lair has no name',find('A great foe').x==d.ex) end end
  h.bosses.dragon={n=0,back=0} check('a boss who waits',find('Old Hraun').left==0)
  h.play=5000 for _,q in ipairs{{2.2,'back in 3 days'},{2,'back in 2 days'},{.4,'back within a day'}} do h.bosses.dragon={n=1,back=h.play+q[1]*G.DAYTIME} check(q[2],find('Old Hraun').news==q[2],find('Old Hraun').news) end
  h.bosses.dragon.back=h.play-1 check('the boss is back',find('Old Hraun').left==0 and not find('Old Hraun').news)
  clean() new() strong()
end

-- Every creature can act for a while without a fault.
for id in pairs(X.creatures) do clean() new() strong() clean() local m=G.spawn(id,h.x+2,h.y+1,{target=h,alert=20}) h.hp=h.max run(8) check('creature '..id,m.x==m.x and h.hp==h.hp) end

-- Death and return.
new() clean() G.give('iron',5) h.gold=100
G.hurt(h,9999,nil,{pure=true})
check('death',h.shade and h.gold==50 and opened=='death' and G.count('tome')==1 and G.count('iron')==0)
M.do_.altar() check('altar',not h.shade and h.hp>0)
M.do_.body{body=G.bodies[#G.bodies]} check('remains',h.gold==100 and G.count('iron')==5)
-- Poison and a wound can kill the hero while he walks. The game goes on, and the shade has no health.
for _,k in ipairs{'poison','wound'} do
  new() clean() h.hp=.2 if k=='poison' then h.poison,h.poisonT=9,9 else G.wound(h,9) end
  for _=1,90 do G.update(1/30,1,0) end check('the '..k..' kills a hero who walks',h.shade and h.hp==0 and h.deaths==1,h.hp)
end
new() clean()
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
  -- A block that a pack puts on the map below the body is no fault. The body leaves it in 0.3 seconds.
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
      for _=1,150 do h.x,h.y,h.hp,h.shade,m.hp=a,b,h.max,nil,m.max G.update(1/30,0,0) if not World.clear(m.x,m.y,m.r) and (m.trapped or 0)>.3 then wall=wall+1 end end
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
  -- Chance decides when it does that. After the orc, it has 15 seconds more for the body of the dragon.
  local late=2400 for k=1,2400 do h.hp,h.shade,m.hp=1e5,nil,m.max G.update(1/30,0,0) if late==2400 and #G.bodies<2 then late=k+450 end if k>=late then break end end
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
  for _=1,14 do if not m.homeT then m.hp=150 stand(1,true) end end local hp=m.hp check('it turns away from a hero out of reach',m.homeT and not m.target)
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
  -- A tree does not grow again on a creature.
  do
    clean() m=G.spawn('wolf',h.x+6,h.y,{meek=1e9}) m.root=1e9
    local tx,ty=math.floor(m.x),math.floor(m.y) local i=World.at(tx,ty) local before=World.thing[i]
    World.set(tx,ty,World.D and World.D.things.oak.id or require('defs').things.oak.id) World.swap(tx,ty,'stump',1)
    m.x,m.y=tx+.5,ty+.5 for _=1,150 do G.update(1/30,0,0) m.x,m.y=tx+.5,ty+.5 end
    check('a tree waits for the creature on its place',World.name(i)=='stump',World.name(i))
    clean() run(3) check('the tree grows when the place is free',World.name(i)=='oak',World.name(i))
    World.set(tx,ty,before)
  end
  local former
  -- A boss of the wild is never a champion.
  for id,c in pairs(X.creatures) do if (c.side=='foe' or c.side=='hunter') and not c.lord and not (c.boss and not c.boss.lair) then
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
    local i=World.at(math.floor(m.x),math.floor(m.y))
    check('champion '..id..' lives',m.x==m.x and (m.boat or World.clear(m.x,m.y,math.min(m.r,.26))),('%.2f,%.2f beside the thing %d, the creature before was %s'):format(m.x,m.y,World.thing[i],tostring(former)))
    former=id
    -- One that has died or gone home in these 8 seconds makes room for another.
    if m.dead or m.gone then m=G.spawn(id,h.x+2,h.y) G.crown(m,3) end
    local n,fame=h.champions,h.fame G.hurt(m,1e6,h,{pure=true}) b=G.bodies[#G.bodies]
    local good for _,it in ipairs(b.items) do if it.q and it.q>0 then good=true end end
    check('the loot of champion '..id,h.champions==n+1 and h.fame>fame+9 and good and b.t==600,('%d of %d, %d fame, a good thing %s'):format(h.champions-n,1,h.fame-fame,tostring(good)))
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
  check('1 of 30 also at night',G.danger(far[1],far[2])<2 and many==0 or many>60 and many<145,many)
  h.hp=h.max
  -- 1 of 30 wild creatures at danger 2 and more, and none at danger 1 or in a town.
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
  check('1 of 30 is a champion',count[true]>800 and crowned[true]/count[true]>.015 and crowned[true]/count[true]<.06,(crowned[true] or 0)..' of '..count[true])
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
-- The view leans toward a lord or a tall foe, softly and by 24 pixels at most.
do
  local Lean=require 'lean'
  local hero={x=300,y=300,z=0}
  local function foe(dx,dy,tall,wide) return {x=300+dx,y=300+dy,z=0,look={tall=tall,wide=wide or 20}} end
  -- Move the view on for a time and return its longest way, its longest step in one frame and the change of its speed.
  local function view(seconds,boss,target,fps)
    local dt=1/(fps or 60)
    local most,step,jerk,x,y,vx,vy=0,0,0,Lean.x,Lean.y,0,0
    for i=1,seconds/dt do
      Lean.update(dt,hero,type(boss)=='function' and boss(i*dt) or type(boss)=='table' and boss or nil,type(target)=='function' and target(i*dt) or type(target)=='table' and target or nil,320,240)
      local a,b=(Lean.x-x)/dt,(Lean.y-y)/dt
      most=math.max(most,math.sqrt(Lean.x^2+Lean.y^2)) step=math.max(step,math.sqrt(a*a+b*b)) if i>1 then jerk=math.max(jerk,math.sqrt((a-vx)^2+(b-vy)^2)) end
      x,y,vx,vy=Lean.x,Lean.y,a,b
    end
    return most,step,jerk
  end
  local north,near=foe(-3,-3,66,76),foe(-1,1,66,40)
  Lean.reset() local most,step,jerk=view(3,north)
  check('the view leans toward a lord',Lean.y<-23.5 and math.abs(Lean.x)<.5 and most<=24.01,Lean.x..' '..Lean.y)
  check('the view moves softly',step<32 and jerk<5,step..' '..jerk)
  local y=Lean.y Lean.reset() view(3,north,nil,30) check('the view is the same at 30 frames per second',math.abs(Lean.y-y)<.05,Lean.y..' '..y)
  view(2.5) check('the view comes back',math.abs(Lean.y)<.6) view(2) check('the view rests',Lean.x==0 and Lean.y==0)
  view(2,near) check('a lord in full view does not move it',Lean.x==0 and Lean.y==0)
  -- A foe that is not tall never moves it, and a new target needs half a second.
  view(2,nil,foe(-5,-5,37)) check('a small foe does not move it',Lean.x==0 and Lean.y==0)
  view(2,nil,foe(-5,-5,52)) check('a tall foe moves it',Lean.y<-15,Lean.y)
  Lean.reset() local a,b=foe(-7,4,60,40),foe(4,-7,60,40)
  view(3,nil,a) local x=Lean.x check('the view leans to the left',x<-10,x)
  most,step=view(3,nil,function(t) return math.floor(t/.2)%2==0 and b or a end) check('a target that changes to and fro does not swing the view',math.abs(Lean.x-x)<.6 and step<2,Lean.x..' '..step)
  most,step,jerk=view(4,nil,b) check('the view goes to a new target',Lean.x>10 and most<=24.01 and step<60 and jerk<10,step..' '..jerk)
  b.dead=true view(4,nil,b) check('a dead foe lets the view go',Lean.x==0 and Lean.y==0)
  -- A flier takes the view with it, but never by more than the limit.
  Lean.reset() north.lift=60 view(3,north) check('the limit of the view',math.abs(Lean.y+24)<.5)
  -- A row can set a longer way, and the air adds half of its height.
  Lean.reset() north.def={view=38} view(3,north) check('the longer way to a very tall lord',Lean.y<-60 and Lean.y>-68.1,Lean.y) Lean.reset()
end
-- A fall from a mount.
do
  new() strong() clean()
  local x,y=G.place(300,300,1.6) h.x,h.y=x,y
  G.callPet(G.win('horse'),x+1,y)
  check('no fall without a mount',not G.throwRider(1,0))
  G.ride() check('on the horse',h.mount==1)
  h.air=20 check('a rider in the air keeps his seat',not G.throwRider(1,0) and h.mount==1) h.air=nil
  x,y=h.x,h.y
  check('a fall',G.throwRider(1,0) and not h.mount and not h.mountPet and h.steeds.horse and h.poseId=='flinch')
  local horse for _,m in ipairs(G.mobs) do if m.pet then horse=m end end
  G.attack() G.dodge() check('no roll in the fall',not h.rollX)
  run(.5) check('the hero lands 1.5 tiles away',math.abs(G.dist(h,{x=x,y=y})-1.5)<.06 and World.clear(h.x,h.y,.26) and not h.fling and (h.hop or 0)==0,G.dist(h,{x=x,y=y}))
  run(2.5) check('the horse runs away',G.dist(horse,{x=x,y=y})>5 and horse.bolted,G.dist(horse,{x=x,y=y}))
  G.ride() check('nobody rides a horse that runs',not h.mount)
  run(7.2) check('the horse calms down after 10 seconds',not horse.bolted) run(4) check('the horse comes back',G.dist(horse,h)<4,G.dist(horse,h))
  G.ride() run(2) check('in the saddle again',h.mount==1)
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

-- Jobs. No beast kneels before a hunter without Taming.
new() strong() clean() h.skills.taming=0
local kinds={}
for t=1,8 do for d=0,6 do
  G.clock=D.W and (d*1440+600)
  for _,q in ipairs(M.jobs(t)) do
    h.quests={} h.pack={} q.taken=nil M.accept(q) kinds[q.kind]=true
    local gold=h.gold
    if q.kind=='hunt' then for _=1,q.n do local m=G.spawn(q.mob,h.x+1,h.y) for _=1,40 do if m.dead then break end G.hurt(m,9999,h,{pure=true}) end end check('hunt '..q.mob,M.ready(q)) M.finish(q)
    elseif q.kind=='bring' then G.give(q.item,q.n) if q.dye then h.pack[#h.pack].dye=X.family[q.dye].shades[1] end check('bring '..q.item,M.ready(q)) M.finish(q)
    else local who for _,p in ipairs(P.people) do if p.name==q.to and p.town==q.toTown then who=p end end check('letter to '..q.to,who) M.do_.talk{mob={npc=who,name=who.name,x=h.x+1,y=h.y}} end
    check('pay',h.gold>gold and #h.quests==0)
    clean()
  end
end end
check('all job kinds',kinds.hunt and kinds.bring and kinds.deliver)
G.travel(P.towns[1].x,P.towns[1].y+4) clean()
local v=G.spawn('hen',h.x+1,h.y) v.def={name='x',hp=50,speed=3,side='ally',sight=0,ar=0} v.side='ally' v.npc={role='folk'}
local e=M.escort(v) M.startEscort(v,e) local t=P.towns[e.toTown] G.travel(t.x,t.y+4) G.spawnT=1e9 run(1) check('escort',#h.quests==0)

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

-- Beasts.
new() strong() clean() h.skills.taming=100
local x,y=G.place(300,300) h.x,h.y=x,y
local horse=G.spawn('horse',x+1,y) M.do_.tame{mob=horse} run(20) check('tame',horse.pet and horse.steed and h.steeds.horse==horse.pet and h.steed=='horse' and #h.pets==0)
G.ride(horse) run(2) check('mount',h.mount==1 and h.mountPet) run(1,1,0) G.ride() check('dismount',not h.mount)
local pet for _,m in ipairs(G.mobs) do if m.pet then pet=m end end check('mount returns',pet)
M.board(pet) check('no stable for a steed',#h.stable==0 and h.steeds.horse)
G.toPet(pet.pet) check('a steed becomes a pet',#h.pets==1 and not h.steeds.horse and not h.steed and pet.fighter and not pet.steed)
M.board(pet) check('stable',#h.stable==1 and #h.pets==0) run(.1) M.claim(1) check('claim',#h.pets==0 and h.steeds.horse and h.steed=='horse')
G.ride() run(2) check('ride again',h.mount==1) G.die() check('the horse outlives its rider',not h.mount and not h.mountPet and h.steeds.horse)
pet=nil for _,m in ipairs(G.mobs) do if m.pet and not m.dead then pet=m end end check('the horse waits beside the body',pet and G.dist(pet,h)<3) G.revive(1)
-- A save of an older version can hold the place of a mount without a rider.
G.ride() run(2) local old=M.parse(M.pack()) check('the save keeps the rider',old.hero.mount==1 and old.hero.steed=='horse' and old.hero.steeds.horse.name=='Horse')
M.unpack(old) h=G.hero check('and he still rides after the load',h.mount==1 and h.mountPet==h.steeds.horse)
-- Before the steeds, the beast below the rider was one of his pets.
old=M.parse(M.pack()) old.hero.mount,old.hero.steeds,old.hero.steed,old.hero.pets,old.hero.mountIndex=nil,nil,nil,{{mob='horse',name='Horse'}},1 M.unpack(old) h=G.hero
pet=nil for _,m in ipairs(G.mobs) do if m.pet and not m.dead then pet=m end end check('an old save gives the horse back',pet and pet.steed and #h.pets==0 and h.steeds.horse==pet.pet and h.steed=='horse' and not h.mount and not h.mountPet)
G.focus={kind='talk',mob=pet,x=pet.x,y=pet.y} M.release(pet) check('no command for a free beast',not G.focus and not pet.pet and #h.pets==0 and not h.steeds.horse and not h.steed)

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
  check('unknown beasts',#h.pets==0 and h.steeds.horse.mob=='horse' and #h.stable==0 and not h.mount and #h.quests==1 and not h.bosses.dragon)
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
