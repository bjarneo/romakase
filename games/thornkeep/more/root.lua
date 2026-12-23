-- The Hollow Root: the cave below the great linden of Alvey with Nidhogg, the hydra of the Lantern Mire, and the serpent with eight heads
-- in the closed valley of Redgate Isle.
-- The packs wyrm and necks have the bodies and their movements. This pack has the rules of the three fights and all that belongs to them.
-- The folder root holds the parts:
--   core.lua      names, flags, gifts, and small tools for the other parts
--   cellar.lua    the first two levels and the way to the hall: curtains of roots, mushrooms, sap, boats of bark, holes and grubs
--   nidhogg.lua   the wyrm that eats the root         after.lua     what changes on the isle after his fall
--   hydra.lua     the many necks and the rock         serpent.lua   the hill with pines and the eight barrels
--   words.lua     talk, journal, map and windows      scene.lua     what these parts add to the picture
--   sound.lua     the voices and the music            arms.lua      the staff, the sword and the plate
--   gear.lua      the powers of the plate and of the staff
--   larva.lua     the body of the wood grub
-- scripts/thornkeep/root.lua draws the pictures, builds the places and tests the rules. places.root holds the places of all parts.
local P={}
P.cave='The Hollow Root'
local floor=math.floor

function P.defs(D,kit)
  local T,solid=kit.thing,kit.solid
  -- The ground below a large picture. It has no picture of its own.
  T('root_block',solid{low=true,shadow=0})
  -- 1. Roots that hang across a way. Light opens them. A stub stays on the ground.
  T('root_curtain',solid{v=3,tall=true}) T('root_stub',{v=2,shadow=0})
  -- A mushroom that wakes at a touch.
  T('root_cap',solid{use='root_cap',lit='root_cap_lit',v=2}) T('root_cap_lit',solid{v=2,light={120,230,190,124},out='root_cap',move=9})
  T('root_shelf',solid{v=3}) T('root_ledger',solid{use='root_find',low=true}) T('root_song',solid{use='root_find',tall=true,light={255,206,110,48}})
  -- 2. Roots with sap in them. They light the well. The dock is a slab of bark.
  T('sap_root',solid{v=2,light={255,190,84,96},move=5}) T('sap_drop',{shadow=0,v=2})
  -- 3. Dead wood. The pale fungus gives a weak light.
  T('dead_root',solid{v=3,tall=true}) T('dead_fungus',solid{v=2,light={150,200,255,82}}) T('dead_chip',{shadow=0,v=3})
  T('root_nest',solid{use='root_find',low=true})
  -- The walls of roots in the hall of Nidhogg, what is left of them, and the basins of sap beside the great root.
  T('nid_wall',solid{v=3,tall=true}) T('nid_broken',{v=3,shadow=0})
  T('sap_bowl',solid{use='kindle',lit='sap_bowl_lit'}) T('sap_bowl_lit',solid{light={255,170,70,128,fire=true},out='sap_bowl',move=21})
  -- The land: the post that holds a rock on its rope, the barrel with wine, and the linden in the garden of the hero.
  T('rope_post',solid{use='rope_post',low=true}) T('rope_loose',solid{low=true}) T('tub_wine',solid{low=true})
  T('garden_sprout',{shadow=0}) T('garden_linden1',solid{shadow=2}) T('garden_linden',solid{use='garden_linden',shadow=3,light={255,222,140,72}})
  for _,name in ipairs{'rootfloor','deadwood','gnawed'} do D.floors[#D.floors+1]=name end
  D.wall('rootwall',nil,nil,nil,true) D.wall('sapwall',nil,nil,nil,true) D.wall('deadwall',nil,nil,nil,true)
  D.soils=D.soils or {}
  D.soils.rootfloor,D.soils.deadwood,D.soils.gnawed='earth','sand','sand'
  -- Golden sap is a liquid, so boats move on it. The hero wades through sapford. The ground rootsoil has the picture of the floor rootfloor,
  -- so the sap has a soft edge and the ground has no seam. A later row covers an earlier one.
  for _,name in ipairs{'sap','sapford','rootsoil'} do D.terrain[#D.terrain+1]=name end
  D.wet.sap=true
  D.tints=D.tints or {}
  D.tints.sap,D.tints.sapford,D.tints.rootsoil={206,138,44},{240,192,96},{132,118,140}
end

-- Large pictures. more/wyrms.lua explains the fields, and its function finds the depth of each column.
P.big={
  root_great={w=256,h=224,up=164,left=128,foot={0,0,4,4},free=function(i,j) return i+j>=7 end},
  root_well={w=96,h=112,up=74,left=48,foot={0,0,1,1}},
  rock_frame={w=112,h=128,up=100,left=56,foot={0,0,2,2},free=function(i,j) return not (i==0 and j==2 or i==2 and j==0) end}}

-- The sword of the serpent lies in its tail, so serpent.lua gives it.
local GIVES={nidhogg='linden_staff',hydra='golden_scale'}
P.gives=GIVES
-- The names that the sword can take.
P.names={'Pinefall','Cupbearer','Eighth Morning','Rainmaker','The Last Guest','Hillsong','Soft Thunder','Good Night'}

function P.data(X,kit)
  local add,armour,weapon,supply,mob=kit.add,kit.armour,kit.weapon,kit.supply,kit.mob
  local C=X.creatures
  -- Things ----------------------------------------------------------------------------------
  supply('nid_tooth','Splinter of Nidhogg','nid_tooth',260,.6,{kind='good',text='A tooth, and pale wood that grew around it.'})
  supply('hydra_gall','Hydra Gall','hydra_gall',140,.3,{kind='good',text='It is green, and it is never quite still. An alchemist pays well for it.'})
  add('linden_seed','Linden Seed','linden_seed','key',0,.1,{key=true,use=function() if P.rules then P.rules.after.plant() end return false end,text='A seed of the great linden. Plant it on open ground beside your own house, or beside the house that the elves gave you.'})
  armour('rootwood_plate','Rootwood Plate','rootwood_plate','body',3100,28,8,{form='rootwood',named=true,fixed={hp=40,regen=2.5},rooted=true,text='White root wood. It mends itself while you stand still.'})
  weapon('linden_staff','Green Staff','linden_staff',2500,11,18,1.05,1.95,'hafted',{style='staff',shape='linden_staff',hands=2,power=44,wit=40,named=true,leafing=true,fixed={mana=40,wit=6},text='It grows a leaf for each spell. Five leaves fall, and they heal who stands below them.'})
  weapon('nameless_sword','Sword without a Name','nameless_sword',3000,34,50,1.05,1.9,'blades',{style='sword',shape='nameless_sword',hands=1,w=4,might=40,named=true,fixed={might=6,crit=8,luck=10},text='It lay in the tail of a serpent, longer than the oldest song. Nobody ever called it anything.'})
  add('golden_scale','Golden Scale','golden_scale','jewel',1200,.1,{slot='charm',named=true,fixed={hp=30,regen=4,might=4},text='One scale of the gold head. A cut closes while you look at it.'})
  X.traits[#X.traits+1]={'rooted','Your wounds close twice as fast while you stand still','c8f09a'}
  X.traits[#X.traits+1]={'leafing','A leaf grows for each spell. The fifth one heals','9ae05a'}

  -- Creatures ---------------------------------------------------------------------------------
  -- A white grub lives in the holes of the dead wood. It hears steps.
  mob('root_grub','Wood Grub',52,9,16,3,3.9,1.1,1.5,6,0,'foe',{size=2,xp=22,voice='grub',drops={{'bonedust',1,2,.4}},
    deeds={{id='rear',act='heavy',form='circle',from='ahead',r=1.1,time=1.05,rest=.7,wait=6,far=1.7,dmg=1.6,hit={slow=1}}}})
  -- Nidhogg. His marks are long and slow, and each of his blows misses who stands behind a wall of roots.
  mob('nidhogg','Nidhogg',1200,107,164,18,4.3,1.5,2.7,14,700,'foe',{size=6,body=.6,force=false,voice='gnawer',tune='root_gnaw',gear=1,gifts=2,xp=560,drops={{'nid_tooth',3,5},{'ruby',1,2},{'emerald',1,2}},
    boss={days=3,title='The Hunger at the Root'},phases={.66,.33,words={[2]='Nidhogg shakes the roof. New roots grow, and he is still hungry.',[3]='Nidhogg no longer looks at the root. He looks at you.'}},
    deeds={{id='bite',act='bite',form='circle',from='ahead',r=1.6,time=1.2,rest=.8,wait=4,far=3.4,dmg=1.5,push=1},
      {id='splinters',act='breath',form='cone',r=7.6,half=.42,kind='slam',mouth={3,20},time=1.6,rest=1,wait=9,near=1.8,far=8.5,dmg=1.35,hit={bleed=3},sound='breath'},
      {id='lash',act='sweep',opens=3,form='circle',r=3.6,time=1.5,rest=.9,wait=8,far=3,dmg=1.35,push=2.4,throw=true},
      {id='quake',act='heavy',opens=2,form='ring',r=5.4,r0=2.2,time=1.6,rest=.9,wait=11,far=5.2,dmg=1.5,push=1}}})
  C.nidhogg.tall=70
  -- The hydra. Each neck that is awake gives her one more way to bite.
  mob('hydra','The Hydra of the Mire',1200,22,35,14,2.1,1.5,3.6,10,520,'foe',{size=6,body=1,force=false,swim=false,poison=5,voice='hydra',tune='root_necks',gear=1,gifts=2,xp=520,drops={{'hydra_gall',2,4},{'scale',4,8},{'emerald',1,2}},
    boss={days=3,title='Nine Ways to Bite'},phases={.66,.33,words={[2]='The hydra hisses with all her mouths.',[3]='The gold head rises. It wants to end this itself.'}},
    deeds={{id='bite',act='bite',form='circle',from='ahead',r=1.7,kind='venom',time=1.25,rest=.7,wait=4,far=3.9,dmg=1.4,hit={poison=5}},
      {id='snaps',act='sweep',form='cone',r=4.4,half=1.05,time=1.45,rest=.9,wait=7,far=4,dmg=1.35,push=1.4},
      {id='venom',act='breath',opens=3,form='cone',r=7.2,half=.5,kind='venom',mouth={2.6,40},time=1.6,rest=1,wait=9,near=2,far=8,dmg=1.2,share=1.2,hit={poison=6},sound='breath'},
      {id='rain',act='roar',opens=2,form='circle',from='target',r=1.2,n=5,spread=2.3,each=.15,kind='venom',cast='bolt_venom',time=1.4,rest=.9,wait=10,near=2,far=9,dmg=1.2,hit={poison=4}},
      {id='stomp',act='stomp',form='circle',r=3,time=1.4,rest=.9,wait=9,far=2.6,dmg=1.5,push=2.2,throw=true}}})
  C.hydra.tall=92
  -- The serpent with eight heads. Its feet are as heavy as a hill.
  mob('eight_serpent','The Serpent with Eight Heads',1600,92,139,22,2.5,1.6,4,12,800,'foe',{size=6,body=1.5,force=false,voice='eightfold',tune='root_eight',gear=1,gifts=3,xp=680,drops={{'scale',8,12},{'pearl',3,5},{'sapphire',2,3}},
    boss={days=4,title='The Hill that Drinks'},phases={.6,.3,words={[2]='The ground of the valley shakes. The hill is angry now.',[3]='The last heads look at you, and no other thing.'}},
    deeds={{id='bite',act='bite',form='circle',from='ahead',r=2,time=1.4,rest=.7,wait=4,far=4.4,dmg=1.5,push=1.2},
      {id='snaps',act='sweep',form='cone',r=5.4,half=1.2,time=1.65,rest=.9,wait=7,far=4.8,dmg=1.35,push=1.6},
      {id='breath',act='breath',opens=3,form='cone',r=8.4,half=.42,kind='storm',mouth={3.4,52},time=1.7,rest=1,wait=9,near=2,far=9,dmg=1.35,sound='breath'},
      {id='stomp',act='stomp',form='circle',r=4,time=1.55,rest=1,wait=9,far=3.4,dmg=1.5,push=2.6,throw=true},
      {id='hill',act='roar',opens=2,form='ring',r=7,r0=3.6,time=1.7,rest=.9,wait=12,far=7,dmg=1.4,push=1.2,sound='root_quake'}}})
  C.eight_serpent.look,C.eight_serpent.tall='eight_heads',104
  -- Wick Fenn of Reedholm. He carries the torch and closes necks. He falls down, but he does not die.
  mob('torch_bearer','Wick Fenn',260,6,11,8,4.4,1.3,1.8,9,0,'ally',{size=2,peace=true,voice='man',xp=0,look='torch_bearer'})
  local function speak(l,...) if l then for _,q in ipairs{...} do l[#l+1]=q end end end
  require('more.root.words').lines(X,speak,P)
end

function P.cast(add)
  add('root_grub','larva',{c=0xd8cbb0,band=0x9a7c70,belly=0xf4ecd8,k=1.05},44,36)
  local cloth for _,name in ipairs(require('more').names) do if name=='cloth' then cloth=true end end
  local o={skin=0x9a6a48,legs=0x4f4634,hair=0x241c1c,helm='brim',helmc=0xd8c07a,belt=0xc8a45c,weapon='torch',metal=0xffb04a}
  if cloth then o.armor,o.armorc,o.shins,o.shinsc,o.feet,o.feetc='tunic',0x4a7a74,'trousers',0x4f4634,'highboots',0x4a3426 else o.shirt,o.sleeve=0x4a7a74,0x4a7a74 end
  add('torch_bearer','human',o)
end

function P.game(G,kit)
  local R={}
  P.rules=R
  R.core=require 'more.root.core'
  R.scene=require 'more.root.scene'
  R.core.game(G,kit,P)
  for _,name in ipairs{'cellar','after','nidhogg','hydra','serpent'} do R[name]=require('more.root.'..name) end
  require 'more.root.gear'.game(G,R.core,R) R.after.game(G,R.core,R) R.cellar.game(G,R.core,R) R.nidhogg.game(G,R.core,R) R.hydra.game(G,R.core,R) R.serpent.game(G,R.core,R)
  R.scene.game(G,P,R)
end
function P.deeds(M,kit) require('more.root.words').deeds(M,kit,P) end
function P.ui(U,kit) require('more.root.words').ui(U,kit,P) end
function P.voices(specs,families) require('more.root.sound').voices(specs,families) end
function P.music(themes) require('more.root.sound').music(themes) end
function P.models(M,kit) require 'more.root.arms'(kit and kit.Arms) if kit and kit.Rig then require 'more.root.larva'(M,kit) end end
-- The heaviest view of this pack: the serpent with eight heads awake in its valley, full barrels, and a shower of its marks.
function P.trial(T)
  T.scene('heads','the serpent with eight heads in its valley, and three heads that sleep',function()
    local G=require 'game'
    local v=require('world').places.eight_valley
    T.go(v.cx+3,v.cy+5) T.hour(11) T.weather 'clear'
    local S=P.rules.serpent
    G.hero.flags.root_valley=true S.settle()
    G.spawnT=0 G.update(1/30,0,0)
    local m
    for i=#G.mobs,1,-1 do local q=G.mobs[i] if q.mob=='eight_serpent' and not m then m=q else G.drop(q) table.remove(G.mobs,i) end end
    G.spawnT=1e9
    if m then S.rouse(m) for i=1,3 do G.necks.set(m,i*2,'asleep') end m.hp,m.max=1e6,1.6e6 m.trial=true end
    return T.fight()
  end)
end
return P
