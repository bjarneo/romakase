-- What the hero can do in the Long Land: words, gates, tasks, secret things, the Bellwarden, and what the people say.
-- more/southland.lua calls the functions of this file. Each field that the hero keeps in hero.flags starts with southland_.
local Q={}
local floor,min,max,abs,sqrt,sin,cos,pi=math.floor,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.pi
local rnd=math.random
local GOLD,GOOD,BAD='ffda48','9ae05a','ff6a7a'
local X                          -- The module data. Q.game sets it, because data.lua is not ready when it loads the packs.

-- Figures ---------------------------------------------------------------------------------
function Q.cast(add)
  local tan=0xd8a070
  -- The Bellwarden wears a bell over his head and swings a larger one.
  add('bell_warden','human',{skin=0x6f9488,shirt=0x2f3f44,sleeve=0x557a70,legs=0x25323a,boots=0x2a3438,chest=0x55877a,pauldron=0x6fa58f,greave=0x4a7468,bracer=0x4a7468,bell=0x6aa38e,cloak=0x22424c,belt=0xb08a3a,
    wide=1.46,arm=1.66,k=1.46,weapon='hammer',shape='knell',metal=0x7fb8a0,tip=17.5,streak=0x9ff0e0},88,92)
  add('rustler','human',{skin=tan,shirt=0x54343a,sleeve=0x8a7460,legs=0x3a3644,hair=0x2a1c1c,helm='brim',helmc=0x33272a,cloak=0x6a2a26,belt=0x2a1c14,weapon='sword',shape='scimitar',metal=0xb9c4d6})
  add('red_tolly','human',{skin=0xf0c8a0,shirt=0x8a1f22,sleeve=0x3a2a30,legs=0x2f2a34,hair=0xc8441e,beard=0xd8501e,helm='brim',helmc=0x241c20,cloak=0xb8262a,pauldron=0x5a4a44,belt=0xe0b04a,weapon='sword',shape='reaver',metal=0xd8dce4,wide=1.16,k=1.1},50,54)
end
function Q.models(M,kit)
  local Rig,Arms=kit.Rig,require 'arms'
  local limb,ball,egg,dot=Rig.limb,Rig.ball,Rig.egg,Rig.dot
  local HEAD=4
  -- The half width of the bell from its crown to its lip.
  local wide={2,3.1,3.7,4,4.2,4.4,4.7,5.2,6.1}
  local build=M.human.build
  M.human.build=function(s,o)
    build(s,o)
    if not o.bell then return end
    s.node=HEAD
    local green,gold,old=o.bell,0xd8b45a,0x3f6a60
    for i,w in ipairs(wide) do egg(s,0,0,6-(i-1)*1.16,w,w,.86,i==8 and gold or i==3 and old or green) end
    for d=-1,1,2 do limb(s,0,d*1.1,6.6,0,d*1.1,8,.6,.6,old) end limb(s,0,-1.1,8.2,0,1.1,8.2,.62,.62,gold)
    -- A slot with two cold lights.
    limb(s,3.7,-2.5,.7,3.7,2.5,.7,.95,.95,0x0c1a1c) for d=-1,1,2 do ball(s,4.5,d*1.45,.75,.62,0xb8fff4,true) end
    -- A crack, and weed that hangs from the lip.
    limb(s,4.3,1.9,-3.4,4,2.7,-.9,.3,.2,0x10201e) for i=0,3 do local a=1.9+i*1.25 limb(s,cos(a)*5.7,sin(a)*5.7,-3.4,cos(a)*5.9,sin(a)*5.9,-7-i%2*2.4,.62,.2,i%2==0 and 0x4f7a3a or 0x3a6040) end
  end
  Arms.weapon('knell','hammer',17.5,{13.4,-4.6,13.4,4.4},function(p)
    local s=p.s
    local bronze,pale,gold=0x5f9a86,0x86c4aa,0xd8b45a
    p.rod(-8,12,1,1.05,0x3f3a34) p.ring(-8.2,1.35,.8,gold) for i=0,2 do p.ring(-5+i*3.4,1.2,.4,0x6a8a80) end
    -- The bell lies across the shaft, and its mouth is the face of the hammer.
    local w={1.7,2.6,3,3.2,3.4,3.8,4.7}
    for i=1,7 do p.egg(s,13.4,0,4.4-(i-1)*1.42,w[i],w[i],.98,i==6 and gold or i%2==0 and pale or bronze) end
    p.egg(s,13.4,0,-4.7,3.7,3.7,.5,0x12201e) p.ball(s,13.4,0,-5.3,1.15,gold) p.ball(s,13.4,0,5.5,1,gold)
    p.ring(17,1,.5,gold)
  end,{fat=3.4,deep=4})
  Arms.weapon('farwhistle','bow',13,{2.6,-9,2.6,9},function(p)
    local s=p.s
    local bone,red,dark=0xf0e4c4,0xb8342c,0x4a3226
    p.bar(2.4,-1.9,2.4,1.9,1.3,1.3,dark) p.both(2.4,1.9,3.3,5.4,1.3,1.1,bone) p.both(3.3,5.4,.6,9.2,1.1,.75,bone) p.both(.6,9.2,-1.9,11.6,.75,.2,bone)
    for k=-1,1,2 do p.ball(s,3.2,0,k*4.6,1.35,red) p.ball(s,1.7,0,k*7.8,1.1,red) p.bar(.4,k*9.3,-2.6,k*7.4,.7,.12,k<0 and 0xc8924e or 0xf6ecd8) end
    p.ball(s,3.5,0,0,1.1,p.f)
  end,{deep=2,string=9.6})
end

