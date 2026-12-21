love.filesystem.setSymlinksEnabled(true)
local studio=require('studio')
local GROUND = 114
local PS = 13
local PX = 54
local SPD = 2.5
local GRAV = 0.42
local JUMP_V = -5.45
local PAD_V = -7.25
local ORB_V = -5.55
local LEVEL_END = 7600
local mode, act = 1, 1 -- Story, Normal, Practice
local campaign = false
local page, page_t, lives = 1,0,3
local saved_act = math.max(1,math.min(4,studio.save(3)))
local tickets, misses, reason = 0,0,''
local stops={'TOKYO NIGHT','JADE CANAL','EMBER BRIDGE','THE GHOST LINE','LAST LOCAL'}
local scenes={
 {
  {'DASH','I ran the fastest route across Omarchy.','The station put my time up in lights.','record'},
  {'NORI','Dash! The last train just copied your run.','You skipped three stops. So did the train.','cat'},
  {'NORI','See that kid with the cake? Her dad is','on the night shift. His stop is gone.','cake'},
  {'DASH','I can put those stops back.','Jump the red spikes. Reach the green gate.','gate'},
 },
 {
  {'NORI','Tokyo Night is back on the board!','Twelve people just got on.','cat'},
  {'DASH','Twelve? The route planner called it','an empty station.','record'},
  {'NORI','It counts tickets. Kids ride free.','Let the gold pads launch you over the canal.','cake'},
 },
 {
  {'DASH','Jade Canal is open. But something red','keeps turning the signals back.','ghost'},
  {'NORI','That is your record. The train follows','your ghost until somebody beats it.','cat'},
  {'DASH','Then I need a shortcut to the engine.','Ride the pads. Tap again on blue diamonds.','gate'},
 },
 {
  {'NORI','All three stops are lit. The ghost still','has the engine set to express.','ghost'},
  {'DASH','What if I erase my record at the switches?','Will that get everyone home?','record'},
  {'NORI','Yes. Jump the red bolts, then hit all','three gold switches to stop the ghost.','gate'},
 },
 {
  {'NORI','The clock just wiped your name off the','board. You were eleven minutes late.','cat'},
  {'DASH','Did she make it?','The kid with the cake?','record'},
  {'NORI','Her dad blew out the candles on platform','three. He saved the corner piece for you.','cake'},
  {'DASH','Nori put a new record up in lights.','Every passenger home.','home'},
 },
}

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
 {accent = 13, sub = 10, bar = 9, trail = {9, 7, 10, 11, 12, 13, 15}},
}

local state = "title"
local practice = false
local t = 0
local attempts = 1
local best_pct = studio.save(0)
local best_coins = studio.save(1)
local muted = studio.save(2)==1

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
local dots = {}
local obs = {}
local coins = {}
local coins_got = 0

-- The train runs at 150 pixels per second. Each 60-pixel beat lasts 24 ticks.
local function sound(...)
 if not muted then studio.sound(...) end
end

-- Four arrangements share the same station melody. Zero means a rest.
local roots={{24,20,17,19},{17,19,24,22},{20,22,24,27},{24,24,20,19}}
local melody={
 {51,55,58,0,55,53,51,48, 55,0,56,55,51,0,48,50},
 {53,0,56,60,0,56,53,51, 50,55,0,58,55,0,53,50},
 {55,58,60,63,0,60,58,55, 58,62,0,60,58,55,53,0},
 {48,55,51,55,60,55,51,55, 48,55,58,55,63,60,58,55},
}

local function music_tick(step,z,soft)
 if step==last_step then return end
 last_step=step
 local slot=step%16
 local root=roots[z][math.floor(step/16)%4+1]
 if slot%4==0 then beat_flash=5 end
 if not soft then
  if slot%8==0 or slot==6 or (z==4 and slot==11) then sound(2,'C-2',11,2,15)
  elseif slot%8==4 then sound(9,'D-3',10,2,9)
  elseif slot%2==0 or z==4 then sound(3,'C-6',5,2,4) end
 end
 if slot%4==0 or slot==6 or slot==11 or (z==4 and slot%2==0) then
  sound(0,root+(slot==6 and 7 or slot==11 and 12 or 0),12,0,soft and 6 or 11)
 end
 if slot%2==0 then
  local lead=melody[z][(math.floor(step/2))%16+1]
  if lead>0 then sound(soft and 10 or 1,lead,15,1,soft and 7 or 9) end
 elseif not soft and step%4==3 then
  sound(10,root+36+(slot==7 and 7 or 0),6,1,4)
 end
end

for i = 1, 38 do
 dots[i] = {x = (i * 37) % 240, y = 16 + (i * 23) % 86, c = (i % 3 == 0) and 4 or 3, sp = 0.08 + (i % 3) * 0.06}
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

