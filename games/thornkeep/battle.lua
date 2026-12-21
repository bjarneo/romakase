local gear=require 'gear'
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
function B.new(p,stage,sound,endless)
  local r=math.ceil(stage/5)
  local m=(stage-1)%5+1
  local h=fighter(106,187,p.weapon,p.armor,105+min(40,floor(p.xp/100))*3+p.vigor*12+(p.charm==1 and 25 or 0))
  h.hero,h.dir,h.cd=true,1,0
  local self=setmetatable({p=p,h=h,stage=stage,r=r,m=m,sound=sound,focus=60,roll=0,safe=0,
    pots=p.charm==5 and 4 or 2,wave=0,waves=({3,4,3,5,2})[m],cam=0,time=0,foes={},shots={},fx={},
    gold=0,xp=0,kills=0,drops={},shake=0,hazards={},timer=2.5},B)
  if endless then self.endless,self.m,self.waves=true,0,math.huge
  elseif m==2 then self.crystal={x=200,y=183,hp=125+r*20,max=125+r*20} end
  self:spawn()
  return self
end
local lords={7,2,14,20,24,19}
function B:spawn()
  self.wave=self.wave+1
  local duel=self.m==5 and self.wave==2 or self.endless and self.wave%5==0
  self.duel=duel
  self.timer=duel and 1.25 or 2.5
  local n=duel and 1 or min(6,2+floor((self.r+self.wave)/4)+(self.m==4 and 1 or 0))
  for i=1,n do
    local k=(self.wave*3+i+self.stage)%6
    local captain=self.m==3 and i==1
    local w=duel and lords[self.r] or (self.r-1)*4+1+k%4
    local left=(self.m==2 or self.wave>1) and i%2==0
    local x=self.cam+(left and 15+i*12 or 244+i*30)
    local hp=(32+self.stage*5)*(duel and (9+self.r) or captain and 2.5 or 1)
    if self.endless then hp=hp*(1+self.wave*.16) end
    local e=fighter(x,165+(k*13)%42,w,duel and self.r or k+1,math.ceil(hp))
    e.boss,e.captain,e.speed=duel,captain,27+k*4+self.r*2
    e.cd=.4+i*.21
    e.guard=self.crystal and i%2==1
    self.foes[i]=e
  end
end
function B:effect(kind,x,y,value,c,life)
  table.insert(self.fx,{kind=kind,x=x,y=y,v=value,c=c,t=life,max=life})
end
function B:hurt(e,dmg,stun)
  if e.hp<=0 then return end
  if e==self.h then
    if self.safe>0 then return end
    self.safe=.54
    dmg=math.ceil(dmg*(1-gear.armor[e.armor][2]/100))
    self.shake=.13
  elseif e~=self.crystal then
    if stun then e.stun=e.boss and .42 or 1.4 e.wind=nil end
    self.focus=min(100,self.focus+(self.p.charm==2 and 11 or 7))
  end
  e.hp=max(0,e.hp-dmg)
  e.flash=.12
  self.sound((e==self.h or e==self.crystal) and 'hurt' or 'hit')
  local color=(e==self.h or e==self.crystal) and 'ff5060' or 'ffea7a'
  self:effect('text',e.x,e.y-43,dmg,color,.54)
  self:effect('burst',e.x,e.y-17,12,color,.23)
end
function B:shoot(e,dx,dy,dmg,pierce)
  table.insert(self.shots,{x=e.x,y=e.y,dx=dx,dy=dy,friend=e.hero,dmg=dmg,pierce=pierce,hit={}})