-- Data --------------------------------------------------------------------------------------
-- The bow of Harrow Vane, the hammer of the Bellwarden, and four things to wear. Each one has a name, and there is one of each.
function Q.data(X,kit)
  local add,mob,C=kit.add,kit.mob,X.creatures
  kit.weapon('knell','Knell','knell',1750,43,64,1.8,1.95,'hafted',{style='hammer',hands=2,w=13,might=58,sunder=2,stun=.3,named=true,fixed={cold=6,mana=18,ward=5},text='The bell of a city that sank. It has one more song.'})
  kit.weapon('farwhistle','Farwhistle','farwhistle',1500,19,29,1.32,10.5,'archery',{style='bow',hands=2,ammo=true,ranged=true,might=34,flight=22,through=1,named=true,fixed={crit=9,grace=5,haste=6},text='Its arrows whistle, and they do not stop at the first hide.'})
  local function jewel(id,name,slot,value,fixed,text) add(id,name,id,'jewel',value,.1,{slot=slot,named=true,fixed=fixed,text=text}) end
  jewel('marshal_star','Star of Dustwall','charm',420,{hp=18,might=4,luck=12},'It is tin, but people know what it means.')
  jewel('last_watch','Ring of the Last Watch','ring',560,{mana=20,wit=5,regen=2},'Nessa Fenn wore it for sixty years. It is warm.')
  jewel('choirstone','Choirstone','ring',640,{power=10,mana=14,regen=2},'Hold it to your ear. It hums five notes.')
  jewel('nameday_lamp','Nameday Lamp','charm',480,{ward=5,hp=12,wit=3},'A small lamp of jade. Somebody wrote your name on it.')
  -- The Bellwarden. The sound of his bell runs outward, so the ground behind the first wave is safe.
  mob('bell_warden','The Bellwarden',1290,48,83,14,3,1.6,2.3,11,520,'foe',{title='Keeper of the Low City',size=4,dead=true,cold=3,gear=1,gifts=3,xp=430,relic='knell',boss={days=3,title='Keeper of the Low City',lair=true},light={120,226,210,58}})
  C.bell_warden.voice='toll'
  C.bell_warden.deeds={
    {id='toll',act='heavy',form='circle',r=2.1,kind='water',time=1.3,rest=1.7,wait=7,far=3.8,dmg=2.2,push=1.2,throw=true,sound='toll_call',start=function(m,t,d,row) Q.waves(m,row) end},
    {id='peal',act='sweep',form='ring',r=4.6,r0=1.7,kind='storm',time=1.45,rest=1.1,wait=8,far=4.8,dmg=2.2,push=1.2},
    {id='tide',act='stomp',form='line',r=9,half=.8,kind='water',time=1.15,rest=.9,wait=7,near=2.6,far=9,dmg=1.9,push=2,sound='growl'},
    {id='watch',act='raise',call='drowned',n=2,most=6,crowd=2,time=1.1,rest=.8,wait=17,below=.8,far=12,words={'The third watch.','Who calls the hour?','Stand to your bells.'},sound='toll_call'}}
  -- The rustlers throw ropes. A rope drags the hero to the blade, so nobody should stand in its line.
  mob('rustler','Rustler',78,8,15,4,3.7,1.15,1.6,9,24,'foe',{gear=.3,xp=27,drops={{'hide',1,3,.5},{'bread',1,2,.4}}})
  C.rustler.deeds={
    {id='rope',act='throw',form='line',r=5.5,half=.34,time=.95,rest=.5,wait=8,near=2.2,far=5.5,dmg=.4,shape=false,hit={pull=4,push=0},words={'Hup!','Come here!'}},
    {id='slash',act='heavy',form='cone',r=2,half=.7,time=.85,rest=.6,wait=6,far=2,cut=2,shape=false,dmg=2}}
  mob('red_tolly','Red Tolly',630,37,62,8,3.9,1.1,1.8,11,180,'foe',{title='Chief of the Rustlers',size=3,gear=1,gifts=1,xp=150,boss={days=3,title='Chief of the Rustlers',lair=true}})
  C.red_tolly.deeds={
    {id='rope',act='throw',form='line',r=7,half=.42,time=1,rest=.35,wait=6,near=2.4,far=7,dmg=.5,shape=false,hit={pull=6,push=0},words={'Got you!','Nobody walks out of my camp.'}},
    {id='fell',act='heavy',form='circle',from='ahead',r=1.5,time=1.2,rest=1,wait=5,far=2.4,dmg=2.3,push=.8},
    {id='wheel',act='sweep',form='cone',r=2.6,half=1.3,time=1.1,rest=.7,wait=6,far=2.4,cut=2,shape=false,dmg=1.9},
    {id='whistle',act='roar',call='rustler',n=2,most=4,crowd=2,time=.8,rest=.5,wait=18,below=.7,far=12,words={'Boys! Company!','Leave the cows! Get in here!'}}}
  X.items.hill_tea.use=function(it,h)
    local G=Q.G
    G.take('hill_tea',1)
    h.stam,h.mana=h.max and h.maxStam or h.stam,min(h.maxMana,h.mana+40)
    h.boost={stat='regen',n=4,t=300} G.recalc() G.heal(12) G.sound('drink')
    G.say('The tea is hot and bitter. Your thoughts slow down in a good way.',GOOD)
    return true
  end
  Q.words(X)
end

-- Voices -------------------------------------------------------------------------------------
function Q.voices(specs,families)
  -- The overtones of a great bell. The third is small, so a bell sounds sad.
  local bell={.5,.7,1,1,1.19,.8,1.5,.5,2,.7,2.51,.3,3,.24,4.05,.14}
  local cry={0,0,.06,1,.5,.7,1,0}
  families.toll={size=4,loud=1.15,step='step_heavy',
    call={rate=8000,len=2.4,far=40,{'knock',count=1,len=2.4,hz={131,131},fall=.6,over=bell,snap=1.2},{'throat',at=.1,len=1.1,vol=.35,hz={0,48,.5,62,1,38},mouth={0,'u',.6,'o',1,'u'},long=1.9,rough=.2,breath=.2,env=cry}},
    hurt={rate=11025,len=.5,{'knock',count=1,hz={392,392},fall=.11,over=bell,snap=3},{'throat',vol=.4,len=.3,hz={0,76,1,44},mouth={0,'o',1,'u'},long=1.9,rough=.3,env=cry}},
    blow={rate=11025,len=.8,{'air',hz={0,180,.7,720,1,300},wide=1,env={0,0,.7,1,1,0}},{'throat',vol=.6,hz={0,44,.7,82,1,50},mouth={0,'m',.6,'o',1,'u'},long=1.9,rough=.25,half=.2,env={0,0,.7,1,1,0}}},
    fall={rate=8000,len=2.4,{'knock',count=1,hz={104,104},fall=.7,over=bell,snap=2},{'knock',at=.5,len=1.6,vol=.5,rate={0,7,1,2},hz={180,420},fall=.16,over=bell,loose=.7,env={0,1,1,.2}}}}
  -- Sounds of the four regions while nothing happens. Each one is short and quiet.
  local dry={1,1,1.7,.6,2.9,.3}
  -- The game loads a family as a whole, so the sounds stand in two families.
  families.southland={loud=1,
    note={rate=16000,len=1.3,{'knock',count=1,hz={523,523},fall=.3,over={1,1,2.01,.4,2.76,.35,5.4,.12},snap=.4}},
    wrong={rate=11025,len=.7,{'knock',count=1,hz={185,185},fall=.16,over={1,1,1.06,.9,1.43,.8,2.9,.4},snap=2},{'air',vol=.5,hz={0,2400,1,500},wide=1.2,env={0,0,.03,1,1,0}}},
    cicada={rate=16000,len=1.7,loud=.32,{'air',hz={0,5200,1,5000},wide=.22,flutter={{0,34,.5,46,1,30},.9},env={0,0,.3,1,.7,1,1,0}}},
    grass={rate=8000,len=1.8,loud=.5,{'air',hz={0,900,.5,1900,1,800},wide=1.3,grit={150,.5},env={0,0,.45,1,1,0}}},
    vulture={rate=11025,len=1.1,loud=.42,{'throat',tones={1,.5,.2,0},hz={0,980,.2,1240,1,620},bright=.3,rough=.5,breath=.3,shake={6,.03},env={0,0,.1,1,.5,.6,1,0}}},
    canes={rate=11025,len=1,loud=.5,{'knock',rate={0,3,.4,9,1,2},hz={310,760},fall=.028,over=dry,snap=.6,loose=.8,env={0,.6,.4,1,1,.4}}}}
  families.longland={loud=1,
    chime={rate=11025,len=1.7,loud=.34,{'knock',rate={0,5,1,1.4},hz={1046,2093},fall=.2,over={1,1,2.7,.3},loose=.9,env={0,1,1,.4}}},
    owl={rate=8000,len=1.2,loud=.5,{'throat',tones={1,.12,0,0},hz={0,330,.2,352,.34,340,.35,0,.5,0,.55,346,.8,352,1,318},bright=.2,breath=.08,env={0,0,.1,1,.3,.6,.36,0,.5,0,.6,1,.85,.7,1,0}}},
    frog={rate=11025,len=.62,loud=.44,{'knock',rate={0,26,.4,34,1,24},hz={210,300},fall=.013,over={1,1,2.2,.6,3.4,.3},env={0,.3,.15,1,.42,.9,.48,0,.55,0,.6,1,.95,.8,1,0}}},
    heron={rate=11025,len=.55,loud=.42,{'throat',hz={0,300,.3,390,1,240},mouth={0,'a',.5,'o',1,'a'},long=.9,rough=.75,breath=.6,flutter={48,.6},env={0,0,.08,1,.7,.8,1,0}}},
    drum={rate=8000,len=2,loud=.5,{'knock',rate={0,2.6,.5,5.2,1,2.6},hz={74,98},fall=.09,over={1,1,1.6,.4,2.2,.2},snap=.3,loose=.1,env={0,.8,1,1}}},
    gull={rate=11025,len=1,loud=.36,{'throat',tones={1,.6,.3,0},hz={0,1300,.12,1760,.3,1300,.36,0,.44,0,.5,1680,.7,1240,1,1100},bright=.3,rough=.2,breath=.1,env={0,0,.08,1,.3,.5,.37,0,.44,0,.52,1,1,0}}},
    wind={rate=8000,len=2.2,loud=.4,{'air',hz={0,320,.4,620,.7,480,1,300},wide=.32,env={0,0,.4,1,.7,.7,1,0}}}}
