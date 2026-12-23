-- Tools for the content packs that build new places on the finished land. scripts/make-thornkeep-world.lua adds them to the kit
-- of the function world in scripts/thornkeep/<pack>.lua. An example:
--
--   function P.world(kit)
--     local isle=kit.isle{name='Mist Isle',x=54,y=54,r=30,like='Lantern Isles',danger=2}
--     kit.town{name='Lowmoor',x=54,y=50,r=20,wall='timber',roof='thatch',shops={'inn','goods'},homes=4,arch=true}
--     kit.dungeon{name='The Wet Stair',ex=60,ey=70,tier=2,boss='ettin',path=true,levels={
--       {plan='gorge',look='cave',title='The Old Gate',mobs={'rat','bat'},guard='orc'},
--       {plan='arena',look='mire',title='The Pool',mobs={'slime'},rope=true}}}
--   end
--
-- The tools, with their fields in the comments below:
--   ground    isle field flood newRegion grow deckway   ways      path pier arch link skip
--   places    town site chase                        caves     dungeon room spot looks levels
-- Each tool writes the ground that it changes into places.late. A pack that changes ground without a tool calls kit.late first.
-- Nobody can build a house there, and scripts/compare-thornkeep-world.lua allows changes there only.
-- Coordinates are tiles. An error names the place of a problem.
-- Each town, isle, wild place and cave level draws its random numbers from its name. It stays the same when you change another
-- place, and when the pack stands at another place in the list. seed=2 in the row of a place gives another version of it.
-- A save holds the numbers of towns, caves, arches and regions, so new ones come after the ones of a released pack.
local floor,min,max,abs,sqrt,sin,cos,pi,ceil=math.floor,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.pi,math.ceil
local levels=dofile('scripts/thornkeep/levels.lua')

-- The looks of cave levels. A row of kit.dungeon names one in look, and each field of the row replaces the field here.
--   floor or ground    a floor of defs.lua, or a natural ground such as mud. patch is a second ground in spots.
--   wall               a wall kind of defs.lua
--   natural            true for uneven rock, false for straight halls
--   pool               gorge, water, murk, lava, waterpool or lavapool. shore is the ground beside water, and cliff the rock of a slope.
--   rim                a floor or a ground for the tiles at the edge of a terrace, so that the hero sees the edge from above
--   dark               the light of the level: red, green and blue
--   lamp decor features cover    things. Features grow in patches at the walls, and cover stands in the hall of a lord.
local looks={
  cave={floor='cave',wall='cavewall',rim='flag',natural=true,pool='gorge',dark={.25,.2,.24},lamp='crystal',cover='stalagmite',decor={'stalagmite','rubble','boulder','bones','stalagmite'}},
  silk={floor='cave',wall='cavewall',rim='flag',natural=true,pool='gorge',dark={.21,.2,.29},lamp='ghostlamp',cover='stalagmite',decor={'bones','web','rubble','web','stalagmite'},features={'web'}},
  crypt={floor='crypt',wall='cryptwall',rim='flag',natural=false,pool='waterpool',dark={.2,.2,.32},lamp='brazier',cover='pillar',decor={'sarcophagus','bones','candles','grave','rubble'}},
  ice={floor='frost',wall='frostwall',rim='dungeon',natural=true,pool='water',shore='ice',dark={.24,.32,.46},lamp='crystal',cover='icespike',decor={'icespike','frost_rock','bones','icespike','snowrock'},features={{'icespike',n=5}}},
  snow={ground='snow',patch='ice',wall='frostwall',rim='frost',natural=true,pool='gorge',cliff='rock',dark={.27,.33,.44},lamp='crystal',cover='icespike',decor={'icespike','snowrock','bones','frost_rock'}},
  lava={floor='basalt',wall='basaltwall',rim='dungeon',natural=true,pool='lava',shore='ash',cliff='ash',dark={.38,.2,.18},lamp='brazier',cover='stalagmite',decor={'ember_rock','bones','rubble','stalagmite'}},
  ash={ground='ash',patch='rock',wall='basaltwall',rim='basalt',natural=true,pool='lava',dark={.36,.2,.19},lamp='ember_rock',cover='stalagmite',decor={'ember_rock','bones','rubble','boulder'}},
  roots={ground='mud',patch='forest',wall='mirewall',rim='flag',natural=true,pool='murk',dark={.2,.27,.2},lamp='giantcap',cover='roots',decor={'roots','giantcap','fern','redcap','fern','moonbell'},features={{'roots',n=12}}},
  mire={floor='mire',wall='mirewall',rim='dungeon',natural=true,pool='murk',shore='mud',dark={.17,.26,.24},lamp='giantcap',cover='stalagmite',decor={'giantcap','fern','bones','rubble','fern'}},
  keep={floor='keep',wall='keepwall',rim='marble',natural=false,pool='gorge',dark={.27,.18,.32},lamp='brazier',cover='pillar',decor={'pillar','banner','candles','sarcophagus','rubble'}},
  temple={floor='flag',wall='brick',rim='marble',natural=false,pool='waterpool',dark={.31,.27,.25},lamp='brazier',cover='pillar',decor={'pillar','statue','rubble','candles'}},
  mine={floor='cave',wall='cavewall',rim='planks',natural=true,pool='gorge',dark={.28,.22,.19},lamp='lamp',cover='boulder',decor={'crate','barrel','logs','copper_rock','iron_rock','rubble'}}
}

