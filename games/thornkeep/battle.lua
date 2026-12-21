local gear=require 'gear'
local beasts=require 'beasts'
local B={}
B.__index=B
local abs,min,max,floor=math.abs,math.min,math.max,math.floor
local function sign(x) return x<0 and -1 or 1 end
local function clamp(x,a,b) return min(b,max(a,x)) end
local function fighter(x,y,w,a,hp)
  return {x=x,y=y,weapon=w,armor=a,hp=hp,max=hp,dir=-1,cd=.5,swing=0,flash=0,stun=0}
end
function B.power(p)
  return floor(gear.weapons[p.weapon][3]*(1+p.edge*.12+floor(p.xp/100)*.038+(p.charm==4 and .15 or 0)))
end
function B.new(p,stage,sound,endless,hunt)
  local r=math.ceil(stage/5)
  local m=(stage-1)%5+1
  local h=fighter(106,187,p.weapon,p.armor,105+min(40,floor(p.xp/100))*3+p.vigor*12+(p.charm==1 and 25 or 0))
  h.hero,h.dir,h.cd=true,1,0
  if p.onFoot~=1 then h.mount=p.mount end
  local self=setmetatable({p=p,h=h,stage=stage,r=r,m=m,sound=sound,focus=60,roll=0,safe=0,
    pots=p.charm==5 and 4 or 2,wave=0,waves=({3,4,3,5,2})[m],cam=0,time=0,foes={},shots={},fx={},
    gold=0,xp=0,kills=0,drops={},shake=0,hazards={},timer=2.5},B)
  self.combo,self.chain,self.slow=0,0,0
  self.finish,self.goldTime,self.goldGain=0,0,0
  self.parry,self.guardCD,self.counter,self.strikes,self.nextWind=0,0,0,0,0
  if hunt then
    self.hunt,self.m,self.waves=hunt,0,2
    self.stage=(r-1)*5+hunt
  elseif endless then self.endless,self.m,self.waves=true,0,math.huge
  elseif m==2 then self.crystal={x=200,y=183,hp=125+r*20,max=125+r*20} end
  self:spawn()
  return self
end
function B:spawn()
  self.wave=self.wave+1
  self.shots,self.hazards={},{}
  local duel=(self.m==5 or self.hunt) and self.wave==2 or self.endless and self.wave%5==0
  self.duel=duel
  self.timer=duel and 1.25 or 2.5
  local n=duel and 1 or min(6,2+floor((self.r+self.wave)/4)+(self.m==4 and 1 or 0))
  for i=1,n do
    local k=(self.wave*3+i+self.stage)%6
    local captain=self.m==3 and i==1
    local kind=beasts.pick(self.r,self.m,self.wave,i)
    if duel then kind=self.hunt and beasts.hunts[self.r][self.hunt] or beasts.lords[self.r] end
    local left=(self.m==2 or self.wave>1) and i%2==0
    local x=self.cam+(left and 15+i*12 or self.wave==1 and 190+i*35 or 289+i*17)
    local hp=(32+self.stage*5)*(duel and (9+self.r) or captain and 2.5 or 1)
    if self.endless then hp=hp*(1+self.wave*.16) end
    local e=fighter(x,144+(k*19)%65,1,1,math.ceil(hp))
    e.boss,e.captain=duel,captain
    beasts.set(e,kind)
    e.cd=.4+i*.21
    e.guard=self.crystal and i%2==1
    if n>=3 and i==3 and not e.guard and gear.weapons[e.weapon][5]<100 then
      e.flank=self.h.y>175 and 143 or 206
    end
    self.foes[i]=e
  end
end
function B:addMinion(e,kind,offset)
  local x=clamp(e.x+offset,self.cam+14,self.cam+386)
  local minion=fighter(x,e.y,1,1,math.ceil((32+self.stage*5)*.45))
  beasts.set(minion,kind,true)
  table.insert(self.foes,minion)
end
function B:effect(kind,x,y,value,c,life)
  table.insert(self.fx,{kind=kind,x=x,y=y,v=value,c=c,t=life,max=life})
