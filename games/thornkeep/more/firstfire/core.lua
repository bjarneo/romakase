-- The state of the story, the embers, the stair, the doors and the floats.
-- The flags in hero.flags start with firstfire_:
--   open        The hero opened the stair with the three embers.
--   port        The port of The Ash Gate is up.
--   wheel1 to 3 The two wheels of The Chain Works and the one of The Hall of Wings turned, so their platforms run.
--   free1 to 9  The captive with this number is free.
--   door1 to 3  The door of The Dark Gallery with this number is open, and its span of light stands.
--   dark        The Gloam Lord fell once, so the way of light in the south of The Dark Gallery stands.
--   ferry       The number of the shore where the ferry of bone lies.
--   steed       The gryphon of The Hall of Wings is free.
--   camp1 to 6  The fire of this resting place burns.
--   won         Surtar fell. The value is the minute of the clock.
--   ended       The last text of the story was on the screen.
--   feast       The day of the clock on which the feast in Rowanmere ends.
--   told0 to 5  The Warden gave this speech: 1 to 3 for the embers, 4 for all of them, and 5 after the fall of Surtar.
--   kill_...    The hero killed one of these creatures in this cave.
--   hint_...    The game told this rule once.
local C={}
local floor,min,max,abs,sqrt,sin,cos,pi=math.floor,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.pi
C.GOLD,C.GOOD,C.BAD,C.FIRE,C.DARK='ffda48','9ae05a','ff6a7a','ffb060','c89aff'
-- The three embers: the item, the cave, and what the stone says about the way to it.
C.embers={
  {id='ember_1',cave='The Silk Deeps',boss='old_spindle',at='Old Spindle keeps it at the end of The Silk Deeps.'},
  {id='ember_2',cave='The Winterway',flag='winterway_ember',at='A queen of The Winterway keeps it. She gives it to a victor, or to a friend.'},
  {id='ember_3',cave='The Wyrm Stair',boss='orm',at='Orm lies on it at the end of The Wyrm Stair.'}}
-- The stones of the lake: the seconds of one turn, above the lava, with a warning and below it, and the delay from one stone to the next one.
C.WAVE={turn=7.2,up=3.9,warn=1.1,late=1.1}
C.FALL=.2                  -- The part of the health that a fall costs.
-- Each name of a flag is made one time, because frame code reads flags too.
local function names(front) return setmetatable({},{__index=function(t,k) local v=front..k t[k]=v return v end}) end
local key,told=names 'firstfire_',names 'hint_'
C.door,C.wheel,C.free=names 'door',names 'wheel',names 'free'

