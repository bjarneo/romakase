-- The places above and inside the cave: large pictures, things that the hero finds, the beds of the wyrms with their trails, and two hunters.
-- places.wyrms.props holds the large pictures, places.wyrms.finds the things to find and places.wyrms.beds the beds.
local floor,min,max,abs,sqrt,sin,cos=math.floor,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos
return function(kit)
  local D,places,floors,things,terrain,at,put,K,T,W,LAND=kit.D,kit.places,kit.floors,kit.things,kit.terrain,kit.at,kit.put,kit.K,kit.T,kit.D.W,kit.D.LAND
  local big=require 'more.wyrms'.big
  local q=places.wyrms
  local function on(l,x,y) return q.level[l][1]+x,q.level[l][2]+y end
  q.props,q.finds={},{}
  -- Put a large picture on the map. Its closed tiles get a thing without a picture, and its open tiles lose what stood there.
  local function stand(name,x,y)
    local b=assert(big[name],name)
    local f=b.foot
    for j=f[2],f[4] do for i=f[1],f[3] do
      local k=at(x+i,y+j)
      assert(things[k]==0 or K[things[k]].name~='chest' and K[things[k]].name~='up' and K[things[k]].name~='down',name..' stands on a '..(things[k]>0 and K[things[k]].name or ''))
      if not (things[k]>0 and K[things[k]].name=='wyrm_gate') then things[k]=0 if not (b.free and b.free(i,j)) then put(x+i,y+j,'wyrm_block') end end
    end end
    q.props[#q.props+1]={s=name,x=x,y=y}
  end
  -- Put a thing on free ground. The nearest free tile counts when the place itself is taken.
  local function set(name,x,y)
    for r=0,3 do for b=-r,r do for a=-r,r do
      if max(abs(a),abs(b))==r and floors[at(x+a,y+b)]>0 and (things[at(x+a,y+b)]==0 or not K[things[at(x+a,y+b)]].use and K[things[at(x+a,y+b)]].name:sub(1,4)~='wall') then put(x+a,y+b,name) return x+a,y+b end
    end end end
    error('No place for '..name)
  end
  local function find(id,l,x,y) local a,b=on(l,x,y) a,b=set(id,a,b) q.finds[#q.finds+1]={id=id,x=a,y=b} end
  local function tidy(l,x0,y0,x1,y1)
    for y=y0,y1 do for x=x0,x1 do local i=at(on(l,x,y)) local th=things[i] if th>0 and not K[th].use and not K[th].name:find'^wall' and not K[th].light then things[i]=0 end end end
  end

  -- The skull in the ice. The gate is its throat.
  do
    local x,y=q.made.row.ex,q.made.row.ey
    kit.late('The Wyrm Stair, skull',x-5,y-5,x+6,y+6)
    for j=-4,5 do for i=-4,5 do local k=at(x+i,y+j) if things[k]>0 and K[things[k]].name~='wyrm_gate' and K[things[k]].name~='shaft' then things[k]=0 end end end
    stand('wyrm_skull',x-2,y-2)
    -- Ribs lead the hero to the mouth.
    for k=0,1 do put(x-2,y+3+k*3,'wyrm_rib_l') put(x+2,y+3+k*3,'wyrm_rib_r') end
    kit.late('The Wyrm Stair, ribs',x-3,y+2,x+3,y+7)
  end
  -- 1. The Cold Door.
  tidy(1,18,40,30,54) tidy(1,17,30,36,39)
  for _,p in ipairs{{19,24,52},{20,25,48},{21,26,45},{23,28,42}} do local x,y=on(1,p[1],p[3]) put(x,y,'wyrm_rib_l') x,y=on(1,p[2],p[3]) put(x,y,'wyrm_rib_r') end
  find('wyrm_sledge',1,8,36)
  for _,p in ipairs{{20,33},{33,33},{17,18},{47,17}} do local x,y=on(1,p[1],p[2]) set('wyrm_stone',x,y) end
  -- 2. The Tunnels.
  find('wyrm_slough',2,8,53)
  for _,p in ipairs{{27,27},{38,28},{27,37}} do local x,y=on(2,p[1],p[2]) set('wyrm_stone',x,y) end
  -- 3. The Black Lake. The bell hangs over the isle.
  tidy(3,27,27,37,35)
  do local x,y=on(3,31,31) stand('wyrm_bell',x,y) q.bell={x=x+1.25,y=y+.7} end
  -- 4. The Bone Field. A giant lies on its back: the skull, the ribs and one hand. The ship stands in the north.
  tidy(4,8,24,24,34) tidy(4,26,17,40,26)
  do
    local x,y=on(4,10,26) stand('giant_ribs_far',x,y) x,y=on(4,10,31) stand('giant_ribs_near',x,y)
    x,y=on(4,19,28) stand('giant_skull',x,y)
    x,y=on(4,25,38) stand('giant_hand',x,y)
    x,y=on(4,29,20) stand('wyrm_ship',x,y) q.ship={x=x+5,y=y+1}
  end
  find('wyrm_captain',4,33,24)
  -- The Gloam Wyrm sleeps south of the hand. Four cold bowls stand around its place.
  q.gloam={on(4,30,45)}
  tidy(4,23,40,38,50)
  for _,p in ipairs{{24,41},{36,41},{24,48},{37,49}} do local x,y=on(4,p[1],p[2]) set('wyrm_bowl',x,y) end
  kit.spawn('gloam_wyrm',q.gloam[1],q.gloam[2],1,{lord=true,t=1800,r=0})
  -- 5. The Ring Hall. Stones with the wyrm of the hall stand on the gallery.
  for _,p in ipairs{{17,28},{47,28},{21,22},{42,22}} do local x,y=on(5,p[1],p[2]) set('wyrm_stone',x,y) end

  -- The beds -----------------------------------------------------------------------------------
  -- A wyrm has three beds. A trail leads from a road to each one, and the rules show the trail of today.
  local rid,road,keep=kit.rid,kit.roadmap,kit.keepout
  local INF=1e9
  local function beds(id,region,ground,soil,near)
    local good={} for _,g in ipairs(ground) do good[T[g]]=true end
    local function soft(x,y) local i=at(x,y) return y<LAND-3 and x>3 and y>3 and x<LAND-3 and good[terrain[i]] and floors[i]==0 and kit.free(x,y) and things[i]==0 end
    -- Only trees and stones stand on the ground of a bed. The wyrm broke them.
    local function bare(x,y)
      local i=at(x,y)
      if not (good[terrain[i]] and floors[i]==0 and keep[i]==0 and kit.build[i]==0) or kit.wetTile(x,y) or kit.steep(x,y) then return false end
      local n=things[i]>0 and K[things[i]]
      return not n or n.use=='chop' or n.use=='mine' or n.use=='pick' or not n.use and not n.name:find'^wall'
    end
    -- The body of a wyrm is wide, so its way needs free tiles on both sides.
    local function pass(x,y)
      local i=at(x,y)
      if rid[i]~=region or not (good[terrain[i]] or road[i]>0 or terrain[i]==T.rock or terrain[i]==T.dirt) or keep[i]>1 then return false end
      return kit.free(x,y) and kit.free(x+1,y) and kit.free(x-1,y) and kit.free(x,y+1) and kit.free(x,y-1)
    end
    -- The price of a way from the closest road, with bends from the noise.
    local dist,prev,buckets,cur={},{},{},0
    local function push(i,d,p) if d<(dist[i] or INF) then dist[i],prev[i]=d,p local k=floor(d) buckets[k]=buckets[k] or {} local l=buckets[k] l[#l+1]=i end end
    for y=near[2]-150,near[2]+150 do for x=near[1]-150,near[1]+150 do if x>4 and y>4 and x<LAND-4 and y<LAND-4 then
      local i=at(x,y)
      if rid[i]==region and road[i]>0 and kit.free(x,y) then
        local far=true
        for _,t in ipairs(places.towns) do if max(abs(x-t.x),abs(y-t.y))<t.r+4 then far=false end end
        if far then push(i,0,-1) end
      end
    end end end
    while cur<220 do
      local l=buckets[cur]
      local j=1
      while l and l[j] do
        local i=l[j] j=j+1
        if floor(dist[i])==cur then
          local x,y=i%W,floor(i/W)
          for s=0,7 do
            local a,b=({1,-1,0,0,1,1,-1,-1})[s+1],({0,0,1,-1,1,-1,1,-1})[s+1]
            if pass(x+a,y+b) then push(at(x+a,y+b),dist[i]+(s>3 and 1.42 or 1.01)*(1+7*max(0,kit.fbm((x+a)/7,(y+b)/7,401+region)-.4)),i) end
          end
        end
      end
      cur=cur+1
    end
    -- Beds lie far from towns, from other places and from each other.
    local list={}
    local function apart(x,y,far)
      for _,t in ipairs(places.towns) do if (t.x-x)^2+(t.y-y)^2<(t.r+20)^2 then return false end end
      for _,l in ipairs{places.sites,places.arches} do for _,s in ipairs(l) do if (s.x-x)^2+(s.y-y)^2<16^2 then return false end end end
      for _,s in ipairs(places.dungeons) do if s.ex and (s.ex-x)^2+(s.ey-y)^2<18^2 then return false end end
      for _,s in ipairs(places.spawns) do if (s.x-x)^2+(s.y-y)^2<((s.lord and 24) or (s.on or s.t>=400) and 9.3 or 0)^2 then return false end end
      for _,s in ipairs(list) do if (s[1]-x)^2+(s[2]-y)^2<far^2 then return false end end
      return true
    end
    for r=6,4,-1 do for _,far in ipairs{44,32,24} do
      while #list<3 do
        local best,bx,by=-1e9
        for i,d in pairs(dist) do
          if d>(r>4 and 52 or 34) and d<170 then
            local x,y=i%W,floor(i/W)
            local score=-abs(d-95)*.4-sqrt((x-near[1])^2+(y-near[2])^2)*.25+kit.hash(x,y,403)*9-i*1e-7
            if score>best and rid[i]==region and keep[i]==0 and apart(x,y,far) then
              local ok=true
              for b=-r,r do for a=-r,r do if a*a+b*b<=r*r and not bare(x+a,y+b) then ok=false end end end
              -- The trail has 15 tiles or more.
              local n,j=0,i while j and j>=0 do n,j=n+1,prev[j] end
              if ok and n>=15 then best,bx,by=score,x,y end
            end
          end
        end
        if not bx then break end
        list[#list+1]={bx,by}
      end
    end end
    assert(#list==3,'The '..id..' has '..#list..' beds.')
    for n,b in ipairs(list) do
      kit.late('the bed of a wyrm, '..id..' '..n,b[1]-9,b[2]-9,b[1]+9,b[2]+9)
      for v=-5,5 do for u=-5,5 do if u*u+v*v<=27 then local i=at(b[1]+u,b[2]+v) if things[i]>0 and D.things[things[i]].solid then things[i]=0 end end end end
      -- Walk back to the road, make the way smooth and take a point for each tile.
      local p,i={},at(b[1],b[2])
      while i and i>=0 do p[#p+1]={i%W+.5,floor(i/W)+.5} i=prev[i] end
      for _=1,5 do for k=2,#p-1 do p[k]={(p[k-1][1]+p[k][1]*2+p[k+1][1])/4,(p[k-1][2]+p[k][2]*2+p[k+1][2])/4} end end
      local trail,lx,ly={},p[1][1],p[1][2]
      for k=1,#p do
        local x,y=p[k][1],p[k][2]
        local d=sqrt((x-lx)^2+(y-ly)^2)
        if d>=1.08 then
          trail[#trail+1]=floor(x*10+.5)/10 trail[#trail+1]=floor(y*10+.5)/10
          lx,ly=x,y
        end
      end
      q.beds[#q.beds+1]={k=id,n=n,x=b[1],y=b[2],soil=soil,trail=trail}
      places.spawns[#places.spawns+1]={k=id,x=b[1],y=b[2],n=1,t=1800,lord=true,r=0,on='wyrm_bed',bed=#q.beds}
      -- Nothing else sleeps beside a wyrm.
      for k=#places.spawns-1,1,-1 do local s=places.spawns[k] if not s.lord and (s.x-b[1])^2+(s.y-b[2])^2<9^2 then table.remove(places.spawns,k) end end
    end
  end
  beds('rime_wyrm',4,{'snow'},'snow',{140,134})
  beds('blind_wyrm',8,{'sand'},'sand',{392,286})
  beds('gloam_wyrm',6,{'blight'},'ash',{100,220})

  -- The hunters ---------------------------------------------------------------------------------
  local function hunter(town,look,name,title)
    for id,t in ipairs(places.towns) do if t.name==town then
      -- He stands on free ground near the middle of the town, away from other people.
      for r=5,t.r-3 do for k=0,31 do
        local a=k*.19635+r
        local x,y=floor(t.x+cos(a)*r),floor(t.y+sin(a)*r)
        local ok=true
        for b=-1,1 do for c=-1,1 do if not kit.free(x+c,y+b) or things[at(x+c,y+b)]>0 or kit.build[at(x+c,y+b)]>0 then ok=false end end end
        for _,p in ipairs(places.people) do if (p.x-x)^2+(p.y-y)^2<16 then ok=false end end
        if ok then kit.person('wyrm_hunter',look,x,y,{town=id,name=name,title=title}) return end
      end end
    end end
    error('No place for the hunter in '..town)
  end
  hunter('Whitepike','wyrm_hunter','Sigga Longspear','who reads the snow')
  hunter('Saltmarket','wyrm_hunter_s','Idris Tamm','who reads the sand')
  q.made=nil
end
