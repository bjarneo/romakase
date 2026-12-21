-- title:  Omarchy Dash
-- author: Romakase
-- desc:   One-level Geometry Dash style rhythm runner for Omarchy
-- script: lua

local GROUND = 112
local PS = 13
local PX = 54
local SPD = 2.5
local GRAV = 0.42
local JUMP_V = -5.45
local PAD_V = -7.25
local ORB_V = -5.55
local LEVEL_END = 7600

-- 13x13 Omarchy square logo bitmap (1 = logo green, 0 = dark interior)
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

local TRAIL_COLS = {5, 6, 11, 10, 9, 1, 4}

local state = "title"
local t = 0
local attempts = 1
local best_pct = pmem(0)
local muted = false

local cam_x = 0
local py = GROUND - PS
local vy = 0
local on_ground = true
local ang = 0
local dead_t = 0
local win_t = 0
local beat_flash = 0
local last_step = -1
local jump_buf = 0
local orb_lock = false

local trail = {}
local parts = {}
local stars = {}
local buildings = {}
local obs = {} -- {kind="spike"|"block"|"pad"|"orb", x, y, w, h, used}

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

-- 0: bass, 1: lead, 2: kick, 3: snare, 4: jump, 5: pad/orb, 6: crash, 7: win
mk_sfx(0, 2, {10, 9, 7, 5, 3, 1}, {0, 0, 0, 0, 0, 0}, -1, 2, 0)
mk_sfx(1, 1, {8, 7, 5, 3, 1}, {0, 0, 0, 0, 0}, -1, 4, 0)
mk_sfx(2, 0, {12, 10, 7, 4, 1}, {2, -2, -5, -7, -7}, -2, 2, 0)
mk_sfx(3, 3, {9, 6, 3, 1}, {3, 1, -2, -5}, -2, 4, 0)
mk_sfx(4, 1, {10, 8, 5, 2}, {0, 2, 4, 6}, -3, 5, 0)
mk_sfx(5, 0, {12, 11, 9, 7, 5, 3}, {0, 3, 5, 7, 7, 7}, -2, 5, 4)
mk_sfx(6, 3, {15, 13, 10, 8, 6, 4, 2, 1}, {0, -1, -2, -3, -4, -5, -6, -7}, 0, 2, 0)
mk_sfx(7, 1, {13, 13, 11, 11, 9, 9, 7, 5, 3}, {0, 4, 7, 7, 4, 7, 7, 7, 7}, 0, 5, 0)

for i = 1, 36 do
 stars[i] = {x = (i * 41) % 240, y = 14 + (i * 19) % 66, c = (i % 3 == 0) and 13 or 14}
end
for i = 1, 18 do
 buildings[i] = {x = (i - 1) * 26, w = 16 + (i * 7) % 14, h = 18 + (i * 13) % 34}
end

-- Helper builders for handcrafted level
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