-- A station has four 720-pixel stretches. Each starts on an empty rail.
local function build_story()
 for section=0,(act==4 and 2 or 3) do
  local x=section*720
  if act==1 then
   add_spikes(x+240,section<2 and 1 or 2)
   if section==0 then add_spike(x+420)
   else add_block(x+405,98,section==3 and 98 or 62,16) end
   if section==3 then add_spike(x+474,86) end
   add_spikes(x+600,section%2+1)
   if section==2 then add_coin(x+334,77) end
  elseif act==2 then
   if section==2 then
    add_pad(x+180)
    add_spikes(x+201,4)
    add_block(x+245,80,70,34)
    add_spikes(x+315,3)
    add_block(x+354,90,83,24)
   else
    add_spikes(x+180,section%2+1)
    add_pad(x+336)
    add_spikes(x+358,4)
    add_block(x+403,87,section==3 and 98 or 71,27)
    if section==3 then add_spike(x+463,75) end
   end
   if section==1 then add_coin(x+487,50) end
   if section%2==0 then add_spikes(x+600,2)
   else add_block(x+584,98,52,16) end
  elseif act==3 then
   add_block(x+174,98,46,16)
   if section%2==0 then
    add_pad(x+320)
    add_spikes(x+344,4)
    add_block(x+387,86,73,28)
    if section==0 then add_block(x+493,99,48,15) end
    if section==2 then add_coin(x+245,60) end
   else
    add_block(x+320,98,48,16)
    add_orb(x+401,62)
    add_spikes(x+370,7)
    add_block(x+452,94,section==3 and 92 or 52,20)
   end
   add_spikes(x+600,2)
  else
   if section==0 then add_spike(x+360)
   elseif section==1 then add_block(x+354,98,68,16)
   else add_pad(x+328);add_spikes(x+352,4);add_block(x+397,92,57,22) end
   add_coin(x+596,78)
  end
 end
end

local function build_level()
 obs = {}
 coins = {}
 LEVEL_END=campaign and (act==4 and 2160 or 2880) or 7600
 if campaign then build_story();return end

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
 if campaign then return act==5 and 3 or act end
 if x >= 5320 then return 3 end
 if x >= 2660 then return 2 end
 return 1
end

local function update_music()
 music_tick(math.floor(cam_x/15),current_zone(cam_x),false)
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

local focus,queued=120,false
local function reset_run(inc_attempt, full_reset)
 focus,queued=120,false
 if inc_attempt then attempts = attempts + 1 end
 if full_reset or not (practice or campaign) then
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

local function start_stage()
 lives=3
 build_level()
 reset_run(false,true)
 sound(5,'C-4',13,3,11)
end

local function scene(n)
 state='scene'
 act,page,page_t=n,1,0
 cam_x=0
 shake,beat_flash,last_step=0,0,-1
 sound(8,'C-4',15,3,10)
end

local function to_title()
 state='title'
 cam_x,shake,beat_flash,last_step=0,0,0,-1
 campaign,practice=false,false
end

local function crash(message)
 local pct = math.min(99, math.floor((cam_x / LEVEL_END) * 100))
 if campaign then
  lives=lives-1
  misses=misses+1
  reason=message or 'SIGNAL LOST'
 elseif not practice and pct > best_pct then
  best_pct = pct
  studio.save(0, best_pct)
 end
 state = "dead"
 dead_t = 24
 shake = 7
 spawn_wave(PX + PS / 2, py + PS / 2, 13, 26)
 spawn_parts(PX + PS / 2, py + PS / 2, {8, 10, 11, 13, 7}, 28, 3.1)
 sound(6, "C-2", 15, 3, 13)
end

