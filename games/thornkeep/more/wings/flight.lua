-- The flight of a steed: the take-off, the way through the sky, the landing and the soft fall.
-- This module draws nothing. wings.lua lists the functions for other packs.
--
-- hero.wings is the state of the flight, and nil on the ground. A save does not hold it.
--   s      up, air, dive, down or fall          t      the seconds in this state
--   alt    the height above the sea in pixels   gz     the ground below, without its steps
--   a      the direction as an angle of the map v      the speed in tiles for one second
--   om     the turn in radians for one second   burst  the seconds that a burst still lasts
--   goal   the place of the landing             back   the way out of a closed sky
-- hero.air is the height above the ground below the hero. It is alt minus the height of the map.
local World,X,D=require 'world',require 'data',require 'defs'
local floor,max,min,abs,sqrt,sin,cos,atan2,exp,pi=math.floor,math.max,math.min,math.abs,math.sqrt,math.sin,math.cos,math.atan2,math.exp,math.pi
local rnd=math.random
local TAU=pi*2
return function(G,kit,P)
local clamp=kit.clamp
P.HIGH=96                  -- The height of a flight above the ground.
P.RISE=90                  -- The height changes by at most this many pixels in one second.
local SINK=62              -- A steed that flies on goes down slowly after a hill.
local LIFT,UP=.38,.9       -- The feet leave the ground at LIFT. The movement of the take-off has the length UP.
local WEAK=.2              -- Below this part of his health, the hero cannot hold on.
local ROOM=.45             -- The radius of the free ground that a landing needs.
local REACH=2.6            -- A landing finds free ground up to this many tiles from the shadow.
local LOOK=13              -- The steed looks this many tiles ahead for higher ground.
local function no(text) G.say(text,'ff6a7a') G.sound('deny') return false end
local function wrap(a) a=(a+pi)%TAU return a-pi end
local function near(a,b,d) return a<b and min(b,a+d) or max(b,a-d) end
local function name(h) return h.mountPet and G.steedName(h.mountPet) or 'The steed' end

-- The sky ---------------------------------------------------------------------------------------
-- The sky of a land opens with one of its arches. The land has cells of 8 tiles, and the coast belongs to its land for one cell more.
local CELL=8
local CW,CH=D.W/CELL,D.LAND/CELL
local cells,doors
-- P.skies[region]=function(hero) return open,text end gives the sky of a land another rule.
P.skies={}
local function chart()
  cells,doors={},{}
  local PL=World.places
  for i,r in ipairs(PL.regions) do
    -- The thorns of the Hollow King hold the air above his land.
    if r.name=='The Blight' then P.skies[i]=function(h) return h.won,'Thorns grow into the clouds of The Blight. No wing passes them while the Hollow King lives.' end end
  end
  -- A town lies in the land around it.
  local home={}
  for i,t in ipairs(PL.towns) do
    local n,best={},0
    for k=0,31 do
      local x,y=floor(t.x+cos(k*pi/16)*(t.r+5)),floor(t.y+sin(k*pi/16)*(t.r+5))
      local r=x>0 and y>0 and x<D.W and y<D.LAND and World.region[World.at(x,y)] or 0
      if r>0 and r<100 then n[r]=(n[r] or 0)+1 if n[r]>best then home[100+i],best=r,n[r] end end
    end
  end
  P.home=home
  local count={}
  for j=0,CH-1 do for i=0,CW-1 do
    for k in pairs(count) do count[k]=nil end
    local best,most=0,0
    for v=0,CELL-1 do for u=0,CELL-1 do
      local q=World.at(i*CELL+u,j*CELL+v)
      local r=World.region[q]
      local t=D.terrain[World.terrain[q]]
      -- The old lands also hold a part of the sea.
      if r>0 and t and (not D.wet[t] or World.floor[q]>0 or t=='murk') then
        r=home[r] or r
        count[r]=(count[r] or 0)+1
        if count[r]>most then best,most=r,count[r] end
      end
    end end
    cells[j*CW+i]=most>=6 and best or 0
  end end
  -- One cell of the sea around a land.
  local wide={}
  for j=0,CH-1 do for i=0,CW-1 do
    local k=j*CW+i
    if cells[k]==0 then for _,q in ipairs{{1,0},{-1,0},{0,1},{0,-1}} do
      local a,b=i+q[1],j+q[2]
      if a>=0 and b>=0 and a<CW and b<CH and cells[b*CW+a]>0 and not wide[k] then wide[k]=cells[b*CW+a] end
    end end
  end end
  for k,r in pairs(wide) do cells[k]=r end
  for i,a in ipairs(PL.arches) do local r=World.region[World.at(a.x,a.y)] r=home[r] or r doors[r]=doors[r] or {} table.insert(doors[r],i) end
  -- A land without an arch opens with a land below the same mist.
  for i,r in ipairs(PL.regions) do if not doors[i] and r.veil then
    for k,q in ipairs(PL.regions) do if doors[k] and q.veil==r.veil then doors[i]=doors[k] end end
  end end
