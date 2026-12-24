-- The ships of others: patrols between the harbours, the captain at the wheel, the choice after a victory, the ships with a name and the escorts.
-- A patrol far from the hero is only a place on a way. It becomes a ship when a hero on the sea comes near.
local R={}
local floor,ceil,min,max,abs,sqrt,sin,cos,atan2,pi=math.floor,math.ceil,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.atan2,math.pi
local rnd=math.random
local L=require 'more.sails.lanes'
local W=require 'more.sails.wares'
local P=require 'more.sails'
local GOLD,GOOD,BAD,PALE='ffda48','aade78','ff6a7a','9ad8e0'
local G,S
local function pick(t) return t[rnd(#t)] end
local function flags() return G.hero.flags end

-- Patrols -----------------------------------------------------------------------------------------
-- at is the way, pace its speed in tiles for each second, and first a part of the way at which the ship starts. days is the time until a lost ship returns.
R.patrols={
  {id='strait',kind='cutter',at={{446,372},{500,440},{540,372}},pace=2.8,first=.4},
  {id='south',kind='cutter',at={{420,470},{300,480},{150,470}},pace=2.8,first=.1},
  {id='north',kind='cutter',at={{412,60},{300,36},{180,36}},pace=2.8,first=.5},
  {id='pearl',kind='brig',at={{500,440},{540,372},{486,250}},pace=2.6,first=.8},
  {id='cold',kind='brig',at={{300,36},{414,62},{530,110}},pace=2.6,first=.2},
  {id='middle',kind='pirate',at={{486,250},{530,110}},pace=2.5,first=.6},
  {id='crown',kind='royal',at={{430,392},{486,330},{520,372}},pace=2.4,first=.3},
  {id='barley',kind='trader',at={{426,404},{500,410},{552,374}},pace=2.3,first=.7},
  {id='wool',kind='trader',at={{576,64},{414,62},{150,44}},pace=2.3,first=.2},
  {id='widow',fame='widow',kind='brig',style='widow',name='The Red Widow',hp=340,top=6.5,skill=.6,k=.9,days=5,at={{500,440},{540,372},{486,250},{530,110}},pace=3.2,first=.5},
  {id='tooth',fame='tooth',kind='pirate',style='tooth',name='The Hungry Tooth',hp=420,top=4.7,skill=.4,k=1.01,days=5,at={{414,62},{530,110},{486,250},{500,330}},pace=2.4,first=.3},
}
R.patrol={}
for i,q in ipairs(R.patrols) do q.n=i R.patrol[q.id]=q end
-- The named ships. flag is the item that the hero takes, need the number of beaten pirates after which the ship looks for the hero.
R.fames={
  widow={name='The Red Widow',flag='widow_flag',need=2,crew={'widow_captain','pirate_gunner','pirate_deckhand','pirate_deckhand','pirate_bosun'},
    hint='A red sail burns three traders between the southern land and the middle of the sea. They call her the Red Widow. Fire shot, and quick as gossip.'},
  tooth={name='The Hungry Tooth',flag='tooth_flag',need=3,crew={'tooth_captain','orc','orc','orc'},
    hint='Orcs learned to sail. Their ship has a jaw of iron, and she blows a horn before she bites. Turn when you hear it, and she is slow after it.'},
  lantern={name='The Pale Lantern',flag='lantern_flag',crew={'pale_captain','pale_sailor','pale_sailor','pale_sailor'},
    hint='At night the fog brings a ship with one pale lamp. The dead on her ask for a ladle. Give them one without a bottom.'},
}
local CREW={cutter={'sea_captain','pirate_deckhand','pirate_deckhand'},brig={'sea_captain','pirate_gunner','pirate_deckhand','pirate_deckhand'},
  pirate={'sea_captain','pirate_bosun','pirate_gunner','pirate_deckhand','pirate_deckhand'},
  trader={{name='Trader',look='merchant',role='sailor'},{name='Sailor',look='sailor',role='guard'}},
  royal={{name='Captain',look='guard',role='guard'},{name='Guard',look='guard',role='guard'},{name='Guard',look='guard',role='guard'}}}
R.captains={sea_captain=true,widow_captain=true,tooth_captain=true,pale_captain=true}
local HP={cutter=.7,brig=1,pirate=1.35}
-- The game time that a lost ship needs to come back, in days.
R.DAYS=3

local function route(q)
  if not q.way then
    local way
    for i=2,#q.at do
      local p=L.way(q.at[i-1][1],q.at[i-1][2],q.at[i][1],q.at[i][2]) or {q.at[i-1],q.at[i]}
      if not way then way=p else for k=2,#p do way[#way+1]=p[k] end end
    end
    q.way,q.long=way,L.long(way)
  end
  return q.way
end
R.route=route
-- The place on the way. A ship goes to the end and comes back.
function R.place(q,d)
  route(q)
  d=(d or q.d or 0)%(2*q.long)
  local back=d>q.long
  local x,y=L.at(q.way,back and 2*q.long-d or d)
  return x,y,back
end
function R.of(id) for i=1,#S.list do local s=S.list[i] if s.lane==id then return s end end end
function R.ready(id) local b=W.state().back[id] return not b or G.hero.play>=b end
local function lost(id,days) if id then W.state().back[id]=G.hero.play+(days or R.patrol[id] and R.patrol[id].days or R.DAYS)*G.DAYTIME end end
R.lost=lost
-- A named ship sails when the hero beat enough pirates, or when somebody told him about it.
function R.sails(q)
  if not R.ready(q.id) then return false end
  if not q.fame then return true end
  -- There is only one of each named ship, so she does not hunt while the hero owns her.
  for i=1,#S.list do local s=S.list[i] if s.mine and s.style==q.style and not s.sunk then return false end end
  return flags()['sails_hint_'..q.fame] or W.count('beaten')>=R.fames[q.fame].need
end

-- Cargo and goods of a ship that is not the hero's.
local function fill(s,n)
  s.cargo={}
  for _=1,2 do local g=W.goods[rnd(#W.goods)] local k=max(1,floor(n*(.3+.5*rnd())*(40/(g.base+20)))) s.cargo[g.id]=(s.cargo[g.id] or 0)+k end
end
local function goods(kind)
  local l={}
  local rich=({cutter=1,brig=1.7,pirate=2.6,trader=2})[kind] or 1
  l[1]=G.item('gold',floor((26+rnd(34))*rich))
  l[2]=G.item('lead_shot',floor((4+rnd(6))*rich))
  if rnd()<.5*rich then l[3]=G.item('strong_wine',1) end
  if rnd()<.22*rich then l[#l+1]=G.item('pearl') end
  return l
end
local arm
local function raise(q,x,y,a)
  local f=q.fame and R.fames[q.fame]
  local s=S.new(q.kind,x,y,{a=a,style=q.style,name=q.name,max=q.hp,top=q.top,skill=q.skill,k=q.k,crew=f and f.crew or CREW[q.kind],goods=goods(q.kind),keep=true,reach=9,home={x=x,y=y,r=12}})
  if not s then return end
  s.lane=q.id
  fill(s,q.kind=='trader' and 22 or q.kind=='cutter' and 8 or 13)
  local w=R.worn[q.id]
  if w then s.hp=min(s.max,w.hp+(G.hero.play-w.at)*.5) s.rig=min(1,w.rig+(G.hero.play-w.at)*.01) s.scars=w.scars R.worn[q.id]=nil end
  arm(s)
  return s
end
R.raise=raise

-- Captains ------------------------------------------------------------------------------------------
local boasts={sea_captain={'You want my ship? Come up here and ask.','Mind the paint. It is your blood that I mean.','I counted your cannons. I did not count on you.'},
  widow_captain={'I buried nine husbands, and each of them had a better ship than you.'},tooth_captain={'Good ship. Good wood. Good bones.'},pale_captain={'Stay. The water is only cold at first.'}}
-- The captain waits at the wheel while his crew fights. He draws when the hero comes near, when a blow reaches him, or when nobody else is left.
local function waits(m,dt)
  local s=m.crew
  if not s or m.side=='calm' then return m.side=='calm' and s and not s.lash and false end
  if not s.lash or m.roused or m.ship~=s then return false end
  local h=G.hero
  local others=0
  for i=1,#s.crew do local q=s.crew[i] if q~=m and not q.dead then others=others+1 end end
  if m.hp<m.max or others==0 or h.ship==s and not h.cross and (h.u-m.u)^2+(h.v-m.v)^2<12 then
    m.roused=true
    G.face(m,h.x,h.y) G.speak(m,pick(boasts[m.mob] or boasts.sea_captain)) G.act(m,'cheer',.8)
    return true
  end
  m.target,m.wind=nil,nil
  if S.tread(s,m,S.HELM,0,.25,dt) then G.face(m,h.x,h.y) end
  return true
end
-- The crew lays down its blades and goes back to its own deck.
local function submit(s)
  if s.won then return end
  local list=s.crew
  S.yield(s)
  local told
  for i=1,#list do
    local m=list[i]
    if not m.dead then
      if m.deed then G.stopDeed(m) end
      m.side,m.target,m.wind,m.angry,m.alert,m.calmed='calm',nil,nil,nil,nil,true
      if not told then told=true G.speak(m,pick{'The captain is down! Enough!','We yield! Look, no blade!','I only cook here!'}) end
      if m.ship~=s and m.ship and s.plank then S.cross(m,m.ship) end
    end
  end
  R.win(s)
end
-- A named ship shares its secret with the winner: the Red Widow has fire shot, and the heads and the beak come to the shipwrights.
function R.fameWon(s)
  local f=flags()
  local k='sails_won_'..s.fame
  if f[k] then return end
  f[k]=true
  if s.fame=='widow' and not f.ship_fire then f.ship_fire=true R.tale={t=G.time+3,who='Your crew',text='We found how she makes her fire shot, captain. Now we can load it too. A shipwright can also carve you her red veil.'}
  elseif s.fame=='tooth' then R.tale={t=G.time+3,who='Your crew',text='That jaw of iron, captain. Any shipwright can copy it now. It is a good beak for a bow.'} end
end
function R.win(s)
  if s.won then return end
  s.won=true
  s.burn=0
  local h=G.hero
  W.count('beaten',1) W.count('boarded',1)
  h.fame,h.dirty=h.fame+(s.fame and 25 or 8),true
  G.say('The '..s.name:gsub('^The ','')..' gives up. Go to her wheel and decide.',GOLD) G.sound('triumph')
  if s.fame then R.fameWon(s) lost(s.lane or s.fame,5) else flags().sails_boarded=true end
end

-- The mind of a ship --------------------------------------------------------------------------------------
-- The Red Widow keeps her distance and sends fire. She throws her hooks only when the sails of the prey are torn.
local function burning(s,t,d) return (t.burn or 0)<.5 and d<S.rangeOf(s,'fire')+.5 and 'fire' or (t.rig or 1)>.4 and rnd()<.4 and 'chain' or 'iron' end
-- The Hungry Tooth blows a horn, shows her line on the water, and then comes with all oars. After the run she is slow, and hooks hold her.
local STEP=pi/8
-- She aims for AIM seconds. The line on the water stays where it is for the last LOCK seconds, so a prey that turns away then escapes.
R.AIM,R.LOCK=3.8,2.3
local function bites(s,dt,wx,wy,top)
  local t=s.enemy or s.aim
  local q=s.run
  s.busy=q and q.stage~='rest' or nil
  if s.lash then s.run=nil return wx,wy,top end
  if q then
    q.t=q.t-dt
    if q.stage=='aim' then
      if t and not t.sunk and q.t>R.LOCK then
        -- The rudder knows 16 courses, so the line on the water lies on one of them.
        local a=floor(atan2(t.y+(t.my or 0)*70-s.y,t.x+(t.mx or 0)*70-s.x)/STEP+.5)*STEP
        q.dx,q.dy=cos(a),sin(a)
      elseif not q.shown then
        q.shown=true
        local m=s.captain
        G.mark('line',s.x+q.dx*5.4,s.y+q.dy*5.4,{r=12,half=1.5,dx=q.dx,dy=q.dy,time=max(.2,q.t),dmg=0,source=m and not m.dead and m or nil,kind='slam',shape=false})
      end
      if q.t<=0 then q.stage,q.t='run',2.5 G.sound('captain_oar',s,1,nil,24) end
      return q.dx,q.dy,.5
    elseif q.stage=='run' then
      s.v=min(9.6*(.5+.5*s.rig),s.v+11*dt)
      if (s.ramT or 0)>G.time+2 or s.touch and G.time-s.touch<.1 or q.t<=0 then q.stage,q.t='rest',5 end
      return q.dx,q.dy,s.top*2.2
    end
    if q.t<=0 then s.run,s.runT=nil,G.time+7+rnd()*3 end
    return q.dx,q.dy,.9
  end
  if t and t.v and not t.sunk and not (s.truce and s.truce>G.time) and (s.runT or 0)<G.time then
    local dx,dy=t.x-s.x,t.y-s.y
    local d=sqrt(dx*dx+dy*dy)
    local turn=abs((atan2(dy,dx)-s.a+pi)%(2*pi)-pi)
    -- A ram needs way, so she leaves a prey that is too close.
    if d<=10.4 and (s.offT or 0)<9 then s.offT=(s.offT or 0)+dt s.volley=nil return -dx,-dy,s.top end
    if d>7.5 and d<16 then
      if turn<1 then
        s.offT=0
        s.run={stage='aim',t=R.AIM,dx=dx/d,dy=dy/d}
        G.sound('sails_horn',s,1,nil,34)
        if not R.horned then R.horned=true G.say('A deep horn. The Hungry Tooth turns her jaw to you.',BAD) end
        if s.captain and not s.captain.dead then G.speak(s.captain,pick{'Open wide!','Row, or be soup!','Bite!'}) end
        s.volley=nil
        return dx,dy,.5
      end
      -- Turn the bow to the prey first.
      return dx,dy,s.top*.6
    end
  end
  return wx,wy,top
end
-- Give a ship its rules. A ship that a save brought back gets them again.
function arm(s)
  s.armed=true
  local q=R.patrol[s.lane]
  s.fame=q and q.fame or s.lane=='lantern' and 'lantern' or nil
  for i=1,#s.crew do
    local m=s.crew[i]
    if R.captains[m.mob] then
      s.captain=m
      if m.mob=='sea_captain' and not m.sized then m.sized=true m.max=floor(m.def.hp*(HP[s.kind] or 1)) m.hp=min(m.hp,m.max) m.hp=m.max end
    end
  end
  if s.beaten then s.won=true for i=1,#s.crew do s.crew[i].side,s.crew[i].calmed='calm',true end return end
  if s.kind=='trader' or s.kind=='royal' then return end
  s.brother=s.fame~='tooth' and s.fame~='lantern' or nil
  s.cunning=.4
  if s.fame=='widow' then s.shotFor,s.brave,s.aloof,s.long=burning,true,true,1.15 elseif s.fame=='tooth' then s.mind,s.beak,s.ramming,s.brave=bites,true,.72,true end
  if s.fame then
    -- A great ship shows its name when it comes into view.
    if not s.named then s.named=true G.say(s.name..' is near.',BAD) G.sound('horn') end
  end
end
R.arm=arm

-- The choice after the victory ---------------------------------------------------------------------------------
local function own(s) local q=s.lash if q and q.mine then return q end q=S.mine(true) return q and (q.x-s.x)^2+(q.y-s.y)^2<400 and q or nil end
R.own=own
-- Take the crew off a ship. Its people row away in the small boats.
local function dismiss(s)
  for i=#s.crew,1,-1 do
    local m=s.crew[i]
    s.crew[i]=nil
    if not m.dead then G.burst(m.x,m.y,(m.z or 16)+10,6,220,226,236,1) m.crew=nil S.leave(m) m.cross=nil G.drop(m) m.dead=true for k=#G.mobs,1,-1 do if G.mobs[k]==m then table.remove(G.mobs,k) end end end
  end
end
function R.haul(s)
  local q=own(s)
  if not q then G.say('Your own ship is too far away for the goods.',BAD) G.sound('deny') return false end
  local n,left=0,0
  for id,v in pairs(s.cargo or {}) do local k=W.stow(q,id,v) n=n+k s.cargo[id]=v>k and v-k or nil left=left+v-k end
  local items=#s.goods
  for i=1,items do q.store[#q.store+1]=s.goods[i] s.goods[i]=nil end
  if n+items==0 then G.say(left>0 and 'Your hold is full.' or 'Nothing is left on board.',BAD) G.sound('deny') return false end
  G.sound('ship_plank') G.say('Your crew carries '..(n>0 and n..' loads' or 'the chest')..(n>0 and items>0 and ' and the sea chest' or '')..' over.'..(left>0 and ' '..left..' loads have no room.' or ''),GOOD)
  G.hero.dirty=true
  return true
end
function R.flag(s)
  if s.struck then return false end
  s.struck=true s.fitted=(s.fitted or 0)+1
  G.add(G.item(s.fame and R.fames[s.fame].flag or 'black_flag'))
  flags().sails_flag=true
  G.sound('ship_rip') G.say('You take down the flag of the '..s.name:gsub('^The ','')..'.',GOLD) G.hero.dirty=true
  return true
end
-- A captain who lives, or the crew, tells what it knows for its freedom.
function R.hint(any)
  local l={}
  for id,f in pairs(R.fames) do if not flags()['sails_hint_'..id] then l[#l+1]=id end end
  if #l==0 then return any and R.fames[pick{'widow','tooth','lantern'}].hint end
  table.sort(l)
  local id=pick(l)
  flags()['sails_hint_'..id]=true
  return R.fames[id].hint,id
end
function R.free(s)
  local h=G.hero
  for i=1,#s.crew do local m=s.crew[i] if m.ship~=s then m.cross=nil S.aboard(s,m) end end
  local q=own(s)
  if h.ship==s then if q then h.cross=nil S.aboard(q,h) S.arrive(q) else S.toBoat(s) end end
  for i=#s.deck,1,-1 do local e=s.deck[i] if q and e.def and S.companion(e) then S.aboard(q,e) end end
  if s.lash then S.part(s) end
  s.beaten,s.spared,s.truce=nil,true,G.time+1e6
  if s.lane then lost(s.lane) end
  S.course(s,'flee',q or h)
  h.honour,h.dirty=h.honour+8,true
  W.count('spared',1)
  local m=s.crew[1]
  local line=R.hint()
  if m then G.speak(m,'You let us go? Then listen.') end
  if line then R.tale={t=G.time+1.6,who=m and m.name or 'A sailor',text=line} end
  G.say('The '..s.name:gsub('^The ','')..' sails away.',GOOD) G.sound('ship_plank')
end
R.FUSE=12
function R.scuttle(s)
  dismiss(s)
  s.fuse=R.FUSE s.told=nil
  G.sound('captain_fuse') G.say('The fuse burns. You have '..R.FUSE..' seconds to go back to your own ship.',BAD)
end
function R.keep(s)
  dismiss(s)
  local id=s.lane
  if id then lost(id) end
  -- The hero keeps her speed too.
  s.pace=s.top
  s.lane,s.keep,s.captain,s.mind,s.shotFor,s.brother,s.brave,s.cunning,s.fame,s.busy,s.run=nil,nil,nil,nil,nil,nil,nil,nil,nil,nil,nil
  S.take(s)
end

-- The Pale Lantern ----------------------------------------------------------------------------------------------
-- The ship brings its own fog. It comes only at night, and it asks for a ladle.
local pale
R.ASK=45
function R.pale() return pale end
local function fade(s)
  for i=1,#s.deck do local e=s.deck[i] if e.def then G.burst(e.x,e.y,(e.z or 16)+10,8,190,235,235,1.2) end end
  for _=1,10 do local x,y=S.world(s,rnd()*8-4,rnd()*3-1.5) G.burst(x,y,30+rnd(20),4,200,240,240,1.4,{up=20,life=1.4}) end
  S.remove(s)
end
function R.call()
  local h=G.hero
  local q=h.ship
  if not (q and q.mine) or pale then return false end
  require('sky').load(G.weather,{kind='mist',t=240,land=G.weather.land})
  pale={stage='fog',t=5}
  G.hush=G.time+3.2
  G.say('The fog comes without a wind.',PALE) G.sound('sails_bell')
  return true
end
local function anger(s)
  pale.stage='war'
  s.foe,s.plan,s.aim,s.wantT,s.truce=true,nil,nil,0,nil
  s.home={x=s.x,y=s.y,r=12}
  for i=1,#s.crew do local m=s.crew[i] m.side,m.alert='foe',20 end
  if s.captain then G.speak(s.captain,'Then we take the whole ship.') end
  G.sound('sails_bell') G.say('The dead draw their blades.',BAD)
end
R.anger=anger
-- The answer of the hero: dry is a ladle without a bottom, wet a whole one, and no the word no.
function R.answer(what)
  local s=pale and pale.s
  if not s or pale.stage~='ask' then return false end
  if what=='no' then anger(s) return true end
  G.take(what=='dry' and 'ladle_open' or 'ladle',1)
  pale.stage,pale.t,pale.what='pour',6,what
  G.say('Forty cold hands reach for the ladle.',PALE) G.sound('splash')
  if s.captain then G.speak(s.captain,what=='dry' and 'Pour, lads. Pour until she drinks us.' or 'A good ladle. A deep one. Pour!') end
  return true
end
local function ghosts(dt)
  local h=G.hero
  if not pale then return end
  local s=pale.s
  pale.t=pale.t-dt
  -- The fog stays as long as the ship is there, also when the sea has the name of another land.
  local w=G.weather
  if w then w.t=max(w.t or 0,9) if w.kind~='mist' then require('sky').load(w,{kind='mist',t=60,land=w.land}) end end
  if pale.stage=='fog' then
    if pale.t>0 then return end
    local q=h.ship
    if not (q and q.mine and not q.sunk) then pale=nil return end
    for k=0,11 do
      local a=q.a+pi/2+(k%2==0 and 1 or -1)*ceil(k/2)*pi/6
      local x,y=q.x+cos(a)*18,q.y+sin(a)*18
      if S.sea(x,y) then
        s=S.new('ghost',x,y,{a=q.a,style='lantern',name='The Pale Lantern',max=360,crew=R.fames.lantern.crew,foe=false,reach=6,goods={G.item('pearl',2+rnd(2)),G.item('gold',90+rnd(80))},truce=1e9})
        if s then break end
      end
    end
    if not s then pale=nil return end
    s.lane,s.named='lantern',true
    arm(s)
    for i=1,#s.crew do s.crew[i].side='calm' end
    pale.s,pale.stage,pale.t=s,'come',40
    S.course(s,'follow',q)
    return
  end
  if not s or s.gone or s.sunk then pale=nil return end
  if s.mine or s.beaten then if s.beaten and not s.lash and h.ship~=s and (s.x-h.x)^2+(s.y-h.y)^2>900 then fade(s) pale=nil end return end
  local q=S.mine(true)
  local d=sqrt((s.x-h.x)^2+(s.y-h.y)^2)
  -- The first light takes the ship away, and a hero who leaves the sea is safe.
  if not s.lash and h.ship~=s and (not G.night() or d>46 or not q or q.sunk or not (h.ship or h.boat)) then G.say('The pale lamp goes out.',PALE) lost('lantern',1) fade(s) pale=nil return end
  if pale.stage=='come' then
    if h.ship==q and d<9.5 or pale.t<=0 and d<20 then
      pale.stage,pale.t='ask',R.ASK
      flags().sails_met_lantern=true
      if s.captain then G.face(s.captain,h.x,h.y) G.speak(s.captain,'A ladle, sailor. Give us a ladle.') end
      G.sound('sails_bell') G.say('The dead ask for a ladle. Answer them.',PALE)
      if h.steers then G.focusT=0 end
    elseif pale.t<=0 then lost('lantern',1) fade(s) pale=nil end
  elseif pale.stage=='ask' then
    pale.again=(pale.again or 12)-dt
    if pale.again<=0 then pale.again=12 if s.captain then G.speak(s.captain,pick{'We are so thirsty for company. A ladle.','A ladle, only a ladle.','The night is long, sailor.'}) end end
    if pale.t<=0 then anger(s) end
  elseif pale.stage=='pour' then
    pale.drop=(pale.drop or 0)-dt
    if pale.drop<=0 and q then
      pale.drop=.22
      local x,y=S.world(q,rnd()*5-2.4,rnd()*2.4-1.2)
      G.burst(x,y,S.SEA+46,5,170,215,240,.8,{up=10,life=.8}) if rnd()<.5 then G.sound('splash',q,.5) end
      if pale.what=='wet' then
        S.hurt(q,min(q.hp-6,q.max*.45*.22/6),nil) q.flash=0
      end
      local m=s.crew[rnd(#s.crew)]
      if m then G.act(m,'throw',.8) end
    end
    if pale.t<=0 then
      if pale.what=='dry' then
        if s.captain then G.speak(s.captain,'Dry. Not one drop. Then we may rest.') end
        flags().sails_ladle,flags().sails_won_lantern=true,true
        h.fame,h.honour,h.dirty=h.fame+20,h.honour+6,true
        G.add(G.item('pearl',3))
        local has=G.count('breath_charm')>0 or h.gear.charm and h.gear.charm.id=='breath_charm'
        if not has then local it=G.relic('breath_charm') G.add(it) G.say('Something lies on your deck: a Charm of Breath.',GOLD) else G.say('Three pearls lie on your deck.',GOLD) end
        G.sound('triumph')
        lost('lantern',5) fade(s) pale=nil
      else
        G.say('They filled your ship with your own ladle. A ladle without a bottom fills nothing.',BAD)
        if s.captain then G.speak(s.captain,'Better. She lies deeper now.') end
        lost('lantern',2) fade(s) pale=nil
      end
    end
  end
end

-- Escorts --------------------------------------------------------------------------------------------------------------
local function jobShip(q) for i=1,#S.list do local s=S.list[i] if s.job==q.id and not s.sunk then return s end end end
R.jobShip=jobShip
-- A trader follows its way while the ship of the hero is near. It does not run from pirates, because it trusts the escort.
local function follows(s,dt,wx,wy,top)
  local q=s.contract
  if not q then return wx,wy,top end
  local h=G.hero
  if (h.x-s.x)^2+(h.y-s.y)^2>26*26 or not h.ship then return 0,0 end
  s.lookOn=(s.lookOn or 0)-dt
  if s.lookOn<=0 then
    s.lookOn=.3
    local way=W.way(q.from,q.to)
    local x,y=L.at(way,q.d)
    while (x-s.x)^2+(y-s.y)^2<81 and q.d<q.long do q.d=q.d+3 x,y=L.at(way,q.d) end
    s.wx,s.wy=S.steer(s,x-s.x,y-s.y)
  end
  return s.wx or 0,s.wy or 0,s.top*.92
end
local function hire(q)
  local way=W.way(q.from,q.to)
  q.long=L.long(way)
  local x,y,n=L.at(way,max(0,q.d-8))
  local p=way[min(#way,n or 2)] or way[#way]
  local s=S.new('trader',x,y,{a=atan2(p[2]-y,p[1]-x),crew=CREW.trader,keep=true,reach=16,home={x=x,y=y,r=6}})
  if not s then return end
  s.job=q.id s.contract=q s.mind=follows
  fill(s,16)
  if q.hp then s.hp=max(20,s.max*q.hp) end
  return s
end
-- Two attacks lie on the way: the first at a third of it, and the second at two thirds.
local function attack(q,s)
  local kind=q.hits==0 and 'cutter' or q.long>240 and 'brig' or 'cutter'
  local way=W.way(q.from,q.to)
  for k=0,9 do
    local x,y=L.at(way,q.d+20)
    local a=k*pi/5
    x,y=x+cos(a)*(6+k),y+sin(a)*(6+k)
    if S.sea(x,y) and (x-G.hero.x)^2+(y-G.hero.y)^2>19*19 then
      local p=S.new(kind,x,y,{a=atan2(s.y-y,s.x-x),crew=CREW[kind],goods=goods(kind),keep=true,reach=5,home={x=s.x,y=s.y,r=8}})
      if p then
        p.raid=q.id fill(p,8) p.lane=nil arm(p) p.brother=nil
        q.hits=q.hits+1
        G.say('A black sail comes for the trader.',BAD) G.sound('horn')
        return p
      end
    end
  end
  q.hits=q.hits+1
end
local function escorts()
  local h=G.hero
  for _,q in ipairs(W.state().jobs) do if q.kind=='escort' then
    q.long=q.long or L.long(W.way(q.from,q.to))
    local s=jobShip(q)
    if not s then
      local x,y=L.at(W.way(q.from,q.to),q.d)
      if h.y<512 and (h.x-x)^2+(h.y-y)^2<45*45 then s=hire(q) end
    end
    if s then
      s.contract,s.mind=q,follows
      q.hp=s.hp/s.max
      if q.hits<2 and q.d>q.long*(q.hits==0 and .34 or .68) then attack(q,s) end
      local e=L.harbour[q.to].road
      if q.d>=q.long and (s.x-e[1])^2+(s.y-e[2])^2<14*14 then
        s.job,s.contract,s.mind,s.leaves=nil,nil,nil,G.time+50
        s.home={x=e[1],y=e[2],r=8}
        if s.crew[1] then G.speak(s.crew[1],'Land! We owe you a drink, captain.') end
        W.pay(q,'The trader is safe in '..L.harbour[q.to].name..'.')
        break
      end
    end
  end end
end

-- All ships of the pack -------------------------------------------------------------------------------------------------------------
local function near(foes)
  local h=G.hero
  local n=0
  for i=1,#S.list do local s=S.list[i] if not s.sunk and h.ship~=s and (s.x-h.x)^2+(s.y-h.y)^2<3600 and (not foes or s.foe and not s.beaten) then n=n+1 end end
  return n
end
local function harboured(x,y) for _,q in ipairs(L.harbours) do if (q.dock[1]-x)^2+(q.dock[2]-y)^2<34*34 then return true end end end
R.quiet=0                              -- Until this time of the game no new ship comes into view. A great monster sets it.
local function patrols()
  local h=G.hero
  local at=h.y<512 and not h.shade and not h.wings and (h.ship or h.boat)
  local built
  for _,q in ipairs(R.patrols) do
    local s=R.of(q.id)
    if s then
      if not s.sunk and not s.beaten and not s.spared then
        -- The ship leads its place on the way along.
        local x,y=R.place(q)
        for _=1,8 do if (x-s.x)^2+(y-s.y)^2<100 then q.d=q.d+3 x,y=R.place(q) end end
        s.leg,s.legT=s.leg or {0,0},20
        s.leg[1],s.leg[2]=x,y
        s.home.x,s.home.y=s.x,s.y
      end
      local d=(s.x-h.x)^2+(s.y-h.y)^2
      if not s.sunk and not s.lash and h.ship~=s and not s.mine and d>(s.spared and 40*40 or 58*58) then
        if not s.spared and not s.beaten then R.worn[q.id]={hp=s.hp,rig=s.rig,scars=s.scars,at=h.play} else lost(q.id) end
        S.remove(s)
      end
      q.t=h.play
    else
      -- One route takes some milliseconds, so there is none before the hero goes to sea.
      if not q.way then if at and not built then built=true route(q) q.d=q.long*2*q.first+h.play*q.pace q.t=h.play end
      else
        q.d=(q.d or q.long*2*q.first)+max(0,min(2e4,h.play-(q.t or h.play)))*q.pace
        q.t=h.play
        if at and R.quiet<G.time and R.sails(q) and near()<3 and (q.kind=='trader' or q.kind=='royal' or near(true)<(q.fame and 1 or 2)) then
          local x,y=R.place(q)
          local d=sqrt((x-h.x)^2+(y-h.y)^2)
          if d>25 and d<42 and not (harboured(x,y) and q.kind~='trader' and q.kind~='royal') then
            local u,v=R.place(q,q.d+4)
            raise(q,x,y,atan2(v-y,u-x))
          end
        end
      end
    end
  end
end
local slow,paleT=0,0
function R.update(dt)
  local h=G.hero
  ghosts(dt)
  for i=#S.list,1,-1 do
    local s=S.list[i]
    if s.fuse and not s.sunk then
      s.fuse=s.fuse-dt
      if s.fuse<4 and not s.told then s.told=true G.say(h.ship==s and 'Four seconds. Jump!' or 'Four seconds.',BAD) end
      if rnd()<dt*12 then local x,y=S.world(s,S.HELM+1.2,0) G.burst(x,y,S.SEA+34,2,255,200,90,1) end
      if s.fuse<=0 then
        s.fuse=nil
        if s.lash then S.part(s) end
        local x,y=S.world(s,.4,0)
        G.burst(x,y,S.SEA+24,26,255,170,70,3,{up=90,life=.9}) G.sound('boom',s) G.shake=1
        S.sink(s,h)
      end
    end
  end
  if R.tale and R.tale.t<G.time then local q=R.tale R.tale=nil G.open('say',{who=q.who,text={q.text}}) end
  slow=slow-dt
  if slow>0 then return end
  slow=.5
  -- The crew has no time for a chat while it fights.
  if G.boss then G.chatT=max(G.chatT,3) end
  for i=1,#S.list do
    local s=S.list[i]
    if (s.lane or s.raid or s.job) and not s.armed and not s.mine then
      arm(s)
      -- The hero saved in the middle of a fight on two decks, so the hooks hold again.
      if s.tied then s.tied=nil local q=S.mine(true) if q and not q.lash and not s.beaten and (q.x-s.x)^2+(q.y-s.y)^2<120 then S.board(q,s) end end
    end
    if s.foe and not s.beaten and not s.sunk and #s.crew>0 and not (s.brother and h.ship and h.ship.black and not s.spurned) and (s.x-h.x)^2+(s.y-h.y)^2<324 then G.chatT=max(G.chatT,3) end
    if s.brother and not s.spurned and h.ship and h.ship.black and not s.passed and not s.beaten and (s.x-h.x)^2+(s.y-h.y)^2<18*18 then s.passed=true G.say('The '..s.name:gsub('^The ','')..' sees your black flag and lets you pass.',GOOD) end
  end
  for i=#S.list,1,-1 do
    local s=S.list[i]
    local d=(s.x-h.x)^2+(s.y-h.y)^2
    if not s.lash and h.ship~=s and not s.mine and not s.sunk then
      if s.leaves and (s.leaves<G.time and d>400 or d>2000) then S.remove(s)
      elseif s.raid and d>(s.spared and 1600 or 3300) then S.remove(s) end
    end
  end
  if P.empty then return end
  patrols() escorts()
  -- The Pale Lantern waits for a quiet night at sea.
  local q=h.ship
  if q and q.mine and not pale and G.night() and R.quiet<G.time and not G.boss and R.ready('lantern') and W.count('beaten')+W.count('voyage')>=1 and L.open(q.x,q.y)==2 and near()==0 and abs(q.v)<9 then
    paleT=paleT+.5
    if paleT>(G.weather.kind=='mist' and 8 or 40) then paleT=0 R.call() end
  elseif not q then paleT=0 end
  -- A day at sea makes a sailor.
  if q and q.mine and h.steers and q.v>2 then R.sailT=(R.sailT or 0)+.5 if R.sailT>90 then R.sailT=0 W.count('voyage',1) end end
end

function R.game(game,kit)
  G,S=game,require 'ship'
  R.worn={}
  local C=require('data').creatures
  for id in pairs(R.captains) do C[id].update=waits end
  local function clean() pale,paleT,slow,R.tale,R.quiet,R.worn=nil,0,0,nil,0,{} for _,q in ipairs(R.patrols) do q.d=q.long and q.long*2*q.first+(G.hero and G.hero.play or 0)*q.pace or nil q.t=nil if not q.d then q.way=nil end end end
  G.on('new',clean) G.on('load',clean)
  S.keeps[#S.keeps+1]={
    save=function(s,q) q.lane,q.raid,q.job,q.tied,q.struck,q.fuse=s.lane,s.raid,s.job,s.lash and s.lash.mine and not s.mine and true or nil,s.struck,s.fuse and 12 or nil q.pace2=s.lane and s.top or nil end,
    load=function(s,q)
      if s.mine then return end
      if type(q.lane)=='string' and (R.patrol[q.lane] or q.lane=='lantern') then s.lane=q.lane end
      if q.raid then s.raid=tostring(q.raid) end
      if q.job then s.job=tostring(q.job) end
      s.tied,s.struck=q.tied==true or nil,q.struck==true or nil
      if s.lane and R.patrol[s.lane] then local p=R.patrol[s.lane] s.top,s.skill=p.top or s.top,p.skill or s.skill end
      if type(q.fuse)=='number' then s.fuse=12 end
      s.named=true
    end}
  G.on('update',R.update)
  G.on('kill',function(m)
    if not R.captains[m.mob] then return end
    local s=m.crew
    if s and not s.mine and not s.sunk and s.captain==m then
      local left=0
      for i=1,#s.crew do if s.crew[i]~=m and not s.crew[i].dead then left=left+1 end end
      if left>0 then submit(s) end
    end
  end)
  G.on('ship_beaten',function(s) if (s.lane or s.raid) and s.kind~='trader' and s.kind~='royal' then R.win(s) end end)
  G.on('ship_sunk',function(s,source)
    local by=source==G.hero or source and source.mine
    if s.contract then local q=s.contract s.contract=nil W.fail(q,'The trader for '..L.harbour[q.to].name..' is lost.') end
    if not (s.lane or s.raid) or s.mine then return end
    if s.fame and by then R.fameWon(s) s.goods[#s.goods+1]=not s.struck and G.item(R.fames[s.fame].flag) or nil end
    lost(s.lane,s.fame and 5 or nil)
    if not by then return end
    local h=G.hero
    if s.kind=='trader' or s.kind=='royal' then h.honour=h.honour-25 G.say('The harbours hear about it.',BAD) return end
    if not s.won then W.count('beaten',1) end
    W.count('sunk',1)
    h.fame,h.honour,h.dirty=h.fame+(s.fame and 20 or 5),h.honour+3,true
  end)
  G.on('ship_boarded',function(s,by)
    local q=by.mine and s or s.mine and by
    if q and q.captain and not q.captain.dead and not q.beaten then G.say('Hooks join the two decks. The captain waits at the wheel.',GOLD) end
  end)
  G.on('ship_broken',function(s,source) if source and (source==G.hero or source.mine) and s.foe then G.say('Her sails are gone. Come close and throw the hooks.',GOLD) end end)
  G.on('ship_spurned',function(s) if s.passed then G.say('The '..s.name:gsub('^The ','')..' does not trust your flag any more.',BAD) end end)
end
function R.deeds(M,kit)
  local A=M.do_
  -- At the wheel of a beaten ship the hero decides. This offer comes before the one to take the ship.
  G.on('focus',function(h,offer)
    local s=h.ship
    if not s or h.shade or h.cross or s.sunk then return end
    if s.beaten and s.won and not s.fuse then
      local d=sqrt((h.u-S.HELM)^2+h.v^2)
      if d<1.7 then local x,y=S.world(s,S.WHEEL,0) offer(d-1,x,y,{kind='verdict',label='Decide',ship=s,x=x,y=y}) end
    end
    if pale and pale.stage=='ask' and s.mine then local q=pale.s offer(.9,h.x+h.fx,h.y+h.fy,{kind='ladle',label='Answer the dead',ship=q,x=h.x+h.fx,y=h.y+h.fy}) end
  end)
  G.on('sail',function(h,offer) if pale and pale.stage=='ask' then offer(.5,h.x,h.y,{kind='ladle',label='Answer the dead',ship=pale.s,x=h.x,y=h.y}) end end)
  function A.verdict(f) G.open('sails_verdict',f.ship) end
  function A.ladle() G.open('sails_ladle') end
end
return R
