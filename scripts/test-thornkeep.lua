-- Run from the repository root with luajit scripts/test-thornkeep.lua.
package.path='games/thornkeep/?.lua;'..package.path
local B=require 'battle'
local gear=require 'gear'

local function fight(mount,weapon)
  local p={mount=mount,weapon=weapon or 1,armor=5,xp=0,vigor=0,edge=0}
  return B.new(p,1,function() end)
end

for id,mount in ipairs(gear.mounts) do
  for _,fps in ipairs({60,120,144}) do
    local b=fight(id)
    local h=b.h
    local x=h.x
    b:action('x',1,0)
    for _=1,math.ceil(.2*fps) do b:update(1/fps,0,0) end
    assert(math.abs(h.x-x-.18*mount.charge)<.001,mount.name..' charge distance')
    b:action('x',1,0)
    assert(b.roll==0,'Charge ignored its cooldown')
  end
  local b=fight(id)
  local h,e=b.h,b.foes[1]
  h.hp=h.max-10
  e.x,e.y=h.x+35,h.y
  b:action('x',1,0)
  for _=1,20 do b:update(1/60,0,0) end
  assert(b.combo==1 and e.hp<e.max,'Charge must hit once per enemy')
  assert((e.stun>0)==(id==3),'War Boar stun')
  assert(h.hp==h.max-(id==4 and 7 or 10),'Nightmare heal')
  for _,dir in ipairs({-1,1}) do
    b=fight(id)
    b.h.x=dir<0 and 35 or 365
    b:action('x',dir,0)
    b:update(1/60,0,0)
    assert(b.h.x>=31 and b.h.x<=369 and b.h.dir==dir,'Screen boundary')
  end
end

for id,w in ipairs(gear.weapons) do
  local b=fight(1,id)
  local e=b.foes[1]
  e.x,e.y=b.h.x+28,b.h.y
  b:attack(true)
  if w[5]>100 then
    local count=w[6]==5 and 5 or w[6]==2 and 2 or 1
    assert(#b.shots==count and b.shots[1].lift>0,w[1]..' shot pattern')
  end
  for _=1,20 do b:projectiles(1/60) end
  assert(e.hp<e.max,w[1]..' missed at close range')
end

local b=fight(1,3)
b.foes={}
b:attack(false)
for _=1,48 do b:projectiles(1/60) end
assert(#b.shots==0,'Bow exceeded its range')

b=fight(nil)
b.h.cd=.08
b:action('z',0,0)
for _=1,6 do b:update(1/60,0,0) end
assert(b.h.swing>0,'Buffered attack did not fire')

local function incoming()
  local battle=fight(1)
  local orc=battle.foes[1]
  orc.x,orc.y,orc.dir,orc.wind=battle.h.x+32,battle.h.y,-1,.01
  battle.foes={orc}
  battle:action('d',0,0)
  return battle,orc
end
local guard,orc=incoming()
guard:update(1/60,0,0)
assert(guard.h.hp==guard.h.max and orc.stun>0 and math.floor(guard.focus)==85,'Melee parry failed')
guard:attack(false)
assert(orc.max-orc.hp>gear.weapons[1][3] and guard.counter==0,'Counter did not land')

local early,lateOrc=incoming()
lateOrc.wind=.31
for _=1,20 do early:update(1/60,0,0) end
assert(early.h.hp<early.h.max and early.guardCD>0,'Early guard blocked a late strike')

local reflect,archer=incoming()
archer.kind='Spider'
reflect:shoot(archer,-147,0,5)
for _=1,30 do reflect:projectiles(1/60) end
assert(archer.hp<archer.max and reflect.slow==0 and reflect.h.hp==reflect.h.max,'Web reflection failed')

local chain=fight(1)
local brute=chain.foes[2]
chain.foes={brute}
brute.x,brute.y=chain.h.x+30,chain.h.y
for _=1,3 do chain.h.cd=0 chain:attack(false) end
assert(chain.h.heavy and chain.strikes==0 and brute.push>200,'Missing third strike')

local function bossCast()
  local battle=fight(1)
  local boss=battle.foes[1]
  boss.boss,boss.max,boss.hp=true,1000,690
  battle.foes={boss}
  battle:enemy(boss,1/60)
  assert(boss.cast and boss.cast.y==battle.h.y,'Cast did not lock its lane')
  return battle,boss
end
local interrupt,lord=bossCast()
interrupt:hurt(lord,91)
assert(not lord.cast and lord.stun>1 and interrupt.focus==100,'Cast did not break')
for _,move in ipairs({false,true}) do
  local battle,boss=bossCast()
  if move then battle.h.y=141 end
  for _=1,110 do battle:enemy(boss,1/60) end
  assert(not boss.cast and (battle.h.hp==battle.h.max)==move,'Cast hit outside its lane or missed inside')
end
-- A fallen enemy leaves combat immediately. Loot and resurrection must only happen once.
local function lastEnemy(kind)
  local battle=fight(1)
  battle.wave=battle.waves
  local enemy=battle.foes[1]
  battle.foes={enemy}
  enemy.kind=kind
  battle:hurt(enemy,enemy.hp)
  for _=1,5 do battle:update(1/60,0,0) end
  return battle,enemy
end
local win=lastEnemy('Orc')
assert(win.done=='won' and #win.foes==0 and win.finish>0,'Final blow lost its animation')
for _=1,60 do win:animate(1/60) end
assert(win.finish==0 and #win.fx==0 and win.gold==6 and win.kills==1,'Defeat did not settle cleanly')
local split=lastEnemy('Slime')
assert(#split.foes==2 and split.kills==1 and not split.done,'Slime split ended the wave')
local revive,skeleton=lastEnemy('Skeleton')
assert(skeleton.raised and revive.gold==0 and revive.kills==0,'Resurrection paid loot')
revive:hurt(skeleton,skeleton.hp)
for _=1,5 do revive:update(1/60,0,0) end
assert(revive.kills==1 and revive.done=='won','Skeleton did not fall on its second defeat')
print('Thornkeep combat tests passed')
