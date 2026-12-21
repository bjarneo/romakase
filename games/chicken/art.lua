local art = {}
local Wild = require 'wild'
local g = love.graphics
local floor, sin = math.floor, math.sin
local ink, white, yellow, pink = {0.1,0.06,0.2}, {1,1,0.94}, {1,0.86,0.2}, {1,0.32,0.55}
local images, frames = {}, {}
local props = {crate=8, hay=9, barrel=10, glass=11, tire=12, milk=13, farmer=14, trophy=15}

function art.load()
  for _, name in ipairs({'sky','clouds','ridge','valley','orchard','meadow','sprites','logo',
      'moon','sunset','mill','rail','brass','siren'}) do
    images[name] = g.newImage(name .. '.png')
  end
  for i = 0, 23 do
    frames[i] = g.newQuad(i%8 * 40, floor(i/8) * 40, 40, 40, images.sprites)
  end
  g.setFont(g.newImageFont('type.png', "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789!:+/-? .,'"))
  g.setLineStyle('rough')
end

local function sprite(id, x, y, angle, sx, sy, origin)
  g.draw(images.sprites, frames[id], floor(x+.5), floor(y+.5), angle or 0, sx or 1, sy or 1, 20, origin or 20)
end

local function box(color, x, y, w, h)
  g.setColor(color)
  g.rectangle('fill', x, y, w, h)
end