end
-- The game makes the map of the sky before the first flight, because it takes longer than one frame.
G.on('reset',function() if not cells then chart() end end)
-- The number of the land whose sky lies at x,y, or 0 for the open sea.
function P.skyOf(x,y)
  if not cells then chart() end
  local i,j=floor(x/CELL),floor(y/CELL)
  if i<0 or j<0 or i>=CW or j>=CH then return 0 end
  return cells[j*CW+i]
end
function P.arches(r) if not cells then chart() end return doors[r] end
local shut={}                -- The text of each land. The flight asks in each frame.
-- Tell if the sky of the land r is open. The second value tells why it is not.
function P.skyOpen(r)
  local h=G.hero
  if not cells then chart() end
  if r==0 or r==1 then return true end
  local own=P.skies[r]
  if own then return own(h) end
  local row,list=World.places.regions[r],P.arches(r)
  if not list then return true end
  for _,i in ipairs(list) do if h.arches[i] then return true end end
  if row.veil and not h.flags[row.veil] then return false,'The mist has no end here.' end
  local text=shut[r]
  if not text then text=('The sky of %s opens when you find its arch.'):format(row.name) shut[r]=text end
  return false,text
end
local EDGE=7
local MIST=52                -- The middle of the mist around Alvey, in x and in y. more/alvey/rules.lua has its size.
-- Why nobody can fly at x,y, or nil when the sky is open.
function P.closed(x,y)
  if x<EDGE or y<EDGE or x>D.W-EDGE or y>D.LAND-EDGE then return 'Nobody knows a land behind this sea.' end
  -- The wall of mist around Alvey turns a stranger around. The steed turns before it does.
  if x<MIST*2 and y<MIST*2 and (x-MIST)^2+(y-MIST)^2<57*57 then
    local elves=package.loaded['more.alvey']
    if elves and elves.guest and not elves.guest(G.hero) then return 'The mist has no end here.' end
  end
  local ok,why=P.skyOpen(P.skyOf(x,y))
  if not ok then return why end
end

-- The ground below --------------------------------------------------------------------------------
-- Why a steed cannot stand at x,y, or nil for free ground.
local function blocked(x,y)
  if x<3 or y<3 or x>=D.W-3 or y>=D.LAND-3 then return 'water' end
  local i=World.at(x,y)
  if World.build[i]>0 then return 'roof' end
  if World.clear(x,y,ROOM) then return end
  if World.block[i]>=2 or World.clear(x,y,.3,true) then return 'water' end
  local t=World.terrain[i]
  if t==D.t.lava then return 'fire' end
  local th=World.thing[i]
  if th>0 and D.things[th].solid then return D.things[th].tall and 'tree' or 'thing' end
  return 'rock'
