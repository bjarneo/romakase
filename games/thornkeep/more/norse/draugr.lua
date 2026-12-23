-- The draugr. He falls, and 6 seconds later he stands up again. Fire ends him, and so does a heavy last blow.
-- m.norse holds his state: up is the time of the next change, rise is true while he gets up, and sleep is true for one that
-- lies in his grave and waits. His white eyes stay lit on the ground.
local C=require 'more.norse.core'
local R={}
local DOWN,WARN,RISE,HEAVY=6,2.4,1.25,.25
R.DOWN,R.HEAVY=DOWN,HEAVY
local WAKE=4.6                 -- A sleeper gets up when the hero comes this close.
local G,X,forms
local max=math.max
local earth={up=30,life=.7,fall=70}
local dim={150,196,235,30}
local rally                    -- The deed of the chief that calls the fallen back.
local function burning(t,o) return (o.fire or 0)>0 or (t.burnT or 0)>0 end
-- The last blow of a row, a critical blow, the blow of a gallop, a giant, and each blow of a quarter of his health are heavy.
function R.heavy(t,n,source,o)
  if o.crit or n>=t.max*HEAVY then return true end
  local h=G.hero
  if source~=h then return source and source.def and (source.def.size or 2)>3 or false end
  if not o.skill then return false end
  if h.mount and (h.run or 0)>=G.RUSH then return true end
  local d=X.items[G.weapon().id]
  return not d.ranged and h.form==(forms[d.style] or 3)
end
-- The dead of a grave field belong to the night. In the morning, the earth takes back each one that does not fight.
local function morning(m)
  if not (m.spawner and m.spawner.on) or m.target or G.night() then return false end
  G.burst(m.x,m.y,m.z+3,16,120,108,90,1.6,earth)
  G.drop(m) m.dead=true
  return true
end
local function lie(m,q,time)
  G.stopDeed(m)
  m.wind,m.stun,m.poison,m.poisonT,m.bleed,m.bleedT,m.after,m.wx=nil,0,nil,nil,nil,nil,0,nil
  q.up,q.rise,q.blink=G.time+time,nil,nil
  m.hold='lie'
end
local function fall(m,q)
  lie(m,q,DOWN)
  q.falls=(q.falls or 0)+1
  G.act(m,'collapse',1.1)
  G.voice(m,'fall') G.sound('fall',m)
  G.burst(m.x,m.y,m.z+4,14,120,108,90,1.8,earth)
  if C.once('draugr_fell','The draugr lies still, but his eyes do not go out.',C.PALE) then G.sound('norse_eyes',m) end
end
-- Let him stand up. A chief can call him before the time.
local function rise(m,q)
  if q.sleep then q.sleep=nil else m.hp=max(m.hp,m.max*max(.25,.6-.12*(q.falls or 1))) end
  q.rise,q.up,m.hold,m.shine=true,G.time+RISE,nil,nil
  G.act(m,'rise',RISE)
  G.voice(m,'call',1,true)
  G.burst(m.x,m.y,m.z+3,16,120,108,90,2,earth)
  if (q.falls or 0)>0 then C.once('draugr_rose','He stands up again. Use fire, or end him with the last blow of a row.',C.PALE) end
end
R.rise=rise
function R.sleeps(m) return m.norse and m.norse.sleep end
function R.down(m) local q=m.norse return q and q.up and not q.rise or false end
function R.sleep(m)
  local q=m.norse or {} m.norse=q
  lie(m,q,1e9)
  q.sleep=true
end
function R.update(m,dt)
  local q=m.norse
  if (not q or not q.up or q.sleep) and morning(m) then return true end
  if not q or not q.up then
    -- A chief who sees a fallen man calls at once, but not more than one time in 8 seconds.
    if m.mob=='draugr_chief' and m.target and (m.callT or 0)<G.time then
      m.callT=G.time+.5
      for i=1,#G.mobs do
        local o=G.mobs[i]
        if o~=m and not o.dead and R.down(o) and not o.norse.sleep and C.far(o,m)<81 then m.callT=G.time+8 G.startDeed(m,rally,m.target,G.dist(m,m.target)) return true end
      end
    end
    return
  end
  local left=q.up-G.time
  if q.rise then
    if left>0 then return true end
    q.up,q.rise,m.cool=nil,nil,.4
    m.target=G.hero.shade and m.target or G.hero
    return
  end
  if q.sleep then
    m.hold='lie'
    local h=G.hero
    if not h.shade and C.far(m,h)<(h.sneak and 1.3 or WAKE)^2 then rise(m,q) end
    return true
  end
  m.hold='lie'
  if left<=0 then rise(m,q) return true end
  if left<=WARN then
    -- The eyes blink faster and faster, and their small light goes with them.
    if not q.blink then q.blink=true G.act(m,'blink',WARN) G.sound('norse_eyes',m) end
    local u=1-left/WARN
    m.shine=math.sin(u*u*62)>-.35 and m.def.light or false
  else m.shine=dim end
  return true
