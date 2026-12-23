-- What the village does together: the daily hunt, the race with lizards, and the feast.
local C=require 'more.reedfolk.core'
local goods=require 'more.reedfolk.goods'
local T=require 'more.reedfolk.trust'
local B=require 'more.reedfolk.beasts'
local Q={}
local floor,min,max,sqrt,sin,cos,pi=math.floor,math.min,math.max,math.sqrt,math.sin,math.cos,math.pi
local rnd=math.random
local G,World,X,face,speak,pick,walk

-- The hunt ----------------------------------------------------------------------------------
-- hunt is 1 to 3 while the hero reads the signs, 4 at the lair, 5 after the kill, and nil without a hunt.
Q.hunts={
  croc={name='The old crocodile',say={'The old one lies in its pool again. It took a net on Monday and the boat of the net on Tuesday.','It is patient, and we are more patient. Read three signs, and they lead you to its nest.','Two of us walk behind you. We are quiet, so do not look for us.'},
    signs={'A deep line in the mud, as wide as a door. A tail made it.','Half of a fish trap. The other half is not here.','The reeds lie flat, and the mud is warm. It came this way today.'},near='The water in the pool does not move at all. That is the sign.',beat='The old crocodile lies on its back. The hunters touch its nose and say thank you.',meat=5,mob='crocodile_old'},
  frog={name='The three frogs',say={'Three frogs of the large kind sit on the northern bank. They ate all the ducks, and now they look at the children.','Read three signs and find their bank.','Stay out of the line of the tongue. Everything else about them is soft.'},
    signs={'A print with four round toes. Water still stands in it.','Duck feathers, and no duck.','You hear them now: three deep voices, and one is out of tune.'},near='Three pairs of eyes look over the bank.',beat='The bank is quiet. Somewhere a duck comes back.',meat=4,mob='giant_frog'},
  poachers={name='The net thieves',say={'Strangers from the sea cut our nets and take the lizards by night.','Read three signs. They wear boots, so this is not hard.','We do not kill for nets. But they shot first, and they shot at Haskel.'},
    signs={'Boot prints. One boot has a hole in it.','A cut net of good cord. The knot is ours, and the cut is not.','Cold ash and an empty bottle. They sleep not far from here.'},near='You see their fire between the reeds.',beat='The thieves are gone, and the nets are here.',meat=2,mob='pirate_deckhand'}}
Q.order={'croc','frog','poachers'}
function Q.today() return Q.order[C.day()%3+1] end
function Q.hunt() local n=C.flag 'hunt_kind' return n and Q.order[n],C.flag 'hunt' end
function Q.place() local k=Q.hunt() for _,q in ipairs(C.P.hunts) do if q.key==k then return q end end end
local party,beasts={},{}
Q.party=function() return party end
Q.beasts=function() return beasts end
local function dismiss() for _,m in ipairs(party) do if not m.dead then m.follow=nil m.mateof=nil m.leaves=G.time+6 end end party={} end
local function gather()
  local h=G.hero
  for k=1,2 do
    local x,y=G.place(h.x-h.fx*1.5+(k*2-3)*1.1,h.y-h.fy*1.5)
    local m=G.spawn(k==1 and 'ashkai_hunter' or 'ashkai_scout',x,y,{follow=true,fighter=true,side='ally',name=k==1 and 'Kelo' or 'Mirre'})
    m.max,m.hp=m.max*1.6,m.max*1.6 party[k]=m
  end
end
function Q.startHunt()
  local k=Q.today()
  for i,q in ipairs(Q.order) do if q==k then C.set('hunt_kind',i) end end
  C.set('hunt',1) C.mark 'hunted' beasts={}
  gather()
  G.sound('reed_horn') G.say('The hunt begins: '..Q.hunts[k].name..'. The map shows the first sign.',C.GOLD) G.focusT=0
