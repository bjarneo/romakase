-- Dustwall, the ranch town in the closed valley. Coordinates are tiles.
local floor,min,max,abs,sqrt,sin,cos,pi=math.floor,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.pi
return function(kit,L,X)
  local D,T,F,K,places=kit.D,kit.T,kit.F,kit.K,kit.places
  local at,rnd,hash,fbm,put,wet=kit.at,kit.rnd,kit.hash,kit.fbm,kit.put,kit.wet
  local hf,terrain,floors,things,keepout,region,build,roadmap=kit.hf,kit.terrain,kit.floors,kit.things,kit.keepout,kit.region,kit.build,kit.roadmap
  local house,flat,prop,pave,set,place,person,spawn,chest=X.house,X.flat,X.prop,X.pave,X.set,X.place,kit.person,kit.spawn,kit.chest
  local cx,cy=656,457
  local x0,y0,x1,y1=628,434,684,480            -- The palisade.
  local H=15
  -- The town row comes first, so that its number is known.
  local town={name='Dustwall',x=cx,y=cy,r=28,hidden=true,blurb='A ranch town between grey mountains',like=L.ids[4],tune='southland_dustwall',hunts={'jackal','boar','rustler'},raiders={'bandit','brigand','bandit','wolf'},
    entries={{655,431},{655,484},{624,455},{688,455}}}
  places.towns[#places.towns+1]=town
  local id=#places.towns
  L.dustwall=id
  -- The floor of the valley is level inside the palisade.
  flat(x0,y0,x1,y1,{h=H,soft=7,ground='grass'})
  for y=y0,y1 do for x=x0,x1 do local i=at(x,y) region[i]=100+id keepout[i]=1 local n=fbm(x/9,y/9,1301) if n>.58 then terrain[i]=T.dry elseif n<.36 then terrain[i]=T.forest end end end
  local function street(ax,ay,bx,by,g) for y=ay,by do for x=ax,bx do local i=at(x,y) terrain[i]=T[g or 'dirt'] roadmap[i]=1 end end end

  -- The hill of the keep, in the north-west. Rock shows at its near sides, and a ramp goes down to the street in the east.
  local TOP=H+15
  for y=y0+2,450 do for x=x0+2,652 do
    local h=x<=646 and TOP or y>=447 and max(H,TOP-(x-646)*2.4)
    if h then local i=at(x,y) hf[i]=h if (y>=449 or x==646 and y<447 or x==x0+2 or y==y0+2) and h>H+7 then terrain[i]=T.greyrock else terrain[i]=T.dry end keepout[i]=2 end
  end end
  for y=447,449 do for x=632,653 do terrain[at(x,y)]=T.dirt roadmap[at(x,y)]=1 end end
  kit.settle(x0,y0,656,454)

  -- The square with its picture, and the four streets.
  street(653,y0,657,y1) street(x0,453,x1,457)
  pave(649,449,662,462,'palestone') pave(649,449,662,462,'palestone',.1)
  for y=452,459 do for x=652,659 do local i=at(x,y) floors[i]=F['mosaic'..(1+(x>=656 and 1 or 0)+(y>=456 and 2 or 0))] things[i]=0 keepout[i]=2 end end
  -- Broken columns and walls of an older town stand around the square.
  set(649,449,{0,0,'palecolumn',13,0,'palecolumn',0,13,'palecolumn',13,13,'palecolumn',5,-1,'brokenwall',-1,5,'brokenwall',14,3,'brokenwall',2,14,'brokenwall'})
  set(649,449,{3,1,'lamp',11,1,'lamp',1,11,'lamp',12,11,'lamp',12,6,'stall',1,3,'board',6,13,'stall'})
  town.board={650,452}

  -- The keep. Its lord is the Marshal.
  local b=house(632,437,13,10,{wall='palewall',roof='battlement',floor='marble',kind='hall',town=id,side='y',
    back={'brazier','banner','','','','throne','','','','banner','brazier'},set={{3,4,'pillar'},{9,4,'pillar'},{3,7,'pillar'},{9,7,'pillar'},{1,8,'brazier'},{11,8,'brazier'}},
    who={{'marshal','dust_guard','Ida Redfern','the Marshal of Dustwall',x=6,y=2},{'guard','dust_guard','Coll Brannet','the hall guard',x=4,y=7},{'guard','dust_guard','Dagny Stroud','the hall guard',x=8,y=7},{'noble','rancher','Corwin Hale','who owns the herds',x=8,y=3,roam=2}}})
  b.high=true
  for y=438,445 do for x=637,639 do floors[at(x,y)]=F.carpet end end
  town.hall={b.dx,b.dy+2}
  set(632,447,{0,1,'lamp',12,1,'lamp',4,0,'banner',8,0,'banner',1,0,'barrel',11,0,'crate'})
  prop('watchtower',648,440)

  -- The mine. Its mouth lies inside the palisade, and guards watch it.
  X.mine={675,436}
  -- Shops. The inn, the healer and the mage live in the old ruins.
  local function shop(job,b) town[job]={b.ox,b.oy} end
  shop('smith',house(664,440,8,7,{wall='brick',roof='shake',floor='flag',kind='smith',town=id,side='y',counter=true,sign='smith',back={'shelf','','anvil','forge','','barrel'},who={'smith','smith','Brannoc Hale','the smith'}}))
  shop('stable',house(666,461,9,7,{wall='log',roof='shake',floor='dungeon',kind='stable',town=id,side='x',sign='stable',back={'hay','hay','trough','','hay','barrel','hay'},set={{1,5,'hay'},{4,5,'crate'}},who={'stable','drover_w','Juno Marr','the horse trader'}}))
  shop('tailor',house(640,464,7,7,{wall='timber',roof='shake',kind='tailor',town=id,side='x',counter=true,sign='tailor',back={'loom','shelf','','bale','shelf'},set={{5,5,'bale'}},who={'tailor','seamstress','Sella Voss','the tailor'}}))
  shop('bank',house(664,470,7,6,{wall='palewall',roof='slate',floor='marble',kind='bank',town=id,side='y',counter=true,sign='bank',back={'strongbox','strongbox','','strongbox','strongbox'},who={'bank','banker','Orsen Pike','the banker'}}))
  shop('inn',house(630,461,8,9,{wall='palewall',roof='shake',kind='inn',town=id,side='x',counter=true,sign='inn',back={'barrel','barrel','','hearth','shelf','bed'},set={{6,7,'table'},{1,7,'bed'},{3,7,'table'},{4,7,'chair'}},who={{'inn','rancher','Pell Garrick','the innkeeper'},{'folk','drover','Rusk',nil,x=5,y=6}}}))
  shop('heal',house(640,474,7,6-1,{wall='palewall',roof='shake',kind='heal',town=id,side='y',sign='heal',back={'shelf','bed','','altar','bed'},who={'heal','healer','Nima Dorn','the healer'}}))
  shop('mage',house(674,440,7,7,{wall='palewall',roof='tile',floor='carpet',kind='mage',town=id,side='y',counter=true,sign='mage',back={'shelf','cauldron','','candles','shelf'},who={'mage','mage','Vey Ashlock','the spellwright'}}))
  -- Homes.
  house(676,462,6,6,{wall='log',roof='shake',town=id,side='y',back={'bed','hearth','','shelf'},set={{4,4,'table'}},who={'folk','drover_w','Lena Cord','the washer',roam=9}})
  house(675,471,6,6,{wall='timber',roof='shake',town=id,side='x',back={'hearth','shelf','','bed'},set={{1,4,'table'}},who={'folk','drover','Milo Gant','the herder',roam=9}})
  house(630,472,7,6,{wall='log',roof='shake',town=id,side='x',back={'bed','bed','','hearth','shelf'},set={{1,4,'table'},{2,4,'chair'}},who={'folk','rancher','Abel Stroud','the old herder',roam=9}})
  -- The old walls around the inn and the healer. Grass grows between them.
  set(628,434,{1,33,'brokenwall',9,26,'brokenwall',11,28,'palecolumn',10,34,'palecolumn',19,38,'brokenwall',19,35,'palecolumn',10,42,'brokenwall',20,44,'brokenwall',21,41,'palecolumn',46,14,'brokenwall',54,13,'palecolumn',54,6,'brokenwall',45,5,'brokenwall'})
  -- Things of work: hay, carts, bales and troughs.
  set(662,461,{1,1,'hay',2,3,'trough',1,5,'hay'}) set(647,463,{1,1,'bale',1,3,'bale',2,8,'cart'}) set(658,440,{2,1,'crate',3,2,'crate',2,4,'barrel'}) set(660,470,{1,1,'cart',0,4,'barrel'})
  for _,q in ipairs{{651,440},{659,440},{651,470},{659,470},{645,452},{641,459},{670,451},{670,459}} do if things[at(q[1],q[2])]==0 and build[at(q[1],q[2])]==0 then put(q[1],q[2],'lamp') keepout[at(q[1],q[2])]=2 end end
  -- Paths of dirt join the doors with the streets.
  for _,job in ipairs{'smith','stable','tailor','bank','inn','heal','mage'} do
    local x,y=town[job][1],town[job][2]
    for _=1,24 do
      if roadmap[at(x,y)]>0 or floors[at(x,y)]>0 then break end
      for b=0,1 do for a=0,1 do local i=at(x+a,y+b) if build[i]==0 and floors[i]==0 and roadmap[i]==0 then terrain[i]=T.dirt end end end
      local dx=x<653 and 1 or -1 local dy=y<453 and 1 or -1
      local toX,toY=abs(x-655),min(abs(y-455),abs(y-455))
      if toX<toY then if build[at(x+dx,y)]==0 then x=x+dx else y=y+dy end else if build[at(x,y+dy)]==0 then y=y+dy else x=x+dx end end
    end
  end

  -- The palisade with four gates and four towers.
  for x=x0,x1 do for _,y in ipairs{y0,y1} do if x<653 or x>657 then local i=at(x,y) put(x,y,(x==x0 or x==x1) and 'stake_c' or 'stake_x') keepout[i]=2 floors[i]=0 end end end
  for y=y0+1,y1-1 do for _,x in ipairs{x0,x1} do if y<453 or y>457 then local i=at(x,y) put(x,y,'stake_y') keepout[i]=2 floors[i]=0 end end end
  prop('ranchgate_x',653,y0) prop('ranchgate_x',653,y1) prop('ranchgate_y',x0,453) prop('ranchgate_y',x1,453)
  for _,q in ipairs{{681,436},{681,477},{629,478-1}} do prop('watchtower',q[1],q[2]) end
  -- People of the streets.
  for k,q in ipairs{{655,437},{655,477},{631,455},{681,455},{673,437}} do person('guard','dust_guard',q[1]+(q[1]==655 and 2 or 0),q[2],{town=id,name=({'Rolf Tanner','Hetty Marsh','Garet Lyle','Isbel Crane','Ott Barrow'})[k],title='the guard',roam=4}) end
  person('goods','drover',661,454,{town=id,name='Tam Orley',title='the stallholder'})
  person('goods','drover_w',655,461,{town=id,name='Bess Carrow',title='who sells seeds and tools'})
  person('crier','drover',651,455,{town=id,name='Hob Tully',title='the crier',roam=3})
  person('dust_folk','drover_w',660,449,{town=id,name='Wren Hollis',title='the ranch hand',roam=12}) person('dust_folk','drover',648,460,{town=id,name='Cade Fallon',title='the ranch hand',roam=12}) person('dust_folk','rancher',663,457,{town=id,name='Silas Dunn',title='the old drover',roam=8})
  person('adventurer','huntress',647,456,{town=id,name='Kestrel Rowe',roam=40})
  spawn('hen',647,472,3,{r=3}) spawn('hen',661,466,2,{r=2}) spawn('horse',661,464,1,{r=1})
  for _=1,46 do local x,y=rnd(x0+1,x1-1),rnd(y0+1,y1-1) local i=at(x,y) if things[i]==0 and floors[i]==0 and build[i]==0 and keepout[i]<2 and roadmap[i]==0 and terrain[i]~=T.dirt then put(x,y,kit.pick{'tallgrass','flowers','tallgrass','bush','tallgrass','brokenwall'}) end end
  kit.settle(x0-8,y0-8,x1+9,y1+9)

  -- The ranch outside the gates --------------------------------------------------------------
  -- fence closes a box with one gate. gate is {x,y}.
  local function fence(ax,ay,bx,by,gate)
    for x=ax,bx do for _,y in ipairs{ay,by} do if not (gate[1]==x and gate[2]==y) then put(x,y,'fence_x') keepout[at(x,y)]=2 end end end
    for y=ay+1,by-1 do for _,x in ipairs{ax,bx} do if not (gate[1]==x and gate[2]==y) then put(x,y,'fence_y') keepout[at(x,y)]=2 end end end
  end
  -- Fields of cotton and turnips in the east.
  flat(689,441,707,470,{h=H,soft=5,ground='grass'})
  for _,q in ipairs{{690,442,706,451,'cotton'},{690,460,706,469,'turnip'}} do
    fence(q[1],q[2],q[3],q[4],{q[1],q[2]==442 and 447 or 464})
    for y=q[2]+1,q[4]-1 do for x=q[1]+1,q[3]-1 do local i=at(x,y) floors[i]=F.field keepout[i]=2 if y%2==(q[2]+1)%2 then put(x,y,q[5]) end end end
  end
  street(685,454,708,456)
  set(688,441,{0,10,'cart',0,20,'hay',20,8,'lamp',20,20,'hay',1,17,'barrel',20,14,'bale'})
  person('dust_folk','drover_w',698,455,{name='Ada Finch',title='who grows cotton',roam=5}) person('dust_folk','rancher',700,458,{name='Old Mott',title='who grows turnips',roam=5})
  -- Pastures with cows, sheep and horses in the west, with a pond and a wind pump.
  flat(597,440,622,474,{h=H,soft=6,ground='grass'})
  local px,py=607,468
  for y=py-6,py+6 do for x=px-9,px+9 do local i=at(x,y) local d=sqrt(((x-px)/1.5)^2+(y-py)^2)+(fbm(x/3,y/3,1311)-.5)*2 if d<3.8 then terrain[i],hf[i]=T.water,13 things[i]=0 keepout[i]=2 elseif d<4.9 then terrain[i]=T.sand hf[i]=14 elseif d<6 and hash(x,y,1312)<.3 then put(x,y,'reeds') keepout[i]=2 end end end
  fence(598,441,609,451,{609,447}) fence(612,441,621,451,{616,451})
  set(598,441,{2,2,'trough',9,9,'hay',15,2,'hay',21,9,'trough',2,17,'hay',24,18,'hay',12,12,'trough'})
  prop('windpump',615,461)
  spawn('cow',603,446,3,{r=6}) spawn('calf',606,448,2,{r=3}) spawn('goat',613,470,2,{r=3}) spawn('sheep',616,445,3,{r=5}) spawn('cow',612,456,2,{r=5}) spawn('horse',602,458,2,{r=6}) spawn('sheep',619,470,2,{r=4}) spawn('hen',617,463,2,{r=2})
  person('dust_folk','drover',611,457,{name='Jory Beck',title='who keeps the cows',roam=6}) person('dust_folk','rancher',617,464,{name='Wat Sorrel',title='who mends the pump'})
  street(623,453,627,457) street(611,454,622,456)
  kit.settle(585,430,712,482)
  -- Two meadows without trees. The player can build a house there.
  for _,q in ipairs{{662,483,684,495},{708,441,716,454}} do
    flat(q[1],q[2],q[3],q[4],{h=H,soft=3,ground='grass'})
    for y=q[2],q[4] do for x=q[1],q[3] do local r=hash(x,y,1321) if r<.2 then put(x,y,r<.06 and 'flowers' or 'tallgrass') end end end
  end
  place('ranch','The Long Pasture',609,457,12,'Cows stand at a pond. A pump turns in the wind.')
  return town,id
end