end
function B:intercept(attacker)
  if self.parry<=0 then return false end
  self.parry,self.guardCD,self.counter=0,.36,1.4
  self.h.cd,self.safe,self.freeze=0,.32,.075
  self.focus=min(100,self.focus+25)
  if attacker then
    attacker.stun=attacker.boss and .45 or .86
    attacker.wind,attacker.rush,attacker.second,attacker.charge=nil,nil,nil,nil
    self.h.dir=sign(attacker.x-self.h.x)
  end
  self.sound('parry')
  self:effect('burst',self.h.x,self.h.y-20,34,'73ffff',.32)
  self:effect('text',self.h.x,self.h.y-50,'PARRY +25','73ffff',.52)
  return true
end

function B:hurt(e,dmg,stun,direction)
  if e.hp<=0 then return end
  if e==self.h then
    if self.safe>0 then
      if self.roll>0 and not self.evaded then
        self.focus=min(100,self.focus+35)
        self.evaded=true
        self.h.cd=0
        self:effect('text',e.x,e.y-54,'DODGE +35','65faff',.65)
      end
      return
    end
    self.combo,self.strikes,self.counter=0,0,0
    self.safe=.54
    dmg=math.ceil(dmg*(1-gear.armor[e.armor][2]/100))
    self.shake=.13
  elseif e~=self.crystal then
    self.combo=self.combo+1
    self.chain=1.25
    dmg=math.ceil(dmg*(1+min(10,self.combo-1)*.035))
    if e.kind=='Golem' and not stun and not self.special and not e.broken then dmg=math.ceil(dmg*.55) end
    if self.special then e.broken=true end
    e.regen=2
    if not e.boss then e.push=sign(e.x-self.h.x)*(self.special and 140 or 45) end
    self.freeze=.035
    if stun then
      e.stun=e.boss and .42 or 1.4
      e.wind,e.charge,e.rush,e.second=nil,nil,nil,nil
    end
    self.focus=min(100,self.focus+(self.p.charm==2 and 11 or 7))
  end
  e.hp=max(0,e.hp-dmg)
  if e.hp==0 and e.kind then
    e.fallDir=direction or sign(e.x-self.h.x)
    e.cast,e.wind,e.rush=nil,nil,nil
  end
  if e.cast and e.hp>0 and e.cast.start-e.hp>=e.cast.goal then
    e.cast=nil
    e.stun,e.cd=1.35,1.6
    self.focus=min(100,self.focus+35)
    self.shake,self.freeze=.12,.085
    self:effect('text',e.x,e.y-70,'INTERRUPTED','65faff',.85)
    self:effect('burst',e.x,e.y-25,42,'65faff',.45)
    self.sound('parry')
  end
  e.flash=.12
  self.sound((e==self.h or e==self.crystal) and 'hurt' or 'hit')
  local color=(e==self.h or e==self.crystal) and 'ff5060' or 'ffea7a'
  self:effect('text',e.x+(e.boss and -e.dir*29 or 0),e.y-(e.boss and 66 or 43),dmg,color,.54)
  self:effect('burst',e.x,e.y-17,12,color,.23)
end
function B:shoot(e,dx,dy,dmg,pierce,range)
  table.insert(self.shots,{x=e.x,y=e.y,dx=dx,dy=dy,friend=e.hero,dmg=dmg,pierce=pierce,
    hit={},kind=e.kind,special=self.special,remaining=range,lift=e.mount and 16 or 0})
