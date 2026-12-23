-- What changes on the isle of the elves after the fall of Nidhogg, and the seed of the great linden.
--   Day 0   The great linden blooms, bluebells grow in the town, and the elves call the hero kin.
--   Day 1   One third of the dead trees of the west wood are young lindens, and no beetle comes back.
--   Day 2   Two thirds are green, and the rotten treants are gone.
--   Day 3   The whole wood is green, and deer graze there.
-- The seed grows beside a house of the hero: a sprout, a young tree after a day, and a small linden with a lantern after 3 days.
local A={}
local floor,min,max,abs,sqrt=math.floor,math.min,math.max,math.abs,math.sqrt
A.DAYS=3
function A.game(G,C)
  local World,D,X=C.World,C.D,C.X
  local W,isle,elves=D.W,World.places.alvey,World.places.elves
  local Sky,Audio
  -- The stage of the wood: 0 before the fall, 1 on the first day, and 4 when all is green.
  function A.stage() local day=C.flag 'day' if not C.flag 'nid' or not day then return 0 end return min(A.DAYS,max(0,C.day()-day))+1 end
  -- A beetle comes from the hills for as long as a hero has the job to hunt beetles, so nobody waits for one in vain.
  G.gates.root_sick=function() return A.stage()<2 or G.hero.flags.elves_j_beetles==1 end
  G.gates.root_rotten=function() return A.stage()<3 end
  G.gates.root_healed=function() return A.stage()>=4 end
  -- The wood ---------------------------------------------------------------------------------------
  local function hash(x,y) local v=math.sin(x*127.1+y*311.7)*43758.5453 return v-floor(v) end
  local dead,beds,now
  local tone,sick,well
  local function survey()
    dead,beds={},{}
    if not isle then return end
    local kind,blue=D.things.deadtree.id,D.things.bluebells
    for y=10,96 do for x=10,96 do
      local i=y*W+x
      if World.region[i]==isle.wood then if World.thing[i]==kind then dead[#dead+1]={x,y,hash(x,y)} end
      elseif blue and World.region[i]==100+isle.town and World.floor[i]==0 and World.build[i]==0 then
        local d=(x-52)^2+(y-52)^2
        local t=World.thing[i]
        local name=t>0 and D.things[t].name
        -- Below the crown, bluebells take the place of other small plants, because this is the densest view of the town already.
        -- Farther out they also grow on open ground. No flower grows where a person stands or a gardener works.
        if name=='flowers' or name=='goldfern' and hash(x,y)<.6 then beds[#beds+1]={x,y,name}
        elseif t==0 and World.block[i]==0 and d>18^2 and d<24^2 and hash(x*1.3,y*.7)<.2 then beds[#beds+1]={x,y} end
      end
    end end
  end
  -- Give the wood and the town the look of a stage. The map is whole again when a game starts, so this sets the difference only.
  function A.dress(s)
    if not dead then survey() end
    if now==s then return end
    now=s
    G.bloom=s>0 and 1 or 0
    for _,p in ipairs(dead) do
      local green=s>=4 or s>1 and p[3]<(s-1)/3
      World.set(p[1],p[2],green and (p[3]*7%1<.45 and 'linden' or 'younglinden') or 'deadtree')
    end
    -- A plant that the hero took stays away.
    for _,p in ipairs(beds) do
      local t=World.thing[p[2]*W+p[1]]
      local name=t>0 and D.things[t].name or nil
      if s>0 and name==p[3] then World.set(p[1],p[2],'bluebells') elseif s==0 and name=='bluebells' then World.set(p[1],p[2],p[3]) end
    end
    Sky=Sky or require 'sky'
    if isle and Sky.tones and Sky.tones[isle.wood] then
      sick=sick or Sky.tones[isle.wood] well=well or Sky.tones[isle.region]
      tone=tone or {}
      local k=max(0,s-1)/3
      for i=1,#sick do tone[i]=sick[i]+((well and well[i] or 1)-sick[i])*k end
      Sky.tones[isle.wood]=s>1 and tone or sick
    end
    G.flow,G.focusT=nil,0
  end
  -- The end of the fight. The hero hears the tree, and the elves know it before he is back.
  function A.fall(m)
    if C.flag 'nid' then return end
    C.set('nid',true) C.set('day',C.day())
    -- The favour rises after the last root sinks, because its window stops the game. The flag keeps it for a save in between.
    C.set('kin',true)
    local h=G.hero
    h.fame,h.honour=h.fame+60,h.honour+30
    A.after=5.4
    A.dress(1)
  end
  -- The seed --------------------------------------------------------------------------------------------
  local names={'garden_sprout','garden_linden1','garden_linden'}
  function A.age() local d=C.flag 'seed' if not d then return 0 end local n=C.day()-d return n>=3 and 3 or n>=1 and 2 or 1 end
  local shown
  function A.garden()
    local x,y=C.flag 'seed_x',C.flag 'seed_y'
    local s=A.age()
    if not x or s==0 then return end
    if shown~=s then
      shown=s
      -- A person on the tile waits for no tree inside of him.
      if s>1 and abs(G.hero.x-x-.5)<.8 and abs(G.hero.y-y-.5)<.8 then shown=nil return end
      World.set(x,y,names[s])
    end
  end
  -- Return the place for the seed in front of the hero, or the reason why it cannot grow here.
  function A.ground()
    local h=G.hero
    if h.y>=D.LAND or h.mount or h.boat then return nil,'It needs open ground and both of your hands.' end
    local near
    for _,q in ipairs(G.houses) do local x,y=(q.sx or q.x)+.5,(q.sy or q.y)+.5 if (x-h.x)^2+(y-h.y)^2<9^2 then near=true end end
    if elves and elves.house and G.repLevel and G.repLevel('elf')>=4 and (elves.house.x-h.x)^2+(elves.house.y-h.y)^2<9^2 then near=true end
    if not near then return nil,'It wants to grow beside a house of yours.' end
    local x,y=floor(h.x+h.fx*1.3),floor(h.y+h.fy*1.3)
    local i=y*W+x
    if World.thing[i]>0 or World.floor[i]>0 or World.build[i]>0 or World.block[i]>0 or (floor(h.x)==x and floor(h.y)==y) then return nil,'Nothing grows there. Face open ground.' end
    return x,y
  end
  function A.plant()
    local x,y=A.ground()
    if not x then G.say(y,C.BAD) G.sound('deny') return false end
    G.take('linden_seed',1)
    C.set('seed',C.day()) C.set('seed_x',x) C.set('seed_y',y)
    shown=nil A.garden()
    G.act(G.hero,'kneel',1.2) G.sound('pick') G.burst(x+.5,y+.5,World.z(x+.5,y+.5)+6,20,190,230,110,1.4,{up=26,life=1.2})
    G.say('You plant the seed of the great linden. Look at it again tomorrow.',C.GOLD)
    return true
  end
  -- The small linden gives its leaves once each day.
  function A.rest()
    local day=C.day()
    local h=G.hero
    if (C.flag 'leaf' or -1)>=day then G.say('Its leaves move, and there is no wind.','c8f09a') G.sound('elfwood_leaves') return end
    C.set('leaf',day)
    h.hp,h.mana=h.max,h.maxMana h.poison=nil
    G.burst(h.x,h.y,h.z+30,26,200,235,120,1.2,{up=-6,life=1.6}) G.sound('heal')
    if X.items.leaf then G.give('leaf',3) G.say('You rest below your linden. Three leaves fall into your hand.',C.GOLD) else G.say('You rest below your linden.',C.GOLD) end
  end
  local function thanks() C.set('kin',nil) if G.raiseRep then G.raiseRep('elf',100) end end
  local slow=0
  G.on('update',function(dt)
    if A.after then
      A.after=A.after-dt
      if A.after<=0 then
        A.after=nil
        G.sound('root_bloom') G.say('Far above, the great linden opens its flowers. All of them, at once.',C.SAP)
        G.say('The elves call you kin.',C.GOLD)
        thanks()
      end
    end
    slow=slow-dt
    if slow<=0 then slow=1 A.dress(A.stage()) A.garden() end
  end)
  local function fresh()
    A.after,slow,shown=nil,0,nil
    if C.flag 'kin' then A.after=2.6 end
    -- A save from another map can hold a seed on a wall.
    local x,y=C.flag 'seed_x',C.flag 'seed_y'
    if C.flag 'seed' then
      local ok=type(x)=='number' and type(y)=='number' and x>2 and y>2 and x<W-3 and y<D.LAND-3
      local i=ok and floor(y)*W+floor(x)
      if not ok or World.floor[i]>0 or World.build[i]>0 or World.thing[i]>0 and not (D.things[World.thing[i]].name:sub(1,7)=='garden_') then
        C.set('seed',nil) C.set('seed_x',nil) C.set('seed_y',nil)
        if G.count('linden_seed')==0 then G.add(G.item 'linden_seed') end
      end
    end
    A.dress(A.stage()) A.garden()
  end
  -- The garden of another hero goes away.
  local function clear() if A.gx then World.set(A.gx,A.gy,nil) A.gx=nil end end
  G.on('new',function() clear() now=nil fresh() end) G.on('load',function() clear() now=nil fresh() end)
  local garden=A.garden
  function A.garden() garden() if shown then A.gx,A.gy=C.flag 'seed_x',C.flag 'seed_y' end end
end
return A
