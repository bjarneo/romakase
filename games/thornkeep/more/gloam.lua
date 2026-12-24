-- The daemons of the deep: the Balewing, Grimbrand, the creatures of the gloom, the Rime Fiend and the Cinder Hound.
-- This file holds their rows, the torch and the finds. The rules are in four modules:
--   light.lua   How bright a place is, the torch in the hand, and lamps that go out and burn again.
--   shades.lua  The Gloam Daemon, the Gloamling, the Gloam Seer, the Rime Fiend and the Cinder Hound.
--   bale.lua    The Balewing and Grimbrand.
--   tide.lua    The Gloam Tide: a night in which a crack opens in the ground.
-- The figures come from the pack daemons. Without that pack, the creatures wear the looks of older ones.
local P={}
local pi,min=math.pi,math.min

-- Things ------------------------------------------------------------------------
-- Each lamp and each fire has a cold form. The field out names it, and the field lit of the cold form names the burning one.
-- like draws the picture of the other thing. With coals, the hero can light it without a flame.
function P.defs(D,kit)
  local thing,solid=kit.thing,kit.solid
  thing('lamp_out',solid{like='lamp',lit='lamp',use='kindle'})
  thing('brazier_out',solid{like='brazier',lit='brazier',use='kindle',coals=true})
  thing('candles_out',{like='candles',lit='candles',use='kindle'})
  thing('campfire_out',solid{like='campfire',lit='campfire',use='kindle',coals=true})
  for _,name in ipairs{'lamp','brazier','candles','campfire'} do D.things[name].out=name..'_out' end
end

