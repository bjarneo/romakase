-- The Gold Road below Copper Pass, and Redgate Isle in the free sea. Coordinates are tiles.
local floor,min,max,abs,sqrt,cos,sin,pi=math.floor,math.min,math.max,math.abs,math.sqrt,math.cos,math.sin,math.pi
local ROCK,GROUND,POOL=0,1,2
return function(kit)
  local D,T,F,K,places=kit.D,kit.T,kit.F,kit.K,kit.places
  local W=D.W
  local at,rnd,hash,fbm,put,wet=kit.at,kit.rnd,kit.hash,kit.fbm,kit.put,kit.wet
  local hf,terrain,floors,things,keepout,region,rid,build=kit.hf,kit.terrain,kit.floors,kit.things,kit.keepout,kit.region,kit.rid,kit.build
  local B=require('more.hoard').big
  local P={props={},finds={},sun={}}
  places.hoard=P

  -- Tools ---------------------------------------------------------------------------
  -- Put a large picture with its anchor on the tile x,y. The tiles of its foot are closed, apart from its passage.
  local function prop(name,x,y,o)
    o=o or {}
    local b=B[name] or error('No large picture has the name '..name)
    local f=b.foot
    local base=o.h or hf[at(x,y)]
    if o.level~=false then for v=y+f[2],y+f[4]+1 do for u=x+f[1],x+f[3]+1 do hf[at(u,v)]=base end end end
    if not b.flat then for v=f[2],f[4] do for u=f[1],f[3] do
      local i=at(x+u,y+v)
      local open=b.free and b.free(u,v)
      things[i],keepout[i]=0,open and 1 or 2
      if not open then put(x+u,y+v,'blocker') end
    end end end
    P.props[#P.props+1]={s=name,x=x,y=y,id=o.id}
    kit.settle(x+f[1]-1,y+f[2]-1,x+f[3]+2,y+f[4]+2)
    return P.props[#P.props]
  end
  -- Put things at places relative to x,y: {dx,dy,name,...}.
  local function set(x,y,l) for i=1,#l,3 do put(x+l[i],y+l[i+1],l[i+2]) keepout[at(x+l[i],y+l[i+1])]=2 end end
  local function find(key,x,y,o) local q=o or {} q.key,q.x,q.y=key,x,y P.finds[#P.finds+1]=q return q end
  -- The mouth of a cave at the foot of a wall of rock. It opens to the south, and the hero arrives 3 tiles before it.
  local function mouth(name,x,y,o)
    local h=kit.field(x,y+2,4,{name=name,ground=o.ground,soft=o.soft or 6,height=o.h,force=o.force})
    for v=y-7,y-2 do for u=x-7,x+6 do
      local i=at(u,v)
      if keepout[i]<2 then
        hf[i]=max(hf[i],h+o.rock*(v<y-3 and 1 or .86)*(1-max(0,abs(u-x)-4)*.13)+(fbm(u/3,v/3,1501)-.5)*5) terrain[i]=T.rock things[i]=0 keepout[i]=1
      end
    end end
    kit.settle(x-8,y-8,x+8,y+1)
    put(x,y,'cavemouth') keepout[at(x,y)]=2
    return h
  end

  -- The Gold Road -------------------------------------------------------------------
  -- The hall of the rails. Two banks lie beside a gorge, and the rails run around it. Carts jump a broken bridge to a ledge in the north-east.
  local function rails(b)
    b.area(26.5,32.5,3.5,20.5) b.area(37.5,32.5,3.5,20.5)
    b.area(32,16,9,4) b.area(32,49,9,4)
    b.area(32,32.5,2,12.5,POOL)
    b.area(19.5,32.5,5,5.5,GROUND,true) b.area(43.5,31.5,4.5,5.5,GROUND,true)
    b.room(17,14,4,4,'side') b.way({{17,14.5},{25,14.5}},3)
    b.room(17,50,4,4,'camp') b.way({{17,49.5},{25,49.5}},3)
    b.room(47,51,4,4,'side') b.way({{47,50.5},{39,50.5}},3)
    b.room(45,17,5,4,'camp') b.way({{44,16.5},{38,16.5}},5)
    -- The far ledge. A way joins it to the hall, and the builder closes that way below.
    b.area(52,16,3,3,POOL)
    b.room(57,16.5,3.5,3.5,'side') b.way({{57,17},{57,33},{47,33}},3)
    b.up,b.look={17,33},{29,31}
    b.guard,b.down={37,31},{42,31}
    for _,y in ipairs{22,28,38,44} do b.cover[#b.cover+1]={24,y} b.cover[#b.cover+1]={40,y} end
    b.far,b.turn=16,false
  end
  -- The hall of the hoard. Water parts it from the first room. The great wyrm crawls from its bed in the east to this water.
  local function hall(b)
    b.area(40.5,32,14.5,11)
    b.area(23.5,32,2.5,7,POOL)
    b.area(15.5,32,5.5,6.5,GROUND,true)
    b.up,b.look={12,32},{20,30}
    b.boss,b.guard={27,30},{27,30}
    b.hall={41,33,11}
    for _,s in ipairs{-1,1} do
      local y=32+s*20
      b.room(35,y,6,4.5,'camp') b.room(53,y,4.6,4.2,'side')
      b.way({{14,32+s*3},{14,y-s},{35,y}},4)
      b.way({{35,y},{42,y},{42,32+s*8}},4)
      b.way({{42,y},{53,y}},3)
    end
    b.area(59,32,2.6,4.4,GROUND,true) b.way({{53,32},{59,32}},3)
    b.vault={59,32}
    for _,p in ipairs{{31,24},{38,24},{45,24},{31,40},{38,40},{45,40}} do b.cover[#b.cover+1]=p end
    b.far,b.turn=40,false
  end
  local door={257,97}
  local h=mouth('The Gold Road',door[1],door[2],{rock=26,soft=9})
  prop('dwarfking',door[1]-6,door[2],{h=h}) prop('dwarffallen',door[1]+3,door[2],{h=h})
  set(door[1],door[2],{-2,1,'brazier',2,1,'brazier',-5,5,'rubble',5,5,'cart',4,6,'rubble',-3,7,'boulder'})
  kit.path(door[1],door[2]+4,{name='The Gold Road, path',ground='cobble',wide=1.4,min=6})
  local cut={floor='delve',wall='delvewall',rim='delvegold',natural=false,pool='gorge',lamp='lamp',cover='pillar',dark={.24,.19,.2},decor={'rubble','crate','barrel','logs','goldheap','boulder'}}
  local function with(o) local q={} for k,v in pairs(cut) do q[k]=v end for k,v in pairs(o) do q[k]=v end return q end
  local road=kit.dungeon{name='The Gold Road',title='The dwarfs of stone cut this road. Something else lives at its end',tier=4,ex=door[1],ey=door[2],door=false,boss='fafnir',bossTime=1800,tune='hoard_road',dark={.24,.19,.2},
    levels={
      {plan='gorge',title='The Broken Gate',look=with{decor={'rubble','rubble','crate','boulder','logs','iron_rock'},dark={.3,.25,.26}},mobs={'stone_dwarf'},guard={'stone_dwarf',2},tier=3},
      {plan=rails,title='The Rail Hall',look=with{decor={'rubble','crate','iron_rock','logs','barrel','iron_rock'}},mobs={'stone_dwarf','stone_dwarf_guard'},guard={'stone_dwarf_guard',2},tier=3},
      {plan='halls',title='The Counting House',look=with{decor={'coffer','goldheap','gold','gold','shelf','crate','coffer'},rare=10,cover='coffer'},mobs={'stone_dwarf_guard','stone_dwarf'},guard={'stone_dwarf_guard',3}},
      {plan=hall,title='The Hoard',look=with{pool='waterpool',decor={'gold','gold','goldheap','gold','bones','rubble','gold','coffer'},rare=7,dark={.26,.21,.16},tune='hoard_bed'},mobs={}}}}
  P.road=road.number

  -- Shafts of sun fall through the roof of the first level.
  do
    local c=road.levels[1]
    -- No shaft falls on the camp, because the two dwarfs there do not want to be stone.
    local function shaft(x,y) if (x-c.up[1])^2+(y-c.up[2])^2<110 then return end for _,q in ipairs(P.sun) do if (q[1]-x)^2+(q[2]-y)^2<49 then return end end P.sun[#P.sun+1]={x+.5,y+.5} end
    for _,r in ipairs(c.rooms) do if r.kind=='camp' and #P.sun<4 then shaft(r.x,r.y) end end
    shaft(c.look[1],c.look[2])
    for _,r in ipairs(c.rooms) do if #P.sun<5 then shaft(r.x,r.y) end end
    -- Orri and Sindra keep a small forge near the stair. No dwarf of the road strikes there.
    local x,y=kit.spot('The Gold Road',1,c.up[1]+2,c.up[2]-1,1)
    kit.person('hoard_elder','stone_dwarf',x,y,{name='Orri Lastlamp',title='who remembers the road',roam=1})
    local u,v=kit.spot('The Gold Road',1,c.up[1]-2,c.up[2]-1,1)
    kit.person('hoard_smith','stone_dwarf_smith',u,v,{name='Sindra Coldtongs',title='the last smith of the road',roam=1})
    P.camp={(x+u)/2+.5,(y+v)/2+.5}
    -- The dwarfs sent away the creatures at the camp.
    for k=#places.spawns,1,-1 do local s=places.spawns[k] if (s.x-c.up[1])^2+(s.y-c.up[2])^2<110 then table.remove(places.spawns,k) end end
  end

  -- The rails of the second level.
  do
    local c=road.levels[2]
    local x0,y0=c.x0,c.y0
    local a,b,n,s=27,36,16,48
    local function lay(x,y,name) local i=at(x0+x,y0+y) floors[i],things[i],keepout[i]=F[name],0,2 end
    for x=a+1,b-1 do lay(x,n,'rail_x') lay(x,s,'rail_x') end
    for y=n+1,s-1 do lay(a,y,'rail_y') lay(b,y,'rail_y') end
    lay(a,n,'rail_es') lay(b,n,'rail_ws') lay(a,s,'rail_en') lay(b,s,'rail_wn')
    for x=b+1,48 do lay(x,n,'rail_x') end for x=55,58 do lay(x,n,'rail_x') end
    P.rails={x0=x0+a+.5,y0=y0+n+.5,x1=x0+b+.5,y1=y0+s+.5}
    -- The siding leaves the loop at its north-east corner, jumps the gap and ends at a stop.
    P.siding={x0=x0+b+.5,x1=x0+57.5,y=y0+n+.5,gap={x0+49,x0+55}}
    prop('railstop',x0+59,y0+n)
    prop('lever',x0+34,y0+19) find('lever',x0+34,y0+19)
    -- A wall closes the way from the ledge. Its bolt is on the side of the ledge.
    local wall={}
    for x=56,58 do
      for y=24,25 do local i=at(x0+x,y0+y) if floors[i]>0 then things[i]=0 put(x0+x,y0+y,'wall_delvewall') keepout[i]=2 wall[#wall+1]=x0+x wall[#wall+1]=y0+y end end
    end
    P.bolt=wall
    find('bolt',x0+57,y0+23)
    for y=y0+12,y0+23 do for x=x0+53,x0+61 do
      local i=at(x,y)
      if things[i]==K.chest then things[i]=0 end
      if floors[i]>0 and things[i]==0 then kit.skip(x,y,'Only a cart comes to the far ledge.') end
    end end
    for k=#places.chests,1,-1 do local q=places.chests[k] local x,y=q.x or q[1],q.y or q[2] if x>=x0+53 and x<=x0+61 and y>=y0+12 and y<=y0+23 then table.remove(places.chests,k) end end
    find('ledge',x0+57,y0+14) put(x0+57,y0+14,'coffer') keepout[at(x0+57,y0+14)]=2
    for _,d in ipairs{{x0+55,y0+14,'coffer'},{x0+59,y0+14,'goldheap'},{x0+59,y0+19,'goldheap'},{x0+55,y0+19,'gold'},{x0+56,y0+13,'gold'},{x0+58,y0+20,'gold'}} do
      local i=at(d[1],d[2]) if floors[i]>0 and things[i]==0 then put(d[1],d[2],d[3]) end
    end
  end

  -- The great scale of the third level. One of its weights lies in a side room.
  do
    local c=road.levels[3]
    local rooms={}
    for _,r in ipairs(c.rooms) do if r.kind=='side' then rooms[#rooms+1]=r end end
    local r,far=rooms[1],rooms[#rooms]
    local function clear(x,y,w,h) for v=y,y+h do for u=x,x+w do local i=at(u,v) if floors[i]==0 or floors[i]==F.dock or things[i]>0 and K[things[i]].name:match'wall' then return false end end end return true end
    -- The scale is 3 tiles wide. It stands where a hero can walk around it.
    local best,sx,sy=1e9
    for y=c.y0+3,c.y0+58 do for x=c.x0+3,c.x0+56 do
      local d=(x-c.x0-32)^2+(y-c.y0-32)^2+hash(x,y,1631)*40
      if d<best and clear(x-2,y-2,6,4) and (x-c.down[1])^2+(y-c.down[2])^2>60 and (x-c.up[1])^2+(y-c.up[2])^2>80 then best,sx,sy=d,x,y end
    end end
    assert(sx,'No room for the great scale.')
    for v=sy-1,sy+1 do for u=sx-1,sx+3 do local i=at(u,v) if K[things[i]] and K[things[i]].name~='chest' then things[i]=0 end end end
    prop('greatscale',sx,sy,{id='scale'}) find('scale',sx+1,sy)
    local x,y=kit.spot('The Gold Road',3,far.x,far.y,1)
    if (x-sx)^2+(y-sy)^2<60 then x,y=kit.spot('The Gold Road',3,r.x,r.y,1) end
    find('weight',x,y) keepout[at(x,y)]=2
  end

  -- The bed, the way to the water and the trench of the fourth level.
  do
    local c=road.levels[4]
    local x0,y0=c.x0,c.y0
    P.den={x0=x0+26,y0=y0+21,x1=x0+54,y1=y0+42}
    P.bed={x0+47.5,y0+32.5} P.water={x0+26.8,y0+32.5}
    P.trench={x=x0+37,y=y0+30,w=2,h=5}
    -- Nothing stands on the way of the wyrm or beside it.
    for y=y0+28,y0+37 do for x=x0+26,x0+50 do local i=at(x,y) if floors[i]>0 then things[i]=0 keepout[i]=2 end end end
    prop('goldpile',x0+49,y0+22)
    prop('pit',P.trench.x,P.trench.y)
    for k=0,46 do
      local a,r=k*2.4,1.6+sqrt(k)*.72
      local x,y=floor(P.bed[1]+cos(a)*r*1.1),floor(P.bed[2]+sin(a)*r)
      local i=at(x,y)
      if floors[i]>0 and things[i]==0 then put(x,y,(r>4.6 and k%4==0 and abs(y-P.bed[2])>2.6 and x>P.bed[1]) and 'goldheap' or 'gold') end
    end
    for _,q in ipairs{{29,22},{33,22},{52,40},{49,41},{30,41},{36,41},{42,22}} do local x,y=x0+q[1],y0+q[2] local i=at(x,y) if things[i]==0 and floors[i]>0 then put(x,y,'goldheap') end end
  end
  -- Dwarfs stand at the door at night. By day they are stone.
  kit.spawn('stone_dwarf',door[1]-3,door[2]+4,2,{r=2,t=300}) kit.spawn('stone_dwarf_guard',door[1]+7,door[2]+8,1,{r=1,t=300})

  -- Redgate Isle --------------------------------------------------------------------
  local NAME='Redgate Isle'
  local inner={9,387,32,410}                   -- The floor of the Quiet Valley.
  local top={22,366}                           -- The mountain.
  -- A ship needs 13 tiles of water between the isle and the old land, and 8 tiles in the south.
  local old={}
  for y=330,434 do for x=0,80 do if not wet(at(x,y)) and (wet(at(x-1,y)) or wet(at(x+1,y)) or wet(at(x,y-1)) or wet(at(x,y+1))) then old[#old+1]={x,y,y<416 and 13 or 8} end end end
  local function strait(x,y)
    local least=99
    for k=1,#old do local q=old[k] least=min(least,sqrt((x-q[1])^2+(y-q[2])^2)-q[3]) end
    return least
  end
  local isle=kit.isle{name=NAME,x=30,y=386,rx=27,ry=32,wild=true,danger=3,ground='forest',mount=0,beach='sand',tune='hoard_isle',
    shape=function(x,y)
      local n=(fbm(x/9,y/9,1641)-.5)*.5
      local a=1.02-sqrt(((x-31)/26)^2+((y-385)/31)^2)+n
      local p,q=abs(x-21)/18.6,abs(y-398)/19
      local b=1.05-(p^5+q^5)^.2+n*.25
      return min(max(a,b),strait(x,y)/5)
    end,
    flora={redpine=5,flowers=1.6,fireflower=3.2,fern=2,bush=1.4,boulder=.6,redcap=.5},density=.2,
    fauna={{'rabbit',2},{'red_crab',2},{'deer',1},{'hawk',1},{'snake',1}}}
  P.isle=isle
  -- Count the steps to the sea.
  local x0,y0,x1,y1=2,345,60,420
  local coast,queue,q={},{},1
  for y=y0,y1 do for x=x0,x1 do local i=at(x,y) if wet(i) then coast[i]=0 queue[#queue+1]=i end end end
  while queue[q] do
    local i=queue[q] q=q+1
    for b=-1,1 do for a=-1,1 do local x,y=i%W+a,floor(i/W)+b local j=at(x,y) if x>=x0 and x<=x1 and y>=y0 and y<=y1 and not coast[j] then coast[j]=coast[i]+1 queue[#queue+1]=j end end end
  end
  local function smooth(u) u=max(0,min(1,u)) return u*u*(3-2*u) end
  -- The corner i also belongs to the tiles above it and to its left, so its distance is the least of the four.
  local function shore(x,y) return min(coast[at(x,y)] or 0,coast[at(x-1,y)] or 0,coast[at(x,y-1)] or 0,coast[at(x-1,y-1)] or 0) end
  for y=y0+1,y1-1 do for x=x0+1,x1-1 do
    local i=at(x,y)
    if rid[i]==isle then
      local d=shore(x,y)
      local m=smooth(1.05-sqrt(((x-top[1])/20)^2+((y-top[2])/17)^2))
      local peak=hf[i]+m*66+(fbm(x/4,y/4,1651)-.5)*24*m
      -- The ring of rock around the valley.
      local out=max(inner[1]-x,x-inner[3]-1,inner[2]-y,y-inner[4]-1)
      local h=min(peak,9+max(0,d-1)*8)
      if out<=0 then h=20
      elseif out<4.4 then h=max(h,42+(fbm(x/3,y/3,1652)-.5)*20)
      elseif out<9 then h=max(h,min(42-(out-4.4)*11,9+max(0,d-1)*9)) end
      hf[i]=max(9,h)
    end
  end end
  for y=y0+1,y1-1 do for x=x0+1,x1-1 do
    local i=at(x,y)
    if rid[i]==isle then
      local a,b,c,d=hf[i],hf[i+1],hf[i+W],hf[i+W+1]
      if max(a,b,c,d)-min(a,b,c,d)>8 then terrain[i]=T.rock
      elseif x>=inner[1] and x<=inner[3] and y>=inner[2] and y<=inner[4] then terrain[i]=T.grass
      elseif hf[i]>44 then terrain[i]=(fbm(x/7,y/7,1653)>.5 and T.rock or T.dry) end
    end
  end end
  kit.settle(x0,y0,x1,y1)

  -- The village of the fishers.
  local vx,vy=44,399
  kit.field(vx,vy,8,{name='Tidewick',ground='grass',height=13,soft=4,force=true})
  -- The mouth of the cave high on the mountain, and the climb to it.
  local mx,my=30,376
  local high=mouth('The Hundred Lamps',mx,my,{rock=30,soft=5,h=46,force=true})
  -- Lay a way with a height for each point: {x,y,h}. half is its half width in tiles.
  local function climb(name,points,half,ground)
    local w=half+3.4
    for y=y0,y1 do for x=x0,x1 do
      local best,h=1e9
      for k=2,#points do
        local p,q=points[k-1],points[k]
        local dx,dy=q[1]-p[1],q[2]-p[2]
        local u=max(0,min(1,((x-p[1])*dx+(y-p[2])*dy)/(dx*dx+dy*dy)))
        local d=sqrt((x-p[1]-dx*u)^2+(y-p[2]-dy*u)^2)
        if d<best then best,h=d,p[3]+(q[3]-p[3])*u end
      end
      local i=at(x,y)
      if best<w and rid[i]==isle and shore(x,y)>1 then
        local u=smooth((best-half-.3)/(w-half-.3))
        hf[i]=h+(hf[i]-h)*u
      end
      -- The middle of the tile decides about its ground.
      local c=1e9
      for k=2,#points do
        local p,q=points[k-1],points[k]
        local dx,dy=q[1]-p[1],q[2]-p[2]
        local u=max(0,min(1,((x+.5-p[1])*dx+(y+.5-p[2])*dy)/(dx*dx+dy*dy)))
        c=min(c,sqrt((x+.5-p[1]-dx*u)^2+(y+.5-p[2]-dy*u)^2))
      end
      if c<half and rid[i]==isle and not wet(i) and keepout[i]<2 then terrain[i]=T[ground] things[i]=0 keepout[i]=1 end
    end end
    kit.late(name,x0,y0,x1,y1)
  end
  local way={{44,399,13},{44,391,15},{44,378,32},{37,378,45},{31,379,46}}
  climb('The Lamp Climb',way,1.35,'cobble')
  climb('The path to the valley',{{38,400,13},{36,399,18},{33,399,20}},1.9,'dirt')
  P.climb=way
  -- Seven gates of red wood stand over the climb. They have no sign and no writing.
  P.gates={}
  local function gate(name,x,y) prop(name,x,y) local along=name=='redgate_x' P.gates[#P.gates+1]=along and {x+.5,y+2} or {x+2,y+.5} end
  gate('redgate_y',42,390) gate('redgate_y',42,387) gate('redgate_y',42,384) gate('redgate_y',42,381) gate('redgate_x',41,376) gate('redgate_x',38,376) gate('redgate_x',35,376)

  local function house(x,y,w,h,o)
    local b=kit.building(x,y,w,h,{wall='log',roof='thatch',floor='planks',side=o.side,kind=o.kind})
    kit.late('Tidewick',x-2,y-2,x+w+2,y+h+2)
    for k,t in ipairs(o.back or {}) do if t~='' and k<=w-2 then put(x+k,y+1,t) end end
    for _,t in ipairs(o.set or {}) do put(x+t[1],y+t[2],t[3]) end
    return b
  end
  local a=house(37,393,6,5,{side='y',back={'bed','','hearth','shelf'}})
  local b=house(47,394,6,5,{side='y',back={'bed','bed','','hearth'},set={{4,3,'table'}}})
  local c=house(38,402,6,5,{side='x',back={'shelf','netrack','','bed'}})
  -- The shrine at the foot of the climb is a small house of plain wood with a lamp.
  prop('shrine',40,389) prop('bellpost',47,401) prop('dryboat',45,405)
  P.bell={47.5,401.5} P.square={44.5,400.5}
  set(vx,vy,{-1,3,'netrack',5,1,'netrack',6,4,'netrack',-1,7,'barrel',7,-1,'barrel',1,-3,'lamp',6,6,'lamp',-6,2,'crate',2,3,'campfire'})
  kit.pier(50,404,{name='Tidewick Pier',path=false,ground='dirt',seller={name='Dorn Halyard',look='sailor'}})
  -- The pier belongs to the isle, so its name, its tune and its weather do not change on the boards.
  for y=396,416 do for x=47,57 do local i=at(x,y) if floors[i]==F.dock or not wet(i) then rid[i],region[i]=isle,isle end end end
  kit.person('hoard_head','farmer',42,392,{name='Mother Osa',title='who keeps the lamp of Tidewick',roam=3})
  kit.person('hoard_child','weaver',45,402,{name='Pip Halyard',title='who can count to three',roam=4})
  kit.person('hoard_old','keeper',a.ox,a.oy+1,{name='Renn Gull',title='who fished here for sixty years',roam=2})
  kit.person('hoard_nets','weaver',c.ox+1,c.oy,{name='Tamsa Weir',title='the net maker',roam=1})
  -- The arch stands south of the village. The builder of arches wants more room than the village has, and it would take the closed valley.
  do
    local x,y=43,409
    local z=hf[at(x,y)]
    for v=y-3,y+4 do for u=x-3,x+4 do local i=at(u,v) if not wet(i) and shore(u,v)>0 and build[i]==0 then local d=max(abs(u-x-.5),abs(v-y-.5)) hf[i]=d<2.6 and z or hf[i]+(z-hf[i])*.6 end end end
    for v=y-2,y+2 do for u=x-2,x+2 do local i=at(u,v) if not wet(i) and build[i]==0 and floors[i]==0 then things[i]=0 keepout[i]=1 if (u-x)^2+(v-y)^2<7 then terrain[i]=T.cobble end end end end
    put(x,y,'arch') keepout[at(x,y)]=2
    places.arches[#places.arches+1]={name='Redgate Arch',x=x,y=y}
    kit.settle(x-4,y-4,x+5,y+5) kit.late('Redgate Arch',x-4,y-4,x+5,y+5)
  end
  P.home={b.ox,b.oy}

  -- The Quiet Valley: a flat floor of 24 by 24 tiles behind a gate with eight knots. A later part of the game uses it.
  do
    for y=inner[2],inner[4]+1 do for x=inner[1],inner[3]+1 do hf[at(x,y)]=20 end end
    for y=397,401 do for x=33,37 do hf[at(x,y)]=20 end end
    for y=397,400 do for x=33,37 do local i=at(x,y) terrain[i],things[i],keepout[i]=T.dirt,0,2 end end
    for y=inner[2],inner[4] do for x=inner[1],inner[3] do local i=at(x,y) terrain[i]=fbm(x/5,y/5,1661)>.56 and T.dry or T.grass keepout[i],things[i]=2,0 end end
    -- The rock stands close at both sides of the gate, so the gate is the only way.
    for x=34,36 do hf[at(x,396)]=max(hf[at(x,396)],44) hf[at(x,402)]=max(hf[at(x,402)],44) for _,y in ipairs{396,401} do local i=at(x,y) if x<36 then terrain[i],things[i],keepout[i]=T.rock,0,2 end end end
    prop('valegate',35,397,{id='valegate'}) find('valegate',36,399)
    local tubs={}
    for k=0,7 do
      local t=k*pi/4+pi/8
      local x,y=floor(20.5+cos(t)*7.4+.5),floor(398.5+sin(t)*6.4+.5)
      put(x,y,'tub') tubs[#tubs+1]={x,y}
    end
    for _,p in ipairs{{10,388},{14,387},{31,388},{27,387},{10,409},{31,409},{13,410},{9,393},{9,404},{23,387}} do put(p[1],p[2],hash(p[1],p[2],3)>.4 and 'redpine' or 'boulder') end
    for _,p in ipairs{{12,391},{18,390},{28,392},{25,408},{14,406},{29,404},{20,399},{11,399}} do put(p[1],p[2],'fireflower') end
    places.eight_valley={x0=inner[1],y0=inner[2],x1=inner[3],y1=inner[4],barrels=tubs,gate={35,397,35,400},cx=20.5,cy=398.5}
    kit.late('eight_valley',inner[1]-5,inner[2]-5,inner[3]+6,inner[4]+5)
    kit.settle(inner[1]-5,inner[2]-5,inner[3]+6,inner[4]+5)
  end

  -- The cave on the mountain.
  local stone={ground='rock',wall='cavewall',rim='flag',natural=true,cliff='rock',pool='gorge',lamp=false,dark={.13,.13,.2}}
  if places.regions and T.greyrock then stone.ground,stone.cliff='greyrock','greyrock' end
  local function rock(o) local q={} for k,v in pairs(stone) do q[k]=v end for k,v in pairs(o) do q[k]=v end return q end
  local cave=kit.dungeon{name='The Hundred Lamps',title='Two rows of small lights come down this mountain at night',tier=4,ex=mx,ey=my,door=false,boss='omukade',bossTime=1800,tune='hoard_lamps',dark={.13,.13,.2},
    levels={
      {plan='gorge',title='The First Ledge',look=rock{decor={'stalagmite','shedskin','bones','boulder','fern'},rare=11},mobs={'spider','bat','scorpion'},guard={'widow',1},tier=3},
      {plan='warren',title='The Shed Halls',look=rock{decor={'shedskin','stalagmite','shedskin','bones','web','boulder'},features={'web'},rare=9},mobs={'scorpion','spider','bat'},guard={'scorpion',3}},
      {plan='arena',title='The Pillar Lake',look=rock{pool='water',decor={'shedskin','stalagmite','bones','shedskin'},rare=12},mobs={'spider','scorpion'}}}}
  P.lamps=cave.number
  -- People put lamps of paper on the first ledge. In the next halls the lamps are torn, and after that only her lights shine.
  for l=1,2 do
    local rooms=cave.levels[l].rooms
    for k,r in ipairs(rooms) do for n=1,l==1 and 2 or 1 do
      local x,y=kit.spot('The Hundred Lamps',l,floor(r.x)+(n==1 and 2 or -2),floor(r.y)+(n==1 and -1 or 2),0)
      put(x,y,l==1 and 'vowlamp' or 'tornlamp') keepout[at(x,y)]=2
    end end
    if l==1 then for _,q in ipairs{cave.levels[1].up,cave.levels[1].down} do local x,y=kit.spot('The Hundred Lamps',1,q[1]+2,q[2]+1,0) put(x,y,'vowlamp') keepout[at(x,y)]=2 end end
    -- A row of lamps follows the edge of the ledges and shows the way. Each one leaves three free tiles beside it.
    local c=cave.levels[l]
    local free,set={},{}
    local queue,q={{places.dungeons[cave.number].levels[l].ux,places.dungeons[cave.number].levels[l].uy+1}},1
    while queue[q] do
      local x,y=queue[q][1],queue[q][2] q=q+1
      for _,d in ipairs{{1,0},{-1,0},{0,1},{0,-1}} do
        local u,v=x+d[1],y+d[2] local i=at(u,v)
        if not free[i] and u>c.x0+1 and u<c.x0+62 and v>c.y0+1 and v<c.y0+62 and kit.free(u,v) then free[i]=true queue[#queue+1]={u,v} end
      end
    end
    for y=c.y0+2,c.y0+61 do for x=c.x0+2,c.x0+61 do local n=things[at(x,y)] if n==K.vowlamp.id or n==K.tornlamp.id then set[#set+1]={x,y} end end end
    for y=c.y0+2,c.y0+61 do for x=c.x0+2,c.x0+61 do
      local i=at(x,y)
      if free[i] and things[i]==0 and keepout[i]<2 then
        local edge,near=0,false
        for b=-1,1 do for a=-1,1 do if not free[at(x+a,y+b)] then edge=edge+1 end end end
        for _,p in ipairs(set) do if (p[1]-x)^2+(p[2]-y)^2<(l==1 and 24 or 90) then near=true break end end
        if edge==3 and not near then set[#set+1]={x,y} put(x,y,l==1 and 'vowlamp' or 'tornlamp') keepout[i]=2 end
      end
    end end
  end
  -- She sleeps in the cave only while she does not walk down to the village.
  for _,s in ipairs(places.spawns) do if s.k=='omukade' then s.on='hoard_den' end end
  do
    local c=cave.levels[3]
    P.pillars={}
    -- Six old pillars stand around the middle of the hall. Her body needs a free ring around each one.
    local hx,hy=c.hall[1],c.hall[2]
    for k=0,11 do
      local t=k*pi/6+pi/12
      for r=7,4.5,-.5 do
        local x,y=floor(hx+cos(t)*r+.5),floor(hy+sin(t)*r+.5)
        local ok=#P.pillars<6 and (x-c.boss[1])^2+(y-c.boss[2])^2>12
        for _,p in ipairs(P.pillars) do if (p[1]-x-.5)^2+(p[2]-y-.5)^2<25 then ok=false end end
        for v=y-2,y+2 do for u=x-2,x+2 do local i=at(u,v) if (u-x)^2+(v-y)^2<7 and (wet(i) or kit.steep(u,v) or things[i]>0 and K[things[i]].name:match'wall' or terrain[i]==0) then ok=false end end end
        if ok then
          for v=y-2,y+2 do for u=x-2,x+2 do local i=at(u,v) if things[i]>0 and K[things[i]].name~='chest' then things[i]=0 end keepout[i]=2 end end
          put(x,y,'oldpillar') P.pillars[#P.pillars+1]={x+.5,y+.5}
          break
        end
      end
    end
    assert(#P.pillars>=4,'The Pillar Lake has only '..#P.pillars..' pillars.')
    P.nest={c.boss[1]+.5,c.boss[2]+.5}
  end

  -- Things to find on the isle. No person tells about them.
  -- A cove in the cliffs of the south. The rock stands behind it, so a crew sees the sand from the water. Only a boat comes there.
  do
    local best,cx,cy=1e9
    for x=12,27 do for y=412,419 do if rid[at(x,y)]==isle and coast[at(x,y)]==1 and wet(at(x,y+1)) then local d=abs(x-19) if d<best then best,cx,cy=d,x,y end end end end
    assert(cx,'No cove.')
    local function sand(x,y) return ((x-cx-.5)/3.4)^2+((y-cy-.6)/2.9)^2<1 end
    for y=cy-3,cy+2 do for x=cx-4,cx+5 do local i=at(x,y) if rid[i]==isle and sand(x,y) then hf[i]=min(hf[i],shore(x,y)>1 and 11 or 9) end end end
    for y=cy-3,cy+1 do for x=cx-4,cx+4 do local i=at(x,y)
      if rid[i]==isle and not wet(i) then
        if sand(x+.5,y+.5) then things[i],keepout[i],terrain[i]=0,2,T.sand elseif kit.steep(x,y) then things[i],terrain[i]=0,T.rock end
      end
    end end
    kit.settle(cx-6,cy-6,cx+7,cy+4)
    put(cx-1,cy-1,'coffer') find('cove',cx-1,cy-1) put(cx+2,cy-1,'bones') put(cx+1,cy-2,'shedskin')
    kit.skip(cx-1,cy-1,'Only a boat comes to the cove.')
  end
  -- A stone that answers a knock. It stands in the wood of the north-west, where the ground in front of it is not higher than its foot.
  do
    local best,x,y=1e9
    for v=358,380 do for u=9,34 do
      local low,high,front,wood,free=1e9,-1e9,-1e9,0,true
      for b=-3,6 do for a=-3,6 do local i=at(u+a,v+b)
        if rid[i]~=isle or wet(i) then free=false end
        if a>=-2 and a<=3 and b>=-2 and b<=3 then low,high=min(low,hf[i]),max(high,hf[i]) if keepout[i]>0 then free=false end elseif a+b>3 then front=max(front,hf[i]) end
        if terrain[i]==T.forest then wood=wood+1 end
      end end
      local d=(high-low)+max(0,front-low-3)*2+max(0,40-wood)*.2
      if free and d<best then best,x,y=d,u,v end
    end end
    assert(x,'No place for the answering stone.')
    kit.field(x,y,2,{name='The answering stone',ground='forest',soft=3,force=true})
    prop('knockstone',x,y) find('knock',x,y+1)
    set(x,y,{-2,-1,'redpine',2,-2,'redpine',-1,-3,'redpine',-2,2,'fireflower',2,1,'fern'})
    -- No tree grows in front of the stone, and trees stand behind it and at its sides.
    for v=y-1,y+6 do for u=x-1,x+6 do local i=at(u,v) if keepout[i]<2 and not wet(i) then keepout[i],things[i]=1,0 end end end
    for k=0,9 do local u,v=x+({-4,-3,5,4,-5,1,6,-3,3,-5})[k+1],y+({1,-4,-3,-4,-2,-5,-2,3,-6,4})[k+1] local i=at(u,v) if rid[i]==isle and keepout[i]==0 and not wet(i) then put(u,v,'redpine') keepout[i]=2 end end
  end
  -- A pool of the tide on the east beach, where a lamp of paper lands at night.
  do
    local best,px,py=1e9
    for y=364,384 do for x=44,57 do local i=at(x,y) if rid[i]==isle and coast[i]==2 and things[i]==0 and keepout[i]==0 then local d=abs(y-371) if d<best then best,px,py=d,x,y end end end end
    assert(px,'No beach.')
    find('paperlamp',px,py) keepout[at(px,py)]=2
    for y=py-1,py+1 do for x=px-1,px+2 do local i=at(x,y) if rid[i]==isle and not wet(i) and not kit.steep(x,y) then terrain[i]=T.sand things[i]=0 end end end
  end
  -- Crabs live on the beaches.
  local n=0
  for y=352,418,5 do for x=4,57,4 do local i=at(x,y) if rid[i]==isle and coast[i] and coast[i]>=1 and coast[i]<=2 and not kit.steep(x,y) and keepout[i]==0 and n<9 then kit.spawn('red_crab',x,y,2,{r=2,t=160}) n=n+1 end end end
  -- Night on the climb belongs to the scorpions of the mountain.
  kit.spawn('scorpion',47,373,2,{on='night',t=300,r=3}) kit.spawn('spider',36,362,2,{t=260,r=3})
  P.region=isle
end
