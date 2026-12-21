-- Run from the repository root with luajit scripts/test-chicken.lua.
package.path='games/chicken/?.lua;'..package.path
local function noop() end
package.loaded.audio={play=noop}
local Wild=require 'wild'
local dt=1/60

local function game(index)
  local w=Wild.new(index,{award=noop,chips=noop,popup=noop,ring=noop,impact=noop})
  w:build(noop,noop,noop)
  local body={x=90,y=182,vx=0,vy=0}
  function body:getPosition() return self.x,self.y end
  function body:getX() return self.x end
  function body:getY() return self.y end
  function body:getLinearVelocity() return self.vx,self.vy end
  function body:setLinearVelocity(x,y) self.vx,self.vy=x,y end
  return w,{body=body,facing=1,dash_t=0,dash_cd=1}
end

for index,map in ipairs(Wild.maps) do
  local w,p=game(index)
  assert(w.boss==w.foes[#w.foes] and w.boss.name==map.lord)
  local seen={}
  for _,egg in ipairs(w.eggs) do
    p.body.x,p.body.y=egg.x,egg.y
    w:update(p,dt)
    assert(egg.taken and w.form==egg.id and w:realm()==Wild.forms[egg.id].realm)
    seen[egg.id]=true
  end
  for id in ipairs(Wild.forms) do assert(seen[id],map.name..' lacks an egg') end
  w.power=dt
  w:update(p,dt)
  assert(w.form==nil and w:realm()==index,'The realm did not reset')

  w,p=game(index)
  w.event=0
  w:weatherStep(p,90,182,dt)
  if index==7 then
    assert(p.dash_cd==0 and p.body.vy<0,'The rainbow bounce must reset dash')
  else
    assert(w.weather[1].t<0 and w.health==Wild.maxHealth,'Missing hazard warning')
    local impacts=0
    w.fx.impact=function() impacts=impacts+1 end
    for _=1,150 do w:weatherStep(p,500,182,dt) end
    assert(#w.weather==0 and w.health==Wild.maxHealth,'Hazard outlived its attack')
    if index==1 or index==8 then assert(impacts==1,'Missing meteor impact') end
    if index==3 then assert(impacts==3,'Missing icicle impacts') end
  end
end

local w,p=game(1)
w:transform(1,90,182)
w:update(p,dt,false,false,true)
assert(w.shots[1].friend and w.shots[1].vx>0,'Inferno dash must fire a shot')
w:transform(2,90,182)
p.body.x=w.foes[1].x
w:update(p,dt)
assert(w.kills==1 and w.health==Wild.maxHealth,'Acid contact failed')

w,p=game(2)
w:transform(3,90,182)
w:fire(200,100,-100,0)
w:update(p,dt)
assert(w.shots[1].x>200-100*dt,'Frost did not slow the shot')
w:transform(4,90,182)
w.bolt=0
p.body.x=w.foes[1].x-100
w:update(p,dt)
assert(w.lightning and w.kills==1,'Thunder did not strike')

w,p=game(2)
p.body.x=w.boss.x
w:transform(2,p.body.x,182)
w:update(p,dt,false,true)
assert(w.health==Wild.maxHealth-1 and w.boss.hp==w.boss.max,'Acid and rage bypassed the guardian')
w:hit(w.boss,4,1)
assert(w.boss.furious and #w.shots==5,'Missing second phase')

-- A reflected shot can kill the guardian while other shots remain in the loop.
w,p=game(2)
w.boss.hp=1
p.body.x=w.boss.x-60
p.dash_t=.2
w:fire(p.body.x-90,110,-140,0)
w:fire(p.body.x,182,-140,0)
w:update(p,dt)
assert(w.shots[2].friend and w.shots[2].vx>0,'Dash did not reflect the shot')
local result
for _=1,100 do
  result=w:update(p,dt)
  if result then break end
end
assert(result=='clear' and w.boss.hp==0 and #w.shots==0 and w.health==Wild.maxHealth)

for id in ipairs(Wild.maps) do
  w,p=game(id)
  w.time=1
  for _=1,110 do w:titanStep(p,dt) end
  assert(w.titan.id==id and w.titan.target==p.body.x and w.health==8,'Missing titan warning')
  for _=1,100 do w:titanStep(p,dt) end
  assert(w.titan.struck and w.health==7,'A titan attack must cost one heart')
  for _=1,60 do w:titanStep(p,dt) end
  assert(not w.titan,'The titan did not retreat')
  w.time=8
  w.health,p.body.vx,p.body.x=4,0,w.width*.4
  for _=1,105 do w:titanStep(p,dt) end
  assert(w.titan.fist and w.titan.target,'Expected a fist attack')
  p.dash_t=.1
  for _=1,100 do w:titanStep(p,dt) end
  assert(w.titan.broken and w.breaks==1 and w.health==6,'Titan counter must heal exactly once')
end

w,p=game(1)
w.time=1
for encounter=1,2 do
  p.body.x=w.width*(encounter==1 and .15 or .45)
  for _=1,92 do w:titanStep(p,dt) end
  w:unleash(p,false)
  for _=1,180 do w:titanStep(p,dt) end
  w.time=w.time+6
  w.pulse=nil
  assert(w.breaks==encounter and w.roar==0,'Roar did not counter the titan')
end
for _=1,80 do w:titanStep(p,dt) end
assert(not w.titan,'An ally must wait for the guardian')
p.body.x=w.boss.x-230
for _=1,160 do w:titanStep(p,dt) end
assert(w.titan.ally and w.titan.struck and w.boss.hp==w.boss.max-3,'Missing titan assist')

w,p=game(1)
w:fire(130,182,-128,0)
w:update(p,dt,false,false,false,true)
assert(w.shots[1].friend and w.shots[1].vx>0 and #w.shots==7,'Roar must reflect shots and launch six flames')
w:update(p,dt,false,false,false,true)
assert(#w.shots==7 and w.roar>0,'Roar ignored its cooldown')
w.health,w.immune=1,0
w:hurt(p,1)
assert(w:update(p,dt)==nil and w.health==4 and not w.revive and w.form==1,'Missing phoenix revival')
w:hurt(p,1)
assert(w.health==4 and w.roar==0,'Revival must protect the chicken and restore roar')
w.health,w.immune=1,0
w:hurt(p,1)
assert(w:update(p,dt)=='failed','Revival must only work once')
print('Lava Chicken world tests passed')