-- Rows --------------------------------------------------------------------------
-- The light of the fire daemons, and the weak glow of the others.
local bale,grim,rime,hound={255,128,48,112,fire=true},{255,120,44,104,fire=true},{110,190,255,52},{255,116,44,34,fire=true}
-- The first deeds of a Balewing give way to faster ones below half of its health. opens is the phase that begins with this deed.
local function early(m) return (m.phase or 1)<3 end
local function late(name) return function(m,t,row) require('bale')[name](m,t,row) end end
P.rows={
  balewing={
    {id='cut',act='sweep',form='cone',r=3.7,half=.95,cut=2,time=1.3,rest=.75,wait=5,far=3.6,dmg=2,push=1.2,throw=true,sound='deep_swing',can=early},
    {id='brand',act='heavy',form='line',r=5.5,half=.6,kind='fire',time=1.15,rest=1,wait=6,far=5.2,dmg=2.2,push=.8,can=early},
    {id='chain',act='throw',form='line',r=7.5,half=.55,kind='fire',time=1.2,rest=.85,wait=9,near=2.8,far=7.5,share=1.5,dmg=.6,push=0,hit={pull=6.4},shape=false,sound='deep_chain',land=late 'pulled'},
    {id='gale',act='wing',opens=2,form='cone',kind='wind',r=4.4,half=.95,time=1.4,rest=.55,wait=9,far=3.4,share=.7,dmg=.35,push=3.2,throw=true,sound='deep_gale',land=late 'wind'},
    {id='stomp',act='stomp',form='circle',r=2.7,kind='fire',time=1.15,rest=1,wait=7,far=2.6,dmg=1.7,push=1.2,throw=true,can=early},
    {id='fury',act='sweep',opens=4,form='cone',r=3.6,half=.75,kind='fire',cut=2,below=.5,time=1.15,rest=.35,wait=4,far=3.6,share=1.5,dmg=1.7,push=.4,shape=false,sound='deep_swing',land=late 'fury'},
    {id='rift',act='heavy',opens=3,form='line',r=6.5,half=.6,kind='fire',below=.5,time=1,rest=.6,wait=5,far=6,share=1.3,dmg=2,push=.4,land=late 'rift'}
  },
  grimbrand={
    {id='cleave',act='sweep',form='cone',r=4,half=1,kind='fire',cut=2,time=1.35,rest=.85,wait=5,far=3.8,dmg=1.9,push=1.4,throw=true,shape=false,sound='deep_swing'},
    {id='brand',act='heavy',opens=3,form='line',r=7,half=.7,kind='fire',time=1.15,rest=1.1,wait=6,near=1.2,far=7,dmg=2.2,push=.8,land=late 'brand'},
    {id='chain',act='throw',form='line',r=8,half=.6,kind='fire',time=1.2,rest=.85,wait=9,near=3,far=8,share=1.3,dmg=.6,push=0,hit={pull=7},shape=false,sound='deep_chain',land=late 'pulled'},
    {id='spokes',act='stomp',opens=2,form='line',r=7.5,half=.5,kind='fire',time=1.45,rest=1.7,wait=13,near=1.6,far=7,below=.7,share=1.6,dmg=1.8,push=1,throw=true,sound='growl',start=function(m,t,d,row) require('bale').spokes(m,t,d,row) end}
  },
  gloam_daemon={
    {id='reach',act='reach',form='line',r=4.4,half=.45,kind='shadow',time=.95,rest=.7,wait=5,near=1.3,far=4.4,dmg=1.6,hit={slow=1.2},sound='gloom_reach'},
    {id='rend',act='heavy',form='cone',r=2.7,half=.85,cut=3,time=1.1,rest=.75,wait=5,far=2.5,dmg=2.2,push=.5,shape=false},
    {id='hush',act='roar',form='ring',r=3.8,r0=1.3,kind='shadow',time=1.15,rest=.8,wait=11,far=3.6,share=.7,dmg=1.5,sound='growl'}
  },
  gloamling={
    {id='leap',act='leap',form='circle',from='target',track=true,r=.9,kind='shadow',leap=20,time=.95,rest=.55,wait=5,near=1.5,far=3.6,dmg=1.6,push=.3,hit={slow=.6}}
  },
  gloam_seer={
    {id='snuff',act='snuff',form='circle',r=5,kind='shadow',time=1.7,rest=1,wait=15,far=6,share=2,dmg=.5,hit={slow=0},sound='gloom_call',land=function(m,t,row) require('shades').snuffed(m,t,row) end},
    {id='call',act='raise',call='gloamling',n=2,crowd=2,most=3,time=1,rest=.5,wait=13,far=9,share=1.4},
    {id='fan',act='cast',bolts={sprite='bolt_gloam',n=3,spread=.3,dmg=.7,hit={slow=.8}},time=.7,rest=.5,wait=5,near=2.2,far=8.5},
    {id='well',act='cast',form='circle',from='target',r=1.6,kind='shadow',time=1.05,rest=.5,wait=7,near=1.5,far=8,dmg=1.5}
  },
  rime_fiend={
    {id='slam',act='stomp',form='circle',r=2.7,kind='frost',time=1.3,rest=1.2,wait=6,far=2.7,dmg=2,push=1.2,throw=true},
    {id='club',act='sweep',form='cone',r=3.1,half=1,cut=1,time=1.4,rest=.8,wait=5,far=2.9,dmg=2.1,push=1.4,throw=true},
    {id='breath',act='breath',mouth={.8,34},form='cone',r=5.5,half=.42,kind='frost',time=1.45,rest=1,wait=8,near=1.6,far=6,dmg=2.1,sound='breath'},
    {id='spikes',act='heavy',form='circle',n=5,step=1.5,ahead=1.7,each=.13,r=1,kind='frost',time=1.1,rest=1.1,wait=7,near=2,far=8,dmg=1.8}
  },
  cinder_hound={
    {id='pounce',act='pounce',form='circle',from='target',track=true,r=1,kind='fire',leap=16,time=1,rest=.55,wait=5,near=1.6,far=4,dmg=1.5,push=.4,hit={ignite=3}},
    {id='breath',act='breath',mouth={.9,9},form='cone',r=2.7,half=.5,kind='fire',time=1.05,rest=.45,wait=8,far=2.4,share=.7,dmg=1.2,hit={ignite=3}}
  }
}
-- The older creatures with wings use them.
P.wings={
  daemon={
    {id='gale',act='wing',form='cone',kind='wind',r=3.8,half=.9,time=1.35,rest=.5,wait=9,far=3,share=.6,dmg=.5,push=2.8,throw=true,sound='deep_gale',land=late 'wind'},
    {id='plunge',act='dive',form='circle',from='target',track=true,r=2.2,kind='fire',leap=70,time=1.55,rest=1.1,wait=11,near=2.5,far=8,dmg=2.2,push=1.3,throw=true,sound='growl'}
  },
  imp={{id='dart',act='dive',form='line',r=5,half=.4,kind='fire',charge=12,time=.85,rest=.5,wait=8,near=1.8,far=5,share=.8,dmg=1.5}},
  gargoyle={{id='gust',act='wing',form='cone',kind='wind',r=3,half=.85,time=1.15,rest=.5,wait=9,far=2.6,share=.6,dmg=.6,push=2,sound='deep_gale',land=late 'wind'}},
  harpy={{id='gale',act='wing',form='cone',kind='wind',r=3,half=.8,time=1.1,rest=.4,wait=9,far=2.8,share=.6,dmg=.7,push=1.6,sound='deep_gale',land=late 'wind'}}
}
-- What each creature says in the town, before a player meets it.
local rumours={
  'A general store sells torches for 8 gold. The deep is less polite to people without one.',
  'A Gloam Daemon steps out of the dark behind you. It cannot step into the light.',
  'Creatures of the gloom feel each blow more when they stand in the light.',
  'Frost cools the fire of a Balewing. A good blow of frost brings it out of the air.',
  'When the chain of a Balewing lets go of you, run at once. It strikes the ground next.',
  'When the night sky turns violet, look for the crack. A closed crack leaves a chest.',
  'A cold brazier still has coals. Blow on them. A lamp needs a real flame.',
  'A Gloam Seer eats light. Leave its circle, or your torch goes out.',
  'The bite of a Cinder Hound burns. Roll on the ground, and do it fast.',
  'Carry a torch to a Rime Fiend. The cold does not like the flame.',
  'Grimbrand keeps the Ember Stair now. He drinks the fire of his own braziers. Light them again.',
  'Silver bites daemons as well as it bites the dead.'
}
local talk={
  guard={'We light each lamp before dusk. Since the gloam came, nobody forgets.','A violet sky? Then I stay at my post, and you stay behind me.','A torch in the left hand is worth two shields down there.'},
  mage={'Light is not magic. That is why the gloam cannot unlearn it.','A Gloam Daemon in the light is slow to heal and quick to hurt.','A seer drinks the light of a lamp. Step out of its circle.','Bring me a horn of a Balewing. I pay with advice.','Frost and fire hate each other. Use that on a Balewing.'},
  folk={'My lamp went out last night. All by itself. I sleep with a torch now.','The sky was violet over the hills. The dog hid below the bed. So did I.'},
  adventurer={'Torch, sword, silver. In that order.','I saw a Balewing once. It saw me too. I run very well.','Lure them below a lamp. Then strike.'}
}
P.rumours,P.talk=rumours,talk

