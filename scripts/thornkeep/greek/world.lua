-- The Sunken Court with its maze, the rock of the harpies, the caves and the pastures of the shepherds with one eye,
-- the rows of teeth in the dead city, and the ring of the headless dancer. Coordinates are tiles.
local floor,min,max,abs,sqrt,cos,sin,pi=math.floor,math.min,math.max,math.abs,math.sqrt,math.cos,math.sin,math.pi
return function(kit)
  local D,T,F,K,places=kit.D,kit.T,kit.F,kit.K,kit.places
  local at,hash,fbm,put,wet=kit.at,kit.hash,kit.fbm,kit.put,kit.wet
  local hf,terrain,floors,things,keepout=kit.hf,kit.terrain,kit.floors,kit.things,kit.keepout
  local B=require('more.greek').big
  local plans=dofile 'scripts/thornkeep/greek/maze.lua'
  local P={props={},finds={},teeth={}}
  places.greek=P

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
    if y<D.LAND then kit.settle(x+f[1]-1,y+f[2]-1,x+f[3]+2,y+f[4]+2) end
    return P.props[#P.props]
  end
  local function set(x,y,l) for i=1,#l,3 do put(x+l[i],y+l[i+1],l[i+2]) keepout[at(x+l[i],y+l[i+1])]=2 end end
  local function find(key,x,y,o) local q=o or {} q.key,q.x,q.y=key,x,y P.finds[#P.finds+1]=q return q end
  -- A row of teeth in the ground. n men rise from it. The one in the middle is a captain when captain is true. dx,dy is the side that they look to.
  -- The row takes the closest place where each man has free ground. Loose things on this ground go away.
  local loose={rubble=true,pithos=true,bones=true,fallencolumn=true,boulder=true}
  local function teeth(x,y,n,dx,dy,o)
    o=o or {}
    local cave=y>=D.LAND
    local l=sqrt(dx*dx+dy*dy)
    local fx,fy=dx/l,dy/l
    local function each(u,v,fn)
      for i=1,n do for k=-1,1 do
        local s=(i-(n+1)/2)*.98
        local i2=at(floor(u+.5-fy*s+fx*k*.7),floor(v+.5+fx*s+fy*k*.7))
        if not fn(i2) then return false end
      end end
      return true
    end
    local best,bx,by=1e9
    for v=y-9,y+9 do for u=x-9,x+9 do
      local d=(u-x)^2+(v-y)^2
      if d<best and each(u,v,function(i) local t=things[i] return (not cave or floors[i]==F.courtpave or floors[i]==F.courtband) and not wet(i) and (t==0 or cave and loose[K[t].name]) end) then best,bx,by=d,u,v end
    end end
    if not bx then error(('No place for %d teeth at %d,%d'):format(n,x,y)) end
    each(bx,by,function(i) things[i]=0 keepout[i]=2 return true end)
    P.teeth[#P.teeth+1]={x=bx,y=by,n=n,dx=dx,dy=dy,captain=o.captain}
    return bx,by
  end

  -- The Sunken Court ------------------------------------------------------------------
  -- The old ruins get their pavement, their red columns and the stair below the head of a bull.
  local cx,cy=371,222
  local door={371,217}
  do
    local h=kit.field(cx,cy,7,{name='The Sunken Court',square=true,soft=5,force=true})
    for y=cy-7,cy+7 do for x=cx-7,cx+7 do
      local i=at(x,y)
      local edge=max(abs(x-cx),abs(y-cy))
      things[i]=0
      if edge<7 or hash(x,y,2101)<.55 then floors[i]=F[edge==6 and 'courtband' or 'courtpave'] else floors[i]=0 end
      -- Sand comes in from the corners.
      if edge>4 and fbm(x/3,y/3,2102)>.6 then floors[i]=0 end
      keepout[i]=max(keepout[i],1)
    end end
    for k=-6,6,3 do
      if k~=0 then put(cx+k,cy-7,hash(k,1,2103)<.72 and 'redcolumn' or 'fallencolumn') end
      if k>-6 then put(cx-7,cy+k,hash(k,2,2103)<.62 and 'redcolumn' or 'fallencolumn') end
    end
    put(door[1],door[2],'down') keepout[at(door[1],door[2])]=2
    prop('bullgate',door[1]-2,door[2]+1,{h=h})
    set(cx,cy,{-4,-3,'bullstone',4,-3,'bullstone',-3,3,'stoneheap',5,2,'rubble',-5,5,'rubble',6,-5,'firebowl',-6,-6,'firebowl',4,5,'fallencolumn'})
    put(cx,cy,'altar') keepout[at(cx,cy)]=2
    put(cx-3,cy-5,'chest')
    kit.settle(cx-8,cy-8,cx+8,cy+8) kit.late('The Sunken Court',cx-13,cy-13,cx+13,cy+13)
    set(cx,cy,{5,4,'taleslab'}) find('slab_bull',cx+5,cy+4,{act='slab',text='bull'})
    find('stones',cx-3,cy+3,{act='stones'})
    kit.person('greek_reader','greek_reader',cx+3,cy+3,{name='Teo Marsh',title='who reads broken walls',roam=2})
    teeth(cx-2,cy+1,3,1,1)
  end
  -- The palace below the court, the hall of the jars, and the maze.
  local palace={floor='courtpave',wall='frescowall',rim='courtband',natural=false,pool='waterpool',lamp='firebowl',cover='redcolumn',dark={.34,.27,.24},decor={'rubble','pithos','pithos','fallencolumn','bones'}}
  local function with(o) local q={} for k,v in pairs(palace) do q[k]=v end for k,v in pairs(o) do q[k]=v end return q end
  local court=kit.dungeon{name='The Sunken Court',title='A palace went down here, and its walls still have their colours',tier=3,ex=door[1],ey=door[2],door=false,boss='minotaur',bossTime=1800,tune='greek_court',dark={.34,.27,.24},
    levels={
      {plan='halls',title='The Painted Halls',look=with{},mobs={'snake','scorpion'},guard=false,tier=3},
      {plan='isle',title='The Hall of the Jars',look=with{pool='gorge',decor={'pithos','pithos','pithos','bones','rubble'},rare=9,cover='pithos',dark={.26,.2,.2}},mobs={'scorpion','snake'},guard=false,tier=3},
      {plan=plans.maze,title='The Maze',look=with{floor='mazepave',wall='mazewall',rim='mazepave',pool='gorge',cover='mazepillar',decor={'bones','bones','rubble'},rare=46,dark={.17,.13,.15},lampStep=400},mobs={},guard=false,tier=4,tune='greek_maze',lampStep=400}}}
  P.court=court.number
  -- Rows of teeth lie in the halls. The guard of each stair is a row with a captain.
  for l=1,2 do
    local c=court.levels[l]
    local rooms={}
    for _,r in ipairs(c.rooms) do if (r.x-c.up[1])^2+(r.y-c.up[2])^2>150 and (r.x-c.down[1])^2+(r.y-c.down[2])^2>70 then rooms[#rooms+1]=r end end
    local many=l==1 and 3 or 4
    for k=1,min(many,#rooms) do
      local r=rooms[floor((k-1)*#rooms/many)+1]
      local x,y=kit.spot('The Sunken Court',l,floor(r.x),floor(r.y),0)
      teeth(x,y,({3,4,5,3})[(k+l)%4+1],1,1)
    end
    local x,y=kit.spot('The Sunken Court',l,c.guard[1],c.guard[2],0)
    x,y=teeth(x,y,l==1 and 5 or 7,1,1,{captain=true})
    -- A heap of small stones lies beside the first stair and beside the guard.
    for k,q in ipairs{{c.up[1]+2,c.up[2]-1},{x,y}} do
      local u,v=kit.spot('The Sunken Court',l,q[1],q[2],k==1 and 1.5 or 4.6)
      put(u,v,'stoneheap') keepout[at(u,v)]=2 find('stones',u,v,{act='stones'})
    end
    if l==1 then
      local u,v=kit.spot('The Sunken Court',1,c.up[1]+3,c.up[2]+2,2)
      put(u,v,'taleslab') keepout[at(u,v)]=2 find('slab_teeth',u,v,{act='slab',text='teeth'})
    end
  end
  -- The maze. An old woman sits in the first room with her yarn.
  do
    local c=court.levels[3]
    local s,h=plans.start,plans.hall
    P.maze={x0=c.x0,y0=c.y0,hall={c.x0+h[1]+.5,c.y0+h[2]+.5,h[3]},start={c.x0+s.x0,c.y0+s.y0,c.x0+s.x1+1,c.y0+s.y1+1},up={c.up[1],c.up[2]},boss={c.boss[1]+.5,c.boss[2]+.5}}
    places.dungeons[court.number].levels[3].nomap='No map works in the maze. Follow the red thread.'
    local x,y=c.up[1]+1,c.up[2]-3
    set(x,y,{1,-1,'yarnbasket',1,-3,'candles',-2,0,'candles'})
    kit.person('greek_spinner','greek_spinner',x,y,{name='Old Adna',title='who holds the end of a thread',roam=0})
    -- Nothing solid stands on the straight halls, and the pillars are in the list for the horns.
    P.pillars={}
    for v=c.y0+2,c.y0+61 do for u=c.x0+2,c.x0+61 do local t=things[at(u,v)] if t>0 and K[t].name=='mazepillar' then P.pillars[#P.pillars+1]={u+.5,v+.5} end end end
    P.rooms={} for _,r in ipairs(c.rooms) do P.rooms[#P.rooms+1]={r.x,r.y,r.kind} end
    local u,v=kit.spot('The Sunken Court',3,c.up[1]-1,c.up[2]+3,2)
    put(u,v,'taleslab') keepout[at(u,v)]=2 find('slab_horns',u,v,{act='slab',text='horns'})
  end

  -- The rock of the harpies --------------------------------------------------------------
  -- It stands above the maze. A straight way of steps leads up on its side to the lower left, where the player sees it.
  do
    local x,y=389,204
    local low=kit.field(x,y,8,{name='The Rock of the Harpies',soft=6})
    local top=low+54
    for v=y-8,y+11 do for u=x-8,x+9 do
      local i=at(u,v)
      if keepout[i]<2 then
        local d=max(abs(u-x)*.94,abs(v-y))+(fbm(u/2.6,v/2.6,2111)-.5)*1.5
        local rock=d<4.2 and top or d<5.6 and low+(top-low)*.45*(1-(d-4.2)/1.4)+(hash(u,v,2112)-.5)*8 or low
        -- The way up: 3 corners wide and 9 tiles long.
        if u>=x-1 and u<=x+2 and v>=y+2 and v<=y+11 then rock=v<=y+3 and top or low+(top-low)*(y+11-v)/8 end
        hf[i]=max(low,rock)
      end
    end end
    for v=y-9,y+11 do for u=x-9,x+9 do local i=at(u,v) if keepout[i]<2 then
      local z=max(hf[i],hf[i+1],hf[i+D.W],hf[i+D.W+1])
      if z>low+3 then terrain[i]=T.rock things[i]=0 keepout[i]=1 end
      if u>=x-1 and u<=x+1 and v>=y+3 and v<=y+10 then terrain[i]=T.dirt end
    end end end
    kit.settle(x-10,y-10,x+10,y+12)
    P.crag={x+.5,y+.5}
    for k,q in ipairs{{-3,-2},{1,-3},{3,1}} do put(x+q[1],y+q[2],'harpynest') keepout[at(x+q[1],y+q[2])]=2 find('nest'..k,x+q[1],y+q[2],{act='nest'}) end
    put(x-2,y+2,'bones') put(x-1,y-1,'deadtree') keepout[at(x-1,y-1)]=2
    -- The harpies of the ruins live here now.
    local n=0
    for _,s in ipairs(places.spawns) do if s.k=='harpy' and (s.x-cx)^2+(s.y-cy)^2<300 then n=n+1 s.x,s.y,s.r,s.n=x-1+n,y,2,n==1 and 2 or 1 end end
    if n==0 then kit.spawn('harpy',x,y,3,{r=2}) end
  end

  -- The shepherd with one eye -------------------------------------------------------------
  local mx,my=389,247
  do
    local h=kit.field(mx,my+2,4,{name='The Shepherd\'s Hollow',soft=6,force=true})
    for v=my-7,my-2 do for u=mx-7,mx+6 do
      local i=at(u,v)
      if keepout[i]<2 then
        hf[i]=max(hf[i],h+30*(v<my-3 and 1 or .86)*(1-max(0,abs(u-mx)-4)*.13)+(fbm(u/3,v/3,2121)-.5)*5) terrain[i]=T.rock things[i]=0 keepout[i]=1
      end
    end end
    kit.settle(mx-8,my-8,mx+8,my+1)
    put(mx,my,'cavemouth') keepout[at(mx,my)]=2
    -- The pasture. By day he is here with the flock. It lies far from the guards of Saltmarket.
    local px,py=372,249
    kit.field(px,py,6,{name='The Pasture of the Shepherd',soft=5,ground='dry',force=true})
    set(px,py,{-5,-3,'fence_x',-4,-3,'fence_x',-3,-3,'fence_x',5,-2,'cheeserack',-5,3,'boulder',5,3,'boulder',2,-5,'stoneheap',-1,6,'boulder'})
    find('stones',px+2,py-5,{act='stones'})
    set(mx,my,{4,3,'taleslab'}) find('slab_eye',mx+4,my+3,{act='slab',text='eye'})
    find('cheese1',px+5,py-2,{act='cheese'})
    P.pasture={px+.5,py+.5} P.mouth={mx,my}
    kit.spawn('cyclops',px,py,1,{r=1,t=600,on='greek_day'}) kit.spawn('sheep',px-2,py+1,4,{r=5,t=200,on='greek_day'})
    kit.spawn('great_ram',px+2,py+1,1,{r=2,t=200,on='greek_day'})
    kit.path(mx+1,my+4,{name='The path of the flock',ground='dirt',wide=1.3,min=6})
  end
  local stone={ground='rock',wall='cavewall',rim='flag',natural=true,cliff='rock',pool='water',lamp=false,dark={.27,.21,.17},decor={'bones','boulder','pithos','stalagmite','boulder'},rare=17}
  local cave=kit.dungeon{name='The Shepherd\'s Hollow',title='It smells of sheep and of cheese, and the bed is as long as a boat',tier=3,ex=mx,ey=my,door=false,tune='greek_hollow',dark=stone.dark,
    levels={{plan=plans.cave,title='The Hollow',look=stone,mobs={},guard=false}}}
  P.hollow=cave.number
  do
    local c=cave.levels[1]
    local x0,y0=c.x0,c.y0
    -- The rock that closes the door stands beside the stair. He rolls it before the way out.
    P.door={x=c.up[1],y=c.up[2]} P.sill={c.up[1]+4.5,c.up[2]+1.5}
    P.fire={x0+42,y0+30}
    set(P.fire[1],P.fire[2],{0,0,'campfire',3,-4,'cheeserack',5,-4,'cheeserack',-2,-5,'pithos',-3,-5,'pithos',6,3,'logs'})
    find('cheese2',P.fire[1]+3,P.fire[2]-4,{act='cheese'}) find('jar1',P.fire[1]-2,P.fire[2]-5,{act='jar'})
    P.bedspot={x0+38.5,y0+33.5} P.home={x0+38.5,y0+34.5}
    kit.spawn('cyclops',x0+38,y0+34,1,{r=0,t=900,on='greek_night'})
    -- The pens are the two rooms at the back. The ram stands at the edge of the hall.
    P.pens={}
    for _,r in ipairs(c.rooms) do if r.kind=='side' then
      P.pens[#P.pens+1]={r.x+.5,r.y+.5}
      kit.spawn('sheep',r.x,r.y,3,{r=3,t=200,on='greek_night'})
    end end
    local u,v=kit.spot('The Shepherd\'s Hollow',1,x0+47,y0+38,0)
    kit.spawn('great_ram',u,v,1,{r=0,t=60,on='greek_night'})
    local a,b=kit.spot('The Shepherd\'s Hollow',1,c.up[1]+3,c.up[2]-3,1)
    put(a,b,'stoneheap') keepout[at(a,b)]=2 find('stones',a,b,{act='stones'})
    -- The things of guests who came before.
    local e,f=kit.spot('The Shepherd\'s Hollow',1,x0+34,y0+42,0)
    put(e,f,'chest') places.chests[#places.chests+1]={x=e,y=f,tier=4}
  end

  -- The Long Land ----------------------------------------------------------------------------
  -- A second shepherd lives under the open sky of the steppe.
  if places.regions then
    local x,y=715,107
    kit.field(x,y,7,{name='The Camp of One Eye',soft=6})
    set(x,y,{0,0,'campfire',-5,-4,'boulder',-6,-2,'boulder',-3,-6,'boulder',5,-5,'cheeserack',6,-1,'boulder',-4,5,'stoneheap',4,5,'pithos',5,4,'pithos',0,-6,'logs'})
    find('stones',x-4,y+5,{act='stones'})
    find('cheese3',x+5,y-5,{act='cheese'}) find('jar2',x+4,y+5,{act='jar'})
    P.camp={x+.5,y+2.5}
    kit.spawn('cyclops',x+1,y+3,1,{r=1,t=900}) kit.spawn('sheep',x-3,y+2,4,{r=4,t=200}) kit.spawn('great_ram',x+4,y+1,1,{r=2,t=200})

    -- The ring of the headless dancer: 12 stones, and a drum that nobody beats.
    local rx,ry=690,149
    kit.field(rx,ry,10,{name='The Drum Ring',soft=6})
    for v=ry-10,ry+10 do for u=rx-10,rx+10 do
      local d=sqrt((u-rx)^2+(v-ry)^2)
      local i=at(u,v)
      if d<7.4 then floors[i]=F.duelring things[i]=0 keepout[i]=2 end
    end end
    for k=0,11 do local a=k*pi/6+pi/12 put(floor(rx+cos(a)*9+.5),floor(ry+sin(a)*9+.5),'ringstone') end
    prop('greatdrum',rx-6,ry-7) find('drum',rx-6,ry-7,{act='drum'})
    P.ring={rx+.5,ry+.5,8.6}
    kit.spawn('headless_giant',rx,ry,1,{r=0,t=900,lord=true})
    put(rx+8,ry+7,'taleslab') keepout[at(rx+8,ry+7)]=2 find('slab_drum',rx+8,ry+7,{act='slab',text='drum'})
    kit.settle(rx-11,ry-11,rx+11,ry+11)

    -- Rows of teeth lie in the streets of the dead city. The first man who sowed them has been gone for a long time.
    for _,q in ipairs{{671,113,4},{685,103,3},{700,113,5},{686,121,4}} do
      teeth(q[1],q[2],q[3],1,1,{captain=q[3]==5})
    end
    local function heap(hx,hy) for r=0,5 do for b=-r,r do for a=-r,r do if kit.free(hx+a,hy+b) and things[at(hx+a,hy+b)]==0 then put(hx+a,hy+b,'stoneheap') keepout[at(hx+a,hy+b)]=2 find('stones',hx+a,hy+b,{act='stones'}) return end end end end end
    heap(689,117) heap(676,110)
    kit.late('Teeth in The Roofless City',668,98,704,128)
  end
end
