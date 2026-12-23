-- The life of the village: the talk, the works and the hours of the people, and what a guest, a friend and the kin may do.
local C=require 'more.reedfolk.core'
local goods=require 'more.reedfolk.goods'
local T=require 'more.reedfolk.trust'
local Q=require 'more.reedfolk.games'
local Mate=require 'more.reedfolk.mate'
local words=require 'more.reedfolk.words'
local Sky
local V={}
local floor,min,max,sqrt,sin,cos,pi=math.floor,math.min,math.max,math.sqrt,math.sin,math.cos,math.pi
local rnd=math.random
local G,World,X,face,speak,pick
C.village=V
function V.hour() return Sky.solar(G.clock) end
function V.asleep() local s=V.hour() return s>23 or s<5 end
function V.evening() local s=V.hour() return s>=19 and s<=22.5 end

-- Talk ------------------------------------------------------------------------------------------
-- A stranger gets no word while the spear stands. Later each person has a window with his topics and his work.
function C.talk(m,h)
  local s=T.state()
  if s=='angry' then return true end
  if s=='stranger' or s=='warn' then
    speak(m,'...') C.show(m,'look','raise',.8)
    if (m.reedtold or 0)<G.time then m.reedtold=G.time+8 G.say(m.name..pick(words.closed),C.PALE) end
    return true
  end
  local first=m.npc.name:match '^%S+'
  local hello=words.hello[first]
  local lv=T.level()
  if hello then
    local text=lv>=C.KIN and hello[C.KIN] or lv>=C.FRIEND and hello[C.FRIEND] or hello[C.STRANGER]
    C.show(m,lv>=C.FRIEND and 'greet' or 'look','raise',1.2)
    G.voice(m,'call',.5)
    G.open('reedtalk',{mob=m,first=first,hello=text})
    return true
  end
  return false