return function(kit)
  local D,T,F,K,R=kit.D,kit.T,kit.F,kit.K,kit.R
  local W,H,LAND,SLOT=D.W,D.H,D.LAND,D.SLOT
  local places,rid,hf,terrain,floors,things,region,build,keepout,roadmap=kit.places,kit.rid,kit.hf,kit.terrain,kit.floors,kit.things,kit.region,kit.build,kit.keepout,kit.roadmap
  local at,inside,put,rnd,pick,fbm,wet,spawn,chest,hash=kit.at,kit.inside,kit.put,kit.rnd,kit.pick,kit.fbm,kit.wet,kit.spawn,kit.chest,kit.hash
  -- A plan of a pack draws on the canvas of levels.lua. kit.levels has the numbers GROUND, POOL and BRIDGE for it.
  kit.looks,kit.levels=looks,levels
  local function fail(s,...) error(s:format(...),0) end
  -- Turn a name and a seed into a number.
  local function key(name,seed)
    local n=7741+(tonumber(seed) or 0)*7919
    for k=1,#name do n=(n*31+name:byte(k))%2147483647 end
    return n
  end
  function kit.numbers(name,seed) math.randomseed(key(name,seed)) end
  -- Run a tool with the random numbers of a place. The pack then goes on with its own numbers.
  local function own(name,seed,tool,...)
    local after=rnd(2^30)
    kit.numbers(name,seed)
    local a,b=tool(...)
    math.randomseed(after)
    return a,b
  end
  -- A corner of the ground below a house keeps its height.
  local function held(x,y) return build[at(x,y)]>0 or build[at(x-1,y)]>0 or build[at(x,y-1)]>0 or build[at(x-1,y-1)]>0 end
  local function solid(name) return K[name] and K[name].solid end
  -- Name the place closest to x,y for an error text.
  local function who(x,y)
    local best,name=1e9,'an old place'
    local function try(n,a,b) local d=(a-x)^2+(b-y)^2 if a and d<best then best,name=d,n end end
    for _,q in ipairs(places.sites) do try(q.name,q.x,q.y) end
    for _,q in ipairs(places.arches) do try(q.name,q.x,q.y) end
    for _,q in ipairs(places.dungeons) do try(q.name,q.ex,q.ey) for _,d in ipairs(q.doors or {}) do try(q.name,d.x,d.y) end end
    for _,q in ipairs(places.towns) do try(q.name,q.x,q.y) end
    return best<900 and name or 'an old place'
  end

  -- Open a rectangle for changes. homes=true lets the player build a house there. Call it again after a change of the heights,
  -- because kit.free reads the heights that it settles.
  function kit.late(name,x0,y0,x1,y1,homes)
    local r={name=name,x0=max(0,floor(x0)),y0=max(0,floor(y0)),x1=min(W-1,ceil(x1)),y1=min(H-1,ceil(y1)),homes=homes or nil}
    kit.settle(r.x0,r.y0,r.x1,r.y1)
    for _,q in ipairs(places.late) do if q.name==r.name and q.x0<=r.x0 and q.y0<=r.y0 and q.x1>=r.x1 and q.y1>=r.y1 and q.homes==r.homes then return end end
    places.late[#places.late+1]=r
  end
  -- The world script proves that the hero can walk to each place. Name a place here that has another way, such as a nest for a flyer.
  -- x,y is the tile of its chest, its lord, its person or its door.
  kit.skips={}
  function kit.skip(x,y,why) kit.skips[at(x,y)]=why or 'a place without a way' end
  -- Add a region and return its number. like names an old region that gives the weather, the music, the plants and the ore.
  -- With wild=true the region takes only the plants and the ore. The pack then adds the weather and the music for its number.
  function kit.newRegion(o)
    local like
    for i,r in ipairs(places.regions) do if r.name==o.like then like=r.like or i end end
    if o.like and not like then fail('No region has the name %s.',o.like) end
    local id=#places.regions+1
    places.regions[id]={name=o.name,danger=o.danger or like and places.regions[like].danger or 2,like=not o.wild and like or nil,tune=o.tune}
    if id>100 then fail('Too many regions.') end
    kit.kin[id]=like
    -- rock is the ground of the cliffs.
    kit.rocks[id]=o.rock and (T[o.rock] or fail('No ground has the name %s.',o.rock)) or nil
    kit.flora[id]=o.flora and kit.weigh{o.density or .07,o.flora} or like and kit.flora[like]
    kit.fauna[id]=o.fauna or like and kit.fauna[like]
    R[id]={name=o.name,danger=places.regions[id].danger,ground=o.ground or like and R[like].ground or 'grass',mount=o.mount or like and R[like].mount or 0}
    return id
  end
  -- Lay a deck above the ground from x0,y0 to x1,y1. floor is a floor of D.decks, and high is the height of the deck in steps of the land,
  -- or a function(x,y) that gives the height of a corner. The ground below stays as it is. The end of a deck needs ground of the same height.
  -- A deck that hides its ground can lie above water only when the water does not show below its near sides.
  function kit.deckway(x0,y0,x1,y1,floor,high,o)
    o=o or {}
    local f=F[floor] or fail('No floor has the name %s.',tostring(floor))
    if not D.decks[floor] then fail('The floor %s is not a deck.',floor) end
    kit.late(o.name or kit.pack or 'deck',x0-1,y0-1,x1+2,y1+2)
    for y=y0,y1+1 do for x=x0,x1+1 do kit.deck[at(x,y)]=type(high)=='function' and max(1,math.floor(high(x,y)+.5)) or high end end
    for y=y0,y1 do for x=x0,x1 do
      local i=at(x,y)
      if build[i]==0 or o.house then floors[i],things[i],keepout[i]=f,o.house and things[i] or 0,2 end
    end end
  end
  -- Creatures of the old land leave a new place.
  local function chase(x0,y0,x1,y1) local l=places.spawns for i=#l,1,-1 do local s=l[i] if s.x>=x0 and s.x<=x1 and s.y>=y0 and s.y<=y1 then table.remove(l,i) end end end
  kit.chase=chase
  -- Serpents leave new ground and its shore. mine[i] is true for each new tile.
  local function dive(mine,x0,y0,x1,y1)
    local l=places.spawns
    for k=#l,1,-1 do local s=l[k] if s.k=='sea_serpent' and s.x>=x0-3 and s.x<=x1+3 and s.y>=y0-3 and s.y<=y1+3 then
      local dry for b=-3,3 do for a=-3,3 do if mine[at(s.x+a,s.y+b)] then dry=true end end end
      if dry then table.remove(l,k) end
    end end
  end

  -- Make a flat place around x,y. It keeps the mean height of its dry ground. r is its radius, and the soft border has 12 tiles.
  --   ground   the ground inside, or nil for the ground that is there
  --   soft     the width of the border     height   a height of your own     square   true for a square place
  -- Trees, rocks and creatures inside go away. A road can cross the place. A house or a town in the soft border keeps its ground.
  -- It returns the height.
  function kit.field(x,y,r,o)
    o=o or {}
    local e=o.soft or 12
    local name=o.name or kit.pack or 'field'
    if not inside(x-r,y-r) or not inside(x+r,y+r) then fail('The field %s at %d,%d leaves the land.',name,x,y) end
    local function far(u,v) return max(0,(o.square and max(abs(u-x),abs(v-y)) or sqrt((u-x)^2+(v-y)^2))-r) end
    local sum,n,fixed=0,0,{}
    for v=y-r-e-4,y+r+e+4 do for u=x-r-e-4,x+r+e+4 do if inside(u,v) then
      local d,i=far(u,v),at(u,v)
      if held(u,v) or region[i]>100 and not o.force then
        fixed[i]=true
        if d<=1 then fail('The field %s at %d,%d touches %s at %d,%d.',name,x,y,region[i]>100 and places.towns[region[i]-100].name or 'a house',u,v) end
      end
      if d<=0 then
        if keepout[i]>0 and roadmap[i]==0 and not o.force then
          local near=false
          for b=-2,2 do for a=-2,2 do if roadmap[at(u+a,v+b)]>0 then near=true end end end
          if not near then fail('The field %s at %d,%d covers %s at %d,%d.',name,x,y,who(u,v),u,v) end
        end
        if not wet(i) then sum,n=sum+hf[i],n+1 end
      end
    end end end
    -- The share of the old height that a corner keeps: 1 at the end of the border and at each house.
    local function share(u,v,d)
      local k=d*d*(3-2*d)
      if d>0 and next(fixed) then for b=-4,4 do for a=-4,4 do if fixed[at(u+a,v+b)] then k=max(k,1-max(0,max(abs(a),abs(b))-1)/4) end end end end
      return k
    end
    local base=o.height or n>0 and floor(sum/n+.5) or 11
    local ground=o.ground and (T[o.ground] or fail('No ground has the name %s.',o.ground))
    local home,mine=rid[at(x,y)],{}
    for v=y-r-e,y+r+e do for u=x-r-e,x+r+e do if inside(u,v) then
      local d,i=far(u,v)/e,at(u,v)
      if d<1 then
        local k=share(u,v,d)
        if wet(i) and not fixed[i] then
          -- New ground in the water gets an uneven shore with a beach.
          local land=.4-d+(fbm(u/6,v/6,83)-.5)*.6
          if d<=0 or land>0 then
            -- The new ground belongs to the region of the field.
            if rid[i]==0 and home>0 then rid[i],region[i]=home,home end
            mine[i]=true
            local g=R[rid[i]] and R[rid[i]].ground if type(g)~='string' then g='grass' end
            terrain[i]=ground or T[g]
            if d>0 and land<.2 and terrain[i]~=T.lava then terrain[i]=T[g=='ash' and 'ash' or (g=='snow' or g=='blight') and 'rock' or 'sand'] end
          end
        end
        if not wet(i) then hf[i]=base+(hf[i]-base)*k end
        if d<=0 then
          if ground and floors[i]==0 and roadmap[i]==0 then terrain[i]=ground end
          things[i]=0
          if o.keep~=false and keepout[i]==0 then keepout[i]=1 end
        end
      end
    end end end
    chase(x-r-1,y-r-1,x+r+1,y+r+1)
    if next(mine) then dive(mine,x-r-e,y-r-e,x+r+e,y+r+e) end
    kit.late(name,x-r-e-1,y-r-e-1,x+r+e+1,y+r+e+1,o.homes)
    return base
  end
  -- Flood the ground for a town on posts. ground is murk or water. The shore is uneven, and the sea stays as it is.
  function kit.flood(x,y,r,ground)
    kit.field(x,y,r,{soft=12,height=9,square=true})
    for v=y-r-9,y+r+9 do for u=x-r-9,x+r+9 do if inside(u,v) then
      local i,p,q=at(u,v),abs(u-x)/(r+3),abs(v-y)/(r+3)
      if (p^4+q^4)^.25+(fbm(u/9,v/9,77)-.5)*.42<1 and not wet(i) and not held(u,v) and (region[i]<100) then hf[i]=8 terrain[i]=T[ground or 'murk'] things[i]=0 end
    end end end
  end

  -- Raise a new isle in the sea.
  --   name x y          the name of its region and its centre
  --   r, or rx and ry   the radius. The coast is uneven, so the isle is a little smaller in places.
  --   like              an old region that gives the weather, the music, the plants, the creatures and the ore
  --   wild              true leaves out its weather and its music, because the pack brings them
  --   danger            1 to 5                  ground   the main ground             mount   0 for flat land, 1 for mountains
  --   beach             the ground at the coast, sand by default, or false
  --   shape             a function(x,y) for a coast of your own. It returns more than 0 for land.
  --   flora density fauna   plants, their share of the tiles, and creatures, as in the world script
  --   homes             true lets the player build there                             tune     a tune of its own
  --   parts part        for a large land with regions: a list of rows with the fields name like wild danger ground mount beach flora
  --                     density fauna tune, and a function(x,y) that returns the number of the row at a tile
  --   seed              a number for another version of the isle
  -- It returns the number of its first region. The plants and the creatures come at the end of the pack, or when the pack calls kit.grow().
  local isles={}
  function kit.isle(o)
    local rx,ry=o.rx or o.r,o.ry or o.r
    if not o.name or not o.x or not rx then fail('An isle needs name, x, y and r.') end
    local parts,ids=o.parts or {o},{}
    for k,p in ipairs(parts) do ids[k]=kit.newRegion(p) end
    local id=ids[1]
    local seed=key(o.name,o.seed)%997
    -- The mountains of two parts blend over 12 tiles.
    local around={{0,0},{6,0},{-6,0},{0,6},{0,-6}}
    local function part(x,y)
      if #parts==1 then return id,R[id].mount end
      local own=ids[o.part(x,y)] or fail('The function part of %s returns no row for %d,%d.',o.name,x,y)
      local sum=0
      for _,q in ipairs(around) do sum=sum+R[ids[o.part(x+q[1],y+q[2])] or own].mount end
      return own,sum/#around
    end
    local x0,y0,x1,y1=max(3,floor(o.x-rx*1.35)),max(3,floor(o.y-ry*1.35)),min(W-4,ceil(o.x+rx*1.35)),min(LAND-4,ceil(o.y+ry*1.35))
    -- Count the steps to the old land, so that a strait of 5 tiles or more stays open.
    local gap,queue,q={},{},1
    for y=max(0,y0-12),min(LAND-1,y1+12) do for x=max(0,x0-12),min(W-1,x1+12) do local i=at(x,y) if not wet(i) or floors[i]>0 then gap[i]=0 queue[#queue+1]=i end end end
    while queue[q] do
      local i=queue[q] q=q+1
      if gap[i]<14 then for b=-1,1 do for a=-1,1 do local x,y=i%W+a,floor(i/W)+b if x>=x0-12 and y>=y0-12 and x<=x1+12 and y<=y1+12 and x>=0 and y>=0 and x<W and y<LAND then local j=at(x,y) if not gap[j] then gap[j]=gap[i]+1 queue[#queue+1]=j end end end end end
    end
    local beach={}
    for k,p in ipairs(parts) do local g=R[ids[k]].ground beach[ids[k]]=p.beach if p.beach==nil then beach[ids[k]]=o.beach or g=='ash' and 'ash' or g=='snow' and 'rock' or 'sand' end end
    local cells={}
    for y=y0,y1 do for x=x0,x1 do
      local i=at(x,y)
      local land=o.shape and o.shape(x,y) or 1.02-sqrt(((x-o.x)/rx)^2+((y-o.y)/ry)^2)+(fbm(x/38,y/38,seed)-.5)*.8
      land=min(land,((gap[i] or 14)-5)/9)
      if land>0 and wet(i) and floors[i]==0 then
        local id,mount=part(x,y)
        local row=R[id]
        local edge=min(1,land*5)
        local hill=(fbm(x/30,y/30,seed+20)-.35)*16
        local ridge=1-abs(fbm(x/34,y/34,seed+30)-.5)*2
        local m=max(0,ridge*(.72+mount*.5)*.95+fbm(x/12,y/12,seed+40)*.24-.92+mount*.28)
        if mount<=.05 then m=max(0,m-.12) end
        hf[i]=10+max(0,hill)*edge+min(42,m*230)*edge
        local n=fbm(x/18,y/18,seed+50)
        local g=type(row.ground)=='function' and row.ground(x,y,land,n) or row.ground
        if beach[id] and land<.09 then g=beach[id]
        elseif g=='grass' then g=n>.57 and 'forest' or n<.36 and 'dry' or g
        elseif g=='forest' and n<.4 then g='grass' elseif g=='rock' and n<.5 then g=n<.4 and 'dry' or 'grass'
        elseif g=='mud' and n>.52 then g='grass' elseif g=='sand' and n>.64 then g='dry' elseif g=='snow' and n>.72 and land<.4 then g='ice' end
        terrain[i]=T[g] or fail('No ground has the name %s.',tostring(g))
        rid[i],region[i]=id,id
        cells[#cells+1]=i
      end
    end end
    -- Small rocks beside the coast sink again.
    local own,seen,kept={},{},{}
    for _,i in ipairs(cells) do own[i]=true end
    for _,first in ipairs(cells) do if not seen[first] then
      local group,k={first},1
      seen[first]=true
      while group[k] do
        local i=group[k] k=k+1
        for _,s in ipairs{1,-1,W,-W} do local j=i+s if own[j] and not seen[j] then seen[j]=true group[#group+1]=j end end
      end
      if #group>=min(60,#cells*.2) then for _,i in ipairs(group) do kept[#kept+1]=i end
      else for _,i in ipairs(group) do terrain[i],hf[i],rid[i],region[i]=T.water,8,0,0 end end
    end end
    cells=kept
    if #cells<rx*ry*1.4 then fail('The isle %s at %d,%d has only %d tiles. Old land or the edge of the map is too near.',o.name,o.x,o.y,#cells) end
    -- Limit the slope of the new ground. The old ground does not move.
    local mine={} for _,i in ipairs(cells) do mine[i]=true end
    for _=1,4 do
      for k=1,#cells do local i=cells[k] local m=min(hf[i-1],hf[i-W],hf[i-W-1]+3.2)+8 if hf[i]>m then hf[i]=m end end
      for k=#cells,1,-1 do local i=cells[k] local m=min(hf[i+1],hf[i+W],hf[i+W+1]+3.2)+8 if hf[i]>m then hf[i]=m end end
    end
    dive(mine,x0,y0,x1,y1)
    kit.late(o.name,x0-1,y0-1,x1+1,y1+1,o.homes)
    for k,i in ipairs(ids) do isles[#isles+1]={id=i,x0=x0,y0=y0,x1=x1,y1=y1,name=o.name..', part '..k,seed=o.seed} end
    return id
  end
  -- Let the plants and the creatures come to the new isles. Later places on the isle stay free, so call it after them.
  local function grow(q)
    for y=q.y0,q.y1 do for x=q.x0,q.x1 do if rid[at(x,y)]==q.id then kit.bare(x,y) end end end
    for y=q.y0,q.y1 do for x=q.x0,q.x1 do if rid[at(x,y)]==q.id and kit.flora[q.id] then kit.plant(x,y) end end end
    local list=kit.fauna[q.id]
    if list then for cy=ceil(q.y0/8),floor(q.y1/8) do for cx=ceil(q.x0/8),floor(q.x1/8) do for _=1,2 do
      local x,y=cx*8+rnd(-3,4),cy*8+rnd(-3,4)
      local i=at(x,y)
      if inside(x,y) and rid[i]==q.id and region[i]<100 and keepout[i]==0 and things[i]==0 and not kit.wetTile(x,y) and not kit.steep(x,y) and rnd()<.42 then
        local f=pick(list)
        if f[2]>0 then spawn(f[1],x,y,rnd(1,f[2]),{t=f[1]=='dragon' and 600 or 120}) end
      end
    end end end end
  end
  function kit.grow()
    for _,q in ipairs(isles) do own(q.name,q.seed,grow,q) end
    isles={}
  end

  -- Paths -----------------------------------------------------------------------
  -- Search the cheapest way from x,y to a tile for which goal returns true. price(j,i) is the cost of the step from i to j, or nil.
  local steps={{1,0,1},{-1,0,1},{0,1,1},{0,-1,1},{1,1,1.42},{-1,-1,1.42},{1,-1,1.42},{-1,1,1.42}}
  local function search(x,y,goal,price,most)
    local cost,from,done,heap,key,n={}, {}, {}, {}, {}, 0
    local function push(i,k) n=n+1 local c=n while c>1 do local p=floor(c/2) if key[p]<=k then break end heap[c],key[c]=heap[p],key[p] c=p end heap[c],key[c]=i,k end
    local function pop() local i=heap[1] local li,lk=heap[n],key[n] n=n-1 local c=1 while true do local q=c*2 if q>n then break end if q<n and key[q+1]<key[q] then q=q+1 end if key[q]>=lk then break end heap[c],key[c]=heap[q],key[q] c=q end heap[c],key[c]=li,lk return i end
    local s=at(x,y)
    cost[s]=0 push(s,0)
    while n>0 do
      local i=pop()
      if not done[i] then
        done[i]=true
        if cost[i]>most then return end
        if goal(i) then local path={} while i do path[#path+1]=i i=from[i] end return path end
        local u,v=i%W,floor(i/W)
        for _,q in ipairs(steps) do
          local a,b=u+q[1],v+q[2]
          if inside(a,b) then
            local j=at(a,b)
            local p=not done[j] and price(j,i)
            if p then local c=cost[i]+p*q[3] if c<(cost[j] or 1e9) then cost[j]=c from[j]=i push(j,c) end end
          end
        end
      end
    end
  end
  -- Lay a path from x,y to the nearest road, or to another place.
  --   to       {x,y} for a goal of your own      wide     the half width of the path, 1.2 by default
  --   ground   dirt by default                    bridge   the longest bridge over water in tiles, 12 by default
  --   bare     the ground stays as it is within this many tiles of x,y, so the path ends at the edge of a place
  -- Trees and rocks on the way go away. Planks cross the water. No house, no wall and no other place is touched.
  function kit.path(x,y,o)
    o=o or {}
    local name,wide=o.name or kit.pack or 'path',o.wide or 1.2
    local w=floor(wide+.5)
    x,y=floor(x),floor(y)
    -- The goal is the closest road that lies at least 4 tiles away.
    local goal
    if o.to then local g=at(o.to[1],o.to[2]) goal=function(i) return i==g end else goal=function(i) return roadmap[i]>0 and (i%W-x)^2+(floor(i/W)-y)^2>(o.min or 4)^2 end end
    -- Plants and rocks make room for the path, but not in a town or in another place.
    local function mine(i) return build[i]==0 and keepout[i]<2 and region[i]<=100 end
    local function clears(i) local t=K[things[i]] return not t.solid or mine(i) and (t.use=='chop' or t.use=='mine' or t.name=='cactus' or t.name=='giantcap') end
    -- The path moves no corner below a house, in a town, on an old road or in another place.
    local function fixed(u,v)
      local j=at(u,v)
      return held(u,v) or keepout[j]==2 or region[j]>100 or floors[j]>0 or roadmap[j]>0 or roadmap[j-1]>0 or roadmap[j-W]>0 or roadmap[j-W-1]>0
    end
    -- The lowest and the highest path on a tile that fits to its fixed corners.
    local lows,tops={},{}
    local function limits(i)
      local lo,hi=lows[i],tops[i]
      if not lo then
        lo,hi=0,99
        local u,v=i%W,floor(i/W)
        for b=0,1 do for a=0,1 do local j=i+b*W+a if not wet(j) and fixed(u+a,v+b) then lo,hi=max(lo,hf[j]-6),min(hi,hf[j]+6) end end end
        if floors[i]>0 or wet(i) then lo,hi=0,99 end
        lows[i],tops[i]=lo,hi
      end
      return lo,hi
    end
    local function aim(i) if wet(i) then return 8 end local lo,hi=limits(i) return max(lo,min(hi,hf[i])) end
    local cross={}           -- The extra price of a tile where the path was too steep.
    local function price(j,i)
      if build[j]>0 or keepout[j]==2 and floors[j]~=F.dock then return end
      local p=roadmap[j]>0 and .45 or 1
      if things[j]>0 and K[things[j]].solid then if clears(j) then p=p+2.5 else return end end
      if terrain[j]==T.lava and floors[j]==0 then return end
      local lo,hi=limits(j)
      if lo>hi+4 then return end
      if wet(j) and floors[j]==0 then p=p+9 end
      if keepout[j]==1 and roadmap[j]==0 then p=p+1.5 end
      return p+abs(aim(j)-aim(i))*.8+max(0,hf[j]-28)*.3+(cross[j] or 0)
    end
    local path,h,lane,planks,near,n
    for try=1,12 do
      path=search(x,y,goal,price,o.most or 2600)
      if not path then fail('No path leads from %s at %d,%d to %s.',name,x,y,o.to and 'the goal' or 'a road. Give to={x,y} on an isle without a road') end
      local run=0
      for _,i in ipairs(path) do
        run=wet(i) and floors[i]==0 and run+1 or 0
        if run>(o.bridge or 12) then fail('The path from %s at %d,%d needs a bridge of more than %d tiles at %d,%d.',name,x,y,o.bridge or 12,i%W,floor(i/W)) end
      end
      -- Smooth the height along the path. Water, houses and old roads keep their height.
      n,h=#path,{}
      local stay={}
      for k,i in ipairs(path) do
        stay[k]=wet(i) or fixed(i%W,floor(i/W))
        h[k]=wet(i) and 8 or stay[k] and hf[i] or aim(i)
      end
      for _=1,8 do for k=2,n-1 do if not stay[k] then h[k]=(h[k-1]+h[k]*1.2+h[k+1])/3.2 end end end
      for _=1,40 do for k=1,n do if not stay[k] then
        local lo,hi=max(k>1 and h[k-1] or 0,k<n and h[k+1] or 0)-2.4,min(k>1 and h[k-1] or 99,k<n and h[k+1] or 99)+2.4
        if lo>hi then lo=(lo+hi)/2 hi=lo end
        local low,top=limits(path[k])
        h[k]=max(low,min(top,max(lo,min(hi,h[k]))))
      end end end
      -- lane holds the new height of each corner, planks the tiles with planks, and near the tiles that the path paints.
      lane,planks,near={},{},{}
      for k,i in ipairs(path) do
        local u,v=i%W,floor(i/W)
        for b=-w,w do for a=-w,w do if inside(u+a,v+b) then
          local j=at(u+a,v+b)
          local round=a*a+b*b<=wide*wide+.3
          if round then near[j]=true end
          if wet(j) then
            -- A tile with a wet corner gets planks.
            if floors[j]~=F.dock and terrain[j]~=T.lava then for q=0,1 do for p=0,1 do
              local m=at(u+a-q,v+b-p)
              if (round or m==i) and build[m]==0 and floors[m]==0 then planks[m]=true end
            end end end
          elseif not fixed(u+a,v+b) then lane[j]=h[k] end
        end end end
      end
      -- Test each step before the path changes the ground.
      local function open(i)
        if build[i]>0 or things[i]>0 and K[things[i]].solid and not (near[i] and clears(i)) then return false end
        if floors[i]>0 or planks[i] then return floors[i]~=F.lavapool and floors[i]~=F.waterpool end
        local lo,hi=99,0
        for b=0,1 do for a=0,1 do local j=i+b*W+a local z=wet(j) and 0 or lane[j] or hf[j] lo,hi=min(lo,z),max(hi,z) end end
        return hi-lo<=7.2
      end
      local faults=0
      for k,i in ipairs(path) do
        local j=path[k+1]
        -- A slanting step needs an open tile beside it.
        local good=open(i) and (not j or i%W==j%W or floor(i/W)==floor(j/W) or open(floor(i/W)*W+j%W) or open(floor(j/W)*W+i%W))
        if not good then
          faults=faults+1
          for b=-1,1 do for a=-1,1 do local m=i+b*W+a cross[m]=(cross[m] or 0)+(m==i and 8 or 3) end end
        end
      end
      if faults==0 then break end
    end
    for j,z in pairs(lane) do hf[j]=z end
    for j in pairs(planks) do floors[j]=F.dock end
    for j in pairs(near) do
      -- The stones of a square or an arch stay.
      if (o.bare or 0)<=max(abs(j%W-x),abs(floor(j/W)-y)) and mine(j) and roadmap[j]==0 and floors[j]==0 and terrain[j]~=T.cobble and not wet(j) then terrain[j]=T[o.ground or 'dirt'] end
      if things[j]>0 and mine(j) and clears(j) then things[j]=0 end
      if keepout[j]==0 then keepout[j]=1 end
    end
    for k,i in ipairs(path) do
      local u,v=i%W,floor(i/W)
      for b=-4,4 do for a=-4,4 do if inside(u+a,v+b) then
        local d,j=max(abs(a),abs(b)),at(u+a,v+b)
        -- The ground beside the path rises and falls slowly.
        if d>w and not lane[j] and not wet(j) and not fixed(u+a,v+b) then
          local top,low=h[k]+(d-wide)*4,h[k]-(d-wide)*4
          if hf[j]>top then hf[j]=top elseif hf[j]<low then hf[j]=low end
        end
      end end end
    end
    for _,i in ipairs(path) do roadmap[i]=1 end
    for k=1,n,8 do
      local x0,y0,x1,y1=W,H,0,0
      for q=k,min(n,k+8) do local u,v=path[q]%W,floor(path[q]/W) x0,y0,x1,y1=min(x0,u),min(y0,v),max(x1,u),max(y1,v) end
      kit.late(name,x0-5,y0-5,x1+5,y1+5)
    end
    for _,i in ipairs(path) do if not kit.free(i%W,floor(i/W)) then fail('The path from %s is blocked at %d,%d.',name,i%W,floor(i/W)) end end
    return path
  end
  -- Build a pier at the sea near x,y, with a path to it. seller=true adds a shipwright with a boat for sale.
  function kit.pier(x,y,o)
    o=o or {}
    local best,bx,by,dx,dy=1e9
    for v=max(4,y-60),min(LAND-5,y+60) do for u=max(4,x-60),min(W-5,x+60) do
      local d=(u-x)^2+(v-y)^2
      if d<best and terrain[at(u,v)]==T.water then for _,q in ipairs{{1,0},{0,1},{-1,0},{0,-1}} do
        local ok=not wet(at(u-q[1]*2,v-q[2]*2)) and keepout[at(u-q[1]*2,v-q[2]*2)]<2
        for k=0,9 do local a,b=u+q[1]*k,v+q[2]*k if not inside(a,b) or terrain[at(a,b)]~=T.water or floors[at(a,b)]>0 then ok=false break end end
        if ok then best,bx,by,dx,dy=d,u,v,q[1],q[2] break end
      end end
    end end
    if not bx then fail('No sea lies near the pier at %d,%d.',x,y) end
    for k=-3,7 do for s=0,1 do local i=at(bx+dx*k+(dy~=0 and s or 0),by+dy*k+(dx~=0 and s or 0)) floors[i],things[i],keepout[i]=F.dock,0,2 end end
    kit.late(o.name or kit.pack or 'pier',min(bx-dx*4,bx+dx*8)-3,min(by-dy*4,by+dy*8)-3,max(bx-dx*4,bx+dx*8)+4,max(by-dy*4,by+dy*8)+4)
    if o.path~=false then kit.path(bx-dx*3,by-dy*3,{name=o.name,to=o.to or {x,y},ground=o.ground}) end
    if o.seller then
      local sx,sy=bx-dx*2-(dy~=0 and 1 or 0),by-dy*2-(dx~=0 and 1 or 0)
      floors[at(sx,sy)]=F.dock things[at(sx,sy)]=0
      kit.person('boat',type(o.seller)=='table' and o.seller.look or 'sailor',sx,sy,{town=o.town,name=type(o.seller)=='table' and o.seller.name or nil,title='the shipwright'})
      put(bx+dx*7+(dy~=0 and 2 or 0),by+dy*7+(dx~=0 and 2 or 0),'boat')
    end
    return bx+dx*7,by+dy*7
  end
  -- Build a travel arch near x,y with a path to the road, and return its place. exact=true builds it at x,y.
  local oldArch=kit.arch
  function kit.arch(name,x,y,o)
    o=o or {}
    if not o.exact then x,y=kit.near(rid[at(x,y)],x,y,5) end
    local old=kit.pack kit.pack=name
    oldArch(name,x,y)
    kit.pack=old
    -- The old arches stand on grass. A new one stands on the ground of its region.
    local g=R[rid[at(x,y)]] and R[rid[at(x,y)]].ground
    if type(g)=='string' then for b=-4,4 do for a=-4,4 do local i=at(x+a,y+b) if terrain[i]==T.grass then terrain[i]=T[g] end end end end
    if o.path~=false then kit.path(x,y+3,{name=name,to=o.to}) end
    return x,y
  end
  -- Build a wild place of the world script at x,y: camp bandits graves ruins circle farm nest tower oasis. label is its name, or nil.
  function kit.site(kind,x,y,label,danger,o)
    o=o or {}
    local old=kit.pack kit.pack=label or old
    kit.sites[kind](x,y,danger or R[rid[at(x,y)]] and R[rid[at(x,y)]].danger or 2)
    kit.pack=old
    places.sites[#places.sites+1]={name=label,x=x,y=y,kind=kind}
    if o.path~=false then
      -- A fire, an altar or a pond lies in the middle, so the path starts beside it.
      local px,py
      for r=kind=='tower' and 5 or 1,8 do for b=r,-r,-1 do for a=-r,r do
        if not px and max(abs(a),abs(b))==r and things[at(x+a,y+b)]==0 and kit.free(x+a,y+b) and floors[at(x+a,y+b)]==0 then px,py=x+a,y+b end
      end end end
      kit.path(px or x,py or y,{name=label,to=o.to,bare=5})
    end
  end

  -- Towns -------------------------------------------------------------------------
  -- Build a town: houses with roles, people, a square, streets, gates, lamps, a notice board and guards.
  --   name x y          its name and its centre. The ground must be free for r+12 tiles.
  --   r homes shops     its radius, 22 to 27, the number of homes, and shops: smith bow mage heal inn bank stable goods
  --   blurb             the words of the log when the hero finds it
  --   wall roof         timber stone log sand brick and thatch tile slate snowroof adobe dark, or kinds of the pack
  --   ground pave       the ground, and the ground of the streets
  --   centre            the thing in the middle, a well by default          ring    a wall around the town with four gates
  --   trees             things that grow between the houses                 hall    {lord={role=,look=,name=,title=}} for a hall
  --   posts             true for houses and streets of planks above murk or water
  --   names looks       names of the people in their order, and a look or a list of looks for a role or for an old look
  --   like tune         a region that gives the weather, and a tune         hidden  true keeps it off the map until the hero finds it
  --   hunts raiders     creatures for the notice board and for a raid
  --   arch path         true builds a travel arch, and false leaves out the path to the road
  --   seed              a number for another version of the town
  -- It returns the row in places.towns and the number of the town.
  function kit.town(o)
    local name,x,y=o.name,o.x,o.y
    if not name or not x or not y then fail('A town needs name, x and y.') end
    local r=o.r or 22
    local here=rid[at(x,y)]
    local like=o.like
    if type(like)=='string' then local id for i,q in ipairs(places.regions) do if q.name==like then id=q.like or i end end like=id or fail('No region has the name %s.',like)
    elseif not like then like=here>0 and (places.regions[here].like or here) or nil end
    local old=kit.pack kit.pack=name
    local before=#places.buildings
    local id=kit.makeTown{name,x,y,r=r,wall=o.wall or 'timber',roof=o.roof or 'thatch',ground=o.ground or (o.posts and 'murk' or R[here] and type(R[here].ground)=='string' and R[here].ground or 'grass'),pave=o.pave or 'dirt',
      homes=o.homes or 4,shops=o.shops or {'inn','goods','heal'},trees=o.trees or {'oak','flowers'},blurb=o.blurb or 'A new town',centre=o.centre,ring=o.ring,hall=o.hall,posts=o.posts,
      names=o.names,looks=o.looks,like=like,tune=o.tune,hidden=o.hidden,hunts=o.hunts,raiders=o.raiders}
    local lost=(o.homes or 4)+#(o.shops or {'inn','goods','heal'})+(o.hall and 1 or 0)-(#places.buildings-before)
    if lost>0 then print(('%s has no room for %d of its homes. A larger r gives more room.'):format(name,lost)) end
    kit.pack=old
    kit.late(name,x-r-1,y-r-1,x+r+2,y+r+2)
    if o.posts then
      -- The streets run on to the shore. In open water they end after 4 tiles, so that a boat can land there.
      for _,q in ipairs{{1,0},{-1,0},{0,1},{0,-1}} do
        local long=4
        for k=r+1,r+14 do if not kit.wetTile(x+q[1]*k,y+q[2]*k) then long=k-r break end end
        for k=r+1,r+long do for s=-1,1 do
          local u,v=x+q[1]*k+q[2]*s,y+q[2]*k+q[1]*s
          if inside(u,v) and kit.wetTile(u,v) then floors[at(u,v)],things[at(u,v)],keepout[at(u,v)]=F.dock,0,2 end
        end end
        kit.late(name,x+q[1]*(r+1)-3,y+q[2]*(r+1)-3,x+q[1]*(r+long)+3,y+q[2]*(r+long)+3)
      end
    end
    -- The streets are roads now, so paths of later places can end at the town.
    local function street() for k=-r,r do roadmap[at(x+k,y)]=1 roadmap[at(x,y+k)]=1 end end
    if o.path~=false then
      -- The path starts at the gate that lies closest to an old road.
      local best,gx,gy=1e9
      for _,q in ipairs{{r+1,0},{-r-1,0},{0,r+1},{0,-r-1}} do
        for v=max(2,y-90),min(LAND-3,y+90),2 do for u=max(2,x-90),min(W-3,x+90),2 do if roadmap[at(u,v)]>0 then local d=(u-x-q[1])^2+(v-y-q[2])^2 if d<best then best,gx,gy=d,x+q[1],y+q[2] end end end end
      end
      if gx then kit.path(gx,gy,{name=name..', road',to=type(o.path)=='table' and o.path or nil,wide=1.5}) end
    end
    street()
    if o.arch then
      local q=type(o.arch)=='table' and o.arch or {x+r+9,y-10}
      kit.arch(name..' Arch',q[1],q[2])
    end
    return places.towns[id],id
  end

  -- Caves ---------------------------------------------------------------------------
  local across,down=W/SLOT,(H-LAND)/SLOT
  local taken={}
  for _,d in ipairs(places.dungeons) do for _,v in ipairs(d.levels) do taken[floor((v.uy-LAND)/SLOT)*across+floor(v.ux/SLOT)]=true end end
  -- The rows below the old caves come first, then the places beside them.
  local order={}
  for j=3,down-1 do for i=0,across-1 do order[#order+1]=j*across+i end end
  for j=0,2 do for i=8,across-1 do order[#order+1]=j*across+i end end
  local function slot(name,want)
    local s
    if want then s=want[2]*across+want[1] if taken[s] then fail('The place %d,%d of %s is not free.',want[1],want[2],name) end
    else for _,q in ipairs(order) do if not taken[q] then s=q break end end end
    if not s then fail('No place is free for %s.',name) end
    taken[s]=true
    return s%across*SLOT,LAND+floor(s/across)*SLOT
  end
  local liquid={water=true,murk=true,lava=true}
  -- Write one level into the map. v is the row of the pack with the fields of its look, and b is the level of levels.lua.
  local function emit(what,number,v,b,ox,oy)
    local N,ROCK,GROUND,POOL,BRIDGE=levels.N,levels.ROCK,levels.GROUND,levels.POOL,levels.BRIDGE
    local pool=v.pool
    local base=v.height or pool=='gorge' and D.RIM or 10
    local flat=pool=='waterpool' or pool=='lavapool'
    local ground=v.ground and (T[v.ground] or fail('No ground has the name %s.',v.ground))
    local spot=v.patch and (T[v.patch] or fail('No ground has the name %s.',v.patch))
    local tile=not ground and (F[v.floor] or fail('No floor has the name %s.',tostring(v.floor)))
    local cliff,shore=T[v.cliff or 'rock'],T[v.shore or v.ground or 'rock']
    local bridge=F[v.bridge or 'dock'] or fail('No floor has the name %s.',tostring(v.bridge))
    if not K['wall_'..v.wall] then fail('No wall has the name %s.',v.wall) end
    local seed=key(what)%997
    local function deep(x,y) return b.wet[y*(N+1)+x]==1 end
    for y=0,N-1 do for x=0,N-1 do
      local i,c=at(ox+x,oy+y),b.get(x,y)
      region[i],things[i],floors[i],build[i]=200+number,0,0,0
      hf[i]=base+b.h[y*(N+1)+x]
      local near=false
      for q=-1,1 do for p=-1,1 do if b.get(x+p,y+q)~=ROCK then near=true end end end
      if c~=ROCK or near then
        if ground then terrain[i]=spot and fbm(x/7+seed,y/7,5)>.56 and spot or ground else terrain[i]=T.rock end
      else terrain[i]=0 end
      if c==ROCK then
        if near then put(ox+x,oy+y,'wall_'..v.wall) if tile then floors[i]=tile end end
      elseif c==BRIDGE then floors[i]=bridge
      elseif c==POOL then
        if flat then floors[i]=F[pool]
        elseif pool=='gorge' then
          terrain[i]=cliff
          -- The rock below a bridge does not show.
          local own=false
          for _,s in ipairs{{-1,0},{0,-1},{-1,-1}} do local q=b.get(x+s[1],y+s[2]) if q~=POOL and q~=BRIDGE then own=true end end
          local held=b.get(x-1,y)==BRIDGE or b.get(x,y-1)==BRIDGE
          if held and not own then terrain[i]=0 end
        else terrain[i]=shore end
      elseif not b.free(x,y) then terrain[i]=cliff
      elseif not flat and (deep(x,y) or deep(x+1,y) or deep(x,y+1) or deep(x+1,y+1)) then
        -- Natural ground lies at the edge of water, so that the shore is uneven.
        if tile then terrain[i]=shore end
      else
        if tile then floors[i]=tile end
        -- A border marks the edge of a terrace. Without it, the hero does not see an edge that falls away from the viewer.
        if v.rim then
          local edge=false
          for q=-1,1 do for p=-1,1 do if b.get(x+p,y+q)==GROUND and not b.free(x+p,y+q) and b.top(x+p,y+q)<=b.top(x,y)+2 then edge=true end end end
          if edge then if F[v.rim] then floors[i]=F[v.rim] else floors[i],terrain[i]=0,T[v.rim] or fail('No floor has the name %s.',v.rim) end end
        end
      end
      if not flat and deep(x,y) then
        if pool=='gorge' then hf[i]=0 else
          terrain[i]=T[pool] or fail('No pool has the name %s.',tostring(pool))
          -- A bridge and a wall stay level, so the water beside them does not pull their corners down.
          local low=true
          for _,s in ipairs{{0,0},{-1,0},{0,-1},{-1,-1}} do local q=b.get(x+s[1],y+s[2]) if q==ROCK or q==BRIDGE then low=false end end
          if low then hf[i]=hf[i]-3 end
        end
      end
    end end
    -- A tile without a floor shows the ground of its four corners. The corners below the floors beside it take the same ground.
    for y=0,N-2 do for x=0,N-2 do
      local i=at(ox+x,oy+y)
      if floors[i]==0 and terrain[i]>0 then
        local own=wet(i) and shore or terrain[i]
        for _,s in ipairs{1,W,W+1} do if floors[i+s]>0 and terrain[i+s]==T.rock then terrain[i+s]=own end end
      end
    end end
  end
  -- Return the row of a cave with this name or number, and the corner of the place of its level.
  local function find(cave,level)
    local row,n
    for i,d in ipairs(places.dungeons) do if d.name==cave or i==cave then row,n=d,i end end
    if not row then fail('No cave has the name %s.',tostring(cave)) end
    level=level or #row.levels
    local v=row.levels[level] or fail('%s has no level %d.',row.name,level)
    return row,level,floor(v.ux/SLOT)*SLOT,LAND+floor((v.uy-LAND)/SLOT)*SLOT,n,v
  end
  -- Count the steps of the hero from the tiles beside x,y, up to a limit. The result has a number for each tile that the hero reaches.
  local function walk(x,y,most)
    local d,q,a={},{},1
    for v=y-1,y+1 do for u=x-1,x+1 do if kit.free(u,v) then local i=at(u,v) d[i]=0 q[#q+1]=i end end end
    while q[a] do
      local i=q[a] a=a+1
      if d[i]<(most or 1e9) then for _,s in ipairs{1,-1,W,-W} do local j=i+s if not d[j] and kit.free(j%W,floor(j/W)) then d[j]=d[i]+1 q[#q+1]=j end end end
    end
    return d
  end
  -- Find a place for a stair, a statue or a person in a level that exists. It has free ground on each side and lies near x,y.
  -- The place where the hero first sees the guard of a new level stays free.
  local views={}
  function kit.spot(cave,level,x,y,r)
    local _,_,ox,oy,_,v=find(cave,level)
    local d=walk(v.ux,v.uy)
    x,y=x or v.bx or v.dx,y or v.by or v.dy
    local best,bx,by=1e9
    for q=oy+3,oy+SLOT-4 do for p=ox+3,ox+SLOT-4 do if d[at(p,q)] then
      local ok=true
      for b=-2,2 do for a=-2,2 do if ok and (things[at(p+a,q+b)]>0 or max(abs(a),abs(b))<2 and not d[at(p+a,q+b)]) then ok=false end end end
      for _,k in ipairs{'ux','dx','bx'} do local u=v[k] if u and (p-u)^2+(q-v[k:sub(1,1)..'y'])^2<16 then ok=false end end
      for _,s in ipairs(views) do if (p-s[1])^2+(q-s[2])^2<12 then ok=false end end
      local far=(p-x)^2+(q-y)^2
      if ok and far>=(r or 0)^2 and far<best then best,bx,by=far,p,q end
    end end end
    if not bx then fail('No free spot in %s, level %s.',tostring(cave),tostring(level)) end
    return bx,by
  end
  -- Dig a side room into the rock of a level that exists, also in an old cave.
  --   cave level    the name of the cave, and the last level by default
  --   rx ry         half of its size, 4 by default          x y     the room lies near this place, near the end of the level by default
  --   way           the width of its way in, 3 by default   long    the longest way in, 9 by default
  -- The floor and the walls are the same as beside the way in. It returns {x=,y=,rx=,ry=,door={x,y}} with the centre of the room.
  function kit.room(o)
    local row,level,ox,oy,number,v=find(o.cave,o.level)
    local rx,ry,wide=o.rx or 4,o.ry or 4,o.way or 3
    local d=walk(v.ux,v.uy)
    local gx,gy=o.x or v.bx or v.dx,o.y or v.by or v.dy
    local side=floor(wide/2)
    local function rock(x,y) local i=at(x,y) return floors[i]==0 and things[i]==0 and build[i]==0 end
    local function wall(x,y) local th=things[at(x,y)] return th>0 and K[th].wall and not K[th].door end
    local best,pick
    for cy=oy+ry+3,oy+SLOT-ry-4 do for cx=ox+rx+3,ox+SLOT-rx-4 do
      local ok=true
      for y=cy-ry-1,cy+ry+1 do for x=cx-rx-1,cx+rx+1 do if ok and not rock(x,y) then ok=false end end end
      if ok then for _,s in ipairs{{1,0},{-1,0},{0,1},{0,-1}} do
        local ex,ey=cx+s[1]*(rx+1),cy+s[2]*(ry+1)
        -- Go straight through the rock to the wall, and one tile more to the floor behind it.
        local long
        for k=0,o.long or 9 do
          local x,y=ex+s[1]*k,ey+s[2]*k
          if x<ox+2 or y<oy+2 or x>ox+SLOT-3 or y>oy+SLOT-3 then break end
          if wall(x,y) then
            local good=true
            for a=-side,wide-1-side do local u,w=x+a*s[2],y+a*s[1] if not (wall(u,w) and d[at(u+s[1],w+s[2])]) then good=false end end
            if good then long=k end
            break
          elseif not rock(x,y) then break end
        end
        if long then
          local far=(cx-gx)^2+(cy-gy)^2+long*4
          if not best or far<best then best,pick=far,{cx,cy,s,long,ex,ey} end
        end
      end end
    end end
    if not pick then fail('No rock for a room of %d by %d tiles in %s, level %d.',rx*2+1,ry*2+1,row.name,level) end
    local cx,cy,s,long,ex,ey=pick[1],pick[2],pick[3],pick[4],pick[5],pick[6]
    local x1,y1=ex+s[1]*long,ey+s[2]*long
    local inner=at(x1+s[1],y1+s[2])
    local tile,ground,high,kind=floors[inner],terrain[inner],hf[inner],things[at(x1,y1)]
    local cells={}
    local round=K[kind].name=='wall_cavewall' or K[kind].name=='wall_frostwall' or K[kind].name=='wall_basaltwall' or K[kind].name=='wall_mirewall'
    for y=cy-ry,cy+ry do for x=cx-rx,cx+rx do
      if not round or ((x-cx)/(rx+.4))^2+((y-cy)/(ry+.4))^2+(hash(x,y,9)-.5)*.4<1.1 or (x-cx)*s[2]==0 and (y-cy)*s[1]==0 then cells[#cells+1]={x,y} end
    end end
    -- The way starts at the centre, so that a round room has no closed corner at its door.
    for k=-max(rx,ry),long do for a=-side,wide-1-side do
      local x,y=ex+s[1]*k+a*s[2],ey+s[2]*k+a*s[1]
      if (k>=0 or (x-cx)*s[1]+(y-cy)*s[2]>=0) then cells[#cells+1]={x,y} end
    end end
    for _,q in ipairs(cells) do local i=at(q[1],q[2]) things[i],floors[i],terrain[i],region[i]=0,tile,ground,200+number end
    local open={} for _,q in ipairs(cells) do open[at(q[1],q[2])]=true end
    for _,q in ipairs(cells) do
      for b=0,1 do for a=0,1 do hf[at(q[1]+a,q[2]+b)]=high end end
      for b=-1,1 do for a=-1,1 do local i=at(q[1]+a,q[2]+b) if not open[i] and floors[i]==0 and things[i]==0 and (terrain[i]==0 or not kit.free(q[1]+a,q[2]+b)) then
        things[i],floors[i],terrain[i],region[i]=kind,tile,ground>0 and ground or T.rock,200+number
      end end end
    end
    local x0,y0,x9,y9=1e9,1e9,0,0 for _,q in ipairs(cells) do x0,y0,x9,y9=min(x0,q[1]),min(y0,q[2]),max(x9,q[1]),max(y9,q[2]) end
    kit.late(o.name or row.name..', new room',x0-1,y0-1,x9+2,y9+2)
    return {x=cx,y=cy,rx=rx,ry=ry,door={x1,y1}}
  end
  -- Build a cave with any number of levels. The door stands at ex,ey on the land. Fields of the cave:
  --   name title       its name, and one line for the log when the hero finds the door
  --   tier             1 to 5, the worth of the chests                     dark    the light, when a level has none of its own
  --   tune             a tune of the pack                                  look    the look of all levels without one
  --   mobs guard       creatures for all levels without their own         boss    the lord of the last level, with bossTime in seconds
  --   door             the thing at the entrance, cavemouth by default, or false when the pack builds it
  --   path             true joins the door to the road, or {x,y} for a goal of your own
  --   below            the name of a cave, or {name,level}, for a cave that opens inside another one. ex and ey are then optional.
  --   ground           the ground around the door                       seed    a number for another version of all levels
  --   doors            {{level=5,ex=,ey=}} more doors on the land. The way down of that level leads up to the land. door=false as above.
  -- Fields of a level:
  --   plan             gorge isle warren pit halls arena, or a function(canvas) of the pack that draws a level of its own.
  --                    The last level is an arena by default. levels.lua describes the canvas and the points that a plan sets.
  --                    A last level with another plan has its boss at the guard and a rich chest in place of the stair down.
  --   title look       its name for the banner and the map, and a look. Each field of a look can stand in the row too.
  --   mobs guard       creatures for the rooms and for the stair. {'spider',3} sets the number. Without a guard, two of the
  --                    last creature in mobs keep the stair. guard=false leaves the stair open.
  --   rope             true hangs a rope near the end that leads to the land, and a number leads to that level
  --   tier tune dark   as above                                            slot    {column,row} for a fixed place
  --   bridges wide     the width of the bridges, 3 or more, and true for a wider gorge
  --   step height      the height of one terrace of a pit, from 9 to 16, and the height of the lowest ground
  --   rare lampStep    one thing for so many tiles, 15 by default, and the steps between two lamps, 15 by default
  --   seed             a number for another version of this level alone
  -- It returns a table with the row, and with the points of each level in the coordinates of the map:
  --   cave.levels[l]={x0=,y0=,up=,down=,boss=,guard=,look=,hall=,vault=,rope=,rooms={{x=,y=,rx=,ry=,kind=}},chests={}}
  function kit.dungeon(o)
    local name=o.name or fail('A cave needs a name.')
    local n=#o.levels
    if n<1 then fail('The cave %s has no level.',name) end
    local number=#places.dungeons+1
    if number>55 then fail('Too many caves.') end
    local tier=o.tier or 2
    local old=kit.pack kit.pack=name
    local row={name=name,title=o.title,tier=tier,seal=o.seal,lord=o.seal and o.boss or nil,boss=o.boss,tune=o.tune,ex=o.ex,ey=o.ey,levels={},ropes={},doors={}}
    local cave={row=row,number=number,levels={}}
    -- The door of a cave below another cave is a stair in the rock, near the end of that level.
    if o.below then
      local host,level=o.below,nil
      if type(host)=='table' then host,level=host[1],host[2] end
      if not o.ex then o.ex,o.ey=kit.spot(host,level,nil,nil,4) row.ex,row.ey=o.ex,o.ey end
      put(o.ex,o.ey,o.door or 'down')
      kit.late(name..', stair',o.ex-1,o.ey-1,o.ex+1,o.ey+1)
      o.door=false
    end
    -- The doors on the land.
    local function door(x,y,thing,path)
      kit.field(x,y,o.space or 5,{name=name,ground=o.ground,soft=8})
      put(x,y,thing or 'cavemouth') keepout[at(x,y)]=2
      if path then kit.path(x,y+3,{name=name..', path',to=type(path)=='table' and path or nil,min=6}) end
    end
    if o.door~=false then door(o.ex,o.ey,o.door,o.path) end
    for _,q in ipairs(o.doors or {}) do if q.door~=false then door(q.ex,q.ey,q.door,q.path==nil and o.path or q.path) end end
    local exits={}
    for _,q in ipairs(o.doors or {}) do exits[q.level]=q end
    -- Count the ropes that end on each level, so that the generator keeps places for them.
    local ends={}
    for l,v in ipairs(o.levels) do if type(v.rope)=='number' then ends[v.rope]=(ends[v.rope] or 0)+1 if v.rope>=l or v.rope<1 then fail('The rope of %s, level %d, must lead to a level above it.',name,l) end end end
    for l,v in ipairs(o.levels) do
      -- A change of one level leaves the other levels as they are.
      kit.numbers(name..', level '..l,v.seed or o.seed)
      local lookName=v.look or o.look or 'cave'
      local look=type(lookName)=='table' and lookName or looks[lookName] or fail('No look has the name %s.',tostring(lookName))
      local r={} for k,q in pairs(look) do r[k]=q end for k,q in pairs(v) do r[k]=q end
      local last=l==n and not exits[l]
      local what=name..', level '..l
      local ok,b=pcall(levels.make,{plan=v.plan or last and 'arena' or l%2==1 and 'gorge' or (r.natural and 'warren' or 'halls'),rnd=rnd,natural=r.natural,rope=v.rope,shaft=ends[l],lamp=r.lamp,cover=r.cover,decor=r.decor,features=r.features,
        solid=solid,bridges=v.bridges,wide=v.wide,step=v.step,rare=v.rare,lampStep=v.lampStep,edge=r.pool=='gorge' and 'gorge' or liquid[r.pool] and 'water' or nil})
      if not ok then fail('%s: %s',what,b) end
      if b.boss and not last then fail('%s needs a plan with a stair down. The plan %s is for the last level.',what,tostring(v.plan)) end
      -- The view of the last level shows the boss. When the plan has a stair down, a rich chest stands in its place.
      local hoard
      if last and not b.boss then b.boss,hoard,b.down=b.guard,b.down,nil end
      local ox,oy=slot(what,v.slot)
      emit(what,number,r,b,ox,oy)
      local function out(p) return p and {ox+p[1],oy+p[2]} end
      local lv={ux=ox+b.up[1],uy=oy+b.up[2],title=v.title,look=type(lookName)=='string' and lookName or nil,dark=v.dark or r.dark~=o.dark and r.dark or nil,tune=v.tune}
      put(lv.ux,lv.uy,'up')
      local c={x0=ox,y0=oy,up=out(b.up),down=out(b.down),boss=out(b.boss),guard=out(b.guard),look=out(b.look),hall=out(b.hall),vault=out(b.vault),rope=out(b.rope),rooms={},chests={},free=b.free,shafts={}}
      if b.down then
        put(ox+b.down[1],oy+b.down[2],exits[l] and 'up' or 'down')
        if exits[l] then row.doors[#row.doors+1]={level=l,x=exits[l].ex,y=exits[l].ey,tx=ox+b.down[1],ty=oy+b.down[2]} else lv.dx,lv.dy=ox+b.down[1],oy+b.down[2] end
      else
        lv.bx,lv.by=ox+b.boss[1],oy+b.boss[2]
        if o.boss then spawn(o.boss,lv.bx,lv.by,1,{lord=true,t=o.bossTime or 1800,r=1}) end
      end
      for _,q in ipairs(b.props) do
        if q[3]=='chest' then local t=(v.tier or tier)+(b.vault and max(abs(q[1]-b.vault[1]),abs(q[2]-b.vault[2]))<7 and 1 or 0) chest(ox+q[1],oy+q[2],t) c.chests[#c.chests+1]={ox+q[1],oy+q[2]}
        else put(ox+q[1],oy+q[2],q[3]) end
      end
      if hoard then chest(ox+hoard[1],oy+hoard[2],(v.tier or tier)+1) c.chests[#c.chests+1]=out(hoard) end
      -- Creatures live in the rooms and in the camps. The guard keeps the stair.
      local mobs=v.mobs or o.mobs or {}
      local function send(q,x,y,many,option)
        local id=type(q)=='table' and q[1] or q
        spawn(id,ox+x,oy+y,type(q)=='table' and q[2] or many,option)
      end
      for _,q in ipairs(b.rooms) do
        c.rooms[#c.rooms+1]={x=ox+q.x,y=oy+q.y,rx=q.rx,ry=q.ry,kind=q.kind}
        if #mobs>0 and (q.x-b.up[1])^2+(q.y-b.up[2])^2>90 and q.kind~='way' then
          send(pick(mobs),q.x,q.y,rnd(1,2)+(l>1 and rnd(0,1) or 0),{t=240,r=2})
          if rnd()<.5 then send(pick(mobs),q.x+rnd(-1,1),q.y+rnd(-1,1),1,{t=240,r=2}) end
        end
      end
      local guard=v.guard
      if guard==nil then guard=o.guard end
      if guard==nil and #mobs>0 then local q=mobs[#mobs] guard={type(q)=='table' and q[1] or q,2} end
      if guard and not last then send(guard,b.guard[1],b.guard[2],1,{t=600,r=1}) end
      row.levels[l],cave.levels[l]=lv,c
      views[#views+1]=c.look
      for _,p in ipairs(b.shafts or {}) do c.shafts[#c.shafts+1]=out(p) end
      kit.late(what,ox,oy,ox+SLOT-1,oy+SLOT-1)
    end
    row.dark=o.dark or row.levels[1].dark or {.25,.2,.24}
    -- The ropes. Their upper ends stand beside the door on the land, or near the first stair of a level.
    local spots={{4,1},{-4,2},{3,4},{-3,5},{5,-2},{-5,-1},{2,6},{-2,7}}
    for l,v in ipairs(o.levels) do if v.rope then
      local c=cave.levels[l]
      local tx,ty,to
      if v.rope==true then
        if o.ey>=LAND then fail('The rope of %s, level %d, needs a door on the land. Use rope=1.',name,l) end
        -- The hero must be able to walk from the door to the shaft.
        local d=walk(o.ex,o.ey+3,40)
        for _,q in ipairs(spots) do
          local x,y=o.ex+q[1],o.ey+q[2]
          if not tx and things[at(x,y)]==0 and d[at(x,y)] and d[at(x+1,y+1)] and roadmap[at(x,y)]==0 then tx,ty=x,y end
        end
        if not tx then fail('No place for the shaft of %s, level %d, beside the door.',name,l) end
        -- No tree stands beside the shaft, so that the action button names the climb.
        for q=ty-1,ty+2 do for p=tx-1,tx+2 do local th=things[at(p,q)] if th>0 and (K[th].use=='chop' or K[th].use=='mine') then things[at(p,q)]=0 end end end
        put(tx,ty,'shaft') keepout[at(tx,ty)]=2 to=0
        kit.late(name,tx-1,ty-1,tx+2,ty+2)
      else local p=table.remove(cave.levels[v.rope].shafts,1) tx,ty,to=p[1],p[2],v.rope end
      row.ropes[#row.ropes+1]={level=l,x=c.rope[1],y=c.rope[2],to=to,tx=tx,ty=ty}
    end end
    if #row.ropes==0 then row.ropes=nil end
    if #row.doors==0 then row.doors=nil end
    places.dungeons[number]=row
    kit.pack=old
    return cave
  end
  -- Join two places with a door, a stair or a rope, such as a hidden way between two caves. The hero arrives beside the other end.
  -- thing and back are the things at the two ends, or false when the pack puts them.
  function kit.link(ax,ay,bx,by,thing,back)
    local function stand(x,y,what) put(x,y,what) keepout[at(x,y)]=2 kit.late((kit.pack or 'pack')..', way',x-1,y-1,x+1,y+1) end
    if thing~=false then stand(ax,ay,thing or 'down') end
    if back~=false then stand(bx,by,back or 'up') end
    places.links=places.links or {}
    places.links[#places.links+1]={ax,ay,bx,by}
  end

  -- The end of a pack ---------------------------------------------------------------
  -- An old dig place under a new house or in new water moves to the closest free ground. Its number stays, because a save holds it.
  local function digs()
    for n,q in ipairs(places.digs) do
      local function good(x,y) return inside(x,y) and kit.free(x,y) and things[at(x,y)]==0 and floors[at(x,y)]==0 and region[at(x,y)]<100 end
      local late=false
      for _,r in ipairs(places.late) do if q[1]>=r.x0 and q[1]<=r.x1 and q[2]>=r.y0 and q[2]<=r.y1 then late=true end end
      if late and not good(q[1],q[2]) then
        local best,bx,by=1e9
        for y=q[2]-40,q[2]+40 do for x=q[1]-40,q[1]+40 do local d=(x-q[1])^2+(y-q[2])^2 if d<best and good(x,y) and keepout[at(x,y)]==0 then best,bx,by=d,x,y end end end
        if not bx then fail('No free ground for the dig place %d at %d,%d.',n,q[1],q[2]) end
        q[1],q[2]=bx,by
      end
    end
  end
  -- A pack can send away creatures of the old land outside its own ground, such as the serpents of a bay. Name their places too.
  local lived={} for k,s in ipairs(places.spawns) do lived[k]=s end
  local function leave()
    local here={} for _,s in ipairs(places.spawns) do here[s]=true end
    for k=#lived,1,-1 do
      local s=lived[k]
      if not here[s] then
        table.remove(lived,k)
        local late=false
        for _,r in ipairs(places.late) do if s.x>=r.x0 and s.x<=r.x1 and s.y>=r.y0 and s.y<=r.y1 then late=true end end
        if not late then kit.late((kit.pack or 'pack')..', creatures',s.x,s.y,s.x,s.y) end
      end
    end
  end
  for _,tool in ipairs{'town','dungeon'} do
    local build=kit[tool]
    kit[tool]=function(o) return own(o.name or tool,o.seed,build,o) end
  end
  local site,arch,count=kit.site,kit.arch,{}
  function kit.site(kind,x,y,label,danger,o)
    -- Places without a name get a number, so that two graveyards of a pack differ.
    local what=label
    if not label then what=(kit.pack or 'land')..', '..kind count[what]=(count[what] or 0)+1 what=what..' '..count[what] end
    return own(what,o and o.seed,site,kind,x,y,label,danger,o)
  end
  function kit.arch(name,x,y,o) return own(name,o and o.seed,arch,name,x,y,o) end
  function kit.finish()
    kit.grow()
    leave()
    if #places.late>0 then kit.settle(0,0,W-1,LAND-1) digs() end
    kit.pack=nil
  end
end
