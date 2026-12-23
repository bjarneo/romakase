-- The lairs: a dragon sleeps on its gold, and one certain thing lies on top of it.
--
-- World.places.drakes.lairs has a row for each lair: k is the creature, x,y its bed and px,py the place of the thing.
-- m.asleep is true until the dragon wakes. m.lair is its row. m.ear is what it has heard, from 0 to 1.
-- A walk near the bed wakes it in one or two seconds. A sneaking step makes almost no sound, but each step on gold does. The sound
-- goes away while the hero stands still. At HALF one eye opens, and at 1 the dragon wakes. It roars before it attacks.
-- A flag drakes_took_<creature> holds the number of the life in which the hero took the thing. A new dragon brings a new thing.
local L={}
local floor,max,min,abs,sqrt=math.floor,math.max,math.min,math.abs,math.sqrt
local rnd=math.random
local GOLD,GOOD,BAD='ffda48','9cde66','ff6a7a'
local HALF,REACH,ROAR=.5,9.5,1.5
L.HALF,L.REACH,L.ROAR=HALF,REACH,ROAR
-- The first thing of each lair. Later dragons have a cup.
L.things={dragon='ring_morning',ember_fang='coal_heart',white_elder='winter_star',eldorm='ash_seal'}
L.titles={dragon='the bed of Old Hraun',ember_fang='the bed of Ember Fang',white_elder='the bed of Vetra',eldorm='the bed of Eldorm'}
local G,kit,World,X,D,F
local rows={}
L.rows=rows
local gold={}              -- 1 for each thing on the ground that is gold.
local function near(m,x,y) return sqrt((m.x-x)^2+(m.y-y)^2) end

-- The thing on the gold ---------------------------------------------------------------------------------------
-- The number of the life of a dragon. It grows with each dragon that comes after a victory.
local function life(id)
  local h=G.hero
  if X.creatures[id].lord then return 1 end
  local b=h.bosses and h.bosses[id]
  local n=b and b.n or 0
  return n>0 and not G.bossReady(id) and n or n+1
end
L.life=life
-- Return the item that lies in a lair now, or nil.
function L.prize(q)
  local h=G.hero
  if (h.flags['drakes_took_'..q.k] or 0)>=life(q.k) then return end
  local id=L.things[q.k]
  if id and not (h.flags['drakes_had_'..q.k]) then return id end
  return 'dragon_cup'
end
function L.sleeper(q) for _,m in ipairs(G.mobs) do if m.lair==q and not m.dead then return m end end end
-- Take the thing. It works beside a dragon that sleeps, and after its fall.
function L.take(q)
  local h=G.hero
  local id=L.prize(q)
  if not id then return false end
  local m=L.sleeper(q)
  if m and not m.asleep then G.say('Not now. The dragon stands between you and its gold.',BAD) G.sound('deny') return false end
  local it=X.items[id].fixed and G.relic(id) or G.item(id)
  if not G.add(it) then G.say('Your pack is full.',BAD) G.sound('deny') return false end
  h.flags['drakes_took_'..q.k]=life(q.k)
  h.flags['drakes_had_'..q.k]=true
  if m then
    h.flags.drakes_thief=true
    h.fame=h.fame+12
    G.train('stealth',90)
    L.hear(m,.22)
  end
  require('deeds').got(it)
  G.sound('hoard_coins',{x=q.px,y=q.py})
  G.burst(q.px,q.py,World.z(q.px,q.py)+12,12,255,226,130,1.4)
  G.say('You take '..G.itemName(it)..(m and m.asleep and '. The dragon breathes on. Go now.' or '.'),GOLD)
  G.focusT=0
  return true
end

-- Sleep --------------------------------------------------------------------------------------------------------
local function lay(m)
  m.asleep,m.hold,m.ear,m.eye,m.homeT,m.idleT=true,'sleep',0,nil,nil,nil
  m.target,m.alert,m.wind,m.met,m.wx,m.pose=nil,nil,nil,nil,nil,0
  if m.lair then m.fx,m.fy=.6,.8 end
end
L.lay=lay
function L.wake(m,why)
  if not m.asleep then return end
  local h=G.hero
  m.asleep,m.hold,m.eye=nil,nil,nil
  m.ear=0
  m.target,m.alert,m.met,m.think=h,10,true,.3
  kit.face(m,h.x,h.y)
  -- The roar comes first, so a thief can run and a fighter can take his place.
  G.act(m,'roar',ROAR)
  m.cool,m.ability=ROAR,ROAR+.2
  G.sound('growl',m) G.shake=min(1,G.shake+.5)
  G.word(m,'Awake','ff8a4a')
  if why then G.say(why,'ff8a4a') end
  G.tell('awake',m)
