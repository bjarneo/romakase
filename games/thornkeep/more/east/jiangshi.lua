-- The jiangshi: a stiff dead man who hops. A deep crouch warns of each hop. He finds the living by their breath, so a hero who stands
-- still is hard to find. Before the morning he goes back to his coffin. Red beans around the open coffin keep him outside, and at the
-- call of the rooster he falls for good.
-- m.east holds his state: c is his coffin, sx and sy the last place of the breath, drain the time of his grip.
local C=require 'more.east.core'
local R={}
local floor,min,max,sqrt,abs,sin,cos,pi=math.floor,math.min,math.max,math.sqrt,math.abs,math.sin,math.cos,math.pi
local rnd=math.random
local G,World,X
local HOP,CROUCH,FLY=2,.36,.36
R.HOP=HOP
R.RING=2.3                     -- He stops this far from the middle of a coffin with beans around it.
local HOME=4.55                -- From this hour of the sun on, he goes home.
local SIGHT=11
local earth={up=26,life=.6,fall=70}
R.coffins={}                   -- c: n, x and y of the middle, open, beans, m

-- The number of a night. It stays the same from noon to noon.
function R.night() return floor((G.clock+G.DAY/2)/G.DAY)+1 end
local function done(c) return C.flag(c.key)~=nil end
R.done=done
local function put(c,name) if World.name(World.at(c.x,c.y))~=name then World.set(floor(c.x),floor(c.y),name) end end
-- Return the open coffin beside the hero, when it has no beans yet.
function R.coffin(h)
  for _,c in ipairs(R.coffins) do if c.open and not c.beans and not done(c) and C.far(c,h)<4.4 then return c end end
end
function R.lay(c)
  local h=G.hero
  if G.count 'red_beans'<1 then G.say('You need Red Beans.',C.BAD) G.sound('deny') return false end
  if (h.beanT or 0)>G.time then return false end
  h.beanT=G.time+.8
  G.take('red_beans',1)
  G.act(h,'throw',.5) G.sound('elves_beans')
  c.beans,c.beanT=true,G.time
  C.set(c.bean,R.night())
  for i=0,17 do local a=i*pi/9 G.burst(c.x+cos(a)*1.7,c.y+sin(a)*1.7,World.z(c.x,c.y)+6,1,214,40,44,.5,{up=14,life=.6}) end
  G.say('Red beans lie around the coffin. He cannot go home now. Wait for the rooster.',C.GOLD)
  return true
end

-- His state ---------------------------------------------------------------------------------
local function state(m)
  local q=m.east
  if not q then
    q={hunt=0,searchT=0,sx=m.x,sy=m.y}
    m.east=q
    local best=900
    for _,c in ipairs(R.coffins) do local d=C.far(c,m) if d<best and not done(c) then best,q.c=d,c end end
    if q.c then q.c.m=m q.c.open=true put(q.c,'coffin_open') end
  end
  return q
end
local function going(q)
  if (q.homeT or 0)>G.time then return true end
  local s=C.hour()
  return q.c and s>HOME and s<5.5
end
R.going=going
local function thud(m) G.sound('east_thud',m,.8) G.burst(m.x,m.y,m.z+2,5,150,140,118,1.2,earth) end
local function free(m,q) q.drain,m.hold=nil,nil end
-- He falls for good. The hero gets the honour.
function R.fall(m)
  local q=state(m)
  if q.falling or m.dead then return end
  G.stopDeed(m) free(m,q)
  m.jump,m.hop,m.eastHop,m.wind,m.target,m.stun=nil,nil,nil,nil,nil,0
  m.z=World.z(m.x,m.y)
  q.falling=2.4
  G.act(m,'dawn',2.4)
  G.sound('east_rest',m)
end
local function fallen(m,q)
  local c=q.c
  if c then
    C.set(c.key,true) c.m=nil c.open,c.beans=false,false put(c,'coffin')
    C.set('rested',(C.flag 'rested' or 0)+1)
    if C.flag 'rested'==1 then C.hand(G.relic 'jade_cicada') end
    G.say('He rests now, and he stays at rest. The lid lies shut.',C.GOLD) G.sound('triumph')
    G.hero.fame=G.hero.fame+8
  end
  G.burst(m.x,m.y,m.z+10,26,226,214,170,1.8,{up=40,life=1.2,fall=-14})
  G.hurt(m,9999,G.hero,{pure=true,quiet=true,soft=true})
