-- What the files of the pack share: flags, gifts, the actions at the things of the map, the sounds that a creature hears,
-- the stone in the hand of the hero, and the jar of strong wine.
-- hero.flags holds what the hero did here. Each name starts with greek_.
--
-- For other packs:
--   G.noise(x,y,r,kind)      Tell that something made a sound at a place. r is how far it carries, in tiles.
--   G.listen(m,since)        The last sound that the creature m could hear after the time since: x, y, the time and the kind.
--   def.drinks=seconds       The creature cannot walk past a jar of strong wine. It drinks and sleeps for this time. The row is enough,
--                            and true gives a normal time. A pack that sets def.update later calls G.thirst(m,dt) in its own function.
--                            G.thirst moves the creature, and it returns true while the wine leads it.
local C={}
local floor,min,max,sqrt,cos,sin,pi=math.floor,math.min,math.max,math.sqrt,math.cos,math.sin,math.pi
local rnd=math.random
C.GOLD,C.GOOD,C.BAD,C.PALE='ffda48','9ae05a','ff6a7a','c8dcff'
C.acts={}                      -- The actions at the finds of the map, by the field act of the find.
C.folk={}                      -- People with a talk of their own, by their name.
C.stones,C.jars={},{}          -- The stones in the air, and the jars on the ground.
-- Each name of a flag is made one time, because frame code reads flags too.
local key=setmetatable({},{__index=function(t,k) local v='greek_'..k t[k]=v return v end})

