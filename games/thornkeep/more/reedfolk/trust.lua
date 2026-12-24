-- The trust of the Ashkai, from -100 to 100 in hero.rep.reed, and what it changes.
-- A stranger who comes close gets a sign first: a spear lands in front of him. He has 14 seconds for his answer. He can go back, lay his
-- weapon on the ground, give food, or show a mask or paint of the Ashkai. Whoever passes the spear or raises a weapon gets a fight.
--   trust.level()         1 Foe, 2 Stranger, 3 Guest, 4 Friend, 5 Kin.
--   trust.state()         friend, truce, warn, angry or stranger.
--   trust.gain(key,n,why,times)   Add trust for one kind of deed, at most this many times in one day.
--   trust.step(m,dt)      One step of a warrior. It returns true when the warrior only stands and looks.
-- hero.reed.weapon holds the weapon that lies beside the spear, so a save keeps it.
local C=require 'more.reedfolk.core'
local goods=require 'more.reedfolk.goods'
local T={}
C.trust=T
local floor,min,max,sqrt,abs=math.floor,math.min,math.max,math.sqrt,math.abs
local rnd=math.random
local WAIT,SEES,QUARREL=14,8,25
local FLY=.45                  -- The seconds of its flight.
local HALT,GRACE=.5,1              -- The seconds that the spear stops the hero, and the seconds behind it before the fight.
T.WAIT,T.FLY=WAIT,FLY
local G,World,X,face,speak,pick
local quiet=0                  -- No new spear before this time.
local blows,blowT=0,0
local goX,goY=0,0              -- The way of the hero in one second.
T.anger=0                      -- The warriors fight the hero until this time.
function T.rep() return G.rep 'reed' end
function T.level() return (G.repLevel 'reed') end
function T.friend() return T.level()>=C.GUEST end
function T.state()
  if T.anger>G.time then return 'angry' end
  if T.friend() then return 'friend' end
  if T.warn then return 'warn' end
  if C.today 'truce' then return 'truce' end
  return 'stranger'
end
function T.gain(key,n,why,times)
  local k,at='n_'..key,'d_'..key
  if C.flag(at)~=C.day()+1 then C.set(at,C.day()+1) C.set(k,nil) end
  local done=C.flag(k) or 0
  if times and done>=times then return 0 end
  C.set(k,done+1)
  return G.addRep('reed',n,why)
end
-- The kinds of weapon that a hero can hold in his hands without a sign from them.
local function armed(h) local it=h.gear.weapon return it~=nil and it.id~='reed_spear' and it.id~='blowpipe' end
T.armed=armed
local function warriors(r,fn) local h=G.hero for i=1,#G.mobs do local m=G.mobs[i] if m.def.reed and not m.dead and not m.follow and C.far(m,h)<r*r then fn(m) end end end

-- The sign ------------------------------------------------------------------------------
local words={
  stop={'Stop. That is far enough.','Stand there. Who are you?','No step more.'},
  last={'Go back, or lay it down.','My arm gets tired. Choose.','The next one does not miss.'},
  attack={'Then we fight.','You had your answer.','For the village!'},
  gone={'Good. The mire is wide.','Go well, stranger.'},
  thanks={'Good. Come to the fire.','You know how to behave. Come.','Then you are a guest today.'}}
T.words=words
function T.throw(m)
  local h=G.hero
  local dx,dy=h.x-m.x,h.y-m.y
  local d=max(.01,sqrt(dx*dx+dy*dy))
  -- The spear lands one step and a half in front of the hero. For a hero who runs, it flies to the place where he is then.
  local far=max(1.2,d-1.7-max(0,min(4.5,-(goX*dx+goY*dy)/d*FLY)))
  local x,y=m.x+dx/d*far,m.y+dy/d*far
  if not World.free(x,y) then x,y=G.place(x,y) end
  face(m,h.x,h.y)
  G.act(m,'throw',.9,.4,nil) speak(m,pick(words.stop)) G.voice(m,'call',1,true)
  T.warn={x=x,y=y,t=WAIT,fly=FLY,by=m,x0=m.x,y0=m.y,d=d}
  G.sound('reed_throw',m)
  if C.once 'saw_spear' then G.say('A spear lands in front of you. This is a sign. Do not pass it with a weapon in your hand.',C.GOLD) else G.say('A spear lands in front of you. The Ashkai wait for your answer.',C.GOLD) end
  G.focusT=0
