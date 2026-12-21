local audio=require 'audio'
local W={}
W.__index=W
W.maxHealth=8
W.roarDelay=5
W.titans={'MAGMAW','THE WATCHER','FROST GIANT','STORM CROW','ROOT KING','DEATH MASK','STAR WOLF','WORLD SERPENT'}
local abs,min,max,floor=math.abs,math.min,math.max,math.floor

-- Each letter builds a section of the road, from the first egg to the guardian.
W.maps={
  {name='LAVA FALLS',path='RBTLVBCDATVRBT',pack={'Orc','Troll','Drake'},lord='Daemon',title='SURT',egg=2},
  {name='ACID BLOOM',path='TCBSTRLDGASPTBS',pack={'Slime','Spider','Troll'},lord='Troll',title='BOG KING',egg=3},
  {name='JOTUNHEIM',path='LSCTLLBCGSVGAGS',pack={'Draugr','Troll','Ogre'},lord='Jotunn',title='HRIM',egg=1},
  {name='THUNDER FJORD',path='SLLBTRSVALCAPVLC',pack={'Archer','Drake','Draugr'},lord='Drake',title='NIDHOGG',egg=4},
  {name='TROLLWOOD',path='BTTRCBTSPADPRTBL',pack={'Orc','Ogre','Troll','Spider'},lord='Ettin',title='TWIN TUSK',egg=2},
  {name='HEL GATES',path='CRVCVBTCLAGDVGRS',pack={'Draugr','Lich','Archer'},lord='Lich',title='HEL',egg=1},
  {name='RAINBOW BRIDGE',path='SLBLSCTSVPAGLPSLL',pack={'Golem','Drake','Jotunn'},lord='Golem',title='RUNE GUARD',egg=3},
  {name='RAGNAROK',path='BRVLTBSVCVDPAGADBT',pack={'Daemon','Troll','Draugr','Drake','Jotunn'},lord='Jotunn',title='WORLD BREAKER',egg=4}
}
W.forms={
  {name='INFERNO',color={1,.38,.1},realm=1,hint='DASH FIRES FLAMES'},
  {name='ACID',color={.67,1,.13},realm=2,hint='TOUCH MELTS MINIONS'},
  {name='FROST',color={.46,1,1},realm=3,hint='SLOW FOES + HIGH FLAP'},
  {name='THUNDER',color={1,.86,.18},realm=7,hint='LIGHTNING + AUTO BOUNCE'}
}
local traits={
  Orc={'rush',1},Archer={'shoot',1},Troll={'quake',2},Ogre={'quake',2},
  Ettin={'quake',2},Spider={'jump',1},Slime={'jump',1},Golem={'quake',2},
  Draugr={'rush',1,'Skeleton'},Jotunn={'quake',2,'Troll'},Drake={'fly',1},
  Lich={'shoot',1},Daemon={'fly',2}
}
local function enemy(name,x,health)
  local spec=traits[name]
  local hp=health or spec[2]
  return {name=name,kind=spec[3] or name,ai=spec[1],x=x,home=x,y=192,vy=0,dir=-1,cd=.65,
    hp=hp,max=hp,scale=health and 1.85 or spec[2]==2 and 1.25 or 1,boss=health~=nil,
    swing=0,flash=0,lock=0,pattern=0}
end
function W.guardian(index)
  return enemy(W.maps[index].lord,0,index==1 and 5 or 6+floor(index/2))
end
function W.new(index,effects)
  local map=W.maps[index]
  local width=#map.path*245+660
  local w=setmetatable({index=index,map=map,width=width,fx=effects,time=0,health=W.maxHealth,immune=0,
    revive=true,roar=0,nextTitan=.15,encounters=0,breaks=0,
    foes={},eggs={},shots={},dead={},vents={},power=0,kills=0,bolt=0,weather={},event=2.2},W)
  w.boss=W.guardian(index)
  w.boss.x,w.boss.home=width-126,width-126
  return w
