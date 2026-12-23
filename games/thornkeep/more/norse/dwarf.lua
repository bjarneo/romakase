-- The dwarfs of the pass: the night watch on the road and the smith who works only at night.
-- The rules for the sun and for a strong light come from the pack hoard. The sun turns them to stone, and the night wakes them.
local C=require 'more.norse.core'
local W={}
local rnd=math.random
local PATIENCE,ANGER=4.5,24    -- The seconds that the watch bears a light in his eyes, and the seconds of his anger.
local SMITH,WATCH='Bruni Halfmoon','Vestri Nightwalker'
W.SMITH,W.PATIENCE=SMITH,PATIENCE
local G,X,Hoard
local old                      -- The rule for a dwarf from the pack hoard.
local function day() return Hoard and Hoard.sunny() end

-- The night watch --------------------------------------------------------------------------
local calm={'The road is clear. Clear is a strong word.','Walk in the dark. It is safer than your torch.','Two of us keep this pass. The other one is the wind.','I count the steps. Four thousand, each night.','Three voices up there tonight. One troll.'}
local cold={'Put the light out, friend.','My eyes. I said it kindly.','Out with it, or I put it out.'}
function W.news()
  local n=C.flag 'stones' or 0
  if n>=2 then return 'Two stones stand on two passes now, and no voices. I walk slower. There is time.' end
  if C.flag 'stone1' then return 'He stands up there and does not argue. The sun did that. The one in Frostmark still talks.' end
  return 'A troll with three heads sits up the pass. He cannot bear a bell, and he cannot bear the morning. Keep him busy until the sun comes.'
end
function W.watch(m,dt)
  local busy=old(m,dt)
  if m.petrified or m.turning then return true end
  local h=G.hero
  local q=m.norse
  if not q then q={at=1,t=0} m.norse=q end
  if m.angry then return busy end
  -- He walks from one end of his way to the other.
  local l=C.P.watch
  if not m.target and not busy then
    local p=l[q.at]
    q.t=q.t-dt
    -- The rules for a calm creature choose a walk of their own when the time m.ai ends, so it never ends here.
    if q.t>0 then m.wx,m.ai=nil,1
    elseif (p[1]-m.x)^2+(p[2]-m.y)^2<1.2 then q.at,q.t=q.at%#l+1,2.5+rnd()*4
    else m.wx,m.wy,m.ai=p[1],p[2],1 end
  end
  local d=C.far(m,h)
  local bright=d<30 and C.shines() and not C.flag 'watch_friend'
  if bright then
    if not q.bright then q.bright,q.said=0,0 end
    q.bright=q.bright+dt
    G.face(m,h.x,h.y) m.wx=nil
    local step=q.bright>PATIENCE*.66 and 3 or q.bright>1.8 and 2 or 1
    if step>q.said then q.said=step G.speak(m,cold[step]) if not busy then G.act(m,'cover',.8) end end
    if q.bright>=PATIENCE then
      q.bright=nil
      G.speak(m,'You were told.')
      m.angry,m.angryT,m.target,m.alert=h,ANGER,h,6
      C.once('watch_angry','A strong light hurts a stone dwarf. Put your torch away near him.',C.PALE)
      return
    end
    return true
  elseif q.bright then
    q.bright=q.bright-dt*2
    if q.bright<=0 then q.bright=nil G.speak(m,'Better. Go on, then.') end
  end
  return busy