function P.data(X,kit)
  local add,weapon,make,mob,supply=kit.add,kit.weapon,kit.make,kit.mob,kit.supply
  -- The names of the lights in X.lights: the Lantern spell, a burning blade and a cold one. The scene has the same numbers.
  X.lights={lantern={255,226,170,118},flame={255,104,32,58,fire=true},mist={70,150,255,54}}
  -- The torch takes the hand of the shield. burns tells that it goes out, and light is its lamp.
  -- A store adds a tenth to the value, so a torch costs 8 gold.
  add('torch','Torch','torch','tool',7,.5,{slot='shield',stack=true,burns=true,light={255,188,106,126,fire=true},text='Lights the way for 4 minutes. It fills the hand of the shield. Its flame lights cold lamps and braziers.'})
  local goods=X.shops.goods.sell
  goods[#goods+1]='torch'
  -- Finds. The smith and the mage buy them.
  local function find(id,name,value,w,text) supply(id,name,id,value,w,{kind='good',text=text}) end
  find('gloam_shard','Gloam Shard',55,.2,'Glass that swallows light. It hums.')
  find('bale_horn','Bale Horn',320,2,'The horn of a Balewing. It is still warm.')
  find('rime_heart','Rime Heart',150,1,'It beats once in a minute.')
  -- Rings and charms with fixed marks. A trait of the charm changes a rule of the deep.
  local function jewel(id,name,slot,value,fixed,o)
    o=o or {}
    o.slot,o.fixed=slot,fixed
    add(id,name,id,'jewel',value,.1,o)
  end
  jewel('gloam_ring','Gloamglass Ring','ring',420,{crit=9,wit=6,mana=16},{text='It shows a face, and it is not yours.'})
  jewel('gloam_charm','Lantern Shard','charm',560,{power=15,mana=20},{darksight=true,text='A small light sits in it. It looks back at you.'})
  jewel('bale_ring','Balefire Ring','ring',760,{might=7,crit=9,hp=15},{text='Do not wear it below a glove.'})
  jewel('bale_charm','Horn Charm','charm',880,{hp=26,might=6},{heatproof=true,text='The deep takes you for one of its own.'})
  jewel('rime_ring','Rime Ring','ring',560,{ward=5,hp=20},{text='It never gets warm.'})
  jewel('rime_charm','Heart of Rime','charm',640,{ward=6,regen=3},{coldproof=true,text='Winter owes you a favour.'})
  make('gloam_ring',1,'forge','smithing',62,{{'gloam_shard',4},{'silver',2}})
  make('gloam_charm',1,'forge','smithing',70,{{'gloam_shard',6},{'silver',2},{'silk',2}})
  make('bale_ring',1,'forge','smithing',76,{{'bale_horn',1},{'ember',3}})
  make('bale_charm',1,'forge','smithing',82,{{'bale_horn',1},{'silver',3},{'gloam_shard',3}})
  make('rime_ring',1,'forge','smithing',66,{{'rime_heart',1},{'silver',3}})
  make('rime_charm',1,'forge','smithing',72,{{'rime_heart',1},{'silver',2},{'silk',2}})
  for _,q in ipairs{{'light','Gives light','ffc060'},{'darksight','Shows creatures of the gloom','c89aff'},{'heatproof','The heat of a daemon does not hurt','ffa040'},{'coldproof','Cold does not slow you','9fdcff'}} do X.traits[#X.traits+1]=q end
  -- The sword of Grimbrand. It lights the way as a torch does.
  weapon('balebrand','Balebrand','balebrand',2500,24,35,1.12,2.05,'blades',{style='sword',w=7,might=54,named=true,fixed={fire=8,crit=7,might=6},light={255,150,64,108,fire=true},text='Grimbrand kept it warm for a thousand years. It lights the way.'})

  -- Creatures: health, damage, armour, speed, time, reach, sight, gold.
  mob('balewing','Balewing',1210,65,111,16,3.4,1.5,2.5,11,460,'foe',{size=5,view=38,body=.7,heat=1.55,fire=9,daemon=true,light=bale,phases={.75,.5,.25},gear=1,gifts=2,xp=440,voice='bale',step='step_giant',tune='bale',sounds='deep',
    boss={lair=true,days=2,title='A daemon of fire and horn',away='The bale nest stays cold for %s of play.',again='A Balewing nests in Dragon\'s Cradle again.'},drops={{'bale_horn',1,1,.4},{'gloam_shard',2,4}}})
  mob('grimbrand','Grimbrand',1000,60,99,18,3.2,1.5,2.6,12,900,'foe',{size=5,view=38,body=.72,heat=1.6,fire=9,daemon=true,light=grim,phases={.66,.33},gear=1,gifts=3,xp=780,voice='bale',pitch=.86,step='step_giant',tune='bale',sounds='deep',relic='balebrand',
    boss={lair=true,days=3,title='Keeper of the Ember Stair',away='No fire burns in his hall for %s of play.',again='Grimbrand sits by his fires again.'},drops={{'bale_horn',1,1},{'gloam_shard',3,6},{'ruby',1,2}}})
  mob('gloam_daemon','Gloam Daemon',260,18,30,8,3.4,1.25,1.9,9,150,'foe',{size=3,gloam=true,daemon=true,dry=true,sheds='gloom',gear=.4,xp=110,voice='gloam',sounds='gloom',drops={{'gloam_shard',1,2,.7}}})
  mob('gloamling','Gloamling',44,6,12,1,4.3,.95,1.35,8,6,'foe',{size=1,gloam=true,daemon=true,dry=true,sheds='gloom',xp=16,voice='gloamling',drops={{'gloam_shard',1,1,.12}}})
  mob('gloam_seer','Gloam Seer',190,13,22,5,2.9,1.7,6.5,9,120,'foe',{shot='bolt_gloam',gloam=true,daemon=true,dry=true,sheds='gloom',gear=.4,xp=95,voice='seer',sounds='gloom',drops={{'gloam_shard',1,3},{'moonbell',3,6}}})
  mob('rime_fiend','Rime Fiend',320,20,34,15,2.9,1.5,2.1,8,170,'foe',{size=4,cold=8,daemon=true,light=rime,gear=.4,xp=120,voice='bale',pitch=1.18,step='step_giant',sounds='deep',drops={{'rime_heart',1,1,.45},{'frost_ore',2,5}}})
  mob('cinder_hound','Cinder Hound',70,8,15,3,4.9,.95,1.5,8,0,'foe',{fire=2,ignite=3,daemon=true,light=hound,xp=30,voice='hound',drops={{'hide',2,3},{'emberbloom',1,2,.4},{'horn',1,1,.2}}})
  for id,rows in pairs(P.rows) do X.creatures[id].deeds=rows end
  for id,rows in pairs(P.wings) do local l=X.creatures[id].deeds for _,row in ipairs(rows) do l[#l+1]=row end end
  for _,id in ipairs{'daemon','imp'} do X.creatures[id].daemon=true end
  -- Folk and the dead carry torches too.
  for _,id in ipairs{'bandit','skeleton'} do local l=X.creatures[id].drops l[#l+1]={'torch',1,1,.12} end
  for _,s in ipairs(rumours) do X.rumours[#X.rumours+1]=s end
  for role,l in pairs(talk) do X.talk[role]=X.talk[role] or {} for _,s in ipairs(l) do X.talk[role][#X.talk[role]+1]=s end end
  -- The Book of Deeds shows this page when the game has the book.
  X.book=X.book or {}
  local rows={}
  local function deed(id,name,text,have,look,icon) rows[#rows+1]={id=id,name=name,text=text,look=look,icon=icon,have=have} end
  local function killed(id) return function(h) return (h.flags['gloam_kill_'..id] or 0)>0 end end
  deed('hound','Cinder Hound','It leaps, and its bite burns. Roll to put the fire out.',killed 'cinder_hound','cinder_hound')
  deed('gloamling','Gloamling','They come in fours and run from strong light.',killed 'gloamling','gloamling')
  deed('daemon','Gloam Daemon','It steps from dark to dark. In the light, each blow hurts it more.',killed 'gloam_daemon','gloam_daemon')
  deed('seer','Gloam Seer','It eats the light of lamps and torches. Leave its circle.',killed 'gloam_seer','gloam_seer')
  deed('rime','Rime Fiend','Its cold slows you. A flame keeps the cold away.',killed 'rime_fiend','rime_fiend')
  deed('balewing','Balewing','Fire, a chain and two wings. Frost cools it and brings it down.',killed 'balewing','balewing')
  deed('grimbrand','Grimbrand','He drinks the fire of his hall. Light the braziers again.',killed 'grimbrand','grimbrand')
  deed('tide','Gloam Tide','Close a crack: end its last wave.',function(h) return (h.flags.gloam_tides or 0)>0 end,nil,'i_gloam_shard')
  deed('lamps','Lamplighter','Light 12 cold lamps and braziers.',function(h) return (h.flags.gloam_lit or 0)>=12 end,nil,'i_torch')
  X.book[#X.book+1]={id='daemons',name='Daemons',rows=rows}
end

-- Looks ---------------------------------------------------------------------------
-- The pack daemons brings the figures. Without it, each creature wears the look of an older one.
local stands={balewing='daemon',grimbrand='daemon',rime_fiend='ice_golem',gloam_daemon='wraith',gloam_seer='lich',gloamling='imp',cinder_hound='wolf'}
P.stands=stands
local function figures() for _,n in ipairs(require('more').names) do if n=='daemons' then return true end end return false end
-- The torch and the sword of Grimbrand. arms.lua moves the flame of the torch.
function P.models()
  local A=require 'arms'
  A.shield('torch',0x8a5a34,function(q)
    local s,limb,egg=q.s,q.limb,q.egg
    limb(s,0,0,-6,0,0,6,.8,1.05,q.p) limb(s,0,0,-1.8,0,0,1.8,1.2,1.2,0x4a2c20)
    -- Cloth and pitch, held by two rings of iron.
    limb(s,0,0,6,0,0,9,1.55,2.15,0x54382c) egg(s,0,0,6.2,2,2,.55,0x8a94a8) egg(s,0,0,8.6,2.45,2.45,.55,0x8a94a8)
  end,{torch=10,hold={5,8.8,21.5}})
  A.weapon('balebrand','sword',20.5,{4,0,17,0},function(q)
    local s,black,bone=q.s,0x3c2a34,0xf1e6c8
    -- A black blade that gets wider to its shoulders, and the fire in its middle.
    q.leaf(.9,{2.4,1.5,13.2,2.7,20.5},black)
    q.rod(3.2,15.5,.62,.4,0xffe08a,true)
    for k=-1,1,2 do q.tri(s,{12,0,k*2.4},{14.4,0,k*2.3},{10.6,0,k*4.6},black,.4) end
    -- Two horns are the guard.
    q.both(1.8,0,2,3.2,1.25,1,q.d) q.both(2,3.2,5.2,5.6,1,.12,bone)
    q.ball(s,1.8,.9,0,1.25,0xff5a2a,true)
    q.grip(-4.4,1,.85,0x4a1a20) q.egg(s,-5,0,0,1.1,1.5,1.5,q.d)
  end,{flame=true,stuff=0xff8a2a,streak=0xff8420})
end
function P.cast(add,C)
  if figures() then return end
  for name,like in pairs(stands) do if not C[name] then local q=C[like] add(name,q.model,q.o,q.w,q.h) end end
end

-- Rules ---------------------------------------------------------------------------
-- What an older body does when it does not know a movement of the new figures.
local others={wing={'wing','sweep','roar'},dive={'dive','leap','heavy'},throw={'throw','reach','heavy'},stomp={'stomp','heavy'},snuff={'snuff','raise','roar'},reach={'reach','heavy'},raise={'raise','howl','roar'},
  cast={'cast','heavy'},takeoff={'takeoff','raise','leap'},land={'land','stomp','leap'},breath={'breath','heavy','roar'},sweep={'sweep','heavy'},cower={'cower','flinch'},pounce={'pounce','leap'},kneel={'kneel','flinch'},fade={'fade','flinch'},rise={'rise','fade','roar'}}
local function knows(id)
  local q=require('cast')[id]
  local model=q and require('models')[q.model]
  local set={}
  for _,name in ipairs(model and model.acts or {}) do set[name]=true end
  return set,model and model.acts
end
-- Return the movement that a creature uses for act.
local best={}
function P.act(id,act)
  local t=best[id]
  if not t then t={set=knows(require('data').creatures[id].look)} best[id]=t end
  if t[act]==nil then
    t[act]=act
    for _,name in ipairs(others[act] or {}) do if t.set[name] then t[act]=name break end end
  end
  return t[act]
end
function P.game(G,kit)
  local X=require 'data'
  for _,list in ipairs{P.rows,P.wings} do for id,rows in pairs(list) do for _,row in ipairs(rows) do row.act=P.act(id,row.act) if row.act=='breath' and not row.mouth then row.act='heavy' end end end end
  -- The flags of the hero count the daemons for the Book of Deeds.
  G.on('kill',function(m,_,mine)
    if not mine or not m.def.daemon then return end
    local id='gloam_kill_'..m.def.id
    G.hero.flags[id]=(G.hero.flags[id] or 0)+1
  end)
  G.glints.bolt_gloam={170,110,255,52}
  local parts={require 'light',require 'shades',require 'bale',require 'tide'}
  for _,q in ipairs(parts) do q.game(G,kit) end
  -- The rules test has no renderer.
  for i=1,4 do G.on('scene',function(scene,draw) if package.loaded.render then parts[i].scene(scene,draw) end end,.1) end
  local function near() G.near 'flame' end
  G.on('new',near) G.on('load',near)
end
function P.deeds(M,kit) require('light').deeds(M,kit) end
-- Sounds --------------------------------------------------------------------------
-- Signs below the health: the torch that burns down, the gloom of a seer and the fire on the body. The compass and the map show the crack of a tide.
function P.ui(U)
  local G,L,X=require 'game',require 'light',require 'data'
  local signs=U.signs
  signs[#signs+1]={icon='i_torch_sign',c='ffb046',of=function(h)
    local it=h.gear.shield
    if it and X.items[it.id].burns then return min(1,(it.burn or L.BURN)/L.BURN),it.out end
  end}
  signs[#signs+1]={icon='i_gloom',c='c89aff',of=function(h) if (h.gloom or 0)>0 then return min(.99,h.gloom/6) end end}
  signs[#signs+1]={icon='i_burning',c='ff8a3a',of=function(h) if (h.burnT or 0)>0 then return min(.99,h.burnT/3) end end}
  local goals=U.goals
  function U.goals()
    local l,q=goals(),G.tide
    if q then l[#l+1]={x=q.x,y=q.y,name='The crack',c='c89aff'} end
    return l
  end
end
-- Two scenes for the speed test: the fight in the deep, and the last wave of a Gloam Tide. The Balewing starts in the third part of its fight,
-- with a flight and with fire that stays.
function P.trial(T)
  T.scene('deep','a Balewing, 4 Gloamlings and 4 Cinder Hounds in a cave',function()
    T.cave('The Ember Stair',3) T.alone()
    T.creatures('balewing',1,{phase=3}) T.creatures('gloamling',4) T.creatures('cinder_hound',4)
    return T.fight()
  end)
  T.scene('tide','the last wave of a Gloam Tide at the Ash Wall in a storm',function()
    local G=require 'game'
    -- The first pack of hounds on the land stands on open ground of the Ash Wall.
    for _,s in ipairs(require('world').places.spawns) do if s.k=='cinder_hound' and s.y<require('defs').LAND then T.go(s.x,s.y) break end end
    T.alone() T.hour(23) T.weather 'storm'
    local h=G.hero
    local x,y=G.place(h.x-2.5,h.y-2.5,1)
    local q=assert(G.openTide(false,x,y))
    q.s,q.t,q.wave='fight',0,3
    local o={tide=q}
    T.creatures('balewing',1,{phase=3,tide=q}) T.creatures('gloam_seer',1,o) T.creatures('gloam_daemon',2,o) T.creatures('gloamling',4,o)
    return T.fight()
  end)
end
function P.voices(_,families) for id,f in pairs(require 'cries') do families[id]=f end end
-- The music of a great daemon: a low scale with a half tone over its root, and horns.
function P.music(themes)
  themes.bale={like='boss',fight=true,key='B phr',bpm=150,
    I={chords='Bm | C'},
    A={chords='Bm | C | Bm | Am | Bm | G | C | Bm',
      tune='B,3C D2F2 | E3D C2G,2 | F3G F2D2 | E4 C2A,2 | D3E F2B2 | B3A G2D2 | c3B G2E2 | F6z2',
      second='f4 b4 | g4 e4 | d4 f4 | c4 e4 | b4 f4 | d4 g4 | e4 c4 | d6z2'},
    B={chords='G | D | Em | Bm | G | Am | C | Bm',
      tune='G3A B2G2 | F3E D2A,2 | G3F E2G2 | F6z2 | B3A G2D2 | c3B A2E2 | G3E C2E2 | D6z2',
      second='b4 d4 | a4 f4 | b4 g4 | d6z2 | d4 b4 | e4 c4 | e4 g4 | f6z2'}}
end
return P