local function build_level()
 obs = {}

 -- Section 1 (0% - 16%): Warmup jumps & first blocks
 add_spike(340)
 add_spike(520)
 add_spikes(700, 2)
 add_block(880, GROUND - 16, 48, 16)
 add_spike(980)
 add_block(1080, GROUND - 16, 32, 16)
 add_block(1150, GROUND - 32, 36, 32)
 add_spikes(1112, 3)

 -- Section 2 (16% - 36%): Stairways & first jump pad
 add_spike(1350)
 add_block(1470, GROUND - 16, 28, 16)
 add_block(1545, GROUND - 32, 28, 32)
 add_block(1620, GROUND - 48, 56, 16)
 add_spikes(1500, 14)
 add_spike(1656, GROUND - 60)

 add_pad(1830, GROUND)
 add_spikes(1848, 6)
 add_block(1930, GROUND - 44, 68, 14)
 add_spike(1960, GROUND - 56)
 add_block(2060, GROUND - 28, 54, 14)
 add_spikes(2000, 10)
 add_spikes(2220, 2)

 -- Section 3 (36% - 56%): Jump orbs & rhythm platforms
 add_block(2400, GROUND - 16, 44, 16)
 add_orb(2495, GROUND - 42)
 add_spikes(2446, 9)
 add_block(2570, GROUND - 34, 52, 14)

 add_orb(2680, GROUND - 54)
 add_spikes(2626, 10)
 add_block(2755, GROUND - 46, 60, 14)
 add_spike(2785, GROUND - 58)

 add_spikes(2930, 2)
 add_block(3060, GROUND - 18, 24, 18)
 add_block(3135, GROUND - 34, 24, 34)
 add_block(3210, GROUND - 18, 24, 18)
 add_spikes(3086, 4)
 add_spikes(3161, 4)
 add_pad(3320, GROUND)
 add_spikes(3338, 6)
 add_block(3420, GROUND - 46, 86, 14)
 add_spike(3455, GROUND - 58)

 -- Section 4 (56% - 76%): Neon drop & fast chains
 add_spikes(3660, 2)
 add_spikes(3820, 2)
 add_block(3960, GROUND - 16, 40, 16)
 add_pad(3982, GROUND - 16)
 add_spikes(4004, 8)
 add_block(4110, GROUND - 54, 64, 14)
 add_orb(4230, GROUND - 54)
 add_spikes(4178, 9)
 add_block(4300, GROUND - 34, 58, 14)
 add_spike(4328, GROUND - 46)

 add_spikes(4480, 2)
 add_block(4610, GROUND - 16, 32, 16)
 add_orb(4700, GROUND - 38)
 add_orb(4795, GROUND - 52)
 add_spikes(4644, 17)
 add_block(4870, GROUND - 42, 64, 14)

 add_spikes(5060, 2)
 add_pad(5180, GROUND)
 add_spikes(5198, 6)
 add_block(5280, GROUND - 46, 48, 14)
 add_block(5385, GROUND - 30, 48, 14)
 add_block(5490, GROUND - 16, 48, 16)
 add_spikes(5330, 13)

 -- Section 5 (76% - 93%): Final gauntlet
 add_spikes(5690, 2)
 add_spike(5840)
 add_spikes(5980, 2)
 add_block(6120, GROUND - 18, 28, 18)
 add_block(6200, GROUND - 36, 28, 36)
 add_pad(6212, GROUND - 36)
 add_spikes(6150, 4)
 add_spikes(6232, 10)
 add_block(6360, GROUND - 64, 68, 14)
 add_spike(6392, GROUND - 76)

 add_orb(6495, GROUND - 56)
 add_orb(6595, GROUND - 42)
 add_spikes(6432, 20)
 add_block(6680, GROUND - 26, 52, 14)

 add_spikes(6860, 2)
 add_pad(7010, GROUND)
 add_spikes(7028, 6)
 add_block(7115, GROUND - 44, 70, 14)
 add_spikes(7310, 2)
end

