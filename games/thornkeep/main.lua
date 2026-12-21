local art,gear,B=require 'art',require 'gear',require 'battle'
local music=require 'music'
local g,fs=love.graphics,love.filesystem
local box,text,tint=art.box,art.text,art.tint
local floor,min,max=math.floor,math.min,math.max
local ink,gold,ice,red,white='191332','ffda48','65faff','ff4969','fff8df'
local mode,stage,tab,item,clock='title',1,1,1,0
local p,b,canvas,pad,notice,untilTime
local sounds={}
local fields={'cleared','xp','gold','weapon','armor','charm','edge','vigor','score','crit','haste','drain','best'}
local tabs={'WEAPONS','ARMOR','CHARMS','FORGE'}
local slots={'weapon','armor','charm'}
local sizes={24,6,6,2}
local function notify(s)
  notice,untilTime=s,clock+2
end
local function save()
  local numbers={}
  for i,k in ipairs(fields) do numbers[i]=p[k] end
  if not fs.write('campaign.txt',table.concat(numbers,' ')) then notify('SAVE FAILED') end
end
local function loadProgress()
  local data=fs.read('campaign.txt') or ''
  local values={}
  for n in data:gmatch('%d+') do values[#values+1]=tonumber(n) end
  local state={}
  for i,k in ipairs(fields) do state[k]=values[i] or 0 end
  if #values~=#fields or state.cleared>30 or not gear.armor[state.armor] or not gear.weapons[state.weapon] or state.charm>6 then
    return {cleared=0,xp=0,gold=0,weapon=1,armor=5,charm=0,edge=0,vigor=0,score=0,crit=0,haste=0,drain=0,best=0}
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
      power={150,930,.22},select={385,518,.08},won={392,1176,.72},lost={230,45,.86}}) do
    local n=floor(22050*v[3])
    local data=love.sound.newSoundData(n,22050,16,1)
    local phase=0
    for i=0,n-1 do
      local u=i/n
      phase=phase+(v[1]+u*(v[2]-v[1]))/22050
      local a=math.sin(phase*math.pi*2)
      if name=='swing' or name=='hit' then a=a*.4+math.random()-.5 end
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
  return (down('right','dpright') and 1 or 0)-(down('left','dpleft') and 1 or 0),
    (down('down','dpdown') and 1 or 0)-(down('up','dpup') and 1 or 0)
end
local function start(endless)
  b=B.new(p,stage,sound,endless)
  mode='battle'
  notice=nil
end
local function unlock(t,i)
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
  else p[slots[tab]]=item end
  sound('loot')
  save()
end
local function input(k)
  if k=='escape' or k=='return' and love.keyboard.isDown('rshift') then love.event.quit() return end
  local go=k=='z' or k=='x' or k=='return'
  local dx=k=='left' and -1 or k=='right' and 1 or 0
  local dy=k=='up' and -1 or k=='down' and 1 or 0
  if mode=='battle' then
    if k=='p' or k=='return' then mode='pause' else b:action(k,axes()) end
    return
  end
  sound('select')
  if mode=='title' and go then mode='camp'
  elseif mode=='camp' then
    stage=max(1,min(30,p.cleared+1,stage+dx+dy*5))
    if k=='x' then mode,tab,item='gear',1,p.weapon
    elseif k=='s' then mode='help'
    elseif k=='c' and p.cleared>=5 then start(true)
    elseif go then start() end
  elseif mode=='gear' then
    if dx~=0 then
      tab=(tab-1+dx)%4+1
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
    mode=stage==30 and 'ending' or 'camp'
    stage=min(30,stage+1)
  elseif mode=='ending' and go then mode='camp' end
end
function love.keypressed(k,_,repeatKey)
  art.gamepad=false
  if not repeatKey then input(k) end
end
local buttons={a='z',b='x',x='s',y='c',start='return',dpup='up',dpdown='down',dpleft='left',dpright='right'}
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
  if first then
    p.cleared=stage
    b.gold=b.gold+30+stage*2
    if stage<=20 then b.reward='NEW: '..gear.weapons[stage+4][1] end
    if stage%5==0 then b.reward=b.reward..' + '..gear.charms[stage/5]:match('%a+') end
    if stage==25 then b.reward='DRAGON SCALE'..b.reward end
  end
  p.gold,p.xp=p.gold+b.gold,p.xp+b.xp
  p.score=p.score+b.kills*100+b.h.hp*5+stage*25
  if b.m==3 or b.m==5 then
    local rank=b.r+(b.m==5 and 2 or 0)
    local crit=math.random(0,rank*2)
    local drain=math.random(0,floor((rank*2-crit)/3))
    b.ring={crit=crit,drain=drain,haste=rank*2-crit-drain*3,price=rank*18}
  end
  save()