-- Use distance as the clock so bolts keep their timing after a checkpoint.
local function ghost_bolt()
 local phase=cam_x%720
 if phase>194 then return end
 local x=PX+6+(126-phase)*1.3
 local y=106-math.max(0,54-phase)*1.15
 return math.floor(x),math.floor(y)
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

 local holding = studio.down(4) or studio.down(5) or studio.down(0)
 local pressed = queued or studio.pressed(4) or studio.pressed(5) or studio.pressed(0)
 queued=false
 if pressed then jump_buf = 6 end
 if jump_buf > 0 then jump_buf = jump_buf - 1 end
 if not holding then orb_lock = false end

 local was_ground = on_ground
 local prev_y = py
 cam_x = cam_x + SPD
 local wx = cam_x + PX

 if campaign and cam_x%720==0 and cam_x<LEVEL_END then
  focus=120
  cp_x,cp_y,cp_coins=cam_x,GROUND-PS,coins_got
  spawn_wave(PX+6,py+6,9,18)
  sound(10,'C-5',10,3,10)
 elseif practice and on_ground and cam_x - cp_x >= 1150 then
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
  sound(4, "E-4", 9, 3, 8)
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
 if campaign and act==4 then
  local bx,by=ghost_bolt()
  if bx and math.abs(bx-PX-6)<11 and math.abs(by-py-6)<10 then
   crash('GHOST BOLT');return
  end
  if cam_x%720==25 then sound(6,'G-3',8,3,6) end
 end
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
     sound(5, "G-4", 12, 3, 10)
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
      sound(5, "B-4", 12, 3, 11)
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
  if campaign and act==4 and not c.got and wx > c.x+11 then
   crash('MISSED SWITCH');return
  end
  if not c.got and math.abs(wx + PS / 2 - c.x) < 11 and math.abs(py + PS / 2 - c.y) < 11 then
   c.got = true
   coins_got = coins_got + 1
   if not campaign and not practice and coins_got > best_coins then
    best_coins = coins_got
    studio.save(1, best_coins)
   end
   spawn_wave(c.x - cam_x, c.y, 15, 18)
   spawn_parts(c.x - cam_x, c.y, {15, 14, 7}, 12, 2.2)
   sound(8, "E-5", 15, 3, 11)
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
  if campaign then
   if act<4 then
    tickets=tickets+coins_got
    saved_act=act+1
    studio.save(3,saved_act);studio.save(4,tickets);studio.save(5,misses)
   else
    saved_act=1
    studio.save(3,0);studio.save(4,0);studio.save(5,0)
    studio.save(6,math.max(tickets,studio.save(6)))
   end
   scene(act+1)
   return
  end
  if not practice then
   best_pct = 100
   studio.save(0, 100)
   if coins_got > best_coins then
    best_coins = coins_got
    studio.save(1, best_coins)
   end
  end
  state = "win"
  win_t = 0
  shake = 5
  spawn_wave(PX + PS / 2, py + PS / 2, 8, 36)
  spawn_parts(PX + PS / 2, py + PS / 2, {8, 10, 11, 15, 7}, 36, 3.2)
  sound(7, "C-4", 22, 3, 13)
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
    studio.pixel(cx + dx, cy + dy, bit=='1' and (v==0 and 7 or v<6 and 8 or 9) or 0)
   end
  end
 end
end

-- The first six inks shift from midnight blue through jade to sunrise.
local skies={
 {0x101229,0x1c2043,0x292e60,0x454581,0x7061a0,0x9981b9},
 {0x0c1927,0x102e3b,0x16444e,0x20616a,0x358584,0x70aba0},
 {0x20132e,0x392049,0x653263,0x98496b,0xd26a72,0xffad82},
 {0x110f25,0x241639,0x3d2453,0x67335e,0x99486e,0xc16c89},
}
studio.palette({0,0,0,0,0,0,0xc0caf5,0xffffff,0x9ece6a,0x73daca,0x7dcfff,0x7aa2f7,0xbb9af7,0xf7768e,0xff9e64,0xe0af68})
local function palette(z)
 studio.palette(skies[z])
end

local function text(s,x,y,c,scale,small)
 scale=scale or 1
 local w=studio.text(s,0,-32,0,false,scale,small or false)
 x=math.floor(x-w/2)
 studio.text(s,x+1,y+1,0,false,scale,small or false)
 studio.text(s,x,y,c,false,scale,small or false)
end

local function tower(x,h,i,z)
 local y=99-h
 studio.rect(x,y,19,h,1)
 studio.rect(x+1,y+1,12,h-1,2)
 studio.rect(x+3,y-4,9,4,1)
 studio.line(x+4,y-11,x+4,y,1)
 studio.pixel(x+4,y-11,(math.floor(t/30)+i)%2==0 and 13 or 3)
 local light=({11,9,14,12})[z]
 studio.rect(x+16,y+2,1,h-3,3)
 for j=1,math.floor(h/5) do
  local k=(i*29+j*41+i*j)%13
  for p=0,2 do
   local on=(k+p*3)%7
   studio.rect(x+2+p*4,y+j*5-3,2,2,on==1 and light or on==3 and 5 or 1)
  end
 end
 if i%4==1 then
  studio.rect(x+13,y+4,8,20,0)
  studio.border(x+14,y+5,6,18,light)
  for j=0,2 do
   studio.rect(x+16,y+7+j*5,2,3,light)
   studio.pixel(x+16+j%2,y+8+j*5,1)
  end
 end
end

local function shrine(x,y)
 studio.line(x,y-14,x,y,1)
 studio.disc(x,y-12,1,15)
 for i=0,2 do
  local w=10+i*4
  studio.rect(x-w+5,y,w*2-9,12,1)
  for j=x-w+7,x+w-6,4 do studio.rect(j,y+2,2,4,14) end
  studio.triangle(x-w,y+2,x,y-6,x+w,y+2,0)
  studio.line(x-w-2,y,x-w+3,y+2,0)
  studio.line(x+w-3,y+2,x+w+2,y,0)
  studio.line(x-w+1,y+3,x+w-1,y+3,2)
  y=y+10
 end
end

