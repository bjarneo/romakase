-- The armoury: armour for the hands, the legs and the feet, better plate and helms, and five sets. It also holds the armour of a steed and two deep ores.
-- game.lua holds the rules of the properties, and X.traits holds their texts. hero.worn holds the sum of the properties of all worn gear,
-- and hero.sets counts the worn pieces of each set, such as hero.sets.rime==4. The armour of a steed is the item hero.gear.steed.
-- The field form names the shape that plates.lua draws for a piece.
local A={}
-- Id, name, slot, form, value, armour, weight, properties, station, skill, difficulty and parts. The best three small pieces give 8 armour.
local pieces={
  {'gauntlets','Gauntlets','hands','iron',58,1.5,3,{metal=true,plural=true},'forge','smithing',24,{{'metal',5},{'hide',1}}},
  {'greaves','Greaves','legs','iron',96,2.1,5,{metal=true,plural=true},'forge','smithing',32,{{'metal',8},{'hide',1}}},
  {'warboots','War Boots','feet','iron',76,1.7,4,{metal=true,plural=true},'forge','smithing',28,{{'metal',6},{'hide',2}}},
  {'visored_helm','Visored Helm','head','visored',196,5.5,5,{metal=true,arrowproof=25},'forge','smithing',50,{{'metal',11}}},
  {'winged_helm','Winged Helm','head','winged',214,4.5,3,{metal=true,breath=25},'forge','smithing',54,{{'metal',8},{'feather',20}}},
  {'horned_helm','Horned Helm','head','horned',238,5,5,{metal=true,fury=12},'forge','smithing',60,{{'metal',10},{'horn',2}}},
  {'fluted_plate','Fluted Plate','body','fluted',780,27,18,{metal=true,slow=.04},'forge','smithing',82,{{'metal',32},{'hide',4}}},
  -- The steed wears it. The armour is the damage in percent that does not reach the beast.
  {'barding','Barding','steed','steel',640,30,24,{metal=true,seat=50,text='It fits each beast that carries you.'},'forge','smithing',62,{{'metal',24},{'hide',6}}}
}
-- A set has four pieces: the plate, the helm, the gauntlets and the greaves. Each row of parts holds the armour, the weight, the value,
-- the difficulty and the materials. The numbers 2 and 4 hold what that many worn pieces give.
-- full is the line for the full set, and source is its line in the Book of Deeds. glow is the colour of the sparks when a step begins.
-- show is the kind of the mark that rises around the hero with the last piece. It hurts nobody.
-- tint colours the older picture that stands for a piece until the atlas has its own.
local PLATE,HELM,HANDS,LEGS='plate','helm','gauntlets','greaves'
local sets={
  {id='warden',name='Warden',named=true,[2]={guard=2},[4]={guard=5},glow={255,226,140},tint={255,220,142},show='holy',
    full='All 4 pieces of the Warden. No wall of Rowanmere stands better.',source='The Warden gives a piece for each seal from the second to the fifth.',
    parts={[PLATE]={37,12,1500,fixed={hp=20,regen=1}},[HELM]={9.5,4,700,fixed={hp=10}},[HANDS]={2.3,2,420,fixed={might=3}},[LEGS]={3.2,3,480,fixed={grace=3}}}},
  {id='dusk',name='Dusk',station='forge',skill='smithing',[2]={dim=15},[4]={dim=40,dusk=1},glow={176,110,255},tint={146,112,216},show='shadow',
    full='All 4 pieces of Dusk. The night takes your side.',source='A smith forges it from the shards that gloam creatures leave.',
    parts={[PLATE]={24,7,1150,80,{{'gloam_shard',5},{'silver',8},{'hide',4}}},[HELM]={7.5,2,540,72,{{'gloam_shard',3},{'silver',3}}},
      [HANDS]={1.7,1,360,66,{{'gloam_shard',2},{'silver',2}}},[LEGS]={2.4,2,420,68,{{'gloam_shard',2},{'silver',3}}}}},
  {id='bale',name='Bale',station='forge',skill='smithing',[2]={fireproof=15},[4]={fireproof=40,burn=3},glow={255,120,40},tint={255,112,84},show='fire',
    full='All 4 pieces of Bale. Who strikes you burns.',source='A smith forges it from ember and the horns of balewings.',
    parts={[PLATE]={28,15,1900,86,{{'bale_horn',2},{'ember',14}},slow=.04},[HELM]={8.6,5,860,80,{{'bale_horn',1},{'ember',5}}},
      [HANDS]={2.1,3,620,74,{{'bale_horn',1},{'ember',3}}},[LEGS]={2.9,5,700,76,{{'bale_horn',1},{'ember',4}}}}},
  {id='rime',name='Rime',station='forge',skill='smithing',[2]={frostproof=15},[4]={frostproof=40,chill=1},glow={150,226,255},tint={158,222,255},show='frost',
    full='All 4 pieces of Rime. Who strikes you slows down.',source='A smith forges it from frost and the hearts of rime fiends.',
    parts={[PLATE]={28,13,1900,86,{{'rime_heart',2},{'frost',14}},slow=.03},[HELM]={8.6,4,860,80,{{'rime_heart',1},{'frost',5}}},
      [HANDS]={2.1,3,620,74,{{'rime_heart',1},{'frost',3}}},[LEGS]={2.9,4,700,76,{{'rime_heart',1},{'frost',4}}}}},
  {id='bone',name='Bone',station='bench',skill='carpentry',[2]={veil=20},[4]={veil=50,breath=15},glow={150,255,166},tint={240,234,214},show='slam',
    full='All 4 pieces of Bone. The dead take you for one of them.',source='A workbench, bone dust, horns and a trophy skull make it.',
    parts={[PLATE]={20,4,420,62,{{'bonedust',20},{'horn',4},{'hide',4}}},[HELM]={5.6,1.5,190,56,{{'trophy',1},{'bonedust',6}},name='Bone Mask'},
      [HANDS]={1.3,.8,110,44,{{'bonedust',8},{'horn',1}}},[LEGS]={1.9,1.2,140,48,{{'bonedust',10},{'horn',2}}}}}
}
A.pieces,A.sets=pieces,sets
local slotOf={[PLATE]='body',[HELM]='head',[HANDS]='hands',[LEGS]='legs'}
local kinds={HELM,PLATE,HANDS,LEGS}
local titles={[PLATE]='Plate',[HELM]='Helm',[HANDS]='Gauntlets',[LEGS]='Greaves'}
-- A piece without its own icon in the atlas shows an older one. The rules test names these pieces.
local standins={hands='buckler',legs='chain',feet='hide',head='great',body='plate',steed='leather'}
A.waits={}
local function icon(id,other)
  if require('atlas').data:find('@i_'..id..' ',1,true) then return id end
  A.waits[#A.waits+1]=id
  return other
end

-- Two ores of the deep caves. The packs of those caves place the rocks.
function A.defs(D,kit)
  kit.thing('nightiron_rock',kit.solid{use='mine',ore='nightiron_ore',glint=true,light={118,84,255,30}})
  kit.thing('skysilver_rock',kit.solid{use='mine',ore='skysilver_ore',glint=true,light={150,255,228,40}})
end
-- hue, fit and streak are the colours of a weapon: the metal, the guard and the streak behind the blade. The forge shows a rare metal when the hero has held it.
local metals={
  {id='nightiron',name='Nightiron',dmg=1.36,ar=1.2,value=3.6,skill=76,keen=25,rare=true,tint={176,156,235},hue=0x6a5a9c,fit=0xc9b6ff,streak=0x9a78ff,
    ore={'Nightiron Ore',38,70,'A dark ore of the deep caves. It drinks the light.'},ingot={82,74,'Its edge cuts a quarter of the armour away.'}},
  {id='skysilver',name='Skysilver',dmg=1.34,ar=1.18,value=4.2,skill=84,haste=6,light=true,rare=true,tint={206,255,240},hue=0xc4f6ea,fit=0x3f9fb8,streak=0x8affe0,
    ore={'Skysilver Ore',50,80,'A bright ore of the deepest caves. It hums when you hold it.'},ingot={108,82,'Light as a feather: fast blades, and plate that does not slow you.'}}
}
A.metals=metals

function A.data(X,kit)
  X.slots[#X.slots+1]={id='steed',name='Steed',side=2,apart=true,like='barding',text='Your steed takes %d%% less damage',shown=function(h)
    for _,p in ipairs(h.pets) do if X.creatures[p.mob].ride then return true end end
    return h.mount or h.steeds and next(h.steeds) and true
  end}
  for id,how in pairs{frostproof='part',arrowproof='part',breath='sum',fury='sum',burn='sum',chill='sum',dim='part',dusk='sum',veil='part'} do X.powers[id]=how end
  X.proofs.cold,X.proofs.arrow='frostproof','arrowproof'
  for _,t in ipairs{
    {'arrowproof','Arrows hurt you %d%% less'},{'breath','Stamina returns %d%% faster'},{'fury','Below half health you hit %d%% harder'},
    {'frostproof','Cold hurts you %d%% less'},{'burn','Attackers burn: %d a second'},{'chill','Attackers become slow'},
    {'dim','Darkness hides you %d%% better'},{'dusk','A blow in the dark heals %d, from hiding 10'},{'veil','The dead see you %d%% later'},
    {'seat','The rider falls %d%% less often'}
  } do X.traits[#X.traits+1]=t end
  -- The materials come from the daemons of the pack gloam. Without that pack, they are rows without a source.
  for _,r in ipairs{
    {'gloam_shard','Gloam Shard','gem_blue',60,.1,'A splinter of a gloam creature. It is colder than the night.'},
    {'bale_horn','Bale Horn','horn',240,1,'The horn of a balewing. It still burns inside.'},
    {'rime_heart','Rime Heart','pearl',210,.6,'The heart of a rime fiend. No fire melts it.'}
  } do if not X.items[r[1]] then kit.supply(r[1],r[2],icon(r[1],r[3]),r[4],r[5],{kind='good',text=r[6]}) end end
  for _,m in ipairs(metals) do
    X.metals[#X.metals+1]=m m.n=#X.metals X.metal[m.id]=m
    local o,q=m.ore,m.ingot
    kit.supply(m.id..'_ore',o[1],icon(m.id..'_ore',m.light and 'silver_ore' or 'iron_ore'),o[2],1,{kind='good',mining=o[3],text=o[4]})
    kit.supply(m.id,m.name..' Ingot',icon(m.id,m.light and 'silver' or 'iron'),q[1],.5,{kind='good',text=q[3]})
    kit.make(m.id,1,'forge','mining',q[2],{{m.id..'_ore',2}},{rare=m.id})
  end
  for _,r in ipairs(pieces) do
    local o=r[8]
    o.form=r[4]
    kit.armour(r[1],r[2],icon(r[1],standins[r[3]]),r[3],r[5],r[6],r[7],o)
    kit.make(r[1],1,r[9],r[10],r[11],r[12])
  end
  for _,q in ipairs(sets) do
    q.pieces={}
    for _,kind in ipairs(kinds) do
      local r=q.parts[kind]
      local id=q.id..'_'..kind
      local picture=icon(id,standins[slotOf[kind]])
      q.pieces[#q.pieces+1]=id
      kit.armour(id,r.name or q.name..' '..titles[kind],picture,slotOf[kind],r[3],r[1],r[2],
        {form=q.id,slow=r.slow,named=q.named,fixed=r.fixed,plural=(kind==HANDS or kind==LEGS) or nil,tint=picture~=id and q.tint or nil})
      if r[5] then kit.make(id,1,q.station,q.skill,r[4],r[5]) end
    end
    X.sets[#X.sets+1]=q
  end
  local function add(l,...) for _,v in ipairs{...} do l[#l+1]=v end end
  -- The smith sells the plain pieces each day and shows the helms with his other new goods.
  local smith=X.shops.smith
  smith.more=smith.more or {}
  add(smith.sell,'gauntlets','greaves','warboots') add(smith.more,'visored_helm','winged_helm','horned_helm')
  add(X.shops.stable.sell,'barding') add(X.shops.stable.buy,'barding','grain','cabbage')
  -- The Warden gives her own armour away, one piece for each seal.
  add(X.gifts,
    {seals=2,id='warden_gauntlets',text={'You carry two seals. Hold out your hands.','These gauntlets are mine. I wore them when the hall still had a king.','There are 3 more pieces. Each new seal earns you one.'}},
    {seals=3,id='warden_greaves',text={'Three seals. You walk far for this town, so take my greaves.','They carried me up the stairs of Thornkeep. They also carried me down again, and much faster.'}},
    {seals=4,id='warden_helm',text={'Four seals. Here is my helm.','The dent on the left comes from a door, not from a foe. Do not tell the guards.'}},
    {seals=5,id='warden_plate',text={'Five seals. This is the last piece, and the best one.','The whole armour knows its parts. Wear all 4 pieces, and few blows find you.','I am too old for that door. You are not.'}})
  add(X.talk.adventurer,'Cover your hands, your legs and your feet. An orc aims low.','Two pieces of one set help a little. Four pieces change a fight.','I wear a horned helm. I fight best when I am losing.')
  add(X.talk.guard,'A visor stops arrows. It also stops breakfast.','An armoured horse keeps its rider. Ask at the stable.')
  add(X.talk.noble,'Winged helms are in fashion again. They still do not fly.')
  add(X.talk.crier,'Gauntlets, greaves and boots at the forge! Your knees will thank you!')
  add(X.talk.folk,'I saw the Warden without her gauntlets. She said that better hands have them now.')
  add(X.rumours,'The Warden gives her own armour away, one piece for each seal after the first.',
    'Smiths beat the shards of gloam creatures into black plate. At night nobody sees its owner.',
    'The horn of a balewing burns in the forge for days. Armour made from it burns the hand that strikes it.',
    'No fire melts a rime heart. A patient smith makes pale plate from it, and each attacker slows down.',
    'Bone plate weighs less than a wet cloak. The dead take its owner for one of them.',
    'A horse in armour keeps its rider when a giant strikes.')
  X.book=X.book or {}
  local rows={}
  for _,q in ipairs(sets) do rows[#rows+1]={id=q.id,name=q.name..' Plate',icon=X.items[q.id..'_plate'].icon,text=q.source,have=function(h) return h.flags['armoury_'..q.id] and true or false end} end
  X.book[#X.book+1]={id='armour',name='Armour',rows=rows}
end

function A.game(G)
  local X,World=require 'data',require 'world'
  -- One great foe gives one of these, so a failure at the forge does not waste it.
  X.items.bale_horn.safe,X.items.rime_heart.safe=true,true
  local max,min,floor,rnd=math.max,math.min,math.floor,math.random
  -- The finds of each tier.
  for tier,l in pairs{
    [2]={'gauntlets','warboots'},[3]={'gauntlets','greaves','warboots','visored_helm'},[4]={'greaves','warboots','visored_helm','winged_helm','horned_helm'},
    [5]={'gauntlets','greaves','warboots','winged_helm','horned_helm','fluted_plate'},[6]={'greaves','horned_helm','fluted_plate'}
  } do for _,id in ipairs(l) do G.pools[tier][#G.pools[tier]+1]=id end end

  -- What a foe gets for a blow on the hero with its body. An arrow and magic do not count, and a long mark reaches at most 4 tiles.
  -- Fire stays on the foe for 3 seconds, and a new blow starts the time again. m.scorch is the damage in a second, and m.scorchT is the time.
  -- Cold makes it slow for a second, and then it has 5 seconds without cold.
  local TIME,PAUSE,NEAR=3,5,4
  local flame,rime,pale={up=46,life=.55,fall=-12},{up=26,life=.6,fall=40},{150,212,255}
  G.on('hit',function(m,_,o)
    local w=G.hero.worn
    if not (w.burn or w.chill) or not m.def or m.dead or o.arrow or o.magic or G.gap(m,G.hero)>NEAR then return end
    if w.burn and not m.def.fire then
      if not m.scorch then m.scorchN=0 G.sound('singe',m) end
      m.scorch,m.scorchT=w.burn,TIME
    end
    if w.chill and not m.def.cold and G.time>=(m.numbT or 0) then
      m.slow,m.numbT=max(m.slow or 0,w.chill),G.time+w.chill+PAUSE
      m.tint=pale
      G.word(m,'Slow','8beafd') G.burst(m.x,m.y,m.z+(m.lift or 0)+14,10,170,230,255,1.3,rime) G.sound('numb',m)
    end
  end)
  local heat={}
  local function burn(m,dt)
    local old=m.scorchN
    m.scorchT,m.scorchN=m.scorchT-dt,old+dt
    if floor(old*9)~=floor(m.scorchN*9) then G.burst(m.x,m.y,m.z+(m.lift or 0)+10+rnd()*((m.tall or 0)+22),1,255,120+rnd(90),40,.5,flame) end
    if floor(old)~=floor(m.scorchN) then
      heat.pure,heat.magic,heat.quiet,heat.soft,heat.fire=true,true,true,true,m.scorch
      local n=G.hurt(m,0,G.hero,heat)
      if n>=.5 then G.float(m,floor(n+.5),'ffa040') end
    end
    if m.scorchT<=0 then m.scorch,m.scorchT,m.scorchN=nil,nil,nil end
  end
  G.on('update',function(dt)
    for i=1,#G.mobs do
      local m=G.mobs[i]
      if m and m.scorch and not m.dead then burn(m,dt) end
      if m and m.tint==pale and m.slow<=0 then m.tint=nil end
    end
  end)
  -- Three flames stand on a body that burns. One of them is behind it.
  local flames
  local glow={255,132,46,44,fire=true}
  G.on('scene',function(scene,draw)
    for i=1,#G.mobs do
      local m=G.mobs[i]
      -- A closed building hides its people, and their flames too.
      local b=m.scorch and World.build[World.at(m.x,m.y)]
      if b and (b==0 or b==scene.inside) and not m.dead and draw.visible(m) then
        if not flames then flames={} local ids=require('render').sprites for k=0,7 do flames[k]=ids['flame_'..k] end end
        local high=(m.tall or 0)+20
        local size=min(1,m.scorchN*7+.2)*min(1,m.scorchT*2.5)*(.7+high*.013)
        for k=1,3 do
          local e=draw.temp()
          local side=(k==1 and -1 or k==3 and .85 or .3)*(.1+high*.003)
          e.x,e.y,e.z=m.x+side,m.y-side,m.z
          e.lift,e.sprite,e.scale=(m.lift or 0)+(k==1 and .1 or k==3 and .42 or .98)*high,flames[floor(G.time*12+k*3)%8],size*(k==1 and 1 or .82)
          e.depth2=m.x+m.y+(k==2 and -.05 or .05)
          draw.push(e)
        end
        draw.lamp(m.x,m.y,m.z+(m.lift or 0)+high*.5,glow)
      end
    end
  end)

  -- Dusk: a blow in the dark heals a little, and a blow from hiding heals more in each light. One swing heals once.
  local HIDING=10
  local at,given=-1,0
  local shade={up=30,life=.6,fall=20}
  G.on('strike',function(_,done,o)
    local h=G.hero
    if not h.worn.dusk or done<=0 or h.hp>=h.max then return end
    if at~=G.time then at,given=G.time,0 end
    local n=(o.hidden and HIDING or G.dark() and h.worn.dusk or 0)-given
    if n<=0 then return end
    given=given+n
    h.hp=min(h.max,h.hp+n)
    if o.hidden then G.word(h,'+'..n,'d1a4ff') end
    G.burst(h.x,h.y,h.z+14,o.hidden and 12 or 4,170,110,255,1,shade)
  end)

  -- A line tells what the pieces of a set give when the hero reaches a new step.
  local worn,show={}
  local function count() worn={} for id,n in pairs(G.hero.sets) do worn[id]=n end end
  G.on('new',count) G.on('load',count)
  G.on('gear',function(slot,it)
    local h=G.hero
    if it and slot=='steed' then G.say(X.slot.steed.shown(h) and 'Your steed wears the '..X.items[it.id].name:lower()..' now.' or 'The '..X.items[it.id].name:lower()..' waits for a beast that carries you.') end
    for _,q in ipairs(X.sets) do
      local n,old=h.sets[q.id] or 0,worn[q.id] or 0
      if n>old and q[n] then
        local c=q.glow or {255,240,200}
        if n==#q.pieces then
          h.flags['armoury_'..q.id]=true
          G.say(q.full or 'You wear all '..n..' pieces of '..q.name..'.','ffda48') G.sound('set_full') G.burst(h.x,h.y,h.z+16,34,c[1],c[2],c[3],2.4)
          -- The menu stops the time, so only the last change gets its mark.
          if show and show.age<0 then G.unmark(show) end
          show=q.show and G.mark('circle',h.x,h.y,{r=1.6,time=.3,kind=q.show,source=h})
          if show then show.hit={} end
        else
          G.say(n..' pieces of '..q.name..'. '..X.traitLines(q[n])[1][1]..'.','65faff') G.sound('set_part') G.burst(h.x,h.y,h.z+14,12,c[1],c[2],c[3],1.6)
        end
      end
    end
    count()
  end)
  -- An old save can have seals without the gifts of the Warden. The pack arsenal speaks when a weapon waits too.
  local waits
  G.on('load',function() local M=require 'deeds' waits=#M.gifts()>0 and #M.owed()==0 end)
  G.on('update',function() if waits then waits=nil G.say('The Warden of Rowanmere keeps a gift for you.','ffda48') end end)
  -- The first ore of a rare metal.
  G.on('mine',function(ore)
    local id=ore:match('^(%a+)_ore$')
    local m=X.metal[id]
    if m and m.rare and not G.hero.flags['armoury_'..id] then
      G.hero.flags['armoury_'..id]=true
      G.say(m.name..'. A master of the forge can work it.','ffda48') G.sound('rank')
    end
  end)
end
-- The heaviest fight of the pack: each blow of a crowd on the armour of Bale starts 3 flames.
function A.trial(T)
  T.scene('bale','24 foes burn around a hero in the armour of Bale',function()
    T.go(238,212) T.alone() T.hour(23) T.weather 'clear'
    for _,p in ipairs(require 'data'.setOf.bale_plate.pieces) do T.wear(p) end
    T.creatures('orc',14) T.creatures('skeleton',10)
    return T.fight()
  end)
end
-- The pieces of a set close with a click and a chord. A foe burns with a hiss, and cold rings like ice.
function A.voices(specs)
  specs.set_part={{'noise',0,0,.05,.3,0,.7},{'square',980,930,.06,.06},{'sine',523,523,.2,.18,.06},{'sine',784,784,.34,.16,.15}}
  specs.set_full={{'noise',0,0,.06,.34,0,.6},{'square',760,710,.09,.08},{'noise',0,0,.05,.26,.11,.75},{'sine',392,392,.6,.16,.12},{'sine',523,523,.55,.15,.22},{'sine',659,659,.5,.14,.32},{'sine',1046,1046,.8,.12,.42}}
  specs.singe={{'noise',0,0,.34,.19,0,.36,'swell'},{'saw',150,58,.24,.07}}
  specs.numb={{'sine',2093,1568,.2,.1},{'sine',1396,1046,.26,.1,.05},{'noise',0,0,.14,.16,0,.9}}
end
return A
