-- The headless dancer of the dead steppe. His eyes are in his chest, and his mouth is in his belly.
-- He dances in a ring of stones and hits his shield three times. On the fourth beat he turns once around with his axe.
-- A hero who rolls on the fourth beat is safe. Then the shield is open for one second.
-- He does not want a war. He wants a partner. At the end of the dance he laughs, and nobody dies.
-- A giant who fights on without a head comes from an old Chinese tale. The ring, the drum and the dance on four beats are our own idea.
local J={}
local C=require 'more.greek.core'
local floor,min,max,abs,sqrt=math.floor,math.min,math.max,math.abs,math.sqrt
local rnd=math.random
J.TURN=2.8                     -- The second of the turn. The three beats fall at .4, 1.2 and 2.
J.HIT=2.92                     -- The second in which the axe lands. A roll of .26 seconds on the beat, or a little beside it, is safe.
J.R,J.OPEN=4.6,1.1             -- The radius of the turn, and the seconds after it without a guard.
J.beats={.4,1.2,2}
J.LINE=6.2                      -- The first dance begins when the hero steps over this line.
local bash={id='bash',act='bash',form='cone',r=2.7,half=.8,time=1,rest=.6,wait=5,far=2.6,dmg=1.2,push=2.2}
function J.data(X,kit)
  kit.mob('headless_giant','The Headless Dancer',1000,46,66,14,2.2,1.6,2.6,12,0,'still',{size=5,peace=true,body=.6,view=30,voice='headless',sounds='greek',xp=420})
  X.creatures.headless_giant.deeds=nil