end

-- The rooster. The morning calls it, and so does the whistle.
function R.rooster(whistle)
  local h=G.hero
  for i=#G.mobs,1,-1 do
    local m=G.mobs[i]
    if m and m.def.stiff and not m.dead and C.far(m,h)<(whistle and 400 or 1e5) then
      local q=state(m)
      if not whistle or q.c and q.c.beans then R.fall(m)
      else q.homeT=G.time+16 m.target=nil free(m,q) G.act(m,'shy',.9) G.word(m,'!','ffe0a0') end
    end
  end
end
local function whistle(it,h)
  if (h.eastWhistle or 0)>G.time then G.sound('deny') G.say('The whistle needs a moment.',C.BAD) return false end
  h.eastWhistle=G.time+12
  G.act(h,'whistle',.8,nil,{move=true})
  G.sound('east_rooster',h)
  R.rooster(true)
  C.once('whistled','It sounds like a real rooster. The dead look at the sky.')
  return true
end

-- His mind -------------------------------------------------------------------------------------
local function drain(m,q,dt)
  local h=G.hero
  q.drain=q.drain-dt
  local t=q.prey
  if q.drain<=0 or t.dead or t==h and (h.shade or h.rollX) or G.dist(m,t)>2.1 then free(m,q) m.cool=.6 return true end
  G.face(m,t.x,t.y)
  q.sip=q.sip-dt
  if q.sip<=0 then
    q.sip=.4
    local n=(m.def.lo+m.def.hi)*.17
    local got=G.hurt(t,n,m,{magic=true,pure=true,quiet=true,soft=true})
    if got>0 then m.hp=min(m.max,m.hp+got) if t==h then h.stam=max(0,h.stam-13) end end
    G.sound('east_breath',m,.8)
  end
  if t==h then t.root=max(t.root or 0,.12) end
  if rnd()<dt*26 then
    local u=rnd()
    G.burst(t.x+(m.x-t.x)*u,t.y+(m.y-t.y)*u,t.z+26+8*u,1,206,236,240,.25,{up=6,life=.4,fall=-6})
  end
  return true
end
-- No hop of a man who goes home ends inside the ring of beans.
local ring
local function outside(x,y) return (x-ring.x)^2+(y-ring.y)^2>=(R.RING-.3)^2 end
-- At a coffin with beans he hops from one side to the other and hides his face.
local function barred(m,q)
  C.once('barred','He stands before the beans and cannot take one step more.')
  if not q.barred then q.barred=true G.word(m,'Beans','ff8a7a') end
  q.turn=-(q.turn or 1)
  if rnd()<.45 then G.act(m,'shy',1.3) return end
  local c=q.c
  ring=c
  local a=math.atan2(m.y-c.y,m.x-c.x)+q.turn*.8
  if not C.hop(m,c.x+cos(a)*(R.RING+.25),c.y+sin(a)*(R.RING+.25),1.4,CROUCH,.3,12,outside) then G.act(m,'shy',1.3) end