end

-- Tasks and secret things ----------------------------------------------------------------------
-- hero.flags holds the state of each task: 1 when the hero took it, 2 when it is done, and 3 after the reward.
local G,World,M,LAND
local function flag(k) local f=G.hero.flags return f and f['southland_'..k] end
local function set(k,v) local h=G.hero h.flags=h.flags or {} h.flags['southland_'..k]=v end
Q.flag,Q.set=flag,set
-- Nobody tells the hero about these things. Each region has three of them. Q.words keeps quiet about them too, and the rules test
-- looks for a hint in each talk.
Q.secrets={
  {'bell','Bonewind Steppe','The bell of the Roofless City'},{'skull','Bonewind Steppe','The eye of the great skull'},{'cove','Bonewind Steppe','The beach without a path'},
  {'pool','Cloudstair','The bath in the clouds'},{'names','Cloudstair','The four cold lamps'},{'hut','Cloudstair','The hut in the bamboo'},
  {'tree','Lantern Mire','The tree of the lost boats'},{'wreck','Lantern Mire','The boat below the reeds'},{'flies','Lantern Mire','The green lights'},
  {'floor','Redpan','The loose stone of the square'},{'cellar','Redpan','The cellar of the old inn'},{'choir','Redpan','The five stones that sing'}}
Q.regions={'Bonewind Steppe','Cloudstair','Lantern Mire','Redpan'}
-- The four old beasts of Harrow Vane. pack is the number of others that come with one.
Q.beasts={
  {key='sal',mob='jackal',name='Long Tooth Sal',x=641,y=140,hp=190,lo=10,hi=17,pack=3,where='on the plain east of the Long Bones'},
  {key='moon',mob='moon_bear',name='Old Half Moon',x=596,y=240,hp=340,lo=16,hi=28,pack=0,where='in the woods north of the Tea House'},
  {key='hiss',mob='mire_viper',name='Mother Hiss',x=600,y=330,hp=240,lo=12,hi=20,pack=2,where='in the reeds north of Reedholm'},
  {key='fence',mob='boar',name='Fence Breaker',x=606,y=482,hp=290,lo=15,hi=25,pack=0,where='in the south of the valley'}}

