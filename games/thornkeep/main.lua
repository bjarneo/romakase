local art,gear,B=require 'art',require 'gear',require 'battle'
local music=require 'music'
local atlas,monster=require 'atlas',require 'monsters'
local hunt
local g,fs=love.graphics,love.filesystem
local box,text,tint=art.box,art.text,art.tint
local floor,min,max=math.floor,math.min,math.max
local ink,gold,ice,red,white='191332','ffda48','65faff','ff4969','fff8df'
local mode,stage,tab,item,clock='title',1,1,1,0
local p,b,canvas,pad,notice,untilTime
local sounds={}
local fields={'cleared','xp','gold','weapon','armor','charm','edge','vigor','score','crit','haste','drain','best','hunts','mount','onFoot'}
local tabs={'WEAPONS','ARMOR','CHARMS','FORGE','STABLE'}
local slots={'weapon','armor','charm',[5]='mount'}
local sizes={24,6,6,2,#gear.mounts}
local function notify(s)
  notice,untilTime=s,clock+2
end
local function save(pendingSale)
  local numbers={}
  -- If the game closes on the reward screen, keep the sale value.
  for i,k in ipairs(fields) do numbers[i]=k=='gold' and p.gold+(pendingSale or 0) or p[k] end
  if not fs.write('campaign.txt',table.concat(numbers,' ')) then notify('SAVE FAILED') end
end
local function loadProgress()
  local data=fs.read('campaign.txt') or ''
  local values={}
  for n in data:gmatch('%d+') do values[#values+1]=tonumber(n) end
  local state={}
  for i,k in ipairs(fields) do state[k]=values[i] or 0 end
  local mount=gear.mounts[state.mount]
  if not mount or mount.stage>state.cleared then state.mount=1 end
  if (#values~=13 and #values~=14 and #values~=#fields) or state.cleared>30 or not gear.armor[state.armor] or not gear.weapons[state.weapon] or state.charm>6 then
    return {cleared=0,xp=0,gold=0,weapon=1,armor=5,charm=0,edge=0,vigor=0,score=0,crit=0,haste=0,drain=0,best=0,hunts=0,mount=1,onFoot=0}
  end
  return state
end
local function sound(name)
  local s=sounds[name]
  if s then s:stop() s:play() end
end
local function audio()
  if not love.audio then return end
  for name,v in pairs({swing={300,40,.1},hit={174,50,.12},hurt={97,29,.3},loot={660,1320,.18},
      guard={740,460,.09},parry={980,1750,.25},heavy={145,26,.25},warning={93,370,.65},
      fall={250,45,.21},crash={155,30,.48},
      power={150,930,.22},select={385,518,.08},won={392,1176,.72},lost={230,45,.86}}) do
    local n=floor(22050*v[3])
    local data=love.sound.newSoundData(n,22050,16,1)
    local phase=0
    for i=0,n-1 do
      local u=i/n
      phase=phase+(v[1]+u*(v[2]-v[1]))/22050
      local a=math.sin(phase*math.pi*2)
      if name=='swing' or name=='hit' or name=='fall' or name=='crash' then a=a*.4+math.random()-.5 end
      data:setSample(i,.24*a*(1-u))
    end
    sounds[name]=love.audio.newSource(data)
  end
end
function love.load()
  art.load()
  canvas=g.newCanvas(400,225)
  love.mouse.setVisible(false)
  audio()
  p=loadProgress()
  stage=min(30,p.cleared+1)
  pad=love.joystick.getJoysticks()[1]
end
local function down(k,button)
  return love.keyboard.isDown(k) or pad and pad:isConnected() and pad:isGamepadDown(button)
end
local function axes()
  local x=(down('right','dpright') and 1 or 0)-(down('left','dpleft') and 1 or 0)
  local y=(down('down','dpdown') and 1 or 0)-(down('up','dpup') and 1 or 0)
  if x==0 and y==0 and pad and pad:isConnected() and pad:isGamepad() then
    local function axis(name)
      local value=pad:getGamepadAxis(name)
      return value>.35 and 1 or value<-.35 and -1 or 0
    end
    x,y=axis('leftx'),axis('lefty')
  end
  return x,y
end
local function start(endless)
  if endless then hunt=nil end
  b=B.new(p,stage,sound,endless,hunt)
  mode='battle'
  notice=nil
end
local function unlock(t,i)
  if t==5 then return gear.mounts[i].stage end
  if t==1 then return max(0,i-4) end
  if t==2 then return i==6 and 25 or 0 end
  if t==3 then return i*5 end
  return 0
end
local function forge(i)
  local k=i==1 and 'edge' or 'vigor'
  return k,55+p[k]*25
end
local function equip()
  if unlock(tab,item)>p.cleared then notify('CLEAR BATTLE '..unlock(tab,item)..' FIRST') return end
  if tab==4 then
    local k,cost=forge(item)
    if p[k]>=12 then notify('MAXIMUM RANK') return end
    if p.gold<cost then notify('NEED '..(cost-p.gold)..' MORE GOLD') return end
    p.gold,p[k]=p.gold-cost,p[k]+1
  else
    p[slots[tab]]=item
    if tab==5 then p.onFoot=0 end
  end
  sound('loot')
  save()
end
local function input(k)
  if k=='escape' or k=='return' and love.keyboard.isDown('rshift') then love.event.quit() return end
  local go=k=='z' or k=='x' or k=='return'
  local dx=k=='left' and -1 or k=='right' and 1 or 0
  local dy=k=='up' and -1 or k=='down' and 1 or 0
  if mode=='won' and b.finish>0 then return end
  if mode=='battle' then
    if k=='p' or k=='return' then mode='pause'
    elseif k=='m' and b.roll<=0 then
      p.onFoot=1-p.onFoot
      b.h.mount=p.onFoot==0 and p.mount or nil
      sound('select')
      save()
    else b:action(k,axes()) end
    return
  end
  sound('select')
  if mode=='title' and go then mode='camp'
  elseif mode=='camp' then
    if dx~=0 then
      if hunt then hunt=nil else stage=max(1,min(30,stage+dx)) end
    elseif dy~=0 then
      local branch=dy<0 and 1 or 2
      if hunt==branch then hunt=nil else hunt=branch end
    end
    if k=='x' then mode,tab,item='gear',1,p.weapon
    elseif k=='s' then mode='help'
    elseif go and atlas.locked(p,stage,hunt) then
      notify('CLEAR BATTLE '..(p.cleared+1)..' FIRST')
    elseif k=='c' and p.cleared>=5 and stage<=p.cleared+1 then start(true)
    elseif go then start() end
  elseif mode=='gear' then
    if dx~=0 then
      tab=(tab-1+dx)%#tabs+1
      item=max(1,p[slots[tab]] or 1)
    end
    item=(item-1+dy)%sizes[tab]+1
    if k=='x' then mode='camp' notice=nil elseif go then equip() end
  elseif mode=='help' and (go or k=='s') then mode='camp'
  elseif mode=='pause' then
    if k=='x' then mode='camp' elseif go or k=='p' then mode='battle' end
  elseif mode=='lost' then
    if go then start(b.endless) elseif k=='s' then mode='camp' end
  elseif mode=='won' and go then
    if b.ring then
      if k=='x' then p.gold=p.gold+b.ring.price
      else p.crit,p.haste,p.drain=b.ring.crit,b.ring.haste,b.ring.drain end
      save()
    end
    mode=stage==30 and not hunt and 'ending' or 'camp'
    if hunt then hunt=nil else stage=min(30,stage+1) end
  elseif mode=='ending' and go then mode='camp' end
end
function love.keypressed(k,_,repeatKey)
  art.gamepad=false
  if not repeatKey then input(k) end
end
local buttons={a='z',b='x',x='s',y='c',leftshoulder='d',rightshoulder='m',start='return',dpup='up',dpdown='down',dpleft='left',dpright='right'}
function love.gamepadpressed(j,key)
  pad=j
  art.gamepad=true
  if j:isGamepadDown('back') and j:isGamepadDown('start') then love.event.quit()
  elseif buttons[key] then input(buttons[key]) end
end
function love.focus(focused)
  if not focused and mode=='battle' then mode='pause' end
end
local function reward()
  local first=stage>p.cleared
  b.reward=''
  if hunt then
    if not atlas.done(p,b.r,hunt) then
      p.hunts=p.hunts+atlas.bit(b.r,hunt)
      b.gold=b.gold+100
      b.reward='BOUNTY PAID'
    end
  elseif first then
    p.cleared=stage
    b.gold=b.gold+30+stage*2
    if stage<=20 then b.reward='NEW: '..gear.weapons[stage+4][1] end
    if stage%5==0 then b.reward=b.reward..' + '..gear.charms[stage/5]:match('%a+') end
    if stage==25 then b.reward='DRAGON SCALE'..b.reward end
    for _,mount in ipairs(gear.mounts) do
      if mount.stage==stage then b.newMount=mount.name end
    end
  end
  p.gold,p.xp=p.gold+b.gold,p.xp+b.xp
  p.score=p.score+b.kills*100+b.h.hp*5+stage*25
  if hunt or b.m==3 or b.m==5 then
    local rank=b.r+(b.m==5 and 2 or 0)
    local crit=math.random(0,rank*2)
    local drain=math.random(0,floor((rank*2-crit)/3))
    b.ring={crit=crit,drain=drain,haste=rank*2-crit-drain*3,price=rank*18}
  end
  save(b.ring and b.ring.price)
end
function love.update(dt)
  clock=clock+dt
  if mode~='pause' then music(dt,mode=='battle',math.ceil(stage/5)) end
  if notice and clock>=untilTime then notice=nil end
  if mode=='won' and b.finish>0 then
    dt=min(dt,.1)
    b:animate(dt)
    b.h.swing=b.h.swing-dt
    b.h.flash=b.h.flash-dt
    b.roll=max(0,b.roll-dt)
    if b.finish==0 then sound('won') end
  end
  if mode~='battle' then return end
  local dx,dy=axes()
  dt=min(dt,.1)
  while dt>0 do
    local step=min(dt,1/60)
    b:update(step,dx,dy,down('z','a'),down('s','x'))
    dt=dt-step
    if b.done then
      mode=b.done
      if mode=='won' then reward() end
      if b.endless then
        p.best=max(p.best,b.kills)
        p.gold=p.gold+b.gold
        p.xp=p.xp+b.xp
        save()
      end
      if mode~='won' or b.finish==0 then sound(mode) end
      break
    end
  end
end

local function panel(x,y,w,h)
  box(ink,x-2,y-2,w+4,h+5)
  box('a87556',x,y,w,h)
  box('ffe39a',x,y,w,1)
  box('33254b',x+1,y+1,w-2,h-2)
  box('211938',x+3,y+3,w-6,h-6)
  for _,i in ipairs({x,x+w-3}) do for _,j in ipairs({y,y+h-3}) do box(gold,i,j,3,3) end end
end
local function bar(x,y,w,h,f,c)
  box(ink,x-2,y-2,w+4,h+4)
  box('513356',x,y,w,h)
  local n=floor(w*max(0,min(1,f)))
  box(c,x,y,n,h) box(white,x,y,n,1,.66)
end
local function model(x,y,z,w,a)
  art.knight({hero=true,x=x,y=y,weapon=w or p.weapon,armor=a or p.armor,dir=1},clock,z)
end
local function title()
  text('THORNKEEP',200,9,gold,5)
  text('THE SIX STOLEN SEALS',200,51,white,1)
  for i=-2,2 do model(190+i*67,181-math.abs(i)*6,3-math.abs(i)*.6,({3,6,1,7,2})[i+3],({1,4,5,3,2})[i+3]) end
  panel(92,192,216,22)
  text(p.cleared>0 and 'Z / X    CONTINUE CAMPAIGN' or 'Z / X    START CAMPAIGN',200,199,ice)
end
local function camp()
  atlas.draw(stage,hunt,p,clock)
end
local function ringStats(r)
  return 'CRIT '..r.crit..'  HASTE '..r.haste..'  DRAIN '..r.drain
end
local function armory()
  panel(12,11,376,201)
  for i,name in ipairs(tabs) do text(name,52+(i-1)*74,22,i==tab and gold or 'ab91ba') end
  local a=gear.armor[tab==2 and item or p.armor]
  local w=gear.weapons[tab==1 and item or p.weapon]
  if tab==5 then
    art.knight({hero=true,x=78,y=151,weapon=p.weapon,armor=p.armor,dir=1,mount=item,walk=true},clock,2)
  else model(80,151,2.5,tab==1 and item or p.weapon,tab==2 and item or p.armor) end
  text('GOLD '..p.gold,82,164,gold)
  text('UP/DOWN   '..item..'/'..sizes[tab],267,47,ice)
  local lines
  if tab==1 then
    lines={w[1],'POWER '..w[3]..'   REACH '..w[5],string.format('%.2F SEC PER HIT',w[4]),gear.moves[w[6]],gear.effects[w[6]]}
  elseif tab==2 then lines={a[1],'BLOCK '..a[2]..' PCT','SPEED '..a[3]}
  elseif tab==3 then lines={gear.charms[item]:match('%a+'),gear.charms[item]:match(': (.+)'), 'ONE CHARM AT A TIME','WORN RING',ringStats(p)}
  elseif tab==5 then
    local mount=gear.mounts[item]
    lines={mount.name,'+'..mount.speed..' PCT SPEED',mount.skill..'   '..mount.cooldown..' SEC',mount.effect,'M / RB   MOUNT OR DISMOUNT'}
  else
    local k,cost=forge(item)
    lines={item==1 and 'EDGE' or 'VIGOR','RANK '..p[k]..'/12',item==1 and '+12 PCT BASE DAMAGE' or '+12 MAX HEALTH',p[k]==12 and 'MAX' or cost..' GOLD','ALL LOADOUTS'}
  end
  for i,s in ipairs(lines) do text(s,266,68+(i-1)*19,i==1 and gold or i==4 and ice or white,i==1 and #s<17 and 2 or 1) end
  local req=unlock(tab,item)
  local equipped=p[slots[tab]]==item and (tab~=5 or p.onFoot==0)
  text(req>p.cleared and 'CLEAR BATTLE '..req or equipped and 'EQUIPPED' or tab==4 and 'Z UPGRADE' or 'Z EQUIP',266,170,ice)
  text('LEFT/RIGHT CATEGORY     X RETURN',200,194)
end
local function guide()
  panel(25,14,350,196)
  text('FIELD GUIDE',200,26,gold,2)
  for i,s in ipairs({'ARROWS OR D-PAD   MOVE AND CHANGE LANES','Z / A   HOLD TO ATTACK THE NEAREST FOE',
    'X / B   CHARGE OR ROLL ON FOOT','S / PAD X   SPECIAL COSTS 50 FOCUS','C / PAD Y   DRINK A RED POTION',
    'P / START   PAUSE OR RETREAT','M / RB   MOUNT OR DISMOUNT','D / LB   PARRY JUST BEFORE IMPACT',
    'PARRY SHOTS TO REFLECT THEM. DODGE FIRE.', 'HIT THREE TIMES FOR A HEAVY MELEE STRIKE.',
    'TAKE THE CHEST OR VISIT THE SHRINE.'}) do text(s,200,39+i*13,i<=8 and white or ice) end
  text('Z / X   RETURN',200,193,gold)
end

local function potion(x,y)
  box(ink,x-5,y-9,11,10) box(ink,x-3,y-13,7,5) box(gold,x-2,y-12,5,2)
  box(red,x-3,y-7,7,6) box(white,x-3,y-7,2,3)
end
local function crossroads(f)
  local x=f.x
  box(ink,x-13,137,26,18) box('9a432e',x-11,139,22,14)
  box(gold,x-11,140,22,2) box(gold,x-11,145,22,1)
  for i=-9,9,18 do box('ffd053',x+i-1,139,2,14) end
  box(ink,x-3,143,6,7) box(gold,x-2,144,4,5)
  box(ink,x-13,198,26,5) box('9890bf',x-11,199,22,2)
  box(ink,x-9,185,18,13) box('6f6a94',x-7,187,14,11)
  box(ice,x-1,188,2,9) box(ice,x-4,190,8,2)
  for i=-6,6 do
    local w=6-math.abs(i)
    box(ink,x-w-2,174+i+math.sin(b.time*4)*2,2*w+4,1)
    box(ice,x-w,174+i+math.sin(b.time*4)*2,2*w+1,1)
  end
  text('+'..f.price..'G',x,124,gold) text('HEAL',x,205,ice)
end
local fragments={Slime='95f153',Skeleton='fff6cf',Golem='b5abd9',Lich='a284ff',Daemon='ff6145',Drake='ff9535'}
local function falling(f,cam)
  local e=f.v
  local u=1-f.t/f.max
  local fly=min(1,u/.62)
  local travel=e.kind=='Slime' and 0 or e.boss and 12 or 27
  local x=max(cam+15,min(cam+385,f.x+e.fallDir*travel*fly*(2-fly)))
  if u<.64 then
    g.push() g.translate(floor(x-f.x),0)
    monster(e,b.time,u)
    g.pop()
  end
  if u>.5 then
    local age=(u-.5)*2
    local color=fragments[e.kind] or 'f3c08c'
    for i=1,e.boss and 23 or 12 do
      local vx=math.cos(i*2.4)*(16+i%5*4)*age
      local vy=(8+i%7*4)*4*age*(1-age)
      local size=math.ceil(3*(1-age))
      box(i%4==0 and white or color,x+vx,f.y-5-vy,size,size,1-age*age)
    end
  end
  if u>.22 then
    local age=(u-.22)/.78
    local y=f.y-8-32*4*age*(1-age)
    local w=1+floor(2*math.abs(math.cos(age*10)))
    box(ink,x-w-1,y-5,2*w+3,10) box(gold,x-w,y-4,2*w+1,8)
    box(white,x-w,y-3,1,4)
  end
end
local function field()
  local h=b.h
  h.roll=b.roll
  h.parry=b.parry
  local cam=floor(b.cam)
  g.push() g.translate(-cam,0)
  for _,f in ipairs(b.fx) do if f.kind=='fall' then falling(f,cam) end end
  if b.fork and not b.fork.taken then crossroads(b.fork) end
  for _,a in ipairs(b.hazards) do
    box(red,a.x-a.w,a.y-a.h,2*a.w,2*a.h,.45)
    for i=-1,1,2 do box(gold,a.x-a.w,a.y+i*a.h,2*a.w,1) end
    text('!',a.x,a.y-7,a.t<.4 and red or gold,2)
  end
  if b.crystal then
    local c=b.crystal
    for i=-16,16 do
      local w=10-floor(math.abs(i)*.58)
      box(ink,c.x-w-2,c.y-21+i,w*2+5,1) box('2472df',c.x-w,c.y-21+i,w*2,1) box(ice,c.x-w,c.y-21+i,w,1)
    end
    bar(177,135,46,4,c.hp/c.max,ice)
  end
  for _,d in ipairs(b.drops) do potion(d.x,d.y) end
  local actors,warnings={},{}
  for _,e in ipairs(b.foes) do
    actors[#actors+1]=e
    if e.cast then
      local y=e.cast.y
      box(red,cam,y-22,400,44,.3+.13*math.sin(b.time*16))
      for side=-1,1,2 do
        box(gold,cam,y+side*22,400,2)
        local edge=22*e.cast.left/1.8
        box(red,cam,y+side*edge,400,2)
      end
    elseif e.wind and e.charge then
      box(red,math.min(e.x,e.x+110*e.dir),e.y-11,110,22,.45)
    elseif e.wind and (e.kind=='Ogre' or e.kind=='Golem') then
      tint(red,.42) g.ellipse('fill',e.x,e.y,67,28)
      tint(gold) g.ellipse('line',e.x,e.y,67,28)
    elseif e.wind and gear.weapons[e.weapon][5]>100 then
      for i=10,gear.weapons[e.weapon][5],9 do
        local y=e.y+i*e.aim/147
        if y>=138 and y<=210 then box(red,e.x+i*e.dir,y,4,2,.8) end
      end
    elseif e.wind then
      local reach=gear.weapons[e.weapon][5]+6
      box(red,math.min(e.x,e.x+reach*e.dir),e.y-16,reach,32,.28)
    end
  end
  table.sort(actors,function(a,c) return a.y<c.y end)
  actors[#actors+1]=h
  for _,e in ipairs(actors) do
    if e.hero then
      art.knight(h,b.time)
      local cue=b.parry>0 and 'GUARD' or b.counter>0 and 'COUNTER' or b.slow>0 and 'WEB' or 'P1'
      text(cue,e.x,e.y-(e.mount and 68 or 51),b.counter>0 and gold or ice)
      if b.parry>0 then
        tint(ice,.2) g.ellipse('fill',h.x,h.y-22,30,32)
        tint(ice) g.ellipse('line',h.x,h.y-22,30,32)
      end
      if (b.recover or 0)>0 then bar(e.x-10,e.y+1,20,2,1-b.recover/b.cooldown,ice) end
    else
      local y=monster(e,b.time)
      if not e.boss then bar(e.x-13,y,26,3,e.hp/e.max,e.captain and gold or red) end
      if e.wind then warnings[e]=y-19
      elseif e.stun>0 then text('STUN',e.x,y-11,ice)
      elseif e.captain then text('CAPTAIN',e.x,y-12,gold)
      elseif not e.boss and not e.small and b.time<2 then text(e.kind,e.x,y-12) end
    end
  end
  for _,s in ipairs(b.shots) do
    if s.kind=='Drake' or s.kind=='Lich' or s.kind=='Spider' then
      local c=s.kind=='Drake' and 'ff7033' or s.kind=='Lich' and '59ff99' or white
      box(ink,s.x-5,s.y-19,10,10) box(c,s.x-4,s.y-18,8,8) box(white,s.x-2,s.y-16,4,4)
    else
      g.push()
      g.translate(floor(s.x),floor(s.y-14-s.lift))
      g.rotate(math.atan2(s.dy,s.dx))
      box(ink,-8,-2,16,4) box(s.friend and ice or red,-7,-1,14,2)
      box(white,4,-2,2,4)
      g.pop()
    end
  end
  for _,f in ipairs(b.fx) do
    local u=1-f.t/f.max
    if f.kind=='text' then
      local pad=g.getFont():getWidth(tostring(f.v))/2+2
      text(f.v,max(cam+pad,min(cam+400-pad,f.x)),f.y-u*15,f.c)
    elseif f.kind=='fire' then
      for i=-f.v,f.v,5 do box(f.c,f.x+i,f.y-38,4,40,1-u) end
    elseif f.kind=='burst' then
      for i=1,11 do box(f.c,f.x+math.cos(i*13)*f.v*u,f.y+math.sin(i*13)*f.v*u,2,2,1-u) end
    elseif f.kind=='slash' then
      tint(f.c,1-u)
      g.setLineWidth(3)
      if f.v==0 then g.ellipse('line',f.x,f.y,88,33)
      else
        local angle=f.v<0 and math.pi or 0
        g.arc('line','open',f.x,f.y,math.abs(f.v),angle-.61,angle+.61)
      end
      g.setLineWidth(1)
    end
  end
  for e,y in pairs(warnings) do
    if math.abs(e.x-h.x)<32 then y=math.min(y,h.y-(h.mount and 72 or 56)) end
    local imminent=e.wind<=.21 and not e.charge and gear.weapons[e.weapon][5]<100
    text('!',e.x,math.max(63,y),imminent and ice or red,2)
  end
  g.pop()
  bar(11,10,104,8,h.hp/h.max,red) bar(11,24,104,5,b.focus/100,ice)
  box(ink,62,23,2,7)
  text(h.hp..'/'..h.max,63,10)
  text(gear.moves[gear.weapons[h.weapon][6]],63,35,b.focus>=50 and ice or white)
  text(gear.regions[b.r][1],204,9,gold,2)
  text(b.endless and 'ENDLESS   '..b.kills..' KILLS' or b.hunt and 'BOUNTY HUNT' or gear.missions[b.m],204,30)
  if b.combo>=3 then text(b.combo..' HITS',60,49,gold) bar(30,60,60,2,b.chain/1.25,gold) end
  potion(302,22) text(b.pots,317,11)
  text(b.goldTime>0 and '+'..b.goldGain..'G' or 'G '..b.gold,360,11,b.goldTime>.45 and white or gold)
  text('WAVE '..b.wave..(b.endless and '' or '/'..b.waves),346,29)
  local guardLabel=art.gamepad and 'LB' or 'D'
  text(b.counter>0 and 'COUNTER' or guardLabel..' PARRY',346,45,b.guardCD>0 and 'b6a9c4' or ice)
  bar(320,56,52,3,b.counter>0 and b.counter/1.4 or 1-b.guardCD/.86,b.counter>0 and gold or ice)
  if b.strikes==2 then text('HEAVY READY',60,65,gold) end
  if b.duel and not b.done and b.foes[1] and b.foes[1].boss then
    local lord=b.foes[1]
    text(lord.cast and 'BREAK CAST OR LEAVE RED LANE' or b.hunt and lord.kind or gear.regions[b.r][2]..' / '..lord.kind,200,45,red)
    bar(140,56,120,4,lord.hp/lord.max,red)
    if lord.cast then bar(140,64,120,3,(lord.cast.start-lord.hp)/lord.cast.goal,ice) end
  end
  if b.fork and b.finish<.3 then
    text('GO RIGHT +',307,73,gold,2)
    if not b.fork.taken then text('UP GOLD / DOWN HEAL + FOCUS',290,95) end
  end
  if b.stage==1 and b.wave==1 and not b.endless then
    text('Z HIT   X '..(h.mount and 'CHARGE' or 'ROLL')..'   S SPECIAL   C HEAL   '..(art.gamepad and 'RB' or 'M')..' RIDE',200,214)
  end
end
local function overlay()
  if mode=='won' and b.ring then panel(33,39,334,128) else panel(59,60,282,107) end
  if mode=='pause' then
    text('PAUSED',200,72,gold,2) text('D / LB   PARRY ON A BLUE WARNING',200,99,ice)
    text('P / START   RESUME',200,120) text('X / B   LEAVE AND LOSE LOOT',200,142,red)
  elseif mode=='lost' then
    text('DEFEAT',200,76,red,2)
    text(b.endless and b.kills..' KILLS   +'..b.gold..' GOLD   +'..b.xp..' XP' or b.h.hp==0 and 'YOUR WARRIOR FELL' or 'THE CRYSTAL BROKE',200,109)
    text('Z / X RETRY     S CAMP',200,139,ice)
  elseif b.ring then
    text('VICTORY',200,48,gold,2)
    text('+'..b.gold..' GOLD   +'..b.xp..' XP    '..b.reward,200,74,ice)
    text('FOUND RING: '..ringStats(b.ring),200,96,gold)
    text('WORN RING: '..ringStats(p),200,112)
    text('Z REPLACE    X SELL FOR '..b.ring.price..' GOLD',200,141,ice)
    if b.newMount then text('NEW IN STABLE: '..b.newMount,200,155,gold) end
  else
    text('VICTORY',200,72,gold,2) text('+'..b.gold..' GOLD   +'..b.xp..' XP',200,98)
    text(b.reward,200,115,ice) text('SCORE '..p.score..'    Z CONTINUE',200,143)
  end
end
function love.draw()
  g.setCanvas(canvas)
  g.clear()
  local combat=mode=='battle' or mode=='won' or mode=='lost' or mode=='pause'
  g.push()
  if combat and b.shake>0 and mode=='battle' then g.translate(math.random(-2,2),0) end
  if mode~='camp' then art.scene(combat and b.cam or clock*4,clock,mode=='title' and 1 or math.ceil(stage/5)) end
  if combat then field() end
  g.pop()
  if mode=='title' then title()
  elseif mode=='camp' then camp()
  elseif mode=='gear' then armory()
  elseif mode=='help' then guide()
  elseif mode=='ending' then
    panel(32,38,336,132)
    text('THE SEALS ARE ONE',200,59,gold,2)
    text('THE KING FALLS. THE SIX ROADS OPEN.',200,96)
    text('SCORE '..p.score,200,116,ice) text('Z REPLAY ANY BATTLE',200,144)
  elseif mode~='battle' and not (mode=='won' and b.finish>0) then overlay() end
  if notice then text(notice,200,mode=='camp' and 36 or 215,red) end
  g.setCanvas()
  g.setColor(1,1,1)
  local w,h=g.getDimensions()
  local z=min(w/400,h/225)
  g.draw(canvas,floor((w-400*z)/2),floor((h-225*z)/2),0,z,z)
end
