-- The rules of the court.
--   Bale Guard    His shield stops each blow from the front. He turns slowly, and after each blow of his the shield is down for a time.
--   Gloam Lord    The dark takes three quarters of each blow, and it closes his wounds. In the light he burns and loses arms.
--                 He puts the bowls of the hall out, and the hero lights them again.
--   Ash Priest    He raises each fallen daemon once. A hard hit breaks his prayer, and with him all raised ones fall.
--   Balewings     They fly between the pillars, dive at the hero and stand on the ground for a moment. In the air they fight a rider.
local K={}
local floor,min,max,abs,sqrt,sin,cos,pi,atan2=math.floor,math.min,math.max,math.abs,math.sqrt,math.sin,math.cos,math.pi,math.atan2
local rnd=math.random
K.TURN,K.OPEN,K.FRONT=1.5,2.1,1.15   -- The turn of a guard in radians for each second, the seconds with the shield down, and half of the angle that it covers.
K.DARK,K.HEAL=.25,5        -- The part of a blow that reaches the Gloam Lord in the dark, and the health that he gets there in a second.
K.LIGHT=5.2               -- A burning bowl reaches him over this many tiles.
K.BREAK=30                 -- So much damage ends the prayer of a priest.
K.HIGH=46                  -- The height of a balewing in the air, in pixels.
K.GROUND=2.6               -- The seconds that a balewing stands after a dive.