end
P.blocked=blocked
-- True when a wall, a house or a tree in front of the tile hides a body there from the player.
local front={1,0,0,1,1,1,2,1,1,2}
local function hidden(x,y)
  if x>D.W-4 or y>D.LAND-4 then return false end
  for k=1,#front,2 do
    local i=World.at(x+front[k],y+front[k+1])
    local th=World.thing[i]
    if World.build[i]>0 or th>0 and D.things[th].solid and (D.things[th].wall or D.things[th].tall) then return true end
  end
  return false
end
-- The free ground that is closest to x,y, up to far tiles away. It lies a little ahead of the steed when it can, and in the open.
function P.ground(x,y,far,fx,fy)
  far=far or REACH
  local best,bx,by=1e9
  for j=floor(y-far),floor(y+far) do for i=floor(x-far),floor(x+far) do
    local u,v=i+.5,j+.5
    local dx,dy=u-x,v-y
    local d=sqrt(dx*dx+dy*dy)
    if d<=far then
      local score=d-(fx and (dx*fx+dy*fy)*.25 or 0)
      if score<best and not blocked(u,v) then
        if hidden(u,v) then score=score+1.7 end
        if score<best then best,bx,by=score,u,v end
      end
    end
  end end
  return bx,by
end
local words={roof='A roof is in the way. Look for open ground.',deck='The masts leave no room for wings. Land on the shore and take the boat.',water='No steed lands on water. Fly to the shore.',fire='The ground burns here. Look for another place.',
  tree='The trees stand too close here. Look for a clearing.',thing='Something stands in the way. Look for open ground.',rock='The rock is too steep here. Look for level ground.'}
-- The landing below the hero: the place, or nil and the reason. The ring on the ground shows it.
function P.landing(h)
  local x,y=P.ground(h.x,h.y,nil,h.fx,h.fy)
  if x then return x,y end
  return nil,nil,blocked(h.x,h.y) or 'thing'
end

-- The take-off ---------------------------------------------------------------------------------------
local dust={up=20,life=.7,fall=24,size=2}
local function gust(h,n,power)
  for i=1,n do
    local a=i/n*TAU
    G.burst(h.x+cos(a)*.5,h.y+sin(a)*.5,World.z(h.x,h.y)+2,1,198,184,156,power,dust)
  end
end
-- Return true when the steed below the hero can fly at all.
function P.flyer(h) local row=h.mount and X.mounts[h.mount] return row and row.fly and row end
function P.flying(h) h=h or G.hero return h.wings~=nil end
local function under(x,y) local b=World.build[World.at(x,y)] return b>0 end
-- Why the hero cannot fly from here now, or nil.
function P.refuse(h)
  for _,m in ipairs(G.mobs) do if m.escort and not m.dead then return m.name..' walks with you, and nobody flies behind a gryphon.' end end
  if h.hp<h.max*(WEAK+.05) then return 'You are too weak to hold on in the air. Heal your wounds first.' end
  return not P.free and P.closed(h.x,h.y) or nil
end
function P.takeoff(h,quiet)
  local row=P.flyer(h)
  if not row or h.wings or h.seat or h.fling then return false end
  if h.y>=D.LAND or under(h.x,h.y) then return false end
  if (h.root or 0)>0 then return no('Something holds the feet of '..name(h):gsub('^The ','the ')..'.') end
  local why=P.refuse(h)
  if why then return no(why) end
  h.wings={s='up',t=0,a=atan2(h.fy,h.fx),v=min(h.pace or 0,6),om=0,vz=0,alt=World.z(h.x,h.y),gz=World.z(h.x,h.y),burst=0,beat=0,look=0,peak=0,x=h.x,y=h.y}
  h.sneak,h.gather,h.fishing,h.dash,h.swingT,h.casting,h.want=nil,nil,nil,nil,nil,nil,nil
  h.run=0
  G.act(h,'takeoff',UP,nil,{move=true})
  if not quiet then
    G.sound('gryphon_beat') gust(h,10,1.5)
    if h.mountPet then G.neigh(h.mountPet,'blow',.6) end
  end
  G.focusT,G.target=0,nil
  G.tell('takeoff',h)
  return true