function C.game(G,kit,P)
  local World,D,X=require 'world',require 'defs',require 'data'
  local q=World.places.firstfire
  local F,W=D.f,D.W
  C.G,C.kit,C.P,C.q,C.World=G,kit,P,q,World
  local FLOAT=F.ff_float
  function C.flag(k) local f=G.hero.flags return f and f[key[k]] end
  function C.set(k,v) local h=G.hero h.flags=h.flags or {} h.flags[key[k]]=v h.dirty=true end
  local flag,set=C.flag,C.set
  -- Tell a rule one time.
  function C.hint(id,text,c) id=told[id] if not flag(id) then set(id,true) G.say(text,c or C.GOLD) return true end return false end
  -- The level of a place in this cave, or nil.
  function C.levelOf(x,y)
    for l=1,#q.level do local v=q.level[l] if x>=v[1] and x<v[1]+64 and y>=v[2] and y<v[2]+64 then return l end end
  end
  function C.each(id,fn) for i=#G.mobs,1,-1 do local m=G.mobs[i] if m.mob==id and not m.dead then fn(m) end end end
  function C.drop(m) for i=#G.mobs,1,-1 do if G.mobs[i]==m then G.drop(m) table.remove(G.mobs,i) return end end end
  -- Put a thing on the map for this realm. The map file stays the same, and each load makes these things again from the flags.
  function C.thing(p,name) if World.name(World.at(p.x,p.y))~=name then World.set(p.x,p.y,name) end end

  -- Figures that are no creatures: captives, chains, the sword on its own way and the steed on its perch. No blow and no aim finds them.
  -- An actor lives on one level. G.act and the field hold work with it, and show.lua draws it.
  C.actors={}
  function C.actor(look,x,y,o)
    local e={x=x,y=y,z=World.z(x,y),fx=.7,fy=.7,look=G.look(look),name=look,shadow=2,pose=0,lift=0,level=C.level}
    if o then for k,v in pairs(o) do e[k]=v end end
    C.actors[#C.actors+1]=e
    return e
  end
  function C.leave(e) for i=#C.actors,1,-1 do if C.actors[i]==e then table.remove(C.actors,i) end end end
  local function play(dt)
    for i=#C.actors,1,-1 do
      local e=C.actors[i]
      if e.pose>0 then e.pose=max(0,e.pose-dt) end
      if (e.moving or 0)>0 then e.moving=max(0,e.moving-dt) end
      if e.level~=C.level or e.step and e.step(e,dt)=='gone' then table.remove(C.actors,i) end
    end
  end
  -- Walk to a place. Return true at the end of the way.
  function C.go(e,x,y,speed,dt)
    local dx,dy=x-e.x,y-e.y
    local l=sqrt(dx*dx+dy*dy)
    if l<.12 then return true end
    local k=min(1,speed*dt/l)
    e.x,e.y,e.z=e.x+dx*k,e.y+dy*k,World.z(e.x,e.y)
    e.fx,e.fy,e.moving=dx/l,dy/l,.12
    return false
  end

  -- The embers ---------------------------------------------------------------------------------------------
  local function kept(id) for _,it in ipairs(G.hero.bank or {}) do if it.id==id then return true end end return false end
  function C.has(i) local e=C.embers[i] return G.count(e.id)>0 or kept(e.id) end
  -- True when the keeper of an ember fell, or gave it.
  function C.earned(i)
    local e,h=C.embers[i],G.hero
    if C.has(i) then return true end
    if e.flag then return h.flags and h.flags[e.flag] and true or false end
    local b=h.bosses and h.bosses[e.boss]
    return b and (b.n or 0)>0 or false
  end
  function C.count() local n=0 for i=1,3 do if C.has(i) then n=n+1 end end return n end
  function C.ready() return G.hero.won and C.count()==3 or false end
  -- The lines of the stone beside the stair.
  function C.lines()
    local l={}
    if not G.hero.won then l[1]='Three empty sockets, and one line below them. Thorns come first.' return l end
    for i,e in ipairs(C.embers) do l[#l+1]=({'The first','The second','The third'})[i]..' socket '..(C.has(i) and 'glows. Its ember is here.' or C.earned(i) and 'is cold. The Warden found its ember.' or 'is cold. '..e.at) end
    return l
  end
  -- The Warden gives a lost ember back.
  function C.restore()
    local n=0
    for i,e in ipairs(C.embers) do if not C.has(i) and C.earned(i) then G.add(G.item(e.id),nil,G.SLOTS+3) n=n+1 end end
    if n>0 then G.hero.dirty=true end
    return n
  end

  -- The stair and the doors -----------------------------------------------------------------------------------
  local function deny(text) G.say(text,C.BAD) G.sound('deny') return true end
  local function same(p,x,y) return p.x==x and p.y==y end
  function C.unlock()
    local g=q.gate
    set('open',true) C.openT=2.6
    G.shake=1 G.sound('ff_gate',{x=g.x,y=g.y}) G.sound('triumph')
    G.burst(g.x+.5,g.y+.5,G.hero.z+10,40,255,150,60,3)
    G.say('Three embers fall into three sockets, and they come back to your hand. The stair is open.',C.GOLD)
  end
  -- Return true when the way at x,y stays closed for now.
  function C.shut(x,y)
    if same(q.gate,x,y) then
      if flag 'open' then return false end
      if C.ready() then C.unlock() return true end
      if not G.hero.won then return deny('The stair is a ring of cold iron. Thornkeep still has its king, and it does not move.') end
      return deny('The stair wants three embers. You have '..C.count()..'. The stone beside it tells where the others are.')
    end
    for i=1,3 do
      if same(q.doors[i],x,y) then
        if flag('door'..i) then return false end
        set('door'..i,true) C.doorT,C.doorN=1.6,i
        G.sound('ff_door',{x=x,y=y}) G.shake=min(1,G.shake+.3) G.burst(x+.5,y+1.2,G.hero.z+24,24,255,170,80,2)
        G.say('The '..({'first','second','third'})[i]..' ember fits. The door to '..C.embers[i].cave..' is open, and light grows over the gorge.',C.GOLD)
        C.settle()
        return true
      elseif same(q.ways[i],x,y) and not flag('door'..i) then return deny('A door without a handle. Behind it, something hums. It opens from the other side.') end
    end
    local t=q.top
    if (t[1]==x and t[2]==y or same(q.morning,x,y)) and not flag 'won' then return deny('The door is warm, and it has no handle. Nobody opens it while the first fire burns.') end
    return false
  end
  local enter=G.enter
  function G.enter(x,y)
    if C.fly and C.fly.up() then return G.say('Land first.',C.BAD) end
    if C.shut(x,y) then return end
    local out=q.top[1]==x and q.top[2]==y
    enter(x,y)
    if out and P.rules.dawn then P.rules.dawn.outside() end
  end

  -- The floats ------------------------------------------------------------------------------------------------------
  -- f.px,f.py is the corner of a float in the realm. f.on tells that a body can step on it. up runs from 0 to 1 for a stone and a span.
  C.floats=q.floats
  C.riders=setmetatable({},{__mode='k'})   -- The bodies on a float that moves.
  local riders=C.riders
  for _,f in ipairs(q.floats) do local v=q.level[f.l] f.px,f.py,f.x0,f.y0=v[1]+f.x,v[2]+f.y,v[1],v[2] f.up,f.on,f.t=0,false,0 end
  local function each(f,fn) for y=floor(f.py+.5),floor(f.py+.5)+f.h-1 do for x=floor(f.px+.5),floor(f.px+.5)+f.w-1 do fn(y*W+x,x,y) end end end
  function C.inside(f,e,pad) pad=pad or 0 return e.x>=f.px-pad and e.x<=f.px+f.w+pad and e.y>=f.py-pad and e.y<=f.py+f.h+pad end
  local function step(i,x,y) if World.floor[i]==0 then World.floor[i]=FLOAT World.refresh(x,y) end end
  local function gone(i,x,y) if World.floor[i]==FLOAT then World.floor[i]=0 World.refresh(x,y) end end
  function C.dock(f) if not f.on then f.on=true each(f,step) end end
  -- A body beside a float that goes away can stand half above the deep. It takes a small step back to the middle of its own tile.
  local function back(e)
    if riders[e] or World.block[World.at(e.x,e.y)]~=0 or World.clear(e.x,e.y,.26) then return end
    local x,y=floor(e.x),floor(e.y)
    e.x,e.y=x+max(.32,min(.68,e.x-x)),y+max(.32,min(.68,e.y-y))
  end
  function C.cast(f)
    if not f.on then return end
    f.on=false each(f,gone)
    local h=G.hero
    if C.inside(f,h,.6) and not (C.fly and C.fly.up()) then back(h) end
    for i=1,#G.mobs do local m=G.mobs[i] if not m.dead and (m.air or 0)<=0 and C.inside(f,m,.6) then back(m) end end
  end
  -- The first frame of a realm: no float carries anybody. The map holds all of them, and World.load brings them back.
  function C.clear()
    for _,i in ipairs(q.decks) do World.floor[i]=0 World.refresh(i%W,floor(i/W)) end
    for _,f in ipairs(q.floats) do f.on,f.up,f.t,f.s,f.came=false,0,0,nil,nil f.px,f.py=f.x0+f.x,f.y0+f.y end
    for e in pairs(riders) do riders[e]=nil end
    C.firm=nil
  end
  -- Something that belongs to a flag stands at once.
  function C.settle()
    for _,f in ipairs(q.floats) do
      if f.kind=='span' then
        local lit
        if f.n==0 then lit=flag 'dark' else lit=flag('door'..f.n) end
        if lit then C.dock(f) else C.cast(f) f.up=0 end
      elseif f.kind=='platform' then if not f.s then f.s,f.t,f.at=1,0,1 C.dock(f) end
      elseif f.kind=='ferry' then
        if not f.s then
          f.at=flag 'ferry'==2 and 2 or 1
          local p=f.path[f.at==2 and #f.path or 1]
          f.s,f.t,f.px,f.py=1,0,f.x0+p[1],f.y0+p[2] C.dock(f)
        end
      end
    end
    for i=1,#q.camps do if flag('camp'..i) then C.thing(q.camps[i],'ff_camp') else C.thing(q.camps[i],'ff_camp_cold') end end
  end
  function C.camp(i,text)
    if flag('camp'..i) then return end
    set('camp'..i,true) C.thing(q.camps[i],'ff_camp')
    local p=q.camps[i]
    G.sound('flame_kindle',{x=p.x+.5,y=p.y+.5}) G.burst(p.x+.5,p.y+.5,World.z(p.x+.5,p.y+.5)+8,18,255,190,90,1.4)
    G.say(text or 'A fire burns at the resting place of this level. You can sleep there.',C.GOOD)
  end

  -- A body that has nothing below its feet. The hero comes back to the last firm ground, and the fall costs a part of his health.
  function C.fall(e,hot)
    if e==G.hero then
      if e.shade or C.fly and C.fly.up() then return end
      local p=C.firm
      if not p or not World.clear(p.x,p.y,.26) then local x,y=G.place(e.x,e.y) p={x=x,y=y} end
      G.burst(e.x,e.y,e.z+6,20,hot and 255 or 170,hot and 140 or 160,hot and 50 or 190,2.2)
      e.x,e.y=p.x,p.y e.z=World.z(e.x,e.y) e.rollX,e.rollT,e.shove=nil,nil,nil
      G.fade,G.jump=.7,true
      G.sound(hot and 'mark_fire' or 'fallbig',e)
      C.hint(hot and 'lava' or 'gorge',hot and 'The stone goes down with a hiss. It shakes before it sinks.' or 'You catch the edge and climb up. The deep has no floor.')
      G.hurt(e,e.max*C.FALL,nil,{pure=true})
    elseif e.pet or e.escort then e.x,e.y=G.place(G.hero.x+.6,G.hero.y+.6,e.r) e.z=World.z(e.x,e.y)
    else
      e.x,e.y=G.place(e.hx,e.hy,e.r) e.z=World.z(e.x,e.y) e.target,e.path=nil,nil
      if e.hp and e.def and not e.def.boss then G.hurt(e,e.max*.4,nil,{pure=true}) end
    end
  end
  -- Close a float below the bodies that stand on it.
  local function sink(f,hot)
    C.cast(f)
    if C.inside(f,G.hero) and not (C.fly and C.fly.up()) then C.fall(G.hero,hot) end
    for i=#G.mobs,1,-1 do local m=G.mobs[i] if m and not m.dead and (m.air or 0)<=0 and C.inside(f,m) then C.fall(m,hot) end end
  end
  local function load(f)
    if C.inside(f,G.hero) and not (C.fly and C.fly.up()) then riders[G.hero]=f end
    for i=1,#G.mobs do local m=G.mobs[i] if not m.dead and (m.air or 0)<=0 and C.inside(f,m) then riders[m]=f end end
  end
  -- What takes off from a float does not move with it any more.
  function C.leave(e) riders[e]=nil end
  function C.deck(x,y) return World.floor[World.at(x,y)]==FLOAT end
  local function unload(f) for e,k in pairs(riders) do if k==f then riders[e]=nil end end end
  -- The way of a float from one end to the other one. at is the end where it stands.
  local function sail(f,dt,speed)
    if not f.long then
      f.long={0}
      for k=2,#f.path do local a,b=f.path[k-1],f.path[k] f.long[k]=f.long[k-1]+sqrt((b[1]-a[1])^2+(b[2]-a[2])^2) end
    end
    local all=f.long[#f.long]
    f.go=min(all,f.go+dt*speed*min(1,.25+f.go*1.4,.25+(all-f.go)*1.4))
    local s=f.to==2 and f.go or all-f.go
    if all-f.go<.02 then s=f.to==2 and all or 0 end
    local k=2
    while k<#f.path and s>f.long[k] do k=k+1 end
    local a,b,u=f.path[k-1],f.path[k],(s-f.long[k-1])/(f.long[k]-f.long[k-1])
    local x,y=f.x0+a[1]+(b[1]-a[1])*u,f.y0+a[2]+(b[2]-a[2])*u
    local dx,dy=x-f.px,y-f.py
    for e,g in pairs(riders) do if g==f then if e.dead or e.gone or not C.inside(f,e,1.5) then riders[e]=nil else e.x,e.y=e.x+dx,e.y+dy e.z=World.z(e.x,e.y) end end end
    f.px,f.py=x,y
    if all-f.go<.02 then
      f.at,f.s,f.t=f.to,1,0
      f.px,f.py=floor(f.px+.5),floor(f.py+.5)
      f.came=riders[G.hero]==f or nil
      unload(f) C.dock(f)
      G.sound('ff_dock',{x=x+1.5,y=y+1.5})
      if f.kind=='ferry' then set('ferry',f.at) end
    end
  end
  function C.depart(f)
    if f.s~=1 then return false end
    f.s,f.to,f.go,f.t=2,f.at==1 and 2 or 1,0,0
    C.cast(f) load(f)
    G.sound(f.kind=='ferry' and 'ff_ferry' or 'ff_lift',{x=f.px+1.5,y=f.py+1.5})
    return true
  end
  -- A body on a float that moves can walk on it, and it cannot leave it.
  local move=World.move
  function World.move(e,dx,dy,r,boat)
    local f=riders[e]
    if f then
      local k=(r or .28)+.04
      local x,y=e.x,e.y
      e.x,e.y=max(f.px+k,min(f.px+f.w-k,x+dx)),max(f.py+k,min(f.py+f.h-k,y+dy))
      return (e.x-x)^2+(e.y-y)^2>1e-7
    end
    if e==G.hero and C.fly and C.fly.up() then return C.fly.move(e,dx,dy) end
    return move(e,dx,dy,r,boat)
  end
  -- The place of a stone in its turn: how far it is up, and true when a body can stand on it.
  function C.wave(f,time)
    local w=C.WAVE
    local t=(time-(f.late or 0)*w.late)%w.turn
    if t<w.up then return min(1,.55+t*1.6),true,false end
    if t<w.up+w.warn then return 1,true,true end
    local u=(t-w.up-w.warn)/(w.turn-w.up-w.warn)
    return max(0,1-u*3.4,(u-.72)*2),false,false
  end
  local seen
  G.on('update',function(dt)
    local h=G.hero
    local l=C.levelOf(h.x,h.y)
    C.level=l
    if l~=seen then
      -- What moved with the hero stays behind after a journey.
      for e,f in pairs(riders) do if f.l~=l then riders[e]=nil end end
      seen=l C.firm=nil
      G.tell('ff_level',l)
    end
    play(dt)
    if (C.openT or 0)>0 then C.openT=C.openT-dt end
    if (C.doorT or 0)>0 then C.doorT=C.doorT-dt end
    if not l then return end
    local tile=World.at(h.x,h.y)
    if not riders[h] and World.floor[tile]~=FLOAT and World.block[tile]==0 and not (C.fly and C.fly.up()) then C.firm=C.firm or {} C.firm.x,C.firm.y=h.x,h.y end
    for i=1,#q.floats do
      local f=q.floats[i]
      if f.l==l then
        if f.kind=='stone' then
          local up,on,warn=C.wave(f,G.time)
          f.up,f.warn=up,warn
          if on and not f.on then C.dock(f) elseif not on and f.on then sink(f,true) end
        elseif f.kind=='span' then
          f.up=max(0,min(1,f.up+(f.on and dt*.7 or -dt)))
        elseif f.kind=='platform' then
          f.t=f.t+dt
          if f.s==1 then
            if f.t>3.4 and flag(C.wheel[f.wheel]) then C.depart(f) end
          else sail(f,dt,2.6) end
        elseif f.kind=='ferry' then
          f.t=f.t+dt
          if f.s==1 then
            -- A hero who came with it steps off first. Then it takes him again.
            local on=C.inside(f,h,-.3) and not h.shade
            if not on then f.came=nil end
            f.wait=on and not f.came and (f.wait or 0)+dt or 0
            if f.wait>1 and f.t>1.5 then f.wait=0 C.depart(f) end
          else sail(f,dt,2.8) end
        end
      end
    end
    -- A body can also come over the deep by a push.
    if World.floor[World.at(h.x,h.y)]==0 and World.block[World.at(h.x,h.y)]~=0 and World.thing[World.at(h.x,h.y)]==0 and not riders[h] and not h.shade and not h.boat and not (C.fly and C.fly.up()) and (l==4 or World.height[World.at(h.x,h.y)]==0) then C.fall(h,l==4) end
  end)
  function C.ring(n) for _,f in ipairs(q.floats) do if f.kind=='ferry' and f.s==1 and f.at~=n then return C.depart(f) end end return false end

  -- A realm starts ------------------------------------------------------------------------------------------------
  local function start()
    local h=G.hero
    h.flags=h.flags or {}
    -- A save from another version can hold a wrong value.
    for k,v in pairs(h.flags) do
      if type(k)=='string' and k:sub(1,10)=='firstfire_' then
        local n=k:sub(11)
        if n=='won' or n=='ferry' or n=='feast' then v=tonumber(v) h.flags[k]=v and v>0 and v<1e9 and v or nil else h.flags[k]=v and true or nil end
      end
    end
    seen,C.level,C.openT,C.doorT=nil,nil,0,0
    for i=#C.actors,1,-1 do C.actors[i]=nil end
    C.clear() C.settle()
    local l=C.levelOf(h.x,h.y)
    if l and not World.clear(h.x,h.y,.2) then h.x,h.y=G.place(h.x,h.y) if not World.clear(h.x,h.y,.2) then local v=World.places.dungeons[q.cave].levels[l] h.x,h.y=v.ux+1.5,v.uy+1.5 end h.z=World.z(h.x,h.y) end
    G.tell('ff_start')
  end
  G.on('new',start) G.on('load',start)
end
return C
