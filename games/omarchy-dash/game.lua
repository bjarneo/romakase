-- title:  Omarchy Dash
-- author: Romakase
-- desc:   Omarchy-styled rhythm runner across floating tiling windows
-- script: lua

-- Palette (Omarchy Tokyo Night, set in meta.yml):
-- 0:bg  1:surface  2:sel  3:muted  4:dim  5:fg  6:bright  7:white
-- 8:emerald  9:mint  10:cyan  11:blue  12:purple  13:coral  14:amber  15:gold

local GROUND = 114
local PS = 13
local PX = 54
local SPD = 2.5
local GRAV = 0.42
local JUMP_V = -5.45
local PAD_V = -7.25
local ORB_V = -5.55
local LEVEL_END = 7600

-- 13x13 Omarchy square logo bitmap (1 = emerald, 0 = ink)
local LOGO = {
 "1111111111111",
 "1000001000001",
 "1011111001101",
 "1010000000101",
 "1010000000101",
 "1010000000101",
 "1110000000101",
 "1010000000101",
 "1010000000101",
 "1010000000101",
 "1011111111101",
 "1000001000001",
 "1111111011111",
}

local ZONES = {
 -- 1: Tokyo Night
 {accent = 11, sub = 10, bar = 8,  trail = {8, 9, 10, 11, 12, 8, 10}, slat = 2},
 -- 2: Hackerman
 {accent = 8,  sub = 9,  bar = 10, trail = {8, 9, 10, 11, 8, 15, 9},  slat = 1},
 -- 3: Ethereal / Retro 82
 {accent = 12, sub = 14, bar = 15, trail = {12, 13, 14, 15, 10, 8, 7}, slat = 2},
}

local state = "title"
local practice = false
local t = 0
local attempts = 1
local best_pct = pmem(0)
local best_coins = pmem(1)
local muted = false

local cam_x = 0
local py = GROUND - PS
local vy = 0
local on_ground = true
local coyote = 0
local ang = 0
local dead_t = 0
local win_t = 0
local beat_flash = 0
local zone_flash = 0
local last_zone = 1
local shake = 0
local last_step = -1
local jump_buf = 0
local orb_lock = false
local land_sq = 0

local cp_x = 0
local cp_y = GROUND - PS
local cp_coins = 0

local trail = {}
local parts = {}
local waves = {}
local streaks = {}
local dots = {}
local obs = {}
local coins = {}
local coins_got = 0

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

-- 0: bass, 1: lead, 2: kick, 3: hat/snare, 4: jump, 5: boost, 6: crash, 7: win, 8: coin
mk_sfx(0, 2, {11, 9, 7, 5, 3, 1}, {0, 0, 0, 0, 0, 0}, -1, 2, 0)
mk_sfx(1, 1, {8, 7, 6, 4, 2, 1}, {0, 0, 0, 0, 0, 0}, -1, 4, 0)
mk_sfx(2, 0, {13, 10, 7, 4, 1}, {3, -1, -5, -7, -7}, -2, 2, 0)
mk_sfx(3, 3, {8, 5, 2, 1}, {4, 2, -2, -5}, -3, 4, 0)
mk_sfx(4, 1, {10, 8, 5, 2}, {0, 2, 4, 6}, -3, 5, 0)
mk_sfx(5, 0, {13, 11, 9, 7, 5, 3}, {0, 3, 5, 7, 7, 7}, -2, 5, 4)
mk_sfx(6, 3, {15, 13, 10, 8, 6, 4, 2, 1}, {0, -1, -2, -3, -4, -5, -6, -7}, 0, 2, 0)
mk_sfx(7, 1, {13, 13, 11, 11, 9, 9, 7, 5, 3}, {0, 4, 7, 7, 4, 7, 7, 7, 7}, 0, 5, 0)
mk_sfx(8, 0, {12, 12, 10, 8, 6, 3}, {0, 5, 7, 7, 7, 7}, -2, 6, 0)

for i = 1, 38 do
 dots[i] = {x = (i * 37) % 240, y = 16 + (i * 23) % 86, c = (i % 3 == 0) and 4 or 3, sp = 0.08 + (i % 3) * 0.06}
end
for i = 1, 10 do
 streaks[i] = {x = math.random(0, 239), y = math.random(18, GROUND - 10), len = math.random(12, 28), sp = 4 + math.random(0, 3)}