end

-- The end of a flight ----------------------------------------------------------------------------------
-- Put the pair on the ground at once, for example before a journey by magic.
function G.grounded(h)
  h=h or G.hero
  h.wings,h.air,h.lean,h.glide,h.depth2=nil,nil,nil,nil,nil
end
local function touch(h,W)
  local fell=W.s=='fall' and W.why
  h.x,h.y=W.goal[1],W.goal[2]
  h.z=World.z(h.x,h.y)
  G.grounded(h)
  h.vx,h.vy,h.pace,h.run,h.openX,h.openY,h.dreadT=0,0,0,0,h.x,h.y,.4
  gust(h,12,1.7)
  G.burst(h.x,h.y,h.z+3,8,198,184,156,1.4,dust)
  G.sound('gryphon_land') G.shake=min(1,G.shake+.1)
  G.flow,G.focusT,G.spawnT=nil,0,0
  if fell then
    -- Nothing strikes the hero in the first moment on the ground.
    h.roll,h.rollT,h.rollX=1.6,nil,nil
    local p=h.mountPet
    if fell=='steed' and p then
      p.hp,p.rest=1,G.clock+1440
      G.neigh(p,'fall',.8)
      local who=G.steedName(p)
      G.getOff('leave')
      local m=G.findPet(p)
      if m then m.leaves=G.time+3 end
      G.say(who..' sinks to its knees. It rests for one day.','ff6a7a')
    end
  end
  if W.pilotDone then W.pilotDone() end
  G.tell('land',h,fell)
  G.visit()
end
-- Start the landing at x,y. The way down has the same time from each place, so it starts at once.
local function lower(h,W,x,y)
  W.s,W.t,W.goal,W.from,W.done,W.burst,W.slip='down',0,{x,y},{h.x,h.y,W.alt},nil,0,nil
end
P.lower=lower
function P.land(h)
  local W=h.wings
  if not W then return false end
  if W.s=='fall' or W.s=='up' and not h.air or W.pilot then return true end
  if W.s=='down' then
    -- The same button breaks the landing off.
    W.s,W.t,W.goal='air',0,nil
    G.sound('gryphon_beat')
    return true
  end
  local x,y,why=P.landing(h)
  if not x then
    return no(why=='water' and require 'ship'.at(h.x,h.y) and words.deck or words[why])
  end
  lower(h,W,x,y)
  G.sound('gryphon_glide')
  return true
end
-- The steed carries the hero to the closest free ground. why is hero for a hero without strength, or steed for a steed that falls.
function P.sink(h,why)
  local W=h.wings
  if not W or W.s=='fall' or W.s=='down' and why=='hero' then return end
  local x,y=P.ground(h.x,h.y,9)
  if x and World.z(x,y)-World.z(h.x,h.y)>60 then x=nil end
  -- A small place on a rock would hold a hero without his steed, so the ground leads on.
  if not x or why=='steed' then local a,b=World.shore(h.x,h.y) if a then x,y=a,b end end
  if not x then x,y=World.places.start[1],World.places.start[2] end
  W.s,W.t,W.why,W.goal,W.burst,W.back='fall',0,why,{x,y},0,nil
  h.swingT,h.casting,h.want=nil,nil,nil
  h.air=h.air or .01
  G.say(why=='steed' and name(h)..' is badly hurt. It carries you down.' or 'You are badly hurt. '..name(h)..' carries you down.','ff8a6a')
  if h.mountPet then G.neigh(h.mountPet,'hurt',.8) end
  G.tell('sink',h,why)
end
G.sink=P.sink

