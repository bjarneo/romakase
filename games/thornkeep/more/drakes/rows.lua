-- The rows of the dragons: the creatures with their blows, the scales, the armour, the spear, the bow, the mounts and the page of the book.
--
-- Each dragon has four places around it, and each place has its own danger. The breath and the claws are in front, the wings are at
-- both sides, and the tail is behind. At 60 and at 30 percent of its health it takes off, circles twice and burns a line or falls on a
-- mark. After each landing its head hangs low, and each blow does more then. more/drakes/fight.lua has the rules, and the fields of a
-- deed are in blows.lua.
local R={}
local pi=math.pi
R.OPEN=1.5                 -- The factor for a blow at a dragon that rests after a landing.
-- The kinds of this pack and the older ones, from the smallest to the largest. The book and the tests read this list.
R.kinds={'marsh_wyvern','drake','frost_drake','bog_drake','squall_drake','dragon','ember_fang','white_elder','eldorm'}
R.small={marsh_wyvern=true,drake=true,frost_drake=true,bog_drake=true,squall_drake=true}

-- Blows --------------------------------------------------------------------------------------------------
-- The four places of a drake. o holds the values that differ.
local function tail(o) o.id,o.act,o.form,o.turn=o.id or 'tail','sweep',o.form or 'cone',pi o.r,o.half=o.r or 3.4,o.half or .85
  o.time,o.rest,o.wait,o.far,o.dmg,o.push=o.time or 1.2,o.rest or .9,o.wait or 5,o.far or 3.4,o.dmg or 1.9,o.push or 1.6 o.throw=true return o end
local function wings(o) o.id,o.act,o.form,o.turn,o.n='wings','wing','cone',pi/2,2 o.r,o.half=o.r or 3.2,o.half or .6
  o.time,o.rest,o.wait,o.far,o.dmg,o.push=o.time or 1.1,o.rest or .7,o.wait or 6,o.far or 3.2,o.dmg or 1,o.push or 2.4 o.throw=true return o end
local function claw(o) o.id,o.act,o.form,o.from='claw',o.act or 'claw','circle','ahead' o.r=o.r or 1.6
  o.time,o.rest,o.wait,o.far,o.dmg,o.push=o.time or 1.25,o.rest or .9,o.wait or 5,o.far or 3,o.dmg or 2,o.push or .8 return o end
-- The two flights. A burning line comes at 60 percent, and a fall on a mark comes at 30 percent.
local function line(o) o.id,o.act,o.form,o.fly,o.laps,o.after=o.id or 'fireline','breath','line',o.fly or 44,2,'pant'
  o.r,o.half,o.wide,o.pace,o.strafe,o.aloft=o.r or 11,o.half or .8,o.wide or 3.8,o.pace or 8.6,o.strafe or 13,8
  o.time,o.rest,o.wait,o.far,o.dmg,o.mouth=o.time or 1.3,2,o.wait or 16,o.far or 12,o.dmg or 2.2,o.mouth or {1.6,6} return o end
local function fall(o) o.id,o.act,o.form,o.from,o.track,o.fly,o.laps,o.after=o.id or 'stoop','dive','circle','target',true,o.fly or 44,o.laps or 2,'pant'
  o.r,o.wide,o.pace,o.aloft=o.r or 2.4,o.wide or 3.8,o.pace or 8.6,8
  o.time,o.rest,o.wait,o.far,o.dmg,o.push,o.throw=o.time or 1.6,2,o.wait or 14,o.far or 12,o.dmg or 2.4,o.push or 1.6,true return o end