end
-- A hunter who stands beside a hero in an open quarrel does not hunt with him.
function Q.endHunt(why) C.set('hunt',nil) C.set('hunt_kind',nil) dismiss() if why then G.say(why,C.PALE) end end
function Q.readSign()
  local k,n=Q.hunt()
  local h=G.hero
  G.act(h,'kneel',.9) G.sound('reed_rustle')
  G.say(Q.hunts[k].signs[n],C.REED)
  C.set('hunt',n+1)
  for _,m in ipairs(party) do if not m.dead then C.show(m,'point','raise',1.2) end end
  if n==3 then G.say('You know the way now. The map shows the place.',C.GOLD) end
  G.focusT=0
end
local function lair(q,k)
  local w=Q.hunts[k]
  beasts={}
  if k=='croc' then
    local x,y=B.pool(q.x,q.y,8)
    beasts[1]=G.spawn('crocodile_old',x or q.x,y or q.y,{quarry=true})
  else
    for i=1,3 do
      local a=i*2.1
      local x,y=G.place(q.x+cos(a)*2,q.y+sin(a)*2)
      beasts[i]=G.spawn(k=='frog' and 'giant_frog' or i==3 and 'pirate_bosun' or 'pirate_deckhand',x,y,{quarry=true})
    end
  end
  G.say(w.near,C.GOLD)
end
function Q.claim(m)
  local k=Q.hunt()
  local w=Q.hunts[k]
  local n=(C.flag 'hunts' or 0)+1
  C.set('hunts',n) C.set('did_'..k,true)
  Q.endHunt()
  T.gain('hunt',9,'You hunted with the Ashkai.')
  Q.fill(w.meat)
  local h=G.hero
  h.fame=h.fame+6 G.sound('triumph') h.cheer=true
  local gift=n==1 and G.item('reed_spear') or n==2 and G.item('throw_rope') or k=='croc' and G.item('croc_hide',3) or k=='frog' and G.item('frog_leg',3) or G.item('hunting_spear',2)
  C.hand(gift)
  C.say(m,{n==1 and 'So. You read, you wait, and you strike once. That is a hunter.' or pick{'A clean hunt. The mire did not even notice us.','Kelo says that you walk louder than a lizard. He says it with respect.','Good. The pot likes you.'},
    n==1 and 'This spear was mine when I was young. It still goes where you look.' or 'Your part of the hunt is yours. The rest goes to the pot.'})
end
local function hunting(dt)
  local k,n=Q.hunt()
  if not k then return end
  local h,q=G.hero,Q.place()
  if h.shade then Q.endHunt('The hunters carry your things home and wait for another day.') return end
  if T.anger>G.time then Q.endHunt('The hunters leave you. This hunt is over.') return end
  if not party[1] and h.y<C.LAND and not h.boat and G.quiet>1 and n<5 then gather() end
  for i=#party,1,-1 do if party[i].dead or party[i].gone then local m=party[i] table.remove(party,i) if not m.killed then m.dead=true end end end
  if n==4 and #beasts==0 and C.far(h,q)<150 and h.y<C.LAND then lair(q,k) end
  if n==4 and #beasts>0 then
    local left=0
    for _,m in ipairs(beasts) do if not m.dead and not m.gone then left=left+1 elseif not m.dead then beasts={} return end end
    if left==0 then
      C.set('hunt',5) beasts={}
      G.say(Q.hunts[k].beat..' Go back to Tavren.',C.GOLD) G.sound('reed_calm')
      for _,m in ipairs(party) do C.show(m,'cheer','raise',1.6) end
    end
  end
end

-- The pot and the feast ------------------------------------------------------------------------------
Q.FULL=12
function Q.pot() return C.flag 'pot' or 0 end
local shown
local function potThing()
  local p,v=C.P.pot,Q.pot()
  local name=v>=Q.FULL and 'feastpot_full' or v>=5 and 'feastpot_half' or 'feastpot'
  if shown~=name then World.set(p[1],p[2],name) shown=name end
