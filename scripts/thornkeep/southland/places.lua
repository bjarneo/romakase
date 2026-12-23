-- The places of the Long Land outside its two towns. Coordinates are tiles.
local floor,min,max,abs,sqrt,sin,cos,pi=math.floor,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.pi
return function(kit,L,B)
  local X={}
  local D,T,F,K,places=kit.D,kit.T,kit.F,kit.K,kit.places
  local W=D.W
  local at,rnd,hash,fbm,put,wet=kit.at,kit.rnd,kit.hash,kit.fbm,kit.put,kit.wet
  local hf,terrain,floors,things,keepout,region,rid,build=kit.hf,kit.terrain,kit.floors,kit.things,kit.keepout,kit.region,kit.rid,kit.build
  local spawn,chest,person=kit.spawn,kit.chest,kit.person
  places.props={}
  -- The named places. Other packs find them by their key.
  places.southland={}
  local function place(key,name,x,y,r,text)
    places.southland[#places.southland+1]={key=key,name=name,x=x,y=y,r=r,text=text}
    -- No house of the player stands in a named place, because a later pack can change it.
    kit.late(name,x-r-2,y-r-2,x+r+2,y+r+2)
  end
  X.place=place

  -- Tools ---------------------------------------------------------------------------
  -- Level the tiles from x0,y0 to x1,y1. h is the height, or the mean of the ground. The border goes over soft tiles.
  local function flat(x0,y0,x1,y1,o)
    o=o or {}
    local soft,h=o.soft or 5,o.h
    if not h then
      local sum,n=0,0
      for y=y0,y1+1 do for x=x0,x1+1 do local i=at(x,y) if not wet(i) then sum,n=sum+hf[i],n+1 end end end
      h=floor(sum/max(1,n)+.5)
    end
    for y=y0-soft,y1+1+soft do for x=x0-soft,x1+1+soft do
      local i=at(x,y)
      local dx,dy=max(x0-x,x-x1-1,0),max(y0-y,y-y1-1,0)
      local d=o.round and sqrt(((x-(x0+x1+1)/2)/((x1+1-x0)/2))^2+((y-(y0+y1+1)/2)/((y1+1-y0)/2))^2) or 0
      if o.round then d=max(0,d-1)*min(x1+1-x0,y1+1-y0)/2 else d=sqrt(dx*dx+dy*dy) end
      if d<soft and keepout[i]~=2 or d==0 then
        local u=soft>0 and d/soft or 0
        u=u*u*(3-2*u)
        if wet(i) and d<=(o.shore or 1) then terrain[i]=o.ground and T[o.ground] or T.dirt hf[i]=h rid[i]=o.id or rid[i] end
        if not wet(i) then hf[i]=h+(hf[i]-h)*u end
        if d==0 and o.ground then terrain[i]=T[o.ground] end
      end
    end end
    if o.clear~=false then for y=y0,y1 do for x=x0,x1 do local i=at(x,y) if keepout[i]<2 then keepout[i]=o.keep or 1 things[i]=0 end end end end
    kit.settle(x0-soft,y0-soft,x1+1+soft,y1+1+soft)
    return h
  end
  X.flat=flat
  -- Put a large picture with its anchor on the tile x,y. The tiles of its foot are closed, apart from its passage.
  local function prop(name,x,y,o)
    o=o or {}
    local b=B[name] or error('No large picture has the name '..name)
    local f=b.foot
    local base=o.h or hf[at(x,y)]
    if not o.water then for v=y+f[2],y+f[4]+1 do for u=x+f[1],x+f[3]+1 do hf[at(u,v)]=base end end end
    for v=f[2],f[4] do for u=f[1],f[3] do
      local i=at(x+u,y+v)
      local open=b.free and b.free(u,v)
      things[i],keepout[i]=0,open and 1 or 2
      if not open then put(x+u,y+v,'blocker') end
    end end
    places.props[#places.props+1]={s=name,x=x,y=y,light=o.light or b.light,up=b.lampUp,id=o.id}
    kit.settle(x+f[1]-1,y+f[2]-1,x+f[3]+2,y+f[4]+2)
  end
  X.prop=prop
  -- Paint a floor on the tiles of a box. holes is the part of the tiles that stays open.
  local function pave(x0,y0,x1,y1,name,holes)
    for y=y0,y1 do for x=x0,x1 do
      local i=at(x,y)
      if build[i]==0 and (not holes or fbm(x/3.1,y/3.1,1201)*.75+hash(x,y,1202)*.25>holes) then floors[i]=F[name] things[i]=0 keepout[i]=2 end
    end end
  end
  X.pave=pave
  -- Put things at places relative to x,y: {dx,dy,name,...}.
  local function set(x,y,l) for i=1,#l,3 do put(x+l[i],y+l[i+1],l[i+2]) keepout[at(x+l[i],y+l[i+1])]=2 end end
  X.set=set
  -- A road goes from point to point. Two points with false between them stay apart, such as the ends of a bridge.
  local function road(name,ground,l,o)
    o=o or {}
    for i=1,#l-1 do if l[i] and l[i+1] then kit.path(l[i][1],l[i][2],{name=name,to=l[i+1],ground=ground,wide=o.wide or 1.4,most=9000,bridge=o.bridge}) end end
  end
  X.road=road

  -- Build a house. side is the wall with the door, x or y. back lists the things along the back wall, set more things {dx,dy,name},
  -- and counter puts a counter in front of the person. who is {role,look,name,title}.
  local function house(x,y,w,h,o)
    local b=kit.building(x,y,w,h,{wall=o.wall,roof=o.roof,floor=o.floor or 'planks',kind=o.kind or 'home',town=o.town,side=o.side or 'y'})
    b.tint=o.tint
    for i,n in ipairs(o.back or {}) do if n~='' and i<w-1 then put(x+i,y+1,n) end end
    for _,q in ipairs(o.set or {}) do put(x+q[1],y+q[2],q[3]) end
    local mx,my=floor((b.x0+b.x1)/2),floor((b.y0+b.y1)/2)
    if o.counter then for u=b.x0+1,b.x1-1 do if u<b.x1-1 or u==b.x0+1 then put(u,my,'counter') end end my=my-1 end
    for k,q in ipairs(o.who and (type(o.who[1])=='table' and o.who or {o.who}) or {}) do
      person(q[1],q[2],q.x and x+q.x or mx+k-1,q.y and y+q.y or my,{town=o.town,name=q[3],title=q[4],roam=q.roam})
    end
    things[at(b.dx-(b.dx==b.x1 and 1 or 0),b.dy-(b.dy==b.y1 and 1 or 0))]=0
    things[at(b.ox,b.oy)]=0
    if o.sign then
      local sx,sy=b.ox+(b.dx==b.x1 and 0 or 1),b.oy+(b.dx==b.x1 and 1 or 0)
      if o.sign~=true then put(sx,sy,'sign_'..o.sign) keepout[at(sx,sy)]=2 end
    end
    kit.settle(b.x0-1,b.y0-1,b.x1+2,b.y1+2)
    return b
  end
  X.house=house
  -- A ring of plants or stones around x,y.
  local function ring(x,y,r,n,name,o)
    o=o or {}
    for i=0,n-1 do
      local a=i/n*2*pi+(o.turn or 0)
      local u,v=floor(x+cos(a)*r+.5),floor(y+sin(a)*r+.5)
      if not (o.gap and o.gap(u,v)) then put(u,v,name) keepout[at(u,v)]=2 end
    end
  end
  X.ring=ring

  -- The north: the landing, the light, the arch and the cliffs ----------------------------
  function X.north()
    -- The landing in the bay below the red cliffs.
    flat(592,62,605,73,{h=12,ground='steppe',soft=6})
    X.landing={kit.pier(589,68,{name='Redcliff Landing',path=false,seller={name='Mirel Oakes',look='sailor'}})}
    set(592,62,{1,1,'tent',5,0,'crate',6,0,'barrel',6,1,'crate',10,2,'tent',6,5,'campfire',4,7,'logs',12,8,'cart',1,10,'creel',2,11,'creel',12,4,'lamp',2,5,'lamp',8,11,'trough',11,11,'hay'})
    person('folk','drover',601,69,{name='Osk Brannock',title='the wagon man',roam=2})
    place('landing','Redcliff Landing',597,67,13,'Boats lie below the red cliffs.')
    -- The lighthouse on the cape, with the hut of its keeper.
    flat(547,29,565,42,{h=41,soft=3,shore=-1})
    prop('lighthouse',550,31)
    house(558,31,6,6,{wall='stone',roof='shake',back={'hearth','shelf','barrel','bed'},set={{4,4,'table'},{3,4,'chair'}},who={'light','light_keeper','Ansel Gannet','the keeper of the light',roam=3}})
    set(547,29,{9,11,'barrel',10,11,'crate',2,11,'boat',15,11,'logs',17,8,'hay'})
    place('light','Gannet Light',555,37,12,'A lighthouse stands on the red cape.')
    -- An arch of rock over the road, and needles of rock.
    flat(607,83,612,84,{h=17,soft=5,ground='steppe'})
    prop('rockarch',607,83)
    for _,q in ipairs{{622,70},{655,118},{722,136},{574,160},{690,164}} do flat(q[1]-1,q[2]-1,q[1]+2,q[2]+2,{soft=3}) prop('rockneedle',q[1],q[2]) end
    flat(708,54,713,55,{soft=3}) prop('rockarch',708,54)
    -- Birds of prey have their nests at the edge of the red tableland.
    flat(676,48,686,56,{soft=4})
    set(676,48,{2,2,'hay',7,3,'hay',4,6,'hay',5,3,'bones',8,6,'bones',1,5,'bones',9,1,'logs'})
    place('red_cliffs','The High Nests',681,52,9,'Large nests lie at the edge of the cliff.')
  end

  -- The steppe: bones, the dead city, the hunter, the well and the grass camp ----------------
  function X.steppe()
    -- The bones of a beast that no person has seen alive.
    flat(618,150,628,155,{soft=5})
    prop('ribs_far',620,151) prop('ribs_near',620,151) prop('greatskull',628,151)
    place('bones','The Long Bones',623,152,9,'Bones as high as a house lie in the grass.')
    flat(672,82,676,85,{soft=4}) prop('greatskull',672,82)
    -- The dead city: two streets, a square with a bell, and halls without a roof.
    local cx,cy=685,113
    flat(664,98,706,128,{h=15,soft=8})
    pave(664,111,706,114,'palestone',.42) pave(683,98,687,128,'palestone',.42) pave(679,107,691,119,'palestone',.33)
    local function hall(x0,y0,w,h,o)
      o=o or {}
      local x1,y1=x0+w-1,y0+h-1
      pave(x0,y0,x1,y1,'palestone',.43)
      for y=y0,y1 do for x=x0,x1 do
        local edge=(x==x0 or x==x1) and 2 or (y==y0 or y==y1) and 1 or 0
        if edge>0 then
          -- The near walls are lower and have more holes, so the player sees the hall.
          local near=x==x1 or y==y1
          local gate=(x==x1 and abs(y-(y0+y1)/2)<1.1) or (y==y1 and abs(x-(x0+x1)/2)<1.1)
          local r=hash(x,y,1211)
          if not gate and r<(near and .42 or .86) then put(x,y,'brokenwall') keepout[at(x,y)]=2 elseif not gate and r>.93 then put(x,y,'rubble') end
        end
      end end
      if o.columns then for x=x0+2,x1-2,3 do for _,y in ipairs{y0+2,y1-2} do put(x,y,'palecolumn') keepout[at(x,y)]=2 end end end
      for _,q in ipairs(o.set or {}) do put(x0+q[1],y0+q[2],q[3]) keepout[at(x0+q[1],y0+q[2])]=2 end
    end
    hall(665,99,13,9,{set={{2,2,'firebowl'},{10,2,'firebowl'},{6,1,'statue'},{4,5,'rubble'},{9,6,'bones'}}})
    hall(692,98,14,10,{columns=true,set={{7,1,'altar'},{4,4,'candles'},{10,4,'candles'}}})
    hall(666,118,11,10,{set={{2,2,'sarcophagus'},{5,2,'sarcophagus'},{8,2,'sarcophagus'},{2,7,'firebowl'}}})
    hall(694,118,13,10,{set={{2,2,'firebowl'},{10,2,'firebowl'},{6,4,'rubble'},{3,6,'crate'},{9,7,'bones'}}})
    hall(680,121,5,6,{set={{2,1,'shelf'}}})
    for x=664,706,4 do if abs(x-cx)>7 then for _,y in ipairs{110,115} do if things[at(x,y)]==0 then put(x,y,hash(x,y,1213)<.75 and 'palecolumn' or 'rubble') keepout[at(x,y)]=2 end end end end
    for _,q in ipairs{{680,108},{690,108},{680,118},{690,118}} do put(q[1],q[2],'firebowl') keepout[at(q[1],q[2])]=2 end
    prop('oldbell',684,108,{id='bell'})
    for _=1,26 do local x,y=rnd(664,706),rnd(98,128) local i=at(x,y) if things[i]==0 and floors[i]==0 then put(x,y,kit.pick{'rubble','bonegrass','bonegrass','bones','brokenwall'}) keepout[i]=2 end end
    chest(695,100,4) chest(676,105,3) chest(675,126,3) chest(705,121,3)
    spawn('skeleton',674,113,3,{on='night'}) spawn('skeleton',698,113,3,{on='night'}) spawn('skeleton_archer',685,103,2,{on='night'}) spawn('wraith',685,122,2,{on='night'}) spawn('lich',699,103,1,{t=300,on='night'})
    spawn('scorpion',672,121,2) spawn('sand_snake',700,122,2) spawn('gargoyle',698,105,1,{t=200})
    place('city','The Roofless City',cx,cy,22,'Fires burn in the bowls, but no person lives here.')
    -- The camp of a hunter of large game, beside the hunting ground.
    flat(594,118,609,132,{h=17,soft=6})
    set(594,118,{3,2,'tent',10,1,'tent',7,6,'campfire',5,8,'logs',10,7,'logs',2,8,'crate',2,9,'crate',1,10,'barrel',12,4,'cart',13,9,'hay',12,11,'trough',7,12,'dummy',4,12,'bones',14,2,'lamp'})
    prop('trophies',601,119)
    person('harrow','game_hunter',603,125,{name='Harrow Vane',title='the big game hunter'})
    person('folk','ranger',599,127,{name='Tib',title='the tracker',roam=4})
    spawn('horse',607,130,2,{r=3})
    place('hunting_ground','The Hunting Ground',602,125,14,'A camp with trophies stands in the grass.')
    -- The oasis. Its water is quiet, but the sand around it is not.
    local wx,wy=640,85
    flat(630,76,650,94,{h=16,soft=5,round=true})
    for y=wy-9,wy+9 do for x=wx-10,wx+10 do
      local i=at(x,y)
      local d=sqrt(((x-wx)/1.35)^2+(y-wy)^2)+(fbm(x/3,y/3,1221)-.5)*2.4
      if d<3.4 then terrain[i]=T.water hf[i]=14 things[i]=0 keepout[i]=2 elseif d<4.6 then terrain[i]=T.sand hf[i]=15 elseif d<7.6 then terrain[i]=T.grass elseif d<8.8 then terrain[i]=T.dry end
    end end
    kit.settle(629,75,652,96)
    for _,q in ipairs{{632,81},{634,79},{637,77},{642,77},{646,79},{648,83},{647,89},{643,92},{637,91},{633,88},{649,86},{631,84}} do put(q[1],q[2],'palm') keepout[at(q[1],q[2])]=2 end
    for _=1,40 do local x,y=wx+rnd(-9,9),wy+rnd(-8,8) local i=at(x,y) if things[i]==0 and keepout[i]<2 and not wet(i) and not kit.wetTile(x,y) then put(x,y,kit.pick{'tallgrass','flowers','reeds','fern','tallgrass'}) keepout[i]=2 end end
    set(635,88,{0,0,'well',-2,1,'bones',3,2,'tent',2,3,'bones',10,-8,'bones',9,1,'crate'})
    spawn('scorpion',647,86,2,{r=2,t=200}) spawn('scorpion',633,82,2,{r=2,t=200}) spawn('sand_snake',641,91,2,{r=2,t=200})
    chest(645,81,3)
    place('quiet_well','The Quiet Well',wx,wy,11,'Palms and water. No bird sings here.')
    -- The camp of the horse people. They come later in the year.
    flat(655,143,670,157,{soft=6})
    ring(663,150,6,7,'tent',{turn=.3}) set(663,150,{0,0,'campfire',-3,2,'logs',3,-2,'logs',-7,-4,'hay',-6,-5,'hay',6,5,'trough',7,3,'hay',0,-7,'banner',7,-4,'dummy',-7,5,'cart'})
    place('centaur_camp','The Grass Camp',663,150,11,'Tents, hoof marks and a warm fire. Nobody is here.')
  end
  -- The bridge over the gorge. Its deck hangs lower in the middle.
  function X.bridge()
    local x,y0,y1=650,181,196
    flat(646,175,655,180,{h=33,soft=4}) flat(646,198,655,203,{h=33,soft=4})
    for u=x-2,x+3 do for v=180,181 do hf[at(u,v)]=33 end for v=197,198 do hf[at(u,v)]=33 end end
    kit.deckway(x,y0,x+1,y1,'ropewalk',function(_,y) return 33-4.6*sin((y-y0)/(y1+1-y0)*pi) end,{name='The rope bridge'})
    for v=y0-2,y1+2 do for u=x-3,x+4 do local i=at(u,v) if keepout[i]==0 then keepout[i]=1 things[i]=0 end end end
    kit.settle(640,170,662,208)
    for _,u in ipairs{x-1,x+2} do put(u,y0-1,'stake_c') put(u,y1+1,'stake_c') keepout[at(u,y0-1)],keepout[at(u,y1+1)]=2,2 end
    for _,v in ipairs{178,200} do put(x+3,v,'stonelamp') keepout[at(x+3,v)]=2 end
    place('bridge','The Long Drop',651,189,12,'A bridge of ropes hangs over the gorge.')
  end

  -- Cloudstair: the tea house, the round gate, the graves and the field above them -------------
  function X.hills()
    -- The tea house on a terrace above the bay.
    flat(596,250,616,268,{h=16,soft=5,ground='jade'})
    house(600,253,8,7,{wall='paperwall',roof='jadetile',kind='inn',side='y',counter=true,back={'shelf','hearth','barrel','shelf','bed','bed'},set={{6,5,'table'},{1,5,'table'}},who={'tea','tea_woman','Osme Tarn','who keeps the tea house'},sign='inn'})
    set(596,250,{3,11,'table',4,11,'chair',11,11,'table',12,11,'chair',1,12,'stonelamp',15,5,'stonelamp',14,1,'hay',18,3,'well'})
    -- Tea grows in rows on the terrace.
    for y=263,267 do for x=600,614 do if y%2==1 then put(x,y,'bush') keepout[at(x,y)]=2 else keepout[at(x,y)]=1 end end end
    person('folk','reed_woman',610,264,{name='Lin Fallow',title='who picks the tea',roam=4})
    place('tea','The Tea House',606,258,12,'Smoke and the smell of leaves. Osme sells tea and beds.')
    -- A glade in the bamboo with a small altar.
    flat(622,208,634,218,{soft=5,round=true})
    set(628,213,{0,-2,'altar',-3,-3,'stonelamp',3,-3,'stonelamp',-4,1,'flowers',4,2,'flowers',1,4,'flowers',-2,3,'flowers'})
    ring(628,213,8,17,'bamboo',{gap=function(x,y) return abs(x-628)<2 or abs(y-213)<2 end}) ring(628,213,9.6,20,'maple',{turn=.2,gap=function(x,y) return abs(x-628)<3 or abs(y-213)<3 end})
    place('fox_glade','The Fox Glade',628,213,9,'A child cries between the canes. Then it is quiet.')
    -- The round gate, where the road to the graves starts to climb.
    flat(636,268,645,276,{h=26,soft=5})
    prop('roundgate',638,272)
    set(638,274,{-1,1,'stonelamp',5,1,'stonelamp'})
    place('roundgate','The Round Gate',640,273,7,'The road goes through a round gate and up to the clouds.')
    -- The hill of the graves in the mist, and the field of broken weapons above it.
    flat(655,294,671,306,{h=52,soft=3,ground='jade'})
    for j=0,3 do for i=0,4 do local x,y=657+i*3+j%2,296+j*3 if hash(i,j,1231)<.86 then put(x,y,(i+j)%3==0 and 'stele' or 'grave') keepout[at(x,y)]=2 end end end
    set(655,294,{0,0,'stonelamp',16,0,'stonelamp',0,12,'stonelamp',16,12,'stonelamp',8,5,'maple',15,6,'maple',2,10,'candles',9,11,'candles'})
    spawn('wraith',663,303,2,{on='night'}) spawn('wisp',660,298,2,{on='night'}) chest(670,295,4)
    place('grave_hill','The Hill of Names',663,300,10,'Stones with names stand in the mist.')
    flat(670,277,687,289,{h=64,soft=3,ground='greyrock'})
    for _=1,34 do local x,y=rnd(670,687),rnd(277,289) local i=at(x,y) if things[i]==0 and max(abs(x-678),abs(y-283))>2 then put(x,y,kit.pick{'oldblade','oldblade','oldblade','bones','rubble','banner'}) keepout[i]=2 end end
    place('broken_field','The Field of Broken Swords',678,283,10,'Old blades stand in the ground. Your steps are loud here.')
    -- A warm pool between the mountains.
    local px,py=694,240
    for y=py-6,py+6 do for x=px-7,px+7 do local i=at(x,y) local d=sqrt(((x-px)/1.3)^2+(y-py)^2)+(fbm(x/3,y/3,1233)-.5)*2 if d<2.9 then terrain[i],hf[i]=T.water,15 elseif d<5 then hf[i]=16 terrain[i]=d<3.8 and T.cobble or terrain[i] end if d<4.4 then keepout[i]=2 things[i]=0 end end end
    kit.settle(px-8,py-7,px+9,py+8)
    for _,q in ipairs{{-2,0},{0,-1},{1,1},{2,-1},{-1,1},{0,1}} do put(px+q[1],py+q[2],'steam') end
    set(px,py,{-4,-3,'stonelamp',4,-3,'boulder',5,1,'boulder',-5,2,'boulder',-2,-4,'flowers',3,4,'moonbell',2,-4,'moonbell'})
    place('spring','The Warm Hollow',px,py,8,'Steam rises from a pool between the mountains.')
  end

  -- The garden on the isle in the bay -----------------------------------------------------------
  function X.garden()
    local cx,cy=546,238
    -- The isle is a part of the hills. Rock stands at its coast, and one beach lies in the south.
    for y=cy-15,cy+15 do for x=cx-15,cx+15 do
      local i=at(x,y)
      local d=1-sqrt(((x-cx)/12)^2+((y-cy)/11)^2)+(fbm(x/6,y/6,1241)-.5)*.34
      if d>0 and wet(i) and x>=531 then
        rid[i],region[i]=L.ids[2],L.ids[2]
        local shore=d<.16
        local south=y>cy+4 and x>cx-3
        hf[i]=south and 9+min(9,d*34) or shore and 15 or 18
        terrain[i]=shore and (south and T.sand or T.greyrock) or T.jade
      end
    end end
    flat(cx-6,cy-6,cx+5,cy+4,{h=18,soft=2})
    pave(cx-6,cy-6,cx+5,cy+4,'palestone',.24)
    for k=-6,5,3 do for _,q in ipairs{{k,-6},{-6,k}} do if things[at(cx+q[1],cy+q[2])]==0 and q[2]<=4 then put(cx+q[1],cy+q[2],'palecolumn') keepout[at(cx+q[1],cy+q[2])]=2 end end end
    set(cx,cy,{-1,-4,'altar',-3,-1,'statue',2,-2,'statue',3,2,'statue',-4,2,'statue',0,3,'statue',5,-4,'firebowl',-4,-4,'firebowl',4,4,'rubble',-2,5,'brokenwall',5,0,'brokenwall'})
    for _=1,22 do local x,y=cx+rnd(-10,10),cy+rnd(-9,9) local i=at(x,y) if things[i]==0 and floors[i]==0 and keepout[i]==0 and not wet(i) and not kit.wetTile(x,y) and not kit.steep(x,y) then put(x,y,kit.pick{'bush','flowers','statue','fern','palm','bush'}) keepout[i]=2 end end
    for y=cy-12,cy+12 do for x=cx-13,cx+13 do local i=at(x,y) if keepout[i]==0 then keepout[i]=1 end end end
    kit.late('The Still Garden',cx-15,cy-15,cx+15,cy+15)
    place('medusa_isle','The Still Garden',cx,cy,12,'Stone people stand between the flowers. Each one looks to the sea.')
  end

  -- The mire: the place of the reed people and the ways through the water ------------------------
  function X.mire()
    local cx,cy=702,352
    for y=cy-12,cy+12 do for x=cx-14,cx+14 do
      local i=at(x,y)
      local d=1-sqrt(((x-cx)/13)^2+((y-cy)/11)^2)+(fbm(x/5,y/5,1251)-.5)*.3
      if d>0 then hf[i]=9+min(3,d*9) terrain[i]=d<.14 and T.mud or T.bog things[i]=0 keepout[i]=1 elseif d>-.3 then hf[i]=8 terrain[i]=T.murk end
    end end
    kit.settle(cx-15,cy-13,cx+16,cy+14)
    set(cx,cy,{0,0,'campfire',-3,1,'logs',3,-1,'logs',-6,-4,'creel',6,4,'creel',-7,3,'boat',8,-2,'stele',5,-6,'herbrack',-4,6,'mirelamp',7,6,'mirelamp',-9,-2,'mirelamp'})
    place('reed_village','The Drum Isle',cx,cy,12,'A fire pit, nets and carved posts. Drums call from far away.')
  end
  return X
end
