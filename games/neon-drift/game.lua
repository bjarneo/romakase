-- title:  Neon Drift
-- author: Romakase
-- desc:   Fast retro arcade space shooter
-- script: lua

local state = "title"
local t = 0
local score = 0
local best = pmem(0)
local combo = 1
local combo_t = 0
local wave = 1
local shake = 0

local ship = {}
local bullets = {}
local enemies = {}
local ebullets = {}
local pickups = {}
local parts = {}
local stars = {}

local function mk_sfx(id, wave_id, vols, pitches, speed, oct, note)
 local base = 0x100E4 + id * 66
 for i = 0, 65 do poke(base + i, 0) end
 for i = 1, math.min(#vols, 30) do
  local v = math.max(0, math.min(15, vols[i]))
  local p = pitches and pitches[i] or 0
  if p < 0 then p = p + 16 end
  poke(base + (i - 1) * 2, ((wave_id & 15) << 4) | (15 - v))
  poke(base + (i - 1) * 2 + 1, ((p & 15) << 4))
 end
 poke(base + 60, (oct & 7) | (((speed + 8) & 7) << 4))
 poke(base + 61, note & 15)
end

-- 0: laser, 1: hit, 2: boom, 3: pickup, 4: hurt
mk_sfx(0, 1, {11, 9, 6, 3, 1}, {4, 2, 0, -2, -4}, -2, 5, 0)
mk_sfx(1, 3, {10, 6, 3}, {2, -1, -4}, -2, 4, 2)
mk_sfx(2, 3, {14, 12, 10, 8, 6, 5, 4, 3, 2, 1}, {0, -1, -2, -3, -4, -5, -6, -7, -7, -7}, 0, 2, 0)
mk_sfx(3, 0, {12, 12, 10, 10, 8, 6, 4}, {0, 2, 4, 7, 7, 5, 7}, -1, 5, 0)
mk_sfx(4, 2, {14, 12, 10, 8, 6, 4, 2}, {-1, -2, -3, -4, -5, -6, -7}, 0, 3, 0)

for i = 1, 48 do
 stars[i] = {
  x = math.random(0, 239),
  y = math.random(12, 135),
  s = (i % 3) + 1,
  c = (i % 3 == 0) and 13 or ((i % 3 == 1) and 14 or 15)
 }
end

local function spawn_parts(x, y, col, n, spd)
 for i = 1, n do
  local a = math.random() * 6.283
  local v = (0.4 + math.random() * 0.8) * (spd or 2)
  parts[#parts + 1] = {
   x = x, y = y,
   vx = math.cos(a) * v, vy = math.sin(a) * v,
   life = math.random(10, 24), maxl = 24, col = col
  }
 end
end

local function reset_game()
 score = 0
 combo = 1
 combo_t = 0
 wave = 1
 shake = 0
 ship = {x = 34, y = 68, hp = 3, inv = 0, cd = 0, spread = 0, shield = false}
 bullets = {}
 enemies = {}
 ebullets = {}
 pickups = {}
 parts = {}
 state = "play"
end

local function add_score(pts)
 score = score + pts * combo
 combo = math.min(8, combo + 1)
 combo_t = 150
 if score > best then
  best = score
  pmem(0, best)
 end
end

local function spawn_enemy()
 local r = math.random()
 local kind = "drone"
 local hp = 1
 local y = math.random(20, 120)
 if wave >= 2 and r > 0.62 then
  kind = "weaver"
  hp = 2
 elseif wave >= 3 and r > 0.84 then
  kind = "heavy"
  hp = 4 + wave // 3
 end
 enemies[#enemies + 1] = {
  kind = kind, x = 250, y = y, base_y = y,
  vx = (kind == "heavy") and -0.7 or (-1.4 - math.min(1.4, wave * 0.12)),
  hp = hp, max_hp = hp, phase = math.random() * 6.28,
  shoot_cd = math.random(45, 110), flash = 0
 }
end

local function hurt_ship()
 if ship.inv > 0 then return end
 if ship.shield then
  ship.shield = false
  ship.inv = 45
  shake = 5
  spawn_parts(ship.x, ship.y, 11, 14, 2.4)
  sfx(4, "C-4", 16, 2)
  return
 end
 ship.hp = ship.hp - 1
 ship.inv = 75
 ship.spread = 0
 combo = 1
 combo_t = 0
 shake = 8
 spawn_parts(ship.x, ship.y, 3, 18, 2.8)
 sfx(4, "A-2", 24, 2)
 if ship.hp <= 0 then
  state = "over"
  sfx(2, "C-2", 36, 3)
 end
end

local function update_stars()
 for _, s in ipairs(stars) do
  s.x = s.x - s.s * 0.6
  if s.x < 0 then
   s.x = 240
   s.y = math.random(12, 135)
  end
 end
end

local function update_play()
 wave = 1 + score // 600
 if combo_t > 0 then
  combo_t = combo_t - 1
  if combo_t == 0 then combo = 1 end
 end
 if shake > 0 then shake = shake - 1 end
 if ship.inv > 0 then ship.inv = ship.inv - 1 end
 if ship.spread > 0 then ship.spread = ship.spread - 1 end
 if ship.cd > 0 then ship.cd = ship.cd - 1 end

 local spd = 2.1
 if btn(0) then ship.y = math.max(16, ship.y - spd) end
 if btn(1) then ship.y = math.min(128, ship.y + spd) end
 if btn(2) then ship.x = math.max(10, ship.x - spd) end
 if btn(3) then ship.x = math.min(180, ship.x + spd) end

 if (btn(4) or btn(5)) and ship.cd == 0 then
  ship.cd = 8
  bullets[#bullets + 1] = {x = ship.x + 7, y = ship.y, vx = 5.4, vy = 0}
  if ship.spread > 0 then
   bullets[#bullets + 1] = {x = ship.x + 5, y = ship.y - 2, vx = 5.0, vy = -1.1}
   bullets[#bullets + 1] = {x = ship.x + 5, y = ship.y + 2, vx = 5.0, vy = 1.1}
  end
  sfx(0, "G-5", 8, 0, 8)
 end

 local rate = math.max(16, 46 - wave * 3)
 if t % rate == 0 then spawn_enemy() end

 for i = #bullets, 1, -1 do
  local b = bullets[i]
  b.x = b.x + b.vx
  b.y = b.y + b.vy
  if b.x > 246 or b.y < 10 or b.y > 140 then
   table.remove(bullets, i)
  end
 end

 for i = #enemies, 1, -1 do
  local e = enemies[i]
  e.x = e.x + e.vx
  if e.kind == "weaver" then
   e.phase = e.phase + 0.08
   e.y = math.max(18, math.min(124, e.base_y + math.sin(e.phase) * 20))
  end
  if e.flash > 0 then e.flash = e.flash - 1 end

  e.shoot_cd = e.shoot_cd - 1
  if e.shoot_cd <= 0 and e.x < 228 and e.x > 40 then
   e.shoot_cd = (e.kind == "heavy") and 55 or 90
   local dx = ship.x - e.x
   local dy = ship.y - e.y
   local d = math.max(1, math.sqrt(dx * dx + dy * dy))
   local bspd = (e.kind == "heavy") and 2.3 or 1.9
   ebullets[#ebullets + 1] = {x = e.x - 4, y = e.y, vx = dx / d * bspd, vy = dy / d * bspd}
  end

  local rad = (e.kind == "heavy") and 8 or 6
  local dead = false
  for j = #bullets, 1, -1 do
   local b = bullets[j]
   if math.abs(b.x - e.x) < rad + 2 and math.abs(b.y - e.y) < rad + 2 then
    table.remove(bullets, j)
    e.hp = e.hp - 1
    e.flash = 4
    spawn_parts(b.x, b.y, 4, 4, 1.4)
    if e.hp <= 0 then
     dead = true
     local pts = (e.kind == "heavy") and 80 or ((e.kind == "weaver") and 35 or 20)
     add_score(pts)
     shake = math.max(shake, (e.kind == "heavy") and 5 or 2)
     spawn_parts(e.x, e.y, (e.kind == "heavy") and 3 or 2, 12, 2.2)
     sfx(2, "E-2", 18, 1, 10)
     if math.random() < 0.16 then
      pickups[#pickups + 1] = {
       x = e.x, y = e.y,
       kind = (math.random() < 0.6) and "spread" or "shield"
      }
     end
     break
    else
     sfx(1, "C-4", 6, 1, 7)
    end
   end
  end

  if not dead and math.abs(ship.x - e.x) < rad + 4 and math.abs(ship.y - e.y) < rad + 3 then
   dead = true
   hurt_ship()
  end

  if dead or e.x < -16 then
   table.remove(enemies, i)
  end
 end

 for i = #ebullets, 1, -1 do
  local b = ebullets[i]
  b.x = b.x + b.vx
  b.y = b.y + b.vy
  if math.abs(b.x - ship.x) < 5 and math.abs(b.y - ship.y) < 4 then
   table.remove(ebullets, i)
   hurt_ship()
  elseif b.x < -4 or b.x > 244 or b.y < 10 or b.y > 140 then
   table.remove(ebullets, i)
  end
 end

 for i = #pickups, 1, -1 do
  local p = pickups[i]
  p.x = p.x - 1.1
  if math.abs(p.x - ship.x) < 9 and math.abs(p.y - ship.y) < 9 then
   if p.kind == "spread" then
    ship.spread = 480
   else
    ship.shield = true
   end
   add_score(50)
   spawn_parts(p.x, p.y, 5, 10, 1.8)
   sfx(3, "C-5", 16, 2, 11)
   table.remove(pickups, i)
  elseif p.x < -8 then
   table.remove(pickups, i)
  end
 end

 for i = #parts, 1, -1 do
  local p = parts[i]
  p.x = p.x + p.vx
  p.y = p.y + p.vy
  p.life = p.life - 1
  if p.life <= 0 then table.remove(parts, i) end
 end
end

local function draw_ship(ox, oy)
 if ship.inv > 0 and (t // 3) % 2 == 0 then return end
 local x, y = ship.x + ox, ship.y + oy
 -- thruster flame
 local fl = 4 + (t % 4)
 tri(x - 6, y - 2, x - 6, y + 2, x - 6 - fl, y, (t % 2 == 0) and 4 or 3)
 -- fuselage
 tri(x + 8, y, x - 6, y - 5, x - 6, y + 5, 11)
 tri(x + 5, y, x - 4, y - 3, x - 4, y + 3, 12)
 rect(x - 1, y - 1, 3, 2, 9)
 if ship.shield then
  circb(x, y, 10, (t % 6 < 3) and 11 or 10)
 end
end

local function draw_play()
 local ox = (shake > 0) and math.random(-shake, shake) // 2 or 0
 local oy = (shake > 0) and math.random(-shake, shake) // 2 or 0

 for _, s in ipairs(stars) do
  pix(s.x + ox, s.y + oy, s.c)
 end

 for _, p in ipairs(pickups) do
  local c = (p.kind == "spread") and 4 or 5
  local r = 4 + ((t // 8) % 2)
  circb(p.x + ox, p.y + oy, r, c)
  print((p.kind == "spread") and "S" or "O", p.x - 2 + ox, p.y - 2 + oy, 12, true, 1, true)
 end

 for _, b in ipairs(bullets) do
  rect(b.x - 3 + ox, b.y - 1 + oy, 6, 2, 11)
  pix(b.x + 2 + ox, b.y + oy, 12)
 end

 for _, b in ipairs(ebullets) do
  circ(b.x + ox, b.y + oy, 2, 3)
  pix(b.x + ox, b.y + oy, 4)
 end

 for _, e in ipairs(enemies) do
  local x, y = e.x + ox, e.y + oy
  local c = (e.flash > 0) and 12 or ((e.kind == "heavy") and 2 or ((e.kind == "weaver") and 3 or 10))
  if e.kind == "heavy" then
   rect(x - 7, y - 6, 14, 12, c)
   rectb(x - 7, y - 6, 14, 12, 4)
   rect(x - 3, y - 2, 4, 4, 4)
  elseif e.kind == "weaver" then
   tri(x - 6, y, x + 5, y - 5, x + 5, y + 5, c)
   pix(x - 1, y, 4)
  else
   circ(x, y, 5, c)
   rect(x - 2, y - 1, 3, 2, 12)
  end
 end

 for _, p in ipairs(parts) do
  local sz = (p.life > 12) and 2 or 1
  rect(p.x + ox, p.y + oy, sz, sz, p.col)
 end

 if state == "play" then draw_ship(ox, oy) end

 -- HUD bar
 rect(0, 0, 240, 11, 0)
 line(0, 11, 239, 11, 15)
 print("SCORE " .. score, 4, 3, 12)
 if combo > 1 then
  print("x" .. combo, 84, 3, 4)
 end
 print("W" .. wave, 112, 3, 10)
 for i = 1, 3 do
  local col = (i <= ship.hp) and 2 or 15
  rect(196 + i * 10, 3, 7, 5, col)
 end
 if ship.spread > 0 then
  rect(142, 4, math.max(1, (ship.spread * 36) // 480), 3, 4)
 end
end

function TIC()
 t = t + 1
 cls(0)
 update_stars()

 if state == "title" then
  for _, s in ipairs(stars) do pix(s.x, s.y, s.c) end
  print("NEON DRIFT", 62, 32, 11, false, 2)
  print("NEON DRIFT", 61, 31, 12, false, 2)
  print("D-PAD MOVE   A FIRE", 64, 66, 13)
  if best > 0 then
   print("HIGH SCORE " .. best, 76, 84, 4)
  end
  if (t // 20) % 2 == 0 then
   print("PRESS A TO LAUNCH", 70, 106, 5)
  end
  if btnp(4) or btnp(5) then
   reset_game()
   sfx(3, "C-5", 12, 0)
  end
  return
 end

 if state == "play" then
  update_play()
  draw_play()
 else
  draw_play()
  rect(48, 42, 144, 54, 0)
  rectb(48, 42, 144, 54, 2)
  print("GAME OVER", 76, 50, 2, false, 2)
  print("SCORE " .. score .. "  BEST " .. best, 60, 70, 12)
  if (t // 20) % 2 == 0 then
   print("PRESS A TO RETRY", 74, 84, 4)
  end
  if btnp(4) or btnp(5) then
   reset_game()
  end
 end
end
