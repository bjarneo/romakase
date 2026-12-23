-- Beasts to ride: the creatures that carry the hero, how he wins each one, and what its rider feels.
-- taming.lua has the rules of the kneel, and riding.lua has the rules of the call and the saddle.
-- hero.flags of this pack: steeds_bear is the number of finished jobs for the bear of Whitepike, steeds_shy is the day on which the
-- unicorn ran away, steeds_uneasy tells that the hero has read its warning, and steeds_hunter tells that no beast kneels for him.
local A={down={}}           -- down gives the name of the look without a steed for the options of a look with one.

-- The cloths of the stable. hero.steeds[mob].cloth holds the number of a row, so a new one goes to the end.
local cloths={
  {name='Red',c=0x9e2b34,trim=0xe8b84a,price=60},
  {name='Blue',c=0x2d4f8e,trim=0xdfe6f2,price=60},
  {name='Green',c=0x2f6a46,trim=0xd8c070,price=60},
  {name='White',c=0xe4dfd2,trim=0x3f6fae,price=90},
  {name='Violet',c=0x4a2a62,trim=0xe0c060,price=90},
  {name='Gold',c=0xd09a2c,trim=0x7a2230,price=140}
}
local HONOUR,LEAST=120,60    -- The honour that a unicorn asks for, and the one below which it leaves its rider.
local BEAR=4                 -- The town with the jobs for the white bear: Whitepike.
A.honour,A.least,A.bear=HONOUR,LEAST,BEAR

