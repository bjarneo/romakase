-- The places of the pack elves on the isle: the beds, the watch lamps, the snare, the Book of Names, the nest of the foal, the ways of the
-- guards, and the creatures of the west wood. The pack alvey builds the isle first.
return function(kit)
  local places,things,region,build,at=kit.places,kit.things,kit.region,kit.build,kit.at
  local isle=places.alvey
  if not isle then return end
  local floor,abs=math.floor,math.abs
  local town,wood,land=100+isle.town,isle.wood,isle.region
  local mark={}
  places.elves=mark
  local used={}
  -- Each tile that the hero can reach on foot from the pier.
  local seen,list={},{{floor(isle.pier.x),floor(isle.pier.y)}}
  seen[list[1][2]*kit.D.W+list[1][1]]=true
  local k=1
  while list[k] do
    local q=list[k] k=k+1
    for _,s in ipairs{{1,0},{-1,0},{0,1},{0,-1}} do
      local u,v=q[1]+s[1],q[2]+s[2]
      if u>3 and v>3 and u<110 and v<110 and not seen[v*kit.D.W+u] and kit.free(u,v) then seen[v*kit.D.W+u]=true list[#list+1]={u,v} end
    end
  end
  -- A plant gives its tile away.
  local function empty(i) local t=things[i] t=t>0 and kit.K[t] return not t or not t.solid and not t.light and (not t.use or t.use=='pick') end
  -- An open tile with r free tiles around it.
  local function open(x,y,r)
    for v=y-r,y+r do for u=x-r,x+r do local i=at(u,v) if not seen[v*kit.D.W+u] or build[i]>0 or kit.floors[i]>0 then return false end end end
    return true
  end
  -- The closest open tile to x,y in one of the regions, away from the tiles that this pack uses.
  -- Without such a tile, one open tile is enough.
  local function spot(x,y,where,r,gap)
    local best,bx,by=1e9
    for v=y-9,y+9 do for u=x-9,x+9 do
      local d=(u-x)^2+(v-y)^2
      if d<best and (not where or where[region[at(u,v)]]) and empty(at(u,v)) and open(u,v,r or 1) then
        local ok=true
        for _,q in ipairs(used) do if (q[1]-u)^2+(q[2]-v)^2<(gap or 3)^2 then ok=false end end
        if ok then best,bx,by=d,u,v end
      end
    end end
    if not bx and (r or 1)>0 then return spot(x,y,where,0,2) end
    assert(bx,'no place for the elves near '..x..','..y)
    used[#used+1]={bx,by}
    return bx,by
  end
  local function set(name,x,y,thing) kit.late(name,x,y,x,y) if thing then kit.put(x,y,thing) kit.keepout[at(x,y)]=2 end return {x=x,y=y} end

  -- The Book of Names lies where the round table of the library was. The nest of the foal is in the stable.
  for _,b in ipairs(places.buildings) do if b.town==isle.town then
    local x,y=floor(b.cx),floor(b.cy)
    if b.skin=='library' then mark.book=set('The Book of Names',x,y+1,'namebook')
    elseif b.skin=='stable' then mark.nest=set('The nest of the foal',x-1,y+1,'foalnest')
    elseif b.skin=='home_b' and x==43 and y==31 then mark.house=set('The house of the kin',x+1,y-1,'strongbox') end
  end end
  assert(mark.book and mark.nest and mark.house,'a house of Lindenhall is missing')

  -- Five beds at the edge of the west wood.
  mark.beds={}
  for i,q in ipairs{{31,58},{35,68},{38,75},{31,66},{42,83}} do local x,y=spot(q[1],q[2],{[land]=true,[wood]=true},1,4) mark.beds[i]=set('A bed for a sapling',x,y,'seedbed') end
  -- Four lamps lead from the town through the wood to the west coast.
  mark.lamps={}
  for i,q in ipairs{{34,71},{29,68},{24,74},{20,66}} do local x,y=spot(q[1],q[2],{[wood]=true},1,4) mark.lamps[i]=set('A lamp of the watch',x,y,'watchlamp') end
  local x,y=spot(39,85,{[wood]=true},1,4) mark.snare=set('The snare',x,y)
  -- The page of the song flies between these places, and the child hides at one of the others.
  mark.pages={} for i,q in ipairs{{57,68},{66,64},{72,56},{67,44},{58,40},{45,40},{39,48},{43,61},{50,66}} do local a,b=spot(q[1],q[2],nil,0,3) mark.pages[i]={x=a,y=b} end
  mark.hides={} for i,q in ipairs{{64,76},{76,65},{77,52},{61,31},{39,37},{30,52},{36,76},{52,78}} do local a,b=spot(q[1],q[2],nil,0,3) mark.hides[i]={x=a,y=b} end
  -- The way of the guard who walks between the trees.
  mark.patrol={} for i,q in ipairs{{65,66},{69,73},{58,79},{46,76},{36,72},{33,60},{41,52},{42,62},{54,68}} do local a,b=spot(q[1],q[2],nil,0,1) mark.patrol[i]={x=a,y=b} end

  -- The creatures from the root below the isle.
  local function lair(id,x,y,n,o) local a,b=spot(x,y,{[wood]=true},1,3) kit.spawn(id,a,b,n,o) return {x=a,y=b} end
  lair('blight_beetle',27,71,2,{t=300,r=3}) lair('blight_beetle',21,63,1,{t=300,r=3}) lair('blight_beetle',31,77,2,{t=300,r=3}) lair('blight_beetle',35,83,1,{t=300,r=3})
  lair('rotten_treant',22,70,1,{t=420,r=2}) lair('rotten_treant',30,84,1,{t=420,r=2}) lair('rotten_treant',18,60,1,{t=420,r=2})
  mark.stag=lair('dark_stag',25,79,1,{t=600,r=1,on='night'})
end
