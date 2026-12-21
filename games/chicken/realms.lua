local art,W=require 'art',require 'wild'
local drawMonster=require 'monsters'
local titans=require 'titans'
local g=love.graphics
local floor,sin,abs=math.floor,math.sin,math.abs
local box,tint,label=art.box,art.tint,art.label
local gold,cream,red={1,.86,.2},{1,.97,.83},{1,.31,.28}
local ink='190e31'
local R={}
-- Sky, horizon, far rock, near rock, rim, liquid and light.
local colors={
  {'261344','ff7038','9e2844','451635','ffab39','ec3422','ffef82'},
  {'3c085e','f34bd4','6c28ad','31135e','57ff84','00b57d','eeff4a'},
  {'192d75','65efe3','537cc1','333d87','e6fbff','3a9bee','96fffa'},
  {'1f1347','bd78f4','584196','222052','48def9','4654dc','fff8c9'},
  {'063343','edce70','428345','15463b','a6e250','408b59','fff7ad'},
  {'180d35','fa2354','77164e','330f37','ff558d','b10c5c','ffc86d'},
  {'440485','00e6fc','6d3cdd','321773','f368ff','fa218f','ffeb65'},
  {'130d29','ffbc33','96353a','381436','ff6233','dd1a33','ffe45c'}
}
local function rgb(s)
  return tonumber(s:sub(1,2),16),tonumber(s:sub(3,4),16),tonumber(s:sub(5,6),16)
end
local function disc(c,x,y,r)
  for dy=-r,r do
    local w=floor(math.sqrt(r*r-dy*dy))
    box(c,x-w,y+dy,w*2+1,1)
  end
end
local function volcano(p,x,y,h)
  for i=0,h,2 do
    local w=12+floor(i*.91+sin(i*.34)*2)
    box(p[4],x-w,y+i,2*w,2)
    box(p[3],x-w,y+i,floor(w*.57),2)
    box(p[6],x-w,y+i,4,2)
    for j=-1,1 do
      local a=x+j*(7+i*.46)+sin(i*.22+j)*4
      box(p[6],a-4,y+i,8,2) box(p[5],a-2,y+i,3,2)
    end
  end
  box(p[7],x-13,y,28,3)
  for i=1,6 do
    local a=x+sin(i*2)*6
    box(p[6],a,y-i*3,3,2)
  end
end
local function pine(p,x,y,h)
  box(p[4],x-3,y-h,7,h)
  for i=0,h-8,2 do
    local w=floor(i*.28+i%14*.55)
    box(p[4],x-w,y-h+i,2*w+1,2)
    box(p[3],x-w,y-h+i,w,2) box(p[5],x-w,y-h+i,4,2)
  end
end
local function mushroom(p,x,y,h)
  for i=0,h do
    local a=x+sin(i*.062)*6
    box(p[4],a-7,y-i,14,1) box(p[6],a-5,y-i,3,1)
  end
  local a=x+sin(h*.062)*6
  for i=-30,30 do
    local z=math.ceil(math.sqrt(901-i*i)*.67)
    box(ink,a+i,y-h-z,1,z+5) box(p[6],a+i,y-h-z,1,z)
    box(p[7],a+i,y-h-z,1,3) box(p[5],a+i,y-h,1,3)
  end
  disc(ink,a,y-h-9,11) disc('fff7dc',a,y-h-9,9) disc('cb21ac',a+2,y-h-9,6)
  disc(ink,a+3,y-h-9,4) box('ffffff',a,y-h-13,3,3)
end
local function spire(p,x,y,h)
  box(p[4],x-11,y-h,23,h) box(p[3],x-9,y-h,6,h)
  for i=0,14 do
    box(p[4],x-i,y-h-28+i*2,2*i+1,2) box(p[5],x-i,y-h-28+i*2,2,2)
  end
  for i=0,h-12,17 do box(p[7],x+1,y-h+6+i,3,7) end
