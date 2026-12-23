-- The arsenal: more weapons and shields, the six weapons of the lords, their recipes, and who sells or drops them.
-- game.lua holds the rules of the properties, such as bleed and cleave, and X.traits in data.lua holds their texts.
local A={}
local weapons={
  -- One hand.
  {'spiked_club','Spiked Club',44,10,16,1.06,1.6,'hafted',{style='mace',w=6,might=16,stun=.08},'forge','smithing',14,{{'metal',4},{'board',3}}},
  {'bearded_axe','Bearded Axe',90,11,19,1.1,1.7,'hafted',{style='axe',w=6,might=26,chop=true,sunder=2},'forge','smithing',34,{{'metal',9},{'board',2}}},
  {'reaver','Reaver',102,12,18,1.08,1.65,'blades',{style='sword',w=6,might=28,bleed=2},'forge','smithing',38,{{'metal',10},{'horn',1}}},
  {'morning_star','Morning Star',118,12,21,1.16,1.7,'hafted',{style='mace',w=7,might=30,stun=.15},'forge','smithing',42,{{'metal',11},{'board',1}}},
  {'sawtooth','Sawtooth',190,13,20,1.08,1.8,'blades',{style='sword',might=32,bleed=3},'forge','smithing',56,{{'metal',13},{'horn',2}}},
  {'crescent_axe','Crescent Axe',222,14,22,1.16,1.75,'hafted',{style='axe',w=6,might=36,chop=true,sunder=2},'forge','smithing',60,{{'metal',13},{'board',2},{'silver',2}}},
  {'war_flail','War Flail',238,13,24,1.18,1.95,'hafted',{style='mace',w=7,might=38,stun=.18},'forge','smithing',62,{{'metal',15},{'hide',2},{'board',1}}},
  {'serpent_fang','Serpent Fang',255,7,13,.63,1.5,'blades',{style='knife',w=2,might=15,stab=true,venom=3},'forge','smithing',64,{{'metal',8},{'emerald',1},{'silk',2}}},
  {'runeblade','Runeblade',470,15,23,1.11,1.9,'blades',{style='sword',might=42,power=14},'forge','smithing',78,{{'metal',15},{'sapphire',2},{'bonedust',6}}},
  -- Two hands.
  {'greatsword','Greatsword',192,17,28,1.37,2.05,'blades',{style='double',hands=2,w=8,might=42,guard=6},'forge','smithing',56,{{'metal',18},{'hide',2}}},
  {'glaive','Glaive',262,17,27,1.28,2.35,'spears',{style='double',hands=2,w=7,might=36,brace=true},'forge','smithing',64,{{'metal',14},{'board',5},{'silk',2}}},
  {'flamberge','Flamberge',345,20,32,1.46,2.15,'blades',{style='double',hands=2,w=9,might=50,cleave=true},'forge','smithing',70,{{'metal',22},{'ruby',1}}},
  {'skull_maul','Skull Maul',352,24,37,1.7,1.85,'hafted',{style='hammer',hands=2,w=11,might=52,sunder=2,stun=.15},'forge','smithing',72,{{'metal',18},{'trophy',1},{'bonedust',8}}},
  {'war_scythe','War Scythe',374,20,35,1.5,2.2,'spears',{style='double',hands=2,w=8,might=40,cleave=true},'forge','smithing',74,{{'metal',16},{'board',6},{'bonedust',8}}},
  {'earthbreaker','Earthbreaker',560,28,42,1.82,1.9,'hafted',{style='hammer',hands=2,w=13,might=62,sunder=2,stun=.25},'forge','smithing',84,{{'metal',20},{'stone',16},{'ruby',1}}},
  {'winged_spear','Winged Spear',104,11,20,1.13,2.5,'spears',{style='spear',hands=2,w=6,might=22,brace=true,guard=8},'forge','smithing',40,{{'metal',8},{'board',4},{'feather',6}}},
  {'trident','Trident',136,13,21,1.17,2.55,'spears',{style='spear',hands=2,w=6,might=28,brace=true,pierce=true},'forge','smithing',48,{{'metal',10},{'board',4}}},
  {'halberd','Halberd',236,18,28,1.45,2.45,'spears',{style='spear',hands=2,w=9,might=42,brace=true,cleave=true},'forge','smithing',62,{{'metal',16},{'board',5}}},
  -- Bows and staffs.
  {'horn_bow','Horn Bow',130,10,17,1.14,8.5,'archery',{style='bow',hands=2,w=4,might=20,ammo=true,ranged=true,flight=21},'bench','carpentry',42,{{'board',5},{'horn',4},{'silk',1}}},
  {'arbalest','Arbalest',330,23,37,2.14,9.5,'archery',{style='cross',hands=2,w=10,might=36,ammo=true,ranged=true,pierce=true,through=1},'bench','carpentry',70,{{'board',10},{'iron',10},{'horn',2}}},
  {'wyrm_bow','Wyrm Bow',540,16,25,1.35,10.5,'archery',{style='bow',hands=2,might=38,ammo=true,ranged=true,fire=4},'bench','carpentry',82,{{'board',10},{'scale',6},{'horn',4},{'silk',4}}},
  {'serpent_staff','Serpent Staff',166,8,13,1.05,1.9,'hafted',{style='staff',hands=2,power=18,guard=8},'bench','carpentry',44,{{'board',8},{'horn',2},{'moonbell',4}}},
  {'skull_staff','Skull Staff',240,8,15,1.06,1.9,'hafted',{style='staff',hands=2,power=23,drain=2},'bench','carpentry',60,{{'board',8},{'trophy',1},{'bonedust',8}}},
  {'shard_staff','Shard Staff',570,10,15,1.04,1.9,'hafted',{style='staff',hands=2,power=38,mana=16},'bench','carpentry',86,{{'board',12},{'sapphire',2},{'frost',3}}}
}
-- A lord drops his weapon once. In a long fight it does 15 percent more damage than the best masterwork in ember or frost
-- with the same hold. The rules test counts the metal, the properties and the marks. fixed holds the magic marks.
local named={
  {'antlerfall','Antlerfall',1600,25,38,1.14,2.6,'spears',{style='spear',hands=2,w=6,might=40,brace=true,fixed={regen=3,haste=10,hp=20},text='A spear from the crown of the Stag.'}},
  {'slagheart','Slagheart',1700,44,67,1.79,1.95,'hafted',{style='hammer',hands=2,w=12,might=60,sunder=2,stun=.25,fixed={fire=8,might=6,ward=5},text='Its core still glows.'}},
  {'widowkiss','Widowkiss',1700,14,21,.6,1.55,'blades',{style='knife',w=2,might=20,stab=true,venom=5,fixed={leech=6,crit=10,grace=6},text='It strikes without a sound.'}},
  {'rimepike','Rimepike',1800,26,39,1.33,3,'spears',{style='spear',hands=2,w=8,might=50,brace=true,pierce=true,fixed={cold=8,ward=5,mana=20},text='The ice on this pike never melts.'}},
  {'emberfang','Emberfang',2200,22,32,1.08,1.95,'blades',{style='sword',might=50,bleed=4,fixed={fire=6,crit=6,luck=20},text='A tooth of the dragon. It still burns.'}},
  {'thornreign','Thornreign',2600,37,55,1.44,2.2,'blades',{style='double',hands=2,w=9,might=64,bleed=4,cleave=true,fixed={leech=6,regen=4,might=8},text='The sword of the Hollow King.'}}
}
local shields={
  {'round_shield','Round Shield',62,4,5,{block=.17,might=14,metal=true,bash=true},'forge','smithing',26,{{'metal',5},{'board',4}}},
  {'spiked_shield','Spiked Shield',150,5,8,{block=.21,might=28,metal=true,spikes=3},'forge','smithing',50,{{'metal',12},{'board',2}}},
  {'winged_shield','Winged Shield',186,5,5,{block=.2,might=20,metal=true,nimble=5},'forge','smithing',56,{{'metal',10},{'feather',24}}},
  {'thornwood_shield','Thornwood Shield',200,5,5,{block=.21,might=18,snare=2},'bench','carpentry',58,{{'board',14},{'emerald',1},{'silk',2}}},
  {'tower_shield','Tower Shield',230,8,13,{block=.3,might=45,metal=true,slow=.04,wall=true},'forge','smithing',60,{{'metal',18},{'board',6}}},
  {'crescent_shield','Crescent Shield',266,5,5,{block=.2,might=20,metal=true,haste=4},'forge','smithing',64,{{'metal',10},{'pearl',1}}},
  {'skull_shield','Skull Shield',286,6,8,{block=.23,might=28,metal=true,feast=4},'forge','smithing',66,{{'metal',8},{'trophy',1},{'bonedust',8}}},
  {'sun_shield','Sun Shield',350,7,9,{block=.25,might=35,metal=true,blind=1},'forge','smithing',70,{{'metal',14},{'ruby',1}}},
  {'dread_shield','Dread Shield',392,7,10,{block=.26,might=38,metal=true,dread=2.5},'forge','smithing',74,{{'metal',14},{'trophy',1},{'horn',4}}},
  {'rune_shield','Rune Shield',442,7,8,{block=.25,might=32,metal=true,bolts=true},'forge','smithing',78,{{'metal',14},{'sapphire',1},{'moonbell',6}}},
  {'drake_shield','Drake Shield',640,8,8,{block=.28,might=35,fireproof=35},'forge','smithing',84,{{'scale',8},{'silver',4}}}
}
A.weapons,A.named,A.shields=weapons,named,shields
-- The older weapons share the properties.
local older={axe={sunder=2},greataxe={sunder=2,cleave=true},spear={brace=true},pike={brace=true,pierce=true}}
-- The shops sell each item with a recipe up to skill 60. A smith shows 5 of his new goods on one day, and the other shops show all of them.
local shops={
  smith={show=5,'spiked_club','bearded_axe','reaver','morning_star','sawtooth','crescent_axe','greatsword','winged_spear','trident','round_shield','spiked_shield','winged_shield','tower_shield'},
  bow={'horn_bow','thornwood_shield'},
  mage={'serpent_staff','skull_staff'}
}
-- The finds of each tier. The best ones come only from loot and from the forge.
local pools={
  {'spiked_club','bearded_axe','round_shield'},
  {'spiked_club','bearded_axe','reaver','winged_spear','round_shield'},
  {'reaver','morning_star','winged_spear','trident','horn_bow','serpent_staff','spiked_shield','winged_shield'},
  {'sawtooth','crescent_axe','greatsword','trident','halberd','skull_staff','tower_shield','thornwood_shield','crescent_shield','skull_shield'},
  {'war_flail','serpent_fang','glaive','halberd','flamberge','skull_maul','war_scythe','arbalest','skull_shield','sun_shield','dread_shield'},
  {'runeblade','flamberge','war_scythe','earthbreaker','wyrm_bow','shard_staff','sun_shield','rune_shield','drake_shield'}
}
-- What a creature has in its hands is also what it can leave behind. bleed and sunder are the marks of a heavy cleaver.
local creatures={
  bandit={carries={'reaver','round_shield'}},orc={carries={'bearded_axe','reaver','spiked_club'},bleed=1.5,sunder=2},orc_archer={carries={'horn_bow'}},orc_shaman={carries={'serpent_staff','skull_staff'}},
  ogre={carries={'spiked_club','morning_star'}},ettin={carries={'morning_star','war_flail'}},troll={carries={'spiked_club','bearded_axe'}},skeleton={carries={'broadsword','round_shield'}},
  harpy={carries={'winged_spear','winged_shield'}},imp={carries={'trident'}},lich={carries={'skull_staff','skull_shield'}},daemon={carries={'war_flail','flamberge','dread_shield'}},
  sea_serpent={carries={'trident','serpent_fang'}},dragon={carries={'runeblade','wyrm_bow','drake_shield'}},cinder_maul={sunder=2},hollow_king={bleed=3},
  slime={dry=true},slime_small={dry=true},ember_slime={dry=true},wisp={dry=true},treant={dry=true},blight={dry=true}
}

