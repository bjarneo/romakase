love.filesystem.setSymlinksEnabled(true)
local studio=require('studio')
local run=require('arcade')

local score = 0
local best = studio.save(0)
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
local clock,pulse,ring,boss=0,0,0,nil
local calls={'LANTERN','MANTA','RELAY','DAYBREAK'}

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
 clock,pulse,ring,boss=0,0,0,nil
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
 run.state = "play"
end

local function add_score(pts)
 score = score + pts * combo
 combo = math.min(8, combo + 1)
 combo_t = 150
 if score > best then
  best = score
  studio.save(0, best)
 end
end

local function spawn_enemy()
 local r = math.random()
 local kind = "drone"
 local hp = 1
 local y = math.random(20, 120)
 if wave >= 3 and r > 0.84 then
  kind = 'heavy'
  hp = 4 + math.floor(wave/3)
 elseif wave >= 2 and r > 0.62 then
  kind = "weaver"
  hp = 2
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
  run.sound(4, "C-4", 16, 2)
  return
 end
 ship.hp = ship.hp - 1
 ship.inv = 75
 ship.spread = 0
 combo = 1
 combo_t = 0
 shake = 8
 spawn_parts(ship.x, ship.y, 3, 18, 2.8)
 run.sound(4, "A-2", 24, 2)
 if ship.hp <= 0 then
  run.state = "over"
  run.sound(2, "C-2", 36, 3)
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
 clock=clock+1
 update_stars()
 wave=run.story and run.act+(math.floor(clock/420)) or 1+math.floor(score/600)
 pulse=math.max(0,pulse-1)
 ring=math.max(0,ring-1)
 if studio.pressed(6) and pulse==0 then
  for _,b in ipairs(ebullets) do spawn_parts(b.x,b.y,11,4,1) end
  ebullets={};pulse=300;ring=18;ship.inv=math.max(ship.inv,32)
  run.sound(3,'G-4',16,2)
 end
 if run.story and clock==960 then
  local hp=10+run.act*6
  boss={kind='boss',hp=hp,max_hp=hp,x=260,y=68,vx=0,shoot_cd=87,flash=0}
  enemies[#enemies+1]=boss
 end
 if combo_t > 0 then
  combo_t = combo_t - 1
  if combo_t == 0 then combo = 1 end
 end
 if shake > 0 then shake = shake - 1 end
 if ship.inv > 0 then ship.inv = ship.inv - 1 end
 if ship.spread > 0 then ship.spread = ship.spread - 1 end
 if ship.cd > 0 then ship.cd = ship.cd - 1 end

 local spd = 2.1
 if studio.down(0) then ship.y = math.max(16, ship.y - spd) end
 if studio.down(1) then ship.y = math.min(128, ship.y + spd) end
 if studio.down(2) then ship.x = math.max(10, ship.x - spd) end
 if studio.down(3) then ship.x = math.min(180, ship.x + spd) end

 if (studio.down(4) or studio.down(5)) and ship.cd == 0 then
  ship.cd = 8
  bullets[#bullets + 1] = {x = ship.x + 7, y = ship.y, vx = 5.4, vy = 0}
  if ship.spread > 0 then
   bullets[#bullets + 1] = {x = ship.x + 5, y = ship.y - 2, vx = 5.0, vy = -1.1}
   bullets[#bullets + 1] = {x = ship.x + 5, y = ship.y + 2, vx = 5.0, vy = 1.1}
  end
  run.sound(0, "G-5", 8, 0, 8)
 end

 local rate = math.max(16, 46 - wave * 3)
 if (not run.story or clock<825) and clock%rate==0 then spawn_enemy() end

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
  if e==boss then
   e.x=math.max(207,e.x-1)
   e.y=70+math.sin((clock-960)*(.022+run.act*.003))*38
  elseif e.kind == "weaver" then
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
   local spread=0
   local step,sweep=.22,0
   if e==boss then
    e.volley=(e.volley or 0)+1
    e.shoot_cd=76-run.act*6
    spread=1
    if run.act==2 then
     -- Manta sweeps the screen in alternating pairs.
     sweep=math.sin(e.volley*.9)*.55
     e.shoot_cd=27
    elseif run.act==3 then
     spread,step=4,.19
    elseif run.act==4 then
     spread,step=6,.48
     sweep=e.volley*.25
     e.shoot_cd=e.hp<e.max_hp/2 and 32 or 48
    end
   end
   for k=-spread,spread do
    local a=math.atan2(dy,dx)+k*step+sweep
    ebullets[#ebullets+1]={x=e.x-4,y=e.y,vx=math.cos(a)*bspd,vy=math.sin(a)*bspd}
   end
  end

  local rad = e==boss and 14 or (e.kind == "heavy") and 8 or 6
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
     if e==boss then
      add_score(500*run.act);run.complete();return
     end
     local pts = (e.kind == "heavy") and 80 or ((e.kind == "weaver") and 35 or 20)
     add_score(pts)
     shake = math.max(shake, (e.kind == "heavy") and 5 or 2)
     spawn_parts(e.x, e.y, (e.kind == "heavy") and 3 or 2, 12, 2.2)
     run.sound(2, "E-2", 18, 1, 10)
     if math.random() < 0.16 then
      pickups[#pickups + 1] = {
       x = e.x, y = e.y,
       kind = (math.random() < 0.6) and "spread" or "shield"
      }
     end
     break
    else
     run.sound(1, "C-4", 6, 1, 7)
    end
   end
  end

  if not dead and math.abs(ship.x - e.x) < rad + 4 and math.abs(ship.y - e.y) < rad + 3 then
   dead = e~=boss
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
   run.sound(3, "C-5", 16, 2, 11)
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

local function fighter(x,y)
 for _,dir in ipairs({-1,1}) do
  studio.triangle(x-7,y+dir*7,x-3,y,x+5,y,0)
  studio.triangle(x-6,y+dir*6,x-3,y,x+4,y,10)
  studio.rect(x-7,y+dir*4,5,1,11)
  studio.rect(x-9-run.t%4,y+dir*3,4+run.t%4,1,3)
 end
 studio.rect(x-6,y-2,13,5,8);studio.rect(x-5,y-2,11,3,12)
 studio.rect(x-2,y-3,5,3,9);studio.rect(x-1,y-3,3,1,11)
 studio.rect(x+3,y,7,1,12);studio.rect(x-8,y-1,3,2,4)
end

local function flagship(x,y,ink)
 for _,d in ipairs({-1,1}) do
  studio.triangle(x-17,y+d*19,x+12,y+d*14,x+8,y,0)
  studio.triangle(x-15,y+d*18,x+10,y+d*13,x+7,y,ink)
  studio.rect(x-11,y+d*14,15,2,12);studio.rect(x+7,y+d*12,9,2,3)
 end
 studio.disc(x,y,14,0);studio.ring(x,y,13,ink);studio.disc(x,y,10,15)
 for i=0,5 do
  local a=run.t*.05+i*math.pi/3
  studio.disc(x+10*math.cos(a),y+10*math.sin(a),2,4)
 end
 studio.disc(x,y,6,ink);studio.disc(x-2,y-1,3,12)
end

local function draw_ship(ox, oy)
 if ship.inv > 0 and (math.floor(run.t/3)) % 2 == 0 then return end
 local x, y = ship.x + ox, ship.y + oy
 -- thruster flame
 local fl = 4 + (run.t % 4)
 studio.triangle(x - 6, y - 2, x - 6, y + 2, x - 6 - fl, y, (run.t % 2 == 0) and 4 or 3)
 fighter(x,y)
 if ship.shield then
  studio.ring(x, y, 10, (run.t % 6 < 3) and 11 or 10)
 end
end

local function draw_play()
 studio.background(run.story and run.act or 1+(wave-1)%4)
 if ring>0 then studio.ring(ship.x,ship.y,(19-ring)*13,11) end
 local ox = (shake > 0) and math.floor(math.random(-shake, shake)/2) or 0
 local oy = (shake > 0) and math.floor(math.random(-shake, shake)/2) or 0

 for _, s in ipairs(stars) do
  studio.pixel(s.x + ox, s.y + oy, s.c)
 end

 for _, p in ipairs(pickups) do
  local c = (p.kind == "spread") and 4 or 5
  local r = 4 + ((math.floor(run.t/8)) % 2)
  studio.ring(p.x + ox, p.y + oy, r, c)
  studio.text((p.kind == "spread") and "S" or "O", p.x - 2 + ox, p.y - 2 + oy, 12, true, 1, true)
 end

 for _, b in ipairs(bullets) do
  studio.rect(b.x - 3 + ox, b.y - 1 + oy, 6, 2, 11)
  studio.pixel(b.x + 2 + ox, b.y + oy, 12)
 end

 for _, b in ipairs(ebullets) do
  studio.disc(b.x + ox, b.y + oy, 2, 3)
  studio.pixel(b.x + ox, b.y + oy, 4)
 end

 for _, e in ipairs(enemies) do
  local x, y = e.x + ox, e.y + oy
  local c = (e.flash > 0) and 12 or ((e.kind == "heavy") and 2 or ((e.kind == "weaver") and 3 or 10))
  if e==boss then
   flagship(x,y,e.flash>0 and 12 or ({2,10,1,3})[run.act])
   studio.rect(x-18,y-24,36,3,0);studio.rect(x-18,y-23,36*e.hp/e.max_hp,1,2)
  elseif e.kind == "heavy" then
   studio.rect(x - 7, y - 6, 14, 12, c)
   studio.border(x - 7, y - 6, 14, 12, 4)
   studio.rect(x - 3, y - 2, 4, 4, 4)
  elseif e.kind == "weaver" then
   studio.triangle(x - 6, y, x + 5, y - 5, x + 5, y + 5, c)
   studio.pixel(x - 1, y, 4)
  else
   studio.disc(x,y,6,0);studio.disc(x,y,5,c);studio.disc(x,y,4,8)
   studio.rect(x-5,y-1,8,3,2);studio.rect(x-4,y-1,4,1,12)
   studio.rect(x+4,y-4,4,1,3);studio.rect(x+4,y+4,4,1,3)
  end
 end

 for _, p in ipairs(parts) do
  local sz = (p.life > 12) and 2 or 1
  studio.rect(p.x + ox, p.y + oy, sz, sz, p.col)
 end

 if run.state == "play" then draw_ship(ox, oy) end

 -- HUD bar
 studio.rect(0, 0, 240, 11, 0)
 studio.line(0, 11, 239, 11, 15)
 studio.text("SCORE " .. score, 4, 3, 12)
 if combo > 1 then
  studio.text("x" .. combo, 84, 3, 4)
 end
 studio.text(run.story and calls[run.act] or 'W'..wave,103,3,10,false,1,true)
 studio.rect(147,7,40,2,15);studio.rect(147,7,(300-pulse)*40/300,2,11)
 if run.story and clock>837 and clock<958 then run.center('INCOMING   '..calls[run.act],24,4) end
 for i = 1, 3 do
  local col = (i <= ship.hp) and 2 or 15
  studio.rect(196 + i * 10, 3, 7, 5, col)
 end
 if ship.spread > 0 then
  studio.rect(142, 4, math.max(1, ship.spread * 36 / 480), 3, 4)
 end
end

local game={name='NEON DRIFT',subtitle='THE LIGHTHOUSE FLEET',color=11,
 help='D-PAD MOVE   A/B FIRE   X PULSE',tempo=7,key=23,
 chords={0,0,8,5},tune={0,12,7,0,3,-1,10,7,0,12,15,12,10,7,3,-1},
 acts={
  {'LANTERN','The rescue beacon is firing at us.','Reach its core. Hold A or B to fire.','A distress call from under the ice.'},
  {'MANTA','The colony ships are still down there.','Press X to erase enemy shots.','Six ships lift out of the sea.'},
  {'RELAY','The city grid has locked the docks.','Shoot the relay. Dodge its fans.','Every light points to the furnace.'},
  {'DAYBREAK','One last gun guards the sun gate.','Break the core. Lead the fleet home.','The gate opens.'}},
 ending={'FIRST LIGHT','Six ships cross the dawn line.','A child on deck waves at your ship.'},
 result=function() return 'SIGNAL LOST','Score '..score..'   Best '..best,'Use X when the blue bar fills.' end,
 intro=function() fighter(67,68+math.sin(run.t*.1)*4);flagship(174,67,2)
  for i=0,2 do studio.rect(80+(run.t+i*27)%78,67,6,2,11) end
 end}

studio.start(function() run.frame(game,reset_game,update_play,draw_play) end)