local function train(x,y,c)
 for i=0,3 do
  local px=x-i*48
  studio.rect(px-1,y+2,49,15,0)
  studio.rect(px,y,45,15,6)
  studio.rect(px+5,y-2,28,2,3)
  studio.rect(px,y+2,45,8,1)
  for j=0,5 do
   local xx=px+2+j*7
   studio.rect(xx,y+3,5,5,j%3==0 and 15 or 10)
   studio.pixel(xx+1,y+3,7)
   if j%2==1 then studio.rect(xx+2,y+6,2,2,2) end
  end
  for j=0,1 do
   local xx=px+9+j*21
   studio.rect(xx,y+1,6,14,3)
   studio.rect(xx+1,y+3,4,5,5)
   studio.line(xx+3,y+2,xx+3,y+14,1)
   studio.disc(xx+1,y+16,2,0)
  end
  studio.rect(px,y+11,45,2,c)
  if i==0 then
   studio.triangle(px+44,y,px+50,y+14,px+44,y+14,6)
   studio.rect(px+40,y+2,6,6,0)
   studio.rect(px+42,y+3,4,3,11)
   studio.rect(px+47,y+10,3,2,15)
  end
 end
end

local function draw_bg(ox,oy)
 local z=current_zone(cam_x)
 local accent=ZONES[z].accent
 palette(z)
 studio.background(z)
 for _,d in ipairs(dots) do
  local x=(d.x-math.floor(cam_x*d.sp*.18))%240
  local y=d.y%49+3
  if (math.floor(t/15)+d.x)%9==0 then studio.pixel(x,y,7) end
 end
 -- Rain, fireflies, ash and the fragments of the old record.
 for i=1,32 do
  local x=(i*71-math.floor(cam_x*.23+t*.24))%240
  local y=(i*37+t*(z==1 and 2 or -.3))%92
  if z==1 then studio.line(x,y,x-1,y+3,4)
  elseif z==2 then studio.pixel(x+math.sin(t*.05+i)*5,y,i%4==0 and 15 or 9)
  elseif z==3 then studio.rect(x,y,i%2+1,1,i%3==0 and 14 or 5)
  else studio.border(x,y,3,3,4) end
 end
 local near=math.floor(cam_x*.37)
 for i=-1,11 do
  local x=i*25-near%25
  local id=i+math.floor(near/25)
  if z==2 and id%4==2 then shrine(x+6,58)
  elseif z==3 and id%3==0 then
   studio.rect(x+2,45,3,52,1)
   studio.line(x-35,79,x+3,48,1)
   studio.line(x+3,48,x+40,79,1)
   studio.rect(x-35,79,75,3,1)
   for j=-4,4 do studio.line(x+3+j*7,49+math.abs(j)*6,x+3+j*7,78,2) end
  elseif id%4==1 then tower(x,16+id*19%25,id,z) end
 end
 studio.rect(0,91,240,24,2)
 for i=1,70 do
  local x=(i*31-math.floor(cam_x*.37)+math.floor(math.sin(i+t*.07)*2))%240
  studio.rect(x,91+i*13%20,i%7+1,1,i%9==0 and accent or 3)
 end
 if z==4 or state=='title' or state=='scene' or state=='ending' then
  train(240-(math.floor(t/2))%48,90,accent)
 else
  local tx=math.floor((cam_x*.54+70)%670)-180
  if tx>-60 and tx<400 then train(tx,87,accent) end
 end
 studio.rect(0,105,240,9,1)
 local offset=math.floor(cam_x*.7)%32
 for x=-offset,239,32 do
  studio.rect(x,94,3,20,0)
  studio.rect(x-1,93,5,2,0)
  studio.rect(x,93,3,1,accent)
  studio.rect(x,106,28,2,3)
 end
 studio.line(0,100,239,100,0)
 studio.rect(0,GROUND+oy,240,26,0)
 for x=-math.floor(cam_x)%24-24,240,24 do
  local y=GROUND+oy
  studio.rect(x,y+2,23,7,2)
  studio.rect(x+2,y+4,19,3,1)
  studio.rect(x+4,y+4,7,1,4)
  studio.pixel(x+20,y+5,accent)
  studio.line(x,y+10,x+11,y+21,3)
  studio.line(x+11,y+21,x+22,y+10,3)
  studio.rect(x+7,y+11,9,1,beat_flash>2 and accent or 3)
 end
 studio.rect(0,GROUND+oy,240,2,beat_flash>2 and 7 or ZONES[z].bar)
end

