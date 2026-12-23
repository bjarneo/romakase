-- The two queens, their people at peace, the first egg and the four ends of the story.
--   A victory of one people   The hero kills the queen of the other people. The winner is his friend for good and holds the whole road.
--   Peace                     Both queens told him their story, and he brings the first egg to one of them.
--   No end                    The war goes on.
-- A queen who is an enemy is a creature with a bar. A queen who is a friend is a person, and G.gates tells when she is there.
local C=require 'more.winterway.core'
local W=require 'more.winterway.war'
local F={}
local max,min,floor,sqrt=math.max,math.min,math.floor,math.sqrt
local G,World,X,D,P,M
F.LEASH=11                     -- A queen does not go farther than this from her seat.
F.GOLD=1000                    -- What the peace pays.
local gift={silk='silk_bow',coil='fang_spear'}

-- The queen of a people lives when nobody won against her and when she is back from her last fall.
function F.reigns(k)
  local e=C.flag 'end'
  return e~=C.other[k] and G.bossReady(C.queens[k])
end
local function queen(k) for i=1,#G.mobs do local m=G.mobs[i] if m.queen==k and not m.dead then return m end end end
F.queen=queen
local function seat(k) local q=P[k].queen return q[1]+.5,q[2]+.5 end

-- Take the persons away whose time is over, and the queen who became a friend.
local function change()
  local l=C.level(G.hero)
  if not l then return end
  for i=#G.mobs,1,-1 do
    local m=G.mobs[i]
    if m.npc and m.npc.on and m.npc.winter and not G.gates[m.npc.on](m.npc) and not m.dead then
      G.burst(m.x,m.y,m.z+14,10,190,180,200,1.2) G.drop(m) table.remove(G.mobs,i)
    elseif m.queen and not m.dead and C.calm(m.queen) then
      if G.boss==m then G.boss=nil end
      if G.target==m then G.target=nil end
      G.stopDeed(m) G.drop(m) table.remove(G.mobs,i)
    end
  end
  G.populate()
end
-- Seat the queens who are enemies.
local function thrones()
  local l=C.level(G.hero)
  if not l then return end
  for _,k in ipairs{'silk','coil'} do
    if P[k].level==l and C.mood(k)=='war' and C.flag 'end'~='peace' and F.reigns(k) and not queen(k) then
      local x,y=seat(k)
      local h=G.hero
      -- She does not appear beside the hero, unless he comes in this moment.
      if (h.x-x)^2+(h.y-y)^2>6 then
        local m=G.spawn(C.queens[k],G.place(x,y,.5))
        m.queen,m.people,m.gx,m.gy=k,k,nil,nil
        m.fx,m.fy=.2,.98
      end
    end
  end
end
-- A queen stays near her seat. Her people cannot lose her to the other side, so only the hero can kill her.
function W.queen(m,dt)
  local x,y=seat(m.queen)
  local d=(m.x-x)^2+(m.y-y)^2
  local t=m.target
  if m.back2 or t and d>F.LEASH*F.LEASH and (t.x-x)^2+(t.y-y)^2>F.LEASH*F.LEASH then
    m.back2=d>2 and true or nil
    if m.back2 then
      m.target=nil
      m.planT=(m.planT or 0)-dt
      if m.planT<=0 or not m.goX then m.planT=.3 local o=P.levels[P[m.queen].level] local a,b=W.ahead(m,W.field(P[m.queen].level,P[m.queen].queen[1]-o[1],P[m.queen].queen[2]-o[2]),P[m.queen].level) m.goX,m.goY=a or x,b or y end
      G.walk(m,m.goX-m.x,m.goY-m.y,m.def.speed*1.2,dt)
      m.hp=min(m.max,m.hp+m.max*.02*dt)
      return true
    end
    return
  end
  if not t then
    m.wx=nil m.ai=1
    if d>2.4 then m.back2=true end
    if m.hp<m.max then m.hp=min(m.max,m.hp+m.max*.015*dt) end
  end
end
local function royal(m,n,source)
  if m.queen and source and source~=G.hero and not source.pet and source.side~='ally' then
    return m.hp<m.max*.6 and 0 or n*.3
  end
  return n
end

-- The ends --------------------------------------------------------------------------------
-- The hero killed the queen of the people k.
function F.fell(k)
  local o=C.other[k]
  local b=G.hero.bosses[C.queens[k]]
  if b then b.told=true end
  if C.flag 'end'==k then
    -- He killed the queen who won, so no queen is left. After 3 days both are back, and the war starts again.
    C.set('end',nil) C.set('grudge_'..k,nil)
    local d=G.hero.bosses[C.queens[o]] if d and b then d.back,d.told=max(d.back or 0,b.back or 0),true end
    G.say('No queen is left on The Winterway. Both peoples choose a new one, and the war starts again.',C.BAD)
  else
    C.set('end',o)
    C.set('truce_silk',nil) C.set('truce_coil',nil)
    G.hero.rep[k],G.hero.rep[o]=0,0
    G.say('The war is over. The '..C.names[o]..' win The Winterway.',C.GOLD)
    G.say('Speak with their queen in '..C.camps[o]..'.',C.tone[o])
    G.hero.fame=G.hero.fame+60
  end
  C.changed=true C.look()
