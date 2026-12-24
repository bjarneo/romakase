-- The Long Land in the east: Bonewind Steppe, Cloudstair, Lantern Mire and Redpan, with the towns Dustwall and Reedholm.
-- scripts/thornkeep/southland.lua draws its sprites and builds its places. more/southland_play.lua holds the tasks and the secret things.
local P={}
local play=require 'more.southland_play'
P.play=play

function P.defs(D,kit)
  local T,solid,lit=kit.thing,kit.solid,kit.lit
  -- Ground. Later rows cover earlier rows at a border, so the grass of the hills grows over the grey rock.
  for name,c in pairs{steppe={196,180,118},claypan={186,104,64},bog={62,74,52},redrock={170,88,56},greyrock={128,134,134},jade={74,132,74}} do D.tints[name]=c end
  for _,name in ipairs{'steppe','claypan','bog','redrock','greyrock','jade'} do D.terrain[#D.terrain+1]=name end
  D.cliffs.redrock={top=48,least=7,lip='steppe'}
  D.cliffs.greyrock={top=92,least=7,lip='jade'}
  -- Floors. The four parts of the picture on the square of Dustwall are floors of their own.
  for _,name in ipairs{'stilt','stiltmat','ropewalk','palestone','mosaic1','mosaic2','mosaic3','mosaic4','starfloor','quay'} do D.floors[#D.floors+1]=name end
  D.decks.stilt={face='stilt',rail='rope'}
  D.decks.stiltmat={face='stilt'}
  D.decks.starfloor={face='stilt'}
  D.decks.quay={face='quay'}
  D.decks.ropewalk={face='bridge',rail='bridge',open=true}
  -- Roofs.
  D.roofs[#D.roofs+1]='reed' D.pitch.reed=13
  D.roofs[#D.roofs+1]='shake'
  D.roofs[#D.roofs+1]='battlement' D.pitch.battlement=0
  D.roofs[#D.roofs+1]='jadetile' D.pitch.jadetile=8
  -- Plants and stones of the four lands.
  T('bonegrass',{v=3}) T('acacia',solid{v=2,tall=true,use='chop'}) T('bamboo',solid{v=3,tall=true,use='chop'}) T('maple',solid{v=2,tall=true,use='chop'})
  T('mangrove',solid{v=2,tall=true,use='chop'}) T('lilypad',{v=4}) T('lanternbloom',{v=2,light={255,186,92,46}})
  T('cotton',{v=2,use='pick',gives='cotton'}) T('turnip',{v=2,use='pick',gives='turnip'})
  T('redboulder',solid{v=3,use='mine',ore='stone'})
  -- Towns and camps. A large picture stands on closed tiles without a picture of their own.
  T('oldblade',{v=4}) T('blocker',solid{low=true}) T('mirelamp',solid{v=2,light={255,196,110,84}}) T('stonelamp',solid{light={255,206,130,70}}) T('firebowl',solid{move=21,light={255,150,60,120,fire=true}})
  T('stake_x',solid{}) T('stake_y',solid{}) T('stake_c',solid{}) T('brokenwall',solid{v=4}) T('palecolumn',solid{v=3,tall=true})
  for _,name in ipairs{'tailor','herbs','cook'} do if not D.things['sign_'..name] then T('sign_'..name,solid{}) end end
  T('coldlamp',solid{}) T('scarecrow',solid{}) T('hatch',{}) T('songstone',solid{})
  T('loom',solid{}) T('bale',solid{v=2}) T('creel',solid{v=2}) T('stele',solid{v=3}) T('herbrack',solid{})
  -- The field move names a movement of a thing in stir of render.lua: 16 is steam and 17 is the fire of a high bowl.
  T('steam',{move=20})
  D.wall('palewall',true,lit) D.wall('reedwall',true,{255,176,92,40}) D.wall('paperwall',true,{255,206,130,56})
end

-- The people of the land. The drovers of Dustwall wear wide hats, and the people of Reedholm wear hats of reed.
function P.cast(add,C)
  local light,tan,brown,dark=0xf0c8a0,0xd8a070,0xb07848,0x7c5236
  local straw,felt=0xd9c07a,0x6b4a32
  add('drover','human',{skin=tan,shirt=0xc9b48c,sleeve=0xe6dcc4,legs=0x4f4a5a,hair=0x3a2a20,beard=0x3a2a20,helm='brim',helmc=felt,cloak=0x9a4a30,belt=0x3f2a1c,wide=1.05})
  add('drover_w','human',{skin=brown,shirt=0x7f3f34,sleeve=0xe2d2b4,legs=0x5a4636,hair=0x2a1a1a,long=true,helm='brim',helmc=0xa07a4c,belt=0xd8b45a})
  add('rancher','human',{skin=light,shirt=0x5a7048,sleeve=0xd8ccb0,legs=0x6a4c34,hair=0xd8d2c8,beard=0xd8d2c8,helm='brim',helmc=0xcbb890,apron=0x8a6a48,wide=1.14})
  add('seamstress','human',{skin=dark,shirt=0x355a78,robe=0x2f4c68,sleeve=0xe8dcc8,hair=0x1c1418,long=true,apron=0xf0e6d0,belt=0xc8483a,trim=0xf0c860})
  add('foreman','human',{skin=light,shirt=0x7a6a5a,legs=0x3f3a40,hair=0x8a4a26,beard=0x8a4a26,helm='cap',helmc=0x4a4650,apron=0x5a4232,wide=1.16,weapon='mace',metal=0x9aa2b0})
  add('dust_guard','human',{skin=tan,shirt=0x8f7a5a,sleeve=0x5f4c3a,legs=0x4a3c34,helm='brim',helmc=0x4c3a2c,cloak=0xb8442e,belt=0x2f2018,pauldron=0x9a8a70,weapon='spear',metal=0xd8dce4,shield=0xb8442e,board='round_shield'})
  add('reed_man','human',{skin=brown,shirt=0x4a7a74,sleeve=0x4a7a74,legs=0x4f4634,hair=0x241c1c,helm='brim',helmc=straw,belt=0xc8a45c})
  add('reed_woman','human',{skin=tan,shirt=0x8a5a78,robe=0x6d4a68,sleeve=0xd8c8a0,hair=0x1e1822,long=true,helm='brim',helmc=straw,belt=0xe0b860,trim=0xd8c07a})
  add('boatwright','human',{skin=dark,shirt=0xb08a5a,legs=0x3f5060,hair=0xb8b0a8,beard=0xb8b0a8,apron=0x6a4c34,belt=0x33241a,wide=1.14})
  add('eel_cook','human',{skin=light,shirt=0xc8d0c0,sleeve=0xe8e8dc,legs=0x4a5a50,hair=0x7a4a2a,apron=0xf0ead8,helm='cap',helmc=0xe8e4d4,wide=1.2})
  add('reed_guard','human',{skin=brown,shirt=0x3f6a60,sleeve=0x33544c,legs=0x4a4234,helm='brim',helmc=straw,cloak=0x2f5a60,pauldron=0x7a8a78,weapon='spear',metal=0xbfd4cc,shield=0x4a7a74,board='round_shield'})
  add('star_mage','human',{skin=dark,shirt=0x2a3060,robe=0x232850,hair=0xe4e6f0,long=true,cloak=0x3a4488,trim=0xe9c25a,belt=0xe9c25a,weapon='staff',metal=0x9fd0ff})
  add('light_keeper','human',{skin=light,shirt=0x3f5a78,sleeve=0xe0dcd0,legs=0x3a3a48,hair=0xf0eeea,beard=0xf0eeea,helm='cap',helmc=0x2f4560,cloak=0x4a5a6a})
  add('tea_woman','human',{skin=tan,shirt=0x4a8a68,robe=0x3c7458,sleeve=0xe6e0c8,hair=0xe8e6e4,trim=0xd8c07a,belt=0xb8442e})
  add('game_hunter','human',{skin=light,shirt=0x7a4a2e,sleeve=0xc8b088,legs=0x4a3a30,hair=0xb0602a,beard=0xb0602a,helm='brim',helmc=0x7a5a38,cloak=0xc8924e,belt=0x2f2018,weapon='bow',shape='longbow',metal=0xb07a44,quiver=true,wide=1.1})
  -- Animals. Another pack can bring a better body for one of them.
  local function animal(name,...) if not (C and C[name]) then add(name,...) end end
  animal('cow','beast',{kind='ox',c=0xf0e8da,back=0x8a5a40,haunch=0x8a5a40,belly=0xf4ece0,len=9.6,girth=5,leg=6.4,lr=1.6,sock=0x3a2f30,head=3.2,snout=1.6,muzzle=0xe0a898,neck=2.7,neckz=1.4,horn='bull',hornk=.72,hump=.4,crest=0x8a5a40,earc=0x8a5a40},52,44)
  animal('cow_red','beast',{kind='ox',c=0x9a5232,back=0x7c3e28,belly=0xc89a78,len=9.6,girth=5,leg=6.4,lr=1.6,sock=0xf0e4d4,head=3.2,snout=1.6,face=0xf0e4d4,muzzle=0xe0a898,neck=2.7,neckz=1.4,horn='bull',hornk=.72,hump=.4,crest=0x7c3e28},52,44)
  animal('calf','beast',{kind='ox',c=0xe4d6c0,back=0xa87450,haunch=0xa87450,belly=0xf4ece0,len=6.2,girth=3.2,leg=5.4,lr=1.1,sock=0x5a4436,head=2.4,snout=1.3,muzzle=0xe0a898,neck=2,neckz=1.6,ear=1.15,crest=0xa87450},40,36)
  animal('goat','beast',{kind='sheep',c=0xe6e0d6,back=0xf2ece2,belly=0xf2eee6,len=6.6,girth=3.3,leg=5.8,lr=.9,legs=0x5a4a44,head=2.2,face=0x5a4a44,snout=1.7,neck=2.6,neckz=3,horn='ram',hornk=.8,hornc=0xb8a68a,fur=.5},40,40)
  animal('jackal','beast',{kind='wolf',c=0xc89a5a,back=0x6e5a48,belly=0xf0dcb4,len=6.8,girth=2.7,leg=6,lr=.9,head=2.4,snout=2.2,neck=3,neckz=2.4,ear=1.35,tailk=.8,tailc=0x8a6a48,tip=0x3a302c,muzzle=0xf0dcb4,bib=0xf0dcb4,sock=0xa87840,crest=0x6e5a48,eye=0xffd84a},42,36)
  animal('dust_hare','beast',{kind='hare',c=0xd8b880,belly=0xf4e8cc,len=3.6,girth=2,leg=3.2,lr=.8,head=1.8,snout=1.2,neck=1.8,neckz=1.8,hind=1.3,ear=1.25},28,30)
  animal('pheasant','bird',{c=0x9a4a2a,wing=0xb8743a,tip=0x5a3420,fan=0xc89a5a,comb=0xd83a30,neck=4,tent=true,tail=9,arm=4.4,hand=6,k=.86},34,30)
  animal('moon_bear','beast',{kind='bear',c=0x2e2c38,back=0x24222c,belly=0x2a2832,bib=0xe8dcb8,len=9,girth=5.3,leg=6.2,lr=2,head=3.8,snout=1.6,muzzle=0xb89c78,neck=3,neckz=1.8,hump=1.2,ear=1.1,k=1.04,eye=0xffd070},56,50)
  animal('silk_deer','beast',{kind='deer',c=0xc88a4e,back=0xa86a36,belly=0xf4e4c4,patch=0xf4e8d0,bib=0xe8d0a8,len=6.4,girth=2.7,leg=8.2,lr=.8,head=2,snout=1.8,neck=2.8,neckz=5.6,nr=1.4,sock=0xf0e0c0},44,46)
  animal('otter','beast',{kind='rat',c=0x6a4a34,back=0x563a28,belly=0xd8bc94,len=6.4,girth=2.4,leg=2.6,lr=.9,head=2.1,snout=1.3,muzzle=0xd8bc94,neck=2.6,neckz=1,ear=.7,tailk=.9,tailc=0x5a3e2c},44,30)
  animal('mire_viper','serpent',{c=0x3e5a44,band=0x1e2e2a,belly=0xb8c07a,sign='diamonds',k=1},52,42)
  animal('bog_slime','slime',{c=0x5a6e34,rim=0x39481f,prey=true},34,32)
  play.cast(add)
end
P.models,P.voices,P.deeds,P.ui=play.models,play.voices,play.deeds,play.ui

function P.data(X,kit)
  local add,supply,make,mob,armour=kit.add,kit.supply,kit.make,kit.mob,kit.armour
  local I,C=X.items,X.creatures
  -- The harvest of the valley, and the food of both towns.
  supply('cotton','Cotton','cotton',3,.2,{kind='good',text='3 cotton make a fabric at a workbench.'})
  supply('turnip','Turnip','turnip',3,.3,{food=8,text='Better in a stew.'})
  supply('milk','Milk','milk',5,.4,{food=18,text='A cow gives it to a calm hand.'})
  supply('turnip_stew','Turnip Stew','turnip_stew',13,.5,{food=52})
  supply('eel','Marsh Eel','eel',9,.5,{kind='good',text='Smoke it over a fire.'})
  supply('smoked_eel','Smoked Eel','smoked_eel',16,.4,{food=48})
  supply('hill_tea','Cloudstair Tea','hill_tea',14,.1,{text='You mend, breathe and think better.'})
  make('fabric',1,'bench','carpentry',4,{{'cotton',3}})
  make('turnip_stew',1,'cook','cooking',18,{{'turnip',2},{'milk',1}})
  make('smoked_eel',1,'cook','cooking',26,{{'eel',1}})
  armour('drover_hat','Drover Hat','drover_hat','head',46,2,1,{text='A wide hat of felt from Dustwall.'})
  armour('reed_hat','Reed Hat','reed_hat','head',34,1,.6,{mana=6,hide=6,text='A hat of woven reed from Reedholm.'})
  -- Animals of the valley.
  local function animal(id,name,hp,lo,hi,ar,speed,time,reach,sight,side,voice,pitch,o,...)
    if C[id] then return end
    mob(id,name,hp,lo,hi,ar,speed,time,reach,sight,0,side,o)
    local c=C[id]
    c.voice,c.pitch=voice,pitch
    if ... then c.deeds={...} end
  end
  local cattle={{'hide',3,5},{'meat',3,5}}
  local hoof={id='kick',act='kick',back=true,form='cone',r=1.8,half=.7,time=.9,rest=.3,wait=6,far=1.7,shape=false,dmg=1.6,push=1}
  local bump={id='shove',act='heavy',form='line',r=2,half=.5,time=.85,rest=.6,wait=7,far=1.9,dmg=1.5,push=1}
  animal('cow','Cow',48,3,7,2,2.1,1.6,1.4,3,'prey','ox',1.08,{drops=cattle,tame=18,size=3,xp=5},bump,hoof)
  animal('cow_red','Red Cow',52,3,7,2,2.1,1.6,1.4,3,'prey','ox',1.02,{drops=cattle,tame=20,size=3,xp=5},bump,hoof)
  animal('calf','Calf',16,1,2,0,2.9,1.3,1.1,5,'prey','ox',1.5,{drops={{'hide',1,2},{'meat',1,2}},tame=6,xp=2})
  -- A goat runs at a back that it sees.
  animal('goat','Goat',26,2,5,1,3.1,1.2,1.3,5,'prey','sheep',1.3,{drops={{'wool',1,2},{'meat',1,3},{'horn',1,1,.2}},tame=14,xp=4},
    {id='charge',act='charge',form='line',r=4.6,half=.42,charge=11,time=.8,rest=.7,wait=7,near=1.6,far=4.6,dmg=1.8,push=1.5,sound='growl'})
  -- Animals of the steppe. A jackal is weak, but it comes with others and leaps from the side.
  animal('jackal','Jackal',28,4,8,0,4.3,.9,1.3,7,'hunter','wolf',1.35,{drops={{'hide',1,2}},tame=30,size=1,xp=9},
    {id='pounce',act='pounce',form='circle',from='target',track=true,r=.8,leap=12,time=.85,rest=.5,wait=5,near=1.5,far=3.8,dmg=2.3})
  animal('dust_hare','Dust Hare',7,1,1,0,5,1,1,6,'prey','rat',.8,{drops={{'meat',1,1},{'hide',1,1,.5}},size=1,tame=8,xp=1})
  -- Animals of the hills.
  animal('pheasant','Pheasant',7,1,1,0,3,1,1,5,'prey','hen',.86,{drops={{'feather',8,20},{'meat',1,2}},size=1,tame=6,xp=2})
  animal('silk_deer','Silk Deer',24,2,4,0,5,1.2,1.3,8,'prey','stag',1.25,{drops={{'hide',2,3},{'meat',2,3}},tame=24,xp=5},{id='kick',act='kick',back=true,form='cone',r=1.7,half=.6,time=.8,rest=.3,wait=6,far=1.6,dmg=1.8})
  -- The moon bear stands up before it falls on its foe. It wants to be alone.
  animal('moon_bear','Moon Bear',132,12,21,6,3.4,1.4,1.6,5,'foe','bear',1.06,{drops={{'hide',5,8},{'meat',3,6}},tame=68,size=3,shy=true,xp=32},
    {id='fall',act='heavy',form='circle',from='ahead',r=1.9,time=1.35,rest=1.2,wait=6,far=2.7,dmg=2.6,push=1.2,throw=true,sound='growl'},
    {id='swipe',act='sweep',form='cone',r=2.3,half=1,time=1,rest=.5,wait=5,far=2.2,cut=-3,shape=false,dmg=1.7,push=.7})
  -- Animals of the mire.
  animal('otter','Otter',12,1,3,0,3.6,1,1,6,'prey','rat',.72,{drops={{'hide',1,2},{'eel',1,1,.5}},size=1,tame=16,xp=2})
  animal('mire_viper','Mire Viper',52,6,12,2,3,1.1,1.5,5,'foe','snake',.84,{poison=5,drops={{'hide',1,3},{'redcap',1,2,.5}},tame=46,xp=20},
    {id='strike',act='heavy',form='line',r=3,half=.34,kind='venom',time=.74,rest=.6,wait=5,far=2.9,dmg=1.9,sound='growl'},
    {id='spit',act='spit',form='circle',from='target',r=1.3,kind='venom',cast='bolt_venom',time=1,rest=.4,wait=7,near=2.2,far=6,dmg=.9})
  animal('bog_slime','Bog Slime',68,7,13,2,2.1,1.3,1.4,5,'foe','slime',.8,{poison=2,split='slime',drops={{'moonbell',1,3,.5},{'eel',1,1,.2}},xp=20},
    {id='hop',act='leap',form='circle',from='target',track=true,r=1.4,kind='venom',leap=26,time=1.15,rest=1,wait=5,near=1.2,far=4.5,dmg=2.1})
  -- New shops.
  X.shops.tailor=X.shops.tailor or {sell={'cloth','fabric','cotton','robe','hat','drover_hat','cap','hood','cloak','feather'},buy={'good','armor'},teach={'carpentry'}}
  X.roles=X.roles or {}
  X.roles.herbs,X.roles.star='heal','mage'
  X.shops.herbs=X.shops.herbs or {sell={'redcap','moonbell','frostfern','emberbloom','heal_potion','cure_potion','mana_potion','reed_hat'},buy={'herb','use'},teach={'alchemy','healing'},heals=true}
  X.shops.cook=X.shops.cook or {sell={'smoked_eel','turnip_stew','fish_stew','cooked_fish','bread','milk'},buy={'use','good','herb'},teach={'cooking','fishing'}}
  X.shops.tea=X.shops.tea or {sell={'hill_tea','bread','berry_pie','berries'},buy={'use','herb'},teach={'cooking','focus'},rest=true}
  -- What the people say.
  X.talk.dust_folk={'The mountains keep the wind out and the jackals in.','A red cow is a good cow. A white cow is a clean cow.','We found the walls here. Nobody knows who built them.','The two warriors on the square? My grandmother said that both lost.','The mine sings at night. The guards pretend that they are deaf.',
    'Turnips again. The land gives what the land gives.','A drover sleeps with his hat on. Then nobody steals it.','The meadow south of the wall belongs to nobody. Bring a deed, and it is yours.','Riders came through the pass last night. They left without their horses.'}
  X.talk.reed_folk={'Do not drop your bread. The water takes everything.','Count the lanterns on your way home. When there is one more, go back.','My house moves a little. That is how I know that it is alive.','The drums? Friends, on most days.','An eel is a snake with good manners.',
    'We build a ship. It is half a ship now. That is the hard half.','The old city lies below the mire. On quiet days you hear its bell.','Dry feet make a lazy heart.'}
  play.data(X,kit)
end

-- The four regions of the land, by name. Their numbers depend on the packs that built places before this one.
local LANDS={
  ['Bonewind Steppe']={weather={'clear',6,'heat',5,'cloudy',2,'dust',2},tone={1.05,.99,.88,.92,.94,1.02}},
  Cloudstair={weather={'leaves',5,'clear',4,'cloudy',2,'rain',2,'mist',2},tone={.97,1.03,.98,.86,1.02,1.08}},
  ['Lantern Mire']={weather={'mist',6,'cloudy',3,'rain',3,'clear',2},tone={.88,.97,.86,.84,1.05,.98}},
  Redpan={weather={'clear',7,'cloudy',3,'rain',2,'heat',1},tone={1.03,1.01,.95,.98,.95,.98}}}
function P.sky(S,lands,towns)
  local places=require 'places'
  S.kinds.heat={sky=1,grey=0,cloud=0,mist=.2,wind=.35,fall='heat',power=1,sand=true,last={80,190},text='The air over the plain shakes with heat.',ends='The heat fades.'}
  S.kinds.leaves={sky=1,grey=.05,cloud=.18,mist=0,wind=.7,fall='leaves',power=1,last={90,220},text='The wind takes leaves from the trees.',ends='The wind rests.'}
  for i,r in ipairs(places.regions) do local q=LANDS[r.name] if q then lands[i],S.tones[i]=q.weather,q.tone end end
  local sin,floor=math.sin,math.floor
  -- Warm air rises in pale threads. The swing grows with the height, and two pieces never lie more than one pixel apart.
  S.falls.heat=function(rect,w,h,power,time,x,y,wind)
    for i=1,floor(w*h/9600*power+.5) do
      local u=time*.13+i*.618
      local k=floor(u)*7+i*13
      u=u%1
      local px,py=((k*.61803%1)*w+x)%(w+20)-10,((k*.75488%1)*h+y)%(h+60)-u*18
      local show=sin(u*3.1416)*power*185
      for j=0,14 do
        rect(px+sin(time*3.6-j*.44+i)*(.7+j*.11),py-j*3,j<9 and 2 or 1,3,255,252,232,show*sin((j+.7)*.2))
      end
    end
  end
  -- Leaves of the bamboo and the maples. Each one swings on its way down.
  S.falls.leaves=function(rect,w,h,power,time,x,y,wind)
    local n=floor(w*h/2100*power)
    for i=1,n do
      local a,b=(i*73.13)%1,(i*191.7)%1
      local px=(a*w+x+time*(16+i%7*3)*(.6+wind*.5)+sin(time*1.7+i)*7)%w
      local py=(b*h+y+time*(17+i%5*4))%h
      local flat=sin(time*3.1+i*2.2)
      local r,g,bl=196,212,96
      if i%5==0 then r,g,bl=238,112,54 elseif i%5==1 then r,g,bl=246,196,92 end
      local k=i%3==0 and 1.5 or 1
      if flat>0 then rect(px,py,3*k,k,r,g,bl,255) rect(px+k,py+k,3*k,k,r*.72,g*.72,bl*.72,255) else rect(px,py,k,2.5*k,r*.86,g*.86,bl*.86,255) rect(px+k,py+k,k,2*k,r,g,bl,255) end
    end
  end
end

-- Large pictures ---------------------------------------------------------------------
-- A large picture stands on closed tiles without a picture. Its anchor is the north corner of a tile.
-- w and h are its size in pixels, foot is the box of its tiles from the anchor, and the art script cuts it into columns of 16 pixels.
-- A column has the depth of its nearest tile, so the hero can walk behind the picture and in front of it.
-- frames is the number of its pictures and rate their number in a second. free(i,j) is true for the open tiles of its foot.
-- up is the part of its height above the anchor, and left the part of its width on the left of the anchor, or half of it.
P.big={
  lighthouse={w=112,h=232,up=176,foot={0,0,2,2},light={255,232,170,190},lampUp=150,beam=true},
  serpent_a={w=80,h=140,up=116,foot={0,0,0,0}},serpent_b={w=80,h=140,up=116,foot={0,0,0,0}},
  rockarch={w=160,h=144,up=68,left=48,foot={0,0,5,1},free=function(i) return i==2 or i==3 end},
  rockneedle={w=80,h=140,up=100,foot={0,0,1,1}},
  ribs_far={w=176,h=132,up=66,left=64,foot={0,0,6,0},free=function(i) return i==0 end},ribs_near={w=176,h=132,up=46,left=64,foot={0,2,6,2},free=function(i) return i==0 or i==3 or i==4 end},
  greatskull={w=112,h=88,up=44,left=48,foot={0,0,2,1}},
  ranchgate_x={w=128,h=120,up=62,left=32,foot={0,0,4,0},free=function(i) return i>0 and i<4 end},ranchgate_y={w=128,h=120,up=62,left=96,foot={0,0,0,4},free=function(_,j) return j>0 and j<4 end},
  watchtower={w=80,h=136,up=100,foot={0,0,1,1}},
  windpump={w=80,h=136,up=98,foot={0,0,1,1},frames=4,rate=9},
  halfship={w=192,h=160,up=60,left=64,foot={0,0,7,2}},
  roundgate={w=128,h=124,up=74,left=32,foot={0,0,4,0},free=function(i) return i==2 end},
  oldbell={w=96,h=96,up=60,left=32,foot={0,0,2,0}},
  lanternmast={w=112,h=168,up=140,foot={0,0,0,0},light={255,214,130,168},lampUp=62},
  lanterntree={w=160,h=176,up=140,foot={0,0,1,1},light={255,206,120,150},lampUp=70},
  trophies={w=96,h=88,up=46,left=32,foot={0,0,2,0}}}
local COL=16
-- Return the depth of each column. The same function serves the tests.
function P.columns(b)
  local n,out=b.w/COL,{}
  local f=b.foot
  for k=1,n do
    local x0=-(b.left or b.w/2)+(k-1)*COL
    local x1=x0+COL
    for j=f[2],f[4] do for i=f[1],f[3] do
      local c=(i-j)*16
      if c-16<x1 and c+16>x0 then out[k]=math.max(out[k] or -99,i+j+1) end
    end end
  end
  -- A part that hangs over the side takes the depth of the closest column.
  for k=1,n do if not out[k] then for d=1,n do local q=out[k+d] or k>d and out[k-d] if q then out[k]=q break end end end end
  return out
end
local beam={}
for j=1,6 do beam[j]={255,236,178,34+j*13} end
-- The rules test has no screen, so it does not draw.
function P.show(G,f) if love then G.on('scene',f,.2) end end
local function props(G)
  local World,D=require 'world',require 'defs'
  local list=require('places').props or {}
  local cells={}
  local R
  local function build()
    R=require 'render'
    local ids=R.sprites
    for _,q in ipairs(list) do
      local b=P.big[q.s]
      local c=math.floor(q.y/16)*64+math.floor(q.x/16)
      cells[c]=cells[c] or {}
      local z=q.z or World.base(World.at(q.x,q.y))
      local p={x=q.x,y=q.y,z=z,q=q,b=b,light=q.light,up=q.up or 0}
      local depth=P.columns(b)
      for k=1,b.w/COL do
        local e={x=q.x,y=q.y,z=z,depth2=q.x+q.y+depth[k]-.02,flip=q.flip,pics={}}
        for f=1,b.frames or 1 do e.pics[f]=ids[q.s..'_'..k..(b.frames and '_'..f or '')] end
        e.sprite=e.pics[1]
        if e.sprite then p[#p+1]=e end
      end
      cells[c][#cells[c]+1]=p
    end
  end
  local floor=math.floor
  P.show(G,function(scene,draw)
    if not R then build() end
    local h=G.hero
    local cx,cy=floor(h.x/16),floor(h.y/16)
    for b=cy-1,cy+1 do for a=cx-1,cx+1 do
      local l=cells[b*64+a]
      if l then for i=1,#l do
        local p=l[i]
        local f=p.b.frames
        if f then f=floor(scene.time*p.b.rate)%f+1 end
        for k=1,#p do local e=p[k] if f then e.sprite=e.pics[f] end draw.push(e) end
        if p.light then draw.lamp(p.x,p.y,p.z+p.up,p.light) end
        if p.b.beam then
          -- The light of the tower turns around once in 9 seconds. Six pools of light make its beam.
          local am=scene.ambient
          if (am[1]+am[2]+am[3])/3<.62 then
            local a=scene.time*.7
            for j=1,6 do local d=1.5+j*2.6 draw.lamp(p.x+math.cos(a)*d,p.y+math.sin(a)*d,p.z,beam[j]) end
          end
        end
      end end
    end end
  end)
end
-- The colours and the habits of both towns for wardrobe.lua. They dress the smith, the healer and the others whose looks are not of
-- this pack. The herders, the reed people and the guards keep the looks above.
local function clothes(towns)
  local W=require 'wardrobe'
  local function words(s) local t={} for w in s:gmatch'%S+' do t[#t+1]=w~='-' and w end return t end
  W.lands.dust={men=words'vest vest shirt dustcoat',women=words'bodice bodice longdress dustcoat',hat=words'strawhat cap bandana - -',crown=words'strawhat strawhat coif -',
    cloak=words'- - - scarf poncho',feet=words'highboots',legs=words'walnut1 walnut2 ash2',gloves=.4}
  W.lands.reed={men=words'tunic vest shirt robe',women=words'longdress bodice tunic robe',hat=words'strawhat strawhat headwrap -',crown=words'strawhat strawhat flowercrown -',
    cloak=words'hoodcloak scarf - - -',feet=words'sandals sandals -',legs=words'ash2 moss1 walnut1',sash=.4}
  local looks={Dustwall={main='madder2',second='walnut4',sign='hammer',land='dust',tones=words'madder2 madder3 walnut2 walnut3 walnut4 saffron2 ash4 moss2'},
    Reedholm={main='lagoon1',second='saffron4',sign='wave',land='reed',tones=words'lagoon1 lagoon2 lagoon3 heather2 moss3 saffron4 ash4 woad2'}}
  for i,t in ipairs(towns) do if looks[t.name] then W.towns[i]=looks[t.name] end end
end
function P.game(G,kit)
  clothes(require'world'.places.towns)
  props(G)
  local World,D=require 'world',require 'defs'
  local mire
  for i,r in ipairs(require('places').regions) do if r.name=='Lantern Mire' then mire=i end end
  require('data').fish[mire]='eel'
  play.game(G)
  local R
  -- Fireflies come out over the mire after sunset. Each one has a place of its own that moves with a slow curve.
  local flies={}
  for i=1,26 do flies[i]={sprite=0,scale=1,shadow=nil,x=0,y=0,z=0,lift=0,tint={255,244,150},glow={226,214,96,17}} end
  -- Two of them stay at each lantern on the walks of Reedholm.
  local lanterns,moths={},{}
  for i=1,24 do moths[i]={sprite=0,scale=1,shadow=nil,x=0,y=0,z=0,lift=0,tint={255,240,140},alpha=255} end
  local lamp=D.things.mirelamp.id
  local lastX,lastY=0,0
  for i=0,D.LAND*D.W-1 do if World.thing[i]==lamp then lanterns[#lanterns+1]={x=i%D.W+.5,y=math.floor(i/D.W)+.5,z=World.base(i)} end end
  P.show(G,function(scene,draw)
    R=R or require 'render'
    local h=G.hero
    local here=World.land(h.x,h.y)==mire and h.y<D.LAND
    -- After a journey the water is still at once.
    local way=(h.x-lastX)^2+(h.y-lastY)^2
    lastX,lastY=h.x,h.y
    R.still=way>400 and (here and 1 or 0) or math.max(0,math.min(1,R.still+(here and .02 or -.02)))
    if not here or scene.inside>0 then return R.still>0 end
    local am=scene.ambient
    local dark=.62-(am[1]+am[2]+am[3])/3
    if dark<=0 then return R.still<1 end
    local used=0
    for i=1,#lanterns do
      local q=lanterns[i]
      if used<#moths and math.abs(q.x-q.y-h.x+h.y)<15 and math.abs(q.x+q.y-h.x-h.y)<26 then
        for k=0,1 do
          used=used+1
          local e=moths[used]
          local t=scene.time*(1.1+k*.5)+i*1.7+k*3
          e.x,e.y,e.z,e.lift=q.x+math.cos(t)*.42,q.y+math.sin(t*1.3)*.42,q.z,33+math.sin(t*1.9)*7
          e.sprite=R.sprites.southland_fly
          draw.push(e)
        end
      end
    end
    local n=math.min(#flies,math.floor(dark*70))
    for i=1,n do
      local e=flies[i]
      -- A fly keeps to a cell of 14 by 14 tiles that repeats over the land.
      local a,b=(i*.618)%1*14,(i*.381)%1*14
      local x,y=a+math.floor((h.x-a)/14+.5)*14,b+math.floor((h.y-b)/14+.5)*14
      local t=scene.time*.35+i*1.9
      x,y=x+math.sin(t)*1.4+math.sin(t*2.3)*.4,y+math.cos(t*.8)*1.2
      local k=math.sin(scene.time*1.7+i*2.1)
      if k>-.35 and World.build[World.at(x,y)]==0 then
        e.x,e.y,e.z,e.lift=x,y,World.z(x,y),13+math.sin(t*1.7)*6
        e.sprite,e.alpha=R.sprites.southland_fly,math.min(255,math.floor(130+150*k))
        draw.push(e)
        if k>.2 and i%2==0 then draw.lamp(x,y,e.z+e.lift,e.glow) end
      end
    end
  end)
end
function P.music(themes)
  themes.southland_steppe={like='hills',key='D mix',bpm=96,hall=1.8,
    A={chords='D5 | C | G | D5 | D5 | C | Am | D5',
      tune='D3E F2A2 | G3E C2E2 | D3E G2B2 | A6z2 | d3c A2F2 | G3F E2C2 | E3D C2A,2 | D6z2',
      second='z4 a4 | z4 g4 | b4 d4 | d6z2 | a4 d4 | e4 g4 | c4 e4 | a6z2'},
    B={chords='G | D | C | G | G | D | C | D',
      tune='G4 D4 | F4 A4 | C4 E4 | B,6z2 | D4 B,4 | A,4 F4 | E4 G4 | F6z2',
      second='d3e g2b2 | a3g f2d2 | e3f g2e2 | d6z2 | b3a g2d2 | f3g a2f2 | g3f e2c2 | d6z2'},
    C={chords='Am | G | D5 | D5 | Am | C | G | D5',
      tune=false,
      second='e3d c2A2 | B3c d2g2 | a4 f2d2 | a6z2 | c3d e2a2 | g3f e2c2 | d2B2 G2B2 | A6z2'}}
  themes.southland_hills={like='town_green',key='C maj',bpm=84,hall=2,rest=22,
    A={chords='C | G/B | Am | F | C/E | Dm | G | C',
      tune='g3 a g2 | d3 e d2 | c2 e2 a2 | a4 f2 | g3 e c2 | f3 e d2 | B2 d2 g2 | e6',
      second='c4 e2 | G4 B2 | A4 c2 | c4 A2 | c4 G2 | A4 F2 | G4 B2 | G6'},
    B={chords='F | C | Dm | Am | F | C | G | G',
      tune="c'3 a f2 | g3 e c2 | d2 f2 a2 | e4 c2 | f3 g a2 | g3 e c2 | d2 B2 G2 | d4 z2",
      second='a4 c2 | e4 G2 | A4 d2 | c4 A2 | A4 c2 | e4 c2 | B4 D2 | B4 z2'},
    C={chords='Am | Em | F | C | Dm | Am | G | C',
      second='a3 g e2 | g4 B2 | c3 d f2 | e6 | f3 e d2 | e4 c2 | d2 B2 G2 | c6',harp={pick='135356|146564'}}}
  themes.southland_mire={like='fen',key='A min',bpm=56,
    A={chords='Am | Dm | Am | E | Am | F | E | Am',
      tune='A,3B, C2 | D3C A,2 | E3D C2 | B,4 ^G,2 | C3B, A,2 | F3E C2 | B,3A, ^G,2 | A,6',
      second='z6 | z2 a4 | c4 z2 | z2 e4 | e4 c2 | a4 z2 | z2 e4 | c6'},
    B={chords='C | G | Dm | Am | F | C | E | Am',
      tune='G,4 C2 | B,4 G,2 | D4 A,2 | C6 | A,4 F,2 | E,4 G,2 | E4 ^G,2 | C6',
      second='e3d c2 | d3c B2 | f3e d2 | e6 | a3g f2 | g3e c2 | B3c B2 | A6'}}
  themes.southland_valley={like='town_sea',key='G maj',bpm=80,rest=20,
    A={chords='G | G | C | G | Em | C | D | G',
      tune='B2d d2B | g3 d3 | e2g g2e | d3-d2z | e2g b2g | e2c g2e | f2d A2d | g3-g2z',
      second='d3 B3 | B3 G3 | c3 e3 | B3 G3 | g3 e3 | e3 c3 | d3 f3 | B3-B2z'},
    B={chords='C | G | Am | Em | C | G | D | G',
      tune='g2e c2e | d2B G2B | c2e a2e | b3 g3 | g2e g2a | b2g d2B | A2d f2a | g3-g2z',
      second='e6 | B3 d3 | a3 c3 | g3 e3 | e3 c3 | d3 g3 | f3 d3 | B3-B2z'}}
  themes.southland_dustwall={like='town_hill',key='G mix',bpm=98,
    A={chords='G | F | G | Dm | G | F | C | G',
      tune='g2d B2d | a2f c2f | g2d B2g | a3 f3 | g2d B2d | a2f c2f | e2g c2e | d3-d2z',
      second='B3 d3 | c3 A3 | B3 d3 | f3 d3 | B3 d3 | c3 a3 | g3 e3 | B3-B2z'},
    B={chords='C | G | F | G | C | G | F | G',
      tune="e2g c'2g | d2g b2g | c2f a2f | d3 B3 | e2g c'2g | b2a g2d | f2c A2c | G3-G2z",
      second='g3 e3 | b3 d3 | a3 c3 | B3 G3 | g3 e3 | d3 b3 | a3 f3 | B3-B2z'},
    C={chords='Dm | C | Dm | G | Dm | C | F | G',
      tune='f2a d2f | e2g c2e | f2a d2a | b2g d3 | f2a d2f | e2g c2g | a2f c2A | B3-B2z',
      second='d3 f3 | c3 e3 | d3 f3 | g3 B3 | d3 f3 | c3 e3 | c3 a3 | d3-d2z'},
    E={chords='F | G',
      tune='a2f c2f | g3-g2z',
      second='c3 a3 | b3-b2z'}}
  themes.southland_reedholm={like='town_dusk',key='D dor',bpm=80,
    A={chords='Dm | C | Dm | Am | F | C | G | Dm',
      tune='d2f2 a3g | e2g2 c4 | d2f2 a2f2 | c6z2 | A2c2 f3g | g2e2 c2e2 | d2B2 G2B2 | A6z2',
      second='D,4 A,4 | G,4 E,4 | F,4 A,4 | C4 A,4 | A,4 F,4 | E,4 G,4 | B,4 D4 | F,6z2'},
    B={chords='F | C | G | Dm | F | C | G | Am',
      tune='f3g a2c2 | g3f e2c2 | d2B2 d2g2 | f6z2 | f3a c2f2 | e2g2 e2c2 | B2d2 g2d2 | e6z2',
      second='F,4 A,4 | C4 G,4 | B,4 G,4 | A,6z2 | F,4 C4 | G,4 E,4 | D4 B,4 | C6z2'},
    E={chords='G | Dm',
      tune='d2B2 G2B2 | [DAdf]8',
      second='B,4 G,4 | A,8'}}
  themes.southland_deep={like='deep',key='G min',bpm=52,
    parts={tune={'bell',vol=.6,pan=-.3,room=.8}},
    A={chords='Gm | Eb | Cm | D | Gm | Cm | D | Gm',
      tune='z4 d4 | e6z2 | z4 g4 | ^f6z2 | z4 b2g2 | e4 c4 | d4 ^f4 | g6z2',
      second=false},
    B={chords='Gm | F | Eb | D | Cm | Gm | D | Gm',
      tune='z8 | z4 c4 | e6z2 | z4 a4 | z8 | z4 g4 | d4 a4 | g6z2',
      second='G,4 B,4 | A,4 F,4 | G,4 E,4 | ^F,6z2 | E,4 G,4 | D4 B,4 | A,4 ^F,4 | G,6z2'}}
  themes.southland_mine={like='frost',key='A min',bpm=64,
    I={chords='Am | F'},
    A={chords='Am | F | C | G | Am | F | Em | Am',
      tune="e4 c2A2 | c4 f2a2 | g4 e2c2 | d6z2 | e4 a2c'2 | a4 f2c2 | B4 e2g2 | a6z2",
      second='A,4 E4 | F,4 A,4 | E,4 G,4 | B,6z2 | C4 A,4 | F,4 C4 | G,4 B,4 | C6z2'},
    B={chords='F | C | Dm | Am | F | C | E | E',
      tune="a4 c'2a2 | g4 e2g2 | f4 d2f2 | e6z2 | c4 f2a2 | g4 c2e2 | ^g4 b2^g2 | e6z2",
      second='F,4 C4 | E,4 G,4 | D,4 A,4 | C6z2 | A,4 F,4 | G,4 E,4 | B,4 E,4 | ^G,6z2'},
    E={chords='F | Am'}}
end
-- The speed of the two heaviest places: the decks of Reedholm at night, and the thick bamboo of Cloudstair in falling leaves.
function P.trial(T)
  local World=require 'world'
  local function way(list)
    local l={}
    for i=2,#list do for _,k in ipairs(T.path(list[i-1][1],list[i-1][2],list[i][1],list[i][2])) do l[#l+1]=k end end
    return l
  end
  T.scene('reedholm','a walk over the decks of Reedholm at night',function()
    T.go(606,374) T.hour(22) T.weather 'mist'
    local h=require('game').hero
    return T.follow(way{{h.x,h.y},{618,369},{622,376},{632,369},{606,372}})
  end)
  T.scene('cloudstair','a ride through the bamboo of Cloudstair in falling leaves',function()
    T.go(700,250) T.hour(11) T.weather 'leaves'
    local G=require 'game'
    G.hero.mount,G.hero.dirty=1,true
    local list=T.path(G.hero.x,G.hero.y)
    T.note(('a way of %d tiles in %s'):format(#list,World.regionName(G.hero.x,G.hero.y)))
    return T.follow(list)
  end)
end
return P