end
function love.update(dt)
  clock=clock+dt
  if mode~='pause' then music(dt,mode=='battle',math.ceil(stage/5)) end
  if notice and clock>=untilTime then notice=nil end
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
      sound(mode)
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
  local r=math.ceil(stage/5)
  local region=gear.regions[r]
  text(region[1],200,11,gold,2)
  text('LV '..(1+floor(p.xp/100))..'   XP '..(p.xp%100)..'/100',65,36)
  text('GOLD '..p.gold,339,36,gold)
  model(60,171,2.5)
  text(gear.weapons[p.weapon][1],61,179,ice)
  panel(124,50,263,136)
  text('CHAPTER '..r..' OF 6     SEALS '..floor(p.cleared/5)..'/6',255,61,ice)
  for i=1,5 do
    local s=(r-1)*5+i
    local x=144+(i-1)*46
    box(stage==s and gold or s<=p.cleared and '36a397' or '514065',x,78,37,25)
    box(ink,x+2,80,33,21)
    text(s,x+18,82,stage==s and gold or s<=p.cleared and ice or '9983ad',2)
  end
  text(gear.missions[(stage-1)%5+1],255,116,gold)
  text(stage%5==0 and region[2] or 'BATTLE '..stage..' OF 30',255,132)
  local a,c=region[4]:match('^(.+%.) (.+)$')
  text(a or region[4],255,154,'e2bbac') text(c or '',255,166,'e2bbac')
  if p.cleared>=5 then text('C / PAD Y   ENDLESS     BEST '..p.best..' KILLS',200,195,gold) end
  text('LEFT/RIGHT MAP   Z FIGHT   X ARMORY   S GUIDE',200,209,white)
end
local function ringStats(r)
  return 'CRIT '..r.crit..'  HASTE '..r.haste..'  DRAIN '..r.drain
