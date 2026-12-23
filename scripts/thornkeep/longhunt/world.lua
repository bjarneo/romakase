-- The places of the long hunt. places.longhunt holds
--   spots[id]    the places of a rare creature, {x,y}. games/thornkeep/more/longhunt/core.lua picks one of them for each day.
--   arenas       scree, hrym and queen: x,y the bed. queen.fires are the four braziers around the pool.
--   shore        the landing places of the thunder ox: x,y on the land and sx,sy in the water.
--   posts[id]    the board beside the bed of a great foe, {x,y}
-- A rare creature takes no ground. It stands on free land, away from towns, roads, lords and other places, and the hero can walk to it.
local floor,min,max,abs,sqrt,sin,cos,pi=math.floor,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.pi
return function(kit)
  local D,places,at,put,things,terrain,rid,region,keepout,floors,build,T=kit.D,kit.places,kit.at,kit.put,kit.things,kit.terrain,kit.rid,kit.region,kit.keepout,kit.floors,kit.build,kit.T
  local W,LAND=D.W,D.LAND
  local Q={spots={},arenas={},shore={},posts={}}
  places.longhunt=Q
  local solid=D.things
  local function stops(x,y) local i=at(x,y) local t=things[i] return kit.wet(i) and floors[i]==0 or build[i]>0 or t>0 and solid[t].solid or kit.steep(x,y) end
  local id={} for i,r in ipairs(places.regions) do id[r.name]=i end

  -- 1. The great foes. A ring of rocks stands around each bed, and the side of the viewer is open.
  local function shut(x,y) local i=at(x,y) return keepout[i]>0 or floors[i]>0 or build[i]>0 or region[i]>100 or kit.roadmap[i]>0 end
  local lords={}
  for _,s in ipairs(places.spawns) do if s.lord and s.y<LAND then lords[#lords+1]=s end end
  -- A high nest has no way for a walker, so the ground of an arena stays far away from it.
  local function clear(x,y,far) for _,t in ipairs(places.towns) do if (t.x-x)^2+(t.y-y)^2<(t.r+far)^2 then return false end end for _,s in ipairs(lords) do if (s.x-x)^2+(s.y-y)^2<26^2 then return false end end for _,q in ipairs(places.wings and places.wings.nests or {}) do if (q.x-x)^2+(q.y-y)^2<30^2 then return false end end return true end
  -- The free round place that is closest to x,y. wet tells how many wet tiles it can have.
  local function room(x,y,r,land,wet)
    for q=0,60 do for b=y-q,y+q do for a=x-q,x+q do if max(abs(a-x),abs(b-y))==q and kit.inside(a-r-14,b-r-14) and kit.inside(a+r+14,b+r+14) and b+r+16<LAND and clear(a,b,26) then
      local ok,n=true,0
      for j=-r-1,r+1 do if not ok then break end for i=-r-1,r+1 do if i*i+j*j<=(r+1)^2 then
        local k=at(a+i,b+j)
        if shut(a+i,b+j) or rid[k]~=land and rid[k]~=0 then ok=false break end
        if kit.wet(k) then n=n+1 if n>wet then ok=false break end end
      end end end
      if ok then return a,b end
    end end end end
    error('No room for a great foe near '..x..','..y,0)
  end
  local function ring(x,y,r,list)
    for i=0,47 do
      local a=i*pi/24
      if cos(a)*.7+sin(a)*.7<.35 then
        local l=r-1+(kit.fbm(i*.7,x*.1,83)-.5)*2.4
        local u,v=floor(x+cos(a)*l+.5),floor(y+sin(a)*l+.5)
        if things[at(u,v)]==0 then put(u,v,list[i%#list+1]) end
      end
    end
  end
  local function inner(x,y,l) for _,q in ipairs(l) do if things[at(x+q[1],y+q[2])]==0 then put(x+q[1],y+q[2],q[3]) end end end
  local function bed(name,x,y,o) Q.arenas[name]={x=x+.5,y=y+.5,fires=o} end
  do
    local x,y=room(300,62,12,id['Copper Pass'],0)
    kit.field(x,y,12,{soft=9,name='The bed of Old Scree',ground='rock',force=false})
    ring(x,y,12,{'boulder','stoneheap','boulder','boulder','copper_rock'})
    inner(x,y,{{-8,3,'stoneheap'},{4,-8,'boulder'},{9,3,'bones'},{-4,9,'bones'}})
    kit.spawn('old_scree',x,y,1,{lord=true,t=900,r=0})
    bed('scree',x,y) Q.posts.old_scree={x+7,y+7}
    kit.path(x+9,y+9,{name='The way to Old Scree'})
  end
  do
    local x,y=room(95,120,12,id.Frostmark,0)
    kit.field(x,y,12,{soft=9,name='The ice of Hrym',ground='snow',force=false})
    -- The middle is the ice of a small lake.
    for b=-8,8 do for a=-8,8 do local d=sqrt(a*a+b*b)+(kit.fbm((x+a)/3,(y+b)/3,84)-.5)*3 if d<7.4 then terrain[at(x+a,y+b)]=T.ice end end end
    ring(x,y,12,{'icespike','snowrock','icespike','snowrock','icespike'})
    inner(x,y,{{-9,2,'icespike'},{3,-9,'icespike'},{9,2,'bones'},{-3,10,'frostfern'},{8,7,'frostfern'}})
    kit.spawn('hrym',x,y,1,{lord=true,t=900,r=0})
    bed('hrym',x,y) Q.posts.hrym={x+7,y+7}
    kit.path(x+9,y+9,{name='The way to Hrym'})
  end
  do
    local x,y=room(196,420,12,id['Night Fen'],60)
    kit.field(x,y,12,{soft=9,name='The pool of the Drowned Queen',ground='mud',force=false})
    -- Her pool lies behind her, so that it does not cut the place in two.
    for b=-9,0 do for a=-9,0 do local d=sqrt((a+5)^2+(b+5)^2)+(kit.fbm((x+a)/2.6,(y+b)/2.6,85)-.5)*1.6 if d<3.4 then local i=at(x+a,y+b) terrain[i],things[i]=T.murk,0 end end end
    ring(x,y,12,{'deadtree','boulder','deadtree','stump'})
    local fires={}
    for i,q in ipairs{{-7,1},{1,-7},{7,0},{0,7}} do local u,v=x+q[1],y+q[2] things[at(u,v)]=0 put(u,v,'brazier_out') fires[i]={u,v} end
    inner(x,y,{{-9,4,'bones'},{5,-9,'bones'},{9,5,'tallgrass'},{-5,9,'tallgrass'}})
    kit.spawn('drowned_queen',x,y,1,{lord=true,t=900,r=0,on='longhunt_queen'})
    bed('queen',x,y,fires) Q.posts.drowned_queen={x+7,y+7}
    kit.path(x+9,y+9,{name='The way to the Drowned Queen'})
  end
  kit.settle(0,0,W-1,LAND-1)

  -- 2. The ground that the hero can reach on foot: the largest connected land of each region.
  local mark,sizes={},{}
  local n=0
  local step={1,-1,W,-W}
  local open=function(i) local x,y=i%W,floor(i/W) return y>2 and y<LAND-3 and x>2 and x<W-3 and not stops(x,y) end
  local free={}
  for y=3,LAND-4 do for x=3,W-4 do local i=at(x,y) if rid[i]>0 and open(i) then free[i]=true end end end
  for y=3,LAND-4 do for x=3,W-4 do local first=at(x,y) if free[first] and not mark[first] then
    n=n+1
    local l,k={first},1
    mark[first]=n
    while l[k] do local i=l[k] k=k+1 for _,s in ipairs(step) do local j=i+s if free[j] and not mark[j] then mark[j]=n l[#l+1]=j end end end
    sizes[n]=#l
  end end end

  -- 3. The rare creatures.
  local function near(x,y,r,what) for b=-r,r do for a=-r,r do local i=at(x+a,y+b) if terrain[i]==T[what] and floors[i]==0 then return true end end end return false end
  local rares={
    {'old_bramble','Briar Vale',34},{'slagtooth','Copper Pass',26},{'mother_murk','Night Fen',26,'murk'},{'hoarback','Frostmark',26},{'old_soot','Ash Wall',26},{'greywhisker','Elder Weald',28},{'glasstail','Amber Reach',26},
    {'old_skrik','Gull Shore',26,'water'},{'aska_red','Sunder Isle',20},{'lampwing','Lantern Isles',16,'water'},{'pearlback','Pearl Cay',14,'water'},{'thornhorn','Alvey',3,nil,.45,'The West Wood',13}}
  local taken={}
  for _,q in ipairs(places.sites) do taken[#taken+1]={q.x,q.y,13} end
  for _,q in ipairs(places.arches) do taken[#taken+1]={q.x,q.y,13} end
  for _,q in ipairs(places.dungeons) do taken[#taken+1]={q.ex,q.ey,15} end
  for _,q in ipairs(places.digs) do taken[#taken+1]={q[1],q[2],5} end
  for _,q in ipairs(places.people) do if q.y<LAND then taken[#taken+1]={q.x,q.y,13} end end
  for _,q in ipairs(places.spawns) do if q.y<LAND and (q.lord or q.on) then taken[#taken+1]={q.x,q.y,q.lord and 26 or 14} end end
  for _,q in ipairs(places.wings and places.wings.nests or {}) do taken[#taken+1]={q.x,q.y,10} end
  for _,q in ipairs(rares) do
    -- The isle of the elves is small and full, so the other places can be closer there, and its west wood counts too.
    local land,wood,tight=assert(id[q[2]],q[2]),q[6] and id[q[6]],q[5] or 1
    local l,big={},{}
    for y=6,LAND-7 do for x=6,W-7 do local i=at(x,y) if (rid[i]==land or rid[i]==wood) and mark[i] then big[mark[i]]=(big[mark[i]] or 0)+1 end end end
    local home,most for k,v in pairs(big) do if not most or v>most or v==most and k<home then home,most=k,v end end
    for y=6,LAND-7 do for x=6,W-7 do
      local i=at(x,y)
      if (rid[i]==land or rid[i]==wood) and mark[i]==home and (x*7+y*3)%5==0 then
        local ok=true
        for _,t in ipairs(places.towns) do if (t.x-x)^2+(t.y-y)^2<(t.r+q[3])^2 then ok=false break end end
        if ok then for _,t in ipairs(taken) do if (t[1]-x)^2+(t[2]-y)^2<(t[3]*tight)^2 then ok=false break end end end
        if ok then
          local bad=0
          for b=-5,5 do if not ok then break end for a=-5,5 do local d=a*a+b*b if d<=(q[7] or 26) then
            local j=at(x+a,y+b)
            if keepout[j]>0 or floors[j]>0 or build[j]>0 or kit.roadmap[j]>0 then ok=false break end
            if stops(x+a,y+b) then bad=bad+1 if d<=5 then ok=false break end end
          end end end
          if ok and bad<=9 then l[#l+1]={x,y,bad+(q[4] and not near(x,y,7,q[4]) and 40 or 0)} end
        end
      end
    end end
    assert(#l>=3,'Only '..#l..' places for '..q[1])
    -- The first place has the most room. Each next one is as far from the others as the region allows.
    table.sort(l,function(a,b) if a[3]~=b[3] then return a[3]<b[3] end if a[2]~=b[2] then return a[2]<b[2] end return a[1]<b[1] end)
    local spots={{l[1][1],l[1][2]}}
    for _=2,4 do
      local best,far
      for _,c in ipairs(l) do
        local d=1e9
        for _,s in ipairs(spots) do d=min(d,sqrt((s[1]-c[1])^2+(s[2]-c[2])^2)) end
        d=min(d,70)-c[3]*1.2
        if d>10 and (not far or d>far) then best,far=c,d end
      end
      if best then spots[#spots+1]={best[1],best[2]} end
    end
    assert(#spots>=3,'Only '..#spots..' places for '..q[1])
    Q.spots[q[1]]=spots
    for _,s in ipairs(spots) do kit.spawn(q[1],s[1],s[2],1,{t=300,r=0,on='longhunt'}) taken[#taken+1]={s[1],s[2],14} end
  end

  -- 4. The storm coast. The ox needs deep water in front of a wide beach.
  do
    local l={}
    for y=8,LAND-9 do for x=8,W-9 do
      local i=at(x,y)
      if rid[i]==id['Gull Shore'] and mark[i] and (sizes[mark[i]] or 0)>900 and keepout[i]==0 and not stops(x,y) then
        local ok=true
        for _,t in ipairs(places.towns) do if (t.x-x)^2+(t.y-y)^2<(t.r+14)^2 then ok=false break end end
        if ok then for _,t in ipairs(taken) do if (t[1]-x)^2+(t[2]-y)^2<t[3]^2 then ok=false break end end end
        if ok then
          local bad=0
          for b=-4,4 do for a=-4,4 do if a*a+b*b<=16 and (stops(x+a,y+b) or keepout[at(x+a,y+b)]>0) then bad=bad+1 end end end
          if bad<=8 then
            for k=0,7 do
              local dx,dy=cos(k*pi/4),sin(k*pi/4)
              local wet=true
              for r=6,11 do local j=at(floor(x+dx*r+.5),floor(y+dy*r+.5)) if terrain[j]~=T.water or floors[j]>0 then wet=false break end end
              if wet then l[#l+1]={x=x+.5,y=y+.5,sx=floor(x+dx*10+.5)+.5,sy=floor(y+dy*10+.5)+.5,bad=bad} break end
            end
          end
        end
      end
    end end
    assert(#l>0,'No beach for the thunder ox')
    table.sort(l,function(a,b) if a.bad~=b.bad then return a.bad<b.bad end if a.y~=b.y then return a.y<b.y end return a.x<b.x end)
    for _,c in ipairs(l) do
      local ok=#Q.shore<6
      for _,s in ipairs(Q.shore) do if (s.x-c.x)^2+(s.y-c.y)^2<26^2 then ok=false end end
      if ok then Q.shore[#Q.shore+1]={x=c.x,y=c.y,sx=c.sx,sy=c.sy} end
    end
    local s=Q.shore[1]
    Q.posts.thunder_ox={floor(s.x)+2,floor(s.y)}
    for _,o in ipairs{{2,0},{0,2},{-2,0},{0,-2},{2,2},{-2,-2},{3,0},{0,3}} do if not stops(floor(s.x)+o[1],floor(s.y)+o[2]) then Q.posts.thunder_ox={floor(s.x)+o[1],floor(s.y)+o[2]} break end end
  end
end