-- Rows -------------------------------------------------------------------------------
function A.data(X,kit)
  local C,mob=X.creatures,kit.mob
  X.cloths=cloths
  local function mount(id,name,speed,o) o.id,o.name,o.speed=id,name,speed X.mounts[#X.mounts+1]=o return #X.mounts end
  -- from tells the player where he finds the mount.
  local from={horse='Tame a Wild Horse on the plains, or buy one at a stable.',wolf='Dire Wolves hunt in the northern woods and in the Elder Weald.',
    boar='War Boars live in the woods. An orc rider leaves his when he falls.',nightmare='They run in the Blight. The Pale Knight rides one at night.'}
  for _,q in ipairs(X.mounts) do q.from=from[q.id] end
  C.white_bear.ride=mount('bear','White Bear',1.5,{steady=true,step='step_paw',gift='Cold and a heavy pack do not slow you.',from='White Bears live in Frostmark. Whitepike has work for a friend of bears.'})
  mob('great_wolf','Great Wolf',140,13,22,6,4.8,1,1.6,8,0,'hunter',{drops={{'hide',5,9}},tame=74,size=3,places=2,xp=48,voice='wolf',pitch=.84,step='step_paw'})
  C.great_wolf.ride=mount('great_wolf','Great Wolf',1.72,{pack=1.15,step='step_paw',gift='Your pets bite 15 percent harder.',from='It leads a pack in Frostmark and in the Elder Weald.'})
  C.stag.look='great_stag'
  C.stag.ride=mount('great_stag','Great Stag',1.4,{light=true,gentle=true,step='hoof',gift='Plants do not slow it, and prey stays calm.',from='Great Stags stand in the woods. Sneak close to one, or fight it.'})
  -- A creature with peace fights nobody, so it has no deeds and it is never a pet.
  mob('unicorn','Unicorn',160,8,14,4,6.4,1.1,1.5,0,0,'calm',{size=3,xp=60,peace=true,voice='horse',pitch=1.2,step='hoof',light={214,220,255,46},
    accept='Touch the mane',greets={'I ask for nothing.','You are safe with me.'},accepts='The Unicorn carries you from now on. Keep your honour.'})
  C.unicorn.ride=mount('unicorn','Unicorn',1.7,{heal=2,step='hoof',gift='It heals you after a fight and cures poison.',from='The Antler Ring, at sunrise. Bring an honour of '..HONOUR..', and walk slowly.'})
  C.great_wolf.deeds={{id='pounce',act='pounce',form='circle',from='target',track=true,r=1.5,leap=24,time=1.15,rest=.9,wait=6,near=2,far=6.5,dmg=2.4,push=1.2,throw=true,sound='growl'},
    {id='rend',act='sweep',form='cone',r=2.3,half=.95,time=.95,rest=.5,wait=5,far=2.2,cut=-3,shape=false,dmg=2},
    {id='howl',act='howl',call='wolf',n=1,away=9,most=2,below=.75,time=.8,rest=.6,wait=14,far=9,sound='growl'}}
  -- Riders.
  mob('orc_rider','Orc Rider',130,11,20,8,4.4,1.2,2,9,45,'foe',{size=3,gear=.3,drops={{'meat',1,3},{'bandage',1,3,.5}},xp=52,voice='orc',pitch=.92,step='hoof'})
  C.orc_rider.deeds={{id='spear',act='charge',form='line',r=9,half=.6,charge=14,time=1.05,rest=1.1,wait=6,near=2.5,far=9,share=1.6,dmg=2.4,push=1.8,throw=true,sound='growl'},
    {id='sweep',act='sweep',form='cone',r=2.5,half=.9,time=1,rest=.6,wait=5,far=2.4,cut=2,shape=false,dmg=1.8,push=.7},
    {id='tusks',act='heavy',form='circle',from='ahead',r=1.3,time=1.1,rest=.7,wait=7,far=2.3,dmg=2.1,push=1}}
  mob('pale_knight','The Pale Knight',560,19,32,14,4.7,1.3,2.2,11,240,'foe',{size=3,dead=true,fire=2,gear=1,gifts=1,xp=170,voice='ghost',pitch=.7,step='hoof',joust=true,phases={.5},
    boss={days=4,title='Rider of the Blight',away='No hoofs ring over the Blight for %s of play.',again='The Pale Knight rides again.'},light={120,235,190,54},drops={{'bonedust',3,6},{'emberbloom',2,5}}})
  -- opens is the phase that begins with this deed.
  C.pale_knight.deeds={{id='lance',act='charge',form='line',r=12,half=.65,kind='shadow',charge=17,time=1.2,rest=1.4,wait=5,near=3,far=12,share=2.4,dmg=2.3,push=2.2,throw=true,sound='growl'},
    {id='hooves',act='rear',form='circle',r=2.4,kind='fire',time=1.05,rest=.9,wait=6,far=2.6,dmg=1.7,push=1.2},
    {id='sweep',act='sweep',form='cone',r=2.8,half=1,time=1.05,rest=.6,wait=5,far=2.7,cut=2,shape=false,dmg=1.7,push=.8},
    {id='graves',act='raise',form='circle',n=5,spread=2.9,each=.18,r=1.3,kind='shadow',time=1.05,rest=.9,wait=9,below=.75,near=1.5,far=10,dmg=1.4,sound='cast'},
    {id='call',act='raise',opens=2,call='skeleton',n=2,most=2,below=.5,time=1,rest=.8,wait=20,far=14,words={'Ride with me!','Up, all of you!'},sound='growl'}}
  -- Words ------------------------------------------------------------------------------
  local function say(l,t) for _,s in ipairs(t) do l[#l+1]=s end end
  say(X.rumours,{'A beast that is almost beaten kneels. Go to it with an open hand, and it can become your friend.',
    'Each try makes a beast more sure of you. The twelfth try never fails.',
    'A good steed hears its whistle from each corner of the realm.',
    'A white horse with one horn stands in The Antler Ring at sunrise. It fears riders, runners and thieves.',
    'Orc riders circle the camps. Knock the orc from the saddle, and his boar kneels to you.',
    'On each third night, a pale rider crosses the Blight. His horse burns the grass.',
    'The wolves of a great wolf run when their leader kneels.',
    'Whitepike has work for a friend of bears. Read the notice board.',
    'Two hearts beat in a joust. The one who strikes first breaks the lance.',
    'The first blow after a run in the saddle hurts half as much again.'})
  say(X.talk.folk,{'My uncle whistled for his horse. It came through the wash house.','I saw a wolf kneel once. The hunter cried more than the wolf did.','A unicorn? In this weather? Only before breakfast, they say.',
    'The bear of Whitepike eats fish from the nets. Nobody has told it to stop.','Never ride toward a dragon. The horse is right to refuse.'})
  say(X.talk.guard,{'Steeds wait outside the houses. The floor is new.','Pale rider last night. We kept the gate shut and the candles lit.','An orc on a boar needs a long line to charge. Step out of it.'})
  say(X.talk.adventurer,{'Hit them from the saddle, then turn. It never gets old.','When a big one lifts its club, a rider should be somewhere else.','My steed fell at the ford. A good sleep, and it was well again.','Hold your blade when a beast kneels. Put out your hand.'})
  -- The stable keeper answers with all of these. {r2} becomes the name of the button.
  X.talk.stable={'A beaten beast kneels. Go to it with an open hand. Leave the blade out of the talk.','A beast that can carry you is a steed. Whistle with {r2}, and it comes. I have never learned how it hears that.',
    'Take a short run before the first blow. It hurts half as much again.','When a giant lifts his club, be somewhere else. He throws riders like turnips.','A steed that falls wants one day of rest. Your sleep counts too.','And buy a cloth. Any beast looks like a noble in white.'}
  X.book=X.book or {}
end

-- Looks ---------------------------------------------------------------------------------
-- The job that draws the beasts adds the final looks before this pack. Until then, a present figure stands in.
function A.cast(add,C)
  local function copy(o,p) local q={} for k,v in pairs(o) do q[k]=v end if p then for k,v in pairs(p) do q[k]=v end end return q end
  local function stand(name,like,p) if not C[name] then local q=C[like] add(name,q.model,copy(q.o,p),q.w,q.h) end end
  stand('great_wolf','dire_wolf',{c=0xb9c2d4,belly=0xeef2fa,crest=0x7c88a4,eye=0x7ae0ff,k=1.24})
  stand('great_stag','stag',{k=1.22})
  stand('unicorn','horse',{c=0xf4f2fa,belly=0xe2deee,crest=0xd6c8f0,mane2=0xd6c8f0,sock=0xffffff})
  local M=C.mounts
  local leather={saddle=0x6a4128}
  M.bear=M.bear or copy(C.white_bear.o,leather)
  M.great_wolf=M.great_wolf or copy(C.great_wolf.o)
  M.great_stag=M.great_stag or copy(C.great_stag.o,leather)
  M.unicorn=M.unicorn or copy(C.unicorn.o,leather)
  if not C.orc_rider then add('orc_rider','human',copy(C.orc.o,{weapon='spear',shape='pike',metal=0xb8bcc8,mount=M.boar}),76,84) end
  if not C.pale_knight then
    add('pale_knight','human',copy(C.knight.o,{skin=0xd8dccc,shirt=0x39404e,legs=0x2a2f3a,sleeve=0x39404e,greave=0x5c6678,cloak=0x1f2c33,helmc=0x7c8a96,pauldron=0x7c8a96,chest=0x6a7684,rim=0x8affd0,
      shield=0x26343a,weapon='spear',shape='pike',metal=0x9affd8,eye=0x7affc8,mount=M.nightmare}),84,92)
  end
  -- A rider that falls leaves his steed, so his body lies alone. Each kind of rider has its own body.
  for _,name in ipairs{'orc_rider','pale_knight'} do
    local list={name}
    for _,v in ipairs(C[name].others or {}) do list[#list+1]=v end
    for _,v in ipairs(list) do
      local q=C[v]
      local o=copy(q.o)
      o.mount=nil
      A.down[q.o]=v..'_down'
      add(v..'_down',q.model,o,60,60)
    end
    -- The steed that stays has the armour of its rider until the hero takes it.
    if not C[name..'_beast'] then add(name..'_beast',C[name].o.mount.model or 'beast',copy(C[name].o.mount),64,64) end
  end
end

-- Rules -------------------------------------------------------------------------------------
function A.game(G,kit)
  local World,X,Sky,D=require 'world',require 'data',require 'sky',require 'defs'
  local C,P,LAND=X.creatures,World.places,D.LAND
  local floor,min,max,sqrt,sin,cos,pi,rnd=math.floor,math.min,math.max,math.sqrt,math.sin,math.cos,math.pi,math.random
  local dist,walk,face,threat=kit.dist,kit.walk,kit.face,kit.threat
  local gold,red,green='ffda48','ff6a7a','9cde66'

  -- The pages of the Book of Deeds. The page of the mounts shows each mount of the game that a creature carries.
  local page={id='mounts',name='Mounts',rows={}}
  for i,q in ipairs(X.mounts) do
    if q.mob then
      page.rows[#page.rows+1]={id=q.mob,name=q.name,mount=i,text=q.from or 'Somebody in the realm knows this beast.',gift=q.gift,have=function(h) return h.steeds[q.mob]~=nil end,
        own=function(h) local p=h.steeds[q.mob] return p.rest and G.steedName(p)..' rests for '..G.restLeft(p)..'.' or h.steed==q.mob and 'It comes when you press '..G.key('r2')..'.' or 'It waits for your choice.' end,
        verb=function(h) return h.steed~=q.mob and 'Choose' end,
        act=function(h) h.steed=q.mob G.sound('equip') G.say(G.steedName(h.steeds[q.mob])..' is your steed now.',gold) end,
        mark=function(h) return h.steed==q.mob end}
    end
  end
  table.insert(X.book,1,page)

  -- The great wolf ---------------------------------------------------------------------
  -- Its wolves fight for their leader. They run when it kneels or falls.
  local kin={wolf=true,frost_wolf=true}
  local function scatter(m)
    local some
    for _,q in ipairs(G.mobs) do
      if kin[q.mob] and not (q.dead or q.pet or q.yield or q.champion) and dist(q,m)<16 then
        G.stopDeed(q)
        q.fear,q.meek,some=2.5+rnd()*1.5,90,true
        q.target,q.angry,q.wind,q.hail=nil,nil,nil,nil
      end
    end
    if some then G.say('The pack runs without its leader.',green) end
  end
  G.on('kneel',function(m) if m.mob=='great_wolf' then scatter(m) end end)
  G.on('kill',function(m) if m.mob=='great_wolf' and not m.pet then scatter(m) end end)
  -- In the north, frost wolves follow it.
  local snowy={}
  for i,row in ipairs(C.great_wolf.deeds) do local q=row if row.call then q={} for k,v in pairs(row) do q[k]=v end q.call='frost_wolf' end snowy[i]=q end
  local north
  for i,r in ipairs(P.regions) do if r.name=='Frostmark' then north=i end end
  G.on('spawn',function(m) if m.mob=='great_wolf' and not m.pet and World.region[World.at(m.x,m.y)]==north then m.deeds=snowy end end)

  -- The unicorn ------------------------------------------------------------------------------
  local function today() return floor(G.clock/1440) end
  local function sunrise() local rise=Sky.sun(G.clock) local t=G.hour() return t>rise-1 and t<rise+2.5 end
  function G.gates.dawn() local h=G.hero return sunrise() and not h.steeds.unicorn and h.flags.steeds_shy~=today() end
  local shine={up=30,life=1,fall=-10,size=2}
  local function glitter(m,n) G.burst(m.x,m.y,m.z+16,n,226,226,255,1.2,shine) end
  -- It leaves for this sunrise.
  local function flees(m,text)
    if m.leaves then return end
    m.leaves,m.hold,m.yield,m.fades=true,nil,nil,true
    G.hero.flags.steeds_shy=today()
    G.voice(m,'call',.8,true)
    if text then G.say(text,'c8b4f0') end
  end
  function C.unicorn.harm(m,_,source)
    -- No blow reaches it. A blow of the hero costs honour, and it runs.
    glitter(m,16)
    if not m.leaves and source==G.hero then G.hero.honour=G.hero.honour-12 G.say('The wild remembers that.',red) end
    flees(m,'The blow meets only light. The Unicorn is gone for this day.')
    return 0
  end
  function C.unicorn.update(m,dt)
    local h=G.hero
    if not sunrise() then flees(m,dist(m,h)<16 and 'The sun is up. The Unicorn goes back to the woods.') return true end
    local d=dist(m,h)
    if d>14 or h.shade or h.hp<=0 then m.wary=0 return false end
    m.wx=nil
    if not m.seen then
      m.seen=true
      G.say('A Unicorn lifts its head. Walk slowly with '..G.key('l2')..', and it may wait for you.','c8b4f0')
      G.voice(m,'blow',.7,true)
    end
    -- It steps back from a noise one time. The second noise is one too many.
    if (m.shyT or 0)>0 then
      m.shyT=m.shyT-dt
      walk(m,m.x-h.x,m.y-h.y,3.2,dt)
      return true
    end
    face(m,h.x,h.y)
    local loud=h.mount and 1.6 or (h.moving and not h.sneak or (h.roll or 0)>0 or G.quiet<1) and 1 or 0
    if loud>0 and d<9 then
      m.wary=(m.wary or 0)+dt*loud*(d<5 and 2 or 1)
      if m.wary>.8 then
        m.wary=0
        if m.warned then flees(m,h.mount and 'The Unicorn does not trust a rider. It is gone for this day.' or 'Too fast. The Unicorn is gone for this day.')
        else
          m.warned,m.shyT=true,.9
          G.word(m,'Slowly','d8c8ff') G.voice(m,'hurt',.6,true)
          G.say(h.mount and 'It steps back. Get off your steed first.' or 'It steps back. Sneak with '..G.key('l2')..' to walk slowly.','c8b4f0')
        end
      end
    else m.wary=max(0,(m.wary or 0)-dt*.5) end
    if d<4.5 and h.honour<HONOUR then
      flees(m,('The Unicorn looks into your heart and leaves. Your honour is %d, and it asks for %d.'):format(floor(h.honour),HONOUR))
    elseif d<2.3 and not h.mount and h.sneak then
      m.free,m.fades=true,true
      G.bow(m,45)
      glitter(m,26) G.sound('rank') G.voice(m,'blow',.8,true)
      G.say('The Unicorn kneels before you.',gold)
    end
    return true
  end
  -- It follows honour. A hero who loses his honour loses the unicorn too.
  local function farewell(p)
    local h=G.hero
    G.lose(p)
    h.flags.steeds_uneasy=nil
    local m=G.findPet(p)
    if m then
      m.pet,m.steed,m.calm,m.comes=nil,nil,nil,nil
      m.side,m.look='calm',G.look(m.def.look)
      flees(m)
    end
    G.sound('deny') G.say('Your honour is gone, and the Unicorn goes with it.',red)
  end

  -- The riders ---------------------------------------------------------------------------------------
  -- An orc rider circles his camp. A spear needs a long way, so he keeps outside the tents.
  local function patrol(m)
    local s=m.spawner
    if not s then return end
    local camp=m.camp
    if not camp then
      -- The camp is the closest place with a name.
      local best=20*20
      for _,q in ipairs(P.sites) do local d=(q.x-m.x)^2+(q.y-m.y)^2 if d<best then best,camp=d,q end end
      camp=camp or s
      m.camp,m.around,m.lap=camp,rnd()<.5 and 1 or -1,floor(math.atan2(m.y-camp.y,m.x-camp.x)/(pi/5)+.5)
    end
    if not m.wx then
      m.lap=m.lap+m.around
      local a=m.lap*pi/5
      -- The circle comes closer where a tree stands in the way.
      for r=9.5,6.5,-.5 do
        local x,y=camp.x+.5+cos(a)*r,camp.y+.5+sin(a)*r
        if World.clear(x,y,m.r+.1) then m.wx,m.wy=x,y break end
      end
    end
    m.ai,m.run=2,2.7
  end
  function C.orc_rider.update(m) if not m.target then patrol(m) end return false end
  -- A rider falls, and his steed stays. It kneels and takes each hero. With such a steed already, the hero lets it run.
  local function unseat(m,mob,mine,text)
    m.look,m.figure=G.look(A.down[m.look.o] or m.mob..'_down'),nil
    if m.champion then m.look=G.grow(m.look,1.2) end
    local q=G.spawn(mob,m.x,m.y,{alert=0})
    q.fx,q.fy,q.look=m.fx,m.fy,G.look(m.mob..'_beast')
    if mine and not G.hero.steeds[mob] then
      q.free,q.met=true,true
      G.bow(q,60)
      G.say(text,gold)
    else q.leaves=true end
    return q
  end
  G.on('kill',function(m,_,mine)
    if m.mob=='orc_rider' then unseat(m,'war_boar',mine,'The War Boar stands alone. It kneels, and it takes you as you are.')
    elseif m.mob=='pale_knight' then unseat(m,'nightmare',mine,'The Nightmare kneels. Its fire is yours, if you take the reins.') end
  end)

  -- The Pale Knight rides on each third night, at one of the places in the Blight. A night has one number until noon.
  local spots
  local function night() return floor((G.clock+720)/1440) end
  function G.gates.pale(s)
    if not spots then spots={} for _,q in ipairs(P.spawns) do if q.k=='pale_knight' then spots[#spots+1]=q end end end
    local n=night()
    return G.night() and n%3==0 and spots[floor(n/3)%#spots+1]==s
  end
  -- In the second half of the fight he charges again and again.
  local furious={}
  for i,row in ipairs(C.pale_knight.deeds) do local q=row if row.charge then q={} for k,v in pairs(row) do q[k]=v end q.wait,q.time,q.share=4,1.05,3 end furious[i]=q end
  G.on('phase',function(m) if m.mob=='pale_knight' then m.deeds=furious G.say('The Pale Knight spurs his steed.','ffb46a') G.voice(m,'call',1,true) G.act(m,'roar',.9) end end)
  -- A rider who strikes him first in his charge breaks the lance.
  function C.pale_knight.harm(m,amount,source,o)
    local h,q=G.hero,m.deed
    if source==h and h.mount and not o.soft and (h.run or 0)>=G.RUSH and q and q.row.charge and not q.done then
      m.stun=2.6
      G.word(m,'Lance broken',gold) G.sound('brace',m) G.sound('boom',m) G.shake=min(1,G.shake+.4)
      G.burst(m.x,m.y,m.z+22,22,190,255,226,2.4,{up=46,life=.7})
      return amount*1.6
    end
    return amount
  end
  local heard
  local function hoofs()
    local h=G.hero
    local n=night()
    if heard==n or not G.night() or n%3~=0 or not G.bossReady('pale_knight') or h.y>=LAND then return end
    local r=P.regions[World.region[World.at(h.x,h.y)]]
    if r and r.name=='The Blight' then heard=n G.say('Cold hoofs ring over the Blight tonight.','a8f0d0') G.sound('thunder',nil,.35,.7) end
  end

  -- What a rider feels --------------------------------------------------------------------------------------
  -- The hoofs of a nightmare leave fire. Each flame burns for 2 seconds and hurts the foes that touch it.
  local COUNT,LIFE,GAPS=22,2,1.05
  local trail,nextOne,way,tick={},1,0,0
  for i=1,COUNT do trail[i]={t=0,x=0,y=0,z=0,s=1,v=i} end
  A.trail=trail
  local burn={up=34,life=.6,fall=20,size=2}
  local function hoofFire(h,dt)
    way=way+(h.pace or 0)*dt
    if way<GAPS then return end
    way=0
    local i=World.at(h.x,h.y)
    if World.terrain[i]<=D.t.water or World.build[i]>0 then return end
    local f=trail[nextOne]
    nextOne=nextOne%COUNT+1
    -- The flames stand left and right of the way in turn, as the hoofs do.
    local s=nextOne%2==0 and .16 or -.16
    f.t,f.x,f.y,f.s=LIFE,h.x-h.fx*.45-h.fy*s,h.y-h.fy*.45+h.fx*s,.62+rnd()*.3
    f.z=World.z(f.x,f.y)
    G.burst(f.x,f.y,f.z+3,1,255,150,60,.6,burn)
  end
  local function burnFoes(dt)
    local alive
    for i=1,COUNT do local f=trail[i] if f.t>0 then f.t=f.t-dt alive=true end end
    tick=tick-dt
    if not alive or tick>0 then return end
    tick=.35
    local h=G.hero
    local n=5+h.skills.taming*.05
    for k=#G.mobs,1,-1 do
      local m=G.mobs[k]
      if m and not m.dead and not m.pet and threat(m) then
        local r=.62+(m.wide or 0)
        for i=1,COUNT do
          local f=trail[i]
          if f.t>0 and (m.x-f.x)^2+(m.y-f.y)^2<r*r then G.hurt(m,n,h,{magic=true,fire=4,soft=true}) break end
        end
      end
    end
  end
  local flame={255,112,36,34,fire=true}
  G.on('scene',function(_,draw)
    local R=package.loaded.render
    if not R then return end
    local ids,time=R.sprites,G.time
    for i=1,COUNT do
      local f=trail[i]
      if f.t>0 and draw.visible(f) then
        local e=draw.temp()
        e.x,e.y,e.z,e.sprite=f.x,f.y,f.z,ids[A.blaze[(floor(time*13)+f.v*3)%8+1]]
        -- It leaps up, and it sinks in its last half second.
        e.scale=f.s*min(1,(LIFE-f.t)*9+.3)*min(1,f.t*2+.15)
        draw.push(e)
        if i%3==0 then draw.lamp(f.x,f.y,f.z+5,flame) end
      end
    end
  end)
  local balm,cured=0,0
  local function clear() for i=1,COUNT do trail[i].t=0 end way,tick,balm,cured,heard=0,0,0,0,nil end
  G.on('new',clear) G.on('load',clear)
  G.on('update',function(dt)
    local h=G.hero
    local row=h.mount and X.mounts[h.mount]
    if row then
      if row.fire and (h.pace or 0)>3 and (h.air or 0)<=0 then hoofFire(h,dt) end
      if row.heal and h.hp>0 then
        if (h.poisonT or 0)>0 then
          cured=cured+dt
          if cured>1.2 then cured=0 h.poison,h.poisonT=nil,0 glitter(h,14) G.sound('heal') G.word(h,'Cured','b6f08a') G.say('The Unicorn takes the poison away.',green) end
        elseif G.quiet>5 and h.hp<h.max then
          h.hp=min(h.max,h.hp+row.heal*dt)
          balm=balm-dt
          if balm<=0 then balm=.7 glitter(h,2) end
        end
      end
    end
    burnFoes(dt)
  end)
  local slow=0
  G.on('update',function(dt)
    slow=slow-dt
    if slow>0 then return end
    slow=1
    local h=G.hero
    local p=h.steeds.unicorn
    if p then
      if h.honour<LEAST then farewell(p)
      elseif h.honour<LEAST+20 and not h.flags.steeds_uneasy then h.flags.steeds_uneasy=true G.say(('The Unicorn is uneasy. It leaves you when your honour falls below %d.'):format(LEAST),'ffb46a')
      elseif h.honour>=LEAST+30 then h.flags.steeds_uneasy=nil end
    end
    hoofs()
  end)

  -- The bear of Whitepike -----------------------------------------------------------------------------------------
  -- Creatures of a job stand at their place only while the hero has the job.
  local function busy(n) for _,q in ipairs(G.hero.quests) do if q.bear==n and q.have<q.n then return true end end return false end
  function G.gates.trappers() return busy(2) end
  function G.gates.den() return busy(3) end
end

-- The jobs for the bear ------------------------------------------------------------------------------------------------
-- Whitepike offers one job after the other, besides its five jobs of the day. The bear follows the hero after the last one.
function A.deeds(M,kit)
  local G,World,X=require 'game',require 'world',require 'data'
  local P=World.places
  local jobs={
    {kind='bring',item='fish',n=8,gold=70,title='Fish for the bear',text='A white bear robs our nets. We call it Notch. Bring 8 River Fish, and it leaves the boats alone.'},
    {kind='hunt',mob='bandit',n=4,gold=140,title='The trappers',at='trappers',place='The trappers',text='Trappers hunt Notch for the fur. Drive them out of the woods near the town. Kill 4 Bandits.'},
    {kind='hunt',mob='troll',n=2,gold=220,title='The den of the bear',at='den',place='The den of the bear',text='Two Trolls sleep in the den of Notch. Kill them, and the bear has a home again.'}
  }
  A.jobs=jobs
  local offer
  local old=M.jobs
  function M.jobs(t)
    local list=old(t)
    if t~=BEAR then return list end
    local h=kit.hero()
    local n=(h.flags.steeds_bear or 0)+1
    local job=jobs[n]
    if not job or h.steeds.white_bear then return list end
    for _,q in ipairs(h.quests) do if q.bear==n then return list end end
    if not offer or offer.bear~=n or offer.taken then
      offer={town=t,bear=n,have=0}
      for k,v in pairs(job) do offer[k]=v end
      offer.at=nil
      for _,s in ipairs(P.spawns) do if job.at and s.on==job.at then offer.x,offer.y=s.x,s.y break end end
    end
    local all={offer}
    for _,q in ipairs(list) do all[#all+1]=q end
    return all
  end
  G.on('job',function(q)
    if not q.bear then return end
    local h=kit.hero()
    h.flags.steeds_bear=math.max(h.flags.steeds_bear or 0,q.bear)
    if q.bear==1 then G.say('Notch eats the fish from your hand, and then it sniffs at your pack.','9cde66')
    elseif q.bear==2 then G.say('Fresh tracks of a bear follow your own to the gate.','9cde66')
    elseif q.bear>=#jobs then
      if h.steeds.white_bear then h.gold=h.gold+300 G.say('Whitepike adds 300 gold.','ffda48') return end
      local p=G.win('white_bear','Notch')
      G.say('Notch has followed you to the gate. The White Bear is your steed now.','ffda48')
      if not h.mount then G.callSteed(p) end
    end
  end)
end

-- Sounds -----------------------------------------------------------------------------------
function A.voices(specs)
  -- Two fingers and one breath, and a click of the tongue.
  specs.whistle={{'sine',1480,2360,.17,.3},{'sine',2360,1720,.26,.26,.17},{'sine',1494,2384,.17,.1},{'noise',0,0,.4,.05,0,.9,'swell'}}
  specs.click={{'sine',1250,520,.035,.34},{'noise',0,0,.02,.2,0,.8},{'sine',1320,560,.035,.36,.13},{'noise',0,0,.02,.2,.13,.8}}
end

-- The heaviest ride: a nightmare with its fire, the Pale Knight with his dead, and a pack of wolves.
function A.trial(T)
  T.scene('steeds','a joust in the Blight at night',function()
    local G,X=require 'game',require 'data'
    T.go(86,210) T.alone() T.hour(0) T.weather 'cloudy'
    local h=G.hero
    h.steeds.nightmare={mob='nightmare',name='Nightmare',cloth=1}
    h.steed='nightmare'
    h.mount,h.mountPet,h.dirty=X.creatures.nightmare.ride,h.steeds.nightmare,true
    for _,q in ipairs{{'pale_knight',1},{'orc_rider',2},{'skeleton',4},{'great_wolf',1},{'wolf',3}} do T.creatures(q[1],q[2]) end
    for _,m in ipairs(G.mobs) do m.met=true end
    return T.fight()
  end)
end

A.blaze={} for i=0,7 do A.blaze[i+1]='blaze_'..i end
return A
