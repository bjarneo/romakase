-- What the files of the pack share: the state of the story in the save, the favour of the two peoples and the places on the map.
-- The names of the flags in hero.flags start with winterway_:
--   end          silk or coil: the people that won the war. peace: the hero gave the first egg back. Without it, the war goes on.
--   truce_silk   The minute of the clock until which the spider people let the hero alone. truce_coil is for the snake people.
--   grudge_silk  The hero killed a friend, and the spider people are angry with him until this minute. grudge_coil is for the snake people.
--   trust_silk   The queen told the hero her side of the story.
--   egg          The hero took the first egg out of the nest.
--   ember        The hero has had the second ember.
--   due          A queen fell with the second ember, and the hero does not have it yet.
--   from         The door through which the hero came in: 1 is the copper door, 2 is the ice door, and 0 is another way.
-- hero.rep.silk counts the enemies of the spider people that fell by the hero, and hero.rep.coil those of the snake people.
local C={}
local floor,max,min=math.floor,math.max,math.min
C.GOLD,C.GOOD,C.BAD,C.SILK,C.COIL='ffda48','9ae05a','ff6a7a','ff9aa8','8ae0a0'
C.WINS=10                      -- So many victories make the other people neutral.
C.other={silk='coil',coil='silk'}
C.names={silk='spider people',coil='snake people'}
C.camps={silk='The Silk Camp',coil='The Coil Camp'}
C.queens={silk='silk_matron',coil='coil_mother'}
C.tone={silk=C.SILK,coil=C.COIL}
-- Each name of a flag is made one time, because frame code reads flags too.
local key=setmetatable({},{__index=function(t,k) local v='winterway_'..k t[k]=v return v end})
local truce,grudge={silk='truce_silk',coil='truce_coil'},{silk='grudge_silk',coil='grudge_coil'}

