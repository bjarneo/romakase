-- The dragon of the hero: the egg of Eldorm, the warming, the young one with its tricks, and the large one that carries its hero.
--
-- hero.longhunt.dragon holds the state. Without it, the egg is still cold or the hero has none.
--   kind    fire, frost, storm or bog. The way of the warming decides it.
--   stage   0 a warm egg, 1 the small dragon, 2 the middle one, 3 the large one
--   open    the minute of the clock at which the egg opens       name    the name that the hero gave
--   fed     the days on which it ate       day   the last of these days       tricks[id]=true for each trick that it knows
--   rest    the minute of the clock until which it rests at home       away   true when the hero sent it home
--   hp      its health at home
-- Beside the hero it is a pet, and a large one is a steed. V.record finds it. It never dies: with no health left it flies home.
local V={}
local floor,min,max,abs,sqrt,sin,cos,atan2,pi=math.floor,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.atan2,math.pi
local rnd=math.random
local C=require 'more.longhunt.core'
V.kinds={'fire','frost','storm','bog'}
V.HATCH,V.REST,V.WARM=2*1440,1440,12       -- Minutes of the clock until the egg opens and for a rest at home, and seconds for the warming.
V.MIDDLE,V.LARGE=2,5                       -- The days with food until it grows.
V.stages={'hatchling_','youngling_','dragon_mount_'}
V.of={}                                    -- The kind and the stage of each creature of this file.
for _,k in ipairs(V.kinds) do for i,s in ipairs(V.stages) do V.of[s..k]={kind=k,stage=i} end end
local words={
  fire={name='Fire',hex='ff9a4a',egg='The shell is red now, and the lines in it move like coals.',way='beside lava'},
  frost={name='Frost',hex='a8e4ff',egg='The shell is white now. It is warm, and snow does not melt on it.',way='at a fire in the snow'},
  storm={name='Storm',hex='ffe27a',egg='The shell is violet now. Your hair stands up when you hold it.',way='in the sun on the deck of a ship'},
  bog={name='Bog',hex='b8e060',egg='The shell is green now, and it smells of rain on moss.',way='at a quiet hearth'}}
V.words=words
-- The foods and their tricks. ids are the items that count as this food, and n is how many it eats.
V.foods={
  {id='bite',food='Meat',ids={'meat','roast'},n=1,trick='Bite',text='Its bite does more, and a wound bleeds.',learn='learns to bite. You check your hand.'},
  {id='fetch',food='Fish',ids={'fish','redfin','goldfin','cooked_fish'},n=1,trick='Fetch',text='From time to time it brings something: a fish, a herb or a feather.',learn='learns to fetch. It brings back the fish, or most of it.'},
  {id='breath',food='Emberbloom',ids={'emberbloom'},n=2,trick='Breath',text='It breathes at a foe.',learn='sneezes, and the grass smokes. It learns to breathe.'},
  {id='lamp',food='Moonbell',ids={'moonbell'},n=2,trick='Night light',text='It glows in the dark, and it shows you the ground.',learn='glows. It looks at its own belly for a long time.'},
  {id='nose',food='Gold',ids={'gold'},n=25,trick='Nose for gold',text='It smells a chest from far away, and it finds lost coins.',learn='ate 25 pieces of gold. It learns to find more of them.'},
  {id='dance',food='Berry pie',ids={'berry_pie','honey_cake'},n=1,trick='Dance',text='After a fight it dances. You get your breath and some health back.',learn='jumps from foot to foot. It learns to dance.'}}
V.names={'Brann','Mosi','Sindra','Pip','Kolm','Tove','Ash','Luma','Rusk','Fenja','Grim','Nettle','Ember','Skadd','Bilbery','Oda','Torv','Little King','Button','Hail'}
V.voice='whelp'
local G,X,World
local function dist(a,b) return sqrt((a.x-b.x)^2+(a.y-b.y)^2) end

