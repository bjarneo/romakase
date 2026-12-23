-- The rows of the pack plains: creatures and their deeds, the items, the shop of the herd, the looks, and the page in the Book of Names.
-- herd.lua, wild.lua and medusa.lua hold the rules of these creatures.
local Z={}

function Z.data(A,X,kit)
  local mob,add,C=kit.mob,kit.add,X.creatures

  -- Items -----------------------------------------------------------------------------------------
  X.powers.pounce='sum'
  local t=X.traits
  t[#t+1]={'bright','It throws a gaze back','e8f4ff'}
  t[#t+1]={'stare','A block turns the foe to stone for %d seconds','bfe8c0'}
  t[#t+1]={'gallop','From the saddle its blows are %d%% harder','f0c878'}
  t[#t+1]={'pounce','The first blow after a roll is %d%% harder','ffb45a'}
  kit.armour('mirror_shield','Mirror Shield','mirror_shield','shield',310,5,6,{block=.2,might=20,metal=true,bright=true,text='The herd polishes it with sand and wine. You see your own face in it.'})
  kit.make('mirror_shield',1,'forge','smithing',44,{{'silver',9},{'metal',4}})
  kit.armour('medusa_shield','The Still Face','medusa_shield','shield',1500,9,6,{block=.28,might=20,bright=true,stare=2,named=true,text='She closed one eye for the picture. Nobody knows which one.'})
  if X.items.sun_shield then X.items.sun_shield.bright=true end
  kit.weapon('herd_bow','Bow of the Herd','herd_bow',420,12,20,1.1,9.5,'archery',{style='bow',hands=2,w=4,might=18,ammo=true,ranged=true,flight=22,gallop=30,text='The herd draws it in a gallop. It is not made for people who stand.'})
  kit.weapon('queen_sting','Sting of the Queen','serpent_fang',1250,13,21,.68,1.6,'blades',{style='knife',w=2,might=18,stab=true,venom=6,named=true,shape='serpent_fang',fixed={crit=8,haste=6},text='It still moves a little when the sand is warm.'})
  local function jewel(id,name,slot,value,fixed,text,o) o=o or {} o.slot,o.named,o.fixed,o.text=slot,true,fixed,text add(id,name,id,'jewel',value,.1,o) end
  jewel('tiger_fang','Fang of the Winged Tiger','charm',620,{crit=5,grace=4},'Roll, and then strike. The tiger teaches it the hard way.',{pounce=40})
  jewel('vow_ring','Ring of the Kept Word','ring',700,{hp=22,ward=6,might=3},'Dame Corra Vey swore on it. Stone does not break a vow.')
  jewel('sun_coin','Old Sun Coin','charm',560,{luck=30,wit=2},'The realm that made it is gone. The coin still wins each throw.')
  kit.supply('gorgon_blood','Drop of Pale Blood','gorgon_blood',160,.1,{text='One drop wakes a person of stone. On flesh it closes each wound.'})
  add('herd_horn','Horn of the Herd','herd_horn','use',0,1,{text='Blow it on open ground. Three of the herd come and charge beside you. They need five minutes until the next time.'})
  X.items.herd_horn.safe=true

  -- The herd buys what the steppe gives. The rows from friend on come in herd.lua.
  X.shops.herd={sell={'mirror_shield','strong_wine','spear','arrow','bandage','roast','hide','herd_bow'},buy={'hide','horn','meat','feather','berries','grain','cabbage','weapon'},teach={'archery','spears','taming'}}

  -- The herd: herd.lua turns the ones of the camp and the outriders into hosts or foes. ---------------------
  local scrape=function(m,t,d,row) return A.herd.scrape(m,t,d,row) end
  local free=function(m,t,d,row) return A.herd.may(m,t,d,row) end
  local function charge(o) local r={id='charge',act='charge',form='line',r=11,half=.5,charge=13,time=1.5,rest=1.1,wait=6,near=3,far=10,share=2.5,dmg=2.2,push=2,throw=true,start=scrape,can=free} for k,v in pairs(o or {}) do r[k]=v end return r end
  local kick={id='kick',act='kick',form='cone',r=2.1,half=.8,turn=math.pi,time=.9,rest=.6,wait=5,far=2.2,dmg=1.8,push=1.6,shape=false}
  local folk={size=3,folk=true,voice='centaur',step='hoof',sheds=nil,drops={{'hide',1,2,.5},{'arrow',4,10,.5},{'berries',2,5,.4}}}
  local function with(p) local r={} for k,v in pairs(folk) do r[k]=v end for k,v in pairs(p) do r[k]=v end return r end
  mob('centaur_spear','Centaur Lancer',132,11,19,9,5,1.3,2.1,9,14,'foe',with{xp=36,deeds={charge(),
    {id='thrust',act='heavy',form='line',r=3.3,half=.42,time=.95,rest=.7,wait=5,far=3.1,dmg=1.8,push=.8,shape=false},kick}})
  local bow={charge{r=8,half=.45,charge=12,near=2.4,far=5,share=.6,dmg=1.6,wait=12},
    {id='long',act='blow',form='line',r=9.5,half=.3,streak='arrow',time=1.15,rest=.6,wait=7,near=3.6,far=9.4,dmg=2,shape=false},kick}
  mob('centaur_bow','Centaur Archer',100,9,15,6,5.2,1.5,7.6,10,14,'foe',with{xp=34,shot='arrow',pitch=1.06,deeds=bow})
  mob('centaur_mare','Swift Ylva',150,10,16,8,5.4,1.4,7.6,10,20,'calm',with{xp=40,shot='arrow',pitch=1.28,deeds=bow})
  mob('centaur_foal','Pim',60,1,2,2,5,1.2,1.2,5,0,'calm',{size=2,folk=true,voice='centaur',pitch=1.7,step='hoof',xp=0})
  mob('centaur_chief','Horrun Longmane',660,22,37,14,4.6,1.55,2.5,10,240,'foe',with{size=4,body=.45,xp=260,gear=1,gifts=2,pitch=.74,title='First of the Herd',phases={.5,words={[2]='Side by side now. Nobody turns.'}},
    boss={days=3,title='First of the Herd',again='Horrun Longmane is back with the herd.',away='The herd waits %s of play for its first runner.'},drops={{'horn',2,4},{'strong_wine',1,2}}})
  C.centaur_chief.deeds={charge{r=12,half=.7,charge=13,time=1.5,rest=1.2,dmg=2.3,push=2.4},
    {id='trunk',act='heavy',form='circle',from='ahead',r=1.9,time=1.35,rest=1,wait=5,far=3.2,dmg=2.4,push=1.4,throw=true},
    {id='sweep',act='sweep',form='cone',r=3.2,half=1.1,time=1.15,rest=.8,wait=6,far=3,cut=1,dmg=1.9,push=1.6,throw=true},kick,
    {id='line',act='rear',opens=2,form='circle',r=2.4,time=1.6,rest=.8,wait=17,far=12,dmg=1.8,push=1.4,words={'Side by side!','Herd! Shoulder to shoulder!'},sound='plains_horn',start=function(m) A.herd.lineUp(m) end}}

  -- The steppe --------------------------------------------------------------------------------------
  mob('hyena','Hyena',44,5,10,2,4.5,1,1.4,10,0,'hunter',{size=2,xp=11,voice='hyena',step='step_paw',tame=44,drops={{'hide',1,2},{'meat',1,1,.5}}})
  C.hyena.deeds={{id='leap',act='leap',form='circle',from='target',track=true,r=1.1,leap=22,time=1,rest=.5,wait=7,near=1.8,far=4.6,dmg=1.7}}
  mob('hyena_matron','Hyena Matron',138,10,17,5,4.5,1.15,1.6,10,0,'hunter',{size=3,xp=34,voice='hyena',pitch=.8,step='step_paw',drops={{'hide',3,5},{'meat',1,3}}})
  C.hyena_matron.deeds={
    {id='leap',act='leap',form='circle',from='target',track=true,r=1.5,leap=26,time=1.25,rest=.8,wait=6,near=2,far=5.5,dmg=2,push=.8},
    {id='bite',act='bite',form='cone',r=1.9,half=.62,time=1,rest=.6,wait=5,far=2,shape=false,dmg=1.8,hit={bleed=2}},
    {id='call',act='howl',call='hyena',n=2,most=2,crowd=2,away=8,below=.6,time=1,rest=.6,wait=22,far=14,sound='hyena_call'}}
  mob('vulture','Vulture',22,3,6,0,4.4,1,1.2,7,0,'prey',{size=2,xp=3,fly=16,voice='vulture',wing='wing_soft',drops={{'feather',8,16},{'meat',1,1,.4}}})
  mob('antelope','Antelope',36,3,6,1,6.3,1.1,1.2,7,0,'prey',{size=2,xp=5,voice='antelope',step='hoof',drops={{'hide',2,3},{'meat',2,3},{'horn',1,1,.5}}})
  mob('bison','Bison',172,14,24,6,4.6,1.4,1.6,6,0,'prey',{size=3,xp=24,voice='bison',step='step_heavy',drops={{'hide',4,7},{'meat',4,6},{'horn',1,2}}})
  C.bison.deeds={
    {id='charge',act='charge',form='line',r=8,half=.6,charge=11,time=1.15,rest=1,wait=5,near=2.2,far=8,share=2,dmg=2,push=1.8,throw=true,sound='bison_blow'},
    {id='horns',act='sweep',form='cone',r=2.3,half=.85,time=.95,rest=.7,wait=5,far=2.2,cut=-1,shape=false,dmg=1.7,push=1}}

  mob('scorpion_queen','The Queen Below',640,20,33,14,2.7,1.5,2.4,10,160,'foe',{size=5,body=.85,dry=true,xp=280,voice='bug',pitch=.5,step='step_heavy',gear=1,gifts=2,relic='queen_sting',light={255,138,58,46},title='She Sleeps under the Well',
    phases={.5,words={[2]='The sand moves in many places.'}},boss={days=2,title='She Sleeps under the Well',again='The sand beside the Quiet Well moves again.'},drops={{'silk',4,8},{'emerald',1,2}},
    sleep={pose='burrow',part=1,chips={226,196,140},text='The sand beside the well stands up.'}})
  C.scorpion_queen.deeds={
    {id='sting',act='heavy',form='line',r=6.4,half=.55,kind='venom',time=1.25,rest=.7,wait=6,near=2,far=6.2,share=2,dmg=2.4,push=.6,sound='bug_blow'},
    {id='claws',act='snap',form='cone',r=3.1,half=.85,time=1.1,rest=.7,wait=5,far=2.8,dmg=1.9,push=.8,shape=false},
    {id='sweep',act='sweep',form='cone',r=3.6,half=1.2,time=1.25,rest=.9,wait=7,far=3.2,cut=-1,dmg=1.8,push=1.8,throw=true},
    {id='below',act='burrow',form='circle',from='target',track=true,r=2,leap=1,fade=true,time=1.65,rest=1,wait=11,near=3,far=10,dmg=2.2,push=1.4,throw=true},
    {id='brood',act='tap',opens=2,phase=2,call='scorpion',n=2,most=2,crowd=2,time=1.1,rest=.8,wait=24,far=14,words=nil}}

  -- The winged tiger ----------------------------------------------------------------------------------
  local wings=require('more.wings').fly
  local mount={id='winged_tiger',name='Winged Tiger',speed=1.62,air=true,fly=wings{speed=12.4,burst=19,turn=3.1,cost=15,claws=1.3},step='step_paw',gift='It flies, and its claws are long.',
    from='One hunts east of the red cliffs, and one in the Cloudstair. Roll below its leap until it kneels.'}
  X.mounts[#X.mounts+1]=mount
  mob('winged_tiger','Winged Tiger',290,16,27,8,5,1.25,2,10,0,'foe',{size=4,body=.45,xp=130,tame=88,ride=#X.mounts,voice='tiger',pitch=.8,step='step_paw',places=3,sheds={'feather',0x9c2c22},gear=1,
    drops={{'hide',4,6},{'feather',20,40},{'tiger_fang',1,1,.35}}})
  C.winged_tiger.deeds={
    {id='pounce',act='pounce',form='circle',from='target',track=true,r=1.75,leap=66,time=1.6,rest=1,wait=5,near=2.2,far=8.5,share=3,dmg=2.7,push=1.2,throw=true,sound='tiger_blow',start=function(m,q,d,row) A.wild.rise(m,row) end},
    {id='claws',act='claw',form='cone',r=2.6,half=.95,time=1.05,rest=.7,wait=6,far=2.6,cut=3,shape=false,dmg=1.9},
    {id='scream',act='scream',form='cone',r=4,half=.6,kind='wind',time=1.2,rest=.8,wait=11,near=1.4,far=4.2,dmg=.9,push=2.4,sound='tiger_call'}}

  -- Medusa ----------------------------------------------------------------------------------------------
  -- medusa.lua has her gaze, because it is no blow: it lasts, and the hero can look away.
  mob('medusa','Medusa',900,20,33,12,3.1,1.7,7.5,11,0,'foe',{size=4,body=.4,xp=520,shot='arrow',voice='medusa',step='step',gear=1,gifts=3,relic='medusa_shield',title='Of the Still Garden',light={190,240,170,40},
    phases={.55,words={[2]='Look at me. Somebody has to.'}},boss={days=3,title='Of the Still Garden',again='Somebody walks in the Still Garden again.',away='The garden stays empty for %s of play.'},drops={{'gorgon_blood',3,3},{'emerald',1,3}}})
  C.medusa.deeds={
    {id='volley',act='volley',form='circle',from='target',r=1.25,n=3,spread=2.1,each=.44,cast='arrows',time=1.1,rest=1.65,wait=8,near=2.6,far=9.5,dmg=1.5},
    {id='snakes',act='heavy',form='cone',r=3.1,half=.8,kind='venom',time=1.1,rest=.8,wait=5,far=2.9,dmg=1.8,sound='medusa_hiss'},
    {id='wing',act='wing',form='cone',r=4.2,half=.95,kind='wind',time=1.35,rest=.8,wait=9,far=3.2,dmg=1.2,push=3.2,throw=true},
    {id='leap',act='leap',form='circle',from='target',track=true,r=1.8,leap=58,time=1.45,rest=.5,wait=10,near=3.4,far=9,dmg=2.2,push=1.2},
    {id='nest',act='raise',opens=2,phase=2,call='mire_viper',n=2,most=1,crowd=2,time=1.2,rest=.8,wait=30,far=14,sound='medusa_hiss',words={'Wake up, small ones.'}}}

  -- The Book of Names, and the page in the Book of Deeds --------------------------------------------------
  X.names=X.names or {}
  X.names[#X.names+1]={id='plains',name='Tales of the Steppe',rows={
    {id='centaur_spear',name='Centaur',look='centaur_spear',text='Four feet to run, and two hands to regret it.',sign='Three scrapes on the ground',against='Step aside after the third scrape. It cannot turn. Strong wine lowers each guard.',mob={'centaur_spear','centaur_bow'}},
    {id='centaur_chief',name='Horrun Longmane',look='centaur_chief',price=3,text='He was the first of the herd before the well had a name.',sign='A horn, and then the ground shakes',against='Good manners. Strong wine, when the manners do not help.'},
    {id='hyena',name='Hyena',look='hyena',text='It laughs because it can wait.',sign='A circle that gets no smaller',against='Stay healthy. The pack runs when the matron falls.',mob={'hyena','hyena_matron'}},
    {id='scorpion_queen',name='The Queen Below',look='scorpion_queen',price=3,text='The well is quiet because the birds know.',sign='Warm sand without wind',against='Stand still until the sting comes, and then not. It sticks in the ground.'},
    {id='winged_tiger',name='Winged Tiger',look='winged_tiger',price=3,text='It is a rumour with stripes.',sign='A shadow that grows',against='Roll below it. Its back is open when it lands.'},
    {id='medusa',name='Medusa',look='medusa',price=4,text='She has the best garden of the south, and nobody visits it twice.',sign='Statues that look afraid',against='Look away, or carry a bright shield. She fears one face, and it is hers.'}}}
  X.book[#X.book+1]={id='plains',name='The steppe',rows={
    {id='herd',name='The Herd',look='centaur_mare',text='Guests of the herd leave their blade in its sheath. The tents stand in the south-east of the Bonewind Steppe.',have=function(h) return h.flags.plains_met and true or false end},
    {id='race',name='Three Posts',icon='i_herd_bow',text='Swift Ylva runs around three posts against each guest who asks.',have=function(h) return h.flags.plains_won and true or false end},
    {id='foal',name='Pim',look='centaur_foal',text='A foal that knows each path away from home.',have=function(h) return h.flags.plains_foal and true or false end},
    {id='garden',name='The Still Garden',look='medusa',text='Three people of stone on the temple isle wait for a drop of pale blood.',have=function(h) return h.flags.plains_free3 and true or false end},
    {id='tiger',name='Winged Tiger',look='winged_tiger',text='Few people ride one. Nobody rides one twice without a scar.',have=function(h) return h.steeds.winged_tiger and true or false end}}}
end

function Z.models(M,kit)
  local Arms=kit.Arms
  -- A disc of silver without a picture. A soft band of light goes over it, and the rim is copper.
  Arms.shield('mirror_shield',0xdfe8f2,function(q)
    local s,egg,limb=q.s,q.egg,q.limb
    egg(s,-.3,0,0,.55,6.7,6.7,0x7a4a2c) egg(s,.1,0,0,.8,6.5,6.5,0xc07a44) egg(s,.55,0,0,.9,5.6,5.6,q.c)
    egg(s,.95,.9,1.2,.75,3.9,3.7,0xf6fbff,true)
    limb(s,1.5,-3.4,-1.2,1.6,1.2,3.6,.42,.42,0xffffff,true) limb(s,1.4,-2.2,-2.9,1.5,2.9,1.9,.3,.3,0xffffff,true)
    for k=0,5 do local a=k/6*2*math.pi egg(s,.7,math.cos(a)*6.1,math.sin(a)*6.1,.5,.62,.62,0xf0c07a) end
  end,{ring={6.6,6.6,0}})
  -- A strong bow that bends forward at its ends, with red cloth at the grip and two tails of horse hair.
  Arms.weapon('herd_bow','bow',12,{2.6,-8.4,2.6,8.4},function(p)
    local s=p.s
    local wood,horn,red,hair=0x7a4a2a,0xe8d4a4,0xb03a2c,0x2c2028
    p.bar(2.2,-2.1,2.2,2.1,1.35,1.35,red) p.both(2.2,2.1,3.6,5,1.3,1.1,wood) p.both(3.6,5,1.4,8.6,1.1,.75,wood) p.both(1.4,8.6,3.4,11,.75,.3,horn)
    for k=-1,1,2 do p.ball(s,3.5,0,k*4.8,1.25,0xc8803c) p.bar(1.3,k*8.8,-1.6,k*7.2,.75,.3,hair) p.bar(-1.6,k*7.2,-2.2,k*5.6,.5,.1,red) end
  end,{deep=2,string=9})
end

-- The three guests of the garden: a trader with a heavy bag, a knight in plate and a thief who already runs. Stone keeps the last moment.
function Z.cast(add,C)
  local Stone=require 'stone'
  local function with(o,q) local r={} for k,v in pairs(o) do r[k]=v end for k,v in pairs(q) do r[k]=v end return r end
  add('garden_trader','human',with(C.merchant.o,{armorc=0x3f5a86,overc=0xe8c25a,helmc=0x7a2f3a,hair=0x9a8a7a,beard=0xb0a494,mantle='shortcape',mantlec=0x7a2f3a,mantlef=0xe8c25a,wide=1.18}))
  add('garden_knight','human',with(C.knight.o,{skin=0xf0c8a0,woman=true,hair=0xc8743c,style='braids',helm='circlet',helmc=0xe8c25a,cloak=0x8a2f44,shield=0x8a2f44,wide=.98}))
  add('garden_thief','human',{skin=0xc88a60,woman=true,hair=0x231c20,style='tied',armor='tunic',armorc=0x3a4a42,legs=0x33303c,shins='trousers',shinsc=0x33303c,feet='highboots',feetc=0x2c2420,over='waistsash',overc=0xa86a34,helm='bandana',helmc=0x8a3a2c,mantle='shortcape',mantlec=0x2f3c38,wide=.92})
  Stone.look(add,'stone_trader',C.garden_trader,{act='flinch',u=.2}) Stone.look(add,'stone_knight',C.garden_knight,{act='heavy',u=.34}) Stone.look(add,'stone_thief',C.garden_thief,{act='flinch',u=.5})
  local tiger=C.winged_tiger
  local gear={saddle=0x4a2a22,cloth=0x274a5a,trim=0xe8c060}
  add('winged_tiger_saddled',tiger.model,with(tiger.o,gear),tiger.w,tiger.h)
  C.mounts.winged_tiger=with(tiger.o,with(gear,{ridden=true}))
end
function Z.motion() end
return Z