function C.game(G,kit)
  local World,X,D,Sky=require 'world',require 'data',require 'defs',require 'sky'
  C.G,C.World,C.X,C.D,C.kit=G,World,X,D,kit
  local P=World.places.winterway
  C.P,C.row=P,World.places.dungeons[P.cave]
  function C.flag(k) local f=G.hero.flags return f and f[key[k]] end
  function C.set(k,v) local h=G.hero h.flags=h.flags or {} h.flags[key[k]]=v end
  local flag,set=C.flag,C.set
  function C.rep() local h=G.hero h.rep=h.rep or {} return h.rep end
  -- The minute of the clock at the second sunrise from now.
  function C.dawn()
    local day=floor(G.clock/G.DAY)
    local n=0
    for k=day,day+3 do
      local t=k*G.DAY+Sky.sun(k*G.DAY+720)*60
      if t>G.clock then n=n+1 if n==2 then return t end end
    end
  end
  -- The hero carries the egg, and both queens told him their story. Then nobody lifts a weapon against him.
  function C.bearer() return flag 'trust_silk' and flag 'trust_coil' and not flag 'end' and C.egg and true or false end
  -- How a people sees the hero: war, truce, friend or peace.
  function C.mood(k)
    if (flag(grudge[k]) or 0)>G.clock then return 'war' end
    local e=flag 'end'
    if e=='peace' then return 'peace' end
    if e==k then return 'friend' end
    if (flag(truce[k]) or 0)>G.clock or C.egg and C.bearer() then return 'truce' end
    return 'war'
  end
  function C.calm(k) return C.mood(k)~='war' end
  -- The people whose banner stands on the bridge, or nil.
  function C.holder()
    local e=flag 'end'
    if e then return e end
    local s,c=(flag 'truce_silk' or 0)>G.clock,(flag 'truce_coil' or 0)>G.clock
    if s and c then return flag 'truce_silk'>flag 'truce_coil' and 'silk' or 'coil' end
    return s and 'silk' or c and 'coil' or nil
  end
  -- The number of the level of the road where a body is, or nil.
  function C.level(e)
    if e.y<D.LAND then return end
    local d,l=World.level(e.x,e.y)
    return d==C.row and l or nil
  end
  -- A victory of the hero over a fighter of the people k.
  function C.victory(k)
    local o=C.other[k]
    local rep=C.rep()
    if C.mood(k)~='war' then
      -- The hero killed somebody who trusted him.
      -- The egg and the end of the war do not protect a murderer.
      if flag 'end' or C.bearer() then set(grudge[k],C.dawn()) G.say('You killed a friend. The '..C.names[k]..' hunt you until the second sunrise.',C.BAD)
      else set(truce[k],nil) rep[k]=0 G.say('You broke the truce with the '..C.names[k]..'.',C.BAD) end
      C.changed=true
    end
    if flag 'end' or C.calm(o) then return end
    rep[o]=min(C.WINS,(rep[o] or 0)+1)
    local n=rep[o]
    if n>=C.WINS then
      rep[o]=0
      set(truce[o],C.dawn()) C.changed=true
      G.say('The '..C.names[o]..' lower their weapons before you, until the second sunrise.',C.GOLD) G.sound('triumph')
      G.say('Their banner stands on The Long Bridge. '..C.camps[o]..' trades with you.',C.tone[o])
    elseif n==1 or n==5 or n==8 then
      G.say(('The %s saw that. %d of %d victories for them.'):format(C.names[o],n,C.WINS),C.tone[o])
    end
  end
  function C.count(id) local n=G.count(id) for _,it in ipairs(G.hero.bank or {}) do if it.id==id then n=n+(it.n or 1) end end return n end
  function C.hand(it)
    local h=G.hero
    if G.add(it) then if C.M then C.M.got(it) end G.say('You get '..G.itemName(it)..'.',C.GOLD) return end
    G.say('Your pack is full. It lies at your feet.',C.BAD)
    G.bodies[#G.bodies+1]={body=true,x=h.x+h.fx*.4,y=h.y+h.fy*.4,z=h.z,icon=X.items[it.id].icon,t=900,age=0,name=G.itemName(it),items={it},tall=-10,lift=0,small=true,raised=true,prize='winterway'}
  end
  -- Give the second ember one time to each hero.
  function C.ember()
    if flag 'ember' or C.count 'ember_2'>0 then return false end
    set('ember',true) C.hand(G.item 'ember_2') G.sound('rank')
    return true
  end
  -- Put a thing on the map when another one stands there now. The map has the numbers of the things.
  function C.put(p,name)
    local i=p[2]*D.W+p[1]
    local id=name and D.things[name].id or 0
    if World.thing[i]~=id then World.set(p[1],p[2],id>0 and id or nil) return true end
  end
  -- The things that the story moves: the banner, the market and the egg.
  function C.show()
    local k=C.holder()
    C.put(P.flag,k and 'winter_flag_'..k or nil)
    local peace=flag 'end'=='peace'
    for i,p in ipairs(P.stalls) do C.put(p,peace and 'stall' or nil) end
    C.put(P.nest,flag 'egg' and 'winter_nest_empty' or 'winter_nest')
    for _,q in ipairs{'silk','coil'} do
      -- The people that won puts its banner before the seat of the other queen.
      local e=flag 'end'
      for _,p in ipairs(P[q].flags) do C.put(p,'winter_flag_'..(e or q)) end
    end
  end
  local lastT=0
  local function look()
    -- This runs two times in a second and keeps the egg in mind, because the frame code asks for the mood of a people.
    C.egg=G.count 'first_egg'>0
    local now=(flag 'end' or '')..C.mood 'silk'..C.mood 'coil'..(flag 'egg' and 'e' or '')
    if now~=C.now or C.changed then
      local before=C.now
      C.now,C.changed=now,nil
      C.show()
      G.tell('winterway',before)
    end
  end
  function C.look() lastT=0 look() end
  local function fresh() C.now,C.egg=nil,nil C.rep() C.look() end
  G.on('new',fresh)
  G.on('load',function()
    -- A file from another version can hold a wrong value.
    local rep=C.rep()
    for _,k in ipairs{'silk','coil'} do if type(rep[k])~='number' then rep[k]=nil else rep[k]=max(0,min(C.WINS-1,floor(rep[k]))) end end
    for _,k in ipairs{'truce_silk','truce_coil','grudge_silk','grudge_coil'} do if type(flag(k))~='number' then set(k,nil) end end
    local e=flag 'end' if e and e~='silk' and e~='coil' and e~='peace' then set('end',nil) end
    fresh()
  end)
  G.on('update',function(dt)
    lastT=lastT-dt
    if lastT>0 then return end
    lastT=.5
    look()
    -- The end of a truce comes with the sun.
    for _,k in ipairs{'silk','coil'} do
      local t=flag(truce[k])
      if t and t<=G.clock then set(truce[k],nil) if not flag 'end' then G.say('The sun rises for the second time. The truce with the '..C.names[k]..' is over.',C.tone[k]) end C.changed=true end
      if (flag(grudge[k]) or 1e18)<=G.clock then set(grudge[k],nil) G.say('The sun rises for the second time. The '..C.names[k]..' stop their hunt.',C.tone[k]) C.changed=true end
    end
  end)
  G.on('visit',function()
    if G.hero.y<D.LAND or not C.level(G.hero) then return end
    -- The egg goes back to its nest when the hero lost it on the way.
    if flag 'egg' and flag 'end'~='peace' and C.count 'first_egg'==0 then
      local body for _,b in ipairs(G.bodies) do for _,it in ipairs(b.items or {}) do if it.id=='first_egg' then body=true end end end
      if not body then set('egg',nil) C.changed=true end
    end
  end)
end
return C