function R.creatures(X,kit)
  local C,mob=X.creatures,kit.mob
  local fight=require 'more.drakes.fight'
  local words={[2]='It takes off. Arrows and spells reach it in the air.',[3]='Its shadow grows. Leave the mark.'}
  local function phases(a,b) return {.6,.3,words={[2]=a or words[2],[3]=b or words[3]}} end

  -- The Drake and the Frost Drake of the first version.
  C.drake.deeds={{id='breath',act='breath',mouth={1.6,6},form='cone',r=5.5,half=.42,kind='fire',time=1.3,rest=1,wait=7,near=1.3,far=6,dmg=2.4,sound='breath'},
    tail{},wings{},claw{},line{phase=2,opens=2,kind='fire'},fall{phase=3,opens=3}}
  C.frost_drake.deeds={{id='breath',act='breath',mouth={1.6,6},form='cone',r=5.5,half=.42,kind='frost',time=1.3,rest=1,wait=7,near=1.3,far=6,dmg=2.3,sound='breath'},
    tail{},wings{},claw{},{id='rime',act='stomp',form='ring',r=3.8,r0=1.5,kind='frost',time=1.1,rest=.7,wait=11,far=4,dmg=1.5},
    line{phase=2,opens=2,kind='frost'},fall{phase=3,opens=3,kind='frost'}}

  local body={size=4,body=.45,voice='drake',xp=88,gear=.32,gifts=1}
  local function with(o) for k,v in pairs(body) do if o[k]==nil then o[k]=v end end return o end
  -- Its breath stays as a cloud. The cloud is the danger, so the hero turns the drake away from the ground that he needs.
  mob('bog_drake','Bog Drake',210,15,27,13,3.1,1.45,2,8,95,'foe',with{poison=3,pitch=.86,xp=86,drops={{'bog_scale',2,5},{'meat',3,5},{'emerald',1,1,.12}},deeds={
    {id='breath',act='breath',mouth={1.6,6},form='cone',r=5.2,half=.46,kind='venom',time=1.35,rest=1.1,wait=7,near=1.2,far=5.6,dmg=1.5,hit={poison=5},sound='breath',land=fight.cloud},
    tail{r=3.6,dmg=2.2},wings{},claw{},line{phase=2,opens=2,kind='venom',dmg=1.6,hit={poison=5},land=fight.trail},fall{phase=3,opens=3,kind='venom',land=fight.splash}}})
  -- Its breath is lightning along a line. A step to the side is enough, and a step back never is.
  mob('squall_drake','Squall Drake',260,16,29,12,3.7,1.3,2,9,110,'foe',with{shock=true,tame=92,pitch=1.18,xp=100,drops={{'squall_scale',2,5},{'meat',3,5},{'sapphire',1,1,.15}},deeds={
    {id='breath',act='breath',mouth={1.6,6},form='line',r=8.5,half=.6,kind='storm',time=1.15,rest=1,wait=6,near=1.3,far=8.5,dmg=2.2,sound='breath',land=fight.arc},
    tail{},wings{push=3},claw{},{id='call',act='roar',form='circle',from='target',n=5,spread=2.7,each=.18,r=1.25,kind='storm',time=1.05,rest=.9,wait=12,near=1.5,far=9,dmg=1.5},
    line{phase=2,opens=2,kind='storm',strafe=16,half=.7},fall{phase=3,opens=3,kind='storm'}}})
  -- Two legs, and poison in the tail. It takes off at any time, and at 30 percent it falls twice.
  mob('marsh_wyvern','Marsh Wyvern',170,13,24,8,3.8,1.25,2,9,70,'foe',with{poison=2,pitch=1.3,xp=72,gear=.24,gifts=false,drops={{'bog_scale',1,3},{'horn',1,2,.5},{'meat',2,4}},deeds={
    {id='sting',act='sweep',form='line',turn=pi,r=3.7,half=.75,kind='venom',time=1,rest=.8,wait=4,far=3.7,dmg=1.8,hit={poison=6}},
    wings{r=3,dmg=.9},claw{act='heavy',r=1.5,time=1.15},
    {id='spit',act='breath',mouth={1.5,6},form='circle',from='target',r=1.5,kind='venom',cast='bolt_venom',time=1.1,rest=.6,wait=7,near=2.5,far=8,dmg=1.2,hit={poison=4}},
    fall{id='drop',laps=1,wait=11,near=2,r=2.1,time=1.45,dmg=2.2},fall{phase=2,opens=2,r=2.1,time=1.45},
    fall{id='stoop_2',phase=3,opens=3,r=2.1,time=1.45},fall{id='drop_2',phase=3,opens=3,laps=1,r=2.1,time=1.45,kind='venom',land=fight.splash}}})
  C.marsh_wyvern.look='wyvern'
  for _,id in ipairs{'drake','frost_drake','bog_drake','squall_drake','marsh_wyvern'} do C[id].phases=phases() end
  C.marsh_wyvern.phases.words[3]='It takes off again. It falls two times now.'

  -- Old Hraun and the dragons of Sunder Isle.
  local d=C.dragon
  d.phases={.6,.3,looks={[3]='dragon_hot'},words={[2]='Old Hraun spreads his wings. No blade reaches him in the air.',[3]='The fire in the chest of Old Hraun burns white.'}}
  local rows={}
  for _,q in ipairs(d.deeds) do
    if q.id=='stoop' then q.laps,q.wide,q.pace,q.aloft=2,4.4,10,8
    elseif q.id=='rain' then
      rows[#rows+1]=line{phase=3,opens=3,kind='fire',r=12,half=1.1,fly=50,wide=4.4,pace=10,strafe=14,dmg=2.2,time=1.5,mouth={2.1,9}}
    elseif q.id=='firefall' then q.opens=nil q.wait=20 end
    rows[#rows+1]=q
  end
  d.deeds=rows

  -- Ember Fang has a body of his own now: curled horns, a fire along the back and the wings of a dragon.
  C.ember_fang.phases={.6,.3,words={[2]='Ember Fang opens its wings. Its fire runs along the floor.',[3]='Ember Fang goes up to the roof. Look at the mark below you.'}}
  C.ember_fang.deeds={{id='breath',act='breath',mouth={2.1,9},form='cone',r=8.5,half=.42,kind='fire',time=1.8,rest=1.3,wait=6,near=2,far=9.5,dmg=2.8,sound='breath'},
    tail{r=4.2,half=1,time=1.35,far=4.2,dmg=2.3,push=2},wings{r=4,time=1.2,far=4,dmg=1.2,push=2.6},claw{act='heavy',r=2.1,time=1.45,rest=1,far=4,dmg=2.8,push=1.4},
    line{phase=2,opens=2,kind='fire',r=11,half=1,wide=4,pace=9.5,strafe=14,dmg=2.4,time=1.45,mouth={2.1,9}},
    {id='rain',act='roar',phase=2,form='circle',n=7,spread=3.3,each=.16,r=1.5,kind='fire',time=1.1,rest=1,wait=13,near=1,far=10,dmg=1.9,sound='growl'},
    fall{phase=3,opens=3,kind='fire',r=3.1,time=1.85,wide=4,pace=9.5,dmg=2.9,push=2},
    {id='call',act='raise',call='imp',time=.9,rest=.6,wait=16,far=12,words={'Rise!','To me!','Burn them!'},sound='growl'}}

  -- The White Elder. Her breath leaves ice on the ground, and a hero slides on it. Fire takes the ice away.
  mob('white_elder','Vetra',1150,70,116,18,3.5,1.5,2.5,11,560,'foe',{size=5,body=.8,cold=9,voice='dragon',pitch=1.14,gear=1,gifts=3,xp=430,look='white_wyrm',
    drops={{'frost_scale',8,14},{'elder_horn',1,1},{'dragon_tooth',1,1,.5},{'sapphire',1,3}},boss={days=3,title='The White Elder of Frostmark',lair=true},
    phases={.6,.3,words={[2]='Vetra goes up into the white sky. No blade reaches her there.',[3]='The snow around Vetra stands still in the air.'}},deeds={
    {id='breath',act='breath',mouth={2.1,10},form='cone',r=7.6,half=.42,kind='frost',time=1.65,rest=1.3,wait=7,near=2,far=8.6,dmg=1.7,hit={slow=2.6},sound='breath',land=fight.freeze},
    tail{r=4.3,half=1,time=1.4,far=4.3,dmg=1.7,push=2.2},wings{r=4,time=1.2,far=4,dmg=1.2,push=3},claw{act='heavy',r=2.1,time=1.45,rest=1,far=4,dmg=2,push=1.4},
    line{phase=2,opens=2,kind='frost',r=12,half=1,wide=4.4,pace=10,strafe=14,dmg=1.7,time=1.45,mouth={2.1,10},fly=50,land=fight.glaze},
    fall{phase=3,opens=3,kind='frost',r=3.1,time=1.85,wide=4.4,pace=10,dmg=1.85,push=2,fly=50,land=fight.ring},
    {id='blizzard',act='roar',phase=2,form='circle',n=7,spread=3.4,each=.2,r=1.5,kind='frost',time=1.2,rest=1,wait=12,near=1,far=10,dmg=1.6}}})
  -- Eldorm, the great dragon of the Ash Wall. A blow at his scales does little, and his head is low only after a landing.
  mob('eldorm','Eldorm',1900,61,99,24,3.4,1.5,2.7,12,1100,'foe',{size=6,body=.95,fire=12,voice='dragon',pitch=.8,gear=1,gifts=4,xp=900,look='great_dragon',tall=86,tune='drakes_fight',
    drops={{'scale',14,20},{'elder_horn',1,2},{'dragon_tooth',2,3},{'ruby',2,4}},boss={days=5,title='The Night over the Ash Wall',lair=true},
    phases={.6,.3,words={[2]='Eldorm opens his wings, and the day goes out.',[3]='The ground below Eldorm cracks. Fire looks out of it.'}},deeds={
    {id='breath',act='breath',till=2,mouth={2.7,13},form='cone',r=9.4,half=.4,kind='fire',time=1.9,rest=1.4,wait=7,near=2.2,far=9.6,dmg=2.6,sound='breath'},
    tail{r=5,half=1,time=1.55,rest=1,far=5,dmg=2.1,push=2.6},wings{r=4.8,time=1.4,far=4.8,dmg=1.2,push=3.2},claw{act='heavy',r=2.4,time=1.6,rest=1,far=4.6,dmg=2.6,push=1.8},
    {id='crash',act='leap',till=1,form='circle',from='target',track=true,r=3.4,kind='slam',leap=96,time=2.05,rest=1.5,wait=13,near=1.8,far=10,dmg=2.6,push=2.4,throw=true},
    line{phase=2,opens=2,kind='fire',r=12,half=1.2,wide=4.8,pace=11,strafe=15,dmg=2.3,time=1.6,mouth={2.7,13},fly=56,land=fight.burn},
    line{id='nightline',phase=2,opens=2,kind='fire',r=12,half=1.2,wide=4.8,pace=11,strafe=15,dmg=2.3,time=1.6,mouth={2.7,13},fly=56,land=fight.burn},
    {id='inferno',act='breath',phase=3,mouth={2.7,13},form='cone',r=10,half=.6,kind='fire',time=2.2,rest=1.6,wait=8,near=2.2,far=10,dmg=2.8,sound='breath'},
    fall{phase=3,opens=3,kind='fire',r=3.6,time=2.1,wide=4.8,pace=11,dmg=3,push=2.4,fly=56,land=fight.quake},
    {id='cracks',act='stomp',phase=3,opens=3,form='ring',r=6,r0=2.7,kind='fire',time=1.6,rest=1,wait=11,far=6,dmg=1.8,push=1}}})
  for _,id in ipairs(R.kinds) do
    local c=C[id]
    c.dragon,c.skyward=true,true
    c.update,c.harm=fight.update,fight.harm
  end
  for _,id in ipairs{'bog_drake','marsh_wyvern'} do C[id].sheds={'slime',0x6c8a34} end
  C.drake.places,C.frost_drake.places,C.squall_drake.places=3,3,3
end

-- Items -----------------------------------------------------------------------------------------------------
-- The scales of a kind give the colour of the armour and the harm that it holds back. The first row is the old Drakescale.
R.sets={
  {id='drakescale',name='Drakescale',scale='scale',proof='fireproof',c=0xc8382e,e=0xf08a3a,shield=0xb03028,glow={255,150,60},show='fire',
    line='The fire of a dragon slides off the scales.',from='The scales of the red drakes. A smith makes it.'},
  {id='frostscale',name='Frostscale',scale='frost_scale',proof='frostproof',c=0x78b2e2,e=0xeefaff,shield=0x5c98d0,glow={150,220,255},show='frost',
    line='The cold stops at the scales.',from='The scales of a Frost Drake. A smith makes it.'},
  {id='bogscale',name='Bogscale',scale='bog_scale',proof='venomproof',c=0x5f8234,e=0xd0b468,shield=0x4c6c2a,glow={170,220,70},show='venom',
    line='Poison finds no way in.',from='The scales of a Bog Drake. A smith makes it.'},
  {id='squallscale',name='Squallscale',scale='squall_scale',proof='stormproof',c=0x4c5268,e=0xffe27a,shield=0x3a4056,glow={170,200,255},show='storm',
    line='Lightning runs along the scales and into the ground.',from='The scales of a Squall Drake. A smith makes it.'}}
function R.items(X,kit)
  local add,armour,weapon,supply,make,I=kit.add,kit.armour,kit.weapon,kit.supply,kit.make,X.items
  local data=require('atlas').data
  R.waits={}
  -- An item without a picture of its own shows an older one until the art script has run.
  local function icon(id,other) if data:find('@i_'..id..' ',1,true) then return id end R.waits[#R.waits+1]=id return other end
  R.icon=icon
  I.scale.text='A red scale of a drake. It stays warm in the snow. A smith makes armour from it.'
  supply('frost_scale','Frost Scale',icon('frost_scale','scale_drake'),70,.4,{kind='good',text='A pale scale. Breath freezes on it. A smith makes armour from it.'})
  supply('bog_scale','Bog Scale',icon('bog_scale','scale_drake'),60,.4,{kind='good',text='A green scale with moss at its edge. A smith makes armour from it.'})
  local q=I.squall_scale
  q.kind,q.value,q.weight,q.key='good',80,.4,nil
  q.text='A blue scale as large as a hand. It hums before the rain. A smith makes armour from it.'
  supply('dragon_tooth','Dragon Tooth',icon('dragon_tooth','horn'),420,1.2,{kind='good',text='As long as a forearm. The best smith of a town asks you to put it down slowly.'})
  supply('elder_horn','Elder Horn',icon('elder_horn','horn'),520,2,{kind='good',text='The horn of a dragon that was old before the towns. It does not break, and it bends.'})
  -- The gold of a lair pays, and the cup is heavy.
  supply('dragon_cup','Cup of the Hoard',icon('dragon_cup','gold'),260,1.5,{kind='good',text='Gold, with the print of a claw in it.'})

  -- Properties.
  X.powers.venomproof,X.proofs.venom='part','venomproof'
  X.powers.stormproof,X.proofs.shock='part','stormproof'
  X.traits[#X.traits+1]={'venomproof','Poison hurts you %d%% less','a8e04a'}
  X.traits[#X.traits+1]={'stormproof','Lightning hurts you %d%% less','a8c8ff'}
  for i,s in ipairs(R.sets) do
    if i==1 then I.drakescale.fireproof,I.drakehelm.fireproof=20,12
    else
      armour(s.id,s.name..' Coat',icon(s.id..'_coat','scale'),'body',980,29,12,{might=40,form=s.id,[s.proof]=20})
      armour(s.id..'_helm',s.name..' Helm',icon(s.id..'_helm','dragonhelm'),'head',430,8,5,{might=35,form=s.id,[s.proof]=12})
      armour(s.id..'_shield',s.name..' Shield',icon(s.id..'_shield','drake_shield'),'shield',690,8,8,{block=.28,might=35,shape=s.id..'_shield',[s.proof]=35})
      make(s.id,1,'forge','smithing',88,{{s.scale,14},{'silver',4}})
      make(s.id..'_helm',1,'forge','smithing',82,{{s.scale,6},{'silver',2}})
      make(s.id..'_shield',1,'forge','smithing',86,{{s.scale,8},{'silver',4}})
    end
    -- Chests and creatures give the old Drakescale, and only a smith makes the other scales.
    local own=i==1 and {'drakescale','drakehelm','drake_shield'} or {s.id,s.id..'_helm',s.id..'_shield'}
    s.pieces=own
    X.sets[#X.sets+1]={id='drakes_'..s.id,name=s.name,pieces=own,[2]={[s.proof]=10},[3]={[s.proof]=25,guard=i>1 and 4 or nil},glow=s.glow,show=s.show,finds=i==1 or nil,full='All 3 pieces of '..s.name..'. '..s.line,source=s.from}
  end
  -- The best spear and the best bow. A smith of the first rank makes them from a tooth and a horn.
  weapon('first_tooth','First Tooth',icon('first_tooth','spear'),2900,31,46,1.24,2.75,'spears',{style='spear',shape='first_tooth',hands=2,w=7,might=52,brace=true,pierce=true,bleed=3,named=true,fixed={dmg=12,crit=8,might=6},
    text='The tooth of a great dragon on a shaft of black ash wood. It goes through the scales of its own kind.'})
  weapon('elder_bow','Elder Bow',icon('elder_bow','wyrm_bow'),2900,25,36,1.3,11.5,'archery',{style='bow',shape='elder_bow',hands=2,w=5,might=42,ammo=true,ranged=true,flight=25,through=1,named=true,fixed={crit=10,grace=6,dmg=10},
    text='Two halves of one horn. The string hums before the arrow leaves.'})
  make('first_tooth',1,'forge','smithing',94,{{'dragon_tooth',2},{'ember',8},{'board',6},{'hide',3}})
  make('elder_bow',1,'bench','carpentry',94,{{'elder_horn',2},{'silk',8},{'scale',4},{'silver',4}})
end

-- Mounts ------------------------------------------------------------------------------------------------------
function R.mounts(X)
  local C=X.creatures
  local fly=require('more.wings').fly
  local ride=require 'more.drakes.riders'
  local function mount(id,name,o) o.id,o.name,o.speed,o.air,o.step=id,name,1.6,true,'step_claw' X.mounts[#X.mounts+1]=o C[id].ride=#X.mounts end
  mount('drake','Drake',{fly=fly{claws=1.1,strike=ride.breath,kind='fire',power=2.6},gift='It breathes fire, and its glow lights the night.',from='Fight a Drake until it kneels. You can try with Taming 70.'})
  mount('frost_drake','Frost Drake',{fly=fly{claws=1.1,strike=ride.breath,kind='frost',power=2.4},steady=true,ice=9,gift='It breathes frost, and it crosses water on its own ice.',from='Fight a Frost Drake until it kneels. They live in the Rime Vault. You can try with Taming 74.'})
  mount('squall_drake','Squall Drake',{fly=fly{claws=1,strike=ride.breath,kind='storm',power=2.5,storm=1.35},gift='It breathes lightning, and a storm makes it faster.',from='Call it with the copper wire of the high rock in Copper Pass. Then fight until it kneels. You can try with Taming 78.'})
end
return R