end
local function talk(f)
  local m,h=f.mob,G.hero
  G.face(m,h.x,h.y) m.wx,m.ai=nil,6
  if m.norse then m.norse.t=5 end
  if m.petrified then
    if C.once('watch_stone') then return C.say(m,{'A dwarf of stone stands at the road. He looks along the pass.','His lamp is out, but the oil in it is fresh.'}) end
    G.say('He is stone until the night.') return
  end
  if C.once('watch_met') then
    return C.say(m,{'Vestri. Night watch. I keep the road, and the road keeps me awake.','By day I stand here too, but then I am better company for birds.',W.news(),'If something goes blunt on him, look for my cousin Bruni. Her fire burns down the road, at night.'},{done=function() C.set('watch_friend',true) G.say('The night watch of Copper Pass knows your face now.',C.GOLD) end})
  end
  local n=(C.flag 'watch_said' or 0)%(#calm+1)+1
  C.set('watch_said',n)
  G.speak(m,n>#calm and W.news() or calm[n])
end

-- The smith --------------------------------------------------------------------------------
local work,ring=0,0
local function look(m,on)
  m.petrified=on or nil
  m.look=G.look(on and 'stone_dwarf_smith_stone' or 'stone_dwarf_smith')
end
local function smith(m,dt)
  local q=C.P.smith
  if day() then
    if not m.petrified then
      if m.turning then
        m.turning=m.turning-dt
        if m.turning<=0 then m.turning=nil look(m,true) G.burst(m.x,m.y,m.z+12,10,170,166,160,1.1) end
      elseif C.far(m,G.hero)<200 and m.met then m.turning=1.5 G.act(m,'petrify',1.7,1.3) G.sound('hoard_petrify',m)
      else look(m,true) end
    end
    -- A stone does not talk. The words stay in their field, because the picture reads them until the time is 0.
    if m.petrified then m.wordsT=0 end
    m.met=true
    return true
  end
  m.met=true
  if m.petrified then look(m,false) G.burst(m.x,m.y,m.z+12,16,150,146,140,1.6) G.sound('hoard_petrify',m,.7,1.4) end
  -- She works at her anvil until somebody talks to her.
  m.wx=nil
  local h=G.hero
  if m.ai and m.ai>0 and C.far(m,h)<5 then m.ai=m.ai-dt return true end
  work=work-dt
  if work<=0 then
    work=2.6+rnd()*1.4
    G.face(m,q.anvil[1]+.5,q.anvil[2]+.5)
    G.act(m,'forge',1.8) ring=.9
  end
  if ring>0 then
    ring=ring-dt
    if ring<=0 then G.sound('norse_hammer',m) G.burst(q.anvil[1]+.5,q.anvil[2]+.5,m.z+14,10,255,190,80,1.8) end
  end
  return true
end
function W.mendCost() local c=C.M.repairCost() return math.max(4,math.floor(c*.8)) end
C.folk[SMITH]=function(m,h)
  if m.petrified then
    if C.once('smith_stone') then return C.say(m,{'A dwarf of stone holds a hammer over her anvil. The hammer did not come down yet.','The coal in the forge is still warm. She worked last night.'}) end
    G.say('She is stone until the night. The coal is warm.') return true
  end
  if C.once('smith_met') then
    return C.say(m,{'Bruni Halfmoon. I work when the sun does not. Do not make a joke about it. I know all of them.','I mend what the rime giants break, and I cast bells. A troll cannot bear a bell. Nobody knows why, and nobody asks him.','Look at my shelf. Quick, the night is short.'},{done=function() G.open('shop',{mob=m,role='norse_smith'}) end})
  end
  local cost,l=C.M.repairCost()
  if #l>0 and (m.askedT or -99)<G.time-20 then
    m.askedT=G.time
    cost=W.mendCost()
    local shield=h.gear.shield
    local broken=shield and (shield.wear or 0)>=100
    return C.say(m,{broken and 'That was a shield once. A rime giant looked at it, yes? I know the cracks.' or 'Your gear has a cough. I hear it from here.','I mend all of it for '..cost..' gold. The day smiths ask for more.'},{yes='Mend it',ask=function()
      if h.gold<cost then G.say('You need '..cost..' gold.',C.BAD) G.sound('deny') return end
      h.gold=h.gold-cost
      for _,it in ipairs(l) do it.wear=nil end
      G.recalc()
      G.act(m,'forge',1.8) G.sound('norse_hammer',m) G.say('Bruni mends all that you wear.',C.GOLD)
    end})
  end
end

function W.data(X,kit)
  local guard=X.creatures.stone_dwarf_guard
  old=guard.update
  kit.mob('norse_watch','Night Watch',240,14,22,16,2.7,1.5,1.8,8,20,'calm',{size=3,xp=60,look='stone_dwarf_guard',dwarf=true,dark=true,folk=true,voice='dwarf',pitch=.92,update=W.watch,harm=guard.harm,deeds=guard.deeds})
  X.shops.norse_smith={sell={'troll_bell','torch','warhammer','mace','axe','kite','round_shield','helm','iron','pickaxe'},buy={'weapon','armor','tool','good','jewel'},teach={'smithing','hafted'}}
  local l=X.shops.norse_smith.sell for i=#l,1,-1 do if not X.items[l[i]] then table.remove(l,i) end end
end
function W.game(g)
  G,X=g,C.X
  Hoard=require 'more.hoard.core'
  if not Hoard.sunny then Hoard=nil end
  G.on('spawn',function(m)
    if m.mob=='norse_watch' then m.name=WATCH end
    if m.npc and m.npc.name==SMITH then
      m.def.update,m.def.harm=smith,function(t,n,source,o) return C.stop(o) end
      if day() then look(m,true) end
    end
  end)
end
function W.deeds()
  G.on('focus',function(h,offer)
    if h.shade then return end
    for i=1,#G.mobs do
      local m=G.mobs[i]
      if m.mob=='norse_watch' and not m.angry and not m.dead and not m.turning then
        local d=G.dist(m,h)
        if d<2.8 then offer(d-.5,m.x,m.y,{kind='norse',label=m.petrified and 'Look' or 'Talk',run=talk,mob=m,x=m.x,y=m.y,name=m.name}) end
      end
    end
  end)
end
return W
