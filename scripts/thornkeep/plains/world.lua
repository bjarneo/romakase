-- The places of the pack plains in the Long Land: the camp of the herd with its race, the packs and the herds of the steppe, the lair at the
-- Quiet Well, two lairs of winged tigers, the nest on the red cliffs, and the garden with its pool and its three guests.
return function(kit)
  local places,things,floors,build,at=kit.places,kit.things,kit.floors,kit.build,kit.at
  if not places.southland then return end
  local W=kit.D.W
  local floor,abs=math.floor,math.abs
  local mark={}
  places.plains=mark
  local land={} for _,q in ipairs(places.southland) do land[q.key]=q end
  local used={}
  -- A plant gives its tile away.
  local function empty(i) local t=things[i] t=t>0 and kit.K[t] return floors[i]==0 and build[i]==0 and (not t or not t.solid and not t.light and not t.use) end
  local function open(x,y,r)
    for v=y-r,y+r do for u=x-r,x+r do if not kit.free(u,v) or not empty(at(u,v)) then return false end end end
    return true
  end
  -- The closest open tile to x,y with r free tiles around it. in_ limits the search to the tiles that a walker reaches.
  local function spot(x,y,r,in_,gap)
    local best,bx,by=1e9
    for v=y-10,y+10 do for u=x-10,x+10 do
      local d=(u-x)^2+(v-y)^2
      if d<best and (not in_ or in_[v*W+u]) and open(u,v,r) then
        local ok=true
        for _,q in ipairs(used) do if (q[1]-u)^2+(q[2]-v)^2<(gap or 2)^2 then ok=false end end
        if ok then best,bx,by=d,u,v end
      end
    end end
    if not bx then assert(r>0,'no place for the plains near '..x..','..y) return spot(x,y,r-1,in_,gap) end
    used[#used+1]={bx,by}
    return bx,by
  end
  -- Each tile that a walker reaches from x,y, at most far tiles away.
  local function reach(x,y,far)
    local seen,list,k={[y*W+x]=true},{{x,y}},1
    while list[k] do
      local q=list[k] k=k+1
      for _,s in ipairs{{1,0},{-1,0},{0,1},{0,-1}} do
        local u,v=q[1]+s[1],q[2]+s[2]
        if abs(u-x)<=far and abs(v-y)<=far and not seen[v*W+u] and kit.free(u,v) then seen[v*W+u]=true list[#list+1]={u,v} end
      end
    end
    return seen
  end
  local function text(key,s) land[key].text=s end

  -- The camp of the herd ----------------------------------------------------------------------------------
  do
    local cx,cy=land.centaur_camp.x,land.centaur_camp.y
    local walk=reach(cx+1,cy+1,46)
    kit.late('The Grass Camp',cx-9,cy-8,cx+9,cy+9)
    local function set(x,y,name) if empty(at(x,y)) then kit.put(x,y,name) kit.keepout[at(x,y)]=2 return true end end
    -- The trader stands between his jars and his hides. A blanket of flowers shows where the guests sit.
    set(cx-5,cy+1,'herdskins') set(cx-4,cy+3,'herdjars') set(cx+4,cy+2,'herdjars') set(cx+6,cy-1,'herdskins')
    set(cx-2,cy+5,'flowers') set(cx+2,cy+4,'flowers') set(cx+1,cy-4,'flowers')
    mark.camp={x=cx+.5,y=cy+1.8}
    kit.spawn('centaur_chief',cx,cy-2,1,{r=1,t=60,on='plains_camp'})
    kit.spawn('centaur_mare',cx+3,cy+4,1,{r=2,t=60,on='plains_camp'})
    kit.spawn('centaur_bow',cx-3,cy+2,1,{r=0,t=60,on='plains_camp'})
    kit.spawn('centaur_spear',cx-2,cy+6,1,{r=2,t=60,on='plains_camp'})
    kit.spawn('centaur_spear',cx+5,cy-3,1,{r=2,t=60,on='plains_camp'})
    kit.spawn('centaur_foal',cx+1,cy+3,1,{r=3,t=20,on='plains_pim'})
    -- The four posts of the race: north-east, south-east, south-west and north-west. The tiles around a post stay free.
    mark.posts={}
    for i,q in ipairs{{cx+17,cy-11,'herdpost'},{cx+20,cy+12,'herdpost2'},{cx-14,cy+15,'herdpost3'},{cx-20,cy-9,'herdpost4'}} do
      local x,y=spot(q[1],q[2],2,walk,6)
      kit.late('Post '..i..' of the race',x-1,y-1,x+1,y+1)
      kit.put(x,y,q[3]) kit.keepout[at(x,y)]=2
      mark.posts[i]={x=x+.5,y=y+1.2}
    end
    -- Pim follows a smell to the south, and the hyenas follow Pim.
    local fx,fy=spot(cx-22,cy+24,2,walk,3)
    mark.foal={x=fx+.5,y=fy+.5}
    kit.spawn('centaur_foal',fx,fy,1,{r=1,t=20,on='plains_lost'})
    kit.spawn('hyena',fx+4,fy+1,3,{r=2,t=200,on='plains_lost'})
    text('centaur_camp','Tents and a warm fire. The herd eats here. Put your blade away and say hello.')
    -- The young ones look for a fight far from the camp, on the three ways to it.
    for _,q in ipairs{{cx-26,cy-14},{cx+30,cy-18},{cx+26,cy+24}} do
      local x,y=spot(q[1],q[2],2,walk,8)
      kit.spawn('centaur_spear',x,y,2,{r=2,t=320,on='plains_out'}) kit.spawn('centaur_bow',x+1,y+1,1,{r=2,t=320,on='plains_out'})
    end
  end

  -- The steppe ------------------------------------------------------------------------------------------------
  local function pack(x,y) x,y=spot(x,y,2,nil,9) kit.spawn('hyena_matron',x,y,1,{r=1,t=360}) kit.spawn('hyena',x+1,y+1,4,{r=3,t=300}) end
  pack(612,112) pack(706,126) pack(648,112) pack(616,162)
  local function herd(id,x,y,n) x,y=spot(x,y,2,nil,9) kit.spawn(id,x,y,n,{r=4,t=280}) end
  herd('bison',700,150,5) herd('bison',628,102,5) herd('bison',600,142,4)
  herd('antelope',690,160,6) herd('antelope',660,104,6) herd('antelope',606,82,6) herd('antelope',636,150,5)
  -- The birds know where the bones lie.
  do local q=land.bones for _,o in ipairs{{-4,-3},{5,2},{-2,5}} do local x,y=spot(q.x+o[1],q.y+o[2],0,nil,2) kit.spawn('vulture',x,y,1,{r=3,t=200}) end end
  do local x,y=spot(690,96,0,nil,2) kit.spawn('vulture',x,y,2,{r=4,t=200}) x,y=spot(632,118,0,nil,2) kit.spawn('vulture',x,y,2,{r=4,t=200}) end

  -- The Quiet Well ----------------------------------------------------------------------------------------------
  do
    local q=land.quiet_well
    local x,y=spot(q.x-1,q.y+8,2,nil,2)
    mark.queen={x=x+.5,y=y+.5}
    kit.spawn('scorpion_queen',x,y,1,{r=0,t=900})
    text('quiet_well','Palms and water. No bird sings here, and the sand is warm.')
  end

  -- The winged tigers ---------------------------------------------------------------------------------------------
  mark.tigers={}
  for i,q in ipairs{{706,84},{690,214}} do
    local x,y=spot(q[1],q[2],3,nil,4)
    kit.late('The lair of a winged tiger '..i,x-4,y-4,x+4,y+4)
    for _,o in ipairs{{-3,-2,'bones'},{3,1,'bones'},{-2,3,'bones'},{2,-3,'boulder'},{-4,0,'boulder'}} do local u,v=x+o[1],y+o[2] if empty(at(u,v)) and kit.free(u,v) then kit.put(u,v,o[3]) kit.keepout[at(u,v)]=2 end end
    kit.spawn('winged_tiger',x,y,1,{r=1,t=1500})
    mark.tigers[i]={x=x+.5,y=y+.5}
  end

  -- The nest of the red cliffs. more/wings/nests.lua has its rules, so the pair fights only for the egg.
  if places.wings and places.wings.wild then
    local q=land.red_cliffs
    local x,y=spot(q.x,q.y,2,nil,4)
    kit.late('The nest of the red cliffs',x-5,y-5,x+5,y+5)
    for _,o in ipairs{{-3,-2,'redrock'},{3,-3,'redrock'},{-1,-4,'bones'},{4,1,'bones'}} do local u,v=x+o[1],y+o[2] if empty(at(u,v)) and kit.free(u,v) and kit.K[o[3]] then kit.put(u,v,o[3]) kit.keepout[at(u,v)]=2 end end
    for v=y-1,y+1 do for u=x-1,x+1 do kit.keepout[at(u,v)]=2 end end
    table.insert(places.wings.wild,{id='cliffs',x=x+.5,y=y+.5})
    kit.spawn('gryphon',x+2,y-1,2,{t=1800,r=2})
    text('red_cliffs','Red rock with a wide view. Feathers as long as your arm lie here.')
  end

  -- The Still Garden --------------------------------------------------------------------------------------------------
  do
    local q=land.medusa_isle
    local cx,cy=q.x,q.y
    kit.late('The Still Garden',cx-15,cy-15,cx+15,cy+15)
    -- A pool without wind in the middle of the floor.
    for v=cy,cy+1 do for u=cx-1,cx do kit.put(u,v,0) floors[at(u,v)]=kit.F.waterpool kit.keepout[at(u,v)]=2 end end
    mark.pool={x=cx,y=cy+1,r=1.15}
    kit.put(cx-1,cy-4,'stillbowl') kit.keepout[at(cx-1,cy-4)]=2
    kit.spawn('medusa',cx,cy-2,1,{r=0,t=1200})
    -- Three of the statues are no statues. Each guest looks at the place where she stood.
    mark.stones={}
    for _,g in ipairs{{'trader',cx+3,cy+2,'Orsin Vale','the trader'},{'knight',cx-3,cy-1,'Dame Corra Vey','the knight'},{'thief',cx+1,cy+7,'Quick Benna','the thief'}} do
      local key,x,y=g[1],g[2],g[3]
      if not kit.free(x,y) or not empty(at(x,y)) then kit.put(x,y,0) end
      kit.keepout[at(x,y)]=2
      used[#used+1]={x,y}
      local a=kit.person('plains_stone','stone_'..key,x,y,{name='A person of stone',title='who looks surprised'})
      a.on,a.stone,a.r='plains_stone_'..key,key,0
      local b=kit.person('plains_guest','garden_'..key,x,y,{name=g[4],title=g[5]})
      b.on='plains_awake_'..key
      mark.stones[#mark.stones+1]={x=x+.5,y=y+.5,key=key}
    end
    text('medusa_isle','Stone people stand between the flowers. Each one looks back over the shoulder.')
  end
  -- After their long wait, the three stand at the landing.
  do
    local q=land.landing
    local walk=reach(q.x+3,q.y+4,16)
    for i,g in ipairs{{'trader','Orsin Vale','who sells at old prices'},{'knight','Dame Corra Vey','the knight'},{'thief','Quick Benna','who only looks'}} do
      local x,y=spot(q.x+3+i*2,q.y+5+i%2,1,walk,2)
      local b=kit.person('plains_guest','garden_'..g[1],x,y,{name=g[2],title=g[3],roam=i==3 and 3 or nil})
      b.on='plains_home_'..g[1]
    end
  end
end