end
function Q.fill(n) C.set('pot',min(Q.FULL,Q.pot()+n)) potThing() end
function Q.give(it)
  local v=min(4,floor((goods.meats[it.id] or 2)/2+.5))
  local name=X.items[it.id].name
  G.take(it.id,1) Q.fill(v)
  G.act(G.hero,'raise',.7) G.sound('reed_pour')
  G.burst(C.P.pot[1]+.5,C.P.pot[2]+.5,World.z(C.P.pot[1]+.5,C.P.pot[2]+.5)+20,8,230,220,190,1.2)
  G.say(name..' goes into the pot. '..Q.pot()..' of '..Q.FULL..'.',C.GOOD)
  T.gain('pot',3,nil,4)
  G.focusT=0
end
Q.feast=nil                     -- t is the time since the start.
local LONG=70
Q.LONG=LONG
local steps={'dance1','dance2','dance3','cheer'}
function Q.canFeast() return Q.pot()>=Q.FULL and not Q.feast and not C.today 'feasted' end
function Q.startFeast()
  local f=C.P.fire
  Q.feast={t=0,guests={},homes={},beat=0,step=1,score=0}
  C.mark 'feasted'
  G.sound('reed_horn')
  G.say('The pot is full. The drums call the village to the fire.',C.GOLD)
  local n=0
  for i=1,#G.mobs do
    local m=G.mobs[i]
    if C.ashkai(m) and not m.dead and not m.target and not m.follow and m.mob~='ashkai_rider_mob' and C.far(m,{x=f[1],y=f[2]})<500 then
      Q.feast.guests[#Q.feast.guests+1]=m
      -- A warrior goes back to his post after the feast.
      Q.feast.homes[m]={m.npc and m.npc.x or m.hx or m.x,m.npc and m.npc.y or m.hy or m.y}
      local drums=m.npc and m.npc.role=='ashkai_singer'
      if drums then C.go(m,C.P.drums[1]+.5,C.P.drums[2]+1.2) m.reedseat='drum'
      else
        local a=n*2*pi/9+.35 n=n+1
        local r=n>9 and 4.1 or 2.9
        local x,y=G.place(f[1]+cos(a)*r,f[2]+sin(a)*r)
        m.reedseat='dance' C.go(m,x,y)
      end
    end
  end
  G.focusT=0
end
local function endFeast(good)
  local h=G.hero
  local f=Q.feast
  Q.feast=nil
  for _,m in ipairs(f.guests) do m.reedseat=nil if not m.dead and not m.gone then m.reedidle=2+rnd()*3 C.go(m,f.homes[m][1],f.homes[m][2]) end end
  C.set('pot',nil) potThing()
  if not good or h.shade then return end
  if T.level()>=C.FRIEND or f.joined then
    h.fed=160 h.stam=h.maxStam h.hp=h.max h.poison,h.poisonT,h.bleed=nil,0,nil
    local n=f.score>=12 and 6 or 4
    h.boost={stat='regen',n=n,t=900} G.recalc()
    T.gain('feast',f.score>=12 and 12 or 9,'You ate and danced with the Ashkai.')
    G.say(f.score>=12 and 'They sing about your steps. You feel strong for a long time.' or 'You are warm and full. You feel strong for a long time.',C.GOOD) G.sound('reed_calm')
    C.once('feast')
  else T.gain('feast',4,'You sat at the edge of the fire. Somebody brought you a bowl.') h.fed=max(h.fed or 0,100) end
end
-- A dancer keeps the beat with the button. Each beat has one movement.
Q.BEAT=1.2
function Q.dance()
  local h,f=G.hero,Q.feast
  local u=f.beat/Q.BEAT
  local on=u<.34 or u>.82
  f.joined=true
  h.cool=.25
  local l=type(h.look)=='table' and h.look.acts
  G.act(h,l and l[steps[f.step]] and steps[f.step] or f.step%2==0 and 'raise' or 'cheer',.9,nil,{move=true})
  if f.hit==f.count then return end
  f.hit=f.count
  if on then f.score=f.score+1 G.float(h,pick{'Good','Yes','On the beat'},'9ae05a') G.sound('reed_step',h) else G.float(h,'Early','c8d0e0') end
  G.burst(h.x,h.y,h.z+2,on and 8 or 3,230,180,110,1.2)
end
local function feasting(dt)
  local f=Q.feast
  if not f then return end
  local h,p=G.hero,C.P.fire
  f.t,f.beat=f.t+dt,f.beat+dt
  if h.shade or T.anger>G.time or (h.x-p[1])^2+(h.y-p[2])^2>1600 or h.y>=C.LAND then endFeast(false) return end
  if f.beat>=Q.BEAT then
    f.beat=f.beat-Q.BEAT f.step=f.step%4+1 f.count=(f.count or 0)+1
    G.sound('reed_beat',{x=C.P.drums[1],y=C.P.drums[2]},1,f.step==1 and 1.15 or 1)
    if f.step==1 then G.sound('reed_song',{x=C.P.drums[1],y=C.P.drums[2]},.8,.94+floor(f.count/4)%3*.08) end
    for _,m in ipairs(f.guests) do
      if not m.dead and not m.reedway and not m.target then
        if m.reedseat=='drum' then face(m,p[1],p[2]) C.show(m,f.step==1 and 'sing' or 'drum','raise',Q.BEAT)
        else
          -- The ring turns around the fire, one step at each beat.
          local a=math.atan2(m.y-p[2],m.x-p[1])
          m.fx,m.fy=-cos(a),-sin(a)
          if f.count%8>3 then m.fx,m.fy=-sin(a),cos(a) end
          C.show(m,steps[f.step],'raise',Q.BEAT)
        end
      end
    end
  end
  if f.t>=LONG then endFeast(true) end
end

-- The race ---------------------------------------------------------------------------------------------
-- The hero and two riders follow the posts. A gate counts within 4 tiles of its middle.
-- One lap has 16 gates, and a race has two laps.
Q.race=nil
local GATE,LAPS,FAR=4,2,70
function Q.gates() return #C.P.race*LAPS end
function Q.gateAt(k) local g=C.P.race return g[(k-1)%#g+1] end
function Q.startRace(m)
  local h=G.hero
  local g=C.P.race
  local n=#g
  local own=h.mount and X.mounts[h.mount].id=='ridge_lizard'
  if not own then G.getOff('leave') h.seat=nil end
  local a,b=g[n],g[1]
  local dx,dy=b[1]-a[1],b[2]-a[2]
  local l=sqrt(dx*dx+dy*dy) dx,dy=dx/l,dy/l
  local r={t=-3.4,gate=1,riders={},lent=not own,last=4}
  Q.race=r
  h.x,h.y=G.place(a[1],a[2]) h.z=World.z(h.x,h.y) h.fx,h.fy=dx,dy
  G.jump=true
  if not own then
    h.mount,h.mountPet=B.steed.index,nil
    h.sneak,h.gather,h.fishing,h.rollX,h.casting,h.swingT=nil,nil,nil,nil,nil,nil
    h.vx,h.vy,h.pace,h.dreadT,h.dirty=0,0,0,.3,true
  end
  h.stam=h.maxStam
  for i=1,2 do
    local s=i*2-3
    local x,y=a[1]-dy*1.5*s,a[2]+dx*1.5*s
    if not B.passable(x,y) then x,y=a[1],a[2] end
    local e=G.spawn('ashkai_rider_mob',x,y,{side='ally',name=i==1 and 'Sukka' or 'Tem',racer=true,meek=1e9})
    e.fx,e.fy=dx,dy
    r.riders[i]={m=e,gate=1,skill=i==1 and .955 or .9,wave=rnd()*6}
  end
  G.say('Follow the posts, two laps with 16 gates each. Button '..G.key('b')..' makes the lizard run.',C.GOLD) G.focusT=0
end
-- The end for the riders and for a lent lizard, also when the hero left the course through an arch or into a cave.
local function leave(r)
  local h=G.hero
  h.meek=nil
  if r.lent and h.mount==B.steed.index and not h.mountPet then
    h.mount,h.seat,h.dash,h.run,h.vx,h.vy,h.pace=nil,nil,nil,nil,nil,nil,nil
    h.air,h.extra,h.reedlow,h.openX,h.openY=nil,nil,nil,nil,nil h.dirty=true
    if h.y<C.LAND and B.wet(h.x,h.y) then local x,y=World.shore(h.x,h.y) if x then h.x,h.y=x,y h.z=World.z(x,y) G.jump=true end end
  end
  for _,q in ipairs(r.riders) do if not q.m.dead then G.burst(q.m.x,q.m.y,q.m.z+8,8,190,170,130,1.4) G.drop(q.m) q.m.dead=true end end
  Q.race=nil
end
-- open is true when both riders are home and the hero is still far away. His time does not count then.
function Q.endRace(place,why,open)
  local h,r=G.hero,Q.race
  local time=r.t
  leave(r)
  if h.shade then return end
  if why or place then
    local x,y=G.place(C.P.penGate[1]-1,C.P.penGate[2])
    h.x,h.y=x,y h.z=World.z(x,y) G.jump=true G.fade=.8
  end
  if why then G.say(why,C.PALE) return end
  C.set('races',(C.flag 'races' or 0)+1)
  local best=C.flag 'best'
  local new=not open and (not best or time<best)
  if new then C.set('best',floor(time*10)/10) end
  local say=open and 'Both riders are home, and they wave. Place 3 of 3.' or ('%.1f seconds, place %d of 3.'):format(time,place)
  if place==1 then
    local n=(C.flag 'won' or 0)+1
    C.set('won',n)
    T.gain('race',10,'You won the race of the Ashkai.',1)
    h.fame=h.fame+8 G.sound('triumph') h.cheer=true
    if n==1 then C.hand(G.item('lizard_mask')) else G.add(G.item('gold',60)) say=say..' The riders pay 60 gold.' end
    if n>=3 and not h.steeds.ridge_lizard and T.level()>=C.FRIEND and not C.flag 'gave_lizard' then C.set('gave_lizard',true) G.win('ridge_lizard','Mudfoot') say=say..' Haskel gives you a young lizard. Its name is Mudfoot.' end
  else T.gain('race',3,nil,1) end
  G.say(say..(new and ' This is your best time.' or ''),C.GOLD)
end
local function racing(dt)
  local r=Q.race
  if not r then return end
  local h,n=G.hero,Q.gates()
  local q=Q.gateAt(r.gate)
  -- An arch, a spell or a door to a cave takes the hero away from the course.
  if h.shade or h.boat or h.y>=C.LAND or (h.x-q[1])^2+(h.y-q[2])^2>FAR*FAR then leave(r) if not h.shade then G.say('You left the course. The race is over.',C.PALE) end return end
  r.t=r.t+dt
  -- The drums keep the beasts away from the course, so nobody attacks a rider in the race.
  h.meek=1
  if r.t<0 then
    -- Nobody moves before the drum.
    h.root,h.bind=.12,nil
    local k=math.ceil(-r.t)
    if k<r.last and k<=3 then r.last=k G.sound('reed_beat',nil,1,1) G.word(h,tostring(k),'ffda48') end
    return
  elseif r.last>0 then r.last=0 h.root=0 G.sound('reed_drum',nil,1,1.2) G.word(h,'Go','9ae05a') end
  if not h.mount then if (h.fling or r.fell) and (r.fell or 0)<6 then r.fell=(r.fell or 0)+dt return end Q.endRace(nil,'Without a lizard there is no race.') return end
  if (h.x-q[1])^2+(h.y-q[2])^2<GATE*GATE then
    r.gate=r.gate+1 G.sound('reed_step',nil,1,1.3) G.burst(h.x,h.y,h.z+20,8,255,220,110,1.4)
    if r.gate==n/LAPS+1 then G.word(h,'Second lap','ffda48') end
    if r.gate>n then
      local place=1
      for _,e in ipairs(r.riders) do if e.done then place=place+1 end end
      Q.endRace(place) return
    end
  end
  for _,e in ipairs(r.riders) do
    local m=e.m
    if not e.done and not m.dead then
      local p=Q.gateAt(e.gate)
      local dx,dy=p[1]-m.x,p[2]-m.y
      local d=sqrt(dx*dx+dy*dy)
      if d<2.6 then e.gate=e.gate+1 if e.gate>n then e.done=r.t if #r.riders==2 and r.riders[1].done and r.riders[2].done and r.gate<n-5 then Q.endRace(3,nil,true) return end end
      else
        -- The riders keep an even pace, and they run harder when the hero is close behind them.
        local ahead=(e.gate-r.gate)
        local v=Q.pace*e.skill*(1+.05*sin(r.t*.7+e.wave))*(ahead>1 and .9 or ahead<-2 and 1.06 or 1)
        if (m.stun or 0)>0 or (m.root or 0)>0 then v=0 end
        local ux,uy=dx/d,dy/d
        m.fx,m.fy=m.fx+(ux-m.fx)*min(1,dt*6),m.fy+(uy-m.fy)*min(1,dt*6)
        local l=max(.01,sqrt(m.fx*m.fx+m.fy*m.fy)) m.fx,m.fy=m.fx/l,m.fy/l
        if B.passable(m.x,m.y) then
          local x,y=m.x,m.y
          B.wade(m,ux*v*dt,uy*v*dt)
          e.stuck=(m.x-x)^2+(m.y-y)^2<(v*dt*.3)^2 and (e.stuck or 0)+dt or 0
          if e.stuck>.5 then m.x,m.y,e.stuck=m.x+ux*.8,m.y+uy*.8,0 end
        else m.x,m.y=m.x+ux*v*dt,m.y+uy*v*dt end
        m.z=World.z(m.x,m.y) m.moving=.12 B.sinks(m,dt)
        if rnd()<dt*9 then G.burst(m.x-ux*.5,m.y-uy*.5,m.z+2,1,170,180,150,1) end
      end
    end
  end
  if r.t>200 then Q.endRace(3,nil,true) end
end
-- The tiles in one second of the first rival, before his skill. He needs 46 to 50 seconds. A clean ride with 8 directions needs 42, and a ride without a gallop needs 52.
Q.pace=8.9
function Q.ranking() local r=Q.race local p=1 for _,e in ipairs(r.riders) do if e.done or e.gate>r.gate then p=p+1 elseif e.gate==r.gate then local g=Q.gateAt(r.gate) if (e.m.x-g[1])^2+(e.m.y-g[2])^2<(G.hero.x-g[1])^2+(G.hero.y-g[2])^2 then p=p+1 end end end return p end

function Q.game(g,kit)
  G,World,X,face,speak,pick,walk=g,C.World,C.X,kit.face,kit.speak,kit.pick,kit.walk
  G.on('update',function(dt) hunting(dt) feasting(dt) racing(dt) end)
  local sign=C.offer('Read the sign',function() Q.readSign() end)
  local give=C.offer('Give food',function() G.open('reedpot') end)
  local dance=C.offer('Dance',function() Q.dance() end)
  C.offers[#C.offers+1]=function(h,offer)
    local k,n=Q.hunt()
    if k and n<4 then local s=Q.place().signs[n] local d=(h.x-s[1])^2+(h.y-s[2])^2 if d<4 then sign.x,sign.y=s[1],s[2] offer(sqrt(d)*.4-1,s[1],s[2],sign) end end
    local p=C.P.fire
    if Q.feast then local d=(h.x-p[1])^2+(h.y-p[2])^2 if d<30 and not h.mount then dance.x,dance.y=p[1],p[2] offer(.05,p[1],p[2],dance) end end
  end
  C.useThing('reed_pot',function() if T.friend() then G.open('reedpot') else G.say('Mesha looks at you and holds the lid.',C.PALE) end end,'Look into the pot')
  G.on('save',function(s,h)
    -- A save in a race keeps no lent lizard and no rider.
    if Q.race and Q.race.lent then s.hero.mount=nil local x,y=C.P.penGate[1]-1,C.P.penGate[2] s.hero.x,s.hero.y=x,y end
  end)
  C.onFresh[#C.onFresh+1]=function() party,beasts={},{} Q.feast,Q.race=nil,nil shown=nil G.hero.meek=nil potThing() end
end
return Q