end
local layers={}
local lastWidth,lastHeight
local function terrain(index)
  if layers[index] then return layers[index] end
  local p=colors[index]
  local original=g.getCanvas()
  local sky,mid=g.newCanvas(400,225),g.newCanvas(640,192)
  g.setCanvas(sky)
  local r,g1,b=rgb(p[1])
  local u,v,w=rgb(p[2])
  for i=0,224,3 do
    local f=math.min(1,i/150)
    g.setColor((r+(u-r)*f)/255,(g1+(v-g1)*f)/255,(b+(w-b)*f)/255)
    g.rectangle('fill',0,i,400,3)
  end
  for i=1,85 do box(p[7],i*173%400,i*53%100,1,1,.6) end
  for i=4,1,-1 do
    tint(p[7],.08) g.circle('fill',297,81,25+i*7)
  end
  disc(p[7],297,81,29)
  if index==6 or index==8 then disc(p[1],298,78,25) end
  if index==7 then
    for i,c in ipairs({'ff3c9a','ff6d3d','fff358','4dff96','4fc6ff','9e3bfd'}) do
      for x=0,399 do box(c,x,50+i*4+((x-191)/18)^2,1,5) end
    end
  end
  for x=0,399 do
    local y=floor(84+65*love.math.noise(x*.023,index*2.1)+sin(x*.29)*3)
    box(p[3],x,y,1,192-y,.72) box(p[5],x,y,1,2,.7)
  end
  g.setCanvas(mid) g.clear(0,0,0,0)
  for i=0,7 do
    local x=40+i*80
    local h=48+i*37%58
    if index==1 or index==8 then
      if i%2==0 then volcano(p,x+35,172-h,h) elseif index==8 then spire(p,x,171,h) end
    elseif index==2 then mushroom(p,x,170,h-6)
    elseif index==3 then
      for j=-1,1 do
        for k=0,h do
          local a=x+j*22+floor(k*.18*j)
          local span=math.min(15,floor(k*.55))
          box(p[4],a-span,171-h+k,span*2,1) box(p[6],a-span,171-h+k,span,1)
          box(p[5],a-span,171-h+k,2,1)
        end
      end
    elseif index==4 then
      pine(p,x-20,170,h)
      if i%2==1 then spire(p,x+4,170,h-20) end
    elseif index==5 then
      for j=-1,1 do pine(p,x+j*19,173,h+j*19) end
    elseif index==6 then
      spire(p,x,172,h) spire(p,x+22,172,h-26)
      box(p[4],x-40,144,80,30)
    elseif index==7 then
      for j=0,27 do box(p[4],x-28+j,161-h+j,56-j*2,1) end
      box(p[5],x-29,158-h,58,4) box(p[7],x-27,158-h,54,1)
      box(p[6],x-9,172-h,3,h)
    end
  end
  g.setCanvas(original)
  layers[index]={sky,mid}
  return layers[index]
end
function R.scene(index,cam,t,sx,sy,titan,playerX)
  -- LÖVE clears canvas contents when the display mode changes.
  local width,height=g.getDimensions()
  if width~=lastWidth or height~=lastHeight then
    layers,lastWidth,lastHeight={},width,height
  end
  local p=colors[index]
  local layer=terrain(index)
  g.setColor(1,1,1) g.draw(layer[1])
  local offset=floor(cam*.34)%640
  for x=-offset,399,640 do g.draw(layer[2],x,0) end
  if titan then titans.draw(titan,math.floor(cam),playerX,t) end
  box(p[6],0,169,400,56)
  for i=0,100 do
    local x=(i*67-cam*.55+t*16)%420-12
    box(i%2==0 and p[7] or p[5],x,169+i%20,3+i%17,1,.85)
  end
  if index==4 or index==8 then
    local x=85+floor(t/3)*133%245
    if t%3<.19 then
      for i=0,37 do box(p[7],x+sin(i*18)*4-i*.52,i*4,3,5) end
    end
  end
  for i=1,55 do
    local a=sin(t*2+i)
    local x=(i*67-cam*.73+a*6)%400
    local y=(i*59+t*(index==3 and 25 or -21))%185
    box(p[7],x,y,2,2,.6+a*.3)
  end
  for i=0,50 do
    local x=8*i-floor(t*28)%8
    box(p[7],x,168+sin(i*.42+t*3)*2,8,2)
  end
  g.push() g.translate(sx,sy)
  for i=-1,22 do
    local a=i*20-floor(cam)%20
    local d=(i+floor(cam/20))*13%7
    box(ink,a,192,19,12+d) box(p[4],a+1,194,16,6+d)
    box(p[5],a,189,20,4) box(p[7],a,189,19,1) box(p[3],a+1,193,16,2)
    box(p[7],a+d,211+d,8,2,.78) box(p[5],a+4,218-d,13,1)
  end
  g.pop()
