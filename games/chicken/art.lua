local art = {}
local g = love.graphics
local floor, sin = math.floor, math.sin
local ink, white, yellow, pink = {0.1,0.06,0.2}, {1,1,0.94}, {1,0.86,0.2}, {1,0.32,0.55}
local images, frames = {}, {}
local props = {crate=8, hay=9, barrel=10, glass=11, tire=12, milk=13, farmer=14, trophy=15}

function art.load()
  for _, name in ipairs({'sky','clouds','ridge','valley','orchard','meadow','sprites','logo'}) do
    images[name] = g.newImage(name .. '.png')
  end
  for i = 0, 19 do
    frames[i] = g.newQuad(i%8 * 40, floor(i/8) * 40, 40, 40, images.sprites)
  end
  g.setFont(g.newImageFont('type.png', 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789!:+/-? '))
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

function art.landscape(cam, t, sx, sy)
  g.setColor(1,1,1)
  g.draw(images.sky)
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

function art.hero(p, t, rage)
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
  g.setColor(1,1,1)
  local bob = frame == 0 and floor(sin(t*5)*.9) or 0
  sprite(frame, x, y+10+bob, 0, p.facing*p.sqx, p.sqy, 39)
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

function art.popups(popups)
  local visible = {}
  for i = #popups, 1, -1 do
    local p = popups[i]
    local clear = true
    for _, v in ipairs(visible) do
      if math.abs(p.x-v.x)<54 and math.abs(p.y-v.y)<15 then clear = false end
    end
    if clear then
      label(p.text,p.x,p.y-24,p.col)
      visible[#visible+1] = p
      if #visible == 3 then break end
    end
  end
end

function art.hud(score, combo, chaos, rage, wrecked, total)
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
  g.setColor(1,1,1)
  sprite(8, 304, 16)
  label(('%03d'):format(wrecked), 337, 9, white, 2)
  label('/' .. total, 372, 16, yellow)
end

local function prompt(pad)
  return pad and 'A OR B' or 'Z OR X'
end

function art.title(t, best, pad)
  local bob = floor(sin(t*3)*2)
  g.setColor(1,1,1)
  g.draw(images.logo,52,3+bob)
  for i = 1, 7 do
    local size = floor(sin(t*4+i*3)*5)
    if size > 0 then sparkle(25+i*42, 16+i%2*47+bob, size) end
  end
  g.setColor(1,1,1)
  sprite(5+floor(t*6)%2,200,115+bob,0,2,2)
  if best > 0 then label('BEST ' .. best, 200, 156, yellow) end
  box(ink, 118, 169, 164, 26)
  box(pink, 120, 171, 160, 22)
  box(ink, 122, 172, 156, 19)
  label('PRESS ' .. prompt(pad), 200, 174, sin(t*5) > 0 and yellow or white, 2)
  label(pad and 'A JUMP + FLAP    B DASH    DOWN SLAM' or 'Z JUMP + FLAP    X DASH    DOWN SLAM',200,206)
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
  label('PRESS ' .. prompt(pad) .. ' TO RETRY',200,145,yellow)
end

return art
