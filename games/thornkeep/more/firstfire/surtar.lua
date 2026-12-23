-- The fight in The Hearth.
--   Phase 1   Surtar fights on the ground with the sword and the chain. Sometimes he throws the sword, and then he calls it back.
--   Phase 2   Below 65 percent he flies from side to side behind the hero, burns lines into the floor and throws the sword. Two bolts of the ballistas bring him
--             down, and a rider reaches him in the air. Without both, he comes down by himself after 24 seconds.
--   Phase 3   Below 35 percent the floor burns. Two of eight places stay cool, and their pillars shine before the fire comes.
--   Winches   Each one binds one arm for a time. With both arms bound he cannot strike, and each blow of the hero pushes him to the hearth.
-- Nobody locks the hall. When the hero is away for 12 seconds, Surtar sits down again and has his full health.
local S={}
local floor,min,max,abs,sqrt,sin,cos,pi,atan2=math.floor,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.pi,math.atan2
local rnd=math.random
S.HIGH=42                  -- The height of his flight in pixels.
S.BIND,S.BOTH,S.COOL=20,9,16 -- The seconds of one bound arm, of two bound arms, and until a winch is ready again.
S.LOAD=8                   -- The seconds until a ballista is ready again.
S.AIR,S.LAND=24,11         -- The longest flight, and the time on the ground after it.
S.DOWN=6.5                 -- The seconds on his knees after a fall.
S.RING,S.COLD=8.5,2.25     -- The circle of the eight places, and the radius of a cool place, in tiles.
S.STEP={calm=3.6,show=2.7,burn=2.4}
S.lines={}                 -- Burning lines in the floor: x, y, dx, dy, long, half and t.
S.bolts={}                 -- The bolts of the ballistas in the air.
S.arms,S.cool={0,0},{0,0}
S.loads,S.shot={0,0,0},{0,0,0}
S.floor={s=nil,t=0,safe=1,n=0}

-- What the rows in more/firstfire.lua ask.
-- Winch 1 binds the arm of the sword, and winch 2 the arm of the chain.
function S.armed(m) return not S.sword and not S.throwT and S.arms[1]<=0 end
function S.free(m) return S.arms[2]<=0 end
function S.plates(m) S.G.shake=1 m.extra=min(2,(m.phase or 1)-1)+(S.sword and 4 or 0) S.G.sound('ff_plate',m) S.G.burst(m.x,m.y,m.z+60,40,255,150,60,3.6) end
function S.low(m) for _,q in ipairs(m.deed and m.deed.marks or {}) do q.hit.ground=true end end