end
function B:attack(special)
  local h=self.h
  if #self.foes==0 or h.cd>0 or self.roll>0 or self.parry>0 or self.done then return end
  if special and self.focus<50 then return end
  local w=gear.weapons[h.weapon]
  local move=special and w[6] or 0
  local range=w[5]
  local dmg=B.power(self.p)
  if special then
    self.focus=self.focus-50
    self:effect('text',h.x,h.y-(h.mount and 66 or 48),gear.moves[move],'62ffff',.6)
    dmg=floor(dmg*(move==2 and 1.35 or 1.85))
    range=move==1 and 88 or range+24
  end
  if math.random(100)<=(self.p.crit or 0) then
    dmg=dmg*2
    self:effect('text',h.x,h.y-35,'CRITICAL', 'ffda48',.5)
  end
  local melee=w[5]<100 and move~=4
  local finisher=melee and not special and self.strikes==2
  local counter=self.counter>0
  if finisher then range=range+13 end
  if counter and melee then range=range+16 end
  local width=move==1 and 55 or not melee and 40 or finisher and 26 or 17
  local target,dist=nil,range+1
  for _,e in ipairs(self.foes) do
    local d=abs(e.x-h.x)
    if e.hp>0 and d<dist and abs(e.y-h.y)<width then target,dist=e,d end
  end
  if target then h.dir=sign(target.x-h.x) end
  if counter and (target or not melee) then
    self.counter=0
    dmg=math.ceil(dmg*1.75)
  end
  if melee and target and not special then
    self.strikes=(self.strikes+1)%3
    if finisher then dmg=math.ceil(dmg*1.55) end
  else self.strikes=0 end
  h.heavy=finisher or counter
  h.reverse=self.strikes==2
  h.cd,h.swing=w[4]*(1-(self.p.haste or 0)/100),.17
  self.sound(h.heavy and 'heavy' or special and 'power' or 'swing')
  self.special=special
  if not melee then
    local aim=target and (target.y-h.y)*305/max(10,dist) or 0
    local spread=move==5 and 2 or 0
    for i=-spread,spread do
      self:shoot(h,305*h.dir,aim+i*44,dmg,move==4,move==4 and max(range,175) or range)
    end
    if move==2 then self:shoot(h,265*h.dir,aim*265/305,dmg,false,range) end
  else
    self:effect('slash',h.x,h.y-(h.mount and 26 or 14),move==1 and 0 or h.dir*range,h.heavy and 'ffd04e' or special and '6cffff' or 'fffdda',.18)
    for _,e in ipairs(self.foes) do
      local dx=e.x-h.x
      if e.hp>0 and abs(dx)<=range and (move==1 or dx*h.dir>=-6) and abs(e.y-h.y)<width then
        self:hurt(e,dmg,move==3)
        if h.heavy then
          self.shake,self.freeze=.08,.065
          if not e.boss then e.push=h.dir*235 end
        end
        if move==2 then self:hurt(e,dmg) end
        if move==6 then h.hp=min(h.max,h.hp+9) end
      end
    end
  end
  self.special=false
end
function B:action(key,dx,dy)
  local h=self.h
  if self.done then return end
  if key=='d' and self.guardCD<=0 and self.roll<=0 then
    self.parry,self.guardCD=.23,.86
    h.swing=0
    self.sound('guard')
  elseif key=='x' and (self.recover or 0)<=0 and self.parry<=0 then
    local mount=gear.mounts[h.mount]
    h.rx,h.ry=dx==0 and dy==0 and h.dir or dx,dy
    if h.rx~=0 then h.dir=h.rx end
    h.swing=0
    self.roll,self.safe=.18,.38
    self.evaded=false
    self.cooldown=(mount and mount.cooldown or .9)*(self.p.charm==6 and .56 or 1)
    self.recover=self.cooldown
    self.trampled={}
    self.sound(mount and 'power' or 'swing')
  elseif key=='c' and self.pots>0 and h.hp<h.max then
    self.pots=self.pots-1
    h.hp=min(h.max,h.hp+math.ceil(h.max*.48))
    self:effect('text',h.x,h.y-40,'HEAL','70ff9a',.65)
    self.sound('loot')
  elseif key=='s' then
    if self.focus>=50 then self.queued=.28 else self:effect('text',h.x,h.y-46,'NEED 50 FOCUS','65faff',.5) end
  elseif key=='z' then
    if h.cd<=0 and self.roll<=0 and self.parry<=0 then self:attack(false) else self.buffer=.15 end
  end