-- Draw a floating Hyprland / Omarchy tiling window platform
local function draw_window(sx, sy, w, h, zt)
 studio.rect(sx-1,sy-1,w+2,h+2,0)
 studio.rect(sx, sy, w, h, 1)
 studio.rect(sx,sy,w,2,7)
 -- Top titlebar strip
 studio.rect(sx + 1, sy + 2, w - 2, 3, 3)
 studio.border(sx, sy, w, h, zt.accent)
 -- Corner focus ticks & tiny terminal prompt pips
 studio.pixel(sx + 3, sy + 2, zt.bar)
 if w >= 24 then studio.pixel(sx + 6, sy + 2, zt.sub) end
 if w >= 36 then
  studio.line(sx+4,sy+7,sx+6,sy+9,8)
  studio.line(sx+6,sy+9,sx+4,sy+11,8)
  for j=1,3 do studio.rect(sx+9,sy+5+j*2,({12,16,6})[j],1,j==2 and 4 or 3) end
  for k=14,h-4,3 do studio.rect(sx+5,sy+k,5+(k*7)%(w-12),1,2) end
  studio.rect(sx+w-6,sy+2,3,2,13)
 end
end

-- Draw a glitch-shard hazard (sharp square-stepped coral/amber fangs, no generic triangle)
local function draw_shard(sx, sy, w, h)
 local flick = ((math.floor(t/4) + sx) % 2 == 0)
 studio.triangle(sx-1,sy+h,sx+6,sy-2,sx+w,sy+h,0)
 studio.rect(sx + 1, sy + h - 2, w - 2, 2, 13)
 studio.rect(sx + 2, sy + h - 5, w - 4, 3, 13)
 studio.rect(sx + 4, sy + h - 9, w - 8, 4, flick and 13 or 14)
 studio.rect(sx + 5, sy + h - 12, 2, 3, 7)
 studio.pixel(sx + 3, sy + h - 6, 14)
 studio.pixel(sx + w - 4, sy + h - 4, 15)
end

-- Draw an Omarchy diamond workspace node (square-rotated orb)
local function draw_node(cx, cy, used, zt)
 local r = 5 + ((math.floor(t/6)) % 2)
 local c = used and 3 or 10
 studio.disc(cx,cy,6,0)
 studio.line(cx, cy - r, cx + r, cy, c)
 studio.line(cx + r, cy, cx, cy + r, c)
 studio.line(cx, cy + r, cx - r, cy, c)
 studio.line(cx - r, cy, cx, cy - r, c)
 studio.rect(cx - 1, cy - 1, 3, 3, used and 2 or 8)
 if not used then studio.pixel(cx, cy, 7) end
end

local function ghost(x,y,locks)
 for i=1,9 do
  local yy=y-11+(i*13+math.floor(t/3))%24
  studio.rect(x+12+(t+i*9)%20,yy,4+i%5,1,i%2==0 and 13 or 12)
 end
 studio.rect(x-13,y-13,27,27,0)
 studio.border(x-12,y-12,25,25,13)
 studio.border(x-10,y-10,21,21,12)
 for i=0,4 do
  studio.rect(x-8+i,y-5+i,4,3,13)
  studio.rect(x+5-i,y-5+i,4,3,13)
 end
 studio.rect(x-5,y,3,2,7);studio.rect(x+3,y,3,2,7)
 for i=1,3 do studio.rect(x+i*5-11,y+5,3,3,i<=locks and 15 or 3) end
 if t%34<3 then studio.rect(x-17,y-6,30,2,13) end
end

