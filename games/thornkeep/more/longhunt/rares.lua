-- The thirteen rare creatures of the long hunt: their rows, their named items, and the rule of each one.
-- One rare creature lives in each region. It moves to another place each three days and after each victory, and its trace shows the place.
-- Each one has a deed that no other animal has, and a moment after this deed in which a blow does more.
--   Old Bramble     shakes a ring of thorns off its back. The ground beside it is free.
--   Slagtooth       spits slag, and the slag burns on. A blow of frost makes it stiff.
--   Mother Murk     throws her children out of her back. Without them, her back is soft.
--   Hoarback        shakes the ice off, and it falls around her. The bear below the ice is soft until new ice grows. Fire takes it at once.
--   Old Soot        turns into smoke and comes out behind you. In the smoke no blow reaches her.
--   Greywhisker     lies in the grass, almost invisible, and leaps two times. After the second leap he looks for you.
--   Glasstail       breaks the light of the sun in his tail into three beams. At night the tail is dark.
--   Old Skrik       steals gold with a dive. With gold in his beak he is slow, and he gives it back when he falls.
--   Aska the Red    burns two lines from the air, one across the other.
--   Lampwing        opens her lamp, and the light stuns. Then the lamp is out for four seconds.
--   Pearlback       closes his shell. Then a ring of water goes out. The open shell is soft.
--   Thornhorn       sends three rows of thorns over the ground. The thorns fall off at the end, and a stag stands up.
-- The Pale Knight is in more/steeds.lua. He keeps his own rules.
local R={}
local sin,cos,pi,max,min,abs,sqrt,atan2,floor=math.sin,math.cos,math.pi,math.max,math.min,math.abs,math.sqrt,math.atan2,math.floor
local rnd=math.random
local C=require 'more.longhunt.core'
R.DAYS=5.625               -- 90 minutes of play: a day of the realm is 16 minutes of play.
-- id, region, the named item, and a colour for the words of the game.
R.list={
  {id='old_bramble',region='Briar Vale',item='bramble_buckler',c='d8606a'},
  {id='slagtooth',region='Copper Pass',item='slagknife',c='ff9a4a'},
  {id='mother_murk',region='Night Fen',item='murk_pearl',c='b8d860'},
  {id='hoarback',region='Frostmark',item='hoarback_cloak',c='bfe8ff'},
  {id='old_soot',region='Ash Wall',item='soot_hood',c='c8a090'},
  {id='pale_knight',region='The Blight',item='pale_lance',c='c8c0f0'},
  {id='greywhisker',region='Elder Weald',item='whisker_ring',c='c0c4cc'},
  {id='glasstail',region='Amber Reach',item='glass_sting',c='8fe8f0'},
  {id='old_skrik',region='Gull Shore',item='magpie_ring',c='f0d070'},
  {id='aska_red',region='Sunder Isle',item='aska_bow',c='ff7a4a'},
  {id='lampwing',region='Lantern Isles',item='lampwing_lamp',c='ffe9a0'},
  {id='pearlback',region='Pearl Cay',item='pearlback_shield',c='f0c8e0'},
  {id='thornhorn',region='Alvey',item='thornhorn_staff',c='a8d070'}}
R.of={} for i,q in ipairs(R.list) do q.n=i R.of[q.id]=q end
local G
local function mean(m) return (m.def.lo+m.def.hi)/2 end
local function dist(a,b) return sqrt((a.x-b.x)^2+(a.y-b.y)^2) end
-- A mark that the creature leaves behind it. It does not end the deed.
local function mark(m,form,x,y,o) o.source=m return G.mark(form,x,y,o) end

-- Marks after a blow --------------------------------------------------------------------------------------
-- The ice of Hoarback comes down in a wide ring, and each piece shows its place first.
local function icefall(m)
  m.bare=C.G.time+7
  G.word(m,'The ice is off','bfe8ff')
  local a=rnd()*2*pi
  for i=0,5 do
    local b,l=a+i*pi/3,4.9+rnd()*.9
    local x,y=m.x+cos(b)*l,m.y+sin(b)*l
    if C.World.free(x,y) then mark(m,'circle',x,y,{r=1.15,time=1+i*.12,dmg=mean(m)*1.1,kind='frost'}) end
  end
