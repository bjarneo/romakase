-- Test the tools for new places in scripts/thornkeep/builder.lua. This script builds a trial map in a temporary folder, with
-- isles, towns and caves of its own, and plays on it. The game never sees this map. The content packs stay out of the test, so
-- their places never stand in the way of the trial places.
-- Run from the repository root: luajit scripts/test-thornkeep-world.lua [KEEP_DIR]
-- With KEEP_DIR the trial map stays there. Copy it into a copy of games/thornkeep to look at it.
local ffi=require 'ffi'
local root='games/thornkeep/'
local base=package.path
local function run(cmd) local r=os.execute(cmd) return r==0 or r==true end
local tmp=arg and arg[1]
local keep=tmp~=nil
if not tmp then tmp=os.tmpname() os.remove(tmp) end
tmp=tmp:gsub('/+$','')
assert(run(('mkdir -p %q'):format(tmp)),'Cannot make the folder '..tmp)
-- The end of the script removes the folder, also after a failure.
local guard=newproxy(true)
getmetatable(guard).__gc=function() if not keep then os.execute(('rm -r %q'):format(tmp)) end end
local passed=0
local function check(name,ok,extra) if not ok then error('FAILED: '..name..(extra~=nil and ' ('..tostring(extra)..')' or ''),2) end passed=passed+1 end
local floor,abs,max,min=math.floor,math.abs,math.max,math.min
-- The list of the packs is empty in this test.
local f=assert(io.open(root..'more.lua'))
local alone,lists=f:read('*a'):gsub('M%.names=%b{}','M.names={}') f:close()
assert(lists==1,'The test does not find the list of the packs in more.lua')
package.loaded.more=assert(loadstring(alone))()
-- Make a folder with the modules that the comparison reads beside a map.
local function folder(dir)
  assert(run(('mkdir -p %q && cp %q %q'):format(dir,root..'defs.lua',dir)))
  local f=assert(io.open(dir..'/more.lua','w')) f:write(alone) f:close()
end

