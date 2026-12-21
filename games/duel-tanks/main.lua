love.filesystem.setSymlinksEnabled(true)
local studio=require('studio')
local run=require('arcade')
local mode = 1 -- 1 = 1P vs AI, 2 = 2P couch versus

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
 {
  {x=50,y=38,w=40,h=10},{x=150,y=98,w=40,h=10},
  {x=60,y=90,w=20,h=18,brk=true},{x=160,y=38,w=20,h=18,brk=true},
  {x=112,y=30,w=16,h=22},{x=112,y=94,w=16,h=22},
  {x=112,y=62,w=16,h=22,brk=true},
 },
}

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
 for i,tk in ipairs(tanks) do
  tk.armor=run.story and ((i==1 or run.act==4) and 2 or 1) or 1
  tk.inv=0;tk.guard=0;tk.charge=0
 end
 parts = {}
 round_t = 0
 winner = 0
 shake = 0
 run.state = "play"
end

local function start_match()
 scores = {0, 0}
 map_idx = run.act
 mode=run.choice==3 and 2 or 1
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
 if tk.cd > 0 or tk.dx==0 and tk.dy==0 then return end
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
  bounces = run.story and run.act>=3 and 2 or 1, life = 180
 }
 spawn_parts(tk.x + nx * 8, tk.y + ny * 8, 4, 4, 1.2)
 run.sound(0, "C-3", 10, tk.id - 1, 9)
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
  if tk.cd == 0 and math.random() < (run.story and .025*run.act or .08) then
   fire_shell(tk)
  end
 end
end

local function defend(tk,pressed)
 tk.inv=math.max(0,tk.inv-1)
 tk.guard=math.max(0,tk.guard-1)
 tk.charge=math.max(0,tk.charge-1)
 if pressed and tk.charge==0 then
  tk.guard=23;tk.charge=165
  run.sound(1,'C-5',10,2)
 end
end

