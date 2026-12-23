-- What the files of the pack share: flags, secrets, gifts, the parts of a day and the actions at the things of the map.
-- hero.flags holds what the hero did here. Each name starts with hoard_.
local C={}
local floor,min,max,sqrt,cos,sin,pi=math.floor,math.min,math.max,math.sqrt,math.cos,math.sin,math.pi
local rnd=math.random
C.GOLD,C.GOOD,C.BAD='ffda48','9ae05a','ff6a7a'
C.acts={}                      -- The actions at the finds of the map, by their key.
C.folk={}                      -- People with a talk of their own, by their name.
C.BREAK=600                    -- A blow this strong goes through each plate and breaks a dwarf of stone.
C.state={lever=1,scale=1}      -- The frame of the pictures that wait for the hero.
-- The names of the flags in the save. Each name is made one time, because frame code reads flags too.
local key=setmetatable({},{__index=function(t,k) local v='hoard_'..k t[k]=v return v end})

-- Nobody tells the hero about these things. The rules test looks for a hint in each talk.
C.secrets={
  {'ledge','The Gold Road','The ledge behind the gap'},{'scale','The Gold Road','The scale that rests'},{'beard','The Gold Road','The beard of stone'},
  {'cove','Redgate Isle','The beach below the cliff'},{'knock','Redgate Isle','The stone that answers'},{'paperlamp','Redgate Isle','A light from far away'},{'gates','Redgate Isle','Seven gates in one night'}}
C.regions={'The Gold Road','Redgate Isle'}

function C.game(G,kit)
  local World,X=require 'world',require 'data'
  local GOLD,BAD=C.GOLD,C.BAD
  C.G,C.World,C.X,C.kit=G,World,X,kit
  C.P=World.places.hoard
  local D=require 'defs'
  C.LAND,C.SLOT=D.LAND,D.SLOT
  function C.flag(k) local f=G.hero.flags return f and f[key[k]] end
  function C.set(k,v) local h=G.hero h.flags=h.flags or {} h.flags[key[k]]=v end
  local flag,set=C.flag,C.set
  function C.day() return floor(G.clock/G.DAY) end
  -- The sun is above the hills from 6:30 to 18:30.
  function C.sunny() local t=G.hour() return t>6.5 and t<18.5 end
  -- The number of the level of this cave where the hero stands, or nil.
  function C.level(cave) local h=G.hero if h.y<C.LAND then return end local d,l=World.level(h.x,h.y) return d==World.places.dungeons[cave] and l or nil end
  function C.on(region) local h=G.hero return h.y<C.LAND and World.region[World.at(h.x,h.y)]==region end

  -- Gifts ---------------------------------------------------------------------------
  function C.hand(it)
    local h=G.hero
    if G.add(it) then if C.M then C.M.got(it) end G.say('You get '..G.itemName(it)..'.',GOLD) return end
    G.say('Your pack is full. It lies at your feet.',BAD)
    G.bodies[#G.bodies+1]={body=true,x=h.x+h.fx*.4,y=h.y+h.fy*.4,z=h.z,icon=X.items[it.id].icon,t=900,age=0,name=G.itemName(it),items={it},tall=-10,lift=0,small=true,raised=true,prize='hoard'}
  end
  function C.trove(x,y,name,items,show)
    local b={body=true,x=x,y=y,z=World.z(x,y),thing='chest_open',name=name,items=items,t=900,age=0,lift=0,tall=-8,prize='hoard'}
    G.bodies[#G.bodies+1]=b
    G.burst(x,y,b.z+8,16,255,220,120,2)
    if show then G.open('loot',b) end
    return b
  end
  function C.say(m,text,o) o=o or {} G.open('say',{who=m.name,text=text,ask=o.ask,yes=o.yes,done=o.done}) return true end
  function C.pay(n,s) local h=G.hero h.gold=h.gold+n G.sound('triumph') G.say(s,GOLD) end
  function C.known() local n=0 for _,s in ipairs(C.secrets) do if flag(s[1]) then n=n+1 end end return n end
  function C.found(key)
    if flag(key) then return false end
    set(key,true)
    local n=C.known()
    G.hero.fame=G.hero.fame+6
    G.say('A secret of the gold and the lamps. You know '..n..' of '..#C.secrets..'.',GOLD) G.sound('rank')
    if n==#C.secrets then
      G.hero.fame=G.hero.fame+40
      G.say('The road and the isle hide nothing from you now.',GOLD) G.sound('triumph')
      C.hand(G.prize(6,2))
    end
    return true
  end
  -- The box of a find goes away when it is open.
  function C.take(q) World.set(q.x,q.y) end
  -- Creatures that come out of the ground beside a place.
  function C.rise(kind,n,x,y,r)
    local l={}
    for i=1,n do
      local a=i*2*pi/n+.6
      local u,v=G.place(x+cos(a)*r,y+sin(a)*r)
      l[i]=G.spawn(kind,u,v,{target=G.hero,alert=20})
      G.burst(u,v,World.z(u,v)+8,12,150,130,96,2)
    end
    return l
  end
  function C.gone(m) return not m or m.dead or m.gone end
  -- The light of a place from 0 to 1, without fire on the ground and without creatures that shine.
  -- The game has a rule for light when the pack gloam is there. Without it, only the sun and the Lantern spell count.
  function C.light(x,y)
    local v=C.shaft(x,y) and 1 or 0
    if G.lightAt then return max(v,G.lightAt(x,y,true)) end
    if y<C.LAND and C.sunny() then return 1 end
    local h=G.hero
    if (h.lamp or 0)>0 and not h.shade and (h.x-x)^2+(h.y-y)^2<9 then v=max(v,.9) end
    return v
  end
  -- Tell if a light blinds a dwarf of the road at a place. The lamps of the road burn there for so long that his eyes know them.
  -- Below the ground, only the sun and the light in the hands of the hero are strong for him.
  function C.dazzle(x,y)
    if y>=C.LAND and not C.shaft(x,y) then
      local h=G.hero
      if h.shade or (h.x-x)^2+(h.y-y)^2>30 or not ((h.lamp or 0)>0 or G.torch and G.torch() or G.blade and G.blade()) then return false end
    end
    return C.light(x,y)>=.85
  end
  -- Tell if the sun itself reaches a place: under the open sky by day, and in a shaft of the first level of the road.
  function C.shaft(x,y)
    if y<C.LAND or not C.sunny() then return false end
    for _,q in ipairs(C.P.sun) do if (q[1]-x)^2+(q[2]-y)^2<2.6 then return true end end
    return false
  end
  local dull={rain=true,storm=true,snow=true,mist=true,ash=true}
  function C.sun(x,y)
    if y>=C.LAND then return C.shaft(x,y) end
    return C.sunny() and World.build[World.at(x,y)]==0 and not dull[G.weather and G.weather.kind or 'clear']
  end
  -- In the base game a blow takes at least one point. This makes a blow that does nothing quiet, and it leaves no wound.
  function C.stop(o) if o then o.quiet,o.soft,o.pure,o.poison,o.bleed,o.sunder,o.ignite=true,true,true,nil,nil,nil,nil end return 0 end
end

-- The finds of the map that have an action, and the row that the focus needs for each one.
function C.finds()
  local l={}
  for _,q in ipairs(C.P.finds) do
    local a=C.acts[q.key]
    if a then q.act,q.offer=a,{kind='hoard',label=a.label,find=q,x=q.x+.5,y=q.y+.5} l[#l+1]=q end
    C[q.key]=q
  end
  C.list=l
end
return C