-- The way through the sky ----------------------------------------------------------------------------------
-- The height above the sea that the steed wants now. Higher ground ahead lifts it in time.
local function wanted(h,W)
  local z=World.z(h.x,h.y)
  local want=z+P.HIGH
  local v=max(4,W.v)
  for k=1,5 do
    local d=k*LOOK/5
    local x,y=h.x+cos(W.a)*d,h.y+sin(W.a)*d
    if x>1 and y>1 and x<D.W-2 and y<D.LAND-2 then
      local q=World.z(x,y)+P.HIGH-P.RISE*.8*d/v
      if q>want then want=q end
    end
  end
  return want
end
local function rise(h,W,want,up,down,dt)
  local vz=clamp((want-W.alt)*3.4,-down,up)
  W.vz=near(W.vz,vz,dt*420)
  W.vz=clamp(W.vz,-P.RISE,P.RISE)
  W.alt=W.alt+W.vz*dt
end
-- The way out of a closed sky: the mean of the open directions around the steed.
local function away(h,W)
  local sx,sy=0,0
  for r=5,17,6 do
    for k=0,11 do
      local a=k*pi/6
      local c,s=cos(a),sin(a)
      if not P.closed(h.x+c*r,h.y+s*r) then sx,sy=sx+c,sy+s end
    end
    if sx*sx+sy*sy>.5 then break end
  end
  local l=sqrt(sx*sx+sy*sy)
  if l<.5 then return -cos(W.a),-sin(W.a) end
  return sx/l,sy/l
end
-- Turn and change the speed. wx,wy is the direction that the player holds, or 0,0.
local function steer(h,W,q,wx,wy,k,dt)
  local moving=wx~=0 or wy~=0
  local want=(moving and q.speed or q.glide)*k
  if W.burst>0 then W.burst=W.burst-dt want=q.burst*k end
  local om=0
  if moving then
    local d=wrap(atan2(wy,wx)-W.a)
    -- A slow steed turns on a small circle.
    local top=(q.turn+(W.back and 1.4 or 0))*(1+.5*max(0,1-W.v/q.speed))
    om=clamp(d*7,-top,top)
    if abs(d)>2.8 then om=top*(W.side or 1) elseif abs(d)>.1 then W.side=d>0 and 1 or -1 end
    want=want*(1-.3*min(1,abs(d)/2.2))
  end
  W.om=near(W.om,om,dt*19)
  W.a=wrap(W.a+W.om*dt)
  W.v=near(W.v,want,dt*(want>W.v and (W.burst>0 and 46 or 17) or 9))
end
-- The rhythm of the wings: some beats, then a glide with still wings.
local function flap(h,W,q,moving,dt)
  W.beat=W.beat-dt
  if W.beat<=0 then W.soar=not W.soar W.beat=W.soar and 1.1+rnd()*1.4 or 1+rnd()*.9 end
  local glide=W.soar and moving or not moving and W.v<q.glide*1.6 and W.soar or W.vz<-24
  if W.vz>22 or W.burst>0 or W.v<q.speed*.6 and moving or abs(W.om)>q.turn*.75 or W.s=='up' then glide=false end
  h.glide=glide and 1 or 0
end
local function show(h,W,q,dt)
  local want=clamp(W.om/q.turn,-1,1)
  h.lean=(h.lean or 0)+(want-(h.lean or 0))*min(1,dt*7)
  h.fx,h.fy=cos(W.a),sin(W.a)
  h.vx,h.vy,h.pace=h.fx*W.v,h.fy*W.v,W.v
  W.gz=W.gz+(World.z(h.x,h.y)-W.gz)*min(1,dt*3)
end
local states={}
-- One step of the flight. G.updateHero calls it in place of a step of a ride.
function G.flyStep(h,row,wx,wy,dt)
  local W,q=h.wings,row.fly
  W.t=W.t+dt
  if W.back or (h.stun or 0)>0 then wx,wy=0,0 end
  states[W.s](h,W,q,wx,wy,dt,row)
  W=h.wings
  if not W then return end
  W.peak=max(W.peak,h.air or 0)
  if h.air and h.hp<h.max*WEAK and W.s~='fall' and W.s~='down' and not P.free then P.sink(h,'hero') end
  h.step=0
  -- The picture of a flyer comes after all things on the ground.
  h.depth2=(h.air or 0)>10 and 1e6+h.x+h.y or nil