end
function B:attack(special)
  local h=self.h
  if h.cd>0 or self.roll>0 or self.done then return end
  if special and self.focus<50 then return end
  local w=gear.weapons[h.weapon]
  local move=special and w[6] or 0
  local range=w[5]
  local dmg=B.power(self.p)
  if special then
    self.focus=self.focus-50
    self:effect('text',h.x,h.y-48,gear.moves[move],'62ffff',.6)
    dmg=floor(dmg*(move==2 and 1.35 or 1.85))
    range=move==1 and 88 or range+24
  end
  if math.random(100)<=(self.p.crit or 0) then
    dmg=dmg*2
    self:effect('text',h.x,h.y-35,'CRITICAL', 'ffda48',.5)
  end
  h.cd,h.swing=w[4]*(1-(self.p.haste or 0)/100),.17
  self.sound(special and 'power' or 'swing')
  local target,dist=nil,range+1
  for _,e in ipairs(self.foes) do
    local d=abs(e.x-h.x)
    if d<dist and abs(e.y-h.y)<(range>100 and 40 or 17) then target,dist=e,d end
  end
  if target then h.dir=sign(target.x-h.x) end
  if range>100 or move==4 then
    local aim=target and (target.y-h.y)*305/max(10,dist) or 0
    local spread=move==5 and 2 or 0
    for i=-spread,spread do self:shoot(h,305*h.dir,aim+i*44,dmg,move==4) end
  else
    self:effect('slash',h.x,h.y-14,move==1 and 0 or h.dir*range,special and '6cffff' or 'fffdda',.18)
    for _,e in ipairs(self.foes) do
      local dx=e.x-h.x
      if abs(dx)<=range and (move==1 or dx*h.dir>=-6) and abs(e.y-h.y)<(move==1 and 45 or 17) then
        self:hurt(e,dmg,move==3)
        if move==2 then self:hurt(e,dmg) end
        if move==6 then h.hp=min(h.max,h.hp+9) end
      end
    end
  end
end
function B:action(key,dx,dy)
  local h=self.h
  if self.done then return end
  if key=='x' and (self.recover or 0)<=0 then
    h.rx,h.ry=dx==0 and dy==0 and h.dir or dx,dy
    self.roll,self.safe=.18,.38
    self.recover=self.p.charm==6 and .5 or .9
    self.sound('swing')
  elseif key=='c' and self.pots>0 and h.hp<h.max then
    self.pots=self.pots-1
    h.hp=min(h.max,h.hp+math.ceil(h.max*.48))
    self:effect('text',h.x,h.y-40,'HEAL','70ff9a',.65)
    self.sound('loot')
  elseif key=='s' then self:attack(true)
  elseif key=='z' then self:attack(false) end
