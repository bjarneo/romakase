-- Giants that sleep. A golem lies as a heap of stones, and a treant stands like a tree by day. They wake up when the hero comes close.
-- A giant that sleeps has the side still, so nobody fights it and the small map does not show it.
local A={}
-- The field sleep of a creature: its pose, the part of these creatures that sleeps when they appear, and the line in the journal when
-- one wakes up. chips is the colour of the stones or the leaves that it shakes off. With day, it sleeps by day only.
-- A pack gives this field to a creature of its own, and the creature sleeps too.
local STONES,LEAVES={168,156,140},{112,150,64}
local sleeps={
  golem={pose='kneel',part=.65,text='The stones move. A golem wakes up.'},
  ember_golem={pose='kneel',part=.65,chips={240,132,52},text='Fire runs through the stones. A golem wakes up.'},
  ice_golem={pose='kneel',part=.65,chips={200,232,248},text='The ice cracks. A golem wakes up.'},
  treant={pose='sleep',part=.85,day=true,text='The tree opens its eyes.'},
  blight={pose='sleep',part=.7,day=true,chips={164,62,90},text='The dead tree opens its eyes.'}
}
-- The distance in tiles that wakes a giant when the hero walks, sneaks or rides, and the one at which it lies down again.
local NEAR,SNEAK,RIDE,AWAY=3.2,1.4,4.5,8
local LULL=9         -- Seconds without a foe until a giant lies down again.
local FIRST=1.5      -- The factor for the damage of the first blow against a giant that sleeps.
local RISE=1.3       -- Seconds until a giant stands.
A.sleeps,A.near,A.sneak,A.lull=sleeps,NEAR,SNEAK,LULL

function A.data(X)
  for id,q in pairs(sleeps) do X.creatures[id].sleep=q end
  local r=X.rumours
  r[#r+1]='A heap of stones in the hills can be a golem that sleeps. Sneak close and strike first.'
  r[#r+1]='A treant sleeps by day. Look for a face in the bark before you rest below a tree.'
  -- Cracks, eyes and mist light the ground at night and in a cave.
  X.creatures.ember_golem.light={255,132,48,46,fire=true}
  X.creatures.ice_golem.light={110,205,255,36}
  X.creatures.wraith.light={96,190,225,30}
  X.creatures.widow_wind.light={196,110,255,50}
end

function A.game(G)
  local World,X,LAND=require 'world',require 'data',require('defs').LAND
  local rnd,max,min,sin,cos,pi=math.random,math.max,math.min,math.sin,math.cos,math.pi
  -- A treant walks at night. In a cave it does not know the hour. A champion never sleeps, because its ring shows its place.
  local function tired(m) return not m.champion and (not m.def.sleep.day or m.y>=LAND or not G.night()) end
  local function sleep(m)
    m.asleep,m.side,m.hold,m.lull,m.struck=true,'still',m.def.sleep.pose,0,nil
    m.target,m.wind,m.wx=nil,nil,nil
  end
  local function wake(m,loud)
    m.asleep,m.side,m.hold,m.lull=nil,m.def.side,nil,0
    -- A large creature can roar when it meets the hero. A giant that wakes up has met the hero, so it stands up without a break.
    m.met=loud or m.met
    m.cool=max(m.cool,.4)
    G.act(m,'wake',RISE)
    local stone=m.def.sleep.pose=='kneel'
    local c=m.def.sleep.chips or stone and STONES or LEAVES
    if stone then G.burst(m.x,m.y,m.z+4,14,c[1],c[2],c[3],1.7,{up=34,life=.7}) else G.burst(m.x,m.y,m.z+44,12,c[1],c[2],c[3],1.5,{up=12,life=1.3,fall=34}) end
    if not loud then return end
    m.alert=max(m.alert or 0,6)
    G.say(m.def.sleep.text,'ffb45a')
    G.sound(stone and 'boom' or 'chop',m)
    if G.voice then G.voice(m,'call') else G.sound('growl',m) end
    if stone then G.shake=min(1,G.shake+.25) end
  end
  -- Return true while the giant sleeps.
  local function doze(m,dt)
    local h=G.hero
    local dx,dy=h.x-m.x,h.y-m.y
    local d=dx*dx+dy*dy
    if m.asleep then
      local near=h.sneak and SNEAK or h.mount and not X.mounts[h.mount].quiet and RIDE or NEAR
      if (m.alert or 0)>0 or h.hp>0 and not h.shade and d<near*near and World.sight(m.x,m.y,h.x,h.y) then wake(m,true)
      elseif not tired(m) then wake(m) end
      return true
    end
    -- A giant that finds nobody lies down again where it stands.
    if not m.spawner or m.target or m.wind or (m.alert or 0)>0 or d<AWAY*AWAY or not tired(m) then m.lull=0 return end
    m.lull=(m.lull or 0)+dt
    if m.lull>LULL then sleep(m) end
  end
  -- Return the damage of a blow. Damage without a source, such as poison, wakes a giant too.
  local function struck(m,amount,o)
    if not m.asleep then return amount end
    m.alert=6
    if m.struck then return amount end
    -- A giant that a blow stuns wakes up later. It pays only for the first blow.
    m.struck,o.crit=true,true
    if not o.quiet then G.word(m,'Asleep','c89aff') end
    return amount*FIRST
  end
  -- Teach a creature to sleep when the first one appears. Its own rules, from another pack, run after these.
  local ready={}
  local function teach(c)
    local update,harm=c.update,c.harm
    c.update=function(m,dt) return doze(m,dt) or update and update(m,dt) end
    c.harm=function(m,amount,source,o)
      amount=struck(m,amount,o)
      return harm and harm(m,amount,source,o) or amount
    end
    ready[c]=true
  end
  G.on('spawn',function(m)
    local q=m.def.sleep
    if q then
      if not ready[m.def] then teach(m.def) end
      -- Only a giant that lives in the land sleeps. One that somebody calls comes to fight.
      if m.spawner and not m.target and tired(m) and rnd()<q.part then
        sleep(m)
        -- It shows its front to the player, so the nose in the bark and the head between the stones are a hint.
        local a=rnd(0,2)*pi/4
        m.fx,m.fy=cos(a),sin(a)
      end
    end
    -- The ground still shows through a ghost, but its eyes and claws stay clear.
    if m.def.ghost then m.alpha=200 end
  end)
end
return A