local function spawn_parts(x, y, cols, n, spd)
 for i = 1, n do
  local a = math.random() * 6.283
  local v = (0.4 + math.random() * 0.9) * (spd or 2.2)
  parts[#parts + 1] = {
   x = x, y = y, vx = math.cos(a) * v, vy = math.sin(a) * v,
   life = math.random(12, 28), col = cols[math.random(1, #cols)],
   sz = math.random(1, 3)
  }
 end
end

local function reset_run(inc_attempt)
 if inc_attempt then attempts = attempts + 1 end
 cam_x = 0
 py = GROUND - PS
 vy = 0
 on_ground = true
 ang = 0
 dead_t = 0
 win_t = 0
 last_step = -1
 jump_buf = 0
 orb_lock = false
 trail = {}
 parts = {}
 for _, o in ipairs(obs) do o.used = false end
 state = "play"
end

local BASS = {"C-2", nil, "C-2", nil, "G-1", nil, "G-1", nil, "A#1", nil, "A#1", nil, "F-1", nil, "G-1", nil}
local LEAD = {"C-4", nil, "D#4", "G-4", nil, "F-4", "D#4", nil, "A#3", nil, "D-4", "F-4", nil, "D#4", "D-4", nil}
local LEAD2 = {"G-4", nil, "A#4", "C-5", nil, "A#4", "G-4", nil, "F-4", nil, "G-4", "D#4", nil, "D-4", "C-4", nil}

local function update_music()
 if muted then return end
 local step = math.floor(cam_x / 34)
 if step ~= last_step then
  last_step = step
  local idx = (step % 16) + 1
  if step % 4 == 0 then
   beat_flash = 6
   sfx(2, "C-2", 6, 2, 10)
  elseif step % 4 == 2 then
   sfx(3, "C-4", 5, 2, 7)
  end
  local bn = BASS[idx]
  if bn then sfx(0, bn, 8, 0, 8) end
  local ln = (cam_x > 3600) and LEAD2[idx] or LEAD[idx]
  if ln and cam_x > 260 then sfx(1, ln, 6, 1, 6) end
 end
end

local function crash()
 local pct = math.min(99, math.floor((cam_x / LEVEL_END) * 100))
 if pct > best_pct then
  best_pct = pct
  pmem(0, best_pct)
 end
 state = "dead"
 dead_t = 28
 spawn_parts(PX + PS / 2, py + PS / 2, {5, 6, 11, 12, 4}, 28, 3.0)
 sfx(6, "C-2", 26, 3, 13)
end

local function update_play()
 if beat_flash > 0 then beat_flash = beat_flash - 1 end
 update_music()

 local holding = btn(4) or btn(5) or btn(0)
 local pressed = btnp(4) or btnp(5) or btnp(0)
 if pressed then jump_buf = 6 end
 if jump_buf > 0 then jump_buf = jump_buf - 1 end
 if not holding then orb_lock = false end

 local prev_y = py
 cam_x = cam_x + SPD
 local wx = cam_x + PX

 -- Spawn dense pixel-background trail blocks behind the square
 for i = 1, 2 do
  local row_band = math.random(0, PS - 3)
  local ci = ((math.floor(cam_x / 22) + math.floor(row_band / 2)) % #TRAIL_COLS) + 1
  trail[#trail + 1] = {
   wx = wx - 1 + math.random(-1, 1),
   y = py + row_band,
   col = TRAIL_COLS[ci],
   sz = (i == 1) and 3 or 2,
   life = math.random(18, 30),
   maxl = 30
  }
 end
 for i = #trail, 1, -1 do
  trail[i].life = trail[i].life - 1
  if trail[i].life <= 0 then table.remove(trail, i) end
 end

 -- Jump from ground / block
 if on_ground and (holding or jump_buf > 0) then
  vy = JUMP_V
  on_ground = false
  jump_buf = 0
  orb_lock = true
  spawn_parts(PX + 3, py + PS, {5, 11, 12}, 5, 1.4)
  sfx(4, "E-5", 6, 3, 8)
 end

 vy = math.min(7.5, vy + GRAV)
 py = py + vy
 on_ground = false

 -- Floor collision
 if py + PS >= GROUND then
  py = GROUND - PS
  vy = 0
  on_ground = true
 end

 -- Obstacles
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
     orb_lock = true
     spawn_parts(PX + PS / 2, py + PS, {4, 5, 12}, 10, 2.2)
     sfx(5, "G-5", 10, 3, 10)
    end
   elseif o.kind == "orb" then
    if not o.used and wx + PS + 3 > o.x and wx - 3 < o.x + o.w and py + PS + 3 > o.y and py - 3 < o.y + o.h then
     if (pressed or (holding and not orb_lock)) then
      o.used = true
      vy = ORB_V
      on_ground = false
      jump_buf = 0
      orb_lock = true
      spawn_parts(o.x - cam_x + 7, o.y + 7, {11, 12, 5}, 12, 2.2)
      sfx(5, "B-5", 10, 3, 11)
     end
    end
   elseif o.kind == "spike" then
    -- Forgiving inner triangle hitbox
    if px2 > o.x + 3 and px1 < o.x + o.w - 3 and py2 > o.y + 4 and py1 < o.y + o.h then
     crash()
     return
    end
   end
  end
 end

 -- Rotation: spin smoothly in air, snap to 90 deg on ground
 if on_ground then
  local target = math.floor(ang / 90 + 0.5) * 90
  ang = ang + (target - ang) * 0.45
  if math.abs(target - ang) < 1 then ang = target % 360 end
 else
  ang = (ang + 6.9) % 360
 end

 -- Update particles
 for i = #parts, 1, -1 do
  local p = parts[i]
  p.x = p.x + p.vx
  p.y = p.y + p.vy
  p.vy = p.vy + 0.12
  p.life = p.life - 1
  if p.life <= 0 then table.remove(parts, i) end
 end

 -- Victory portal
 if cam_x >= LEVEL_END then
  best_pct = 100
  pmem(0, 100)
  state = "win"
  win_t = 0
  spawn_parts(PX + PS / 2, py + PS / 2, {5, 11, 4, 12, 6}, 36, 3.2)
  sfx(7, "C-5", 28, 3, 13)
 end
end

local function draw_omarchy_square(sx, sy, deg)
 local rad = deg * math.pi / 180
 local cs, sn = math.cos(rad), math.sin(rad)
 local half = (PS - 1) / 2
 local cx, cy = sx + half, sy + half
 for dy = -9, 9 do
  for dx = -9, 9 do
   local u = math.floor(dx * cs + dy * sn + half + 0.5)
   local v = math.floor(-dx * sn + dy * cs + half + 0.5)
   if u >= 0 and u < PS and v >= 0 and v < PS then
    local bit = LOGO[v + 1]:sub(u + 1, u + 1)
    pix(cx + dx, cy + dy, (bit == "1") and 5 or 0)
   end
  end
 end
end

local function draw_bg()
 cls(0)
 -- Twinkling pixel stars
 for _, s in ipairs(stars) do
  local sx = (s.x - math.floor(cam_x * 0.12)) % 240
  pix(sx, s.y, s.c)
 end
 -- Parallax pixel skyline pulsing on beat
 local bcol = (beat_flash > 2) and 8 or 15
 local wcol = (cam_x > 3600) and 11 or 5
 for _, b in ipairs(buildings) do
  local bx = ((b.x - math.floor(cam_x * 0.25)) % 468) - 30
  rect(bx, GROUND - b.h, b.w, b.h, bcol)
  for wy = GROUND - b.h + 4, GROUND - 8, 6 do
   for wx = bx + 3, bx + b.w - 5, 5 do
    if ((wx + wy) % 3) ~= 0 then
     rect(wx, wy, 2, 2, (beat_flash > 3) and wcol or 14)
    end
   end
  end
 end

 -- Scrolling pixel-grid floor
 rect(0, GROUND, 240, 136 - GROUND, 0)
 line(0, GROUND, 239, GROUND, (beat_flash > 2) and 5 or 11)
 local gx = -(math.floor(cam_x) % 16)
 for x = gx, 240, 16 do
  line(x, GROUND + 1, x, 135, 15)
 end
 line(0, GROUND + 12, 239, GROUND + 12, 15)
end

local function draw_world()
 draw_bg()

 -- Pixel-background trail behind the Omarchy square
 for _, tr in ipairs(trail) do
  local sx = math.floor(tr.wx - cam_x)
  if sx >= -4 and sx <= 240 then
   local sz = (tr.life > 12) and tr.sz or 1
   rect(sx, math.floor(tr.y), sz, sz, tr.col)
  end
 end

 -- Obstacles
 for _, o in ipairs(obs) do
  local sx = math.floor(o.x - cam_x)
  if sx + o.w >= -8 and sx <= 248 then
   if o.kind == "block" then
    rect(sx, o.y, o.w, o.h, 8)
    rectb(sx, o.y, o.w, o.h, 11)
    rect(sx + 2, o.y + 2, o.w - 4, 2, 10)
   elseif o.kind == "spike" then
    tri(sx, o.y + o.h, sx + o.w / 2, o.y, sx + o.w, o.y + o.h, 2)
    line(sx, o.y + o.h, sx + o.w / 2, o.y, 12)
    line(sx + o.w / 2, o.y, sx + o.w, o.y + o.h, 4)
   elseif o.kind == "pad" then
    rect(sx, o.y + 1, o.w, 3, 4)
    rect(sx + 2, o.y, o.w - 4, 2, 12)
   elseif o.kind == "orb" then
    local pulse = ((t // 6) % 2)
    circb(sx + 7, o.y + 7, 6 + pulse, o.used and 14 or 11)
    circ(sx + 7, o.y + 7, 3, o.used and 15 or 5)
    pix(sx + 7, o.y + 7, 12)
   end
  end
 end

 -- Victory portal gate at LEVEL_END
 local portal_x = math.floor(LEVEL_END + PX - cam_x)
 if portal_x < 252 then
  rect(portal_x, 24, 10, GROUND - 24, 6)
  rectb(portal_x - 1, 24, 12, GROUND - 24, 5)
  rect(portal_x + 3, 28, 4, GROUND - 32, (t % 6 < 3) and 12 or 11)
 end

 -- Player
 if state == "play" or state == "win" then
  draw_omarchy_square(PX, math.floor(py), ang)
 end

 -- Particles
 for _, p in ipairs(parts) do
  rect(p.x, p.y, p.sz, p.sz, p.col)
 end

 -- Top HUD: progress bar + attempt
 local pct = math.min(100, math.floor((cam_x / LEVEL_END) * 100))
 rect(58, 5, 124, 5, 15)
 rect(59, 6, math.floor(122 * pct / 100), 3, 5)
 print(pct .. "%", 186, 5, 12)
 print("ATT " .. attempts, 6, 5, 13)
end

build_level()

function TIC()
 t = t + 1
 if btnp(6) or btnp(7) then muted = not muted end

 if state == "title" then
  cam_x = (cam_x + 1.2) % 600
  draw_bg()
  -- Animated Omarchy logo & demo pixel trail on title
  local ty = 58 + math.sin(t * 0.08) * 6
  for i = 1, 16 do
   local ci = ((i + t // 4) % #TRAIL_COLS) + 1
   local sz = (i < 10) and 3 or 2
   rect(112 - i * 4, ty + 2 + math.sin(t * 0.08 - i * 0.25) * 5 + (i % 3) * 2, sz, sz, TRAIL_COLS[ci])
  end
  draw_omarchy_square(113, ty, (t * 2) % 360)

  print("OMARCHY DASH", 48, 18, 5, false, 2)
  print("OMARCHY DASH", 47, 17, 12, false, 2)
  print("LEVEL 1 : BOOT SEQUENCE", 52, 38, 11)
  print("HOLD A TO JUMP   X MUTE", 52, 92, 13)
  if best_pct > 0 then
   print("BEST " .. best_pct .. "%", 96, 102, 4)
  end
  if (t // 18) % 2 == 0 then
   print("PRESS A TO DASH", 74, 120, 5)
  end
  if btnp(4) or btnp(5) or btnp(0) then
   attempts = 1
   reset_run(false)
   sfx(5, "C-5", 10, 3)
  end
  return
 end

 if state == "play" then
  update_play()
  draw_world()
 elseif state == "dead" then
  dead_t = dead_t - 1
  for i = #parts, 1, -1 do
   local p = parts[i]
   p.x = p.x + p.vx
   p.y = p.y + p.vy
   p.vy = p.vy + 0.14
   p.life = p.life - 1
   if p.life <= 0 then table.remove(parts, i) end
  end
  draw_world()
  if dead_t <= 0 then reset_run(true) end
 elseif state == "win" then
  win_t = win_t + 1
  for i = #parts, 1, -1 do
   local p = parts[i]
   p.x = p.x + p.vx
   p.y = p.y + p.vy
   p.vy = p.vy + 0.10
   p.life = p.life - 1
   if p.life <= 0 then table.remove(parts, i) end
  end
  if win_t % 18 == 0 then
   spawn_parts(math.random(40, 200), math.random(24, 70), {5, 11, 4, 12}, 14, 2.4)
  end
  draw_world()
  rect(38, 36, 164, 62, 0)
  rectb(38, 36, 164, 62, 5)
  print("LEVEL COMPLETE", 52, 46, 5, false, 2)
  print("100%  ATTEMPTS: " .. attempts, 68, 68, 12)
  if (t // 18) % 2 == 0 then
   print("PRESS A TO PLAY AGAIN", 58, 84, 4)
  end
  if btnp(4) or btnp(5) then
   attempts = 1
   reset_run(false)
  end
 end
end