function A.data(X,kit)
  for _,r in ipairs(weapons) do
    kit.weapon(r[1],r[2],r[1],r[3],r[4],r[5],r[6],r[7],r[8],r[9])
    kit.make(r[1],1,r[10],r[11],r[12],r[13])
  end
  for i,r in ipairs(named) do
    r[9].named=true
    kit.weapon(r[1],r[2],r[1],r[3],r[4],r[5],r[6],r[7],r[8],r[9])
    X.lords[i].weapon=r[1]
  end
  for _,r in ipairs(shields) do
    kit.armour(r[1],r[2],r[1],'shield',r[3],r[4],r[5],r[6])
    kit.make(r[1],1,r[7],r[8],r[9],r[10])
  end
  for id,o in pairs(older) do for k,v in pairs(o) do X.items[id][k]=v end end
  X.items.bandage.text='Closes a wound and restores health after a short time. A hard blow of a lord during the work halves what it heals.'
  for id,o in pairs(creatures) do for k,v in pairs(o) do X.creatures[id][k]=v end end
  for role,l in pairs(shops) do
    local shop=X.shops[role]
    shop.more,shop.show=shop.more or {},l.show
    for _,id in ipairs(l) do shop.more[#shop.more+1]=id end
  end
  -- People speak of the new arms.
  for role,l in pairs{
    adventurer={'An axe breaks armour. Give a golem five blows, and it is soft.','Let a foe run into your spear. It hurts twice as much.','A toothed blade leaves a wound that bleeds. The dead have no blood.','Turn a tower shield to the archers. No arrow goes through it.'},
    guard={'An orc cleaver leaves a deep wound. Use a bandage at once.','A spear holds the gate better than a sword.'}
  } do for _,s in ipairs(l) do X.talk[role][#X.talk[role]+1]=s end end
  for _,s in ipairs{'Each lord carries a weapon that no smith can make.','A sun shield blinds the dead. The barrows are full of them.','A bolt of an arbalest goes through one foe and finds the next.','Each day a smith shows different weapons.'} do X.rumours[#X.rumours+1]=s end
end
-- A state shows on the figure: stars circle above a stunned head, thorns hold the feet, and a skull follows a foe in fear.
-- dx and dy move the sign on the ground plan, so that a star passes behind the head and in front of it.
-- The skull of the target stands above its name. The field bind tells what holds the feet, and 1 stands for thorns.
local sin,cos=math.sin,math.cos
local function sign(draw,e,id,dx,dy,lift,depth)
  if not id then return end
  local q=draw.temp()
  q.x,q.y,q.z,q.sprite,q.lift,q.depth2=e.x+dx,e.y+dy,e.z,id,lift,e.x+e.y+depth
  draw.push(q)
end
local function states(draw,e,ids,time,target)
  local top=(e.lift or 0)+29+(e.tall or 0)
  if (e.stun or 0)>0 then for k=0,2 do local a=time*5+k*2.0944 local x,y=cos(a)*.3,sin(a)*.3 sign(draw,e,ids.state_star,x,y,top,x+y) end end
  if (e.fear or 0)>0 then sign(draw,e,ids.state_fear,0,0,top+(e==target and 28 or 11)+sin(time*8)*1.5,.02) end
end
local Game,World
function A.scene(scene,draw)
  -- The rules test has no renderer.
  local R,G=package.loaded.render,Game
  if not R then return end
  if not G.hero.shade then states(draw,G.hero,R.sprites,G.time) end
  for _,m in ipairs(G.mobs) do
    if ((m.stun or 0)>0 or (m.fear or 0)>0) and draw.visible(m) then
      -- The scene hides a person inside a closed building.
      local b=World.build[World.at(m.x,m.y)]
      -- The head of a wyrm can lie 3 tiles away from the place of the creature.
      if b==0 or b==scene.inside then local q=G.wyrm and G.wyrm.head(m) or m states(draw,q,R.sprites,G.time,G.target==m and q) end
    end
  end
end
function A.game(G)
  Game,World=G,require 'world'
  G.on('scene',A.scene)
  for tier,l in ipairs(pools) do for _,id in ipairs(l) do G.pools[tier][#G.pools[tier]+1]=id end end
  -- The line comes in the first frame, after the welcome.
  local owed
  G.on('load',function() owed=#require'deeds'.owed()>0 end)
  G.on('update',function() if owed then owed=nil G.say('The Warden of Rowanmere holds a treasure for you.','ffda48') end end)
end
-- Each property has a short sound, so that the player hears it in a crowd.
function A.voices(specs)
  specs.wound={{'noise',0,0,.12,.34,0,.16},{'sine',170,62,.12,.24}}
  specs.crack={{'noise',0,0,.05,.34,.01,.75},{'square',1180,520,.09,.08,.01},{'sine',330,110,.1,.26}}
  specs.brace={{'sine',240,64,.2,.5},{'noise',0,0,.07,.36,0,.3},{'square',830,790,.14,.06,.03}}
  specs.thump={{'sine',150,48,.18,.5},{'noise',0,0,.1,.3,0,.12}}
  specs.snare={{'noise',0,0,.24,.24,0,.5,'swell'},{'sine',210,340,.16,.14,.05}}
  specs.dazzle={{'sine',880,1760,.3,.14},{'sine',1320,2640,.26,.1,.04}}
  specs.fear={{'saw',230,104,.4,.12},{'saw',244,98,.4,.1},{'noise',0,0,.3,.16,0,.2,'swell'}}
end
-- The save keeps the list of the lord weapons that the hero has held.
function A.deeds(_,kit) kit.keep[#kit.keep+1]='named' end
return A
