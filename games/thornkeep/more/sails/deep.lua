-- The monsters of the open sea: the kraken with its six arms and its head, and the black head that rises when the sea is still.
-- The figures and their movements come from more/sea.lua. This file is their mind.
local K={}
local floor,ceil,min,max,abs,sqrt,sin,cos,atan2,pi=math.floor,math.ceil,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.atan2,math.pi
local rnd=math.random
local L=require 'more.sails.lanes'
local W=require 'more.sails.wares'
local P=require 'more.sails'
local GOLD,GOOD,BAD,DEEP='ffda48','aade78','ff6a7a','9ad8e0'
local G,S,World
local function pick(t) return t[rnd(#t)] end
local function flags() return G.hero.flags end
K.NAME='Hafgufa'
-- Where they live. x0, y0, x1 and y1 are the corners of a part of the sea.
-- The kraken lives in the deep middle and in the strait before the southern land. The water around the wreck between them stays free.
K.waters={kraken={{474,90,536,300},{498,378,532,496}},black={{62,398,132,492}}}
local function inside(l,x,y) for i=1,#l do local q=l[i] if x>q[1] and y>q[2] and x<q[3] and y<q[4] then return true end end return false end
local fight                             -- The state of the present fight: kind, stage, t, s, arms, dead and head.
local restT={kraken=0,black=0}
function K.state() return fight end

-- The six arms around a hull: a place along the keel and a side. Each arm can reach a mast.
K.slots={{2.75,1},{2.35,-1},{.35,1},{-.1,-1},{-3.1,1},{-3.45,-1}}
local masts={2.3,.55,-3.86}
local function vol(s) return (S.beam(0)+.55) end
local function floorOf(m) return m.z or S.SEA end
-- Bring a body to its place beside the hull. It moves with the ship.
local function keepSide(m,s)
  local u,side=m.slot[1],m.slot[2]
  local v=side*(S.beam(u)+.5/(s.k or 1))
  m.x,m.y=S.world(s,u,v) m.hx,m.hy=m.x,m.y
  m.z=S.SEA
end
local function faceDeck(m,s) local x,y=S.world(s,m.slot[1],0) G.face(m,x,y) end
-- A mark on a deck belongs to the ship, although its body is in the water beside it.
local function mark(m,s,act,o)
  local form,x,y,q=G.sea.mark(m,act,o)
  local z=G.mark(form,x,y,q)
  z.ship=s z.walled=nil if z.count then z.count=0 end
  return z
end
local function hurtHull(s,n,m) S.hurt(s,n,nil,m and m.x,m and m.y) end

-- What an arm does ------------------------------------------------------------------------------------------
local function free(m,hurt)
  local e=m.holds
  m.holds=nil
  if not e then return end
  -- He gets some seconds of peace before the next arm takes him.
  e.air,e.stun,e.gripped,e.freeT=nil,.4,nil,G.time+9
  local s=fight and fight.s
  if e.dead then return end
  if s and not s.sunk and not s.gone then
    local u,v=S.spot(s,m.slot[1]*.8,0)
    S.aboard(s,e,u,v)
    G.burst(e.x,e.y,(e.z or 16)+4,8,214,236,244,1)
    if hurt then G.hurt(e,e.max*.4,m,{pure=true}) else G.speak(e,pick{'Thank you, captain!','I saw its mouth!','Never again fish for supper.'}) end
  end
end
local function rest(m,t) m.doing,m.t=nil,t or 1.4+rnd()*1.6 G.sea.free(m) free(m) end
local acts={}
function acts.slam(m,s,q)
  if q==0 then
    faceDeck(m,s)
    G.sea.raise(m,{ship=s})
    m.t=1.35
    m.mark=mark(m,s,'heavy',{time=1.35,dmg=24,hit={push=1.4},shape=false})
    m.hitAt=G.time+1.35
    G.sound('deep_swing',m)
    G.sea.strike(m,1.9,1.35,{ship=s})
    return
  end
  if m.hitAt and m.hitAt<=G.time then m.hitAt=nil hurtHull(s,9,m) G.sound('ship_crash',m,.8) G.shake=max(G.shake,.45) if rnd()<.4 then S.scar(s) end m.t=.6 return end
  if not m.hitAt then rest(m) end
end
function acts.sweep(m,s,q)
  if q==0 then
    faceDeck(m,s)
    m.t=1.5
    m.mark=mark(m,s,'sweep',{time=1.5,dmg=19,hit={push=2.4},shape=false})
    G.sea.strike(m,2.1,1.5,{act='sweep',ship=s})
    m.hitAt=G.time+1.5
    G.sound('deep_swing',m)
    return
  end
  if m.hitAt and m.hitAt<=G.time then m.hitAt=nil hurtHull(s,4,m) G.sound('whistle',m,.5,.5) m.t=.7 return end
  if not m.hitAt then rest(m) end
end
-- The arm winds around a mast and tears the sails. A seventh of its health makes it let go.
function acts.wrap(m,s,q,dt)
  if q==0 then
    local best,mast=9
    for _,u in ipairs(masts) do local d=abs(u-m.slot[1]) if d<best then best,mast=d,u end end
    local x,y=S.world(s,mast,0)
    if s.rig<.12 or not G.sea.wrap(m,x,y,{ship=s}) then return rest(m,.4) end
    m.mast,m.t,m.from=mast,9,m.hp
    G.sound('ship_creak',m,1,.7) if not K.told then K.told=true G.say('An arm holds the mast. Strike it, and it lets go.',GOLD) end
    return
  end
  local x,y=S.world(s,m.mast,0)
  G.sea.wrap(m,x,y,{ship=s})
  S.tear(s,.021*dt)
  if floor((m.t+dt)*.8)~=floor(m.t*.8) then G.sound('ship_creak',m,.9,.8) end
  if m.from-m.hp>m.max*.15 then G.sound('ship_rip',m,.5) G.act(m,'flinch',.5) rest(m,2.6) return end
  if m.t<=0 or s.rig<=.1 then rest(m) end
end
-- Most sailors have no name of their own, only the name of their work.
local function called(e) local n=e.npc and e.npc.name or e.name if not n or n=='Sailor' or n=='Mate' or n=='Guard' or e.mob then return 'a '..(n or 'sailor'):lower() end return n end
-- The arm takes a sailor. The hero has some seconds to cut him free.
function acts.grab(m,s,q,dt)
  if q==0 then
    local best,e=66*66
    for i=1,#s.deck do
      local c=s.deck[i]
      if c.def and c~=G.hero and not (c.dead or c.gripped or c.cross or (c.freeT or 0)>G.time) and (c.def.size or 2)<=2 then local d=((c.x-m.x)^2+(c.y-m.y)^2)*22.6^2 if d<best then best,e=d,c end end
    end
    if not e or not G.sea.lift(m,e.x,e.y,{ship=s}) then return acts.slam(m,s,0) end
    m.act2,m.holds,m.t,m.from,m.liftT=nil,e,8.5,m.hp,0
    if e.steers then e.steers=nil end
    e.gripped=true
    m.x0,m.y0=e.x,e.y
    -- A body in the air does not come back to the deck below it.
    S.leave(e) e.air,e.target,e.wind,e.path=1,nil,nil,nil
    G.speak(e,pick{'Help! It has me!','Captain!','Not the sea, not the sea!'})
    G.say('An arm takes '..called(e)..'. Cut him free.',BAD) G.sound('kraken_blow',m,.7)
    return
  end
  local e=m.holds
  if not e or e.dead or e.gone then m.holds=nil return rest(m) end
  m.liftT=m.liftT+dt
  local x,y,air=G.sea.held(m)
  local k=min(1,m.liftT/.7)
  e.x,e.y,e.air=m.x0+(x-m.x0)*k,m.y0+(y-m.y0)*k,max(1,air*k)
  e.z,e.stun,e.hx,e.hy,e.target=S.SEA,.3,e.x,e.y,nil
  if m.from-m.hp>m.max*.15 then free(m) G.act(m,'flinch',.5) return rest(m,2.6) end
  if m.t<=0 then free(m,true) rest(m) end
end
local busyMost=2
local function limb(m,dt)
  local f=fight
  if not f or m.dead then return true end
  local s=f.s
  keepSide(m,s)
  if m.leaving or G.sea.deep(m) and not m.up then return true end
  m.t=(m.t or 1)-dt
  if m.doing then
    acts[m.doing](m,s,1,dt)
    return true
  end
  faceDeck(m,s)
  if m.t<=0 and f.stage=='arms' then
    local n=0
    for _,q in ipairs(f.arms) do if q.doing and not q.dead then n=n+1 end end
    if n>=busyMost or (f.next or 0)>G.time then m.t=.3+rnd()*.5 return true end
    f.next=G.time+.9
    local wraps,grabs=0,0
    for _,q in ipairs(f.arms) do if not q.dead then if q.doing=='wrap' then wraps=wraps+1 elseif q.doing=='grab' then grabs=grabs+1 end end end
    local r=rnd()
    local id=r<.24 and wraps==0 and s.rig>.2 and 'wrap' or r<.44 and grabs==0 and #s.crew>0 and 'grab' or r<.72 and 'sweep' or 'slam'
    if id==m.last and id~='slam' then id='slam' end
    m.last,m.doing=id,id
    acts[id](m,s,0,dt)
  end
  return true
end

-- The head of the kraken -----------------------------------------------------------------------------------
local function put(m,s,far)
  local u,side=0,m.slot[2]
  m.x,m.y=S.world(s,u,side*far/(s.k or 1)) m.z=S.SEA m.hx,m.hy=m.x,m.y
  G.face(m,s.x,s.y)
end
local function emerge(m,s,side)
  m.slot={0,side}
  put(m,s,8.2)
  m.leaving=nil
  G.sea.hide(m) G.sea.rise(m,1.8)
  m.stage,m.t='rise',2
  G.shake=1 G.sound('kraken_call',m)
end
local function head(m,dt)
  local f=fight
  if not f or m.dead then return true end
  local s=f.s
  if m.leaving then return true end
  m.t=m.t-dt
  G.face(m,s.x,s.y)
  local dx,dy=m.x-s.x,m.y-s.y
  local d=max(.01,sqrt(dx*dx+dy*dy))
  s.drag=nil
  if m.stage=='rise' then
    if m.t<=0 then
      m.stage,m.t,m.from='pull',14,m.hp
      if not f.pulled then f.pulled=true G.say('It pulls your ship to its mouth. A hard hit breaks the pull.',BAD) end
    end
  elseif m.stage=='pull' then
    -- The arms below the water pull the hull toward the beak.
    s.drag=.12
    local step=min(1.25*dt,d-4.3)
    if d>4.35 then S.tow(s,dx/d*step,dy/d*step,dt) G.sea.raise(m)
      if rnd()<dt*9 then local a=rnd() G.burst(s.x+dx*a,s.y+dy*a,S.SEA+1,3,214,236,244,.9,{up=30,life=.5}) end
    else m.stage,m.t,m.cool2='bite',15,.8 G.sea.pull(m,{ship=s}) G.sound('ship_crash',m) G.shake=1 hurtHull(s,14,m) end
    if m.from-m.hp>m.max*.1 then m.stage,m.t='loose',3.2 G.sea.free(m) m.hold=nil G.act(m,'roar',1.4) G.sound('kraken_hurt',m) G.say('The pull breaks.',GOOD)
    elseif m.t<=0 then m.stage,m.t='loose',2 end
  elseif m.stage=='bite' then
    s.drag=0
    s.v=s.v*(1-min(1,4*dt))
    if d>4.45 then S.tow(s,dx/d*1.2*dt,dy/d*1.2*dt,dt) end
    m.cool2=m.cool2-dt
    if m.cool2<=0 and not m.hitAt then
      local r=rnd()
      local act=r<.45 and 'bite' or r<.75 and 'heavy' or 'sweep'
      local time=act=='bite' and 1.2 or 1.45
      m.mark=mark(m,s,act,{time=time,dmg=act=='bite' and 40 or 28,hit={push=act=='bite' and .4 or 2,bleed=act=='bite' and 1.5 or nil},shape=false})
      m.hitAt,m.blow=G.time+time,act
      if act=='bite' then G.act(m,'bite',time+.4,time) else G.sea.strike(m,time+.5,time,{act=act=='sweep' and 'sweep' or nil,ship=s}) end
    elseif m.hitAt and m.hitAt<=G.time then
      m.hitAt,m.cool2=nil,1.5
      hurtHull(s,m.blow=='sweep' and 6 or 16,m) G.sound('ship_crash',m,.9) G.shake=max(G.shake,.6)
      G.sea.pull(m,{ship=s})
    end
    if (m.t<=0 or m.from-m.hp>m.max*.3) and not m.hitAt then m.stage,m.t='loose',1.2 end
  elseif m.stage=='loose' then
    if m.t<=0 then G.sea.free(m) m.hold=nil G.sea.sink(m,1.4) m.stage,m.t='below',3.4 end
  elseif m.stage=='below' then
    -- It comes up again on the other side.
    if m.t<=0 then
      local side=-m.slot[2]
      local x,y=S.world(s,0,side*8.2/(s.k or 1))
      if not S.sea(x,y) then side=-side end
      emerge(m,s,side)
    end
  end
  return true
end

-- The black head -----------------------------------------------------------------------------------------------
-- It leans over the rail, and its hand comes down on a marked part of the deck. Smoke closes its eyes: then it misses and takes double damage.
local function black(m,dt)
  local f=fight
  if not f or m.dead then return true end
  local s=f.s
  if m.leaving then return true end
  if not m.slot then return true end
  put(m,s,3.75+(1-(s.k or 1))*-1.2)
  m.t=m.t-dt
  local blind=f.smoke and f.smoke>0
  if m.stage=='rise' then if m.t<=0 then m.stage,m.t='wait',.8 end return true end
  s.drag=.3
  if m.stage=='wait' then
    if m.t<=0 and blind then
      -- It holds its hands over its eyes and gropes at the rail.
      m.t=2.8 G.act(m,'blind',2.8) hurtHull(s,3,m) G.sound('ship_creak',m,.8) if rnd()<.6 then G.sound('sails_cough',m,1,nil,30) end
    elseif m.t<=0 then
      local left=rnd()<.5
      local sweep=rnd()<.3
      local time=m.hp<m.max*.5 and 1.3 or 1.6
      m.blow=sweep and 'sweep' or 'heavy'
      if m.blow=='heavy' then G.sea.raise(m,{ship=s,left=left}) end
      mark(m,s,m.blow,{time=time,dmg=34,left=left,hit={push=2},shape=false})
      G.sea.strike(m,time+.55,time,{act=m.blow=='sweep' and 'sweep' or nil,left=left,ship=s})
      G.sound('deep_swing',m)
      m.stage,m.t='blow',time
    end
  elseif m.stage=='blow' then
    if m.t<=0 then
      G.sound('ship_crash',m) G.shake=max(G.shake,.7)
      hurtHull(s,m.blow=='sweep' and 8 or 15,m)
      m.stage,m.t='wait',1.7
    end
  end
  return true
end

-- Start and end of a fight ---------------------------------------------------------------------------------------
local function gone(m) if m and not m.dead and not m.gone then G.drop(m) m.dead=true for k=#G.mobs,1,-1 do if G.mobs[k]==m then table.remove(G.mobs,k) end end end end
local function unmarkAll(s) for i=#G.zones,1,-1 do local z=G.zones[i] if z.source and z.source.sails then G.unmark(z) end end end
-- All bodies go below the water, and the sea is calm again.
local function over(wait)
  local f=fight
  if not f then return end
  local s=f.s
  if s then s.drag=nil end
  for _,m in ipairs(f.arms or {}) do if not m.dead then if m.holds then free(m) end m.leaving,m.doing=true,nil m.hold=nil G.sea.sink(m,1.3) end end
  if f.head and not f.head.dead then f.head.leaving=true f.head.hold=nil G.sea.sink(f.head,1.6) end
  unmarkAll(s)
  f.stage,f.t='end',2.2
  restT[f.kind]=G.time+(wait or 150)
  if G.boss and f.head==G.boss then G.boss=nil end
end
K.over=over
local function body(id,s,slot)
  local x,y=S.world(s,slot[1],slot[2]*3)
  local m=G.spawn(id,x,y,{sails=true,slot=slot})
  m.hx,m.hy=m.x,m.y
  return m
end
function K.arms()
  local f=fight
  local s=f.s
  f.stage,f.arms,f.dead='arms',{},0
  for i,q in ipairs(K.slots) do
    local m=body('kraken_limb',s,q)
    f.arms[i]=m
    keepSide(m,s) faceDeck(m,s)
    G.sea.hide(m) G.sea.rise(m,1.3+i*.12,{ship=s})
    m.t,m.up=2+i*.35,true
  end
  G.shake=1 G.sound('kraken_call',s) G.sound('kraken_blow',s)
  G.say('Six arms rise around the ship.',BAD)
  flags().sails_met_kraken=true
end
-- Dark water and fish that jump come first. A ship that leaves the dark circle in time meets nothing.
K.OMEN=9
K.R=11
function K.omen(s)
  if fight then return false end
  fight={kind='kraken',stage='omen',t=K.OMEN,s=s,x=s.x+s.fx*max(0,s.v)*2.2,y=s.y+s.fy*max(0,s.v)*2.2,fish={}}
  require('more.sails.seaways').quiet=G.time+60
  G.sound('blackhead_call',s,.6,.6)
  G.say(flags().sails_met_kraken and 'The water turns dark. Leave the dark water.' or 'The water turns dark below you, and the fish jump out of it.',DEEP)
  return true
end
function K.still(s)
  if fight then return false end
  fight={kind='black',stage='still',t=3.4,s=s}
  require('more.sails.seaways').quiet=G.time+60
  G.hush=G.time+3.2
  return true
end
local function crowned(s)
  local f=fight
  f.stage='head'
  for _,m in ipairs(f.arms) do if not m.dead then if m.holds then free(m) end m.leaving,m.doing=true,nil G.sea.sink(m,1.3) end end
  unmarkAll(s)
  f.t=2.6
  G.say('The arms go down. Something larger comes up.',BAD) G.hush=G.time+1.6
end
local function reward(kind,s)
  local h=G.hero
  local first=not flags()['sails_won_'..kind]
  flags()['sails_won_'..kind]=true
  local it={}
  if kind=='kraken' then
    if first then it[#it+1]=G.relic('kraken_hide') end
    it[#it+1]=G.item('pearl',first and 8 or 5) it[#it+1]=G.item('sapphire',2) it[#it+1]=G.item('gold',first and 1400 or 700)
  else
    it[#it+1]=G.item('pearl',first and 6 or 3) it[#it+1]=G.item('moonbell',4) it[#it+1]=G.item('gold',first and 800 or 400)
    if first then it[#it+1]=G.relic('still_eye') end
  end
  for _=1,2 do it[#it+1]=G.loot(6,kind=='kraken' and 3 or 2) end
  local x,y=S.world(s,.6,(s.fx-s.fy>0 and -1 or 1)*2.7)
  if not S.sea(x,y) then x,y=s.x,s.y end
  S.float(x,y,it,kind=='kraken' and 'Kraken chest' or 'Black chest',900)
  h.fame,h.dirty=h.fame+(first and 60 or 25),true
  G.say(kind=='kraken' and 'What it swallowed comes up. The crane can lift it.' or 'Something floats where the head was.',GOLD) G.sound('triumph')
end
-- The word that sends the kraken down. There is no reward, and the ship is safe.
function K.call()
  local f=fight
  if not f or f.kind~='kraken' or f.stage=='end' then return false end
  local h=G.hero
  G.word(h,K.NAME,'9ad8e0') G.sound('elves_name') G.act(h,'cheer',.9)
  G.say('It knows its name, and it goes down. It takes its treasure along.',DEEP)
  flags().sails_named_kraken=true
  over(1e6)
  h.bosses=h.bosses or {} local b=h.bosses.kraken_head or {n=0,back=0} b.back=h.play+2*G.DAYTIME h.bosses.kraken_head=b
  return true
end
-- Wet leaves in the fire basket. The smoke lasts for 12 seconds.
K.SMOKE=12
function K.smoke(s)
  if G.count('wet_leaves')<1 then G.say('You need wet leaves. A healer or a harbour master sells them.',BAD) G.sound('deny') return false end
  G.take('wet_leaves',1)
  s.smokes=G.time+K.SMOKE
  G.sound('flame_sizzle') G.say('Thick smoke rises from the fire basket.',GOOD) G.act(G.hero,'throw',.7)
  local f=fight
  if f and f.kind=='black' and f.head then
    f.fed=(f.fed or 0)+1
    if not f.smoked then f.smoked=true G.say('Its eyes close. Now it cannot find you, and each blow hurts it twice.',GOLD) end
    -- The blow that it began does not land.
    local m=f.head
    if m.stage=='blow' or m.stage=='wait' then for i=#G.zones,1,-1 do if G.zones[i].source==m then G.unmark(G.zones[i]) end end m.stage,m.t='wait',2.8 end
    G.act(m,'blind',2.8) G.sound('sails_cough',m,1,nil,30)
  end
  return true
end

local timers={kraken=0,black=0}
-- A dead arm or head lies on the water for 7 seconds, and then it sinks.
local corpse={}
local fallen=0
local function sinks()
  if fallen<=0 then return end
  for _,b in ipairs(G.bodies) do if corpse[b.name] and b.t>7 then b.t=7 fallen=fallen-1 end end
end
function K.update(dt)
  local h=G.hero
  sinks()
  local f=fight
  if f then
    local s=f.s
    f.t=f.t-dt
    G.chatT=max(G.chatT,3)
    if f.stage=='end' then
      if f.t<=0 then for _,m in ipairs(f.arms or {}) do gone(m) end gone(f.head) fight=nil end
      return
    end
    local far=(h.x-s.x)^2+(h.y-s.y)^2
    if s.sunk or s.gone or h.shade or h.ship~=s and far>30*30 or f.stage~='omen' and f.stage~='still' and not (h.ship==s or h.boat or h.cross) then over(s.sunk and 400 or 150) return end
    G.quiet=0
    if f.stage=='omen' then
      -- Fish jump over the dark water.
      f.jumpT=(f.jumpT or .8)-dt
      if f.jumpT<=0 then
        f.jumpT=.1+rnd()*.16
        local a,r=rnd()*2*pi,(.3+.5*sqrt(rnd()))*K.R
        local x,y=f.x+cos(a)*r,f.y+sin(a)*r
        if S.sea(x,y) and not S.at(x,y) then f.fish[#f.fish+1]={x=x,y=y,a=rnd()*2*pi,t=0} G.sound('splash',{x=x,y=y},.5,1.5) G.burst(x,y,S.SEA+1,4,206,230,255,.8,{up=40,life=.5}) end
      end
      for i=#f.fish,1,-1 do local q=f.fish[i] q.t=q.t+dt q.x,q.y=q.x+cos(q.a)*1.6*dt,q.y+sin(q.a)*1.6*dt if q.t>.8 then G.burst(q.x,q.y,S.SEA+1,3,206,230,255,.7,{up=30,life=.4}) table.remove(f.fish,i) end end
      if f.t<=0 then
        if (s.x-f.x)^2+(s.y-f.y)^2<K.R*K.R then K.arms()
        else fight=nil restT.kraken=G.time+240 G.say('The dark water closes behind you. Nothing comes up.',GOOD) end
      end
    elseif f.stage=='head' and not f.head then
      if f.t<=0 then
        local side=rnd()<.5 and 1 or -1
        local x,y=S.world(s,0,side*8.2/(s.k or 1)) if not S.sea(x,y) then side=-side end
        f.head=body('kraken_head',s,{0,side})
        emerge(f.head,s,side)
        G.say('The Kraken comes up to eat.',BAD)
      end
    elseif f.stage=='still' then
      if f.t<=0 then
        local side=s.fx-s.fy>0 and 1 or -1
        local x,y=S.world(s,0,side*4.6) if not S.sea(x,y) then side=-side end
        local m=body('black_head',s,{0,side})
        f.head,f.stage=m,'head'
        put(m,s,3.75)
        G.sea.hide(m) G.sea.rise(m,2.2,{ship=s}) m.stage,m.t='rise',2.6
        G.sound('blackhead_call',m) G.shake=.7
        flags().sails_met_black=true
        G.say('A smooth black head rises beside the ship.',BAD)
      end
    end
    if f.kind=='black' then
      f.smoke=s.smokes and s.smokes-G.time or 0
      if f.head and not f.head.leaving and (f.fed or 0)>=4 then G.say('It coughs, and it goes down with its eyes shut.',GOOD) flags().sails_smoked=true h.fame=h.fame+10 over(900) end
    end
    return
  end
  -- The sea chooses its time.
  local s=h.ship
  if P.empty then return end
  if not (s and s.mine) or s.lash or s.sunk or s.moored or s.plank or h.shade or h.cross or G.boss then return end
  if inside(K.waters.kraken,s.x,s.y) and G.bossReady('kraken_head') and restT.kraken<G.time and L.open(s.x,s.y)==2 then
    timers.kraken=timers.kraken+dt*(s.v>1 and 1 or .35)
    if timers.kraken>K.WAIT then timers.kraken=K.WAIT*.5 if not K.busy(s) then timers.kraken=0 K.omen(s) end end
  end
  if inside(K.waters.black,s.x,s.y) and G.night() and G.bossReady('black_head') and restT.black<G.time and L.open(s.x,s.y)==2 then
    timers.black=timers.black+dt
    if timers.black>K.WAIT*.6 then timers.black=K.WAIT*.3 if not K.busy(s) then timers.black=0 K.still(s) end end
  end
end
K.WAIT=26
-- A fight between ships comes first.
function K.busy(s) for i=1,#S.list do local q=S.list[i] if q~=s and not q.sunk and not q.beaten and (q.foe or q.angry or q.lane=='lantern') and (q.x-s.x)^2+(q.y-s.y)^2<900 then return true end end end

function K.game(game,kit)
  G,S,World=game,require 'ship',require 'world'
  local C=require('data').creatures
  C.kraken_limb.update,C.kraken_head.update,C.black_head.update=limb,head,black
  C.black_head.harm=function(m,amount,source,o) local f=fight if f and f.smoke and f.smoke>0 then return amount*2 end return amount end
  for _,id in ipairs{'kraken_limb','kraken_head','black_head'} do corpse[C[id].name]=true end
  local function clean() fight,fallen=nil,0 restT.kraken,restT.black=0,0 timers.kraken,timers.black=0,0 end
  G.on('new',clean) G.on('load',clean)
  -- The monsters are not in a save. The ship starts again without them.
  G.on('update',K.update)
  G.on('kill',function(m,source,mine)
    local f=fight
    if not m.sails then return end
    fallen=fallen+1
    if not f then return end
    if m.holds then free(m) end
    if m.mark then G.unmark(m.mark) end
    if m.mob=='kraken_limb' then
      f.dead=f.dead+1
      if f.dead<4 then G.say((4-f.dead)..(f.dead==3 and ' more arm.' or ' more arms.'),GOLD) elseif f.stage=='arms' then crowned(f.s) end
    elseif m==f.head then
      local kind,s=f.kind,f.s
      f.head=nil
      over(600)
      reward(kind,s)
    end
  end)
  -- Water runs over the deck from the ship that goes down, so the arms let go.
  G.on('ship_sunk',function(s) if fight and fight.s==s then over(400) end end)
end
function K.deeds(M,kit)
  local A=M.do_
  local function named() return fight and fight.kind=='kraken' and (fight.stage=='arms' or fight.stage=='head') and G.knowsName and G.knowsName 'kraken' end
  local BASKET={1.05,-.78}
  K.BASKET=BASKET
  G.on('sail',function(h,offer) if named() then offer(.4,h.x,h.y,{kind='callname',label='Call its name',x=h.x,y=h.y}) end end)
  G.on('focus',function(h,offer)
    local s=h.ship
    if not s or h.shade or h.cross or h.steers then return end
    if s.mine and not s.sunk and (s.smokes or 0)<G.time then
      local d=sqrt((h.u-BASKET[1])^2+(h.v-BASKET[2])^2)
      if d<1.2 and (G.count('wet_leaves')>0 or fight and fight.kind=='black') then local x,y=S.world(s,BASKET[1],BASKET[2]) offer(d-.4,x,y,{kind='smoke',label='Burn wet leaves',ship=s,x=x,y=y}) end
    end
    if named() then offer(1.3,h.x+h.fx,h.y+h.fy,{kind='callname',label='Call its name',x=h.x+h.fx,y=h.y+h.fy}) end
  end)
  function A.callname() K.call() end
  function A.smoke(f) K.smoke(f.ship) end
end
return K