end
function T.attack(why)
  T.warn=nil
  if T.anger<=G.time then
    G.say(why or 'The Ashkai attack.',C.BAD) G.sound('reed_horn')
    local first=true
    warriors(18,function(m) if first then first=false speak(m,pick(words.attack)) end m.alert=6 m.think=0 end)
  end
  T.anger=G.time+QUARREL
  C.set('truce',nil)
end
-- The answer of the hero is good. kind is weapon, food, mask or paint.
function T.peace(kind)
  local w=T.warn
  T.warn=nil T.anger=0
  C.mark 'truce'
  C.set('truce_kind',kind=='weapon' and 1 or 2)
  if w and w.by and not w.by.dead then speak(w.by,pick(words.thanks)) C.show(w.by,'greet','raise',1.6) end
  G.sound('reed_calm')
  local first=C.flag('peace_'..kind)==nil
  C.set('peace_'..kind,true)
  if kind=='weapon' then T.gain('weapon',first and 14 or 4,first and 'You lay your weapon on the ground. The Ashkai lower their spears.' or 'Your weapon lies on the ground again.',1)
  elseif kind=='food' then T.gain('peace_food',first and 10 or 4,'They take the food and share it at once.',1)
  elseif kind=='mask' then T.gain('mask',first and 12 or 3,'You wear a mask of the Ashkai. They know who carved it.',1)
  elseif kind=='paint' then T.gain('paint',first and 9 or 3,'You wear their lines on your skin. They read them and nod.',1) end
  G.focusT=0
end
local function best_food()
  local best,v
  for _,it in ipairs(G.hero.pack) do local q=goods.meats[it.id] if q and (not v or q>v) then best,v=it,q end end
  return best,v
end
T.food=best_food
-- The weapon on the ground. It goes back to the hero when he asks, or when he leaves the isle.
function T.lay()
  local h=G.hero
  local it=h.gear.weapon
  if not it then return end
  -- A weapon that still lies there from an earlier day goes into the pack, so only one lies on the ground.
  local before=h.reed and h.reed.weapon
  h.reed=h.reed or {}
  h.gear.weapon=nil h.reed.weapon=it
  if before then G.add(before,nil,G.SLOTS+1) end
  local w=T.warn or {x=h.x+h.fx,y=h.y+h.fy}
  h.reed.x,h.reed.y=w.x,w.y
  G.recalc() G.tell('gear','weapon')
  G.act(h,'kneel',.9) G.sound('equip')
end
-- It returns the weapon, or false when none lies there.
function T.pick(quietly)
  local h=G.hero
  local r=h.reed
  if not r or not r.weapon then return false end
  local it=r.weapon
  r.weapon,r.x,r.y=nil,nil,nil
  if not h.gear.weapon and not (h.gear.shield and X.items[it.id].hands==2) then h.gear.weapon=it G.recalc() G.tell('gear','weapon',it) else G.add(it,nil,G.SLOTS+1) end
  G.sound('equip')
  if not quietly then G.say('You take your '..G.itemName(it)..'.',C.PALE) end
  G.focusT=0
  return it