local function draw_world()
 local ox = (shake > 0) and math.floor(math.random(-shake, shake)/2) or 0
 local oy = (shake > 0) and math.floor(math.random(-shake, shake)/2) or 0
 local z = current_zone(cam_x)
 local zt = ZONES[z]

 draw_bg(ox, oy)
 if campaign and act==4 and coins_got<3 then
  local gx=201+math.floor(math.sin(t*.04)*7)
  local gy=37+math.floor(math.sin(t*.09)*5)
  ghost(gx,gy,3-coins_got)
  local bx,by=ghost_bolt()
  if bx then
   for i=1,4 do studio.rect(bx+4*i,by-5+i,5,11-i*2,13) end
   studio.disc(bx,by,8,0);studio.ring(bx,by,7,13)
   studio.disc(bx,by,5,13);studio.disc(bx,by,3,14);studio.disc(bx,by,2,7)
   if bx>90 then text('JUMP',bx,by-18,7,1,true) end
  end
  for _,c in ipairs(coins) do
   local cx=math.floor(c.x-cam_x)
   if not c.got and cx<230 then
    studio.line(gx,gy+14,cx,68,13)
    studio.ring(cx,78,9+math.floor(t/5)%2,15)
    text('JUMP',cx,56,7,1,true)
   end
  end
 end

 -- Practice checkpoint diamond
 if (practice or campaign) and cp_x > 0 then
  local cx = math.floor(cp_x + PX - cam_x)
  if cx >= -8 and cx <= 248 then
   studio.border(cx - 3 + ox, cp_y + oy, 7, 7, 10)
   studio.rect(cx - 1 + ox, cp_y + 2 + oy, 3, 3, 8)
  end
 end

 -- Pixel-background trail behind the Omarchy square
 for _, tr in ipairs(trail) do
  local sx = math.floor(tr.wx - cam_x)
  if sx >= -4 and sx <= 240 then
   local sz = (tr.life > 18) and tr.sz or ((tr.life > 9) and 2 or 1)
   studio.rect(sx + ox, math.floor(tr.y) + oy, sz, sz, tr.col)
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
    local up = (math.floor(t/4)) % 3
    studio.rect(sx-1+ox,o.y-1+oy,16,6,0)
    studio.line(sx+3,o.y-up-3,sx+7,o.y-up-6,15)
    studio.line(sx+7,o.y-up-6,sx+11,o.y-up-3,15)
    studio.rect(sx + ox, o.y + 2 + oy, o.w, 2, 15)
    studio.rect(sx + 2 + ox, o.y + 1 + oy, o.w - 4, 1, 7)
    -- Animated upward chevron bar
    studio.line(sx + 3 + ox, o.y - up + oy, sx + o.w - 4 + ox, o.y - up + oy, 8)
   elseif o.kind == "orb" then
    draw_node(sx + 7 + ox, o.y + 7 + oy, o.used, zt)
   end
  end
 end

 -- Give each ticket a perforated edge so it stands apart from a switch.
 for _, c in ipairs(coins) do
  if not c.got then
   local sx = math.floor(c.x - cam_x)
   if sx >= -8 and sx <= 248 then
    local bob = math.floor(math.sin(t * 0.12 + c.x) * 2)
    local x,y=sx+ox,c.y+bob+oy
    if campaign and act<4 then
     studio.rect(x-8,y-5,17,11,0)
     studio.rect(x-7,y-4,15,9,15)
     studio.rect(x-7,y-4,15,1,7)
     studio.rect(x-7,y-1,2,3,0)
     studio.rect(x+6,y-1,2,3,0)
     for dy=-3,3,2 do studio.pixel(x+3,y+dy,0) end
     studio.rect(x-3,y-2,3,5,1)
     studio.rect(x-4,y-1,5,3,1)
     studio.pixel(x-2,y,7)
     local shine=math.floor(t/4)%12
     studio.line(x-5+shine,y-8,x-5+shine,y-6,7)
     studio.line(x-6+shine,y-7,x-4+shine,y-7,7)
    else
     studio.rect(x-4,y-4,9,9,1)
     studio.border(x-4,y-4,9,9,15)
     studio.rect(x-2,y-2,5,5,14)
     studio.rect(x-1,y-1,3,3,7)
    end
   end
  end
 end

 -- Victory Omarchy Gate
 local portal_x = math.floor(LEVEL_END + PX - cam_x)
 if portal_x < 252 then
  studio.rect(portal_x + ox, 18 + oy, 12, GROUND - 18, 1)
  studio.border(portal_x + ox, 18 + oy, 12, GROUND - 18, 8)
  studio.rect(portal_x + 4 + ox, 22 + oy, 4, GROUND - 26, (t % 6 < 3) and 7 or 9)
 end

 -- Square Omarchy shockwaves
 for _, wv in ipairs(waves) do
  local r = math.floor(wv.r)
  studio.border(math.floor(wv.x - r) + ox, math.floor(wv.y - r) + oy, r * 2, r * 2, wv.col)
 end

 -- Player
 if state == "play" or state == "win" or state=='pause' then
  draw_omarchy_square(PX + ox, math.floor(py) + oy, ang, land_sq)
 end

 -- Particles
 for _, p in ipairs(parts) do
  studio.rect(p.x + ox, p.y + oy, p.sz, p.sz, p.col)
 end

 -- Minimal Waybar-style top HUD
 studio.rect(0, 0, 240, 12, 0)
 studio.line(0, 12, 239, 12, 3)
 local pct = math.min(100, math.floor((cam_x / LEVEL_END) * 100))
 studio.text(campaign and ('STOP '..act) or ((practice and 'PRAC ' or 'RUN ')..attempts),5,4,6,false,1,true)
 studio.rect(56, 4, 110, 4, 2)
 studio.rect(56, 4, math.floor(110 * pct / 100), 4, zt.bar)
 studio.text(pct .. "%", 171, 4, 6, false, 1, true)
 for i = 1, 3 do
  local cx = 204 + i * 9
  if campaign then
   local c=i<=lives and 13 or 3
   studio.rect(cx,4,7,3,c)
   studio.rect(cx+1,3,2,1,c);studio.rect(cx+4,3,2,1,c)
   studio.rect(cx+1,7,5,1,c);studio.rect(cx+2,8,3,1,c);studio.pixel(cx+3,9,c)
  else
   studio.rect(cx, 3, 6, 6, (i <= coins_got) and 15 or 2)
   studio.border(cx, 3, 6, 6, (i <= coins_got) and 7 or 3)
  end
 end
 if campaign then
  text(stops[act],54,123,6,1,true)
  local tally=act==4 and ('SWITCHES '..coins_got) or ('TICKETS '..(tickets+coins_got))
  text(tally..'/3',189,123,15,1,true)
 end
end