end
function F.peace(who)
  local h=G.hero
  G.take('first_egg',1)
  C.set('end','peace') C.set('truce_silk',nil) C.set('truce_coil',nil) C.set('grudge_silk',nil) C.set('grudge_coil',nil)
  h.rep.silk,h.rep.coil=0,0
  for _,q in ipairs{'silk','coil'} do if C.count(gift[q])==0 and not (h.gear.weapon and h.gear.weapon.id==gift[q]) and not C.flag('gift_'..q) then C.set('gift_'..q,true) C.hand(G.item(gift[q])) end end
  C.ember()
  h.gold,h.fame,h.honour=h.gold+F.GOLD,h.fame+120,h.honour+80
  h.cheer=true
  G.say('The war of The Winterway is over. Both peoples keep the egg together.',C.GOLD) G.sound('triumph')
  G.say('Both queens pay you '..F.GOLD..' gold. A market opens on The Long Bridge.',C.GOLD)
  C.changed=true C.look()
end
-- The people that won thanks the hero one time.
local function thanks(k)
  local h=G.hero
  if C.flag('gift_'..k) then return false end
  C.set('gift_'..k,true)
  C.hand(G.item(gift[k])) h.gold,h.honour=h.gold+500,h.honour+20
  G.say('She adds 500 gold.',C.GOLD) G.sound('triumph')
  return true
end

