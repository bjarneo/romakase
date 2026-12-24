-- The First Fire: the last cave of the realm, below The Ember Stair. Three embers open its stair after the fall of the Hollow King.
-- Six levels lead down to Surtar, the oldest fire. The bodies of his court are in the pack firstflame. This pack has the rest:
--   core.lua     The state of the story, the embers, the stair and the floats: decks that sink, rise, travel or grow out of light.
--   works.lua    What happens on the levels 1 to 5.
--   court.lua    The rules of the Bale Guard, the Gloam Lord, the Ash Priest and the balewings of the hall.
--   surtar.lua   The fight in The Hearth.
--   saddle.lua   The flight below a roof. A steed can fly in The Hall of Wings and in The Hearth, and nowhere else in a cave.
--   dawn.lua     What comes after the fall: the way up, the feast, the fire of the town and the title.
--   show.lua     The pictures.    words.lua  The texts.    voices.lua  The sounds.
-- scripts/thornkeep/firstfire.lua draws the pictures, builds the cave and tests the rules. places.firstfire holds the places.
-- hero.flags has the prefix firstfire_ for each flag of this pack. core.lua has the list.
local P={}
P.cave='The First Fire'
P.dir='more.firstfire.'
local function part(name) return require(P.dir..name) end

function P.defs(D,kit)
  local T,solid=kit.thing,kit.solid
  -- The stair with three sockets, and the stone beside it.
  T('ff_gate',solid{use='enter',shadow=0,light={255,120,50,74}}) T('ff_stone',solid{use='ff_stone',light={255,140,60,34}})
  -- The ground below a large picture. It has no picture of its own.
  T('ff_block',solid{low=true,shadow=0}) T('ff_wallblock',solid{tall=true,shadow=0})
  T('ff_heap',{use='ff_heap'}) T('ff_vent',{}) T('ff_wheel',solid{use='ff_wheel'})
  T('ff_lamp',solid{light={255,150,64,100,fire=true},out='ff_lamp_out',stir='ff_lamp'}) T('ff_lamp_out',solid{use='kindle',lit='ff_lamp',like='ff_bowl'})
  -- A place to rest. The cold form tells what the hero has to do first.
  T('ff_camp_cold',solid{low=true,use='ff_cold'}) T('ff_camp',solid{low=true,use='ff_rest',light={255,170,84,108,fire=true},stir='ff_camp'})
  T('ff_basket',solid{low=true,use='ff_basket'})
  -- The four bowls of The Dark Gallery burn on each time that a flame touches them.
  T('ff_bowl',solid{use='kindle',lit='ff_bowl_lit'}) T('ff_bowl_lit',solid{like='ff_lamp',light={255,176,84,132,fire=true},out='ff_bowl',stir='ff_lamp'})
  T('ff_way',solid{use='enter',shadow=0}) T('ff_bell',solid{use='ff_bell'}) T('ff_perch',solid{low=true})
  T('ff_column',solid{tall=true}) T('ff_winch',solid{use='ff_winch',low=true}) T('ff_ballista',solid{use='ff_ballista',low=true,shadow=0})
  T('ff_dawn_in',solid{use='enter',light={255,226,170,130}}) T('ff_dawn',solid{use='enter',light={255,196,110,60}})
  T('ff_eternal',solid{light={255,184,92,150,fire=true},use='ff_eternal'})
  T('ff_table',solid{low=true})
  -- The floors. Nobody sees a float: the scene draws the stone, the platform or the light on it.
  for _,name in ipairs{'ff_iron','ff_grate','ff_gallery','ff_hearth','ff_float'} do D.floors[#D.floors+1]=name end
  D.raised.ff_grate=2
  D.decks.ff_float={open=true}
  D.wall('blackglass',nil,nil,nil,true)
  D.soils=D.soils or {}
  for _,name in ipairs{'ff_iron','ff_grate','ff_gallery','ff_hearth'} do D.soils[name]='stone' end
end

-- Large pictures. more/wyrms.lua explains the fields. A picture with the field flat is one piece, because figures stand on it.
P.big={
  ff_city={w=224,h=224,up=120,left=32,foot={0,0,10,0},free=function(i) return i>=3 and i<=7 end},
  ff_port={w=112,h=112,up=62,left=24,foot={0,0,4,0}},
  ff_mouth={w=96,h=112,up=66,left=48,foot={0,0,2,2},flat=true},
  ff_door_1={w=80,h=112,up=76,left=40,foot={0,0,0,0},flat=true},ff_door_2={w=80,h=112,up=76,left=40,foot={0,0,0,0},flat=true},ff_door_3={w=80,h=112,up=76,left=40,foot={0,0,0,0},flat=true},
  ff_platform={w=112,h=80,up=16,left=56,foot={0,0,2,2},flat=true},
  ff_slab={w=112,h=72,up=8,left=56,foot={0,0,2,2},flat=true},
  ff_ferry={w=128,h=104,up=40,left=64,foot={0,0,2,2},flat=true},
  ff_pillar={w=48,h=176,up=128,left=24,foot={0,0,0,0},flat=true},
  ff_hearthfire={w=160,h=144,up=112,left=80,foot={0,0,2,2},flat=true}}

-- Rows ----------------------------------------------------------------------------------------------------
P.set={'firstfire_plate','firstfire_helm','firstfire_gauntlets','firstfire_greaves'}
function P.data(X,kit)
  local add,armour,weapon,supply,make,mob=kit.add,kit.armour,kit.weapon,kit.supply,kit.make,kit.mob
  P.waits={}
  local function icon(id,other)
    if require('atlas').data:find('@i_'..id..' ',1,true) then return id end
    P.waits[#P.waits+1]=id
    return other
  end
  -- A copy without the caves of the embers can still build this pack.
  for i,name in ipairs{'First Ember','Second Ember','Third Ember'} do
    if not X.items['ember_'..i] then add('ember_'..i,name,icon('ember_'..i,'ember'),'key',0,.1,{key=true,text='One of the three embers of The First Fire. It always points down.'}) end
  end
  supply('surtar_ember','Ember of Surtar',icon('surtar_ember','ember'),1200,.5,{kind='good',text='The oldest fire, as large as a fist. A smith can wake it once.'})
  weapon('bale_sword','The Bale Sword',icon('bale_sword','greatsword'),3400,38,57,1.4,2.2,'blades',{style='double',shape='bale_sword',hands=2,w=9,might=62,cleave=true,guard=6,fire=8,named=true,
    fixed={fire=10,might=8,hp=25,crit=6},light={255,156,66,120,fire=true},text='A splinter of the sword of Surtar. The iron is thin, and the fire is the blade.'})
  for _,r in ipairs{
    {'plate','Firstfire Plate','plate','body',3200,33,14,92,{{'surtar_ember',1},{'bale_horn',3},{'silver',8}},{might=44,slow=.02}},
    {'helm','Firstfire Helm','greathelm','head',1500,10,4.5,86,{{'surtar_ember',1},{'bale_horn',2},{'silver',3}},{might=30}},
    {'gauntlets','Firstfire Gauntlets','buckler','hands',1050,2.8,2,80,{{'surtar_ember',1},{'bale_horn',1},{'silver',2}},{plural=true}},
    {'greaves','Firstfire Greaves','chain','legs',1150,3.6,3,82,{{'surtar_ember',1},{'bale_horn',1},{'silver',2}},{plural=true}}} do
    local id='firstfire_'..r[1]
    r[10].form='firstfire'
    armour(id,r[2],icon(id,r[3]),r[4],r[5],r[6],r[7],r[10])
    make(id,1,'forge','smithing',r[8],r[9])
  end
  if X.sets then
    X.sets[#X.sets+1]={id='firstfire',name='Firstfire',pieces=P.set,[2]={fireproof=20},[4]={fireproof=50,burn=4,guard=4},glow={255,150,50},show='fire',
      full='All 4 pieces of Firstfire. The plates remember who carried them first.',source='A smith makes it from the ember of Surtar and the horns of balewings.'}
  end
  local horns={'bale_horn',1,1,.5}

  -- The court. The rules of these creatures are in court.lua, and the times of the blows belong to the movements of the pack firstflame.
  mob('bale_guard','Bale Guard',420,24,38,20,2.7,1.4,2.1,11,190,'foe',{size=4,body=.5,fire=5,daemon=true,force=false,gear=.7,gifts=1,xp=170,voice='bale',pitch=1.12,step='step_giant',sounds='deep',light={255,120,44,40,fire=true},
    drops={{'ember',2,4},horns},deeds={
      {id='bash',act='bash',form='cone',r=2.7,half=.8,time=.98,rest=.75,wait=4,far=2.6,cut=1,shape=false,dmg=1.2,push=2.2,throw=true},
      {id='heavy',act='heavy',form='line',r=3.6,half=.75,kind='fire',time=1.15,rest=1.9,wait=5,far=3.3,dmg=2,push=1},
      {id='sweep',act='sweep',form='cone',r=3.1,half=1.15,time=1.14,rest=1.7,wait=7,far=2.8,cut=2,shape=false,dmg=1.6,push=1.2},
      {id='stomp',act='stomp',form='circle',r=2.7,time=1.05,rest=1.5,wait=9,far=2.4,below=.7,dmg=1.5,push=1.6,throw=true}}})
  mob('gloam_lord','Gloam Lord',380,89,141,12,3,1.5,2.6,12,420,'foe',{size=5,view=30,body=.55,daemon=true,gloam=true,dry=true,force=false,sheds='gloom',gear=1,gifts=2,xp=360,voice='gloam',pitch=.74,sounds='gloom',tune='bale',
    boss={days=3,lair=true,title='He who puts out the lights'},drops={{'gloam_shard',5,8},{'sapphire',1,2}},deeds={
      {id='heavy',act='heavy',form='circle',from='ahead',r=1.7,kind='shadow',time=1.22,rest=1.1,wait=4,far=3,dmg=1.5,push=.8},
      {id='reach',act='reach',form='line',r=7.5,half=.8,kind='shadow',time=1.35,rest=1.2,wait=6,near=2,far=7.5,dmg=1.6,hit={slow=1.4}},
      {id='split',act='split',form='circle',from='target',n=4,spread=2.4,each=.18,r=1.25,kind='shadow',time=1.4,rest=1.2,wait=9,near=1,far=9,dmg=1.4}}})
  mob('ash_priest','Ash Priest',380,26,40,8,2.9,1.6,6.5,11,240,'foe',{size=3,body=.4,fire=3,daemon=true,shot='bolt_fire',force=true,gear=.8,gifts=1,xp=210,voice='seer',pitch=.8,sounds='deep',light={255,140,60,56,fire=true},
    drops={{'ember',2,5},{'ruby',1,1,.5}},deeds={
      {id='fan',act='cast',bolts={sprite='bolt_fire',n=3,spread=.34,dmg=.8},time=.8,rest=.6,wait=5,near=2.2,far=9},
      {id='ash',act='cast',form='circle',from='target',r=1.6,kind='fire',time=1.3,rest=.8,wait=7,far=9,dmg=1.5},
      {id='staff',act='heavy',form='circle',from='ahead',r=1.35,time=1.09,rest=.9,wait=4,far=2.2,dmg=1.3,push=1.8}}})
  -- The balewings of the hall. hall=true tells court.lua that they fly between the pillars.
  local function winged(id,name,hp,lo,hi,o) mob(id,name,hp,lo,hi,8,3.6,1.3,2,14,o.gold,'foe',{size=o.size,body=.4,fire=5,daemon=true,hall=true,gear=o.gear,gifts=o.gifts,xp=o.xp,voice='bale',pitch=o.pitch,step='step_giant',sounds='deep',light={255,128,48,60,fire=true},drops=o.drops,
    deeds={{id='chop',act='heavy',form='circle',from='ahead',r=1.4,kind='fire',time=1.09,rest=1,wait=4,far=2.6,dmg=1.5,push=.8},{id='sweep',act='sweep',form='cone',r=2.6,half=1,kind='fire',time=1.05,rest=.9,wait=6,far=2.5,cut=2,dmg=1.4,push=1}}}) end
  winged('balewing_young','Young Balewing',120,14,22,{size=3,gold=70,xp=80,pitch=1.32,drops={horns}})
  winged('balewing_old','Old Wing',680,44,66,{size=4,gold=260,gear=1,gifts=1,xp=260,pitch=1.04,drops={{'bale_horn',2,2}}})
  local C=X.creatures
  C.balewing_old.look='balewing'
  C.bale_guard.tall,C.gloam_lord.tall=52,62

  -- Surtar. His blows start in surtar.lua, because each phase has rules of its own. These rows are the plain ones.
  mob('surtar','Surtar',2600,39,57,22,3.3,1.5,3,16,2400,'foe',{size=7,view=64,body=.95,fire=9,daemon=true,force=false,light={255,136,52,150,fire=true},phases={.65,.35,words={}},gear=1,gifts=4,xp=1500,voice='surtar',step='step_giant',tune='ff_fight',sounds='deep',relic='bale_sword',
    boss={days=3,lair=true,title='The First Fire',away='He does not come back.'},drops={{'surtar_ember',4,4},{'bale_horn',4,4},{'ruby',2,3}},deeds={
      {id='cleave',act='heavy',till=3,form='line',r=6,half=1,kind='fire',time=1.25,rest=1.2,wait=4,far=5.6,dmg=1.5,push=1.2,sound='ff_sword',can=function(m) return part'surtar'.armed(m) end,land=function(m) part'surtar'.cleaved(m) end},
      {id='sweep',act='sweep',till=3,form='cone',r=5.4,half=1.15,kind='fire',time=1.6,rest=1.15,wait=6,far=4.6,cut=2,dmg=1.4,push=1.6,throw=true,sound='ff_sword',can=function(m) return part'surtar'.armed(m) end},
      {id='lash',act='lash',till=3,form='line',r=8.4,half=.7,time=1.3,rest=1.2,wait=7,near=3.4,far=8.6,dmg=.8,sound='ff_chain',can=function(m) return part'surtar'.free(m) end,land=function(m,t,row) part'surtar'.pull(m,t) end},
      {id='stomp',act='stomp',till=3,form='circle',r=3.4,time=1.3,rest=1.1,wait=8,far=3,dmg=1.3,push=1.8,throw=true,start=function(m) part'surtar'.low(m) end},
      {id='breath',act='breath',phase=2,form='cone',r=8.4,half=.42,kind='fire',mouth={2.6,60},time=1.7,rest=1.2,wait=9,near=2,far=9,dmg=1.5,sound='breath'},
      {id='wing',act='wing',phase=2,form='cone',r=7,half=.7,kind='wind',time=1.67,rest=.9,wait=11,near=1,far=6.5,dmg=.5,push=3.6,throw=true},
      {id='rise',act='rise2',opens=2,land=function(m) part'surtar'.plates(m) end,phase=2,till=2,form='circle',r=4.6,kind='fire',time=1.4,rest=1.4,wait=99,dmg=1,push=2.4},
      {id='flare',act='rise2',opens=3,land=function(m) part'surtar'.plates(m) end,phase=3,form='circle',r=4.6,kind='fire',time=1.4,rest=1.4,wait=99,dmg=1,push=2.4}}})
  -- The steed of the halls. Its row comes last, because a save holds the number of a mount.
  X.mounts[#X.mounts+1]={id='gryphon_ash',name='Ash Gryphon',speed=1.5,brave=true,hall=true,step='step_paw',gift='It flies below the roof of The Hall of Wings.',from='It waits on a chain in The Hall of Wings.'}
  P.mount=#X.mounts
  part'words'.data(X,kit,P)
end

-- The young balewing is a smaller body with a brighter skin, and the steed of the halls has the grey of ash.
function P.cast(add,C)
  local function with(o,q) local t={} for k,v in pairs(o) do t[k]=v end for k,v in pairs(q) do t[k]=v end return t end
  if C.balewing then add('balewing_young','fiend',with(C.balewing.o,{c=0x9a3c30,front=0xb04c34,dark=0x4a2a30,fur=0x3a2630,horn=0x6a5450,wings=0x9a2c22,wingBone=0x4a2024,chain=false,k=1.5}),170,130) end
  if C.gryphon_saddled then
    local ash={c=0x8a8088,belly=0xb4acb0,coat=0x6a626c,ruff=0x4a444e,hood=0xc8c0c2,hood2=0xaaa2a8,arm=0x766e78,arm2=0x8a828a,mid=0x4e4752,mid2=0x5c5560,tip=0x2a2630,tip2=0x3a3440,tuft=0x3a3440,beak=0xd8923a,claw=0x2a2630,eye=0xff9a3a,saddle=0x4a3430,cloth=0x7a2a20,trim=0xd89a4a}
    local o=with(C.gryphon_saddled.o,ash)
    add('gryphon_ash','gryphon',o,120,100)
    C.mounts.gryphon_ash=with(o,{ridden=true})
  end
end

function P.models(M,kit)
  local Arms=kit and kit.Arms
  if not Arms or not Arms.weapon then return end
  -- A thin black iron in a blade of fire, with a guard like two horns.
  Arms.weapon('bale_sword','double',21,{8,0,20,0},function(p)
    local iron,horn,fire,hot,white=0x2c262e,0x4a3c42,0xf0541c,0xff9a2c,0xffe08a
    p.rod(-6.4,2,.86,.9,0x3a2a30) for i=0,2 do p.ring(-4.8+i*2.2,1.05,.5,0x8a5a34) end p.ring(-6.8,1.35,.9,0xff8a2a)
    for k=-1,1,2 do p.bar(2.2,k*.6,3,k*3.4,1.2,.9,horn) p.bar(3,k*3.4,6.4,k*5,.9,.12,horn) p.bar(5,k*4.4,6.4,k*5,.4,.1,hot,true) end
    p.bar(2.6,0,15,0,2.3,2,fire,true) p.bar(15,0,20.8,0,2,.1,fire,true) p.bar(3.4,.2,17.4,.2,1.2,.3,hot,true) p.bar(4,.1,11,.1,.45,.3,white,true)
    p.bar(2.4,0,12.4,0,.62,.3,iron)
    for k=-1,1,2 do p.bar(8,k*1.7,10.2,k*3,.8,.1,hot,true) p.bar(12.4,k*1.6,14.6,k*2.7,.7,.1,fire,true) end
  end,{runes=true})
end

function P.game(G,kit)
  if not require('world').places.firstfire then return end
  P.rules={}
  for _,name in ipairs{'core','show','saddle','court','works','surtar','dawn'} do P.rules[name]=part(name) end
  for _,name in ipairs{'core','saddle','court','works','surtar','dawn','show'} do P.rules[name].game(G,kit,P) end
end
function P.deeds(M,kit) if require('world').places.firstfire then part'words'.deeds(M,kit,P) end end
function P.ui(U,kit) if require('world').places.firstfire then part'words'.ui(U,kit,P) end end
function P.voices(specs,families) part'voices'(specs,families) end
function P.music(themes)
  -- The deep hums on two notes, the dark has almost no tune, the fight has the horn, the morning is the tune of a town, and the feast is a fast dance.
  themes.ff_deep={like='deep',key='E phr',bpm=56,hall=2.6,
    parts={drum={'kettle',vol=.5,beat='b.......|....b...',room=.7},clap={'rim',vol=.16,pan=.45,beat='....r...|......r.',room=.8}},
    A={chords='Em | F | Em | Dm | Em | F | Dm | Em',
      tune='z4 b4 | a6z2 | z4 g4 | f6z2 | z4 e2g2 | a4 f4 | d6z2 | e6z2',
      second=false},
    B={chords='Am | Em | F | Em | Dm | Em | F | Em',
      tune="z8 | z4 e4 | c'6z2 | z4 b4 | z8 | z4 g4 | f4 c4 | e6z2",
      second='A,4 C4 | B,4 G,4 | A,4 F,4 | G,6z2 | F,4 A,4 | G,4 E,4 | F,4 A,4 | E,6z2'}}
  themes.ff_dark={like='deep',key='B phr',bpm=46,hall=3.8,rest=30,
    parts={tune={'glass',vol=.7,pan=-.3,room=.9}},
    A={chords='B5 | C | B5 | Am | Bm | C | C | B5',
      tune='z6 f2 | g6z2 | z8 | e6z2 | z6 d2 | e4 c4 | z8 | B6z2',
      second=false},
    B={chords='Bm | C | Am | B5 | Bm | C | Am | B5',
      tune='z8 | z4 g4 | e6z2 | z8 | z4 f4 | e6z2 | z4 c4 | z8',
      second='F,4 D,4 | E,4 G,4 | C4 A,4 | B,6z2 | F,4 D,4 | G,4 E,4 | A,4 E,4 | B,,6z2'}}
  themes.ff_fight={like='boss',fight=true,key='G phr',bpm=164,
    I={chords='Gm | Ab'},
    A={chords='Gm | Ab | Gm | Fm | Gm | Eb | Ab | Gm',
      tune='G,3A, B,2D2 | C3E C2A,2 | D3E D2B,2 | C3B, A,2F,2 | G,3B, D2G2 | B3A G2E2 | A3G E2C2 | D6z2',
      second="d4 g4 | e4 c4 | g4 d4 | f4 c4 | b4 g4 | g4 b4 | c'4 a4 | b6z2"},
    B={chords='Eb | Bb | Cm | Gm | Eb | Fm | Ab | Gm',
      tune='E3F G2B2 | F3E D2B,2 | E3D C2G,2 | D6z2 | G3A B2G2 | A3G F2C2 | E3F A2c2 | B6z2',
      second='g4 e4 | d4 f4 | g4 e4 | b4 g4 | e4 g4 | c4 f4 | c4 a4 | g6z2'}}
  themes.ff_dawn={like='town_green',key='G maj',bpm=84,hall=1.6,
    A={chords='G | D/F# | Em | C | G/B | Am | D | G',
      tune='d3 e d2 | A3 B A2 | G2 B2 e2 | g4 e2 | d3 c B2 | c3 B A2 | F2 A2 d2 | B6',
      second='B4 G2 | F4 D2 | E4 G2 | G4 c2 | G4 D2 | E4 C2 | D4 F2 | G6'},
    B={chords='Em | Bm | C | G | Am | Em | D | D',
      tune='b3 a g2 | f3 e d2 | e2 g2 e2 | d4 B2 | c3 d e2 | g3 f e2 | d2 f2 a2 | a4 z2',
      second='g4 e2 | d4 B2 | c4 G2 | B4 G2 | A4 c2 | B4 G2 | A4 F2 | F4 z2'},
    C={chords='C | G/B | Am | Em | C | G/B | Am D | G',
      second='g3 f e2 | d4 B2 | c3 B A2 | B6 | e3 d c2 | d4 B2 | c2 A2 F2 | G6',harp={pick='135356|146564'}}}
  themes.ff_feast={like='tavern',key='G maj',bpm=118,
    A={chords='G | C | G | D | G | C | D | G',
      tune="d2gd Bdgd | e2ge cege | d2gd Bdgb | a2ga f2d2 | d2gd Bdgd | e2ge cegc' | agfe f2d2 | g4 d2z2",
      second="b4 g4 | c'4 g4 | b4 d4 | f4 a4 | b4 g4 | g4 e4 | d4 a4 | b6z2"},
    B={chords='Em | D | C | G | Em | D | C D | G',
      tune='e2ge B2e2 | d2fd A2d2 | c2ec G2c2 | B2dB G2d2 | e2ge b2e2 | a2fa d2a2 | gece f2d2 | g4 G2z2',
      second='g4 e4 | f4 d4 | e8 | d8 | b4 g4 | f4 a4 | c4 a4 | b6z2'},
    C={chords='C | G | Am | Em | C | G | D | G',
      tune="c2ec g2e2 | B2dB g2d2 | c2Ac e2a2 | b2gb e2b2 | c2ec g2c'2 | b2gd B2d2 | a2fd A2f2 | g4 d2z2",
      second='e4 c4 | d4 B4 | a4 c4 | g4 b4 | g4 e4 | d4 g4 | f4 d4 | b6z2'}}
end
function P.trial(T) part'surtar'.trial(T,P) end
return P
