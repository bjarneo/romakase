-- What the files of the pack share: flags, learned names, gifts, blows that do nothing, and the actions at the things of the map.
-- hero.flags holds what the hero did here. Each name starts with norse_, and each value is a number.
local C={}
local floor,min,max,sqrt=math.floor,math.min,math.max,math.sqrt
C.GOLD,C.GOOD,C.BAD,C.PALE='ffda48','9ae05a','ff6a7a','b8d8f0'
C.acts={}                      -- The actions at the finds of the map, by the field act of the find.
C.folk={}                      -- People with a talk of their own, by their name.
-- The names of the flags in the save. Each name is made one time, because frame code reads flags too.
local key=setmetatable({},{__index=function(t,k) local v='norse_'..k t[k]=v return v end})

function C.game(G,kit)
  local World,X=require 'world',require 'data'
  C.G,C.World,C.X,C.kit,C.P=G,World,X,kit,World.places.norse
  C.LAND=require('defs').LAND
  function C.flag(k) local f=G.hero.flags return f and f[key[k]] end
  function C.set(k,v) local h=G.hero h.flags=h.flags or {} h.flags[key[k]]=v==true and 1 or v or nil end
  -- Tell something one time only. Return true at that time.
  function C.once(k,text,c) if C.flag(k) then return false end C.set(k,true) if text then G.say(text,c) end return true end

  -- Learned names ---------------------------------------------------------------------
  -- Some creatures of the old tales obey a hero who says their name. id is the name of the kind, such as water_horse.
  -- The pack elves has the same functions for its Book of Names.
  if not G.knowsName then
    function G.knowsName(id) return C.flag('name_'..id)~=nil end
    function G.learnName(id,name)
      if G.knowsName(id) then return false end
      C.set('name_'..id,true)
      G.hero.fame=G.hero.fame+4
      G.say('You learn a name: '..name..'.',C.GOLD) G.sound('rank')
      return true
    end
  end

  -- Gifts -----------------------------------------------------------------------------
  function C.hand(it)
    local h=G.hero
    if G.add(it) then G.say('You get '..G.itemName(it)..'.',C.GOLD) return end
    G.say('Your pack is full. It lies at your feet.',C.BAD)
    G.bodies[#G.bodies+1]={body=true,x=h.x+h.fx*.4,y=h.y+h.fy*.4,z=h.z,icon=X.items[it.id].icon,t=900,age=0,name=G.itemName(it),items={it},tall=-10,lift=0,small=true,raised=true,prize='norse'}
  end
  function C.trove(x,y,name,items)
    local b={body=true,x=x,y=y,z=World.z(x,y),thing='chest_open',name=name,items=items,t=900,age=0,lift=0,tall=-8,raised=true,prize='norse'}
    G.bodies[#G.bodies+1]=b
    G.burst(x,y,b.z+8,16,255,220,120,2)
    return b
  end
  function C.say(m,text,o) o=o or {} G.open('say',{who=m.name,text=text,ask=o.ask,yes=o.yes,done=o.done}) return true end
  -- The base game gives each blow at least one point. This makes a blow that does nothing quiet, and it leaves no wound.
  function C.stop(o) if o then o.quiet,o.soft,o.pure,o.poison,o.bleed,o.sunder,o.ignite=true,true,true,nil,nil,nil,nil end return 0 end
  function C.far(m,e) return (m.x-e.x)^2+(m.y-e.y)^2 end
  -- The light of the hero is strong when he carries a torch, a blade that burns or the Lantern spell.
  function C.shines() local h=G.hero return not h.shade and ((h.lamp or 0)>0 or G.torch()~=nil or G.blade()~=nil) or false end
  -- Tell if the hero holds something that burns.
  function C.flame() return G.flame() and true or false end
  -- A save from another version, or a damaged one, can hold a wrong value.
  G.on('load',function(h)
    for k,v in pairs(h.flags or {}) do
      if type(k)=='string' and k:sub(1,6)=='norse_' then
        v=v==true and 1 or tonumber(v)
        h.flags[k]=v and v==v and v>-1e9 and v<1e9 and v or nil
      end
    end
  end)
end

-- The finds of the map that have an action, and the row that the focus needs for each one.
function C.finds()
  local l={}
  for _,q in ipairs(C.P.finds) do
    local a=C.acts[q.act]
    if a then q.run,q.offer=a,{kind='norse',label=a.label,run=a.use,find=q,x=q.x+.5,y=q.y+.5} l[#l+1]=q end
    C[q.key]=q
  end
  C.list=l
end
function C.deeds(M,kit)
  local G=C.G
  C.M=M
  M.do_.norse=function(f) f.run(f) G.focusT=0 end
  -- An action with the field soon comes before the blow at a foe in reach, such as the fire for a draugr on the ground.
  local act=M.act
  function M.act(held)
    local f,h=G.focus,G.hero
    if not held and f and f.kind=='norse' and f.soon and not (h.casting or h.gather or h.shade or h.fishing or h.boat) and f.soon(f) then
      if f.x then G.face(h,f.x,f.y) end
      M.do_.norse(f)
      return
    end
    return act(held)
  end
  local talk=M.do_.talk
  M.do_.talk=function(f)
    local m,h=f.mob,G.hero
    local fn=m.npc and not m.pet and not h.shade and C.folk[m.npc.name]
    if fn then G.face(m,h.x,h.y) m.ai=5 m.wx=nil if fn(m,h) then return end end
    return talk(f)
  end
  local list=C.list
  G.on('focus',function(h,offer)
    if h.shade then return end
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
