-- The limits for the speed of the handheld: the shapes and the picture of each figure, and the quads of one frame.
-- The rules test runs this file last. It prints the largest figures and the densest places of the map.
local ffi=require 'ffi'
local models,rig,motion,cast,hero=require 'models',require 'rig',require 'motion',require 'cast',require 'hero'
local floor,max,min,abs,sqrt,pi=math.floor,math.max,math.min,math.abs,math.sqrt,math.pi
-- The most shapes of a figure. People and creatures of size 1 or 2 come in groups. A creature of size 3 or 4 is strong.
-- A boss is a lord, a creature with the field boss, or a creature of size 5. The hero has one limit on foot and on a mount.
local GROUP,STRONG,BOSS,HERO=90,140,260,340
local MOUNT=111              -- The part of the limit of the hero that his mount takes.
-- The rider of a steed that flies can have more shapes, because few other figures are close to him in the air. The scene dragonflight of
-- more/wings/trial.lua has a rider of this weight. The laptop shows it with 60 pictures in one second.
-- A steed with the field hall flies only below the roof of The First Fire.
local FLYER=372
-- The points of a face are not in these numbers, because each one covers only one to six pixels. m.face counts them.
-- These figures are older than the limits. Each one keeps its number of shapes and cannot grow.
-- A long weapon, a shield or a quiver takes 25 to 45 of the shapes of a person.
local own={knight=115,warden=102,huntress=98,mage=97,guard=94}
-- Two drakes rarely come together, so they can have more shapes than other strong creatures.
-- A pack can set a limit for its own looks too. The function limits(kit) in its file of this folder writes kit.limits.hydra=260.
local agreed={drake=150,frost_drake=150}
-- The page of stage.lua has room for 1024 by 512 pixels, and a picture has a border. The depth counts from the middle to both sides.
local WIDE,HIGH,DEEP=1020,508,250
-- The most quads of one frame for each view.
local views={{w=320,h=240,most=2200},{w=360,h=360,most=3000}}
local ROWS=12                -- The rows of the table.

-- Movements ----------------------------------------------------------------------
local function go(speed) return function(e,dt) e.x=e.x+speed*dt end end
local function strike(e,dt)
  if e.hero then e.swingT=e.swingT or 1.1 e.swingAt=(e.swingAt or e.swingT*motion.contact)-dt
  else e.wind=(e.wind or e.def.time*motion.wind)-dt if e.wind<=0 then e.wind,e.def=nil,{time=1e9} end end
end
-- The name, the seconds before the first picture, the seconds between two pictures, their number, and the change of the figure in each step.
local plays={
  {'rest',.5,.8,2},{'walk',.4,.15,5,go(1.7)},{'run',.4,.12,5,go(4.6)},{'gallop',.4,.1,5,go(8)},
  {'blow',.1,.08,10,strike},{'fall',.1,.15,4,function(e,dt) e.body,e.age=true,(e.age or 0)+dt end},
  {'sneak',.3,.2,2,function(e,dt) e.sneak,e.x=true,e.x+.02 end},
  {'fly',.5,.1,5,function(e) e.air=60 end},{'glide',.6,.1,1,function(e) e.air,e.glide,e.bank=60,1,0 end},{'bank',.6,.1,1,function(e) e.air,e.glide,e.bank=60,.8,1 end}}
-- A movement of a body plan. at is the moment of its blow, and air tells whether the figure flies.
local function act(name,at,air)
  return {(air and 'fly:' or '')..name,.1,.15,6,function(e,dt)
    e.air=air and 60 or nil
    e.poseId,e.poseT,e.poseAt=name,1,at
    e.pose=max(0,(e.pose or 1)-dt)
  end}