local conductor={
 '       000000000       ',
 '    000bbbbbbbbb000    ',
 '   0bbb111111111bbb0   ',
 '   0111111fff1111110   ',
 '    01111ff7ff11110    ',
 '  00f0fffffff0ffff000  ',
 '  0e000000000000000e0  ',
 '  0ed0111111111110de0  ',
 '  0edd00000000000dde0  ',
 '  0eeeeeeefffeeeeeee0  ',
 ' 0eee00eeefffee00eeee0 ',
 ' 0eee070efffffe070eee0 ',
 '0feee000ff777ff000eeef0',
 '0f77777777ddd77777777f0',
 '0ddd77777000707777ddd70',
 ' 077777077707770777770 ',
 '  0077770007000777700  ',
 '   00077777777777000   ',
 '  0111ddddddddddd1110  ',
 ' 011111ddddd7ddd111110 ',
 ' 01b11110dd7111111b110 ',
 ' 01b111110d110ff11b110 ',
 ' 000000000000000000000 ',
}

local function cat(x,y)
 for j,row in ipairs(conductor) do
  for i=1,#row do
   local c=tonumber(row:sub(i,i),16)
   if c then studio.rect(x+i*2-24,y+j*2-24,2,2,c) end
  end
 end
 if t%130<6 then
  for i=-1,1,2 do studio.rect(x+i*9-3,y-2,6,4,14);studio.rect(x+i*9-3,y+2,6,2,0) end
 end
end

local function panel(x,y,w,h,c)
 studio.rect(x,y,w,h,0)
 studio.border(x+1,y+1,w-2,h-2,c)
 studio.rect(x+4,y+4,w-8,h-8,1)
end

local letters={
 O={14,27,27,27,27,27,14},M={17,27,31,31,21,17,17},A={14,27,27,31,27,27,27},
 R={30,27,27,30,30,27,27},C={15,24,24,24,24,24,15},H={27,27,27,31,27,27,27},
 Y={27,27,27,14,4,4,4},D={30,27,27,27,27,27,30},S={15,24,24,14,3,3,30},
}