end
-- The part of the speed that the cold and a heavy pack leave.
local function share(h,row)
  local k=1
  if (h.swift or 0)>0 then k=k*1.15 end
  if h.slow>0 and not row.steady then k=k*.75 end
  if h.load>h.maxLoad and not row.steady then k=k*.7 end
  return k
end
function states.up(h,W,q,wx,wy,dt,row)
  local moving=wx~=0 or wy~=0
  if not h.air then
    -- The steed gathers its strength on the ground.
    W.v=near(W.v,moving and 1.5 or 0,dt*14)
    if moving then W.a=wrap(W.a+clamp(wrap(atan2(wy,wx)-W.a)*8,-7,7)*dt) end
    World.move(h,cos(W.a)*W.v*dt,sin(W.a)*W.v*dt,.26)
    W.alt=World.z(h.x,h.y) W.gz=W.alt
    if W.t>=LIFT then h.air=.01 W.vz=60 gust(h,14,2.2) G.sound('gryphon_beat') end
  else
    local k=share(h,row)*min(1,.25+(W.t-LIFT)*1.3)
    steer(h,W,q,wx,wy,k,dt)
    h.x,h.y=clamp(h.x+cos(W.a)*W.v*dt,2,D.W-3),clamp(h.y+sin(W.a)*W.v*dt,2,D.LAND-3)
    rise(h,W,wanted(h,W),P.RISE,SINK,dt)
    local z=World.z(h.x,h.y)
    if W.alt-z>P.HIGH*.8 or W.t>2.4 then W.s,W.t='air',0 end
    h.air=max(.01,W.alt-z)
  end
  flap(h,W,q,true,dt)
  show(h,W,q,dt)
end
local bob=0
function states.air(h,W,q,wx,wy,dt,row)
  -- An own way of a pack, such as the flight of the keeper to a cave.
  if W.pilot then wx,wy=W.pilot(h,W,dt) if h.wings~=W or W.s~='air' then return end end
  local moving=wx~=0 or wy~=0
  -- A closed sky ahead turns the steed.
  if not P.free and not W.pilot then
    local d=4+W.v*.5
    local why=P.closed(h.x+cos(W.a)*d,h.y+sin(W.a)*d) or P.closed(h.x+cos(W.a)*d*.5,h.y+sin(W.a)*d*.5)
    if why then
      if not W.back and G.time>(P.toldT or 0) then P.toldT=G.time+5 G.say(why..' '..name(h)..' turns back.','ffb46a') G.sound('deny') end
      if not W.back then local x,y=away(h,W) W.back={x,y,t=0} end
      W.back.t,W.burst=0,0
    end
  end
  if W.back then
    local b=W.back
    b.t=b.t+dt
    wx,wy,moving=b[1],b[2],true
    if b.t>.25 and abs(wrap(atan2(b[2],b[1])-W.a))<.3 or b.t>1.6 then W.back=nil end
  end
  steer(h,W,q,wx,wy,share(h,row),dt)
  local x,y=h.x+cos(W.a)*W.v*dt,h.y+sin(W.a)*W.v*dt
  -- The wind of a storm throws the steed about.
  local w=P.gale and P.gale(h) or 0
  if w>0 then
    bob=bob+dt
    x,y=x+sin(bob*2.3)*w*dt*1.6,y+sin(bob*1.7+2)*w*dt*1.6
    W.alt=W.alt+sin(bob*5.1)*w*9*dt
    W.om=W.om+sin(bob*3.7)*w*dt*5
  end
  h.x,h.y=clamp(x,2,D.W-3),clamp(y,2,D.LAND-3)
  rise(h,W,wanted(h,W)+sin(W.t*1.5)*3,P.RISE,SINK,dt)
  h.air=max(1,W.alt-World.z(h.x,h.y))
  flap(h,W,q,moving,dt)
  show(h,W,q,dt)
