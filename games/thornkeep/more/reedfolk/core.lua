-- What the files of the pack share: flags, gifts, days, ways on foot, and the actions at the things of the village.
-- hero.flags holds what the hero did here. Each name starts with reedfolk_, and each value is a number.
local C={}
local floor,min,max,sqrt,abs=math.floor,math.min,math.max,math.sqrt,math.abs
C.GOLD,C.GOOD,C.BAD,C.PALE,C.REED='ffda48','9ae05a','ff6a7a','c8e0dc','8fd6e8'
C.folk={}                      -- Talk of the people, by their name.
C.onFresh={}                   -- Functions that start again with a new hero and after a load.
-- Each name of a flag is made one time, because frame code reads flags too.
local key=setmetatable({},{__index=function(t,k) local v='reedfolk_'..k t[k]=v return v end})
-- The levels of the trust.
C.FOE,C.STRANGER,C.GUEST,C.FRIEND,C.KIN=1,2,3,4,5

function C.game(G,kit)
  local World,X,D=require 'world',require 'data',require 'defs'
  C.G,C.World,C.X,C.D,C.kit,C.P,C.LAND=G,World,X,D,kit,World.places.reedfolk,D.LAND
  local W=D.W
  function C.flag(k) local f=G.hero.flags return f and f[key[k]] end
  function C.set(k,v) local h=G.hero h.flags=h.flags or {} h.flags[key[k]]=v==true and 1 or v or nil end
  function C.once(k,text,c) if C.flag(k) then return false end C.set(k,true) if text then G.say(text,c or C.GOLD) end return true end
  -- The number of the day in the realm. Some gifts count one time in a day.
  function C.day() return floor(G.clock/G.DAY) end
  function C.today(k) return C.flag(k)==C.day()+1 end
  function C.mark(k) C.set(k,C.day()+1) end
  function C.far(a,b) return (a.x-b.x)^2+(a.y-b.y)^2 end
  local v=C.P.village
  -- True in the village, or closer to it than more tiles.
  function C.near(e,more) return e.y<C.LAND and (e.x-v[1])^2+((e.y-v[2])*1.15)^2<(v[3]+(more or 0))^2 end
  -- A creature or a person of the Ashkai.
  function C.ashkai(m) return m.def and m.def.reed or m.npc and m.npc.role and m.npc.role:sub(1,7)=='ashkai_' or false end
  function C.show(m,name,other,time) local l=type(m.look)=='table' and m.look.acts G.act(m,l and l[name] and name or other,time,nil,nil) end

  -- Gifts -----------------------------------------------------------------------------
  function C.hand(it,text)
    local h=G.hero
    if G.add(it) then G.say(text or 'You get '..G.itemName(it)..'.',C.GOLD) return end
    G.say('Your pack is full. It lies at your feet.',C.BAD)
    G.bodies[#G.bodies+1]={body=true,x=h.x+h.fx*.4,y=h.y+h.fy*.4,z=h.z,icon=X.items[it.id].icon,t=900,age=0,name=G.itemName(it),items={it},tall=-10,lift=0,small=true,raised=true,prize='reedfolk'}
  end
  function C.say(m,text,o) o=o or {} G.open('say',{who=o.who or m.name,text=text,ask=o.ask,yes=o.yes,no=o.no,done=o.done}) return true end

  -- Ways on foot ------------------------------------------------------------------------
  -- A search over the open tiles near the village. It runs only when somebody starts to walk.
  local steps={{1,0},{-1,0},{0,1},{0,-1},{1,1},{-1,1},{1,-1},{-1,-1}}
  function C.way(x0,y0,x1,y1,most)
    local a,b,u,w=floor(x0),floor(y0),floor(x1),floor(y1)
    if a==u and b==w then return {{x1,y1}} end
    local free=World.free
    -- The search starts at the goal, so each tile knows the next one.
    local after,l,k={[w*W+u]=0},{w*W+u},1
    local goal=b*W+a
    while l[k] and not after[goal] and k<(most or 5000) do
      local i=l[k] k=k+1
      local x,y=i%W,floor(i/W)
      for n=1,8 do
        local s=steps[n]
        local p,q=x+s[1],y+s[2]
        local j=q*W+p
        if not after[j] and (j==goal or free(p,q)) and (n<5 or free(p,y) and free(x,q)) then after[j]=i l[#l+1]=j end
      end
    end
    if not after[goal] then return end
    local r,i={},goal
    while after[i]~=0 do i=after[i] r[#r+1]={i%W+.5,floor(i/W)+.5} end
    r[#r]={x1,y1}
    return r
  end
  -- The person or the warrior m walks along the list, and fn(m) runs at its end.
  local walkers={}
  function C.walk(m,list,fn) m.reedway,m.reedstep,m.reedstuck,m.reedlast,m.reeddone=list,1,0,nil,fn walkers[m]=true end
  function C.halt(m) m.reedway,m.reeddone=nil,nil walkers[m]=nil end
  function C.go(m,x,y,fn)
    local list=C.way(m.x,m.y,x,y)
    if list then C.walk(m,list,fn) return true end
    -- Somebody whose way is closed is there at once, but not before the eyes of the hero.
    if C.far(m,G.hero)>260 then m.x,m.y=x,y m.z=World.z(x,y) if fn then fn(m) end return true end
    return false
  end
  function C.lead(dt)
    for m in pairs(walkers) do
      local q=m.reedway and m.reedway[m.reedstep]
      if not q or m.dead or m.gone or m.target then m.reedway=nil walkers[m]=nil
      else
        m.ai,m.wx,m.wy,m.hx,m.hy=2,q[1],q[2],m.x,m.y
        local d=(m.x-q[1])^2+(m.y-q[2])^2
        m.reedstuck=m.reedlast and abs(m.reedlast-d)<.0004 and m.reedstuck+dt or max(0,m.reedstuck-dt) m.reedlast=d
        if d<.3 or m.reedstuck>2 then
          if m.reedstuck>2 then m.x,m.y=q[1],q[2] m.z=World.z(m.x,m.y) end
          m.reedstep,m.reedstuck,m.reedlast=m.reedstep+1,0,nil
          if m.reedstep>#m.reedway then
            local fn=m.reeddone
            m.reedway,m.reeddone,m.wx=nil,nil,nil walkers[m]=nil
            m.hx,m.hy=m.x,m.y
            if fn then fn(m) end
          end
        end
      end
    end
  end
  C.onFresh[#C.onFresh+1]=function() walkers={} end
  -- A save from another version, or a damaged one, can hold a wrong value.
  G.on('load',function(h)
    for k,q in pairs(h.flags or {}) do
      if type(k)=='string' and k:sub(1,9)=='reedfolk_' then
        q=q==true and 1 or tonumber(q)
        h.flags[k]=q and q==q and q>-1e9 and q<1e9 and q or nil
      end
    end
  end)
end

-- An offer for the button A. run(f) starts at a press. The row stays, so no frame makes a new table.
function C.offer(label,run,o) o=o or {} o.kind,o.label,o.run='reedfolk',label,run return o end
-- What the button A does at a thing with this use, and its word.
C.uses={}
function C.useThing(id,fn,label) C.uses[id]={fn,label} end
C.offers={}                    -- Functions fn(h,offer) that name what the hero can do here.
function C.deeds(M,kit)
  local G=C.G
  C.M=M
  M.do_.reedfolk=function(f) f.run(f) G.focusT=0 end
  -- An action with the field soon comes before the blow at a foe in reach.
  local act=M.act
  function M.act(held)
    local f,h=G.focus,G.hero
    if not held and f and f.kind=='reedfolk' and f.soon and not (h.casting or h.gather or h.shade or h.fishing or h.boat) and f.soon(f) then
      if f.x then G.face(h,f.x,f.y) end
      M.do_.reedfolk(f)
      return
    end
    return act(held)
  end
  local talk=M.do_.talk
  M.do_.talk=function(f)
    local m,h=f.mob,G.hero
    if m.npc and not m.pet and not h.shade and C.ashkai(m) then
      G.face(m,h.x,h.y) m.ai=5 m.wx=nil
      if C.talk(m,h) then return end
    end
    return talk(f)
  end
  G.on('focus',function(h,offer)
    if h.shade then return end
    for i=1,#C.offers do C.offers[i](h,offer) end
  end)
end
return C