local function logo(word,y,size,ramp)
 local left=math.floor((240-(#word*6-1)*size)/2)
 for layer=1,3 do
  for n=1,#word do
   for row,bits in ipairs(letters[word:sub(n,n)]) do
    for k=0,4 do
     if math.floor(bits/2^(4-k))%2==1 then
      local x=left+((n-1)*6+k)*size+math.floor((4-row)*size/3)
      local v=y+(row-1)*size
      if layer==1 then studio.rect(x-2,v-2,size+4,size+7,0)
      elseif layer==2 then studio.rect(x-1,v+2,size+1,size+1,3)
      else studio.rect(x,v,size,size,ramp[row]) end
     end
    end
   end
  end
 end
end

local function draw_title()
 draw_bg(0,0)
 local dy=math.floor(math.sin(t*.07)*1.5)
 logo('OMARCHY',9+dy,3,{7,7,6,10,10,11,11})
 logo('DASH',39+dy,5,{7,9,9,8,8,8,9})
 local y=56+math.floor(math.sin(t*.08)*4)
 for i=1,15 do
  studio.rect(42-i*3,y+5+math.sin(i*.6+t*.08)*4,3,3,ZONES[1].trail[1+i%7])
 end
 draw_omarchy_square(43,y,t*3,0)
 cat(206,62+dy)
 local choices={saved_act>1 and 'STOP '..saved_act or 'STORY','NORMAL','PRACTICE'}
 for i,s in ipairs(choices) do
  local x=44+(i-1)*76
  panel(x-36,85,72,19,i==mode and 8 or 3)
  if i==mode then studio.rect(x-33,88,66,13,8) end
  studio.text(s,x-#s*3,92,i==mode and 0 or 6,true)
 end
 local hint=mode==1 and 'THE LAST LOCAL' or ('BEST '..best_pct..'%    COINS '..best_coins..'/3')
 if mode==1 and saved_act==1 and studio.save(6)==3 then hint='THE LAST LOCAL  /  GOLD PASS' end
 text(hint,120,108,15)
 studio.rect(0,119,240,17,0)
 text('LEFT/RIGHT SELECT   A/B START   X '..(muted and 'SOUND' or 'MUTE')..'   Y PAUSE',120,124,7,1,true)
end

local function draw_scene()
 local line_data=scenes[act][page]
 local prop=line_data[4]
 local dy=math.floor(math.sin(t*.08)*2)
 draw_bg(0,0)
 studio.rect(0,0,240,15,0)
 text(stops[act],120,5,9)
 train(151,56,8)
 cat(178,48+dy)
 draw_omarchy_square(46,42-dy,dy*7,0)
 if prop=='cake' then
  studio.rect(90,44,34,12,0);studio.rect(92,45,30,9,14)
  studio.rect(92,48,30,3,13);studio.rect(91,44,32,3,7)
  for i=0,2 do
   studio.rect(98+i*8,38,2,6,10);studio.disc(99+i*8,36,1,15);studio.pixel(99+i*8,34+dy%2,14)
  end
 elseif prop=='ghost' then ghost(105,39+dy,3)
 elseif prop=='gate' then
  panel(72,27,69,23,10)
  if act==3 then draw_node(105,38,false,ZONES[3])
  elseif act==2 then text('BOOST',106,36,15)
  elseif act==4 then text('SWITCH x3',106,36,15)
  else text('JUMP',106,36,8) end
 else
  panel(70,26,73,23,15)
  text(prop=='home' and 'ALL HOME' or '00:47.01',106,34,15)
 end
 panel(3,72,234,63,10)
 text(line_data[1],120,79,15)
 text(line_data[2],120,92,7,1,true)
 text(line_data[3],120,103,7,1,true)
 text('A / B  NEXT      DOWN  SKIP',120,120,9,1,true)
end

local function menu(title,action)
 panel(22,40,196,54,13)
 text(title,120,50,7,2)
 text('A / B  '..action..'      DOWN  TITLE',120,78,9,1,true)
end

studio.start(function()
 t = t + 1
 local go=studio.pressed(4) or studio.pressed(5)
 if studio.pressed(6) then
  muted=not muted
  studio.save(2,muted and 1 or 0)
  if muted then for i=0,3 do studio.stop(i) end end
 end

 if state == "title" then
  cam_x = (cam_x + .65) % 2400
  music_tick(math.floor(t/8),1,true)
  if studio.pressed(0) or studio.pressed(1) or studio.pressed(2) or studio.pressed(3) then
   mode=(mode-1+((studio.pressed(2) or studio.pressed(0)) and -1 or 1))%3+1
   sound(4,'G-4',6,3,8)
  end
  draw_title()
  if go then
   attempts = 1
   campaign,practice=mode==1,mode==3
   if campaign then
    tickets,misses=studio.save(4),studio.save(5)
    scene(saved_act)
   else start_stage() end
  end
  return
 elseif state=='scene' then
  page_t=page_t+1
  draw_scene()
  music_tick(math.floor(t/10),current_zone(0),true)
  if page_t>=10 and (go or studio.pressed(1)) then
   if page<#scenes[act] and not studio.pressed(1) then
    page=page+1;page_t=0;sound(10,'G-4',9,3,9)
   elseif act==5 then
    state='ending';sound(7,'C-4',22,3,14)
   else start_stage() end
  end
  return
 elseif state=='ending' then
  draw_bg(0,0)
  music_tick(math.floor(t/7),3,true)
  panel(17,23,206,90,8)
  text('ALL HOME',120,35,8,2)
  text('Tickets '..tickets..'/3   Crashes '..misses,120,58,7)
  text(tickets==3 and 'GOLD PASS  /  ALL TICKETS' or '11 MINUTES LATE. WORTH IT.',120,73,15,1,true)
  text('A / B   RETURN TO TITLE',120,94,9,1,true)
  if go then to_title() end
  return
 elseif state=='pause' or state=='failed' then
  draw_world()
  local paused=state=='pause'
  menu(paused and 'PAUSED' or 'OUT OF LIVES',paused and 'RESUME' or 'RETRY STOP')
  if studio.pressed(1) then to_title()
  elseif go or studio.pressed(7) then
   if paused then state='play' else start_stage() end
  end
  return
 end

 if state == "play" then
  if studio.pressed(7) then state='pause';draw_world();return end
  -- Slow the simulation only. The runner and every hazard use the same clock.
  local slow=(campaign or practice) and studio.down(2) and focus>0
  if slow then focus=focus-1 end
  if slow and t%2==1 then
   queued=studio.pressed(4) or studio.pressed(5) or studio.pressed(0)
  else update_play() end
  if state=='scene' then draw_scene() else draw_world() end
  if state=='play' and (campaign or practice) then
   studio.rect(56,9,110,2,2);studio.rect(56,9,110*focus/120,2,slow and 15 or 9)
   if cam_x<220 or slow then text('HOLD LEFT TO SLOW TIME',120,19,7,1,true) end
  end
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
  if campaign then text(reason,120,30,7) end
  if dead_t<=0 then
   if campaign and lives==0 then state='failed' else reset_run(true,false) end
  end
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
  studio.rect(34, 32, 172, 68, 1)
  studio.border(34, 32, 172, 68, 8)
  studio.text("BOOT COMPLETE", 56, 42, 8, false, 2)
  studio.text("100%   RUNS " .. attempts, 74, 62, 6)
  studio.text("COINS " .. coins_got .. "/3" .. (practice and " (PRACTICE)" or ""), 72, 74, 15)
  if (math.floor(t/18)) % 2 == 0 then
   text('A / B  RETRY    DOWN  TITLE',120,88,10,1,true)
  end
  if studio.pressed(1) then to_title()
  elseif go then
   attempts = 1
   reset_run(false, true)
  end
 end
end)
