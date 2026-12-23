-- The high nests, the wild gryphons and their eggs, the hawk from the egg, and the way down from a rock.
local World,X,D=require 'world',require 'data',require 'defs'
local floor,max,min,abs,sqrt,sin,cos,atan2,pi=math.floor,math.max,math.min,math.abs,math.sqrt,math.sin,math.cos,math.atan2,math.pi
local rnd=math.random
return function(G,kit,P)
local dist,face,clamp=kit.dist,kit.face,kit.clamp
local words=require 'more.wings.words'
local C=X.creatures
local GOLD,GOOD,BAD=P.gold,P.good,P.bad
local PL=World.places.wings or {nests={},wild={}}
local function flags() return G.hero.flags end
P.nestAt={}
for _,q in ipairs(PL.nests or {}) do P.nestAt[q.id]=q end
-- The place of the dead tree with copper wire, for the creature that rests there.
function P.perch() local q=P.nestAt.storm if q then return q.x-1.5,q.y-1.5 end end

-- Give the hero an item. It lies at his feet when his pack is full.
local function hand(it)
  local h=G.hero
  if G.add(it) then require('deeds').got(it) G.say('You get '..G.itemName(it)..'.',GOLD) return end
  G.say('Your pack is full. It lies at your feet.',BAD)
  G.bodies[#G.bodies+1]={body=true,x=h.x+h.fx*.4,y=h.y+h.fy*.4,z=h.z,icon=X.items[it.id].icon,t=900,age=0,name=G.itemName(it),items={it},tall=-10,lift=0,small=true,raised=true,prize='wings'}
end
P.hand=hand

-- The high nests --------------------------------------------------------------------------------------
local gifts={
  quill=function(h) h.flags.wings_quill=true hand(G.item('feather',60)) G.say('A burst in the air costs a third less stamina now.',GOLD) end,
  hawk=function(h) h.flags.wings_hawk=G.clock hand(G.item('hawk_egg')) end,
  bottle=function(h) hand(G.item('sky_letter')) h.flags.wings_letter=true end,
  acorn=function() hand(G.item('golden_acorn')) end,
  -- The flag tells the page of the dyes in the Book of Deeds.
  dye=function(h) h.flags.weaver_moon_silver=true hand(G.item('dye_moon_silver')) end,
  map=function() local it=G.item('treasure_map') it.dig=rnd(#World.places.digs) hand(it) end,
  eye=function() hand(G.relic('north_eye')) end,
  storm=function() hand(G.item('squall_scale')) end
}
function P.known() local n=0 for _,q in ipairs(words.nests) do if flags()['wings_nest_'..q.id] then n=n+1 end end return n end
function P.look(q)
  local h=G.hero
  local key='wings_nest_'..q.id
  if h.flags[key] then G.say('The nest is empty now. You were here.') return end
  h.flags[key]=true
  h.fame=h.fame+8
  local list={}
  for i,s in ipairs(q.sees) do list[i]=s end
  if q.id=='bottle' then for _,s in ipairs(words.letter) do list[#list+1]=s end end
  G.sound('rank')
  G.burst(h.x,h.y,h.z+14,16,255,226,150,1.6)
  G.open('say',{who=q.name,text=list,done=function()
    gifts[q.id](h)
    local n=P.known()
    G.say('A high nest. You know '..n..' of '..#words.nests..'.',GOLD)
    if n==#words.nests then
      h.fame=h.fame+60 h.gold=h.gold+1000
      G.say('You know each high nest of the realm. Hild Skarrow pays 1000 gold for the story.',GOLD) G.sound('coin')
    end
  end})
end

-- The way down ---------------------------------------------------------------------------------------------
-- A hero on a rock without a way can climb down when his steed does not come. P.lonely holds the place at the foot of the rock.
local function check()
  local h=G.hero
  P.lonely=nil
  if h.mount or h.boat or h.ship or h.y>=D.LAND or h.shade then return end
  local x,y=World.shore(h.x,h.y)
  if x and (x-h.x)^2+(y-h.y)^2>9 then P.lonely={x=x,y=y} end
end
G.on('dismount',function(h,p,why) if why~='boat' and why~='death' then P.checkT=.5 end end)
G.on('load',function() P.checkT=.5 end)
function P.descend()
  local q=P.lonely
  if not q then return end
  G.travel(q.x,q.y,true)
  P.lonely=nil
  G.sound('thump')
  G.say('You climb down. It takes a long time, and nobody sees it.')
end

-- The wild gryphons ---------------------------------------------------------------------------------------------
-- They are calm. Close to the eggs they spread their wings, and closer than NEAR they attack. Beyond FAR they are calm again.
local WARN,NEAR,FAR=8,3.1,11
local function nestOf(m)
  for _,q in ipairs(PL.wild or {}) do if (m.mob=='gryphon_white')==(q.id=='white') and (m.x-q.x)^2+(m.y-q.y)^2<144 then return q end end
end
-- The two parents have one post each: the first one beside the nest, and the second one behind it.
local posts={{2.5,-.7},{-.9,-2.6}}
G.on('spawn',function(m)
  if m.mob~='gryphon' and m.mob~='gryphon_white' or m.pet or m.kept then return end
  local q=nestOf(m)
  if not q then return end
  local n=1
  for _,o in ipairs(G.mobs) do if o~=m and o.nest==q and not o.dead and not o.pet and o.post==posts[1] then n=2 end end
  m.nest,m.post=q,posts[n]
  local x,y=q.x+m.post[1],q.y+m.post[2]
  if World.clear(x,y,m.def.body or .45) then m.x,m.y,m.hx,m.hy=x,y,x,y m.z=World.z(x,y) end
end)
local function carries() return G.count('gryphon_egg')>0 end
local function wild(m,dt)
  local h,q=G.hero,m.nest
  local d=sqrt((h.x-q.x)^2+(h.y-q.y)^2)
  local seen=not h.shade and not (h.wings and G.aloft(h))
  local friend=q.id=='white' and (carries() or flags().wings_home)
  if m.angry or m.target==h then
    -- The fight ends when the hero leaves the nest alone.
    if d>FAR or friend or not seen then
      m.angry,m.angryT,m.target,m.wind=nil,nil,nil,nil
      G.stopDeed(m)
      m.homeT=nil m.wx,m.wy=m.hx,m.hy
      if d>FAR and d<20 and G.time>(P.calmT or 0) then P.calmT=G.time+3 G.say('The gryphon goes back to its eggs.',GOOD) end
      return true
    end
    m.hold=nil
    return false
  end
  if friend and d<9 then
    m.hold=nil
    if m.free then return false end
    if dist(m,h)>.4 then face(m,h.x,h.y) end
    -- One of the two parents kneels.
    if flags().wings_home and not h.steeds.gryphon_white and d<7 then
      local other
      for _,o in ipairs(G.mobs) do if o~=m and o.nest==q and o.yield and not o.dead then other=true end end
      if not other then m.free=true G.bow(m,60) P.hint('friend','The White Gryphon kneels. Go to it with an open hand.') end
    end
    return true
  end
  if seen and d<NEAR and not h.sneak then
    m.hold=nil
    m.angry,m.angryT,m.target=h,14,h
    if G.time>(P.angryT or 0) then P.angryT=G.time+3 G.voice(m,'call',1,true) G.say('You are too close to the eggs! Go away from the nest, and it lets you live.',BAD) end
    return false
  end
  if seen and d<WARN then
    if m.hold~='threat' then
      m.hold='threat'
      if G.time>(P.warnT or 0) then P.warnT=G.time+9 G.voice(m,'call',.9,true) G.act(m,'scream',1) end
      P.hint('nest','The gryphon spreads its wings over the eggs. Look, but do not go closer.')
    end
    -- It goes back to its post first, and then it stands there with wide wings.
    local ex,ey=m.hx-m.x,m.hy-m.y
    if ex*ex+ey*ey>1.4 then m.hold=nil kit.walk(m,ex,ey,(m.def.speed or 4)*.7,dt)
    else m.moving=0 if dist(m,h)>.4 then face(m,h.x,h.y) end end
    return true
  end
  m.hold=nil
  return false
end
for _,id in ipairs{'gryphon','gryphon_white'} do
  local c=C[id]
  local update=c.update
  c.update=function(m,dt)
    if update and update(m,dt) then return true end
    if m.nest and not m.pet and not m.yield then return wild(m,dt) end
    return false
  end
end
-- The hero lays the stolen egg into the white nest.
function P.layEgg()
  local h=G.hero
  if not carries() then return end
  G.take('gryphon_egg',G.count('gryphon_egg'))
  h.flags.wings_home=true
  h.fame=h.fame+20 h.honour=h.honour+20
  G.sound('rank')
  local q=P.wild.white
  G.burst(q.x,q.y,World.z(q.x,q.y)+10,26,230,240,255,1.8)
  G.say('You lay the egg beside the others. It stops tapping.',GOLD)
  for _,m in ipairs(G.mobs) do if m.mob=='gryphon_white' and m.nest and not m.dead then m.angry,m.target=nil,nil G.voice(m,'call',.8,true) break end end
end
P.wild={}
for _,q in ipairs(PL.wild or {}) do P.wild[q.id]=q end
-- The stolen egg lies beside the fire of the poachers until the hero has it.
local function stolen() return PL.camp and not flags().wings_home and not carries() end
P.stolen=stolen

-- The offers ---------------------------------------------------------------------------------------------------------
G.on('focus',function(h,offer)
  if h.shade or h.wings then return end
  for i,q in ipairs(words.nests) do
    local at=P.nestAt[q.id]
    if at and not h.flags['wings_nest_'..q.id] then
      local d=sqrt((at.x-h.x)^2+(at.y-h.y)^2)
      if d<2.4 then offer(d-3,at.x,at.y,{kind='wings_nest',label='Look into the nest',nest=q,x=at.x,y=at.y,name=q.name}) end
    end
  end
  if h.mount then return end
  if P.lonely then offer(3,h.x,h.y,{kind='wings_down',label='Climb down',x=h.x,y=h.y}) end
  if stolen() then
    local c=PL.camp
    local d=sqrt((c.x-h.x)^2+(c.y-h.y)^2)
    if d<1.8 then offer(d-2,c.x,c.y,{kind='wings_steal',label='Take the egg',x=c.x,y=c.y,name='A white egg'}) end
  end
  local w=P.wild.white
  if w and carries() then
    local d=sqrt((w.x-h.x)^2+(w.y-h.y)^2)
    if d<2.6 then offer(d-2,w.x,w.y,{kind='wings_lay',label='Lay the egg into the nest',x=w.x,y=w.y,name='The white nest'}) end
  end
end)

-- The hawk from the egg ------------------------------------------------------------------------------------------------------
local DAY=1440
local tick=0
local function hatch(h)
  if G.count('hawk_egg')==0 or not h.flags.wings_hawk or G.clock-h.flags.wings_hawk<DAY or h.wings or h.shade or h.y>=D.LAND then return end
  if not G.hasPlace('cliff_hawk') then
    if G.time>(P.fullT or 0) then P.fullT=G.time+90 G.say('The egg in your pack moves. It waits until a pet has left you.','ffb46a') end
    return
  end
  G.take('hawk_egg',1)
  h.flags.wings_hawk=nil
  local p={mob='cliff_hawk',name='Cliff Hawk'}
  h.pets[#h.pets+1]=p
  local x,y=G.place(h.x+.8,h.y+.4)
  local m=G.callPet(p,x,y)
  G.burst(x,y,World.z(x,y)+16,20,240,228,190,1.6)
  G.voice(m,'call',1,true) G.sound('rank')
  G.say('Something breaks in your pack. A young hawk climbs out and eats your bread. It thinks that you are its mother.',GOLD)
end
-- The hawk flies with a hero in the air and strikes the foes there.
local function wing(m,dt)
  local h,s=G.hero,m.sky
  if not m.pet then return false end
  if not s then
    if not (h.wings and G.aloft(h)) or m.stay or dist(m,h)>16 then return false end
    s=P.lift(m)
    s.s='with'
  end
  s.t=s.t+dt
  m.moving=.1
  if (h.shade or not h.wings or h.wings.s=='fall') and s.s~='leave' then s.s,s.t,s.gx='leave',0,nil end
  if s.s=='leave' then P.leave(m,dt) return true end
  local foe
  if not P.quiet then for _,q in ipairs(G.mobs) do if q~=m and q.sky and not q.dead and q.side=='foe' and dist(q,h)<12 then foe=q break end end end
  m.cool=max(0,(m.cool or 0)-dt)
  local tx,ty,alt,v
  if foe and m.cool<=0 then
    tx,ty,alt,v=foe.x,foe.y,foe.sky.alt+4,17
    if dist(m,foe)<.9 and abs(s.alt-foe.sky.alt)<30 then
      G.act(m,'dive',.5,.2,{move=true})
      local c=m.def
      G.hurt(foe,(c.lo+rnd()*(c.hi-c.lo))*1.6,m,{sky=true})
      m.cool=1.8
    end
  else
    s.a=s.a+dt*.9
    -- The way of the hero in the next moment counts, so that the hawk does not stay behind.
    tx,ty=h.x-h.fx*1.6+cos(s.a)*1.7+(h.vx or 0)*.2,h.y-h.fy*1.6+sin(s.a)*1.7+(h.vy or 0)*.2
    alt,v=h.wings.alt+10+6*sin(s.a*1.3),21
  end
  local dx,dy=tx-m.x,ty-m.y
  local d=sqrt(dx*dx+dy*dy)
  local k=min(1,min(v*dt,d*min(1,dt*5))/max(.001,d))
  m.x,m.y=m.x+dx*k,m.y+dy*k
  if d>.6 then local e=min(1,dt*8) m.fx,m.fy=m.fx+(dx/d-m.fx)*e,m.fy+(dy/d-m.fy)*e local l=max(.05,sqrt(m.fx*m.fx+m.fy*m.fy)) m.fx,m.fy=m.fx/l,m.fy/l end
  if d>30 then m.x,m.y=h.x-h.fx*8,h.y-h.fy*8 end
  P.climb(m,dt,alt)
  return true
end
C.cliff_hawk.update=wing
G.on('update',function(dt)
  local h=G.hero
  if P.checkT then P.checkT=P.checkT-dt if P.checkT<=0 then P.checkT=nil check() end end
  if P.lonely and (h.mount or (h.x-(P.lonely.hx or h.x))^2>400) then P.lonely=nil end
  tick=tick-dt
  if tick>0 then return end
  tick=1
  hatch(h)
  local b=PL.box
  if b and G.openChests[floor(b.y)*D.W+floor(b.x)] then h.flags.wings_box=true end
end)
-- The clock of a new realm starts at 0 again.
G.on('reset',function() P.lonely,P.checkT,P.toldT,P.angryT,P.warnT,P.calmT,P.fullT,P.chide=nil,.5,nil,nil,nil,nil,nil,nil end)
G.on('visit',function() if P.lonely then P.checkT=.1 end end)

-- The pictures --------------------------------------------------------------------------------------------------------------
local R,ids
local function put(draw,sprite,x,y,z,depth,scale)
  if not sprite then return end
  local e=draw.temp()
  e.x,e.y,e.z,e.sprite,e.depth2,e.scale=x,y,z,sprite,depth or x+y,scale
  if draw.visible(e) then draw.push(e) end
end
local function strips(draw,name,x,y,w,h)
  local z=World.z(x+w/2,y+h/2)
  for n=1,w+h-1 do
    local a,b=n<=w and x+n-1 or x+w-1,n<=w and y+h-1 or y+h-1-(n-w)
    put(draw,ids[name..'_'..n],x+w/2,y+h/2,z,a+b+.99)
  end
end
local eggs={{-.42,.05},{.12,-.3},{.3,.32}}
local function clutch(draw,q,sprite,n)
  local z=World.z(q.x,q.y)
  for k=1,n do put(draw,sprite,q.x+eggs[k][1],q.y+eggs[k][2],z+3,q.x+q.y+.2+k*.01) end
end
G.on('scene',function(scene,draw)
  -- The rules test has no screen.
  if not love or not draw.push then return end
  if not R then R=package.loaded.render if not R then return end ids=R.sprites end
  if not ids.wings_nest_1 then return end
  local h=G.hero
  if h.y>=D.LAND then return end
  local function near(q,r) return abs(q.x-h.x)+abs(q.y-h.y)<(r or 44) end
  for i=1,#words.nests do
    local q=words.nests[i]
    local at=P.nestAt[q.id]
    if at and near(at) then
      local z=World.z(at.x,at.y)
      put(draw,q.id=='storm' and ids.wings_nest_1 or ids.wings_nest_3,at.x,at.y,z,at.x+at.y-.4)
      if q.id=='storm' then put(draw,ids.wings_tree,at.x-1.5,at.y-1.5,World.z(at.x-1.5,at.y-1.5),at.x+at.y-3) end
      if not h.flags['wings_nest_'..q.id] then
        -- What the nest holds shines from time to time.
        put(draw,ids[q.id=='hawk' and 'wings_egg_3' or q.icon],at.x,at.y,z+(q.id=='hawk' and 2 or 9),at.x+at.y+.3,q.id~='hawk' and .7 or nil)
        if rnd()<.03 then G.burst(at.x+(rnd()-.5)*.7,at.y+(rnd()-.5)*.7,z+8+rnd()*6,1,255,236,170,.2,{up=8,life=.6,fall=0,size=2}) end
        if scene.lampPower>.05 then draw.lamp(at.x,at.y,z+8,P.shine) end
      end
    end
  end
  for i=1,#(PL.wild or {}) do
    local q=PL.wild[i]
    if near(q) then
      put(draw,ids['wings_nest_'..i],q.x,q.y,World.z(q.x,q.y),q.x+q.y-.9)
      clutch(draw,q,ids['wings_egg_'..i],i==1 and 3 or h.flags.wings_home and 3 or 2)
    end
  end
  local c=PL.camp
  if c and stolen() and near(c) then put(draw,ids.wings_egg_2,c.x,c.y,World.z(c.x,c.y),c.x+c.y+.1) end
  local t=PL.roost
  if t and near(t,52) then
    strips(draw,'wings_tower',t.tower[1],t.tower[2],2,2)
    for k=1,#t.beds do local b=t.beds[k] put(draw,ids.wings_nest_3,b[1],b[2],World.z(b[1],b[2]),b[1]+b[2]-.9) end
    put(draw,ids.wings_perch,t.perch[1],t.perch[2],World.z(t.perch[1],t.perch[2]))
  end
end)
P.shine={255,232,170,50}
end
