-- What the parts of the long hunt share: the saved table, the days, the gifts, the active place of each rare creature, and small tools.
-- hero.longhunt holds everything that this pack saves:
--   won[id]       the victories over a rare creature or a great foe
--   rest[id]      the place of the last victory, {x,y}
--   heard[id]     how many lines of its story the hero knows
--   egg, dragon   see dragon.lua       full, seen    see ledger.lua
--   trophies      see trophies.lua     hunts         see daily.lua
local C={}
local floor,min,max,sqrt,abs=math.floor,math.min,math.max,math.sqrt,math.abs
local sin,cos,pi=math.sin,math.cos,math.pi
C.GOLD,C.GOOD,C.BAD,C.HUNT='ffda48','9ae05a','ff6a7a','ffa45c'
C.TURN=3           -- A rare creature takes another place after this many days of the realm.
function C.game(G,kit,P)
  local World,X,D=require 'world',require 'data',require 'defs'
  C.G,C.World,C.X,C.D,C.kit,C.pack=G,World,X,D,kit,P
  C.places=World.places.longhunt or {spots={},arenas={}}
  function C.state()
    local h=G.hero
    local s=h.longhunt
    if type(s)~='table' then s={} h.longhunt=s end
    for _,k in ipairs{'won','rest','heard','full','trophies','hunts','kills'} do if type(s[k])~='table' then s[k]={} end end
    return s
  end
  function C.day() return floor((G.clock or 0)/G.DAY) end
  -- The name of the land at a place. In a town it is the land around the town, and in a cave the name of the cave.
  function C.land(x,y)
    local name,r=World.regionName(x,y)
    if r<=100 and r>0 or r>200 then return name end
    for l=4,60,4 do for a=0,7 do
      local u,v=x+cos(a*pi/4)*l,y+sin(a*pi/4)*l
      if u>1 and v>1 and u<D.W-2 and v<D.LAND-2 then local n,k=World.regionName(u,v) if k>0 and k<=100 then return n end end
    end end
    return name
  end
  function C.far(a,x,y) return sqrt((a.x-x)^2+(a.y-y)^2) end
  function C.won(id) local s=G.hero and G.hero.longhunt return s and s.won and s.won[id] or 0 end
  function C.hand(it)
    local h=G.hero
    if G.add(it) then G.say('You get '..G.itemName(it)..'.',C.GOLD) return true end
    G.say('Your pack is full. It lies at your feet.',C.BAD)
    G.bodies[#G.bodies+1]={body=true,x=h.x+h.fx*.4,y=h.y+h.fy*.4,z=h.z,icon=X.items[it.id].icon,t=900,age=0,name=G.itemName(it),items={it},tall=-10,lift=0,small=true,raised=true,prize='longhunt'}
  end
  function C.flag(k) local f=G.hero.flags return f and f['longhunt_'..k] end
  function C.set(k,v) local h=G.hero h.flags=h.flags or {} h.flags['longhunt_'..k]=v end
  -- Say a line one time in the life of a hero. It teaches a rule at the moment when the rule matters.
  function C.once(k,text,hex) if not C.flag(k) then C.set(k,true) G.say(text,hex or C.GOLD) return true end end
  function C.here(m) local h=G.hero return h.hp>0 and not h.shade and not G.aloft(h) and World.together(m.x,m.y,h.x,h.y) end
  function C.living(id) for i=1,#G.mobs do local m=G.mobs[i] if m.mob==id and not m.dead and not m.pet then return m end end end
  -- A blow that burns: fire on the blade, a spell of fire, or a torch in the hand of the hero.
  function C.hot(source,o) return (o.fire or 0)>0 or o.ignite or source==G.hero and o.skill and o.skill~='archery' and G.flame and G.flame() or false end

  -- The places of the rare creatures. The place follows from the day and from the number of victories, so a save needs no field for it.
  -- A creature that lives now keeps its place.
  function C.spot(id)
    local l=C.places.spots[id]
    if not l or not l[1] then return end
    local m=C.living(id)
    if m and m.spawner then for _,q in ipairs(l) do if q[1]==m.spawner.x and q[2]==m.spawner.y then return q end end end
    local seed=0 for i=1,#id do seed=seed+id:byte(i) end
    return l[(floor(C.day()/C.TURN)+C.won(id)+seed)%#l+1]
  end
  -- The seconds of play until a creature is back, or 0.
  function C.back(id) local b=G.hero.bosses and G.hero.bosses[id] return b and max(0,(b.back or 0)-G.hero.play) or 0 end
  function G.gates.longhunt(s) local q=C.spot(s.k) return q and q[1]==s.x and q[2]==s.y or false end

  G.on('kill',function(m,source,mine,first)
    if not m.mob or m.pet or m.side=='ally' and not m.angry then return end
    -- A kill counts when the hero or a friend of the hero did it. The Book of Deeds reads this list.
    if mine then local k=C.state().kills k[m.mob]=(k[m.mob] or 0)+1 end
    if P.prey[m.mob] and mine then
      local s=C.state()
      s.won[m.mob]=(s.won[m.mob] or 0)+1
      s.rest[m.mob]={floor(m.x*10)/10,floor(m.y*10)/10}
      G.tell('longhunt',m.mob,s.won[m.mob])
    end
  end)
end
return C
