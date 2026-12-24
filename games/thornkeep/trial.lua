-- Measure the speed of the game in fixed scenes. Normal play never loads this file.
-- scripts/measure-thornkeep.sh sets these variables, starts the game and prints the report as tables:
--   THORNKEEP_TRIAL    the names of the scenes, such as town,raid, or all
--   THORNKEEP_REPORT   the file for the report. Without it, the report goes to standard output only.
--   THORNKEEP_SECONDS  the length of each scene, in place of 10 seconds
--   THORNKEEP_SIZE     the size of the picture, such as 720x720 for a view of 360x360
--   THORNKEEP_FAST     1 skips the waits. The clock of the game then jumps over them, so the report stays the same.
--   THORNKEEP_PICTURE  a folder that gets one picture of each scene
-- Each scene starts in a new realm with the same random numbers, and each frame moves the realm by the same time.
-- So two runs on one device show the same frames, also after a change that only makes the game faster.
local ffi=require 'ffi'
local function env(name) local v=os.getenv(name) return v~='' and v or nil end
local g,fs=love.graphics,love.filesystem
local floor,ceil,min,max,abs,sin,cos,pi=math.floor,math.ceil,math.min,math.max,math.abs,math.sin,math.cos,math.pi
local STEP,WARM,SEED=1/60,120,7      -- The time of one frame, the frames before the measurement, and the random seed.
local LATE,PICTURES=1,20             -- The limits: late frames in percent, and new pictures of a figure in one second.
local RATE=.98                       -- The least part of the frame rate. Each frame can be a little too long, and then no frame counts as late.
local OTHERS=10                      -- Other programs disturb a measurement when they use more than this part of the processor in percent.
local quadLimits={{320*240,2200},{360*360,3000}}

-- The saves and the settings of the player stay in their own folder.
fs.setIdentity('romakase-thornkeep-trial')
for _,name in ipairs{'realm.sav','realm.bak','realm.card','options.txt'} do fs.remove(name) end
love.audio.setVolume(0)

