-- title:  Duel Tanks
-- author: Romakase
-- desc:   1P or 2P local couch tank arena with ricochet shells
-- script: lua

local state = "title"
local mode = 1 -- 1 = 1P vs AI, 2 = 2P couch versus
local t = 0
local map_idx = 1
local scores = {0, 0}
local round_t = 0
local winner = 0
local shake = 0

local tanks = {}
local shells = {}
local walls = {}
local parts = {}

local MAPS = {
 {
  {x=76,  y=38, w=12, h=60, brk=false},
  {x=152, y=38, w=12, h=60, brk=false},
  {x=112, y=24, w=16, h=14, brk=true},
  {x=112, y=98, w=16, h=14, brk=true},
  {x=112, y=60, w=16, h=16, brk=true},
 },
 {
  {x=64,  y=30, w=28, h=12, brk=false},
  {x=148, y=94, w=28, h=12, brk=false},
  {x=148, y=30, w=28, h=12, brk=true},
  {x=64,  y=94, w=28, h=12, brk=true},
  {x=112, y=54, w=16, h=28, brk=false},
 },
 {
  {x=58,  y=56, w=14, h=24, brk=true},
  {x=168, y=56, w=14, h=24, brk=true},
  {x=100, y=32, w=40, h=10, brk=false},
  {x=100, y=94, w=40, h=10, brk=false},
 },
}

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

-- 0: fire, 1: bounce, 2: boom, 3: win
mk_sfx(0, 3, {12, 9, 5, 2}, {3, 0, -3, -6}, -2, 3, 0)
mk_sfx(1, 1, {9, 6, 3}, {4, 6, 2}, -3, 5, 4)
mk_sfx(2, 3, {15, 13, 11, 9, 7, 5, 4, 3, 2, 1}, {0, -1, -2, -3, -4, -5, -6, -7, -7, -7}, 0, 2, 0)
mk_sfx(3, 1, {12, 12, 10, 10, 8, 6, 4}, {0, 4, 7, 7, 4, 7, 7}, 0, 5, 0)

local function spawn_parts(x, y, col, n, spd)
 for i = 1, n do
  local a = math.random() * 6.283
  local v = (0.3 + math.random() * 0.9) * (spd or 2)
  parts[#parts + 1] = {
   x = x, y = y, vx = math.cos(a) * v, vy = math.sin(a) * v,
   life = math.random(10, 26), col = col
  }
 end
end