end
function states.down(h,W,q,wx,wy,dt)
  local gx,gy=W.goal[1],W.goal[2]
  local zg=World.z(gx,gy)
  local left=W.alt-zg
  -- It brakes with its wings just above the ground.
  W.vz=near(W.vz,-clamp(left*6,30,P.RISE),dt*640)
  W.alt=max(zg,W.alt+W.vz*dt)
  left=W.alt-zg
  if not W.done and left<=19 then W.done=true G.act(h,'land',.8,nil,{move=true}) G.sound('gryphon_beat') end
  local u=1-left/max(1,W.from[3]-zg)
  u=clamp(u,0,1) u=u*u*(3-2*u)
  local x,y=h.x,h.y
  local tx,ty=W.from[1]+(gx-W.from[1])*u,W.from[2]+(gy-W.from[2])*u
  -- The speed of the flight ends in the first half of the way down.
  W.slip=near(W.slip or W.v,0,dt*max(12,(W.slip or W.v)*2.2))
  h.x,h.y=x+(tx-x)*min(1,dt*(2+u*14)),y+(ty-y)*min(1,dt*(2+u*14))
  if u<.6 then
    local nx,ny=h.x+cos(W.a)*W.slip*dt*(1-u/.6),h.y+sin(W.a)*W.slip*dt*(1-u/.6)
    if (nx-gx)^2+(ny-gy)^2<9 then h.x,h.y=clamp(nx,2,D.W-3),clamp(ny,2,D.LAND-3) end
  end
  local v=sqrt((h.x-x)^2+(h.y-y)^2)/max(dt,1e-4)
  local d=wrap(atan2(gy-h.y,gx-h.x)-W.a)
  W.om=near(W.om,(gx-h.x)^2+(gy-h.y)^2>1.2 and clamp(d*4,-2.4,2.4) or 0,dt*16)
  W.a=wrap(W.a+W.om*dt)
  W.v=v
  show(h,W,q,dt)
  h.glide=left>26 and 1 or 0
  h.air=max(.01,W.alt-World.z(h.x,h.y))
  if left<=.5 then touch(h,W) end
end
function states.fall(h,W,q,wx,wy,dt)
  local gx,gy=W.goal[1],W.goal[2]
  local dx,dy=gx-h.x,gy-h.y
  local d=sqrt(dx*dx+dy*dy)
  local zg=World.z(gx,gy)
  local turn=d>.8 and wrap(atan2(dy,dx)-W.a) or 0
  W.om=near(W.om,clamp(turn*5,-4,4),dt*24)
  W.a=wrap(W.a+W.om*dt)
  -- It flies on above the sea, and it goes down over the last tiles.
  W.v=near(W.v,d>10 and 15 or 2.2+d*.6,dt*(d>10 and 14 or 26))
  if d>.05 then local s=min(d,W.v*dt)*max(.35,cos(turn)) h.x,h.y=h.x+dx/d*s,h.y+dy/d*s end
  local want=zg+clamp((d-.4)*11,0,P.HIGH)
  if d>3 then want=max(want,wanted(h,W)-P.HIGH+42) end
  rise(h,W,want,P.RISE,P.RISE,dt)
  local z=World.z(h.x,h.y)
  W.alt=max(W.alt,z+.01)
  h.air=W.alt-z
  if not W.done and d<2.5 and W.alt-zg<=19 then W.done=true G.act(h,'land',.8,nil,{move=true}) end
  h.roll=max(h.roll or 0,.1)
  show(h,W,q,dt)
  h.glide=W.t%2.2>.9 and 1 or 0
  if d<.3 and W.alt-zg<=2 then touch(h,W) end
end

-- Buttons ----------------------------------------------------------------------------------------------------
-- R2 in the saddle. Return true when the press needs nothing more.
function P.button(h)
  if h.wings then P.land(h) return true end
  if h.y>=D.LAND or under(h.x,h.y) then return false end
  if h.seat then return true end
  P.takeoff(h)
  return true