end

local function add_spike(x, y)
 obs[#obs + 1] = {kind = "spike", x = x, y = y or (GROUND - 12), w = 12, h = 12}
end
local function add_spikes(x, n, y)
 for i = 0, n - 1 do add_spike(x + i * 12, y) end
end
local function add_block(x, y, w, h)
 obs[#obs + 1] = {kind = "block", x = x, y = y, w = w or 16, h = h or 16}
end
local function add_pad(x, y)
 obs[#obs + 1] = {kind = "pad", x = x, y = (y or GROUND) - 4, w = 14, h = 4}
end
local function add_orb(x, y)
 obs[#obs + 1] = {kind = "orb", x = x, y = y, w = 14, h = 14, used = false}
end
local function add_coin(x, y)
 coins[#coins + 1] = {x = x, y = y, got = false}
end

local function build_level()
 obs = {}
 coins = {}

 -- Zone 1 (0% - 35%): Tokyo Night
 add_spike(340)
 add_spike(520)
 add_spikes(700, 2)
 add_block(880, GROUND - 16, 60, 16)
 add_spike(1000)
 add_block(1100, GROUND - 16, 40, 16)
 add_block(1175, GROUND - 32, 48, 32)
 add_spikes(1140, 3)

 add_spike(1360)
 add_block(1470, GROUND - 16, 36, 16)
 add_block(1540, GROUND - 32, 36, 32)
 add_block(1610, GROUND - 48, 86, 16)
 add_spikes(1506, 13)
 add_spike(1660, GROUND - 60)
 add_coin(1632, GROUND - 68)

 add_pad(1830, GROUND)
 add_spikes(1848, 5)
 add_block(1895, GROUND - 44, 96, 14)
 add_block(2035, GROUND - 28, 72, 14)
 add_spikes(1995, 9)
 add_spikes(2220, 2)

 -- Zone 2 (35% - 70%): Hackerman
 add_block(2400, GROUND - 16, 52, 16)
 add_orb(2492, GROUND - 40)
 add_spikes(2454, 9)
 add_block(2555, GROUND - 34, 64, 14)

 add_orb(2660, GROUND - 50)
 add_spikes(2620, 9)
 add_block(2725, GROUND - 44, 92, 14)
 add_spike(2780, GROUND - 56)

 add_spikes(2930, 2)
 add_block(3060, GROUND - 18, 32, 18)
 add_block(3130, GROUND - 34, 32, 34)
 add_block(3200, GROUND - 18, 32, 18)
 add_spikes(3092, 3)
 add_spikes(3162, 3)
 add_pad(3320, GROUND)
 add_spikes(3338, 5)
 add_block(3385, GROUND - 46, 108, 14)
 add_spike(3455, GROUND - 58)

 add_spikes(3660, 2)
 add_spikes(3820, 2)
 add_block(3960, GROUND - 16, 48, 16)
 add_pad(3990, GROUND - 16)
 add_spikes(4010, 7)
 add_block(4065, GROUND - 54, 84, 14)
 add_coin(4100, GROUND - 76)
 add_orb(4190, GROUND - 54)
 add_spikes(4150, 9)
 add_block(4255, GROUND - 34, 96, 14)
 add_spike(4310, GROUND - 46)

 add_spikes(4480, 2)
 add_block(4610, GROUND - 16, 40, 16)
 add_orb(4690, GROUND - 38)
 add_orb(4765, GROUND - 50)
 add_spikes(4652, 15)
 add_block(4830, GROUND - 42, 76, 14)

 add_spikes(5060, 2)
 add_pad(5180, GROUND)
 add_spikes(5198, 5)
 add_block(5245, GROUND - 46, 60, 14)
 add_block(5355, GROUND - 30, 60, 14)
 add_block(5465, GROUND - 16, 60, 16)
 add_spikes(5308, 13)

 -- Zone 3 (70% - 100%): Ethereal
 add_spikes(5690, 2)
 add_spike(5840)
 add_spikes(5980, 2)
 add_block(6120, GROUND - 18, 36, 18)
 add_block(6195, GROUND - 36, 44, 36)
 add_pad(6220, GROUND - 36)
 add_spikes(6156, 3)
 add_spikes(6240, 9)
 add_block(6280, GROUND - 68, 116, 14)
 add_spike(6348, GROUND - 80)
 add_coin(6316, GROUND - 88)

 add_orb(6445, GROUND - 58)
 add_orb(6525, GROUND - 44)
 add_spikes(6404, 17)
 add_block(6605, GROUND - 26, 68, 14)

 add_spikes(6860, 2)
 add_pad(7010, GROUND)
 add_spikes(7028, 5)
 add_block(7075, GROUND - 44, 86, 14)
 add_spikes(7310, 2)
end

local function current_zone(x)
 if x >= 5320 then return 3 end
 if x >= 2660 then return 2 end
 return 1
end

local function spawn_parts(x, y, cols, n, spd)
 for i = 1, n do
  local a = math.random() * 6.283
  local v = (0.4 + math.random() * 0.9) * (spd or 2.2)
  parts[#parts + 1] = {
   x = x, y = y, vx = math.cos(a) * v, vy = math.sin(a) * v,
   life = math.random(12, 26), col = cols[math.random(1, #cols)],
   sz = math.random(1, 3)
  }
 end
end

-- Square-cornered Omarchy shockwave
local function spawn_wave(x, y, col, max_r)
 waves[#waves + 1] = {x = x, y = y, r = 4, max_r = max_r or 22, col = col}
end

local function reset_run(inc_attempt, full_reset)
 if inc_attempt then attempts = attempts + 1 end
 if full_reset or not practice then
  cp_x = 0
  cp_y = GROUND - PS
  cp_coins = 0
  for _, c in ipairs(coins) do c.got = false end
  coins_got = 0
 else
  coins_got = cp_coins
  for _, c in ipairs(coins) do
   if c.x > cp_x + PX then c.got = false end
  end
 end
 cam_x = cp_x
 py = cp_y
 vy = 0
 on_ground = true
 coyote = 0
 ang = 0
 dead_t = 0
 win_t = 0
 shake = 0
 land_sq = 0
 zone_flash = 0
 last_zone = current_zone(cam_x)
 last_step = -1
 jump_buf = 0
 orb_lock = false
 trail = {}
 parts = {}
 waves = {}
 for _, o in ipairs(obs) do o.used = false end
 state = "play"
end

local BASS1 = {"C-2", nil, "C-2", nil, "G-1", nil, "G-1", nil, "A#1", nil, "A#1", nil, "F-1", nil, "G-1", nil}
local BASS2 = {"D#2", "D#2", nil, "D#2", "A#1", "A#1", nil, "A#1", "C-2", "C-2", nil, "C-2", "G-1", nil, "A#1", "B-1"}
local LEAD1 = {"C-4", nil, "D#4", "G-4", nil, "F-4", "D#4", nil, "A#3", nil, "D-4", "F-4", nil, "D#4", "D-4", nil}
local LEAD2 = {"G-4", nil, "A#4", "C-5", nil, "A#4", "G-4", nil, "F-4", nil, "G-4", "D#4", nil, "D-4", "C-4", nil}
local LEAD3 = {"C-5", "G-4", "D#5", nil, "C-5", "A#4", "G-4", nil, "F-4", "G-4", "A#4", "C-5", "D-5", nil, "C-5", "A#4"}

local function update_music()
 if muted then return end
 local step = math.floor(cam_x / 34)
 if step ~= last_step then
  last_step = step
  local idx = (step % 16) + 1
  local z = current_zone(cam_x)
  if step % 4 == 0 then
   beat_flash = 6
   sfx(2, "C-2", 6, 2, 10)
  elseif step % 4 == 2 then
   sfx(3, "C-4", 5, 2, 7)
  elseif z >= 2 and step % 2 == 1 then
   sfx(3, "G-5", 2, 2, 4)
  end
  local bn = (z >= 2) and BASS2[idx] or BASS1[idx]
  if bn then sfx(0, bn, 8, 0, 8) end
  local ln = (z == 3) and LEAD3[idx] or ((z == 2) and LEAD2[idx] or LEAD1[idx])
  if ln and cam_x > 240 then sfx(1, ln, 6, 1, 6) end
 end
end

local function crash()
 local pct = math.min(99, math.floor((cam_x / LEVEL_END) * 100))
 if not practice and pct > best_pct then
  best_pct = pct
  pmem(0, best_pct)
 end
 state = "dead"
 dead_t = 24
 shake = 7
 spawn_wave(PX + PS / 2, py + PS / 2, 13, 26)
 spawn_parts(PX + PS / 2, py + PS / 2, {8, 10, 11, 13, 7}, 28, 3.1)
 sfx(6, "C-2", 26, 3, 13)
end

local function update_play()
 if beat_flash > 0 then beat_flash = beat_flash - 1 end
 if zone_flash > 0 then zone_flash = zone_flash - 1 end
 if shake > 0 then shake = shake - 1 end
 if land_sq > 0 then land_sq = land_sq - 1 end
 update_music()

 local z = current_zone(cam_x)
 if z ~= last_zone then
  last_zone = z
  zone_flash = 10
  shake = 3
  spawn_wave(PX + PS / 2, py + PS / 2, ZONES[z].accent, 30)
 end

 local holding = btn(4) or btn(5) or btn(0)
 local pressed = btnp(4) or btnp(5) or btnp(0)
 if pressed then jump_buf = 6 end
 if jump_buf > 0 then jump_buf = jump_buf - 1 end
 if not holding then orb_lock = false end

 local was_ground = on_ground
 local prev_y = py
 cam_x = cam_x + SPD
 local wx = cam_x + PX

 if practice and on_ground and cam_x - cp_x >= 1150 then
  local safe = true
  for _, o in ipairs(obs) do
   if o.kind == "spike" and math.abs(o.x - wx) < 42 then safe = false break end
  end
  if safe then
   cp_x = cam_x
   cp_y = py
   cp_coins = coins_got
   spawn_wave(PX + PS / 2, py + PS / 2, 10, 18)
  end
 end

 -- Skewed pixel-background ribbon trailing off the Omarchy square
 local tcols = ZONES[z].trail
 for i = 1, 3 do
  local row_band = math.random(0, PS - 3)
  local ci = ((math.floor(cam_x / 18) + math.floor(row_band / 2) + i) % #tcols) + 1
  trail[#trail + 1] = {
   wx = wx - 1 + math.random(-2, 0),
   y = py + row_band,
   col = tcols[ci],
   sz = (i == 1) and 3 or 2,
   life = math.random(22, 36),
  }
 end
 for i = #trail, 1, -1 do
  trail[i].life = trail[i].life - 1
  if trail[i].life <= 0 then table.remove(trail, i) end
 end

 if (on_ground or coyote > 0) and (holding or jump_buf > 0) then
  vy = JUMP_V
  on_ground = false
  coyote = 0
  jump_buf = 0
  orb_lock = true
  spawn_parts(PX + 2, py + PS, {8, 10, 7}, 5, 1.4)
  sfx(4, "E-5", 6, 3, 8)
 end

 vy = math.min(7.5, vy + GRAV)
 py = py + vy
 on_ground = false

 if py + PS >= GROUND then
  py = GROUND - PS
  vy = 0
  on_ground = true
 end

 local px1, py1, px2, py2 = wx + 2, py + 2, wx + PS - 2, py + PS - 1
 for _, o in ipairs(obs) do
  if o.x + o.w >= wx - 16 and o.x <= wx + 32 then
   if o.kind == "block" then
    if wx + PS - 2 > o.x and wx + 2 < o.x + o.w then
     if vy >= 0 and prev_y + PS <= o.y + 6 and py + PS >= o.y then
      py = o.y - PS
      vy = 0
      on_ground = true
     elseif py + PS - 2 > o.y and py + 2 < o.y + o.h then
      crash()
      return
     end
    end
   elseif o.kind == "pad" then
    if wx + PS > o.x and wx < o.x + o.w and py + PS >= o.y and py <= o.y + o.h + 4 then
     vy = PAD_V
     on_ground = false
     coyote = 0
     orb_lock = true
     shake = 3
     spawn_wave(PX + PS / 2, py + PS, 15, 22)
     spawn_parts(PX + PS / 2, py + PS, {15, 8, 7}, 10, 2.3)
     sfx(5, "G-5", 10, 3, 10)
    end
   elseif o.kind == "orb" then
    if not o.used and wx + PS + 3 > o.x and wx - 3 < o.x + o.w and py + PS + 3 > o.y and py - 3 < o.y + o.h then
     if pressed or (holding and not orb_lock) then
      o.used = true
      vy = ORB_V
      on_ground = false
      coyote = 0
      jump_buf = 0
      orb_lock = true
      shake = 2
      spawn_wave(o.x - cam_x + 7, o.y + 7, 10, 20)
      spawn_parts(o.x - cam_x + 7, o.y + 7, {10, 8, 7}, 10, 2.1)
      sfx(5, "B-5", 10, 3, 11)
     end
    end
   elseif o.kind == "spike" then
    if px2 > o.x + 3 and px1 < o.x + o.w - 3 and py2 > o.y + 4 and py1 < o.y + o.h then
     crash()
     return
    end
   end
  end
 end

 for _, c in ipairs(coins) do
  if not c.got and math.abs(wx + PS / 2 - c.x) < 11 and math.abs(py + PS / 2 - c.y) < 11 then
   c.got = true
   coins_got = coins_got + 1
   if not practice and coins_got > best_coins then
    best_coins = coins_got
    pmem(1, best_coins)
   end
   spawn_wave(c.x - cam_x, c.y, 15, 18)
   spawn_parts(c.x - cam_x, c.y, {15, 14, 7}, 12, 2.2)
   sfx(8, "E-6", 14, 3, 11)
  end
 end

 if on_ground then
  coyote = 3
  if not was_ground then
   land_sq = 3
   spawn_parts(PX + 4, py + PS, {8, 5}, 4, 1.0)
  end
 else
  if coyote > 0 then coyote = coyote - 1 end
 end

 if on_ground then
  local target = math.floor(ang / 90 + 0.5) * 90
  ang = ang + (target - ang) * 0.45
  if math.abs(target - ang) < 1 then ang = target % 360 end
 else
  ang = (ang + 6.9) % 360
 end

 for _, sl in ipairs(streaks) do
  sl.x = sl.x - sl.sp * (z == 3 and 1.5 or 1.0)
  if sl.x + sl.len < 0 then
   sl.x = 240 + math.random(0, 40)
   sl.y = math.random(18, GROUND - 10)
  end
 end
 for i = #waves, 1, -1 do
  waves[i].r = waves[i].r + 2.0
  if waves[i].r >= waves[i].max_r then table.remove(waves, i) end
 end
 for i = #parts, 1, -1 do
  local p = parts[i]
  p.x = p.x + p.vx
  p.y = p.y + p.vy
  p.vy = p.vy + 0.12
  p.life = p.life - 1
  if p.life <= 0 then table.remove(parts, i) end
 end

 if cam_x >= LEVEL_END then
  if not practice then
   best_pct = 100
   pmem(0, 100)
   if coins_got > best_coins then
    best_coins = coins_got
    pmem(1, best_coins)
   end
  end
  state = "win"
  win_t = 0
  shake = 5
  spawn_wave(PX + PS / 2, py + PS / 2, 8, 36)
  spawn_parts(PX + PS / 2, py + PS / 2, {8, 10, 11, 15, 7}, 36, 3.2)
  sfx(7, "C-5", 28, 3, 13)
 end
end

local function draw_omarchy_square(sx, sy, deg, sq)
 local rad = deg * math.pi / 180
 local cs, sn = math.cos(rad), math.sin(rad)
 local half = (PS - 1) / 2
 local cx, cy = sx + half, sy + half + (sq and sq > 0 and 1 or 0)
 for dy = -9, 9 do
  for dx = -9, 9 do
   local u = math.floor(dx * cs + dy * sn + half + 0.5)
   local v = math.floor(-dx * sn + dy * cs + half + 0.5)
   if u >= 0 and u < PS and v >= 0 and v < PS then
    local bit = LOGO[v + 1]:sub(u + 1, u + 1)
    pix(cx + dx, cy + dy, (bit == "1") and 8 or 0)
   end
  end
 end
end

-- Omarchy skewed pixel-picker background slats + clean terminal dot-matrix
local function draw_bg(ox, oy)
 local z = current_zone(cam_x)
 local zt = ZONES[z]
 cls((zone_flash > 6) and 1 or 0)

 -- Skewed Omarchy theme-picker slats drifting in parallax (slope 0.22)
 local spacing = 54
 local off = math.floor(cam_x * 0.22) % spacing
 local y0, y1 = 16, GROUND - 2
 local skew = math.floor((y1 - y0) * 0.22)
 for i = -1, 6 do
  local bx = i * spacing - off + ox
  local sw = 24
  local col = ((i + math.floor(cam_x * 0.22 / spacing)) % 2 == 0) and 1 or zt.slat
  -- Parallelogram slat made of two triangles
  tri(bx + skew, y0 + oy, bx + skew + sw, y0 + oy, bx, y1 + oy, col)
  tri(bx + skew + sw, y0 + oy, bx + sw, y1 + oy, bx, y1 + oy, col)
  local edge = (beat_flash > 3) and zt.accent or 3
  line(bx + skew, y0 + oy, bx, y1 + oy, edge)
 end

 -- Subtle floating pixel dots
 for _, d in ipairs(dots) do
  local sx = (d.x - math.floor(cam_x * d.sp)) % 240
  pix(sx + ox, d.y + oy, d.c)
 end

 -- Fast horizontal data streaks in Zone 2 & 3
 if z >= 2 and state == "play" then
  for _, sl in ipairs(streaks) do
   line(sl.x + ox, sl.y + oy, sl.x + sl.len + ox, sl.y + oy, 3)
   pix(sl.x + ox, sl.y + oy, zt.sub)
  end
 end

 -- Clean architectural Omarchy floor rail
 rect(0, GROUND + oy, 240, 136 - GROUND, 0)
 line(0, GROUND + oy, 239, GROUND + oy, (beat_flash > 2) and zt.bar or zt.accent)
 local gx = -(math.floor(cam_x) % 20)
 for x = gx, 240, 20 do
  line(x + ox, GROUND + 1 + oy, x - 5 + ox, 135 + oy, 2)
  pix(x + ox, GROUND + 6 + oy, 3)
 end
 line(0, GROUND + 11 + oy, 239, GROUND + 11 + oy, 2)
end

-- Draw a floating Hyprland / Omarchy tiling window platform
local function draw_window(sx, sy, w, h, zt)
 rect(sx, sy, w, h, 1)
 -- Top titlebar strip
 rect(sx + 1, sy + 1, w - 2, 3, 2)
 rectb(sx, sy, w, h, zt.accent)
 -- Corner focus ticks & tiny terminal prompt pips
 pix(sx + 3, sy + 2, zt.bar)
 if w >= 24 then pix(sx + 6, sy + 2, zt.sub) end
 if w >= 36 then
  rect(sx + 4, sy + 7, math.min(w - 10, 18), 1, 3)
  if h >= 14 then rect(sx + 4, sy + 10, math.min(w - 14, 12), 1, 4) end
 end
end

-- Draw a glitch-shard hazard (sharp square-stepped coral/amber fangs, no generic triangle)
local function draw_shard(sx, sy, w, h)
 local flick = ((t // 4 + sx) % 2 == 0)
 rect(sx + 1, sy + h - 2, w - 2, 2, 13)
 rect(sx + 2, sy + h - 5, w - 4, 3, 13)
 rect(sx + 4, sy + h - 9, w - 8, 4, flick and 13 or 14)
 rect(sx + 5, sy + h - 12, 2, 3, 7)
 pix(sx + 3, sy + h - 6, 14)
 pix(sx + w - 4, sy + h - 4, 15)
end

-- Draw an Omarchy diamond workspace node (square-rotated orb)
local function draw_node(cx, cy, used, zt)
 local r = 5 + ((t // 6) % 2)
 local c = used and 3 or zt.sub
 line(cx, cy - r, cx + r, cy, c)
 line(cx + r, cy, cx, cy + r, c)
 line(cx, cy + r, cx - r, cy, c)
 line(cx - r, cy, cx, cy - r, c)
 rect(cx - 1, cy - 1, 3, 3, used and 2 or 8)
 if not used then pix(cx, cy, 7) end
end

local function draw_world()
 local ox = (shake > 0) and math.random(-shake, shake) // 2 or 0
 local oy = (shake > 0) and math.random(-shake, shake) // 2 or 0
 local z = current_zone(cam_x)
 local zt = ZONES[z]

 draw_bg(ox, oy)

 -- Practice checkpoint diamond
 if practice and cp_x > 0 then
  local cx = math.floor(cp_x + PX - cam_x)
  if cx >= -8 and cx <= 248 then
   rectb(cx - 3 + ox, cp_y + oy, 7, 7, 10)
   rect(cx - 1 + ox, cp_y + 2 + oy, 3, 3, 8)
  end
 end

 -- Pixel-background trail behind the Omarchy square
 for _, tr in ipairs(trail) do
  local sx = math.floor(tr.wx - cam_x)
  if sx >= -4 and sx <= 240 then
   local sz = (tr.life > 18) and tr.sz or ((tr.life > 9) and 2 or 1)
   rect(sx + ox, math.floor(tr.y) + oy, sz, sz, tr.col)
  end
 end

 -- Obstacles
 for _, o in ipairs(obs) do
  local sx = math.floor(o.x - cam_x)
  if sx + o.w >= -8 and sx <= 248 then
   if o.kind == "block" then
    draw_window(sx + ox, o.y + oy, o.w, o.h, zt)
   elseif o.kind == "spike" then
    draw_shard(sx + ox, o.y + oy, o.w, o.h)
   elseif o.kind == "pad" then
    local up = (t // 4) % 3
    rect(sx + ox, o.y + 2 + oy, o.w, 2, 15)
    rect(sx + 2 + ox, o.y + 1 + oy, o.w - 4, 1, 7)
    -- Animated upward chevron bar
    line(sx + 3 + ox, o.y - up + oy, sx + o.w - 4 + ox, o.y - up + oy, 8)
   elseif o.kind == "orb" then
    draw_node(sx + 7 + ox, o.y + 7 + oy, o.used, zt)
   end
  end
 end

 -- Square-framed Gold Omarchy Coins
 for _, c in ipairs(coins) do
  if not c.got then
   local sx = math.floor(c.x - cam_x)
   if sx >= -8 and sx <= 248 then
    local bob = math.floor(math.sin(t * 0.12 + c.x) * 2)
    rect(sx - 4 + ox, c.y + bob - 4 + oy, 9, 9, 1)
    rectb(sx - 4 + ox, c.y + bob - 4 + oy, 9, 9, 15)
    rect(sx - 2 + ox, c.y + bob - 2 + oy, 5, 5, 14)
    rect(sx - 1 + ox, c.y + bob - 1 + oy, 3, 3, 7)
   end
  end
 end

 -- Victory Omarchy Gate
 local portal_x = math.floor(LEVEL_END + PX - cam_x)
 if portal_x < 252 then
  rect(portal_x + ox, 18 + oy, 12, GROUND - 18, 1)
  rectb(portal_x + ox, 18 + oy, 12, GROUND - 18, 8)
  rect(portal_x + 4 + ox, 22 + oy, 4, GROUND - 26, (t % 6 < 3) and 7 or 9)
 end

 -- Square Omarchy shockwaves
 for _, wv in ipairs(waves) do
  local r = math.floor(wv.r)
  rectb(math.floor(wv.x - r) + ox, math.floor(wv.y - r) + oy, r * 2, r * 2, wv.col)
 end

 -- Player
 if state == "play" or state == "win" then
  draw_omarchy_square(PX + ox, math.floor(py) + oy, ang, land_sq)
 end

 -- Particles
 for _, p in ipairs(parts) do
  rect(p.x + ox, p.y + oy, p.sz, p.sz, p.col)
 end

 -- Minimal Waybar-style top HUD
 rect(0, 0, 240, 12, 0)
 line(0, 12, 239, 12, 3)
 local pct = math.min(100, math.floor((cam_x / LEVEL_END) * 100))
 print((practice and "PRAC " or "RUN ") .. attempts, 5, 4, practice and 10 or 5, false, 1, true)
 rect(56, 4, 110, 4, 2)
 rect(56, 4, math.floor(110 * pct / 100), 4, zt.bar)
 print(pct .. "%", 171, 4, 6, false, 1, true)
 for i = 1, 3 do
  local cx = 204 + i * 9
  rect(cx, 3, 6, 6, (i <= coins_got) and 15 or 2)
  rectb(cx, 3, 6, 6, (i <= coins_got) and 7 or 3)
 end
end

build_level()

function TIC()
 t = t + 1
 if btnp(6) or btnp(7) then muted = not muted end

 if state == "title" then
  cam_x = (cam_x + 1.2) % 1200
  draw_bg(0, 0)
  if btnp(0) or btnp(1) or btnp(2) or btnp(3) then
   practice = not practice
   sfx(4, "G-5", 5, 3, 7)
  end

  -- Clean top bar rule
  rect(0, 0, 240, 12, 0)
  line(0, 12, 239, 12, 3)
  print("ROMAKASE // OMARCHY", 6, 4, 5, false, 1, true)

  -- Animated Omarchy square & skewed pixel trail
  local ty = 52 + math.sin(t * 0.08) * 5
  local tc = ZONES[1].trail
  for i = 1, 20 do
   local ci = ((i + t // 3) % #tc) + 1
   local sz = (i < 12) and 3 or 2
   local yy = ty + 2 + math.sin(t * 0.08 - i * 0.24) * 4 + (i % 3) * 2
   rect(112 - i * 4, yy, sz, sz, tc[ci])
  end
  draw_omarchy_square(113, ty, (t * 2) % 360, 0)

  print("OMARCHY DASH", 48, 22, 8, false, 2)
  print("OMARCHY DASH", 47, 21, 6, false, 2)

  -- Square-framed mode pills
  rect(44, 80, 68, 13, (not practice) and 2 or 1)
  rectb(44, 80, 68, 13, (not practice) and 8 or 3)
  print("NORMAL", 60, 84, (not practice) and 7 or 4)

  rect(128, 80, 68, 13, practice and 2 or 1)
  rectb(128, 80, 68, 13, practice and 10 or 3)
  print("PRACTICE", 138, 84, practice and 7 or 4)

  if best_pct > 0 then
   print("BEST " .. best_pct .. "%   COINS " .. best_coins .. "/3", 58, 99, 15)
  else
   print("A JUMP   X MUTE", 76, 99, 5)
  end
  if (t // 18) % 2 == 0 then
   print("PRESS A TO START", 72, 120, 8)
  end
  if btnp(4) or btnp(5) then
   attempts = 1
   reset_run(false, true)
   sfx(5, "C-5", 10, 3)
  end
  return
 end

 if state == "play" then
  update_play()
  draw_world()
 elseif state == "dead" then
  dead_t = dead_t - 1
  if shake > 0 then shake = shake - 1 end
  for i = #waves, 1, -1 do
   waves[i].r = waves[i].r + 2.2
   if waves[i].r >= waves[i].max_r then table.remove(waves, i) end
  end
  for i = #parts, 1, -1 do
   local p = parts[i]
   p.x = p.x + p.vx
   p.y = p.y + p.vy
   p.vy = p.vy + 0.14
   p.life = p.life - 1
   if p.life <= 0 then table.remove(parts, i) end
  end
  draw_world()
  if dead_t <= 0 then reset_run(true, false) end
 elseif state == "win" then
  win_t = win_t + 1
  if shake > 0 then shake = shake - 1 end
  for i = #waves, 1, -1 do
   waves[i].r = waves[i].r + 2.0
   if waves[i].r >= waves[i].max_r then table.remove(waves, i) end
  end
  for i = #parts, 1, -1 do
   local p = parts[i]
   p.x = p.x + p.vx
   p.y = p.y + p.vy
   p.vy = p.vy + 0.10
   p.life = p.life - 1
   if p.life <= 0 then table.remove(parts, i) end
  end
  if win_t % 16 == 0 then
   local fx, fy = math.random(40, 200), math.random(22, 68)
   spawn_wave(fx, fy, 8, 18)
   spawn_parts(fx, fy, {8, 10, 11, 15, 7}, 14, 2.5)
  end
  draw_world()
  rect(34, 32, 172, 68, 1)
  rectb(34, 32, 172, 68, 8)
  print("BOOT COMPLETE", 56, 42, 8, false, 2)
  print("100%   RUNS " .. attempts, 74, 62, 6)
  print("COINS " .. coins_got .. "/3" .. (practice and " (PRACTICE)" or ""), 72, 74, 15)
  if (t // 18) % 2 == 0 then
   print("PRESS A TO PLAY AGAIN", 58, 88, 10)
  end
  if btnp(4) or btnp(5) then
   attempts = 1
   reset_run(false, true)
  end
 end
end