function F.game(g,kit)
  G=g World,X,D,P=C.World,C.X,C.D,C.P
  for _,k in ipairs{'silk','coil'} do X.creatures[C.queens[k]].harm=royal end
  G.gates.winter_silk=function() return C.calm 'silk' and C.flag 'end'~='coil' end
  G.gates.winter_coil=function() return C.calm 'coil' and C.flag 'end'~='silk' end
  G.gates.winter_silk_queen=function() local m=C.mood 'silk' return m~='war' and m~='peace' and F.reigns 'silk' end
  G.gates.winter_coil_queen=function() local m=C.mood 'coil' return m~='war' and m~='peace' and F.reigns 'coil' end
  G.gates.winter_peace=function() return C.flag 'end'=='peace' end
  G.on('spawn',function(m)
    if not m.npc or not m.npc.winter then return end
    -- The other people does not attack a trader or a healer.
    m.calm=true
    local c=X.creatures[m.npc.look]
    if c then m.def.voice,m.def.pitch,m.def.size,m.shadow=c.voice,c.pitch,c.size,min(4,c.size or 2) end
  end)
  G.on('winterway',change)
  local t=0
  G.on('update',function(dt)
    if G.hero.y<D.LAND then return end
    t=t-dt
    if t<=0 then t=.5 thrones() end
  end)
  G.on('visit',function() if G.hero.y>=D.LAND then thrones() end end)
  -- A queen that the hero kills carries the ember.
  G.on('kill',function(m,_,mine)
    if not m.queen or not mine then return end
    -- When no queen is left, the usual line about the other camp is wrong.
    if C.flag 'end'==m.queen then m.boss=setmetatable({away='Both camps of The Winterway stay without a queen for 3 days.'},{__index=m.boss}) end
    if not C.flag 'ember' and C.count 'ember_2'==0 then
      local drops={{'ember_2',1,1}} for _,q in ipairs(m.def.drops) do drops[#drops+1]=q end
      m.def=setmetatable({drops=drops},{__index=m.def})
      C.set('due',true)
    end
    F.fell(m.queen)
  end)
  local dueT=0
  G.on('update',function(dt)
    dueT=dueT-dt
    if dueT>0 then return end
    dueT=2
    if C.flag 'due' and C.count 'ember_2'>0 then C.set('due',nil) C.set('ember',true) end
  end)
end

-- Talks ------------------------------------------------------------------------------------------
local story={
  silk={'You fight well for somebody with two legs. My people will not touch you. Sit.','There was one egg before all others. My mothers wrapped it in silk and carried it below the mountain.',
    'One night the snakes came across the bridge. In the morning the nest was empty. They stole the first egg.','For this, we fight. We do not forget. A thread does not forget who cut it.'},
  coil={'You smell of our enemies. That is a good smell. Come close to the warm water.','There was one egg before all others. My mothers lay around it and kept it warm, below the mountain.',
    'One night the spiders came across the bridge with nets. In the morning the nest was cold. They stole the first egg.','For this, we fight. We shed our skin each year, and the anger stays.'}}
local both={silk='The same night, you say? And their nest was empty too? Then who has it? Something behind the waterfall looks at us. Nobody goes there.',
  coil='Their nest was empty in the same night? Then somebody lies, or somebody else took it. The eyes behind the waterfall see everything. Ask them.'}
local wait={silk={'Do not bring your fire near the tents.','The bridge is ours today. Tomorrow we ask again.'},coil={'The water is warm. Rest, but do not sleep on the eggs.','They count their dead with threads. We count with skins.'}}
local won={silk={'The road is ours, from the copper to the ice. You carried a part of that.','Take this. My best worker needed a winter for it.'},coil={'The road is ours, from the ice to the copper. The mountain is quiet now.','Take this. Two of my own teeth are in it.'}}
local late={silk='The tents are full, and nobody sharpens a hook at night. That is new.',coil='The young ones sleep in the open. That is new.'}
-- The hero shows the egg to the queen who won the war.
local found={silk='So it lay behind the waterfall, all the years. Then she did not lie, and she is dead. Keep it. I cannot look at it.',
  coil='Behind the waterfall? In the cold, all the years? Then she told the truth, and she is dead. Take it away. Please.'}
local shame={silk='You killed one of my hands, here, in the peace. Go, before I forget that I am old.',coil='There is blood of my people on you. The peace holds. Do not ask me why.'}
local calm={silk={'Threads on one half, scales on the other half. It never belonged to one of us.','My people sell silk to snakes. My mother turns in her web.'},
  coil={'It hatches in a hundred years, or it does not. We wait together now.','The spiders sing at night. It is terrible. We listen.'}}
local offer={silk='You carry it. I feel the warmth through your pack. Threads on one half, and scales on the other half. Will you give it to both of us?',
  coil='I can smell it. Scales on one half, and threads on the other half. Then we both lost it. Will you give it to both of us?'}
F.story,F.offer=story,offer
local function talk(k) return function(m)
  local h=G.hero
  local function say(text,o) o=o or {} G.open('say',{who=m.name,text=text,ask=o.ask,yes=o.yes,done=o.done}) end
  local e=C.flag 'end'
  if e=='peace' and C.mood(k)=='war' then return say{shame[k]} end
  if e=='peace' then return say{calm[k][h.play%2<1 and 1 or 2]} end
  if e==k then
    if C.flag 'due' then
      -- The body of the other queen went into the ground with the ember.
      local lies for _,b in ipairs(G.bodies) do for _,it in ipairs(b.items or {}) do if it.id=='ember_2' then lies=true end end end
      if not lies and C.count 'ember_2'==0 then return say({'You left something warm beside the other queen. It burned a hole in my basket.','It wants to go down. I do not want to go with it. Take it.'},{done=function() C.set('due',nil) C.ember() end}) end
    end
    if not C.flag('gift_'..k) then return say(won[k],{done=function() thanks(k) end}) end
    if G.count 'first_egg'>0 then return say{found[k]} end
    return say{late[k]}
  end
  if C.bearer() and G.count 'first_egg'>0 then
    return say({offer[k]},{yes='Give the egg',ask=function() F.peace(k)
      G.open('say',{who=m.name,text={'Both halves. Then it was never theirs, and never ours.','Tell them on the bridge that nobody fights today. And nobody fights tomorrow.','Take this ember. It lay in the old nest. It always wants to go down, and we never knew why.'}}) end})
  end
  if not C.flag('trust_'..k) then
    local list={unpack(story[k])}
    return say(list,{done=function()
      C.set('trust_'..k,true) C.changed=true
      G.say('You know the story of the '..C.names[k]..' now.',C.tone[k]) G.sound('rank')
      if C.flag('trust_'..C.other[k]) then G.say('Both queens tell the same story. Who has the first egg?',C.GOLD) end
    end})
  end
  if C.flag('trust_'..C.other[k]) and G.count 'first_egg'==0 then return say{both[k]} end
  say{wait[k][h.play%2<1 and 1 or 2]}
end end
F.talk=talk

function F.deeds(m)
  M=m C.M=m
  M.roles.winter_silk_queen=talk 'silk'
  M.roles.winter_coil_queen=talk 'coil'
  M.kit.labels.winter_nest='Take the egg'
  M.do_.winter_nest=function()
    if C.flag 'egg' then return end
    if #G.hero.pack>=G.SLOTS then return M.kit.deny('Your pack is full.') end
    C.set('egg',true)
    C.hand(G.item 'first_egg') C.changed=true C.look()
    G.say('Threads cover one half of it, and scales cover the other half.',C.GOLD) G.sound('rank')
    -- The eyes that sleep in this hall wake up.
    for _,e in ipairs(G.mobs) do if e.mob=='deep_eye' and not e.dead then e.target,e.alert=G.hero,12 e.ability=min(e.ability or 1,.6) end end
    G.focusT=0
  end
end
return F