end
-- A stone or a tree can stand in his way. steps holds the number of steps from each tile near the coffin to the coffin, and his
-- hops then go down these numbers. The search runs once for a way home.
local WIDE=13
local function search(c,r)
  local x0,y0,n=floor(c.x)-WIDE,floor(c.y)-WIDE,WIDE*2+1
  local steps,list,a={},{WIDE*n+WIDE},1
  steps[list[1]]=0
  while list[a] do
    local i=list[a] a=a+1
    local x,y=i%n,floor(i/n)
    for k=0,3 do
      local u,v=x+(k==0 and 1 or k==1 and -1 or 0),y+(k==2 and 1 or k==3 and -1 or 0)
      local j=v*n+u
      if u>=0 and v>=0 and u<n and v<n and not steps[j] and World.clear(x0+u+.5,y0+v+.5,r) then steps[j]=steps[i]+1 list[#list+1]=j end
    end
  end
  return steps
end
local function around(m,q,far,ok)
  local c=q.c
  local x0,y0,n=floor(c.x)-WIDE,floor(c.y)-WIDE,WIDE*2+1
  q.steps=q.steps or search(c,m.r)
  local function at(x,y) local u,v=floor(x)-x0,floor(y)-y0 return u>=0 and v>=0 and u<n and v<n and q.steps[v*n+u] or nil end
  local best,bx,by=at(m.x,m.y) or 1e9
  for k=0,15 do for l=2,1,-1 do
    local a=k*pi/8
    local x,y=m.x+cos(a)*far*l/2,m.y+sin(a)*far*l/2
    local d=at(x,y)
    if d and d<best and World.clear(x,y,m.r) then best,bx,by=d,x,y end
  end end
  return bx and C.hop(m,bx,by,far,CROUCH*.8,FLY,18,ok)
end
local function gohome(m,q)
  local c=q.c
  local d=sqrt(C.far(m,c))
  m.target=nil
  if c.beans and d<R.RING+.9 then barred(m,q) return end
  q.barred=nil
  -- After two hops without a gain he looks for a way around. When there is none, he is home after 14 tries.
  if not q.best or d<q.best-.25 then q.best=d if (q.tries or 0)<2 then q.tries=0 end else q.tries=(q.tries or 0)+1 end
  if d<1.75 or q.tries>14 then
    C.remove(m)
    c.m,c.open=nil,false put(c,'coffin')
    G.sound('east_lid',c) G.burst(c.x,c.y,World.z(c.x,c.y)+8,12,150,136,110,1.4,earth)
    if C.near(c.x,c.y,14) then G.say('The lid falls shut. He is home before the morning.',C.PALE) end
    return
  end
  -- The end of a hop never lies inside the ring of beans.
  local far=c.beans and max(.4,min(HOP,d-R.RING-.2)) or HOP
  ring=c
  local ok=c.beans and outside or nil
  if q.tries>1 and around(m,q,far,ok) then return end
  if not C.hop(m,c.x,c.y,far,CROUCH*.8,FLY,18,ok) then G.act(m,'search',.7) end
end
function R.update(m,dt)
  local q=state(m)
  if q.falling then
    q.falling=q.falling-dt
    m.target=nil
    if q.falling<=0 then q.falling=nil fallen(m,q) end
    return true
  end
  if q.drain then return drain(m,q,dt) end
  local air,landed=C.hopping(m,dt)
  if air then return true end
  if landed then thud(m) end
  if m.pose>0 then return true end
  local h=G.hero
  if q.c and going(q) then gohome(m,q) return true end
  q.best,q.tries,q.steps=nil,nil,nil
  local d=G.dist(m,h)
  local prey=G.hostile(m,h) and not G.aloft(h)
  -- A breath comes through the grass, but not through a wall.
  local finds=prey and (d<1.15 or not C.hushed() and d<SIGHT*(h.sneak and .5 or 1) and World.sight(m.x,m.y,h.x,h.y))
  local other=q.foe
  if other and (other.dead or other.gone or G.dist(m,other)>8 or not G.hostile(m,other)) then other,q.foe=nil,nil end
  if finds then
    q.sx,q.sy,q.hunt=h.x,h.y,G.time+7
    if m.target~=h then m.target=h m.met=true G.voice(m,'call') end
  elseif m.target==h then
    m.target=nil
    if prey and d<SIGHT and C.hushed() then
      G.word(m,'?','b8d8f0') G.act(m,'search',1.1) G.sound('east_sniff',m)
      C.once('hushed','He stops and smells the air. While you stand still, he cannot find your breath.')
      return true
    end
  end
  local t=m.target==h and h or other
  if t then
    m.target=t
    local near=G.dist(m,t)
    if (m.after or 0)>0 then return true end
    if m.cool<=0 and G.wantDeed(m,t,near,dt) then return true end
    if near<1.35 then G.face(m,t.x,t.y) return true end
    if not C.hop(m,t.x,t.y,min(HOP,near-.7),CROUCH,FLY,18) then G.face(m,t.x,t.y) end
    return true
  end
  if q.hunt>G.time and (q.sx-m.x)^2+(q.sy-m.y)^2>1.2 then
    if C.hop(m,q.sx,q.sy,HOP,CROUCH,FLY,18) then return true end
    q.hunt=0
  end
  q.searchT=q.searchT-dt
  if q.searchT<=0 then
    q.searchT=1.2+rnd()*2.6
    if rnd()<.4 then G.act(m,'search',1.1) if d<9 then G.sound('east_sniff',m) end
    else
      local a=rnd()*2*pi
      local x,y=m.hx+cos(a)*4*rnd(),m.hy+sin(a)*4*rnd()
      C.hop(m,x,y,HOP,CROUCH,FLY,16)
    end
  end
  return true
end
function R.harm(m,n,source)
  local q=state(m)
  if q.falling then return n>=9999 and n or 0 end
  if q.drain and source then free(m,q) m.cool=1 G.word(m,'Free','9ae05a') end
  if source and source~=G.hero then q.foe=source elseif source==G.hero then q.sx,q.sy,q.hunt=G.hero.x,G.hero.y,G.time+7 end
  return n
end
-- A hero who throws beans at him gets a moment of peace.
local function beaned(m)
  local q=state(m)
  G.stopDeed(m) free(m,q)
  m.target,q.hunt=nil,0
  G.word(m,'Beans','ff8a7a')
  G.hurt(m,8,G.hero,{pure=true,quiet=true})
  if m.dead then return end
  m.target,q.hunt=nil,0
  m.stun=0 G.act(m,'shy',1.8)
  m.cool=2
end
local function grip(m,t)
  local k=m.deed and m.deed.marks[1]
  if not k or t.dead or t==G.hero and (t.shade or (t.roll or 0)>0) or not G.inMark(k,t.x,t.y,.1) then return end
  local q=state(m)
  q.drain,q.sip,q.prey=1.9,.1,t
  m.hold='drain'
  if t==G.hero then C.once('drained','He drinks your breath. Strike him, and his hands open.',C.BAD) end
end

function R.data(X,kit)
  local mob=kit.mob
  local light={214,255,150,34}
  local function row(id,name,hp,lo,hi,ar,gold,o)
    o.dead,o.stiff,o.voice,o.light,o.update,o.harm,o.beans,o.folk=true,true,'jiangshi',light,R.update,R.harm,beaned,true
    mob(id,name,hp,lo,hi,ar,2,1.4,1.7,SIGHT,gold,'foe',o)
    X.creatures[id].deeds={
      {id='hop',act='leap',form='circle',from='target',r=1.1,leap=24,time=.95,rest=.45,wait=4,near=1.7,far=4.4,dmg=1.35,push=.6,share=1.4},
      {id='grab',act='grab',form='cone',r=1.9,half=.5,kind='shadow',time=.8,rest=.35,wait=6,far=1.8,dmg=.35,hit={slow=false},land=grip},
      {id='arms',act='heavy',form='circle',from='ahead',r=1.05,time=.96,rest=.5,wait=4,far=1.9,dmg=1.2,push=.8},
      {id='sweep',act='sweep',form='cone',r=2.1,half=.95,cut=1,time=.91,rest=.5,wait=5,far=1.9,dmg=1,push=.6}}
  end
  row('jiangshi','Jiangshi',132,11,18,7,34,{size=2,xp=58,drops={{'bonedust',1,3},{'silk',1,1,.2}}})
  row('jiangshi_old','Old Jiangshi',218,15,23,10,95,{size=3,xp=118,pitch=.84,gear=.4,drops={{'bonedust',2,4},{'sapphire',1,1,.4}}})
  kit.add('jade_cicada','Cicada of Jade','jade_cicada','jewel',620,.1,{slot='charm',named=true,fixed={hp=20,regen=3,ward=4},text='It lay under his tongue. It keeps a last breath for you.'})
  kit.add('rooster_whistle','Rooster Whistle','rooster_whistle','use',90,.2,{text='Blow it. Whoever fears the morning goes home at once.'})
  X.items.rooster_whistle.use=whistle
end
function R.game(g)
  G,World,X=g,C.World,C.X
  for n,q in ipairs(C.P.coffins) do R.coffins[n]={n=n,x=q.x+.5,y=q.y+.5,key='coffin'..n,bean='beans'..n,mob=q.mob} end
  -- He is there in the night until he goes home, and one who fell in this night does not come back before the next one.
  G.gates.east_dead=function(s)
    local h=C.hour()
    if not (h>20.5 or h<HOME-.35) then return false end
    local best,c=900
    for _,k in ipairs(R.coffins) do local d=(k.x-s.x)^2+(k.y-s.y)^2 if d<best then best,c=d,k end end
    return c and not done(c) and c.slain~=R.night() and not (c.m and not c.m.dead and not c.m.gone)
  end
  G.on('spawn',function(m) if m.def.stiff and m.spawner then state(m) end end)
  G.on('kill',function(m)
    if not m.def.stiff then return end
    local q=m.east
    local c=q and q.c
    if not c or done(c) then return end
    c.m,c.slain=nil,R.night()
    if c.beans then C.set(c.key,true) C.set('rested',(C.flag 'rested' or 0)+1) c.open,c.beans=false,false put(c,'coffin') if C.flag 'rested'==1 then C.hand(G.relic 'jade_cicada') end G.say('His way back is closed. He rests for good.',C.GOLD)
    else C.once('slain','He lies still, but his coffin is open. The next night calls him again.',C.PALE) end
  end)
  local slow,dawn=0,nil
  R.reset=function() slow,dawn=0,nil end
  G.on('update',function(dt)
    slow=slow-dt
    if slow>0 then return end
    slow=.3
    -- The hour passes the sunrise while the hero is awake or asleep.
    local s,night=C.hour(),R.night()
    local dark=s>20.5 or s<5.5
    if dawn==nil then dawn=dark and night or false end
    if dark then dawn=night
    elseif dawn then
      local last=dawn
      dawn=false
      local h=G.hero
      local close
      for _,c in ipairs(R.coffins) do if C.far(c,h)<900 then close=c end end
      if close and h.y<C.LAND then G.sound('east_rooster',{x=close.x+6,y=close.y-8},1,1,60) if not h.shade then G.say('A rooster calls. The night is over.',C.PALE) end end
      R.rooster()
      for _,c in ipairs(R.coffins) do
        -- The hero was far away or asleep. The beans did their work without him.
        if C.flag(c.bean)==last and not done(c) and not (c.m and not c.m.dead and not c.m.gone) then
          C.set(c.key,true) C.set('rested',(C.flag 'rested' or 0)+1) c.beans=false
          if C.flag 'rested'==1 then C.hand(G.relic 'jade_cicada') end
          G.say('The rooster called, and a stiff man fell before his beans. He rests for good.',C.GOLD)
        end
        C.set(c.bean,nil)
        c.beans=false
      end
    end
    for _,c in ipairs(R.coffins) do
      if c.m and (c.m.dead or c.m.gone) then c.m=nil end
      if not done(c) then
        c.beans=C.flag(c.bean)==night
        c.open=dark or c.m and true or false
        if s>HOME+.35 and s<5.5 and not c.m and not c.beans then c.open=false end
      else c.open,c.beans=false,false end
      if C.far(c,G.hero)<2500 then put(c,c.open and 'coffin_open' or 'coffin') end
    end
  end)
  C.acts.coffin={r=2.3,wide=.7,label='Look inside',able=function(h,q)
    local c=R.coffins[q.n]
    q.offer.label=c.open and not c.beans and G.count 'red_beans'>0 and 'Lay red beans' or c.open and 'Look inside' or 'Listen'
    return true
  end,use=function(f)
    local c=R.coffins[f.find.n]
    if c.open and not c.beans and G.count 'red_beans'>0 then R.lay(c) return end
    C.set('coffin_seen',true)
    if done(c) then G.say('It is quiet in there. It is a good quiet.',C.PALE)
    elseif c.beans then G.say('Red beans lie around the coffin. Now wait for the rooster.',C.PALE)
    elseif c.open then G.say('The coffin is empty and cold. Somebody counted small red beans on its lid, and stopped at three.',C.PALE)
    else G.say('Nobody breathes in there. Something scratches the lid from the inside.',C.PALE) G.sound('east_scratch',c) end
  end}
end
function R.fresh()
  for _,c in ipairs(R.coffins) do c.m,c.slain,c.open,c.beans=nil,nil,false,false end
  if R.reset then R.reset() end
end
return R