-- Rows ----------------------------------------------------------------------------------------------------
local kindOf={fire='fire',frost='frost',storm='storm',bog='venom'}
local touch={fire={fire=3},frost={slow=1.2},storm={stun=.4},bog={poison=3}}
local function nip(o) o.id,o.act,o.form,o.from=o.id or 'nip','heavy','circle','ahead' o.time,o.rest=o.time or .75,o.rest or .5 return o end
-- The deeds of a stage with the tricks that it knows. The tables live as long as the game, so frame code makes none.
local sets={}
function V.deeds(kind,stage,tricks)
  local key=kind..stage..(tricks.bite and 'b' or '')..(tricks.breath and 'f' or '')
  local l=sets[key]
  if l then return l end
  l={} sets[key]=l
  local k=kindOf[kind]
  l[1]=nip{r=.7+.25*stage,far=1.3+.5*stage,wait=4,dmg=tricks.bite and 2.2 or 1.5,hit=tricks.bite and {bleed=1+stage} or nil,push=stage>1 and .4 or 0,rest=stage>2 and .8 or .5,time=.8+.12*stage}
  if stage<3 then l[2]={id='jump',act='leap',form='circle',from='target',track=true,r=.7+.2*stage,leap=10+8*stage,time=.8+.1*stage,rest=.6,wait=6,near=1.4,far=3+stage,dmg=1.6,push=.3}
  else
    l[2]={id='claw',act='claw',form='cone',r=2.6,half=.9,time=1.05,rest=.7,wait=5,far=2.6,cut=-3,shape=false,dmg=1.6}
    l[3]={id='tail',act='sweep',form='cone',turn=pi,r=3.4,half=.85,time=1.15,rest=.8,wait=6,far=3.3,dmg=1.5,push=1.6}
  end
  if tricks.breath or stage>2 then l[#l+1]={id='breath',act=stage>2 and 'breath' or 'roar',form='cone',r=1.9+1.2*stage,half=.42,kind=k,mouth=stage>2 and {1.5,7} or {.4+.2*stage,4+stage*2},time=stage>2 and 1.25 or 1,rest=.8,wait=8,near=.8,far=2+1.2*stage,dmg=1.5+.2*stage,hit=touch[kind],sound='breath'} end
  return l
end
function V.creatures(X_,kit)
  X=X_
  local C_,mob=X.creatures,kit.mob
  for i,k in ipairs(V.kinds) do
    local n=words[k].name
    local resist=k
    mob('hatchling_'..k,'Small '..n..' Dragon',90,5,9,4,4.7,1,1.2,8,0,'ally',{size=1,xp=0,voice=V.voice,pitch=1.25,places=1,deeds=V.deeds(k,1,{}),own=true})
    mob('youngling_'..k,'Young '..n..' Dragon',230,10,17,8,4.8,1.1,1.6,9,0,'ally',{size=2,xp=0,voice=V.voice,pitch=.86,places=2,deeds=V.deeds(k,2,{}),own=true})
    mob('dragon_mount_'..k,n..' Dragon',520,20,34,15,4.9,1.3,2.2,10,0,'ally',{size=4,body=.45,xp=0,voice='drake',pitch=1.1,step='step_claw',places=3,deeds=V.deeds(k,3,{}),own=true,skyward=true})
  end
  -- The egg stands on the ground while it gets warm and while it opens. Nothing can hurt it.
  for i,k in ipairs{'','_fire','_frost','_storm','_bog'} do mob('lh_egg'..k,'Dragon Egg',50,0,0,60,0,2,0,0,0,'still',{size=1,xp=0,voice=false,look='dragon_egg'..k,peace=true}) C_['lh_egg'..k].harm=function() return 0 end C_['lh_egg'..k].update=function() return true end end
  for id in pairs(V.of) do
    local c=C_[id]
    -- A dragon on its way home takes no more blows.
    c.harm=function(m,n) if m.flown then return 0 end if m.pet and n>=m.hp-1 then V.flee(m) return 0 end return n end
    c.update=function(m,dt) if m.pet then return V.step(m,dt) end end
  end
end
-- The large dragon is the best steed of the realm. These rows are the last ones of X.mounts, because a save holds their numbers.
function V.mounts(X_)
  local fly,ride=require('more.wings').fly,require 'more.drakes.riders'
  local gifts={fire='It flies, and it breathes fire.',frost='It flies, and its breath freezes the ground.',storm='It flies, and it breathes lightning.',bog='It flies, and its breath is poison.'}
  for _,k in ipairs(V.kinds) do
    local id='dragon_mount_'..k
    X_.mounts[#X_.mounts+1]={id=id,name=words[k].name..' Dragon',speed=1.70,air=true,step='step_claw',steady=true,fly=fly{speed=12.5,burst=19,claws=1.3,strike=ride.breath,kind=kindOf[k],power=2.8},gift=gifts[k],
      from='An egg of a great dragon, warm '..words[k].way..'. Feed the young one on 5 days.'}
    X_.creatures[id].ride=#X_.mounts
  end
end
function V.items(X_,kit)
  local egg=X_.items.dragon_egg
  if egg then egg.text='A black egg with red lines. It wants to be warm: beside lava, at a fire in the snow, at a quiet hearth, or in the sun on the deck of a ship. Each way wakes another heart.' egg.use=function() return V.warm() end end
  for _,k in ipairs(V.kinds) do kit.add('warm_egg_'..k,'Warm Egg','warm_egg_'..k,'key',0,5,{key=true,text=words[k].egg..' Something knocks on the inside.',use=function() return V.look() end}) end
  kit.add('dragon_shell','Piece of the Egg','dragon_shell','key',0,.1,{key=true,text='Knock on it, and your dragon hears you, wherever it is.',use=function() G.open('dragon') return true end})
end

-- State -----------------------------------------------------------------------------------------------------
function V.state() local s=G.hero and G.hero.longhunt return s and s.dragon end
-- The record of the dragon beside the hero, among the steeds or in the stable. The second result names the list.
function V.record()
  local h=G.hero
  for _,p in ipairs(h.pets) do if V.of[p.mob] then return p,'pets' end end
  for id in pairs(V.of) do if h.steeds[id] then return h.steeds[id],'steeds' end end
  for _,p in ipairs(h.stable) do if V.of[p.mob] then return p,'stable' end end
end
function V.body() local p=V.record() return p and G.findPet(p) end
function V.mobOf(s) return s.stage>0 and V.stages[s.stage]..s.kind or nil end
function V.name(s) s=s or V.state() return s and s.name or 'The dragon' end
local function hours(n) n=max(1,math.ceil(n/60)) return n==1 and '1 hour' or n<48 and n..' hours' or math.ceil(n/24)..' days' end
V.hours=hours

-- The warming ------------------------------------------------------------------------------------------------
local fires={hearth=true,campfire=true,brazier=true,ff_bowl_lit=true,oven=true,forge=true}
-- Which heart wakes at this place: the kind, or nil.
function V.way()
  local h=G.hero
  local x,y=floor(h.x),floor(h.y)
  if h.ship then
    if not G.night() and not (G.weather and G.weather.show) then return 'storm' end
    return nil,'The deck is good. The egg wants the sun, and no rain.'
  end
  local W,T=C.D.W,C.D.t
  local lava=C.D.f.lavapool
  local fire,snow=false,0
  for b=-8,8 do for a=-8,8 do
    local i=(y+b)*W+x+a
    if i>=0 and x+a>=0 and x+a<W and y+b<C.D.H then
      local d=a*a+b*b
      if d<=12 and (World.terrain[i]==T.lava and World.floor[i]==0 or World.floor[i]==lava) then return 'fire' end
      if d<=7 and World.thing[i]>0 then local t=C.D.things[World.thing[i]] if t.light and t.light.fire and World.together(x+.5,y+.5,x+a+.5,y+b+.5) then fire=true end end
      if World.floor[i]==0 and (World.terrain[i]==T.snow or World.terrain[i]==T.ice) then snow=snow+1 end
    end
  end end
  if fire then return snow>=14 and 'frost' or 'bog' end
  return nil,'The egg is cold here. It wants lava, a fire in the snow, a quiet hearth, or the sun on the deck of a ship.'
end
local function egg(kind,extra)
  local h=G.hero
  local x,y
  for k=0,7 do local a=atan2(h.fy,h.fx)+(k%2==0 and 1 or -1)*floor((k+1)/2)*.7 local u,v=h.x+cos(a)*1.1,h.y+sin(a)*1.1 if World.clear(u,v,.25) then x,y=u,v break end end
  if not x then x,y=h.x+.3,h.y+.3 end
  local m=G.spawn('lh_egg'..(kind and '_'..kind or ''),x,y,{side='still',calm=true})
  m.x,m.y=x,y m.z=World.z(x,y) m.extra=extra or 0 m.fx,m.fy=.707,.707 m.homeless=true
  return m
end
V.put=egg
local function away(m) if m and not m.dead then G.drop(m) m.dead=true end end
function V.warm()
  local h=G.hero
  if V.state() then G.say('You have a dragon already. This egg stays asleep.') return false end
  if V.heat then return false end
  if G.quiet<4 then G.say('Not in a fight.',C.BAD) G.sound('deny') return false end
  if h.mount then G.say('Get off your steed first.',C.BAD) G.sound('deny') return false end
  local kind,why=V.way()
  if not kind then G.open('say',{who='The egg',text={why}}) return true end
  local w=words[kind]
  G.open('say',{who='The egg',text={'It moves when you hold it '..w.way..'.','The heart that wakes here is a heart of '..w.name:lower()..'. An egg wakes one time.'},yes='Warm it here',ask=function() V.begin(kind) end})
  return true
end
function V.begin(kind)
  if V.state() or V.heat or G.count('dragon_egg')<1 then return end
  local h=G.hero
  V.heat={kind=kind,t=0,x=h.x,y=h.y,ship=h.ship,m=not h.ship and egg(nil,0) or nil}
  G.act(h,'kneel',1.2)
  G.say('Stay beside the egg until it is warm.',C.GOLD)
end
local function heat(dt)
  local q,h=V.heat,G.hero
  local far=q.ship and (h.ship~=q.ship) or not q.ship and (h.x-q.x)^2+(h.y-q.y)^2>2.4^2
  if far or h.hp<=0 or G.quiet<.5 then V.heat=nil away(q.m) G.say('The egg gets cold again. You take it with you.',C.BAD) return end
  local last=q.t
  q.t=q.t+dt
  local x,y,z=q.m and q.m.x or h.x,q.m and q.m.y or h.y,(q.m and q.m.z or h.z)
  local c=words[q.kind]
  if rnd()<dt*(4+q.t) then G.burst(x+rnd()*.6-.3,y+rnd()*.6-.3,z+4,1,q.kind=='fire' and 255 or q.kind=='frost' and 180 or q.kind=='storm' and 255 or 170,q.kind=='fire' and 150 or q.kind=='frost' and 230 or q.kind=='storm' and 230 or 230,q.kind=='fire' and 60 or q.kind=='frost' and 255 or 110,.5,V.mote) end
  if last<4 and q.t>=4 then
    G.sound('whelp_warm',h)
    if q.m then local e=egg(q.kind,1) e.x,e.y,e.z=q.m.x,q.m.y,q.m.z away(q.m) q.m=e G.act(e,'shake',.9) end
    G.say('The lines in the shell begin to glow.',c.hex)
  elseif last<8 and q.t>=8 then G.sound('whelp_warm',h) if q.m then G.act(q.m,'knock',1.5) end G.say('Something knocks, very softly.',c.hex) end
  if q.t>=V.WARM then
    V.heat=nil
    away(q.m)
    G.take('dragon_egg',1)
    C.state().dragon={kind=q.kind,stage=0,open=floor(G.clock+V.HATCH),fed=0,tricks={}}
    C.hand(G.item('warm_egg_'..q.kind))
    G.sound('rank') G.say('The egg is awake. It opens after two days. Your sleep counts too.',c.hex)
    G.hero.fame=G.hero.fame+10
  end
end
V.mote={up=26,life=1,fall=-14,size=2}
-- Use the warm egg: look at it, or let it open.
function V.look()
  local s=V.state()
  if not s then return false end
  local left=s.open-G.clock
  if left>0 then G.sound('whelp_warm',G.hero,.6) G.open('say',{who='The egg',text={words[s.kind].egg,'It opens in about '..hours(left)..'.'}}) return true end
  local h=G.hero
  if h.boat or h.wings or h.mount or G.quiet<4 or V.birth then G.say(h.mount and 'Get off your steed first.' or 'It needs firm ground and a quiet moment.',C.BAD) G.sound('deny') return false end
  if h.ship then G.say('It needs firm ground.',C.BAD) G.sound('deny') return false end
  G.open('say',{who='The egg',text={'It knocks, and it does not stop. Do you put it down?'},yes='Put it down',ask=function() V.hatch() end})
  return true
end
function V.hatch()
  local s=V.state()
  if not s or s.stage~=0 or V.birth then return end
  local m=egg(s.kind,2)
  V.birth={t=0,m=m}
  G.act(m,'knock',1.4) G.sound('whelp_knock',m)
end
local function birth(dt)
  local q=V.birth
  local s,m=V.state(),q.m
  if not s then away(m) V.birth=nil return end
  -- The hero left before the egg opened. The warm egg is still in the pack.
  if m.gone and q.t<5.75 then V.birth=nil G.say('You take the egg with you. It needs a quiet place.',C.BAD) return end
  local last=q.t
  q.t=q.t+dt
  if last<1.5 and q.t>=1.5 then G.act(m,'hatch',4.4) G.sound('whelp_crack',m) end
  if last<3.4 and q.t>=3.4 then G.sound('whelp_crack',m) end
  if last<5.75 and q.t>=5.75 then
    m.extra=3
    G.burst(m.x,m.y,m.z+8,26,255,236,170,1.7,V.mote) G.sound('whelp_hatch',m)
    s.stage=1
    for _,it in ipairs(G.hero.pack) do if it.id:sub(1,9)=='warm_egg_' then G.take(it.id,1) break end end
    local b=V.join(m.x,m.y)
    if b then b.extra=1 b.fx,b.fy=.707,.707 b.root=.9 b.hopT=0 G.act(b,'cheer',1.3) q.b=b end
  end
  if q.b and q.t<6.25 then local u=min(1,(q.t-5.75)/.43) q.b.hop=u<1 and 52*u*(1-u) or nil q.b.x,q.b.y=m.x+.55*u,m.y+.55*u q.b.z=World.z(q.b.x,q.b.y) elseif q.b then q.b.hop=nil end
  if last<8 and q.t>=8 then
    if G.count('dragon_shell')<1 then G.give('dragon_shell',1) end
    G.hero.fame=G.hero.fame+20
    if q.b then G.say('A small dragon of '..words[s.kind].name:lower()..' sits on your boot. It is yours, or you are its hero.',words[s.kind].hex)
    else G.say('A small dragon of '..words[s.kind].name:lower()..' looks at your beasts and flies to a nest near you. It comes when you have a place for it.',words[s.kind].hex) end
    G.sound('rank')
    G.open('dragon_name')
  end
  if q.t>16 then
    if q.b and not q.b.dead then q.b.extra=0 end
    m.alpha=max(0,floor(255*(17-q.t)))
    if q.t>=17 then away(m) V.birth=nil end
  end
end
-- Beside the hero -----------------------------------------------------------------------------------------------
-- The dragon comes to the hero at a place, or beside him. Return its body. Without room beside the hero it waits.
function V.join(x,y)
  local s=V.state()
  local h=G.hero
  if not s or s.stage<1 or V.record() then return end
  local mob=V.mobOf(s)
  if not x then x,y=G.place(h.x-h.fx*1.2,h.y-h.fy*1.2) end
  s.rest,s.away,s.waits=nil,nil,nil
  if s.stage==3 then
    local p=G.win(mob,V.name(s))
    p.hp=s.hp
    if h.y>=C.D.LAND or h.mount then return end
    local m=G.callPet(p,x,y)
    return m
  end
  -- Without a free place it waits in its nest, and it comes when there is one.
  if not G.hasPlace(mob) then s.rest,s.waits=floor(G.clock),true return end
  local p={mob=mob,name=V.name(s),hp=s.hp or X.creatures[mob].hp}
  h.pets[#h.pets+1]=p
  return G.callPet(p,x,y)
end
local function drop(p)
  local h=G.hero
  for i,q in ipairs(h.pets) do if q==p then table.remove(h.pets,i) return end end
  for i,q in ipairs(h.stable) do if q==p then table.remove(h.stable,i) return end end
  if h.steeds[p.mob]==p then G.lose(p) end
end
-- It takes off and flies home. rest is true when it was hurt.
function V.flee(m,sent)
  local s,p=V.state(),m.pet
  if not s or not p then return end
  if s.stage==3 and not sent then
    -- A large one rests among the steeds, as each steed does.
    if G.hero.steeds[p.mob]~=p then drop(p) G.hero.steeds[p.mob]=p end
    p.hp,p.rest=1,G.clock+V.REST
  else
    drop(p)
    s.hp=sent and m.hp or nil
    if sent then s.away=true else s.rest=floor(G.clock+V.REST) end
  end
  G.stopDeed(m)
  m.pet,m.steed,m.stay,m.fighter,m.target,m.wind,m.side,m.hold=nil,nil,nil,nil,nil,nil,'calm',nil
  m.hp=max(1,m.hp) m.leaves,m.fades,m.flown=G.time+1.5,nil,true
  m.ups=0
  G.act(m,'takeoff',1.2,nil,{move=true}) G.voice(m,'call',1,true) G.sound('wing_soft',m)
  if sent then G.say(V.name(s)..' flies home. Knock on the piece of the egg to call it.',words[s.kind].hex)
  else G.say(V.name(s)..' has had enough. It flies home and rests for one day.',C.BAD) end
  G.focusT=0
end
function V.send() local m=V.body() if m and m.pet and not m.steed then V.flee(m,true) return true end end
function V.call()
  local s=V.state()
  if not s or s.stage<1 then return false end
  local h=G.hero
  local p,list=V.record()
  if list=='stable' then G.say(V.name(s)..' is in a stable. The keeper gives it back.') return false end
  if p then local m=G.findPet(p) if m then m.stay=nil if dist(m,h)>4 then m.x,m.y=G.place(h.x+1,h.y+1) m.z=World.z(m.x,m.y) end return true end if s.stage==3 then return G.callSteed(p) end return false end
  if s.rest and s.rest>G.clock then G.say(V.name(s)..' rests at home for '..hours(s.rest-G.clock)..'.',C.BAD) G.sound('deny') return false end
  if s.stage<3 and not G.hasPlace(V.mobOf(s)) then G.say(G.noPlace(V.mobOf(s))..'. It waits at home.',C.BAD) G.sound('deny') return false end
  if h.boat or h.wings or h.ship then G.say('Come to firm ground first.',C.BAD) return false end
  local m=V.join()
  if m then V.lands(m) end
  return true
end
function V.lands(m) m.dropT=0 m.hop=70 G.act(m,'land',.9,.8) G.sound('wing_soft',m) end

-- Food, play and tricks ---------------------------------------------------------------------------------------------
-- The item of a food in the pack, or nil.
function V.has(f) for _,id in ipairs(f.ids) do if X.items[id] and (id=='gold' and G.hero.gold or G.count(id))>=f.n then return id end end end
function V.feed(f)
  local s,m=V.state(),V.body()
  if not s or not m then return false end
  local id=V.has(f)
  if not id then G.say('You need '..(f.n>1 and f.n..' ' or '')..f.food:lower()..'.',C.BAD) G.sound('deny') return false end
  if m.eatT then return false end
  if id=='gold' then G.hero.gold=G.hero.gold-f.n else G.take(id,f.n) end
  m.eatT=2.2 m.meal=f m.target=nil
  G.face(m,G.hero.x,G.hero.y)
  G.act(m,'eat',2.2) G.sound('eat',m)
  m.hp=min(m.max,m.hp+m.max*.4)
  return true
end
local function ate(m)
  local s,f=V.state(),m.meal
  m.meal=nil
  if not s then return end
  local today=C.day()
  if s.day~=today then s.day=today s.fed=(s.fed or 0)+1 end
  if f and not s.tricks[f.id] then
    s.tricks[f.id]=true
    m.deeds=V.deeds(s.kind,s.stage,s.tricks)
    G.say(V.name(s)..' '..f.learn,words[s.kind].hex) G.sound('whelp_trick',m) G.act(m,s.stage<3 and 'cheer' or 'greet',1.4)
    G.burst(m.x,m.y,m.z+14,12,255,220,140,1.3,V.mote)
  else G.voice(m,'call',.7) end
  if s.stage==1 and s.fed>=V.MIDDLE or s.stage==2 and s.fed>=V.LARGE then m.growT=1.6 end
end
-- It grows to the next size at the place where it stands.
function V.grow(m)
  local s,p=V.state(),m.pet
  if not s or not p or s.stage>=3 then return end
  local x,y,fx,fy=m.x,m.y,m.fx,m.fy
  drop(p)
  m.pet,m.dead=nil,true
  s.stage,s.hp=s.stage+1,nil
  G.burst(x,y,World.z(x,y)+14,40,255,236,180,2.2,V.mote) G.sound('whelp_grow',m) G.shake=min(1,G.shake+.2*s.stage)
  local b=V.join(x,y)
  if b then b.fx,b.fy=fx,fy G.act(b,s.stage==3 and 'roar' or 'cheer',1.3) end
  G.say(s.stage==3 and V.name(s)..' is large now, and it lowers its shoulder. It is your steed. Press '..G.key('r2')..' to ride it.' or V.name(s)..' has grown. It needs 2 places beside you now.',words[s.kind].hex)
  G.sound('rank') G.hero.fame=G.hero.fame+12
  if not b and s.stage==2 then G.say('It waits in its nest until you have 2 places for it.',C.GOLD) end
end
-- The developer mode gives a large dragon that knows each trick. A dragon that the hero has already grows, and it keeps its kind and its name.
function V.gift()
  local h=G.hero
  if V.heat then away(V.heat.m) V.heat=nil end
  if V.birth then away(V.birth.m) V.birth=nil end
  local s=V.state()
  if not s then s={kind='fire',name='Ember',open=0,fed=0,tricks={}} C.state().dragon=s end
  local p=V.record()
  if p and s.stage<3 then
    local m=G.findPet(p)
    drop(p) away(m) p=nil
  end
  s.stage,s.fed,s.hp,s.rest,s.away,s.waits=3,max(s.fed,V.LARGE),nil,nil,nil,nil
  for _,f in ipairs(V.foods) do s.tricks[f.id]=true end
  for _,k in ipairs(V.kinds) do local n=G.count('warm_egg_'..k) if n>0 then G.take('warm_egg_'..k,n) end end
  if G.count('dragon_shell')<1 then G.give('dragon_shell',1) end
  local mob=V.mobOf(s)
  if p then
    p.hp,p.rest=nil,nil
    local m=G.findPet(p)
    if m then m.hp,m.deeds=m.max,V.deeds(s.kind,3,s.tricks) end
    h.steed=h.steeds[mob] and mob or h.steed
  elseif h.boat or h.ship or h.cross or h.wings then G.win(mob,V.name(s))
  else V.join() end
  return V.name(s)..' is your steed. Press '..G.key('r2')..' to call it and to ride.'
end
function V.play()
  local m,s,h=V.body(),V.state(),G.hero
  if not m or m.eatT then return end
  local l=s.stage<3 and {'play','roll','leap','beg','cheer'} or {'greet','stretch','look'}
  G.face(m,h.x,h.y)
  local id=l[rnd(#l)]
  if id=='leap' then m.hopT=0 end
  G.act(m,id,id=='leap' and .8 or 1.8) G.voice(m,'call',.8)
  G.act(h,'cheer',.9) h.stam=min(h.maxStam,h.stam+20)
  G.burst(m.x,m.y,m.z+16,5,255,150,180,1,V.mote)
end
-- The idle movements of a young dragon that has time.
local idle={'look','scratch','play','roll','sneeze','sit','shake','beg'}
function V.step(m,dt)
  local s=V.state()
  if not s then return end
  local h=G.hero
  if m.dropT then
    m.dropT=m.dropT+dt
    local u=min(1,m.dropT/.8)
    m.hop=u<1 and 70*(1-u)*(1-u) or nil
    if u>=1 then m.dropT=nil end
    return true
  end
  if m.hopT then m.hopT=m.hopT+dt m.hop=m.hopT<.5 and 60*m.hopT/.5*(1-m.hopT/.5) or nil if m.hopT>=.5 then m.hopT,m.hop=nil,nil end return true end
  if m.sleepT then
    m.sleepT=m.sleepT-dt
    if m.sleepT<=0 or m.target or G.quiet<1 then m.sleepT,m.hold=nil,nil G.act(m,s.stage<3 and 'wake' or 'stretch',1.2) end
    return true
  end
  if m.eatT then m.eatT=m.eatT-dt if m.eatT<=0 then m.eatT=nil ate(m) end return true end
  if m.growT then m.growT=m.growT-dt if m.growT<=0 then m.growT=nil V.grow(m) end return true end
  if m.target then m.idleT,m.fought=nil,G.time return end
  local tricks=s.tricks
  if tricks.dance and m.fought and G.time-m.fought>2 and G.quiet>2 then
    m.fought=nil
    if dist(m,h)<9 then
      G.act(m,s.stage<3 and 'cheer' or 'greet',2) G.sound('whelp_trick',m)
      h.stam=min(h.maxStam,h.stam+h.maxStam*.4) if h.hp>0 then h.hp=min(h.max,h.hp+h.max*.08) end
      G.burst(h.x,h.y,h.z+18,10,255,210,140,1.2,V.mote)
      return true
    end
  elseif m.fought and G.time-m.fought>8 then m.fought=nil end
  m.workT=(m.workT or 25)-dt
  if m.workT<=0 then
    m.workT=70+rnd()*50
    if G.quiet>5 and dist(m,h)<8 and not h.mount and h.y<C.D.LAND then
      if tricks.nose and (not tricks.fetch or rnd()<.5) then
        local n=3+rnd(4*s.stage+4) h.gold=h.gold+n
        G.act(m,'scratch',1.4) G.word(m,'+'..n..' gold','ffda48') G.sound('coin',m) return true
      elseif tricks.fetch then
        local finds={'fish','feather','redcap','moonbell','berries'}
        local id=finds[rnd(#finds)]
        if G.give(id,1) then G.act(m,s.stage<3 and 'beg' or 'look',1.4) G.word(m,X.items[id].name,'e8f0ff') G.say(V.name(s)..' brings you something: '..X.items[id].name..'.') G.sound('pick',m) end
        return true
      end
    end
  end
  if not h.moving and G.quiet>4 and dist(m,h)<4 then
    m.idleT=(m.idleT or 2+rnd()*2)-dt
    if m.idleT<=0 and (m.pose or 0)<=0 then
      m.idleT=4+rnd()*5
      if s.stage<3 then local id=idle[rnd(#idle)] G.act(m,id,id=='sneeze' and .9 or 2) if id=='sneeze' then G.sound('whelp_sneeze',m) if tricks.breath and s.kind=='fire' then G.burst(m.x+m.fx*.5,m.y+m.fy*.5,m.z+6,5,255,170,70,1) end end
      else G.act(m,({'look','stretch','snort'})[rnd(3)],2.2) end
    end
  else m.idleT=nil end
end

-- The moments ----------------------------------------------------------------------------------------------------------
function V.game(g,kit,P)
  G,X,World=g,require 'data',require 'world'
  local lateT,told=0,{}
  local function clean() V.heat,V.birth,lateT=nil,nil,0 told={} V.chest=nil end
  G.on('reset',clean) G.on('new',clean)
  G.on('load',function(h)
    clean()
    local s=type(h.longhunt)=='table' and h.longhunt.dragon
    if s then
      -- A damaged table starts again as an egg, and nothing is lost.
      if type(s)~='table' or not words[s.kind] then h.longhunt.dragon=nil return end
      s.stage=max(0,min(3,floor(tonumber(s.stage) or 0))) s.tricks=type(s.tricks)=='table' and s.tricks or {} s.fed=tonumber(s.fed) or 0 s.open=tonumber(s.open) or 0 s.rest=tonumber(s.rest)
      if s.stage>0 and G.count('dragon_shell')<1 then G.give('dragon_shell',1) end
      if s.stage==0 and G.count('warm_egg_'..s.kind)<1 then G.give('warm_egg_'..s.kind,1) end
    end
  end)
  -- Eldorm leaves an egg until the hero has one. A body that nobody searched takes its egg away.
  local loot=G.lootOf
  function G.lootOf(m,...)
    if m.mob=='eldorm' and not V.state() and G.count('dragon_egg')<1 then G.hero.flags.drakes_egg=nil end
    return loot(m,...)
  end
  local function dress(m) local s=V.state() if s and V.of[m.mob] and m.pet then m.deeds=V.deeds(s.kind,V.of[m.mob].stage,s.tricks) end end
  G.on('spawn',dress)
  G.on('update',function(dt)
    if V.heat then heat(dt) end
    if V.birth then birth(dt) end
    lateT=lateT-dt
    if lateT>0 then return end
    lateT=2
    local s=V.state()
    if not s then return end
    local h=G.hero
    if s.stage==0 then
      if G.clock>=s.open and not told.open then told.open=true G.sound('whelp_knock',h) G.say('The egg in your pack knocks. Put it down on firm ground.',words[s.kind].hex) end
      return
    end
    -- It comes back by itself after its rest.
    if s.rest and s.rest<=G.clock and not s.away and h.hp>0 and not h.shade and h.y<C.D.LAND and not h.boat and not h.wings and not h.ship and G.quiet>3 and not V.record() then
      if s.stage==3 or G.hasPlace(V.mobOf(s)) then
        local waits=s.waits
        s.hp=nil
        local m=V.join() if m then V.lands(m) G.say(V.name(s)..(waits and ' found a place beside you.' or ' is back, and it is well again.'),words[s.kind].hex) end
      elseif not told.room then told.room=true G.say(V.name(s)..(s.waits and ' waits in its nest. ' or ' is well again. ')..G.noPlace(V.mobOf(s))..'.',C.GOLD) end
    end
    -- A nose for gold knows the way to the closest chest.
    V.chest=nil
    local m=V.body()
    if m and s.tricks.nose then
      local bx,by,best=nil,nil,1e9
      local x0,y0,x1,y1=World.bounds(h.x,h.y)
      for y=max(y0+1,floor(h.y)-18),min(y1-1,floor(h.y)+18) do for x=max(x0+1,floor(h.x)-18),min(x1-1,floor(h.x)+18) do
        local i=y*C.D.W+x
        local th=World.thing[i]
        if th>0 and C.D.things[th].use=='chest' and World.build[i]==0 and not G.openChests[i] then local d=(x-h.x)^2+(y-h.y)^2 if d<best then best,bx,by=d,x,y end end
      end end
      if bx then
        V.chest={x=bx+.5,y=by+.5}
        local k=by*C.D.W+bx
        if best>16 and V.smelt~=k then V.smelt=k G.word(m,'Gold','ffda48') G.act(m,'look',1.4) G.say(V.name(s)..' smells a chest. Look at your map.',C.GOLD) end
      end
    end
  end)
  -- The light of a young one that ate moonbells, and of the egg.
  local Models
  local pale={r=200,g=230,b=255,size=96}
  G.on('scene',function(_,draw)
    Models=Models or require 'models'
    local q=V.heat and V.heat.m or V.birth and V.birth.m
    if q and not q.dead and Models.dragon_egg.light then local l=Models.dragon_egg.light(q) if l then draw.lamp(q.x,q.y,q.z+6,l) end end
    local s=V.state()
    if s and (s.stage==1 or s.stage==2) then
      for i=1,#G.mobs do local m=G.mobs[i]
        if m.pet and V.of[m.mob] and not m.dead then
          local l=Models.hatchling.light and Models.hatchling.light(m)
          if l then draw.lamp(m.x,m.y,m.z+8,l) end
          if s.tricks.lamp and G.night() then draw.lamp(m.x,m.y,m.z+10,V.pale) end
        end
      end
    end
  end,0.15)
  V.pale={210,232,255,104}
end
function V.acts(M,kit)
  -- Its place in the night is beside the bed.
  local sleep=M.sleep
  function M.sleep(...)
    local before=G.clock
    local r=sleep(...)
    if G.clock~=before then
      local s,m=V.state(),V.body()
      if s and m and not m.steed and m.pet then
        local h=G.hero
        local x,y=G.place(h.x+.9,h.y+.4,m.r)
        m.x,m.y=x,y m.z=World.z(x,y) m.fx,m.fy=.707,.707 m.target=nil
        m.hold,m.sleepT='sleep',5
        G.say(V.name(s)..' slept beside your bed. It takes more of the blanket each night.',words[s.kind].hex)
      end
    end
    return r
  end
  -- Nobody sets the dragon free. It goes home, and it waits for the call.
  local free=M.setFree
  function M.setFree(p,...)
    if p and V.of[p.mob] and V.state() then
      local m=G.findPet(p)
      if m and m.pet and not m.steed then V.flee(m,true) else G.say(V.name()..' does not go. It looks at you until you laugh.',C.GOLD) end
      return
    end
    return free(p,...)
  end
end

-- Windows -----------------------------------------------------------------------------------------------------------------
function V.ui(U,kit)
  local make=U.make
  local white,dim='f0e8f8','a89cc0'
  local pet=make.pet
  make.pet=function(m,...) if m and V.of[m.mob] and V.state() then return make.dragon() end return pet(m,...) end
  local function look(s) return G.look(s.stage==0 and 'dragon_egg_'..s.kind or V.mobOf(s)) end
  make.dragon=function()
    local s=V.state()
    if not s then return make.say{who='The egg',text={'Nothing answers.'}} end
    local w={title=V.name(s),width=330,height=214,split=.44}
    w.status=function() return words[s.kind].name..', '..({'small','young','large'})[max(1,s.stage)] end
    w.rows=function()
      local m,l=V.body(),{}
      if m then
        if not m.steed then l[#l+1]={text=m.stay and 'Follow me' or 'Stay here',id='stay'} else l[#l+1]={text='Ride',id='ride',right=U.key('r2')} end
        l[#l+1]={text='Feed',id='feed'} l[#l+1]={text='Play',id='play'}
      elseif not G.hero.mountPet or G.hero.mountPet~=V.record() then l[#l+1]={text='Call it',id='call',right=s.rest and s.rest>G.clock and 'rests '..hours(s.rest-G.clock) or nil,rc=C.BAD} end
      l[#l+1]={text='Tricks',id='tricks'}
      l[#l+1]={text='Give it a name',id='name'}
      if m and not m.steed then l[#l+1]={text='Send it home',id='home'} end
      l[#l+1]={text='All your beasts',id='all'}
      return l
    end
    w.detail=function(r)
      local p=V.record()
      local m=V.body()
      local l={{V.name(s),words[s.kind].hex}}
      if m then l[#l+1]={'Health '..floor(m.hp)..' of '..m.max} end
      if s.stage<3 then
        local need=(s.stage==1 and V.MIDDLE or V.LARGE)-s.fed
        l[#l+1]={need>0 and 'It grows after food on '..need..(need==1 and ' more day.' or ' more days.') or 'Feed it, and it grows.'}
        l[#l+1]={s.day==C.day() and 'It has eaten today.' or 'It is hungry today.',s.day==C.day() and C.GOOD or C.GOLD}
      else l[#l+1]={'It flies faster than each other steed.',C.GOOD} end
      if r.id=='tricks' then
        l={{'Tricks',C.GOLD}}
        for _,f in ipairs(V.foods) do l[#l+1]={(s.tricks[f.id] and f.trick or f.food)..': '..(s.tricks[f.id] and f.text or 'not tried yet'),s.tricks[f.id] and white or dim} end
      elseif r.id=='home' then l[#l+1]={'It flies home. Knock on the piece of the egg to call it.',dim} end
      return l
    end
    w.paint=function(r,x,y,wide) if r.id=='tricks' then return 0 end return require 'book'.picture('dragon',look(s),x,y,wide,66) end
    w.lively=1/20
    w.act=function(r)
      local m=V.body()
      if r.id=='stay' then if m then m.stay=not m.stay m.target=nil G.sound('select') end
      elseif r.id=='ride' then U.stack={} G.callSteed(m and m.pet or V.record()) return
      elseif r.id=='feed' then U.open('dragon_food') return
      elseif r.id=='play' then V.play()
      elseif r.id=='call' then if not V.call() then return end
      elseif r.id=='name' then U.open('dragon_name') return
      elseif r.id=='home' then V.send()
      elseif r.id=='all' then U.open('beasts',V.record()) return
      else return end
      return 'close'
    end
    return w
  end
  make.dragon_food=function()
    local s=V.state()
    local w={title='Food for '..V.name(s),width=330,height=190,split=.44}
    w.rows=function()
      local l={}
      for _,f in ipairs(V.foods) do
        local id=V.has(f)
        local n=0 for _,q in ipairs(f.ids) do if X.items[q] then n=n+(q=='gold' and G.hero.gold or G.count(q)) end end
        l[#l+1]={text=(f.n>1 and f.n..' ' or '')..f.food,food=f,icon=X.items[id or f.ids[1]].icon,c=id and white or dim,right=n>999 and '999' or tostring(n),rc=id and C.GOOD or dim}
      end
      return l
    end
    w.detail=function(r)
      local f=r.food
      local known=s.tricks[f.id]
      return {{f.food,C.GOLD},{known and 'It knows this trick: '..f.trick..'.' or 'It has never tried this. A new food teaches a trick.',known and C.GOOD or white},{known and f.text or 'Food heals it too.',dim}}
    end
    w.act=function(r) if V.feed(r.food) then U.stack={} end end
    return w
  end
  local list=0
  make.dragon_name=function()
    local s=V.state()
    local w={title='A name for your dragon',width=320,height=206,split=.46}
    local shown=10
    w.rows=function() local l={} for i=1,shown do local n=V.names[(list*shown+i-1)%#V.names+1] l[i]={text=n,name=n} end return l end
    w.detail=function(r) return {{r.name,words[s.kind].hex},{s.name and 'It listens to '..s.name..' now.' or 'It has no name yet. It looks at your mouth.'},{'You can choose another name later.',dim}} end
    w.paint=function(r,x,y,wide) return require 'book'.picture('dragon',look(s),x,y,wide,62) end
    w.lively=1/20
    w.hints={{'a','Give this name'},{'x','Other names'},{'b','Later'}}
    w.act=function(r,b)
      if b=='x' then list=(list+1)%2 w.list=nil G.sound('move') return end
      if b=='a' then
        s.name=r.name
        local p=V.record() if p then p.name=r.name local m=G.findPet(p) if m then m.name=r.name end end
        G.say('It is '..r.name..'. It seems to agree.',words[s.kind].hex) G.sound('rank')
        return 'close'
      end
    end
    return w
  end
  local goals=U.goals
  if goals then function U.goals(...)
    local l=goals(...)
    local q=V.chest
    if q and V.state() and World.together(q.x,q.y,G.hero.x,G.hero.y) then l[#l+1]={x=q.x,y=q.y,name='Gold, says '..V.name(),c='ffda48'} end
    return l
  end end
end
return V
