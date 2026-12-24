-- The wyrms: the Rime Wyrm of the snow, the Blind Wyrm of the sand, the Gloam Wyrm of the dark, and Orm the Elder below The Wyrm Stair.
-- The pack wyrm has the long body and its movements. This file has the rules of the wyrms, their tracks and their cave.
-- scripts/thornkeep/wyrms.lua draws the pictures, builds the cave and tests the rules. places.wyrms holds the places of all secrets.
local P={}
local floor,ceil,min,max,abs,sqrt,sin,cos,pi,atan2=math.floor,math.ceil,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.pi,math.atan2
local rnd=math.random
local CAVE='The Wyrm Stair'
P.cave=CAVE

function P.defs(D,kit)
  local T,solid=kit.thing,kit.solid
  -- The skull of an old wyrm in the ice. Its throat is the way down.
  T('wyrm_gate',solid{use='enter',shadow=0,light={120,205,255,96}})
  -- The ground below a large picture. It has no picture of its own.
  T('wyrm_block',solid{low=true,shadow=0})
  -- A bowl of stone with old fat. It needs only a flame. The field lit names its warm form, so each rule for cold lamps works here too.
  T('wyrm_bowl',solid{use='kindle',lit='wyrm_bowl_lit'}) T('wyrm_bowl_lit',solid{light={255,176,84,118,fire=true},out='wyrm_bowl',move=21})
  -- The bowls at the door of ice are empty, so they need a log first.
  T('wyrm_bowl_dry',solid{use='wyrm_fuel'})
  -- What the hero can find: a sledge with logs, the old skin of a wyrm, and the captain with his book.
  for _,name in ipairs{'wyrm_sledge','wyrm_slough','wyrm_captain'} do T(name,solid{low=true,use='wyrm_find'}) end
  -- Ribs that stand at both sides of a way, and stones with a wyrm on them.
  T('wyrm_rib_l',solid{tall=true}) T('wyrm_rib_r',solid{tall=true}) T('wyrm_stone',solid{v=3})
  -- The light of the deep levels: a shard of old ice that glows.
  T('wyrm_shard',solid{v=2,light={110,215,255,84}})
  -- The armoury has the metal, and the deep levels of this cave have its veins.
  if not D.things.skysilver_rock then T('skysilver_rock',solid{use='mine',ore='skysilver_ore',glint=true,light={150,255,228,40}}) end
  for _,name in ipairs{'blackice','whiteice','tunnelfloor','bonefloor','ringfloor'} do D.floors[#D.floors+1]=name end
  -- The picture in the floor of The Ring Hall has 16 parts with 4 by 4 tiles each.
  for i=1,16 do D.floors[#D.floors+1]='ringfloor'..i end
  D.wall('tunnelwall')
  -- What the ground of a floor throws up when a wyrm breaks it. The pack wyrm reads this list.
  D.soils=D.soils or {}
  for name,soil in pairs{blackice='snow',whiteice='snow',tunnelfloor='stone',bonefloor='stone',ringfloor='stone'} do D.soils[name]=soil end
  for i=1,16 do D.soils['ringfloor'..i]='stone' end
end

-- Large pictures ---------------------------------------------------------------------
-- A large picture stands on closed tiles without a picture. Its anchor is the north corner of a tile. w and h are its size in pixels, up is
-- the part of its height above the anchor, and left the part of its width on the left of it. foot is the box of its tiles from the anchor.
-- free(i,j) is true for the open tiles of its foot. The art script cuts a picture into columns of 16 pixels, and each column has the depth
-- of its nearest tile, so the hero can walk behind the picture and in front of it.
P.big={
  wyrm_skull={w=208,h=192,up=112,left=96,foot={0,0,4,3},free=function(i,j) return i==2 and j==3 end},
  wyrm_door={w=112,h=80,up=52,left=32,foot={0,0,2,0}},
  wyrm_bell={w=96,h=96,up=62,left=40,foot={0,0,1,0}},
  wyrm_ship={w=256,h=208,up=96,left=80,foot={0,0,8,2},free=function(i) return i==5 end},
  giant_ribs_far={w=176,h=144,up=78,left=48,foot={0,0,6,0},free=function(i) return i==1 or i==3 or i==5 end},
  giant_ribs_near={w=176,h=144,up=66,left=48,foot={0,0,6,0},free=function(i) return i==1 or i==3 or i==5 end},
  giant_skull={w=128,h=144,up=84,left=64,foot={0,0,2,2}},
  giant_hand={w=80,h=80,up=50,left=40,foot={0,0,1,1}}}
local COL=16
-- Return the depth of each column. The tests use the same function.
function P.columns(b)
  local n,out=b.w/COL,{}
  local f=b.foot
  for k=1,n do
    local x0=-(b.left or b.w/2)+(k-1)*COL
    local x1=x0+COL
    for j=f[2],f[4] do for i=f[1],f[3] do
      local c=(i-j)*16
      if c-16<x1 and c+16>x0 then out[k]=max(out[k] or -99,i+j+1) end
    end end
  end
  -- A part that hangs over the side takes the depth of the closest column.
  for k=1,n do if not out[k] then for d=1,n do local q=out[k+d] or k>d and out[k-d] if q then out[k]=q break end end end end
  return out
end

-- Creatures, items and texts --------------------------------------------------------
-- The pieces of Wyrmscale Plate. They are armour for four places of the body.
local WYRMSCALE={'wyrmscale_plate','wyrmscale_helm','wyrmscale_gauntlets','wyrmscale_greaves'}
P.set=WYRMSCALE
-- The wyrms whose first fall leaves a named thing. The thing comes again until the hero has held it.
local gives={rime_wyrm='long_winter',blind_wyrm='still_bell',gloam_wyrm='nightcoil',orm='ringhew'}
P.gives=gives
function P.data(X,kit)
  local add,armour,weapon,supply,make,mob=kit.add,kit.armour,kit.weapon,kit.supply,kit.make,kit.mob
  -- An item without a picture of its own shows an older one. P.waits lists these items.
  P.waits={}
  local function icon(id,other)
    if require('atlas').data:find('@i_'..id..' ',1,true) then return id end
    P.waits[#P.waits+1]=id
    return other
  end
  add('ember_3','Third Ember',icon('ember_3','ember'),'key',0,.1,{key=true,text='The third of the three embers of The First Fire. It always points down.'})
  supply('wyrm_scale','Wyrm Scale',icon('wyrm_scale','scale'),110,.5,{kind='good',text='As large as a hand, and still warm on one side. A smith makes armour from it.'})
  -- The armoury has the metal of this ore. Without that pack, a shop buys the ore.
  if not X.items.skysilver_ore then supply('skysilver_ore','Skysilver Ore',icon('skysilver_ore','silver_ore'),50,1,{kind='good',mining=80,text='A bright ore of the deepest caves. It hums when you hold it.'}) end
  -- Four named things.
  weapon('ringhew','Ringhew',icon('ringhew','greataxe'),2700,41,62,1.55,2.05,'hafted',{style='double',shape='ringhew',hands=2,w=11,might=62,cleave=true,sunder=2,named=true,fixed={hp=30,might=8,regen=3},text='Two teeth of Orm on one shaft. No ring holds against it.'})
  weapon('long_winter','Long Winter',icon('long_winter','longbow'),2000,22,33,1.32,10.5,'archery',{style='bow',shape='long_winter',hands=2,w=6,might=36,ammo=true,ranged=true,named=true,fixed={cold=8,crit=6,mana=15},text='A bow of ice that no hand can warm. The string sings before snow.'})
  weapon('nightcoil','Nightcoil',icon('nightcoil','runestaff'),2300,12,19,1.05,1.95,'hafted',{style='staff',shape='nightcoil',hands=2,power=40,wit=48,venom=3,named=true,fixed={leech=5,mana=30,wit=6},text='A small wyrm sleeps around a black star. Do not wake it.'})
  add('still_bell','Still Bell',icon('still_bell','charm'),'jewel',900,.1,{slot='charm',named=true,hush=true,fixed={grace=8,luck=15,regen=2},text='A bell without a sound. Your steps learn from it.'})
  X.traits[#X.traits+1]={'hush','You sneak almost as fast as you walk','bfe6d8'}
  -- Wyrmscale Plate. Four pieces hold back the breath of a wyrm and of a dragon.
  for _,r in ipairs{
    {'plate','Wyrmscale Plate','plate','body',2600,31,13,90,{{'wyrm_scale',7},{'silver',6},{'hide',4}},{might=40,slow=.02}},
    {'helm','Wyrmscale Helm','greathelm','head',1100,9.2,4,84,{{'wyrm_scale',3},{'silver',2}},{might=26}},
    {'gauntlets','Wyrmscale Gauntlets','buckler','hands',780,2.4,2,78,{{'wyrm_scale',2},{'silver',1}},{plural=true}},
    {'greaves','Wyrmscale Greaves','chain','legs',860,3.2,3,80,{{'wyrm_scale',3},{'silver',1}},{plural=true}}} do
    local id='wyrmscale_'..r[1]
    r[10].form='wyrmscale'
    armour(id,r[2],icon(id,r[3]),r[4],r[5],r[6],r[7],r[10])
    make(id,1,'forge','smithing',r[8],r[9])
  end
  -- The set is a row of the armoury. The field breath of a blow comes from blows.lua.
  if X.sets then
    X.sets[#X.sets+1]={id='wyrmscale',name='Wyrmscale',pieces=WYRMSCALE,[2]={breathproof=15},[4]={breathproof=40,guard=3},glow={170,240,120},show='venom',
      full='All 4 pieces of Wyrmscale. The breath of a wyrm finds you, and it does not stay.',source='A smith makes it from the scales of the great wyrms.'}
    X.powers.breathproof,X.proofs.breath='part','breathproof'
  end
  X.traits[#X.traits+1]={'breathproof','A breath hurts you %d%% less','c8f09a'}

  -- The breath of each wyrm has a mark. Its other blows have marks too, and a rest after each blow gives the hero his turn.
  mob('rime_wyrm','Rime Wyrm',760,41,69,12,3.7,1.5,2.5,11,300,'foe',{size=5,body=.5,cold=4,voice='wyrm',gear=1,gifts=2,xp=290,drops={{'wyrm_scale',3,5},{'frost_ore',3,6},{'meat',3,6}},
    boss={days=2,title='The Cold below the Snow',lair=true},
    deeds={{id='breath',act='breath',form='line',r=9,half=.85,kind='frost',mouth={2.4,16},time=1.5,rest=1.3,wait=7,near=1.6,far=9,dmg=1.5,share=1.5,hit={slow=3},sound='breath'},
      {id='bite',act='bite',form='circle',from='ahead',r=1.4,kind='frost',time=1.1,rest=1,wait=4,far=3,dmg=1.6,push=.6},
      {id='lash',act='sweep',form='circle',r=3.2,time=1.5,rest=1.1,wait=8,far=2.6,dmg=1.5,push=2.2,throw=true},
      {id='shards',act='heavy',form='circle',from='target',r=1.15,n=5,spread=2.2,each=.14,kind='frost',time=1.35,rest=1.1,wait=10,near=2.4,far=9,below=.7,dmg=1.3}}})
  mob('blind_wyrm','Blind Wyrm',850,60,102,8,4.2,1.3,2.4,0,120,'foe',{size=5,body=.5,buried=true,voice='wyrm',pitch=1.25,gear=.6,gifts=1,xp=130,drops={{'wyrm_scale',1,2},{'meat',3,6},{'pearl',1,1,.3}},
    boss={days=1,title='The Ear below the Sand',lair=true},
    deeds={{id='bite',act='bite',form='circle',from='ahead',r=1.35,time=1.1,rest=.9,wait=4,far=2.9,dmg=1.7,push=.8},
      {id='thrash',act='sweep',form='circle',r=3,time=1.35,rest=1.1,wait=7,far=2.6,dmg=1.5,push=2,throw=true},
      {id='maw',act='heavy',form='line',r=5,half=.7,time=1.15,rest=1.1,wait=6,near=1.8,far=5.4,dmg=1.6,push=1}}})
  mob('gloam_wyrm','Gloam Wyrm',1110,65,110,12,3.8,1.5,2.5,11,340,'foe',{size=5,body=.5,poison=6,voice='wyrm',pitch=.92,gear=1,gifts=2,xp=295,drops={{'wyrm_scale',3,5},{'gloam_shard',1,3,.6},{'sapphire',1,2,.5}},
    boss={days=2,title='The Dark that Eats Lamps',lair=true},
    deeds={{id='breath',act='breath',form='cone',r=7.4,half=.44,kind='venom',mouth={2.4,16},time=1.65,rest=1.3,wait=8,near=1.4,far=8,dmg=1.3,share=1.4,hit={poison=7},sound='breath'},
      {id='bite',act='bite',form='circle',from='ahead',r=1.4,kind='venom',time=1.1,rest=1,wait=4,far=3,dmg=1.5,hit={poison=6}},
      {id='stars',act='roar',form='circle',from='target',r=1.25,n=5,spread=2.4,each=.15,kind='shadow',time=1.55,rest=1.1,wait=9,near=2,far=9,dmg=1.4},
      {id='lash',act='sweep',form='circle',r=3.2,kind='shadow',time=1.5,rest=1.1,wait=8,far=2.6,dmg=1.4,push=2}}})
  mob('orm','Orm the Elder',1600,95,140,20,4.1,1.5,2.7,14,900,'foe',{size=6,body=.6,voice='elder',tune='wyrm_fight',gear=1,gifts=3,xp=640,drops={{'wyrm_scale',9,12},{'skysilver_ore',4,7},{'ruby',1,2}},
    boss={days=3,title='The Ring below the Snow',lair=true},phases={.66,.33,words={[2]='Orm strikes the floor. He looks for a place to lie, and you stand in it.',[3]='Orm strikes the roof. The hall falls in.'}},
    deeds={{id='bite',act='bite',form='circle',from='ahead',r=1.6,time=1.2,rest=.8,wait=4,far=3.4,dmg=1.5,push=1},
      {id='breath',act='breath',form='cone',r=8.6,half=.4,kind='venom',mouth={3,20},time=1.75,rest=1,wait=9,near=1.8,far=9.5,dmg=1.5,hit={poison=4},sound='breath'},
      {id='lash',act='sweep',form='circle',r=3.7,time=1.55,rest=.9,wait=8,far=3,dmg=1.4,push=2.4,throw=true},
      {id='quake',act='heavy',opens=2,form='ring',r=5.6,r0=2.2,time=1.6,rest=.9,wait=10,far=5.4,dmg=1.6,push=1},
      {id='fall',act='roar',phase=3,opens=3,form='circle',n=7,spread=3,each=.16,r=1.35,time=1.4,rest=.8,wait=12,near=1,far=10,dmg=1.35,sound='stair_rumble'}}})
  -- Orm goes through his cave before he meets the hero. He does not fight there, and no blow stops him.
  mob('orm_passing','Orm the Elder',9999,1,1,60,8.6,2,2,0,0,'still',{size=6,force=false,peace=true,voice='elder',xp=0})
  X.creatures.orm_passing.look='orm'
  X.creatures.orm.tall=70
  -- The Sea Serpent has the long body of the wyrms. It comes out of the water in bends.
  local s=X.creatures.sea_serpent
  s.look,s.hp,s.drops='sea_wyrm',190,{{'scale',2,4},{'pearl',1,2,.6},{'wyrm_scale',1,1,.35},{'fish',2,4}}
  s.deeds={{id='surge',act='bite',form='line',r=7,half=.8,kind='water',time=1.05,rest=1,wait=6,near=1.5,far=7,dmg=1.9,push=2},
    {id='spout',act='breath',form='cone',r=6.5,half=.4,kind='water',mouth={2.4,17},time=1.4,rest=1.1,wait=8,near=1.4,far=7,dmg=1.4,push=1.6,sound='breath'},
    {id='lash',act='sweep',form='circle',r=3,kind='water',time=1.35,rest=1,wait=8,far=2.8,dmg=1.4,push=1.4}}

  -- What the people say. Each line about a wyrm teaches its rule.
  local function speak(l,...) for _,q in ipairs{...} do l[#l+1]=q end end
  X.talk.wyrm_hunter={'A wyrm changes its bed each day. Its trail does not lie.','A deep furrow is a heavy wyrm. A fresh one has sharp edges.','Look for the place where the birds are quiet.'}
  speak(X.rumours,'A wyrm changes its bed each day. The hunters in Whitepike and Saltmarket read its trail.','The Rime Wyrm wears ice. Fire takes the ice off, and the red skin below it is soft.',
    'The Blind Wyrm of Amber Reach hears each step. Sneak, and you do not exist.','The Gloam Wyrm eats lamps. Light a bowl of fire, and its hide is only a hide.',
    'A skull lies in the ice of Frostmark, with a stair in its throat. The stair was not cut by hands.','Orm the Elder lies in a ring. One link of the ring is old and soft.',
    'Four pieces of Wyrmscale, and the breath of a dragon is bad weather.')
  speak(X.talk.folk,'My cousin found a furrow in the snow and followed it. We follow cousins now.','The ground trembled at night. My husband says that it was me.')
  speak(X.talk.guard,'A trail as wide as a barrel is not from a barrel.','Do not stop on white ice. Dark ice is old, and it holds.')
  speak(X.talk.adventurer,'When a ring closes around you, look for the red link and strike it.','Dust falls before a roof does. Walk on.','Throw a stone. The Blind Wyrm goes to the stone, and you go to the wyrm.')
  speak(X.talk.noble,'I ordered boots of wyrm leather. The hunter took the gold and left. I hope he runs well.')
  -- A page of the Book of Deeds.
  X.book=X.book or {}
  local function fell(id) return function(h) local b=(h.bosses or {})[id] return b and b.n>0 or false end end
  local function flag(name) return function(h) return h.flags[name] and true or false end end
  X.book[#X.book+1]={id='wyrms',name='Wyrms',rows={
    {id='wyrms_blind',name='Blind Wyrm',look='blind_wyrm',text='It sleeps below the sand of Amber Reach. Its trail shows where.',have=fell'blind_wyrm'},
    {id='wyrms_rime',name='Rime Wyrm',look='rime_wyrm',text='It sleeps below the snow of Frostmark. Its trail shows where.',have=fell'rime_wyrm'},
    {id='wyrms_gloam',name='Gloam Wyrm',look='gloam_wyrm',text='It hunts at night in The Blight, and always in The Bone Field.',have=fell'gloam_wyrm'},
    {id='wyrms_orm',name='Orm the Elder',look='orm',text='He lies in The Ring Hall, five levels below Frostmark.',have=fell'orm'},
    {id='wyrms_door',name='The Cold Door',icon='i_frost',text='Two bowls stand beside the door of ice. They are empty.',have=flag'wyrms_door'},
    {id='wyrms_lake',name='The Bell on the Isle',icon='i_wyrm_scale',text='A bell hangs over The Black Lake. Something comes when it rings.',have=flag'wyrms_bell'},
    {id='wyrms_ship',name='The Last Berth',icon='i_letter',text='A ship lies in The Bone Field, far from each sea. Its captain kept a book.',have=flag'wyrms_ship'}}}
end

-- The hunters. Each one wears a cloak from the skin of a wyrm.
function P.cast(add)
  -- A copy without the pack cloth draws plain clothes.
  local cloth for _,name in ipairs(require('more').names) do if name=='cloth' then cloth=true end end
  local function person(id,o,plain) if not cloth then for k,v in pairs(plain) do o[k]=v end end add(id,'human',o) end
  person('wyrm_hunter',{skin=0xe8b890,woman=true,legs=0x4a4038,hair=0xe4d6b0,style='braids',armor='tunic',armorc=0x5a6c80,shins='trousers',shinsc=0x4a4038,feet='highboots',feetc=0x5a4030,mantle='furcloak',mantlec=0x4f8ab0,
    glove=0x5a4030,weapon='spear',shape='spear',metal=0xe6dac0,wide=.96},{shirt=0x5a6c80,sleeve=0x5a6c80,long=true,cloak=0x4f8ab0,belt=0xe6dac0})
  person('wyrm_hunter_s',{skin=0x8a5a3c,legs=0x6a5238,hair=0x1e1620,beard=0x2a1e22,armor='tunic',armorc=0xc89a5e,shins='trousers',shinsc=0x6a5238,feet='highboots',feetc=0x4a3426,mantle='shortcape',mantlec=0x9a4a34,helm='bandana',helmc=0xe0c89a,
    weapon='spear',shape='spear',metal=0xe6dac0},{shirt=0xc89a5e,sleeve=0xe0c89a,cloak=0x9a4a34,helm='cap',belt=0x4a2a1a})
end

-- Rules -------------------------------------------------------------------------------
-- The modules in the folder wyrms: scene draws, lair has the wyrms of the land, stair the cave, and orm the fight in The Ring Hall.
function P.game(G,kit)
  local S,L,T,O=require 'more.wyrms.scene',require 'more.wyrms.lair',require 'more.wyrms.stair',require 'more.wyrms.orm'
  P.rules={scene=S,lair=L,stair=T,orm=O}
  L.game(G,P,S) T.game(G,P,S,L) O.game(G,P,S,L,T)
  S.game(G,P,L)
end
function P.deeds(M,kit) require('more.wyrms.words').deeds(M,kit,P) end
function P.ui(U,kit) require('more.wyrms.words').ui(U,kit,P) end
-- The heaviest scene of this pack: Orm in the last phase, with stones on their way down.
function P.trial(T)
  T.scene('wyrm','Orm the Elder in his last phase in The Ring Hall',function()
    local G=require 'game'
    T.cave('The Wyrm Stair',5) T.alone()
    local r=require('world').places.wyrms.ring
    T.go(r.x+2,r.y+4)
    -- The Orm of the map comes with his bar. He wakes in phase 3, and all others leave.
    G.spawnT=0 G.update(1/30,0,0)
    local orm
    for i=#G.mobs,1,-1 do local m=G.mobs[i] if m.mob=='orm' and not orm then orm=m else G.drop(m) table.remove(G.mobs,i) end end
    G.spawnT=1e9
    if orm then P.rules.orm.wake(orm) orm.hp,orm.max,orm.phase=1e6,4e6,3 end
    return T.fight()
  end)
end
function P.voices(specs,families) require 'more.wyrms.voices'(specs,families) end
-- The cave has a slow tune with the voice of a bell, and the fight with Orm a hard one.
function P.music(themes)
  themes.wyrm_deep={like='deep',key='A phr',bpm=46,hall=3.8,
    A={chords='A5 | Bb | A5 | Gm | A5 | Bb | Gm | A5',
      tune='z4 e4 | d6z2 | z4 a4 | g6z2 | z4 e2c2 | d4 f4 | d4 B4 | A6z2',
      second=false},
    B={chords='Dm | A5 | Bb | A5 | Gm | Dm | Bb | A5',
      tune='z8 | z4 c4 | f6z2 | z4 e4 | z8 | z4 d4 | b4 f4 | e6z2',
      second='F,4 D,4 | E,4 A,4 | D4 B,4 | A,6z2 | G,4 B,4 | A,4 F,4 | F,4 D,4 | A,6z2'}}
  themes.wyrm_fight={like='boss',fight=true,key='F min',bar=6,bpm=132,
    parts={run={'strings',vol=1.4,pan=.1,low=48,room=.2,pick='1.1213|1.1321',rise=.35,fall=.5},bass={'bass',vol=.66,walk='1.1.5.|1.1.5a',room=.15},drum={'kettle',vol=.55,beat='K..k.k|K..khh',room=.35},high={'kettle',vol=.5,pan=.2,beat='..h.h.|..h.hh',room=.35},storm={'kettle',vol=.34,pan=-.2,beat='KhhKhh|KhhKHH',fierce=true}},
    I={chords='Fm | Fm'},
    A={chords='Fm | Db | Eb | Cm | Fm | Bbm | Db | C',
      tune='C3D C2 | F3E D2 | G3F E2 | E3D C2 | A3G F2 | B3A F2 | A3G F2 | =E6',
      second='a4 f2 | a4 f2 | b4 g2 | g4 e2 | c4 a2 | d4 b2 | f4 a2 | g6'},
    B={chords='Ab | Eb | Bbm | Fm | Ab | Eb | C | C',
      tune='E3F A2 | G3F E2 | F3E D2 | C4 z2 | c3B A2 | B3A G2 | G3A G2 | =E6',
      second='c4 e2 | b4 g2 | d4 b2 | a6 | e4 c2 | g4 e2 | =e4 c2 | g6'}}
end
function P.models(M,kit) require 'more.wyrms.arms'(kit and kit.Arms) end
return P