end
function R.ledge(ledge,index)
  local p=colors[index]
  local x,y,w=ledge.x,ledge.y,ledge.w
  box(ink,x-1,y-1,w+2,14) box(p[4],x,y,w,11)
  box(p[5],x,y,w,4) box(p[7],x+1,y,w-2,1)
  for i=0,w-12,15 do
    local h=(i+x)%7
    box(p[3],x+i,y+4,11,2) box(ink,x+i+12,y+4,2,8)
    box(p[5],x+i+3,y+3,3,h) box(p[7],x+i+3,y+3,1,h)
    if index==3 then
      for j=0,h+3 do box(p[5],x+i+4+floor(j/4),y+11+j,5-floor(j/2),1) end
    elseif index==2 or index==5 then
      box(p[6],x+i+4,y+11,2,h+2) box(p[5],x+i+3,y+11+h,4,3)
    end
  end
end
local function creature(e,t,fall)
  drawMonster(e,t,fall)
  if not fall and (e.name=='Draugr' or e.name=='Jotunn') then
    g.push() g.translate(floor(e.x),floor(e.y)) g.scale(e.scale)
    box(ink,-9,-36,19,10) box('87cbff',-8,-35,17,7) box('395195',-8,-31,17,3)
    for d=-1,1,2 do
      for j=0,6 do box('fff2b4',d*(8+j*.6)-1,-34-j,3,2) end
    end
    box('ffdc51',-1,-36,3,10) g.pop()
  end
end
local hazardColors={'ff682c','99ff18','83edff','fff56d','ffbc53','ff4fba'}
local function hazard(v)
  local id,x,y,t=v.realm,v.x,v.y,v.t
  local c=hazardColors[id]
  if t<0 then
    local pulse=.6+.35*sin(t*24)
    box(c,x-12,52,24,139,pulse*.23)
    for i=54,180,10 do
      box(c,x-12,i,2,5,pulse) box(c,x+10,i,2,5,pulse)
    end
    box(ink,x-15,187,30,6) box(c,x-13,188,26,3)
    label('!',x,56,red,2)
  elseif id==4 then
    for i=0,190,3 do
      local a=x+sin(i*.16+floor(t*24))*5
      box('8746ff',a-6,i,13,5) box(c,a-4,i,9,5) box('ffffff',a-1,i,4,5)
    end
  elseif id==3 then
    for j=-11,13 do
      local r=floor((13-j)/3)
      box(ink,x-r-1,y+j,2*r+3,2) box(c,x-r,y+j,2*r+1,1)
      box('ffffff',x-r,y+j,2,1)
    end
  elseif id==6 then
    for j=-7,7 do box(c,x+j,y,1,11+floor(3*sin(t*21+j))) end
    disc(c,x,y-3,7)
    for d=-1,1,2 do box(ink,x+d*3-1,y-5,3,5) end
  else
    if id==1 then
      for j=-7,7 do
        local h=19-abs(j)+floor(5*sin(t*28+j))
        box(c,x+j,y-h,2,h) box('ffe139',x+j,y-h+5,1,h-5)
      end
    end
    disc(ink,x,y,10) disc(c,x,y,8)
    if id==2 then
      disc('31af41',x,y,6) disc('f4ffac',x-3,y-3,2)
      disc(c,x+6,y+14,2) disc(c,x-5,y+19,3)
    else
      disc(id==5 and '815141' or 'a21c37',x+1,y+1,7)
      box(c,x-4+sin(t*18)*3,y-3,5,3) box(c,x+1,y+2,3,2)
    end
  end