end
local function armory()
  panel(12,11,376,201)
  for i,name in ipairs(tabs) do text(name,58+(i-1)*94,22,i==tab and gold or 'ab91ba') end
  local a=gear.armor[tab==2 and item or p.armor]
  local w=gear.weapons[tab==1 and item or p.weapon]
  model(80,151,2.5,tab==1 and item or p.weapon,tab==2 and item or p.armor)
  text('GOLD '..p.gold,82,164,gold)
  text('UP/DOWN   '..item..'/'..sizes[tab],267,47,ice)
  local lines
  if tab==1 then
    lines={w[1],'POWER '..w[3]..'   REACH '..w[5],string.format('%.2F SEC PER HIT',w[4]),gear.moves[w[6]],gear.effects[w[6]]}
  elseif tab==2 then lines={a[1],'BLOCK '..a[2]..' PCT','SPEED '..a[3]}
  elseif tab==3 then lines={gear.charms[item]:match('%a+'),gear.charms[item]:match(': (.+)'), 'ONE CHARM AT A TIME','WORN RING',ringStats(p)}
  else
    local k,cost=forge(item)
    lines={item==1 and 'EDGE' or 'VIGOR','RANK '..p[k]..'/12',item==1 and '+12 PCT BASE DAMAGE' or '+12 MAX HEALTH',p[k]==12 and 'MAX' or cost..' GOLD','ALL LOADOUTS'}
  end
  for i,s in ipairs(lines) do text(s,266,68+(i-1)*19,i==1 and gold or i==4 and ice or white,i==1 and #s<17 and 2 or 1) end
  local req=unlock(tab,item)
  text(req>p.cleared and 'CLEAR BATTLE '..req or p[slots[tab]]==item and 'EQUIPPED' or tab==4 and 'Z UPGRADE' or 'Z EQUIP',266,170,ice)
  text('LEFT/RIGHT CATEGORY     X RETURN',200,194)
end
local function guide()
  panel(25,14,350,196)
  text('FIELD GUIDE',200,26,gold,2)
  for i,s in ipairs({'ARROWS OR D-PAD   MOVE AND CHANGE LANES','Z / A   HOLD TO ATTACK THE NEAREST FOE',
    'X / B   ROLL THROUGH A RED WARNING','S / PAD X   SPECIAL COSTS 50 FOCUS','C / PAD Y   DRINK A RED POTION',
    'P / START   PAUSE OR RETREAT','WALK RIGHT AFTER EACH WAVE.', 'TO GUARD THE CRYSTAL, STOP THE RAIDERS.',
    'WIN TO SAVE LOOT. REPLAY TO EARN GOLD.'}) do text(s,200,46+i*14,i<7 and white or ice) end
  text('Z / X   RETURN',200,189,gold)
end

local function potion(x,y)
  box(ink,x-5,y-9,11,10) box(ink,x-3,y-13,7,5) box(gold,x-2,y-12,5,2)
  box(red,x-3,y-7,7,6) box(white,x-3,y-7,2,3)
end
local function field()
  local h=b.h
  h.roll=b.roll
  local cam=floor(b.cam)
  g.push() g.translate(-cam,0)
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
  local actors={}
  for _,e in ipairs(b.foes) do actors[#actors+1]=e end
  table.sort(actors,function(a,c) return a.y<c.y end)
  actors[#actors+1]=h
  for _,e in ipairs(actors) do
    if e.hero then
      art.knight(h,b.time)
      text('P1',e.x,e.y-51,ice)
      if (b.recover or 0)>0 then bar(e.x-10,e.y+1,20,2,1-b.recover/.9,ice) end
    else
      local y=e.y-(e.boss and 65 or 44)
      art.knight(e,b.time)
      bar(e.x-13,y,26,3,e.hp/e.max,e.captain and gold or red)
      if e.wind then text('!',e.x,y-19,red,2)
      elseif e.stun>0 then text('STUN',e.x,y-11,ice)
      elseif e.captain then text('CAPTAIN',e.x,y-12,gold) end
    end
  end
  for _,s in ipairs(b.shots) do
    box(ink,s.x-7,s.y-16,15,4) box(s.friend and ice or red,s.x-6,s.y-15,13,2)
  end
  for _,f in ipairs(b.fx) do
    local u=1-f.t/f.max
    if f.kind=='text' then text(f.v,f.x,f.y-u*15,f.c)
    elseif f.kind=='fire' then
      for i=-f.v,f.v,5 do box(f.c,f.x+i,f.y-38,4,40,1-u) end
    elseif f.kind=='burst' then
      for i=1,11 do box(f.c,f.x+math.cos(i*13)*f.v*u,f.y+math.sin(i*13)*f.v*u,2,2,1-u) end
    else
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
  g.pop()
  bar(11,10,104,8,h.hp/h.max,red) bar(11,24,104,5,b.focus/100,ice)
  text(h.hp..'/'..h.max,63,10)
  text(gear.moves[gear.weapons[h.weapon][6]],63,35,b.focus>=50 and ice or white)
  text(gear.regions[b.r][1],204,9,gold,2)
  text(b.endless and 'ENDLESS   '..b.kills..' KILLS' or gear.missions[b.m],204,30)
  potion(302,22) text(b.pots,317,11) text('G '..b.gold,360,11,gold)
  text('WAVE '..b.wave..(b.endless and '' or '/'..b.waves),346,29)
  if b.duel and not b.done then text(gear.regions[b.r][2],200,51,red) end
  if #b.foes==0 and not b.crystal and not b.done and not b.endless then text('GO RIGHT +',313,95,gold,2) end
  if b.stage==1 and b.wave==1 and not b.endless then text('Z HIT    X ROLL    S SPECIAL    C HEAL',200,214) end
end
local function overlay()
  if mode=='won' and b.ring then panel(33,39,334,128) else panel(59,60,282,107) end
  if mode=='pause' then
    text('PAUSED',200,76,gold,2) text('P / START   RESUME',200,109) text('X / B   LEAVE AND LOSE LOOT',200,139,red)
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
  art.scene(combat and b.cam or clock*4,clock,mode=='title' and 1 or math.ceil(stage/5))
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
  elseif mode~='battle' then overlay() end
  if notice then text(notice,200,215,red) end
  g.setCanvas()
  g.setColor(1,1,1)
  local w,h=g.getDimensions()
  local z=min(w/400,h/225)
  g.draw(canvas,floor((w-400*z)/2),floor((h-225*z)/2),0,z,z)
end