end
-- Siege engines and lords mark the ground before each strike.
function B:hazardStep(dt)
  local h=self.h
  local boss=self.duel and self.foes[1]
  self.timer=self.timer-dt
  if self.timer<=0 and (boss or self.m==4 and #self.foes>0) then
    local function mark(x,y,width,height,delay)
      table.insert(self.hazards,{x=x,y=y,w=width,h=height,t=delay})
    end
    self.timer=boss and 2.6 or 3.6
    if not boss then mark(h.x,h.y,30,17,1.1)
    elseif self.r==1 then mark(h.x,185,23,25,.88)
    elseif self.r==2 then
      for i=-2,2 do mark(boss.x+51*i,185,20,25,.6+abs(i)*.36) end
    elseif self.r==3 then
      for i=-1,1 do mark(h.x+i*54,h.y,25,15,.9) end
    elseif self.r==4 then mark(self.cam+200,h.y,200,13,.74)
    elseif self.r==5 then
      for i=-2,2 do mark(h.x+i*38,185,14,25,1+i*.17) end
    else
      mark(self.cam+200,h.y,200,12,.85)
      mark(h.x,185,34,25,.85)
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
function B:enemy(e,dt)
  tick(e,dt)
  if e.stun>0 then return end
  local target=e.guard and self.crystal or self.h
  local dx,dy=target.x-e.x,target.y-e.y
  local reach=gear.weapons[e.weapon][5]
  local ranged=reach>100
  local furious=e.boss and e.hp<e.max*.5
  e.walk=false
  if e.wind then
    e.wind=e.wind-dt
    if e.wind>0 then return end
    e.wind=nil
    e.swing=.2
    local dmg=(10+self.r*3)*(e.boss and 1.5 or 1)
    if ranged then
      for i=furious and -1 or 0,furious and 1 or 0 do self:shoot(e,e.dir*147,e.aim+i*39,dmg) end
    else
      self:effect('slash',e.x,e.y-16,e.dir*reach,'ff4455',.2)
      if abs(dx)<reach+6 and dx*e.dir>=-8 and abs(dy)<17 then self:hurt(target,dmg) end
    end
    e.cd=furious and .45 or 1.05
  else
    e.dir=sign(dx)
    if abs(dx)>reach-9 or abs(dy)>11 then
      local speed=e.speed*dt*(furious and 1.6 or 1)
      e.walk=true
      if abs(dx)>reach-9 then e.x=e.x+e.dir*speed end
      e.y=e.y+clamp(dy,-speed,speed)
    elseif e.cd<=0 then
      e.wind=furious and .32 or .58
      e.aim=dy*147/max(abs(dx),15)
    end
  end
end
function B:projectiles(dt)
  for i=#self.shots,1,-1 do
    local s=self.shots[i]
    s.x,s.y=s.x+dt*s.dx,s.y+dt*s.dy
    local remove=abs(s.x-self.cam-200)>220 or s.y<128 or s.y>240
    for _,e in ipairs(s.friend and self.foes or {self.h,self.crystal}) do
      if not s.hit[e] and abs(e.x-s.x)<11 and abs(e.y-s.y)<12 then
        self:hurt(e,s.dmg)
        s.hit[e]=true
        if not s.pierce then remove=true break end
      end
    end
    if remove then table.remove(self.shots,i) end
  end
end
function B:update(dt,dx,dy,attack,power)
  local h=self.h
  self.time=self.time+dt
  self.shake=self.shake-dt
  for i=#self.fx,1,-1 do
    local f=self.fx[i]
    f.t=f.t-dt
    if f.t<=0 then table.remove(self.fx,i) end
  end
  tick(h,dt)
  self.safe,self.roll=self.safe-dt,self.roll-dt
  self.recover=(self.recover or 0)-dt
  self.focus=min(100,self.focus+dt*5)
  local speed=gear.armor[h.armor][3]
  if self.roll>0 then dx,dy,speed=h.rx,h.ry,352 end
  if dx*dy~=0 then speed=speed*.707 end
  h.walk=dx~=0 or dy~=0
  if dx~=0 and h.swing<=0 then h.dir=dx end
  h.x=clamp(h.x+dx*speed*dt,self.cam+14,self.cam+386)
  h.y=clamp(h.y+dy*speed*dt*.72,163,208)
  if power or attack then self:attack(power and self.focus>=50) end
  self:projectiles(dt)
  self:hazardStep(dt)
  for i=#self.foes,1,-1 do
    local e=self.foes[i]
    if e.hp<=0 then
      self.kills=self.kills+1
      self.xp=self.xp+(e.boss and 60 or 10)
      self.gold=self.gold+(e.captain and 25 or 5+self.r)
      h.hp=min(h.max,h.hp+(self.p.charm==3 and 5 or 0)+(self.p.drain or 0))
      self:effect('text',e.x,e.y-32,'+'..(e.captain and 25 or 5+self.r)..'G','ffda48',.75)
      self:effect('burst',e.x,e.y-12,26,'ffda48',.54)
      if self.kills%5==0 then table.insert(self.drops,{x=e.x,y=e.y}) end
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
    if self.wave==self.waves then self.done='won'
    elseif self.crystal or self.endless then
      self.wait=(self.wait or 1.6)-dt
      if self.wait<0 then self.wait=nil self:spawn() end
    else
      self.cam=min(self.wave*240,max(self.cam,h.x-138))
      if self.cam>=self.wave*240 then self:spawn() end
    end
  end
end
return B
