-- The places of the flight: the roost beside Rowanmere, the high nests on their rocks, the nests of the wild gryphons and the ballistas.
-- Only a flyer reaches the high nests, so kit.skip names each of them for the test of the ways.
local floor,min,max,abs,sqrt=math.floor,math.min,math.max,math.abs,math.sqrt
return function(kit)
  local places,at,put,things,terrain,hf,rid,region,keepout,floors,build,T=kit.places,kit.at,kit.put,kit.things,kit.terrain,kit.hf,kit.rid,kit.region,kit.keepout,kit.floors,kit.build,kit.T
  local W={nests={},wild={},engines={}}
  places.wings=W
  local function shut(x,y) local i=at(x,y) return keepout[i]>0 or floors[i]>0 or build[i]>0 or region[i]>100 or kit.roadmap[i]>0 end
  -- The closest place to x,y in the land id with room for the radius r. level asks for ground that a walker reaches.
  local function room(x,y,r,id,level)
    for q=0,40 do for b=y-q,y+q do for a=x-q,x+q do if max(abs(a-x),abs(b-y))==q and kit.inside(a-r-3,b-r-3) and kit.inside(a+r+3,b+r+3) then
      local ok=true
      for j=-r,r do for i=-r,r do if ok and i*i+j*j<=r*r+1 then
        local k=at(a+i,b+j)
        if shut(a+i,b+j) or rid[k]~=id or kit.wet(k) or level and (kit.steep(a+i,b+j) or terrain[k]==T.rock and i*i+j*j<9) then ok=false end
      end end end
      if ok then return a,b end
    end end end end
    error('No room near '..x..','..y,0)
  end
  -- Raise a rock with a flat top of the radius r. Its walls are too steep for a walker, and a ledge runs around it.
  local function rock(name,x,y,r,up,ground,id)
    local seed=#name*13
    local R=r+3
    kit.late(name,x-R-1,y-R-1,x+R+2,y+R+2)
    local base=0
    for v=y-R,y+R do for u=x-R,x+R do local i=at(u,v) if not kit.wet(i) then base=max(base,hf[i]) end end end
    if base==0 then base=8 end
    -- No creature of the old land wakes up on the top.
    kit.chase(x-R,y-R,x+R,y+R)
    local lifted={}
    for v=y-R,y+R+1 do for u=x-R,x+R+1 do
      local d=sqrt((u-x-.5)^2+(v-y-.5)^2)+(kit.fbm(u/2.6,v/2.6,seed)-.5)*2.2
      local i=at(u,v)
      if d<r+.35 then hf[i]=base+up lifted[i]=2 elseif d<r+1.5 then hf[i]=base+up*.48+(kit.fbm(u/2,v/2,seed+1)-.5)*4 lifted[i]=1 end
    end end
    for v=y-R,y+R do for u=x-R,x+R do
      local i=at(u,v)
      if lifted[i] or lifted[i+1] or lifted[at(u,v+1)] or lifted[at(u+1,v+1)] then
        terrain[i],things[i],floors[i],keepout[i]=T[ground],0,0,2
        rid[i],region[i]=id,id
      end
    end end
    return base+up
  end
  -- Cut the trees that stand between the place x,y and the viewer.
  local function open(x,y,r)
    for b=-r,r do for a=-r,r do
      local d=a*a+b*b
      if d<=r*r and (a+b>=-1 or d<20) then
        local i=at(x+a,y+b)
        local t=things[i]
        if t>0 and kit.D.things[t].tall and floors[i]==0 and build[i]==0 then things[i]=0 end
      end
    end end
  end
  local function dress(x,y,list) for _,q in ipairs(list) do put(x+q[1],y+q[2],q[3]) end end

  -- The high nests -------------------------------------------------------------------------------------
  -- id, wish, land, radius, height, ground, and the things around the nest.
  local list={
    {'quill',318,224,1,3,24,'greyrock',{{-2,1,'flowers'},{1,-2,'tallgrass'},{2,2,'flowers'}}},
    {'acorn',66,344,7,3,27,'greyrock',{{-2,-2,'silverbirch'},{2,-1,'bluebells'},{-1,2,'fern'},{2,2,'goldfern'}}},
    {'storm',232,100,2,4,34,'greyrock',{{-3,1,'bones'},{2,3,'boulder'},{3,-1,'rubble'}}},
    {'eye',76,126,4,3,30,'greyrock',{{-2,-1,'icespike'},{2,-2,'icespike'},{-1,2,'frostfern'}}},
    {'map',398,112,5,3,28,'redrock',{{-2,-1,'bones'},{2,1,'ember_rock'},{1,-2,'bones'}}},
    {'dye',440,246,8,3,28,'redrock',{{-2,-2,'cactus'},{2,2,'bones'}}},
    {'bottle',446,424,9,3,20,'greyrock',{{2,-2,'tallgrass'},{-2,1,'tallgrass'}},sea=true},
    {'hawk',30,300,7,3,26,'greyrock',{{-2,-2,'tallgrass'},{2,-1,'boulder'}},sea=true},
  }
  for _,q in ipairs(list) do
    local id,x,y=q[1],q[2],q[3]
    if not q.sea then x,y=room(x,y,q[5]+3,q[4]) end
    rock('High nest '..id,x,y,q[5],q[6],q[7],q[4])
    dress(x,y,q[8])
    W.nests[#W.nests+1]={id=id,x=x+.5,y=y+.5}
    kit.skip(x,y,'a nest that only a flyer reaches')
  end
  -- The letter in the bottle tells of this rock in the north sea.
  rock('The rock of the old sailor',200,30,2,18,'greyrock',0)
  kit.chest(200,30,4) kit.skip(200,30,'a chest that only a flyer reaches')
  W.box={x=200.5,y=30.5}

  -- The nests of the wild gryphons lie on ground that a walker reaches.
  for i,q in ipairs{{'brown',288,112,2,{{-3,-2,'boulder'},{3,-3,'boulder'},{-1,-4,'bones'},{4,1,'bones'}}},{'white',151,72,4,{{-3,-2,'snowrock'},{3,-3,'snowrock'},{-1,-4,'bones'},{4,1,'bones'}}}} do
    local x,y=room(q[2],q[3],6,q[4],true)
    kit.field(x,y,4,{soft=3,name='Gryphon nest '..q[1]})
    open(x,y,8)
    dress(x,y,q[5])
    W.wild[i]={id=q[1],x=x+.5,y=y+.5}
    kit.spawn(i==1 and 'gryphon' or 'gryphon_white',x+2,y-1,2,{t=1800,r=2})
  end

  -- The roost: a level field with a fence that is open to the road.
  do
    local x,y=room(300,276,7,1,true)
    kit.field(x,y,6,{soft=5,name='The roost',ground='grass'})
    for k=-6,6 do
      if abs(k)<6 then put(x+k,y-6,'fence_x') put(x+k,y+6,'fence_x') end
      put(x+6,y+k,'fence_y')
      if abs(k)>1 then put(x-6,y+k,'fence_y') end
    end
    for v=y-4,y-3 do for u=x+2,x+3 do put(u,v,'bulk') end end
    dress(x,y,{{-4,-5,'trough'},{-3,-5,'hay'},{-2,-5,'hay'},{5,3,'hay'},{4,5,'barrel'},{5,5,'crate'},{-5,5,'lamp'},{-5,-4,'lamp'},{0,-5,'flowers'},{5,-5,'flowers'}})
    W.roost={x=x+.5,y=y+.5,tower={x+2,y-4},beds={{x-2.5,y-1.5},{x+2.5,y+2.5}},perch={x-1.5,y+4.5},keeper={x+.5,y-1.5}}
    open(x,y,9)
    for _,b in ipairs(W.roost.beds) do kit.spawn('gryphon',b[1],b[2],1,{t=60,r=0}) end
    kit.person('roost','roost_keeper',x+.5,y-1.5,{name='Hild Skarrow',title='the keeper of the roost'})
    kit.path(x-7,y,{name='The way to the roost'})
  end

  -- A ballista in each camp of orcs and bandits. It stands at the edge of the clearing, and the crew sits at the fire.
  -- The camp beside the roost has none, so that a new rider can learn there.
  for _,s in ipairs(places.sites) do
    local far=(s.x-W.roost.x)^2+(s.y-W.roost.y)^2>40*40
    if far and (s.kind=='camp' or s.kind=='bandits') then
      local r=s.kind=='camp' and 4 or 3
      for _,q in ipairs{{r,-1},{-r,-1},{1,r},{-1,-r},{r,1},{-r,1},{0,r}} do
        local x,y=s.x+q[1],s.y+q[2]
        local clear=true
        for b=-1,1 do for a=-1,1 do local t=things[at(x+a,y+b)] if t>0 and kit.D.things[t].solid then clear=false end end end
        if clear and kit.free(x,y) and floors[at(x,y)]==0 then
          kit.spawn(s.kind=='camp' and 'ballista' or 'ballista_bandit',x,y,1,{t=900,r=0})
          W.engines[#W.engines+1]={x=x+.5,y=y+.5,name=s.name}
          break
        end
      end
    end
    if s.name=='The Poachers' then W.camp={x=s.x+1.6,y=s.y+1.3} end
  end
end