local function label(text, x, y, color, scale)
  scale = scale or 1
  x = floor(x - #text * 3 * scale)
  y = floor(y)
  g.setColor(ink)
  for dx = -1, 1 do
    for dy = -1, 2 do
      g.print(text, x+dx, y+dy, 0, scale, scale)
    end
  end
  g.setColor(color or white)
  g.print(text, x, y, 0, scale, scale)
end

local function scroll(image, offset, y)
  local w = image:getWidth()
  for x = -floor(offset)%w - w, 399, w do g.draw(image, x, y or 0) end
end

local function sparkle(x, y, size)
  x, y = floor(x), floor(y)
  box(yellow, x-size, y, 2*size+1, 1)
  box(white, x, y-size, 1, 2*size+1)
end

-- The monster sprites use hex palettes. Cache each color after its first use.
local palette={}
function art.tint(hex,alpha)
  if not palette[hex] then
    palette[hex]={tonumber(hex:sub(1,2),16)/255,tonumber(hex:sub(3,4),16)/255,tonumber(hex:sub(5,6),16)/255}
  end
  local rgb=palette[hex]
  g.setColor(rgb[1],rgb[2],rgb[3],alpha or 1)
end
function art.box(hex,x,y,w,h,alpha)
  art.tint(hex,alpha)
  g.rectangle('fill',floor(x),floor(y),w,h)
end
art.label,art.sprite=label,sprite
art.images=images

function art.landscape(cam, t, sx, sy, chapter)
  if chapter == 3 or chapter == 4 then
    g.setColor(1,1,1)
    g.draw(images.moon)
    g.setColor(.38,.3,.62)
    scroll(images.ridge,cam*.14)
    g.setColor(.86,.8,.96)
    scroll(images.mill,cam*.45)
    g.setColor(1,1,1)
    scroll(images.rail,cam*.8,141)
    g.setColor(.54,.42,.71)
    scroll(images.meadow,floor(cam)-sx,186+sy)
    for i=1,28 do
      local x = floor((i*71-t*8-cam*.55)%400)
      local y = floor(190-(t*14+i*39)%115)
      if sin(t*4+i)>.3 then box(pink,x,y,1,2) end
    end
    return
  end
  g.setColor(1,1,1)
  g.draw(chapter==2 and images.sunset or images.sky)
  if chapter==2 then g.setColor(1,.64,.62,.68) end
  scroll(images.clouds, cam*.07 + t*4)
  for i = 1, 5 do
    local x = floor((t*13 + i*11 - cam*.16) % 480) - 18
    local y = floor(62 + (i-3)^2*2 + sin(t*2+i)*2)
    local tip = floor(sin(t*7+i)*2)
    g.setColor(.28,.21,.41)
    g.line(x-3,y+tip,x,y+1,x+3,y+tip)
  end
  g.setColor(1,1,1)
  scroll(images.ridge, cam*.19)
  scroll(images.valley, cam*.38)
  for _, base in ipairs({408,843}) do
    local x = (base - floor(cam*.38) + 22)%960 - 22
    if x < 422 then
      for blade = 0, 3 do sprite(17, x, 120, t*.72+blade*math.pi/2) end
    end
  end
  for strip = 1, 6 do
    box({1,.74,.69,strip*.02}, 0, 84+6*strip, 400, strip == 6 and 72 or 6)
  end
  g.setColor(.81,.82,.9)
  scroll(images.orchard, cam*.66)
  if chapter==2 then box({.62,.08,.26,.25},0,0,400,192) end
  g.setColor(1,1,1)
  scroll(images.meadow, floor(cam)-sx, 186+sy)
  for i = 1, 19 do
    local x = (i*87 + sin(t+i)*7 - cam*.8 + t*8)%400
    local y = 98 + (i*43)%86 + sin(t*2+i)*5
    if sin(t*3+i) > .85 then sparkle(x, y, 1) end
  end
end

function art.ledge(p)
  g.setColor(1,1,1)
  local n = math.ceil(p.w/40)
  for i = 1, n do sprite(16, p.x+(i-.5)*p.w/n, p.y+6, 0, p.w/n/40) end
end

function art.prop(p, t)
  local x, y = p.body:getPosition()
  local sx, sy = 1, 1
  if p.kind == 'hay' then sx = p.w/18 end
  if p.kind == 'farmer' then sx = sin(p.walk_t*1.3) < 0 and 1 or -1 end
  if p.kind == 'trophy' then
    label('GOAL', x, y-33+sin(t*4)*2, yellow)
    sparkle(x+13, y-13, 3+floor(sin(t*8)*2))
    sparkle(x-14, y+6, 3-floor(sin(t*8)*2))
  end
  g.setColor(1,1,1)
  sprite(props[p.kind], x, y, p.body:getAngle(), sx, sy)
end

local function plumage(id,t,color)
  if id==2 then
    for i=1,4 do
      local x,y=-18+i*6,-38+floor(sin(t*5+i)*3)
      g.setColor(ink) g.circle('fill',x,y,5)
      g.setColor(color) g.circle('fill',x,y,4)
      box(white,x-2,y-2,2,2)
    end
  elseif id==3 then
    for i=0,2 do
      for j=0,12 do
        local x,y=-24+i*6+floor(j*.7),-36+i*6+j
        local w=1+floor(j*.4)
        box(ink,x-1,y,w+2,2) box(color,x,y,w,1) box(white,x,y,1,1)
      end
    end
  elseif id==4 then
    for i=0,15 do
      local x=-20-floor(i*.6)+i%8
      box(ink,x-1,-33+i,8,3) box(yellow,x,-32+i,6,1)
    end
    sparkle(-19,-35,3+floor(sin(t*18)*2))
  else
    for i=-2,1 do
      local h=(id and 14 or 8)+floor(sin(t*15+i*2)*3)
      for j=0,h do
        local x=i*5-floor(j*.36)
        local w=math.ceil(5*(1-j/h))
        box(pink,x,-32-j,w+2,2) box(j<h*.65 and yellow or color,x+1,-32-j,w,1)
      end
    end
  end
end

local function phoenixWings(t,color,spread)
  for side=-1,1,2 do
    g.push() g.scale(side*spread,spread)
    for i=0,4 do
      local tip=42-i*5
      for j=0,tip,2 do
        local x=6+j
        local y=-12-floor(j*(.78-i*.24+.24*sin(t*16)))-floor(sin(j*.18)*2)
        local h=2+floor((1-j/tip)*9)
        box(ink,x,y-1,3,h+2)
        box(pink,x,y,2,h) box(color,x,y,2,h*.68)
        box(yellow,x,y,2,2)
        if j<tip*.5 then box(white,x,y,2,1) end
      end
    end
    g.pop()
  end
end

local function comet(t,color)
  for i=-10,10 do
    local length=math.max(5,48-math.abs(i)*3+floor(sin(t*30+i*3)*10))
    box(pink,-length,i-9,length,1)
    box(color,-length*.84,i-9,length*.84,1)
    if math.abs(i)<7 then box(yellow,-length*.65,i-9,length*.65,1) end
    if math.abs(i)<4 then box(white,-length*.5,i-9,length*.5,1) end
  end
end

function art.hero(p,t,rage,wild)
  local form=wild and Wild.forms[wild.form]
  local x, y = p.body:getPosition()
  local vx = p.body:getLinearVelocity()
  local frame = 0
  if p.dash_t > 0 then frame = 7
  elseif p.slam then frame = 6
  elseif not p.on_ground then frame = 5 + floor(t*14)%2
  elseif math.abs(vx) > 8 then frame = 1 + floor(p.anim)%4 end
  g.setColor(.08,.03,.16,.45)
  g.ellipse('fill', floor(x), 192, 14, 2)
  if rage > 0 or p.dash_t > 0 then
    for i = 3, 1, -1 do
      g.setColor(1, rage > 0 and .75 or .1, .35, .58-i*.12)
      sprite(frame, x-p.facing*i*7, y+10, 0, p.facing, 1, 39)
    end
  end
  local bob = frame == 0 and floor(sin(t*5)*.9) or 0
  local size=wild and (rage>0 and 1.28 or form and 1.16 or 1.06) or 1
  if wild then
    local color=form and form.color or Wild.forms[1].color
    if wild.immune>0 then
      g.setColor(1,.9,.45,.22+.1*sin(t*26))
      g.circle('fill',x,y-10,24)
      for j=0,11 do sparkle(x+sin(t*5+j*math.pi/6)*24,y-10+math.cos(t*5+j*math.pi/6)*24,1) end
    end
    g.push()
    g.translate(floor(x),floor(y)) g.scale(p.facing,1)
    if rage>0 or wild.pulse then phoenixWings(t,color,wild.pulse and 1.4 or .98) end
    if p.dash_t>0 then comet(t,color)
    elseif p.slam then g.rotate(math.pi/2) comet(t,color) end
    g.pop()
    for i=1,form and 8 or 4 do
      local age=(t*2+i/8)%1
      box(color,floor(x-p.facing*(10+age*22)),floor(y-9+sin(i*4)*7-age*9),3,2)
    end
    g.push()
    g.translate(floor(x+.5),floor(y+10+bob+.5))
    g.scale(p.facing*p.sqx*size,p.sqy*size)
    plumage(wild.form,t,color)
    g.pop()
    if form then g.setColor(.24+.76*color[1],.24+.76*color[2],.24+.76*color[3])
    else g.setColor(1,.84,.62) end
  else g.setColor(1,1,1) end
  sprite(frame, x, y+10+bob, 0, p.facing*p.sqx*size, p.sqy*size, 39)
end

function art.effects(chips, feathers, rings)
  for _, r in ipairs(rings) do
    local a = 1-r.r/r.max_r
    g.setColor(r.col[1],r.col[2],r.col[3],a)
    g.setLineWidth(1 + floor(a*3))
    g.circle('line', r.x, r.y, r.r)
    g.setLineWidth(1)
    if r.max_r > 50 then
      for i = 1, 8 do
        local theta = i*math.pi/4+r.r*.008
        local x, y = r.x+r.r*math.cos(theta), r.y+r.r*sin(theta)
        g.setColor(1,1,1,a)
        sprite(19,x,y,theta,a,a)
      end
    end
  end
  for _, s in ipairs(chips) do
    g.push()
    g.translate(floor(s.x),floor(s.y))
    g.rotate(s.rot)
    box(ink, -1,-1,s.w+2,s.h+2)
    box(s.col, 0,0,s.w,s.h)
    box(yellow, 0,0,s.w,1)
    g.pop()
  end
  for _, f in ipairs(feathers) do
    g.setColor(f.col[1],f.col[2],f.col[3],math.min(1,f.life*4))
    sprite(18, f.x, f.y, f.rot)
  end
end

function art.popups(popups,player)
  local visible = {}
  for i = #popups, 1, -1 do
    local p = popups[i]
    local y=p.y-24
    if player and math.abs(p.x-player.body:getX())<53 and math.abs(y-player.body:getY()+15)<28 then
      y=player.body:getY()-52
    end
    local clear = not player or y>50
    for _, v in ipairs(visible) do
      if math.abs(p.x-v.x)<54 and math.abs(y-v.y)<15 then clear = false end
    end
    if clear then
      label(p.text,p.x,y,p.col)
      visible[#visible+1] = {x=p.x,y=y}
      if #visible == 3 then break end
    end
  end
end

local function heart(x,y,color)
  box(ink,x-1,y,13,8)
  box(ink,x+2,y+8,7,2)
  box(color,x,y+1,11,4)
  box(color,x+1,y,4,1)
  box(color,x+6,y,4,1)
  for j=1,5 do box(color,x+j,y+4+j,11-2*j,1) end
  box(white,x+1,y+1,2,1)
end

function art.hud(score, combo, chaos, rage, wrecked, total, run,wild)
  g.setColor(1,1,1)
  sprite(19, 17, 16)
  label(('%06d'):format(score), 65, 9, yellow, 2)
  if combo > 1 then label('X' .. combo, 122, 13, pink) end
  label(rage > 0 and 'RAGE!' or 'CHAOS', 166, 13, rage > 0 and pink or white)
  local meter = rage > 0 and rage/6 or chaos/100
  box(ink, 186, 10, 82, 13)
  for i = 0, 9 do
    local x = 188 + i*8
    box({.28,.25,.42}, x, 12, 6, 8)
    local w = math.max(0,math.min(6,math.ceil((meter*10-i)*6)))
    box(rage > 0 and yellow or pink, x, 12, w, 8)
    box({1,.85,.71}, x, 13, w, 2)
  end
  if wild then
    for i=1,Wild.maxHealth do heart(264+i*14,11,i<=wild.health and pink or {.35,.28,.45}) end
  elseif run then
    for i=1,3 do heart(265+i*16,11,i<=run.health and pink or {.35,.28,.45}) end
    if run.index==4 then label('LOCKS '..run.locks,360,12,yellow)
    else label('ACT '..run.index..' '..run.cleared..'/'..#run.targets,359,12,yellow) end
  else
    g.setColor(1,1,1)
    sprite(8, 304, 16)
    label(('%03d'):format(wrecked), 337, 9, white, 2)
    label('/' .. total, 372, 16, yellow)
  end
end

local function buttons(pad,first,second)
  return (pad and 'A ' or 'Z ')..first..'    '..(pad and 'B ' or 'X ')..second
end


function art.win(score, wrecked, total, pad)
  local ratio = wrecked/total
  local grade = ratio >= .75 and 'S' or ratio >= .5 and 'A' or ratio >= .3 and 'B' or 'C'
  box(ink,77,50,246,119)
  box(pink,79,52,242,115)
  box(ink,81,54,238,111)
  label('COOP WRECKED!',200,66,yellow,2)
  label('SCORE ' .. score .. '   WRECKED ' .. wrecked .. '/' .. total,200,94)
  label('GRADE ' .. grade,200,112,pink,2)
  label(buttons(pad,'RETRY','TITLE'),200,145,yellow)
end

local function panel(x,y,w,h)
  box(ink,x,y,w,h)
  box(pink,x+2,y+2,w-4,h-4)
  box(ink,x+4,y+4,w-8,h-8)
end

local function brass(x,y,open)
  g.setColor(1,1,1)
  g.draw(images.brass,x,y)
  if open then
    box(yellow,x+17,y+69,38,36)
    box(ink,x+19,y+71,34,32)
    g.setColor(1,1,1)
    sprite(20,x+36,y+86,0,-1,1)
  end
end

local function concert(t,solo)
  g.setColor(1,1,1)
  sprite(0,116,102,0,1.8,1.8)
  sprite(20,236,88+floor(sin(t*17)*2),0,-1.8,1.8)
  for i=1,2 do
    local x = 195+i*27
    g.setColor(1,1,1)
    sprite(10,x,119,0,1.5,1.5)
    g.setColor(yellow)
    g.setLineWidth(2)
    g.line(x,99,x+(i==1 and -12 or 12),87+(solo and sin(t*26+i*3)*16 or 0))
    g.setLineWidth(1)
  end
  if solo then
    for i=1,6 do sparkle(165+i*20,50+sin(t*8+i)*8,2) end
  end
end

function art.scene(run,t,pad)
  local page = run.level.pages[run.page]
  local scene = page[4]
  local bob = floor(sin(t*5)*2)
  local prefix = run.index<5 and 'ACT '..run.index..'  ' or ''
  label(prefix..run.level.name,200,12,yellow,2)
  box(ink,44,133,312,10)
  box({.84,.4,.22},47,134,306,4)
  for i=1,8 do box(yellow,34+i*37,135,2,2) end
  g.setColor(1,1,1)
  if scene=='brass' or scene=='trapped' then
    sprite(scene=='brass' and 14 or 0,115,104,0,scene=='brass' and -2 or 1.5,2)
    brass(200,32,scene=='trapped')
  elseif scene=='fair' or scene=='solo' then
    concert(t,scene=='solo')
  elseif scene=='mayor' then
    sprite(0,132,99,0,1.8,1.8)
    sprite(14,260,107+bob,0,2,2)
  else
    sprite(0,136,99+bob,0,1.8,1.8)
    if scene=='egg' then
      g.setColor(ink)
      g.ellipse('fill',246,109,20,25)
      g.setColor(white)
      g.ellipse('fill',246,109,18,23)
      box(yellow,232,114,28,4)
    elseif scene=='cage' then
      sprite(21,252,100,0,-2,2)
      sprite(22,252,96,0,2,2)
    elseif scene=='bean' then sprite(21,252,108+bob,0,-2,2)
    elseif scene=='siren' then g.draw(images.siren,219,60,0,2,2)
    else
      sprite(10,260,115,0,2,2)
      box(yellow,188,130,29,3)
    end
  end
  panel(10,142,380,80)
  label(page[1],200,150,pink)
  label(page[2],200,165)
  label(page[3],200,178)
  local last=run.page==#run.level.pages
  label(buttons(pad,last and (run.index==5 and 'FINISH' or 'PLAY') or 'NEXT','SKIP'),200,203,yellow)
  for i=1,#run.level.pages do box(i==run.page and yellow or {.34,.3,.52},20+i*6,205,4,4) end
end

local function battle(run)
  local open = run.phase=='open'
  brass(280,69+floor(sin(run.time*6)*2),open)
  if run.phase=='warn' then
    local y=run.height or 180
    label(y==180 and 'LOW WAVE' or 'HIGH WAVE',192,42,yellow,2)
    for x=4,302,12 do box(pink,x,y,6,2) end
  elseif run.phase=='count' and run.taps > 0 then
    label('PIP  '..run.taps..'/3',200,42,yellow,2)
  elseif run.phase=='count' then label('LISTEN...',200,42,white,2)
  elseif open then label('3/3   DASH!',200,42,yellow,2)
  else label(run.locks==0 and 'PIP!' or 'CRACK!',200,42,pink,2) end
  for _,wave in ipairs(run.waves) do
    g.setColor(1,1,1)
    sprite(23,wave.x,wave.y,-run.time*8)
    label(wave.y==180 and 'JUMP' or 'STAY LOW',wave.x,wave.y-24,yellow)
  end
end

function art.mission(run,player)
  if run.index==4 then battle(run); return end
  local t=run.time
  local px=player.body:getX()
  local closest
  for _,gear in ipairs(run.gears) do
    g.setColor(1,1,1)
    sprite(23,gear.x,gear.y,t*5)
  end
  for _,obj in ipairs(run.targets) do
    local x,y=obj.x,obj.y
    if not obj.done then
      if not closest or math.abs(px-x)<math.abs(px-closest.x) then closest=obj end
      g.setColor(1,1,1)
      if obj.action=='dash' then
        sprite(21,x,y-17,0,-1,1)
        sprite(22,x,y-19)
      else g.draw(images.siren,x-21,y-38) end
      label(obj.action=='dash' and 'DASH' or 'SLAM',x,y-54+sin(t*6)*2,yellow)
    elseif obj.action=='dash' and t-obj.freed<1.4 then
      local age=t-obj.freed
      g.setColor(1,1,1)
      sprite(21,x-110*age,y-24-32*math.abs(sin(age*8)),0,-1,1)
    end
  end
  local goal=run.level.width-65
  g.setColor(1,1,1)
  sprite(15,goal,178)
  if closest then
    label('LOCKED',goal,143,pink)
    if px > closest.x+58 then label('GO LEFT  '..math.abs(floor(px-closest.x)),px,63,yellow) end
  else
    label('EXIT',goal,143,yellow)
    if px<goal-120 then label('GO RIGHT!',px,58,yellow) end
  end
end

function art.menu(state,pad,wild)
  local failed=state=='failed'
  panel(66,70,268,85)
  label(failed and 'OUT OF HEARTS' or 'PAUSED',200,86,failed and pink or white,2)
  local retry=wild and 'RETRY WORLD' or 'RETRY ACT'
  label(buttons(pad,failed and retry or 'RESUME','TITLE'),200,124,yellow)
end

function art.ending(t,score,retries,pad)
  label('THE END',200,14,yellow,3)
  concert(t,true)
  panel(18,137,364,81)
  label('RIFF + PIP',200,148,pink,2)
  label('SCORE '..score..'    RETRIES '..retries,200,176)
  label(pad and 'A  TITLE' or 'Z  TITLE',200,198,yellow)
end

return art