end
function J.game(G,kit)
  local World,P=C.World,C.P
  local ring=P.ring
  if not ring then return end
  local Marks=require 'marks'
  J.pulse={t=9,n=0}                      -- The ring on the ground at each beat, for the scene.
  local function hub(e) return sqrt((e.x-ring[1])^2+(e.y-ring[2])^2) end
  J.hub=hub
  -- He stands in his ring and guards himself.
  local function rest(m,again)
    m.dance,m.side,m.target,m.hold=nil,'still',nil,'guard'
    m.poison,m.poisonT,m.fear=nil,0,nil
    if again then m.againT=G.time+again end
  end
  local function begin(m)
    m.dance={state='salute',t=1.9,round=0}
    m.side,m.hold='foe',nil
    m.hp=m.max
    G.face(m,G.hero.x,G.hero.y)
    G.act(m,'salute',1.9)
    kit.speak(m,C.flag 'danced' and 'Again! Good! Listen to the drum!' or 'A guest! Do you hear it? Three beats. Then the turn!')
    G.sound('greek_drum',m,1,.8,30)
    C.set('seen_giant',true)
    J.live=m
  end
  J.begin=begin
  local function round(m)
    local d=m.dance
    d.state,d.t,d.beat,d.turned,d.second='beat',0,0,nil,nil
    d.round=d.round+1
    m.hold=nil
    G.act(m,'beat',2.4)
  end
  local mark={r=J.R,time=1,dmg=0,kind='slam'}
  -- The circle of the turn. The first half of its way in is always slower than the hero, so a hero who walks early is safe too.
  local function circle(m,time)
    mark.source,mark.time,mark.dmg=m,time,(m.def.lo+m.def.hi)/2*1.7
    local q=G.mark('circle',m.x,m.y,mark)
    q.hit.push,q.hit.throw,q.heavy=2,true,true
    m.dance.mark=q
    return q
  end
  local least=Marks.least({n=0,form='circle',r=J.R,b=0,half=0})
  J.LEAD=max(least,1.3)
  local function drop(m) local d=m.dance if d and d.mark then G.unmark(d.mark) d.mark=nil end end
  local function finish(m)
    drop(m)
    local h=G.hero
    m.hp=m.max*.1
    rest(m,60)
    m.hold=nil
    m.over=G.time+5.4
    G.face(m,h.x,h.y)
    G.act(m,'laugh',2.6)
    kit.speak(m,'Ha! Ha! Enough! You have the beat in your feet!')
    G.sound('greek_laugh',m,1,1,30) h.cheer=true
    if G.target==m then G.target=nil end
    local n=(C.flag 'danced' or 0)+1
    C.set('danced',n)
    h.honour=h.honour+(n==1 and 30 or 4) h.fame=h.fame+(n==1 and 45 or 6)
    if n==1 then
      G.say('Nobody falls today. The Headless Dancer lays an axe at your feet.',C.GOLD) G.sound('triumph')
      C.hand(G.relic 'headless_axe')
      G.say('The steppe knows you as Partner of the Fourth Beat.',C.GOLD)
    else G.say('A good dance. He gives you a purse from a dead king, who does not need it.',C.GOLD) C.hand(G.item('gold',90+rnd(60))) end
  end
  J.finish=finish
  local function update(m,dt)
    J.live=m
    local h=G.hero
    local d=m.dance
    if m.over then
      -- The bow at the end of the dance.
      if G.time>m.over then m.over=nil m.hold='guard' m.hp=m.max elseif m.pose<=0 then m.hold='honour' end
      return true
    end
    local near=not (h.shade or h.under or h.meek)
    if not d then
      if m.side~='still' then rest(m) end
      m.hold='guard'
      if m.hp<m.max then m.hp=min(m.max,m.hp+m.max*.1*dt) end
      local x,y=ring[1]-m.x,ring[2]-m.y
      if x*x+y*y>.3 then C.walk(m,ring[1],ring[2],m.def.speed,dt)
      else
        if near and C.far(m,h)<220 then C.turn(m,h.x-m.x,h.y-m.y,2,dt) end
        if m.pose<=0 and rnd()<dt*.18 then G.act(m,rnd()<.5 and 'tap' or 'look',2.6) end
      end
      -- The first dance starts by itself. After it, the hero asks for one.
      if near and hub(h)<J.LINE and not C.flag 'danced' and G.time>(m.againT or 0) and not h.mount then begin(m) end
      return true
    end
    m.target=h
    -- A hero who leaves the ring ends the dance.
    d.awayT=(hub(h)>ring[3]+1.2 or not near) and (d.awayT or 0)+dt or 0
    if d.awayT>2.2 and not d.mark then
      drop(m) rest(m,3)
      G.act(m,'laugh',2) kit.speak(m,'Tired feet? Come back! I wait!') G.sound('greek_laugh',m,.8,1.1,30)
      return true
    end
    d.t=d.t+(d.state=='beat' and dt or -dt)
    if d.state=='salute' then if d.t<=0 then round(m) end
    elseif d.state=='beat' then
      if d.t<2 then C.turn(m,h.x-m.x,h.y-m.y,1.8,dt) end
      local n=d.beat+1
      if J.beats[n] and d.t>=J.beats[n] then
        d.beat=n
        J.pulse.x,J.pulse.y,J.pulse.t,J.pulse.n=m.x,m.y,0,n
        G.sound('greek_drum',m,1.2,.9+n*.06,34) G.word(m,n==1 and 'One' or n==2 and 'Two' or 'Three','e8c890')
        G.shake=min(1,G.shake+.12)
      end
      if not d.mark and d.t>=J.HIT-J.LEAD then circle(m,J.LEAD) end
      if not d.turned and d.t>=2.4 then d.turned=true G.act(m,'spin',1.4,.4) G.voice(m,'blow',1,true) end
      if d.t>=J.TURN and not d.called then
        d.called=true
        J.pulse.x,J.pulse.y,J.pulse.t,J.pulse.n=m.x,m.y,0,4
        G.sound('greek_turn',m,1.2,1,34) G.shake=min(1,G.shake+.35)
      end
      if d.t>=J.TURN+.55 then
        d.mark,d.called=nil,nil
        -- Below half of his health, a second turn follows at once.
        if m.hp<m.max*.5 and not d.second then
          d.second=true d.t=J.HIT-J.LEAD-.02 d.beat=3 d.turned=nil
          m.pose=0 G.act(m,'tap',J.LEAD-.4) G.word(m,'Again!','ffb46a') G.sound('greek_drum',m,1.2,1.2,34)
        else d.state,d.t='open',J.OPEN m.pose=0 m.hold='open' G.word(m,'Open','ffda48') end
      end
    elseif d.state=='open' then
      if d.t<=0 then d.state,d.t='pause',.9+rnd()*.7 m.hold='guard' end
    else
      -- The pause. He guards himself, turns to the hero and pushes him away when he stands too close.
      C.turn(m,h.x-m.x,h.y-m.y,2.3,dt)
      m.hold='guard'
      local gap=sqrt(C.far(m,h))
      if gap>2.8 and hub(m)<5 then m.hold=nil kit.walk(m,h.x-m.x,h.y-m.y,m.def.speed,dt) end
      if hub(m)>=5 then C.walk(m,ring[1],ring[2],m.def.speed,dt) end
      if d.t<=0 then
        if gap<2.3 and rnd()<.4 and d.bashed~=d.round then d.bashed=d.round m.hold=nil G.startDeed(m,bash,h,gap) d.t=.3
        else round(m) end
      end
    end
    return true
  end
  -- The shield covers his front, but not in the second after the turn. His back is open when a hero is fast enough.
  local function harm(m,amount,source,o)
    local d=m.dance
    if not d then
      if source==G.hero and m.side=='still' then C.stop(o) end
      return 0
    end
    if not source or source==m then return m.hp-amount>m.max*.1 and amount or 0 end
    if d.state=='open' then amount=amount*2 if G.time>(m.wordAt or 0) then m.wordAt=G.time+.6 G.word(m,'Open x2','ffda48') end
    elseif d.state=='salute' then return C.stop(o)
    elseif not d.turned and C.front(m,source.x,source.y)>-.15 and not (o and o.magic) then
      if G.time>(m.clangT or 0) then
        m.clangT=G.time+.35
        G.word(m,'Shield','e0b45c') G.sound('greek_clang',m,1.1,.8)
        G.burst(m.x+m.fx*.7,m.y+m.fy*.7,m.z+26,6,255,220,140,2.2)
      end
      return C.stop(o)
    elseif o and o.magic then amount=amount*.5 end
    -- He knows when the dance is over.
    if m.hp-amount<=m.max*.1 then finish(m) C.stop(o) return 0 end
    return amount
  end
  local c=C.X.creatures.headless_giant
  c.update,c.harm=update,harm
  G.on('spawn',function(m) if m.mob=='headless_giant' and m.spawner then m.side,m.hold='still','guard' end end)
  G.on('update',function(dt) J.pulse.t=J.pulse.t+dt end)
  -- A stun or a wave of fear breaks off his dance, and then the drum starts again.
  G.on('update',function()
    local m=J.live
    if not m or m.dead or not m.dance then return end
    if (m.stun or 0)>0 and m.dance.state=='beat' then drop(m) m.dance.state,m.dance.t,m.dance.called='pause',.8,nil end
    m.fear=nil
  end)

  -- The hero asks for a dance.
  local ask={kind='greek',label='Ask for a dance'}
  function ask.run(f)
    local m=f.mob
    if not m or m.dance or m.over then return end
    if G.time<(m.againT or 0) and (m.againT-G.time)<=60 and C.flag 'danced' then C.say({name=m.name},{'Sit for a moment. My knees laugh louder than I do.'}) return end
    begin(m)
  end
  G.on('focus',function(h,offer)
    local m=J.live
    if h.shade or C.ride or not m or m.gone or m.dead or m.dance or m.over or not C.flag 'danced' then return end
    local d=sqrt(C.far(m,h))
    if d<2.6 then ask.mob,ask.x,ask.y=m,m.x,m.y offer(max(.1,d-1.2),m.x,m.y,ask) end
  end)
  C.acts.drum={r=2.6,wide=1,label='Hit the great drum',use=function()
    G.act(G.hero,'raise',.7,.35) G.sound('greek_drum',G.hero,1.4,.7,40) G.shake=min(1,G.shake+.4)
    J.pulse.x,J.pulse.y,J.pulse.t,J.pulse.n=ring[1],ring[2],0,4
    G.noise(ring[1],ring[2],22,'drum')
    local m=J.live
    if m and not m.gone and not m.dead and not m.dance and not m.over then kit.speak(m,C.flag 'danced' and 'Yes! Who dances?' or 'Come into the ring! I hear with my belly!') G.act(m,'laugh',2) end
  end}
end
function J.fresh() J.live=nil if J.pulse then J.pulse.t=9 end end
return J