function S.game(G,kit,P)
  local C,K=P.rules.core,P.rules.court
  local World,X,q=C.World,require 'data',C.q
  local flag,set,hint=C.flag,C.set,C.hint
  local row=X.creatures.surtar
  S.G=G
  local cx,cy=q.hearth.x,q.hearth.y
  S.places={}
  for i=1,8 do local a=(i-.5)*pi/4 S.places[i]={x=cx+cos(a)*S.RING,y=cy+sin(a)*S.RING} end
  local function mean(m) return (m.def.lo+m.def.hi)/2 end
  function S.inside(e,pad) return (e.x-cx)^2+(e.y-cy)^2<(q.hearth.r+(pad or 1))^2 end
  function S.lord() for i=1,#G.mobs do local m=G.mobs[i] if m.mob=='surtar' and not m.dead then return m end end end
  local function plate(m) m.extra=min(2,(m.phase or 1)-1)+(S.sword and 4 or 0) end

  -- The sword on its own way ----------------------------------------------------------------------------------------
  local function drop() if S.sword then C.leave(S.sword.e) S.sword=nil end end
  local function clear()
    drop()
    for i=#S.lines,1,-1 do S.lines[i]=nil end
    for i=#S.bolts,1,-1 do S.bolts[i]=nil end
    S.arms[1],S.arms[2],S.cool[1],S.cool[2]=0,0,0,0
    S.loads[1],S.loads[2],S.loads[3]=0,0,0
    S.floor.s,S.floor.t,S.floor.n=nil,0,0
  end
  S.clear=clear
  -- He throws the sword to the place of the hero. It flies for the last part of the time of its mark, and it stays in the floor.
  function S.throw(m,t)
    local z=G.mark('circle',t.x,t.y,{r=2.1,time=1.7,dmg=mean(m)*1.6,kind='fire',source=m,track=t,hit={push=1.4,throw=true}})
    z.heavy=true
    G.act(m,'throw',2,1,m.air and {move=true} or nil) G.sound('ff_sword',m)
    S.throwT,S.throwZ=1,z
  end
  local function loose(m)
    local z=S.throwZ
    local e=C.actor('surtar_sword',m.x,m.y,{glide=1,air=(m.air or 0)+60,shadow=2,fx=1,fy=0,light={255,140,54,96,fire=true}})
    S.sword={s='fly',e=e,t=0,z=z,x0=m.x,y0=m.y,h0=(m.air or 0)+60}
    plate(m)
  end
  function S.recall(m)
    local w=S.sword
    if not w or w.s~='stand' then return end
    G.act(m,'call',2,1,m.air and {move=true} or nil) G.act(w.e,'shake',1) G.sound('ff_chain',m)
    local dx,dy=m.x-w.e.x,m.y-w.e.y
    local l=max(.5,sqrt(dx*dx+dy*dy))
    G.mark('line',w.e.x,w.e.y,{r=min(16,l),half=.7,dx=dx/l,dy=dy/l,time=1,dmg=mean(m)*1.2,kind='fire',source=m,hit={push=1}})
    w.s,w.t='call',0
  end
  local function sword(m,dt)
    if S.throwT then
      S.throwT=S.throwT-dt
      if S.throwT<=0 then S.throwT=nil if not S.throwZ.out then loose(m) end end
    end
    local w=S.sword
    if not w then return end
    local e=w.e
    w.t=w.t+dt
    if w.s=='fly' then
      local u=min(1,w.t/.7)
      e.x,e.y=w.x0+(w.z.x-w.x0)*u,w.y0+(w.z.y-w.y0)*u e.z=World.z(e.x,e.y)
      e.air=w.h0*(1-u*u) e.lift=e.air
      local dx,dy=w.z.x-w.x0,w.z.y-w.y0 local l=max(.1,sqrt(dx*dx+dy*dy)) e.fx,e.fy=dx/l,dy/l
      if u>=1 then
        w.s,w.t,e.air,e.lift,e.glide='stand',0,nil,0,nil
        G.act(e,'land',.6) G.shake=min(1,G.shake+.3)
        hint('sword','His sword stands in the floor. Without it he has only the chain and his fists.')
      end
    elseif w.s=='stand' then if w.t>7.5 and (m.pose or 0)<=0 and not m.deed then S.recall(m) end
    elseif w.t>1 then
      if not w.x1 then w.x1,w.y1,e.glide,e.shadow=e.x,e.y,1,2 end
      local u=min(1,(w.t-1)/.4)
      e.x,e.y=w.x1+(m.x-w.x1)*u,w.y1+(m.y-w.y1)*u e.z=World.z(e.x,e.y)
      e.air=20+((m.air or 0)+50)*u e.lift=e.air
      local dx,dy=m.x-w.x1,m.y-w.y1 local l=max(.1,sqrt(dx*dx+dy*dy)) e.fx,e.fy=dx/l,dy/l
      if u>=1 then drop() plate(m) G.sound('ff_sword',m) end
    end
  end

  -- Fire in the floor ------------------------------------------------------------------------------------------------------------
  function S.scorch(x,y,dx,dy,long,t) if #S.lines>=5 then table.remove(S.lines,1) end S.lines[#S.lines+1]={x=x,y=y,dx=dx,dy=dy,long=long,half=.62,t=t or 6,all=t or 6} end
  local function inLine(l,x,y) local a,b=x-l.x,y-l.y local p,s=a*l.dx+b*l.dy,abs(b*l.dx-a*l.dy) return p>=0 and p<=l.long and s<l.half end
  -- True when the floor at x,y burns now.
  function S.burns(x,y)
    for i=1,#S.lines do if inLine(S.lines[i],x,y) then return true end end
    local f=S.floor
    if f.s~='burn' or (x-cx)^2+(y-cy)^2>q.hearth.r^2 then return false end
    for k=0,4,4 do local p=S.places[(f.safe-1+k)%8+1] if (p.x-x)^2+(p.y-y)^2<S.COLD^2 then return false end end
    return true
  end
  -- After the cleave, the floor keeps the line of the sword for a time.
  function S.cleaved(m) S.scorch(m.x+m.fx*2,m.y+m.fy*2,m.fx,m.fy,4,3.4) end
  function S.pull(m,t)
    if t~=G.hero or t.hp<=0 then return end
    local dx,dy=t.x-m.x,t.y-m.y
    local l=sqrt(dx*dx+dy*dy)
    if l<8.8 and l>2 and abs(dx*m.fy-dy*m.fx)<.9 and (t.roll or 0)<=0 then G.shove(t,-dx,-dy,l-1.9) G.word(t,'Pulled','ffb060') end
  end
  local function pattern(dt)
    local f=S.floor
    if not f.s then return end
    -- A chain on an arm takes his mind off the floor. No new fire starts until it breaks, so the hero has the time to cross the hall.
    if f.s=='calm' and (S.arms[1]>0 or S.arms[2]>0) then f.t=max(f.t,1.6) return end
    f.t=f.t-dt
    if f.t>0 then return end
    if f.s=='calm' then
      -- The next place is one or two steps away, so the hero can always reach it.
      f.s,f.t='show',S.STEP.show f.n=f.n+1
      f.safe=(f.safe-1+(rnd()<.5 and 1 or -1)*(f.n%3==0 and 2 or 1))%8+1
      for k=0,4,4 do local p=S.places[(f.safe-1+k)%8+1] G.sound('ff_glow',p) end
      hint('floor','Two pillars shine. The floor in front of them stays cool when the fire comes.')
    elseif f.s=='show' then f.s,f.t='burn',S.STEP.burn G.sound('ff_burn',G.hero) G.shake=min(1,G.shake+.35)
    else f.s,f.t='calm',S.STEP.calm end
  end
  local tick=0
  local function heat(dt)
    for i=#S.lines,1,-1 do local l=S.lines[i] l.t=l.t-dt if l.t<=0 then table.remove(S.lines,i) end end
    tick=tick-dt
    if tick>0 then return end
    tick=.4
    local h=G.hero
    if h.hp>0 and not h.shade and not S.up() and S.burns(h.x,h.y) then G.hurt(h,h.max*.045+4,nil,{magic=true,fire=5,soft=true,pure=true}) G.burst(h.x,h.y,h.z+4,6,255,150,60,1.6) end
    for i=#G.mobs,1,-1 do local m=G.mobs[i] if m and m.pet and not m.dead and S.burns(m.x,m.y) then G.hurt(m,m.max*.02+1,nil,{soft=true,pure=true}) end end
  end
  function S.up() return P.rules.saddle.up_there() end

  -- Winches and ballistas -------------------------------------------------------------------------------------------------------
  local function index(l,f) for i=1,#l do if l[i].x==f.tx and l[i].y==f.ty then return i end end return 1 end
  function S.winch(f,work,deny)
    local i=index(q.winches,f)
    local m=S.lord()
    if not m then return G.say('The chain on the drum is as thick as an arm. It waits for one.') end
    if S.arms[i]>0 then return G.say('The chain is tight.') end
    if S.cool[i]>0 then return deny('The drum is hot. It is ready in '..math.ceil(S.cool[i])..' seconds.') end
    if m.air then return deny('He is in the air. The chain does not reach him.') end
    local k=0
    work(.42,function()
      k=k+1
      G.sound('ff_wheel',{x=f.tx+.5,y=f.ty+.5})
      if k<3 then return true end
      if m.dead or m.air or (m.x-f.tx)^2+(m.y-f.ty)^2>14^2 then deny('The chain finds nothing.') S.cool[i]=4 return false end
      S.arms[i]=S.BIND
      G.sound('ff_chain',m) G.word(m,i==1 and 'Sword arm' or 'Chain arm','ffda48') G.shake=min(1,G.shake+.25)
      if S.arms[3-i]>0 then
        S.arms[1],S.arms[2]=S.BOTH,S.BOTH
        G.stopDeed(m) m.wind,m.pose=nil,0 m.hold='bound'
        G.sound('ff_plate',m) G.word(m,'Bound','ffda48')
        G.say('Both arms are bound. Each blow pushes him back to the hearth.',C.GOLD)
      else hint('winch','One arm is bound, and the floor stays cool. The other winch stands across the hall. Bind both arms, and push him back.') end
      return false
    end,{still=true})
  end
  function S.shoot(f,work,deny)
    local i=index(q.ballistas,f)
    local m=S.lord()
    if S.loads[i]>0 then return deny('It needs '..math.ceil(S.loads[i])..' seconds more for the next bolt.') end
    if not m or m.intro then return G.say('An old weapon against wings. Somebody oiled it every day.') end
    work(.45,function()
      S.loads[i],S.shot[i]=S.LOAD,.5
      G.sound('ff_shot',{x=f.tx+.5,y=f.ty+.5})
      if not m.dead then S.bolts[#S.bolts+1]={x0=f.tx+.5,y0=f.ty+.5,x=f.tx+.5,y=f.ty+.5,t=0,time=.5,m=m,z=24} end
      return false
    end,{still=true})
  end
  local function shafts(dt)
    for i=1,3 do if S.loads[i]>0 then S.loads[i]=max(0,S.loads[i]-dt) if S.loads[i]==0 then G.sound('ff_link',{x=q.ballistas[i].x,y=q.ballistas[i].y}) end end S.shot[i]=max(0,S.shot[i]-dt) end
    for i=#S.bolts,1,-1 do
      local b=S.bolts[i]
      b.t=b.t+dt
      local u=min(1,b.t/b.time)
      local m=b.m
      b.x,b.y=b.x0+(m.x-b.x0)*u,b.y0+(m.y-b.y0)*u
      b.z=24+((m.air or 0)+50-24)*u
      if u>=1 then
        table.remove(S.bolts,i)
        if not m.dead then
          G.hurt(m,m.air and 105 or 60,G.hero,{pierce=true})
          G.shake=min(1,G.shake+.3) G.sound('ff_plate',m) G.burst(m.x,m.y,m.z+(m.air or 0)+50,24,255,190,100,3)
          if m.air and not m.dead then
            m.pins=(m.pins or 0)+1
            if m.pins>=2 then S.fall(m) else G.word(m,'Hit','ffda48') G.act(m,'flinch',.5,nil,{move=true}) end
          end
        end
      end
    end
  end

  -- The flight of the second phase ------------------------------------------------------------------------------------------------
  function S.fall(m)
    if not m.sky then return end
    m.sky.s,m.sky.t,m.sky.from='fall',0,m.air or 0
    -- What he began in the air ends with the fall.
    for i=#G.zones,1,-1 do if G.zones[i].source==m then G.unmark(G.zones[i]) end end
    S.throwT=nil
    m.pins=0
    G.act(m,'flinch',.5,nil,{move=true}) G.voice(m,'hurt',1,true)
    G.say('He falls!',C.GOLD)
  end
  local function takeOff(m)
    m.sky={s='up',t=0,air=0,a=rnd()*6,n=0,next=2.4}
    m.wind,m.back,m.pins=nil,nil,0
    G.act(m,'takeoff',1.2,nil,{move=true}) G.sound('ff_wings',m)
    hint('air','He flies. The three ballistas of the hall were made for this. Two bolts bring him down.')
  end
  local function flight(m,dt)
    local s,h=m.sky,G.hero
    s.t=s.t+dt
    m.stun,m.root,m.slow=0,0,0
    if s.s=='up' then
      m.air=S.HIGH*min(1,s.t/1.2)^1.4
      if s.t>=1.2 then s.s,s.t='round',0 end
      return true
    elseif s.s=='fall' then
      local u=min(1,s.t/.55)
      m.air=s.from*(1-u*u)
      if u>=1 then
        m.air=nil m.sky=nil m.kneels=S.DOWN m.hold='kneel' m.groundT=S.LAND
        G.shake=1 G.sound('fallbig',m) G.burst(m.x,m.y,m.z+4,40,220,180,150,3)
        G.word(m,'Down','ffda48')
      end
      return true
    elseif s.s=='land' then
      local u=min(1,s.t/1.2)
      m.air=S.HIGH*(1-u*u)
      if u>=1 then m.air=nil m.sky=nil m.groundT=S.LAND G.shake=min(1,G.shake+.4) G.sound('fallbig',m) end
      return true
    end
    s.air=s.air+dt
    m.air=S.HIGH+4*sin(G.time*2)
    G.face(m,h.x,h.y)
    -- He hangs in the air while he strikes.
    if (m.pose or 0)<=0 then
      -- He stays on the far side of the hero, first to the left and then to the right, so that the whole body fits into the picture.
      s.a=s.a+dt*.55
      local k=sin(s.a)
      local x,y=h.x-1.25-1.9*k,h.y-1.25+1.9*k
      local u,v=x-cx,y-cy
      local far=sqrt(u*u+v*v)
      if far>9.6 then x,y=cx+u*9.6/far,cy+v*9.6/far end
      local dx,dy=x-m.x,y-m.y
      local l=sqrt(dx*dx+dy*dy)
      if l>.05 then local k=min(1,4.6*dt/l) m.x,m.y=m.x+dx*k,m.y+dy*k m.z=World.z(m.x,m.y) m.moving=.12 end
      s.flapT=(s.flapT or 0)-dt
      if s.flapT<=0 then s.flapT=1.1 G.sound('ff_wings',m) end
    end
    if h.hp<=0 or h.shade or not S.inside(h,1) then return true end
    s.next=s.next-dt
    if s.air>S.AIR and (m.pose or 0)<=0 then s.s,s.t='land',0 G.act(m,'land',1.2,nil,{move=true}) return true end
    if s.next<=0 and (m.pose or 0)<=0 then
      s.n=s.n+1
      if s.n%3==2 and not S.sword and not S.throwT then s.next=3 S.throw(m,h)
      else
        s.next=2.7
        local dx,dy=h.x-m.x,h.y-m.y
        local l=max(.1,sqrt(dx*dx+dy*dy)) dx,dy=dx/l,dy/l
        -- The line runs from his feet through the hero to the wall.
        local far=1 while far<14 and (m.x+dx*far-cx)^2+(m.y+dy*far-cy)^2<(q.hearth.r-.6)^2 do far=far+.5 end
        local x,y=m.x,m.y
        G.act(m,'breath',2.1,1.3,{move=true}) G.sound('breath',m)
        local z=G.mark('line',x,y,{r=far,half=.8,dx=dx,dy=dy,time=1.45,dmg=mean(m)*1.35,kind='fire',source=m,hit={ground=true},fn=function(z) S.scorch(z.x,z.y,z.dx,z.dy,z.r,6.5) end})
        z.breath={2.4,60+S.HIGH}
      end
    end
    return true
  end

  -- The whole fight -----------------------------------------------------------------------------------------------------------------
  local function reset(m)
    clear()
    G.stopDeed(m)
    m.hp,m.phase,m.extra,m.sky,m.air,m.kneels,m.turns,m.groundT=m.max,1,0,nil,nil,nil,nil,nil
    m.x,m.y=m.hx,m.hy m.z=World.z(m.x,m.y) m.target,m.met,m.intro,m.hold,m.awayT=nil,nil,true,'sit',0 m.fx,m.fy=.3,.95
    S.floor.s=nil
  end
  S.reset=reset
  row.update=function(m,dt)
    local h=G.hero
    -- Away from his hearth he is a plain foe with the blows of his row.
    if C.levelOf(m.x,m.y)~=6 then return false end
    if m.intro==nil then m.intro=true m.hold='sit' m.fx,m.fy=.3,.95 end
    local here=S.inside(h,1.5) and h.hp>0 and not h.shade
    if m.intro then
      m.hold='sit'
      if m.standT then
        m.standT=m.standT-dt
        m.hold=nil
        if m.standT<=0 then m.standT,m.intro=nil,false m.target,m.met,m.alert=h,true,60 m.ability=.6 m.throwAt=9 end
        return true
      end
      if here and G.dist(m,h)<12.4 or m.hp<m.max then
        m.standT=4 m.hold=nil G.act(m,'stand',4) G.sound('ff_rise',m) G.shake=.8
        G.say('Surtar, the First Fire, gets up.',C.FIRE)
      end
      return true
    end
    if not here then
      m.awayT=(m.awayT or 0)+dt
      if m.awayT>12 then reset(m) G.say('Surtar sits down again. The hall forgets the fight.',C.FIRE) return true end
    else m.awayT=0 end
    sword(m,dt)
    -- Both arms are bound.
    if S.arms[1]>0 and S.arms[2]>0 then
      m.hold='bound' m.wind=nil
      G.face(m,h.x,h.y)
      return true
    elseif m.hold=='bound' then m.hold=nil end
    if m.kneels then
      m.kneels=m.kneels-dt
      m.hold='kneel'
      if m.kneels<=0 then m.kneels,m.hold=nil,nil G.act(m,'roar',2,.6) end
      return true
    end
    if m.sky then return flight(m,dt) end
    if here and not m.target then m.target,m.alert=h,20 end
    -- The rows that open a phase come first.
    if m.turns then return false end
    local n=m.phase or 1
    if n==2 then
      m.groundT=(m.groundT or 0)-dt
      if m.groundT<=0 and not m.wind and (m.pose or 0)<=0 and not S.sword and not S.throwT and S.arms[1]<=0 and S.arms[2]<=0 then takeOff(m) return true end
    end
    if n==3 then
      if not S.floor.s then S.floor.s,S.floor.t='calm',2 S.floor.safe=floor(atan2(h.y-cy,h.x-cx)/(pi/4))%8+1 end
      -- He starts no blow while the hero looks for the cool place.
      if S.floor.s=='show' then m.ability=max(m.ability or 0,.3) end
    end
    if (m.pose or 0)>0 or m.wind or not m.target then return false end
    if n~=2 then
      m.throwAt=(m.throwAt or 9)-dt
      if m.throwAt<=0 and not S.sword and not S.throwT and S.arms[1]<=0 and S.arms[2]<=0 and here and G.dist(m,h)>3 and S.floor.s~='show' then m.throwAt=19+rnd()*5 G.face(m,h.x,h.y) S.throw(m,h) return true end
    end
    if S.throwT then return true end
    -- One bound arm makes him slow.
    if S.arms[1]>0 or S.arms[2]>0 then m.slow=max(m.slow or 0,.2) end
    return false
  end
  row.harm=function(m,amount,source,o)
    if m.intro and not o.pure then if not m.standT and source==G.hero then m.hp=m.hp-1 end return 0 end
    if S.arms[1]>0 and S.arms[2]>0 then
      amount=amount*1.3
      if source==G.hero and not o.soft and G.time>(m.pushT or 0) then
        m.pushT=G.time+.18
        local dx,dy=q.fire[1]+.5-m.x,q.fire[2]+.5-m.y
        local l=sqrt(dx*dx+dy*dy)
        if l>.1 then World.move(m,dx/l*1.15,dy/l*1.15,m.r) m.z=World.z(m.x,m.y) G.sound('thump',m) G.burst(m.x,m.y,m.z+3,10,255,170,80,1.8) end
        if l<4 then
          -- The hearth takes back a part of what it gave.
          S.arms[1],S.arms[2]=0,0 S.cool[1],S.cool[2]=S.COOL,S.COOL m.hold=nil
          m.kneels=3.4 G.act(m,'flinch',.5) G.shake=1 G.flash=.12 G.sound('ff_burn',m) G.sound('ff_plate',m)
          G.burst(m.x,m.y,m.z+50,60,255,210,120,4) G.word(m,'The hearth takes','ffda48')
          amount=amount+m.max*.08
        end
      end
      return amount
    end
    if m.kneels then return amount*1.25 end
    return amount
  end
  G.on('phase',function(m,n)
    if m.mob~='surtar' then return end
    m.kneels=nil if m.hold=='kneel' then m.hold=nil end
    if n==3 then
      if m.sky then m.sky.s,m.sky.t='land',.3 end
      G.say('The floor of the hall begins to glow. Look at the pillars.',C.FIRE)
    else G.say('The iron on his chest breaks, and his wings open.',C.FIRE) end
  end)
  G.on('update',function(dt)
    if C.level~=6 then if S.sword or #S.lines>0 or S.floor.s then clear() end return end
    for i=1,2 do
      if S.arms[i]>0 then S.arms[i]=S.arms[i]-dt if S.arms[i]<=0 then S.arms[i]=0 S.cool[i]=S.COOL local m=S.lord() if m then G.sound('ff_link',m) G.burst(m.x,m.y,m.z+50,12,255,220,150,2.4) end end
      elseif S.cool[i]>0 then S.cool[i]=max(0,S.cool[i]-dt) end
    end
    shafts(dt) pattern(dt) heat(dt)
  end)
  G.on('kill',function(m,source,mine)
    if m.mob~='surtar' then return end
    clear()
    m.extra,m.hold=3,nil
    if m.air then m.air,m.lift=nil,0 m.x,m.y=G.place(m.x,m.y,.5) m.z=World.z(m.x,m.y) end
    P.rules.dawn.fallen(m)
  end)
  G.on('ff_start',clear)
end

-- The scene of the speed test ------------------------------------------------------------------------------------------------
function S.trial(T,P)
  T.scene('surtar','Surtar in the third phase, with the sword, the lines and the burning floor',function()
    local G=require 'game'
    local World=require 'world'
    local C=P.rules.core
    local q=C.q
    T.cave(P.cave,6) T.alone() T.go(q.hearth.x+2,q.hearth.y+7)
    G.hero.won=true
    G.spawnT=0 G.update(1/60,0,0)
    local m
    for i=#G.mobs,1,-1 do local e=G.mobs[i] if e.mob=='surtar' then m=e elseif not e.pet then G.drop(e) table.remove(G.mobs,i) end end
    m=m or G.spawn('surtar',q.hearth.x,q.hearth.y)
    G.spawnT=1e9
    m.intro=false m.met,m.target=true,G.hero
    m.hp=m.max*.3 m.phase=3 m.extra=2
    local fight,at,n=T.fight(),0,0
    local plays={{'heavy',2,1},{'sweep',2,1},{'breath',2.2,1.2},{'wing',2,1},{'stomp',2,1},{'roar',2,.6}}
    return function(t)
      fight(t)
      G.hero.hp=G.hero.max m.hp=max(m.hp,m.max*.3)
      if t<at then return end
      at,n=t+2.4,n+1
      if #S.lines<4 then for i=1,2 do local a=n+i*1.6 S.scorch(q.hearth.x,q.hearth.y,cos(a),sin(a),11,7) end end
      local w=plays[n%#plays+1] if not m.deed then G.act(m,w[1],w[2],w[3]) end
      if not S.sword and not S.throwT then S.throw(m,G.hero) end
    end
  end)
end
return S
