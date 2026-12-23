-- The rules of the levels 1 to 5, and what the hero does with the things of this cave.
--   1  The hounds follow the scent of the hero over 22 tiles. Ash hides it for 25 seconds. Fire comes out of the road in turn.
--   2  Chains fall on the bridges in turn. A wheel in each yard starts a platform. Nine captives wait in three groups.
--   3  The dark. A basket has torches, four bowls take a flame, and three doors take the embers.
--   4  The stones of the lake, the ferry of bone and its two bells.
--   5  The gryphon on its perch.
local W={}
local floor,min,max,abs,sqrt,sin,cos,pi=math.floor,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.pi
local rnd=math.random
-- The captives: a man, a woman and an old man in turn.
W.names={'Ranulf','Hadda','Edmar','Halle','Maren','Torvald','Runar','Siv','Ulvar'}
W.looks={'captive','captive_woman','captive_elder'}
W.SCENT,W.ASH=22,25        -- How far the hounds smell the hero, and how long the ash hides him.
W.TURN={vent=5.2,chain=6.6}
W.ENOUGH=3                 -- So many free captives light the fire of The Chain Works.
local looks=W.looks

function W.game(G,kit,P)
  local C=P.rules.core
  local World,X,q=C.World,require 'data',C.q
  local flag,set,hint=C.flag,C.set,C.hint
  W.ash=0                  -- The seconds for which the ash still hides the hero.
  W.portT=0                -- The seconds until the port stands at the top.
  -- The seconds for which each wheel still turns, and its angle in sixteenths of a half turn: the wheels of the platforms 1 to 3 and the one of the port.
  W.turnT,W.angle={0,0,0,0},{0,0,0,0}
  W.wheels={q.wheels[1],q.wheels[2],q.wheels[3],q.portWheel}
  W.bell=0                 -- The seconds for which the bell W.bellN still swings.
  function W.freed() local n=0 for i=1,9 do if flag('free'..i) then n=n+1 end end return n end

  -- What stands or is gone because of a flag -----------------------------------------------------------------------
  local function port()
    for i=0,q.port.n-1 do
      local x,y=q.port.x+i,q.port.y
      local name=World.name(World.at(x,y))
      if flag 'port' then if name=='ff_block' then World.set(x,y,nil) end elseif name~='ff_block' then World.set(x,y,'ff_block') end
    end
  end
  -- The place of a free captive beside the fire of the far landing.
  local function seat(i) local c=q.camps[2] local a=i*pi*2/9+.4 local x,y=G.place(c.x+.5+cos(a)*2.5,c.y+.5+sin(a)*2) return x,y end
  local function captives()
    for i=1,#q.captives do
      local p=q.captives[i]
      local look=looks[(i-1)%3+1]
      if flag('free'..i) then
        local x,y=seat(i)
        local e=C.actor(look,x,y,{extra=1,number=i})
        local c=q.camps[2] G.face(e,c.x+.5,c.y+.5)
      else C.actor(look,p.x,p.y,{hold='work',number=i,fx=i%2==0 and .9 or .3,fy=i%2==0 and .43 or .95}) end
    end
  end
  local function chains()
    for i,c in ipairs(q.chains) do
      local dx,dy=c[3]-c[1],c[4]-c[2]
      local l=sqrt(dx*dx+dy*dy)
      -- The part of the line that lies over the bridge. The mark shows only this part.
      local from,to
      for k=0,floor(l*4) do local i=World.at(c[1]+.5+dx/l*k/4,c[2]+.5+dy/l*k/4) if World.floor[i]>0 then from,to=from or k/4,k/4 end end
      C.actor('works_chain',c[1]+.5,c[2]+.5,{fx=dx/l,fy=dy/l,goal={min(12,l),0},chain=i,from=(from or 0)-.2,long=(to or l)-(from or 0)+.4})
    end
  end
  -- A steed on its perch. In The Hearth it waits beside the stair.
  function W.steed()
    local h=G.hero
    if h.mount==P.mount then return end
    for _,e in ipairs(C.actors) do if e.steed then return end end
    local x,y
    if C.level==5 then x,y=q.perch.x+2.5,q.perch.y+1.5 elseif C.level==6 and flag 'steed' then x,y=G.place(h.x+1.6,h.y-1.6) else return end
    W.beast=C.actor('gryphon_ash',x,y,{steed=true,shadow=3,fx=.95,fy=.3})
  end
  G.on('ff_level',function(l)
    W.over=nil
    if l==2 then captives() chains() end
    if l==5 or l==6 then W.steed() end
    if l then port() end
  end)
  G.on('ff_start',function() W.ash,W.portT,W.bell,W.over,W.beast=0,0,0,nil,nil for i=1,4 do W.turnT[i]=0 end port() end)

  -- The moments of the levels -----------------------------------------------------------------------------------------
  local grey,flake={156,148,156},{up=20,life=1.1,fall=10}
  local ventAt,chainAt={},{}
  local function gate(dt,h)
    -- The scent.
    if W.ash>0 then
      W.ash=W.ash-dt
      if rnd()<dt*7 then G.burst(h.x,h.y,h.z+10+rnd(16),1,grey[1],grey[2],grey[3],.5,flake) end
      if W.ash<=0 then G.say('The ash is gone from your clothes. The hounds smell you again.',C.FIRE) end
    end
    W.noseT=(W.noseT or 0)-dt
    if W.noseT<=0 then
      W.noseT=.5
      local n=0
      for i=1,#G.mobs do
        local m=G.mobs[i]
        if m.mob=='cinder_hound' and not m.dead then
          local d=G.dist(m,h)
          if W.ash>0 then
            if d>2.2 and m.target==h and not (m.tagged and G.time-m.tagged<3) then
              m.target,m.alert,m.hunt,m.think=nil,nil,nil,1.4
              m.wx,m.wy,m.ai=m.x+rnd(-3,3),m.y+rnd(-3,3),3
              if not m.lost then m.lost=true G.word(m,'?','c8d0e0') end
            end
          elseif not m.target and d<W.SCENT and h.hp>0 and not h.shade then m.target,m.alert,m.hunt,m.met,m.lost=h,8,G.time+30,true,nil n=n+1 end
        end
      end
      if n>0 then
        G.sound('howl',{x=h.x+4,y=h.y-4})
        hint('scent','The hounds smell you from far away. Cold ash lies in heaps on this plain, and ash has no smell.')
      end
    end
    -- The fire of the road.
    for i=1,#q.vents do
      local v=q.vents[i]
      if (v.x-h.x)^2+(v.y-h.y)^2<200 then
        local n=floor((G.time+i*W.TURN.vent/4)/W.TURN.vent)
        if ventAt[i]~=n then
          if ventAt[i] then G.mark('circle',v.x+.5,v.y+.5,{r=1.35,time=1.25,dmg=30,kind='fire'}) end
          ventAt[i]=n
        end
      end
    end
  end
  local function chainWorks(dt,h)
    for i=1,#C.actors do
      local e=C.actors[i]
      if e.chain then
        local n=floor((G.time+e.chain*W.TURN.chain/5)/W.TURN.chain)
        if chainAt[e.chain]~=n then
          if chainAt[e.chain] and (e.x+e.fx*4-h.x)^2+(e.y+e.fy*4-h.y)^2<260 then
            G.act(e,'lash',2.1,1.35)
            G.mark('line',e.x+e.fx*e.from,e.y+e.fy*e.from,{r=e.long,half=.8,dx=e.fx,dy=e.fy,time=1.35,dmg=38,kind='slam',hit={push=.5}}).heavy=true
            G.sound('ff_chain',e)
            if (e.x+e.fx*4-h.x)^2+(e.y+e.fy*4-h.y)^2<90 then hint('chain','The chains fall in turn. They hit a daemon as hard as you.') end
          end
          chainAt[e.chain]=n
        end
      end
    end
  end
  -- A free captive cheers, goes to the edge of the yard and comes to the fire on the far landing.
  local function goes(e,dt)
    e.goT=e.goT-dt
    if e.goT>0 then return end
    if not e.way then
      if q.captives[e.number].g==3 then local v=q.level[2] local x,y=seat(e.number) e.way={v[1]+39,v[2]+32.5,v[1]+49,v[2]+32.5,x,y}
      else e.way={e.x+(q.captives[e.number].g==1 and -1 or -1)*3.4,e.y} e.fade=true end
      e.at=1
    end
    if e.fade then e.alpha=max(0,(e.alpha or 255)-dt*150) end
    if C.go(e,e.way[e.at],e.way[e.at+1],3.2,dt) or e.fade and e.alpha<=0 then
      e.at=e.at+2
      if not e.way[e.at] then
        e.x,e.y=seat(e.number) e.z=World.z(e.x,e.y) e.alpha,e.step,e.way=nil,nil,nil
        local c=q.camps[2] G.face(e,c.x+.5,c.y+.5)
      end
    end
  end
  -- A young balewing crosses the lake, so the hero sees what waits on the next level.
  local function flies(e,dt)
    e.t=e.t+dt
    local v=q.level[4]
    e.x,e.y=v[1]+4+e.t*7,v[2]+20+6*sin(e.t*.8) e.z=World.z(e.x,e.y)
    e.fx,e.fy,e.air,e.lift,e.moving=.97,.24*cos(e.t*.8),64,64+6*sin(e.t*2),.12
    if e.x>v[1]+60 then return 'gone' end
  end
  G.on('update',function(dt)
    local l,h=C.level,G.hero
    if W.portT>0 then W.portT=max(0,W.portT-dt) end
    if W.bell>0 then W.bell=max(0,W.bell-dt) end
    for i=1,4 do if W.turnT[i]>0 then W.turnT[i]=max(0,W.turnT[i]-dt) W.angle[i]=W.angle[i]+dt*9 end end
    if not l then if W.ash>0 then W.ash=0 end return end
    if l==1 then gate(dt,h) elseif l==2 then chainWorks(dt,h)
    elseif l==4 and not W.over and h.x>q.level[4][1]+17 then
      W.over=C.actor('balewing_young',q.level[4][1]+4,q.level[4][2]+20,{t=0,step=flies,air=64,shadow=3})
      G.sound('wing_large',h) hint('over','Something with wings crosses the lake. It looks down, and it flies on.',C.FIRE)
    end
  end)

  -- The first victory in a level lights the fire of its resting place ----------------------------------------------------------
  G.on('kill',function(m,source,mine)
    local l=C.levelOf(m.x,m.y)
    if not l then return end
    if mine and m.mob then set('kill_'..m.mob,true) end
    if m.mob=='bale_guard' and l==1 then C.camp(1,'The guard house beside the port is empty now. Its fire burns for you.')
    elseif m.mob=='gloam_lord' then set('dark',true) C.settle() C.camp(3,'The hall is quiet, and its hearth takes a flame. A second way of light grows in the south.')
    elseif m.mob=='ash_priest' then C.camp(4,'The ash settles. A fire burns on the shore in the east.') end
  end)

  -- Captives and the steed: what the hero finds beside him ---------------------------------------------------------------------
  local free,talk,mount={kind='ff_free',label='Break the chain'},{kind='ff_talk',label='Talk'},{kind='ff_mount',label='Ride'}
  G.on('focus',function(h,offer)
    if h.shade or h.mount or not C.level then return end
    for i=1,#C.actors do
      local e=C.actors[i]
      local f=e.steed and mount or e.number and not e.step and (flag(C.free[e.number]) and talk or free)
      if f and e.pose<=0 then
        local d=G.dist(e,h)
        if d<(e.steed and 2.6 or 1.9) then
          if e.steed then f.label=flag 'steed' and 'Ride' or 'Break the chain' end
          f.actor,f.x,f.y=e,e.x,e.y
          offer(d-(f==talk and 0 or .4),e.x,e.y,f)
        end
      end
    end
  end)
  local thanks={'I counted the links for a year. I never want to count again.','Tell them in the town that I am late for supper.','The stair up is long. After this place it is a short walk.',
    'He lets us pull the chains, and he calls it mercy.','Both arms, hero. Bind both of his arms, and he has to step back.','The places where the pillars glow stay cold. We mended that floor often enough.',
    'My hands still pull when I sleep.','The priest burns the fallen once more. Hit him while he prays.','I know the big ones from the front. Nobody wants to know them from the front.'}
  W.thanks=thanks

  function W.deeds(M,k)
    local deny,work,label=k.deny,k.work,k.labels
    local A=M.do_
    label.ff_stone,label.ff_heap,label.ff_wheel,label.ff_cold,label.ff_rest,label.ff_basket='Read','Use the ash','Turn the wheel','Look','Rest','Take torches'
    label.ff_bell,label.ff_winch,label.ff_ballista,label.ff_eternal='Ring','Turn the winch','Shoot','Warm your hands'
    function A.ff_stone() G.open('say',{who='The stone of the embers',text=C.lines()}) end
    function A.ff_heap(f)
      work(.4,function()
        W.ash=W.ASH
        G.burst(G.hero.x,G.hero.y,G.hero.z+14,26,grey[1],grey[2],grey[3],1.4,flake) G.sound('ff_ash')
        G.say('You rub cold ash into your clothes. The hounds lose your scent for '..W.ASH..' seconds.',C.GOOD)
        return false
      end,{still=true})
    end
    function A.ff_wheel(f)
      local n=4
      for i=1,3 do if q.wheels[i].x==f.tx and q.wheels[i].y==f.ty then n=i end end
      if flag(n==4 and 'port' or 'wheel'..n) then return G.say('The wheel stands at its end.') end
      local k=0
      work(.6,function()
        k=k+1
        W.turnT[n]=.7 G.sound('ff_wheel',{x=f.tx+.5,y=f.ty+.5}) G.shake=min(1,G.shake+.12)
        if k<4 then return true end
        if n==4 then
          set('port',true) W.portT=1.8 port() G.sound('ff_gate',{x=q.port.x+2,y=q.port.y})
          G.say('The port rises into the wall. The road is open now.',C.GOLD)
        else
          set('wheel'..n,true) G.sound('ff_lift',{x=f.tx,y=f.ty})
          G.say('The chains take the load, and the platform begins to move. It carries what stands on it.',C.GOLD)
        end
        return false
      end,{still=true})
    end
    local cold={'A cold fire, and the coat of a guard beside it. He comes back while he lives.','Wood for a fire, and nobody here to make it. The captives know how. '..W.ENOUGH..' of them are enough.','Wet black wood. Something in this hall eats each flame.',
      'Each flame here dies in the ash of the priest.','The straw is warm, but the steed pulls at its chain. It lets nobody rest.','Dry wood in an iron basket. An ember of a daemon can light it.'}
    function A.ff_cold(f)
      local n
      for i=1,#q.camps do if q.camps[i].x==f.tx and q.camps[i].y==f.ty then n=i end end
      if n==6 then
        if G.count 'ember'==0 then return deny(cold[6]) end
        return work(.5,function() G.take('ember',1) C.camp(6,'The wood burns. Rest, because nobody rests behind the next arch.') return false end,{still=true})
      end
      G.say(cold[n] or cold[1])
    end
    function A.ff_rest() M.sleep(true) end
    function A.ff_basket()
      local n=G.count 'torch'
      if n>=4 then return G.say('You have '..n..' torches. Leave the others for the next one.') end
      if not G.give('torch',4-n) then return deny('Your pack is full.') end
      G.sound('pick') G.say('You take '..(4-n)..(n==3 and ' torch.' or ' torches.')..' Choose the torch as the quick item to light one.',C.GOOD)
    end
    function A.ff_bell(f)
      local n=q.ferryBells[1].x==f.tx and q.ferryBells[1].y==f.ty and 1 or 2
      W.bell,W.bellN=2.4,n G.sound('ff_bell',{x=f.tx+.5,y=f.ty+.5})
      if C.ring(n) then G.say('The ferry turns its skull, and it comes.',C.GOLD) else G.say('The ferry waits here. Step on it.') end
    end
    function A.ff_free(f)
      local e=f.actor
      if G.aim(5) then return deny('Not while a daemon stands beside you.') end
      if e.steed then return P.rules.saddle.free(e,work) end
      if e.pose>0 or flag('free'..e.number) then return end
      local k=0
      work(.55,function()
        k=k+1
        G.sound('ff_link',e) G.burst(e.x,e.y,e.z+8,7,255,220,150,1.8)
        if k<3 then return true end
        set('free'..e.number,true)
        e.hold=nil G.act(e,'free',3) e.goT,e.step=5,function(a,dt) if a.pose<=2 and (a.extra or 0)==0 then a.extra=1 G.act(a,'cheer',2) end return goes(a,dt) end
        local n=W.freed()
        G.say(W.names[e.number]..' is free. '..n..' of 9 captives walk without a chain.',C.GOLD) G.sound(n==9 and 'triumph' or 'rank')
        G.hero.honour=G.hero.honour+15
        if n==W.ENOUGH then C.camp(2,'The captives light a fire on the far landing. They keep a place for you.') end
        if n==9 then G.hero.fame=G.hero.fame+120 G.say('All nine are free. Rowanmere hears of this.',C.GOLD) end
        return false
      end,{still=true})
    end
    function A.ff_talk(f) local n=f.actor.number G.face(f.actor,G.hero.x,G.hero.y) G.open('say',{who=W.names[n],text={thanks[n]}}) end
    function A.ff_mount(f) if not flag 'steed' then return A.ff_free(f) end P.rules.saddle.up(f.actor) end
    function A.ff_winch(f) P.rules.surtar.winch(f,work,deny) end
    function A.ff_ballista(f) P.rules.surtar.shoot(f,work,deny) end
    function A.ff_eternal() G.hero.fed=max(G.hero.fed or 0,20) G.say('The fire that never goes out. It is warm, and it asks for nothing.',C.GOLD) end
  end
end
return W