-- The report --------------------------------------------------------------------
-- A line with # is a note, a line with ! is a broken limit, and the other lines are a table with a head.
local report,target={},env 'THORNKEEP_REPORT'
local function say(s) report[#report+1]=s print(s) io.stdout:flush() end
-- Write the file after each scene, so that a crash keeps the scenes before it.
local function save()
  if not target then return end
  local f=assert(io.open(target,'w'))
  f:write(table.concat(report,'\n'),'\n') f:close()
end
-- An error ends the trial. Without a new loop, the program ends with the exit code 1.
love.errorhandler=function(m)
  say(('! '..debug.traceback('error: '..tostring(m),2)):gsub('\n','\n# ')..'')
  save()
end
local function read(path)
  local f=io.open(path)
  if not f then return end
  local s=f:read '*l' f:close()
  return s and s:gsub('%z','')..''
end

-- Return the ticks of all processors, the ticks without work, and the ticks of this program. The rest belongs to other programs.
local function ticks()
  local all,idle,own,k=0,0,0,0
  for v in (read '/proc/stat' or ''):gmatch '%d+' do
    k=k+1
    if k<9 then all=all+v end
    if k==4 or k==5 then idle=idle+v end
  end
  k=0
  -- The name of a program can hold spaces, so count the fields after it.
  local rest=(read '/proc/self/stat' or ''):gsub('^.*%) ','')
  for v in rest:gmatch '%S+' do k=k+1 if k==12 or k==13 then own=own+v end end
  return all,idle,own
end

-- The clock ----------------------------------------------------------------------
-- Without the waits, the clock jumps over each of them. The game and the report then see the times of a normal run.
local now=love.timer.getTime
local fast=env 'THORNKEEP_FAST'=='1'
if fast then
  local real,skipped=now,0
  now=function() return real()+skipped end
  love.timer.getTime=now
  love.timer.sleep=function(t) skipped=skipped+t end
end
-- Each part of a frame adds its time to cost. ready is the end of the work, and shown is the end of present.
local parts={'rules','figures','scenery','interface','show','sleep'}
local cost={}
for _,k in ipairs(parts) do cost[k]=0 end
local ready,shown=0,0
local function clock(t,name,part)
  local f=t[name]
  t[name]=function(...) local a=now() local x,y=f(...) cost[part]=cost[part]+now()-a return x,y end
end
clock(love.timer,'sleep','sleep')
local update=love.update
love.update=function() local a=now() update(STEP) cost.rules=now()-a end

-- The size of the picture ------------------------------------------------------------
-- The window of a handheld always fills the display. A canvas then takes the place of a window of another size.
local surface
local present,setCanvas,getDimensions=g.present,g.setCanvas,g.getDimensions
g.setCanvas=function(a,...) if a then return setCanvas(a,...) end return setCanvas(surface) end
g.present=function()
  ready=now()
  if surface then
    setCanvas()
    g.push 'all' g.reset()
    local w,h=getDimensions()
    local k=min(w/surface:getWidth(),h/surface:getHeight())
    g.setBlendMode('replace','premultiplied')
    g.draw(surface,w/2,h/2,0,k,k,surface:getWidth()/2,surface:getHeight()/2)
    g.pop()
  end
  present()
  shown=now()
  cost.show=shown-ready
end
do
  local w,h=(env 'THORNKEEP_SIZE' or ''):match '^(%d+)x(%d+)$'
  w,h=tonumber(w),tonumber(h)
  local ok,driver=pcall(function() return ffi.string(ffi.C.SDL_GetCurrentVideoDriver()) end)
  if w and ok and driver=='offscreen' then love.window.setMode(w,h,{fullscreen=false})
  elseif w then
    surface=g.newCanvas(w,h)
    surface:setFilter('linear','linear')
    g.getDimensions=function() return w,h end
    local draw=love.draw
    love.draw=function() setCanvas(surface) g.clear(0,0,0) draw() end
  end
end

-- The input ----------------------------------------------------------------------
-- The scene holds and presses the keys. A person can only stop the trial, with Escape or with Back and Start.
local keys={}
local pressed,released=love.keypressed,love.keyreleased
for _,name in ipairs{'keyreleased','gamepadreleased','gamepadaxis','joystickadded','focus'} do love[name]=nil end
love.keypressed=function(k) if k=='escape' then love.event.quit(1) end end
love.gamepadpressed=function(j) if j:isGamepadDown 'back' and j:isGamepadDown 'start' then love.event.quit(1) end end
love.joystick.getJoysticks=function() return {} end
love.keyboard.isDown=function(...) for i=1,select('#',...) do if keys[(select(i,...))] then return true end end return false end
-- LÖVE stops at an event without a handler. This event only wakes a menu.
love.handlers.trial=function() end

-- The tools for a scene -------------------------------------------------------------
-- A pack adds its scenes in the function trial(T):
--   function M.trial(T)
--     T.scene('deep','a daemon and 4 imps in a cave',function()
--       T.cave('The Ember Stair',3) T.alone() T.creatures('daemon') T.creatures('imp',4)
--       return T.fight()
--     end)
--   end
-- The function prepares the realm. It can return a second function, which runs before each frame and gets the seconds since the start.
local G,M,U,X,D,World,Stage,R,Meter,A
local T={}
local scenes,order={},{}
local current
-- windows=true in o lets a window stay open. In the other scenes, the trial closes each window.
function T.scene(name,text,prepare,o)
  -- A second scene with one name would replace the first one, and its numbers would no longer compare with older versions.
  if scenes[name] then error('two scenes have the name '..name) end
  order[#order+1]=name
  scenes[name]={name=name,text=text,prepare=prepare,windows=o and o.windows}
end
function T.note(s) say('# '..current.name..': '..s) end
-- Bring the hero to an open place near a point.
function T.go(x,y) G.travel(x,y,true) G.fade,G.whereT=0,nil return G.hero end
-- Bring the hero into a level of a cave, near its lord or its upper stairs.
function T.cave(name,level)
  for _,d in ipairs(World.places.dungeons) do
    if d.name==name then local l=assert(d.levels[level],name..' has no level '..tostring(level)) return T.go(l.bx or l.ux,l.by or l.uy) end
  end
  error('no cave with the name '..name)
end
-- The hour and the weather stay as they are until the end of the scene.
function T.hour(h) G.clock=h*60 current.clock=G.clock end
function T.weather(kind) local w=G.weather require 'sky'.load(w,{kind=kind,t=300,land=w.land}) w.t=1e9 end
-- Send all people and creatures away. Only the creatures of the scene stay.
function T.alone()
  for i=#G.mobs,1,-1 do G.drop(G.mobs[i]) G.mobs[i]=nil end
  G.bodies,G.shots,G.zones,G.spawnT={},{},{},1e9
end
-- Put creatures around the hero, the first ones next to him. They attack, and no blow kills them. o holds more fields for them.
function T.creatures(id,count,o)
  local h,c=G.hero,assert(X.creatures[id],'no creature with the name '..id)
  for _=1,count or 1 do
    local k=current.crowd+1
    current.crowd=k
    local a,r=k*2.4,1.4+.95*math.sqrt(k)
    local x,y=G.place(h.x+cos(a)*r,h.y+sin(a)*r)
    local m=G.spawn(id,x,y,{alert=1e9,target=h,hp=1e6,max=1e6,angry=c.side~='foe' and c.side~='hunter' and h or nil})
    if o then for q,v in pairs(o) do m[q]=v end end
  end
end
-- The keys have the names of the keyboard, such as z for the action button.
function T.press(k) if not keys[k] then keys[k]=true pressed(k,k,false) end end
function T.release(k) if keys[k] then keys[k]=nil released(k) end end
function T.tap(k) T.press(k) T.release(k) end
-- Walk in one of 8 directions of the map. 0 is the lower right of the picture, and the numbers go clockwise. nil stops the hero.
local ways={[0]={'right','down'},{'down'},{'left','down'},{'left'},{'left','up'},{'up'},{'right','up'},{'right'}}
local sides={'up','down','left','right'}
function T.walk(way)
  local w=way and ways[way]
  for i=1,4 do
    local k=sides[i]
    if w and (w[1]==k or w[2]==k) then T.press(k) else T.release(k) end
  end
end
-- Put armour or a weapon on the hero.
function T.wear(id,mat) G.hero.gear[X.items[id].slot]=G.item(id,1,{mat=mat}) G.recalc() G.hero.dirty=true end
-- Start a spell now. The hero gets the spell and all that it needs. With a focus of 150, no blow breaks it off.
function T.cast(id)
  local h,s=G.hero,X.spell[id]
  h.spells[id],h.skills.sorcery,h.skills.focus=true,100,150
  for _,p in ipairs(s.parts) do local n=p[2]-G.count(p[1]) if n>0 then G.give(p[1],n) end end
  h.mana,h.casting,h.swingT,h.cool=h.maxMana,nil,nil,0
  G.cast(id)
end
-- Return the names of all spells that can hit more than one foe.
function T.areas() local l={} for _,s in ipairs(X.spells) do if s.aim=='area' or s.burst then l[#l+1]=s.id end end return l end
-- Fight in the middle of the crowd. The hero turns, strikes and casts.
function T.fight()
  local spells,i,at=T.areas(),0,0
  return function(t)
    if t<at or G.hero.casting then return end
    i,at=i+1,t+.7
    T.walk(i*3%8)
    if i%2==0 then T.cast(spells[i/2%#spells+1]) else G.attack() end
  end
end
-- Find a way over open ground from one tile to another. Without a goal, it leads to the farthest place of the region.
local from,queue
local dx,dy={1,0,-1,0,1,-1,-1,1},{0,1,0,-1,1,1,-1,-1}
function T.path(x0,y0,x1,y1)
  local W,H=D.W,D.H
  local block,region=World.block,World.region
  from,queue=from or ffi.new('int32_t[?]',W*H),queue or ffi.new('int32_t[?]',W*H)
  ffi.fill(from,W*H*4,255)
  local first,goal=floor(y0)*W+floor(x0),x1 and floor(y1)*W+floor(x1)
  local a,b,i=0,1,first
  queue[0],from[first]=first,first
  while a<b do
    i=queue[a] a=a+1
    if i==goal then break end
    for k=1,8 do
      local j=i+dy[k]*W+dx[k]
      if from[j]<0 and block[j]==0 and (goal or region[j]==region[first]) and (k<5 or block[i+dx[k]]==0 and block[i+dy[k]*W]==0) then from[j]=i queue[b]=j b=b+1 end
    end
  end
  assert(not goal or i==goal,'no way over open ground')
  local back,list={},{}
  while i~=first do back[#back+1]=i i=from[i] end
  for k=#back,1,-1 do list[#list+1]=back[k] end
  return list
end
-- Lead the hero along a way and back again.
function T.follow(list)
  local W,k,on,wait=D.W,1,1,0
  return function()
    local h=G.hero
    for _=1,4 do
      local x,y=list[k]%W+.5-h.x,floor(list[k]/W)+.5-h.y
      wait=wait+1
      -- A step that takes too long ends at its tile, so that no corner holds the hero.
      if wait>90 then h.x,h.y=h.x+x,h.y+y x,y=0,0 end
      if x*x+y*y>.16 then T.walk(floor(math.atan2(y,x)/(pi/4)+.5)%8) return end
      if not list[k+on] then on=-on end
      k,wait=k+on,0
    end
  end
end

-- The scenes --------------------------------------------------------------------------
T.scene('town','a walk through Rowanmere at noon',function()
  T.go(262,266) T.hour(12) T.weather 'clear'
  local list={}
  local x,y=262,266
  -- Walk between the hall, the workshops, the inn and the gates.
  for _,p in ipairs{{262,250},{274,262},{279,274},{262,274},{250,262},{238,262},{262,266},{286,262}} do
    for _,i in ipairs(T.path(x,y,p[1],p[2])) do list[#list+1]=i end
    x,y=p[1],p[2]
  end
  return T.follow(list)
end)
T.scene('forest','a ride through Elder Weald',function()
  -- Ride from the densest trees to the farthest end of the forest.
  local list=T.path(152,360)
  T.go(152,360) T.hour(10) T.weather 'cloudy'
  G.hero.mount,G.hero.dirty=1,true
  T.note(('a way of %d tiles in %s'):format(#list,G.where))
  return T.follow(list)
end)
T.scene('raid','32 raiders in Rowanmere at night in a storm',function()
  T.go(262,266) T.hour(23) T.weather 'storm'
  for _,q in ipairs{{'orc',12},{'orc_shaman',4},{'orc_archer',8},{'troll',4},{'ogre',4}} do T.creatures(q[1],q[2]) end
  return T.fight()
end)
T.scene('cave','12 creatures between the fires of a cave',function()
  T.cave('The Ember Stair',3) T.alone()
  for _,q in ipairs{{'skeleton',4},{'imp',3},{'ember_slime',2},{'ember_golem',2},{'daemon',1}} do T.creatures(q[1],q[2]) end
  return T.fight()
end)
T.scene('giants','the 8 largest creatures on open ground',function()
  T.go(238,212) T.alone() T.hour(12) T.weather 'clear'
  -- The size of the picture at rest counts. A new creature joins this scene when it is larger than one of these.
  -- Each figure starts at its own point of a stride, so the pose goes back to the start. Each run then finds the same creatures.
  local Models,Rig,motion=require 'models',require 'rig',require 'motion'
  local shapes=ffi.new('tk_shape[?]',4096)
  local list={}
  for id,c in pairs(X.creatures) do
    if type(id)=='string' and (c.side=='foe' or c.side=='hunter') and not c.swim then
      local look=R.look(c.look)
      local pose=motion.update({x=0,y=0,z=0,fx=1,fy=0,def=c},look,0,48).pose
      pose.step,pose.time=0,0
      local w,h=0,0
      for i=0,7 do Models.trace(look,i*pi/4,pose,shapes,0) local x0,y0,x1,y1=Rig.bounds() w,h=max(w,x1-x0),max(h,y1-y0) end
      list[#list+1]={id=id,w=w,h=h,shapes=look.shapes}
    end
  end
  table.sort(list,function(a,b) if a.w*a.h~=b.w*b.h then return a.w*a.h>b.w*b.h end return a.id<b.id end)
  local names={}
  for i=1,min(8,#list) do local q=list[i] T.creatures(q.id) names[i]=('%s %.0fx%.0f with %d shapes'):format(q.id,q.w,q.h,q.shapes) end
  T.note(table.concat(names,', '))
  return T.fight()
end)
T.scene('spells','each area spell in a crowd of 20',function()
  T.go(238,212) T.alone() T.hour(12) T.weather 'clear'
  for _,q in ipairs{{'orc',8},{'skeleton',6},{'bandit',6}} do T.creatures(q[1],q[2]) end
  local list,i=T.areas(),0
  T.note(table.concat(list,', '))
  return function()
    -- The next spell starts when the last one is out.
    if G.hero.casting then return end
    i=i+1
    T.walk(i*3%8) T.cast(list[(i-1)%#list+1])
  end
end)
T.scene('menu','each tab of the menu with a full pack',function()
  T.go(262,266) T.hour(12) T.weather 'clear'
  local ids={}
  for id,it in pairs(X.items) do if id~='fists' and it.kind~='key' then ids[#ids+1]=id end end
  table.sort(ids)
  for _,id in ipairs(ids) do G.add(G.item(id,1,X.items[id].slot and {mat='silver',q=1} or nil)) end
  for _,s in ipairs(X.spells) do G.hero.spells[s.id]=true end
  U.lastTab=1
  T.tap 'p'
  local i=0
  return function(t)
    -- A window keeps its picture until something happens. An event in each frame makes the game draw it again.
    love.event.push 'trial'
    if t<i*.17 then return end
    i=i+1
    if i%8==0 then T.tap 'd' else T.tap 'down' end
  end
end,{windows=true})

-- The measurement -----------------------------------------------------------------------
local yield=coroutine.yield
local fields={'gap','work','rules','figures','scenery','interface','show','free','quads','shapes','pictures','pixels','late'}
local WIDE=#fields
local at={}
for i,k in ipairs(fields) do at[k]=i-1 end
local interval
local out,last=nil,0          -- The ends of this frame and of the last one, as main.lua tells them to the frame meter.
local rec
-- Watch the picture of each creature. A figure that asks for new pictures and does not get them moves in jerks.
local function watch()
  local cell=G.hero.figure and G.hero.figure.cell
  local tick=cell and cell.seen
  local second,seen=rec.n%60==0,0
  for i=1,#G.mobs do
    local a=G.mobs[i].figure
    local c=a and a.cell
    local q=a and a.trial
    if c and c.seen==tick then
      seen=seen+1
      if not q then q={seen=0,asked=0,new=0,wait=0,moves=0,still=9,key=a.key,drawn=c.drawn} a.trial=q end
      q.seen,q.still=q.seen+1,q.still+1
      if a.key~=q.key then q.asked,q.key,q.still=q.asked+1,a.key,0 end
      -- A figure moves when it asked for a picture in one of the last 4 frames.
      if q.still<4 then q.moves=q.moves+1 end
      -- With the second core, a picture can be one frame older than its figure. A figure with a new picture does not wait.
      q.wait=(c.key==a.key or c.drawn~=q.drawn) and 0 or q.wait+1
      if c.drawn~=q.drawn then q.new,q.drawn=q.new+1,c.drawn end
      rec.wait=max(rec.wait,q.wait)
    end
    if second and q then
      -- Only a figure that was in view for the whole second and asked for enough pictures shows a lack of them.
      -- The last picture of a second can come in the next one, so it asks for 2 more than the limit. A figure can stand still
      -- in a part of the second, and this time does not count.
      if q.seen==60 and q.moves>=20 and q.asked*60/q.moves>=PICTURES+2 then rec.rate=min(rec.rate or 1e9,floor(q.new*60/q.moves+.5)) end
      q.seen,q.asked,q.new,q.moves=0,0,0,0
    end
  end
  rec.seen=max(rec.seen,seen)
end
-- Add one frame to the record. started is the moment when the frame began, and done is the moment when its free time ended.
local function note(started,done)
  if not out then return end
  local gap=out-last
  last=out
  if not rec then return end
  local v=rec.data+rec.n*WIDE
  local s=Stage.stats
  v[at.gap],v[at.work],v[at.free]=gap*1000,(ready-started)*1000,(done-shown-cost.sleep)*1000
  v[at.rules],v[at.figures],v[at.scenery],v[at.interface],v[at.show]=cost.rules*1000,cost.figures*1000,cost.scenery*1000,cost.interface*1000,cost.show*1000
  v[at.quads],v[at.shapes],v[at.pictures],v[at.pixels]=R.stats.quads,s.shapes-rec.shapes,s.cells-rec.cells,(s.pixels-rec.pixels)/1000
  v[at.late]=gap>Meter.LATE*interval and 1 or 0
  rec.shapes,rec.cells,rec.pixels=s.shapes,s.cells,s.pixels
  rec.n,rec.time=rec.n+1,out-rec.start
  rec.budget,rec.memory=min(rec.budget,Stage.budget),max(rec.memory,collectgarbage 'count')
  -- A window hides the figures, and no frame draws them then.
  if cost.figures>0 then watch() end
end
-- A number for the places of the hero and all creatures. Two runs with the same number saw the same frames.
local function trace()
  local k=5381
  local function add(v) k=(k*33+floor(v*256))%16777216 end
  add(G.hero.x) add(G.hero.y)
  for _,m in ipairs(G.mobs) do add(m.x) add(m.y) end
  return ('%06x'):format(k)
end
-- The columns of the report. The times are in ms, and each one counts for one frame. The pixels are in units of 1000.
local columns={'scene','frames','seconds','fps','mean','p95','p99','max','late','row','work','work95','work99','workmax','rules','rules99','rulesmax','figures','scenery','interface','other','show','free','quads','quadsmax','shapes','shapesmax','pictures','picturesmax','pixels','pixelsmax','budget','rate','wait','seen','memory','mhz','cpu','others','check'}
local headed
local function close()
  local d,n=rec.data,rec.n
  local function sorted(k) local l={} for i=1,n do l[i]=d[(i-1)*WIDE+at[k]] end table.sort(l) return l end
  local function part(l,share) return l[max(1,ceil(n*share))] end
  local function mean(k) local s=0 for i=0,n-1 do s=s+d[i*WIDE+at[k]] end return s/n end
  local gaps,work,quads,shapes,pictures,pixels=sorted 'gap',sorted 'work',sorted 'quads',sorted 'shapes',sorted 'pictures',sorted 'pixels'
  local rules=sorted 'rules'
  local late,run,most,slow=0,0,0,{}
  for i=0,n-1 do
    if d[i*WIDE+at.late]>0 then late,run=late+1,run+1 slow[#slow+1]=i else run=0 end
    most=max(most,run)
  end
  local v={scene=current.name,frames=n,seconds=('%.1f'):format(rec.time),fps=('%.1f'):format(n/rec.time),late=('%.2f'):format(late/n*100),row=most,
    mean=mean 'gap',p95=part(gaps,.95),p99=part(gaps,.99),max=gaps[n],work=mean 'work',work95=part(work,.95),work99=part(work,.99),workmax=work[n],
    rules=mean 'rules',rules99=part(rules,.99),rulesmax=rules[n],figures=mean 'figures',scenery=mean 'scenery',interface=mean 'interface',show=mean 'show',free=mean 'free',
    quads=floor(mean 'quads'+.5),quadsmax=quads[n],shapes=floor(mean 'shapes'+.5),shapesmax=shapes[n],pictures=('%.1f'):format(mean 'pictures'),picturesmax=pictures[n],
    pixels=('%.0f'):format(mean 'pixels'),pixelsmax=('%.0f'):format(pixels[n]),
    budget=floor(rec.budget),rate=rec.rate or '-',wait=rec.wait,seen=rec.seen,memory=('%.1f'):format(rec.memory/1024),mhz=rec.clocks>0 and floor(rec.mhz/rec.clocks/1000+.5) or '-',check=trace()}
  v.other=v.work-v.rules-v.figures-v.scenery-v.interface
  local all,idle,own=ticks()
  all,idle,own=all-rec.all,idle-rec.idle,own-rec.own
  local others=all>0 and max(0,all-idle-own)/all*100
  v.others=others and ('%.0f'):format(others) or '-'
  -- The processor time of all threads of the game. A low clock or busy programs make it longer too. A tick has 10 ms.
  v.cpu=own>0 and own*10/n or '-'
  if not headed then headed=true say(table.concat(columns,' ')) end
  local l={}
  for i,k in ipairs(columns) do local q=v[k] l[i]=type(q)=='number' and q%1~=0 and ('%.2f'):format(q) or tostring(q) end
  say(table.concat(l,' '))
  -- Name the limits that the scene breaks and the parts of its longest frames.
  local limit
  for _,q in ipairs(quadLimits) do if U.w*U.h<=q[1] then limit=limit or q[2] end end
  if limit and v.quadsmax>limit then say(('! %s: %d quads in one frame. The limit is %d for a view of %dx%d.'):format(v.scene,v.quadsmax,limit,U.w,U.h)) end
  -- The time also decides how many new pictures a frame can draw. Without a quiet device, these limits say nothing.
  if others and others>OTHERS then say(('! %s: other programs use %.0f percent of the processor, so the times of this scene do not count.'):format(v.scene,others))
  else
    if late/n*100>LATE then say(('! %s: %.1f percent of the frames are late. The limit is %d percent.'):format(v.scene,late/n*100,LATE)) end
    if most>1 then say(('! %s: %d late frames follow each other.'):format(v.scene,most)) end
    if n/rec.time*interval<RATE then say(('! %s: the game shows only %.1f pictures in one second. The goal is %.0f.'):format(v.scene,n/rec.time,1/interval)) end
    if rec.rate and rec.rate<PICTURES then say(('! %s: a figure that moves gets only %d new pictures in one second. The limit is %d.'):format(v.scene,rec.rate,PICTURES)) end
  end
  table.sort(slow,function(a,b) return d[a*WIDE]>d[b*WIDE] end)
  for k=1,min(3,#slow) do
    local q=d+slow[k]*WIDE
    say(('# %s: frame %d took %.1f ms. Work %.1f: rules %.1f, figures %.1f, scenery %.1f, interface %.1f. Show %.1f. Free time before it %.1f. Quads %d, shapes %d.'):format(
      v.scene,slow[k]+1,q[at.gap],q[at.work],q[at.rules],q[at.figures],q[at.scenery],q[at.interface],q[at.show],slow[k]>0 and q[at.free-WIDE] or 0,q[at.quads],q[at.shapes]))
  end
  save()
end
-- Start a new realm in the way of a player: New realm on the title, then Start.
local function fresh()
  T.walk()
  U.stack={}
  for _,name in ipairs{'realm.sav','realm.bak','realm.card'} do fs.remove(name) end
  math.randomseed(SEED) love.math.setRandomSeed(SEED)
  U.toTitle() T.tap 'z' yield() T.tap 'p' yield()
end
-- Keep the hero strong and the hour fixed, and keep other events away.
local function hold()
  local h=G.hero
  h.hp,h.stam,h.mana,h.poison,h.poisonT=h.max,h.maxStam,h.maxMana,nil,0
  G.raidT,G.nightT=1e9,1e9
  if current.clock and abs(G.clock-current.clock)>20 then G.clock=current.clock end
  if not current.windows and U.top() then U.stack={} end
end
local function picture(folder)
  local img=surface and surface:newImageData()
  if not img then
    g.captureScreenshot(function(d) img=d end)
    while not img do if current.windows then love.event.push 'trial' end yield() end
  end
  local f=assert(io.open(folder..'/'..current.name..'.png','wb'))
  f:write(img:encode 'png':getString()) f:close()
end
local frequency='/sys/devices/system/cpu/cpu0/cpufreq/scaling_cur_freq'
local function play(scene,frames)
  current=scene
  scene.crowd,scene.clock=0,nil
  fresh()
  local each=scene.prepare(T)
  math.randomseed(SEED)
  -- The scene starts without garbage. The collector of the game then works in its free time, as in normal play.
  collectgarbage() collectgarbage() collectgarbage 'stop'
  for i=1,WARM+frames do
    if i==WARM+1 then
      rec={n=0,data=ffi.new('float[?]',frames*WIDE),start=last,time=0,budget=1e9,wait=0,seen=0,memory=0,mhz=0,clocks=0,cells=Stage.stats.cells,shapes=Stage.stats.shapes,pixels=Stage.stats.pixels}
      rec.all,rec.idle,rec.own=ticks()
    end
    hold()
    if each then each((i-1)*STEP) end
    yield()
    if rec and rec.n%60==0 then local k=tonumber(read(frequency) or '') if k then rec.mhz,rec.clocks=rec.mhz+k,rec.clocks+1 end end
  end
  close()
  rec=nil
  if env 'THORNKEEP_PICTURE' then picture(env 'THORNKEEP_PICTURE') end
end
local function trial()
  require 'more'.each('trial',T)
  local list={}
  for name in env 'THORNKEEP_TRIAL':gmatch '[^,%s]+' do
    if name=='all' then for _,q in ipairs(order) do list[#list+1]=q end
    elseif scenes[name] then list[#list+1]=name
    else error('no scene with the name '..name..'. The scenes are '..table.concat(order,', ')..'.',0) end
  end
  local w,h=getDimensions()
  local _,_,flags=love.window.getMode()
  local name,_,_,device=g.getRendererInfo()
  say('# Norn trial')
  local machine=read '/proc/device-tree/model' or read '/sys/class/dmi/id/product_name'
  if machine then say('# device '..machine) end
  say(('# renderer %s, %s'):format(name,device))
  say('# figures on the '..(Stage.gpu and 'GPU' or 'processor, because '..tostring(Stage.why)))
  say(('# window %dx%d, view %dx%d'):format(w,h,U.w,U.h))
  if surface then say(('# picture %dx%d. The copy to the window adds a small cost.'):format(surface:getDimensions())) end
  say(('# refresh %d Hz, vsync %d, one frame in %.2f ms%s'):format(flags.refreshrate or 0,flags.vsync or 0,interval*1000,fast and ', without waits' or ''))
  if not jit or not jit.status() then say '! the JIT compiler is off' end
  -- A player also waits on the title. The game prepares its figures there, and the compiler learns the common places.
  -- The trial fight of the title moves clocks in the packs. It always runs to its end here, so each scene starts with the same clocks.
  math.randomseed(SEED)
  while R.record() do end
  while require('warm').step(1) do end
  for _=1,90 do yield() end
  local seconds=tonumber(env 'THORNKEEP_SECONDS' or '') or 10
  for _,k in ipairs(list) do say('# '..k..': '..scenes[k].text) play(scenes[k],max(60,floor(seconds/STEP+.5))) end
end

local run=love.run
love.run=function()
  local step=run()
  G,M,U,X,D,World,Stage,R,Meter,A=require 'game',require 'deeds',require 'ui',require 'data',require 'defs',require 'world',require 'stage',require 'render',require 'meter',require 'audio'
  interval=U.pace()
  -- A sound takes a random number for its pitch, and the real time decides whether it plays. A fixed pitch keeps the realm the same.
  local sound=A.play
  A.play=function(name,volume,pitch,...) return sound(name,volume,pitch or 1,...) end
  -- The hero does not die.
  G.die=function() G.hero.hp=G.hero.max end
  clock(R,'lights','scenery') clock(R,'draw','scenery') clock(R,'shade','scenery')
  clock(U,'hud','interface') clock(U,'drawWindow','interface')
  local begin,finish,start=Stage.begin,Stage.finish,0
  -- On some computers the first drawing of a frame costs half a millisecond, whatever it shows. It must not count for the figures.
  Stage.begin=function() g.points(-9,-9) start=now() begin() end
  Stage.finish=function() finish() cost.figures=now()-start end
  local frame=Meter.frame
  Meter.frame=function(t,...) out=t frame(t,...) end
  local co=coroutine.create(trial)
  return function()
    local ok,why=coroutine.resume(co)
    if not ok then error(debug.traceback(co,tostring(why)),0) end
    if coroutine.status(co)=='dead' then save() A.stop() return 0 end
    for i=1,#parts do cost[parts[i]]=0 end
    -- A menu keeps the picture of the realm, so a frame can have no quads.
    R.stats.quads,out=0,nil
    local started=now()
    local code=step()
    if code then say '! stopped before the end' save() return code end
    note(started,now())
  end
end