-- Each plan gives a good level for any random numbers. This test walks through the finished level with a search of its own.
do
  local L=dofile('scripts/thornkeep/levels.lua')
  local N=L.N
  -- The fewest steps from the view to the guard. In a hall and in an arena the way leads around the moat.
  local far={gorge=24,isle=20,warren=40,pit=30,halls=60,arena=55}
  for _,plan in ipairs{'gorge','isle','warren','pit','halls','arena'} do for n=1,24 do
    math.randomseed(n*77)
    local what=plan..' '..n
    -- One level of three has straight walls, one has a gorge, and one has water.
    local edge=n%3==1 and 'gorge' or n%3==2 and 'water' or nil
    local b=L.make{plan=plan,rnd=math.random,natural=edge~=nil,edge=edge,bridges=n%4==0 and 5 or nil,wide=n%4==0 or nil,step=n%5==0 and 16 or nil,rope=true,shaft=1,lamp='brazier',cover='pillar',decor={'boulder','bones','boulder'},features={'web'},solid=function(name) return name~='bones' and name~='web' end}
    local closed={}
    for _,p in ipairs(b.props) do if p[3]~='bones' and p[3]~='web' and p[3]~='rope' then closed[p[2]*N+p[1]]=true end end
    local function open(x,y) return x>=0 and y>=0 and x<N and y<N and not closed[y*N+x] and b.free(x,y) end
    local function walk(x,y,cut,ok)
      local d,q,k={[y*N+x]=0},{{x,y}},1
      while q[k] do
        local u,v=q[k][1],q[k][2] k=k+1
        for _,s in ipairs{{1,0},{-1,0},{0,1},{0,-1}} do local a,c=u+s[1],v+s[2] if not d[c*N+a] and c*N+a~=cut and (ok or open)(a,c) then d[c*N+a]=d[v*N+u]+1 q[#q+1]={a,c} end end
      end
      return d
    end
    local goal=b.down or b.boss
    local d=walk(b.up[1],b.up[2])
    local function beside(p) for y=p[2]-1,p[2]+1 do for x=p[1]-1,p[1]+1 do if d[y*N+x] then return true end end end end
    check(what..': the way to the end',(d[goal[2]*N+goal[1]] or 0)>=30)
    local lost=0 for y=0,N-1 do for x=0,N-1 do if open(x,y) and not d[y*N+x] then lost=lost+1 end end end
    check(what..': each open tile has a way',lost==0,lost)
    check(what..': the rope and the shaft',d[b.rope[2]*N+b.rope[1]] and beside(b.shafts[1]))
    local chests=0
    for _,p in ipairs(b.props) do if p[3]=='chest' then chests=chests+1 check(what..': a chest',beside(p)) end end
    check(what..': two chests',chests>=2)
    for k=0,N-1 do for _,q in ipairs{{k,0},{k,1},{k,N-2},{k,N-1},{0,k},{1,k},{N-2,k},{N-1,k}} do if b.get(q[1],q[2])~=L.ROCK then error('FAILED: '..what..': the edge is open',0) end end end
    -- No single tile in the middle of the way can stop the hero.
    local x,y=goal[1],goal[2]
    local way={}
    while d[y*N+x]>0 do for _,s in ipairs{{1,0},{-1,0},{0,1},{0,-1}} do local a,c=x+s[1],y+s[2] if d[c*N+a]==d[y*N+x]-1 then x,y=a,c break end end way[#way+1]=y*N+x end
    for k=8,#way-8,7 do check(what..': a second way',walk(b.up[1],b.up[2],way[k])[goal[2]*N+goal[1]]) end
    -- A body of three tiles walks to the end and to the guard. No lamp and no rock stops it.
    local function body(x,y) for v=y-1,y+1 do for u=x-1,x+1 do if not open(u,v) then return false end end end return true end
    local wide=walk(b.up[1],b.up[2],nil,body)
    local function near(p) for y=p[2]-2,p[2]+2 do for x=p[1]-2,p[1]+2 do if wide[y*N+x] then return true end end end end
    check(what..': the way of a large body',wide[goal[2]*N+goal[1]] and near(b.guard))
    -- The hero sees the guard on the smallest screen, beside the panels, and the way to it is long.
    local p,q=b.look,b.guard
    local sx,sy=160+(q[1]-p[1]-q[2]+p[2])*16,135+(q[1]-p[1]+q[2]-p[2])*8-(b.top(q[1],q[2])-b.top(p[1],p[2]))*2
    check(what..': the view of the guard',sx>=32 and sx<=288 and sy>40 and sy<236 and not (sx<108 and sy<44 or sx>250 and sy<74 or sx>236 and sy>208),sx..' '..sy)
    check(what..': the boss stands in the view',not b.boss or b.boss[1]==q[1] and b.boss[2]==q[2])
    -- No solid thing stands between the hero and the guard or covers the picture of the guard.
    local hidden=0
    for k=0,40 do if closed[floor(p[2]+.5+(q[2]-p[2])*k/40)*N+floor(p[1]+.5+(q[1]-p[1])*k/40)] then hidden=hidden+1 end end
    for k=1,3 do if closed[(q[2]+k)*N+q[1]+k] or closed[(q[2]+k)*N+q[1]+k-1] or closed[(q[2]+k-1)*N+q[1]+k] then hidden=hidden+1 end end
    check(what..': nothing hides the guard',hidden==0,hidden)
    local steps=walk(p[1],p[2])[q[2]*N+q[1]] or 0
    check(what..': the way to the guard is long',steps>=far[plan],steps)
    -- A large guard walks around to the view too, and its way is not much longer than the way of a small one. It follows the steps of
    -- the small way, so a narrow gap must not stop it.
    local function room(p) local best,u,v=1e9 for y=p[2]-3,p[2]+3 do for x=p[1]-3,p[1]+3 do local l=(x-p[1])^2+(y-p[2])^2 if l<best and body(x,y) then best,u,v=l,x,y end end end return u,v end
    local near0=walk(p[1],p[2]) local small=ffi.new('int[?]',N*N) for i=0,N*N-1 do small[i]=near0[i] or -1 end
    local a,c=room(q)
    local long=a and L.hunt(small,body,a,c,300)
    check(what..': the way of a large guard',long and #long<=steps*1.3+12,tostring(long and #long)..' '..steps)
    local blocked=0
    for _,w in ipairs{b.way0,b.way1} do for _,k in ipairs(w) do if not body(k[1],k[2]) then blocked=blocked+1 end end end
    check(what..': nothing solid on the ways of a large body',blocked==0,blocked)
    check(what..': the view is on the way',d[p[2]*N+p[1]] and d[p[2]*N+p[1]]<=16)
  end end
  -- Two rooms touch at a corner. A large creature does not walk through the corner. One more tile opens the way.
  local steps=ffi.new('int[?]',N*N) for y=0,N-1 do for x=0,N-1 do steps[y*N+x]=math.abs(x-10)+math.abs(y-20) end end
  local function rooms(x,y) return x>=8 and x<=20 and y>=18 and y<=22 or x>=21 and x<=40 and y>=23 and y<=26 end
  check('a corner stops a large creature',not L.hunt(steps,rooms,35,24,200))
  check('a wide gap lets it pass',L.hunt(steps,function(x,y) return rooms(x,y) or x==20 and y==23 end,35,24,200))
  -- A pack can draw a plan of its own. The generator refuses a plan when rock closes a way or the view. It also refuses a plan
  -- without rooms, with two stairs beside each other, or with only a long way for a large guard.
  local function own(fault) return function(b)
    b.area(32,32,14,14) b.area(32,32,2.5,10,L.POOL)
    if fault~='side rooms are absent' then b.room(11,26,4,4,'side') b.room(53,38,4,4,'side') b.way({{11,26},{20,26}},3) b.way({{53,38},{44,38}},3) end
    if fault=='only one way' then b.area(32,44,3,3,L.ROCK) elseif fault=='no view of the guard' then b.area(32,32,1,4,L.ROCK)
    elseif fault=='a large guard has no good way' then
      -- The short way in the north is one tile wide, and the wide way in the south is long.
      b.area(32,19.5,1,1.6,L.ROCK) b.area(32,44,1,3,L.ROCK) b.way({{24,44},{24,56},{40,56},{40,44}},3)
    end
    b.up,b.look,b.guard,b.down={20,32},{28,31},{35,34},fault=='the way is short' and {24,40} or {38,33}
  end end
  check('the plan of a pack',pcall(L.make,{plan=own(),rnd=math.random}))
  for _,fault in ipairs{'only one way','no view of the guard','side rooms are absent','the way is short','a large guard has no good way'} do
    local ok,why=pcall(L.make,{plan=own(fault),rnd=math.random,tries=5})
    check('the generator refuses a level: '..fault,not ok and why:find(fault,1,true),why)
  end
end

-- The trial places --------------------------------------------------------------
local cave,road,under,room,link,secret,nest,coast={},{},{},{},{},{},{560,330}
local function build(kit)
  -- The tools hide no layer of the kit.
  for _,name in ipairs{'rid','hf','terrain','height','floors','things','region','build','keepout','roadmap'} do check('the kit has the layer '..name,type(kit[name])=='cdata') end
  -- A tool names the problem when a place does not fit.
  local function fails(name,want,fn) local ok,why=pcall(fn) check('the error for '..name,not ok and tostring(why):find(want,1,true),why) end
  fails('a field on a town','touches Rowanmere',function() kit.field(262,262,6) end)
  fails('a field on an old place','covers The Rimed Hall',function() kit.field(174,98,13) end)
  fails('a cave without a name','needs a name',function() kit.dungeon{ex=262,ey=300,levels={{}}} end)
  fails('an absent look','No look has the name',function() kit.dungeon{name='X',ex=262,ey=300,door=false,levels={{look='sugar'}}} end)
  fails('an isle on the old land','has only',function() kit.isle{name='X',x=262,y=262,r=20} end)
  kit.places.dungeons[9]=nil
  -- An isle with a hidden town, an isle with a town on posts, and an isle with three regions.
  kit.isle{name='Mist Isle',x=54,y=54,r=36,like='Lantern Isles',danger=2,mount=.12}
  kit.town{name='Lowmoor',x=52,y=52,r=22,shops={'inn','goods','heal','smith'},homes=4,ring='palisade',centre='fountain',hidden=true,path=false,
    names={'Ysolt Marr','Tamsin Roe'},looks={guard='huntress'},hunts={'wolf','rat'},raiders={'orc','wolf'}}
  kit.pier(60,72,{name='Lowmoor pier',to={52,72},seller={name='Old Nab'},town=9})
  kit.arch('Mist Arch',74,40,{to={72,52}})
  kit.isle{name='Mire Isle',x=640,y=400,rx=44,ry=38,like='Night Fen',danger=3}
  kit.town{name='Postham',x=640,y=398,posts=true,wall='log',shops={'inn','goods','bank'},homes=4,centre='brazier',path=false}
  kit.isle{name='Three Lands',x=640,y=120,rx=76,ry=70,homes=true,parts={{name='Bone Plain',like='Amber Reach',danger=3,ground='dry',mount=.1},{name='Mist Hills',like='Copper Pass',danger=4,mount=.6},{name='Lantern Mire',like='Night Fen',danger=4,mount=0}},
    part=function(x,y) return y<100+math.sin(x*.11)*7 and 1 or x>640+math.sin(y*.13)*6 and 2 or 3 end}
  -- A rock in the sea without a way for a walker.
  kit.isle{name='High Nest',x=nest[1],y=nest[2],r=9,like='Copper Pass',danger=2,mount=0,flora={rubble=1},fauna={{'rat',0,1}}}
  for y=326,334 do for x=556,564 do if (x-560)^2+(y-330)^2<17 then kit.hf[kit.at(x,y)]=60 end end end
  kit.chest(nest[1],nest[2],4) kit.skip(nest[1],nest[2],'a nest')
  -- A thing with a number above 255 needs the eighth layer of the map.
  for i=#kit.K+1,300 do local t={name='spare_'..i,id=i,solid=true} kit.K[i],kit.K[t.name]=t,t end
  kit.put(nest[1]+3,nest[2],'spare_300')
  -- A cave with 5 levels and 3 ropes, a road with two doors, and a cave below an old cave.
  local x,y=kit.near(7,112,344,6)
  cave=kit.dungeon{name='The Trial Deeps',title='An old mine',ex=x,ey=y,tier=3,boss='ettin',path=true,tune='deep_song',levels={
    {plan='gorge',look='cave',title='The Split Rock',mobs={'rat','bat'},guard='orc'},
    {plan='warren',look='silk',title='The Dry Nest',mobs={'spider'},guard={'spider',2},rope=true},
    {plan='pit',look='crypt',title='The Round Grave',mobs={'skeleton'},guard='wraith',dark={.5,.1,.1},tune='grave_song'},
    {plan='halls',look='keep',title='The Moat Hall',mobs={'skeleton'},guard='gargoyle',rope=2},
    {look='roots',title='The Root Hall',mobs={'spider'},rope=true}}}
  local a,b=kit.near(2,300,120,5)
  local c,d=kit.near(4,94,130,5)
  road=kit.dungeon{name='The Trial Road',ex=a,ey=b,tier=4,path=true,look='ice',doors={{level=3,ex=c,ey=d}},levels={
    {plan='isle',look='lava',mobs={'imp'},guard='ember_golem'},
    {plan='gorge',look='mine',mobs={'orc'},guard='ogre',bridges=5,wide=true},
    {plan='warren',mobs={'frost_wolf'},guard='ice_golem'}}}
  -- The last cave has a plan of its own: a hall with a long pool, and a room on each side.
  local POOL=kit.levels.POOL
  local function pool(b)
    b.area(32,32,14,14) b.area(32,32,2.5,10,POOL)
    for _,s in ipairs{-1,1} do b.room(32+s*21,32+s*6,4,4,'side') b.way({{32+s*21,32+s*6},{32+s*12,32+s*6}},3) end
    b.up,b.look={20,32},{28,31}
    b.boss,b.guard={35,34},{35,34}
  end
  under=kit.dungeon{name='The Trial Maze',below='The Ember Stair',tier=3,boss='ettin',look='temple',levels={{plan=pool,mobs={'skeleton'}}}}
  room=kit.room{cave='Rime Vault',level=2,rx=5,ry=4}
  local p,q=kit.spot('The Trial Deeps',5,cave.levels[5].vault[1],cave.levels[5].vault[2])
  local u,v=kit.spot('The Trial Road',2,nil,nil,6)
  kit.link(p,q,u,v) link={p,q,u,v}
  -- A way can also start in an old cave. The comparison allows its ends.
  local a,b=kit.spot('Stag Hollow',2,nil,nil,6)
  local c,d=kit.spot('The Trial Maze',1,nil,nil,9)
  kit.link(a,b,c,d) secret={a,b,c,d}
  for _,c in ipairs{cave,road} do for _,l in ipairs(c.levels) do for k=1,3,2 do check('a stair keeps the view free',(link[k]-l.look[1])^2+(link[k+1]-l.look[2])^2>=12) end end end
  -- Each kind of wild place has a path, also when an altar or a pond lies in the middle.
  for k,kind in ipairs{'camp','bandits','graves','ruins','circle','farm','nest','tower','oasis'} do
    local x,y=590+(k-1)%5*24,90+math.floor((k-1)/5)*46
    kit.site(kind,x,y,'Trial '..kind,3,k==1 and {path=false} or {to={590,96}})
  end
  -- A flat place on the old land with a path.
  kit.field(154,76,13,{name='The White Lair',ground='snow'})
  kit.path(154,76,{name='The White Lair, path',bare=11})
  -- A flat place at the coast raises ground from the sea.
  local x=640 while not kit.wet(kit.at(x,146)) do x=x+1 end
  coast={x-3,146,x+3}
  kit.spawn('sea_serpent',x+7,146,1)
  kit.field(coast[1],coast[2],8,{name='The Sand Ring'})
end

-- Build it two times. The same numbers must give the same files.
TRIAL={out=tmp..'/',world=build}
local say=print
local lines={}
print=function(...) lines[#lines+1]=table.concat({...},' ') end
local function make() lines={} local ok,why=pcall(dofile,'scripts/make-thornkeep-world.lua') if not ok then say(table.concat(lines,'\n')) error(why,0) end end
local function read(name) local f=assert(io.open(tmp..'/'..name,'rb')) local s=f:read('*a') f:close() return s end
make()
local worldData,rows=read('world.bin'),read('places.lua')
make()
check('two builds are equal',worldData==read('world.bin') and rows==read('places.lua'))
-- Paths from random places cross steep hills, streams and old roads. Each one reaches a road, or its isle has no bridge.
-- No path changes a town. The world script then proves that the hero still walks to each old place.
local dig
do
  local good=0
  assert(run(('mkdir -p %q'):format(tmp..'/paths')))
  TRIAL={out=tmp..'/paths/',world=function(kit)
    -- A cave draws its random numbers from its name, so it is the same after another place. Another seed gives another cave.
    local function twin(name,n,levels,seed) return kit.dungeon{name=name,seed=seed,ex=262+n%3*9,ey=300+floor(n/3)*9,door=false,boss='ettin',look='roots',mobs={'spider'},guard='spider',levels=levels} end
    -- Count the tiles of one level that differ in two caves.
    local function count(a,b,l)
      local v,w,n=a.levels[l],b.levels[l],0
      for y=0,63 do for x=0,63 do
        local i,j=kit.at(v.x0+x,v.y0+y),kit.at(w.x0+x,w.y0+y)
        for _,name in ipairs{'terrain','floors','things','hf'} do if kit[name][i]~=kit[name][j] then n=n+1 break end end
      end end
      return n
    end
    math.randomseed(3)
    local a=twin('Twin',0,{{},{look='temple'}}) local first=kit.rnd()
    math.randomseed(3)
    local v=twin('Other',1,{{plan='pit'}}).levels[1] check('a cave leaves the numbers of the pack alone',kit.rnd()==first)
    -- The last level can have a plan with a stair down. The boss then stands in the view, and a chest stands in place of the stair.
    local c=v.chests[#v.chests]
    check('the boss of a pit stands in the view',not v.down and v.boss[1]==v.guard[1] and v.boss[2]==v.guard[2])
    check('a chest in place of the stair',kit.D.things[kit.things[kit.at(c[1],c[2])]].name=='chest' and (c[1]-v.boss[1])^2+(c[2]-v.boss[2])^2<=40 and #v.chests>=3)
    local b=twin('Twin',2,{{},{look='temple'}})
    check('a cave gets its numbers from its name',count(a,b,1)==0 and count(a,b,2)==0,count(a,b,1)..' '..count(a,b,2))
    b=twin('Twin',3,{{plan='isle',rope=true},{look='temple'}})
    check('a level does not change another level',count(a,b,1)>1000 and count(a,b,2)==0,count(a,b,1)..' '..count(a,b,2))
    b=twin('Twin',4,{{},{look='temple',seed=5}},2)
    check('a seed gives another cave',count(a,b,1)>1000 and count(a,b,2)>100,count(a,b,1)..' '..count(a,b,2))
    -- Creatures from the rooms keep a stair without a guard of its own.
    local c=kit.dungeon{name='Den',ex=262,ey=330,door=false,look='roots',levels={{mobs={'rat','bat'}},{mobs={'rat'},guard=false},{mobs={'rat','bat'},guard='orc'},{}}}
    local function guards(l) local s,g={},c.levels[l].guard for _,q in ipairs(kit.places.spawns) do if q.x==g[1] and q.y==g[2] and q.t==600 then s[#s+1]=q.k..' '..q.n end end return table.concat(s,', ') end
    check('a guard from the rooms',guards(1)=='bat 2',guards(1))
    check('a stair without a guard',guards(2)=='',guards(2))
    check('a guard with a name',guards(3)=='orc 1',guards(3))
    -- A wild region has the plants and the ore of an old one, but not its weather.
    local a,b=kit.newRegion{name='Wild Land',like='Frostmark',wild=true},kit.newRegion{name='Cold Land',like='Frostmark'}
    local l=kit.places.regions
    check('a wild region',l[a].like==nil and l[l[b].like].name=='Frostmark' and kit.kin[a]==l[b].like and kit.flora[a]==kit.flora[b])
    -- A lake covers an old dig place. The place moves to dry ground.
    for n,q in ipairs(kit.places.digs) do
      local x,y=q[1],q[2]
      if not dig and pcall(kit.field,x,y,4,{name='Lake'}) then dig={n,x,y} for v=y-3,y+3 do for u=x-3,x+3 do kit.terrain[kit.at(u,v)]=kit.T.water end end end
    end
    -- A pack can send the serpents of a bay away. The comparison allows it.
    local before=#kit.places.spawns
    kit.chase(540,440,600,500) check('no serpent stays in the bay',#kit.places.spawns<before)
    -- Two wild places without a name differ.
    local function graves() local x,y=kit.near(1,262,330,9) kit.site('graves',x,y,nil,nil,{path=false}) local s={} for b=-7,7 do for c=-7,7 do s[#s+1]=kit.things[kit.at(x+c,y+b)] end end return table.concat(s,' ') end
    local one=graves() check('two places without a name differ',one~=graves())
    local size=kit.D.W*kit.D.LAND
    local towns={} for _,name in ipairs{'terrain','floors','things','build'} do local wide=name=='things' towns[name]=ffi.new(wide and 'uint16_t[?]' or 'uint8_t[?]',size) ffi.copy(towns[name],kit[name],wide and size*2 or size) end
    local ground={} for i=0,size-1 do if kit.region[i]>100 or kit.build[i]>0 then ground[i]=kit.hf[i] end end
    kit.isle{name='Hill Isle',x=640,y=130,rx=80,ry=90,like='Copper Pass',danger=3,mount=.7}
    math.randomseed(3) kit.town{name='Hilltown',x=640,y=130,r=24,path=false}
    first=kit.rnd() math.randomseed(3) kit.town{name='Daleham',x=640,y=190,homes=2,path=false}
    check('a town leaves the numbers of the pack alone',kit.rnd()==first)
    math.randomseed(1)
    for n=1,160 do
      local x,y
      for _=1,400 do
        local a,b=math.random(30,490),math.random(30,490) if n>90 then a,b=math.random(565,715),math.random(45,215) end
        local i=kit.at(a,b)
        if kit.rid[i]>0 and kit.region[i]<100 and kit.keepout[i]==0 and kit.free(a,b) then x,y=a,b break end
      end
      if x and pcall(kit.field,x,y,3,{name='Spot '..n}) then
        local ok,why=pcall(kit.path,x,y,{name='Spot '..n})
        check('the path '..n,ok or tostring(why):find('needs a bridge',1,true),why)
        if ok then good=good+1 end
      end
    end
    for i,high in pairs(ground) do
      if high~=kit.hf[i] then error('FAILED: a path moves the ground of a town at '..i%kit.D.W..','..floor(i/kit.D.W),0) end
      for name,l in pairs(towns) do if l[i]~=kit[name][i] then error('FAILED: a path changes the '..name..' of a town at '..i%kit.D.W..','..floor(i/kit.D.W),0) end end
    end
  end}
  make()
  check('most places have a path',good>110,good)
end
-- The old land alone, without a place of the trial or of a pack.
folder(tmp..'/plain')
TRIAL={out=tmp..'/plain/',world=function() end}
make()
print=say
TRIAL=nil

-- The comparison with the old land accepts the trial map, and it finds a change outside the new places.
folder(tmp)
package.path=tmp..'/?.lua;'..root..'?.lua;'..base
package.loaded.places,package.loaded.defs=nil,nil
local D,P=require 'defs',require 'places'
local W,LAND,SLOT=D.W,D.LAND,D.SLOT
local function layers(data)
  local out,p={},1
  for n=1,8 do
    if p>#data then break end
    local a,b,c=data:byte(p,p+2)
    local size=a*65536+b*256+c
    local l,k=ffi.new('uint8_t[?]',W*D.H),0
    for i=p+3,p+2+size,2 do local r,t=data:byte(i,i+1) ffi.fill(l+k,r,t) k=k+r end
    out[n]=l p=p+3+size
  end
  return out
end
local function pack(l)
  local parts={}
  for n=1,#l do
    local o,i,a={},0,l[n]
    while i<W*D.H do local v,k=a[i],1 while i+k<W*D.H and k<255 and a[i+k]==v do k=k+1 end o[#o+1]=string.char(k,v) i=i+k end
    local s=table.concat(o)
    parts[n]=string.char(floor(#s/65536),floor(#s/256)%256,#s%256)..s
  end
  return table.concat(parts)
end
do
  local function compare(dir) return run(('luajit scripts/compare-thornkeep-world.lua %q %q > /dev/null'):format(tmp..'/plain',dir)) end
  check('the comparison accepts the new places',compare(tmp))
  check('the map of the game has the old land. If not, run scripts/make-thornkeep-world.lua again',compare('games/thornkeep'))
  -- The dig place below the new lake has a new place and its old number.
  folder(tmp..'/paths')
  local moved=dofile(tmp..'/paths/places.lua').digs[dig[1]]
  check('a dig place leaves the lake',(moved[1]-dig[2])^2+(moved[2]-dig[3])^2>9,moved[1]..','..moved[2])
  check('the comparison accepts paths, regions and a moved dig place',compare(tmp..'/paths'))
  assert(run(('rm -r %q'):format(tmp..'/paths')))
  local bad=tmp..'/bad'
  assert(run(('mkdir -p %q && cp %q/*.lua %q'):format(bad,tmp,bad)))
  local function write(name,s) local f=assert(io.open(bad..'/'..name,'wb')) f:write(s) f:close() end
  local l=layers(worldData)
  l[1][300*W+300]=l[1][300*W+300]%5+3
  write('world.bin',pack(l))
  check('the comparison finds one changed tile',not compare(bad))
  write('world.bin',worldData)
  check('the comparison accepts the same map again',compare(bad))
  write('places.lua',(rows:gsub('{name="Rowanmere Arch",x=(%d+)','{name="Rowanmere Arch",x=9')))
  check('the test changes an arch',(rows:find('name="Rowanmere Arch",x=')))
  check('the comparison finds a moved arch',not compare(bad))
  -- A version can give new numbers to its floors.
  write('places.lua',rows)
  local f=assert(io.open(root..'defs.lua')) local defs=f:read('*a') f:close()
  write('defs.lua',(defs:gsub("D%.floors={","D.floors={'glass',")))
  check('the comparison finds a floor with a wrong number',not compare(bad))
  l=layers(worldData)
  for i=0,W*D.H-1 do if l[3][i]>0 then l[3][i]=l[3][i]+1 end end
  write('world.bin',pack(l))
  check('the comparison knows a floor by its name',compare(bad))
  assert(run(('rm -r %q'):format(bad)))
end

-- A tile without a floor shows the ground of its four corners. Beside a pool in a cave, no corner shows the rock below a floor.
do
  local l,n=layers(worldData),0
  local wet={[D.t.water]=true,[D.t.murk]=true,[D.t.lava]=true}
  for y=LAND,D.H-2 do for x=0,W-2 do
    local i=y*W+x
    if l[3][i]==0 and l[4][i]==0 and l[1][i]>0 then
      local pool=false
      for _,s in ipairs{0,1,W,W+1} do if wet[l[1][i+s]] then pool=true end end
      if pool then n=n+1 for _,s in ipairs{1,W,W+1} do if l[3][i+s]>0 and l[1][i+s]==D.t.rock then error('FAILED: rock shows at the pool at '..x..','..y,0) end end end
    end
  end end
  check('the caves have pools',n>100,n)
end

-- Play on the trial map -----------------------------------------------------------
-- A field at the coast is dry, its new ground belongs to the region, and no serpent swims beside it.
local World=require 'world'
World.load(worldData)
do
  local l,x,y,shore,rows=layers(worldData),coast[1],coast[2],{},0
  local id=l[5][y*W+x]
  check('the coast has a region',P.regions[id] and P.regions[id].like,id)
  for v=y-8,y+8 do for u=x-8,x+8 do if (u-x)^2+(v-y)^2<=64 then
    check('the field at the coast is dry',l[1][v*W+u]~=D.t.water and World.clear(u+.5,v+.5,.3),u..','..v)
    check('the new ground belongs to the region',l[5][v*W+u]==id,l[5][v*W+u])
  end end end
  for v=y-6,y+6 do local u=x+6 while l[1][v*W+u]~=D.t.water do u=u+1 end if not shore[u-x] then shore[u-x],rows=true,rows+1 end end
  check('the shore is uneven',rows>=3,rows)
  for _,s in ipairs(P.spawns) do if s.k=='sea_serpent' and (s.x-x)^2+(s.y-y)^2<900 then
    for b=-2,2 do for a=-2,2 do check('no serpent swims beside the field',l[1][(s.y+b)*W+s.x+a]==D.t.water,s.x..','..s.y) end end
  end end
end
local X=require 'data'
local G,M=require 'game',require 'deeds'
G.open=function() end
local h
local function new() math.randomseed(11) G.new(1,{name='Test'}) h=G.hero h.won=true for k in pairs(h.skills) do h.skills[k]=90 end h.base.might=90 G.recalc() h.hp=h.max return h end
local function clean() G.mobs,G.bodies,G.shots,G.zones={},{},{},{} G.spawnT=1e9 G.raidT=1e9 G.nightT=1e9 end
local function near(x,y) return (h.x-x-.5)^2+(h.y-y-.5)^2<9 end
new()
check('nine and ten towns',#P.towns==10 and P.towns[9].name=='Lowmoor' and P.towns[10].name=='Postham')
check('eleven caves',#P.dungeons==11)
check('a thing with a number above 255',World.thing[World.at(nest[1]+3,nest[2])]==300,World.thing[World.at(nest[1]+3,nest[2])])

-- The generator and the map agree on each tile. So the checks of the generator are true on the map.
for _,c in ipairs{cave,road,under} do for l,v in ipairs(c.levels) do
  local n=0
  for y=0,SLOT-1 do for x=0,SLOT-1 do
    local i=(v.y0+y)*W+v.x0+x
    if not (World.thing[i]>0 and D.things[World.thing[i]].solid) and (World.block[i]==0)~=v.free(x,y) then n=n+1 end
  end end
  check('the tiles of '..c.row.name..' '..l,n==0,n)
end end

-- Each stair, door, rope and link leads to its other end, and back.
local function enter(x,y) G.enter(x,y) return h end
for n=9,11 do
  local d=P.dungeons[n]
  enter(d.ex,d.ey)
  local a,l=World.level(h.x,h.y)
  check('the door of '..d.name,a==d and l==1 and near(d.levels[1].ux,d.levels[1].uy))
  for k=1,#d.levels-1 do
    enter(d.levels[k].dx,d.levels[k].dy)
    a,l=World.level(h.x,h.y)
    check('the stair down of '..d.name..' '..k,a==d and l==k+1,l)
    check('the hero stands free in '..d.name..' '..l,World.clear(h.x,h.y,.26))
  end
  for k=#d.levels,2,-1 do
    enter(d.levels[k].ux,d.levels[k].uy)
    a,l=World.level(h.x,h.y)
    check('the stair up of '..d.name..' '..k,a==d and l==k-1 and near(d.levels[k-1].dx,d.levels[k-1].dy))
  end
  enter(d.levels[1].ux,d.levels[1].uy)
  check('the way out of '..d.name,(h.x-d.ex-.5)^2+(h.y-d.ey-.5)^2<30 and World.together(h.x,h.y,d.ex,d.ey),h.x..' '..h.y)
end
do
  local d=P.dungeons[11]
  local host,l=World.level(d.ex,d.ey)
  check('a cave below another cave',host.name=='The Ember Stair' and l==3)
  check('a cave with one level needs no number',G.levelName(d,1)==nil)
  local q=P.dungeons[10].doors[1]
  enter(q.x,q.y)
  local a,b=World.level(h.x,h.y)
  check('the second door',a==P.dungeons[10] and b==3)
  enter(q.tx,q.ty)
  check('the second door leads out',h.y<LAND and near(q.x,q.y+2))
  enter(link[1],link[2]) a,b=World.level(h.x,h.y) check('a link',a==P.dungeons[10] and b==2)
  enter(link[3],link[4]) a,b=World.level(h.x,h.y) check('a link back',a==P.dungeons[9] and b==5)
  enter(secret[1],secret[2]) a,b=World.level(h.x,h.y) check('a way from an old cave',a==P.dungeons[11] and b==1)
  enter(secret[3],secret[4]) a,b=World.level(h.x,h.y) check('a way back to the old cave',a.name=='Stag Hollow' and b==2,a.name)
  -- The maps of the land show a goal in a cave at the closest door.
  local v=P.dungeons[10].levels
  a,b=World.door(v[3].ux,v[3].uy) check('the second door is closer to the last level',a==q.x and b==q.y)
  a,b=World.door(v[1].ux,v[1].uy) check('the first door is closer to the first level',a==P.dungeons[10].ex and b==P.dungeons[10].ey)
  a,b=World.door(d.levels[1].ux,d.levels[1].uy) check('the door of a cave below another cave',a==host.ex and b==host.ey)
end

-- A rope leads down only after the hero climbs it from below. A save keeps it.
do
  local d=P.dungeons[9]
  check('three ropes',#d.ropes==3)
  for _,q in ipairs(d.ropes) do
    local what='the rope of level '..q.level
    local top,low=World.at(q.tx,q.ty),World.at(q.x,q.y)
    check(what..' hangs there',D.things[World.thing[low]].name=='rope' and D.things[World.thing[top]].name=='shaft')
    G.travel(q.tx+1,q.ty+1,true)
    local x,y=h.x,h.y
    enter(q.tx,q.ty)
    check(what..' is closed from above',h.x==x and h.y==y)
    -- The label of the action button names the climb.
    h.x,h.y=q.x+1.2,q.y+1.2 G.mobs={} G.findFocus()
    check(what..' has a label',G.focus and G.focus.label=='Climb' and G.focus.tx==q.x,G.focus and G.focus.label)
    enter(q.x,q.y)
    local a,l=World.level(h.x,h.y)
    check(what..' leads up',(q.to==0 and h.y<LAND or a==d and l==q.to) and (h.x-q.tx-.5)^2+(h.y-q.ty-.5)^2<9)
    check(what..' shows in its shaft',D.things[World.thing[top]].name=='shaft_open')
    enter(q.tx,q.ty)
    a,l=World.level(h.x,h.y)
    check(what..' leads down',a==d and l==q.level)
  end
  local text=M.pack()
  World.load(worldData)
  check('a new map has closed shafts',D.things[World.thing[World.at(d.ropes[1].tx,d.ropes[1].ty)]].name=='shaft')
  M.unpack(M.parse(text)) h=G.hero
  for _,q in ipairs(d.ropes) do check('a save keeps the rope',h.ropes[q.key] and D.things[World.thing[World.at(q.tx,q.ty)]].name=='shaft_open') end
  World.load(worldData)
  local s=M.parse(text) s.hero.ropes='broken' M.unpack(s) h=G.hero
  check('a save with a broken list of ropes',h.ropes==nil)
  check('a lever can hang a rope',G.hangRope('The Trial Deeps',4) and h.ropes['The Trial Deeps:4'] and not G.hangRope('The Trial Deeps',3))
end

-- The banner, the light and the tune of a level.
do
  clean()
  local d=P.dungeons[9]
  local v=d.levels[3]
  G.travel(v.ux+1,v.uy+1,true) G.visit()
  check('the banner',G.where=='The Trial Deeps' and G.part=='Level 3 of 5: The Round Grave' and G.level==3,G.part)
  local c={} G.ambient(c)
  check('the light of the level',abs(c[1]-.59)<.01 and abs(c[2]-.19)<.01,c[1])
  check('the tune of the level',World.tune(h.x,h.y)=='grave_song')
  v=d.levels[2] G.travel(v.ux+1,v.uy+1,true) G.ambient(c)
  check('another level has another light',abs(c[1]-.59)>.1)
  check('the tune of the cave',World.tune(h.x,h.y)=='deep_song')
  h.found={} G.travel(d.ex,d.ey+4,true) G.visit()
  check('the hero finds the door',h.found[9])
  h.found={} local q=P.dungeons[10].doors[1] G.travel(q.x,q.y+4,true) G.visit()
  check('the hero finds the second door',h.found[10])
end

-- Creatures stay in the level of the hero, and a guard walks around a gorge or a pool.
do
  local seen=0
  for n,c in ipairs{cave,road,under} do for l,v in ipairs(c.levels) do
    clean()
    G.travel(v.up[1]+1,v.up[2]+1,true)
    local x0,y0,x1,y1=World.bounds(h.x,h.y)
    for _,s in ipairs(P.spawns) do s.alive,s.ready=nil,nil end
    for _=1,3 do G.populate(true) end
    for _,m in ipairs(G.mobs) do seen=seen+1 check('a creature lives in the level',m.x>=x0 and m.x<=x1+1 and m.y>=y0 and m.y<=y1+1 and World.free(m.x,m.y),m.name) end
    clean()
    if not v.boss or v.down then
      h.x,h.y=v.look[1]+.5,v.look[2]+.5
      local direct=World.straight(h.x,h.y,v.guard[1]+.5,v.guard[2]+.5)
      check('a gorge or a pool lies before the guard',not direct)
      check('the hero sees the guard',World.sight(h.x,h.y,v.guard[1]+.5,v.guard[2]+.5))
      h.hp,h.max=1e6,1e6
      local m=G.spawn('orc',v.guard[1]+.5,v.guard[2]+.5,{target=h,alert=6})
      m.hp,m.max=1e6,1e6
      local t=0
      while t<40 and G.dist(m,h)>2 do
        for _=1,15 do G.updateMob(m,1/30) G.time=G.time+1/30 end
        t=t+.5
      end
      check(('the guard of cave %d, level %d reaches the hero'):format(n,l),G.dist(m,h)<=2,G.dist(m,h))
    end
  end end
  check('creatures live in the caves',seen>40,seen)
  -- The hunt around a gorge goes on when the creature is far from the hero. It ends when the hero sneaks away.
  local v=cave.levels[1]
  for _,sneak in ipairs{false,true} do
    clean()
    h.x,h.y=v.look[1]+.5,v.look[2]+.5
    local m=G.spawn('orc',v.guard[1]+.5,v.guard[2]+.5,{target=h,alert=6}) m.hp,m.max=1e6,1e6
    local function pass(seconds) for _=1,seconds*30 do if G.dist(m,h)>2 then G.updateMob(m,1/30) end G.time=G.time+1/30 end end
    for _=1,20 do if not m.hunt then pass(.5) end end
    local far,room=0 for _,q in ipairs(v.rooms) do local d=(q.x-m.x)^2+(q.y-m.y)^2 if d>far then far,room=d,q end end
    h.x,h.y=room.x+.5,room.y+.5
    pass(2)
    check('a hunt from far away',far>300 and m.hunt and G.dist(m,h)>m.def.sight+8,G.dist(m,h))
    if sneak then h.sneak=true pass(1) h.sneak=nil end
    pass(35)
    check(sneak and 'the hunt ends when the hero sneaks away' or 'the hunt goes on',(G.dist(m,h)<=2)==not sneak and (m.hunt==nil)==sneak,G.dist(m,h))
  end
  h.hp,h.max=87,87 G.recalc()
end

-- Towns: jobs never lead to a hidden town, and a new town has jobs and raiders of its own.
do
  clean()
  h.towns={} h.quests={}
  for day=1,40 do G.clock=day*G.DAY G.jobs={} for t=1,8 do for _,q in ipairs(M.jobs(t)) do check('no job leads to a hidden town',q.toTown~=9) end end end
  G.jobs={}
  local jobs=M.jobs(9)
  check('the board of a new town',#jobs==5 and jobs[1].kind=='hunt' and (jobs[1].mob=='wolf' or jobs[1].mob=='rat'))
  G.travel(52,55,true) G.visit()
  check('the hero finds the town',h.towns[9])
  G.clock=12*60 clean()
  check('a raid comes to the new town',G.raid(true)~=false and #G.mobs>0)
  local ok=true for _,m in ipairs(G.mobs) do if m.side=='foe' and m.mob~='orc' and m.mob~='wolf' then ok=false end end
  check('the raiders of the town',ok)
  check('the town borrows its weather',World.land(52,55)==11)
  check('a land borrows its weather',World.land(640,80)==8,World.land(640,80))
  local smith,seller for _,p in ipairs(P.people) do if p.town==9 and p.role=='smith' then smith=p elseif p.name=='Old Nab' then seller=p end end
  check('the people of the town',smith and seller and seller.role=='boat')
end

-- Houses: nobody builds on a new place, but a new isle can be open for houses.
do
  clean()
  local plan for id in pairs(X.houses) do if not plan or id<plan then plan=id end end
  local ok,why=M.canBuild(plan,150,72)
  check('nobody builds in the lair',not ok and why=='Nobody may build here.',why)
  local free=0
  for y=60,180,3 do for x=575,705,3 do if M.canBuild(plan,x,y) then free=free+1 end end end
  check('the open isle has places for houses',free>8,free)
  for y=20,90,3 do for x=20,90,3 do check('nobody builds on the closed isle',not M.canBuild(plan,x,y)) end end
end

-- A save of the older map: its house, its boat and its hero stand where a new place is now.
do
  clean()
  G.travel(300,300,true)
  h.pack={} h.bank={} h.bankGold=5
  local plan='cottage' if not X.houses[plan] then for id in pairs(X.houses) do plan=id break end end
  local station,cost for id,t in pairs(X.stationThings) do station,cost=t[1],t[2] break end
  G.houses={}
  G.boats={{x=640.5,y=120.5},{x=520.5,y=260.5}}
  local s=M.parse(M.pack())
  s.houses={{plan=plan,x=150,y=74,store={{id='iron',n=30},{id='log',n=7}},add={station}}}
  s.hero.x,s.hero.y,s.hero.boat=640.5,400.5,true
  World.load(worldData)
  M.unpack(s) h=G.hero
  check('the house is gone',#G.houses==0)
  local deed for _,it in ipairs(h.pack) do if (X.items[it.id] or {}).house==plan then deed=true end end
  check('the hero has the deed',deed)
  local bank={} for _,it in ipairs(h.bank) do bank[it.id]=(bank[it.id] or 0)+(it.n or 1) end
  check('the bank has the goods',bank.iron==30 and bank.log==7,(bank.iron or 0)..' '..(bank.log or 0))
  check('the bank has the price of the stations',h.bankGold==5+cost,h.bankGold)
  check('the boats lie on the water',#G.boats==2 and World.clear(G.boats[1].x,G.boats[1].y,.26,true) and G.boats[2].x==520.5)
  check('the hero is free',World.clear(h.x,h.y,.26,h.boat) and (h.x-640.5)^2+(h.y-400.5)^2<2500,h.x..' '..h.y)
  -- The bank also takes the deed when the pack is full.
  h.pack={} while G.add(G.item('plate',1,{mat='iron',q=0})) and #h.pack<200 do end
  s=M.parse(M.pack()) s.houses={{plan=plan,x=150,y=74,store={},add={}}}
  World.load(worldData) M.unpack(s) h=G.hero
  deed=nil for _,l in ipairs{h.pack,h.bank} do for _,it in ipairs(l) do if (X.items[it.id] or {}).house==plan then deed=true end end end
  check('a full pack does not lose the deed',deed and #h.pack<=G.SLOTS,#h.pack)
end

-- The side room in the old cave has a way to the stair, and the high nest has none.
do
  local v=P.dungeons[5].levels[2]
  local seen,q={},{{v.ux+1,v.uy+1}}
  seen[World.at(v.ux+1,v.uy+1)]=true
  local k=1
  while q[k] do local x,y=q[k][1],q[k][2] k=k+1 for _,s in ipairs{{1,0},{-1,0},{0,1},{0,-1}} do local a,b=x+s[1],y+s[2] local i=World.at(a,b) if not seen[i] and World.block[i]==0 then seen[i]=true q[#q+1]={a,b} end end end
  local n=0
  for y=room.y-room.ry,room.y+room.ry do for x=room.x-room.rx,room.x+room.rx do if seen[World.at(x,y)] then n=n+1 end end end
  check('the side room',n>60,n)
  check('the nest is closed',World.block[World.at(nest[1]-4,nest[2])]==1)
end

assert(guard)
print('thornkeep tools: '..passed..' checks passed')
