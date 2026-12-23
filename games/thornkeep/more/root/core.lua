-- What the files of the pack root share: flags, gifts, the days, and small tools.
-- hero.flags holds what the hero did here. Each name starts with root_.
local C={}
local floor,min,max,sqrt,abs=math.floor,math.min,math.max,math.sqrt,math.abs
local rnd=math.random
C.GOLD,C.GOOD,C.BAD,C.SAP='ffda48','9ae05a','ff6a7a','ffc24e'
-- The names of the flags. Each name is made one time, because frame code reads flags too.
local key=setmetatable({},{__index=function(t,k) local v='root_'..k t[k]=v return v end})
-- The finds of the pack that no person tells. The book counts them.
C.secrets={'song','nest','sails','silent'}

function C.game(G,kit,P)
  local World,X,D=require 'world',require 'data',require 'defs'
  C.G,C.World,C.X,C.D,C.kit,C.pack=G,World,X,D,kit,P
  C.places=World.places.root or {}
  local LAND=D.LAND
  function C.flag(k) local f=G.hero.flags return f and f[key[k]] end
  function C.set(k,v) local h=G.hero h.flags=h.flags or {} h.flags[key[k]]=v end
  function C.day() return floor(G.clock/G.DAY) end
  -- The number of the level of the Hollow Root where the hero stands, or nil.
  function C.level()
    local h=G.hero
    if h.y<LAND then return end
    local d,l=World.level(h.x,h.y)
    return d and d==World.places.dungeons[C.places.cave] and l or nil
  end
  function C.far(a,x,y) return sqrt((a.x-x)^2+(a.y-y)^2) end
  function C.hand(it)
    local h=G.hero
    if G.add(it) then G.say('You get '..G.itemName(it)..'.',C.GOLD) return end
    G.say('Your pack is full. It lies at your feet.',C.BAD)
    G.bodies[#G.bodies+1]={body=true,x=h.x+h.fx*.4,y=h.y+h.fy*.4,z=h.z,icon=X.items[it.id].icon,t=900,age=0,name=G.itemName(it),items={it},tall=-10,lift=0,small=true,raised=true,prize='root'}
  end
  -- Say a line one time in the life of a hero. It teaches a rule at the moment when the rule matters.
  function C.once(k,text,hex) if not C.flag(k) then C.set(k,true) G.say(text,hex or C.GOLD) return true end end
  function C.found(k,text)
    if C.flag(k) then return false end
    C.set(k,true)
    G.hero.fame=G.hero.fame+6
    G.say(text,C.GOLD) G.sound('rank')
    return true
  end
  -- Give a relic one time to each hero, together with what the creature holds.
  function C.relic(l,id)
    local h=G.hero
    if not id or h.named and h.named[id] then return end
    for _,it in ipairs(l) do if it.id==id then return end end
    l[#l+1]=G.relic(id)
  end
  local loot=G.lootOf
  function G.lootOf(m,first)
    local l=loot(m,first)
    if m.boss and P.gives[m.mob] then C.relic(l,P.gives[m.mob]) if m.mob=='nidhogg' then C.relic(l,'rootwood_plate') if not C.flag 'seed' and G.count('linden_seed')==0 then table.insert(l,1,G.item 'linden_seed') end end end
    return l
  end
  -- Tell if the hero can fight at a place now. A hero in the air is out of reach.
  function C.here(m) local h=G.hero return h.hp>0 and not h.shade and not G.aloft(h) and World.together(m.x,m.y,h.x,h.y) end
  -- Tell if a blow burns: fire on the blade, a spell of fire, or a torch in the hand of the hero.
  function C.hot(source,o)
    if (o.fire or 0)>0 or o.ignite then return true end
    return source==G.hero and o.skill and o.skill~='archery' and G.flame and G.flame() or false
  end
  -- Show a word at one part of a great body, such as a neck. Above its middle, the word can lie outside of the picture.
  function C.word(m,text,hex,x,y,z)
    G.word(m,text,hex)
    local f=G.floats[#G.floats]
    f.on,f.dx,f.x,f.y,f.z=nil,0,x,y,z
  end
  -- A pet that breathes or strikes with fire.
  function C.firePet() for i=1,#G.mobs do local m=G.mobs[i] if m.pet and not m.dead and (m.def.fire or 0)>0 then return m end end end
  function C.solid(x,y) return not World.clear(x,y,.3) end
end
return C
