-- The serpent with eight heads. It sleeps as a hill with pines in the closed valley of Redgate Isle.
--   Wine    Eight barrels stand in the valley. The hero fills each one with a jar of strong wine, and he can fill it again during the fight.
--   Drink   The serpent goes to a full barrel, one head drinks it empty, and the head falls asleep on the ground.
--   Blows   A head that sleeps takes full damage. The scales of a head that is awake stop almost everything. A head without health falls off, and
--           no new one grows. Its health is the sum of its heads, so the bar shows how many are left.
--   Tail    A sword without a name lies in its tail, and the hero gives it a name.
-- The flags root_wine and root_heads hold the barrels and the heads, so a save in the fight keeps both. What the hero cut off stays off for the
-- days of this serpent, so also a hero without wine comes to an end.
local S={}
local floor,min,max,abs,sqrt,sin,cos,pi,atan2=math.floor,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.pi,math.atan2
local rnd=math.random
S.HEADS=8
S.NAP=21                     -- The seconds that a head sleeps.
S.AWAKE=.06                  -- The part of a blow that reaches a head that is awake.
S.THIRST=6                   -- The seconds between two barrels.
function S.game(G,C)
  local World,X,D=C.World,C.X,C.D
  local N,def=G.necks,X.creatures.eight_serpent
  local v,q=World.places.eight_valley,C.places.serpent
  if not v or not q then return end
  local hoard=require 'more.hoard.core'
  local PART=def.hp/S.HEADS
  S.PART=PART
  -- The barrels --------------------------------------------------------------------------------------
  local tubs={}
  S.tubs=tubs
  for i,b in ipairs(v.barrels) do tubs[i]={x=b[1]+.5,y=b[2]+.5,tx=b[1],ty=b[2]} end
  local function wine() local n=C.flag 'wine' return type(n)=='number' and n or 0 end
  function S.full(i) return floor(wine()/2^(i-1))%2==1 end
  function S.count() local n=0 for i=1,#tubs do if S.full(i) then n=n+1 end end return n end
  function S.fill(i,on)
    if S.full(i)==on then return end
    C.set('wine',wine()+(on and 1 or -1)*2^(i-1))
    World.set(tubs[i].tx,tubs[i].ty,on and 'tub_wine' or 'tub')
    G.focusT=0
  end
  local pour={kind='root_fill',label='Pour in the wine'}
  G.on('focus',function(h,offer)
    if h.shade or h.boat then return end
    if abs(h.x-v.cx)>16 or abs(h.y-v.cy)>16 then return end
    for i,b in ipairs(tubs) do
      if not S.full(i) then
        local d=sqrt((b.x-h.x)^2+(b.y-h.y)^2)
        if d<1.9 then pour.x,pour.y,pour.tub=b.x,b.y,i pour.label=G.count('strong_wine')>0 and 'Pour in the wine' or 'Look' offer(d-.5,b.x,b.y,pour) end
      end
    end
  end)
  function S.pour(i,free)
    if S.full(i) then return false end
    if not free then
      if G.count('strong_wine')<1 then G.say('An empty barrel of old wood. It smells of a feast that nobody survived. One jar of strong wine fills it.','c8d8e8') return false end
      G.take('strong_wine',1)
    end
    S.fill(i,true)
    local b=tubs[i]
    G.sound('root_pour',b) G.burst(b.x,b.y,World.z(b.x,b.y)+30,12,190,50,80,1.2)
    local n=S.count()
    G.say(n==#tubs and 'All eight barrels are full. The hill breathes in.' or n==1 and 'One barrel is full. The pines on the hill move, and there is no wind.' or n..' barrels are full.',C.GOLD)
    local m=S.find()
    if m and n==#tubs and m.hold=='sleep' then m.smellT=3.4 end
    return true
  end
  -- The gate of the valley.
  function S.settle()
    if C.flag 'valley' and not hoard.state.valley then hoard.valley(true) end
    for i,b in ipairs(tubs) do local name=S.full(i) and 'tub_wine' or 'tub' if World.name(b.ty*D.W+b.tx)~=name then World.set(b.tx,b.ty,name) end end
  end
  function S.find() for i=1,#G.mobs do local m=G.mobs[i] if m.mob=='eight_serpent' and not m.dead then return m end end end
  -- The heads ------------------------------------------------------------------------------------------
  -- Three digits of the flag root_heads hold the health of one head from 0 to 200. Two numbers hold four heads each.
  local function pack(m)
    if not m.spawner then return end
    local a,b=0,0
    for i=1,4 do a=a+floor(min(999,max(0,m.pool[i]))+.5)*1000^(i-1) b=b+floor(min(999,max(0,m.pool[i+4]))+.5)*1000^(i-1) end
    C.set('heads_a',a) C.set('heads_b',b) C.set('heads_e',m.extra) C.set('heads_day',G.hero.play)
  end
  local function forget() for _,k in ipairs{'heads_a','heads_b','heads_e','heads_day'} do C.set(k,nil) end end
  S.pack,S.forget=pack,forget
  local function sum(m) local n=0 for i=1,S.HEADS do n=n+max(0,m.pool[i]) end return n end
  function S.alive(m) local n=0 for i=1,S.HEADS do if m.pool[i]>0 then n=n+1 end end return n end
  function S.cut(m,i)
    m.pool[i]=0
    m.naps[i]=nil
    if N.state(m,i)=='small' then N.set(m,i,'awake') end
    N.cut(m,i) N.burn(m,i)
    G.sound('root_cut',m,1.2) G.shake=min(1,G.shake+.5) G.voice(m,'hurt',1.1,true)
    local x,y=N.place(m,i)
    G.burst(x,y,World.z(x,y)+10,22,190,40,46,2.4)
    local left=S.alive(m)
    if left>0 then C.word(m,left==1 and 'One head left' or left..' heads left',C.GOLD,x,y,World.z(x,y)+34) end
    pack(m)
  end
  -- The head that a blow from a place meets, and whether it sleeps.
  local function meets(m,x,y)
    local i,d=N.near(m,x,y,'asleep')
    if i and d<2.7 then return i,true end
    return N.near(m,x,y,'awake'),false
  end
  def.harm=function(m,amount,source,o)
    if not m.pool then return amount end
    if m.trial then return amount end
    if m.hold=='sleep' then if source then S.rouse(m) end return 0 end
    local i,nap
    if source then i,nap=meets(m,source.x+(source.fx or 0)*.6,source.y+(source.fy or 0)*.6) else i=N.near(m,m.x,m.y,'asleep') nap=i~=nil if not i then return 0 end end
    if not i then
      -- All heads that live are in a movement between two states.
      for k=1,S.HEADS do if m.pool[k]>0 then i=k end end
      if not i then return amount end
    end
    if nap then if o.crit or amount>=8 then local x,y=N.bed(m,i) G.burst(x,y,World.z(x,y)+8,6,200,50,50,1.6) end
    else
      amount=amount*S.AWAKE
      if source==G.hero and (m.scaleT or 0)<G.time then
        m.scaleT=G.time+1.8 local x,y=N.place(m,i) C.word(m,'Scales','c8d8ff',x,y,World.z(x,y)+40) G.sound('hoard_plate',m,.7)
        C.once('t_scales','Its scales stop your blade while a head is awake. A head that drinks strong wine falls asleep.')
      end
    end
    amount=min(amount,m.pool[i])
    m.pool[i]=m.pool[i]-amount
    if m.pool[i]<.5 then
      m.pool[i]=0
      if S.alive(m)==0 then return m.hp+1 end
      S.cut(m,i)
    end
    -- The bar shows the health of all heads.
    local now=sum(m)
    local x,y=N.bed(m,i)
    return max(.01,m.hp-now),x,y
  end
  -- The fight ---------------------------------------------------------------------------------------------
  function S.rouse(m)
    if m.hold~='sleep' then return end
    N.wake(m)
    m.hold,m.smellT=nil,nil
    m.target,m.alert,m.met=G.hero,9,true
    m.thirst=2.6
    G.face(m,G.hero.x,G.hero.y)
    G.voice(m,'call',1.2,true) G.sound('root_quake',m) G.shake=1
    G.say(S.alive(m)<S.HEADS and 'The hill opens the eyes that it still has.' or 'The hill stands up. It has eight heads, and all of them are thirsty.','c8a0ff')
  end
  local function lie(m)
    m.hold='sleep' m.target,m.wind,m.drinkAt=nil,nil,nil
    m.fx,m.fy=.707,.707
    for i=1,S.HEADS do if m.pool[i]>0 then m.pool[i]=PART N.set(m,i,'awake') m.naps[i]=nil end end
    m.necks=nil
    m.hp=sum(m)
    pack(m)
  end
  S.lie=lie
  -- The facing and the distance that bring the place of a head to a barrel.
  local function aim(m,i,b)
    local px,py=N.place(m,i)
    local dx,dy=px-m.x,py-m.y
    local far=sqrt(dx*dx+dy*dy)
    local off=atan2(dy,dx)-atan2(m.fy,m.fx)
    return atan2(b.y-m.y,b.x-m.x)-off,far,(off+pi)%(2*pi)-pi
  end
  -- Choose a full barrel and a head that is awake. The closest barrel wins, and then the head that needs the smallest turn.
  -- A head that sleeps holds the body, so then only a barrel within the reach of another head counts.
  function S.choose(m)
    if N.count(m,'asleep')>0 then
      for i,b in ipairs(tubs) do if S.full(i) then
        local k,d=N.near(m,b.x,b.y,'awake')
        if k and d<N.reach*.55 and m.pool[k]>0 then return i,k end
      end end
      return
    end
    local tub,best=nil,1e9
    for i,b in ipairs(tubs) do if S.full(i) then local d=(b.x-m.x)^2+(b.y-m.y)^2 if d<best then tub,best=i,d end end end
    if not tub then return end
    local head,least=nil,1e9
    local b=tubs[tub]
    local at=atan2(b.y-m.y,b.x-m.x)-atan2(m.fy,m.fx)
    for i=1,S.HEADS do if N.state(m,i)=='awake' and m.pool[i]>0 then
      local _,_,off=aim(m,i,b)
      local d=abs((at-off+pi)%(2*pi)-pi)
      if d<least then head,least=i,d end
    end end
    return tub,head
  end
  local function toBarrel(m,dt)
    local g=m.goalTub
    local b=tubs[g.tub]
    if not S.full(g.tub) or N.state(m,g.head)~='awake' then m.goalTub=nil return false end
    g.t=g.t+dt
    if g.t>9 then m.goalTub,m.thirst=nil,4 return false end
    local want,far=aim(m,g.head,b)
    local now=atan2(m.fy,m.fx)
    local turn=(want-now+pi)%(2*pi)-pi
    local step=min(abs(turn),2.2*dt)
    now=now+(turn<0 and -step or step)
    m.fx,m.fy=cos(now),sin(now)
    local dx,dy=b.x-m.x,b.y-m.y
    local d=sqrt(dx*dx+dy*dy)
    local miss=d-far
    if abs(miss)>.12 then
      local s=min(abs(miss),(1.1+1.5*min(1,S.alive(m)/8))*dt)*(miss<0 and -1 or 1)
      local x,y=m.x,m.y
      World.move(m,dx/d*s,dy/d*s,m.r) m.z=World.z(m.x,m.y) m.moving=.12
      if abs(m.x-x)+abs(m.y-y)<abs(s)*.2 then g.jam=(g.jam or 0)+dt end
    end
    local px,py=N.place(m,g.head)
    if (px-b.x)^2+(py-b.y)^2<(N.reach*.6)^2 or (g.jam or 0)>.6 and (px-b.x)^2+(py-b.y)^2<N.reach^2*.98 then
      if N.drink(m,g.head,3,b.x,b.y) then
        m.drinkAt={tub=g.tub,head=g.head,t=2.1} m.goalTub=nil
        G.sound('root_gulp',b) C.once('t_drink','A head drinks. When it sleeps, strike it.')
      end
    end
    return true
  end
  local saveT,snoreT=0,0
  def.update=function(m,dt)
    if not m.pool then return false end
    local h=G.hero
    if not m.trial then m.hp=max(1,sum(m)) end
    m.secret=m.hold=='sleep' or nil
    if m.hold=='sleep' then
      m.target=nil
      if m.smellT then m.smellT=m.smellT-dt if rnd()<dt*8 then G.shake=max(G.shake,.12) G.burst(m.x+rnd()*4-2,m.y+rnd()*4-2,m.z+20+rnd()*20,1,90,130,70,1) end if m.smellT<=0 then S.rouse(m) end end
      return true
    end
    local home=m.spawner and true
    if home then
      local gone=not C.here(m) or abs(h.x-v.cx)>15 or abs(h.y-v.cy)>15
      if gone then
        m.goneT=(m.goneT or 0)+dt
        if m.goneT>7 then
          m.target,m.goalTub=nil,nil
          local dx,dy=m.hx-m.x,m.hy-m.y
          if dx*dx+dy*dy<.6 or m.goneT>20 then m.goneT=nil lie(m) return true end
          C.kit.walk(m,dx,dy,def.speed,dt)
          return true
        end
      else m.goneT=nil m.target,m.alert=h,6 end
      saveT=saveT-dt if saveT<=0 then saveT=1 pack(m) end
    end
    -- The heads that sleep.
    local asleep=0
    for i=1,S.HEADS do
      if N.state(m,i)=='asleep' then
        asleep=asleep+1
        local t=(m.naps[i] or S.NAP)-dt
        m.naps[i]=t
        if t<=0 and N.wake(m,i,2) then m.naps[i]=nil end
      elseif m.naps[i] and N.state(m,i)~='asleep' then m.naps[i]=nil end
    end
    m.asleepN=asleep
    if asleep>0 then
      snoreT=snoreT-dt
      if snoreT<=0 then
        snoreT=2.2
        local i=N.near(m,h.x,h.y,'asleep')
        if i then local x,y=N.bed(m,i) G.sound('root_snore',{x=x,y=y},.8) G.burst(x,y,World.z(x,y)+16,2,200,216,255,.4,{up=24,life=1.6}) end
      end
    end
    -- A barrel becomes empty while the head is in it.
    local q=m.drinkAt
    if q then
      q.t=q.t-dt
      if q.t<=0 then
        m.drinkAt=nil
        if N.state(m,q.head)=='asleep' or m.poseId=='drink' then S.fill(q.tub,false) end
        m.thirst=S.THIRST
      end
    end
    if m.trial then return false end
    if m.poseId=='drink' and (m.pose or 0)>0 then return true end
    m.thirst=(m.thirst or 3)-dt
    if m.goalTub then
      if (m.pose or 0)>0 or m.deed or m.wind then return false end
      m.ability=max(m.ability or 0,.3)
      if toBarrel(m,dt) then return true end
    end
    if m.thirst<=0 and not (m.deed or m.wind or (m.pose or 0)>0 or m.necks and m.necks.due) then
      local tub,head=S.choose(m)
      if tub and head then
        m.goalTub={tub=tub,head=head,t=0}
        if not m.saw then m.saw=true G.word(m,'It smells the wine',C.GOLD) end
        return true
      end
      m.thirst=1
    end
    -- A head on the ground holds the whole body back.
    if asleep>0 then m.root=max(m.root or 0,.15) end
    return false
  end
  -- A head that sleeps lies some tiles before the body. A blow, a shot and a pet reach it there.
  local function limbs(m,x,y)
    local a,b,r=m.x,m.y,m.edge or .26
    local best=sqrt((a-x)^2+(b-y)^2)-r
    for i=1,S.HEADS do
      if N.state(m,i)=='asleep' then
        local u,v=N.bed(m,i)
        local d=sqrt((u-x)^2+(v-y)^2)-.7
        if d<best then best,a,b,r=d,u,v,.7 end
      end
    end
    return a,b,r
  end
  -- Moments ----------------------------------------------------------------------------------------------------
  G.on('spawn',function(m)
    if m.mob~='eight_serpent' then return end
    m.pool,m.naps,m.limbs={},{},limbs
    for i=1,S.HEADS do m.pool[i]=PART end
    N.start(m,S.HEADS)
    if not m.spawner then return end
    local a,b,e,day=C.flag 'heads_a',C.flag 'heads_b',C.flag 'heads_e',C.flag 'heads_day'
    -- What the hero cut off stays off for three days.
    if type(a)=='number' and type(b)=='number' and type(e)=='number' and type(day)=='number' and a>=0 and b>=0 and a<1e12 and b<1e12 and G.hero.play-day<3*G.DAYTIME then
      for i=1,4 do m.pool[i]=min(PART,floor(a/1000^(i-1))%1000) m.pool[i+4]=min(PART,floor(b/1000^(i-1))%1000) end
      if sum(m)<=0 then m.pool[1]=PART end
      m.extra=max(0,floor(e))
      local fight=C.here(m) and abs(G.hero.x-v.cx)<11 and abs(G.hero.y-v.cy)<11 and C.flag 'valley'
      for i=1,S.HEADS do
        local s=N.state(m,i)
        if m.pool[i]<=0 then N.set(m,i,'burnt') elseif s=='asleep' and fight then m.naps[i]=S.NAP*.6 elseif s~='awake' then N.set(m,i,'awake') end
      end
      m.hp=sum(m)
      if fight and C.flag 'eight_on' then m.target,m.alert,m.met,m.thirst=G.hero,9,true,2 return end
    end
    lie(m)
  end)
  -- The necks move also during a blow.
  -- A head on the ground is an anchor: the body does not turn away from the blade while the head sleeps.
  G.on('update',function(dt)
    local b=S.find()
    if not b or not b.pool then return end
    N.update(b,dt)
    if b.hold~='sleep' and N.count(b,'asleep')>0 then
      if b.pinX then b.fx,b.fy=b.pinX,b.pinY else b.pinX,b.pinY=b.fx,b.fy end
    else b.pinX=nil end
  end)
  G.on('update',function(dt)
    local h=G.hero
    if h.y>=D.LAND or abs(h.x-v.cx)>40 or abs(h.y-v.cy)>40 then return end
    S.tick=(S.tick or 0)-dt
    if S.tick<=0 then S.tick=1 S.settle() local m=S.find() C.set('eight_on',m and m.hold~='sleep' and m.spawner and true or nil) end
    -- The sword waits for a name.
    if S.swordT then S.swordT=S.swordT-dt if S.swordT<=0 then S.swordT=nil S.blade() end end
  end)
  -- The tail opens after the fall, and a sword stands in it.
  function S.blade()
    local b=S.fell
    if not b then return end
    S.fell=nil
    local x,y=G.place(b.x,b.y,.3)
    local it=G.relic 'nameless_sword'
    G.bodies[#G.bodies+1]={body=true,x=x,y=y,z=World.z(x,y),name='A sword in the tail',items={it},icon=X.items.nameless_sword.icon,t=900,age=0,lift=0,tall=-8,raised=true,prize='root'}
    G.sound('root_blade',{x=x,y=y}) G.burst(x,y,World.z(x,y)+12,34,190,220,255,2.4,{up=40,life=1.2})
    G.say('Something shines in the tail of the serpent. A sword lies there, and nobody ever gave it a name.',C.GOLD)
  end
  -- The sword of the hero that has no name yet. The window opens one time in each session, until the hero chooses.
  function S.unnamed()
    local h=G.hero
    if h.gear.weapon and h.gear.weapon.id=='nameless_sword' and not h.gear.weapon.name then return h.gear.weapon end
    for _,it in ipairs(h.pack) do if it.id=='nameless_sword' and not it.name then return it end end
  end
  function S.name(it,name)
    it.name=name
    G.hero.dirty=true
    G.sound('triumph') G.say('Its name is '..name..'. The blade rings one time, as if it answers.',C.GOLD)
    C.set('named',true)
  end
  local nameT=1
  G.on('update',function(dt)
    nameT=nameT-dt
    if nameT>0 then return end
    nameT=.7
    local h=G.hero
    -- He can also choose later: the window opens again when he takes the sword in his hand.
    local w=h.gear.weapon
    local held=w and w.id=='nameless_sword' and not w.name or false
    if held and not S.held then S.asked=nil end
    S.held=held
    if h.shade or S.asked or G.target and not G.target.dead or not G.open then return end
    local it=S.unnamed()
    if it then S.asked=true G.open('root_name',it) end
  end)
  G.on('kill',function(m,_,mine)
    if m.mob~='eight_serpent' then return end
    forget() C.set('eight_on',nil)
    if mine then
      C.set('eight',true)
      G.say('The hill lies down for the last time. Below the pines, the valley is quiet.','c8a0ff')
      if not (G.hero.named and G.hero.named.nameless_sword) then S.fell={x=m.x-m.fx*5.6,y=m.y-m.fy*5.6} S.swordT=3.2 end
    end
  end)
  local function fresh() S.tick,S.swordT,S.fell,S.asked,S.held,nameT=0,nil,nil,nil,nil,1 S.settle() end
  G.on('new',fresh) G.on('load',fresh)
end
return S