end
local function hold(name) return {'hold:'..name,.5,0,1,function(e) e.hold=name end} end
local out=ffi.new('tk_shape[?]',4096)
local pictures=0
-- A panel of cloth holds the depth of two corners in one number. See the function deep in rig.lua.
local function two(v) local a=floor(v*32) return max(abs(a/8-256),abs((v*32-a)*512-256)) end
-- Add the pictures of one pose to the record q. first is the first of the 8 sides, and step leads to the next one.
local function measure(q,look,pose,name,first,step)
  for i=first,7,step do
    local n=models.trace(look,i*pi/4,pose,out,0)
    local x0,y0,x1,y1=rig.bounds()
    local w,h=x1-x0,y1-y0
    -- A figure can hide for a moment, for example below the water. It has no picture then.
    if n>0 then
      if w*h>q.w*q.h then q.part=name end
      q.w,q.h=max(q.w,w),max(q.h,h)
      local deep,sum=q.deep,w+h
      for k=0,n-1 do
        local s=out[k]
        local kind=floor(s.a/32)
        local z=kind==0 and max(abs(s.az),abs(s.bz),s.az+s.aw,s.bz+s.bw) or kind==1 and abs(s.az)+sqrt(s.cy) or kind==2 and max(abs(s.bz),abs(s.bw),abs(s.cy)) or kind==3 and abs(s.bx) or kind==7 and (s.g==0 and require 'skins'.reach(out,k) or 0) or kind==6 and max(two(s.bz),two(s.bw)) or 0
        sum=sum+s.ax+s.ay+s.az+s.bx+s.by+z
        if z>deep then deep=z end
      end
      q.deep=deep
      -- One wrong number makes the whole sum wrong.
      if not (w>0 and h>0 and abs(sum)<1e9) then q.broken=q.broken or name end
    end
    pictures=pictures+1
  end
end
-- Play a movement with the rules of motion.lua and measure its pictures.
local STEP=1/60
local function play(q,look,o,p)
  local e={x=0,y=0,z=0,fx=1,fy=0,cool=0}
  for k,v in pairs(o) do e[k]=v end
  local now,change=0,p[5]
  local function step() now=now+STEP if change then change(e,STEP) end return motion.update(e,look,now,64) end
  motion.update(e,look,0,64)
  for _=1,p[2]/STEP do step() end
  for i=1,p[4] do
    if i>1 then for _=1,p[3]/STEP do step() end end
    -- A small figure is far from the limits, so each pose shows only 4 of its sides, in turn. This halves the time of the test.
    local small=p[4]>1 and q.w*2<WIDE and q.h*2<HIGH and q.deep*2<DEEP
    measure(q,look,step().pose,p[1],small and i%2 or 0,small and 2 or 1)
  end
end
local function film(name,look,most,o,only)
  local q={name=name,shapes=look.shapes-(look.m.face or 0),class=most,most=own[name] or most,w=0,h=0,deep=0,part='-'}
  if only then play(q,look,o,only) return q end
  for _,p in ipairs(plays) do play(q,look,o,p) end
  for _,id in ipairs(look.acts) do
    play(q,look,o,act(id,.5)) play(q,look,o,act(id)) play(q,look,o,hold(id))
    if o.def.fly then play(q,look,o,act(id,.5,true)) end
  end
  return q
end

-- Figures ------------------------------------------------------------------------
-- Find the limit of each look. A look with more than one use gets the lowest limit. A look without a use can be a part of a boss.
-- def holds the time of a blow and tells whether the creature flies.
local function limits(X,P,given)
  local most,def={},{}
  local function add(look,n) most[look]=min(most[look] or n,n) end
  for id,c in pairs(X.creatures) do
    local size=c.size or 2
    add(c.look,(c.lord or c.boss or size>4) and BOSS or size>2 and STRONG or GROUP)
    -- The names have no order, so the first one in the alphabet gives the time of the blow.
    if not def[c.look] or tostring(id)<def[c.look].id then def[c.look]={id=tostring(id),time=c.time or 1.2,fly=c.fly} end
  end
  for _,p in ipairs(P.people) do add(p.look,GROUP) end
  for _,o in pairs(cast.mounts) do for _,c in ipairs(cast) do if c.o==o and not most[c.name] then add(c.name,STRONG) end end end
  for _,c in ipairs(cast) do local k=c.name most[k]=given[k] or agreed[k] or most[k] or BOSS end
  return most,def
