-- The centaurs of the steppe.
--   Charge   A hoof scrapes the ground three times, then the centaur runs along a straight line. It cannot turn. A wall stuns it.
--   Guard    A lancer and the chief hold up a shield or a trunk, so a blow from the front does less. After a charge the guard is down.
--   Wine     An open jar of strong wine pulls each one of them. Then they hit harder, they guard nothing, and their charges go astray.
--   Camp     Who strikes nobody is a guest. A second blow against a host starts a feud for one day, and each spear turns on the hero.
-- The outriders far from the camp look for a fight. A guest of the herd has nothing to fear from them.
return function(A,G,kit)
  local X,World,D,P=require 'data',require 'world',require 'defs',require 'places'
  local motion=require 'motion'
  local floor,min,max,abs,sqrt,sin,cos,atan2,pi=math.floor,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.atan2,math.pi
  local rnd=math.random
  local C,LAND=X.creatures,D.LAND
  local dist,walk,face,speak,pick,bolt=kit.dist,kit.walk,kit.face,kit.speak,kit.pick,kit.bolt
  local GOLD,GOOD,BAD,WARM='ffda48','9ae05a','ff6a7a','f0c878'
  local words=A.words.herd
  local H={drunk=22,dry=40}     -- Seconds of the wine in the head, and seconds until the next jar.
  A.herd=H
  local place=P.plains or {}
  local camp=place.camp or {x=663,y=150}
  local kin={centaur_spear=true,centaur_bow=true,centaur_mare=true,centaur_foal=true,centaur_chief=true}
  H.kin=kin
  local function flags() return G.hero.flags end
  local function day() return floor(G.clock/G.DAY) end
  -- Say a rule one time for each hero.
  local function teach(id,text,c) local f=flags() if not f['plains_t_'..id] then f['plains_t_'..id]=true G.say(text,c or WARM) return true end end
  A.teach=teach
  -- Give an item. It lies at the feet of the hero when his pack is full.
  function A.gift(it)
    local h=G.hero
    if G.add(it) then require('deeds').got(it) G.say('You get '..G.itemName(it)..'.',GOLD) return end
    G.say('Your pack is full. It lies at your feet.',BAD)
    G.bodies[#G.bodies+1]={body=true,x=h.x+h.fx*.4,y=h.y+h.fy*.4,z=h.z,icon=X.items[it.id].icon,t=900,age=0,name=G.itemName(it),items={it},tall=-10,lift=0,small=true,raised=true,prize='plains'}
  end
  local gift=A.gift

  -- The favour ------------------------------------------------------------------------------------------
  G.reps.herd={name='the herd',lo=-40,hi=150,levels={{-40,'Stranger'},{10,'Guest'},{40,'Friend'},{90,'Herdmate'}},colour='f0c878'}
  H.STRANGER,H.GUEST,H.FRIEND,H.KIN=1,2,3,4
  function H.level() return (G.repLevel 'herd') end
  function H.feud() local t=flags().plains_feud return t and t>G.clock end

  -- Who is here -------------------------------------------------------------------------------------------
  G.gates.plains_camp=function() return true end
  G.gates.plains_out=function() return true end
  -- Pim is in the camp until the hero has met the herd. Then he runs away, and he stays at home when the hero has brought him back.
  G.gates.plains_pim=function() local f=flags() return not f.plains_met or f.plains_foal and true or false end
  G.gates.plains_lost=function() local f=flags() return f.plains_met and not f.plains_foal and true or false end
  local names={centaur_spear={'Bramm of the South Side','Tolva Threescrapes','Garrick Dustmane'},centaur_bow={'Dorrec Halfmoon'}}
  local function side(m)
    if m.side=='ally' or m.leaves then return m.side end
    if m.mob=='centaur_foal' then return 'calm' end
    if not (m.out or m.camp) then return m.side end
    if H.feud() or m.duel then return 'foe' end
    return m.out and H.level()<H.GUEST and 'foe' or 'calm'
  end
  G.on('spawn',function(m)
    if not kin[m.mob] or m.npc or m.pet then return end
    m.herd=true
    local on=m.spawner and m.spawner.on
    m.out,m.camp=on=='plains_out',on=='plains_camp' or on=='plains_pim'
    m.lost=on=='plains_lost'
    if m.camp and names[m.mob] then
      local n=1
      for _,q in ipairs(G.mobs) do if q~=m and q.camp and q.mob==m.mob and not q.dead then n=n+1 end end
      m.name=names[m.mob][n] or m.name
      m.trader=m.mob=='centaur_bow'
    end
    m.side=side(m)
  end)
  -- The feud ----------------------------------------------------------------------------------------------
  function H.war(m)
    local f=flags()
    if not H.feud() then
      f.plains_feud=G.clock+G.DAY
      H.race=nil
      G.addRep('herd',-15,'You strike a host. The feud lasts for one day.')
      speak(m,pick(words.feud)) G.sound('plains_horn',m)
    end
    for _,q in ipairs(G.mobs) do
      if q.herd and (q.camp or q.out) and not q.dead and q.mob~='centaur_foal' and dist(q,m)<26 then q.side,q.target,q.alert,q.duel='foe',G.hero,20,nil q.wx=nil end
    end
  end
  -- The first blow against a host can be a mistake. A second one in 20 seconds is none.
  local warned=-99
  function H.offend(m)
    if G.time-warned<20 and G.time-warned>.35 then warned=-99 H.war(m) return true end
    if G.time-warned>=20 then
      warned=G.time
      if m.mob=='centaur_foal' then m.scareT=2 G.word(m,'!',BAD) end
      face(m,G.hero.x,G.hero.y) speak(m,pick(words.warn))
      G.say('You are a guest here. Another blow starts a feud with the herd.',BAD) G.sound('deny')
    end
    return false
  end

  -- The guard -----------------------------------------------------------------------------------------------
  local shielded={centaur_spear=.45,centaur_chief=.6}
  local function harm(m,amount,source,o)
    local h=G.hero
    local ours=source and (source==h or source.pet or source.follow and source.side=='ally')
    if ours and m.herd and (m.camp or m.out or m.lost) and side(m)=='calm' then
      if not H.offend(m) or m.mob=='centaur_foal' then return 0 end
    end
    if m.mob=='centaur_foal' then return 0 end
    if m.drunk then o.tone='ffe08a' amount=amount*1.6
    elseif shielded[m.mob] and source and not o.soft and not o.magic and not m.deed and (m.stun or 0)<=0 and not m.wind then
      local dx,dy=source.x-m.x,source.y-m.y
      local d=max(.01,sqrt(dx*dx+dy*dy))
      if (dx*m.fx+dy*m.fy)/d>.45 then
        amount=amount*shielded[m.mob]
        if (m.guardT or 0)<G.time then m.guardT=G.time+.8 G.word(m,'Guard','b8d0f0') G.sound('block',m,.7) end
        if source==h then teach('guard','A centaur guards its front. Strike from the side, after its charge, or bring strong wine.') end
      end
    end
    -- Nobody dies in a run of honour.
    if m.duel then amount=min(amount,max(0,m.hp-m.max*.2)) end
    return amount
  end
  for id in pairs(kin) do C[id].harm=harm end

  -- The charge ------------------------------------------------------------------------------------------------
  local dust={up=30,life=.6,fall=40}
  local beats={.2,.44,.68}
  function H.scrape(m,_,_,row)
    local deed=m.deed
    m.scrapes=0
    if not m.look or type(m.look)~='table' or not m.look.acts or m.look.acts.scrape then G.act(m,'scrape',deed.t) end
    -- A drunk centaur sees two heroes, and it runs between them.
    if m.drunk then
      local t=deed.target
      local a=atan2(t.y-m.y,t.x-m.x)+(rnd(0,1)*2-1)*(.3+rnd()*.35)
      local d=max(3,dist(m,t))
      deed.target={x=m.x+cos(a)*d,y=m.y+sin(a)*d,z=t.z,astray=true}
    end
  end
  -- Two centaurs charge at the same time, and not more, unless their chief calls for the line.
  function H.may(m,_,_,row)
    if (H.lineT or 0)>G.time then return true end
    local n=0
    for i=1,#G.mobs do local q=G.mobs[i] local e=q.deed if q~=m and e and q.herd and e.row.id=='charge' and not e.done then n=n+1 end end
    return n<2
  end
  function H.lineUp(m)
    H.lineT=G.time+5
    for _,q in ipairs(G.mobs) do
      if q~=m and q.herd and q.side==m.side and not q.dead and not q.deed and not q.drunk and q.target and q.mob~='centaur_foal' then
        local d=dist(q,q.target)
        if d>2.4 and d<12 and q.def.deeds then q.turns={q.def.deeds[1]} end
      end
    end
  end
  local function stepCharge(m)
    local deed=m.deed
    if deed.running or deed.done then
      if m.poseId=='scrape' or deed.running and m.poseId~='charge' then
        local row=deed.row
        local left=max(.1,(row.r-(deed.far or 0))/row.charge)
        G.act(m,'charge',left+deed.rest,left)
      end
      return
    end
    local u=1-deed.t/deed.time
    local k=(m.scrapes or 0)+1
    if beats[k] and u>=beats[k] then
      m.scrapes=k
      G.sound('plains_scrape',m,1,.92+k*.06,16)
      G.burst(m.x+m.fx*.55-m.fy*.15,m.y+m.fy*.55+m.fx*.15,m.z+2,7+k*2,196,170,128,1.3,dust)
      if k==3 and deed.target==G.hero then teach('scrape','Three scrapes, and it charges. It cannot turn. Step aside.') end
    end
  end

  -- Strong wine ------------------------------------------------------------------------------------------------
  -- Two packs put jars on the ground. The first jar that the herd reaches becomes the cask, and all of them drink from it.
  local SMELL,SIP=15,1.9
  local function jar(m)
    local L=package.loaded['more.elves']
    local j=L and L.foes and L.foes.jar
    if j and dist(m,j)<SMELL and World.together(m.x,m.y,j.x,j.y) then return j,L.foes end
    local K=package.loaded['more.greek.core']
    if type(K)=='table' and type(K.jars)=='table' then for _,q in ipairs(K.jars) do if not q.empty and dist(m,q)<SMELL and World.together(m.x,m.y,q.x,q.y) then return q end end end
  end
  local function dizzy(m)
    m.drunk=H.drunk*(.85+rnd()*.3)
    m.hold='sway'
    if m.mob~='centaur_foal' then
      local c=m.def
      m.plain=m.plain or c
      m.def=setmetatable({lo=c.lo*1.4,hi=c.hi*1.4,ar=0},{__index=c})
    end
    G.word(m,'Strong wine','ffda48')
    teach('wine','The herd drinks. It hits harder now, but it guards nothing and charges past you.',GOLD)
  end
  function H.sober(m)
    m.drunk,m.sated=nil,G.time+H.dry
    if m.plain then m.def,m.plain=m.plain,nil end
    if m.hold=='sway' then m.hold=nil end
  end
  local function thirst(m,dt)
    if m.sip then
      m.sip=m.sip-dt
      if m.sip<=0 then m.sip=nil dizzy(m) end
      return true
    end
    if m.drunk then
      if m.drunk<=0 then H.sober(m) G.act(m,'shake',.9) G.word(m,'My head','c8d8ff') return false end
      if rnd()<dt*.35 then G.word(m,pick{'Hic','Ha!','La la'},'ffe08a') end
      return false
    end
    if m.mob=='centaur_foal' or (m.sated or 0)>G.time or m.yield then return false end
    local K=H.cask
    if K and dist(m,K)>SMELL then K=nil end
    local j,own
    if not K then j,own=jar(m) end
    local q=K or j
    if not q then m.smells=nil return false end
    m.wind,m.target,m.wx,m.volley=nil,nil,nil,nil
    -- Each one has a place of its own around the jar.
    local id=q.of or q
    if m.seatOf~=id then H.seats=(H.seats or 0)+1 m.seatOf,m.seat,m.nearT,m.dryT=id,H.seats*2.4,0,0 end
    local x,y,near=q.x+cos(m.seat)*1.3,q.y+sin(m.seat)*1.3,dist(m,q)
    if near<2.4 then m.nearT=m.nearT+dt end
    -- When the others stand in its way, it drinks over a shoulder.
    if (m.x-x)^2+(m.y-y)^2>.16 and m.nearT<1.2 then
      if not m.smells then m.smells=true G.word(m,'Wine!','ffda48') if (H.smellT or 0)<G.time then H.smellT=G.time+3 G.voice(m,'call',1,true) end end
      if not walk(m,x-m.x,y-m.y,m.def.speed,dt) and not walk(m,q.x-m.x,q.y-m.y,m.def.speed,dt) then
        m.dryT=m.dryT+dt
        if m.dryT>2.5 then m.seatOf,m.sated,m.smells=nil,G.time+8,nil return false end
      end
      return true
    end
    m.smells=nil
    if j then
      -- One jar is enough for all who are close.
      H.cask={x=j.x,y=j.y,z=j.z or World.z(j.x,j.y),t=9,of=j}
      if own then own.jar=nil else j.empty=true end
      if m.camp and not H.feud() then H.feast(m) end
      H.calmWine=H.feud() and G.hero.kills or nil
    end
    face(m,q.x,q.y)
    G.act(m,'drink',SIP) m.sip=SIP
    G.sound('drink',m,.8)
    return true
  end
  -- Wine in the camp of friends is a feast.
  function H.feast(m)
    local f=flags()
    if f.plains_feast==day() then G.say('The herd sings the same song again. It has no second verse.',WARM) return end
    f.plains_feast=day()
    G.addRep('herd',f.plains_wine and 4 or 8,'The herd drinks to you.')
    f.plains_wine=true
    G.hero.fame=G.hero.fame+3
    speak(m,pick(words.chief.thanks))
  end

  -- An archer in a gallop ------------------------------------------------------------------------------------------
  -- It runs around its foe and shoots from the run for GALLOP seconds. Then it stands for REST seconds, and a blade reaches it.
  local GALLOP,REST,ROUND=6.5,3.2,6
  local function gallop(m,t,dt)
    m.round=m.round or rnd(0,1)*2-1
    m.runT=(m.runT or rnd()*2)-dt
    if m.runT<=-REST then m.runT=GALLOP*(.8+rnd()*.4) end
    if m.runT<=0 then
      if not m.tired then m.tired=true G.act(m,'shift',.9) end
      return false
    end
    m.tired=nil
    local c=m.def
    local d=dist(m,t)
    if m.wind then
      m.wind=m.wind-dt
      walk(m,(t.x-m.x)*.35-(t.y-m.y)*m.round,(t.y-m.y)*.35+(t.x-m.x)*m.round,c.speed*.62,dt)
      face(m,t.x,t.y)
      if m.wind<=0 then
        m.wind,m.after,m.cool=nil,motion.recovery,c.time*.9
        if not t.dead and World.sight(m.x,m.y,t.x,t.y) then
          local s=bolt(m,'arrow',t,m.side=='ally',c.lo+rnd()*(c.hi-c.lo),{})
          s.sprite,s.speed='arrow',11
          G.sound('shoot',m)
        end
      end
      return true
    end
    m.after=max(0,(m.after or 0)-dt)
    if (m.pose or 0)>0 and not m.poseMove then return false end
    if m.cool<=0 and d<9 and d>2.6 and World.sight(m.x,m.y,t.x,t.y) then
      if G.wantDeed(m,t,d,dt) then return true end
      face(m,t.x,t.y) m.wind=c.time*motion.wind
      return true
    end
    local a=atan2(m.y-t.y,m.x-t.x)+m.round*.55
    if not walk(m,t.x+cos(a)*ROUND-m.x,t.y+sin(a)*ROUND-m.y,c.speed,dt) then
      m.round=-m.round
      m.stuckT=(m.stuckT or 0)+dt
      if m.stuckT>1 then m.stuckT,m.runT=0,0 end
    end
    return true
  end

  -- The race ------------------------------------------------------------------------------------------------------
  -- Four posts, and back to the fire. The mare looks at the legs of her guest, so her pace depends on his steed.
  local posts=place.posts or {}
  local colours={'red','white','blue','yellow'}
  local function goal(k) return posts[k] or camp end
  -- With this pace, a guest wins who starts within half a second and knows the way. Who starts one second late and rests at each post loses.
  function H.pace()
    local h=G.hero
    local ride=h.mount and X.mounts[h.mount]
    return 4.7*(ride and ride.speed*.78 or .845)
  end
  function H.mark() return H.race and H.race.count<=0 and goal(H.race.k) or nil end
  local function endRace(text,c) H.race=nil if text then G.say(text,c or WARM) end end
  function H.startRace(m)
    flags().plains_race=day()
    H.race={k=1,mk=1,t=0,count=3.6,said=0,mare=m,way=nil}
    m.wx=nil
    G.say('The red post is first. The map shows the way.',WARM)
  end
  local function prize(m)
    local f=flags()
    G.sound('triumph') G.hero.cheer=true
    G.addRep('herd',f.plains_won and 4 or 12,'You beat Swift Ylva around four posts.')
    speak(m,words.mare.won[1])
    if not f.plains_won then
      f.plains_won=true G.hero.fame=G.hero.fame+20
      G.open('say',{who=m.name,text={words.mare.won[1],words.mare.won[2],words.mare.prize[1]},done=function() gift(G.item('herd_bow')) end})
    else G.hero.gold=G.hero.gold+60 G.say('Ylva pays 60 gold. She does not count it.',GOLD) G.sound('coin') end
  end
  local function runRace(dt)
    local r=H.race
    if not r then return end
    local h,m=G.hero,r.mare
    if m.dead or m.gone or H.feud() then endRace() return end
    if h.wings then endRace('No wings, said Ylva. She laughs, and the race is over.',BAD) return end
    if h.shade or dist(h,camp)>60 then endRace('The race is over. Ylva waits for nobody.',BAD) return end
    if r.count>0 then
      r.count=r.count-dt
      local n=min(3,3-floor(r.count/1.2+1e-6))
      if n>r.said and n>0 then r.said=n speak(m,words.start[n]) G.sound(n==3 and 'plains_horn' or 'move',m) end
      if r.count>0 then
        -- Both start from the same line.
        if r.count<2 and dist(h,camp)>6 then r.count=2 end
        return
      end
    end
    r.t=r.t+dt
    if r.t>150 then endRace('Ylva is home, and her tail is combed. The race is over.',BAD) return end
    local q=goal(r.k)
    if (h.x-q.x)^2+(h.y-q.y)^2<(r.k>#posts and 9 or 4.8) then
      if r.k>#posts then endRace() prize(m) return end
      G.sound('plains_post',q) G.burst(q.x,q.y,World.z(q.x,q.y)+26,14,255,214,120,1.6)
      r.k=r.k+1
      G.say(r.k>#posts and 'All four posts. Back to the fire!' or 'Next is the '..colours[r.k]..' post.',GOOD)
    end
  end
  -- The way of the mare. The search runs one time for each part of the race.
  local function runMare(m,r,dt)
    if r.count>0 then face(m,goal(1).x,goal(1).y) if (m.pose or 0)<=0 and r.count<1.6 and not r.rears then r.rears=true G.act(m,'rear',1.3) end return end
    local q=goal(r.mk)
    if not r.way then r.way,r.at=require('more.elves').way(m.x,m.y,q.x,q.y) or {{q.x,q.y}},1 end
    -- She does not lose by a mile, and she does not win by one.
    local h=G.hero
    local mine,his=r.mk*30-dist(m,q),r.k*30-dist(h,goal(r.k))
    local v=H.pace()*(his>mine+7 and 1.13 or mine>his+9 and .84 or 1)
    local w=r.way[r.at]
    -- She takes the straight line to a later point when it is open.
    for k=min(#r.way,r.at+7),r.at+1,-1 do local e=r.way[k] if World.way(m.x,m.y,e[1],e[2],m.r) then r.at,w=k,e break end end
    local dx,dy=w[1]-m.x,w[2]-m.y
    if dx*dx+dy*dy<.5 then r.at=r.at+1 end
    if not walk(m,dx,dy,v,dt) then r.stuck=(r.stuck or 0)+dt if r.stuck>.6 then r.stuck=0 r.at=r.at+1 end end
    if r.at>#r.way or dist(m,q)<2 then
      r.way,r.mk=nil,r.mk+1
      if r.mk>#posts+1 then
        endRace()
        G.addRep('herd',1,'Ylva is first at the fire. She waits, and she smiles.') speak(m,pick(words.mare.lost)) G.act(m,'cheer',1.4)
      elseif r.mk==r.k+1 then G.say('Ylva passes the '..colours[r.mk-1]..' post before you.',BAD) end
    end
  end

  -- The run of honour against the chief ----------------------------------------------------------------------------------
  local function calm(m)
    G.stopDeed(m)
    m.duel,m.target,m.angry,m.angryT,m.alert,m.wind,m.turns,m.hunt,m.met=nil,nil,nil,nil,nil,nil,nil,nil,nil
    m.side,m.phase,m.stun,m.poison,m.bleed='calm',1,0,nil,nil
    if m.drunk then H.sober(m) end
  end
  function H.startDuel(m)
    flags().plains_duel=day()
    m.duel,m.side,m.target,m.alert,m.met=true,'foe',G.hero,10,true
    G.act(m,'roar',1.1) G.sound('plains_horn',m)
    G.say('Horrun runs against you. The run ends when one of you has enough.',WARM)
  end
  local function runDuel(m)
    local h=G.hero
    if m.hp<=m.max*.24 then
      calm(m) m.hp=m.max G.act(m,'greet',1.6)
      local f=flags()
      G.sound('triumph') h.cheer=true
      G.addRep('herd',f.plains_beat and 4 or 14,'Horrun has enough. The herd shouts your name.')
      if not f.plains_beat then
        f.plains_beat=true h.fame=h.fame+45 h.gold=h.gold+220
        G.open('say',{who=m.name,text=words.chief.won,done=function() G.say('The herd bets on you now. Your part is 220 gold.',GOLD) gift(G.prize(5,2)) end})
      else speak(m,words.chief.won[1]) h.gold=h.gold+70 G.say('Your part of the bets is 70 gold.',GOLD) end
    elseif h.shade or h.hp<h.max*.28 or h.wings or dist(h,m)>24 then
      calm(m) m.hp=m.max
      if not h.shade then speak(m,words.chief.lost[1]) if h.hp<h.max*.5 then G.heal(h.max*.35) end G.say('Horrun stops. He gives you water and a hand.',WARM) end
    end
  end

  -- Nobody dies in a run of honour, and this rule protects the hero too.
  local die=G.die
  function G.die(source,...)
    if source and source.duel then G.hero.hp=1 return end
    return die(source,...)
  end

  -- The lost foal ----------------------------------------------------------------------------------------------------------
  local function follow(m,dt)
    local h=G.hero
    local d=dist(m,h)
    m.hx,m.hy=m.x,m.y
    if not m.led then
      if d<7 and not m.said then m.said=true speak(m,pick(words.lost)) end
      return false
    end
    if (m.scareT or 0)>0 then m.scareT=m.scareT-dt return true end
    -- The hyenas want him, and he stops when one is close.
    for _,q in ipairs(G.mobs) do
      if (q.mob=='hyena' or q.mob=='hyena_matron') and not q.dead and (q.fear or 0)<=0 and dist(q,m)<3.4 then
        if not m.scared then m.scared=true speak(m,'They are not laughing now.') G.say('Pim does not walk while a hyena is close.',BAD) end
        if (m.pose or 0)<=0 then G.act(m,'shake',.8) end
        face(m,q.x,q.y)
        return true
      end
    end
    m.scared=nil
    if dist(m,camp)<8 then
      local f=flags()
      if not f.plains_foal then
        f.plains_foal=true
        m.led,m.lost,m.camp=nil,nil,true
        h.fame=h.fame+15
        G.addRep('herd',16,'Pim is home. The herd counts him two times.')
        G.act(m,'cheer',1.4) G.sound('triumph')
        G.open('say',{who='Horrun Longmane',text=words.home,done=function() gift(G.item('mirror_shield')) end})
      end
      return false
    end
    if d>22 then m.led=nil G.say('Pim lost you. He looks for a new smell.',BAD) return true end
    if d>1.9 then walk(m,h.x-m.x,h.y-m.y,max(4.6,d>4 and 8 or 0),dt) end
    return true
  end

  local lastX,lastY=-99,-99  -- The place of the hero one frame ago.
  -- Each frame of a centaur -----------------------------------------------------------------------------------------------------
  local moods={'look','shake','shift','scrape','drink','cheer'}
  local function update(m,dt)
    if not m.herd then return false end
    local want=side(m)
    if want~=m.side and not m.leaves then
      m.side=want
      if want=='calm' then m.target,m.angry,m.angryT,m.wind=nil,nil,nil,nil end
    end
    -- A host is no boss. The bar of the chief comes with the fight.
    m.boss=m.side~='calm' and not m.pet and m.def.boss or nil
    if m.duel then runDuel(m) if not m.duel then return true end end
    if m.call then
      m.call=m.call-dt
      if m.call<=0 then m.call=nil m.leaves=true G.word(m,'Run well!','f0c878') return true end
    end
    if thirst(m,dt) then return true end
    if m.mob=='centaur_foal' then if m.lost and follow(m,dt) then return true end end
    local r=H.race
    if r and r.mare==m then runMare(m,r,dt) return true end
    local t=m.target
    if m.side=='calm' then
      if m.mob~='centaur_foal' and (m.camp or m.out) then
        m.angry,m.angryT=nil,nil
        local h=G.hero
        local d=dist(m,h)
        if not h.shade and d<6 and (m.greetT or -999)<G.time-90 and (H.greetT or 0)<G.time and H.level()>=H.GUEST then m.greetT,H.greetT=G.time,G.time+4 face(m,h.x,h.y) G.act(m,'greet',1.5) speak(m,pick(m.camp and words.greet or words.outer)) end
        -- The herd eats, looks around and tells old stories.
        m.moodT=(m.moodT or rnd()*6)-dt
        if m.moodT<=0 then m.moodT=5+rnd()*8 if not m.wx and (m.pose or 0)<=0 and d<20 then G.act(m,H.duelOn and 'cheer' or moods[rnd(#moods)],1.6) end end
      end
      return false
    end
    if t and not t.dead and not m.drunk and m.def.shot and not (t==G.hero and G.hero.shade) and not G.aloft(t) then return gallop(m,t,dt) end
    return false
  end
  for id in pairs(kin) do C[id].update=update end

  -- The realm puts no creature close to the hero. After a load or a journey into the camp, the hosts must be there all the same.
  local hosts={}
  for _,s in ipairs(P.spawns) do if s.on=='plains_camp' or s.on=='plains_pim' then hosts[#hosts+1]=s end end
  local function arrive()
    local h=G.hero
    local jump=(h.x-lastX)^2+(h.y-lastY)^2>64
    lastX,lastY=h.x,h.y
    if not jump or dist(h,camp)>16 then return end
    for _,s in ipairs(hosts) do
      if (s.alive or 0)==0 and (not s.ready or s.ready<=G.time) and G.gates[s.on](s) then
        s.alive=s.n
        local x,y=G.place(s.x+.5,s.y+.5,.45)
        G.wild(G.spawn(s.k,x,y,{spawner=s}))
      end
    end
  end
  G.on('update',function(dt)
    local any,work
    arrive()
    for i=1,#G.mobs do
      local m=G.mobs[i]
      if m.herd then
        work=true
        if m.deed and m.deed.row.id=='charge' then stepCharge(m) end
        -- The wine leaves the head in a deed too.
        if m.drunk then m.drunk=m.drunk-dt end
        if m.duel then any=true end
      end
    end
    H.duelOn=any
    runRace(dt)
    local K=H.cask
    if K then K.t=K.t-dt if K.t<=0 then H.cask=nil end end
    -- After the wine nobody remembers why there was a feud, when the hero struck nobody in this time.
    if H.calmWine then
      local none=true
      for i=1,#G.mobs do local m=G.mobs[i] if m.herd and (m.drunk or m.sip or m.smells) then none=false end end
      if G.hero.kills~=H.calmWine then H.calmWine=nil
      elseif none and not H.cask then
        H.calmWine=nil
        if H.feud() and dist(G.hero,camp)<30 then
          flags().plains_feud=nil
          for i=1,#G.mobs do local m=G.mobs[i] if m.herd and (m.camp or m.out) then G.stopDeed(m) m.target,m.alert,m.wind=nil,nil,nil end end
          G.say('The herd wakes up with one large head. Nobody remembers the feud.',GOOD) G.sound('rank')
        end
      end
    end
    return work or H.cask~=nil or H.calmWine~=nil or H.race~=nil
  end,0.1)
  -- A fight against the outriders earns respect, but only as much as a stranger can get.
  G.on('kill',function(m,_,mine)
    if not mine or not m.herd then return end
    if m.out and not H.feud() then
      if G.rep 'herd'<9 then G.addRep('herd',2,'The herd hears of a good fight.') end
    elseif m.camp then G.addRep('herd',-6) end
  end)

  -- The horn ------------------------------------------------------------------------------------------------------------------------
  H.WAIT=300
  X.items.herd_horn.use=function(_,h)
    if h.y>=LAND or h.boat or h.ship or h.wings or World.build[World.at(h.x,h.y)]>0 then G.say('The horn needs open ground.',BAD) G.sound('deny') return false end
    local f=flags()
    local left=(f.plains_hornT or -1e9)+H.WAIT-h.play
    if left>0 and left<=H.WAIT then G.say('The herd still eats. Wait '..G.span(left)..'.',BAD) G.sound('deny') return false end
    if H.feud() then G.say('Nobody answers. You have a feud with the herd.',BAD) return false end
    f.plains_hornT=h.play
    G.act(h,'cheer',1) G.sound('plains_horn',nil,1)
    G.say('The ground shakes. The herd comes.',GOLD)
    for i=1,3 do
      local a=atan2(-h.fy,-h.fx)+(i-2)*.7
      local x,y=G.place(h.x+cos(a)*7,h.y+sin(a)*7,.35)
      local m=G.spawn(i==2 and 'centaur_bow' or 'centaur_spear',x,y,{side='ally',follow=true,fighter=true,calm=true,call=40})
      m.herd=true face(m,h.x,h.y)
      G.burst(x,y,m.z+4,10,206,184,140,1.8)
    end
    return true
  end

  -- Talk ------------------------------------------------------------------------------------------------------------------------------
  local function line(l)
    local lv=H.level()
    while lv>2 and (not l[lv] or rnd()<.35) do lv=lv-1 end
    local q=l[lv] or l[2] or l[1]
    return pick(q)
  end
  local function chief(m)
    local f=flags()
    if not f.plains_met then
      G.open('say',{who=m.name,text=words.chief.first,done=function()
        if f.plains_met then return end
        f.plains_met=true G.hero.fame=G.hero.fame+8
        G.raiseRep('herd',10)
        for i=#G.mobs,1,-1 do local q=G.mobs[i] if q.mob=='centaur_foal' and q.camp then q.leaves=true end end
      end}) return
    end
    if not f.plains_foal and not f.plains_told then
      f.plains_told=true
      G.open('say',{who=m.name,text=words.chief.foal}) return
    end
    if H.level()>=H.FRIEND and not f.plains_horn then
      G.open('say',{who=m.name,text=words.chief.horn,done=function() if not f.plains_horn then f.plains_horn=true gift(G.item('herd_horn')) end end}) return
    end
    if f.plains_duel~=day() and G.hero.hp>=G.hero.max*.6 and rnd()<.7 then
      G.open('say',{who=m.name,text=words.chief.duel,yes='Run against him',ask=function() H.startDuel(m) end}) return
    end
    if f.plains_feast~=day() and G.count('strong_wine')>0 then
      G.open('say',{who=m.name,text=words.chief.wine,yes='Open the jar',ask=function()
        if G.count('strong_wine')<1 then return end
        G.take('strong_wine',1)
        H.cask={x=(m.x+G.hero.x)/2,y=(m.y+G.hero.y)/2,t=9} H.cask.z=World.z(H.cask.x,H.cask.y)
        H.feast(m)
      end}) return
    end
    speak(m,line(words.chief))
  end
  function H.talk(m)
    local h,f=G.hero,flags()
    face(m,h.x,h.y) m.ai,m.wx=5,nil
    if h.shade then speak(m,'A shade! Go to your bones.') return end
    if m.drunk or m.sip then speak(m,pick(words.chief.thanks)) return end
    if m.mob=='centaur_foal' then
      if m.lost and not m.led then m.led=true speak(m,words.lost[2]) G.say('Pim follows you. Bring him to the camp of the herd.',GOLD) return end
      G.act(m,'cheer',1.1) speak(m,pick(words.foal[1])) return
    end
    if m.mob=='centaur_chief' then return chief(m) end
    if not m.camp then speak(m,pick(words.outer)) return end
    if m.mob=='centaur_mare' then
      if f.plains_met and f.plains_race~=day() and not H.race and posts[3] then
        G.open('say',{who=m.name,text=words.mare.ask,yes='Run',ask=function() H.startRace(m) end}) return
      end
      speak(m,line(words.mare)) return
    end
    if m.trader then
      if not f.plains_met then speak(m,words.trader[1][1]) return end
      H.stall=H.stall or {name=m.name,npc={title='the trader',role='herd'}}
      G.open('shop',{mob=H.stall,role='herd'}) speak(m,line(words.trader)) return
    end
    speak(m,line(words.guard))
  end
  -- Each centaur has an offer of its own, because two lancers can stand beside the hero.
  G.on('focus',function(h,offer)
    if h.shade then return end
    for i=1,#G.mobs do
      local m=G.mobs[i]
      if m.herd and m.side=='calm' and not m.dead and not m.leaves and (m.camp or m.out or m.lost) then
        local d=dist(m,h)-(m.wide or 0)
        if d<2.7 then
          local o=m.herdTalk or {kind='plains_herd',label='Talk'}
          m.herdTalk=o
          o.x,o.y,o.mob,o.name=m.x,m.y,m,m.name
          offer(d-.2,m.x,m.y,o)
        end
      end
    end
  end)
  -- Friends pay less, and only friends see the bow.
  G.on('stock',function(role,l)
    if role~='herd' then return end
    if H.level()<H.FRIEND then for i=#l,1,-1 do if l[i].id=='herd_bow' then table.remove(l,i) end end end
  end)
  G.on('rep',function(key) if key=='herd' and H.stall then H.stall.npc.stockDay=nil end end)

  A.goals[#A.goals+1]=function(l)
    local r=H.race
    if r then local q=goal(r.k) l[#l+1]={x=q.x,y=q.y,name=r.k>#posts and 'The fire' or 'The '..colours[r.k]..' post',c=GOLD} end
    local f=flags()
    if f.plains_told and not f.plains_foal and place.foal and G.hero.y<LAND then
      local at=place.foal
      for i=1,#G.mobs do local m=G.mobs[i] if m.led then at=camp end end
      l[#l+1]={x=at.x,y=at.y,name=at==camp and 'The camp of the herd' or 'Pim ran this way',c=GOOD}
    end
  end
  A.onDeeds[#A.onDeeds+1]=function(M,o)
    o.labels.plains_herd='Talk'
    M.do_.plains_herd=function(f) local m=f.mob if m and not m.dead and m.side=='calm' then H.talk(m) end end
    M.quickList[#M.quickList+1]='herd_horn'
  end
  -- The horse under the hero is a guest too.
  local damage=G.damage
  function G.damage(it)
    local a,b=damage(it)
    local n=X.items[it.id].gallop
    if n and G.hero.mount then local k=1+n/100 return a*k,b*k end
    return a,b
  end
  local function clear() lastX,lastY=-99,-99 H.race,H.cask,H.calmWine,H.lineT,H.stall,H.duelOn,H.smellT,H.seats,H.greetT=nil,nil,nil,nil,nil,nil,nil,nil,nil warned=-99 end
  H.clear=clear
  G.on('new',clear) G.on('load',clear) G.on('reset',clear)
end