local function update_play()
 if shake > 0 then shake = shake - 1 end

 if run.state == "round_end" then
  round_t = round_t + 1
  for i = #parts, 1, -1 do
   local p = parts[i]
   p.x = p.x + p.vx
   p.y = p.y + p.vy
   p.life = p.life - 1
   if p.life <= 0 then table.remove(parts, i) end
  end
  if round_t > 80 then
   if run.story and scores[1]>=2 then run.complete()
   elseif run.story and scores[2]>=2 then run.change('match_end')
   elseif scores[1] >= 3 or scores[2] >= 3 then
    run.state = "match_end"
    run.sound(3, "C-5", 24, 2)
   else
    if not run.story then map_idx = (map_idx % #MAPS) + 1 end
    start_round()
   end
  end
  return
 end

 -- Player 1 input
 local p1 = tanks[1]
 defend(p1,studio.pressed(6))
 if p1.cd > 0 then p1.cd = p1.cd - 1 end
 local ix1 = (studio.down(3) and 1 or 0) - (studio.down(2) and 1 or 0)
 local iy1 = (studio.down(1) and 1 or 0) - (studio.down(0) and 1 or 0)
 move_tank(p1, ix1, iy1)
 if studio.down(4) or studio.down(5) then fire_shell(p1) end

 -- Player 2 or AI
 local p2 = tanks[2]
 defend(p2,mode==2 and studio.pressed(14) or run.story and run.act>=3 and run.t%210==0)
 if p2.cd > 0 then p2.cd = p2.cd - 1 end
 if mode == 2 then
  local ix2 = (studio.down(11) and 1 or 0) - (studio.down(10) and 1 or 0)
  local iy2 = (studio.down(9) and 1 or 0) - (studio.down(8) and 1 or 0)
  move_tank(p2, ix2, iy2)
  if studio.down(12) or studio.down(13) then fire_shell(p2) end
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
   run.sound(1, "G-5", 6, 2, 7)
   spawn_parts(s.x, s.y, 12, 4, 1.1)
  else
   s.x, s.y = nx, ny
  end

  -- Hit tanks
  if not remove then
   for _, tk in ipairs(tanks) do
    local r=tk.guard>0 and 10 or 6
    if tk.alive and math.abs(s.x-tk.x)<r and math.abs(s.y-tk.y)<r then
     if tk.guard>0 and s.owner~=tk.id then
      s.vx,s.vy,s.owner=-s.vx,-s.vy,tk.id
      s.x,s.y=s.x+s.vx*2,s.y+s.vy*2
      spawn_parts(s.x,s.y,11,8,2);run.sound(1,'A-5',8,2)
      break
     elseif tk.inv>0 or tk.armor>1 then
      if tk.inv==0 then tk.inv=48;tk.armor=tk.armor-1 end
      remove=true;shake=4;spawn_parts(s.x,s.y,4,10,2);run.sound(2,'G-3',12,2)
      break
     end
     tk.alive = false
     winner = (tk.id == 1) and 2 or 1
     scores[winner] = scores[winner] + 1
     shake = 8
     spawn_parts(tk.x, tk.y, tk.col, 24, 2.8)
     spawn_parts(tk.x, tk.y, 4, 14, 2.0)
     run.sound(2, "C-2", 32, 3, 12)
     run.state = "round_end"
     round_t = 0
     remove = true
     break
    end
   end
  end

  if remove then table.remove(shells, i) end
  if run.state=='round_end' then break end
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
 local col=tk.inv>0 and run.t%6<3 and 12 or tk.col
 studio.rect(x-6,y-6,13,14,0)
 for i=-5,5,2 do
  studio.rect(x+i,y-5,1,2,14);studio.rect(x+i,y+4,1,2,14)
 end
 studio.rect(x-5,y-3,11,7,col);studio.rect(x-4,y-3,8,1,12)
 studio.disc(x,y,4,0);studio.disc(x,y,3,col);studio.rect(x-2,y-2,3,2,12)
 if tk.guard>0 then studio.ring(x,y,10,11) end
 local len = math.sqrt(tk.dx * tk.dx + tk.dy * tk.dy)
 if len==0 then return end
 local bx, by = tk.dx / len * 8, tk.dy / len * 8
 studio.line(x, y, x + bx, y + by, 12)
 studio.line(x + 1, y, x + bx + 1, y + by, 4)
end

local function draw_arena()
 local ox = (shake > 0) and math.floor(math.random(-shake, shake)/2) or 0
 local oy = (shake > 0) and math.floor(math.random(-shake, shake)/2) or 0

 -- Arena floor & border
 studio.background(map_idx)
 local floor=({15,7,8,15})[map_idx]
 studio.rect(4+ox,14+oy,232,118,0)
 for y=16,129,19 do for x=6,233,19 do
  studio.rect(x+ox,y+oy,18,18,floor)
  studio.pixel(x+ox+2,y+oy+2,14);studio.pixel(x+ox+15,y+oy+15,14)
 end end
 studio.ring(120+ox,73+oy,32,14);studio.ring(120+ox,73+oy,28,14)
 for y=17,127,8 do studio.rect(120+ox,y+oy,1,4,14) end
 for i=0,1 do
  local x=i==0 and 10 or 225
  for y=26,114,12 do studio.rect(x+ox,y+oy,5,6,i==0 and 11 or 3) end
 end

 for _, w in ipairs(walls) do
  local c = w.brk and ((w.hp == 2) and 3 or 2) or 14
  studio.rect(w.x + ox, w.y + oy, w.w, w.h, c)
  studio.border(w.x + ox, w.y + oy, w.w, w.h, w.brk and 4 or 13)
  local x,y=w.x+ox,w.y+oy
  studio.rect(x,y+w.h-3,w.w,3,w.brk and 1 or 15)
  if w.brk then
   studio.line(x+1,y+1,x+w.w-2,y+w.h-4,4);studio.line(x+1,y+w.h-4,x+w.w-2,y+1,4)
  else
   for a=x+2,x+w.w-2,6 do studio.rect(a,y+2,2,w.h-7,15) end
  end
 end

 for _, tk in ipairs(tanks) do draw_tank(tk, ox, oy) end

 for _, s in ipairs(shells) do
  studio.line(s.x+ox,s.y+oy,s.x+ox-s.vx*3,s.y+oy-s.vy*3,tanks[s.owner].col)
  studio.disc(s.x + ox, s.y + oy, 2, 4)
  studio.pixel(s.x + ox, s.y + oy, 12)
 end

 for _, p in ipairs(parts) do
  studio.rect(p.x + ox, p.y + oy, 2, 2, p.col)
 end

 -- Top scoreboard
 studio.rect(0, 0, 240, 12, 0)
 studio.text("P1 " .. scores[1], 10, 3, 11)
 local p2_lbl = (mode == 1) and "CPU " or "P2 "
 studio.text(p2_lbl .. scores[2], 194, 3, 3)
 run.center(run.story and 'ACT '..run.act..'   WIN 2' or 'FIRST TO 3',3,13)
 for i,tk in ipairs(tanks) do
  local x=i==1 and 39 or 173
  studio.rect(x,8,(165-tk.charge)*15/165,2,tk.col)
  for j=1,tk.armor do studio.rect(x+j*6-6,2,4,4,tk.col) end
 end

 if run.state == "round_end" then
  local msg = (winner == 1) and "P1 SCORES" or ((mode == 1) and "CPU SCORES" or "P2 SCORES")
  studio.rect(74, 56, 92, 20, 0)
  studio.border(74, 56, 92, 20, (winner == 1) and 11 or 3)
  studio.text(msg, 90, 63, 12)
 end
end

local game={name='DUEL TANKS',subtitle='THE CINDER PASS',color=3,versus=true,
 help='D-PAD STEER   A/B FIRE   X REFLECT',tempo=9,key=21,
 chords={0,3,0,7},tune={0,0,7,-1,0,3,5,7,12,-1,7,5,3,0,3,-1},
 acts={
  {'THE QUARRY','The water trucks need a way out.','Win two rounds. Break orange crates.','The first truck reaches the valley.'},
  {'LOW FIELDS','A sentry guards the canal bridge.','Tap X to reflect an incoming shell.','The canal gate opens.'},
  {'ICE ROAD','The pass is slick with black ice.','Shells bounce twice. Watch your back.','The convoy clears the snow line.'},
  {'CINDER PASS','One armored guard blocks the pumps.','Hit twice. Wait out its blue shield.','The pumps start.'}},
 ending={'RAIN AT LAST','The trucks roll into town at dawn.','The kids turn on every sprinkler.'},
 result=function()
  local side=winner==1 and 'P1' or mode==2 and 'P2' or 'CPU'
  return side..' WINS','Final score   '..scores[1]..' : '..scores[2],'X reflects shells when charged.'
 end,
 intro=function()
  for i=1,2 do
   local d=i==1 and 1 or -1
   draw_tank({alive=true,x=120-53*d,y=69,dx=d,dy=0,col=i==1 and 11 or 3,guard=0,inv=0},0,0)
   studio.disc(120+d*(41-run.t%42),69,2,4)
  end
 end}

studio.start(function() run.frame(game,start_match,update_play,draw_arena) end)