end
function W:build(platform,tower,prop)
  local pack=self.map.pack
  for i=1,#self.map.path do
    local x=120+(i-1)*245
    local key=self.map.path:sub(i,i)
    local height=125+((i+self.index)%3)*10
    if key=='R' then
      tower(x+48,2,2) platform(x+100,119,102,12,'ledge')
    elseif key=='B' then
      for j=0,2 do prop('barrel',x+20+j*39,182,16,18) end
      tower(x+150,3,4,true)
    elseif key=='T' then
      prop('tire',x+34,179,22,22) tower(x+116,3,5,true)
    elseif key=='L' then
      platform(x+4,141,80,12,'ledge') platform(x+100,94,112,12,'ledge')
      prop('barrel',x+165,83,16,18)
    elseif key=='C' then
      for j=0,3 do prop('glass',x+95+j*18,175,10,30) end
      platform(x+70,height,129,12,'ledge')
    elseif key=='V' then
      platform(x,137,64,12,'ledge') platform(x+102,109,88,12,'ledge')
      for j=0,3 do
        self.vents[#self.vents+1]={x=x+42+j*42,phase=i*.8+j*.29}
      end
    elseif key=='D' then
      for j=0,5 do
        prop('barrel',x+34+j*34,182,16,18)
        prop('crate',x+34+j*34,162,17,17)
      end
    elseif key=='A' then
      platform(x+34,129,146,12,'ledge')
      for j=0,2 do prop('barrel',x+61+j*37,118,16,18) end
      self.foes[#self.foes+1]=enemy(self.index==8 and 'Daemon' or 'Drake',x+75)
    elseif key=='G' then
      for j=0,2 do
        local top=155-j*30
        platform(x+19+j*71,top,63,12,'ledge')
        for k=0,2 do prop('glass',x+34+j*71+k*16,top-16,10,30) end
      end
    elseif key=='P' then
      for j=0,2 do prop('tire',x+43+j*74,179,22,22) end
      tower(x+78,1,4,true) tower(x+153,1,4,true)
    else
      platform(x+15,139,92,12,'ledge') platform(x+140,123,84,12,'ledge')
      tower(x+76,2,2,true)
    end
    if i%2==0 and i<#self.map.path then
      local id=(self.map.egg-1+floor((i-1)/2))%4+1
      local y=i==2 and 171 or key=='L' and 116 or (key=='S' or key=='V' or key=='P') and 110 or 172
      self.eggs[#self.eggs+1]={x=key=='B' and x-4 or x+13,y=y,id=id}
    end
    if key~='V' and (i%3==0 or key=='S') then
      self.vents[#self.vents+1]={x=x+55,phase=i*.8}
    end
    self.foes[#self.foes+1]=enemy(pack[(i-1)%#pack+1],x+205)
    if i>3 and i%3==1 then self.foes[#self.foes+1]=enemy(pack[i%#pack+1],x+64) end
  end
  self.foes[#self.foes+1]=self.boss
  local final=(self.eggs[#self.eggs].id%4)+1
  self.eggs[#self.eggs+1]={x=self.width-416,y=130,id=final}
  platform(self.width-469,157,95,12,'ledge')
end

function W:hit(e,amount,dir)
  if e.hp<=0 or e.lock>0 then return end
  e.hp=max(0,e.hp-amount)
  e.flash,e.lock,e.wind,e.rush=.11,e.boss and .49 or .28,nil,nil
  e.x=max(24,min(self.width-28,e.x+dir*(e.boss and 9 or 22)))
  e.cd=.55
  self.fx.ring(e.x,e.y-16,23,{1,.87,.22})
  if e.hp>0 then
    if e.boss and not e.furious and e.hp<=e.max/2 then
      e.furious=true
      self.fx.popup(e.x,e.y-40,'ENRAGED!',{1,.42,.18})
      self.fx.ring(e.x,e.y-20,86,{1,.25,.1})
      for i=-2,2 do self:fire(e.x,e.y-25,-dir*130,i*48) end
      self.event=.3
    end
    audio.play('wood',.76)
    return
  end
  e.fallDir,e.fall,e.walk=dir,0,false
  self.dead[#self.dead+1]=e
  self.kills=self.kills+1
  if self.kills%4==0 then self:heal(1) end
  self.roar=max(0,self.roar-.35)
  self.fx.award(e.boss and 1800 or e.max*180,e.x,e.y-18,e.boss and 'GUARDIAN DOWN!' or e.name:upper()..'!')
  self.fx.chips(e.x,e.y-12,{1,.51,.1},9,130)
  audio.play(e.boss and 'boom' or 'combo',.88)
  if e.boss then self.finish=.85 end
end
function W:heal(amount)
  if self.health>0 then self.health=min(W.maxHealth,self.health+amount) end
end
function W:blast(x,y,r)
  for _,e in ipairs(self.foes) do
    if (e.x-x)^2+(e.y-16-y)^2<r*r then self:hit(e,2,e.x<x and -1 or 1) end
  end
end
function W:hurt(p,dir)
  if self.immune>0 or self.finish or p.dash_t>0 or self.health<=0 then return end
  self.health=self.health-1
  self.immune=1.55
  p.body:setLinearVelocity(95*dir,-164)
  p.dash_cd=0
  p.slam=false
  self.fx.ring(p.body:getX(),p.body:getY(),38,{1,.19,.36})
  audio.play('hurt')
end
function W:fire(x,y,vx,vy,friendly,ground)
  self.shots[#self.shots+1]={x=x,y=y,vx=vx,vy=vy,friend=friendly,flame=friendly,ground=ground,life=2.3}
end
function W:transform(id,x,y)
  self.form,self.power,self.bolt=id,3.6,.35
  local form=W.forms[id]
  self.fx.ring(x,y,102,form.color)
  self.fx.popup(x,y-10,form.name..'!',form.color)
  audio.play('rage',1+id*.08)
end
function W:realm()
  return self.form and W.forms[self.form].realm or self.index
end

-- A roar sends nearby projectiles back and starts a chain of barrel explosions.
function W:unleash(p,revival)
  local x,y=p.body:getPosition()
  local radius=revival and 178 or 124
  self.pulse={x=x,y=y,r=radius,t=0}
  self.immune=max(self.immune,revival and 2.8 or .75)
  self.roar=revival and 0 or W.roarDelay
  p.dash_cd=0
  for _,s in ipairs(self.shots) do
    if not s.friend and (s.x-x)^2+(s.y-y)^2<radius^2 then
      s.friend,s.vx,s.vy=true,-s.vx*1.7,-s.vy*1.7
    end
  end
  for side=-1,1,2 do
    for j=-1,1 do self:fire(x,y,side*300,j*140,true) end
  end
  self.fx.impact(x,y,radius,410)
  self.fx.popup(x,y-22,revival and 'REBORN!' or 'LAVA ROAR!',{1,.93,.27})
  audio.play('call',revival and 1.25 or .83)
end

-- Titans reach out of the background. Only the marked patch of ground is dangerous.
function W:titanStep(p,dt,slamming)
  local x,y=p.body:getPosition()
  local a=self.titan
  if not a then
    -- The third encounter belongs to the guardian arena. Two counters win an ally.
    if self.time<self.nextTitan or self.encounters>=3 then return end
    if self.encounters==1 and x<self.width*.34 then return end
    if self.encounters==2 and self.boss.x-x>395 then return end
    self.encounters=self.encounters+1
    a={age=0,id=self.index,fist=self.encounters==2,ally=self.breaks==2}
    self.titan=a
    audio.play('knock',.56)
  end
  a.age=a.age+dt
  if a.age>=4.35 then
    self.titan=nil
    self.nextTitan=self.time+1.1
    return
  end
  if a.ally then
    if a.age<.95 then return end
    a.target,a.aimY=self.boss.x,self.boss.y-22
    if a.age>=1.4 and not a.struck and self.boss.lock<=0 and abs(x-a.target)<290 then
      a.struck=true
      self:hit(self.boss,3,1)
      self.fx.impact(a.target,a.aimY,85,280)
      self.fx.award(800,a.target,a.aimY,'TITAN ASSIST!')
    end
    return
  end
  if a.age<1.45 then return end
  if not a.target then
    local vx=p.body:getLinearVelocity()
    a.target=max(35,min(self.width-35,x+max(-155,min(155,vx*.82))))
    self.event=max(self.event,1.9)
    audio.play('reply',.62)
  end
  local near=abs(x-a.target)<47
  local roaring=self.pulse and self.pulse.t<.35 and abs(self.pulse.x-a.target)<self.pulse.r
  if not a.broken and a.age<=3.08 and (roaring or near and (p.dash_t>0 or slamming)) then
    a.broken=a.age
    self.breaks=self.breaks+1
    self:heal(2)
    self.immune=max(self.immune,1.5)
    self.roar,p.dash_cd=0,0
    self.fx.impact(a.target,164,105,315)
    self.fx.award(1200,a.target,130,'TITAN BREAK!',{1,.92,.24})
    audio.play('rage',1.3)
  end
  if a.broken or a.age<2.42 or a.age>3.08 then return end
  if not a.struck then
    a.struck=true
    self.fx.impact(a.target,184,79,315)
  end
  if near and y>140 then self:hurt(p,x<a.target and -1 or 1) end
end

-- A warning stays in world coordinates even when an egg changes the realm.
function W:weatherStep(p,x,y,dt)
  self.event=self.event-dt
  if self.event<=0 then
    local realm=self:realm()
    if realm==8 then
      self.hazard=(self.hazard or 0)%6+1
      realm=self.hazard
    end
    self.event=self.boss.furious and 1.95 or 3.3-self.index*.08
    local tx=max(40,min(self.width-40,x+p.facing*(abs(p.body:getLinearVelocity())>90 and 130 or 0)))
    if realm==7 then
      self.fx.ring(x,y,48,W.forms[4].color)
      p.dash_cd=0
      if not p.slam then p.body:setLinearVelocity(p.body:getLinearVelocity(),-235) end
      audio.play('boing',1.4)
    else
      local count=realm==3 and 3 or realm==2 and 2 or 1
      for j=1,count do
        local a=tx+(j-(count+1)/2)*48
        self.weather[#self.weather+1]={x=a,realm=realm,t=-.8-(j-1)*.15}
      end
      audio.play('tap',.7)
    end
  end
  for i=#self.weather,1,-1 do
    local v=self.weather[i]
    v.t=v.t+dt
    if v.t>=0 then
      local id=v.realm
      if id==4 then
        if abs(x-v.x)<16 then self:hurt(p,-p.facing) end
        if v.t>.22 then table.remove(self.weather,i) end
      else
        if id==2 then v.y=191-v.t*173
        elseif id==6 then v.y=180-v.t*104 v.x=v.x+90*dt*math.sin(v.t*7)
        elseif id==5 then v.y=181-abs(math.sin(v.t*6))*78 v.x=v.x-139*dt
        else v.y=30+v.t*228 end
        local contact=abs(x-v.x)<17 and abs(y-v.y)<18
        if contact and p.dash_t>0 then
          self:blast(v.x,v.y,88)
          self.fx.award(125,v.x,v.y,'PARRY!')
          self.fx.ring(x,y,54,{1,.89,.35})
          table.remove(self.weather,i)
        elseif contact or v.y>=192 or v.y<25 or v.t>1.7 then
          if contact then self:hurt(p,-p.facing) end
          if v.y>=192 then self.fx.impact(v.x,186,48,97) end
          table.remove(self.weather,i)
        end
      end
    end
  end
end
function W:think(e,dt,x,y)
  e.cd,e.swing=e.cd-dt,e.swing-dt
  local dx=x-e.x
  local ai=e.ai
  if ai=='fly' then
    local hover=134+math.sin(self.time*3+e.home)*27
    if e.dive then
      e.dive=e.dive-dt
      local depth=math.sin(math.pi*max(0,e.dive)/1.2)
      e.y=hover+(192-hover)*math.min(1,depth*1.4)
      e.x=max(self.width-340,min(self.width-30,e.x+e.dir*dt*145))
      if e.dive<=0 then e.dive=nil end
      return
    end
    e.y=hover
  end
  if e.vy~=0 then
    e.vy=e.vy+dt*580
    e.y=min(192,e.y+dt*e.vy)
    if e.y==192 then e.vy=0 end
  end
  if e.lock>0 then return end
  e.walk=false
  if e.rush then
    e.x=e.x+e.dir*dt*215
    e.rush=e.rush-dt
    if e.rush<=0 then e.rush=nil end
  elseif e.wind then
    e.wind=e.wind-dt
    if e.wind<=0 then
      e.wind,e.swing=nil,.23
      e.pattern=e.pattern+1
      if e.boss and ai=='fly' and e.pattern%2==1 then
        e.dive=1.2
      elseif e.boss and e.pattern%3==0 then
        for j=-1,1 do self:fire(e.x,e.y-26,e.dir*142,e.aim+j*43) end
      elseif ai=='rush' or ai=='jump' then
        e.rush=.48
        if ai=='jump' then e.vy=-235 end
      elseif ai=='quake' then
        for side=-1,1,2 do self:fire(e.x,182,side*154,0,false,true) end
        self.fx.ring(e.x,185,55,{1,.3,.12})
      else self:fire(e.x,e.y-22,e.dir*142,e.aim) end
      audio.play('slam',e.boss and .65 or 1.3)
      e.cd=e.boss and (e.hp<=e.max/2 and .6 or 1) or 1.65
    end
  else
    e.dir=dx<0 and -1 or 1
    local reach=(ai=='rush' or ai=='jump') and 113 or 224
    if e.cd<=0 and abs(dx)<reach then
      e.wind=e.boss and .55 or .62
      e.aim=(y-e.y+22)*142/max(abs(dx),24)
    elseif abs(dx)>43 and abs(e.x-e.home)<118 then
      e.walk=true
      e.x=e.x+e.dir*dt*(ai=='rush' and 49 or 26)
    end
  end
  e.x=max(24,min(self.width-28,e.x))
end
function W:update(p,dt,slamming,raging,dash,roar)
  local x,y=p.body:getPosition()
  local vx,vy=p.body:getLinearVelocity()
  self.time=self.time+dt
  self.immune=max(0,self.immune-dt)
  self.roar=max(0,self.roar-dt)
  if self.pulse then
    self.pulse.t=self.pulse.t+dt
    if self.pulse.t>.52 then self.pulse=nil end
  end
  for i=#self.dead,1,-1 do
    local e=self.dead[i]
    e.fall=e.fall+dt/(e.boss and .95 or .6)
    if e.fall>.65 then table.remove(self.dead,i) end
  end
  if self.finish then
    if self.titan and self.titan.ally and self.titan.struck then
      self.titan.age=self.titan.age+dt
    else self.titan=nil end
    self.shots={}
    self.weather={}
    self.finish=self.finish-dt
    if self.finish<=0 then return 'clear' end
    return
  end
  self.power=max(0,self.power-dt)
  if self.power<=0 then self.form=nil end
  for _,egg in ipairs(self.eggs) do
    if not egg.taken and abs(x-egg.x)<21 and abs(y-egg.y)<26 then
      egg.taken=true
      self:transform(egg.id,x,y)
    end
  end
  if roar and self.roar<=0 then self:unleash(p,false) end
  if dash and (self.form==1 or raging) then
    self:fire(x,y,p.facing*445,0,true)
    if self.form==1 and raging then self:fire(x,y,p.facing*390,-111,true) end
  end
  self:titanStep(p,dt,slamming)
  self:weatherStep(p,x,y,dt)
  local clock=dt*(self.form==3 and .45 or 1)
  self.bolt=self.bolt-dt
  for _,v in ipairs(self.vents) do
    local cycle=(self.time+v.phase)%3.4
    v.warn,v.active=cycle>2,cycle>2.85
    if v.active and abs(x-v.x)<15 and y>144 and self.form~=1 then self:hurt(p,-p.facing) end
  end
  for _,e in ipairs(self.foes) do
    e.lock,e.flash=e.lock-dt,e.flash-dt
    if e.hp>0 and abs(x-e.x)<330 then
      self:think(e,clock,x,y)
      local dx,dy=x-e.x,y-e.y
      if self.form==4 and self.bolt<=0 and abs(dx)<165 then
        self.bolt=.93
        self.lightning={x=e.x,y=e.y-15,t=.15}
        self:blast(e.x,e.y-15,70)
      end
      if e.hp>0 and e.lock<=0 and abs(dx)<12+10*e.scale and dy<6 and dy>-(10+31*e.scale) then
        local stomp=vy>65 and dy<-16*e.scale
        if p.dash_t>0 or slamming or stomp or (raging or self.form==2) and not e.boss then
          self:hit(e,(slamming or raging) and 2 or 1,p.facing)
          p.dash_cd=0
          if slamming or stomp then
            p.slam=false
            p.body:setLinearVelocity(vx,-237)
          end
        else self:hurt(p,dx<0 and -1 or 1) end
      end
    end
  end
  if self.lightning then self.lightning.t=self.lightning.t-dt end
  for i=#self.shots,1,-1 do
    if self.finish then break end
    local s=self.shots[i]
    local step=s.friend and dt or clock
    s.x,s.y,s.life=s.x+s.vx*step,s.y+s.vy*step,s.life-step
    if s.friend then
      for _,e in ipairs(self.foes) do
        if e.hp>0 and abs(s.x-e.x)<20 and abs(s.y-e.y+18)<25 then
          if not e.boss or abs(x-e.x)<290 then self:hit(e,2,s.vx<0 and -1 or 1) end
          s.life=0
          break
        end
      end
    elseif abs(x-s.x)<14 and abs(y-s.y)<14 then
      if p.dash_t>0 then s.friend,s.vx,s.vy=true,-s.vx*1.65,-s.vy*1.65
      else self:hurt(p,s.vx<0 and -1 or 1) s.life=0 end
    end
    if s.life<=0 or s.y>208 or s.y<0 then table.remove(self.shots,i) end
  end
  if self.health<=0 then
    if not self.revive then return 'failed' end
    self.revive,self.health=false,4
    self:transform(1,x,y)
    self:unleash(p,true)
    p.body:setLinearVelocity(0,-260)
  end
end
return W
