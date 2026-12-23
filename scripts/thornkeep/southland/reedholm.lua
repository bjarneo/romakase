-- Reedholm, the town on posts in the Lantern Mire. All people walk on decks above the dark water. Coordinates are tiles.
local floor,min,max,abs,sqrt,pi=math.floor,math.min,math.max,math.abs,math.sqrt,math.pi
return function(kit,L,X)
  local D,T,F,K,places=kit.D,kit.T,kit.F,kit.K,kit.places
  local at,rnd,hash,fbm,put,wet=kit.at,kit.rnd,kit.hash,kit.fbm,kit.put,kit.wet
  local hf,terrain,floors,things,keepout,region,build,rid=kit.hf,kit.terrain,kit.floors,kit.things,kit.keepout,kit.region,kit.build,kit.rid
  local house,flat,prop,set,place,person,spawn,chest=X.house,X.flat,X.prop,X.set,X.place,kit.person,kit.spawn,kit.chest
  local DECK=14                                -- The height of all decks. The water lies at 8.
  local x0,y0,x1,y1=574,341,634,397
  local town={name='Reedholm',x=606,y=369,r=30,hidden=true,blurb='A town on posts above dark water',like=L.ids[3],tune='southland_reedholm',hunts={'mire_viper','bog_slime','drowned'},raiders={'drowned','bog_slime','drowned','mire_viper'},
    entries={{637,370},{607,400},{637,372},{565,368}}}
  places.towns[#places.towns+1]=town
  local id=#places.towns
  L.reedholm=id
  -- The pool below the town is dark and wide. The bay of the sea begins in the west.
  for y=y0-3,y1+3 do for x=x0-3,x1+3 do
    local i=at(x,y)
    local d=min(x-x0,x1-x,y-y0,y1-y)+(fbm(x/6,y/6,1401)-.5)*7
    if d>2 and terrain[i]~=T.water then terrain[i],hf[i],things[i]=T.murk,8,0 end
  end end
  for y=y0,y1 do for x=x0,x1 do local i=at(x,y) region[i]=100+id if keepout[i]==0 then keepout[i]=1 end end end
  kit.late('Reedholm',x0-3,y0-3,x1+8,y1+10)
  -- The banks where the decks meet the land.
  flat(633,364,643,377,{h=DECK,soft=5,ground='bog'})
  flat(601,395,612,404,{h=DECK,soft=5,ground='bog'})

  -- Decks. A walk is a box of tiles.
  local function deck(ax,ay,bx,by,kind,inside) kit.deckway(ax,ay,bx,by,kind or 'stilt',DECK,{name='Reedholm',house=inside}) end
  -- A house stands on a deck of its own size. A deck clears its tiles, so the signs wait in this list for the walks.
  local signs={}
  local function hut(x,y,w,h,kind,o)
    o.town,o.wall,o.roof=id,o.wall or 'reedwall',o.roof or 'reed'
    local sign=o.sign
    o.sign=sign and true
    local b=house(x,y,w,h,o)
    deck(x,y,x+w-1,y+h-1,kind or 'stiltmat',true)
    if o.job then town[o.job]={b.ox,b.oy} end
    if sign then signs[#signs+1]={b.ox+1,b.oy,sign} end
    return b
  end
  -- Row A in the north: the inn, the mage and the herb woman.
  hut(588,347,10,8,nil,{side='y',tint={1,.98,.9},counter=true,kind='inn',job='inn',sign='inn',back={'barrel','barrel','','hearth','','shelf','bed','bed'},set={{8,6,'table'},{7,6,'chair'},{1,6,'table'}},who={{'inn','reed_woman','Ysolde Marsh','who keeps the Dry Boot'},{'reed_folk','reed_man','Wim',nil,x=2,y=5}}})
  hut(602,347,8,8,nil,{side='y',tint={.8,.86,.98},kind='mage',job='mage',sign='mage',back={'shelf','','','','','shelf'},set={{1,3,'candles'},{6,3,'candles'},{1,6,'cauldron'}},who={{'star','star_mage','Calix Orrery','the star mage',x=6,y=5}}})
  hut(614,348,8,7,nil,{side='y',tint={.84,.99,.78},counter=true,kind='herbs',job='herbs',sign='herbs',back={'herbrack','shelf','','cauldron','shelf','herbrack'},who={'herbs','reed_woman','Maeve Sallow','the herb woman'}})
  hut(626,349,6,6,nil,{side='y',tint={.95,.9,.84},back={'bed','hearth','','shelf'},set={{4,4,'creel'}},who={'reed_folk','reed_man','Aldo Teasel','the net mender',roam=10}})
  -- The star lies in the middle of the floor of the mage.
  deck(604,348,607,351,'starfloor',true)
  L.star={606,350}
  -- Row B in the middle: the boat builder in the west, then the square and the bank.
  hut(588,360,9,8,'stilt',{side='y',tint={.9,.87,.84},kind='boat',job='boat',back={'bench','crate','','logs','crate','barrel','boat'},set={{1,5,'logs'},{7,5,'barrel'}},who={'boat','boatwright','Dorrek Umber','the boat builder'}})
  hut(617,361,7,7,nil,{side='y',tint={1,.95,.8},counter=true,kind='bank',job='bank',sign='bank',back={'strongbox','strongbox','','strongbox','strongbox'},who={'bank','banker','Tobin Lark','the banker'}})
  -- Row C in the south: the cook and the bowyer.
  hut(589,378,9,7,nil,{side='y',tint={.98,.92,.82},counter=true,kind='cook',job='cook',sign='cook',back={'hearth','hearth','','shelf','barrel','creel','barrel'},set={{7,5,'table'},{1,5,'table'}},who={'cook','eel_cook','Big Osric','the eel cook'}})
  hut(613,378,8,7,nil,{side='y',tint={.86,.95,.8},counter=true,kind='bow',job='bow',sign='bow',back={'shelf','bench','','crate','barrel','shelf'},who={'bow','ranger','Ilka Heron','the bowyer'}})
  hut(625,379,6,6,nil,{side='y',back={'bed','','hearth','shelf'},set={{4,4,'loom'}},who={'reed_folk','reed_woman','Mirth Osier','the weaver',roam=10}})

  -- The walks: three rows, and the ways that join them.
  deck(587,355,632,356) deck(585,368,634,370) deck(585,385,632,386)
  deck(610,356,612,364) deck(625,356,626,368) deck(599,370,600,386) deck(622,370,623,386) deck(606,386,607,396)
  -- The square, with a mat in its middle.
  deck(601,363,612,374) deck(604,367,608,371,'stiltmat')
  for _,q in ipairs(signs) do put(q[1],q[2],'sign_'..q[3]) end
  -- Small platforms with a lamp.
  for _,q in ipairs{{599,357},{609,357},{622,357},{632,357},{586,356},{615,371},{632,371},{598,371},{602,387},{624,387},{590,387},{632,384},{605,390},{608,394},{627,371},{627,361},{613,360}} do deck(q[1],q[2],q[1],q[2]) put(q[1],q[2],'mirelamp') end

  -- The harbour. The ship lies on its blocks in the north, and two jetties go out into the bay.
  deck(576,353,585,386,'quay')
  deck(560,367,575,368,'quay') deck(565,379,575,380,'quay')
  prop('halfship',576,355)
  for _,q in ipairs{{576,360},{585,361},{576,372},{576,386},{585,383},{560,367},{565,379}} do put(q[1],q[2],'mirelamp') end
  set(576,353,{8,1,'logs',9,4,'logs',9,1,'crate',1,6,'barrel',2,6,'crate',8,6,'bench',5,11,'creel',1,23,'creel',4,29,'crate',5,29,'crate',4,30,'barrel',1,16,'barrel',8,24,'cart'})
  L.quay={x=580,y=369,berth={{555,370},{560,382}}}

  -- Life on the square.
  town.board={604,365}
  set(601,363,{3,1,'board',0,0,'mirelamp',11,0,'mirelamp',0,11,'mirelamp',11,11,'mirelamp',1,8,'stall',9,9,'stall',10,1,'creel',9,0,'barrel'})
  person('goods','reed_woman',603,371,{town=id,name='Petra Rill',title='the stallholder'})
  person('goods','reed_man',609,371,{town=id,name='Jonne Sedge',title='who sells nets and lamps'})
  prop('lanternmast',606,369)
  person('elder','reed_woman',606,366,{town=id,name='Old Nessa Fenn',title='the oldest woman of Reedholm',roam=3})
  person('crier','reed_man',602,368,{town=id,name='Pip Cattail',title='the crier',roam=5})
  for k,q in ipairs{{630,369},{606,391},{584,366},{611,359},{599,378}} do person('guard','reed_guard',q[1],q[2],{town=id,name=({'Harl Bulrush','Orsa Finn','Gunnar Mire','Teo Lath','Sigrid Weir'})[k],title='the guard',roam=5}) end
  person('reed_folk','reed_man',595,369,{town=id,name='Stig Eelgrass',title='the eel fisher',roam=14}) person('reed_folk','reed_woman',618,369,{town=id,name='Iva Tallow',title='the lamp keeper',roam=14}) person('reed_folk','boatwright',581,360,{town=id,name='Hanne Umber',title='who builds the ship',roam=5})
  person('reed_folk','reed_man',582,376,{town=id,name='Bo Ferrow',title='the ferryman',roam=6}) person('sailor','sailor',566,368,{town=id,name='Cass Merrow',title='the sailor'}) person('adventurer','huntress',612,385,{town=id,name='Runa Arrowell',roam=30})
  -- Boats lie below the houses, and nets hang at the walks.
  for _,q in ipairs{{601,359},{615,373},{593,373},{618,388},{629,360},{596,388},{604,377},{610,380},{571,371},{570,382},{628,373},{607,360}} do local i=at(q[1],q[2]) if floors[i]==0 and build[i]==0 and wet(i) then put(q[1],q[2],'boat') keepout[i]=2 end end
  -- No serpent swims in the harbour.
  kit.chase(546,352,586,390)
  kit.settle(x0-6,y0-6,x1+12,y1+12)
  return town,id
end