end
-- B in the air: a burst of speed.
function P.burst(h,again)
  local W=h.wings
  if not W or W.s~='air' and not (W.s=='up' and h.air) or (h.stun or 0)>0 then return false end
  if again and (W.burst>.06 or h.stam<35) then return false end
  -- The long quill of the magpie makes each burst easier.
  local cost=X.mounts[h.mount].fly.cost*(h.flags.wings_quill and .67 or 1)
  if h.stam<cost then if not again then G.sound('deny') end return false end
  h.stam=h.stam-cost
  local fresh=W.burst<=0
  W.burst=.75
  if fresh then
    W.v=W.v+3
    G.sound('gryphon_beat')
    for i=1,6 do G.burst(h.x-h.fx*(.3+i*.12),h.y-h.fy*(.3+i*.12),W.alt+10,1,232,238,246,.6,{up=4,life=.45,fall=0,size=2}) end
  end
  return true
end

-- The call ---------------------------------------------------------------------------------------------------------
-- A flyer comes through the air to the hero, so no wall and no water holds it. riding.lua calls this in each frame.
function P.come(m,dt)
  local h,c=G.hero,m.comes
  if not c.sky then
    -- It starts behind the hero and outside the picture.
    local w,tall=G.view()
    local far=(w+tall)/32+3
    local a=atan2(h.fy,h.fx)+pi+(rnd()-.5)*.9
    local x,y=h.x+cos(a)*far,h.y+sin(a)*far
    local z=World.z(h.x,h.y)
    c.sky={x=clamp(x,3,D.W-4),y=clamp(y,3,D.LAND-4),t=0,side=rnd()<.5 and 1 or -1}
    m.x,m.y=c.sky.x,c.sky.y
    c.sky.alt=max(World.z(m.x,m.y),z)+P.HIGH+16
    m.fx,m.fy=-cos(a),-sin(a)
    c.here=nil
  end
  local s=c.sky
  s.t=s.t+dt
  local zh=World.z(h.x,h.y)
  local ax,ay=m.x-h.x,m.y-h.y
  local d=sqrt(ax*ax+ay*ay)
  -- It lands beside the hero when there is room, and else on his place.
  local tx,ty=h.x-h.fy*s.side*.8,h.y+h.fx*s.side*.8
  if not World.clear(tx,ty,.3) then tx,ty=h.x,h.y end
  local dx,dy=tx-m.x,ty-m.y
  local e=sqrt(dx*dx+dy*dy)
  local v=max(4,min(17,e*2.6))+(h.moving and 4 or 0)
  if e>.02 then
    local k=min(e,v*dt)/e
    m.x,m.y=m.x+dx*k,m.y+dy*k
    if e>.5 then m.fx,m.fy=dx/e,dy/e end
  end
  m.z=World.z(m.x,m.y)
  local want=zh+clamp((e-.3)*13,0,P.HIGH+16)
  s.alt=near(s.alt,max(want,m.z),130*dt)
  m.air=max(0,s.alt-m.z)
  m.depth2=m.air>24 and 1e6+m.x+m.y or nil
  m.glide=e>4 and 1 or 0
  if not s.down and m.air<22 and e<2.5 then s.down=true G.act(m,'land',.8,nil,{move=true}) G.sound('gryphon_beat',m) end
  if m.air<=1.5 and e<.6 or s.t>4 then
    m.air,m.glide,m.bank,m.depth2=nil,nil,nil,nil
    if not (h.rollX or h.fling or h.casting or (h.stun or 0)>0 or h.swingT and not h.struck) then
      if World.clear(tx,ty,.3) then m.x,m.y=tx,ty else m.x,m.y=h.x,h.y end
      gust(m,8,1.4)
      G.mountUp(m)
    end
  end
  return true
end
P.near,P.wrap,P.gust,P.name,P.states,P.show,P.steer=near,wrap,gust,name,states,show,steer
end