end
local function slag(m,_,row)
  local deed=m.deed
  for _,q in ipairs(deed and deed.marks or {}) do require('bale').scorch(m,q.x,q.y,1,3.4,.16) end
end
-- Three beams go out from the tail. The outer ones start with the middle one, so all of them show the same time.
local function fan(kind,half,angle,hit,dmg) return function(m,t,d,row)
  for k=-1,1,2 do
    local a=k*angle
    local dx,dy=m.fx*cos(a)-m.fy*sin(a),m.fx*sin(a)+m.fy*cos(a)
    local q=mark(m,'line',m.x,m.y,{r=row.r,half=half,time=row.time,dmg=mean(m)*dmg,kind=kind,dx=dx,dy=dy,hit=hit,follow=true})
    q.turn=a m.deed.marks[#m.deed.marks+1]=q
  end
end end
local function day() return not G.night() end

function R.creatures(X,kit)
  local X_C,mob=X.creatures,kit.mob
  local function rare(id,name,hp,lo,hi,ar,speed,time,reach,gold,o)
    o.boss={days=R.DAYS,title=o.title,again=name,away=o.away or 'Its place stays empty for %s of play.'}
    o.title,o.away=nil,nil
    o.gear,o.gifts,o.relic,o.rare=o.gear or .6,1,R.of[id].item,true
    o.phases=o.phases or {.5}
    mob(id,name,hp,lo,hi,ar,speed,time,reach,o.sight or 9,gold,o.side or 'hunter',o)
  end
  rare('old_bramble','Old Bramble',250,10,16,7,3.9,1.3,1.8,60,{size=3,body=.3,title='Roses on his Back',tusk=true,xp=120,voice='boar',pitch=.72,step='hoof',
    phases={.5,words={[2]='Old Bramble stamps. The thorns on his back stand up.'}},drops={{'meat',3,5},{'hide',2,4},{'dye_madder',1,1,.5}},deeds={
    {id='charge',act='charge',form='line',r=7,half=.65,charge=11,time=1.05,rest=1.1,wait=7,near=2,far=7,dmg=2,push=1.4,throw=true,sound='growl'},
    {id='shed',act='shake',opens=2,form='ring',r=3.9,r0=1.7,kind='thorns',time=1.35,rest=1.1,wait=8,far=4,dmg=1.5,hit={bleed=2,root=0,poison=0},sound='lh_thorn'},
    {id='gore',act='heavy',form='cone',r=2.4,half=.8,time=1.05,rest=.7,wait=4,far=2.3,cut=-3,shape=false,dmg=1.8,push=1}}})
  rare('slagtooth','Slagtooth',380,14,22,14,4.4,1.3,2.2,120,{size=4,body=.35,title='The Eater of Ore',side='foe',fire=3,xp=170,voice='ridgelizard',pitch=.74,step='step_claw',
    phases={.5,words={[2]='The teeth of Slagtooth glow white.'}},drops={{'copper_ore',4,8},{'iron_ore',4,8},{'silver_ore',2,4},{'ember_ore',1,2,.5}},deeds={
    {id='slag',act='heavy',opens=2,form='circle',from='target',r=1.25,n=4,spread=2.1,each=.14,kind='fire',cast='bolt_fire',time=1.25,rest=1.1,wait=7,near=1.8,far=9,dmg=1.3,sound='lh_slag',land=slag},
    {id='charge',act='charge',form='line',r=8,half=.7,charge=12,time=1.1,rest=1.1,wait=8,near=2.5,far=8,dmg=2,push=1.6,throw=true,sound='growl'},
    {id='bite',act='ram',form='circle',from='ahead',r=1.6,time=1.2,rest=.8,wait=4,far=3,dmg=1.9,push=.8},
    {id='stomp',act='stomp',form='circle',r=2.8,time=1.2,rest=.8,wait=8,far=2.6,dmg=1.5,push=1.6}}})
  rare('mother_murk','Mother Murk',480,14,22,7,3.2,1.4,2.4,130,{size=4,body=.55,title='The Oldest Song of the Fen',side='foe',poison=3,xp=230,voice='giantfrog',pitch=.55,
    phases={.6,.3,words={[2]='Mother Murk swells. Something moves in her back.',[3]='All her children come.'}},drops={{'meat',4,6},{'pearl',1,2},{'emerald',1,1,.5}},deeds={
    {id='tongue',act='tongue',form='line',r=6.5,half=.42,kind='blood',time=1.05,rest=.8,wait=6,near=2.4,far=6.5,dmg=1,shape=false,hit={leech=.4,pull=3.4}},
    {id='gulp',act='heavy',form='circle',from='ahead',r=1.9,time=1.35,rest=.9,wait=4,far=3.2,dmg=2,push=.4},
    {id='leap',act='leap',form='circle',from='target',track=true,r=2.2,leap=44,kind='water',time=1.45,rest=1.2,wait=9,near=2.6,far=8,dmg=1.7,push=1.8,throw=true},
    {id='brood',act='swell',opens=2,call='murk_child',n=3,crowd=1,most=9,time=1.2,rest=1.4,wait=14,far=11,sound='lh_brood'},
    {id='brood_2',act='swell',opens=3,phase=3,call='murk_child',n=4,crowd=1,most=13,time=1.2,rest=1.4,wait=16,far=11,sound='lh_brood'}}})
  mob('murk_child','Child of Murk',26,5,9,1,4.3,1.1,1.1,8,0,'foe',{size=1,poison=1,xp=8,voice='giantfrog',pitch=1.7,deeds={
    {id='hop',act='leap',form='circle',from='target',track=true,r=.8,leap=16,time=.95,rest=.7,wait=4,near=1.2,far=4,dmg=1.6,kind='water'}}})
  rare('hoarback','Hoarback',560,17,27,16,3.4,1.4,2.6,130,{size=4,body=.6,title='The Winter that Walks',side='foe',cold=4,xp=250,voice='bear',pitch=.66,
    phases={.6,.3,words={[2]='The ice on Hoarback cracks.',[3]='Hoarback stands up. The snow falls out of her fur.'}},drops={{'hide',4,6},{'meat',4,6},{'frost_ore',2,4},{'sapphire',1,1,.5}},deeds={
    {id='shake',act='shake',opens=2,form='circle',r=3,kind='frost',time=1.35,rest=1.2,wait=11,far=4.5,dmg=1.5,hit={slow=1.6},sound='lh_ice',land=icefall},
    {id='maul',act='heavy',form='circle',from='ahead',r=1.9,kind='frost',time=1.3,rest=1,wait=5,far=3,dmg=2,push=1.2,sound='growl'},
    {id='rear',act='rear',phase=3,opens=3,form='cone',r=5,half=.5,kind='slam',time=1.35,rest=1.1,wait=8,far=4.6,dmg=2.1,push=1.8,throw=true},
    {id='charge',act='charge',form='line',r=8,half=.8,charge=10.5,time=1.1,rest=1.2,wait=9,near=2.6,far=8,dmg=1.9,push=1.8,throw=true,sound='growl'},
    {id='swipe',act='sweep',form='cone',r=2.8,half=1,time=1.05,rest=.6,wait=5,far=2.6,cut=-3,shape=false,dmg=1.5,push=.8}}})
  rare('old_soot','Old Soot',600,20,31,10,4.6,1.2,2,150,{size=3,body=.35,title='The Smoke that Laughs',side='foe',xp=300,voice='hyena',pitch=.7,
    phases={.6,.3,words={[2]='Old Soot laughs, and the embers on her back answer.',[3]='Old Soot is more smoke than hyena now.'}},drops={{'hide',3,5},{'ember_ore',2,4},{'ruby',1,2}},deeds={
    {id='smoke',act='leap',opens=2,form='circle',from='target',track=true,r=1.8,leap=10,fade=true,kind='shadow',time=1.4,rest=1.1,wait=7,near=1.5,far=10,dmg=1.7,hit={slow=1.2},sound='lh_smoke'},
    {id='smoke_2',act='leap',opens=3,phase=3,form='circle',from='target',track=true,r=1.8,leap=10,fade=true,kind='shadow',time=1.3,rest=1.3,wait=9,near=1.5,far=10,dmg=1.7,hit={slow=1.2},sound='lh_smoke'},
    {id='embers',act='heavy',form='cone',r=4.2,half=.6,kind='fire',time=1.15,rest=.9,wait=6,far=4,dmg=1.5},
    {id='bite',act='bite',form='circle',from='ahead',r=1.45,time=1.15,rest=.7,wait=4,far=2.6,dmg=1.9,hit={bleed=3}},
    {id='laugh',act='laugh',call='hyena',n=2,most=4,crowd=1,below=.75,time=.9,rest=.7,wait=22,far=12,away=8,sound='lh_laugh'}}})
  rare('greywhisker','Greywhisker',360,14,22,6,4.9,1.05,1.7,90,{size=3,body=.25,title='The Grey One in the Fern',xp=170,voice='cat',pitch=.66,sight=7,
    phases={.5,words={[2]='Greywhisker lies down in the grass, and the grass closes.'}},drops={{'hide',2,4},{'meat',2,3},{'emerald',1,1,.4}},deeds={
    {id='pounce',act='pounce',form='circle',from='target',track=true,r=1.2,leap=24,time=1.05,rest=.35,wait=6,near=2,far=7.5,dmg=1.9,push=.5,start=function(m) m.twice=true end,land=function(m) R.again(m) end},
    {id='rake',act='sweep',form='cone',r=2.2,half=.95,time=.95,rest=.6,wait=4,far=2,cut=-3,shape=false,dmg=1.7,hit={bleed=2}},
    {id='vanish',act='leap',opens=2,form='circle',from='target',track=true,r=1.3,leap=8,fade=true,kind='slam',time=1.35,rest=1.2,wait=11,near=2,far=9,dmg=2.1,push=.6}}})
  rare('glasstail','Glasstail',540,17,26,16,3.1,1.35,2.6,140,{size=4,sunlit=true,body=.6,title='The Light in the Sting',side='foe',poison=3,xp=240,voice='bug',pitch=.62,
    phases={.5,words={[2]='The tail of Glasstail fills with light.'}},drops={{'silver_ore',2,4},{'sapphire',1,2},{'emerald',1,1,.5}},deeds={
    {id='prism',act='heavy',opens=2,form='line',r=8.5,half=.5,kind='holy',time=1.45,rest=1.3,wait=7,near=1.5,far=8.5,dmg=1.6,sound='lh_glass',can=day,start=fan('holy',.5,.52,nil,1.6)},
    {id='sting',act='heavy',form='line',r=3.8,half=.55,kind='venom',time=1.05,rest=.8,wait=4,far=3.8,dmg=1.8,hit={poison=4}},
    {id='claws',act='sweep',form='cone',r=3.2,half=1,time=1.15,rest=.7,wait=5,far=3,cut=-3,shape=false,dmg=1.6,push=1},
    {id='sand',act='burrow',form='circle',from='target',track=true,r=2,leap=2,fade=true,time=1.5,rest=1.1,wait=12,near=3,far=9,dmg=1.7,push=1.4,throw=true}}})
  rare('old_skrik','Old Skrik',240,10,16,4,4.8,1.05,1.5,50,{size=3,body=.2,fly=15,title='The Thief of Gullhaven',xp=120,voice='bird',pitch=.7,
    phases={.5,words={[2]='Old Skrik calls. He wants all of it.'}},drops={{'feather',6,12},{'pearl',1,2},{'dye_saffron',1,1,.5}},deeds={
    {id='thief',act='dive',form='line',r=7,half=.6,kind='wind',charge=12,time=1.05,rest=.9,wait=5,near=2,far=7,dmg=1.5,hit={push=.6},sound='lh_skrik'},
    {id='screech',act='screech',opens=2,form='cone',r=4.6,half=.6,kind='wind',time=1.25,rest=.9,wait=8,far=4.4,dmg=1.1,hit={push=2},sound='lh_skrik'},
    {id='peck',act='heavy',form='circle',from='ahead',r=1.2,time=1.05,rest=.6,wait=4,far=2.1,dmg=1.7}}})
  local function line(o) o.id,o.act,o.form,o.fly,o.laps,o.after,o.r,o.half,o.wide,o.pace,o.strafe,o.aloft,o.time,o.rest,o.wait,o.far,o.dmg,o.mouth,o.kind=
    o.id or 'line','breath','line',46,o.laps or 1,'pant',12,.85,4,9.4,14,8,1.35,o.rest or 1.2,14,13,1.8,{1.7,8},'fire' o.land=function(m) R.burnt(m) end return o end
  rare('aska_red','Aska the Red',900,25,38,16,3.8,1.4,2.5,420,{size=5,body=.6,fire=6,skyward=true,title='The Red Line in the Sky',side='foe',xp=460,voice='drake',pitch=.86,gear=1,
    phases={.6,.3,words={[2]='Aska the Red takes off. Two lines of fire cross each other. Leave the first one, and watch for the second.',[3]='The old arrows in the back of Aska glow.'}},drops={{'scale',5,9},{'dragon_tooth',1,1,.5},{'ruby',1,2}},deeds={
    {id='breath',act='breath',mouth={1.7,7},form='cone',r=6.4,half=.42,kind='fire',time=1.45,rest=1.2,wait=7,near=1.6,far=7,dmg=1.7,sound='breath'},
    line{phase=2,opens=2,rest=.6},line{id='cross',phase=2,opens=2,rest=2},line{id='line_3',phase=3,opens=3,rest=.6},line{id='cross_3',phase=3,opens=3,rest=2},
    {id='tail',act='sweep',form='line',turn=pi,r=4.4,half=.8,kind='venom',time=1.15,rest=.9,wait=5,far=4.2,dmg=1.6,hit={poison=4}},
    {id='wings',act='wing',form='cone',turn=pi/2,n=2,r=3.6,half=.6,time=1.15,rest=.7,wait=6,far=3.4,dmg=1,push=2.6,throw=true},
    {id='claw',act='claw',form='circle',from='ahead',r=1.8,time=1.3,rest=.9,wait=4,far=3.2,dmg=1.9,push=1}}})
  rare('lampwing','Lampwing',340,13,20,4,4.3,1.2,1.7,90,{size=3,body=.25,fly=15,title='The Lamp that Follows Ships',side='foe',xp=170,voice='rat',pitch=.6,
    light={255,220,140,104},phases={.5,words={[2]='Lampwing turns her lamp up. Look away, or go away.'}},drops={{'silk',4,8},{'pearl',1,2},{'dye_moon_silver',1,1,.25}},deeds={
    {id='flash',act='screech',opens=2,form='circle',r=3.7,kind='holy',time=1.45,rest=1.3,wait=9,far=5,dmg=1.3,hit={stun=.8,holy=0},sound='lh_flash',land=function(m) m.dark=G.time+4 G.flash=max(G.flash or 0,.16) G.word(m,'The lamp is out','a8a0c0') end},
    {id='dive',act='dive',form='line',r=6.5,half=.5,charge=12,time=1,rest=.8,wait=5,near=1.8,far=6.5,dmg=1.8,push=.6},
    {id='dust',act='heavy',form='circle',from='target',r=1.3,n=4,spread=2,each=.14,kind='silk',time=1.1,rest=.7,wait=9,near=1.5,far=8,dmg=1.1,cast='bolt_star'}}})
  rare('pearlback','Pearlback',420,15,23,20,2.9,1.35,2.2,110,{size=4,body=.55,title='A Hundred Years of Pearl',side='foe',xp=190,voice='bug',pitch=.5,
    phases={.5,words={[2]='Pearlback digs his feet into the sand.'}},drops={{'pearl',3,6},{'sapphire',1,1,.5}},deeds={
    {id='tide',act='shrug',opens=2,form='ring',r=5,r0=2,kind='water',time=1.7,rest=1.8,wait=9,far=6,dmg=1.6,hit={push=2},sound='lh_tide',start=function(m) m.shut=true G.word(m,'Closed','f0c8e0') end,land=function(m) m.shut=nil m.soft=G.time+3 G.word(m,'Open','9ae05a') end},
    {id='horn',act='heavy',form='line',r=3.6,half=.65,time=1.1,rest=.9,wait=4,far=3.4,dmg=2,push=1.8,throw=true},
    {id='charge',act='sweep',form='cone',r=3,half=.9,time=1.1,rest=.8,wait=6,far=2.8,dmg=1.6,push=1.4}}})
  rare('thornhorn','Thornhorn',250,10,17,6,5,1.25,1.8,40,{size=3,body=.3,title='The Stag who Could not Sleep',xp=130,voice='stag',pitch=.7,
    phases={.5,words={[2]='Thornhorn throws his head back. The thorns grow.'}},drops={{'horn',1,2},{'dye_moss',1,1,.5},{'emerald',1,1,.4}},deeds={
    {id='thorns',act='stomp',opens=2,form='line',r=7,half=.5,kind='thorns',time=1.35,rest=1.1,wait=7,near=1.2,far=7.5,dmg=1.3,hit={root=.9},sound='lh_thorn',start=fan('thorns',.5,.5,{root=.9},1.3)},
    {id='charge',act='charge',form='line',r=8,half=.6,charge=13,time=1,rest=1,wait=6,near=2.2,far=8,dmg=1.9,push=1.5,throw=true,sound='growl'},
    {id='antlers',act='sweep',form='cone',r=2.6,half=.95,time=1.05,rest=.7,wait=4,far=2.4,cut=-3,shape=false,dmg=1.7,push=1}}})
  -- The Pale Knight has the numbers and the rules of more/steeds.lua. The hunt adds the lance that he leaves.
  if X_C.pale_knight then X_C.pale_knight.relic='pale_lance' X_C.pale_knight.rare=true end

  -- What each creature does between its blows, and what a blow does to it. A true result ends the frame of the creature.
  function X_C.greywhisker.update(m,dt)
    if m.pet then return end
    local seen=m.target and m.stun and m.stun>0 or m.deed or (m.lost or 0)>G.time or m.target and dist(m,G.hero)<3
    -- The deed vanish has a fade of its own.
    if not (m.deed and m.deed.fade) then m.alpha=seen and 255 or 96 end
    if m.next and G.time>=m.next and not m.deed and m.target and not m.target.dead then
      m.next=nil
      R.leap2(m)
    end
  end
  function X_C.old_skrik.update(m) if m.purse then m.slow=max(m.slow or 0,.2) end end
  function X_C.lampwing.update(m) m.unlit=m.dark and m.dark>G.time or nil end
  local function part(m,text,hex) if G.time>=(m.partT or 0) then m.partT=G.time+1.6 G.word(m,text,hex) end end
  function X_C.hoarback.harm(m,n,source,o)
    if (m.bare or 0)>G.time then return n*1.35 end
    if o.fire and o.fire>0 or C.hot(source,o) then m.bare=G.time+7 part(m,'The ice melts','ffb46a') return n*1.35 end
    if o.quiet then return n end
    part(m,'Ice','bfe8ff')
    return n*.7
  end
  function X_C.slagtooth.harm(m,n,source,o) if (o.cold or 0)>0 then m.slow=max(m.slow or 0,2) part(m,'It hisses','bfe8ff') return n*1.4 end return n end
  function X_C.mother_murk.harm(m,n,_,o) if m.deed and m.deed.row.call and m.deed.done or (m.softT or 0)>G.time then return n*1.5 end return n end
  function X_C.old_soot.harm(m,n,_,o) if m.deed and m.deed.row.fade and not m.deed.done then if not o.quiet then part(m,'Smoke','c8a090') end return 0 end return n end
  function X_C.lampwing.harm(m,n) return m.unlit and n*1.4 or n end
  function X_C.pearlback.harm(m,n,_,o) if m.shut then if not o.quiet then part(m,'Shell','f0c8e0') G.sound('clang',m) end return n*.15 end return (m.soft or 0)>G.time and n*1.5 or n end
  for _,row in ipairs(X_C.mother_murk.deeds) do if row.call then row.land=function(m) m.softT=G.time+3.5 G.word(m,'Her back is soft','9ae05a') end end end
end

-- Items ------------------------------------------------------------------------------------------------------
function R.items(X,kit)
  local add,armour,weapon=kit.add,kit.armour,kit.weapon
  armour('bramble_buckler','Bramble Buckler','bramble_buckler','shield',640,5,4,{block=.24,shape='bramble_buckler',spikes=8,named=true,fixed={hp=14,regen=1},text='It still has roots. Water it sometimes.'})
  weapon('slagknife','Slagknife','slagknife',1150,11,18,.72,1.5,'blades',{style='knife',shape='slagknife',hands=1,w=2,fire=4,stab=true,named=true,fixed={crit=6,might=3},text='A tooth that ate silver for forty years. It is warm in the morning.'})
  add('murk_pearl','Murk Pearl','murk_pearl','jewel',900,.1,{slot='charm',venomproof=15,named=true,fixed={hp=24,mana=16},text='It is an egg, and it is not. It hums before the rain.'})
  armour('hoarback_cloak','Hoarback Pelt','hoarback_cloak','cloak',980,6,4,{form='cloak',hue=0xdce8f4,frostproof=30,named=true,fixed={hp=22,ward=5},text='Snow does not melt on it. The one below it stays warm.'})
  armour('soot_hood','Soot Hood','soot_hood','head',1050,5,2,{form='hood',hue=0x3a3034,hide=14,named=true,fixed={grace=5,crit=6},text='It leaves a black print on each pillow. A guard once swore that nobody wore it.'})
  weapon('pale_lance','Pale Lance','pale_lance',2100,24,38,1.3,2.8,'spears',{style='spear',shape='pale_lance',hands=2,w=7,might=42,brace=true,named=true,fixed={cold=5,crit=6,hp=16},text='He carried it across the Blight on each third night. Nobody knows against whom.'})
  add('whisker_ring','Whisker Ring','whisker_ring','jewel',820,.1,{slot='ring',named=true,fixed={grace=6,crit=7},text='Three grey whiskers in a knot. They move before a door opens.'})
  weapon('glass_sting','Glass Sting','glass_sting',1700,20,31,1.05,2.55,'spears',{style='spear',shape='glass_sting',hands=2,w=4,might=30,pierce=true,venom=4,named=true,fixed={haste=8,grace=4},text='The point breaks the light, and then it breaks the mail.'})
  add('magpie_ring','Ring of the Thief','magpie_ring','jewel',760,.1,{slot='ring',named=true,fixed={luck=22,grace=3},text='It had nine owners. All of them live in Gullhaven, and all of them want it back.'})
  weapon('aska_bow','Red Line','aska_bow',2600,23,35,1.25,11,'archery',{style='bow',shape='aska_bow',hands=2,w=5,might=38,ammo=true,ranged=true,fire=6,flight=15,named=true,fixed={crit=8,grace=5,dmg=6},text='The bone of a wing and a red string. Each arrow draws a line in the dark.'})
  add('lampwing_lamp','Lamp of Lampwing','lampwing_lamp','jewel',900,.2,{slot='charm',lamplit=true,named=true,fixed={wit=5,mana=20},text='It burns without oil. Moths sit on your hand and look at it.'})
  armour('pearlback_shield','Pearlback','pearlback_shield','shield',1200,9,7,{block=.3,might=32,shape='pearlback_shield',guard=4,named=true,fixed={hp=20,ward=4},text='One half of an old shell. Hold it at your ear, and you hear a beach.'})
  weapon('thornhorn_staff','Thornhorn Staff','thornhorn_staff',1500,9,15,1.05,1.9,'hafted',{style='staff',shape='thornhorn_staff',hands=2,power=26,wit=26,named=true,fixed={regen=1.5,wit=5,mana=24},text='He left it at your feet, and he slept.'})
  X.traits[#X.traits+1]={'lamplit','It lights your way in the dark','ffe9a0'}
end

-- The rules --------------------------------------------------------------------------------------------------
function R.game(g,kit,P)
  G=g
  -- The second leap of Greywhisker follows the first one. Then he looks around for a moment.
  function R.again(m) if m.twice then m.twice=nil m.next=G.time+.45 end end
  local second
  function R.leap2(m)
    if not second then for _,row in ipairs(m.def.deeds) do if row.id=='pounce' then second={} for k,v in pairs(row) do second[k]=v end second.id,second.start,second.rest='pounce_2',nil,1.5 second.land=function(q) q.lost=G.time+2 end end end end
    local t=m.target
    if t and dist(m,t)<9 then G.startDeed(m,second,t,dist(m,t)) end
  end
  -- Aska burns the second line across the first one.
  function R.burnt(m) require 'more.drakes.fight'.burn(m) end
  -- Old Skrik takes gold with his dive. He never takes more than 60 pieces in one fight.
  G.on('hit',function(source,amount)
    local m=source
    if type(m)~='table' or m.mob~='old_skrik' or not m.deed or m.deed.row.id~='thief' or amount<=0 then return end
    local h=G.hero
    local n=min(floor(h.gold*.05)+1,24,60-(m.purse or 0),h.gold)
    if n<=0 then return end
    h.gold,m.purse=h.gold-n,(m.purse or 0)+n
    -- The save keeps the sum, so the gold comes back also after a lost fight.
    local s=C.state() s.stolen=(tonumber(s.stolen) or 0)+n
    G.word(m,'-'..n..' gold','ffda48') G.sound('coin',m)
    C.once('thief','Old Skrik has your gold. He is slow now, and he gives it back when he falls.')
  end)
  G.on('kill',function(m,source,mine)
    if m.mob=='old_skrik' and mine and (tonumber(C.state().stolen) or 0)>0 then
      local s=C.state()
      local n=floor(s.stolen*1.5+5)
      m.purse,s.stolen=nil,nil
      G.hero.gold=G.hero.gold+n G.say('Your gold falls out of the nest feathers, and more. You get '..n..' gold.',C.GOLD) G.sound('coin')
    elseif m.mob=='mother_murk' then
      for _,q in ipairs(G.mobs) do if q.mob=='murk_child' and not q.dead then q.fear=30 end end
    elseif m.mob=='thornhorn' and mine then
      -- The thorns fall off. A stag stands up and goes home.
      R.wake={t=1.6,x=m.x,y=m.y,m=m}
    end
  end)
  G.on('update',function(dt)
    -- The Lamp of Lampwing burns by itself in the dark. It gives the light of the spell Lantern.
    local h=G.hero
    local it=h.gear.charm
    if it and it.id=='lampwing_lamp' and (h.lamp or 0)<1 and (h.y>=C.D.LAND or G.night()) then h.lamp=3 end
    local w=R.wake
    if w then
      w.t=w.t-dt
      if w.t<=0 then
        R.wake=nil
        for _,b in ipairs(G.bodies) do if abs(b.x-w.x)+abs(b.y-w.y)<1.2 and b.look and not b.hero then b.look,b.figure=nil,nil b.icon=C.X.items.thornhorn_staff.icon b.small,b.tall=true,-10 break end end
        local s=G.spawn('stag',w.x,w.y,{side='calm',name='A tired stag'})
        s.fear=6 s.thankful=true
        G.act(s,'shake',1.2)
        G.burst(w.x,w.y,s.z+12,24,150,200,90,2)
        G.say('The thorns fall off. A stag stands up, looks at you, and goes into the wood.',C.GOOD)
      end
    end
  end)
  for _,name in ipairs{'reset','new','load'} do G.on(name,function() R.wake=nil end) end
end
return R