function K.game(G,kit,P)
  local C=P.rules.core
  local World,X,q=C.World,require 'data',C.q
  local flag,hint=C.flag,C.hint
  local rows=X.creatures
  local function wrap(a) return (a+pi)%(2*pi)-pi end
  -- Turn a body toward an angle. Return what is left.
  local function turn(m,a,k)
    local f=atan2(m.fy,m.fx)
    local d=wrap(a-f)
    f=f+max(-k,min(k,d))
    m.fx,m.fy=cos(f),sin(f)
    return abs(wrap(a-f))
  end
  K.turn=turn
  local function to(m,t) return atan2(t.y-m.y,t.x-m.x) end

  -- Bale Guard ------------------------------------------------------------------------------------------------
  function K.front(m,x,y) return abs(wrap(atan2(y-m.y,x-m.x)-atan2(m.fy,m.fx)))<K.FRONT end
  local guard=rows.bale_guard
  local pace={0,0}
  guard.update=function(m,dt)
    if m.openT then
      -- The shield is down. He is slow to lift it.
      m.openT=m.openT-dt
      m.hold='open'
      if m.openT<=0 then m.openT=nil m.hold='guard' end
      return true
    end
    m.hold='guard'
    if m.lastBlow then m.openT,m.lastBlow=K.OPEN,nil return true end
    m.think=m.think-dt
    local h=G.hero
    if m.think<=0 then
      m.think=.3
      local d=G.dist(m,h)
      local near=h.hp>0 and not h.shade and World.together(m.x,m.y,h.x,h.y) and d<(m.target==h and 17 or m.def.sight*(h.sneak and .5 or 1)) and (m.target==h or World.sight(m.x,m.y,h.x,h.y))
      if near and m.target~=h then
        m.target=h
        if not m.met then m.met=true G.act(m,'roar',1.8,.6) hint('guard','His shield stops each blow from the front. Walk around him, or wait until he strikes. Then the shield is down.') return true end
      elseif not near then m.target=nil end
    end
    if (m.pose or 0)>0 or m.wind then return true end
    local t=m.target
    if not t then
      local dx,dy=m.hx-m.x,m.hy-m.y
      if dx*dx+dy*dy>1 then local a,b=kit.flowStep(m,{x=m.hx,y=m.hy,edge=.3}) if a then dx,dy=a,b end turn(m,atan2(dy,dx),dt*2.4) kit.walk(m,dx,dy,1.6,dt) end
      return true
    end
    local d=G.dist(m,t)
    local a=to(m,t)
    local left=turn(m,a,dt*K.TURN*(d<3 and 1 or 1.6))
    if left<.32 and G.wantDeed(m,t,d,dt) then return true end
    if d>1.9 then
      -- He walks forward, and he turns on the way. So the hero can run around him.
      local dx,dy=t.x-m.x,t.y-m.y
      local u,v=kit.flowStep(m,t)
      if u then dx,dy=u,v end
      local w=atan2(dy,dx)
      if d>4 then turn(m,w,dt*K.TURN*1.4) end
      local fx,fy=m.fx,m.fy
      if abs(wrap(w-atan2(fy,fx)))<1 then kit.walk(m,dx,dy,m.def.speed,dt) m.fx,m.fy=fx,fy end
    end
    return true
  end
  -- The end of a deed: G.stepDeed clears m.deed, and the next frame opens the shield.
  G.on('deed',function(m) if m.mob=='bale_guard' then m.lastBlow=true end end)
  guard.harm=function(m,amount,source,o)
    if not source or o.pure or m.openT or m.deed or (m.stun or 0)>0 then return amount*(m.openT and 1.25 or 1) end
    if source==G.hero and m.target~=source then m.target,m.met,m.think=source,true,1 end
    if not K.front(m,source.x,source.y) then return amount*1.15 end
    if G.time>(m.rangT or 0) then
      m.rangT=G.time+.35
      G.word(m,'Shield','b8d0f0') G.sound('ff_shield',m)
      G.burst(m.x+m.fx*.7,m.y+m.fy*.7,m.z+24,9,255,210,130,2.4) G.shake=min(1,G.shake+.08)
      m.blocks=(m.blocks or 0)+1
      if m.blocks==3 then G.say('The shield holds. His back has no shield.',C.GOLD) end
    end
    -- Each hit on the shield also brings his next blow a little closer, so a hero can lure it.
    if m.ability then m.ability=min(m.ability,.5) end
    return 0
  end

  -- Gloam Lord -----------------------------------------------------------------------------------------------------
  local lord=rows.gloam_lord
  -- The bowls that burn within r tiles.
  function K.bowls(x,y,r)
    local n=0
    for i=1,#q.braziers do local b=q.braziers[i] if World.name(World.at(b.x,b.y))=='ff_bowl_lit' and (b.x+.5-x)^2+(b.y+.5-y)^2<=r*r then n=n+1 end end
    return n
  end
  lord.harm=function(m,amount,source,o)
    if o.pure or o.holy or m.inLight then
      m.burnt=(m.burnt or 0)+amount
      return amount*(m.inLight and 1.15 or 1)
    end
    if source==G.hero and (m.toldT or 0)<G.time then m.toldT=G.time+5 G.word(m,'Dark','b48aff') hint('lord','The dark takes the blow. Light the bowls, and fight him beside a flame.') end
    return amount*K.DARK
  end
  local function clean(m) m.fadeT,m.alpha=nil,nil end
  lord.update=function(m,dt)
    m.spyT=(m.spyT or 0)-dt
    if m.spyT<=0 then
      m.spyT=.15
      local lit=K.bowls(m.x,m.y,K.LIGHT)>0
      if lit and not m.inLight then
        if (m.flareT or 0)<=G.time and (m.pose or 0)<=0 and not m.wind then m.flareT=G.time+7 G.act(m,'burn',1.4) G.sound('ff_hiss',m) G.word(m,'The light burns','ffda48') end
      end
      m.inLight=lit
    end
    if not m.inLight and m.hp<m.max and m.target then m.hp=min(m.max,m.hp+K.HEAL*dt) if rnd()<dt*8 then G.burst(m.x,m.y,m.z+20+rnd(20),1,170,110,255,.6) end end
    -- The light takes a pair of arms at two thirds and at one third of his health.
    local lost=m.hp<m.max/3 and 2 or m.hp<m.max*2/3 and 1 or 0
    if lost>(m.extra or 0) then
      m.extra=lost G.act(m,'burn',1.4) G.shake=min(1,G.shake+.3) G.sound('ff_hiss',m) G.burst(m.x,m.y,m.z+30,26,190,140,255,2.6)
      G.say(lost==1 and 'Two of his arms turn to smoke.' or 'He has two arms left.',C.GOLD)
    end
    if m.fadeT then
      -- He goes into the floor and comes out behind the hero, or in a dark corner.
      m.fadeT=m.fadeT-dt
      if m.fadeT<=0 then
        if m.gone3 then clean(m) m.gone3=nil
        else
          m.gone3=true
          local h=G.hero
          local x,y,ok=G.place(h.x-h.fx*2.4,h.y-h.fy*2.4,.55)
          if ok and World.together(x,y,m.x,m.y) and C.inHall(x,y) then m.x,m.y=x,y else m.x,m.y=m.hx,m.hy end
          m.z=World.z(m.x,m.y) G.face(m,h.x,h.y)
          G.act(m,'rise',1.4) m.fadeT=1.4
          G.burst(m.x,m.y,m.z+4,20,120,80,190,1.8)
        end
      end
      return true
    end
    if not m.target or (m.pose or 0)>0 or m.wind then return false end
    m.snuffT=(m.snuffT or 7)-dt
    m.moveT=(m.moveT or 12)-dt
    if m.snuffT<=0 then
      local all=K.bowls(m.x,m.y,30)
      if all==0 then m.snuffT=3
      else
        m.snuffT=15+rnd()*4
        G.act(m,'snuff',2.2,1.2) m.breathT=1.2 G.sound('ff_snuff',m)
        hint('snuff','He draws the light in. The bowls go out, and each flame lights them again.',C.DARK)
        return true
      end
    end
    if m.moveT<=0 and not m.inLight then m.moveT=11+rnd()*4 G.act(m,'fade',1.2) m.fadeT=1.2 return true end
    return false
  end
  function C.inHall(x,y) local v=q.level[3] x,y=x-v[1],y-v[2] return x>=22 and x<43 and y>=22 and y<42 end
  G.on('update',function(dt)
    if C.level~=3 then return end
    for i=1,#G.mobs do
      local m=G.mobs[i]
      if m.mob=='gloam_lord' and m.breathT then
        m.breathT=m.breathT-dt
        if m.breathT<=0 then
          m.breathT=nil
          if not m.dead then
            -- The two closest bowls go out, so at least two of four stay.
            local best
            for _=1,2 do
              best=nil
              local far=1e9
              for k=1,#q.braziers do local b=q.braziers[k] if World.name(World.at(b.x,b.y))=='ff_bowl_lit' then local d=(b.x-m.x)^2+(b.y-m.y)^2 if d<far then best,far=b,d end end end
              if best then World.set(best.x,best.y,'ff_bowl') G.burst(best.x+.5,best.y+.5,m.z+24,14,130,110,160,1) end
            end
            G.sound('flame_snuff',m) G.focusT=0
            if G.dist(m,G.hero)<4.5 and G.douse() then G.say('Your torch goes out.',C.DARK) end
            G.hero.gloom=max(G.hero.gloom or 0,2)
          end
        end
      end
    end
  end)

  -- Ash Priest ---------------------------------------------------------------------------------------------------------
  -- m.raises is the body for which he prays now. A raised creature has the field raisedBy.
  local priest=rows.ash_priest
  local poor={gold=0,gear=0,xp=0,gifts=0}
  local dust={up=30,life=.9,fall=4}
  priest.update=function(m,dt)
    if m.raises then
      m.raiseT=m.raiseT-dt
      local b=m.raises
      if rnd()<dt*30 then local a=rnd()*2*pi G.burst(b.x+cos(a)*.8,b.y+sin(a)*.8,b.z+2,1,200,190,190,.6,dust) end
      if m.raiseT<=0 and not m.risen then
        m.risen=true
        for i,q in ipairs(G.bodies) do if q==b then table.remove(G.bodies,i) break end end
        local x,y=G.place(b.x,b.y)
        local e=G.spawn(b.mob2,x,y,{raisedBy=m,target=G.hero,alert=20,met=true,tint={186,182,196}})
        e.def=setmetatable({gold=0,gear=0,xp=0,gifts=0,drops=false,hp=e.def.hp*.5},{__index=e.def})
        e.hp,e.max=e.max*.5,e.max*.5
        G.act(e,'rise',1) G.burst(x,y,e.z+8,26,210,200,200,2) G.sound('ff_ash',e)
        G.word(e,'Ash','d8d0d4')
      end
      if m.raiseT<-1.1 then m.raises,m.risen=nil,nil end
      return true
    end
    -- Look for a daemon that fell. Each one gets up once.
    m.seekT=(m.seekT or 1)-dt
    if m.seekT<=0 and (m.pose or 0)<=0 and not m.wind and (m.target or G.dist(m,G.hero)<14) then
      m.seekT=.5
      for i=1,#G.bodies do
        local b=G.bodies[i]
        if b.mob2 and not b.ashed and not b.empty and (b.x-m.x)^2+(b.y-m.y)^2<144 and b.age>1 then
          b.ashed=true
          m.raises,m.raiseT,m.hurtAt=b,1.5,m.hp
          G.face(m,b.x,b.y) G.act(m,'raise',2.6,1.5) G.sound('ff_pray',m)
          G.mark('circle',b.x,b.y,{r=1.1,time=1.5,dmg=0,kind='shadow',source=m,shape=false})
          hint('priest','The priest calls each fallen daemon back one time. A hard hit breaks his prayer.')
          return true
        end
      end
    end
    return false
  end
  priest.harm=function(m,amount,source,o)
    if m.raises and not m.risen then
      m.broke=(m.broke or 0)+amount
      if m.broke>=K.BREAK then
        m.raises,m.broke=nil,0
        for _,z in ipairs(G.zones) do if z.source==m then G.unmark(z) end end
        G.act(m,'flee',1) G.word(m,'Broken','ffda48') G.sound('ff_shield',m)
        return amount*1.4
      end
    end
    return amount
  end
  G.on('kill',function(m)
    if m.mob=='ash_priest' then
      local n=0
      for i=#G.mobs,1,-1 do local e=G.mobs[i] if e and e.raisedBy==m and not e.dead then n=n+1 G.burst(e.x,e.y,e.z+14,24,200,194,198,1.6) G.kill(e,nil) end end
      if n>0 then G.say('With the priest, the raised ones fall to ash.',C.GOLD) end
    end
    m.fallen=true
  end)
  -- A new body gets the name of its creature, so that a priest can call it. A raised one and a boss stay dead.
  local kill=G.kill
  function G.kill(m,source)
    local n=#G.bodies
    kill(m,source)
    local b=G.bodies[#G.bodies]
    if #G.bodies>n and b and b.look and m.dead and m.def and m.def.daemon and not m.raisedBy and not m.boss and not m.champion and m.mob~='ash_priest' and C.level==4 then b.mob2=m.mob end
    if #G.bodies>n and b and m.raisedBy then b.t=min(b.t,8) end
  end

  -- Balewings of the hall ------------------------------------------------------------------------------------------------
  -- m.sky.s: up, round, dive, chase or down. m.air is the height.
  local HIGH=K.HIGH
  -- Tell if a body in the air can be at x,y: the hall between its walls, and not in a pillar.
  function K.airy(x,y,r)
    r=r or .4
    for b=-1,1,2 do for a=-1,1,2 do
      local i=World.at(x+a*r,y+b*r)
      local th=World.thing[i]
      if World.terrain[i]==0 or th>0 and World.def(i).tall or th>0 and World.def(i).wall then return false end
    end end
    if C.level==5 then for i=1,#q.pillars do local p=q.pillars[i] if (p[1]+.5-x)^2+(p[2]+.5-y)^2<(r+.62)^2 then return false end end end
    return C.levelOf(x,y)~=nil
  end
  local airy=K.airy
  -- Fly toward a place, and slide along what is in the way. Return the distance that is left.
  function K.fly(m,x,y,speed,dt,rate)
    local dx,dy=x-m.x,y-m.y
    local l=sqrt(dx*dx+dy*dy)
    if l<.05 then return 0 end
    local a=atan2(dy,dx)
    turn(m,a,dt*(rate or 3))
    local step=min(l,speed*dt)
    local ux,uy=m.fx,m.fy
    if l<1.2 then ux,uy=dx/l,dy/l end
    for k=0,4 do
      local s=(k%2==0 and 1 or -1)*floor((k+1)/2)*.6*(m.veer or 1)
      local c,d=cos(s),sin(s)
      local vx,vy=ux*c-uy*d,uy*c+ux*d
      if airy(m.x+vx*step,m.y+vy*step) then
        m.x,m.y=m.x+vx*step,m.y+vy*step
        if k>0 and rnd()<dt*.4 then m.veer=-(m.veer or 1) end
        break
      end
    end
    m.z,m.moving=World.z(m.x,m.y),.12
    return l-step
  end
  local function hop(m,time) G.act(m,'takeoff',time,nil,{move=true}) G.sound('wing_large',m) end
  function K.takeOff(m) m.sky={s='up',t=0,a=atan2(m.y-G.hero.y,m.x-G.hero.x),n=0,side=rnd()<.5 and 1 or -1} m.wind,m.back,m.root=nil,nil,0 G.stopDeed(m) hop(m,1) end
  local function firm(x,y,r) return World.clear(x,y,r or .4) and World.floor[World.at(x,y)]~=0 end
  local function landing(x,y,r)
    if firm(x,y,r) then return x,y end
    for k=1,24 do local a,l=k*2.4,.35+k*.13 local u,v=x+cos(a)*l,y+sin(a)*l if firm(u,v,r) then return u,v end end
  end
  K.landing=landing
  local function winged(m,dt)
    local s,h=m.sky,G.hero
    m.stun=0
    s.t=s.t+dt
    local rider=P.rules.saddle.up_there()
    if s.s=='up' then
      m.air=HIGH*min(1,s.t)^.7
      if s.t>=1 then s.s,s.t,s.next='round',0,1.2+rnd()*1.2 m.air=HIGH end
      return true
    end
    if h.hp<=0 or h.shade or not World.together(m.x,m.y,h.x,h.y) then K.fly(m,m.hx,m.hy,4.4,dt) return true end
    if s.s=='round' then
      -- Fly a circle around the hero. The circle is wide enough to give him a look at the next dive.
      s.a=s.a+s.side*dt*.9
      local far=rider and 3.4 or 5
      m.air=HIGH+5*sin(G.time*2.2+m.hx)
      K.fly(m,h.x+cos(s.a)*far,h.y+sin(s.a)*far,rider and 6.4 or 5.2,dt)
      s.next=s.next-dt
      if s.next<=0 and (m.pose or 0)<=0 then
        s.n=s.n+1
        if rider then s.s,s.t='chase',0 G.act(m,'heavy',1.9,1.15,{move=true}) G.voice(m,'call',.8)
        elseif s.n%3==0 then
          -- A bolt from above. The arm goes up first.
          s.next=2.2 G.act(m,'sweep',1.2,.8,{move=true}) s.boltT=.8
        else
          s.s,s.t='dive',0
          local r=m.mob=='balewing_old' and 1.9 or 1.55
          s.mark=G.mark('circle',h.x,h.y,{r=r,time=1.45,dmg=(m.def.lo+m.def.hi)/2*1.7,kind='fire',source=m,track=h,hit={push=1.2,throw=true,ground=true}})
          s.x0,s.y0=m.x,m.y G.voice(m,'call',1,true) G.act(m,'heavy',2.1,1.45,{move=true})
          hint('dive','A mark shows where it lands. After a dive it stands on the ground for a moment, and there a blade reaches it.')
        end
      end
      if s.boltT then s.boltT=s.boltT-dt if s.boltT<=0 then s.boltT=nil local b=kit.bolt(m,'bolt_fire',h,false,(m.def.lo+m.def.hi)/2,{magic=true,fire=3}) b.up=m.air G.sound('bolt',m) end end
      return true
    end
    if s.s=='chase' then
      -- In the air it comes to the rider. He sees the arm, and he can fly aside.
      if not rider then s.s,s.next='round',1 return true end
      if s.t<1.15 then K.fly(m,h.x,h.y,s.t<.8 and 8.4 or 5,dt,s.t<.8 and 3.4 or 1.6)
      elseif not s.hit then
        s.hit=true
        if G.dist(m,h)<1.75 then G.hurt(h,(m.def.lo+m.def.hi)/2*1.35,m,{fire=4}) G.burst(h.x,h.y,h.z+HIGH+10,14,255,150,60,2.4) G.shake=min(1,G.shake+.2) end
      end
      if s.t>1.8 then s.s,s.t,s.hit,s.next='round',0,nil,1.6+rnd()*1.2 end
      return true
    end
    if s.s=='dive' then
      local z=s.mark
      if z.out then s.s,s.next='round',1.5 return true end
      local u=min(1,s.t/1.45)
      if u<.45 then m.air=HIGH*(1+.3*u/.45) K.fly(m,z.x,z.y,2,dt,6) s.x0,s.y0=m.x,m.y
      else
        local k=(u-.45)/.55
        if not s.tx then s.tx,s.ty=landing(z.x,z.y) if not s.tx then s.away=true s.tx,s.ty=z.x,z.y end end
        k=k*k
        m.x,m.y=s.x0+(s.tx-s.x0)*k,s.y0+(s.ty-s.y0)*k m.z=World.z(m.x,m.y)
        m.air=HIGH*1.3*(1-k)+(s.away and 24*k or 0)
        G.face(m,z.x+.001,z.y)
      end
      if u>=1 then
        s.tx,s.ty=nil,nil
        if s.away then s.away,s.s,s.next=nil,'round',2 else s.s,s.t='down',0 m.air=nil G.shake=min(1,G.shake+.15) end
      end
      return true
    end
    -- On the ground it fights with its arms until its time is over.
    if s.s=='down' then
      if s.t>K.GROUND and not m.deed and not m.wind and (m.pose or 0)<=0 then K.takeOff(m) return true end
      return false
    end
    return true
  end
  local function hall(m,dt)
    local h=G.hero
    -- Away from the hall it is a plain foe with the blows of its row.
    if not C.levelOf(m.x,m.y) then return false end
    if m.sky then return winged(m,dt) end
    if not m.target then
      m.spyT=(m.spyT or 0)-dt
      if m.spyT<=0 then
        m.spyT=.4
        local d=G.dist(m,h)
        if h.hp>0 and not h.shade and World.together(m.x,m.y,h.x,h.y) and d<(P.rules.saddle.up_there() and 15 or h.sneak and 6 or 11) then m.target,m.alert,m.met=h,10,true G.act(m,'roar',1.1) K.takeOff(m) end
      end
      return false
    end
    K.takeOff(m)
    return true
  end
  rows.balewing_young.update,rows.balewing_old.update=hall,hall
  local function caught(m,amount,source,o)
    -- An arrow or a spell that hits it hard in the air makes the dive short.
    if m.air and (o.skill=='archery' or o.magic) and m.sky then amount=amount*1.1 end
    return amount
  end
  rows.balewing_young.harm,rows.balewing_old.harm=caught,caught
  G.on('kill',function(m) if m.sky and m.air then local x,y=landing(m.x,m.y) if not x then x,y=G.place(m.hx,m.hy) end m.x,m.y=x,y m.z=World.z(x,y) m.air,m.lift=nil,0 end end)
end
return K
