-- The isle Alvey and its town Lindenhall. scripts/thornkeep/alvey.lua gives this function to the world script.
-- places.alvey keeps the points that games/thornkeep/more/alvey.lua needs, so the pack has no numbers of the map in its code.
return function(kit)
  local floor,min,max,abs,sqrt,sin,cos,pi=math.floor,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.pi
  local T,F,K=kit.T,kit.F,kit.K
  local places,rid,hf,terrain,floors,things,region,build,keepout,roadmap=kit.places,kit.rid,kit.hf,kit.terrain,kit.floors,kit.things,kit.region,kit.build,kit.keepout,kit.roadmap
  local at,put,fbm,hash,rnd,wet=kit.at,kit.put,kit.fbm,kit.hash,kit.rnd,kit.wet
  local mark={}
  places.alvey=mark

  -- The isle ---------------------------------------------------------------------
  -- The west wood is the dark part. It lies at the left side of the isle, where x is small and y is large.
  local function west(x,y) return y-x>33+(fbm(x/9,y/9,5)-.5)*9 end
  local id=kit.isle{name='Alvey',x=52,y=52,r=36,seed=5,
    part=function(x,y) return west(x,y) and 2 or 1 end,
    parts={
      {name='Alvey',wild=true,danger=1,mount=.12,density=.13,ground=function(x,y,land,n) return n>.56 and 'goldfall' or n<.36 and 'forest' or 'glade' end,
        flora={linden=5,silverbirch=4,bluebells=8,goldfern=6,flowers=3,tallgrass=2,bush=1.2,berries=.5,moonbell=.6},fauna={{'deer',2},{'rabbit',2},{'stag',1},{'hawk',1},{'fox',0}}},
      {name='The West Wood',wild=true,danger=3,mount=.16,density=.19,ground=function(x,y,land,n) return n>.6 and 'mud' or 'forest' end,beach='mud',
        flora={oak=4,linden=2,willow=1,deadtree=1.6,goldfern=5,fern=5,giantcap=1.2,redcap=1.4,moonbell=1,bush=2},fauna={{'spider',2},{'treant',1},{'dire_wolf',1},{'wolf',2},{'boar',1},{'wisp',1}}}}}
  local wood=id+1
  mark.region,mark.wood=id,wood
  -- Mist lies over the isle on the maps until the hero stands on it. No creature of the night walks between the lindens.
  for r=id,wood do places.regions[r].veil='alvey_found' end
  places.regions[id].calm=true

  -- The town ---------------------------------------------------------------------
  -- The great linden stands in the middle of a lake. The middle of its foot is 50.5,50.5. Four bridges lead to its islet along
  -- the rows and the columns 53 and 54, so they form a cross with the Star Pool in its middle.
  local HIGH,LOW=13,12                    -- The height of the ground and of the water.
  local town=#places.towns+1
  local TX,TY=60,60                       -- The square at the south end of the lake.
  kit.field(53,54,23,{ground='glade',height=HIGH,soft=7})
  places.towns[town]={name='Lindenhall',x=TX,y=TY,r=26,blurb='The town of the elves under the great linden',hidden=true,veil='alvey_found',like=id,tune='lindenhall',hunts={'wolf','spider','boar','dire_wolf'}}
  local row=places.towns[town]
  mark.town=town
  for y=28,82 do for x=27,81 do if (x-53.5)^2+(y-54.5)^2<24.3^2 and not wet(at(x,y)) then region[at(x,y)]=100+town if keepout[at(x,y)]==0 then keepout[at(x,y)]=1 end end end end
  local function paint(x,y,name) terrain[at(x,y)]=T[name] end
  local CX,CY=52.3,52.3                   -- The middle of the lake.
  local function round(x,y) return sqrt((x-CX)^2+(y-CY)^2) end
  for y=38,67 do for x=38,67 do
    local i=at(x,y)
    local a,d=math.atan2(y-CY,x-CX),round(x,y)
    local edge=9.3+.42*sin(a*3+1)+.3*sin(a*5+2)
    local islet=sqrt((x-51.9)^2+(y-51.9)^2)-5-.2*sin(a*4)
    hf[i]=HIGH
    if d<edge and islet>0 then paint(x,y,'water') hf[i],things[i]=LOW,0
    elseif islet<=0 then paint(x,y,'goldfall') things[i]=0
    elseif d>10.7 and d<12.4 then paint(x,y,'palestone') things[i]=0
    elseif d<=10.7 then paint(x,y,'glade') things[i]=0 end
  end end
  mark.lake={x=CX,y=CY,r=9.3}
  -- A street of pale stones from a to b. half is its half width.
  local function street(x0,y0,x1,y1,half)
    local n=max(abs(x1-x0),abs(y1-y0))*2
    for k=0,n do
      local x,y=x0+(x1-x0)*k/n,y0+(y1-y0)*k/n
      for v=floor(y-half),floor(y+half+1) do for u=floor(x-half),floor(x+half+1) do
        local i=at(u,v)
        if (u-x)^2+(v-y)^2<=half*half+.4 and not wet(i) and build[i]==0 and terrain[i]~=T.goldfall and floors[i]==0 then
          paint(u,v,'palestone') things[i]=0
          if keepout[i]<2 then keepout[i]=1 end roadmap[i]=1
        end
      end end
    end
  end
  -- A square at the south end, where the way from the pier meets the lake.
  for y=TY-5,TY+6 do for x=TX-5,TX+6 do if (x-TX-.5)^2+(y-TY-.5)^2<20 and not wet(at(x,y)) then paint(x,y,'palestone') end end end
  street(60,60,70,70,1.6) street(70,70,70,82,1.6)
  street(62,54,75,54,1.3) street(54,62,54,75,1.3)

  -- The four bridges. A tile with a wet corner gets the deck.
  mark.rails={}
  for _,q in ipairs{{'x',56,63},{'x',41,48},{'y',56,63},{'y',41,48}} do
    local first,last
    for k=q[2],q[3] do for s=53,54 do
      local x,y=q[1]=='x' and k or s,q[1]=='x' and s or k
      local i=at(x,y)
      if wet(i) or wet(i+1) or wet(at(x,y+1)) or wet(at(x+1,y+1)) then first,last=first or k,k end
    end end
    for k=first,last do for s=53,54 do local x,y=q[1]=='x' and k or s,q[1]=='x' and s or k floors[at(x,y)],keepout[at(x,y)],things[at(x,y)]=F.rootway,2,0 end end
    -- The rails have 5 pieces of one tile. They cover the deck from its middle.
    local start=(first+last+1)/2-2.5
    for side=53,55,2 do mark.rails[#mark.rails+1]={a=q[1],x=q[1]=='x' and start or side,y=q[1]=='x' and side or start,front=side==55 or nil} end
  end

  -- The trunk, the pool and the closed door. Their pictures come from the pack.
  for y=48,52 do for x=48,52 do if not ((x==48 or x==52) and (y==48 or y==52)) then put(x,y,'trunk') keepout[at(x,y)]=2 end end end
  for y=52,53 do for x=52,53 do put(x,y,'starpool') keepout[at(x,y)]=2 end end
  put(49,55,'hollowdoor')
  mark.tree,mark.pool,mark.root={x=50.5,y=50.5},{x=53,y=53},{x=49,y=55}

  -- The windows of a round house by its size, from its middle tile. They shine to the street, where the picture shows them.
  -- The panes at the back have no lamp.
  local wins={[5]={x={{1,2}},y={{2,1}}},[7]={x={{2,2},{0,3}},y={{2,2},{3,0}}},[9]={x={{3,3},{0,4}},y={{3,3},{4,0}}}}
  -- A round house. cx,cy is its middle tile, n its size and side the axis of its door. skin names its picture.
  local function house(skin,cx,cy,n,side,kind)
    local h=floor(n/2)
    local b=kit.building(cx-h,cy-h,n,n,{roof='leaf',wall='living',floor='ringwood',kind=kind,town=town,side=side})
    b.skin,b.cx,b.cy=skin,cx+.5,cy+.5
    local far=(n/2+.1)^2
    local function own(x,y) return (x-cx)^2+(y-cy)^2<=far end
    local door=at(b.dx,b.dy)
    for y=b.y0-1,b.y1+1 do for x=b.x0-1,b.x1+1 do
      local i=at(x,y)
      hf[i],hf[i+1],hf[at(x,y+1)],hf[at(x+1,y+1)]=HIGH,HIGH,HIGH,HIGH
      region[i]=100+town
      if own(x,y) then
        for q=0,1 do for p=0,1 do paint(x+p,y+q,'glade') end end
        if i~=door then
          local edge=not (own(x+1,y) and own(x-1,y) and own(x,y+1) and own(x,y-1))
          if edge then
            local kind=(x==cx-h and y==cy or y==cy-h and x==cx) and 'pane_' or 'wall_'
            for _,q in ipairs(wins[n][side]) do if x==cx+q[1] and y==cy+q[2] then kind='win_' end end
            put(x,y,kind..'living')
          else things[i]=0 end
        end
      else build[i],floors[i],things[i]=0,0,0 if keepout[i]<1 then keepout[i]=1 end end
    end end
    region[at(b.ox,b.oy)]=100+town
    return b
  end
  -- Furniture and people stand at places from the middle of the house.
  local function set(b,list) for _,q in ipairs(list) do put(floor(b.cx)+q[2],floor(b.cy)+q[3],q[1]) end end
  local function who(b,role,name,title,dx,dy,roam) return kit.person(role,role,floor(b.cx)+dx,floor(b.cy)+dy,{town=town,name=name,title=title,roam=roam}) end
  local hall=house('hall',54,35,9,'y','hall')
  set(hall,{{'throne',0,-3},{'bellflower',-2,-3},{'bellflower',2,-3},{'strongbox',-3,-1},{'strongbox',-3,0},{'strongbox',-3,1},{'harp',3,-1},{'roundtable',3,1},{'chair',2,1},{'shelf',-1,-3},{'shelf',1,-3}})
  for y=32,38 do floors[at(54,y)]=F.carpet end
  who(hall,'elf_elder','Ithrene Goldbough','the elder of Lindenhall',0,-2)
  who(hall,'elf_singer','Linnet Rill','the singer',2,-1)
  who(hall,'elf_guard','Hawthorn Greave','the guard of the hall',-2,2)
  local inn=house('inn',47,69,7,'x','inn')
  set(inn,{{'hearth',0,-2},{'barrel',-1,-2},{'shelf',1,-2},{'roundtable',0,1},{'chair',-1,1},{'chair',1,2},{'leafbed',-2,-1},{'leafbed',-2,1}})
  who(inn,'elf_innkeeper','Bryony Hearthleaf','the innkeeper',0,-1)
  local library=house('library',36,54,7,'x','library')
  set(library,{{'shelf',-1,-2},{'shelf',0,-2},{'shelf',1,-2},{'shelf',-2,-1},{'roundtable',0,1},{'chair',-1,1},{'candles',-2,1},{'bellflower',2,-1}})
  who(library,'elf_scholar','Quillon Moss','the keeper of the books',0,-1)
  local herbs=house('herbs',38,66,7,'x','heal')
  set(herbs,{{'cauldron',0,-2},{'shelf',-1,-2},{'shelf',1,-2},{'leafbed',-2,-1},{'leafbed',-2,1},{'roundtable',0,2}})
  who(herbs,'elf_herbalist','Tansy Dewfall','the healer',0,-1)
  local bowyer=house('bowyer',66,37,7,'y','bow')
  set(bowyer,{{'bench',-2,-1},{'shelf',-1,-2},{'shelf',0,-2},{'crate',1,-2},{'logs',2,1},{'bellflower',2,-1}})
  who(bowyer,'elf_bowyer','Silvan Yewhand','the bowyer',0,-1)
  local weaver=house('weaver',70,47,7,'y','weaver')
  set(weaver,{{'elfloom',-1,-2},{'bellflower',0,-2},{'elfloom',1,-2},{'shelf',-2,0},{'roundtable',2,0},{'chair',2,1}})
  who(weaver,'elf_weaver','Meriel Threadlight','the weaver',0,-1)
  local smith=house('smith',71,61,7,'y','smith')
  set(smith,{{'forge',0,-2},{'anvil',-2,0},{'barrel',-1,-2},{'shelf',1,-2},{'crate',2,1}})
  who(smith,'elf_smith','Orrin Coalleaf','the smith',0,-1)
  local stable=house('stable',61,71,7,'x','stable')
  set(stable,{{'hay',-1,-2},{'hay',0,-2},{'trough',-2,0},{'hay',-2,1},{'barrel',1,-2},{'bellflower',2,-1}})
  who(stable,'elf_stable','Rowan Fleetfoot','the keeper of the stable',0,0)
  local homes={{'home_a',30,63,'x'},{'home_a',42,79,'x'},{'home_a',34,41,'x'},{'home_b',66,27,'y'},{'home_b',80,46,'y'},{'home_b',43,31,'y'}}
  for k,q in ipairs(homes) do
    kit.field(q[2],q[3],4,{ground='glade',height=HIGH,soft=3,force=true})
    local b=house(q[1],q[2],q[3],5,q[4],'home')
    set(b,{{k%2==0 and 'leafbed' or 'hearth',0,-1},{k%3==0 and 'harp' or 'shelf',-1,-1},{k%2==0 and 'roundtable' or 'leafbed',-1,1}})
  end
  -- Each door gets a way to the closest street.
  for _,b in ipairs(places.buildings) do if b.town==town then
    keepout[at(b.ox,b.oy)]=1
    local best,gx,gy=1e9
    for y=b.oy-16,b.oy+16 do for x=b.ox-16,b.ox+16 do if terrain[at(x,y)]==T.palestone and build[at(x,y)]==0 then
      local d=sqrt((x-b.ox)^2+(y-b.oy)^2)
      if d>1.5 and d<best and not (abs(x-b.cx)<3 and abs(y-b.cy)<3) then best,gx,gy=d,x,y end
    end end end
    if gx then street(b.ox+.5,b.oy+.5,gx,gy,.9) end
    row[b.kind]=row[b.kind] or {b.ox,b.oy}
  end end
  row.hall={hall.dx,hall.dy+2}

  -- Lamps stand beside the ring, at the bridges and along the way to the pier.
  local function lamp(x,y) local i=at(x,y) if build[i]==0 and floors[i]==0 and not kit.wetTile(x,y) then put(x,y,'bellflower') keepout[i]=2 end end
  for _,q in ipairs{{62,51},{62,56},{51,62},{56,62},{42,52},{42,56},{52,42},{56,42},{56,55},{55,56},{46,55},{55,46}} do lamp(q[1],q[2]) end
  for k=0,7 do local a=k*pi/4+pi/8 lamp(floor(CX+cos(a)*13.1),floor(CY+sin(a)*13.1)) end
  for k=0,1 do lamp(64+k*4,60+k*4+1) lamp(60+k*4+1,64+k*4) end
  for y=73,81,4 do lamp(67,y) lamp(73,y) end
  -- The notice board, seats and the well of the square.
  put(63,58,'board') row.board={63,58} keepout[at(63,58)]=2
  put(57,64,'harp')
  -- People of the streets.
  local function walker(role,name,title,x,y,roam) return kit.person(role,role,x,y,{town=town,name=name,title=title,roam=roam}) end
  walker('elf_gardener','Sorrel Fernhand','the gardener',64,60,5) walker('elf_child','Pip Rushlight','a child of the town',60,62,5) walker('elf_child','Wren Rushlight','a child of the town',62,62,5)
  walker('elf_singer','Caro Rill','the singer of the square',58,63,1) walker('elf_guard','Larke Greave','the guard',64,49,4) walker('elf_guard','Alder Greave','the guard',65,66,5)
  walker('elf_gardener','Fennel Fernhand','the gardener of the west path',41,59,6) walker('elf_hunter','Ash Longstep','the hunter',41,48,6) walker('elf_weaver','Hazel Threadlight','the thread maker',58,43,6)

  -- Places of the isle ----------------------------------------------------------------
  local function ring(x,y,r,n,name,turn) for k=0,n-1 do local a=k*2*pi/n+(turn or 0) local u,v=floor(x+cos(a)*r+.5),floor(y+sin(a)*r+.5) put(u,v,name) keepout[at(u,v)]=2 end end
  local function meadow(x,y,r,list,share) for v=y-r,y+r do for u=x-r,x+r do local i=at(u,v) if (u-x)^2+(v-y)^2<=r*r and things[i]==0 and build[i]==0 and floors[i]==0 and not kit.wetTile(u,v) and not wet(i) and hash(u,v,31)<share then local n=0 for _,q in ipairs(list) do n=n+q[2] end n=n*hash(u,v,32) for _,q in ipairs(list) do n=n-q[2] if n<=0 then put(u,v,q[1]) break end end end end end end
  -- The ring of white stones. The unicorns come here at sunrise.
  kit.field(30,30,6,{ground='glade',height=20,soft=5})
  ring(30,30,5,9,'whitestone',.2)
  meadow(30,30,4,{{'bluebells',3},{'flowers',2}},.3)
  mark.stones={x=30.5,y=30.5}
  kit.spawn('unicorn',30,30,2,{r=3,t=600,on='sunrise'})
  -- The golden wood with the clearing of the fox.
  kit.field(77,31,5,{ground='goldfall',soft=7})
  for v=20,42 do for u=66,88 do local i=at(u,v) local d=sqrt((u-77)^2+(v-31)^2) if rid[i]==id and not wet(i) and region[i]<100 and d<13+2*hash(u,v,3) then terrain[i]=T.goldfall if keepout[i]==0 and d>5 and hash(u,v,5)<.2 and not kit.steep(u,v) and not kit.wetTile(u,v) then put(u,v,hash(u,v,6)<.8 and 'linden' or 'goldfern') end end end end
  mark.fox={x=77.5,y=31.5}
  kit.spawn('fox_nine',77,31,1,{r=3,t=900})
  -- The cliff with the nests. It falls steeply to the south and to the east, where the viewer sees the rock. A soft slope leads up from the west.
  kit.field(55,20,4,{ground='rock',height=34,soft=9})
  for v=13,31 do for u=46,68 do
    local i=at(u,v)
    if not wet(i) and region[i]<100 then
      local a,b=(u-55)/4.7,(v-19.6)/3.7
      local d,turn=sqrt(a*a+b*b),math.atan2(b,a)
      if d<=1 then hf[i]=38
      elseif turn>-.6 and turn<2.3 and d<2.5 then local low=18+2*sin(turn*5) hf[i]=low+(hf[i]-low)*max(0,min(1,(d-1.3)/1.2)) end
    end
  end end
  put(53,18,'eyrie') put(57,19,'eyrie') keepout[at(53,18)],keepout[at(57,19)]=2,2
  mark.cliff={x=55.5,y=20.5}
  kit.spawn('gryphon',55,21,2,{r=2,t=900})
  -- The still lake. An old horse of the water lives in it.
  kit.field(22,50,5,{ground='glade',height=14,soft=5})
  for v=44,57 do for u=15,29 do
    local a=math.atan2(v-50.3,u-22.3)
    local d=sqrt((u-22.3)^2+(v-50.3)^2)-(4.1+.4*sin(a*3))
    local i=at(u,v)
    if not wet(i) then if d<0 then terrain[i],hf[i],things[i]=T.water,13,0 elseif d<1.6 then hf[i]=14 end end
  end end
  for k=0,9 do local a=k*2*pi/10+.3 local u,v=floor(22.3+cos(a)*3.3),floor(50.3+sin(a)*3.3) if kit.wetTile(u,v) then put(u,v,k%3==0 and 'reeds' or 'lilies') end end
  mark.horse={x=22.3,y=50.3}
  kit.spawn('water_horse',27,51,1,{r=2,t=900})
  -- The drowned bell stands in the lake of the town, close to its shore.
  put(46,59,'drownedbell') mark.bell={x=46.5,y=59.5}
  -- In the evening the elves meet around the Star Pool. act names what a person does there.
  mark.dusk={{55.4,52.2,'sing'},{55.7,54.6,'sing'},{54.5,50.4,'sit'},{56.2,51.2,'sit'},{52.3,55.6,'sit'},{54.4,56.1,'sit'},{50.9,56.1,'play'},{53.6,48.7,'look'}}
  -- Three things that no person tells the hero about: a ring of mushrooms, a seat of stone on the coast, and a chest in the west wood.
  kit.field(28,74,3,{ground='forest',soft=4}) put(28,74,'fairyring') mark.ring={x=28,y=74}
  kit.field(47,85,2,{ground='glade',soft=4}) put(47,85,'stoneseat') mark.seat={x=47,y=85}

  -- Ways -----------------------------------------------------------------------------
  -- The pier of the isle. The scene draws the white boat beside it, at bx,by.
  -- side is the way from the deck to the boat.
  local function pier(name,x,y,side)
    local ex,ey=kit.pier(x,y,{path=false,name=name})
    -- Find the way of the deck from its end.
    local dx,dy=0,0
    for _,q in ipairs{{1,0},{0,1},{-1,0},{0,-1}} do if floors[at(ex-q[1],ey-q[2])]==F.dock and floors[at(ex-q[1]*8,ey-q[2]*8)]==F.dock then dx,dy=q[1],q[2] end end
    local p={x=ex-dx*2,y=ey-dy*2,dx=dx,dy=dy,bx=ex-dx*3+side[1],by=ey-dy*3+side[2],sx=ex-dx*10,sy=ey-dy*10}
    keepout[at(p.bx,p.by)]=2
    kit.late(name,min(p.bx,ex)-3,min(p.by,ey)-3,max(p.bx,ex)+4,max(p.by,ey)+4)
    return p
  end
  -- The pier looks to the south, where the open sea is wide. The coast of Frostmark in the south-east is out of sight from there.
  local south=pier('Alvey',70,86,{-4,0})
  mark.pier=south
  kit.path(south.sx,south.sy,{name='the pier of Alvey',to={70,80},ground='palestone'})
  walker('elf_ferry','Aldis Stillwater','the ferry master',south.x-south.dx*2,south.y-south.dy*2)
  -- The arch opens after the hero has the trust of the elder.
  local ax,ay=kit.arch('Alvey Arch',83,56,{exact=true,path=false})
  kit.path(ax,ay+3,{name='the arch of Alvey',to={74,54},ground='palestone'})
  for v=-4,4 do for u=-4,4 do local i=at(ax+u,ay+v) if terrain[i]==T.cobble then terrain[i]=T.palestone elseif terrain[i]==T.grass then terrain[i]=T.glade end end end
  places.arches[#places.arches].hidden=true places.arches[#places.arches].locked='alvey_arch'
  mark.arch={x=ax,y=ay,n=#places.arches}
  -- A narrow way from x,y to the street closest to tx,ty.
  local function way(x,y,tx,ty,name)
    local best,gx,gy=1e9
    for v=ty-9,ty+9 do for u=tx-9,tx+9 do local i=at(u,v) local d=(u-tx)^2+(v-ty)^2 if d<best and terrain[i]==T.palestone and keepout[i]<2 and things[i]==0 and build[i]==0 and kit.free(u,v) then best,gx,gy=d,u,v end end end
    -- Gold leaves cover these ways.
    kit.path(x,y,{name=name,to={gx or tx,gy or ty},wide=.9,ground='goldfall'})
  end
  way(34,36,42,46,'the white stones') way(73,34,66,42,'the golden wood') way(55,26,60,40,'the nest cliff')
  way(28,53,40,60,'the still lake') way(31,72,40,63,'the west wood') way(49,83,54,74,'the stone seat')

  -- The pier in Frostmark. The ferry leaves from there.
  -- The boat lies west of the deck, because it sails to the west.
  local north=pier('Frostmark',124,60,{-4,0})
  mark.north=north
  kit.path(north.sx,north.sy,{name='the pier of Frostmark'})
  kit.person('elf_ferry','elf_ferry',north.x-north.dx*2,north.y-north.dy*2,{name='Eddis Stillwater',title='the ferry master'})
  put(north.sx+1,north.sy+1,'bellflower')
  -- The messenger waits in Whitepike with a letter.
  for t,q in ipairs(places.towns) do if q.name=='Whitepike' then kit.person('elf_messenger','elf_hunter',q.x+3,q.y+2,{town=t,name='Veery Swiftwing',title='the messenger',roam=2}) end end

  -- Plants of the town. They stay clear of the doors, the streets and the views over the lake.
  local function free(x,y,r) for b=-r,r do for a=-r,r do local i=at(x+a,y+b) if build[i]>0 or keepout[i]==2 or terrain[i]==T.palestone or floors[i]>0 or things[i]>0 and K[things[i]].solid then return false end end end return true end
  for y=28,82 do for x=27,81 do
    local i=at(x,y)
    if region[i]==100+town and things[i]==0 and build[i]==0 and floors[i]==0 and not wet(i) and not kit.wetTile(x,y) and terrain[i]~=T.palestone and not kit.steep(x,y) then
      local d,h=round(x,y),hash(x,y,41)
      if d>14 and h<.075 and free(x,y,1) and free(x-1,y-1,1) then put(x,y,hash(x,y,42)<.62 and 'linden' or 'silverbirch')
      elseif d<10.8 and d>9 then if h<.3 then put(x,y,hash(x,y,43)<.6 and 'bluebells' or 'goldfern') elseif h<.4 then put(x,y,'reeds') end
      elseif d<=6 then if h<.16 and x+y>104 then put(x,y,'bluebells') end
      elseif h<.24 then local q=hash(x,y,44) put(x,y,q<.45 and 'bluebells' or q<.7 and 'goldfern' or q<.9 and 'flowers' or 'bush') end
    end
  end end
  -- Lilies on the lake, away from the bridges.
  for y=42,63 do for x=42,63 do
    local i=at(x,y)
    if things[i]==0 and floors[i]==0 and kit.wetTile(x,y) and wet(i) and wet(i+1) and wet(at(x,y+1)) and wet(at(x+1,y+1)) and (x<52 or x>55) and (y<52 or y>55) and hash(x,y,51)<.2 then put(x,y,'lilies') end
  end end
  kit.grow()
  -- No tree hides the front of a house, the people in its open room or a secret. Low plants stand there.
  -- cx,cy is the middle of the place and h its half size.
  local function show(cx,cy,h)
    for y=floor(cy-h)-4,floor(cy+h)+7 do for x=floor(cx-h)-4,floor(cx+h)+7 do
      local i=at(x,y)
      local down,side=(x+y+1-cx-cy)/2,(x-y-cx+cy)/2
      if build[i]==0 and things[i]>0 and K[things[i]].use=='chop' and down>0 and down<h+3 and abs(side)<h+.6 then local q=hash(x,y,45) things[i]=0 put(x,y,q<.4 and 'bluebells' or q<.8 and 'goldfern' or 'flowers') end
    end end
  end
  for _,b in ipairs(places.buildings) do if b.town==town then show(b.cx,b.cy,(b.x1-b.x0+1)/2) end end
  -- The sea inside the mist belongs to the isle, so its name, its weather and its tune start there.
  -- No sea serpent of the open sea lives behind the mist.
  for k=#places.spawns,1,-1 do local q=places.spawns[k] if q.k=='sea_serpent' and (q.x-52)^2+(q.y-52)^2<49^2 then table.remove(places.spawns,k) end end
  -- The rim is not a clean circle, because the maps show it as the rim of the mist. The boat of the pier lies inside.
  for y=5,101 do for x=5,101 do
    local i=at(x,y)
    local far=41+9*fbm(x/11,y/11,12)
    if region[i]~=wood and region[i]<100 and ((x-52)^2+(y-52)^2<min(47,far)^2 or (x-south.x)^2+(y-south.y)^2<36) then region[i]=id end
  end end
  -- One chest for the hero who goes deep into the west wood.
  kit.chest(24,70,3)
  show(24.5,70.5,1) show(mark.ring.x+.5,mark.ring.y+.5,1.5) show(mark.seat.x+.5,mark.seat.y+.5,1.5)
  mark.wreck={x=24,y=70}
end