end
function R.actors(w,cam)
  local t=w.time
  if w.titan then titans.target(w.titan) end
  for _,v in ipairs(w.weather) do hazard(v) end
  for _,v in ipairs(w.vents) do
    if abs(v.x-cam-200)<225 then
      box(ink,v.x-14,187,28,9) box('ff4f1d',v.x-11,188,22,5)
      if v.active then
        for j=-10,10,2 do
          local h=41+floor(sin(t*24+j)*9)-abs(j)
          box('ff4128',v.x+j,192-h,3,h) box('ffe64a',v.x+j,200-h,2,h-8)
        end
      elseif v.warn then label('!',v.x,158,gold,2) end
    end
  end
  for _,egg in ipairs(w.eggs) do
    if not egg.taken and abs(egg.x-cam-200)<220 then
      local x,y=egg.x,egg.y+floor(sin(t*5)*3)
      local form=W.forms[egg.id]
      tint(ink) g.ellipse('fill',x,y,10,13)
      g.setColor(form.color) g.ellipse('fill',x,y,8,11)
      box('ffffff',x-5,y-7,3,5) box(ink,x-6,y+1,12,2)
      for i=-1,1 do box(ink,x+4*i-1,y+3,3,2) end
      label(form.name,x,y-26,form.color)
    end
  end
  for _,e in ipairs(w.dead) do creature(e,t,e.fall) end
  for _,e in ipairs(w.foes) do
    if e.hp>0 and abs(e.x-cam-200)<251 then
      creature(e,t)
      local y=e.y-45*e.scale
      if e.wind then
        local dive=e.boss and e.ai=='fly' and e.pattern%2==0
        local quake=e.ai=='quake' and (not e.boss or e.pattern%3~=2)
        label(dive and 'DIVE!' or quake and 'JUMP!' or '!',e.x,math.max(53,y-10),red)
      elseif not e.boss then label(e.name:upper(),e.x,y-8,cream) end
      if e.max>1 and not e.boss then
        box(ink,e.x-11,y+2,22,5) box('ff4f67',e.x-10,y+3,20*e.hp/e.max,3)
      end
    end
  end
  for _,s in ipairs(w.shots) do
    local c=s.friend and '91ff46' or 'ff3b21'
    if s.flame then
      c='ffaf18'
      local dir=s.vx>0 and 1 or -1
      for j=1,6 do
        box(j%2==0 and 'ff5015' or c,s.x-j*dir*4,s.y-5+j+sin(t*30+j)*2,5,8-j)
      end
    end
    disc(ink,s.x,s.y,8) disc(c,s.x,s.y,6) disc('fffbb0',s.x,s.y,3)
    if s.ground then box(c,s.x-3,172,6,19) end
  end
  if w.lightning and w.lightning.t>0 then
    for i=1,w.lightning.y,3 do box('fff86b',w.lightning.x+sin(i*.35)*5,i,4,5) end
  end
  local pulse=w.pulse
  if pulse then
    local f=pulse.t/.52
    local r=pulse.r*(1-(1-f)^3)
    for j=0,43 do
      local a=j*math.pi/22+f*.35
      for i=0,2 do
        local d=r-i*5
        box(i==0 and 'ff4817' or 'ffea62',pulse.x+sin(a)*d,pulse.y+math.cos(a)*d,7-i,7-i,1-f)
      end
    end
  end