local function start_round()
 walls = {}
 for _, w in ipairs(MAPS[map_idx]) do
  walls[#walls + 1] = {x = w.x, y = w.y, w = w.w, h = w.h, brk = w.brk, hp = w.brk and 2 or 99}
 end
 tanks = {
  {id = 1, x = 28,  y = 72, dx = 1,  dy = 0, col = 11, cd = 0, alive = true},
  {id = 2, x = 212, y = 72, dx = -1, dy = 0, col = 3,  cd = 0, alive = true, ai_t = 0, ai_dx = -1, ai_dy = 0},
 }
 shells = {}
 parts = {}
 round_t = 0
 winner = 0
 shake = 0
 state = "play"
end

local function start_match()
 scores = {0, 0}
 map_idx = 1
 start_round()
end

local function box_hit(x, y, r, w)
 return x + r > w.x and x - r < w.x + w.w and y + r > w.y and y - r < w.y + w.h
end

local function can_stand(x, y)
 if x < 10 or x > 230 or y < 20 or y > 126 then return false end
 for _, w in ipairs(walls) do
  if box_hit(x, y, 6, w) then return false end
 end
 return true
end

local function fire_shell(tk)
 if tk.cd > 0 then return end
 local own = 0
 for _, s in ipairs(shells) do
  if s.owner == tk.id then own = own + 1 end
 end
 if own >= 3 then return end
 tk.cd = 18
 local len = math.sqrt(tk.dx * tk.dx + tk.dy * tk.dy)
 local nx, ny = tk.dx / len, tk.dy / len
 shells[#shells + 1] = {
  owner = tk.id,
  x = tk.x + nx * 9, y = tk.y + ny * 9,
  vx = nx * 2.8, vy = ny * 2.8,
  bounces = 1, life = 180
 }
 spawn_parts(tk.x + nx * 8, tk.y + ny * 8, 4, 4, 1.2)
 sfx(0, "C-3", 10, tk.id - 1, 9)
end

local function move_tank(tk, ix, iy)
 if ix ~= 0 or iy ~= 0 then
  tk.dx, tk.dy = ix, iy
  local spd = 1.25
  local len = math.sqrt(ix * ix + iy * iy)
  local mx, my = ix / len * spd, iy / len * spd
  if can_stand(tk.x + mx, tk.y) then tk.x = tk.x + mx end
  if can_stand(tk.x, tk.y + my) then tk.y = tk.y + my end
 end
end

local function update_ai(tk, target)
 tk.ai_t = tk.ai_t - 1
 local dx = target.x - tk.x
 local dy = target.y - tk.y
 if tk.ai_t <= 0 then
  tk.ai_t = math.random(18, 42)
  local r = math.random()
  if r < 0.55 then
   tk.ai_dx = (math.abs(dx) > 16) and (dx > 0 and 1 or -1) or 0
   tk.ai_dy = (math.abs(dy) > 16) and (dy > 0 and 1 or -1) or 0
  else
   tk.ai_dx = math.random(-1, 1)
   tk.ai_dy = math.random(-1, 1)
  end
 end
 move_tank(tk, tk.ai_dx, tk.ai_dy)

 -- Aim & fire when roughly lined up horizontally, vertically, or diagonally
 local adx, ady = math.abs(dx), math.abs(dy)
 if adx < 12 or ady < 12 or math.abs(adx - ady) < 12 then
  tk.dx = (adx < 12) and 0 or (dx > 0 and 1 or -1)
  tk.dy = (ady < 12) and 0 or (dy > 0 and 1 or -1)
  if tk.cd == 0 and math.random() < 0.08 then
   fire_shell(tk)
  end
 end
end

local function update_play()
 if shake > 0 then shake = shake - 1 end

 if state == "round_end" then
  round_t = round_t + 1
  for i = #parts, 1, -1 do
   local p = parts[i]
   p.x = p.x + p.vx
   p.y = p.y + p.vy
   p.life = p.life - 1
   if p.life <= 0 then table.remove(parts, i) end
  end
  if round_t > 80 then
   if scores[1] >= 3 or scores[2] >= 3 then
    state = "match_end"
    sfx(3, "C-5", 24, 2)
   else
    map_idx = (map_idx % #MAPS) + 1
    start_round()
   end
  end
  return
 end

 -- Player 1 input
 local p1 = tanks[1]
 if p1.cd > 0 then p1.cd = p1.cd - 1 end
 local ix1 = (btn(3) and 1 or 0) - (btn(2) and 1 or 0)
 local iy1 = (btn(1) and 1 or 0) - (btn(0) and 1 or 0)
 move_tank(p1, ix1, iy1)
 if btnp(4) or btnp(5) then fire_shell(p1) end

 -- Player 2 or AI
 local p2 = tanks[2]
 if p2.cd > 0 then p2.cd = p2.cd - 1 end
 if mode == 2 then
  local ix2 = (btn(11) and 1 or 0) - (btn(10) and 1 or 0)
  local iy2 = (btn(9) and 1 or 0) - (btn(8) and 1 or 0)
  move_tank(p2, ix2, iy2)
  if btnp(12) or btnp(13) then fire_shell(p2) end
 else
  update_ai(p2, p1)
 end

 -- Update shells
 for i = #shells, 1, -1 do
  local s = shells[i]
  s.life = s.life - 1
  local nx, ny = s.x + s.vx, s.y + s.vy
  local bounced = false
  local remove = s.life <= 0

  if nx < 5 or nx > 235 then
   if s.bounces > 0 then
    s.vx = -s.vx
    s.bounces = s.bounces - 1
    bounced = true
   else
    remove = true
   end
  elseif ny < 15 or ny > 131 then
   if s.bounces > 0 then
    s.vy = -s.vy
    s.bounces = s.bounces - 1
    bounced = true
   else
    remove = true
   end
  end

  for wi = #walls, 1, -1 do
   local w = walls[wi]
   if box_hit(nx, ny, 2, w) then
    if w.brk then
     w.hp = w.hp - 1
     spawn_parts(nx, ny, 4, 6, 1.5)
     if w.hp <= 0 then
      spawn_parts(w.x + w.w / 2, w.y + w.h / 2, 3, 12, 2.0)
      table.remove(walls, wi)
     end
     remove = true
    elseif s.bounces > 0 then
     if not box_hit(s.x, ny, 2, w) then
      s.vx = -s.vx
     else
      s.vy = -s.vy
     end
     s.bounces = s.bounces - 1
     bounced = true
    else
     remove = true
    end
    break
   end
  end

  if bounced then
   sfx(1, "G-5", 6, 2, 7)
   spawn_parts(s.x, s.y, 12, 4, 1.1)
  else
   s.x, s.y = nx, ny
  end

  -- Hit tanks
  if not remove then
   for _, tk in ipairs(tanks) do
    if tk.alive and math.abs(s.x - tk.x) < 7 and math.abs(s.y - tk.y) < 7 then
     tk.alive = false
     winner = (tk.id == 1) and 2 or 1
     scores[winner] = scores[winner] + 1
     shake = 8
     spawn_parts(tk.x, tk.y, tk.col, 24, 2.8)
     spawn_parts(tk.x, tk.y, 4, 14, 2.0)
     sfx(2, "C-2", 32, 3, 12)
     state = "round_end"
     round_t = 0
     remove = true
     break
    end
   end
  end

  if remove then table.remove(shells, i) end
 end

 for i = #parts, 1, -1 do
  local p = parts[i]
  p.x = p.x + p.vx
  p.y = p.y + p.vy
  p.life = p.life - 1
  if p.life <= 0 then table.remove(parts, i) end
 end
end

local function draw_tank(tk, ox, oy)
 if not tk.alive then return end
 local x, y = tk.x + ox, tk.y + oy
 rect(x - 5, y - 5, 10, 10, tk.col)
 rectb(x - 5, y - 5, 10, 10, 12)
 rect(x - 2, y - 2, 4, 4, 0)
 local len = math.sqrt(tk.dx * tk.dx + tk.dy * tk.dy)
 local bx, by = tk.dx / len * 8, tk.dy / len * 8
 line(x, y, x + bx, y + by, 12)
 line(x + 1, y, x + bx + 1, y + by, 4)
end

local function draw_arena()
 local ox = (shake > 0) and math.random(-shake, shake) // 2 or 0
 local oy = (shake > 0) and math.random(-shake, shake) // 2 or 0

 -- Arena floor & border
 rect(4 + ox, 14 + oy, 232, 118, 15)
 rect(6 + ox, 16 + oy, 228, 114, 0)

 for _, w in ipairs(walls) do
  local c = w.brk and ((w.hp == 2) and 3 or 2) or 14
  rect(w.x + ox, w.y + oy, w.w, w.h, c)
  rectb(w.x + ox, w.y + oy, w.w, w.h, w.brk and 4 or 13)
 end

 for _, tk in ipairs(tanks) do draw_tank(tk, ox, oy) end

 for _, s in ipairs(shells) do
  circ(s.x + ox, s.y + oy, 2, 4)
  pix(s.x + ox, s.y + oy, 12)
 end

 for _, p in ipairs(parts) do
  rect(p.x + ox, p.y + oy, 2, 2, p.col)
 end

 -- Top scoreboard
 rect(0, 0, 240, 12, 0)
 print("P1 " .. scores[1], 10, 3, 11)
 local p2_lbl = (mode == 1) and "CPU " or "P2 "
 print(p2_lbl .. scores[2], 194, 3, 3)
 print("FIRST TO 3", 90, 3, 13)

 if state == "round_end" then
  local msg = (winner == 1) and "P1 SCORES" or ((mode == 1) and "CPU SCORES" or "P2 SCORES")
  rect(74, 56, 92, 20, 0)
  rectb(74, 56, 92, 20, (winner == 1) and 11 or 3)
  print(msg, 90, 63, 12)
 end
end

function TIC()
 t = t + 1
 cls(0)

 if state == "title" then
  print("DUEL TANKS", 62, 24, 3, false, 2)
  print("DUEL TANKS", 61, 23, 12, false, 2)
  print("RICOCHET ARENA COMBAT", 56, 48, 13)

  if btnp(0) or btnp(1) or btnp(2) or btnp(3) then
   mode = (mode == 1) and 2 or 1
   sfx(1, "E-5", 6, 0, 7)
  end

  local c1 = (mode == 1) and 11 or 14
  local c2 = (mode == 2) and 3 or 14
  print((mode == 1 and "> " or "  ") .. "1P VS CPU", 84, 72, c1)
  print((mode == 2 and "> " or "  ") .. "2P VERSUS", 84, 86, c2)

  if (t // 20) % 2 == 0 then
   print("PRESS A TO BATTLE", 70, 110, 4)
  end
  if btnp(4) or btnp(5) then
   start_match()
   sfx(3, "C-5", 10, 0)
  end
  return
 end

 if state == "play" or state == "round_end" then
  update_play()
  draw_arena()
 else
  draw_arena()
  rect(46, 42, 148, 54, 0)
  rectb(46, 42, 148, 54, (winner == 1) and 11 or 3)
  local wmsg = (winner == 1) and "P1 WINS" or ((mode == 1) and "CPU WINS" or "P2 WINS")
  print(wmsg, 76, 50, (winner == 1) and 11 or 3, false, 2)
  print("FINAL " .. scores[1] .. " - " .. scores[2], 88, 70, 12)
  if (t // 20) % 2 == 0 then
   print("PRESS A FOR REMATCH", 64, 84, 4)
  end
  if btnp(4) or btnp(5) then start_match() end
  if btnp(6) or btnp(7) then state = "title" end
 end
end