end
-- What this person can do for the hero. Each row has a text, a note, and fn. A row with why is closed.
function V.actions(m)
  local l,h,lv={},G.hero,T.level()
  local role=m.npc.role
  local function add(text,note,fn,why,icon) l[#l+1]={text=text,note=note,fn=not why and fn or nil,why=why,icon=icon} end
  local shop=X.shops[role]
  if shop then add('Trade','See what '..m.npc.name..' has.',function() G.open('shop',{mob=m,role=role}) end,lv<C.GUEST and 'Only for a Guest.' or nil,'i_gold') end
  if role=='ashkai_huntmaster' then
    local k,n=Q.hunt()
    if k then
      if n==5 then add('The hunt is done','Tell Tavren about it.',function() Q.claim(m) end)
      else add('Leave the hunt','The hunters go home. There is a new hunt tomorrow.',function() Q.endHunt('The hunters go home.') end) end
    else
      local w=Q.hunts[Q.today()]
      local why=lv<C.FRIEND and 'Only for a Friend.' or C.today 'hunted' and 'The next hunt is tomorrow.' or nil
      add('Join the hunt',w.name..'. Two hunters go with you.',function() C.say(m,w.say,{ask=function() Q.startHunt() end,yes='Hunt'}) end,why)
    end
  elseif role=='ashkai_keeper' then
    local best=C.flag 'best'
    add('Ride a race','Two laps around the eastern mire, against Sukka and Tem. '..(best and ('Your best time is %.1f seconds.'):format(best) or 'You can borrow a lizard.'),function() Q.startRace(m) end,lv<C.GUEST and 'Only for a Guest.' or G.night() and 'Nobody races at night.' or nil)
  elseif role=='ashkai_elder' and m.npc.name=='Maruk' and lv>=C.KIN and not C.flag 'kin' then
    add('Become kin','Maruk has something for you.',function() V.kin(m) end)
  elseif role=='ashkai_cook' then
    add('The pot',Q.pot()..' of '..Q.FULL..'. When it is full, the feast begins.',function() G.open('reedpot') end,lv<C.GUEST and 'Only for a Guest.' or nil)
  elseif role=='ashkai_child' then
    add('Give something sweet','Berries, honey cake or pie.',function() V.sweet(m) end,not V.treat() and 'You have nothing sweet.' or nil)
  end
  if role=='ashkai_huntmaster' and C.flag 'kin' then
    if Mate.state()==1 then add('Taru can rest','She waits at the fire.',function() Mate.wait() end) else add('Walk with Taru','She fights beside you.',function() Mate.join() G.say('Taru takes her spear.',C.GOLD) end) end
  end
  return l
end
local sweets={'berries','honey_cake','berry_pie'}
function V.treat() for _,id in ipairs(sweets) do if G.count(id)>0 then return id end end end
function V.sweet(m)
  local id=V.treat()
  if not id then return end
  G.take(id,1) C.show(m,'hop','cheer',1.2) speak(m,pick{'For me?','I share it. With me.','Again tomorrow?'}) G.sound('eat')
  T.gain('sweet',3,'The children tell everybody about you.',1)
end

-- The levels --------------------------------------------------------------------------------------
local names={croc='Still Water',frog='Loud Bank',poachers='Cut Net',race='First Dust',rope='Rope Hand',feast='Fourth Step',none='Late Heron'}
function V.nameFor()
  if (C.flag 'won' or 0)>=3 then return names.race end
  if C.flag 'unseated' then return names.rope end
  for _,k in ipairs(Q.order) do if C.flag('did_'..k) then return names[k] end end
  return C.flag 'feast' and names.feast or names.none
end
V.names={'Still Water','Loud Bank','Cut Net','First Dust','Rope Hand','Fourth Step','Late Heron'}
function V.name() local n=C.flag 'name' return n and V.names[n] end
function T.tell(n)
  if n==C.GUEST then
    G.open('say',{who='The Ashkai',text={'A hunter puts his spear into the ground beside you, and he leaves it there.','You are a guest of the Ashkai now. You can walk through the village with your weapon, and the people trade with you.','A guest can also race with the lizards, fill the pot and take paint from the bowls.'}})
  elseif n==C.FRIEND then
    G.open('say',{who='The Ashkai',text={'A child brings you a bowl. Nobody asked it to do that, and everybody looks at you.','You are a friend of the Ashkai now. You can sleep in the guest hut, join the daily hunt of Tavren, and dance at the feast.'}})
  elseif n==C.KIN and not C.flag 'kin' then
    G.open('say',{who='The Ashkai',text={'The drums stop when you come to the fire. Old Maruk stands up, and he does not do that often.','Talk to Maruk. He has something for you.'}})
  end
  G.sound('rank')
end
function V.kin(m)
  local h=G.hero
  local name=V.nameFor()
  C.say(m,{'We gave you a spear before your feet, and you stopped. Later you did not have to stop any more.','Dorro has carved this since the first day. He did not tell you, because he tells nobody.','The Ashkai have a second name. It is not for the market. Yours is '..name..'.','My granddaughter wants to see the other side of the arches. She says that you walk loudly enough to follow. Take Taru with you.'},{done=function()
    C.set('kin',true)
    for i,s in ipairs(V.names) do if s==name then C.set('name',i) end end
    C.hand(G.item('kin_mask'),'You get the Mask of the Kin. Your name among the Ashkai is '..name..'.')
    h.fame=h.fame+40 G.sound('triumph') h.cheer=true
    for i=1,#G.mobs do local q=G.mobs[i] if C.ashkai(q) and not q.dead and C.far(q,h)<150 then C.show(q,'cheer','raise',2) end end
    Mate.join()
  end})
end

-- Use of the things ----------------------------------------------------------------------------------
local function drums()
  local h=G.hero
  if T.state()=='stranger' or T.state()=='warn' then G.say('The hands of a stranger do not belong on this drum.',C.PALE) return end
  if (V.drumT or 0)>G.time then return end
  V.drumT=G.time+1
  V.tapN=(V.tapT or 0)>G.time and (V.tapN or 0)+1 or 1 V.tapT=G.time+3
  G.act(h,'raise',.5) G.sound('reed_beat',h,1,.9+(V.tapN%4)*.08)
  local n=0
  for i=1,#G.mobs do
    local m=G.mobs[i]
    if m.npc and C.ashkai(m) and not m.dead and not m.reedway and not m.reedseat and C.far(m,h)<90 then n=n+1 face(m,h.x,h.y) C.show(m,({'dance1','dance2','dance3','cheer'})[(V.tapN+n)%4+1],'raise',1.1) m.reedidle=2 end
  end
  if V.tapN==4 then T.gain('drum',2,'You play the drum, and people move their feet.',1) end
end
function V.sleepOk(f)
  local b=C.P.beds
  if f.tx<b[1] or f.tx>b[3] or f.ty<b[2] or f.ty>b[4] then return nil end
  return T.level()>=C.FRIEND
end

-- The works of the people -------------------------------------------------------------------------------
local works={ashkai_elder={'look','point','sit'},ashkai_singer={'sing','drum','sing'},ashkai_carver={'carve','carve','look'},ashkai_cook={'give','look','carve'},ashkai_keeper={'point','look','greet'},ashkai_huntmaster={'point','look','shift'},ashkai_boats={'carve','carve','shift'},ashkai_child={'hop','laugh','dance1','throw','look','hide'}}
local fromStranger={'look','shift'}
local ringT,greetT=0,0
local ring={}
local function evening()
  -- Each evening a small group dances at the fire, also without a feast.
  local f=C.P.fire
  for i=#ring,1,-1 do local m=ring[i] if m.dead or m.gone then table.remove(ring,i) end end
  local on=V.evening() and not Q.feast and T.anger<=G.time
  if on and #ring==0 and C.far(G.hero,{x=f[1],y=f[2]})<900 then
    local n=0
    for i=1,#G.mobs do
      local m=G.mobs[i]
      if m.npc and C.ashkai(m) and not m.dead and not m.reedseat and (m.npc.role=='ashkai_child' or m.npc.role=='ashkai_huntmaster' or m.npc.role=='ashkai_keeper' or m.npc.role=='ashkai_boats') then
        n=n+1
        local a=n*2*pi/6
        local x,y=G.place(f[1]+cos(a)*2.4,f[2]+sin(a)*2.4)
        m.reedseat='ring' ring[#ring+1]=m C.go(m,x,y)
      end
    end
  elseif not on and #ring>0 then
    for _,m in ipairs(ring) do if m.reedseat=='ring' then m.reedseat=nil C.go(m,m.npc.x,m.npc.y) end end
    ring={}
  end
end
local beat,step=0,1
local function dance(dt)
  if #ring==0 or Q.feast then return end
  beat=beat+dt
  if beat<1.2 then return end
  beat=0 step=step%4+1
  local f=C.P.fire
  local near=C.far(G.hero,{x=f[1],y=f[2]})<400
  if near then G.sound('reed_beat',{x=C.P.drums[1],y=C.P.drums[2]},.7,step==1 and 1.1 or 1) end
  for _,m in ipairs(ring) do
    if not m.reedway and not m.target and (m.ai or 0)<4 then
      local a=math.atan2(m.y-f[2],m.x-f[1])
      m.fx,m.fy=-cos(a),-sin(a)
      C.show(m,({'dance1','dance2','dance3','cheer'})[step],'raise',1.2)
    end
  end
end
local function sleepers()
  -- At night the people sit still, and the children sleep in the hut of the elders.
  local late=V.asleep()
  for i=1,#G.mobs do
    local m=G.mobs[i]
    if m.npc and C.ashkai(m) and not m.dead and not m.target and not m.reedseat and not m.reedway then
      if late and not m.reedrest then
        m.reedrest=true
        m.hold='sit' m.pose,m.poseId=0,nil
      elseif not late and m.reedrest then m.reedrest=nil if m.npc.name~='Maruk' then m.hold=nil end end
      if m.npc.name=='Maruk' then m.hold='sit' end
      if m.reedrest and rnd()<.12 then G.float(m,'z','c8d0e0') end
    end
  end
end
local function life(dt)
  local h=G.hero
  local s=T.state()
  for i=1,#G.mobs do
    local m=G.mobs[i]
    if m.npc and C.ashkai(m) and not m.dead then
      if m.reedseat or m.reedway then m.reedidle=1
      else
        m.reedidle=(m.reedidle or rnd()*4)-dt
        if m.reedidle<=0 and (m.pose or 0)<=0 and not m.wx and not m.reedrest and not m.target then
          m.reedidle=3+rnd()*5
          local role=m.npc.role
          local d=C.far(m,h)
          if (s=='stranger' or s=='warn' or s=='angry') and d<64 and not h.shade then
            face(m,h.x,h.y)
            if role=='ashkai_child' then C.show(m,'hide','look',2.4) elseif rnd()<.5 then C.show(m,pick(fromStranger),'look',2) end
          else
            if role=='ashkai_elder' and m.npc.name=='Oreth' then face(m,C.P.wall[1],C.P.wall[2]-2)
            elseif role=='ashkai_cook' then face(m,C.P.pot[1]+.5,C.P.pot[2]+.5) elseif role=='ashkai_keeper' then face(m,C.P.pen[1],C.P.pen[2]) end
            C.show(m,pick(works[role] or fromStranger),'look',role=='ashkai_carver' and 3 or 2)
            if role=='ashkai_carver' or role=='ashkai_boats' then if d<100 then G.sound('reed_carve',m,.6) end end
            if d<36 and rnd()<.16 and G.quiet>3 then speak(m,pick(words.barks)) end
          end
        end
      end
    end
  end
end
-- Whoever comes home hears it. One person and one warrior greet, and not more than one time in three minutes.
local inside=false
local function meet()
  local h=G.hero
  local now=C.near(h,-4) and not h.shade
  if now and not inside and T.friend() and T.anger<=G.time and greetT<G.time then
    greetT=G.time+180
    local best,to=300
    for i=1,#G.mobs do local m=G.mobs[i] if C.ashkai(m) and not m.dead and not m.follow and not m.reedrest and m.side=='ally' then local d=C.far(m,h) if d<best then best,to=d,m end end end
    if to then
      face(to,h.x,h.y) C.show(to,'greet','raise',1.6)
      local lv=T.level()
      speak(to,lv>=C.KIN and V.name() and V.name()..'. '..pick(words.meet[lv]) or pick(words.meet[lv])) G.voice(to,'call',.6)
    end
  end
  inside=now
end
-- The sounds of the mire: insects at night above the murk, and in the evening a drum that a walker hears before he sees the isle.
local nightT,farT=0,0
local from={x=0,y=0}
local function mire(dt)
  local h=G.hero
  nightT,farT=nightT-dt,farT-dt
  if nightT<=0 then
    nightT=2.4+rnd()*3
    local a=rnd()*2*pi
    from.x,from.y=h.x+cos(a)*4,h.y+sin(a)*4
    if G.night() and World.terrain[World.at(from.x,from.y)]==C.D.t.murk then G.sound('reed_night',from,.7,.9+rnd()*.2) end
  end
  if farT<=0 then
    farT=1.2
    if V.evening() and T.anger<=G.time and C.near(h,40) and not C.near(h,18) then
      -- The sound comes from a point 9 tiles away in the direction of the drums, because the real drums are too far.
      local dx,dy=C.P.drums[1]-h.x,C.P.drums[2]-h.y
      local l=sqrt(dx*dx+dy*dy)
      from.x,from.y=h.x+dx/l*9,h.y+dy/l*9
      G.sound('reed_beat',from,.4*(1-(l-18)/60),.9)
    end
  end
end
function V.game(g,kit)
  G,World,X,face,speak,pick=g,C.World,C.X,kit.face,kit.speak,kit.pick
  Sky=require 'sky'
  local slow=0
  G.on('update',function(dt)
    C.lead(dt)
    local h=G.hero
    if h.y>=C.LAND then inside=false return end
    mire(dt)
    if not C.near(h,18) then inside=false return end
    life(dt) dance(dt)
    slow=slow-dt
    if slow<=0 then slow=.7 evening() sleepers() meet() end
  end)
  C.useThing('reed_drum',drums,'Beat the drum')
  C.useThing('reed_paint',function() if T.friend() then G.open('reedpaint') else G.say('The bowls belong to the Ashkai. A guest may ask.',C.PALE) end end,'Look at the paint')
  local wall=C.offer('Look at the story wall',function() G.open('reedwall') end)
  C.offers[#C.offers+1]=function(h,offer)
    local w=C.P.wall
    local dx,dy=math.abs(h.x-w[1]),h.y-w[2]
    if dx<2.6 and dy>-1.4 and dy<1.6 and not h.mount then wall.x,wall.y=w[1],w[2] offer(.5+math.abs(dy)*.3,w[1],w[2],wall) end
  end
  C.onFresh[#C.onFresh+1]=function() ring,beat,step,slow,greetT,inside={},0,1,0,0,false V.drumT,V.tapT,V.tapN=0,0,0 end
end
function V.deeds(M,kit)
  for id,u in pairs(C.uses) do M.do_[id]=function(f) u[1](f) end kit.labels[id]=u[2] end
  local bed=M.do_.bed
  M.do_.bed=function(f)
    if f.tx and V.sleepOk(f)==false then
      G.say(T.friend() and 'The guest hut opens for a friend of the Ashkai.' or 'Somebody else sleeps here. You are a stranger.',C.PALE) G.sound('deny')
      return
    end
    return bed(f)
  end
  -- Friends pay less, but never less than the trader gives for the same thing.
  local price=M.price
  function M.price(it,selling,...)
    local v=price(it,selling,...)
    if C.dealer then local lv=T.level() local k=lv>=C.KIN and .78 or lv>=C.FRIEND and .9 or 1 if not selling then return max(1,math.ceil(v*k),price(it,true,...)) end end
    return v
  end
  -- The people of Reedholm hear what the Ashkai say about the hero.
  local town
  for i,t in ipairs(World.places.towns) do if t.name=='Reedholm' then town=i end end
  local talk=M.do_.talk
  M.do_.talk=function(f)
    local m,h=f.mob,G.hero
    if m.npc and m.npc.town==town and not h.shade and m.reedtold~=C.day() then
      m.reedtold=C.day()
      local n=T.rep()
      if n<=-20 or n>=20 or rnd()<.25 then talk(f) speak(m,pick(n<=-20 and words.reedholm.low or n>=20 and words.reedholm.good or words.reedholm.none)) return end
    end
    return talk(f)
  end
end
return V