end
local function stop(m,word) G.word(m,word,word=='Burned' and 'ffa040' or 'ffda48') m.shine=nil if m.norse then m.norse.up=nil end end
function R.harm(m,n,source,o)
  local q=m.norse
  local hot=burning(m,o)
  if q and q.up and not q.rise then
    if q.sleep then
      if hot or R.heavy(m,n,source,o) then stop(m,hot and 'Burned' or 'Broken') return max(n,m.hp+1) end
      rise(m,q)
      return n
    end
    if hot or R.heavy(m,n,source,o) then stop(m,hot and 'Burned' or 'Broken') return max(n,m.hp+1) end
    if source==G.hero and (q.hint or 0)<G.time then q.hint=G.time+1.6 G.word(m,'Too weak',C.PALE) G.sound('norse_clink',m,.6) end
    return C.stop(o)
  end
  if n<m.hp then return n end
  if hot or R.heavy(m,n,source,o) then stop(m,hot and 'Burned' or 'Broken') return n end
  if not q then q={} m.norse=q end
  fall(m,q)
  -- One point of health stays, so the rules of the game do not take the body away.
  m.hp=n+1
  return n
end
-- Hold the torch to a draugr on the ground.
function R.burn(f)
  local m,h=f.mob,G.hero
  if m.dead or not R.down(m) or not C.flame() then return end
  if G.dist(m,h)>2.6 then return end
  G.act(h,'raise',.5)
  G.sound('flame_ignite',m)
  G.burst(m.x,m.y,m.z+6,26,255,170,70,2.2,{up=60,life=.8,fall=-20})
  C.once('draugr_burned','The fire eats what holds him together. He stays down.',C.GOLD)
  G.hurt(m,40,h,{fire=20,magic=true})
end

function R.data(X,kit)
  local mob=kit.mob
  local light={190,222,255,46}
  local function row(id,name,hp,lo,hi,ar,speed,time,reach,sight,gold,o)
    o.dead,o.folk,o.voice,o.light,o.update,o.harm=true,true,'draugr',light,R.update,R.harm
    mob(id,name,hp,lo,hi,ar,speed,time,reach,sight,gold,'foe',o)
  end
  row('draugr','Draugr',128,13,21,8,2.3,1.5,1.85,8,38,{size=3,xp=58,gear=.3,carries={'broadsword','axe','round_shield','mace'},drops={{'bonedust',1,3},{'silver_ore',1,2,.25}}})
  row('draugr_chief','Barrow Chief',280,17,28,12,2.2,1.6,2,9,120,{size=3,xp=125,gear=.8,pitch=.86,carries={'greataxe','axe','longsword'},drops={{'bonedust',2,5},{'silver_ore',2,4,.6}}})
  X.creatures.draugr.deeds={
    {id='chop',act='heavy',form='circle',from='ahead',r=1.2,time=1.05,rest=.8,wait=6,far=2.4,dmg=1.8,push=.7},
    {id='cut',act='sweep',form='cone',r=2.5,half=1,cut=1,time=1,rest=.7,wait=7,far=2.4,dmg=1.5,push=.8},
    {id='cold_hand',act='grab',form='line',r=2.4,half=.5,kind='frost',time=.95,rest=.6,wait=9,far=2.3,dmg=1.1,hit={root=1.1,cold=2}}}
  X.creatures.draugr_chief.deeds={
    {id='chop',act='heavy',form='circle',from='ahead',r=1.45,time=1.15,rest=.8,wait=6,far=2.6,dmg=1.9,push=1},
    {id='cut',act='sweep',form='cone',r=3,half=1.1,cut=2,time=1.15,rest=.7,wait=6,far=2.8,dmg=1.6,push=1},
    -- His call brings each fallen man back at once.
    {id='rally',act='roar',form='ring',r=4,r0=1.2,kind='shadow',time=1.5,rest=.7,wait=8,far=9,dmg=.7,hit={slow=1.5},words={'Up. The night is young.','Who told you to lie down?'},
      land=function(m) for _,q in ipairs(G.mobs) do if q~=m and not q.dead and R.down(q) and C.far(q,m)<81 then rise(q,q.norse) end end end}}
  rally=X.creatures.draugr_chief.deeds[3]
end
function R.game(g)
  G,X,forms=g,C.X,require('motion').forms
  -- The dead of a grave field lie in the earth until somebody comes.
  G.on('spawn',function(m) if m.spawner and m.spawner.on and (m.mob=='draugr' or m.mob=='draugr_chief') then R.sleep(m) end end)
end
function R.deeds()
  G.on('focus',function(h,offer)
    if h.shade or h.mount or not C.flame() then return end
    -- The time is short, so the draugr comes before each other thing on the ground.
    for i=1,#G.mobs do
      local m=G.mobs[i]
      if (m.mob=='draugr' or m.mob=='draugr_chief') and R.down(m) then
        local d=G.dist(m,h)
        if d<2 then offer(d-4,m.x,m.y,{kind='norse',label='Burn',run=R.burn,soon=function(f) return not f.mob.dead and R.down(f.mob) end,mob=m,x=m.x,y=m.y}) end
      end
    end
  end)
end
return R