local function hand(it)
  local h=G.hero
  if G.add(it) then M.got(it) G.say('You get '..G.itemName(it)..'.',GOLD) return end
  G.say('Your pack is full. It lies at your feet.',BAD)
  G.bodies[#G.bodies+1]={body=true,x=h.x+h.fx*.4,y=h.y+h.fy*.4,z=h.z,icon=X.items[it.id].icon,t=900,age=0,name=G.itemName(it),items={it},tall=-10,lift=0,small=true,raised=true,prize='southland'}
end
local function trove(x,y,name,items,show)
  local b={body=true,x=x,y=y,z=World.z(x,y),thing='chest_open',name=name,items=items,t=900,age=0,lift=0,tall=-8,prize='southland'}
  G.bodies[#G.bodies+1]=b
  G.burst(x,y,b.z+8,16,255,220,120,2)
  if show then G.open('loot',b) end
  return b
end
local function known() local n=0 for _,s in ipairs(Q.secrets) do if flag(s[1]) then n=n+1 end end return n end
Q.known=known
local function found(key)
  if flag(key) then return false end
  set(key,true)
  local n=known()
  G.hero.fame=G.hero.fame+6
  G.say('A secret of the Long Land. You know '..n..' of '..#Q.secrets..'.',GOLD) G.sound('rank')
  if n==#Q.secrets then
    G.hero.fame=G.hero.fame+60
    G.say('The Long Land hides nothing from you now. The wind leaves you a gift.',GOLD) G.sound('triumph')
    hand(G.prize(6,2))
  end
  return true
end
Q.found,Q.hand=found,hand
local function day() return floor(G.clock/G.DAY) end
-- Creatures that come out of the ground or the water beside a place.
local function rise(kind,n,x,y,r)
  local h,l=G.hero,{}
  for i=1,n do
    local a=i*2*pi/n+.6
    local u,v=G.place(x+cos(a)*r,y+sin(a)*r)
    local m=G.spawn(kind,u,v,{target=h,alert=20})
    G.burst(u,v,World.z(u,v)+8,12,150,130,96,2) l[i]=m
  end
  return l
end

-- What button A does at each secret thing. able tells if the offer shows now, and r is the reach from the middle.
-- wide is the radius of a large thing, so that a rock beside its edge does not take the button.
local acts={}
Q.acts=acts
local rung,ringT=0,-99
acts.bell={label='Ring',r=2.4,use=function(h,q)
  if G.time-ringT>14 then rung=0 end
  rung,ringT=rung+1,G.time
  G.sound('toll_call',nil,1,1.4) G.shake=max(G.shake,.3)
  G.burst(q.x+.5,q.y-.5,World.z(q.x,q.y)+30,10,210,196,150,1.6)
  if flag('bell') then G.say('The bell rings over empty streets.') return end
  if rung==1 then G.say('The bell rings. Old dust falls from it.') return end
  if rung==2 then G.say('It rings again. The fires in the bowls stand still.') return end
  rung=0
  G.say('A third time. The last watch of the city answers.',BAD)
  local x,y=q.gx+.5,q.gy+.5
  local l=rise('skeleton',4,x,y,2.6)
  G.crown(l[4],4) l[4].name='The Captain of the Watch'
  trove(x,y,'The pay of the last watch',{G.item('gold',260+rnd(80)),G.prize(4,2),G.loot(4,1),G.item('emerald',2)})
  found('bell')
end}
acts.skull={label='Look inside',r=2.2,able=function() return not flag('skull') end,use=function(h,q)
  G.say('Something shines behind the eye. Something else moves.')
  local x,y=G.place(q.x+1.8,q.y+1.2)
  G.spawn('sand_snake',x,y,{target=h,alert=20}) G.burst(x,y,World.z(x,y)+4,14,220,190,130,2)
  trove(q.x+.5,q.y+.2,'The eye of the skull',{G.item('gold',180+rnd(60)),G.item('ruby',1),G.item('emerald',1),G.loot(3,1,'ring')},true)
  found('skull')
end}
acts.pool={label='Bathe',r=5.4,wide=4.2,able=function() return flag('pool_day')~=day() end,use=function(h)
  set('pool_day',day())
  h.hp,h.mana,h.stam=h.max,h.maxMana,h.maxStam h.poison,h.poisonT,h.bleed=nil,0,nil
  h.boost={stat='regen',n=5,t=900} G.recalc()
  G.fade=1 G.sound('splash') G.sound('heal')
  G.burst(h.x,h.y,h.z+10,24,236,240,240,1.4,{up=20,life=1.6,fall=-10})
  G.say('Warm water, cold air. Your wounds close, and your hands stop shaking.',GOOD)
  found('pool')
end}
-- The lamps at the graves are cold. A hero who lights all four in one night hears the names.
local function cold(q) return World.thing[World.at(q.x,q.y)]==Q.cold end
acts.lamp={label='Light',r=2,able=function(h,q) return cold(q) end,use=function(h,q)
  if not G.night() then G.say('The lamp is cold. Nobody lights it before dark.') return end
  World.swap(q.x,q.y,'stonelamp',420)
  G.sound('mark_fire') G.burst(q.x+.5,q.y+.5,World.z(q.x,q.y)+26,14,255,200,110,1.6)
  local n=0 for _,l in ipairs(Q.lamps) do if not cold(l) then n=n+1 end end
  if n<4 then G.say(({'One lamp burns. The mist moves back one step.','Two lamps burn. Somebody whispers.','Three lamps burn. The whispers are names.'})[n]) return end
  if flag('names') then G.say('The names are quiet tonight. They know you.') return end
  G.say('All four burn. The stones say their names, one after the other. The last one is yours.',GOLD)
  G.sound('triumph') G.hero.honour=G.hero.honour+20
  hand(G.relic('nameday_lamp'))
  found('names')
end}
acts.tree={label='Hang a lantern',r=3.4,able=function() return flag('tree_day')~=day() end,use=function(h,q)
  set('tree_day',day())
  h.boost={stat='luck',n=30,t=1200} G.recalc()
  G.sound('rank') G.burst(q.x+.5,q.y-1,World.z(q.x,q.y)+50,20,255,214,130,1.8,{up=20,life=1.2,fall=20})
  G.say('Your lantern joins the others. Luck walks with you for a while.',GOOD)
  if not flag('tree') then trove(q.x+.5,q.y+1.2,'A box between the roots',{G.item('gold',200+rnd(80)),G.item('pearl',2),G.loot(5,2,'ring')},true) found('tree') end
end}
acts.wreck={label='Search the wreck',r=2.6,able=function() return not flag('wreck') end,use=function(h,q)
  G.say('Pearls, and the hands that still hold them.',BAD)
  rise('drowned',2,q.x+.5,q.y+.5,2.4)
  trove(q.x+.5,q.y+.5,'The chest of the wreck',{G.item('gold',210+rnd(90)),G.item('pearl',3),G.loot(4,1)},true)
  found('wreck')
end}
local function noon() local t=G.hour() return t>=11 and t<13.5 end
acts.floor={label='Lift the stone',r=1.7,able=function() return not flag('floor') and noon() end,use=function(h,q)
  G.say('The light at noon shows a gap between two stones. The hollow below it is dry.')
  trove(q.x+.5,q.y+.5,'The hollow below the square',{G.item('gold',150+rnd(50)),G.item('sapphire',2),G.prize(3,1)},true)
  found('floor')
end}
acts.scarecrow={label='Search',r=1.9,able=function() return not flag('key') end,use=function(h,q)
  set('key',true) G.sound('coin')
  G.say('A key of iron lies in the pocket of the coat. No scarecrow needs a key.',GOLD)
end}
acts.cellar={label='Open',r=1.8,able=function() return not flag('cellar') end,use=function(h,q)
  if not flag('key') then G.say('An iron lock holds the hatch. Somebody hides the key well.',BAD) G.sound('deny') return end
  G.sound('chest') G.say('The key of the scarecrow fits. The old innkeeper kept his best things from the guests.')
  rise('rat',3,q.x+.5,q.y+.5,1.8)
  trove(q.x+1.4,q.y+.8,'The cellar of the old inn',{G.item('gold',170+rnd(70)),G.item('smoked_eel',4),G.item('heal_potion',4),G.item('mana_potion',2),G.prize(4,1)},true)
  found('cellar')
end}
-- The star on the floor of Calix Orrery leads home.
acts.star={r=2.1,label='Say the word',able=function() return true end,use=function(h)
  if flag('star')~=2 and flag('star')~=3 then G.say('Seven points of brass on a floor of old planks. The mage of this house knows what it does.') return end
  if h.y<LAND and G.aim(6) then G.say('Not while something hunts you.',BAD) G.sound('deny') return end
  G.speak(h,'Oriel!') set('star',3)
  local t=World.places.towns[1]
  G.burst(h.x,h.y,h.z+10,30,150,200,255,2.4)
  G.travel(t.x,t.y+4)
end}
-- Five stones at the bottom of the mine sing a melody, and the hero repeats it.
local TONE={1,1.1225,1.2599,1.4983,1.6818}
-- Each stone has a colour of its own, so a player without sound can follow the song.
local HUE={{255,96,74},{255,196,70},{104,236,110},{84,160,255},{206,110,255}}
local song={list={},stage=1,at=0,t=0,got=0,wait=nil,glow={0,0,0,0,0},bad=0}
Q.song=song
local function strike(k,v)
  local q=Q.stones[k]
  song.glow[k]=1
  G.sound('southland_note',q,v or 1,TONE[k],24)
  local c=HUE[k]
  G.burst(q.x+.5,q.y+.5,World.z(q.x,q.y)+34,9,c[1],c[2],c[3],1.2,{up=30,life=.8,fall=10})
end
local function compose(n)
  local l,last={},0
  for i=1,n do local k repeat k=rnd(5) until k~=last l[i]=k last=k end
  return l
end
local function perform(wait) song.at,song.t,song.got=1,wait or .6,0 end
acts.song={label='Strike',r=1.9,able=function() return not flag('choir') and song.on and song.at==0 end,use=function(h,q)
  strike(q.note)
  if song.list[song.got+1]~=q.note then
    song.bad,song.got=song.bad+1,0
    G.sound('southland_wrong') G.say(song.bad==1 and 'The wrong stone. The rock does not like that.' or 'Wrong. The stones start again.',BAD)
    -- A wrong note strikes back. The mark leaves time for one step.
    G.mark('circle',h.x,h.y,{r=1.5,time=.95,dmg=16,kind='storm'})
    perform(2.2)
    return
  end
  song.got=song.got+1
  if song.got<#song.list then return end
  song.stage=song.stage+1
  if song.stage<=3 then
    G.say(song.stage==2 and 'The stones hum. They have a longer verse.' or 'The rock trembles. One verse is left.',GOOD)
    song.list=compose(song.stage+2) perform(1.6)
    return
  end
  song.on=nil
  G.say('The five stones sing together. Far above, the miners stop their work.',GOLD) G.sound('triumph') G.shake=.6
  for k=1,5 do strike(k,.7) end
  found('choir')
  trove(Q.hall.x+.5,Q.hall.y+.5,'The gift of the stones',{G.relic('choirstone'),G.item('silver_ore',12),G.item('sapphire',2)})
end}
acts.choir={label='Listen',r=1.8,able=function() return not flag('choir') and song.at==0 end,use=function() if not song.on then song.on,song.list=true,compose(song.stage+2) end perform(.3) end}

-- Two stone serpents let a boat or a ship through when its captain says their word.
local function pass(q)
  local h=G.hero
  if flag('gate')~=2 then
    G.say('Two serpents of stone hold their mouths open. They wait for a word.')
    if not flag('gate') then G.say('Somebody who watches the sea could know it.') end
    return
  end
  if G.aim(7) then G.say('The serpents listen to nobody in a fight.',BAD) G.sound('deny') return end
  G.speak(h,'Vendral!')
  G.sound('travel') G.fade=1 G.jump=true
  for k=-1,1,2 do G.burst(h.x+k,h.y-k,h.z+12,14,120,230,210,2.4) end
  local s=h.ship
  local dx,dy=q.tx-(s and s.x or h.x),q.ty-(s and s.y or h.y)
  -- The people on a large ship keep their places on its deck, so the ship and the hero move by the same way.
  if s then s.x,s.y,s.v=s.x+dx,s.y+dy,0 end
  h.x,h.y=h.x+dx,h.y+dy
  h.z=World.z(h.x,h.y)
  -- The ship takes a hero who jumps for one who left the wheel. These two fields tell it that he did not.
  if s then h.sx,h.sy=h.x,h.y end
  for i=#G.mobs,1,-1 do local m=G.mobs[i] if m.pet or m.escort then m.x,m.y=m.x+dx,m.y+dy elseif not m.ship then G.drop(m) table.remove(G.mobs,i) end end
  G.shots,G.zones,G.traces={},{},{}
  G.target,G.focus,G.flow,G.boss=nil,nil,nil,nil
  G.burst(h.x,h.y,h.z+12,24,120,230,210,2.4)
  G.populate(true) G.visit()
  G.say('The sea opens and closes. The other two serpents look at you.',GOLD)
end
Q.pass=pass

-- The rings of sound that follow the blow of the bell. Each one runs further out.
function Q.waves(m,row)
  local dmg=(m.def.lo+m.def.hi)/2*1.5
  local marks=m.deed.marks
  for i=1,2 do marks[#marks+1]=G.mark('ring',m.x,m.y,{r=2.1+i*1.6,r0=.5+i*1.6,time=row.time+i*.5,dmg=dmg,source=m,kind='storm',hit={push=.6}}) end
end

-- The sounds of the regions at rest: the name, the hours, and how often it comes.
local calm={
  ['Bonewind Steppe']={{'southland_cicada','day',3},{'southland_grass',nil,3},{'southland_vulture','day',1},{'longland_wind','night',3},{'longland_gull','shore',2}},
  Cloudstair={{'southland_canes',nil,3},{'longland_chime',nil,2},{'longland_owl','night',3},{'longland_wind',nil,2}},
  ['Lantern Mire']={{'longland_frog','night',5},{'longland_frog','day',1},{'longland_heron','day',2},{'longland_drum','night',1},{'longland_chime','night',1}},
  Redpan={{'southland_grass',nil,3},{'longland_wind',nil,2},{'southland_cicada','day',1},{'longland_owl','night',2}}}
local calmT=4
local function rest(dt)
  calmT=calmT-dt
  if calmT>0 then return end
  calmT=5+rnd()*8
  local h=G.hero
  if h.y>=LAND or World.build[World.at(h.x,h.y)]>0 then return end
  local name=World.places.regions[World.land(h.x,h.y)]
  local l=name and calm[name.name]
  if not l then return end
  local night=G.night()
  local sum,best=0
  for i=1,#l do
    local q=l[i]
    local when=q[2]
    if not when or when=='night' and night or when=='day' and not night or when=='shore' and h.y<80 then sum=sum+q[3] if rnd()*sum<q[3] then best=q[1] end end
  end
  -- The bell below the mire counts the hours of the night until its keeper falls.
  if night and name.name=='Lantern Mire' and not (h.bosses and h.bosses.bell_warden) and rnd()<.22 then G.sound('toll_call',nil,.2,.72) return end
  if best then calm.at=calm.at or {} calm.at.x,calm.at.y=h.x+rnd(-7,7),h.y+rnd(-7,7) G.sound(best,calm.at,1,.9+rnd()*.2,18) end
end

function Q.game(game)
  G,World,M,Q.G=game,require 'world',nil,game
  X=require 'data'
  local D,R=require 'defs',nil
  local places=World.places
  LAND=D.LAND
  Q.cold=D.things.coldlamp.id
  local finds=places.finds
  Q.stones,Q.lamps={},{}
  for _,q in ipairs(finds) do
    if q.note then q.act=acts.song Q.stones[q.note]=q else q.act=acts[q.key] end
    if q.key=='choir' then Q.hall=q elseif q.key=='flies' then Q.flies=q end
    if q.lamps then for _,l in ipairs(q.lamps) do local e={key='lamp',x=l[1],y=l[2],act=acts.lamp} Q.lamps[#Q.lamps+1]=e end end
  end
  for _,l in ipairs(Q.lamps) do finds[#finds+1]=l end
  for _,q in ipairs(finds) do if q.act then q.offer={kind='southland',label=q.act.label,find=q,x=q.x+.5,y=q.y+.5} end end
  for _,q in ipairs(places.southland) do q.flag='southland_at_'..q.key end
  for _,q in ipairs(places.seagates) do q.offer={kind='southland_gate',label='Speak',gate=q,x=q.x,y=q.y} end
  -- A boss with the field relic leaves this item at its first fall.
  local lootOf=G.lootOf
  function G.lootOf(m,first)
    local items=lootOf(m,first)
    local id=first and m.def.relic
    -- game.lua gives the relic of a boss already, so this one does not come a second time.
    for _,it in ipairs(items) do if it.id==id then id=nil break end end
    if id and not (G.hero.named and G.hero.named[id]) then items[#items+1]=G.relic(id) end
    return items
  end

  -- Green fireflies fly before the hero, from one point of their way to the next one.
  local trail={k=1,x=0,y=0,on=false}
  local green={}
  for i=1,5 do green[i]={sprite=0,scale=1,x=0,y=0,z=0,lift=0,tint={130,255,120},alpha=235} end
  local glow={110,240,110,26}
  Q.trail=trail
  local function lead(dt)
    local h,q=G.hero,Q.flies
    local way=q.way
    if flag('flies') or not G.night() or (h.x-q.x)^2+(h.y-q.y)^2>45*45 or h.y>=LAND then trail.on,trail.k=false,1 return end
    if not trail.on then trail.on,trail.k,trail.x,trail.y=true,1,way[1][1]+.5,way[1][2]+.5 end
    local p=way[trail.k]
    local dx,dy=p[1]+.5-trail.x,p[2]+.5-trail.y
    local l=sqrt(dx*dx+dy*dy)
    if l>.05 then local s=min(l,dt*4.2) trail.x,trail.y=trail.x+dx/l*s,trail.y+dy/l*s return end
    local d=(h.x-trail.x)^2+(h.y-trail.y)^2
    if trail.k<#way then if d<14 then trail.k=trail.k+1 elseif d>30*30 then trail.on=false end
    elseif d<5 and not h.wings then
      trail.on=false
      G.say('The green lights go down into the roots, and out.')
      trove(trail.x,trail.y,'A box between the roots',{G.item('gold',190+rnd(80)),G.prize(4,1),G.item('moonbell',6),G.item('pearl',1)},true)
      found('flies')
    end
  end

  -- An old beast waits at its place while the hero has the task of Harrow Vane.
  local function hunt()
    if flag('hunt')~=1 then return end
    local h=G.hero
    for _,b in ipairs(Q.beasts) do
      if not flag(b.key) then
        local live=b.live
        if live and (live.dead or live.gone) then b.live=nil live=nil end
        local d=(b.x-h.x)^2+(b.y-h.y)^2
        if not live and d<24*24 and d>9*9 and h.y<LAND then
          local m=G.spawn(b.mob,G.place(b.x,b.y,.5))
          G.crown(m,4)
          m.name,m.hp,m.max,m.beast=b.name,b.hp,b.hp,b.key
          m.def.hp,m.def.lo,m.def.hi,m.def.shy,m.def.name=b.hp,b.lo,b.hi,false,b.name
          m.side='foe'
          b.live=m
          for i=1,b.pack do local x,y=G.place(b.x+cos(i*2.1)*2,b.y+sin(i*2.1)*2) G.spawn(b.mob,x,y) end
        end
      end
    end
  end
  G.on('kill',function(m,source,mine)
    if m.mob=='bell_warden' and mine and (flag('knell') or 0)<2 then set('knell',2) G.say('The great bell is quiet. Somebody in Reedholm will notice.',GOLD) end
    if m.mob=='red_tolly' and mine and (flag('tolly') or 0)<2 then set('tolly',2) G.say('The rustlers run. Marshal Redfern wants to hear about it.',GOLD) end
    if m.beast and mine and not flag(m.beast) then
      set(m.beast,true)
      local n=0 for _,b in ipairs(Q.beasts) do if flag(b.key) then n=n+1 end end
      G.say(n<4 and 'Harrow Vane can cross out a name. '..4-n..' left.' or 'All four are down. Farwhistle waits with Harrow Vane.',GOLD) G.sound('rank')
    end
  end)

  local slow=0
  -- Another hero or another save starts without the sounds, the song and the beasts of the last game.
  local function fresh()
    calmT,slow,rung,ringT=4,0,0,-99
    trail.on,trail.k,song.on,song.at=false,1,nil,0
    for _,b in ipairs(Q.beasts) do b.live=nil end
  end
  G.on('new',fresh) G.on('load',fresh)
  G.on('update',function(dt)
    local h=G.hero
    if h.shade then return end
    rest(dt)
    slow=slow-dt
    if h.x>520 and h.y<LAND then lead(dt) elseif h.y>=LAND and Q.hall then
      -- The song of the stones.
      local d=(Q.hall.x+.5-h.x)^2+(Q.hall.y+.5-h.y)^2
      if d<200 and not flag('choir') then
        if not song.on and d<40 then
          song.on,song.stage,song.bad,song.list=true,1,0,compose(3)
          G.say('Five stones stand in a half circle. They sing. Then they wait.') perform(1)
        end
        if song.at>0 then
          song.t=song.t-dt
          if song.t<=0 then
            if song.at>#song.list then song.at=0 else strike(song.list[song.at]) song.at=song.at+1 song.t=.62 end
          end
        end
      elseif song.on then song.on,song.at=nil,0 end
    end
    if slow>0 then return end
    slow=.5
    -- A hero in the air finds nothing and wakes nobody.
    if h.y>=LAND or h.x<520 or h.wings then return end
    hunt()
    local f=h.flags or {}
    for _,q in ipairs(places.southland) do
      if not f[q.flag] and (q.x-h.x)^2+(q.y-h.y)^2<q.r*q.r then
        set('at_'..q.key,true)
        G.say('You found '..q.name..'. '..q.text,GOLD) h.fame=h.fame+2
      end
    end
    for i=1,#finds do local q=finds[i] if (q.key=='cove' or q.key=='hut') and not flag(q.key) and (q.x-h.x)^2+(q.y-h.y)^2<q.r*q.r then
      G.say(q.key=='cove' and 'Sand between high walls. No path leads down here, only the water.' or 'Bamboo stands around a hut like a fence. Smoke, and a man who looks up.') found(q.key)
    end end
    if noon() and not flag('floor') then
      for i=1,#finds do local q=finds[i] if q.key=='floor' and (q.x-h.x)^2+(q.y-h.y)^2<120 then G.burst(q.x+.5,q.y+.5,World.z(q.x,q.y)+3,2,255,246,200,.3,{up=26,life=.8,fall=8}) end end
    end
  end)

  local lit={}
  for k=1,5 do local c=HUE[k] lit[k]={c[1],c[2],c[3],0} end
  local before=0
  local home={140,190,255,46}
  require('more.southland').show(G,function(scene,draw)
    R=R or require 'render'
    local h=G.hero
    if h.y>=LAND then
      -- A stone glows all the time, and a note makes it bright for half a second.
      local dt=max(0,min(.1,scene.time-before)) before=scene.time
      for k=1,5 do
        local g,q=song.glow[k],Q.stones[k]
        song.glow[k]=max(0,g-dt*1.8)
        if q and (q.x-h.x)^2+(q.y-h.y)^2<260 then lit[k][4]=46+84*g draw.lamp(q.x+.5,q.y+.5,World.z(q.x,q.y)+22,lit[k]) end
      end
      return
    end
    if h.x<520 then return end
    if trail.on then
      for i=1,5 do
        local e=green[i]
        local t=scene.time*(1.6+i*.17)+i*1.9
        e.x,e.y=trail.x+cos(t)*.5,trail.y+sin(t*1.2)*.5
        e.z,e.lift,e.sprite=World.z(trail.x,trail.y),14+sin(t*1.7)*6,R.sprites.southland_fly
        draw.push(e)
      end
      draw.lamp(trail.x,trail.y,World.z(trail.x,trail.y)+14,glow)
    end
    if flag('star')==2 and (h.x-606)^2+(h.y-350)^2<260 then draw.lamp(606.5,350.5,World.z(606,350)+6,home) end
  end)
end

-- People with a task ---------------------------------------------------------------------------
-- Each function gets the person and the hero. It returns true when it opened a talk of its own.
local folk={}
Q.folk=folk
local function say(m,text,o) o=o or {} G.open('say',{who=m.name,text=text,ask=o.ask,yes=o.yes,done=o.done}) return true end
local function pay(gold,s) local h=G.hero h.gold=h.gold+gold G.sound('triumph') G.say(s,GOLD) end
-- The keeper of the light knows the word of the serpents.
folk['Ansel Gannet']=function(m,h)
  local n=flag('gate')
  if not n then
    return say(m,{'A visitor. Good. The gulls are bad listeners.','The light eats wood, and my back is old. Bring me 12 logs, and I pay with a secret of the sea.'},{yes='I bring them',ask=function() set('gate',1) G.say('Bring 12 logs to Ansel Gannet at Gannet Light.',GOLD) end})
  elseif n==1 then
    if G.count('log')<12 then G.speak(m,'Twelve logs. The light is hungry.') return true end
    return say(m,{'That burns until spring.','Two serpents of stone stand in the sea west of Reedholm. Two more stand before the south coast of the old land.','Take your boat between them and say Vendral. My grandfather told me that. He never tried it.'},
      {done=function() G.take('log',12) set('gate',2) h.fame=h.fame+8 pay(80,'You know the word Vendral. The serpents in the sea listen to it.') end})
  end
end
folk['Calix Orrery']=function(m,h)
  local n=flag('star')
  if not n then
    return say(m,{'Mind the star. It is older than the town, and it still works.','It leads to Rowanmere, in one breath. The word costs me a night of work and 5 moonbells.'},{yes='I find them',ask=function() set('star',1) G.say('Bring 5 moonbells to Calix Orrery in Reedholm. They grow in wet woods.',GOLD) end})
  elseif n==1 and G.count('moonbell')>=5 then
    return say(m,{'Five, and all of them whole. Good hands.','The word is Oriel. Stand on the star and say it. Please do not say it in your sleep.'},{done=function() G.take('moonbell',5) set('star',2) pay(0,'You know the word Oriel. The star of Reedholm brings you to Rowanmere.') end})
  end
end
folk['Ida Redfern']=function(m,h)
  local n=flag('tolly') or 0
  if n==0 then
    return say(m,{'You hold that weapon like somebody who used it. Dustwall pays for that.','Riders cut our fences and drive the cows away. A man with a red beard leads them. Their camp lies in the wood north of the pass.','Bring him down. The town pays 600 gold, and I have a second star.'},{yes='I ride',ask=function() set('tolly',1) G.say('Red Tolly has a camp in the wood north of the pass to Dustwall.',GOLD) end})
  elseif n==2 then
    return say(m,{'Eight riders came past at dawn, without a chief and without a hat. They did not stop to eat.','Take the gold. Take the star too. It is tin, but people here know what it means.'},{done=function() set('tolly',3) h.honour=h.honour+25 h.fame=h.fame+20 pay(600,'The Marshal pays you 600 gold.') hand(G.relic('marshal_star')) end})
  end
end
folk['Old Nessa Fenn']=function(m,h)
  local n=flag('knell') or 0
  if n==0 then
    return say(m,{'Sit, child. Do you hear it? Then wait for the night.','A city lies below us. Somebody still rings its bell and counts the hours. My mother heard it once in a year. I hear it each night.','The old road below the sea has a broken stair. Go down, and tell him that his watch is over. He does not take it well.'},{yes='I tell him',ask=function() set('knell',1) G.say('Follow the broken stair of the Low Road down to the great bell.',GOLD) end})
  elseif n==2 then
    return say(m,{'I did not sleep. I lay awake and listened to nothing at all.','This ring kept my mother awake, and then me. It can rest on another hand now.','The cooks put the gold together. Do not argue with cooks.'},{done=function() set('knell',3) h.honour=h.honour+20 h.fame=h.fame+30 pay(900,'Reedholm pays you 900 gold.') hand(G.relic('last_watch')) end})
  end
end
folk['Harrow Vane']=function(m,h)
  local n=flag('hunt')
  if not n then
    return say(m,{'Harrow Vane. I hunt what hunts others. My knee gave up this spring.','Four old beasts live in this land. Each one has a name, because each one ate somebody with a name.','Cross out all four, and Farwhistle is yours. A bow like that must not hang on a wall.'},{yes='Name them',ask=function()
      set('hunt',1)
      for _,b in ipairs(Q.beasts) do G.say(b.name..' lives '..b.where..'.') end
      G.say('Harrow Vane names four beasts. Your journal holds the names.',GOLD)
    end})
  elseif n==1 then
    local left
    for _,b in ipairs(Q.beasts) do if not flag(b.key) then left=left or b end end
    if left then G.speak(m,left.name..' lives '..left.where..'.') return true end
    return say(m,{'Four lines, four crosses. I owe drinks to people whom I did not like.','Take Farwhistle. Listen to the arrow, not to the string.'},{done=function() set('hunt',2) h.fame=h.fame+40 G.sound('triumph') hand(G.relic('farwhistle')) end})
  end
end
folk['Quill']=function(m,h)
  if flag('taught') then return end
  return say(m,{'You found a door that has no road. Most people walk past it for years.','Sit down. I can show you how to put a foot on dry leaves. It takes one evening.'},{yes='Show me',ask=function()
    set('taught',true)
    h.skills.stealth=min(100,h.skills.stealth+8)
    G.clock=G.clock+180 G.fade=1 G.sound('rank')
    G.say('The leaves are quiet now. Your Stealth rises by 8.',GOLD)
  end})
end
function Q.deeds(deeds,kit)
  M=deeds
  M.do_.southland=function(f) local q=f.find q.act.use(G.hero,q) G.focusT=0 end
  M.do_.southland_gate=function(f) pass(f.gate) end
  M.do_.southland_milk=function(f)
    local m,h=f.mob,G.hero
    kit.work(1,function(a)
      if m.dead or G.dist(m,h)-(m.wide or 0)>2.6 then return false end
      a.n=(a.n or 0)+1
      m.root,m.bind=1.4,nil G.face(h,m.x,m.y) G.sound('pick')
      if a.n<3 then return true end
      m.milked=G.time+260
      if not G.give('milk',1) then kit.deny('Your pack is full.') return false end
      G.float(h,'+ Milk','fffaf0') G.train('taming',12,.6)
      if not flag('milk') then set('milk',true) G.say('The cow looks at you. Then it looks at the bucket.') end
      return false
    end,{still=true})
  end
  -- A person with a task talks about it first. After that, the person talks and trades as others do.
  local talk=M.do_.talk
  M.do_.talk=function(f)
    local m,h=f.mob,G.hero
    local fn=m.npc and not m.pet and not h.shade and folk[m.npc.name]
    if fn then G.face(m,h.x,h.y) m.ai=5 m.wx=nil if fn(m,h) then return end end
    return talk(f)
  end
  local finds,gates=World.places.finds,World.places.seagates
  local function gate(h,offer)
    for i=1,#gates do local q=gates[i] local d=(q.x-h.x)^2+(q.y-h.y)^2 if d<q.r*q.r then offer(1,q.x,q.y,q.offer) end end
  end
  G.on('sail',function(h,offer) if h.x>460 then gate(h,offer) end end)
  G.on('focus',function(h,offer)
    if h.shade then return end
    if h.ship then gate(h,offer) return end
    if h.x<520 and h.y<LAND then return end
    for i=1,#finds do
      local q=finds[i]
      local a=q.act
      if a then
        local dx,dy=q.x+.5-h.x,q.y+.5-h.y
        local d=dx*dx+dy*dy
        if d<a.r*a.r and (not a.able or a.able(h,q)) then offer(max(.1,sqrt(d)-(a.wide or .3)),q.x+.5,q.y+.5,q.offer) end
      end
    end
    if h.y>=LAND then return end
    for _,m in ipairs(G.mobs) do
      if (m.mob=='cow' or m.mob=='cow_red') and not m.pet and not m.angry and (m.milked or 0)<=G.time then
        local d=G.dist(m,h)-(m.wide or 0)
        if d<1.9 then
          local o=m.offer or {kind='southland_milk',label='Milk',mob=m,name=m.name}
          m.offer,o.x,o.y=o,m.x,m.y
          -- Milk comes before the offer to tame the cow. After the milk, the hero can tame her.
          offer(d-.6,m.x,m.y,o)
        end
      end
    end
  end)
end

-- The journal and the map --------------------------------------------------------------------------
-- The tasks of the hero: a text, its colour, and the place for the map.
function Q.tasks()
  local l,h={},G.hero
  local function add(done,text,x,y,name,hunt) l[#l+1]={done=done,text=text,x=x,y=y,name=name,hunt=hunt} end
  local n=flag('gate') if n==1 then local k=G.count('log') add(k>=12,'Logs for the light: '..min(12,k)..' of 12.',560,34,'Ansel Gannet') end
  n=flag('star') if n==1 then local k=G.count('moonbell') add(k>=5,'Moonbells for Calix Orrery: '..min(5,k)..' of 5.',608,353,'Calix Orrery') end
  n=flag('tolly') if n==1 then add(false,'Red Tolly camps in the wood north of the pass.',672,408,'Red Tolly') elseif n==2 then add(true,'Tell Marshal Redfern that the rustlers left.',638,441,'Ida Redfern') end
  n=flag('knell') if n==1 then add(false,'Stop the bell below the Low Road.',591,444,'The Low Road') elseif n==2 then add(true,'Tell Old Nessa Fenn that the watch is over.',606,367,'Nessa Fenn') end
  if flag('hunt')==1 then
    local left=0
    for _,b in ipairs(Q.beasts) do if not flag(b.key) then left=left+1 add(false,b.name..' lives '..b.where..'.',b.x,b.y,b.name,true) end end
    if left==0 then add(true,'Harrow Vane keeps Farwhistle for you.',603,126,'Harrow Vane') end
  end
  return l
end
function Q.ui(U,kit)
  local menu,goals=U.make.menu,U.goals
  local white,dim='f0e8f8','a89cc0'
  local function seen() local f=G.hero.flags or {} local n=0 for _,q in ipairs(World.places.southland) do if f[q.flag] then n=n+1 end end return n end
  Q.seen=seen
  -- The page opens when the hero knows a place, a task or a secret of the land.
  local function open() local f=G.hero.flags if f then for k in pairs(f) do if type(k)=='string' and k:sub(1,10)=='southland_' then return true end end end end
  -- A small screen shows 8 lines of a page in the large font. So the tasks and the secrets have a page each, and the page of the tasks
  -- names only one beast of the hunt. The map marks all of them.
  function Q.page()
    local l={{'The Long Land',GOLD}}
    local left=0
    for _,t in ipairs(Q.tasks()) do
      if t.hunt then left=left+1 end
      if left<2 or not t.hunt then l[#l+1]={t.text,t.done and GOOD or white} end
    end
    if left>0 then l[#l+1]={'Old beasts of Harrow Vane: '..#Q.beasts-left..' of '..#Q.beasts} end
    if (flag('gate') or 0)>=2 then l[#l+1]={'Vendral opens the serpents.','c8a0ff'} end
    if (flag('star') or 0)>=2 then l[#l+1]={'Oriel wakes the star of Reedholm.','c8a0ff'} end
    l[#l+1]={'Places: '..seen()..' of '..#World.places.southland}
    return l
  end
  function Q.hidden()
    local l={{'Secrets of the Long Land',GOLD}}
    for _,name in ipairs(Q.regions) do
      local n,all=0,0
      for _,s in ipairs(Q.secrets) do if s[2]==name then all=all+1 if flag(s[1]) then n=n+1 end end end
      l[#l+1]={name..': '..n..' of '..all,n==all and GOOD or white}
    end
    if Q.known()==#Q.secrets then l[#l+1]={'The land hides nothing from you.',GOLD} else l[#l+1]={'Nobody marks a secret on a map.',dim} end
    return l
  end
  U.make.menu=function(tab)
    local w=menu(tab)
    local rows,detail=w.rows,w.detail
    w.rows=function(a,t)
      local l=rows(a,t)
      if t==6 and open() then
        local at=#l+1
        for i,r in ipairs(l) do if r.rumour then at=i break end end
        table.insert(l,at,{text='The Long Land',southland=Q.page,c=GOLD})
        table.insert(l,at+1,{text='Secrets of the Long Land',southland=Q.hidden,c=GOLD})
      end
      return l
    end
    w.detail=function(r) if r.southland then return r.southland() end return detail(r) end
    return w
  end
  function U.goals()
    local l=goals()
    for _,t in ipairs(Q.tasks()) do l[#l+1]={x=t.x,y=t.y,name=t.name,c=t.done and GOOD or 'ffb060'} end
    return l
  end
end

-- What the people say -------------------------------------------------------------------------------
function Q.words(X)
  local T=X.talk
  local function more(role,l) T[role]=T[role] or {} for _,s in ipairs(l) do T[role][#T[role]+1]=s end end
  more('light',{'A light says two things: here is land, and here are rocks.','Large birds nest on the high cliff in the east. Keep your hat on.','I count the ships. Most days I finish early.','The serpents in the sea never blink. I checked.','Fog again. Then I ring the pan and sing. The ships stay away from both.'})
  more('harrow',{'Walk against the wind. A beast reads your smell like a letter.','I sold my best boots to the ferryman. Now I regret both.','The trophies? Each one tried to get me first.','A track with a drag mark is good news. A track that ends is not.'})
  more('marshal',{'A town with one road needs one good gate.','The keep is dry, the soup is hot, and nobody sings. That is order.','The miners say the rock sings. I told them to sing louder.','Sleep well. Eleven guards do not.'})
  more('elder',{'The mire gives back what it takes, but it takes its time.','I had four boats. I still know where three of them are.','When the frogs stop, you stop too.','A viper has no ears. It hears your feet through the mud.'})
  more('hermit',{'I came for one week. That was nineteen years ago.','The canes knock when the wind turns. Then I put on a second shirt.','A moon bear stands up before it falls on you. Use the time.','Bamboo grows while you sleep. I measured it.'})
  more('miner',{'Copper on this side, iron on that side, and a song below.','Dag says that nothing sings. Dag sleeps with wool in his ears.','Nobody digs in the lowest drift. Ask Dag why. Then he talks about the weather.','A golem looks like a wall until it walks.'})
  more('toll',{'This road is short, dry and safe. That stair is none of these.','The west door opens in the south of the old land. The east door opens at Dustwall.','People go down there for treasure. I keep their hats.','I take no toll. I only like to know how many come back.','The bell shakes my cup each night. I moved the cup.'})
  more('tea',{'Three sorts of leaves, one sort of water.','Drink it hot. Complain later.'})
  -- News travels to the old land, too.
  for _,s in ipairs{
    'Sail east until the cliffs are red. A light burns there each night.','An old road goes below the sea. Its door lies in the far south of the land.','The streets of Reedholm are bridges, and its dogs can swim.','The drovers of Dustwall found their walls. Nobody knows who built them.',
    'A city without roofs stands on the plain of the Long Land. Its fires burn, but nobody lights them.','A road in Cloudstair goes through a round gate and ends between graves.','The mage of Reedholm has a star on his floor. It knows the way to Rowanmere.','Something large rings a bell below Lantern Mire.',
    'The jackals of the steppe come in threes. The third one is behind you.','An otter of the Lantern Mire carries its eel home. It does not share.','Harrow Vane gives his bow to the one who hunts better than he does.','A rustler throws a rope before he draws his sword. Step out of its line.'} do X.rumours[#X.rumours+1]=s end
end
return Q