function C.game(G,kit)
  local World,X,D=require 'world',require 'data',require 'defs'
  C.G,C.World,C.X,C.D,C.kit,C.P,C.LAND=G,World,X,D,kit,World.places.greek,D.LAND
  function C.flag(k) local f=G.hero.flags return f and f[key[k]] end
  function C.set(k,v) local h=G.hero h.flags=h.flags or {} h.flags[key[k]]=v==true and 1 or v or nil end
  function C.once(k,text,c) if C.flag(k) then return false end C.set(k,true) if text then G.say(text,c or C.GOLD) end return true end
  -- The number of the level of this cave where the body e stands, or nil.
  function C.level(cave,e) e=e or G.hero if e.y<C.LAND then return end local d,l=World.level(e.x,e.y) return d==World.places.dungeons[cave] and l or nil end
  function C.far(a,b) return (a.x-b.x)^2+(a.y-b.y)^2 end
  G.gates.greek_day=function() return not G.night() end
  G.gates.greek_night=function() return G.night() end

  -- Gifts -----------------------------------------------------------------------------
  function C.hand(it)
    local h=G.hero
    if G.add(it) then G.say('You get '..G.itemName(it)..'.',C.GOLD) return end
    G.say('Your pack is full. It lies at your feet.',C.BAD)
    G.bodies[#G.bodies+1]={body=true,x=h.x+h.fx*.4,y=h.y+h.fy*.4,z=h.z,icon=X.items[it.id].icon,t=900,age=0,name=G.itemName(it),items={it},tall=-10,lift=0,small=true,raised=true,prize='greek'}
  end
  function C.trove(x,y,name,items)
    local b={body=true,x=x,y=y,z=World.z(x,y),thing='chest_open',name=name,items=items,t=900,age=0,lift=0,tall=-8,raised=true,prize='greek'}
    G.bodies[#G.bodies+1]=b
    G.burst(x,y,b.z+8,16,255,220,120,2)
    return b
  end
  function C.say(m,text,o) o=o or {} G.open('say',{who=m.name,text=text,ask=o.ask,yes=o.yes,done=o.done}) return true end
  -- The base game gives each blow at least one point. This makes a blow that does nothing quiet, and it leaves no wound.
  function C.stop(o) if o then o.quiet,o.soft,o.pure,o.poison,o.bleed,o.sunder,o.ignite=true,true,true,nil,nil,nil,nil end return 0 end
  -- The part of the look of a body that points at a place, from -1 behind it to 1 before it.
  function C.front(m,x,y) local dx,dy=x-m.x,y-m.y local l=sqrt(dx*dx+dy*dy) return l<.01 and 1 or (dx*m.fx+dy*m.fy)/l end
  -- Turn slowly to a direction. speed is in radians for one second.
  function C.turn(m,dx,dy,speed,dt)
    local a,b=math.atan2(m.fy,m.fx),math.atan2(dy,dx)
    local d=(b-a+pi)%(2*pi)-pi
    local k=speed*dt
    a=a+(d>k and k or d<-k and -k or d)
    m.fx,m.fy=cos(a),sin(a)
    return math.abs(d)<=k
  end
  -- Take a creature out of the realm without a body.
  function C.remove(m) for i=#G.mobs,1,-1 do if G.mobs[i]==m then G.drop(m) table.remove(G.mobs,i) return end end end
  local spot={x=0,y=0,edge=.1}
  -- Walk to a place. A body in the middle of a wall uses the way of the large bodies. It returns the distance that is left.
  function C.walk(m,x,y,speed,dt)
    local dx,dy=x-m.x,y-m.y
    local d=sqrt(dx*dx+dy*dy)
    if d<.05 then return d end
    if m.r>=.5 and not (m.homing and G.time<m.homing) then
      if World.way(m.x,m.y,x,y,m.r,m.boat,m.force) then m.homing=nil else
        spot.x,spot.y=x,y
        local a,b=C.stride(m,spot)
        if a then dx,dy=a,b end
      end
    end
    local l=sqrt(dx*dx+dy*dy)
    kit.walk(m,dx,dy,min(speed,l/dt),dt)
    return d
  end
  C.stride=function(m,t) return kit.flowStep(m,t) end

  -- A hero high in the air on a gryphon wakes nothing, and nobody hears his feet.
  function C.high(h) return (h.air or 0)>20 end

  -- Sounds ------------------------------------------------------------------------------
  -- One place for the hero and one for the things that he throws, so his own feet do not cover the sound of a stone.
  local mine,other={x=0,y=0,r=0,t=-9},{x=0,y=0,r=0,t=-9}
  function G.noise(x,y,r,kind)
    local q=kind=='hero' and mine or other
    q.x,q.y,q.r,q.t,q.kind=x,y,r,G.time,kind
  end
  local function hears(m,q,since) return q.t>since and q.t<=G.time and (q.x-m.x)^2+(q.y-m.y)^2<q.r*q.r end
  function G.listen(m,since)
    local q=hears(m,other,since) and other or hears(m,mine,since) and mine
    if q then return q.x,q.y,q.t,q.kind end
  end
  local stepT=0
  G.on('update',function(dt)
    local h=G.hero
    stepT=stepT-dt
    if stepT<=0 then
      stepT=.3
      if h.moving and not (h.shade or h.sneak or h.boat or C.ride or C.high(h)) then G.noise(h.x,h.y,h.mount and 14 or 9,'hero') end
    end
    if not h.shade and not C.high(h) and h.swung and h.swingT and h.greekSwing~=h.swingT then h.greekSwing=h.swingT G.noise(h.x,h.y,10,'hero') elseif not h.swingT then h.greekSwing=nil end
  end)

  -- The stone in the hand -----------------------------------------------------------------
  local REACH=8
  -- Find where a stone comes down. A wall on the way stops it.
  local function aim()
    local h=G.hero
    local t=G.target and not G.target.dead and C.far(G.target,h)<REACH*REACH and G.target
    if not t then
      local best=REACH*REACH
      for i=1,#G.mobs do local m=G.mobs[i]
        if not (m.dead or m.pet or m.npc or m.under or m.side=='prey' or m.side=='ally') and m.look then
          local d=C.far(m,h)
          if d<best and C.front(h,m.x,m.y)>.5 then best,t=d,m end
        end
      end
    end
    local x,y=h.x+h.fx*6.5,h.y+h.fy*6.5
    if t then x,y=t.x,t.y end
    local n=math.ceil(sqrt((x-h.x)^2+(y-h.y)^2)*4)
    for k=1,n do
      local u,v=h.x+(x-h.x)*k/n,h.y+(y-h.y)*k/n
      local th=World.thing[World.at(u,v)]
      if th>0 and World.solid[th]==1 and World.low[th]==0 and D.things[th].wall then x,y=h.x+(x-h.x)*(k-1.5)/n,h.y+(y-h.y)*(k-1.5)/n t=nil break end
    end
    return x,y,t
  end
  function C.throw()
    local h=G.hero
    if h.cool>0 or h.casting or h.mount or C.ride or G.time<(h.greekStone or 0) then return false end
    local x,y,t=aim()
    G.face(h,x,y)
    h.greekStone=G.time+.7 h.cool=max(h.cool,.45)
    G.act(h,'throw',.6,.24,{move=true})
    local d=sqrt((x-h.x)^2+(y-h.y)^2)
    C.stones[#C.stones+1]={x0=h.x,y0=h.y,x=h.x,y=h.y,x1=x,y1=y,t=-.2,time=max(.3,d*.075),high=8+d*3,lift=14,target=t}
    G.sound('swing',h,.7,1.3)
    return true
  end
  G.on('update',function(dt)
    for i=#C.stones,1,-1 do
      local s=C.stones[i]
      s.t=s.t+dt
      local u=max(0,min(1,s.t/s.time))
      s.x,s.y,s.lift=s.x0+(s.x1-s.x0)*u,s.y0+(s.y1-s.y0)*u,16*(1-u)+4*s.high*u*(1-u)
      if u>=1 then
        table.remove(C.stones,i)
        local z=World.z(s.x,s.y)
        G.burst(s.x,s.y,z+3,7,170,160,146,1.4)
        G.sound('greek_pebble',s,1,1,16)
        G.noise(s.x,s.y,13,'stone')
        G.tell('stone',s.x,s.y,s)
        if s.target and not s.target.dead and C.far(s.target,s)<1.4 and not s.used and G.hostile(s.target,G.hero) then G.hurt(s.target,3+G.hero.stat.might*.05,G.hero,{stone=true}) end
      end
    end
  end)

  -- Strong wine ---------------------------------------------------------------------------
  function C.jar(x,y) C.jars[#C.jars+1]={x=x,y=y,z=World.z(x,y),t=300} G.sound('greek_jar',C.jars[#C.jars]) return C.jars[#C.jars] end
  G.on('update',function(dt) for i=#C.jars,1,-1 do local j=C.jars[i] j.t=j.t-dt if j.t<=0 or j.empty then table.remove(C.jars,i) end end end)
  local function nearest(m)
    local best,q=144
    for i=1,#C.jars do local j=C.jars[i] local d=C.far(m,j) if d<best and not (j.by and j.by~=m) and World.sight(m.x,m.y,j.x,j.y) then best,q=d,j end end
    return q
  end
  local poses={cyclops={'drink','sleep','wake'},human={'drink','sit','look'}}
  function C.wake(m,struck)
    local w=m.wine
    if not w then return end
    if w.jar then w.jar.by=nil end
    m.wine,m.hold=nil,nil
    if w.state=='sleep' then
      -- A creature that wakes up is not thirsty for a time.
      m.dryT=G.time+20
      m.asleep=nil m.target,m.alert=struck and G.hero or m.target,struck and 8 or nil
      G.act(m,w.pose[3],1.2)
      if struck then G.word(m,'Awake','ffb46a') end
    end
  end
  function G.thirst(m,dt)
    local w=m.wine
    if not w then
      if #C.jars==0 or m.pet or m.yield or m.asleep or m.deed or m.blindT or (m.stun or 0)>0 or G.time<(m.dryT or 0) then return false end
      local j=nearest(m)
      if not j then return false end
      j.by=m
      w={state='go',jar=j,t=12,pose=poses[type(m.look)=='table' and m.look.model] or poses.human}
      m.wine=w m.target,m.wind=nil,nil
      G.word(m,'Wine','e06a8a')
      return true
    end
    m.target,m.wind=nil,nil
    w.t=w.t-dt
    if w.state=='go' then
      if w.jar.empty or w.jar.t<=0 or w.t<=0 then w.jar.by=nil m.wine=nil m.dryT=G.time+4 return false end
      if sqrt(C.far(m,w.jar))<m.edge+.75 then
        G.face(m,w.jar.x,w.jar.y)
        w.state,w.t='drink',2.8 w.jar.empty=true
        G.act(m,w.pose[1],2.8) G.sound('greek_gulp',m)
      else C.walk(m,w.jar.x,w.jar.y,m.def.speed,dt) end
    elseif w.state=='drink' then
      w.gulp=(w.gulp or .8)-dt if w.gulp<=0 and w.t>.4 then w.gulp=.75 G.sound('greek_gulp',m) end
      if w.t<=0 then
        -- The second jar helps for half of the time.
        m.wined=(m.wined or 0)+1
        w.state,w.t='sleep',m.def.drinks/m.wined
        m.hold,m.asleep=w.pose[2],true
        G.word(m,'Asleep','c8a0ff')
        if m.def.id=='cyclops' then C.once('know_wine') end
      end
    else
      w.snore=(w.snore or .6)-dt
      if w.snore<=0 then w.snore=2.6 G.sound('greek_snore',m) G.float(m,'z','c8dcff') end
      if w.t<=0 then C.wake(m) end
    end
    return true
  end
  -- A blow at a sleeper is hard, and it wakes him.
  function C.sleeper(m,amount,source)
    local w=m.wine
    if not w then return amount end
    if w.state=='sleep' then if source then G.word(m,'Asleep x2','ffda48') C.wake(m,true) return amount*2 end
    elseif source then C.wake(m) m.dryT=G.time+6 end
    return amount
  end
  -- The old giants of the realm like it too. The row of a creature needs only the field drinks. A lord sleeps for a short time.
  for id,s in pairs{ogre=30,ettin=24,troll=30} do local c=X.creatures[id] if c and type(c.drinks)~='number' then c.drinks=s end end
  for _,c in pairs(X.creatures) do
    if c.drinks then
      if c.drinks==true then c.drinks=(c.lord or c.boss) and 4 or 24 end
      local update,harm=c.update,c.harm
      c.update=function(m,dt) if (m.wine or #C.jars>0) and G.thirst(m,dt) then return true end return update and update(m,dt) or false end
      c.harm=function(m,amount,source,o) if harm then amount=harm(m,amount,source,o) if amount<=0 then return amount end end return m.wine and C.sleeper(m,amount,source) or amount end
    end
  end

  -- A save from another version, or a damaged one, can hold a wrong value.
  G.on('load',function(h)
    for k,v in pairs(h.flags or {}) do
      if type(k)=='string' and k:sub(1,6)=='greek_' and k~='greek_thread' then
        v=v==true and 1 or tonumber(v)
        h.flags[k]=v and v==v and v~=0 and v>-1e9 and v<1e9 and v or nil
      end
    end
  end)
end
function C.fresh() C.ride=nil for k=#C.stones,1,-1 do C.stones[k]=nil end for k=#C.jars,1,-1 do C.jars[k]=nil end end

-- The finds of the map that have an action, and the row that the focus needs for each one.
function C.finds()
  local l={}
  for _,q in ipairs(C.P.finds) do
    local a=C.acts[q.act]
    if a then q.run,q.offer=a,{kind='greek',label=a.label,run=a.use,find=q,x=q.x+.5,y=q.y+.5} l[#l+1]=q end
    C[q.key]=q
  end
  C.list=l
end
function C.deeds(M,kit)
  local G=C.G
  C.M=M
  M.do_.greek=function(f) f.run(f) G.focusT=0 end
  local talk=M.do_.talk
  M.do_.talk=function(f)
    local m,h=f.mob,G.hero
    local fn=(m.npc or m.greekTalk) and not m.pet and not h.shade and C.folk[m.greekTalk or m.npc.name]
    if fn then G.face(m,h.x,h.y) m.ai=5 m.wx=nil if fn(m,h) then return end end
    return talk(f)
  end
  local list=C.list
  G.on('focus',function(h,offer)
    if h.shade or C.ride then return end
    for i=1,#list do
      local q=list[i]
      local a=q.run
      local dx,dy=q.x+.5-h.x,q.y+.5-h.y
      local d=dx*dx+dy*dy
      if d<a.r*a.r and (not a.able or a.able(h,q)) then offer(max(.1,sqrt(d)-(a.wide or .3)),q.x+.5,q.y+.5,q.offer) end
    end
  end)
end
return C