end
function L.hear(m,n)
  local before=m.ear or 0
  m.ear=min(1,before+n)
  if before<HALF and m.ear>=HALF then
    m.eye=true
    G.word(m,'One eye opens',GOLD) G.sound('drakes_snort',m)
    F.hint('eye','One eye is open. Stand still, and it closes again.')
  end
  if m.ear>=1 then L.wake(m,'The dragon wakes.') end
end
local breath={up=12,life=1.6,fall=-10,size=3}
-- One step of a dragon that sleeps. It hears the hero, and it wakes for a blow.
function L.asleep(m,dt)
  local h=G.hero
  m.hold='sleep'
  if m.hp<m.max then L.wake(m) return true end
  m.snoreT=(m.snoreT or rnd()*3)-dt
  local d=near(m,h.x,h.y)
  if m.snoreT<=0 then
    m.snoreT=3.6+rnd()*.5
    if d<16 and not m.eye then
      G.sound('drakes_snore',m)
      for i=1,4 do G.burst(m.x+m.fx*1.6+rnd()*.4,m.y+m.fy*1.6+rnd()*.4,m.z+6+i*2,1,176,170,180,.3,breath) end
    end
  end
  if h.shade or h.hp<=0 or not World.together(m.x,m.y,h.x,h.y) or h.wings and G.aloft(h) then m.ear=max(0,m.ear-dt*.1) return true end
  local quiet=1-min(.5,h.skills.stealth*.004+(h.worn.hide or 0)*.004)-(h.worn.hush and .15 or 0)
  local loud=0
  if d<REACH then
    if h.swingT or h.casting then loud=1.3 elseif (h.roll or 0)>0 then loud=1.1
    elseif h.moving then loud=h.sneak and .015 or h.mount and 1.4 or .85 end
    loud=loud*(1.25-.5*d/REACH)
  end
  -- Each step on the gold rings.
  local i=World.at(h.x,h.y)
  if h.moving then
    m.stepX,m.stepY=m.stepX or h.x,m.stepY or h.y
    if (h.x-m.stepX)^2+(h.y-m.stepY)^2>.72 then
      m.stepX,m.stepY=h.x,h.y
      if gold[World.thing[i]] and d<REACH+3 then
        G.sound('hoard_coins',h,h.sneak and .5 or 1)
        G.burst(h.x,h.y,h.z+2,2,255,214,110,.7)
        L.hear(m,(h.sneak and .2 or .5)*quiet)
        if not m.asleep then return true end
        F.hint('gold','Gold rings under your feet. Take one step, wait, and take the next one.')
      end
    end
  end
  if loud>0 then L.hear(m,loud*quiet*dt) else
    m.ear=max(0,m.ear-dt*.14)
    if m.eye and m.ear<HALF*.5 then m.eye=nil G.word(m,'It sleeps',GOOD) end
  end
  return true
end
-- A dragon of a lair that lost its foe goes back to its bed and sleeps again.
function L.rest(m,dt)
  if not m.lair or m.target or m.deed or m.asleep then m.idleT=nil return false end
  m.idleT=(m.idleT or 0)+dt
  if m.idleT<3 then return false end
  local q=m.lair
  if near(m,q.x,q.y)>1.1 then
    if m.idleT>25 then m.x,m.y=q.x,q.y m.z=World.z(q.x,q.y) return true end
    m.hx,m.hy=q.x,q.y
    return false
  end
  m.hp,m.idleT=m.max,nil
  if (m.phase or 1)>1 then m.phase=1 m.look=G.look(m.def.look) end
  lay(m)
  return true
end

function L.game(g,k,f)
  G,kit,F=g,k,f
  World,X,D=require 'world',require 'data',require 'defs'
  for i,t in ipairs(D.things) do if t.name=='gold' or t.name=='drakes_gold' then gold[i]=true end end
  for _,q in ipairs((World.places.drakes or {}).lairs or {}) do rows[#rows+1]=q rows[q.k]=q end
  G.on('spawn',function(m)
    local q=rows[m.mob]
    if not q or not m.spawner or not m.spawner.lord or near(m,q.x,q.y)>14 then return end
    m.lair=q
    m.x,m.y=q.x,q.y m.z=World.z(m.x,m.y) m.hx,m.hy=m.x,m.y
    lay(m)
  end)
  G.on('focus',function(h,offer)
    if h.shade or h.mount then return end
    for i=1,#rows do
      local q=rows[i]
      local d=(q.px-h.x)^2+(q.py-h.y)^2
      if d<2.9 then
        local id=L.prize(q)
        -- In a fight, the button belongs to the blade.
        local m=id and L.sleeper(q)
        if id and not (m and not m.asleep) then offer(sqrt(d)-3,q.px,q.py,{kind='drakes_take',label='Take',x=q.px,y=q.py,name=X.items[id].name,lair=q}) end
      end
    end
  end)
end
return L