end
-- Return the hero with the gear that has the most shapes, on foot or on the mount with this number. A robe has many shapes on foot and few
-- on a mount, so each mount needs its own choice. A weapon for two hands leaves no hand for a shield.
local function heaviest(X,mount)
  local h={hero=true,style={skin=1,cut=1,beard=1,hair=3,shirt=2},gear={},def={time=1.2}}
  local function shapes() return models.look('human',hero.options(h,mount)).shapes end
  local function fill(slot,test)
    local best,n
    for id,d in pairs(X.items) do if d.slot==slot and (not test or test(d)) then
      h.gear[slot]={id=id,mat='ember',n=1,marks={fire=10}}
      local k=shapes()
      if not n or k>n or k==n and id<best.id then best,n=h.gear[slot],k end
    end end
    h.gear[slot]=best
  end
  local slots={}
  for _,d in pairs(X.items) do if d.slot and d.slot~='weapon' and d.slot~='shield' and not slots[d.slot] then slots[d.slot]=true slots[#slots+1]=d.slot end end
  table.sort(slots)
  for _,slot in ipairs(slots) do fill(slot) end
  for name,l in pairs{cut=hero.cuts,beard=hero.beards} do
    for i=1,#l do local old=h.style[name] local n=shapes() h.style[name]=i if shapes()<=n then h.style[name]=old end end
  end
  fill('weapon',function(d) return d.hands==2 end)
  local two,n=h.gear.weapon,shapes()
  fill('weapon',function(d) return d.hands~=2 end) fill('shield')
  if shapes()<n then h.gear.weapon,h.gear.shield=two,nil end
  return h
end
local function figures(X,P,given)
  local list={}
  local most,def=limits(X,P,given)
  for _,c in ipairs(cast) do list[#list+1]=film(c.name,models.look(c.model,c.o),most[c.name],{def=def[c.name] or {time=1.2}}) end
  local h=heaviest(X)
  list[#list+1]=film('hero',models.look('human',hero.options(h)),HERO,h)
  for i,m in ipairs(X.mounts) do
    local r=heaviest(X,i)
    local q=film('hero on '..m.id,models.look('human',hero.options(r,i)),(m.fly or m.hall) and FLYER or HERO,r)
    -- A mount from the list own is older than the limits, and its rider can have the same number of shapes more.
    for _,c in ipairs(cast) do if c.o==cast.mounts[m.id] and own[c.name] then q.most=max(HERO,HERO-MOUNT+own[c.name]) end end
    list[#list+1]=q
  end
  -- The longest weapon gives the largest picture, so the hero strikes with each one.
  local bare={hero=true,style=h.style,gear={},def=h.def}
  local q
  for id,d in pairs(X.items) do if d.slot=='weapon' then
    bare.gear.weapon={id=id,mat='ember',n=1}
    local r=film('hero with '..id,models.look('human',hero.options(bare)),HERO,bare,plays[5])
    if not q or r.w*r.h>q.w*q.h or r.w*r.h==q.w*q.h and r.name<q.name then q=r end
  end end
  list[#list+1]=q
  return list
end

-- Quads ---------------------------------------------------------------------------
-- The renderer needs LÖVE only to load its pictures and to draw. A stand-in lets it collect the quads of a frame here.
-- made keeps the memory of the renderer and the sizes of its buffers.
local function renderer(made)
  local thing
  thing=setmetatable({},{__index=function() return function() return thing end end})
  local function bytes(n) local b=ffi.new('uint8_t[?]',type(n)=='number' and n or #n) made[#made+1]=b return {getFFIPointer=function() return b end} end
  local graphics={getSupported=function() return {instancing=true} end,getSystemLimits=function() return {multicanvas=4,texturesize=4096} end,
    newMesh=function(n) if type(n)=='number' then made.sizes[n/4]=true end return thing end}
  local before=love
  love={graphics=setmetatable(graphics,{__index=function() return function() return thing end end}),data={newByteData=bytes},image={newImageData=function() return thing end}}
  for _,name in ipairs{'render','stage','meter'} do package.loaded[name]=nil end
  local R,Meter=require 'render',require 'meter'
  R.load() R.prepare()
  love=before
  return R,Meter
end
-- Return a function that puts a fight with large foes into a scene: 3 marks before their blows, the traces of 4 blows, and 64 shapes
-- that rise from the ground or fly to a mark.
local function blows(R,World,list)
  local Marks=require 'marks'
  local zones,traces,shapes={},{},{}
  for i=1,7 do
    local form=({'cone','ring','circle'})[i%3+1]
    local q=Marks.new(form,9,9,{r=form=='cone' and 6 or form=='ring' and 3.7 or 2.4,half=.42,dx=math.cos(i*2.1),dy=math.sin(i*2.1),kind=Marks.kinds[i].name})
    q.strength=1
    if i<4 then zones[i]=q else q.age,traces[i-3]=.3,q end
  end
  for i=1,64 do shapes[i]={sprite=R.sprites.i_gold} list[#list+1]=shapes[i] end
  return function(scene,x,y)
    scene.zones,scene.traces=zones,traces
    for i=1,7 do local q=zones[i] or traces[i-3] q.x,q.y=x+math.cos(i*2.1)*1.5,y+math.sin(i*2.1)*1.5 Marks.cover(q) end
    for i,e in ipairs(shapes) do e.x,e.y=x+math.cos(i*2.4)*i*.05,y+math.sin(i*2.4)*i*.05 e.z=World.z(e.x,e.y) e.depth=e.x+e.y end
  end
end
-- Find the views with the most quads: a storm, a crowd of 38 figures with rings and bars, the marks of a fight, and the most particles
-- that the game shows.
-- A pack can add what else a fight shows at once. Its function limits(kit) puts a function(scene,x,y) into the list kit.dense.
-- x and y are the place of the hero.
local function density(R,World,D,dense)
  local W,H,LAND=D.W,D.H,D.LAND
  local storm=require('sky').kinds.storm
  local list,particles={},{}
  for i=1,38 do list[i]={sprite=R.sprites.i_gold,shadow=2,bar=.5,ring={255,90,90}} end
  for i=1,220 do particles[i]={z=10,r=255,g=255,b=255,a=255,size=1,form=0} end
  local crowd,fight=#list,blows(R,World,list)
  local scene={list=list,count=#list,particles=particles,lights={},ambient={1,1,1},lampPower=.95,time=3.3}
  local function look(x,y)
    local i=y*W+x
    if World.block[i]>0 then return end
    local a,b,open=x+.5,y+.5,y<LAND
    local z=World.z(a,b)
    scene.x,scene.y,scene.camx,scene.camy,scene.inside=a,b,(a-b)*16,(a+b)*8-z-14,World.build[i]
    scene.weather,scene.weatherPower,scene.wind=open and storm.fall or nil,storm.power,open and storm.wind or .3
    for k=1,crowd do local e,d=list[k],(k-20)*.2 e.x,e.y,e.z=a+d,b+d,z e.depth=e.x+e.y end
    fight(scene,a,b)
    for k,p in ipairs(particles) do p.x,p.y=a+(k%15-7)*.2,b+(k%11-5)*.2 end
    for _,add in ipairs(dense) do add(scene,a,b) end
    R.draw(scene,true)
    return {n=R.stats.quads,x=x,y=y}
  end
  -- The large view finds the dense places. A search with small steps around them follows for each view.
  R.resize(views[2].w,views[2].h)
  local places={}
  for y=6,H-6,16 do for x=6,W-6,16 do places[#places+1]=look(x,y) end end
  table.sort(places,function(a,b) if a.n~=b.n then return a.n>b.n end return a.y*W+a.x<b.y*W+b.x end)
  for _,v in ipairs(views) do
    R.resize(v.w,v.h)
    v.best={n=0}
    for i=1,min(8,#places) do local p=places[i]
      for y=max(1,p.y-8),min(H-2,p.y+8),4 do for x=max(1,p.x-8),min(W-2,p.x+8),4 do local q=look(x,y) if q and q.n>v.best.n then v.best=q end end end
    end
  end
  return #places
end

-- The renderer keeps the finished ground of each diagonal of tiles. Walk through the realm and change the map on the way. After each step,
-- the kept ground must give the same quads as a ground that is all new.
local function kept(R,World,D,made,check)
  local W,LAND=D.W,D.LAND
  local data=made[1] for _,b in ipairs(made) do if ffi.sizeof(b)>ffi.sizeof(data) then data=b end end
  local scene={list={},count=0,particles={},lights={},ambient={1,1,1},lampPower=0,time=3.3}
  local function draw(x,y)
    scene.x,scene.y,scene.camx,scene.camy,scene.inside=x,y,(x-y)*16,(x+y)*8-World.z(x,y)-14,World.build[World.at(x,y)]
    R.draw(scene,true)
    return ffi.string(data,R.stats.quads*80)
  end
  -- The compiler and the interpreter round a colour in different ways, so a step of 1 in a colour is no fault. A place must be exact.
  local function same(a,b)
    if a==b then return true end
    if #a~=#b then return false end
    for i=1,#a do local p,q=a:byte(i),b:byte(i) if p~=q and ((i-1)%20<16 or math.abs(p-q)>1) then return false end end
    return true
  end
  R.resize(views[1].w,views[1].h)
  local P=World.places
  local spots={{P.towns[1].x,P.towns[1].y},{P.pier[1],P.pier[2]},{P.arches[2].x,P.arches[2].y},{P.dungeons[1].levels[1].ux,P.dungeons[1].levels[1].uy}}
  local steps,changed=0,0
  for _,p in ipairs(spots) do
    local x,y=p[1]+.5,p[2]+.5
    for i=1,60 do
      x,y=x+math.cos(i*.21)*.37,y+math.sin(i*.13)*.41
      local before=draw(x,y)
      local tx,ty=math.floor(x)+i%7-3,math.floor(y)+i%5-2
      local at=World.at(tx,ty)
      local old=World.thing[at]
      if i%3==0 and World.build[at]==0 then
        World.set(tx,ty,old>0 and nil or 'oak')
        local after=draw(x,y)
        if not same(after,before) then changed=changed+1 end
        before=after
      end
      World.era=World.era+1
      check('the kept ground is the same as a new one',same(draw(x,y),before),('%.1f,%.1f'):format(x,y))
      if World.thing[at]~=old then World.set(tx,ty,old>0 and old or nil) end
      steps=steps+1
    end
  end
  check('a change of the map shows at once',changed>=steps/6,changed)
  -- A frame of the game keeps the calm ground in a mesh and sends only the other quads. Both together must be the quads of the whole picture.
  local settle,sent,fills=R.settle,'',0
  R.settle=function(n) sent,fills=ffi.string(data,n*80),fills+1 return settle(n) end
  local bed,view=R.bed,views[1]
  -- Count each quad that shows in the view. The colour is not a part of it, because its rounding can differ by a step of 1.
  local function count(bytes,dx,dy,into,add)
    local v=ffi.new('float[?]',#bytes/4) ffi.copy(v,bytes,#bytes)
    local shown=0
    for q=0,#bytes/80-1 do
      local i=q*20
      local x0,y0,x1,y1=1e9,1e9,-1e9,-1e9
      for k=i,i+15,5 do local x,y=v[k]+dx,v[k+1]+dy x0,y0,x1,y1=math.min(x0,x),math.min(y0,y),math.max(x1,x),math.max(y1,y) end
      if x1>0 and y1>0 and x0<view.w and y0<view.h then
        local key=('%.1f %.1f %.1f %.1f %.5f %.5f'):format(x0,y0,v[i]+dx,v[i+1]+dy,v[i+2],v[i+3])
        into[key]=(into[key] or 0)+add shown=shown+1
      end
    end
    return shown
  end
  local moves,still=0,0
  for _,p in ipairs(spots) do
    local x,y=p[1]+.5,p[2]+.5
    for i=1,40 do
      x,y=x+math.cos(i*.21)*.37,y+math.sin(i*.13)*.41
      local all=draw(x,y)
      R.draw(scene,'still')
      local rest=ffi.string(data,(R.stats.quads-bed.n)*80)
      local ox,oy=R.gx-bed.x,R.gy-bed.y
      local sum={}
      count(all,0,0,sum,1) count(rest,0,0,sum,-1)
      still=still+count(sent,ox,oy,sum,-1)
      local wrong=0 for _,n in pairs(sum) do if n~=0 then wrong=wrong+1 end end
      check('the still ground and the stream are the whole picture',wrong==0,('%d at %.1f,%.1f'):format(wrong,x,y))
      moves=moves+1
    end
  end
  R.settle=settle
  check('most frames send no ground',fills<=moves/2,fills..' of '..moves)
  check('the still ground is a large part of the picture',still/moves>150,still/moves)
  -- No calm tile covers land that lies behind it, also not land that is far away.
  local H,HU=D.H,D.HEIGHT
  local low,good=ffi.new('float[?]',W*H),ffi.new('uint8_t[?]',W*H)
  for y=0,H-1 do for x=0,W-1 do
    local i=y*W+x
    local behind=math.max(x>0 and y~=LAND and low[i-1] or -1e9,y>0 and y~=LAND and low[i-W] or -1e9)
    local at=(x+y)*8-World.height[i]*HU
    good[i]=at>=behind and 1 or 0
    low[i]=math.max(at,behind)
  end end
  local covers,tiles=0,0
  scene.time=3.3
  for s=40,W+LAND-40,7 do
    local d=(s%5-2)*30
    draw((s+d)/2+.5,(s-d)/2+.5)
    local calm=R.calm(s,d-24,d+24)
    for k=0,48,2 do local e=k+(s+d)%2 local x,y=(s+d-24+e)/2,(s-d+24-e)/2
      if x>=0 and y>=0 and x<W-1 and y<LAND-1 and calm[e]==1 then
        tiles=tiles+1
        local i=y*W+x
        if good[i]+good[i+1]+good[i+W]+good[i+W+1]<4 then covers=covers+1 end
      end
    end
  end
  check('no calm tile covers the land behind it',covers==0 and tiles>500,covers..' of '..tiles)
end

return function(kit)
  local check=kit.check
  local list=figures(kit.X,kit.P,kit.limits)
  table.sort(list,function(a,b) if a.shapes~=b.shapes then return a.shapes>b.shapes end return a.name<b.name end)
  print(('%-22s %6s  %6s %6s %6s %6s  %s'):format('largest figures','shapes','limit','width','height','depth','largest picture'))
  local wide,high,deep=list[1],list[1],list[1]
  for i,q in ipairs(list) do
    if i<=ROWS then print(('%-22s %6d  %6d %6d %6d %6d  %s'):format(q.name,q.shapes,q.most,q.w,q.h,q.deep,q.part)) end
    if q.w>wide.w then wide=q end if q.h>high.h then high=q end if q.deep>deep.deep then deep=q end
  end
  print(('widest %s %d of %d, highest %s %d of %d, deepest %s %d of %d, %d pictures of %d figures'):format(wide.name,wide.w,WIDE,high.name,high.h,HIGH,deep.name,deep.deep,DEEP,pictures,#list))
  -- Collect all faults first, so that one run shows each figure that needs work.
  local faults,rows,fewer,done={},{},{},{}
  for _,q in ipairs(list) do
    if q.shapes>q.most then faults[#faults+1]=('%s has %d shapes, and its limit is %d'):format(q.name,q.shapes,q.most) rows[#rows+1]=q.name..'='..q.shapes end
    if q.broken or q.w==0 then faults[#faults+1]=('%s has no picture in the movement %s'):format(q.name,q.broken or 'rest') end
    if q.w>WIDE or q.h>HIGH or q.deep>DEEP then faults[#faults+1]=('the picture of %s in the movement %s has %d by %d pixels and a depth of %d'):format(q.name,q.part,q.w,q.h,q.deep) end
    if own[q.name] and q.shapes<=q.class then done[#done+1]=q.name
    elseif q.shapes<q.most and own[q.name] then fewer[#fewer+1]=q.name..'='..q.shapes end
  end
  if #done>0 then print('remove from the list own of scripts/thornkeep/limits.lua, because these figures are now below the limit: '..table.concat(done,' ')) end
  if #fewer>0 then print('write the new, lower numbers to the list own of scripts/thornkeep/limits.lua: '..table.concat(fewer,',')) end
  if #rows>0 then faults[#faults+1]='with a good reason, write these numbers to the list own of scripts/thornkeep/limits.lua: '..table.concat(rows,',') end
  check('limits of the figures',#faults==0,'\n  '..table.concat(faults,'\n  ')..'\n')
  for _,q in ipairs(list) do check('limit of '..q.name,q.shapes<=q.most) end
  for _,t in ipairs{own,agreed,kit.limits} do for name in pairs(t) do check('a figure for the limit of '..name,cast[name]) end end
  for name,n in pairs(kit.limits) do check('limit of a pack',n<=BOSS,name..' '..n) end

  local made={sizes={}}
  local R,Meter=renderer(made)
  check('places on the map',density(R,kit.World,kit.D,kit.dense)>300)
  kept(R,kit.World,kit.D,made,check)
  for _,v in ipairs(views) do
    print(('most quads at %dx%d: %d of %d at %d,%d in %s'):format(v.w,v.h,v.best.n,v.most,v.best.x,v.best.y,(kit.World.regionName(v.best.x,v.best.y))))
    check(('quads at %dx%d'):format(v.w,v.h),v.best.n<=v.most,v.best.n..' of '..v.most)
    -- A static buffer sends only its changed part, so one size is enough. A frame can have more quads than the limit for a moment.
    local fits for n in pairs(made.sizes) do if n>=v.most*1.5 then fits=true end end
    check(('a buffer for %d quads'):format(v.most),fits)
  end

  -- The frame meter counts the late frames of the last 600 frames. A window stops the count.
  local t=0
  local function frames(n,k) for _=1,n do t=t+k/60 Meter.frame(t,.004,1/60) end end
  frames(20,2) check('the meter is off',Meter.late==0)
  Meter.turn(true) Meter.draw({w=320,color=function() end})
  frames(100,1) check('frames on time',Meter.late==0)
  frames(3,2) frames(100,1) check('late frames',Meter.late==3,Meter.late)
  Meter.frame(t,.004,false) t=t+5 frames(2,1) check('a window is not a late frame',Meter.late==3,Meter.late)
  Meter.draw({w=320,color=function() end})
  frames(600,1) check('old frames leave the meter',Meter.late==0,Meter.late)
  -- The meter rounds the time of this frame to the limit. The frame must not stay in the count.
  frames(1,Meter.LATE+1e-9) frames(600,1) check('a frame at the limit leaves the meter',Meter.late==0,Meter.late)
  frames(1,2) Meter.turn(true) check('a new count',Meter.late==0)
end