end
function B:trample(mount)
  local h=self.h
  local damage=math.ceil(B.power(self.p)*.42*mount.damage/gear.weapons[h.weapon][4])
  for _,e in ipairs(self.foes) do
    if e.hp>0 and not self.trampled[e] and abs(h.x-e.x)<24 and abs(h.y-e.y)<16 then
      self.trampled[e]=true
      self:hurt(e,damage,h.mount==3,h.rx~=0 and h.rx or nil)
      if h.mount==4 then h.hp=min(h.max,h.hp+3) end
    end
  end
  if (self.nextDust or 0)<=self.time then
    self:effect('burst',h.x-h.dir*16,h.y-4,8,h.mount==4 and 'ff6946' or 'ffe8aa',.15)
    self.nextDust=self.time+.03
  end
end
-- Siege engines and lords mark the ground before each strike.
function B:hazardStep(dt)
  local h=self.h
  local boss=self.duel and self.foes[1] and self.foes[1].boss and self.foes[1]
  if boss and boss.cast then return end
  self.timer=self.timer-dt
  if self.timer<=0 and (boss or self.m==4 and #self.foes>0) then
    local function mark(x,y,width,height,delay)
      table.insert(self.hazards,{x=x,y=y,w=width,h=height,t=delay})
    end
    self.timer=boss and 2.6 or 3.6
    if not boss then mark(h.x,h.y,30,17,1.1)
    elseif self.r==1 then mark(h.x,174,23,35,.88)
    elseif self.r==2 then
      for i=-2,2 do mark(boss.x+51*i,174,20,35,.6+abs(i)*.36) end
    elseif self.r==3 then
      for i=-1,1 do mark(h.x+i*54,h.y,25,15,.9) end
    elseif self.r==4 then mark(self.cam+200,h.y,200,13,.74)
    elseif self.r==5 then
      for i=-2,2 do mark(h.x+i*38,174,14,35,1+i*.17) end
    else
      mark(self.cam+200,h.y,200,12,.85)
      mark(h.x,174,34,35,.85)
      if boss.hp<boss.max/2 then self.timer=1.65 end
    end
  end
  for i=#self.hazards,1,-1 do
    local a=self.hazards[i]
    a.t=a.t-dt
    if a.t<=0 then
      if abs(a.x-h.x)<a.w and abs(a.y-h.y)<a.h then self:hurt(h,17+self.r*2) end
      self:effect('burst',a.x,a.y-12,32,'ffb432',.42)
      self:effect('fire',a.x,a.y,a.w,'ff793c',.26)
      table.remove(self.hazards,i)
    end
  end
end
local function tick(e,dt)
  e.cd=e.cd-dt
  e.swing=e.swing-dt
  e.flash=e.flash-dt
  e.stun=e.stun-dt
end
-- Lock the lane at the start of the cast so a sidestep always works.
function B:channel(e,dt)
  if not e.cast then
    local phase=e.phase or 0
    if phase>=2 or e.hp>e.max*(phase==0 and .7 or .35) or e.wind or e.rush then return false end
    e.phase=phase+1
    e.cast={start=e.hp,goal=math.ceil(e.max*.09),y=self.h.y,left=1.8}
    e.walk=false
    self.hazards={}
    self.timer=2
    self.sound('warning')
    return true
  end
  local cast=e.cast
  cast.left=cast.left-dt
  if cast.left<=0 then
    e.cast=nil
    e.cd=.8
    self:effect('fire',self.cam+200,cast.y,200,'ff573b',.35)
    if abs(self.h.y-cast.y)<22 then self:hurt(self.h,36+7*self.r) end
    self.sound('heavy')
  end
  return true
end
function B:enemy(e,dt)
  tick(e,dt)
  if e.push then
    e.x=clamp(e.x+e.push*dt,self.cam+12,self.cam+388)
    e.push=e.push*(1-dt*12)
  end
  if e.boss and (e.cast or e.stun<=0) and self:channel(e,dt) then return end
  if e.stun>0 then return end
  local target=e.guard and self.crystal or self.h
  local dx,dy=target.x-e.x,target.y-e.y
  local reach=gear.weapons[e.weapon][5]
  local ranged=reach>100
  local furious=e.boss and e.hp<e.max*.5
  if furious and not e.enraged then
    e.enraged=true
    self:effect('text',e.x,e.y-69,'ENRAGED','ff7033',.8)
    self:effect('burst',e.x,e.y-22,38,'ff7033',.5)
    self.sound('heavy')
  end
  e.ability=e.ability-dt
  if e.kind=='Troll' and e.hp<e.max then
    e.regen=(e.regen or 2)-dt
    if e.regen<=0 then
      e.hp=min(e.max,e.hp+math.ceil(e.max*.04))
      self:effect('text',e.x,e.y-48,'REGEN','88ff76',.45)
      e.regen=.8
    end
  end
  if e.ability<=0 then
    e.ability=4.2
    if e.kind=='Lich' and #self.foes<6 and (e.calls or 0)<3 then
      self:addMinion(e,'Skeleton',e.dir*24)
      e.calls=(e.calls or 0)+1
    elseif e.kind=='Daemon' then
      table.insert(self.hazards,{x=target.x,y=target.y,w=31,h=19,t=.88})
    elseif e.kind=='Spider' then self:shoot(e,sign(dx)*124,dy*124/max(12,abs(dx)),5) end
  end
  e.walk=false
  if e.rush then
    e.x=clamp(e.x+dt*285*e.dir,self.cam+12,self.cam+388)
    e.rush=e.rush-dt
    e.swing=.12
    if abs(dx)<17 and abs(dy)<15 then
      if target==self.h and self:intercept(e) then return end
      self:hurt(target,12+self.r*3)
      e.rush=0
    end
    if e.rush<=0 then e.rush=nil e.cd=1.1 end
    return
  end
  if e.wind then
    e.wind=e.wind-dt
    if e.wind>0 then return end
    e.wind=nil
    e.swing=.2
    local dmg=(10+self.r*3)*(e.boss and 1.5 or 1)
    if e.charge then
      e.rush,e.charge=.38,nil
    elseif ranged then
      local spread=e.kind=='Drake' and 2 or furious and 1 or 0
      for i=-spread,spread do self:shoot(e,e.dir*147,e.aim+i*39,dmg) end
    elseif e.kind=='Ogre' or e.kind=='Golem' then
      self:effect('slash',e.x,e.y-8,0,'ff9443',.29)
      if abs(dx)<67 and abs(dy)<28 then
        if target==self.h and self:intercept(e) then return end
        self:hurt(target,math.ceil(dmg*1.5))
      end
    else
      self:effect('slash',e.x,e.y-16,e.dir*reach,'ff4455',.2)
      if abs(dx)<reach+6 and dx*e.dir>=-8 and abs(dy)<17 then
        if target==self.h and self:intercept(e) then return end
        self:hurt(target,dmg)
      end
      if e.kind=='Ettin' then
        if not e.second then e.wind=.62 e.dir=sign(dx) end
        e.second=not e.second
      end
    end
    e.cd=furious and .45 or 1.05
  else
    e.dir=sign(dx)
    -- Commit to a short detour so the player can intercept the flanker.
    if e.flank and abs(dx)<125 then
      e.goal=e.goal or clamp(target.x+e.dir*45,self.cam+18,self.cam+382)
      local step=e.speed*1.5*dt
      e.walk=true
      e.dir=sign(e.goal-e.x)
      e.y=e.y+clamp(e.flank-e.y,-step,step)
      e.x=e.x+clamp(e.goal-e.x,-step,step)
      if abs(e.x-e.goal)<2 then e.flank=nil end
      return
    end
    local ready=e.cd<=0 and (e.guard or self.time>=self.nextWind)
    if e.kind=='Orc' and abs(dx)>43 and abs(dx)<112 and abs(dy)<14 and ready then
      e.wind,e.charge=.55,true
    elseif ranged and abs(dx)<68 and e.cd>.3 then
      e.x=clamp(e.x-e.dir*dt*e.speed,self.cam+12,self.cam+388)
      e.walk=true
    elseif abs(dx)>reach-9 or abs(dy)>11 then
      local speed=e.speed*dt*(furious and 1.6 or 1)
      e.walk=true
      if abs(dx)>reach-9 then e.x=e.x+e.dir*speed end
      e.y=e.y+clamp(dy,-speed,speed)
    elseif ready then
      e.wind=max(.33,e.delay*(furious and .72 or 1))
      e.aim=dy*147/max(abs(dx),15)
    end
    if e.wind and not e.guard then self.nextWind=self.time+.28 end
  end
end
function B:projectiles(dt)
  for i=#self.shots,1,-1 do
    local s=self.shots[i]
    local step=s.remaining and min(dt,s.remaining/abs(s.dx)) or dt
    s.x,s.y=s.x+step*s.dx,s.y+step*s.dy
    s.lift=max(0,s.lift-step*75)
    if s.remaining then s.remaining=s.remaining-abs(s.dx)*step end
    local remove=abs(s.x-self.cam-200)>220 or s.y<112 or s.y>240 or s.remaining and s.remaining<=0
    for _,e in ipairs(s.friend and self.foes or {self.h,self.crystal}) do
      if not s.hit[e] and abs(e.x-s.x)<11 and abs(e.y-s.y)<12 then
        if e==self.h and self:intercept() then
          s.friend,s.special,s.kind=true,true,nil
          s.dx,s.dy=-s.dx*1.65,-s.dy*1.65
          s.dmg=max(math.ceil(s.dmg*2),B.power(self.p))
          s.hit={}
          break
        end
        if s.kind=='Spider' and e==self.h and self.safe<=0 then self.slow=1.6 end
        self.special=s.special
        self:hurt(e,s.dmg,false,sign(s.dx))
        self.special=false
        s.hit[e]=true
        if not s.pierce then remove=true break end
      end
    end
    if remove then table.remove(self.shots,i) end
  end
end
function B:road()
  local h=self.h
  if not self.fork then self.fork={x=self.wave*240+184,price=12+self.r*5} end
  local f=self.fork
  if not f.taken and abs(h.x-f.x)<17 then
    if h.y<164 then
      self.gold=self.gold+f.price
      self:effect('text',h.x,h.y-46,'+'..f.price..' GOLD','ffda48',.85)
    elseif h.y>186 then
      h.hp=min(h.max,h.hp+math.ceil(h.max*.22))
      self.focus=100
      self:effect('text',h.x,h.y-46,'HEAL + FOCUS','65faff',.85)
    else return self:advance() end
    f.taken=true
    self.sound('loot')
  end
  self:advance()
end
function B:advance()
  self.cam=min(self.wave*240,max(self.cam,self.h.x-138))
  if self.cam>=self.wave*240 and self.h.x>=self.fork.x+33 then
    self.fork=nil
    self:spawn()
  end
end
function B:fall(e)
  local h=self.h
  local gold=e.captain and 25 or 5+self.r
  self.kills=self.kills+1
  self.xp=self.xp+(e.boss and 60 or 10)
  self.gold=self.gold+gold
  self.goldGain=self.goldTime>0 and self.goldGain+gold or gold
  self.goldTime=.72
  h.hp=min(h.max,h.hp+(self.p.charm==3 and 5 or 0)+(self.p.drain or 0))
  if self.kills%5==0 then table.insert(self.drops,{x=e.x,y=e.y}) end

  local split=e.kind=='Slime' and not e.small
  if split then
    for side=-1,1,2 do self:addMinion(e,'Slime',side*19) end
  end
  e.walk,e.swing=false,0
  e.fallDir=e.fallDir or sign(e.x-h.x)
  local life=e.boss and .82 or split and .32 or .54
  self:effect('fall',e.x,e.y,e,nil,life)
  self.freeze=max(self.freeze or 0,e.boss and .095 or .05)
  self.finish=max(self.finish,life+.08)
  self.sound(e.boss and 'crash' or 'fall')
end

function B:animate(dt)
  self.time=self.time+dt
  self.shake=self.shake-dt
  self.goldTime=max(0,self.goldTime-dt)
  self.finish=max(0,self.finish-dt)
  for i=#self.fx,1,-1 do
    local f=self.fx[i]
    f.t=f.t-dt
    if f.t<=0 then table.remove(self.fx,i) end
  end
end

function B:update(dt,dx,dy,attack,power)
  local h=self.h
  if (self.freeze or 0)>0 then
    local pause=min(dt,self.freeze)
    self.freeze=self.freeze-pause
    dt=dt-pause
    if dt<=0 then return end
  end
  self.chain,self.slow=self.chain-dt,self.slow-dt
  if self.chain<=0 then self.combo,self.strikes=0,0 end
  self.parry=max(0,self.parry-dt)
  self.guardCD=max(0,self.guardCD-dt)
  self.counter=max(0,self.counter-dt)
  self:animate(dt)
  tick(h,dt)
  local dashTime=min(dt,max(0,self.roll))
  self.safe=self.safe-dt
  self.recover=(self.recover or 0)-dt
  self.focus=min(100,self.focus+dt*5)
  local speed=gear.armor[h.armor][3]*(self.slow>0 and .68 or 1.28)
  if self.parry>0 then speed=speed*.4 end
  local mount=gear.mounts[h.mount]
  if mount then speed=speed*(1+mount.speed/100) end
  if self.roll>0 then dx,dy,speed=h.rx,h.ry,mount and mount.charge or 352 end
  local distance=speed*(self.roll>0 and dashTime or dt)
  if dx*dy~=0 then distance=distance*.707 end
  h.walk=dx~=0 or dy~=0
  if dx~=0 and h.swing<=0 then h.dir=dx end
  local margin=mount and 31 or 17
  h.x=clamp(h.x+dx*distance,self.cam+margin,self.cam+400-margin)
  h.y=clamp(h.y+dy*distance*.83,141,208)
  if self.roll>0 and mount then self:trample(mount) end
  self.roll=max(0,self.roll-dt)
  self.buffer=max(0,(self.buffer or 0)-dt)
  if (power and self.focus>=50) or (self.queued or 0)>0 then
    self.queued=(self.queued or 0)-dt
    if h.cd<=0 and self.roll<=0 and self.parry<=0 and self.focus>=50 then self:attack(true) self.queued=nil end
  elseif (attack or self.buffer>0) and h.cd<=0 and self.roll<=0 and self.parry<=0 then
    self.buffer=0
    self:attack(false)
  end
  self:projectiles(dt)
  local living=false
  for _,e in ipairs(self.foes) do if e.hp>0 then living=true break end end
  if living then self:hazardStep(dt) end
  for i=#self.foes,1,-1 do
    local e=self.foes[i]
    if e.hp<=0 and e.kind=='Skeleton' and not e.small and not e.raised then
      e.raised,e.hp,e.stun,e.wind=true,math.ceil(e.max*.42),.72,nil
      self:effect('text',e.x,e.y-32,'RISE','d593ff',.62)
    elseif e.hp<=0 then
      self:fall(e)
      table.remove(self.foes,i)
    else
      for j=1,i-1 do
        local other=self.foes[j]
        if abs(e.x-other.x)<21 and abs(e.y-other.y)<12 then
          local push=sign(e.x-other.x)*dt*23
          e.x,other.x=e.x+push,other.x-push
        end
      end
      e.x=clamp(e.x,self.cam+12,self.cam+388)
      self:enemy(e,dt)
    end
  end
  for i=#self.drops,1,-1 do
    local d=self.drops[i]
    if abs(d.x-h.x)<18 and abs(d.y-h.y)<15 then
      self.pots=self.pots+1
      table.remove(self.drops,i)
      self.sound('loot')
    end
  end
  if h.hp<=0 or self.crystal and self.crystal.hp<=0 then self.done='lost'
  elseif #self.foes==0 then
    self.shots,self.hazards={},{}
    if self.wave==self.waves then
      h.walk=false
      self.done='won'
    elseif self.crystal or self.endless then
      self.wait=(self.wait or 1.6)-dt
      if self.wait<0 then self.wait=nil self:spawn() end
    else
      self:road()
    end
  end
end
return B