end
function R.hud(w,player,pad)
  local x=player.body:getX()
  local boss=w.boss
  local a=w.titan
  if abs(x-boss.x)<320 then
    label(w.map.title,200,33,gold)
    box(ink,137,43,126,8) box('ff385a',139,45,122*boss.hp/boss.max,4)
  else
    label(a and a.age>.9 and W.titans[a.id] or w.map.name,200,33,gold)
    box(ink,137,44,126,5) box('ffbd39',139,45,122*math.min(1,x/(w.width-126)),3)
  end
  if w.form then
    local form=W.forms[w.form]
    label(form.name..' '..math.ceil(w.power),55,45,form.color)
  end
  local ready=w.roar<=0
  label((pad and 'Y' or 'C')..' ROAR',30,31,ready and gold or cream)
  box(ink,53,30,54,9) box('ff673b',55,32,50*(1-w.roar/W.roarDelay),5)
  if ready then box('fff788',55,32,50,2) end
  if w.pulse and not w.revive and w.immune>2 then label('PHOENIX REBIRTH!',200,211,gold)
  elseif a and a.ally then label(W.titans[a.id]..' FIGHTS FOR YOU!',200,211,{.49,1,.72})
  elseif a and a.broken then
    local hint=w.breaks==2 and 'TITAN ALLY!   BOSS ASSIST' or 'TITAN BREAK!   1/2 FOR ALLY'
    label(w.encounters==3 and 'TITAN BREAK!' or hint,200,211,gold)
  elseif a and a.target and a.age<=3.08 then label('DASH OR ROAR AT THE MARK!',200,211,gold)
  elseif abs(x-boss.x)<320 then label('STOMP THE BOSS   DASH TO REFLECT SHOTS',200,211,cream)
  elseif w.form then label(W.forms[w.form].hint,200,211,W.forms[w.form].color)
  elseif w.time<6 then label(pad and 'A FLAP   HOLD B DASH   DOWN SLAM   Y ROAR' or 'Z FLAP   HOLD X DASH   DOWN SLAM   C ROAR',200,211,cream)
  elseif w.index==7 then label('AUTO BOUNCE RESETS DASH',200,211,gold) end
  label('KO '..w.kills,305,32,cream)
  label(w.revive and 'REVIVE +1' or 'REVIVE 0',362,32,w.revive and gold or cream)
end
function R.title(index,t,pad,checkpoint,best,records)
  local map=W.maps[index]
  local bob=floor(sin(t*3)*2)
  label('LAVA',200,5+bob,red,4)
  g.setColor(1,1,1) g.draw(art.images.logo,76,31+bob,0,.84,.84)
  local e=W.guardian(index)
  e.x,e.y,e.scale=303,145,1.3
  creature(e,t)
  g.setColor(1,.7,.42) art.sprite(5+floor(t*6)%2,97,118+bob,0,1.65,1.65)
  label('WILD WORLDS',200,96,gold,2)
  label('LEFT   '..index..' / '..#W.maps..'   RIGHT',200,119)
  label(map.name,200,135,cream,2)
  box(ink,25,157,350,37) box('ff7141',26,158,348,1)
  label(pad and 'A  PLAY WORLD' or 'Z  PLAY WORLD',200,163,gold,2)
  label((pad and 'B' or 'X')..'  STORY '..checkpoint..'      '..(pad and 'X' or 'S')..'  ARCADE',200,182)
  label('WORLD BEST '..(records[index] or 0)..'     ARCADE '..best,200,205,cream)
end
function R.clear(w,score,pad)
  box(ink,45,55,310,114) box('ff8428',47,57,306,2)
  label(w.map.name,200,68,gold,2)
  label('GUARDIAN DOWN!',200,96,cream,2)
  label('SCORE '..score..'   KILLS '..w.kills..'   BREAKS '..w.breaks,200,122,gold)
  label((pad and 'A' or 'Z')..'  NEXT WORLD    '..(pad and 'B' or 'X')..'  TITLE',200,147,cream)
end
return R