end
-- What the hero can answer. windows.lua shows the list.
function T.answers()
  local h,l=G.hero,{}
  if armed(h) then l[#l+1]={id='weapon',text='Lay down your weapon',note='It lies beside the spear. You can take it back at any time.',icon=X.items[h.gear.weapon.id].icon}
  else l[#l+1]={id='hands',text='Show your empty hands',note='You hold no weapon. They can see it.'} end
  local it=best_food()
  if it then l[#l+1]={id='food',text='Offer '..X.items[it.id].name,note='You give one of them. The Ashkai never refuse food, and they do not forget it.',icon=X.items[it.id].icon,item=it} end
  if goods.wears 'any' then l[#l+1]={id='mask',text='Point at your mask',note='The Ashkai carved it.',icon=X.items[h.gear.head.id].icon} end
  if goods.paint() then l[#l+1]={id='paint',text='Show your paint',note='The lines on your skin are theirs.',icon=X.items[goods.paint().id].icon} end
  l[#l+1]={id='back',text='Go back',note='Turn around and leave. Nobody follows you.'}
  return l
end
function T.answer(q)
  if not T.warn then return end
  -- A rider gets down to lay something on the ground. A mask, paint and a turn speak from the saddle.
  if G.hero.mount and (q.id=='weapon' or q.id=='hands' or q.id=='food') then G.getOff('leave') end
  if q.id=='weapon' then T.lay() T.peace 'weapon'
  elseif q.id=='hands' then T.peace 'weapon' C.set('truce_kind',2)
  elseif q.id=='food' then G.take(q.item.id,1) T.peace 'food'
  elseif q.id=='mask' or q.id=='paint' then T.peace(q.id)
  else T.warn.t=max(T.warn.t,8) G.say('Turn around and walk away from the spear.',C.PALE) end
end

-- Each frame -------------------------------------------------------------------------------------
local lastX,lastY=0,0
local function watch(dt)
  local h,w=G.hero,T.warn
  -- The way of the hero in one second. A jump to another place is no way.
  goX,goY=(h.x-lastX)/max(.001,dt),(h.y-lastY)/max(.001,dt) lastX,lastY=h.x,h.y
  if goX*goX+goY*goY>400 then goX,goY=0,0 end
  if not w then return end
  w.fly=max(0,w.fly-dt)
  if w.fly<=0 and not w.landed then
    w.landed=true G.sound('reed_stick',w,1.1) G.burst(w.x,w.y,World.z(w.x,w.y)+2,8,120,100,70,1.2) G.shake=max(G.shake,.15)
    -- The spear stops a runner and a rider. Without this they are past it before the player can read the sign.
    h.root=max(h.root or 0,HALT) h.vx,h.vy=0,0 if h.mount then h.pace,h.run=0,0 end
  end
  local m=w.by
  if h.shade or m.dead or m.gone then T.warn=nil quiet=G.time+20 return end
  w.t=w.t-dt
  local d=sqrt((h.x-w.x0)^2+(h.y-w.y0)^2)
  if d>w.d+4.5 or C.far(h,w)>42 and d>w.d then
    T.warn=nil quiet=G.time+30
    speak(m,pick(words.gone)) G.say('They let you go.',C.PALE)
    return
  end
  if not w.told and w.t<WAIT*.42 then w.told=true speak(m,pick(words.last)) G.voice(m,'call',1,true) end
  -- Whoever passes the spear by more than a step has answered too.
  local line=sqrt((w.x-w.x0)^2+(w.y-w.y0)^2)
  -- The first moment behind the spear brings a last word, because a fast hero needs time to stop.
  w.past=d<line-1.1 and (w.past or 0)+dt or 0
  if w.past>0 and not w.told then w.told=true speak(m,pick(words.last)) G.voice(m,'call',1,true) end
  if w.past>GRACE then T.attack(armed(h) and 'You pass the spear with a weapon in your hand. The Ashkai attack.' or 'You pass the spear without a word. The Ashkai attack.')
  elseif w.t<=0 then T.attack 'You give no answer. The Ashkai attack.' end
end
-- Warriors who are calm fight the orcs, the pirates and the beasts. Warriors in anger fight only the hero.
local function mood(m,angry)
  local h=G.hero
  if angry then
    if m.side~='calm' then m.side,m.fighter,m.target='calm',nil,nil end
    m.angry,m.angryT=h,2
  elseif m.side~='ally' then
    m.side,m.fighter,m.angry,m.angryT,m.target,m.wind='ally',true,nil,nil,nil,nil
    if m.deed then G.stopDeed(m) end
  end
end
function T.step(m,dt)
  local h=G.hero
  local s=T.state()
  local d2=C.far(m,h)
  mood(m,s=='angry' and d2<400 and not h.shade)
  if s=='angry' or m.follow then return false end
  local w=T.warn
  if w then
    if d2<200 and not m.target then face(m,h.x,h.y) m.wx,m.ai=nil,2 return true end
    return false
  end
  if s=='stranger' and d2<SEES*SEES and not m.target and not h.shade and not h.boat and not h.wings and (m.stun or 0)<=0 and G.time>quiet and not (h.sneak and d2>9) and World.sight(m.x,m.y,h.x,h.y) then
    -- The hero of an open quarrel gets no second sign.
    if T.level()==C.FOE and T.rep()<=-60 then T.attack 'The Ashkai know you. They do not wait.' return false end
    if m.def.throws or d2<30 then
      if goods.wears 'any' and not C.today 'truce' then T.greet(m,'mask') return true end
      if goods.paint() then T.greet(m,'paint') return true end
      T.throw(m) return true
    end
  end
  return false
end
-- A mask or paint is a word that they know, so no spear flies.
function T.greet(m,kind)
  T.warn={x=m.x,y=m.y,t=1,fly=0,by=m,x0=m.x,y0=m.y,d=1}
  face(m,G.hero.x,G.hero.y)
  T.peace(kind)
end
-- The hero wears new paint or a new mask while the spear stands before him.
function T.seen() if T.warn and T.warn.landed then T.peace(goods.wears 'any' and 'mask' or 'paint') end end

-- Blows and help ------------------------------------------------------------------------------------
function T.offend(m,heavy)
  local h=G.hero
  if blowT<G.time then blows=0 end
  blowT=G.time+20 blows=blows+1
  G.addRep('reed',heavy or -6,blows==1 and 'You strike at one of the Ashkai.' or nil)
  C.halt(m) face(m,h.x,h.y) m.wx,m.ai=nil,3
  C.show(m,'flinch','flinch',.5) speak(m,pick{'Stop.','What are you doing?','Put it down.'})
  if blows>=3 or not T.friend() then T.attack 'You struck too often. The Ashkai take their spears.' end
end
-- No blade of the hero reaches a friend, but they see each try. A blow in a fight against others does not count.
local function peaceful() local h=G.hero for i=1,#G.mobs do local m=G.mobs[i] if not m.dead and not m.npc and (m.target==h or m.side~='calm' and C.kit.threat(m) and C.far(m,h)<49) then return false end end return true end
local function facing(r,half)
  local h=G.hero
  local best,to
  for i=1,#G.mobs do
    local m=G.mobs[i]
    if C.ashkai(m) and not m.dead and m.side=='ally' then
      local dx,dy=m.x-h.x,m.y-h.y
      local d=sqrt(dx*dx+dy*dy)
      if d<r and d<(best or 99) and (d<.4 or (dx*h.fx+dy*h.fy)/d>half) and World.sight(h.x,h.y,m.x,m.y) then best,to=d,m end
    end
  end
  return to,best
end
local beasts={crocodile=12,crocodile_old=16,giant_frog=6}
local function helps(m)
  local n=beasts[m.mob]
  if n then return n,'crocodile' end
  if m.mob and (m.mob:sub(1,3)=='orc' or m.mob:sub(1,6)=='pirate') then return 4,'raider' end
end
function T.game(g,kit)
  G,World,X,face,speak,pick=g,C.World,C.X,kit.face,kit.speak,kit.pick
  G.reps=G.reps or {}
  G.reps.reed={name='the Ashkai',lo=-100,hi=100,levels={{-100,'Foe'},{-25,'Stranger'},{20,'Guest'},{50,'Friend'},{80,'Kin'}},colour='8fd6e8',word='trust'}
  G.on('swing',function(d)
    if G.hero.y>=C.LAND then return end
    if T.warn and T.warn.fly<=0 and C.far(G.hero,T.warn.by)<100 then T.attack 'You raise your weapon. The Ashkai attack.' return end
    if peaceful() then local m=facing((d.reach or 1.5)-.2,.6) if m then T.offend(m) end end
  end)
  G.on('shoot',function(s)
    if not s or s.source~=G.hero or s.target or G.hero.y>=C.LAND then return end
    if T.warn and T.warn.fly<=0 then T.attack 'You shoot. The Ashkai attack.' return end
    if peaceful() then local m,d=facing(9,.985) if m then s.reed,s.life=m,min(s.life,max(.02,(d-.3)/max(1,s.speed))) end end
  end)
  G.on('shot',function(s,hit) local m=s.reed if m and not hit and not m.dead and (s.x-m.x)^2+(s.y-m.y)^2<2 then G.word(m,'Caught','8fd6e8') T.offend(m) end end)
  G.on('spawn',function(m) if m.def.reed and m.side=='ally' then m.fighter=true end end)
  -- Blows in an open fight cost trust too, but not at each hit.
  local costT=0
  G.on('strike',function(m) if m.def.reed and costT<G.time then costT=G.time+3 G.addRep('reed',-2) end end)
  G.on('kill',function(m,source,mine)
    if m.def.reed and mine then
      G.addRep('reed',-18,(m.name==m.def.name and 'The ' or '')..m.name..' is dead. The village sings the name tonight.')
      T.anger=max(T.anger,G.time+QUARREL)
      return
    end
    if not mine then return end
    if m.mob=='ridge_lizard' and not m.pet and C.near(m,2) then G.addRep('reed',-10,'You killed a lizard of the village.') return end
    local n,kind=helps(m)
    if not n then return end
    -- Help counts when one of them stands near and sees it. It counts double when the beast was at his throat.
    local saw,fought
    for i=1,#G.mobs do local q=G.mobs[i] if C.ashkai(q) and not q.dead and C.far(q,m)<100 then saw=saw or q if m.target==q or q.target==m or m.lastTarget==q then fought=q end end end
    local by=fought or saw
    if not by then return end
    if T.anger>G.time then T.anger=0 end
    local gave=T.gain(kind,fought and n or floor(n/2),fought and 'You helped '..by.name..' against '..(kind=='raider' and 'a raider' or 'the '..m.def.name)..'.' or 'The Ashkai saw this fight.',4)
    if gave>0 then
      face(by,G.hero.x,G.hero.y) C.show(by,'cheer','raise',1.4) speak(by,pick{'Good hit!','I had it. No, I did not have it.','That one took two of our nets.','You fight well for a stranger.'})
      if T.warn then T.peace 'help' elseif not T.friend() then C.mark 'truce' C.set('truce_kind',2) end
    end
  end)
  -- The news of a level.
  G.on('rep',function(k,now,old)
    if k~='reed' then return end
    local a,b=G.repLevel('reed',old),G.repLevel('reed',now)
    for i=max(a+1,C.GUEST),b do if not C.flag('level'..i) then C.set('level'..i,true) T.news=T.news or i T.news=max(T.news,i) G.hero.fame=G.hero.fame+8*(i-1) end end
    if b>=C.GUEST then T.anger=0 T.warn=nil end
    G.focusT=0
  end)
  local checkT=0
  G.on('update',function(dt)
    local h=G.hero
    watch(dt)
    for i=1,#G.mobs do local m=G.mobs[i] if m.target and m.target~=h and not m.npc then m.lastTarget=m.target end end
    if T.anger>G.time then
      -- The fight ends when the hero is far from each warrior.
      local close=false
      for i=1,#G.mobs do local m=G.mobs[i] if m.def.reed and not m.dead and not m.follow and C.far(m,h)<14*14 then close=true break end end
      if h.shade then T.anger=0 quiet=G.time+10
      elseif close then T.anger=max(T.anger,G.time+4)
      elseif not C.near(h,2) and T.anger-G.time<QUARREL-6 then T.anger=0 quiet=G.time+15 G.say('The Ashkai do not follow you.',C.PALE) end
    end
    checkT=checkT-dt
    if checkT>0 then return T.warn~=nil end
    checkT=.5
    local r=h.reed
    if r and r.weapon and not h.shade and not C.near(h,6) and (h.x-(r.x or h.x))^2+(h.y-(r.y or h.y))^2>380 then
      local it=T.pick(true) G.say('A child of the Ashkai runs after you and brings your '..G.itemName(it)..'.',C.PALE)
    end
    -- The peace of a day does not end at midnight while the hero is still in the village.
    if not C.near(h,2) or h.shade or T.anger>G.time then T.stays=false
    elseif C.today 'truce' then T.stays=true
    elseif T.stays and C.flag 'truce' then C.mark 'truce' end
    -- A stranger whose weapon lay on the ground is no guest any more when he holds a weapon in the village.
    if C.today 'truce' and C.flag 'truce_kind'==1 and not T.friend() and armed(h) and C.near(h,-3) and T.anger<=G.time and not T.warn then
      C.set('truce',nil) quiet,T.stays=0,false
      G.say('You hold a weapon in the village. They look at your hands.',C.BAD)
    end
    if T.news and G.quiet>2 and not h.shade then local n=T.news T.news=nil T.tell(n) end
  end,0.1)
  C.onFresh[#C.onFresh+1]=function() T.warn,T.anger,T.news,T.stays=nil,0,nil,false quiet,blows,blowT=0,0,0 end
  G.on('load',function(h)
    local r,q=h.rep,G.reps.reed
    if type(r)=='table' and r.reed~=nil then local n=tonumber(r.reed) r.reed=n and n==n and max(q.lo,min(q.hi,n)) or 0 end
    if h.reed~=nil and type(h.reed)~='table' then h.reed=nil end
    local w=h.reed and h.reed.weapon
    if w and (type(w)~='table' or not X.items[w.id]) then h.reed=nil end
  end)
  -- The spear and the weapon on the ground.
  local answer=C.offer('Answer',function() G.open('reedanswer') end,{soon=function() return true end})
  local take=C.offer('Take your weapon',function() T.pick() end)
  C.offers[#C.offers+1]=function(h,offer)
    local w=T.warn
    if w and w.landed then
      local d=C.far(h,w)
      if d<30 then answer.x,answer.y=w.x,w.y offer(.05+sqrt(d)*.02,w.x,w.y,answer) end
      return
    end
    local r=h.reed
    if r and r.weapon and r.x then local d=(h.x-r.x)^2+(h.y-r.y)^2 if d<2.4 then take.x,take.y=r.x,r.y offer(sqrt(d),r.x,r.y,take) end end
  end
end
function T.quiet(t) quiet=G.time+t end
return T
